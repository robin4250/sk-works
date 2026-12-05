-- PINNED CONTRACT GUARDS141
do $upstream141$ begin
if md5(pg_get_functiondef('special_partner_private.initialize_received_profile(uuid,uuid)'::regprocedure))<>'6883207ae1048b27b45a30a71f149279' then raise exception 'Upstream handover contract changed: special_partner_private.initialize_received_profile(uuid,uuid)';end if;
if md5(pg_get_functiondef('private.guard_worker_document_self_write138()'::regprocedure))<>'b5f4bf5718202d8c2d8bf7e499ff4689' then raise exception 'Upstream handover contract changed: private.guard_worker_document_self_write138()';end if;
end $upstream141$;
-- END PINNED CONTRACT GUARDS141
-- Explicit receipt-time handover for the three existing prepared companies.
-- Source evidence is never changed. Server Storage copies are verified before
-- records are attached, using the target's normal paths and existing RLS.
create table special_partner_private.resource_handover_scopes141 (
 partner_id uuid primary key references special_partner_private.preparations(partner_id),
 source_company_id uuid not null, source_worker_id uuid not null,
 target_company_id uuid not null unique, target_worker_id uuid not null unique,
 include_documents boolean not null default false,
 authorized_reason text not null,
 authorized_at timestamptz not null default clock_timestamp(),
 check(source_company_id<>target_company_id)
);
create table special_partner_private.resource_handover_jobs141 (
 id uuid primary key default gen_random_uuid(),
 partner_id uuid not null references special_partner_private.resource_handover_scopes141(partner_id),
 invitation_id uuid not null,
 source_snapshot jsonb not null,
 manifest jsonb not null default '{"records":[],"files":[]}',
 state text not null default 'copying' check(state in ('copying','ready','applied')),
 created_at timestamptz not null default clock_timestamp(),
 applied_at timestamptz,
 applied_to_user uuid references auth.users(id),
 applied_by uuid references auth.users(id)
);
create index resource_handover_jobs141_partner on special_partner_private.resource_handover_jobs141(partner_id,created_at desc);
create table special_partner_private.resource_handover_context141 (
 transaction_id bigint not null, backend_pid integer not null, actor_id uuid,
 target_id uuid primary key, expected_row jsonb not null
);
alter table special_partner_private.resource_handover_scopes141 enable row level security;
alter table special_partner_private.resource_handover_jobs141 enable row level security;
alter table special_partner_private.resource_handover_context141 enable row level security;
revoke all on special_partner_private.resource_handover_scopes141,
 special_partner_private.resource_handover_jobs141,
 special_partner_private.resource_handover_context141 from public,anon,authenticated;

-- This configuration records the user's express authorization for these
-- three preparations only; new companies never inherit submitted documents
-- simply because their representative changes company.
do $consent$
declare n integer;
begin
 insert into special_partner_private.resource_handover_scopes141
 (partner_id,source_company_id,source_worker_id,target_company_id,target_worker_id,include_documents,authorized_reason)
 select p.partner_id,p.source_company_id,p.source_worker_id,p.prepared_company_id,p.prepared_worker_id,true,
  '2026-12-05: explicit owner instruction to preserve qualifications and submitted documents for these three prepared companies'
 from special_partner_private.preparations p
 join public.workers s on s.id=p.source_worker_id and s.company_id=p.source_company_id
 join public.workers t on t.id=p.prepared_worker_id and t.company_id=p.prepared_company_id and t.user_id is null
 where p.company_name in ('長谷川興業','アテフ（個人事業）','小野寺架設')
  and p.state='awaiting_owner' and p.owner_user_id is null;
 get diagnostics n=row_count;
 if n<>3 then raise exception 'Exactly three unclaimed, verified preparations are required';end if;
end $consent$;

create function special_partner_private.resource_source141(p_partner uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select jsonb_build_object(
  'qualifications',coalesce((select jsonb_agg(jsonb_build_object('row',to_jsonb(q),'catalog',to_jsonb(m)) order by q.id)
   from public.worker_qualifications q join public.qualification_master m on m.id=q.qualification_master_id and m.company_id=q.company_id
   where q.company_id=s.source_company_id and q.worker_id=s.source_worker_id),'[]'::jsonb),
  'documents',case when s.include_documents then coalesce((select jsonb_agg(jsonb_build_object('row',to_jsonb(d),'catalog',to_jsonb(r)) order by d.id)
   from public.worker_document_statuses d join public.document_requirements r on r.id=d.requirement_id and r.company_id=d.company_id
   where d.company_id=s.source_company_id and d.worker_id=s.source_worker_id),'[]'::jsonb) else '[]'::jsonb end)
 from special_partner_private.resource_handover_scopes141 s where s.partner_id=p_partner;
$$;
revoke all on function special_partner_private.resource_source141(uuid) from public,anon,authenticated;

-- Only an exact private insert context may preserve already-reviewed facts
-- during final company approval. This is not a user-settable session flag.
create function private.resource_handover_document_context141(p_row jsonb) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from special_partner_private.resource_handover_context141 c
 where c.transaction_id=txid_current() and c.backend_pid=pg_backend_pid()
  and c.actor_id is not distinct from auth.uid()
  and c.target_id=(p_row->>'id')::uuid and c.expected_row=p_row);
