# Lab tools (2026-10-05)

Scripts for the 401-500 batch's model checks, framing picks, reference
stills, thumbnails and content-family labs. They used to live in a session
scratchpad, which was wiped between rounds; they live here now. `env.sh`
holds the settings (REPO, LAB scratch folder, the harness simulator SIM,
Blender's Python); set `LAB` per session. Nothing here writes to the repo
except `add_rows_r3.py` (one-off) — mirrors, builds and shots go to `$LAB`.

- `ContentView.harness.swift.txt` — the harness ContentView swapped into
  mirrors (never into the repo): `HARNESS_VIEW` / `HARNESS_PHOTO` (viewport
  alone, `HARNESS_FRAMING`, `HARNESS_STILL`), `HARNESS_EXERCISE` (trainer),
  `HARNESS_FAULT` + `HARNESS_CUE` (a mistake; launch with `DEBUG_PREMIUM=1`).
  `HARNESS_XRAY` (2026-10-21): an x-ray demo's viewport by resource name, at
  `HARNESS_XRAY_VIEW` (an `XRayView` raw value), paused at `HARNESS_STILL`,
  with `HARNESS_XRAY_TURN` "yaw,pitch,pinch" (2026-10-31) on top of the angle
  to try a demo's turn and zoom without a rebuild.
  It injects Purchases, Ads and Paywall, which Exercise3DView reads from the
  environment.
- `build.sh` — mirror the repo to `$LAB/src`, swap in the harness, build for
  SIM, install.
- `split_tables.py` — run by `build.sh` on the mirror: the longest tables
  (`FaultPoses.table`, the four of `SampleData`) in typed parts of a few entries.
  As one literal the wrong-pose table takes the compiler 32 GB of memory in
  "Emitting module"; in parts 1.3 GB, and a build two minutes instead of eight.
  The app's own source still has them in one piece, so Xcode's archive pays it.
- `lock.sh` — sourced by the shooting scripts: one simulator/build user at a
  time across agents.
- `shots.sh view|stills|photo` — viewport stills at a framing (for picking
  framings), the 0/1/2/3/5 s reference stills content writers use, and the
  400 px library thumbnails (framing and pose time from
  `Tools/thumbnails/thumbs.json` / `posetimes.json`).
- `family.sh check|shoot <family>` — integrate one content family into a
  mirror (`integrate_500.py --only`), set its fault stills, build, and shoot
  the trainer and every ghost into `$LAB/<family>/` with contact sheets.
- `family_1010.sh check|shoot <family>` — the same for the Desktop "1-100"
  folder's five new legs (2026-10-10), with `integrate_1010.py` / `spec_1010.py`
  and `fault_moments_1010_<family>.json`.
- `family_1012.sh check|shoot <family>` (2026-10-12) — the same for the
  Desktop "300-400" folder's three new families, with `integrate_1012.py` /
  `spec_1012.py` and `fault_moments_1012_<family>.json`. That round ran its
  lab through a wrapper holding the simulator lock of another session working
  in the same checkout (`lock.sh` locks per `$LAB`, and `build.sh` installs
  without a lock), since each install replaces the other's app.
- `shoot_ex.sh <out> <stills> "<Exercise>" ...` (2026-10-11) — trainer stills and
  every cue's mistake ghost for exercises already in the library (no
  integration step), from the installed harness app; for replaced models.
- `tour/` (2026-12-22) — many views in one launch, ~4 s each instead of ~12:
  `TOUR=1 zsh Tools/lab/build.sh`, then `python3 Tools/lab/tour/tour.py
  <views.json> <out> [--lang de] [--sheets]`. A view is a trainer card, a
  mistake, the Setup drawer, the Muscles Worked panel, the history, x-ray,
  workout or library page, in any language, on a narrower phone or in the iPad
  layout; the header is the release build's (the debug guides menu hides part
  of a long title). Since 2026-12-23 also a stretch's player on either side, its
  white tile, and the library opened on the stretches (kinds "stretch", "tile",
  "stretches"). `tour.py` says how a view is written down,
  `patch_mirror.py` changes the mirror only, and its asserts name the line to
  look for when the app's code has moved on.
- `progress/` (2026-12-23) — the Progress tab on made-up histories, six pages at
  a time (thirty pictures in about 35 s): `PROGRESS=1 JOBS=2 zsh
  Tools/lab/build.sh`, then `zsh Tools/lab/progress/shoot.sh vi main states`
  (pictures in `$LAB/progress/<language>-<list>/`). `pages.py` names the lists
  (front page in 39 states, inner pages, dark, iPad and its windows, 375 and
  320 pt, one language's own words); the harness's `stores` names the
  histories ("12w+paused", "new", "3y"...), dated back from today. The whole
  app on such a history, to tap through:
  `SIMCTL_CHILD_HARNESS_PROGRESS_APP=12w xcrun simctl launch
  --terminate-running-process $SIM com.SamCorp.GymWorkout`; with
  `SIMCTL_CHILD_HARNESS_PROGRESS_PAD=1194x834` as well, in an iPad's window
  shrunk onto the phone's screen (this Mac has no iPad simulator), or
  `=1194x834@84,0` for the part of it that starts there, at its real size.
  `HARNESS_PROGRESS_NUDGE=recap` acts as if that notification had been tapped
  (Sunday's opens the weight lifted on a Sunday only, else the front page), and
  `HARNESS_PROGRESS_MIDNIGHT=20` starts a new day on the Progress tab after 20
  seconds.
  With `HEALTH=1` too, `build.sh` signs the copy so that it may ask for Apple
  Health: "+nohealth" and a tap on "Connect" open the real permission sheet
  (launch without `-steps.demo`, which skips the question).
- `clock/at.sh` — runs a command with the app on another day and in another
  time zone: `clock/at.sh America/Santiago "2027-09-05 10:00" zsh
  Tools/lab/progress/shoot.sh en main`. For days on which clocks change; the
  same pictures from a zone of the same offset without a change must be alike.
- `sheet.py` — contact sheets.
- `AGENT_BRIEF.md` — the brief content agents work from (house rules, inputs,
  files to write, tools, process).

Model-side helpers sit in `Tools/model-pipeline`: `integrity.py` (raw
export check), `facing.py` (facing and posture), `tiers.py` (highlight paint
per muscle), `solve_pick.py` (framing candidates with per-job overrides).
