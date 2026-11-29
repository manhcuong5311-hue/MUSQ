//
//  SavedMealsDemo.swift
//  GymWorkout
//
//  My meals' launch arguments (2026-11-29), for screenshots and checks on a
//  simulator nobody taps. DEBUG only: compiled out of Release. Today runs
//  them once a launch (`savedMealsDemo()`).
//
//  - `-presets.demo`: seeds 7 saved meals (fixed ids, replaced on every
//    run) with photo-like pictures drawn in code (a tabletop, a plate and
//    the food's emoji), and 9 meals logged from three of them over the last
//    week (breakfast about 7:30, lunch about 12:15, dinner about 19:00), so a
//    habit's badge shows at any of the three meals; then the quick log opens
//    on its Food tab, as the tab bar's Log button opens it. It writes the
//    real log: back up the simulator's daily.json before a run and put it
//    back after.
//  - `-presets.editor`: the editor opens on a meal filled in as a logged
//    one would fill it ("Cơm gà luộc + trứng", about a third over the plan's
//    lunch share, so its one change shows), with a drawn photo; nothing is
//    saved unless Save is tapped. `-presets.editor edit` opens the first
//    saved meal instead, seeding the demo first when there's none.
//  - `-presets.selftest`: the rules' self-test, printed once
//    (`SavedMealSuggestions.checkOnce`).
//  - `-presets.offer` (with `-presets.demo`): three typed bowls of bún bò
//    Huế over the last ten days, not from a saved meal (fixed ids, replaced
//    on every run), so the quick log's offer to save a meal logged again
//    and again shows above the row. Not once its offer was dismissed.
//  - `-presets.popup`: the tab bar's hold-the-button popup opens a second
//    after launch (SavedMealsPopup.swift), in place of the quick log when
//    `-presets.demo` seeds too; with nothing saved it shows its "Save a
//    meal" invitation.
//  - `-presets.cards`: the cards in a row as the quick log lays them out
//    (ranked for the meal at hand, the top one with its badge and border,
//    the dashed "Save a meal" last, snapping card by card), a tap playing
//    the stamp, with the long press's preview of the first under them;
//    seeds the demo first when there are no saved meals. For checking the
//    shared card's look.
//

#if DEBUG
import SwiftUI
import UIKit

enum SavedMealsDemo {
    private static let arguments = ProcessInfo.processInfo.arguments

    static var seeds: Bool { arguments.contains("-presets.demo") }
    static var selfTest: Bool { arguments.contains("-presets.selftest") }
    static var cards: Bool { arguments.contains("-presets.cards") }
    static var popup: Bool { arguments.contains("-presets.popup") }
    static var seedsOffer: Bool { arguments.contains("-presets.offer") }

    /// `-presets.editor` and its mode ("" or "edit"); nil when not asked.
    static var editorMode: String? {
        guard let index = arguments.firstIndex(of: "-presets.editor") else { return nil }
        let next = index + 1 < arguments.count ? arguments[index + 1] : ""
        return next.hasPrefix("-") ? "" : next
    }

    /// Run once a launch, not again whenever Today comes back.
    static var hasRun = false

    /// The demo's saved meals and logged meals, by fixed ids.
    static let mealIDs: [UUID] = (1...7).compactMap { UUID(uuidString: String(format: "5A7ED3E1-0000-4000-8000-%012d", $0)) }
    static let logIDs: [UUID] = (1...9).compactMap { UUID(uuidString: String(format: "5A7ED3E1-1000-4000-8000-%012d", $0)) }
    /// `-presets.offer`'s typed meals.
    static let offerLogIDs: [UUID] = (1...3).compactMap { UUID(uuidString: String(format: "5A7ED3E1-2000-4000-8000-%012d", $0)) }

    private struct Sample {
        var vi: String
        var en: String
        var foods: [(id: String, grams: Double?, count: Double?)]
        var slot: MealSlot?
        var emoji: String
        /// The tabletop's two colours.
        var table: (UInt32, UInt32)
    }

