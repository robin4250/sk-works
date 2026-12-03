-- Optional insert-only contract for the simple UI. Existing detailed operations
-- keep their exact writer, permissions, audits and financial-scope locks.
do $migration$
declare definition text; needle text := '  perform shared_daily_report_private.lock_management_batch(v_company_id,p_action,p_items);'; guard text := $guard$
  -- simple_attendance_expected_absent134: inspect only after the existing
  -- canonical payroll/group locks, before any override or destructive action.
  if exists(select 1 from jsonb_array_elements(p_items) i where i->'expected_absent'='true'::jsonb) then
    if p_action<>'upsert' or exists(select 1 from jsonb_array_elements(p_items) i where i->'expected_absent' is distinct from 'true'::jsonb) then raise sqlstate '22023' using message='attendance_simple_insert_only';end if;
    if exists(select 1 from jsonb_array_elements(p_items) i group by i->>'worker_id',i->>'date' having count(*)>1) then raise sqlstate '22023' using message='attendance_simple_duplicate';end if;
    for v_item in select value from jsonb_array_elements(p_items) where value->'expected_absent'='true'::jsonb loop
      v_worker_id:=(v_item->>'worker_id')::uuid;v_date:=(v_item->>'date')::date;v_site_id:=(v_item->>'site_id')::uuid;
      if v_item->>'mode' is distinct from 'work' or v_worker_id is null or v_date is null or v_site_id is null
       or nullif(v_item->>'clock_in','') is not null or nullif(v_item->>'clock_out','') is not null then
        raise sqlstate '22023' using message='attendance_simple_values_invalid';end if;
      if exists(select 1 from public.attendance_entries a where a.company_id=v_company_id and a.worker_id=v_worker_id and a.work_date=v_date)
       or exists(select 1 from public.daily_reports d join public.daily_report_workers w on w.report_id=d.id where d.company_id=v_company_id and d.report_date=v_date and w.worker_id=v_worker_id)
       or exists(select 1 from public.paid_leave_requests p where p.company_id=v_company_id and p.worker_id=v_worker_id and p.leave_date=v_date and p.status in ('pending','approved'))
       or exists(select 1 from public.attendance_verifications a where a.company_id=v_company_id and a.worker_id=v_worker_id
         and (a.work_date=v_date or (a.daily_report_id is null and a.work_date is null and (a.confirmed_at at time zone 'Asia/Tokyo')::date=v_date)
           or exists(select 1 from public.daily_reports d where d.id=a.daily_report_id and d.company_id=v_company_id and d.report_date=v_date))) then
        raise sqlstate '40001' using message='attendance_simple_sources_changed';end if;
      -- A new employee must never implicitly reset another member's signatures.
      perform 1 from public.daily_reports d where d.company_id=v_company_id and d.report_date=v_date and d.site_id=v_site_id order by d.id for update;
      if exists(select 1 from public.daily_reports d where d.company_id=v_company_id and d.report_date=v_date and d.site_id=v_site_id and
        (d.status is distinct from 'draft' or d.signature_json is not null or nullif(btrim(d.signer_name),'') is not null or d.signed_at is not null
          or d.representative_signature_json is not null or nullif(btrim(d.representative_signer_name),'') is not null
          or d.supervisor_signature_json is not null or nullif(btrim(d.supervisor_signer_name),'') is not null
          or exists(select 1 from explicit_report_finalization_private.events e where e.report_id=d.id and e.kind='finalized'))) then
        raise sqlstate '55000' using message='attendance_simple_protected_report';end if;
    end loop;
  end if;
$guard$;
begin
 definition:=pg_get_functiondef('attendance_shift_append_private.legacy_force58(text,jsonb)'::regprocedure);
 if position('simple_attendance_expected_absent134' in definition)=0 then
  if (length(definition)-length(replace(definition,needle,'')))/length(needle)<>1 then
   raise exception 'attendance_simple_writer_prerequisite_changed';end if;
  definition:=replace(definition,needle,needle||E'\n'||guard);
  execute definition;
 end if;
end $migration$;

-- Non-personal protocol advertisement; absent on old servers so old code cannot
-- silently ignore the new expected_absent precondition.
create function public.attendance_simple_input134_capabilities()
returns jsonb language sql stable security invoker set search_path='' as $$
 select case when auth.uid() is null then null else jsonb_build_object('contract_version',1,'insert_only_guard',true) end
$$;
revoke all on function public.attendance_simple_input134_capabilities() from public,anon;
grant execute on function public.attendance_simple_input134_capabilities() to authenticated;
