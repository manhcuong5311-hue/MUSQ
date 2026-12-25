//
//  FoodView.swift
//  GymWorkout
//
//  The Food page (2026-12-24, the owner's pick of the drawn columns), opened
//  from Today's calories: the same ring, large, with what's left of the plan
//  inside it and what was eaten under it; protein, carbs and fat, each a way
//  into its sheet; today's meals and the ones still to log (`FoodMeals`); the
//  plan behind the targets, and fiber.
//
//  - Colours are Today's (`GoalTone`): grey, nothing yet; orange, not enough
//    yet, or past the plan; green, enough. Calories, carbs and fat are enough
//    within a tenth of the plan's, protein from nine tenths of it.
//  - A member who hides calorie numbers has protein in the ring, as on Today
//    (`TodayFood`), and no calories anywhere on the page.
//  - With a kidney condition protein has no goal here: its amount is the
//    doctor's.
//  - Meals don't carry fiber yet (`MealEntry` has none): the page gives the
//    plan's amount only.
//  - A macro's sheet has two questions for Ask MUSQ: foods high in it, or what
//    to eat now. The question waits in the chat's field until the member
//    sends it.
//

import SwiftUI

// MARK: - Macros

enum FoodMacro: String, Identifiable {
    case protein, carbs, fat, fiber
    var id: String { rawValue }

    /// The ones a meal carries.
    static let counted: [FoodMacro] = [.protein, .carbs, .fat]

    var name: String {
        switch self {
        case .protein: return String(localized: "Protein", comment: "Macro")
        case .carbs: return String(localized: "Carbs", comment: "Macro")
        case .fat: return String(localized: "Fat", comment: "Macro")
        case .fiber: return String(localized: "Fiber", comment: "Macro: dietary fiber")
        }
    }

    /// Grams eaten today; nil where meals don't carry it (fiber).
    func eaten(_ eaten: (kcal: Int, proteinG: Int, fatG: Int, carbsG: Int)) -> Int? {
        switch self {
        case .protein: return eaten.proteinG
        case .carbs: return eaten.carbsG
        case .fat: return eaten.fatG
        case .fiber: return nil
        }
    }

    /// The plan's grams a day.
    func planned(_ plan: NutritionPlan?) -> Int? {
        guard let plan else { return nil }
        switch self {
        case .protein: return Int(plan.protein)
        case .carbs: return Int(plan.carbs)
        case .fat: return Int(plan.fat)
        case .fiber: return Int(plan.fiber)
        }
    }

    /// The day's goal: the plan's grams, but none for protein with a kidney
    /// condition.
    func target(_ plan: NutritionPlan?) -> Int? {
        self == .protein && plan?.proteinRule == .kidney ? nil : planned(plan)
    }

    /// Where the day's grams stand: protein is enough from nine tenths of the
    /// goal, carbs and fat within a tenth of it either way.
    func standing(_ eaten: Int?, of target: Int?) -> TodayFood.Standing {
        guard let eaten, let share = Self.share(eaten, of: target), let target else { return .noGoal }
        if share < 0.9 { return .left(target - eaten) }
        return self == .protein || share <= 1.1 ? .reached : .over(eaten - target)
    }

    static func share(_ eaten: Int?, of target: Int?) -> Double? {
        guard let eaten, let target else { return nil }
        return Double(eaten) / Double(max(target, 1))
    }

    /// "84 / 155 g"; a dash for the grams nobody knows.
    static func figure(_ eaten: Int?, of target: Int?) -> ProgressFigure {
        let gram = String(localized: "g", comment: "Grams, after a macro's daily amount: 148 g")
        return ProgressFigure(eaten?.formatted() ?? "–", small: target.map { " / \($0.formatted()) \(gram)" } ?? " \(gram)")
    }

    /// The figure as VoiceOver says it: "Eaten 84 of 155 g".
    static func spoken(_ eaten: Int?, of target: Int?) -> String {
        guard let eaten else { return FoodText.notLogged }
        guard let target else { return String(localized: "\(eaten) g") }
        return FoodText.eaten(eaten, of: target)
    }

