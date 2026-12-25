//
//  TodayRings.swift
//  GymWorkout
//
//  The numbers that run all day, at the top of Today (2026-12-24, the
//  owner's pick: the action line with these above it): calories, water and
//  steps, each a ring that fills with what's done, the number itself
//  under it and what's left under that. Which of them show, and in what
//  order, is the member's (`DayRoutine`).
//
//  - Calories open the Food page, out of this column and back into it
//    (`ZoomButton`, "today.food"). A member who hides calorie numbers
//    (Settings, Balance) has protein here instead, which eating is then
//    scored on; with a kidney condition its amount has no goal, since that
//    is the doctor's.
//  - Water adds the default bottle, with Undo as the tab's toast; press and
//    hold for the other bottles, another amount, the last one taken back,
//    and the target. The glass that reaches the target bounces the ring
//    with one success haptic a day, once it's seen, after any meal's stamp
//    on the line (`TodayMoments`).
//  - Steps open their page in Progress, and their "+" logs a walk made
//    without the phone; before Apple Health is connected the ring offers
//    to. A dash, never a 0, until today's count is read.
//
//  Colours (`GoalTone`, the owner on 2026-12-24): grey, nothing logged yet;
//  orange, not enough yet, or past the plan's calories; green, enough.
//  Water whose amount is the doctor's has no goal here: a plain ring, no
//  tick.
//

import StoreKit
import SwiftUI

// MARK: - A ring

/// Filled from the top as far as `progress`, orange until it's enough, its
/// rounded ends inside the share, so 97% still shows a gap.
struct TodayRing: View {
    var progress: Double
    var reached = false
    var size: CGFloat
    var lineWidth: CGFloat
    var track: Color = ProgressTone.idle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        ZStack {
            Circle().strokeBorder(track, lineWidth: lineWidth)
            RingArc(share: drawn || reduceMotion ? min(max(progress, 0), 1) : 0, lineWidth: lineWidth)
                .stroke(LinearGradient(colors: GoalTone(share: progress, reached: reached).ends, startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : ProgressMotion.change, value: progress)
        .animation(reduceMotion ? nil : ProgressMotion.change, value: reached)
        .onFirstSight {
            withAnimation(reduceMotion ? nil : ProgressMotion.draw) { drawn = true }
        }
        .accessibilityHidden(true)
    }
}

private struct RingArc: Shape {
    var share: Double
    let lineWidth: CGFloat

    var animatableData: Double {
        get { share }
        set { share = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard share > 0.004 else { return Path() }
        let radius = (min(rect.width, rect.height) - lineWidth) / 2
        let whole = share >= 0.995
        let cap = whole ? 0 : Double(lineWidth / 2 / max(radius, 1))
        let end = max(cap + 0.01, share * 2 * .pi - cap)
        return Path {
            $0.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: radius,
                      startAngle: .radians(cap - .pi / 2), endAngle: .radians(end - .pi / 2), clockwise: false)
        }
    }
}

/// The "+" on a ring's edge, cut out of the card: a tap adds.
private struct RingPlus: View {
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let size = layout.value(22, 28) * min(typeSize.goalScale, 1.3)
        Image(systemName: "plus")
            .font(.system(size: size * 0.5, weight: .heavy))
            .foregroundStyle(DS.ink)
            .frame(width: size, height: size)
            .background(Circle().fill(DS.silver))
            .background(Circle().fill(DS.surfaceRaised).padding(-2.5))
            .accessibilityHidden(true)
    }
}

/// How large the card's rings are.
private enum RingSize {
    static func side(_ layout: DSLayout, _ typeSize: DynamicTypeSize) -> CGFloat {
        layout.value(60, 84) * min(typeSize.goalScale, 1.3)
    }

    /// From the ring's centre to its stroke, down and to the right.
    static func corner(_ side: CGFloat) -> CGFloat { side * 0.442 * 0.7071 }
}

