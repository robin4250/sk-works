const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const allowedOrigin='https://app.skojapan.com';
const headers={'Content-Type':'application/json','Cache-Control':'no-store','Access-Control-Allow-Origin':allowedOrigin,'Access-Control-Allow-Headers':'authorization, apikey, content-type, x-client-info','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin'};
const reply=(status,data)=>new Response(JSON.stringify(data),{status,headers});
const claims=t=>JSON.parse(atob(t.split('.')[1].replaceAll('-','+').replaceAll('_','/')));
async function bounded(req){
 if(Number(req.headers.get('content-length')??0)>8192)throw Error();
 const reader=req.body?.getReader();if(!reader)throw Error();let size=0,timer;const parts=[];
 const timeout=new Promise((_,reject)=>{timer=setTimeout(()=>{void reader.cancel().catch(()=>{});reject(Error());},10000);});
 try{while(true){const {done,value}=await Promise.race([reader.read(),timeout]);if(done)break;size+=value.byteLength;if(size>8192){await reader.cancel();throw Error();}parts.push(value);}}finally{clearTimeout(timer);reader.releaseLock();}
 const bytes=new Uint8Array(size);let off=0;for(const p of parts){bytes.set(p,off);off+=p.length;}return JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes));
}

export function supportEnrollmentHandler143({baseUrl,publicKey,serviceKey,fetcher=fetch}){
 const base=baseUrl?.replace(/\/$/,'');
 const call=(path,options)=>fetcher(base+path,{...options,redirect:'error',signal:AbortSignal.timeout(15000)});
 const serviceHeaders={apikey:serviceKey,'Content-Type':'application/json',...(!serviceKey?.startsWith('sb_secret_')?{Authorization:'Bearer '+serviceKey}:{})};
 const publicHeaders={apikey:publicKey,'Content-Type':'application/json'};
 return async req=>{
  const origin=req.headers.get('origin');if(origin&&origin!==allowedOrigin)return reply(403,{error:'support_setup_unavailable'});
  if(req.method==='OPTIONS')return new Response(null,{status:204,headers});
  if(req.method!=='POST')return reply(405,{error:'method_not_allowed'});
  if(!base||!publicKey||!serviceKey)return reply(503,{error:'support_setup_unavailable'});
  const authorization=req.headers.get('authorization');if(!authorization?.startsWith('Bearer '))return reply(401,{error:'authentication_required'});
  let user,session,payload,context,temp;
  const actorHeaders={...publicHeaders,Authorization:authorization};
  const deny=()=>reply(403,{error:'support_setup_unavailable'});
  try{
   const u=await call('/auth/v1/user',{headers:actorHeaders});if(!u.ok)return deny();user=await u.json();const c=claims(authorization.slice(7));
   if(!UUID.test(user?.id??'')||user.is_anonymous===true||c.sub!==user.id||c.role!=='authenticated'||!UUID.test(c.session_id??'')||c.is_anonymous===true||!(c.exp*1000>Date.now()))return deny();session=c.session_id;
   payload=await bounded(req);
   if(!payload||Object.keys(payload).sort().join(',')!=='main_password,new_password,secondary_password,sub_id'||!UUID.test(payload.sub_id??'')
    ||typeof payload.main_password!=='string'||!payload.main_password.length||payload.main_password.length>1024
    ||typeof payload.secondary_password!=='string'||!payload.secondary_password.length||payload.secondary_password.length>1024
    ||typeof payload.new_password!=='string'||payload.new_password.length<12||payload.new_password===payload.main_password||payload.new_password===payload.secondary_password||new TextEncoder().encode(payload.new_password).length>72)return reply(400,{error:'invalid_request'});
   // Reauthentication uses the exact main identity already authenticated above.
   const identity=user.phone?{phone:user.phone}:user.email?{email:user.email}:null;if(!identity)return deny();
   const verify=await call('/auth/v1/token?grant_type=password',{method:'POST',headers:publicHeaders,body:JSON.stringify({...identity,password:payload.main_password})});
   if(!verify.ok)return deny();temp=await verify.json();let tc=claims(temp.access_token);
   if(temp.user?.id!==user.id||tc.sub!==user.id||!UUID.test(tc.session_id??'')||tc.session_id===session)return deny();
   const logout=await call('/auth/v1/logout?scope=local',{method:'POST',headers:{...publicHeaders,Authorization:'Bearer '+temp.access_token}});if(!logout.ok)return deny();temp=null;
   const sec=await call('/rest/v1/rpc/verify_secondary_password',{method:'POST',headers:actorHeaders,body:JSON.stringify({p_password:payload.secondary_password})});
   if(!sec.ok||await sec.json()!==true)return deny();
   const ctx=await call('/rest/v1/rpc/support_enrollment_context143',{method:'POST',headers:actorHeaders,body:JSON.stringify({p_sub_id:payload.sub_id})});if(!ctx.ok)return deny();context=await ctx.json();
   if(context.protocol!=='sko-support-enrollment-v1'||context.sub_id!==payload.sub_id||context.actor_id!==user.id||context.session_id!==session||!UUID.test(context.auth_user_id??'')||context.auth_user_id===user.id||context.login_email!==`support-${context.auth_user_id}@subid.skojapan.invalid`||typeof context.display_name!=='string')return deny();
   const existing=await call('/auth/v1/admin/users/'+context.auth_user_id,{headers:serviceHeaders});
   if(existing.status===404){
    const created=await call('/auth/v1/admin/users',{method:'POST',headers:serviceHeaders,body:JSON.stringify({id:context.auth_user_id,email:context.login_email,email_confirm:true,password:payload.new_password,app_metadata:{sko_support_sub_id:context.sub_id},user_metadata:{display_name:context.display_name}})});
    if(!created.ok)return deny();const cu=await created.json();if(cu.id!==context.auth_user_id)return deny();
   }else{
    if(!existing.ok)return deny();const eu=await existing.json();if(eu.id!==context.auth_user_id||eu.email!==context.login_email||eu.app_metadata?.sko_support_sub_id!==context.sub_id)return deny();
    // Resume a failed creation without ever resetting an existing password.
   }
   const login=await call('/auth/v1/token?grant_type=password',{method:'POST',headers:publicHeaders,body:JSON.stringify({email:context.login_email,password:payload.new_password})});if(!login.ok)return deny();temp=await login.json();tc=claims(temp.access_token);
   if(temp.user?.id!==context.auth_user_id||tc.sub!==context.auth_user_id||!UUID.test(tc.session_id??'')||tc.session_id===session)return deny();
   const cleanup=await call('/auth/v1/logout?scope=local',{method:'POST',headers:{...publicHeaders,Authorization:'Bearer '+temp.access_token}});if(!cleanup.ok)return deny();temp=null;
   const complete=await call('/rest/v1/rpc/complete_support_enrollment143',{method:'POST',headers:serviceHeaders,body:JSON.stringify({p_sub_id:context.sub_id,p_actor:user.id,p_session:session,p_auth_user:context.auth_user_id})});if(!complete.ok)return deny();
   const data=await complete.json();if(data.protocol!=='sko-support-enrollment-v1'||data.sub_id!==context.sub_id||data.actor_id!==user.id||data.credential_state!=='ready'||data.access_effective!==false)return deny();
   return reply(200,data);
  }catch{return deny();}finally{
   if(temp?.access_token){try{const c=claims(temp.access_token);if(c.sub===temp.user?.id&&UUID.test(c.session_id??'')&&c.session_id!==session)await call('/auth/v1/logout?scope=local',{method:'POST',headers:{...publicHeaders,Authorization:'Bearer '+temp.access_token}});}catch{}}
   payload=null;temp=null;
  }
 };
}
