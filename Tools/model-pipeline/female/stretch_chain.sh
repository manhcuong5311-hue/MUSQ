#!/bin/zsh
# A stretch's USD export made into its app model (2026-12-23), in a folder of its own; nothing goes into the app.
#   stretch_chain.sh OUT <job> ...        job: a convert_all.py job, e.g. stretch-1223/31_pigeon_pose
# -> OUT/slim/<Resource>.usdc (0.5-1 MB, against Shared/AnatomyBodyFemaleStretch.usdc); OUT/full keeps the whole model.
# Then: same_as_export.py, both_sides_lit.py for a drill that works the legs in turn, copy into Resources/Models/Stretch.
#
# A changed body or garment means a new shared body and all 58 again: run the chain on all, `share_body.py body
# OUT/full/PigeonPose.usdc <new AnatomyBodyFemaleStretch.usdc>`, then slim every OUT/full model with BODY=<that file>.
# Several at once: xargs -P 5 -I{} zsh stretch_chain.sh OUT {} < jobs.txt (25 MB of scratch a model).
PY=/Applications/Blender.app/Contents/Resources/5.1/python/bin/python3.13
HERE=${0:A:h}; MP=${HERE:h}; SHARED=${MP:h:h}/GymWorkout/Resources/Models/Shared
OUT=${1:A}; shift
mkdir -p $OUT/Stretch $OUT/full $OUT/slim
export CONVERT_OUT=$OUT PXR_AR_DEFAULT_SEARCH_PATH=$SHARED BODY=${BODY:-$SHARED/AnatomyBodyFemaleStretch.usdc}
for job in "$@"; do
  res=$(grep -F "\"$job\":" $MP/convert_all.py | sed -E 's/.*"Stretch\/([^"]+)".*/\1/')
  [[ -n $res ]] || { echo "NO JOB $job in convert_all.py"; continue; }
  f=$OUT/Stretch/$res.usdc
  { (cd $MP && $PY convert_all.py $job) && $PY $MP/retex.py $f && $PY $MP/one_side_tiers.py $f && $PY $HERE/prep.py $f \
      && zsh $MP/pad_one.sh $f && $PY $MP/strip_blendshapes.py $f && $PY $HERE/weld_normals.py $f && mv $f $OUT/full/$res.usdc \
      && cp -c $OUT/full/$res.usdc $OUT/slim/$res.usdc && zsh $MP/slim_one.sh $OUT/slim/$res.usdc \
      && echo "CHAIN OK $res"; } 2>&1 || echo "CHAIN FAILED $res"
done
# retex.py puts the export's own shorts picture into the app when it is not there; prep.py's six replace it.
rm -f $SHARED/FemaleShorts_basecolor.jpg
