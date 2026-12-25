//
//  ProgressSnapshot.swift
//  GymWorkout
//
//  What each part of the Progress tab says (2026-12-23): its number, its
//  few words and its chart, worked out from the app's own engines so a
//  figure here is the same one Today, Train and the pillar pages show.
//  A tile on the front page and the page behind it read the same struct,
//  so they can't disagree.
//
//  Nothing here is saved, and Apple Health's numbers only pass through.
//

import SwiftUI

// MARK: - The week

/// Workouts against the week's plan, and the weeks before it.
struct ProgressWeek {
    enum State: Hashable {
        /// Never trained.
        case first
        /// None yet, with days enough for all of them.
        case waiting(Int)
        case toGo(Int)
        case reached
        case over(Int)
        /// Fewer days left than workouts.
        case late
        /// No day left to train on.
        case ended
        /// No training days set.
        case noGoal
        case paused
    }

    let insights: ProgressInsights
    let state: State
    let done: Int
    let goal: Int?
    /// Weeks in a row on goal; paused weeks don't break it.
    let streak: Int
    /// Each of them had a goal; without one a week counts with any workout.
    let streakOnGoal: Bool
    let lastWeek: Int
    /// The last twelve weeks, this one last.
    let bars: [ProgressColumn]
    /// Finished weeks among them that count (since the first workout, not
    /// paused), and how many met the goal. This week counts once it has.
    let judged: Int
    let met: Int
    /// Enough weeks to say how many met the goal.
    var isJudged: Bool { judged >= 3 }

    static let weekCount = 12

    init(store: WorkoutStore, daily: DailyStore, now: Date = Date()) {
        let calendar = Calendar.current
        let insights = ProgressInsights(sessions: store.sessions, profile: store.profile, pastGoals: store.pastGoals,
                                        now: now, isPaused: { daily.isPaused(week: $0) })
        self.insights = insights
        let done = insights.week(0).workouts
        self.done = done
        goal = insights.goal
        let run = insights.streak
        streak = run.weeks
        streakOnGoal = run.onGoal
        lastWeek = insights.week(-1).workouts
        let days = insights.trainedDays
        let firstDay = days.min()

        let week = insights.weekInterval(0)
        let left = calendar.days(from: insights.today, to: week.end)
        // One workout a day: today is gone once it has one.
        let open = max(0, left - (days.contains(insights.today) ? 1 : 0))
        if firstDay == nil {
            state = .first
        } else if daily.isPaused(week: now) {
            state = .paused
        } else if let goal = insights.goal {
            let missing = goal - done
            state = missing < 0 ? .over(-missing)
                : missing == 0 ? .reached
                : open == 0 ? .ended
                : missing > open ? .late
                : done == 0 ? .waiting(goal) : .toGo(missing)
        } else {
            state = .noGoal
        }

        // The week someone began in, on a Friday perhaps, is drawn but never
        // held against them.
        let firstWeek = firstDay.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start }
        let short = Date.FormatStyle.dateTime.day().month(.defaultDigits)
        var judged = 0, met = 0
        bars = insights.weeks(Self.weekCount).enumerated().map { index, week in
            let isNow = index == Self.weekCount - 1
            let end = calendar.startOfDay(7, from: week.start)
            let began = firstDay.map { end > $0 } ?? false
            let paused = daily.isPaused(week: week.start)
            // Each week by the goal it had, not by today's.
            let goal = insights.goal(ofWeek: week.start)
            let kind: ProgressColumn.Kind
            if !began || (paused && week.workouts < goal ?? 1) {
                kind = .empty
            } else if goal == nil {
                kind = isNow ? .latest : .past
            } else if week.workouts >= goal ?? 1 {
                kind = .reached
            } else {
                kind = isNow ? .running : week.start == firstWeek ? .past : .missed
            }
            if kind == .reached { met += 1 }
            if kind == .reached || kind == .missed { judged += 1 }
            let dates = ProgressDates.week(from: week.start)
            return ProgressColumn(id: week.start, value: Double(week.workouts), kind: kind,
                               goal: goal.map(Double.init),
                               label: isNow ? ProgressWords.thisWeek : index == 0 ? week.start.formatted(short) : nil,
                               isNow: isNow,
                               spoken: paused ? "\(dates): \(ProgressWords.paused)"
                                   : "\(dates): \(ProgressWords.workouts(week.workouts))")
        }
        self.judged = judged
        self.met = met
    }

    /// The front page's sentence, two lines at most.
    var headline: String {
        switch state {
        case .first:
            return String(localized: "Do your first workout",
                          comment: "Progress, under the empty week ring: someone who has never trained")
        case .waiting(let n):
            return String(localized: "\(n) workouts are waiting",
                          comment: "Progress, beside the week ring: none done yet this week and time for all of them; the week's goal, 1 or more")
        case .toGo(let n):
            return String(localized: "\(n) workouts to go",
                          comment: "Progress, beside the week ring: workouts left to the week's goal, 1 or more; say what they lead to where there is room: 1 workout to go")
        case .reached:
            return String(localized: "Weekly goal reached", comment: "Progress, beside the closed week ring")
        case .over(let n):
            return String(localized: "\(n) over your goal",
                          comment: "Progress, beside the week ring: workouts past the week's goal, 1 or more")
        case .late:
            return String(localized: "One more still counts",
                          comment: "Progress, beside the week ring: too few days left to reach the goal; friendly, one more workout is still worth it")
        case .ended:
            return String(localized: "Fresh start next week",
                          comment: "Progress, beside the week ring: the week is over and the goal wasn't reached; friendly")
        case .noGoal:
            return ProgressWords.workoutsThisWeek(done)
        case .paused:
            return ProgressWords.weekPaused
        }
    }

    /// "6-week streak" with its flame; nil under two weeks.
    var streakText: String? {
        guard streak >= 2 else { return nil }
        return String(localized: "\(streak)-week streak",
                      comment: "Progress, with a flame: weeks in a row that met the goal, 2 or more: 6-week streak")
    }

    /// "6 weeks in a row on target"; nil when some of them had no goal to be on.
    var streakSentence: String? {
        guard streak >= 2, goal != nil, streakOnGoal else { return nil }
        return String(localized: "progress.streak.onGoal", defaultValue: "\(streak) weeks in a row on target",
                      comment: "Progress: weeks in a row that met the goal, 2 or more, with the number in the sentence")
    }

    /// "Last week 4/4", while this week has nothing to say yet: against the
    /// goal it had, not today's.
    var lastWeekText: String? {
        guard case .waiting = state, lastWeek > 0,
              let goal = insights.goal(ofWeek: insights.week(-1).start) else { return nil }
        return String(localized: "Last week \(lastWeek)/\(goal)",
                      comment: "Progress, beside the week ring before the week's first workout: last week's workouts, then the goal: Last week 4/4")
    }

    /// How steady the last twelve weeks were; the workouts page's sentence.
    var steadiness: String {
        if case .noGoal = state {
            return streak >= 2
                ? String(localized: "You've trained \(streak) weeks in a row", comment: "Progress, workouts page, no weekly goal set: weeks in a row with a workout, 2 or more")
                : String(localized: "Set training days to get a weekly goal", comment: "Progress, workouts page: the training days aren't set, so the week has no goal")
        }
        guard insights.goal != nil, isJudged else { return headline }
        let share = Double(met) / Double(judged)
        // A month in a row on goal is steady too, whatever came before it.
        if share >= 0.75 || streak >= 4 {
            return String(localized: "You're very consistent", comment: "Progress, workouts page: at least three weeks in four met the goal, or the last four weeks in a row")
        }
        if share >= 0.5 {
            return String(localized: "You're fairly consistent", comment: "Progress, workouts page: half to three quarters of the weeks met the goal")
        }
        return String(localized: "Train more regularly to progress faster",
                      comment: "Progress, workouts page: fewer than half the weeks met the goal; friendly, training regularly matters most")
    }

    /// "3/4 workouts this week, 1 to go."
    var thisWeekSentence: String? {
        guard let goal else { return nil }
        switch state {
        case .first, .noGoal: return nil
        case .paused: return String(localized: "This week is paused.", comment: "Balance & results, VoiceOver")
        case .waiting, .late, .ended:
            return String(localized: "\(done)/\(goal) workouts this week.",
                          comment: "Progress, workouts page: this week's workouts, then the goal: 3/4 workouts this week.")
        case .toGo(let n):
            return String(localized: "\(done)/\(goal) workouts this week, \(n) to go.",
                          comment: "Progress, workouts page: this week's workouts, the goal, then how many are left to it: 3/4 workouts this week, 1 to go.")
        case .reached, .over:
            return String(localized: "\(done)/\(goal) workouts this week, goal reached.",
                          comment: "Progress, workouts page: this week's workouts, then the goal, met: 4/4 workouts this week, goal reached.")
        }
    }
}

