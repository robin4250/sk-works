import {bytesBase64107,RenderDenied107} from '../worker-document-finalize107/renderer.mjs';
import {rendererVersion110}from'./renderer.mjs';
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export function createRoleHandler110(backend,renderer,aggregate,origins){
 return async request=>{
  const origin=request.headers.get('Origin'),headers={'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','Vary':'Origin'};
  if(origin&&origins.includes(origin))headers['Access-Control-Allow-Origin']=origin;
  const reply=(value,status=200)=>new Response(JSON.stringify(value),{status,headers});
  if(origin&&!origins.includes(origin))return reply({error:'origin_denied'},403);
  if(request.method==='OPTIONS')return new Response(null,{status:204,headers:{...headers,'Access-Control-Allow-Methods':'POST, OPTIONS','Access-Control-Allow-Headers':'authorization,apikey,content-type,x-client-info'}});
  if(request.method!=='POST')return reply({error:'method_denied'},405);
  const token=request.headers.get('Authorization');if(!token||!/^Bearer [^\s]{20,8192}$/.test(token))return reply({error:'authentication_required'},401);
  let body;try{
   const reader=request.body?.getReader();if(!reader)throw new Error();const chunks=[];let size=0;
   while(true){const part=await reader.read();if(part.done)break;size+=part.value.length;if(size>16777216){await reader.cancel();return reply({error:'request_too_large'},413);}chunks.push(part.value);}
   const bytes=new Uint8Array(size);let offset=0;for(const c of chunks){bytes.set(c,offset);offset+=c.length;}body=JSON.parse(new TextDecoder().decode(bytes));
  }catch{return reply({error:'request_invalid'},400);}
  if(!body||!uuid.test(body.company_id||'')||!uuid.test(body.invitation_id||'')||!uuid.test(body.operation_id||'')||!/^[-_A-Za-z0-9]{43}$/.test(body.render_token||''))return reply({error:'request_invalid'},400);
  const cid=body.company_id;
  try{
   const capture=await backend.userRpc(token,{p_company_id:cid,p_action:body.resume===true?'role_resume':'role_capture',p_value:body});
   if(capture.company_id!==cid||capture.contract_version!==1||!uuid.test(capture.actor_id||'')||!uuid.test(capture.session_id||'')||!uuid.test(capture.worker_id||'')||!uuid.test(capture.capture_id||'')||capture.invitation_id!==body.invitation_id)throw new Error('identity_invalid');
   const input=await backend.renderRpc({p_company_id:cid,p_capture_id:capture.capture_id,p_render_token:body.render_token,p_action:'read'});
   let receipt=input;
   if(input.already_committed!==true){const output=await renderer(input);receipt=await backend.renderRpc({p_company_id:cid,p_capture_id:capture.capture_id,p_render_token:body.render_token,p_action:'commit',p_value:{renderer_version:rendererVersion110,capture_manifest_sha256:output.capture_manifest_sha256,pdf_base64:bytesBase64107(output.bytes),pdf_sha256:output.pdf_sha256,identity_decoded:output.identity_decoded,identity_sha256:output.identity_sha256}});}
   if(!uuid.test(receipt.receipt_id||'')||!/^[a-f0-9]{64}$/.test(receipt.pdf_sha256||''))throw new Error('receipt_invalid');
   const complete=await aggregate({company_id:cid,capture_kind:'role',capture_id:capture.capture_id,render_token:body.render_token});
   if(complete.finally_registered===true&&!uuid.test(complete.aggregate_receipt_id||''))throw new Error('aggregate_receipt_missing');
   const status=await backend.userRpc(token,{p_company_id:cid,p_action:'role_result',p_value:{invitation_id:body.invitation_id}});
   if(status.actor_id!==capture.actor_id||status.session_id!==capture.session_id||status.worker_id!==capture.worker_id||status.company_id!==cid||status.receipt_id!==receipt.receipt_id)throw new Error('receipt_scope_changed');
   return reply({...status,pdf_sha256:receipt.pdf_sha256,document_completed:complete.finally_registered===true,aggregate_receipt_id:complete.aggregate_receipt_id??null,
    stage:complete.finally_registered===true?'finally_registered':status.stage});
  }catch(e){
   if(e?.kind==='denied')return reply({error:'authorization_denied'},403);
   if(e?.kind==='conflict')return reply({error:'document_or_session_changed'},409);
   if(e instanceof RenderDenied107)return reply({error:'trusted_render_validation_failed',reason:e.message,document_completed:false},422);
   return reply({error:'registration_result_unconfirmed',document_completed:false},503);
  }
 };
}
export function createRoleBackend110(url,anon,service){
 async function rpc(name,args,headers){const r=await fetch(`${url}/rest/v1/rpc/${name}`,{method:'POST',headers:{...headers,'Content-Type':'application/json'},body:JSON.stringify(args),signal:AbortSignal.timeout(20000)});
 if(!r.ok){let code;try{code=(await r.json()).code;}catch{}throw Object.assign(new Error('rpc_failed'),{kind:['42501','28000','PGRST301'].includes(code)||r.status===401||r.status===403?'denied':['40001','23505'].includes(code)?'conflict':'unavailable'});}return r.json();}
 return{userRpc:(token,args)=>rpc('worker_document_warehouse104',args,{apikey:anon,Authorization:token}),renderRpc:args=>rpc('worker_document_role_render110',args,{apikey:service,Authorization:`Bearer ${service}`}),aggregateRpc:args=>rpc('worker_document_aggregate111',args,{apikey:service,Authorization:`Bearer ${service}`})};
}
