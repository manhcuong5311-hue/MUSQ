//
//  BalanceDoor.swift
//  GymWorkout
//
//  Balance's sheet and what its buttons lead to (2026-12-24). It opened from
//  the card on Today until the new Today; now it is what's behind "How it's
//  calculated" on Progress's Eat · Sleep · Train page. The check-ins open on
//  the sheet itself; what opens a chat, an alert or another tab waits for it
//  to close, since a sheet can't open while another is up.
//

import SwiftUI

/// A question for Ask MUSQ, put in the chat's field and never sent until the
/// member taps Send there; nil opens the chat as it is.
struct CoachQuestion: Identifiable {
    let id = UUID()
    let text: String?
}

extension EnvironmentValues {
    /// Opens the coach chat over the tab, with a question in its field; nil
    /// where the AI features aren't live.
    @Entry var askCoach: ((String) -> Void)?
}

extension View {
    /// The coach chat for the pages under this one (`askCoach`).
    func coachChatHost() -> some View {
        modifier(CoachChatHost())
    }

    func balanceSheet(isPresented: Binding<Bool>) -> some View {
        modifier(BalanceSheetHost(isPresented: isPresented))
    }
}

private struct CoachChatHost: ViewModifier {
    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @State private var question: CoachQuestion?

    func body(content: Content) -> some View {
        content
            .environment(\.askCoach, CoachChat.isAvailable ? { question = CoachQuestion(text: $0) } : nil)
            .sheet(item: $question) { question in
                CoachChatView(initialQuestion: question.text)
                    .environment(store)
                    .environment(purchases)
            }
    }
}

private struct BalanceSheetHost: ViewModifier {
    @Binding var isPresented: Bool

    private enum Next {
        case train
        case ask(String)
        /// Notifications are off: the alert can't show over the sheet.
        case deniedNote
    }

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(Purchases.self) private var purchases
    @Environment(\.askCoach) private var askCoach
    @State private var next: Next?
    @State private var showsDeniedNote = false

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented, onDismiss: runNext) {
                // Worked out here, so the sheet follows what changes under it.
                let plan = BalanceBuilder.plan(store: store, health: health)
                BalanceSheet(balance: BalanceScore.current(BalanceBuilder.inputs(store: store, daily: daily, health: health, plan: plan)),
                             goal: plan?.effectiveGoal ?? store.profile?.goal,
                             onAction: perform,
                             onAskAI: askCoach == nil ? nil : { close(then: .ask($0)) })
                    .environment(store)
                    .environment(daily)
                    .environment(health)
                    .environment(purchases)
            }
            .alert(String(localized: "Notifications are off"), isPresented: $showsDeniedNote) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Turn on notifications for MUSQ in iOS Settings to get reminders.")
            }
    }

    /// Water, the bedtime reminder and connecting Health happen with the
    /// sheet still up, so it shows the new numbers.
    private func perform(_ action: BalanceAction) {
        switch action.kind {
        case .startWorkout:
            close(then: .train)
        case .addWater(let ml):
            // The action's glass is the default bottle's.
            let bottle = daily.defaultBottle
            daily.addWater(ml, from: bottle.ml == ml ? bottle : nil)
            AccessibilityNotification.Announcement(String(localized: "Added \(DailyStore.litres(ml)) of water", comment: "Quick log toast")).post()
        case .bedtime(hour: let hour, minute: let minute):
            Task {
                guard await daily.requestNotifications() else { return close(then: .deniedNote) }
                setBedtime(hour: hour, minute: minute)
            }
        case .connectHealth:
            Task { await health.connect() }
        case .checkIn, .sleepEstimate, .none:
            // The sheet's own.
            break
        }
    }

    /// A reminder already on keeps the member's own time (Settings › Balance
    /// changes it). The sheet's own line then shows it; VoiceOver hears it.
    private func setBedtime(hour: Int, minute: Int) {
        let wasOn = daily.bedtimeReminder.isOn
        if !wasOn { daily.bedtimeReminder = BedtimeReminder(isOn: true, hour: hour, minute: minute) }
        let time = TodayView.time(daily.bedtimeReminder.hour, daily.bedtimeReminder.minute)
        AccessibilityNotification.Announcement(wasOn
            ? String(localized: "Wind-down reminder already on at \(time)",
                     comment: "Confirmation when Balance's Set reminder finds the bedtime reminder already on; the user's time is kept: Wind-down reminder already on at 9:30 PM")
            : String(localized: "Wind-down reminder set for \(time)",
                     comment: "Confirmation after Balance's Set reminder: Wind-down reminder set for 10:15 PM")).post()
    }

    private func close(then step: Next) {
        next = step
        isPresented = false
    }

    private func runNext() {
        guard let step = next else { return }
        next = nil
        switch step {
        case .train: NudgeRouter.shared.pending = .train
        case .ask(let question): askCoach?(question)
        case .deniedNote: showsDeniedNote = true
        }
    }
}
