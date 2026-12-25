#!/bin/zsh
# at.sh <time zone> <"yyyy-mm-dd HH:MM" there, or now> <command>...: runs a command whose `simctl launch` opens the app as if it were
# that moment in that zone. The simulator's own clock, and every other app on it, stay as they are.
#   LAB=... SIM=... zsh Tools/lab/clock/at.sh America/Santiago "2027-09-05 10:00" zsh Tools/lab/progress/shoot.sh en main
# To check a day on which clocks change: the same pictures from a zone with the same offset that has no change
# (Santiago and America/Sao_Paulo, Atlantic/Azores and Atlantic/Cape_Verde) must be alike.
source ${0:A:h}/../env.sh
zone=$1 when=$2; shift 2
TZ=$zone date +%z >/dev/null || exit 1
shift_by=0
if [[ $when != now ]]; then
  then=$(TZ=$zone date -j -f "%Y-%m-%d %H:%M:%S" "$when:00" +%s) || exit 1
  shift_by=$(( then - $(date +%s) ))
fi
lib=$LAB/clock.dylib
if [[ ! $lib -nt ${0:A:h}/clock.c ]]; then
  xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=17.0 -dynamiclib -framework CoreFoundation ${0:A:h}/clock.c -o $lib || exit 1
fi
export SIMCTL_CHILD_TZ=$zone SIMCTL_CHILD_LAB_CLOCK_SHIFT=$shift_by SIMCTL_CHILD_DYLD_INSERT_LIBRARIES=$lib
"$@"
