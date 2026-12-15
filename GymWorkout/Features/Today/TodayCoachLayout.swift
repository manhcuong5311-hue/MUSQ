//
//  TodayCoachLayout.swift
//  GymWorkout
//
//  Candidate C for the Today tab (2026-11-21), the owner's default: the
//  coach says one thing in its own voice, today's session is drawn on the
//  body right under it, one raised "Your day" panel ticks off water, the
//  weigh-in and the workout (with steps and last night's sleep from Apple
//  Health under them, outside the tally), and the plan and the weight trend
//  sit quietly on the ground below, each led by one number. Three tiers:
//  studio poster, raised panel, open sections. 2026-11-22: Balance's card
//  under the panel, the quick log's "Log" in the panel's header, and the
//  water row opens the water log (custom amount, today's glasses).
//  2026-11-28: with Balance's Rings look (the default) that card is the
//  Overview card instead (`TodayPillarRings`): three rings that open their
//  pillar's page, and one coach line about the weakest.
//

import StoreKit
import SwiftUI

/// Today, the one layout since 2026-11-27 (the owner kept a single new one):
/// the hello and the coach's verdict, the journey line toward the goal (a
/// tap on a day lists what's left), Ask MUSQ for every tier, the notes, and
/// then the day's content folded into compact cards that open on a tap —
/// food (to the Food page), the goal, the plan, the weight and Balance. The
/// quick logs ride in the dock above the tab bar (`TodayDock`); scheduling
/// lives in Train.
struct TodayCoachLayout: View {
    var metrics: TodayMetrics
    var plan: NutritionPlan?
    var actions: TodayActions
    /// Train · Eat · Sleep over 7 days; nil while its card is off Today.
    var balance: Balance? = nil
    var journey: Journey

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    /// For the Overview card's coach line (sleep comes from it); optional,
    /// as on Balance's card, so the layout still draws where it's left out.
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @AppStorage(TodayNotices.goalInviteKey) private var goalInviteDismissed = false
    /// The water-reminders offer closed for good (the Your day sheet still
    /// has the reminders).
    @AppStorage("today.reminderOffer.dismissed") private var reminderOfferDismissed = false

    /// Train, Eat and Sleep all green (65+): the mascot blushes, once a day.
    private var ringsGreen: Bool {
        guard let balance else { return false }
        return [balance.train, balance.eat, balance.sleep].allSatisfy { ($0.score ?? 0) >= 65 }
    }

    var body: some View {
        let hasNotices = metrics.needsPlan || !metrics.clearanceReasons.isEmpty || metrics.targetReached
            || TodayNotices.showsGoalInvite(metrics, dismissed: goalInviteDismissed)
        VStack(alignment: .leading, spacing: 0) {
            CoachHeader(metrics: metrics)
            JourneyLine(journey: journey, metrics: metrics, actions: actions)
                .padding(.top, 14)
            if CoachChat.isAvailable {
                // The mascot stands beside the bar (2026-12-01, `TodayMascot`).
                HStack(alignment: .bottom, spacing: 8) {
                    TodayMascot(metrics: metrics, ringsGreen: ringsGreen)
                    AskCoachBar(action: actions.askCoach)
                }
                .padding(.top, 12)
            }
            if hasNotices {
                VStack(spacing: 12) {
                    TodayNotices(metrics: metrics, actions: actions, showsTargetReached: true)
                }
                .padding(.top, 16)
            }
            // Once water reminders are set, this offer goes (owner).
            if !metrics.waterReminderOn && !metrics.limitsFluids && !reminderOfferDismissed {
                reminderOffer
                    .padding(.top, 12)
            }
            // Dynamic Island / Lock Screen: offered once (2026-11-28).
            TodayLiveActivityCard()
            // The free Foundations course, until it's watched or closed
            // (2026-12-15).
            FoundationsTodayCard()
            VStack(spacing: 10) {
                // Today's steps first (2026-11-30, the owner's mockup A):
                // the big ring, or Apple Health's slim invite in its place.
                TodayStepsCard(metrics: metrics, actions: actions)
                TodayFoodCard(metrics: metrics, action: actions.openFood, logMeal: actions.logMeal)
                if let goal = metrics.goal, let photo = metrics.goalPhoto {
                    GoalTodayCard(progress: goal, photo: photo, onOpen: actions.openGoal)
                }
                if let plan {
                    TodayFoldCard(key: "today.fold.plan", symbol: "flame.fill", tint: JourneyPalette.meals,
                                  title: String(localized: "Your plan", comment: "Today section"),
                                  value: String(localized: "\(Int(plan.calories).formatted()) kcal",
                                                comment: "The day's calorie target: 2,020 kcal")) {
                        PlanOpenSection(metrics: metrics, plan: plan, actions: actions, showsHead: false)
                    }
                }
                TodayFoldCard(key: "today.fold.weight", symbol: "scalemass.fill", tint: TodayTone.violet,
                              title: String(localized: "Weight", comment: "Today section"),
                              value: weightValue) {
                    WeightOpenSection(plan: plan, tone: TodayTone.violet, coachLine: true, actions: actions, showsHead: false)
                }
                if let balance {
                    // Rings (2026-11-28, the default look): the Overview
                    // card, each ring opening its pillar's page, no chips
                    // under its line (owner 2026-11-29: meals are logged
                    // from the Food card's tiles); the other looks stay
                    // Balance's own card.
                    if BalanceSettings.shared.style == .rings {
                        let input = BalanceBuilder.todayInputs(store: store, daily: daily, health: health, now: metrics.now)
                        TodayPillarRings(balance: balance,
                                         coachLine: input.flatMap { PillarPages.todayCoachLine(balance, input: $0) },
                                         onOpenPillar: actions.openPillar, onOpenBalance: actions.openBalance)
                    } else {
                        BalanceCard(balance: balance, onAction: actions.balanceAction, onOpen: actions.openBalance)
                    }
                }
            }
            .padding(.top, 16)
            TodayFootnote()
                .padding(.top, 20)
        }
    }

    /// "74.2 kg": the 7-day average, else the last weigh-in.
    private var weightValue: String? {
        guard let latest = daily.latestWeight else { return nil }
        return store.unit.bodyWeight(metrics.trend ?? latest.kg)
    }

    /// One small row while water reminders are off: a tap sets them up.
    private var reminderOffer: some View {
        HStack(spacing: 12) {
            Button(action: actions.reminders) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(TodayTone.water)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(TodayTone.water.opacity(0.14)))
                    Text("Remind me to drink water", comment: "Today: a row that sets up water reminders")
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.4))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                withAnimation(.easeOut(duration: 0.2)) { reminderOfferDismissed = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Don't show again", comment: "Closes a Today note for good"))
        }
        .padding(.leading, 12)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
    }
}

// MARK: - Compact cards

/// Food at a glance (2026-11-28, the owner's layout B of three): what's
/// eaten against the plan on a thin energy bar (a tap opens the Food page),
/// then the day's breakfast, lunch and dinner as tiles ready to log, and the
/// snacks the member adds under them. A tile shows what's logged in it, or
/// a share of the plan as a guide.
///
/// 2026-11-29, style B: the one thing it's time for — a meal's tile, or the
/// snack button — breathes, a little larger with the pink border, by the
/// member's own meal times (`MealSchedule.focus`, from when they wake and
/// sleep). The focus moves on by itself as the clock crosses a window's
/// edge, and the breathing stops while the card is off screen, under a
/// pushed page or a sheet, or the app isn't active. The tiles and snacks
/// show the waking day's meals (`WakingDay`), so a dinner logged after
/// midnight stays with its evening instead of ticking the next day's tile;
/// the energy line above stays the calendar day's, like the Food page.
///
/// 2026-11-29 (owner-approved motion, `MotionKit`): the Food page zooms out
/// of the header and back into it. A meal logged while the card is up (from
/// a tile's quick log, the dock, the tab bar's Log, the scan) stamps its
/// tile once the card is seen again: the check draws in and the tile pops
/// gently, 1.0 to 1.06 and back, with a success haptic, once per new meal
/// (meals already there when the card first appears never stamp). The stamp
/// that brings in the day's third main meal leads into the three tiles
/// popping one after another, with the haptic, once a day
/// (`SuccessMoments`). Nothing plays until most of the tiles' row is in
/// view, with nothing over Today and the app active (the breathing needs
/// only some of the card); the dock's water bounce waits for these moments
/// and follows them by a beat (`TodayMoments`). Reduce Motion keeps the
/// tiles still and the check whole, and the haptics stay.
///
/// 2026-11-30: each day the three tiles pop counts toward the rating ask,
/// which comes on the third such day once the pop has settled, within its
/// shared limits (`ReviewPrompt.allMealsLogged`).
struct TodayFoodCard: View {
    var metrics: TodayMetrics
    var action: () -> Void
    /// Opens the quick log on a meal of the day.
    var logMeal: (MealSlot) -> Void = { _ in }

