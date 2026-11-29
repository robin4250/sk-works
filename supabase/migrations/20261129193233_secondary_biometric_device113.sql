-- Device credentials are independent from the password and existing entry grants.
-- Native code stores them under per-use OS biometric access control. No local
-- biometric boolean is accepted as a server authorization credential.
create table private.secondary_biometric_devices113 (
 user_id uuid not null references auth.users(id) on delete cascade,
 device_id uuid not null,
 credential_hash text not null check (credential_hash ~ '^[0-9a-f]{64}$'),
 password_fingerprint text not null,
 expires_at timestamptz not null,
 primary key(user_id,device_id)
);
alter table private.secondary_biometric_devices113 enable row level security;
revoke all on private.secondary_biometric_devices113 from public,anon,authenticated;

create function public.register_secondary_biometric113(p_device_id uuid,p_password text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare fingerprint text;credential text;
begin
 perform private.require_reauthentication_session();
 if private.account_access_allowed() is not true or p_device_id is null then
  raise sqlstate '42501' using message='device_registration_denied';end if;
 if public.verify_secondary_password(p_password) is not true then
  return jsonb_build_object('protocol','sko-secondary-device-v1','ok',false);end if;
 select encode(sha256(convert_to(c.password_hash,'UTF8')),'hex') into fingerprint
 from public.user_secondary_credentials c where c.user_id=auth.uid() for share;
 if fingerprint is null then raise sqlstate '42501';end if;
 credential:=replace(gen_random_uuid()::text||gen_random_uuid()::text,'-','');
 insert into private.secondary_biometric_devices113 values(auth.uid(),p_device_id,
  encode(sha256(convert_to(credential,'UTF8')),'hex'),fingerprint,clock_timestamp()+interval '180 days')
 on conflict(user_id,device_id) do update set credential_hash=excluded.credential_hash,
 password_fingerprint=excluded.password_fingerprint,expires_at=excluded.expires_at;
 return jsonb_build_object('protocol','sko-secondary-device-v1','ok',true,'credential',credential);
end$$;
revoke all on function public.register_secondary_biometric113(uuid,text) from public,anon;
grant execute on function public.register_secondary_biometric113(uuid,text) to authenticated;

create function public.open_secondary_biometric113(p_company_id uuid,p_scope text,p_device_id uuid,p_credential text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare sid uuid;fingerprint text;token text;expiry timestamptz;protocol text;c jsonb;rev bigint;gid uuid;started timestamptz;
begin
 sid:=private.require_reauthentication_session();
 if private.account_access_allowed() is not true or p_company_id is null or
  p_device_id is null or p_credential is null or p_credential !~ '^[0-9a-f]{64}$' then
  raise sqlstate '42501' using message='device_authentication_denied';end if;
 -- Retain each existing page's isolation and current authorization predicates.
 if p_scope='admin_sites' then
  perform admin_site_card_private.require_current_isolation();
  perform private.lock_member_card_grants(auth.uid());
  if (private.delegated_member_card_access(p_company_id,'admin_sites') in('read','edit')) is not true then raise sqlstate '42501';end if;
  protocol:='sko-admin-site-entry-v1';
 elsif p_scope='payroll_adjustments' then
  perform adjustment_card_private.require_current_isolation();
  perform private.lock_member_card_grants(auth.uid());
  if (private.delegated_member_card_access(p_company_id,'payroll_adjustments') in('read','edit')) is not true then raise sqlstate '42501';end if;
  protocol:='sko-payroll-adjustment-entry-v1';
 elsif p_scope='common_allowance' then
  perform individual_common_allowance_private.require_current_isolation();
  if not exists(select 1 from public.company_members m where m.company_id=p_company_id and m.user_id=auth.uid() and m.employment_ended_at is null)
   and private.payroll_allowed(p_company_id,'view') is not true then raise sqlstate '42501';end if;
  if exists(select 1 from public.company_members m where m.company_id=p_company_id and m.user_id=auth.uid() and m.employment_ended_at is not null) then raise sqlstate '42501';end if;
  protocol:='sko-individual-common-entry-v1';
 elsif p_scope='attendance_management' then
  c:=attendance_entry_access_private.context();
  if p_company_id is distinct from (c->>'company')::uuid then raise sqlstate '42501' using message='attendance_entry_company_changed';end if;
  select revision into rev from attendance_entry_access_private.rollout where company_id=p_company_id and enabled for share;
  if not found then raise sqlstate '42501' using message='attendance_entry_disabled';end if;
  protocol:='sko-attendance-entry-v1';
 else raise sqlstate '42501' using message='unsupported_device_scope';end if;
 select encode(sha256(convert_to(c.password_hash,'UTF8')),'hex') into fingerprint
 from public.user_secondary_credentials c where c.user_id=auth.uid() for share;
 if fingerprint is null or not exists(select 1 from private.secondary_biometric_devices113 d
  where d.user_id=auth.uid() and d.device_id=p_device_id and d.password_fingerprint=fingerprint
  and d.expires_at>clock_timestamp() and d.credential_hash=encode(sha256(convert_to(p_credential,'UTF8')),'hex')) then
  raise sqlstate '42501' using message='device_registration_required';end if;
 token:=replace(gen_random_uuid()::text||gen_random_uuid()::text,'-','');
 expiry:=clock_timestamp()+interval '15 minutes';
 if p_scope='admin_sites' then
  insert into admin_site_card_private.entry_grants values(encode(sha256(convert_to(token,'UTF8')),'hex'),auth.uid(),sid,p_company_id,fingerprint,expiry,false);
 elsif p_scope='payroll_adjustments' then
  insert into adjustment_card_private.entry_grants values(encode(sha256(convert_to(token,'UTF8')),'hex'),auth.uid(),sid,p_company_id,fingerprint,expiry,false);
 elsif p_scope='attendance_management' then
  perform pg_advisory_xact_lock(hashtextextended('sko-attendance-entry:'||auth.uid()::text,0));
  if (select count(*) from attendance_entry_access_private.grants where actor_id=auth.uid() and revoked_at is null and expires_at>clock_timestamp())>=16 then
   return jsonb_build_object('protocol',protocol,'ok',false,'error','too_many_open_pages');end if;
  started:=clock_timestamp();expiry:=started+interval '15 minutes';
  insert into attendance_entry_access_private.grants(token_hash,actor_id,session_id,company_id,revision,credential_fingerprint,created_at,expires_at)
  values(encode(sha256(convert_to(token,'UTF8')),'hex'),auth.uid(),sid,p_company_id,rev,fingerprint,started,expiry) returning id into gid;
  insert into attendance_entry_access_private.events(event,grant_id,actor_id,session_id,company_id,revision)
  values('opened',gid,auth.uid(),sid,p_company_id,rev);
 else
  insert into individual_common_allowance_private.entry_grants values(encode(sha256(convert_to(token,'UTF8')),'hex'),auth.uid(),sid,p_company_id,fingerprint,expiry,false);
 end if;
 return jsonb_build_object('protocol',protocol,'ok',true,'company_id',p_company_id,'grant',token,'expires_at',expiry);
end$$;
revoke all on function public.open_secondary_biometric113(uuid,text,uuid,text) from public,anon;
grant execute on function public.open_secondary_biometric113(uuid,text,uuid,text) to authenticated;
