-- Synthetic isolated read-list authorization fixture, never production data.
create schema auth;create schema private;
create table public.company_members(company_id uuid,user_id uuid,role text,employment_ended_at timestamptz);
create table public.user_profiles(user_id uuid,display_name text);
create table public.company_approval_assignees(company_id uuid,user_id uuid);
create table private.fixture_support166(user_id uuid,company_id uuid,full_access bool,live bool);
create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('fixture.actor',true),'')::uuid$$;
create function private.support_full_business146(cid uuid)returns bool language sql stable as $$select exists(select 1 from private.fixture_support166 where user_id=auth.uid()and company_id=cid and full_access and live)$$;
create view private.support_business_members146 as select company_id,user_id,case when user_id=auth.uid()and private.support_full_business146(company_id)then'admin'else role end as role,employment_ended_at from public.company_members where not exists(select 1 from private.fixture_support166 where user_id=auth.uid()and not live);
insert into public.company_members values
 ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','owner',null),
 ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000002','manager',null),
 ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000003','manager',null),
 ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000004','viewer',null),
 ('30000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000005','owner',null);
insert into private.fixture_support166 values
 ('10000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001',true,true),
 ('10000000-0000-0000-0000-000000000004','30000000-0000-0000-0000-000000000001',false,true);
create function public.check166(ok bool,label text)returns void language plpgsql as $$begin if ok is distinct from true then raise exception 'FAIL: %',label;end if;raise notice 'PASS: %',label;end$$;