    /// The card's place in Today's zoom: the Food page's tile is its header.
    static let zoomID = "today.food"

    @Environment(DailyStore.self) private var daily
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dsLayout) private var layout
    /// One of Today's sheets is up (`TodayView`); the root's scan or log
    /// sheet and the paywall are read from their own objects.
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?
    /// Today's success moments in turn: the card's go before the dock's
    /// water bounce (`TodayMoments`).
    @Environment(TodayMoments.self) private var moments: TodayMoments?
    /// The three meals' day counts toward the rating ask (`ReviewPrompt`).
    @Environment(\.requestReview) private var requestReview
    /// A snack opened to change or delete.
    @State private var editingMeal: MealEntry?
    /// Today scrolled to the card (any of it showing): enough to breathe.
    @State private var isOnScreen = true
    /// The three tiles themselves in view (most of their row), which a
    /// stamp or their pop waits for: the card's top edge peeking out, or
    /// only its snacks showing, isn't seeing the moment.
    @State private var tilesInView = true
    /// Today itself on screen: false under the Food page or a pillar's page.
    @State private var isShown = false
    /// The main meals the card has shown, so a meal logged since stamps its
    /// tile; nil until the card first appears.
    @State private var seenMeals: Set<UUID>?
    /// Meals logged since, not stamped yet.
    @State private var unstamped: Set<UUID> = []
    /// Tiles with such a meal, waiting for the card to be seen to stamp:
    /// their check isn't drawn yet.
    @State private var waitingStamps: Set<MealSlot> = []
    /// Bumped per tile as it stamps (its pop), and once a stamp for its
    /// success haptic.
    @State private var stamps: [MealSlot: Int] = [:]
    @State private var stampHaptics = 0
    /// The three tiles' pop when the day's main meals are all in, and its
    /// wait for the card to be seen.
    @State private var ripple = 0
    @State private var rippleWaiting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            // A tick at each minute moves the focus across a window's edge
            // while Today stays open.
            TimelineView(.everyMinute) { context in
                let now = clock(at: context.date)
                let focus = MealSchedule.shared.focus(at: now, meals: daily.meals)
                let day = MealSchedule.shared.wakingDay(containing: now)
                let meals = day.meals(daily.meals)
                VStack(alignment: .leading, spacing: 12) {
                    // Wider apart on iPad, where a tile is twice as wide and
                    // its breath grows twice as far.
                    HStack(spacing: layout.value(8, 16)) {
                        ForEach(MealSlot.main) { slot in
                            tile(slot, meals: meals.filter { $0.mealSlot == slot }, focused: focus == .meal(slot))
                        }
                    }
                    .onScrollVisibilityChange(threshold: 0.8) { tilesInView = $0 }
                    // A snack logged just after midnight counts on the
                    // calendar day too, where the energy line has it.
                    snacks(daily.meals.filter { meal in
                        meal.mealSlot == .snack
                            && (day.range.contains(meal.date) || Calendar.current.isDate(meal.date, inSameDayAs: now))
                    }, focused: focus == .snack)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surface)
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 12, y: 4))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
        .onScrollVisibilityChange(threshold: 0.05) { isOnScreen = $0 }
        .onAppear {
            isShown = true
            // What's logged as the card first appears is already seen.
            if seenMeals == nil { seenMeals = Set(tileMeals.values.joined()) }
        }
        .onDisappear {
            isShown = false
            moments?.foodQueued = false
        }
        .sheet(item: $editingMeal) { meal in
            MealEditSheet(meal: meal)
                .environment(daily)
        }
        // A meal logged under a sheet or a pushed page waits; its tile
        // stamps once the card is seen (`playStamps`).
        .onChange(of: tileMeals) { _, now in noteNewMeals(now) }
        .task(id: StampMoment(waiting: waitingStamps, ripple: rippleWaiting, canPlay: mayCelebrate)) {
            await playStamps()
        }
        // The dock's water bounce waits while a moment here is about to
        // play, and follows it by a beat (`TodayMoments`).
        .onChange(of: (!waitingStamps.isEmpty || rippleWaiting) && mayCelebrate, initial: true) { _, queued in
            moments?.foodQueued = queued
        }
        .sensoryFeedback(.success, trigger: stampHaptics)
        .sensoryFeedback(.success, trigger: ripple)
        #if DEBUG
        // `-motion.demo stamp|meals3` (2026-11-29): the last logged tile
        // (breakfast's with none) stamps, or the three tiles pop, once after
        // launch as soon as the card is in view, for screenshots
        // (`MotionDemo`). A stamp on a day with all three meals in leads
        // into their pop as a real one would, the first time that day.
        .task {
            if MotionDemo.take(.stamp) {
                let tiles = tileMeals
                waitingStamps.insert(MealSlot.main.last { !(tiles[$0] ?? []).isEmpty } ?? .breakfast)
            } else if MotionDemo.take(.meals3) {
                rippleWaiting = true
            }
        }
        #endif
    }

    // MARK: Stamps

    /// What the stamps' wait starts over on.
    private struct StampMoment: Equatable {
        var waiting: Set<MealSlot>
        var ripple: Bool
        var canPlay: Bool
    }

    /// A moment may play now: the app active, the tiles in view and Today
    /// on screen with nothing over it. Reduce Motion doesn't stop it (the
    /// haptic stays), it only keeps the tiles still.
    private var mayCelebrate: Bool {
        scenePhase == .active && tilesInView && isShown && !covered
    }

    /// The main meals in the tiles now, by tile: the waking day's, as the
    /// tiles show them.
    private var tileMeals: [MealSlot: [UUID]] {
        let day = MealSchedule.shared.wakingDay(containing: clock(at: Date()))
        var tiles: [MealSlot: [UUID]] = [:]
        for meal in day.meals(daily.meals) where MealSlot.main.contains(meal.mealSlot) {
            tiles[meal.mealSlot, default: []].append(meal.id)
        }
        return tiles
    }

    /// A tile with a meal the card hasn't seen waits to stamp. A meal taken
    /// back before its stamp (the quick log's Undo, a delete) takes the
    /// stamp with it, so a tile whose other meals stay doesn't stamp for it.
    private func noteNewMeals(_ now: [MealSlot: [UUID]]) {
        guard let seen = seenMeals else { return }
        let all = Set(now.values.joined())
        unstamped.formUnion(all.subtracting(seen))
        unstamped.formIntersection(all)
        waitingStamps = Set(MealSlot.main.filter { slot in
            (now[slot] ?? []).contains { unstamped.contains($0) }
        })
        seenMeals = seen.union(all)
    }

    /// A moment after the card is seen (about as long as a sheet takes to
    /// go down, and never within `TodayMoments.gap` of the dock's water
    /// bounce), the waiting tiles stamp: each check draws in as it stops
    /// waiting (`DrawnCheck`) and its tile pops, with one success haptic.
    /// The stamp that finds all three main meals in leads instead into the
    /// three tiles' pop, a beat later, once per waking day (the day the
    /// tiles show, so a dinner logged after midnight counts for its
    /// evening), which has the haptic.
    private func playStamps() async {
        guard mayCelebrate, !waitingStamps.isEmpty || rippleWaiting else { return }
        do { try await Task.sleep(for: moments?.wait(0.45) ?? .milliseconds(450)) } catch { return }
        guard !waitingStamps.isEmpty else {
            rippleWaiting = false
            ripple += 1
            moments?.played()
            return
        }
        let day = MealSchedule.shared.wakingDay(containing: clock(at: Date()))
        let tiles = tileMeals
        let allThree = MealSlot.main.allSatisfy { !(tiles[$0] ?? []).isEmpty }
        for slot in waitingStamps { stamps[slot, default: 0] += 1 }
        unstamped = []
        waitingStamps = []
        if allThree, SuccessMoments.claim(.meals, on: day.midnight) {
            // This wait starts over on it, for the pop's own beat.
            rippleWaiting = true
            // The day counts toward the rating ask, which comes once the
            // pop has settled, on the third such day and within its shared
            // limits (2026-11-30, `ReviewPrompt.allMealsLogged`).
            ReviewPrompt.allMealsLogged(on: day.midnight, request: requestReview)
        } else {
            stampHaptics += 1
            moments?.played()
        }
    }

    /// The focus may breathe now: motion allowed, the app active and the
    /// card in view, with no sheet over it. Otherwise it holds still (a
    /// steady, slightly larger tile with Reduce Motion), costing no frames.
    private var breathes: Bool {
        !reduceMotion && scenePhase == .active && isOnScreen && isShown && !covered
    }

    /// A sheet is up over Today: one of its own, the card's snack editor,
    /// the tab bar's scan or log, My meals' popup (a meal logged from it
    /// stamps its tile once it has closed, not under its dim with a second
    /// haptic, review 2026-11-29), or the paywall.
    private var covered: Bool {
        todaySheetUp || editingMeal != nil || primaryAction?.request != nil || primaryAction?.showsMyMeals == true
            || paywall?.reason != nil
    }

    /// The moment the focus and the tiles are worked out for (never earlier
    /// than the render's own time, in case the tick lags a return to the
    /// app).
    private func clock(at date: Date) -> Date {
        var now = max(date, metrics.now)
        #if DEBUG
        // `-meal.clock HH:MM`: that time today.
        if let pretend = MealSchedule.pretendClock(on: now) { now = pretend }
        #endif
        return now
    }

    /// The day's energy against the plan; opens the Food page.
    private var header: some View {
        let eaten = daily.eaten(on: metrics.now)
        let meals = daily.meals(on: metrics.now).count
        // The Food page opens out of the header and shrinks back into it
        // when a tap here opened it (2026-11-29, `MotionKit`).
        return ZoomButton(id: Self.zoomID, cornerRadius: 14, action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    StyledSymbol(name: "fork.knife", size: 15, weight: .bold)
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(FoodPalette.energyGradient))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Food", comment: "Today: the food card, opens the Food page")
                            .font(.ui(16, .semibold))
                            .foregroundStyle(DS.silver)
                        Text(meals == 0 ? String(localized: "No meals yet", comment: "Food card: nothing logged today")
                             : meals == 1 ? String(localized: "1 meal", comment: "Food card: meals logged today")
                             : String(localized: "\(meals) meals", comment: "Food card: meals logged today"))
                            .font(.ui(12.5, .medium))
                            .foregroundStyle(DS.silver.opacity(0.6))
                    }
                    Spacer(minLength: 8)
                    BigValue(value: eaten.kcal.formatted(),
                             unit: metrics.calories.map { "/ \($0.formatted()) kcal" } ?? String(localized: "kcal"),
                             size: 20)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.4))
                }
                if let target = metrics.calories {
                    FoodEnergyBar(value: Double(eaten.kcal) / Double(max(target, 1)), height: 8)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(String(localized: "Opens your food: energy, macros and meals", comment: "VoiceOver hint on Today's food card"))
    }

    /// A meal of the day: what's logged in it (`meals`, the waking day's;
    /// a tap adds more), or "Log" with the plan's share for it as a guide.
    /// `focused`: the meal it's time for, which breathes and says so to
    /// VoiceOver; a logged tile never does.
    private func tile(_ slot: MealSlot, meals: [MealEntry], focused: Bool) -> some View {
        let kcal = meals.reduce(0) { $0 + $1.kcal }
        let logged = !meals.isEmpty
        let isNow = focused && !logged
        let guide = metrics.calories.map { Int((Double($0) * slot.share / 5).rounded()) * 5 }
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button { logMeal(slot) } label: {
            VStack(spacing: 3) {
                StyledSymbol(name: slot.symbol, size: 16, weight: .bold)
                    .foregroundStyle(logged ? FoodPalette.energyStart
                                     : isNow ? FoodPalette.energyEnd : DS.silver.opacity(0.5))
                    .frame(height: 22)
                Text(slot.title)
                    .font(.ui(13.5, .semibold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if logged {
                    HStack(spacing: 3) {
                        Text("\(kcal.formatted()) kcal", comment: "Food card: what a logged meal of the day adds up to: 650 kcal")
                        // Drawn in as the tile stamps; whole otherwise.
                        DrawnCheck(size: 9.5, weight: .heavy, waiting: waitingStamps.contains(slot))
                    }
                    .font(.ui(12, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(FoodPalette.energyStart)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                } else {
                    Text("+ Log", comment: "Food card: a meal of the day not logged yet; a tap logs it")
                        .font(.ui(12.5, .semibold))
                        .foregroundStyle(isNow ? FoodPalette.energyEnd : DS.silver.opacity(0.6))
                    if let guide {
                        Text("~\(guide.formatted()) kcal", comment: "Food card: the plan's share for a meal, as a guide: ~505 kcal")
                            .font(.ui(10.5, .medium))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver.opacity(0.45))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 96)
            .background(shape.fill(logged ? FoodPalette.energyStart.opacity(0.10) : DS.silver.opacity(0.035)))
            .overlay(shape.strokeBorder(isNow ? FoodPalette.energyEnd.opacity(0.75)
                                        : logged ? FoodPalette.energyStart.opacity(0.3) : DS.silver.opacity(0.1),
                                        lineWidth: isNow ? 1.5 : 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        // A new meal's stamp, and the three tiles' pop one after another
        // once the day's main meals are all in (`playStamps`).
        .successPop(trigger: stamps[slot] ?? 0)
        .successPop(trigger: ripple, delay: Double(MealSlot.main.firstIndex(of: slot) ?? 0) * 0.08)
        .modifier(MealFocusBreathing(isFocused: isNow, moves: breathes))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(logged
            ? String(localized: "\(slot.title), \(kcal.formatted()) kcal logged", comment: "VoiceOver: a logged meal of the day: Lunch, 650 kcal logged")
            : String(localized: "\(slot.title), not logged yet", comment: "VoiceOver: a meal of the day not logged: Dinner, not logged yet"))
        // The breathing shows the meal it's time for; VoiceOver says it.
        .accessibilityValue(isNow ? String(localized: "Time for it now", comment: "VoiceOver: the meal it's time for on Today's food card, the tile that breathes") : "")
        .accessibilityHint(logged
            ? String(localized: "Adds more food to it", comment: "VoiceOver hint on a logged meal tile on Today")
            : String(localized: "Logs it", comment: "VoiceOver hint on a meal tile not logged yet on Today"))
        .accessibilityAddTraits(.isButton)
    }

    /// The day's snacks, each opening to change or delete, and the button
    /// that adds one, which breathes in a snack window (`focused`). The row
    /// scrolls to the button when it takes the focus, so a few logged
    /// snacks never push it out of sight, and clips at the card's padding
    /// with room around the chips for the breath.
    private func snacks(_ snacks: [MealEntry], focused: Bool) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(snacks) { meal in
                        Button { editingMeal = meal } label: {
                            HStack(spacing: 5) {
                                Text(meal.title.isEmpty ? String(localized: "Snack", comment: "Meal of the day: a snack between meals") : meal.title)
                                    .lineLimit(1)
                                    .frame(maxWidth: 140, alignment: .leading)
                                    .fixedSize(horizontal: true, vertical: false)
                                Text(meal.kcal.formatted())
                                    .monospacedDigit()
                                    .foregroundStyle(DS.silver.opacity(0.55))
                            }
                            .font(.ui(12.5, .semibold))
                            .foregroundStyle(DS.silver)
                            .padding(.horizontal, 11)
                            .frame(height: 32)
                            .background(Capsule().fill(DS.silver.opacity(0.06)))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(localized: "Snack, \(meal.title), \(meal.kcal.formatted()) kcal",
                                                   comment: "VoiceOver: a snack logged today: Snack, Yogurt, 120 kcal"))
                        .accessibilityHint(String(localized: "Opens it to change or delete", comment: "VoiceOver hint on a logged meal on Today"))
                    }
                    Button { logMeal(.snack) } label: {
                        Label(String(localized: "Snack", comment: "Food card: adds a snack"), systemImage: "plus")
                            .font(.ui(12.5, .semibold))
                            .foregroundStyle(focused ? FoodPalette.energyEnd : DS.silver.opacity(0.7))
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .overlay(Capsule().strokeBorder(focused ? FoodPalette.energyEnd.opacity(0.75) : DS.silver.opacity(0.25),
                                                            style: StrokeStyle(lineWidth: focused ? 1.5 : 1, dash: focused ? [] : [4, 3])))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .modifier(MealFocusBreathing(isFocused: focused, moves: breathes))
                    .accessibilityLabel(String(localized: "Add a snack", comment: "VoiceOver: the food card's snack button"))
                    .accessibilityValue(focused ? String(localized: "Snack time", comment: "VoiceOver: the food card's snack button while it breathes, in a snack window") : "")
                    .id(Self.addSnackID)
                }
            }
            // Clipped at the card's padding (the chips used to run over its
            // border), with 4 pt around the chips for the breath; the
            // negative padding keeps them lined up with the tiles.
            .contentMargins(.horizontal, 4, for: .scrollContent)
            .contentMargins(.vertical, 3, for: .scrollContent)
            .padding(.horizontal, -4)
            .padding(.vertical, -3)
            .onAppear {
                if focused { proxy.scrollTo(Self.addSnackID, anchor: .trailing) }
            }
            .onChange(of: focused) { _, now in
                if now { withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(Self.addSnackID, anchor: .trailing) } }
            }
        }
    }

    /// The snack button's place in its row, to scroll to.
    private static let addSnackID = "today.food.addSnack"
}

/// Style B, "breathing" (owner, 2026-11-29): the food card's one focus — a
/// meal's tile or the snack button — is a little larger and breathes
/// slowly, 1.02 to 1.07 and back about every 2.6 s, eased at both ends (a
/// sine), drawn above its neighbours so the larger size never covers a
/// border. The first breath eases in from the size it had (full size when
/// the focus arrives, the steady size when the card comes back into view);
/// while it may not move (Reduce Motion, off screen, under a pushed page or
/// a sheet, the app not active) it holds a steady 1.045 and asks for no
/// frames. Losing the focus eases it back to full size.
/// - The breath follows the clock, not its own start (owner 2026-11-29: the
///   tab bar's Log button breathes with the tile), so every focus on screen
///   is in step: the tile and the big button swell and settle together.
struct MealFocusBreathing: ViewModifier {
    var isFocused: Bool
    /// The focus may move now (`TodayFoodCard.breathes`).
    var moves: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the breathing began, and the size it began from.
    @State private var since = Date()
    @State private var from: CGFloat = 1

    /// The steady size, and how far a breath goes either side of it.
    static let rest: CGFloat = 1.045
    static let depth: CGFloat = 0.025
    /// One breath in and out, in seconds.
    static let period: TimeInterval = 2.6
    /// How long the first breath takes to reach its full depth.
    static let easeIn: TimeInterval = 0.8

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !(isFocused && moves))) { timeline in
            content.scaleEffect(scale(at: timeline.date))
        }
        .zIndex(isFocused ? 1 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: isFocused)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: moves)
        .onChange(of: isFocused) { _, focused in
            if focused { start(from: 1) }
        }
        .onChange(of: moves) { _, moving in
            if moving && isFocused { start(from: Self.rest) }
        }
    }

    private func start(from size: CGFloat) {
        since = Date()
        from = size
    }

    /// Full size without the focus, the steady size while still, else the
    /// breath at `date`, eased in from where it began (a smoothstep).
    private func scale(at date: Date) -> CGFloat {
        guard isFocused else { return 1 }
        guard moves else { return Self.rest }
        let elapsed = max(0, date.timeIntervalSince(since))
        // The phase of the clock itself, shared by every breathing focus.
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: Self.period) / Self.period
        let breath = Self.rest + Self.depth * CGFloat(sin(2 * Double.pi * phase))
        let x = CGFloat(min(1, elapsed / Self.easeIn))
        let ramp = x * x * (3 - 2 * x)
        return from + (breath - from) * ramp
    }
}

