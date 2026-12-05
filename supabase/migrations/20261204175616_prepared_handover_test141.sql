do $contracts141$ begin
 if md5(pg_get_functiondef('public.plan_prepared_resource_handover141(text,text)'::regprocedure))<>'e09e52e1303a080e5c36e043bdcf2ff0' then raise exception 'Handover planner changed';end if;
 if md5(pg_get_functiondef('special_partner_private.apply_resource_handover141(uuid,uuid)'::regprocedure))<>'e7626b20b2a93d79e255a47e613cb631' then raise exception 'Receipt contract changed';end if;
 if md5(pg_get_functiondef('public.approve_invitation_final131(uuid)'::regprocedure))<>'562d0301e1dd1f25b22d7bcbffceda42' then raise exception 'Final approval contract changed';end if;
end $contracts141$;

-- Dedicated, reversible verification. Real representative invitations stay untouched.
create table special_partner_private.handover_tests141 (
 id uuid primary key references private.invitation_registrations131(id),
 partner_id uuid not null references special_partner_private.resource_handover_scopes141(partner_id),
 test_user_id uuid not null references auth.users(id), issued_by uuid not null references auth.users(id),
 state text not null default 'issued' check(state in ('issued','applied','finished')),
 created_at timestamptz not null default clock_timestamp(), finished_at timestamptz,
 original_temporary_user_id uuid
);
create unique index handover_tests141_one_user on special_partner_private.handover_tests141(test_user_id) where state<>'finished';
create unique index handover_tests141_one_partner on special_partner_private.handover_tests141(partner_id) where state<>'finished';
create table special_partner_private.handover_test_rows141 (
 invitation_id uuid not null references special_partner_private.handover_tests141(id),
 kind text not null check(kind in ('qualification','document')), row_id uuid primary key,
 catalog_id uuid not null, received_row jsonb not null, received_catalog jsonb not null
);
alter table special_partner_private.handover_tests141 enable row level security;
alter table special_partner_private.handover_test_rows141 enable row level security;
revoke all on special_partner_private.handover_tests141,special_partner_private.handover_test_rows141 from public,anon,authenticated;

