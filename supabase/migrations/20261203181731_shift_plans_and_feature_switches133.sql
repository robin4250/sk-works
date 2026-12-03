-- Plans are separate from actual attendance and financial source tables.
create schema if not exists shift_plan133_private;
revoke all on schema shift_plan133_private from public,anon;
grant usage on schema shift_plan133_private to authenticated;
create table shift_plan133_private.plans (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id),
 worker_id uuid not null references public.workers(id), site_id uuid not null references public.sites(id),
 work_date date not null, start_minute integer not null check(start_minute between 0 and 1439),
 end_minute integer not null check(end_minute between 0 and 1439 and end_minute<>start_minute),
 memo text not null default '' check(char_length(memo)<=2000), revision integer not null default 1 check(revision>0),
 deleted boolean not null default false, created_by uuid not null, updated_by uuid not null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create unique index shift_plan133_one_day on shift_plan133_private.plans(company_id,worker_id,work_date) where not deleted;
create index shift_plan133_month on shift_plan133_private.plans(company_id,work_date) where not deleted;
create table shift_plan133_private.history (
 id bigint generated always as identity primary key, plan_id uuid not null references shift_plan133_private.plans(id),
 actor_id uuid not null, operation text not null, before_row jsonb, after_row jsonb not null, created_at timestamptz not null default now()
);
create table shift_plan133_private.pending_notice (
 plan_id uuid not null references shift_plan133_private.plans(id), worker_id uuid not null references public.workers(id),
 company_id uuid not null, title text not null, body text not null, primary key(plan_id,worker_id)
);
alter table shift_plan133_private.plans enable row level security;
alter table shift_plan133_private.history enable row level security;
alter table shift_plan133_private.pending_notice enable row level security;
revoke all on all tables in schema shift_plan133_private from public,anon,authenticated;
revoke all on all sequences in schema shift_plan133_private from public,anon,authenticated;

create function shift_plan133_private.deliver(p_plan uuid,p_worker uuid) returns void
language plpgsql security definer set search_path='' as $$
declare n shift_plan133_private.pending_notice%rowtype; recipient uuid;
begin
 select * into n from shift_plan133_private.pending_notice where plan_id=p_plan and worker_id=p_worker for update;
 if not found then return;end if;
 select w.user_id into recipient from public.workers w join public.company_members cm on cm.user_id=w.user_id and cm.company_id=w.company_id
 where w.id=p_worker and w.company_id=n.company_id and w.status='active' and cm.employment_ended_at is null;
 if recipient is null then return;end if;
 insert into public.app_notifications(company_id,recipient_user_id,kind,title,body,action_key,action_id)
 values(n.company_id,recipient,'info',n.title,n.body,'shift_plan133',p_plan);
 delete from shift_plan133_private.pending_notice where plan_id=p_plan and worker_id=p_worker;
end $$;
revoke all on function shift_plan133_private.deliver(uuid,uuid) from public,anon,authenticated;

create function shift_plan133_private.notify(p_plan uuid,p_worker uuid,p_company uuid,p_title text,p_body text) returns void
language plpgsql security definer set search_path='' as $$begin
 insert into shift_plan133_private.pending_notice(plan_id,worker_id,company_id,title,body)
 values(p_plan,p_worker,p_company,p_title,p_body)
 on conflict(plan_id,worker_id) do update set title=excluded.title,body=excluded.body;
 perform shift_plan133_private.deliver(p_plan,p_worker);
end $$;
revoke all on function shift_plan133_private.notify(uuid,uuid,uuid,text,text) from public,anon,authenticated;

create function shift_plan133_private.deliver_linked() returns trigger
language plpgsql security definer set search_path='' as $$
declare row record;
begin
 if tg_table_name='workers' then
  for row in select plan_id,worker_id from shift_plan133_private.pending_notice where worker_id=new.id loop
   perform shift_plan133_private.deliver(row.plan_id,row.worker_id);
  end loop;
 else
  for row in select n.plan_id,n.worker_id from shift_plan133_private.pending_notice n join public.workers w on w.id=n.worker_id
   where w.user_id=new.user_id and w.company_id=new.company_id loop
   perform shift_plan133_private.deliver(row.plan_id,row.worker_id);
  end loop;
 end if;
 return new;
