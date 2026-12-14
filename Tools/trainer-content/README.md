# Trainer content generator (2026-09-24)

Authored the Shoulder, Arm and remaining Leg `ExerciseContent` entries in
`GymWorkout/Models/SampleData.swift`.

- `spec.py` — all copy: cue annotations (cueID, label, tracked joint), technique
  cues, activation, stabilisers, comparison copy, glows, optional `overrides`
  (hand-set label rows). Sources are cited in the SampleData section comments.
- `probe.py` — projects rig joints through each exercise's framing at 8 points
  across the clip with the REAL viewport aspect. Since the setup drawer (2026-09-24) the
  trainer viewport is 382×655 (≈0.58); the labels here were laid out at
  382/705, before the drawer. The `model-pipeline` solver assumed 0.74. Run with Blender's Python from
  `Tools/model-pipeline` (it imports `framer`); writes `joints.json`.
- `setup.py` — setup steps for all 60 trainer exercises (the swipe-up drawer).
- `gen.py` — lays labels out (rows 0.14/0.32/0.50/0.68/0.86 by joint height,
  same side as the joint, flip if the pill would cover any tracked dot) and
  writes Swift into `generated.json` per group; paste/replace the block
  between `// MARK: - Shoulder content` and `// MARK: - Home`.
- `framer_rootfix.py` — framer copy that falls back to the default prim when a
  model has no `/root` (the legacy Lunge).

Paths inside the scripts point at a session scratchpad; adjust before reuse.
Always verify label placement with simulator screenshots afterwards.

Legs2 batch (2026-09-24): `spec_legs2.py` holds the 15 exercises added from
`SourceExports/Legs2` (curls, hinges, bridges, kickbacks, abduction, plus the
re-exported Step-Up, Push-Up, Plank). Generate with `spec` swapped for it, e.g.
`python3 -c 'import sys,spec_legs2; sys.modules["spec"]=spec_legs2; exec(open("gen.py").read())'`.
An entry may pass `slots=[...]` to override the label rows — lying/prone
bodies use `FLAT` (0.15–0.87, skipping 0.50) so labels sit above and below
the body. Top rows under ~0.12 collide with the eye button on the right, and
rows past ~0.88 with the muscle legend on the left.

Abs batch (2026-09-24): `spec_abs.py` holds the 11 core exercises from
`SourceExports/Abdoment` (088-099; 095 Plank keeps the existing Plank content).
Its header lists the sources (Escamilla 2006/2010, ACE/SDSU, Youdas 2008/2014,
McGill 1996/2010). "Hip Flexors" and "Quadratus Lumborum" are shown in the
legend but have no `MusclePart`, so recovery ignores them.

Gated batch (2026-09-24): `spec_gated.py` holds Biceps Curl, Squat and Lunge
(re-exported from `SourceExports/3 bai thieu`, which replaced a missing or
mismatched model) plus the new Lunge (Lean). Its header lists what each model
shows and the sources. `probe.py` now takes names after the output path and
merges into that file, e.g. `probe.py joints.json "Squat" "Lunge"`. The lunges
are seen nearly side-on (yaw -1.3); labels are pinned with `overrides`, and
some cues track the far-side joint (`hand_R`, `patella_R`) so leaders don't
cross the body. The generated Swift lives under
`// MARK: - Gated exercises and lean lunge` in SampleData.

Chest batch 101-131 (2026-09-25): `spec_chest3.py` holds the 28 exercises from
`SourceExports/Chest3` (floor, Smith, single-arm, alternating, neutral-grip and
squeeze presses, pullovers, plate-loaded and selectorised machines, cable
presses and flies, landmine press, incline push-up). Its header lists what each
model shows and the sources; glows are placed from the probed pec, delt and
triceps joints. `probe.py` now also projects the pec and lat anchors. Seated
machines and the head-on standing flies pin their labels with `overrides` and
point the shoulder/elbow cues at the far-side joints, which sit in the open
part of the frame. The generated Swift lives under
`// MARK: - Chest batch 101-131` at the end of SampleData.

Batch 133-160 (2026-09-25): `spec_131_160.py` holds the 27 exercises from
`SourceExports/131-160` (push-up and bench variants, pulls from pins, blocks
and the floor, barbell, landmine, one-arm, kettlebell and inverted rows). Its
header lists what each model shows and the sources; glows are placed on the
pecs, lats or hips by the kind of lift. The generated Swift lives under
`// MARK: - Batch 133-160` at the end of SampleData. Dumbbell Bent-Over Row
is a separate model from the older Dumbbell Row (wider hands, straighter
knees, deeper hinge) and is listed as its own exercise.

Batch 161-190 (2026-09-25): `spec_161_190.py` holds the 30 back exercises from
`SourceExports/160-190` (pull-up and chin-up variants, pulldowns, cable and
machine rows, a reverse-grip T-bar row and two pullovers), with the same cue
sets as the Pull-Up, Lat Pulldown and Seated Cable Row. Some sit close to
older entries with different models: Wide-Grip Pull-Up (Pull-Up), Wide-Grip
Lat Pulldown (Lat Pulldown), Close-Grip Seated Cable Row (Seated Cable Row),
Machine Seated Row (Chest-Supported Row Machine). The Dumbbell Pullover Row
model keeps the arms nearly straight, so it is written as a lat pullover.

Batch 191-240 (2026-09-26): 46 exercises from `SourceExports/190-240` —
shoulder presses and raises, rotator-cuff work, rear-delt and upright rows,
shrugs, loaded carries and biceps curls. Written by family on top of
`common_191_240.py` (helpers, `validate()`), one module per family
(`spec_191_240_{bbpress,dbpress,lateral,frontrear,shrugcarry,curls}.py`),
each with a header listing what its models show and the sources, and
`notes_191_240_*.md` mapping the copy's claims to them. `spec_191_240.py`
collects them in library order; `python3 spec_191_240.py` validates all 46.
Each family was drafted by one agent, checked by two independent reviewers
(sources and claims; model fidelity, labels and ghosts) and revised twice.
`gen.py` now writes `MuscleActivation(name:rank:fraction:)`: the HIGH /
MODERATE / LOW word is read off the fraction in the app (>= 0.70 high,
0.40-0.69 moderate). The setup steps were appended to `setup.py`, the Swift
lives under `// MARK: - Batch 191-240 (2026-09-26)` at the end of SampleData,
and `probe.py` gained deltoid, upper-trap and collarbone anchors. The three
carries are logged in seconds (`ExerciseCatalog.timedExercises`).

Legs 300-350 (2026-09-26): 11 exercises from `SourceExports/300-350` — flat,
front-foot-elevated and rear-foot-elevated split squats (barbell, dumbbell,
Smith) and the forward, barbell, Smith reverse and curtsy lunges. Written by
family on top of `common_300_350.py` (`spec_300_350_{splitsquat,lunge}.py`,
headers listing what each model shows and the sources, `notes_300_350_*.md`
mapping claims to sources); `spec_300_350.py` collects them and squeezes the
label rows into 0.16-0.80 like the 191-240 batch. Each family was drafted,
checked by two independent reviewers and revised twice. The split squats keep
the left leg in front; the four lunges switch legs between reps, so their
one-leg cues name `<stem>_front` / `<stem>_back`, which the app resolves every
frame (`Exercise3DView.trackedPoint`) and `probe.py` now writes for the lifts
in its `ALTERNATING` set. `probe.py` also probes `toe_L/R` (skipped on rigs
without them). A dot can also sit halfway down a bone (`thigh_L.mid`,
`shin_L.mid`), with a role too (`thigh_front.mid`). The model briefs came from a leg-motion summary (knee and hip
angles per leg, foot positions and heights, trunk lean, pelvis height every
0.5 s). The Swift lives under `// MARK: - Legs 300-350 (2026-09-26)` at the
end of SampleData; the setup steps were appended to `setup.py`.

Late additions (2026-09-27): Seated Dumbbell Lateral Raise, Cable Rear Delt
Row, Dumbbell Upright Row and Barbell Hip Thrust, written the same way
(`common_0927.py`, `spec_0927_{shoulders,hipthrust}.py`, `notes_0927_*.md`;
`python3 spec_0927.py` validates the four). The Swift lives under
`// MARK: - Late additions (2026-09-27)`; the integration script cuts after the
Legs 300-350 block, so the late block is always pasted after it.

