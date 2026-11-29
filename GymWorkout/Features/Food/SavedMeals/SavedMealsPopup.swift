//
//  SavedMealsPopup.swift
//  GymWorkout
//
//  My meals from the tab bar (2026-11-29, the owner: holding the big Log
//  button brings the saved meals up). A press and hold on the big Log or
//  Scan button, on every tab and on iPad's floating button, opens a light
//  card just above the button: "Log to Dinner" (the meal it is time for),
//  the saved meals as photo cards in a row that scrolls sideways (ranked and
//  badged as the quick log's row ranks them, `SavedMealSuggestions`), and
//  "Open Quick log" under them. A tap on a card logs it to that meal, plays
//  its stamp, closes the card and shows "Logged Beef pho · Undo" just above
//  the bars at the foot of the screen, whichever tab is open.
//
//  - The rest of the screen dims, the button showing through a ring, and a
//    tap anywhere on it only closes the card: it never reaches what's under
//    it, above all the ad banner right above the bar (AdMob's rule on
//    accidental clicks). With an ad showing, the card sits above it, so none
//    of its buttons is ever where the ad is (`adTops`).
//  - The toast rides above the bars at the foot of each screen (the tops
//    they report, `savedMealsChromeAnchor`), so it never sits on the ad.
//  - The short tap stays the button's own (the log or the scan); a hold
//    never also taps it, and opens nothing while a sheet or the paywall is
//    up (`TabPrimaryButton`). VoiceOver: the button's "My meals" action
//    opens it; the card is modal and the escape gesture closes it. A meal
//    logged from it puts VoiceOver on the toast's Undo, which says what was
//    logged; closed any other way, VoiceOver goes back to the button.
//  - With no saved meals yet the card says so, and "Save a meal" opens the
//    quick log's Food tab straight into the saved meal editor.
//  - Reduce Motion: the card fades in and out instead of growing out of the
//    button.
//
//  The state lives on the root's `TabPrimaryAction` (one per window), the
//  overlay on the root (`savedMealsPopupHost`), above the tabs and below
//  the root's sheets.
//

import SwiftUI

// MARK: - State

/// A meal just logged from the popup, for the root toast's Undo.
struct SavedMealToast: Identifiable, Equatable {
    let id = UUID()
    /// The meal logged, which Undo takes back with its photo copy.
    var mealID: UUID
    var text: String
}

extension TabPrimaryAction {
    /// Opens the popup (a hold on the big button, its VoiceOver action):
    /// false, and nothing opened, while one of the root's sheets is up or
    /// `blocked` (the paywall, one of Today's sheets).
    func openMyMeals(blocked: Bool) -> Bool {
        guard !blocked, request == nil, !showsMyMeals else { return false }
        showsMyMeals = true
        return true
    }
}

// MARK: - Root overlay

extension View {
    /// The popup and its toast over the whole window (RootView, inside the
    /// environment the tabs get).
    func savedMealsPopupHost() -> some View {
        modifier(SavedMealsPopupHost())
    }

    /// Reports the top of the bars at the foot of a screen (the tab bar
    /// with its rest and ad, Today's dock with its ad), which the popup's
    /// toast rides above.
    func savedMealsChromeAnchor() -> some View {
        modifier(SavedMealsChromeAnchor())
    }

    /// Reports the top of an ad banner while it shows, which the popup sits
    /// above (`AdBanner`).
    func savedMealsAdAnchor() -> some View {
        modifier(SavedMealsChromeAnchor(isAd: true))
    }
}

/// Reports its bars' top while they're on screen. A page pushed over the
/// tab, or a full-screen cover, takes it away (`onDisappear`); coming back
/// puts the last top back (review 2026-11-29): the bars hadn't moved, so no
/// geometry change reported them again, and the toast then rode on the bare
/// button's top, over the ad right above the bar.
private struct SavedMealsChromeAnchor: ViewModifier {
    /// An ad banner's top (`adTops`) rather than the bars' (`chromeTops`).
    var isAd = false

