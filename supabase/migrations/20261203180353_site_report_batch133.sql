-- Purpose-specific batch authority. Ordinary report/RLS permissions are unchanged.
-- Fresh replay installs this migration before the complete feature-control
-- migration. Keep the feature closed until that later migration is applied.
-- An already deployed feature gate must never be replaced by the placeholder.
do $feature_gate$
begin
 if to_regprocedure('private.feature_enabled133(uuid,text)') is null then
  execute $create_gate$create function private.feature_enabled133(uuid,text) returns boolean language sql stable security invoker set search_path='' as 'select false'$create_gate$;
  execute 'revoke all on function private.feature_enabled133(uuid,text) from public,anon,authenticated';
 end if;
end $feature_gate$;

create schema if not exists site_report_batch133_private;
revoke all on schema site_report_batch133_private from public,anon;
grant usage on schema site_report_batch133_private to authenticated;

-- A permit is private, bound to the current transaction/session and exact old
-- row and new supervisor signature. It never grants an ordinary edit/finalize.
create table if not exists site_report_batch133_private.signature_permits (
 transaction_id bigint not null, actor_id uuid not null, session_id uuid not null,
 report_id uuid not null, before_row jsonb not null, signer_name text not null,
 signature jsonb not null, primary key(transaction_id,actor_id,report_id)
);
alter table site_report_batch133_private.signature_permits enable row level security;
revoke all on table site_report_batch133_private.signature_permits from public,anon,authenticated;

create or replace function site_report_batch133_private.drawable_ink(value jsonb)
returns boolean language plpgsql immutable set search_path='' as $$
declare stroke jsonb;point jsonb;px numeric;py numeric;x numeric;y numeric;has_line boolean:=false;n integer:=0;
begin
 if jsonb_typeof(value->'strokes') is distinct from 'array' or octet_length(value::text)>262144 then return false;end if;
 for stroke in select v from jsonb_array_elements(value->'strokes')v loop
  if jsonb_typeof(stroke) is distinct from 'array' then return false;end if;
  px:=null;py:=null;
  for point in select v from jsonb_array_elements(stroke)v loop
   n:=n+1;if n>20000 or jsonb_typeof(point->'x') is distinct from 'number' or jsonb_typeof(point->'y') is distinct from 'number' then return false;end if;
   x:=(point->>'x')::numeric;y:=(point->>'y')::numeric;
   if x<0 or x>1 or y<0 or y>1 then return false;end if;
   if px is not null and abs(x-px)+abs(y-py)>0.001 then has_line:=true;end if;
   px:=x;py:=y;
  end loop;
 end loop;
 return has_line;
end $$;
revoke all on function site_report_batch133_private.drawable_ink(jsonb) from public,anon,authenticated;

create or replace function site_report_batch133_private.permit_supervisor(old_row jsonb,new_row jsonb)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from site_report_batch133_private.signature_permits p
 where p.transaction_id=txid_current() and p.actor_id=auth.uid()
  and p.session_id=(auth.jwt()->>'session_id')::uuid and p.report_id=(old_row->>'id')::uuid
  and exists(select 1 from auth.sessions s where s.id=p.session_id and s.user_id=p.actor_id)
  and p.before_row=old_row and old_row->>'status'='draft' and new_row->>'status'='draft'
  and new_row->>'supervisor_signer_name'=p.signer_name and new_row->'supervisor_signature_json'=p.signature
  and new_row->>'updated_by'=p.actor_id::text and new_row->>'updated_at' is not null
  and (new_row-array['supervisor_signer_name','supervisor_signature_json','updated_by','updated_at'])
    =(old_row-array['supervisor_signer_name','supervisor_signature_json','updated_by','updated_at'])
  and private.account_access_allowed() is true
  and private.feature_enabled133((old_row->>'company_id')::uuid,'daily_report_batch_signing') is true
  and public.attendance_admin_report_visible(p.report_id,(old_row->>'company_id')::uuid) is true
  and exists(select 1 from public.company_members m where m.company_id=(old_row->>'company_id')::uuid and m.user_id=auth.uid() and m.employment_ended_at is null))
