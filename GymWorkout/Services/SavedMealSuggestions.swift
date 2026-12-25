//
//  SavedMealSuggestions.swift
//  GymWorkout
//
//  My meals' suggestions (2026-11-29, owner: "phải gợi ý tốt cho user"):
//  which saved meal comes first for the meal at hand and why, how a saved
//  meal fits the plan's share for that meal, the one change that would
//  make it fit, and the offer to save a meal logged again and again. One
//  pure set of rules for the quick log's row, the tab bar's popup, the
//  editor and the offer card, worked out on the device from the log alone.
//
//  - The meal to suggest for: the tile the quick log came from, else the
//    meal it is time for (`MealSchedule.focus`), else the one a meal logged
//    now would count as (`MealSchedule.slot`, the rule `DailyStore.addMeal`
//    uses).
//  - The order: the saved meals logged at this meal before (the meals
//    logged from them in the last 28 days, weekdays and weekends counted
//    apart once this meal has 3 logs on today's kind of day) and those whose
//    usual meal is this one come first; then the more often logged here
//    (then anywhere in the 28 days), the more recently logged, and the
//    member's own order. One already logged today at this meal goes after
//    the others: it's eaten. A meal just saved can be put first (`pinned`).
//    Days are waking days, as the food card's tiles count them
//    (`MealSchedule`, review 2026-11-29): a dinner logged at 00:15 is the
//    evening before's, so it isn't "eaten today" the next evening and a
//    Friday night's counts as a weekday's.
//  - The badge, for the first card only when there is a real reason: a
//    habit, "Usually 7:30" (the circular mean of its log times at this
//    meal, to 5 minutes), else "For dinner" when its usual meal is this
//    one. The usual time reads only the logs whose time could be this meal
//    (its window, or the snack window or gap just after it, `eatenAround`),
//    3 of them at least and close together (mean resultant length 0.8 or
//    more): a meal logged later from a tile, "Log as" or Same as yesterday
//    carries the time it was logged, not eaten, and one breakfast caught up
//    at 21:00 had turned a 7:30 habit into "Usually 6:10" (review).
//  - The fit: its energy against the plan's share for the meal (the plan's
//    calories × the meal's share, to 5 kcal, as Today's tiles show it):
//    within about 10 % (40 kcal at least) it fits, else it's about so much
//    over or under, to 10 kcal. No plan, or calorie numbers hidden or eating
//    not scored (Settings › Balance), and there's no fit at all.
//  - Off by more than about 25 %, one change to the food giving the most
//    energy (to 10 g, or half pieces), only when it brings the meal within
//    about 15 % of the share: "Steamed white rice: use 220 g to fit ~700
//    kcal", with Apply in the editor.
//  - The offer: the same foods (the table's entries, else the names, each
//    portion within 25 %) logged 3 times or more in the last 14 days, not
//    from a saved meal and not saved already. Dismissed, that set of foods
//    is never offered again (UserDefaults).
//

import Foundation

// MARK: - Badge

/// Why a saved meal is suggested, as its card's short badge says it.
enum SavedMealBadge: Hashable {
    /// Logged at this meal 3 times or more: around its usual time.
    case usually(minute: Int)
    /// Its usual meal is this one.
    case forMeal(MealSlot)

    /// "Usually 7:30", "For dinner".
    var text: String {
        switch self {
        case .usually(let minute):
            return String(localized: "Usually \(Self.clock(minute))",
                          comment: "My meals: badge on a saved meal's card, the time it is usually logged at this meal: Usually 7:30")
        case .forMeal(let slot):
            switch slot {
            case .breakfast: return String(localized: "For breakfast", comment: "My meals: badge on a saved meal's card whose usual meal is breakfast")
            case .lunch: return String(localized: "For lunch", comment: "My meals: badge on a saved meal's card whose usual meal is lunch")
            case .dinner: return String(localized: "For dinner", comment: "My meals: badge on a saved meal's card whose usual meal is dinner")
            case .snack: return String(localized: "For a snack", comment: "My meals: badge on a saved meal's card that is usually a snack")
            }
        }
    }

    /// The badge where its full words don't fit a card's photo: "Usually
    /// 19:00" without the Vietnamese "lúc" ("Thường 19:00"); the meal's name
    /// for "For dinner" ("Para o café da manhã" is wider than any card).
    var shortText: String {
        switch self {
        case .usually(let minute):
            return String(localized: "badge.usually.short", defaultValue: "Usually \(Self.clock(minute))",
                          comment: "My meals: the usual-time badge on a narrow saved meal's card, as short as it can be said: Usually 19:00")
        case .forMeal(let slot):
            return slot.title
        }
    }

    /// The time alone, for a photo too narrow for a word beside it
    /// ("Thường 19:00" on a 375 pt phone); nil with no time to show.
    var time: String? {
        if case .usually(let minute) = self { return Self.clock(minute) }
        return nil
    }

    /// What VoiceOver says after the meal's name and energy: "usually at
    /// 7:30", "suggested for dinner".
    var spoken: String {
        switch self {
        case .usually(let minute):
            return String(localized: "usually at \(Self.clock(minute))",
                          comment: "VoiceOver, after a saved meal's name and energy: the time it is usually logged at this meal")
        case .forMeal(let slot):
            switch slot {
            case .breakfast: return String(localized: "suggested for breakfast", comment: "VoiceOver, after a saved meal's name and energy")
            case .lunch: return String(localized: "suggested for lunch", comment: "VoiceOver, after a saved meal's name and energy")
            case .dinner: return String(localized: "suggested for dinner", comment: "VoiceOver, after a saved meal's name and energy")
            case .snack: return String(localized: "suggested for a snack", comment: "VoiceOver, after a saved meal's name and energy")
            }
        }
    }

    /// A time of day on the clock without AM or PM, which the meal already
    /// says: "7:30", "19:30" where the clock runs to 24. A 24-hour clock's
    /// own pattern pads the hour whatever digits are asked for ("07:30",
    /// QA 2026-11-29), so a leading zero is taken off.
    static func clock(_ minute: Int) -> String {
        let minute = SleepTimes.wrap(minute)
        let calendar = Calendar.current
        let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
        let text = date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute(.twoDigits))
        guard text.count > 1, text.first == "0", text.dropFirst().first?.isNumber == true else { return text }
        return String(text.dropFirst())
    }
}

