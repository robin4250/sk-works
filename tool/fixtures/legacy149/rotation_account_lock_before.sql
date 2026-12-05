CREATE OR REPLACE FUNCTION private.lock_initial_password_rotation_accounts(p_actor_id uuid, p_target_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid;begin
 for uid in select distinct u from unnest(array[p_actor_id,p_target_id]) u order by u loop
  if uid is null or not pg_try_advisory_xact_lock_shared(private.account_deletion_barrier_key(uid)) then raise exception 'account deletion in progress' using errcode='42501';end if;
 end loop;
 -- A new statement after obtaining the barriers observes committed restrictions.
 if public.account_server_access_allowed(p_actor_id) is not true or public.account_server_access_allowed(p_target_id) is not true then raise exception 'account access restricted' using errcode='42501';end if;
end$function$