    /// Where that leaves the day, for the bars' colours: "Reached", "12 g
    /// over"; nothing while there's still some to go.
    func spokenStanding(_ eaten: Int?, of target: Int?) -> String {
        switch standing(eaten, of: target) {
        case .noGoal, .left: return ""
        case .reached: return TodayWords.reached
        case .over(let grams):
            let amount = String(localized: "\(grams) g")
            return String(localized: "\(amount) over", comment: "Today, under the calories eaten: how far past the day's plan, '340 over'")
        }
    }

    /// The question for "Suggest foods high in …", put in the chat's field.
    func suggestQuestion(eaten: Int?, target: Int?) -> String {
        switch (self, eaten, target) {
        case (.protein, let eaten?, let target?):
            return String(localized: "Suggest foods high in protein that fit my plan. I've had \(eaten) g of my \(target) g today.",
                          comment: "Ask MUSQ prefill from the Food page's protein card")
        case (.carbs, let eaten?, let target?):
            return String(localized: "Suggest good sources of carbs that fit my plan. I've had \(eaten) g of my \(target) g today.",
                          comment: "Ask MUSQ prefill from the Food page's carbs card")
        case (.fat, let eaten?, let target?):
            return String(localized: "Suggest healthy foods high in fat that fit my plan. I've had \(eaten) g of my \(target) g today.",
                          comment: "Ask MUSQ prefill from the Food page's fat card")
        case (.fiber, _, let target?):
            return String(localized: "Suggest foods high in fiber that fit my plan. My target is \(target) g a day.",
                          comment: "Ask MUSQ prefill from the Food page's fiber card")
        case (.protein, _, _):
            return String(localized: "Suggest foods high in protein for my training.", comment: "Ask MUSQ prefill, no plan")
        case (.carbs, _, _):
            return String(localized: "Suggest good sources of carbs for my training.", comment: "Ask MUSQ prefill, no plan")
        case (.fat, _, _):
            return String(localized: "Suggest healthy foods high in fat.", comment: "Ask MUSQ prefill, no plan")
        case (.fiber, _, _):
            return String(localized: "Suggest foods high in fiber.", comment: "Ask MUSQ prefill, no plan")
        }
    }

    /// "Suggest foods high in protein": the sheet's button.
    var suggestTitle: String {
        switch self {
        case .protein: return String(localized: "Suggest foods high in protein", comment: "Food page macro sheet button")
        case .carbs: return String(localized: "Suggest good carbs", comment: "Food page macro sheet button")
        case .fat: return String(localized: "Suggest healthy fats", comment: "Food page macro sheet button")
        case .fiber: return String(localized: "Suggest foods high in fiber", comment: "Food page macro sheet button")
        }
    }
}

/// How many of the day's meals say what's in them. One typed in by hand often
/// has calories only, and its zero grams aren't "no protein".
private struct MacroMeals {
    let known: Int
    let count: Int

    init(_ meals: [MealEntry]) {
        known = meals.filter(\.carriesMacros).count
        count = meals.count
    }

    /// A day with no meals yet counts as nothing eaten.
    var isKnown: Bool { known > 0 || count == 0 }

    /// Said under grams that don't cover every meal.
    var note: String? {
        guard isKnown else { return FoodText.notLogged }
        guard known < count else { return nil }
        return String(localized: "Macros from \(known) of \(count) meals",
                      comment: "Today's macro totals are partial: only some meals have protein, fat and carbs; Macros from 2 of 3 meals")
    }
}

/// Words the page and a macro's sheet share.
private enum FoodText {
    static var notLogged: String {
        String(localized: "Macros not logged", comment: "Today's meals: none of them has protein, fat or carbs, only calories")
    }

    static var finishPlan: String {
        String(localized: "Finish your plan to see your daily target.", comment: "Food page without a plan")
    }

    static func eaten(_ grams: Int, of target: Int) -> String {
        String(localized: "Eaten \(grams) of \(target) g",
               comment: "Food page: the grams of protein, carbs or fat eaten today, and the day's goal: 'Eaten 84 of 155 g'")
    }