$$;
revoke all on function private.resource_handover_document_context141(jsonb) from public,anon,authenticated;

create function public.plan_prepared_resource_handover141(p_code text,p_phone text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare ctx jsonb;i private.invitation_registrations131;r special_partner_private.preparations;
 s special_partner_private.resource_handover_scopes141;j special_partner_private.resource_handover_jobs141;
 snapshot jsonb;item jsonb;v jsonb;catalog jsonb;target_catalog uuid;target_id uuid;
 records jsonb:='[]';files jsonb:='[]';maps jsonb:='{}';catalog_maps jsonb:='{}';catalog_key text;paths text[];path text;new_path text;extension text;
 object_row storage.objects;target_object storage.objects;n integer:=0;kind text;bucket text;
begin
 if auth.role() is distinct from 'service_role' then raise sqlstate '42501';end if;
 ctx:=public.invitation_preparation_context131(p_code,p_phone);
 select * into strict i from private.invitation_registrations131 where id=(ctx->>'id')::uuid for update;
 if i.prepared_partner_id132 is null then return jsonb_build_object('required',false);end if;
 select * into strict r from special_partner_private.preparations where partner_id=i.prepared_partner_id132 for update;
 select * into s from special_partner_private.resource_handover_scopes141 where partner_id=r.partner_id;
 if not found then return jsonb_build_object('required',false);end if;
 if r.state<>'awaiting_owner' or r.owner_user_id is not null or i.company_id<>r.source_company_id
  or i.phone is distinct from '+'||r.representative_phone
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

create function public.verify_prepared_resource_handover141(p_code text,p_phone text,p_job_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare ctx jsonb;j special_partner_private.resource_handover_jobs141;f jsonb;src storage.objects;dst storage.objects;
begin
 if auth.role() is distinct from 'service_role' then raise sqlstate '42501';end if;
 ctx:=public.invitation_preparation_context131(p_code,p_phone);
 select * into strict j from special_partner_private.resource_handover_jobs141 where id=p_job_id and invitation_id=(ctx->>'id')::uuid for update;
 if j.state not in ('copying','ready') or j.source_snapshot is distinct from special_partner_private.resource_source141(j.partner_id) then raise exception 'Source evidence changed';end if;
 for f in select value from jsonb_array_elements(j.manifest->'files') loop
  select * into strict src from storage.objects where id=(f->>'source_id')::uuid and bucket_id=f->>'bucket' and name=f->>'source_path';
  select * into strict dst from storage.objects where bucket_id=f->>'bucket' and name=f->>'target_path';
  if src.version is distinct from f->>'source_version' or src.metadata->>'eTag' is distinct from f->>'etag'
   or src.metadata->>'size' is distinct from f->>'size' or dst.metadata->>'eTag' is distinct from f->>'etag'
   or dst.metadata->>'size' is distinct from f->>'size' then raise exception 'Evidence copy integrity mismatch';end if;
 end loop;
 update special_partner_private.resource_handover_jobs141 set state='ready' where id=j.id;
 return jsonb_build_object('ready',true,'job_id',j.id,'invitation_id',j.invitation_id);
end $$;
revoke all on function public.verify_prepared_resource_handover141(text,text,uuid) from public,anon,authenticated;
grant execute on function public.verify_prepared_resource_handover141(text,text,uuid) to service_role;

-- The historical projection remains bounded: its end is extended only inside
-- the exact representative's final receipt transaction, to that JST work day.
alter table special_partner_private.history_workers drop constraint history_workers_check1;
alter table special_partner_private.history_workers add constraint history_workers_receipt_range141
 check(starts_on=date '2026-10-01' and ends_on>=starts_on);

create function special_partner_private.apply_resource_handover141(p_partner uuid,p_actor uuid) returns void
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
 select * into j from special_partner_private.resource_handover_jobs141 where partner_id=p_partner and state='applied' for update;
 if found then
  if j.applied_to_user is distinct from p_actor then raise sqlstate '42501';end if;
  return; -- Repeated approval never overwrites later legitimate edits.
 end if;
 select * into strict j from special_partner_private.resource_handover_jobs141
  where partner_id=p_partner and state='ready' and source_snapshot=special_partner_private.resource_source141(p_partner)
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
-- GENERATED RECEIPT HOOKS141
CREATE OR REPLACE FUNCTION private.guard_worker_document_self_write138()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare actor uuid := auth.uid(); managed boolean;
begin
 if tg_op='INSERT' and private.resource_handover_document_context141(to_jsonb(new)) then return new;end if;
 if auth.role() is distinct from 'authenticated' then return new; end if;
 if actor is null or private.account_access_allowed() is not true then
  raise exception 'Document authentication required' using errcode='42501';
 end if;
 managed := private.has_company_feature(new.company_id,'can_manage_people')
  or exists(select 1 from public.company_members m
    where m.company_id=new.company_id and m.user_id=actor
      and m.employment_ended_at is null
      and m.role::text in ('owner','admin','manager'));
 if managed then return new; end if;
 if not exists(select 1 from public.workers w
   join public.company_members m on m.company_id=w.company_id and m.user_id=actor
   where w.id=new.worker_id and w.company_id=new.company_id and w.user_id=actor
    and m.employment_ended_at is null) then
  raise exception 'Own document submission required' using errcode='42501';
 end if;
 if tg_op='UPDATE' then
  if new.id is distinct from old.id or new.company_id is distinct from old.company_id
   or new.worker_id is distinct from old.worker_id
   or new.requirement_id is distinct from old.requirement_id
   or new.created_at is distinct from old.created_at
   or new.template_version_id is distinct from old.template_version_id then
   raise exception 'Document identity is immutable' using errcode='42501';
  end if;
  if (new.original_verified is true and old.original_verified is not true)
   or (new.status::text='verified' and old.status::text is distinct from 'verified') then
   raise exception 'Document verification requires a reviewer' using errcode='42501';
  end if;
  if not (coalesce(old.attachment_paths,'{}'::text[]) <@ coalesce(new.attachment_paths,'{}'::text[]))
   or (old.attachment_path is not null
     and not (old.attachment_path=any(coalesce(new.attachment_paths,'{}'::text[])))) then
   raise exception 'Existing document photos require a reviewer to remove' using errcode='42501';
  end if;
  if new.attachment_path is distinct from old.attachment_path
   or new.attachment_paths is distinct from old.attachment_paths
   or new.expires_at is distinct from old.expires_at
   or new.notes is distinct from old.notes then
   if new.original_verified is true or new.status::text is distinct from 'submitted' then
    raise exception 'Changed evidence requires a fresh review' using errcode='42501';
   end if;
  end if;
 elsif new.original_verified is true or new.status::text='verified'
  or new.template_version_id is not null then
  raise exception 'Document verification requires a reviewer' using errcode='42501';
 end if;
 -- Do not trust a caller-supplied reviewer identity or timestamp.
 new.updated_by := actor;
 new.updated_at := clock_timestamp();
 return new;
end
$function$;
CREATE OR REPLACE FUNCTION special_partner_private.initialize_received_profile(p_partner uuid, p_actor uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r special_partner_private.preparations%rowtype; u auth.users%rowtype; label text;
begin
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 if not ((r.state='testing' and r.temporary_user_id=p_actor) or (r.state='claimed' and r.owner_user_id=p_actor)) then
  raise sqlstate '42501' using message='Company receipt required';
 end if;
 select * into strict u from auth.users where id=p_actor;
 if u.phone_confirmed_at is null or u.deleted_at is not null or u.is_anonymous
 or regexp_replace(coalesce(u.phone,''),'[^0-9]','','g') <>
   (case when r.state='testing' then r.testing_phone else r.representative_phone end)
 or not exists(select 1 from public.company_members where company_id=r.prepared_company_id and user_id=p_actor and role::text='owner' and employment_ended_at is null)
 or not exists(select 1 from public.workers where id=r.prepared_worker_id and company_id=r.prepared_company_id and user_id=p_actor)
 or not exists(select 1 from public.companies where id=r.prepared_company_id and name=r.company_name) then
  raise sqlstate '42501' using message='Verified received company required';
 end if;
 label:=case when r.state='testing' then 'SKO検証用管理者（末尾0001）' else r.representative_name end;
 insert into public.user_profiles(user_id,display_name,phone,updated_at)
 values(p_actor,label,u.phone,clock_timestamp())
 on conflict(user_id) do update set
  display_name=coalesce(nullif(trim(public.user_profiles.display_name),''),excluded.display_name),
  phone=coalesce(nullif(trim(public.user_profiles.phone),''),excluded.phone),
  updated_at=clock_timestamp();
 -- The minimal company information has already been prepared and accepted.
 -- Document, qualification and employee review steps remain untouched.
 update public.company_initial_setup_progress set company_profile_completed=true,
  personal_profile_completed=true,updated_at=clock_timestamp()
 where company_id=r.prepared_company_id;
 if not found then raise sqlstate 'PT409' using message='Prepared setup record missing'; end if;
 if r.state='claimed' then
  perform special_partner_private.apply_resource_handover141(p_partner,p_actor);
 end if;
end $function$;
