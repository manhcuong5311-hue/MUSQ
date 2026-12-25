# Library thumbnails (2026-09-24)

White-background stills for every exercise with a model, installed as
`Assets.xcassets/lib-<slug>.imageset` (the `Exercise.slotID` name, 400px,
1x-only universal). All 90 library exercises (Biceps Curl, Squat, Lunge and
Lunge (Lean) were shot on 2026-09-24 after their re-export).

Run the Python steps with Blender's Python (`pxr`), from this folder:

1. `posetime.py` — per exercise, the clip time whose pose is furthest from
   frame 1 (bottom of a squat, top of a curl) → `posetimes.json`.
2. `thumbsolve.py thumbs.json [names…]` — square (aspect 1) framing fitted to
   that one pose (`framer_still.py`), not the whole clip, so figures fill the
   tile; machines crop only if showing them costs >40% of the lifter's size.
   Leg Press is forced to show the whole machine; T-Bar Row and Assisted Dip
   were hand-tuned after solving (already in `thumbs.json`).
3. Swap `ContentView.swift` for the temp harness (below), build, install.
4. `python3 make_shoot.py > shoot.sh && zsh shoot.sh`, review with
   `sheet.py`, copy `out/*.png` into the imagesets. Restore ContentView.

Harness branch (never commit):

    let env = ProcessInfo.processInfo.environment
    if let name = env["HARNESS_PHOTO"],
       let ex = SampleData.exercises.first(where: { $0.name == name }),
       let m = SampleData.model(for: ex) {
        let f = env["HARNESS_FRAMING"]?.split(separator: ",").compactMap { Float($0) } ?? []
        let framing = f.count == 5
            ? ModelFraming(yaw: f[0], zoom: f[1], offset: [f[2], f[3], f[4]]) : m.framing
        ZStack {
            Color.white.ignoresSafeArea()
            Viewport(slot: "", model: m.resource, framing: framing, speed: m.speed,
                     still: env["HARNESS_STILL"].flatMap { TimeInterval($0) },
                     inner: .white, outer: .white, cornerRadius: 0) { EmptyView() }
                .frame(width: 380, height: 380)
        }
    }

`still:` (USDZViewport/Viewport) freezes every clip at that time — that is
what makes the pose deterministic instead of whatever frame the load lands on.

`posetime.py` and `thumbsolve.py` both take exercise names to limit a run to
new exercises (posetime merges into the existing `posetimes.json`). Cable
Crunch joins Leg Press in always showing the whole machine.

To shoot only some exercises, filter the generated script, e.g.
`python3 make_shoot.py | grep -E '^#!|^U=|HARNESS_PHOTO="(Squat|Lunge)"' > shoot.sh`.

Chest batch 101-131 (2026-09-25): the 28 new chest exercises were added with
`posetime.py <names…>` and `thumbsolve.py thumbs.json <names…>`, shot and
installed the same way; the library now has 118 exercises, all with a
thumbnail.

Batch 133-160 (2026-09-25): the 27 new exercises were added the same way; the
library now has 145 exercises, all with a thumbnail. The six new pulls (rack,
block, sumo, trap bar, snatch-grip, deficit) are shot at the start of the pull
(`posetimes.json` time 0) instead of the furthest pose, which is lockout: at
lockout they all look the same, at the start the stance and grip tell them apart.

Batch 161-190 (2026-09-25): the 30 new back exercises were added the same way;
the library now has 175 exercises, all with a thumbnail. The six cable
pulldowns are in `thumbsolve.py`'s `BODY_ONLY` set: framed on the lifter with
the 2.3 m tower allowed to crop, since fitting the tower left the lifter a
sliver.

Batch 191-240 (2026-09-26): the 46 new exercises were added the same way
(`posetime.py` / `thumbsolve.py` with their names); the library now has 221
exercises, all with a thumbnail. The plate, straight cable bar and trap bar
count as held; the landmine bar is left to crop. Four cable lifts, the cable
external rotation and the rear-delt machine joined `BODY_ONLY`, where the
tower or machine left the lifter a corner of the tile.

Legs 300-350 (2026-09-26): the 11 new leg exercises were added with
`posetime.py <names…>` and `thumbsolve.py thumbs.json <names…>` and shot on a
separate harness simulator. The Smith lifts and the rear-foot-elevated split
squat show their machine or bench (showing it cost the lifter under 40%).

