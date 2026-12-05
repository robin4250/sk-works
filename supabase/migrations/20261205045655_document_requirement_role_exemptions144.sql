-- Role policy belongs to a requirement. It never changes individual evidence.
ALTER TABLE public.document_requirements ADD COLUMN exempt_roles text[] NOT NULL DEFAULT '{}';
ALTER TABLE public.document_requirements ADD CONSTRAINT document_exempt_roles144_valid CHECK (
 array_ndims(exempt_roles) IS NULL OR (array_ndims(exempt_roles)=1
 AND array_position(exempt_roles,NULL) IS NULL
 AND exempt_roles <@ ARRAY['owner','admin','manager','worker','viewer']::text[]
 AND cardinality(exempt_roles)<=5));
CREATE OR REPLACE FUNCTION private.document_role_exempt144(cid uuid,wid uuid,rid uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.document_requirements r
 JOIN public.workers w ON w.company_id=r.company_id AND w.id=wid
 JOIN public.company_members m ON m.company_id=w.company_id AND m.user_id=w.user_id
 WHERE r.id=rid AND r.company_id=cid AND r.is_active AND r.archived_at IS NULL
 AND w.status::text='active' AND m.employment_ended_at IS NULL
 AND m.role::text=ANY(r.exempt_roles)
 AND (SELECT count(*) FROM public.company_members mm WHERE mm.company_id=cid AND mm.user_id=w.user_id)=1)
