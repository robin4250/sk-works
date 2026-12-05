-- Opt-in card extension: existing 14-card clients retain their exact contract.
alter table private.member_card_access drop constraint member_card_access_card_check;
alter table private.member_card_access add constraint member_card_access_card_check check(card=any(ARRAY['company_tax_rates'::text,'payroll_adjustments'::text,'payroll_settings'::text,'admin_sites'::text,'vehicle_routes'::text,'attendance_list'::text,'company_common_allowances'::text,'trade_documents'::text,'invoice_payments'::text,'payroll_review'::text,'company_documents'::text,'employee_register'::text,'employee_resources'::text,'trade_companies'::text,'shift_schedule'::text]));
alter table private.member_card_capabilities drop constraint member_card_capabilities_card_check;
alter table private.member_card_capabilities add constraint member_card_capabilities_card_check check(card=any(ARRAY['company_tax_rates'::text,'payroll_adjustments'::text,'payroll_settings'::text,'admin_sites'::text,'vehicle_routes'::text,'attendance_list'::text,'company_common_allowances'::text,'trade_documents'::text,'invoice_payments'::text,'payroll_review'::text,'company_documents'::text,'employee_register'::text,'employee_resources'::text,'trade_companies'::text,'shift_schedule'::text]));
alter table private.member_card_capabilities drop constraint member_card_capabilities_position_check;
alter table private.member_card_capabilities add constraint member_card_capabilities_position_check check(position between 1 and 15);
insert into private.member_card_capabilities(card,position,enabled) values('shift_schedule',15,true);
alter table private.member_card_access add constraint member_card_shift_readonly142 check(card<>'shift_schedule' or access in('none','read'));
create function private.extended_cards142() returns boolean language sql stable set search_path='' as $$
 select coalesce(current_setting('sko.extended_cards142',true)='on',false)
 or coalesce((nullif(current_setting('request.headers',true),'')::jsonb)->>'x-sko-card-contract'='142',false)
$$;
create or replace function private.supported_member_card_keys() returns text[] language sql stable set search_path='' as $$
 select coalesce(array_agg(card order by position),'{}'::text[]) from private.member_card_capabilities
 where enabled and (card<>'shift_schedule' or private.extended_cards142())
$$;
create function private.project_cards142(p_cards jsonb) returns jsonb language sql stable set search_path='' as $$
 select case when p_cards is null then null else
 (select jsonb_object_agg(k,coalesce(p_cards->k,'"none"'::jsonb)) from unnest(private.supported_member_card_keys()) k) end
