//
//  MealSchedule.swift
//  GymWorkout
//
//  The member's own meal times (2026-11-29). The owner asked for the tile of
//  the meal it's time for to gently grow on Today's food card, and answered
//  the proposal with: "For breakfast, if the user has entered sleep times,
//  learn from the user, and dinner too; remind the user by their wake and
//  sleep times, Apple Watch is best; do it with style B." So the usual wake
//  time W and bedtime B set each day's meal windows, and the windows pick
//  the one meal on Today's line that breathes (`MealFocusBreathing`), the
//  meal a meal logged without one counts as (`DailyStore.addMeal`), and when
//  the meal nudges and quiet hours fall (`NudgePlanner`).
//
//  - The windows, in minutes after the midnight that starts the waking day
//    (B is taken on the same waking day, so a 00:30 bedtime is 24:30):
//    breakfast W-60 to W+210; lunch for 3 h from max(W+300, 11:00), or
//    from W+300 for someone up at noon or later; dinner B-330 to B-90, at
//    least 30 min after lunch and at least 2 h long; a morning snack and an
//    afternoon snack in the gaps, each only when it is 45 min or more;
//    nothing outside W-60 to B-90. With no data, W 6:00 and B 22:30 give
//    exactly the approved fixed windows: breakfast 5:00-9:30, snack to
//    11:00, lunch to 14:00, snack to 17:00, dinner to 21:00, nothing from
//    21:00 to 5:00.
//  - W and B, best source first: (a) Apple Health's main sleep (a Watch or
//    the iPhone) over the last 14 nights, at least 3 of them; (b) the
//    "Woke at" of the sleep log the member keeps by hand, at least 2 in 14
//    days (bedtime = wake - the hours logged); (c) the wind-down reminder,
//    when it is on, as B, with W the sleep goal later; (d) the defaults.
//    Times of day are circular medians (`SleepTimes`, shared with the Sleep
//    page), so bedtimes either side of midnight sit minutes apart, not a
//    day apart; a night under 4 h or over 12 h is left out as noise.
//  - Weekdays and weekends apart (review, 2026-11-29 pm): four times are
//    learned, the weekday and the weekend wake-up and the bedtimes before a
//    weekday and before a weekend day, each from its own nights when there
//    are 3 of them (`SleepPattern`). A day takes the wake-up of its own kind
//    and the bedtime of the next day's kind, since the night that bedtime
//    starts ends on the next day: a Sunday lie-in still leads to the
//    weekday bedtime, and tomorrow's nudges follow tomorrow's times. The
//    pair is one waking day, not one night, so it is held to 8-22 h.
//  - Waking days: every moment belongs to one waking day, from halfway
//    through the night before to halfway through the night after
//    (`WakingDay`). A meal counts as logged for the waking day it falls in,
//    so a dinner logged after midnight stays with its evening: it never
//    ticks the next day's tile, stops its breathing or cancels its nudge.
//  - Only the result is kept, in UserDefaults (the four times, where they
//    came from, when, and the time zone), never a Health reading. A result
//    learned from Health or the log stands while Health hasn't been read
//    yet this launch or has too few nights, until it is 30 days old; the
//    reminder and the defaults are worked out again each time. Health
//    disconnected or reset takes its result with it, and a move to a time
//    zone on another clock drops what's kept and counts only the nights
//    slept since (the old ones read hours off on the new clock).
//

import Foundation
import Observation

// MARK: - Times of day from sleep

/// Times of day from nights of sleep: the Sleep page's usual wake-up and
/// bedtime, Balance's suggested lights-out and the meal times all read the
/// one median here.
enum SleepTimes {
    /// A moment's clock time, in minutes after midnight.
    static func minuteOfDay(_ date: Date, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// The median of times of day read on the clock face, in minutes after
    /// midnight: the clock is cut half a day away from the times' circular
    /// mean before they are sorted, so 23:50, 00:10 and 00:20 read as 00:10
    /// rather than 00:20 (a plain sort) or 08:07 (a plain mean). An even
    /// count takes the midpoint of the middle two. Nil for none.
    static func circularMedian(_ minutes: [Int]) -> Int? {
        guard !minutes.isEmpty else { return nil }
        let values = minutes.map { Double(wrap($0)) }
        let angles = values.map { $0 / 1_440 * 2 * Double.pi }
        let sine = angles.reduce(0) { $0 + sin($1) }
        let cosine = angles.reduce(0) { $0 + cos($1) }
        // Times spread evenly round the clock have no mean: cut at noon.
        let mean = sine * sine + cosine * cosine > 1e-9 ? atan2(sine, cosine) / (2 * Double.pi) * 1_440 : 0
        let unwrapped = values.map { value -> Double in
            var value = value
            while value < mean - 720 { value += 1_440 }
            while value >= mean + 720 { value -= 1_440 }
            return value
        }.sorted()
        let middle = unwrapped.count / 2
        let median = unwrapped.count % 2 == 1 ? unwrapped[middle] : (unwrapped[middle - 1] + unwrapped[middle]) / 2
        return wrap(Int(median.rounded()))
    }

    /// The usual wake-up: the median of the nights' main-sleep ends
    /// (`AppleHealth.SleepNight.end`, a nap never moves it).
    static func usualWake(_ nights: some Sequence<AppleHealth.SleepNight>, calendar: Calendar) -> Int? {
        circularMedian(nights.map { minuteOfDay($0.end, calendar: calendar) })
    }

    /// When the user usually falls asleep: the median of the nights'
    /// main-sleep starts.
    static func usualBed(_ nights: some Sequence<AppleHealth.SleepNight>, calendar: Calendar) -> Int? {
        circularMedian(nights.map { minuteOfDay($0.start, calendar: calendar) })
    }

    /// Minutes folded onto one day, 0..<1,440.
    static func wrap(_ minutes: Int) -> Int {
        ((minutes % 1_440) + 1_440) % 1_440
    }
}

// MARK: - The day's windows

/// The day's meal windows from a wake time and a bedtime, in minutes after
/// the midnight that starts the waking day: they can pass 24:00 for
/// someone who sleeps after midnight, and a night-shift worker's dinner
/// falls on the next calendar day (25:30 is 01:30).
struct MealWindows: Equatable {
    /// From `start` up to, not including, `end`.
    struct Window: Equatable {
        var start: Int
        var end: Int
        var length: Int { end - start }
        func contains(_ minute: Int) -> Bool { minute >= start && minute < end }
    }

    /// Where a minute of the waking day falls.
    enum Phase: Equatable {
        /// A main meal's window.
        case meal(MealSlot)
        /// A snack window, after that main meal's.
        case snack(after: MealSlot, Window)
        /// Between two meals too close together for a snack window (under
        /// 45 min).
        case gap(after: MealSlot)
        /// Before breakfast's window or after dinner's: asleep, or nearly.
        case night
    }

    let wake: Int
    let bed: Int
    let breakfast: Window
    /// Nil when the gap is under 45 min (it never is in the morning, which
    /// has 90 min at least).
    let morningSnack: Window?
    let lunch: Window
    let afternoonSnack: Window?
    let dinner: Window

    /// A gap between meals shorter than this has no snack window.
    static let shortestSnack = 45

    /// `wake`: minutes after midnight, 0..<1,440. `bed`: minutes after the
    /// same midnight, later than `wake` (a 00:30 bedtime is 1,470).
    init(wake: Int, bed: Int) {
        self.wake = wake
        self.bed = bed
        breakfast = Window(start: wake - 60, end: wake + 210)
        let lunchStart = wake < 12 * 60 ? max(wake + 300, 11 * 60) : wake + 300
        lunch = Window(start: lunchStart, end: lunchStart + 180)
        // Dinner keeps its 2 h even on a very short day, past B-90 if it
        // must (only a waking day under 15 h gets there).
        let dinnerStart = max(bed - 330, lunch.end + 30)
        dinner = Window(start: dinnerStart, end: max(bed - 90, dinnerStart + 120))
        let morning = Window(start: breakfast.end, end: lunch.start)
        morningSnack = morning.length >= Self.shortestSnack ? morning : nil
        let afternoon = Window(start: lunch.end, end: dinner.start)
        afternoonSnack = afternoon.length >= Self.shortestSnack ? afternoon : nil
    }

    /// Breakfast's start to dinner's end: the part of the waking day with
    /// meal times (under 24 h, so a moment falls in one waking day's at
    /// most).
    var span: Window { Window(start: breakfast.start, end: dinner.end) }

