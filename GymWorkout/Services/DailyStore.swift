//
//  DailyStore.swift
//  GymWorkout
//
//  The Today tab's log (2026-11-21): water, weigh-ins and their reminders,
//  saved to their own JSON file in Application Support so the workout
//  history is never touched. Also the targets and estimates the tab shows:
//  the day's water, the weight trend, and a workout's energy.
//
//  - Water: about 2.0 L a day for women, 2.5 L for men (EFSA's adequate
//    total water intakes, 2010, food included), 2.25 L otherwise; +300 ml in
//    pregnancy, +700 ml while breastfeeding (EFSA). Training and heat raise
//    the need, so MUSQ sets that much as the drinks target; the user can set
//    their own. With a heart or kidney condition the card says to ask a
//    doctor, since some of them limit fluids.
//  - Weight: the plan follows the 7-day average of the weigh-ins, not the
//    last one, so a salty dinner doesn't move the calories. One weigh-in a
//    day: logging again replaces it, and any can be deleted.
//  - Reminders: water every few hours inside the user's window, for today
//    and tomorrow, refreshed whenever the app opens and dropped for the rest
//    of the day once the target is reached; a daily weigh-in. Balance's
//    eating check-in the same way, today and tomorrow, while eating is
//    scored, and none today once it is checked in or a meal is logged.
//  - Check-ins, sleep estimates and paused weeks belong to calendar days,
//    so they are kept by day key ("2026-11-22"), not by instant: a
//    time-zone change doesn't move them a day.
//  - Bottles (2026-11-29, the bottle shelf): the member's own, up to six,
//    one of them the default Today's water ring logs (`WaterBottle`). A file from
//    before them turns its water buttons into bottles once, on load.
//  - My meals (2026-11-29): meals saved to log again with a tap, up to 30
//    in the member's order (`SavedMeal`), read meal by meal; their photos
//    stay on the device (`SavedMealPhotoStore`). A meal logged from one
//    keeps its id (`MealEntry.savedMealID`), which the suggestions' habits
//    are read from (`SavedMealSuggestions`).
//  - The day's actions (2026-12-24): what Today asks for and in what order,
//    the member's own to change (`DayRoutine`), and the actions ticked by hand,
//    kept by day key.
//

import Foundation
import Observation
import UserNotifications

@Observable
final class DailyStore {

    private(set) var water: [WaterEntry] = []
    private(set) var weights: [WeightEntry] = []
    /// Logged meals, oldest first (see `MealEntry`).
    private(set) var meals: [MealEntry] = []
    /// Balance's evening eating check-ins, one a day.
    private(set) var checkIns: [EatCheckIn] = []
    /// "Slept about…" estimates, one a day.
    private(set) var sleepEstimates: [SleepEstimate] = []
    /// Walks the user added themselves.
    private(set) var stepEntries: [StepsEntry] = []
    /// Nights the user logged by hand (hours slept), one a day.
    private(set) var sleepLogs: [SleepLog] = []
    /// Weeks left out of Balance (sick, travel, deload), by the day key of
    /// the week's first day.
    private(set) var pausedWeeks: Set<String> = []
    /// The member's own bottles (2026-11-29, the bottle shelf), in their
    /// order: at most six, exactly one of them the default, never none
    /// (`WaterBottle.normalized`). They replace the water buttons, which
    /// became bottles once (`WaterBottle.migrated`).
    private(set) var waterBottles: [WaterBottle] = WaterBottle.migrated(from: DailyStore.defaultWaterPresets)
    /// My meals (2026-11-29), in the member's order: at most 30, each with
    /// foods (`SavedMeal.normalized`). See the extension at the end.
    private(set) var savedMeals: [SavedMeal] = []
    /// What Today asks for, in the member's order (2026-12-24). See the
    /// extension at the end.
    private(set) var routine = DayRoutine()
    /// Actions ticked by hand (a stretch, the member's own), their ids by
    /// day key.
    private(set) var ticks: [String: [String]] = [:]
    /// What each day gone by asked for and got (`Journey`), by day key: item
    /// ids, with "-" before one that was missed. Kept from the next morning
    /// on, so a new goal, other training days or an edited list never
    /// changes a day already lived.
    private(set) var livedDays: [String: [String]] = [:]
    var checkInReminder = CheckInReminder() {
        didSet { if checkInReminder != oldValue && !isLoading { save(); refreshRemindersSoon() } }
    }
    var bedtimeReminder = BedtimeReminder() {
        didSet { if bedtimeReminder != oldValue && !isLoading { save(); refreshRemindersSoon() } }
    }

    /// The water buttons a new member had before the bottle shelf, and the
    /// two bottles one starts with now: a glass and a bottle.
    static let defaultWaterPresets = WaterBottle.starterSizes
    /// What a custom water amount can be, in ml.
    static let waterAmountRange = 50...1_500
    /// The user's own target in millilitres; nil follows the profile.
    var waterTargetOverride: Int? {
        didSet { if waterTargetOverride != oldValue && !isLoading { save(); refreshRemindersSoon() } }
    }
    var waterReminder = WaterReminder() {
        didSet { if waterReminder != oldValue && !isLoading { save(); refreshRemindersSoon() } }
    }
    var weighInReminder = WeighInReminder() {
        didSet { if weighInReminder != oldValue && !isLoading { save(); refreshRemindersSoon() } }
    }
    /// Notifications are off for MUSQ in Settings: the reminder rows say so.
    private(set) var notificationsDenied = false

