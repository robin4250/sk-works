
-- Disposable synthetic fixtures only; do not execute on a production project.
create schema private;create schema auth;create schema extensions;
create extension pgcrypto with schema extensions;
create type public.app_role as enum('owner','admin','manager','viewer','employee');
create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('fixture.actor',true),'')::uuid$$;
create table auth.users(id uuid primary key,deleted_at timestamptz,is_anonymous bool default false,banned_until timestamptz,raw_app_meta_data jsonb default '{}',raw_user_meta_data jsonb default '{}',phone text,email text);
create table auth.sessions(id uuid primary key,user_id uuid,not_after timestamptz);
create table public.companies(id uuid primary key,name text);
create table public.company_members(company_id uuid,user_id uuid,role public.app_role,employment_ended_at timestamptz,primary key(company_id,user_id));
create table public.user_profiles(user_id uuid,display_name text);
create table public.company_approval_assignees(company_id uuid,user_id uuid,created_by uuid,primary key(company_id,user_id));
create table private.support_company_settings142(company_id uuid primary key,enabled bool,paused_consumes_seat bool default true,contracted_seats int);
create table private.support_sub_ids142(id uuid primary key default gen_random_uuid(),company_id uuid,auth_user_id uuid,requested_role text,display_name text,registration_state text default'invited',credential_state text default'unset',company_state text default'enabled',company_approved_at timestamptz,ended_at timestamptz,created_at timestamptz default now(),revision bigint default 0);
create table private.support_issued_access147(sub_id uuid primary key,company_id uuid,requested_access_profile text constraint support_issued_access147_requested_access_profile_check check(requested_access_profile in('company_full_support','company_read_only')),cards jsonb,created_by uuid,created_session_id uuid);
create table private.support_company_approvals147(sub_id uuid primary key,main_id uuid,state text default'pending',approved_by uuid,approved_session_id uuid,approved_at timestamptz);
create table private.support_main_identities142(id uuid primary key,auth_user_id uuid,registration_state text);
create table private.support_main_sub_links142(sub_id uuid primary key,main_id uuid,link_state text,recipient_display_name text,name_revision bigint default 0);
create table private.support_invites147(sub_id uuid,token_hash bytea,expires_at timestamptz,created_by uuid,created_session_id uuid,claimed_by uuid,claimed_main_id uuid,claimed_at timestamptz,revoked_at timestamptz);
create table private.support_issue_events147(company_id uuid,sub_id uuid,actor_id uuid,actor_session_id uuid,operation text);
create table private.support_business_activation143(sub_id uuid primary key,activated_at timestamptz,activated_by uuid,review_ref text);
create table private.support_business_events146(sub_id uuid,company_id uuid,actor_id uuid,actor_session_id uuid,channel text,operation text,review_ref text);
create table private.support_preparer_approvals143(sub_id uuid,company_id uuid,main_id uuid,revoked_at timestamptz);
create table private.support_prepared_links142(sub_id uuid,company_id uuid,main_id uuid,requested_access_profile text);
create table private.account_deletion_access_restrictions(user_id uuid);
create table private.member_card_capabilities(card text,position int,enabled bool default true);
create table private.member_card_access(company_id uuid,user_id uuid,card text,access text,primary key(company_id,user_id,card));
create table private.member_card_access_revisions(company_id uuid,user_id uuid,revision bigint,primary key(company_id,user_id));
create table private.member_card_access_events(company_id uuid,user_id uuid,actor_id uuid,revision bigint,previous_value jsonb,current_value jsonb);
create table public.member_feature_permissions(company_id uuid,user_id uuid,can_manage_attendance bool,can_approve_daily_report_edits bool,updated_by uuid,updated_at timestamptz,payload jsonb,primary key(company_id,user_id));
create function private.extended_cards142()returns bool language sql as $$select true$$;
create function private.current_auth_session_active138()returns bool language sql stable as $$select exists(select 1 from auth.sessions where user_id=auth.uid()and id=nullif(current_setting('fixture.sid',true),'')::uuid and(not_after is null or not_after>now()))$$;
create function private.require_reauthentication_session()returns uuid language plpgsql as $$begin if not private.current_auth_session_active138()then raise sqlstate '42501';end if;return current_setting('fixture.sid')::uuid;end$$;
create function private.lock_member_card_grants(uuid)returns void language plpgsql as $$begin end$$;
create function private.card_access_admin_company(uid uuid)returns uuid language plpgsql as $$declare cid uuid;begin select m.company_id into cid from public.company_members m join public.company_members target on target.company_id=m.company_id where m.user_id=auth.uid()and m.role in('owner','admin')and m.employment_ended_at is null and target.user_id=uid;if cid is null then raise sqlstate '42501';end if;return cid;end$$;
create function private.read_member_card_grants(uid uuid)returns jsonb language sql as $$select jsonb_build_object('company_id',m.company_id,'user_id',uid,'role',m.role,'revision',coalesce(r.revision,0),'cards',(select jsonb_object_agg(k.card,coalesce(c.access,'none'))from private.member_card_capabilities k left join private.member_card_access c on c.company_id=m.company_id and c.user_id=uid and c.card=k.card))from public.company_members m left join private.member_card_access_revisions r on r.company_id=m.company_id and r.user_id=uid where m.user_id=uid$$;
create function public.set_member_feature_permissions(uid uuid,requested_role text,permissions jsonb)returns void language plpgsql as $$declare cid uuid:=private.card_access_admin_company(uid);begin insert into public.member_feature_permissions(company_id,user_id,can_manage_attendance,can_approve_daily_report_edits,updated_by,updated_at,payload)values(cid,uid,coalesce((permissions->>'can_manage_attendance')::bool,false),coalesce((permissions->>'can_approve_daily_report_edits')::bool,false),auth.uid(),now(),permissions)on conflict(company_id,user_id)do update set can_manage_attendance=excluded.can_manage_attendance,can_approve_daily_report_edits=excluded.can_approve_daily_report_edits,payload=excluded.payload;end$$;
create function public.set_payroll_adjustment_permissions(uid uuid,can_read bool,can_edit bool)returns void language plpgsql as $$begin perform private.card_access_admin_company(uid);if can_edit and not exists(select 1 from public.company_members where user_id=uid and role='manager')then raise sqlstate '42501';end if;end$$;
create function private.my_support_sub_ids147(p_limit integer default 50,p_after uuid default null)returns jsonb language sql as $$select jsonb_build_object('contract_version',147,'actor_id',auth.uid(),'items','[]'::jsonb)$$;

CREATE OR REPLACE FUNCTION private.supported_member_card_keys()
 RETURNS text[]
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 select coalesce(array_agg(card order by position),'{}'::text[]) from private.member_card_capabilities
 where enabled and (card not in('shift_schedule','attendance_today') or private.extended_cards142())
