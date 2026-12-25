# Model pipeline (raw Blender USD -> app-ready usdc)

Run with Blender's Python, which ships `pxr` and numpy:
`/Applications/Blender.app/Contents/Resources/5.1/python/bin/python3.13`

1. `survey2.py`, `survey3.py`, `pose2.py` — up axis, frame range, lights, parked
   props, equipment prims, which way the lifter faces.
2. `convert_all.py` (+ `curves2mesh.py`) — Z-up -> Y-up wrapper, lights and
   off-stage props deactivated, BasisCurves rebuilt as meshes, flattened into
   `GymWorkout/Resources/Models/<Group>/<Name>.usdc`. Edit `JOBS` per batch.
   Raw exports are read from `SourceExports/`, never from `Resources/`.
   Then `one_side_tiers.py <model.usdc> ...` on every converted model (see
   "One-sided highlights" below); it leaves two-sided lifts alone.
3. `framer.py` / `solve_all.py` / `solve_yaws.py` — fit yaw/zoom/offset for
   `ModelFraming` by projecting joints + equipment through the viewport camera.
4. `shot2.sh` + `montage.swift` — simulator screenshots (needs the harness in
   the two `*.harness.swift.txt` files swapped into a build; never commit it).
   `sync_build.sh` builds a scratch mirror of the project without raw exports.

5. `graft_bar.py <target.usdc> <donor.usdc>` — when an export keeps an
   animated `GYM_Barbell_ROOT` but loses the meshes under it (Back Squat,
   2026-09-24), copies a donor model's bar geometry and GYM materials into the
   target's bar root. Both roots must share rotation and scale; the script
   checks. Re-solve the framing afterwards: a 2.2 m bar needs more room.

Paths inside the scripts point at the session scratchpad; adjust before reuse.

Chest batch 101-131 (2026-09-25): the 28 exports on the HIKSEMI drive's
`100-131` folder were copied to `SourceExports/Chest3` (100, 127, 129 and 130
were never exported) and converted with `convert_all.py Chest3`. Framing was
solved at the trainer's real aspect with `ASPECT=0.5832 solve_all.py`
(`ASPECT` defaults to the old 0.74), then checked on simulator stills.

Batch 133-160 (2026-09-25): the drive's `131-160` folder (27 exports; 131
came with the chest batch, 132 and 136 were not exported) was copied to
`SourceExports/131-160` and converted with `convert_all.py 131-160`. The
Meadows row's export faces +x instead of +z, so its yaw is 2.71 for the same
rear three-quarter view the other rows get at -2; the rack pull is turned to
-2.5 so the rack's near upright clears the lifter, and the seal row is seen
side-on (-1.4).

Batch 161-190 (2026-09-25): the drive's `160-190` folder (30 exports, all
back lifts; 160 came with the previous batch) was copied to
`SourceExports/160-190` and converted with `convert_all.py 160-190`. Pull-ups
and pulldowns are seen from behind-left (-2.6) like the Pull-Up, cable rows
at -2.2 like the Seated Cable Row, machine rows at -2.4; the machine pullover
is turned three-quarter from the front (-0.9) because from its left side the
lever's plate hides the lifter.

Batch 191-240 (2026-09-26): the drive's `190-240` folder (46 exports; 207,
222, 224 and 237 were not exported) was copied to `SourceExports/190-240` and
converted with `convert_all.py 190-240/`: shoulders into `Shoulder/`, shrugs
into `Back/`, carries into `Abs/`, curls into `Biceps/`. The three carries walk
forward 1.4-2.8 m over the clip, straight at the camera, so `inplace.py` holds
the pelvis on its first-frame floor position and moves the dumbbells back by
the same drift (a treadmill walk; the dumbbells stay 0.081 m from the hand).
Re-run it after any re-conversion of those three. Framing was solved at
`ASPECT=0.5832` and checked on stills from a `HARNESS_VIEW` harness (the
viewport alone at 382x655, with an optional `HARNESS_FRAMING` override), since
the trainer shows no model until content exists: barbell lifts at -0.8 (-1.0
for the front raise) so the bar stops shrinking the lifter, landmine presses
at -1.0, the Z press at -1.3, chest-supported raises at -2.8, the side-lying
raises from the chest side (+0.8/+1.0), and the cable upright row (+0.6) and
rear-delt machine (+2.4) from the side away from their stacks, which hid the
lifter at the usual angles.

Shared anatomy body (2026-09-26, trial on the 12 core models): every model
carried the same 125-mesh anatomy rig, ~18 MB of its ~19 MB, which put the
app at the 4 GB bundle limit. `share_body.py body` writes the rig and its
materials once to `Resources/Models/Shared/AnatomyBody.usdc`, and
`share_body.py slim` rewrites a model as a small layer that references
`AnatomyBody.usdc`'s `/root` and keeps only what differs: the animation, the
skeleton's rest pose, the muscle-highlight colours and the equipment
(0.03-1.2 MB each). RealityKit resolves the reference next to the model in the
bundle, so nothing in the app changed; composed stages matched the originals
attribute for attribute and the stills matched pixel for pixel. Order for a
new model: `convert_all.py` -> (`inplace.py`) -> framing/probe -> `share_body.py
slim`. Scripts that read models set `PXR_AR_DEFAULT_SEARCH_PATH` to the Shared
folder so slim models open with the body; Blender itself needs the body file
beside the model to import one.

Clip lengths (2026-09-26): the 190-240 exports sample the skeleton over
frames 7-187 (1-181 for the push presses) while the props run 1-192.
RealityKit loops each clip over its own samples, so in live playback the
dumbbells drifted off the hands a little more every loop (stills were
fine). `pad_clips.py` adds a held sample at the stage's first and last
frame to every animated attribute — the value USD already holds there — so
all clips share one length; `pad_one.sh` runs it on one model and keeps the
result only if `same_motion.py` finds the pose unchanged at every frame
(half-precision scales round by ~5e-4). All 221 models were padded; run it
on every new model before slimming. Pipeline order: `convert_all.py` ->
(`inplace.py`) -> framing/probe -> `pad_one.sh` -> `slim_one.sh`.

Legs 300-350 (2026-09-26): the drive's `300-350` folder (11 exports: the
builder's quads series 316-325 and `01_curtsy_lunge` from their 30-leg set)
was copied to `SourceExports/300-350` and converted with `convert_all.py
300-350/` into `Legs/`. 325 was built as a reverse lunge in the Smith machine,
so its resource and library name say Reverse. Split squats and lunges are seen
nearly side-on (-1.3) like the Lunge; barbell and Smith lifts at -1.0 so the
plates and rails stay off the lifter; the curtsy lunge at -0.5 so the crossing
step reads; the Barbell Lunge three-quarter from the front (-0.6, bar ends may
crop) because side-on the near plate hid the head and the long step shrank the
lifter to 0.57. Every model was padded (`pad_one.sh`) and slimmed
(`slim_one.sh`); all 11 matched attribute for attribute.

Re-exports without the user (2026-09-27): a headless
`bpy.ops.wm.usd_export(filepath=…, export_animation=True, selected_objects_only=False)`
on the saved .blend reproduced the user's own export of 316 attribute for
attribute (`equiv.py`: only the env light's texture path differed), so the
fixed sources were exported that way into `SourceExports/`: the eleven
`BLENDER/02_Dui_truoc` legs (toe-out 15° for the squats and presses, 10° for
the lunges, Bulgarian front foot and step-up; toe bones and a ball-of-foot
rear foot on the walking and reverse lunges) into `SourceExports/Legs/`, and
193, 223, 225, 226, 233 into `SourceExports/190-240/`. Then `convert_all.py`,
`graft_bar.py` for the Back Squat (its export still loses the bar meshes; the
previous app model was the donor), `inplace.py` for the Farmer's Carry,
`pad_one.sh` and `slim_one.sh`.
The thirteen `BLENDER/03_Dui_sau_Mong` hamstring/glute files got the same
treatment (toe-out 10° at frame 1, the same turn kept for the whole clip so
moving legs keep their motion; the leg curls and bridges follow a fixed child
empty `REVIEW_ToeOut10_*`, so the turn is keyed on its parent). Their exports
went to `SourceExports/Legs2/` (071 to `Legs/`); 081 in that folder is the
leaning abduction variant (`HipAbductionMachineLean`, now slimmed too), and
077 Barbell Hip Thrust is not in the app yet.

Knees and late additions (2026-09-27): turning the legs for toe-out left the
knees pointing inside the toes on the lunges, step-up, hinges, bridges, hip
thrust, kickbacks and abductions, so those 13 files had each leg turned about
its hip-to-ankle line until the knee points along the toe (hip, ankle and foot
untouched; scratch `feet/knee_fix.py`, noted in both `GHI_CHU.md`) and were
re-exported into `SourceExports/Legs/` and `Legs2/`. The upright Hip
Abduction Machine (`BLENDER/exercises_50_100/081_hip_abduction_machine`, IK
feet on the machine's foot empties) got the same 10° toe-out and replaced
`Legs2/081_hip_abduction_machine.usdc`. 191 Seated Barbell Overhead Press and
199 Z Press were rebuilt through `_v2_build` with the rack fix (`cloud_fix`,
`mid_fwd`, `step`) and re-exported into `190-240/`. New jobs: 207 Seated
Dumbbell Lateral Raise, 222 Cable Rear Delt Row, 224 Dumbbell Upright Row and
077 Barbell Hip Thrust.

Batch 241-300 (2026-09-27): the drive's `241-300` folder had 26 exports
(241-280; the other sources in `BLENDER/exercises_191_280` were not exported).
They were copied into `SourceExports/241-300/`, converted into `Biceps/` and a
new `Forearms/` folder, padded and slimmed as usual, and framed with
`solve_all.py` (ASPECT=0.5832). The cable curls are framed from the side away
from the tower (the one-arm cable curl from its working side), and the barbell
preacher and drag curls nearer front-on so the plates clear the trunk and arms.

Grip holds redone (2026-09-28): the user re-saved 277-280 (Plate Pinch,
Dumbbell Static, Barbell Static, Towel Grip Hold) with only the forearms
highlighted (the triceps were red too) and exported them *without animation*
into the drive's `241-300/27:09` folder, on purpose: the holds are still. Such
an export carries the pose as the skeleton's `restTransforms` and binds no
SkelAnimation (Blender writes the evaluated pose there, so it matches what the
.blend shows). `convert_all.py` now accepts a static stage, and
`hold_static.py` writes that rest pose into the SkelAnimation as a held sample
at frames 1 and 192 and binds it, so the models play an 8 s still clip like
before (the fault ghosts and thumbnail stills assume a clip). Order:
`convert_all.py` -> `hold_static.py` -> `slim_one.sh` (no padding needed).
Against the previous models the body moved at most 2.3 cm (left leg on the
two static holds, hands on the towel hang) and the props not at all, so the
framing was kept.

Arnold Press redo (2026-09-28): the palms turned the wrong way. From
palms-to-face they supinated further (palms out, thumbs forward at frames
13-17) before reaching palms-forward, twisting the forearms ~230° with a flip
at 15→17 (60→80 on the way down): `exercises_13_49/build.py` (idx 30) swept
the palm axis through the forearm's own direction. The app's model came from
the user's edited `BLENDER/exercises_13_49/BLENDER/02_Vai/30_arnold_press.blend`
(elbow poles and seat moved), matched joint for joint. Only the
`CTRL_hand_ik_L/R` rotation keys (49 frames) were re-keyed there so the palms
pronate — to the face, facing each other, forward — with straight wrists, and
the dumbbells re-keyed from the new palms (script, notes and the original
.blend in `02_Vai/_backup_truoc_sua_xoay_tay_20260928/`). Forearm twist now
runs -25° → +93° with no flip; contact 0.5 mm. Exported headless into
`SourceExports/Shoulder/`, converted, padded and slimmed; against the old model
only the hands, forearm muscles and dumbbells moved (up to 12 cm mid-turn, none
at the top), so framing, thumbnail and fault ghosts were kept. The build copy
in `exercises_13_49/30_arnold_press/` and build.py still carry the old bug.

30-leg set 02-27 (2026-09-28): the drive's `300-350/27_9` folder (23
exports of the builder's 30-leg set: lateral lunge, Cossack and sumo squats,
kettlebell goblet, box, pause, safety-bar, Zercher, overhead and landmine
squats, belt, pendulum and V-squat machines, vertical, 45°, single-leg,
narrow- and wide-stance leg presses, heel-elevated, cyclist and pistol
squats; 16, 22 and 23 were not exported) was copied to
`SourceExports/300-350/` and converted with `convert_all.py <stems>` (pass the
stems: a bare `300-350/` also matches the older 300-350 jobs, whose sources
are no longer in SourceExports) into `Legs/`, padded and slimmed. The box,
safety-bar and Zercher clips run 10 s and the pause squat 12 s. Framing was
solved at `ASPECT=0.5832` and checked on viewport stills: free squats from
the front-left (-0.5 to -1.0), the side-shifting lateral lunge and Cossack
squat near front-on (-0.3; the lateral lunge's 1.1 m of travel keeps its
lifter small at 0.60), the landmine squat at -0.9 with its 1.5 m bar left to
crop, the pendulum and V-squat side-on (-1.3), the belt squat side-on too (-1.5;
from the front-left its weight trolley and plates hid the knees and feet),
and the leg presses from the rear three-quarter (-2.0; -2.2 for the vertical press) — from the front the
sled and frame hid the lifter, side-on the near upright crossed the legs, and
from behind the back pad hid the trunk. The assisted pistol is turned to -1.6
so its upright stands behind the head. `Tools/trainer-content/briefs_legs30/`
holds a motion brief per model (`brief.py`: knee, hip, thigh and shin angles,
trunk lean, ankle and hand positions and moving equipment every 0.5 s, rep
phases from pelvis height or, for the presses, knee angle).

Calves 083-087 (2026-09-28): the drive's `Calf 83-` folder (standing machine,
seated, leg-press, single-leg and Smith machine calf raises) was copied to
`SourceExports/Calf/`, converted into `Legs/` with `convert_all.py Calf/`,
padded and slimmed. Framed at -1.3 (standing, seated, single-leg: the heel
rise reads from the side), -2.4 for the leg-press calf raise (rear
three-quarter, as the leg presses) and -0.8 for the Smith calf raise (from
further round, the stored plates and the rails cover the lifter). `brief.py`
now also writes the ankle angle and foot pitch and reads calf raises' rep
phases from the ankle angle. The standing models lower the heels only to about
flat (ankle ~99°), not below the step.

Exercises 1-50 redone (2026-09-29): the user re-did 1-50 in Blender and
exported them to the drive's `1-100 🟢` folder (with 061-190 and the named
gated/extra models, which were left for later). The 35 numbered files 01-050
(the 🟢 copy of 33; 12, 18-22, 26, 30-32, 34, 38, 40, 41 and 43 were not
redone) were copied to `SourceExports/1-50/` without the 🟢 marks and
converted with `convert_all.py 1-50/`, padded (`pad_one.sh`) and slimmed
(`slim_one.sh`, all attribute-for-attribute). 26 replace existing models; 15
Pendlay Row, 42 Dumbbell Curl, 44 Incline Dumbbell Curl, 45 Preacher Curl (EZ
bar), 46 Cable Curl, 47 Bayesian Cable Curl, 48 Reverse Curl, 49 Wrist Curl
(`Forearms/`) and 050 Close-Grip Bench Press (`Triceps/`) are new. The user's
`01_barbell_bench_press.usdc` had lost its armature — 120 one-joint
skeletons, no motion — because the .blend's `RIG` collection had its render
toggle off (the exporter evaluates in render mode); it was re-exported
headless from `BLENDER/chest_series 🟢/01🟢_barbell_bench_press/` with
`bpy.data.collections['RIG'].hide_render = False` (not saved). A headless
export of 02 matched the user's except the camera. Old models are kept in the
session scratchpad (`old/`) for comparison. What changed: mostly the muscle
highlight tiers (rows now light the rear delts, cuff, rhomboids and traps
bright and the lats dim; the deadlift the quads bright; the flies the biceps
dim; the front raise the side delt; the rear-delt lifts the cuff), plus arm
paths on the bench press (continuous reps, elbows tucked ~5 cm), chest press
machine, bent-over row, one-arm row, straight-arm pulldown and the presses,
and moved equipment (incline/decline racks, row bench and pads, back
extension rail). The Chest-Supported Row Machine's skeleton root bone now
sits 0.51 m under the floor; it is not drawn, so `framer.py` (and the
thumbnails' `framer_still.py`) now leave the `root` joint out.
The new exercises were framed with `solve_all.py` at `ASPECT=0.5832`:
curls and the reverse curl at -0.4 like the Biceps Curl, the incline curl
-0.9, the preacher curl -0.8, the cable curl from the side (-1.4, its two
low columns crop), the Bayesian curl -1.2 (its column behind on the left),
the wrist curl -0.7 like the Dumbbell Wrist Curl, the Pendlay row -2 like the
bent-over row, and the close-grip bench on the shared `.bench` preset.

Exercises 51-150 redone (2026-09-30): the same `1-100 🟢` folder's 49 files
numbered 51-150 (the 🟢 copies of 062 and 091; `Step-Up` = 069 and
`Single 🟢-Leg_Glute_Bridge` = 079) went to `SourceExports/51-150/` and were
converted with `convert_all.py 51-150/`, padded and slimmed; all 49 replace
existing models (resources unchanged). To save disk the raw copies of both
batches were removed from `SourceExports/` afterwards (the drive keeps them;
only the headless 01 re-export is kept in `SourceExports/1-50/`). Every export was intact (one 205/207
joint skeleton, no cameras). The changes are again mostly the highlight tiers
(the rows as in 1-50; push-up variants now light the triceps bright; the
glute bridges the quads; the RDLs, deadlifts, lunges and hangs the forearms
dim), a few hand/handle moves (Leg Press arms onto side handles, Cable Hip
Abduction, Single-Arm Landmine Press, Single-Arm Cable Fly) and small
machine-part moves. The Leg Press is now framed from the rear three-quarter
(-2.0) like the 45-Degree Leg Press: at -0.6 the footplate hid the lifter and
the new arms left the frame. `convert_all.py` now also deactivates Camera
prims (the redone 04 Dumbbell Bench Press carried two, and RealityKit could
render through them).

Exercises 151-190 and the gated models redone (2026-09-30): the last 37 files
of the `1-100 🟢` folder — 151-157 (not 153), 161-165, 167-174, 176-190 and
the gated `Biceps_Curl`, `Lunge` and `Lunge_Lean 🟢` (the 🟢 copy) — went to
`SourceExports/151-190/` and were converted with `convert_all.py 151-190/`,
padded and slimmed; all 37 replace existing models (resources unchanged).
Every export was intact (one 205/206-joint skeleton, one animation, no
cameras). Biceps Curl came back attribute-for-attribute identical to the app
model. The rest changed almost only in their highlight tiers: the rows as in
1-150 (rear delts and rotator cuff bright beside the upper back, lats dim;
Gorilla Row also the biceps bright), and the pull-ups and pulldowns the other
way (lats alone bright, trapezius and rhomboids down to dim; the Machine Lat
Pulldown kept its tiers). Motion is unchanged on 29 models; the Lunge and
Lunge (Lean) hold the elbows ~17 cm further back, and the Meadows Row,
Wide-Grip Lat Pulldown (top elbow 149° instead of 165°), Dumbbell Pullover Row
and V-Bar Lat Pulldown moved the elbows 3-16 cm. A few machine parts were
removed (thigh-roll supports, pull-up assist guides, a base tie) and the
Neutral-Grip Pull-Up's parallel handles rebuilt. Framings were kept.
To save disk, `SourceExports/151-190/` was removed afterwards (the drive
keeps the files).

Redone 190-280 folder (2026-09-30): the drive's `190-280 🟢` folder held 22
exports — 21 shoulder, carry, curl and grip models already in the app, and
264 Machine Preacher Curl, new (`Biceps/MachinePreacherCurl`, the Q191 curl
machine with both arms). Copied to `SourceExports/190-280/`, converted with
`convert_all.py 190-280/`, `inplace.py` for the Suitcase Carry (it walks
2.8 m), padded and slimmed. The grip holds 277-280 came as animated clips
this time (pose within 2 cm of the static ones), so `hold_static.py` was not
needed. The dumbbell and landmine presses changed their arm paths (hands up
to 32 cm), so the Neutral-Grip, Standing and Single-Arm Dumbbell Presses and
the Half-Kneeling Landmine Press were re-solved (ASPECT=0.5832); the Machine
Preacher Curl is framed like the Single-Arm Machine Curl (-1.0).
The 225 Cable Upright Row now runs one centre cable: the user shrank the
unused left cable's pieces to a zero scale, which made `ComputeWorldBound`
return ±1e38 and parked the whole cable station. `convert_all.py` now
switches off zero-scaled parts (`collapsed`), reads the parking test from
the remaining meshes only, and takes an `OFF` list of parts to switch off by
hand (the three left-cable pieces that still drew a line between the feet).
The raw copies in `SourceExports/190-280/` were removed afterwards to save
disk (the drive keeps them); re-copy them before re-converting.

351-400 folder (2026-09-30): the drive's `351-400` folder held the 27
🟢-approved exports of the builder's 356-400 hamstring/glute set (372,
376-380, 383-392, 394 and 399 were not exported). All are new: copied to
`SourceExports/351-400/`, converted with `convert_all.py 351-400/` into
`Legs/`, padded and slimmed. The Assisted Nordic Curl's elastic band is a
skinned mesh with a one-joint skeleton of its own, exported ahead of the rig:
the app's joint tracking (`USDZViewport.track`) now looks under
`Anatomy_MasterRig` first, and the Tools scripts that took the first
skeleton they met now sort the rig's to the front. Framings were solved at
`ASPECT=0.5832` and checked on stills: single-leg and B-stance RDLs and the
leg curls side-on (-1.3), Smith and cable lifts -1.0, kettlebell RDL and
dumbbell deadlift -0.8, the standing and seated good mornings from
behind-left (-2.3; side-on the near plate hid the head), Nordic and GHR -1.4
(the Nordic framed on the lifter, its floor rail left to crop), floor curls
-1.35, frog pumps side-on (-1.57), adduction/abduction -0.3, and the
side-lying abduction and clamshell from behind (3.14) so the lit glutes show.
The raw copies in `SourceExports/351-400/` were removed afterwards to save
disk (the drive keeps them).

401-500 folder (2026-10-04): the drive's `1-500/401-500` folder held 141
exports: re-exports of models already in the app (056-376, several marked
🟢/🔴) and the builder's new 401-500 set. Asked for "30 new from 106", the 30
exports from 106 on whose exercise was not in the app were copied to
`SourceExports/401-500/` and converted with `convert_all.py 401-500/`: 127
Landmine Chest Press, 129/130 Chest Dip and Weighted Chest Dip, 132 Decline
and 136 Plyometric Push-Up into `Chest/`; 246 Rope, 248 Cross-Body and 249
Incline Hammer Curls, 251 Zottman, 255 Strict, 256 21s (`Curl21s`), 257 EZ-Bar
21s, 258 Waiter, 262 Dumbbell Reverse and 267 Seated Dumbbell Curls into
`Biceps/`; 275 Wrist Roller into `Forearms/`; 376 Dumbbell Hip Thrust and
thirteen calf raises (401, 403-414; 411 is `SingleLegMachineCalfRaise`, 414
`BodyweightCalfRaise`) into `Legs/`. The re-exports were left alone. Every
export was intact: one 211-joint skeleton, one animation, no camera prims
(the `*_Camera`/`REVIEW_Direct_*` prims are empty xforms); 256 and 257 run
1-1056 (44 s, 3 x 7 reps). All 30 were padded (`pad_one.sh`) and slimmed
(`slim_one.sh`, attribute for attribute, 0.6-3.2 MB). Framings were solved at
`ASPECT=0.5832` and picked on viewport stills: curls at -0.4/-0.5 like the
Dumbbell Curl, the incline and seated curls at -0.9/-0.6, the rope hammer curl
from the side away from the tower (+1.4, like the Cable Hammer Curl); the two
barbell curls side-on enough that the 2.2 m bar stops shrinking the lifter
(-0.9 for the 21s, -1.0 for the Strict Curl, its wall behind); the landmine
press at -0.8 framed on the lifter with the bar left to crop; push-ups -1.2,
dips -1.0, the hip thrust -0.7 like the Barbell Hip Thrust; standing, donkey
and dumbbell-seated calf raises side-on (-1.3); the barbell seated raise -0.8
(side-on its near plate hid the knees), the Smith seated raise -0.4 (from the
side the plate and uprights hid the lifter), the hack squat raise -0.6 like
the Hack Squat, and the calf press and horizontal leg press raise -1.3 with
their machines left to crop (from behind the seat backs hid the lifter).
The raw copies are in `SourceExports/401-500/` (about 550 MB; the drive keeps
them too, so they can be removed).

