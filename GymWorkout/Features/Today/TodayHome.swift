//
//  TodayHome.swift
//  GymWorkout
//
//  Tab 1's page (2026-12-24, the owner: "chưa có màu chủ định màu xanh và UI
//  vẫn đang rối ren"; he picked the action line of four drafts): the week,
//  the numbers that run all day, and the day's actions one after another,
//  the next one with its button. What used to stack up under them now has a
//  place of its own: the plan on the Food page, Balance on Progress, the
//  quick logs on the actions themselves.
//
//  - iPhone: one column on Progress's pale green top.
//  - iPad on its side: the line beside the week, the numbers and the weight.
//    Upright: one column. Plain ground, colour only where something is
//    logged.
//  - Green is enough, orange not enough yet, grey nothing logged
//    (`GoalTone`, the owner's rule); the one black button is the next
//    action's.
//  - Under the line, the goal and one offer a day at most.
//
//  It follows the clock by the minute, so the next action moves on by
//  itself. `TodayView` holds the sheets and the toasts.
//

import StoreKit
import SwiftUI

struct TodayHome: View {
    let plan: NutritionPlan?
    let actions: TodayActions

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health

    var body: some View {
        TimelineView(.everyMinute) { _ in
            let metrics = TodayMetrics(store: store, daily: daily, plan: plan, now: Self.now, health: health)
            TodayPage(metrics: metrics, journey: Journey(store: store, daily: daily, health: health, metrics: metrics),
                      plan: plan, actions: actions)
        }
    }

    private static var now: Date {
        let now = Date()
        #if DEBUG
        // `-meal.clock HH:MM`: that time today.
        if let pretend = MealSchedule.pretendClock(on: now) { return pretend }
        #endif
        return now
    }
}

private struct TodayPage: View {
    let metrics: TodayMetrics
    let journey: Journey
    let plan: NutritionPlan?
    let actions: TodayActions

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(\.dsLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// One of Today's sheets is up (`TodayView`); the root's scan or log
    /// sheet and the paywall are read from their own objects.
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?
    @Environment(TodayMoments.self) private var moments: TodayMoments?
    @Environment(\.requestReview) private var requestReview

    /// The day of the week row whose card is open.
    @State private var picked: Date?
    @State private var stamps = TodayStamps.shared
    /// Ticked in front of the member just now: their ticks draw in.
    @State private var stamped: Set<String> = []
    @State private var haptics = 0
    @State private var mealsPop = 0
    @State private var finishPop = 0
    /// The day became whole and hasn't been cheered yet.
    @State private var finishDue = false
    /// Today itself on screen: false under a pushed page.
    @State private var isShown = false
    /// False until the scroll view says so: true from the start, it went off
    /// and on again within the frame that brought the tab back, SwiftUI left
    /// out the second change and the tick never came (2026-12-24).
    @State private var lineInView = false
    @State private var scrolls = 0
    /// The page's visible height, and where the line's card starts on it.
    @State private var visible: CGFloat = 0
    @State private var lineTop: CGFloat = 0

    private static let space = "today.page"

    var body: some View {
        let waking = MealSchedule.shared.wakingDay(containing: metrics.now)
        let day = DayKey.make(waking.midnight)
        // As it stands, and as the line shows it: what was done under a
        // sheet or on another tab is ticked in front of the member.
        let actual = TodaySteps(metrics: metrics, store: store, daily: daily, today: journey.today, at: metrics.now)
        let held = stamps.held(actual.steps, on: day)
        let steps = held.isEmpty ? actual
            : TodaySteps(metrics: metrics, store: store, daily: daily, today: journey.today, at: metrics.now, held: held)
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HomeHeader(streak: journey.streak, askCoach: CoachChat.isAvailable ? actions.askCoach : nil)
                content(steps)
            }
            .coordinateSpace(.named(Self.space))
            .dsReadable(layout.isSideBySide ? DS.Layout.dashboardMaxWidth : 720)
            .padding(.horizontal, layout.isRegular ? layout.gutter : 16)
            // On iPad the Log button floats over the last row's end.
            .padding(.bottom, layout.value(24, DS.Layout.logButtonFoot))
            // Never wider than the screen (minWidth 0): a card a pixel too
            // wide made Today slide sideways under a finger (2026-12-07).
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
        // The page between the clock and the bars: a scroll view's own size
        // leaves both out.
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { visible = $0 }
        .onScrollPhaseChange { old, now in
            if old == .idle, now != .idle { scrolls += 1 }
        }
        .modifier(ScrolledUnderClock())
        .progressGround()
        .sensoryFeedback(.success, trigger: haptics)
        .onAppear { isShown = true }
        .onDisappear {
            isShown = false
            moments?.foodQueued = false
        }
        .onChange(of: day, initial: true) {
            stamps.begin(actual.steps, on: day)
            stamped = []
            picked = nil
        }
        .onChange(of: journey.unkept, initial: true) { _, days in daily.keepLived(days) }
        .task(id: Stamp(steps: held, canPlay: mayCelebrate)) { await stamp(actual, held: held, day: day, waking: waking) }
        // Water's bounce waits while a tick here is about to play.
        .onChange(of: !held.isEmpty && mayCelebrate, initial: true) { _, queued in moments?.foodQueued = queued }
        // The whole day: cheered once, when something done made it so, not
        // when the list was cut down to what was already done.
        .onChange(of: Finish(isWhole: steps.next == .wholeDay, routine: daily.routine, day: day)) { old, now in
            if !now.isWhole {
                finishDue = false
            } else if !old.isWhole, old.routine == now.routine, old.day == now.day {
                finishDue = true
            }
        }
        .task(id: finishDue && mayCelebrate) { await finish(waking.midnight) }
        #if DEBUG
        .task { await runDemo(actual) }
        #endif
        // A workout in Apple Health (a Watch workout, say) that covers
        // today's session: looked up again after each Health read, since
        // the Watch saves a workout only once it ends.
        .task(id: SessionEnergyKey(window: metrics.sessionWindow, refreshed: health.lastRefresh)) {
            guard let window = metrics.sessionWindow else { return }
            await health.loadSessionEnergy(for: window)
        }
    }

