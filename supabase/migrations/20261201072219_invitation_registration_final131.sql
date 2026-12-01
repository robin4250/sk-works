-- Code issuance is not approval. No membership or company relationship is
-- granted until the recipient prepares registration and its reviewer approves.
create table private.invitation_registrations131 (
 id uuid primary key,
 kind text not null check(kind in ('employee','viewer','sko','trade')),
 company_id uuid not null references public.companies(id),
 sender_id uuid not null references auth.users(id),
 person_name text not null,
 phone text not null check(phone ~ '^\+81[789]0[0-9]{8}$'),
 requested_role text not null,
 employee_invite_id uuid unique references public.employee_registration_invites(id),
 trade_invite_id uuid unique references private.trade_company_invitations(id),
 recipient_user_id uuid references auth.users(id),
 code_digest text not null unique,
 secret_id uuid not null references vault.secrets(id),
 state text not null default 'pending_registration' check(state in ('pending_registration','pending_approval','approved','rejected')),
 created_at timestamptz not null default clock_timestamp(),
 expires_at timestamptz not null,
 ready_at timestamptz,
 approved_at timestamptz,
 approved_by uuid references auth.users(id)
);
alter table private.invitation_registrations131 enable row level security;
revoke all on private.invitation_registrations131 from public,anon,authenticated;
create index invitation_recipient131 on private.invitation_registrations131(recipient_user_id,state);
alter table private.general_phone_registration_requests add column final_invitation_id131 uuid references private.invitation_registrations131(id);

