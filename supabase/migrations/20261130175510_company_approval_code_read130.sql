-- Approval codes remain encrypted at rest; protected read never rotates them.
alter table private.general_phone_registration_requests add column approval_secret_id130 uuid references vault.secrets(id) on delete set null;
CREATE OR REPLACE FUNCTION private.review_general_phone_registration(request_id uuid, approve boolean)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  request private.general_phone_registration_requests;
  approval_code text;
  stored_secret uuid;
begin
  select * into strict request
    from private.general_phone_registration_requests
    where id = request_id
    for update;

  if request.signup_user_id is not null and (
    request.signup_claimed_at >= statement_timestamp() - interval '2 minutes'
    or exists (select 1 from auth.users where id = request.signup_user_id)
  ) then
    raise exception 'Registration has already started or completed';
  end if;

  if approve is true then
    if exists (select 1 from auth.users where phone in (request.phone, substr(request.phone, 2)))
      or exists (
        select 1 from public.employee_registration_invites
        where phone_e164 = request.phone and status <> 'cancelled'
      )
    then
      raise exception 'Use the existing account or employee invitation';
    end if;
    approval_code := replace(gen_random_uuid()::text, '-', '')
      || left(replace(gen_random_uuid()::text, '-', ''), 16);
  end if;

  if approval_code is not null then
    if request.approval_secret_id130 is null then
      stored_secret := vault.create_secret(approval_code, null, 'SKO registration approval');
    else
      stored_secret := request.approval_secret_id130;
      perform vault.update_secret(stored_secret, approval_code);
    end if;
  elsif request.approval_secret_id130 is not null then
    delete from vault.secrets where id = request.approval_secret_id130;
  end if;

  update private.general_phone_registration_requests
     set approval_secret_id130 = stored_secret,
         reviewed_at = statement_timestamp(),
         rejected_at = case when approval_code is null then statement_timestamp() end,
         approval_digest = encode(sha256(convert_to(approval_code, 'UTF8')), 'hex'),
         approval_expires_at = case when approval_code is not null
           then statement_timestamp() + interval '24 hours' end,
         signup_user_id = null,
         signup_claimed_at = null
   where id = request_id;
  return approval_code;
end;
$function$
;
create function private.company_registration_approval_code130(p_request_id uuid)
returns jsonb language plpgsql stable security definer set search_path='' as $function$
declare a private.general_phone_registration_requests; code text;
begin
 if auth.uid() is null or private.account_access_allowed() is not true
   or public.is_current_user_master_admin() is not true
   or not private.can_review_company_registration() then
   raise exception 'Company registration review denied' using errcode='42501';
 end if;
 select g.* into a from private.company_registration_requests r
 join private.general_phone_registration_requests g on g.id=r.phone_request_id
 where r.id=p_request_id and r.decision='approved' and g.rejected_at is null
   and g.signup_claimed_at is null and g.signup_user_id is null
   and g.approval_expires_at>statement_timestamp();
 if not found then return jsonb_build_object('status','unavailable'); end if;
 if a.approval_secret_id130 is null then
   return jsonb_build_object('status','not_stored','expires_at',a.approval_expires_at);
 end if;
 select decrypted_secret into code from vault.decrypted_secrets where id=a.approval_secret_id130;
 if code is null or code !~ '^[0-9a-f]{48}$'
   or encode(sha256(convert_to(code,'UTF8')),'hex') is distinct from a.approval_digest then
   return jsonb_build_object('status','unavailable');
 end if;
 return jsonb_build_object('status','available','code',code,'expires_at',a.approval_expires_at);
end $function$;
create or replace function public.company_registration_approval_code130(p_request_id uuid)
returns jsonb language sql stable security invoker set search_path='' as $function$
 select private.company_registration_approval_code130(p_request_id);
$function$;
revoke all on function private.company_registration_approval_code130(uuid),public.company_registration_approval_code130(uuid) from public,anon;
grant execute on function private.company_registration_approval_code130(uuid),public.company_registration_approval_code130(uuid) to authenticated;
