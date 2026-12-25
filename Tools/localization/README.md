# Localization (Vietnamese, 2026-11-02)

MUSQ ships in English and Vietnamese. It follows the iPhone's language; the
Language row in Settings opens iOS Settings, where a language can be picked
for MUSQ alone. The owner's rules: everything is Vietnamese except **exercise
names, which stay English everywhere**, and muscles use Vietnamese
**anatomical** names. `vi_glossary.md` holds the style rules and terms every
translation follows.

## Where the text lives

| What | Source of the English | Translations |
|---|---|---|
| UI written in code | `Text("…")`, `String(localized:)`, any `String.LocalizationValue` parameter | `GymWorkout/Localization/Localizable.xcstrings` |
| Coaching copy, muscle/equipment names, stance labels/notes, x-ray demos | `Models/SampleData.swift`, `Models/XRayDemos.swift` | `GymWorkout/Localization/vi.lproj/Content.strings` |
| ATT prompt | `Info.plist` | `GymWorkout/Localization/InfoPlist.xcstrings` |

Data strings stay English in the data (they are matched in English by
`MusclePart(muscleName:)`, equipment checks and the x-ray label checks) and
are translated only where they are shown: `L10n.content(x)` /
`x.localizedContent` (`GymWorkout/Localization/L10n.swift`). The table is keyed
by the English string, so a sentence edited in SampleData shows in English
until it is translated again; nothing breaks.

## After changing or adding content

```
python3 Tools/localization/content.py check --list     # what has no Vietnamese yet
python3 Tools/localization/content.py extract --out /tmp/en.json   # ids, fields, exercises
python3 Tools/localization/content.py merge new_vi.json   # {English or id: Vietnamese}
```

`merge` rewrites `Content.strings` in source order with a comment per entry
(exercise · field); entries whose English is gone stay at the bottom until
`--drop-stale`. Muscle and equipment names come from `vi_names.json` (merge it
like any other file); new names need a row there, in all three casings the data
uses (Title Case activation rows, lower-case stabilisers, UPPER CASE library
meta).

Write the English so that it can mean one thing only: a translator sees the
sentence, not the model. On 2026-12-22 readers of several languages took 21 new
sentences in different ways, and the English was reworded. Name the thing
instead of "it" or "that side", say whose foot or toes, say which way a lean
goes, write "fixed-weight" for a bar that is not bolted down, and keep one word
for one part of a machine within a lift (platform, rail, plate). Do it before
the batches are cut: a changed sentence is a new key in all ten tables.

## After changing UI code

Build the app (the lab build: `Tools/lab/build.sh --no-install`), then

```
LAB=<lab folder> python3 Tools/localization/ui.py audit    # literals that look shown but are not localizable
LAB=<lab folder> python3 Tools/localization/ui.py keys --out keys.json
LAB=<lab folder> python3 Tools/localization/ui.py catalog ui_vi.json   # {key: Vietnamese}
```

`catalog` rewrites `Localizable.xcstrings` from the keys the compiler extracted,
keeping translations already there and adding the file's. Keys with format
specifiers (`%lld`, `%@`) keep the same specifiers in Vietnamese.
Same English, different meaning (the muscle group "Back" vs a back button):
give one a key of its own, `String(localized: "muscleGroup.back", defaultValue: "Back")`.

A few new strings in every language, without a build (2026-12-23, the new
stretches' targets and cues, which are `LocalizedStringResource`s in
`StretchCatalog.swift`):

```
python3 Tools/localization/check_lang.py --lang de out_de.json batch.json   # each language
python3 Tools/localization/merge_keys.py new.json                          # {English: {"vi": …, "es": …, …}}
```

`merge_keys.py` adds only what is missing and writes the catalog in Xcode's own
order and layout. A stretch's target sits on one small line beside the speaker:
keep it to two muscles.

The same tool took the Progress tab's 169 strings that evening. A text may hold
`%lld`, `%@` and `%%` (the same ones as the key, `%2$@` where the order changes)
or be plural forms, `{"one": …, "other": …}`; `"en"` goes in for a key with a
`defaultValue` or an English plural, `"comment"` for a new key. `--dry` checks
all of it and writes nothing. That tab's tiles are the narrowest places for
words: on a 375 pt phone a tile's title has 124 pt (14 pt semibold), a verdict
beside its icon 122 pt (12.8 pt semibold), the Muscles tile's label 78 pt. Those lines
shrink a little by themselves, so a text up to 5 % too wide is fine.