$$;
revoke all on function site_report_batch133_private.permit_supervisor(jsonb,jsonb) from public,anon,authenticated;

-- Preserve the original guard body, adding only the exact, one-statement batch
-- permit. All normal report edits keep their existing authority checks.
do $migration$
declare definition text;needle text:=E'\nbegin\n';
begin
 definition:=pg_get_functiondef('shared_daily_report_private.guard_report()'::regprocedure);
 if position('site_report_batch133_private.permit_supervisor' in definition)=0 then
  if position(needle in definition)=0 then raise exception 'batch_guard_prerequisite_changed';end if;
  definition:=replace(definition,needle,needle||E' if tg_op=''UPDATE'' and site_report_batch133_private.permit_supervisor(to_jsonb(old),to_jsonb(new)) then return new;end if;\n');
  execute definition;
 end if;
end $migration$;

create or replace function site_report_batch133_private.context(rid uuid)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare actor uuid; r public.daily_reports%rowtype; i public.attendance_verifications%rowtype; manager boolean;
begin
 actor:=checkout_report_registration_private.current_actor();
 select * into strict r from public.daily_reports where id=rid;
 manager:=private.has_company_feature(r.company_id,'can_manage_attendance') is true;
 select a.* into i from public.attendance_verifications a join public.workers w
  on w.id=a.worker_id and w.company_id=r.company_id and w.user_id=actor
  join public.daily_report_workers rw on rw.report_id=r.id and rw.worker_id=w.id
  where a.company_id=r.company_id and a.work_date=r.report_date and a.work_category=r.work_category and a.event_type='clock_in'
   and a.site_id is not distinct from r.site_id and a.route_assignment_id is not distinct from r.route_assignment_id
   and (a.daily_report_id is null or a.daily_report_id=r.id) order by a.confirmed_at,a.id limit 1;
 return jsonb_build_object('schema',1,'actor_id',actor,'enabled',shared_daily_report_private.report_enabled(r.id),
  'company_id',r.company_id,'report_id',r.id,'worker_id',i.worker_id,'source_clock_in_id',i.id,'work_date',r.report_date,
  'report_updated_at',r.updated_at,'report_status',r.status,'reporter_name',r.representative_signer_name,
  'reporter_saved',checkout_report_registration_private.has_signature(r.representative_signer_name,r.representative_signature_json),
  'supervisor_saved',checkout_report_registration_private.has_signature(r.supervisor_signer_name,r.supervisor_signature_json),
  'can_manage_attendance',manager,'first_reporter_covers_work_only',shared_daily_report_private.work_only_available(r.id),
  'can_collect_supervisor',shared_daily_report_private.report_enabled(r.id),'batch_authorized133',true,
  'source_attached',coalesce(i.daily_report_id=r.id and exists(select 1 from public.attendance_verifications o where o.source_clock_in_id=i.id and o.event_type='clock_out' and o.daily_report_id=r.id),false),
  'state',case when not shared_daily_report_private.report_enabled(r.id) then 'disabled'
    when checkout_report_registration_private.has_signature(r.supervisor_signer_name,r.supervisor_signature_json) then 'supervisor_saved'
    when checkout_report_registration_private.has_signature(r.representative_signer_name,r.representative_signature_json) then 'reporter_saved_waiting_supervisor' else 'reporter_required' end)
 ||shared_daily_report_private.safe_signature_scope(r.id)||explicit_report_finalization_private.context_metadata(r.id);
end $$;
revoke all on function site_report_batch133_private.context(uuid) from public,anon,authenticated;

