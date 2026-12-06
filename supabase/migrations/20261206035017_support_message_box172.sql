-- Per-company, per-sub-ID message boxes. No existing notes, cards or grants change.
create table private.support_message_boxes172(
 sub_id uuid primary key references private.support_sub_ids142(id),
 company_id uuid not null references public.companies(id),
 sub_access text not null default 'none' check(sub_access in('none','read','edit')),
 revision bigint not null default 0, updated_at timestamptz not null default now(),
 unique(sub_id,company_id)
);
create table private.support_message_delegates172(
 sub_id uuid not null, company_id uuid not null, user_id uuid not null,
 access text not null check(access in('read','edit')),
 primary key(sub_id,user_id),foreign key(sub_id,company_id)references private.support_message_boxes172(sub_id,company_id)
);
create table private.support_messages172(
 id uuid primary key default gen_random_uuid(), sub_id uuid not null,company_id uuid not null,
 title text not null check(length(btrim(title))between 1 and 200),
 body text not null default '' check(length(body)<=20000),
 display_order integer not null default 1000 check(display_order between 0 and 1000000000),
 revision bigint not null default 0, created_by uuid not null,updated_by uuid not null,
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),deleted_at timestamptz,
 foreign key(sub_id,company_id)references private.support_message_boxes172(sub_id,company_id),
 unique(id,sub_id,company_id)
);
create index support_messages172_list on private.support_messages172(sub_id,display_order,created_at desc,id)where deleted_at is null;
create table private.support_message_files172(
 id uuid primary key default gen_random_uuid(),message_id uuid not null,sub_id uuid not null,company_id uuid not null,
 original_name text not null check(length(original_name)between 1 and 200),
 mime_type text not null check(length(mime_type)between 1 and 120),
 byte_size bigint not null check(byte_size between 1 and 20971520),
 storage_path text not null unique,state text not null default'pending'check(state in('pending','ready','removed')),
 created_by uuid not null,created_at timestamptz not null default now(),
 foreign key(message_id,sub_id,company_id)references private.support_messages172(id,sub_id,company_id)
);
create index support_message_files172_message on private.support_message_files172(message_id,state);
create table private.support_message_events172(
 id bigint generated always as identity primary key,sub_id uuid not null,company_id uuid not null,
 message_id uuid,actor_id uuid not null,session_id uuid not null,operation text not null,happened_at timestamptz not null default now()
);
alter table private.support_message_boxes172 enable row level security;
alter table private.support_message_delegates172 enable row level security;
alter table private.support_messages172 enable row level security;
alter table private.support_message_files172 enable row level security;
alter table private.support_message_events172 enable row level security;
revoke all on private.support_message_boxes172,private.support_message_delegates172,private.support_messages172,private.support_message_files172,private.support_message_events172 from public,anon,authenticated,service_role;

create function private.message_box_admin172(cid uuid)returns boolean
language sql stable security definer set search_path=''as $$
 select auth.uid()is not null and not private.is_support_identity165(auth.uid())
 and exists(select 1 from public.company_members m where m.company_id=cid and m.user_id=auth.uid()
 and m.role::text in('owner','admin')and m.employment_ended_at is null)
$$;
create function private.message_box_access172(sid uuid,editing boolean default false)returns boolean
language plpgsql stable security definer set search_path=''as $$
declare s private.support_sub_ids142%rowtype;b private.support_message_boxes172%rowtype;session uuid;mode text;
begin
 if auth.uid()is null or public.account_server_access_allowed(auth.uid())is not true then return false;end if;
 session:=private.require_reauthentication_session();
 if not private.secondary_ticket_valid165(auth.uid(),session)then return false;end if;
 select *into s from private.support_sub_ids142 where id=sid;
 if not found then return false;end if;
 if private.message_box_admin172(s.company_id)then return true;end if;
 select *into b from private.support_message_boxes172 where sub_id=s.id and company_id=s.company_id;
 if not found then return false;end if;
 if s.auth_user_id=auth.uid()then
  if not private.support_business_ready146(s.id)then return false;end if;
  mode:=b.sub_access;
 elsif exists(select 1 from private.support_main_sub_links142 l join private.support_main_identities142 i on i.id=l.main_id where l.sub_id=s.id and l.link_state='approved' and i.auth_user_id=auth.uid() and i.registration_state='registered')then
  if not private.support_business_ready146(s.id)then return false;end if;mode:=b.sub_access;
 elsif not private.is_support_identity165(auth.uid())then
  select d.access into mode from private.support_message_delegates172 d
  join public.company_members m on m.company_id=d.company_id and m.user_id=d.user_id
  where d.sub_id=s.id and d.company_id=s.company_id and d.user_id=auth.uid()
  and m.role::text='manager'and m.employment_ended_at is null;
 end if;
 return coalesce(mode=case when editing then'edit'else mode end and mode in('read','edit'),false);
