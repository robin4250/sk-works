CREATE OR REPLACE FUNCTION private.vehicle_route_access61(cid uuid, mode text, legacy boolean DEFAULT false)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid:=auth.uid();sid uuid;role_value text;enabled_value boolean;access_value text;explicit_value boolean;revision_value bigint;lock_rows boolean:=current_setting('transaction_read_only')='off';
begin
 if actor is null or cid is null or mode not in ('read','edit','raw_write','operational') then return null;end if;
 if lock_rows then
  if mode in ('read','operational') then
   perform pg_advisory_xact_lock_shared(private.account_deletion_barrier_key(actor));
  else
   perform pg_advisory_xact_lock(private.account_deletion_barrier_key(actor));
  end if;
  begin sid:=private.require_reauthentication_session();exception when insufficient_privilege then return null;end;
  perform pg_advisory_xact_lock(hashtextextended('sko-member-card-grants:'||actor::text,0));
 else
  if mode not in ('read','operational') or auth.jwt()->>'role' is distinct from 'authenticated' or coalesce(auth.jwt()->>'is_anonymous','false')<>'false' then return null;end if;
  begin sid:=(auth.jwt()->>'session_id')::uuid;exception when invalid_text_representation then return null;end;
  if sid is null or not exists(select 1 from auth.sessions where id=sid and user_id=actor and (not_after is null or not_after>clock_timestamp())) then return null;end if;
 end if;
 if public.account_server_access_allowed(actor) is not true or not exists(select 1 from auth.users where id=actor and deleted_at is null and not coalesce(is_anonymous,false)) then return null;end if;
 if lock_rows then
  select role::text into role_value from public.company_members where company_id=cid and user_id=actor and employment_ended_at is null for share;
 else
  select role::text into role_value from public.company_members where company_id=cid and user_id=actor and employment_ended_at is null;
 end if;
 if role_value is null then return null;end if;
 if mode='operational' then return -3;end if;
 if role_value in ('owner','admin') then return -1;end if;
 if lock_rows then
  select enabled into enabled_value from private.member_card_capabilities where card='vehicle_routes' for share;
  select access into access_value from private.member_card_access where company_id=cid and user_id=actor and card='vehicle_routes' for share;
  explicit_value:=found;
 else
  select enabled into enabled_value from private.member_card_capabilities where card='vehicle_routes';
  select access into access_value from private.member_card_access where company_id=cid and user_id=actor and card='vehicle_routes';
  explicit_value:=found;
 end if;
 if legacy and not coalesce(enabled_value,false) and not explicit_value then
  if mode='read' or role_value='manager' then return -2;end if;
  return null;
 end if;
 if mode='raw_write' or not coalesce(enabled_value,false) or role_value not in ('manager','viewer') or role_value is null or access_value not in ('read','edit') or access_value is null or (mode='edit' and access_value<>'edit') then return null;end if;
 if lock_rows then select revision into revision_value from private.member_card_access_revisions where company_id=cid and user_id=actor for share;
 else select revision into revision_value from private.member_card_access_revisions where company_id=cid and user_id=actor;end if;
 return revision_value;
end $function$
;

