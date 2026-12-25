#!/bin/zsh
# WORK=<scratch folder> zsh Tools/release/release.sh copy | archive | check | upload      (zsh, never bash)
# Makes the App Store package from a COPY of the app in which the longest tables are cut up (Tools/lab/split_tables.py):
# from the app's own source the compiler takes 32 GB and the archive is killed "without specifying any errors".
# Version and build number are read from the project file. The order of a whole release is in README.md.
set -u
REPO=${0:A:h:h:h}; WORK=${WORK:?set WORK to a scratch folder}; SRC=$WORK/src
XC=/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild
num() { grep -m1 "$1 = " $REPO/GymWorkout.xcodeproj/project.pbxproj | sed 's/.*= //;s/;.*//' }
NAME="MUSQ $(num MARKETING_VERSION) ($(num CURRENT_PROJECT_VERSION))"; ROOT=$HOME/Library/Developer/Xcode/Archives
find_archive() { ls -d $ROOT/*/"$NAME.xcarchive" 2>/dev/null | tail -1 }
case ${1:-} in
copy)
  mkdir -p $SRC || exit 1
  rsync -a --delete --exclude 'SourceExports' --exclude '*.slim.tmp.usdc' --exclude '.DS_Store' \
    $REPO/GymWorkout $REPO/GymWorkout.xcodeproj $REPO/MUSQWidgets $REPO/Shared $REPO/RemoveAds.storekit $SRC/ || exit 1
  python3 $REPO/Tools/lab/split_tables.py $SRC || exit 1
  echo "differs from the repo (only the cut tables may):"; diff -rq $REPO/GymWorkout $SRC/GymWorkout -x SourceExports -x .DS_Store -x '*.slim.tmp.usdc'
  for d in GymWorkout.xcodeproj MUSQWidgets Shared; do diff -rq $REPO/$d $SRC/$d -x .DS_Store -x xcuserdata; done; true ;;
archive)
  AR="$ROOT/$(date +%F)/$NAME.xcarchive"; [[ -e $AR ]] && { echo "$AR is there already"; exit 1 }
  mkdir -p "${AR:h}"; cd $SRC || exit 1
  $XC -project GymWorkout.xcodeproj -scheme GymWorkout -configuration Release -destination 'generic/platform=iOS' -archivePath "$AR" \
    -derivedDataPath $WORK/dd -onlyUsePackageVersionsFromResolvedFile -jobs 5 -allowProvisioningUpdates archive > $WORK/archive.log 2>&1
  echo "rc=$?"; grep -E "ARCHIVE (SUCCEEDED|FAILED)| error: " $WORK/archive.log | head -5 ;;
check)
  python3 ${0:A:h}/check_archive.py "$(find_archive)" $REPO ;;
upload)   # only on the owner's yes
  $XC -exportArchive -archivePath "$(find_archive)" -exportOptionsPlist ${0:A:h}/ExportOptions.plist -exportPath $WORK/export \
    -allowProvisioningUpdates > $WORK/upload.log 2>&1
  echo "rc=$?"; grep -E "EXPORT (SUCCEEDED|FAILED)|error:|Upload succeeded" $WORK/upload.log | head -8 ;;
*) sed -n 2,5p $0; exit 1 ;;
esac