    @Environment(TabPrimaryAction.self) private var primary: TabPrimaryAction?
    /// Its own key, so a screen going away never takes the next one's.
    @State private var key = UUID()
    /// The top last measured, put back when the bars show again.
    @State private var lastTop: CGFloat?

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top in
                lastTop = top
                report(top)
            }
            .onAppear {
                if let lastTop { report(lastTop) }
            }
            .onDisappear { report(nil) }
    }

    private func report(_ top: CGFloat?) {
        guard let primary else { return }
        if isAd {
            if primary.adTops[key] != top { primary.adTops[key] = top }
        } else if primary.chromeTops[key] != top {
            primary.chromeTops[key] = top
        }
    }
}

private struct SavedMealsPopupHost: ViewModifier {
    @Environment(TabPrimaryAction.self) private var primary
    @Environment(DailyStore.self) private var daily
    @Environment(Paywall.self) private var paywall
    @Environment(Ads.self) private var ads: Ads?
    @Environment(\.dsChrome) private var windowChrome
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    /// VoiceOver goes to the toast's Undo once the card has closed.
    @AccessibilityFocusState private var undoFocused: Bool

    func body(content: Content) -> some View {
        content
            .overlay { overlay }
            // A sheet coming up (a link, the paywall) or the app leaving
            // takes the card down with it.
            .onChange(of: primary.request) { _, request in
                if request != nil { close() }
            }
            .onChange(of: paywall.reason) { _, reason in
                if reason != nil { close() }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { close() }
            }
            .task(id: primary.mealToast?.id) {
                guard let toast = primary.mealToast else { return }
                if voiceOver {
                    // Once the card has gone (its cards took VoiceOver's
                    // focus with them, cutting off an announcement made as
                    // it closed), VoiceOver lands on Undo, which says what
                    // was logged ("Undo: Logged Beef pho") and is in reach
                    // (review 2026-11-29).
                    do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
                    undoFocused = true
                }
                // A newer toast, or the Undo itself, cancels this wait; a
                // cancelled wait must not clear the newer toast.
                do { try await Task.sleep(for: .seconds(voiceOver ? 10 : 4)) } catch { return }
                if primary.mealToast?.id == toast.id {
                    withAnimation(.easeOut(duration: 0.25)) { primary.mealToast = nil }
                }
            }
    }

