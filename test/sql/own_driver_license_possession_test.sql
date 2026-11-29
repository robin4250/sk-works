\set ON_ERROR_STOP on
create schema auth;create schema private;
create role anon;create role authenticated;
grant usage on schema auth,private to authenticated,anon;
create function auth.uid() returns uuid language sql as $$select nullif(current_setting('fixture.actor',true),'')::uuid$$;
create function private.require_reauthentication_session() returns uuid language plpgsql as $$begin
 if auth.uid() is null then raise exception 'No session' using errcode='42501';end if;
 return '90000000-0000-0000-0000-000000000099'::uuid;end$$;
create function private.account_access_allowed() returns boolean language sql as $$select coalesce(current_setting('fixture.allowed',true),'true')='true'$$;
create table public.workers(id uuid primary key,company_id uuid,user_id uuid,status text,affiliation text);
create table public.company_members(company_id uuid,user_id uuid,employment_ended_at timestamptz);
create table public.document_requirements(id uuid primary key,company_id uuid,is_active boolean,name text,scope text);
create table public.worker_document_statuses(company_id uuid,worker_id uuid,requirement_id uuid,attachment_path text,attachment_paths jsonb);
create table private.worker_document_exemptions(company_id uuid,worker_id uuid,requirement_id uuid,active boolean,version bigint,reason text,changed_by uuid,session_id uuid,changed_at timestamptz,primary key(company_id,worker_id,requirement_id));
create table private.worker_document_exemption_events(company_id uuid,worker_id uuid,requirement_id uuid,previous jsonb,current jsonb,changed_at timestamptz);
\ir ../../supabase/migrations/20261120221000_own_driver_license_possession.sql
insert into workers values('90000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-000000000002','90000000-0000-0000-0000-000000000001','active','employee');
insert into company_members values('90000000-0000-0000-0000-000000000002','90000000-0000-0000-0000-000000000001',null);
insert into document_requirements values('90000000-0000-0000-0000-000000000004','90000000-0000-0000-0000-000000000002',true,'運転免許証','internal');
create function pg_temp.command(p_has boolean,p_version bigint)returns jsonb language sql as $$
 select public.set_own_driver_license_possession('90000000-0000-0000-0000-000000000002','90000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-000000000004',p_has,p_version)$$;
select set_config('fixture.actor','90000000-0000-0000-0000-000000000001',false);
set role authenticated;
do $$declare receipt jsonb;begin
 receipt:=pg_temp.command(false,0);
 assert receipt->'item'->>'active'='true';assert receipt->'item'->>'version'='1';
 assert not (receipt->'item' ? 'changed_by');assert not (receipt->'item' ? 'session_id');
end$$;
reset role;
do $$begin
 assert (select count(*)=1 from private.worker_document_exemption_events);
 assert not exists(select from worker_document_statuses);
end$$;
do $$begin begin perform pg_temp.command(false,0);raise exception 'stale accepted';exception when serialization_failure then null;end;end$$;
do $$begin begin perform pg_temp.command(false,1);raise exception 'unchanged accepted';exception when invalid_parameter_value then null;end;end$$;
select pg_temp.command(true,1);
do $$begin assert (select active=false and version=2 from private.worker_document_exemptions);assert (select count(*)=2 from private.worker_document_exemption_events);end$$;
-- An existing license is retained and cannot be declared absent.
insert into worker_document_statuses values('90000000-0000-0000-0000-000000000002','90000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-000000000004','retained/license.pdf',null);
do $$begin begin perform pg_temp.command(false,2);raise exception 'saved license overwritten';exception when object_not_in_prerequisite_state then null;end;assert (select attachment_path='retained/license.pdf' from worker_document_statuses);end$$;
delete from worker_document_statuses;
-- A non-array legacy field is safe to inspect.
insert into worker_document_statuses values('90000000-0000-0000-0000-000000000002','90000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-000000000004',null,'null'::jsonb);
select pg_temp.command(false,2);
-- A photo write cannot override active self-declared absence.
do $$begin begin
 update worker_document_statuses set attachment_path='new/license.pdf';
 raise exception 'photo write accepted during not-held';
 exception when object_not_in_prerequisite_state then null;end;
 assert (select attachment_path is null from worker_document_statuses);
