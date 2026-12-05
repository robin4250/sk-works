import { prepareResourceHandover141 } from './resource-handover141.mjs';
const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Cache-Control': 'no-store',
  'X-Content-Type-Options': 'nosniff',
};
export function preparationHandler131({ fetch: requestFetch = fetch, env }) {
  return async (request) => {
    const denied = () => Response.json({ error: 'invitation_preparation_unavailable' }, { status: 403, headers });
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (request.method !== 'POST') return new Response(null, { status: 405, headers });
    const origin = env('SUPABASE_URL'), serviceKey = env('SUPABASE_SERVICE_ROLE_KEY'), publicKey = env('SUPABASE_ANON_KEY');
    if (!origin || !serviceKey || !publicKey) return new Response(null, { status: 503, headers });
    const serviceHeaders = { apikey: serviceKey, ...(serviceKey.startsWith('sb_secret_') ? {} : { Authorization: `Bearer ${serviceKey}` }), 'Content-Type': 'application/json' };
    const rpc = async (name, body, token) => {
      const response = await requestFetch(`${origin}/rest/v1/rpc/${name}`, { method: 'POST', headers: token ? { apikey: publicKey, Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' } : serviceHeaders, body: JSON.stringify(body), redirect: 'error', signal: AbortSignal.timeout(10000) });
      if (!response.ok) throw Error('unavailable');
      return response.json();
    };
    const login = async (phone, password, email) => {
      const result = await requestFetch(`${origin}/auth/v1/token?grant_type=password`, { method: 'POST', headers: { apikey: publicKey, 'Content-Type': 'application/json' }, body: JSON.stringify(email ? { email, password } : { phone, password }), redirect: 'error', signal: AbortSignal.timeout(10000) });
      if (!result.ok) throw Error('unavailable');
      const session = await result.json();
      if (!session?.user?.id || typeof session.access_token !== 'string' || typeof session.refresh_token !== 'string') throw Error('unavailable');
      return session;
    };
    try {
      const reader = request.body?.getReader();
      if (!reader) return denied();
      const chunks = []; let size = 0;
      try {
        while (true) { const part = await reader.read(); if (part.done) break; size += part.value.byteLength; if (size > 4096) return denied(); chunks.push(part.value); }
      } finally { void reader.cancel().catch(() => {}); }
      const bytes = new Uint8Array(size); let offset = 0;
      for (const part of chunks) { bytes.set(part, offset); offset += part.byteLength; }
      const payload = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(bytes));
      const { phone, password } = payload; let code = payload.code; let legacyProof = null;
      if (typeof phone !== 'string' || !/^\+81(?:70|80|90)\d{8}$/.test(phone) || typeof password !== 'string' || password.length < 8 || new TextEncoder().encode(password).length > 72 || password.startsWith('SKO-') || typeof code !== 'string' || (!/^[a-f0-9]{48}$/.test(code) && !/^SKO-(?:B-)?[A-Za-z0-9-]{12,80}$/.test(code))) return denied();
      const digest = async value => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(value))), b => b.toString(16).padStart(2,'0')).join('');
      const ip = (request.headers.get('x-forwarded-for') ?? '').split(',')[0].trim();
      if (!await rpc('invitation_attempt131', {p_key: await digest(`phone:${phone}`)}) || !await rpc('invitation_attempt131', {p_key: await digest(`source:${ip}:${code}`)})) return denied();
      if (!/^[a-f0-9]{48}$/.test(code)) {
        let legacy;
        if (code.startsWith('SKO-B-')) {
          // Reissued legacy credentials authenticate by the verified phone in
          // any company. Alias-only bootstrap credentials keep their gateway.
          try { legacy = await login(phone, code); } catch { /* alias fallback */ }
          if (!legacy) {
          const response = await requestFetch(`${origin}/functions/v1/employee-first-login`, { method: 'POST', headers: { apikey: publicKey, Authorization: `Bearer ${publicKey}`, 'Content-Type': 'application/json' }, body: JSON.stringify({ phone, password: code }), redirect: 'error', signal: AbortSignal.timeout(15000) });
          if (!response.ok) return denied();
          legacy = await response.json();
          }
        } else legacy = await login(phone, code);
        if (!legacy?.user?.id || typeof legacy.access_token !== 'string') return denied();
        // Authenticate the current initial credential before issuing an alias.
        // Never mutate Auth before the invitation transaction is ready.
        legacyProof = legacy;
        const alias = await rpc('prepare_legacy_invitation131', {}, legacy.access_token);
        code = alias.code;
        if (typeof code !== 'string' || !/^[a-f0-9]{48}$/.test(code)) return denied();
      }
      const context = await rpc('invitation_preparation_context131', { p_code: code, p_phone: phone });
      if (typeof context?.id !== 'string' || !['employee','viewer','sko','trade'].includes(context.kind)) return denied();
      let userId = context.user_id; let session;
      if (legacyProof && (userId !== legacyProof.user.id ||
          !['employee', 'viewer'].includes(context.kind) ||
          context.state !== 'pending_registration')) return denied();
      let reservedId;
      if (!userId) {
        const reservation = await rpc('reserve_invitation_auth131', {p_code:code,p_phone:phone,p_user_id:crypto.randomUUID()});
        if (reservation.id !== context.id || typeof reservation.user_id !== 'string') return denied();
        reservedId=reservation.user_id;
      }
      // Existing accounts authenticate their real password; never reset it from
      // a phone match. Only exact precreated employee placeholders may set one.
      if (userId && context.can_set_password !== true && !legacyProof) {
        session = await login(phone, password, context.login_email);
        if (session.user.id !== userId) return denied();
      }
      await prepareResourceHandover141({rpc, requestFetch, origin, serviceHeaders, code, phone, context});
      let metadata = {};
      if (userId) {
        const response = await requestFetch(`${origin}/auth/v1/admin/users/${userId}`, { method: 'GET', headers: serviceHeaders, redirect: 'error', signal: AbortSignal.timeout(10000) });
        if (!response.ok) return denied();
        const old = await response.json();
        if (old.id !== userId) return denied();
        metadata = old.app_metadata ?? {};
      }
      // DB triggers validate this code and bind/prepare in the same Auth
      // transaction. Any failure rolls back user creation/password mutation.
      if (context.state === 'pending_registration') {
        const body = { ...(userId ? {} : { id: reservedId, phone, phone_confirm: true }), ...(!userId || context.can_set_password === true || legacyProof ? { password } : {}), app_metadata: { ...metadata, sko_invitation_registration131: context.id, sko_invitation_code131: code } };
        const response = await requestFetch(`${origin}/auth/v1/admin/users${userId ? `/${userId}` : ''}`, { method: userId ? 'PUT' : 'POST', headers: serviceHeaders, body: JSON.stringify(body), redirect: 'error', signal: AbortSignal.timeout(15000) });
        if (!response.ok) return denied();
        const user = await response.json();
        if (typeof user.id !== 'string' || (userId && user.id !== userId) || (!userId && user.id !== reservedId)) return denied();
        userId = user.id;
      }
      if (!session || context.can_set_password === true) session = await login(phone, password, context.login_email);
      if (session.user.id !== userId) return denied();
      // Re-read after token issuance; never return a session on an unconfirmed
      // bind, rejected/expired invitation, or an actor change.
      const gate = await rpc('invitation_registration_gate131', {}, session.access_token);
      if (gate.status !== 'approval_pending' || gate.request_id !== context.id || gate.kind !== context.kind || gate.state !== 'pending_approval') return denied();
      return Response.json({ ...session, registration: { id: context.id, kind: context.kind, state: 'pending_approval', phone } }, { status: 200, headers });
    } catch { return denied(); }
  };
}
