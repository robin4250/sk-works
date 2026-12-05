// No automatic retries, OTP/SMS, account creation or permanent-password reset.
// Injected dependencies make all mutation boundaries independently testable.
export function initialPasswordRotationHandler({ caller, allowed, rpc, claim, updatePassword, password, beginActivity, finishActivity }) {
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  const baseReply = (value, status = 200, origin = null) => new Response(JSON.stringify(value), {status, headers: {
    'Content-Type':'application/json; charset=utf-8', 'Cache-Control':'no-store',
    'Referrer-Policy':'no-referrer', 'X-Content-Type-Options':'nosniff',
    ...(origin ? {'Access-Control-Allow-Origin':origin, 'Vary':'Origin'} : {}), 'Access-Control-Allow-Headers':'authorization,apikey,content-type,x-client-info',
    'Access-Control-Allow-Methods':'POST,OPTIONS',
  }});
  return async request => {
    const origin = request.headers.get('origin');
    const trustedOrigin = origin === null || ['https://app.skojapan.com','https://skojapan.com'].includes(origin);
    const reply = (value,status=200) => baseReply(value,status,trustedOrigin ? origin : null);
    if (!trustedOrigin) return reply({error:'origin_not_allowed'},403);
    if (request.method === 'OPTIONS') return reply({}, 200);
    if (request.method !== 'POST') return reply({error:'method_not_allowed'},405);
    let user, body;
    try { user = await caller(request); } catch { return reply({error:'authentication_unavailable'},503); }
    if (!user?.id) return reply({error:'authentication_required'},401);
    try { body = await request.json(); } catch { return reply({error:'invalid_request'},400); }
    const {workerId, invitationId, operationId, companyId} = body ?? {};
    const delegatedPath=companyId!==undefined;
    if(delegatedPath && !(typeof companyId==='string' && uuid.test(companyId)))return reply({error:'invalid_company'},400);
    if (![workerId, invitationId, operationId].every(v => typeof v === 'string' && uuid.test(v)) || body.confirmNewInitialPassword !== true)
      return reply({error:'explicit_new_initial_password_operation_required'},400);
    let activity;
    let authAttempted = false;
    try {
      if (!await allowed(user.id)) return reply({error:'account_unavailable'},403);
      // Reserve with caller's JWT: administrator/company/worker/Auth/phone/status
      // checks happen in the DB, not in caller-supplied JSON or stale UI state.
      const reservation = await rpc(request, delegatedPath ? 'reserve_employee_rotation_ticket61' : 'reserve_employee_initial_password_rotation', {
        p_worker_id:workerId, p_invitation_id:invitationId, p_operation_id:operationId,
        ...(delegatedPath ? {p_company_id:companyId} : {}),
      });
      if (reservation?.state !== 'reserved' || reservation.operation_id !== operationId || reservation.worker_id !== workerId || reservation.invitation_id !== invitationId)
        throw Error('reservation_unconfirmed');
      activity = await beginActivity(user.id);
      if (!await allowed(user.id)) throw Error('account_changed');
      const target = await claim(operationId, user.id);
      if (target?.operation_id !== operationId || target.worker_id !== workerId || target.invitation_id !== invitationId || !uuid.test(target.auth_user_id ?? '') || !/^\+81[789]0\d{8}$/.test(target.phone ?? ''))
        throw Error('claim_unconfirmed');
      const secret = password();
      // EXACTLY ONE remote update. A timeout must not repeat this mutation.
      authAttempted = true;
      const changed = await updatePassword(target.auth_user_id, secret, operationId);
      if (!changed) throw Error('auth_result_unconfirmed');
      const state = await rpc(request, delegatedPath ? 'employee_rotation_ticket_status61' : 'employee_initial_password_rotation_status', {p_operation_id:operationId});
      if (state?.state !== 'applied' || state.operation_id !== operationId || state.invitation_id !== invitationId || state.worker_id !== workerId)
        throw Error('commit_unconfirmed');
      try { await finishActivity(user.id, activity); } catch { /* retained activity blocks deletion until reviewed */ }
      return reply({contract_version:1, operation_id:operationId, worker_id:workerId,
        invitation_id:invitationId, phone:target.phone, state:'applied',
        temporary_password:secret, sms_sent:false});
    } catch {
      // A known activity may be completed when no Auth request was attempted.
      // An unknown begin result or any Auth attempt stays pending for review.
      if (activity && !authAttempted) {
        try { await finishActivity(user.id, activity); } catch { /* retain if unconfirmed */ }
      }
      // Never log the upstream body, request, token or secret. No compensation
      // password reset/delete is safe after an ambiguous Auth response.
      return reply({contract_version:1, operation_id:operationId, worker_id:workerId,
        invitation_id:invitationId, state:'unconfirmed', password_available:false,
        sms_sent:false, error:'inspect_operation_before_explicit_new_reissue'},202);
    }
  };
}
