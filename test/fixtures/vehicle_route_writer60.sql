-- Historical review-only fixture for client contract tests; not a deployment migration.
-- REVIEW ONLY 60: management metadata and ordinary report odometer are distinct
-- private contexts. Never enable raw closure/registry before current callers pass.
begin;
create schema vehicle_card_private;
revoke all on schema vehicle_card_private from public,anon,authenticated,service_role;
create table vehicle_card_private.contexts(backend_pid integer not null,transaction_id bigint not null,actor uuid not null,session_id uuid not null,company_id uuid not null,kind text not null,record_id uuid not null,purpose text not null,proposed jsonb,prior_stops jsonb,proposed_stops jsonb,primary key(backend_pid,transaction_id));
alter table vehicle_card_private.contexts enable row level security;
revoke all on vehicle_card_private.contexts from public,anon,authenticated,service_role;
create table vehicle_card_private.operations(company_id uuid not null,actor uuid not null,operation_id uuid not null,session_id uuid not null,kind text not null,record_id uuid not null,request_hash text not null,prior_snapshot jsonb,next_snapshot jsonb not null,reply jsonb not null,created_at timestamptz not null default clock_timestamp(),primary key(company_id,actor,operation_id));
alter table vehicle_card_private.operations enable row level security;
revoke all on vehicle_card_private.operations from public,anon,authenticated,service_role;
create function vehicle_card_private.require_current()returns uuid language plpgsql volatile security definer set search_path=''as $$begin
 if current_setting('transaction_isolation')not in('read committed','read uncommitted')then raise sqlstate '42501'using message='vehicle_read_committed_required';end if;
 if private.account_access_allowed()is not true then raise sqlstate '42501'using message='vehicle_account_denied';end if;
 return private.require_reauthentication_session();
end$$;
create function vehicle_card_private.require_access(cid uuid,cap text)returns uuid language plpgsql volatile security definer set search_path=''as $$declare sid uuid;mode text;begin
 sid:=vehicle_card_private.require_current();
 perform 1 from public.company_members m where m.company_id=cid and m.user_id=auth.uid()and m.employment_ended_at is null for share;
 mode:=private.vehicle_routes_card_access(cid,auth.uid());
 if mode not in('read','edit')or(cap='edit'and mode<>'edit')then raise sqlstate '42501'using message='vehicle_card_access_denied';end if;
 return sid;
end$$;
create function vehicle_card_private.snapshot(cid uuid,p_kind text,target uuid)returns jsonb language plpgsql stable security definer set search_path=''as $$declare value jsonb;begin
 if p_kind='vehicle'then select to_jsonb(v)into value from public.vehicles v where v.company_id=cid and v.id=target;
 elsif p_kind='route'then select to_jsonb(r)into value from public.route_assignments r where r.company_id=cid and r.id=target;
 else return null;end if;
 if value is null then return null;end if;
 return jsonb_build_object('record',value,'stops',case when p_kind='route'then(select coalesce(jsonb_agg(to_jsonb(s)order by s.stop_order,s.id),'[]'::jsonb)from public.route_stops s where s.company_id=cid and s.route_assignment_id=target)else'[]'::jsonb end);
end$$;
create function vehicle_card_private.lock_statement()returns trigger language plpgsql security definer set search_path=''as $$declare sid uuid;begin
 if auth.uid()is null then
  if session_user not in('postgres','supabase_admin')and coalesce(auth.role(),'')<>'service_role'then raise sqlstate '42501'using message='vehicle_authentication_required';end if;return null;
 end if;
 -- The only deployed operational vehicle writer issues this private context
 -- after its report/evidence checks. It already holds ordinary session locks;
 -- upgrading that barrier to a management lock would invert the report order.
 if TG_TABLE_NAME='vehicles'and TG_OP='UPDATE'and exists(select 1 from vehicle_card_private.contexts c where c.backend_pid=pg_backend_pid()and c.transaction_id=txid_current()and c.actor=auth.uid()and c.purpose='operational_usage')then
  perform vehicle_card_private.require_current();return null;
 end if;
 perform private.lock_member_card_grants(auth.uid());perform vehicle_card_private.require_current();return null;
