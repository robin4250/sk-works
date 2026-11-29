import {WarehouseDenied,WarehouseUnavailable,type Asset,type Backend} from './handler.ts';
export function createBackend(url:string,anon:string,service:string,inspect:(bytes:Uint8Array,mime:string)=>Promise<unknown>):Backend{
const userHeaders=(token:string)=>({apikey:anon,Authorization:token,'Content-Type':'application/json'});
const storageHeaders=()=>({apikey:service,Authorization:`Bearer ${service}`});
return {
 async user(token){const r=await fetch(url+'/auth/v1/user',{headers:userHeaders(token)});if(!r.ok){if(r.status===401||r.status===403)throw new WarehouseDenied('auth');throw new WarehouseUnavailable('auth');}const a=await r.json();if(typeof a.id!=='string'||a.is_anonymous)throw new WarehouseDenied('auth');return a.id;},
 async access(token,cid,id,write){const r=await fetch(url+'/rest/v1/rpc/document_warehouse_asset_access87',{method:'POST',headers:userHeaders(token),body:JSON.stringify({p_company_id:cid,p_asset_id:id,p_write:write})});if(!r.ok){let e:Record<string,unknown>={};try{e=await r.json();}catch{}if(r.status===401||r.status===403||['42501','28000','PGRST301'].includes(String(e.code)))throw new WarehouseDenied('access');throw new WarehouseUnavailable('access');}return await r.json();},
 async upload(a:Asset,bytes,metadata){const r=await fetch(url+'/storage/v1/object/'+a.bucket+'/'+a.object_name,{method:'POST',headers:{...storageHeaders(),'Content-Type':a.mime,'x-upsert':'false','x-metadata':btoa(JSON.stringify(metadata)),'cache-control':'no-store'},body:bytes});if(!r.ok)throw new WarehouseUnavailable('upload');},
 async download(a:Asset){const r=await fetch(url+'/storage/v1/object/authenticated/'+a.bucket+'/'+a.object_name,{headers:storageHeaders(),cache:'no-store'});if(!r.ok)throw new WarehouseUnavailable('download');return new Uint8Array(await r.arrayBuffer());},
 async inspect(bytes,mime){return inspect(bytes,mime);}
};
}