Late additions (2026-09-27): the four new exercises (Seated Dumbbell Lateral
Raise, Cable Rear Delt Row, Dumbbell Upright Row, Barbell Hip Thrust) got a
pose time and a framing, and the fifteen re-exported models (knee and toe-out
fixes, the rebuilt 191/199 presses, the upright abduction machine) were
re-solved and re-shot; the library now has 236 exercises, all with a thumbnail.

Batch 241-300 (2026-09-27): the 26 curls, wrist curls and holds were added the
same way; the library now has 262 exercises, all with a thumbnail. The EZ bar,
pinch plates and towels count as held; the four cable curls seen from the side
joined `BODY_ONLY`. The wrist curls are pinned to the working end of the wrist
range (1.67 s) and the finger curl to the bar on the fingertips (1.33 s), since
their displacement barely changes.

Exercises 1-50 redone (2026-09-29): the 26 re-exported models and the nine
new ones (Pendlay Row, Dumbbell, Incline Dumbbell, Preacher, Cable, Bayesian
Cable and Reverse Curls, Wrist Curl, Close-Grip Bench Press) got fresh pose
times (`posetime.py <names…>`; the Wrist Curl pinned to 1.5 s, its wrists'
fullest curl) and framings (`thumbsolve.py thumbs.json <names…>`), and were
shot from a scratch mirror build with the harness. T-Bar Row keeps its
hand-tuned framing (its motion did not change); the Chest-Supported Row
Machine joins Leg Press and Cable Crunch in always showing the whole machine
(its raised knees had tipped it into cropping). The EX_* EZ bars count as
held (`EZ_Bar`). `framer_still.py` leaves the skeleton's `root` bone out (the
row machine parks it under the floor). The library now has 299 exercises.

Exercises 151-190 and gated redone (2026-09-30): the 36 re-exported models
that changed (Biceps Curl came back identical) kept their pose times; their
square framings were re-solved with the current `thumbsolve.py` (the pull-ups,
pulldowns and cable/machine rows zoom in a little, since `framer_still.py`
now leaves the root bone out) and re-shot. The assisted and machine pull-ups
lost their floating guide rails in the redo, so their tiles look cleaner.

Redone 190-280 folder (2026-09-30): the 21 re-exported models and the new
Machine Preacher Curl were re-solved and re-shot. The dumbbell and landmine
presses, whose arm paths changed, took new pose times; the others kept
theirs. The spider curls, Cable Y-Raise and Rear Delt Row keep their earlier
(hand-set) square framings, which the solver would otherwise move. The
library now has 300 exercises.

351-400 folder (2026-09-30): the 27 new hamstring, glute and hip exercises
got pose times and square framings (`posetime.py` / `thumbsolve.py` with
their names) and were shot the same way; the library now has 327 exercises,
all with a thumbnail. Back Extension was re-shot from its new behind-left
view (-1.9) at the bottom of the rep, so the tile shows the rounded spine of
the lower-back variant the model performs.

