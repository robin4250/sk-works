-- Exercise Auth Admin's actual INSERT -> confirm -> metadata UPDATE sequence.
-- All fixtures and notification rows are rolled back, with no printed secrets.
begin;
do $fixture$
declare
 actor uuid:=gen_random_uuid(); recipient uuid:=gen_random_uuid(); unbound uuid:=gen_random_uuid();
 company uuid:=gen_random_uuid(); invitation uuid:=gen_random_uuid(); second_invitation uuid:=gen_random_uuid();
 issued jsonb; reservation jsonb; denied boolean;
 phone text:='+8170'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
 phone2 text:='+8180'||lpad((10000000+floor(random()*89999999))::bigint::text,8,'0');
begin
 insert into auth.users(id,aud,role,email,email_confirmed_at,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(actor,'authenticated','authenticated',actor::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}'),
 (unbound,'authenticated','authenticated',unbound::text||'@fixture.invalid',clock_timestamp(),clock_timestamp(),clock_timestamp(),'{}','{}');
 insert into public.companies(id,name) values(company,'Synthetic auth reservation 131 fixture');
 insert into public.company_members(company_id,user_id,role) values(company,actor,'owner');
 issued:=private.issue_invitation131(invitation,'sko',company,actor,'Synthetic recipient',phone,'owner');
 perform set_config('request.jwt.claims',jsonb_build_object('role','service_role')::text,true);
 reservation:=public.reserve_invitation_auth131(issued->>'code',phone,recipient);
 if reservation->>'user_id'<>recipient::text then raise exception 'reserved UUID mismatch';end if;
 denied:=false;
 begin
  insert into auth.users(id,aud,role,phone,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
  values(gen_random_uuid(),'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),'{}','{}');
 exception when insufficient_privilege then denied:=true;end;
 if not denied then raise exception 'reservation accepted a different user';end if;
 insert into auth.users(id,aud,role,phone,created_at,updated_at,raw_app_meta_data,raw_user_meta_data)
 values(recipient,'authenticated','authenticated',ltrim(phone,'+'),clock_timestamp(),clock_timestamp(),'{"provider":"phone","providers":["phone"]}','{}');
 update auth.users set phone_confirmed_at=clock_timestamp() where id=recipient;
 update auth.users set raw_app_meta_data=raw_app_meta_data||jsonb_build_object('sko_invitation_registration131',invitation,'sko_invitation_code131',issued->>'code') where id=recipient;
 if (select state from private.invitation_registrations131 where id=invitation)<>'pending_approval' then raise exception 'two-stage Auth creation failed';end if;
 if exists(select 1 from auth.users where id=recipient and raw_app_meta_data ? 'sko_invitation_code131') then raise exception 'secret persisted in Auth metadata';end if;
 -- A pre-existing email account cannot gain company access by attaching the
 -- invited phone later, without completing this invitation's broker flow.
 perform private.issue_invitation131(second_invitation,'sko',company,actor,'Synthetic unbound recipient',phone2,'owner');
 update auth.users set phone=ltrim(phone2,'+'),phone_confirmed_at=clock_timestamp() where id=unbound;
 if private.invitation_account_ready131(unbound) then raise exception 'unbound confirmed phone bypass';end if;
 update private.invitation_registrations131 set state='rejected' where id=invitation;
 if private.invitation_account_ready131(recipient) then raise exception 'rejected new account was reopened';end if;
end $fixture$;
set constraints all immediate;
select 'Auth reservation, two-stage creation, unbound phone and rejection guards passed' result;
rollback;
