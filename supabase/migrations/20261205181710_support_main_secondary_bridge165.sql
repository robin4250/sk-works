-- A staged, session-bound bridge from a recipient's existing main secondary
-- credential to an approved company sub ID. No password is stored here.
do $baseline165$
declare definition text;
begin
 if md5(pg_get_functiondef('public.verify_secondary_password(text)'::regprocedure))<>'d93330901d5fa89b2d9b80885d28fef8' then raise exception 'support165 verifier drift';end if;
 definition:=pg_get_functiondef('private.support_business_ready146(uuid)'::regprocedure);
 if md5(definition)<>'cff0a59569dcd90cf32c3076fd900dca' then raise exception 'support165 readiness drift';end if;
 execute replace(definition,'FUNCTION private.support_business_ready146(',
  'FUNCTION private.support_business_ready_base165(');
end $baseline165$;
revoke all on function private.support_business_ready_base165(uuid) from public,anon,authenticated,service_role;

create table private.support_secondary_modes165(
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 adopted_at timestamptz not null default clock_timestamp()
);
create table private.support_secondary_bindings165(
 sub_session_id uuid primary key references auth.sessions(id) on delete cascade,
 actor_id uuid not null references auth.users(id) on delete cascade,
 sub_id uuid not null references private.support_sub_ids142(id) on delete restrict,
 company_id uuid not null references public.companies(id) on delete restrict,
 main_actor_id uuid not null references auth.users(id) on delete cascade,
 main_session_id uuid not null references auth.sessions(id) on delete cascade,
 created_at timestamptz not null default clock_timestamp(), revoked_at timestamptz,
 check(actor_id<>main_actor_id and sub_session_id<>main_session_id)
);
create table private.secondary_verified_sessions165(
 actor_id uuid not null references auth.users(id) on delete cascade,
 session_id uuid not null references auth.sessions(id) on delete cascade,
 owner_id uuid not null references auth.users(id) on delete cascade,
 main_session_id uuid not null references auth.sessions(id) on delete cascade,
 sub_id uuid references private.support_sub_ids142(id) on delete restrict,
 company_id uuid references public.companies(id) on delete restrict,
 credential_fingerprint bytea not null check(octet_length(credential_fingerprint)=32),
 verified_at timestamptz not null default clock_timestamp(), expires_at timestamptz not null,
 revoked_at timestamptz, primary key(actor_id,session_id),
 check((sub_id is null and company_id is null and owner_id=actor_id and main_session_id=session_id)
  or(sub_id is not null and company_id is not null and owner_id<>actor_id and main_session_id<>session_id))
);
create table private.support_secondary_handoffs165(
 token_hash bytea primary key check(octet_length(token_hash)=32),
 main_actor_id uuid not null references auth.users(id) on delete cascade,
 main_session_id uuid not null references auth.sessions(id) on delete cascade,
 sub_id uuid not null references private.support_sub_ids142(id) on delete restrict,
 company_id uuid not null references public.companies(id) on delete restrict,
 fingerprint bytea not null check(octet_length(fingerprint)=32),
 verification_expires_at timestamptz not null, expires_at timestamptz not null,
 created_at timestamptz not null default clock_timestamp(),consumed_at timestamptz,
 consumed_session_id uuid
);
alter table private.support_secondary_modes165 enable row level security;
alter table private.support_secondary_bindings165 enable row level security;
alter table private.secondary_verified_sessions165 enable row level security;
alter table private.support_secondary_handoffs165 enable row level security;
revoke all on private.support_secondary_modes165,private.support_secondary_bindings165,
 private.secondary_verified_sessions165,private.support_secondary_handoffs165 from public,anon,authenticated,service_role;
create index support_secondary_bindings165_main on private.support_secondary_bindings165(main_actor_id,main_session_id);

create function private.is_support_identity165(p_actor uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from private.support_sub_ids142 where auth_user_id=p_actor)
 or exists(select 1 from auth.users where id=p_actor and raw_app_meta_data?'sko_support_sub_id')
$$;