// MARK: - The card

struct TodayRingsCard: View {
    var metrics: TodayMetrics
    var rings: [DayRing]
    var actions: TodayActions

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Side by side while the words fit; one under another in the
        // accessibility sizes, their words beside them.
        let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 14))
                                               : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        row {
            ForEach(rings) { ring in
                Group {
                    switch ring {
                    case .food: FoodRing(metrics: metrics, actions: actions)
                    case .water: WaterRing(metrics: metrics, actions: actions)
                    case .steps: StepsRingColumn(metrics: metrics, actions: actions)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, layout.value(15, 24))
        .padding(.bottom, layout.value(14, 22))
        .padding(.horizontal, typeSize.isAccessibilitySize ? layout.value(16, 24) : layout.value(6, 12))
        .frame(maxWidth: .infinity)
        .progressCard(radius: layout.value(22, 24))
    }
}

/// A ring round its glyph, the number under it and a few words under that;
/// in the accessibility sizes both are beside it.
private struct RingColumn: View {
    var symbol: String
    /// Nil: no goal, an empty ring.
    var progress: Double?
    var reached = false
    var figure: ProgressFigure
    /// The same without its unit, for a column too narrow for it.
    var short: ProgressFigure?
    var note: String
    /// Bumped as the ring celebrates.
    var pop = 0
    /// A tap on the ring adds.
    var adds = false

    static let inset: CGFloat = 3

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                HStack(spacing: layout.value(18, 24)) {
                    ring
                    VStack(alignment: .leading, spacing: 0) { words }
                    Spacer(minLength: 0)
                }
            } else {
                VStack(spacing: 0) {
                    ring.padding(.bottom, layout.value(10, 14))
                    words
                }
            }
        }
        .padding(.horizontal, Self.inset)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private var ring: some View {
        let side = RingSize.side(layout, typeSize)
        return ZStack {
            TodayRing(progress: progress ?? 0, reached: reached, size: side, lineWidth: side * 0.116)
            StyledSymbol(name: symbol, size: side * 0.37, weight: .semibold)
                .foregroundStyle(DS.silver)
            if adds {
                RingPlus().offset(x: RingSize.corner(side), y: RingSize.corner(side))
            }
        }
        .successPop(trigger: pop)
    }

    @ViewBuilder
    private var words: some View {
        ViewThatFits(in: .horizontal) {
            text(figure).fixedSize()
            text(short ?? figure)
        }
        HStack(spacing: layout.value(3, 4)) {
            if reached {
                ProgressMark(kind: .reached, size: layout.value(12, 14) * typeSize.goalScale)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
            Text(verbatim: note)
                .goalFont(layout.value(12.5, 14.5), .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.top, layout.value(2, 4))
    }

    private func text(_ figure: ProgressFigure) -> some View {
        figure.text(size: layout.value(20, 25) * typeSize.goalScale, small: layout.value(13, 16) * typeSize.goalScale)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .contentTransition(.numericText())
    }
}

// MARK: - Calories

/// What the food ring counts today and where it stands: the plan's
/// calories, or protein for a member who hides calorie numbers.
struct TodayFood {
    enum Standing: Equatable {
        /// No plan; or protein with a kidney condition, whose amount is the
        /// doctor's.
        case noGoal
        case left(Int), reached
        /// Past the plan's calories by more than a tenth.
        case over(Int)
    }

    let countsProtein: Bool
    let eaten: Int
    let target: Int?

    init(metrics: TodayMetrics, daily: DailyStore, store: WorkoutStore) {
        countsProtein = BalanceSettings.shared.hidesCalories
        let totals = daily.eaten(on: metrics.now)
        eaten = countsProtein ? totals.proteinG : totals.kcal
        target = !countsProtein ? metrics.calories
            : store.profile?.health?.has(.kidneyDisease) == true ? nil : metrics.protein
    }

    var share: Double? { target.map { Double(eaten) / Double(max($0, 1)) } }
    var reached: Bool { standing == .reached }

    /// As Balance scores them: calories within a tenth of the plan's,
    /// protein from nine tenths of it.
    var standing: Standing {
        guard let target, let share else { return .noGoal }
        if share < 0.9 { return .left(target - eaten) }
        return countsProtein || share <= 1.1 ? .reached : .over(eaten - target)
    }
}

private struct FoodRing: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store

    var body: some View {
        let food = TodayFood(metrics: metrics, daily: daily, store: store)
        let eaten = food.eaten
        ZoomButton(id: Self.zoomID, cornerRadius: 18, action: actions.openFood) {
            RingColumn(symbol: "fork.knife", progress: food.share, reached: food.reached,
                       figure: food.countsProtein ? ProgressFigure(String(localized: "\(eaten) g protein"))
                           : ProgressFigure(eaten.formatted(), small: " " + String(localized: "kcal")),
                       short: food.countsProtein ? ProgressFigure(eaten.formatted(), small: " " + String(localized: "g")) : nil,
                       note: note(food))
        }
        .buttonStyle(ProgressPress())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(DayRing.food.title)
        .accessibilityValue(L10n.labelList([food.countsProtein ? String(localized: "\(eaten) g") : spoken(eaten),
                                            food.standing == .noGoal ? "" : note(food)]))
        .accessibilityHint(String(localized: "Opens your food: energy, macros and meals", comment: "VoiceOver hint on Today's food card"))
    }

    private func note(_ food: TodayFood) -> String {
        switch food.standing {
        case .noGoal: return String(localized: "Today")
        case .reached: return TodayWords.reached
        case .left(let left):
            return TodayWords.left(food.countsProtein ? String(localized: "\(left) g") : left.formatted())
        case .over(let over): return TodayWords.over(over)
        }
    }

    /// The column's place in Today's zoom: the Food page opens out of it.
    static let zoomID = "today.food"

    private func spoken(_ eaten: Int) -> String {
        guard let target = metrics.calories else { return String(localized: "\(eaten) kcal") }
        return String(localized: "\(eaten.formatted()) / \(target.formatted()) kcal",
                      comment: "Meals eaten against the plan: 1,240 / 2,020 kcal")
    }
}