extension EnvironmentValues {
    /// True while one of Today's own sheets is up over it (`TodayView`): the
    /// food card's focus then holds still, asking for no frames (review,
    /// 2026-11-29).
    @Entry var todaySheetUp: Bool = false
}

/// A card that shows one line — its glyph, name and number — and opens on
/// a tap to the details under it. Open or closed is remembered.
struct TodayFoldCard<Content: View>: View {
    var symbol: String
    var tint: Color
    var title: String
    var value: String?
    @ViewBuilder var content: () -> Content

    @AppStorage private var open: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(key: String, symbol: String, tint: Color, title: String, value: String?,
         @ViewBuilder content: @escaping () -> Content) {
        _open = AppStorage(wrappedValue: false, key)
        self.symbol = symbol
        self.tint = tint
        self.title = title
        self.value = value
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) { open.toggle() }
            } label: {
                HStack(spacing: 12) {
                    StyledSymbol(name: symbol, size: 15, weight: .bold)
                        .foregroundStyle(tint)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(tint.opacity(0.15)))
                    Text(title)
                        .font(.ui(16, .semibold))
                        .foregroundStyle(DS.silver)
                    Spacer(minLength: 8)
                    if let value {
                        Text(value)
                            .font(.ui(16, .bold))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DS.silver.opacity(0.4))
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
                .padding(14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open ? String(localized: "Expanded", comment: "A folded Today card that is open")
                                     : String(localized: "Collapsed", comment: "A folded Today card that is closed"))
            .accessibilityHint(String(localized: "Shows or hides the details", comment: "VoiceOver hint on a folded Today card"))
            if open {
                content()
                    .padding(.horizontal, 14)
                    .padding(.bottom, 14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surface)
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 12, y: 4))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// The full "Your day" panel in a sheet, from the dock: water, weigh-in,
/// workout, steps and sleep, and the reminders.
struct TodayYourDaySheet: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                DayPanel(metrics: metrics, actions: actions)
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.vertical, 12)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
            }
            .background(DS.ink.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DS.ink)
    }
}

