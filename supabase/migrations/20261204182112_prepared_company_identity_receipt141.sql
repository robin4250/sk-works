-- A prepared label may differ from the registered company name.
-- Preserve both names; verify the explicit, immutable receipt binding instead.
do $contract141$ begin
 if md5(pg_get_functiondef('special_partner_private.initialize_received_profile(uuid,uuid)'::regprocedure))<>'d3a536c620bb587721132a2b8208cefa' then raise exception 'Received-profile contract changed';end if;
end $contract141$;
CREATE OR REPLACE FUNCTION special_partner_private.initialize_received_profile(p_partner uuid, p_actor uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r special_partner_private.preparations%rowtype; u auth.users%rowtype; label text;
begin
 select * into strict r from special_partner_private.preparations where partner_id=p_partner for update;
 if not ((r.state='testing' and r.temporary_user_id=p_actor) or (r.state='claimed' and r.owner_user_id=p_actor)) then
  raise sqlstate '42501' using message='Company receipt required';
 end if;
 select * into strict u from auth.users where id=p_actor;
 if u.phone_confirmed_at is null or u.deleted_at is not null or u.is_anonymous
 or regexp_replace(coalesce(u.phone,''),'[^0-9]','','g') <>
   (case when r.state='testing' then r.testing_phone else r.representative_phone end)
 or not exists(select 1 from public.company_members where company_id=r.prepared_company_id and user_id=p_actor and role::text='owner' and employment_ended_at is null)
 or not exists(select 1 from public.workers where id=r.prepared_worker_id and company_id=r.prepared_company_id and user_id=p_actor)
 or not exists(select 1 from public.companies c where c.id=r.prepared_company_id and (
  c.name=r.company_name or exists(
   select 1 from special_partner_private.resource_handover_scopes141 scope
   join public.trade_companies trade on trade.id=r.trade_id and trade.company_id=r.source_company_id
    and trade.linked_company_id=r.prepared_company_id and trade.link_status='linked'
   where scope.partner_id=r.partner_id
    and (scope.source_company_id,scope.source_worker_id,scope.target_company_id,scope.target_worker_id)
     =(r.source_company_id,r.source_worker_id,r.prepared_company_id,r.prepared_worker_id)))) then
  raise sqlstate '42501' using message='Verified received company required';
 end if;
 label:=case when r.state='testing' then 'SKO検証用管理者（末尾0001）' else r.representative_name end;
 insert into public.user_profiles(user_id,display_name,phone,updated_at)
 values(p_actor,label,u.phone,clock_timestamp())
 on conflict(user_id) do update set
  display_name=coalesce(nullif(trim(public.user_profiles.display_name),''),excluded.display_name),
  phone=coalesce(nullif(trim(public.user_profiles.phone),''),excluded.phone),
  updated_at=clock_timestamp();
 -- The minimal company information has already been prepared and accepted.
 -- Document, qualification and employee review steps remain untouched.
 update public.company_initial_setup_progress set company_profile_completed=true,
  personal_profile_completed=true,updated_at=clock_timestamp()
 where company_id=r.prepared_company_id;
 if not found then raise sqlstate 'PT409' using message='Prepared setup record missing'; end if;
 if r.state='claimed' then
  perform special_partner_private.apply_resource_handover141(p_partner,p_actor);
 end if;
end $function$;
