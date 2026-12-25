#!/bin/zsh
# Mirrors the repo into $LAB/src (no raw exports, no .git), swaps in the
# harness ContentView, builds for the harness simulator and installs.
#   build.sh            build + install
#   build.sh --no-install
#   TOUR=1 build.sh     with the tour (many views in one launch, tour/tour.py)
#   PROGRESS=1 build.sh with the Progress tab on made-up histories (progress/shoot.sh)
#   TOUR=1 PROGRESS=1 STORE=1 build.sh  with the App Store pictures' screens (../store-screenshots/shoot.py)
#   JOBS=2 build.sh     fewer compilers at a time: on a 16 GB Mac Xcode's own number swaps the disk full
#   HEALTH=1 build.sh   may ask for Apple Health: signed to run on this Mac only, so the permission sheet opens on the simulator
source ${0:A:h}/env.sh
rsync -a --delete --exclude 'SourceExports' --exclude '.git' --exclude '*.slim.tmp.usdc' $REPO/ $LAB/src/
cp ${0:A:h}/ContentView.harness.swift.txt $LAB/src/GymWorkout/ContentView.swift
if [[ -n $TOUR ]]; then python3 ${0:A:h}/tour/patch_mirror.py $LAB/src || exit 1; fi
if [[ -n $PROGRESS ]]; then python3 ${0:A:h}/progress/patch_mirror.py $LAB/src || exit 1; fi
if [[ -n $STORE ]]; then python3 ${0:A:h}/../store-screenshots/lab/patch_mirror.py $LAB/src || exit 1; fi
# The longest tables in parts: written as one literal, one of them takes the compiler 32 GB (2026-12-25).
python3 ${0:A:h}/split_tables.py $LAB/src || exit 1
sign=(CODE_SIGNING_ALLOWED=NO)
if [[ -n $HEALTH ]]; then
  print -r '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>com.apple.developer.healthkit</key><true/></dict></plist>' > $LAB/health.entitlements
  sign=(CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=
        CODE_SIGN_ENTITLEMENTS=$LAB/health.entitlements)
fi
cd $LAB/src
xcodebuild -project GymWorkout.xcodeproj -scheme GymWorkout -sdk iphonesimulator -destination "platform=iOS Simulator,id=$SIM" \
  -derivedDataPath $LAB/dd ${JOBS:+-jobs} ${=JOBS} build $sign > $LAB/build.log 2>&1
if ! grep -q "BUILD SUCCEEDED" $LAB/build.log; then
  grep -E " error: " $LAB/build.log | sort -u | sed "s|$LAB/src/||" | head -40; echo "BUILD FAILED ($LAB/build.log)"; exit 1
fi
echo "BUILD SUCCEEDED"
[[ "$1" == --no-install ]] && exit 0
xcrun simctl boot $SIM 2>/dev/null
xcrun simctl install $SIM $LAB/dd/Build/Products/Debug-iphonesimulator/GymWorkout.app && echo installed