    /// The day's water target as the profile sets it, kept current by the
    /// root view so reminders know when the day is done.
    var profileWaterTarget = 2_250 {
        didSet { if profileWaterTarget != oldValue { refreshRemindersSoon() } }
    }

    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private let fileURL: URL
    /// The current calendar each time, so a time-zone change moves "today".
    private var calendar: Calendar { .current }
    /// The last reminder refresh; each new one waits for it, so two never
    /// interleave their removals and additions.
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(fileURL: URL = DailyStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
    }

    // MARK: - Water

    /// About 2.0 L for women, 2.5 L for men, 2.25 L otherwise; more in
    /// pregnancy and while breastfeeding (EFSA 2010).
    static func waterTarget(for profile: UserProfile?) -> Int {
        var ml: Int
        switch profile?.sex {
        case .female: ml = 2_000
        case .male: ml = 2_500
        default: ml = 2_250
        }
        if let health = profile?.health {
            if health.isPregnant { ml += 300 } else if health.isBreastfeeding { ml += 700 }
        }
        return ml
    }

    var waterTarget: Int { waterTargetOverride ?? profileWaterTarget }

    func waterDrunk(on day: Date) -> Int {
        water.filter { calendar.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.ml }
    }

    func entries(on day: Date) -> [WaterEntry] {
        water.filter { calendar.isDate($0.date, inSameDayAs: day) }.sorted { $0.date < $1.date }
    }

    /// `bottle`: the one of the shelf it was drunk from, whole or in part.
    func addWater(_ ml: Int, from bottle: WaterBottle? = nil, at date: Date = Date()) {
        guard ml > 0 else { return }
        water.append(WaterEntry(date: date, ml: ml, bottleID: bottle?.id))
        save()
        refreshRemindersSoon()
        // Today's mascot drinks with them (2026-12-01).
        if calendar.isDateInToday(date) { MascotDirector.shared.post(.water) }
    }

    func deleteWater(id: UUID) {
        water.removeAll { $0.id == id }
        save()
        refreshRemindersSoon()
    }

    /// Takes back the day's last glass.
    func undoWater(on day: Date = Date()) {
        guard let last = entries(on: day).last else { return }
        water.removeAll { $0.id == last.id }
        save()
        refreshRemindersSoon()
    }

