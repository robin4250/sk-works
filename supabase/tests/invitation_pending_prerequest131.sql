-- Transaction-only synthetic fixture. Never persist Auth users or read/print
-- employee details. A real authenticated role, not a privileged DO query, checks
-- the ordinary Data API access boundary.
begin;
do $setup$
declare
 actor uuid:=gen_random_uuid(); recipient uuid:=gen_random_uuid();
 company uuid:=gen_random_uuid(); invitation uuid:=gen_random_uuid(); issued jsonb;
 phone text:='+8170'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
begin
 insert into auth.users(id,aud,role,email,email_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(actor,'authenticated','authenticated',actor::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
 insert into public.companies(id,name) values(company,'Synthetic RLS invitation 131 fixture');
 insert into public.company_members(company_id,user_id,role) values(company,actor,'owner');
 issued:=private.issue_invitation131(invitation,'sko',company,actor,'Synthetic recipient',phone,'owner');
 insert into auth.users(id,aud,role,phone,phone_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(recipient,'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),clock_timestamp(),
   jsonb_build_object('sko_invitation_registration131',invitation,'sko_invitation_code131',issued->>'code'),'{}');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',recipient,'role','authenticated','is_anonymous',false)::text,true);
end $setup$;
set local role authenticated;
do $check$
declare denied boolean:=false; state jsonb;
begin
 perform set_config('request.method','POST',true);
 perform set_config('request.path','/rpc/invitation_registration_gate131',true);
 perform private.check_account_access();
 perform set_config('request.path','/rpc/prepare_legacy_invitation131',true);
 perform private.check_account_access();
 for state in select jsonb_build_object('method',m,'path',p) from (values ('GET','/rpc/invitation_registration_gate131'),('POST','/rpc/create_company'),('POST','/rpc/invitation_registration_gate131/'),('POST','/rpc/invitation_registration_gate131_extra'),('POST','/companies')) routes(m,p) loop
  perform set_config('request.method',state->>'method',true);
  perform set_config('request.path',state->>'path',true);
  denied:=false;begin perform private.check_account_access();exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'pre-request route escaped its exact allowlist';end if;
 end loop;
 perform set_config('request.method','POST',true);
 perform set_config('request.path','/rpc/invitation_registration_gate131',true);
 if current_user<>'authenticated' then raise exception 'RLS test must use authenticated role';end if;
 state:=public.invitation_registration_gate131();
 if state->>'status'<>'approval_pending' or (state->>'has_existing_access')::boolean then raise exception 'pending gate isolation failed';end if;
 if exists(select 1 from public.companies) or exists(select 1 from public.company_members) or exists(select 1 from public.workers) then raise exception 'pending recipient can read company data';end if;
 begin perform public.create_company('Must not be created');exception when insufficient_privilege then denied:=true;end;
 if not denied then raise exception 'pending recipient bypassed approval through create_company';end if;
 denied:=false;
 begin perform public.complete_invitation_preparation131((state->>'request_id')::uuid);exception when insufficient_privilege then denied:=true;end;
 if not denied then raise exception 'unused complete RPC remains accessible';end if;
end $check$;
reset role;
do $restrict$
declare request_id uuid:=gen_random_uuid();
begin
 insert into private.account_deletion_requests(id,user_id,policy_version,due_at)
 values(request_id,auth.uid(),'synthetic-prerequest131',clock_timestamp()+interval '1 day');
 insert into private.account_deletion_jobs(id,target_user_id,policy_version,reviewed_plan_digest,state)
 values(request_id,auth.uid(),'synthetic-prerequest131',repeat('a',64),'failed');
 insert into private.account_deletion_access_restrictions(user_id,job_id)
 select auth.uid(),id from private.account_deletion_jobs where target_user_id=auth.uid();
end $restrict$;
set local role authenticated;
do $deleted$
declare denied boolean:=false;
begin
 perform set_config('request.method','POST',true);
 perform set_config('request.path','/rpc/invitation_registration_gate131',true);
 begin perform private.check_account_access();exception when insufficient_privilege then denied:=true;end;
 if not denied then raise exception 'deletion restriction bypassed by pending gate exception';end if;
end $deleted$;
reset role;
select 'Authenticated pending gate: exact POST allowlist, business RLS isolation and deletion restriction passed' result;
rollback;