Batch 241-300 (2026-09-27): 15 curls and 11 wrist, finger and grip exercises
from `SourceExports/241-300`, in five families
(`spec_241_300_{preacher,cable,dragspider,wrist,grip}.py` on top of
`common_241_300.py`; `notes_241_300_*.md`; `python3 spec_241_300.py`
validates all 26). `validate()` also runs `part_of()`, a copy of
`MusclePart.init(muscleName:)`, and rejects activation names the app would
drop or file under the wrong group (Adductor Pollicis reads as the leg
adductors, Pronator Teres as the lats); the Swift mapping now also files
finger, digitorum, pollicis and carpi names under the forearms. The four holds
are timed (`ExerciseCatalog.timedExercises`) and the towel hang counts as
bodyweight. The briefs came from the arm summary plus a wrist summary (wrist
bend toward the palm or the back of the hand, palm direction, finger bend);
the skeleton's joint space is the app's Y-up frame with the lifter facing +z.
Each family was drafted, checked by two reviewers (sources, model), revised,
then reviewed again on the app's own screenshots and ghost stills and fixed.
The integration script cuts only inside the content map: the library above it
carries markers with the same prefix. Run it after the legs and late ones.

Exercises 1-150 redone (2026-09-29/30): the user re-did models 1-150 and
mostly re-painted which muscles are lit, so content was realigned with each
model's highlight tiers (bright = PRIMARY, dim = SECONDARY in the legend).
- Nine new exercises from the 1-50 set (Pendlay Row, Dumbbell, Incline
  Dumbbell, Preacher, Cable, Bayesian Cable and Reverse Curls, Wrist Curl,
  Close-Grip Bench Press) were written by family in
  `spec_1_50_{curls,forearm,compound}.py` on `common_1_50.py`
  (`notes_1_50_*.md` map claims to sources; `python3 preview_1_50.py
  <family>` validates and prints the label layout; `briefs_1_50/` holds the
  arm/upper-body motion briefs from `briefs_1_50/brief_arms.py`). Each family
  was drafted, checked by a sources reviewer and a model reviewer, revised,
  re-checked, then fixed again from the app's own screenshots and ghost
  stills. `integrate_1_50.py <scratch>` adds their setup steps, content map
  entries and Swift (`// MARK: - Exercises 1-50 redone (2026-09-29)`) and the
  fault ghosts (`// MARK: Exercises 1-50 redo`); the library rows and model
  map went in with the models.
- The 75 replaced exercises were edited in place in SampleData.swift (and
  setup.py where generated): activation ranks, stabilisers and glows moved to
  the new tiers, setup/cue copy fixed where the new model does something
  else, and labels relaid where a reframe or the new motion put pills on the
  lifter. House decisions: rows list Middle Trapezius, Posterior Deltoid and
  Rhomboids as primary with the rotator cuff in the stabilisers (the legend is
  one line), a dim-lit muscle that was only a stabiliser becomes a sourced
  LOW/MODERATE secondary row. The generated families these came from
  (spec.py, spec_legs2.py, spec_chest3.py, spec_131_160.py, spec_abs.py,
  spec_legs30_press.py …) were NOT updated, so regenerating them would undo
  those edits — edit SampleData.swift directly for these exercises, or bring
  the spec files up to date first.
