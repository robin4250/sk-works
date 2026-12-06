-- Publish a message after all selected uploads complete, then notify once.
-- Full-business support already approved by the company includes its own box.
-- Explicit box settings always override this default; selected-card IDs default to no sharing.
do $$declare d text;begin
 d:=pg_get_functiondef('private.message_box_access172(uuid,boolean)'::regprocedure);
 d:=replace(d,'if not found then return false;end if;'||chr(10)||' if s.auth_user_id=auth.uid()then',
  'if not found then b.sub_access:=case when private.support_profile147(s.id)=''company_full_support''then''edit''else''none''end;end if;'||chr(10)||' if s.auth_user_id=auth.uid()then');
 if strpos(d,'private.support_profile147')=0 then raise exception 'message_full_access173_drift';end if;execute d;
 d:=pg_get_functiondef('private.message_box_workspace172(uuid)'::regprocedure);
 d:=replace(d,'coalesce(b.sub_access,''none'')','coalesce(b.sub_access,case when private.support_profile147(s.id)=''company_full_support''then''edit''else''none''end)');execute d;
 d:=pg_get_functiondef('private.message_box_context172(uuid)'::regprocedure);
 d:=replace(d,'join private.support_message_boxes172 b on','left join private.support_message_boxes172 b on');
 d:=replace(d,'b.sub_access in(''read'',''edit'')','coalesce(b.sub_access,case when private.support_profile147(s.id)=''company_full_support''then''edit''else''none''end)in(''read'',''edit'')');execute d;
 d:=pg_get_functiondef('private.message_box_save172(uuid,uuid,text,text,integer,bigint)'::regprocedure);
 d:=replace(d,'insert into private.support_message_boxes172(sub_id,company_id)values(p_sub,cid)',
  'insert into private.support_message_boxes172(sub_id,company_id,sub_access)values(p_sub,cid,case when private.support_profile147(p_sub)=''company_full_support''then''edit''else''none''end)');execute d;
end$$;

alter table private.support_messages172 add column published_at timestamptz;
create table private.support_message_notice_receipts173(
 message_id uuid not null references private.support_messages172(id),
 content_fingerprint text not null,recipient_id uuid not null,notification_id uuid not null,
 created_at timestamptz not null default now(),primary key(message_id,content_fingerprint,recipient_id)
);
alter table private.support_message_notice_receipts173 enable row level security;
revoke all on private.support_message_notice_receipts173 from public,anon,authenticated,service_role;
-- Preserve incomplete messages for the author to retry, without exposing them to other readers.
do $$declare d text;begin
 d:=pg_get_functiondef('private.message_box_list172(uuid,text,integer)'::regprocedure);
 if strpos(d,'m.published_at')>0 or strpos(d,'m.deleted_at is null')=0 then raise exception 'message_list173_drift';end if;
 d:=replace(d,'m.deleted_at is null','m.deleted_at is null and(m.published_at is not null or m.created_by=auth.uid())');execute d;
 d:=pg_get_functiondef('private.message_box_file_access172(text,boolean)'::regprocedure);
 if strpos(d,'m.published_at')>0 or strpos(d,'m.deleted_at is null')=0 then raise exception 'message_file173_drift';end if;
 d:=replace(d,'m.deleted_at is null','m.deleted_at is null and(m.published_at is not null or m.created_by=auth.uid())');execute d;