$$;
REVOKE ALL ON FUNCTION private.document_role_exempt144(uuid,uuid,uuid) FROM PUBLIC,anon,authenticated,service_role;
CREATE OR REPLACE FUNCTION employee_requirement104_private.form_evidence109(cid uuid, wid uuid, rid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b employee_requirement104_private.bindings%rowtype;f employee_requirement104_private.own_forms%rowtype;
 v employee_requirement104_private.own_form_versions%rowtype;a employee_requirement104_private.aggregate_receipts111%rowtype;needs_expiry boolean;label text;
 age_result jsonb;
begin
 if private.document_role_exempt144(cid,wid,rid) then
 return jsonb_build_object('state','exempt','status_label','役割による提出免除','evidence_key',null);
 end if;
 age_result:=employee_requirement104_private.requirement_age112(cid,wid,rid);
 if age_result is not null and age_result->>'marked'='true'then
  if age_result->'applicable'='false'::jsonb then return jsonb_build_object('state','exempt','status_label','年齢条件の対象外','evidence_key',null);end if;
  if age_result->'applicable'is distinct from'true'::jsonb then return jsonb_build_object('state','unknown','status_label','生年月日を確認','evidence_key',null);end if;
 end if;

 select * into b from employee_requirement104_private.bindings where company_id=cid and requirement_id=rid;
 if not found then return null;end if;
 if not exists(select 1 from public.workers where company_id=cid and id=wid and status::text='active')then raise sqlstate'42501'using message='form_evidence_scope_invalid';end if;
 if b.field_policy->'reviewed'is distinct from'true'::jsonb or not exists(select 1 from document_warehouse87_private.templates t where t.company_id=cid and t.id=b.template_id and not t.trashed)
  or not exists(select 1 from employee_requirement104_private.company_selection s where s.company_id=cid and s.selection_token=encode(sha256(convert_to(employee_requirement104_private.selection_snapshot(cid)::text,'UTF8')),'hex'))then
  return jsonb_build_object('state','unknown','status_label','会社の書類設定を確認','evidence_key',null);end if;
 select * into f from employee_requirement104_private.own_forms where company_id=cid and worker_id=wid and requirement_id=rid;
 if f.current_version_id is null then return jsonb_build_object('state','missing','status_label','未登録','evidence_key',null);end if;
 select * into v from employee_requirement104_private.own_form_versions where id=f.current_version_id and company_id=cid and worker_id=wid and requirement_id=rid;
 if not found or v.binding_revision<>b.revision or v.template_id<>b.template_id or v.template_version<>b.template_version or v.field_policy_snapshot<>b.field_policy then
  return jsonb_build_object('state','missing','status_label','内容変更・再確認待ち','evidence_key',null);end if;
 select aa.* into a from employee_requirement104_private.aggregate_receipts111 aa where aa.company_id=cid and aa.worker_id=wid and aa.employee_receipt_id=f.final_receipt_id
  and exists(select 1 from jsonb_array_elements(aa.source_manifest->'versions')vv where vv->>'version_id'=v.id::text and vv->>'requirement_id'=rid::text)
  order by aa.recorded_at desc,aa.id desc limit 1;
 if a.id is not null and employee_requirement104_private.aggregate_current111(a)then
  select expiry_required into needs_expiry from public.document_requirements where id=rid and company_id=cid;
  if needs_expiry then return jsonb_build_object('state','unknown','status_label','有効期限の確認待ち','evidence_key',null);end if;
  return jsonb_build_object('state','saved','status_label','本登録済み','evidence_key','aggregate-form:'||v.id::text||':'||a.id::text||':'||a.manifest_sha256);
 end if;
 label:='仮登録済み・会社で本サイン待ち';
 if exists(select 1 from employee_requirement104_private.handoffs h where h.company_id=cid and h.worker_id=wid and h.receipt_id is not null
   and exists(select 1 from jsonb_array_elements(h.manifest->'versions')x where x->>'version_id'=v.id::text))then
  label:=case when v.field_policy_snapshot->'signer_roles'='["employee"]'::jsonb then'本人署名済み・本登録の保存待ち'else'本人署名済み・他の署名者の手続き待ち'end;
 end if;
 return jsonb_build_object('state','missing','status_label',label,'evidence_key',null);
end$function$
;
CREATE OR REPLACE FUNCTION private.worker_document_exemption(p_action text, p_data jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;cid uuid;wid uuid;rid uuid;
 manager boolean;next_active boolean;why text;previous jsonb;after_row jsonb;
 expected bigint;current_version bigint;result jsonb;enabled boolean;
begin
 if actor is not null then if p_action='list' then perform pg_advisory_xact_lock_shared(private.account_deletion_barrier_key(actor)); else perform pg_advisory_xact_lock(private.account_deletion_barrier_key(actor)); end if;end if;
 sid:=private.require_reauthentication_session();
 if jsonb_typeof(p_data)<>'object' then raise exception 'Invalid exemption request' using errcode='22023';end if;
 cid:=(p_data->>'company_id')::uuid;
 if cid is null then raise exception 'Company required' using errcode='22023';end if;
 perform private.employee_resource_actor61(cid,'legacy_full',true);
 perform 1 from public.company_members m where m.company_id=cid and m.user_id=actor for share;
 if not found then raise exception 'Company access denied' using errcode='42501';end if;
 select exists(select 1 from public.company_members m where m.company_id=cid and m.user_id=actor
  and m.role::text in ('owner','admin','manager') and private.employee_resource_read61(cid,'legacy_full',true) is not null) into manager;
 select s.enabled into enabled from private.worker_document_exemption_settings s where singleton for share;
 if p_action='list' then
  select coalesce(jsonb_agg(item order by item->>'worker_id',item->>'requirement_id'),'[]'::jsonb) into result from (
   select jsonb_build_object('company_id',e.company_id,'worker_id',e.worker_id,'requirement_id',e.requirement_id,
    'active',e.active,'version',e.version,'reason',e.reason,'changed_at',e.changed_at,'role_exempt',false) item
   from private.worker_document_exemptions e where e.company_id=cid
    and not private.document_role_exempt144(cid,e.worker_id,e.requirement_id)
    and exists(select 1 from public.workers w where w.id=e.worker_id and w.company_id=cid
     and (manager or (w.user_id=actor and w.status::text='active')))
   union all
   select jsonb_build_object('company_id',cid,'worker_id',w.id,'requirement_id',r.id,'active',true,
    'version',greatest(1,coalesce(e.version,0)),'reason','役割による提出免除','role_exempt',true,'changed_at',r.updated_at)
   from public.workers w join public.document_requirements r on r.company_id=w.company_id
   left join private.worker_document_exemptions e on e.company_id=cid and e.worker_id=w.id and e.requirement_id=r.id
   where w.company_id=cid and private.document_role_exempt144(cid,w.id,r.id)
    and (manager or (w.user_id=actor and w.status::text='active'))
  ) role_and_individual;
  return jsonb_build_object('capability_version',1,'can_manage',coalesce(enabled,false) and manager,'items',result);
 end if;
 if p_action<>'set' or not manager or not coalesce(enabled,false) then raise exception 'Exemption management denied' using errcode='42501';end if;
 wid:=(p_data->>'worker_id')::uuid;rid:=(p_data->>'requirement_id')::uuid;
 if jsonb_typeof(p_data->'active')<>'boolean' or jsonb_typeof(p_data->'expected_version')<>'number'
  or (p_data->>'expected_version')!~'^[0-9]+$' then
  raise exception 'Exemption version and state required' using errcode='22023';end if;
 next_active:=(p_data->>'active')::boolean;expected:=(p_data->>'expected_version')::bigint;
 why:=btrim(p_data->>'reason');
 if why is null or char_length(why) not between 1 and 500 then
  raise exception 'Exemption reason required' using errcode='22023';end if;
 perform 1 from public.workers w where w.id=wid and w.company_id=cid and w.status::text='active' for share;
 if not found then raise exception 'Worker unavailable' using errcode='42501';end if;
 perform 1 from public.document_requirements r where r.id=rid and r.company_id=cid and r.is_active for share;
 if not found then raise exception 'Requirement unavailable' using errcode='42501';end if;
 if private.document_role_exempt144(cid,wid,rid) then raise exception 'Edit requirement role exemptions instead' using errcode='42501';end if;
 -- Serialize first insert as well as later edits of the same company/worker/item.
 perform pg_advisory_xact_lock(hashtextextended(cid::text||':'||wid::text||':'||rid::text, 972711));
 select to_jsonb(e),e.version into previous,current_version from private.worker_document_exemptions e
  where e.company_id=cid and e.worker_id=wid and e.requirement_id=rid for update;
 if coalesce(current_version,0)<>expected then raise exception 'Exemption changed; reload' using errcode='PT409';end if;
 if previous is not null and (previous->>'active')::boolean=next_active then
  raise exception 'Exemption state unchanged; reload' using errcode='22023';end if;
 if previous is null and not next_active then raise exception 'No exemption to revoke' using errcode='22023';end if;
 insert into private.worker_document_exemptions as e values(cid,wid,rid,next_active,expected+1,why,actor,sid,clock_timestamp())
 on conflict(company_id,worker_id,requirement_id) do update set active=excluded.active,version=excluded.version,
  reason=excluded.reason,changed_by=excluded.changed_by,session_id=excluded.session_id,changed_at=excluded.changed_at
 returning to_jsonb(e) into after_row;
 insert into private.worker_document_exemption_events(company_id,worker_id,requirement_id,previous,current,changed_at)
  values(cid,wid,rid,previous,after_row,clock_timestamp());
 return jsonb_build_object('capability_version',1,'item',after_row-'changed_by'-'session_id');
end $function$
;
CREATE OR REPLACE FUNCTION public.current_user_required_document_attention()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_company_id uuid;
  v_worker_id uuid;
  v_missing_names text[];
  v_missing_count integer;
begin
  if v_user_id is null then
    return jsonb_build_object(
      'missing_count', 0,
      'missing_names', '[]'::jsonb,
      'needs_license', false,
      'needs_qualification', false
    );
  end if;

  select w.company_id, w.id
  into v_company_id, v_worker_id
  from public.workers w
  where w.user_id = v_user_id
    and w.status = 'active'
  limit 1;

  if v_company_id is null or v_worker_id is null then
    return jsonb_build_object(
      'missing_count', 0,
      'missing_names', '[]'::jsonb,
      'needs_license', false,
      'needs_qualification', false
    );
  end if;

  select
    count(*)::integer,
    coalesce(array_agg(dr.name order by dr.sort_order, dr.name), array[]::text[])
  into v_missing_count, v_missing_names
  from public.document_requirements dr
  left join public.worker_document_statuses wds
    on wds.requirement_id = dr.id
   and wds.worker_id = v_worker_id
   and wds.company_id = v_company_id
  where dr.company_id = v_company_id
    and dr.is_active
    and dr.is_required
    and not exists (select 1 from private.worker_document_exemptions e
      where e.company_id=v_company_id and e.worker_id=v_worker_id
        and e.requirement_id=dr.id and e.active)
    and not private.document_role_exempt144(v_company_id,v_worker_id,dr.id)
    and (
      wds.id is null
      or wds.status in ('not_submitted','missing','expired')
      or (dr.name <> '銀行口座情報' and nullif(wds.attachment_path, '') is null)
      or (dr.name = '銀行口座情報' and not exists (
        select 1 from public.worker_private_bank_accounts ba
        where ba.worker_id = v_worker_id and ba.company_id = v_company_id
      ))
    );

  return jsonb_build_object(
    'missing_count', coalesce(v_missing_count, 0),
    'missing_names', to_jsonb(coalesce(v_missing_names, array[]::text[])),
    'needs_license', exists (
      select 1
      from unnest(coalesce(v_missing_names, array[]::text[])) n
      where n like '%免許%'
    ),
    'needs_qualification', exists (
      select 1
      from unnest(coalesce(v_missing_names, array[]::text[])) n
      where n like '%資格%'
    )
  );
end;
$function$
;
CREATE OR REPLACE FUNCTION employee_requirement104_private.request(cid uuid, action text, value jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sid uuid;actor uuid:=auth.uid();editing boolean;reading boolean;items jsonb;result jsonb;rid uuid;tid uuid;ver integer;rev bigint;
 op uuid;prior employee_requirement104_private.operations%rowtype;bound_rec employee_requirement104_private.bindings%rowtype;
 req_rec public.document_requirements%rowtype;template_rec document_warehouse87_private.templates%rowtype;tv document_warehouse87_private.template_versions%rowtype;
 before_value jsonb;expected jsonb;caps jsonb;selection_value jsonb;selection_hash text;selection_revision bigint;policy jsonb;retain_binding boolean;
begin
 sid:=document_warehouse87_private.actor(cid,action='save');
 if jsonb_typeof(value) is distinct from 'object' then raise sqlstate '22023' using message='requirement_request_invalid';end if;
 editing:=private.employee_resource_actor61(cid,'edit',false) is not null;
 reading:=editing or private.employee_resource_actor61(cid,'read',false) is not null;
 caps:=document_warehouse87_private.caps(cid);
 if action in ('selection','confirm_selection') then
  if not reading then raise sqlstate '42501' using message='requirement_access_denied';end if;
  perform pg_advisory_xact_lock(hashtextextended('required-warehouse104:'||cid::text,0));
  selection_value:=employee_requirement104_private.selection_snapshot(cid);
  selection_hash:=encode(sha256(convert_to(selection_value::text,'UTF8')),'hex');
  if action='confirm_selection' then
   if not editing then raise sqlstate '42501' using message='requirement_edit_denied';end if;
   if value->'explicit_confirmation' is distinct from 'true'::jsonb or value->>'expected_selection_token' is distinct from selection_hash then raise sqlstate '40001' using message='requirement_selection_changed';end if;
   if exists(select 1 from jsonb_array_elements(selection_value) item where item->'template_available'='false'::jsonb)then raise sqlstate '22023' using message='requirement_selection_unavailable';end if;
   select revision+1 into selection_revision from employee_requirement104_private.company_selection where company_id=cid for update;
   selection_revision:=coalesce(selection_revision,1);
   insert into employee_requirement104_private.company_selection(company_id,selection_token,selection_snapshot,revision,confirmed_by,session_id)
    values(cid,selection_hash,selection_value,selection_revision,actor,sid)
    on conflict(company_id)do update set selection_token=excluded.selection_token,selection_snapshot=excluded.selection_snapshot,revision=excluded.revision,confirmed_by=actor,session_id=sid,confirmed_at=clock_timestamp();
   insert into employee_requirement104_private.selection_events(company_id,revision,selection_token,selection_snapshot,actor_id,session_id)
    values(cid,selection_revision,selection_hash,selection_value,actor,sid);
  end if;
  result:=jsonb_build_object('rows',selection_value,'selection_token',selection_hash,'selection_confirmed',exists(select 1 from employee_requirement104_private.company_selection c where c.company_id=cid and c.selection_token=selection_hash));
 elsif action='list' then
  if not editing or not document_warehouse87_private.operator(cid) then raise sqlstate '42501' using message='requirement_warehouse_access_denied';end if;
  select coalesce(jsonb_agg(jsonb_build_object('id',t.id,'name',t.name,'version',v.version) order by t.name,t.id),'[]') into items
   from document_warehouse87_private.templates t join document_warehouse87_private.template_versions v on v.template_id=t.id and v.version=t.current_version and v.company_id=cid
   join document_warehouse87_private.assets a on a.id=v.asset_id and a.status='ready' and a.company_id=cid
   where t.company_id=cid and not t.trashed;
  result:=jsonb_build_object('templates',items);
 elsif action='policy_template' then
  if not editing or not document_warehouse87_private.operator(cid) then raise sqlstate'42501'using message='requirement_warehouse_access_denied';end if;
  tid:=(value->>'template_id')::uuid;ver:=(value->>'template_version')::integer;
  select * into template_rec from document_warehouse87_private.templates where company_id=cid and id=tid and not trashed for share;
  if not found then raise sqlstate'42501'using message='requirement_template_unavailable';end if;
  select * into tv from document_warehouse87_private.template_versions vv where vv.company_id=cid and vv.template_id=tid and vv.version=ver;
  if not found or not exists(select 1 from document_warehouse87_private.assets aa where aa.id=tv.asset_id and aa.company_id=cid and aa.status='ready' and aa.purpose='template_pdf')then raise sqlstate'42501'using message='requirement_template_unavailable';end if;
  result:=jsonb_build_object('template_id',tid,'template_version',ver,'name',tv.name,'layout',tv.layout,'page_geometry',tv.page_geometry,'can_edit_policy',caps->'draft_create'='true'::jsonb);
 elsif action='bindings' then
  if not reading and not employee_requirement104_private.own_employee(cid) then raise sqlstate '42501' using message='requirement_access_denied';end if;
  select coalesce(jsonb_agg(jsonb_build_object('requirement_id',b.requirement_id,'template_id',b.template_id,'template_version',b.template_version,'revision',b.revision,'field_policy',b.field_policy,'name',v.name,'available',not t.trashed and r.is_active and r.archived_at is null) order by b.requirement_id),'[]') into items
   from employee_requirement104_private.bindings b join public.document_requirements r on r.company_id=cid and r.id=b.requirement_id
   join document_warehouse87_private.templates t on t.id=b.template_id and t.company_id=cid
   join document_warehouse87_private.template_versions v on v.template_id=t.id and v.company_id=cid and v.version=b.template_version where b.company_id=cid;
  result:=jsonb_build_object('bindings',items);
 elsif action='read' then
  if not reading and not employee_requirement104_private.own_employee(cid) then raise sqlstate '42501' using message='requirement_access_denied';end if;
  if value?'exempt_roles' and (jsonb_typeof(value->'exempt_roles') is distinct from 'array' or exists(select 1 from jsonb_array_elements(value->'exempt_roles') x where jsonb_typeof(x)<>'string')) then raise sqlstate '22023' using message='requirement_roles_invalid';end if;
  rid:=(value->>'requirement_id')::uuid;
  select * into bound_rec from employee_requirement104_private.bindings where company_id=cid and requirement_id=rid;
  if not found then raise sqlstate '42501' using message='requirement_form_unavailable';end if;
  perform 1 from public.document_requirements where company_id=cid and id=rid and is_active and archived_at is null for share;
  if not found then raise sqlstate '42501' using message='requirement_form_unavailable';end if;
  select * into template_rec from document_warehouse87_private.templates where company_id=cid and id=bound_rec.template_id and not trashed for share;
  if not found then raise sqlstate '42501' using message='requirement_form_unavailable';end if;
  select * into tv from document_warehouse87_private.template_versions where company_id=cid and template_id=template_rec.id and version=bound_rec.template_version;
  if not found then raise sqlstate '42501' using message='requirement_form_unavailable';end if;
  if not employee_requirement104_private.asset_assigned(cid,tv.asset_id) and not document_warehouse87_private.operator(cid) then raise sqlstate '42501' using message='requirement_warehouse_access_denied';end if;
  result:=jsonb_build_object('requirement_id',rid,'template_id',template_rec.id,'template_version',tv.version,'name',tv.name,'asset_id',tv.asset_id,'binding_revision',bound_rec.revision,'field_policy',bound_rec.field_policy);
 elsif action='save' then
  if not editing then raise sqlstate '42501' using message='requirement_edit_denied';end if;
  op:=(value->>'operation_id')::uuid;
  if op is null then raise sqlstate '22023' using message='requirement_operation_required';end if;
  perform pg_advisory_xact_lock(hashtextextended('required-warehouse104:'||cid::text,0));
  select * into prior from employee_requirement104_private.operations where company_id=cid and actor_id=actor and session_id=sid and operation_id=op;
  if found then if prior.request<>value then raise sqlstate '40001' using message='requirement_operation_conflict';end if;return prior.reply;end if;
  rid:=(value->>'requirement_id')::uuid;tid:=(value->>'template_id')::uuid;ver:=(value->>'template_version')::integer;
  if nullif(btrim(value->>'name'),'') is null or length(value->>'name')>160 or coalesce(value->>'scope','') not in ('internal','upstream','both')
   or jsonb_typeof(value->'is_required') is distinct from 'boolean' or jsonb_typeof(value->'expiry_required') is distinct from 'boolean' then raise sqlstate '22023' using message='requirement_values_invalid';end if;
  select * into bound_rec from employee_requirement104_private.bindings where company_id=cid and requirement_id=rid for update;
  retain_binding:=found and bound_rec.template_id=tid and bound_rec.template_version=ver;
  if tid is not null then
   if not document_warehouse87_private.operator(cid) then raise sqlstate '42501' using message='requirement_warehouse_access_denied';end if;
   select * into template_rec from document_warehouse87_private.templates where company_id=cid and id=tid and not trashed for share;
   if not found or (template_rec.current_version is distinct from ver and not retain_binding) then raise sqlstate '40001' using message='requirement_template_changed';end if;
   select v.* into tv from document_warehouse87_private.template_versions v join document_warehouse87_private.assets a on a.id=v.asset_id
    where v.company_id=cid and v.template_id=tid and v.version=ver and a.company_id=cid and a.status='ready' and a.purpose='template_pdf';
   if not found then raise sqlstate '42501' using message='requirement_template_unavailable';end if;
  elsif ver is not null then raise sqlstate '22023' using message='requirement_template_invalid';end if;
  policy:=case when value ? 'field_policy' then value->'field_policy' when retain_binding then bound_rec.field_policy else '{"reviewed":false,"fields":[]}'::jsonb end;
  if tid is null and value ? 'field_policy' then raise sqlstate'22023'using message='requirement_template_required';end if;
  if tid is not null then
   perform employee_requirement104_private.validate_field_policy104(tv.layout,policy);
   if policy is distinct from (case when retain_binding then bound_rec.field_policy else '{"reviewed":false,"fields":[]}'::jsonb end)
    and caps->'draft_create' is distinct from'true'::jsonb then raise sqlstate'42501'using message='requirement_policy_edit_denied';end if;
  end if;
  if rid is null then
   if tid is null then raise sqlstate '22023' using message='requirement_template_required';end if;
   if exists(select 1 from public.document_requirements where company_id=cid and btrim(name)=btrim(value->>'name')) then raise sqlstate '40001' using message='requirement_name_exists';end if;
   insert into public.document_requirements(company_id,name,scope,is_required,expiry_required,renewal_reminder_days,exempt_roles) values(cid,btrim(value->>'name'),value->>'scope',(value->>'is_required')::boolean,(value->>'expiry_required')::boolean,30,array(select jsonb_array_elements_text(coalesce(value->'exempt_roles','[]'::jsonb)))) returning id into rid;
  else
   select * into req_rec from public.document_requirements where company_id=cid and id=rid and archived_at is null for update;
   if not found then raise sqlstate '42501' using message='requirement_unavailable';end if;
   expected:=value->'expected_requirement';
   if jsonb_typeof(expected) is distinct from 'object' or not(expected ?& array['name','scope','is_required','expiry_required','is_active','company_template_id','updated_at']) or not(to_jsonb(req_rec) @> expected) then raise sqlstate '40001' using message='requirement_changed';end if;
   update public.document_requirements set name=btrim(value->>'name'),scope=value->>'scope',is_required=(value->>'is_required')::boolean,expiry_required=(value->>'expiry_required')::boolean,exempt_roles=case when value?'exempt_roles' then array(select jsonb_array_elements_text(value->'exempt_roles')) else exempt_roles end,updated_at=clock_timestamp() where company_id=cid and id=rid;
  end if;
  select * into bound_rec from employee_requirement104_private.bindings where company_id=cid and requirement_id=rid for update;
  before_value:=case when found then to_jsonb(bound_rec) else null end;
  if coalesce(bound_rec.revision,0) is distinct from (value->>'expected_binding_revision')::bigint or value->>'expected_binding_revision' is null then raise sqlstate '40001' using message='requirement_binding_changed';end if;
  rev:=coalesce(bound_rec.revision,0)+1;
  if tid is null then delete from employee_requirement104_private.bindings where company_id=cid and requirement_id=rid;
  else insert into employee_requirement104_private.bindings(company_id,requirement_id,template_id,template_version,revision,field_policy,updated_by) values(cid,rid,tid,ver,rev,policy,actor)
   on conflict(company_id,requirement_id) do update set template_id=excluded.template_id,template_version=excluded.template_version,revision=excluded.revision,field_policy=excluded.field_policy,updated_by=actor,updated_at=clock_timestamp();end if;
  insert into employee_requirement104_private.events(company_id,requirement_id,actor_id,session_id,before_binding,after_binding) values(cid,rid,actor,sid,before_value,case when tid is null then null else jsonb_build_object('template_id',tid,'template_version',ver,'revision',rev,'field_policy',policy)end);
  result:=jsonb_build_object('requirement_id',rid,'saved',true,'binding_revision',case when tid is null then 0 else rev end,'field_policy',case when tid is null then null else policy end);
 else raise sqlstate '22023' using message='requirement_action_invalid';end if;
 result:=result||jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',actor,'session_id',sid);
 if action='save' then insert into employee_requirement104_private.operations(company_id,actor_id,session_id,operation_id,request,reply)values(cid,actor,sid,op,value,result);end if;
 return result;
end$function$
;
NOTIFY pgrst, 'reload schema';