- `probe.py` now carries the chest/back/leg exercises whose content predates
  it, with their current framings (Step-Up's stale entry fixed).

Exercises 151-190 and gated redone (2026-09-30): the last 37 re-exports of
the `1-100 🟢` folder. Biceps Curl came back identical; the other 36 were
realigned in SampleData.swift (and setup.py) the same way as 1-150, from the
new highlight tiers:
- Rows (Meadows, Landmine, Dumbbell Bent-Over, Renegade, Kettlebell, Gorilla,
  Reverse-Grip T-Bar, the seven cable rows and three machine rows): Middle
  Trapezius, Posterior Deltoid and Rhomboids primary, lats and biceps
  secondary, rotator cuff with the stabilisers (neutral-grip fractions from
  Vasconcelos et al. 2023). The High Cable Row keeps the lats primary too (they
  stay bright), and its face-pull copy was rewritten: the model rows neutral
  handles from high pulleys down to the lower chest.
- Pull-ups and pulldowns (lats alone bright, trapezius dim): the lats stay the
  only primary; the dim trapezius leaves the stabilisers as a "Trapezius"
  secondary row, or is already named by an existing Middle Trapezius row. The
  Wide-Grip Lat Pulldown's copy no longer asks for straight arms at the top
  (the model stops at 149°).
- Pullovers: the bright rear delts stay a LOW secondary on the EMG, as on the
  Dumbbell and Barbell Pullover.
- Lunge / Lunge (Lean): nothing to change beyond what was flagged.
spec_131_160.py, spec_161_190.py and spec_gated.py were NOT updated.

Redone 190-280 folder (2026-09-30): 21 replaced models were realigned in
SampleData.swift / setup.py the same way (activation from the new tiers,
presses relaid for their new arm paths and framings, the rear-delt rows'
now-bright cuff kept in the stabilisers). The new Machine Preacher Curl was
written as family `machinecurl` on `common_1_50.py`: `spec_280.py`,
`spec_280_machinecurl.py`, `notes_280_machinecurl.md`, `preview_280.py
machinecurl`; `integrate_280.py <scratch>` writes its setup steps, content
map entry, Swift block and fault ghosts between its own BEGIN/END markers,
so it can be re-run after any family edit. The spec_191_240_* and
spec_241_300_* families were not updated.

Back Extension rewritten (2026-10-01): the model is the lower-back variant
(pelvis resting on the pad at the hip bones, the spine curling down over the
pad edge and uncurling to a straight line; erector spinae the only bright
muscle), but the copy taught the flat-back hip hinge for the glutes and
hamstrings. SampleData.swift (`backExtensionContent`) and setup.py were
rewritten for the spinal curl (sources in the code comment: da Silva et al.
2009, Schoenfeld et al. 2017, Mayer et al. 1999/2002, Andersen et al. 2021),
labels relaid for its new behind-left framing (-1.9), and the "hips" ghost
now draws the flat-back hinge as the mistake. The spec file it was
generated from was not updated.

351-400 folder (2026-10-01): 27 new hamstring, glute and hip exercises, in
four families (`spec_400_{rdl,hinge,legcurl,hip}.py` on `common_1_50.py`;
`notes_400_*.md`; `python3 spec_400.py` validates all 27, `preview_400.py
<family>` prints the label layout). Each family was drafted, checked by a
sources reviewer and a model reviewer, revised and re-checked, then fixed
again from the app's own screenshots. `integrate_400.py <scratch>` writes the
setup steps, content map entries, Swift (`// MARK: - 351-400 (2026-09-30)`)
and fault ghosts between its own BEGIN/END markers and can be re-run. The
library rows and model map went in with the models; `ExerciseRotation`'s
movement patterns now file the Nordic/sliding curls and the glute-ham raise
as leg curls, frog pumps as bridges and the clamshell with the glute
isolation lifts, and `ExerciseCatalog.isBodyweight` counts the SWISS BALL,
SLIDERS and BAND lifts as bodyweight.

401-500 folder (2026-10-04): 30 new exercises (the folder's exports from 106 on
that were not in the app), in six families on `common_1_50.py`:
`spec_500_{chest,hammer,curls,calfstand,calfseat,hip}.py`, `notes_500_*.md`;
`python3 spec_500.py [family]` validates, `preview_500.py <family>` prints the
label layout. Each family was drafted by one agent, then checked by an
independent reviewer (every source re-opened; copy, labels and ghosts against
the model and the app's own screenshots) who fixed what they found.
`integrate_500.py <scratch> [--only/--skip <family>]` writes the setup steps,
content-map entries, Swift (`// MARK: - 401-500 (2026-10-04)`) and fault
ghosts between its own BEGIN/END markers; it edits the copy of the project it
sits in, so a mirror's copy integrates into the mirror (that is how families
were built and shot one at a time). The library rows and model map went in
with the models. House decisions:
- Activation follows the paint (bright = primary). Where the paint and the
  literature disagree it is said in the code and notes: the four seated calf
  raises light the gastrocnemius bright, so it is a primary row at 0.40 (the
  lowest moderate value) under the soleus's 0.86, and the copy never says the
  gastrocnemius works hard with the knee bent. No EMG exists for any of the 30
  as the models do them; every fraction is a judgement call anchored on the
  library's nearest lift.
- Copy follows the model where coaching differs: the rope hammer curl starts
  each rep 28° short of straight, the cross-body hammer curl alternates (left
  arm 0-4 s) and finishes on the midline, the decline push-up stops 18 cm off
  the floor, five of the standing and all six seated calf raises sink the heels
  below their support.
- The 21s run 44 s (7 bottom-half reps, 7 top-half, 7 full); their fault
  stills are given in seconds. The Wrist Roller winds with palms-down wrist
  flexion (ExRx's Cable Roller Wrist Flexion), so its library row is FOREARM
  FLEXORS.
- Cues with no ghost (tempo, the Zottman and wrist-roller forearm turns, where
  a plate hangs or the palms sit) fall back to the red ring.
`ExerciseRotation`'s movement patterns gained `calfRaise` (matched before
squats and presses, so the leg-press, hack-squat and Smith calf raises and the
calf press stay calf work; the library's Leg Press Calf Raise had been filed as
a squat) and file the 21s and the wrist roller as curls.
Open points the reviewers left: the library's Single-Leg, Leg Press and Smith
Machine Calf Raises paint the soleus bright but list it as secondary; the
one-line legend truncates three- and four-primary rows; in mistake views the
lifted model's head can sit behind the "COMMON MISTAKE" chip.

Second round, 415-444 (2026-10-04/05): 30 more exercises in six families on
the same files (`spec_500_{calfmore,tibialis,situp,crunch,cablecrunch,
stability}.py`, `notes_500_*.md`; `spec_500.py` now lists 12 families and
validates all 60). Each family went through a Workflow pipeline: an author
(measure the model, read sources, draft, two or more lab rounds), an
independent reviewer (every source re-opened, model fidelity, every lab
image) and a skeptic that tried to refute every factual claim and number
against its source and the rig and softened or cut what failed (96-190
claims checked per family; each notes file has Review and Verification
sections). Shared changes for this round:
- `part_of()` (and `MusclePart.init(muscleName:)` in the app) file tibialis,
  fibularis and peroneus under the calves, the lower leg; `BodyMap` lights
  tibialis posterior and the fibularis on the calves and tibialis anterior on
  the shin. `validate()` accepts the library's legend-only names ("Hip
  Flexors", painted on the rig's Sartorius mesh, and "Serratus Anterior") and
  rejects shin toe-extensor names the app would file under the forearms.
- Movement patterns gained `tibialisRaise` and `coreStability` (dead bug, bird
  dog, hollow body rock); sit-ups and V-ups count as crunches, plantar flexion
  as a calf raise, the walk on toes as a carry, the hollow body hold as a hold.
  Calf Raise Hold, Farmer's Walk on Toes and Hollow Body Hold are timed.
House decisions and open points:
- The tibialis models paint tibialis posterior and fibularis longus bright
  next to tibialis anterior. Both are plantar flexors and do not lift the
  toes, so they stay LOW secondary rows (the one break of bright = primary,
  explained in the code and notes); the paint could be revisited in Blender.
- The Toe Touch Crunch's thighs sit about 10° past vertical, which ACE warns
  against; the copy says "about straight up". A builder fix would match it.
- These rigs read a flat foot under a vertical shin as an ankle angle of
  about 112°, not the ~109° round 1 used; only round 1's notes quote angles
  from it, no copy does.
- Optional follow-ups the families named: probe `_bent/_straight` points for
  the bicycle and cross-body crunches, dead bug and bird dog (their labels
  track fixed left-side joints and are worded to fit); a legend backing where
  it sits over grey equipment (Elevated Calf Raise step).

Third round, 445-474 (2026-10-05): 30 more in eight families
(`spec_500_{legraise,plankdyn,plankhold,sidebend,twist,antiext,carrymarch,
thruster}.py`; `spec_500.py` validates all 90), through the same
author / reviewer / skeptic Workflow (84-212 claims checked per family). The
lab scripts and agent brief now live in `Tools/lab/` (the scratchpad copies
were lost between rounds). Shared changes:
- `validate()` requires at least one primary row the app counts, so no
  exercise is left in no muscle group; `part_of()` files Quadratus Lumborum
  under the lower back, as the app does.
- Movement patterns: leg and knee raises, toe-to-bar and the kicks are leg
  raises; side bends, cable and landmine rotations file with the twists and
  chops; the body saw with the rollouts; the bear crawl and carry marches
  with the carries; thrusters and the clean and press are a new
  `olympicLift`; mountain climbers, shoulder taps, knee-to-elbows and the
  side plank hip lift are `coreStability` (moving drills, not holds), the
  plank hip dip a trunk rotation. The RKC, weighted and Copenhagen planks,
  both carry marches and the bear crawl are timed.
House decisions and open points:
- Farmer Carry March: the model paints only the hip flexors bright (a
  legend-only name), so Forearms leads as a deliberate, documented exception
  to bright = primary.
- Model details the copy follows and the builder may want to fix: the
  Toe-to-Bar stops 2.3 cm short of the bar; the Scissor Kick's legs stack
  rather than cross; the landmine rotations pivot the same-side heel; the
  dumbbell and kettlebell thrusters' knees cave 13-22° at the bottom and all
  three thrusters stop 15-20° above parallel; the shoulder tap's balance
  sits outside its support base; the RKC plank shows no visible pelvic tilt;
  the mountain climber's front foot never lands.
- Optional: probe `_bent/_straight` (or `_front/_back`) points for the kicks,
  climbers, marches and twists so their labels follow the working side.

Desktop "1-100" folder (2026-10-10): 34 replaced models (see the
model-pipeline README). Their content was edited in place in SampleData.swift
(setup.py and the spec files for the two setup changes), following the paint
where it changed (owner's call, 2026-10-01: the list follows the model): the
rear delts as a low secondary on the Skull Crusher and Dumbbell Overhead
Triceps Extension; the soleus primary on the Standing Calf Raise and the
gastrocnemius primary on the Seated Calf Raise (the new rig lights the calves
as one group; the seated raise keeps the gastrocnemius' 0.30 fraction); all
three glutes primary on the Hip Abduction Machine (Lean), which took the
folder's 081 export (Gluteus Minimus added; the upright machine kept its
model and content);
Trapezius and Forearms secondary on the Step-Up (it carries dumbbells),
Abdominals secondary on the Barbell Hip Thrust, the front delts, biceps and
triceps on the Landmine Squat, and the front and rear delts, triceps and
biceps on the Cable Wood Chop (low; "shoulders" left the stabilisers). The
Heel-Elevated Squat's setup now leads with the slant board the model stands
on, and the Curtsy Lunge's no longer says elbows out. Labels were relaid
where the new motion put pills on the lifter: the Cable Wood Chop's hips and
brace pills moved left and its pivot dot to the left foot (the one that
turns), and the Heel-Elevated Squat's bar pill moved left of the head. Left
as they were: the
erectors newly lit on the Back, Pause, Safety Bar and Heel-Elevated Squats
(already secondary rows) and the hamstrings on the Single-Leg Glute Bridge.
The Barbell Sumo Squat's erectors came back bright, while the Back, Pause,
Safety Bar and Heel-Elevated Squats light them dim and the other squats not
at all; the owner re-exported it with them dim (2026-10-10), which its
Erector Spinae secondary row already matches. The spec files these exercises were generated
from (spec.py, spec_legs2.py, spec_abs.py, spec_legs30_calf.py,
spec_legs30_barbell.py) were NOT updated for the activation changes, so
regenerating them would undo these edits.

The five formerly red-named replacements (Assisted Dip, Bulgarian Split
Squat, Smith Machine Squat, Romanian and Dumbbell Romanian Deadlift) were
revised through a Workflow: one reviser per exercise proposed exact edits
from the old/new stills, trainer shots and ghosts, and two checkers verified
each set (one per lens: true to the model; house rules and syntax). Applied:
the Assisted Dip's chest and front delts primary (now painted bright), its
elbow copy and label for elbows kept over the hands (~10 cm outside the
shoulders, no longer tucked), its torso pill moved off the hips; the
Bulgarian Split Squat's Forearms row dropped (no longer painted), torso copy
for its 10-20° lean, depth pill moved off the back knee; the Smith Machine
Squat's labels relaid off the new bar and copy for the new rack's fixed bar
path; both RDLs rewritten for knees that bend from 20° to 42° as the hips go
back and hold there (the owner's fix), so the knee cue teaches that bend and
the mistake is now locked knees, the barbell RDL's bar copy no longer claims
contact with the legs, and the dumbbell RDL's hips pill moved off the arm.
Not changed, for the owner: bright glutes listed as secondary on the
Bulgarian Split Squat and Smith Machine Squat (the paint did not change, as
on the other squats); the dumbbell RDL's path label (31 characters) still
sits on the forearm, as before the re-export.

The folder's five new exercises (Single-Leg Extension, Smith Machine Front
Squat, Dumbbell Lateral Step-Up, Barbell Step-Up, Hip Adduction Machine) are
one family, `spec_1010_legs.py` on `common_1_50.py`, listed by
`spec_1010.py` (`python3 spec_1010.py legs` validates, `preview_1010.py legs`
prints the layout), with `notes_1010_legs.md` (claims to sources, and the
reviewer's claim-by-claim `## Review`). It was drafted by one agent from
`briefs_1010/` (written by `briefs_legs30/brief.py`) and the lab
(`Tools/lab/family_1010.sh`), then an independent reviewer re-opened all 55
claims and re-measured the models, softened what the sources do not say and
fixed copy, four labels (on three exercises) and two ghosts. `integrate_1010.py <scratch>`
writes the setup steps, content-map entries, Swift (`// MARK: - Desktop
1-100 (2026-10-10)`) and fault ghosts between its own BEGIN/END markers.
House decisions: the other three quad lifts list the quadriceps and the
glutes primary, as painted (the medius and minimus covered by the Gluteus
Maximus row or named among the stabilisers); the Single-Leg Extension's
first export painted the glutes bright, kept as a LOW secondary (0.10) until
the owner re-exported it with them unlit the same evening, so it now lists
the quadriceps alone; `part_of()` drops "Gracilis", so the
adduction machine lists Adductors primary with the gracilis among the
stabilisers. The copy follows the models where they differ from coaching:
no model locks the knees out at the top (168° on the extension, 137-150° on
the step-ups, 163° on the squat), and on both step-ups the trailing foot
hovers ~2.6 cm over the box at the top.

The female model's lifts (2026-10-10): Hack Squat (Stances), Pendulum Squat
(Stances) and Cable Step-Down are family `female` in `spec_1010.py`
(`spec_1010_female.py`, `notes_1010_female.md`), written by one agent and
reviewed by another in a Workflow, integrated with `integrate_1010.py`. A
stance set is one exercise: its labels, cues, ghosts and the activation
recovery counts are written for the standard stance and checked against all
five; the trainer's stance picker (`SampleData.stancesByExercise`, shown by
`Exercise3DView`) swaps the model and shows each stance's own note and
muscle list, which follow that stance's paint. A third agent measured the
ten stance models for those: the high placements light the glutes and the
low ones the quads (supported: ExRx; Da Silva 2008 on the leg press); the
owner's "wide = inner quads, narrow = outer quads" is not (McCaw 1999, Paoli
2009), so those notes only say what the model lights. The Ab Wheel Rollout's
content was revised for its female model (rounded back, hips above the
knee-to-shoulder line, 93 cm roll-out; obliques, lats, triceps and rear
delts as secondary rows) through a reviser and two checkers. Open: the Cable
Step-Down's model is a standing cable kickback from a knee drive (nothing
steps down), so its name may want changing; its library row now says
GLUTEUS MAXIMUS, as painted. The stance sets' legends sit over the dark
machine base.

