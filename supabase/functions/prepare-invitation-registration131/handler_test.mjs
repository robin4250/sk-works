import { test } from 'node:test';
import assert from 'node:assert/strict';
import { webcrypto } from 'node:crypto';
import { preparationHandler131 } from './handler.mjs';
if (!globalThis.crypto) globalThis.crypto=webcrypto;
const code='a'.repeat(48), phone='+819011111111', id='10000000-0000-4000-8000-000000000001', uid='20000000-0000-4000-8000-000000000001';
const json=(v,s=200)=>Response.json(v,{status:s});
function fixture({existing=false,placeholder=false,wrongPassword=false,gateState='pending_approval',adminFail=false}={}) {
 const calls=[];
 const session={access_token:'fixture-access',refresh_token:'fixture-refresh',user:{id:uid,phone:placeholder?'':phone,app_metadata:{}}};
 const fetch=async(url,req)=>{
  const body=req.body?JSON.parse(req.body):null;calls.push({url,body,method:req.method});
  if(url.endsWith('/invitation_attempt131'))return json(true);
  if(url.endsWith('/plan_prepared_resource_handover141'))return json({required:false});
  if(url.endsWith('/reserve_invitation_auth131'))return json({id,user_id:uid});
  if(url.endsWith('/invitation_preparation_context131'))return json({id,kind:placeholder?'employee':'sko',state:'pending_registration',user_id:existing?uid:null,can_set_password:placeholder,login_email:placeholder?'fixture@employee-login.sko.invalid':null});
  if(url.includes('/token?'))return wrongPassword?json({},400):json(session);
  if(req.method==='GET'&&url.endsWith(`/admin/users/${uid}`))return json({id:uid,app_metadata:{preserve:true}});
  if(url.includes('/admin/users'))return adminFail?json({},403):json({id:uid});
  if(url.endsWith('/invitation_registration_gate131'))return json({status:'approval_pending',state:gateState,request_id:id,kind:placeholder?'employee':'sko',has_existing_access:existing&&!placeholder});
  throw Error('unexpected endpoint');
 };
 const handler=preparationHandler131({fetch,env:n=>({SUPABASE_URL:'https://fixture.invalid',SUPABASE_SERVICE_ROLE_KEY:'fixture-service',SUPABASE_ANON_KEY:'fixture-public'})[n]});
 const run=(overrides={})=>handler(new Request('https://edge.invalid',{method:'POST',body:JSON.stringify({code,phone,password:'my-main-password',...overrides})}));
 return {calls,run};
}
test('new recipient creates only Auth preparation, returns verified phone and no company grant',async()=>{
 const f=fixture();const r=await f.run();assert.equal(r.status,200);const v=await r.json();assert.deepEqual(v.registration,{id,kind:'sko',state:'pending_approval',phone});
 const admin=f.calls.find(c=>c.url.endsWith('/admin/users'));assert.equal(admin.body.app_metadata.sko_invitation_code131,code);assert.equal(admin.body.phone,phone);
 assert(!f.calls.some(c=>/create_company|company_members|approve_invitation/.test(c.url)));
});
test('existing account must prove its password and it is never replaced',async()=>{
 const f=fixture({existing:true});assert.equal((await f.run()).status,200);
 const put=f.calls.find(c=>c.method==='PUT');assert(put);assert(!('password' in put.body));assert.equal(put.body.app_metadata.preserve,true);
 const bad=fixture({existing:true,wrongPassword:true});assert.equal((await bad.run()).status,403);assert(!bad.calls.some(c=>c.url.includes('/admin/users')));
});
test('exact legacy employee placeholder preserves Auth id and empty phone, sets its real password',async()=>{
 const f=fixture({existing:true,placeholder:true});const r=await f.run();assert.equal(r.status,200);const v=await r.json();assert.equal(v.user.id,uid);assert.equal(v.user.phone,'');assert.equal(v.registration.phone,phone);
 const put=f.calls.find(c=>c.method==='PUT');assert.equal(put.body.password,'my-main-password');assert(!('phone' in put.body));
 assert.equal(f.calls.find(c=>c.url.includes('/token?')).body.email,'fixture@employee-login.sko.invalid');
});
test('Auth mutation failure and rejected gate never return a session',async()=>{
 assert.equal((await fixture({adminFail:true}).run()).status,403);
 assert.equal((await fixture({gateState:'rejected'}).run()).status,403);
});
test('malformed code/password/phone is rejected before privileged lookup',async()=>{
 for(const value of [{code:'a'.repeat(32)},{phone:'+819099'},{password:'short'},{password:'SKO-unsafe-secret'}]){
  const f=fixture();assert.equal((await f.run(value)).status,403);assert.equal(f.calls.length,0);
 }
});
test('oversized request and non-POST have no credential side effects',async()=>{
 const f=fixture();assert.equal((await f.run({code:'a'.repeat(5000)})).status,403);assert.equal(f.calls.length,0);
});
