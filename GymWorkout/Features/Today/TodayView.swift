//
//  TodayView.swift
//  GymWorkout
//
//  Tab 1, "Today" (2026-11-21): what the tab's page asks for — the sheets,
//  the pushed Food and pillar pages, the toasts, and the plan kept on the
//  7-day average. The page itself is `TodayHome` since 2026-12-24: the week,
//  the numbers and the day's line of actions, in place of the dock and the
//  stack of cards. Balance's sheet moved to Progress (`BalanceDoor`), the
//  plan to the Food page.
//  2026-11-29: the Food page zooms out of the food ring that opened it and
//  back into it (`MotionKit`); the rings and the line play their success
//  moments in turn (`TodayMoments`).
//

import Combine
import SwiftUI

struct TodayView: View {
    @Binding var tab: AppTab

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    @Environment(\.dsLayout) private var layout

    @State private var showsWeightLog = false
    @State private var showsPlan = false
    @State private var editsProfile = false
    @State private var showsWeightHistory = false
    @State private var showsReminders = false
    /// The open chat, with the question to put in its field; an item, so
    /// the sheet gets the question it was opened with, never a stale one.
    @State private var chat: CoachQuestion?
    @State private var quickLogRequest: QuickLogRequest?
    /// The glass just added, for a few seconds' Undo on every layout.
    @State private var waterUndo: WaterUndo?
    /// The Goal page and the goal photo setup, from the goal card or the
    /// new-member invite.
    @State private var goalLauncher = GoalLauncher()
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Last night's sleep, logged by hand.
    @State private var showsSleepLog = false
    /// The day's list, open for adding, taking off and reordering.
    @State private var arranging: Arranging?
    @State private var showsFoundations = false
    /// The Food page, pushed from the food ring or a logged meal.
    @State private var showsFood = false
    /// A pillar's page (2026-11-28, "Sương núi"), pushed from the night's row.
    @State private var openPillar: BalancePillar?
    /// The stack's zoom (2026-11-29, `MotionKit`): the Food page opens out
    /// of the food ring and shrinks back into it.
    @Namespace private var zoomSpace
    /// The line's and the rings' success moments, played in turn
    /// (`TodayMoments`).
    @State private var moments = TodayMoments()
    /// Bumped at midnight and whenever the app comes back, so the tab moves
    /// to the new day even if nothing else changed.
    @State private var clock = 0
    @Environment(\.scenePhase) private var scenePhase

    @Environment(AppleHealth.self) private var health
    /// With Apple Health connected, the last 14 days' steps set the daily
    /// activity (see `MeasuredActivity`).
    private var plan: NutritionPlan? {
        store.profile.flatMap { NutritionPlan(profile: $0, measured: health.measuredActivity) }
    }
    /// The page a tap on steps or the weight opens Progress on, once (in
    /// memory only).
    @Environment(ProgressFocus.self) private var progressFocus: ProgressFocus?