create function special_partner_private.test_admin141(p_partner uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform private.require_reauthentication_session();
 if private.account_access_allowed() is not true or not exists(
 select 1 from special_partner_private.resource_handover_scopes141 s join public.company_members m on m.company_id=s.source_company_id
 where s.partner_id=p_partner and m.user_id=auth.uid() and m.role::text in ('owner','admin') and m.employment_ended_at is null)
 then raise sqlstate '42501';end if;
end $$;
revoke all on function special_partner_private.test_admin141(uuid) from public,anon,authenticated;

create function special_partner_private.issue_handover_test141(p_partner uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare r special_partner_private.preparations; u auth.users;t special_partner_private.handover_tests141; result jsonb; code text; iid uuid;
begin
 perform special_partner_private.test_admin141(p_partner);
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 if r.state<>'awaiting_owner' or r.owner_user_id is not null then raise sqlstate '42501';end if;
 select * into strict u from auth.users where phone_confirmed_at is not null and regexp_replace(phone,'[^0-9]','','g')=r.testing_phone
 and deleted_at is null and is_anonymous is not true and (banned_until is null or banned_until<clock_timestamp()) for share;
 perform pg_advisory_xact_lock(hashtextextended('special-partner-user:'||u.id::text,0));
 if exists(select 1 from public.company_members where user_id=u.id or company_id=r.prepared_company_id)
 or exists(select 1 from public.workers where user_id=u.id or (company_id=r.prepared_company_id and user_id is not null))
 or exists(select 1 from public.employee_registration_invites where auth_user_id=u.id)
 or exists(select 1 from public.worker_qualifications where worker_id=r.prepared_worker_id)
 or exists(select 1 from public.worker_document_statuses where worker_id=r.prepared_worker_id)
 then raise sqlstate '42501';end if;
 select * into t from special_partner_private.handover_tests141 where test_user_id=u.id and state<>'finished' for update;
 if found then
  if t.partner_id<>r.partner_id or t.state<>'issued' then raise sqlstate '42501';end if;
  select decrypted_secret into strict code from vault.decrypted_secrets where id=(select secret_id from private.invitation_registrations131 where id=t.id and expires_at>clock_timestamp() and state='pending_registration');
  return jsonb_build_object('id',t.id,'code',code,'company_name',r.company_name,'phone','+'||r.testing_phone);
 end if;
 iid:=gen_random_uuid();
 result:=private.issue_invitation131(iid,'sko',r.source_company_id,auth.uid(),'SKO検証用：'||r.company_name,'+'||r.testing_phone,'owner');
 insert into special_partner_private.handover_tests141(id,partner_id,test_user_id,issued_by,original_temporary_user_id)
 values(iid,r.partner_id,u.id,auth.uid(),r.temporary_user_id);
 return result||jsonb_build_object('company_name',r.company_name);
end $$;
revoke all on function special_partner_private.issue_handover_test141(uuid) from public,anon,authenticated;
create function public.issue_handover_test141(p_partner uuid) returns jsonb language sql security invoker set search_path='' as $$select special_partner_private.issue_handover_test141(p_partner);$$;
grant usage on schema special_partner_private to authenticated;
grant execute on function special_partner_private.issue_handover_test141(uuid) to authenticated;
revoke all on function public.issue_handover_test141(uuid) from public,anon;
grant execute on function public.issue_handover_test141(uuid) to authenticated;

create or replace function public.plan_prepared_resource_handover141(p_code text,p_phone text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare ctx jsonb;i private.invitation_registrations131;r special_partner_private.preparations;
 t special_partner_private.handover_tests141; is_test boolean:=false;
 s special_partner_private.resource_handover_scopes141;j special_partner_private.resource_handover_jobs141;
 snapshot jsonb;item jsonb;v jsonb;catalog jsonb;target_catalog uuid;target_id uuid;
 records jsonb:='[]';files jsonb:='[]';maps jsonb:='{}';catalog_maps jsonb:='{}';catalog_key text;paths text[];path text;new_path text;extension text;
 object_row storage.objects;target_object storage.objects;n integer:=0;kind text;bucket text;
begin
 if auth.role() is distinct from 'service_role' then raise sqlstate '42501';end if;
 ctx:=public.invitation_preparation_context131(p_code,p_phone);
 select * into strict i from private.invitation_registrations131 where id=(ctx->>'id')::uuid for update;
 select * into t from special_partner_private.handover_tests141 where id=i.id and state='issued';
 is_test:=found;
 if i.prepared_partner_id132 is null and not is_test then return jsonb_build_object('required',false);end if;
 select * into strict r from special_partner_private.preparations where partner_id=coalesce(i.prepared_partner_id132,t.partner_id) for update;
 if is_test and (i.prepared_partner_id132 is not null or i.phone<>'+'||r.testing_phone or not exists(select 1 from auth.users u where u.id=t.test_user_id and u.phone_confirmed_at is not null and regexp_replace(u.phone,'[^0-9]','','g')=r.testing_phone and u.deleted_at is null and u.is_anonymous is not true) or (i.recipient_user_id is not null and i.recipient_user_id<>t.test_user_id)) then raise sqlstate '42501';end if;
 select * into s from special_partner_private.resource_handover_scopes141 where partner_id=r.partner_id;
 if not found then return jsonb_build_object('required',false);end if;
 if r.state<>'awaiting_owner' or r.owner_user_id is not null or i.company_id<>r.source_company_id
  or i.phone is distinct from '+'||(case when is_test then r.testing_phone else r.representative_phone end)
  or (r.source_company_id,r.source_worker_id,r.prepared_company_id,r.prepared_worker_id)
   is distinct from(s.source_company_id,s.source_worker_id,s.target_company_id,s.target_worker_id)
  or not exists(select 1 from public.workers w where w.id=s.target_worker_id and w.company_id=s.target_company_id and w.user_id is null and w.status='active')
  then raise sqlstate '42501';end if;
 snapshot:=special_partner_private.resource_source141(r.partner_id);
 select * into j from special_partner_private.resource_handover_jobs141
  where partner_id=r.partner_id and invitation_id=i.id and source_snapshot=snapshot and state in ('copying','ready')
  order by created_at desc limit 1 for update;
 if not found then
  insert into special_partner_private.resource_handover_jobs141(partner_id,invitation_id,source_snapshot)
   values(r.partner_id,i.id,snapshot) returning * into j;
  foreach kind in array array['qualification','document'] loop
   bucket:=case kind when 'qualification' then 'qualification-certificates' else 'worker-documents' end;
   for item in select value from jsonb_array_elements(snapshot->case kind when 'qualification' then 'qualifications' else 'documents' end) loop
    v:=item->'row';catalog:=item->'catalog';target_id:=gen_random_uuid();maps:='{}';
    catalog_key:=kind||':'||(catalog->>'id');
    target_catalog:=coalesce((catalog_maps->>catalog_key)::uuid,gen_random_uuid());
    catalog_maps:=catalog_maps||jsonb_build_object(catalog_key,target_catalog);
    if kind='qualification' then
     paths:=array_remove(array[v->>'attachment_path',v->>'attachment_back_path']||array(select jsonb_array_elements_text(v->'attachment_extra_paths')),null);
    else
     paths:=array_remove(array[v->>'attachment_path']||array(select jsonb_array_elements_text(v->'attachment_paths')),null);
    end if;
    foreach path in array paths loop
     if maps ? path then continue;end if;
     if path not like s.source_company_id::text||'/'||s.source_worker_id::text||'/%'
      or path ~ '(^|/)\.\.(/|$)' or position(E'\\' in path)>0 then raise exception 'Source evidence scope mismatch';end if;
     extension:=substring(lower(path) from '\.(jpg|jpeg|png|pdf|heic|heif)$');
     if extension is null then raise exception 'Unsupported evidence format';end if;
     select * into strict object_row from storage.objects where bucket_id=bucket and name=path;
     if nullif(object_row.metadata->>'eTag','') is null or (object_row.metadata->>'size')::bigint<=0 then raise exception 'Evidence integrity metadata unavailable';end if;
     n:=n+1;if n>256 then raise exception 'Too many evidence objects';end if;
     new_path:=s.target_company_id::text||'/'||s.target_worker_id::text||'/'||
      (case kind when 'qualification' then target_id else target_catalog end)::text||'/'||
      case kind when 'document' then j.id::text||'/' else '' end||j.id::text||'-'||n::text||'.'||extension;
     maps:=maps||jsonb_build_object(path,new_path);
     files:=files||jsonb_build_array(jsonb_build_object('bucket',bucket,'source_path',path,'target_path',new_path,
      'source_id',object_row.id,'source_version',object_row.version,'etag',object_row.metadata->>'eTag','size',object_row.metadata->>'size'));
    end loop;
    v:=v||jsonb_build_object('id',target_id,'company_id',s.target_company_id,'worker_id',s.target_worker_id,
      'attachment_path',case when v->>'attachment_path' is null then null else maps->>(v->>'attachment_path') end);
    if kind='qualification' then
     v:=v||jsonb_build_object('qualification_master_id',target_catalog,
      'attachment_back_path',case when v->>'attachment_back_path' is null then null else maps->>(v->>'attachment_back_path') end,
      'attachment_extra_paths',(select coalesce(jsonb_agg(maps->>x.value order by x.ordinality),'[]') from jsonb_array_elements_text(v->'attachment_extra_paths') with ordinality x(value,ordinality)));
    else
     v:=v||jsonb_build_object('requirement_id',target_catalog,'template_version_id',null,
      'attachment_paths',(select coalesce(jsonb_agg(maps->>x.value order by x.ordinality),'[]') from jsonb_array_elements_text(v->'attachment_paths') with ordinality x(value,ordinality)));
     catalog:=catalog||jsonb_build_object('company_template_id',null);
    end if;
    catalog:=catalog||jsonb_build_object('id',target_catalog,'company_id',s.target_company_id);
    records:=records||jsonb_build_array(jsonb_build_object('kind',kind,'source_id',item->'row'->'id','target_id',target_id,'values',v,'catalog',catalog));
   end loop;
  end loop;
  update special_partner_private.resource_handover_jobs141 set manifest=jsonb_build_object('records',records,'files',files) where id=j.id returning * into j;
 end if;
 -- Resume by checking the original deterministic destinations, never by
 -- overwriting them or minting another object after an uncertain response.
 files:='[]';
 for item in select value from jsonb_array_elements(j.manifest->'files') loop
  select * into target_object from storage.objects where bucket_id=item->>'bucket' and name=item->>'target_path';
  if found and (target_object.metadata->>'eTag' is distinct from item->>'etag' or target_object.metadata->>'size' is distinct from item->>'size') then raise exception 'Destination evidence differs';end if;
  files:=files||jsonb_build_array(item||jsonb_build_object('copy_needed',not found));
 end loop;
 return jsonb_build_object('required',true,'invitation_id',i.id,'job_id',j.id,
  'source_company_id',s.source_company_id,'source_worker_id',s.source_worker_id,
  'target_company_id',s.target_company_id,'target_worker_id',s.target_worker_id,'files',files);
end $$;
revoke all on function public.plan_prepared_resource_handover141(text,text) from public,anon,authenticated;
grant execute on function public.plan_prepared_resource_handover141(text,text) to service_role;


create or replace function special_partner_private.apply_resource_handover141(p_partner uuid,p_actor uuid) returns void
language plpgsql security definer set search_path='' as $$
declare r special_partner_private.preparations;s special_partner_private.resource_handover_scopes141;
 j special_partner_private.resource_handover_jobs141;item jsonb;f jsonb;src storage.objects;dst storage.objects;
 q public.worker_qualifications;d public.worker_document_statuses;m public.qualification_master;req public.document_requirements;
 h special_partner_private.history_workers;source_entry_row record;cutoff date;
begin
 select * into s from special_partner_private.resource_handover_scopes141 where partner_id=p_partner;
 if not found then return;end if;
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 if r.state<>'claimed' or r.owner_user_id is distinct from p_actor
  or (r.source_company_id,r.source_worker_id,r.prepared_company_id,r.prepared_worker_id)
   is distinct from(s.source_company_id,s.source_worker_id,s.target_company_id,s.target_worker_id)
  or not exists(select 1 from public.company_members cm where cm.company_id=s.target_company_id and cm.user_id=p_actor and cm.role::text='owner' and cm.employment_ended_at is null)
  or not exists(select 1 from public.workers w where w.company_id=s.target_company_id and w.id=s.target_worker_id and w.user_id=p_actor and w.status='active')
  then raise sqlstate '42501';end if;
 select * into j from special_partner_private.resource_handover_jobs141 where partner_id=p_partner and state='applied' and not exists(select 1 from special_partner_private.handover_tests141 t where t.id=invitation_id) for update;
 if found then
  if j.applied_to_user is distinct from p_actor then raise sqlstate '42501';end if;
  return; -- Repeated approval never overwrites later legitimate edits.
 end if;
 select * into strict j from special_partner_private.resource_handover_jobs141
  where partner_id=p_partner and state='ready' and not exists(select 1 from special_partner_private.handover_tests141 t where t.id=invitation_id) and source_snapshot=special_partner_private.resource_source141(p_partner)
  order by created_at desc limit 1 for update;
 if not exists(select 1 from private.invitation_registrations131 i where i.id=j.invitation_id and i.prepared_partner_id132=p_partner and i.state='approved' and i.recipient_user_id=p_actor) then raise sqlstate '42501';end if;
 -- Do not merge with somebody else's records or silently replace a competing
 -- registration. Both companies and their original histories keep their IDs.
 if exists(select 1 from public.worker_qualifications where worker_id=s.target_worker_id)
  or exists(select 1 from public.worker_document_statuses where worker_id=s.target_worker_id) then
  raise exception 'Target evidence needs explicit reconciliation';end if;
 for f in select value from jsonb_array_elements(j.manifest->'files') loop
  select * into strict src from storage.objects where id=(f->>'source_id')::uuid and bucket_id=f->>'bucket' and name=f->>'source_path';
  select * into strict dst from storage.objects where bucket_id=f->>'bucket' and name=f->>'target_path';
  if src.version is distinct from f->>'source_version' or src.metadata->>'eTag' is distinct from f->>'etag'
   or src.metadata->>'size' is distinct from f->>'size' or dst.metadata->>'eTag' is distinct from f->>'etag'
   or dst.metadata->>'size' is distinct from f->>'size' then raise exception 'Evidence changed before receipt';end if;
 end loop;
 for item in select value from jsonb_array_elements(j.manifest->'records') loop
  if item->>'kind'='qualification' then
   m:=jsonb_populate_record(null::public.qualification_master,item->'catalog');
   q:=jsonb_populate_record(null::public.worker_qualifications,item->'values');
   if (m.company_id,q.company_id,q.worker_id,q.qualification_master_id)
    is distinct from(s.target_company_id,s.target_company_id,s.target_worker_id,m.id) then raise sqlstate '42501';end if;
   insert into public.qualification_master select m.* on conflict(id) do nothing;
   if (select to_jsonb(x) from public.qualification_master x where x.id=m.id) is distinct from to_jsonb(m) then raise exception 'Qualification catalog changed';end if;
   insert into public.worker_qualifications select q.*;
  elsif item->>'kind'='document' and s.include_documents then
   req:=jsonb_populate_record(null::public.document_requirements,item->'catalog');
   d:=jsonb_populate_record(null::public.worker_document_statuses,item->'values');
   if (req.company_id,d.company_id,d.worker_id,d.requirement_id)
    is distinct from(s.target_company_id,s.target_company_id,s.target_worker_id,req.id) then raise sqlstate '42501';end if;
   insert into public.document_requirements select req.* on conflict(id) do nothing;
   if (select to_jsonb(x) from public.document_requirements x where x.id=req.id) is distinct from to_jsonb(req) then raise exception 'Document catalog changed';end if;
   insert into special_partner_private.resource_handover_context141(transaction_id,backend_pid,actor_id,target_id,expected_row)
    values(txid_current(),pg_backend_pid(),auth.uid(),d.id,to_jsonb(d));
   insert into public.worker_document_statuses select d.*;
   delete from special_partner_private.resource_handover_context141 where target_id=d.id;
  else raise exception 'Unknown evidence kind';end if;
 end loop;
 select * into strict h from special_partner_private.history_workers where source_worker_id=s.source_worker_id for update;
 cutoff:=(r.claimed_at at time zone 'Asia/Tokyo')::date;
 if cutoff is null or cutoff<h.starts_on or not h.enabled
  or (h.source_company_id,h.partner_id,h.target_company_id,h.target_worker_id)
   is distinct from(s.source_company_id,s.partner_id,s.target_company_id,s.target_worker_id) then raise exception 'History receipt binding changed';end if;
 update special_partner_private.history_workers set ends_on=cutoff where source_worker_id=s.source_worker_id;
 for source_entry_row in select id from public.attendance_entries where company_id=s.source_company_id and worker_id=s.source_worker_id and work_date between h.starts_on and cutoff order by work_date,id loop
  perform special_partner_private.sync_history_entry(source_entry_row.id);
 end loop;
 if exists(select 1 from public.attendance_entries a left join special_partner_private.history_entries e on e.source_entry_id=a.id
  where a.company_id=s.source_company_id and a.worker_id=s.source_worker_id and a.work_date between h.starts_on and cutoff and e.source_entry_id is null) then
  raise exception 'History handover is incomplete';end if;
 update special_partner_private.resource_handover_jobs141 set state='applied',applied_at=clock_timestamp(),applied_to_user=p_actor,applied_by=auth.uid() where id=j.id;
end $$;
revoke all on function special_partner_private.apply_resource_handover141(uuid,uuid) from public,anon,authenticated;

create or replace function special_partner_private.apply_test_handover141(p_partner uuid,p_actor uuid) returns void
language plpgsql security definer set search_path='' as $$
declare r special_partner_private.preparations;s special_partner_private.resource_handover_scopes141;
 j special_partner_private.resource_handover_jobs141;item jsonb;f jsonb;src storage.objects;dst storage.objects;
 q public.worker_qualifications;d public.worker_document_statuses;m public.qualification_master;req public.document_requirements;
 h special_partner_private.history_workers;source_entry_row record;cutoff date;
begin
 select * into s from special_partner_private.resource_handover_scopes141 where partner_id=p_partner;
 if not found then return;end if;
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 if r.state<>'testing' or r.temporary_user_id is distinct from p_actor
  or (r.source_company_id,r.source_worker_id,r.prepared_company_id,r.prepared_worker_id)
   is distinct from(s.source_company_id,s.source_worker_id,s.target_company_id,s.target_worker_id)
  or not exists(select 1 from public.company_members cm where cm.company_id=s.target_company_id and cm.user_id=p_actor and cm.role::text='owner' and cm.employment_ended_at is null)
  or not exists(select 1 from public.workers w where w.company_id=s.target_company_id and w.id=s.target_worker_id and w.user_id=p_actor and w.status='active')
  then raise sqlstate '42501';end if;
 select * into j from special_partner_private.resource_handover_jobs141 where partner_id=p_partner and state='applied' and exists(select 1 from special_partner_private.handover_tests141 t where t.id=invitation_id and t.partner_id=p_partner and t.test_user_id=p_actor and t.state in ('issued','applied')) for update;
 if found then
  if j.applied_to_user is distinct from p_actor then raise sqlstate '42501';end if;
  return; -- Repeated approval never overwrites later legitimate edits.
 end if;
 select * into strict j from special_partner_private.resource_handover_jobs141
  where partner_id=p_partner and state='ready' and exists(select 1 from special_partner_private.handover_tests141 t where t.id=invitation_id and t.partner_id=p_partner and t.test_user_id=p_actor and t.state in ('issued','applied')) and source_snapshot=special_partner_private.resource_source141(p_partner)
  order by created_at desc limit 1 for update;
 if not exists(select 1 from private.invitation_registrations131 i where i.id=j.invitation_id and exists(select 1 from special_partner_private.handover_tests141 t where t.id=i.id and t.partner_id=p_partner and t.test_user_id=p_actor and t.state='issued') and i.state='approved' and i.recipient_user_id=p_actor) then raise sqlstate '42501';end if;
 -- Do not merge with somebody else's records or silently replace a competing
 -- registration. Both companies and their original histories keep their IDs.
 if exists(select 1 from public.worker_qualifications where worker_id=s.target_worker_id)
  or exists(select 1 from public.worker_document_statuses where worker_id=s.target_worker_id) then
  raise exception 'Target evidence needs explicit reconciliation';end if;
 for f in select value from jsonb_array_elements(j.manifest->'files') loop
  select * into strict src from storage.objects where id=(f->>'source_id')::uuid and bucket_id=f->>'bucket' and name=f->>'source_path';
  select * into strict dst from storage.objects where bucket_id=f->>'bucket' and name=f->>'target_path';
  if src.version is distinct from f->>'source_version' or src.metadata->>'eTag' is distinct from f->>'etag'
   or src.metadata->>'size' is distinct from f->>'size' or dst.metadata->>'eTag' is distinct from f->>'etag'
   or dst.metadata->>'size' is distinct from f->>'size' then raise exception 'Evidence changed before receipt';end if;
 end loop;
 for item in select value from jsonb_array_elements(j.manifest->'records') loop
  if item->>'kind'='qualification' then
   m:=jsonb_populate_record(null::public.qualification_master,item->'catalog');
   q:=jsonb_populate_record(null::public.worker_qualifications,item->'values');
   if (m.company_id,q.company_id,q.worker_id,q.qualification_master_id)
    is distinct from(s.target_company_id,s.target_company_id,s.target_worker_id,m.id) then raise sqlstate '42501';end if;
   insert into public.qualification_master select m.* on conflict(id) do nothing;
   if (select to_jsonb(x) from public.qualification_master x where x.id=m.id) is distinct from to_jsonb(m) then raise exception 'Qualification catalog changed';end if;
   insert into public.worker_qualifications select q.*;
   insert into special_partner_private.handover_test_rows141 select j.invitation_id,'qualification',q.id,m.id,to_jsonb(x),to_jsonb(y) from public.worker_qualifications x join public.qualification_master y on y.id=x.qualification_master_id where x.id=q.id;
  elsif item->>'kind'='document' and s.include_documents then
   req:=jsonb_populate_record(null::public.document_requirements,item->'catalog');
   d:=jsonb_populate_record(null::public.worker_document_statuses,item->'values');
   if (req.company_id,d.company_id,d.worker_id,d.requirement_id)
    is distinct from(s.target_company_id,s.target_company_id,s.target_worker_id,req.id) then raise sqlstate '42501';end if;
   insert into public.document_requirements select req.* on conflict(id) do nothing;
   if (select to_jsonb(x) from public.document_requirements x where x.id=req.id) is distinct from to_jsonb(req) then raise exception 'Document catalog changed';end if;
   insert into special_partner_private.resource_handover_context141(transaction_id,backend_pid,actor_id,target_id,expected_row)
    values(txid_current(),pg_backend_pid(),auth.uid(),d.id,to_jsonb(d));
   insert into public.worker_document_statuses select d.*;
   insert into special_partner_private.handover_test_rows141 select j.invitation_id,'document',d.id,req.id,to_jsonb(x),to_jsonb(y) from public.worker_document_statuses x join public.document_requirements y on y.id=x.requirement_id where x.id=d.id;
   delete from special_partner_private.resource_handover_context141 where target_id=d.id;
  else raise exception 'Unknown evidence kind';end if;
 end loop;
 update special_partner_private.resource_handover_jobs141 set state='applied',applied_at=clock_timestamp(),applied_to_user=p_actor,applied_by=auth.uid() where id=j.id;
 update special_partner_private.handover_tests141 set state='applied' where id=j.invitation_id;
end $$;
revoke all on function special_partner_private.apply_test_handover141(uuid,uuid) from public,anon,authenticated;

create function special_partner_private.approve_handover_test141(p_id uuid) returns void
language plpgsql security definer set search_path='' as $$
declare t special_partner_private.handover_tests141;i private.invitation_registrations131;r special_partner_private.preparations;u auth.users;
begin
 select * into strict t from special_partner_private.handover_tests141 where id=p_id for update;
 perform special_partner_private.test_admin141(t.partner_id);
 select * into strict i from private.invitation_registrations131 where id=t.id for update;
 select * into strict r from special_partner_private.preparations where partner_id=t.partner_id for update;
 if i.state<>'approved' or i.recipient_user_id is distinct from t.test_user_id or i.phone is distinct from '+'||r.testing_phone or i.company_id<>r.source_company_id or private.invitation_reviewer131(i,true) is not true then raise sqlstate '42501';end if;
 if t.state='applied' and r.state='testing' and r.temporary_user_id=t.test_user_id then return;end if;
 if t.state<>'issued' or r.state<>'awaiting_owner' or r.owner_user_id is not null then raise sqlstate '42501';end if;
 perform pg_advisory_xact_lock(hashtextextended('special-partner-user:'||t.test_user_id::text,0));
 select * into strict u from auth.users where id=t.test_user_id for share;
 if u.deleted_at is not null or u.is_anonymous is true or u.phone_confirmed_at is null or regexp_replace(u.phone,'[^0-9]','','g')<>r.testing_phone or (u.banned_until is not null and u.banned_until>clock_timestamp())
 or exists(select 1 from public.company_members where user_id=u.id or company_id=r.prepared_company_id)
 or exists(select 1 from public.workers where user_id=u.id or (company_id=r.prepared_company_id and user_id is not null))
 then raise sqlstate '42501';end if;
 insert into public.company_members(company_id,user_id,role) values(r.prepared_company_id,u.id,'owner');
 insert into public.company_approval_assignees(company_id,user_id,created_by) values(r.prepared_company_id,u.id,auth.uid());
 update public.workers set user_id=u.id where id=r.prepared_worker_id and company_id=r.prepared_company_id and user_id is null;
 if not found then raise sqlstate '42501';end if;
 update special_partner_private.preparations set state='testing',temporary_user_id=u.id,revision=revision+1 where partner_id=r.partner_id;
 perform special_partner_private.initialize_received_profile(r.partner_id,u.id);
 perform special_partner_private.apply_test_handover141(r.partner_id,u.id);
 insert into special_partner_private.events(partner_id,revision,action,actor_id,channel) select partner_id,revision,'test_invitation_approval141',auth.uid(),'authenticated' from special_partner_private.preparations where partner_id=r.partner_id;
end $$;
revoke all on function special_partner_private.approve_handover_test141(uuid) from public,anon,authenticated;

create or replace function public.approve_invitation_final131(p_invitation_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 result:=public.approve_invitation_final131_base132(p_invitation_id);
 if exists(select 1 from private.invitation_registrations131 where id=p_invitation_id and prepared_partner_id132 is not null) then perform private.claim_prepared_invitation132(p_invitation_id);end if;
 if exists(select 1 from special_partner_private.handover_tests141 where id=p_invitation_id) then perform special_partner_private.approve_handover_test141(p_invitation_id);end if;
 return result;
end $$;
revoke all on function public.approve_invitation_final131(uuid) from public,anon;
grant execute on function public.approve_invitation_final131(uuid) to authenticated;

create function special_partner_private.finish_handover_test141(p_partner uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare r special_partner_private.preparations;t special_partner_private.handover_tests141;receipt_row special_partner_private.handover_test_rows141;current_row jsonb;catalog_snapshot jsonb;
begin
 perform special_partner_private.test_admin141(p_partner);
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 select * into strict t from special_partner_private.handover_tests141 where partner_id=p_partner and state='applied' for update;
 if r.state<>'testing' or r.owner_user_id is not null or r.temporary_user_id is distinct from t.test_user_id then raise sqlstate '42501';end if;
 perform pg_advisory_xact_lock(hashtextextended('special-partner-user:'||t.test_user_id::text,0));
 if exists(select 1 from public.company_members where user_id=t.test_user_id and company_id<>r.prepared_company_id)
 or exists(select 1 from public.worker_qualifications q where q.worker_id=r.prepared_worker_id and not exists(select 1 from special_partner_private.handover_test_rows141 x where x.invitation_id=t.id and x.row_id=q.id))
 or exists(select 1 from public.worker_document_statuses d where d.worker_id=r.prepared_worker_id and not exists(select 1 from special_partner_private.handover_test_rows141 x where x.invitation_id=t.id and x.row_id=d.id)) then raise exception 'Test records changed; review before cleanup';end if;
 for receipt_row in select * from special_partner_private.handover_test_rows141 where invitation_id=t.id loop
  if receipt_row.kind='qualification' then
   select to_jsonb(q),to_jsonb(m) into current_row,catalog_snapshot from public.worker_qualifications q join public.qualification_master m on m.id=q.qualification_master_id where q.id=receipt_row.row_id and q.company_id=r.prepared_company_id and q.worker_id=r.prepared_worker_id for update of q,m;
  else
   select to_jsonb(d),to_jsonb(m) into current_row,catalog_snapshot from public.worker_document_statuses d join public.document_requirements m on m.id=d.requirement_id where d.id=receipt_row.row_id and d.company_id=r.prepared_company_id and d.worker_id=r.prepared_worker_id for update of d,m;
  end if;
  if current_row is distinct from receipt_row.received_row or catalog_snapshot is distinct from receipt_row.received_catalog then raise exception 'Test evidence changed; cleanup refused';end if;
 end loop;
 -- Remove only the exact, unchanged test receipts; source evidence and original invitations are untouched.
 delete from public.worker_qualifications q using special_partner_private.handover_test_rows141 x where x.invitation_id=t.id and x.kind='qualification' and q.id=x.row_id;
 delete from public.worker_document_statuses d using special_partner_private.handover_test_rows141 x where x.invitation_id=t.id and x.kind='document' and d.id=x.row_id;
 delete from public.qualification_master m where m.id in(select catalog_id from special_partner_private.handover_test_rows141 where invitation_id=t.id and kind='qualification') and not exists(select 1 from public.worker_qualifications q where q.qualification_master_id=m.id);
 delete from public.document_requirements m where m.id in(select catalog_id from special_partner_private.handover_test_rows141 where invitation_id=t.id and kind='document') and not exists(select 1 from public.worker_document_statuses d where d.requirement_id=m.id);
 delete from public.communication_group_members m using public.communication_groups g where m.group_id=g.id and m.user_id=t.test_user_id and g.company_id=r.prepared_company_id;
 delete from public.member_feature_permissions where company_id=r.prepared_company_id and user_id=t.test_user_id;
 delete from public.company_approval_assignees where company_id=r.prepared_company_id and user_id=t.test_user_id;
 delete from public.company_members where company_id=r.prepared_company_id and user_id=t.test_user_id;
 update public.workers set user_id=null where id=r.prepared_worker_id and user_id=t.test_user_id;
 update special_partner_private.preparations set state='awaiting_owner',temporary_user_id=t.original_temporary_user_id,revision=revision+1 where partner_id=p_partner;
 update special_partner_private.handover_tests141 set state='finished',finished_at=clock_timestamp() where id=t.id;
 insert into special_partner_private.events(partner_id,revision,action,actor_id,channel) select partner_id,revision,'test_invitation_finished141',auth.uid(),'authenticated' from special_partner_private.preparations where partner_id=p_partner;
 return jsonb_build_object('state','awaiting_owner','company_id',r.prepared_company_id);
end $$;
revoke all on function special_partner_private.finish_handover_test141(uuid) from public,anon,authenticated;
create function public.finish_handover_test141(p_partner uuid) returns jsonb language sql security invoker set search_path='' as $$select special_partner_private.finish_handover_test141(p_partner);$$;
revoke all on function public.finish_handover_test141(uuid) from public,anon;
grant execute on function public.finish_handover_test141(uuid),special_partner_private.finish_handover_test141(uuid) to authenticated;


create function special_partner_private.handover_test_status141() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or private.account_access_allowed() is not true then raise sqlstate '42501';end if;
 return (select coalesce(jsonb_agg(t.partner_id),'[]'::jsonb) from special_partner_private.handover_tests141 t
 join special_partner_private.resource_handover_scopes141 s on s.partner_id=t.partner_id
 where t.state='applied' and exists(select 1 from public.company_members m where m.company_id=s.source_company_id and m.user_id=auth.uid() and m.role::text in ('owner','admin') and m.employment_ended_at is null));
end $$;
revoke all on function special_partner_private.handover_test_status141() from public,anon,authenticated;
create function public.handover_test_status141() returns jsonb language sql stable security invoker set search_path='' as $$select special_partner_private.handover_test_status141();$$;
revoke all on function public.handover_test_status141() from public,anon;
grant execute on function public.handover_test_status141(),special_partner_private.handover_test_status141() to authenticated;