// MARK: - Coach

/// The coach's line for the day: a short verdict and one sentence of why,
/// from the same records Train uses. Group names stay as the app titles
/// them (no case changes in code), listed in the language's own way, and
/// no verb has to agree with a group's name.
struct CoachLine {
    var verdict: String
    var why: String

    init(metrics m: TodayMetrics) {
        let groups = m.posterGroups.map(\.title).formatted(.list(type: .and))
        switch m.state {
        case .inProgress:
            if m.allSetsIn {
                verdict = String(localized: "Every exercise is done.")
                why = String(localized: "Complete the workout in Train to log it.")
            } else {
                verdict = m.setsDone == 1 ? String(localized: "1 set in. Keep going.")
                    : String(localized: "\(m.setsDone) sets in. Keep going.", comment: "Coach, a workout under way")
                why = Self.setsLeftLine(m.setsLeft, next: m.nextExercise)
            }
        case .done:
            verdict = String(localized: "Workout done. Nice work.")
            let sets = TodayCount.sets(m.setsDone)
            // A workout in Apple Health covering the session replaces the
            // estimate with its own length and energy, and says where
            // they're from.
            if let minutes = m.sessionMinutesMeasured, let kcal = m.sessionKcalMeasured {
                why = String(localized: "\(sets) in \(minutes) min — \(kcal) kcal above rest, from Apple Health.",
                             comment: "Coach after a workout with a workout in Apple Health (its length and energy); the first value is a count of sets: 18 sets in 48 min — 210 kcal above rest, from Apple Health.")
            } else if let minutes = m.trainingMinutes, let kcal = m.trainingKcal {
                why = String(localized: "\(sets) in about \(minutes) min — \(kcal) kcal above rest (estimate).",
                             comment: "Coach after a workout; the first value is a count of sets: 18 sets in about 52 min — 140 kcal above rest (estimate).")
            } else {
                why = String(localized: "\(sets) today. Recovery starts now: water, protein and sleep.",
                             comment: "Coach after a workout; the value is a count of sets: 18 sets today.")
            }
        case .planned:
            verdict = String(localized: "Your workout's ready.")
            if let first = m.posterExercises.first?.exerciseName {
                why = String(localized: "\(TodayCount.exercises(m.posterExercises.count)), starting with \(first).",
                             comment: "Coach; the first value is a count of exercises: 6 exercises, starting with Barbell Bench Press.")
            } else {
                why = String(localized: "Open it in Train when you're ready.")
            }
        case .recommended:
            switch m.moment {
            case .firstWorkout:
                verdict = String(localized: "Let's log your first workout.")
                why = m.posterDayName.map {
                    String(localized: "Start with \($0): \(groups).", comment: "Coach: Start with Push day: Chest, Shoulders and Triceps.")
                } ?? String(localized: "Start with \(groups).", comment: "Coach: Start with Chest and Triceps.")
            case .comeback(let days):
                verdict = String(localized: "Welcome back.")
                why = String(localized: "It's been \(days) days. Ease in with \(m.posterDayName ?? groups).",
                             comment: "Coach after a break: It's been 6 days. Ease in with Push day.")
            default:
                // The planner also suggests groups that are only almost
                // recovered; say so rather than calling them ready.
                verdict = m.posterAllReady ? String(localized: "Ready to train.") : String(localized: "Good to train.")
                let state = m.posterAllReady
                    ? String(localized: "Recovered: \(groups).", comment: "Coach: Recovered: Chest, Shoulders and Triceps.")
                    : String(localized: "Mostly recovered: \(groups).", comment: "Coach: Mostly recovered: Chest, Back and Biceps.")
                why = [state, Self.lastTrainedLine(m.daysSinceTrained)].compactMap { $0 }.joined(separator: " ")
            }
        case .recovering:
            verdict = String(localized: "Recovery day.")
            // With Apple Health, the walk line carries today's steps.
            if let soonest = m.soonestReady {
                why = m.stepsSoFar.map {
                    String(localized: "\(soonest.group.title) will be ready in about \(soonest.hours) h. A walk still counts — \(HealthFormat.steps($0)) steps so far.",
                           comment: "Coach: Back will be ready in about 14 h. A walk still counts — 3,100 steps so far.")
                } ?? String(localized: "\(soonest.group.title) will be ready in about \(soonest.hours) h. A walk still counts.",
                            comment: "Coach: Back will be ready in about 14 h. A walk still counts.")
            } else {
                why = Self.walkLine(m.stepsSoFar) ?? String(localized: "A walk still counts.")
            }
        case .rest:
            verdict = String(localized: "Rest day.")
            if let next = m.recommendedDay {
                let nextGroups = next.groups.map(\.title).formatted(.list(type: .and))
                let day = TodayMetrics.dayName(next.name)
                why = m.stepsSoFar.map {
                    String(localized: "Next up: \(day) — \(nextGroups). A walk still counts — \(HealthFormat.steps($0)) steps so far.",
                           comment: "Coach on a rest day: Next up: Push day — Chest, Shoulders and Triceps. A walk still counts — 3,100 steps so far.")
                } ?? String(localized: "Next up: \(day) — \(nextGroups). A walk still counts.",
                            comment: "Coach on a rest day: Next up: Push day — Chest, Shoulders and Triceps. A walk still counts.")
            } else {
                why = Self.walkLine(m.stepsSoFar).map {
                    $0 + " " + String(localized: "You can train any day.", comment: "Coach on a rest day, after the steps")
                } ?? String(localized: "A walk still counts, and you can train any day.")
            }
        }
        if m.needsPlan {
            verdict = String(localized: "Let's finish your plan.")
            why = String(localized: "A few new questions turn your answers into calories, macros and safer exercise picks.")
        }
    }