// MARK: - Weight lifted

/// What was lifted week by week, and this week against the same days of last
/// week. In sets for someone who has never logged a weight.
struct ProgressLifted {
    let usesSets: Bool
    /// This week so far: kilograms, or sets.
    let now: Double
    /// Against last week's same days, 0.16 for 16% more; nil when those days
    /// had nothing.
    let change: Double?
    /// Something was lifted in an earlier week, so there's one to compare.
    let hasBefore: Bool
    let sets: Int
    let setsChange: Double?
    /// Up to the same day, as `change`.
    let lastWeekSets: Int
    /// The heaviest of the twelve weeks.
    let best: ProgressInsights.Week?
    let bars: [ProgressColumn]
    private let unit: WeightUnit

    init(insights: ProgressInsights, unit: WeightUnit) {
        self.unit = unit
        let usesSets = !insights.sessions.isEmpty && insights.sessions.allSatisfy { $0.volume <= 0 }
        self.usesSets = usesSets
        func value(_ week: ProgressInsights.Week) -> Double { usesSets ? Double(week.sets) : week.volume }
        let week = insights.week(0), before = insights.lastWeekToDate
        now = value(week)
        change = value(before) > 0 ? value(week) / value(before) - 1 : nil
        hasBefore = insights.sessions.contains { $0.day < week.start && (usesSets || $0.volume > 0) }
        sets = week.sets
        setsChange = before.sets > 0 ? Double(week.sets) / Double(before.sets) - 1 : nil
        lastWeekSets = before.sets
        let weeks = insights.weeks(ProgressWeek.weekCount)
        best = weeks.max { value($0) < value($1) }.flatMap { value($0) > 0 ? $0 : nil }
        let short = Date.FormatStyle.dateTime.day().month(.defaultDigits)
        bars = weeks.enumerated().map { index, week in
            let isNow = index == weeks.count - 1
            return ProgressColumn(id: week.start, value: value(week),
                               kind: week.workouts == 0 ? .empty : isNow ? .latest : .past,
                               label: isNow ? ProgressWords.thisWeek : index == 0 ? week.start.formatted(short) : nil,
                               isNow: isNow,
                               spoken: "\(ProgressDates.week(from: week.start)): \(Self.amount(value(week), usesSets: usesSets, unit: unit))")
        }
    }

    /// "29.3 t", "8,240 lb", "59 sets".
    func amount(_ value: Double) -> String { Self.amount(value, usesSets: usesSets, unit: unit) }

    private static func amount(_ value: Double, usesSets: Bool, unit: WeightUnit) -> String {
        usesSets ? ProgressWords.sets(Int(value.rounded())) : ProgressWords.lifted(value, unit: unit)
    }

    func thisWeek(_ value: Double) -> String {
        String(localized: "\(amount(value)) this week",
               comment: "Progress, workouts page: the weight lifted this week, or the sets done: 29.3 t this week")
    }

    var headline: String {
        if now <= 0 {
            return String(localized: "Nothing lifted yet this week", comment: "Progress, workouts page: no weight lifted yet this week; there may be sets done without one, so say weight, not sets")
        }
        guard hasBefore else { return ProgressWords.firstWeek }
        guard let change else {
            return String(localized: "Ahead of last week", comment: "Progress, workouts page: more lifted than by the same day last week")
        }
        if change >= 0.01 {
            return String(localized: "\(ProgressWords.percent(Int((change * 100).rounded()))) up on last week",
                          comment: "Progress, workouts page: this week's weight lifted against last week's same days: 16% up on last week")
        }
        if change > -0.01 { return String(localized: "Same as last week") }
        return String(localized: "Lighter than last week",
                      comment: "Progress, workouts page: less weight lifted than by the same day last week; neutral, a lighter week is fine")
    }

    /// Both weeks are counted to the same day.
    var detail: String? {
        now <= 0 || !hasBefore ? nil : String(localized: "Both weeks counted up to the same day.",
                                comment: "Progress, workouts page: under the comparison with last week: last week is counted only up to today's weekday")
    }

    /// More than by the same day last week, the same, or what last week had
    /// by then; nil when it had none.
    var setsStatus: ProgressStatus? {
        if let setsChange, setsChange >= 0.01 {
            return ProgressStatus(mark: .up, text: String(localized: "\(ProgressWords.percent(Int((setsChange * 100).rounded()))) more",
                                                          comment: "Progress, workouts page: this week's sets against last week's same days, beside a green arrow: 34% more"))
        }
        if let setsChange, setsChange > -0.01 {
            return ProgressStatus(text: String(localized: "progress.sets.same", defaultValue: "Same as last week",
                                               comment: "Progress, workouts page: under this week's sets on a small card, 18 characters at most; as many sets as by the same day last week"))
        }
        guard lastWeekSets > 0 else { return nil }
        return ProgressStatus(text: String(localized: "Last week: \(lastWeekSets)",
                                           comment: "Progress, workouts page: last week's sets up to the same day, a number"))
    }
}

// MARK: - Strength

/// How much stronger the main lifts are than eight weeks ago.
struct ProgressStrength {
    enum State: Hashable {
        case rated
        /// No loaded lift done on two days yet: one of the two, or none.
        case needsRepeat(done: Int)
        /// Trained, but never with a weight logged.
        case needsWeight
    }
    enum Trend: Hashable { case up, holding, down }

