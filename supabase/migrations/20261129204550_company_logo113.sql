-- Small company branding is separate from company profiles and private billing.
create table private.company_logos113 (
 company_id uuid primary key references public.companies(id) on delete cascade,
 enabled boolean not null default false,
 image_base64 text,
 revision bigint not null default 0,
 updated_by uuid references auth.users(id) on delete set null,
 updated_at timestamptz not null default now(),
 check (image_base64 is null or (length(image_base64) between 8 and 180000 and image_base64 ~ '^[A-Za-z0-9+/=[:space:]]+$')),
 check (not enabled or image_base64 is not null)
);
alter table private.company_logos113 enable row level security;
revoke all on private.company_logos113 from public,anon,authenticated;

create function public.company_logos113() returns jsonb
language plpgsql security definer set search_path='' as $$
begin
 perform private.require_reauthentication_session();
 if private.account_access_allowed() is not true then raise sqlstate '42501'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('company_id',c.id,'company_name',c.name,
  'enabled',coalesce(l.enabled,false),'image_base64',l.image_base64,'revision',coalesce(l.revision,0)))
 from public.companies c left join private.company_logos113 l on l.company_id=c.id
 where exists(select 1 from public.company_members m where m.company_id=c.id
  and m.user_id=auth.uid() and m.employment_ended_at is null)), '[]'::jsonb);
end$$;
revoke all on function public.company_logos113() from public,anon;
grant execute on function public.company_logos113() to authenticated;

create function public.save_company_logo113(p_company_id uuid,p_enabled boolean,p_image_base64 text,p_expected_revision bigint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare current_revision bigint; image bytea;
begin
 perform private.require_reauthentication_session();
 if private.account_access_allowed() is not true or not exists(
  select 1 from public.company_members m where m.company_id=p_company_id and m.user_id=auth.uid()
  and m.employment_ended_at is null and m.role in ('owner','admin')) then raise sqlstate '42501'; end if;
 if p_enabled is null or p_expected_revision is null or p_expected_revision<0 or
  length(p_image_base64)>180000 or (p_enabled and p_image_base64 is null) then
  raise sqlstate '22023' using message='invalid_logo'; end if;
 if p_image_base64 is not null then
  image:=decode(p_image_base64,'base64');
  if length(image)>135000 or length(image)<8 or
   (substring(image from 1 for 8)<>decode('89504e470d0a1a0a','hex') and substring(image from 1 for 3)<>decode('ffd8ff','hex')) then
   raise sqlstate '22023' using message='invalid_logo_image'; end if;
 end if;
 -- Serialize first registration and updates; stale tabs never overwrite newer edits.
 perform pg_advisory_xact_lock(hashtextextended('company-logo113:'||p_company_id::text,0));
 select coalesce((select revision from private.company_logos113 where company_id=p_company_id),0) into current_revision;
 if current_revision<>p_expected_revision then raise sqlstate '40001' using message='logo_revision_changed'; end if;
 insert into private.company_logos113(company_id,enabled,image_base64,revision,updated_by)
 values(p_company_id,p_enabled,p_image_base64,current_revision+1,auth.uid())
 on conflict(company_id) do update set enabled=excluded.enabled,image_base64=excluded.image_base64,
 revision=excluded.revision,updated_by=excluded.updated_by,updated_at=clock_timestamp();
 return jsonb_build_object('company_id',p_company_id,'revision',current_revision+1);
end$$;
revoke all on function public.save_company_logo113(uuid,boolean,text,bigint) from public,anon;
grant execute on function public.save_company_logo113(uuid,boolean,text,bigint) to authenticated;
