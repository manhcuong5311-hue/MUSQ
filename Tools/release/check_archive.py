"""check_archive.py <archive> <repo>: what is really in the package before it goes to Apple.
Right = version and build of app and widgets, codesign 0, as many .usdc as the repo and none of another size, 11 languages in both,
the same number of strings per language, no word of a test hook, no stray file, a dSYM for app and widgets."""
import os,plistlib,subprocess,glob,json,re,sys
from concurrent.futures import ThreadPoolExecutor
AR,REPO=sys.argv[1:3]
apps=glob.glob(AR+'/Products/Applications/*.app'); assert len(apps)==1,apps
A=apps[0]; X=glob.glob(A+'/PlugIns/*.appex')
run=lambda *a:subprocess.run(a,capture_output=True,text=True)
def pl(p): return plistlib.load(open(p,'rb'))
LANG=['en','vi','es','pt-BR','ko','ja','zh-Hant','de','fr','it','id']
for b in [A]+X:
    i=pl(b+'/Info.plist')
    print(os.path.basename(b),i['CFBundleIdentifier'],i['CFBundleShortVersionString'],i['CFBundleVersion'],'min',i.get('MinimumOSVersion'),'sdk',i.get('DTSDKName'),'xcode',i.get('DTXcode'),'enc',i.get('ITSAppUsesNonExemptEncryption'),'loc',i.get('CFBundleLocalizations'))
    v=run('codesign','--verify','--deep','--strict',b); print('  codesign',v.returncode,v.stderr.strip()[:200])
    d=run('codesign','-dvv',b).stderr; print('  ',[l for l in d.splitlines() if l.startswith(('Authority','TeamIdentifier','Identifier'))][:3])
    e=run('codesign','-d','--entitlements','-','--xml',b).stdout
    try: print('  entitlements',dict(plistlib.loads(e.encode())))
    except Exception as ex: print('  entitlements?',ex,e[:100])
def names(root,ext):
    r={}
    for d,_,f in os.walk(root):
        for x in f:
            if x.endswith(ext): r[x]=os.path.join(d,x)
    return r
u=names(A,'.usdc'); r=names(REPO+'/GymWorkout','.usdc')
print('usdc app',len(u),'repo',len(r),'missing',sorted(set(r)-set(u))[:5],'extra',sorted(set(u)-set(r))[:5])
bad=[k for k in r if k in u and os.path.getsize(u[k])!=os.path.getsize(r[k])]; print('usdc of another size',len(bad),bad[:5])
for b in [A]+X:
    have=sorted(os.path.basename(p)[:-6] for p in glob.glob(b+'/*.lproj')); print(os.path.basename(b),'lproj',len(have),'missing',[l for l in LANG if l not in have])
def row(l):
    d=A+f'/{l}.lproj'; o={}
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        try: o[f]=len(pl(d+'/'+f))
        except Exception:
            j=run('plutil','-convert','json','-o','-',d+'/'+f); o[f]=len(json.loads(j.stdout)) if j.returncode==0 else os.path.getsize(d+'/'+f)
    return l,o
with ThreadPoolExecutor(8) as ex:
    for l,o in ex.map(row,LANG): print('  ',l,o)
size=sum(os.path.getsize(os.path.join(d,x)) for d,_,f in os.walk(A) for x in f if not os.path.islink(os.path.join(d,x))); print('app size MB',round(size/1e6))
exe=A+'/'+pl(A+'/Info.plist')['CFBundleExecutable']
s=run('strings','-a',exe).stdout.splitlines()
for w in ['HARNESS','harness','STORE_DEMO','-storeDemo','PROGRESS_DEMO','lab-','localhost','127.0.0.1','TOUR_','MUSQ_SHOT','SEED17','-stretch.demo','-meal.selftest','-health.seed','-health.reseed','-coach.open','-sleeplog.open','-widget.sample','-camera.autoshoot','-pillars.selftest','STRETCH_FRAMING']:
    n=[x for x in s if w in x]
    if n: print('test word',w,len(n),n[:3])
print('test words: end of the list (localhost, 127.0.0.1 = Google libraries, in every build since 1.8 (4))')
other=[x for d,_,f in os.walk(A) for x in f if re.search(r'\.(md|py|blend|sh|txt)$',x)]; print('stray files',other[:10])
print('dSYM',[os.path.basename(p) for p in glob.glob(AR+'/dSYMs/*')])
