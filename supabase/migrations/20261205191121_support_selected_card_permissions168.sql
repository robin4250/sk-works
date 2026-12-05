do $guards168$begin
 if md5(pg_get_functiondef('private.support_checked_cards147(text,jsonb)'::regprocedure))<>'0a65eadf9122f3001af9926762ac746b'then raise exception 'support168 drift: private.support_checked_cards147';end if;
 if md5(pg_get_functiondef('private.issue_support_sub147(uuid,text,text,jsonb)'::regprocedure))<>'1b0fe9a8d6ae74404f564f1abf70e7d9'then raise exception 'support168 drift: private.issue_support_sub147';end if;
 if md5(pg_get_functiondef('private.approve_issued_support147(uuid)'::regprocedure))<>'9e2d44ea1a1fb2f205afb69c75e6ea67'then raise exception 'support168 drift: private.approve_issued_support147';end if;
 if md5(pg_get_functiondef('private.support_approval_valid147(uuid,uuid)'::regprocedure))<>'76ff1f96188daf844d8081caa1f41fe5'then raise exception 'support168 drift: private.support_approval_valid147';end if;
 if md5(pg_get_functiondef('private.issued_support_workspace147(uuid)'::regprocedure))<>'408ac57597475aca31c23c1e111bb8c2'then raise exception 'support168 drift: private.issued_support_workspace147';end if;
end $guards168$;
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
