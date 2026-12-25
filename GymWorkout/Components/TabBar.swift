//
//  TabBar.swift
//  GymWorkout
//
//  The design draws the tab bar per-screen rather than globally: on the tab
//  roots it is chrome sitting on the screen ground, while on Anatomy it is
//  ruled into the bottom of the muscle panel itself. `Style` covers both, and
//  screens pushed on top of a tab (the 3D view, step mode) simply
//  don't render one.
//

import Combine
import Observation
import SwiftUI

/// Today leads since the all-in-one plan (2026-11-21, layout A); the third
/// tab, still `muscles` underneath, is shown as Progress.
enum AppTab: String, CaseIterable, Identifiable {
    case today = "Today"
    case train = "Train"
    case exercises = "Exercises"
    case muscles = "Muscles"
    /// Friends (2026-11-28): sits before Profile in the swipeable strip.
    case friends = "Friends"
    case profile = "Profile"

    var id: String { rawValue }

    /// The tab's name on screen. Keyed apart from the same words elsewhere
    /// ("Train" the button), since the bar has room for less.
    var title: String {
        switch self {
        case .today: return String(localized: "tab.today", defaultValue: "Today", comment: "Tab name")
        case .train: return String(localized: "tab.train", defaultValue: "Train", comment: "Tab name")
        case .exercises: return String(localized: "tab.exercises", defaultValue: "Exercises", comment: "Tab name")
        case .muscles: return String(localized: "tab.progress", defaultValue: "Progress",
                                     comment: "Tab name: training and body progress (was Muscles)")
        case .friends: return String(localized: "tab.friends", defaultValue: "Friends", comment: "Tab name")
        case .profile: return String(localized: "tab.profile", defaultValue: "Profile", comment: "Tab name")
        }
    }

    /// Outline when idle, filled when selected — the same silhouette, so the
    /// bar reads by shape and the selection by weight.
    func symbol(selected: Bool) -> String {
        switch self {
        case .today: return selected ? "sun.max.fill" : "sun.max"
        case .train: return selected ? "dumbbell.fill" : "dumbbell"
        case .exercises: return selected ? "list.bullet.rectangle.portrait.fill" : "list.bullet.rectangle.portrait"
        case .muscles: return "figure.arms.open"
        case .friends: return selected ? "person.2.fill" : "person.2"
        case .profile: return selected ? "person.crop.circle.fill" : "person.crop.circle"
        }
    }
}

struct TabBarView: View {
    enum Style {
        /// Blurred chrome with its own ground — the tab roots.
        case chrome
        /// Ruled into the surface it sits on — Anatomy's muscle panel.
        case inline
    }

    @Binding var selection: AppTab
    var style: Style = .chrome

    @Environment(\.dsChrome) private var windowChrome
    /// The bar's big round button (2026-11-27), set up by the root; absent
    /// in previews and wherever no root hosts it.
    @Environment(TabPrimaryAction.self) private var primary: TabPrimaryAction?
    @Environment(Purchases.self) private var purchases: Purchases?
    /// Whether the banner shows under the rest (`restRow`); absent in
    /// previews.
    @Environment(Ads.self) private var ads: Ads?
    @State private var appeared = false
    @State private var barWidth: CGFloat = 0

    var body: some View {
        if windowChrome.isSidebar {
            // The sidebar does the navigating; the rest and the ad still
            // ride at the foot of the content column, and take no space
            // while neither is showing.
            VStack(spacing: 0) {
                restRow
                AdBanner()
            }
            .frame(maxWidth: .infinity)
            // No bar to hold it: the big button floats over the column's
            // trailing corner, just above the rest and the ad, and takes no
            // height from the content. The guide sits on a Group around the
            // `if`: set inside it, the overlay never saw it, and the button
            // hung below the window's edge, cut off (2026-12-23).
            .overlay(alignment: .topTrailing) {
                Group {
                    if let primary {
                        TabPrimarySlot(primary: primary, purchases: purchases)
                            .padding(.trailing, 20)
                    }
                }
                .alignmentGuide(.top) { $0[.bottom] + 12 }
            }
            // My meals' toast rides above the rest and the ad.
            .savedMealsChromeAnchor()
        } else {
            VStack(spacing: 0) {
                // Every tab root carries the bar, so the running rest rides on it
                // and stays visible whichever tab is open.
                restRow
                // Pinned to the tab bar, below the rest: the rest coming and
                // going never slides the ad under a finger reaching for Skip.
                AdBanner()
                bar
            }
            .savedMealsChromeAnchor()
        }
    }