401-500 folder (2026-10-04): the 30 new exercises got pose times and square
framings (`posetime.py` / `thumbsolve.py` with their names) and were shot on
the harness simulator; the library now has 357 exercises, all with a
thumbnail. `thumbsolve.py` gained `CROP`, held parts a lift lets crop (the
landmine chest press's 1.9 m bar); the Rope Hammer Curl joins the cable curls
in `BODY_ONLY`, and the Landmine Chest Press and Smith Machine Seated Calf
Raise too, where the bar and the Smith frame left the lifter a third of the
tile. The app's slot names turn "21s" into a dash, so the two 21s tiles are
`lib--s-curl` and `lib-ez-bar-s`.

Second round, 415-444 (2026-10-04): the 30 new calf, tibialis and core
exercises got pose times and square framings the same way and were shot on
the harness simulator; the library now has 387 exercises, all with a
thumbnail. The floor lifts keep the whole mat in the tile, like the
library's Crunch and Reverse Crunch, and the cable crunches the whole tower,
like the Cable Crunch.

Third round, 445-474 (2026-10-05): the 30 new exercises got pose times and
square framings the same way, shot with `Tools/lab/shots.sh photo`; the
library now has 417 exercises, all with a thumbnail. The Toe-to-Bar was set
by hand: the solver over-zoomed its folded top pose (as the trainer solver
did for compact poses), so its tile is framed like the Hanging Leg Raise and
held at 1.0 s, mid-swing with the legs out level. The app's slot name turns
"Landmine 180" into `lib-landmine-`.

Desktop "1-100" folder (2026-10-10): 33 of the 34 re-exported models were
re-shot with `Tools/lab/shots.sh photo` (Cable Glute Kickback came back
looking the same). The fourteen whose motion changed most (the twelve, the
Bench Dip and the Landmine Squat) and four that moved the hands a few cm took
new pose times (`posetime.py <names…>`). The new exports' skeletons add
`toe_L/R` and `FF_` foot joints that `framer_still.py` counts as body, so
`thumbsolve.py` zooms the body-framed standing lifts (the squats) out 5-8%
even where nothing moved; framings bounded by a mat or a machine come out
unchanged. So the models whose motion and equipment held kept their
framings; only the six with a rebuilt bench or slant board (Skull Crusher,
Bench Dip, Close-Grip Bench Press, Barbell Hip Thrust, Decline Crunch,
Heel-Elevated Squat) and the Dumbbell Overhead Triceps Extension, whose arms
now straighten further overhead, took the solver's new square framing. The
081 export went to the Hip Abduction Machine (Lean), which keeps its framing;
the upright Hip Abduction Machine keeps its model and tile.
The folder's five new exercises got pose times and square framings
(`posetime.py` / `thumbsolve.py` with their names) and were shot the same way;
the library now has 422 exercises, all with a thumbnail. The Smith Machine
Front Squat joins `BODY_ONLY` (the rack left its lifter a third of the tile),
and the Hip Adduction Machine's tile holds the open start (0.02 s): at the
pose time the solver picks, the closed knees hide the lit inner thighs.
The five formerly red-named replacements (Assisted Dip, Bulgarian Split
Squat, Smith Machine Squat, both RDLs) took new pose times and framings,
except the Assisted Dip, which keeps its hand-tuned one; the Smith Machine
Squat joins `BODY_ONLY`, since its new rack left the lifter a third of the
tile.
The female model's lifts (2026-10-10): Hack Squat (Stances) and Pendulum
Squat (Stances) show their standard stance; with Cable Step-Down they got
pose times and square framings the usual way, and the Ab Wheel Rollout's
tile was re-shot on its female model. The library now has 425 exercises.
The Cable Step-Down was renamed Cable Knee-Drive Kickback (its tile is now
`lib-cable-knee-drive-kickback`).
Desktop "100-200" folder, part 1 (2026-10-11): the 46 replaced models with
unchanged motion were re-shot with `Tools/lab/shots.sh photo`, at their
stored pose times. The 26 in new equipment (Smith M30, GYM bench, M29 dual
pulley, N11 decline bench, M04 with the lat pad set) took `thumbsolve.py`'s
new square framing; the twenty shoulder, curl and wrist models kept theirs.
The M29 left the kneeling lifters a third of the tile, so the Kneeling Lat
Pulldown and Half-Kneeling Cable Row joined `BODY_ONLY`.
Desktop "100-200" folder, part 2 (2026-10-11): the 27 models whose motion
changed, the Inverted Row (now its Smith low bar) and the new Concentration
Curl got fresh pose times (`posetime.py <names…>`) and square framings
(`thumbsolve.py thumbs.json <names…>`) and were shot with
`Tools/lab/shots.sh photo`; the Single-Arm Dumbbell Shoulder Press was
re-shot for its re-painted front delt. The Smith rack, the M29 station and
the N29 frame left five lifters small, so the Inverted Row, both cable
shoulder presses, the Iso-Lateral and the Plate-Loaded Chest Press joined
`BODY_ONLY`. New tile `lib-concentration-curl`; the library now has 426
exercises, all with a thumbnail.

Desktop "300-400" folder (2026-10-12): the 26 replaced legs and the twelve
new exercises were shot with `Tools/lab/shots.sh photo`. The 13 models whose
motion changed and the twelve new got fresh pose times (`posetime.py
<names…>`); they, the five in new equipment with unchanged motion (the Smith
Machine Split Squat, Smith Machine Bulgarian Split Squat, Barbell Bulgarian
Split Squat, Smith Machine Good Morning and Glute-Ham Raise) and the trainer
re-framings took `thumbsolve.py`'s new square framings; the eight whose
motion, equipment and framing held kept theirs and were re-shot for the new
paint. The M30 Smith rack and the M29 station left eight lifters a third of
the tile or less, so the Smith Machine Split Squat, Bulgarian Split Squat,
Reverse Lunge and Good Morning, the Cable Standing Leg Curl, Standing Cable
Hip Extension, Cable Hip Adduction and Cable Pull-Through joined
`BODY_ONLY`. Twelve new tiles (the 45-Degree Hip Extension's slot is
`lib--degree-hip-extension`, as for the 45-Degree Leg Press); the library
now has 438 exercises, all with a thumbnail.

White-sneaker re-shoot (2026-10-21): every exercise whose model wears the new
white shoes was re-shot with `Tools/lab/shots.sh photo`: the 381 men's models
with the `Anatomy_Shoes_WhiteSneaker` mesh and the four women's tiles
(`Female_Sneaker_*` meshes, the same white materials; Cable Knee-Drive
Kickback came out identical). The 52 models still in the old black shoes
(`Anatomy_Shoes_Surface`, material `DARK_Shoes_Matte`) kept their tiles. The
36 exercises that had no tile (the model-only ones from the 2026-10-17..21
swaps and the three newer women's lifts) got pose times and square framings
the usual way. Pose times were recomputed for all and compared at the stored
time: only the Renegade Row's (5.33 s) no longer showed its key pose and took
the new 1.33 s; the hand-pinned ones (the six pulls at 0, the wrist and
finger curls, Hip Adduction Machine, Toe-to-Bar) were kept. Framings were
kept unless a re-solve moved them a lot and the old one now cropped: Chest
Dip and Weighted Chest Dip (the new station cut the head), Donkey and Hack
Squat Calf Raise, both seated calf raises and Machine Tibialis Raise (new
machine or bench cropped), and Single-Leg Curl, whose trainer view turned to
+1.35 (the working leg's side). The battle ropes let their 3 m ropes crop,
the Medicine Ball Chest Pass counts its ball as held and lets the rebound
wall crop, and Lying Cable Curl and Cable Reverse Curl joined `BODY_ONLY`.
`shots.sh` now passes the name through the environment, since
"Farmer's Carry" broke its quoting. The library now has 473 exercises, all
with a thumbnail.

Rebuilt black-shoe models (2026-10-31): the 46 exercises whose models were
rebuilt on the white-sneaker male master (see `Tools/model-pipeline/README.md`)
were re-shot with their stored framings and pose times; their motion did not
change. Walking Lunge's pose time moved from 7.83 s to 2.04 s, the first deep
lunge, which is what its old tile showed: in still mode the viewport measures
the rig's bounds at the pose time, and the rebuilt rig's master-only foot
pivots (`FF_ankle_target_*`, `FF_ball_pivot_*`, unanimated by the old clip)
follow the planted foot, not the lifter, so near the end of the walk the
bounds no longer centre on the lifter and the tile cropped the head.

Back fixes (2026-11-01): the 20 exercises whose models changed in the back
round (see `Tools/model-pipeline/README.md`) were re-shot with
`Tools/lab/shots.sh photo`. The four with a new bench or pose (One-Arm
Dumbbell Row, Back Extension, Feet-Elevated Inverted Row, Pendlay Row) took
fresh pose times and square framings. The Feet-Elevated Inverted Row joined
`BODY_ONLY`, since it now hangs from the Inverted Row's Smith rack. The
second pass that afternoon re-shot the Chest-Supported Dumbbell Row (incline
bench), Seated Cable Row (N15 machine), Straight-Arm Pulldown and Single-Arm
Lat Pulldown. Their square framings were re-solved, and the pose times
stayed at 1.33 s. The Straight-Arm Pulldown was shot once more that evening
on its single column and straight bar.

Desktop "1-100" re-exports (2026-11-02): the 44 exercises whose models were
replaced (see `Tools/model-pipeline/README.md`) were re-shot with
`Tools/lab/shots.sh photo`. `posetime.py` gave new times to the lifts whose
smoothed or re-timed reps moved the key pose (mostly 1.33 → 1.5 s, the Barbell
Bent-Over Row 1.0 s, the Arnold Press its second rep at 5.5 s); the Wrist Curl
(1.5 s) and Walking Lunge (2.04 s) keep their pinned times. `thumbsolve.py`
re-framed the lifts with new equipment or timing (both seated presses, the
incline and wrist curls, the Lying Leg Raise without its mat, the bent-over row
and lat pulldown); the Cable Lateral Raise and Cable Rear Delt Fly, now on the
dual cable station, joined `BODY_ONLY` like the Cable Y-Raise.

Pullovers, 2026-11-03: the Dumbbell and Barbell Pullover re-exports (flat
back, upper chest bright) were re-timed (`posetime.py`, 1.33 -> 1.5 s) and
re-framed (`thumbsolve.py`), and their two tiles re-shot.

Desktop "1-100" re-exports, 2026-11-08: the morning batch's 47 exercises were
re-shot with `Tools/lab/shots.sh photo` at their stored framings and pose
times, except the two band lifts, re-framed for their skinned bands (see
`Tools/model-pipeline/README.md`). The evening batch's 14, the week's red-list
fixes, were re-shot the same way. `thumbsolve.py` re-framed the Seated Calf
Raise (footplate moved), the Cable Crossover (its station lost the pull-up
bar), and the Swiss Ball Leg Curl and Single-Leg Sliding Curl (lower tops);
`posetime.py` moved the Sliding and Single-Leg Sliding Curls from 1.83 to
2.0 s. The Walking Lunge kept its framing: the re-solve (zoom 0.828) only
shrank the figure, and at its pinned 2.04 s the new footwork still fits the
old one (0.898).

Core lifts, 2026-11-09: the 45 core exercises re-exported after the core
round (navy shorts, re-set paint) were re-shot with `Tools/lab/shots.sh photo`
at their stored framings and pose times. Lying Leg Raise went back to its
pre-11-02 framing (yaw -1.35, zoom 0.656), since its mat is back and the
11-02 framing cut the mat at three edges. The new Burpee got a pose time
(`posetime.py`: 2.5 s, the chest-to-floor bottom) and a framing
(`thumbsolve.py`), which wait on the owner's pick (a high plank at 2.0 s
reads better at tile size).

Male models for the female lifts (2026-11-21): Hack Squat (Stances),
Pendulum Squat (Stances), Vertical Hack Squat, Standing Hinge Kickback,
Incline Bench Cable Kickback, Cable Knee-Drive Kickback and Ab Wheel Rollout
moved to male models retargeted from the female ones (see the 2026-11-21
section of `Tools/model-pipeline/README.md`). The timing is unchanged, so the
pose times were kept. The viewport scales a model by its rig's bind box (1.79
m male, 1.89 m female), so the seven square framings were rescaled to keep
the old picture, as the owner picked for the trainer: zoom x 0.948 and the
offset moved by the boxes' centres (y by -0.04859 x zoom / 1.89065). The seven
tiles were re-shot with `Tools/lab/shots.sh photo`; the old ones are in
`SourceExports/_app_before_nam1121/tiles/`. The shorts are plain navy over the
lit glutes, as on the other navy-shorts models (the known `isNearBlack` case).

Stretches (2026-11-28): `stretch_tiles.py` (Blender's Python) picks each stretch's tile time (posetime.py's
furthest-from-frame-1 pose: the hold, or a drill's widest moment), fits a square framing to that pose at the
stretch's own yaw from `StretchCatalog.swift` (framer_still.py with the female rig's box), writes
`stretch_tiles.json` and prints a shoot script for the harness's `HARNESS_STRETCH_PHOTO` (380 pt white box, 12 s
for the female body to load), cropped and downsized to `lib-stretch-<id>.png` like the exercise tiles. The tile
time also goes into the catalog's `tileStill`.

Stretches (2026-12-23): 58 now, all tiles shot again on the new female body, the 30 old ones at their stored framings. `stretch_tiles.py`
was rewritten: `solve` fits a square framing to the drawn figure (hair and shoes included: by the joints alone a bun touched the edge) at the
stretch's own yaw, pitch and `tileStill`; `shoot` takes the pictures from the lab app with `Tools/lab/tour/tour.py` (kind "tile", ~4 s each
instead of 12); `install` puts them into the asset catalog. Charcoal look, white ground, like the tiles before. A tile that comes out blank
(on a busy Mac the model can arrive after the view has reported itself) is noticed and taken again.