    /// What the session-energy lookup reruns on.
    private struct SessionEnergyKey: Equatable {
        var window: DateInterval?
        var refreshed: Date?
    }

    // MARK: Layout

    @ViewBuilder
    private func content(_ steps: TodaySteps) -> some View {
        let gap: CGFloat = layout.value(10, 14)
        if layout.isSideBySide {
            VStack(spacing: gap) {
                notices
                HStack(alignment: .top, spacing: gap) {
                    line(steps).frame(minWidth: 0, maxWidth: .infinity)
                    VStack(spacing: gap) {
                        weekCard(steps)
                        dayCard
                        rings
                        goalPhoto
                        weight(fills: true)
                    }
                    .frame(width: sideWidth)
                }
                .fixedSize(horizontal: false, vertical: true)
                foot
            }
        } else {
            VStack(spacing: gap) {
                if layout.isRegular {
                    weekCard(steps)
                } else {
                    weekRow(steps)
                        .padding(.horizontal, 6)
                        .padding(.bottom, 8)
                }
                dayCard
                notices
                rings
                line(steps)
                goalPhoto
                weight(fills: false)
                foot
            }
        }
    }

    /// The right column on an iPad on its side.
    private var sideWidth: CGFloat {
        let row = min(DS.Layout.dashboardMaxWidth, layout.containerWidth - 2 * layout.gutter)
        return min(520, max(340, row * 0.456))
    }

    private func weekRow(_ steps: TodaySteps) -> some View {
        TodayWeekRow(journey: journey, share: steps.share, picked: $picked)
    }

    private func weekCard(_ steps: TodaySteps) -> some View {
        weekRow(steps)
            .padding(.horizontal, 12)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
            .progressCard(radius: 24)
    }

    @ViewBuilder
    private var dayCard: some View {
        if let picked, let day = journey.weeks.joined().first(where: { $0.date == picked }) {
            TodayDayCard(day: day, trains: journey.trains(on: day.date)) {
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { self.picked = nil }
            }
            .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
        }
    }

    @ViewBuilder
    private var rings: some View {
        let rings = daily.routine.rings
        if !rings.isEmpty {
            TodayRingsCard(metrics: metrics, rings: rings, actions: actions)
        }
    }