end$$;
create function vehicle_card_private.guard_row()returns trigger language plpgsql volatile security definer set search_path=''as $$
declare cid uuid;target uuid;role_value text;ctx vehicle_card_private.contexts%rowtype;sid uuid;row_value jsonb;begin
 if auth.uid()is null then return case when TG_OP='DELETE'then OLD else NEW end;end if;
 row_value:=case when TG_OP='DELETE'then to_jsonb(OLD)else to_jsonb(NEW)end;cid:=(row_value->>'company_id')::uuid;
 target:=case when TG_TABLE_NAME='route_stops'then(row_value->>'route_assignment_id')::uuid else(row_value->>'id')::uuid end;
 sid:=vehicle_card_private.require_current();
 select * into ctx from vehicle_card_private.contexts c where c.backend_pid=pg_backend_pid()and c.transaction_id=txid_current()and c.actor=auth.uid()and c.session_id=sid and c.company_id=cid and c.record_id=target;
 if found and TG_TABLE_NAME='vehicles'and TG_OP='UPDATE'and ctx.purpose='operational_usage'then
  if (to_jsonb(NEW)-array['odometer_km','updated_by','updated_at'])is distinct from(to_jsonb(OLD)-array['odometer_km','updated_by','updated_at'])or NEW.updated_by is distinct from auth.uid()or not(ctx.proposed<@to_jsonb(NEW))or not exists(select 1 from public.company_members m where m.company_id=cid and m.user_id=auth.uid()and m.employment_ended_at is null)then raise sqlstate '42501'using message='vehicle_operational_scope_changed';end if;return NEW;
 end if;
 select m.role::text into role_value from public.company_members m where m.company_id=cid and m.user_id=auth.uid()and m.employment_ended_at is null;
 if role_value in('owner','admin')then return case when TG_OP='DELETE'then OLD else NEW end;end if;
 if private.vehicle_routes_card_access(cid,auth.uid())<>'edit'then raise sqlstate '42501'using message='vehicle_card_edit_denied';end if;
 -- Preserve unmarked legacy managers only while the new registry is disabled.
 if not exists(select 1 from private.member_card_capabilities k where k.card='vehicle_routes'and k.enabled)and not exists(select 1 from private.member_card_access c where c.company_id=cid and c.user_id=auth.uid()and c.card='vehicle_routes')then return case when TG_OP='DELETE'then OLD else NEW end;end if;
 if ctx.actor is null or ctx.purpose<>'management'then raise sqlstate '42501'using message='vehicle_dedicated_writer_required';end if;
 if TG_TABLE_NAME='route_stops'then
  if ctx.kind<>'route'or(TG_OP='DELETE'and not exists(select 1 from jsonb_array_elements(ctx.prior_stops)r where r=to_jsonb(OLD)))or(TG_OP='INSERT'and not exists(select 1 from jsonb_array_elements(ctx.proposed_stops)r where r<@to_jsonb(NEW)))or TG_OP='UPDATE'then raise sqlstate '42501'using message='route_stop_write_scope_denied';end if;
 else
  if ctx.kind<>(case TG_TABLE_NAME when'vehicles'then'vehicle'else'route'end) or TG_OP='DELETE'or not(ctx.proposed<@to_jsonb(NEW))then raise sqlstate '42501'using message='vehicle_metadata_write_scope_denied';end if;
 end if;
 return case when TG_OP='DELETE'then OLD else NEW end;