exception when insufficient_privilege then return false;
end$$;

create function private.message_box_context172(cid uuid)returns jsonb
language plpgsql security definer set search_path=''as $$
declare sid uuid;allowed boolean:=false;
begin
 sid:=private.require_reauthentication_session();
 if public.account_server_access_allowed(auth.uid())is not true then raise sqlstate'42501';end if;
 allowed:=private.message_box_admin172(cid)or exists(
  select 1 from private.support_message_delegates172 d join public.company_members m on m.user_id=d.user_id and m.company_id=d.company_id
  where d.company_id=cid and d.user_id=auth.uid()and m.role::text='manager'and m.employment_ended_at is null
  and not private.is_support_identity165(auth.uid()))or exists(
  select 1 from private.support_sub_ids142 s join private.support_message_boxes172 b on b.sub_id=s.id and b.company_id=s.company_id
  where s.company_id=cid and s.auth_user_id=auth.uid()and b.sub_access in('read','edit')and private.support_business_ready146(s.id))or exists(
 select 1 from private.support_main_sub_links142 l join private.support_main_identities142 i on i.id=l.main_id join private.support_sub_ids142 s on s.id=l.sub_id join private.support_message_boxes172 b on b.sub_id=s.id and b.company_id=s.company_id
 where s.company_id=cid and l.link_state='approved'and i.auth_user_id=auth.uid()and i.registration_state='registered'and b.sub_access in('read','edit')and private.support_business_ready146(s.id));
 return jsonb_build_object('protocol','sko-message-box-v172','actor_id',auth.uid(),'session_id',sid,'company_id',cid,'can_view',allowed);
end$$;
create function private.message_box_workspace172(cid uuid)returns jsonb
language plpgsql security definer set search_path=''as $$
declare ctx jsonb;boxes jsonb;candidates jsonb;
begin
 ctx:=private.message_box_context172(cid);
 if (ctx->>'can_view')::boolean is not true or not private.secondary_ticket_valid165(auth.uid(),(ctx->>'session_id')::uuid)then raise sqlstate'42501';end if;
 select coalesce(jsonb_agg(jsonb_build_object('sub_id',s.id,'company_id',s.company_id,'company_name',(select c.name from public.companies c where c.id=s.company_id),'name',s.display_name,'state',s.company_state,
 'sub_access',coalesce(b.sub_access,'none'),'revision',coalesce(b.revision,0),
 'can_edit',private.message_box_access172(s.id,true),'can_manage',private.message_box_admin172(cid),
 'delegates',case when private.message_box_admin172(cid)then coalesce((select jsonb_agg(jsonb_build_object('user_id',d.user_id,'access',d.access))from private.support_message_delegates172 d where d.sub_id=s.id),'[]'::jsonb)else'[]'::jsonb end)order by s.created_at,s.id),'[]'::jsonb)into boxes
 from private.support_sub_ids142 s left join private.support_message_boxes172 b on b.sub_id=s.id and b.company_id=s.company_id
 where s.company_id=cid and private.message_box_access172(s.id,false);
 select coalesce(jsonb_agg(jsonb_build_object('user_id',m.user_id,'name',coalesce(p.display_name,'サブ管理者'))order by m.user_id),'[]'::jsonb)into candidates
 from public.company_members m left join public.user_profiles p on p.user_id=m.user_id
 where private.message_box_admin172(cid)and m.company_id=cid and m.role::text='manager'and m.employment_ended_at is null
 and not private.is_support_identity165(m.user_id);
 return ctx||jsonb_build_object('boxes',boxes,'candidates',candidates);