    private var overlay: some View {
        GeometryReader { proxy in
            let window = proxy.frame(in: .global)
            ZStack {
                if primary.showsMyMeals {
                    dim(window: window)
                        .transition(.opacity)
                    popup(window: window)
                        .transition(reduceMotion ? .opacity
                                    : .scale(scale: 0.86, anchor: .bottomTrailing).combined(with: .opacity))
                        .zIndex(1)
                }
                if let toast = primary.mealToast, !primary.showsMyMeals {
                    // A short rise, not `.move`: the view is the window's
                    // size, so `.move` slid the toast up from below the
                    // screen across the bar and the ad (review 2026-11-29).
                    toastView(toast, window: window)
                        .transition(reduceMotion ? .opacity : .offset(y: 24).combined(with: .opacity))
                        .zIndex(2)
                }
            }
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.34, bounce: 0.18),
                       value: primary.showsMyMeals)
            .animation(.easeOut(duration: 0.25), value: primary.mealToast)
        }
        .ignoresSafeArea()
    }

    /// The window dimmed, the big button showing through a ring; a tap
    /// anywhere on it closes the card and goes no further.
    private func dim(window: CGRect) -> some View {
        let button = primary.buttonFrame.offsetBy(dx: -window.minX, dy: -window.minY)
        return Rectangle()
            .fill(Color.black.opacity(scheme == .dark ? 0.55 : 0.32))
            .overlay {
                if button.width > 0 {
                    Circle()
                        .frame(width: 70, height: 70)
                        .position(x: button.midX, y: button.minY + 27)
                        .blendMode(.destinationOut)
                }
            }
            .compositingGroup()
            .contentShape(Rectangle())
            .onTapGesture { close() }
            .accessibilityHidden(true)
    }

    /// The card, its bottom just above the button and its trailing edge
    /// over the button's, inside the window's edges; with an ad banner
    /// showing above the button (right over the bar, or over Today's dock),
    /// above that banner instead. Over it, the card's "Open Quick log" sat
    /// exactly on the ad, so a tap aimed there while the card wasn't up (a
    /// hold made while a sheet was still closing opened nothing) opened the
    /// ad (QA 2026-11-29, AdMob's rule on accidental clicks): nothing of the
    /// card is ever where the ad is.
    private func popup(window: CGRect) -> some View {
        let button = primary.buttonFrame.offsetBy(dx: -window.minX, dy: -window.minY)
        let width = min(400, window.width - 24)
        let anchored = button.width > 0
        let trailing = anchored ? min(max(button.maxX, width + 12), window.width - 12) : window.width - 12
        // The banners above the button (iPad's floating button sits above
        // its column's banner already).
        let adTop = primary.adTops.values.map { $0 - window.minY }.filter { $0 < button.minY }.min()
        let bottom = anchored ? min(button.minY, adTop ?? .infinity) - 10 : window.height - 120
        return SavedMealsPopup(width: width,
                               onClose: close,
                               onLogged: { entry in
                                   close()
                                   let text = String(localized: "Logged \(entry.title)", comment: "Quick log toast: Logged Chicken rice")
                                   // VoiceOver hears it on the toast's Undo (`undoFocused`).
                                   primary.mealToast = SavedMealToast(mealID: entry.id, text: text)
                               },
                               onOpenQuickLog: {
                                   close()
                                   primary.request = .log
                               },
                               onSaveMeal: {
                                   close()
                                   primary.request = .saveMeal
                               })
            .frame(width: width)
            .padding(.trailing, window.width - trailing)
            .padding(.bottom, max(window.height - bottom, 0))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }

    /// "Logged Beef pho · Undo", above the bars at the foot of the screen.
    private func toastView(_ toast: SavedMealToast, window: CGRect) -> some View {
        let top = toastTop(window: window) - window.minY
        return SavedMealsUndoToast(text: toast.text, undoFocus: $undoFocused) {
            withAnimation(.easeOut(duration: 0.2)) {
                daily.undoMeal(id: toast.mealID)
                primary.mealToast = nil
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, max(window.height - top, 0) + 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    /// The top of the bars the toast rides above, in the window: the
    /// highest the screens report (`savedMealsChromeAnchor`), and the big
    /// button's. With none reported (a page pushed over the tab since the
    /// card closed), never the bare button's top on the bottom bar, where
    /// the ad sits right above the bar: a banner's height higher, so it
    /// can't land on one whatever shows now.
    private func toastTop(window: CGRect) -> CGFloat {
        let button = primary.buttonFrame
        let tops = Array(primary.chromeTops.values)
        guard tops.isEmpty else { return (tops + (button.height > 0 ? [button.minY] : [])).min() ?? window.maxY - 100 }
        guard button.height > 0 else { return window.maxY - 100 }
        // The sidebar's button floats above its rest and ad already.
        guard !windowChrome.isSidebar else { return button.minY }
        let banner = ads.map { $0.showsBanner ? $0.bannerHeight + 6 : 0 } ?? 0
        return button.minY - 8 - banner
    }

    private func close() {
        guard primary.showsMyMeals else { return }
        primary.showsMyMeals = false
    }
}

// MARK: - The card

/// The popup's card: "Log to Dinner", the saved meals as photo cards that
/// scroll sideways, "Open Quick log". With none saved yet, an invitation and
/// "Save a meal".
struct SavedMealsPopup: View {
    var width: CGFloat
    var onClose: () -> Void
    /// After a card logged its meal (and its stamp played): the host closes
    /// the card and shows the toast.
    var onLogged: (MealEntry) -> Void
    var onOpenQuickLog: () -> Void
    var onSaveMeal: () -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    /// The meal and the order as the card opened: a card tapped stays where
    /// it was while its stamp plays.
    @State private var slot: MealSlot?
    @State private var ranked: [SavedMealSuggestion] = []
    @State private var stamps: [UUID: Int] = [:]
    /// Bumped as a card logs its meal, for the success haptic.
    @State private var logged = 0
    /// A card was tapped: the card is on its way down.
    @State private var closing = false

    var body: some View {
        let slot = slot ?? SavedMealSuggestions.targetSlot(sheetSlot: nil, meals: daily.meals)
        let suggestions = shown(for: slot)
        VStack(alignment: .leading, spacing: 12) {
            header(slot, empty: daily.savedMeals.isEmpty)
            if daily.savedMeals.isEmpty {
                emptyState
            } else {
                cards(suggestions, slot: slot)
            }
            Hairline(opacity: 0.08)
                .padding(.horizontal, 14)
            openQuickLogRow
        }
        .padding(.top, 14)
        .padding(.bottom, 6)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(DS.surfaceRaised)
            .shadow(color: .black.opacity(scheme == .dark ? 0.5 : 0.18), radius: 24, y: 10))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .sensoryFeedback(.success, trigger: logged)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onClose() }
        .onAppear {
            let now = SavedMealSuggestions.targetSlot(sheetSlot: nil, meals: daily.meals)
            self.slot = now
            ranked = SavedMealSuggestions.ranked(daily.savedMeals, for: now, meals: daily.meals)
            AccessibilityNotification.ScreenChanged(nil).post()
        }
    }

    /// The order the card opened with; a meal saved since goes first, one
    /// deleted since goes.
    private func shown(for slot: MealSlot) -> [SavedMealSuggestion] {
        let live = SavedMealSuggestions.ranked(daily.savedMeals, for: slot, meals: daily.meals)
        guard !ranked.isEmpty else { return live }
        let order = ranked.map(\.id)
        let byID = Dictionary(live.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let fresh = live.filter { !order.contains($0.id) }
        return fresh + ranked.compactMap { frozen in
            // The order and the badge as opened, the meal as it is now.
            guard var now = byID[frozen.id] else { return nil }
            now.badge = frozen.badge
            now.isTop = frozen.isTop
            return now
        }
    }

    private func header(_ slot: MealSlot, empty: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: empty ? "bookmark.fill" : slot.symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(FoodPalette.energyEnd)
                .frame(width: 30, height: 30)
                .background(Circle().fill(FoodPalette.energyEnd.opacity(0.14)))
                .accessibilityHidden(true)
            Text(empty ? SavedMealsPopupText.myMeals : SavedMealsPopupText.logTo(slot))
                .font(.ui(16.5, .bold))
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(DS.silver.opacity(0.08)))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Close"))
        }
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .padding(.top, -6)
        .padding(.bottom, -6)
    }

    /// The cards, sized from the card's width so a fourth peeks at its edge
    /// on any phone (`SavedMealCard.width(forRow:)`; down to 92 pt here, where
    /// a 100 pt floor left an SE 7 pt of it), made lazily, snapping card by
    /// card.
    private func cards(_ suggestions: [SavedMealSuggestion], slot: MealSlot) -> some View {
        let cardWidth = SavedMealCard.width(forRow: width, leading: 14, minimum: 92)
        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: SavedMealCard.spacing) {
                ForEach(suggestions) { suggestion in
                    let badge = suggestion.isTop ? suggestion.badge : nil
                    Button {
                        log(suggestion.meal, slot: slot)
                    } label: {
                        SavedMealCard(meal: suggestion.meal, badge: badge, highlighted: suggestion.isTop,
                                      stamp: stamps[suggestion.id] ?? 0, width: cardWidth)
                    }
                    .buttonStyle(SavedMealCardPressStyle())
                    .disabled(closing)
                    .accessibilityLabel(SavedMealText.spoken(suggestion.meal, badge: badge))
                    .accessibilityHint(SavedMealsPopupText.logsTo(slot))
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, 4)
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, 14, for: .scrollContent)
        // As tall as the cards: a lazy stack takes all the height it's
        // offered, which stretched the card to the top of the screen.
        .fixedSize(horizontal: false, vertical: true)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No saved meals yet. Save meals you eat often and log them in one tap.",
                 comment: "The tab bar's My meals popup with nothing saved yet")
                .font(.ui(14))
                .foregroundStyle(DS.silver.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onSaveMeal) {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                    Text(SavedMealText.addTitle)
                        .font(.ui(15, .semibold))
                }
                .foregroundStyle(DS.ink)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DS.silver))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(SavedMealCardPressStyle())
            .accessibilityHint(String(localized: "Opens the quick log to save a meal", comment: "VoiceOver hint on Save a meal in the tab bar's My meals popup"))
        }
        .padding(.horizontal, 14)
    }

    private var openQuickLogRow: some View {
        Button(action: onOpenQuickLog) {
            HStack(spacing: 10) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text(SavedMealsPopupText.openQuickLog)
                    .font(.ui(15, .semibold))
                    .foregroundStyle(DS.silver)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.4))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
    }

    /// Logs the meal to the meal the card is for, plays its stamp, then
    /// hands over to the host (the card closes, the toast shows).
    private func log(_ meal: SavedMeal, slot: MealSlot) {
        guard !closing else { return }
        closing = true
        let entry = daily.logSavedMeal(meal, slot: slot)
        stamps[meal.id, default: 0] += 1
        logged += 1
        Task {
            // A beat for the stamp to land before the card goes.
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 250 : 520))
            onLogged(entry)
        }
    }
}

