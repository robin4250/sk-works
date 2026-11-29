import {Image} from 'npm:imagescript@4.0.1';
import {createThumbnailHandler} from './handler.mjs';
const url=Deno.env.get('SUPABASE_URL')!,anon=Deno.env.get('SUPABASE_ANON_KEY')!,service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const encoded=(bucket:string,path:string)=>[bucket,...path.split('/')].map(encodeURIComponent).join('/');
const userHeaders=(token:string)=>({apikey:anon,Authorization:token});
const serviceHeaders={apikey:service,Authorization:`Bearer ${service}`,'Content-Type':'application/json'};
const encode=(bytes:Uint8Array)=>{let text='';for(let i=0;i<bytes.length;i+=8192)text+=String.fromCharCode(...bytes.subarray(i,i+8192));return btoa(text);};
const decode=(text:string)=>Uint8Array.from(atob(text),c=>c.charCodeAt(0));
async function cache(action:string,bucket:string,path:string,version:string,bytes?:Uint8Array){
 const r=await fetch(url+'/rest/v1/rpc/document_thumbnail_cache109',{method:'POST',headers:serviceHeaders,body:JSON.stringify({p_action:action,p_bucket:bucket,p_path:path,p_version:version,p_jpeg:bytes?encode(bytes):null})});
 if(!r.ok)throw new Error('cache_unavailable');return r.json();
}
Deno.serve(createThumbnailHandler({
 async authorize(token:string,bucket:string,path:string){const r=await fetch(url+'/storage/v1/object/info/authenticated/'+encoded(bucket,path),{headers:userHeaders(token)});if(!r.ok)return null;return r.json();},
 async download(token:string,bucket:string,path:string){const r=await fetch(url+'/storage/v1/object/authenticated/'+encoded(bucket,path),{headers:userHeaders(token)});if(!r.ok)throw new Error('original_denied');if(Number(r.headers.get('content-length')||0)>20971520)throw new Error('original_size');return new Uint8Array(await r.arrayBuffer());},
 async cached(bucket:string,path:string,version:string){const v=await cache('get',bucket,path,version);return typeof v==='string'?decode(v):null;},
 async save(bucket:string,path:string,version:string,bytes:Uint8Array){await cache('put',bucket,path,version,bytes);},
},async(bytes:Uint8Array)=>{
 const image=await Image.decode(bytes,{maxPixels:40000000});
 if(image.width*image.height>40000000)throw new Error('image_size');
 const factor=Math.min(1,240/image.width,180/image.height);
 image.resize(Math.max(1,Math.round(image.width*factor)),Math.max(1,Math.round(image.height*factor)));
 return image.encodeJPEG({quality:65,background:0xffffffff});
}));