end$$;
create function private.message_box_publish173(p_sub uuid,p_message uuid,p_revision bigint)returns jsonb
language plpgsql security definer set search_path=''as $$
declare m private.support_messages172%rowtype;s private.support_sub_ids142%rowtype;r record;fingerprint text;nid uuid;rows_changed int;sent int:=0;poster_main uuid;poster_sub uuid;
begin
 if not private.message_box_access172(p_sub,true)then raise sqlstate'42501';end if;
 select *into m from private.support_messages172 where id=p_message and sub_id=p_sub and deleted_at is null for update;
 if not found then raise sqlstate'42501';end if;
 if m.revision is distinct from p_revision then raise sqlstate'40001';end if;
 if exists(select 1 from private.support_message_files172 where message_id=m.id and state='pending')then raise sqlstate'22023'using message='attachments_pending';end if;
 select *into s from private.support_sub_ids142 where id=p_sub and company_id=m.company_id;
 -- Suppress a notice to the poster's own primary identity when posting as a sub ID.
 select i.auth_user_id into poster_main from private.support_main_sub_links142 l join private.support_main_identities142 i on i.id=l.main_id
 where l.sub_id=p_sub and s.auth_user_id=auth.uid()and l.link_state='approved';
 select s.auth_user_id into poster_sub from private.support_main_sub_links142 l join private.support_main_identities142 i on i.id=l.main_id where l.sub_id=p_sub and l.link_state='approved'and i.auth_user_id=auth.uid();
 fingerprint:=encode(extensions.digest(m.revision::text||':'||coalesce((select string_agg(f.id::text,','order by f.id)from private.support_message_files172 f where f.message_id=m.id and f.state='ready'),''),'sha256'),'hex');
 update private.support_messages172 set published_at=coalesce(published_at,clock_timestamp())where id=m.id;
 for r in
  select distinct recipient,notice_company from(
   select cm.user_id recipient,m.company_id notice_company from public.company_members cm
   where cm.company_id=m.company_id and cm.role::text in('owner','admin')and cm.employment_ended_at is null and not private.is_support_identity165(cm.user_id)
   union all
   select d.user_id,m.company_id from private.support_message_delegates172 d join public.company_members cm on cm.company_id=d.company_id and cm.user_id=d.user_id
   where d.sub_id=p_sub and d.company_id=m.company_id and cm.role::text='manager'and cm.employment_ended_at is null and not private.is_support_identity165(cm.user_id)
   union all
   select i.auth_user_id,cm.company_id from private.support_main_sub_links142 l join private.support_main_identities142 i on i.id=l.main_id
   join public.company_members cm on cm.user_id=i.auth_user_id and cm.employment_ended_at is null and cm.role::text in('owner','admin')
   join private.support_message_boxes172 b on b.sub_id=l.sub_id
   where l.sub_id=p_sub and l.link_state='approved'and i.registration_state='registered'and b.sub_access in('read','edit')and private.support_business_ready146(p_sub)
   union all
   select s.auth_user_id,m.company_id from private.support_message_boxes172 b where b.sub_id=p_sub and b.sub_access in('read','edit')and private.support_business_ready146(p_sub)
  )recipients where recipient is not null and recipient<>auth.uid()and recipient is distinct from poster_main and recipient is distinct from poster_sub
  and not exists(select 1 from auth.users u where u.id=recipient and(u.deleted_at is not null or coalesce(u.is_anonymous,false)or u.banned_until>clock_timestamp()))
 loop
  nid:=gen_random_uuid();
  insert into private.support_message_notice_receipts173(message_id,content_fingerprint,recipient_id,notification_id)values(m.id,fingerprint,r.recipient,nid)on conflict do nothing;
  get diagnostics rows_changed=row_count;
  if rows_changed=1 then
   -- No message text, title or file name is copied into notification history.
   insert into public.app_notifications(id,company_id,recipient_user_id,kind,title,body,action_key,action_id)
   values(nid,r.notice_company,r.recipient,'message_box_added','伝言BOXに追加がありました','共有された伝言BOXを開いて内容を確認してください。','message_box_notice173',m.id);
   sent:=sent+1;
  end if;
 end loop;
 return private.message_box_context172(m.company_id)||jsonb_build_object('sub_id',p_sub,'message_id',m.id,'published',true,'notifications_created',sent);
end$$;
create function public.message_box_publish173(p_sub uuid,p_message uuid,p_revision bigint)returns jsonb language sql set search_path=''as $$select private.message_box_publish173(p_sub,p_message,p_revision)$$;
create function private.message_box_notification_target173(p_notice uuid,p_message uuid)returns jsonb
language plpgsql security definer set search_path=''as $$
declare n public.app_notifications%rowtype;m private.support_messages172%rowtype;
begin
 perform private.require_reauthentication_session();
 select *into n from public.app_notifications where id=p_notice and recipient_user_id=auth.uid()and action_key='message_box_notice173'and action_id=p_message;
 if not found then raise sqlstate'42501';end if;
 select *into m from private.support_messages172 where id=p_message and deleted_at is null and published_at is not null;
 if not found or not private.message_box_access172(m.sub_id,false)then raise sqlstate'42501';end if;
 return private.message_box_context172(m.company_id)||jsonb_build_object('notice_id',n.id,'sub_id',m.sub_id,'message',to_jsonb(m)||jsonb_build_object('files',coalesce((select jsonb_agg(to_jsonb(f)-'created_by'order by f.created_at,f.id)from private.support_message_files172 f where f.message_id=m.id and f.state='ready'),'[]'::jsonb)));
end$$;
create function public.message_box_notification_target173(p_notice uuid,p_message uuid)returns jsonb language sql set search_path=''as $$select private.message_box_notification_target173(p_notice,p_message)$$;
revoke all on function private.message_box_publish173(uuid,uuid,bigint),public.message_box_publish173(uuid,uuid,bigint),private.message_box_notification_target173(uuid,uuid),public.message_box_notification_target173(uuid,uuid)from public,anon,service_role;
grant execute on function private.message_box_publish173(uuid,uuid,bigint),public.message_box_publish173(uuid,uuid,bigint),private.message_box_notification_target173(uuid,uuid),public.message_box_notification_target173(uuid,uuid)to authenticated;
