const allowedBuckets = new Set(['worker-documents', 'qualification-certificates']);
const allowedOrigins = new Set(['https://app.skojapan.com', 'https://skojapan.com', 'https://www.skojapan.com']);
export function createThumbnailHandler(backend, resize) {
  return async (request) => {
    const origin = request.headers.get('origin');
    const headers = {'Cache-Control':'no-store', 'Vary':'Origin'};
    if (origin && !allowedOrigins.has(origin)) return new Response(null,{status:403,headers});
    if (origin) headers['Access-Control-Allow-Origin']=origin;
    headers['Access-Control-Allow-Headers']='authorization, apikey, content-type, x-client-info';
    headers['Access-Control-Allow-Methods']='POST, OPTIONS';
    if(request.method==='OPTIONS') return new Response(null,{status:204,headers});
    if(request.method!=='POST') return new Response(null,{status:405,headers});
    try {
      const token=request.headers.get('authorization');
      if(!token?.startsWith('Bearer ') || token.length>18000) return new Response(null,{status:401,headers});
      if(Number(request.headers.get('content-length')||0)>4096) return new Response(null,{status:413,headers});
      const body=await request.text();
      if(body.length>4096) return new Response(null,{status:413,headers});
      const {bucket,path}=JSON.parse(body);
      if(!allowedBuckets.has(bucket) || typeof path!=='string' || path.length>1024 || path.split('/').some(p=>!p||p==='.'||p==='..') || /[\\%?#:\x00-\x1f]/.test(path)) return new Response(null,{status:400,headers});
      // The original object is checked with the caller's JWT, never the service key.
      // Even a cache hit must pass live Storage RLS and session/account checks.
      const original=await backend.authorize(token,bucket,path);
      if(!original) return new Response(null,{status:403,headers});
      if(path.toLowerCase().endsWith('.pdf')) return new Response(null,{status:204,headers});
      const version=JSON.stringify([original.id,original.version,original.updated_at,original.last_modified,original.metadata]);
      let bytes=await backend.cached(bucket,path,version);
      if(!bytes){
        const source=await backend.download(token,bucket,path);
        if(source.length>20*1024*1024) return new Response(null,{status:413,headers});
        bytes=await resize(source);
        if(!bytes.length||bytes.length>160000) throw new Error('thumbnail_size');
        const fresh=await backend.authorize(token,bucket,path);
        if(!fresh || JSON.stringify([fresh.id,fresh.version,fresh.updated_at,fresh.last_modified,fresh.metadata])!==version) return new Response(null,{status:409,headers});
        await backend.save(bucket,path,version,bytes);
      }
      return new Response(bytes,{status:200,headers:{...headers,'Content-Type':'application/octet-stream','Content-Length':String(bytes.length)}});
    }catch(_){return new Response(null,{status:503,headers});}
  };
}