    private static let samples: [Sample] = [
        Sample(vi: "Phở bò tái", en: "Beef pho", foods: [("vn.pho_bo_tai", 674, nil)], slot: .breakfast,
               emoji: "🍜", table: (0xC98B5B, 0x7A4A2C)),
        Sample(vi: "Bánh mì ốp la + cà phê", en: "Egg banh mi + iced coffee",
               foods: [("vn.banh_mi_op_la", nil, 1), ("vn.ca_phe_sua_da", 218, nil)], slot: .breakfast,
               emoji: "🥖", table: (0xE7D3B5, 0xB89A72)),
        Sample(vi: "Cơm tấm sườn", en: "Broken rice with pork chop", foods: [("vn.com_tam_suon", 448, nil)], slot: .lunch,
               emoji: "🍚", table: (0x8E6A4B, 0x4E3423)),
        Sample(vi: "Cơm gà luộc, canh rau ngót", en: "Chicken, rice and greens soup",
               foods: [("vn.com_trang", 200, nil), ("vn.ga_luoc", 123, nil), ("vn.canh_rau_ngot", 256, nil)], slot: .lunch,
               emoji: "🍗", table: (0xD9C7A8, 0x9C8460)),
        Sample(vi: "Cá hồi cơm gạo lứt", en: "Salmon brown rice bowl", foods: [("intl.salmon_brown_rice_bowl", 385, nil)],
               slot: .dinner, emoji: "🍣", table: (0x5B6B78, 0x2C3640)),
        Sample(vi: "Sữa chua granola", en: "Yogurt granola bowl", foods: [("yogurt_parfait", 240, nil)], slot: .snack,
               emoji: "🥣", table: (0xEFE6DA, 0xC9B9A3)),
        Sample(vi: "Whey + chuối", en: "Whey shake + banana", foods: [("whey_shake_milk", nil, 1), ("banana", nil, 1)], slot: nil,
               emoji: "🥤", table: (0x9FB7A5, 0x56705D)),
    ]

    /// A table food at an amount, as the quick log adds it, named in the
    /// app's language.
    private static func item(_ id: String, grams: Double?, count: Double?, locale: String) -> MealEntry.Item? {
        guard let entry = FoodTable.shared.entry(id: id) else { return nil }
        if let grams { return MealReviewFood(entry: entry, grams: grams, locale: locale).logged }
        return MealReviewFood(entry: entry, count: count ?? 1, locale: locale).logged
    }

    /// Seeds the 7 saved meals, first in My meals in the demo's order, each
    /// with a drawn photo, and the 9 logged meals of the three habits;
    /// whatever an earlier run seeded goes first.
    @MainActor
    static func seed(_ daily: DailyStore) {
        let locale = AIService.appLocale
        for id in mealIDs { daily.deleteSavedMeal(id: id) }
        for id in logIDs where daily.meals.contains(where: { $0.id == id }) { daily.undoMeal(id: id) }
        var seeded: [SavedMeal] = []
        for (index, sample) in samples.enumerated() where index < mealIDs.count {
            let items = sample.foods.compactMap { item($0.id, grams: $0.grams, count: $0.count, locale: locale) }
            guard !items.isEmpty else { continue }
            let meal = SavedMeal(id: mealIDs[index], name: locale == "vi" ? sample.vi : sample.en, items: items,
                                 slot: sample.slot, photoID: SavedMealPhotoStore.save(photo(emoji: sample.emoji, table: sample.table)),
                                 // Before the habits' logs below (up to 6
                                 // days back), which are the saved meal's
                                 // then, not typed (`isLoggedFromSavedMeal`).
                                 createdAt: Date().addingTimeInterval(-Double(14 - index) * 86_400))
            if let added = daily.addSavedMeal(meal, at: seeded.count) { seeded.append(added) }
        }
        // The habits: phở at breakfast, cơm tấm at lunch, salmon at dinner,
        // three times each on days before today.
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let habits: [(meal: Int, slot: MealSlot, days: [Int], times: [(Int, Int)])] = [
            (0, .breakfast, [2, 3, 4], [(7, 25), (7, 35), (7, 30)]),
            (2, .lunch, [1, 3, 5], [(12, 10), (12, 20), (12, 15)]),
            (4, .dinner, [2, 4, 6], [(19, 5), (18, 55), (19, 0)]),
        ]
        var logIndex = 0
        for habit in habits {
            guard let saved = seeded.first(where: { $0.id == mealIDs[habit.meal] }) else { continue }
            for (day, time) in zip(habit.days, habit.times) where logIndex < logIDs.count {
                guard let date = calendar.date(byAdding: .day, value: -day, to: today)
                    .flatMap({ calendar.date(bySettingHour: time.0, minute: time.1, second: 0, of: $0) }) else { continue }
                var items = saved.items
                for index in items.indices { items[index].id = UUID() }
                daily.addMeal(MealEntry(id: logIDs[logIndex], date: date, title: saved.name, items: items, source: .manual,
                                        slot: habit.slot, savedMealID: saved.id))
                logIndex += 1
            }
        }
        print("[My meals demo] seeded \(seeded.count) saved meals and \(logIndex) logged meals")
    }