/// A saved meal in the order the row shows it, with why.
struct SavedMealSuggestion: Identifiable, Hashable {
    var meal: SavedMeal
    /// Its reason, when it has one (shown on the top card).
    var badge: SavedMealBadge?
    /// The best suggestion, with a real reason: the card with the accent
    /// border and the badge. At most one, never a pinned or eaten one.
    var isTop: Bool
    /// Already logged today at this meal: it went to the end.
    var loggedToday: Bool
    /// Times logged at this meal in the logs counted (28 days, today's kind
    /// of day when there are enough).
    var habitCount: Int

    var id: UUID { meal.id }
}

// MARK: - Fit

/// A saved meal's energy against the plan's share for a meal.
struct SavedMealFit: Hashable {
    enum Kind: Hashable { case fits, over, under }

    var kind: Kind
    var kcal: Int
    /// The plan's share for the meal, to 5 kcal.
    var guide: Int
    var slot: MealSlot
    /// How far off, to 10 kcal; 0 when it fits.
    var off: Int
    /// Off by more than about a quarter of the share: the editor offers one
    /// change (`SavedMealSuggestions.adjustment`).
    var isFarOff: Bool

    /// "Fits ~590 kcal for dinner", "About 120 kcal over", "About 150 kcal
    /// under".
    var text: String {
        switch kind {
        case .fits: return fitsText
        case .over:
            return String(localized: "About \(off) kcal over",
                          comment: "My meals: a saved meal has this much more energy than the plan's share for the meal: About 120 kcal over")
        case .under:
            return String(localized: "About \(off) kcal under",
                          comment: "My meals: a saved meal has this much less energy than the plan's share for the meal: About 150 kcal under")
        }
    }

    /// The share it is set against: "~590 kcal for dinner".
    var guideText: String {
        let kcal = guide.formatted()
        switch slot {
        case .breakfast: return String(localized: "~\(kcal) kcal for breakfast", comment: "My meals: the plan's share of the day's energy for breakfast, as a guide: ~505 kcal for breakfast")
        case .lunch: return String(localized: "~\(kcal) kcal for lunch", comment: "My meals: the plan's share of the day's energy for lunch, as a guide: ~705 kcal for lunch")
        case .dinner: return String(localized: "~\(kcal) kcal for dinner", comment: "My meals: the plan's share of the day's energy for dinner, as a guide: ~590 kcal for dinner")
        case .snack: return String(localized: "~\(kcal) kcal for a snack", comment: "My meals: the plan's share of the day's energy for a snack, as a guide: ~200 kcal for a snack")
        }
    }

    /// For VoiceOver: the text, and the share when it doesn't say it.
    var spoken: String {
        kind == .fits ? text : "\(text), \(guideText)"
    }

    private var fitsText: String {
        let kcal = guide.formatted()
        switch slot {
        case .breakfast: return String(localized: "Fits ~\(kcal) kcal for breakfast", comment: "My meals: a saved meal's energy is about the plan's share for breakfast: Fits ~505 kcal for breakfast")
        case .lunch: return String(localized: "Fits ~\(kcal) kcal for lunch", comment: "My meals: a saved meal's energy is about the plan's share for lunch: Fits ~705 kcal for lunch")
        case .dinner: return String(localized: "Fits ~\(kcal) kcal for dinner", comment: "My meals: a saved meal's energy is about the plan's share for dinner: Fits ~590 kcal for dinner")
        case .snack: return String(localized: "Fits ~\(kcal) kcal for a snack", comment: "My meals: a saved meal's energy is about the plan's share for a snack: Fits ~200 kcal for a snack")
        }
    }
}

/// The one change that brings a saved meal near the plan's share: a food
/// at a new amount.
struct SavedMealAdjustment: Hashable {
    /// The food changed (its id in the foods given).
    var itemID: UUID
    /// That food at its new amount, worked out as the meal editor would.
    var item: MealEntry.Item
    /// The meal's energy with it.
    var total: Int
    var guide: Int
    /// "Steamed white rice: use 220 g to fit ~700 kcal".
    var text: String
}

/// A meal logged again and again, not saved: the offer to save it.
struct SavedMealRepeat: Hashable {
    /// The latest of them, which the editor opens with.
    var meal: MealEntry
    /// All of them, to count as logged from the saved meal once it's saved.
    var mealIDs: [UUID]
    var count: Int
    /// The set of foods, which a dismissed offer never comes back for.
    var signature: String

    /// "Beef pho 3 times in 2 weeks. Save it to My meals?"
    var message: String {
        let title = meal.title.isEmpty ? SavedMeal.title(from: meal.items) : meal.title
        return String(localized: "\(title) \(count) times in 2 weeks. Save it to My meals?",
                      comment: "Quick log: offer to save a meal logged again and again; its name and how many times in the last 14 days: Beef pho 3 times in 2 weeks. Save it to My meals?")
    }
}

// MARK: - Rules

enum SavedMealSuggestions {
    /// The days of logs habits are read from.
    static let habitDays = 28
    /// Logs at a meal before it's a habit with a usual time.
    static let habitLogs = 3
    /// The days and the times a meal must be logged in them to be offered.
    static let offerDays = 14
    static let offerLogs = 3
    /// How far a portion may differ and still be the same meal.
    static let samePortion = 0.25

    /// The moment the suggestions are for: now, or in a debug build the
    /// `-meal.clock HH:MM` time today, so any meal's row can be shown.
    static var now: Date {
        #if DEBUG
        if let pretend = MealSchedule.pretendClock(on: Date()) { return pretend }
        #endif
        return Date()
    }

    // MARK: The meal

    /// The meal to suggest for: the quick log's tile (`sheetSlot`), else
    /// the meal it is time for, else the one a meal logged now counts as.
    static func targetSlot(sheetSlot: MealSlot?, meals: [MealEntry], now: Date = SavedMealSuggestions.now) -> MealSlot {
        if let sheetSlot { return sheetSlot }
        switch MealSchedule.shared.focus(at: now, meals: meals) {
        case .meal(let slot): return slot
        case .snack: return .snack
        case nil: return MealSchedule.shared.slot(forMealAt: now, among: meals)
        }
    }

    // MARK: The order