end$$;
create trigger member_card_vehicle_statement60 before insert or update or delete on public.vehicles for each statement execute function vehicle_card_private.lock_statement();
create trigger member_card_vehicle_row60 before insert or update or delete on public.vehicles for each row execute function vehicle_card_private.guard_row();
create trigger member_card_route_statement60 before insert or update or delete on public.route_assignments for each statement execute function vehicle_card_private.lock_statement();
create trigger member_card_route_row60 before insert or update or delete on public.route_assignments for each row execute function vehicle_card_private.guard_row();
create trigger member_card_stop_statement60 before insert or update or delete on public.route_stops for each statement execute function vehicle_card_private.lock_statement();
create trigger member_card_stop_row60 before insert or update or delete on public.route_stops for each row execute function vehicle_card_private.guard_row();
create function vehicle_card_private.save(cid uuid,p_kind text,p_id uuid,p_values jsonb,p_stops jsonb,p_expected jsonb,p_operation uuid)
returns jsonb language plpgsql volatile security definer set search_path=''as $$
declare sid uuid;target uuid:=coalesce(p_id,gen_random_uuid());relation_name text;current_snapshot jsonb;after_snapshot jsonb;fingerprint text;prior_op vehicle_card_private.operations%rowtype;payload jsonb;typed jsonb;columns_sql text;select_sql text;updates_sql text;k text;item jsonb;stop_value jsonb;stop_values jsonb:='[]';order_value integer:=0;result jsonb;begin
 perform private.lock_member_card_grants(auth.uid());sid:=vehicle_card_private.require_access(cid,'edit');
 if p_kind is null or p_kind not in('vehicle','route')or p_operation is null or p_values is null or jsonb_typeof(p_values)<>'object'or octet_length(p_values::text)>262144 or(p_stops is not null and(jsonb_typeof(p_stops)<>'array'or octet_length(p_stops::text)>1048576))then raise sqlstate '22023'using message='invalid_vehicle_values';end if;
 fingerprint:=encode(sha256(convert_to(jsonb_build_object('kind',p_kind,'id',p_id,'values',p_values,'stops',p_stops,'expected',p_expected)::text,'UTF8')),'hex');
 perform pg_advisory_xact_lock(hashtextextended('vehicle-card-operation:'||cid::text||auth.uid()::text||p_operation::text,0));
 select * into prior_op from vehicle_card_private.operations o where o.company_id=cid and o.actor=auth.uid()and o.operation_id=p_operation;
 if found then if prior_op.request_hash is distinct from fingerprint then raise sqlstate '40001'using message='vehicle_operation_payload_changed';end if;return prior_op.reply;end if;
 relation_name:=case p_kind when'vehicle'then'public.vehicles'else'public.route_assignments'end;
 for k in select jsonb_object_keys(p_values)loop
  if (p_kind='vehicle'and not(k=any(array['display_name','registration_number','odometer_km','storage_address','notes','is_active','registration_document_path','compulsory_insurance_path','voluntary_insurance_path','vehicle_type','capacity'])))or(p_kind='route'and not(k=any(array['route_name','notes','responsible_name','responsible_phone','is_active','vehicle_id','site_id','driver_user_id','service_date'])))then raise sqlstate '22023'using message='invalid_vehicle_field';end if;
 end loop;
 if p_kind='vehicle'then
  if exists(select 1 from public.vehicles v where v.id=target and v.company_id<>cid)then raise sqlstate '42501'using message='vehicle_company_mismatch';end if;
  perform 1 from public.vehicles v where v.id=target and v.company_id=cid for update;
 else
  if exists(select 1 from public.route_assignments r where r.id=target and r.company_id<>cid)then raise sqlstate '42501'using message='route_company_mismatch';end if;
  perform 1 from public.route_assignments r where r.id=target and r.company_id=cid for update;
  perform 1 from public.route_stops s where s.company_id=cid and s.route_assignment_id=target order by s.id for update;
 end if;
 current_snapshot:=vehicle_card_private.snapshot(cid,p_kind,target);
 perform vehicle_card_private.require_access(cid,'edit');
 if vehicle_card_private.require_current()is distinct from sid then raise sqlstate '42501'using message='vehicle_session_changed';end if;
 if current_snapshot is distinct from p_expected then raise sqlstate '40001'using message='vehicle_snapshot_changed_reload';end if;
 if p_kind='vehicle'then
  if (p_values?'display_name'and btrim(coalesce(p_values->>'display_name',''))='')or(current_snapshot is null and btrim(coalesce(p_values->>'display_name',''))='')then raise sqlstate '22023'using message='vehicle_name_required';end if;
  foreach k in array array['registration_document_path','compulsory_insurance_path','voluntary_insurance_path']loop
   if nullif(p_values->>k,'')is not null and(left(p_values->>k,length(cid::text||'/'||target::text||'/'))<>cid::text||'/'||target::text||'/'or not exists(select 1 from storage.objects o where o.bucket_id='vehicle-documents'and o.name=p_values->>k))then raise sqlstate '42501'using message='vehicle_document_scope_denied';end if;
  end loop;
 else
  if (p_values?'route_name'and btrim(coalesce(p_values->>'route_name',''))='')or(current_snapshot is null and btrim(coalesce(p_values->>'route_name',''))='')then raise sqlstate '22023'using message='route_name_required';end if;
  if nullif(p_values->>'vehicle_id','')is not null and not exists(select 1 from public.vehicles v where v.id=(p_values->>'vehicle_id')::uuid and v.company_id=cid)then raise sqlstate '42501'using message='route_vehicle_company_mismatch';end if;
  if nullif(p_values->>'site_id','')is not null and not exists(select 1 from public.sites st where st.id=(p_values->>'site_id')::uuid and st.company_id=cid)then raise sqlstate '42501'using message='route_site_company_mismatch';end if;
  if nullif(p_values->>'driver_user_id','')is not null and not exists(select 1 from public.company_members m where m.company_id=cid and m.user_id=(p_values->>'driver_user_id')::uuid and m.employment_ended_at is null)then raise sqlstate '42501'using message='route_driver_company_mismatch';end if;
 end if;
 payload:=p_values||jsonb_build_object('id',target,'company_id',cid,'updated_by',auth.uid(),'updated_at',clock_timestamp());
 if current_snapshot is null then payload:=payload||jsonb_build_object('created_by',auth.uid());end if;
 execute format('select to_jsonb(draft)from jsonb_populate_record(null::%s,$1)draft',relation_name)into typed using payload;
 select jsonb_object_agg(key,typed->key)into typed from jsonb_object_keys(payload)key;
 if p_kind='route'and p_stops is not null then
  for item in select value from jsonb_array_elements(p_stops)loop
   if jsonb_typeof(item)<>'object'or item-array['site_id','address','source_kind','source_id','source_label','latitude','longitude']<>'{}'::jsonb then raise sqlstate '22023'using message='invalid_route_stop_fields';end if;
   if nullif(item->>'site_id','')is not null and not exists(select 1 from public.sites st where st.id=(item->>'site_id')::uuid and st.company_id=cid)then raise sqlstate '42501'using message='stop_site_company_mismatch';end if;
   if nullif(item->>'source_id','')is not null and not(case item->>'source_kind'when'site'then exists(select 1 from public.sites st where st.id=(item->>'source_id')::uuid and st.company_id=cid)when'customer'then exists(select 1 from public.customers c where c.id=(item->>'source_id')::uuid and c.company_id=cid)when'partner'then exists(select 1 from public.partner_companies p where p.id=(item->>'source_id')::uuid and p.company_id=cid)when'parking'then exists(select 1 from public.vehicles v where v.id=(item->>'source_id')::uuid and v.company_id=cid)else false end)then raise sqlstate '42501'using message='route_stop_source_company_mismatch';end if;
   stop_value:=item||jsonb_build_object('id',gen_random_uuid(),'company_id',cid,'route_assignment_id',target,'stop_order',order_value,'created_by',auth.uid(),'updated_by',auth.uid());
   select to_jsonb(draft)into stop_value from jsonb_populate_record(null::public.route_stops,stop_value)draft;
   stop_value:=stop_value-array['created_at','updated_at'];stop_values:=stop_values||jsonb_build_array(stop_value);order_value:=order_value+1;
  end loop;
 end if;
 insert into vehicle_card_private.contexts values(pg_backend_pid(),txid_current(),auth.uid(),sid,cid,p_kind,target,'management',typed,coalesce(current_snapshot->'stops','[]'),stop_values);
 select string_agg(format('%I',key),','order by key),string_agg(format('draft.%I',key),','order by key),string_agg(format('%I=excluded.%I',key,key),','order by key)filter(where key not in('id','company_id','created_by'))into columns_sql,select_sql,updates_sql from jsonb_object_keys(payload)key;
 if current_snapshot is null then
  execute format('insert into %s(%s)select %s from jsonb_populate_record(null::%s,$1)draft',relation_name,columns_sql,select_sql,relation_name)using payload;
 else
  select string_agg(format('%I=draft.%I',key,key),','order by key)into updates_sql from jsonb_object_keys(payload)key where key not in('id','company_id','created_by');
  execute format('update %s target set %s from jsonb_populate_record(null::%s,$1)draft where target.id=$2 and target.company_id=$3',relation_name,updates_sql,relation_name)using payload,target,cid;
 end if;
 if p_kind='route'and p_stops is not null then
  delete from public.route_stops where company_id=cid and route_assignment_id=target;
  for stop_value in select value from jsonb_array_elements(stop_values)loop
   insert into public.route_stops(id,company_id,route_assignment_id,stop_order,site_id,address,source_kind,source_id,source_label,latitude,longitude,created_by,updated_by)
   select d.id,d.company_id,d.route_assignment_id,d.stop_order,d.site_id,d.address,d.source_kind,d.source_id,d.source_label,d.latitude,d.longitude,d.created_by,d.updated_by from jsonb_populate_record(null::public.route_stops,stop_value)d;
  end loop;
 end if;
 after_snapshot:=vehicle_card_private.snapshot(cid,p_kind,target);
 delete from vehicle_card_private.contexts where backend_pid=pg_backend_pid()and transaction_id=txid_current();
 result:=jsonb_build_object('contract_version',2,'company_id',cid,'actor_id',auth.uid(),'kind',p_kind,'record_id',target,'operation_id',p_operation,'snapshot',after_snapshot);
 insert into vehicle_card_private.operations values(cid,auth.uid(),p_operation,sid,p_kind,target,fingerprint,current_snapshot,after_snapshot,result,clock_timestamp());
 return result;