Renamed the same evening (owner's call): Cable Step-Down is now Cable
Knee-Drive Kickback, since its model drives the knee up and kicks the leg
back and nothing steps down (the export was named Cable_Step_Downs). The
resource stays `CableStepDown`; the library row, content, ghosts, still
times, thumbnail (`lib-cable-knee-drive-kickback`) and tool files use the
new name, and the movement pattern files it with the glute kickbacks.

Desktop "100-200" folder, part 1 (2026-10-11): 46 replaced models with
unchanged body motion (see the model-pipeline README). Their content was
edited in place in SampleData.swift where the paint changed, the ranks
following the paint and the fractions left where the EMG put them (a
primary at 0.40-0.56 and a secondary at 0.85-0.88 both have precedent):
the triceps and front delt primary on the Single-Arm Dumbbell Bench Press
and Single-Arm Cable Chest Press, the triceps primary on the Decline Cable
Press, the front delt primary on the Single-Arm Cable Fly with the biceps
(now dim) moved from the stabilisers to a LOW 0.24 secondary row as on the
other cable flies, the side delt primary (MODERATE 0.50, a judgement call)
on the Landmine Shoulder Press and Half-Kneeling Landmine Press, and on the
Single-Arm Dumbbell Shoulder Press the triceps primary beside both delts
(its first export painted the front delt dim, a slip the owner confirmed;
it was re-painted bright and re-exported the same day, with the two cable
shoulder presses, from the drive's `Fix_FrontDelt_20261011`). The
three preacher curls whose brachialis went from bright to dim and the
Cable Y-Raise and Lu Raise whose trapezius went to dim already listed them
as secondary rows. An independent review (one reviewer per dimension, a
skeptic on every finding) also brought the Single-Arm Lat Pulldown in line
with its family: its trapezius, dim since the 2026-09-30 model, leaves the
stabilisers as a Trapezius secondary row (0.46), as on the Wide-Grip,
Kneeling and Iso-Lateral pulldowns; that realign had been missed. No copy
changed: the 26 models in new equipment keep its layout (the lifters still
face away from the cable stacks on the presses and side-on on the one-arm
fly, the decline bench has leg rollers, the Smith has hooks, the adjustable
bench sits at 30-33° on the incline lifts), and every cue still reads.
Left for the owner (paint unchanged, so not part of this round): the dim
trapezius and rhomboids on both landmine presses and the dim front delt on
the Cable Y-Raise and Lu Raise have no row; the Y-Raise's bright front delt
has none either; the Chest-Supported Lateral Raise lists its bright rear
delt as secondary, and the curls their bright brachialis (a family-wide
convention); the Smith Machine Decline Press's setup says about 15°
head-down where its bench is set to 12° (`Decline_Angle`), as before.

Desktop "100-200" folder, part 2 (2026-10-11): the 27 models whose motion
changed with their new machines, plus the Inverted Row and Single-Arm Lat
Pulldown stance sets, were revised through a Workflow: one reviser per
family (chest machines; dips and the machine pull-up; pulldowns; lever
pulldowns and the machine pullover; cable rows; machine rows and the
Inverted Row; shoulder presses) worked from `$LAB/r1011/REVISER_BRIEF.md`
(old and new motion briefs, paint, the owner's fix notes on the drive,
viewport stills and the trainer and ghost shots at the final framings) and
proposed exact edits; one checker per family re-measured, corrected and
type-checked them (192 edits, none rejected outright, several corrected).
Edited in place in SampleData.swift, FaultPoses.swift (new pieces prefixed
`r1011`), bottoms.json and setup.py. Highlights:
- Chest machines: handles, foot platforms and the torso reclined on the pad
  as the new machines show (palms-in upright handles on N29, angled handles
  on N28, the deep start on the wide press); the Decline press relaid for
  its front view, with its press-path and arched-back ghosts turned (-0.6,
  -1.0) so depth reads; `r1011HandlesHigh` for the seat-too-low mistakes.
- Dips: the rounded upper back and 35->50° lean described as the model's
  form (no benefit claimed), the top almost straight (166°), the triceps a
  secondary row (painted dim now), a new `r1011DipShruggedRise` ghost.
  Machine Pull-Up: the kneeling pad machine, kipping off the pad as the
  body mistake.
- Pulldowns: 169/170 teach the ~30° lean and the bar to the upper chest
  (Buonsenso et al. 2025); the Rope's trapezius (dim now) joins as a
  secondary row; the V-bar's angled grips. Lever pulldowns: the shortened
  levers' path, the bar-path ghost window fixed. Machine Pullover: the bar
  to the stomach.
- Cable rows: torso upright and still (the models keep it at 0°), the
  Single-Arm Cable Row's biceps primary (bright now), the Low Cable Row's
  underhand bar to the belly (Vasconcelos et al. 2023's supinated set).
- Machine rows: the three on the plate-loaded iso-lateral machine with the
  library's neutral-grip fractions; 187's reach-then-row and its free hand
  on the new bar in front of the chest pad.
- Shoulder presses: the Seated Dumbbell Press on its tall back pad; the
  cable presses rewritten for the new station (hip-height pulleys 2.4 m
  apart pull the handles out to the sides), with the front delt primary
  after the owner's re-paint.
- Stance sets (`stancesByExercise`): Inverted Row "Low Bar" (default,
  75 cm) and "High Bar" (1.08 m), the content rewritten for the Smith low
  bar; Single-Arm Lat Pulldown "Upright" and "Side Lean". Each stance has its
  note and the list its model's paint gives.
The checkers' questions for the owner (model choices such as the dips'
rounded back, the Low Cable Row's underhand grip and name, 176's single
rep then hold, the pulldowns' differing leans) are listed in the session
report. The Concentration Curl (237, new) is family `curl` of
`spec_1011.py` (`spec_1011_curl.py`, `notes_1011_curl.md` with the
reviewer's `## Review`), drafted by one agent and reviewed by another, and
integrated with `integrate_1011.py` (`// MARK: - Desktop 100-200
(2026-10-11)`); its biceps 0.92 rests on one sponsored study (ACE 2014).
The same inspection moved or shortened pills that sat on the lifter, a
moving lever or the banner in the trainer or mistake views (pulldown grip
and bar labels, the lever pulldowns' "Shoulder-width", the Machine
Pull-Up's "Wide grip" and "No shrug", the dips' and rows' elbow pills, the
Seated Dumbbell Press and cable shoulder press pills), retitled the Rope
and V-Bar bar-path cues for their handles, and gave the Seated Dumbbell
Press (zoom 0.755) and the Single-Arm Cable Shoulder Press (0.72, offset
y -0.08) a little headroom so the lockout dumbbells and handle clear the
mistake banner; `probe.py` carries both framings.

Desktop "300-400" folder (2026-10-12): 26 replaced legs (see the
model-pipeline README) and twelve new exercises. Where the paint changed the
lists were edited in place, the ranks following the paint and the fractions
left where the EMG put them: the three split squats whose glutes went from dim
to bright (Barbell Bulgarian, Smith Machine Bulgarian, Rear-Foot-Elevated)
list the Gluteus Maximus primary, the medius keeping its secondary row as on
the Single-Leg Glute Bridge; the Single-Leg Romanian Deadlift's newly dim
quadriceps are a Quadriceps row at 0.25 (an estimate: the Romanian
Deadlift's 0.36 scaled as this lift's hamstrings are, 0.62/0.88); the
Dumbbell Deadlift's newly bright quadriceps are primary at 0.70 (an
estimate under the Trap Bar Deadlift's 0.78; Camara et al. 2016 for the
direction) and its newly dim forearms a Forearms row at 0.45, out of the
stabilisers. Then two revisers (hinges and hamstring curls; split squats,
lunges and hip work) worked from `$LAB/r1012/REVISER_BRIEF.md` (old and new
motion briefs, paint, viewport stills and the trainer and ghost shots at the
final framings) and proposed exact edits, 63 in all, applied by the
coordinator and checked on new trainer and ghost shots. Highlights:
- The Smith, Kettlebell, Cable and B-Stance RDLs now bend the knees from
  about 19° to 41° as the hips go back 21-30 cm: the hinge intros and knee
  cues say so. The Kettlebell RDL's bell reaches the lower shins; the Cable
  RDL stands ~60 cm from the M29's low pulley (stance copy and setup), and
  its stance ghost is the new `r1012revACloserToPulley` (18 cm; the old
  34 cm put the ghost's hands on the pulley).
- Re-framed lifts: the Smith Machine Good Morning's labels relaid for its
  view from behind-left and its ghosts unturned; the Smith RDL's back label
  points at the neck; the Cable Standing Leg Curl relaid for -2.1 (the app
  draws it ~0.06 left of `probe.py`'s projection, so its labels were laid on
  the app's positions), its hands on the station's upright; the Smith split
  squats' ghosts unturned (turned, the M30's near upright crossed the
  trunk) and the reverse lunge's feet pill moved off the plate.
- The lunges keep lowering through the landing: the step cue says to let
  the foot settle as you sink, and their bottoms moved to 2.08 s.
- Dumbbell Hip Thrust on the taller flat bench: the edge sits just below
  the shoulder blades (Healthline), setup on a flat bench.
- Cable Hip Adduction faces into the M29 station: its torso and leg ghosts
  are seen from -1.4 (the columns hid them), the hand pill moved, the setup
  stands side-on to the low pulley.
- Banded Hip Abduction: the hands now rest on the thighs and the band sits
  at the knees, so the copy follows (the old band mistake is now the model's
  placement, and the new hands mistake, pushing the thighs apart, is a force,
  so its ghost was dropped for the red ring). Its export put the SkelRoot on
  /root (the band is skinned to the rig), which the conversion had dropped;
  it was re-converted (see the model-pipeline README).
- Glows moved to the re-probed joints where the motion or framing changed.
Questions for the owner, from the revisers: the new GHD's pad sits under
the knees (the copy still teaches the knees just behind the pad); is the
RDLs' deeper knee bend intended; the Kettlebell RDL's lower bell; the Cable
RDL's 63 cm from the pulley with the stack 3 cm clear; the Cable Standing
Leg Curl's pulley in front of the midline; the Smith RDL's carriage resting
on the safety stops at the bottom; the Banded Hip Abduction's band over the
kneecaps and hands on the thighs; the Dumbbell Hip Thrust's knees at 100° at
the top; the Cable Hip Adduction facing into the station. The owner
confirmed all of these, and the new families' model points below, as
intended (2026-10-12), so the copy keeps following the models; the
Glute-Ham Raise's pad cue, label, setup and comparison were then rewritten
for the model's setting (the kneecaps and tops of the shins on the pad, the
lab studies' higher setting named as the alternative if the pad presses on
the kneecaps), its mistake now a footplate set so close that the pad sits
under the shins (the existing ghost already draws the lifter ~9 cm
forward). The spec files
these exercises were generated from (spec_300_350_*, spec_400_*,
spec_500_hip.py) were NOT updated, so regenerating them would undo these
edits.
The folder's twelve new exercises are three families in `spec_1012.py`
(`spec_1012_{thrust,hipext,kb}.py` on `common_1_50.py`, `notes_1012_*.md`
with each reviewer's `## Review`): `python3 spec_1012.py [family]` validates,
`preview_1012.py <family>` prints the layout, `integrate_1012.py <scratch>`
writes the setup steps, content-map entries, Swift (`// MARK: - Desktop
300-400 (2026-10-12)`) and fault ghosts between its own BEGIN/END markers
(it also pastes the replaced models' reviser pieces,
`faults_1012_rev*.swift.txt`). Each family was drafted by one agent from
`briefs_1012/` and the lab (`Tools/lab/family_1012.sh`, two to four shoot
rounds), then an independent reviewer re-opened every source, re-measured
the models and the ghosts and fixed what it found. House decisions:
- Hip thrusts: the Smith, machine and B-stance thrusts take the Dumbbell
  Hip Thrust's rows (Gluteus Maximus 0.90 and Quadriceps 0.55 primary, as
  painted; hamstrings and erector spinae 0.45 secondary; the medius and
  minimus among the stabilisers). The Single-Leg Hip Thrust also lists Hip
  Flexors primary at 0.40 (painted bright on the raised leg; legend-only)
  and the hamstrings at 0.50 (Sorensen et al. 2021). The B-stance's right
  foot is a helper on its heel that steadies and assists a little. New
  ghost `r1012thrustHipsShort`: the library's `hipsShortOfLockout` turned
  the elbows' bend plane on these rigs (it does so on the Dumbbell and
  Barbell Hip Thrusts too; left as it was).
- Hip extensions: the Cable Pull-Through's fractions scale the library
  RDL's by Dicus et al. 2023 (gluteus maximus 0.70 primary; hamstrings 0.60
  and erector spinae 0.34 secondary); the Reverse Hyperextension (0.86
  glutes primary, 0.90 hamstrings secondary as painted, Dicus 2023) and the
  45-Degree Hip Extension (0.76 glutes primary, 0.90 hamstrings secondary,
  Andersen et al. 2021) keep the bright/dim paint even where the EMG puts
  the hamstrings higher; the Single-Leg Back Extension lists hamstrings
  0.92 and glutes 0.84 primary (painted bright; Schellenberg et al. 2017);
  the Standing Cable Hip Extension lists the glutes at 0.84 like the cable
  kickbacks and its faint hamstrings as a LOW 0.36 row.
- Kettlebell lifts: the swing's gluteus maximus 0.80 and hamstrings 0.76
  primary (McGill and Marshall 2012, Van Gelder et al. 2015, Zebis et al.
  2013); the sumo kettlebell deadlift's glutes, quadriceps and hamstrings
  primary (0.76, 0.74, 0.56) and the kettlebell deadlift's glutes and
  hamstrings (0.74, 0.66) are judgement calls anchored on the library's
  deadlifts, as no kettlebell deadlift EMG exists.
- Copy follows the models where coaching differs: the standing cable hip
  extension's knee bends as the foot passes under the body; the single-leg
  back extension's free leg is bent and held ~22 cm above the roller; both
  back-extension benches fold 65-72° at the hips with a rigid spine; the
  swing loops from the bottom (the setup describes the start and finish);
  the kettlebell deadlift's knees bend to 104°.
- `fault_times.py` files the hip extensions and the swing as presses, so
  their moments are given in seconds.
Open points for the owner (models): the Reverse Hyperextension's torso pad
is short (the hips are 18 cm past it, the belly floats); the Standing Cable
Hip Extension paints the hamstrings only faint; both kettlebell deadlifts
hold the arms 27-28° forward at lockout; the Machine Hip Thrust carries one
plate on a right-side horn; the mistake banner can run under the record
button with a long cue title (a shared fix in the banner). The library rows
and model map went in with the models; `ExerciseRotation` files the
pull-through, reverse hyper, 45-degree hip extension and swing as hinges
and the standing cable hip extension as glute isolation. The library now
has 438 exercises.

Back-bar grip and shoulder-blade cue (2026-10-20): the owner asked for a
callout on the hands and shoulder blades on every back-loaded barbell lift,
opening the x-ray back-bar set-up demo (`XRayDemos.backBarSetup`, model
`Legs/XRayBackBarSetup.usdc`). The 13 lifts whose `bar` callout puts the bar
on the upper back (Back, Box, Pause, Barbell Sumo and Heel-Elevated Squat;
barbell and Smith Split and Bulgarian Split Squat; Good Morning, Seated and
Smith Good Morning; Barbell Step-Up) got a sixth cue, `shelf` ("Grip &
Shoulder Blades", cue 02 after Bar Position), with one callout. That breaks
the five-cue rule, at the owner's request. Edited in SampleData.swift
directly; no spec file holds these.
- Sources for the copy: Catalyst Athletics, "Back Squat Bar Placement"
  (shoulder blades squeezed together gather the upper traps into a muscular
  shelf; elbows down and slightly behind the bar; elbows that rise round the
  upper back and tip the trunk forward); J. Szymanowski for Torokhtiy,
  "Perfect Squat Hand Position" (2024: thumbs around the bar, wrists neutral
  in line with the forearms, elbows pointed down and back).
- The callout reads "Grip tight, elbows down" and tracks the near fist
  (`CTRL_finger_middle_01_L`; `_R` on the Smith Good Morning, seen from
  behind), or the elbow (`forearm_L`) on the Barbell Split Squat, whose near
  plate hides the fist, and the Good Morning. On the Box and Pause Squats it
  reads "Squeeze shoulder blades" and tracks `scapula_L`: their near hand
  passes under the right-hand pill, and any leader to it crosses that pill's.
- To make room, the bar pill moved to the top row on the Barbell Sumo
  Squat and the four split squats, anchored right of the head so its
  leader clears the face; the Back Squat's bar pill moved 2 pt.
- No fault ghost: the mistake view falls back to the red ring.
- Layout: `Tools/lab/label_space_1020/` (free-space search over the rep,
  leader checks every 0.25 s). Checked on the harness's trainer shots at
  the top and the bottom of each lift.

Deadlift grip-and-lats cue (2026-10-21): the owner asked for the x-ray
deadlift set-up (`XRayDemos.deadliftSetup`, model
`Back/XRayDeadliftSetup.usdc`) on the lifts that hold the bar in the hands;
on their pick it went to the 11 barbell deadlifts and Romanian deadlifts
(`XRayDemos.deadliftLifts`: Deadlift, Sumo, Deficit, Snatch-Grip and Trap
Bar Deadlift, Rack and Block Pull, Romanian, Stiff-Leg, Smith Machine
Romanian and Barbell Single-Leg Romanian Deadlift). Each got a sixth cue,
`lats` ("Grip & Lats", right after the spine cue), with one callout, "Grip &
lats tight"; it and the lift's spine cue (`spine`, or `back` on the Romanian
deadlifts) open the demo. Like the back-bar `shelf` cue, this breaks the
five-cue rule at the owner's request. Edited in SampleData.swift with
`Tools/lab/label_space_1021/apply_lats.py`; no spec file holds these.
- Sources for the copy: E. Robertson, "Setting up for a Big Deadlift"
  (Robertson Training Systems: tight lats and arms tucked against the body
  stop the bar drifting forward, which lets the hips rise and the back
  round); EliteFTS, "3 cues for tight lats and a big deadlift" (pull the bar
  in towards you to set the lats); StrongFirst forum coaching (take the
  slack out of the bar and the body before the pull). The cue's "pull the
  shoulders down" follows the demo, which depresses the shoulder blades and
  only retracts them a little.
- The callout tracks the near shoulder blade (`scapula_L`, `_R` on the
  Trap Bar, Romanian and Stiff-Leg Deadlifts) where a pill fits beside it,
  and the near fist (`CTRL_finger_middle_01_L/R`) on the Deadlift, Sumo,
  Deficit and Single-Leg Romanian Deadlifts, whose space by the shoulder
  blade is taken.
- To make room, the Snatch-Grip Deadlift's spine pill moved 55 pt right on
  the top row and the Single-Leg Romanian Deadlift's hinge pill 16 pt.
- No fault ghost: the mistake view falls back to the red ring.
- Layout: `Tools/lab/label_space_1021/`; checked on the harness's trainer
  shots at the start and the bottom of each lift, and the cue card's "See It
  in 3D X-Ray" button opens the demo.

Muscle rows follow the 2026-10-17 paint, exercises 1-100 (2026-10-22): the
owner re-painted the SSD 1-100 models before the 2026-10-17 swap, changing
many primary/secondary colours and turning many groups off, and asked for
the rows to follow. One agent per exercise rewrote the `activation` list
from the paint (`Tools/model-pipeline/tiers.py`) and a second re-measured
and corrected it; 70 of the 87 exercises with content changed, 17 already
matched. Rules, all from this README's earlier house decisions:
- Bright group = primary row, dim = secondary, faint = a LOW secondary row.
  A group the owner turned off loses its rows (the Ab Wheel Rollout's lats,
  triceps and rear delt; the Cable Wood Chop's arms; the hanging raises'
  forearms and lats; erector rows on squats now unpainted, and so on).
- A rank change keeps the fraction; new rows are sourced or marked as
  estimates in their comments, and where the paint and the literature
  disagree the comment says so.
- The open point above (bright glutes listed secondary on the squats,
  lunges and presses) is closed: bright glutes are primary now.
- Legend-only rows the rig cannot paint stay when the owner never lit
  them: Hip Flexors on the hanging and captain's chair raises and the
  Russian Twist (the HipFlexors group is the sartorius only), Transverse
  Abdominis where the abs are lit.
- Chest-series rigs paint the pectoralis major's heads apart, so their rows
  name them: Upper (clavicular), Middle (sternal) and Lower (abdominal)
  Pectoralis, the bright head primary with the old pectoral fraction, the
  dim heads secondary. A single-group chest stays "Pectoralis Major".
- The Belt Squat, 45-Degree Leg Press and Smith Machine Squat stances got a
  note and their own list, each from its own model's paint (the 45-Degree
  Wide and Narrow stances equal the Wide- and Narrow-Stance Leg Press rows).