A short English string is often reused in a place where another language needs
other words ("%lld a day" counts steps on one page and times on another; "On
track" is a week's pace and a score). Read the comments of the string you reuse:
if they talk about something else, give the new place a key of its own.
`--replace` corrects a translation that is already there: pass every language of
that key, the unchanged ones too.

The stretch player is tight on a 375 pt phone, so look at it there in every
language (the lab's `HARNESS_WIDTH`): the name steps down in size and then wraps,
but its three buttons have room for about 70 pt of words each (nine letters at
full size). "Skip side" is therefore worded as "other side" or "switch" where the
literal words were cut (vi, ja, de, es, ko).

## How the 2026-11-02 round was made

The UI code was made localizable by agents (one per group of screens; shared
components first, so a literal passed to `SectionEyebrow`, `WideButton`,
`FilterChip`… localizes by itself through a `String.LocalizationValue`
overload, while a `String` argument is shown as it is). The coaching copy
(13,477 strings, 230k words) was translated in 35 batches by one agent each and
re-read by a second, checked by script for kept exercise names, numbers,
UPPER CASE and label length, then decimals were switched to the Vietnamese
comma (0,16 m). The UI (855 keys) went the same way with the code around each
key as context. The owner approved the style on a Barbell Bench Press sample
first; the app was then checked in Vietnamese on the harness simulator
(onboarding, paywall, all four tabs, Settings, trainer labels, the mistake
sheet). Launch arguments `-AppleLanguages "(vi)" -AppleLocale vi_VN` show
the app in Vietnamese without changing the simulator's language; system
prompts (ATT) follow the device language.

## The 2026-11-23 round (Today, plan, Health, Balance, AI, goal photo)

1,629 new UI keys were translated (2,466 keys, all with Vietnamese), plus
the permission prompts in `InfoPlist.xcstrings` (camera, Apple Health,
microphone, speech recognition, photo saving). Terms and tone for these
features: `vi_glossary_features.md`.

- **Components take literals again.** With Swift 6.4 the `@_disfavoredOverload`
  `init(text: String)` beat the `String.LocalizationValue` init for many
  literal calls (a lone literal, a trailing closure, a computed size), so
  those eyebrows, meta lines, buttons and banners were never extracted and
  showed English; 11-02 translations such as LỖI THƯỜNG GẶP, LỊCH SỬ and
  NHÓM CƠ ĐƯỢC TẬP sat unused. The as-given inits in `Components.swift` are
  now generic over `StringProtocol`, the shape of SwiftUI's `Text`, so a
  literal localizes and a String still shows as given.
- `ui.py keys` keeps every comment of a key (sorted, joined by a newline, as
  Xcode merges them); `ui.py catalog` writes the file in Xcode's own layout
  and key order (`localizedStandardCompare`), so a later Xcode build doesn't
  rewrite it. `--keep-stale` keeps keys no longer in the code as Xcode would.
- `make_batches.py KEYS.json OUTDIR` splits the keys without Vietnamese into
  batches with the code around each use; `check_vi.py TRANSLATIONS.json
  BATCH.json…` checks a translation: specifiers, `%%`, no-break spaces,
  exercise names, UPPER CASE, label length, decimal points, spelling.
- Literal percent: a key with arguments writes `%%`, one without writes `%`;
  Vietnamese must do the same. Keep U+00A0 between a number and its unit.
- Keep "%@ + %@" as it is in Vietnamese: the quick log's DEBUG self-test
  compares a meal title with that pattern and would assert.
- `NSHealthUpdateUsageDescription` has different English in Debug and
  Release (build settings); its Vietnamese follows the Release text.
- Checked on the harness simulator with `-AppleLanguages "(vi)" -AppleLocale
  vi_VN`: Today (all three layouts), quick log, Profile and Settings,
  Progress, the paywall (`-paywall.samplePlans YES`), the AI sign-in sheet and
  the whole onboarding. `-today.layout dial` shows a layout for one launch
  without changing the saved one. The harness keyboard is Vietnamese Telex,
  so typed ASCII words can come out with marks.