    /// The average a day over the days with water logged among the last
    /// `days`, today included: a day nothing was logged isn't a day of zero.
    func averageWater(days: Int, endingOn day: Date = Date()) -> Int {
        let start = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -(days - 1), to: day) ?? day)
        let window = water.filter { $0.date >= start && $0.date <= day }
        let loggedDays = Set(window.map { calendar.startOfDay(for: $0.date) }).count
        guard loggedDays > 0 else { return 0 }
        return window.reduce(0) { $0 + $1.ml } / loggedDays
    }

    // MARK: - Bottles

    /// The bottle a tap on Today's water ring logs.
    var defaultBottle: WaterBottle {
        waterBottles.first(where: \.isDefault) ?? waterBottles.first ?? WaterBottle.migrated(from: [])[0]
    }

    /// Room for another bottle (six at most).
    var canAddBottle: Bool { waterBottles.count < WaterBottle.maxCount }

    /// The bottles' sizes, the default first, each once: for code that needs
    /// only the millilitres (the water buttons of builds before the shelf).
    var waterPresets: [Int] {
        var seen = Set<Int>()
        return ([defaultBottle] + waterBottles.filter { !$0.isDefault }).map(\.ml).filter { seen.insert($0).inserted }
    }

    func bottle(id: UUID) -> WaterBottle? {
        waterBottles.first { $0.id == id }
    }

    /// Puts a new bottle at the end of the shelf; one marked default takes
    /// over from the old default. False, and nothing added, at six.
    @discardableResult
    func addBottle(_ bottle: WaterBottle) -> Bool {
        guard canAddBottle else { return false }
        var bottle = bottle
        if waterBottles.contains(where: { $0.id == bottle.id }) { bottle.id = UUID() }
        if bottle.isDefault {
            for index in waterBottles.indices { waterBottles[index].isDefault = false }
        }
        waterBottles.append(bottle)
        bottlesChanged()
        return true
    }

    /// The editor's changes to a bottle on the shelf: its name, size, style
    /// and colour. Which bottle is the default stays (`makeDefaultBottle`).
    func updateBottle(_ bottle: WaterBottle) {
        guard let index = waterBottles.firstIndex(where: { $0.id == bottle.id }) else { return }
        var bottle = bottle
        bottle.isDefault = waterBottles[index].isDefault
        waterBottles[index] = bottle
        bottlesChanged()
    }

    /// Takes a bottle off the shelf; the last one stays. Without the
    /// default, the first bottle left becomes it.
    func deleteBottle(id: UUID) {
        guard waterBottles.count > 1, let index = waterBottles.firstIndex(where: { $0.id == id }) else { return }
        waterBottles.remove(at: index)
        bottlesChanged()
    }

    func makeDefaultBottle(id: UUID) {
        guard waterBottles.contains(where: { $0.id == id }) else { return }
        for index in waterBottles.indices { waterBottles[index].isDefault = waterBottles[index].id == id }
        bottlesChanged()
    }

    private func bottlesChanged() {
        waterBottles = WaterBottle.normalized(waterBottles)
        save()
    }

    // MARK: - Weight

    /// One weigh-in a day: logging again replaces that day's.
    func logWeight(_ kg: Double, at date: Date = Date()) {
        guard kg > 20, kg < 400 else { return }
        weights.removeAll { calendar.isDate($0.date, inSameDayAs: date) }
        weights.append(WeightEntry(date: date, kg: kg))
        weights.sort { $0.date < $1.date }
        save()
    }

    func deleteWeight(id: UUID) {
        weights.removeAll { $0.id == id }
        save()
    }

    var latestWeight: WeightEntry? { weights.last }

    func weighedIn(on day: Date) -> Bool {
        weights.contains { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// The average of the weigh-ins in the 7 days up to the end of `date`'s
    /// day; nil when that week has none — an old weigh-in is no average.
    func trendWeight(at date: Date = Date()) -> Double? {
        let end = calendar.startOfDay(1, from: date)
        let start = calendar.startOfDay(-7, from: end)
        let week = weights.filter { $0.date >= start && $0.date < end }
        guard !week.isEmpty else { return nil }
        return week.reduce(0) { $0 + $1.kg } / Double(week.count)
    }

    /// The 7-day average now against the one `days` ago; nil unless both
    /// weeks have weigh-ins.
    func trendChange(days: Int, at date: Date = Date()) -> Double? {
        guard let then = calendar.date(byAdding: .day, value: -days, to: date),
              let now = trendWeight(at: date), let before = trendWeight(at: then) else { return nil }
        return now - before
    }

    // MARK: - Reminders

    /// Asks for notifications the first time a reminder is turned on.
    /// False when the user has turned them off for MUSQ.
    func requestNotifications() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            notificationsDenied = false
            return true
        case .denied:
            notificationsDenied = true
            return false
        default:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            notificationsDenied = !granted
            return granted
        }
    }

    /// Re-lays the reminders after any change, once the previous refresh is
    /// done. The root view calls it when the app becomes active, so the
    /// water reminders always reach a day ahead.
    func refreshRemindersSoon() {
        let previous = refreshTask
        refreshTask = Task {
            await previous?.value
            await refreshReminders()
        }
    }

    /// Re-lays the pending reminders: water for the rest of today (none once
    /// the target is reached) and tomorrow, the daily weigh-in, Balance's
    /// eating check-in (today unless done, and tomorrow) and the wind-down.
    private func refreshReminders(now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter {
            $0.hasPrefix(Self.waterPrefix) || $0 == Self.weighInID || $0.hasPrefix(Self.checkInID) || $0 == Self.bedtimeID
        }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        // The check-in leads nowhere while eating isn't scored.
        let checksIn = checkInReminder.isOn && BalanceSettings.shared.scoresEat
        guard waterReminder.isOn || weighInReminder.isOn || checksIn || bedtimeReminder.isOn else { return }

        // A reminder that is on but was never allowed (permission reset)
        // asks again rather than staying silent.
        var status = await center.notificationSettings().authorizationStatus
        if status == .notDetermined {
            _ = await requestNotifications()
            status = await center.notificationSettings().authorizationStatus
        }
        let allowed = [.authorized, .provisional, .ephemeral].contains(status)
        notificationsDenied = status == .denied
        guard allowed else { return }

        if waterReminder.isOn {
            let target = waterTarget
            let today = calendar.startOfDay(for: now)
            for offset in 0...1 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
                if offset == 0 && waterDrunk(on: now) >= target { continue }
                let hours = waterReminder.hours
                for hour in hours {
                    guard let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day), fire > now else {
                        continue
                    }
                    let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                    let id = "\(Self.waterPrefix)\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)-\(hour)"
                    // Each reminder its own words (2026-12-05): a nudge, a tip or
                    // what water does, fitted to the hour and fixed by the day
                    // and hour, so a re-lay never changes them.
                    let message = WaterReminderCopy.message(hour: hour, among: hours, on: day, target: target,
                                                            calendar: calendar)
                    let content = UNMutableNotificationContent()
                    content.title = message.title
                    content.body = message.body
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
        }

        if weighInReminder.isOn {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Time to weigh in")
            content.body = String(localized: "Before breakfast, after the bathroom: the same time each day keeps the trend honest.")
            content.sound = .default
            var parts = DateComponents()
            parts.hour = weighInReminder.hour
            parts.minute = weighInReminder.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: Self.weighInID, content: content, trigger: trigger))
        }

        // Balance: one a day each, off by default. The check-in is laid a
        // day at a time like the water, so today's is dropped once it is
        // done (a check-in or a logged meal).
        if checksIn {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "How did you eat today?")
            content.body = String(localized: "Two taps: protein, and eating against your plan.",
                                  comment: "The evening check-in reminder's body, under “How did you eat today?”")
            content.sound = .default
            let today = calendar.startOfDay(for: now)
            let doneToday = checkIn(on: now) != nil || !meals(on: now).isEmpty
            for offset in 0...1 {
                if offset == 0 && doneToday { continue }
                guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                      let fire = calendar.date(bySettingHour: checkInReminder.hour, minute: checkInReminder.minute,
                                               second: 0, of: day),
                      fire > now else { continue }
                let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                let id = "\(Self.checkInID).\(DayKey.make(day, calendar: calendar))"
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            }
        }
        if bedtimeReminder.isOn {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Time to wind down")
            content.body = String(localized: "Screens down and lights low: sleep is when the training turns into muscle.")
            content.sound = .default
            var parts = DateComponents()
            parts.hour = bedtimeReminder.hour
            parts.minute = bedtimeReminder.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: Self.bedtimeID, content: content, trigger: trigger))
        }
    }

    private static let waterPrefix = "water."
    private static let weighInID = "weighin"
    private static let checkInID = "balance.checkin"
    private static let bedtimeID = "balance.bedtime"

    /// "2.5 L", "750 ml". The units are in the localized strings, joined to
    /// the number by a no-break space.
    static func litres(_ ml: Int) -> String {
        if ml < 1_000 {
            return String(localized: "\(ml)\u{00A0}ml",
                          comment: "An amount of water under a litre: 750 ml (keep the no-break space)")
        }
        return inLitres(ml)
    }

    /// "0.75 L": in litres under one too, for amounts read side by side.
    static func inLitres(_ ml: Int) -> String {
        let litres = (Double(ml) / 1_000).formatted(.number.precision(.fractionLength(0...2)))
        return String(localized: "\(litres)\u{00A0}L",
                      comment: "An amount of water in litres: 2.5 L (keep the no-break space)")
    }

    // MARK: - Meals

    /// A meal logged without a meal of the day (the scan, the quick log
    /// from the Food page) takes the one the member's own meal
    /// times give its time (2026-11-29, `MealSchedule.slot`), so it lands
    /// where they expect it; meals saved before keep reading their time
    /// (`MealEntry.mealSlot`).
    func addMeal(_ meal: MealEntry) {
        var meal = meal
        if meal.slot == nil {
            meal.slot = MealSchedule.shared.slot(forMealAt: meal.date, among: meals, calendar: calendar)
        }
        meals.append(meal)
        meals.sort { $0.date < $1.date }
        save()
        // A meal logged today stands in for the evening check-in reminder.
        if checkInReminder.isOn { refreshRemindersSoon() }
        // Today's mascot eats with them (2026-12-01).
        if calendar.isDateInToday(meal.date) { MascotDirector.shared.post(.meal) }
    }

    func deleteMeal(id: UUID) {
        meals.removeAll { $0.id == id }
        save()
        if checkInReminder.isOn { refreshRemindersSoon() }
    }

    /// Replaces a logged meal with the member's edit of it (2026-11-22): its
    /// name, time and foods. What the meal came with stays as logged: its
    /// id, where it came from, the scan's confidence and note, and, for each
    /// food still in it (by the item's id), what the scan sent and the AI
    /// model's own grams and kcal. A meal moved to another day moves with
    /// its time. False, and nothing saved, when the meal is no longer in the
    /// log or has no foods left (that's `deleteMeal`).
    @discardableResult
    func updateMeal(_ edited: MealEntry) -> Bool {
        guard !edited.items.isEmpty, let index = meals.firstIndex(where: { $0.id == edited.id }) else { return false }
        let logged = meals[index]
        let loggedItems = Dictionary(logged.items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var meal = edited
        meal.source = logged.source
        meal.confidence = logged.confidence
        meal.aiNote = logged.aiNote
        // The saved meal it was logged from, or was saved as while the
        // editor was open (`linkMeals`): edits never undo that.
        meal.savedMealID = logged.savedMealID
        meal.items = edited.items.map { item in
            guard let before = loggedItems[item.id] else { return item }
            var item = item
            item.aiGrams = before.aiGrams
            item.aiKcal = before.aiKcal
            item.modelGrams = before.modelGrams
            item.modelKcal = before.modelKcal
            return item
        }
        meals[index] = meal
        meals.sort { $0.date < $1.date }
        save()
        // A meal moved into or out of today stands in for the check-in, or no longer does.
        if checkInReminder.isOn { refreshRemindersSoon() }
        return true
    }

    func meals(on day: Date) -> [MealEntry] {
        meals.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// The day's meals of one kind (2026-11-28: breakfast, lunch, dinner or
    /// snacks; a meal logged without one counts by its time), by time.
    func meals(on day: Date, slot: MealSlot) -> [MealEntry] {
        meals(on: day).filter { $0.mealSlot == slot }
    }

    /// The day before's meal of that kind, as one meal to log again ("Same
    /// as yesterday"): its foods together, under their names joined; nil
    /// when none was logged. Yesterday's one meal logged from a saved meal
    /// stays that saved meal's (My meals' habits count it).
    func yesterdaysMeal(_ slot: MealSlot, before day: Date) -> MealEntry? {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return nil }
        let logged = meals(on: yesterday, slot: slot)
        guard !logged.isEmpty else { return nil }
        let title = logged.map(\.title).filter { !$0.isEmpty }.joined(separator: " + ")
        return MealEntry(date: day, title: title, items: logged.flatMap(\.items),
                         source: logged.contains { $0.source == .photo } ? .photo : .manual, slot: slot,
                         savedMealID: logged.count == 1 ? logged[0].savedMealID : nil)
    }

    /// Logs a copy of a meal (yesterday's, from `yesterdaysMeal`) as eaten
    /// now: new ids for it and its foods, so the two never mix in an edit.
    @discardableResult
    func logAgain(_ meal: MealEntry, at date: Date = Date()) -> MealEntry {
        var copy = meal
        copy.id = UUID()
        copy.date = date
        copy.items = meal.items.map { var item = $0; item.id = UUID(); return item }
        copy.confidence = nil
        copy.aiNote = nil
        copy.memberNote = nil
        addMeal(copy)
        return copy
    }

    /// What the day's logged meals add up to.
    func eaten(on day: Date) -> (kcal: Int, proteinG: Int, fatG: Int, carbsG: Int) {
        meals(on: day).reduce((0, 0, 0, 0)) { ($0.0 + $1.kcal, $0.1 + $1.proteinG, $0.2 + $1.fatG, $0.3 + $1.carbsG) }
    }

    // MARK: - Balance check-ins

    /// One check-in a day: checking in again replaces it. Nil for a
    /// question that wasn't asked; with neither answered there is nothing
    /// to keep, so the day's check-in is cleared.
    func setCheckIn(_ protein: EatCheckIn.Protein?, _ plan: EatCheckIn.Plan?, on day: Date = Date()) {
        guard protein != nil || plan != nil else {
            clearCheckIn(on: day)
            return
        }
        let key = DayKey.make(day, calendar: calendar)
        checkIns.removeAll { $0.day == key }
        checkIns.append(EatCheckIn(day: key, protein: protein, plan: plan))
        checkIns.sort { $0.day < $1.day }
        save()
        refreshRemindersSoon()
    }

    func clearCheckIn(on day: Date) {
        let key = DayKey.make(day, calendar: calendar)
        checkIns.removeAll { $0.day == key }
        save()
        refreshRemindersSoon()
    }

    func checkIn(on day: Date) -> EatCheckIn? {
        let key = DayKey.make(day, calendar: calendar)
        return checkIns.last { $0.day == key }
    }

    func setSleepEstimate(_ band: SleepEstimate.Band, on day: Date = Date()) {
        let key = DayKey.make(day, calendar: calendar)
        sleepEstimates.removeAll { $0.day == key }
        sleepEstimates.append(SleepEstimate(day: key, band: band))
        sleepEstimates.sort { $0.day < $1.day }
        save()
    }

    func clearSleepEstimate(on day: Date) {
        let key = DayKey.make(day, calendar: calendar)
        sleepEstimates.removeAll { $0.day == key }
        save()
    }

    func sleepEstimate(on day: Date) -> SleepEstimate? {
        let key = DayKey.make(day, calendar: calendar)
        return sleepEstimates.last { $0.day == key }
    }

    // MARK: - Sleep logged by hand

    /// The longest night a log takes, in minutes.
    static let sleepLogRange = 30...(16 * 60)

    /// Logs the night the user woke from on `day` (logging again replaces
    /// it), with when they woke if given (minutes after midnight; the meal
    /// times learn from it, `MealSchedule`). Balance's estimate for that
    /// night follows, so its Sleep pillar reads the same night.
    func logSleep(minutes: Int, wakeMinutes: Int? = nil, on day: Date = Date()) {
        let minutes = min(max(minutes, Self.sleepLogRange.lowerBound), Self.sleepLogRange.upperBound)
        let key = DayKey.make(day, calendar: calendar)
        sleepLogs.removeAll { $0.day == key }
        sleepLogs.append(SleepLog(day: key, minutes: minutes, wakeMinutes: wakeMinutes.flatMap { (0..<1_440).contains($0) ? $0 : nil }))
        sleepLogs.sort { $0.day < $1.day }
        sleepEstimates.removeAll { $0.day == key }
        sleepEstimates.append(SleepEstimate(day: key, band: SleepEstimate.Band(minutes: minutes)))
        sleepEstimates.sort { $0.day < $1.day }
        save()
        // Last night logged: today's mascot yawns and stretches (2026-12-01).
        if calendar.isDateInToday(day) { MascotDirector.shared.post(.sleepLogged) }
    }

    /// Removes the night's log, and Balance's estimate with it only when it
    /// is still the one the log set (one chosen in Balance afterwards stays).
    func clearSleepLog(on day: Date) {
        let key = DayKey.make(day, calendar: calendar)
        let logged = sleepLogs.last { $0.day == key }
        sleepLogs.removeAll { $0.day == key }
        if let logged {
            let band = SleepEstimate.Band(minutes: logged.minutes)
            sleepEstimates.removeAll { $0.day == key && $0.band == band }
        }
        save()
    }

    func sleepLog(on day: Date) -> SleepLog? {
        let key = DayKey.make(day, calendar: calendar)
        return sleepLogs.last { $0.day == key }
    }

    // MARK: - Journey

    /// The first day anything was logged here (water, a weigh-in, a meal, a
    /// walk, a night, an action ticked), for where Today's days start.
    var firstLogDay: Date? {
        let dates = [water.first?.date, weights.first?.date, meals.first?.date, stepEntries.first?.date,
                     sleepLogs.first.flatMap { DayKey.date($0.day, calendar: calendar) },
                     ticks.keys.min().flatMap { DayKey.date($0, calendar: calendar) }].compactMap { $0 }
        return dates.min().map { calendar.startOfDay(for: $0) }
    }

    // MARK: - Steps added by hand

    func addSteps(_ steps: Int, minutes: Int? = nil, at date: Date = Date()) {
        guard steps > 0, steps <= 100_000 else { return }
        stepEntries.append(StepsEntry(date: date, steps: steps, minutes: minutes))
        stepEntries.sort { $0.date < $1.date }
        save()
    }

    func deleteSteps(id: UUID) {
        stepEntries.removeAll { $0.id == id }
        save()
    }

    func stepEntries(on day: Date) -> [StepsEntry] {
        stepEntries.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// Steps added by hand on a day.
    func manualSteps(on day: Date) -> Int {
        stepEntries(on: day).reduce(0) { $0 + $1.steps }
    }

    /// Hand-added steps by day (start of day), for Apple Health's daily totals.
    var manualStepsByDay: [Date: Double] {
        stepEntries.reduce(into: [:]) { $0[calendar.startOfDay(for: $1.date), default: 0] += Double($1.steps) }
    }

    // MARK: - Paused weeks

    /// Pauses (or resumes) the calendar week that holds `start`.
    func setPaused(_ paused: Bool, week start: Date) {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: start) else { return }
        pausedWeeks = pausedWeeks.filter { !Self.key($0, isIn: week, calendar: calendar) }
        if paused { pausedWeeks.insert(DayKey.make(week.start, calendar: calendar)) }
        save()
    }

    /// Whether the calendar week that holds `start` (any day of it) is
    /// paused.
    func isPaused(week start: Date) -> Bool {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: start) else { return false }
        return pausedWeeks.contains { Self.key($0, isIn: week, calendar: calendar) }
    }

    /// A week's interval includes its end, the next week's first moment.
    private static func key(_ key: String, isIn week: DateInterval, calendar: Calendar) -> Bool {
        guard let day = DayKey.date(key, calendar: calendar) else { return false }
        return day >= week.start && day < week.end
    }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var version = 1
        var water: [WaterEntry]
        var weights: [WeightEntry]
        /// Absent in files saved before meal logging (2026-11-21).
        var meals: [MealEntry]?
        var waterTargetOverride: Int?
        var waterReminder: WaterReminder?
        var weighInReminder: WeighInReminder?
        /// Balance and quick logs (2026-11-22); absent in older files.
        var checkIns: [EatCheckIn]?
        var sleepEstimates: [SleepEstimate]?
        var stepEntries: [StepsEntry]?
        /// Day keys; the first builds of 2026-11-22 saved instants, which
        /// decode as ISO 8601 strings and are turned into keys on load.
        var pausedWeeks: [String]?
        /// The water buttons before the bottle shelf; since 2026-11-29 the
        /// bottles' sizes, still written so an older build keeps its
        /// buttons, and read only by a file without bottles.
        var waterPresets: [Int]?
        var checkInReminder: CheckInReminder?
        var bedtimeReminder: BedtimeReminder?
        /// Nights logged by hand (2026-11-27); absent in older files.
        var sleepLogs: [SleepLog]?
        /// The bottle shelf (2026-11-29), read bottle by bottle
        /// (`WaterBottleList`); absent in older files.
        var waterBottles: WaterBottleList?
        /// My meals (2026-11-29), read meal by meal (`SavedMealList`);
        /// absent in older files, and ignored by older builds.
        var savedMeals: SavedMealList?
        /// The day's actions and the ones ticked by hand (2026-12-24);
        /// absent in older files. `DayRoutine` never fails to read, and the
        /// ticks are read day by day (`DayTicks`).
        var routine: DayRoutine?
        var ticks: DayTicks?
        var livedDays: DayTicks?
    }

    static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Daily", isDirectory: true).appendingPathComponent("daily.json")
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let snapshot = try? JSONDecoder.daily.decode(Snapshot.self, from: data) else {
            // Keep an unreadable file for recovery rather than save over it.
            let stamp = Int(Date().timeIntervalSince1970)
            let aside = fileURL.deletingPathExtension().appendingPathExtension("corrupt-\(stamp).json")
            try? FileManager.default.moveItem(at: fileURL, to: aside)
            return
        }
        isLoading = true
        water = snapshot.water.sorted { $0.date < $1.date }
        weights = snapshot.weights.sorted { $0.date < $1.date }
        meals = (snapshot.meals ?? []).sorted { $0.date < $1.date }
        waterTargetOverride = snapshot.waterTargetOverride
        waterReminder = snapshot.waterReminder ?? WaterReminder()
        weighInReminder = snapshot.weighInReminder ?? WeighInReminder()
        checkIns = (snapshot.checkIns ?? []).map { item in
            var item = item
            item.day = DayKey.normalized(item.day, calendar: calendar)
            return item
        }.sorted { $0.day < $1.day }
        sleepEstimates = (snapshot.sleepEstimates ?? []).map { item in
            var item = item
            item.day = DayKey.normalized(item.day, calendar: calendar)
            return item
        }.sorted { $0.day < $1.day }
        stepEntries = (snapshot.stepEntries ?? []).sorted { $0.date < $1.date }
        pausedWeeks = Set((snapshot.pausedWeeks ?? []).map { DayKey.normalized($0, calendar: calendar) })
        // The bottles; a file from before the shelf (or one whose bottles
        // all failed to read) turns its water buttons into bottles, saved
        // at once below so it happens once.
        var migratesBottles = false
        if let saved = snapshot.waterBottles?.bottles, !saved.isEmpty {
            waterBottles = WaterBottle.normalized(saved)
        } else {
            waterBottles = WaterBottle.migrated(from: snapshot.waterPresets ?? Self.defaultWaterPresets)
            migratesBottles = true
        }
        checkInReminder = snapshot.checkInReminder ?? CheckInReminder()
        bedtimeReminder = snapshot.bedtimeReminder ?? BedtimeReminder()
        sleepLogs = (snapshot.sleepLogs ?? []).map { item in
            var item = item
            item.day = DayKey.normalized(item.day, calendar: calendar)
            return item
        }.sorted { $0.day < $1.day }
        savedMeals = SavedMeal.normalized(snapshot.savedMeals?.meals ?? [])
        routine = snapshot.routine ?? DayRoutine()
        ticks = snapshot.ticks?.days ?? [:]
        livedDays = snapshot.livedDays?.days ?? [:]
        isLoading = false
        if migratesBottles { save() }
        // Photos no saved meal uses any more (a crash mid-save, a restored
        // log), once the file has read.
        if fileURL == Self.defaultFileURL, !savedMeals.isEmpty {
            let kept = Set(savedMeals.compactMap(\.photoID))
            Task.detached(priority: .background) { SavedMealPhotoStore.prune(keeping: kept) }
        }
    }

    private func save() {
        let snapshot = Snapshot(water: water, weights: weights, meals: meals, waterTargetOverride: waterTargetOverride,
                                waterReminder: waterReminder, weighInReminder: weighInReminder,
                                checkIns: checkIns, sleepEstimates: sleepEstimates, stepEntries: stepEntries,
                                pausedWeeks: pausedWeeks.sorted(), waterPresets: waterPresets,
                                checkInReminder: checkInReminder, bedtimeReminder: bedtimeReminder,
                                sleepLogs: sleepLogs, waterBottles: WaterBottleList(waterBottles),
                                savedMeals: SavedMealList(savedMeals), routine: routine,
                                ticks: DayTicks(days: ticks), livedDays: DayTicks(days: livedDays))
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try JSONEncoder.daily.encode(snapshot).write(to: fileURL, options: .atomic)
        } catch {
            assertionFailure("Couldn't save the daily log: \(error)")
        }
    }
}