Not changed and left for a copy pass: cue text that still names a muscle
the paint dropped, e.g. the Ab Wheel Rollout's "return" cue (lats) and the
Side Plank's hips cue and comparison note (quadratus lumborum). Pallof
Press and Bent-Over Cable Overhead Triceps Extension still have no content.
Results and the per-exercise reasoning: the rows-follow-paint workflow run
of 2026-10-22.

Chest rows by head, the other chest lifts (2026-10-22): with the muscle map
now lighting the chest's three heads from each model's paint
(`ChestPaint.swift`, see `Tools/body-map/README.md`), the 41 other lifts
whose model lights the chest had their chest rows split the same way, and
nothing else changed (one author, one verifier each). The bright head keeps
the old chest fraction; where the old row named another head (the Incline
Chest Press Machine, Incline Cable Press and Incline Cable Fly said Upper,
the High-to-Low Cable Fly said Lower, but their models light the middle
head) the paint wins and the comment says so. The Dumbbell Pullover Row,
painted dim all over, lists the chest as secondary. The six chest stance
pickers (Incline and Decline Cable Press, High-to-Low Cable Fly,
Plate-Loaded Chest Press, both dips) got a note and their own list per
stance. The shoulder lifts that list "Upper Pectoralis" as secondary while
their models paint no chest were left as they are.

