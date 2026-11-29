import {renderFinalBundle107,bytesBase64107,rendererVersion107,RenderDenied107} from './renderer.mjs';
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export function createFinalizeHandler107(backend,renderer,allowedOrigins,aggregate){
 return async request=>{
  const origin=request.headers.get('Origin');
  const headers={'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','Vary':'Origin'};
  if(origin&&allowedOrigins.includes(origin))headers['Access-Control-Allow-Origin']=origin;
  const reply=(value,status=200)=>new Response(JSON.stringify(value),{status,headers});
  if(origin&&!allowedOrigins.includes(origin))return reply({error:'origin_denied'},403);
  if(request.method==='OPTIONS')return new Response(null,{status:204,headers:{...headers,'Access-Control-Allow-Methods':'POST, OPTIONS','Access-Control-Allow-Headers':'authorization,apikey,content-type,x-client-info','Access-Control-Max-Age':'300'}});
  if(request.method!=='POST')return reply({error:'method_denied'},405);
  const bearer=request.headers.get('Authorization');if(!bearer||!/^Bearer [^\s]{20,8192}$/.test(bearer))return reply({error:'authentication_required'},401);
  let body;
  try{
   const reader=request.body?.getReader();if(!reader)return reply({error:'request_invalid'},400);
   const chunks=[];let total=0;
   while(true){const part=await reader.read();if(part.done)break;total+=part.value.length;if(total>5000000){await reader.cancel();return reply({error:'request_too_large'},413);}chunks.push(part.value);}
   const bytes=new Uint8Array(total);let at=0;for(const c of chunks){bytes.set(c,at);at+=c.length;}body=JSON.parse(new TextDecoder().decode(bytes));
  }catch{return reply({error:'request_invalid'},400);}
  if(!body||!uuid.test(body.company_id||'')||!uuid.test(body.handoff_id||'')||!uuid.test(body.operation_id||'')||!/^[-_A-Za-z0-9]{43}$/.test(body.render_token||''))return reply({error:'request_invalid'},400);
  const cid=body.company_id;
  try{
   // This RPC revalidates the normal host session, company edit permission,
   // employee authorization and immutable bundle before any service-role call.
   const capture=await backend.userRpc(bearer,{p_company_id:cid,p_action:body.resume===true?'tablet_resume':'tablet_capture',p_value:body});
   if(capture.company_id!==cid||capture.contract_version!==1||!uuid.test(capture.actor_id||'')||!uuid.test(capture.session_id||'')||!uuid.test(capture.worker_id||'')||!uuid.test(capture.capture_id||''))throw new Error('capture_identity_invalid');
   const input=await backend.renderRpc({p_company_id:cid,p_capture_id:capture.capture_id,p_render_token:body.render_token,p_action:'read'});
   let committed;
   if(input.already_committed===true)committed=input;
   else{
    const output=await renderer(input);
    committed=await backend.renderRpc({p_company_id:cid,p_capture_id:capture.capture_id,p_render_token:body.render_token,p_action:'commit',p_value:{renderer_version:rendererVersion107,capture_manifest_sha256:output.capture_manifest_sha256,pdf_base64:bytesBase64107(output.bytes),pdf_sha256:output.pdf_sha256}});
   }
   if(!uuid.test(committed.receipt_id||'')||!/^([a-f0-9]{64})$/.test(committed.pdf_sha256||''))throw new Error('receipt_invalid');
   if(typeof aggregate!=='function')throw new Error('aggregate_not_configured');
   await aggregate({company_id:cid,capture_kind:'employee',capture_id:capture.capture_id,render_token:body.render_token});
   // Revalidate live actor/SID after rendering before returning a receipt. The
   // final byte write is already immutable; a failed read leaves recovery pending.
   const status=await backend.userRpc(bearer,{p_company_id:cid,p_action:'tablet_result',p_value:{handoff_id:body.handoff_id}});
   if(status.actor_id!==capture.actor_id||status.session_id!==capture.session_id||status.worker_id!==capture.worker_id||status.company_id!==cid||status.receipt_id!==committed.receipt_id)throw new Error('receipt_scope_changed');
   if(status.stage==='finally_registered'&&!uuid.test(status.aggregate_receipt_id||''))throw new Error('aggregate_receipt_missing');
   return reply({...status,pdf_sha256:status.pdf_sha256??committed.pdf_sha256,registered_at:status.registered_at??committed.registered_at,finally_registered:status.stage==='finally_registered'});
  }catch(e){
   // No tokens, request bodies, signature images or employee data in logs/errors.
   if(e?.kind==='denied')return reply({error:'authorization_denied'},403);
   if(e?.kind==='conflict')return reply({error:'document_or_session_changed'},409);
   if(e instanceof RenderDenied107)return reply({error:'trusted_render_validation_failed',reason:e.message,finally_registered:false},422);
   return reply({error:'registration_result_unconfirmed',finally_registered:false},503);
  }
 };
}
export function createFinalizeBackend107(url,anon,service){
 async function rpc(name,args,headers){
  const r=await fetch(`${url}/rest/v1/rpc/${name}`,{method:'POST',headers:{...headers,'Content-Type':'application/json'},body:JSON.stringify(args),signal:AbortSignal.timeout(20000)});
  if(!r.ok){let code;try{code=(await r.json()).code;}catch{}const error=new Error('rpc_failed');error.kind=['42501','28000','PGRST301'].includes(code)||r.status===401||r.status===403?'denied':['40001','23505'].includes(code)?'conflict':'unavailable';throw error;}return r.json();
 }
 return{userRpc:(token,args)=>rpc('worker_document_warehouse104',args,{apikey:anon,Authorization:token}),renderRpc:args=>rpc('worker_document_render107',args,{apikey:service,Authorization:`Bearer ${service}`}),aggregateRpc:args=>rpc('worker_document_aggregate111',args,{apikey:service,Authorization:`Bearer ${service}`})};
}
