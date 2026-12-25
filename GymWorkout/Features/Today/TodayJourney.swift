//
//  TodayJourney.swift
//  GymWorkout
//
//  The days behind Today (2026-11-27, the owner's UX overhaul): what each
//  day asked for, what was done of it, which days are whole, and how many
//  in a row. Since 2026-12-24 the week row at the top of Today draws them
//  (`TodayWeekRow`), and a day asks for what the member's own list had on
//  it that day (`DayRoutine`).
//
//  What counts, as before: water unless the amount is the doctor's, the
//  workout on a training day, the weigh-in while its reminder is on, steps
//  once Apple Health has a count. Meals count once logged and are never a
//  miss; a night's sleep isn't asked for. An action ticked by hand (a
//  stretch, the member's own) counts from the day after it was added, and
//  on that day once it's done.
//
//  A day gone by keeps its result (`DailyStore.livedDays`): it is judged
//  once, by the goals and training days of the time, and a new water target
//  or another split never takes a day out of the streak. For two more days
//  a late log or a Watch that syncs late can still add to it.
//
//  Worked out on the phone from what Today already reads; nothing is sent.
//

import SwiftUI

// MARK: - A day

/// One thing a day can ask for: a number at the top or an action.
enum JourneyItem: Hashable {
    case ring(DayRing)
    case task(DayTask)

    var id: String {
        switch self {
        case .ring(let ring): return ring.id
        case .task(let task): return task.id
        }
    }

    init?(id: String) {
        if let ring = DayRing(id: id) {
            self = .ring(ring)
        } else if let task = DayTask(id: id) {
            self = .task(task)
        } else {
            return nil
        }
    }
}

struct JourneyDay: Identifiable, Equatable {
    let date: Date
    let isToday: Bool
    let isFuture: Bool
    /// Before anything was logged here: neither done nor missed.
    let beforeStart: Bool
    /// In a week the member paused (sick, travelling): never a miss.
    var isPaused = false
    var done: [JourneyItem] = []
    var missed: [JourneyItem] = []
    /// Of those missed, the ones begun: some water, some steps. The rest
    /// have nothing logged.
    var short: Set<JourneyItem> = []
    var id: Date { date }

    var total: Int { done.count + missed.count }
    var progress: Double { total == 0 ? 0 : Double(done.count) / Double(total) }
    var allDone: Bool { total > 0 && missed.isEmpty }
    /// Something is known of it.
    var hasLog: Bool { !done.isEmpty || !short.isEmpty }
}

// MARK: - The days

struct Journey {
    /// Whole weeks, oldest first, in the locale's order; the last one holds
    /// today and the days to come.
    let weeks: [[JourneyDay]]
    /// Days in a row, ending yesterday or today, with everything done. A
    /// day that asked for nothing neither adds to it nor breaks it, nor
    /// does one in a paused week.
    let streak: Int
    /// Days gone by whose result isn't kept yet, or has changed since
    /// (`DailyStore.keepLived`).
    let unkept: [String: [String]]

    private let schedule: TrainingSchedule?
    private let split: [ProgramAdvisor.SplitDay]

    /// How far back the week row goes, and how far the streak is counted.
    private static let longestLook = 12
    private static let longestStreak = 1_100
    /// How long a day can still gain something, in days.
    private static let settles = 2

