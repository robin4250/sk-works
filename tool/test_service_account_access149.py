"""Reproduce the actual service-role permission failure in an owned local DB."""
from pathlib import Path
import json, os, subprocess, uuid

root = Path(__file__).resolve().parents[1]
db = 'service_access149_' + uuid.uuid4().hex[:10]
base = ['psql', '-X', '-h', ('127.0.0.1' if os.environ.get('CI') else '/tmp'),
        '-p', '55584', '-U', os.environ.get('SKO_RECOVERY_LOCAL_PG_USER', 'ryuichi'),
        '-v', 'ON_ERROR_STOP=1', '-At']

def run(query, database=db, fail=False):
    p = subprocess.run(base + ['-d', database], input=query, text=True, capture_output=True)
    assert (p.returncode != 0) if fail else (p.returncode == 0), p.stderr
    return p.stdout.strip()

created = []
run('CREATE DATABASE ' + db, 'postgres')
try:
    for role in ['postgres', 'service_role', 'authenticated', 'anon']:
        if run("SELECT count(*) FROM pg_roles WHERE rolname='" + role + "'", 'postgres') == '0':
            run('CREATE ROLE ' + role + ' NOLOGIN', 'postgres')
            created.append(role)
    run('''CREATE SCHEMA auth; CREATE SCHEMA private;
CREATE TABLE auth.users(id uuid PRIMARY KEY,deleted_at timestamptz,is_anonymous boolean,banned_until timestamptz);
CREATE TABLE private.account_deletion_access_restrictions(user_id uuid);
CREATE TABLE private.readiness(id uuid PRIMARY KEY,ready boolean);
CREATE FUNCTION private.invitation_account_ready131(p_user uuid) RETURNS boolean LANGUAGE sql STABLE SET search_path='' AS $$ SELECT coalesce((SELECT ready FROM private.readiness WHERE id=p_user),false) $$;
GRANT USAGE ON SCHEMA auth,private TO postgres,service_role;
GRANT SELECT ON auth.users,private.account_deletion_access_restrictions,private.readiness TO postgres;
CREATE FUNCTION public.account_server_access_allowed(p_user uuid) RETURNS boolean LANGUAGE sql STABLE SET search_path='' AS $body$
 SELECT p_user IS NOT NULL AND EXISTS(
  SELECT 1 FROM auth.users WHERE id=p_user AND deleted_at IS NULL
   AND is_anonymous IS NOT TRUE AND (banned_until IS NULL OR banned_until<=now())
 ) AND NOT EXISTS(SELECT 1 FROM private.account_deletion_access_restrictions WHERE user_id=p_user)
 AND private.invitation_account_ready131(p_user)
$body$;
ALTER FUNCTION public.account_server_access_allowed(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.account_server_access_allowed(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.account_server_access_allowed(uuid) TO service_role;
INSERT INTO auth.users VALUES('10000000-0000-4000-8000-000000000001',null,false,null);
INSERT INTO private.readiness VALUES('10000000-0000-4000-8000-000000000001',true);
''')
    call = "SET ROLE service_role; SELECT public.account_server_access_allowed('10000000-0000-4000-8000-000000000001');"
    run(call, fail=True)
    run((root / 'supabase/migrations/20261205123552_restore_service_account_access_predicate149.sql').read_text())
    assert run(call).splitlines()[-1] == 't'
    run('SET ROLE service_role; SELECT id FROM auth.users;', fail=True)
    for role in ['authenticated', 'anon']:
        run('SET ROLE ' + role + "; SELECT public.account_server_access_allowed('10000000-0000-4000-8000-000000000001');", fail=True)
    checks = ['service call fails before repair', 'same healthy account succeeds after repair',
              'service has no direct Auth read', 'authenticated denied predicate execution', 'anon denied predicate execution']
    cases = {
        'pending account': "UPDATE private.readiness SET ready=false;",
        'deleted account': "UPDATE auth.users SET deleted_at=now();",
        'anonymous account': "UPDATE auth.users SET is_anonymous=true;",
        'banned account': "UPDATE auth.users SET banned_until=now()+interval '1 day';",
        'erasure restriction': "INSERT INTO private.account_deletion_access_restrictions SELECT id FROM auth.users;",
    }
    for label, change in cases.items():
        assert run('BEGIN;' + change + call + 'ROLLBACK;').splitlines()[-2] == 'f'
        checks.append(label + ' remains denied')
    print(json.dumps({'checks': len(checks), 'passed': checks}))
finally:
    run('DROP DATABASE ' + db, 'postgres')
    for role in reversed(created):
        run('DROP ROLE ' + role, 'postgres')