end$$;
create function vehicle_card_private.workspace()returns jsonb language plpgsql volatile security definer set search_path=''as $$
declare ids uuid[];cid uuid;mode text;vehicles jsonb;routes jsonb;begin
 perform vehicle_card_private.require_current();
 select array_agg(m.company_id)into ids from public.company_members m where m.user_id=auth.uid()and m.employment_ended_at is null;
 if cardinality(ids)is distinct from 1 then raise sqlstate '42501'using message='select_one_vehicle_company';end if;cid:=ids[1];
 perform vehicle_card_private.require_access(cid,'view');mode:=private.vehicle_routes_card_access(cid,auth.uid());
 -- Rendered values and their CAS snapshot come from the exact same row/SQL
 -- snapshot. A concurrent editor cannot slip fresh metadata under a stale form.
 select coalesce(jsonb_agg(to_jsonb(v)||jsonb_build_object('_snapshot',jsonb_build_object('record',to_jsonb(v),'stops','[]'::jsonb))order by v.is_active desc,v.display_name,v.id),'[]'::jsonb)into vehicles from public.vehicles v where v.company_id=cid;
 select coalesce(jsonb_agg(to_jsonb(r)||jsonb_build_object('route_stops',stops.decorated,'_snapshot',jsonb_build_object('record',to_jsonb(r),'stops',stops.raw))order by r.is_active desc,r.route_name,r.id),'[]'::jsonb)into routes
 from public.route_assignments r cross join lateral(select coalesce(jsonb_agg(to_jsonb(s)order by s.stop_order,s.id),'[]'::jsonb)raw,coalesce(jsonb_agg(to_jsonb(s)||jsonb_build_object('sites',case when loc.id is null then null else jsonb_build_object('name',loc.name,'address',loc.address,'latitude',loc.latitude,'longitude',loc.longitude)end)order by s.stop_order,s.id),'[]'::jsonb)decorated from public.route_stops s left join public.sites loc on loc.id=s.site_id and loc.company_id=cid where s.company_id=cid and s.route_assignment_id=r.id)stops where r.company_id=cid;
 return jsonb_build_object('contract_version',2,'company_id',cid,'user_id',auth.uid(),'personal_selection',false,'access',mode,'vehicles',vehicles,'routes',routes);
