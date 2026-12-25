//
//  RootView.swift
//  GymWorkout
//
//  Tab host. The design draws the tab bar per-screen rather than globally —
//  on Anatomy it is ruled into the muscle panel itself — so this switches
//  whole screens instead of using a `TabView`, and each root screen owns both
//  its navigation stack and its own copy of the bar.
//
//  On iPad it also resolves the window's `DSLayout` and chrome: a regular-
//  width window puts the tabs in `AppSidebar` beside the content column, and
//  the roots' own bars shrink to just the rest timer and the ad. iPhone takes
//  the original path untouched.
//

import Combine
import StoreKit
import SwiftUI

struct RootView: View {
    /// The app opens on Today, the first tab (2026-11-21).
    @State private var tab: AppTab = .today
    /// Workout history, shared by Train, Muscles and Profile and saved on
    /// every change.
    @State private var store: WorkoutStore
    /// Water, weigh-ins and their reminders (the Today tab), in a file of
    /// their own.
    @State private var daily: DailyStore
    /// One rest timer for the app, so a rest keeps running across tabs.
    @State private var restTimer: RestTimer
    /// Premium, and the ads it removes.
    @State private var purchases: Purchases
    @State private var ads: Ads
    @State private var paywall = Paywall()
    /// The tab bar's big Scan/Log button (2026-11-27): presented from here,
    /// so it opens the same on every tab.
    @State private var primaryAction = TabPrimaryAction()
    /// Steps, sleep and active energy from Apple Health (phase 2), read again
    /// whenever the app opens or the day changes, and today's steps whenever
    /// Health has new ones (2026-11-30).
    @State private var health: AppleHealth
    /// Where Progress opens scrolled to when another tab sends the user
    /// there (Today's steps and sleep). One-shot, in memory only.
    @State private var progressFocus = ProgressFocus()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// The window, safe areas included; iPad only, nil until measured.
    @State private var windowSize: CGSize?
    /// The user's sidebar choice; nil follows the window's width.
    @SceneStorage("sidebar.expanded") private var prefersExpanded: Bool?
    #if DEBUG
    /// `-stretch.demo` (2026-11-28): the stretch player opens at launch, for
    /// screenshots; `-stretch.side left` starts it on the mirrored side.
    @State private var stretchDemo: Stretch?
    /// For `-review.demo` (2026-11-30, `ReviewPrompt`).
    @Environment(\.requestReview) private var requestReview
    #endif

    init() {
        // The live stores are made once, outside the view tree (AppStores),
        // so a Live Activity button that wakes the app without a scene can
        // reach them too.
        let stores = AppStores.shared
        let store = stores.store
        let restTimer = stores.restTimer
        let purchases = Purchases()
        let ads = Ads(purchases: purchases)
        // Read at the moment an ad is offered, so the workout just completed
        // already counts.
        ads.completedWorkouts = { store.completedWorkoutCount }
        // Mid-workout: a rest is counting down, or today has sets logged and
        // isn't finished yet. Closing an exercise then is no break.
        ads.workoutInProgress = {
            if restTimer.isRunning || WorkoutPlayer.shared.isOpen { return true }
            // Six hours back too, so a workout that runs past midnight still
            // counts as the one in progress.
            return [Date(), Date().addingTimeInterval(-6 * 3600)].contains { time in
                guard let session = store.session(on: time) else { return false }
                return session.hasCompletedSets && session.completedAt == nil
            }
        }
        // The rating prompt's limits (2026-11-30, `ReviewPrompt`): none in
        // the first two days, counted from this launch, or from the first
        // workout or meal logged when MUSQ was in use before; and none mid-
        // workout, read as the ads read it but without the rest timer (a
        // rest can still be counting after Complete Workout) and only while
        // a set was done in the last three hours, the Live Activity's own
        // limit on a workout, so sets left unfinished in the morning don't
        // hold it back all day.
        ReviewPrompt.noteLaunch(earliestUse: [store.sessions.filter(\.hasCompletedSets).map(\.day).min(),
                                              stores.daily.meals.map(\.date).min()].compactMap { $0 }.min())
        ReviewPrompt.workoutRunning = {
            let now = Date()
            return [now, now.addingTimeInterval(-6 * 3600)].contains { time in
                guard let session = store.session(on: time), session.hasCompletedSets,
                      session.completedAt == nil else { return false }
                let lastSet = session.exercises.flatMap(\.completedSets).compactMap(\.completedAt).max()
                return lastSet.map { now.timeIntervalSince($0) < 3 * 3600 } ?? true
            }
        }
        _store = State(initialValue: store)
        _daily = State(initialValue: stores.daily)
        _health = State(initialValue: stores.health)
        _restTimer = State(initialValue: restTimer)
        _purchases = State(initialValue: purchases)
        _ads = State(initialValue: ads)
    }