Muscle rows follow the paint, exercises 101-200 (2026-10-23): the same pass
for the Desktop 101-200 swap (c9dc620, exports 101-190) and the 191-200
shoulder presses (fdb0a36): 98 exercises, one author and one verifier each,
73 changed (43 corrected by their verifier), and the 15 stance models of the
Single-Arm Lat Pulldown, the Inverted Row's High Bar and the six chest
pickers got their own lists. Same rules as for 1-100; what was new here:
- The owner lights the rotator cuff on most rows and pulls, so it is a row
  ("Rotator Cuff", at the paint's rank) instead of a stabiliser; the map
  lights it on the upper back, as it does the infraspinatus, and recovery
  counts it with the rear delts, as it always has.
- Dim forearms on the rows, pulls and deadlifts became "Forearms" secondary
  rows (LOW/MODERATE estimates unless sourced); forearms the owner turned
  off lost theirs (the Sumo Deadlift's, against StrengthLog, as the comment
  says).
- The chest rows by head from 2026-10-22 already matched; the 191-200
  shoulder rigs paint one Chest group.
The paint-vs-rows check finds no remaining mismatch.

Muscle rows follow the paint, exercises 201-300 (2026-10-24): the same pass
for the Desktop "From 191" swap (fdb0a36) without its 191-200 shoulder
presses, done above: exports 201-280 (no 238, whose 2026-09-27 Spider Curl
model was checked too), the 215B Rope stance and the two model-only curls,
80 exercises; there are no exports numbered 281-315. The paint-vs-rows
report now lives in the repo (`Tools/lab/paint_rows.py`, old paint read at
`fdb0a36^`); the 101-200 one had stayed in a scratchpad. 57 lists changed,
written by hand from the report and applied with `Tools/lab/apply_rows.py`,
and the report re-run finds nothing left but the faint Cable Internal
Rotation rows (now LOW) and the Cable Front Raise stances, which paint the
same and use the exercise's list (the Dumbbell Reverse Curl's rows were
also put in fraction order). Most of the mismatches were older than the
swap: 62 of the 78 models with an earlier version paint as before (16 were
re-painted), and 41 of the 57 changed lists sit on those, e.g. the
brachialis bright but secondary on twelve curls and the brachioradialis on
three hammer curls. An independent check of all 57 against the paint, the
old rows and the rules found only comment and README wording to fix. Same
rules as for 1-200; what was new here:
- The rig paints the forearm as one group, so on the forearm lifts every
  forearm row (wrist and finger flexors and extensors, flexor pollicis
  longus) follows the group: primary where it is bright, fractions kept.
