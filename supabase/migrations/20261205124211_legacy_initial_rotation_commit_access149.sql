-- A pending employee has no business access. Permit only a live, exact,
-- authorized initial-password operation inside its Auth commit transaction.
-- Preserve the strict actor gate and both account-deletion barriers.
DO $guard$
BEGIN
 IF md5(pg_get_functiondef('private.lock_initial_password_rotation_accounts(uuid,uuid)'::regprocedure))
    IS DISTINCT FROM '992935916bdf1f3be561d5da99d4312a' THEN
  RAISE EXCEPTION 'unexpected initial rotation account barrier definition';
 END IF;
END
$guard$;
CREATE OR REPLACE FUNCTION private.lock_initial_password_rotation_accounts(p_actor_id uuid, p_target_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid;marker text;begin
 for uid in select distinct u from unnest(array[p_actor_id,p_target_id]) u order by u loop
  if uid is null or not pg_try_advisory_xact_lock_shared(private.account_deletion_barrier_key(uid)) then raise exception 'account deletion in progress' using errcode='42501';end if;
 end loop;
 if public.account_server_access_allowed(p_actor_id) is not true then
  raise exception 'account access restricted' using errcode='42501';
 end if;
 if public.account_server_access_allowed(p_target_id) is not true then
  marker:=current_setting('sko.rotation_'||replace(p_target_id::text,'-','_'),true);
  if marker is null or marker !~ '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
    or not exists (
     select 1 from private.initial_password_rotation_operations o
     join private.initial_password_rotation_state s on s.auth_user_id=o.auth_user_id and s.invitation_id=o.invitation_id
     where o.operation_id::text=marker and o.actor_id=p_actor_id and o.auth_user_id=p_target_id
       and o.state='processing' and o.expected_generation=s.generation
       and o.expires_at>clock_timestamp() and not s.blocked_by_unclassified_auth_change
       and private.employee_rotation_operation_allowed61(o.invitation_id,p_actor_id,o.operation_id)
    ) then
   raise exception 'account access restricted' using errcode='42501';
  end if;
 end if;
end$function$;
