-- Bind a code-verified short-lived creation UUID before Auth Admin's INSERT.
alter table private.invitation_registrations131 add column auth_reservation_id131 uuid, add column auth_reservation_expires131 timestamptz;
create unique index invitation_auth_reservation131 on private.invitation_registrations131(auth_reservation_id131) where auth_reservation_id131 is not null;
create function public.reserve_invitation_auth131(p_code text,p_phone text,p_user_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131; uid uuid;
begin
 if auth.role() is distinct from 'service_role' or p_user_id is null then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where code_digest=encode(sha256(convert_to(p_code,'UTF8')),'hex') and phone=p_phone and state='pending_registration' and recipient_user_id is null and expires_at>clock_timestamp() for update;
 if not found or exists(select 1 from auth.users where phone in(p_phone,ltrim(p_phone,'+')) and deleted_at is null) then raise sqlstate '42501';end if;
 uid:=case when i.auth_reservation_expires131>clock_timestamp() then i.auth_reservation_id131 else p_user_id end;
 update private.invitation_registrations131 set auth_reservation_id131=uid,auth_reservation_expires131=clock_timestamp()+interval '90 seconds' where id=i.id;
 return jsonb_build_object('id',i.id,'user_id',uid);
end $$;
revoke all on function public.reserve_invitation_auth131(text,text,uuid) from public,anon,authenticated;
grant execute on function public.reserve_invitation_auth131(text,text,uuid) to service_role;

create function private.employee_placeholder131(i private.invitation_registrations131,p_user uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.employee_registration_invites e join auth.users u on u.id=e.auth_user_id
 join private.initial_password_rotation_state rot on rot.auth_user_id=u.id and rot.invitation_id=e.id and rot.blocked_by_unclassified_auth_change=false
 where e.id=i.employee_invite_id and e.auth_user_id=p_user and e.status='invited' and e.password_changed_at is null and e.employment_ended_at is null
 and not exists(select 1 from public.company_members m where m.user_id=p_user)
 and not exists(select 1 from private.employee_existing_account_claims c where c.invite_id=e.id)
 and ((u.raw_app_meta_data->>'sko_employee_bootstrap'='true' and u.email like '%@employee-login.sko.invalid')
 or exists(select 1 from private.employee_creation_tickets61 t where t.auth_user_id=u.id and t.expected_auth_user_id=u.id and t.invitation_id=e.id and t.company_id=e.company_id and t.worker_id=e.worker_id and t.state='committed' and t.operation_kind='create')
 or (u.raw_app_meta_data->>'sko_invitation_issuer'=e.created_by::text and u.raw_app_meta_data->>'sko_invitation_company'=e.company_id::text and exists(select 1 from member_invite64_private.pending_cards c where c.invitation_id=e.id and c.company_id=e.company_id and c.issuer_id=e.created_by))))
$$;
revoke all on function private.employee_placeholder131(private.invitation_registrations131,uuid) from public,anon,authenticated;

create or replace function private.invitation_auth_guard131() returns trigger language plpgsql security definer set search_path='' as $$
declare iid text:=new.raw_app_meta_data->>'sko_invitation_registration131';code text:=new.raw_app_meta_data->>'sko_invitation_code131';i private.invitation_registrations131;
begin
 if new.raw_app_meta_data ? 'sko_manual_phone_registration_code' and exists(select 1 from private.general_phone_registration_requests g where g.final_invitation_id131 is not null and g.approval_digest=encode(sha256(convert_to(new.raw_app_meta_data->>'sko_manual_phone_registration_code','UTF8')),'hex')) then raise sqlstate '42501' using message='Use invitation registration preparation';end if;
 if iid is null and code is null then
  if tg_op='INSERT' and exists(select 1 from private.invitation_registrations131 where phone='+'||ltrim(new.phone,'+') and state<>'approved') then
   select * into i from private.invitation_registrations131 where phone='+'||ltrim(new.phone,'+') and state='pending_registration' and auth_reservation_id131=new.id and auth_reservation_expires131>clock_timestamp() and expires_at>clock_timestamp() for update;
   if not found then raise sqlstate '42501' using message='Use invitation registration preparation';end if;
   new.raw_app_meta_data:=coalesce(new.raw_app_meta_data,'{}')||jsonb_build_object('sko_invitation_pending131',i.id);
  end if;
  return new;
 end if;
 if iid is null or iid !~ '^[a-f0-9-]{36}$' or code is null or code !~ '^[a-f0-9]{48}$' then raise sqlstate '42501';end if;
 select * into i from private.invitation_registrations131 where id=iid::uuid and code_digest=encode(sha256(convert_to(code,'UTF8')),'hex') for update;
 if not found or i.state not in ('pending_registration','pending_approval') or i.expires_at<=clock_timestamp() or (i.phone<>'+'||ltrim(new.phone,'+') and not (i.employee_invite_id is not null and i.recipient_user_id=new.id and new.raw_app_meta_data->>'sko_employee_bootstrap'='true' and exists(select 1 from public.employee_registration_invites e where e.id=i.employee_invite_id and e.auth_user_id=new.id and e.phone_e164=i.phone))) or (i.recipient_user_id is not null and i.recipient_user_id<>new.id) or (new.phone_confirmed_at is null and not (i.employee_invite_id is not null and i.recipient_user_id=new.id and new.raw_app_meta_data->>'sko_employee_bootstrap'='true') and not (i.auth_reservation_id131=new.id and i.auth_reservation_expires131>clock_timestamp())) then raise sqlstate '42501';end if;
 new.raw_app_meta_data:=(new.raw_app_meta_data-'sko_invitation_code131'-'sko_invitation_registration131')||jsonb_build_object('sko_invitation_pending131',i.id);
 return new;
end $$;

create or replace function public.invitation_preparation_context131(p_code text,p_phone text) returns jsonb language plpgsql security definer set search_path='' as $$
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
  placeholder:=i.state='pending_registration' and private.employee_placeholder131(i,uid);
 end if;
 return jsonb_build_object('id',i.id,'kind',i.kind,'state',i.state,'user_id',uid,'can_set_password',placeholder,'login_email',case when email like '%@employee-login.sko.invalid' then email end);
end $$;

create or replace function private.submit_company_invitation131(p_company_id uuid,p_person_name text,p_phone text) returns jsonb language plpgsql security definer set search_path='' as $$
declare iid uuid;normalized_phone text;
begin
 if auth.uid() is null or private.account_access_allowed() is not true or not exists(select 1 from public.company_members where company_id=p_company_id and user_id=auth.uid() and role::text in ('owner','admin') and employment_ended_at is null) then raise sqlstate '42501';end if;
 normalized_phone:=regexp_replace(regexp_replace(p_phone,'[^0-9]','','g'),'^81','0');
 if normalized_phone !~ '^0[789]0[0-9]{8}$' or length(btrim(p_person_name)) not between 1 and 120 then raise sqlstate '22023';end if;
 perform pg_advisory_xact_lock(hashtextextended('company-invite131:'||p_company_id::text||':'||normalized_phone,0));
 select id into iid from private.invitation_registrations131 where company_id=p_company_id and sender_id=auth.uid() and phone='+81'||substr(normalized_phone,2) and kind='sko' and state='pending_registration' and expires_at>clock_timestamp() order by created_at desc limit 1;
 if iid is null then
  insert into private.app_referral_invitations(inviter_id,company_id,recipient_name,recipient_phone,source)
  values(auth.uid(),p_company_id,btrim(p_person_name),normalized_phone,'app_invite') returning id into iid;
 end if;
 return private.issue_invitation131(iid,'sko',p_company_id,auth.uid(),btrim(p_person_name),'+81'||substr(normalized_phone,2),'owner');
end $$;

-- Unused publicly-callable finalization must not bypass the broker.
revoke all on function public.complete_invitation_preparation131(uuid) from authenticated;
grant execute on function public.complete_invitation_preparation131(uuid) to service_role;
create or replace function private.invitation_account_ready131(p_user uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.company_members where user_id=p_user and employment_ended_at is null)
 or not exists(select 1 from private.invitation_registrations131 i where i.state<>'approved' and
  (i.recipient_user_id=p_user or exists(select 1 from auth.users u where u.id=p_user and u.phone_confirmed_at is not null and u.phone in(i.phone,ltrim(i.phone,'+')))))
$$;
create function private.invitation_auth_commit131() returns trigger language plpgsql security definer set search_path='' as $$
declare i private.invitation_registrations131; u auth.users;
begin
 select * into u from auth.users where id=new.id;
 for i in select * from private.invitation_registrations131 where recipient_user_id=new.id and state='pending_approval' loop
  if not (u.phone_confirmed_at is not null and u.phone in(i.phone,ltrim(i.phone,'+'))) and not (u.raw_app_meta_data->>'sko_employee_bootstrap'='true' and u.email like '%@employee-login.sko.invalid' and exists(select 1 from public.employee_registration_invites e where e.id=i.employee_invite_id and e.auth_user_id=u.id and e.phone_e164=i.phone)) then raise sqlstate '42501' using message='Invitation phone binding is unverified';end if;
 end loop;
 return new;
end $$;
create constraint trigger invitation_auth_commit131 after insert or update on auth.users deferrable initially deferred for each row execute function private.invitation_auth_commit131();