    func phase(at minute: Int) -> Phase {
        if breakfast.contains(minute) { return .meal(.breakfast) }
        if lunch.contains(minute) { return .meal(.lunch) }
        if dinner.contains(minute) { return .meal(.dinner) }
        if let window = morningSnack, window.contains(minute) { return .snack(after: .breakfast, window) }
        if let window = afternoonSnack, window.contains(minute) { return .snack(after: .lunch, window) }
        if minute >= breakfast.end && minute < lunch.start { return .gap(after: .breakfast) }
        if minute >= lunch.end && minute < dinner.start { return .gap(after: .lunch) }
        return .night
    }

    /// A minute of the waking day that starts at `midnight`, as a moment
    /// (a minute past 1,440 is on the next calendar day, a negative one on
    /// the day before).
    static func date(_ minute: Int, after midnight: Date, calendar: Calendar) -> Date? {
        let days = Int((Double(minute) / 1_440).rounded(.down))
        let clock = minute - days * 1_440
        guard let day = calendar.date(byAdding: .day, value: days, to: midnight) else { return nil }
        return calendar.date(bySettingHour: clock / 60, minute: clock % 60, second: 0, of: day)
    }
}

/// The one thing on Today's food card that breathes (style B): a main meal's
/// tile, or the snack button.
enum MealFocus: Hashable {
    case meal(MealSlot)
    case snack
}

// MARK: - One waking day's times

/// One waking day's usual wake-up and bedtime, and where they came from.
struct WakeTimes: Equatable {
    enum Source: String {
        /// Apple Health's main sleep, a Watch's or the iPhone's.
        case health
        /// The "Woke at" of the sleep log kept by hand.
        case logs
        /// The wind-down reminder as the bedtime.
        case reminder
        /// No data: 6:00 and 22:30.
        case defaults
        /// DEBUG `-meal.schedule`: a pretend schedule, never saved.
        case debug
    }

    /// Minutes after midnight, 0..<1,440.
    var wake: Int
    /// Minutes after the same midnight, 8 to 22 h after `wake`: a 22:30
    /// bedtime is 1,350, a 00:30 one 1,470.
    var bed: Int
    var source: Source

    static let defaultWake = 6 * 60
    static let defaultBed = 22 * 60 + 30
    static let defaults = WakeTimes(wake: defaultWake, bed: defaultBed, source: .defaults)

    /// The sanity range for a night read from Health or the log, in
    /// minutes: 4 to 12 h.
    static let nightRange = 240...720
    /// How long a waking day can be, wake-up to bedtime, in minutes: 8 to
    /// 22 h. Its wake-up and its bedtime come from different nights (a
    /// Sunday's from a weekend lie-in and that night's weekday bedtime), so
    /// the day is bounded rather than a night; 22 h keeps the meal times
    /// under a day.
    static let dayRange = 480...1_320

    init(wake: Int, bed: Int, source: Source) {
        self.wake = wake
        self.bed = bed
        self.source = source
    }

    /// A wake-up and a clock bedtime (minutes after midnight) as one waking
    /// day: the bedtime moves past midnight when it is no later on the clock
    /// than the wake-up, and the day is kept to 8-22 h (the nearer bound).
    init(wake: Int, bedClock: Int, source: Source) {
        let wake = SleepTimes.wrap(wake)
        let clock = SleepTimes.wrap(bedClock)
        let bed = clock <= wake ? clock + 1_440 : clock
        self.init(wake: wake, bed: min(max(bed, wake + Self.dayRange.lowerBound), wake + Self.dayRange.upperBound),
                  source: source)
    }

    /// Worked out from the member's own sleep, a reminder or a pretend
    /// schedule, rather than the defaults: quiet hours then follow it.
    var isLearned: Bool { source != .defaults }

    var windows: MealWindows { MealWindows(wake: wake, bed: bed) }
}

// MARK: - The week's times

/// When the member usually wakes and falls asleep, weekdays and weekends
/// apart (review, 2026-11-29 pm), and where that came from: what each
/// waking day's `WakeTimes` are taken from.
struct SleepPattern: Equatable {
    /// The wake-up on a weekday morning, minutes after midnight.
    var weekdayWake: Int
    /// On a weekend morning (the calendar's weekend: Saturday and Sunday).
    var weekendWake: Int
    /// The bedtime of a night that ends on a weekday (Sunday to Thursday
    /// evenings), minutes after midnight on the clock.
    var weekdayBed: Int
    /// The bedtime of a night that ends on a weekend day (Friday and
    /// Saturday evenings).
    var weekendBed: Int
    var source: WakeTimes.Source
    /// When it was worked out; nil for the defaults.
    var updated: Date?

    static let defaults = SleepPattern(wake: WakeTimes.defaultWake, bed: WakeTimes.defaultBed, source: .defaults, updated: nil)

    init(weekdayWake: Int, weekendWake: Int, weekdayBed: Int, weekendBed: Int, source: WakeTimes.Source, updated: Date?) {
        self.weekdayWake = SleepTimes.wrap(weekdayWake)
        self.weekendWake = SleepTimes.wrap(weekendWake)
        self.weekdayBed = SleepTimes.wrap(weekdayBed)
        self.weekendBed = SleepTimes.wrap(weekendBed)
        self.source = source
        self.updated = updated
    }

    /// The same wake-up and bedtime every day (`bed` on the clock, or past
    /// midnight).
    init(wake: Int, bed: Int, source: WakeTimes.Source, updated: Date?) {
        self.init(weekdayWake: wake, weekendWake: wake, weekdayBed: bed, weekendBed: bed, source: source, updated: updated)
    }

    var isLearned: Bool { source != .defaults }

    /// The same times and source, whenever they were worked out.
    func sameTimes(as other: SleepPattern) -> Bool {
        weekdayWake == other.weekdayWake && weekendWake == other.weekendWake && weekdayBed == other.weekdayBed
            && weekendBed == other.weekendBed && source == other.source
    }

    /// The waking day that starts on `day`: the wake-up of its kind, and the
    /// bedtime of the next day's kind (the night that bedtime starts ends
    /// on the next day).
    func times(for day: Date, calendar: Calendar) -> WakeTimes {
        let midnight = calendar.startOfDay(for: day)
        let next = calendar.date(byAdding: .day, value: 1, to: midnight) ?? midnight
        return WakeTimes(wake: calendar.isDateInWeekend(midnight) ? weekendWake : weekdayWake,
                         bedClock: calendar.isDateInWeekend(next) ? weekendBed : weekdayBed, source: source)
    }

    // MARK: Waking days

    /// The waking day that starts at `day`'s midnight, with the time that
    /// belongs to it.
    func wakingDay(startingOn day: Date, calendar: Calendar) -> WakingDay {
        let midnight = calendar.startOfDay(for: day)
        let before = calendar.date(byAdding: .day, value: -1, to: midnight) ?? midnight
        let start = middleOfNight(after: before, calendar: calendar)
        let end = middleOfNight(after: midnight, calendar: calendar)
        return WakingDay(midnight: midnight, times: times(for: midnight, calendar: calendar), range: start..<max(start, end))
    }

    /// The waking day a moment belongs to (a night's first half goes with
    /// the evening before it).
    func wakingDay(containing date: Date, calendar: Calendar) -> WakingDay {
        let today = calendar.startOfDay(for: date)
        for offset in [0, -1, 1] {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let candidate = wakingDay(startingOn: day, calendar: calendar)
            if candidate.range.contains(date) { return candidate }
        }
        return wakingDay(startingOn: today, calendar: calendar)
    }

    /// Halfway between the end of the meal times of the waking day that
    /// starts on `day` and the start of the next day's.
    private func middleOfNight(after day: Date, calendar: Calendar) -> Date {
        let next = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        let end = MealWindows.date(times(for: day, calendar: calendar).windows.span.end, after: day, calendar: calendar) ?? next
        let start = MealWindows.date(times(for: next, calendar: calendar).windows.span.start, after: next, calendar: calendar) ?? next
        return end.addingTimeInterval(start.timeIntervalSince(end) / 2)
    }

    // MARK: Meals

