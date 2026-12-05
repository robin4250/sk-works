"""Disposable PostgreSQL fixture; never connects to hosted production."""
from pathlib import Path
import subprocess,json,uuid,os
root=Path(__file__).resolve().parents[1];db='legacy_recovery149_'+uuid.uuid4().hex[:10]
base=['psql','-X','-h',('127.0.0.1' if os.environ.get('CI') else '/tmp'),'-p','55584','-U',os.environ.get('SKO_RECOVERY_LOCAL_PG_USER','ryuichi'),'-v','ON_ERROR_STOP=1','-At']
def sql(q,fail=False):
 p=subprocess.run(base+['-d',db],input=q,text=True,capture_output=True)
 if fail: assert p.returncode!=0
 else: assert p.returncode==0,p.stderr
 return p.stdout.strip()
subprocess.run(base+['-d','postgres','-c','create database '+db],check=True,capture_output=True)
try:
 sql('''create schema auth;create schema private;
 create table auth.users(id uuid primary key,phone text,phone_confirmed_at timestamptz,deleted_at timestamptz,banned_until timestamptz,is_anonymous boolean default false,raw_app_meta_data jsonb default '{}');
 create table public.workers(id uuid primary key,company_id uuid,user_id uuid,phone text,status text);
 create table public.employee_registration_invites(id uuid primary key,company_id uuid,worker_id uuid,auth_user_id uuid,phone_e164 text,status text,password_changed_at timestamptz,identity_verified_at timestamptz,submitted_at timestamptz,approved_at timestamptz,employment_ended_at timestamptz);
 create table public.company_members(company_id uuid,user_id uuid,role text,employment_ended_at timestamptz);
 create table private.initial_password_rotation_state(invitation_id uuid,auth_user_id uuid,generation integer,blocked_by_unclassified_auth_change boolean);
 create table private.initial_password_rotation_configuration(enabled boolean,rollout_company_ids uuid[]);
 create table private.account_deletion_access_restrictions(user_id uuid);
 create table private.invitation_registrations131(id uuid,employee_invite_id uuid,recipient_user_id uuid,company_id uuid,phone text,kind text,state text,expires_at timestamptz);
 create function public.account_server_access_allowed(uid uuid) returns boolean language sql as $$select exists(select 1 from auth.users u where u.id=uid and u.deleted_at is null and not u.is_anonymous and(u.banned_until is null or u.banned_until<=now())and not exists(select 1 from private.account_deletion_access_restrictions d where d.user_id=uid)and not exists(select 1 from private.invitation_registrations131 j where j.recipient_user_id=uid and j.state<>'approved'))$$;
 ''')
 # Original definition is the reviewed catalog text, not an approximate replacement.
 candidate=(root/'docs/review/20261205_legacy_employee_rotation_candidate.sql').read_text()
 original=candidate.split('$original$')[1];sql(original)
 migration=next((root/'supabase/migrations').glob('*_legacy_employee_onboarding_recovery149.sql'));sql(migration.read_text())
 A='10000000-0000-4000-8000-000000000001';U='10000000-0000-4000-8000-000000000002';C='20000000-0000-4000-8000-000000000001';W='30000000-0000-4000-8000-000000000001';I='40000000-0000-4000-8000-000000000001';J='50000000-0000-4000-8000-000000000001'
 sql(f"""insert into auth.users(id,phone,phone_confirmed_at,raw_app_meta_data)values('{A}','819011111110',now(),'{{}}'),('{U}','819011111111',now(),'{{"sko_registration_type":"employee_invite"}}');
 insert into workers values('{W}','{C}','{U}','09011111111','active');
 insert into employee_registration_invites(id,company_id,worker_id,auth_user_id,phone_e164,status)values('{I}','{C}','{W}','{U}','+819011111111','invited');
 insert into company_members values('{C}','{A}','admin',null);
 insert into private.initial_password_rotation_state values('{I}','{U}',3,false);
 insert into private.initial_password_rotation_configuration values(true,null);
 insert into private.invitation_registrations131 values('{J}','{I}','{U}','{C}','+819011111111','employee','pending_registration',now()+interval '1 day');""")
 query=f"select private.initial_password_rotation_eligible('{I}','{A}')"
 assert sql(query)=='t';cases=['exact legacy pending account can be reissued by its real administrator']
 changes={
 'expired pending registration':"update private.invitation_registrations131 set expires_at=now()-interval '1 second'",
 'rejected registration':"update private.invitation_registrations131 set state='rejected'",
 'already submitted':"update employee_registration_invites set submitted_at=now()",
 'already approved':"update employee_registration_invites set approved_at=now()",
 'password already chosen':"update employee_registration_invites set password_changed_at=now()",
 'identity already verified':"update employee_registration_invites set identity_verified_at=now()",
 'retired employee':"update employee_registration_invites set employment_ended_at=now()",
 'inactive worker':"update workers set status='inactive'",
 'wrong worker phone':"update workers set phone='09022222222'",
 'wrong Auth phone':f"update auth.users set phone='819022222222' where id='{U}'",
 'banned employee':f"update auth.users set banned_until=now()+interval '1 day' where id='{U}'",
 'deleted employee':f"update auth.users set deleted_at=now() where id='{U}'",
 'anonymous employee':f"update auth.users set is_anonymous=true where id='{U}'",
 'deletion restricted':f"insert into private.account_deletion_access_restrictions values('{U}')",
 'unclassified Auth change':"update private.initial_password_rotation_state set blocked_by_unclassified_auth_change=true",
 'non-admin actor':"update company_members set role='employee'",
 'ended administrator':"update company_members set employment_ended_at=now()",
 'other company administrator':"update company_members set company_id=gen_random_uuid()",
 'banned administrator':f"update auth.users set banned_until=now()+interval '1 day' where id='{A}'",
 'feature disabled':"update private.initial_password_rotation_configuration set enabled=false",
 'outside rollout company':"update private.initial_password_rotation_configuration set rollout_company_ids=array[gen_random_uuid()]",
 'existing company member':f"insert into company_members values('{C}','{U}','employee',null)",
 'wrong pending phone':"update private.invitation_registrations131 set phone='+819022222222'",
 'wrong pending company':"update private.invitation_registrations131 set company_id=gen_random_uuid()",
 'unrelated pending invitation':f"insert into private.invitation_registrations131 values(gen_random_uuid(),gen_random_uuid(),'{U}','{C}','+819011111111','employee','pending_registration',now()+interval '1 day')"
 }
 for name,change in changes.items():
  value=sql('begin;'+change+';'+query+';rollback;').splitlines();assert 'f' in value,(name,value);cases.append('reject '+name)
 # A currently unrestricted, unstarted invitation still follows its original path.
 assert 't' in sql("begin;delete from private.invitation_registrations131;"+query+';rollback;').splitlines();cases.append('ordinary unstarted legacy eligibility unchanged')
 assert sql(f"select public.account_server_access_allowed('{U}')")=='f';cases.append('pending employee still has no normal business access')

 # Reproduce the deferred-commit account barrier without any global access grant.
 sql("""create table private.initial_password_rotation_operations(operation_id uuid,auth_user_id uuid,invitation_id uuid,actor_id uuid,expected_generation bigint,state text,expires_at timestamptz);
 create function private.account_deletion_barrier_key(uuid)returns bigint language sql immutable as $$select hashtextextended($1::text,0)$$;
 create function private.employee_rotation_operation_allowed61(invite uuid,actor uuid,operation uuid)returns boolean language sql as $$select private.initial_password_rotation_eligible(invite,actor)$$;
 """)
 sql((root/'tool/fixtures/legacy149/rotation_account_lock_before.sql').read_text())
 lock=f"select private.lock_initial_password_rotation_accounts('{A}','{U}')"
 sql(lock,fail=True);cases.append('original commit barrier rejects pending employee')
 sql((root/'supabase/migrations/20261205124211_legacy_initial_rotation_commit_access149.sql').read_text())
 sql(lock,fail=True);cases.append('pending commit without Auth operation marker remains denied')
 op='60000000-0000-4000-8000-000000000001'
 sql(f"insert into private.initial_password_rotation_operations values('{op}','{U}','{I}','{A}',3,'processing',now()+interval '10 minutes')")
 marker=f"select set_config('sko.rotation_{U.replace('-','_')}','{op}',true);"
 sql('begin;'+marker+lock+';rollback;');cases.append('exact live initial-PW operation passes pending employee commit barrier')
 for label,change in {
  'expired commit operation':"update private.initial_password_rotation_operations set expires_at=now()-interval '1 second'",
  'superseded commit operation':"update private.initial_password_rotation_operations set state='superseded'",
  'wrong commit actor':f"update private.initial_password_rotation_operations set actor_id='{U}'",
  'wrong commit generation':"update private.initial_password_rotation_operations set expected_generation=2",
  'wrong commit target':f"update private.initial_password_rotation_operations set auth_user_id='{A}'",
  'started commit invitation':"update employee_registration_invites set submitted_at=now()",
  'revoked commit administrator':"update company_members set role='employee'",
  'restricted commit target':f"insert into private.account_deletion_access_restrictions values('{U}')",
 }.items():
  sql('begin;'+change+';'+marker+lock+';rollback;',fail=True);cases.append('reject '+label)
 assert sql(f"select public.account_server_access_allowed('{U}')")=='f';cases.append('commit compatibility does not grant normal business access')
 print(json.dumps({'passed':len(cases),'cases':cases,'fixtureOnly':True,'productionChanged':False},indent=2))
finally:
 subprocess.run(base+['-d','postgres','-c','drop database '+db],check=True,capture_output=True)