/// A card pressed in: a touch smaller, like the bottle tiles.
struct SavedMealCardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// "Logged Beef pho · Undo", built like water's Undo toast on Today.
/// `undoFocus`: where the host moves VoiceOver to its Undo.
struct SavedMealsUndoToast: View {
    var text: String
    var undoFocus: AccessibilityFocusState<Bool>.Binding
    var onUndo: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(FoodPalette.energyStart)
                .accessibilityHidden(true)
            // A long meal name wraps rather than losing its end.
            Text(text)
                .font(.ui(14.5, .semibold))
                .foregroundStyle(DS.silver)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            Button(action: onUndo) {
                Text("Undo")
                    .font(.ui(14.5, .semibold))
                    .foregroundStyle(DS.silver)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(Capsule().fill(DS.silver.opacity(0.10)))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Undo: \(text)", comment: "VoiceOver: undo the last quick log"))
            .accessibilityFocused(undoFocus)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 4)
        .frame(minHeight: 52)
        .frame(maxWidth: 440)
        .background(Capsule().fill(DS.surfaceRaised)
            .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.12), radius: 18, y: 6))
        .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Words

enum SavedMealsPopupText {
    /// The big button's VoiceOver action, and the popup's title with nothing
    /// saved.
    static var myMeals: String {
        String(localized: "My meals", comment: "The member's saved meals (Bữa của tôi): the tab bar's popup title with none saved, and the big button's VoiceOver action that opens it")
    }

