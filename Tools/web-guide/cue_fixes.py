"""Corrections to the longer cue text (intro, why, the fix) of the guides.

The app now keeps only a cue's title and its mistake, so build_site.py takes
the rest from an older app version (CUE_REV). Where the model or the coaching
has changed since then, the new lines are here: exercise -> cue id -> fields.
Every line describes what the 3D model on the page does. The translations are
in <lang>_src/cue_fixes_<lang>.json, keyed by the English.
"""

# The app has one "Bar Path" for all lifts. In these languages it names a
# barbell, and the bar of the pulldown has a word of its own.
TITLES = {
    "Lat Pulldown": {"Bar Path": {"vi": "Quỹ đạo thanh kéo", "zh": "橫槓軌跡", "it": "Traiettoria della barra", "id": "Lintasan palang"}},
}

FIXES = {
    "Back Squat": {
        "depth": dict(
            why="Reaching knee level recruits the glutes and the full range of the quadriceps; stopping short trains only the top portion of the lift.",
            correct="Sit down and back until your hips are level with your knees, or lower if your back stays flat, then drive back up."),
    },
    "Deadlift": {
        "grip": dict(
            correct="Grip overhand just outside the knees with all fingers closed; once the load gets heavy, switch to a hook or alternating grip."),
    },
    "Barbell Bent-Over Row": {
        "grip": dict(
            why="A shoulder-width overhand grip keeps the forearms vertical above the bar for an efficient pulling line."),
    },
    "Barbell Hip Thrust": {
        "bench": dict(
            correct="Rest the upper back on the bench with its edge just below the shoulder blades, and let the torso rock over that spot without sliding."),
    },
    "Goblet Squat": {
        "hold": dict(
            correct="Cup the top of the dumbbell with both hands just in front of the chest, elbows pointing down, and keep it there the whole set."),
        "elbow": dict(
            intro="The elbows stay tucked in close to the ribs.",
            why="Tucked elbows keep the dumbbell close and steady, so the weight stays over the mid-foot and the chest stays up.",
            correct="Keep the elbows pointing down, close to the ribs, from the top of the rep to the bottom."),
        "knee": dict(
            intro="The knees travel out in line with the toes.",
            why="Knees that follow the toes keep the load centred in the joint and leave room for the hips to sit down between them.",
            correct="Push the knees out over the toes on the way down and keep them there as you stand."),
        "depth": dict(
            intro="Sit down until the hips reach knee level.",
            why="Reaching knee level works the quads and glutes through a full, useful range and builds the squat pattern the barbell versions rely on.",
            correct="Sit down until your hips are about level with your knees, then stand back up through the whole foot."),
    },
    "Walking Lunge": {
        "drive": dict(
            intro="Each step ends the same way: you drive forward off the front leg."),
        "balance": dict(
            why="Letting the back knee just graze the floor, instead of dropping onto it, keeps tension on the legs from one step to the next."),
    },
    "Pull-Up": {
        "barpath": dict(
            intro="Lead with the chest, not the chin.",
            correct="Drive the chest up toward the bar until the chin clears it, without craning the neck."),
    },
    "Lat Pulldown": {
        "spine": dict(
            intro="Leaning back a little is right; rocking is not.",
            why="Hinging back about 10–30° at the hips gives the bar a clear path to the upper chest and keeps the pull on the lats.",
            correct="Keep the chest up and the back straight, lean back from the hips as the bar comes down, and don't swing to start the rep."),
        "grip": dict(
            intro="Hands just outside the shoulders suit most lifters.",
            why="A grip a little wider than the shoulders lets the elbows travel down and back through a long range.",
            correct="Take an overhand grip a little wider than the shoulders."),
    },
    "Dumbbell Row": {
        "grip": dict(
            intro="An overhand grip, palms facing back, as on a barbell row.",
            why="With the palms facing back the elbows travel slightly out from the ribs, bringing the mid-back and rear delts in alongside the lats.",
            correct="Hold the dumbbells overhand, wrists straight, and let the arms extend fully at the bottom of every rep."),
        "barpath": dict(
            why="Rowing to the lower ribs with the elbows driving back toward the hips keeps the pull on the back; rowing toward the chest flares the elbows and shifts it to the rear shoulder.",
            correct="Pull both dumbbells to the lower ribs, elbows driving back toward the hips."),
    },
    "Seated Cable Row": {
        "barpath": dict(
            intro="The bar comes to the lower ribs, not the chest.",
            why="Pulling to the lower ribs keeps the elbows tracking back along the torso rather than flaring up toward the chest.",
            correct="Pull the bar to the lower ribs, elbows driving straight back."),
    },
    "Barbell Overhead Press": {
        "head": dict(
            intro="The rep ends with the arms straight and the bar over the head.",
            why="Locking out with the bar stacked over the shoulders, hips and mid-foot lets the shoulders and triceps finish the rep without the lower back helping.",
            correct="Once the bar passes the forehead, bring the head back under it and straighten the arms fully, the bar over the middle of the foot."),
    },
    "Dumbbell Lateral Raise": {
        "torso": dict(
            correct="Lean slightly forward from the hips with soft knees, brace the core and raise the dumbbells without any body swing."),
    },
    "Face Pull": {
        "stance": dict(
            why="Planted feet and a braced trunk stop you leaning back and using body weight to move the stack.",
            correct="Stand with the feet side by side about shoulder width apart, brace the core and keep the torso still."),
    },
    "Rope Pushdown": {
        "shoulder": dict(
            why="Rolling the shoulders forward and leaning over the rope lets body weight push it down."),
        "torso": dict(
            why="Hinging a little forward from the hips lets the rope travel straight down past the body without catching on the torso."),
    },
    "Skull Crusher": {
        "bar": dict(
            intro="The bar travels in an arc toward the top of the head.",
            why="Lowering the bar to the top of the head takes the triceps through a long range while keeping the path controlled.",
            correct="Lower the bar slowly to the top of your head, then extend the elbows to bring it back."),
    },
}
