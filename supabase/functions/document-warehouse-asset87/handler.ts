export class WarehouseDenied extends Error{}
export class WarehouseUnavailable extends Error{}
export type Asset = {contract_version:number;company_id:string;actor_id:string;session_id:string;asset_id:string;bucket:string;object_name:string;size:number;mime:string;sha256:string|null;inline_base64?:string|null};
export type Backend = {user(token:string):Promise<string>;access(token:string,cid:string,id:string,write:boolean):Promise<Asset>;upload(a:Asset,bytes:Uint8Array,metadata:Record<string,unknown>):Promise<void>;download(a:Asset):Promise<Uint8Array>;inspect(bytes:Uint8Array,mime:string):Promise<unknown>};
const uuid=(s:string)=>/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(s);
const headers={'Cache-Control':'no-store, max-age=0','Pragma':'no-cache','X-Content-Type-Options':'nosniff','Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization,apikey,content-type,x-company-id,x-asset-id','Access-Control-Allow-Methods':'GET, POST, OPTIONS'};
const json=(code:number,body:unknown)=>new Response(JSON.stringify(body),{status:code,headers:{...headers,'Content-Type':'application/json'}});
export function createHandler(b:Backend){return async(request:Request):Promise<Response>=>{
 if(request.method==='OPTIONS')return new Response(null,{status:204,headers});
 if(!['GET','POST'].includes(request.method))return json(405,{error:'warehouse_method_invalid'});
 const bearer=request.headers.get('authorization')??'',cid=request.headers.get('x-company-id')??'',id=request.headers.get('x-asset-id')??'';
 if(!/^Bearer [^\s]+$/.test(bearer)||!uuid(cid)||!uuid(id))return json(401,{error:'warehouse_asset_denied'});
 try{
  const actor=await b.user(bearer),write=request.method==='POST';let a=await b.access(bearer,cid,id,write);
  const check=(x:Asset)=>{if(x.contract_version!==1||x.company_id!==cid||x.asset_id!==id||x.actor_id!==actor||!uuid(x.session_id)||x.bucket!=='document-warehouse87'||x.object_name!==`${cid}/${id}`||!Number.isSafeInteger(x.size)||x.size<1||x.size>20971520||!['application/pdf','image/png','image/jpeg'].includes(x.mime))throw new WarehouseDenied('scope');};check(a);
  let bytes:Uint8Array;
  if(write){
   if(request.headers.get('content-type')?.split(';')[0]!==a.mime)return json(400,{error:'warehouse_asset_type_invalid'});
   if(!request.body)return json(400,{error:'warehouse_asset_empty'});
   const reader=request.body.getReader(),parts:Uint8Array[]=[];let n=0;for(;;){const p=await reader.read();if(p.done)break;n+=p.value.byteLength;if(n>a.size||n>20971520){await reader.cancel();return json(413,{error:'warehouse_asset_size_invalid'});}parts.push(p.value);}if(n!==a.size)return json(400,{error:'warehouse_asset_size_invalid'});
   bytes=new Uint8Array(n);let off=0;for(const p of parts){bytes.set(p,off);off+=p.length;}
   let geometry:unknown;try{geometry=await b.inspect(bytes,a.mime);}catch{return json(400,{error:'warehouse_asset_content_invalid'});}const hash=[...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))].map(x=>x.toString(16).padStart(2,'0')).join('');
   const current=await b.access(bearer,cid,id,true);check(current);if(current.session_id!==a.session_id||current.size!==a.size||current.mime!==a.mime)throw new WarehouseDenied('scope');
   await b.upload(a,bytes,{warehouse_asset_id:id,server_sha256:hash,page_geometry:geometry});
   const post=await b.access(bearer,cid,id,true);check(post);if(post.session_id!==a.session_id)throw new WarehouseDenied('scope');
   return json(200,{asset_id:id,sha256:hash,size:n,mime:a.mime,page_geometry:geometry});
  }
  if(a.inline_base64){const text=atob(a.inline_base64.replace(/\s/g,''));bytes=Uint8Array.from(text,x=>x.charCodeAt(0));}else bytes=await b.download(a);
  if(bytes.length!==a.size)throw new WarehouseUnavailable('integrity');const hash=[...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))].map(x=>x.toString(16).padStart(2,'0')).join('');if(hash!==a.sha256)throw new WarehouseUnavailable('integrity');
  const current=await b.access(bearer,cid,id,false);check(current);if(current.session_id!==a.session_id||current.sha256!==hash)throw new WarehouseDenied('scope');
  return new Response(bytes,{headers:{...headers,'Content-Type':a.mime,'Content-Disposition':`inline; filename="${id}${a.mime==='application/pdf'?'.pdf':a.mime==='image/png'?'.png':'.jpg'}"`}});
 }catch(e){return e instanceof WarehouseDenied?json(403,{error:'warehouse_asset_denied'}):json(503,{error:'warehouse_asset_temporarily_unavailable'});}
};}