    /// What breathes on the food card at `now` (owner-approved 2026-11-29):
    /// in a main meal's window that meal, unless it's logged; in a snack
    /// window the main meal before it while that one isn't logged (it was
    /// probably eaten and not logged yet), else the snack button, unless a
    /// snack went in during this window; at night nothing. Logged means
    /// among this waking day's meals so far, so a night-shift lunch logged
    /// before midnight still counts after it, and last night's late dinner
    /// never counts as today's.
    func focus(at now: Date, meals: [MealEntry], calendar: Calendar) -> MealFocus? {
        let day = wakingDay(containing: now, calendar: calendar)
        let minute = day.minute(of: now, calendar: calendar)
        let eaten = meals.filter { $0.date >= day.range.lowerBound && $0.date <= now }
        func logged(_ slot: MealSlot) -> Bool { eaten.contains { $0.mealSlot == slot } }
        switch day.windows.phase(at: minute) {
        case .meal(let slot):
            return logged(slot) ? nil : .meal(slot)
        case .snack(let before, let window):
            if !logged(before) { return .meal(before) }
            guard let start = MealWindows.date(window.start, after: day.midnight, calendar: calendar) else { return nil }
            return eaten.contains { $0.mealSlot == .snack && $0.date >= start } ? nil : .snack
        case .gap, .night:
            return nil
        }
    }

    /// The meal of the day a meal logged without one (the scan, the quick
    /// log from the Food page) counts as, from its time and the
    /// waking day it falls in: a main meal's window gives that meal (past
    /// midnight, a snack once that waking day has it, so a late bite never
    /// fills the next calendar day's tile); a snack window (or the short gap
    /// where there's none) the main meal before it while that one isn't
    /// logged, else a snack. At night, after dinner's window and before
    /// midnight is a late dinner while there's none; any other night time is
    /// a snack.
    func slot(forMealAt date: Date, among meals: [MealEntry], calendar: Calendar) -> MealSlot {
        let day = wakingDay(containing: date, calendar: calendar)
        let minute = day.minute(of: date, calendar: calendar)
        func logged(_ slot: MealSlot) -> Bool { meals.contains { $0.mealSlot == slot && day.range.contains($0.date) } }
        switch day.windows.phase(at: minute) {
        case .meal(let slot):
            return minute >= 1_440 && logged(slot) ? .snack : slot
        case .snack(let before, _), .gap(let before):
            return logged(before) ? .snack : before
        case .night:
            return minute >= day.windows.span.end && minute < 1_440 && !logged(.dinner) ? .dinner : .snack
        }
    }

    /// The main meal whose window a moment is in; nil between meals and at
    /// night.
    func mainMeal(at date: Date, calendar: Calendar) -> MealSlot? {
        let day = wakingDay(containing: date, calendar: calendar)
        guard case .meal(let slot) = day.windows.phase(at: day.minute(of: date, calendar: calendar)) else { return nil }
        return slot
    }
}

/// One waking day: the midnight it counts from, its times and meal windows,
/// and the time that belongs to it, from halfway through the night before
/// to halfway through the night after (01:00 to 01:00 on the defaults), so
/// every moment belongs to exactly one.
struct WakingDay: Equatable {
    let midnight: Date
    let times: WakeTimes
    let range: Range<Date>

    var windows: MealWindows { times.windows }

    /// A moment's minute counted from `midnight` on the clock: past 1,440 on
    /// the next calendar day, negative on the one before.
    func minute(of date: Date, calendar: Calendar) -> Int {
        let days = calendar.days(from: midnight, to: date)
        return days * 1_440 + SleepTimes.minuteOfDay(date, calendar: calendar)
    }

    /// The meals that belong to it.
    func meals(_ meals: [MealEntry]) -> [MealEntry] {
        meals.filter { range.contains($0.date) }
    }
}

// MARK: - The shared schedule

/// The meal times Today, the food card, meal saving and the nudges read: the
/// learned (or default) wake and bed times and the windows they give. The
/// root view refreshes it when Apple Health's nights load, a sleep log or
/// the wind-down reminder changes, the day turns, the time zone changes and
/// the app comes back.
@Observable
final class MealSchedule {
    static let shared = MealSchedule()

    /// The times in use, by kind of day.
    private(set) var pattern: SleepPattern

    /// Today's waking day's times.
    var times: WakeTimes { pattern.times(for: Date(), calendar: .current) }

    @ObservationIgnored private let defaults: UserDefaults
    #if DEBUG
    /// `-meal.schedule HH:MM-HH:MM` (the shared schedule only): a pretend
    /// wake-up and bedtime, every day, that no refresh replaces.
    @ObservationIgnored private let pretend: SleepPattern?
    #endif

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        #if DEBUG
        let pretend = defaults === UserDefaults.standard ? Self.pretendPattern() : nil
        self.pretend = pretend
        pattern = pretend ?? Self.saved(defaults)
        #else
        pattern = Self.saved(defaults)
        #endif
    }

    /// The times of the waking day that starts on `day`.
    func times(for day: Date, calendar: Calendar = .current) -> WakeTimes {
        pattern.times(for: day, calendar: calendar)
    }

    /// The waking day a moment belongs to (`SleepPattern.wakingDay`).
    func wakingDay(containing date: Date, calendar: Calendar = .current) -> WakingDay {
        pattern.wakingDay(containing: date, calendar: calendar)
    }

    /// What breathes on the food card at `now` (`SleepPattern.focus`).
    func focus(at now: Date, meals: [MealEntry], calendar: Calendar = .current) -> MealFocus? {
        pattern.focus(at: now, meals: meals, calendar: calendar)
    }

    /// The meal it's time for on Today's line (2026-12-24): a main meal in
    /// its own window, the snack between two of them once the one before is
    /// logged, if the member has it on the line and hasn't logged it. The
    /// big button in the tab bar breathes by it too.
    func due(at now: Date, meals: [MealEntry], line: [DayTask], calendar: Calendar = .current) -> MealSlot? {
        let slot: MealSlot
        switch focus(at: now, meals: meals, calendar: calendar) {
        case .meal(let meal):
            guard mainMeal(at: now, calendar: calendar) == meal else { return nil }
            slot = meal
        case .snack: slot = .snack
        case nil: return nil
        }
        return line.contains(.meal(slot)) ? slot : nil
    }

    /// The meal of the day a meal logged at `date` without one counts as
    /// (`SleepPattern.slot`); `meals` are the others logged.
    func slot(forMealAt date: Date, among meals: [MealEntry], calendar: Calendar = .current) -> MealSlot {
        pattern.slot(forMealAt: date, among: meals, calendar: calendar)
    }

    /// The main meal whose window a moment is in (`SleepPattern.mainMeal`).
    func mainMeal(at date: Date, calendar: Calendar = .current) -> MealSlot? {
        pattern.mainMeal(at: date, calendar: calendar)
    }

    // MARK: Learning

    /// Works the times out again from the stores. Health's nights count once
    /// Health has been read this launch; until then a result learned from
    /// Health stands, and it goes once Health is disconnected or reset. True
    /// when the times changed (the nudges are re-laid).
    @discardableResult
    func refresh(daily: DailyStore, health: AppleHealth, now: Date = Date()) -> Bool {
        let nights: [AppleHealth.SleepNight]? = health.access == .asked && health.lastRefresh == nil ? nil : health.nights
        let changed = refresh(nights: nights, sleepLogs: daily.sleepLogs, bedtime: daily.bedtimeReminder,
                              sleepGoal: health.sleepGoalMinutes, healthConnected: health.access == .asked, now: now)
        #if DEBUG
        // `-meal.selftest`: each live refresh, what it had and what it kept.
        if ProcessInfo.processInfo.arguments.contains("-meal.selftest") {
            let first = Calendar.current.date(byAdding: .day, value: -13, to: Calendar.current.startOfDay(for: now)) ?? now
            let health = nights.map { "\($0.filter { $0.day >= first }.count) of \($0.count) nights in the last 14 days" } ?? "not read yet"
            let logs = daily.sleepLogs.filter { $0.wakeMinutes != nil }.count
            print("Meal schedule refresh: Health \(health), \(logs) sleep logs with Woke at, reminder \(daily.bedtimeReminder.isOn ? "on" : "off")"
                  + " -> \(Self.patternText(pattern))\(changed ? ", changed" : "")")
        }
        #endif
        return changed
    }