    /// Onboarding saves the profile only once its Premium sheet has closed,
    /// so the consent form and the tracking prompt never stack on it.
    /// What the goal's estimate and Sunday check-in depend on.
    private var goalInputs: GoalInputs {
        GoalInputs(trained: store.trainedDays.count, weightKg: store.profile?.weightKg,
                   bodyFat: store.profile?.measurements?.bodyFatPercent, weekdays: store.profile?.weekdays,
                   daysPerWeek: store.profile?.daysPerWeek, hasGoal: GoalStore.shared.hasGoal)
    }

    /// Moves the goal's anchor to a newly entered body-fat %, then re-lays the
    /// Sunday check-ins (or clears them when there's nothing to check in on).
    private func relayGoal() {
        GoalStore.shared.refresh(profile: store.profile, experience: store.experience, trainedDays: store.trainedDays)
        Task {
            await GoalReminder.relay(profile: store.profile, experience: store.experience, trainedDays: store.trainedDays)
        }
    }

    /// Follows a musq:// link (a widget or Live Activity tap, "Log meal", a
    /// friend's invite).
    private func followLink() {
        guard store.profile != nil, let url = DeepLinkRouter.shared.consume(),
              let destination = DeepLinkRouter.destination(of: url) else { return }
        // Train's is the workout itself, up already; the others lead out of it.
        if destination == .train { tab = .train } else {
            WorkoutPlayer.shared.close { open(destination) }
        }
    }

    private func open(_ destination: DeepLinkRouter.Destination) {
        switch destination {
        case .today, .quickLogWater:
            tab = .today
        case .train:
            tab = .train
        case .quickLogFood:
            // The tab bar's typed or spoken food log, over whatever is open,
            // unless another sheet of the root's is up.
            if primaryAction.request == nil && paywall.reason == nil { primaryAction.request = .log }
        case .friends(let code):
            // A friend's invite (musq://friends/add?code=…, from musq.app/f/):
            // Friends, where Add a friend opens with the code once the member
            // is signed in with a profile and nothing covers the tab (a sheet
            // of the root's included), FriendsView.offerLinkedCode.
            if let code { DeepLinkRouter.shared.friendCode = code }
            tab = .friends
        }
    }

    /// The meal times again (2026-11-29, `MealSchedule`): from Apple Health's
    /// nights, the sleep log's wake-ups or the wind-down reminder. When they
    /// move, the meal nudges and quiet hours are re-laid with them.
    private func refreshMealSchedule() {
        if MealSchedule.shared.refresh(daily: daily, health: health) {
            NudgeScheduler.shared.replanSoon()
        }
    }

    /// Switches to the tab a tapped notification points at.
    private func followNudge() {
        guard store.profile != nil, let route = NudgeRouter.shared.consume() else { return }
        if route == .train { tab = .train } else {
            WorkoutPlayer.shared.close { open(route) }
        }
    }

    private func open(_ route: NudgeRoute) {
        // Over Today, unless another sheet of the root's is up.
        let isFree = primaryAction.request == nil && paywall.reason == nil
        switch route {
        case .today: tab = .today
        case .food:
            tab = .today
            if isFree { primaryAction.request = .log }
        case .checkIn:
            tab = .today
            if isFree { primaryAction.request = .checkIn }
        case .train: tab = .train
        case .progress: tab = .muscles
        case .recap:
            if NudgePlanner.recapIsThisWeek() { progressFocus.target = .lifted }
            tab = .muscles
        case .friends: tab = .friends
        }
    }

    private var adsMayStart: Bool {
        store.profile != nil && !purchases.isPremium
    }