CREATE OR REPLACE FUNCTION private.require_secondary_bridge_session165()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;
begin
 if actor is null or auth.jwt()->>'role' is distinct from 'authenticated'
  or coalesce(auth.jwt()->>'is_anonymous','false')<>'false'
  or not (private.current_auth_session_active138() and private.invitation_account_ready131(actor) and not exists(select 1 from private.account_deletion_access_restrictions where user_id=actor) and (not private.is_support_identity165(actor) or exists(select 1 from private.support_sub_ids142 where auth_user_id=actor and private.support_business_ready_base165(id)))) then
  raise sqlstate '42501' using message='reauthentication_required';
 end if;
 begin sid:=(auth.jwt()->>'session_id')::uuid;
 exception when invalid_text_representation then raise sqlstate '42501' using message='reauthentication_required';end;
 if sid is null or not pg_try_advisory_xact_lock_shared(private.account_deletion_barrier_key(actor)) then
  raise sqlstate '42501' using message='reauthentication_required';end if;
 perform 1 from auth.users where id=actor and not coalesce(is_anonymous,false)
  and (banned_until is null or banned_until<=clock_timestamp()) for share;
 if not found then raise sqlstate '42501' using message='reauthentication_required';end if;
 perform 1 from auth.sessions where id=sid and user_id=actor
  and (not_after is null or not_after>clock_timestamp()) for share;
 if not found then raise sqlstate '42501' using message='reauthentication_required';end if;
 return sid;
end $function$;

revoke all on function private.require_secondary_bridge_session165()from public,anon,authenticated,service_role;

-- Exact verification endpoints remain reachable while business access is locked.
create function private.secondary_bridge_request_allowed165() returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if current_setting('request.method',true) is distinct from 'POST'
  or current_setting('request.path',true) not in(
   '/rpc/secondary_session_context165','/rpc/verify_secondary_password',
   '/rpc/complete_support_login165','/rpc/revoke_secondary_session165')then return false;end if;
 perform private.require_secondary_bridge_session165();
 return true;
exception when insufficient_privilege then return false;
end $$;
revoke all on function private.secondary_bridge_request_allowed165()from public,anon,service_role;
grant execute on function private.secondary_bridge_request_allowed165()to authenticated;
do $hook165$
declare d text;
begin
 d:=pg_get_functiondef('private.check_account_access()'::regprocedure);
 if md5(d)<>'63af9f06b74ca7601c7ec8ecaaddc8b7'then raise exception 'support165 account hook drift';end if;
 d:=replace(d,'if private.account_access_allowed() is not true and not (',
  'if private.account_access_allowed() is not true and not private.secondary_bridge_request_allowed165() and not (');
 execute d;
end $hook165$;

create function private.support_bound_main165() returns private.support_secondary_bindings165
language plpgsql security definer set search_path='' as $$
declare sid uuid; result private.support_secondary_bindings165;
begin
 sid:=private.require_secondary_bridge_session165();
 select b.* into result from private.support_secondary_bindings165 b
 join private.support_sub_ids142 s on s.id=b.sub_id and s.company_id=b.company_id and s.auth_user_id=b.actor_id
 join private.support_main_sub_links142 l on l.sub_id=s.id and l.link_state='approved'
 join private.support_main_identities142 m on m.id=l.main_id and m.auth_user_id=b.main_actor_id and m.registration_state='registered'
 join auth.sessions ms on ms.id=b.main_session_id and ms.user_id=b.main_actor_id
  and(ms.not_after is null or ms.not_after>clock_timestamp())
 join auth.users mu on mu.id=b.main_actor_id and mu.deleted_at is null and not coalesce(mu.is_anonymous,false)
  and(mu.banned_until is null or mu.banned_until<=clock_timestamp())
 where b.sub_session_id=sid and b.actor_id=auth.uid() and b.revoked_at is null
 and private.support_business_ready_base165(s.id)
 and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=b.main_actor_id);
 if not found then raise sqlstate '42501' using message='support_main_sign_in_required';end if;
 return result;
end $$;

