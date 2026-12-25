# polyhaven_get.py <aufloesung, z. B. 1k> <modell>...  laedt CC0-Modelle von polyhaven.com nach tools/quellen/ph
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import json,sys,os,urllib.request as u
def g(url): return u.urlopen(u.Request(url,headers={'User-Agent':'game-build/1.0'})).read()
res=sys.argv[1]; os.makedirs(QUELLEN+'/ph',exist_ok=True); os.chdir(QUELLEN+'/ph')
for n in sys.argv[2:]:
    d=json.loads(g('https://api.polyhaven.com/files/'+n)); e=d['gltf'][res]['gltf']; os.makedirs(n,exist_ok=True); open(f'{n}/{n}.gltf','wb').write(g(e['url']))
    for p,i in e['include'].items(): os.makedirs(os.path.dirname(f'{n}/{p}') or '.',exist_ok=True); open(f'{n}/{p}','wb').write(g(i['url']))
    j=json.load(open(f'{n}/{n}.gltf')); print(n,[x.get('name') for x in j['nodes']],[m['name'] for m in j['materials']],sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']))
