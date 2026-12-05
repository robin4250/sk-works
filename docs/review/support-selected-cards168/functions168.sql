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
