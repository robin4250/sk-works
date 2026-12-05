import {test} from 'node:test';
import assert from 'node:assert/strict';
import {preparationHandler131} from './handler.mjs';
const phone='+819011111111',code='a'.repeat(48),uid='20000000-0000-4000-8000-000000000001',id='10000000-0000-4000-8000-000000000001';
const initial='SKO-SyntheticInitial149',desired='SyntheticPermanent149!';
function setup(options={}){
 const calls=[];let committed=false;let changed=false;
 const session={user:{id:uid,phone},access_token:'synthetic-access',refresh_token:'synthetic-refresh'};
 const fetch=async(url,req)=>{
  const b=req.body?JSON.parse(req.body):null;calls.push({url,method:req.method,b});
  if(url.endsWith('/invitation_attempt131'))return Response.json(true);
  if(url.includes('/token?')){
   if(options.badCredential || b.password!==(changed?desired:(options.credential??initial)))return Response.json({}, {status:400});
   return Response.json(session);
  }
  if(url.endsWith('/prepare_legacy_invitation131')){
   assert.equal(changed,false,'no password change before alias preparation');
   return Response.json({code});
  }
  if(url.endsWith('/invitation_preparation_context131'))return Response.json({id,kind:options.wrongKind?'sko':'employee',state:'pending_registration',user_id:options.wrongUser?'other-user':uid,can_set_password:false});
  if(req.method==='GET'&&url.includes('/admin/users/'))return Response.json({id:uid,app_metadata:{preserve:'yes'}});
  if(req.method==='PUT'&&url.includes('/admin/users/')){
   assert.equal(b.password,desired);assert.equal(b.app_metadata.sko_invitation_code131,code);assert.equal(b.app_metadata.preserve,'yes');
   if(options.failCommit)return Response.json({}, {status:403});
   changed=true;committed=true;return Response.json({id:uid});
  }
  if(url.endsWith('/invitation_registration_gate131'))return Response.json({status:'approval_pending',request_id:id,kind:'employee',state:options.gateRejected?'rejected':'pending_approval'});
  if(url.endsWith('/plan_prepared_resource_handover141'))throw Error('legacy employee must not use company handover');
  throw Error('unexpected endpoint');
 };
 const h=preparationHandler131({fetch,env:n=>({SUPABASE_URL:'https://synthetic.invalid',SUPABASE_ANON_KEY:'synthetic-public',SUPABASE_SERVICE_ROLE_KEY:'synthetic-service'})[n]});
 return {calls,state:()=>({changed,committed}),run:(overrides={})=>h(new Request('https://synthetic.invalid',{method:'POST',body:JSON.stringify({phone,code:initial,password:desired,...overrides})}))};
}
test('current initial credential authorizes one atomic password and invitation update',async()=>{
 const f=setup();const r=await f.run();assert.equal(r.status,200);assert.equal((await r.json()).user.id,uid);assert(f.state().committed);
 assert.equal(f.calls.filter(c=>c.method==='PUT').length,1);assert(!f.calls.some(c=>c.url.endsWith('/auth/v1/user')));
 const logins=f.calls.filter(c=>c.url.includes('/token?'));assert.equal(logins.length,2);assert.equal(logins[1].b.password,desired);
});
for(const [name,opt]of [['wrong current credential',{badCredential:true}],['wrong bound Auth ID',{wrongUser:true}],['company invitation instead of employee',{wrongKind:true}],['atomic commit rejected',{failCommit:true}]])test(name+' never returns a session or changes a credential',async()=>{
 const f=setup(opt);assert.equal((await f.run()).status,403);assert(!f.state().changed);
});
test('48-character invite alone cannot set a legacy account password',async()=>{
 const f=setup();assert.equal((await f.run({code})).status,403);assert(!f.state().changed);assert(!f.calls.some(c=>c.url.includes('/admin/users/')));
});
test('rejected approval gate never returns an authenticated session',async()=>{
 const f=setup({gateRejected:true});assert.equal((await f.run()).status,403);
});

test('reissued client-compatible credential uses verified phone without a company-specific bootstrap route',async()=>{
 const credential='SKO-B-ABCDEFGHJKLMNP';const f=setup({credential});const r=await f.run({code:credential});assert.equal(r.status,200);assert(!f.calls.some(c=>c.url.includes('/functions/v1/employee-first-login')));
});
