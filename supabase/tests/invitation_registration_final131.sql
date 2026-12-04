-- Run as a privileged test connection. All records are synthetic and rolled
-- back; no actual employee, company, code or password is selected or printed.
begin;
do $fixture$
declare
 reviewer uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); cid uuid:=gen_random_uuid();
 uid uuid; wid uuid; iid uuid; contact uuid; kinds text[]:=array['employee','viewer','sko','trade']; kind text;
 phone text; code text; issued jsonb; reviewed jsonb; before_count integer; after_count integer; denied boolean;
begin
 perform set_config('request.jwt.claims','{}',true);
 insert into auth.users(id,aud,role,email,email_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(reviewer,'authenticated','authenticated',reviewer::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}'),
 (outsider,'authenticated','authenticated',outsider::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
 insert into auth.sessions(id,user_id,created_at,updated_at,not_after) values(sid,reviewer,clock_timestamp(),clock_timestamp(),clock_timestamp()+interval '1 hour');
 insert into public.companies(id,name) values(cid,'Synthetic invitation 131 fixture');
 insert into public.company_members(company_id,user_id,role) values(cid,reviewer,'owner');
 insert into private.master_admins(user_id,enabled,note) values(reviewer,true,'transaction fixture only');
 insert into private.company_review_verified_sessions(user_id,session_id,expires_at) values(reviewer,sid,clock_timestamp()+interval '10 minutes');
 foreach kind in array kinds loop
  uid:=gen_random_uuid();iid:=gen_random_uuid();wid:=null;contact:=null;
  phone:='+8170'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
  perform set_config('request.jwt.claims',jsonb_build_object('sub',reviewer,'role','authenticated','session_id',sid,'is_anonymous',false)::text,true);
  if kind in ('employee','viewer') then
   insert into auth.users(id,aud,role,phone,phone_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
   values(uid,'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
   insert into public.workers(company_id,affiliation,name,phone,status,user_id) values(cid,'employee','Synthetic recipient',phone,'active',uid) returning id into wid;
   insert into public.employee_registration_invites(id,company_id,worker_id,auth_user_id,name,phone_e164,created_by,requested_role,status)
   values(iid,cid,wid,uid,'Synthetic recipient',phone,reviewer,case when kind='viewer' then 'reader' else 'viewer' end,'invited');
   issued:=public.employee_invitation_code131(iid);code:=issued->>'code';
  elsif kind='sko' then
   issued:=public.submit_company_invitation131(cid,'Synthetic recipient',phone);iid:=(issued->>'id')::uuid;code:=issued->>'code';
  else
   insert into public.trade_companies(company_id,name,trade_role,representative_phone) values(cid,'Synthetic trade recipient','customer',phone) returning id into contact;
   code:=public.prepare_trade_company_invitation131(contact,'customer',phone,date_trunc('month',current_date)::date);
   select id into iid from private.invitation_registrations131 where code_digest=encode(sha256(convert_to(code,'UTF8')),'hex');
  end if;
  if code !~ '^[a-f0-9]{48}$' or (select state from private.invitation_registrations131 where id=iid)<>'pending_registration' then raise exception 'issue state failed for %',kind;end if;
  if exists(select 1 from public.app_notifications where action_id=iid and action_key='invitation_final_approval131') then raise exception 'notified before recipient preparation';end if;
  -- Wrong phone has no access to the invitation, even through the service broker.
  perform set_config('request.jwt.claims',jsonb_build_object('role','service_role')::text,true);
  denied:=false;begin perform public.invitation_preparation_context131(code,'+819000000000');exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'phone mismatch accepted';end if;
  if kind in ('employee','viewer') and (public.invitation_preparation_context131(code,phone)->>'can_set_password')::boolean then raise exception 'real existing Auth was misclassified as a placeholder';end if;
  if kind in ('employee','viewer') then
   update auth.users set raw_app_meta_data=raw_app_meta_data||jsonb_build_object('sko_invitation_registration131',iid,'sko_invitation_code131',code) where id=uid;
  else
   -- Markerless signup is denied. A protected Auth Admin bind prepares the
   -- registration atomically but grants no membership.
   denied:=false;begin
    insert into auth.users(id,aud,role,phone,phone_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
    values(uid,'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
   exception when insufficient_privilege then denied:=true;end;
   if not denied then raise exception 'raw signup bypass accepted';end if;
   insert into auth.users(id,aud,role,phone,phone_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
   values(uid,'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),clock_timestamp(),jsonb_build_object('sko_invitation_registration131',iid,'sko_invitation_code131',code),'{}');
  end if;
  if exists(select 1 from public.company_members where user_id=uid) then raise exception 'premature membership';end if;
  if exists(select 1 from auth.users where id=uid and raw_app_meta_data ? 'sko_invitation_code131') then raise exception 'code leaked into Auth metadata';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
  if public.invitation_registration_gate131()->>'status'<>'approval_pending' or private.account_access_allowed() then raise exception 'pending account was not blocked';end if;
  denied:=false;begin perform public.create_company('Must not be created');exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'pending create_company bypass';end if;
  denied:=false;begin perform public.approve_invitation_final131(iid);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'self approval accepted';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'role','authenticated')::text,true);
  denied:=false;begin perform public.invitation_final_notice131(iid);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'nonreviewer received notice details';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',reviewer,'role','authenticated','session_id',sid,'is_anonymous',false)::text,true);
  update private.invitation_registrations131 set expires_at=clock_timestamp()-interval '1 minute' where id=iid;
  denied:=false;begin perform public.approve_invitation_final131(iid);exception when insufficient_privilege then denied:=true;end;
  if not denied then raise exception 'expired approval accepted';end if;
  update private.invitation_registrations131 set expires_at=clock_timestamp()+interval '1 day' where id=iid;
  if kind='sko' then
   delete from private.company_review_verified_sessions where user_id=reviewer and session_id=sid;
   denied:=false;begin perform public.approve_invitation_final131(iid);exception when insufficient_privilege then denied:=true;end;
   if not denied then raise exception 'master stepup bypass';end if;
   insert into private.company_review_verified_sessions(user_id,session_id,expires_at) values(reviewer,sid,clock_timestamp()+interval '10 minutes');
  end if;
  reviewed:=public.approve_invitation_final131(iid);
  if reviewed->>'state'<>'approved' then raise exception 'approval failed';end if;
  select count(*) into before_count from public.app_notifications where action_id=iid and action_key='invitation_final_completed131';
  perform public.approve_invitation_final131(iid);
  select count(*) into after_count from public.app_notifications where action_id=iid and action_key='invitation_final_completed131';
  if before_count<>1 or after_count<>before_count then raise exception 'completion notification duplicated';end if;
  if kind in ('employee','viewer') and not exists(select 1 from public.company_members where company_id=cid and user_id=uid and role::text=case when kind='viewer' then 'viewer' else 'worker' end) then raise exception 'employee/viewer role not retained';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
  if public.invitation_registration_gate131()->>'status'<>'approved' or not private.account_access_allowed() then raise exception 'approved access not restored';end if;
  if kind in ('sko','trade') then perform public.create_company('Synthetic approved recipient company');end if;
 end loop;
 perform set_config('request.jwt.claims','{}',true);
end $fixture$;
select 'four invitation kinds, preparation guards, final approval and idempotency passed' as result;
rollback;
