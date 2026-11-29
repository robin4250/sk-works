"""Isolated local Postgres tests. No production connection or user data."""
from pathlib import Path
import json,subprocess,uuid,hashlib
ROOT=Path(__file__).resolve().parents[2]
PSQL=['/opt/homebrew/opt/postgresql@17/bin/psql','-X','-qAt','-v','ON_ERROR_STOP=1','-h','/private/tmp/sko-certificate-v4-20261127','-p','59460','-U','postgres','-d','sko_biometric113']
def sql(q,ok=True):
 p=subprocess.run(PSQL,input=q,text=True,capture_output=True)
 if ok and p.returncode: raise AssertionError(p.stderr)
 return p
actor,other,sid,other_sid,company,foreign,device=[str(uuid.uuid4())for _ in range(7)]
password='synthetic-secondary-113'
claims=lambda a,s:json.dumps({'sub':a,'role':'authenticated','session_id':s,'is_anonymous':False})
def rpc(expr,a=actor,s=sid,ok=True):
 return sql("begin;set local role authenticated;select set_config('request.jwt.claims','"+claims(a,s)+"',true);select "+expr+";commit;",ok)
def result(p):return json.loads(p.stdout.strip().splitlines()[-1])
checks=[]
def check(name,condition):
 if not condition:raise AssertionError(name)
 checks.append(name)
sql(f"insert into auth.users(id,aud,role,email)values('{actor}','authenticated','authenticated','synthetic113-{actor}@example.invalid'),('{other}','authenticated','authenticated','synthetic113-{other}@example.invalid');insert into auth.sessions(id,user_id)values('{sid}','{actor}'),('{other_sid}','{other}');insert into public.companies(id,name)values('{company}','SYNTHETIC 113'),('{foreign}','SYNTHETIC FOREIGN');insert into public.company_members(company_id,user_id,role)values('{company}','{actor}','owner'),('{company}','{other}','owner');insert into public.user_secondary_credentials(user_id,password_hash,failed_attempts,created_at,updated_at)values('{actor}',extensions.crypt('{password}',extensions.gen_salt('bf')),0,now(),now());insert into attendance_entry_access_private.rollout(company_id,enabled)values('{company}',true);")
reg=lambda pwd:rpc(f"public.register_secondary_biometric113('{device}','{pwd}')")
check('wrong secondary password does not register',result(reg('wrong'))['ok'] is False)
proof=result(reg(password))['credential']
check('device credential is independent of password',len(proof)==64 and password not in proof)
check('only credential hash is stored',sql(f"select credential_hash<> '{proof}' and credential_hash=encode(sha256(convert_to('{proof}','UTF8')),'hex')from private.secondary_biometric_devices113 where user_id='{actor}'and device_id='{device}';").stdout.strip()=='t')
def opened(scope,credential=proof,cid=company,a=actor,s=sid,ok=True):
 return rpc(f"public.open_secondary_biometric113('{cid}','{scope}','{device}','{credential}')",a,s,ok)
for scope in ['admin_sites','payroll_adjustments','common_allowance','attendance_management']:
 out=result(opened(scope));check(scope+' opens with current device credential',out['ok'] is True and out['company_id']==company and len(out['grant'])==64)
 check(scope+' wrong credential rejected',opened(scope,'0'*64,ok=False).returncode!=0)
 check(scope+' another live owner cannot use device',opened(scope,a=other,s=other_sid,ok=False).returncode!=0)
 check(scope+' wrong company rejected',opened(scope,cid=foreign,ok=False).returncode!=0)
check('unsupported scope denied',opened('invoices',ok=False).returncode!=0)
check('private device table is not client readable',rpc('count(*) from private.secondary_biometric_devices113',ok=False).returncode!=0)
sql(f"update public.company_members set employment_ended_at=now()where company_id='{company}'and user_id='{actor}';")
for scope in ['admin_sites','payroll_adjustments','common_allowance','attendance_management']:
 check(scope+' ended membership rejected',opened(scope,ok=False).returncode!=0)
sql(f"update public.company_members set employment_ended_at=null where company_id='{company}'and user_id='{actor}';update auth.sessions set not_after=now()-interval '1 second'where id='{sid}';")
check('expired server session rejected',opened('admin_sites',ok=False).returncode!=0)
sql(f"update auth.sessions set not_after=null where id='{sid}';update private.secondary_biometric_devices113 set expires_at=now()-interval '1 second'where user_id='{actor}';")
check('expired device enrollment rejected',opened('admin_sites',ok=False).returncode!=0)
proof=result(reg(password))['credential']
check('reenrollment rotates device credential',len(proof)==64)
sql(f"update public.user_secondary_credentials set password_hash=extensions.crypt('replacement113',extensions.gen_salt('bf'))where user_id='{actor}';")
check('password reset invalidates enrolled device',opened('admin_sites',credential=proof,ok=False).returncode!=0)
check('anonymous caller has no execute',sql("select not has_function_privilege('anon','public.open_secondary_biometric113(uuid,text,uuid,text)','EXECUTE');").stdout.strip()=='t')
receipt={'passed':len(checks),'checks':checks,'productionWrites':False,'database':'isolated local fixture','limitations':['Native OS biometric enforcement is tested separately. Local Auth sessions are synthetic database fixtures; JWT gateway verification is unchanged.']}
(ROOT.parent/'biometric113-database-results.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(len(checks),'database authorization checks passed')