Fix list, 2026-12-05 (JOBS "fixlist-1205", see `Tools/model-pipeline/README.md`): the Belt Squat (knees now
along the shoe line) and Hip Abduction Machine (Upright: hands lower on the handle ends) tiles were re-shot at
their stored framings and 1.33 s pose times, which still land on the bottom hold (pelvis 74.04 cm, the minimum
74.00) and the legs-open hold (knees 69.01 cm apart, the maximum 69.04). `Tools/lab/shots.sh photo` shoots in
the model look the harness simulator has saved (Black then; since 12-07 it passes Charcoal, see below), so match the look of the tile being replaced: the
Belt Squat's 10-21 tile was black, kept Black (`lib-belt-squat` ba493f17 -> 9f2581c0, 91,410 B; re-shot in Charcoal on 12-07, see below; the knee change
does not show from its side view, the shorts are navy now); Hip Abduction's 11-02 tile was Charcoal, and in
Black the lifter vanished into the black machine, so it was shot with `-trainer.modelLook charcoal` (a launch
argument, nothing saved; `lib-hip-abduction-machine` f623a3c8 -> f3fbeefa, 109,870 B, torso grey 77/80/86
against the old 76/79/85). Heel-Elevated Squat (its tile shows the unchanged bottom) and the three thrusters
(1 cm higher with flat soles; tiles have no floor) kept their tiles.