    private func line(_ steps: TodaySteps) -> some View {
        let shownDay = DailyStore.tickDay(at: metrics.now)
        let night = shownDay < Calendar.current.startOfDay(for: metrics.now)
        return TodayLineCard(steps: steps, metrics: metrics, streak: journey.streak, actions: actions, isNight: night,
                             day: shownDay, isLive: mayCelebrate,
                             stamped: stamped, mealsPop: mealsPop, finishPop: finishPop,
                             room: layout.isRegular || visible <= 0 ? nil : visible - lineTop, scrolls: scrolls,
                             tick: tick, arrange: actions.arrange)
            // A day's card opened above it folds nothing: it closes again.
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.space)).minY } action: { top in
                if picked == nil { lineTop = top }
            }
            .onScrollVisibilityChange(threshold: 0.2) { lineInView = $0 }
    }

    @ViewBuilder
    private var goalPhoto: some View {
        if let goal = metrics.goal, let photo = metrics.goalPhoto {
            GoalTodayCard(progress: goal, photo: photo, onOpen: actions.openGoal)
        }
    }

    private func weight(fills: Bool) -> some View {
        let input = BalanceBuilder.inputs(store: store, daily: daily, health: health, plan: plan, keyLifts: false, now: metrics.now)
        return HomeWeightCard(weight: ProgressWeight(store: store, daily: daily, plan: plan, input: input),
                              plan: plan, fills: fills, open: { actions.openProgress(.weight) }, log: actions.logWeight)
    }

    @ViewBuilder
    private var foot: some View {
        HomeOffers(metrics: metrics, actions: actions)
        Text("Estimates for general guidance, not medical advice.")
            .goalFont(layout.value(12, 13))
            .foregroundStyle(ProgressTone.text3)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
    }

    // MARK: Notices

    /// What can't wait for its place: a plan begun before the plan
    /// questions, the doctor's check, a target reached.
    @ViewBuilder
    private var notices: some View {
        if metrics.needsPlan {
            HomeNotice(symbol: "sparkles", title: String(localized: "Finish your plan"),
                       lines: [String(localized: "A few new questions — age, daily activity, goal and health — turn your answers into calories, macros and safer exercise picks.")],
                       button: String(localized: "Answer the new questions"), action: actions.editProfile)
        }
        if !metrics.clearanceReasons.isEmpty {
            HomeNotice(symbol: "exclamationmark.triangle.fill", tint: DS.fault,
                       title: String(localized: "Check with your doctor before you start"),
                       lines: metrics.clearanceReasons, folds: true)
        }
        if metrics.targetReached {
            HomeNotice(symbol: "flag.checkered", title: String(localized: "You reached your target"),
                       lines: [String(localized: "Your plan now matches your calories to what you burn. Set a new goal when you're ready.")],
                       button: String(localized: "Set a new goal"), isMain: false, action: actions.editProfile)
        }
    }

    // MARK: Moments

    /// What a tick's wait starts over on.
    private struct Stamp: Equatable {
        var steps: Set<String>
        var canPlay: Bool
    }

    private struct Finish: Equatable {
        var isWhole: Bool
        var routine: DayRoutine
        var day: String
    }

    /// A moment may play now: the app active, the line in view and Today on
    /// screen with nothing over it.
    private var mayCelebrate: Bool {
        scenePhase == .active && lineInView && isShown && !todaySheetUp
            && primaryAction?.request == nil && primaryAction?.showsMyMeals != true && paywall?.reason == nil
    }

    /// Ticked by hand on the line, at once.
    private func tick(_ task: DayTask) {
        let day = DailyStore.tickDay(at: metrics.now)
        let isOn = !daily.isTicked(task, on: day)
        if isOn {
            stamps.show(entry: "\(task.id)/\(DayKey.make(day))")
            stamped.insert(task.id)
            haptics += 1
            moments?.played()
        } else {
            stamped.remove(task.id)
        }
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) { daily.setTicked(task, isOn, on: day) }
        // Its block closes under VoiceOver's focus.
        AccessibilityNotification.Announcement(L10n.labelList([
            daily.routine.title(of: task) ?? "",
            isOn ? String(localized: "today.state.done", defaultValue: "Done", comment: "Today's workout state: finished (not the Done button)")
                : TodayWords.notDone
        ])).post()
    }

    /// About as long after the line is seen as a sheet takes to go down,
    /// what was done since is ticked, with one success haptic. When that
    /// brings in the day's third main meal, the three ticks pop one after
    /// another a beat later, once a waking day, and the day counts toward
    /// the rating ask (`ReviewPrompt.allMealsLogged`).
    private func stamp(_ actual: TodaySteps, held: Set<String>, day: String, waking: WakingDay) async {
        guard mayCelebrate, !held.isEmpty else { return }
        do { try await Task.sleep(for: moments?.wait(0.45) ?? .milliseconds(450)) } catch { return }
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.5)) {
            stamped.formUnion(held)
            stamps.show(actual.steps, on: day)
        }
        haptics += 1
        moments?.played()
        let meals = Set(actual.steps.filter(\.isDone).map(\.id))
        guard held.contains(where: { $0.hasPrefix("meal.") }),
              MealSlot.main.allSatisfy({ meals.contains(DayTask.meal($0).id) }),
              SuccessMoments.claim(.meals, on: waking.midnight) else { return }
        ReviewPrompt.allMealsLogged(on: waking.midnight, request: requestReview)
        // Not this task's own sleep: the ticks just shown restart it.
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            mealsPop += 1
        }
    }

    private func finish(_ day: Date) async {
        guard finishDue, mayCelebrate else { return }
        do { try await Task.sleep(for: moments?.wait(0.5) ?? .milliseconds(500)) } catch { return }
        finishDue = false
        guard SuccessMoments.claim(.wholeDay, on: day) else { return }
        finishPop += 1
        haptics += 1
        moments?.played()
    }

    #if DEBUG
    /// `-motion.demo stamp|meals3` (2026-11-29): the last logged meal ticks
    /// again, or the three pop, once after launch, for screenshots.
    private func runDemo(_ steps: TodaySteps) async {
        if MotionDemo.take(.stamp) {
            try? await Task.sleep(for: .milliseconds(1_200))
            guard let meal = steps.steps.last(where: { $0.isDone && $0.id.hasPrefix("meal.") }) else { return }
            stamped.insert(meal.id)
            haptics += 1
        } else if MotionDemo.take(.meals3) {
            try? await Task.sleep(for: .milliseconds(1_200))
            mealsPop += 1
            haptics += 1
        }
    }
    #endif
}

