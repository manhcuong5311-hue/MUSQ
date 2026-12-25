# App Store screenshots

Seven pictures per device and language, in the style of the 1.0-1.3 set (off-white
ground, heavy two-line headline with the second line in orange, grey subtitle, black
device with an orange glow). Output: iPhone 1290x2796 (6.9"), iPad 2064x2752 (13").

## The new pages (2026-12-25): five pictures and a sixth

The owner's order: the 3D lift, a stretch, Foundations in 3D, Today's daily actions, the AI (the meal
scan); the sixth, the new workout page, is an extra. Same tools and traps as the 1.8 set below; the
raw pictures go into `raw5/`, the finished ones into `out5/`, so the 1.8 set stays as it was.

    zsh Tools/lab/build.sh as below, then install the app on the iPad simulator too
    N=lift,stretch,lesson,today,scan,player
    SIM=<iPhone 17 Pro> python3 Tools/store-screenshots/shoot.py iphone --out raw5 --screens $N --lang vi     # look at these six
    SIM=<iPhone 17 Pro> python3 Tools/store-screenshots/shoot.py iphone --out raw5 --screens $N --like vi     # then every language
    SIM=<iPad Pro 13>   python3 Tools/store-screenshots/shoot.py ipad ...                                     # the same two steps
    SIM=<iPad Pro 13>   python3 Tools/store-screenshots/own_clock.py --out raw5
    python3 Tools/store-screenshots/make_set.py both --raw raw5 --out out5 --theme green

| n | Screen | What it is |
|---|---|---|
| 5 | lift | Back Squat at its bottom, as in 1.8 |
| 8 | stretch | World's Greatest Stretch, 4 s into its clip |
| 9 | lesson | Foundations, "Pull down" at frame 372: "Pull your shoulder blades down first", from behind |
| 1 | today | twelve kept days, three things ticked off, steps reached, the lower-body workout next |
| 2 | scan | the meal scan's result, as in 1.8 |
| 10 | player | the workout, one exercise per screen: set 1 done, set 2 with last time's numbers |

- `OPENS` in `shoot.py` says what each screen opens on. A `SIMCTL_CHILD_HARNESS_...` of the shell wins
  over it, to try another lift, lesson or frame. A lesson's first load after a start takes about 10 s.
- `--like vi` waits until the wordless part of a screen looks like the Vietnamese picture, shoots once more if it
  never does, and names what is still wrong. On a busy Mac the first round had a blank Today, a scan without its
  sheet and a stage without its lifter. With a build or Blender running, open one simulator at a time (16 GB of memory
  swapped so much that the compiler stood still); on a quiet Mac both devices can shoot side by side.
- The stretch's countdown stands at 30 s and the workout's lifter in the middle of a rep, in the lab only.
- No iPad Pro 13" among the simulators: `xcrun simctl create "MUSQ iPad 13" "iPad Pro 13-inch (M5)"`, install the
  app there, and delete it when the pictures are done (an empty one is 3 GB).
- Shoot one set in one day: the pictures' day is the date where it is 9:41 now, so in Vietnam it changes at 04:41.
- Before handing the set over, let fresh eyes read the finished pictures, words in the phone included, one reader per
  two or three languages. In this round they found "0.5×" with a point in comma languages, "7 h 02" without its minutes
  unit and an unnatural Korean word, all in the app itself and all older than the pictures. Give the iPad set its own
  readers: it shows more words, and they saw that a lesson's coming mistake read as a step in German and Japanese.
- Every headline of a language has the size of its longest one (`one_size`), so the row looks even in the store.
- The device frame is drawn four times as large and scaled down (`Fine` in `compose.py`), so its corners are smooth.
  iPadOS's mark in the window's corner is blended away (`mend`), clear of the buttons beside it.
- `--theme`: `green` is the app's new look (mint ground, dark green second line), `orange` the look of 1.0-1.8.
- In `words/<language>.json` the old Today words are `day`; `today` has the new ones.
- The scan's second dish (`scan.garnish`) must fit one line on the iPhone, about 20 letters: on two lines the button
  below cuts its name in half. The first dish is the app's own name for it, from the food table.