- The supraspinatus, infraspinatus, teres minor and subscapularis rows
  belong to the RotatorCuff group; the lateral and Y-raises leave it unlit,
  so their Supraspinatus rows went (the cuff stays a stabiliser).
- The trapezius and rhomboids are one UpperBack group: a dim one on the
  presses and front raises became a "Trapezius" row (LOW 0.36, the presses'
  estimate; 0.30 on the Half-Kneeling Landmine Press, as on the Landmine
  Shoulder Press), as on the 191-200 presses; on the shrugs, bright all over, the
  Middle Trapezius row became primary with its LOW 0.30. The dim neck on the
  shrugs is the Levator Scapulae row.
- Unpainted chests lost their Upper Pectoralis rows on the presses and front
  raises; unlit forearms on the carries and shrugs lost their Forearm
  Flexors rows (the owner confirmed on 2026-10-18 the forearms he unlit on
  the carries and the Cable and Behind-the-Back Shrugs; the other four
  shrugs had them unlit already), and the Farmer's Carry is now led by the
  upper trapezius.
- The carries keep their grip cue ("Crush the handles"): a hard grip is
  still the technique, though the forearms are no longer painted.

Muscle rows follow the paint, exercises 300-400 (2026-10-25): the same pass
for the Desktop "From 316" swap (e79db48, exports 316-325 and 356-400; no
357, which keeps its older model and already matched): 53 models, 49 with
content. `Tools/lab/paint_rows.py` at `e79db48^` flagged 37; one author and
one adversarial verifier each, as for 1-200 (the verifiers corrected 19),
applied with `Tools/lab/apply_rows.py`; the report re-run leaves only the
faint calves on the Assisted Nordic Curl and Cable Standing Leg Curl, whose
Gastrocnemius rows are already LOW. What the re-paint did, and the rows:
- Split squats and lunges: the glutes bright with the adductors unlit, so
  the Gluteus Maximus and Medius rows are primary (fractions kept) and the
  Hamstrings rows, unpainted, are gone.