    var body: some View {
        let _ = clock
        NavigationStack {
            ZStack {
                TodayHome(plan: plan, actions: actions)
                    .environment(\.todaySheetUp, sheetUp)
                // Water's Undo, for a few seconds after any glass, just above
                // the tab bar. The empty space above it lets touches through.
                VStack(spacing: 8) {
                    Spacer(minLength: 0)
                    if let undo = waterUndo {
                        WaterUndoToast(ml: undo.ml, onUndo: undoLastAdd)
                            .padding(.horizontal, 16)
                            .clearOfLogButton(rowWidth: 440, inset: 16)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.bottom, 12)
            }
            // The big button breathes with the next meal, and holds still
            // under Today's sheets too.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBarView(selection: $tab)
                    .environment(\.todaySheetUp, sheetUp)
            }
            .toolbar(.hidden, for: .navigationBar)
            // It zooms out of the food ring when a tap on the ring opened it
            // (`ZoomButton`, `zoomDestination`); opened any other way, with
            // the ring out of sight, or with Reduce Motion, it slides in.
            .navigationDestination(isPresented: $showsFood) {
                FoodView(metrics: TodayMetrics(store: store, daily: daily, plan: plan, now: Date(), health: health),
                         plan: plan,
                         onAsk: CoachChat.isAvailable ? { chat = CoachQuestion(text: $0) } : nil,
                         showPlan: { showsPlan = true },
                         finishPlan: { editsProfile = true })
                    .zoomDestination(id: TodayRingsCard.foodZoomID)
            }
            // A pillar's page, like the Food page: its "Ask AI to improve"
            // puts the question in the chat's field, never sends it.
            .navigationDestination(item: $openPillar) { pillar in
                PillarPageView(pillar: pillar,
                               onAsk: CoachChat.isAvailable ? { chat = CoachQuestion(text: $0) } : nil)
            }
        }
        .environment(moments)
        .zoomScope(zoomSpace)
        .tint(DS.silver)
        // "Set training days" on the Goal page opens the same profile editor.
        .goalLauncher(goalLauncher, onEditSchedule: { editsProfile = true })
        .sheet(isPresented: $showsWeightLog) {
            WeightLogSheet(unit: store.unit,
                           startKg: daily.latestWeight?.kg ?? store.profile?.weightKg ?? 70) { kg in
                logWeight(kg)
            }
        }
        .sheet(isPresented: $showsPlan) {
            if let plan, let profile = store.profile {
                PlanSheet(plan: plan, profile: profile, experience: store.experience, unit: store.unit,
                          builtInPresetGroups: PresetProvider.trainableGroups.filter { store.savedLevels(for: $0).isEmpty })
            }
        }
        // The same editor Profile opens: a full-screen cover on iPhone.
        .dsCover(isPresented: $editsProfile) {
            OnboardingView(isEditing: true, onClose: { editsProfile = false })
                .environment(store)
                .environment(purchases)
                .environment(health)
                .dsLayoutRoot()
        }
        .sheet(isPresented: $showsWeightHistory) {
            WeightHistorySheet(unit: store.unit) { syncPlanWeight() }
                .environment(daily)
        }
        .sheet(item: $chat) { question in
            CoachChatView(initialQuestion: question.text)
                .environment(store)
                .environment(purchases)
        }
        .sheet(item: $arranging) { arranging in
            TodayArrangeSheet(adding: arranging.adds)
                .environment(store)
                .environment(daily)
                .environment(health)
        }
        .fullScreenCover(isPresented: $showsFoundations) {
            FoundationsCover()
        }
        // Pictures of meals deleted from the quick log or trimmed from the
        // log, now that the meals list lives on the Food page.
        .task {
            let logged = Set(daily.meals.map(\.id))
            await Task.detached(priority: .background) { MealPhotoStore.prune(keeping: logged) }.value
        }
        #if DEBUG
        // `-coach.open` (2026-11-23): the coach chat opens a second after
        // launch, so App Store shots can be taken with no tap (a simulator
        // the session can't drive). Premium or Pro only, as the bar is.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-coach.open") else { return }
            try? await Task.sleep(for: .seconds(1))
            if chat == nil { chat = CoachQuestion(text: nil) }
        }
        // `-today.arrange [add]` (2026-12-24): the day's list opens a second
        // after launch, `add` on what can be added.
        .task {
            let arguments = ProcessInfo.processInfo.arguments
            guard let place = arguments.firstIndex(of: "-today.arrange") else { return }
            try? await Task.sleep(for: .seconds(1))
            arranging = Arranging(adds: arguments.dropFirst(place + 1).first == "add")
        }
        // `-sleeplog.open` (2026-11-29): the sleep log opens a second after
        // launch, at its first height, so its "Woke at" row can be shot.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-sleeplog.open") else { return }
            try? await Task.sleep(for: .seconds(1))
            showsSleepLog = true
        }
        // `-water.demo [editor]` (2026-11-29): the quick log opens on its
        // Water tab, the bottle shelf, a second after launch (`WaterDemo`).
        .task {
            guard WaterDemo.takeShelf() else { return }
            try? await Task.sleep(for: .seconds(1))
            if quickLogRequest == nil { quickLogRequest = QuickLogRequest(kind: .water) }
        }
        // `-pillar.demo sleep|eat|train` (2026-11-29): that pillar's page is
        // pushed once after launch, for screenshots (RootView turns to Today).
        // `-pillar.scroll <points>` then scrolls that page, or Today itself
        // when no page is asked for, so the cards under the first screen can
        // be shot too.
        .task {
            if let pillar = PillarDemo.take() {
                try? await Task.sleep(for: .milliseconds(700))
                openPillar = pillar
            }
            await PillarDemo.scrollIfAsked()
        }
        // `-presets.demo`, `-presets.editor [edit]`, `-presets.selftest`
        // (2026-11-29, My meals): seeds, the editor, the rules' self-test
        // (SavedMealsDemo.swift).
        .savedMealsDemo()
        #endif
        .sheet(item: $quickLogRequest) { request in
            QuickLogSheet(kind: request.kind, slot: request.slot)
                .environment(daily)
                .environment(store)
                .environment(health)
        }
        .sheet(isPresented: $showsSleepLog) {
            SleepLogSheet()
                .environment(daily)
        }
        .sheet(isPresented: $showsReminders) {
            RemindersSheet(recommended: DailyStore.waterTarget(for: store.profile))
                .environment(daily)
        }
        // Posted on whatever thread noticed the new day: the state change and
        // the store's save run on the main thread.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            clock += 1
            syncPlanWeight()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { clock += 1; syncPlanWeight() }
        }
        .onAppear { syncPlanWeight() }
        // The Undo stays about 5 s (longer with VoiceOver, to reach it). A
        // newer glass restarts the wait; a cancelled wait must not clear it.
        .task(id: waterUndo) {
            guard waterUndo != nil else { return }
            do { try await Task.sleep(for: .seconds(voiceOver ? 12 : 5)) } catch { return }
            withAnimation(.easeOut(duration: 0.25)) { waterUndo = nil }
        }
    }

    /// A glass that can still be taken back: that entry, not just the day's last.
    private struct WaterUndo: Equatable {
        let entryID: UUID
        let ml: Int
    }

    private struct Arranging: Identifiable {
        let adds: Bool
        let id = UUID()
    }

    /// Which quick log to open; a new one each time, so the same kind twice
    /// in a row still opens.
    private struct QuickLogRequest: Identifiable {
        let kind: QuickLogKind
        /// The meal of the day a meal logged goes in.
        var slot: MealSlot? = nil
        let id = UUID()
    }

    /// One of Today's sheets is up (2026-11-29 review): the next action's
    /// breathing holds still under it (`todaySheetUp`).
    private var sheetUp: Bool {
        showsWeightLog || showsPlan || editsProfile || showsWeightHistory
            || chat != nil || quickLogRequest != nil || showsSleepLog || showsReminders
            || arranging != nil || showsFoundations
            || goalLauncher.showsGoal || goalLauncher.showsSetup || goalLauncher.gate != nil
            || WorkoutPlayer.shared.isOpen
    }

    /// What the page can ask for; the sheets stay here.
    private var actions: TodayActions {
        TodayActions(addWater: { addWater($0) },
                     undoWater: {
                         withAnimation(.easeOut(duration: 0.2)) {
                             daily.undoWater()
                             // The toast's glass may be the one just removed.
                             waterUndo = nil
                         }
                     },
                     logWeight: { showsWeightLog = true },
                     weightHistory: { showsWeightHistory = true },
                     reminders: { showsReminders = true },
                     editProfile: { editsProfile = true },
                     openTrain: { tab = .train },
                     // What Train's "Add to Today" does, for each group
                     // suggested.
                     planDay: { groups in for group in groups { store.addToToday(group) } },
                     // Every tier opens the chat (2026-11-27): Free gets a few
                     // questions a day, and the chat says when they're used
                     // up. The button never opens the paywall.
                     askCoach: { chat = CoachQuestion(text: nil) },
                     openProgress: { target in
                         progressFocus?.target = target
                         tab = .muscles
                     },
                     quickLog: { quickLogRequest = QuickLogRequest(kind: $0) },
                     openPillar: { openPillar = $0 },
                     openGoal: { goalLauncher.open(profile: store.profile, purchases: purchases, paywall: paywall) },
                     openFood: { showsFood = true },
                     logMeal: { quickLogRequest = QuickLogRequest(kind: .food, slot: $0) },
                     logSleep: { showsSleepLog = true },
                     arrange: { arranging = Arranging(adds: $0) },
                     openFoundations: { showsFoundations = true },
                     openStretches: {
                         ExerciseLibraryView.opensStretches = true
                         tab = .exercises
                     })
    }

    // MARK: - Water

    /// Adds a glass and offers its Undo for a few seconds, on every layout.
    private func addWater(_ bottle: WaterBottle) {
        let ml = bottle.ml
        withAnimation(.easeOut(duration: 0.25)) { daily.addWater(ml, from: bottle) }
        guard let entry = daily.entries(on: Date()).last, entry.ml == ml else { return }
        withAnimation(.easeOut(duration: 0.2)) { waterUndo = WaterUndo(entryID: entry.id, ml: ml) }
        AccessibilityNotification.Announcement(String(localized: "Added \(DailyStore.litres(ml)). Undo is at the bottom of the screen.",
                                                      comment: "VoiceOver after logging water")).post()
    }

    /// Takes back exactly the glass the toast names.
    private func undoLastAdd() {
        guard let undo = waterUndo else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            daily.deleteWater(id: undo.entryID)
            waterUndo = nil
        }
    }

    // MARK: - Weight

    /// Logs a weigh-in and moves the plan to the new 7-day average.
    private func logWeight(_ kg: Double) {
        daily.logWeight(kg)
        syncPlanWeight()
    }

    private func syncPlanWeight() { store.followWeighIns(of: daily) }

    // MARK: - Plan

    /// "Lose 4 kg · around 16 Jan 2027".
    static func goalLine(_ plan: NutritionPlan, unit: WeightUnit) -> String? {
        guard let target = plan.targetWeightKg, let date = plan.targetDate() else { return nil }
        let day = date.formatted(.dateTime.day().month(.abbreviated).year())
        let amount = Int(abs(unit.fromKilograms(target) - unit.fromKilograms(plan.weightKg)).rounded())
        guard amount > 0 else {
            return String(localized: "Almost at your target · around \(day)", comment: "Plan goal within one unit of the target")
        }
        // "4 kg", the unit inside its localized string (a whole amount reads
        // without decimals).
        let change = unit.bodyWeight(unit.toKilograms(Double(amount)))
        return plan.effectiveGoal == .loseWeight
            ? String(localized: "Lose \(change) · around \(day)", comment: "Plan goal: Lose 4 kg · around 16 Jan 2027")
            : String(localized: "Gain \(change) · around \(day)", comment: "Plan goal: Gain 4 kg · around 16 Jan 2027")
    }

    // MARK: - Formatting

    /// "8:00" in the locale's style.
    static func hour(_ hour: Int) -> String {
        time(hour, 0)
    }

    static func time(_ hour: Int, _ minute: Int) -> String {
        var parts = DateComponents()
        parts.hour = hour
        parts.minute = minute
        let date = Calendar.current.date(from: parts) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }
}

