alter table private.support_sub_ids142 add column display_name text check(display_name is null or length(btrim(display_name)) between 1 and 80);
-- v4: explicit preparer approvals are not representative-owner approvals.
create table private.support_preparer_approvals143 (
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 main_id uuid not null references private.support_main_identities142(id) on delete restrict,
 company_id uuid not null references public.companies(id) on delete restrict,
 source_company_id uuid not null references public.companies(id) on delete restrict,
 approved_by uuid not null,
 approval_channel text not null check(approval_channel in ('authenticated_preparer','explicit_user_instruction')),
 instruction_ref text not null check(length(btrim(instruction_ref)) between 1 and 500),
 approved_at timestamptz not null default clock_timestamp(),
 revoked_at timestamptz,
 foreign key(sub_id,company_id) references private.support_sub_ids142(id,company_id) on delete restrict
);
create table private.support_auth_enrollments143 (
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 auth_user_id uuid not null unique default gen_random_uuid(),
 actor_id uuid not null,
 actor_session_id uuid not null,
 enrollment_state text not null default 'reserved' check(enrollment_state in ('reserved','registered')),
 reserved_at timestamptz not null default clock_timestamp(),
 expires_at timestamptz not null default (clock_timestamp()+interval '15 minutes'),
 registered_at timestamptz,
 check((enrollment_state='registered')=(registered_at is not null))
);
alter table private.support_preparer_approvals143 enable row level security;
alter table private.support_auth_enrollments143 enable row level security;
revoke all on private.support_preparer_approvals143,private.support_auth_enrollments143 from public,anon,authenticated,service_role;

-- Administrator tool records an explicit user instruction. Does not fabricate
-- an auth session, consume the owner's code, or grant company membership.
create function private.approve_prepared_support143(p_main_user uuid,p_sub_ids uuid[],p_instruction text,p_display_name text default 'サポートID')
returns integer language plpgsql security invoker set search_path='' as $$
declare r record;n integer:=0;
begin
 if p_main_user is null or p_sub_ids is null or cardinality(p_sub_ids) not between 1 and 100
 or array_position(p_sub_ids,null) is not null or (select count(distinct x) from unnest(p_sub_ids)x)<>cardinality(p_sub_ids)
 or length(btrim(coalesce(p_instruction,''))) not between 1 and 500 or length(btrim(coalesce(p_display_name,''))) not between 1 and 80 then raise sqlstate '22023';end if;
 perform pg_advisory_xact_lock(hashtextextended('support-approval143:'||p_main_user::text,0));
 for r in select s.id,s.company_id,m.id main_id,p.source_company_id
 from private.support_sub_ids142 s
 join private.support_prepared_links142 q on q.sub_id=s.id and q.company_id=s.company_id
 join private.support_main_identities142 m on m.id=q.main_id and m.auth_user_id=p_main_user and m.registration_state='registered'
 join private.support_main_sub_links142 l on l.sub_id=s.id and l.main_id=m.id and l.link_state<>'detached'
 join special_partner_private.preparations p on p.partner_id=q.prepared_partner_id and p.prepared_company_id=s.company_id
 where s.id=any(p_sub_ids) and s.company_state='enabled' and s.requested_role='manager'
 and q.requested_access_profile='company_full_support' and p.state='awaiting_owner' and p.owner_user_id is null
 and exists(select 1 from public.company_members cm where cm.company_id=p.source_company_id and cm.user_id=p_main_user
 and cm.role::text in('owner','admin') and cm.employment_ended_at is null)
 and exists(select 1 from auth.users u where u.id=p_main_user and u.deleted_at is null and not coalesce(u.is_anonymous,false)
 and(u.banned_until is null or u.banned_until<=clock_timestamp())) order by s.id for update of s loop
  insert into private.support_preparer_approvals143(sub_id,main_id,company_id,source_company_id,approved_by,approval_channel,instruction_ref)
  values(r.id,r.main_id,r.company_id,r.source_company_id,p_main_user,'explicit_user_instruction',btrim(p_instruction))
  on conflict(sub_id) do nothing;
  if not exists(select 1 from private.support_preparer_approvals143 a where a.sub_id=r.id and a.main_id=r.main_id
   and a.approved_by=p_main_user and a.revoked_at is null) then raise sqlstate '40001';end if;
  update private.support_sub_ids142 set display_name=btrim(p_display_name) where id=r.id and auth_user_id is null;
  n:=n+1;
 end loop;
 if n<>cardinality(p_sub_ids) then raise sqlstate '42501' using message='prepared_support_scope_changed';end if;
 return n;