extension TodayRingsCard {
    /// The Food page's tile (`zoomDestination`).
    static var foodZoomID: String { FoodRing.zoomID }
}

// MARK: - Water

private struct WaterRing: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?
    @Environment(TodayMoments.self) private var moments: TodayMoments?
    /// Bumped on each glass, for the haptic.
    @State private var glasses = 0
    /// The target reached and its bounce not played yet.
    @State private var waiting = false
    @State private var bounce = 0
    @State private var isShown = false

    var body: some View {
        let bottle = metrics.defaultBottle
        let others = metrics.waterBottles.filter { $0.id != bottle.id }
        let reached = metrics.waterCounts && metrics.waterReached
        Button { add(bottle) } label: {
            RingColumn(symbol: "drop.fill", progress: metrics.waterCounts ? metrics.waterProgress : nil,
                       reached: reached && !waiting,
                       figure: ProgressFigure(DailyStore.inLitres(metrics.waterMl)),
                       note: note, pop: bounce, adds: true)
        }
        .buttonStyle(ProgressPress())
        .contextMenu {
            ForEach(others) { other in
                Button { add(other) } label: {
                    Label { Text(verbatim: WaterShelfText.menuItem(other)) } icon: { WaterBottleMenuImage.image(other.style) }
                }
            }
            Button(TodayWaterText.custom, systemImage: "drop") { actions.quickLog(.water) }
            if metrics.waterMl > 0 {
                Button(String(localized: "Remove last glass"), systemImage: "arrow.uturn.backward") { actions.undoWater() }
            }
            Button(String(localized: "Water target & reminders"), systemImage: "slider.horizontal.3") { actions.reminders() }
        }
        .accessibilityLabel(WaterShelfText.addSpoken(bottle))
        .accessibilityValue(metrics.waterCounts
                            ? "\(DailyStore.litres(metrics.waterMl)) / \(DailyStore.litres(metrics.waterTarget))"
                            : DailyStore.litres(metrics.waterMl))
        .accessibilityHint(others.isEmpty
                           ? String(localized: "Press and hold for another amount", comment: "Dock water button hint")
                           : String(localized: "Press and hold for your other bottles",
                                    comment: "Dock water button hint: pressing and holding lists the member's other water bottles"))
        .accessibilityActions {
            ForEach(others) { other in
                Button(WaterShelfText.addSpoken(other)) { add(other) }
            }
            Button(TodayWaterText.custom) { actions.quickLog(.water) }
            if metrics.waterMl > 0 {
                Button(String(localized: "Remove last glass")) { actions.undoWater() }
            }
        }
        .sensoryFeedback(.increase, trigger: glasses)
        .sensoryFeedback(.success, trigger: bounce)
        .onAppear { isShown = true }
        .onDisappear { isShown = false }
        // The target reached (not at launch, where it may already be): the
        // bounce waits for the ring to be seen, unless it played today. A
        // glass taken back before then takes it back too.
        .onChange(of: reached) { old, now in
            if now && !old && !SuccessMoments.hasPlayed(.water) { waiting = true }
            if !now { waiting = false }
        }
        .task(id: waiting && reached && mayCelebrate && !(moments?.foodQueued ?? false)) {
            guard waiting, reached, mayCelebrate, !(moments?.foodQueued ?? false) else { return }
            // After the glass's own tick and the ring filling, and a beat
            // after a meal's stamp (`TodayMoments`).
            do { try await Task.sleep(for: moments?.wait(0.35) ?? .milliseconds(350)) } catch { return }
            if SuccessMoments.claim(.water) {
                bounce += 1
                moments?.played()
            }
            withAnimation(.easeOut(duration: 0.25)) { waiting = false }
        }
        #if DEBUG
        // `-motion.demo water` (2026-11-29): the ring bounces once after
        // launch, for screenshots (`MotionDemo`); nothing is remembered.
        .task {
            guard MotionDemo.take(.water) else { return }
            do { try await Task.sleep(for: .milliseconds(1_200)) } catch { return }
            bounce += 1
            moments?.played()
        }
        #endif
    }

    private var note: String {
        guard metrics.waterCounts else { return String(localized: "Today") }
        guard !metrics.waterReached else { return TodayWords.enoughWater }
        return TodayWords.left(DailyStore.inLitres(metrics.waterTarget - metrics.waterMl))
    }

    /// Logs a bottle from the ring or its menu, with the glass's tick.
    private func add(_ bottle: WaterBottle) {
        glasses += 1
        // The glass that reaches the target: its bounce is due from the
        // same tap, so the tick never shows first.
        if metrics.waterCounts, !metrics.waterReached, metrics.waterMl + bottle.ml >= metrics.waterTarget,
           !SuccessMoments.hasPlayed(.water) {
            waiting = true
        }
        actions.addWater(bottle)
    }

    /// The bounce may play now: the app active and Today on screen with
    /// nothing over it.
    private var mayCelebrate: Bool {
        scenePhase == .active && isShown && !todaySheetUp
            && primaryAction?.request == nil && primaryAction?.showsMyMeals != true && paywall?.reason == nil
    }
}