    /// `-presets.offer`: three typed bowls of bún bò Huế at lunch, 2, 5 and
    /// 9 days ago, as the quick log logs a typed meal (no saved meal), so the
    /// offer to save it shows; an earlier run's go first.
    @MainActor
    static func seedOffer(_ daily: DailyStore) {
        for id in offerLogIDs where daily.meals.contains(where: { $0.id == id }) { daily.undoMeal(id: id) }
        guard let bowl = item("vn.bun_bo_hue", grams: 750, count: nil, locale: AIService.appLocale) else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        for (id, days) in zip(offerLogIDs, [2, 5, 9]) {
            guard let date = calendar.date(byAdding: .day, value: -days, to: today)
                .flatMap({ calendar.date(bySettingHour: 12, minute: 30, second: 0, of: $0) }) else { continue }
            var food = bowl
            food.id = UUID()
            daily.addMeal(MealEntry(id: id, date: date, title: food.name, items: [food], source: .manual, slot: .lunch))
        }
        print("[My meals demo] seeded 3 typed bowls for the offer")
    }

    /// `-presets.editor`: a meal as a logged one fills the editor, about a
    /// third over the plan's lunch share (so its one change shows), with a
    /// drawn photo.
    @MainActor
    static func editorDraft(planCalories: Int?) -> SavedMealEdit {
        let locale = AIService.appLocale
        let guide = SavedMealSuggestions.guide(planCalories: planCalories, slot: .lunch) ?? 700
        let chicken = item("vn.ga_luoc", grams: 123, count: nil, locale: locale)
        let eggs = item("egg_boiled", grams: nil, count: 2, locale: locale)
        let others = Double((chicken?.kcal ?? 0) + (eggs?.kcal ?? 0))
        let riceGrams = min(max((Double(guide) * 1.35 - others) / 130 * 100, 150), 600)
        let rice = item("vn.com_trang", grams: (riceGrams / 10).rounded() * 10, count: nil, locale: locale)
        let meal = SavedMeal(name: locale == "vi" ? "Cơm gà luộc + trứng" : "Chicken rice + eggs",
                             items: [rice, chicken, eggs].compactMap { $0 }, slot: .lunch)
        return SavedMealEdit(meal: meal, isNew: true, photo: photo(emoji: "🍗", table: (0xC9A27E, 0x6E4E33)),
                             photoIsNew: true, contextSlot: .lunch)
    }

    /// A stand-in for the member's photo: a tabletop, a white plate with a
    /// soft shadow and rim, and the food's emoji on it, 640 px square.
    @MainActor
    static func photo(emoji: String, table: (UInt32, UInt32)) -> UIImage {
        let size = CGSize(width: 640, height: 640)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        func color(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            let colors = [color(table.0).cgColor, color(table.1).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: size.height),
                                      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            // A faint grain across the table.
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.06).cgColor)
            cg.setLineWidth(3)
            for row in stride(from: CGFloat(18), to: size.height, by: 46) {
                cg.move(to: CGPoint(x: 0, y: row))
                cg.addCurve(to: CGPoint(x: size.width, y: row + 22), control1: CGPoint(x: size.width * 0.3, y: row - 14),
                            control2: CGPoint(x: size.width * 0.7, y: row + 30))
            }
            cg.strokePath()
            // The plate.
            let plate = CGRect(x: 86, y: 92, width: 468, height: 468)
            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: 16), blur: 34, color: UIColor.black.withAlphaComponent(0.38).cgColor)
            UIColor(white: 0.97, alpha: 1).setFill()
            cg.fillEllipse(in: plate)
            cg.restoreGState()
            UIColor(white: 0.88, alpha: 1).setStroke()
            cg.setLineWidth(8)
            cg.strokeEllipse(in: plate.insetBy(dx: 58, dy: 58))
            // The food.
            let text = NSAttributedString(string: emoji, attributes: [.font: UIFont.systemFont(ofSize: 240)])
            let bounds = text.size()
            text.draw(at: CGPoint(x: plate.midX - bounds.width / 2, y: plate.midY - bounds.height / 2))
        }
    }
}