    let state: State
    let trend: Trend
    /// Main lifts, the most trained first.
    let lifts: [ProgressInsights.KeyLift]
    /// Their average change, 0.1 for 10%.
    let change: Double
    /// Weeks the change covers, 1...8.
    let weeks: Int
    /// The average change week by week, oldest first, from 0.
    let series: [Double]
    /// Exercises with a record this week.
    let records: Int

    init(insights: ProgressInsights) {
        let lifts = insights.keyLifts()
        self.lifts = lifts
        records = insights.newRecordsThisWeek.count
        guard let start = lifts.compactMap({ $0.points.first?.day }).min() else {
            change = 0
            weeks = 0
            series = []
            trend = .holding
            let cutoff = Calendar.current.startOfDay(-7 * ProgressInsights.liftWindowWeeks, from: insights.today)
            let loaded = insights.sessions.contains { session in
                session.day >= cutoff && session.exercises.contains { exercise in
                    !exercise.isTimed && exercise.completedSets.contains { ($0.weight ?? 0) > 0 }
                }
            }
            let ever = insights.sessions.contains { $0.volume > 0 }
            state = loaded ? .needsRepeat(done: 1)
                : insights.sessions.count >= 2 && !ever ? .needsWeight : .needsRepeat(done: 0)
            return
        }
        let calendar = Calendar.current
        let days = calendar.days(from: start, to: insights.today)
        let weeks = min(max(Int((Double(days) / 7).rounded()), 1), ProgressInsights.liftWindowWeeks)
        self.weeks = weeks
        // A lift not started yet stands at no change, so the last value is
        // the change the headline shows.
        series = (0...weeks).reversed().map { back in
            let day = calendar.date(byAdding: .day, value: -7 * back, to: insights.today) ?? insights.today
            let changes = lifts.map { $0.relativeChange(by: day) }
            return changes.reduce(0, +) / Double(changes.count)
        }
        let change = series.last ?? 0
        self.change = change
        // Judged by the whole percent the page shows. One light week isn't a
        // loss: down only once three weeks say so.
        let shown = { (change: Double) in (change * 100).rounded() }
        trend = shown(change) >= 1 ? .up
            : series.count >= 4 && series.suffix(3).allSatisfy({ shown($0) <= -1 }) ? .down : .holding
        state = .rated
    }

    var percent: String {
        change.formatted(.percent.precision(.fractionLength(0)).sign(strategy: .always(includingZero: false)))
    }

    var weeksText: String {
        String(localized: "progress.weeks.short", defaultValue: "\(weeks) wk",
               comment: "Progress, small beside a figure: a number of weeks, short, 1 to 12: 8 wk")
    }

    var verdict: ProgressStatus {
        switch trend {
        case .up: return ProgressStatus(mark: .reached, text: String(localized: "Getting stronger", comment: "Progress, strength: the main lifts went up"))
        case .holding: return ProgressStatus(text: ProgressWords.holding)
        case .down: return ProgressStatus(mark: .missed, text: String(localized: "Down a little", comment: "Progress, strength: the main lifts have been lower for three weeks"))
        }
    }

    /// The tile's line: this week's records first.
    var status: ProgressStatus {
        guard records == 0 else { return ProgressStatus(mark: .record, text: ProgressWords.recordsThisWeek(records)) }
        return verdict
    }

    var emptyText: String {
        state == .needsWeight
            ? String(localized: "Log weights to see your strength", comment: "Progress, strength: trained, but no set has a weight logged")
            : String(localized: "Repeat one lift to see progress", comment: "Progress, strength: no lift has been done on two days yet")
    }

    /// "All 4 main lifts are up.", "3 of 4 main lifts are up."
    func risen(unit: WeightUnit) -> String? {
        let up = lifts.filter { $0.shownChange(unit) >= 1 }.count
        guard up > 0 else { return nil }
        return up == lifts.count && up > 1
            ? String(localized: "All \(up) main lifts are up.", comment: "Progress, strength page: every main lift's estimated max went up, 2 to 4")
            : String(localized: "Main lifts up: \(up) of \(lifts.count).",
                     comment: "Progress, strength page: how many of the main lifts went up, then how many there are: Main lifts up: 3 of 4.")
    }
}

extension ProgressInsights.KeyLift {
    /// The change against the first day by the end of `day`, 0.1 for 10%:
    /// the better of the last two days done, as `current` reads it.
    func relativeChange(by day: Date) -> Double {
        guard let first = loads.first?.value, first > 0 else { return 0 }
        let best = loads.filter { $0.day <= day }.suffix(2).map(\.value).max()
        return best.map { $0 / first - 1 } ?? 0
    }

    /// The change in whole kilograms or pounds: between the two numbers as
    /// they're written, so "27 kg, up 1" never stands over "First day: 27 kg".
    func shownChange(_ unit: WeightUnit) -> Int {
        Int(unit.fromKilograms(current).rounded()) - Int(unit.fromKilograms(points.first?.value ?? current).rounded())
    }

    /// Week by week over `weeks`, for the row's small line.
    func weekly(_ weeks: Int, today: Date) -> [Double] {
        (0...max(weeks, 1)).reversed().map { back in
            relativeChange(by: Calendar.current.date(byAdding: .day, value: -7 * back, to: today) ?? today)
        }
    }
}

// MARK: - Muscles

/// Sets for each muscle against its weekly target, over the last 7 days, or
/// a week's average over 30: the rule Train's page scores with.
struct ProgressMuscles {
    struct Row: Identifiable, Hashable {
        enum State: Hashable { case reached, missed, running, helper }
        let group: MuscleGroup
        let sets: Double
        let state: State
        var id: MuscleGroup { group }
        /// Whole sets, rounded down: 9.5 of 10 isn't 10.
        var count: Int { Int(sets + 0.0001) }
    }

    let range: HealthTrendRange
    let target: Double
    /// The plan's muscles: the short ones first, then fewest sets first.
    let main: [Row]
    /// Muscles that only help in this plan; never judged.
    let others: [Row]
    let isEmpty: Bool
    /// The last seven days are a paused week's, or mostly.
    let isPaused: Bool
    private let chestHeads: [Double]

