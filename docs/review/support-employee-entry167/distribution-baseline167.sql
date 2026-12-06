CREATE OR REPLACE FUNCTION public.initial_registration_distribution_settings()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid:=auth.uid();
  v_company uuid;
  v_role text;
  v_url text;
begin
  if v_user is null or private.account_access_allowed() is distinct from true then
    raise exception 'アカウントを利用できません' using errcode='42501';
  end if;
  select cm.company_id,cm.role::text into v_company,v_role
  from public.company_members cm where cm.user_id=v_user and cm.employment_ended_at is null limit 1;
  if v_company is null then raise exception '会社への所属が必要です'; end if;
  if v_role not in ('owner','admin') then raise exception '管理者だけが設定できます'; end if;
  select coalesce(c.employee_testflight_url,'') into v_url
  from public.companies c where c.id=v_company;
  return jsonb_build_object('testflight_url',v_url);
end $function$
;
