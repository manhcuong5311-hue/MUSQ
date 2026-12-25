//
//  Nudges.swift
//  GymWorkout
//
//  Trigger-timed local nudges (2026-11-27, owner's "Hooked" step 1): the
//  internal triggers — feeling behind, curious, proud — met by a local
//  notification at the moment they matter, worked out on the device from the
//  logs (workouts, meals, water, weigh-ins). Nothing leaves the phone;
//  friends/social pushes are a later round.
//
//  - Training time: on scheduled training days (ProgramAdvisor.plan; rest
//    days never; the profile's weekdays without a schedule), 15 min before
//    the user's usual start (the median first-set time of recent sessions,
//    18:00 without enough of them), unless that day already has sets.
//  - Behind: 90 min before the usual bedtime, kept between 19:00 and 21:30
//    and clear of quiet hours (21:00 with no sleep data), what is still
//    open (water short of the target, dinner not logged once its window
//    has opened, the planned workout), or protein short of the plan.
//  - Proud: the morning after a record set (8:30, or a quarter hour after
//    quiet hours end for a late riser); and a streak milestone of days
//    with anything logged, kept alive in the evening.
//  - Curious: Sunday 17:00, the week's workouts and volume (the Goal
//    check-in keeps 19:00).
//  - Meal times (2026-11-29: timed to when the member wakes and sleeps,
//    `MealSchedule`): breakfast 75 min after the usual wake-up (never
//    sooner than 15 min after quiet hours), lunch 75 min into its window,
//    dinner 135 min into its window (7:45, 12:15 and 19:15 with no data),
//    each while that meal isn't logged in that waking day, for members who
//    log meals at all (no nagging people who never do). Each day is timed
//    by its own wake-up and bedtime (weekday or weekend, review 2026-11-29
//    pm), and a late dinner's nudge after midnight is laid again by the
//    plans made after midnight.
//
//  Rules: at most three a day across types, by the day each goes off
//  (those already delivered today count), never in quiet hours (half an
//  hour before the usual bedtime to a quarter hour after the next day's
//  usual wake-up once those are known, 22:30-7:30 until then), each type
//  can be turned off in Profile › Notifications. Laid for today and
//  tomorrow (and what's left of yesterday's waking day after midnight) and
//  re-laid when the app opens or goes to the background, under ids starting
//  "nudge." so DailyStore's ("water.", "weighin", "balance.") and the
//  Goal's ("goal.") are never touched. A nudge carries its route; tapping it sets
//  `NudgeRouter.shared.pending` for the root view. Sent and opened counts
//  per type stay in UserDefaults on the device (shown in DEBUG builds).
//

import Foundation
import Observation
import UIKit
import UserNotifications

// MARK: - Types

/// The nudge families the user can switch on and off.
nonisolated enum NudgeKind: String, CaseIterable, Identifiable, Sendable {
    case training, behind, proud, recap, meals

    var id: String { rawValue }

    var title: String {
        switch self {
        case .training: return String(localized: "Training time", comment: "Notification settings: nudge type")
        case .behind: return String(localized: "Left for today", comment: "Notification settings: nudge type, evening reminder of what's still open")
        case .proud: return String(localized: "Records and streaks", comment: "Notification settings: nudge type")
        case .recap: return String(localized: "Weekly recap", comment: "Notification settings: nudge type")
        case .meals: return String(localized: "Meal times", comment: "Notification settings: nudge type")
        }
    }

    /// What the settings row says it does; the evening nudge with its time
    /// for this member's bedtime (`NudgePlanner.behindMinute`).
    @MainActor
    func detail(for times: WakeTimes) -> String {
        switch self {
        case .training: return String(localized: "On training days, around the time you usually start.")
        case .behind:
            let minute = SleepTimes.wrap(NudgePlanner.behindMinute(times))
            let time = TodayView.time(minute / 60, minute % 60)
            return String(localized: "At \(time), only if water, a meal or protein is still short.",
                          comment: "Notification settings: the evening nudge, at a time 90 min before the usual bedtime: At 9:00 PM, only if…")
        case .proud: return String(localized: "The morning after a new record, and on streak days.")
        case .recap: return String(localized: "Sunday afternoon: your week in one line.")
        case .meals: return String(localized: "Breakfast, lunch and dinner, timed to when you wake and sleep, only if you haven't logged them.",
                                   comment: "Notification settings: what the meal-time nudges do")
        }
    }

    var symbol: String {
        switch self {
        case .training: return "dumbbell"
        case .behind: return "checklist"
        case .proud: return "trophy"
        case .recap: return "chart.bar"
        case .meals: return "fork.knife"
        }
    }

    /// `@AppStorage` key; every type is on until turned off.
    var storageKey: String { "nudge.on.\(rawValue)" }

    var isOn: Bool { UserDefaults.standard.object(forKey: storageKey) as? Bool ?? true }

    /// Nudges go out only after the user turned them on in Profile ›
    /// Notifications. A permission given for the rest timer or a water
    /// reminder before nudges existed is not a yes to them.
    static let optedInKey = "nudge.optedIn"
    static var optedIn: Bool { UserDefaults.standard.bool(forKey: optedInKey) }

    var sentKey: String { "nudge.sent.\(rawValue)" }
    var openedKey: String { "nudge.opened.\(rawValue)" }
}