// MARK: - Steps

private struct StepsRingColumn: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(\.requestReview) private var requestReview
    @State private var isShown = false

    /// Apple Health can be connected and hasn't been asked about.
    private var offersHealth: Bool { metrics.healthAccess == .notAsked && !metrics.showsSteps }

    var body: some View {
        let known = metrics.stepsKnown
        let reached = known && metrics.stepsReached
        let steps = (metrics.stepsToday ?? 0).formatted()
        Button(action: open) {
            RingColumn(symbol: "figure.walk", progress: known ? metrics.stepsProgress : 0, reached: reached,
                       figure: known ? ProgressFigure(steps, small: " " + String(localized: "steps", comment: "Unit after a step count"))
                           : ProgressFigure("–", small: ""),
                       short: known ? ProgressFigure(steps, small: "") : nil, note: note)
        }
        .buttonStyle(ProgressPress())
        .contextMenu {
            Button(String(localized: "Log a walk", comment: "Dock walk button"), systemImage: "plus") { actions.quickLog(.steps) }
            if metrics.showsHealth {
                Button(String(localized: "Steps"), systemImage: "chart.bar") { actions.openProgress(.steps) }
            }
        }
        .accessibilityLabel(String(localized: "Steps"))
        .accessibilityValue(spoken)
        .accessibilityHint(offersHealth ? String(localized: "Connect Apple Health")
                           : logsWalk ? String(localized: "Log a walk", comment: "Dock walk button") : TodayHealthText.stepsHint(metrics))
        .accessibilityActions {
            Button(String(localized: "Log a walk", comment: "Dock walk button")) { actions.quickLog(.steps) }
        }
        // Its own button over the ring's edge: the ring itself opens the
        // steps' page.
        .overlay(alignment: typeSize.isAccessibilitySize ? .leading : .top) { plus }
        .onAppear { isShown = true }
        .onDisappear { isShown = false }
        // The goal seen reached: the day counts toward the rating ask, whose
        // own limits decide whether it asks.
        .onChange(of: reached && isShown && !todaySheetUp && scenePhase == .active, initial: true) { _, seen in
            if seen { ReviewPrompt.stepGoalReached(on: metrics.now, request: requestReview) }
        }
    }

    private var plus: some View {
        let side = RingSize.side(layout, typeSize)
        let corner = RingSize.corner(side)
        // From the ring's place in its column (`RingColumn`).
        let offset = typeSize.isAccessibilitySize ? CGSize(width: RingColumn.inset + side / 2 + corner - 22, height: corner)
                                                  : CGSize(width: corner, height: side / 2 + corner - 22)
        return Button { actions.quickLog(.steps) } label: {
            RingPlus()
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .offset(offset)
        // The column says the same as an action of its own.
        .accessibilityHidden(true)
    }

    /// No Health on this device and no walk yet: a tap logs one.
    private var logsWalk: Bool { !metrics.stepsKnown && metrics.healthAccess == .unavailable }

    /// Connected, today's count still on its way.
    private var isReading: Bool { metrics.healthAccess == .asked && !metrics.stepsKnown && !metrics.healthEmpty }

    private var note: String {
        if metrics.stepsKnown {
            return metrics.stepsReached ? TodayWords.reached : TodayWords.left(metrics.stepsLeft.formatted())
        }
        if offersHealth { return String(localized: "Connect") }
        if isReading { return " " }
        return metrics.healthEmpty ? String(localized: "No data", comment: "Balance habit grid")
            : String(localized: "Log a walk", comment: "Dock walk button")
    }

    private var spoken: String {
        if metrics.stepsKnown { return TodayHealthText.stepsSpoken(metrics) }
        return isReading ? String(localized: "Steps, reading Apple Health", comment: "VoiceOver: Today's steps card while the count is read") : note
    }

    /// The steps' page once there's a count, and while Health sends none:
    /// the way to its access is there. Apple Health's own sheet before it
    /// was ever asked; a walk logged by hand where there's no Health.
    private func open() {
        if metrics.stepsKnown {
            actions.openSteps(metrics)()
        } else if offersHealth {
            Task { await health?.connect() }
        } else if logsWalk {
            actions.quickLog(.steps)
        } else {
            actions.openProgress(.steps)
        }
    }
}