- After shooting any iPad screen again in Korean or Chinese, run `own_clock.py --out raw5` once more.
- Paid things say so in the subtitle: the stretches and the meal scan are MUSQ Pro. Foundations' 15
  lessons are free (its three tips are not): no "free" in a picture, and never "every exercise".

## On App Store Connect (2026-12-25)

Only on the owner's word, and nothing here goes near "Add for Review". 24 sets take about 12 minutes, and the
comparison at the end is exact: Apple keeps a PNG as it is.

    python3 Tools/store-screenshots/asc_pack.py Tools/store-screenshots/out5 <scratch folder>    # 24 packs, pixels.json

1. In the app's own browser: version page › App Previews and Screenshots › View All Sizes in Media Manager (its typed
   address leads elsewhere), window 1440 wide. Signed out? The owner signs in, in that pane.
2. Put the whole of `asc_page.js` into the page. It adds a file input "MUSQ picture pack" at the bottom left.
3. For each pack: the browser's file upload into that input (one call each, not inside a batch), then
   `const r = await window.__read(); ({ r, s: window.__them('iPhone-vi') })`. A queue replaces page after page:
   "Remove All" (the old ones stay in the Asset Library), then the new ones in order. `window.__bao()` says how far it is;
   on anything unexpected it stops and names the page. Do one small page first and compare it.
4. When all are in and the last page shows its pictures: load the version page again, Media Manager, the script again,
   `window.__doc(6)` (reads the 24 pages back, `window.__soi`), then `window.__so(<pixels.json>)` and `window.__kq`:
   the count of exact pictures, and what is wrong.

## The 1.8 set (2026-12-23): eleven languages, no taps

    TOUR=1 PROGRESS=1 STORE=1 HEALTH=1 JOBS=2 zsh Tools/lab/build.sh      # LAB, SIM as in the lab's README
    SIM=<iPhone 17 Pro> python3 Tools/store-screenshots/shoot.py iphone   # about 80 s a language
    SIM=<iPad Pro 13>   python3 Tools/store-screenshots/shoot.py ipad     # install the built app there first
    SIM=<iPad Pro 13>   python3 Tools/store-screenshots/own_clock.py      # Korean and Chinese, right after it
    python3 Tools/store-screenshots/make_set.py check                     # do the headlines keep their size?
    python3 Tools/store-screenshots/make_set.py both --set 1.8            # out/<language>/iPhone-…, iPad-…
    python3 Tools/store-screenshots/make_set.py sheet look.jpg --device iphone --lang de,fr   # look at every one

| n | Screen (`HARNESS_STORE`) | What it is |
|---|---|---|
| 1 | today | the whole app on 12 made-up weeks (`Tools/lab/progress`), breakfast logged |
| 2 | scan | the meal scan's result over the Food page, MUSQ Pro (the subtitle says so, guideline 2.3.2) |
| 3 | coach | Ask MUSQ with a sample chat |
| 4 | food | the Food page at 12:41, breakfast and lunch logged |
| 5 | lift | Back Squat held at its bottom (`HARNESS_STILL` 1.33 s) |
| 6 | progress | the Progress tab |
| 7 | xray | the Deadlift Setup at time code 134 (see below) |

- The number `n` is the raw picture's. The finished files are numbered in the App
  Store's order: 3D lifts, x-ray, Today, meal scan, AI coach, food plan, progress.
- es-MX is a page of its own on the App Store (Mexico and the rest of Latin America):
  the Spanish words over a phone with Mexico's numbers and times.
- App Store Connect: version page › App Previews and Screenshots › View All Sizes in
  Media Manager. The iPhone set goes into "iPhone with Dynamic Island (large display)",
  the iPad set into "iPad 13" display"; the smaller sizes follow by themselves.
