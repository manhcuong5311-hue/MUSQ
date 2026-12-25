"""compare.py <simulator id> <folder>: what an update did to a member's data.
<folder> holds what the old version left, copied out of its container before the update: Library/Application Support/Workouts and /Daily,
and Library/Preferences/com.SamCorp.GymWorkout.plist as prefs.plist. Lists what is lost, added, changed or of another length."""
import json,subprocess,os,sys,collections,plistlib
P=sys.argv[1]; B='com.SamCorp.GymWorkout'; T=sys.argv[2].rstrip('/')+'/'
D=subprocess.run(['xcrun','simctl','get_app_container',P,B,'data'],capture_output=True,text=True).stdout.strip()
def walk(a,b,p,out):
    if isinstance(a,dict) and isinstance(b,dict):
        for k in a:
            if k not in b: out['lost'].append((p+'/'+k,str(a[k])[:90]))
            else: walk(a[k],b[k],p+'/'+k,out)
        for k in b:
            if k not in a: out['added'].append((p+'/'+k,str(b[k])[:90]))
    elif isinstance(a,list) and isinstance(b,list):
        if len(a)!=len(b): out['length'].append((p,len(a),len(b)))
        for i,(x,y) in enumerate(zip(a,b)): walk(x,y,p+f'[{i}]',out)
    elif a!=b and not (isinstance(a,(int,float)) and isinstance(b,(int,float)) and abs(a-b)<1e-6): out['changed'].append((p,str(a)[:60],str(b)[:60]))
import re
for f in ('Workouts/workouts.json','Daily/daily.json'):
    a=json.load(open(T+f)); b=json.load(open(D+'/Library/Application Support/'+f)); out=collections.defaultdict(list); walk(a,b,'',out)
    print('==',f,'bytes',os.path.getsize(T+f),'->',os.path.getsize(D+'/Library/Application Support/'+f))
    for k,v in out.items():
        g=collections.OrderedDict()
        for x in v: g.setdefault(re.sub(r'\[\d+\]','[]',x[0]),[]).append(x)
        print('  ',k,len(v)); [print('      ',q,len(z),z[0][1:]) for q,z in list(g.items())[:25]]
    if not out: print('   same')
for r,_,fs in os.walk(D+'/Library/Application Support'):
    for x in fs:
        if 'corrupt' in x: print('CORRUPT',r,x)
print('photos', {d:len(os.listdir(D+'/Library/Application Support/Daily/'+d)) for d in ('meal-photos','saved-meal-photos')}, 'before', {d:len(os.listdir(T+'Daily/'+d)) for d in ('meal-photos','saved-meal-photos')})
a=plistlib.load(open(T+'prefs.plist','rb')); subprocess.run(['xcrun','simctl','spawn',P,'defaults','read',B],capture_output=True)
b=plistlib.load(open(D+f'/Library/Preferences/{B}.plist','rb'))
print('prefs lost',[k for k in a if k not in b][:20],'\nprefs changed',[(k,str(a[k])[:50],str(b[k])[:50]) for k in a if k in b and a[k]!=b[k]][:20],'\nprefs new',[k for k in b if k not in a][:40])