// MARK: - Today's numbers

/// What the Today tab shows, worked out once per render.
struct TodayMetrics {
    /// Where today's workout stands.
    enum SessionState: Equatable {
        /// Nothing planned yet; the planner has groups ready.
        case recommended
        case planned
        case inProgress
        case done
        /// A rest day on the user's schedule, nothing planned.
        case rest
        /// A training day with nothing recovered yet.
        case recovering
    }

    var now: Date
    var name: String?
    var calories: Int?
    var protein: Int?
    var fat: Int?
    var carbs: Int?
    var waterMl: Int
    var waterTarget: Int
    /// The member's own bottles (2026-11-29, `DailyStore.waterBottles`), and
    /// the default one a tap on Today's water ring logs.
    var waterBottles: [WaterBottle]
    var defaultBottle: WaterBottle
    var setsDone: Int
    var setsPlanned: Int
    /// Sets still to do, leaving out exercises finished early with
    /// Complete Exercise.
    var setsLeft: Int
    var trainingMinutes: Int?
    var weighedIn: Bool

    var state: SessionState
    /// The groups the session block lights: today's, else the suggestion.
    var posterGroups: [MuscleGroup]
    /// Today's exercises, else exactly what adding the suggestion would add.
    var posterExercises: [WorkoutExercise]
    /// The session block's heading: "Push day", the groups when they match
    /// no split day, or "Today's workout".
    var posterTitle: String
    var waterReminderOn: Bool
    var weighInReminderOn: Bool
    /// The weigh-in counts toward the day: only while its reminder is on,
    /// and not once its window has passed without one (never a miss).
    var weighInCounts: Bool
    /// A declared heart or kidney condition: fluid needs are the doctor's.
    var limitsFluids: Bool
    /// Water counts toward the day, unless the amount is the doctor's (a
    /// heart or kidney condition) and the user hasn't set a target of their own.
    var waterCounts: Bool
    /// The calorie floor leaves no deficit: what the user burns is already
    /// under it, so a cut needs a doctor's or dietitian's guidance.
    var belowFloor: Bool
    /// A profile from before the plan questions: no plan until they're answered.
    var needsPlan: Bool
    var clearanceReasons: [String]
    var targetReached: Bool

