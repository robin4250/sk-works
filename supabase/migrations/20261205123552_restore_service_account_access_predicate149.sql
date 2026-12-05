-- A service-only boolean predicate must run with its owner's table access.
-- Keep its exact access checks, search_path and execute ACL; do not grant
-- service_role, authenticated or anon direct access to Auth/private tables.
DO $guard$
BEGIN
 IF NOT EXISTS (
  SELECT 1 FROM pg_proc p JOIN pg_roles r ON r.oid=p.proowner
  WHERE p.oid='public.account_server_access_allowed(uuid)'::regprocedure
    AND r.rolname='postgres' AND NOT p.prosecdef
    AND md5(p.prosrc)='2deedfdcac6b5c22e4c0328e41c5b25f'
    AND p.proconfig=ARRAY['search_path=""']::text[]
    AND has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1 FROM aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a
      WHERE a.privilege_type='EXECUTE' AND a.grantee=0
    )
 ) THEN
  RAISE EXCEPTION 'unexpected service account access predicate definition or ACL';
 END IF;
END
$guard$;
ALTER FUNCTION public.account_server_access_allowed(uuid) SECURITY DEFINER;