    /// The bottom bar wherever a sidebar doesn't fit or doesn't belong
    /// (onboarding stays full-bleed). Otherwise the rail, or the expanded
    /// card from 1300pt by default — never below 1000, where it would leave
    /// too little column.
    private var chrome: DSChrome {
        guard DS.isPad, store.profile != nil, sizeClass == .regular,
              let width = windowSize?.width, width >= DS.Layout.regularWindowMin else {
            return .bottomBar
        }
        let expanded = (prefersExpanded ?? (width >= 1300)) && width >= 1000
        return .sidebar(expanded ? .expanded : .rail)
    }

    private var layout: DSLayout {
        guard DS.isPad, let windowSize else { return .compact }
        return .window(windowSize: windowSize, chrome: chrome, sizeClass: sizeClass)
    }

    var body: some View {
        @Bindable var paywall = paywall
        @Bindable var primaryAction = primaryAction
        Group {
            if !DS.isPad {
                ZStack {
                    DS.ink.ignoresSafeArea()

                    // Onboarding runs until its answers are saved, then hands over
                    // to the tabs.
                    if store.profile == nil {
                        OnboardingView()
                            .transition(.opacity)
                    } else {
                        tabSwitch
                    }
                }
            } else {
                padRoot
            }
        }
        #if DEBUG
        // `-camera.demo scan|friends|selfie` (2026-11-29): that flow's camera
        // sheet opens at launch, for screenshots; on the simulator its
        // picture is a stand-in (InAppCamera.swift). Inside the
        // `.environment` calls below, so its sheet gets the window's layout
        // and sizes itself on iPad as the flows' own do.
        .inAppCameraDemo()
        #endif
        // My meals' popup from a hold on the big button, and its toast, over
        // every tab (2026-11-29, SavedMealsPopup.swift); inside the
        // `.environment` calls below, which it reads.
        .savedMealsPopupHost()
        // The workout player, over every tab (2026-12-24); inside the
        // `.environment` calls below, which its cover inherits.
        .workoutPlayerHost()
        .animation(.easeInOut(duration: 0.35), value: store.profile == nil)
        .environment(\.dsLayout, layout)
        .environment(\.dsChrome, chrome)
        .environment(store)
        .environment(daily)
        .environment(health)
        .environment(progressFocus)
        .environment(restTimer)
        .environment(purchases)
        .environment(ads)
        .environment(paywall)
        .environment(primaryAction)
        .environment(FriendsService.shared)
        .environment(FriendsInbox.shared)
        // A friend's nudge fetched on any other tab shows as a banner on top;
        // the Friends tab shows its own.
        .overlay(alignment: .top) { friendNudgeBanner }
        .animation(.spring(duration: 0.35), value: FriendsInbox.shared.banner?.id)
        // A friend's cheer, at the moment they send it, over every tab.
        .overlay(alignment: .top) { friendCheer }
        .animation(.spring(duration: 0.5, bounce: 0.35), value: FriendsTrainingService.shared.cheer?.id)
        // The sheet sits outside the `.environment` calls above, so it
        // doesn't inherit them; it gets the window's layout too, so it sizes
        // itself for the window it opens over (always compact on iPhone).
        #if DEBUG
        .fullScreenCover(item: $stretchDemo) { stretch in
            StretchPlayerView(stretch: stretch,
                              startSide: UserDefaults.standard.string(forKey: "stretch.side") == "left" ? .left : nil)
        }
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-stretch.demo") else { return }
            try? await Task.sleep(for: .milliseconds(600))
            // `-stretch.id <id>` picks one; the Standing Quad Stretch otherwise.
            stretchDemo = StretchCatalog.stretch(id: UserDefaults.standard.string(forKey: "stretch.id")
                                                 ?? "standing-quad-stretch")
        }
        // `-pillar.demo sleep|eat|train` (2026-11-29): Today opens with that
        // pillar's page pushed, for screenshots. This turns to Today; Today
        // pushes the page once (`PillarDemo`).
        .task {
            if PillarDemo.requested != nil { tab = .today }
        }
        // `-app.tab train` (2026-12-14): opens on that tab, for screenshots.
        .task {
            if let name = UserDefaults.standard.string(forKey: "app.tab"),
               let picked = AppTab.allCases.first(where: { "\($0)" == name }) { tab = picked }
        }
        // `-meal.selftest` (2026-11-29): the meal times checked against the
        // owner's approved windows, focus rule and nudge times once a launch
        // (`MealSchedule.selfTest`); a failure stops a debug build.
        // `-meal.clock HH:MM` and `-meal.schedule HH:MM-HH:MM` show any
        // moment and any wake-bed pair on Today.
        .task {
            if ProcessInfo.processInfo.arguments.contains("-meal.selftest") { MealSchedule.checkOnce() }
        }
        // `-motion.demo confetti|stamp|water|meals3|workout` (2026-11-29):
        // that success moment plays once after launch, for screenshots
        // (`MotionDemo`). This turns to its tab and fires the confetti over
        // Train; the stamp, the three meals, the water and the workout's
        // mark are played by Today and Train themselves.
        .task {
            guard let demo = MotionDemo.requested else { return }
            tab = demo.tab
            guard MotionDemo.take(.confetti) else { return }
            try? await Task.sleep(for: .milliseconds(1_200))
            ConfettiCenter.shared.fire()
        }
        // `-review.demo workout|goalphoto|steps|meals` (2026-11-30): that
        // rating moment comes round once, a moment after launch, past its
        // count and the shared limits but not the sheet and workout checks,
        // and remembers nothing (`ReviewPrompt`). A development build always
        // shows Apple's prompt, so each moment's ask can be seen working.
        .task {
            guard ReviewPrompt.demo != nil, store.profile != nil else { return }
            try? await Task.sleep(for: .milliseconds(1_500))
            ReviewPrompt.runDemo(request: requestReview)
        }
        #endif
        // A first paid action picked after a purchase opens once the sheet
        // has closed (2026-12-16, `PurchaseNextStep`).
        .sheet(item: $paywall.reason, onDismiss: { primaryAction.openAfterPurchase(purchases) }) { reason in
            PremiumView(reason: reason, profile: store.profile, plan: paywall.plan)
                .environment(purchases)
                .environment(primaryAction)
                .environment(\.paidActionReach, .app)
                .environment(\.dsLayout, layout)
                .environment(\.dsChrome, chrome)
        }
        // The tab bar's big button: the meal scan (with its sign-in and
        // consent first), or the typed or spoken food log. Outside the
        // `.environment` calls too, so it gets them here.
        .sheet(item: $primaryAction.request, onDismiss: { primaryAction.resume(purchases) }) { request in
            Group {
                switch request {
                case .scan: MealScanSheet(slot: primaryAction.meal)
                case .log, .saveMeal: QuickLogSheet(kind: .food, slot: primaryAction.meal, savesMealOnOpen: request == .saveMeal)
                case .signIn: AISignInPrompt { primaryAction.resumesScan = true }
                case .consent: AIConsentSheet(feature: .meal) { primaryAction.resumesScan = true }
                case .coach: CoachChatView(initialQuestion: nil)
                case .checkIn: EatCheckInSheet()
                }
            }
            .environment(store)
            .environment(daily)
            .environment(health)
            .environment(purchases)
            .environment(ads)
            .environment(paywall)
            .environment(\.dsLayout, layout)
            .environment(\.dsChrome, chrome)
        }
        // Asked on every launch and every return to the app, not only when
        // ads start: a lapsed subscription has to be noticed even by someone
        // who never sees ads. Prices load right after, so a paywall opens
        // with them.
        .task {
            await purchases.refreshEntitlements()
            await purchases.loadProducts()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await purchases.refreshEntitlements() }
                // Live Activities and widgets: queued taps at once, then
                // brought up to date once Apple Health is read (Today starts
                // here when it's switched on). Read first since 2026-11-30:
                // the first push used to carry the last open's steps.
                LiveActivityManager.shared.appBecameActive {
                    await health.syncAccess()
                    await health.refresh()
                }
                // Water reminders run a day ahead: lay the next ones.
                daily.refreshRemindersSoon()
                relayGoal()
                // A new day may be of the other kind (weekday or weekend).
                refreshMealSchedule()
                // Friends: nudges waiting on the server, the board, the feed,
                // and this member's new activity posted.
                if AccountService.shared.isSignedIn {
                    FriendsPushService.shared.clearSeen()
                    // Live again at once; the first time the sync starts it.
                    FriendsTrainingService.shared.startListening()
                    Task { await FriendsService.shared.refresh() }
                }
            } else if phase == .background {
                FriendsActivity.shared.postSoon()
                FriendsTrainingService.shared.postSoon()
                FriendsTrainingService.shared.stopListening()
            }
        }
        .onChange(of: daily.stepEntries) { _, _ in health.manualStepsChanged() }
        // The meal times follow each Health read (nights or none), a sleep
        // logged or changed, the wind-down reminder, the sleep goal, a new
        // time zone and the launch (`refreshMealSchedule`).
        .modifier(MealScheduleTriggers(daily: daily, health: health, refresh: refreshMealSchedule))
        .onChange(of: tab == .friends && FriendsInbox.shared.banner != nil) { _, onFriendsWithBanner in
            if onFriendsWithBanner { FriendsInbox.shared.clearDelivered() }
        }
        // A tab change (a notification or a link followed) takes My meals'
        // popup down: it points at the old tab's button.
        .onChange(of: tab) { _, _ in primaryAction.showsMyMeals = false }
        // A tapped notification picks the tab; one tapped before launch
        // is waiting when the view first appears.
        .onChange(of: NudgeRouter.shared.pending) { _, _ in followNudge() }
        .task { followNudge() }
        // A musq:// link, likewise; one that launched the app waits for the
        // first appearance, and a friend's invite opened during onboarding
        // for its end (`DeepLinkTriggers`).
        .modifier(DeepLinkTriggers(onboarding: store.profile == nil, follow: followLink))
        // The goal's estimate and its Sunday check-in follow a session logged
        // on any tab, a new weight, a body-fat % entered, a schedule change, or
        // the goal made or deleted (reviews: check-in not re-laid, GOAL-9).
        .onChange(of: goalInputs) { _, _ in relayGoal() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            // Today's activity and the widgets move to the new day once
            // Apple Health is read, as on a return to the app (2026-11-30
            // review: synced first, they showed no steps until the next
            // change); the meal times take the new day's kind (weekday or
            // weekend).
            Task {
                await health.refresh()
                LiveActivityManager.shared.requestSync()
            }
            refreshMealSchedule()
        }
        #if DEBUG
        // `-health.seed`: fills the Simulator's Health with 30 days of
        // sample steps, sleep and a workout for screenshots and checks.
        .task {
            if ProcessInfo.processInfo.arguments.contains("-health.seed") {
                await HealthSeed.run()
                await health.connect()
            }
        }
        #endif
        // The water target follows sex, pregnancy and breastfeeding.
        .onChange(of: store.profile) { _, profile in
            daily.profileWaterTarget = DailyStore.waterTarget(for: profile)
        }
        // Bought in onboarding (2026-12-16): its first paid action opens
        // once the tabs are up.
        .onChange(of: store.profile == nil) { _, onboarding in
            guard !onboarding else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                primaryAction.openAfterPurchase(purchases)
            }
        }
        // Ads start as soon as onboarding is done, and again if a
        // subscription lapses.
        .task(id: adsMayStart) {
            guard adsMayStart else { return }
            await ads.start()
        }
    }

    /// The friend nudge banner over the other tabs: a tap opens Friends,
    /// it goes by itself after a few seconds. On Friends itself the queue
    /// is cleared, since that tab shows the nudge in place.
    @ViewBuilder
    private var friendNudgeBanner: some View {
        let inbox = FriendsInbox.shared
        // Not over My meals' popup, which is modal: it waits until the
        // popup closes (its own 5 s start then).
        // Nor under the workout player, which it would cover up.
        if store.profile != nil, tab != .friends, !primaryAction.showsMyMeals, !WorkoutPlayer.shared.isOpen,
           let nudge = inbox.banner {
            NudgeBanner(nudge: nudge, onNudgeBack: nil, nudgedBack: false,
                        onDismiss: { inbox.dismissBanner() })
                // Over another page it needs a ground of its own (without
                // one its words ran into the page's title, 2026-12-07 to
                // 12-14); on Friends it's a hairline box on the page.
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(DS.surface)
                    .shadow(color: .black.opacity(0.22), radius: 18, y: 6))
                .contentShape(Rectangle())
                .onTapGesture {
                    inbox.clearDelivered()
                    tab = .friends
                }
                .accessibilityAction(named: Text("Open Friends")) {
                    inbox.clearDelivered()
                    tab = .friends
                }
                .padding(.horizontal, DS.Metric.gutter)
            .padding(.top, 6)
            .frame(maxWidth: 560)
            .id(nudge.id)
            .task(id: nudge.id) {
                try? await Task.sleep(for: .seconds(5))
                if inbox.banner?.id == nudge.id { inbox.dismissBanner() }
            }
        }
    }

    /// A nudge banner first, then the cheers one by one.
    @ViewBuilder
    private var friendCheer: some View {
        let service = FriendsTrainingService.shared
        // The workout player shows them itself.
        if store.profile != nil, FriendsInbox.shared.banner == nil || tab == .friends, !WorkoutPlayer.shared.isOpen,
           let cheer = service.cheer {
            FriendCheerPopup(cheer: cheer, onDone: { service.cheerShown() })
                .id(cheer.id)
        }
    }

    @ViewBuilder
    private var tabSwitch: some View {
        switch tab {
        case .today:
            TodayView(tab: $tab)
        case .train:
            TrainView(tab: $tab)
        case .exercises:
            ExerciseLibraryView(tab: $tab)
        case .muscles:
            MuscleProgressView(tab: $tab)
        case .friends:
            FriendsView(tab: $tab)
        case .profile:
            ProfileView(tab: $tab)
        }
    }

    /// The iPad host. Nothing but the ground is drawn until the window has
    /// been measured, so no screen is built for the wrong layout and then
    /// rebuilt. The tab content keeps one structural place in the HStack,
    /// so the sidebar coming and going never rebuilds it.
    private var padRoot: some View {
        ZStack {
            DS.ink.ignoresSafeArea()

            if windowSize != nil {
                if store.profile == nil {
                    OnboardingView()
                        .transition(.opacity)
                } else {
                    HStack(spacing: 0) {
                        if case .sidebar(let style) = chrome {
                            AppSidebar(selection: $tab, style: style, onToggle: toggleSidebar,
                                       canExpand: (windowSize?.width ?? 0) >= 1000)
                                .frame(width: chrome.width)
                                .transition(.move(edge: .leading).combined(with: .opacity))
                        }
                        Group { tabSwitch }
                            .transition(.opacity)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .animation(.easeOut(duration: 0.18), value: tab)
                    .animation(.easeOut(duration: 0.25), value: chrome)
                }
            }
        }
        .onGeometryChange(for: CGSize.self) { geo in
            CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                   height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
        } action: { windowSize = $0 }
    }

    private func toggleSidebar() {
        prefersExpanded = chrome != .sidebar(.expanded)
    }
}

