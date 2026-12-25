//
//  BalanceSheet.swift
//  GymWorkout
//
//  "How your score works", behind "How it's calculated" on Progress's Eat ·
//  Sleep · Train page (the owner's pick "A · Ba vòng", 2026-12-24): the
//  three rings and the sum they make, what to do now, what each part is made
//  of, the last 7 days, and the rows that ask MUSQ, pause the week and open
//  the details. Colours say how things stand and nothing else: grey, nothing
//  known; orange, not enough yet; green, enough.
//
//  Nothing here is saved but the pause and the check-ins the member makes.
//

import SwiftUI

struct BalanceSheet: View {
    let balance: Balance
    let goal: FitnessGoal?
    let onAction: (BalanceAction) -> Void
    /// Gets the final question text; nil leaves Ask MUSQ out.
    let onAskAI: ((String) -> Void)?

    /// The column on an iPad.
    static let maxWidth: CGFloat = 640

    @Environment(\.dismiss) private var dismiss
    /// The presenting window's tier: the sheet's own is resolved inside.
    @Environment(\.dsLayout) private var layout
    /// Optional, so the sheet still draws where a caller leaves them out:
    /// the pause and the in-sheet check-ins need the log.
    @Environment(DailyStore.self) private var daily: DailyStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(WorkoutStore.self) private var store: WorkoutStore?

    /// Off each time the sheet opens: sleep leaves the phone only in a
    /// question it was turned on for.
    @State private var includesSleep = false
    @State private var showsCheckIn = false
    @State private var showsSleepEstimate = false

    var body: some View {
        NavigationStack {
            BalanceSheetHome(balance: balance, canAsk: onAskAI != nil, close: { dismiss() }, perform: perform)
                .navigationDestination(for: BalanceSheetPage.self) { page in
                    switch page {
                    case .ask:
                        BalanceAskPage(balance: balance, goal: goal, includesSleep: $includesSleep) { question in
                            afterDismiss { onAskAI?(question) }
                        }
                    case .details:
                        BalanceDetailsPage(asksMUSQ: onAskAI != nil)
                    }
                }
        }
        .tint(DS.silver)
        // The rest timer stays with the pages under the sheet.
        .restTimerInsetSuppressed()
        .sheet(isPresented: $showsCheckIn) {
            EatCheckInSheet()
                .environment(daily)
                .environment(store)
                .environment(health)
        }
        .sheet(isPresented: $showsSleepEstimate) {
            SleepEstimateSheet()
                .environment(daily)
        }
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    /// Check-ins open on top of this sheet, which then shows the new
    /// numbers; starting a workout and asking MUSQ close it, and the caller
    /// switches tabs or opens the chat once it's gone; the rest (water, the
    /// bedtime reminder, connecting Health) go to the caller with the sheet
    /// still up.
    private func perform(_ action: BalanceAction) {
        switch action.kind {
        case .checkIn where daily != nil:
            showsCheckIn = true
        case .sleepEstimate where daily != nil:
            showsSleepEstimate = true
        case .startWorkout:
            afterDismiss { onAction(action) }
        case .none:
            break
        default:
            onAction(action)
        }
    }

    /// Closes the sheet and hands `work` to the caller, which runs what it
    /// presents once the sheet is gone (`BalanceSheetHost.runNext`).
    private func afterDismiss(_ work: () -> Void) {
        dismiss()
        work()
    }
}

// MARK: - The page

private struct BalanceSheetHome: View {
    let balance: Balance
    let canAsk: Bool
    let close: () -> Void
    let perform: (BalanceAction) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(DailyStore.self) private var daily: DailyStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(WorkoutStore.self) private var store: WorkoutStore?

    /// The parts unfolded.
    @State private var opened: Set<BalancePillar>
    @AccessibilityFocusState private var focused: BalancePillar?

    init(balance: Balance, canAsk: Bool, close: @escaping () -> Void, perform: @escaping (BalanceAction) -> Void) {
        self.balance = balance
        self.canAsk = canAsk
        self.close = close
        self.perform = perform
        // The lowest part at first; with nothing scored, the one the next
        // step is about.
        let lowest = balance.scored.min { ($0.score ?? 0, $0.pillar.tieOrder) < ($1.score ?? 0, $1.pillar.tieOrder) }
        let first = balance.lever ?? lowest?.pillar ?? balance.action?.pillar
        _opened = State(initialValue: first.map { [$0] } ?? [])
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(showsIndicators: false) {
                BalanceColumn {
                    BalanceSumCard(balance: balance) { open($0, reader) }
                    actionCard
                    heading(String(localized: "What the score is made of", comment: "Balance sheet: the heading over Eat, Sleep and Train, each with what its score is made of"))
                    ForEach(balance.inOrder, id: \.pillar) { part in
                        partCard(part)
                    }
                    if !balance.notes.isEmpty {
                        BalanceTextCard(title: String(localized: "Worth knowing", comment: "Balance sheet: evidence notes"), texts: balance.notes)
                    }
                    heading(String(localized: "Last 7 days", comment: "Balance sheet: the habit grid's title"))
                    BalanceWeekGrid(balance: balance)
                    more
                    footnote
                }
            }
        }
        .balanceTitleBar(String(localized: "How your score works", comment: "Title of the sheet that explains the Eat · Sleep · Train score"),
                         button: String(localized: "Done"), maxWidth: BalanceSheet.maxWidth, close: close)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func heading(_ text: String) -> some View {
        SheetHeading(text)
            .padding(.horizontal, 6)
            .padding(.top, 12)
    }

