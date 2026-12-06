from pathlib import Path
import hashlib,json,re,shutil,zipfile,urllib.request,ast
R=Path(__file__).resolve().parent;S=R/'source'; B=S/'build/web'; P=R/'web-package169'; D='sko-release-web-169-support-management-tabs-20261206'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert 'All tests passed!' in (R/'tests169.log').read_text()
assert json.loads((B/'version.json').read_text())['build_number']=='169'
assert not P.exists();P.mkdir();shutil.copytree(B,P/D)
text=(P/D/'flutter_bootstrap.js').read_text()
text,count=re.subn(r'("mainJsPath"\s*:\s*")main\.dart\.js(?:\?[^\"]*)?(")',lambda m:m[1]+'main.dart.js?v=169&release=1'+m[2],text)
assert count==1
for contract in ['entrypointBaseUrl: releaseUrl.href','assetBase: releaseUrl.href',"canvasKitBaseUrl: new URL('canvaskit/', releaseUrl).href"]: assert contract in text
(P/D/'flutter_bootstrap.js').write_text(text)
index=(B/'index.html').read_text()
for asset in ['icons/sko-app-icon.png','icons/sko-web-48.png','icons/sko-web-180.png','favicon.png','manifest.json','sko_startup.js','flutter_bootstrap.js']:
 index=re.sub(r'((?:href|src)=")'+re.escape(asset)+r'(?:\?[^\"]*)?(")',lambda m:m[1]+'/'+D+'/'+asset+('?v=169&release=1' if asset.endswith('.js') else '')+m[2],index)
assert '/'+D+'/flutter_bootstrap.js?v=169' in index
(P/'index.html').write_text(index);(P/D/'index.html').write_text(index);shutil.copy2(B/'version.json',P/'version.json')
assert not (P/'.htaccess').exists()
back=R/'web-entry-before169';back.mkdir(exist_ok=True)
for name in ['index.html','version.json']:
 (back/name).write_bytes(urllib.request.urlopen('https://app.skojapan.com/'+name).read())
parts={}
for kind,files in [('release',sorted(p for p in (P/D).rglob('*') if p.is_file())),('entry',[P/'index.html',P/'version.json'])]:
 zpath=Path.home()/'Downloads'/f'SKO169-support-management-tabs-{kind}-20261206.zip'
 assert not zpath.exists()
 with zipfile.ZipFile(zpath,'x',zipfile.ZIP_DEFLATED) as z:
  for p in files:z.write(p,p.relative_to(P))
 parts[kind]={'path':str(zpath),'bytes':zpath.stat().st_size,'sha256':sha(zpath),'files':len(files)}
manifest={'version':169,'releaseDirectory':D,'published':False,'parts':parts,'hashes':{str(p.relative_to(P)):sha(p) for p in P.rglob('*') if p.is_file()}}
(R/'web-package169.json').write_text(json.dumps(manifest,indent=2))
print(json.dumps({'version':169,'releaseDirectory':D,'published':False,'parts':parts},indent=2))