/// Where a tapped notification sends the user. `food` is Today with the meal
/// log open, `checkIn` with the evening's eating check-in (2026-12-24);
/// `progress` is the Progress tab, `recap` its page on the
/// weight lifted, which Sunday's notification tells (the front page once
/// another week has begun, `NudgePlanner.recapIsThisWeek`).
nonisolated enum NudgeRoute: String, Sendable {
    case today, train, food, checkIn, progress, recap
    /// A friend's nudge (FriendsInbox, ids "friends.nudge.").
    case friends
}

/// The one route waiting to be shown, set when a notification is tapped.
/// The root view observes `pending`, switches tab and calls `consume()`.
@Observable
final class NudgeRouter {
    static let shared = NudgeRouter()

    var pending: NudgeRoute?

    /// Takes the pending route, leaving none.
    func consume() -> NudgeRoute? {
        defer { pending = nil }
        return pending
    }

    /// A tapped notification: its route, and one more "opened" for a nudge.
    func open(identifier: String, route: String?, kind: String?) {
        if let kind = kind.flatMap(NudgeKind.init(rawValue:)) {
            let key = kind.openedKey
            UserDefaults.standard.set(UserDefaults.standard.integer(forKey: key) + 1, forKey: key)
        }
        pending = route.flatMap(NudgeRoute.init(rawValue:)) ?? Self.route(forIdentifier: identifier)
    }

    /// Routes for the app's other notifications. Any other one (the rest
    /// timer, water and weigh-in reminders) leaves the app where it is, so a
    /// "Rest over" tap never pulls the user out of their workout.
    private static func route(forIdentifier id: String) -> NudgeRoute? {
        if id.hasPrefix("friends.") { return .friends }
        if id.hasPrefix("nudge.") || id.hasPrefix("goal.") { return .today }
        if id.hasPrefix("balance.checkin") { return .checkIn }
        return nil
    }
}

/// Foreground banners for nudges (the app's other reminders go quietly to
/// Notification Center, as before when nothing presented them; friends'
/// notifications not even there, the app shows those itself), and taps
/// routed through `NudgeRouter`.
final class NudgeNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NudgeNotificationDelegate()

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if let kind = FriendPushKind(notification.request.content) {
            Task { @MainActor in FriendsPushService.shared.arrivedWhileOpen(kind) }
            completionHandler([])
            return
        }
        let isNudge = notification.request.identifier.hasPrefix("nudge.")
        completionHandler(isNudge ? [.banner, .list, .sound] : [.list])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.identifier
        let info = response.notification.request.content.userInfo
        let route = info["route"] as? String
        let kind = info["kind"] as? String
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            Task { @MainActor in
                NudgeRouter.shared.open(identifier: id, route: route, kind: kind)
            }
        }
        completionHandler()
    }
}

// MARK: - Inputs

/// What the planner reads: a copy of the logs, from the live stores when the
/// root view has attached them, else read from their files (read-only).
struct NudgeInputs {
    var sessions: [WorkoutSession]
    var profile: UserProfile?
    var experience: TrainingExperience
    var unit: WeightUnit
    var water: [WaterEntry]
    var meals: [MealEntry]
    var weights: [WeightEntry]
    var waterTarget: Int
    /// Not where the amount is a doctor's (a heart or kidney condition),
    /// unless the member set a target of their own.
    var waterCounts = true
    /// Today's list: nothing taken off it is asked for (2026-12-24).
    var routine = DayRoutine()
    /// When the member usually wakes and sleeps, weekdays and weekends apart
    /// (`MealSchedule`): each day's meal nudges, evening nudge and quiet
    /// hours follow that day's times.
    var pattern: SleepPattern

    init(store: WorkoutStore, daily: DailyStore) {
        sessions = store.sessions
        profile = store.profile
        experience = store.experience
        unit = store.unit
        water = daily.water
        meals = daily.meals
        weights = daily.weights
        waterTarget = daily.waterTarget
        waterCounts = Self.waterCounts(profile, ownTarget: daily.waterTargetOverride)
        routine = daily.routine
        pattern = MealSchedule.shared.pattern
    }