    /// `nights`: nil while Health hasn't been read yet (not the same as
    /// none). A fresh result from Health or the log replaces the kept one; a
    /// reminder or the defaults replace it only once nothing learned is
    /// kept, or what's kept is 30 days old. `healthConnected` false drops a
    /// result Health's nights gave.
    @discardableResult
    func refresh(nights: [AppleHealth.SleepNight]?, sleepLogs: [SleepLog], bedtime: BedtimeReminder,
                 sleepGoal: Int, healthConnected: Bool = true, now: Date = Date(),
                 calendar: Calendar = .current) -> Bool {
        #if DEBUG
        if pretend != nil { return false }
        #endif
        let zone = calendar.timeZone
        let since = movedSince(zone: zone, now: now)
        let fresh = Self.learn(nights: nights ?? [], logs: sleepLogs, bedtime: bedtime, sleepGoal: sleepGoal,
                               since: since, now: now, calendar: calendar)
        var kept = Self.saved(defaults, now: now, zone: zone)
        if !healthConnected && kept.source == .health { kept = .defaults }
        let learned: Set<WakeTimes.Source> = [.health, .logs]
        let next: SleepPattern
        if nights == nil && kept.source == .health {
            next = kept
        } else if learned.contains(fresh.source) || !learned.contains(kept.source) {
            next = fresh
            save(fresh, zone: zone)
        } else {
            next = kept
        }
        guard !next.sameTimes(as: pattern) else { return false }
        pattern = next
        return true
    }

    /// The best source with enough data: Health, the log, the reminder,
    /// else the defaults. `since`: only nights slept from then count (a
    /// move to another time zone). Pure, for the self-test.
    static func learn(nights: [AppleHealth.SleepNight], logs: [SleepLog], bedtime: BedtimeReminder, sleepGoal: Int,
                      since: Date? = nil, now: Date, calendar: Calendar) -> SleepPattern {
        fromHealth(nights, since: since, now: now, calendar: calendar)
            ?? fromLogs(logs, since: since, now: now, calendar: calendar)
            ?? fromReminder(bedtime, sleepGoal: sleepGoal, now: now)
            ?? .defaults
    }

    /// Apple Health's main sleep over the last 14 nights (each 4-12 h), at
    /// least 3, by the day each night ended (`pattern`).
    static func fromHealth(_ nights: [AppleHealth.SleepNight], since: Date? = nil, now: Date,
                           calendar: Calendar) -> SleepPattern? {
        let today = calendar.startOfDay(for: now)
        let first = calendar.startOfDay(-13, from: today)
        let recent = nights.filter { night in
            let minutes = Int(night.end.timeIntervalSince(night.start) / 60)
            return night.day >= first && night.day <= today && WakeTimes.nightRange.contains(minutes)
                && night.start >= since ?? .distantPast
        }
        guard recent.count >= 3 else { return nil }
        return pattern(recent.map { Night(day: $0.day, wake: SleepTimes.minuteOfDay($0.end, calendar: calendar),
                                          bed: SleepTimes.minuteOfDay($0.start, calendar: calendar)) },
                       source: .health, now: now, calendar: calendar)
    }

    /// The sleep log's nights with a "Woke at" over the last 14 days (each
    /// 4-12 h), at least 2: the wake-ups, and each wake-up less the hours
    /// logged as the bedtime.
    static func fromLogs(_ logs: [SleepLog], since: Date? = nil, now: Date, calendar: Calendar) -> SleepPattern? {
        let today = calendar.startOfDay(for: now)
        let first = calendar.startOfDay(-13, from: today)
        let recent: [Night] = logs.compactMap { log in
            guard let wake = log.wakeMinutes, (0..<1_440).contains(wake), WakeTimes.nightRange.contains(log.minutes),
                  let day = DayKey.date(log.day, calendar: calendar), day >= first, day <= today,
                  let woke = MealWindows.date(wake, after: day, calendar: calendar),
                  woke.addingTimeInterval(-Double(log.minutes) * 60) >= since ?? .distantPast else { return nil }
            return Night(day: day, wake: wake, bed: wake - log.minutes)
        }
        guard recent.count >= 2 else { return nil }
        return pattern(recent, source: .logs, now: now, calendar: calendar)
    }

    /// The wind-down reminder, when it is on, as the bedtime, with the
    /// wake-up the sleep goal later; the same every day.
    static func fromReminder(_ reminder: BedtimeReminder, sleepGoal: Int, now: Date) -> SleepPattern? {
        guard reminder.isOn else { return nil }
        let bed = reminder.hour * 60 + reminder.minute
        let night = min(max(sleepGoal, WakeTimes.nightRange.lowerBound), WakeTimes.nightRange.upperBound)
        return SleepPattern(wake: bed + night, bed: bed, source: .reminder, updated: now)
    }

    /// A night by the day it ended on, its wake-up and its bedtime on the
    /// clock.
    fileprivate struct Night {
        let day: Date
        let wake: Int
        let bed: Int
    }

    /// The four times from nights: the weekday ones from the nights that
    /// ended on a weekday and the weekend ones from those that ended on a
    /// weekend day, whenever there are 3 of that kind; from all of them
    /// otherwise.
    private static func pattern(_ nights: [Night], source: WakeTimes.Source, now: Date,
                                calendar: Calendar) -> SleepPattern? {
        let weekend = nights.filter { calendar.isDateInWeekend($0.day) }
        let weekday = nights.filter { !calendar.isDateInWeekend($0.day) }
        func own(_ alike: [Night]) -> [Night] { alike.count >= 3 ? alike : nights }
        guard let weekdayWake = SleepTimes.circularMedian(own(weekday).map(\.wake)),
              let weekendWake = SleepTimes.circularMedian(own(weekend).map(\.wake)),
              let weekdayBed = SleepTimes.circularMedian(own(weekday).map(\.bed)),
              let weekendBed = SleepTimes.circularMedian(own(weekend).map(\.bed)) else { return nil }
        return SleepPattern(weekdayWake: weekdayWake, weekendWake: weekendWake, weekdayBed: weekdayBed,
                            weekendBed: weekendBed, source: source, updated: now)
    }

    // MARK: Kept on the device

    private enum Keys {
        static let weekdayWake = "meal.schedule.weekday.wake"
        static let weekendWake = "meal.schedule.weekend.wake"
        static let weekdayBed = "meal.schedule.weekday.bed"
        static let weekendBed = "meal.schedule.weekend.bed"
        static let source = "meal.schedule.source"
        static let updated = "meal.schedule.updated"
        /// The time zone of the last refresh, and so of the kept result.
        static let zone = "meal.schedule.zone"
        /// When a move to a time zone on another clock was noticed.
        static let movedAt = "meal.schedule.movedAt"
        static let result = [weekdayWake, weekendWake, weekdayBed, weekendBed, source, updated]
        /// The first build's single pair (2026-11-29 am, never shipped).
        static let legacy = ["meal.schedule.wake", "meal.schedule.bed"]
    }

    /// A result older than this is no longer used.
    static let staleAfter: TimeInterval = 30 * 24 * 3600
    /// How long nights slept before a move to another time zone are left
    /// out: after 14 days none of them is recent anyway.
    static let moveWindow: TimeInterval = 14 * 24 * 3600

    /// The times kept by the last refresh, for the nudges re-laid in the
    /// background without the stores (`NudgeInputs.fromDisk`); the defaults
    /// when none were kept, they don't read, they're 30 days old or they
    /// were learned in a time zone on another clock than `zone`.
    static func saved(_ defaults: UserDefaults = .standard, now: Date = Date(), zone: TimeZone = .current) -> SleepPattern {
        guard let raw = defaults.string(forKey: Keys.source), let source = WakeTimes.Source(rawValue: raw),
              source != .defaults, source != .debug,
              let updated = defaults.object(forKey: Keys.updated) as? Date,
              now.timeIntervalSince(updated) < staleAfter,
              sameClock(defaults.string(forKey: Keys.zone), zone, at: now) else { return .defaults }
        let values = [Keys.weekdayWake, Keys.weekendWake, Keys.weekdayBed, Keys.weekendBed]
            .compactMap { defaults.object(forKey: $0) as? Int }
        guard values.count == 4, values.allSatisfy({ (0..<1_440).contains($0) }) else { return .defaults }
        return SleepPattern(weekdayWake: values[0], weekendWake: values[1], weekdayBed: values[2], weekendBed: values[3],
                            source: source, updated: updated)
    }

    /// Whether a time zone kept by an earlier refresh shows the same clock
    /// as `zone` at `now`: the same zone, an alias or a neighbour on the
    /// same offset (daylight saving moves both, so it never counts as a
    /// move); none kept counts as the same.
    static func sameClock(_ kept: String?, _ zone: TimeZone, at now: Date) -> Bool {
        guard let kept, kept != zone.identifier else { return true }
        return TimeZone(identifier: kept)?.secondsFromGMT(for: now) == zone.secondsFromGMT(for: now)
    }