    init(input: BalanceInputs, range: HealthTrendRange = .week) {
        self.range = range
        let calendar = input.calendar, today = calendar.startOfDay(for: input.now)
        let current = BalanceScore.currentWindow(input)
        let firstDay = input.sessions.filter(\.hasCompletedSets).map { calendar.startOfDay(for: $0.day) }.min()
        let start: Date, scale: Double
        switch range {
        case .week:
            let paused = current.paused ? [] : current.pausedDays
            start = BalanceScore.dayStarts(current.window, calendar).first { !paused.contains($0) } ?? current.window.start
            target = BalanceScore.trainTarget(input, unpaused: BalanceScore.unpausedShare(current.window, paused, calendar))
            scale = 1
        case .month:
            let earliest = calendar.startOfDay(1 - range.days, from: today)
            start = max(earliest, firstDay ?? earliest)
            var days = 0, day = start
            while day <= today, days < 40 {
                if !input.daily.isPaused(week: day) { days += 1 }
                day = calendar.startOfDay(1, from: day)
            }
            target = BalanceScore.trainTarget(input)
            scale = 7 / Double(max(days, 7))
        }
        let target = target
        let totals = MuscleActivityCalculator().effectiveSets(from: input.sessions, start: start, end: current.window.end)
            .mapValues { $0 * scale }
        let isEmpty = totals.values.allSatisfy { $0 <= 0 }
        self.isEmpty = isEmpty
        let isPaused = range == .week && current.paused
        self.isPaused = isPaused
        // The first seven days of training are too early to call anything
        // missing; so is a paused week, or one without a single set.
        let isFirstWeek = firstDay.map { calendar.days(from: $0, to: today) < 7 } ?? true
        let isOpen = isFirstWeek || isPaused || isEmpty
        let planned = input.splitGroups.isEmpty ? Set(PresetProvider.trainableGroups) : input.splitGroups
        func row(_ group: MuscleGroup, isMain: Bool) -> Row {
            let sets = totals[group] ?? 0
            let state: Row.State = sets >= target ? .reached : !isMain ? .helper : isOpen ? .running : .missed
            return Row(group: group, sets: sets, state: state)
        }
        func inOrder(_ a: Row, _ b: Row) -> Bool {
            if (a.state == .reached) != (b.state == .reached) { return b.state == .reached }
            return a.sets == b.sets ? a.group.title < b.group.title : a.sets < b.sets
        }
        main = MuscleGroup.allCases.filter(planned.contains).map { row($0, isMain: true) }.sorted(by: inOrder)
        others = MuscleGroup.allCases.filter { !planned.contains($0) }.map { row($0, isMain: false) }.sorted(by: inOrder)
        chestHeads = MuscleActivityCalculator().chestSets(from: input.sessions, start: start, end: current.window.end)
    }

    var reached: Int { main.filter { $0.state == .reached }.count }
    /// The groups to train more, fewest sets first.
    var weak: [Row] { main.filter { $0.state == .missed } }

    /// The figure's colours: green on target, orange short of it, grey while
    /// it isn't judged and for helpers. Of a trained chest, the head no
    /// exercise reached stays unlit. With `only` a group, the others step
    /// back.
    func fills(only: MuscleGroup? = nil) -> [BodyRegion: Color] {
        var fills: [BodyRegion: Color] = [:]
        for row in main + others where row.sets > 0 || row.state == .missed {
            let color: Color
            switch row.state {
            case .reached: color = ProgressTone.reached
            case .missed: color = ProgressTone.missed
            case .running, .helper: color = ProgressTone.helper
            }
            for region in row.group.bodyRegions { fills[region] = only == nil || only == row.group ? color : color.opacity(0.22) }
        }
        if let only, fills[only.bodyRegions[0]] == nil {
            for region in only.bodyRegions { fills[region] = ProgressTone.helper }
        }
        if chestHeads.contains(where: { $0 > 0 }) {
            for (region, sets) in zip(BodyRegion.chestHeads, chestHeads) where sets <= 0 { fills[region] = nil }
        }
        return fills
    }

    func row(of group: MuscleGroup) -> Row? { (main + others).first { $0.group == group } }

    /// Nothing is judged yet, though something was trained: the first week,
    /// or a paused one.
    var waiting: String { isPaused ? ProgressWords.paused : ProgressWords.firstWeek }

    var allTrained: ProgressStatus {
        ProgressStatus(mark: .reached, text: String(localized: "All groups trained", comment: "Progress, muscles: every muscle in the plan reached its sets"))
    }

    /// In place of the number, without a single set.
    var emptyText: String {
        isPaused ? ProgressWords.paused
            : String(localized: "Train it, light it up", comment: "Progress, muscles: no sets in the last 7 days; the muscles on the figure light up once trained")
    }

    static var trainMore: String {
        String(localized: "Train more", comment: "Progress, muscles: a label over the name of the muscle that is short of sets")
    }

}

extension MuscleGroup {
    /// "Abs" for Abs & Core where a name has half a tile.
    var shortTitle: String {
        self == .abs ? String(localized: "muscleGroup.abs.pair", defaultValue: "Abs") : title
    }
}

// MARK: - Weight

struct ProgressWeight {
    enum State: Hashable {
        /// Never weighed in.
        case none
        /// Weigh-ins, not two weeks of them yet, or none lately.
        case waiting
        case rated
    }

    /// Which way the weight goes, against the plan.
    enum Verdict: Hashable {
        case unweighed, stale, few
        case reached, holding
        case steadyDown, slowDown, fastDown, backUp
        case steadyUp, slowUp, fastUp, slipping
        /// Holding is the plan: which way it moves, never good or bad.
        case down, up
    }

    let state: State
    let verdict: Verdict
    /// What the page opens on: the 7-day average, else the last weigh-in,
    /// else the profile's weight.
    let kg: Double?
    /// Nil once the average has a week without a weigh-in.
    let average: Double?
    /// The 7-day average on each day weighed, the last 90 days.
    let line: [(day: Date, kg: Double)]
    /// The plan's target weight, while it's the plan's goal.
    let target: Double?
    /// The average against a month ago.
    let monthly: Double?
    /// The month against the plan, by the rule the last two weeks are judged
    /// with.
    private let monthPace: BalanceResult.Pace?
    let latest: WeightEntry?

    init(store: WorkoutStore, daily: DailyStore, plan: NutritionPlan?, input: BalanceInputs) {
        let calendar = input.calendar, now = input.now
        let today = calendar.startOfDay(for: now)
        average = daily.trendWeight(at: now)
        kg = average ?? daily.latestWeight?.kg ?? store.profile?.weightKg
        let monthly = daily.trendChange(days: 30, at: now)
        self.monthly = monthly
        monthPace = plan.flatMap { plan in monthly.map { BalanceScore.pace($0 * 7 / 30, target: plan.weeklyChangeKg) } }
        latest = daily.latestWeight
        var isReached = plan?.limits.contains(.targetReached) ?? false
        target = isReached || plan?.effectiveGoal.hasTarget == true ? store.profile?.targetWeightKg : nil
        // The number shown is at the goal or past it, whatever weight the
        // plan was made with. Both to the tenth they're written with: a goal
        // of 160 lb is 72.5748 kg.
        if let target, let kg {
            let unit = store.unit
            func shown(_ kg: Double) -> Double { (unit.fromKilograms(kg) * 10).rounded() }
            switch plan?.effectiveGoal {
            case .loseWeight?: isReached = shown(kg) <= shown(target)
            case .buildMuscle?: isReached = shown(kg) >= shown(target)
            default: break
            }
        }

        let start = calendar.startOfDay(-90, from: today)
        let days = Set(daily.weights.filter { $0.date >= start }.map { calendar.startOfDay(for: $0.date) }).sorted()
        line = days.compactMap { day in
            let end = calendar.startOfDay(1, from: day).addingTimeInterval(-1)
            return daily.trendWeight(at: end).map { (day: day, kg: $0) }
        }

        guard latest != nil else {
            state = .none
            verdict = .unweighed
            return
        }
        // A week without a weigh-in: the average has nothing to stand on.
        guard average != nil else {
            state = .waiting
            verdict = .stale
            return
        }
        if isReached {
            state = .rated
            verdict = .reached
            return
        }
        // Against two weeks ago, or the nearest week before that with a
        // weigh-in (a holiday), as two weeks' worth.
        let change = (14...42).lazy.compactMap { days in
            daily.trendChange(days: days, at: now).map { $0 * 14 / Double(days) }
        }.first
        guard let change else {
            state = .waiting
            verdict = .few
            return
        }
        state = .rated
        let pace = plan.map { BalanceScore.pace(change / 2, target: $0.weeklyChangeKg) }
        switch plan?.effectiveGoal {
        case .loseWeight?:
            switch pace {
            case .onPace?: verdict = .steadyDown
            case .faster?: verdict = .fastDown
            case .slower? where change >= 0.2: verdict = .backUp
            case .slower? where change <= -0.2: verdict = .slowDown
            default: verdict = .holding
            }
        case .buildMuscle?:
            switch pace {
            case .onPace?: verdict = .steadyUp
            case .faster?: verdict = .fastUp
            case .slower? where change <= -0.2: verdict = .slipping
            case .slower? where change >= 0.2: verdict = .slowUp
            default: verdict = .holding
            }
        default:
            let moved = daily.trendChange(days: 30, at: now) ?? change
            verdict = moved <= -1 ? .down : moved >= 1 ? .up : .holding
        }
    }