- RDLs, good mornings and the kettlebell lifts: the erectors bright, so
  Erector Spinae is primary; the dim adductors got "Adductors" rows on 19
  lifts, sourced where a study recorded them (Mo et al. 2023, Front Physiol
  14:1264604, the stance leg's adductor longus in dumbbell single-leg RDLs)
  and otherwise estimates said so in the comment (the Lee et al. 2018 and
  Delgado et al. 2019 RDL studies recorded no adductor).
- Hip thrusts and frog pumps drop their Quadriceps and Erector Spinae rows
  (and the Single-Leg Hip Thrust its Hip Flexors); the kettlebell and
  dumbbell deadlifts their Forearms rows; the nordics their Gluteus Maximus;
  the Kettlebell Swing's hamstrings go to secondary; the 45-Degree Hip
  Extension's hamstrings to primary; the Glute-Ham Raise gains an Erector
  Spinae row for its dim lower back.

Muscle rows follow the paint, 401-500 and the older models (2026-10-27):
the last pass. It covers the 73 exercises with content from the Desktop
401-500 swap (2ec0b28; old paint at `2ec0b28^`) and the 55 never re-exported
since the rules above (sources 1-50, Legs, 51-150, the female 1010 set,
300-350 and others: Lat Pulldown, Pull-Up, Deadlift, the rows, the shoulder
raises, Leg Press, Hack Squat, the female Hack and Pendulum Squat stances,
...). The 25 model-only exercises of the swap and the female Vertical Hack
Squat and two kickbacks have no content. `paint_rows.py` now reads the
older and female models' own per-muscle materials
(`S50_Focus_GluteusMedius`, `HS_04_wide_stance_VastusMedialis_L_0`, ...)
through each mesh's group on a current-rig model (GluteBridge); it used to
read those models as unpainted. One author and one adversarial verifier
per batch; 82 lists changed (49 of the 73, 33 of the 55), applied with
`Tools/lab/apply_rows.py`; the re-run's 24 remaining flags are the
expected ones listed below. What was new:
- `validate()` wants a primary row the app counts, and "Hip Flexors" and
  "Quadratus Lumborum" have no MusclePart. Where the paint lights only
  those bright, the abs stay primary as the counted row, as for the Farmer
  Carry March above: Dead Bug, Flutter Kick, Lying Leg Raise, Scissor
  Kick, Farmer Carry March and Suitcase Carry March. A list that follows
  the paint to the letter is in the run's scratch notes if the owner
  prefers it.
- Abs lifts whose paint leads with something else follow it: Body Saw is
  led by the posterior deltoid, Bear Crawl by the front delts, quads and
  triceps (the abs drop to secondary on both); abs drop where the hip
  flexors or obliques lead. Side Plank Hip Lift loses its glutes (unlit),
  and the side bends' rows follow their one-sided paint.
- Tibialis Posterior and Fibularis rows stay secondary on the calf lifts:
  the rig has no group for them (the report says "unknown group"), and the
  2D map lights them on the calves.
- Calves: Hamstrings rows where the paint lights them dim; Forearms and
  Trapezius rows the paint dropped are gone; Clean and Press re-ranked.
- Old back and shoulder lifts: "Rotator Cuff" and "Forearms" rows as
  since 101-200; the rear-delt flies drop Lateral Deltoid and the lateral
  raises Anterior Deltoid, both unlit. The Deadlift's erectors are unlit on
  its older model, so Erector Spinae moved to the stabilisers; that one is
  for the owner (re-paint the model, or keep the row).
- Old legs: bright glutes primary on Pendulum Squat, V-Squat, Pause Squat,
  Leg Press and Walking Lunge; the hip abductions' gluteus maximus is
  faint, a LOW 0.36 row; Hip Flexors 0.40 on the female wide stances.
- Estimates, said so in their comments: Walking Lunge Trapezius 0.28,
  Leg Press Hamstrings 0.25, and the Chest-Supported Row Machine's Teres
  Major and Serratus Anterior.
Not changed, for the copy pass: cues that name a muscle now unlit (RKC
Plank's glutes, Side Plank Hip Lift's and Suitcase Carry March's gluteus
medius, Farmer Carry March's grip and hips, Toe-to-Bar's lats, the Russian
twists' hip flexors, Bulgarian Split Squat (Lean)'s hamstrings in three
places, Deadlift's spine and grip, Cable Lateral Raise's traps, Reverse
Dumbbell Fly's side delt, Farmer's Walk on Toes' shoulder blades) and the
Inverted Row stance picker's comment. Legends over ~40 characters may
truncate: Bear Crawl, Body Saw, Copenhagen Plank, Plank Shoulder Tap,
Stability Ball Rollout.

Burpee (2026-11-09): the owner's 497 export joined the library as a new
exercise and got its coaching the same day, written with a lean workflow (one
author, one combined review for facts, model fidelity and house style, a
revision with the Vietnamese, one skeptic) from a model brief measured off the
joints every frame (three identical 5.33 s reps: squat down, jump back to a
straight plank, chest-to-floor push-up with the elbows about 45° from the body,
jump in, jump with the arms overhead, soft landing). The sources are in
`sources_1109_burpee.md` and the claim-to-source map and revision log in
`notes_1109_burpee.md`; `setup.py` has its steps. No burpee EMG study exists,
so its rows carry library values (Push-Up chest/triceps/front delt, Squat Jump
quads) or are marked as estimates. Labels were placed off the face and hands
over the whole rep with an occlusion mask of 22 label-free stills and the face
and fist rules of `Tools/lab/label_space_1023/check_layout.py`, then checked on
trainer shots at nine moments in English and Vietnamese. It has no
common-mistake ghost yet (see `Tools/fault-review/README.md`).


Male models for the female lifts (2026-11-21). The seven lifts first built on
the female model now play male models retargeted from them (see
`Tools/model-pipeline/README.md`). Their measured copy was re-checked on the
male clips: angles, distances and timings hold for the hack, pendulum, the
three kickbacks and the ab wheel, except what the owner's fixes changed.
- Vertical Hack Squat: the male squats until the thighs are parallel (knees
  ~71 degrees) with the feet 15 cm further forward, the owner's pick. The depth
  label is "Thighs parallel" (was "Lower to 90 deg") and the cue says thighs
  about parallel to the floor; on the owner's word the feet copy says toward
  the front of the plate ("Feet forward, flat"; intro, why, correct, setup),
  with a mechanical why: feet forward keep the shins more upright, so the
  thighs reach parallel with the heels flat.
- Pendulum Squat depth why: with the feet low on the plate the male stops a
  little above level (his Low stance stops with the thighs ~13 degrees short
  of level, the female's ~5).
- Rows follow the male paint: Hack Squat Wide lights the adductors, not the
  vastus medialis (the male rig has no such group), so its list follows the
  pendulum's Wide (Adductors and Hip Flexors primary 0.40, Quadriceps
  secondary 0.89, Gluteus Maximus secondary 0.50) and its note is the
  pendulum's ("lights the inner thighs brightest"). The Vertical Hack Squat
  stances got lists of their own (they had none), the hack squat's fractions
  for the same placement; no notes, so the card keeps the height its labels
  were laid out for.
- The Muscles Worked note no longer names a stabiliser that the stance's own
  rows list (Sheets.swift `notedStabilisers`): Hack and Vertical Hack Wide list
  the adductors and Vertical Hack High the hamstrings, which their exercises
  keep as stabilisers.
`setup.py` and `spec_1029_female.py` follow; Vietnamese merged (13276 of 13276).


Desktop "Thay" folder, the six variants (2026-12-12): six owner exports joined
as stances (JOBS "thay-1212b", see `Tools/model-pipeline/README.md`): a
Double-D Handle stance for the T-Bar Row, V-Bar Lat Pulldown and Close-Grip
Seated Cable Row (first stances Crossbar, V-Bar, Standard), Elbow Wide (the
exercise's model) and Elbow Tucked for the One-Arm Dumbbell Row, and Hands
Back and Hands Forward after Upright and Lean on the Hip Abduction Machine.
- Rows follow the paint. Only Elbow Tucked differs from its exercise's model
  (the lat alone bright), so only it has a list of its own: Latissimus Dorsi
  primary 0.72, the trapezius, rhomboids and rear delt 0.60, rotator cuff
  0.50, Teres Major and biceps 0.45, forearms 0.30 secondary, estimates moved
  from the Elbow Wide list (no EMG of a tucked one-arm row was found;
  Vasconcelos et al. 2023 for the direction). The handle stances keep the
  exercise's rows; Hands Back and Hands Forward take Lean's.
- Each stance's own coaching key (`ExerciseStance.coaching`, with a matching
  `FaultPoses` table) where the shared copy was wrong for its model: Elbow
  Tucked (elbow, row path, grip), T-Bar Double-D (grip), V-Bar Double-D
  (lean ~30°, the handle kept level), Hands Back and Hands Forward (hand
  position). Close-Grip Double-D rows like the exercise's model and shares
  its coaching. Pill words name the dot's spot ("Row to the hip" on the hip,
  "Hands on the back pad", "Hold the tower").
- No stance calls another's motion a mistake, so three lines of the One-Arm
  copy (now Elbow Wide's) were reworded: "Elbow stays close" -> "Elbow out
  ~30°" ("Khuỷu tay mở ~30°"), the elbow mistake -> "The elbow drifting
  further out from the side as the dumbbell comes up.", the grip mistake ->
  "Swinging the dumbbell forward at the bottom to get it moving." (the
  cut-short stretch was Elbow Tucked's design), with its ghost.
- Notes (One-Arm, the two hip stances) and setups (every new stance) are in
  `stancesByExercise`; `setup.py` lists exercises, not stances.
Vietnamese added in place in `Content.strings` (a `content.py` merge would
have reordered the table; `content.py check`: 7545 of 7545, 0 stale).
