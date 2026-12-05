from pathlib import Path
import hashlib,json,urllib.request,datetime
R=Path(__file__).resolve().parent;m=json.loads((R/'web-package170.json').read_text());results={}
for name in ['index.html','version.json']:
 req=urllib.request.Request('https://app.skojapan.com/'+name,headers={'Cache-Control':'no-cache'})
 b=urllib.request.urlopen(req,timeout=30).read();results[name]=hashlib.sha256(b).hexdigest()==m['hashes'][name]
assets=json.loads((R/'web-assets-verification170.json').read_text());okay=all(results.values()) and len(assets)==96 and all(v is True for v in assets.values())
proof={'root':results,'assetsMatched':sum(v is True for v in assets.values()),'published':okay,'verifiedAt':datetime.datetime.now(datetime.timezone.utc).isoformat()}
(R/'web-publication170.json').write_text(json.dumps(proof,indent=2));print(json.dumps(proof));assert okay
