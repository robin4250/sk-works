-- Derived images only. No public/client grants; originals stay in their existing buckets.
create schema if not exists document_thumbnail109_private;
revoke all on schema document_thumbnail109_private from public, anon, authenticated;
grant usage on schema document_thumbnail109_private to service_role;
create table document_thumbnail109_private.cache (
 bucket text not null check(bucket in ('worker-documents','qualification-certificates')),
 path text not null check(length(path) between 1 and 1024),
 version text not null check(octet_length(version)<=8192),
 jpeg bytea not null check(octet_length(jpeg) between 1 and 160000),
 created_at timestamptz not null default now(), primary key(bucket,path)
);
alter table document_thumbnail109_private.cache enable row level security;
revoke all on document_thumbnail109_private.cache from public,anon,authenticated;
grant select,insert,update on document_thumbnail109_private.cache to service_role;
create function public.document_thumbnail_cache109(p_action text,p_bucket text,p_path text,p_version text,p_jpeg text default null)
returns text language plpgsql security invoker set search_path='' as $$
declare result text;
begin
 if current_user<>'service_role' then raise insufficient_privilege;end if;
 if p_action='get' then
  select encode(c.jpeg,'base64') into result from document_thumbnail109_private.cache c
   where c.bucket=p_bucket and c.path=p_path and c.version=p_version;
 elsif p_action='put' then
  insert into document_thumbnail109_private.cache(bucket,path,version,jpeg)
   values(p_bucket,p_path,p_version,decode(p_jpeg,'base64'))
   on conflict(bucket,path)do update set version=excluded.version,jpeg=excluded.jpeg,created_at=now();
 else raise invalid_parameter_value;end if;
 return result;
end $$;
revoke all on function public.document_thumbnail_cache109(text,text,text,text,text) from public,anon,authenticated;
grant execute on function public.document_thumbnail_cache109(text,text,text,text,text) to service_role;