end $$;
revoke all on function shift_plan133_private.deliver_linked() from public,anon,authenticated;
create trigger shift_plan133_worker_link after update of user_id,status on public.workers
 for each row execute function shift_plan133_private.deliver_linked();
create trigger shift_plan133_member_link after insert or update of employment_ended_at on public.company_members
 for each row execute function shift_plan133_private.deliver_linked();

create function shift_plan133_private.endpoint(p_action text,p_company uuid,p_month date,p_data jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare actor uuid; cid uuid; manager boolean; month_start date; r shift_plan133_private.plans%rowtype;
 old_row jsonb; target uuid; wid uuid; sid uuid; day date; start_m integer; end_m integer; expected integer; memo_value text; title_value text;
begin
 actor:=checkout_report_registration_private.current_actor();
 if actor is null or private.account_access_allowed() is distinct from true then raise sqlstate '42501' using message='shift_actor_required';end if;
 if p_action not in ('month','target','save','delete') or p_action is null or jsonb_typeof(p_data) is distinct from 'object' then raise sqlstate '22023' using message='invalid_shift_request';end if;
 cid:=p_company;
 if cid is null then
  select cm.company_id into cid from public.company_members cm where cm.user_id=actor and cm.employment_ended_at is null
   and ((cm.role::text in ('owner','admin','manager') and private.has_company_feature(cm.company_id,'can_manage_attendance') is true) or exists(select 1 from public.workers w where w.company_id=cm.company_id and w.user_id=actor and w.status='active'));
  if (select count(*) from public.company_members cm where cm.user_id=actor and cm.employment_ended_at is null
   and ((cm.role::text in ('owner','admin','manager') and private.has_company_feature(cm.company_id,'can_manage_attendance') is true) or exists(select 1 from public.workers w where w.company_id=cm.company_id and w.user_id=actor and w.status='active')))<>1 then raise sqlstate '42501' using message='shift_company_required';end if;
 end if;
 perform 1 from public.company_members cm where cm.user_id=actor and cm.company_id=cid and cm.employment_ended_at is null for share;
 if not found or private.own_company_membership_ended(cid) then raise sqlstate '42501' using message='shift_membership_required';end if;
 manager:=private.has_company_feature(cid,'can_manage_attendance') is true and exists(select 1 from public.company_members cm where cm.company_id=cid and cm.user_id=actor and cm.employment_ended_at is null and cm.role::text in ('owner','admin','manager'));
 if not manager and not exists(select 1 from public.workers where company_id=cid and user_id=actor and status='active') then raise sqlstate '42501' using message='shift_employee_required';end if;
 if private.feature_enabled133(cid,'shift_schedule') is distinct from true then raise sqlstate '42501' using message='shift_disabled';end if;
 month_start:=date_trunc('month',coalesce(p_month,(now() at time zone 'Asia/Tokyo')::date))::date;
 if p_action='target' then
  select * into r from shift_plan133_private.plans where id=(p_data->>'id')::uuid and company_id=cid;
  if not found then raise sqlstate '42501' using message='shift_target_unavailable';end if;
  month_start:=date_trunc('month',r.work_date)::date;
 end if;
 if p_action in ('save','delete') then
  if not manager then raise sqlstate '42501' using message='shift_manager_required';end if;
  expected:=(p_data->>'revision')::integer;
  if expected is null or expected<0 then raise sqlstate '22023' using message='shift_revision_required';end if;
  target:=nullif(p_data->>'id','')::uuid;
  if target is not null then
   select * into r from shift_plan133_private.plans where id=target and company_id=cid for update;
   if not found or r.deleted or r.revision<>expected then raise sqlstate '40001' using message='shift_changed_reload';end if;
   old_row:=to_jsonb(r);
  elsif expected<>0 or p_action='delete' then raise sqlstate '22023' using message='shift_revision_required';end if;
  if p_action='delete' then
   update shift_plan133_private.plans set deleted=true,revision=revision+1,updated_by=actor,updated_at=now() where id=r.id returning * into r;
   title_value:='シフトが取り消されました';
  else
   wid:=(p_data->>'worker_id')::uuid;sid:=(p_data->>'site_id')::uuid;day:=(p_data->>'work_date')::date;
   start_m:=(p_data->>'start_minute')::integer;end_m:=(p_data->>'end_minute')::integer;memo_value:=coalesce(p_data->>'memo','');
   if wid is null or sid is null or day is null or start_m is null or end_m is null or start_m not between 0 and 1439 or end_m not between 0 and 1439 or start_m=end_m or char_length(memo_value)>2000
    or (target is not null and day<>r.work_date) then raise sqlstate '22023' using message='invalid_shift_values';end if;
   if day<month_start or day>=(month_start+interval '1 month')::date then raise sqlstate '22023' using message='shift_month_changed';end if;
   perform 1 from public.workers where id=wid and company_id=cid and status='active' for share;
   if not found then raise sqlstate '42501' using message='shift_worker_unavailable';end if;
   perform 1 from public.sites where id=sid and company_id=cid for share;
   if not found then raise sqlstate '42501' using message='shift_site_unavailable';end if;
   if target is null then
    insert into shift_plan133_private.plans(company_id,worker_id,site_id,work_date,start_minute,end_minute,memo,created_by,updated_by)
     values(cid,wid,sid,day,start_m,end_m,memo_value,actor,actor) returning * into r;
    title_value:='シフトが作成されました';
   else
    if (r.worker_id,r.site_id,r.start_minute,r.end_minute,r.memo) is not distinct from (wid,sid,start_m,end_m,memo_value) then p_action:='month';
    else
     update shift_plan133_private.plans set worker_id=wid,site_id=sid,start_minute=start_m,end_minute=end_m,memo=memo_value,revision=revision+1,updated_by=actor,updated_at=now() where id=target returning * into r;
     title_value:='シフトが変更されました';
    end if;
   end if;
  end if;
  if p_action<>'month' then
   insert into shift_plan133_private.history(plan_id,actor_id,operation,before_row,after_row) values(r.id,actor,p_action,old_row,to_jsonb(r));
   perform shift_plan133_private.notify(r.id,r.worker_id,cid,title_value,to_char(r.work_date,'YYYY/MM/DD'));
   if old_row is not null and (old_row->>'worker_id')::uuid<>r.worker_id then
    perform shift_plan133_private.notify(r.id,(old_row->>'worker_id')::uuid,cid,'シフトが変更されました',to_char(r.work_date,'YYYY/MM/DD'));
   end if;
  end if;
 end if;
 return jsonb_build_object('version',133,'actor_id',actor,'company_id',cid,'month',month_start,'can_edit',manager,
  'target_date',case when p_action='target' then r.work_date else null end,
  'own_worker_ids',coalesce((select jsonb_agg(id) from public.workers where company_id=cid and user_id=actor and status='active'),'[]'::jsonb),
  'workers',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'active',status='active') order by name,id) from public.workers where company_id=cid),'[]'::jsonb),
  'sites',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name) order by name,id) from public.sites where company_id=cid),'[]'::jsonb),
  'plans',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'worker_id',p.worker_id,'site_id',p.site_id,'work_date',p.work_date,'start_minute',p.start_minute,'end_minute',p.end_minute,'memo',p.memo,'revision',p.revision) order by p.work_date,p.worker_id) from shift_plan133_private.plans p where p.company_id=cid and not p.deleted and p.work_date>=month_start and p.work_date<(month_start+interval '1 month')::date),'[]'::jsonb),
  'actual_days',coalesce((select jsonb_agg(x) from (select distinct worker_id,work_date from public.attendance_entries where company_id=cid and (base_man_days>0 or regular_hours>0 or overtime_hours>0 or early_hours>0 or night_hours>0) and work_date>=month_start and work_date<(month_start+interval '1 month')::date
   union select distinct worker_id,work_date from public.attendance_verifications where company_id=cid and event_type='clock_in' and work_date>=month_start and work_date<(month_start+interval '1 month')::date)x),'[]'::jsonb));
end $$;
revoke all on function shift_plan133_private.endpoint(text,uuid,date,jsonb) from public,anon;
grant execute on function shift_plan133_private.endpoint(text,uuid,date,jsonb) to authenticated;
create function public.shift_schedule133(p_action text,p_company uuid default null,p_month date default null,p_data jsonb default '{}'::jsonb)
returns jsonb language sql security invoker set search_path='' as $$select shift_plan133_private.endpoint(p_action,p_company,p_month,p_data)$$;
revoke all on function public.shift_schedule133(text,uuid,date,jsonb) from public,anon;
grant execute on function public.shift_schedule133(text,uuid,date,jsonb) to authenticated;