CREATE OR REPLACE FUNCTION employee_requirement104_private.tablet_request107(cid uuid, action text, value jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sid uuid;ctx jsonb;wid uuid;h employee_requirement104_private.handoffs%rowtype;capture employee_requirement104_private.tablet_captures107%rowtype;
 ver employee_requirement104_private.own_form_versions%rowtype;item jsonb;versions jsonb:='[]';manifest jsonb;result jsonb;selection text;
 code text;code_hash text;op uuid;token text;png bytea;ids uuid[];claimed boolean;receipt employee_requirement104_private.final_receipts%rowtype;
begin
 if jsonb_typeof(value)is distinct from'object' or octet_length(value::text)>5242880 then raise sqlstate'22023'using message='tablet_request_invalid';end if;
 sid:=document_warehouse87_private.actor(cid,action not in('tablet_list','tablet_read'));
 if action in('tablet_create','tablet_revoke','tablet_own_status','tablet_own_read_receipt','tablet_own_workspace')then
  ctx:=employee_requirement104_private.own_context105(cid);wid:=(ctx->>'worker_id')::uuid;
  if action='tablet_own_workspace'then
   select coalesce(jsonb_agg(jsonb_build_object('requirement_id',f.requirement_id,'version_id',f.current_version_id,'handoff_id',latest.id,'receipt_id',latest.receipt_id,
    'stage',case when latest.receipt_id is not null then employee_requirement104_private.receipt_stage107(latest)
     when latest.revoked_at is not null then'revoked'when not employee_requirement104_private.bundle_current107(latest)then'needs_reconfirmation'
     when exists(select 1 from employee_requirement104_private.tablet_captures107 c where c.handoff_id=latest.id)then'awaiting_trusted_render'else'awaiting_company_ipad'end)),'[]')into versions
   from employee_requirement104_private.own_forms f join lateral(
    select handoff_row.*from employee_requirement104_private.handoffs handoff_row where handoff_row.company_id=cid and handoff_row.worker_id=wid and handoff_row.own_user_id=authandoff_row.uid()
     and exists(select 1 from jsonb_array_elements(handoff_row.manifest->'versions')x where(x->>'version_id')::uuid=f.current_version_id)
    order by handoff_row.created_at desc,handoff_row.id desc limit 1
   )latest on true where f.company_id=cid and f.worker_id=wid;
   result:=jsonb_build_object('tasks',versions);
  elsif action='tablet_create'then
   if value->'explicit_confirmation' is distinct from'true'::jsonb or jsonb_typeof(value->'version_ids')is distinct from'array' then raise sqlstate'22023'using message='tablet_employee_authorization_required';end if;
   select array_agg(x::uuid)into ids from jsonb_array_elements_text(value->'version_ids') x;
   if coalesce(cardinality(ids),0)not between 1 and 20 or(select count(distinct x)from unnest(ids)x)<>cardinality(ids)then raise sqlstate'22023'using message='tablet_versions_invalid';end if;
   select selection_token into selection from employee_requirement104_private.company_selection where company_id=cid
    and selection_token=encode(sha256(convert_to(employee_requirement104_private.selection_snapshot(cid)::text,'UTF8')),'hex');
   if selection is null then raise sqlstate'40001'using message='company_required_selection_pending';end if;
   -- Code is generated with Random.secure by the caller. Only its digest persists.
   code:=value->>'code';if code is null or code!~'^[A-Za-z0-9_-]{43}$'then raise sqlstate'22023'using message='tablet_code_invalid';end if;
   perform pg_advisory_xact_lock(hashtextextended('tablet-code107:'||cid::text||encode(sha256(convert_to(code,'UTF8')),'hex'),0));
   select * into h from employee_requirement104_private.handoffs where company_id=cid and code_sha256=encode(sha256(convert_to(code,'UTF8')),'hex')for update;
   if found then
    if h.own_user_id<>auth.uid()or h.own_session_id<>sid or h.worker_id<>wid
     or(select array_agg((x->>'version_id')::uuid order by(x->>'version_id')::uuid)from jsonb_array_elements(h.manifest->'versions')x)is distinct from(select array_agg(x order by x)from unnest(ids)x)
     or h.used_at is not null or not employee_requirement104_private.bundle_current107(h)then raise sqlstate'40001'using message='tablet_create_retry_conflict';end if;
    return jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',auth.uid(),'session_id',sid,'worker_id',wid,'handoff_id',h.id,'expires_at',h.expires_at,'manifest_sha256',h.manifest_sha256,'stage','awaiting_company_ipad');
   end if;
   for ver in select * from employee_requirement104_private.own_form_versions where id=any(ids)order by requirement_id loop
    if ver.company_id<>cid or ver.worker_id<>wid or ver.own_user_id<>auth.uid()then raise sqlstate'42501'using message='tablet_version_denied';end if;
    versions:=versions||jsonb_build_array(jsonb_build_object('version_id',ver.id,'requirement_id',ver.requirement_id,'manifest_sha256',ver.manifest_sha256));
   end loop;
   if jsonb_array_length(versions)<>cardinality(ids)then raise sqlstate'42501'using message='tablet_version_denied';end if;
   manifest:=jsonb_build_object('format','sko-tablet-bundle107-v1','company_id',cid,'worker_id',wid,'employee_authorization_user_id',auth.uid(),'employee_authorization_session_id',sid,
    'selection_token',selection,'versions',versions,'authorized_at_server',clock_timestamp());
   h.company_id:=cid;h.worker_id:=wid;h.own_user_id:=auth.uid();h.own_session_id:=sid;h.manifest:=manifest;h.expires_at:=clock_timestamp()+interval'30 minutes';
   if not employee_requirement104_private.bundle_current107(h)then raise sqlstate'40001'using message='tablet_bundle_changed';end if;
   insert into employee_requirement104_private.handoffs(company_id,worker_id,own_user_id,own_session_id,code_sha256,manifest,manifest_sha256,expires_at)
    values(cid,wid,auth.uid(),sid,encode(sha256(convert_to(code,'UTF8')),'hex'),manifest,encode(sha256(convert_to(manifest::text,'UTF8')),'hex'),h.expires_at)returning * into h;
   result:=jsonb_build_object('handoff_id',h.id,'expires_at',h.expires_at,'manifest_sha256',h.manifest_sha256,'stage','awaiting_company_ipad');
  else
   select * into h from employee_requirement104_private.handoffs where id=(value->>'handoff_id')::uuid and company_id=cid and worker_id=wid and own_user_id=auth.uid()for update;
   if not found then raise sqlstate'42501'using message='tablet_handoff_denied';end if;
   if action='tablet_own_read_receipt'then
    select * into receipt from employee_requirement104_private.final_receipts where id=h.receipt_id and company_id=cid and worker_id=wid;
    if not found then raise sqlstate'42501'using message='tablet_receipt_not_available';end if;
    result:=jsonb_build_object('receipt_id',receipt.id,'pdf_base64',encode(receipt.final_pdf,'base64'),'pdf_sha256',receipt.pdf_sha256,'manifest',receipt.manifest,'manifest_sha256',receipt.manifest_sha256,'registered_at',receipt.registered_at,'stage',employee_requirement104_private.receipt_stage107(h));
   elsif action='tablet_revoke'then
    if h.used_at is not null then raise sqlstate'40001'using message='tablet_handoff_already_registered';end if;
    update employee_requirement104_private.handoffs set revoked_at=coalesce(revoked_at,clock_timestamp())where id=h.id;result:=jsonb_build_object('revoked',true);
   else result:=jsonb_build_object('handoff_id',h.id,'receipt_id',h.receipt_id,'stage',case when h.receipt_id is not null then employee_requirement104_private.receipt_stage107(h) when h.revoked_at is not null then 'revoked' when not employee_requirement104_private.bundle_current107(h)then 'needs_reconfirmation' when exists(select 1 from employee_requirement104_private.tablet_captures107 c where c.handoff_id=h.id)then 'awaiting_trusted_render'else 'awaiting_company_ipad'end);end if;
  end if;
 else
  if private.employee_resource_actor61(cid,'edit',false)is null or coalesce((document_warehouse87_private.caps(cid)->>'draft_create')::boolean,false)is not true or not employee_requirement104_private.host_live107(cid,auth.uid(),sid)then raise sqlstate'42501'using message='tablet_host_denied';end if;
  if action='tablet_claim'then
   code:=value->>'code';if code is null or code!~'^[A-Za-z0-9_-]{43}$'then raise sqlstate'42501'using message='tablet_handoff_denied';end if;
   select * into h from employee_requirement104_private.handoffs where company_id=cid and code_sha256=encode(sha256(convert_to(code,'UTF8')),'hex')for update;
  else
   select * into h from employee_requirement104_private.handoffs where company_id=cid and id=(value->>'handoff_id')::uuid for update;
  end if;
  if not found then raise sqlstate'42501'using message='tablet_handoff_denied';end if;
  wid:=h.worker_id;
  if action in('tablet_result','tablet_read_receipt')then
   if h.claimed_by is distinct from auth.uid()or h.claimed_session_id is distinct from sid then raise sqlstate'42501'using message='tablet_host_session_mismatch';end if;
   result:=jsonb_build_object('handoff_id',h.id,'receipt_id',h.receipt_id,'stage',employee_requirement104_private.receipt_stage107(h));
   if action='tablet_read_receipt'then
    select * into receipt from employee_requirement104_private.final_receipts where id=h.receipt_id and company_id=cid and worker_id=wid;
    if not found then raise sqlstate'42501'using message='tablet_receipt_not_available';end if;
    result:=result||jsonb_build_object('pdf_base64',encode(receipt.final_pdf,'base64'),'pdf_sha256',receipt.pdf_sha256,'manifest',receipt.manifest,'manifest_sha256',receipt.manifest_sha256,'registered_at',receipt.registered_at);
   end if;
  else
   if action='tablet_capture'and h.receipt_id is not null then
    select * into capture from employee_requirement104_private.tablet_captures107 where handoff_id=h.id and company_id=cid;
    if capture.host_actor_id is distinct from auth.uid()or capture.host_session_id is distinct from sid
     or capture.operation_id is distinct from(value->>'operation_id')::uuid
     or capture.request_sha256 is distinct from encode(sha256(convert_to(value::text,'UTF8')),'hex')then raise sqlstate'40001'using message='tablet_capture_conflict';end if;
    return jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',auth.uid(),'session_id',sid,'worker_id',wid,'capture_id',capture.id,'stage','awaiting_trusted_render','finally_registered',false);
   end if;
   if(h.used_at is not null and not(action in('tablet_claim','tablet_read')and h.receipt_id is not null and h.claimed_by=auth.uid()and h.claimed_session_id=sid))or not employee_requirement104_private.bundle_current107(h)then raise sqlstate'40001'using message='tablet_bundle_changed_or_used';end if;
   if action='tablet_claim'then
    if h.claimed_by is not null and(h.claimed_by<>auth.uid()or h.claimed_session_id<>sid)then raise sqlstate'42501'using message='tablet_already_claimed';end if;
    update employee_requirement104_private.handoffs set claimed_by=auth.uid(),claimed_session_id=sid,claimed_at=coalesce(claimed_at,clock_timestamp())where id=h.id returning * into h;
   elsif h.claimed_by is distinct from auth.uid()or h.claimed_session_id is distinct from sid then raise sqlstate'42501'using message='tablet_host_session_mismatch';end if;
   if action in('tablet_claim','tablet_read')then
    if(select coalesce(sum(octet_length(v.source_pdf)),0)from employee_requirement104_private.own_form_versions v
      where v.id in(select(x->>'version_id')::uuid from jsonb_array_elements(h.manifest->'versions')x))>20971520 then raise sqlstate'22023'using message='tablet_bundle_too_large_split_required';end if;
    for item in select * from jsonb_array_elements(h.manifest->'versions')loop
     select * into ver from employee_requirement104_private.own_form_versions where id=(item->>'version_id')::uuid;
     versions:=versions||jsonb_build_array(jsonb_build_object('version_id',ver.id,'requirement_id',ver.requirement_id,'name',(select name from public.document_requirements where company_id=cid and id=ver.requirement_id),'manifest',ver.manifest,'manifest_sha256',ver.manifest_sha256,
      'original_pdf_base64',encode(ver.source_pdf,'base64'),'layout',ver.source_layout,'values',ver.values_snapshot));
    end loop;
    result:=jsonb_build_object('handoff_id',h.id,'manifest',h.manifest,'manifest_sha256',h.manifest_sha256,'documents',versions,'receipt_id',h.receipt_id,'resume_available',exists(select 1 from employee_requirement104_private.tablet_captures107 c where c.handoff_id=h.id),'capture_id',(select c.id from employee_requirement104_private.tablet_captures107 c where c.handoff_id=h.id),'stage',case when h.receipt_id is not null then employee_requirement104_private.receipt_stage107(h)when exists(select 1 from employee_requirement104_private.tablet_captures107 c where c.handoff_id=h.id)then'awaiting_trusted_render'else'awaiting_company_ipad'end);
   elsif action='tablet_capture'then
    op:=(value->>'operation_id')::uuid;
    if op is null or value->'explicit_confirmation'is distinct from'true'::jsonb or value->'host_witness_confirmation'is distinct from'true'::jsonb
     or value->>'expected_manifest_sha256'is distinct from h.manifest_sha256 or value->>'capture_method'is distinct from'company_witnessed_pen_input'then raise sqlstate'22023'using message='tablet_capture_confirmation_required';end if;
    select * into capture from employee_requirement104_private.tablet_captures107 where handoff_id=h.id;
    if found then
     if capture.operation_id<>op or capture.host_actor_id<>auth.uid()or capture.host_session_id<>sid or capture.request_sha256<>encode(sha256(convert_to(value::text,'UTF8')),'hex')then raise sqlstate'40001'using message='tablet_capture_conflict';end if;
     result:=jsonb_build_object('capture_id',capture.id,'stage','awaiting_trusted_render','finally_registered',false);
    else
     png:=decode(value->>'final_png_base64','base64');perform employee_requirement104_private.validate_ink105(value->'final_strokes',png);
     if exists(select 1 from employee_requirement104_private.own_form_versions v
      where v.id in(select(x->>'version_id')::uuid from jsonb_array_elements(h.manifest->'versions')x)
       and(v.provisional_png=png or v.provisional_strokes=value->'final_strokes'))or exists(select 1 from employee_requirement104_private.tablet_captures107 previous join employee_requirement104_private.handoffs ph on ph.id=previous.handoff_id where previous.company_id=cid and previous.worker_id=wid and(previous.final_png=png or previous.final_strokes=value->'final_strokes')and exists(select 1 from jsonb_array_elements(ph.manifest->'versions')x join jsonb_array_elements(h.manifest->'versions')y on x->>'version_id'=y->>'version_id'))then raise sqlstate'22023'using message='tablet_fresh_signature_required';end if;
     token:=value->>'render_token';if token is null or token!~'^[A-Za-z0-9_-]{43}$'then raise sqlstate'22023'using message='tablet_render_token_invalid';end if;
     manifest:=jsonb_build_object('format','sko-tablet-capture107-v1','bundle_sha256',h.manifest_sha256,'versions',h.manifest->'versions','company_id',cid,'worker_id',wid,
      'employee_authorization_user_id',h.own_user_id,'employee_authorization_session_id',h.own_session_id,'host_actor_id',auth.uid(),'host_session_id',sid,
      'capture_method','company_witnessed_pen_input','strokes_sha256',encode(sha256(convert_to((value->'final_strokes')::text,'UTF8')),'hex'),'png_sha256',encode(sha256(png),'hex'),'captured_at_server',clock_timestamp());
     insert into employee_requirement104_private.tablet_captures107(company_id,worker_id,handoff_id,host_actor_id,host_session_id,operation_id,request_sha256,final_strokes,final_png,manifest,manifest_sha256,render_token_sha256)
      values(cid,wid,h.id,auth.uid(),sid,op,encode(sha256(convert_to(value::text,'UTF8')),'hex'),value->'final_strokes',png,manifest,encode(sha256(convert_to(manifest::text,'UTF8')),'hex'),encode(sha256(convert_to(token,'UTF8')),'hex'))returning * into capture;
     result:=jsonb_build_object('capture_id',capture.id,'stage','awaiting_trusted_render','finally_registered',false);
    end if;
   else raise sqlstate'22023'using message='tablet_action_invalid';end if;
  end if;
 end if;
 if action in('tablet_result','tablet_own_status','tablet_read_receipt','tablet_own_read_receipt')and h.receipt_id is not null then
  result:=result||employee_requirement104_private.aggregate_view111(cid,wid,h.id,action in('tablet_read_receipt','tablet_own_read_receipt'));
 end if;
 return result||jsonb_build_object('contract_version',1,'company_id',cid,'actor_id',auth.uid(),'session_id',sid,'worker_id',wid);
end$function$
;

