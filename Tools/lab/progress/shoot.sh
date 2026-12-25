#!/bin/zsh
# shoot.sh <lang> <list>...: the Progress tab's pages (pages.py) from the installed lab app, into $LAB/progress/<lang>-<list>/.
# PREMIUM=0 for a free member. First: PROGRESS=1 zsh Tools/lab/build.sh
#   LAB=... SIM=... zsh Tools/lab/progress/shoot.sh vi main states
source ${0:A:h}/../env.sh
APP=com.SamCorp.GymWorkout
typeset -A REGION; REGION=(en en_US vi vi_VN es es_ES pt-BR pt_BR ko ko_KR ja ja_JP zh-Hant zh_TW de de_DE fr fr_FR it it_IT id id_ID)
L=$1; shift
[[ -n $REGION[$L] ]] || { echo "which language?"; exit 1 }
export LAB
# A new language shows from the second launch on.
xcrun simctl launch --terminate-running-process $SIM $APP -AppleLanguages "(\"$L\")" -AppleLocale $REGION[$L] >/dev/null 2>&1; sleep 1.5
for list in $@; do
  out=$LAB/progress/$L-$list
  python3 ${0:A:h}/pages.py $list --out $out || exit 1
  rm -f $out.json.done
  SIMCTL_CHILD_HARNESS_PROGRESS=$out.json SIMCTL_CHILD_DEBUG_PREMIUM=${PREMIUM:-1} \
    xcrun simctl launch --terminate-running-process $SIM $APP -AppleLanguages "(\"$L\")" -AppleLocale $REGION[$L] -steps.demo 5430 >/dev/null 2>&1
  for i in {1..170}; do [[ -f $out.json.done ]] && break; sleep 1; done
  echo "$L $list: $(cat $out.json.done 2>/dev/null || echo 'NOT FINISHED')"
done