    private static func waterCounts(_ profile: UserProfile?, ownTarget: Int?) -> Bool {
        guard ownTarget == nil, let health = profile?.health else { return true }
        return !health.has(.heartDisease) && !health.has(.kidneyDisease)
    }

    /// The times of the waking day that starts on `day`.
    func times(for day: Date, calendar: Calendar) -> WakeTimes {
        pattern.times(for: day, calendar: calendar)
    }

    /// The saved files, decoded without the stores (which would set an
    /// unreadable file aside). Nil before onboarding or when unreadable.
    static func fromDisk() -> NudgeInputs? {
        struct Workouts: Decodable {
            var experience: TrainingExperience
            var unit: WeightUnit?
            var profile: UserProfile?
            var sessions: [WorkoutSession]
            var recompGoal: Bool?
        }
        struct Daily: Decodable {
            var water: [WaterEntry]
            var weights: [WeightEntry]
            var meals: [MealEntry]?
            var waterTargetOverride: Int?
            var routine: DayRoutine?
        }
        // The stores' own decoders are private; both save dates as ISO 8601.
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: WorkoutStore.defaultFileURL),
              let workouts = try? decoder.decode(Workouts.self, from: data) else { return nil }
        var profile = workouts.profile
        if workouts.recompGoal == true { profile?.goal = .recomp }
        let daily = (try? Data(contentsOf: DailyStore.defaultFileURL))
            .flatMap { try? decoder.decode(Daily.self, from: $0) }
        // The wake and bed times the last refresh kept (never a Health
        // reading), or the defaults (also after a move to another time
        // zone the app hasn't seen yet).
        var inputs = NudgeInputs(sessions: workouts.sessions, profile: profile, experience: workouts.experience,
                                 unit: workouts.unit ?? .kg, water: daily?.water ?? [], meals: daily?.meals ?? [],
                                 weights: daily?.weights ?? [],
                                 waterTarget: daily?.waterTargetOverride ?? DailyStore.waterTarget(for: profile),
                                 pattern: MealSchedule.saved())
        inputs.waterCounts = waterCounts(profile, ownTarget: daily?.waterTargetOverride)
        inputs.routine = daily?.routine ?? DayRoutine()
        return inputs
    }

    init(sessions: [WorkoutSession], profile: UserProfile?, experience: TrainingExperience, unit: WeightUnit,
         water: [WaterEntry], meals: [MealEntry], weights: [WeightEntry], waterTarget: Int,
         pattern: SleepPattern = .defaults) {
        self.sessions = sessions
        self.profile = profile
        self.experience = experience
        self.unit = unit
        self.water = water
        self.meals = meals
        self.weights = weights
        self.waterTarget = waterTarget
        self.pattern = pattern
    }
}

// MARK: - Planner

struct PlannedNudge: Equatable {
    var kind: NudgeKind
    var fire: Date
    var title: String
    var body: String
    var route: NudgeRoute
    /// Lower goes first when the day's three are picked.
    var priority: Int
}

/// Works out the nudges for today and tomorrow. Pure: everything comes in.
enum NudgePlanner {
    static let dailyCap = 3
    static let streakMilestones: Set<Int> = [3, 7, 14, 21, 30, 50, 75, 100, 150, 200, 365]

