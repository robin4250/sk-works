"""Corporate branding permission and revision checks on isolated local fixtures."""
import subprocess,json,uuid
from pathlib import Path
PSQL=['/opt/homebrew/bin/psql','-X','-qAt','-v','ON_ERROR_STOP=1','-h','/private/tmp/sko-certificate-v4-20261127','-p','59460','-U','postgres','-d','sko_biometric113']
def sql(q,ok=True):
 p=subprocess.run(PSQL,input=q,text=True,capture_output=True)
 if ok and p.returncode:raise AssertionError(p.stderr)
 return p
owner,staff,outsider,company,foreign,*sessions=[str(uuid.uuid4()) for _ in range(8)]
for uid,sid in zip([owner,staff,outsider],sessions):
 sql(f"insert into auth.users(id,aud,role,email) values('{uid}','authenticated','authenticated','logo-{uid}@example.invalid');insert into auth.sessions(id,user_id)values('{sid}','{uid}');")
sql(f"insert into public.companies(id,name) values('{company}','SYNTHETIC LOGO'),('{foreign}','SYNTHETIC OTHER');insert into public.company_members(company_id,user_id,role)values('{company}','{owner}','owner'),('{company}','{staff}','employee'),('{foreign}','{outsider}','owner');")
def rpc(expr,actor=owner,sid=None,ok=True):
 sid=sid or sessions[[owner,staff,outsider].index(actor)]
 claims=json.dumps({'sub':actor,'role':'authenticated','session_id':sid,'is_anonymous':False})
 return sql("begin;set local role authenticated;select set_config('request.jwt.claims','"+claims+"',true);select "+expr+";commit;",ok)
def result(p):return json.loads(p.stdout.strip().splitlines()[-1])
checks=[]
def check(n,b):
 if not b:raise AssertionError(n)
 checks.append(n)
image='iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aNuoAAAAASUVORK5CYII='
def save(enabled,revision,actor=owner,cid=company,img=image,ok=True):
 return rpc(f"public.save_company_logo113('{cid}',{'true' if enabled else 'false'},{'null' if img is None else chr(39)+img+chr(39)},{revision})",actor,ok=ok)
check('unregistered company defaults OFF',result(rpc('public.company_logos113()'))[0]['enabled'] is False)
check('owner can upload and enable',result(save(True,0))['revision']==1)
rows=result(rpc('public.company_logos113()',staff));check('active employee can display own company logo',len(rows)==1 and rows[0]['image_base64']==image)
check('foreign company is not disclosed',result(rpc('public.company_logos113()',outsider))[0]['company_id']==foreign)
check('staff cannot edit',save(False,1,staff,ok=False).returncode!=0)
check('owner cannot edit foreign company',save(True,0,cid=foreign,ok=False).returncode!=0)
check('stale revision cannot overwrite',save(False,0,ok=False).returncode!=0)
check('toggle OFF keeps registered image',result(save(False,1))['revision']==2 and result(rpc('public.company_logos113()'))[0]['image_base64']==image)
check('enabled requires image',save(True,2,img=None,ok=False).returncode!=0)
check('nonimage rejected',save(True,2,img='bm90LWltYWdl',ok=False).returncode!=0)
check('private branding table denied',rpc('count(*) from private.company_logos113',ok=False).returncode!=0)
check('anon cannot invoke read or write',sql("select not has_function_privilege('anon','public.company_logos113()','EXECUTE') and not has_function_privilege('anon','public.save_company_logo113(uuid,boolean,text,bigint)','EXECUTE')").stdout.strip()=='t')
sql(f"update public.company_members set employment_ended_at=now() where user_id='{staff}';")
check('ended membership cannot read logo',result(rpc('public.company_logos113()',staff))==[])
sql(f"update auth.sessions set not_after=now()-interval '1 second'where id='{sessions[0]}';")
check('expired live session cannot save',save(False,2,ok=False).returncode!=0)
check('expired live session cannot read',rpc('public.company_logos113()',ok=False).returncode!=0)
Path(__file__).resolve().parents[3].joinpath('branding113-database-results.json').write_text(json.dumps({'passed':len(checks),'checks':checks,'productionWrites':False},indent=2))
print(len(checks),'branding database checks passed')