$$;
revoke all on function private.extended_cards142(),private.project_cards142(jsonb) from public,anon;
grant execute on function private.extended_cards142(),private.project_cards142(jsonb) to authenticated;
CREATE OR REPLACE FUNCTION private.my_member_card_access(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;extras jsonb;
begin
 result:=private.my_member_card_access_before_registry60(p_company_id);
 if result->>'role'='employee' then result:=jsonb_set(result,'{role}','"worker"'::jsonb);end if;
 select coalesce(jsonb_object_agg(k.card,case when k.card='company_common_allowances' then common_scoped61_private.effective(p_company_id,auth.uid()) when k.card='payroll_review' then payroll_review_scoped61_private.effective(p_company_id,auth.uid()) else private.delegated_member_card_access(p_company_id,k.card) end),'{}'::jsonb)
 into extras from private.member_card_capabilities k
 where k.enabled and k.card=any(private.supported_member_card_keys()) and not ((result->'cards') ? k.card);
 return jsonb_set(result,'{cards}',(result->'cards')||extras);
end$function$
;
CREATE OR REPLACE FUNCTION private.read_member_card_grants(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb; extras jsonb;cid uuid;
begin
 result:=private.read_member_card_grants_before_registry60(p_user_id);
 if result->>'role'='employee' then result:=jsonb_set(result,'{role}','"worker"'::jsonb);end if;
 cid:=(result->>'company_id')::uuid;
 select coalesce(jsonb_object_agg(k.card,
  case when result->>'role' in('manager','viewer') then case when k.card='company_common_allowances' then common_scoped61_private.effective(cid,p_user_id) when k.card='payroll_review' then payroll_review_scoped61_private.effective(cid,p_user_id) else coalesce(c.access,'none') end else 'none' end),'{}'::jsonb)
 into extras from private.member_card_capabilities k
 left join private.member_card_access c on c.company_id=cid and c.user_id=p_user_id and c.card=k.card
 where k.enabled and k.card=any(private.supported_member_card_keys()) and not ((result->'cards') ? k.card);
 return jsonb_set(result,'{cards}',(result->'cards')||extras);
end$function$
;
CREATE OR REPLACE FUNCTION member_invite64_private.validate_cards(p_cards jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare keys text[]:=private.supported_member_card_keys();
begin
 if p_cards is null or jsonb_typeof(p_cards)<>'object' then raise sqlstate '22023' using message='Invalid cards';end if;
 if (select count(*) from jsonb_each(p_cards))<>cardinality(keys)
 or exists(select 1 from jsonb_each(p_cards) e where not(e.key=any(keys))
 or e.value not in('"none"'::jsonb,'"read"'::jsonb,'"edit"'::jsonb))
 or p_cards->>'attendance_list'='edit' or p_cards->>'shift_schedule'='edit'
 or exists(select 1 from unnest(keys) k where not exists(
 select 1 from private.member_card_capabilities c where c.card=k and c.enabled))
 then raise sqlstate '22023' using message='Invalid or unavailable cards';end if;
end $function$
;
CREATE OR REPLACE FUNCTION private.save_member_card_grants(p_company_id uuid, p_user_id uuid, p_role text, p_expected_role text, p_expected_revision bigint, p_expected_cards jsonb, p_cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ declare cid uuid; prior jsonb; next_value jsonb; legacy_features jsonb; key text; next_revision bigint; begin
 perform private.lock_member_card_grants(p_user_id);
 perform 1 from public.company_members m where m.user_id=auth.uid() and m.company_id=p_company_id and m.role::text in ('owner','admin') and m.employment_ended_at is null for share;
 cid:=private.card_access_admin_company(p_user_id);
 if cid is distinct from p_company_id then raise exception 'Company mismatch' using errcode='42501'; end if;
 if p_cards is null or jsonb_typeof(p_cards)<>'object' or p_expected_cards is null or jsonb_typeof(p_expected_cards)<>'object'
 or p_role is null or p_role not in ('worker','manager','viewer') or p_expected_role is null or p_expected_revision is null or p_expected_revision<0 or p_expected_revision>9007199254740990 then raise exception 'Invalid card permissions' using errcode='22023'; end if;
 if (select count(*) from jsonb_each(p_cards))<>cardinality(private.supported_member_card_keys()) or exists(select 1 from jsonb_each(p_cards) e where not (e.key=any(private.supported_member_card_keys())) or e.value not in ('"none"'::jsonb,'"read"'::jsonb,'"edit"'::jsonb)) then raise exception 'Invalid card permissions' using errcode='22023'; end if;
 if p_cards->>'shift_schedule'='edit' then raise sqlstate '22023' using message='Shift is read only';end if;
 if p_role='worker' and exists(select 1 from jsonb_each_text(p_cards) e where e.value<>'none') then raise exception 'General users cannot receive management cards' using errcode='42501'; end if;
 perform 1 from public.company_members m where m.company_id=cid and m.user_id=p_user_id and m.employment_ended_at is null for update;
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
   if (select count(*)from public.company_members where user_id=auth.uid())<>1 then raise sqlstate '42501'using message='Select a single company before editing';end if;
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
 if p_role='worker' then update private.member_card_access set access='none' where company_id=cid and user_id=p_user_id and card='shift_schedule';end if;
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
CREATE OR REPLACE FUNCTION viewer_registration71_private.viewer_registration_workspace71(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid:=member_invite64_private.admin_company();progress jsonb;result jsonb;
begin
 if cid is distinct from p_company_id then raise sqlstate '42501' using message='Company context changed';end if;
 progress:=public.employee_registration_progress76(cid);
 with entries as (
  select w.id,w.user_id,w.name,w.phone,m.role::text as member_role,i.id as invitation_id,
   i.status,i.requested_role,i.expires_at,pc.cards as pending_cards,
   (select x from jsonb_array_elements(progress->'employees') x where x->>'id'=w.id::text) as registration
  from public.workers w
  left join public.company_members m on m.company_id=cid and m.user_id=w.user_id and m.employment_ended_at is null
  left join lateral(select r.* from public.employee_registration_invites r where r.company_id=cid and r.worker_id=w.id
    and r.employment_ended_at is null and r.status<>'cancelled' order by r.created_at desc,r.id desc limit 1)i on true
  left join member_invite64_private.pending_cards pc on pc.invitation_id=i.id and pc.company_id=cid and pc.requested_role='reader'
  where w.company_id=cid and w.status='active'
   and (m.role::text='viewer' or (i.requested_role='reader' and i.status<>'approved'))
 ) select coalesce(jsonb_agg(jsonb_build_object(
   'worker_id',e.id,'user_id',e.user_id,'name',e.name,'phone',e.phone,
   'registered',coalesce(e.member_role='viewer',false),'invitation_id',e.invitation_id,'invitation_status',e.status,
   'expires_at',e.expires_at,'registration',e.registration,
   'pending_cards',case when e.status<>'approved' then private.project_cards142(e.pending_cards) else null end
 ) order by e.name,e.id),'[]'::jsonb) into result from entries e;
 if member_invite64_private.admin_company() is distinct from cid then raise sqlstate '42501';end if;
 return jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',auth.uid(),'viewers',result);
end $function$
;
CREATE OR REPLACE FUNCTION viewer_registration71_private.update_pending_viewer_cards71(p_company_id uuid, p_invitation_id uuid, p_expected_cards jsonb, p_cards jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare cid uuid:=member_invite64_private.admin_company(); i public.employee_registration_invites%rowtype;
 old_cards jsonb;
begin
 if cid is distinct from p_company_id then raise sqlstate '42501' using message='Company context changed';end if;
 perform member_invite64_private.validate_cards(p_cards);
 select * into i from public.employee_registration_invites where id=p_invitation_id and company_id=cid for update;
 if not found or i.requested_role<>'reader' or i.employment_ended_at is not null
  or i.status not in('invited','password_changed','profile_pending','approval_pending') then
  raise sqlstate 'PT409' using message='Invitation state changed';end if;
 if (select count(*) from public.employee_registration_invites r where r.company_id=cid and r.worker_id=i.worker_id
   and r.employment_ended_at is null and r.status<>'cancelled')<>1 then
  raise sqlstate 'PT409' using message='Multiple active invitations';end if;
 select cards into old_cards from member_invite64_private.pending_cards
 where invitation_id=i.id and company_id=cid and requested_role='reader' and applied_at is null for update;
 if not found or private.project_cards142(old_cards) is distinct from p_expected_cards then
  raise sqlstate 'PT409' using message='Invitation cards changed; reload';end if;
 if member_invite64_private.admin_company() is distinct from cid then raise sqlstate '42501';end if;
 if old_cards is distinct from p_cards then
  update member_invite64_private.pending_cards set cards=case when private.extended_cards142() then p_cards else p_cards||case when old_cards ? 'shift_schedule' then jsonb_build_object('shift_schedule',old_cards->'shift_schedule') else '{}'::jsonb end end where invitation_id=i.id;
  insert into viewer_registration71_private.card_events(company_id,invitation_id,actor_id,before_cards,after_cards)
  values(cid,i.id,auth.uid(),old_cards,p_cards);
 end if;
 return jsonb_build_object('contract_version',1,'company_id',cid,'invitation_id',i.id,'cards',p_cards);
end $function$
;
CREATE OR REPLACE FUNCTION member_invite64_private.apply_approved_cards()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p member_invite64_private.pending_cards%rowtype; snapshot jsonb; saved jsonb; prior_contract text;
begin
 if new.status<>'approved' or old.status='approved' then return new;end if;
 select * into p from member_invite64_private.pending_cards where invitation_id=new.id for update;
 if not found then return new;end if; -- Existing invitations are unchanged.
 if p.applied_at is not null or new.company_id<>p.company_id or new.requested_role<>p.requested_role
 or new.approved_by is distinct from auth.uid() or member_invite64_private.admin_company() is distinct from p.company_id
 then raise sqlstate '42501' using message='Administrator approval required for selected cards';end if;
 prior_contract:=current_setting('sko.extended_cards142',true);
 perform set_config('sko.extended_cards142','on',true);
 p.cards:=private.project_cards142(p.cards);
 perform member_invite64_private.validate_cards(p.cards);
 snapshot:=public.read_member_card_grants(new.auth_user_id);
 saved:=public.save_member_card_grants(p.company_id,new.auth_user_id,
 case p.requested_role when 'reader' then 'viewer' else 'manager' end,
 snapshot->>'role',(snapshot->>'revision')::bigint,snapshot->'cards',p.cards);
 if saved->'cards' is distinct from p.cards then raise sqlstate '40001' using message='Invitation card application mismatch';end if;
 if member_invite64_private.admin_company() is distinct from p.company_id then raise sqlstate '42501';end if;
 update member_invite64_private.pending_cards set applied_at=now(),applied_by=auth.uid() where invitation_id=new.id;
 perform set_config('sko.extended_cards142',coalesce(prior_contract,''),true);
 return new;
end $function$
;
CREATE OR REPLACE FUNCTION shift_plan133_private.endpoint(p_action text, p_company uuid, p_month date, p_data jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid; cid uuid; manager boolean; month_start date; r shift_plan133_private.plans%rowtype;
 old_row jsonb; target uuid; wid uuid; sid uuid; day date; start_m integer; end_m integer; expected integer; memo_value text; title_value text;
begin
 actor:=checkout_report_registration_private.current_actor();
 if actor is null or private.account_access_allowed() is distinct from true then raise sqlstate '42501' using message='shift_actor_required';end if;
 if p_action not in ('month','target','save','delete') or p_action is null or jsonb_typeof(p_data) is distinct from 'object' then raise sqlstate '22023' using message='invalid_shift_request';end if;
 cid:=p_company;
 if cid is null then
  select cm.company_id into cid from public.company_members cm where cm.user_id=actor and cm.employment_ended_at is null
   and ((cm.role::text in ('owner','admin','manager') and private.has_company_feature(cm.company_id,'can_manage_attendance') is true) or exists(select 1 from public.workers w where w.company_id=cm.company_id and w.user_id=actor and w.status='active'));
  if (select count(*) from public.company_members cm where cm.user_id=actor and cm.employment_ended_at is null
   and ((cm.role::text in ('owner','admin','manager') and private.has_company_feature(cm.company_id,'can_manage_attendance') is true) or exists(select 1 from public.workers w where w.company_id=cm.company_id and w.user_id=actor and w.status='active')))<>1 then raise sqlstate '42501' using message='shift_company_required';end if;
 end if;
 perform 1 from public.company_members cm where cm.user_id=actor and cm.company_id=cid and cm.employment_ended_at is null for share;
 if not found or private.own_company_membership_ended(cid) then raise sqlstate '42501' using message='shift_membership_required';end if;
 if exists(select 1 from public.company_members cm where cm.company_id=cid and cm.user_id=actor and cm.role::text='viewer' and cm.employment_ended_at is null) and private.delegated_member_card_access(cid,'shift_schedule') is distinct from 'read' then raise sqlstate '42501' using message='shift_viewer_permission_required';end if;
 manager:=private.has_company_feature(cid,'can_manage_attendance') is true and exists(select 1 from public.company_members cm where cm.company_id=cid and cm.user_id=actor and cm.employment_ended_at is null and cm.role::text in ('owner','admin','manager'));
 if not manager and not exists(select 1 from public.workers where company_id=cid and user_id=actor and status='active') and not exists(select 1 from public.company_members cm where cm.company_id=cid and cm.user_id=actor and cm.role::text='viewer' and cm.employment_ended_at is null and private.delegated_member_card_access(cid,'shift_schedule')='read') then raise sqlstate '42501' using message='shift_employee_required';end if;
 if private.feature_enabled133(cid,'shift_schedule') is distinct from true then raise sqlstate '42501' using message='shift_disabled';end if;
 month_start:=date_trunc('month',coalesce(p_month,(now() at time zone 'Asia/Tokyo')::date))::date;
 if p_action='target' then
  select * into r from shift_plan133_private.plans where id=(p_data->>'id')::uuid and company_id=cid;
  if not found then raise sqlstate '42501' using message='shift_target_unavailable';end if;
  month_start:=date_trunc('month',r.work_date)::date;
 end if;
 if p_action in ('save','delete') then
  if not manager then raise sqlstate '42501' using message='shift_manager_required';end if;
  expected:=(p_data->>'revision')::integer;
  if expected is null or expected<0 then raise sqlstate '22023' using message='shift_revision_required';end if;
  target:=nullif(p_data->>'id','')::uuid;
  if target is not null then
   select * into r from shift_plan133_private.plans where id=target and company_id=cid for update;
   if not found or r.deleted or r.revision<>expected then raise sqlstate '40001' using message='shift_changed_reload';end if;
   old_row:=to_jsonb(r);
  elsif expected<>0 or p_action='delete' then raise sqlstate '22023' using message='shift_revision_required';end if;
  if p_action='delete' then
   update shift_plan133_private.plans set deleted=true,revision=revision+1,updated_by=actor,updated_at=now() where id=r.id returning * into r;
   title_value:='シフトが取り消されました';
  else
   wid:=(p_data->>'worker_id')::uuid;sid:=(p_data->>'site_id')::uuid;day:=(p_data->>'work_date')::date;
   start_m:=(p_data->>'start_minute')::integer;end_m:=(p_data->>'end_minute')::integer;memo_value:=coalesce(p_data->>'memo','');
   if wid is null or sid is null or day is null or start_m is null or end_m is null or start_m not between 0 and 1439 or end_m not between 0 and 1439 or start_m=end_m or char_length(memo_value)>2000
    or (target is not null and day<>r.work_date) then raise sqlstate '22023' using message='invalid_shift_values';end if;
   if day<month_start or day>=(month_start+interval '1 month')::date then raise sqlstate '22023' using message='shift_month_changed';end if;
   perform 1 from public.workers where id=wid and company_id=cid and status='active' for share;
   if not found then raise sqlstate '42501' using message='shift_worker_unavailable';end if;
   perform 1 from public.sites where id=sid and company_id=cid for share;
   if not found then raise sqlstate '42501' using message='shift_site_unavailable';end if;
   if target is null then
    insert into shift_plan133_private.plans(company_id,worker_id,site_id,work_date,start_minute,end_minute,memo,created_by,updated_by)
     values(cid,wid,sid,day,start_m,end_m,memo_value,actor,actor) returning * into r;
    title_value:='シフトが作成されました';
   else
    if (r.worker_id,r.site_id,r.start_minute,r.end_minute,r.memo) is not distinct from (wid,sid,start_m,end_m,memo_value) then p_action:='month';
    else
     update shift_plan133_private.plans set worker_id=wid,site_id=sid,start_minute=start_m,end_minute=end_m,memo=memo_value,revision=revision+1,updated_by=actor,updated_at=now() where id=target returning * into r;
     title_value:='シフトが変更されました';
    end if;
   end if;
  end if;
  if p_action<>'month' then
   insert into shift_plan133_private.history(plan_id,actor_id,operation,before_row,after_row) values(r.id,actor,p_action,old_row,to_jsonb(r));
   perform shift_plan133_private.notify(r.id,r.worker_id,cid,title_value,to_char(r.work_date,'YYYY/MM/DD'));
   if old_row is not null and (old_row->>'worker_id')::uuid<>r.worker_id then
    perform shift_plan133_private.notify(r.id,(old_row->>'worker_id')::uuid,cid,'シフトが変更されました',to_char(r.work_date,'YYYY/MM/DD'));
   end if;
  end if;
 end if;
 return jsonb_build_object('version',133,'actor_id',actor,'company_id',cid,'month',month_start,'can_edit',manager,
  'target_date',case when p_action='target' then r.work_date else null end,
  'own_worker_ids',coalesce((select jsonb_agg(id) from public.workers where company_id=cid and user_id=actor and status='active'),'[]'::jsonb),
  'workers',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'active',status='active') order by name,id) from public.workers where company_id=cid),'[]'::jsonb),
  'sites',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name) order by name,id) from public.sites where company_id=cid),'[]'::jsonb),
  'plans',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'worker_id',p.worker_id,'site_id',p.site_id,'work_date',p.work_date,'start_minute',p.start_minute,'end_minute',p.end_minute,'memo',p.memo,'revision',p.revision) order by p.work_date,p.worker_id) from shift_plan133_private.plans p where p.company_id=cid and not p.deleted and p.work_date>=month_start and p.work_date<(month_start+interval '1 month')::date),'[]'::jsonb),
  'actual_days',coalesce((select jsonb_agg(x) from (select distinct worker_id,work_date from public.attendance_entries where company_id=cid and (base_man_days>0 or regular_hours>0 or overtime_hours>0 or early_hours>0 or night_hours>0) and work_date>=month_start and work_date<(month_start+interval '1 month')::date
   union select distinct worker_id,work_date from public.attendance_verifications where company_id=cid and event_type='clock_in' and work_date>=month_start and work_date<(month_start+interval '1 month')::date)x),'[]'::jsonb));
end $function$
;