    /// The quiet hours of the night after the waking day that starts on
    /// `day`, in minutes of the day, from `start` up to `end` (across
    /// midnight when `end` is the smaller): half an hour before that day's
    /// usual bedtime to a quarter hour after the next day's usual wake-up
    /// once those are known (2026-11-29), 22:30-7:30 until then.
    static func quietHours(_ pattern: SleepPattern, after day: Date, calendar: Calendar) -> (start: Int, end: Int) {
        guard pattern.isLearned else { return (22 * 60 + 30, 7 * 60 + 30) }
        let next = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day)) ?? day
        return (SleepTimes.wrap(pattern.times(for: day, calendar: calendar).bed - 30),
                SleepTimes.wrap(pattern.times(for: next, calendar: calendar).wake + 15))
    }

    /// Whether a moment falls in quiet hours: the night it's in, each night
    /// running from its waking day's bedtime to the next day's wake-up (a
    /// Friday night ends at the weekend wake-up), or 22:30-7:30 on the
    /// clock with no sleep data.
    static func isQuiet(_ date: Date, calendar: Calendar, pattern: SleepPattern = .defaults) -> Bool {
        guard pattern.isLearned else {
            let minutes = SleepTimes.minuteOfDay(date, calendar: calendar)
            return minutes >= 22 * 60 + 30 || minutes < 7 * 60 + 30
        }
        let today = calendar.startOfDay(for: date)
        return (-2...0).contains { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let next = calendar.date(byAdding: .day, value: 1, to: day),
                  let start = MealWindows.date(pattern.times(for: day, calendar: calendar).bed - 30, after: day, calendar: calendar),
                  let end = MealWindows.date(pattern.times(for: next, calendar: calendar).wake + 15, after: next, calendar: calendar)
            else { return false }
            return date >= start && date < end
        }
    }

    /// When quiet hours end on the morning of a waking day, in its minutes:
    /// a quarter hour after the usual wake-up, 7:30 with no sleep data.
    static func quietEndMinute(_ times: WakeTimes) -> Int {
        times.isLearned ? times.wake + 15 : 7 * 60 + 30
    }

    /// The meal nudges' times in minutes of the waking day (past 1,440 is
    /// the next calendar day, for a night-shift dinner): breakfast 75 min
    /// after the usual wake-up but never sooner than 15 min after quiet
    /// hours, lunch 75 min into its window, dinner 135 min into its window.
    /// 7:45, 12:15 and 19:15 with no sleep data.
    static func mealNudgeMinutes(_ times: WakeTimes) -> (breakfast: Int, lunch: Int, dinner: Int) {
        let windows = times.windows
        return (max(times.wake + 75, quietEndMinute(times) + 15), windows.lunch.start + 75, windows.dinner.start + 135)
    }

    /// The evening "behind" nudge: 90 min before the usual bedtime, kept
    /// between 19:00 and 21:30 and at least 45 min before bedtime, so quiet
    /// hours (from 30 min before) never swallow it; 21:00 with no sleep
    /// data. An early bed (19:15) gets it at 18:30.
    static func behindMinute(_ times: WakeTimes) -> Int {
        let latest = min(21 * 60 + 30, times.bed - 45)
        return min(max(times.bed - 90, min(19 * 60, latest)), latest)
    }

    /// Whether a meal of the day is logged for the waking day that starts
    /// on `day` (`WakingDay`: halfway through the night before to halfway
    /// through the night after), so a night-shift dinner after midnight
    /// still counts for its shift, and last night's late dinner never
    /// counts as today's.
    static func hasLogged(_ slot: MealSlot, _ inputs: NudgeInputs, day: Date, calendar: Calendar) -> Bool {
        let range = inputs.pattern.wakingDay(startingOn: day, calendar: calendar).range
        return inputs.meals.contains { $0.mealSlot == slot && range.contains($0.date) }
    }

    static func plan(_ inputs: NudgeInputs, enabled: Set<NudgeKind>, firedToday: Int,
                     now: Date = Date(), calendar: Calendar = .current) -> [PlannedNudge] {
        guard inputs.profile != nil, !enabled.isEmpty else { return [] }
        let today = calendar.startOfDay(for: now)
        var candidates: [PlannedNudge] = []
        for offset in -1...1 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            // Yesterday's waking day only for a meal nudge timed past
            // midnight (a late or night-shift dinner): the rest of it is
            // over, and the plan made before midnight was removed with it.
            if enabled.contains(.meals) { candidates += meals(inputs, day: day, calendar: calendar) }
            guard offset >= 0 else { continue }
            if enabled.contains(.training), let item = training(inputs, day: day, calendar: calendar) {
                candidates.append(item)
            }
            if enabled.contains(.behind), offset == 0, let item = behind(inputs, day: day, calendar: calendar) {
                candidates.append(item)
            }
            if enabled.contains(.proud) {
                if let item = record(inputs, day: day, calendar: calendar) { candidates.append(item) }
                if let item = streak(inputs, day: day, now: now, calendar: calendar) { candidates.append(item) }
            }
            if enabled.contains(.recap), let item = recap(inputs, day: day, calendar: calendar) {
                candidates.append(item)
            }
        }
        // Three a day by the day each goes off (a dinner nudge after
        // midnight takes a place in the next day's three), today's less
        // those already sent.
        let open = candidates.filter { $0.fire > now && !isQuiet($0.fire, calendar: calendar, pattern: inputs.pattern) }
        var result: [PlannedNudge] = []
        for (day, items) in Dictionary(grouping: open, by: { calendar.startOfDay(for: $0.fire) }) {
            let room = dailyCap - (day == today ? firedToday : 0)
            guard room > 0 else { continue }
            result += items.sorted { ($0.priority, $0.fire) < ($1.priority, $1.fire) }.prefix(room)
        }
        return result.sorted { $0.fire < $1.fire }
    }

    // MARK: Training time

    /// The median start of recent sessions (first completed set), in minutes
    /// of the day; 18:00 with fewer than three.
    static func usualStartMinutes(_ sessions: [WorkoutSession], before day: Date, calendar: Calendar) -> Int {
        let from = calendar.startOfDay(-60, from: day)
        let starts = sessions.filter { $0.day >= from && $0.day < day }.compactMap { session -> Int? in
            guard let first = session.exercises.flatMap(\.completedSets).compactMap(\.completedAt).min() else {
                return nil
            }
            let parts = calendar.dateComponents([.hour, .minute], from: first)
            return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }.sorted()
        guard starts.count >= 3 else { return 18 * 60 }
        return starts[starts.count / 2]
    }

    /// Training reminder (2026-11-28, Dynamic Island round): schedule-aware.
    /// A saved schedule decides — a training day gets "Push day in 15 min 💪",
    /// a rest day never gets one; without a schedule the profile's training
    /// weekdays decide, as before. Fires at the usual start − 15 min.
    // TODO: push-to-start the workout Live Activity from this reminder needs
    // APNs (ActivityKit push-to-start token + a server) — out of scope; for
    // now the activity starts in the app when the first set is marked done.
    static func training(_ inputs: NudgeInputs, day: Date, calendar: Calendar) -> PlannedNudge? {
        guard inputs.routine.line.contains(.workout) else { return nil }
        var scheduledDay: ProgramAdvisor.SplitDay?
        switch ProgramAdvisor.plan(on: day, profile: inputs.profile, calendar: calendar) {
        case .rest:
            return nil
        case .train(let splitDay):
            scheduledDay = splitDay
        case .open:
            guard let weekdays = inputs.profile?.weekdays, weekdays.contains(calendar.component(.weekday, from: day))
            else { return nil }
        }
        let session = inputs.sessions.first { calendar.isDate($0.day, inSameDayAs: day) }
        if session?.hasCompletedSets == true { return nil }
        // A quarter of an hour ahead, on a five-minute mark.
        let start = usualStartMinutes(inputs.sessions, before: day, calendar: calendar) - 15
        let minutes = max(0, start / 5 * 5)
        guard let fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) else {
            return nil
        }
        let title: String
        let body: String
        if let scheduledDay, !scheduledDay.name.isEmpty {
            // The split's day in a label slot (2026-12-15).
            title = String(localized: "In 15 min: \(scheduledDay.dayTitle) 💪",
                           comment: "Nudge title 15 minutes before the usual workout time on a scheduled training day; the split's day as a title: “In 15 min: Push day 💪”")
            body = session?.exercises.isEmpty == false
                ? String(localized: "Your plan is set. Tap to start.", comment: "Nudge body on a training day")
                : String(localized: "Your workout is one tap away 💪", comment: "Nudge body on a training day without a plan yet")
        } else if let group = session?.groups.first {
            let records = RecoveryCalculator(settings: RecoverySettings(experience: inputs.experience))
                .records(from: inputs.sessions, now: fire)
            let recovered = records[group].map { $0.tiredParts.isEmpty } ?? true
            title = String(localized: "Ready to train: \(group.title)",
                           comment: "A split's day or a muscle group as a title: “Ready to train: Push day” (Train greeting), “Ready to train: Chest” (training reminder)")
            body = recovered
                ? String(localized: "\(group.title): recovered 💪 Tap to start.",
                         comment: "Nudge body on a training day; a muscle group, e.g. Chest: recovered")
                : String(localized: "Your plan is set. Tap to start.", comment: "Nudge body on a training day")
        } else {
            title = String(localized: "Training day", comment: "Nudge title on a training day without a plan yet")
            body = String(localized: "Your workout is one tap away 💪", comment: "Nudge body on a training day without a plan yet")
        }
        return PlannedNudge(kind: .training, fire: fire, title: title, body: body, route: .train, priority: 0)
    }

    // MARK: Behind

    /// 90 min before the day's usual bedtime, kept between 19:00 and 21:30
    /// (`behindMinute`; 21:00 with no sleep data).
    static func behind(_ inputs: NudgeInputs, day: Date, calendar: Calendar) -> PlannedNudge? {
        let times = inputs.times(for: day, calendar: calendar)
        guard let fire = MealWindows.date(behindMinute(times), after: day, calendar: calendar) else { return nil }
        let weekAgo = calendar.startOfDay(-7, from: day)
        let todaysMeals = inputs.meals.filter { calendar.isDate($0.date, inSameDayAs: day) }

        let routine = inputs.routine
        // Protein first: one clear number beats a list. Not for someone who
        // took food off Today's list.
        let asksFood = routine.rings.contains(.food) || MealSlot.main.contains { routine.line.contains(.meal($0)) }
        if asksFood, !todaysMeals.isEmpty, let profile = inputs.profile, let plan = NutritionPlan(profile: profile, now: day) {
            let eaten = todaysMeals.reduce(0) { $0 + $1.proteinG }
            let short = Int(plan.protein) - eaten
            if short >= 20 {
                // A whole sentence for each food (2026-12-15).
                let body = short <= 22
                    ? String(localized: "You're \(short) g short on protein — a Greek yogurt covers it.",
                             comment: "Nudge body: grams of protein left (20 to 22), then a food that covers about 20 g")
                    : short <= 40
                        ? String(localized: "You're \(short) g short on protein — a chicken breast covers it.",
                                 comment: "Nudge body: grams of protein left (23 to 40), then a food that covers about 35 g")
                        : String(localized: "You're \(short) g short on protein — a protein shake and a Greek yogurt cover it.",
                                 comment: "Nudge body: grams of protein left (41 or more), then foods that cover about 45 g")
                return PlannedNudge(kind: .behind, fire: fire,
                                    title: String(localized: "Protein check", comment: "Nudge title: protein short of the plan"),
                                    body: body,
                                    route: .food, priority: 1)
            }
        }

        var items: [String] = []
        var onlyFood = true
        // Water, for members who log it.
        if inputs.waterCounts, routine.rings.contains(.water), inputs.water.contains(where: { $0.date >= weekAgo }) {
            let drunk = inputs.water.filter { calendar.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.ml }
            let left = inputs.waterTarget - drunk
            if left > 100 {
                let glasses = max(1, Int((Double(left) / 250).rounded(.up)))
                items.append(String(localized: "\(glasses) glasses of water",
                                    comment: "Nudge list item, 1 or more: 1 glass of water, 3 glasses of water"))
                onlyFood = false
            }
        }
        // Dinner, for members who log meals: the day's dinner (2026-11-29:
        // a meal counts by its meal of the day, so a snack isn't dinner),
        // once its window has opened (a night shift's comes after midnight).
        let dinnerOpens = MealWindows.date(times.windows.dinner.start, after: day, calendar: calendar) ?? fire
        if routine.line.contains(.meal(.dinner)), inputs.meals.contains(where: { $0.date >= weekAgo }), dinnerOpens <= fire,
           !hasLogged(.dinner, inputs, day: day, calendar: calendar) {
            items.append(String(localized: "dinner", comment: "Nudge list item: log dinner"))
        }
        // The planned workout.
        if routine.line.contains(.workout), let weekdays = inputs.profile?.weekdays, weekdays.contains(calendar.component(.weekday, from: day)),
           !(inputs.sessions.first { calendar.isDate($0.day, inSameDayAs: day) }?.hasCompletedSets ?? false) {
            items.append(String(localized: "your workout", comment: "Nudge list item: the day's planned workout"))
            onlyFood = false
        }
        guard !items.isEmpty else { return nil }
        // Joined by " + " as a sign, so no language word sits between them.
        let list = items.joined(separator: " + ")
        let body = String(localized: "Still \(items.count) things today: \(list). Tap to finish.",
                          comment: "Evening nudge: the number of items (1 to 3), then the items joined by +: Still 1 thing today: dinner. Tap to finish.")
        return PlannedNudge(kind: .behind, fire: fire,
                            title: String(localized: "Almost there", comment: "Nudge title: things left today"),
                            body: body, route: onlyFood ? .food : .today, priority: 1)
    }

    // MARK: Proud

    /// The morning after a day with a record set: the heaviest record of it,
    /// at 8:30, or a quarter hour after quiet hours end for someone who
    /// wakes later (2026-11-29), so their quiet hours don't swallow it.
    static func record(_ inputs: NudgeInputs, day: Date, calendar: Calendar) -> PlannedNudge? {
        guard let previous = calendar.date(byAdding: .day, value: -1, to: day),
              let session = inputs.sessions.first(where: { calendar.isDate($0.day, inSameDayAs: previous) }),
              session.hasCompletedSets,
              let fire = MealWindows.date(max(8 * 60 + 30, quietEndMinute(inputs.times(for: day, calendar: calendar)) + 15),
                                          after: day, calendar: calendar) else { return nil }
        var best: (name: String, set: WorkoutSet, timed: Bool)?
        for exercise in session.exercises where !exercise.completedSets.isEmpty {
            let ids = PerformanceHistory.recordSetIDs(for: exercise.exerciseName, in: inputs.sessions)
            for set in exercise.completedSets where ids.contains(set.id) {
                let weight = set.weight ?? 0
                if best == nil || weight > (best?.set.weight ?? 0) {
                    best = (exercise.exerciseName, set, exercise.isTimed)
                }
            }
        }
        guard let best else { return nil }
        let figure: String
        if best.timed {
            figure = SetMeasure.clock(best.set.reps)
        } else if let weight = best.set.weight, weight > 0 {
            figure = inputs.unit.format(weight)
        } else {
            figure = String(localized: "\(best.set.reps) reps", comment: "Record nudge: reps without a load")
        }
        return PlannedNudge(kind: .proud, fire: fire,
                            title: String(localized: "New PR! \(best.name) \(figure) 🏆",
                                          comment: "Nudge title: exercise name (English), then the record weight, reps or time"),
                            body: String(localized: "Yesterday was your best yet. See what changed →",
                                         comment: "Nudge body after a record set"),
                            route: .progress, priority: 2)
    }

    /// Days with anything logged: a set, a meal, water or a weigh-in.
    static func activeDays(_ inputs: NudgeInputs, calendar: Calendar) -> Set<Date> {
        var days = Set(inputs.sessions.filter(\.hasCompletedSets).map { calendar.startOfDay(for: $0.day) })
        days.formUnion(inputs.meals.map { calendar.startOfDay(for: $0.date) })
        days.formUnion(inputs.water.map { calendar.startOfDay(for: $0.date) })
        days.formUnion(inputs.weights.map { calendar.startOfDay(for: $0.date) })
        return days
    }

    /// The run of active days ending on `day`.
    static func streak(endingOn day: Date, in active: Set<Date>, calendar: Calendar) -> Int {
        var count = 0
        var cursor = calendar.startOfDay(for: day)
        while active.contains(cursor), count < 1_000 {
            count += 1
            cursor = calendar.startOfDay(-1, from: cursor)
        }
        return count
    }

    /// Evening of a day whose run up to yesterday is a milestone and that
    /// has nothing logged yet: one log keeps it alive.
    static func streak(_ inputs: NudgeInputs, day: Date, now: Date, calendar: Calendar) -> PlannedNudge? {
        let active = activeDays(inputs, calendar: calendar)
        guard !active.contains(calendar.startOfDay(for: day)),
              let previous = calendar.date(byAdding: .day, value: -1, to: day),
              let fire = calendar.date(bySettingHour: 19, minute: 30, second: 0, of: day) else { return nil }
        // Tomorrow's run counts today only if today is logged.
        let run = streak(endingOn: previous, in: active, calendar: calendar)
        guard streakMilestones.contains(run) else { return nil }
        return PlannedNudge(kind: .proud, fire: fire,
                            // Not "streak": Today's own counts whole days.
                            title: String(localized: "\(run) days of logging in a row 🔥", comment: "Nudge title: days in a row with something logged"),
                            body: String(localized: "Keep it alive tonight: a glass of water, a meal or a set counts.",
                                         comment: "Streak nudge body"),
                            route: .today, priority: 3)
    }

    // MARK: Meals

    /// Breakfast, lunch and dinner at the member's own times for that day
    /// (`mealNudgeMinutes`, 2026-11-29), each while that meal isn't logged
    /// in the day's waking day; breakfast ranks with lunch.
    static func meals(_ inputs: NudgeInputs, day: Date, calendar: Calendar) -> [PlannedNudge] {
        let twoWeeksAgo = calendar.startOfDay(-14, from: day)
        guard inputs.meals.contains(where: { $0.date >= twoWeeksAgo }) else { return [] }
        let minutes = mealNudgeMinutes(inputs.times(for: day, calendar: calendar))
        let body = String(localized: "Log it in one tap.", comment: "Meal-time nudge body")
        let times: [(slot: MealSlot, minute: Int, title: String, priority: Int)] = [
            (.breakfast, minutes.breakfast, String(localized: "Breakfast?", comment: "Nudge title at breakfast time"), 4),
            (.lunch, minutes.lunch, String(localized: "Lunch?", comment: "Nudge title at lunch time"), 4),
            (.dinner, minutes.dinner, String(localized: "Dinner?", comment: "Nudge title at dinner time"), 5),
        ]
        return times.compactMap { item in
            guard inputs.routine.line.contains(.meal(item.slot)),
                  !hasLogged(item.slot, inputs, day: day, calendar: calendar),
                  let fire = MealWindows.date(item.minute, after: day, calendar: calendar) else { return nil }
            return PlannedNudge(kind: .meals, fire: fire, title: item.title, body: body, route: .food, priority: item.priority)
        }
    }

    // MARK: Curious

    /// The week the recap tells is still the one the app calls "this week": on
    /// that Sunday, where weeks start on Monday. Tapped later, or where a new
    /// week began that morning, the page on the weight lifted would say
    /// nothing was lifted yet.
    static func recapIsThisWeek(now: Date = Date(), calendar: Calendar = .current) -> Bool {
        calendar.firstWeekday == 2 && calendar.component(.weekday, from: now) == 1
    }

    /// Sunday afternoon: the Monday-to-Sunday week so far.
    static func recap(_ inputs: NudgeInputs, day: Date, calendar: Calendar) -> PlannedNudge? {
        guard calendar.component(.weekday, from: day) == 1,
              let fire = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: day) else { return nil }
        let monday = calendar.startOfDay(-6, from: day), end = calendar.startOfDay(1, from: day)
        let week = inputs.sessions.filter { $0.day >= monday && $0.day < end && $0.hasCompletedSets }
        guard !week.isEmpty else { return nil }
        let kg = week.reduce(0) { $0 + $1.volume }
        let volume: String
        switch inputs.unit {
        case .kg: volume = String(localized: "\((kg / 1_000).formatted(.number.precision(.fractionLength(1))))\u{00A0}t",
                                  comment: "Training volume in tonnes, e.g. 12.3 t")
        case .lb: volume = inputs.unit.total(kg)
        }
        let body = String(localized: "Your week: \(week.count) workouts, \(volume) volume. See what changed →",
                          comment: "Sunday recap nudge: workouts (1 or more), then the week's volume: Your week: 1 workout, 12.3 t volume.")
        return PlannedNudge(kind: .recap, fire: fire,
                            title: String(localized: "Your week in MUSQ", comment: "Sunday recap nudge title"),
                            body: body, route: .recap, priority: 6)
    }
}