    /// The saved meals in the order to show them for `slot` (see the
    /// header), each with its badge; the first with a real reason is the
    /// top suggestion. `meals`: the log (`DailyStore.meals`). `pattern`: the
    /// member's sleep times, whose waking days and meal windows the days and
    /// the usual times are read by.
    static func ranked(_ saved: [SavedMeal], for slot: MealSlot, meals: [MealEntry], now: Date = SavedMealSuggestions.now,
                       pinned: UUID? = nil, calendar: Calendar = .current,
                       pattern: SleepPattern = MealSchedule.shared.pattern) -> [SavedMealSuggestion] {
        guard !saved.isEmpty else { return [] }
        let ids = Set(saved.map(\.id))
        let start = calendar.date(byAdding: .day, value: -habitDays, to: now) ?? now
        let logs = meals.filter { meal in
            guard let id = meal.savedMealID, ids.contains(id) else { return false }
            return meal.date >= start && meal.date <= now
        }
        let atMeal = logs.filter { $0.mealSlot == slot }
        // Weekdays and weekends apart once this meal has enough logs on
        // today's kind of day: a Sunday brunch isn't a weekday breakfast.
        // Each log's kind is its waking day's, as today's is.
        let today = pattern.wakingDay(containing: now, calendar: calendar)
        let weekend = calendar.isDateInWeekend(today.midnight)
        let sameKind = atMeal.filter {
            calendar.isDateInWeekend(pattern.wakingDay(containing: $0.date, calendar: calendar).midnight) == weekend
        }
        let counted = sameKind.count >= habitLogs ? sameKind : atMeal
        let habits = Dictionary(grouping: counted) { $0.savedMealID ?? UUID() }
        let all = Dictionary(grouping: logs) { $0.savedMealID ?? UUID() }
        let eatenToday = Set(atMeal.filter { today.range.contains($0.date) }.compactMap(\.savedMealID))

        struct Ranked {
            var suggestion: SavedMealSuggestion
            var matches: Bool
            var total: Int
            var last: Date
            var order: Int
            var pinned: Bool
        }
        var entries = saved.enumerated().map { order, meal -> Ranked in
            let own = habits[meal.id] ?? []
            let badge: SavedMealBadge?
            if own.count >= habitLogs, let minute = usualMinute(own, at: slot, pattern: pattern, calendar: calendar) {
                badge = .usually(minute: minute)
            } else if meal.slot == slot {
                badge = .forMeal(slot)
            } else {
                badge = nil
            }
            let everywhere = all[meal.id] ?? []
            return Ranked(suggestion: SavedMealSuggestion(meal: meal, badge: badge, isTop: false,
                                                          loggedToday: eatenToday.contains(meal.id), habitCount: own.count),
                          matches: !own.isEmpty || meal.slot == slot, total: everywhere.count,
                          last: everywhere.map(\.date).max() ?? .distantPast, order: order, pinned: meal.id == pinned)
        }
        entries.sort { a, b in
            if a.pinned != b.pinned { return a.pinned }
            if a.suggestion.loggedToday != b.suggestion.loggedToday { return !a.suggestion.loggedToday }
            if a.matches != b.matches { return a.matches }
            if a.suggestion.habitCount != b.suggestion.habitCount { return a.suggestion.habitCount > b.suggestion.habitCount }
            if a.total != b.total { return a.total > b.total }
            if a.last != b.last { return a.last > b.last }
            return a.order < b.order
        }
        if let first = entries.firstIndex(where: { !$0.pinned }), entries[first].suggestion.badge != nil,
           !entries[first].suggestion.loggedToday {
            entries[first].suggestion.isTop = true
        }
        return entries.map(\.suggestion)
    }

    /// The circular mean of times of day (minutes after midnight), to 5
    /// minutes, so 23:55 and 00:05 average to midnight, not noon; nil for
    /// none, or times spread evenly round the clock, or spread wider than
    /// `concentration` allows (the mean resultant length, from 0 for times
    /// spread evenly round the clock to 1 for all at one time).
    static func circularMean(_ minutes: [Int], concentration: Double = 0) -> Int? {
        guard !minutes.isEmpty else { return nil }
        let angles = minutes.map { Double(SleepTimes.wrap($0)) / 1_440 * 2 * Double.pi }
        let sine = angles.reduce(0) { $0 + sin($1) }
        let cosine = angles.reduce(0) { $0 + cos($1) }
        let length = (sine * sine + cosine * cosine).squareRoot()
        guard length > 1e-9, length / Double(minutes.count) >= concentration else { return nil }
        let mean = atan2(sine, cosine) / (2 * Double.pi) * 1_440
        return SleepTimes.wrap(Int((mean / 5).rounded()) * 5)
    }

    /// How close together a habit's times must be for a usual time: a mean
    /// resultant length of 0.8, about a circular spread of 2½ h either way.
    static let usualConcentration = 0.8

    /// When a saved meal is usually eaten at `slot`, from its logs there
    /// (see the header): the circular mean of the times that could be this
    /// meal (`eatenAround`), 3 of them at least and close together; nil
    /// otherwise.
    static func usualMinute(_ logs: [MealEntry], at slot: MealSlot, pattern: SleepPattern, calendar: Calendar) -> Int? {
        let minutes = logs.filter { eatenAround($0.date, as: slot, pattern: pattern, calendar: calendar) }
            .map { SleepTimes.minuteOfDay($0.date, calendar: calendar) }
        guard minutes.count >= habitLogs else { return nil }
        return circularMean(minutes, concentration: usualConcentration)
    }

    /// Whether a meal at `date` could have been eaten as `slot`, by its
    /// waking day's windows (`MealWindows`): a main meal in its window, or
    /// in the snack window or short gap right after it (where a meal logged
    /// without a tile still counts as it, `SleepPattern.slot`), dinner also
    /// late in the evening before midnight; a snack in a snack window, a
    /// gap, or after dinner's window. Breakfast at 21:00 is a catch-up log.
    static func eatenAround(_ date: Date, as slot: MealSlot, pattern: SleepPattern, calendar: Calendar) -> Bool {
        let day = pattern.wakingDay(containing: date, calendar: calendar)
        let minute = day.minute(of: date, calendar: calendar)
        switch day.windows.phase(at: minute) {
        case .meal(let window):
            return window == slot
        case .snack(let before, _), .gap(let before):
            return slot == before || slot == .snack
        case .night:
            let afterDinner = minute >= day.windows.span.end
            return slot == .snack ? afterDinner : slot == .dinner && afterDinner && minute < 1_440
        }
    }

    // MARK: The fit

    /// The plan's daily calories, for the fit; nil without a plan, and nil
    /// while the member hides calorie numbers or doesn't score eating
    /// (Settings › Balance): no verdict on a meal then.
    static func planCalories(store: WorkoutStore?, health: AppleHealth?) -> Int? {
        let balance = BalanceSettings.shared
        guard balance.scoresEat, !balance.hidesCalories, let profile = store?.profile,
              let plan = NutritionPlan(profile: profile, measured: health?.measuredActivity) else { return nil }
        return Int(plan.calories)
    }

