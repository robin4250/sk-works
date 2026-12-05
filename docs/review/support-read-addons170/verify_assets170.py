from pathlib import Path
import json,hashlib,urllib.request,concurrent.futures
r=Path(__file__).resolve().parent
m=json.loads((r/'web-package170.json').read_text())
assets={k:v for k,v in m['hashes'].items() if k.startswith(m['releaseDirectory']+'/')}
def check(item):
 k,h=item
 try:
  req=urllib.request.Request('https://app.skojapan.com/'+k,headers={'Cache-Control':'no-cache'})
  b=urllib.request.urlopen(req,timeout=45).read()
  return k,hashlib.sha256(b).hexdigest()==h
 except Exception:return k,False
results=dict(concurrent.futures.ThreadPoolExecutor(max_workers=5).map(check,assets.items()))
(r/'web-assets-verification170.json').write_text(json.dumps(results,indent=2))
print(json.dumps({'matched':sum(results.values()),'total':len(results)}))
assert all(results.values())