end$$;
-- The linked main ID may open only its own approved box, never other company business.
create function private.message_box_directory172(cid uuid)returns jsonb
language plpgsql security definer set search_path=''as $$
declare ctx jsonb;boxes jsonb;candidates jsonb;
begin
 ctx:=private.message_box_context172(cid);
 if not exists(select 1 from public.company_members m where m.company_id=cid and m.user_id=auth.uid()and m.employment_ended_at is null)
 or not private.secondary_ticket_valid165(auth.uid(),(ctx->>'session_id')::uuid)then raise sqlstate'42501';end if;
 select coalesce(jsonb_agg(e order by e->>'company_name',e->>'name',e->>'sub_id'),'[]'::jsonb)into boxes
 from(select distinct company_id from private.support_sub_ids142 s where private.message_box_access172(s.id,false))c
 cross join lateral jsonb_array_elements(private.message_box_workspace172(c.company_id)->'boxes')e;
 select coalesce(jsonb_agg(jsonb_build_object('user_id',m.user_id,'name',coalesce(p.display_name,'サブ管理者'))order by m.user_id),'[]'::jsonb)into candidates
 from public.company_members m left join public.user_profiles p on p.user_id=m.user_id
 where private.message_box_admin172(cid)and m.company_id=cid and m.role::text='manager'and m.employment_ended_at is null and not private.is_support_identity165(m.user_id);
 return ctx||jsonb_build_object('boxes',boxes,'candidates',candidates);
end$$;
create function private.message_box_configure172(p_sub uuid,p_access text,p_delegates jsonb,p_revision bigint)returns void
language plpgsql security definer set search_path=''as $$
declare s private.support_sub_ids142%rowtype;b private.support_message_boxes172%rowtype;sid uuid;
begin
 sid:=private.require_reauthentication_session();select *into s from private.support_sub_ids142 where id=p_sub for update;
 if not found or not private.message_box_admin172(s.company_id)or not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;
 if p_access is null or p_access not in('none','read','edit')or p_delegates is null or jsonb_typeof(p_delegates)<>'array'or jsonb_array_length(p_delegates)>100 then raise sqlstate'22023';end if;
 if exists(select 1 from jsonb_array_elements(p_delegates)e where jsonb_typeof(e)<>'object'or e->>'access' is null or e->>'access'not in('read','edit')or not exists(
  select 1 from public.company_members m where m.company_id=s.company_id and m.user_id::text=e->>'user_id'and m.role::text='manager'and m.employment_ended_at is null and not private.is_support_identity165(m.user_id)))
 or(select count(*)from jsonb_array_elements(p_delegates))<>(select count(distinct e->>'user_id')from jsonb_array_elements(p_delegates)e)then raise sqlstate'22023';end if;
 insert into private.support_message_boxes172(sub_id,company_id)values(s.id,s.company_id)on conflict do nothing;
 select *into b from private.support_message_boxes172 where sub_id=s.id for update;
 if b.revision is distinct from p_revision then raise sqlstate'40001';end if;
 update private.support_message_boxes172 set sub_access=p_access,revision=revision+1,updated_at=clock_timestamp()where sub_id=s.id;
 delete from private.support_message_delegates172 where sub_id=s.id;
 insert into private.support_message_delegates172(sub_id,company_id,user_id,access)select s.id,s.company_id,(e->>'user_id')::uuid,e->>'access'from jsonb_array_elements(p_delegates)e;
 insert into private.support_message_events172(sub_id,company_id,actor_id,session_id,operation)values(s.id,s.company_id,auth.uid(),sid,'access_changed');
