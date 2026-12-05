-- Today-only viewer projection; does not grant access to raw attendance or payroll tables.
alter table private.member_card_access drop constraint member_card_access_card_check;
alter table private.member_card_capabilities drop constraint member_card_capabilities_card_check;
do $$declare keys text[]:=array['company_tax_rates','payroll_adjustments','payroll_settings','admin_sites','vehicle_routes','attendance_list','company_common_allowances','trade_documents','invoice_payments','payroll_review','company_documents','employee_register','employee_resources','trade_companies','shift_schedule','attendance_today'];begin
 execute format('alter table private.member_card_access add constraint member_card_access_card_check check(card=any(%L::text[]))',keys);
 execute format('alter table private.member_card_capabilities add constraint member_card_capabilities_card_check check(card=any(%L::text[]))',keys);
end$$;
alter table private.member_card_capabilities drop constraint member_card_capabilities_position_check;
alter table private.member_card_capabilities add constraint member_card_capabilities_position_check check(position between 1 and 16);
insert into private.member_card_capabilities(card,position,enabled) values('attendance_today',16,true);
alter table private.member_card_access add constraint member_card_today_readonly142 check(card<>'attendance_today' or access in('none','read'));
create or replace function private.supported_member_card_keys() returns text[] language sql stable set search_path='' as $$
 select coalesce(array_agg(card order by position),'{}'::text[]) from private.member_card_capabilities
 where enabled and (card not in('shift_schedule','attendance_today') or private.extended_cards142())
$$;
create function private.viewer_today_attendance142(p_company_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare actor uuid:=checkout_report_registration_private.current_actor();today date:=(now() at time zone 'Asia/Tokyo')::date;records jsonb;
begin
 if actor is null or private.account_access_allowed() is distinct from true
 or not exists(select 1 from public.company_members m where m.company_id=p_company_id and m.user_id=actor and m.role::text='viewer' and m.employment_ended_at is null)
 or private.own_company_membership_ended(p_company_id)
 or private.delegated_member_card_access(p_company_id,'attendance_today') is distinct from 'read'
 or coalesce((select m.is_enabled from public.company_module_settings m where m.company_id=p_company_id and m.module_key='attendance'),true) is distinct from true
 then raise sqlstate '42501' using message='Today attendance viewer permission required';end if;
 with events as (
  select v.* from public.attendance_verifications v where v.company_id=p_company_id
   and v.confirmed_at>=today::timestamp at time zone 'Asia/Tokyo'
   and v.confirmed_at<(today+1)::timestamp at time zone 'Asia/Tokyo'
   and v.event_type in('clock_in','clock_out')
 ), grouped as (
  select e.worker_id,min(e.confirmed_at) filter(where e.event_type='clock_in') clock_in_at,
   max(e.confirmed_at) filter(where e.event_type='clock_out') clock_out_at,
   (array_agg(e.event_type order by e.confirmed_at desc,e.id desc))[1] last_event_type,
   max(e.confirmed_at) last_confirmed_at,
   (array_agg(e.site_id order by e.confirmed_at desc,e.id desc))[1] site_id
  from events e group by e.worker_id
 ) select coalesce(jsonb_agg(jsonb_build_object('worker_id',g.worker_id,'worker_name',w.name,
 'affiliation',w.affiliation,'partner_company_name',pc.name,'site_name',s.name,
 'last_event_type',g.last_event_type,'last_confirmed_at',g.last_confirmed_at,
 'clock_in_at',g.clock_in_at,'clock_out_at',g.clock_out_at) order by g.last_confirmed_at desc,g.worker_id),'[]'::jsonb)
 into records from grouped g join public.workers w on w.id=g.worker_id and w.company_id=p_company_id
 left join public.partner_companies pc on pc.id=w.partner_company_id and pc.company_id=p_company_id
 left join public.sites s on s.id=g.site_id and s.company_id=p_company_id;
 return jsonb_build_object('contract_version',142,'company_id',p_company_id,'actor_id',actor,'work_date',today,'records',records);
end$$;
create function public.viewer_today_attendance142(p_company_id uuid) returns jsonb language sql stable security invoker set search_path='' as $$select private.viewer_today_attendance142(p_company_id)$$;
revoke all on function private.viewer_today_attendance142(uuid),public.viewer_today_attendance142(uuid) from public,anon;
grant execute on function private.viewer_today_attendance142(uuid),public.viewer_today_attendance142(uuid) to authenticated;
-- Reject editing in both invitation validation and the established CAS card editor.
do $$declare body text;begin
 select pg_get_functiondef('member_invite64_private.validate_cards(jsonb)'::regprocedure) into body;
 if position('or p_cards->>''shift_schedule''=''edit''' in body)=0 then raise exception 'Card contract changed';end if;
 body:=replace(body,'or p_cards->>''shift_schedule''=''edit''','or p_cards->>''shift_schedule''=''edit'' or p_cards->>''attendance_today''=''edit''');execute body;
 select pg_get_functiondef('private.save_member_card_grants(uuid,uuid,text,text,bigint,jsonb,jsonb)'::regprocedure) into body;
 body:=replace(body,'if p_cards->>''shift_schedule''=''edit'' then','if p_cards->>''shift_schedule''=''edit'' or p_cards->>''attendance_today''=''edit'' then');
 body:=replace(body,'and card=''shift_schedule'';end if;','and card in(''shift_schedule'',''attendance_today'');end if;');execute body;
end$$;
