-- Instruction v3: reserve company-owned sub IDs for already-prepared companies.
-- Staging is not a company approval, Auth credential or membership grant.
create table private.support_prepared_links142 (
 sub_id uuid primary key references private.support_sub_ids142(id) on delete restrict,
 main_id uuid not null references private.support_main_identities142(id) on delete restrict,
 company_id uuid not null references public.companies(id) on delete restrict,
 prepared_partner_id uuid not null,
 requested_access_profile text not null check(requested_access_profile in('company_full_support','company_read_only')),
 request_id uuid not null,
 instruction_ref text not null check(length(btrim(instruction_ref)) between 1 and 500),
 staged_at timestamptz not null default clock_timestamp(),
 unique(main_id,company_id),
 foreign key(sub_id,company_id) references private.support_sub_ids142(id,company_id) on delete restrict
);
alter table private.support_prepared_links142 enable row level security;
revoke all on private.support_prepared_links142 from public,anon,authenticated,service_role;

-- Administrative preparation only. Normal clients have no execute privilege.
-- The explicit main user must already administer the source company of every
-- prepared company. No user JWT, session or company-owner approval is fabricated.
create function private.stage_prepared_support142(p_main_user_id uuid,p_company_ids uuid[],p_request_id uuid,p_instruction_ref text,p_access_profile text default 'company_full_support')
returns jsonb language plpgsql security invoker set search_path='' as $$
declare m private.support_main_identities142%rowtype;s private.support_sub_ids142%rowtype;
 p special_partner_private.preparations%rowtype;prior private.support_prepared_links142%rowtype;
 expected_count integer;mid uuid;sid uuid;cid uuid;rows jsonb:='[]'::jsonb;target_role text;
begin
 if p_main_user_id is null or p_request_id is null or p_company_ids is null
 or cardinality(p_company_ids) not between 1 and 100
 or array_position(p_company_ids,null) is not null
 or (select count(distinct v) from unnest(p_company_ids)v)<>cardinality(p_company_ids)
 or length(btrim(coalesce(p_instruction_ref,''))) not between 1 and 500
 or p_access_profile not in('company_full_support','company_read_only') or p_access_profile is null then
  raise sqlstate '22023' using message='Invalid support preparation';end if;
 if not exists(select 1 from auth.users u where u.id=p_main_user_id and not coalesce(u.is_anonymous,false)
  and (u.banned_until is null or u.banned_until<=clock_timestamp())) then
  raise sqlstate '42501' using message='Registered main account required';end if;
 perform pg_advisory_xact_lock(hashtextextended('support-preparation142:'||p_main_user_id::text,0));
 select count(*) into expected_count from special_partner_private.preparations r
 where r.prepared_company_id=any(p_company_ids) and r.state='awaiting_owner' and r.owner_user_id is null
 and exists(select 1 from public.company_members cm where cm.company_id=r.source_company_id and cm.user_id=p_main_user_id
  and cm.role::text in('owner','admin') and cm.employment_ended_at is null)
 and not exists(select 1 from public.company_members cm where cm.company_id=r.prepared_company_id and cm.role::text in('owner','admin') and cm.employment_ended_at is null);
 if expected_count<>cardinality(p_company_ids) then raise sqlstate '42501' using message='Prepared company scope changed';end if;
 insert into private.support_main_identities142(auth_user_id,registration_state,registered_at)
 values(p_main_user_id,'registered',clock_timestamp()) on conflict(auth_user_id) do nothing;
 select * into m from private.support_main_identities142 where auth_user_id=p_main_user_id for update;
 if m.registration_state<>'registered' then raise sqlstate '42501' using message='Main registration is not complete';end if;
 mid:=m.id;target_role:=case p_access_profile when 'company_full_support' then 'manager' else 'viewer' end;
 for cid in select v from unnest(p_company_ids)v order by v loop
  select * into p from special_partner_private.preparations r where r.prepared_company_id=cid for update;
  if not found or p.state<>'awaiting_owner' or p.owner_user_id is not null then raise sqlstate '40001' using message='Prepared company changed';end if;
  perform 1 from public.company_members cm where cm.company_id=p.source_company_id and cm.user_id=p_main_user_id
   and cm.role::text in('owner','admin') and cm.employment_ended_at is null for share;
  if not found then raise sqlstate '42501';end if;
  if exists(select 1 from public.company_members cm where cm.company_id=cid and cm.role::text in('owner','admin') and cm.employment_ended_at is null) then raise sqlstate '40001' using message='Company already claimed';end if;
  select * into prior from private.support_prepared_links142 r where r.main_id=mid and r.company_id=cid for update;
  if found then
   select * into s from private.support_sub_ids142 where id=prior.sub_id for update;
   if prior.prepared_partner_id is distinct from p.partner_id or prior.requested_access_profile<>p_access_profile
    or s.company_state='ended' or s.requested_role<>target_role then raise sqlstate '40001' using message='Existing support preparation differs';end if;
   sid:=s.id;
  else
   insert into private.support_sub_ids142(company_id,requested_role) values(cid,target_role) returning id into sid;
   insert into private.support_main_sub_links142(sub_id,main_id) values(sid,mid);
   insert into private.support_prepared_links142(sub_id,main_id,company_id,prepared_partner_id,requested_access_profile,request_id,instruction_ref)
    values(sid,mid,cid,p.partner_id,p_access_profile,p_request_id,btrim(p_instruction_ref));
  end if;
  rows:=rows||jsonb_build_array(jsonb_build_object('sub_id',sid,'main_id',mid,'company_id',cid,
   'requested_role',target_role,'requested_access_profile',p_access_profile,'state','preparation_pending','can_login',false));
 end loop;
 return jsonb_build_object('contract_version',142,'main_user_id',p_main_user_id,'items',rows);