    /// "6 sets left — Cable Fly is next.", with the singular for one.
    private static func setsLeftLine(_ left: Int, next: String?) -> String {
        if let next {
            return left == 1
                ? String(localized: "1 set left — \(next) is next.", comment: "Coach: 1 set left — Cable Fly is next.")
                : String(localized: "\(left) sets left — \(next) is next.", comment: "Coach: 6 sets left — Cable Fly is next.")
        }
        return left == 1 ? String(localized: "1 set left.") : String(localized: "\(left) sets left.", comment: "Coach: 6 sets left.")
    }

    /// "A walk still counts — 3,100 steps so far." once Apple Health has
    /// counted some today.
    private static func walkLine(_ steps: Int?) -> String? {
        steps.map {
            String(localized: "A walk still counts — \(HealthFormat.steps($0)) steps so far.",
                   comment: "Coach with today's steps from Apple Health: A walk still counts — 3,100 steps so far.")
        }
    }

    /// "Last trained 3 days ago." when one day covers every group.
    private static func lastTrainedLine(_ days: Int?) -> String? {
        guard let days, days > 0 else { return nil }
        return days == 1 ? String(localized: "Last trained yesterday.")
            : String(localized: "Last trained \(days) days ago.", comment: "Coach: Last trained 3 days ago.")
    }

    /// "Good afternoon, Sam"; Train's greetings, so the translations are shared.
    static func hello(hour: Int, name: String?) -> String {
        switch hour {
        case 5..<12:
            return name.map { String(localized: "Good morning, \($0)", comment: "Train greeting with the user's name") }
                ?? String(localized: "Good morning", comment: "Train greeting")
        case 12..<17:
            return name.map { String(localized: "Good afternoon, \($0)", comment: "Train greeting with the user's name") }
                ?? String(localized: "Good afternoon", comment: "Train greeting")
        case 17..<22:
            return name.map { String(localized: "Good evening, \($0)", comment: "Train greeting with the user's name") }
                ?? String(localized: "Good evening", comment: "Train greeting")
        default:
            return name.map { String(localized: "Still up, \($0)?", comment: "Train greeting late at night, with the user's name") }
                ?? String(localized: "Still up?", comment: "Train greeting late at night")
        }
    }
}

/// The hello and the date, the verdict in the coach's serif voice, and why.
private struct CoachHeader: View {
    var metrics: TodayMetrics

    /// `-TodayCoachSerif NO` shows the verdict in SF instead, for comparing.
    /// `bool(forKey:)` reads the launch argument's "NO"/"YES" strings.
    private var serif: Bool {
        UserDefaults.standard.object(forKey: "TodayCoachSerif") == nil || UserDefaults.standard.bool(forKey: "TodayCoachSerif")
    }

    var body: some View {
        let line = CoachLine(metrics: metrics)
        let hour = Calendar.current.component(.hour, from: metrics.now)
        // A long name doesn't fit beside the date; the hello then goes without it.
        let name = (metrics.name?.count ?? 0) <= 12 ? metrics.name : nil
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(CoachLine.hello(hour: hour, name: name))
                    .font(.ui(15, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 8)
                TodayEyebrow(text: metrics.now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                              size: 11)
            }
            Text(line.verdict)
                .font(serif ? .system(size: 27, weight: .semibold, design: .serif) : .ui(26, .bold))
                .tracking(-0.6)
                .lineSpacing(2)
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
                .accessibilityAddTraits(.isHeader)
            Text(line.why)
                .font(.ui(14))
                .lineSpacing(2)
                .foregroundStyle(DS.silver.opacity(0.62))
                .lineLimit(2)
                .padding(.top, 6)
        }
    }
}

// MARK: - Your day