    var isReached: Bool { verdict == .reached }

    private var mark: ProgressStatus.Mark {
        switch verdict {
        case .reached, .steadyDown, .steadyUp: return .reached
        case .slowDown, .fastDown, .backUp, .slowUp, .fastUp, .slipping: return .missed
        case .unweighed, .stale, .few, .holding, .down, .up: return .plain
        }
    }

    /// The tile's few words.
    var status: ProgressStatus {
        let text: String
        switch verdict {
        case .unweighed: text = String(localized: "Starting weight", comment: "Progress, weight: under the weight from the profile, before any weigh-in")
        case .stale: text = String(localized: "Time to weigh in")
        case .few: text = String(localized: "Weigh in a few times", comment: "Progress, weight: under two weeks of weigh-ins, too early for a trend")
        case .reached: text = ProgressWords.goalReached
        case .holding: text = ProgressWords.holding
        case .steadyDown: text = String(localized: "Steadily down", comment: "Progress, weight: losing at the plan's pace")
        case .slowDown: text = String(localized: "Down slowly", comment: "Progress, weight: losing slower than the plan")
        case .fastDown, .fastUp: text = String(localized: "A bit too fast", comment: "Progress, weight: losing or gaining faster than the plan")
        case .backUp: text = String(localized: "Going back up", comment: "Progress, weight: the goal is to lose, and the weight is rising")
        case .steadyUp: text = String(localized: "Steadily up", comment: "Progress, weight: gaining at the plan's pace")
        case .slowUp: text = String(localized: "Up slowly", comment: "Progress, weight: gaining slower than the plan")
        case .slipping, .down: text = String(localized: "Going down", comment: "Progress, weight: the weight is falling")
        case .up: text = String(localized: "Going up", comment: "Progress, weight: the weight is rising")
        }
        return ProgressStatus(mark: mark, text: text)
    }

    /// The page's sentence.
    var headline: String {
        switch verdict {
        case .unweighed: return String(localized: "Start with one weigh-in", comment: "Progress, weight page: no weigh-in yet; friendly")
        case .stale, .few: return status.text
        case .reached: return String(localized: "You reached your goal weight", comment: "Progress, weight page")
        case .holding: return String(localized: "Your weight is holding", comment: "Progress, weight page: about the same as two weeks ago")
        case .steadyDown: return String(localized: "You're losing steadily", comment: "Progress, weight page: losing weight at the plan's pace")
        case .slowDown: return String(localized: "You're losing slowly", comment: "Progress, weight page: losing weight slower than the plan")
        case .fastDown: return String(localized: "You're losing a bit too fast", comment: "Progress, weight page: losing weight faster than the plan")
        case .backUp: return String(localized: "Your weight is going back up", comment: "Progress, weight page: the goal is to lose weight")
        case .steadyUp: return String(localized: "You're gaining steadily", comment: "Progress, weight page: gaining weight at the plan's pace")
        case .slowUp: return String(localized: "You're gaining slowly", comment: "Progress, weight page: gaining weight slower than the plan")
        case .fastUp: return String(localized: "You're gaining a bit too fast", comment: "Progress, weight page: gaining weight faster than the plan")
        case .slipping, .down: return String(localized: "Your weight is going down", comment: "Progress, weight page")
        case .up: return String(localized: "Your weight is going up", comment: "Progress, weight page")
        }
    }

    /// The line under it: what's left to the goal, or what the trend waits
    /// for.
    func detail(_ unit: WeightUnit) -> String? {
        switch verdict {
        case .unweighed, .few:
            return String(localized: "Weigh in for two weeks to see your trend.", comment: "Progress, weight page: weigh-ins on two weeks are needed before there is a trend")
        case .stale:
            return latest.map {
                String(localized: "Last weigh-in: \(ProgressDates.date($0.date))",
                       comment: "Progress, weight page, no weigh-in for a week or more: the last one's date")
            }
        case .reached:
            return nil
        default:
            return toGo.map {
                String(localized: "\(unit.bodyWeight($0)) left to your goal.", comment: "Progress, weight page: what's left to lose or gain to the goal weight: 2.7 kg left to your goal.")
            }
        }
    }

    /// "−1 kg", a month's change with its sign; nil without a month of
    /// weigh-ins.
    func monthlyText(_ unit: WeightUnit) -> String? {
        guard let monthly else { return nil }
        let shown = (unit.fromKilograms(abs(monthly)) * 10).rounded() / 10
        return (shown == 0 ? "" : monthly < 0 ? "−" : "+") + unit.bodyWeight(abs(monthly))
    }

    /// What to say beside the month's change: how it stands against the plan.
    /// The verdict follows the last two weeks; where the month itself went
    /// another way ("−2.4 kg", "Slower than plan"), nothing is said.
    var monthlyStatus: ProgressStatus? {
        guard let monthly else { return nil }
        switch verdict {
        case .steadyDown, .steadyUp:
            guard monthPace == .onPace else { return nil }
        case .slowDown, .slowUp:
            guard monthPace == .slower else { return nil }
        case .fastDown, .fastUp:
            guard monthPace == .faster else { return nil }
        case .slipping, .down:
            guard monthly <= -0.05 else { return nil }
        case .backUp, .up:
            guard monthly >= 0.05 else { return nil }
        case .holding:
            // The two weeks' own limit, 0.2 kg, over a month; upkeep's is 1 kg.
            guard abs(monthly) < (target == nil ? 1 : 0.45) else { return nil }
        case .reached:
            break
        case .unweighed, .stale, .few:
            return nil
        }
        return pace ?? status
    }

