import { employeeBootstrapEmail } from '../_shared/employee_bootstrap_email.mjs';

function json(body: unknown, status: number) {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

function eligibleInvite(rows: unknown, company: string) {
  if (!Array.isArray(rows) || rows.length !== 1) return null;
  const invite = rows[0];
  const worker = invite?.worker;
  if (typeof invite?.id !== 'string' ||
      typeof invite.auth_user_id !== 'string' ||
      typeof invite.worker_id !== 'string' ||
      [invite.password_changed_at, invite.identity_verified_at, invite.submitted_at, invite.approved_at].some(v => v != null) ||
      worker?.id !== invite.worker_id ||
      worker.company_id !== company ||
      worker.user_id !== invite.auth_user_id ||
      worker.affiliation !== 'employee' ||
      worker.status !== 'active') return null;
  return invite;
}

Deno.serve(async (request: Request) => {
  const denied = () => json({ error: 'employee_login_unavailable' }, 403);
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  if (Deno.env.get('SKO_EMPLOYEE_BOOTSTRAP_ENABLED') !== 'true') return denied();
  const origin = Deno.env.get('SUPABASE_URL');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const publicKey = Deno.env.get('SUPABASE_ANON_KEY');
  const secret = Deno.env.get('SKO_EMPLOYEE_BOOTSTRAP_SECRET');
  const company = Deno.env.get('SKO_EMPLOYEE_BOOTSTRAP_COMPANY');
  if (!origin || !serviceKey || !publicKey || !secret || !company) return denied();

  try {
    const reader = request.body?.getReader();
    if (!reader) return denied();
    let body = '';
    const decoder = new TextDecoder('utf-8', { fatal: true });
    try {
      while (true) {
        const next = await reader.read();
        if (next.done) break;
        body += decoder.decode(next.value, { stream: true });
        if (body.length > 4096) return denied();
      }
      body += decoder.decode();
    } finally {
      void reader.cancel().catch(() => {});
    }
    const { phone, password, inviteId } = JSON.parse(body);
    if (typeof phone !== 'string' || !/^\+81(?:70|80|90)\d{8}$/.test(phone) ||
        typeof password !== 'string' ||
        !/^SKO-B-[ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789]{14}$/.test(password)) return denied();
    if (inviteId !== undefined && (typeof inviteId !== 'string' ||
        !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(inviteId))) {
      return denied();
    }

    const query = new URLSearchParams({
      company_id: `eq.${company}`, phone_e164: `eq.${phone}`, status: 'eq.invited',
      expires_at: `gt.${new Date().toISOString()}`, select: 'id,auth_user_id,worker_id,password_changed_at,identity_verified_at,submitted_at,approved_at,worker:workers!worker_id(id,company_id,user_id,affiliation,status)',
      limit: '2',
    });
    const lookupInvite = (filter: URLSearchParams) => fetch(`${origin}/rest/v1/employee_registration_invites?${filter}`, {
      headers: { apikey: serviceKey, ...(serviceKey.startsWith('sb_secret_') ? {} : { Authorization: `Bearer ${serviceKey}` }) },
      redirect: 'error', signal: AbortSignal.timeout(8000),
    });
    const invite = await lookupInvite(query);
    if (!invite.ok) return denied();
    const initial = eligibleInvite(await invite.json(), company);
    if (!initial || (inviteId !== undefined && initial.id !== inviteId.toLowerCase())) return denied();

    const email = await employeeBootstrapEmail(company, phone, secret);
    const signIn = (identity: {phone: string} | {email: string}) => fetch(`${origin}/auth/v1/token?grant_type=password`, {
      method: 'POST', headers: { apikey: publicKey, 'Content-Type': 'application/json' },
      body: JSON.stringify({ ...identity, password }), redirect: 'error', signal: AbortSignal.timeout(10000),
    });
    // Legacy accounts have a verified phone. Bootstrap accounts authenticate by
    // their pre-existing alias. Neither path resets a password or creates an ID.
    let result = await signIn({ phone });
    let legacyPhone = result.ok;
    if (!result.ok) result = await signIn({ email });
    if (!result.ok) return denied();
    const session = await result.json();
    const marker = session.user?.app_metadata;
    const samePhone = typeof session.user?.phone === 'string' &&
      '+' + session.user.phone.replace(/^\+/, '') === phone;
    if (session.user?.id !== initial.auth_user_id ||
        !(legacyPhone
          ? samePhone && (marker?.sko_registration_type === 'employee_invite' || marker?.sko_employee_bootstrap === true)
          : marker?.sko_employee_bootstrap === true) ||
        typeof session.access_token !== 'string' || typeof session.refresh_token !== 'string') return denied();

    // Auth can take several seconds. Withhold the session if the invitation
    // expired or changed while Auth was checking the password.
    query.set('expires_at', `gt.${new Date().toISOString()}`);
    const current = await lookupInvite(query);
    if (!current.ok) return denied();
    const confirmed = eligibleInvite(await current.json(), company);
    if (!confirmed || confirmed.id !== initial.id ||
        confirmed.auth_user_id !== initial.auth_user_id ||
        confirmed.worker_id !== initial.worker_id) return denied();
    return json(session, 200);
  } catch {
    return denied();
  }
});