// MARK: - My meals (2026-11-29)

/// My meals' storage and logging (`SavedMeal`), in this file for the
/// store's private save. The suggestions, the fit against the plan and the
/// offer to save a meal logged again and again are `SavedMealSuggestions`.
extension DailyStore {
    /// Room for another saved meal (30 at most).
    var canAddSavedMeal: Bool { savedMeals.count < SavedMeal.maxCount }

    func savedMeal(id: UUID) -> SavedMeal? {
        savedMeals.first { $0.id == id }
    }

    /// Puts a saved meal in My meals, first by default: a new one is where
    /// the eye is until the member moves it. One whose id is already there
    /// gets a new id. Returns it as saved; nil, and nothing added, at 30 or
    /// with no foods.
    @discardableResult
    func addSavedMeal(_ meal: SavedMeal, at index: Int = 0) -> SavedMeal? {
        guard canAddSavedMeal, !meal.items.isEmpty else { return nil }
        var meal = meal
        if savedMeals.contains(where: { $0.id == meal.id }) { meal.id = UUID() }
        if meal.name.count > SavedMeal.nameLimit { meal.name = String(meal.name.prefix(SavedMeal.nameLimit)) }
        savedMeals.insert(meal, at: min(max(index, 0), savedMeals.count))
        savedMealsChanged()
        return meal
    }