// MARK: - Header

/// The day's name, the days in a row and the chat.
private struct HomeHeader: View {
    let streak: Int
    let askCoach: (() -> Void)?

    @Environment(\.dsLayout) private var layout

    var body: some View {
        // The words give way, never the title.
        ViewThatFits(in: .horizontal) {
            row(words: layout.isRegular, ask: true)
            row(words: false, ask: true)
            row(words: false, ask: false)
        }
        .padding(.leading, layout.value(4, 2))
        .padding(.top, layout.value(8, 20))
        .padding(.bottom, layout.value(8, 16))
    }

    private func row(words: Bool, ask: Bool) -> some View {
        HStack(spacing: layout.value(12, 18)) {
            Text(String(localized: "Today"))
                .font(.ui(layout.value(28, 34), .semibold))
                .trackingEm(-0.025, size: layout.value(28, 34))
                .foregroundStyle(DS.silver)
                .fixedSize()
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if streak > 1 {
                HStack(spacing: 4) {
                    StyledSymbol(name: "flame.fill", size: layout.value(14, 16))
                    Text(verbatim: words ? TodayWords.daysInARow(streak) : streak.formatted())
                        .font(.ui(layout.value(15, 16), .semibold))
                        .monospacedDigit()
                }
                .foregroundStyle(DS.silver)
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "\(streak) days in a row, all done", comment: "VoiceOver: the streak of finished days"))
            }
            if let askCoach { askButton(words: ask, action: askCoach) }
        }
        .frame(minHeight: 44)
    }

    private func askButton(words: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: layout.value(14, 16), weight: .semibold))
                if words {
                    Text("Ask MUSQ", comment: "Today: opens the coach chat; MUSQ is the app's name")
                        .font(.ui(layout.value(14.5, 16), .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(DS.silver)
            .padding(.horizontal, words ? layout.value(14, 18) : 0)
            .frame(width: words ? nil : layout.value(36, 42), height: layout.value(36, 42))
            .background(Capsule().fill(layout.isRegular ? DS.surfaceRaised : ProgressTone.glass))
            .overlay(Capsule().strokeBorder(ProgressTone.hairline, lineWidth: 1))
            .fixedSize()
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .accessibilityLabel(String(localized: "Ask MUSQ about your training"))
        .accessibilityHint(String(localized: "Opens the coach chat"))
    }
}

// MARK: - A notice

private struct HomeNotice: View {
    let symbol: String
    var tint: Color = DS.silver
    let title: String
    let lines: [String]
    /// Only the title until it's tapped.
    var folds = false
    var button: String? = nil
    var isMain = true
    var action: (() -> Void)? = nil

    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if folds {
                Button {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { isOpen.toggle() }
                } label: {
                    head.contentShape(Rectangle())
                }
                .buttonStyle(ProgressPress())
                .accessibilityValue(isOpen ? String(localized: "Expanded") : String(localized: "Collapsed"))
                .accessibilityAddTraits(.isHeader)
            } else {
                head.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            }
            if !folds || isOpen {
                ForEach(lines, id: \.self) { line in
                    Text(verbatim: line)
                        .goalFont(layout.value(14, 15))
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let button, let action {
                Button(action: action) {
                    Text(verbatim: button)
                        .goalFont(15, .semibold)
                        .foregroundStyle(isMain ? DS.ink : DS.silver)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(isMain ? AnyShapeStyle(DS.silver) : AnyShapeStyle(ProgressTone.track)))
                        .contentShape(Capsule())
                }
                .buttonStyle(ProgressPress())
                .padding(.top, 2)
            }
        }
        .padding(layout.value(16, 20))
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .progressCard(radius: layout.value(22, 24))
    }

    private var head: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(verbatim: title)
                .goalFont(layout.value(16, 18), .semibold)
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if folds {
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ProgressTone.text3)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - Weight

/// The weight and what's left to the target. Slim on iPhone, with the way
/// done as a bar, orange until the target; on an iPad on its side it fills
/// the column under the numbers with the trend.
private struct HomeWeightCard: View {
    let weight: ProgressWeight
    let plan: NutritionPlan?
    let fills: Bool
    let open: () -> Void
    let log: () -> Void

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: weight.state == .none ? log : open) {
            Group {
                if layout.isRegular { large } else { slim }
            }
            .frame(minWidth: 0, maxWidth: .infinity, maxHeight: fills ? .infinity : nil, alignment: .topLeading)
            .progressCard(radius: layout.value(22, 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: layout.value(22, 24))
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(ProgressNames.weight)
        .accessibilityValue(spoken)
        .accessibilityHint(weight.state == .none ? String(localized: "Log weight") : "")
    }

    private var unit: WeightUnit { store.unit }

    private var figure: some View {
        let number: CGFloat = layout.value(22, 32) * typeSize.goalScale, small: CGFloat = layout.value(14, 18) * typeSize.goalScale
        return (weight.kg.map { ProgressFigure(unit.bodyWeight($0)) } ?? ProgressFigure("–", small: ""))
            .text(size: number, small: small)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var slim: some View {
        VStack(spacing: 13) {
            HStack(spacing: 12) {
                StyledSymbol(name: "scalemass.fill", size: 22)
                    .foregroundStyle(DS.silver)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    figure
                    note
                }
                Spacer(minLength: 6)
                goal
            }
            if let share { GoalBar(share: share, height: 8) }
        }
        .padding(.horizontal, 16)
        .padding(.top, 15)
        .padding(.bottom, 16)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(verbatim: ProgressNames.weight)
                    .goalFont(16, .semibold)
                    .foregroundStyle(ProgressTone.text2)
                Spacer(minLength: 4)
                ProgressChevron(size: 14)
            }
            HStack(alignment: .bottom, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    figure
                    note
                }
                Spacer(minLength: 6)
                goal
            }
            .padding(.top, 8)
            let points = weight.points(unit)
            if points.count > 1 {
                ProgressTrendLine(points: points, look: .tile, minimumSpan: unit.fromKilograms(2), draws: true)
                    .frame(maxWidth: .infinity, minHeight: 96, maxHeight: fills ? .infinity : 130)
                    .padding(.top, 14)
            } else if let share {
                GoalBar(share: share, height: 10).padding(.top, 16)
            }
        }
        .padding(22)
    }

    /// Under the number: what it is, then what's left, or how it stands.
    @ViewBuilder
    private var note: some View {
        if weight.isReached {
            HStack(spacing: 4) {
                ProgressMark(kind: .reached, size: layout.value(13, 15) * typeSize.goalScale)
                noteText(ProgressWords.goalReached)
            }
        } else if let left = weight.toGo.map({ TodayWords.left(unit.bodyWeight($0)) }) {
            noteText(left)
        } else if weight.average != nil {
            noteText(String(localized: "7-day average", comment: "Under the weight trend"))
        } else {
            noteText(weight.status.text)
        }
    }

    private func noteText(_ text: String) -> some View {
        Text(verbatim: text)
            .goalFont(layout.value(13, 15), .medium, digits: true)
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
    }

    @ViewBuilder
    private var goal: some View {
        if let target = weight.target {
            VStack(alignment: .trailing, spacing: 3) {
                Text(verbatim: String(localized: "Goal \(unit.bodyWeight(target))"))
                    .goalFont(layout.value(15, 16.5), .semibold, digits: true)
                    .foregroundStyle(DS.silver)
                if !weight.isReached, let date = plan?.targetDate() {
                    Text(verbatim: Self.around(date))
                        .goalFont(layout.value(13, 15), .medium)
                        .foregroundStyle(ProgressTone.text2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
    }

    /// "around 18 Feb", with the year once it isn't this one's.
    private static func around(_ date: Date) -> String {
        let months = Calendar.current.dateComponents([.month], from: Date(), to: date).month ?? 0
        let day = months >= 10 ? date.formatted(.dateTime.month(.abbreviated).year()) : date.formatted(.dateTime.day().month(.abbreviated))
        return String(localized: "around \(day)", comment: "Today, under the goal weight: about when the plan gets there, 'around 18 Feb'")
    }

    /// How much of the way to the target is done, from the heaviest weigh-in
    /// of the last year (the lightest, for a member gaining).
    private var share: Double? {
        guard let target = weight.target, let kg = weight.kg, weight.state != .none, let plan else { return nil }
        if weight.isReached { return 1 }
        let year = Calendar.current.startOfDay(-365, from: Date())
        let kilograms = daily.weights.filter { $0.date >= year }.map(\.kg)
        guard let start = plan.effectiveGoal == .buildMuscle ? kilograms.min() : kilograms.max() else { return nil }
        let way = start - target
        guard abs(way) >= 0.5, (way > 0) == (plan.effectiveGoal != .buildMuscle) else { return nil }
        return min(max((start - kg) / way, 0), 1)
    }

    private var spoken: String {
        var parts = [weight.kg.map(unit.bodyWeight), weight.average == nil ? nil : String(localized: "7-day average", comment: "Under the weight trend")]
        if weight.isReached { parts.append(ProgressWords.goalReached) }
        if let toGo = weight.toGo { parts.append(TodayWords.left(unit.bodyWeight(toGo))) }
        if let target = weight.target { parts.append(String(localized: "Goal \(unit.bodyWeight(target))")) }
        if weight.target == nil || weight.state == .none { parts.append(weight.status.text) }
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Offers

/// One invitation at a time under the page, and after a "no" none until the
/// next day.
private struct HomeOffers: View {
    let metrics: TodayMetrics
    let actions: TodayActions

    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(Purchases.self) private var purchases
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("today.goalInvite.dismissed") private var goalClosed = false
    @AppStorage("today.healthInvite.dismissed") private var healthClosed = false
    @AppStorage("today.reminderOffer.dismissed") private var remindersClosed = false
    @AppStorage(LiveActivitySettings.todayKey) private var lockScreenOn = false
    @AppStorage(LiveActivitySettings.suggestionDismissedKey) private var lockScreenClosed = false
    @AppStorage("today.foundations.hidden") private var foundationsClosed = false
    /// The day an offer was closed or taken.
    @AppStorage("today.offer.answered") private var answered = ""

    private enum Offer { case goalPhoto, health, reminders, lockScreen, foundations }

    private var offer: Offer? {
        guard answered != DayKey.make(metrics.now), !metrics.needsPlan else { return nil }
        if metrics.offersGoal && !goalClosed { return .goalPhoto }
        // The steps at the top ask for Health themselves.
        if metrics.healthAccess == .notAsked && !healthClosed && !daily.routine.rings.contains(.steps) { return .health }
        if daily.routine.rings.contains(.water) && !metrics.waterReminderOn && !metrics.limitsFluids && !remindersClosed { return .reminders }
        if !lockScreenOn && !lockScreenClosed && LiveActivitySettings.isSupportedDevice && LiveActivitySettings.areActivitiesEnabled {
            return .lockScreen
        }
        if !foundationsClosed && !FoundationsProgress.shared.badgeEarned && !Foundations.lessons.isEmpty { return .foundations }
        return nil
    }

    var body: some View {
        if let offer {
            Group {
                switch offer {
                case .goalPhoto:
                    HomeOffer(title: GoalInviteContent.title,
                              line: !purchases.isPremium && AIService.shared.freeGoalPhotoUsed != true ? GoalInviteContent.freeLine : nil,
                              open: actions.openGoal, close: { answer { goalClosed = true } }) {
                        OfferSymbol(name: GoalInviteContent.symbol)
                    }
                case .health:
                    HomeOffer(title: String(localized: "Connect Apple Health"), open: { Task { await health.connect() } },
                              close: { answer { healthClosed = true } }) {
                        OfferSymbol(name: "heart.fill")
                    }
                case .reminders:
                    HomeOffer(title: String(localized: "Remind me to drink water", comment: "Today: a row that sets up water reminders"),
                              open: actions.reminders, close: { answer { remindersClosed = true } }) {
                        OfferSymbol(name: "bell.badge.fill")
                    }
                case .lockScreen:
                    HomeOffer(title: String(localized: "Your day on the Lock Screen", comment: "Today: suggestion card title for the Today Live Activity"),
                              button: String(localized: "Turn on", comment: "Today: turns on the Today Live Activity"),
                              open: {
                                  answer {
                                      lockScreenOn = true
                                      lockScreenClosed = true
                                  }
                                  LiveActivityManager.shared.todaySettingChanged()
                              }, close: { answer { lockScreenClosed = true } }) {
                        OfferIsland()
                    }
                case .foundations:
                    let progress = FoundationsProgress.shared
                    HomeOffer(title: FT("Learn the ten base moves"),
                              line: String.localizedStringWithFormat(FT("%d min · %d/%d lessons"), Foundations.minutes(progress.secondsLeft),
                                                                     progress.freeDone, progress.freeTotal),
                              open: actions.openFoundations, close: { answer { foundationsClosed = true } }) {
                        FoundationsThumb(id: (progress.next ?? Foundations.freeLessons.first)?.id ?? "squat", side: 52, radius: 14)
                    }
                }
            }
            .transition(.opacity)
        }
    }

    private func answer(_ change: () -> Void) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) {
            answered = DayKey.make(metrics.now)
            change()
        }
    }
}

private struct HomeOffer<Picture: View>: View {
    let title: String
    var line: String? = nil
    /// In place of the line, where a tap does it at once.
    var button: String? = nil
    let open: () -> Void
    let close: () -> Void
    @ViewBuilder let picture: Picture

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 0) {
            Button(action: open) {
                HStack(spacing: 13) {
                    picture.accessibilityHidden(true)
                    if let button {
                        // Under the words where a long one beside it would
                        // be cut ("Sperrbildschirm").
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 10) {
                                words.frame(minWidth: 0, idealWidth: 112 * typeSize.goalScale, maxWidth: .infinity, alignment: .leading)
                                pill(button)
                            }
                            VStack(alignment: .leading, spacing: 9) {
                                words
                                pill(button)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        words.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            Button(action: close) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ProgressTone.text3)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            .accessibilityLabel(String(localized: "Don't show again", comment: "Closes a Today note for good"))
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 12)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .progressCard(radius: layout.value(22, 24))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title)
                .goalFont(16, .semibold)
                .foregroundStyle(DS.silver)
                .lineLimit(typeSize.isAccessibilitySize ? 4 : 2)
                .minimumScaleFactor(0.85)
            if let line {
                Text(verbatim: line)
                    .goalFont(13, .medium, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(2)
            }
        }
        .multilineTextAlignment(.leading)
    }

    private func pill(_ title: String) -> some View {
        Text(verbatim: title)
            .goalFont(14, .semibold)
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            .padding(.horizontal, 13)
            .frame(minHeight: 34)
            .background(Capsule().fill(ProgressTone.track))
            .fixedSize()
    }
}

private struct OfferSymbol: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(DS.silver)
            .frame(width: 52, height: 52)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(ProgressTone.track))
    }
}

/// The Dynamic Island, with the day's ring in it.
private struct OfferIsland: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(ProgressTone.track)
            Capsule().fill(.black).frame(width: 40, height: 17)
            Circle().trim(from: 0, to: 0.62)
                .stroke(ProgressTone.missed, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 9, height: 9)
                .offset(x: 11)
        }
        .frame(width: 52, height: 52)
    }
}