    /// The plan's share for a meal, to 5 kcal, as Today's tiles show it.
    static func guide(planCalories: Int?, slot: MealSlot) -> Int? {
        guard let planCalories, planCalories > 0 else { return nil }
        return Int((Double(planCalories) * slot.share / 5).rounded()) * 5
    }

    /// `kcal` against the plan's share for `slot`; nil without a plan.
    static func fit(kcal: Int, slot: MealSlot, planCalories: Int?) -> SavedMealFit? {
        guard kcal > 0, let guide = guide(planCalories: planCalories, slot: slot), guide > 0 else { return nil }
        let difference = kcal - guide
        let tolerance = max(40, Double(guide) * 0.10)
        let kind: SavedMealFit.Kind = Double(abs(difference)) <= tolerance ? .fits : difference > 0 ? .over : .under
        return SavedMealFit(kind: kind, kcal: kcal, guide: guide, slot: slot,
                            off: kind == .fits ? 0 : Int((Double(abs(difference)) / 10).rounded()) * 10,
                            isFarOff: Double(abs(difference)) > Double(guide) * 0.25)
    }

    /// The one change that brings foods far from the plan's share near it
    /// (see the header); nil when they're near enough, there's no plan, or
    /// no single change of the main food gets there.
    static func adjustment(for items: [MealEntry.Item], slot: MealSlot, planCalories: Int?,
                           locale: String = FoodLanguage.tag) -> SavedMealAdjustment? {
        let total = items.reduce(0) { $0 + $1.kcal }
        guard let fit = fit(kcal: total, slot: slot, planCalories: planCalories), fit.isFarOff else { return nil }
        // A food with an amount to change: grams, or pieces.
        let adjustable = items.filter { $0.kcal > 0 && ($0.grams > 0 || Self.pieces(of: $0) != nil) }
        guard let food = adjustable.max(by: { $0.kcal < $1.kcal }) else { return nil }
        let others = total - food.kcal
        let wanted = Double(fit.guide - others)
        // Even none of it would be too much: no single change fits.
        guard wanted > 0 else { return nil }
        let counted = Self.pieces(of: food)
        let current = counted ?? Double(food.grams)
        let step = counted == nil ? 10.0 : 0.5
        let exact = current * wanted / Double(food.kcal)
        var candidates: [Double] = []
        for amount in [(exact / step).rounded(.down) * step, (exact / step).rounded(.up) * step].map({ max(step, $0) })
        where abs(amount - current) > 1e-6 && !candidates.contains(amount) {
            candidates.append(amount)
        }
        var best: (item: MealEntry.Item, total: Int)?
        for amount in candidates {
            guard let scaled = SavedMealPortions.scaled([food], by: amount / current, locale: locale).first else { continue }
            let newTotal = others + scaled.kcal
            if best == nil || abs(newTotal - fit.guide) < abs(best!.total - fit.guide) { best = (scaled, newTotal) }
        }
        guard let best, Double(abs(best.total - fit.guide)) <= max(40, Double(fit.guide) * 0.15) else { return nil }
        let words: String
        if counted != nil {
            words = MealReviewFood(saved: best.item, mealSource: .manual, locale: locale).amountWords(locale: locale)
                ?? FoodAmount.count(best.item.count ?? 0)
        } else {
            words = String(localized: "\(best.item.grams) g", comment: "My meals: a food's grams (a saved meal's food, its suggested change): 220 g")
        }
        let text = String(localized: "\(food.name): use \(words) to fit ~\(fit.guide.formatted()) kcal",
                          comment: "My meals editor: one change that brings a saved meal near the plan's share for its meal; the food, its new amount (220 g, 1½ eggs) and the share: Steamed white rice: use 220 g to fit ~700 kcal")
        return SavedMealAdjustment(itemID: food.id, item: best.item, total: best.total, guide: fit.guide, text: text)
    }

    /// A counted food's pieces; nil for one by weight or as a multiple.
    private static func pieces(of item: MealEntry.Item) -> Double? {
        guard item.unit == "piece", let count = item.count, count > 0 else { return nil }
        return count
    }

    // MARK: The offer

    /// A meal logged 3 times or more in the last 14 days with the same
    /// foods at about the same portions, not from a saved meal, not saved
    /// already and not dismissed: the latest one, with all of them. Nil when
    /// there's none.
    static func repeatedMeal(in meals: [MealEntry], saved: [SavedMeal], dismissed: Set<String> = SavedMealSuggestions.dismissedOffers,
                             now: Date = Date(), calendar: Calendar = .current) -> SavedMealRepeat? {
        let start = calendar.date(byAdding: .day, value: -offerDays, to: now) ?? now
        let recent = meals.filter { $0.savedMealID == nil && !$0.items.isEmpty && $0.date >= start && $0.date <= now }
            .sorted { $0.date > $1.date }
        // Every recent meal is held against every other: each one's foods
        // are keyed and sorted once here, not again at each comparison
        // (review 2026-11-29: a name's folding inside every sort cost tens
        // of ms with two weeks of typed meals).
        let portions = recent.map { Self.portions(of: $0.items) }
        let savedPortions = saved.map { Self.portions(of: $0.items) }
        var checked = Set<String>()
        for (index, meal) in recent.enumerated() {
            let signature = signature(of: meal.items)
            guard !dismissed.contains(signature) else { continue }
            // The same foods at the same portions as one already checked
            // count the same.
            let portionKey = signature + "#" + meal.items.map { String(format: "%.0f", measure($0)) }.joined(separator: ",")
            guard checked.insert(portionKey).inserted else { continue }
            guard !savedPortions.contains(where: { samePortions($0, portions[index]) }) else { continue }
            let same = recent.indices.filter { samePortions(portions[$0], portions[index]) }.map { recent[$0] }
            if same.count >= offerLogs {
                return SavedMealRepeat(meal: meal, mealIDs: same.map(\.id), count: same.count, signature: signature)
            }
        }
        return nil
    }

    /// A set of foods: each one's table entry, else its folded name, sorted.
    static func signature(of items: [MealEntry.Item]) -> String {
        Array(Set(items.map { foodKey($0) })).sorted().joined(separator: "|")
    }

    private static func foodKey(_ item: MealEntry.Item) -> String {
        item.ref ?? "name:" + FoodTable.fold(item.name)
    }

    /// What a portion is measured by: its grams, else its pieces, else its
    /// energy.
    private static func measure(_ item: MealEntry.Item) -> Double {
        if item.grams > 0 { return Double(item.grams) }
        if let count = item.count, count > 0 { return count * 1_000 }
        return Double(item.kcal) * 1_000_000
    }

