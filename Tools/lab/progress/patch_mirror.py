#!/usr/bin/env python3
"""patch_mirror.py <mirror> : the Progress tab on made-up histories, in the lab's MIRROR of the app, never in the repo.
build.sh runs it when PROGRESS=1 is set, with or without the tour. The harness shoots the pages of a list (HARNESS_PROGRESS,
see shoot.sh) or opens the whole app on a history (HARNESS_PROGRESS_APP=12w). Each replacement must find its line exactly as
often as it says; when the app's code has moved on, the assert names the line to look for."""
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


def opened(path, *names):
    """Stored properties the harness fills by hand."""
    lines = [(f"private(set) var {n}" if not n.startswith("private ") else n, "var " + n.removeprefix("private var "), 1) for n in names]
    patch(path, *lines)


harness = open(os.path.join(ROOT, "ContentView.swift"), encoding="utf-8").read()
first = next(x for x in ('        if let tour = env["HARNESS_TOUR"] {\n', '        if let name = env["HARNESS_VIEW"] ?? env["HARNESS_PHOTO"],') if x in harness)
patch("ContentView.swift",
      (first, '        if let list = env["HARNESS_PROGRESS"] {\n            ProgressLabHarness(path: list)\n'
              '        } else if let seed = env["HARNESS_PROGRESS_APP"] {\n            ProgressLabApp(seed: seed)\n'
              '        } else ' + first.lstrip(), 1),
      tail=open(os.path.join(HERE, "ProgressHarness.swift.txt"), encoding="utf-8").read())
opened("Services/WorkoutStore.swift", "sessions: [WorkoutSession] = []")
opened("Services/DailyStore.swift", "water: [WaterEntry] = []", "weights: [WeightEntry] = []", "checkIns: [EatCheckIn] = []", "sleepLogs: [SleepLog] = []",
       "sleepEstimates: [SleepEstimate] = []", "meals: [MealEntry] = []", "routine = DayRoutine()", "ticks: [String: [String]] = [:]",
       "livedDays: [String: [String]] = [:]", "savedMeals: [SavedMeal] = []")
opened("Services/AppleHealth.swift", "access: Access = .notAsked", "dailySteps: [Day] = []", "nights: [SleepNight] = []",
       "lastRefresh: Date?", "loadedDay: Date?", "private var todaySteps: Double?", "private var stepsAsOf: Date?")
patch("Services/AppleHealth.swift",
      ("    func refresh() async {\n",
       '    func refresh() async {\n        if ProcessInfo.processInfo.environment["HARNESS_PROGRESS_APP"] != nil { return }\n', 1))
# Which half of a page is open: pages.py's "opt".
patch("Features/Progress/ProgressWorkoutsPage.swift",
      ("@State private var shown: Shown = .workouts",
       '@State private var shown: Shown = UserDefaults.standard.string(forKey: "lab.opt") == "lifted" ? .lifted : .workouts', 1))
patch("Features/Progress/ProgressMusclesPage.swift",
      ("@State private var range: HealthTrendRange = .week",
       '@State private var range: HealthTrendRange = UserDefaults.standard.string(forKey: "lab.opt") == "month" ? .month : .week', 1),
      ("@State private var picked: MuscleGroup?",
       '@State private var picked: MuscleGroup? = UserDefaults.standard.string(forKey: "lab.opt") == "chest" ? .chest : nil', 1))
