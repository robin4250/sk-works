import {test} from 'node:test';
import assert from 'node:assert/strict';
import {newInitialCredential149} from '../reissue-employee-initial-password/initial_credential149.mjs';
const uid='10000000-0000-4000-8000-000000000001',company='20000000-0000-4000-8000-000000000001',worker='30000000-0000-4000-8000-000000000001';
const phone='+819011111111',password='SKO-B-ABCDEFGHJKLMNP';
let counter=0;
async function fixture(opt={}){
 let handle;const calls=[];
 globalThis.Deno={env:{get:n=>({SKO_EMPLOYEE_BOOTSTRAP_ENABLED:'true',SUPABASE_URL:'https://synthetic.invalid',SUPABASE_SERVICE_ROLE_KEY:'synthetic-service',SUPABASE_ANON_KEY:'synthetic-public',SKO_EMPLOYEE_BOOTSTRAP_SECRET:'synthetic-bootstrap-secret-length-over-thirty-two',SKO_EMPLOYEE_BOOTSTRAP_COMPANY:company})[n]},serve:h=>{handle=h;}};
 globalThis.fetch=async(url,req)=>{
  calls.push({url,method:req.method});
  if(url.includes('employee_registration_invites?'))return Response.json([{id:uid,auth_user_id:uid,worker_id:worker,password_changed_at:opt.used?new Date().toISOString():null,worker:{id:worker,company_id:company,user_id:opt.wrongBinding?'other':uid,affiliation:'employee',status:'active'}}]);
  if(url.includes('/token?')){
   const b=JSON.parse(req.body);
   if(opt.wrongPassword || (opt.bootstrap && b.phone))return Response.json({}, {status:400});
   return Response.json({user:{id:opt.wrongUser?'other':uid,phone,app_metadata:opt.bootstrap?{sko_employee_bootstrap:true}:{sko_registration_type:opt.unrelated?'other':'employee_invite'}},access_token:'synthetic-access',refresh_token:'synthetic-refresh'});
  }
  throw Error('unexpected endpoint');
 };
 await import('./index.ts?fixture='+(++counter));
 const response=await handle(new Request('https://synthetic.invalid',{method:'POST',body:JSON.stringify({phone,password})}));
 return {response,calls};
}
test('current legacy initial credential authenticates the exact existing phone account',async()=>{const f=await fixture();assert.equal(f.response.status,200);assert.equal((await f.response.json()).user.id,uid);assert(f.calls.every(c=>c.method!=='PUT'));});
test('existing bootstrap alias still authenticates after phone lookup fails',async()=>{const f=await fixture({bootstrap:true});assert.equal(f.response.status,200);});
for(const [name,opt]of [['wrong credential',{wrongPassword:true}],['changed Auth binding',{wrongBinding:true}],['different authenticated user',{wrongUser:true}],['registration already started',{used:true}],['unrelated account type',{unrelated:true}]])test(name+' is rejected',async()=>{assert.equal((await fixture(opt)).response.status,403);});
test('new initial credentials match all existing client validators and are distinct',()=>{const values=new Set();for(let i=0;i<100;i++){const v=newInitialCredential149();assert.match(v,/^SKO-B-[ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789]{14}$/);values.add(v);}assert.equal(values.size,100);});