/// Water, the weigh-in and the workout as one raised checklist, each with
/// its ring and its one-tap chips, then steps and last night's sleep from
/// Apple Health (shown, not counted: the tally stays water, weigh-in and
/// workout), and the water target and reminders folded into one row.
struct DayPanel: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(\.colorScheme) private var scheme
    /// "No data from Apple Health" closed for good.
    @AppStorage(TodayNotices.healthEmptyKey) private var healthEmptyDismissed = false

    private enum Habit { case water, weighIn }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Text("Your day", comment: "Today: the day's habits")
                    .font(.ui(20, .bold))
                    .tracking(-0.3)
                    .foregroundStyle(DS.silver)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                tally
                // The quick log's mic lives in Today's dock now (2026-11-27).
            }
            VStack(spacing: 0) {
                waterRow
                divider
                weighInRow
                divider
                workoutRow
                if metrics.showsSteps {
                    divider
                    stepsRow
                }
                if metrics.showsSleep {
                    divider
                    sleepRow
                } else {
                    divider
                    manualSleepRow
                }
                if metrics.healthEmpty && !healthEmptyDismissed {
                    divider
                    healthEmptyRow
                }
                divider
                remindersRow
            }
            .padding(.horizontal, 16)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(DS.surface)
                .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 16, y: 6))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
        }
    }

    private var divider: some View {
        Hairline(opacity: 0.07)
            .padding(.leading, 56)
    }

    // MARK: Tally

    /// What counts today: water; the workout on a training day with
    /// something recovered, or once sets are planned; and the weigh-in only
    /// while its reminder is on (the app says a few mornings a week, so a
    /// skipped one is never a miss).
    private var counted: [Bool] {
        var items: [Bool] = []
        if metrics.waterCounts { items.append(metrics.waterReached) }
        if metrics.workoutCounts { items.append(metrics.workoutDone) }
        if metrics.weighInCounts { items.append(metrics.weighedIn) }
        return items
    }

    private var tally: some View {
        let done = counted.filter { $0 }.count
        return Group {
            if counted.isEmpty {
                EmptyView()
            } else if done == counted.count {
                Label(String(localized: "All done", comment: "Beside “Your day”: every habit that counts today is done"),
                      systemImage: "checkmark")
            } else {
                Text("\(done) of \(counted.count) done", comment: "Today's habits: 1 of 3 done")
            }
        }
        .font(.ui(13.5, .semibold))
        .monospacedDigit()
        .foregroundStyle(DS.silver.opacity(0.65))
    }

    /// The next habit gets a NEXT tag; on a quiet day its chip is the page's
    /// one filled control.
    private var nextHabit: Habit? {
        if metrics.weighInDue { return .weighIn }
        // Never nudge water when the amount is the doctor's.
        if metrics.waterReached || !metrics.waterCounts { return nil }
        if let pace = metrics.waterPaceMl, Double(metrics.waterMl) < Double(pace) * 0.85 { return .water }
        return metrics.state.isQuiet ? .water : nil
    }

    private func fills(_ habit: Habit) -> Bool {
        nextHabit == habit && metrics.state.isQuiet && !metrics.needsPlan
    }

    // MARK: Rows

    /// The ring, name and amount open the water log (the bottle shelf, a
    /// custom amount, today's glasses); the chips add the default bottle and
    /// the next one on the shelf (2026-11-29). Each add's Undo is the tab's
    /// toast, the same on every layout.
    private var waterRow: some View {
        let litres = Double(metrics.waterMl) / 1_000
        return row(ring: RingGlyph(progress: Double(metrics.waterMl) / Double(max(metrics.waterTarget, 1)),
                                   color: TodayTone.water, symbol: "drop.fill",
                                   done: metrics.waterCounts && metrics.waterReached, dashed: !metrics.waterCounts),
                   title: String(localized: "Water", comment: "Today row"), isNext: nextHabit == .water,
                   open: { actions.quickLog(.water) }, openHint: TodayWaterText.opensLog) {
            BigValue(value: litres.formatted(.number.precision(.fractionLength(0...2))),
                     unit: TodayWaterText.litresUnit(target: metrics.waterCounts ? metrics.waterTarget : nil),
                     size: 20)
            if metrics.limitsFluids {
                Text("Ask your doctor how much to drink.")
                    .font(.ui(12.5))
                    .foregroundStyle(DS.silver.opacity(0.65))
            }
        } trailing: {
            HStack(spacing: 6) {
                ForEach(Array(metrics.quickBottles.enumerated()), id: \.element.id) { index, bottle in
                    QuickChip(title: "+\(bottle.ml)", filled: index == 0 && fills(.water)) { actions.addWater(bottle.ml) }
                        .accessibilityLabel(WaterShelfText.addSpoken(bottle))
                }
            }
        }
        .contextMenu {
            Button(TodayWaterText.custom, systemImage: "drop") { actions.quickLog(.water) }
            Button(String(localized: "Remove last glass"), systemImage: "arrow.uturn.backward") { actions.undoWater() }
            Button(String(localized: "Water target & reminders"), systemImage: "slider.horizontal.3") { actions.reminders() }
        }
    }

    private var weighInRow: some View {
        let unit = store.unit
        let latest = daily.latestWeight
        return row(ring: RingGlyph(progress: metrics.weighedIn ? 1 : 0, color: TodayTone.violet,
                                   symbol: "scalemass.fill", done: metrics.weighedIn),
                   title: String(localized: "Weigh-in", comment: "Today row"), isNext: nextHabit == .weighIn) {
            if metrics.weighedIn, let latest {
                let value = (unit.fromKilograms(latest.kg) * 10).rounded() / 10
                BigValue(value: value.formatted(.number.precision(.fractionLength(1))),
                         unit: Self.unitAndTime(unit, latest.date), size: 20)
            } else {
                Text(weighInDetail)
                    .font(.ui(14, .medium))
                    .foregroundStyle(DS.silver.opacity(0.65))
            }
        } trailing: {
            QuickChip(title: metrics.weighedIn ? String(localized: "Edit", comment: "Weigh-in row chip: changes today's weigh-in")
                                               : String(localized: "Log", comment: "Weigh-in row chip: logs today's weight"),
                      filled: fills(.weighIn), action: actions.logWeight)
        }
    }

    /// "kg · 7:05 AM" after today's weigh-in: its unit, and when it was logged.
    private static func unitAndTime(_ unit: WeightUnit, _ date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        switch unit {
        case .kg: return String(localized: "kg · \(time)", comment: "After today's weigh-in, 74.2: its unit and the time it was logged")
        case .lb: return String(localized: "lb · \(time)", comment: "After today's weigh-in, 163.6: its unit and the time it was logged")
        }
    }

    /// "Not today", with the reminder's time only while it is on and iOS
    /// lets it arrive.
    private var weighInDetail: String {
        guard metrics.weighInReminderOn else { return String(localized: "Not today", comment: "No weigh-in today") }
        guard !daily.notificationsDenied else { return String(localized: "Not yet", comment: "No weigh-in yet today") }
        let time = TodayView.time(daily.weighInReminder.hour, daily.weighInReminder.minute)
        return String(localized: "Not yet · reminder \(time)", comment: "Weigh-in row: Not yet · reminder 7:00")
    }

    private var workoutRow: some View {
        let rest = metrics.state == .rest
        let resting = rest || metrics.state == .recovering
        return Button(action: actions.openTrain) {
            row(ring: RingGlyph(progress: metrics.workoutProgress, color: TodayTone.workout,
                                symbol: rest ? "moon.zzz.fill" : metrics.state == .recovering ? "hourglass" : "dumbbell.fill",
                                done: metrics.workoutDone, dashed: resting && metrics.setsPlanned == 0),
                title: String(localized: "Workout", comment: "Today row"), isNext: false) {
                workoutValue
            } trailing: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.4))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var workoutValue: some View {
        switch metrics.state {
        case .rest:
            Text("Rest day", comment: "Workout row on a rest day")
                .font(.ui(14, .medium))
                .foregroundStyle(DS.silver.opacity(0.65))
        case .done:
            BigValue(value: String(localized: "today.state.done", defaultValue: "Done",
                                   comment: "Today's workout state: finished (not the Done button)"),
                     unit: "· \(TodayCount.sets(metrics.setsDone))", size: 20)
        case .planned, .inProgress:
            BigValue(value: "\(metrics.setsDone)", unit: "/ \(TodayCount.sets(metrics.setsPlanned))", size: 20)
        case .recommended, .recovering:
            Text(weekLine)
                .font(.ui(14, .medium))
                .monospacedDigit()
                .foregroundStyle(DS.silver.opacity(0.65))
        }
    }

    /// "2 of 4 this week", or the count alone without a schedule.
    private var weekLine: String {
        if metrics.weekPlanned == 0 { return TodayWeekStrip.summary(metrics) }
        return String(localized: "\(metrics.weekDone) of \(metrics.weekGoal) this week", comment: "Workout row: 2 of 4 this week")
    }

    // MARK: Apple Health

    /// Today's steps against the goal (Health's and any added by hand, which
    /// the line under says); opens the trends in Progress, or the walk log
    /// when every step today was added by hand.
    private var stepsRow: some View {
        Button(action: actions.openSteps(metrics)) {
            row(ring: RingGlyph(progress: metrics.stepsProgress, color: HealthTone.steps, symbol: "figure.walk",
                                done: metrics.stepsReached),
                title: String(localized: "Steps", comment: "Today row"), isNext: false) {
                BigValue(value: HealthFormat.steps(metrics.stepsToday ?? 0),
                         unit: "/ \(HealthFormat.steps(metrics.stepsGoal))", size: 20)
                if metrics.manualStepsToday > 0 {
                    Text(TodayHealthText.stepsCaption(metrics))
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } trailing: {
                chevron
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(TodayHealthText.stepsSpoken(metrics))
        .accessibilityHint(TodayHealthText.stepsHint(metrics))
    }

    /// Last night's sleep against the goal; ticked once it reaches the band
    /// (an hour under the goal or more).
    private var sleepRow: some View {
        Button(action: actions.openProgress) {
            row(ring: RingGlyph(progress: metrics.sleepProgress, color: HealthTone.sleep, symbol: "bed.double.fill",
                                done: metrics.sleepReached, dashed: metrics.lastNightMinutes == nil),
                title: String(localized: "Last night", comment: "Today row: last night's sleep"), isNext: false) {
                if let minutes = metrics.lastNightMinutes {
                    BigValue(value: HealthFormat.sleep(minutes: minutes),
                             unit: "/ \(HealthFormat.sleep(minutes: metrics.sleepGoalMinutes))", size: 20)
                } else {
                    Text("No sleep recorded", comment: "Sleep row: nothing in Apple Health for last night")
                        .font(.ui(14, .medium))
                        .foregroundStyle(DS.silver.opacity(0.65))
                }
            } trailing: {
                chevron
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(TodayHealthText.sleepSpoken(metrics))
        .accessibilityHint(TodayHealthText.opensProgress)
    }

    /// Without Apple Health's sleep: the night logged by hand from the dock,
    /// or a chip to log it.
    private var manualSleepRow: some View {
        let minutes = metrics.manualSleepMinutes
        return row(ring: RingGlyph(progress: Double(minutes ?? 0) / Double(max(metrics.sleepGoalMinutes, 1)),
                                   color: SleepLogSheet.tint, symbol: "bed.double.fill",
                                   done: (minutes ?? 0) >= metrics.sleepGoalMinutes - TodayMetrics.sleepBandMinutes,
                                   dashed: minutes == nil),
                   title: String(localized: "Last night", comment: "Today row: last night's sleep"), isNext: false,
                   open: actions.logSleep, openHint: String(localized: "Logs last night's sleep", comment: "VoiceOver hint on the sleep row")) {
            if let minutes {
                BigValue(value: HealthFormat.sleep(minutes: minutes),
                         unit: "/ \(HealthFormat.sleep(minutes: metrics.sleepGoalMinutes))", size: 20)
            } else {
                Text("Not logged", comment: "Sleep row: no night logged by hand")
                    .font(.ui(14, .medium))
                    .foregroundStyle(DS.silver.opacity(0.65))
            }
        } trailing: {
            QuickChip(title: minutes == nil ? String(localized: "Log", comment: "Sleep row chip: logs last night")
                                            : String(localized: "Edit", comment: "Sleep row chip: changes last night's log"),
                      action: actions.logSleep)
        }
    }

    /// Connected, but Health sent nothing: where to look, and the way there.
    /// Built like the other rows, but top-aligned with a close button at the
    /// top right, as the notes have: it puts the row away for good.
    private var healthEmptyRow: some View {
        HStack(alignment: .top, spacing: 14) {
            RingGlyph(progress: 0, color: HealthTone.steps, symbol: "heart.text.square", done: false, dashed: true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Apple Health", comment: "Today row")
                    .font(.ui(16, .semibold))
                    .foregroundStyle(DS.silver)
                Text(HealthCopy.noData)
                    .font(.ui(13))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
                QuickChip(title: String(localized: "Open the Health app")) { HealthCopy.openHealthApp() }
            }
            Spacer(minLength: 6)
            Button {
                withAnimation(.easeOut(duration: 0.2)) { healthEmptyDismissed = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.55))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // The 44-pt target reaches into the row's padding, not the text.
            .padding(.top, -10)
            .padding(.trailing, -10)
            .accessibilityLabel(String(localized: "Don't show again", comment: "Closes a Today note for good"))
        }
        .padding(.vertical, 12)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(DS.silver.opacity(0.4))
    }

    private var remindersRow: some View {
        Button(action: actions.reminders) {
            HStack(spacing: 14) {
                Image(systemName: metrics.waterReminderOn || metrics.weighInReminderOn ? "bell.fill" : "bell")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Water & reminders", comment: "Today row: the water target and the reminders")
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                    Text(remindersSummary)
                        .font(.ui(13))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.4))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// "Target 2.5 L · every 2 h · weigh-in 7:00", reminders off, or iOS has
    /// them off.
    private var remindersSummary: String {
        let target = String(localized: "Target \(DailyStore.litres(metrics.waterTarget))", comment: "Water target: Target 2.5 L")
        var parts = [target]
        if daily.notificationsDenied && (metrics.waterReminderOn || metrics.weighInReminderOn) {
            parts.append(String(localized: "Off in iOS Settings"))
            return parts.joined(separator: " · ")
        }
        if metrics.waterReminderOn {
            parts.append(String(localized: "Water every \(daily.waterReminder.everyHours) h", comment: "Reminders summary"))
        }
        if metrics.weighInReminderOn {
            parts.append(String(localized: "Weigh-in \(TodayView.time(daily.weighInReminder.hour, daily.weighInReminder.minute))",
                                comment: "Reminders summary: Weigh-in 7:00"))
        }
        if parts.count == 1 { parts.append(String(localized: "Reminders off")) }
        return parts.joined(separator: " · ")
    }

    /// `open`: the ring, name and value become one button (the trailing
    /// controls stay their own), with `openHint` for VoiceOver.
    private func row<Ring: View, Value: View, Trailing: View>(
        ring: Ring, title: String, isNext: Bool, open: (() -> Void)? = nil, openHint: String = "",
        @ViewBuilder value: () -> Value, @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        let leading = HStack(spacing: 14) {
            ring
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.ui(16, .semibold))
                        .foregroundStyle(DS.silver)
                    if isNext {
                        Text("Next", comment: "Tag on the habit to do next")
                            .font(.mono(9.5, .semibold))
                            .trackingEm(0.08, size: 9.5)
                            .textCase(.uppercase)
                            .foregroundStyle(DS.silver.opacity(0.85))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .overlay(Capsule().strokeBorder(DS.silver.opacity(0.35), lineWidth: 1))
                    }
                }
                value()
            }
            Spacer(minLength: 6)
        }
        return HStack(spacing: 14) {
            if let open {
                Button(action: open) {
                    leading.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(openHint)
            } else {
                leading
            }
            trailing()
        }
        .padding(.vertical, 12)
    }
}

// MARK: - Open sections

/// The plan's daily target, led by one number, with its macro split.
struct PlanOpenSection: View {
    var metrics: TodayMetrics
    var plan: NutritionPlan
    var actions: TodayActions
    var macroColors: (Color, Color, Color) = (DS.activation, DS.activationSoft, DS.silver.opacity(0.35))
    /// False inside Today's folded card, which carries the title (and the
    /// notes carry a reached target).
    var showsHead = true

    @Environment(WorkoutStore.self) private var store

    var body: some View {
        let protein = Int(plan.protein), fat = Int(plan.fat), carbs = Int(plan.carbs)
        let shares = TodayMacroBar.shares(protein: protein, fat: fat, carbs: carbs)
        VStack(alignment: .leading, spacing: 0) {
            if showsHead {
                TodaySectionHead(title: String(localized: "Your plan", comment: "Today section"),
                                 link: String(localized: "How it's calculated"), action: actions.showPlan)
            }
            if showsHead && metrics.targetReached {
                reachedNote
                    .padding(.top, 8)
                    .padding(.bottom, 16)
            }
            TodayEyebrow(text: String(localized: "Daily target"), size: 11)
                .padding(.top, 6)
            HStack(alignment: .firstTextBaseline) {
                BigValue(value: Int(plan.calories).formatted(),
                         unit: String(localized: "kcal", comment: "Unit after the day's calorie target: 2,020 kcal"),
                         size: 28, weight: .semibold)
                Spacer(minLength: 8)
                Text(plan.effectiveGoal.title)
                    .font(.mono(10, .semibold))
                    .trackingEm(0.08, size: 10)
                    .textCase(.uppercase)
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(Capsule().strokeBorder(DS.silver.opacity(0.2), lineWidth: 1))
            }
            .padding(.top, 4)
            if metrics.belowFloor {
                Text("No deficit for now: what you burn is already under the floor. Talk to a doctor or dietitian before eating less.")
                    .font(.ui(14, .medium))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            } else if let goal = TodayView.goalLine(plan, unit: store.unit) {
                Text(goal)
                    .font(.ui(14, .medium))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .padding(.top, 4)
            }
            if metrics.showsEnergyNote {
                TodayEnergyNote(metrics: metrics)
                    .padding(.top, 10)
            }
            TodayMacroBar(protein: protein, fat: fat, carbs: carbs, colors: macroColors)
                .padding(.top, 16)
            HStack(alignment: .top, spacing: 12) {
                column(String(localized: "Protein", comment: "Macro"), protein, shares[0], macroColors.0)
                column(String(localized: "Fat", comment: "Macro"), fat, shares[1], macroColors.1)
                column(String(localized: "Carbs", comment: "Macro"), carbs, shares[2], macroColors.2)
            }
            .padding(.top, 14)
            if !showsHead {
                QuickChip(title: String(localized: "How it's calculated"), action: actions.showPlan)
                    .padding(.top, 10)
            }
        }
    }

    private func column(_ name: String, _ grams: Int, _ share: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: 8, height: 8)
                TodayEyebrow(text: name, size: 10.5)
            }
            BigValue(value: "\(grams)", unit: String(localized: "g", comment: "Grams, after a macro's daily amount: 148 g"),
                     size: 20, weight: .semibold)
            Text("\(share)% of kcal", comment: "A macro's share of calories: 29% of kcal")
                .font(.ui(12, .medium))
                .foregroundStyle(DS.silver.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var reachedNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "flag.checkered")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DS.silver.opacity(0.85))
            VStack(alignment: .leading, spacing: 6) {
                Text("You reached your target.")
                    .font(.system(size: 17, weight: .medium, design: .serif))
                    .foregroundStyle(DS.silver)
                Text("Your plan now matches your calories to what you burn. Set a new goal when you're ready.")
                    .font(.ui(13.5))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                QuickChip(title: String(localized: "Set a new goal"), action: actions.editProfile)
            }
        }
    }
}