    /// The same foods, each portion within 25 % of the other's.
    static func sameMeal(_ a: [MealEntry.Item], _ b: [MealEntry.Item]) -> Bool {
        samePortions(portions(of: a), portions(of: b))
    }

    /// The saved meal with these foods at about these portions (`sameMeal`,
    /// the rule the offer skips saved meals by), if one is saved: THIS
    /// MEAL's "Also save to My meals" and the meal editor's "Save to My
    /// meals" say "In My meals" instead, rather than save it twice (QA
    /// 2026-11-29: logging with the switch on made a second "Boiled egg +
    /// Banana").
    static func savedMeal(matching items: [MealEntry.Item], in saved: [SavedMeal]) -> SavedMeal? {
        guard !items.isEmpty else { return nil }
        let wanted = portions(of: items)
        return saved.first { samePortions(portions(of: $0.items), wanted) }
    }

    /// A food as meals are compared: what it is and how much.
    private struct Portion {
        var key: String
        var measure: Double
    }

    /// A meal's foods keyed and sorted, for `samePortions`.
    private static func portions(of items: [MealEntry.Item]) -> [Portion] {
        items.map { Portion(key: foodKey($0), measure: measure($0)) }
            .sorted { ($0.key, $0.measure) < ($1.key, $1.measure) }
    }

    /// `sameMeal` on foods already keyed and sorted.
    private static func samePortions(_ a: [Portion], _ b: [Portion]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) {
            guard x.key == y.key else { return false }
            let biggest = max(x.measure, y.measure)
            guard biggest > 0, abs(x.measure - y.measure) <= samePortion * biggest else { return false }
        }
        return true
    }

    private static let dismissedKey = "savedMeals.dismissedOffers"

    /// The sets of foods whose offer was dismissed.
    static var dismissedOffers: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: dismissedKey) ?? [])
    }

    /// Never offers that set of foods again (the newest 200 are kept).
    static func dismissOffer(_ signature: String) {
        var list = UserDefaults.standard.stringArray(forKey: dismissedKey) ?? []
        guard !list.contains(signature) else { return }
        list.append(signature)
        UserDefaults.standard.set(Array(list.suffix(200)), forKey: dismissedKey)
    }
}

// MARK: - Self-test (DEBUG)

#if DEBUG
extension SavedMealSuggestions {
    /// The rules against fixed cases: the order and badges at a meal (a
    /// habit, a usual meal, one eaten today, weekdays and weekends apart, a
    /// usual time across midnight, a catch-up log and times too far apart
    /// for one, a dinner logged after midnight), the fit and the one change, the offer
    /// (and when it isn't made), half and one and a half portions, and the
    /// store (30 at most, the order, a log and its undo, a link that edits
    /// keep, a file with a saved meal that can't be read, a file from
    /// before). Returns what failed and what it saw.
    static func selfTest() -> (failures: [String], lines: [String]) {
        var failures: [String] = []
        var lines: [String] = []
        func check(_ holds: Bool, _ what: @autoclosure () -> String) {
            if !holds { failures.append(what()) }
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        func at(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
            // November 2026: the 24th is a Tuesday, the 28th a Saturday.
            calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)) ?? Date()
        }
        // The default sleep times, whatever this device has learned: waking
        // days from 01:00 to 01:00, breakfast 5:00-9:30, lunch 11:00-14:00,
        // dinner 17:00-21:00 (`MealWindows`).
        let pattern = SleepPattern.defaults
        let table = FoodTable.shared
        func food(_ id: String, grams: Double? = nil, count: Double? = nil) -> MealEntry.Item {
            guard let entry = table.entry(id: id) else {
                failures.append("the food table lacks \(id)")
                return MealEntry.Item(name: id, grams: 100, kcal: 100, proteinG: 0, fatG: 0, carbsG: 0)
            }
            if let grams { return MealReviewFood(entry: entry, grams: grams, locale: "en").logged }
            return MealReviewFood(entry: entry, count: count ?? 1, locale: "en").logged
        }
        func saved(_ name: String, _ items: [MealEntry.Item], slot: MealSlot? = nil) -> SavedMeal {
            SavedMeal(name: name, items: items, slot: slot, createdAt: at(1, 9, 0))
        }
        func log(_ meal: SavedMeal, _ slot: MealSlot, _ date: Date) -> MealEntry {
            MealEntry(date: date, title: meal.name, items: meal.items, source: .manual, slot: slot, savedMealID: meal.id)
        }
        func order(_ list: [SavedMealSuggestion]) -> String {
            list.map { s in
                var text = s.meal.name
                if let badge = s.badge { text += " [\(badge.text)]" }
                if s.isTop { text += "*" }
                if s.loggedToday { text += " (eaten)" }
                return text
            }.joined(separator: " > ")
        }

        // The order at lunch on a Tuesday: the habit first, then the one
        // logged here once, then the rest in the member's order.
        let pho = saved("Pho", [food("vn.pho_bo_tai", grams: 674)], slot: .breakfast)
        let comTam = saved("Com tam", [food("vn.com_tam_suon", grams: 448)], slot: .lunch)
        let yogurt = saved("Yogurt", [food("yogurt_parfait", grams: 240)])
        let salad = saved("Salad", [food("intl.grilled_chicken_salad", grams: 300)])
        let list = [pho, comTam, yogurt, salad]
        func daysBefore(_ days: Int, _ date: Date) -> Date {
            calendar.date(byAdding: .day, value: -days, to: date) ?? date
        }
        var meals = [log(comTam, .lunch, at(23, 12, 10)), log(comTam, .lunch, at(20, 12, 20)),
                     log(comTam, .lunch, at(18, 12, 15)), log(comTam, .lunch, at(10, 12, 15)),
                     log(yogurt, .lunch, at(23, 13, 0)),
                     // Older than 28 days: not counted.
                     log(salad, .lunch, daysBefore(29, at(24, 12, 0))), log(salad, .lunch, daysBefore(30, at(24, 12, 0))),
                     log(salad, .lunch, daysBefore(31, at(24, 12, 0)))]
        let lunch = ranked(list, for: .lunch, meals: meals, now: at(24, 12, 30), calendar: calendar, pattern: pattern)
        lines.append("Tue lunch: " + order(lunch))
        check(lunch.map(\.meal.name) == ["Com tam", "Yogurt", "Pho", "Salad"], "Tuesday's lunch order: \(order(lunch))")
        check(lunch.first?.badge == .usually(minute: 12 * 60 + 15) && lunch.first?.isTop == true,
              "the lunch habit's badge: \(lunch.first?.badge?.text ?? "none")")
        check(lunch.filter(\.isTop).count == 1, "more than one top suggestion")

