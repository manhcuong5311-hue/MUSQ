# Equipment pictures

The pictures of the gear picker ("What equipment do you have?", Exercises →
filter menu → My equipment). The list itself is `GearID` in
`GymWorkout/Models/EquipmentCatalog.swift`; a type's raw value names its
picture, `equip-<raw value>` in `Assets.xcassets/Equipment`. A type without a
picture shows its SF Symbol.

Every picture is a machine out of the app's own models, so it is the machine
the user sees in the trainer.

    BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
    $BLENDER -b --python render.py -- /tmp/equip [id ...]   # from pictures.json
    python3 compose.py /tmp/equip /tmp/equip-out            # look at them first
    python3 compose.py /tmp/equip                           # into the app

`pictures.json`, one line per type:

| key | meaning |
|---|---|
| `file` | the model, under `GymWorkout/Resources/Models` |
| `az`, `el` | the side the camera looks from, in degrees (`el` 18 if left out) |
| `keep`, `del` | parts to show only, or to leave out, by name (a regex) |
| `cap` | darkens near-white frames that would vanish on the light card |
| `colors`, `thick`, `band` | for small gear: paint, thicker ropes, seams on a ball |

One picture serves both card colours, so check it on light (#EFF0F2) and dark
(#15171A). The 15 types not in `pictures.json` (dumbbells, EZ bar, trap bar,
safety bar, kettlebell, landmine, squat rack, pull-up bar, dip station,
preacher bench, dip belt, cable station, assisted pull-up / dip, back
extension bench, plyo box) keep their pictures from the first round, made in
the same light.

## Adding a type

1. `GearID`: the case, its group and title; `EquipmentCatalog.machine(for:)`
   or `compute` for the lifts that need it. An unknown MACHINE name needs
   nothing, so a new lift is never hidden by mistake.
2. Splitting an existing type: raise `EquipmentStore.listVersion` and say in
   `EquipmentCatalog.split` what an old tick stands for.
3. A line in `pictures.json`, then render and compose.
4. The Vietnamese title in `Localizable.xcstrings` (word list:
   `Tools/localization/vi_glossary.md`, Equipment).