/// The 7-day average, led by one number, its 30-day change and the trend.
struct WeightOpenSection: View {
    var plan: NutritionPlan?
    var tone: Color
    /// C adds a serif line about the direction.
    var coachLine: Bool
    var actions: TodayActions
    /// False inside Today's folded card, which carries the title.
    var showsHead = true

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily

    var body: some View {
        let unit = store.unit
        let now = Date()
        VStack(alignment: .leading, spacing: 0) {
            if showsHead {
                TodaySectionHead(title: String(localized: "Weight", comment: "Today section"),
                                 link: daily.weights.isEmpty ? nil : String(localized: "History"),
                                 action: actions.weightHistory)
            }
            if let latest = daily.latestWeight {
                let average = daily.trendWeight(at: now)
                TodayEyebrow(text: average != nil ? String(localized: "7-day average") : String(localized: "Last weigh-in"),
                             size: 11)
                    .padding(.top, 6)
                HStack(alignment: .firstTextBaseline) {
                    let shown = (unit.fromKilograms(average ?? latest.kg) * 10).rounded() / 10
                    BigValue(value: shown.formatted(.number.precision(.fractionLength(1))), unit: unit.symbol,
                             size: 28, weight: .semibold)
                    Spacer(minLength: 8)
                    if let change = daily.trendChange(days: 30) {
                        delta(change, unit: unit)
                    }
                }
                .padding(.top, 4)
                Text(lastLine(latest, unit: unit))
                    .font(.ui(13.5, .medium))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .padding(.top, 4)
                if coachLine, let line = directionLine {
                    Text(line)
                        .font(.system(size: 17, weight: .medium, design: .serif))
                        .foregroundStyle(DS.silver.opacity(0.9))
                        .padding(.top, 10)
                }
                if let trend = WeightTrend(daily: daily, plan: plan, unit: unit, now: now) {
                    WeightTrendChart(trend: trend, tone: tone, unit: unit)
                        .frame(height: 128)
                        .padding(.top, 14)
                        .contentShape(Rectangle())
                        .onTapGesture { actions.weightHistory() }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint(String(localized: "Opens your weigh-ins"))
                    if let target = trend.target, !trend.targetInRange {
                        // Off the chart: the arrow points to the side of the data it's on.
                        Text("Target \(unit.bodyWeight(unit.toKilograms(target))) \(target < trend.dataLow ? "↓" : "↑")",
                             comment: "A target off the chart: Target 64 kg ↓")
                            .font(.mono(9.5, .medium))
                            .textCase(.uppercase)
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.top, 4)
                    }
                } else {
                    Text("A few more weigh-ins start your trend line.")
                        .font(.ui(13.5))
                        .foregroundStyle(DS.silver.opacity(0.65))
                        .padding(.top, 10)
                }
                HStack(spacing: 8) {
                    QuickChip(title: String(localized: "Log weight"), action: actions.logWeight)
                    if !showsHead {
                        QuickChip(title: String(localized: "History"), action: actions.weightHistory)
                    }
                }
                .padding(.top, 8)
            } else {
                Text("Your trend starts with a weigh-in.")
                    .font(.system(size: 17, weight: .medium, design: .serif))
                    .foregroundStyle(DS.silver.opacity(0.9))
                    .padding(.top, 8)
                Text("Weigh in a few mornings a week. Your plan follows the 7-day average, so one salty dinner doesn't move your calories.")
                    .font(.ui(13.5))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                QuickChip(title: String(localized: "Log weight"), action: actions.logWeight)
                    .padding(.top, 6)
            }
        }
    }

    /// "↘ 0.8 kg · 30 days"; a change that rounds to nothing gets a flat arrow.
    private func delta(_ change: Double, unit: WeightUnit) -> some View {
        let shown = (unit.fromKilograms(abs(change)) * 10).rounded() / 10
        let symbol = shown == 0 ? "arrow.right" : change < 0 ? "arrow.down.right" : "arrow.up.right"
        return HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
            Text("\(unit.bodyWeight(abs(change))) · 30 days", comment: "Weight change: 0.8 kg · 30 days")
                .font(.ui(13, .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(DS.silver.opacity(0.85))
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Capsule().fill(DS.silver.opacity(0.07)))
        .accessibilityElement(children: .combine)
    }

    private func lastLine(_ latest: WeightEntry, unit: WeightUnit) -> String {
        let when = Calendar.current.isDateInToday(latest.date)
            ? String(localized: "today", comment: "When the last weigh-in was: today")
            : latest.date.formatted(.relative(presentation: .named))
        return String(localized: "Last \(unit.bodyWeight(latest.kg)), \(when)", comment: "Last weigh-in: Last 74.2 kg, today")
    }

    /// "Trending down." for a loss goal going down, and so on, scaled to the
    /// size of the change; nothing for Stay fit, or without a month of data.
    private var directionLine: String? {
        guard let change = daily.trendChange(days: 30), let goal = plan?.effectiveGoal else { return nil }
        if abs(change) < 0.2 { return goal == .getFit ? nil : String(localized: "Holding steady.") }
        let small = abs(change) < 1
        switch goal {
        case .loseWeight:
            if change < 0 { return String(localized: "Trending down.") }
            return small ? String(localized: "Up a little this month.") : String(localized: "Up this month.")
        case .buildMuscle:
            if change > 0 { return String(localized: "Trending up.") }
            return small ? String(localized: "Down a little this month.") : String(localized: "Down this month.")
        default:
            return nil
        }
    }
}
