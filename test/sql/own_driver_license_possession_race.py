#!/usr/bin/env python3
"""Two local psql sessions; synthetic fixture only, no network or credentials."""
from pathlib import Path
import json, subprocess, sys, time

socket_path = Path(sys.argv[1]).resolve()
port = int(sys.argv[2])
if not str(socket_path).startswith('/private/tmp/sko-license56.'):
    raise SystemExit('Disposable license fixture socket required')
psql = ['/opt/homebrew/opt/postgresql@17/bin/psql','-X','-At','-v','ON_ERROR_STOP=1','-v','VERBOSITY=verbose','-h',str(socket_path),'-p',str(port),'-d','postgres']
company='90000000-0000-0000-0000-000000000002'
worker='90000000-0000-0000-0000-000000000003'
requirement='90000000-0000-0000-0000-000000000004'
actor='90000000-0000-0000-0000-000000000001'
setting=f"select set_config('fixture.actor','{actor}',false);\n"
def run(sql):
    result=subprocess.run(psql,input=setting+sql,text=True,capture_output=True,timeout=12)
    return result

def checked(sql):
    result=run(sql)
    if result.returncode:
        raise RuntimeError(result.stderr)
    return result.stdout

def race(first_command,second_command):
    first=subprocess.Popen(psql,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
    first.stdin.write(setting+'begin;\n'+first_command+";\nselect 'LICENSE_LOCK_HELD';\nselect pg_sleep(1.2);\ncommit;\n")
    first.stdin.close();first.stdin=None
    while True:
        line=first.stdout.readline()
        if not line:
            raise RuntimeError('First session did not acquire fixture lock: '+first.stderr.read())
        if line.strip()=='LICENSE_LOCK_HELD':break
    started=time.monotonic()
    second=run('begin;\n'+second_command+';\ncommit;\n')
    elapsed=time.monotonic()-started
    output,error=first.communicate(timeout=12)
    if first.returncode:
        raise RuntimeError(error)
    if second.returncode==0 or '55000' not in second.stderr:
        raise AssertionError('Second writer was not denied at possession boundary: '+second.stderr)
    if elapsed<0.8:
        raise AssertionError('Second writer did not wait for the target lock')
    return round(elapsed,2)

checked("update private.worker_document_exemptions set active=false;update public.worker_document_statuses set attachment_path=null,attachment_paths='{}'::text[];")
call=lambda version:f"select public.set_own_driver_license_possession('{company}','{worker}','{requirement}',false,{version})"
first_wait=race(call(5),"update public.worker_document_statuses set attachment_paths=array['race/should-not-save.pdf']")
checked("do $$begin assert(select active and version=6 from private.worker_document_exemptions);assert(select attachment_paths='{}'::text[] from public.worker_document_statuses);end$$;")
checked('update private.worker_document_exemptions set active=false;')
second_wait=race("update public.worker_document_statuses set attachment_paths=array['retained/race-first.pdf']",call(6))
checked("do $$begin assert(select not active and version=6 from private.worker_document_exemptions);assert(select attachment_paths=array['retained/race-first.pdf'] from public.worker_document_statuses);end$$;")
print(json.dumps({'pass':True,'declaration_first_photo_denied':True,'photo_first_declaration_denied':True,'wait_seconds':[first_wait,second_wait],'production':False}))