Thay folder, 2026-12-07 (JOBS "thay-1207", see `Tools/model-pipeline/README.md`): 15 tiles re-shot at their
stored framings, the ones whose pose at the tile time moved 4 cm or more: Barbell, Incline Barbell, Decline
Barbell and Dumbbell Bench Press, Incline Dumbbell Press, Chest Press Machine, Deadlift, Sumo, Snatch-Grip,
Deficit and Stiff-Leg Deadlift, Nordic Hamstring Curl, Assisted Nordic Curl, Sliding Leg Curl and Single-Leg
Sliding Curl. `posetime.py` (run on a copy) moved three pose times, applied by hand: Deadlift 1.33 -> 1.5 s,
Nordic Hamstring Curl and Assisted Nordic Curl 2.0 -> 2.5 s. The Smith presses, landmines, dips, Pause, Larsen
and Reverse-Grip kept their tiles (0-0.4 cm at the tile time), Trap Bar Deadlift too (its new shot equals the
11-08 tile byte for byte), and Decline Cable Press's tile is its unchanged Standard stance. The old tiles are
in `SourceExports/_app_before_thay1207/tiles/`.

The model look: the first shots, in the Black look the harness simulator has saved, came out far darker than
the tiles they replace. Where the legs do not move between old and new (the four benches, Chest Press
Machine, Nordic), the leg pixels of the 10-21 tiles average 55-69 grey; Charcoal gives the same brightness
with a little blue (50-67 red, 62-76 blue) and Black 35-44. So the 10-21 tiles match Charcoal, as the 11-02
and 11-08 tiles do (Charcoal shots). All 15 were shot in Charcoal, and `shots.sh photo` now passes
`-trainer.modelLook charcoal` itself (`LOOK=black` etc. for another look, nothing saved; the edited script
reproduces the Sliding Leg Curl tile byte for byte). The 12-05 Belt Squat tile, shot in Black, was re-shot in
Charcoal (`lib-belt-squat` 9f2581c0 -> 52b52a4b, 94,891 B).

