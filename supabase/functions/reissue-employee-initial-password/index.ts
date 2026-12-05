import { newInitialCredential149 } from './initial_credential149.mjs';
import 'jsr:@supabase/functions-js/edge-runtime.d.ts';
import { initialPasswordRotationHandler } from './handler.mjs';
import { serverAccountAccess } from './_shared/account_access.mjs';
import { serverAccountActivity } from './_shared/account_activity.mjs';

const base = Deno.env.get('SUPABASE_URL') ?? '';
const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
async function fetchJson(path: string, token: string, body?: unknown, method = 'POST') {
  if (!base || !service) throw Error('configuration_unavailable');
  const response = await fetch(base + path, {
    method, redirect:'error', signal:AbortSignal.timeout(10000),
    headers:{apikey:service,Authorization:'Bearer '+token,'Content-Type':'application/json'},
    ...(body === undefined ? {} : {body:JSON.stringify(body)}),
  });
  if (!response.ok) throw Error('upstream_unconfirmed');
  return await response.json();
}
const serviceRpc = (name: string, args: unknown) => fetchJson('/rest/v1/rpc/'+name,service,args);
const access = serverAccountAccess(serviceRpc);
const activity = serverAccountActivity(serviceRpc);
Deno.serve(initialPasswordRotationHandler({
  async caller(req: Request) {
    const bearer=req.headers.get('authorization') ?? '';
    if (!bearer.startsWith('Bearer ')) return null;
    return await fetchJson('/auth/v1/user',bearer.slice(7),undefined,'GET');
  },
  allowed:(id: string)=>access(id),
  rpc:(req: Request,name: string,args: unknown)=>fetchJson('/rest/v1/rpc/'+name,(req.headers.get('authorization')??'').slice(7),args),
  claim:(op: string,actor: string)=>serviceRpc('claim_employee_initial_password_rotation',{p_operation_id:op,p_actor_id:actor}),
  async updatePassword(id: string,secret: string,op: string) {
    const result=await fetchJson('/auth/v1/admin/users/'+encodeURIComponent(id),service,
      {password:secret,app_metadata:{sko_initial_rotation_operation:op}},'PUT');
    return result?.id === id;
  },
  password: newInitialCredential149,
  beginActivity:(id: string)=>activity.begin(id,'create-employee-invite'),
  finishActivity:(id: string,operation: string)=>activity.finish(id,operation),
}));