create function private.issue_invitation131(p_id uuid,p_kind text,p_company uuid,p_sender uuid,p_name text,p_phone text,p_role text,p_employee uuid default null,p_trade uuid default null,p_recipient uuid default null,p_code text default null,p_expiry timestamptz default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare code text; secret uuid; row private.invitation_registrations131;
begin
 select * into row from private.invitation_registrations131 where id=p_id for update;
 if found then
  if row.sender_id<>p_sender or row.company_id<>p_company or row.state<>'pending_registration' or row.expires_at<=clock_timestamp() then raise sqlstate '42501';end if;
  select decrypted_secret into code from vault.decrypted_secrets where id=row.secret_id;
 else
  code:=coalesce(p_code,replace(gen_random_uuid()::text,'-','')||left(replace(gen_random_uuid()::text,'-',''),16));
  if code !~ '^[a-f0-9]{48}$' then raise sqlstate '22023';end if;
  secret:=vault.create_secret(code,null,'SKO invitation registration');
  insert into private.invitation_registrations131(id,kind,company_id,sender_id,person_name,phone,requested_role,employee_invite_id,trade_invite_id,recipient_user_id,code_digest,secret_id,expires_at)
   values(p_id,p_kind,p_company,p_sender,p_name,p_phone,p_role,p_employee,p_trade,p_recipient,encode(sha256(convert_to(code,'UTF8')),'hex'),secret,coalesce(p_expiry,clock_timestamp()+interval '14 days')) returning * into row;
 end if;
 return jsonb_build_object('id',row.id,'request_id',row.id,'invitation_id',row.id,'kind',row.kind,'state',row.state,'phone',row.phone,'code',code,'expires_at',row.expires_at);
end $$;
revoke all on function private.issue_invitation131(uuid,text,uuid,uuid,text,text,text,uuid,uuid,uuid,text,timestamptz) from public,anon,authenticated;

create function private.employee_invitation_code131(p_invitation_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare i public.employee_registration_invites; context jsonb; result jsonb;
begin
 select * into i from public.employee_registration_invites where id=p_invitation_id and employment_ended_at is null for update;
 if not found or i.status<>'invited' or i.expires_at<=clock_timestamp() then raise sqlstate '42501'; end if;
 context:=public.employee_registration_context61(i.company_id);
 if context->>'employee_register_access' is distinct from 'edit' or i.created_by<>auth.uid() then raise sqlstate '42501';end if;
 if i.requested_role in ('reader','manager') and (context->>'employee_register_admin')::boolean is not true then raise sqlstate '42501';end if;
 return private.issue_invitation131(i.id,case when i.requested_role='reader' then 'viewer' else 'employee' end,i.company_id,i.created_by,i.name,i.phone_e164,i.requested_role,i.id,null,i.auth_user_id,null,i.expires_at);
end $$;
create function public.employee_invitation_code131(p_invitation_id uuid) returns jsonb language sql set search_path='' as $$ select private.employee_invitation_code131(p_invitation_id) $$;
revoke all on function private.employee_invitation_code131(uuid),public.employee_invitation_code131(uuid) from public,anon;
grant execute on function private.employee_invitation_code131(uuid),public.employee_invitation_code131(uuid) to authenticated;

-- Versioned senders: old clients keep the legacy, already-issued flow.
create function private.app_referral_prepare131(p_name text,p_phone text,p_source text default 'app_invite',p_channel text default null,p_kind text default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;i private.app_referral_invitations;issued jsonb;
begin
 if p_channel is null then result:=private.app_referral_dispatch('prepare',jsonb_build_object('name',p_name,'phone',p_phone,'source',p_source));
 else result:=public.app_distribution_prepare(p_name,p_phone,p_channel,p_kind);end if;
 select * into strict i from private.app_referral_invitations where id=(result->>'id')::uuid and inviter_id=auth.uid();
 issued:=private.issue_invitation131(i.id,'sko',i.company_id,i.inviter_id,i.recipient_name,'+81'||substr(i.recipient_phone,2),'owner');
 return result||jsonb_build_object('code',issued->>'code','state','pending_registration');
end $$;
create function public.app_referral_prepare131(p_name text,p_phone text,p_source text default 'app_invite') returns jsonb language sql set search_path='' as $$ select private.app_referral_prepare131(p_name,p_phone,p_source) $$;
create function public.app_distribution_prepare131(p_name text,p_phone text,p_channel text,p_kind text) returns jsonb language sql set search_path='' as $$ select private.app_referral_prepare131(p_name,p_phone,'app_invite',p_channel,p_kind) $$;
revoke all on function private.app_referral_prepare131(text,text,text,text,text),public.app_referral_prepare131(text,text,text),public.app_distribution_prepare131(text,text,text,text) from public,anon;
grant execute on function private.app_referral_prepare131(text,text,text,text,text),public.app_referral_prepare131(text,text,text),public.app_distribution_prepare131(text,text,text,text) to authenticated;

create or replace function private.submit_company_invitation131(p_company_id uuid,p_person_name text,p_phone text) returns jsonb language plpgsql security definer set search_path='' as $$
declare iid uuid;phone text;
begin
 if auth.uid() is null or private.account_access_allowed() is not true or not exists(select 1 from public.company_members where company_id=p_company_id and user_id=auth.uid() and role::text in ('owner','admin') and employment_ended_at is null) then raise sqlstate '42501';end if;
 phone:=regexp_replace(regexp_replace(p_phone,'[^0-9]','','g'),'^81','0');
 if phone !~ '^0[789]0[0-9]{8}$' or length(btrim(p_person_name)) not between 1 and 120 then raise sqlstate '22023';end if;
 perform pg_advisory_xact_lock(hashtextextended('company-invite131:'||p_company_id::text||':'||phone,0));
 select id into iid from private.invitation_registrations131 where company_id=p_company_id and sender_id=auth.uid() and phone='+81'||substr(phone,2) and kind='sko' and state='pending_registration' and expires_at>clock_timestamp() order by created_at desc limit 1;
 if iid is null then
  insert into private.app_referral_invitations(inviter_id,company_id,recipient_name,recipient_phone,source)
  values(auth.uid(),p_company_id,btrim(p_person_name),phone,'app_invite') returning id into iid;
 end if;
 return private.issue_invitation131(iid,'sko',p_company_id,auth.uid(),btrim(p_person_name),'+81'||substr(phone,2),'owner');
end $$;

-- Existing trade preparation keeps sender permissions, pair identity and expiry.
create function public.prepare_trade_company_invitation131(p_trade_company_id uuid,p_sender_role text,p_phone text,p_start_month date) returns text language plpgsql security definer set search_path='' as $$
declare code text; i private.trade_company_invitations; n text;issued jsonb;
begin
 code:=public.prepare_trade_company_invitation(p_trade_company_id,p_sender_role,p_phone,p_start_month);
 select * into strict i from private.trade_company_invitations where digest=encode(sha256(convert_to(code,'UTF8')),'hex');
 select name into strict n from public.trade_companies where id=i.trade_company_id;
 issued:=private.issue_invitation131(i.id,'trade',i.sender_company_id,i.sender_user_id,n,i.representative_phone,'owner',null,i.id,null,code,i.expires_at);
 update private.general_phone_registration_requests set final_invitation_id131=i.id where id=i.phone_request_id;
 return code;
end $$;
revoke all on function public.prepare_trade_company_invitation131(uuid,text,text,date) from public,anon;
grant execute on function public.prepare_trade_company_invitation131(uuid,text,text,date) to authenticated;

create function private.invitation_reviewer131(i private.invitation_registrations131,p_stepup boolean default false) returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and auth.uid() is distinct from i.recipient_user_id and private.account_access_allowed() and
 case when i.kind='sko' then public.is_current_user_master_admin() and (not p_stepup or private.can_review_company_registration())
 when i.kind='trade' then exists(select 1 from public.company_members m where m.company_id=i.company_id and m.user_id=auth.uid() and m.employment_ended_at is null and m.role::text in ('owner','admin'))
 else exists(select 1 from public.company_members m left join public.company_approval_assignees a on a.company_id=m.company_id and a.user_id=m.user_id where m.company_id=i.company_id and m.user_id=auth.uid() and m.employment_ended_at is null and (m.role::text in ('owner','admin') or (m.role::text='manager' and a.user_id is not null))) end
$$;
revoke all on function private.invitation_reviewer131(private.invitation_registrations131,boolean) from public,anon,authenticated;

create function private.invitation_ready131(p_id uuid,p_user uuid) returns void language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131; reviewer record;
begin
 select * into strict i from private.invitation_registrations131 where id=p_id for update;
 if i.recipient_user_id is not null and i.recipient_user_id<>p_user then raise sqlstate '42501';end if;
 if i.state='pending_approval' then return;end if;
 if i.state<>'pending_registration' or i.expires_at<=clock_timestamp() then raise sqlstate '42501';end if;
 update private.invitation_registrations131 set recipient_user_id=p_user,state='pending_approval',ready_at=clock_timestamp() where id=i.id;
 if i.employee_invite_id is not null then
  update public.workers w set user_id=p_user where w.id=(select worker_id from public.employee_registration_invites where id=i.employee_invite_id) and w.company_id=i.company_id and (w.user_id is null or w.user_id=p_user);
  if not found then raise sqlstate '42501';end if;
  update public.employee_registration_invites set auth_user_id=p_user,status='approval_pending',password_changed_at=coalesce(password_changed_at,clock_timestamp()),submitted_at=clock_timestamp() where id=i.employee_invite_id and status in ('invited','password_changed','profile_pending');
  if not found then raise sqlstate '42501';end if;
 end if;
 for reviewer in select distinct m.user_id,m.company_id from public.company_members m left join public.company_approval_assignees a on a.company_id=m.company_id and a.user_id=m.user_id
 where m.employment_ended_at is null and m.user_id<>p_user and
  ((i.kind='sko' and exists(select 1 from private.master_admins ma where ma.user_id=m.user_id and ma.enabled)) or
   (i.kind<>'sko' and m.company_id=i.company_id and (m.role::text in ('owner','admin') or (i.kind in ('employee','viewer') and m.role::text='manager' and a.user_id is not null))))
 loop
  perform private.enqueue_notification(reviewer.company_id,reviewer.user_id,'approval','招待の最終登録承認','本人の登録準備が完了しました。内容を確認して最後の登録承認を行ってください。','invitation_final_approval131',i.id);
 end loop;
end $$;
revoke all on function private.invitation_ready131(uuid,uuid) from public,anon,authenticated;

-- Only the Auth Admin app_metadata path can bind a new recipient. User-editable
-- user_metadata is never used for authorization. The code is removed immediately.
create function private.invitation_auth_guard131() returns trigger language plpgsql security definer set search_path='' as $$
declare iid text:=new.raw_app_meta_data->>'sko_invitation_registration131';code text:=new.raw_app_meta_data->>'sko_invitation_code131';i private.invitation_registrations131;
begin
 if new.raw_app_meta_data ? 'sko_manual_phone_registration_code' and exists(select 1 from private.general_phone_registration_requests g where g.final_invitation_id131 is not null and g.approval_digest=encode(sha256(convert_to(new.raw_app_meta_data->>'sko_manual_phone_registration_code','UTF8')),'hex')) then raise sqlstate '42501' using message='Use invitation registration preparation';end if;
 if iid is null and code is null then
  if tg_op='INSERT' and exists(select 1 from private.invitation_registrations131 where phone='+'||ltrim(new.phone,'+') and state<>'approved') then raise sqlstate '42501' using message='Use invitation registration preparation';end if;
  return new;
 end if;
 if iid is null or iid !~ '^[a-f0-9-]{36}$' or code is null or code !~ '^[a-f0-9]{48}$' then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where id=iid::uuid and code_digest=encode(sha256(convert_to(code,'UTF8')),'hex') for update;
 if not found or i.state<>'pending_registration' or i.expires_at<=clock_timestamp() or (i.phone<>'+'||ltrim(new.phone,'+') and not (i.employee_invite_id is not null and i.recipient_user_id=new.id and new.raw_app_meta_data->>'sko_employee_bootstrap'='true' and exists(select 1 from public.employee_registration_invites e where e.id=i.employee_invite_id and e.auth_user_id=new.id and e.phone_e164=i.phone))) or (i.recipient_user_id is not null and i.recipient_user_id<>new.id) or (new.phone_confirmed_at is null and not (i.employee_invite_id is not null and i.recipient_user_id=new.id and new.raw_app_meta_data->>'sko_employee_bootstrap'='true')) then raise sqlstate '42501';end if;
 new.raw_app_meta_data:=(new.raw_app_meta_data-'sko_invitation_code131'-'sko_invitation_registration131')||jsonb_build_object('sko_invitation_pending131',i.id);
 return new;
end $$;
create trigger aaa_invitation_auth_guard131 before insert or update of raw_app_meta_data on auth.users for each row execute function private.invitation_auth_guard131();
create function private.invitation_auth_ready131() returns trigger language plpgsql security definer set search_path='' as $$
declare iid text:=new.raw_app_meta_data->>'sko_invitation_pending131';
begin
 if iid is not null and exists(select 1 from private.invitation_registrations131 where id=iid::uuid and state='pending_registration') then perform private.invitation_ready131(iid::uuid,new.id);end if;
 return new;
end $$;
create trigger invitation_auth_ready131 after insert or update of raw_app_meta_data on auth.users for each row execute function private.invitation_auth_ready131();

-- Service broker reads only after a full secret and bound phone match.
create function public.invitation_preparation_context131(p_code text,p_phone text) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131; uid uuid; placeholder boolean:=false; email text;
begin
 if auth.role() is distinct from 'service_role' or p_code !~ '^[a-f0-9]{48}$' then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where code_digest=encode(sha256(convert_to(p_code,'UTF8')),'hex') and phone=p_phone and state in ('pending_registration','pending_approval') and expires_at>clock_timestamp();
 if not found then raise sqlstate '42501';end if;
 uid:=i.recipient_user_id;
 if uid is null then select id into uid from auth.users where phone in (p_phone,ltrim(p_phone,'+')) and phone_confirmed_at is not null and deleted_at is null;end if;
 if uid is not null then
  if exists(select 1 from private.account_deletion_access_restrictions where user_id=uid) or not exists(select 1 from auth.users where id=uid and (banned_until is null or banned_until<=now())) then raise sqlstate '42501';end if;
  select u.email into email from auth.users u where id=uid;
  placeholder:=i.employee_invite_id is not null and i.state='pending_registration' and exists(select 1 from public.employee_registration_invites e where e.id=i.employee_invite_id and e.auth_user_id=uid and e.status='invited' and e.password_changed_at is null);
 end if;
 return jsonb_build_object('id',i.id,'kind',i.kind,'state',i.state,'user_id',uid,'can_set_password',placeholder,'login_email',case when email like '%@employee-login.sko.invalid' then email end);
end $$;
revoke all on function public.invitation_preparation_context131(text,text) from public,anon,authenticated;
grant execute on function public.invitation_preparation_context131(text,text) to service_role;

create function public.prepare_legacy_invitation131() returns jsonb language plpgsql security definer set search_path='' as $$
declare i public.employee_registration_invites; result jsonb;
begin
 if auth.uid() is null then raise sqlstate '42501';end if;
 select * into i from public.employee_registration_invites where auth_user_id=auth.uid() and employment_ended_at is null and status in ('invited','password_changed','profile_pending') and expires_at>clock_timestamp() order by created_at desc limit 1 for update;
 if not found then raise sqlstate '42501';end if;
 return private.issue_invitation131(i.id,case when i.requested_role='reader' then 'viewer' else 'employee' end,i.company_id,i.created_by,i.name,i.phone_e164,i.requested_role,i.id,null,auth.uid(),null,i.expires_at);
end $$;
revoke all on function public.prepare_legacy_invitation131() from public,anon;
grant execute on function public.prepare_legacy_invitation131() to authenticated;

create function public.complete_invitation_preparation131(p_invitation_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id for update;
 if auth.uid() is null or not found or i.recipient_user_id is not null and i.recipient_user_id<>auth.uid() or not exists(select 1 from auth.users where id=auth.uid() and phone in (i.phone,ltrim(i.phone,'+')) and phone_confirmed_at is not null) and not exists(select 1 from public.employee_registration_invites e join auth.users u on u.id=e.auth_user_id where e.id=i.employee_invite_id and e.auth_user_id=auth.uid() and e.phone_e164=i.phone and u.raw_app_meta_data->>'sko_employee_bootstrap'='true') then raise sqlstate '42501';end if;
 -- Existing account acceptance proves both its password and the invitation secret
 -- in the broker. A one-use marker from the broker is required, not phone alone.
 if i.recipient_user_id is distinct from auth.uid() then raise sqlstate '42501';end if;
 perform private.invitation_ready131(i.id,auth.uid());
 return jsonb_build_object('id',i.id,'kind',i.kind,'state','pending_approval');
end $$;
revoke all on function public.complete_invitation_preparation131(uuid) from public,anon;
grant execute on function public.complete_invitation_preparation131(uuid) to authenticated;

create function private.invitation_account_ready131(p_user uuid) returns boolean language sql stable security definer set search_path='' as $$
 select not exists(select 1 from private.invitation_registrations131 where recipient_user_id=p_user and state<>'approved') or exists(select 1 from public.company_members where user_id=p_user and employment_ended_at is null)
$$;
revoke all on function private.invitation_account_ready131(uuid) from public,anon;
grant execute on function private.invitation_account_ready131(uuid) to authenticated,service_role;
create or replace function private.account_access_allowed() returns boolean language sql stable security definer set search_path='' as $$ select auth.uid() is not null and not exists(select 1 from private.account_deletion_access_restrictions where user_id=auth.uid()) and private.invitation_account_ready131(auth.uid()) $$;
create or replace function public.account_server_access_allowed(p_user uuid) returns boolean language sql stable set search_path='' as $$ select p_user is not null and exists(select 1 from auth.users where id=p_user and (banned_until is null or banned_until<=now())) and not exists(select 1 from private.account_deletion_access_restrictions where user_id=p_user) and private.invitation_account_ready131(p_user) $$;

create function public.invitation_registration_gate131() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131; existing boolean;
begin
 if auth.uid() is null then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where recipient_user_id=auth.uid() and not (kind='trade' and state='approved' and exists(select 1 from private.trade_company_invitations t where t.id=trade_invite_id and t.accepted_company_id is not null)) order by (state in ('pending_registration','pending_approval')) desc,created_at desc limit 1;
 if not found then return jsonb_build_object('status','none','has_existing_access',exists(select 1 from public.company_members where user_id=auth.uid() and employment_ended_at is null));end if;
 existing:=exists(select 1 from public.company_members where user_id=auth.uid() and employment_ended_at is null);
 return jsonb_build_object('status',case when i.state='approved' then 'approved' else 'approval_pending' end,'kind',i.kind,'request_id',i.id,'recipient_name',i.person_name,'state',case when i.expires_at<=clock_timestamp() and i.state<>'approved' then 'expired' else i.state end,'has_existing_access',existing);
end $$;
revoke all on function public.invitation_registration_gate131() from public,anon;
grant execute on function public.invitation_registration_gate131() to authenticated;

create function public.invitation_final_notice131(p_invitation_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id;
 if not found or private.invitation_reviewer131(i,false) is not true then raise sqlstate '42501';end if;
 return jsonb_build_object('id',i.id,'state',case when i.expires_at<=clock_timestamp() and i.state<>'approved' then 'expired' else i.state end,'requires_master_verification',i.kind='sko');
end $$;
create function public.invitation_final_review131(p_invitation_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id;
 if not found or private.invitation_reviewer131(i,true) is not true then raise sqlstate '42501';end if;
 return jsonb_build_object('id',i.id,'kind',i.kind,'person_name',i.person_name,'company_name',(select name from public.companies where id=i.company_id),'state',case when i.expires_at<=clock_timestamp() and i.state<>'approved' then 'expired' else i.state end,'requested_role',i.requested_role,'ready_at',i.ready_at,'can_approve',i.state='pending_approval' and i.expires_at>clock_timestamp());
end $$;

-- Retain the exact employee role/card approval transaction for both old and new.
alter function public.approve_employee_onboarding(uuid) rename to approve_employee_onboarding_legacy131;
revoke all on function public.approve_employee_onboarding_legacy131(uuid) from public,anon,authenticated;
create function public.approve_invitation_final131(p_invitation_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id for update;
 if not found or private.invitation_reviewer131(i,true) is not true then raise sqlstate '42501';end if;
 if i.state='approved' then return public.invitation_final_review131(i.id);end if;
 if i.state<>'pending_approval' or i.ready_at is null or i.recipient_user_id is null or i.expires_at<=clock_timestamp() then raise sqlstate '42501';end if;
 if i.employee_invite_id is not null then perform public.approve_employee_onboarding_legacy131(i.employee_invite_id);end if;
 update private.invitation_registrations131 set state='approved',approved_at=clock_timestamp(),approved_by=auth.uid() where id=i.id;
 update public.app_notifications set read_at=coalesce(read_at,clock_timestamp()) where action_key='invitation_final_approval131' and action_id=i.id;
 perform private.enqueue_notification(i.company_id,i.recipient_user_id,'approval','登録が承認されました','SKOで登録状態を更新して利用を開始してください。','invitation_final_completed131',i.id);
 return public.invitation_final_review131(i.id);
end $$;
create function public.approve_employee_onboarding(p_invite_id uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if exists(select 1 from private.invitation_registrations131 where employee_invite_id=p_invite_id) then perform public.approve_invitation_final131(p_invite_id);
 else perform public.approve_employee_onboarding_legacy131(p_invite_id);end if;
end $$;
create function public.invitation_final_completion131(p_invitation_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id and recipient_user_id=auth.uid();
 if auth.uid() is null or not found then raise sqlstate '42501';end if;
 return jsonb_build_object('id',i.id,'state',i.state);
end $$;
revoke all on function public.invitation_final_notice131(uuid),public.invitation_final_review131(uuid),public.approve_invitation_final131(uuid),public.approve_employee_onboarding(uuid),public.invitation_final_completion131(uuid) from public,anon;
grant execute on function public.invitation_final_notice131(uuid),public.invitation_final_review131(uuid),public.approve_invitation_final131(uuid),public.approve_employee_onboarding(uuid),public.invitation_final_completion131(uuid) to authenticated;

create function public.invitation_sender_code131(p_invitation_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131; code text;
begin
 select * into i from private.invitation_registrations131 where id=p_invitation_id and sender_id=auth.uid();
 if not found or private.account_access_allowed() is not true or not exists(select 1 from public.company_members m where m.company_id=i.company_id and m.user_id=auth.uid() and m.employment_ended_at is null) or (i.kind in ('employee','viewer') and public.employee_registration_context61(i.company_id)->>'employee_register_access' is distinct from 'edit') or (i.kind='trade' and not exists(select 1 from public.company_members m where m.company_id=i.company_id and m.user_id=auth.uid() and m.role::text in ('owner','admin') and m.employment_ended_at is null)) or i.state<>'pending_registration' or i.expires_at<=clock_timestamp() then raise sqlstate '42501';end if;
 select decrypted_secret into code from vault.decrypted_secrets where id=i.secret_id;
 return jsonb_build_object('id',i.id,'kind',i.kind,'code',code,'phone',i.phone,'expires_at',i.expires_at);
end $$;
revoke all on function public.invitation_sender_code131(uuid) from public,anon;
grant execute on function public.invitation_sender_code131(uuid) to authenticated;

-- Defense in depth for SECURITY DEFINER entry points and direct INSERT paths.
alter function public.create_company(text) rename to create_company_legacy131;
revoke all on function public.create_company_legacy131(text) from public,anon,authenticated;
create function public.create_company(company_name text) returns uuid language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or private.account_access_allowed() is not true then raise sqlstate '42501' using message='Invitation final approval is required';end if;
 return public.create_company_legacy131(company_name);
end $$;
revoke all on function public.create_company(text) from public,anon;
grant execute on function public.create_company(text) to authenticated;
create function private.guard_pending_company_creation131() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is not null and private.invitation_account_ready131(auth.uid()) is not true then raise sqlstate '42501' using message='Invitation final approval is required';end if;
 return new;
end $$;
create trigger pending_invitation_company_guard131 before insert on public.companies for each row execute function private.guard_pending_company_creation131();
create trigger pending_invitation_membership_guard131 before insert on public.company_members for each row execute function private.guard_pending_company_creation131();

-- Existing company acceptance cannot be used before the final sender approval.
alter function public.trade_company_invitation(text,boolean) rename to trade_company_invitation_legacy131;
revoke all on function public.trade_company_invitation_legacy131(text,boolean) from public,anon,authenticated;
create function public.trade_company_invitation(p_code text,p_accept boolean default false) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 select * into i from private.invitation_registrations131 where kind='trade' and code_digest=encode(sha256(convert_to(p_code,'UTF8')),'hex');
 if found and (i.state<>'approved' or i.recipient_user_id is distinct from auth.uid()) then raise sqlstate '42501' using message='Invitation final approval is required';end if;
 return public.trade_company_invitation_legacy131(p_code,p_accept);
end $$;
revoke all on function public.trade_company_invitation(text,boolean) from public,anon;
grant execute on function public.trade_company_invitation(text,boolean) to authenticated;

-- Suppress only duplicate legacy completion/approval notifications for invitations
-- managed by the new state machine; all unrelated notification behavior stays intact.
create function private.invitation_legacy_notification_guard131() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.action_key in ('employee_onboarding_approval','employee_onboarding_completed') and exists(select 1 from private.invitation_registrations131 where employee_invite_id=new.action_id) then return null;end if;
 return new;
end $$;
create trigger invitation_legacy_notification_guard131 before insert on public.app_notifications for each row execute function private.invitation_legacy_notification_guard131();

create function public.approved_trade_invitation_resume131(p_request_id uuid,p_accept boolean default false) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131;code text;
begin
 select * into i from private.invitation_registrations131 where id=p_request_id and kind='trade' and state='approved' and recipient_user_id=auth.uid();
 if not found or private.account_access_allowed() is not true then raise sqlstate '42501';end if;
 select decrypted_secret into code from vault.decrypted_secrets where id=i.secret_id;
 -- Final approval freezes eligibility. The legacy pair/representative checks
 -- still run; expiry must not strand a registration approved just before cutoff.
 update private.trade_company_invitations set expires_at=greatest(expires_at,clock_timestamp()+interval '1 day') where id=i.trade_invite_id;
 return public.trade_company_invitation(code,p_accept);
end $$;
revoke all on function public.approved_trade_invitation_resume131(uuid,boolean) from public,anon;
grant execute on function public.approved_trade_invitation_resume131(uuid,boolean) to authenticated;

create or replace function public.invitation_guide_context(p_code text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare i private.invitation_registrations131;
begin
 if p_code ~ '^[a-f0-9]{48}$' then select * into i from private.invitation_registrations131 where code_digest=encode(sha256(convert_to(p_code,'UTF8')),'hex');
 elsif p_code ~ '^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$' then select * into i from private.invitation_registrations131 where id=p_code::uuid;end if;
 if found then
  if i.state='rejected' or i.expires_at<=clock_timestamp() then return null;end if;
  return jsonb_build_object('kind',case i.kind when 'viewer' then 'employee' when 'trade' then (select case sender_role when 'customer' then 'customer' else 'partner' end from private.trade_company_invitations where id=i.trade_invite_id) else i.kind end,'sender',(select name from public.companies where id=i.company_id),'expires_at',i.expires_at,'invitation_used',i.state<>'pending_registration');
 end if;
 if p_code ~ '^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$' and exists(select 1 from public.employee_registration_invites e join public.workers w on w.id=e.worker_id and w.company_id=e.company_id and w.user_id=e.auth_user_id join public.company_members m on m.company_id=e.company_id and m.user_id=e.auth_user_id and m.employment_ended_at is null where e.id=p_code::uuid and e.status='approved' and e.employment_ended_at is null and w.status='active') then
  return (select jsonb_build_object('kind','employee','sender',c.name,'expires_at',clock_timestamp()+interval '14 days','invitation_used',true,'download_only',true) from public.employee_registration_invites e join public.companies c on c.id=e.company_id where e.id=p_code::uuid);
 end if;
 return private.lookup_invitation_guide(p_code);
end $$;

-- Short-lived hashed throttle only. No phone, password, raw code or IP is stored.
create table private.invitation_attempts131(key_hash text primary key,window_at timestamptz not null,attempts integer not null);
alter table private.invitation_attempts131 enable row level security;
revoke all on private.invitation_attempts131 from public,anon,authenticated;
create function public.invitation_attempt131(p_key text) returns boolean language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 if auth.role() is distinct from 'service_role' or p_key !~ '^[a-f0-9]{64}$' then raise sqlstate '42501';end if;
 insert into private.invitation_attempts131 values(p_key,clock_timestamp(),1) on conflict(key_hash) do update set window_at=case when invitation_attempts131.window_at<clock_timestamp()-interval '10 minutes' then clock_timestamp() else invitation_attempts131.window_at end,attempts=case when invitation_attempts131.window_at<clock_timestamp()-interval '10 minutes' then 1 else invitation_attempts131.attempts+1 end returning attempts into n;
 delete from private.invitation_attempts131 where window_at<clock_timestamp()-interval '1 day';
 return n<=12;
end $$;
revoke all on function public.invitation_attempt131(text) from public,anon,authenticated;
grant execute on function public.invitation_attempt131(text) to service_role;

-- Support lists contain state/routing only. Secrets require explicit sender action.
create or replace function private.app_invitation_support131() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;rows jsonb;
begin
 result:=app_invitation_support76_private.workspace();
 select coalesce(jsonb_agg(item || jsonb_build_object('final_invitation_id',f.id,
  'approval_request_id',r.id,'approval_state',case when f.id is not null then case when f.expires_at<=clock_timestamp() and f.state<>'approved' then 'expired' else f.state end when r.id is null then 'unlinked' when r.decision='pending' then 'pending' when r.decision='rejected' then 'rejected' when g.signup_user_id is not null then 'registered' when g.approval_expires_at<=clock_timestamp() then 'expired' when g.approval_secret_id130 is null then 'not_stored' else 'available' end)),'[]') into rows
 from jsonb_array_elements(result->'items') item join private.app_referral_invitations i on i.id=(item->>'id')::uuid and i.inviter_id=auth.uid()
 left join private.invitation_registrations131 f on f.id=i.id
 left join private.company_registration_requests r on r.id=i.registration_request_id131 left join private.general_phone_registration_requests g on g.id=r.phone_request_id;
 return jsonb_set(result,'{items}',rows);
end $$;
