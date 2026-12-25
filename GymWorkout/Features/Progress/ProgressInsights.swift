//
//  ProgressInsights.swift
//  GymWorkout
//
//  The Progress tab's workout numbers: weeks against the goal, the streak,
//  this week's records and the main lifts' estimated maxes. Balance reads
//  the main lifts from here too (`BalanceBuilder.keyLiftChange`).
//

import Foundation

extension UserProfile {
    /// Workouts a week from the plan: the training days picked, else the
    /// days per week. Nil when neither is set.
    var weeklyGoal: Int? {
        let planned = weekdays?.count ?? daysPerWeek ?? 0
        return planned > 0 ? planned : nil
    }
}

/// Worked out once per pass: sessions are bucketed by week up front, so the
/// weekly figures, the charts and the streak are lookups.
struct ProgressInsights {
    struct Week: Identifiable {
        let start: Date
        let workouts: Int
        let sets: Int
        /// Kilograms.
        let volume: Double
        var id: Date { start }
    }

    struct KeyLift: Identifiable {
        let name: String
        /// Best estimated max per day inside the window, oldest first, in kilograms.
        let points: [(day: Date, value: Double)]
        /// The same with the body in the load, for lifts that move it: only
        /// the belt's plates are logged on a pull-up, and going from 5 kg to
        /// 10 isn't twice as strong. Shares of a change are worked out here.
        let loads: [(day: Date, value: Double)]
        /// The better of the last two days it was done, so one light day
        /// doesn't read as a loss (2026-12-23).
        var current: Double { points.suffix(2).map(\.value).max() ?? 0 }
        /// `current` against the first day inside the window, in kilograms.
        var change: Double { current - (points.first?.value ?? 0) }
        let newRecord: Bool
        var id: String { name }
    }

    /// Weeks the key lifts look back over.
    static let liftWindowWeeks = 8

    /// Lifts whose logged weight is the machine's counterweight, so less is
    /// stronger: an estimated max or a "record" on them reads backwards.
    /// (Assisted Pistol Squat and Assisted Nordic Curl are bodyweight/band,
    /// logged without a load.)
    static let counterweightLifts: Set<String> = ["Assisted Dip", "Machine Pull-Up"]

    let sessions: [WorkoutSession]
    /// Workouts a week from the plan, the number Today counts against. Nil
    /// when the profile sets none; a streak then counts weeks with any
    /// workout.
    let goal: Int?
    private let pastGoals: [WorkoutStore.PastGoal]
    private let bodyKg: Double
    let now: Date
    private let calendar: Calendar
    private let byWeek: [Date: Week]
    /// Whether the user paused a week, given any day of it.
    private let isPaused: (Date) -> Bool

    init(sessions: [WorkoutSession], profile: UserProfile?, pastGoals: [WorkoutStore.PastGoal] = [],
         now: Date = Date(), calendar: Calendar = .current,
         isPaused: @escaping (Date) -> Bool = { _ in false }) {
        let logged = sessions.filter(\.hasCompletedSets)
        self.sessions = logged
        self.now = now
        self.calendar = calendar
        self.isPaused = isPaused
        goal = profile?.weeklyGoal
        self.pastGoals = pastGoals
        bodyKg = profile?.weightKg ?? 70
        var buckets: [Date: Week] = [:]
        for session in logged {
            guard let start = calendar.dateInterval(of: .weekOfYear, for: session.day)?.start else { continue }
            let week = buckets[start]
            buckets[start] = Week(start: start, workouts: (week?.workouts ?? 0) + 1,
                                  sets: (week?.sets ?? 0) + session.completedSetCount,
                                  volume: (week?.volume ?? 0) + session.volume)
        }
        byWeek = buckets
    }

    /// The goal the week beginning at `start` was trained toward. A change
    /// counts from the week it was made in; the day's slack keeps that week
    /// itself after a flight across time zones.
    func goal(ofWeek start: Date) -> Int? {
        guard let past = pastGoals.first(where: { start.addingTimeInterval(86_400) < $0.until }) else { return goal }
        return past.workouts
    }

    /// What a week needs to count toward the streak.
    func target(ofWeek start: Date) -> Int { goal(ofWeek: start) ?? 1 }

    var today: Date { calendar.startOfDay(for: now) }

    func weekInterval(_ offset: Int) -> DateInterval {
        let date = calendar.date(byAdding: .weekOfYear, value: offset, to: now) ?? now
        return calendar.dateInterval(of: .weekOfYear, for: date) ?? DateInterval(start: date, duration: 0)
    }

    /// Half-open: a week's `end` is the next week's first day at 00:00 — the
    /// very `day` of a workout on that day — which `DateInterval.contains`
    /// would count in both weeks.
    static func contains(_ interval: DateInterval, _ day: Date) -> Bool {
        day >= interval.start && day < interval.end
    }

    func week(_ offset: Int) -> Week {
        let start = weekInterval(offset).start
        return byWeek[start] ?? Week(start: start, workouts: 0, sets: 0, volume: 0)
    }

    /// The last `count` weeks, oldest first, this week last.
    func weeks(_ count: Int) -> [Week] {
        (0..<count).reversed().map { week(-$0) }
    }