$function$
;
CREATE OR REPLACE FUNCTION private.support_checked_cards147(profile text, cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if profile is null or profile not in('company_full_support','company_read_only')or cards is null
 or jsonb_typeof(cards)<>'object'or exists(select 1 from jsonb_each(cards)e
 where not(e.key=any(private.supported_member_card_keys()))or e.value not in('"none"'::jsonb,'"read"'::jsonb))then
  raise sqlstate'22023'using message='invalid_support_cards';end if;
 if profile='company_full_support'and cards<>'{}'::jsonb then raise sqlstate'22023';end if;
 select coalesce(jsonb_object_agg(k,case when profile='company_full_support'then
  case when k in('shift_schedule','attendance_today')then'read'else'edit'end
  else coalesce(cards->>k,'none')end),'{}'::jsonb)into result from unnest(private.supported_member_card_keys())k;
 return result;
end$function$
;
CREATE OR REPLACE FUNCTION private.support_profile147(sub uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select case when count(distinct x.profile)=1 then min(x.profile)end from(
  select p.requested_access_profile profile from private.support_prepared_links142 p
  join private.support_sub_ids142 s on s.id=p.sub_id and s.company_id=p.company_id
  join private.support_main_sub_links142 l on l.sub_id=s.id and l.main_id=p.main_id
  where s.id=sub
  union all
  select g.requested_access_profile from private.support_issued_access147 g
  join private.support_sub_ids142 s on s.id=g.sub_id and s.company_id=g.company_id where s.id=sub
 )x
$function$
;
CREATE OR REPLACE FUNCTION private.support_approval_valid147(sub uuid, mid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from private.support_preparer_approvals143 a
 join private.support_sub_ids142 s on s.id=a.sub_id and s.company_id=a.company_id
 where a.sub_id=sub and a.main_id=mid and a.revoked_at is null)
 or exists(select 1 from private.support_company_approvals147 a
 join private.support_issued_access147 g on g.sub_id=a.sub_id
 join private.support_sub_ids142 s on s.id=a.sub_id and s.company_id=g.company_id
 where a.sub_id=sub and a.main_id=mid and a.state='approved'
 and(g.requested_access_profile='company_full_support'and s.requested_role='manager'
  or g.requested_access_profile='company_read_only'and s.requested_role='viewer'))
$function$
;
CREATE OR REPLACE FUNCTION private.support_business_ready_base165(p_sub_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(
 select 1 from private.support_sub_ids142 s
 join private.support_main_sub_links142 l on l.sub_id=s.id and l.link_state='approved'
 join private.support_main_identities142 m on m.id=l.main_id and m.registration_state='registered'
 join private.support_business_activation143 b on b.sub_id=s.id and b.activated_at is not null
 join private.support_company_settings142 cs on cs.company_id=s.company_id and cs.enabled
 join auth.users mu on mu.id=m.auth_user_id and mu.deleted_at is null and not coalesce(mu.is_anonymous,false)
  and(mu.banned_until is null or mu.banned_until<=clock_timestamp())
 join auth.users su on su.id=s.auth_user_id and su.deleted_at is null and not coalesce(su.is_anonymous,false)
  and(su.banned_until is null or su.banned_until<=clock_timestamp())
 join public.company_members cm on cm.company_id=s.company_id and cm.user_id=s.auth_user_id
  and cm.role::text=s.requested_role and cm.employment_ended_at is null
 where s.id=p_sub_id and s.company_state='enabled'and s.registration_state='registered'
 and s.credential_state='ready'and s.company_approved_at is not null
 and private.support_approval_valid147(s.id,m.id)
 and private.support_profile147(s.id)is not null
 and su.raw_app_meta_data->>'sko_support_sub_id'=s.id::text
 and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=m.auth_user_id)
 and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=s.auth_user_id)
 and not exists(select 1 from public.company_members other where other.user_id=s.auth_user_id and other.company_id<>s.company_id))
$function$
;
create function private.support_business_ready146(sub uuid)returns bool language sql stable as $$select private.support_business_ready_base165(sub)$$;
CREATE OR REPLACE FUNCTION private.support_full_business146(cid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select private.current_auth_session_active138()and exists(select 1 from private.support_sub_ids142 s
 where s.auth_user_id=auth.uid()and s.company_id=cid and s.requested_role='manager'
 and private.support_profile147(s.id)='company_full_support'and private.support_business_ready146(s.id))
$function$
;
CREATE OR REPLACE FUNCTION private.support_subject_allowed143()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select case when not exists(select 1 from private.support_sub_ids142 where auth_user_id=auth.uid())then
 not exists(select 1 from auth.users where id=auth.uid()and raw_app_meta_data?'sko_support_sub_id')
 else exists(select 1 from private.support_sub_ids142 s where s.auth_user_id=auth.uid()and private.support_business_ready146(s.id))end
$function$
;
create view private.support_business_members146 as select company_id,user_id,case when user_id=auth.uid()and private.support_full_business146(company_id)then'admin'::public.app_role else role end as role,employment_ended_at from public.company_members where private.support_subject_allowed143();
create function private.account_access_allowed()returns bool language sql stable as $$select private.current_auth_session_active138()and private.support_subject_allowed143()$$;
CREATE OR REPLACE FUNCTION private.delegated_member_card_access(cid uuid, card_key text)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce((select case
   when m.role::text in ('owner','admin') then 'edit'
   when m.role::text in ('manager','viewer') then coalesce(c.access,'none')
   else 'none' end
 from private.support_business_members146 m
 left join private.member_card_access c on c.company_id=m.company_id and c.user_id=m.user_id and c.card=card_key
 where m.company_id=cid and m.user_id=auth.uid() and m.employment_ended_at is null
 and auth.uid() is not null and private.account_access_allowed() is true),'none')
$function$
;
CREATE OR REPLACE FUNCTION private.support_issuer_company147(cid uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 perform private.require_reauthentication_session();
 -- Actual membership only. A delegated support business projection cannot issue support IDs.
 if cid is null or not exists(select 1 from public.company_members m where m.company_id=cid
  and m.user_id=auth.uid()and m.role::text in('owner','admin')and m.employment_ended_at is null)
 or exists(select 1 from private.support_sub_ids142 where auth_user_id=auth.uid())
 or exists(select 1 from auth.users where id=auth.uid()and raw_app_meta_data?'sko_support_sub_id')then
  raise sqlstate'42501'using message='support_issuer_unavailable';end if;
 return cid;
end$function$
;
CREATE OR REPLACE FUNCTION private.issue_support_sub147(p_company_id uuid, p_name text, p_profile text, p_cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid;sid uuid;sub uuid;token text;settings private.support_company_settings142%rowtype;
 cards jsonb;used integer;label text;expiry timestamptz:=clock_timestamp()+interval'7 days';
begin
 cid:=private.support_issuer_company147(p_company_id);sid:=private.require_reauthentication_session();
 label:=btrim(p_name);if label is null or length(label)not between 1 and 80 or label~'[[:cntrl:]]'then raise sqlstate'22023';end if;
 cards:=private.support_checked_cards147(p_profile,p_cards);
 select *into settings from private.support_company_settings142 where company_id=cid for update;
 if not found or not settings.enabled then raise sqlstate'42501'using message='support_feature_disabled';end if;
 select count(*)into used from private.support_sub_ids142 s where s.company_id=cid
 and(s.company_state='enabled'or(coalesce(settings.paused_consumes_seat,true)and s.company_state='paused'))
 and not exists(select 1 from private.support_main_sub_links142 l where l.sub_id=s.id and l.link_state='detached');
 if settings.contracted_seats is not null and used>=settings.contracted_seats then
  raise sqlstate'42501'using message='support_seat_limit_reached';end if;
 insert into private.support_sub_ids142(company_id,requested_role,display_name)
 values(cid,case when p_profile='company_full_support'then'manager'else'viewer'end,label)returning id into sub;
 insert into private.support_issued_access147(sub_id,company_id,requested_access_profile,cards,created_by,created_session_id)
 values(sub,cid,p_profile,cards,auth.uid(),sid);
 insert into private.support_company_approvals147(sub_id)values(sub);
 token:=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','');
 insert into private.support_invites147(sub_id,token_hash,expires_at,created_by,created_session_id)
 values(sub,extensions.digest(token,'sha256'),expiry,auth.uid(),sid);
 insert into private.support_issue_events147(company_id,sub_id,actor_id,actor_session_id,operation)
 values(cid,sub,auth.uid(),sid,'issued');
 return jsonb_build_object('protocol','sko-support-issued-v1','actor_id',auth.uid(),'company_id',cid,'sub_id',sub,'issued_name',label,
 'invite_url','https://app.skojapan.com/#/support-invite?token='||token,'expires_at',expiry,'access_effective',false);
end$function$
;
CREATE OR REPLACE FUNCTION private.save_member_card_grants(p_company_id uuid, p_user_id uuid, p_role text, p_expected_role text, p_expected_revision bigint, p_expected_cards jsonb, p_cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ declare cid uuid; prior jsonb; next_value jsonb; legacy_features jsonb; key text; next_revision bigint; begin
 perform private.lock_member_card_grants(p_user_id);
 perform 1 from private.support_business_members146 m where m.user_id=auth.uid() and m.company_id=p_company_id and m.role::text in ('owner','admin') and m.employment_ended_at is null for share;
 cid:=private.card_access_admin_company(p_user_id);
 if cid is distinct from p_company_id then raise exception 'Company mismatch' using errcode='42501'; end if;
 if p_cards is null or jsonb_typeof(p_cards)<>'object' or p_expected_cards is null or jsonb_typeof(p_expected_cards)<>'object'
 or p_role is null or p_role not in ('worker','manager','viewer') or p_expected_role is null or p_expected_revision is null or p_expected_revision<0 or p_expected_revision>9007199254740990 then raise exception 'Invalid card permissions' using errcode='22023'; end if;
 if (select count(*) from jsonb_each(p_cards))<>cardinality(private.supported_member_card_keys()) or exists(select 1 from jsonb_each(p_cards) e where not (e.key=any(private.supported_member_card_keys())) or e.value not in ('"none"'::jsonb,'"read"'::jsonb,'"edit"'::jsonb)) then raise exception 'Invalid card permissions' using errcode='22023'; end if;
 if p_cards->>'shift_schedule'='edit' or p_cards->>'attendance_today'='edit' then raise sqlstate '22023' using message='Shift is read only';end if;
 if p_role='worker' and exists(select 1 from jsonb_each_text(p_cards) e where e.value<>'none') then raise exception 'General users cannot receive management cards' using errcode='42501'; end if;
 perform 1 from private.support_business_members146 m where m.company_id=cid and m.user_id=p_user_id and m.employment_ended_at is null for update;
 prior:=private.read_member_card_grants(p_user_id);
 if prior->>'role' is distinct from p_expected_role or (prior->>'revision')::bigint is distinct from p_expected_revision or prior->'cards' is distinct from p_expected_cards then raise exception 'Card permissions changed. Reload before saving.' using errcode='40001'; end if;
 select coalesce(to_jsonb(f),'{}'::jsonb) into legacy_features from public.member_feature_permissions f where f.company_id=cid and f.user_id=p_user_id;
 -- Preserve unrelated feature grants from the latest locked server state.
 if p_role is distinct from prior->>'role' then
  -- V2 explicitly supports worker/manager/viewer transitions. The older card
  -- facade intentionally freezes viewer roles, so its contract stays unchanged.
  -- The established feature setter already implements these transitions and
  -- protects the last approval assignee; it resets viewer flags to none.
  if p_role='viewer' or prior->>'role'='viewer' then
   if (select count(*)from private.support_business_members146 where user_id=auth.uid())<>1 then raise sqlstate '42501'using message='Select a single company before editing';end if;
   perform public.set_member_feature_permissions(p_user_id,p_role,coalesce(legacy_features,'{}'::jsonb));
   if p_role<>'worker' then
    perform public.set_payroll_adjustment_permissions(p_user_id,p_cards->>'payroll_adjustments'<>'none',p_role='manager'and p_cards->>'payroll_adjustments'='edit');
   end if;
  else
   perform public.save_member_card_access(p_user_id,p_role,coalesce(legacy_features,'{}'::jsonb),p_cards->>'company_tax_rates',p_cards->>'payroll_adjustments');
  end if;
 elsif p_role<>'worker' then
  if p_role='manager' and legacy_features is null then
   -- In the deployed predicate a manager without a feature row has these two
   -- effective defaults. Materializing the adjustment mirror must preserve them.
   insert into public.member_feature_permissions(company_id,user_id,can_manage_attendance,can_approve_daily_report_edits,updated_by,updated_at)
   values(cid,p_user_id,true,true,auth.uid(),now()) on conflict(company_id,user_id) do nothing;
  end if;
  -- A card-only edit must not reset unrelated payroll/invoice/people flags.
  -- The narrow legacy mirror also retains old-client adjustment audit behavior.
  perform public.set_payroll_adjustment_permissions(p_user_id,p_cards->>'payroll_adjustments'<>'none',p_cards->>'payroll_adjustments'='edit');
 end if;
 if p_role='worker' then update private.member_card_access set access='none' where company_id=cid and user_id=p_user_id and card in('shift_schedule','attendance_today');end if;
 for key in select jsonb_object_keys(p_cards) loop
  insert into private.member_card_access(company_id,user_id,card,access) values(cid,p_user_id,key,p_cards->>key)
  on conflict(company_id,user_id,card) do update set access=excluded.access;
 end loop;
 insert into private.member_card_access_revisions(company_id,user_id,revision) values(cid,p_user_id,1)
 on conflict(company_id,user_id) do update set revision=private.member_card_access_revisions.revision+1 returning revision into next_revision;
 next_value:=private.read_member_card_grants(p_user_id);
 insert into private.member_card_access_events(company_id,user_id,actor_id,revision,previous_value,current_value) values(cid,p_user_id,auth.uid(),next_revision,prior,next_value);
 return next_value;
end $function$
;
CREATE OR REPLACE FUNCTION private.approve_issued_support147(p_sub_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;cid uuid;s private.support_sub_ids142%rowtype;
 g private.support_issued_access147%rowtype;a private.support_company_approvals147%rowtype;
 l private.support_main_sub_links142%rowtype;settings private.support_company_settings142%rowtype;
 prior jsonb;cards jsonb;used integer;
begin
 sid:=private.require_reauthentication_session();
 select company_id into cid from private.support_sub_ids142 where id=p_sub_id;
 perform private.support_issuer_company147(cid);
 select *into settings from private.support_company_settings142 where company_id=cid for update;
 if not found or not settings.enabled then raise sqlstate'42501';end if;
 select *into s from private.support_sub_ids142 where id=p_sub_id for update;
 select *into g from private.support_issued_access147 where sub_id=s.id and company_id=cid;
 if not found then raise sqlstate'42501';end if;
 select *into a from private.support_company_approvals147 where sub_id=s.id for update;
 select *into l from private.support_main_sub_links142 where sub_id=s.id for update;
 if a.sub_id is null or a.main_id is null or l.sub_id is null
 or s.company_state<>'enabled'or s.registration_state<>'registered'or s.credential_state<>'ready'
 or a.state not in('pending','approved')or l.link_state<>'approved'or l.main_id is distinct from a.main_id
 or not exists(select 1 from private.support_main_identities142 m join auth.users u on u.id=m.auth_user_id
  and u.deleted_at is null and not coalesce(u.is_anonymous,false)and(u.banned_until is null or u.banned_until<=clock_timestamp())
  where m.id=l.main_id and m.registration_state='registered'
  and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=u.id))
 or not exists(select 1 from auth.users u where u.id=s.auth_user_id and u.deleted_at is null
  and not coalesce(u.is_anonymous,false)and(u.banned_until is null or u.banned_until<=clock_timestamp())
  and u.raw_app_meta_data->>'sko_support_sub_id'=s.id::text
  and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=u.id))
 or exists(select 1 from public.company_members cm where cm.user_id=s.auth_user_id
  and(cm.company_id<>cid or cm.role::text<>s.requested_role or cm.employment_ended_at is not null))
 then raise sqlstate'42501'using message='support_approval_not_ready';end if;
 if a.state='approved'then
  if not private.support_business_ready146(s.id)then raise sqlstate'42501';end if;
  return jsonb_build_object('protocol','sko-support-approval-v1','actor_id',actor,'company_id',cid,'sub_id',s.id,'approved',true);
 end if;
 select count(*)into used from private.support_sub_ids142 other where other.company_id=cid and other.id<>s.id
 and(other.company_state='enabled'or(coalesce(settings.paused_consumes_seat,true)and other.company_state='paused'))
 and not exists(select 1 from private.support_main_sub_links142 ml where ml.sub_id=other.id and ml.link_state='detached');
 if settings.contracted_seats is not null and used>=settings.contracted_seats then raise sqlstate'42501'using message='support_seat_limit_reached';end if;
 if(g.requested_access_profile='company_full_support')is distinct from(s.requested_role='manager')then raise sqlstate'42501';end if;
 insert into public.company_members(company_id,user_id,role)values(cid,s.auth_user_id,s.requested_role::public.app_role)
 on conflict(company_id,user_id)do nothing;
 -- The real issuer's authenticated operation uses the existing grant API. No fabricated issuer JWT/SID.
 prior:=private.read_member_card_grants(s.auth_user_id);
 if g.requested_access_profile='company_full_support'then
  cards:=private.support_checked_cards147(g.requested_access_profile,'{}'::jsonb);
 else
  select coalesce(jsonb_object_agg(k,coalesce(g.cards->k,'"none"'::jsonb)),'{}'::jsonb)into cards
  from unnest(private.supported_member_card_keys())k;
  cards:=private.support_checked_cards147(g.requested_access_profile,cards);
 end if;
 perform private.save_member_card_grants(cid,s.auth_user_id,s.requested_role,prior->>'role',
  (prior->>'revision')::bigint,prior->'cards',cards);
 update private.support_company_approvals147 set state='approved',approved_by=actor,
  approved_session_id=sid,approved_at=clock_timestamp()where sub_id=s.id;
 update private.support_sub_ids142 set company_approved_at=clock_timestamp(),revision=revision+1 where id=s.id;
 insert into private.support_business_activation143(sub_id,activated_at,activated_by,review_ref)
 values(s.id,clock_timestamp(),actor,'Authenticated company approval of issued support invitation147')
 on conflict(sub_id) do update set activated_at=excluded.activated_at,
  activated_by=excluded.activated_by,review_ref=excluded.review_ref;
 if s.requested_role='manager'then insert into public.company_approval_assignees(company_id,user_id,created_by)
  values(cid,s.auth_user_id,actor)on conflict(company_id,user_id)do nothing;end if;
 insert into private.support_issue_events147(company_id,sub_id,actor_id,actor_session_id,operation)
 values(cid,s.id,actor,sid,'approved');
 insert into private.support_business_events146(sub_id,company_id,actor_id,actor_session_id,channel,operation,review_ref)
 values(s.id,cid,actor,sid,'authenticated_action','activated','Company approval of issued support invitation147');
 if private.require_reauthentication_session()is distinct from sid then raise sqlstate'40001';end if;
 return jsonb_build_object('protocol','sko-support-approval-v1','actor_id',actor,'company_id',cid,'sub_id',s.id,'approved',true);
end$function$
;
CREATE OR REPLACE FUNCTION private.issued_support_workspace147(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid;sid uuid;items jsonb;settings private.support_company_settings142%rowtype;
begin
 cid:=private.support_issuer_company147(p_company_id);sid:=private.require_reauthentication_session();
 select *into settings from private.support_company_settings142 where company_id=cid;
 select coalesce(jsonb_agg(jsonb_build_object('sub_id',s.id,'issued_name',coalesce(s.display_name,'サポートID'),
 'revision',s.revision,'role',s.requested_role,'requested_access_profile',private.support_profile147(s.id),
 'company_state',s.company_state,'link_state',l.link_state,'credential_ready',s.credential_state='ready',
 'access_effective',private.support_business_ready146(s.id),
 'state',case when s.company_state='ended'or l.link_state='detached'then'ended'
  when s.company_state='paused'or not coalesce(settings.enabled,false)then'paused'
  when private.support_business_ready146(s.id)then'active'
  when l.main_id is null then'awaiting_recipient'when s.credential_state<>'ready'then'awaiting_credentials'else'awaiting_approval'end,
 'recipient_name',coalesce(p.display_name,u.raw_user_meta_data->>'display_name'),
 'recipient_contact',coalesce(u.phone,u.email),
 'can_approve',coalesce(a.state='pending'and s.credential_state='ready'and l.link_state='approved'and s.company_state='enabled'and coalesce(settings.enabled,false),false),
 'can_rotate',coalesce(g.sub_id is not null and l.main_id is null and s.company_state='enabled'and coalesce(settings.enabled,false),false))order by s.created_at,s.id),'[]'::jsonb)
 into items from private.support_sub_ids142 s
 left join private.support_issued_access147 g on g.sub_id=s.id
 left join private.support_company_approvals147 a on a.sub_id=s.id
 left join private.support_main_sub_links142 l on l.sub_id=s.id
 left join private.support_main_identities142 m on m.id=l.main_id
 left join auth.users u on u.id=m.auth_user_id
 left join public.user_profiles p on p.user_id=u.id
 where s.company_id=cid;
 if private.require_reauthentication_session()is distinct from sid then raise sqlstate'40001';end if;
 return jsonb_build_object('protocol','sko-support-issuer-v1','actor_id',auth.uid(),'company_id',cid,
 'company_name',(select name from public.companies where id=cid),
 'enabled',coalesce(settings.enabled,false),'contracted_seats',settings.contracted_seats,
 'card_keys',to_jsonb(private.supported_member_card_keys()),'items',items);
end$function$
;

CREATE OR REPLACE FUNCTION private.set_member_feature_permissions_before_card_lock(p_user_id uuid, p_role text, p_permissions jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_actor uuid := auth.uid();
  v_company_id uuid;
  v_target_role text;
  v_assignee_count integer;
  v_can_manage_attendance boolean;
  v_can_manage_people boolean;
  v_can_manage_partner_chat boolean;
  v_can_manage_vehicles boolean;
  v_can_manage_routes boolean;
begin
  select cm.company_id into v_company_id
  from private.support_business_members146 cm
  where cm.user_id=v_actor and cm.employment_ended_at is null and cm.role::text in ('owner','admin')
  limit 1;

  if v_company_id is null then
    raise exception 'owner or admin permission required';
  end if;

  select cm.role::text into v_target_role
  from private.support_business_members146 cm
  where cm.company_id=v_company_id and cm.user_id=p_user_id
  limit 1;

  if v_target_role is null then raise exception 'target user is not in company'; end if;
  if v_target_role='owner' then raise exception 'owner role cannot be changed'; end if;
  if p_role not in ('admin','manager','viewer','worker') then raise exception 'invalid role'; end if;

  if p_role in ('viewer','worker') and exists(
    select 1 from public.company_approval_assignees
    where company_id=v_company_id and user_id=p_user_id
  ) then
    select count(*) into v_assignee_count
    from public.company_approval_assignees
    where company_id=v_company_id;
    if v_assignee_count<=1 then
      raise exception 'remove approval duty after assigning another approver';
    end if;
    delete from public.company_approval_assignees
    where company_id=v_company_id and user_id=p_user_id;
  end if;

  update public.company_members
  set role=p_role::public.app_role
  where company_id=v_company_id and user_id=p_user_id;

  if p_role in ('admin','worker') then
    delete from public.member_feature_permissions
    where company_id=v_company_id and user_id=p_user_id;
    return;
  end if;

  if p_role = 'viewer' then
    p_permissions := '{}'::jsonb;
  end if;

  v_can_manage_attendance :=
    coalesce((p_permissions->>'can_manage_attendance')::boolean,false);
  v_can_manage_people :=
    coalesce((p_permissions->>'can_manage_people')::boolean,false);
  v_can_manage_partner_chat :=
    coalesce((p_permissions->>'can_manage_partner_chat')::boolean,false);
  v_can_manage_vehicles :=
    coalesce((p_permissions->>'can_manage_vehicles')::boolean,false);
  v_can_manage_routes :=
    coalesce((p_permissions->>'can_manage_routes')::boolean,false);

  insert into public.member_feature_permissions(
    company_id,user_id,
    can_approve_daily_report_edits,
    can_manage_attendance,
    can_manage_people,
    can_view_invoices,
    can_manage_invoices,
    can_view_admin_site_data,
    can_manage_admin_site_data,
    can_manage_payroll,
    can_manage_partner_chat,
    can_manage_vehicles,
    can_manage_routes,
    updated_by,updated_at
  ) values(
    v_company_id,p_user_id,
    false,
    v_can_manage_attendance,
    v_can_manage_people,
    false,false,false,false,false,
    v_can_manage_partner_chat,
    v_can_manage_vehicles,
    v_can_manage_routes,
    v_actor,now()
  )
  on conflict(company_id,user_id) do update
  set can_approve_daily_report_edits=false,
      can_manage_attendance=excluded.can_manage_attendance,
      can_manage_people=excluded.can_manage_people,
      can_view_invoices=false,
      can_manage_invoices=false,
      can_view_admin_site_data=false,
      can_manage_admin_site_data=false,
      can_manage_payroll=false,
      can_manage_partner_chat=excluded.can_manage_partner_chat,
      can_manage_vehicles=excluded.can_manage_vehicles,
      can_manage_routes=excluded.can_manage_routes,
      updated_by=v_actor,
      updated_at=now();
end;
$function$
;
CREATE OR REPLACE FUNCTION private.set_payroll_adjustment_permissions_before_card_lock(p_user_id uuid, p_can_view boolean, p_can_manage boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_actor uuid := auth.uid();
  v_company_id uuid;
  v_target_role text;
  v_view boolean;
  v_manage boolean;
begin
  select cm.company_id
  into v_company_id
  from private.support_business_members146 cm
  where cm.user_id = v_actor and cm.employment_ended_at is null
    and cm.role::text in ('owner','admin')
  limit 1;

  if v_company_id is null then
    raise exception 'owner or admin permission required';
  end if;

  select cm.role::text
  into v_target_role
  from private.support_business_members146 cm
  where cm.company_id = v_company_id
    and cm.user_id = p_user_id
  limit 1;

  if v_target_role is null then
    raise exception 'target user is not in company';
  end if;

  if v_target_role in ('owner','admin') then
    return;
  end if;

  v_manage :=
    v_target_role = 'manager'
    and coalesce(p_can_manage, false);
  v_view :=
    coalesce(p_can_view, false)
    or v_manage;

  insert into public.member_feature_permissions(
    company_id,
    user_id,
    can_view_payroll_adjustments,
    can_manage_payroll_adjustments,
    updated_by,
    updated_at
  )
  values(
    v_company_id,
    p_user_id,
    v_view,
    v_manage,
    v_actor,
    now()
  )
  on conflict(company_id,user_id) do update
  set can_view_payroll_adjustments =
        excluded.can_view_payroll_adjustments,
      can_manage_payroll_adjustments =
        excluded.can_manage_payroll_adjustments,
      updated_by = v_actor,
      updated_at = now();

  insert into public.payroll_adjustment_audit_log(
    company_id,
    action,
    target_kind,
    target_id,
    actor_user_id,
    details
  )
  values(
    v_company_id,
    'permission_change',
    'user',
    p_user_id,
    v_actor,
    jsonb_build_object(
      'role', v_target_role,
      'can_view', v_view,
      'can_manage', v_manage
    )
  );
end;
$function$
;

alter table public.member_feature_permissions
 add column can_manage_people boolean default false,
 add column can_view_invoices boolean default false,
 add column can_manage_invoices boolean default false,
 add column can_view_admin_site_data boolean default false,
 add column can_manage_admin_site_data boolean default false,
 add column can_manage_payroll boolean default false,
 add column can_manage_partner_chat boolean default false,
 add column can_manage_vehicles boolean default false,
 add column can_manage_routes boolean default false,
 add column can_view_payroll_adjustments boolean default false,
 add column can_manage_payroll_adjustments boolean default false;
create table public.payroll_adjustment_audit_log(company_id uuid,action text,target_kind text,target_id uuid,actor_user_id uuid,details jsonb);
create or replace function public.set_member_feature_permissions(uid uuid,requested_role text,permissions jsonb)returns void language plpgsql as $$begin perform private.lock_member_card_grants(uid);perform private.set_member_feature_permissions_before_card_lock(uid,requested_role,permissions);end$$;
create or replace function public.set_payroll_adjustment_permissions(uid uuid,can_read bool,can_edit bool)returns void language plpgsql as $$begin perform private.lock_member_card_grants(uid);perform private.set_payroll_adjustment_permissions_before_card_lock(uid,can_read,can_edit);end$$;

create function private.secondary_ticket_valid165(actor uuid,sid uuid)returns bool language sql as $$select actor=auth.uid()and sid=current_setting('fixture.sid')::uuid and private.current_auth_session_active138()and coalesce(current_setting('fixture.verified',true),'false')='true'$$;


-- Card-specific support uses the existing member-card grant contracts.
-- No existing support ID is changed, and selected IDs never receive the
-- full-business/admin projection. Issuer approval and both identities remain.
alter table private.support_issued_access147 drop constraint support_issued_access147_requested_access_profile_check;
alter table private.support_issued_access147 add constraint support_issued_access147_requested_access_profile_check
 check(requested_access_profile in('company_full_support','company_read_only','company_selected'));

create function private.support_selected_role168(cards jsonb)returns text
language sql immutable set search_path=''as $$
 select case when exists(select 1 from jsonb_each_text(cards)where value='edit')then'manager'else'viewer'end
$$;
revoke all on function private.support_selected_role168(jsonb)from public,anon,authenticated,service_role;

create or replace function private.support_checked_cards147(profile text,cards jsonb)returns jsonb
language plpgsql stable security definer set search_path=''as $$
declare result jsonb;
begin
 if profile is null or profile not in('company_full_support','company_read_only','company_selected')or cards is null
  or jsonb_typeof(cards)<>'object'or exists(select 1 from jsonb_each(cards)e
   where not(e.key=any(private.supported_member_card_keys()))or e.value not in('"none"'::jsonb,'"read"'::jsonb,'"edit"'::jsonb)
    or(profile<>'company_selected'and e.value='"edit"'::jsonb))then
  raise sqlstate'22023'using message='invalid_support_cards';end if;
 if profile='company_full_support'and cards<>'{}'::jsonb then raise sqlstate'22023';end if;
 if profile='company_selected'and exists(select 1 from jsonb_each_text(cards)e
  where(e.key in('company_documents','admin_sites','vehicle_routes')and e.value<>'none')
   or(e.key in('attendance_list','attendance_today','shift_schedule')and e.value='edit'))then
  raise sqlstate'22023'using message='unsupported_selected_support_card';end if;
 select coalesce(jsonb_object_agg(k,case when profile='company_full_support'then
  case when k in('shift_schedule','attendance_today')then'read'else'edit'end
  else coalesce(cards->>k,'none')end),'{}'::jsonb)into result from unnest(private.supported_member_card_keys())k;
 if profile='company_selected'and not exists(select 1 from jsonb_each_text(result)where value<>'none')then
  raise sqlstate'22023'using message='select_at_least_one_support_card';end if;
 return result;
end $$;
CREATE OR REPLACE FUNCTION private.issue_support_sub147(p_company_id uuid, p_name text, p_profile text, p_cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid;sid uuid;sub uuid;token text;settings private.support_company_settings142%rowtype;
 cards jsonb;used integer;label text;expiry timestamptz:=clock_timestamp()+interval'7 days';
begin
 cid:=private.support_issuer_company147(p_company_id);sid:=private.require_reauthentication_session();
 label:=btrim(p_name);if label is null or length(label)not between 1 and 80 or label~'[[:cntrl:]]'then raise sqlstate'22023';end if;
 cards:=private.support_checked_cards147(p_profile,p_cards);
 if p_profile='company_selected'and not private.secondary_ticket_valid165(auth.uid(),sid)then raise sqlstate'42501'using message='main_secondary_verification_required';end if;
 select *into settings from private.support_company_settings142 where company_id=cid for update;
 if not found or not settings.enabled then raise sqlstate'42501'using message='support_feature_disabled';end if;
 select count(*)into used from private.support_sub_ids142 s where s.company_id=cid
 and(s.company_state='enabled'or(coalesce(settings.paused_consumes_seat,true)and s.company_state='paused'))
 and not exists(select 1 from private.support_main_sub_links142 l where l.sub_id=s.id and l.link_state='detached');
 if settings.contracted_seats is not null and used>=settings.contracted_seats then
  raise sqlstate'42501'using message='support_seat_limit_reached';end if;
 insert into private.support_sub_ids142(company_id,requested_role,display_name)
 values(cid,case when p_profile='company_full_support'then'manager'when p_profile='company_selected'then private.support_selected_role168(cards)else'viewer'end,label)returning id into sub;
 insert into private.support_issued_access147(sub_id,company_id,requested_access_profile,cards,created_by,created_session_id)
 values(sub,cid,p_profile,cards,auth.uid(),sid);
 insert into private.support_company_approvals147(sub_id)values(sub);
 token:=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','');
 insert into private.support_invites147(sub_id,token_hash,expires_at,created_by,created_session_id)
 values(sub,extensions.digest(token,'sha256'),expiry,auth.uid(),sid);
 insert into private.support_issue_events147(company_id,sub_id,actor_id,actor_session_id,operation)
 values(cid,sub,auth.uid(),sid,'issued');
 return jsonb_build_object('protocol','sko-support-issued-v1','actor_id',auth.uid(),'company_id',cid,'sub_id',sub,'issued_name',label,
 'invite_url','https://app.skojapan.com/#/support-invite?token='||token,'expires_at',expiry,'access_effective',false);
end$function$
;

CREATE OR REPLACE FUNCTION private.support_approval_valid147(sub uuid, mid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from private.support_preparer_approvals143 a
 join private.support_sub_ids142 s on s.id=a.sub_id and s.company_id=a.company_id
 where a.sub_id=sub and a.main_id=mid and a.revoked_at is null)
 or exists(select 1 from private.support_company_approvals147 a
 join private.support_issued_access147 g on g.sub_id=a.sub_id
 join private.support_sub_ids142 s on s.id=a.sub_id and s.company_id=g.company_id
 where a.sub_id=sub and a.main_id=mid and a.state='approved'
 and(g.requested_access_profile='company_full_support'and s.requested_role='manager'
  or g.requested_access_profile='company_read_only'and s.requested_role='viewer'
  or g.requested_access_profile='company_selected'and s.requested_role=private.support_selected_role168(g.cards)))
$function$
;

CREATE OR REPLACE FUNCTION private.approve_issued_support147(p_sub_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;cid uuid;s private.support_sub_ids142%rowtype;
 g private.support_issued_access147%rowtype;a private.support_company_approvals147%rowtype;
 l private.support_main_sub_links142%rowtype;settings private.support_company_settings142%rowtype;
 prior jsonb;cards jsonb;used integer;
begin
 sid:=private.require_reauthentication_session();
 select company_id into cid from private.support_sub_ids142 where id=p_sub_id;
 perform private.support_issuer_company147(cid);
 select *into settings from private.support_company_settings142 where company_id=cid for update;
 if not found or not settings.enabled then raise sqlstate'42501';end if;
 select *into s from private.support_sub_ids142 where id=p_sub_id for update;
 select *into g from private.support_issued_access147 where sub_id=s.id and company_id=cid;
 if not found then raise sqlstate'42501';end if;
 select *into a from private.support_company_approvals147 where sub_id=s.id for update;
 select *into l from private.support_main_sub_links142 where sub_id=s.id for update;
 if a.sub_id is null or a.main_id is null or l.sub_id is null
 or s.company_state<>'enabled'or s.registration_state<>'registered'or s.credential_state<>'ready'
 or a.state not in('pending','approved')or l.link_state<>'approved'or l.main_id is distinct from a.main_id
 or not exists(select 1 from private.support_main_identities142 m join auth.users u on u.id=m.auth_user_id
  and u.deleted_at is null and not coalesce(u.is_anonymous,false)and(u.banned_until is null or u.banned_until<=clock_timestamp())
  where m.id=l.main_id and m.registration_state='registered'
  and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=u.id))
 or not exists(select 1 from auth.users u where u.id=s.auth_user_id and u.deleted_at is null
  and not coalesce(u.is_anonymous,false)and(u.banned_until is null or u.banned_until<=clock_timestamp())
  and u.raw_app_meta_data->>'sko_support_sub_id'=s.id::text
  and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=u.id))
 or exists(select 1 from public.company_members cm where cm.user_id=s.auth_user_id
  and(cm.company_id<>cid or cm.role::text<>s.requested_role or cm.employment_ended_at is not null))
 then raise sqlstate'42501'using message='support_approval_not_ready';end if;
 if a.state='approved'then
  if not private.support_business_ready146(s.id)then raise sqlstate'42501';end if;
  return jsonb_build_object('protocol','sko-support-approval-v1','actor_id',actor,'company_id',cid,'sub_id',s.id,'approved',true);
 end if;
 select count(*)into used from private.support_sub_ids142 other where other.company_id=cid and other.id<>s.id
 and(other.company_state='enabled'or(coalesce(settings.paused_consumes_seat,true)and other.company_state='paused'))
 and not exists(select 1 from private.support_main_sub_links142 ml where ml.sub_id=other.id and ml.link_state='detached');
 if settings.contracted_seats is not null and used>=settings.contracted_seats then raise sqlstate'42501'using message='support_seat_limit_reached';end if;
 if s.requested_role is distinct from(case when g.requested_access_profile='company_full_support'then'manager'when g.requested_access_profile='company_selected'then private.support_selected_role168(g.cards)else'viewer'end)then raise sqlstate'42501';end if;
 if g.requested_access_profile='company_selected'and not private.secondary_ticket_valid165(actor,sid)then raise sqlstate'42501'using message='main_secondary_verification_required';end if;
 insert into public.company_members(company_id,user_id,role)values(cid,s.auth_user_id,s.requested_role::public.app_role)
 on conflict(company_id,user_id)do nothing;
 -- The real issuer's authenticated operation uses the existing grant API. No fabricated issuer JWT/SID.
 if g.requested_access_profile='company_selected'then
  -- Do not inherit manager defaults or approval assignment outside the selected cards.
  perform public.set_member_feature_permissions(s.auth_user_id,s.requested_role,
   '{"can_approve_daily_report_edits":false,"can_manage_attendance":false,"can_manage_people":false,"can_view_invoices":false,"can_manage_invoices":false,"can_view_admin_site_data":false,"can_manage_admin_site_data":false,"can_manage_payroll":false,"can_manage_partner_chat":false,"can_view_payroll_adjustments":false,"can_manage_payroll_adjustments":false}'::jsonb);
 end if;
 prior:=private.read_member_card_grants(s.auth_user_id);
 if g.requested_access_profile='company_full_support'then
  cards:=private.support_checked_cards147(g.requested_access_profile,'{}'::jsonb);
 else
  select coalesce(jsonb_object_agg(k,coalesce(g.cards->k,'"none"'::jsonb)),'{}'::jsonb)into cards
  from unnest(private.supported_member_card_keys())k;
  cards:=private.support_checked_cards147(g.requested_access_profile,cards);
 end if;
 perform private.save_member_card_grants(cid,s.auth_user_id,s.requested_role,prior->>'role',
  (prior->>'revision')::bigint,prior->'cards',cards);
 update private.support_company_approvals147 set state='approved',approved_by=actor,
  approved_session_id=sid,approved_at=clock_timestamp()where sub_id=s.id;
 update private.support_sub_ids142 set company_approved_at=clock_timestamp(),revision=revision+1 where id=s.id;
 insert into private.support_business_activation143(sub_id,activated_at,activated_by,review_ref)
 values(s.id,clock_timestamp(),actor,'Authenticated company approval of issued support invitation147')
 on conflict(sub_id) do update set activated_at=excluded.activated_at,
  activated_by=excluded.activated_by,review_ref=excluded.review_ref;
 if s.requested_role='manager'and g.requested_access_profile='company_full_support'then insert into public.company_approval_assignees(company_id,user_id,created_by)
  values(cid,s.auth_user_id,actor)on conflict(company_id,user_id)do nothing;end if;
 insert into private.support_issue_events147(company_id,sub_id,actor_id,actor_session_id,operation)
 values(cid,s.id,actor,sid,'approved');
 insert into private.support_business_events146(sub_id,company_id,actor_id,actor_session_id,channel,operation,review_ref)
 values(s.id,cid,actor,sid,'authenticated_action','activated','Company approval of issued support invitation147');
 if private.require_reauthentication_session()is distinct from sid then raise sqlstate'40001';end if;
 return jsonb_build_object('protocol','sko-support-approval-v1','actor_id',actor,'company_id',cid,'sub_id',s.id,'approved',true);
end$function$
;

CREATE OR REPLACE FUNCTION private.issued_support_workspace147(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid;sid uuid;items jsonb;settings private.support_company_settings142%rowtype;
begin
 cid:=private.support_issuer_company147(p_company_id);sid:=private.require_reauthentication_session();
 select *into settings from private.support_company_settings142 where company_id=cid;
 select coalesce(jsonb_agg(jsonb_build_object('sub_id',s.id,'issued_name',coalesce(s.display_name,'サポートID'),
 'revision',s.revision,'role',s.requested_role,'requested_access_profile',private.support_profile147(s.id),
 'requested_cards',coalesce(g.cards,'{}'::jsonb),
 'company_state',s.company_state,'link_state',l.link_state,'credential_ready',s.credential_state='ready',
 'access_effective',private.support_business_ready146(s.id),
 'state',case when s.company_state='ended'or l.link_state='detached'then'ended'
  when s.company_state='paused'or not coalesce(settings.enabled,false)then'paused'
  when private.support_business_ready146(s.id)then'active'
  when l.main_id is null then'awaiting_recipient'when s.credential_state<>'ready'then'awaiting_credentials'else'awaiting_approval'end,
 'recipient_name',coalesce(p.display_name,u.raw_user_meta_data->>'display_name'),
 'recipient_contact',coalesce(u.phone,u.email),
 'can_approve',coalesce(a.state='pending'and s.credential_state='ready'and l.link_state='approved'and s.company_state='enabled'and coalesce(settings.enabled,false),false),
 'can_rotate',coalesce(g.sub_id is not null and l.main_id is null and s.company_state='enabled'and coalesce(settings.enabled,false),false))order by s.created_at,s.id),'[]'::jsonb)
 into items from private.support_sub_ids142 s
 left join private.support_issued_access147 g on g.sub_id=s.id
 left join private.support_company_approvals147 a on a.sub_id=s.id
 left join private.support_main_sub_links142 l on l.sub_id=s.id
 left join private.support_main_identities142 m on m.id=l.main_id
 left join auth.users u on u.id=m.auth_user_id
 left join public.user_profiles p on p.user_id=u.id
 where s.company_id=cid;
 if private.require_reauthentication_session()is distinct from sid then raise sqlstate'40001';end if;
 return jsonb_build_object('protocol','sko-support-issuer-v1','actor_id',auth.uid(),'company_id',cid,
 'company_name',(select name from public.companies where id=cid),
 'enabled',coalesce(settings.enabled,false),'contracted_seats',settings.contracted_seats,
 'card_keys',to_jsonb(private.supported_member_card_keys()),'items',items);
end$function$
;

-- New clients can manage selected profiles. Old issuer pages continue showing
-- their compatible IDs instead of failing their whole list on a new enum.
create function public.issued_support_workspace168(p_company_id uuid)returns jsonb
language sql set search_path=''as $$select private.issued_support_workspace147(p_company_id)$$;
create function public.my_support_sub_ids168(p_limit integer default 50,p_after uuid default null)returns jsonb
language sql set search_path=''as $$select private.my_support_sub_ids147(p_limit,p_after)$$;
create or replace function public.issued_support_workspace147(p_company_id uuid)returns jsonb
language sql set search_path=''as $$
 select jsonb_set(w,'{items}',coalesce((select jsonb_agg(e)from jsonb_array_elements(w->'items')e where e->>'requested_access_profile'<>'company_selected'),'[]'::jsonb))
 from(select private.issued_support_workspace147(p_company_id)w)x
$$;
create or replace function public.my_support_sub_ids147(p_limit integer default 50,p_after uuid default null)returns jsonb
language sql set search_path=''as $$
 select jsonb_set(w,'{items}',coalesce((select jsonb_agg(e)from jsonb_array_elements(w->'items')e where e->>'requested_access_profile'<>'company_selected'),'[]'::jsonb))
 from(select private.my_support_sub_ids147(p_limit,p_after)w)x
$$;
revoke all on function public.issued_support_workspace168(uuid),public.my_support_sub_ids168(integer,uuid)from public,anon,service_role;
grant execute on function public.issued_support_workspace168(uuid),public.my_support_sub_ids168(integer,uuid)to authenticated;

create or replace function private.account_access_allowed()returns bool language sql stable as $$select private.current_auth_session_active138()$$;
create function public.account_server_access_allowed(uid uuid)returns bool language sql stable as $$select uid=auth.uid()and private.current_auth_session_active138()$$;

CREATE OR REPLACE FUNCTION private.support_business_identity146()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;s private.support_sub_ids142%rowtype;mid uuid;
begin
 sid:=private.require_reauthentication_session();
 select *into s from private.support_sub_ids142 where auth_user_id=actor;
 if not found then
  if exists(select 1 from auth.users where id=actor and raw_app_meta_data?'sko_support_sub_id')
   then raise sqlstate'42501';end if;
  return null;
 end if;
 if not private.support_business_ready146(s.id)then raise sqlstate'42501';end if;
 select m.auth_user_id into mid from private.support_main_identities142 m
 join private.support_main_sub_links142 l on l.main_id=m.id and l.sub_id=s.id and l.link_state='approved';
 return jsonb_build_object('protocol','sko-support-business-v1','actor_id',actor,'session_id',sid,
 'sub_id',s.id,'company_id',s.company_id,'main_actor_id',mid,
 'actual_role',s.requested_role,'full_business',private.support_full_business146(s.company_id));
end$function$
;
create schema document_warehouse87_private;
create table document_warehouse87_private.permissions(company_id uuid,user_id uuid,value jsonb);
create table private.expense_claims("id" uuid,"company_id" uuid,"applicant_id" uuid,"applicant_name" text,"created_by" uuid,"incurred_on" date,"description" text,"amount_yen" integer,"submitted_at" timestamp with time zone,"approval" text,"allocation" text,"counterparty_id" uuid,"counterparty_name" text,"revision" integer,"withdrawn" boolean);
create table private.expense_receipts("claim_id" uuid,"company_id" uuid,"applicant_id" uuid,"created_by" uuid,"object_path" text,"sha256" text,"size_bytes" integer,"mime_type" text,"attached" boolean,"created_at" timestamp with time zone);
create table private.expense_approval_settings(company_id uuid,approver_ids uuid[],revision int);
CREATE OR REPLACE FUNCTION document_warehouse87_private.caps(cid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb:='{}';r text;k text;full_access boolean:=false;card text;begin
 select role::text into r from private.support_business_members146 where company_id=cid and user_id=auth.uid()and employment_ended_at is null;
 card:='edit'; -- Warehouse capabilities are independent of financial cards.
 full_access:=r in('owner','admin')and card='edit';
 if not full_access and r in('manager','viewer')and card in('read','edit')then select value into v from document_warehouse87_private.permissions where company_id=cid and user_id=auth.uid();end if;
 v:=coalesce(v,'{}');
 foreach k in array array['read','template_create','template_edit','template_trash','draft_create','draft_edit','draft_trash','share','stamp_use']loop
 v:=jsonb_set(v,array[k],to_jsonb(full_access or(card='edit'and coalesce((v->>k)::boolean,false))),true);end loop;
 return v||jsonb_build_object('manage_permissions',full_access,'stamp_register',full_access);
end; $function$
;
CREATE OR REPLACE FUNCTION document_warehouse87_private.operator(cid uuid)
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from jsonb_each(document_warehouse87_private.caps(cid))j where j.value='true'::jsonb)
$function$
;
CREATE OR REPLACE FUNCTION private.expense_review_access(p_company uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare role_name text; selected uuid[];
begin
 if auth.uid() is null or not private.account_access_allowed() then raise exception 'account unavailable' using errcode='42501'; end if;
 select m.role::text into role_name from public.company_members m join public.companies c on c.id=m.company_id where m.company_id=p_company and m.user_id=auth.uid() and m.employment_ended_at is null;
 if not found then raise exception 'company membership required' using errcode='42501'; end if;
 select approver_ids into selected from private.expense_approval_settings where company_id=p_company;
 return jsonb_build_object('can_configure',role_name in ('owner','admin'),'can_review',role_name in ('owner','admin','manager','viewer') and auth.uid()=any(coalesce(selected,'{}'::uuid[])));
end $function$
;
CREATE OR REPLACE FUNCTION private.expense_receipt_access(p_path text, p_write boolean)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare receipt private.expense_receipts%rowtype;
begin
 if auth.uid() is null or not private.account_access_allowed() then return false;end if;
 select * into receipt from private.expense_receipts where object_path=case when right(p_path,10)='.thumb.jpg' then left(p_path,length(p_path)-10) else p_path end;
 if not found or not exists(select 1 from public.company_members where company_id=receipt.company_id and user_id=auth.uid() and employment_ended_at is null) then return false;end if;
 if p_write then return receipt.created_by=auth.uid() and not receipt.attached;end if;
 if receipt.created_by=auth.uid() then return true;end if;
 return receipt.attached and exists(select 1 from private.expense_claims where id=receipt.claim_id and company_id=receipt.company_id)
  and (coalesce((private.expense_review_access(receipt.company_id)->>'can_review')::boolean,false)
   or coalesce((private.expense_review_access(receipt.company_id)->>'can_configure')::boolean,false));
end $function$
;
create or replace function private.support_business_ready146(sub uuid)returns bool language sql stable as $$
 select private.support_business_ready_base165(sub)and
 case when exists(select 1 from private.support_sub_ids142 where id=sub and auth_user_id=auth.uid())
 then private.current_auth_session_active138()and coalesce(current_setting('fixture.verified',true),'false')='true'else true end
$$;