        // Breakfast: nothing logged there, the usual meal first.
        let breakfast = ranked(list, for: .breakfast, meals: meals, now: at(24, 7, 30), calendar: calendar, pattern: pattern)
        lines.append("Tue breakfast: " + order(breakfast))
        check(breakfast.first?.meal.name == "Pho" && breakfast.first?.badge == .forMeal(.breakfast) && breakfast.first?.isTop == true,
              "the usual meal didn't lead breakfast: \(order(breakfast))")

        // A meal just saved goes first, without the top card.
        let pinned = ranked(list, for: .lunch, meals: meals, now: at(24, 12, 30), pinned: salad.id, calendar: calendar, pattern: pattern)
        check(pinned.first?.meal.name == "Salad" && pinned.first?.isTop == false && pinned.dropFirst().first?.isTop == true,
              "a meal just saved didn't lead: \(order(pinned))")

        // Eaten today at lunch: to the end, and no top card for it.
        meals.append(log(comTam, .lunch, at(24, 12, 5)))
        let eaten = ranked(list, for: .lunch, meals: meals, now: at(24, 12, 30), calendar: calendar, pattern: pattern)
        lines.append("Tue lunch, com tam eaten: " + order(eaten))
        check(eaten.last?.meal.name == "Com tam" && eaten.last?.loggedToday == true && eaten.first?.meal.name == "Yogurt",
              "a meal eaten today didn't go last: \(order(eaten))")
        check(!(eaten.last?.isTop ?? true), "a meal eaten today was the top suggestion")

        // Weekdays and weekends apart: on a Saturday the weekend dinner,
        // on a Tuesday the weekday one.
        let salmon = saved("Salmon", [food("intl.salmon_brown_rice_bowl", grams: 385)])
        let chicken = saved("Chicken", [food("intl.chicken_rice_meal_prep", grams: 440)])
        let week = [log(salmon, .dinner, at(21, 20, 0)), log(salmon, .dinner, at(22, 20, 10)), log(salmon, .dinner, at(14, 19, 50)),
                    log(chicken, .dinner, at(16, 18, 30)), log(chicken, .dinner, at(17, 18, 30)), log(chicken, .dinner, at(18, 18, 30)),
                    log(chicken, .dinner, at(19, 18, 35)), log(chicken, .dinner, at(20, 18, 25))]
        let saturday = ranked([chicken, salmon], for: .dinner, meals: week, now: at(28, 19, 0), calendar: calendar, pattern: pattern)
        let tuesday = ranked([chicken, salmon], for: .dinner, meals: week, now: at(24, 19, 0), calendar: calendar, pattern: pattern)
        lines.append("Sat dinner: " + order(saturday) + "; Tue dinner: " + order(tuesday))
        check(saturday.first?.meal.name == "Salmon" && saturday.first?.badge == .usually(minute: 20 * 60),
              "the weekend dinner didn't lead on a Saturday: \(order(saturday))")
        check(tuesday.first?.meal.name == "Chicken" && tuesday.first?.badge == .usually(minute: 18 * 60 + 30),
              "the weekday dinner didn't lead on a Tuesday: \(order(tuesday))")

        // A catch-up log carries the time it was logged, not eaten: 7:30,
        // 7:30 and 21:00 had read "Usually 6:10" (review). Three on time
        // read their mean; a snack at 10:00, 15:30 and 21:30 has no usual
        // time, its times too far apart.
        let oats = saved("Oats", [food("yogurt_parfait", grams: 200)], slot: .breakfast)
        let caughtUp = [log(oats, .breakfast, at(23, 7, 30)), log(oats, .breakfast, at(20, 7, 30)),
                        log(oats, .breakfast, at(19, 21, 0))]
        let lateBreakfast = ranked([oats], for: .breakfast, meals: caughtUp, now: at(24, 7, 0), calendar: calendar, pattern: pattern)
        lines.append("Tue breakfast, one caught up at 21:00: " + order(lateBreakfast))
        check(lateBreakfast.first?.badge == .forMeal(.breakfast), "a catch-up log moved the usual breakfast: \(order(lateBreakfast))")
        let onTime = [caughtUp[0], caughtUp[1], log(oats, .breakfast, at(18, 7, 45))]
        let onTimeBreakfast = ranked([oats], for: .breakfast, meals: onTime, now: at(24, 7, 0), calendar: calendar, pattern: pattern)
        check(onTimeBreakfast.first?.badge == .usually(minute: 7 * 60 + 35),
              "breakfasts at 7:30, 7:30 and 7:45 didn't read 7:35: \(order(onTimeBreakfast))")
        let shake = saved("Shake", [food("yogurt_parfait", grams: 150)])
        let spread = [log(shake, .snack, at(23, 10, 0)), log(shake, .snack, at(20, 15, 30)), log(shake, .snack, at(19, 21, 30))]
        let snacks = ranked([shake], for: .snack, meals: spread, now: at(24, 16, 0), calendar: calendar, pattern: pattern)
        check(snacks.first?.badge == nil, "snacks spread over the day had a usual time: \(order(snacks))")

        // A dinner logged at 00:15 is the evening before's (its waking
        // day): the next evening it isn't eaten today, and leads dinner.
        let soup = saved("Soup", [food("vn.pho_bo_tai", grams: 500)], slot: .dinner)
        let pastMidnight = ranked([yogurt, soup], for: .dinner, meals: [log(soup, .dinner, at(25, 0, 15))],
                                  now: at(25, 20, 0), calendar: calendar, pattern: pattern)
        lines.append("Wed dinner, Tuesday's logged at 00:15: " + order(pastMidnight))
        check(pastMidnight.first?.meal.name == "Soup" && pastMidnight.first?.loggedToday == false,
              "a dinner logged after midnight counted as the next day's: \(order(pastMidnight))")

        // A usual time either side of midnight.
        check(circularMean([23 * 60 + 50, 10, 5]) == 0, "23:50, 00:10 and 00:05 don't average to midnight")
        check(circularMean([7 * 60 + 28, 7 * 60 + 31, 7 * 60 + 35]) == 7 * 60 + 30, "7:28, 7:31, 7:35 don't average to 7:30")
        check(circularMean([]) == nil && ranked([], for: .lunch, meals: meals).isEmpty, "nothing to rank gave something")
        // The usual time on the badge, on a 12- or a 24-hour clock: no
        // leading zero (QA 2026-11-29 read "Usually 07:30").
        let breakfastTime = SavedMealBadge.clock(7 * 60 + 30)
        lines.append("usual time 7:30 reads \(breakfastTime)")
        check(!breakfastTime.hasPrefix("0") && breakfastTime.hasSuffix("30"), "7:30 on the badge read \(breakfastTime)")