    /// The editor's changes to a saved meal: its name, foods, usual meal
    /// and photo; when it was made stays. A replaced or removed photo's file
    /// goes. Nothing for a meal no longer saved, or with no foods left.
    func updateSavedMeal(_ meal: SavedMeal) {
        guard !meal.items.isEmpty, let index = savedMeals.firstIndex(where: { $0.id == meal.id }) else { return }
        let before = savedMeals[index]
        var meal = meal
        meal.createdAt = before.createdAt
        savedMeals[index] = meal
        if let old = before.photoID, old != meal.photoID { SavedMealPhotoStore.delete(id: old) }
        savedMealsChanged()
    }

    /// Takes a saved meal out of My meals, with its photo. Meals already
    /// logged from it stay in the log with their own photo copies; their
    /// link to it reads as none from then on (no habit, no "In My meals").
    func deleteSavedMeal(id: UUID) {
        guard let index = savedMeals.firstIndex(where: { $0.id == id }) else { return }
        let meal = savedMeals.remove(at: index)
        if let photo = meal.photoID { SavedMealPhotoStore.delete(id: photo) }
        savedMealsChanged()
    }

    /// The manage list's drag, as `List`'s `onMove` gives it.
    func moveSavedMeals(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.sorted().filter { savedMeals.indices.contains($0) }.map { savedMeals[$0] }
        guard !moving.isEmpty else { return }
        var rest = savedMeals.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        let insertAt = destination - source.filter { $0 < destination }.count
        rest.insert(contentsOf: moving, at: min(max(insertAt, 0), rest.count))
        savedMeals = rest
        savedMealsChanged()
    }

