-- Independent rollout controls; future company entitlements remain private.
alter table private.master_feature_settings drop constraint master_feature_settings_feature_key_check;
alter table private.master_feature_settings add constraint master_feature_settings_feature_key_check
 check(feature_key in ('vehicle_management','route_assignment','traffic_nearest_station',
 'traffic_train_transfer','traffic_bus_stop','company_seal_image_tools','site_order_documents',
 'shift_schedule','daily_report_batch_signing'));

insert into private.master_feature_settings(feature_key,enabled,updated_at,updated_by)
values('shift_schedule',true,now(),null),('daily_report_batch_signing',true,now(),null)
on conflict(feature_key) do nothing;

create table private.company_feature_entitlements133(
 company_id uuid not null references public.companies(id) on delete cascade,
 feature_key text not null check(feature_key in ('shift_schedule','daily_report_batch_signing')),
 enabled boolean not null,
 updated_at timestamptz not null default now(),
 primary key(company_id,feature_key)
);
alter table private.company_feature_entitlements133 enable row level security;
revoke all on private.company_feature_entitlements133 from public,anon,authenticated;

create or replace function private.feature_enabled133(p_company uuid,p_feature text)
returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and private.account_access_allowed()
 and p_feature in ('shift_schedule','daily_report_batch_signing')
 and exists(select 1 from public.company_members cm where cm.company_id=p_company
   and cm.user_id=auth.uid() and cm.employment_ended_at is null)
 and not private.own_company_membership_ended(p_company)
 and coalesce((select enabled from private.master_feature_settings where feature_key=p_feature),false)
 and coalesce((select enabled from private.company_feature_entitlements133
   where company_id=p_company and feature_key=p_feature),true)
$$;
revoke all on function private.feature_enabled133(uuid,text) from public,anon,authenticated;

-- Preserve all previous keys and their defaults/contracts.
create or replace function public.current_master_feature_flags()
returns jsonb language sql stable security definer set search_path='' as $$
select case when auth.uid() is null then null else jsonb_build_object(
 'vehicle_management',coalesce((select enabled from private.master_feature_settings where feature_key='vehicle_management'),true),
 'route_assignment',coalesce((select enabled from private.master_feature_settings where feature_key='route_assignment'),true),
 'traffic_nearest_station',coalesce((select enabled from private.master_feature_settings where feature_key='traffic_nearest_station'),false),
 'traffic_train_transfer',coalesce((select enabled from private.master_feature_settings where feature_key='traffic_train_transfer'),false),
 'traffic_bus_stop',coalesce((select enabled from private.master_feature_settings where feature_key='traffic_bus_stop'),false),
 'company_seal_image_tools',coalesce((select enabled from private.master_feature_settings where feature_key='company_seal_image_tools'),false),
 'site_order_documents',coalesce((select enabled from private.master_feature_settings where feature_key='site_order_documents'),false),
 'trade_documents_master_contract_version',1,'standalone_trade_documents_contract_version',1,
 'shift_schedule',coalesce((select enabled from private.master_feature_settings where feature_key='shift_schedule'),false),
 'daily_report_batch_signing',coalesce((select enabled from private.master_feature_settings where feature_key='daily_report_batch_signing'),false),
 'workflows_contract_version133',1) end
$$;

-- Legacy setter cannot change new flags. Existing proof consumption is retained.
create or replace function public.set_master_feature_enabled_with_proof(p_feature_key text,p_enabled boolean,p_proof text)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if p_feature_key in ('site_order_documents','shift_schedule','daily_report_batch_signing') then
  perform private.require_reauthentication_session();
  if public.is_current_user_master_admin() is not true or private.account_access_allowed() is not true then
   raise sqlstate '42501' using message='master_administrator_access_required';
  end if;
 end if;
 perform private.consume_reauthentication_proof('master.feature.set',jsonb_build_object('feature_key',p_feature_key,'enabled',p_enabled),p_proof);
 if p_feature_key not in ('vehicle_management','route_assignment','traffic_nearest_station','traffic_train_transfer','traffic_bus_stop',
  'company_seal_image_tools','site_order_documents','shift_schedule','daily_report_batch_signing') or p_enabled is null then
  raise sqlstate '22023' using message='unsupported_master_feature';
 end if;
 insert into private.master_feature_settings(feature_key,enabled,updated_at,updated_by)
 values(p_feature_key,p_enabled,now(),auth.uid()) on conflict(feature_key) do update
 set enabled=excluded.enabled,updated_at=excluded.updated_at,updated_by=excluded.updated_by;
 return public.current_master_feature_flags();
end $$;