        // The fit: dinner's 30 % of 2,000 kcal is 600.
        for (kcal, expected) in [(610, SavedMealFit.Kind.fits), (655, .fits), (680, .over), (750, .over), (420, .under)] {
            let fit = fit(kcal: kcal, slot: .dinner, planCalories: 2_000)
            lines.append("fit \(kcal) kcal at dinner (2,000 kcal plan): \(fit?.text ?? "none")\(fit?.isFarOff == true ? ", far off" : "")")
            check(fit?.kind == expected && fit?.guide == 600, "\(kcal) kcal at dinner read \(fit?.text ?? "none")")
        }
        check(fit(kcal: 750, slot: .dinner, planCalories: 2_000)?.off == 150 && fit(kcal: 420, slot: .dinner, planCalories: 2_000)?.off == 180,
              "the amounts over and under read wrong")
        check(fit(kcal: 750, slot: .dinner, planCalories: 2_000)?.isFarOff == false && fit(kcal: 760, slot: .dinner, planCalories: 2_000)?.isFarOff == true,
              "far off isn't past a quarter of the share")
        check(fit(kcal: 600, slot: .dinner, planCalories: nil) == nil, "a fit without a plan")

        // The one change: lunch's 35 % of 2,000 is 700; rice is the most.
        let rice = food("vn.com_trang", grams: 400), boiled = food("vn.ga_luoc", grams: 123), eggs = food("egg_boiled", count: 2)
        let heavy = [rice, boiled, eggs]
        if let change = adjustment(for: heavy, slot: .lunch, planCalories: 2_000, locale: "en") {
            lines.append("adjust \(heavy.reduce(0) { $0 + $1.kcal }) kcal lunch: \(change.text) (\(change.total) kcal)")
            check(change.itemID == rice.id && change.item.grams % 10 == 0 && abs(change.total - 700) <= 105,
                  "the lunch change: \(change.text), \(change.total) kcal")
        } else {
            failures.append("no change offered for a lunch 34 % over")
        }
        let sandwiches = [food("vn.banh_mi_op_la", count: 3)]
        if let change = adjustment(for: sandwiches, slot: .breakfast, planCalories: 2_000, locale: "en") {
            lines.append("adjust \(sandwiches[0].kcal) kcal breakfast: \(change.text) (\(change.total) kcal)")
            check(change.item.count == 1.5 && change.item.unit == "piece", "the breakfast change: \(change.text)")
        } else {
            failures.append("no change offered for 3 banh mi at breakfast")
        }
        check(adjustment(for: [rice, eggs], slot: .lunch, planCalories: 2_000) == nil, "a change offered for a meal that fits")
        check(adjustment(for: heavy, slot: .lunch, planCalories: nil) == nil, "a change offered without a plan")

        // Half and one and a half portions, as the meal editor scales them.
        let stew = MealReviewFood(manualName: "Grandma's stew", kcal: 400).logged
        let mixed = [food("vn.pho_bo_tai", grams: 674), eggs, stew]
        let half = SavedMealPortions.scaled(mixed, by: 0.5, locale: "en")
        let more = SavedMealPortions.scaled(mixed, by: 1.5, locale: "en")
        lines.append("½: " + half.map { "\($0.name) \($0.grams) g ×\($0.count ?? 1) \($0.kcal) kcal" }.joined(separator: ", "))
        check(half[0].grams == 337 && half[0].kcal == Int((70.7 * 3.37).rounded()) && half[1].count == 1 && half[1].grams == 50
              && half[2].kcal == 200, "half a portion scaled wrong")
        check(more[0].grams == 1_011 && more[1].count == 3 && more[1].grams == 150 && more[2].kcal == 600,
              "one and a half portions scaled wrong")
        check(SavedMealPortions.scaled(mixed, by: 1, locale: "en") == mixed, "a whole portion changed the foods")

        // The offer: three bowls of phở in two weeks.
        let bowl = food("vn.pho_bo_tai", grams: 674)
        func typed(_ grams: Int, _ date: Date) -> MealEntry {
            var item = bowl
            item.id = UUID()
            item.grams = grams
            return MealEntry(date: date, title: "Beef pho", items: [item], source: .manual)
        }
        let bowls = [typed(674, at(27, 7, 30)), typed(600, at(25, 7, 40)), typed(700, at(20, 7, 20)), typed(674, at(5, 7, 0))]
        let offer = repeatedMeal(in: bowls, saved: [], dismissed: [], now: at(28, 9, 0), calendar: calendar)
        lines.append("offer: \(offer?.message ?? "none")")
        check(offer?.count == 3 && offer?.meal.id == bowls[0].id && offer?.mealIDs.count == 3, "three bowls in two weeks weren't offered")
        var smaller = bowls
        smaller[1] = typed(300, at(25, 7, 40))
        check(repeatedMeal(in: smaller, saved: [], dismissed: [], now: at(28, 9, 0), calendar: calendar) == nil,
              "a bowl half the size counted as the same meal")
        check(repeatedMeal(in: bowls, saved: [saved("Pho", [bowl])], dismissed: [], now: at(28, 9, 0), calendar: calendar) == nil,
              "a meal already saved was offered")
        check(repeatedMeal(in: bowls, saved: [], dismissed: [signature(of: [bowl])], now: at(28, 9, 0), calendar: calendar) == nil,
              "a dismissed offer came back")
        var fromSaved = bowls
        fromSaved[0].savedMealID = UUID()
        check(repeatedMeal(in: fromSaved, saved: [], dismissed: [], now: at(28, 9, 0), calendar: calendar) == nil,
              "meals logged from a saved meal counted toward an offer")
        // Already in My meals: the same foods at about the same portions,
        // which the switch and the editor don't save again.
        let savedPho = saved("Pho", [bowl])
        check(savedMeal(matching: typed(600, at(28, 7, 0)).items, in: [savedPho])?.id == savedPho.id
              && savedMeal(matching: typed(300, at(28, 7, 0)).items, in: [savedPho]) == nil
              && savedMeal(matching: [], in: [savedPho]) == nil,
              "a meal already in My meals wasn't found, or another one was")