    /// Last week up to the same weekday as today, so a week in progress is
    /// set against the same days rather than a whole week.
    var lastWeekToDate: Week {
        let interval = weekInterval(-1)
        let cutoff = calendar.startOfDay(-6, from: today)
        let days = sessions.filter { $0.day >= interval.start && $0.day < cutoff }
        return Week(start: interval.start, workouts: days.count,
                    sets: days.reduce(0) { $0 + $1.completedSetCount },
                    volume: days.reduce(0) { $0 + $1.volume })
    }

    var trainedDays: Set<Date> {
        Set(sessions.map { calendar.startOfDay(for: $0.day) })
    }

    /// Weeks in a row that met the goal. This week counts once it is met;
    /// until then the run is counted up to last week, so it isn't broken
    /// mid-week. A paused week that missed the goal is stepped over: it
    /// neither counts nor ends the run (2026-12-23). `onGoal` is false once
    /// one of them had no goal, when any workout was enough.
    var streak: (weeks: Int, onGoal: Bool) {
        func isMet(_ week: Week) -> Bool { week.workouts >= target(ofWeek: week.start) }
        var offset = isMet(week(0)) ? 0 : -1
        var run = 0, onGoal = true
        while offset > -520 {
            let week = week(offset)
            if isMet(week) {
                run += 1
                if goal(ofWeek: week.start) == nil { onGoal = false }
            } else if !isPaused(week.start) {
                break
            }
            offset -= 1
        }
        return (run, onGoal)
    }

    /// Exercises with a record set this week, by name.
    var newRecordsThisWeek: [String] { recordSetsThisWeek.keys.sorted() }

    /// This week's records with the set behind each, the last that raised it.
    var recordSetsThisWeek: [String: LoggedSet] {
        let interval = weekInterval(0)
        let thisWeek = sessions.filter { Self.contains(interval, $0.day) }.sorted { $0.day < $1.day }
        let names = Set(thisWeek.flatMap { $0.exercises.filter { !$0.completedSets.isEmpty }.map(\.exerciseName) })
            .subtracting(Self.counterweightLifts)
        var records: [String: LoggedSet] = [:]
        for name in names {
            let ids = PerformanceHistory.recordSetIDs(for: name, in: sessions)
            for session in thisWeek {
                for exercise in session.exercises where exercise.exerciseName == name {
                    for set in exercise.completedSets where ids.contains(set.id) {
                        records[name] = LoggedSet(weight: set.weight, reps: set.reps, day: session.day)
                    }
                }
            }
        }
        return records
    }

    /// The loaded lifts trained on the most days in the last eight weeks
    /// (at least two, so each has a trend), up to `limit`; ties go to the
    /// heavier lift. Timed holds and counterweight machines are left out.
    func keyLifts(limit: Int = 4) -> [KeyLift] {
        let windowStart = calendar.startOfDay(-7 * Self.liftWindowWeeks, from: today)
        var best: [String: [Date: Double]] = [:], loads: [String: [Date: Double]] = [:]
        for session in sessions where session.day >= windowStart {
            for exercise in session.exercises where !exercise.isTimed
                && !Self.counterweightLifts.contains(exercise.exerciseName) {
                for set in exercise.completedSets {
                    guard let estimate = PerformanceHistory.estimatedMax(weight: set.weight, reps: set.reps) else { continue }
                    best[exercise.exerciseName, default: [:]][session.day] =
                        max(best[exercise.exerciseName]?[session.day] ?? 0, estimate)
                    let load = Self.movesBody(exercise.exerciseName)
                        ? PerformanceHistory.estimatedMax(weight: (set.weight ?? 0) + bodyKg, reps: set.reps) ?? estimate : estimate
                    loads[exercise.exerciseName, default: [:]][session.day] =
                        max(loads[exercise.exerciseName]?[session.day] ?? 0, load)
                }
            }
        }
        let ranked = best.filter { $0.value.count >= 2 }
            .map { name, days in
                (name: name, points: days.sorted { $0.key < $1.key }.map { (day: $0.key, value: $0.value) })
            }
            .sorted { ($0.points.count, $0.points.last?.value ?? 0, $1.name) > ($1.points.count, $1.points.last?.value ?? 0, $0.name) }
            .prefix(limit)
        let thisWeek = weekInterval(0)
        return ranked.map { lift in
            let ids = PerformanceHistory.recordSetIDs(for: lift.name, in: sessions)
            let newRecord = sessions.contains { session in
                Self.contains(thisWeek, session.day) && session.exercises.contains {
                    $0.exerciseName == lift.name && $0.completedSets.contains { ids.contains($0.id) }
                }
            }
            return KeyLift(name: lift.name, points: lift.points,
                           loads: (loads[lift.name] ?? [:]).sorted { $0.key < $1.key }.map { (day: $0.key, value: $0.value) },
                           newRecord: newRecord)
        }
    }

    /// Whether the logged weight is only what was added to the body's own: a
    /// belt on pull-ups and dips, a plate on push-ups and sit-ups.
    private static func movesBody(_ name: String) -> Bool {
        ExerciseCatalog.isBodyweight(name) || ExerciseCatalog.exercise(named: name)?.equipment == "DIP BELT"
            || ["Weighted Sit-Up", "Weighted Decline Sit-Up"].contains(name)
    }
}