end$$;
update private.worker_document_exemptions set reason='管理者判断',changed_by='90000000-0000-0000-0000-000000000088';
do $$begin begin perform pg_temp.command(true,3);raise exception 'admin exemption revoked';exception when insufficient_privilege then null;end;assert (select active from private.worker_document_exemptions);end$$;
update workers set status='inactive';
do $$begin begin perform pg_temp.command(false,3);raise exception 'inactive accepted';exception when insufficient_privilege then null;end;end$$;
update workers set status='active';update company_members set employment_ended_at=now();
do $$begin begin perform pg_temp.command(false,3);raise exception 'ended accepted';exception when insufficient_privilege then null;end;end$$;
update company_members set employment_ended_at=null;update document_requirements set name='資格証';
do $$begin begin perform pg_temp.command(false,3);raise exception 'other requirement accepted';exception when insufficient_privilege then null;end;end$$;
update document_requirements set name='運転免許証',scope='upstream';
do $$begin begin perform pg_temp.command(false,3);raise exception 'upstream accepted';exception when insufficient_privilege then null;end;end$$;
select set_config('fixture.actor','90000000-0000-0000-0000-000000000055',false);
do $$begin begin perform pg_temp.command(false,3);raise exception 'another actor accepted';exception when insufficient_privilege then null;end;end$$;
select set_config('fixture.actor','',false);
do $$begin begin perform pg_temp.command(false,3);raise exception 'anonymous accepted';exception when insufficient_privilege then null;end;end$$;
do $$begin
 assert not has_function_privilege('anon','public.set_own_driver_license_possession(uuid,uuid,uuid,boolean,bigint)','execute');
 assert not has_function_privilege('anon','private.set_own_driver_license_possession(uuid,uuid,uuid,boolean,bigint)','execute');
 assert has_function_privilege('authenticated','public.set_own_driver_license_possession(uuid,uuid,uuid,boolean,bigint)','execute');
 assert (select count(*)=3 from private.worker_document_exemption_events);
end$$;
-- Re-run the attachment boundary with production-shaped text[] rather than
-- the legacy/malformed JSON fixture. No document or bank values are fabricated.
create function pg_temp.fixture_paths(v jsonb) returns text[] language sql immutable as $$
 select coalesce(array_agg(x),'{}'::text[]) from jsonb_array_elements_text(v) x $$;
alter table worker_document_statuses alter column attachment_paths type text[] using
 case when jsonb_typeof(attachment_paths)='array' then pg_temp.fixture_paths(attachment_paths) else '{}'::text[] end;
select set_config('fixture.actor','90000000-0000-0000-0000-000000000001',false);
update document_requirements set scope='internal';
update private.worker_document_exemptions set active=false,reason='本人申告：運転免許証未所持',changed_by='90000000-0000-0000-0000-000000000001';
select pg_temp.command(false,3);
do $$begin begin
 update worker_document_statuses set attachment_paths=array['new/license.pdf'];
 raise exception 'array photo write accepted during not-held';
 exception when object_not_in_prerequisite_state then null;end;
 assert (select attachment_paths='{}'::text[] from worker_document_statuses);
end$$;
select pg_temp.command(true,4);
update worker_document_statuses set attachment_paths=array['retained/production-license.pdf'];
do $$begin begin
 perform pg_temp.command(false,5);raise exception 'saved array license overwritten';
 exception when object_not_in_prerequisite_state then null;end;
 assert (select attachment_paths=array['retained/production-license.pdf'] from worker_document_statuses);
 assert (select count(*)=5 from private.worker_document_exemption_events);
end$$;
select 'PASS: possession, revoke, receipt scope, stale/duplicate, saved attachment, legacy JSON, production text[] paths, admin preservation, retired/ended, requirement/actor/anon and ACL checks' as result;