        // Apart from the call: `food` itself may add a failure.
        let storeFailures = storeChecks(food: food, at: at)
        failures += storeFailures
        return (failures, lines)
    }

    /// My meals in the store, on a file of its own.
    private static func storeChecks(food: (String, Double?, Double?) -> MealEntry.Item,
                                    at: (Int, Int, Int) -> Date) -> [String] {
        var failures: [String] = []
        func check(_ holds: Bool, _ what: @autoclosure () -> String) {
            if !holds { failures.append(what()) }
        }
        let url = URL.temporaryDirectory.appending(path: "saved-meals-selftest-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = DailyStore(fileURL: url)
        let bowl = food("vn.pho_bo_tai", 674, nil)
        for index in 0..<31 {
            store.addSavedMeal(SavedMeal(name: "Meal \(index)", items: [bowl], slot: index == 0 ? .breakfast : nil))
        }
        check(store.savedMeals.count == SavedMeal.maxCount && !store.canAddSavedMeal, "My meals took more than 30")
        check(store.savedMeals.first?.name == "Meal 29" && store.savedMeals.last?.name == "Meal 0", "a new saved meal didn't go first")
        store.moveSavedMeals(fromOffsets: IndexSet(integer: 0), toOffset: 3)
        check(store.savedMeals.prefix(3).map(\.name) == ["Meal 28", "Meal 27", "Meal 29"], "a drag didn't move the meal")
        guard let first = store.savedMeals.first else { return failures + ["My meals lost every meal"] }
        let logged = store.logSavedMeal(first, slot: .lunch, scale: 0.5, at: at(24, 12, 0))
        check(logged.savedMealID == first.id && logged.slot == .lunch && logged.title == first.name
              && logged.items.first?.grams == 337 && logged.items.first?.id != first.items.first?.id,
              "a saved meal logged at half wasn't the meal: \(logged.items.first?.grams ?? 0) g")
        var edited = logged
        edited.savedMealID = nil
        edited.title = "Edited"
        _ = store.updateMeal(edited)
        check(store.meals.first { $0.id == logged.id }?.savedMealID == first.id, "an edit undid the meal's saved meal")
        store.undoMeal(id: logged.id)
        check(!store.meals.contains { $0.id == logged.id }, "the undo left the meal")
        let typed = MealEntry(date: at(24, 19, 0), title: "Phở tối", items: [bowl], source: .manual, slot: .dinner)
        store.addMeal(typed)
        store.deleteSavedMeal(id: store.savedMeals[5].id)
        check(store.savedMeals.count == SavedMeal.maxCount - 1, "a saved meal wasn't deleted")
        if let made = store.saveMeal(typed) {
            check(made.name == "Phở tối" && made.slot == .dinner && store.savedMeals.first?.id == made.id
                  && store.meals.first { $0.id == typed.id }?.savedMealID == made.id,
                  "a meal saved to My meals wasn't first or wasn't linked")
            check(made.items.first?.aiKcal == nil && made.items.first?.id != bowl.id, "a saved meal kept what the scan sent")
            // The meal it was saved from keeps its TYPED; one logged from it
            // afterwards is the saved meal's (QA 2026-11-29).
            let fromCard = store.logSavedMeal(made, at: made.createdAt.addingTimeInterval(60))
            check(store.meals.first { $0.id == typed.id }.map(store.isLoggedFromSavedMeal) == false
                  && store.isLoggedFromSavedMeal(fromCard),
                  "a typed meal saved to My meals read as logged from it, or a card's meal didn't")
            store.undoMeal(id: fromCard.id)
        } else {
            failures.append("a meal couldn't be saved with room for it")
        }
        // Read back from the file: the same meals in the same order (the
        // file keeps whole seconds, so not the dates to the nanosecond).
        let reread = DailyStore(fileURL: url)
        check(reread.savedMeals.map(\.id) == store.savedMeals.map(\.id) && reread.savedMeals.map(\.items) == store.savedMeals.map(\.items)
              && reread.savedMeals.map(\.slot) == store.savedMeals.map(\.slot) && reread.savedMeals.map(\.name) == store.savedMeals.map(\.name),
              "My meals changed on their way through the file")

        // A saved meal that can't be read is left out, its neighbours kept;
        // a savedMealID of another type reads as none; a file from before
        // My meals has none.
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let item = #"{"carbsG": 72, "fatG": 8, "grams": 674, "id": "0E5C2B41-9D3A-4C1E-8F7B-6A5D4C3B2A10", "kcal": 477, "name": "Phở", "proteinG": 31}"#
        let listJSON = """
        [{"id": "11111111-1111-4111-8111-111111111111", "name": "A", "items": [\(item)], "slot": "lunch", "createdAt": "2026-11-20T05:00:00Z"},
         {"id": "22222222-2222-4222-8222-222222222222", "name": "No foods", "items": []},
         {"name": 5, "items": [{"name": "broken"}, \(item)], "slot": "brunch", "photoID": "nope"},
         "not a meal"]
        """
        if let list = try? decoder.decode(SavedMealList.self, from: Data(listJSON.utf8)) {
            check(list.meals.count == 2 && list.meals[0].slot == .lunch && list.meals[1].name.isEmpty
                  && list.meals[1].slot == nil && list.meals[1].photoID == nil && list.meals[1].items.count == 1,
                  "a list with meals that can't be read read wrong: \(list.meals.map(\.name))")
        } else {
            failures.append("a list with meals that can't be read didn't read")
        }
        let mealJSON = #"{"date": "2026-11-22T12:00:00Z", "id": "7C1E0B6A-3F55-4A55-9A0B-1F2E3D4C5B6A", "title": "Lunch", "savedMealID": 5, "items": [\#(item)]}"#
        let meal = try? decoder.decode(MealEntry.self, from: Data(mealJSON.utf8))
        check(meal != nil && meal?.savedMealID == nil, "a savedMealID of another type failed the meal")
        let older = url.deletingLastPathComponent().appending(path: "saved-meals-selftest-old-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: older) }
        try? Data(#"{"version": 1, "water": [], "weights": []}"#.utf8).write(to: older)
        let old = DailyStore(fileURL: older)
        check(old.savedMeals.isEmpty && FileManager.default.fileExists(atPath: older.path), "a file from before My meals didn't read")
        return failures
    }

    private static var checked = false

    /// `-presets.selftest`: `selfTest` once a launch, printed; a failure
    /// stops a debug build.
    static func checkOnce() {
        guard !checked else { return }
        checked = true
        let (failures, lines) = selfTest()
        if failures.isEmpty {
            print("Saved meals self-test passed\n  " + lines.joined(separator: "\n  "))
        } else {
            print("Saved meals self-test failed: \(failures.joined(separator: "; "))\n  " + lines.joined(separator: "\n  "))
            assertionFailure("Saved meals self-test failed")
        }
    }
}
#endif