Thay folder, 2026-12-09 (JOBS "thay-1209", see `Tools/model-pipeline/README.md`): 13 back tiles re-shot in
Charcoal at their stored framings, the ones whose pose at the tile time moved 4 cm or more: Pull-Up, Chin-Up,
Wide-Grip, Neutral-Grip, Archer and Weighted Pull-Up, Neutral-Grip and Weighted Chin-Up, Landmine Row,
Renegade Row, Wide-Grip Seated Cable Row, Reverse-Grip T-Bar Row and Cable Shrug (4.0 cm, the soft knees).
`posetime.py` (run on a copy) moved three pose times; two applied by hand: Chin-Up 1.33 -> 1.5 s and
Reverse-Grip T-Bar Row 1.33 -> 1.67 s (both reach the top later now). Its Renegade Row pick, 5.33 s, is the
right arm's rep at the same height (hand 66 cm up), so the tile stays on the left arm at 1.33 s. Seal Row and Barbell Shrug kept their tiles
(0 cm at the tile time). The old tiles are in `SourceExports/_app_before_thay1209/tiles/`.

Thay folder, 2026-12-12 (JOBS "thay-1212", see `Tools/model-pipeline/README.md`): 6 shoulder tiles re-shot in
Charcoal at their stored framings and pose times, the ones whose pose at the tile time moved 4 cm or more:
Dumbbell Lateral Raise (20.8 cm, the arms forward at the top; 86ce0079 -> cccb94c2, 68,386 B), Face Pull (11.5 cm,
the right hand; ad051d13 -> c510ae7e, 87,872 B), Z Press (8.4 cm, the straight legs; 6a27a257 -> 6af72b68, 76,768 B),
Machine Shoulder Press (6.4 cm, the lockout; 5fb667d3 -> e52cf559, 97,879 B), Barbell Clean and Jerk and Split Jerk
(34.8 cm, the new split, navy shorts now; edd5f305 -> d3ebb23f, 57,763 B and 19407c25 -> 82ef483c, 58,148 B). Where
the body does not move between old and new (the legs), the tones match the old tiles within 2-4 levels (red 65-72
against 69-74).
`posetime.py` (run on a copy) moved four pose times, none applied: Split Jerk 1.17 -> 2.0 s (the stored time opens
the catch hold, 1.17-1.58 s; 2.0 s is the way up out of it), Barbell Clean and Jerk 4.5 -> 4.67 s (both on the way
up out of the split, the front foot stepping back, as in the old tile), Seated Barbell Overhead Press and Z Press
1.33 -> 1.83 s (the bar overhead at both; the arms' timing is unchanged, the pick moved with the new bottom pose
it measures from). Arnold Press (2.2 cm) and Seated Barbell Overhead Press (0 cm at the tile time) kept their tiles. The old
tiles are in `SourceExports/_app_before_thay1212/tiles/`.

