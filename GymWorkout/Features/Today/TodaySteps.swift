//
//  TodaySteps.swift
//  GymWorkout
//
//  Today's actions in the member's order (`DayRoutine.line`, 2026-12-24):
//  what each one stands at now, and the one to do next.
//
//  What comes next, on the member's own order:
//  1. A workout under way.
//  2. At a meal's time (`MealSchedule.due`) that meal; anything standing
//     before it in the list goes first until about halfway through its
//     window, when the meal's own nudge would come. So an evening workout
//     set before dinner leads at 17:20, and dinner at 19:15.
//  3. Else the first action not done that can be done now. A night's sleep
//     and a weigh-in are for the morning, a weigh-in with a reminder of its
//     own for the time of that. What stands after a meal still to come
//     waits for it, except the workout, which only waits for dinner.
//  4. Else the next meal; then a number at the top still short of its goal,
//     water before steps: the day isn't whole without them (`Journey`).
//  5. With all of it done, the whole day.
//
//  Only what the member uses leads: meals when any was logged this week, a
//  night when one was logged by hand, a weigh-in a few mornings a week. The
//  rest stays on the line, ready to log. A new member is led by the meals.
//
//  A meal logged that isn't on the line still shows, in its place.
//
//  After midnight, until the member's own day is over, all of the line is
//  still the evening's: its meals, its workout, its ticks.
//

import SwiftUI

// MARK: - Names and symbols

extension DayRing {
    var title: String {
        switch self {
        // Protein for a member who hides calorie numbers (`FoodRing`).
        case .food: return BalanceSettings.shared.hidesCalories ? FoodMacro.protein.name : String(localized: "Calories")
        case .water: return String(localized: "Water", comment: "Journey: an action's name")
        case .steps: return String(localized: "Steps", comment: "Journey: an action's name")
        }
    }

    var symbol: String {
        switch self {
        case .food: return "fork.knife"
        case .water: return "drop.fill"
        case .steps: return "figure.walk"
        }
    }
}

extension DayRoutine {
    /// Nil for one of the member's own that was deleted.
    func title(of task: DayTask) -> String? {
        switch task {
        case .sleep: return String(localized: "Sleep", comment: "Dock: log last night's sleep")
        case .weighIn: return String(localized: "Weigh-in", comment: "Journey: an action's name")
        case .workout: return String(localized: "Workout", comment: "Journey: an action's name")
        case .stretch: return String(localized: "Stretch")
        case .meal(let slot): return slot.title
        case .own(let id): return ownTask(id)?.name
        }
    }

    func symbol(of task: DayTask) -> String {
        switch task {
        case .sleep: return "bed.double.fill"
        case .weighIn: return "scalemass.fill"
        case .workout: return "dumbbell.fill"
        case .stretch: return "figure.flexibility"
        case .meal(let slot): return slot.symbol
        case .own(let id): return ownTask(id)?.symbol ?? OwnTask.symbols[0]
        }
    }

    func title(of item: JourneyItem) -> String? {
        switch item {
        case .ring(let ring): return ring.title
        case .task(let task): return title(of: task)
        }
    }
}

// MARK: - A step

/// One action on Today's line, as it stands.
struct TodayStep: Identifiable, Equatable {
    enum State: Equatable {
        case done
        /// Done, short of its goal: a night under it.
        case missed
        case todo
        /// Not asked for now: a rest day, a meal whose time has passed.
        case quiet
    }

    let task: DayTask
    var state: State
    var name: String
    var symbol: String
    /// "7 h 02", "641 kcal"; before it's done, what it will take.
    var value: String?
    /// Begun and not finished: how much of it, for a workout.
    var share: Double?
    /// A logged meal's picture.
    var photo: UUID?
    /// What was logged for it here, each with an id of its own, so the line
    /// can tell a new one from those it has shown (`TodayStamps`).
    var entries: Set<String> = []

    var id: String { task.id }
    var isDone: Bool { state == .done || state == .missed }
}

// MARK: - The line

struct TodaySteps {
    enum Next: Hashable {
        case step(DayTask)
        case water, walk
        case wholeDay
    }