    private var pace: ProgressStatus? {
        switch verdict {
        case .steadyDown, .steadyUp: return ProgressStatus(mark: .reached, text: String(localized: "On pace", comment: "Balance result"))
        case .fastDown, .fastUp:
            return ProgressStatus(mark: .missed, text: String(localized: "progress.pace.fast", defaultValue: "Faster than plan",
                                                              comment: "Progress, under a month's weight change (−2.8 kg) on a small card, 18 characters at most: more than planned"))
        case .slowDown, .slowUp:
            return ProgressStatus(mark: .missed, text: String(localized: "progress.pace.slow", defaultValue: "Slower than plan",
                                                              comment: "Progress, under a month's weight change (−0.3 kg) on a small card, 18 characters at most: less than planned"))
        case .backUp, .slipping: return status
        case .holding, .reached, .down, .up, .unweighed, .stale, .few: return nil
        }
    }

    /// What's left to the target, in kilograms.
    var toGo: Double? {
        guard let target, let kg, !isReached else { return nil }
        let left = abs(kg - target)
        return left >= 0.05 ? left : nil
    }

    /// The target on the chart, unless it is so far off that the line would
    /// flatten to reach it.
    var chartGoal: Double? {
        guard let target else { return nil }
        let values = line.map(\.kg)
        // One weigh-in is a dot, with no line to flatten.
        guard values.count > 1, let low = values.min(), let high = values.max() else { return target }
        let gap = target < low ? low - target : target > high ? target - high : 0
        return gap <= max(4, (high - low) * 3) ? target : nil
    }

    /// The line across the chart, by date.
    func points(_ unit: WeightUnit) -> [ProgressTrendLine.Point] {
        guard let first = line.first?.day, let last = line.last?.day, last > first else {
            return line.last.map { [ProgressTrendLine.Point(x: 1, y: unit.fromKilograms($0.kg))] } ?? []
        }
        let span = last.timeIntervalSince(first)
        return line.map { ProgressTrendLine.Point(x: $0.day.timeIntervalSince(first) / span, y: unit.fromKilograms($0.kg)) }
    }
}

// MARK: - Eat · Sleep · Train

struct ProgressScore {
    let balance: Balance
    /// Finished weeks oldest first, then the last 7 days: the page only.
    let weeks: [BalanceWeek]

    init(input: BalanceInputs, withHistory: Bool = false) {
        balance = BalanceScore.current(input)
        weeks = withHistory ? BalanceScore.history(input, weeks: 12) : []
    }

    var number: Int? { balance.score }

    /// In the order the title names them.
    var parts: [PillarScore] { [balance.eat, balance.sleep, balance.train] }

    /// The weakest part, once it needs work.
    var weakest: PillarScore? {
        guard let low = balance.scored.min(by: { ($0.score ?? 0, $0.pillar.tieOrder) < ($1.score ?? 0, $1.pillar.tieOrder) }),
              PillarBand(score: low.score) != .good else { return nil }
        return low
    }

    var status: ProgressStatus {
        if balance.paused { return ProgressStatus(text: ProgressWords.paused) }
        guard let score = balance.score else { return ProgressStatus(text: waiting) }
        if let weakest { return ProgressStatus(mark: .missed, text: Self.needsWork(weakest.pillar)) }
        return ProgressStatus(mark: .reached, text: Balance.word(for: score))
    }

    /// Why there's no number yet.
    private var waiting: String {
        let open = [balance.eat, balance.sleep].filter { $0.status != .off }
        guard !open.isEmpty else { return ProgressWords.noScore }
        let days = open.compactMap { part -> Int? in
            if case .needsMore(let have, let need) = part.status { return need - have }
            return nil
        }
        // The nearest part brings the second score, and with it the number.
        guard let fewest = days.min() else {
            return String(localized: "Log your days to get a score",
                          comment: "Progress, Eat · Sleep · Train: nothing logged yet; “your days” is what the user ate, how they slept and trained, and may be said that way; two short lines at most")
        }
        return String(localized: "progress.score.moreDays", defaultValue: "\(fewest) more days show your score",
                      comment: "Progress, Eat · Sleep · Train: days still to log before there's a score, 1 to 3: 1 more day shows your score")
    }

    var isWaiting: Bool { balance.score == nil && !balance.paused }

    private static func needsWork(_ pillar: BalancePillar) -> String {
        switch pillar {
        case .eat: return String(localized: "Eating needs work", comment: "Progress, Eat · Sleep · Train: eating is the weakest part")
        case .sleep: return String(localized: "Sleep needs work", comment: "Progress, Eat · Sleep · Train: sleep is the weakest part")
        case .train: return String(localized: "Train more often", comment: "Progress, Eat · Sleep · Train: training is the weakest part")
        }
    }

    /// The chart: the finished weeks, then the number at the top of the
    /// page. The last bar is the last 7 days, not the calendar week, so on
    /// a Monday it isn't one day's score.
    var bars: [ProgressColumn] {
        let short = Date.FormatStyle.dateTime.day().month(.defaultDigits)
        return weeks.enumerated().map { index, week in
            let isNow = week.isCurrent
            let score = isNow ? balance.score : week.balance.score
            let words = isNow ? ProgressWords.last7Days : ProgressDates.week(from: week.start)
            return ProgressColumn(id: week.start, value: Double(score ?? 0),
                               kind: score == nil ? .empty : isNow ? .latest : .past,
                               label: isNow ? words : index == 0 ? week.start.formatted(short) : nil,
                               isNow: isNow,
                               spoken: "\(words): \(score.map(ProgressWords.percent) ?? (week.paused ? ProgressWords.paused : ProgressWords.noScore))")
        }
    }

    /// The score's way over the last four weeks, 5 points either way.
    var trend: String? {
        guard let now = balance.score else { return nil }
        let past = weeks.filter { !$0.isCurrent }.suffix(4).compactMap(\.balance.score)
        guard past.count >= 2, let then = past.first else { return nil }
        if now - then >= 5 { return String(localized: "Your score is going up", comment: "Progress, Eat · Sleep · Train page: 5 points or more up in four weeks") }
        if then - now >= 5 { return String(localized: "Your score is going down", comment: "Progress, Eat · Sleep · Train page: 5 points or more down in four weeks") }
        return String(localized: "Your score is steady", comment: "Progress, Eat · Sleep · Train page: within 5 points in four weeks")
    }
}

// MARK: - Sleep

/// The nights Balance scores: Apple Health's, then the ones logged or
/// estimated by hand.
struct ProgressSleep {
    struct Night: Hashable {
        let day: Date
        let minutes: Int
    }

    let nights: [Night]
    let average: Int?
    /// Enough sleep, in minutes: the length that earns full credit.
    let full: Int
    /// Sleep is scored; else its nights are only shown.
    let isJudged: Bool
    /// A night in the last 30 days, whatever `range`: there's a page to open.
    let hasRecent: Bool
    let bars: [ProgressColumn]
    let status: ProgressStatus
    /// Last night with its stages, from Apple Health.
    let lastNight: AppleHealth.SleepNight?

