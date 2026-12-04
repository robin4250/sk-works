-- Synthetic transaction only. Codes/passwords never printed; real preparations
-- and financial history are not selected or mutated.
begin;
do $fixture$
declare
 reviewer uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); source_cid uuid:=gen_random_uuid();
 target_cid uuid;partner uuid;trade uuid;source_worker uuid;target_worker uuid;recipient uuid;phone text;code1 text;code2 text;read_code text;issued jsonb;progress jsonb;company_before jsonb;worker_before jsonb;total_before bigint;denied boolean;n integer; k integer;
 emp uuid;ei uuid;ew uuid;result jsonb;prior_hash text;prior_status text;
begin
 perform set_config('request.jwt.claims','{}',true);
 insert into auth.users(id,aud,role,email,email_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(reviewer,'authenticated','authenticated',reviewer::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}'),(outsider,'authenticated','authenticated',outsider::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
 insert into auth.sessions(id,user_id,created_at,updated_at,not_after) values(sid,reviewer,clock_timestamp(),clock_timestamp(),clock_timestamp()+interval '1 hour');
 insert into public.companies(id,name) values(source_cid,'Synthetic source132');
 insert into public.company_members(company_id,user_id,role) values(source_cid,reviewer,'owner');
 insert into private.master_admins(user_id,enabled,note) values(reviewer,true,'synthetic transaction132');
 insert into private.company_review_verified_sessions(user_id,session_id,expires_at) values(reviewer,sid,clock_timestamp()+interval '1 hour');
 for k in 1..3 loop
  target_cid:=gen_random_uuid();recipient:=gen_random_uuid();
  phone:='8170'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
  perform set_config('request.jwt.claims','{}',true);
  insert into public.companies(id,name) values(target_cid,'Synthetic prepared132 '||k);
  insert into public.company_initial_setup_progress(company_id) values(target_cid) on conflict do nothing;
  insert into public.partner_companies(company_id,name) values(source_cid,'Synthetic partner132 '||k) returning id into partner;
  insert into public.workers(company_id,affiliation,name,status) values(source_cid,'employee','Synthetic source worker132','active') returning id into source_worker;
  insert into public.workers(company_id,affiliation,name,status) values(target_cid,'employee','Synthetic prepared worker132','active') returning id into target_worker;
  insert into public.trade_companies(company_id,name,trade_role,linked_company_id,link_status) values(source_cid,'Synthetic trade132 '||k,'subcontractor',target_cid,'linked') returning id into trade;
  insert into private.company_connections(parent_company_id,child_company_id,status,requested_by,responded_by,link_start_month) values(source_cid,target_cid,'accepted',reviewer,reviewer,date_trunc('month',current_date)::date);
  insert into special_partner_private.preparations(partner_id,source_company_id,trade_id,source_worker_id,company_name,representative_name,representative_phone,prepared_company_id,prepared_worker_id,state)
  values(partner,source_cid,trade,source_worker,'Synthetic prepared132 '||k,'Synthetic owner132',phone,target_cid,target_worker,'awaiting_owner');
  select to_jsonb(c) into company_before from public.companies c where id=target_cid;
  select to_jsonb(w)-'user_id'-'phone' into worker_before from public.workers w where id=target_worker;
  select count(*) into total_before from public.companies;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',reviewer,'role','authenticated','session_id',sid,'is_anonymous',false,'exp',extract(epoch from clock_timestamp()+interval '1 hour')::bigint)::text,true);
  denied:=false;begin perform public.prepared_company_invitation132(partner,false);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'read issued a code implicitly';end if;
  issued:=public.prepared_company_invitation132(partner,true);code1:=issued->>'code';
  read_code:=public.prepared_company_invitation132(partner,false)->>'code';
  if code1 !~ '^[a-f0-9]{48}$' or read_code<>code1 then raise exception 'code display/read mismatch';end if;
  code2:=public.prepared_company_invitation132(partner,true)->>'code';
  if code2=code1 or code2 !~ '^[a-f0-9]{48}$' then raise exception 'explicit resend did not rotate';end if;
  if (select count(*) from public.companies)<>total_before or (select state from special_partner_private.preparations where partner_id=partner)<>'awaiting_owner' then raise exception 'resend recreated a company or changed receipt state';end if;
  progress:=public.company_registration_progress132(source_cid);
  if not exists(select 1 from jsonb_array_elements(progress->'items') item where item->>'id'=partner::text and item->'prepared_code_available132'='true') then raise exception 'prepared row has no direct code actions';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'role','authenticated')::text,true);
  denied:=false;begin perform public.prepared_company_invitation132(partner,false);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'outsider read prepared secret';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('role','service_role')::text,true);
  denied:=false;begin perform public.invitation_preparation_context131(code1,'+'||phone);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'old code survived resend';end if;
  perform public.invitation_preparation_context131(code2,'+'||phone);
  insert into auth.users(id,aud,role,phone,phone_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
  values(recipient,'authenticated','authenticated',phone,clock_timestamp(),clock_timestamp(),clock_timestamp(),jsonb_build_object('sko_invitation_registration131',partner,'sko_invitation_code131',code2),'{}');
  if exists(select 1 from public.company_members where user_id=recipient) then raise exception 'prepared owner acquired membership before final approval';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',reviewer,'role','authenticated','session_id',sid,'is_anonymous',false,'exp',extract(epoch from clock_timestamp()+interval '1 hour')::bigint)::text,true);
  perform public.approve_invitation_final131(partner);
  perform public.approve_invitation_final131(partner);
  if not exists(select 1 from special_partner_private.preparations where partner_id=partner and state='claimed' and owner_user_id=recipient and prepared_company_id=target_cid and prepared_worker_id=target_worker) then raise exception 'wrong prepared company receipt';end if;
  if not exists(select 1 from public.company_members where company_id=target_cid and user_id=recipient and role::text='owner') then raise exception 'prepared owner membership missing';end if;
  if (select to_jsonb(c) from public.companies c where id=target_cid) is distinct from company_before or (select to_jsonb(w)-'user_id'-'phone' from public.workers w where id=target_worker) is distinct from worker_before then raise exception 'prepared company/history fields changed';end if;
  if (select count(*) from public.app_notifications where action_id=partner and action_key='invitation_final_completed131')<>1 then raise exception 'duplicate final completion notice';end if;
 end loop;
 -- Ordinary employee resend rotates only the alias, never the Auth password,
 -- role, worker binding or registration progress.
 emp:=gen_random_uuid();ei:=gen_random_uuid();
 phone:='8170'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
 perform set_config('request.jwt.claims','{}',true);
 insert into auth.users(id,aud,role,phone,phone_confirmed_at,encrypted_password,created_at,updated_at,raw_app_meta_data,raw_user_meta_data) values(emp,'authenticated','authenticated',phone,clock_timestamp(),'synthetic-unchanged-hash',clock_timestamp(),clock_timestamp(),'{}','{}');
 insert into public.workers(company_id,affiliation,name,status,user_id) values(source_cid,'employee','Synthetic employee132','active',emp) returning id into ew;
 insert into public.employee_registration_invites(id,company_id,worker_id,auth_user_id,name,phone_e164,created_by,requested_role,status) values(ei,source_cid,ew,emp,'Synthetic employee132','+'||phone,reviewer,'viewer','invited');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',reviewer,'role','authenticated','session_id',sid,'is_anonymous',false,'exp',extract(epoch from clock_timestamp()+interval '1 hour')::bigint)::text,true);
 code1:=public.employee_invitation_resend132(ei)->>'code';code2:=public.employee_invitation_resend132(ei)->>'code';
 if code1=code2 or (select encrypted_password from auth.users where id=emp)<>'synthetic-unchanged-hash' or not exists(select 1 from public.employee_registration_invites where id=ei and requested_role='viewer' and status='invited' and auth_user_id=emp and worker_id=ew) then raise exception 'employee initial resend changed password/progress/role';end if;
 perform set_config('request.jwt.claims','{}',true);
end $fixture$;
select 'prepared company direct codes, explicit rotation, final receipt/history preservation and employee resend passed' result;
rollback;
