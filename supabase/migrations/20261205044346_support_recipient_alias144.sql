-- Issuer-owned names and a main user's private display alias are separate.
alter table private.support_main_sub_links142
 add column recipient_display_name text check(recipient_display_name is null or (length(btrim(recipient_display_name)) between 1 and 80 and recipient_display_name !~ '[[:cntrl:]]')),
 add column name_revision bigint not null default 0 check(name_revision between 0 and 9007199254740990);
create table private.support_alias_changes144(
 id bigint generated always as identity primary key,
 sub_id uuid not null references private.support_sub_ids142(id) on delete restrict,
 main_id uuid not null references private.support_main_identities142(id) on delete restrict,
 actor_id uuid not null,actor_session_id uuid not null,
 previous_name text,new_name text,name_revision bigint not null,
 changed_at timestamptz not null default clock_timestamp()
);
alter table private.support_alias_changes144 enable row level security;
revoke all on private.support_alias_changes144 from public,anon,authenticated,service_role;
revoke all on sequence private.support_alias_changes144_id_seq from public,anon,authenticated,service_role;
create function private.save_support_sub_alias144(p_sub_id uuid,p_display_name text,p_expected_revision bigint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();sid uuid;l private.support_main_sub_links142%rowtype;label text;
begin
 sid:=private.require_reauthentication_session();
 if p_sub_id is null or p_expected_revision is null or p_expected_revision<0 or p_expected_revision>=9007199254740990
 or length(coalesce(p_display_name,''))>80 or coalesce(p_display_name,'') ~ '[[:cntrl:]]' then raise sqlstate '22023';end if;
 label:=nullif(btrim(p_display_name),'');
 select x.* into l from private.support_main_sub_links142 x
 join private.support_main_identities142 m on m.id=x.main_id and m.auth_user_id=actor and m.registration_state='registered'
 where x.sub_id=p_sub_id for update of x;
 if not found then raise sqlstate '42501' using message='support_alias_unavailable';end if;
 if l.name_revision<>p_expected_revision then raise sqlstate '40001' using message='support_alias_changed';end if;
 if l.recipient_display_name is distinct from label then
  update private.support_main_sub_links142 set recipient_display_name=label,name_revision=name_revision+1 where sub_id=p_sub_id;
  insert into private.support_alias_changes144(sub_id,main_id,actor_id,actor_session_id,previous_name,new_name,name_revision)
  values(p_sub_id,l.main_id,actor,sid,l.recipient_display_name,label,l.name_revision+1);
 end if;
 if private.require_reauthentication_session() is distinct from sid then raise sqlstate '40001';end if;
 return jsonb_build_object('protocol','sko-support-alias-v1','sub_id',p_sub_id,'actor_id',actor,
 'recipient_display_name',label,'name_revision',l.name_revision+case when l.recipient_display_name is distinct from label then 1 else 0 end);
end$$;
create function public.save_support_sub_alias144(p_sub_id uuid,p_display_name text,p_expected_revision bigint) returns jsonb
language sql security invoker set search_path='' as $$select private.save_support_sub_alias144(p_sub_id,p_display_name,p_expected_revision)$$;
revoke all on function private.save_support_sub_alias144(uuid,text,bigint),public.save_support_sub_alias144(uuid,text,bigint) from public,anon;
grant execute on function private.save_support_sub_alias144(uuid,text,bigint),public.save_support_sub_alias144(uuid,text,bigint) to authenticated;
create function private.my_support_sub_ids144(p_limit integer default 50,p_after uuid default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare base jsonb;items jsonb;
begin
 base:=private.my_support_sub_ids143(p_limit,p_after);
 select coalesce(jsonb_agg(x.item order by x.id),'[]'::jsonb) into items from(
 select l.sub_id id,j.item||jsonb_build_object('issued_name',j.item->>'display_name',
 'recipient_display_name',l.recipient_display_name,'name_revision',l.name_revision,
 'display_name',coalesce(l.recipient_display_name,j.item->>'display_name')) item
 from jsonb_array_elements(base->'items')j(item)
 join private.support_main_sub_links142 l on l.sub_id=(j.item->>'sub_id')::uuid
 and l.main_id=(base->>'main_id')::uuid
 )x;
 return (base-'items')||jsonb_build_object('contract_version',144,'items',items);
end$$;
create function public.my_support_sub_ids144(p_limit integer default 50,p_after uuid default null) returns jsonb
language sql security invoker set search_path='' as $$select private.my_support_sub_ids144(p_limit,p_after)$$;
revoke all on function private.my_support_sub_ids144(integer,uuid),public.my_support_sub_ids144(integer,uuid) from public,anon;
grant execute on function private.my_support_sub_ids144(integer,uuid),public.my_support_sub_ids144(integer,uuid) to authenticated;
