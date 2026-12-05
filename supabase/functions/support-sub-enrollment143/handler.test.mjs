import test from 'node:test';
import assert from 'node:assert/strict';
import { supportEnrollmentHandler143 } from './handler.mjs';
const actor='11111111-1111-4111-8111-111111111111',sub='22222222-2222-4222-8222-222222222222',sid='33333333-3333-4333-8333-333333333333',aid='44444444-4444-4444-8444-444444444444',tempSid='55555555-5555-4555-8555-555555555555',cid='66666666-6666-4666-8666-666666666666';
const jwt=(id,session=sid)=>'fixture.'+Buffer.from(JSON.stringify({sub:id,session_id:session,role:'authenticated',exp:Math.floor(Date.now()/1000)+900})).toString('base64url')+'.fixture';
const payload={sub_id:sub,main_password:'fixture-primary',secondary_password:'fixture-secondary',new_password:'fixture-new-password'};
const response=(x,status=200)=>new Response(JSON.stringify(x),{status});
function harness(options={}){
 const calls=[];let creates=0;
 const fn=supportEnrollmentHandler143({baseUrl:'https://fixture.invalid',publicKey:'fixture-public',serviceKey:'sb_secret_fixture',fetcher:async(url,init={})=>{
  const path=new URL(url).pathname+new URL(url).search;const data=init.body?JSON.parse(init.body):null;calls.push({path,method:init.method??'GET',data});
  if(path==='/auth/v1/user')return response({id:actor,phone:'+819000000000',is_anonymous:false});
  if(path==='/auth/v1/token?grant_type=password'){
   if(data.phone){if(options.primaryFails)return response({},400);return response({user:{id:actor},access_token:jwt(actor,options.sameSession?sid:tempSid)});}
   if(options.subPasswordFails)return response({},400);return response({user:{id:aid},access_token:jwt(aid,tempSid)});
  }
  if(path==='/auth/v1/logout?scope=local')return response({});
  if(path==='/rest/v1/rpc/verify_secondary_password')return response(!options.secondaryFails);
  if(path==='/rest/v1/rpc/support_enrollment_context143')return response({protocol:'sko-support-enrollment-v1',sub_id:sub,actor_id:options.wrongActor?aid:actor,session_id:sid,company_id:cid,auth_user_id:aid,login_email:`support-${aid}@subid.skojapan.invalid`,display_name:'サポートID（齊藤）'});
  if(path===`/auth/v1/admin/users/${aid}`)return options.existing?response({id:aid,email:`support-${aid}@subid.skojapan.invalid`,app_metadata:{sko_support_sub_id:options.wrongSub?cid:sub}}):response({},404);
  if(path==='/auth/v1/admin/users'){creates++;return response({id:aid});}
  if(path==='/rest/v1/rpc/complete_support_enrollment143')return response({protocol:'sko-support-enrollment-v1',sub_id:sub,company_id:cid,actor_id:actor,credential_state:'ready',access_effective:options.unexpectedAccess??false});
  throw Error('unexpected fixture request '+path);
 }});
 return {fn,calls,creates:()=>creates};
}
const request=(body=payload,origin='https://app.skojapan.com')=>new Request('https://fixture.invalid/setup',{method:'POST',headers:{Authorization:'Bearer '+jwt(actor),Origin:origin,'Content-Type':'application/json'},body:JSON.stringify(body)});
test('sets a distinct per-company identity only after both main credentials',async()=>{const h=harness();const r=await h.fn(request());assert.equal(r.status,200);assert.equal(h.creates(),1);assert.equal(h.calls.filter(x=>x.path.includes('logout')).length,2);const b=await r.json();assert.equal(b.access_effective,false);assert.ok(!JSON.stringify(b).includes('fixture-new-password'));const create=h.calls.find(x=>x.path==='/auth/v1/admin/users').data;assert.equal(create.user_metadata.display_name,'サポートID（齊藤）');assert.equal(create.id,aid);assert.equal(create.app_metadata.sko_support_sub_id,sub);});
for(const [name,opt] of Object.entries({primaryFails:{primaryFails:true},secondaryFails:{secondaryFails:true},sameSession:{sameSession:true},wrongActor:{wrongActor:true}}))test('denies '+name+' without creating credentials',async()=>{const h=harness(opt);assert.equal((await h.fn(request())).status,403);assert.equal(h.creates(),0);assert.ok(!h.calls.some(x=>x.path.includes('complete_support')));});
test('rejects foreign Origin',async()=>{const h=harness();assert.equal((await h.fn(request(payload,'https://evil.invalid'))).status,403);assert.equal(h.calls.length,0);});
test('rejects extra actor and client auth identity parameters',async()=>{const h=harness();assert.equal((await h.fn(request({...payload,actor_id:aid}))).status,400);assert.equal(h.creates(),0);});
test('short passwords cannot create an Auth identity',async()=>{const h=harness();assert.equal((await h.fn(request({...payload,new_password:'short'}))).status,400);assert.equal(h.creates(),0);});
test('failed creation resumes existing identity without any password update',async()=>{const h=harness({existing:true});assert.equal((await h.fn(request())).status,200);assert.equal(h.creates(),0);assert.ok(!h.calls.some(x=>x.method==='PUT'||x.method==='PATCH'));});
test('existing identity with another sub marker is rejected',async()=>{const h=harness({existing:true,wrongSub:true});assert.equal((await h.fn(request())).status,403);assert.equal(h.creates(),0);});
test('wrong reserved-sub password cannot complete or reset',async()=>{const h=harness({existing:true,subPasswordFails:true});assert.equal((await h.fn(request())).status,403);assert.ok(!h.calls.some(x=>x.path.includes('complete_support')));assert.ok(!h.calls.some(x=>x.method==='PUT'||x.method==='PATCH'));});
test('setup endpoint refuses an unexpected business access grant',async()=>{const h=harness({unexpectedAccess:true});assert.equal((await h.fn(request())).status,403);});