    let steps: [TodayStep]
    /// Nil when nothing is left to do and nothing counted today.
    let next: Next?
    /// The next thing is a meal, and it's its time.
    let isMealTime: Bool
    /// Nothing was logged before today.
    let isFirstDay: Bool
    /// How much of the day is done, the numbers at the top included, 0...1;
    /// 1 only once the day is whole.
    let share: Double

    /// - Parameters:
    ///   - clock: the moment the day is worked out for.
    ///   - held: steps done a moment ago that the line hasn't shown yet:
    ///     they count as still to do.
    init(metrics m: TodayMetrics, store: WorkoutStore, daily: DailyStore, today: JourneyDay?, at clock: Date,
         held: Set<String> = []) {
        let calendar = Calendar.current
        let settings = BalanceSettings.shared
        let routine = daily.routine
        let schedule = MealSchedule.shared
        let day = schedule.wakingDay(containing: clock)
        let windows = day.windows
        let minute = day.minute(of: clock, calendar: calendar)
        let startOfToday = calendar.startOfDay(for: clock)
        /// After midnight, last night's waking day not over: the line is
        /// still the evening's, and only its late dinner can be next.
        let isNight = day.midnight < startOfToday
        let shownDay = DailyStore.tickDay(at: clock)
        let shownKey = DayKey.make(shownDay, calendar: calendar)
        let first = [daily.firstLogDay, store.trainedDays.min().map { calendar.startOfDay(for: $0) }].compactMap { $0 }.min()
        isFirstDay = first.map { $0 >= startOfToday } ?? true
        let isNew = first.map { calendar.days(from: $0, to: startOfToday) < 3 } ?? true

        // MARK: What each one stands at

        // The waking day's meals; a snack logged just after midnight counts
        // on the calendar day too, where the calories above have it.
        let shownMeals = daily.meals.filter { meal in
            !held.contains(DayTask.meal(meal.mealSlot).id)
                && (day.range.contains(meal.date) || (meal.mealSlot == .snack && calendar.isDate(meal.date, inSameDayAs: clock)))
        }
        let due = schedule.due(at: clock, meals: shownMeals, line: routine.line)

        func window(_ slot: MealSlot) -> MealWindows.Window? {
            switch slot {
            case .breakfast: return windows.breakfast
            case .lunch: return windows.lunch
            case .dinner: return windows.dinner
            case .snack: return nil
            }
        }

        func step(_ task: DayTask) -> TodayStep {
            TodayStep(task: task, state: .todo, name: routine.title(of: task) ?? "", symbol: routine.symbol(of: task))
        }

        func meal(_ slot: MealSlot) -> TodayStep {
            var step = step(.meal(slot))
            let logged = shownMeals.filter { $0.mealSlot == slot }
            if logged.isEmpty {
                if let window = window(slot), minute >= window.end { step.state = .quiet }
                if step.state == .todo, let guide = Self.guide(slot, calories: m.calories) {
                    step.value = String(localized: "~\(guide) kcal", comment: "Food card: the plan's share for a meal, as a guide: ~505 kcal")
                }
            } else {
                step.state = .done
                step.value = String(localized: "\(logged.reduce(0) { $0 + $1.kcal }) kcal",
                                    comment: "Food card: what a logged meal of the day adds up to: 650 kcal")
                step.photo = logged.last { MealPhotoStore.photo(for: $0.id) != nil }?.id
                step.entries = Set(logged.map { "\(step.id)/\($0.id.uuidString)" })
            }
            if settings.hidesCalories { step.value = nil }
            return step
        }

        func sleep() -> TodayStep {
            var step = step(.sleep)
            if isNight { step.state = .quiet }
            guard !held.contains(step.id),
                  let minutes = m.lastNightMinutes
                    ?? BalanceScore.loggedNight(on: m.now, daily: daily, estimates: settings.estimatesSleep) else { return step }
            // By the same line as on Progress, and not judged where Balance
            // was asked not to (shift work, a new baby).
            step.state = !settings.scoresSleep || minutes >= BalanceScore.sleepFull(goal: m.sleepGoalMinutes) ? .done : .missed
            step.value = HealthFormat.sleep(minutes: minutes)
            if m.lastNightMinutes == nil, let log = daily.sleepLog(on: m.now) { step.entries = ["\(step.id)/\(log.id.uuidString)"] }
            return step
        }

        func weighIn() -> TodayStep {
            var step = step(.weighIn)
            if isNight { step.state = .quiet }
            guard !held.contains(step.id),
                  let entry = daily.weights.last(where: { calendar.isDate($0.date, inSameDayAs: m.now)
                      || calendar.isDate($0.date, inSameDayAs: shownDay) }) else { return step }
            step.state = .done
            step.value = store.unit.bodyWeight(entry.kg)
            step.entries = ["\(step.id)/\(entry.id.uuidString)"]
            return step
        }

        /// The evening's workout after midnight; the new day's waits for
        /// the morning.
        func eveningWorkout() -> TodayStep {
            var step = step(.workout)
            step.state = .quiet
            guard let session = store.session(on: shownDay), session.hasCompletedSets else { return step }
            let sets = session.exercises.flatMap(\.sets)
            let done = sets.count(where: \.isCompleted)
            guard session.completedAt != nil || done == sets.count, !held.contains(step.id) else {
                step.state = .todo
                step.value = Self.setsOf(done, sets.count)
                step.share = Self.shareOf(done, sets.count)
                return step
            }
            step.state = .done
            step.value = TrainingEnergy.length(of: session).map { HealthFormat.sleep(minutes: $0) } ?? TodayCount.sets(done)
            step.entries = ["\(step.id)/\(shownKey)"]
            return step
        }

        func workout() -> TodayStep {
            if isNight, m.setsDone == 0 { return eveningWorkout() }
            var step = step(.workout)
            switch m.state {
            case .rest, .recovering:
                step.state = .quiet
                step.value = m.posterTitle
            case .planned, .recommended, .inProgress, .done:
                step.name = m.posterTitle
                if m.workoutDone, !held.contains(step.id) {
                    step.state = .done
                    step.value = m.workoutMinutes.map { HealthFormat.sleep(minutes: $0) } ?? TodayCount.sets(m.setsDone)
                    // What a Watch measured for it, when there is one.
                    if let kcal = m.sessionKcalMeasured, kcal > 0, !settings.hidesCalories {
                        step.value = [step.value, String(localized: "\(kcal) kcal", comment: "Food card: what a logged meal of the day adds up to: 650 kcal")]
                            .compactMap { $0 }.joined(separator: " · ")
                    }
                    step.entries = ["\(step.id)/\(DayKey.make(m.now, calendar: calendar))"]
                } else if m.setsDone > 0 {
                    step.value = Self.setsOf(m.setsDone, m.setsPlanned)
                    step.share = Self.shareOf(m.setsDone, m.setsPlanned)
                } else {
                    let sets = m.posterExercises.reduce(0) { $0 + $1.sets.count }
                    if sets > 0 { step.value = TodayCount.sets(sets) }
                }
            }
            return step
        }

        func ticked(_ task: DayTask) -> TodayStep {
            var step = step(task)
            if daily.isTicked(task, on: shownDay), !held.contains(step.id) {
                step.state = .done
                step.entries = ["\(step.id)/\(shownKey)"]
            }
            return step
        }

        var steps = routine.line.map { task in
            switch task {
            case .sleep: return sleep()
            case .weighIn: return weighIn()
            case .workout: return workout()
            case .stretch, .own: return ticked(task)
            case .meal(let slot): return meal(slot)
            }
        }
        // A meal logged that isn't on the line, after the meals before it.
        let usual: [MealSlot] = [.breakfast, .lunch, .snack, .dinner]
        for slot in usual where !routine.line.contains(.meal(slot)) && shownMeals.contains(where: { $0.mealSlot == slot }) {
            let before = usual.prefix { $0 != slot }.map { DayTask.meal($0) }
            let place = steps.lastIndex { before.contains($0.task) }.map { $0 + 1 } ?? steps.firstIndex { !$0.isDone } ?? steps.count
            steps.insert(meal(slot), at: place)
        }
        self.steps = steps

        // MARK: What comes next

        let todo = steps.filter { $0.state == .todo }.map(\.task)
        let weekAgo = calendar.startOfDay(-7, from: startOfToday)
        let logsFood = isNew || daily.meals.last.map { $0.date >= weekAgo } == true
        let logsSleep = daily.sleepLogs.last.map { $0.day >= DayKey.make(weekAgo, calendar: calendar) } == true
        // "A few mornings a week": not the day after the last one, and not
        // for a member who has stopped weighing in.
        let sinceWeighIn = daily.latestWeight.map { calendar.days(from: $0.date, to: m.now) }
        let weighsIn = !isNew && sinceWeighIn.map { (2...14).contains($0) } == true
        let isMorning = !isNight && minute >= windows.wake - 180 && minute < windows.wake + 300
        let mealDue = logsFood ? due : nil

        func isOpen(_ task: DayTask) -> Bool {
            switch task {
            case .workout, .stretch, .own: return !isNight
            case .sleep: return isMorning && (logsSleep || (isNew && mealDue == nil))
            case .weighIn:
                guard !isNight, m.weighInReminderOn else { return isMorning && (weighsIn || (isNew && mealDue == nil)) }
                // From an hour before its reminder, a morning one from the
                // morning on, until it no longer counts.
                let reminder = daily.weighInReminder.hour * 60 + daily.weighInReminder.minute
                return m.weighInCounts && (minute >= reminder - 60 || (isMorning && reminder < windows.wake + 300))
            case .meal(let slot): return slot == mealDue
            }
        }

        var next: DayTask?
        var isMealTime = false
        if m.state == .inProgress, todo.contains(.workout) {
            next = .workout
        } else if let mealDue, let place = todo.firstIndex(of: .meal(mealDue)) {
            let nudges = NudgePlanner.mealNudgeMinutes(day.times)
            let leads: Bool
            switch mealDue {
            case .breakfast: leads = minute >= nudges.breakfast
            case .lunch: leads = minute >= nudges.lunch
            case .dinner: leads = minute >= nudges.dinner
            case .snack: leads = false
            }
            next = leads ? .meal(mealDue) : todo[..<place].first(where: isOpen) ?? .meal(mealDue)
            isMealTime = next == .meal(mealDue)
        } else {
            /// The first meal still to come today.
            var ahead: DayTask?
            for task in todo {
                if case .meal(let slot) = task {
                    if logsFood, ahead == nil, let window = window(slot), minute < window.start { ahead = task }
                } else if isOpen(task), ahead == nil || (task == .workout && ahead != .meal(.dinner)) {
                    next = task
                    break
                }
            }
            next = next ?? ahead
        }
        self.isMealTime = isMealTime

        let asksWater = routine.rings.contains(.water) && m.waterCounts
        let asksSteps = routine.rings.contains(.steps) && m.stepsKnown && m.showsHealth
        let isWhole = today?.allDone == true && held.isEmpty
        if let next {
            self.next = .step(next)
        } else if isNight {
            self.next = nil
        } else if asksWater, !m.waterReached {
            self.next = .water
        } else if asksSteps, !m.stepsReached {
            self.next = .walk
        } else {
            self.next = isWhole ? .wholeDay : nil
        }

        let counted = steps.filter { $0.state != .quiet }
        let all = counted.count + (asksWater ? 1 : 0) + (asksSteps ? 1 : 0)
        let done = counted.count(where: \.isDone) + (asksWater && m.waterReached ? 1 : 0) + (asksSteps && m.stepsReached ? 1 : 0)
        // The week row's day is the new one after midnight, still empty.
        share = isWhole ? 1 : all == 0 || isNight ? 0 : min(0.95, Double(done) / Double(all))
    }

    /// "12/30 sets"
    private static func setsOf(_ done: Int, _ planned: Int) -> String {
        String(localized: "\(done)/\(planned) sets", comment: "Today ring: sets done of planned, 12/30 sets")
    }

    /// Never whole: that's a workout done.
    private static func shareOf(_ done: Int, _ planned: Int) -> Double {
        min(0.95, Double(done) / Double(max(planned, 1)))
    }

    /// The plan's share for a meal, to the nearest 5: 505.
    static func guide(_ slot: MealSlot, calories: Int?) -> Int? {
        calories.map { Int((Double($0) * slot.share / 5).rounded()) * 5 }
    }
}
