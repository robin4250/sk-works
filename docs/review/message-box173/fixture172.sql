\set ON_ERROR_STOP on
create schema private;create schema auth;create schema storage;
create extension pgcrypto;
create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('test.actor',true),'')::uuid$$;
create table public.companies(id uuid primary key,name text);
create table public.company_members(company_id uuid,user_id uuid,role text,employment_ended_at timestamptz);
create table public.user_profiles(user_id uuid,display_name text);
create table private.support_sub_ids142(id uuid primary key,company_id uuid,auth_user_id uuid,display_name text,company_state text,created_at timestamptz default now());
create function private.is_support_identity165(actor uuid)returns bool language sql stable as $$select exists(select 1 from private.support_sub_ids142 where auth_user_id=actor)$$;
create function private.require_reauthentication_session()returns uuid language plpgsql stable as $$begin if auth.uid()is null or current_setting('test.session',true)='revoked'then raise insufficient_privilege;end if;return 'aaaaaaaa-aaaa-4aaa-aaaa-aaaaaaaaaaaa'::uuid;end$$;
create function public.account_server_access_allowed(actor uuid)returns bool language sql stable as $$select actor=auth.uid() and coalesce(current_setting('test.account',true),'on')<>'blocked'$$;
create function private.secondary_ticket_valid165(actor uuid,sid uuid)returns bool language sql stable as $$select actor=auth.uid()and coalesce(current_setting('test.verified',true),'true')='true'$$;
create function private.support_business_ready146(sub uuid)returns bool language sql stable as $$select exists(select 1 from private.support_sub_ids142 where id=sub and company_state='enabled')and coalesce(current_setting('test.approved',true),'true')='true'$$;
create table storage.buckets(id text primary key,name text,public bool,file_size_limit bigint,allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text,name text,metadata jsonb);
alter table storage.objects enable row level security;
grant usage on schema public,private,auth,storage to authenticated;
grant select,insert on storage.objects to authenticated;

create table private.support_main_sub_links142(sub_id uuid,main_id uuid,link_state text);
create table private.support_main_identities142(id uuid,auth_user_id uuid,registration_state text);
