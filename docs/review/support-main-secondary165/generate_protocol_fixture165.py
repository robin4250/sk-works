from pathlib import Path
import json,re
base=Path('work/sko-legacy-onboarding-recovery')
a={r['name']:r['definition'] for r in json.loads((base/'docs/review/support-main-secondary165-baseline.json').read_text())}
sql='''
create schema auth;create schema private;create schema extensions;
create extension pgcrypto with schema extensions;
create type public.app_role as enum('owner','admin','manager','employee','viewer');
create table auth.users(id uuid primary key,deleted_at timestamptz,is_anonymous bool default false,banned_until timestamptz,raw_app_meta_data jsonb default '{}'::jsonb);
create table auth.sessions(id uuid primary key,user_id uuid references auth.users,not_after timestamptz);
create function auth.jwt()returns jsonb language sql stable as $$select current_setting('request.jwt.claims',true)::jsonb$$;
create function auth.uid()returns uuid language sql stable as $$select (auth.jwt()->>'sub')::uuid$$;
create table public.companies(id uuid primary key);
create table public.company_members(company_id uuid,user_id uuid,role public.app_role,created_at timestamptz default now(),employment_ended_at timestamptz);
create table public.user_secondary_credentials(user_id uuid primary key,password_hash text,failed_attempts int default 0,locked_until timestamptz,updated_at timestamptz);
create table private.account_deletion_access_restrictions(user_id uuid);
create table private.support_sub_ids142(id uuid primary key,company_id uuid,auth_user_id uuid,company_state text,registration_state text,credential_state text,company_approved_at timestamptz,requested_role text);
create table private.support_main_sub_links142(sub_id uuid,main_id uuid,link_state text);
create table private.support_main_identities142(id uuid primary key,auth_user_id uuid,registration_state text);
create table private.support_business_activation143(sub_id uuid,activated_at timestamptz);
create table private.support_company_settings142(company_id uuid,enabled bool);
create function private.support_approval_valid147(uuid,uuid)returns bool language sql as $$select true$$;
create function private.support_profile147(uuid)returns text language sql as $$select 'fixture-approved'::text$$;
create function private.invitation_account_ready131(uuid)returns bool language sql as $$select true$$;
create function private.current_auth_session_active138()returns bool language sql as $$select exists(select 1 from auth.sessions where id=(auth.jwt()->>'session_id')::uuid and user_id=auth.uid() and(not_after is null or not_after>clock_timestamp()))$$;
create function private.account_deletion_barrier_key(uuid)returns bigint language sql as $$select hashtextextended($1::text,0)$$;
create function private.support_subject_allowed143()returns bool language sql as $$select true$$;
create function private.support_full_business146(uuid)returns bool language sql as $$select false$$;
create function private.account_access_allowed()returns bool language sql as $$select private.current_auth_session_active138() and private.support_subject_allowed143()$$;
create function private.check_account_access()returns void language plpgsql as $$begin if private.account_access_allowed() is not true and not (false) then raise sqlstate '42501';end if;end$$;
'''
sql+=a['private.require_reauthentication_session()']+';\n'+a['public.verify_secondary_password(text)'] if 'public.verify_secondary_password(text)' in a else ''
# Baseline names use unqualified public names.
if 'private.require_reauthentication_session()' not in sql:
 sql+=a['private.require_reauthentication_session()']+';\n'
sql+=a['verify_secondary_password(text)']+';\n'+a['private.support_business_ready146(uuid)']+';\n'
sql+='''create function private.prepare_support_login146(p_sub_id uuid)returns jsonb language plpgsql as $$
declare s private.support_sub_ids142;begin
 select x.*into s from private.support_sub_ids142 x join private.support_main_sub_links142 l on l.sub_id=x.id join private.support_main_identities142 m on m.id=l.main_id where x.id=p_sub_id and m.auth_user_id=auth.uid()and l.link_state='approved'and private.support_business_ready146(x.id);
 if not found then raise sqlstate '42501';end if;
 return jsonb_build_object('protocol','sko-support-login-v1','main_actor_id',auth.uid(),'main_session_id',auth.jwt()->>'session_id','company_id',s.company_id,'sub_id',s.id,'support_actor_id',s.auth_user_id);
end$$;
'''
m=(base/'supabase/migrations/20261205181710_support_main_secondary_bridge165.sql').read_text()
# Local standalone fixture uses exact core protocol and production readiness;
# hook serialization/dependency transformation checked separately, not deployed.
m=m[:m.index('-- Fingerprint reads and their existing authorization checks remain paired.')]
m=re.sub(r"if md5\(pg_get_functiondef\('public.verify_secondary_password\(text\)'::regprocedure\)\)<>'.*?' then raise exception 'support165 verifier drift';end if;",'',m)
m=re.sub(r"if md5\(definition\)<>'.*?' then raise exception 'support165 readiness drift';end if;",'',m)
m=re.sub(r"if md5\(d\)<>'.*?'then raise exception 'support165 account hook drift';end if;",'',m)
sql+=m
Path('work/sko-support165/protocol_fixture165.sql').write_text(sql)
print('Standalone synthetic fixture generated; production drift guards unchanged.')