// MARK: - Scheduler

/// Lays the nudges. The root view attaches its live stores; until then (or
/// without them) the saved files are read.
final class NudgeScheduler {
    static let shared = NudgeScheduler()
    static let idPrefix = "nudge."

    private weak var store: WorkoutStore?
    private weak var daily: DailyStore?
    /// Each re-plan waits for the one before, so removals and additions
    /// never interleave.
    private var task: Task<Void, Never>?

    private static let lastPlanKey = "nudge.lastPlan"
    private static let firedDayKey = "nudge.fired.day"
    private static let firedCountKey = "nudge.fired.count"

    func attach(store: WorkoutStore, daily: DailyStore) {
        self.store = store
        self.daily = daily
    }

    /// Re-plans after the previous run, kept alive a moment in the background.
    func replanSoon() {
        let previous = task
        let background = UIApplication.shared.beginBackgroundTask(withName: "Nudges")
        task = Task {
            await previous?.value
            await replan()
            if background != .invalid { UIApplication.shared.endBackgroundTask(background) }
        }
    }

    /// Notifications are allowed for MUSQ.
    static func isAllowed() async -> Bool {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        return [.authorized, .provisional, .ephemeral].contains(status)
    }

    private func replan(now: Date = Date(), calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let firedToday = recordFired(now: now, calendar: calendar)
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier)
            .filter { $0.hasPrefix(Self.idPrefix) })
        UserDefaults.standard.removeObject(forKey: Self.lastPlanKey)

        // Never asks: the settings screen offers notifications.
        guard NudgeKind.optedIn, await Self.isAllowed() else { return }
        let inputs: NudgeInputs?
        if let store, let daily { inputs = NudgeInputs(store: store, daily: daily) } else { inputs = NudgeInputs.fromDisk() }
        guard let inputs else { return }
        let enabled = Set(NudgeKind.allCases.filter(\.isOn))
        let plan = NudgePlanner.plan(inputs, enabled: enabled, firedToday: firedToday, now: now, calendar: calendar)

        var stored: [[String: Any]] = []
        for item in plan {
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.fire)
            let time = String(format: "%02d%02d", parts.hour ?? 0, parts.minute ?? 0)
            let id = "\(Self.idPrefix)\(item.kind.rawValue).\(DayKey.make(item.fire, calendar: calendar))-\(time)"
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.threadIdentifier = "nudge"
            content.userInfo = ["route": item.route.rawValue, "kind": item.kind.rawValue]
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            stored.append(["kind": item.kind.rawValue, "fire": item.fire.timeIntervalSince1970])
        }
        UserDefaults.standard.set(stored, forKey: Self.lastPlanKey)
    }

    /// Counts the last plan's nudges whose time has passed as sent (per type,
    /// and toward today's cap) and returns how many went out today.
    private func recordFired(now: Date, calendar: Calendar) -> Int {
        let defaults = UserDefaults.standard
        let todayKey = DayKey.make(now, calendar: calendar)
        var count = defaults.string(forKey: Self.firedDayKey) == todayKey ? defaults.integer(forKey: Self.firedCountKey) : 0
        let last = defaults.array(forKey: Self.lastPlanKey) as? [[String: Any]] ?? []
        for entry in last {
            guard let raw = entry["kind"] as? String, let kind = NudgeKind(rawValue: raw),
                  let stamp = entry["fire"] as? Double else { continue }
            let fire = Date(timeIntervalSince1970: stamp)
            guard fire <= now else { continue }
            defaults.set(defaults.integer(forKey: kind.sentKey) + 1, forKey: kind.sentKey)
            if calendar.isDate(fire, inSameDayAs: now) { count += 1 }
        }
        defaults.set(todayKey, forKey: Self.firedDayKey)
        defaults.set(count, forKey: Self.firedCountKey)
        return count
    }
}