THAY folder, 2026-12-13 (JOBS "thay-1213"): Barbell Curl (b5fd6eb6 -> e5770b42), Rope Pushdown (04e1fa3c -> 30f6bbeb) and
Assisted Dip (27bdbc1e -> b5ed476c) re-shot in Charcoal at their stored framings and pose times (1.33 s). The pose moved
9.8, 7.8 and 1.5 cm; the Assisted Dip and Rope Pushdown tiles also still showed the grey shorts, the models wear the navy
ones. The old tiles are in `SourceExports/_app_before_thay1213/tiles/`.

"New" folder, 2026-12-14 (JOBS "new-1214"): seven new tiles in Charcoal, Smith Machine Row, Kneeling Chest-Supported Row,
Plate-Loaded Lat Pulldown, Single-Arm Plate-Loaded Pulldown, Chest-Supported T-Bar Row, Belt Squat Romanian Deadlift and
Decline Cable Triceps Extension. Framings from `thumbsolve.py` at the trainer's own turn, pose times from `posetime.py`.
Smith Machine Row joined `BODY_ONLY`: the whole rack made the lifter tiny. Chest-Supported Lateral Raise keeps its
kneeling tile (stances have none).

Desktop "New" folder, 2026-12-15 (JOBS "beltsquat-1215", see `Tools/model-pipeline/README.md`): Belt Squat re-shot in
Charcoal at its stored framing and pose time (yaw -1.5, zoom 0.857, 1.33 s). `posetime.py` and `thumbsolve.py`, run on a
copy, kept both. At the tile time the shins are upright now and the hips further back (`lib-belt-squat` 52b52a4b ->
bd5bbfa0, 96,849 B). The old tile is in `SourceExports/_app_before_beltsquat1215/tiles/`.

Desktop "New" folder, 2026-12-18 (JOBS "new-1218", see `Tools/model-pipeline/README.md`): one new tile in Charcoal,
Dumbbell Around the World, at `posetime.py` 1.50 s (the dumbbells overhead) and `thumbsolve.py` yaw -0.25, zoom 0.770
(`lib-dumbbell-around-the-world` f452637e, 400 x 400, 55,477 B). Its Palms Forward stance shares the tile, as stances
do. The arms-out pose (~0.83 s) shows the circle better than the overhead one; the owner's call.

Desktop "New" folder, 2026-12-19 (JOBS "new-1219", see `Tools/model-pipeline/README.md`): one new tile in Charcoal,
Alternating Step-Up Jump. `posetime.py` picked 0.50 s, the right foot just landing on the step (the mirror of frame 1);
the tile is held at 0.67 s instead, four frames later, both heels down and the knees bent, which reads as the
exercise's stance at tile size. `thumbsolve.py` yaw -1.00, zoom 0.920, off [0.042, 0.045, -0.066] (body 0.920, all
1.001), both written to this folder (`lib-alternating-step-up-jump` 4e0ef562, 400 x 400, 68,661 B). Its Dumbbell
stance shares the tile, as stances do.

Desktop "NEW" folder, 2026-12-20 (JOBS "shuffle-1220", see `Tools/model-pipeline/README.md`): one new tile in
Charcoal, Lateral Step Shuffle, at `posetime.py` 0.67 s (the right foot on the step and the left on the floor, the
mirror of frame 1, hips hinged, the arms swung in turn) and `thumbsolve.py` yaw -0.70, zoom 0.932, off [-0.021,
0.073, 0.018] (body 0.932, all 1.011), both written to this folder (`lib-lateral-step-shuffle` d834e420, 400 x 400,
68,828 B). The tile keeps the three-quarter view, which shows the hinge, while the trainer card was turned to -0.15
afterwards: at 0.67 s the floor foot is the left one, on the camera's side of the step, so nothing hides here.