    // The goal (2026-11-23): the goal photo, where the member stands
    // against it, and whether one can be made yet (the new-member invite).
    var goal: GoalProgress?
    var goalPhoto: UIImage?
    var offersGoal: Bool

    // Apple Health (phase 2, 2026-11-22). Shown on this phone only: none of
    // it goes to the AI coach or the ads.

    /// `.unavailable` hides every Health piece; `.notAsked` shows the
    /// invitation instead.
    var healthAccess: AppleHealth.Access
    /// The first read since launch is in, so a Health still loading never
    /// reads as "no data".
    var healthLoaded: Bool
    /// Nil without any steps in the last 30 days; 0 on a day that hasn't
    /// counted any yet. Health's steps plus the ones added by hand
    /// (`AppleHealth.stepsTodayTotal`); without Health, those alone.
    var stepsToday: Int?
    /// Steps added by hand today (a walk without the phone or a Watch):
    /// MUSQ's own log, never written to Apple Health.
    var manualStepsToday: Int
    /// Apple Health's own steps today, without the hand-added ones, so
    /// "No data from Apple Health" still shows when Health sends nothing.
    var healthStepsToday: Int?
    /// About what today's steps cost (`WalkSuggestion.walkingKcal`, from
    /// height and weight), only when Apple Health has no active energy.
    /// Display only, like the active energy: never added to the target.
    var walkingKcalEstimate: Int?
    var stepsGoal: Int
    /// When Apple Health's count was read (2026-11-30): "updated 14:05" on
    /// the steps card. Nil before today's first read and without Health.
    var stepsAsOf: Date?
    /// Asleep minutes of the night you woke from today.
    var lastNightMinutes: Int?
    /// Any night in the last 30: without one (no Watch, no sleep tracking)
    /// sleep stays off the page rather than reading "no data" every day.
    var hasSleep: Bool
    var sleepGoalMinutes: Int
    /// Today's active energy. Display only: the plan already counts daily
    /// activity (the steps or the onboarding answer), so it is never added
    /// to the target.
    var activeKcalToday: Int?
    /// Today's session from two minutes before its first completed set to
    /// its last, for matching a workout in Apple Health.
    var sessionWindow: DateInterval?
    /// Active energy of a workout in Apple Health (a Watch workout, say)
    /// that covers today's session.
    var sessionKcalMeasured: Int?
    /// That workout's own length, shown with its energy in place of MUSQ's
    /// estimated minutes.
    var sessionMinutesMeasured: Int?