    static func fiber(_ plan: NutritionPlan) -> String {
        String(localized: "Fiber \(Int(plan.fiber)) g a day",
               comment: "Food page, a row's title: how much fiber the plan suggests every day, 'Fiber 32 g a day'")
    }

    static var opensIdeas: String {
        String(localized: "Opens ideas from Ask MUSQ", comment: "VoiceOver hint on a Food page macro card")
    }
}

// MARK: - The page

struct FoodView: View {
    var metrics: TodayMetrics
    var plan: NutritionPlan?
    /// Opens Ask MUSQ with a question in its field; nil where the chat isn't
    /// available (the AI buttons hide).
    var onAsk: ((String) -> Void)?
    /// "How it's calculated".
    var showPlan: () -> Void = {}
    /// The profile questions a plan still needs.
    var finishPlan: () -> Void = {}

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(AppleHealth.self) private var health
    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var sheet: FoodSheet?
    /// A question from the macro sheet, asked once it has closed.
    @State private var pendingAsk: String?
    /// Signed in or agreed in a gate sheet: carry on once it has closed,
    /// since a new sheet can't open while one is still closing.
    @State private var resumesAfterGate = false
    /// What the screen keeps clear under the page (`FoodAddBar`).
    @State private var foot: CGFloat = 34

    var body: some View {
        let eaten = daily.eaten(on: metrics.now)
        ProgressPageFrame(title: String(localized: "food.page", defaultValue: "Food",
                                        comment: "The Food page: its title, and the card on Today that opens it")) {
            EmptyView()
        } lead: {
            lead
        } details: {
            details
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FoodAddBar(foot: foot, scan: AIService.isLive ? { start() } : nil, add: { sheet = .log(nil) })
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { foot = $0 }
        .sensoryFeedback(.success, trigger: eaten.kcal) { old, new in new > old }
        .sheet(item: $sheet, onDismiss: sheetClosed) { sheet in
            switch sheet {
            case .log(let slot):
                QuickLogSheet(kind: .food, slot: slot)
                    .environment(daily)
                    .environment(store)
                    .environment(health)
            case .edit(let meal):
                MealEditSheet(meal: meal)
                    .environment(daily)
            case .macro(let macro):
                macroSheet(macro)
            case .scan:
                MealScanSheet()
                    .environment(daily)
            case .signIn:
                AISignInPrompt { resumesAfterGate = true }
            case .consent:
                AIConsentSheet(feature: .meal) { resumesAfterGate = true }
            }
        }
    }

    // MARK: Parts

    /// The ring. An iPad's lead card has the macros too: under the ring on
    /// its side, beside it upright.
    @ViewBuilder
    private var lead: some View {
        if layout.isRegular {
            let beside = !layout.isSideBySide && !typeSize.isAccessibilitySize
            let arrangement = beside ? AnyLayout(HStackLayout(spacing: 40)) : AnyLayout(VStackLayout(spacing: 28))
            arrangement {
                FoodDial(metrics: metrics)
                macros(inRows: beside || typeSize.isAccessibilitySize)
            }
            .frame(maxWidth: .infinity)
        } else {
            FoodDial(metrics: metrics)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var details: some View {
        if plan == nil { finishCard }
        if !layout.isRegular {
            // From a large text size on, three figures don't fit side by side.
            let inRows = typeSize >= .xxLarge
            macros(inRows: inRows)
                .padding(.horizontal, inRows ? 18 : 9)
                .padding(.vertical, inRows ? 5 : 0)
                .progressCard()
        }
        FoodMeals(metrics: metrics, sheet: $sheet)
        planCard
        footnotes
    }

    private func macros(inRows: Bool) -> some View {
        FoodMacros(metrics: metrics, plan: plan, inRows: inRows) { sheet = .macro($0) }
    }

    private var finishCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(verbatim: FoodText.finishPlan)
                .goalFont(layout.value(16, 17), .semibold)
                .foregroundStyle(DS.silver)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            SheetMainButton(title: String(localized: "Finish your plan"), action: finishPlan)
        }
        .padding(layout.value(16, 18))
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
    }

    /// Where the targets come from, and fiber, which no meal carries yet.
    private var planCard: some View {
        VStack(spacing: 0) {
            if let plan {
                row(planTitle(plan), detail: planLine(plan), minHeight: 66, action: showPlan)
                    .accessibilityHint(String(localized: "How it's calculated"))
                ProgressRule(inset: layout.value(16, 18))
            }
            row(plan.map { FoodText.fiber($0) } ?? FoodMacro.fiber.name, detail: FoodMacro.fiber.suggestTitle, minHeight: 62) {
                sheet = .macro(.fiber)
            }
            .accessibilityHint(FoodText.opensIdeas)
        }
        .progressCard()
    }

    /// `detail` runs on as long as it needs: the advice where no deficit is
    /// safe has to be read whole.
    private func row(_ title: String, detail: String, minHeight: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: title)
                        .goalFont(layout.value(16, 17), .semibold)
                        .trackingEm(-0.012, size: 16)
                        .foregroundStyle(DS.silver)
                    Text(verbatim: detail)
                        .goalFont(layout.value(13, 14), .medium)
                        .foregroundStyle(ProgressTone.text2)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                ProgressChevron()
            }
            .padding(.horizontal, layout.value(16, 18))
            .padding(.vertical, 12)
            .frame(minHeight: minHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 16)
    }

    private var hidesCalories: Bool { BalanceSettings.shared.hidesCalories }

    private func planTitle(_ plan: NutritionPlan) -> String {
        hidesCalories ? String(localized: "Your plan", comment: "Today card title")
            : String(localized: "Plan \(Int(plan.calories)) kcal", comment: "Journey: the day's calorie target")
    }

    private func planLine(_ plan: NutritionPlan) -> String {
        if metrics.belowFloor {
            return String(localized: "No deficit for now: what you burn is already under the floor. Talk to a doctor or dietitian before eating less.")
        }
        return TodayView.goalLine(plan, unit: store.unit) ?? plan.effectiveGoal.title
    }

    private var footnotes: some View {
        VStack(spacing: 5) {
            if let energyNote { Text(verbatim: energyNote) }
            Text("Estimates for general guidance, not medical advice.")
        }
        .goalFont(12, .medium)
        .cssLineHeight(12, 1.4)
        .foregroundStyle(ProgressTone.text3)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .padding(.horizontal, 12)
    }

    /// What moving burned today, for reference: the plan already counts daily
    /// activity, so adding it would count it twice.
    private var energyNote: String? {
        guard plan != nil, !hidesCalories else { return nil }
        if let kcal = metrics.shownActiveKcal {
            return String(localized: "Active today: \(kcal) kcal, not added to your plan",
                          comment: "Food page, a small line at the end: the active energy Apple Health recorded today, which doesn't change the day's calorie target")
        }
        if let kcal = metrics.shownWalkingKcal {
            return String(localized: "Walking ≈ \(kcal) kcal, not added to your plan",
                          comment: "Food page, a small line at the end: the energy of today's steps, a rough estimate, which doesn't change the day's calorie target")
        }
        return nil
    }

    // MARK: Sheets

    private func macroSheet(_ macro: FoodMacro) -> some View {
        let eaten = daily.eaten(on: metrics.now)
        let isKnown = MacroMeals(daily.meals(on: metrics.now)).isKnown
        return FoodMacroSheet(macro: macro, eaten: isKnown ? macro.eaten(eaten) : nil, target: macro.target(plan),
                              eatenKcal: eaten.kcal, targetKcal: metrics.calories, totals: eaten, plan: plan,
                              canAsk: onAsk != nil) { question in
            pendingAsk = question
            sheet = nil
        }
    }

    private func sheetClosed() {
        if let question = pendingAsk {
            pendingAsk = nil
            onAsk?(question)
        }
        resume()
    }

    // MARK: The scan

    private func resume() {
        guard resumesAfterGate else { return }
        resumesAfterGate = false
        start()
    }

    /// Meal scans come with Pro only (Premium has none, since each scan
    /// costs money); the paywall offers Pro to everyone else.
    private var canScan: Bool { (purchases.tier.ai?.mealScansPerDay ?? 0) > 0 }

    private func start() {
        switch AIGate.check(isPremium: canScan, consent: .meal) {
        case .ready: sheet = .scan
        case .paywall: paywall.show(.mealScan)
        case .signIn: sheet = .signIn
        case .consent: sheet = .consent
        }
    }
}