end$$;
revoke all on all functions in schema vehicle_card_private from public,anon,authenticated,service_role;
grant usage on schema vehicle_card_private to authenticated;
grant execute on function vehicle_card_private.save(uuid,text,uuid,jsonb,jsonb,jsonb,uuid)to authenticated;
grant execute on function vehicle_card_private.workspace()to authenticated;
create function public.vehicle_route_management_workspace60()returns jsonb language sql security invoker set search_path=''as $$select vehicle_card_private.workspace()$$;
revoke all on function public.vehicle_route_management_workspace60()from public,anon,service_role;
grant execute on function public.vehicle_route_management_workspace60()to authenticated;
create function public.save_vehicle_route_card60(p_company_id uuid,p_kind text,p_id uuid,p_values jsonb,p_stops jsonb,p_expected_snapshot jsonb,p_operation_id uuid)returns jsonb language sql security invoker set search_path=''as $$select vehicle_card_private.save(p_company_id,p_kind,p_id,p_values,p_stops,p_expected_snapshot,p_operation_id)$$;
revoke all on function public.save_vehicle_route_card60(uuid,text,uuid,jsonb,jsonb,jsonb,uuid)from public,anon,service_role;
grant execute on function public.save_vehicle_route_card60(uuid,text,uuid,jsonb,jsonb,jsonb,uuid)to authenticated;
-- Operational producer/consumer strict-pin rebasing is appended before deploy.
commit;