    /// `health`: Apple Health's numbers; nil leaves every Health piece off.
    init(store: WorkoutStore, daily: DailyStore, plan: NutritionPlan?, now: Date, health appleHealth: AppleHealth? = nil) {
        let calendar = Calendar.current
        let health = store.profile?.health
        self.now = now
        name = store.profile?.name
        calories = plan.map { Int($0.calories) }
        protein = plan.map { Int($0.protein) }
        fat = plan.map { Int($0.fat) }
        carbs = plan.map { Int($0.carbs) }
        limitsFluids = health.map { $0.has(.heartDisease) || $0.has(.kidneyDisease) } ?? false
        waterCounts = !limitsFluids || daily.waterTargetOverride != nil
        belowFloor = plan?.limits.contains { if case .belowFloor = $0 { return true } else { return false } } ?? false
        needsPlan = store.profile != nil && plan == nil
        let goals = GoalStore.shared
        // Not while the goal is paused (pregnancy, after birth, underweight):
        // a "fitter you" isn't the picture to show then (review F1).
        if AIService.isLive, goals.hasGoal,
           let progress = goals.progress(profile: store.profile, experience: store.experience,
                                         trainedDays: store.trainedDays, now: now),
           progress.course != .paused {
            goal = progress
            goalPhoto = goals.photo
        } else {
            goal = nil
            goalPhoto = nil
        }
        offersGoal = !goals.hasGoal && GoalPhotoCard.canCreate(for: store.profile)
        clearanceReasons = health?.clearanceReasons.map(\.text) ?? []
        targetReached = plan?.limits.contains(.targetReached) == true

        waterMl = daily.waterDrunk(on: now)
        // From the profile directly, so a new profile shows its own target
        // on the first render.
        waterTarget = daily.waterTargetOverride ?? DailyStore.waterTarget(for: store.profile)
        waterBottles = daily.waterBottles
        defaultBottle = daily.defaultBottle
        waterReminderOn = daily.waterReminder.isOn
        weighInReminderOn = daily.weighInReminder.isOn
        let minutesNow = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        weighedIn = daily.weighedIn(on: now)
        let weighIn = daily.weighInReminder
        let reminderMinutes = weighIn.hour * 60 + weighIn.minute
        weighInCounts = weighIn.isOn && (weighedIn || minutesNow < reminderMinutes + 240)

        let session = store.session(on: now)
        let sets = session?.exercises.flatMap(\.sets) ?? []
        setsDone = sets.filter(\.isCompleted).count
        setsPlanned = sets.count
        let open = session?.exercises.filter { !$0.isCompleted } ?? []
        setsLeft = open.reduce(0) { $0 + max(0, $1.sets.count - $1.completedSets.count) }
        trainingMinutes = session.flatMap(TrainingEnergy.length(of:))
        let setTimes = sets.filter(\.isCompleted).compactMap(\.completedAt).sorted()
        if let first = setTimes.first, let last = setTimes.last {
            sessionWindow = DateInterval(start: first.addingTimeInterval(-120), end: last)
        }
        // The schedule decides (a date set by hand too); with nothing set
        // every day may be a training day, as before.
        let dayPlan = ProgramAdvisor.plan(on: now, profile: store.profile, calendar: calendar)
        let isTrainingDay = dayPlan != .rest

        // The suggestion Train makes: the schedule's day, else the recovery
        // planner's pick (2026-12-25: Today went by the planner alone, so it
        // could name, and start, another day than Train). With every muscle
        // still recovering it asks for none, on a scheduled day either
        // (`TodayJourney.wasRecovering` reads that back).
        let records = store.recoveryRecords(at: now)
        let planner = TrainingPlanner(records: records, now: now, rotation: ProgramAdvisor.rotation(for: store.profile))
        let rested = planner.recommended(planned: session?.groups ?? [])
        var scheduled: ProgramAdvisor.SplitDay?
        if case .train(let day) = dayPlan { scheduled = day }
        let suggested = rested.isEmpty ? [] : scheduled.map { planner.recommended(scheduled: $0.groups) } ?? rested

        // Named the way Train names it: the schedule's day, else the split
        // day that shares the most groups.
        let days = ProgramAdvisor.days(for: store.profile)
        func splitDay(_ groups: [MuscleGroup]) -> ProgramAdvisor.SplitDay? {
            guard !groups.isEmpty else { return nil }
            return days.max { $0.groups.filter(groups.contains).count < $1.groups.filter(groups.contains).count }
        }

        if let session, !session.exercises.isEmpty {
            state = session.completedAt != nil && session.hasCompletedSets ? .done
                : session.hasCompletedSets ? .inProgress : .planned
            posterGroups = session.groups
            posterExercises = session.exercises
        } else {
            posterGroups = suggested
            posterExercises = suggested.flatMap { group in
                store.preview(group, level: store.level(for: group, on: now) ?? store.defaultLevel(for: group))
            }
            state = !isTrainingDay ? .rest : suggested.isEmpty ? .recovering : .recommended
        }
        if let scheduled, !scheduled.name.isEmpty, !posterGroups.isEmpty,
           Set(posterGroups).isSubset(of: Set(scheduled.groups)) {
            posterTitle = Self.dayTitle(scheduled)
        } else if let day = splitDay(posterGroups), Set(posterGroups).isSubset(of: Set(day.groups)) {
            posterTitle = Self.dayTitle(day)
        } else if posterGroups.isEmpty || posterGroups.count > 2 {
            posterTitle = String(localized: "Today's workout")
        } else {
            posterTitle = posterGroups.map(\.title).formatted(.list(type: .and))
        }
        if state == .rest { posterTitle = String(localized: "Rest day") }
        if state == .recovering { posterTitle = String(localized: "Recovery day") }

        // Apple Health: today's steps and last night.
        healthAccess = appleHealth?.access ?? .unavailable
        healthLoaded = appleHealth?.lastRefresh != nil
        stepsGoal = appleHealth?.stepsGoal ?? 8_000
        sleepGoalMinutes = appleHealth?.sleepGoalMinutes ?? 480
        // Steps added by hand count with Health's, and show without it.
        let manual = daily.manualSteps(on: now)
        manualStepsToday = manual
        if let appleHealth, appleHealth.access == .asked {
            healthStepsToday = appleHealth.stepsToday ?? (appleHealth.dailySteps.isEmpty ? nil : 0)
            stepsToday = appleHealth.stepsTodayTotal ?? (appleHealth.allDailySteps.isEmpty ? nil : 0)
            stepsAsOf = appleHealth.stepsReadAt
            lastNightMinutes = appleHealth.lastNight?.asleepMinutes
            hasSleep = !appleHealth.nights.isEmpty
            activeKcalToday = appleHealth.activeKcalToday.map { Int($0.rounded()) }.flatMap { $0 > 0 ? $0 : nil }
            let window = sessionWindow
            sessionKcalMeasured = window.flatMap { appleHealth.sessionKcal(for: $0) }.map { Int($0.rounded()) }
            sessionMinutesMeasured = window.flatMap { appleHealth.sessionMinutes(for: $0) }
        } else {
            // Without Health, the hand-added steps only.
            if manual > 0 { stepsToday = manual }
            hasSleep = false
        }
        // A rough walking figure only where Health has no active energy.
        if activeKcalToday == nil, let steps = stepsToday, steps > 0, let profile = store.profile {
            let kcal = WalkSuggestion.walkingKcal(steps: steps, heightCm: profile.heightCm, weightKg: profile.weightKg)
            walkingKcalEstimate = kcal > 0 ? kcal : nil
        }
    }