/// Today's hook for the arguments above (see the header).
private struct SavedMealsDemoModifier: ViewModifier {
    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @State private var edit: SavedMealEdit?
    @State private var showsCards = false

    func body(content: Content) -> some View {
        content
            .task {
                guard !SavedMealsDemo.hasRun else { return }
                SavedMealsDemo.hasRun = true
                if SavedMealsDemo.selfTest {
                    // The food table off the main thread first, as Today reads it.
                    await Task.detached(priority: .userInitiated) { _ = FoodTable.shared.version }.value
                    SavedMealSuggestions.checkOnce()
                }
                if SavedMealsDemo.seeds || (SavedMealsDemo.cards && daily.savedMeals.isEmpty) { SavedMealsDemo.seed(daily) }
                if SavedMealsDemo.seedsOffer { SavedMealsDemo.seedOffer(daily) }
                if SavedMealsDemo.cards {
                    do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
                    showsCards = true
                    return
                }
                if let mode = SavedMealsDemo.editorMode {
                    if mode == "edit" && daily.savedMeals.isEmpty { SavedMealsDemo.seed(daily) }
                    do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
                    if mode == "edit", let first = daily.savedMeals.first {
                        edit = .existing(first)
                    } else {
                        edit = SavedMealsDemo.editorDraft(planCalories: SavedMealSuggestions.planCalories(store: store, health: health))
                    }
                    return
                }
                if SavedMealsDemo.popup {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    _ = primaryAction?.openMyMeals(blocked: false)
                    return
                }
                if SavedMealsDemo.seeds {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    if primaryAction?.request == nil { primaryAction?.request = .log }
                }
            }
            .sheet(item: $edit) { edit in
                SavedMealEditor(edit: edit)
                    .environment(daily)
                    .environment(store)
                    .environment(health)
            }
            .sheet(isPresented: $showsCards) {
                SavedMealsCardGallery()
                    .environment(daily)
                    .environment(store)
                    .environment(health)
            }
    }
}

/// `-presets.cards` (see the header): the cards as the quick log's row lays
/// them out, and the long press's preview of the first.
private struct SavedMealsCardGallery: View {
    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @State private var stamps: [UUID: Int] = [:]

    var body: some View {
        let slot = SavedMealSuggestions.targetSlot(sheetSlot: nil, meals: daily.meals)
        let ranked = SavedMealSuggestions.ranked(daily.savedMeals, for: slot, meals: daily.meals)
        let plan = SavedMealSuggestions.planCalories(store: store, health: health)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(verbatim: "MY MEALS · \(slot.title)")
                    .font(.mono(10.5, .semibold))
                    .trackingEm(0.10, size: 10.5)
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .padding(.horizontal, DS.Metric.gutter)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: SavedMealCard.spacing) {
                        ForEach(ranked) { suggestion in
                            Button {
                                stamps[suggestion.id, default: 0] += 1
                            } label: {
                                SavedMealCard(meal: suggestion.meal, badge: suggestion.isTop ? suggestion.badge : nil,
                                              highlighted: suggestion.isTop, stamp: stamps[suggestion.id] ?? 0)
                            }
                            .buttonStyle(.plain)
                        }
                        SavedMealAddCard()
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .contentMargins(.horizontal, DS.Metric.gutter, for: .scrollContent)
                if let first = ranked.first {
                    SavedMealPreview(meal: first.meal, badge: first.isTop ? first.badge : nil,
                                     fit: SavedMealSuggestions.fit(kcal: first.meal.kcal, slot: slot, planCalories: plan))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .padding(.horizontal, DS.Metric.gutter)
                }
            }
            .padding(.vertical, 24)
        }
        .background(DS.ink.ignoresSafeArea())
    }
}

extension View {
    /// My meals' DEBUG launch arguments (SavedMealsDemo.swift).
    func savedMealsDemo() -> some View {
        modifier(SavedMealsDemoModifier())
    }
}
#endif
