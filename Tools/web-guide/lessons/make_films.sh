#!/bin/zsh
# The films of the ten moves and the opening with their posters, a short loop of each move for its card, one still
# of each smaller lesson, and the two frames of each share picture.
#
#   zsh make_films.sh <scratch folder>      about 2 minutes, three at a time
#
# Leaves out/, posters/, cards/, extra/ and share/ there; place_media.py puts them into the site. Which lessons and frames:
# course.py (MOVES, OPENING, CARDS) and place_media.py (STILLS, SHARE).
set -e
HERE=${0:A:h}
MODELS=${HERE:h:h:h}/GymWorkout/Resources/Models
mkdir -p $1/{usd,out,posters,cards,extra,share}
cd $1
ln -sf $MODELS/Foundations/*.usdc $MODELS/Shared/AnatomyBodyV2.usdc usd/   # a lesson finds the shared body beside it
swiftc -O $HERE/lesson_video.swift -o lesson_video
job() {
  local kind=$1 id=$2 frame=$3 last=$4 model=usd/Foundations_$2.usdc times=$MODELS/Foundations/Foundations_$2.json
  if [[ $kind == film ]]; then
    nice ./lesson_video $model $times out/$id.mp4
    nice ./lesson_video $model $times posters/$id frames=$frame
  elif [[ $kind == card ]]; then
    nice ./lesson_video $model $times cards/$id.mp4 w=480 h=600 from=$frame to=$last
    nice ./lesson_video $model $times cards/$id w=480 h=600 frames=$frame
  elif [[ $kind == share ]]; then
    nice ./lesson_video $model $times share/$id w=1200 h=1260 frames=$frame
  else
    nice ./lesson_video $model $times extra/$id frames=$frame
  fi
}
python3 $HERE/../place_media.py --jobs | while read -r kind id frame last; do
  while (( ${#jobstates} >= 3 )); do sleep 0.2; done
  job $kind $id $frame $last &
done
wait
rm -f out/*.sb-*(N) cards/*.sb-*(N)
