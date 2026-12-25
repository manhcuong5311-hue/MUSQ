#!/usr/bin/env python3
"""patch_mirror.py <mirror> : the App Store pictures' screens in the lab's MIRROR of the app, never in the repo.
Tools/lab/build.sh runs it when STORE=1 is set, after the tour (TOUR=1) and the Progress tab's histories (PROGRESS=1), which it
needs. Each replacement must find its line exactly as often as it says; when the app's code has moved on, the assert names the
line to look for."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(sys.argv[1], "GymWorkout")
assert os.path.realpath(ROOT) != os.path.realpath(os.path.join(HERE, "../../../GymWorkout")), "that is the repo, not a mirror"


def patch(path, *changes, tail=""):
    p = os.path.join(ROOT, path)
    s = open(p, encoding="utf-8").read()
    for old, new, times in changes:
        assert s.count(old) == times, f"{path}: {s.count(old)} times, not {times}: {old!r}"
        s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s + tail)


harness = open(os.path.join(ROOT, "ContentView.swift"), encoding="utf-8").read()
assert "struct ProgressLabApp" in harness and "struct TourStores" in harness, "build with TOUR=1 PROGRESS=1 STORE=1"
patch("ContentView.swift",
      ('        if let list = env["HARNESS_PROGRESS"] {\n',
       '        if let store = env["HARNESS_STORE"] {\n            StoreLabApp(screen: store)\n'
       '        } else if let list = env["HARNESS_PROGRESS"] {\n', 1),
      tail=open(os.path.join(HERE, "StoreHarness.swift.txt"), encoding="utf-8").read())
# The app's clock: a simulator started in a time zone of its own (shoot.py does that with the iPad) gives every app that one,
# whatever TZ the launch asks for.
patch("GymWorkoutApp.swift",
      ("    init() {\n        // Firebase,",
       '    init() {\n        if let name = ProcessInfo.processInfo.environment["HARNESS_TZ"], let zone = TimeZone(identifier: name) {\n'
       '            setenv("TZ", name, 1)\n            tzset()\n            NSTimeZone.default = zone\n        }\n        // Firebase,', 1))
# The history stays as it was made: Apple Health on the simulator has nothing.
patch("Services/AppleHealth.swift",
      ('if ProcessInfo.processInfo.environment["HARNESS_PROGRESS_APP"] != nil { return }',
       'if ProcessInfo.processInfo.environment["HARNESS_PROGRESS_APP"] != nil || ProcessInfo.processInfo.environment["HARNESS_STORE"] != nil { return }', 1))
patch("Features/Today/TodayView.swift",
      ('        .task {\n            guard ProcessInfo.processInfo.arguments.contains("-coach.open") else { return }\n',
       '        .task {\n            guard StoreLab.opensFood else { return }\n            try? await Task.sleep(for: .milliseconds(600))\n'
       '            showsFood = true\n        }\n'
       '        .task {\n            guard ProcessInfo.processInfo.arguments.contains("-coach.open") else { return }\n', 1))
patch("Features/XRayDemoView.swift",
      ("_stage = State(initialValue: XRayStage(demo: demo))", "_stage = State(initialValue: StoreLab.stage(demo))", 1))
patch("Features/Foundations/FoundationsLessonView.swift",
      ("_stage = State(initialValue: FoundationsStage(lesson: lesson))", "_stage = State(initialValue: StoreLab.lesson(lesson))", 1))
# The stretch's countdown stands at 30 seconds: a picture taken while the number changes has it blurred.
patch("Features/Stretch/StretchPlayerView.swift",
      ("            remaining -= elapsed\n",
       "            remaining = StoreLab.words == nil ? remaining - elapsed : min(remaining, 30)\n", 1))
# The workout's lifter held in the middle of a rep (screen "player").
patch("Features/Train/Workout/LifterStage.swift",
      ("framing: framing, speed: model.speed,\n", "framing: framing, speed: model.speed, still: HarnessTour.still,\n", 1))
# What the AI would have answered in the member's language; the table's dish has its own names.
patch("Features/Food/MealScan.swift",
      # The photo shows bún bò Huế (round noodles, chili oil, lemongrass), not phở.
      ('if let pho = table.entry(id: "vn.pho_bo_tai") {\n            items.append(tableItem(pho, grams: pho.size.g, count: nil, portion: vi ? "1 tô" : "1 bowl",\n'
       '                                   modelKcal: 480,',
       'if let pho = table.entry(id: "vn.bun_bo_hue") {\n            items.append(tableItem(pho, grams: pho.size.g, count: nil, portion: vi ? "1 tô" : "1 bowl",\n'
       '                                   modelKcal: 610,', 1),
      ('portion: vi ? "1 tô" : "1 bowl"', 'portion: StoreLab.words?.scan.bowl ?? (vi ? "1 tô" : "1 bowl")', 2),
      ('name: vi ? "Giá, rau thơm và chanh" : "Bean sprouts, herbs and lime"',
       'name: StoreLab.words?.scan.garnish ?? (vi ? "Giá, rau thơm và chanh" : "Bean sprouts, herbs and lime")', 1),
      ('portion: vi ? "1 đĩa" : "1 plate"', 'portion: StoreLab.words?.scan.plate ?? (vi ? "1 đĩa" : "1 plate")', 1),
      ('title: vi ? "Phở bò tái" : "Beef pho", items', 'title: StoreLab.words?.scan.title ?? (vi ? "Phở bò tái" : "Beef pho"), items', 1),
      (' note: vi ? "Giả định một tô cỡ thường, có cả nước dùng." : "Assumed a standard bowl, broth included."',
       ' note: StoreLab.words?.scan.note ?? (vi ? "Giả định một tô cỡ thường, có cả nước dùng." : "Assumed a standard bowl, broth included.")', 2))
print("store pictures patched into", ROOT)