    /// Notes the time zone each refresh runs in. A move to a zone on another
    /// clock drops the kept result and is remembered for 14 days: the
    /// nights slept before it read hours off on the new clock, so only
    /// those since count. Returns when the move was noticed, while that
    /// still matters.
    private func movedSince(zone: TimeZone, now: Date) -> Date? {
        if !Self.sameClock(defaults.string(forKey: Keys.zone), zone, at: now) {
            defaults.set(now, forKey: Keys.movedAt)
            for key in Keys.result { defaults.removeObject(forKey: key) }
        }
        defaults.set(zone.identifier, forKey: Keys.zone)
        guard let moved = defaults.object(forKey: Keys.movedAt) as? Date else { return nil }
        guard now.timeIntervalSince(moved) < Self.moveWindow else {
            defaults.removeObject(forKey: Keys.movedAt)
            return nil
        }
        return moved
    }

    /// Keeps a fresh result (the defaults leave nothing behind).
    private func save(_ pattern: SleepPattern, zone: TimeZone) {
        for key in Keys.legacy { defaults.removeObject(forKey: key) }
        guard pattern.source != .defaults, pattern.source != .debug else {
            for key in Keys.result { defaults.removeObject(forKey: key) }
            return
        }
        defaults.set(pattern.weekdayWake, forKey: Keys.weekdayWake)
        defaults.set(pattern.weekendWake, forKey: Keys.weekendWake)
        defaults.set(pattern.weekdayBed, forKey: Keys.weekdayBed)
        defaults.set(pattern.weekendBed, forKey: Keys.weekendBed)
        defaults.set(pattern.source.rawValue, forKey: Keys.source)
        defaults.set(pattern.updated ?? Date(), forKey: Keys.updated)
        defaults.set(zone.identifier, forKey: Keys.zone)
    }
}

// MARK: - DEBUG launch arguments and self-test

#if DEBUG
extension MealSchedule {
    /// "07:30" (or "7:30") as minutes after midnight; nil for anything else.
    static func clockMinutes(_ text: String) -> Int? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    /// `-meal.schedule 07:00-23:30`: a pretend wake-up and bedtime, every
    /// day (a bedtime earlier on the clock than the wake-up is after
    /// midnight: `15:00-07:00` is a night shift).
    static func pretendPattern() -> SleepPattern? {
        guard let text = UserDefaults.standard.string(forKey: "meal.schedule") else { return nil }
        let parts = text.split(separator: "-")
        guard parts.count == 2, let wake = clockMinutes(String(parts[0])), let bed = clockMinutes(String(parts[1])) else {
            return nil
        }
        return SleepPattern(wake: wake, bed: bed, source: .debug, updated: nil)
    }

    /// `-meal.clock 07:00`: the moment the food card's focus is worked out
    /// for, today at that time, so any moment can be shown on the Simulator.
    static func pretendClock(on day: Date, calendar: Calendar = .current) -> Date? {
        guard let text = UserDefaults.standard.string(forKey: "meal.clock"), let minutes = clockMinutes(text) else {
            return nil
        }
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }

    /// "05:00", "24:30" (minutes of a waking day, past midnight as 24:xx).
    static func clockText(_ minutes: Int) -> String {
        let sign = minutes < 0 ? "-" : ""
        let value = abs(minutes)
        return sign + String(format: "%02d:%02d", value / 60, value % 60)
    }

    /// One line per window: "B 05:00-09:30 · s 09:30-11:00 · L …".
    static func windowsText(_ windows: MealWindows) -> String {
        func text(_ window: MealWindows.Window?) -> String {
            window.map { "\(clockText($0.start))-\(clockText($0.end))" } ?? "none"
        }
        return "B \(text(windows.breakfast)) · s \(text(windows.morningSnack)) · L \(text(windows.lunch))"
            + " · s \(text(windows.afternoonSnack)) · D \(text(windows.dinner))"
    }

    /// "weekday W 06:35 B 23:40 · weekend W 09:15 B 01:00 (health)".
    static func patternText(_ pattern: SleepPattern) -> String {
        "weekday W \(clockText(pattern.weekdayWake)) B \(clockText(pattern.weekdayBed))"
            + " · weekend W \(clockText(pattern.weekendWake)) B \(clockText(pattern.weekendBed)) (\(pattern.source.rawValue))"
    }