    init(input: BalanceInputs, health: AppleHealth, score: PillarScore, range: HealthTrendRange = .week) {
        let calendar = input.calendar, today = calendar.startOfDay(for: input.now)
        let current = BalanceScore.currentWindow(input)
        let pausedDays = current.paused ? [] : current.pausedDays
        let full = Int(BalanceScore.sleepFull(input))
        self.full = full
        lastNight = health.lastNight
        let measured = Dictionary(input.nights.map { ($0.day, $0.asleepMinutes) }, uniquingKeysWith: { _, last in last })
        let days = (0..<range.days).reversed().map { calendar.startOfDay(-$0, from: today) }
        var nights: [Night] = []
        let judges = input.settings.scoresSleep
        isJudged = judges
        func length(_ day: Date) -> Int? { measured[day] ?? BalanceScore.loggedNight(on: day, input) }
        hasRecent = (0..<HealthTrendRange.month.days).contains { back in
            length(calendar.startOfDay(-back, from: today)) != nil
        }
        bars = days.map { day in
            let minutes = length(day)
            let counts = range == .month || !pausedDays.contains(day)
            if let minutes, counts { nights.append(Night(day: day, minutes: minutes)) }
            let name = ProgressDates.day(day)
            return ProgressColumn(id: day, value: Double(minutes ?? 0),
                               kind: minutes == nil || !counts ? .empty : !judges ? .past : minutes! >= full ? .reached : .missed,
                               label: ProgressDates.axis(day, today: today, range: range),
                               isNow: day == today,
                               spoken: "\(name): \(minutes.map(HealthFormat.sleepSpoken(minutes:)) ?? ProgressWords.noData)")
        }
        self.nights = nights
        let average = nights.isEmpty ? nil : nights.map(\.minutes).reduce(0, +) / nights.count
        self.average = average

        switch score.status {
        case .needsMore(let have, let need):
            // With "Ask how I slept" off the score leaves nights logged by
            // hand out: more of those would never bring it.
            status = nights.count > have ? ProgressStatus(text: ProgressWords.last7Days)
                : ProgressStatus(text: String(localized: "progress.sleep.moreNights", defaultValue: "\(need - have) more nights",
                                              comment: "Progress, sleep tile, under the average: nights still needed before sleep has a score, 1 to 3; very short: 2 more nights"))
        case .scored:
            // The tick takes both the score, which the ring on the tile above
            // is drawn with, and the average, which this tile's bars are: over
            // seven nights just under the line it would argue with them. A
            // good score starts at 84% of the line, so near it, as the steps.
            let band = PillarBand(score: score.score), underLine = (average ?? 0) < full
            let word = PillarPages.sleepWord(band: band, underLine: underLine)
            status = band == .good && underLine ? ProgressStatus(text: word)
                : ProgressStatus(mark: band == .good ? .reached : .missed, text: word)
        case .off, .notTracked:
            status = ProgressStatus(text: ProgressWords.last7Days)
        }
    }

    var hasNights: Bool { !nights.isEmpty }

    /// Under the tile's name without a night to show.
    var emptyText: String {
        guard hasRecent else { return String(localized: "Log last night's sleep", comment: "Dock sleep button") }
        return String(localized: "No sleep data for 7 days", comment: "Progress, sleep tile, in place of the number: there are older nights, none in the last seven days; two short lines, no full stop")
    }
}

// MARK: - Steps

struct ProgressSteps {
    let range: HealthTrendRange
    /// A day's average over finished days; nil before there's one.
    let average: Int?
    let today: Int
    let goal: Int
    let bars: [ProgressColumn]
    /// Days that met the goal, today included once it has.
    let reached: Int
    let best: (day: Date, steps: Int)?
    let hasSteps: Bool

    init(health: AppleHealth, range: HealthTrendRange = .week, now: Date = Date()) {
        self.range = range
        let calendar = Calendar.current, today = calendar.startOfDay(for: now)
        let goal = health.stepsGoal
        self.goal = goal
        let all = health.allDailySteps
        let byDay = Dictionary(all.map { ($0.day, Int($0.value.rounded())) }, uniquingKeysWith: { _, last in last })
        let stepsToday = health.stepsTodayTotal ?? 0
        self.today = stepsToday
        // Today is still running: the average takes the finished days.
        average = health.averageSteps(days: range.days - 1)
        let days = (0..<range.days).reversed().map { calendar.startOfDay(-$0, from: today) }
        bars = days.map { day in
            let isToday = day == today
            let steps = isToday ? stepsToday : byDay[day] ?? 0
            let kind: ProgressColumn.Kind = steps >= goal ? .reached : isToday ? .running : steps > 0 ? .missed : .empty
            return ProgressColumn(id: day, value: Double(steps), kind: kind,
                               label: ProgressDates.axis(day, today: today, range: range), isNow: isToday,
                               spoken: "\(ProgressDates.day(day)): \(steps > 0 ? ProgressWords.steps(steps) : ProgressWords.noData)")
        }
        reached = bars.filter { $0.kind == .reached }.count
        best = bars.max { $0.value < $1.value }.flatMap { $0.value > 0 ? (day: $0.id, steps: Int($0.value)) : nil }
        hasSteps = bars.contains { $0.value > 0 } || !all.isEmpty && all.contains { $0.value > 0 }
    }

    var status: ProgressStatus {
        guard let average else {
            return today >= goal ? ProgressStatus(mark: .reached, text: ProgressWords.goalReached)
                : ProgressStatus(text: String(localized: "Goal \(HealthFormat.steps(goal))"))
        }
        if average >= goal { return ProgressStatus(mark: .reached, text: ProgressWords.goalReached) }
        if Double(average) >= Double(goal) * 0.8 { return ProgressStatus(text: ProgressWords.almost) }
        return ProgressStatus(mark: .missed, text: String(localized: "Below goal", comment: "Progress, steps: the average is under 80% of the goal"))
    }
}

// MARK: - Apple Health

/// What the front page can show of sleep and steps.
enum ProgressHealth: Hashable {
    /// Both tiles; one without data says so itself.
    case tiles
    /// Neither, and Apple Health was never asked.
    case connect
    /// Neither, though it was asked.
    case noData
    /// Asked, first read still running.
    case loading
    /// No Apple Health on this device and nothing logged by hand.
    case hidden

    init(health: AppleHealth, hasNights: Bool, hasSteps: Bool) {
        if hasNights || hasSteps {
            self = .tiles
        } else {
            switch health.access {
            case .unavailable: self = .hidden
            case .notAsked: self = .connect
            case .asked: self = health.lastRefresh == nil ? .loading : .noData
            }
        }
    }
}

// MARK: - Words