    init(store: WorkoutStore, daily: DailyStore, health: AppleHealth, metrics m: TodayMetrics) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: m.now)
        let schedule = ProgramAdvisor.schedule(for: store.profile)
        let split = ProgramAdvisor.days(for: store.profile)
        self.schedule = schedule
        self.split = split
        let routine = daily.routine
        let trained = Set(store.trainedDays.map { calendar.startOfDay(for: $0) })
        let first = [daily.firstLogDay, trained.min()].compactMap { $0 }.min()
        // Steps not read yet would pass for steps not asked for.
        let isRead = m.healthAccess != .asked || m.showsHealth

        // MARK: Days gone by

        let age = first.map { calendar.days(from: $0, to: today) } ?? 0
        /// Results worked out now, by day key.
        var fresh: [String: [String]] = [:]
        var unkept: [String: [String]] = [:]
        if age > 0 {
            let oldest = min(age, Self.longestStreak)
            // The newest day with a kept result: every day before it has one.
            var back = 1
            var due: [(key: String, date: Date)] = []
            while back <= oldest {
                let date = calendar.startOfDay(-back, from: today)
                let key = DayKey.make(date, calendar: calendar)
                if back > Self.settles, daily.livedDays[key] != nil { break }
                due.append((key, date))
                back += 1
            }
            let log = DayLog(daily: daily, health: m.showsHealth ? health : nil, from: due.last?.date ?? today, calendar: calendar)
            for (key, date) in due {
                let kept = daily.livedDays[key]
                // A kept day has its misses: only what was done since counts.
                let asksWorkout = kept == nil && !trained.contains(date)
                    && Self.trains(on: date, schedule: schedule, split: split, calendar: calendar)
                    // Two weeks back at most: each look goes through every set.
                    && !(calendar.days(from: date, to: today) <= 14
                         && Self.wasRecovering(on: date, store: store, trained: trained, calendar: calendar))
                let live = Self.result(of: date, key: key, log: log, routine: routine, metrics: m, trained: trained,
                                       asksWorkout: asksWorkout)
                let result = kept.map { Self.adding(live, to: $0, routine: routine) } ?? live
                fresh[key] = result
                if isRead, daily.livedDays[key] != result { unkept[key] = result }
            }
        }
        self.unkept = unkept
        func result(_ key: String) -> [String]? { fresh[key] ?? daily.livedDays[key] }

        // MARK: Today

        let key = DayKey.make(today, calendar: calendar)
        var now = JourneyDay(date: today, isToday: true, isFuture: false, beforeStart: false,
                             isPaused: daily.isPaused(week: today))
        func add(_ item: JourneyItem, _ isDone: Bool) {
            if isDone { now.done.append(item) } else { now.missed.append(item) }
        }
        func add(_ ring: DayRing, counts: Bool, done: Bool) {
            guard counts, routine.asked(for: ring, on: key), done || !routine.began(ring, on: key) else { return }
            add(.ring(ring), done)
        }
        /// An action is there once done, whatever the list says.
        func add(_ task: DayTask, counts: Bool, done: Bool) {
            guard done || (counts && routine.asked(for: task, on: key) && !routine.began(task, on: key)) else { return }
            add(.task(task), done)
        }
        add(.water, counts: m.waterCounts, done: m.waterReached)
        add(.steps, counts: m.showsHealth && m.stepsToday != nil, done: m.stepsReached)
        for meal in Set(daily.meals(on: m.now).map(\.mealSlot)).sorted(by: Self.earlier) { add(.task(.meal(meal)), true) }
        // Without a schedule every day may be a training day: then it only
        // counts once something is planned.
        add(.workout, counts: m.setsPlanned > 0
                || (m.state != .recovering && Self.trains(on: today, schedule: schedule, split: split, calendar: calendar)),
            done: m.workoutDone)
        add(.weighIn, counts: m.weighInCounts, done: m.weighedIn)
        add(.stretch, counts: true, done: daily.isTicked(.stretch, on: today))
        for task in routine.ownTasks(on: key) { add(.own(task.id), counts: true, done: daily.isTicked(.own(task.id), on: today)) }

        // MARK: The weeks

        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: today).map { calendar.startOfDay(for: $0.start) } ?? today
        var weeksBack = 0
        if let first, first < thisWeek {
            weeksBack = min(Self.longestLook, (calendar.days(from: first, to: thisWeek) + 6) / 7)
        }
        let start = calendar.startOfDay(-7 * weeksBack, from: thisWeek)
        // The kept results don't say how far a miss got.
        var water: [Date: Int] = [:]
        for entry in daily.water where entry.date >= start { water[calendar.startOfDay(for: entry.date), default: 0] += entry.ml }
        var steps: [Date: Int] = [:]
        if m.showsHealth {
            for day in health.allDailySteps where day.day >= start { steps[calendar.startOfDay(for: day.day)] = Int(day.value.rounded()) }
        }
        weeks = (0...weeksBack).map { week in
            let isPaused = daily.isPaused(week: calendar.startOfDay(week * 7, from: start))
            return (0..<7).map { offset in
                let date = calendar.startOfDay(week * 7 + offset, from: start)
                if date == today { return now }
                var day = JourneyDay(date: date, isToday: false, isFuture: date > today,
                                     beforeStart: date < today && first.map { date < $0 } ?? true, isPaused: isPaused)
                guard !day.isFuture, !day.beforeStart else { return day }
                for id in result(DayKey.make(date, calendar: calendar)) ?? [] {
                    let isMissed = id.hasPrefix("-")
                    guard let item = JourneyItem(id: isMissed ? String(id.dropFirst()) : id) else { continue }
                    if isMissed { day.missed.append(item) } else { day.done.append(item) }
                }
                if day.missed.contains(.ring(.water)), water[date, default: 0] > 0 { day.short.insert(.ring(.water)) }
                if day.missed.contains(.ring(.steps)), steps[date, default: 0] > 0 { day.short.insert(.ring(.steps)) }
                return day
            }
        }

        // MARK: The streak

        // Back from yesterday until a day that wasn't whole.
        var count = now.allDone && isRead ? 1 : 0
        if age > 0 {
            for back in 1...min(age, Self.longestStreak) {
                let date = calendar.startOfDay(-back, from: today)
                guard let result = result(DayKey.make(date, calendar: calendar)), !result.isEmpty else { continue }
                if result.contains(where: { $0.hasPrefix("-") }) {
                    if daily.isPaused(week: date) { continue }
                    break
                }
                count += 1
            }
        }
        streak = count
    }

    var today: JourneyDay? { weeks.last?.first(where: \.isToday) }

    /// A training day on the member's schedule, dates set by hand included.
    func trains(on date: Date) -> Bool {
        Self.trains(on: date, schedule: schedule, split: split, calendar: .current)
    }

    private static func trains(on date: Date, schedule: TrainingSchedule?, split: [ProgramAdvisor.SplitDay],
                               calendar: Calendar) -> Bool {
        guard let schedule else { return false }
        if case .train = ProgramAdvisor.plan(on: date, schedule: schedule, days: split, calendar: calendar) { return true }
        return false
    }

    /// A training day with every suggested muscle still recovering to its
    /// end: Today said "Recovery day" and asked for no workout (review,
    /// 2026-12-24: the next morning it counted as missed). A workout planned
    /// by hand was asked for all the same.
    private static func wasRecovering(on date: Date, store: WorkoutStore, trained: Set<Date>, calendar: Calendar) -> Bool {
        // Nothing takes a week to recover.
        guard (1...7).contains(where: { trained.contains(calendar.startOfDay(-$0, from: date)) }),
              store.session(on: date)?.exercises.isEmpty != false else { return false }
        let evening = calendar.startOfDay(1, from: date).addingTimeInterval(-1)
        return TrainingPlanner(records: store.recoveryRecords(at: evening), now: evening,
                               rotation: ProgramAdvisor.rotation(for: store.profile)).recommended().isEmpty
    }

    /// How a day went, from what was logged on it: item ids, "-" before a miss.
    private static func result(of date: Date, key: String, log: DayLog, routine: DayRoutine, metrics m: TodayMetrics,
                               trained: Set<Date>, asksWorkout: Bool) -> [String] {
        var ids: [String] = []
        func add(_ id: String, _ isDone: Bool, asked: Bool) {
            if isDone { ids.append(id) } else if asked { ids.append("-" + id) }
        }
        /// Asked for that day, and not only put on the list then.
        func asked(_ task: DayTask) -> Bool { routine.asked(for: task, on: key) && !routine.began(task, on: key) }
        if m.waterCounts, routine.asked(for: .water, on: key) {
            add(DayRing.water.id, log.water[date, default: 0] >= m.waterTarget, asked: !routine.began(.water, on: key))
        }
        if let steps = log.steps[date], routine.asked(for: .steps, on: key) {
            add(DayRing.steps.id, steps >= m.stepsGoal, asked: !routine.began(.steps, on: key))
        }
        for meal in (log.meals[date] ?? []).sorted(by: earlier) { add(DayTask.meal(meal).id, true, asked: false) }
        // Trained counts whatever the list said; a miss only when asked.
        add(DayTask.workout.id, trained.contains(date), asked: asksWorkout && asked(.workout))
        // A skipped weigh-in is never a miss (a few mornings a week).
        add(DayTask.weighIn.id, log.weighIns.contains(date), asked: false)
        let ticked = log.ticks[key] ?? []
        for task in [DayTask.stretch] + routine.ownTasks(on: key).map({ .own($0.id) }) {
            add(task.id, ticked.contains(task.id), asked: asked(task))
        }
        return ids
    }

    /// The kept result with what was done since: a late log only ever adds.
    /// A tick made by hand is as the member has it now, gone where the day
    /// never asked for it; an action deleted since keeps its result.
    private static func adding(_ live: [String], to kept: [String], routine: DayRoutine) -> [String] {
        let done = live.filter { !$0.hasPrefix("-") }
        return kept.compactMap { id in
            let isMissed = id.hasPrefix("-")
            let name = isMissed ? String(id.dropFirst()) : id
            if let task = DayTask(id: name), task.isTicked, routine.title(of: task) != nil {
                return live.first { $0 == name || $0 == "-" + name }
            }
            return isMissed && done.contains(name) ? name : id
        } + done.filter { !kept.contains($0) && !kept.contains("-" + $0) }
    }

    private static func earlier(_ a: MealSlot, _ b: MealSlot) -> Bool {
        let order: [MealSlot] = [.breakfast, .lunch, .snack, .dinner]
        return (order.firstIndex(of: a) ?? 0) < (order.firstIndex(of: b) ?? 0)
    }
}

/// What the logs hold from a day on, by day, read once.
private struct DayLog {
    private(set) var water: [Date: Int] = [:]
    private(set) var steps: [Date: Int] = [:]
    private(set) var meals: [Date: Set<MealSlot>] = [:]
    private(set) var weighIns: Set<Date> = []
    /// Ids by day key.
    let ticks: [String: [String]]

    init(daily: DailyStore, health: AppleHealth?, from start: Date, calendar: Calendar) {
        for entry in daily.water where entry.date >= start {
            water[calendar.startOfDay(for: entry.date), default: 0] += entry.ml
        }
        for day in health?.allDailySteps ?? [] { steps[calendar.startOfDay(for: day.day)] = Int(day.value.rounded()) }
        for meal in daily.meals where meal.date >= start {
            meals[calendar.startOfDay(for: meal.date), default: []].insert(meal.mealSlot)
        }
        for weight in daily.weights where weight.date >= start { weighIns.insert(calendar.startOfDay(for: weight.date)) }
        ticks = daily.ticks
    }
}