create function private.secondary_ticket_valid165(p_actor uuid,p_session uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from private.secondary_verified_sessions165 t
 join auth.sessions ss on ss.id=t.session_id and ss.user_id=t.actor_id and(ss.not_after is null or ss.not_after>clock_timestamp())
 join auth.sessions ms on ms.id=t.main_session_id and ms.user_id=t.owner_id and(ms.not_after is null or ms.not_after>clock_timestamp())
 join auth.users au on au.id=t.actor_id and au.deleted_at is null and not coalesce(au.is_anonymous,false)
  and(au.banned_until is null or au.banned_until<=clock_timestamp())
 join auth.users mu on mu.id=t.owner_id and mu.deleted_at is null and not coalesce(mu.is_anonymous,false)
  and(mu.banned_until is null or mu.banned_until<=clock_timestamp())
 join public.user_secondary_credentials c on c.user_id=t.owner_id
  and extensions.digest(c.password_hash,'sha256')=t.credential_fingerprint
 where t.actor_id=p_actor and t.session_id=p_session and t.revoked_at is null and t.expires_at>clock_timestamp()
 and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id in(t.actor_id,t.owner_id))
 and(case when t.sub_id is null then t.owner_id=t.actor_id and t.main_session_id=t.session_id
   and not private.is_support_identity165(t.actor_id)
 else exists(select 1 from private.support_secondary_bindings165 b
  join private.support_sub_ids142 s on s.id=b.sub_id and s.auth_user_id=b.actor_id and s.company_id=b.company_id
  join private.support_main_sub_links142 l on l.sub_id=s.id and l.link_state='approved'
  join private.support_main_identities142 m on m.id=l.main_id and m.auth_user_id=b.main_actor_id and m.registration_state='registered'
  where b.sub_session_id=t.session_id and b.actor_id=t.actor_id and b.sub_id=t.sub_id and b.company_id=t.company_id
   and b.main_actor_id=t.owner_id and b.main_session_id=t.main_session_id and b.revoked_at is null
   and private.support_business_ready_base165(s.id))end))
$$;

create function private.support_session_verified165(p_sub_id uuid) returns boolean
language plpgsql stable security definer set search_path='' as $$
declare sid uuid;
begin
 if not exists(select 1 from private.support_sub_ids142 where id=p_sub_id and auth_user_id=auth.uid())then return false;end if;
 begin sid:=(auth.jwt()->>'session_id')::uuid;exception when invalid_text_representation then return false;end;
 return sid is not null and private.secondary_ticket_valid165(auth.uid(),sid);
end $$;