end$$;
create function private.message_box_list172(p_sub uuid,p_query text default'',p_offset integer default 0)returns jsonb
language plpgsql security definer set search_path=''as $$
declare rows jsonb;total bigint;ctx jsonb;cid uuid;
begin
 if not private.message_box_access172(p_sub,false)then raise sqlstate'42501';end if;
 if p_query is null or length(p_query)>200 or p_offset is null or p_offset<0 or p_offset>100000 then raise sqlstate'22023';end if;
 select company_id into cid from private.support_sub_ids142 where id=p_sub;ctx:=private.message_box_context172(cid);
 select count(*)into total from private.support_messages172 m where m.sub_id=p_sub and m.deleted_at is null and
 (p_query=''or strpos(lower(m.title||' '||m.body||' '||coalesce((select string_agg(f.original_name,' ')from private.support_message_files172 f where f.message_id=m.id and f.state='ready'),'')),lower(p_query))>0);
 select coalesce(jsonb_agg(v order by display_order,created_at desc,id),'[]'::jsonb)into rows from(
  select m.id,m.display_order,m.created_at,to_jsonb(m)||jsonb_build_object('files',coalesce((select jsonb_agg(to_jsonb(f)-'created_by' order by f.created_at,f.id)from private.support_message_files172 f where f.message_id=m.id and f.state='ready'),'[]'::jsonb))v
  from private.support_messages172 m where m.sub_id=p_sub and m.deleted_at is null and
  (p_query=''or strpos(lower(m.title||' '||m.body||' '||coalesce((select string_agg(f.original_name,' ')from private.support_message_files172 f where f.message_id=m.id and f.state='ready'),'')),lower(p_query))>0)
  order by m.display_order,m.created_at desc,m.id limit 50 offset p_offset)x;
 return ctx||jsonb_build_object('sub_id',p_sub,'items',rows,'total',total,'can_edit',private.message_box_access172(p_sub,true));
end$$;
create function private.message_box_save172(p_sub uuid,p_id uuid,p_title text,p_body text,p_order integer,p_revision bigint)returns jsonb
language plpgsql security definer set search_path=''as $$
declare m private.support_messages172%rowtype;cid uuid;sid uuid;created boolean;
begin
 if not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;
 sid:=private.require_reauthentication_session();select company_id into cid from private.support_sub_ids142 where id=p_sub;
 insert into private.support_message_boxes172(sub_id,company_id)values(p_sub,cid)on conflict do nothing;
 if p_id is null then
  insert into private.support_messages172(sub_id,company_id,title,body,display_order,created_by,updated_by)values(p_sub,cid,btrim(p_title),p_body,p_order,auth.uid(),auth.uid())returning *into m;created:=true;
 else
  select *into m from private.support_messages172 where id=p_id and sub_id=p_sub and company_id=cid and deleted_at is null for update;
  if not found then raise sqlstate'42501';end if;
  if m.revision is distinct from p_revision then raise sqlstate'40001';end if;
  update private.support_messages172 set title=btrim(p_title),body=p_body,display_order=p_order,revision=revision+1,updated_at=clock_timestamp(),updated_by=auth.uid()where id=m.id returning *into m;
 end if;
 insert into private.support_message_events172(sub_id,company_id,message_id,actor_id,session_id,operation)values(p_sub,cid,m.id,auth.uid(),sid,case when created then'created'else'updated'end);
 return private.message_box_context172(cid)||jsonb_build_object('sub_id',p_sub,'message',to_jsonb(m));
end$$;
create function private.message_box_trash172(p_sub uuid,p_id uuid,p_revision bigint)returns void
language plpgsql security definer set search_path=''as $$
declare cid uuid;sid uuid;
begin
 if not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;sid:=private.require_reauthentication_session();
 update private.support_messages172 set deleted_at=clock_timestamp(),revision=revision+1,updated_by=auth.uid()where id=p_id and sub_id=p_sub and revision=p_revision and deleted_at is null returning company_id into cid;
 if not found then raise sqlstate'40001';end if;
 insert into private.support_message_events172(sub_id,company_id,message_id,actor_id,session_id,operation)values(p_sub,cid,p_id,auth.uid(),sid,'trashed');