// MARK: - The ring

/// Today's calories against the plan (`TodayFood`), or protein for a member
/// who hides calorie numbers. Without a goal, an empty ring round what was
/// eaten.
private struct FoodDial: View {
    var metrics: TodayMetrics

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let food = TodayFood(metrics: metrics, daily: daily, store: store)
        let shown = words(for: food)
        let side: CGFloat = layout.value(212, 240) * min(typeSize.goalScale, 1.3)
        VStack(spacing: layout.value(12, 14)) {
            ZStack {
                TodayRing(progress: food.share ?? 0, reached: food.reached, size: side, lineWidth: side * 0.099)
                VStack(spacing: 3) {
                    Text(verbatim: shown.number.map { $0.formatted() } ?? "–")
                        .font(.ui(side * 0.283, .bold))
                        .trackingEm(-0.05, size: side * 0.283)
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                    Text(verbatim: shown.unit)
                        .goalFont(layout.value(15, 17), .semibold)
                        .foregroundStyle(ProgressTone.text2)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: side * 0.7)
                .padding(.bottom, 4)
            }
            if let line = shown.line {
                HStack(spacing: 6) {
                    if food.reached {
                        ProgressMark(kind: .reached, size: 15 * typeSize.goalScale)
                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                    Text(verbatim: line)
                        .goalFont(layout.value(15, 17), .medium, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(.numericText())
                }
                // Its size goes by the width alone: an iPad's lead card is
                // offered less height than it has.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
            }
        }
        .animation(reduceMotion ? nil : ProgressMotion.change, value: food.eaten)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(DayRing.food.title)
        .accessibilityValue(L10n.labelList([shown.number.map { "\($0.formatted()) \(shown.unit)" } ?? "", shown.line ?? "",
                                            food.reached && !food.countsProtein ? TodayWords.reached : ""]))
    }

    /// The number in the ring (nil where nobody knows), what it is, and the
    /// line under the ring.
    private func words(for food: TodayFood) -> (number: Int?, unit: String, line: String?) {
        guard !food.countsProtein else { return proteinWords(for: food) }
        guard let target = food.target else {
            return (food.eaten, String(localized: "kcal eaten",
                                       comment: "Food page without a plan, inside the big ring, the line under a large number: the calories eaten today, '1,240' over 'kcal eaten'"), nil)
        }
        let line = String(localized: "Eaten \(food.eaten.formatted()) of \(target.formatted())",
                          comment: "Food page, under the big ring: the calories eaten today and the day's plan, 'Eaten 1,393 of 2,250'; the ring already says kcal")
        let left = target - food.eaten
        guard left >= 0 else {
            return (-left, String(localized: "kcal over",
                                  comment: "Food page, inside the big ring, the line under a large number: the calories eaten past the day's plan, '340' over 'kcal over'"), line)
        }
        return (left, String(localized: "kcal left",
                             comment: "Food page, inside the big ring, the line under a large number: the calories still to eat today, '857' over 'kcal left'"), line)
    }

    private func proteinWords(for food: TodayFood) -> (number: Int?, unit: String, line: String?) {
        let eaten = String(localized: "g protein eaten",
                           comment: "Food page for a member who hides calories, inside the big ring, the line under a large number: the grams of protein eaten today, '148' over 'g protein eaten'")
        // Meals with calories alone: how much protein they had, nobody knows.
        guard MacroMeals(daily.meals(on: metrics.now)).isKnown else { return (nil, eaten, FoodText.notLogged) }
        if case .left(let left) = food.standing, let target = food.target {
            return (left, String(localized: "g protein left",
                                 comment: "Food page for a member who hides calories, inside the big ring, the line under a large number: the grams of protein still to eat today, '71' over 'g protein left'"),
                    FoodText.eaten(food.eaten, of: target))
        }
        return (food.eaten, eaten,
                food.reached ? String(localized: "Target reached today", comment: "Food page macro sheet: the day's grams reached") : nil)
    }
}

// MARK: - The macros

/// Protein, carbs and fat against the plan, side by side or one under
/// another. A tap opens a macro's sheet.
private struct FoodMacros: View {
    var metrics: TodayMetrics
    var plan: NutritionPlan?
    /// One under another, each name beside its grams.
    var inRows: Bool
    var open: (FoodMacro) -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let meals = MacroMeals(daily.meals(on: metrics.now))
        let totals = daily.eaten(on: metrics.now)
        let arrangement = inRows ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        VStack(alignment: .leading, spacing: 0) {
            arrangement {
                ForEach(FoodMacro.counted) { macro in
                    button(macro, eaten: meals.isKnown ? macro.eaten(totals) : nil)
                }
            }
            if let note = meals.note {
                Text(verbatim: note)
                    .goalFont(layout.value(13, 14), .medium)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, inRows ? 0 : 9)
                    .padding(.bottom, layout.value(16, 0))
            }
        }
        .animation(reduceMotion ? nil : ProgressMotion.change, value: totals.kcal)
    }

    private func button(_ macro: FoodMacro, eaten: Int?) -> some View {
        let target = macro.target(plan)
        let words = inRows ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 7))
        let size = layout.value(23, 27) * typeSize.goalScale, small = layout.value(13, 15) * typeSize.goalScale
        return Button { open(macro) } label: {
            VStack(alignment: .leading, spacing: 9) {
                words {
                    Text(verbatim: macro.name)
                        .goalFont(layout.value(13.5, 15.5), .semibold)
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ZStack(alignment: .leadingFirstTextBaseline) {
                        // The room of a figure at its full size, so the
                        // bars stay level where a long one shrinks.
                        ProgressFigure("0", small: "").text(size: size, small: small).hidden()
                        FoodMacro.figure(eaten, of: target)
                            .text(size: size, small: small)
                            .monospacedDigit()
                            .minimumScaleFactor(0.5)
                            .contentTransition(.numericText())
                    }
                    .lineLimit(1)
                    .layoutPriority(1)
                }
                MacroBar(macro: macro, eaten: eaten, target: target, height: 6)
            }
            // The whole of the card's height takes the tap.
            .padding(.top, inRows ? 11 : layout.value(16, 8))
            .padding(.bottom, inRows ? 11 : layout.value(18, 8))
            .padding(.horizontal, inRows ? 0 : 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 14)
        .accessibilityLabel(macro.name)
        .accessibilityValue(L10n.labelList([FoodMacro.spoken(eaten, of: target), macro.spokenStanding(eaten, of: target)]))
        .accessibilityHint(FoodText.opensIdeas)
    }
}

