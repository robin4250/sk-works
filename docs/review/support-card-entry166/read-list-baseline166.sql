CREATE OR REPLACE FUNCTION public.company_approval_assignee_rows()
 RETURNS TABLE(user_id uuid, display_name text, role text, is_assignee boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_actor uuid := auth.uid();
  v_company_id uuid;
begin
  select cm.company_id
  into v_company_id
  from public.company_members cm
  where cm.user_id = v_actor and cm.employment_ended_at is null
    and cm.role::text in ('owner','admin')
  limit 1;

  if v_company_id is null then
    raise exception 'owner or admin permission required';
  end if;

  return query
  select
    cm.user_id,
    coalesce(up.display_name, 'SKOユーザー')::text,
    cm.role::text,
    (caa.user_id is not null)
  from public.company_members cm
  left join public.user_profiles up on up.user_id = cm.user_id
  left join public.company_approval_assignees caa
    on caa.company_id = cm.company_id
   and caa.user_id = cm.user_id
  where cm.company_id = v_company_id
    and cm.role::text in ('owner','admin','manager')
  order by
    (caa.user_id is not null) desc,
    coalesce(up.display_name, 'SKOユーザー');
end;
$function$
;
CREATE OR REPLACE FUNCTION public.company_member_vehicle_route_permission_rows()
 RETURNS TABLE(user_id uuid, can_manage_vehicles boolean, can_manage_routes boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with my_company as (
    select cm.company_id
    from public.company_members cm
    where cm.user_id=auth.uid() and cm.employment_ended_at is null
      and cm.role::text in ('owner','admin')
    limit 1
  )
  select
    cm.user_id,
    cm.role::text in ('owner','admin','manager') as can_manage_vehicles,
    cm.role::text in ('owner','admin','manager') as can_manage_routes
  from public.company_members cm
  join my_company mc on mc.company_id=cm.company_id
$function$
;