    private var footnote: some View {
        Text("Worked out on this device. Not a medical score.", comment: "Balance sheet: the small line at the end")
            .goalFont(layout.value(12, 13))
            .foregroundStyle(ProgressTone.text2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.top, 8)
    }

    // MARK: What to do

    @ViewBuilder
    private var actionCard: some View {
        let action = balance.paused ? nil : balance.action
        let offers = balance.inOrder.filter(\.isScored).compactMap { offer(for: $0) }
        if action != nil || !offers.isEmpty {
            BalanceActionCard(action: action, canRise: balance.score.map { $0 < 100 } ?? false, offers: offers, perform: perform)
        }
    }

    /// A part's own way in (`BalanceKit.invitation`, at any hour here), left
    /// out when the card's main action is the same.
    private func offer(for part: PillarScore) -> BalanceAction? {
        let input = BalanceBuilder.todayInputs(store: store, daily: daily, health: health)
        guard let offer = BalanceKit.invitation(for: part, today: input, health: health), offer.buttonTitle != nil else { return nil }
        if !balance.paused, let action = balance.action, action.pillar == offer.pillar, action.kind == offer.kind {
            return nil
        }
        return offer
    }

    // MARK: Parts

    private func partCard(_ part: PillarScore) -> some View {
        BalancePartCard(part: part, paused: balance.paused, isOpen: opened.contains(part.pillar),
                        saidAbove: balance.paused ? nil : balance.action?.text,
                        offer: part.isScored ? nil : offer(for: part), focus: $focused,
                        toggle: { toggle(part.pillar) }, perform: perform)
            // A little air over the card once it's under the title.
            .padding(.top, 12)
            .id(Self.anchor(part.pillar))
            .padding(.top, -12)
    }

    private static func anchor(_ pillar: BalancePillar) -> String { "balance.part.\(pillar.rawValue)" }

    private func toggle(_ pillar: BalancePillar) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) {
            if opened.contains(pillar) { opened.remove(pillar) } else { opened.insert(pillar) }
        }
    }

    /// A ring leads to its part, unfolded.
    private func open(_ pillar: BalancePillar, _ reader: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.35)) {
            opened.insert(pillar)
            reader.scrollTo(Self.anchor(pillar), anchor: .top)
        }
        focused = pillar
    }

    // MARK: More

    private var more: some View {
        VStack(spacing: 0) {
            if canAsk {
                NavigationLink(value: BalanceSheetPage.ask) {
                    link(String(localized: "Ask MUSQ how to raise it", comment: "Balance sheet: the row, and the title of its page, that asks the AI coach how to raise the Eat · Sleep · Train score"),
                         String(localized: "See the question before it's sent", comment: "Balance sheet: the small line under Ask MUSQ how to raise it"))
                }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight, radius: 14)
                ProgressRule(inset: 0)
            }
            if let daily {
                let calendar = Calendar.current
                let week = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? calendar.startOfDay(for: Date())
                Toggle(isOn: Binding(get: { daily.isPaused(week: week) },
                                     set: { daily.setPaused($0, week: week) })) {
                    BalanceRowWords(title: String(localized: "Pause this week"),
                                    detail: String(localized: "When you're ill, away or taking it easy", comment: "Balance sheet: the small line under Pause this week"))
                }
                .tint(ProgressTone.reached)
                .padding(.vertical, 10)
                .frame(minHeight: layout.value(66, 74))
                ProgressRule(inset: 0)
            }
            NavigationLink(value: BalanceSheetPage.details) {
                link(String(localized: "Details and sources", comment: "Balance sheet: the row, and the title of its page, with how the Eat · Sleep · Train score is worked out and the research behind it"), nil)
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 14)
        }
        .padding(.horizontal, layout.value(16, 20))
        .progressCard()
    }

    private func link(_ title: String, _ detail: String?) -> some View {
        HStack(spacing: 12) {
            BalanceRowWords(title: title, detail: detail)
                .frame(maxWidth: .infinity, alignment: .leading)
            ProgressChevron(size: 13)
        }
        .padding(.vertical, 10)
        .frame(minHeight: detail == nil ? layout.value(56, 64) : layout.value(66, 74))
        .contentShape(Rectangle())
    }
}