#Preview {
    RootView()
}

/// The goal's inputs RootView watches (see `RootView.relayGoal`).
private struct GoalInputs: Equatable {
    var trained: Int
    var weightKg: Double?
    var bodyFat: Double?
    var weekdays: [Int]?
    var daysPerWeek: Int?
    var hasGoal: Bool
}

/// When RootView follows a musq:// link (`followLink`): a new one, the first
/// appearance (a link that launched the app), and the end of onboarding for
/// a friend's invite opened during it (MUSQ just installed from the invite
/// page, then its "Open in MUSQ"), which waited for the tabs. Any other link
/// opened during onboarding keeps waiting, as before. A modifier of its own,
/// like `MealScheduleTriggers`, so the root's long chain still type-checks.
private struct DeepLinkTriggers: ViewModifier {
    let onboarding: Bool
    let follow: () -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: DeepLinkRouter.shared.pending) { _, _ in follow() }
            .task { follow() }
            .onChange(of: onboarding) { _, stillOnboarding in
                if !stillOnboarding && DeepLinkRouter.shared.pendingIsFriendInvite { follow() }
            }
    }
}

/// What RootView re-learns the meal times on (`MealSchedule`, 2026-11-29):
/// the launch, each Health read (nights or none), a sleep logged or
/// changed, the wind-down reminder, the sleep goal and a new time zone (the
/// times learned on another clock are dropped until nights slept here
/// count). A modifier of its own, so the root's long chain still
/// type-checks.
private struct MealScheduleTriggers: ViewModifier {
    let daily: DailyStore
    let health: AppleHealth
    let refresh: () -> Void

    func body(content: Content) -> some View {
        content
            .task { refresh() }
            .onChange(of: health.lastRefresh) { _, _ in refresh() }
            .onChange(of: daily.sleepLogs) { _, _ in refresh() }
            .onChange(of: daily.bedtimeReminder) { _, _ in refresh() }
            .onChange(of: health.sleepGoalMinutes) { _, _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: RunLoop.main)) { _ in
                refresh()
            }
    }
}