end$$;
create function private.message_box_prepare_file172(p_sub uuid,p_message uuid,p_name text,p_mime text,p_size bigint)returns jsonb
language plpgsql security definer set search_path=''as $$
declare f private.support_message_files172%rowtype;cid uuid;fid uuid:=gen_random_uuid();ext text;
begin
 if not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;
 select company_id into cid from private.support_messages172 where id=p_message and sub_id=p_sub and deleted_at is null for update;
 if not found then raise sqlstate'42501';end if;
 if p_name is null or p_name~'[[:cntrl:]/\\]'or length(p_name)not between 1 and 200 or p_mime is null or p_mime not in('image/jpeg','image/png','image/webp','image/heic','image/heif','application/pdf','text/plain','text/csv','application/zip','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','application/vnd.ms-powerpoint','application/vnd.openxmlformats-officedocument.presentationml.presentation')then raise sqlstate'22023';end if;
 if(select count(*)from private.support_message_files172 where message_id=p_message and state<>'removed')>=10 then raise sqlstate'22023'using message='attachment_limit';end if;
 ext:=case p_mime when'image/jpeg'then'jpg'when'image/png'then'png'when'image/webp'then'webp'when'image/heic'then'heic'when'image/heif'then'heif'when'application/pdf'then'pdf'when'text/plain'then'txt'when'text/csv'then'csv'when'application/zip'then'zip'when'application/msword'then'doc'when'application/vnd.openxmlformats-officedocument.wordprocessingml.document'then'docx'when'application/vnd.ms-excel'then'xls'when'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'then'xlsx'when'application/vnd.ms-powerpoint'then'ppt'else'pptx'end;
 if lower(p_name)not like '%.'||ext and not(ext='jpg'and lower(p_name)like'%.jpeg')then raise sqlstate'22023'using message='attachment_type_mismatch';end if;
 insert into private.support_message_files172(id,message_id,sub_id,company_id,original_name,mime_type,byte_size,storage_path,created_by)
 values(fid,p_message,p_sub,cid,p_name,p_mime,p_size,cid::text||'/'||p_sub::text||'/'||p_message::text||'/'||fid::text||'.'||ext,auth.uid())returning *into f;
 return private.message_box_context172(cid)||jsonb_build_object('sub_id',p_sub,'file',to_jsonb(f));
end$$;
create function private.message_box_file_access172(p_path text,p_write boolean)returns boolean
language plpgsql stable security definer set search_path=''as $$
declare f private.support_message_files172%rowtype;
begin
 select *into f from private.support_message_files172 where storage_path=p_path and state=case when p_write then'pending'else'ready'end;
 if not found or(p_write and f.created_by<>auth.uid())then return false;end if;
 return exists(select 1 from private.support_messages172 m where m.id=f.message_id and m.sub_id=f.sub_id and m.company_id=f.company_id and m.deleted_at is null)
 and private.message_box_access172(f.sub_id,p_write);
end$$;
create function private.message_box_finish_file172(p_sub uuid,p_file uuid)returns void
language plpgsql security definer set search_path=''as $$
declare f private.support_message_files172%rowtype;
begin
 select *into f from private.support_message_files172 where id=p_file and sub_id=p_sub and state='pending'and created_by=auth.uid()for update;
 if not found or not private.message_box_file_access172(f.storage_path,true)then raise sqlstate'42501';end if;
 if not exists(select 1 from storage.objects o where o.bucket_id='support-message-box'and o.name=f.storage_path
  and(o.metadata->>'size')::bigint=f.byte_size and o.metadata->>'mimetype'=f.mime_type)then raise sqlstate'22023'using message='attachment_incomplete';end if;
 update private.support_message_files172 set state='ready'where id=f.id;
 insert into private.support_message_events172(sub_id,company_id,message_id,actor_id,session_id,operation)values(p_sub,f.company_id,f.message_id,auth.uid(),private.require_reauthentication_session(),'file_added');