# The quick log with words typed, or foods already in the meal: "quick.food=2 eggs", opt "meal".
patch("Features/QuickLog/QuickLogSheet.swift",
      ("    private let savesMealOnOpen: Bool\n", "    private let savesMealOnOpen: Bool\n    private let labWords = LabQuick.words, labPuts = LabQuick.puts\n", 1),
      ("QuickLogContent(kind: $kind, slot: slot, savesMealOnOpen: savesMealOnOpen)\n",
       "QuickLogContent(kind: $kind, slot: slot, savesMealOnOpen: savesMealOnOpen, labWords: labWords, labPuts: labPuts)\n", 1),
      ("    var savesMealOnOpen = false\n", "    var savesMealOnOpen = false\n    var labWords = \"\", labPuts = false\n", 1),
      ("        .onAppear(perform: applyLaunchPreview)\n",
       "        .onAppear(perform: applyLaunchPreview)\n        .onAppear {\n            guard !labWords.isEmpty, phrase.isEmpty, mealFoods.isEmpty else { return }\n"
       "            if labPuts { apply(QuickFoodReading.read(labWords, locale: foodLocale), words: labWords); addDrafts() } else { phrase = labWords }\n        }\n", 1))
# The Train tab on another day ("day-1"), its list opened to reorder, a rest that is running.
patch("Features/Train/TrainView.swift",
      ("    @State private var selectedDay = Calendar.current.startOfDay(for: Date())\n", "    @State private var selectedDay = LabTrain.day\n", 1))
patch("Features/Train/MusclePresetView.swift",
      ("    @State private var editMode: EditMode = .inactive\n", "    @State private var editMode: EditMode = LabTrain.reorders ? .active : .inactive\n", 1))
opened("Services/RestTimer.swift", "endsAt: Date?", "duration: TimeInterval = 0")
# The workout player in the middle of a set, a rest, a hold; its number keys up (LabTrain.player).
patch("Features/Train/Workout/WorkoutPlayer.swift",
      ("        _run = State(initialValue: WorkoutRun(day: opening.day,", "        let labRun = WorkoutRun(day: opening.day,", 1),
      ("store: store, restTimer: restTimer))\n    }\n",
       "store: store, restTimer: restTimer)\n        LabTrain.prepare?(labRun); LabTrain.prepare = nil\n        _run = State(initialValue: labRun)\n    }\n", 1))
patch("Features/Train/Workout/WorkoutPlayerView.swift",
      ("        let moves = !reduceMotion && ", "        let moves = !LabTrain.still && !reduceMotion && ", 1),
      ("        .modifier(events)\n",
       "        .modifier(events)\n        .task {\n            guard LabTrain.types else { return }\n            try? await Task.sleep(for: .seconds(0.9))\n"
       "            typing = exercise?.isTimed == true || !run.hasWeight ? .count : .weight\n        }\n", 1))
# HARNESS_EMPTY=1: the first lifter seems to come up undrawn, to see it loaded once more.
patch("Features/Train/Workout/LifterStage.swift",
      ("        await shot().map { !Self.showsSomething($0) } ?? false\n",
       "        if LabTrain.empty { LabTrain.empty = false; return true }\n        return await shot().map { !Self.showsSomething($0) } ?? false\n", 1))
# HARNESS_PROGRESS_MIDNIGHT: the date is still today's, so the tab's day is moved by hand.
patch("Features/Progress/MuscleProgressView.swift",
      (".receive(on: RunLoop.main)) { _ in\n            day = Calendar.current.startOfDay(for: Date())\n",
       ".receive(on: RunLoop.main)) { _ in\n            day = day.addingTimeInterval(1)\n", 1))
# iPad pages are drawn on the iPhone simulator: their column caps with them.
patch("DesignSystem/Layout.swift",
      ("    static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }\n",
       "    nonisolated(unsafe) static var labPad = false\n"
       "    static var isPad: Bool { labPad || UIDevice.current.userInterfaceIdiom == .pad }\n", 1))
# HARNESS_AD=1: a grey strip where a free member's banner sits (the lab loads no ads).
patch("Components/AdBanner.swift",
      ("        if DS.isPad {\n            padBanner\n",
       '        if ProcessInfo.processInfo.environment["HARNESS_AD"] == "1" {\n'
       "            Color.gray.opacity(0.35).frame(height: 60).frame(maxWidth: .infinity).savedMealsAdAnchor()\n"
       "                .padding(.top, 6).background(DS.ink)\n"
       "        } else if DS.isPad {\n            padBanner\n", 1))
print("progress lab patched into", ROOT)