/// A macro's grams today along a bar, in the colour of where they stand.
private struct MacroBar: View {
    let macro: FoodMacro
    let eaten: Int?
    let target: Int?
    let height: CGFloat

    var body: some View {
        let share = FoodMacro.share(eaten, of: target)
        GoalBar(share: share ?? 0, tone: GoalTone(share: share, reached: macro.standing(eaten, of: target) == .reached), height: height)
    }
}

// MARK: - A macro's sheet

/// One macro up close, with Ask MUSQ's two questions as big buttons.
struct FoodMacroSheet: View {
    var macro: FoodMacro
    /// Nil where nobody knows: fiber, or a day whose meals have no macros.
    var eaten: Int?
    var target: Int?
    var eatenKcal: Int
    var targetKcal: Int?
    var totals: (kcal: Int, proteinG: Int, fatG: Int, carbsG: Int)
    var plan: NutritionPlan?
    var canAsk: Bool
    var onAsk: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            SheetTitleBar(title: macro.name, button: String(localized: "Done"), isQuiet: true) { dismiss() }
            ScrollView {
                VStack(spacing: 10) {
                    if macro != .fiber || target != nil { card }
                    ForEach(notes, id: \.self) { note in
                        SheetNote(note).padding(.horizontal, 8)
                    }
                    if canAsk { questions.padding(.top, 6) }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .progressGround()
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDetents(layout.isRegular || typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    private var card: some View {
        let line = status
        return VStack(alignment: .leading, spacing: 0) {
            FoodMacro.figure(eaten, of: target)
                .text(size: 40 * typeSize.goalScale, small: 18 * typeSize.goalScale)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let line {
                HStack(spacing: 6) {
                    if line.isReached { ProgressMark(kind: .reached, size: 15 * typeSize.goalScale) }
                    Text(verbatim: line.text)
                        .goalFont(15, .semibold, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 2)
            }
            MacroBar(macro: macro, eaten: eaten, target: target, height: 8)
                .padding(.top, 14)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.labelList([spoken, line?.text ?? ""]))
    }

    private var spoken: String {
        if macro == .fiber, let plan { return FoodText.fiber(plan) }
        // The status says it when nobody knows.
        return eaten == nil ? "" : FoodMacro.spoken(eaten, of: target)
    }

    private var status: (text: String, isReached: Bool)? {
        if eaten == nil, macro != .fiber { return (FoodText.notLogged, false) }
        switch macro.standing(eaten, of: target) {
        case .noGoal:
            return nil
        case .left(let grams):
            return (String(localized: "\(grams) g to go today", comment: "Food page macro sheet: grams left, 40 g to go today"), false)
        case .reached:
            return (String(localized: "Target reached today", comment: "Food page macro sheet: the day's grams reached"), true)
        case .over(let grams):
            let amount = String(localized: "\(grams) g")
            return (String(localized: "\(amount) over", comment: "Today, under the calories eaten: how far past the day's plan, '340 over'"), false)
        }
    }

    private var notes: [String] {
        var notes: [String] = []
        if macro == .fiber {
            notes.append(target == nil ? FoodText.finishPlan
                         : String(localized: "Meals don't count fiber yet. Aim for your daily target.", comment: "Food page fiber sheet"))
        }
        if macro == .protein, plan?.proteinRule == .kidney {
            notes.append(String(localized: "With kidney disease your protein is your doctor's call."))
        }
        if !canAsk {
            notes.append(String(localized: "Ask MUSQ isn't available here yet.", comment: "Food page macro sheet without the AI chat"))
        }
        return notes
    }

    // MARK: Ask MUSQ

    private var questions: some View {
        VStack(spacing: 10) {
            SheetMainButton(title: macro.suggestTitle) {
                onAsk(macro.suggestQuestion(eaten: macro.eaten(totals), target: macro.planned(plan)))
            }
            Button { onAsk(whatToEatQuestion) } label: {
                Text("What should I eat now?", comment: "Food page macro sheet button: Ask MUSQ")
                    .goalFont(16.5, .semibold)
                    .foregroundStyle(DS.silver)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Capsule().fill(ProgressTone.track))
                    .contentShape(Capsule())
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 26)
        }
        .accessibilityHint(String(localized: "Opens Ask MUSQ with the question written for you to send",
                                  comment: "VoiceOver hint on the Food page's Ask MUSQ buttons"))
    }

    /// "What should I eat for the rest of today?" with the day's numbers.
    private var whatToEatQuestion: String {
        guard let targetKcal, let plan else {
            return String(localized: "What should I eat for the rest of today? I've eaten \(eatenKcal) kcal so far.",
                          comment: "Ask MUSQ prefill from the Food page, no plan")
        }
        return String(localized: "What should I eat for the rest of today? I've eaten \(eatenKcal) of \(targetKcal) kcal — protein \(totals.proteinG)/\(Int(plan.protein)) g, carbs \(totals.carbsG)/\(Int(plan.carbs)) g, fat \(totals.fatG)/\(Int(plan.fat)) g.",
                      comment: "Ask MUSQ prefill from the Food page with the day's numbers")
    }
}