create or replace function site_report_batch133_private.endpoint(p_action text,p_data jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid; ids uuid[]; rid uuid; r public.daily_reports%rowtype; n integer; manager boolean;
 bound_company uuid;bound_site uuid;bound_route uuid;
 before_scope jsonb; sig_scope jsonb; ctx jsonb; photo_signature jsonb; signer text; workers_json jsonb;
begin
 actor:=checkout_report_registration_private.current_actor();
 if actor is null or private.account_access_allowed() is distinct from true then raise sqlstate '42501' using message='batch_actor_required';end if;
 if p_action not in ('review','sign') or p_action is null or jsonb_typeof(p_data) is distinct from 'object'
  or p_data->>'version' is distinct from '133' or jsonb_typeof(p_data->'report_ids') is distinct from 'array'
  or jsonb_array_length(p_data->'report_ids') not between 1 and 100 then
  raise sqlstate '22023' using message='invalid_batch';end if;
 select array_agg(value::uuid order by value::uuid) into ids from jsonb_array_elements_text(p_data->'report_ids');
 rid:=(p_data->>'report_id')::uuid;
 if rid is null or not rid=any(ids) or cardinality(ids)<>(select count(distinct x) from unnest(ids)x) then raise sqlstate '22023' using message='invalid_batch_target';end if;
 select * into r from public.daily_reports where id=rid;
 if not found or (r.site_id is null and r.route_assignment_id is null) or public.attendance_admin_report_visible(r.id,r.company_id) is distinct from true then raise sqlstate '42501' using message='batch_unavailable';end if;
 if not exists(select 1 from public.company_members cm where cm.company_id=r.company_id and cm.user_id=actor and cm.employment_ended_at is null)
  or private.own_company_membership_ended(r.company_id) then raise sqlstate '42501' using message='batch_membership_required';end if;
 select count(*) into n from public.daily_reports d where d.id=any(ids) and d.company_id=r.company_id
  and d.site_id is not distinct from r.site_id and d.route_assignment_id is not distinct from r.route_assignment_id
  and public.attendance_admin_report_visible(d.id,d.company_id) is true;
 if n<>cardinality(ids) then raise sqlstate '42501' using message='batch_same_site_required';end if;
 if private.feature_enabled133(r.company_id,'daily_report_batch_signing') is distinct from true then raise sqlstate '42501' using message='batch_feature_disabled';end if;
 bound_company:=r.company_id;bound_site:=r.site_id;bound_route:=r.route_assignment_id;
 manager:=private.has_company_feature(r.company_id,'can_manage_attendance') is true;
 if not manager and not exists(
  select 1 from public.daily_reports d join public.daily_report_workers rw on rw.report_id=d.id
  join public.workers w on w.id=rw.worker_id and w.company_id=d.company_id and w.user_id=actor and w.status='active'
  join public.attendance_verifications a on a.worker_id=w.id and a.company_id=d.company_id and a.event_type='clock_in'
   and a.work_date=d.report_date and a.work_category=d.work_category and a.site_id is not distinct from d.site_id
   and a.route_assignment_id is not distinct from d.route_assignment_id and (a.daily_report_id is null or a.daily_report_id=d.id)
  where d.id=any(ids) and d.company_id=r.company_id
 ) then raise sqlstate '42501' using message='batch_attendance_member_required';end if;
 if p_action='review' then
  select * into r from public.daily_reports where id=rid for share;
  perform 1 from public.daily_report_workers where report_id=r.id order by worker_id for share;
  if r.company_id is distinct from bound_company or r.site_id is distinct from bound_site or r.route_assignment_id is distinct from bound_route then raise sqlstate '40001' using message='batch_scope_changed';end if;
 end if;
 if p_action='sign' then
  perform 1 from auth.users where id=actor for share;
  if not found then raise sqlstate '42501' using message='batch_actor_required';end if;
  perform 1 from auth.sessions where id=(auth.jwt()->>'session_id')::uuid and user_id=actor for share;
  if not found then raise sqlstate '42501' using message='batch_actor_required';end if;
  perform checkout_report_registration_private.current_actor();
  lock table public.member_feature_permissions in share mode;
  perform 1 from public.company_members where company_id=r.company_id and user_id=actor and employment_ended_at is null for share;
  if not found or private.account_access_allowed() is distinct from true then raise sqlstate '42501' using message='batch_membership_required';end if;
  perform 1 from public.workers where company_id=r.company_id and user_id=actor order by id for share;
  manager:=private.has_company_feature(r.company_id,'can_manage_attendance') is true;
  if private.feature_enabled133(r.company_id,'daily_report_batch_signing') is distinct from true then raise sqlstate '42501' using message='batch_feature_disabled';end if;
  if not shared_daily_report_private.report_enabled(r.id) then raise sqlstate '42501' using message='shared_report_unavailable';end if;
  before_scope:=payroll_scope_private.report_sources(r.id);
  perform payroll_scope_private.lock_scopes(before_scope->'scopes');
  perform pg_advisory_xact_lock(hashtextextended(jsonb_build_array(r.company_id,r.report_date,r.site_id,r.route_assignment_id)::text,0));
  select * into r from public.daily_reports where id=rid for update;
  if r.company_id is distinct from bound_company or r.site_id is distinct from bound_site or r.route_assignment_id is distinct from bound_route then raise sqlstate '40001' using message='batch_scope_changed';end if;
  perform 1 from public.daily_report_workers where report_id=r.id order by worker_id for share;
  if payroll_scope_private.report_sources(r.id) is distinct from before_scope then raise sqlstate '40001' using message='shared_report_scope_changed';end if;
  -- Lock and revalidate the real attendance proof; never substitute another
  -- member's identity or fabricate a clock-in for a day the requester missed.
  if not manager then
   perform a.id from public.daily_reports d join public.daily_report_workers rw on rw.report_id=d.id
    join public.workers w on w.id=rw.worker_id and w.company_id=d.company_id and w.user_id=actor and w.status='active'
    join public.attendance_verifications a on a.worker_id=w.id and a.company_id=d.company_id and a.event_type='clock_in'
     and a.work_date=d.report_date and a.work_category=d.work_category and a.site_id is not distinct from d.site_id
     and a.route_assignment_id is not distinct from d.route_assignment_id and (a.daily_report_id is null or a.daily_report_id=d.id)
    where d.id=any(ids) and d.company_id=r.company_id and d.site_id is not distinct from r.site_id
     and d.route_assignment_id is not distinct from r.route_assignment_id order by a.id for share of d,rw,w,a;
   if not found then raise sqlstate '42501' using message='batch_attendance_changed';end if;
  end if;
  signer:=btrim(p_data->>'signer_name');photo_signature:=p_data->'signature';
  if signer is null or signer='' or not checkout_report_registration_private.has_signature(signer,photo_signature) or not site_report_batch133_private.drawable_ink(photo_signature) then raise sqlstate '22023' using message='signature_required';end if;
  if checkout_report_registration_private.has_signature(r.supervisor_signer_name,r.supervisor_signature_json) then
   raise sqlstate '55000' using message='shared_report_supervisor_signature_already_saved';end if;
  if not checkout_report_registration_private.has_signature(r.representative_signer_name,r.representative_signature_json) then
   raise sqlstate '55000' using message='shared_report_reporter_signature_required';end if;
  sig_scope:=shared_daily_report_private.signature_scope(r.id);
  if r.updated_at is distinct from (p_data->>'expected_updated_at')::timestamptz
   or sig_scope->>'signature_scope_fingerprint' is distinct from p_data->>'expected_signature_scope' then
   raise sqlstate '40001' using message='shared_report_signature_scope_changed';end if;
  if (sig_scope->>'supervisor_ready')::boolean is distinct from true then raise sqlstate '55000' using message='shared_report_supervisor_not_ready';end if;
  if not shared_daily_report_private.document_mode(r.id) and (sig_scope#>>'{hours_annex,enabled}')::boolean is true then
   if (sig_scope#>>'{hours_annex,required}')::boolean is true and (sig_scope#>>'{hours_annex,ready}')::boolean is distinct from true then
    raise sqlstate '55000' using message='shared_report_hours_annex_not_ready';end if;
   if not explicit_report_finalization_private.required(r.id) then execute 'select checkout_shared_hours_private.prepare_supervisor($1,$2)' using r.id,sig_scope#>>'{hours_annex,fingerprint}';end if;
  end if;
  if not shared_daily_report_private.document_mode(r.id) and not checkout_report_registration_private.inputs_complete(r.id) then raise sqlstate '55000' using message='shared_report_required_input_incomplete';end if;
  if r.status is distinct from 'draft' then raise sqlstate '55000' using message='batch_draft_required';end if;
  if shared_daily_report_private.approved_session_open(r.id) and not shared_daily_report_private.approved_editor(r.id) then raise sqlstate '42501' using message='approved_edit_exact_actor_session_required';end if;
  perform explicit_report_finalization_private.enroll(r.id);
  if explicit_report_finalization_private.required(r.id) then
   if shared_daily_report_private.document_mode(r.id) then raise sqlstate '55000' using message='explicit_report_actual_revision_required';end if;
   perform explicit_report_finalization_private.assert_supervisor(r.id);
  end if;
  insert into site_report_batch133_private.signature_permits(transaction_id,actor_id,session_id,report_id,before_row,signer_name,signature)
   values(txid_current(),actor,(auth.jwt()->>'session_id')::uuid,r.id,to_jsonb(r),signer,photo_signature);
  update public.daily_reports set supervisor_signer_name=signer,supervisor_signature_json=photo_signature,
   updated_by=actor,updated_at=clock_timestamp() where id=r.id;
  delete from site_report_batch133_private.signature_permits where transaction_id=txid_current() and actor_id=actor and report_id=r.id;
  -- All normal signature audit/explicit receipts triggers run. This endpoint
  -- does not grant or perform financial finalization on a missed attendance day.
  if not shared_daily_report_private.document_mode(r.id) and to_regprocedure('checkout_shared_managed_private.assert_managed_adoption_unchanged(uuid)') is not null then
   execute 'select checkout_shared_managed_private.assert_managed_adoption_unchanged($1)' using r.id;end if;
  select * into r from public.daily_reports where id=rid;
 end if;
 ctx:=site_report_batch133_private.context(r.id);
 select coalesce(jsonb_agg(jsonb_build_object('worker_id',rw.worker_id,'worker_name',w.name,
  'overtime_hours',rw.overtime_hours,'early_hours',rw.early_hours,'night_hours',rw.night_hours,
  'work_category',rw.work_category,'allowance_amount',rw.allowance_amount,'allowance_label',rw.allowance_label,
  'company_allowance_selections',rw.company_allowance_selections) order by w.name,rw.worker_id),'[]'::jsonb)
  into workers_json from public.daily_report_workers rw join public.workers w on w.id=rw.worker_id and w.company_id=r.company_id where rw.report_id=r.id;
 if jsonb_array_length(workers_json)<>(select count(*) from public.daily_report_workers where report_id=r.id) then raise sqlstate '42501' using message='batch_worker_company_mismatch';end if;
 return jsonb_build_object('version',133,'actor_id',actor,'context',ctx,'report',jsonb_build_object(
  'id',r.id,'company_id',r.company_id,'site_id',r.site_id,'route_id',r.route_assignment_id,'date',r.report_date,
  'work_description',r.work_description,'status',r.status,'workers',workers_json));
end $$;
revoke all on function site_report_batch133_private.endpoint(text,jsonb) from public,anon;
grant execute on function site_report_batch133_private.endpoint(text,jsonb) to authenticated;

create or replace function public.site_daily_report_batch133(p_action text,p_data jsonb)
returns jsonb language sql security invoker set search_path='' as $$
 select site_report_batch133_private.endpoint(p_action,p_data)
$$;
revoke all on function public.site_daily_report_batch133(text,jsonb) from public,anon;
grant execute on function public.site_daily_report_batch133(text,jsonb) to authenticated;