end$$;
revoke all on function private.stage_prepared_support142(uuid,uuid[],uuid,text,text) from public,anon,authenticated,service_role;

-- Metadata for the authenticated main account's own list only; no business data.
create function private.my_support_sub_ids142(p_limit integer default 50,p_after uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid:=auth.uid();sid uuid;mid uuid;items jsonb;
begin
 sid:=private.require_reauthentication_session();
 if actor is null or p_limit is null or p_limit not between 1 and 100 then raise sqlstate '22023';end if;
 select id into mid from private.support_main_identities142 where auth_user_id=actor and registration_state='registered';
 select coalesce(jsonb_agg(x.item order by x.id),'[]'::jsonb) into items from (
  select s.id,jsonb_build_object('sub_id',s.id,'company_id',s.company_id,'company_name',c.name,
   'role',s.requested_role,'requested_access_profile',r.requested_access_profile,
   'link_state',l.link_state,'company_state',s.company_state,'credential_state',s.credential_state,
   'state',case when s.company_state='ended' or l.link_state='detached' then 'ended' when s.company_state='paused' then 'paused' else 'preparation_pending' end,'can_login',false,'access_effective',false,
   'company_approval_pending',s.company_approved_at is null) item
  from private.support_sub_ids142 s
  join private.support_prepared_links142 r on r.sub_id=s.id and r.company_id=s.company_id and r.main_id=mid
  join private.support_main_sub_links142 l on l.sub_id=s.id and l.main_id=mid
  join public.companies c on c.id=s.company_id
  where (p_after is null or s.id>p_after)
  order by s.id limit p_limit
 )x;
 if private.require_reauthentication_session() is distinct from sid then raise sqlstate '40001';end if;
 return jsonb_build_object('contract_version',142,'actor_id',actor,'main_id',mid,'items',items);
end$$;
create function public.my_support_sub_ids142(p_limit integer default 50,p_after uuid default null)
returns jsonb language sql security invoker set search_path='' as $$select private.my_support_sub_ids142(p_limit,p_after)$$;
revoke all on function private.my_support_sub_ids142(integer,uuid),public.my_support_sub_ids142(integer,uuid) from public,anon;
grant execute on function private.my_support_sub_ids142(integer,uuid),public.my_support_sub_ids142(integer,uuid) to authenticated;