Second round from the same folder (2026-10-04, "thêm tiếp 30 bài"): the next
30 new exports by number, 415-444, copied to `SourceExports/401-500/` and
converted by passing their number prefixes (`convert_all.py 401-500/415_ …`;
the first round's raw copies had been removed to free disk): six more calf
lifts and five tibialis raises into `Legs/`, nineteen sit-ups, crunches,
cable/machine crunches, V-ups, the dead bug, bird dog and hollow body work
into `Abs/`. All intact (one 211-joint skeleton, one animation, no cameras),
padded and slimmed (0.5-1.6 MB). The floor lifts lie on a mat, which
`solve_all.py` counts as equipment and which halved their zoom; they were
solved with the mat left to crop (`body`), at -1.35 (side-on, like the
Reverse Crunch) or -0.8 where a twist, an alternating limb or the band reads
better from the front-left. Standing calf and tibialis lifts are side-on
(-1.3), the walk on toes -1.0, the banded seated ones -0.8, the cable
crunches -1.35 (the oblique one -0.4, so the side bend reads), the machine
and Ab Coaster crunches -1.35. The Toe Touch Crunch is seen from behind the
head (-2.3, zoom 0.85, set by hand): side-on, its curled trunk hides behind
the vertical legs, and the solver's own answers for this pose came out far
too close (zoom 1.0-1.4 with large offsets), so check a compact pose's solve
on a still before trusting it. Nine new exports numbered 380-399 appeared in
the folder that evening (and re-exports of 19 and 320); they were left for a
later round.

Third round, 445-474 (2026-10-05, "30 bài tiếp theo"): the session
scratchpad holding the round-1/2 helper scripts was wiped (a reboot clears
/private/tmp), so the helpers were rewritten into the repo: `integrity.py`,
`facing.py`, `tiers.py`, `solve_pick.py` here and the shooting/lab scripts in
`Tools/lab/`. The round-2 raw copies were removed and 445-474 copied in;
all intact (211-joint skeleton, one animation, no cameras), converted into
`Abs/` (leg raises and kicks, planks, side bends, chops, rotations, twists,
rollouts, the bear crawl, carry marches), `Legs/` (three thrusters) and
`Shoulder/` (Clean and Press), padded and slimmed (0.5-1.3 MB). The RKC,
weighted and Copenhagen planks hold still; the carry marches march in place;
the bear crawl rocks ~14 cm. Framings were picked on stills of two
candidates each: floor and plank work side-on (-1.35) or front-left (-0.8)
with the mat left to crop, the hanging oblique knee raise -0.5 so the twist
reads, side bends, chops and rotations near front-on (-0.3 to +0.5, the cable
station kept out of the lifter's way), thrusters and the clean and press
-0.6/-0.8. The Side Plank Hip Lift and Copenhagen Plank are seen side-on
(+1.5, like the Side Plank): front-on, the solver again returned an
over-zoomed framing (as for the Toe Touch Crunch).

Desktop "1-100" folder (2026-10-10): 55 exports on `~/Desktop/1-100` (plus
a `textures/` folder for the female model). 34 re-export models already in
the app — the 22 male exports marked 🟢 (050-099, the 🟢 copy of 052) and
twelve of the 30-leg set (01, 04-09, 12, 24-27, unmarked) — and were copied
to `SourceExports/1-100-1010/` without the marks, converted with
`convert_all.py 1-100-1010/`, padded and slimmed (all attribute for
attribute). 081 is the leaning abduction variant's .blend (as in `Legs2/`
since 2026-09-27): its body matches `HipAbductionMachineLean` joint for joint,
so it replaced that model; the upright Hip Abduction Machine keeps its
2026-09-27 model. Left out at first: the exports still named 🔴 (052's older
copy, 057, 062, 068, 071, 072; see below), five new leg exercises (below)
and ten exports of the female model (a 235-joint rig with its own textures:
the 01-05 leg-press stances, three of them also marked 🟢, the 097 ab wheel
rollout and cable step downs), which the app has no body for. All 34 are
intact: one 211-joint skeleton (the 205 of the old models plus `toe_L/R` and
four `FF_` foot helpers), one animation, no cameras. The old models are kept
in the session scratchpad (`old/`). Sixteen came back with the same body
motion (Cable Glute Kickback also with the same paint and equipment, only its
materials restructured; the Lean abduction with a tidied machine), six moved
by 2-7 cm (the hands on four, the elbows on the Bench Dip, the knees on the
Landmine Squat), and twelve changed: the Cable Wood Chop is now a long-armed
high-to-low chop (the hands up to 91 cm from where the old clip had them, the
whole body also shifted), the Step-Up leans further forward at the start, and
the Curtsy Lunge, Barbell Hip Thrust, Close-Grip Bench Press, Dumbbell
Overhead Triceps Extension, Single-Arm Cable Pushdown, Decline Crunch,
Heel-Elevated Squat (the bar), the two pistols and the Single-Leg Glute
Bridge moved the arms, the bar or the free leg 11-28 cm. Several got new
equipment: the GYM bench under the Skull Crusher, Bench Dip, Close-Grip Bench
Press and Barbell Hip Thrust, an ABB decline bench under the Decline Crunch,
a slant board in place of the heel wedges, and recoloured mats and pads. The
twelve, the Bench Dip and the Landmine Squat were checked on old/new trainer
stills at their framings; all framings were kept.
The new highlight materials are `FF_Highlight_<Group>_<side>`, one per
muscle group, so a group lights together (all three glutes on the abduction
machine, the soleus with the gastrocnemius on the calf raises). Blender
drives their colour. Most exports carry the level in the diffuse (1.0
bright, 0.256 dim) with a matching emissive (0.153 / 0.038), the emissive on
the working side only in one-sided lifts; on the Lean abduction's glutes and
the Seated Calf Raise's calves the diffuse is capped at 0.15 and only the
emissive shows the level, which RealityKit still shows as the same hot red.
`tiers.py` now takes the larger of the diffuse and the emissive / 0.153.
The chest-series rigs (and a few that borrow them: Close-Grip Bench Press,
Belt Squat Narrow, Narrow-Stance Leg Press) split the chest into
`FF_Highlight_UpperChest` / `MidChest` / `LowerChest`, bound to the
pectoralis major's clavicular, sternal and abdominal meshes, so one head can
be bright and the others dim; the other rigs bind all three heads to one
`FF_Highlight_Chest`. `Tools/body-map/chest_paint.py` reads the three heads
off every model into `GymWorkout/Models/ChestPaint.swift` for the muscle map
(2026-10-22); re-run it after a re-paint.
The same folder's five new exercises (22 single-leg extension, 23 Smith
machine front squat, 28 dumbbell lateral step-up, 29 barbell step-up, 30 hip
adduction machine) went in the same evening: copied to
`SourceExports/1-100-1010/`, converted (`convert_all.py 1-100-1010/22_ …`),
padded and slimmed (0.8-1.2 MB). The single-leg extension works the left
leg only (knee 93°->168°, two reps); the lateral step-up's box sits at the
lifter's left; the barbell step-up plants the left foot on a box in front;
the adduction machine closes the knees from 0.78 m apart to 0.24 m. Framings
were picked on stills: the leg extension and Smith front squat at -1.0, the
lateral step-up front-on (0) so the sideways step reads, the barbell step-up
at -0.9 like the Step-Up, the adduction machine at -0.3 like the abduction
machine. The single-leg extension lights the glutes bright with the quads,
though a seated knee extension barely uses them; the content keeps them a
low secondary row until the paint is settled.
The folder's five exports still named 🔴 (057 Assisted Dip, 062 Bulgarian
Split Squat, 068 Smith Machine Squat, 071/072 Romanian and Dumbbell Romanian
Deadlift) are the approved versions: their .blend files on the drive are
renamed 🟢 and were exported right after their last save; only the export
names kept the old notes (the owner confirmed). They replaced the app's
models the same way (`SourceExports/1-100-1010/`, converted, padded, slimmed;
old copies in the scratchpad's `old/`). The two RDLs now bend the knees from
20° standing to 42° at the bottom of the hinge (18-30° before) and send the
pelvis 29 cm back (22 cm); the Smith Machine Squat stands in a new Smith rack
(`GYM_M30_Root`) with a new bar; the Bulgarian Split Squat's rear foot rests
on a new GYM bench; the Assisted Dip's chest and front delts are now painted
bright. Framings were kept (checked on old/new stills).

Female model (2026-10-10): the folder's ten female exports are a separate
235-joint rig (the male rig's joint names plus the same toe/`FF_` foot
joints) with three JPEG base colours (skin/head, sports bra, shorts). The
owner asked for them in the main library, with no female mode: the two
stance sets became one exercise each with a stance picker in the trainer
(see below), 097 replaced the male Ab Wheel Rollout, and the cable step-down
is new. The sets are two machines: the Pendulum Squat (`Pendulum Varian🟢`,
exports 01/02/03/05 at 192 frames; 04 wide had no export and was exported
headless from its approved .blend) and the Hack Squat (`Done 🟢 HackSquat
Varians`, exports 02/04/05 🟢 at 144 frames; 01 and 03 exported headless; a
headless export of 02 matched the owner's attribute for attribute except the
texture paths). The older 04_wide_stance (01:51) was superseded. All twelve
go through `female_pipeline.sh`: `convert_all.py female-1010/` (the jobs
switch off each export's studio floor, which the app does not hide),
`retex.py` (Flatten() anchors the texture paths to the source folder; they
are rewritten to bare names, `FemaleShorts/FemaleBra/FemaleHead_basecolor.jpg`,
copied into `Resources/Models/Shared` so they sit next to every model in the
bundle; RealityKit shows them), `pad_one.sh`, `rename_rig.py` (the hack-squat
exports name their rig `Anatomy_MasterRig_001` beside an empty inactive
`Anatomy_MasterRig`; the rename re-points 293 target lists, joints unchanged)
and a slim against a female body. The pendulum set, the ab wheel and the
step-down share `Shared/AnatomyBodyFemale.usdc` (63.5 MB, built from the
standard pendulum); the hack squat's rig is pressed against its back pad, so
its meshes differ and it has its own `Shared/AnatomyBodyFemaleHack.usdc`.
Every model slims to 0.8-1.9 MB, attribute for attribute. `share_body.py`
now writes the reference to whichever body it slims against.
Framings: the hack squat from the front-left three-quarter (0.6), so the
stance width reads; the pendulum side-on (0): from either three-quarter its
pivot column or its pad hides the lifter; the step-down at -1.0. The
pendulum's stances light different muscles (high: glutes; low and standard:
quads; wide: adductors and sartorius; narrow: vastus lateralis), and so do
the hack squat's.

Re-exports the same evening (owner): 22 Single-Leg Extension with the glutes
unlit and 05 Barbell Sumo Squat with the erectors dim, like the Back Squat.
Both came back with the same motion (0.0 cm) and equipment; converted,
padded, slimmed, and their tiles re-shot.

Desktop "100-200" folder, part 1 (2026-10-11): `~/Desktop/100-200` holds 77
exports, 103-200 and a few of 201-272, all re-tuned by the owner in Blender
(machines swapped for the `Gym_CacMayMoi` library ones, red notes fixed,
muscles re-painted); the owner asked for every file to replace its model,
the unchanged ones too, since their paint changed. The 46 whose body motion
matches the app model went first: copied to `SourceExports/100-200-1011/`
without the spaces in their names, converted with
`convert_all.py 100-200-1011/`, padded and slimmed (all attribute for
attribute, 68 MB for the 46). All intact: one 211-joint skeleton, one
animation over 1-192, no cameras. The old models are kept in the session
scratchpad (`old/`). Against the app models (world-space hands, feet,
forearms, shins, head and pelvis every 4 frames): 40 within 0.9 cm; 241-243
within 2-7.5 cm; 105, 116 and 120 lift the whole lifter 25 cm onto the N11
decline bench (the drive's `Fix_101_120` round) with the joint motion
otherwise unchanged. Equipment: Smith M30 on 103-105, the GYM bench under
106-112, 115, 119, 138, 139 and under the hands or feet of 131/132, the
M29 dual pulley on 113-120, 174, 181 and 182 (3.1 m wide and 2.34 m tall
where the old towers were 2.5 m and 2.05 m; the single-arm lifts now stand
in the whole station, and the pulldown and rows have it in front of the
lifter), the N11 decline bench on 105/116/120, and M04 with the shared lat
pad set on 173. The twenty shoulder, curl and wrist models (198-272) kept
their equipment. Paint: 34 kept their tiers; twelve changed (triceps and
front delts bright on the one-arm and decline presses, the side delt on the
landmine presses, the front delt on the one-arm cable fly, the side delt and
triceps on the Single-Arm Dumbbell Shoulder Press with the front delt dim,
the trapezius and rhomboids down to dim on the Cable Y-Raise and Lu Raise,
the brachialis down to dim on three curls). Every trainer framing was kept:
old/new viewport stills at 0 and 2 s show each lifter clear of the new
machines and nothing cropped (`solve_pick.py`, which counts the new
`toe_`/`FF_` joints as body, would have zoomed the bench lifts out 5-10%).
Part 2 is the other 31 files: 27 whose motion changed (122-126, 129, 130,
168-172, 175-180, 183-187, 190, 196, 202, 203), the 158 Smith high/low and
173 side-lean variants (to join their exercises as pickers, owner's call)
and 237 Concentration Curl (new).

Desktop "100-200" folder, part 2 (2026-10-11): the other 31 files went to
`SourceExports/100-200-1011/` and were converted, padded and slimmed the
same way (all attribute for attribute, 81 MB): 27 re-exports whose motion
changed with their new machines and the owner's red-note fixes, the two 158
Smith inverted rows (`Back/InvertedRowSmithLow`, bar 0.75 m;
`Back/InvertedRowSmithHigh`, bar 1.08 m), the 173 side-lean pulldown
(`Back/SingleArmLatPulldownSideLean`) and 237 (`Biceps/ConcentrationCurl`,
new). All intact (211 joints, one animation over 1-192, no cameras). The 27
moved hands, feet or head 12-70 cm against the app models (world space):
the chest machines now sit the lifter on N29 (iso-lateral, plate-loaded),
the rebuilt incline press, N28 (decline) and the rebuilt wide press with
the torso leaned onto the back pad; the dips round the upper back (torso
40->57°); 168 kneels on N32; 169-175 share the black rounded seat and thigh
rollers (169/170 lean back to ~30° and pull the bar to the upper chest);
176/177 pull N24's shortened levers; 178-180/184 sit on the seated-row
station, 183 on M29; 185-187 row the plate-loaded iso-lateral machine; 190
uses a new pullover machine; 196, 202 and 203 were re-made by the owner on
2026-10-10. Paint changed on eight: the dips' triceps down to dim, the Rope
Lat Pulldown's trapezius and rhomboids down to dim, the biceps bright on
the two one-arm rows, the trapezius and rhomboids newly dim on the Seated
Dumbbell Press, and the triceps bright on the Single-Arm Cable Shoulder
Press. Both cable shoulder presses and part 1's Single-Arm Dumbbell
Shoulder Press had come with the front delt dim, a paint slip (owner,
2026-10-11): `MH_FrontDelt` was set back to 2 in the three .blend files
headless, saved in place and re-exported with the owner's settings
(`usd_export(export_animation=True, selected_objects_only=False)`; a test
export of an untouched file matched his own except UV noise of 6e-8 and the
environment texture path), the new exports differing from his only in the
front delt colours; they replaced his files in `~/Desktop/100-200` and the
app models (drive folder `Fix_FrontDelt_20261011`, with backups).
Framings: old/new viewport stills at 0-5 s and solver candidates. Nineteen
kept theirs; the dips (head at the top edge with the deeper lean), the
Machine Pull-Up (hands above the frame), the Machine and Iso-Lateral Lat
Pulldowns (hands above the frame), the Seated Dumbbell Press (dumbbells at
the top edge) and the Cable Shoulder Press (a small lifter in the M29) took
`solve_pick.py`'s; the Decline Chest Press Machine is now seen from the
front (yaw 0), since N28's yellow lever arms hid the lifter from -0.7, 0.7
and ±1.3. The Inverted Row now shows the Smith low bar, from behind the
head (-2.2; side-on the near plate hid the lifter), with the low and high
bars as stances; the old bar-stand model (`Back/InvertedRow`) is no longer
used. The side lean joins the Single-Arm Lat Pulldown as a second stance at
its framing (-2.6). The Concentration Curl is framed at -1.2, the working
left arm toward the camera. `probe.py` carries the new framings.

Desktop "300-400" folder (2026-10-12): `~/Desktop/300-400` holds 38 exports
(318-400): 26 re-exports of legs in the app, re-tuned by the owner (machines
swapped for the `Gym_CacMayMoi` ones, red notes fixed, muscles re-painted),
and twelve new: 377 Smith Machine, 378 Machine, 379 Single-Leg and 380
B-Stance Hip Thrusts, 383 Cable Pull-Through, 387 Standing Cable Hip
Extension, 388 Reverse Hyperextension, 389 Single-Leg Back Extension, 390
45-Degree Hip Extension (`Legs/HipExtension45`), 391 Kettlebell Swing, 392
Sumo Kettlebell Deadlift and 394 Kettlebell Deadlift, all into `Legs/`.
`SourceExports/300-400-1012/` holds them as hard links to the Desktop files
(byte-identical; the disk was full), converted with
`convert_all.py 300-400-1012/`, padded and slimmed (all attribute for
attribute, 0.7-2.4 MB each). All intact: one 211-joint skeleton, one
animation over 1-192; 320 carried a camera, switched off. The old models are
kept in the session scratchpad (`old/`). Against the app models (world-space
hands, elbows, feet, knees, head, pelvis, hips and chest every 4 frames): 13
within 1 cm (318-320, 322, 356, 358, 365, 368, 370, 393, 396, 397, 400); 364
and 360 shift the whole lifter 6-7 cm in their new bench and rack; 362, 361
and 359 hinge with the hands and head 10-16 cm off; 325, 323 and 324 change
the step (knees and feet 12-19 cm); 376 moves the head and elbows 14-15 cm on its new
bench; 371 and 395 hold the new station elsewhere (the hands and the left
elbow 12-27 cm); 398 rests the hands elsewhere (26-30 cm); 369's working foot
runs up to 31 cm from the old clip's. Equipment: the M30 Smith rack on
318, 320, 325, 360 and 365; the M29 dual station on 361 (with a new straight
bar), 371 and 395; the GYM bench under 364, 376 and 398, and moved on 319; a
new GHD on 368; 369's chest pad moved. Paint changed on five: the glutes now
bright on 319, 320 and 322 (adductors unlit; 320 also lights the hamstrings
dim), the quadriceps dim on 356, and the quadriceps bright with the forearms
dim on 393. Framings: the M30's near upright crossed the lifter at -1.0, so
318, 320 and 325 are now -0.7, 360 -0.6 and 365 -2.5 (behind-left, like the
other good mornings); the M29 tower hid 371's lifter at -1.3, so it is -2.1.
The others kept theirs (old/new viewport stills at 0-3 s). The new twelve
were solved with `solve_pick.py` and picked on stills: the hip thrusts at
-0.7 like the Dumbbell Hip Thrust (the Smith rack's plate hid the lifter
further round), the pull-through and swing side-on (-1.3), the standing cable
hip extension -1.8 (the M29 tower is in front of the lifter, and from -1.0 to
-1.35 it covered them), the reverse hyper -1.4, both back-extension benches
-1.9 like the Back Extension, the sumo kettlebell deadlift -0.5 and the
kettlebell deadlift -0.8 like the dumbbell deadlifts.
Disk (2026-10-12): the volume ran full during this round. The raw copies in
`SourceExports/` were first hard-linked to their byte-identical Desktop
originals, then (owner's call, after the round) the `1-100-1010`,
`100-200-1011`, `300-400-1012`, `151-190`, `241-300`, `300-350`, `401-500`
and `Calf` folders were moved to the Trash; re-copy the exports (or
re-export from the drive's .blend files) before re-converting any of them.
`1-50/` and `Shoulder/` (headless re-exports kept nowhere else) and
`female-1010/` stay.
398's export put the SkelRoot on /root rather than on the rig (its mini band
is now skinned to the rig's skeleton, outside `Anatomy_MasterRig`), and the
wrapper's `/root` Xform overrode it, so nothing was under a SkelRoot and the
app drew the body in its standing rest pose. `convert_all.py` now keeps a
SkelRoot type on the wrapper when the export's /root has one; 398 was
re-converted, padded and slimmed (the other 37 exports keep their SkelRoot
on the rig, as before).

One-sided highlights (2026-10-12): the owner paints one-sided lifts on the
working side only, but the app lit both sides. In the .blend the
`FF_Highlight_<Group>_<side>` materials take their Base Color from a
side-aware "Fitness side color" mix (the resting side's factor is 0, so it is
the mix's Color1, the unlit 0.0075 grey), while the Principled BSDF's Base
Color socket still carries an older side-blind driver. The USD exporter cannot
follow the mix, so it writes that stale socket value: the resting side came
out as red as the working one (1.0 bright, 0.206-0.256 dim), and only the
emissive (0.18 x the side factor) kept the side. Re-exporting does not help (a
fresh Cable_Step_Downs export the same evening had it too).
`one_side_tiers.py` sets a group's diffuse to the unlit grey when it is lit
with no emissive while its other side glows; 58 models changed (every
one-sided lift: single-arm rows, curls and presses, split squats, step-ups,
single-leg hinges and curls, kickbacks, abductions, side planks and bends),
each differing from before only in those diffuse values (`equiv.py`). Their
57 library tiles were re-shot. Run it after `convert_all.py` on every batch.

SSD "1-500/1-100" folder (2026-10-17): the owner re-saved all 99 exports
on 2026-10-14..16. They went in as plain swaps, to be re-tuned again
later; trainer content (cues, muscle rows, labels), fault ghosts and
library tiles were left as they were (owner's call). Copied to
`SourceExports/1-100-1017/` without the emoji and spaces in their names
(`_names.tsv` maps them back); the older non-🟢 `068_smith_machine_squat_narrow`
duplicate was left out. Against the app models (`drive_diff.py`, joints
both rigs have): 14 unchanged, 22 paint only, 14 equipment only, 38 with
new motion (5-70 cm), and 097 (the female ab wheel). 081 is still the leaning
abduction variant; 18 narrow/wide replace the Narrow-/Wide-Stance Leg Press
models. New: the Belt Squat (13 high/low/narrow/wide), 45-Degree Leg Press
(18 high/low) and Smith Machine Squat (068 narrow/wide) stances, joined to
their exercises as stance pickers with the base framing (Low leg press
zoomed out 4%), and two exercises with a model only: 055B Bent-Over Cable
Overhead Triceps Extension and 100 Pallof Press (framings from
`solve_pick.py`). The drive's `Single 🟢-Leg_Glute_Bridge` now differs from
079 (11 cm) and was left out; 079 still feeds the Single-Leg Glute Bridge.
The exports carry a bigger rig (219-225 joints with toe/`FF_` foot joints),
so their skin joint indices no longer match `Shared/AnatomyBody.usdc` and a
slim kept ~3 MB of body per model. `Shared/AnatomyBodyV2.usdc` (built with
`share_body.py body` from the new Back Squat) brings them back to 0.1-2.1
MB, attribute for attribute (the Assisted Dip stays ~20 MB, as before); `slim_one.sh` takes `BODY=` for it. Older
models keep `AnatomyBody.usdc`. 097 was retextured and slimmed against
`AnatomyBodyFemale.usdc` (3.3 MB; the female rig changed too). Framings were
kept: `solve_pick.py` at each current yaw, old vs new clip, moved by the
toe joints' ~5% (zoom) and ~3 cm (offset) everywhere; more only on the Leg
Extension (zoom 0.972 -> 0.911), the Cable Crunch (the lifter kneels 20 cm
from the old spot; offset shifted by that). The Russian Twist (8 cm by the
solver) kept its framing: on a still the old one was still centred.

Desktop "101-200" folder (2026-10-17): `~/Desktop/101-200` holds
95 exports (101-190, re-saved by the owner that day; no 159 or 165, 158 only
as the Smith high bar). The chest half, 101-140, went in first as plain swaps
like the SSD 1-100 round (cues, muscle rows, fault ghosts and library tiles
left for later): 46 files cloned (`cp -c`) to `SourceExports/101-200-1017/`
(103's name had a space; `_names.tsv`), converted, `one_side_tiers.py`
(106, 114, 118, 128 changed), padded and slimmed against
`AnatomyBodyV2.usdc` (all attribute for attribute, 0.9-5.3 MB, 85 MB). All
intact: one 224-228-joint skeleton, one animation over 1-192, no cameras.
Against the app models (`drive_diff.py`; the nine older models without toe
joints, 101, 102, 121, 128, 133-135, 137 and 140, were diffed without them):
paint changed on every one (mostly the secondary pectoral heads bright to
dim); 127, 128, 131 and 132 kept their motion; most others moved 3-9 cm;
more on 113/114/117/118 (head 25 cm, the M29), 121 (34 cm, a new cable
station), 129/130 (the AC32 dip station, the lifter 12 cm higher), 105/116
(the new decline bench) and 140 (a GYM bench, hands 42 cm). Six variants
are new stances (models only, the exercise's muscle list):
`InclineCablePressStraightUp`, `DeclineCablePressStraightUp`,
`HighToLowCableFlyToThighs` (hands down to the thighs),
`PlateLoadedChestPressHighHandles`, `ChestDipStraightLegs` and
`WeightedChestDipStraightLegs` (straight legs on a rack's dip handles).
Framings: solve at each current yaw, old vs new clip, then viewport stills
(new 40 at 0/2 s, old vs new for the eight largest changes). All kept except
the dips (body solve: offset y -0.17 -> -0.218 and -0.179 -> -0.225) and the
Decline Cable Press (hands ran off the right edge: zoom 0.692 -> 0.633). The
variants keep their base framing except the Decline Cable Press (solver's
own), the Plate-Loaded high handles (zoom 0.88, the head touched the top)
and the straight-leg dips (body solve).
The back half, 141-190 (49 files, the last saved at 22:27; nothing newer by
23:10), went in the same way the same evening, all 49 replacing their models
(173 with its side-lean stance, 158 the Smith high bar; the low bar is not in
the folder): `one_side_tiers.py` changed 151, 153, 156, 173 (both), 180, 182
and 187; slimmed 0.8-6.9 MB (93 MB). Against the app models: 143-146 and
187 kept their motion and changed paint (the quadriceps bright on 143-145,
the forearms unlit); the rows and pulldowns moved 1-7 cm on the
new rig; more on 141/142 (head 17-20 cm), 151-153 (the landmine rows, a
new pivot on 151), 155 (hands 47 cm), the five pull-ups and chin-ups
161-167 (legs hang straighter, feet 26-49 cm; new chains on the weighted
ones) and 176 (hands 63 cm on the Panatta pulldown). Every framing was kept:
old/new stills at 0/2 s for the fifteen largest changes matched (the
solver's 20% on the pull-ups was the old clip's bent legs).

Desktop "From 191" folder (2026-10-18): `~/Desktop/From 191` holds 90
exports (191-280, re-saved by the owner on 2026-10-18 00:54-14:06; no 238
Spider Curl). All went in as plain swaps like the 101-200 round (cues, muscle
rows, fault ghosts and library tiles left for later): cloned (`cp -c`) to
`SourceExports/191-280-1018/`, converted, `one_side_tiers.py` (15 changed:
the one-arm presses, raises, rotations and curls, the landmine presses and
the Suitcase Carry), `inplace.py` for the three carries (they walk 2.74 m
again), padded and slimmed against `AnatomyBodyV2.usdc` (all attribute for
attribute, 0.6-3.4 MB, 118 MB). All intact: one 223/227-joint skeleton, one
animation over 1-192 (1-1056 for the two 21s), no cameras. 225's export
still carries the three stray left-cable pieces on the floor, so `OFF`
switches them off for this folder too. Against the app models
(`drive_diff.py`; 194 without the toe joints): 44 kept their motion (under
1 cm), 20 moved 1-5 cm, 14 moved 5-15 cm, and nine more: 194 (hands 22 cm),
204 (35 cm), 205 (30 cm, the landmine bar moved), 221 (a new machine,
`RM_CTRL_RowMG3000`, the lifter 17 cm higher), 222 (39 cm, the cable
station moved), 245 (head 22 cm) and the three carries (walking). Equipment
moved on most (dumbbells and bars 2-12 cm, cable stations up to 65 cm); 280
has new towels. Paint changed on 23 (on the converted models): the front
delt down to dim, only the side delt bright, on eight overhead presses (191,
192, 194-196, 198, 202, 203; on 2026-10-11 this pattern was a slip, but
this time the owner confirmed it is intended, as is every other paint change
here); the side delt down to dim
on the landmine presses; the front delt unlit on the lateral raises; the
trapezius and rhomboids down to dim on 210 and 220; the triceps bright on
204; the rotator cuff bright on 222; the forearms unlit on 230, 232 and the
Farmer's and Suitcase Carries; the upper back unlit on 280. New: 215B
(`Shoulder/CableFrontRaiseRope`) joins the Cable Front Raise as a "Rope"
stance, and 259 Lying Cable Curl (`Biceps/LyingCableCurl`, on a floor mat)
and 261 Cable Reverse Curl (`Biceps/CableReverseCurl`) are new exercises
with a model only. Framings: solve at each current yaw, old vs new clip, then
viewport stills (all 87 at 2 s; 0-5 s for the six largest changes). Every
framing was kept. The solver's 40-56% on the carries was spurious: the new
rig's `FF_` foot pivots sit under `CTRL_foot_ik_*`, keep walking after
`inplace.py` (it holds only the pelvis), and `framer.py` filters joints by
their own name, not their parents', so it counted them; without joints under
`CTRL`/`MCH` the carries solve within 3 cm of their framings. The Machine Rear
Delt Row's new machine seats the lifter 17 cm higher (the body solve wants
zoom 0.828), but on stills the head stays clear of the top. The new ones were
solved at the related exercises' yaws and picked on stills: the rope stance
at the Cable Front Raise's -0.55, the Lying Cable Curl side-on at -1.3 like
the floor lifts (at -1.0 the stack covered the feet), the Cable Reverse Curl
at -1.4 like the Cable Curl.

Desktop "Women exsercise" folder (2026-10-18): eight female-model exports
saved 2026-10-12/13. Cable Step Downs was already in the app (the Cable
Knee-Drive Kickback, converted three minutes after this export; same motion,
the paint and M29 differences are `one_side_tiers.py` and the cable tubes).
The other seven are new, each from a .blend in `~/Desktop/Model and Female
Exsercise/Blender Model WOmen/` saved just before its export: the vertical
hack squat in five stances (`Vertical Hack Squat/`, not marked 🟢; a
different machine, `VHS_*`, from the app's female Hack Squat, and 192
frames) and two 🟢 glute kickbacks, the Standing Hinge Kickback (90°, left
leg, the step-down's M29 and ankle cuff) and the Incline Bench Cable Kickback
(kneeling on the BRTW DZ83 bench, right leg). Cloned to
`SourceExports/women-1018/` with plain names, converted (each export's studio
floor off: `VHS_StudioFloor`, `CSD_Floor`, `IBK_Floor`), `retex.py`,
`one_side_tiers.py` (the resting leg on both kickbacks), padded, the garments
given their rest shapes (`bake_rest.py` headless on each .blend, then
`merge_rest.py`) and slimmed against `AnatomyBodyFemale.usdc` (1.2 MB for the
stances, 2.2 and 3.3 MB for the kickbacks, attribute for attribute; against
`AnatomyBodyFemaleHack.usdc` they stayed 62-65 MB). Paint: the stances light
the quads and glutes (standard), the glutes (high), the quads (low), the
inner quad (wide) and the outer quad (narrow), like the Hack Squat set; the
kickbacks light the working side's glutes and hamstrings. New exercises with
a model only: Vertical Hack Squat (its five stances in `stancesByExercise`,
shown in the trainer once it has content), Standing Hinge Kickback, Incline
Bench Cable Kickback. Framings picked on stills (the female body takes ~10 s
to load on the simulator, so shoot with `WAIT=11`): the vertical hack squat
from the front-left three-quarter (-1.0; the lifter faces +x), so the stance
width reads; the hinge kickback at -1.0 like the step-down; the bench
kickback side-on at -1.3.

Dropped male kickbacks (2026-10-19): the owner took 386 (single-leg cable
kickback) and 387 (standing cable hip extension) out of the app because the
female model's kickbacks already cover them. 387 was the Standing Cable Hip
Extension (catalog entry, trainer content, model framing, fault poses,
`Legs/StandingCableHipExtension.usdc` and its library thumbnail all removed);
386 had never been added. Their folders are gone from the drive's
`🟢hamstrings_glutes_356_400`; skip both in any later 300-400 swap. The tool
data (`probe.py`, `thumbs.json`, `posetimes.json`, `bottoms.json`, the 1012
specs and notes, `convert_all.py`'s `300-400-1012/387_…` entry) still lists
387 as a record of that round.

Dropped male Pendulum Squat (2026-10-31): the owner took the male Pendulum
Squat out of the app because the female Pendulum Squat (Stances) covers it,
as with the kickbacks above. Its catalog entry, trainer content, model
framing, fault poses, `Legs/PendulumSquat.usdc` and library thumbnail are
removed. The tool data (`convert_all.py`'s `300-350/14_pendulum_squat` and
`rebuilt-1031/14_pendulum_squat` entries, `thumbs.json`, `posetimes.json`,
`bottoms.json`, `probe.py`, the legs30 specs and notes) still lists it as a
record; skip it in later swaps. Its rebuilt .blend stays on the SSD.

Dropped male Hack Squat (2026-10-31): the same evening the owner took the male
Hack Squat out too, as the female Hack Squat (Stances) covers it (its SSD file
was already named "THAY BẰNG BẢN NỮ"). Catalog entry, trainer content, model
framing, fault poses, `Legs/HackSquat.usdc` and its library thumbnail are
removed, and the advanced quads preset now lists Hack Squat (Stances). Its
JOBS entries (`Legs/066_hack_squat`, `rebuilt-1031/066_hack_squat`) and tool data
stay as a record; skip it in later swaps. Hack Squat Calf Raise is a separate
exercise and stays.

Dropped duplicate Iso-Lateral Chest Press (2026-10-31): the owner saw two
iso-lateral chest presses in the library and kept the one with two variants,
Plate-Loaded Chest Press (Standard, High Handles), which is the same plate-
loaded machine pressed with both arms. The one-arm-at-a-time Iso-Lateral
Chest Press (122) lost its catalog entry, trainer content, model framing,
fault poses, `Chest/IsoLateralChestPress.usdc` and library thumbnail;
`ChestPaint.swift` was regenerated. Its JOBS entries and tool data stay as a
record; skip it in later swaps.

Desktop "From 316" folder (2026-10-19): `~/Desktop/From 316` holds 52
exports (316-325 and 356-400, re-saved by the owner 2026-10-18/19; no 357,
which keeps its model, and 386/387 are dropped: the female model's
kickbacks cover them). Plain swaps like the "From 191" round (cues, muscle rows, fault
ghosts and library tiles left for later): cloned to
`SourceExports/316-400-1019/`, converted (320's camera off),
`one_side_tiers.py` (18 changed; on every one the lit side is the moving left
leg), padded and slimmed against `AnatomyBodyV2.usdc` (all attribute for
attribute, 0.6-3.0 MB, 62 MB). All intact: one 227/228-joint skeleton (367
also carries its partner's), one animation over 1-192, 398/399 with the
SkelRoot on /root. Against the app models (`drive_diff.py`; the old-rig 363,
366, 367, 373-375, 381 and 382 without toe joints): 26 kept their motion, 7
moved 1-5 cm, 11 moved 8-13 cm (the barbell and Smith split squats and
lunges, the good mornings, 382, 395, 396), and 356/358 (head 15 cm), 379
(arms 28 cm) and 388 (the legs, 84 cm) more. The M29's 97-115 cm on 361,
371, 383 and 395 is the cable-tube conversion, not a move. Paint changed on
36: the split squats and lunges light the glutes bright with the adductors
unlit; the RDLs light the erectors bright and the adductors dim; the good
mornings the glutes bright; the hip thrusts and frog pumps drop the quads
and erectors; the kettlebell and dumbbell deadlifts drop the forearms; the
swing's hamstrings go dim; the nordics drop the glutes; the 45-degree hip
extension lights the hamstrings bright and the reverse hyper the erectors;
the Single-Leg Sliding Curl now lights its working left leg (the right
before). New exercises with a model only: 372 Dumbbell Lying Leg Curl
(`Legs/DumbbellLyingLegCurl`, a dumbbell between the feet on a bench), 384
Machine Glute Press and 385 Machine Glute Kickback (`Legs/MachineGlutePress`,
`Legs/MachineGluteKickback`, the left leg) and 399 Banded Glute Bridge
(`Legs/BandedGluteBridge`). Framings: solve at each current yaw, old vs new
(with `framer.py` taking no joints under CTRL/MCH), then viewport stills of
all 48 at 2 s and 0-5 s for the largest changes; every framing was kept (the
solver's 5-9% on 356/358, 373, 379, 381 and 382 is mostly the new rig's toe
joints; on stills the lifters stay clear; the Swiss Ball Leg Curl's ball
touched the left edge before too). The new ones were picked on stills: the
lying curl side-on at -1.35 like the Lying Leg Curl, the two machines side-on
at -1.35 so the leg drives back in profile, the banded bridge at -0.8 so the
band at the knees reads.

Desktop "401-500" folder (2026-10-21): `~/Desktop/401-500` holds 98
exports (401-500 without 487 and 497, re-saved by the owner 2026-10-19..21).
Plain swaps like the "From 316" round (cues, muscle rows, fault ghosts and
library tiles left for later): cloned to `SourceExports/401-500-1021/`,
converted, `one_side_tiers.py` (13 changed: the single-leg calf and tibialis
raises, the side and Copenhagen planks, both side bends, the one-arm
kettlebell and dumbbell lifts, the windmill and the Step-Up Jump), padded and
slimmed against `AnatomyBodyV2.usdc` (all attribute for attribute,
0.3-2.1 MB). All intact: one 227/228-joint skeleton, one animation over 1-192
(1-384 for 495/496), no cameras. 73 replace their app models. Against them
(`drive_diff.py` without the toe joints, which the old 211-joint models
lack): 61 kept their motion exactly; 404 (the new M32, the lifter 18 cm
higher and 13 cm forward), 406 (the LS hack squat, hands 46 cm), 413 (the
HP34, 11 cm), 428/429 (the ABB decline bench, the lifter 22 cm higher), 440
(arms 17 cm), 443/444 (head 13 cm), 445 (feet 14 cm), 461 (hands 8 cm, the
rope re-rigged), 466 (10 cm) and 472/473 (knees 9-21 cm) moved. Equipment:
the seats became the GYM bench on 407-410 and 418 (and 457's bench), the
calf press the LP33, new bands on 424/425 (425's anchored to a kettlebell
1.7 m ahead, off the frame). Paint changed on 44 (on the converted models):
mostly the secondary forearms, upper back, quads, delts and triceps unlit;
the abs bright to dim where the hip flexors or obliques lead (leg raises,
kicks, twists, landmine rotations, the dead bug); the hip flexors bright to
dim on the V-ups, toe touch, toe-to-bar and rollout; 456's glutes unlit; 474
Clean and Press now lights the hamstrings, side delts and triceps bright with
the upper back dim. 458/459 (the side bends) export the right abs and
obliques lit with no glow while the left glows, so `one_side_tiers.py`
unlights the right, as Blender draws it (asked about as a possible slip on
2026-10-12; the owner has re-saved both since with it unchanged).
New exercises with a model only: 402 Barbell Standing Calf Raise, 475/476
Dumbbell and Kettlebell Clean and Press, 477 Barbell Power Clean, 478 Hang
Clean, 479 Dumbbell Hang Clean, 480 Kettlebell Clean, 481 Barbell Clean and
Jerk, 482 Split Jerk, 483 Push Jerk, 484 Power Snatch, 485 Dumbbell Snatch,
486 Kettlebell Snatch, 488 Kettlebell Windmill, 489 Sled Push, 490 Sled Drag,
491 Battle Rope Alternating Waves, 492 Battle Rope Slams, 493 Medicine Ball
Slam, 494 Medicine Ball Chest Pass, 495 Box Jump, 496 Step-Up Jump, 498
Squat Jump, 499 Jump Rope and 500 Rowing Machine (into `Legs/`, `Shoulder/`,
`Abs/`, `Chest/` and `Back/`). The battle ropes and the jump rope are animated
NurbsCurves (each written twice, the copy under a `<name>_0` Xform);
`curves2mesh.py` now evaluates them as B-splines at their Greville points and
builds the same rigid segment chains as the animated cables (a 38 mm battle
rope, the jump rope at the cables' 8 mm); the battle ropes' anchor 6 m ahead
is parked off by the converter. `MovementPattern` files the rower, the jumps,
the sled, battle ropes, slam and chest pass as `.other` (not rows, squats or
step-ups to swap in) and the jerks and kettlebell clean as Olympic lifts; the
sled, battle rope, jump rope and rower work is timed, and the box, ropes and
rower log no load.
Framings: the clips that kept their motion keep theirs (viewport stills of
all 73 at 2 s); for the moved ones, stills at 0-5 s of the current framing
against it shifted by the body solve's change: the Donkey Calf Raise (zoom
0.957 -> 0.826; the M32's pad cut the head off), the Hack Squat Calf Raise
(0.966 -> 0.865) and both decline sit-ups (offset y down 7.8 cm for the
higher bench) take the shifted one, the others keep theirs. The new ones
were solved (`framer.py` taking no joints under CTRL/MCH; `HG_Weight`,
`Kettlebell` and `MedicineBall` held) and picked on stills: the cleans,
clean and presses, jerks and snatches at -0.8 like the Clean and Press, the
windmill -0.3, the sled, battle ropes, chest pass and box and step-up jumps
side-on (-1.3; the ropes and the thrown ball leave the frame), the rower
-1.35, the slam, squat jump and jump rope -0.8; the barbell calf raise -0.8
too (side-on its plate hid the head) and the Sled Drag zoomed out to 0.68 so
the sled shows.

X-ray scapula demo (2026-10-17): `Chest/XRayScapulaBenchSetup.usdc`, opened from
the "Retract scapula" cue of the bench-type presses (`XRayDemos.swift`,
`XRayDemoView.swift`, `XRayViewport.swift`). Built in Blender on a copy of the
male master: sit on the end of a flat bench, squeeze the shoulder blades back
and down, release, lie back (the chest_series 01 lying pose), lock them and
arch, press three empty-handed reps, sit up — 384 frames at 24 fps, looping.
The muscles are see-through and the master's own bone meshes (SKELETON
collection, skinned to the rig) are drawn: scapulae, clavicles, humeri, rib
cage, sternum and spine. Source, notes and QA live on the SSD in
`BLENDER/_co_mo_xuong_ba_vai_20261017/` (README_VI.md). Steps:
`xray/export_usd_xray.py` (in Blender, on the demo .blend: freezes the
driver-based see-through materials to constants, shows the bones, exports USD;
Blender 5.1 always writes `opacity = 1`, so it also writes a material ->
colour/alpha JSON), then `xray/usd_for_app.py raw.usdc materials.json out.usdc`
(convert_all's wrapper — Y-up, lights, cameras and the animated helper empties
off — then the opacities written into the UsdPreviewSurfaces), then
`pad_one.sh`. It is **not** slimmed: its materials and bone meshes differ
from the shared body, so it carries the whole body (25 MB). The app hides the
rib cage and sternum while the camera is overhead, where they would cover the
shoulder blades.

X-ray deadlift set-up (2026-10-21): `Back/XRayDeadliftSetup.usdc`, opened
from the grip-and-lats and spine cues of the barbell deadlifts and Romanian
deadlifts (`XRayDemos.deadliftSetup`). The owner built it in Blender on the
back-bar set-up's file (316B, 2026-10-19): the same see-through muscle,
ivory bones and five-finger grip, no rack, the bar on the floor with 45 cm
plates; 230 frames at 24 fps. Stand over the bar, hinge down with the back
rounding (the wrong way), grip, pull the shoulders down, brace until the
spine stacks straight, pull, lock out. Source and QA on the SSD in
`BLENDER/300-400 🔴/quads_series🟢/DL_nam_thanh_deadlift_co_mo/`
(README_VI.md). Steps: `xray/export_usd_xray_deadlift.py` (in Blender, on a
copy of the .blend; like the back-bar export, but the 24 vertebra bones
follow the straightening shape key frame by frame, 1 → 0 over frames 16-36
and back to 1 over 112-132, within 0.7 mm; the highlight is frozen with the
lats, forearms, abs and lower back bright and the upper back, teres major,
obliques, glutes and hamstrings dim; the bar's near sleeve and plate are
`XRSIDE_`), then `xray/usd_for_app.py` and `pad_one.sh` (the bar is
animated as an object, keyed 1-190, and padding makes its clip as long as
the skeleton's). `usd_for_app.py` now also turns off the `XRAY_LightRig`
empty and any top-level prop parked more than 5 m off stage: both demo
files carried the dumbbells 12.5 m to the side, which drew two specks in
the side view. The back-bar file had them turned off in place.

X-ray bench grip (2026-10-31): `Chest/XRayBenchGrip.usdc`, opened from the
wrist cue ("Wrist Stacking") of the barbell and Smith bench presses
(`XRayDemos.benchGrip`, `benchGripLifts`: the flat, incline and decline
barbell bench presses, Pause Bench Press, Larsen Press, Barbell Floor Press
and the three Smith presses; the Reverse-Grip and Close-Grip Bench Press and
the dumbbell presses are left out). The owner built it in Blender on a copy of
the barbell bench press with the deadlift file's x-ray layer (version 4,
2026-10-25): lying under a racked bar, the bar is held wrong (in the base of
the fingers, wrist bent back 61°, thumb loose); the hand opens, lifts off and
turns in, the bar is set across the palm, the four fingers and then the thumb
wrap round it, the grip squeezes with the wrist straight, and the bar comes
off the J-cups and over the shoulders; 366 frames at 24 fps. Source and QA on
the SSD in `BLENDER/chest_series 🟢/01B_cach_nam_thanh_bench_co_mo/`
(README_VI.md); the Desktop item of that name is a Finder alias to it. Steps:
`xray/export_usd_xray_benchgrip.py` (in Blender, on a copy; the deadlift
export without the spine step, only the forearms lit and the file's fade-in
over frames 146-164 frozen on; the file shrinks the near plate, collars and
sleeve to nothing over 246-297 for its side camera, which the export takes
out, and those parts, the near J-cup and the upright are `XRSIDE_` instead),
then `xray/usd_for_app.py` and `pad_one.sh` (25 MB). `XRayView` gained
`.palm` (into the left palm from the feet end and above, the owner's
`CAM_Nam_Long`) and `XRayDemo.focus` (what an angle keeps centred, per demo:
this demo's top view stays on the hand). The hand view looks from outside the
left hand about level with the bar, 16° round towards the head: straight
down the bar (the owner's `CAM_Nam_Ngang`) the camera sits inside the bar's
length at this zoom and the near shaft fills the view. The angles were tried
on the lab harness with `HARNESS_XRAY_TURN` and checked on stills of every
phase; the app was not rebuilt with the final constants (4 GB free after the
lab build).

Male shorts refit and glute zone (2026-10-28): the male bodies' shorts were
the raw base mesh (Blender keeps them off the muscles only with render-only
modifiers), so the glutes showed through them as red patches, standing and
more in hip hinges, and the adductors through the crotch. In
`Shared/AnatomyBodyV2.usdc` and `Shared/AnatomyBody.usdc`, `shorts/fix_shorts.py`
pushed the shorts' rest points out to about 5-6 mm over the muscles and gave
each vertex near a muscle that muscle's skin weights, and `shorts/fix_crotch.py`
then moved the crotch gusset down clear of the adductors. Only the shorts'
points, normals, jointWeights and extent changed; jointIndices stay slot for
slot, so the 273 slim models that re-index the shorts need no change. Red
glute pixels through the shorts fell 99% over 12 lifts, crotch pokes 81%.
Every new male model now takes `shorts/rebase_shorts.py` (the body's refit
shorts, renumbered into its skeleton) after `one_side_tiers.py` and before
padding and slimming, and `share_body.py slim` refuses one whose shorts still
differ from the body's, so the raw shorts cannot come back as overrides. With the glutes now covered,
`Shared/ShortsGluteMask.png` and `ShortsGluteMaskMedius.png`
(`shorts/make_mask.py`) mark where the shorts cover each side's gluteus
maximus and medius over their UVs, and the viewer (`ShortsGluteZone.swift`)
tints the fabric there with each muscle's paint; the
shorts themselves get their own navy per look (`ModelLook.shorts`). Re-run the
three scripts after any new male `share_body.py body` export. Details in
`shorts/README.md`.

Glute leg lifts re-exported, "legs-1028" (2026-10-28): the 124 male leg
.blend files on the SSD that light the glutes took the refit shorts, the navy
and a glute zone that stays out of USD exports (`patch_blend.py`, backups and
`revert.py` in `BLENDER/_cai_thien_nam_20261028/work/blendpatch/`), and their
folders were renamed 🔴 for the owner's review. 122 of them feed app models
(the drive's Single-Leg Glute Bridge, left out on 2026-10-17, and 498B have
none) and replaced them: exported to `SourceExports/legs-1028/`
(`_names.tsv`), then `convert_all.py` (legs-1028), `one_side_tiers.py`,
`shorts/rebase_shorts.py`, `pad_one.sh` and `slim_one.sh` against
`AnatomyBodyV2.usdc`, all attribute for attribute (131.6 MB in all, as
before). 115 differ from the models they replace only in the shorts' material
(navy, which the viewer's `isNearBlack` still takes for the shorts). The Pause
Squat, Smith Machine Front Squat, Barbell Single-Leg RDL, Leg Press, Glute
Bridge and Cable Hip Abduction were on the older 205-211-joint rig and now
carry the current one, with white sneakers and per-side highlight materials;
the Reverse Hyperextension stores its joint channels differently, every joint
where it was. The key joints of all seven move as before (0.0 cm; the
single-leg RDL's left shin 0.9 cm). As their .blend files paint them, the
single-leg RDL now shows its adductors dim and the Cable Hip Abduction lights
all of each glute, not the medius alone. Library tiles were not re-shot.

Desktop "1-100" folder, 2026-10-31: `~/Desktop/1-100` held eight exports the
owner re-tuned 2026-10-30/31 (02 Lateral Lunge, 06 Dumbbell Fly, 11
Low-to-High Cable Fly, 11 Overhead Squat, 17 Vertical Leg Press, 19
Single-Leg Press, 23 Smith Machine Front Squat, 30 Hip Adduction Machine),
all replacing app models. Cloned to `SourceExports/1-100-1031/`, converted
(the Dumbbell Fly's spare barbell parked off), `one_side_tiers.py` (the
Single-Leg Press's resting right leg unlit, as before), `shorts/rebase_shorts.py`,
padded and slimmed against `AnatomyBodyV2.usdc` (all attribute for
attribute, 0.7-2.3 MB). All intact: one 219/224-joint skeleton, one
animation over 1-192, no cameras. The paint is unchanged on all eight
(`drive_diff.py` tiers and emissive values). The owner's call: the ones that
kept their motion are model swaps only. Six did (`drive_diff.py`: 0.0 cm, the
Dumbbell Fly's forearms 2.6 cm) and changed only equipment: new plain
dumbbells and no bench lift handle on the Dumbbell Fly, the Low-to-High
Cable Fly's station without its height stops and pull-up bar (the handles
still sit in the fist as fixed on 2026-10-23), the Single-Leg Press's rails
11.5 cm, the Smith rack's storage horns and safety stops 3-7 cm, the
adduction machine's foot posts 5.5 cm. The Vertical Leg Press also carries
13 new shape keys on the shorts (`FIX17_crotch_f001-f033`, up to 14.5 cm),
the owner's crotch fix for the deep bottom, keyed in its animation; the
export's shorts rest points equal the body's refit shorts, so they apply on
top of the rebased shorts, and the slim keeps them (1.9 MB, 0.9 before).
Two changed motion: the Lateral Lunge now leans 33° at the bottom (58°
before), with the hips 0.23 m back (0.29), a wider step (ankles 0.85 m apart,
0.74) and the feet turned out (10° standing, 30° stepped, the straight
leg's foot too; straight ahead before); the Overhead Squat's knees track
6 cm out over its 12° toe-out (the shins only, up to 6.9 cm). Both were
checked on trainer stills and every mistake ghost (`shoot_ex.sh`); the
labels, ghosts, framings and paint rows were kept. The Lateral Lunge's setup,
knee and straight-leg copy no longer say the feet point straight ahead
(notes in `Tools/trainer-content/notes_legs30_wide.md`, briefs regenerated
with `briefs_legs30/brief.py`). Their library tiles were re-shot; the
Lateral Lunge's tile framing moved by the old-vs-new `thumbsolve.py`
change (zoom 1.358 -> 1.145), the Overhead Squat's solves the same. The
other six tiles were not re-shot.

The same folder that afternoon (2026-10-31): the owner replaced its
contents with nine chest exports re-tuned that day (01 Barbell Bench Press,
02 Incline Barbell Bench Press, 03 Decline Barbell Bench Press, 04 Dumbbell
Bench Press, 05 Incline Dumbbell Press, 06 Dumbbell Fly again, 07 Incline
Dumbbell Fly, 09 Pec Deck Fly, 10 Cable Fly), all replacing app models.
Cloned to `SourceExports/1-100-1031b/`, converted (spare barbells and
dumbbells parked off, the Dumbbell Bench Press's two cameras off),
`one_side_tiers.py` (nothing unlit), `shorts/rebase_shorts.py`, padded and
slimmed against `AnatomyBodyV2.usdc` (all attribute for attribute,
1.1-2.0 MB). All intact: one 219/221/223-joint skeleton, one animation over
1-192. The paint is unchanged on all nine (`drive_diff.py` tiers and
emissive values, no material input differs). The bench lift handle is gone
from every bench, and the dumbbell handles now sit deeper in the fist
(hand-local (0, 74, 25) mm, (0, 81, 0) before), much as the 2026-10-23
cable handle fix seats the cable bars; the Cable Fly keeps that fix, and
the barbell still sits in the fist on renders. The five presses move as
before (elbow, flare and forearm angles within 3°, hands within 3.3 cm).
The four flies changed their arms: the elbows bend about 30-40° with the
arms open (152°, 140°, 138° and 140° on the Dumbbell, Incline Dumbbell, Pec
Deck and Cable Fly; 157-175° before) and come back nearly straight
(172-175°) as the hands meet, where the old models held a near-constant
angle (150-160° on the Incline Dumbbell Fly, 159-179° on the other three,
the Cable Fly 171-175°). The owner's call: ghosts stay as they are and
only copy the motion contradicts is reworded. The four flies' "fixed elbow
bend" copy (pills, elbow cues, setup lines, the Incline Dumbbell Fly's and
Cable Fly's comparison lines, the Pec Deck's grip cue) now says soft
elbows, bending to about 30° (flat) or 40° (incline, cable) at the stretch,
never locked or folded; folding toward a press stays the mistake its ghost
shows. Checked on Blender renders of the app files (grip cross-sections,
top views at the stretch); not rebuilt in the simulator (6.7 GB free).
Library tiles were not re-shot.

Rebuilt black-shoe models (2026-10-31): the 46 app models still in the old
black shoes (slimmed against `Shared/AnatomyBody.usdc`; mostly the original
1-50 back, shoulder and curl lifts) had no Blender source left on the Mac,
the HIKSEMI SSD or the Trash, so each was rebuilt from its own app model on
the male master (`Male_Fitness_20261001/Male_Fitness_EnhancedRig.blend`,
white sneakers). The app USD is imported into a copy of the master (the old
205-joint skeleton's rest pose matches the master's to 0.0 cm), every
same-named bone is keyed per frame to the app's pose, and the constraints and
transform drivers on keyed bones are muted so the motion is exact (the
master's chest-out target, arm IK and grip-driven finger rig would move the
elbows 2.6 cm, the chest 1.5 cm and the fingers up to 7.8 cm); the props are
kept as `APP_<prim name>` (the master's machine library has the same names;
no app code looks props up by name) and the paint is set through
`MH_<Group>` from the app's lit levels. Files, tools and QA live on the SSD
in `BLENDER/_dung_lai_tu_app_20261031/` (README_VI.md); their exports are in
its `export/` folder, which `SourceExports/rebuilt-1031` links to (JOBS
"rebuilt-1031"). Converted, `one_side_tiers.py` (nothing unlit),
`shorts/rebase_shorts.py`, padded and slimmed against `AnatomyBodyV2.usdc`.
Bulgarian Split Squat (Lean), 601 frames at 60 fps, fails `equiv.py` only
because the 24 fps shared body's constant values land at rescaled sample
times (all 7,212 attributes are equal at every sampled time), so its slim was
taken by hand (3.3 MB; the old model was never slimmed, 20.5 MB). Against
the old models every shared joint moves within 0.000 cm and every prop
within 0.0 cm, none missing, and all 46 now reference `AnatomyBodyV2`. The
master paints whole groups, so Back Extension's glutes and hamstrings and
Walking Lunge's forearms and upper back go from faint to dim (their rows
already call them secondary), and the upright Hip Abduction Machine lights
all three glutes bright, as the Lean model the owner exported later does
(its rows still call Gluteus Maximus secondary). Lying Leg Raise, rebuilt
for its teal mat, already wore white shoes and was not swapped. The 46
library tiles were re-shot with their stored framings (Walking Lunge at
2.04 s, see `Tools/thumbnails/README.md`). The rebuilt .blends first moved their
props through the USD importer's Transform Cache constraints, which read the
app model by path; once the swap replaced those files (props now `APP_…`)
Blender read garbage and threw the props ~10^28 m away. `tools/bake_props.py`
on the SSD now keys every prop per frame from `app_cu/` (the 47 pre-swap
app models) and deletes the constraints and cache files; re-exports match
the old models at 0.00 cm (all joints, 347 props). The .blends also carry
the 59-70 files' navy shorts (`tools/navy_shorts.py`); the app models keep
the near-black shorts until they are re-exported.

Chest fixes (2026-10-31 evening, JOBS "chest-fix-1031"; files, tools and QA in
HIKSEMI `BLENDER/Fix_Chest101_20261031/`, README_VI.md): five owner notes
fixed in the 101-190 .blends and re-exported. 105 Smith Machine Decline
Press: the Smith bar height is the hands' mean height plus a keyed
`FF_BarOffset`, which left the bar at the heel of the palm (39-42 mm along
the hand, 90 mm on the approved 103/104); only the offset changed (bar +5 cm,
hands as animated). 111/112 Dumbbell and Barbell Pullover: the app says "no
arch" but the models arched (lower back 5-6 cm off the pad); their spine,
chest, neck, head and thighs copy keyed world-space `REVIEW_*` empties, so
`FF_BackArch` went to 0 with the pelvis lowered until the glutes sink 4 cm
like the approved 06 fly, chest/neck/head kept in place, the spine re-aimed
and the thighs turned about the knees (lower back now ~1.4 cm off the pad);
their folders are flagged red for the owner's review. 123 Incline Chest
Press Machine: upper chest painted bright, middle dim, as the incline
presses 02/05 (its rows follow). 128 Single-Arm Landmine Press: the hand
now stays in line with the forearm (it bent up to 56 deg), the bar end at the
same point in the palm. 121 Cable Crossover had the Cable Fly's motion and
never crossed; at the owner's request its hands now go on past the midline
in the last part of the squeeze (6.6 cm past each other, 12 cm apart in
height, left hand on top in rep 1 and right in rep 2), the copy saying "each
rep" and "lower chest" to match; its folder is flagged red too.

Back fixes (2026-11-01, JOBS "back-fix-1101"; files, tools and QA in HIKSEMI
`BLENDER/Fix_Back_20261101/`, README_VI.md): the owner's 23-item back list,
fixed in the .blends and re-exported. The rebuilt rows and pulls (barbell and
dumbbell rows, pull-up, chin-up, both lat pulldowns, seated cable row, T-bar
row, low inverted row) gained shoulder-blade phases (`tools/scap2.py`: the
clavicles turn about the SC joint with the pull, the arms are re-solved by
two-bone IK, and the bar, dumbbells, landmine, lat bar, cables and stacks
follow; stack travel is geared by the ratio measured in each file, 0.7 on
the lat machine). The Pendlay Row was re-posed: knees 84 to 130 deg, hips
18 cm higher and back, the trunk near level, the bar starting on the floor
over the mid-foot with the plates touching, and the bar in the fingers like
the approved Smith grip. The One-Arm Dumbbell Row (lifter 9.6 cm lower) and
the Feet-Elevated Inverted Row now use the master's flat `GYM_Bench`; the
Back Extension stands on the master's 45-degree bench (`GYM2_BackExtension`,
the IMP_B04 design), with the lifter moved 16.4 cm up into it. The
Straight-Arm Pulldown's D-handles now hang along their cables, the
Chest-Supported Row Machine's left hand was turned 180 deg back to mirror
the right with its lever arms tilted 9 deg clear of the fists, and the High
Row Machine's arms follow the shoulders about their axles. In the owner's
files: the 152 Landmine Row's V-handle now carries the bar (it sat 1.5 cm
above it and 14 deg off); the 155 Renegade Row's toes bend flat on the floor,
and its export is the full two-arm clip (the app had frames 1-84, then a
jump to 192); both 173 Single-Arm Lat Pulldown models turn the palm from
facing in at the top to facing up at the bottom, with the D-handle hanging
from the cable; the 189 Dumbbell Pullover Row's elbows bend to 140 deg; and
the five shrugs gained forward-lean variants (`<name>_nghieng_truoc.blend`,
models `Back/<Name>ShrugLean`, stance "Forward Lean"). All were converted,
run through `one_side_tiers.py` and `shorts/rebase_shorts.py`, then padded
and slimmed against `AnatomyBodyV2.usdc` (all attribute for attribute). Every
changed source folder is flagged red. The rebuilt folders keep their blend
names and gained a `dir` key in `plan.json`. Framings were re-solved for the
four lifts with a new bench or pose and for the five lean stances.

Back fixes, second pass (2026-11-01 afternoon, owner's answers). The
Chest-Supported Dumbbell Row (item 6, owner picked the incline bench) now
lies on the master's `GYM_Bench` at 35 degrees, the angle of the model's
chest-to-belly line (`tools/incline17.py`): the back pad trimmed to
26 x 80 cm (the master's 33 x 96 cm one put the hips 1 m up), feet on the
floor astride the seat, the lifter 15.7 cm up. The copy's overhand grip,
handles across the body, ran the inner dumbbell ends under the belly, so the
hands go out to 31 cm each side and the bars' 6.4 cm stubs are cut flush
with the end caps. The Seated Cable Row moved onto the library's N15 seated
row, its frame painted `GYM_Charcoal`, with the N21 MAG pronated bar the
model already gripped (`tools/n15_swap.py`). The rig's deforming cable curve
is kept static round the pulleys, and its two moving ends are keyed tubes;
the stack lifts 1:1 with the paid-out cable. Its copy said "Neutral grip"
for a model that has always gripped overhand; on the owner's word the copy
now says overhand. The Straight-Arm Pulldown's elbows open to 165 degrees at
the top and 158 at the bottom (`scap2.py elbow= elbow1=`). That evening it
moved to one cable (`tools/bar23.py`, owner: "nối 1 dây thôi dùng handle
thanh xà"): the right column and both triangle handles went, the left column
slid to the middle in front of the lifter, and one cable runs to the
master's straight cable bar (`GYM2_CableStraightBar`, grips 47 cm apart).
Its copy now speaks of the bar instead of two handles.
Both Single-Arm Lat Pulldowns turn the bar square to the cable at the top
(`d_handle_turn.py dev= square=`): 19 degrees of wrist deviation plus a 19
degree squarer grip, so the D-handle lies along its cable all clip. JOBS
gained `back-fix-1101/17_chest_supported_dumbbell_row`; the five were
converted, tiered, rebased, padded and slimmed as before, and three framings
re-solved.

Desktop "1-100" folder, 2026-11-02 (JOBS "1-100-1102"): the owner edited the
red rebuilt .blend files (back, shoulders, biceps, wrist curl, and the rebuilt
leg, abs and inverted-row lifts), flagged them green and exported 44 of them to
`~/Desktop/1-100`, with the Bench Dip re-export of 2026-10-31 evening. All 44
replace their app models (clones in `SourceExports/1-100-1102/`, with the
exports' `textures/color_010102.exr`), converted, tiered, rebased, padded and
slimmed against `AnatomyBodyV2.usdc` as usual. The male Hack Squat export was
left out (the male lift is out of the app). Against the models they replace:
the toes turn out 5 degrees on most lifts (the toe joints move ~5 cm); the
shoulder fixes of 2026-11-01 are in (the Machine Lateral Raise's D-loop handle
turned out to the back of the hand, the lateral raises' elbows fixed at 160
degrees); the Barbell Bent-Over Row and Lat Pulldown change their rep timing,
not their path; the Dumbbell Shoulder Press, Arnold Press and Incline Dumbbell
Curl sit on `GYM_Bench` (the curl's back at 70 degrees), the Wrist Curl's bench
lost its base rails and the Lying Leg Raise its teal mat. Bench Dip, Hip
Abduction Machine, both inverted rows, Spider Curl and Cable Curl move as
before. Nine lifts changed their paint and their rows follow it (Walking
Lunge loses its faint forearm and trapezius rows, Back Extension its glute and
hamstring rows, Dumbbell Shoulder Press drops the front delt to secondary,
Dumbbell Row and Feet-Elevated Inverted Row swap the lats and rear delts, the
rear-delt flies and Face Pull gain a dim Lateral Deltoid, the Dumbbell Lateral
Raise dim front and rear delts); the Hip Abduction Machine and Lying Leg Raise
keep their known rank differences. Copy changed only where the model now
contradicts it: the Lying Leg Raise lies on the floor, the incline curl's
bench reads about 70 degrees. Six framings were re-solved (both seated
presses, both cable-station lifts, the incline curl and wrist curl).

The same folder on 2026-11-03: the owner re-exported the Dumbbell Pullover
(111) and Barbell Pullover (112) after `BLENDER/Fix_Pullover_20261103` laid
their backs flat like the Dumbbell Pullover Row (189): the ribcage level and
T12/L1 8.7 cm above the pad, where the 2026-10-31 fix had only lowered the
pelvis and left the lower ribs tipped up. Before exporting the owner lit the
upper chest bright (`MH_UpperChest` 1 -> 2) and took the bench lift handle
off. Cloned to `SourceExports/1-100-1103/` (with `textures/`), converted
(spare dumbbells and barbell parked off), `one_side_tiers.py` (nothing
unlit), `shorts/rebase_shorts.py`, padded and slimmed against
`AnatomyBodyV2.usdc` (attribute for attribute, 1.1 and 1.3 MB); every joint
matches the approved .blend to 0.000 cm. The paint changed only on the
clavicular head (dim -> bright), so both lifts' Upper Pectoralis rows are
primary now (fractions kept) and `chest_paint.py` rewrote their two
`ChestPaint` entries. Tiles re-shot; framings kept.

Desktop "1-100" folder, 2026-11-07 (JOBS "1-100-1107"): the 79 exports of
2026-11-04/05 still outside the app ("chỉ cần thay model": model swaps, the
owner's tweaks being small). The two pullovers swapped on 2026-11-03 are
byte-identical and were left out. Cloned to `SourceExports/1-100-1107/`
(`_names.tsv`, `textures/`): triceps 050-058 and 055B, shoulders 29, 30, 191,
192, 204, 215B, 216 and 221, the five shrug leans, biceps 40-48 and 236-268
(no 244) with the Biceps Curl, forearms 49 and 269-280, and the Lunge, Lunge
(Lean) and Squat. Converted, `one_side_tiers.py` (the nine one-sided lifts),
`shorts/rebase_shorts.py` (all but the Assisted Dip, which keeps its own
rotated rig and stays ~21 MB), padded and slimmed against `AnatomyBodyV2.usdc`,
all attribute for attribute (131.6 MB for the 79, 111 MB before).

The arm lifts carry the elbow helper joints of `BLENDER/Co_duoi_tay_20261104`
(`HLP_biceps_L/R`, `HLP_triceps_L/R`, children of `upper_arm`, scaled by
drivers from the elbow angle), the eight wrist lifts also `HLP_wflex_L/R` and
`HLP_wext_L/R`. Blender writes them into the middle of the joint order (55-56
and 124-125; 13-14 and 84-85 for the wrist pair), so every body mesh's joint
indices change. No separate shared body was needed after all: a slim against
`AnatomyBodyV2.usdc` keeps the model's joint list, the renumbered joint
indices and the arm muscles' new weights as overrides, 0.15-0.5 MB more per
model than against a body built from an arm export (tried as
`AnatomyBodyArms`/`AnatomyBodyWrist` from the Barbell Curl and Wrist Curl:
1.05-1.75 MB against 1.21-1.93 MB), less than a second 20 MB body. RealityKit
plays the helpers' scale: the Barbell Curl's motion is unchanged to 0.0 cm,
yet the harness stills differ over the upper arm.

The Desktop's `238_spider_curl` was saved and exported from the older
`exercises_191_280` .blend (no helper joints; the bar 5.0 cm off the palm
against 3.8). The app's Spider Curl comes from the rebuilt
`🟢_dung_lai_tu_app_20261031/238` file, flagged green after the helpers went
in, so that file was exported headless instead
(`238_spider_curl_rebuilt.usdc`): motion, paint and props as the app's
model, plus the helpers.

Against the models they replace (`drive_diff.py` read against copies of the
old models): 73 move as before (71 to 0.0 cm, the two reverse wrist curls'
heads 0.8 cm). The 2026-11-04 fixes the owner approved and exported: Smith Machine
Shoulder Press down to the neck (bar z 1.19 m, 21.9 cm), Single-Arm Cable
Curl stopping at 150 degrees with no pause at the bottom and the elbow pinned
(19.4 cm), Dumbbell Shoulder Press and Arnold Press leaning back 7.5 degrees
against the pad and pressing straight up (15.6/16.1 cm), 055B and 055 with the
upper arms lowered (12 and 9 degrees) and the pulley raised to 1.6 and 0.78 m
(11.2/8.4 cm). The 215B and 246 rope strands now move (eight tube segments
each), the 246 rope ends sit in the fists; benches moved 2-7 cm on four lifts,
and the Cable Preacher Curl's arm pad stands on a post now
(`Q191_Preacher_ROOT_001`). The 2026-11-04 pulley raise left 055's and 055B's
`S50_Riser` (the cable inside the column, from the top pulley down to the
exit pulley) centred but 27 and 22 cm too long, poking 6-8 cm out of the
column top. `BLENDER/Fix_055_Riser_20261107` scaled its keyed Z in both
.blend files so it runs exactly from the exit pulley's centre to 1.95 m (0.78
and 1.60 m up), as on the other S50 models, and JOBS reads headless exports of
the fixed files (`*_riserfix.usdc`): the same as the owner's 2026-11-05 exports
but for that one scale.
The 055 file was named "🟢 BIẾN THỂ ĐỂ SAU" (variants later) and went in as
the Overhead Cable Triceps Extension model.

Paint changed on four, and their rows follow: Seated Barbell Overhead Press
front delts bright (Anterior Deltoid primary), Alternating Dumbbell Front Raise
side delts bright (Lateral Deltoid primary), Lunge and Lunge (Lean) the left
hamstrings dim (Hamstrings secondary, 0.30 estimated and the Lean's old 0.50
back). Copy changed only where the model now contradicts it: 055's setup puts
the pulley at about thigh height, and the Single-Arm Cable Curl's range cue
and comparison note say the arm lowers to almost straight and curls straight
back up (its range ghost's window now ends at the new bottom, 0.87 torso
lengths). Vietnamese merged. Framings kept: old/new harness stills of 17
lifts (the changed ones and a sample of the helper-only ones) kept every
lifter and machine in frame. 13 library tiles re-shot with their stored
framings and pose times (both seated dumbbell presses, the Smith press,
055, 055B, the Single-Arm Cable Curl, the two re-painted shoulder lifts,
both lunges, the Rope Hammer Curl, Cable Preacher Curl and EZ Bar Spider
Curl, whose bench lost a stray rod).

Later the same day, on the owner's notes: the Overhead Cable Triceps Extension
(055) twisted the humerus about its own axis by up to 52 degrees each rep (the
elbow and upper arm stayed put, but the plane the elbow bends in turned with
the elbow point), there since its first export; 055B does not (0), the approved
Dumbbell Overhead Triceps Extension 11-15. `BLENDER/Fix_055_Twist_20261107`
turns the hand IK targets and elbow poles back about each upper arm, frame by
frame, to 15% of the twist (7.8 degrees at most; elbow 0.001 mm, elbow angle
and timing unchanged) and rebuilds the S50 rope, cable and stack as the
2026-11-04 tool did. JOBS reads its headless export
(`055_overhead_cable_triceps_extension_twistfix.usdc`); its tile was re-shot.
On the owner's word ("gộp vào app có 2 biến thể 1 bài", keeping 055's copy)
the Bent-Over Cable Overhead Triceps Extension is no longer an exercise of its
own: its model is the "Bent-Over" stance of the Overhead Cable Triceps
Extension (with "Standing"), both with the framings they had, sharing 055's
cues, setup, ghosts and muscle list. Its catalog entry, trainer content, tile,
Vietnamese strings and thumbnail entries are gone; the model stays
(`Triceps/BentOverCableOverheadTricepsExtension`).

Owner's Leg list, 2026-11-07 (HIKSEMI `BLENDER/Fix_Leg_20261107/`,
README_VI.md). In the .blend files the lunges and split squats light the
hamstrings dim on the loaded leg (the front leg; both legs on the lifts that
alternate), following the owner's own Lunge and Lunge (Lean): 15 files, all
flagged red for the owner to review and export, so the app models are
unchanged until then. The Goblet Squat lights its glutes bright (`MH_Glutes` 2)
and went in at once (JOBS "leg-1107", a headless export that differs from the
legs-1028 model only in that paint), with its Gluteus Maximus row primary.
In the app, lifts that were separate exercises for one movement are now
stances of one, each keeping its model, framing and muscle list, under the
main lift's cues, setup and ghosts:
- Lunge: Upright / Lean (was Lunge (Lean)).
- Bulgarian Split Squat: Upright / Lean.
- Forward Lunge: Bodyweight / Barbell (was Barbell Lunge, which steps forward
  too; a barbell lunge in place is the split squat).
- Split Squat: Barbell / Dumbbell / Smith Machine. It is the Barbell Split
  Squat renamed (tile `lib-split-squat`), absorbing the Dumbbell and Smith
  Machine Split Squats.
- The Narrow- and Wide-Stance Leg Press exercises are gone: they were the 45° models
  already offered as the Wide and Narrow stances of the 45-Degree Leg Press.
  The Leg Press on the older `GYM_LegPress` machine stays an exercise.
The dropped entries lose their catalog line, trainer content, ghosts, tile,
thumbnail entries and Vietnamese strings; their models stay. Saved workouts
and presets keep old names, so `ExerciseCatalog.mergedNames` maps each to the
exercise that now carries it (055B included). The Smith Machine Reverse Lunge
and Cyclist Squat gained a `bar` cue ("Bar high on the traps") that opens the
back-bar x-ray, with the Smith split squat's and heel-elevated squat's bar
ghosts.

Desktop "1-100" folder, 2026-11-08 (JOBS "1-100-1108"): 105 exports of
2026-11-07 15:00 to 11-08 02:32. They carry the owner's re-paints and machine
tweaks from after the week's Leg lists, plus six new variants. Cloned to
`SourceExports/1-100-1108/` (`_names.tsv`, `textures/`). The models they
replace are kept as APFS clones in `SourceExports/_app_before_1108/`
(`<Group>/<Name>.usdc`), which the round's diffs read. The round's
SampleData/Content.strings starting points and its row, stance and copy edits
are kept there too, for splitting commits.

104 went in: 98 replacements and the six variants as new models
(`Legs/ReverseLungeLean`, `ReverseLungeLegLift`, `ReverseLungeBodyweight`,
`ForwardLungeDumbbell`, `CurtsyLungeLegLift`, `DumbbellSumoSquatOnBoxes`).
They were converted, put through `one_side_tiers.py` (32 one-sided lifts) and
`shorts/rebase_shorts.py`, padded, and slimmed against `AnatomyBodyV2.usdc`,
all attribute for attribute (136 MB for the 104).
- `081 🟢_hip_abduction_machine` is the Lean model: it is 0.0 cm from it, and
  only the handles moved 4.5 cm. So it replaced `HipAbductionMachineLean`,
  not the upright model.
- 145 Snatch-Grip Deadlift was left out. Its export samples the skeleton and
  bar only over frames 1-115 of 1-192, so the second pull would freeze half
  way. Frames 1-115 match the app's model to 0.0 cm, and the paint is the same.
  Before converting, compare a raw export's last changing frame with the old
  model's; the other exports that looked short were only unpadded.

Against the models they replace, with both converted (all joints every 8
frames, equipment mesh boxes, paint by group and side): 45 are unchanged, 21
changed paint only, 17 equipment only, and 15 motion.

Motion changes:
- Front, Goblet and Smith Machine Squats: knees at 15 degrees (3.5 cm wider
  at the bottom). The Front Squat's lats are also straightened (lat guide
  joints 7.7 cm).
- Calf raises: toes flat on the platform, with the platforms 3-4.5 cm under
  the ball of the foot.
- Hip thrusts: load on the hip crease (3.9 cm). The Smith Machine Hip Thrust's
  arms are re-posed (forearms 19.8 cm).
- Frog pumps: upper backs on the mat.
- Seated Leg Curl: the lever is on one side only (the near side: its hub now
  covers the left hip and knee in side views).
- Trap Bar Deadlift: bar 2 cm toward the heels, arms straight.
- Dumbbell Lateral Step-Up: toes.

Equipment changes:
- The lat pulldowns' thigh pads (3-8 cm).
- Bench lift handles taken off.
- The Seated Good Morning's bench (13 cm).
- The 424/425 bands, now skinned meshes with their own bones (254/250 joints;
  the slim kept them).

At their stored framings every changed model's projected extent moved less
than 0.05 of the view, so framings were kept, except for the bands. The
viewport fits the rig's bounds with skinned meshes in their rest shape, and
the Banded Dorsiflexion's band rests out to its kettlebell anchor, so the
lifter was pushed to the right edge. The real bounds were fitted from harness
stills (old, new, and one trial framing that the fit predicted to within
3.5 px): 1.92 m long, centred 0.78 m toward the feet; plantar flexion 1.79 m,
0.11 m. Zoom and offset changed by the same amounts:
- Dorsiflexion trainer: zoom 0.761 -> 0.817, offset z 0.036 -> 0.365.
- Plantar flexion trainer: zoom 0.833 -> 0.832, offset z 0.01 -> 0.06.
- The tiles in `thumbs.json` likewise.

Rows follow paint, done by a workflow with one author and one adversarial
verifier per family. Paint review `paint_rows.py` gave 25 list changes:
- Hamstrings back as secondary rows on the lunges, split squats, Bulgarians
  and Step-Up. Values are the older ones where they existed, and
  EMG-anchored where a study fits: 0.48 on the rear-foot-elevated lifts per
  Mausehund 2019, 0.24-0.40 elsewhere.
- Front Squat: Gluteus Maximus primary (0.40).
- Sumo Kettlebell Deadlift: Adductors primary, Hamstrings secondary.
- Thrusters: the Adductors row is gone (now in stabilisers). The Dumbbell and
  Kettlebell Thrusters' Lateral Deltoid is primary.
- Dumbbell Hang Clean and Kettlebell Clean: Biceps rows. The Kettlebell
  Clean's Obliques are secondary.
- Renegade Row: Triceps row.
- Push-Up: chest rows by head (Middle primary; Upper 0.57 above Lower 0.50,
  per Kang 2014). `chest_paint.py` re-run.
- Pre-existing oversights: Barbell Single-Leg RDL Adductors and Barbell Power
  Clean Lateral Deltoid.

The remaining flags are documented decisions.

Stances added, framed by the solver at the exercise's yaw, applied as a change
to the exercise's own framing:
- Reverse Lunge: Standard / Lean / Leg Lift / Bodyweight.
- Forward Lunge: + Dumbbell.
- Curtsy Lunge: Standard / Leg Lift. Leg Lift has its own list (+ Hamstrings
  0.24, since the base Curtsy model is not re-painted yet).
- Dumbbell Sumo Squat: Standard / On Boxes.
Each has a measured one-line note and Vietnamese ("Leg Lift" = "Nâng gối",
"On Boxes" = "Trên bục"). The Reverse Lunge's Lean stance is the exception
to the shared yaw: from the front its 30 degree hinge did not show, and the
owner picked the three-quarter view (yaw -0.8, zoom 0.875, offset [0.013,
0.056, -0.013], the solver's fit) over front-on and side-on stills.

Known stance trade-offs, left for the owner:
- The Lean shares the "Torso stays tall" cue (as on the Lunge).
- The Curtsy Leg Lift's ghosts and dots switch legs while the raised knee is
  ahead (2.5-3.9 s), because `leadingSide` follows the forward foot.
- The On Boxes depth ghost only rises to about parallel.

Copy changed only where a model now contradicts it, again reviewed by a
reviewer and a verifier:
- Smith Machine Squat Standard note: toes out about 15 degrees.
- Smith Machine Hip Thrust: the pad rests in the hip crease (cue and setup).
- Banded Plantar Flexion: one band round both feet, one end in each hand (13
  strings).
`setup.py` follows. 47 library tiles were re-shot with their stored framings
and pose times.

Desktop "1-100" folder again, 2026-11-08 evening (JOBS "1-100-1108b"): the
owner emptied the folder and exported 16 lifts from the week's red-list
rounds (09:47 to 18:30), each a minute or two after its blend's last save, all
flagged 🟢. Cloned to `SourceExports/1-100-1108b/` (`_names.tsv`,
`textures/`). The models they replace, the round's SampleData and
Content.strings starting points and the replaced tiles are kept in
`SourceExports/_app_before_1108b/`. 14 replaced app models and two became new
stance models, `Legs/WalkingLungeLean` (063B) and `Legs/SquatJumpArmsForward`
(498B). They were converted, put through `one_side_tiers.py` (the one-arm
snatches and the Single-Leg Sliding Curl) and `shorts/rebase_shorts.py`,
padded, and slimmed against `AnatomyBodyV2.usdc`. 145 is whole this time
(frames 1-192).

Against the models they replace (both converted: all joints every 8 frames,
equipment boxes, paint by group and side):
- Motion:
  - Walking Lunge: new footwork. The feet come close together between steps,
    each step lands out to its own side, the rear foot rises onto its toes and
    the stance leg stays straight.
  - Glute Bridge and the three leg curls: the upper back stays on the mat, and
    the curls' B tops are lower.
  - Calf raises: toes flat, rolling over the ball of the foot; the deck and
    footplate moved 3-7 cm.
  - Cable Crossover: fixed 20 degree elbows.
  - Snatch-Grip Deadlift: knees out at 15 degrees, grip turned.
  - Snatches: bar and bell close to the body; the kettlebell stance is
    3.5 cm narrower per foot.
- Equipment only:
  - Wide-Grip Lat Pulldown: the bar sits in the fists.
  - Kneeling Lat Pulldown: machine scaled x1.187.
  - Cable Crossover: the station lost its pull-up bar and height-stop pins.
- Paint:
  - Glute Bridge: hamstrings bright, quadriceps faint (owner repaint).
  - Walking Lunge: hamstrings dim.
  - Power Snatch: front and side delts dim, rotator cuff newly dim.
  - One-arm snatches: the free side's abs and obliques dim.
  - 498B: calves dim (bright on 498).
At their stored framings nothing leaves the view, so framings were kept. The
Walking Lunge is 0.1 wider to the left, and the bigger kneeling tower crops at
the top as before.

Rows follow paint, set by a workflow with one author and one adversarial
verifier per family; every item was verified:
- Walking Lunge: Hamstrings secondary 0.35.
- Glute Bridge: Hamstrings primary 0.45, Quadriceps LOW secondary 0.24.
- Power Snatch: Trapezius secondary, plus Rotator Cuff 0.34 and Biceps
  Brachii 0.30.
- Dumbbell Snatch: Trapezius secondary, plus Rectus Abdominis 0.30.
- Kettlebell Snatch: Biceps Brachii and Rectus Abdominis 0.30.
The comments say which values are estimates.

Stances:
- Walking Lunge: Upright / Lean. 063B has the same paint as 063, so the Lean
  uses the exercise's list.
- Squat Jump: Arm Swing / Arms Forward. On 498B the arms reach straight
  forward as the lifter sinks to parallel, then return to the sides for the
  jump. Arms Forward has its own list, with the calves secondary at their
  0.78 / 0.60.
Labels and notes have Vietnamese ("Arm Swing" = "Vung tay", "Arms Forward" =
"Tay ra trước").

The Lean keeps the Upright's front-on framing until the owner picks. The
three-quarter view that the Reverse Lunge Lean got would shrink this walking
lift to about 0.7, and the fixed cue labels would cover its head and chest.
Trainer stills of the three options are in
`_app_before_1108b/walking_lunge_lean_views.jpg`.

Known stance trade-offs: on Arms Forward, the shared "Swing the arms" label
and the dip cue's "just above parallel"; on the Lean, "Torso stays tall".

Copy changed where a model now contradicts it, again checked by a reviewer
and a verifier:
- Walking Lunge setup: the feet start close together.
- Swiss Ball Leg Curl: its top is no longer a straight shoulder-knee line
  (the why and correct lines).
- Seated Calf Raise setup: the balls of the feet, not the toes.
- Kettlebell Snatch: feet a little inside shoulder-width (three strings).
`setup.py` follows. The 14 tiles were re-shot (see
`Tools/thumbnails/README.md`).

Left for the owner:
- Calf raises' shared top-of-rep ghost: it now bends the knees to about
  155 degrees, because it was sized for the old tiptoe foot.
- Cable Crossover's Fly Arc ghost: at the squeeze it is straighter than the
  model's 20 degree arms.
- Snatch-Grip Deadlift: the correct model's bar runs 15-21 cm off the legs
  mid-pull. This is pre-existing.
- Lean model: a fleck of muscle shows through the front of the shorts'
  waistband.

Desktop "1-100" folder, 2026-11-09 (JOBS "1-100-1109"): the owner exported
the 45 core lifts 426-470 between 12:27 and 14:57, after the morning's core
round on the HIKSEMI blends (`BLENDER/Fix_Core_20261109`: the navy refit
shorts on all 45, primary/secondary paint re-set on 17), plus 497 Burpee
(10:12), new to the app. Each export came a minute or two after its blend's
last save, all flagged 🟢; 447-449 were exported after another session
untwisted their elbows (13:24). Cloned to `SourceExports/1-100-1109/`
(`_names.tsv`, `textures/`). The replaced models and tiles and the round's
SampleData / Content.strings starting points are in
`SourceExports/_app_before_core1109/`, taken in the morning and equal to HEAD
(0fc4d65) when the swap began. Converted, `one_side_tiers.py`,
`shorts/rebase_shorts.py`, padded, slimmed against `AnatomyBodyV2.usdc`.

Against the models they replace (all joints every 8 frames, equipment boxes,
paint by group and side):
- Motion: identical (0.0 cm) on 42. On 447-449 only the shoulder attachment
  joints move (up to 6.1 cm), from the elbow fix's upper-arm turn; shoulder,
  elbow and wrist positions are unchanged.
- Shorts: the clothing material is navy (0.012, 0.02, 0.04), no longer
  near-black.
- Equipment: Lying Leg Raise has its floor mat (`HG_Mat`) again. The owner
  exported it from the original 401-500 blend, which always had it; the 11-02
  model came from the rebuilt blend without it. Copenhagen Plank's bench lost
  its lift handle.
- Paint: as the core round set it, plus one owner change at export: Plank
  Shoulder Tap's side delts are dim on both sides.

Rows follow paint. The morning round's reviewed rows
(`_app_before_core1109/core_rows_1109.json`) went in as they were, since the
exported paint matched the round's; `paint_rows.py` then flagged only the
owner's change, and Plank Shoulder Tap gained a Lateral Deltoid row (secondary,
LOW 0.30, an estimate). Hanging Oblique Knee Raise keeps its faint abs and hip
flexors at LOW 0.30 (its blend's `MH_Secondary` is 0.10).

A review workflow (one reviewer per family and one for the Burpee, then an
adversarial verifier per family; 12 findings confirmed, 6 refuted) led to:
- Copy where the model now contradicts it. Lying Leg Raise lies on a mat
  again (setup, cues and comparison: "floor" back to "mat", as before 11-02).
  The Mountain Climber's knee-drive why no longer says the abs only steady
  the pelvis (the abs are the only primary now).
- Comments: the decline sit-ups' hip flexors were kept off at export (no
  longer an open question); the landmine twists' Rectus Abdominis 0.40 is an
  estimate; the Stability Ball Rollout's unlit hip flexors stay out of its
  stabilisers.
- Vietnamese re-keyed for the 14 changed strings (13244 of 13244).

Burpee (497) is new: Legs, "QUADS + CHEST" (the quadriceps and chest bright;
the abs, obliques, front delts, triceps, hip flexors, hamstrings and calves
dim; the glutes off by the owner's 11-08 edit), bodyweight, intermediate. Its
clip is 16 s, three reps with the chest to the floor at the bottom. The trainer
framing was solved like the Squat Jump's (yaw -0.8, body only) over all 384
frames, since `gather()`'s 12 samples miss the jump tops. It shipped with its
coaching written the same evening (see `Tools/trainer-content/README.md`), so
the model-only screen's phone layout (a list that does not scroll) is not
reached. "QUADS + CHEST" still plans under Chest (`MusclePart(muscleName:)`
tests chest first); its rows count both.

Known issue, not changed here: `USDZViewport.isNearBlack` reads the navy
shorts tint (exported since 10-28) as not near-black, so `ShortsGluteZone`
does not tint the shorts red over lit glutes on those models. Bird Dog (glutes
primary) shows plain navy shorts now, like the 10-28 leg lifts.

Open for the owner: Ab Coaster Crunch keeps its hip flexors dim, while the
same pelvic-curl Reverse Crunch has them off.

Desktop "New" folder, 2026-11-21 (JOBS "nam-1121"): male models for the
seven gym lifts that were on the female model. The owner decided on
2026-11-14 that gym lifts use the male model and the female model is kept for
stretches; the male versions were built by retargeting the female motion onto
the male master (HIKSEMI `BLENDER/Nam_thay_Nu_20261114`, `tools/retarget_f2m.py`),
reviewed, fixed (Pendulum pad to the hips, Vertical Hack feet forward) and
flagged 🟢 in all seven folders. `~/Desktop/New` held the 19 exports
(2026-11-20 17:16-18:15 and 2026-11-21 10:25-11:25), each a minute or two
after its blend's last save. Cloned to `SourceExports/nam-1121/` (`_names.tsv`,
`textures/`). The models, bodies, tiles and the SampleData, FaultPoses,
Content.strings, thumbs.json and posetimes.json they replace are kept in
`SourceExports/_app_before_nam1121/`.

- Converted (no studio floor to switch off), `one_side_tiers.py` (Standing
  Hinge and Cable Knee-Drive work the left leg, the right glutes and
  hamstrings unlit; Incline Bench the right leg), `shorts/rebase_shorts.py`,
  padded and slimmed against `AnatomyBodyV2.usdc`, all attribute for
  attribute (1.6-4.0 MB each).
- The stance sets drop the "Female" prefix: `Legs/HackSquat*`,
  `Legs/PendulumSquat*`, `Legs/VerticalHackSquat*` (Standard, High, Low, Wide,
  Narrow). `StandingHingeKickback`, `InclineBenchCableKickback`,
  `CableStepDown` and `Abs/AbWheelRollout` keep their names. The 15
  `Legs/Female*.usdc`, `Shared/AnatomyBodyFemale.usdc`,
  `Shared/AnatomyBodyFemaleHack.usdc` and `Shared/Female{Bra,Head,Shorts}_basecolor.jpg`
  left the app (owner's OK, about 133 MB); no model references them any more.
  A female stretch model would bring a body back.
- Never re-run `female_pipeline.sh` (now exits) or the `female-1010/`,
  `women-1018/` and `1-100-1017/097` jobs: they write the same resources.

Against the female models (both read as the app does):
- Timing: the same frame ranges (hack 1-144, the rest 1-192) and rep phases
  (bottoms within 0.1 s), so pose times, ghost stills and the pendulum's tempo
  copy hold. Loop seams clean (joints 0.2 cm, equipment 0.13 cm).
- Hack and Pendulum: the feet on the same spots of the plates (0.0 cm), knee
  angles within ~2 degrees; the pendulum's hips ~13 degrees more open (its pad
  lengthened to the hips and the trunk tilted 6 degrees). Vertical Hack: the
  feet 15 cm further forward (8.5 cm on High), the knees bottom at 70-77
  degrees (78-99 on the female) with the thighs at parallel (Low stops 7
  degrees above), the hips travelling 37 cm against 30. The standing
  kickbacks' hips sit 12 cm lower (the male's shorter legs).
- Paint on the male rig's official groups: the outer thigh (vastus lateralis)
  is a group of its own; Hack Wide and Vertical Hack Wide light the adductors
  bright with the quadriceps dim (the female lit the vastus medialis); the
  Narrow stances light the outer thigh.

Framing. The viewport scales a model by its rig's bind-pose box: 1.7923 m on
the male rig (centre y 0.897), 1.8907 m on the female (0.946), so the same
numbers draw the male scene 5.5% larger. The tools (framer, proj_at, probe)
always used the male box, which is why the female lifts' dots projected 11-17
pt off. On stills of three options (the old numbers, the old picture kept,
the solver's fit to the male body) the owner picked keeping the old picture:
zoom x 0.948 and offset + (0.00014, -0.04859, -0.00151) x zoom / 1.89065, for
the 22 trainer framings (stances included), `probe.py` and the seven tile
framings in `thumbs.json`. The harness gained `HARNESS_HEIGHT` (and
`shots.sh` passes it) to shoot a stance set's shorter card (581 pt with
notes, ~617 without). The seven tiles were re-shot at their stored pose
times. The old harness simulator (B69AA4C4) was gone; `env.sh` now defaults to
a new "Claude Harness 17 Pro" (70FBC593).

Desktop "New" folder, 2026-11-23 (JOBS "dlr-1123"): the Dumbbell Lateral
Raise ("bay vai") after its fourth round, HIKSEMI
`BLENDER/Fix_LateralRaise_20261123` (README_VI.md). The owner had flagged the
third round's lowering phase ("lúc tạ xuống xoay vào trong quá"): the upper
arm turned in about 70 degrees on the way down and the elbows pointed straight
out at the bottom. Round 4 is the owner's option B: at the bottom the elbows
point 27 degrees back and out (82 before) and the palms turn about 45 degrees
toward the thighs; on the way down the upper arm turns about 16 degrees and
the forearm twists one way only. The top, the rep timing and the fixed
160-degree elbow are kept. The round published its blend at 16:14; the owner
saved it at 16:28 (only the lats and lower trapezius meshes nudged, 2.6 and
4.5 mm; no fcurve or bone changed) and exported `dumbbell_lateral_raise.usdc`
to `~/Desktop/New` at 16:29. Cloned to `SourceExports/dlr-1123/`
(`_names.tsv`, `textures/`). The replaced model and tile, SampleData,
FaultPoses, both Content.strings, thumbs.json and posetimes.json are in
`SourceExports/_app_before_dlr1123/`. Converted, `one_side_tiers.py` (nothing
unlit), `shorts/rebase_shorts.py`, padded and slimmed against
`AnatomyBodyV2.usdc` (attribute for attribute, 1.15 MB).

Against the model it replaces (every frame, all 223 joints):
- Only the raise and the lowering change. The hands travel up to 7-8 cm
  closer to the body in the lower half of the arc (0.2-0.8 s and 2.5-3.8 s of
  each rep), the dumbbells turn end-on to the camera near the bottom instead
  of crosswise, and at the bottom the elbows sit 2.6 cm closer to the body.
  The top (1.33-1.67 s) is unchanged (0.0 cm), as are the rep timing (bottoms
  at 0, 4 and 8 s), the projected extents and the loop seam (0.24 cm).
- Same meshes and materials: the paint is unchanged (side delts bright; front
  delts, rear delts and upper back dim), so `paint_rows.py` flags nothing.
- Framing kept (the top pose sets the extents). Pills: `check_layout.py`
  clean offline, and the leaders read cleanly on real trainer shots at 0,
  0.33 and 3.17 s. The ghosts hold at 1.35 s and match the old shots. The
  library tile (pose time 1.5 s) shot pixel-equal to the old one (mean
  difference 0.02), so it was kept. No copy changed.

Desktop "New" folder, 2026-12-01 (JOBS "calf-1201"): the owner re-exported
084 Seated Calf Raise (16:53, blend saved 16:51 and 16:53) because the app's
calves did not read as highlighted. Cloned to `SourceExports/calf-1201/`;
the replaced model is in `SourceExports/_app_before_calf1201/`. The usual
steps (convert, `one_side_tiers.py`, `rebase_shorts.py`, pad, slim against
`AnatomyBodyV2.usdc`) gave a model attribute-for-attribute equal to the one in
the app, and the raw export equals 1-100-1108b's except the switched-off
`env_light` texture path: Blender still writes `FF_Highlight_Calves_L/R`'s
diffuse capped at 0.15, with the level only in the emissive (0.153), so the
calves drew a dark red. The new `lift_capped_diffuse.py` raises each
`FF_Highlight_*` diffuse to its emissive / 0.153 where it is lower (the same
level `tiers.py` and `ShortsGluteZone.swift` read), here 0.15 -> (1.0, 0.065,
0.01) as on 083's calves; `equiv.py` against the old model shows exactly those
two attributes changed. Harness stills (old vs new, Charcoal, Light and High
contrast) are in `_app_before_calf1201/`. Tile, framing, rows and copy kept.
A library scan found one more capped group: Decline Barbell Bench Press's
lower chest (0.18, emissive bright) with its upper and mid chest at 0.046
(emissive dim); not changed. The female stretches' 0.355 vs 0.371 is noise.

Desktop "New" folder, 2026-12-02 (JOBS "bulgarian-1202"), models only: the
owner's re-exports of both Bulgarian Split Squats (the owner saw a front ankle
bent wrong in the app). Cloned to `SourceExports/bulgarian-1202/`; the
replaced models are in `SourceExports/_app_before_bulgarian1202/`. Converted,
`one_side_tiers.py` (Upright: right glutes, hamstrings and quads unlit; Lean:
left hamstrings unlit), `shorts/rebase_shorts.py`, padded, slimmed against
`AnatomyBodyV2.usdc`. The Lean (601 frames at 60 fps) again fails `equiv.py`
only on rescaled sample times (1,133 attributes, every one equal at every
sampled time), so its slim was taken by hand (3.2 MB).
- Upright: no joint moves (0.00 cm); only the bench seat pad and pan sit
  3.8 cm further along the hinge.
- Lean: the 🔴 rebuilt blend after the 11-07 front-toe fix and the 12-02
  10° turn-out (HIKSEMI `Fix_BulgarianLeanToe_20261202`). The front (right)
  toe now points 2° out instead of 8° in, the right shin and knee move up to
  5.2 cm and the ankle up to 2.8 cm against the 10-31 model, and the right
  hamstrings are lit dim (the 11-07 paint), so the Lean stance's muscle
  list gained Hamstrings, secondary at 0.55 (an estimate above the upright's
  0.48: the forward lean raises biceps femoris activity).
- No capped highlight diffuse. Tiles, framings, rows and copy unchanged.

The same day, 10:48 (JOBS "bulgarian-1202b"): the owner's re-export of the
Lean (blend saved 10:45, folder now 🟢) after setting its paint with the
repaired Fitness add-on. Cloned to `SourceExports/bulgarian-1202b/`; the
morning's Lean is in `SourceExports/_app_before_bulgarian1202b/`. Same steps
(`one_side_tiers.py` left the left glutes, hamstrings and quads unlit; slim by
hand again: 1,129 retimed attributes, none differing at any sampled time;
3.2 MB).
- No joint moves against the morning's model (0.00 cm); the bench seat sits
  about 4.6 cm further along.
- Paint: only the front (right) leg is lit, the glutes bright (1.0 diffuse /
  0.153 emissive), the quads now dim (0.308 / 0.046, were bright) and the
  hamstrings dim; the left glutes and quads, lit before, are unlit.
- The stance's muscle list follows the paint (owner: "Đổi đi"): Gluteus
  Maximus the one primary row, Quadriceps secondary beside Hamstrings, the
  fractions unchanged (0.74 / 0.80 / 0.55). In the app the bright glutes sit under the
  navy shorts, which `USDZViewport.isNearBlack` misses (open since 11-09), so
  the fabric over them is not painted and the Lean shows only its dim quads
  and hamstrings.

Desktop "New" folder, 2026-12-02 12:17/12:19 (JOBS "squattop-1202"), models
only: the owner's exports of the bodyweight Squat (arms forward) and 059 Back
Squat after the top-of-rep fix (HIKSEMI `Fix_SquatTop_20261202`; owner: the
lifter tipped forward at the top, where the knees stayed ~15° bent, the shins
15.5° forward and the hips 12 cm ahead of the ankles). Cloned to
`SourceExports/squattop-1202/`; the replaced models are in
`SourceExports/_app_before_squattop1202/`. Converted, `one_side_tiers.py`
(nothing unlit), `shorts/rebase_shorts.py`, padded, slimmed against
`AnatomyBodyV2.usdc` (attribute for attribute; 0.70 and 0.88 MB).
- Only the rise changes: the bottom of each rep (frames 25-57 and 121-153)
  moves 0.3 cm at most, the feet not at all; paint and bindings identical.
- Squat (fix A): at the top the knees are bent 3° instead of 15°, the shins
  vertical, the pelvis 0.4 cm ahead of the ankles instead of 12 cm and 1.4 cm
  higher; the upper body and arms move back with it (up to 11.7 cm).
- Back Squat (fix B): the legs as the Squat's; the bar keeps its old vertical
  line (the same place front to back at every frame, up to 2.3 cm higher at
  the top), so the trunk leans at the top (10.4° on Blender's hip-to-neck
  line) and the head stays ~13 cm ahead of the ankles.
- Framings, cue points, tiles (both show the bottom), rows and copy
  unchanged. On the simulator both sit in frame at the top with no pill on
  the face or a fist. The web guide's Back Squat page still has the old model.

Desktop "New" folder, 2026-12-02 16:18/16:20 (JOBS "squattop-1202b"), models
only: the owner's re-exports of the same two lifts after two more rounds in
`Fix_SquatTop_20261202` (the blends were re-saved at 16:17/16:19 and their
motion equals the fixed files frame for frame). Round 2 (owner: the legs
snapped straight at the top "like a locked joint") eases the knee into the 3°
top (−3.5 → −0.6°/frame) instead of extending ~3.5°/frame right up to it and
flexing at once. Round 3 (owner: the knees must open out the way the toes
point) bends each knee toward its toes and turns thigh and shin so the
kneecap faces the toes (Squat toes 24.6° out, Back Squat 10.9°; the legs
faced straight ahead / 14° inward, and near the top the knees bowed out
sideways). Cloned to `SourceExports/squattop-1202b/`; the replaced models
(squattop-1202's) are in `SourceExports/_app_before_squattop1202b/`. Same
steps as squattop-1202 (nothing unlit; padded; slimmed against
`AnatomyBodyV2.usdc`, attribute for attribute; 0.70 and 0.88 MB).
- The feet do not move. The upper body moves 0.55 cm at most (round 2's
  vertical shift). The knees move up to 3.3 cm near the top (Squat) and
  1.3 cm at the bottom (Back Squat, knees wider). Paint, props (the Back
  Squat's 13) and bindings are identical.
- Measured on the app models: the knee bends along the toes at every frame
  (the replaced models were off by up to 93° on the Squat and 107° on the
  Back Squat near the top). While the knee is bent under 30°, thigh and
  shin face within 2° of the toes (previously ~25° inside them). At the top
  the shins now lean 1.7-2.2° forward instead of standing vertical, because
  the 3° knee bend now points along the toes instead of sideways.
- Framings, cue points, tiles, rows and copy are unchanged. On the simulator
  both lifts sit in frame at the top and the bottom.

Stretch prototype, 2026-11-28 (JOBS "Stretch/"): one of the 30 female
stretch exports on `~/Desktop/Gian co` (the owner keeps the female model for
stretches only), `26_standing_quad_stretch_right`, cloned with its `textures/`
to `SourceExports/Stretch/` and converted to
`Resources/Models/Stretch/StandingQuadStretch.usdc` (`Female_Studio_Floor`
off; `CAM_Ngang`'s LBL name plates are parked off-stage; the rack she holds,
`HG_Rack_Root`, stays). Then `retex.py` (the logo-free garments map to
`Shared/FemaleStretch{Shorts,Bra}_basecolor.jpg`, downsized 4096 -> 2048,
and `FemaleHead_basecolor.jpg`), `one_side_tiers.py` (the left quads unlit,
the right ones glow), `pad_one.sh`, then `share_body.py body` ->
`Shared/AnatomyBodyFemaleStretch.usdc` and `BODY=… slim_one.sh` (attribute for
attribute), then `strip_blendshapes.py` on the body and the model: the body's
1,108 blend shapes (RealityKit does not play them; the animation's
blendShapes/blendShapeWeights go too) took it 63.7 -> 30.9 MB, the model 1.25 ->
1.10 MB; a composed diff against the unstripped pair differs only in
blend-shape data. The other 29 stretches: convert, `strip_blendshapes.py` the
full model, then slim against the same (stripped) body.
The garments got no rest bake (`bake_rest.py` needs the .blend; this export's
garments are not the MUSQ_Shorts/SportsBra ones). The app mirrors the second
side by flipping the rendered view (`StretchPlayerView`): a -1 x scale on the
model's pivot drew the figure pale and see-through in RealityKit, and the
materials' face culling did not fix it. Tile: harness `HARNESS_STRETCH_PHOTO`.
Garment re-export, 2026-11-28 pm (JOBS `Stretch/26_standing_quad_stretch_right_q`, replacing the job above): the
owner reported the outfit broken, so `26_..._chan_phai_QUANAO.blend` was made beside the stretch blend (the
same MUSQ_Shorts/MUSQ_SportsBra garments with the workout textures packed back in) and exported by the owner to
`~/Desktop/Gian co`. Pipeline: convert, `retex.py` (workout garments -> `Shared/Female{Shorts,Bra}_basecolor.jpg`,
re-added at 2048), `one_side_tiers.py`, `pad_one.sh`, `bake_rest.py` headless on the QUANAO blend (blend md5
unchanged), `merge_rest.py`, `strip_blendshapes.py`, `BODY=Shared/AnatomyBodyFemaleStretch.usdc slim_one.sh`
(attribute for attribute, 1.6 MB). The other 29 stretches need the same rest bake from their own .blend.
All 30, 2026-11-28 evening: the owner exported each stretch's `_QUANAO.blend` (the stretch blend with the workout
garment textures packed in, made headless by copying 26's materials; originals' md5 unchanged) to
`~/Desktop/Gian co`, one file per stretch (the right side where a stretch has two). Cloned with `cp -c` to
`SourceExports/Stretch/<NN>_<name>.usdc` (JOBS "Stretch/"), then per model: convert (`Female_Studio_Floor` off;
every top-level `CAM_*` group off too, since the review cameras' LBL name plates sit 2-5 m away, inside the 5 m
parking test; `stretch_cams_off.py` did the same to the already converted files), `retex.py`, `one_side_tiers.py`,
`pad_one.sh`, `bake_rest.py` on that stretch's `_QUANAO.blend`, `merge_rest.py`, `strip_blendshapes.py`,
`BODY=Shared/AnatomyBodyFemaleStretch.usdc slim_one.sh` (all 30 attribute for attribute, 1.1-3.7 MB; 72 MB in
all, plus the 31 MB body). `both_sides_lit.py` lights both legs on the two alternating drills (Marching in Place:
glutes, hamstrings; Reverse Lunge with Overhead Reach: hip flexors, quads, glutes), which `one_side_tiers.py` had
left one-sided. The logo-free `Shared/FemaleStretch{Shorts,Bra}_basecolor.jpg` were deleted (no model uses them);
the garments use `Shared/Female{Shorts,Bra}_basecolor.jpg` (2048 px).
(Replaced on 2026-12-23 by a new body, new models and a new chain: "The 58 stretches", at the end of this file.)
Framing (`stretch_frame.py`): framer.py's replica with the female rig's bind-pose box (the union of the rig's
meshes, the same in every model: 1.89065 tall, centre (0.00003, 0.94576, 0.11019)); every model faces +z, so the
yaw is the view itself (0 front, +pi/2 her right side). Per stretch a yaw was picked for what the stretch shows
and where its prop stands (walls and racks kept beside or behind her), then the largest zoom that fits the body's
joints across the clip in the player (aspect 0.78); lying and seated poses are lowered so their lowest point
sits where standing feet go. Checked on player stills (the harness sim, `-stretch.demo -stretch.id <id>`).

Desktop "New" folder, 2026-12-05 (JOBS "fixlist-1205"): the owner's exports
of the 12-05 fix list (HIKSEMI `BLENDER/Fix_List_20261205`, README_VI.md),
swapped in on the owner's word ("Ok thay các bài đó vào app", "ở desktop
NEW"); seven replaced models and one new stance model. Each file was
exported within a minute of its blend's last save (`_names.tsv`):
`24_heel_elevated_squat` 14:47:05 (saved 14:46:12), `471/472/473_*_thruster`
14:50:41 / 14:52:40 / 14:53:45 (14:49:54 / 14:51:55 / 14:52:59),
`081_hip_abduction_machine` 14:55:13 (14:54:24), `081 🟢_hip_abduction_machine`
15:04:02 (15:03:16), `09B_pec_deck_fly_low` 15:07:40, `13_belt_squat` 18:08:46
(the second knee round, saved 18:08:01).
- The two 081 names carry no stance. Read from the rig, the 14:55 file leans
  the trunk 12.0° (the app's Upright; trunk and legs 0.00 cm from it) and the
  15:04 file 25.4° (the Lean, 0.00 cm), so 14:55 -> `Legs/HipAbductionMachine`
  and 15:04 -> `Legs/HipAbductionMachineLean` (cloned as
  `081_hip_abduction_machine_lean.usdc`).
- The 09B blend was saved again at 15:13:23 and 15:13:27, after its export.
  Two headless re-exports of the saved blend (`blr.sh`, nothing saved) equal
  the owner's file on all 10,494 attributes except the env_light texture path
  and the right drop arm's translate (0.40 mm at frame 26; the two re-exports
  differ from each other by 0.04 mm at frame 79), so the export is the saved
  blend.

Cloned with `cp -c` to `SourceExports/fixlist-1205/` (`_names.tsv`,
`textures/`; md5s equal `~/Desktop/New`); the seven replaced models are in
`SourceExports/_app_before_fixlist1205/Legs/`. Eight JOBS lines after
"squattop-1202b/059_back_squat", converted for this job only (the other 542
models byte-identical), `one_side_tiers.py` (nothing unlit),
`shorts/rebase_shorts.py`, padded, slimmed against `AnatomyBodyV2.usdc`
(attribute for attribute; 0.85-1.58 MB), `lift_capped_diffuse.py` (nothing
lifted, see the leftovers). Bind transforms and loop seams as before (the
thrusters' 2.41 cm seam was already there). Against the replaced models,
every frame:
- Belt Squat (the Standard stance only): the legs alone move (shins up to
  7.22 cm, f38). Seen from above both knees sit within 1 mm of the shoe's
  heel-to-toe line (13.7° out) on f14-79 and f110-175; before, no frame, the
  knees 5.7-7.0 cm inside it. Knees apart at most 57.5 cm (44.4); from the
  front the knee is 2.0 cm past the shoe tip at the bottom (4.6 cm behind).
  Pelvis bottom 74.0 cm and knee bend 126° unchanged.
- Heel-Elevated Squat (option B, upright at the top): the bottom (f30-48,
  f126-144) is identical; at the top the knees are 2.5/3.5° from straight
  (6.0/7.0), the trunk leans 3.0° (7.6), shoulder and head top +2.6 / +3.1 cm
  ahead of mid-foot (+8.0 / +11.3). The bar now travels 6.2 cm fore-aft (2.8
  cm behind mid-foot at the top, 3.4 cm ahead at the bottom; it stayed at
  +3.4) and sits 0.5-0.6 cm higher in the hands than in the blend (a static
  offset, 108.7 -> 109.3 cm at the bottom).
- Barbell, Dumbbell and Kettlebell Thruster: lifter and load 0.97 cm higher
  on every frame, the soles flat (pitch +4.11/+3.96° toes-up -> -0.04°; heel
  -12.2 -> +1.1 mm, toe tip +20 -> +12 mm; shoe vertices under the floor
  600/610 -> 0).
- Hip Abduction Upright: the arms alone. Elbow bend 54.7 -> 26.9°, wrists
  16.3 -> 12.5 cm above the seat, handles +5.5/5.9 -> +2.5 cm and symmetric
  (x ±33.1 cm), handle posts 80.5/79.4 -> 77.5/75.9 cm.
- Hip Abduction Lean: shoulders 3.0 cm lower and level (clavicle slope +6.6
  -> -2.5°), hands 6.9 cm along to the handle ends, handles +6.7/6.0 -> +4.8
  cm above the seat; the 25.4° lean unchanged. The old Lean's "Hold the
  handles" pill on a fist at 0-1 s is gone.
- Paint identical on all seven; framings, cue points, rows and copy kept.

Pec Deck Fly "Below Shoulder", new (`Chest/PecDeckFlyLow.usdc`, 1,575,470 B,
md5 9be0330e; untracked, add it with the commit): the 09 blend with the
machine's Arm_Height 1.05 -> 0.955 m. Against `Chest/PecDeckFly` (unchanged,
1d72a8f5): the same timing, hand spread (15.2-134.5 cm) and shoulder height
(108.3 cm); drop arms, handles and elbow pads 9.5 cm lower; at the squeeze
the upper arms slope 11.5° below level (0.7), elbows 5.7 cm and wrists 9.9 cm
below the shoulder (0.4 / 0.4), hands meeting at 98.4 cm; open 14.7° (2.4).
Also, not in the blend's notes: trunk, shoulder girdle and back pad up to
1.0 cm off and the seat group 1.0-1.1 cm further forward (patella_R 1.44 cm),
a small jump when switching stances. Paint: the clavicular head dim (diffuse
0.2556, emissive 0.0382) where PecDeckFly's is bright.
- `stancesByExercise["Pec Deck Fly"]`: Shoulder Height (PecDeckFly, the
  default, note "Upper arms level with the shoulders through the squeeze")
  and Below Shoulder (PecDeckFlyLow), both `.pecDeck` (the framing extents
  are equal). Below Shoulder has its own note, rows (Middle Pectoralis
  primary 0.90; Upper and Lower Pectoralis secondary 0.50, the upper head
  following the dim paint; Anterior Deltoid 0.35, Biceps Brachii 0.28), setup
  ("Raise the seat until your elbows sit a little below your shoulders as you
  hold the handles."; on a real machine the seat goes up, the model lowers
  the handles) and coaching "Pec Deck Fly (Below Shoulder)":
  `pecDeckFlyContent.replacing(...)` with the elbow cue and callout ("Elbows
  just below shoulders") rewritten, then `.moving("wrist", ...)`
  (`replacing` gained `side:`, `ExerciseContent.moving` is new).
- The copy review cut the first draft's "ease the front of the shoulder at
  the stretch" (an uncited press cue; both models open to the same stretch):
  the why now says the squeeze centres on the mid chest. Shoulder Height's
  shared elbow cue called any drop below shoulder height the mistake and
  claimed the mid pec too, so it now reads "keep the middle and upper chest
  working together" with drifting down mid-set as the mistake, and its setup
  step 1 is "Set the seat so your upper arms are level with your shoulders as
  you hold the handles." (was "handles at chest height").
- FaultPoses: "Pec Deck Fly (Below Shoulder)" copies Pec Deck Fly's five
  ghosts (change the two together). The elbow ghost's -0.15 is in torso
  lengths (8.9 cm on this rig): its elbows end 14.6-16.2 cm below the
  shoulder (9.3-10.1 on Shoulder Height).
- `ChestPaint.swift`: one hand-added row, `"PecDeckFlyLow": (upper
  .secondary, middle .primary, lower .secondary)`. A full `chest_paint.py`
  run would also add five female stretch rows the 11-28 round never added
  (ArmCircles, BenchLatStretch, ClaspedHandsChestOpener, RackBicepsStretch,
  RackChestStretch); left out here.
- Vietnamese (`content.py merge`, then `--drop-stale`): "Ngang vai" / "Thấp
  hơn vai", the notes, setup steps, both elbow cues, callout "Khuỷu tay hơi
  thấp hơn vai"; 13,360 entries, 0 missing, 0 stale.
- Callouts: on the shared layout this stance failed `check_layout.py` (581
  pt card, K 1.20) with 11 problems in English and 6 in Vietnamese: the
  27-character elbow pill met the squeeze pill, and with the hands ~10 cm
  lower the grip leader ran through the scapula dot and crossed the elbow
  leader (the label "Elbows below shoulders" alone still left 5). For this
  stance only the two right-hand pills trade places, elbow (0.97, 0.25)
  leading, grip (0.97, 0.64) leading: clean in both languages, in the middle
  of a clean block (grip 0.58-0.70, elbow 0.20-0.28). The grip pill sits over
  the left knee. Shoulder Height keeps its layout, clean on its 595 pt card.

Tiles: Belt Squat and Hip Abduction Machine re-shot at their stored framings
and 1.33 s pose times (see `Tools/thumbnails/README.md`); Heel-Elevated (its
tile shows the unchanged bottom) and the thrusters (1 cm, tiles have no
floor) kept theirs. Checked on the harness simulator (a lab build, all 550
models byte-equal to the repo): old|new stills of every lift, both Pec Deck
stances in English and Vietnamese (picker, notes, pills at the open and
squeeze positions, cue sheets, setup drawers, muscle maps, every ghost).

Known leftovers, not changed:
- 09B at the squeeze (1.0-2.1 s, 5.0-6.1 s): the top of the clavicular pec
  folds up over the lowered upper arm and shows as small red points either
  side of the neck (0.3 cm above the deltoid, which covers it on Shoulder
  Height). Needs a blend fix (its upper rows off `upper_arm`, or the support
  bones keyed down and forward) and a re-export; the folder stays 🔴 till then.
- Hip Abduction Lean: FF_Highlight_Glutes_L/R diffuse capped at 0.15 with
  the emissive in the body layer (as before this round). `lift_capped_diffuse.py`
  ran after the slim, when that emissive had moved to `AnatomyBodyV2.usdc`,
  so it lifted nothing: run it before the slim (its header says either).
- Heel-Elevated Squat's 0.5-0.6 cm static bar offset (and the 6.2 cm bar
  drift above).
- Belt Squat High, Low, Wide and Narrow (their own models) keep the old knee
  tracking.
- `Tools/trainer-content/probe.py`, `setup.py` and
  `Tools/fault-review/bottoms.py/json` do not list "Pec Deck Fly (Below
  Shoulder)" (nor the lunges' Lean stances). The Pec Deck feet pill sits
  under the mistake sheet on the shorter picker card; the shared barpath and
  scapula ghosts read weakly (both stances).

Desktop "Thay" folder, 2026-12-07 (JOBS "thay-1207"): the owner's exports of
two Blender rounds, swapped in on the owner's word ("thay model vào app từ
folder Thay ngoài desktop, và cái nào ko phải thay model sửa cue đi là
được"); 27 replaced models, none new.
- 17 chest lifts from HIKSEMI `BLENDER/Fix_Chest_20261207` (the model
  points of the 12-06 chest cue review, README_VI.md there), exported 12-07
  10:40-11:08: 01-05 and 08 pressed further out at the top (168-170° at the
  elbow), Weighted Chest Dip and its Straight Legs stance locked out by a
  body lift, the Smith presses' bar down to the chest (gap <= 1.7 cm) with
  the forearms stacked, Pause and Larsen forearms stacked, Reverse-Grip,
  Decline Cable Press Straight Up and Landmine Chest Press wrists re-gripped
  (to ~16°), Single-Arm Landmine Press quaternion sign flips removed (four
  one-frame snaps) and a shallower bottom by re-timing (`tools/bottom_cut.py`
  there).
- 10 legs/back lifts from `BLENDER/Fix_Leg80_159_20261206` (the 12-06 legs
  cue review), exported 12-06 16:54-17:16: Deadlift, Snatch-Grip and
  Deficit with the bar over mid-shoe and on the shins, Sumo, Trap Bar,
  Stiff-Leg, both Nordics re-timed to the copy (the owner's option B), both
  sliding curls. 070 Sissy Squat was published with them but not exported,
  so it is not in.

Cloned with `cp -c` to `SourceExports/thay-1207/` (`_names.tsv` with times
and md5s, `textures/`); the replaced models are in
`SourceExports/_app_before_thay1207/{Chest,Back,Legs}/`. 27 JOBS lines after
"fixlist-1205/09B_pec_deck_fly_low", converted for this job only,
`one_side_tiers.py`, `lift_capped_diffuse.py` (before the slim),
`shorts/rebase_shorts.py`, padded (1-19 ends), slimmed against
`AnatomyBodyV2.usdc` (attribute for attribute; 0.88-3.13 MB). All 1-192 as
before. Against the replaced models (`drive_diff.py`), every frame:
- Biggest moves: the Nordics 66 cm (head; re-timed), Deadlift, Snatch-Grip
  and Deficit 25-27 cm (pelvis, head), Reverse-Grip 37 cm and Single-Arm
  Landmine 21 cm (forearm), Smith presses 10-13 cm, sliding curls 10-11 cm,
  the other presses and the dips 2-7.5 cm.
- Reverse-Grip Bench Press: the replaced model's second rep never came down
  (hands held at 111.4 cm from f139 to the end, then a jump at the loop);
  the export has two full reps.
- Paint: Landmine Chest Press and Single-Arm Landmine Press light the front
  delt bright (was dim), so their Anterior Deltoid rows rank primary (the
  0.76 fraction kept, Swift comment on both). Single-Arm Landmine stays
  left-side only after `one_side_tiers.py`. Assisted Nordic Curl's calves go
  faint -> dim (the row already says secondary). Decline Barbell Bench
  Press: `lift_capped_diffuse.py` lifted the capped chest (lower 0.18 ->
  1.0, upper and middle 0.046 -> 0.25), the 12-01 "Decline Bench lower
  chest" leftover.
- Smith Decline and Decline Cable Press Straight Up: `drive_diff` reports
  the bench and machine ~107 cm off; a comparison artifact, the final models
  put both exactly where the replaced ones did.

App changes with the swap (uncommitted):
- The fly elbows, the one model point not changed (the owner: fix the cue
  instead): Dumbbell Fly and Incline Dumbbell Fly bend the elbows as the
  arms open and straighten them at the squeeze (the owner's own 07 note), so
  their setup step 3 now reads "Let the elbows bend as the arms open, then
  straighten them gradually as you squeeze up." (vi "Để khuỷu tay cong khi
  mở tay ra, rồi duỗi dần khi ép lên."). The pills ("Soft elbow bend",
  "Soft elbows, never locked") and mistake lines already fit; Cable Fly
  unchanged. Vietnamese 0 missing, 0 stale.
- Pose times and tiles: see `Tools/thumbnails/README.md` (15 tiles, shot in
  Charcoal, the library's look).

Checked on the harness simulator (a lab build with the 27 models): every
lift in Vietnamese at the bottom and the top (67 stills; the Decline Cable
Press and Weighted Chest Dip stance pickers): framing, pills and dots in
place, rows as above. The mistake ghosts of Single-Arm Landmine Press (new
bottom 3.62 s, barpath at the top) and Nordic Hamstring Curl (lowered, 2.54
s) still read right. `Tools/fault-review/bottoms.json` keeps the old review
times for the re-timed lifts (review stills only; the app draws a ghost on
the playing pose).

Still open: the chest review's camera picks (Archer Push-Up, Incline Cable
Press, Decline Cable Press).

Desktop "Thay" folder, 2026-12-09 (JOBS "thay-1209"): the owner's exports of
the HIKSEMI `BLENDER/Fix_Back_20261207` round (the model points of the 12-07
back cue review; README_VI.md there), exported 12-09 09:00-09:54 and swapped
in on the owner's word ("folder Thay ngoài desktop thay vào app"); 17
replaced models, none new.
- Pull-Up and Chin-Up: chin over the bar, wrists straightened, and the
  shoulder set now rides with the pull from the first frame (no straight-arm
  phase; the owner: back and arms pull together, like the Wide-Grip
  Pull-Up). Wide-Grip, Neutral-Grip, Archer and Weighted Pull-Up,
  Neutral-Grip and Weighted Chin-Up: 4 cm higher, feet together.
- Seal Row bottom 170°; Landmine Row back to its source depth with the
  elbows tucked; Renegade Row support arm straight (172°); Wide-Grip Seated
  Cable Row bar 74 -> 94 cm; Reverse-Grip T-Bar Row re-staged (handle inside
  the plates, to the stomach, wrists straight); Barbell Shrug's Forward Lean
  bar on the thighs; both Cable Shrugs knees soft (165-167°). The upright
  Barbell Shrug export is the same motion and paint as before.

Cloned with `cp -c` to `SourceExports/thay-1209/` (`_names.tsv`, `textures/`);
the replaced models are in `SourceExports/_app_before_thay1209/Back/`.
Converted for this job only, `one_side_tiers.py` (nothing unlit),
`lift_capped_diffuse.py` (nothing lifted), `shorts/rebase_shorts.py`, padded,
slimmed against `AnatomyBodyV2.usdc` (1.0-2.6 MB). All 1-192.
Against the replaced models (`drive_diff.py` with `M` pointed at the
checkpoint): paint unchanged on all 17, so no activation row moves. Biggest
moves: Reverse-Grip T-Bar Row hands 24 cm (handle and plates 23-24 cm),
Chin-Up forearms 17 cm, Barbell Shrug lean bar 12.4 cm, Landmine Row hands
11 cm, Wide-Grip Seated Cable Row hands 10 cm, Pull-Up feet 9.7 cm (4.7 cm
higher on average), the other pull-ups 6.7 cm (feet), Renegade Row 7.4 cm,
Seal Row 5 cm, Cable Shrugs 3.4-4.5 cm (shins).

App copy that followed the models (EN + VI; `content.py check`: 7510
strings, 0 missing, 0 stale):
- The eight pull-ups and chin-ups: "Set blades first" / "Shoulders down
  first" -> "Blades down" ("Bả vai hạ xuống"): the dot sits on the shoulder
  blade and the models set the blades during the pull, so "first" was wrong.
  "Shoulders down as you pull" was tried first: in English it covered the
  Pull-Up and Chin-Up arm and the variants' shoes, so the timing stays in the
  mistake line; "Shoulders down" ("Vai hạ xuống") followed, and the owner
  asked for the word of the spot the dot is on. Pull-Up and Chin-Up's
  shoulder mistake -> "Shrugging the shoulders up toward the ears as the
  pull starts." (the variants' line). Setup "Hang with straight arms and
  your shoulders pulled down." -> "Hang with straight arms." and "Brace your
  core and pull your shoulders down." -> "Brace your core." (the models hang
  relaxed and set the shoulders as they pull). Pill moves: Neutral-Grip
  Chin-Up x 0.58 -> 0.62 (the shoes, 4 cm higher now, reached it at the
  top), Chin-Up slot x 139 -> 133 (clears the lats).
- Landmine Row: "Handle to the lower chest" -> "Handle to the stomach"
  ("Tay cầm về bụng", the T-bar's key; its dot is on the hand). At the top
  the hands stop at 0.77 of the pelvis-to-chest joint line, about 20 cm off
  it (upper stomach, short of the body); the replaced model reached 1.10, the
  lower chest. "Pull until blades squeeze" stood there for a while and named
  the blades from a hand dot. Mistake "Short reps that stop well below the
  chest." -> "Short reps that stop before the shoulder blades squeeze." (the
  short-row ghost still fits).
- The other nine lifts' cues already describe the new models (support arm,
  wide bar, handle to the stomach, bar on the thighs, soft knees, chin over
  the bar).

Desktop "Thay" folder, 2026-12-12 (JOBS "thay-1212"): the owner's exports of
the HIKSEMI `BLENDER/Fix_Shoulder_20261212` round (the model points of the
12-11 shoulder cue review; README_VI.md there), exported 12-12 09:06-10:20 and
swapped in on the owner's word ("Tôi đã xuất ở thư mục THAY ngoài desktop cho
vào app đi"); 8 replaced models, none new. The six older files in
`~/Desktop/Thay` (081B, 081C, 16B, 172B, 179B, 24B) and its `color_020202.exr`
are not part of this job.
- Machine Shoulder Press and Arnold Press: a soft lockout at the top, elbows
  145 -> 168° and 159 -> 168°; the bottoms are unchanged.
- Seated Barbell Overhead Press and Z Press: wrists stacked at the bottom
  (wrist bend 66 -> 23° and 70 -> 27°, forearms 5° and 11° off vertical;
  elbows 38 -> 28° and 44 -> 32°), the bar path unchanged. Z Press legs
  straight (knees 144 -> 172°, hips 75 -> 86°).
- Split Jerk and the jerk of the Barbell Clean and Jerk: a split catch, front
  knee 136 -> 111°, back knee 110 -> 158°, ankles 68 -> 102 cm apart, back
  heel up, hips and bar 10 cm lower; the clean part of 481 is unchanged.
  Both now wear the master's navy refit shorts (the owner's request; they
  wore the pre-11-14 grey-black ones): `DARK_Clothing_Matte` 0.0144 grey ->
  navy 0.0116/0.0203/0.0395. Both are near-black (`isNearBlack`), so the app
  recolours them with the Model color look as before.
- Dumbbell Lateral Raise: upper arms 20° forward of the trunk at the top (was
  2°), shoulder angle as before, so the hands sit 4 cm lower in the world.
- Face Pull: the shoulder blades squeeze at the end of the pull (gap 28.5 ->
  25.5 cm, 28.5 with the arms out), and the right arm is the left one's
  mirror (right hand 157.1 -> 159.4 cm, level with the left; wrists 52.2 ->
  55.5 cm apart at the face).

Cloned with `cp -c` to `SourceExports/thay-1212/` (`_names.tsv`, `textures/`;
on the exFAT SSD `cp -c` falls back to a plain copy and leaves `._*` files);
the replaced models are in `SourceExports/_app_before_thay1212/Shoulder/`.
Converted for this job only, `one_side_tiers.py` (nothing unlit),
`lift_capped_diffuse.py` (nothing lifted), `shorts/rebase_shorts.py`, padded,
slimmed against `AnatomyBodyV2.usdc` (0.85-1.97 MB). All 1-192.
Against the replaced models (`drive_diff.py` with `M` pointed at the
checkpoint): paint unchanged on all 8, so no activation row moves. Biggest
moves: Split Jerk and Clean and Jerk back foot 35 cm and the whole body 19.4
cm (the catch and the way up from it; bar 10-12 cm lower), Dumbbell Lateral
Raise hands 16.8 cm, Face Pull right hand 8.9 cm, Z Press shins 8.4 cm
(hands 6.2 cm), Machine Shoulder Press forearms 6.4 cm, Seated Barbell
Overhead Press hands 6.2 cm (bar 0), Arnold Press forearms 2.2 cm.

App changes with the swap (`content.py check`: 7515 strings,
0 missing, 0 stale):
- Copy: none. Every pill, mistake line and setup step of the 8 was re-read
  against the new motion and already describes it ("Press to a soft
  lockout", "Finish over the shoulders", "Wrists over elbows", "Sit tall,
  legs straight", "Arms slightly forward", "Squeeze the blades", "Back heel
  up", "Punch and split").
- Pill positions (EN and VI): the longer split puts the back shoe on "Dip
  straight down" ("Nhún thẳng xuống", y 0.80) in the catch and on the way up.
  Barbell Clean and Jerk: y 0.80 -> 0.86, between the shoe and the legend.
  Split Jerk: "Back heel up" already sits under the shoe, so "Elbows low,
  not high" moves up (0.64 -> 0.54) and "Dip straight down" takes its place
  (0.80 -> 0.64); the leaders don't cross.
- Mistake ghost: Dumbbell Lateral Raise "plane" (arms pulled back behind the
  body at the top) `armsTurned(.up, -25)` -> `-45`. The new top holds the
  arms 20° forward, so -25° left the ghost arm about 5° behind the trunk,
  where it read as a small bend; -45° puts it about 25° behind, as the old
  ghost was (Swift comment). The Blender round asked for this check.
- Tiles: see `Tools/thumbnails/README.md` (6 re-shot in Charcoal).

Checked on the harness simulator (a lab build with the 8 models): every lift
in English and Vietnamese at 6 stills (96 views; the jerks again after the
pill moves) and the 29 mistake ghosts of the six lifts that have them
(English). Framing unchanged on all 8: Dumbbell Lateral Raise's dumbbells,
forward at the top, now sit further inside the card (the card edges cut both
plates before; now the left plate only touches its edge), and the Z Press's
straight legs stay inside it. Dots on their joints; the other 28 ghosts read
as before. Close calls left as they are: Machine Shoulder Press's left handle
sits just under "Press to a soft lockout" at the top hold, a little closer
than before (moving the pill up meets "Elbows under the handles"); in
Vietnamese the wider Split Jerk rack pill ("Khuỷu thấp, không cao") touches
the edge of the shorts at the rack and the dip (at 0.64 it touched the
thigh). The lab's stepped stills (`HARNESS_STILLS`, a mirror-only patch of
`USDZViewport`) can miss: the last still often showed the one before it, and
a late capture the next one; those were re-shot one still per launch, and
the sheets were checked for repeated poses.

Still open (the Blender round's notes in README_VI.md there; the owner's
call): Machine Shoulder Press A-04 (elbows 12 cm behind the handles at the
bottom, and 15 cm below the shoulders); Z Press knees at 172° (straighter
sinks the calves into the mat); Z Press and Seated Barbell Overhead Press
elbows more bent at the bottom (32° and 28°; less needs a new bar path);
both jerks' 12 mm heel sink in the standing frames, the long split (back
thigh 40° behind the trunk; kB=155 or Hc=0.69 shortens it) and the hips 9.5
cm back on the way up; the Clean and Jerk's back calf touches the shoe
collar in frames 90, 92 and 120; Dumbbell Lateral Raise wrists 3.5 cm below
the shoulder joint at the top (level needs about 4° more); Face Pull gap
25.5 cm (24.5 is one re-run away). The web guide's lateral-raise and
face-pull pages still load the replaced models.

Desktop "Thay" folder, 2026-12-12, the six variants (JOBS "thay-1212b"): the
six older files in `~/Desktop/Thay` that "thay-1212" left out, the owner's
exports of three HIKSEMI rounds (`BLENDER/Bai_moi_TBar_DoubleD_20261209`: 24B,
172B, 179B on the double-D handle N33; `Bai_moi_DBRow_Xo_20261209`: 16B;
`Bai_moi_HipAbd_TaySau_20261209`: 081B, and 081C on the tower abductor N34),
exported 12-09 14:56 to 12-10 15:13 and added on the owner's word ("Có, cho
vào") as stances of their exercises: 6 new models, none replaced, no new
exercise.
- T-Bar Row, Double-D Handle (24B, `Back/TBarRowDoubleD`): the T-Bar rig with
  the handle under the bar, palms facing. A shorter pull than the Crossbar
  model: the hands travel 30.2 cm (41.5) and finish at the same height (1.08
  of the pelvis-to-chest joint line, Crossbar 1.13) but 21.7 cm from the
  chest joint (12.8), about 9 cm short of the chest.
- V-Bar Lat Pulldown, Double-D Handle (172B, `Back/VBarLatPulldownDoubleD`):
  the trunk 31.5° behind vertical at the finish (V-Bar 16.2°), the hands at
  the same height (1.26 of the line, V-Bar 1.24), palms facing, wrists bent
  29-38° (mostly sideways).
- Close-Grip Seated Cable Row, Double-D Handle (179B,
  `Back/CloseGripSeatedCableRowDoubleD`): the exercise's motion (trunk 0-5°
  off vertical, handle to 0.39-0.40 of the hips-to-shoulders line, elbows
  4-6 cm behind the trunk at the finish, wrists within 21° of straight) with
  the narrow N33 handle (grips 14.9 cm apart against 25.6).
- One-Arm Dumbbell Row, Elbow Tucked (16B, `Back/OneArmDumbbellRowLats`): the
  elbow 4.5-5.9° out from the side (the exercise's model 15.6-29.4°), the
  dumbbell rowed back to the hip, the free foot 35 cm behind the hip with the
  heel up; torso 21.5-28.6° above level (23.4-28.1°), blade retraction 5.2 cm
  (3.5).
- Hip Abduction Machine, Hands Back (081B,
  `Legs/HipAbductionMachineHandsBack`): the Lean model with both hands on the
  back pad, arms straight (elbows 172°; hands 9 cm behind and 16 cm above the
  hip joints), the trunk 37.2° forward of vertical (Lean 21.3°, Upright -11°).
- Hip Abduction Machine, Hands Forward (081C,
  `Legs/HipAbductionMachineHandsForward`): N34, a dual abductor with a tower in
  front of the seat; both hands hold its middle opening level with the
  shoulder joints, 81 cm in front of the hips, elbows 177°, trunk 30.2°.

Copied to `SourceExports/thay-1212b/` (`_names.tsv`, `textures/`; the folder
is a symlink to `App/GymWorkout-SourceExports/thay-1212b` on the HIKSEMI SSD).
Converted for this job only: `one_side_tiers.py` unlit 16B's right side
(Biceps, Forearms, Lats, RearDelt, RotatorCuff, TeresMajor, UpperBack), as
on the Elbow Wide model, nothing on the others; `lift_capped_diffuse.py`
lifted 081B's and 081C's `FF_Highlight_Glutes_L/R` (diffuse capped at 0.15
-> 1.0), nothing on the others; `shorts/rebase_shorts.py`, padded, slimmed
against `AnatomyBodyV2.usdc` (1.0-2.4 MB). All 1-192. 179B's cable became
76 segments like the other cable stations. 172B and 179B have no
GluteusMaximus or GluteusMedius meshes, on purpose: the slim layer turns the
shared body's off too, and no hole shows (the shorts cover the hips). Never
add them back.

Paint (`tiers.py`): 24B, 172B and 179B light exactly their exercise's models'
groups; 081B and 081C the Lean model's (the three glutes bright; brighter
orange than Lean in the app, whose 0.15 cap is the 12-05 leftover above).
16B is the Elbow Wide model reversed: the lat alone bright; trapezius,
rhomboid, rear delt, rotator cuff, teres major and minor, biceps and forearms
dim (Elbow Wide: upper back, rear delt and cuff bright, lat dim).

App changes (`content.py check`: 7545 strings, 0 missing, 0
stale):
- `stancesByExercise`: T-Bar Row (Crossbar, Double-D Handle), V-Bar Lat
  Pulldown (V-Bar, Double-D Handle), Close-Grip Seated Cable Row (Standard,
  Double-D Handle), One-Arm Dumbbell Row (Elbow Wide, Elbow Tucked), and Hip
  Abduction Machine adds Hands Back and Hands Forward after Upright and Lean.
  The first stance of each new picker is the exercise's model at its
  `modelByExercise` framing; the variants were solved with `solve_pick.py`
  (body) at the same yaw and given the change from the base model's solve.
  Hands Forward is the exception: at the exercise's yaw (-0.3) the tower
  stands between the camera and the lifter, so it is turned toward the
  lifter's left, yaw -1.2 (zoom 0.960, offset [0.054, -0.030, -0.138], the
  solver's body framing there): the tower is a band at the left edge with
  the hands on it, and the knees still read opening. At -1.0 the tower
  covered the hands in the card; from -1.4 the knees open toward the camera.
- Rows: only Elbow Tucked has a list of its own (the paint above): Latissimus
  Dorsi primary 0.72; Middle Trapezius, Rhomboids, Posterior Deltoid 0.60,
  Rotator Cuff 0.50, Teres Major 0.45, Biceps Brachii 0.45, Forearms 0.30
  secondary. Estimates moved from the Elbow Wide list (no EMG of this row was
  found; Vasconcelos et al. 2023: elbows out raise trapezius and rear delt
  and lower the lats). Hands Back and Hands Forward take the Lean list; the
  handle stances keep the exercise's rows.
- Notes: One-Arm's two stances name the elbow, where it rows to and what
  works more; Hands Back and Hands Forward say where the hands go. The handle
  stances have none (the label says it).
- Coaching (`ExerciseStance.coaching`, a `FaultPoses` table each): Elbow
  Tucked, T-Bar and V-Bar Double-D, Hands Back and Hands Forward have their
  own, built with `replacing` (which gained `joint:`) from the base content;
  Close-Grip Double-D shares the exercise's. Each stance's pills, mistakes and
  setup describe its own model, and no stance calls another's motion a
  mistake. That meant rewording three lines of the exercise's own One-Arm
  copy, which is now Elbow Wide's: the pill "Elbow stays close" -> "Elbow out
  ~30°" (the model's elbow is 25-29° out at the top), the elbow mistake "The
  elbow flaring out wide, away from the body, during the pull." -> "The elbow
  drifting further out from the side as the dumbbell comes up.", and the grip
  mistake "Stopping the dumbbell short of full extension, cutting the stretch
  off before it starts." -> "Swinging the dumbbell forward at the bottom to
  get it moving." (Elbow Tucked stops short of a full stretch by design).
- Pill positions: the picker and a two-line note shorten the card (581 pt
  against 655), so One-Arm's Elbow Wide pills were relaid (row path y 106 ->
  113, torso 140 -> 153, "Let the arm hang long" from the fist to the bench
  below it); Elbow Tucked's "Row to the hip" sits right of the hips (its own
  dot on the hip); V-Bar Double-D's "Handle stays level" above the raised
  hands; "Hands on the back pad" right of the trunk; on Hands Forward "Hold
  the tower" above the hands and "Lean from the hips" and "Hips stay in the
  seat" stacked under the arms (0.377/0.355 and 0.40/0.45, both leading).
- Ghosts: One-Arm's grip ghost (a forward shift, the cut-short stretch) is
  now the straight arm swung 30° forward, fading as the elbow bends. New
  tables: Elbow Tucked (elbow winged ~50°, the hand lifted to the chest, the
  wrist bent back; torso and blade as Elbow Wide), V-Bar Double-D (the right
  hand pulled 0.12 torso lengths ahead, the handle tipping; the rest as
  V-Bar), T-Bar Double-D (T-Bar's), Hands Back and Hands Forward (Lean's,
  seen from the side at -1.5 in all: Hands Forward's turn is -0.3 on top of
  its -1.2 framing, the others' -1.2 on -0.3).
- Tiles: none (stances have no library tiles).

Checked on the harness simulator (a lab build with the 6 models, installed
files = repo): the 11 stance views in English and Vietnamese at 6 stills
(the changed ones again after the moves), the pickers (the four-segment Hip
Abduction picker fits in Vietnamese), the 30 English and 8 Vietnamese
ghosts of the new and reworded cues, and One-Arm's Muscles Worked panel per
stance. `check_layout.py` on every stance and language with the measured
card heights: clean except "Handle to chest" crossing the face at the start
of both V-Bar stances, which the V-Bar card had before. Stills that repeated
the one before were re-shot one per launch.

Still open (the owner's calls):
- The Close-Grip base model's own setup names a double-D handle (the wider
  one, 25.6 cm), so "Standard" against "Double-D Handle" is a soft contrast;
  "Wide Double-D" / "Narrow Double-D" is the alternative.
- T-Bar Double-D stops 9 cm short of the chest; it shares "Handle to the
  lower chest" and the short-pull mistake. A longer pull in the blend, or a
  pill of its own, if the owner wants them to match.
- Hands Forward's framing (-1.2 set; -1.0, -1.4, the side view or the
  other side are the alternatives) and Hands Back's (the exercise's front
  view, where its hands sit behind the body and the hand dot shows at the
  side of the hip; -1.0 shows the arm on the back pad).
- V-Bar's grip mistake "Gripping loosely with the wrists bent." stays on the
  V-Bar stance only; 172B's wrists bend 29-38°, so its stance coaches the
  level handle instead.
- The base T-Bar's grip mistake ("Gripping the crossbar wide, so the elbows
  flare out...") does not match its own ghost (rounded shoulders reaching,
  which Double-D's mistake now names); not changed.

Desktop "THAY" folder, 2026-12-13 (JOBS "thay-1213"): the owner's exports of
the HIKSEMI round `BLENDER/Fix_Arms_20261212` (the model points of the 12-12
arms cue review, README_VI.md there), exported 12-13 14:59-15:33 and swapped
in on the owner's word ("ok cho cả 3 vào bài tập và sửa cho đúng cues"). The
owner saved each blend once more just before exporting. The Wrist Roller of
that round is not in it: the owner kept the old model (the hands take turns),
so its copy follows the model instead.
- Barbell Curl (`Biceps/BarbellCurl`, b5ebdf2d -> 4e50cef7, 1,209,447 B): the
  elbows open to 169° at the bottom (123°), 61° at the top as before, the
  upper arms still (7° forward); the hands moved up to 8.3 cm, grip 52 cm.
- Rope Pushdown (`Triceps/RopePushdown`, 5f349aec -> 88822b40, 1,288,354 B):
  the rope ends 51.8 cm apart at the bottom (39.2), elbows 178°; trunk 23°
  forward, knees 164°.
- Assisted Dip (`Triceps/AssistedDip`, d08574f2 -> 5f4c6bb1, 20,814,766 B; it
  keeps its own rotated rig, so no shared body): the owner's version C, the
  elbows right over the hands and both sides even, 75° at the bottom and 167°
  at the top, trunk 12°.

Copied to `SourceExports/thay-1213/` (`_names.tsv`, `textures/`; a symlink to
the HIKSEMI SSD, like every batch), the replaced models and tiles in
`SourceExports/_app_before_thay1213/`. Pipeline as for "thay-1212": convert,
one_side (nothing unlit), capped diffuse (0 lifted), rebase_shorts (the first
two; navy shorts on all three), pad, slim (0 missing, 0 extra, 0 different).
Paint and equipment unchanged on all three, so the muscle rows stay.

Copy and cues after the swap:
- Pills placed again for the new poses (`SampleData.swift`), the Assisted Dip
  dots on the lifter's near side so no leader crosses the body. Rope Pushdown
  framing -0.6 / 0.883 -> -0.6 / 0.850, moved to the left: the labels stand
  beside the lifter and the mistake banner clears the head.
- Ghosts (`FaultPoses.swift`): Barbell Curl shoulder, grip and torso, Rope
  Pushdown split and feet, Assisted Dip all five redrawn at a size that reads
  on the card; each shows what its sentence says.
- One sentence: Rope Pushdown's "Hip-width, knees soft" pill now has the
  matching mistake "Feet together and knees locked, so the body sways with
  each rep." (it named standing too close to the stack). The Triceps Pushdown
  lifts keep the old line.

Desktop "New" folder, 2026-12-14 (JOBS "new-1214"): eight lifts built from the
owner's Instagram photos in the HIKSEMI round `BLENDER/Bai_moi_IG_20261128`
(01-08, all green; 08 in its `Fix_IG_20261205` version), exported by the owner
12-02 16:47-17:15 and 12-06 09:12 and added on their word ("Desktop new có mấy
bài mới cho vào app"). All new, nothing replaced: seven exercises and one
stance. The folder's other eight exports are the 12-05 ones already in as
"fixlist-1205". Lift 09 (single-arm cross-body cable triceps extension) is
still red and is not in the folder, so not in the app.

| Export | In the app | md5, bytes |
|---|---|---|
| smith_machine_row | Smith Machine Row, `Back/SmithMachineRow` | 0f7c5685, 1,267,330 |
| kneeling_chest_supported_row | Kneeling Chest-Supported Row, `Back/KneelingChestSupportedRow` | c134c970, 1,678,971 |
| plate_loaded_lat_pulldown | Plate-Loaded Lat Pulldown, `Back/PlateLoadedLatPulldown` | 8f7205cc, 1,907,924 |
| single_arm_plate_loaded_pulldown | Single-Arm Plate-Loaded Pulldown, `Back/SingleArmPlateLoadedPulldown` | e26baf61, 2,389,000 |
| chest_supported_tbar_row_standing | Chest-Supported T-Bar Row, `Back/ChestSupportedTBarRow` | 0c3ee209, 1,897,948 |
| chest_supported_lateral_raise_feet_floor | stance "Feet on Floor" of Chest-Supported Lateral Raise (the old model is "Kneeling"), `Shoulder/ChestSupportedLateralRaiseFeetFloor` | 85b8e9f6, 1,535,651 |
| belt_squat_romanian_deadlift | Belt Squat Romanian Deadlift, `Legs/BeltSquatRomanianDeadlift` | bee41aec, 1,844,871 |
| decline_cable_triceps_extension | Decline Cable Triceps Extension, `Triceps/DeclineCableTricepsExtension` | b5dd03b7, 2,282,437 |

Copied to `SourceExports/new-1214/` (`_names.tsv`, `textures/`; a symlink to
the HIKSEMI SSD, like every batch). Pipeline as for "thay-1213": convert (14
collapsed props switched off on the kneeling row and the belt squat),
one_side (the pulldown's right arm and back unlit, it pulls with the left),
capped diffuse (0 lifted), rebase_shorts (all eight), pad, slim.

Rows, copy and cues:
- Rows follow the paint (bright = primary), numbers from the sibling lifts with
  the same paint. Belt Squat Romanian Deadlift wears no belt: the machine's
  chain holds the bar, so its copy is the Romanian deadlift's.
- Five pills each, one mistake line each, all with a ghost; new poses in
  `FaultPoses.swift` under `Desktop "New" folder (2026-12-14)`. Feet on Floor
  uses the kneeling raise's copy and ghosts, its own setup and pill places.
- The "chest stays on the pad" dots of the two rows sit on
  `support_PectoralisMajor_Abdominal_L`: `chest` is at the waist in those poses.
- Plate-Loaded Lat Pulldown is seen from the front left (-1.05): from behind,
  the plates and levers stand in front of the back.
- Rule files: "romanian deadlift" reads as a hinge before "squat" reads as a
  squat (`ExerciseRotation`); the bent-over, head-down and prone rules and the
  back-friendly list know the new rows and the decline extension
  (`ExerciseSafety`); any "pulldown" has the pulldown icon (`EquipmentCatalog`).
- Tiles: seven, see `Tools/thumbnails/README.md`.

Checked on the harness simulator (a lab build, installed files = repo): the
nine views in English and Vietnamese at 4 stills, the 40 new ghosts in
Vietnamese and the ones whose pill sits close to the ghost in English, the
Muscles Worked panel of each, the Exercises tab with the new rows and tiles.
`check_layout`-style measuring of pills, ghosts, head, buttons and legend in
both languages: clean.

Still open (the owner's calls):
- Chest-Supported T-Bar Row: the right hem of the shorts sticks out like a
  small fin from behind. The app's shorts are the export's to the last digit,
  so it is in the blend (the hem is skinned to the thigh alone).

Desktop "New" folder, 2026-12-15 (JOBS "beltsquat-1215"): the owner's exports of the HIKSEMI round
`BLENDER/Fix_BeltSquat_CoChan_20261215` (README_VI.md there), swapped in on the owner's word ("thay vào app cho
tôi ở thư mục NEW desktop"). Four replaced models, none new; Wide was not in the round. The owner saved each
blend once more before exporting (Standard 17:27 -> export 17:28, Narrow 17:30 -> 17:31, Low 17:50 -> 17:51,
High 18:24 -> 18:25). Against the round's own saves, those differ only in the frame on screen (scene, objects,
f-curves, meshes, props and materials compared), so the exports carry the round's poses.

| Stance | Model, md5 before -> after, bytes | At the bottom (f33) |
|---|---|---|
| Standard | `Legs/BeltSquat`, beace6dc -> 405e86ee, 1,536,656 | shins 55.5 -> 17.0°, hips 25.6 cm further back |
| High | `Legs/BeltSquatHigh`, 8986d522 -> 1813e1e1, 1,519,087 | shins 39.9 -> 17.0°, trunk 25 -> 39° (hip fold 129°, Standard 116°), hips 15.7 cm back |
| Low | `Legs/BeltSquatLow`, 48b1fb7f -> fdcd24e7, 1,561,612 | shins 58.3 -> 42.0° (the quads stance; knee 3.4 cm past the shoe tip), hips 12.6 cm back |
| Narrow | `Legs/BeltSquatNarrow`, 823000c6 -> 88a28f91, 1,535,755 | shins 44.5 -> 17.0°, hips 17.6 cm back |

The hips go straight back at the same height (pelvis at the bottom 74.0 cm, Low 82.1, as before) and the feet
stay where they were (0.00 cm). The upper body moves as one piece with the grip kept. The deck's cable exit
moved back with the hips: Standard 16.2 cm, High 14.2, Narrow 9.8, Low 4.4.

Heels to the exit, measured on the models: Standard 6.7 cm ahead of it, High 14.7, Narrow 10.3, Wide
(unchanged) 0.8. On Low the exit sits 3.6 cm ahead of the ankles.

Copied to `SourceExports/beltsquat-1215/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every
batch). The replaced models and the tile are in `SourceExports/_app_before_beltsquat1215/`. Converted for this
job only, then:
- one_side: nothing unlit
- capped diffuse: 0 lifted
- rebase_shorts
- pad
- slim against `AnatomyBodyV2.usdc`: 0 missing, 0 extra, 0 different

Paint and props are unchanged on all four, so the muscle rows stay.

App changes with the swap (EN + VI):
- **Stance notes.** Each note now gives that stance's heels-to-cable distance. This replaces "ankles in line
  with the cable" (Standard) and "10 cm forward" (Wide, Narrow, measured from Standard's old placement). The
  exit moved, so those no longer held. High's "hips bend more, knees less" became "the chest leans further,
  the hips bend more", because its knees now bend as far as Standard's. Low names the knees passing the toes.
- **Note length.** The first drafts of High (EN), Low (VI) and Narrow (VI) ended in "…" on the trainer card. The
  card shows two lines of 12 pt. They were cut to fit. New wordings were measured with the system font's
  widths, calibrated on the shots' own line breaks, then checked on new shots.
- **Cable cue: the owner's pick A of three.**
  - Pill "Cable between your feet" -> "Cable between your legs". The exit is behind the heels on three stances,
    and the VI "Cáp ở giữa hai chân" already said legs.
  - Mistake "Setting the feet too far in front of the cable, so it pulls you back off balance as you sink." ->
    "Standing off to one side of the cable, so it pulls the hips sideways as you sink."
  - Ghost `machineFeetAheadOfCable` (feet 12 cm ahead of the hips; on the new models that is the right pose) ->
    `machineHipsPulledSideways`. Everything from the chest down swings 12° about the neck, so the hips sit
    ~12 cm aside at the bottom. It is seen from behind, like the knees ghost.
- **Depth ghost** `shallow(0.35)` -> `shallow(0.25)`. With the hips already back when the knees pass 90°, 21 cm
  straight up opened the knees to 102°. 15 cm gives ~92° (Low 94°, Wide 89°), the mistake's "about a right
  angle".
- **Tile** re-shot in Charcoal at its stored framing and pose time. See `Tools/thumbnails/README.md`.
- **Foundations squat lesson.** It lists the Belt Squat and says "Sit back as if into a chair". It agrees with
  the new pose better than with the old one, so it was left as it is.

Checked on the harness simulator (a lab build; the mirror's Exercise3DView reads a `HARNESS_STANCE` index for
its stance, a patch in the mirror only):
- All five stances at the bottom, in English and Vietnamese.
- The four mistakes on Standard, in both languages.
- Cable, depth and heel on the other four stances, in English.
- The new tile next to the old one.

Pills, ghosts and mistake banners are clear of each other.

Desktop "New" folder, 2026-12-18 (JOBS "new-1218"): the owner's exports of the IG round's lift E10 and its
variant E10B (HIKSEMI `BLENDER/Bai_moi_IG_20261128/bai/10`, `10B`), exported 12-18 09:18 and 09:33. One new
exercise with two stances, nothing replaced.

| Export | In the app | App model md5, bytes |
|---|---|---|
| dumbbell_around_the_world | Dumbbell Around the World, stance "Standard", `Shoulder/DumbbellAroundTheWorld` | 14f79023, 1,533,570 |
| dumbbell_around_the_world_palms_forward | stance "Palms Forward", `Shoulder/DumbbellAroundTheWorldPalmsForward` | 26d4d042, 1,532,368 |

Copied to `SourceExports/new-1218/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every
batch). The usual chain: convert, one_side (nothing unlit, the paint is symmetric), capped diffuse (0 lifted),
rebase_shorts, pad, slim against `AnatomyBodyV2.usdc` (0 missing, 0 extra, 0 different). The dumbbells are
`APP_DBL_ROOT` / `APP_DBR_ROOT`, which the `HELD` names in `framer.py`, `solve_pick.py` and `thumbsolve.py`
don't match, so the solvers frame them as big equipment (the looser "all" margins).

Both models: knees 172°, elbows fixed at 160°, trunk upright; the dumbbells start end to end in front of the
thighs, palms forward, and circle out about 10° in front of the side plane to 169° overhead (1.5-2.25 s of each
4 s rep). The shoulders stay level until past shoulder height and rise about 20 mm overhead. Standard turns the
palms up at shoulder height and has them face each other overhead; Palms Forward keeps them forward all the way,
the dumbbell ends touching overhead (wrists 0.34 m apart against 0.25). The paint is the same on both, so the
stance has no coaching key or setup of its own: one content, one ghost table, one muscle list.

App changes (`SampleData.swift`, all under `Desktop "New" folder (2026-12-18)`):
- **Catalog** after the Lu Raise: shoulders, "ANT. + LAT. DELTOID", dumbbell, intermediate.
- **Rows follow the paint**: both delts bright (Lateral Deltoid 0.82, Anterior Deltoid 0.55, primary), the
  trapezius and rhomboids dim (one Upper Trapezius row, 0.54, as on the Lu Raise). Fractions are estimates.
- **Copy** is the Lu Raise's, with the Dumbbell Lateral Raise's "Arms slightly forward" path pill and "Arms
  overhead" for height (see Pills). New: the shrug
  mistake ("...before the arms pass shoulder height", where this model's shoulders start to rise), the setup
  grip line and the two stance notes, plus the "Palms Forward" label; in vi, es, pt-BR and ko.
- **Pills** laid out for the stance card (382 x 581): the hands sweep the whole card from the thighs to overhead,
  so "Shoulders down to start" and "Arms overhead" share the strip above the dumbbells and the other three
  stack below the hips on the left. `check_layout.py` clean on both models, also with each language's pill
  sizes; `pills.py` es/pt-BR/ko 0 errors, vi today = its 60-error baseline. The height pill was first the Lu
  Raise's "All the way overhead" at x 0.874: on the 355 pt phones (mini, SE) it ran 9 pt into the traps pill
  and ended 0.7 pt from the round buttons, which the tools don't flag (as on the Lu Raise). "Arms overhead" at
  x 0.86 keeps the pair 19 pt apart there, 5.7 pt clear of the buttons, in every language.
- **Framing**: `solve_pick.py` at aspect 382/581 (the stance card): body 0.734 [0.002, -0.037, -0.001], all
  0.739, so body; Palms Forward solves to the same, so both stances share it (382 x 655 would give 0.657).

Ghosts (`FaultPoses.swift`, same heading): the Lu Raise's five, re-gated on hand-to-head for this circle: the
shrug fades out by 150° (before the model's own shoulder rise), elbow and height show from shoulder height up,
the front-raise swing is off at the start (`raiseTop`). The elbow ghost flares the elbows 20° out at the
shoulders, then folds the forearms 40° in (elbow 160° -> 121°, hands 6 cm lower): the hands already meet
overhead, and a plain inward fold crossed them (28° crossed the hand tips by 11.6 cm on Standard; flared,
the tips stay at least 15 cm apart on both models). Still times in `Tools/fault-review/bottoms.json`.

Rule files: "around the world" is a lateral raise (`ExerciseRotation`) and goes overhead in the shoulder list
beside the Lu Raise (`ExerciseSafety`). Name added to `Tools/localization/exercise_names.txt`.

Tile: `posetime.py` 1.50 s (disp 3.26), `thumbsolve.py` yaw -0.25 zoom 0.770 off [0.003, -0.038, -0.001]
(body 0.770, all 0.829), both written to `Tools/thumbnails/`.

The tile was shot on the simulator with that pose and framing: `lib-dumbbell-around-the-world.imageset`, 400 x 400,
md5 f452637e86f6a4c76df3330930ae0f87 (also in `Tools/thumbnails/README.md`). The arms-out pose (~0.83 s) shows the
circle better than the overhead one; the owner's call.

Simulator check (iPhone 17 Pro, English and Vietnamese): both stances with their pills, the five ghosts, the
picker label and the two-line notes, the Muscles Worked panel, the Exercises tab, and the Setup row of the
shoulder x-ray tip "Don't shrug" (Foundations, outside the course: `vai_khong_nhun`). Checked again after the review
fixes: "Arms overhead" clear of the traps pill, and the tip on its six lifts.

Desktop "New" folder, 2026-12-19 (JOBS "new-1219"): the owner's exports of the Step Switch round (HIKSEMI
`BLENDER/Bai_moi_BucDoiChan_20261218/bai/01`, `02`; README_VI.md there), exported 12-19 09:27 and 09:29 and added on
his word ("tôi xuất xong 2 file rồi cho vào app đi"). One new exercise with two stances, nothing replaced. Before
converting: both exports sample frames 1-192 with the pelvis on a 16-frame period (the medium tempo he picked on
12-19, not the fast one he first saw) on the 20 cm step, and his 09:27/09:28 saves differ from the round's builds
only in the frame on screen.

| Export | In the app | App model md5, bytes |
|---|---|---|
| step_switch | Alternating Step-Up Jump, stance "Bodyweight", `Legs/AlternatingStepUpJump` | d0c78fcd, 783,651 |
| dumbbell_step_switch | stance "Dumbbell", `Legs/AlternatingStepUpJumpDumbbell` | 29d5447c, 951,424 |

Copied to `SourceExports/new-1219/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every batch).
The usual chain: convert, one_side (nothing unlit), capped diffuse (0 lifted), rebase_shorts, pad (the dumbbells'
15 ends padded, 0 attributes differ), slim against `AnatomyBodyV2.usdc` (0 missing, 0 extra, 0 different).

Name: the round called it "Step Switch"; in the app it is "Alternating Step-Up Jump", the name the JMU and
Beachbody pages use, next to the Step-Up Jump (one leg, landing on the same foot). "jump" in the name files it
with the other jumps in `ExerciseRotation` (`.other`) and `ExerciseSafety` (knee, lower back, impact, postpartum),
and "step-up" adds the plyo box in `EquipmentCatalog`, so no rule file changed.

Both models: a 20 cm step (the Step-Up's, 70 x 48 cm), one whole foot on it and the other on the floor behind it.
Each switch is 0.375 s on the feet (forefeet first, both heels down, the hips 7 cm lower) and 0.29 s in the air
(the hips 9.4 cm up): 12 switches in the 8 s clip. Hands on the hips (Bodyweight) or a dumbbell hanging at each
side (Dumbbell). Paint: quadriceps and glutes bright; calves, hamstrings and hip flexors dim; the same on both.

App changes (`SampleData.swift`, all under `Desktop "New" folder (2026-12-19)`):
- **Catalog** after the Step-Up Jump: legs, "QUADS + GLUTES", plyo box, intermediate. The library is 467.
- **Rows follow the paint**: Quadriceps 0.80 and Gluteus Maximus 0.62 primary; Gastrocnemius 0.35, Soleus 0.32,
  Hip Flexors 0.30 and Hamstrings 0.25 secondary. Fractions are estimates from the Step-Up Jump.
- **Stances** "Bodyweight" and "Dumbbell", one framing (yaw -1.0, zoom 0.810, [0.022, 0.003, -0.034]; `solve_pick.py`
  at 382/581, body; both models solve the same). The Dumbbell stance has its own setup (the hands line).
- **Copy**: five pills, four of them existing strings ("Chest up", "Knee over toes", "Whole foot flat", "Soft
  knees") plus "Land on the forefoot"; five new mistakes, the setup, two stance notes and the comparison notes.
  The 15 new strings are in vi, es, pt-BR, ko, ja and zh-Hant (`content.py check`: 7521/7521 in each).
- **Pills** follow `_front` / `_back` (the step foot and knee are the front ones). Laid out with a copy of
  `label_space_1023/check_layout.py`, fed by a `proj_at.py` variant that resolves `_front` / `_back` the way
  `BodyFrame.leadingSide` does. Checked every 0.25 s and every frame of the first two switches, on both models,
  with the en, vi, es and pt-BR widths: no pill on the face, a hand or the lifter. One transient is left: for
  ~0.1 s in the air, as the feet pass, the step-foot leader runs through the landing dot. `pills.py`: es, pt-BR,
  ko, ja and zh-Hant 0 errors and no warning on this lift; vi today = its 60-error baseline.

Ghosts (`FaultPoses.swift`, same heading): the ankles are 0.94 torso lengths apart on the feet and 0.48 as they
pass in the air, so each ghost shows on the feet (`kicking(0.8, 0.93)`):
- foot: the step foot set ~15 cm back, the heel off the edge;
- knee: the step knee caving in (`kneesIn("front")`, 1.2x), turned face-on (`faceOn`);
- chest: the trunk folded 30° forward;
- soft: the hips held ~6 cm higher (stiff legs);
- land: the floor foot's toes up 25° (heel first).
Still times are in `Tools/fault-review/bottoms.json`.

Tile: `posetime.py` picked 0.50 s; it is held at 0.67 s instead (both heels down). `thumbsolve.py` yaw -1.00,
zoom 0.920, off [0.042, 0.045, -0.066]: `lib-alternating-step-up-jump` 4e0ef562, 400 x 400, 68,661 B.
Name added to `Tools/localization/exercise_names.txt`.

Simulator check (the harness sim, a lab build = repo + harness; the mirror's Exercise3DView reads
`HARNESS_STANCE`):
- both stances at 0, 0.33, 0.5 and 0.67 s, in English and Vietnamese;
- the five ghosts, in both languages (the knee again after turning it face-on);
- the Muscles Worked panel of both stances;
- the Exercises tab: 467 exercises, the new row with its tile.
Pills, leaders, notes and mistake banners fit in both languages.

Desktop "New" folder, 2026-12-19 12:11 (JOBS "cossack-1219"): the owner's export of the round's lift 03 (HIKSEMI
`BLENDER/Bai_moi_BucDoiChan_20261218/bai/03`; README_VI.md there, section "Bài 03"), added on his word ("NEW ở desktop
đã có cho vào app đi"). One new stance of an existing exercise, nothing replaced; the folder's other four exports were
already in (new-1218, new-1219). Before converting: his 12:11 save differs from the round's 11:42 build only in the
frame on screen (`fingerprint_lite.py`: the rig's per-frame keyed props and `frame_current` 1 -> 45; f-curves, poses,
objects and materials the same), and the export samples frames 1-192.

| Export | In the app | App model md5, bytes |
|---|---|---|
| cossack_squat_dumbbell | Cossack Squat, stance "Dumbbell", `Legs/CossackSquatDumbbell` | cb1ff982, 2,006,717 |

Copied to `SourceExports/cossack-1219/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every batch).
The usual chain: convert, one_side (nothing unlit), capped diffuse (0 lifted), rebase_shorts, pad (7 ends padded,
0 attributes differ), slim against `AnatomyBodyV2.usdc` (0 missing, 0 extra, 0 different).

The model: the base model's legs, trunk and head frame by frame (from the approved `1-30/03_cossack_squat.blend`),
the body up to 14 mm higher where the master's shoe heel would sink. One dumbbell (two Ø150 plates a side, end caps
hidden, the bar cut back 1.5 mm inside the outer plate, so nothing sticks out) is held upright by its top end, both
palms flat on the sides of the top plates, the arms hanging in front with the elbows turned 55° out. It hangs between
the legs, 19-23 cm ahead of the shoulders. Paint: quadriceps and glutes bright, as on the base.

App changes (`SampleData.swift`):
- **Stances** "Bodyweight" (the base model, note "Hands clasped in front of the chest") and "Dumbbell" (note "One
  dumbbell held by its top end, arms hanging in front"), both at the base framing (yaw -0.3, zoom 0.659, [0.005,
  0.04, -0.002]): at 382 x 655 the Dumbbell model solves to 0.674 (body) against the base's 0.659, so it fits. The
  Dumbbell stance's setup swaps the hands line for the Dumbbell Sumo Squat's two ("Hold one dumbbell upright by its
  top end with both hands.", "Let it hang at arm's length between your legs."). Cues, ghosts and muscle rows stay the
  exercise's own: the legs and the paint are the same. The ghosts draw the arms from the pose on screen.
- **Pill** "Other leg straight" y 0.16 -> 0.18: on the stance card (581 pt) 0.16 ran under the muscles and key-tips
  buttons. Checked with a copy of `label_space_1023/check_layout.py`, fed by a projector that resolves `_bent` /
  `_straight` the way `BodyFrame.bentSide` does, on both models with the en, vi, es and pt-BR widths: the Dumbbell
  model adds no problem. The base layout keeps the problems it has on today's card: leaders cross when the working leg
  changes side, and in es and pt-BR "Sit deep" sits by the clasped fists at about 5 s.
- **Copy**: the two stance notes are new, in vi, es, pt-BR, ko, ja and zh-Hant (`content.py check`: 7523/7523 in
  each). "Bodyweight", "Dumbbell" and the setup lines were already translated.

No tile: the Exercises tab keeps the Cossack Squat's.

Simulator check (the harness sim, a lab build = repo + harness; the mirror's Exercise3DView reads `HARNESS_STANCE`):
- both stances at 0, 1.67 and 5.67 s (standing, the bottom on each side), in English and Vietnamese: picker labels,
  one-line notes, the five pills clear of the buttons, the dumbbell between the legs inside the frame, Setup 4 / 5 steps;
- the five ghosts on the Dumbbell stance at the bottom (the ghost arms follow the hanging arms);
- the Muscles Worked panel of the Dumbbell stance (the exercise's three rows).

Desktop "NEW" folder, 2026-12-20 16:47 (JOBS "shuffle-1220"): the owner's export of the round's lift 04, version 2
(HIKSEMI `BLENDER/Bai_moi_BucDoiChan_20261218/bai/04`; README_VI.md there, section "Bài 04"), added on his word
("Cho vào app đi, thư mục NEW ngoài desktop"). A new exercise, nothing replaced. Before converting: his 16:47 save
differs from the round's 16:26 build only in the frame on screen (`fingerprint_lite.py`: the rig's per-frame keyed
props and `frame_current` 1 -> 163; f-curves, poses, objects and materials the same), and the export samples frames
1-192 (its 20,609,091 B against 20,609,094 B for the round's own check export of the same build).

| Export | In the app | App model md5, bytes |
|---|---|---|
| lateral_step_shuffle | Lateral Step Shuffle (new, Legs), `Legs/LateralStepShuffle` | 16a160e7, 808,058 |

Copied to `SourceExports/shuffle-1220/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every batch).
The usual chain: convert (1 light off), one_side (nothing unlit), capped diffuse (0 lifted), rebase_shorts, pad
(1 end padded, 0 attributes differ), slim against `AnatomyBodyV2.usdc` (0 missing, 0 extra, 0 different).

The model: sideways hops across the Step-Up's 20 cm step (48 x 70 cm) set lengthwise, one hop every 0.67 s, 12 in
the 8 s loop. One foot on the step 7 cm off its centre line, the other on the floor 9 cm out from the other side
(ankles 0.76 torso lengths apart on the feet, up to 1.06 at the top of the hop); the hips travel 24 cm a hop and rise
7 cm; 0.42 s on the floor foot, 0.29 s on the step foot, 0.25 s in the air, the leading foot landing a frame first.
Step knee 85-92°, floor knee 12-36°, trunk hinged 25-33°, arms swinging in turn (right arm forward while the left
foot is on the step). Paint: quadriceps and glutes bright; hamstrings, calves and adductors dim.

App changes:
- **Exercise** (`SampleData.swift`): "Lateral Step Shuffle", legs, "QUADS + GLUTES", PLYO BOX, intermediate, after
  the Alternating Step-Up Jump. Framing yaw -0.15 (nearly face-on), zoom 0.848, offset [0.012, 0.023, -0.002]:
  `solve_pick.py` at 382/655, body 0.848, all 0.898. The first wiring used -0.7, the three-quarter view of the
  round's review videos, but the step stands lengthwise between the feet and hid the right foot behind it whenever
  that foot was on the floor (viewport shots at -0.7, -0.4 and -0.3 all hid it; -0.15 and 0 showed it). Rows: Quadriceps 0.78 and Gluteus Maximus 0.66 primary; Gastrocnemius 0.36, Soleus 0.32,
  Hamstrings 0.32, Adductors 0.28 secondary (estimates, see the doc comment). Setup 5 steps; the comparison copy is
  the Alternating Step-Up Jump's.
- **Pills** "Flat back" (chest), "Knee over toes" (left knee), "Whole foot on the step" (left toes, the one pill
  below the feet, above the muscle legend), "Soft knees" (right knee), "Light feet" (right foot). Fixed legs rather
  than `_bent` / `_straight`: the step leg changes sides every hop, and leaders that followed it would jump across
  the card in the air. The feet sweep most of the card's width, so the right foot's pill is the short "Light feet"
  (81 pt) beside it: "Land on the forefoot" (146 pt) left no room for a second pill below the feet. Label points are
  written at the spots the 8 pt margins clamp them to. `label_space_1023/check_layout.py` (a copy fed by a projector
  of this model) is clean in en, vi, es, pt-BR, de, fr, it and id widths ("Soft knees" at y 0.50: at 0.58 the
  Vietnamese pill covered its own knee dot); `pills.py check` finds nothing on this lift in any language.
- **Ghosts** (`FaultPoses.swift`): back rounded (`chestDropped(20)`, turned side-on with `.seen(-1.4)`), both knees
  caving (the step knee 0.2 torso lengths, the floor knee 0.1), the step foot landing 13 cm short toward its own side
  (half the shoe over the edge), stiff legs (hips 6 cm higher), heel first (the floor foot's toes up 25°). All gated
  `kicking(0.95, 0.85)`: on from late in the drop through the push-off, off at the top of the hop. Still times in
  `Tools/fault-review/bottoms.json` (0 s; soft 0.5 s, land 0.46 s).
- **Rules**: "step shuffle" joins "jump" in `ExerciseSafety` (impact, knee, lower back, postpartum and postpartum
  impact) and in `ExerciseRotation` (filed with the jumps, `.other`); PLYO BOX already gives the box gear.
- **Copy**: 10 new strings (two pills, three mistakes, five setup lines) in vi, es, pt-BR, ko, ja, zh-Hant, de, fr,
  it and id (`content.py check`: 7533/7533 in each). The name is in `Tools/localization/exercise_names.txt`.
- **Tile** `lib-lateral-step-shuffle` (see `Tools/thumbnails/README.md`).

Simulator check (the harness sim, a lab build = repo + harness ContentView):
- the trainer card at 0, 0.25 and 0.46 s (left foot on the step, the push-off, just before landing), in English and
  Vietnamese: both floor feet in view at -0.15, the five pills clear of the lifter, the buttons and the legend, the
  bottom pill's leader reaching the left toes on the step and on the floor, Setup 5 steps;
- the five ghosts with their mistake banners in Vietnamese and English: the back ghost turns side-on, the knees cave
  face-on, the step foot lands half over the side edge, stiff legs and the heel-first foot show on the landing;
- before the switch to -0.15, viewport shots at -0.7, -0.4, -0.3, -0.15 and 0 (the right floor foot hidden at the
  first three).

Desktop "New" folder, 2026-12-22 (JOBS "new-1222"): the owner's exports of the three Instagram rounds of 20-22
December (HIKSEMI `BLENDER/Bai_moi_IG_20261220`, `…_20261221`, `…_20261221B`; the README_VI.md of each has the sources,
measured angles and paint), added on his word ("Mục NEW ngoài desktop đã có những bài mới cho vào app cho tôi").
19 files, nothing replaced: 18 new exercises (the library goes from 468 to 486 names) and one stance, "Over Barbell" of the new Seated Leg
Raise. All 19 are his current saves (Z-up, frames 1-192 at 24 fps, 231 joints), and none was in the app before.

| Export (saved) | Round · lift | In the app | App model md5, bytes |
|---|---|---|---|
| landmine_kickstand_rdl (12-21 16:04) | 20 · 01 | Landmine Kickstand Romanian Deadlift, `Legs/LandmineKickstandRomanianDeadlift` | 0d914abb, 1,686,458 |
| wall_rdl (12-21 16:06) | 20 · 02 | Wall Romanian Deadlift, `Legs/WallRomanianDeadlift` | 5b33993f, 1,649,011 |
| seated_leg_raise (12-21 18:46) | 20 · 03 | Seated Leg Raise, `Abs/SeatedLegRaise` | d2c31f5d, 2,505,734 |
| seated_leg_raise_over_barbell (12-21 18:48) | 20 · 03B | Seated Leg Raise (Over Barbell), `Abs/SeatedLegRaiseOverBarbell` | 41693ae5, 3,973,388 |
| belt_squat_machine_step_up (12-21 16:09) | 21 · 01 | Belt Squat Machine Step-Up, `Legs/BeltSquatMachineStepUp` | 57ceeb76, 2,495,776 |
| belt_squat_machine_split_squat (12-21 17:29) | 21 · 02 | Belt Squat Machine Split Squat, `Legs/BeltSquatMachineSplitSquat` | dbb2d6ee, 1,984,993 |
| belt_squat_machine_b_stance_rdl (12-21 16:13) | 21 · 03 | Belt Squat Machine B-Stance Romanian Deadlift, `Legs/BeltSquatMachineBStanceRomanianDeadlift` | a7b38224, 1,746,343 |
| belt_squat_machine_calf_raise (12-21 16:14) | 21 · 04 | Belt Squat Machine Calf Raise, `Legs/BeltSquatMachineCalfRaise` | 487a1374, 1,811,288 |
| belt_squat_machine_sumo_squat (12-21 16:16) | 21 · 05 | Belt Squat Machine Sumo Squat, `Legs/BeltSquatMachineSumoSquat` | 43fb4cb7, 1,750,297 |
| bench_supported_single_arm_cable_pulldown (12-21 17:30) | 21 · 06 | Bench-Supported Single-Arm Cable Pulldown, `Back/BenchSupportedSingleArmCablePulldown` | 32386e9d, 2,732,275 |
| landmine_hack_squat (12-21 17:31) | 21 · 07 | Landmine Hack Squat, `Legs/LandmineHackSquat` | 22b653c9, 1,480,672 |
| landmine_romanian_deadlift (12-21 16:22) | 21 · 08 | Landmine Romanian Deadlift, `Legs/LandmineRomanianDeadlift` | 63ced68a, 1,567,570 |
| bench_supported_dumbbell_rdl (12-22 15:01) | 21B · 01 | Bench-Supported Dumbbell Romanian Deadlift, `Legs/BenchSupportedDumbbellRomanianDeadlift` | 6295c579, 1,638,423 |
| bench_supported_dumbbell_hip_abduction (12-22 15:03) | 21B · 02 | Bench-Supported Dumbbell Hip Abduction, `Legs/BenchSupportedDumbbellHipAbduction` | e7088157, 1,556,871 |
| smith_machine_deficit_stiff_leg_deadlift (12-22 15:04) | 21B · 03 | Smith Machine Deficit Stiff-Leg Deadlift, `Legs/SmithMachineDeficitStiffLegDeadlift` | 20970d8d, 1,411,708 |
| smith_machine_deficit_deadlift (12-22 15:05) | 21B · 04 | Smith Machine Deficit Deadlift, `Legs/SmithMachineDeficitDeadlift` | d54d277d, 1,418,467 |
| smith_machine_deficit_sumo_deadlift (12-22 15:06) | 21B · 05 | Smith Machine Deficit Sumo Deadlift, `Legs/SmithMachineDeficitSumoDeadlift` | dea15cab, 1,425,390 |
| floor_seated_rope_lat_pulldown (12-22 10:17) | 21B · 06 | Floor-Seated Rope Lat Pulldown, `Back/FloorSeatedRopeLatPulldown` | 6df55829, 2,720,038 |
| floor_seated_rope_high_row (12-22 10:19) | 21B · 07 | Floor-Seated Rope High Row, `Back/FloorSeatedRopeHighRow` | f3dcf9f1, 2,648,758 |

Copied to `SourceExports/new-1222/` (`_names.tsv`, `textures/`; a symlink to the HIKSEMI SSD, like every batch).
The usual chain plus two steps: convert (1 light off each), one_side (the resting leg or arm unlit on the seven one-sided
lifts), capped diffuse (0 lifted), rebase_shorts, **`shorts/add_crotch_patch.py`** (new, below), pad, slim against
`AnatomyBodyV2.usdc` (0 missing, 0 extra, 0 different on all 19). Then **`shorts/add_lining.py`** (new, below) on the
finished files of 15. `seated_leg_raise_over_barbell` is one 192-frame cycle
(over the bar and back, 8 s), not two 96-frame reps: never cut it at 96.
The cable tower of `bench_supported_single_arm_cable_pulldown` has one height stop hanging 3 cm beside its rail
(`APP_CS_R_HeightStop_09`, a small black disc in the air): it is in `OFF` of `convert_all.py`, and it was taken out of
the finished model as well. Every other machine part of the 19 touches its neighbour (gaps up to 49 mm between a
stop and its rod are the machine's own).

**The crotch patch.** Past about 95 degrees of hip bend the shared shorts are drawn up into the belly and the ends of
the belly muscles show at the groin; the owner saw it on the Smith deficit lifts ("khi xuống sâu quá bị lòi ở háng").
The round's .blend files got 918 more points of cloth that never move against the pelvis. The shorts of an app model
are the shared body's, so the patch goes in as a mesh of its own beside them (`Anatomy_ShortsPatch`, about 30 KB), and
the shared body and every older lift stay as they are. 17 of the 19 carry it; the hip abduction and the rope high row
do not (nothing shows there, and at ~83 degrees of hip bend the patch's own edge would). Exports of patched
.blend files carry the patch inside their shorts, 918 points more than the body's: `rebase_shorts.py` now puts the
body's faces, UVs and contact mask back too, and `add_crotch_patch.py` adds the patch again as its own mesh. Checked:
bare points at the groin per frame before and after (0-3 left, from up to 172 on the floor-seated pulldown), and close-ups of all 17 in the viewer.

**The lining.** With the patch in, the label pictures still showed a spot beside the groin: in a deep hinge or squat, and with the
thighs opened, the upper end of the adductor longus comes through the front of the shorts. `shorts/find_leaks.py` (new) measures it on
the finished models, skinned as the app skins them: 15 of the 19 had spots of up to 291 mm2 from the trainer's own camera, red on the
sumo lifts. The older `bare_groin.py` looks at the middle 10 cm only and had missed them. `shorts/add_lining.py` adds 1,084 points of navy
cloth over just those muscle ends (47 KB a model). After it: none from the trainer's camera on any of the 19, and single rays (7 mm2)
elsewhere; every other prim of the 15 files is unchanged. **The older lifts show the same spots** (the list is in `shorts/README.md`) and
were left as they are.

App changes:
- **Exercises** (`SampleData.swift`): 18 catalogue entries, each beside its siblings, and 18 `modelByExercise` rows. Framings are
  `solve_pick.py` at 382/655 from the side of the working limb, picked on test sheets of three to five yaws at the start and
  the deepest frame: the hinges from the left and a little behind (-1.2 to -1.8), the Smith deficit lifts between the posts of
  the rack (-0.6), the Step-Up from the right (+1.4, the right leg works), the two rope pulls and the pulldown from behind.
  The deck, the wall and the landmine's far end may leave the card, the lifter never does. "Over Barbell" is framed at
  382/581 (the card is shorter with the stance picker and its note).
- **Stance**: Seated Leg Raise gets "Standard" and "Over Barbell". The second has its own coaching
  (`ExerciseStance.coaching`), its own rows (obliques primary) and its own camera; its rep is the whole 8 s clip.
- **Rules by name**: `EquipmentCatalog` (a floor-seated lat pulldown needs a cable tower, not the pulldown station; the seated leg
  raise needs the pulldown station), `ExerciseSafety` (every deficit deadlift is a maximal pull; seated leg raise with the hard
  core lifts and, for the hooked arms, the shoulder rule; the Wall Romanian Deadlift balances on one leg),
  `ExerciseCatalog.isBodyweight` (the seated leg raise only sits on the pulldown machine, its stack stays down, so an empty weight
  reads BW). `MovementPattern` sorts all 18 names right as they are. Replaying old and new rules over all 486 names changes no older lift.
- **Foundations** (`FoundationsCourse.json`, and its source on the SSD: `tools/dem_bai.py`, `chu_cho_app/khoa_nen_tang_chu.json`): 16 lifts
  joined their base moves: hip_hinge +9 (the bench-supported hip abduction as an `alsoLifts`: it holds a flat-backed 45° hinge, like
  Standing Hinge Kickback), squat +2, lunge +2, keo_ngang +1, keo_doc +2 (the card counts 286 exercises). `doi_chieu_app.py` on the
  finished app: 603 models read, 0 open clashes with the lessons' "wrong" figures.
- **Long names**: five of the new names are longer than any before (up to 45 letters; the longest was 37). The trainer's and the
  workout's headers, an exercise's history page, the x-ray page's small line and the narrowest iPad library card cut them off, so
  those titles now shrink to fit (`minimumScaleFactor`; the trainer's and the iPad column's go down to 0.6, the longest name needs 0.64
  on a 375 pt phone; the iPad header's "Add to Today" button keeps its one line); rows elsewhere already wrap. A debug build has one
  more button in the trainer's header, so judge a title with that menu taken out of the lab copy.
- **Coaching** (`SampleData.swift`, 19 blocks, 95 cues of the short kind: pill + mistake). Written from the measured models (leg that works,
  angles, where the machine stands) and checked by a second reader against them; every number in the muscle rows is an estimate placed among the
  shipped siblings, and each block's doc comment says from what. Rows follow the paint, so the calf raise lists no shin muscle although the paint
  dims it (as on the shipped calf raises). The Landmine and the Bench-Supported Romanian Deadlift start and finish leaning 17° / 13° forward,
  because the load hangs in front: their finish pill says "No backward lean", never "Stand tall".
- **Ghosts** (`FaultPoses.swift`): 93 of the 95 cues have one; the two "Pause, lower slowly" cues are tempo, which a still pose cannot show. Still
  times in `Tools/fault-review/bottoms.json` (37 entries). A figure standing on its toes ends at `toe_*` (on the deck): `foot_*.tip` lies
  under the deck there (calf raise, back foot of the split squat). Turned 0.35 or more toward the front, a hinged body lets the light
  wall or the orange inside of the trunk show through under the breastbone and at the belly; the sumo deadlift's knees and feet are
  just as clear at 0.2.
- **Dots**: a cue's white dot follows a joint INSIDE the body and is drawn over everything, so a dot that sits right at the top lies on
  the near arm at the bottom of a hinge (`chest`, `pelvis`), or on the bar. All 95 were measured over the whole rep and in their mistake
  view (the front-most surface at the dot's place, skinned as the app skins it). Seven cues got a joint that stays in sight:
  `support_LatissimusDorsi_L` for a flat back, `thigh_L` for the hips, `patella_L` for the knees, `support_TeresMinor_L` for the ribs. The
  three Smith lifts keep `chest` for "Flat back", like every shipped Smith lift: it lies on the yellow spine when the mistake is open.
- **X-ray**: the three Smith deficit names are in `XRayDemos.deadliftLifts`, so their back and lats cues open the deadlift x-rays.
- **Pills in the mistake view**: there a pill keeps its place on the screen while the lifter is drawn smaller and about 60 pt higher, and the
  "COMMON MISTAKE · …" banner covers the card from about y 0.03 to 0.065 between x 0.12 and 0.76. So a pill above y ~0.09 is hidden just when it
  is needed, and a pill close over the head in the plain view lies on the head there. The first happened on the bench-supported pulldown (its hand
  starts near the top of the card): its camera went back 8 % and down (zoom 1.006 -> 0.93, y 0.099 -> 0.003), its top pills to y 0.13. The
  second shows only in the languages with longer words (Vietnamese "Dây thừng về ngực" lay on the forehead, English did not), so it was
  measured: `USDZViewport` scales the model by 1 - 0.25 x 0.26 about the middle of the card and lifts it by 0.35 x 0.26 of its height; with
  that, take a circle of 10.5 cm around the point 7 cm above the head joint at the fault's turn and still time, and no pill may reach into it
  in any language on the three card sizes. Four pills moved for it (high row "Rope to chest", floor pulldown "Shoulders down", the two
  seated leg raises "Knees straight" and "Torso still"). A pill close over a hand lands on the hand the same way (step-up and split squat
  "Light grip", hack squat "Sit deep"). Look at both views before a pill is final.
- **Pills on small phones**: `pills.py` only says where a language is worse than English. Taken by themselves, 12 pairs of the new pills touched
  each other or the round buttons on a 355 pt phone in some language; seven lifts were laid out again until none did, on the three card sizes
  and in all eleven languages.
- **Tiles**: 18, see `Tools/thumbnails/README.md`; "Over Barbell" has none, like every stance.
- **Words in ten languages**: 142 new strings (names, labels, mistakes, setup steps, rows, comparison). `content.py check`: 7,675 of 7,675, 0
  missing, 0 stale in each. Translated, then read by a second reader against the pictures. Several languages had read the same English
  sentence in different ways, so 21 English sentences were reworded to mean one thing only (`Tools/localization/README.md` has the rule),
  and five more after the last review; the ten tables followed and were read again. Five sentences that older lifts share changed with them
  (seven table entries, the English untouched): Italian "Grip it overhand just outside your thighs…" (a wrong agreement) and "Grip the bar
  overhand just outside your legs…", Chinese "Shrugging the shoulders up…" and "Elbows down", and "Turning back down with the legs only halfway
  up." in German, Korean and Indonesian (plainer words).

Simulator check (the harness sim; `TOUR=1 build.sh` and `Tools/lab/tour/tour.py`, new in this round, walk a list of views in one launch, ~4 s each):
- 154 views in English (40 plain, 95 mistakes, 19 muscle maps) and again 28, 55 and 35 after each change; 135 in Vietnamese and 135 in German
  (40 plain, 95 mistakes); all looked at;
- then seven readers who had not seen the work: the pictures lift by lift, the code, and every text against the models, the lessons and the
  older lifts. After their corrections (labels, dots, five sentences, turned views, the stray height stop) the 44 changed views in Vietnamese,
  German and English, and all 135 in Vietnamese once more on the final build;
- the longest names at 375, 390 and 402 pt in the trainer, the history page, the x-ray page and the workout's exercise page, the Setup drawer
  with its base-move row, and the iPad header in a column of 660, 744 and 820 pt in German, French and Vietnamese (a
  frame of that size on the phone simulator);
- hips of the 15 lined lifts at their worst frame: closed, no edge of the lining or the patch to see. The thin red line in the gap between the two
  halves of the chest and neck is the back muscles seen through the shared body, the same on the shipped deadlifts;
- the library's search pages, the equipment each lift asks for (`EquipmentCatalog` compiled with the real
  list: landmine, belt squat, Smith, dumbbells, bench, cable tower, pulldown station);
- not looked at: a real iPad and a real small phone (pills there are measured, not photographed).

Known, not changed: the glutes do not light up over the shorts on any lift. `USDZViewport.isNearBlack` was written for the black shorts and says no to
the navy ones (0.11 / 0.154 / 0.22) since 2026-11-09, so `ShortsGluteZone` never runs. It shows most on the bench-supported hip abduction, whose only
working muscles are under the cloth. A test that lets navy in (`max < 0.25`, channels within 0.08 of each other) worked in the lab on old and new
lifts; it would change about 176 models and their tiles, so it waits for the owner.

The 58 stretches, 2026-12-23 (JOBS "stretch-1223/"): on the owner's word ("Đưa vào app"), all of `~/Desktop/Gian co`, the owner's exports
of that day: the 30 stretches of 11-28 again, on the repaired female body, and 28 new ones. The moves of the 30 are the ones that were there;
the body is new (shoulder blades and lats with the arm up, back, hips with the knees wide). Sources: HIKSEMI `BLENDER/
Fix_Model_Nu_Vai_Lung_20261222` (30), `BLENDER/Gian_Co_Moi_20261223` (28) and the female MASTER both come from.
- **One body, so all or none.** Every stretch model is a thin file over `Shared/AnatomyBodyFemaleStretch.usdc`; a model made for one body does not
  work on another. The version before is whole in `SourceExports/_app_before_stretch1223/` (30 models, body, textures, tiles, catalog).
- **Chain** (`female/stretch_chain.sh`, one command from export to app model; it gives today's `PigeonPose.usdc` byte for byte): convert_all →
  retex → one_side_tiers → `female/prep.py` → pad_one → strip_blendshapes → `female/weld_normals.py` → slim_one. The body itself came from
  `share_body.py body` on Pigeon Pose. `both_sides_lit.py` after it on the two drills that work the legs in turn (Marching in Place: glutes,
  hamstrings; Reverse Lunge with Overhead Reach: hip flexors, quads, glutes).
- **What `prep.py` is for.** The new rig has 319 joints, 143 of them the .blend's own helpers that move nothing in the app: 176 stay. 22 shapes
  that close the body's seams are fully on in every export: RealityKit draws no shapes, so they are baked in (the corrective shapes that change
  with the pose were turned into bones in the .blend; the ones left over are stripped).
- **Glutes on the shorts.** The female shorts are a textured garment, so a lit glute under them never showed. In the owner's texture layout the left and
  the right side use the same piece of cloth; the shorts and their liner now have a layout of their own (`female/shorts_layout.npz`), his cloth
  re-laid into it, and six pictures, `Shared/FemaleStretchShorts{,Glutes,GlutesR,GlutesDim,GlutesDimR,GlutesDimL}_basecolor.jpg`: plain, or red
  where the stretch works (bright) or helps (dim). `prep.py` picks one from the model's own glute paint: 34 plain, the rest red on one or both
  sides. `female/shorts_bake.py` redraws the six (10 s, the same bytes) and `female/shorts_unwrap.py`
  made the layout: both again if the garment's mesh ever changes. `FemaleShorts_basecolor.jpg` is no longer used and left the app. The male lifts are untouched (see the known `isNearBlack` case).
- **Size**: 58 models 39 MB (30 were 72), body 22.9 MB (30.9), shorts pictures 5.7 MB (1.0): 36 MB less than before with 28 more stretches. The
  gain is the joints, the shapes baked in, and normals written once per point.
- **Checks**: every app model against its export at seven moments, the drawn figure and every prop: 0.0000 mm (`female/same_as_export.py`); the
  figure inside the player's picture over the whole clip (`stretch_frame.py measure`); all 58 in the simulator, and the second side of the 33
  that have one.
- **Views from above.** `ModelFraming.pitch` (radians, 0 everywhere else) tilts the stage toward the camera: 14 poses on the floor are
  shown from 0.08-0.8 above, where a level camera sees only a flank. The mat is nearly black and gets its grey from light that grazes it, so from about
  0.45 up it turns black under a dark figure: Open Book and Lower Trunk Rotation went down to 0.34 and 0.42 for that; Supine Spinal Twist
  stays at 0.8, since only from there both shoulders, the crossed knee and the lit glute are in sight.
- **Framing**: `stretch_frame.py` (rewritten for the new body box, the helpers skipped, pitch). The 30 old stretches keep theirs, but for the
  Butterfly, whose knees are lower and wider now.
- **Turning.** A drag turns the model about the middle of the stage. A pose on the floor lies beside that axis, and 90/90 or the Supine Spinal
  Twist slid half out of the picture on half a turn. `solve` now puts the figure's middle on the axis (`on_axis`: the offset's depth moves, the
  zoom makes up for it, the picture at rest is the same to 1 %); done for the 16 stretches that gained from it. `measure` prints what is left.
- **The player's header**: a name too long for one line ("Reverse Lunge with Overhead Reach") takes two, and a target line that only just
  fits shrinks for its speaker instead of losing its end (`StretchPlayerView.swift`).