    static var openQuickLog: String {
        String(localized: "Open Quick log", comment: "The tab bar's My meals popup: opens the quick log's Food tab")
    }

    /// "Log to Dinner": the popup's title, the meal its cards log to.
    static func logTo(_ slot: MealSlot) -> String {
        switch slot {
        case .breakfast: return String(localized: "Log to Breakfast", comment: "The tab bar's My meals popup title: a tap on a saved meal logs it to breakfast")
        case .lunch: return String(localized: "Log to Lunch", comment: "The tab bar's My meals popup title: a tap on a saved meal logs it to lunch")
        case .dinner: return String(localized: "Log to Dinner", comment: "The tab bar's My meals popup title: a tap on a saved meal logs it to dinner")
        case .snack: return String(localized: "Log as a snack", comment: "The tab bar's My meals popup title: a tap on a saved meal logs it as a snack")
        }
    }

    /// VoiceOver hint on a card in the popup.
    static func logsTo(_ slot: MealSlot) -> String {
        switch slot {
        case .breakfast: return String(localized: "Logs it to breakfast", comment: "VoiceOver hint on a saved meal's card in the tab bar's popup")
        case .lunch: return String(localized: "Logs it to lunch", comment: "VoiceOver hint on a saved meal's card in the tab bar's popup")
        case .dinner: return String(localized: "Logs it to dinner", comment: "VoiceOver hint on a saved meal's card in the tab bar's popup")
        case .snack: return String(localized: "Logs it as a snack", comment: "VoiceOver hint on a saved meal's card in the tab bar's popup")
        }
    }
}