/// The tiles' titles, and those of the pages behind them.
enum ProgressNames {
    static var workouts: String { String(localized: "Workouts") }
    static var strength: String { String(localized: "progress.strength", defaultValue: "Strength", comment: "Progress: the title of the strength tile and page; short, half a phone wide") }
    static var muscles: String { String(localized: "progress.muscles", defaultValue: "Muscles", comment: "Progress: the title of the tile and page of muscle groups trained; short, half a phone wide") }
    static var weight: String { String(localized: "Weight") }
    static var score: String { String(localized: "progress.eatSleepTrain", defaultValue: "Eat · Sleep · Train", comment: "Progress: the title of the tile and page of the score made of these three; 20 characters at most, else the word used for Balance") }
    static var sleep: String { String(localized: "progress.sleep", defaultValue: "Sleep", comment: "Progress: the title of the sleep tile, a noun; short, half a phone wide") }
    static var steps: String { String(localized: "Steps") }
    static var goalPhoto: String { String(localized: "Goal photo") }
    static var records: String { String(localized: "progress.records", defaultValue: "Personal records", comment: "Progress: the title of the page of every exercise's best, and of the row that opens it") }
    static var weightLifted: String { String(localized: "Weight lifted", comment: "Progress: the total weight lifted, as the workouts page's second choice and as a small card's title; short") }
    static var estimatedMax: String { String(localized: "Estimated max", comment: "Progress, strength page: a card's title; the most each lift could be done once with, worked out from the best set") }
    static var gettingStronger: String { String(localized: "You're getting stronger", comment: "Progress, strength page: the main lifts went up") }
    static var allWorkouts: String { String(localized: "All workouts", comment: "Progress: the title of the list of every workout, and of the row that opens it") }
}

enum ProgressWords {
    static var thisWeek: String { String(localized: "progress.thisWeek", defaultValue: "This week", comment: "Progress charts: the label under the last bar; also a card's small title") }
    /// Without training days set, so without a goal.
    static func workoutsThisWeek(_ count: Int) -> String {
        String(localized: "progress.week.count", defaultValue: "\(count) workouts this week",
               comment: "Progress, no training days set: the workouts done this week. Beside the week's ring, two short lines; on the Workouts page a very large number and small grey words")
    }

    static var last7Days: String { String(localized: "progress.last7Days", defaultValue: "Last 7 days", comment: "Progress charts: the label under the last bar") }
    static var holding: String { String(localized: "Holding", comment: "Balance result") }
    static var paused: String { String(localized: "Paused", comment: "Balance: the week is left out") }
    static var weekPaused: String { String(localized: "This week is paused", comment: "Progress, beside the week ring: the user paused the week, and its streak is kept") }
    static var goalReached: String { String(localized: "Goal reached") }
    static var almost: String { String(localized: "progress.almost", defaultValue: "Almost there", comment: "Progress, steps and sleep: the average is just under the goal, 80% of it or more; two or three short words") }
    static var noData: String { String(localized: "No data yet") }
    static var checkAccess: String { String(localized: "Check access in the Health app", comment: "Progress, a card's second line: Apple Health is connected but sent nothing; two short lines at most") }
    static var noScore: String {
        String(localized: "No score yet", comment: "Progress, under an empty ring: too few days logged for a score")
    }

    static var firstWeek: String {
        String(localized: "First week", comment: "Progress, muscles: the first seven days of training, too early to judge")
    }

    static func workouts(_ count: Int) -> String {
        String(localized: "\(count) workouts", comment: "Weekly board, workouts this week")
    }

    /// "Shoulders, Chest, Back +2": three names, so a line reads at one size.
    static func firstThree(_ names: [String]) -> String {
        guard names.count > 3 else { return L10n.labelList(names) }
        return "\(L10n.labelList(Array(names.prefix(3)))) +\((names.count - 3).formatted())"
    }

    /// "12 weeks", what a chart covers.
    static func weeks(_ count: Int) -> String {
        String(localized: "\(count) weeks", comment: "Progress pages, beside the title: the time the numbers cover, 1 to 12 weeks")
    }

    static func sets(_ count: Int) -> String {
        String(localized: "\(count) sets", comment: "A workout's summary: sets done, 1 or more: 1 set, 14 sets")
    }

    static func recordsThisWeek(_ count: Int) -> String {
        String(localized: "\(count) records this week", comment: "Progress, strength: exercises with a personal record this week, 1 or more, beside a cup")
    }

    static func steps(_ count: Int) -> String {
        String(localized: "\(count) steps", comment: "Progress, VoiceOver: a day's steps")
    }

    static func percent(_ value: Int) -> String {
        (Double(value) / 100).formatted(.percent.precision(.fractionLength(0)))
    }

    /// "/night" and "/day" after an average.
    static var perNight: String { String(localized: "progress.perNight", defaultValue: "/night", comment: "Progress: after an average night's sleep, small: 7 h 19 /night") }
    static var perDay: String { String(localized: "progress.perDay", defaultValue: "/day", comment: "Progress: after an average day's steps, small: 9,213 /day") }

    /// Tonnes for a kilogram user, pounds for the rest: "29.3 t".
    static func lifted(_ kg: Double, unit: WeightUnit) -> String {
        guard unit == .kg, kg >= 1_000 else { return unit.total(kg) }
        return String(localized: "\((kg / 1_000).formatted(.number.precision(.fractionLength(1))))\u{00A0}t",
                      comment: "Training volume in tonnes, e.g. 12.3 t")
    }
}

enum ProgressDates {
    /// "7–13 Dec", in the language's own order.
    static func week(from start: Date) -> String {
        let end = Calendar.current.date(byAdding: .day, value: 6, to: start) ?? start
        return (start..<end).formatted(.interval.day().month(.abbreviated))
    }

    /// "December", "December 2025" for another year, as a title.
    static func month(_ start: Date, now: Date = Date()) -> String {
        let sameYear = Calendar.current.isDate(start, equalTo: now, toGranularity: .year)
        let name = start.formatted(sameYear ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
        guard let first = name.first else { return name }
        return String(first).uppercased(with: Locale(identifier: AppLanguage.tag)) + name.dropFirst()
    }

    /// "Wed 23 Dec", "Today", "Yesterday"; "2 Jan 2025" for an earlier year.
    static func day(_ day: Date, now: Date = Date()) -> String {
        needsYear(day, now: now) ? date(day, now: now) : RecoveryText.day(day, now: now, asLabel: true)
    }

    /// The same without the weekday, for a sentence: "23 Dec", "2 Jan 2025".
    static func date(_ day: Date, now: Date = Date()) -> String {
        day.formatted(needsYear(day, now: now) ? .dateTime.day().month(.abbreviated).year() : .dateTime.day().month(.abbreviated))
    }

    /// An earlier year's, but not last December's in January.
    private static func needsYear(_ day: Date, now: Date) -> Bool {
        !Calendar.current.isDate(day, equalTo: now, toGranularity: .year) && now.timeIntervalSince(day) > 90 * 86_400
    }

    /// Under a chart of days: every weekday of a week, every seventh day of
    /// a month.
    static func axis(_ day: Date, today: Date, range: HealthTrendRange) -> String? {
        switch range {
        case .week:
            // Seven fit under a phone's bars at four letters: "Thu", "jeu.",
            // and in Vietnamese "T5" for "Thứ 5".
            let name = day.formatted(.dateTime.weekday(.abbreviated).sentenceStart)
            return name.count > 4 ? day.formatted(.dateTime.weekday(.short).sentenceStart) : name
        case .month:
            let back = Calendar.current.days(from: day, to: today)
            return back == 0 ? String(localized: "Today") : back % 7 == 0 && back < 28 || back == 29
                ? day.formatted(.dateTime.day().month(.defaultDigits)) : nil
        }
    }
}
