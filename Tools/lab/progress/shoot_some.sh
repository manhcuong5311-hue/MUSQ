#!/bin/zsh
# shoot_some.sh <lang> <list> <seconds> <page>...: only some pages of a list, each given that many seconds
# before its picture (the 3D figure can take 15 on a busy Mac), into $LAB/progress/<lang>-<list>-some/.
#   LAB=... SIM=... zsh Tools/lab/progress/shoot_some.sh vi train 18 detail
P=${0:A:h}
source $P/../env.sh
export LAB SIM
APP=com.SamCorp.GymWorkout
typeset -A REGION; REGION=(en en_US vi vi_VN es es_ES pt-BR pt_BR ko ko_KR ja ja_JP zh-Hant zh_TW de de_DE fr fr_FR it it_IT id id_ID)
L=$1 list=$2 W=$3; shift 3
out=$LAB/progress/$L-$list-some
python3 $P/pages.py $list --out $out || exit 1
python3 - $out.json $W $@ <<'PY'
import json,sys
p,w,names=sys.argv[1],float(sys.argv[2]),sys.argv[3:]
d=json.load(open(p)); jobs=d if isinstance(d,list) else d[[k for k in d if isinstance(d[k],list)][0]]
def name(j): return j['file'].split('/')[-1].split('.')[0]
keep=[{**j,'wait':max(w,j.get('wait',0))} for j in jobs if name(j) in names]
print('pages:',[name(j) for j in keep],'of',len(jobs))
if isinstance(d,list): d=keep
else: d[[k for k in d if isinstance(d[k],list)][0]]=keep
json.dump(d,open(p,'w'))
PY
rm -f $out.json.done
xcrun simctl launch --terminate-running-process $SIM $APP -AppleLanguages "(\"$L\")" -AppleLocale $REGION[$L] >/dev/null 2>&1; sleep 1.5
SIMCTL_CHILD_HARNESS_PROGRESS=$out.json SIMCTL_CHILD_DEBUG_PREMIUM=1 \
  xcrun simctl launch --terminate-running-process $SIM $APP -AppleLanguages "(\"$L\")" -AppleLocale $REGION[$L] -steps.demo 5430 >/dev/null 2>&1
for i in {1..110}; do [[ -f $out.json.done ]] && break; sleep 1; done
echo "$L $list: $(cat $out.json.done 2>/dev/null || echo 'NOT FINISHED')"; ls -la $out