    /// "Push day", "Leg day" as a heading.
    static func dayTitle(_ split: String) -> String {
        let name = split.hasPrefix("Legs") ? "Leg\(split.dropFirst(4))" : split
        return String(localized: "today.splitDay.title", defaultValue: "\(name) day",
                      comment: "A split's day as a heading on Today: “Push day”, “Leg A day”")
    }

    /// Since 2026-12-16 a language other than English and Vietnamese takes
    /// the day's own key ("Día de piernas") instead of its name in a "… day"
    /// pattern ("Día de Piernas"); English and Vietnamese read as before. A
    /// custom day never renamed is "Day 4", not "Day 4 day" (2026-12-23).
    static func dayTitle(_ day: ProgramAdvisor.SplitDay) -> String {
        SplitDayID.unnamedDay(day.name) ?? (AppLanguage.isReviewed ? dayTitle(day.name) : day.dayTitle)
    }

    /// Water, the workout and the weigh-in as done or not, for tallies.
    var waterReached: Bool { waterMl >= waterTarget }
    var workoutDone: Bool { state == .done || (setsPlanned > 0 && setsLeft == 0) }
    var waterProgress: Double { min(1, Double(waterMl) / Double(max(waterTarget, 1))) }

    /// How long the workout took: the length of the one in Apple Health that
    /// covers it (`sessionKcalMeasured`), else MUSQ's estimate.
    var workoutMinutes: Int? { sessionKcalMeasured != nil ? sessionMinutesMeasured : trainingMinutes }

