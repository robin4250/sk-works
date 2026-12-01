import { createRemoteJWKSet, importPKCS8, jwtVerify, SignJWT } from 'npm:jose@6.1.0';
import { allowedOrigins, validInvite, verifiedGoogleIdentity, membershipMatches } from './validation.ts';

const googleKeys = createRemoteJWKSet(new URL('https://www.googleapis.com/oauth2/v3/certs'));
const groupEmail = 'sko-testers@skojapan.com';
const serviceEmail = 'sko-tester-enrollment@sko-tester-enrollment.iam.gserviceaccount.com';
const googleBase = 'https://cloudidentity.googleapis.com/v1/';
let cachedAccess: { value: string; until: number } | undefined;
class EnrollmentError extends Error {
  constructor(public code: string, public status = 400) { super(code); }
}
async function rpc(name: string, body: Record<string, unknown>) {
  const response = await fetch(Deno.env.get('SUPABASE_URL') + '/rest/v1/rpc/' + name, {
    method: 'POST', headers: {
      apikey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
      Authorization: 'Bearer ' + Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
      'Content-Type': 'application/json',
    }, body: JSON.stringify(body), signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    const code = ['invitation_unavailable','too_many_attempts','challenge_expired','identity_mismatch']
      .find(value => error.message === value);
    throw new EnrollmentError(code ?? 'registration_unavailable', code === 'too_many_attempts' ? 429 : 400);
  }
  return await response.json();
}
async function accessToken() {
  if (cachedAccess && cachedAccess.until > Date.now()) return cachedAccess.value;
  const account = JSON.parse(Deno.env.get('ANDROID_TESTER_SERVICE_ACCOUNT131')!);
  if (account.client_email !== serviceEmail || account.token_uri !== 'https://oauth2.googleapis.com/token') {
    throw new EnrollmentError('configuration_unavailable',503);
  }
  const key = await importPKCS8(account.private_key,'RS256');
  const assertion = await new SignJWT({ scope: 'https://www.googleapis.com/auth/cloud-identity.groups' })
    .setProtectedHeader({alg:'RS256',typ:'JWT'}).setIssuer(serviceEmail)
    .setAudience('https://oauth2.googleapis.com/token').setIssuedAt().setExpirationTime('5m').sign(key);
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method:'POST', headers:{'Content-Type':'application/x-www-form-urlencoded'},
    body:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion}),
    signal:AbortSignal.timeout(8000),
  });
  const data = await response.json();
  if (!response.ok || typeof data.access_token !== 'string') throw new EnrollmentError('group_unavailable',503);
  cachedAccess={value:data.access_token,until:Date.now()+Math.min(Number(data.expires_in)||300,3000)*1000};
  return cachedAccess.value;
}
async function google(path: string, token: string, body?: Record<string,unknown>) {
  const response=await fetch(googleBase+path,{
    method:body?'POST':'GET', headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},
    ...(body?{body:JSON.stringify(body)}:{}), signal:AbortSignal.timeout(8000),
  });
  return { status:response.status, ok:response.ok, data:await response.json().catch(()=>({})) };
}
async function ensureMember(email: string) {
  const token=await accessToken();
  const group=await google('groups:lookup?'+new URLSearchParams({'groupKey.id':groupEmail}),token);
  if (!group.ok || !/^groups\/[A-Za-z0-9_-]+$/.test(group.data.name ?? '')) throw new EnrollmentError('group_unavailable',503);
  const parent=group.data.name;
  async function member() {
    const lookup=await google(parent+'/memberships:lookup?'+new URLSearchParams({'memberKey.id':email}),token);
    if (lookup.status===404) return false;
    if (!lookup.ok || !new RegExp('^'+parent+'/memberships/[A-Za-z0-9_-]+$').test(lookup.data.name??'')) {
      throw new EnrollmentError('group_unavailable',503);
    }
    const result=await google(lookup.data.name,token);
    if (!result.ok) throw new EnrollmentError('group_unavailable',503);
    return membershipMatches(result.data,email);
  }
  if (await member()) return;
  const created=await google(parent+'/memberships',token,{preferredMemberKey:{id:email},roles:[{name:'MEMBER'}]});
  if (!created.ok && created.status!==409) throw new EnrollmentError('group_unavailable',503);
  // A successful POST can be asynchronous. Never equate 409 or an operation with membership.
  if (!(await member())) throw new EnrollmentError('membership_pending',409);
}
Deno.serve(async request => {
  const origin=request.headers.get('origin')??'';
  const headers:Record<string,string>={ 'Content-Type':'application/json','Cache-Control':'no-store',Vary:'Origin' };
  if (!allowedOrigins.has(origin)) return new Response('{}',{status:403,headers});
  Object.assign(headers,{'Access-Control-Allow-Origin':origin,'Access-Control-Allow-Headers':'content-type,apikey,authorization','Access-Control-Allow-Methods':'POST, OPTIONS'});
  if (request.method==='OPTIONS') return new Response(null,{status:204,headers});
  const respond=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers});
  if (request.method!=='POST') return respond({error:'method_not_allowed'},405);
  let claimed: {email:string; nonce:string}|undefined;
  try {
    if (Deno.env.get('ANDROID_TESTER_ENROLLMENT_ENABLED131')!=='true' ||
        !Deno.env.get('ANDROID_TESTER_GOOGLE_CLIENT_ID131') || !Deno.env.get('ANDROID_TESTER_SERVICE_ACCOUNT131')) {
      throw new EnrollmentError('registration_preparing',503);
    }
    const raw=await request.text();
    if (raw.length>16000) throw new EnrollmentError('request_too_large',413);
    const input=JSON.parse(raw);
    if (!validInvite(input.invite)) throw new EnrollmentError('invitation_unavailable');
    if (input.action==='challenge') {
      const data=await rpc('android_tester_challenge131',{p_code:input.invite});
      return respond({...data,client_id:Deno.env.get('ANDROID_TESTER_GOOGLE_CLIENT_ID131')});
    }
    if (input.action!=='enroll' || input.consent!==true || typeof input.credential!=='string' || input.credential.length>12000) {
      throw new EnrollmentError('invalid_request');
    }
    const {payload}=await jwtVerify(input.credential,googleKeys,{
      audience:Deno.env.get('ANDROID_TESTER_GOOGLE_CLIENT_ID131'),
      issuer:['accounts.google.com','https://accounts.google.com'],algorithms:['RS256'],maxTokenAge:'10m',
    });
    if (typeof payload.nonce!=='string' || !/^[0-9a-f-]{36}$/.test(payload.nonce)) throw new EnrollmentError('challenge_expired');
    const identity=verifiedGoogleIdentity(payload);
    const result=await rpc('android_tester_claim131',{p_code:input.invite,p_nonce:payload.nonce,p_email:identity.email,p_subject:identity.subject});
    if (result.state!=='claimed') return respond({error:'membership_pending'},409);
    claimed={email:identity.email,nonce:payload.nonce};
    await ensureMember(identity.email);
    const saved=await rpc('android_tester_finish131',{p_email:identity.email,p_nonce:payload.nonce,p_success:true});
    if (saved!==true) throw new EnrollmentError('membership_pending',409);
    const ready=Deno.env.get('ANDROID_TESTER_CLOSED_RELEASE_READY131')==='true';
    return respond({state:ready?'ready':'waiting_release',email:identity.email,
      ...(ready?{download_url:'https://play.google.com/apps/testing/com.skworks.sko?hl=ja'}:{})});
  } catch(error) {
    if (claimed) await rpc('android_tester_finish131',{p_email:claimed.email,p_nonce:claimed.nonce,p_success:false}).catch(()=>{});
    const known=error instanceof EnrollmentError;
    return respond({error:known?error.code:'identity_or_registration_failed'},known?error.status:400);
  }
});