Desktop "New" folder, 2026-12-22 (JOBS "new-1222", see `Tools/model-pipeline/README.md`): 18 new tiles in Charcoal, all at
their `posetime.py` second. `thumbsolve.py` framed them at the trainer's yaw; the Smith deficit lifts, the belt squat
machine's sumo squat and B-stance deadlift and the bench-supported pulldown joined its `BODY_ONLY` list (the machine left the
lifter a third of the tile). Wall Romanian Deadlift was set by hand afterwards, 55 % of the way from "all of the wall" to "body
only", so the wall still reads as a wall. Seated Leg Raise (Over Barbell) shares the exercise's tile, as stances do.
The hip abduction's tile was shot again after `shorts/add_lining.py`: a dot of muscle showed on the shorts at that moment. The
other lined lifts show none at their tile's own camera and second (measured the way `find_leaks.py` does), so their tiles are
the pictures from before the lining.

| Exercise | Still (s) | Yaw | Zoom | Tile md5, bytes |
|---|---|---|---|---|
| Landmine Kickstand Romanian Deadlift | 1.83 | -1.80 | 1.321 | `lib-landmine-kickstand-romanian-deadlift` 66280291, 82,387 |
| Wall Romanian Deadlift | 1.83 | -1.30 | 1.043 | `lib-wall-romanian-deadlift` 5d1618df, 98,991 |
| Landmine Romanian Deadlift | 2.33 | -1.80 | 1.318 | `lib-landmine-romanian-deadlift` 1c5aaef1, 81,278 |
| Bench-Supported Dumbbell Romanian Deadlift | 2.33 | -1.20 | 1.338 | `lib-bench-supported-dumbbell-romanian-deadlift` aa4deb00, 99,626 |
| Belt Squat Machine B-Stance Romanian Deadlift | 2.33 | -1.80 | 1.302 | `lib-belt-squat-machine-b-stance-romanian-deadlift` bd852143, 119,314 |
| Smith Machine Deficit Stiff-Leg Deadlift | 2.33 | -0.60 | 1.155 | `lib-smith-machine-deficit-stiff-leg-deadlift` 08b021ba, 131,183 |
| Smith Machine Deficit Deadlift | 2.33 | -0.60 | 1.262 | `lib-smith-machine-deficit-deadlift` dcc6814b, 130,825 |
| Smith Machine Deficit Sumo Deadlift | 2.33 | -0.60 | 1.246 | `lib-smith-machine-deficit-sumo-deadlift` 776c3215, 131,517 |
| Bench-Supported Dumbbell Hip Abduction | 1.50 | -0.40 | 0.991 | `lib-bench-supported-dumbbell-hip-abduction` ae9b968d, 82,136 |
| Belt Squat Machine Calf Raise | 1.67 | -1.90 | 0.892 | `lib-belt-squat-machine-calf-raise` a2fe3524, 91,597 |
| Belt Squat Machine Step-Up | 1.67 | +1.40 | 0.868 | `lib-belt-squat-machine-step-up` cf970f09, 92,815 |
| Belt Squat Machine Split Squat | 2.17 | -1.20 | 1.119 | `lib-belt-squat-machine-split-squat` 24b8a3c5, 104,018 |
| Belt Squat Machine Sumo Squat | 2.17 | -1.00 | 1.268 | `lib-belt-squat-machine-sumo-squat` ef0682a0, 114,413 |
| Landmine Hack Squat | 2.17 | -0.80 | 1.088 | `lib-landmine-hack-squat` 27917144, 69,863 |
| Seated Leg Raise | 1.83 | -0.80 | 1.464 | `lib-seated-leg-raise` 24c98585, 131,193 |
| Bench-Supported Single-Arm Cable Pulldown | 1.67 | -2.50 | 1.076 | `lib-bench-supported-single-arm-cable-pulldown` 2c0b00e0, 126,878 |
| Floor-Seated Rope Lat Pulldown | 1.83 | -2.40 | 1.583 | `lib-floor-seated-rope-lat-pulldown` 5cc26f9a, 156,516 |
| Floor-Seated Rope High Row | 1.83 | -2.30 | 1.251 | `lib-floor-seated-rope-high-row` 8b255f18, 116,990 |