    // MARK: Apple Health

    /// Connected and read at least once: the steps and sleep pieces show.
    var showsHealth: Bool { healthAccess == .asked && healthLoaded }
    /// Health's steps once read, or steps added by hand today (with or
    /// without Health).
    var showsSteps: Bool { (showsHealth && stepsToday != nil) || manualStepsToday > 0 }
    /// Every step today was added by hand: Health isn't connected (or not
    /// read yet), or it sent none today. The steps pieces then say so and
    /// open the walk log, where those walks are listed and can be deleted,
    /// rather than Progress's Health trends.
    var stepsAllManual: Bool {
        manualStepsToday > 0 && (!showsHealth || (healthStepsToday ?? 0) == 0)
    }
    /// Connected and read, but nothing came back: access may be off in the
    /// Health app (HealthKit never says), so the page says where to look.
    /// Today's active energy alone is something (it shows by the plan);
    /// steps added by hand aren't Health's.
    var healthEmpty: Bool { showsHealth && healthStepsToday == nil && !hasSleep && activeKcalToday == nil }
    /// Today's active energy while Health is connected, for the plan's area.
    var shownActiveKcal: Int? { showsHealth ? activeKcalToday : nil }
    /// The walking estimate from today's steps, where no active energy shows.
    var shownWalkingKcal: Int? { shownActiveKcal == nil && showsSteps ? walkingKcalEstimate : nil }

    var stepsProgress: Double { min(1, Double(stepsToday ?? 0) / Double(max(stepsGoal, 1))) }
    var stepsReached: Bool { (stepsToday ?? 0) >= stepsGoal }
    /// Steps still to walk to today's goal.
    var stepsLeft: Int { max(0, stepsGoal - (stepsToday ?? 0)) }
    /// Today's count is known (2026-11-30): Apple Health read it today, or
    /// every step is a walk added by hand. Connected with today's read still
    /// due (or failed: `stepsAsOf` stays nil), `stepsToday` can be a 0 made
    /// from other days' walks, so the steps ring shows a dash instead.
    var stepsKnown: Bool { showsSteps && (healthAccess != .asked || stepsAsOf != nil || stepsAllManual) }
}