- `words/<language>.json` holds what no catalog has: the picture's headline and
  subtitle (`pictures`), the scan's title, side plate and note (`scan`), the sample
  chat (`chat`). Food names come from the app's own food table. A new language needs
  its file here and a line in `shoot.py` (`REGION`) and `make_set.py` (`LANGS`).
- The coach's sample answers may only say what the app can: it reads today and the 13
  days before it. The first 1.8 set said "10% over the last 8 weeks"; since 12-24 the
  answer names the made-up weeks' own Back Squat, 100 kg × 7 last week and this week.
  No particle or ending on the exercise's name, and in Indonesian no number right before
  "minggu lalu" ("7 minggu lalu" is seven weeks ago).
- One picture again: `shoot.py ... --screens coach`, then `make_set.py ... --screens coach`.
  On the iPad the page behind the sheet shows the day: shot on a later day, set only the
  chat into the earlier raw picture, so the seven keep one date.
- `lab/StoreHarness.swift.txt` and `lab/patch_mirror.py` put the screens into the
  lab's MIRROR of the app, never into the repo. When the app's code moves on, the
  patch names the line it can't find.
- The app gets a time zone in which it is 9:41 (12:41 for the Food page), whatever
  the hour, and the simulator itself is switched to each language, so the clock and
  the iPad's date are written as in that country. Clear the clock when done:
  `xcrun simctl status_bar <SIM> clear`.
- The iPad's date: a date sent with the clock is always English, so `shoot.py` starts
  the iPad again in a time zone where it is still the pictures' day and lets it write
  its own ("12月23日(水)"). A simulator started that way hands its zone to every app,
  so the lab app takes its clock from `HARNESS_TZ`. Shut the iPad down when done.
- The iPad's clock in Korean and Chinese: simctl takes only "9:41" and writes "9:41 AM",
  the iPad itself "오전 9:41" and "上午9:41". `own_clock.py` starts the home screen in a
  zone where it is 9:41 in a moment, takes the strip the iPad writes, and sets it into
  the seven pictures. The other languages come out right by themselves.
- Leave the Mac alone while it shoots: with a build running (load over 20) the app
  comes up late, and a picture shows a sheet not open yet or 9:42 beside 9:41.
- After a language switch the home screen restarts, and for some seconds there is no
  status bar and the app may not come to the front: `shoot.py` waits, checks each
  picture for both and shoots it again. Still look at every one.
- Look at the finished pictures at full size too, not only at the raw ones and the
  small sheet: on 12-24 an old step of `make_set.py` still painted over the iPad's
  date, and only a close look at `out/` showed it. The screen in a finished picture
  must equal the raw one, but for the round corners, the Dynamic Island and the
  iPad's resize mark.
- The meal photo is `raw/pho.jpg` (Pexels 29305882, "Delicious Vietnamese Pho Bo with
  Fresh Herbs", free Pexels license), cut from the 1.4 picture. `raw/` is not in git.
  Its title is wrong: round noodles, chili oil and lemongrass make it bún bò Huế, so
  since 1.8 the scan names that dish (`words/<lang>.json` has its title, the app's food
  table its calories), and breakfast on Today and Food is that same scan.
- SF Pro has no Korean, Japanese or Chinese letters: `systemtext.swift` lets the
  system draw those headlines in its own heavy fonts. Vietnamese headlines are printed
  in capitals, as since 1.0.
- No prices and no "free" in a picture (guideline 2.3.7). The number of exercises (486)
  is in picture 5 in every language: change it with `SampleData.exercises`.

## Earlier: the 1.4 set (2026-11-23), shot by hand

`iphone.json`, `ipad.json`, `shoot.sh`, `build_adhoc.sh` and `fixtures/` made the pictures
of 1.4 to 1.7 (English and Vietnamese). Kept for the method; their words are out of date.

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
7. iPhone only: "Learn Technique in X-Ray", the Deadlift Setup x-ray at the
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

- Frame: time code 134 of the 230-frame Deadlift Setup clip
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