    /// Logs a saved meal as a new meal eaten at `date`: its name, its foods
    /// at `scale` times their portions (½, 1½ or 2 from a card's menu,
    /// scaled as the meal editor scales them, `SavedMealPortions`) with new
    /// ids, a copy of its photo under the new meal's id, and its id
    /// (`MealEntry.savedMealID`, which the habits are read from). The meal
    /// of the day is `slot` (the tile the quick log came from, or "Log as"
    /// in a card's menu), else the one it's time for (`addMeal`): the saved
    /// meal's usual meal never overrides the time. Returns the meal as
    /// logged, its meal of the day set, for the toast's Undo (`undoMeal`).
    @discardableResult
    func logSavedMeal(_ saved: SavedMeal, slot: MealSlot? = nil, scale: Double = 1, at date: Date = Date()) -> MealEntry {
        let items = SavedMealPortions.scaled(saved.items, by: scale).map { item -> MealEntry.Item in
            var item = item
            item.id = UUID()
            return item
        }
        let meal = MealEntry(date: date, title: saved.displayName, items: items, source: .manual, slot: slot,
                             savedMealID: saved.id)
        addMeal(meal)
        SavedMealPhotoStore.copy(saved.photoID, toMeal: meal.id)
        return meals.first { $0.id == meal.id } ?? meal
    }