    /// The running rest, on the ad's ground when the banner shows right
    /// under it (2026-11-30). The rest card floats with clear margins (12pt
    /// beside it and 8pt under it on iPhone; 16pt under it and the column
    /// beside the 480pt pill on iPad), and with the ad's strip below them
    /// the cards scrolling behind showed through right on top of the ad:
    /// the see-through gap the owner asked to close under the ad ("đang
    /// hở"), only above it. Painted, the band runs solid from the rest
    /// card's top down to the bar, and Skip keeps its clear space above the
    /// ad. No rest, no height, nothing drawn.
    private var restRow: some View {
        RestTimerBar()
            .background {
                if ads?.showsBanner == true { DS.ink }
            }
    }

    /// Each tab's width in the strip: fixed, so six tabs overflow a phone
    /// and the strip scrolls sideways (owner, 2026-11-28).
    private static let tabWidth: CGFloat = 66

    private var bar: some View {
        HStack(spacing: 10) {
            // The tabs ride in one rounded strip that swipes left and right;
            // the big button stays put beside it.
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(AppTab.allCases) { tab in
                            let isOn = tab == selection
                            Button {
                                selection = tab
                            } label: {
                                // Each tab root draws its own bar, so the new
                                // tab's icon bounces as its bar appears.
                                TabItemLabel(tab: tab, isOn: isOn, layout: .bar,
                                             bounce: isOn && appeared ? 1 : 0)
                                    .frame(width: Self.tabWidth)
                                    .padding(.vertical, 6)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(tab)
                            .accessibilityLabel(tab.title)
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 6)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .background(Capsule().fill(DS.silver.opacity(0.06)))
                .overlay(Capsule().strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
                .clipShape(Capsule())
                .onAppear { reader.scrollTo(selection, anchor: .center) }
                .onChange(of: selection) { _, tab in
                    withAnimation(.easeOut(duration: 0.25)) { reader.scrollTo(tab, anchor: .center) }
                }
            }
            if let primary {
                // Narrower in a narrow window (Slide Over, 1/3 Split View).
                TabPrimarySlot(primary: primary, purchases: purchases)
                    .frame(width: barWidth > 0 && barWidth < 360 ? 58 : 66)
            }
        }
        .padding(.horizontal, 12)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { barWidth = $0 }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(alignment: .top) {
            Rectangle()
                .fill(DS.silver.opacity(0.08))
                .frame(height: 1)
        }
        .background {
            if style == .chrome {
                DS.chrome
                    .background(.ultraThinMaterial)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .onAppear { appeared = true }
    }
}

/// One tab's glyph and name, as the bottom bar, the sidebar rail or the
/// expanded sidebar draws it. Same symbols and the same silver weights
/// everywhere, so a tab reads the same whichever chrome is showing.
struct TabItemLabel: View {
    enum Placement {
        /// The bottom bar: glyph in a 54×30 capsule over a 10pt name.
        case bar
        /// The sidebar rail: glyph in a 48×40 capsule over a 10pt name.
        case rail
        /// The expanded sidebar: a 46pt row, glyph beside a 15pt name.
        case row
    }

    var tab: AppTab
    var isOn: Bool
    var layout: Placement
    /// The glyph bounces whenever this changes.
    var bounce: Int = 0

    var body: some View {
        switch layout {
        case .bar:
            VStack(spacing: 4) {
                TabGlyph(color: isOn ? DS.silver : DS.silver.opacity(0.45),
                         symbol: tab.symbol(selected: isOn))
                    .symbolEffect(.bounce, value: bounce)
                    .frame(minWidth: 40, idealWidth: 54, maxWidth: 54)
                    .frame(height: 30)
                    .background {
                        if isOn {
                            Capsule().fill(DS.silver.opacity(0.09))
                        }
                    }
                Text(tab.title)
                    .font(.ui(10, isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? DS.silver : DS.silver.opacity(0.45))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        case .rail:
            VStack(spacing: 4) {
                TabGlyph(color: isOn ? DS.silver : DS.silver.opacity(0.45),
                         symbol: tab.symbol(selected: isOn), size: 24)
                    .symbolEffect(.bounce, value: bounce)
                    .frame(width: 48, height: 40)
                    .background {
                        if isOn {
                            Capsule().fill(DS.silver.opacity(0.09))
                        }
                    }
                Text(tab.title)
                    .font(.ui(10, isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? DS.silver : DS.silver.opacity(0.45))
                    // "Allenamento" is as wide as the rail (64pt): the longest
                    // names give a little, so none touches its edges.
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: 56)
            }
        case .row:
            HStack(spacing: 12) {
                TabGlyph(color: isOn ? DS.silver : DS.silver.opacity(0.55),
                         symbol: tab.symbol(selected: isOn), size: 20)
                    .symbolEffect(.bounce, value: bounce)
                Text(tab.title)
                    .font(.ui(15, isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? DS.silver : DS.silver.opacity(0.55))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background {
                if isOn {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DS.silver.opacity(0.09))
                }
            }
        }
    }
}

#Preview("Tab bar · bottom") {
    @Previewable @State var tab: AppTab = .train
    VStack {
        Spacer()
        TabBarView(selection: $tab)
    }
    .environment(RestTimer())
    .environment(Ads(purchases: Purchases()))
    .dsPreview(.phone)
}

#Preview("Tab bar · sidebar") {
    @Previewable @State var tab: AppTab = .train
    VStack {
        Spacer()
        Text("With the sidebar the bar draws only the rest and the ad.")
            .font(.ui(13))
            .foregroundStyle(DS.silver.opacity(0.5))
        Spacer()
        TabBarView(selection: $tab)
    }
    .environment(RestTimer())
    .environment(Ads(purchases: Purchases()))
    .dsPreview(.pad13Portrait940)
}

// MARK: - The big button

/// The tab bar's primary action (2026-11-27, the owner's "lazy thumb"): a
/// big round button at the bar's right end on every tab. Pro members with
/// scans left get "Scan" (the meal scan); everyone else gets "Log", the
/// typed or spoken food log. The root presents what it opens, so it works
/// on every tab.
@Observable
final class TabPrimaryAction {
    enum Mode: Equatable {
        case scan, log

        var symbol: String { self == .scan ? "camera.viewfinder" : "fork.knife" }

        var title: String {
            switch self {
            case .scan: return String(localized: "tab.primary.scan", defaultValue: "Scan",
                                      comment: "The tab bar's big button: scan a meal (Pro)")
            case .log: return String(localized: "tab.primary.log", defaultValue: "Log",
                                     comment: "The tab bar's big button: log food by words")
            }
        }

        var spoken: String {
            switch self {
            case .scan: return String(localized: "Scan a meal", comment: "Today: a short chip that opens the meal scan (Pro); also the scan sheet's title")
            case .log: return String(localized: "Log food", comment: "Today: log a meal by saying or typing what was eaten")
            }
        }
    }

    /// What the root presents. `saveMeal` (2026-11-29): the quick log's
    /// Food tab with the saved meal editor open over it (My meals' popup
    /// with nothing saved yet).
    enum Request: Identifiable, Equatable {
        case scan, log, signIn, consent, saveMeal
        /// The coach chat, a first paid action after a purchase (2026-12-16).
        case coach
        /// The evening's eating check-in, from its reminder (2026-12-24).
        case checkIn
        var id: Self { self }
    }

    var request: Request?
    /// The meal of the day the open sheet logs, from Today's next action
    /// (2026-12-24); nil from the button itself, which goes by the time. It
    /// lasts through the sign-in and consent sheets.
    @ObservationIgnored private(set) var meal: MealSlot?
    /// Signed in or agreed in a gate sheet: the scan opens once it has closed.
    @ObservationIgnored var resumesScan = false
    /// The action picked on the "is on" sheet after a purchase (2026-12-16,
    /// `PurchaseNextStep`), opened once that sheet has closed, or once the
    /// tabs are up when it was bought in onboarding.
    @ObservationIgnored var afterPurchase: PaidAction?

    // My meals (2026-11-29, SavedMealsPopup.swift): the popup a hold on the
    // big button opens, the button's frame in the window it points at, the
    // tops of the bars at the foot of the screen (its toast rides above
    // them, never on the ad), the tops of the ad banners showing (the popup
    // sits above them), and that toast after a meal logged from it.
    var showsMyMeals = false
    var buttonFrame: CGRect = .zero
    var chromeTops: [UUID: CGFloat] = [:]
    var adTops: [UUID: CGFloat] = [:]
    var mealToast: SavedMealToast?

    /// "Scan" while the tier has meal scans and today's aren't used up.
    @MainActor
    static func mode(_ purchases: Purchases?) -> Mode {
        guard AIService.isLive, let purchases, (purchases.tier.ai?.mealScansPerDay ?? 0) > 0,
              !MealScanQuota.exhaustedToday else { return .log }
        return .scan
    }

    @MainActor
    func tap(_ purchases: Purchases?, meal: MealSlot? = nil) {
        self.meal = meal
        switch Self.mode(purchases) {
        case .log:
            request = .log
        case .scan:
            switch AIGate.check(isPremium: true, consent: .meal) {
            case .ready: request = .scan
            case .signIn: request = .signIn
            case .consent: request = .consent
            case .paywall: request = .log
            }
        }
    }

    /// A gate sheet has closed: on to the scan if it was passed.
    @MainActor
    func resume(_ purchases: Purchases?) {
        guard resumesScan else {
            meal = nil
            return
        }
        resumesScan = false
        tap(purchases, meal: meal)
    }

    /// Opens `afterPurchase` if the tier can still use it: the scan through
    /// its gates (the meal consent first), or the coach chat.
    @MainActor
    func openAfterPurchase(_ purchases: Purchases?) {
        guard let action = afterPurchase else { return }
        afterPurchase = nil
        guard request == nil else { return }
        switch action {
        case .mealScan:
            if Self.mode(purchases) == .scan { tap(purchases) }
        case .coach:
            if CoachChat.isAvailable { request = .coach }
        }
    }
}

/// A fixed row at the foot of a tab, right above `TabBarView`, such as
/// Friends' photo buttons. Beside the sidebar the Log button floats over the
/// column's trailing corner, 20 to 74pt in, and would take the taps meant for
/// the row's end: the row stops 12pt short of it (2026-12-23).
private struct ClearOfLogButton: ViewModifier {
    let rowWidth: CGFloat
    let inset: CGFloat
    let hasButton: Bool

    @Environment(\.dsChrome) private var chrome
    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        content.padding(.trailing, hasButton && chrome.isSidebar
            ? max(0, 86 - inset - max(0, layout.containerWidth - rowWidth) / 2) : 0)
    }
}

extension View {
    /// For the content of a row centred in the column, at most `rowWidth`
    /// wide with `inset` at its sides; goes inside both. `hasButton` is false
    /// where the same row is shown in a sheet.
    func clearOfLogButton(rowWidth: CGFloat, inset: CGFloat, hasButton: Bool = true) -> some View {
        modifier(ClearOfLogButton(rowWidth: rowWidth, inset: inset, hasButton: hasButton))
    }
}

/// The big button, kept in step with the scan quota: the quota lives in
/// UserDefaults (`MealScanQuota`), read here through `@AppStorage` so a scan
/// that uses the last one turns "Scan" into "Log" at once, and a new day
/// (`.NSCalendarDayChanged`) turns it back.
private struct TabPrimarySlot: View {
    var primary: TabPrimaryAction
    var purchases: Purchases?

    @AppStorage(MealScanQuota.dayKey) private var quotaDay = ""
    @AppStorage(MealScanQuota.remainingKey) private var quotaLeft = -1
    @State private var dayTick = 0
    /// For the meal it's time for (2026-11-29): optional, so the bar still
    /// draws where a preview leaves the stores out.
    @Environment(DailyStore.self) private var daily: DailyStore?
    @Environment(Paywall.self) private var paywall: Paywall?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// One of Today's sheets is up over the bar (`TodayView`).
    @Environment(\.todaySheetUp) private var todaySheetUp

    var body: some View {
        // Read so a change redraws the button; `mode` reads the store itself.
        let _ = (quotaDay, quotaLeft, dayTick)
        // A tick at each minute, so the button starts and stops breathing
        // as a meal window opens or closes, like the food card's tiles.
        TimelineView(.everyMinute) { context in
            TabPrimaryButton(mode: TabPrimaryAction.mode(purchases), mealTime: isMealTime(at: context.date),
                             breathes: breathes, holdOpen: primary.showsMyMeals,
                             focusMovesOn: primary.mealToast != nil || primary.request != nil || paywall?.reason != nil,
                             onHold: daily == nil ? nil : {
                                 // My meals' popup, unless a sheet or the paywall is up.
                                 primary.openMyMeals(blocked: paywall?.reason != nil || todaySheetUp)
                             },
                             action: { primary.tap(purchases) })
        }
        // Where the popup points (SavedMealsPopup.swift).
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            if primary.buttonFrame != frame { primary.buttonFrame = frame }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            dayTick += 1
        }
    }

    /// It's a meal's time and it isn't logged yet: its place on Today's line
    /// breathes, and so does this button, on every tab (owner 2026-11-29),
    /// by the same rule (`MealSchedule.due`).
    private func isMealTime(at date: Date) -> Bool {
        guard let daily else { return false }
        var now = date
        #if DEBUG
        // `-meal.clock HH:MM`, as the food card reads it.
        if let pretend = MealSchedule.pretendClock(on: now) { now = pretend }
        #endif
        return MealSchedule.shared.due(at: now, meals: daily.meals, line: daily.routine.line) != nil
    }

    /// May move now: motion allowed, the app active, and nothing over the
    /// bar (the scan or log it opens, the paywall, one of Today's sheets).
    private var breathes: Bool {
        !reduceMotion && scenePhase == .active && primary.request == nil && paywall?.reason == nil && !todaySheetUp
            && !primary.showsMyMeals
    }
}

struct TabPrimaryButton: View {
    var mode: TabPrimaryAction.Mode
    /// A meal's time and not logged (`TabPrimarySlot`): the round button
    /// breathes in step with the food card's tile (`MealFocusBreathing`).
    var mealTime = false
    /// May move now; otherwise a steady, slightly larger button.
    var breathes = false
    /// My meals' popup is up (2026-11-29): a hold that ended off the button
    /// is forgotten once it closes, and VoiceOver comes back to the button
    /// unless the popup closed into something VoiceOver goes to instead
    /// (`focusMovesOn`: its toast's Undo after a meal logged, the quick log,
    /// the paywall).
    var holdOpen = false
    var focusMovesOn = false
    /// A press and hold of about 0.4 s (2026-11-29, My meals): opens the
    /// saved meals' popup; true when it opened, and then the touch that held
    /// it never also taps. Also the button's "My meals" VoiceOver action.
    var onHold: (() -> Bool)? = nil
    var action: () -> Void

    @State private var taps = 0
    @State private var holds = 0
    /// A hold opened the popup: the release that ends it isn't a tap.
    @State private var held = false
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AccessibilityFocusState private var voiceOverFocus: Bool

    var body: some View {
        Button {
            if held {
                held = false
                return
            }
            taps += 1
            action()
        } label: {
            VStack(spacing: 3) {
                StyledSymbol(name: mode.symbol, size: 22, weight: .bold)
                    .foregroundStyle(DS.ink)
                    .symbolEffect(.bounce, value: taps)
                    .frame(width: 54, height: 54)
                    // Black (the app's primary ink), like its other main
                    // buttons, for a calmer, premium look (owner 2026-11-28).
                    .background(Circle().fill(DS.silver))
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
                    .modifier(MealFocusBreathing(isFocused: mealTime, moves: breathes))
                Text(mode.title)
                    .font(.ui(10.5, .bold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .fixedSize()
            }
            // Stays inside the bar: rising over its line put the button on the
            // ad banner's own button (AdMob accidental-click risk, 2026-11-28).
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(LongPressGesture(minimumDuration: 0.4).onEnded { _ in
            guard let onHold, onHold() else { return }
            held = true
            holds += 1
        }, including: onHold == nil ? .subviews : .all)
        .onChange(of: holdOpen) { _, open in
            guard !open else { return }
            held = false
            if voiceOver && !focusMovesOn {
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    voiceOverFocus = true
                }
            }
        }
        .accessibilityFocused($voiceOverFocus)
        .accessibilityLabel(mode.spoken)
        .accessibilityValue(mealTime ? String(localized: "Meal time", comment: "VoiceOver: the tab bar's big Log or Scan button while it breathes, at a meal's time that isn't logged yet") : "")
        .accessibilityActions {
            if let onHold {
                Button(SavedMealsPopupText.myMeals) { _ = onHold() }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: taps)
        .sensoryFeedback(.impact(weight: .medium), trigger: holds)
    }
}
