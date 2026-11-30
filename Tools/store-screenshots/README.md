# App Store screenshots (1.4, 2026-11-23)

Six screenshots per device and language, in the style of the 1.0-1.3 set
(white ground, heavy two-line headline with the second line in orange, grey
subtitle, black device with an orange glow), plus a seventh on iPhone since
2026-11-30:

1. All-in-one Today ("Your day": water, weigh-in, workout, steps, sleep)
2. Meal scan, Cal AI style (a phở photo over the AI's read meal), MUSQ Pro
3. Ask MUSQ, the AI coach, Premium or Pro
4. Meals + the calorie and macro plan
5. A lift in 3D with key tips (Back Squat; Dumbbell Romanian Deadlift for the iPhone VI shot, where squat and bench tips overlap at 402 pt)
6. Progress › Strength (estimated 1RM, records)
7. iPhone only: "Learn Technique in X-Ray", the Deadlift Set-Up x-ray at the
   straight-back set just before the pull (free feature, so no paid line).
   See "X-ray shot" below.

Output sizes: iPhone 1290x2796 (6.9"), iPad 2064x2752 (13", portrait).
The finished set from 2026-11-23 is on the owner's Desktop in
"MUSQ 1.4 - Anh App Store".

## Shooting

- Build: `build_adhoc.sh [SIM]`. It is ad-hoc signed, so the simulator app
  keeps its HealthKit entitlement. A `CODE_SIGNING_ALLOWED=NO` build (lab
  `build.sh`) gets "Missing com.apple.developer.healthkit entitlement", and the
  Steps and Sleep rows never show.
- Data: copy `fixtures/daily_<lang>.json` to
  `Library/Application Support/Daily/daily.json` and
  `fixtures/coach_<lang>.json` to `Library/Application Support/Chat/coach.json`
  in the app's data container (`xcrun simctl get_app_container SIM
  com.SamCorp.GymWorkout data`). Meal names are stored in the language they
  were logged in, which is why there are two daily files. Workouts come from the
  harness sim's own history.
- Apple Health: launch once with `-health.seed -health.reseed`, and allow
  Health. `-health.seedDays 2` tops up only the last two days on a sim that was
  seeded earlier.
- Meal scan: put a food photo at `Documents/pho.jpg` in the data container,
  then launch with `-mealscan.preview phoBowl -mealscan.photo pho.jpg`. The
  2026-11-23 photo is Pexels 29305882 ("Delicious Vietnamese Pho Bo with Fresh
  Herbs", free Pexels license). It is not in the repo.
- Coach chat: `-coach.open` opens the chat a second after launch (DEBUG),
  so a simulator the session can't tap still gets the shot. To hide the
  "Connect Apple Health" card on a sim without Health access, set
  `today.healthInvite.dismissed` true in the app's preferences plist.
- `shoot.sh SIM en|vi OUT.png WAIT [launch args]` relaunches with Pro (no
  ads) in that language and saves a screenshot. Set the clock first:
  `xcrun simctl status_bar SIM override --time 9:41 --batteryState discharging
  --batteryLevel 100 --cellularMode active --cellularBars 4` (iPhone; the
  2026-11-23 iPad set used `charged`), and clear it after. Without the cellular
  flags a sim can show four grey "no service" dots instead of the full bars the
  set has. The screens say "Good evening" after 17:00, so a full
  re-shoot is better done with the clock near the real time.
- Save the raw shots as `raw/iphone_<lang>_<n>.png` and
  `raw/ipad_<lang>_<n>.png` (gitignored).

## X-ray shot (07, iPhone, 2026-11-30)

- Frame: time code 134 of the 230-frame Deadlift Set-Up clip
  (XRayDeadliftSetup.usdc). The back is rounded up to 112, straightens through
  the Brace from 113 to 131, holds dead straight from 132 to 136, and the bar
  first moves at 137. App time is (time code − 1) / 24, so the hold is about
  5.46-5.63 s, still under the Brace caption. A shot at the start of the Brace
  (time code ~112) was turned down: the back is still rounded there.
- Getting there: Deadlift › the "Grip & lats tight" cue › See It in 3D X-Ray,
  with Pro (`SIMCTL_CHILD_DEBUG_PRO=1`). Pause, then tap the scrubber at
  x 154.5 pt, y 785 pt (the track starts at 60.43 pt and is 162.77 pt wide;
  1 pt is about 1.4 frames). The fill's end gives the time back.
- Camera, from the Auto angle: pinch from 60 to 81 pt apart (about 1.35x), drag
  up 21 pt (camera level with the hips), drag left 22 pt (the lifter turns about
  20° toward the camera: bar, plate and both arms show), then pinch from 60 to
  66.7 pt apart. Give each gesture its own HOME + relaunch (below); gestures
  sent back to back can add up wrong.
- Drawing: the harness sim runs headless, and RealityKit draws nothing new while
  the clip is paused, so a seek or a gesture doesn't show by itself (a screen
  recording doesn't help). Press HOME, run `xcrun simctl launch SIM
  com.SamCorp.GymWorkout` (the same process comes back), wait about 15 s, then
  take two screenshots a few seconds apart and keep them only if they match.
- Moment chips: English stays unscrolled (Stance … Brace, "Pu" clipped).
  Vietnamese is dragged slowly 212 pt left so "Gồng chặt" shows with "Du"
  clipped at the right.

## Composing

    python3 compose.py iphone.json out
    python3 compose.py ipad.json out          # or name some outputs to redo only those

- Fonts: SF Pro Display Heavy (EN, as in the old set) and Black (VI, upper
  case, with extra line pitch for the marks). Medium for subtitles.
- `upper: true` makes a headline upper case, like the old Vietnamese set.
- `erase` paints boxes of the raw shot with the colour just right of them: the
  iPad status bar's English date and the "MUSQ" label, so the VI set doesn't
  show an English date.
- Paid features say so in the subtitle (guideline 2.3.2): "With MUSQ Pro",
  "With Premium or Pro".