end$$;
revoke all on function private.approve_prepared_support143(uuid,uuid[],text,text) from public,anon,authenticated,service_role;

-- Caller may reserve only their already-approved, existing sub. Reservation
-- provides no credentials, no Auth user and no business grants.
create function private.support_enrollment_context143(p_sub_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();sid uuid;row private.support_sub_ids142%rowtype;e private.support_auth_enrollments143%rowtype;cname text;
begin
 sid:=private.require_reauthentication_session();
 select s.* into row from private.support_sub_ids142 s
 join private.support_main_sub_links142 l on l.sub_id=s.id and l.link_state='pending'
 join private.support_main_identities142 m on m.id=l.main_id and m.auth_user_id=actor and m.registration_state='registered'
 join private.support_preparer_approvals143 a on a.sub_id=s.id and a.main_id=m.id and a.company_id=s.company_id and a.revoked_at is null
 where s.id=p_sub_id and s.company_state='enabled' and s.auth_user_id is null and s.credential_state='unset'
 and exists(select 1 from auth.users u where u.id=actor and u.deleted_at is null)
 for update of s;
 if not found then raise sqlstate '42501' using message='support_setup_unavailable';end if;
 select name into cname from public.companies where id=row.company_id;
 insert into private.support_auth_enrollments143(sub_id,actor_id,actor_session_id) values(p_sub_id,actor,sid)
 on conflict(sub_id) do nothing;
 select * into e from private.support_auth_enrollments143 where sub_id=p_sub_id for update;
 if e.actor_id<>actor or e.enrollment_state<>'reserved' then raise sqlstate '42501';end if;
 -- A fresh authenticated session can resume the same reserved Auth identity;
 -- it cannot select or replace that identity or reset a registered password.
 update private.support_auth_enrollments143 set actor_session_id=sid,expires_at=clock_timestamp()+interval '15 minutes'
 where sub_id=p_sub_id;
 return jsonb_build_object('protocol','sko-support-enrollment-v1','sub_id',p_sub_id,'company_id',row.company_id,
 'company_name',cname,'display_name',coalesce(row.display_name,'サポートID'),'actor_id',actor,'session_id',sid,'auth_user_id',e.auth_user_id,
 'login_email','support-'||e.auth_user_id::text||'@subid.skojapan.invalid');
end$$;
create function public.support_enrollment_context143(p_sub_id uuid) returns jsonb
language sql security invoker set search_path='' as $$select private.support_enrollment_context143(p_sub_id)$$;
revoke all on function private.support_enrollment_context143(uuid),public.support_enrollment_context143(uuid) from public,anon;
grant execute on function private.support_enrollment_context143(uuid),public.support_enrollment_context143(uuid) to authenticated;

-- Edge only. Auth server has verified the new sub password, both original main
-- credentials, and the exact reservation. Business access is a separate release gate.
create function public.complete_support_enrollment143(p_sub_id uuid,p_actor uuid,p_session uuid,p_auth_user uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare e private.support_auth_enrollments143%rowtype;s private.support_sub_ids142%rowtype;mid uuid;
begin
 if auth.jwt()->>'role' is distinct from 'service_role' then raise sqlstate '42501';end if;
 select * into e from private.support_auth_enrollments143 where sub_id=p_sub_id for update;
 if not found or e.actor_id is distinct from p_actor or e.auth_user_id is distinct from p_auth_user
 or e.actor_session_id is distinct from p_session or e.expires_at<=clock_timestamp() then raise sqlstate '42501';end if;
 if not exists(select 1 from auth.sessions where id=p_session and user_id=p_actor and(not_after is null or not_after>clock_timestamp()))
 or not exists(select 1 from auth.users where id=p_actor and deleted_at is null and not coalesce(is_anonymous,false)
 and(banned_until is null or banned_until<=clock_timestamp())) then raise sqlstate '42501';end if;
 select * into s from private.support_sub_ids142 where id=p_sub_id for update;
 select m.id into mid from private.support_main_identities142 m
 join private.support_main_sub_links142 l on l.main_id=m.id and l.sub_id=s.id and l.link_state in('pending','approved')
 join private.support_preparer_approvals143 a on a.sub_id=s.id and a.main_id=m.id and a.revoked_at is null
 where m.auth_user_id=p_actor and m.registration_state='registered' and s.company_state='enabled';
 if mid is null or not exists(select 1 from auth.users u where u.id=p_auth_user and u.deleted_at is null
 and not coalesce(u.is_anonymous,false) and(u.banned_until is null or u.banned_until<=clock_timestamp())
 and u.raw_app_meta_data->>'sko_support_sub_id'=p_sub_id::text
 and u.email='support-'||p_auth_user::text||'@subid.skojapan.invalid'
 and u.email_confirmed_at is not null and length(coalesce(u.encrypted_password,''))>0)
 or exists(select 1 from public.company_members where user_id=p_auth_user)
 or exists(select 1 from private.support_main_identities142 where auth_user_id=p_auth_user) then raise sqlstate '42501';end if;
 if e.enrollment_state='registered' then
  if s.auth_user_id is distinct from p_auth_user or s.credential_state<>'ready' then raise sqlstate '40001';end if;
 else
  if s.auth_user_id is not null or s.credential_state<>'unset' then raise sqlstate '40001';end if;
  update private.support_sub_ids142 set auth_user_id=p_auth_user,registration_state='registered',credential_state='ready',
   company_approved_at=(select approved_at from private.support_preparer_approvals143 where sub_id=p_sub_id),revision=revision+1 where id=p_sub_id;
  update private.support_main_sub_links142 set link_state='approved',approved_at=clock_timestamp(),revision=revision+1 where sub_id=p_sub_id;
  update private.support_auth_enrollments143 set enrollment_state='registered',registered_at=clock_timestamp() where sub_id=p_sub_id;
  insert into public.user_profiles(user_id,display_name) values(p_auth_user,coalesce(s.display_name,'サポートID'))
  on conflict(user_id) do update set display_name=excluded.display_name,updated_at=clock_timestamp();
  insert into private.support_identity_events142(company_id,sub_id,main_id,actor_auth_user_id,actor_session_id,operation)
  select s.company_id,p_sub_id,mid,p_actor,p_session,op from unnest(array['registered','link_approved','password_set'])op;
 end if;
 return jsonb_build_object('protocol','sko-support-enrollment-v1','sub_id',p_sub_id,'company_id',s.company_id,
 'actor_id',p_actor,'credential_state','ready','access_effective',false);
end$$;
revoke all on function public.complete_support_enrollment143(uuid,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.complete_support_enrollment143(uuid,uuid,uuid,uuid) to service_role;

-- Independent Auth accounts remain denied until the reviewed business-access
-- gate is explicitly activated. Neither an orphan reservation nor a password
-- by itself grants membership. Ordinary accounts retain their existing behavior.
create table private.support_business_activation143 (
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 activated_at timestamptz,
 activated_by uuid,
 review_ref text,
 check((activated_at is null)=(activated_by is null))
);
alter table private.support_business_activation143 enable row level security;
revoke all on private.support_business_activation143 from public,anon,authenticated,service_role;
create function private.support_subject_allowed143() returns boolean
language sql stable security definer set search_path='' as $$
 select case
 when not exists(select 1 from private.support_sub_ids142 where auth_user_id=auth.uid()) then
  not exists(select 1 from auth.users where id=auth.uid() and raw_app_meta_data ? 'sko_support_sub_id')
 else exists(
  select 1 from private.support_sub_ids142 s
  join private.support_main_sub_links142 l on l.sub_id=s.id and l.link_state='approved'
  join private.support_main_identities142 m on m.id=l.main_id and m.registration_state='registered'
  join private.support_preparer_approvals143 a on a.sub_id=s.id and a.main_id=m.id and a.revoked_at is null
  join private.support_business_activation143 b on b.sub_id=s.id and b.activated_at is not null
  join private.support_company_settings142 cs on cs.company_id=s.company_id and cs.enabled
  join auth.users main_user on main_user.id=m.auth_user_id and main_user.deleted_at is null
   and not coalesce(main_user.is_anonymous,false) and(main_user.banned_until is null or main_user.banned_until<=clock_timestamp())
  join auth.users sub_user on sub_user.id=s.auth_user_id and sub_user.deleted_at is null
   and not coalesce(sub_user.is_anonymous,false) and(sub_user.banned_until is null or sub_user.banned_until<=clock_timestamp())
  join public.company_members cm on cm.company_id=s.company_id and cm.user_id=s.auth_user_id
   and cm.role::text=s.requested_role and cm.employment_ended_at is null
  where s.auth_user_id=auth.uid() and s.company_state='enabled' and s.registration_state='registered'
  and s.credential_state='ready' and s.company_approved_at is not null
  and sub_user.raw_app_meta_data->>'sko_support_sub_id'=s.id::text
  and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=m.auth_user_id)
  and not exists(select 1 from public.company_members other where other.user_id=s.auth_user_id and other.company_id<>s.company_id)
 ) end
$$;
revoke all on function private.support_subject_allowed143() from public,anon;
grant execute on function private.support_subject_allowed143() to authenticated,service_role;
create or replace function private.account_access_allowed() returns boolean
language sql stable security definer set search_path='' as $$
 select private.current_auth_session_active138()
 and not exists(select 1 from private.account_deletion_access_restrictions where user_id=auth.uid())
 and private.invitation_account_ready131(auth.uid())
 and private.support_subject_allowed143()
$$;

create function private.my_support_sub_ids143(p_limit integer default 50,p_after uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare base jsonb;actor uuid:=auth.uid();items jsonb;
begin
 base:=private.my_support_sub_ids142(p_limit,p_after);
 select coalesce(jsonb_agg(x.item order by x.id),'[]'::jsonb) into items from(
 select s.id,j.item||jsonb_build_object('display_name',coalesce(s.display_name,'サポートID'),
 'preparer_approved',a.sub_id is not null,'credential_ready',s.credential_state='ready',
 'login_email',case when s.credential_state='ready' then 'support-'||s.auth_user_id::text||'@subid.skojapan.invalid' else null end,
 'state',case when s.company_state='ended' or l.link_state='detached' then 'ended'
 when s.company_state='paused' then 'paused'
 when s.credential_state='ready' then 'credentials_ready' else 'preparation_pending' end,
 'can_login',false,'access_effective',false) item
 from jsonb_array_elements(base->'items')j(item)
 join private.support_sub_ids142 s on s.id=(j.item->>'sub_id')::uuid
 join private.support_main_sub_links142 l on l.sub_id=s.id
 left join private.support_preparer_approvals143 a on a.sub_id=s.id and a.revoked_at is null
 )x;
 return (base-'items')||jsonb_build_object('contract_version',143,'items',items);
end$$;
create function public.my_support_sub_ids143(p_limit integer default 50,p_after uuid default null) returns jsonb
language sql security invoker set search_path='' as $$select private.my_support_sub_ids143(p_limit,p_after)$$;
revoke all on function private.my_support_sub_ids143(integer,uuid),public.my_support_sub_ids143(integer,uuid) from public,anon;
grant execute on function private.my_support_sub_ids143(integer,uuid),public.my_support_sub_ids143(integer,uuid) to authenticated;

-- Prevent support Auth accounts from creating their own company/owner role or
-- silently being reused in another company, including through legacy RPCs.
create function private.support_membership_shape143() returns trigger
language plpgsql security definer set search_path='' as $$
declare target uuid;expected_company uuid;expected_role text;actor_support boolean;
begin
 target:=case when tg_op='DELETE' then old.user_id else new.user_id end;
 select s.company_id,s.requested_role into expected_company,expected_role
 from private.support_sub_ids142 s where s.auth_user_id=target;
 if expected_company is null and exists(select 1 from auth.users u where u.id=target and u.raw_app_meta_data ? 'sko_support_sub_id') then
  raise sqlstate '42501' using message='unregistered_support_membership_denied';end if;
 if expected_company is not null and tg_op<>'DELETE' then
  if new.company_id<>expected_company or new.role::text<>expected_role then
   raise sqlstate '42501' using message='support_membership_scope_immutable';end if;
 end if;
 actor_support:=exists(select 1 from private.support_sub_ids142 where auth_user_id=auth.uid())
  or exists(select 1 from auth.users where id=auth.uid() and raw_app_meta_data ? 'sko_support_sub_id');
 if actor_support and ((tg_op<>'INSERT' and old.role::text in('owner','admin')) or
  (tg_op<>'DELETE' and new.role::text in('owner','admin'))) then
  raise sqlstate '42501' using message='support_cannot_change_company_ownership';end if;
 return case when tg_op='DELETE' then old else new end;
end$$;
revoke all on function private.support_membership_shape143() from public,anon,authenticated,service_role;
create trigger support_membership_shape143 before insert or update or delete on public.company_members
for each row execute function private.support_membership_shape143();

-- Restrictive, deny-only guard. It never grants additional row access. The
-- existing tenant/role policies must still authorize every business operation.
do $$declare r record;begin
 for r in select n.nspname,c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where c.relkind in('r','p') and c.relrowsecurity and (n.nspname='public' or (n.nspname='storage' and c.relname='objects')) loop
  execute format('create policy support_subject_guard143 on %I.%I as restrictive for all to authenticated using((select private.support_subject_allowed143())) with check((select private.support_subject_allowed143()))',r.nspname,r.relname);
 end loop;
end$$;
