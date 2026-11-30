//
//  TodaySnapshot.swift
//  Shared
//
//  What the widgets and the Today Live Activity show, written by the app
//  (on launch, on water/meal changes, on plan changes) into the App Group and
//  read by MUSQWidgets. Plain values only: the extension has none of the
//  app's stores.
//
//  2026-11-30 (owner: "Bước đi đang khó tìm khó nhìn" — today's steps on the
//  Dynamic Island, the Lock Screen and Today): today's step count, its goal
//  and when MUSQ read it from Apple Health ride along, on disk on purpose
//  and only the latest day's (AppleHealth.swift's header lists everything
//  Health-derived MUSQ keeps, and why).
//

import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

nonisolated struct TodaySnapshot: Codable, Hashable, Sendable {
    /// Start of the local day the numbers belong to.
    var day: Date
    var waterML: Int
    var waterTargetML: Int
    var kcalEaten: Int
    var kcalTarget: Int
    var proteinG: Int
    var proteinTargetG: Int
    var mealsCount: Int
    /// Today is a scheduled training day (ProgramAdvisor), not a rest day.
    var isTrainingDay: Bool
    /// Today's workout is done.
    var trainedToday: Bool
    /// Short label of the next training day: "Push", "Legs"… nil = none planned.
    var nextTrainingLabel: String?
    /// Day of the next training (today when isTrainingDay and not trained yet).
    var nextTrainingDay: Date?
    /// Usual workout time today/next day, if known (for "Push · 18:00").
    var nextTrainingTime: Date?
    var updatedAt: Date
    /// The training days of the coming week (today included, done or not),
    /// so a snapshot read on a later day can still tell training from rest
    /// and name the next workout. nil in snapshots from before 11-28.
    var upcoming: [Training]? = nil
    /// Today's steps (Apple Health's count with the walks added by hand),
    /// the goal and when MUSQ read them (2026-11-30). The count is nil while
    /// it isn't known — Health not connected, nothing read yet today, a
    /// snapshot from an earlier day or from before 11-30 — so no surface
    /// ever shows a made-up 0. A goal means steps belong on the surfaces at
    /// all (Health connected and counted): an earlier day's snapshot keeps
    /// it and shows a placeholder until the app reads today's count.
    var steps: Int? = nil
    var stepsGoal: Int? = nil
    var stepsAsOf: Date? = nil

    nonisolated struct Training: Codable, Hashable, Sendable {
        var day: Date
        var label: String?
        var time: Date?
    }

    var waterProgress: Double { waterTargetML > 0 ? min(1, Double(waterML) / Double(waterTargetML)) : 0 }
    var kcalProgress: Double { kcalTarget > 0 ? min(1, Double(kcalEaten) / Double(kcalTarget)) : 0 }
    var kcalLeft: Int { max(0, kcalTarget - kcalEaten) }
    var stepsProgress: Double {
        guard let steps, let goal = stepsGoal, goal > 0 else { return 0 }
        return min(1, Double(steps) / Double(goal))
    }
    /// Steps still to walk today; nil while the count isn't known.
    var stepsLeft: Int? {
        guard let steps, let goal = stepsGoal else { return nil }
        return max(0, goal - steps)
    }
    var stepsReached: Bool {
        guard let steps, let goal = stepsGoal, goal > 0 else { return false }
        return steps >= goal
    }

    /// The snapshot as it should read on `date`: a snapshot from an earlier
    /// day keeps its targets and plan but shows zero logged (a new day).
    func normalized(for date: Date = Date(), calendar: Calendar = .current) -> TodaySnapshot {
        let today = calendar.startOfDay(for: date)
        guard calendar.startOfDay(for: day) != today else { return self }
        var s = self
        s.day = today
        s.waterML = 0; s.kcalEaten = 0; s.proteinG = 0; s.mealsCount = 0
        s.trainedToday = false
        // Yesterday's steps are no count of today's, and 0 would be a guess:
        // unknown until the app reads today's (the goal stays, so the Steps
        // widget shows its placeholder rather than vanishing).
        s.steps = nil
        s.stepsAsOf = nil
        // The plan as of the new day: the first training day from today on.
        // Yesterday's "today is a training day" and a past next-training
        // day must not carry over.
        if let upcoming {
            let next = upcoming.filter { calendar.startOfDay(for: $0.day) >= today }
                .min { $0.day < $1.day }
            s.isTrainingDay = next.map { calendar.isDate($0.day, inSameDayAs: today) } ?? false
            s.nextTrainingLabel = next?.label
            s.nextTrainingDay = next?.day
            s.nextTrainingTime = next?.time
        } else if let nextDay = nextTrainingDay, calendar.startOfDay(for: nextDay) >= today {
            s.isTrainingDay = calendar.isDate(nextDay, inSameDayAs: today)
        } else {
            s.isTrainingDay = false
            s.nextTrainingLabel = nil
            s.nextTrainingDay = nil
            s.nextTrainingTime = nil
        }
        return s
    }

    // MARK: - App Group storage

    static func load(from defaults: UserDefaults = AppGroup.defaults) -> TodaySnapshot? {
        guard let data = defaults.data(forKey: AppGroup.Key.todaySnapshot) else { return nil }
        return try? JSONDecoder().decode(TodaySnapshot.self, from: data)
    }

    /// App only: stores the snapshot and asks WidgetKit to redraw the widgets
    /// when anything changed. Returns true when it was new.
    ///
    /// Steps (2026-11-30) change far more often than the rest, and a reload
    /// from a background wake spends the widgets' daily budget: when only
    /// they moved, just the Steps widget redraws, and only once the count is
    /// 50 or more from what it last drew, crosses the goal, or appears or
    /// goes (`stepsRedraw`). A smaller move is still saved; the widget's
    /// own half-hourly reload picks it up.
    @discardableResult
    func save(to defaults: UserDefaults = AppGroup.defaults, reloadWidgets: Bool = true) -> Bool {
        let stored = TodaySnapshot.load(from: defaults)
        var a = self, b = stored
        a.updatedAt = .distantPast; b?.updatedAt = .distantPast
        guard a != b, let data = try? JSONEncoder().encode(self) else { return false }
        defaults.set(data, forKey: AppGroup.Key.todaySnapshot)
        #if canImport(WidgetKit)
        if reloadWidgets {
            a.clearSteps(); b?.clearSteps()
            if a != b {
                // Water, kcal, meals, the plan: everything redraws, as before.
                WidgetCenter.shared.reloadAllTimelines()
                StepsDrawn(self).save(to: defaults)
            } else if stepsRedraw(since: StepsDrawn.load(from: defaults)) {
                WidgetCenter.shared.reloadTimelines(ofKind: AppGroup.WidgetKind.steps)
                StepsDrawn(self).save(to: defaults)
            }
        }
        #endif
        return true
    }

    /// The snapshot without its steps, to tell a steps-only change.
    private mutating func clearSteps() {
        steps = nil; stepsGoal = nil; stepsAsOf = nil
    }

    /// Whether the Steps widget should redraw for this snapshot, given what
    /// it last drew: a new day or goal, a count appearing or going, 50 steps
    /// or more either way, or the goal crossed.
    func stepsRedraw(since drawn: StepsDrawn?) -> Bool {
        guard let drawn, drawn.day == day, drawn.goal == stepsGoal else { return true }
        switch (drawn.steps, steps) {
        case (nil, nil):
            return false
        case let (old?, new?):
            if abs(new - old) >= 50 { return true }
            if let goal = stepsGoal, goal > 0, (old >= goal) != (new >= goal) { return true }
            return false
        default:
            return true
        }
    }

    /// What the Steps widget last drew, kept beside the snapshot (app only),
    /// so small moves add up to a redraw.
    nonisolated struct StepsDrawn: Codable, Hashable, Sendable {
        var day: Date
        var steps: Int?
        var goal: Int?

        private static let key = "today.snapshot.stepsDrawn"

        init(_ snapshot: TodaySnapshot) {
            day = snapshot.day
            steps = snapshot.steps
            goal = snapshot.stepsGoal
        }

        static func load(from defaults: UserDefaults) -> StepsDrawn? {
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(StepsDrawn.self, from: $0) }
        }

        func save(to defaults: UserDefaults) {
            if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key) }
        }
    }

    /// Water a widget button queued while the app couldn't run it: added to
    /// the stored snapshot (today's) so the widgets show it at once.
    static func addQueuedWater(_ ml: Int, now: Date = Date()) {
        guard var snap = load()?.normalized(for: now) else { return }
        snap.waterML += max(1, ml)
        snap.updatedAt = now
        snap.save()
    }

    // MARK: - Samples (previews, -widget.sample, placeholders)

    static let sample = TodaySnapshot(
        day: Calendar.current.startOfDay(for: Date()),
        waterML: 1500, waterTargetML: 2500,
        kcalEaten: 1420, kcalTarget: 2300,
        proteinG: 96, proteinTargetG: 150,
        mealsCount: 2,
        isTrainingDay: true, trainedToday: false,
        nextTrainingLabel: "Push",
        nextTrainingDay: Calendar.current.startOfDay(for: Date()),
        nextTrainingTime: Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()),
        updatedAt: Date(),
        steps: 6_240, stepsGoal: 8_000,
        stepsAsOf: Calendar.current.date(bySettingHour: 14, minute: 5, second: 0, of: Date()))

    static let empty = TodaySnapshot(
        day: Calendar.current.startOfDay(for: Date()),
        waterML: 0, waterTargetML: 2500, kcalEaten: 0, kcalTarget: 2200,
        proteinG: 0, proteinTargetG: 0, mealsCount: 0,
        isTrainingDay: false, trainedToday: false,
        nextTrainingLabel: nil, nextTrainingDay: nil, nextTrainingTime: nil,
        updatedAt: Date())
}