    /// Saves a meal (logged, or about to be) to My meals in one go, as the
    /// quick log's "Also save to My meals" does: its name (or `name`), its
    /// foods at their portions, its meal of the day as the usual one and a
    /// copy of its photo, first in the row; the meal, once in the log,
    /// counts as logged from it. Nil, and nothing saved, at 30 or with no
    /// foods.
    @discardableResult
    func saveMeal(_ meal: MealEntry, name: String? = nil) -> SavedMeal? {
        var saved = SavedMeal(from: meal, name: name)
        saved.photoID = SavedMealPhotoStore.adopt(mealPhotoOf: meal.id)
        guard let added = addSavedMeal(saved) else {
            if let photo = saved.photoID { SavedMealPhotoStore.delete(id: photo) }
            return nil
        }
        linkMeals([meal.id], to: added.id)
        return added
    }

    /// Meals in the log that count as logged from a saved meal from now on:
    /// the one it was saved from, the repeats an offer found. Ids not in
    /// the log are passed over.
    func linkMeals(_ ids: some Sequence<UUID>, to savedID: UUID) {
        let ids = Set(ids)
        var changed = false
        for index in meals.indices where ids.contains(meals[index].id) && meals[index].savedMealID != savedID {
            meals[index].savedMealID = savedID
            changed = true
        }
        if changed { save() }
    }