    /// The windows, the median, the learning, the waking days, the focus
    /// rule, the meal a meal counts as, the nudge times and the sleep log's
    /// old files, against what the owner approved on 2026-11-29 and the
    /// review's cases. Returns what failed (empty when all held) and a few
    /// lines of what was checked.
    static func selfTest() -> (failures: [String], lines: [String]) {
        var failures: [String] = []
        var lines: [String] = []
        func check(_ holds: Bool, _ what: @autoclosure () -> String) {
            if !holds { failures.append(what()) }
        }
        func hm(_ text: String) -> Int {
            let parts = text.split(separator: ":").compactMap { Int($0) }
            return parts.count == 2 ? parts[0] * 60 + parts[1] : -1
        }
        func window(_ start: String, _ end: String) -> MealWindows.Window {
            MealWindows.Window(start: hm(start), end: hm(end))
        }
        func expect(_ name: String, wake: String, bed: String, _ windows: [MealWindows.Window?]) {
            let found = WakeTimes(wake: hm(wake), bedClock: hm(bed), source: .debug).windows
            let got = [found.breakfast, found.morningSnack, found.lunch, found.afternoonSnack, found.dinner]
            check(got == windows, "\(name): \(windowsText(found))")
            lines.append("\(name) W \(wake) / B \(bed): \(windowsText(found))")
        }

        // The approved fixed windows are the defaults' exactly.
        expect("defaults", wake: "06:00", bed: "22:30",
               [window("05:00", "09:30"), window("09:30", "11:00"), window("11:00", "14:00"),
                window("14:00", "17:00"), window("17:00", "21:00")])
        let standardWindows = WakeTimes.defaults.windows
        check(standardWindows.phase(at: hm("04:59")) == .night && standardWindows.phase(at: hm("21:00")) == .night
              && standardWindows.phase(at: hm("05:00")) == .meal(.breakfast)
              && standardWindows.phase(at: hm("20:59")) == .meal(.dinner), "defaults: nothing 21:00-05:00")
        expect("later", wake: "07:00", bed: "23:30",
               [window("06:00", "10:30"), window("10:30", "12:00"), window("12:00", "15:00"),
                window("15:00", "18:00"), window("18:00", "22:00")])
        expect("early", wake: "05:00", bed: "21:30",
               [window("04:00", "08:30"), window("08:30", "11:00"), window("11:00", "14:00"),
                window("14:00", "16:00"), window("16:00", "20:00")])
        expect("late riser", wake: "10:00", bed: "01:30",
               [window("09:00", "13:30"), window("13:30", "15:00"), window("15:00", "18:00"),
                window("18:00", "20:00"), window("20:00", "24:00")])
        expect("night shift", wake: "15:00", bed: "07:00",
               [window("14:00", "18:30"), window("18:30", "20:00"), window("20:00", "23:00"),
                window("23:00", "25:30"), window("25:30", "29:30")])
        // A short day keeps dinner 2 h, 30 min after lunch, with no snack
        // window in a gap under 45 min.
        let short = MealWindows(wake: hm("08:00"), bed: hm("20:00"))
        check(short.dinner == window("16:30", "18:30") && short.afternoonSnack == nil
              && short.phase(at: hm("16:10")) == .gap(after: .lunch), "short day: \(windowsText(short))")
        // A waking day is held to 8-22 h: a weekend lie-in to 10:45 and the
        // weekday bedtime that night (22:30) stand as they are.
        check(WakeTimes(wake: hm("10:45"), bedClock: hm("22:30"), source: .health).bed == hm("22:30")
              && WakeTimes(wake: hm("14:00"), bedClock: hm("20:00"), source: .health).bed == hm("22:00")
              && WakeTimes(wake: hm("06:00"), bedClock: hm("05:00"), source: .health).bed == hm("06:00") + 1_320,
              "the waking day's 8-22 h")

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        // November 2026: the 30th is a Monday, the 28th and 29th a weekend.
        func at(_ day: Int, _ clock: String) -> Date {
            let minutes = hm(clock)
            return calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: minutes / 60,
                                                      minute: minutes % 60)) ?? Date()
        }
        func every(_ wake: String, _ bed: String, _ source: WakeTimes.Source = .debug) -> SleepPattern {
            SleepPattern(wake: hm(wake), bed: hm(bed), source: source, updated: nil)
        }
        func clock(_ date: Date) -> String { clockText(SleepTimes.minuteOfDay(date, calendar: calendar)) }

        // Waking days. A night-shift worker's 02:00 is the dinner of the
        // waking day that began the afternoon before; 10:00 is their night.
        let nightShift = every("15:00", "07:00")
        let shift = nightShift.wakingDay(containing: at(30, "02:00"), calendar: calendar)
        check(shift.midnight == calendar.startOfDay(for: at(29, "12:00"))
              && shift.windows.phase(at: shift.minute(of: at(30, "02:00"), calendar: calendar)) == .meal(.dinner),
              "night shift at 02:00: \(shift.minute(of: at(30, "02:00"), calendar: calendar)) after \(shift.midnight)")
        let shiftMorning = nightShift.wakingDay(containing: at(30, "10:00"), calendar: calendar)
        check(shiftMorning.windows.phase(at: shiftMorning.minute(of: at(30, "10:00"), calendar: calendar)) == .night,
              "night shift at 10:00 isn't night")
        // On the defaults two waking days meet at 01:00, halfway through
        // the night.
        let sundayDay = SleepPattern.defaults.wakingDay(startingOn: at(29, "12:00"), calendar: calendar)
        let mondayDay = SleepPattern.defaults.wakingDay(startingOn: at(30, "12:00"), calendar: calendar)
        check(sundayDay.range.upperBound == mondayDay.range.lowerBound && mondayDay.range.lowerBound == at(30, "01:00")
              && SleepPattern.defaults.wakingDay(containing: at(30, "00:30"), calendar: calendar) == sundayDay,
              "the defaults' waking days meet at \(clock(mondayDay.range.lowerBound))")

        // The circular median.
        let median = SleepTimes.circularMedian([hm("23:50"), hm("00:10"), hm("00:20")]) ?? -1
        check(abs(median - 7) <= 5, "circular median of 23:50, 00:10, 00:20: \(clockText(median))")
        check(SleepTimes.circularMedian([hm("06:10"), hm("06:40"), hm("06:20"), hm("06:30")]) == hm("06:25"),
              "an even count's median")
        lines.append("circular median of 23:50, 00:10, 00:20 = \(clockText(median)) (their mean is 00:07)")

        // The focus rule on the defaults.
        func meal(_ slot: MealSlot, _ day: Int, _ clock: String) -> MealEntry {
            MealEntry(date: at(day, clock), title: slot.rawValue,
                      items: [MealEntry.Item(name: "Food", grams: 0, kcal: 300, proteinG: 10, fatG: 10, carbsG: 30)],
                      source: .manual, slot: slot)
        }
        let standard = SleepPattern.defaults
        func focus(_ clock: String, _ meals: [MealEntry]) -> MealFocus? {
            standard.focus(at: at(30, clock), meals: meals, calendar: calendar)
        }
        let breakfast = meal(.breakfast, 30, "07:30")
        let snack = meal(.snack, 30, "10:15")
        check(focus("07:00", []) == .meal(.breakfast), "07:00, nothing logged: \(String(describing: focus("07:00", [])))")
        check(focus("10:00", []) == .meal(.breakfast), "10:00, no breakfast: \(String(describing: focus("10:00", [])))")
        check(focus("10:00", [breakfast]) == .snack, "10:00, breakfast logged: \(String(describing: focus("10:00", [breakfast])))")
        check(focus("10:30", [breakfast, snack]) == nil, "10:30, snack logged: \(String(describing: focus("10:30", [breakfast, snack])))")
        check(focus("08:00", [breakfast]) == nil, "08:00, breakfast logged: a logged tile never breathes")
        check(focus("21:30", []) == nil, "21:30: \(String(describing: focus("21:30", [])))")
        check(focus("15:00", [breakfast]) == .meal(.lunch), "15:00, no lunch: the lunch tile")
        check(focus("15:00", [breakfast, meal(.lunch, 30, "12:30")]) == .snack, "15:00, lunch logged: the snack button")
        check(focus("15:30", [breakfast, meal(.lunch, 30, "12:30"), snack]) == .snack,
              "a morning snack doesn't count in the afternoon")
        check(focus("18:00", [meal(.dinner, 29, "19:00")]) == .meal(.dinner), "yesterday's dinner doesn't count today")
        lines.append("focus (defaults): 07:00 breakfast · 10:00 breakfast · 10:00 with breakfast snack · 10:30 with a snack none · 21:30 none")

        // The meal a meal logged without a tile counts as.
        func slot(_ clock: String, _ meals: [MealEntry]) -> MealSlot {
            standard.slot(forMealAt: at(30, clock), among: meals, calendar: calendar)
        }
        check(slot("08:00", []) == .breakfast && slot("10:00", []) == .breakfast && slot("10:00", [breakfast]) == .snack
              && slot("12:00", [breakfast]) == .lunch && slot("15:00", []) == .lunch
              && slot("15:00", [meal(.lunch, 30, "12:30")]) == .snack && slot("18:00", []) == .dinner
              && slot("22:00", []) == .dinner && slot("22:00", [meal(.dinner, 30, "19:00")]) == .snack
              && slot("00:30", []) == .snack && slot("04:30", []) == .snack,
              "slots at save: 08:00 \(slot("08:00", [])), 10:00 \(slot("10:00", [])), 15:00 \(slot("15:00", [])), 22:00 \(slot("22:00", [])), 00:30 \(slot("00:30", []))")

        // Learning: Health first (a nap-free main sleep, 4-12 h only).
        func night(_ day: Int, bed: String, wake: String) -> AppleHealth.SleepNight {
            let end = at(day, wake)
            var start = at(day, bed)
            if start >= end { start = calendar.date(byAdding: .day, value: -1, to: start) ?? start }
            let minutes = Int(end.timeIntervalSince(start) / 60)
            return AppleHealth.SleepNight(day: calendar.startOfDay(for: end), asleepMinutes: minutes, coreMinutes: 0,
                                          deepMinutes: 0, remMinutes: 0, start: start, end: end)
        }
        let monday = at(30, "12:00")
        // Weekdays up at 6:20-6:50, weekends at 9:00-9:30 after a late
        // night; the 1 h "night" of the 20th is noise.
        let watch = [night(21, bed: "01:10", wake: "09:20"), night(22, bed: "00:50", wake: "09:00"),
                     night(23, bed: "23:10", wake: "06:30"), night(24, bed: "23:30", wake: "06:40"),
                     night(25, bed: "00:20", wake: "06:50"), night(26, bed: "23:40", wake: "06:20"),
                     night(27, bed: "23:50", wake: "06:35"), night(28, bed: "00:40", wake: "09:10"),
                     night(29, bed: "01:20", wake: "09:30"), night(20, bed: "04:00", wake: "05:00")]
        func learned(_ nights: [AppleHealth.SleepNight], at now: Date) -> SleepPattern {
            learn(nights: nights, logs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: now, calendar: calendar)
        }
        // Monday: weekday wake-ups, and a weekday night's bedtime tonight.
        let weekday = learned(watch, at: monday).times(for: monday, calendar: calendar)
        check(weekday.source == .health && weekday.wake == hm("06:35") && weekday.bed == hm("23:40"),
              "Health, Monday: \(weekday.source) \(clockText(weekday.wake))-\(clockText(weekday.bed))")
        // Saturday: the weekend's wake-ups, and Saturday night's late bedtime.
        let saturday = learned(watch, at: at(28, "18:00")).times(for: at(28, "18:00"), calendar: calendar)
        check(saturday.source == .health && saturday.wake == hm("09:10") && saturday.bed == hm("00:50") + 1_440,
              "Health, Saturday: \(clockText(saturday.wake))-\(clockText(saturday.bed))")
        // Sunday: a weekend wake-up, but tonight leads into Monday.
        let sunday = learned(watch, at: at(29, "12:00")).times(for: at(29, "12:00"), calendar: calendar)
        check(sunday.source == .health && sunday.wake == hm("09:15") && sunday.bed == hm("23:40"),
              "Health, Sunday: \(clockText(sunday.wake))-\(clockText(sunday.bed))")
        lines.append("Health: Monday W \(clockText(weekday.wake)) B \(clockText(weekday.bed)) · Saturday W \(clockText(saturday.wake)) B \(clockText(saturday.bed)) · Sunday W \(clockText(sunday.wake)) B \(clockText(sunday.bed))")
        check(learned(Array(watch.prefix(2)), at: monday).source == .defaults, "2 nights are too few")
        // A late weekend riser who goes to bed early on weekdays (review):
        // Sunday's bedtime is the weekday one, not one rebuilt from the
        // weekend wake-up (which gave 02:45 and a 23:30 dinner nudge).
        let lieIn = (16...29).map { day in
            calendar.isDateInWeekend(at(day, "12:00")) ? night(day, bed: "00:30", wake: "10:45")
                                                       : night(day, bed: "22:30", wake: "06:30")
        }
        let lieInSunday = learned(lieIn, at: at(29, "12:00")).times(for: at(29, "12:00"), calendar: calendar)
        let lieInDinner = NudgePlanner.mealNudgeMinutes(lieInSunday).dinner
        check(lieInSunday.wake == hm("10:45") && lieInSunday.bed == hm("22:30") && lieInDinner < lieInSunday.bed - 30,
              "Sunday after weekend lie-ins: W \(clockText(lieInSunday.wake)) B \(clockText(lieInSunday.bed)), dinner nudge \(clockText(lieInDinner))")
        lines.append("weekend lie-ins, Sunday: W \(clockText(lieInSunday.wake)) B \(clockText(lieInSunday.bed)), dinner nudge \(clockText(lieInDinner))")

        // The log's "Woke at": 2 in 14 days.
        let logs = [SleepLog(day: "2026-11-28", minutes: 450, wakeMinutes: hm("07:10")),
                    SleepLog(day: "2026-11-29", minutes: 480, wakeMinutes: hm("07:30")),
                    SleepLog(day: "2026-11-27", minutes: 120, wakeMinutes: hm("05:00")),
                    SleepLog(day: "2026-11-26", minutes: 450)]
        let fromLog = learn(nights: [], logs: logs, bedtime: BedtimeReminder(), sleepGoal: 480, now: monday, calendar: calendar)
            .times(for: monday, calendar: calendar)
        check(fromLog.source == .logs && fromLog.wake == hm("07:20") && fromLog.bed == hm("23:35"),
              "the log: \(fromLog.source) \(clockText(fromLog.wake))-\(clockText(fromLog.bed))")
        lines.append("sleep log: W \(clockText(fromLog.wake)) B \(clockText(fromLog.bed))")
        check(learn(nights: [], logs: Array(logs.prefix(1)), bedtime: BedtimeReminder(), sleepGoal: 480,
                    now: monday, calendar: calendar).source == .defaults, "1 log is too few")
        // The wind-down reminder, then the defaults.
        let reminder = learn(nights: [], logs: [], bedtime: BedtimeReminder(isOn: true, hour: 22, minute: 15),
                             sleepGoal: 480, now: monday, calendar: calendar).times(for: monday, calendar: calendar)
        check(reminder.source == .reminder && reminder.wake == hm("06:15") && reminder.bed == hm("22:15"),
              "the reminder: \(clockText(reminder.wake))-\(clockText(reminder.bed))")
        check(learn(nights: [], logs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: monday, calendar: calendar) == .defaults,
              "no data isn't the defaults")

        // What's kept: a learned result stands until it's 30 days old, goes
        // with Health, and a move to another clock starts the count again.
        // One suite of its own, emptied before and after, so runs leave
        // nothing.
        let suite = "meal.schedule.selftest"
        UserDefaults.standard.removePersistentDomain(forName: suite)
        if let store = UserDefaults(suiteName: suite) {
            let schedule = MealSchedule(defaults: store)
            schedule.refresh(nights: watch, sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: monday, calendar: calendar)
            check(schedule.pattern.source == .health, "a refresh with nights didn't learn from Health")
            schedule.refresh(nights: nil, sleepLogs: logs, bedtime: BedtimeReminder(), sleepGoal: 480, now: monday, calendar: calendar)
            check(schedule.pattern.source == .health, "Health's result gave way before Health was read")
            schedule.refresh(nights: [], sleepLogs: [], bedtime: BedtimeReminder(isOn: true), sleepGoal: 480, now: monday, calendar: calendar)
            check(schedule.pattern.source == .health, "a reminder replaced a learned result")
            let later = monday.addingTimeInterval(31 * 86_400)
            check(MealSchedule.saved(store, now: later, zone: calendar.timeZone) == .defaults, "a 31-day-old result is still used")
            schedule.refresh(nights: [], sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: later, calendar: calendar)
            check(schedule.pattern == .defaults, "a stale result wasn't dropped: \(schedule.pattern.source)")
            schedule.refresh(nights: watch, sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: monday, calendar: calendar)
            schedule.refresh(nights: [], sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, healthConnected: false,
                             now: monday, calendar: calendar)
            check(schedule.pattern == .defaults, "Health's result outlived Health: \(schedule.pattern.source)")

            // Learned in Hanoi, then a flight to London.
            UserDefaults.standard.removePersistentDomain(forName: suite)
            var london = Calendar(identifier: .gregorian)
            london.timeZone = TimeZone(identifier: "Europe/London") ?? .current
            let traveller = MealSchedule(defaults: store)
            traveller.refresh(nights: watch, sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: at(26, "12:00"), calendar: calendar)
            check(traveller.pattern.source == .health, "no Hanoi result before the flight")
            check(MealSchedule.saved(store, now: at(26, "12:00"), zone: london.timeZone) == .defaults,
                  "a result learned in Hanoi times London's nudges")
            traveller.refresh(nights: watch, sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: at(26, "20:00"), calendar: london)
            check(traveller.pattern == .defaults, "nights slept in Hanoi still count in London: \(traveller.pattern.source)")
            traveller.refresh(nights: watch, sleepLogs: [], bedtime: BedtimeReminder(), sleepGoal: 480, now: at(29, "20:00"), calendar: london)
            check(traveller.pattern.source == .health, "3 nights in London aren't learned: \(traveller.pattern.source)")
            UserDefaults.standard.removePersistentDomain(forName: suite)
        }

        // Meals by waking day. A night-shift snack at Monday 00:30, with
        // that shift's breakfast and lunch logged on Sunday, is a snack,
        // and Monday's lunch is still open.
        let profile = UserProfile(sex: .male, goal: .getFit, heightCm: 175, weightKg: 70, weekdays: [])
        func inputs(_ pattern: SleepPattern, _ meals: [MealEntry], profile: UserProfile? = profile) -> NudgeInputs {
            NudgeInputs(sessions: [], profile: profile, experience: .beginner, unit: .kg, water: [], meals: meals,
                        weights: [], waterTarget: 2_000, pattern: pattern)
        }
        let shiftMeals = [meal(.breakfast, 29, "15:30"), meal(.lunch, 29, "20:30")]
        let shiftSnack = nightShift.slot(forMealAt: at(30, "00:30"), among: shiftMeals, calendar: calendar)
        check(shiftSnack == .snack, "night shift, Monday 00:30 after Sunday's lunch: \(shiftSnack)")
        let shiftPlan = NudgePlanner.plan(inputs(nightShift, shiftMeals + [meal(shiftSnack, 30, "00:30")]), enabled: [.meals],
                                          firedToday: 0, now: at(30, "00:40"), calendar: calendar)
        check(shiftPlan.contains { $0.fire == at(30, "03:45") } && shiftPlan.contains { $0.fire == at(30, "21:15") },
              "night shift, planned at 00:40: \(shiftPlan.map { clock($0.fire) })")
        // A dinner logged after midnight is the evening's: Monday's dinner
        // still breathes, and its nudge still comes.
        let lateNights = every("10:30", "03:00")
        let lateSlot = lateNights.slot(forMealAt: at(30, "00:45"), among: [], calendar: calendar)
        let lateDinner = meal(lateSlot, 30, "00:45")
        let lateNudges = NudgePlanner.meals(inputs(lateNights, [lateDinner]), day: calendar.startOfDay(for: monday), calendar: calendar)
        check(lateSlot == .dinner && lateNights.focus(at: at(30, "22:00"), meals: [lateDinner], calendar: calendar) == .meal(.dinner)
              && lateNudges.contains { $0.kind == .meals && $0.fire == at(30, "23:45") },
              "a dinner after midnight: \(lateSlot), Monday's nudges \(lateNudges.map { clock($0.fire) })")
        // A bite after midnight once dinner's in is a snack.
        let lateEater = every("09:00", "02:30")
        check(lateEater.slot(forMealAt: at(24, "00:20"), among: [meal(.dinner, 23, "21:30")], calendar: calendar) == .snack
              && lateEater.slot(forMealAt: at(24, "00:20"), among: [], calendar: calendar) == .dinner
              && lateEater.focus(at: at(24, "21:30"), meals: [meal(.dinner, 24, "00:20")], calendar: calendar) == .meal(.dinner),
              "a bite at 00:20 after dinner (W 09:00 / B 02:30)")
        lines.append("waking days: night-shift 00:30 snack, nudges \(shiftPlan.map { clock($0.fire) }) · dinner at 00:45 is \(lateSlot), Monday's dinner nudge \(lateNudges.last.map { clock($0.fire) } ?? "none")")

        // The nudges on the defaults keep their times.
        let nudges = NudgePlanner.mealNudgeMinutes(.defaults)
        let quiet = NudgePlanner.quietHours(.defaults, after: monday, calendar: calendar)
        check(nudges.lunch == hm("12:15") && nudges.dinner == hm("19:15") && nudges.breakfast == hm("07:45")
              && NudgePlanner.behindMinute(.defaults) == hm("21:00") && quiet.start == hm("22:30") && quiet.end == hm("07:30"),
              "default nudges: \(clockText(nudges.breakfast)) \(clockText(nudges.lunch)) \(clockText(nudges.dinner)) behind \(clockText(NudgePlanner.behindMinute(.defaults)))")
        lines.append("nudges (defaults): breakfast \(clockText(nudges.breakfast)), lunch \(clockText(nudges.lunch)), dinner \(clockText(nudges.dinner)), behind \(clockText(NudgePlanner.behindMinute(.defaults))), quiet \(clockText(quiet.start))-\(clockText(quiet.end))")
        let later = every("07:00", "23:30", .health)
        let laterNudges = NudgePlanner.mealNudgeMinutes(later.times(for: monday, calendar: calendar))
        let laterBehind = NudgePlanner.behindMinute(later.times(for: monday, calendar: calendar))
        let laterQuiet = NudgePlanner.quietHours(later, after: monday, calendar: calendar)
        check(laterNudges.breakfast == hm("08:15") && laterNudges.lunch == hm("13:15") && laterNudges.dinner == hm("20:15")
              && laterBehind == hm("21:30") && laterQuiet.start == hm("23:00") && laterQuiet.end == hm("07:15"),
              "W 07:00 / B 23:30 nudges")
        lines.append("nudges (W 07:00 / B 23:30): breakfast \(clockText(laterNudges.breakfast)), lunch \(clockText(laterNudges.lunch)), dinner \(clockText(laterNudges.dinner)), behind \(clockText(laterBehind)), quiet \(clockText(laterQuiet.start))-\(clockText(laterQuiet.end))")
        let planned = NudgePlanner.meals(inputs(.defaults, [meal(.lunch, 28, "12:00")]), day: calendar.startOfDay(for: monday), calendar: calendar)
        check(planned.map { SleepTimes.minuteOfDay($0.fire, calendar: calendar) } == [hm("07:45"), hm("12:15"), hm("19:15")],
              "the day's meal nudges: \(planned.map { clock($0.fire) })")
        let lateRiser = every("10:00", "01:30", .health)
        check(NudgePlanner.isQuiet(at(30, "09:00"), calendar: calendar, pattern: lateRiser)
              && !NudgePlanner.isQuiet(at(30, "10:30"), calendar: calendar, pattern: lateRiser)
              && NudgePlanner.isQuiet(at(30, "01:10"), calendar: calendar, pattern: lateRiser)
              && !NudgePlanner.isQuiet(at(30, "00:30"), calendar: calendar, pattern: lateRiser), "a late riser's quiet hours")
        // Tomorrow is planned with tomorrow's times: Friday night's plan
        // puts Saturday's breakfast after the weekend wake-up, not the
        // weekday one (review: 07:50 for someone up at 9:10 on Saturdays).
        let fridayWatch = watch + [night(14, bed: "00:30", wake: "09:05"), night(15, bed: "01:00", wake: "09:25")]
        let friday = learned(fridayWatch, at: at(27, "22:00"))
        let saturdayWake = friday.times(for: at(28, "12:00"), calendar: calendar).wake
        let fridayPlan = NudgePlanner.plan(inputs(friday, [meal(.dinner, 26, "19:00")]), enabled: [.meals], firedToday: 0,
                                           now: at(27, "22:00"), calendar: calendar)
        let saturdayBreakfast = fridayPlan.first { calendar.isDate($0.fire, inSameDayAs: at(28, "12:00")) }
        check(saturdayWake >= hm("09:00") && saturdayBreakfast.map {
                  SleepTimes.minuteOfDay($0.fire, calendar: calendar) >= saturdayWake + 75
                      && !NudgePlanner.isQuiet($0.fire, calendar: calendar, pattern: friday)
              } == true,
              "Saturday's first nudge from Friday night: \(saturdayBreakfast.map { clock($0.fire) } ?? "none"), weekend wake-up \(clockText(saturdayWake))")
        lines.append("Friday night's plan: Saturday's breakfast nudge \(saturdayBreakfast.map { clock($0.fire) } ?? "none") (weekend wake-up \(clockText(saturdayWake)))")
        // Three a day by the day each goes off: a night shift's dinner
        // nudge after midnight takes a place in the next day's three.
        let everyDay = UserProfile(sex: .male, goal: .getFit, heightCm: 175, weightKg: 70, weekdays: Array(1...7))
        let shiftWeek = NudgePlanner.plan(inputs(nightShift, [meal(.breakfast, 29, "15:30")], profile: everyDay),
                                          enabled: [.meals, .training], firedToday: 0, now: at(29, "16:00"), calendar: calendar)
        let perDay = Dictionary(grouping: shiftWeek) { calendar.startOfDay(for: $0.fire) }.mapValues(\.count)
        check(perDay.values.allSatisfy { $0 <= NudgePlanner.dailyCap }, "night shift, nudges a day: \(shiftWeek.map { clock($0.fire) })")
        // The evening nudge stays out of quiet hours, and lists dinner only
        // once dinner's window has opened.
        let earlyBird = every("03:30", "19:15", .health)
        let earlyBehind = NudgePlanner.behindMinute(earlyBird.times(for: monday, calendar: calendar))
        check(earlyBehind == hm("18:30") && !NudgePlanner.isQuiet(at(30, "18:30"), calendar: calendar, pattern: earlyBird),
              "an early bed's evening nudge: \(clockText(earlyBehind))")
        let open = [meal(.lunch, 27, "12:00")]
        check(NudgePlanner.behind(inputs(nightShift, open), day: calendar.startOfDay(for: monday), calendar: calendar) == nil
              && NudgePlanner.behind(inputs(.defaults, open), day: calendar.startOfDay(for: monday), calendar: calendar) != nil,
              "the evening nudge's dinner before dinner time")

        // The sleep log's old files still read, and a "Woke at" of another
        // type reads as none.
        let decoder = JSONDecoder()
        let old = #"{"day": "2026-11-28", "id": "8DDADDEE-472B-4E5C-A2AB-006B3E57A335", "minutes": 480}"#
        let typed = #"{"day": "2026-11-29", "id": "9DDADDEE-472B-4E5C-A2AB-006B3E57A335", "minutes": 450, "wakeMinutes": 410}"#
        let other = #"{"day": "2026-11-29", "id": "9DDADDEE-472B-4E5C-A2AB-006B3E57A335", "minutes": 450, "wakeMinutes": "6:50"}"#
        let oldLog = try? decoder.decode(SleepLog.self, from: Data(old.utf8))
        check(oldLog != nil && oldLog?.minutes == 480 && oldLog?.wakeMinutes == nil, "an old sleep log doesn't read")
        let typedLog = try? decoder.decode(SleepLog.self, from: Data(typed.utf8))
        check(typedLog?.wakeMinutes == 410, "a sleep log's Woke at doesn't read")
        let otherLog = try? decoder.decode(SleepLog.self, from: Data(other.utf8))
        check(otherLog != nil && otherLog?.minutes == 450 && otherLog?.wakeMinutes == nil, "a Woke at of another type fails the log")
        return (failures, lines)
    }

    private static var checked = false

    /// `-meal.selftest`: `selfTest` once a launch, printed with the times
    /// in use; a failure stops a debug build.
    static func checkOnce() {
        guard !checked else { return }
        checked = true
        let (failures, lines) = selfTest()
        let today = shared.times
        let details = lines + ["in use: \(patternText(shared.pattern)); today W \(clockText(today.wake)) B \(clockText(today.bed)): \(windowsText(today.windows))"]
        if failures.isEmpty {
            print("Meal schedule self-test passed\n  " + details.joined(separator: "\n  "))
        } else {
            print("Meal schedule self-test failed: \(failures.joined(separator: "; "))\n  " + details.joined(separator: "\n  "))
            assertionFailure("Meal schedule self-test failed")
        }
    }
}
#endif