end$$;
create function private.message_box_remove_file172(p_sub uuid,p_file uuid)returns void
language plpgsql security definer set search_path=''as $$
begin
 if not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;
 update private.support_message_files172 set state='removed'where id=p_file and sub_id=p_sub;
end$$;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)values('support-message-box','support-message-box',false,20971520,array['image/jpeg','image/png','image/webp','image/heic','image/heif','application/pdf','text/plain','text/csv','application/zip','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','application/vnd.ms-powerpoint','application/vnd.openxmlformats-officedocument.presentationml.presentation']);
-- Storage policies consult immutable, server-created attachment metadata. No public/signed URLs or upsert.
create function public.message_box_file_access172(p_path text,p_write boolean)returns boolean language sql set search_path=''as $$select private.message_box_file_access172(p_path,p_write)$$;
create policy support_message_box172_read on storage.objects for select to authenticated using(bucket_id='support-message-box'and public.message_box_file_access172(name,false));
create policy support_message_box172_insert on storage.objects for insert to authenticated with check(bucket_id='support-message-box'and public.message_box_file_access172(name,true));
create policy support_message_box172_read_guard on storage.objects as restrictive for select to authenticated using(bucket_id<>'support-message-box'or public.message_box_file_access172(name,false));
create policy support_message_box172_insert_guard on storage.objects as restrictive for insert to authenticated with check(bucket_id<>'support-message-box'or public.message_box_file_access172(name,true));
create policy support_message_box172_update_guard on storage.objects as restrictive for update to authenticated using(bucket_id<>'support-message-box')with check(bucket_id<>'support-message-box');
create policy support_message_box172_delete_guard on storage.objects as restrictive for delete to authenticated using(bucket_id<>'support-message-box');

create function public.message_box_context172(p_company uuid)returns jsonb language sql set search_path=''as $$select private.message_box_context172(p_company)$$;
create function public.message_box_directory172(p_company uuid)returns jsonb language sql set search_path=''as $$select private.message_box_directory172(p_company)$$;
create function public.message_box_workspace172(p_company uuid)returns jsonb language sql set search_path=''as $$select private.message_box_workspace172(p_company)$$;
create function public.message_box_configure172(p_sub uuid,p_access text,p_delegates jsonb,p_revision bigint)returns void language sql set search_path=''as $$select private.message_box_configure172(p_sub,p_access,p_delegates,p_revision)$$;
create function public.message_box_list172(p_sub uuid,p_query text default'',p_offset integer default 0)returns jsonb language sql set search_path=''as $$select private.message_box_list172(p_sub,p_query,p_offset)$$;
create function public.message_box_save172(p_sub uuid,p_id uuid,p_title text,p_body text,p_order integer,p_revision bigint)returns jsonb language sql set search_path=''as $$select private.message_box_save172(p_sub,p_id,p_title,p_body,p_order,p_revision)$$;
create function public.message_box_trash172(p_sub uuid,p_id uuid,p_revision bigint)returns void language sql set search_path=''as $$select private.message_box_trash172(p_sub,p_id,p_revision)$$;
create function public.message_box_prepare_file172(p_sub uuid,p_message uuid,p_name text,p_mime text,p_size bigint)returns jsonb language sql set search_path=''as $$select private.message_box_prepare_file172(p_sub,p_message,p_name,p_mime,p_size)$$;
create function public.message_box_finish_file172(p_sub uuid,p_file uuid)returns void language sql set search_path=''as $$select private.message_box_finish_file172(p_sub,p_file)$$;
create function public.message_box_remove_file172(p_sub uuid,p_file uuid)returns void language sql set search_path=''as $$select private.message_box_remove_file172(p_sub,p_file)$$;
do $$declare f record;begin
 for f in select p.oid::regprocedure signature,n.nspname,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname in('public','private')and p.proname like'message_box_%172'loop
 execute 'revoke all on function '||f.signature||' from public,anon,authenticated,service_role';
 if f.nspname='public'or f.proname not in('message_box_admin172','message_box_access172')then execute 'grant execute on function '||f.signature||' to authenticated';end if;
 end loop;
end$$;