    /// Whether a meal was logged from one of My meals (a card's tap, the tab
    /// bar's popup), which wears no TYPED badge: the member tapped their own
    /// meal, they didn't type it. A meal typed or scanned and then saved
    /// (THIS MEAL's "Also save to My meals", the meal editor's "Save to My
    /// meals") or linked by an offer carries the saved meal's id too, so the
    /// habits count it, but it was in the log before that saved meal was
    /// made, and keeps its badge (QA 2026-11-29: a typed meal saved as it was
    /// logged lost its TYPED). Read to the second, as daily.json keeps the
    /// times. A saved meal since deleted: as logged from it, as before.
    func isLoggedFromSavedMeal(_ meal: MealEntry) -> Bool {
        guard let id = meal.savedMealID else { return false }
        guard let saved = savedMeal(id: id) else { return true }
        return meal.date.timeIntervalSince1970.rounded(.down) > saved.createdAt.timeIntervalSince1970.rounded(.down)
    }

    /// Takes back a meal just logged (a toast's Undo): exactly that meal,
    /// and its photo copy.
    func undoMeal(id: UUID) {
        deleteMeal(id: id)
        MealPhotoStore.delete(for: id)
    }

    private func savedMealsChanged() {
        savedMeals = SavedMeal.normalized(savedMeals)
        save()
    }
}

/// The energy a logged workout burned above rest: (MET − 1) × kg × hours at
/// MET 3.5, resistance training with several exercises at 8-15 reps
/// (Compendium of Physical Activities, 2024). The time is the gaps between
/// completed sets, each counted up to 10 minutes (a set ticked hours later,
/// or a second session that day, adds no idle time), plus two minutes for
/// the first set itself.
enum TrainingEnergy {
    static let met = 3.5
    static let longestGap: TimeInterval = 10 * 60
    /// No shorter for the energy. A workout that short was ticked after the
    /// fact, one time for every set: no page shows it as its length.
    static let shortest = 5

    static func estimate(_ session: WorkoutSession, weightKg: Double) -> (minutes: Int, kcal: Int)? {
        guard let taken = minutes(of: session) else { return nil }
        let minutes = max(shortest, taken)
        let kcal = (met - 1) * weightKg * Double(minutes) / 60
        return (minutes, Int(kcal.rounded()))
    }

    /// How long the workout took, the same at its end and on Today.
    static func length(of session: WorkoutSession) -> Int? {
        minutes(of: session).flatMap { $0 > shortest ? $0 : nil }
    }

    private static func minutes(of session: WorkoutSession) -> Int? {
        let times = session.exercises.flatMap(\.sets).filter(\.isCompleted).compactMap(\.completedAt).sorted()
        guard !times.isEmpty else { return nil }
        let active = zip(times, times.dropFirst()).reduce(0.0) { $0 + min($1.1.timeIntervalSince($1.0), longestGap) }
        return Int((active / 60).rounded()) + 2
    }
}

private extension JSONEncoder {
    static var daily: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var daily: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

// MARK: - The day's actions (2026-12-24)

/// The member's edits to Today's list and their ticks, in this file for the
/// store's private save.
extension DailyStore {
    /// Changes the list; what it changes counts from today on.
    func editRoutine(_ edit: (inout DayRoutine, _ today: String) -> Void) {
        var plan = routine
        edit(&plan, DayKey.make(Date(), calendar: .current))
        guard plan != routine else { return }
        routine = plan
        save()
    }

    /// Deletes one of the member's own actions with its ticks.
    func deleteOwnTask(_ id: UUID) {
        let key = DayTask.own(id).id
        routine.delete(id)
        ticks = ticks.compactMapValues { ids in
            let left = ids.filter { $0 != key }
            return left.isEmpty ? nil : left
        }
        save()
    }

    func isTicked(_ task: DayTask, on day: Date) -> Bool {
        ticks[DayKey.make(day, calendar: .current)]?.contains(task.id) == true
    }

    /// The day a tick made at `now` is for: after midnight still the
    /// evening's, until the member's own day is over (`MealSchedule`), like
    /// the meals beside it on Today's line.
    static func tickDay(at now: Date = Date()) -> Date {
        min(MealSchedule.shared.wakingDay(containing: now).midnight, Calendar.current.startOfDay(for: now))
    }

    /// Keeps how days gone by went, over what was kept for them before.
    func keepLived(_ days: [String: [String]]) {
        guard !days.isEmpty else { return }
        livedDays.merge(days) { _, new in new }
        save()
    }

    func setTicked(_ task: DayTask, _ isOn: Bool, on day: Date = DailyStore.tickDay()) {
        let key = DayKey.make(day, calendar: .current)
        var ids = ticks[key] ?? []
        guard ids.contains(task.id) != isOn else { return }
        if isOn { ids.append(task.id) } else { ids.removeAll { $0 == task.id } }
        ticks[key] = ids.isEmpty ? nil : ids
        save()
    }
}

/// Lists of ids by day as saved, read day by day: one that can't be read
/// never takes the log with it.
private struct DayTicks: Codable {
    var days: [String: [String]]

    init(days: [String: [String]]) {
        self.days = days
    }

    init(from decoder: Decoder) throws {
        days = [:]
        guard let box = try? decoder.container(keyedBy: DayName.self) else { return }
        for day in box.allKeys where DayKey.date(day.stringValue) != nil {
            if let ids = try? box.decode([String].self, forKey: day) { days[day.stringValue] = ids }
        }
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: DayName.self)
        for (day, ids) in days { try box.encode(ids, forKey: DayName(stringValue: day)) }
    }

    private struct DayName: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }
}
