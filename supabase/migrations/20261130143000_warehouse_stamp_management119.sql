begin;
set local lock_timeout='5s';
set local statement_timeout='60s';
alter table document_warehouse87_private.assets
 add column stamp_name119 text check(stamp_name119 is null or length(btrim(stamp_name119)) between 1 and 120),
 add column stamp_hidden119 boolean not null default false,
 add column stamp_revision119 bigint not null default 0;
create table document_warehouse87_private.stamp_events119(
 id bigint generated always as identity primary key,
 company_id uuid not null,asset_id uuid not null references document_warehouse87_private.assets(id),
 actor_id uuid not null,changed_at timestamptz not null default now(),
 old_name text,new_name text,old_hidden boolean not null,new_hidden boolean not null);
alter table document_warehouse87_private.stamp_events119 enable row level security;
revoke all on document_warehouse87_private.stamp_events119 from public,anon,authenticated;
-- Alter only the existing stamp display/filter expression. Keep every original
-- document access, receipt and permission check unchanged. Fail on source drift.
do $patch$
declare d text; old_name text:='''name'',''会社角印'''; old_filter text:='a.purpose=''stamp''and a.status=''ready''and document_warehouse87_private.asset_allowed';
begin
 d:=pg_get_functiondef('public.document_warehouse_workspace87(uuid,integer,uuid)'::regprocedure);
 if (length(d)-length(replace(d,old_name,'')))/length(old_name)<>1 or
    (length(d)-length(replace(d,old_filter,'')))/length(old_filter)<>1 then
  raise exception 'warehouse stamp source drift';
 end if;
 d:=replace(d,old_name,'''name'',coalesce(a.stamp_name119,''会社角印'')');
 d:=replace(d,old_filter,'a.purpose=''stamp''and a.status=''ready''and not a.stamp_hidden119 and document_warehouse87_private.asset_allowed');
 execute d;
end $patch$;
create function public.document_warehouse_stamp_catalog119(p_company_id uuid,p_include_hidden boolean default false)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare v jsonb; c jsonb;begin
 perform document_warehouse87_private.actor(p_company_id);
 c:=document_warehouse87_private.caps(p_company_id);
 if coalesce((c->>'stamp_use')::boolean,false)is not true or
    (p_include_hidden and coalesce((c->>'stamp_register')::boolean,false)is not true) then
  raise sqlstate'42501'using message='warehouse_access_denied';
 end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'name',coalesce(a.stamp_name119,'会社角印'),
   'hidden',a.stamp_hidden119,'revision',a.stamp_revision119) order by a.created_at,a.id),'[]'::jsonb)
 into v from document_warehouse87_private.assets a
 where a.company_id=p_company_id and a.purpose='stamp'and a.status='ready'
 and(p_include_hidden or not a.stamp_hidden119)and document_warehouse87_private.asset_allowed(p_company_id,a.id);
 return document_warehouse87_private.scope_reply(p_company_id,jsonb_build_object('stamps',v));
end $f$;
create function public.document_warehouse_stamp_update119(p_company_id uuid,p_asset_id uuid,p_revision bigint,p_name text default null,p_hidden boolean default null)
returns jsonb language plpgsql security definer set search_path='' as $f$
declare a document_warehouse87_private.assets%rowtype;n text;h boolean;begin
 perform document_warehouse87_private.actor(p_company_id,true);
 if coalesce((document_warehouse87_private.caps(p_company_id)->>'stamp_register')::boolean,false)is not true then
  raise sqlstate'42501'using message='warehouse_access_denied';
 end if;
 if p_revision is null or p_revision<0 or(p_name is null and p_hidden is null)or
    (p_name is not null and(length(btrim(p_name))not between 1 and 120 or p_name~'[[:cntrl:]]'))then
  raise sqlstate'22023'using message='warehouse_stamp_input_invalid';
 end if;
 select *into a from document_warehouse87_private.assets where company_id=p_company_id and id=p_asset_id and purpose='stamp'and status='ready'for update;
 if not found or document_warehouse87_private.asset_allowed(p_company_id,p_asset_id)is not true then
  raise sqlstate'42501'using message='warehouse_access_denied';
 end if;
 if a.stamp_revision119<>p_revision then raise sqlstate'40001'using message='warehouse_stamp_changed';end if;
 n:=case when p_name is null then a.stamp_name119 else btrim(p_name)end;
 h:=coalesce(p_hidden,a.stamp_hidden119);
 update document_warehouse87_private.assets set stamp_name119=n,stamp_hidden119=h,stamp_revision119=stamp_revision119+1 where id=a.id;
 insert into document_warehouse87_private.stamp_events119(company_id,asset_id,actor_id,old_name,new_name,old_hidden,new_hidden)
 values(p_company_id,a.id,auth.uid(),a.stamp_name119,n,a.stamp_hidden119,h);
 -- Soft deletion never changes asset bytes/status or past document access.
 return document_warehouse87_private.scope_reply(p_company_id,jsonb_build_object('asset_id',a.id,'revision',a.stamp_revision119+1));
end $f$;
revoke all on function public.document_warehouse_stamp_catalog119(uuid,boolean) from public,anon;
revoke all on function public.document_warehouse_stamp_update119(uuid,uuid,bigint,text,boolean) from public,anon;
grant execute on function public.document_warehouse_stamp_catalog119(uuid,boolean) to authenticated;
grant execute on function public.document_warehouse_stamp_update119(uuid,uuid,bigint,text,boolean) to authenticated;
commit;