create function private.secondary_credential_owner165(p_actor uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare b private.support_secondary_bindings165;
begin
 if exists(select 1 from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id where s.auth_user_id=p_actor)then
  if p_actor is distinct from auth.uid()then raise sqlstate '42501' using message='support_main_identity_required';end if;
  b:=private.support_bound_main165();return b.main_actor_id;
 end if;
 return p_actor;
end $$;

create function private.verify_secondary_owner165(p_owner uuid,p_password text) returns boolean
language plpgsql security definer set search_path='' as $$
declare r public.user_secondary_credentials%rowtype;ok boolean;
begin
 if p_owner is null or p_password is null or length(p_password)>1024 then return false;end if;
 select * into r from public.user_secondary_credentials where user_id=p_owner for update;
 if not found then return false;end if;
 if r.locked_until is not null and r.locked_until>clock_timestamp()then raise exception 'secondary password temporarily locked';end if;
 ok:=r.password_hash=extensions.crypt(p_password,r.password_hash);
 if ok then
  update public.user_secondary_credentials set failed_attempts=0,locked_until=null,updated_at=now() where user_id=p_owner;
 else
  update public.user_secondary_credentials set failed_attempts=failed_attempts+1,
   locked_until=case when failed_attempts+1>=5 then clock_timestamp()+interval '5 minutes'else null end,
   updated_at=now() where user_id=p_owner;
 end if;
 return ok;
end $$;

create function private.record_secondary_verified165(p_owner uuid,p_main_session uuid,p_sub uuid,p_company uuid,p_expiry timestamptz) returns void
language plpgsql security definer set search_path='' as $$
declare sid uuid;fingerprint bytea;
begin
 sid:=private.require_secondary_bridge_session165();
 select extensions.digest(password_hash,'sha256') into fingerprint from public.user_secondary_credentials where user_id=p_owner for share;
 if not found or p_expiry<=clock_timestamp()then raise sqlstate '42501';end if;
 insert into private.secondary_verified_sessions165(actor_id,session_id,owner_id,main_session_id,sub_id,company_id,credential_fingerprint,expires_at)
 values(auth.uid(),sid,p_owner,p_main_session,p_sub,p_company,fingerprint,least(p_expiry,clock_timestamp()+interval '10 minutes'))
 on conflict(actor_id,session_id)do update set owner_id=excluded.owner_id,main_session_id=excluded.main_session_id,
  sub_id=excluded.sub_id,company_id=excluded.company_id,credential_fingerprint=excluded.credential_fingerprint,
  verified_at=clock_timestamp(),expires_at=excluded.expires_at,revoked_at=null;
end $$;

create or replace function public.verify_secondary_password(p_password text) returns boolean
language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();sid uuid;owner_id uuid;b private.support_secondary_bindings165;ok boolean;
begin
 sid:=private.require_secondary_bridge_session165();owner_id:=private.secondary_credential_owner165(actor);
 ok:=private.verify_secondary_owner165(owner_id,p_password);
 if not ok then return false;end if;
 if private.is_support_identity165(actor)then
  if owner_id=actor then return true;end if; -- untouched legacy ID, no bridge proof
  b:=private.support_bound_main165();
  perform private.record_secondary_verified165(owner_id,b.main_session_id,b.sub_id,b.company_id,clock_timestamp()+interval '10 minutes');
 else
  perform private.record_secondary_verified165(actor,sid,null,null,clock_timestamp()+interval '10 minutes');
 end if;
 return true;
end $$;
revoke all on function public.verify_secondary_password(text)from public,anon;
grant execute on function public.verify_secondary_password(text)to authenticated;

create function public.secondary_session_context165() returns jsonb
language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();sid uuid;owner_id uuid;b private.support_secondary_bindings165;t private.secondary_verified_sessions165%rowtype;
 is_support boolean;bound boolean:=true;configured boolean;verified boolean;
begin
 sid:=private.require_secondary_bridge_session165();is_support:=private.is_support_identity165(actor);owner_id:=actor;
 if is_support then
  begin b:=private.support_bound_main165();owner_id:=b.main_actor_id;
  exception when insufficient_privilege then bound:=false;end;
 end if;
 configured:=bound and exists(select 1 from public.user_secondary_credentials where user_id=owner_id);
 verified:=bound and private.secondary_ticket_valid165(actor,sid);
 if verified then select * into t from private.secondary_verified_sessions165 where actor_id=actor and session_id=sid;end if;
 return jsonb_build_object('protocol','sko-main-secondary-v1','actor_id',actor,'session_id',sid,
  'uses_linked_main',is_support,'binding_required',not bound,'configured',configured,'verified',verified,
  'company_id',b.company_id,'sub_id',b.sub_id,'expires_at',case when verified then t.expires_at else null end);
end $$;

create function public.prepare_support_login165(p_sub_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare sid uuid;context jsonb;t private.secondary_verified_sessions165%rowtype;token text;cid uuid;
begin
 sid:=private.require_secondary_bridge_session165();
 if private.is_support_identity165(auth.uid())or not private.secondary_ticket_valid165(auth.uid(),sid)then
  raise sqlstate '42501' using message='main_secondary_verification_required';end if;
 context:=private.prepare_support_login146(p_sub_id);cid:=(context->>'company_id')::uuid;
 select * into t from private.secondary_verified_sessions165 where actor_id=auth.uid()and session_id=sid for share;
 token:=replace(gen_random_uuid()::text||gen_random_uuid()::text,'-','');
 insert into private.support_secondary_handoffs165(token_hash,main_actor_id,main_session_id,sub_id,company_id,fingerprint,verification_expires_at,expires_at)
 values(extensions.digest(token,'sha256'),auth.uid(),sid,p_sub_id,cid,t.credential_fingerprint,t.expires_at,least(t.expires_at,clock_timestamp()+interval '2 minutes'));
 return context||jsonb_build_object('protocol','sko-support-login-v2','secondary_handoff',token);
end $$;

create function public.complete_support_login165(p_handoff text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare sid uuid;h private.support_secondary_handoffs165%rowtype;s private.support_sub_ids142%rowtype;
begin
 sid:=private.require_secondary_bridge_session165();
 if p_handoff is null or p_handoff!~'^[0-9a-f]{64}$'then raise sqlstate '42501';end if;
 select * into h from private.support_secondary_handoffs165 where token_hash=extensions.digest(p_handoff,'sha256')for update;
 if not found or h.consumed_at is not null or h.expires_at<=clock_timestamp()
  or not private.secondary_ticket_valid165(h.main_actor_id,h.main_session_id)then raise sqlstate '42501' using message='support_secondary_handoff_invalid';end if;
 select * into s from private.support_sub_ids142 where id=h.sub_id and company_id=h.company_id and auth_user_id=auth.uid()for share;
 if not found or sid=h.main_session_id or not private.support_business_ready_base165(s.id)
  or not exists(select 1 from private.support_main_sub_links142 l join private.support_main_identities142 m on m.id=l.main_id
   where l.sub_id=s.id and l.link_state='approved'and m.auth_user_id=h.main_actor_id and m.registration_state='registered')
  or not exists(select 1 from public.user_secondary_credentials where user_id=h.main_actor_id
   and extensions.digest(password_hash,'sha256')=h.fingerprint)then raise sqlstate '42501';end if;
 update private.support_secondary_bindings165 set revoked_at=clock_timestamp()
  where main_actor_id=h.main_actor_id and main_session_id=h.main_session_id and sub_session_id<>sid and revoked_at is null;
 update private.secondary_verified_sessions165 set revoked_at=clock_timestamp()
  where owner_id=h.main_actor_id and main_session_id=h.main_session_id and sub_id is not null and session_id<>sid and revoked_at is null;
 insert into private.support_secondary_modes165(sub_id)values(s.id)on conflict(sub_id)do nothing;
 insert into private.support_secondary_bindings165(sub_session_id,actor_id,sub_id,company_id,main_actor_id,main_session_id)
 values(sid,auth.uid(),s.id,s.company_id,h.main_actor_id,h.main_session_id)
 on conflict(sub_session_id)do nothing;
 if not exists(select 1 from private.support_secondary_bindings165 where sub_session_id=sid and actor_id=auth.uid()
  and sub_id=s.id and company_id=s.company_id and main_actor_id=h.main_actor_id and main_session_id=h.main_session_id and revoked_at is null)
 then raise sqlstate '42501';end if;
 perform private.record_secondary_verified165(h.main_actor_id,h.main_session_id,s.id,s.company_id,h.verification_expires_at);
 update private.support_secondary_handoffs165 set consumed_at=clock_timestamp(),consumed_session_id=sid where token_hash=h.token_hash;
 return jsonb_build_object('protocol','sko-support-secondary-bound-v1','actor_id',auth.uid(),'session_id',sid,
  'main_actor_id',h.main_actor_id,'main_session_id',h.main_session_id,'sub_id',s.id,'company_id',s.company_id,
  'verified',private.secondary_ticket_valid165(auth.uid(),sid));
end $$;

create function public.revoke_secondary_session165()returns void
language plpgsql security definer set search_path='' as $$
declare sid uuid:=private.require_secondary_bridge_session165();
begin
 update private.secondary_verified_sessions165 set revoked_at=clock_timestamp()where actor_id=auth.uid()and session_id=sid;
 update private.support_secondary_bindings165 set revoked_at=clock_timestamp()where actor_id=auth.uid()and sub_session_id=sid;
end $$;

create or replace function private.support_business_ready146(p_sub_id uuid)returns boolean
language sql stable security definer set search_path=''as $$
 select private.support_business_ready_base165(p_sub_id)and case
 when exists(select 1 from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id
  where s.id=p_sub_id and s.auth_user_id=auth.uid())then private.support_session_verified165(p_sub_id)
 else true end
$$;

-- The delegated projection must also fail closed for security-definer business
-- RPCs; public-table restrictive support RLS already calls the same predicate.
create or replace view private.support_business_members146 as
 select company_id,user_id,
 case when user_id=auth.uid()and private.support_full_business146(company_id)then'admin'::public.app_role else role end as role,
 created_at,employment_ended_at from public.company_members
 where private.support_subject_allowed143();

revoke all on function private.is_support_identity165(uuid),private.support_bound_main165(),
 private.secondary_ticket_valid165(uuid,uuid),private.support_session_verified165(uuid),
 private.secondary_credential_owner165(uuid),private.verify_secondary_owner165(uuid,text),
 private.record_secondary_verified165(uuid,uuid,uuid,uuid,timestamptz)from public,anon,authenticated,service_role;
revoke all on function public.secondary_session_context165(),public.prepare_support_login165(uuid),
 public.complete_support_login165(text),public.revoke_secondary_session165()from public,anon,service_role;
grant execute on function public.secondary_session_context165(),public.prepare_support_login165(uuid),
 public.complete_support_login165(text),public.revoke_secondary_session165()to authenticated;

create function private.require_support_secondary165()returns void
language plpgsql security definer set search_path=''as $$
declare sub uuid;
begin
 select s.id into sub from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id where s.auth_user_id=auth.uid();
 if found and not private.support_session_verified165(sub)then
  raise sqlstate '42501'using message='main_secondary_verification_required';end if;
end $$;
create function private.current_support_secondary_verified165()returns boolean
language plpgsql security definer set search_path=''as $$
declare b private.support_secondary_bindings165;
begin
 b:=private.support_bound_main165();
 return private.support_session_verified165(b.sub_id);
end $$;
revoke all on function private.require_support_secondary165(),private.current_support_secondary_verified165()from public,anon,authenticated,service_role;

create function public.open_main_secondary_biometric165(p_device_id uuid,p_credential text)returns jsonb
language plpgsql security definer set search_path=''as $$
declare sid uuid;fingerprint text;
begin
 sid:=private.require_secondary_bridge_session165();
 if private.is_support_identity165(auth.uid())or p_device_id is null or p_credential is null or p_credential!~'^[0-9a-f]{64}$'then raise sqlstate '42501';end if;
 select encode(extensions.digest(password_hash,'sha256'),'hex')into fingerprint from public.user_secondary_credentials where user_id=auth.uid()for share;
 if fingerprint is null or not exists(select 1 from private.secondary_biometric_devices113 d
  where d.user_id=auth.uid()and d.device_id=p_device_id and d.password_fingerprint=fingerprint
   and d.expires_at>clock_timestamp()and d.credential_hash=encode(extensions.digest(p_credential,'sha256'),'hex'))
 then raise sqlstate '42501'using message='device_registration_required';end if;
 perform private.record_secondary_verified165(auth.uid(),sid,null,null,clock_timestamp()+interval '10 minutes');
 return public.secondary_session_context165();
end $$;
revoke all on function public.open_main_secondary_biometric165(uuid,text)from public,anon,service_role;
grant execute on function public.open_main_secondary_biometric165(uuid,text)to authenticated;

-- Fingerprint reads and their existing authorization checks remain paired.
-- The only new fingerprint owner is the server-validated linked main identity.
do $patch165$
declare r record; definition text; original text; clone text; fn text; signature text;
begin
 for r in select * from(values
 ('adjustment_card_private.require_entry(uuid,text)','430fe3698aebb381a2e4e3d6523f6c60','read',false),
 ('admin_site_card_private.require_entry(uuid,text)','33a6235de93bf36643275f4d1f088bbf','read',false),
 ('attendance_entry_access_private.require_access(text,uuid)','06026a63b3f1a8b4d6c3f38a6d3fbfaa','read',false),
 ('individual_common_allowance_private.require_entry(uuid,text)','951d090982beb8aaa9f48e050149fd2b','read',false),
 ('open_admin_site_card_access60(uuid,text)','a7fb2012c7295bd727786169799283c3','read',true),
 ('open_attendance_management_access(text,uuid)','8e9738ffbea17d8a139c98b3a64ec67c','read',true),
 ('open_individual_common_allowance_access(uuid,text)','932ce6a476a5e8ae4b7b999fc8018bbf','read',true),
 ('open_payroll_adjustment_card_access60(uuid,text)','2035247b8b3b1e99627338ad1c81904a','read',true),
 ('open_secondary_biometric113(uuid,text,uuid,text)','a274c2337cbeecc64515ae7998d4a29b','read',false),
 ('private.consume_reauthentication_proof(text,jsonb,text)','4a72af5d7aaddad822d29da4c64d7a83','read',false),
 ('private.issue_reauthentication_proof(uuid,uuid,text,jsonb,text)','c605c6ef4ce7cf01d0972b7f29b310de','read',false),
 ('register_secondary_biometric113(uuid,text)','4415ab423c3b350ed5a69e0368f4b899','read',false),
 ('change_secondary_password_with_proof(text,text)','b4dad6bd9f92eb2c74be874cb7296b24','credential',false),
 ('replace_secondary_password_with_proof(text,text)','85048c10c3e69a234eec76602b9e787a','credential',false),
 ('set_secondary_password(text)','a766e2a3c6ffc012697616a9ec9d2083','credential',false),
 ('secondary_password_configured()','0ea7c8918eb5127e3ae37cf4f668b9e5','configure',false),
 ('reauthentication_capabilities()','a7a80b33b1520825b3e72c56d1fc2f88','capabilities',false)
 )as dependencies(name,expected_hash,kind,make_cached_entry)loop
  original:=pg_get_functiondef(to_regprocedure(r.name));
  if original is null or md5(original)<>r.expected_hash then
   raise exception 'support165 dependency drift: %',r.name;end if;
  definition:=original;
  if r.kind='read'then
   definition:=replace(definition,'c.user_id=auth.uid()','c.user_id=private.secondary_credential_owner165(auth.uid())');
   definition:=replace(definition,'user_id=(c->>''actor'')::uuid','user_id=private.secondary_credential_owner165((c->>''actor'')::uuid)');
   definition:=replace(definition,'where user_id=actor','where user_id=private.secondary_credential_owner165(actor)');
   definition:=replace(definition,'where user_id=p_actor','where user_id=private.secondary_credential_owner165(p_actor)');
   if definition=original then raise exception 'support165 credential fingerprint reference absent: %',r.name;end if;
   definition:=regexp_replace(definition,'\mbegin\M',E'begin\n perform private.require_support_secondary165();\n','i');
  elsif r.kind='configure'then
   definition:=replace(definition,'usc.user_id = auth.uid()','usc.user_id = private.secondary_credential_owner165(auth.uid())');
  elsif r.kind='capabilities'then
   definition:=replace(definition,'''secondary_password_change_supported'',private.reauthentication_required',
    '''secondary_password_change_supported'',not exists(select 1 from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id where s.auth_user_id=auth.uid()) and private.reauthentication_required');
   definition:=replace(definition,'''secondary_password_recovery_supported'',private.reauthentication_required',
    '''secondary_password_recovery_supported'',not exists(select 1 from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id where s.auth_user_id=auth.uid()) and private.reauthentication_required');
  else
   definition:=regexp_replace(definition,'\mbegin\M',E'begin\n if exists(select 1 from private.support_secondary_modes165 x join private.support_sub_ids142 s on s.id=x.sub_id where s.auth_user_id=auth.uid())then raise sqlstate ''42501''using message=''manage_secondary_password_from_main_id'';end if;\n','i');
   if r.name='set_secondary_password(text)'then
    definition:=replace(definition,'if required and exists(',
     'if (required or exists(select 1 from private.support_main_identities142 where auth_user_id=actor and registration_state=''registered'')) and exists(');
   end if;
  end if;
  if definition=original then raise exception 'support165 patch did not change %',r.name;end if;
  execute definition;
  if r.make_cached_entry then
   fn:=split_part(r.name,'(',1);
   clone:=replace(definition,'FUNCTION public.'||fn||'(','FUNCTION private.'||fn||'_cached165(');
   clone:=replace(clone,'public.verify_secondary_password(p_password)','private.current_support_secondary_verified165()');
   if clone=definition or strpos(clone,'public.verify_secondary_password(p_password)')>0 then
    raise exception 'support165 cached scope generation failed: %',r.name;end if;
   execute clone;
   signature:='private.'||fn||'_cached165('||split_part(r.name,'(',2);
   execute 'revoke all on function '||signature||' from public,anon,authenticated,service_role';
  end if;
 end loop;
end $patch165$;

-- Reuse a live main-secondary verification only for these existing business
-- entry grants. This API cannot issue a credential-change/recovery proof.
create function public.open_support_secondary_scope165(p_company_id uuid,p_scope text)returns jsonb
language plpgsql security definer set search_path=''as $$
declare b private.support_secondary_bindings165;
begin
 b:=private.support_bound_main165();
 if b.company_id is distinct from p_company_id or not private.support_session_verified165(b.sub_id)then
  raise sqlstate '42501'using message='main_secondary_verification_required';end if;
 case p_scope
  when 'admin_sites'then return private.open_admin_site_card_access60_cached165(p_company_id,null);
  when 'payroll_adjustments'then return private.open_payroll_adjustment_card_access60_cached165(p_company_id,null);
  when 'common_allowance'then return private.open_individual_common_allowance_access_cached165(p_company_id,null);
  when 'attendance_management'then return private.open_attendance_management_access_cached165(null,p_company_id);
  else raise sqlstate '42501'using message='unsupported_secondary_scope';
 end case;
end $$;
revoke all on function public.open_support_secondary_scope165(uuid,text)from public,anon,service_role;
grant execute on function public.open_support_secondary_scope165(uuid,text)to authenticated;
