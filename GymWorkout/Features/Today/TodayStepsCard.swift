//
//  TodayStepsCard.swift
//  GymWorkout
//
//  Today's steps, first in Today's card stack (2026-11-30, owner: "Bước đi
//  đang khó tìm khó nhìn" — steps were a number-less ring on the dock and a
//  row in the Your day sheet; he picked mockup A, "Vòng lớn"): a big ring of
//  today's steps against the goal with the number in it, how many are left
//  (or the goal reached), the day's distance and energy, a "+ Walk" pill for
//  a walk without the phone, and where the count comes from and when it was
//  read. A tap opens the trends in Progress (the walk log when every step
//  today was added by hand), as the steps row in Your day does.
//
//  - The ring draws in and the number counts up from 0 the first time the
//    card is seen, as the Overview card's pillar rings do; a new count later
//    rolls on from the old one. Reduce Motion shows them at once.
//  - One steps colour, the member's pick (`HealthTone.steps`), as on the
//    dock's Walk button, the journey's walk row and Progress.
//  - The energy is the plan's rule (`TodayMetrics`): Apple Health's active
//    energy when it has some, else MUSQ's estimate from the steps, marked ≈.
//  - States: Health not connected → a slim invite in the card's place (the
//    usual connect flow; its × closes it for good, like the note it
//    replaces, and it waits for the goal photo's invite, one offer at a
//    time); only walks added by hand → shown, marked as added by you; no
//    steps yet today → 0 and what a short walk adds; connected but not read
//    yet since launch → the card with a dash, so nothing jumps.
//  - VoiceOver hears one element, "Steps, 6,240 of 8,000, 1,760 to go",
//    then the distance and energy and when Health was read, that opens the
//    trends, with "Log a walk" as its action. Larger text sizes scale the
//    card and stack the ring over the words.
//  - The goal reached, with the card in view and Today on screen (not under
//    a pushed page), counts the day for the rating ask (2026-11-30,
//    `ReviewPrompt`): the second such day asks, within its shared limits.
//

import StoreKit
import SwiftUI

struct TodayStepsCard: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(AppleHealth.self) private var health: AppleHealth?
    @AppStorage(TodayNotices.healthInviteKey) private var inviteDismissed = false
    @AppStorage(TodayNotices.goalInviteKey) private var goalInviteDismissed = false

    var body: some View {
        if metrics.showsSteps {
            // A dash until today's count is read (`stepsKnown`), never a 0.
            StepsHeroCard(metrics: metrics, actions: actions, reading: !metrics.stepsKnown)
        } else if metrics.healthAccess == .asked && !metrics.healthLoaded {
            // Connected, the first read since launch still on its way.
            StepsHeroCard(metrics: metrics, actions: actions, reading: true)
        } else if TodayNotices.showsHealthInvite(metrics, dismissed: inviteDismissed,
                                                 goalInviteDismissed: goalInviteDismissed) {
            StepsInvite(connect: { Task { await health?.connect() } },
                        dismiss: { withAnimation(.easeOut(duration: 0.2)) { inviteDismissed = true } })
        }
    }
}

// MARK: - The card

private struct StepsHeroCard: View {
    var metrics: TodayMetrics
    var actions: TodayActions
    /// Health connected but not read yet: a dash where the number goes.
    var reading = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    /// False until the card is first seen with a count; then the ring draws
    /// in and the number rolls up from 0.
    @State private var revealed = false
    /// Most of the card is in the scroll view's visible part.
    @State private var inView = false
    /// Today itself on screen: false under the Food page or a pillar's page,
    /// which leave the scroll view, and so `inView`, as they were.
    @State private var isShown = false

    var body: some View {
        let s = typeSize.goalScale
        let tint = HealthTone.steps
        let steps = metrics.stepsToday ?? 0
        let shown = revealed || reduceMotion
        let stacked = typeSize.isAccessibilitySize
        let main = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                           : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        VStack(alignment: .leading, spacing: 12) {
            main {
                StepsRing(progress: shown && !reading ? metrics.stepsProgress : 0,
                          value: shown ? steps : 0, goal: metrics.stepsGoal, reading: reading,
                          tint: tint, size: 96 * min(s, 1.3))
                VStack(alignment: .leading, spacing: 3 * s) {
                    TodayEyebrow(text: String(localized: "today.steps.eyebrow", defaultValue: "Steps",
                                              comment: "Today's steps card: the small heading over the count (shown in capitals)"),
                                 size: 10.5 * s)
                    headline(s: s, tint: tint)
                    if let detail {
                        Text(detail)
                            .font(.ui(13.5 * s, .medium))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver.opacity(0.65))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    walkPill(s: s, tint: tint)
                        .padding(.top, 5 * s)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(footer)
                .font(.ui(12 * s))
                .monospacedDigit()
                .foregroundStyle(DS.silver.opacity(0.5))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surface)
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 12, y: 4))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
        // The whole card opens the steps; the pill, a button of its own,
        // takes its own taps first.
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture(perform: open)
        // A later count rolls on from the old number, and the ring follows.
        .animation(reduceMotion ? nil : .smooth(duration: 0.7), value: steps)
        .onGeometryChange(for: Bool.self) { proxy in
            guard let visible = proxy.bounds(of: .scrollView) else { return true }
            let card = CGRect(origin: .zero, size: proxy.size)
            let seen = card.intersection(visible)
            return !seen.isNull && seen.height >= card.height * 0.5
        } action: { inView = $0 }
        .onChange(of: inView && !reading, initial: true) { _, ready in
            if ready { reveal() }
        }
        .onAppear { isShown = true }
        .onDisappear { isShown = false }
        // "Goal reached" seen: the day counts toward the rating ask, whose
        // own limits decide whether it asks (`ReviewPrompt.stepGoalReached`).
        // Seen means Today on screen too, as the food card's moments wait
        // for: a count read while a page is pushed over Today waits for the
        // way back, rather than asking over that page.
        .onChange(of: inView && isShown && !reading && metrics.stepsReached, initial: true) { _, seen in
            if seen { ReviewPrompt.stepGoalReached(on: metrics.now, request: requestReview) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityValue(spokenValue)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(TodayHealthText.stepsHint(metrics))
        .accessibilityAction { open() }
        .accessibilityActions {
            Button(String(localized: "Log a walk", comment: "Dock walk button")) { actions.quickLog(.steps) }
        }
    }

    // MARK: Pieces

    /// "1,760 to go", or "Goal reached" with a check.
    @ViewBuilder
    private func headline(s: CGFloat, tint: Color) -> some View {
        if reading {
            Text("Reading Apple Health…", comment: "Today's steps card while today's count is being read")
                .font(.ui(17 * s, .semibold))
                .foregroundStyle(DS.silver.opacity(0.55))
        } else if metrics.stepsReached {
            HStack(spacing: 6 * s) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(tint)
                Text(Self.reachedText)
                    .font(.ui(21 * s, .bold))
                    .tracking(-0.3)
                    .foregroundStyle(DS.silver)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(Self.toGoText(metrics.stepsLeft))
                .font(.ui(21 * s, .bold))
                .tracking(-0.3)
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                .contentTransition(.numericText(value: Double(metrics.stepsLeft)))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// "+ Walk": the walk log, for a walk without the phone or a Watch.
    private func walkPill(s: CGFloat, tint: Color) -> some View {
        Button { actions.quickLog(.steps) } label: {
            HStack(spacing: 4 * s) {
                Image(systemName: "plus")
                    .font(.system(size: 11 * s, weight: .bold))
                    .foregroundStyle(tint)
                Text("Walk", comment: "Today's steps card: the pill that logs a walk without the phone or Watch")
                    .font(.ui(13 * s, .semibold))
                    .foregroundStyle(DS.silver)
            }
            .padding(.horizontal, 12 * s)
            .frame(height: 30 * s)
            .background(Capsule().fill(tint.opacity(scheme == .dark ? 0.18 : 0.14)))
            .overlay(Capsule().strokeBorder(tint.opacity(0.25), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Words

    static var reachedText: String {
        String(localized: "Goal reached", comment: "Today's steps card: today's steps reached the goal")
    }

    /// A key of its own: the goal card's "%@ to go" is any unit ("Còn 2 kg"),
    /// this one is steps ("Còn 1.760 bước").
    static func toGoText(_ left: Int) -> String {
        String(localized: "today.steps.toGo", defaultValue: "\(HealthFormat.steps(left)) to go",
               comment: "Today's steps card: steps left to the day's goal, 1,760 to go")
    }

    /// "4.6 km · ≈ 180 kcal": Apple Health's distance, and the energy by
    /// the plan's rule (Health's active energy, else the estimate from the
    /// steps). No steps yet: what a short walk adds instead.
    private var detail: String? {
        guard !reading else { return nil }
        if (metrics.stepsToday ?? 0) == 0 {
            // The number in the locale's grouping, as the ring writes it.
            return String(localized: "A 10-minute walk is about \(HealthFormat.steps(1_000)) steps.",
                          comment: "Today's steps card when no steps are counted yet today: A 10-minute walk is about 1,000 steps.")
        }
        var parts: [String] = []
        if let km = metrics.distanceTodayKm, !metrics.stepsAllManual { parts.append(HealthFormat.distance(km: km)) }
        if let kcal = metrics.shownActiveKcal {
            parts.append(String(localized: "\(kcal.formatted()) kcal active",
                                comment: "Today's steps card: today's active energy from Apple Health, 420 kcal active"))
        } else if let kcal = metrics.shownWalkingKcal {
            parts.append(String(localized: "≈ \(kcal.formatted()) kcal",
                                comment: "Today's steps card: walking energy estimated from today's steps, ≈ 180 kcal"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "Apple Health · updated 14:05", "Added by you", or with walks added
    /// by hand "Incl. 2,000 added · Apple Health · updated 14:05".
    private var footer: String {
        if reading { return String(localized: "From Apple Health", comment: "Steps tile caption: the source") }
        if metrics.stepsAllManual { return TodayHealthText.stepsCaption(metrics) }
        let source = metrics.manualStepsToday > 0 ? TodayHealthText.stepsCaption(metrics) : appleHealth
        guard let updated else { return source }
        return "\(source) · \(updated)"
    }

    private var appleHealth: String {
        String(localized: "today.steps.source", defaultValue: "Apple Health",
               comment: "Today's steps card footer: where the count comes from")
    }

    /// "updated 14:05": when Apple Health's count was last read.
    private var updated: String? {
        guard let asOf = metrics.stepsAsOf else { return nil }
        return String(localized: "updated \(asOf.formatted(date: .omitted, time: .shortened))",
                      comment: "Today's steps card footer: when Apple Health's count was last read, updated 14:05")
    }

    /// What VoiceOver reads after the label (2026-11-30 review: the card's
    /// detail and its freshness were seen only): "4.6 km, ≈ 170 kcal, Apple
    /// Health, updated 14:05", or the line for a day with no steps yet. The
    /// steps added by hand are in the label already.
    private var spokenValue: String {
        var parts: [String] = []
        if let detail { parts.append(detail.replacingOccurrences(of: " · ", with: ", ")) }
        if !reading, !metrics.stepsAllManual {
            parts.append(appleHealth)
            if let updated { parts.append(updated) }
        }
        return parts.joined(separator: ", ")
    }

    /// "Steps, 6,240 of 8,000, 1,760 to go", and how many were added by hand.
    private var spoken: String {
        if reading {
            return String(localized: "Steps, reading Apple Health", comment: "VoiceOver: Today's steps card while the count is read")
        }
        let state = metrics.stepsReached ? Self.reachedText : Self.toGoText(metrics.stepsLeft)
        let line = String(localized: "Steps, \(HealthFormat.steps(metrics.stepsToday ?? 0)) of \(HealthFormat.steps(metrics.stepsGoal)), \(state)",
                          comment: "VoiceOver: Today's steps card, Steps, 6,240 of 8,000, 1,760 to go")
        guard metrics.manualStepsToday > 0 else { return line }
        if metrics.stepsAllManual {
            return line + ". " + String(localized: "All added by you.", comment: "VoiceOver, after today's steps: every step today was added by hand")
        }
        return line + ". " + String(localized: "Including \(HealthFormat.steps(metrics.manualStepsToday)) you added.",
                                    comment: "VoiceOver, after today's steps: how many the user added by hand")
    }

    // MARK: Motion

    private func open() {
        actions.openSteps(metrics)()
    }

    /// The draw-in, once: the arc and the count in one animation, a soft
    /// start and a long slowing finish, as the pillar rings land.
    private func reveal() {
        guard !revealed else { return }
        guard !reduceMotion else {
            revealed = true
            return
        }
        withAnimation(.timingCurve(0.22, 0.61, 0.36, 1, duration: 1.3).delay(0.1)) {
            revealed = true
        }
    }
}

/// The big ring: today's steps against the goal, the number inside with
/// the goal small under it ("6,240" over "/ 8,000").
private struct StepsRing: View {
    var progress: Double
    /// The number drawn, counting while an animation runs.
    var value: Int
    var goal: Int
    var reading: Bool
    var tint: Color
    var size: CGFloat

    var body: some View {
        let line = (size * 0.105).rounded()
        ZStack {
            Circle()
                .inset(by: line / 2)
                .stroke(tint.opacity(0.16), lineWidth: line)
            Circle()
                .inset(by: line / 2)
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0 ? 1 : 0)
            VStack(spacing: 0) {
                Group {
                    if reading {
                        Text(verbatim: "—")
                    } else {
                        CountingSteps(value: Double(value))
                    }
                }
                .font(.ui(size * 0.25, .bold))
                .tracking(-0.02 * size * 0.25)
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                Text(verbatim: "/ \(HealthFormat.steps(goal))")
                    .font(.ui(size * 0.125, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(DS.silver.opacity(0.5))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .padding(.horizontal, line + 4)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A step count that passes through every number between its old and new
/// value while an animation runs ("0 … 6,240"), grouped as the locale
/// writes it; with no animation (Reduce Motion) it shows the value at once.
private struct CountingSteps: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(verbatim: HealthFormat.steps(Int(value.rounded())))
    }
}

// MARK: - Invite

/// Health not connected: one slim row in the card's place.
private struct StepsInvite: View {
    var connect: () -> Void
    var dismiss: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let tint = HealthTone.steps
        HStack(alignment: .center, spacing: 12) {
            // A dashed ring around the walker: the card this turns into.
            ZStack {
                Circle()
                    .inset(by: 1)
                    .stroke(tint.opacity(0.55), style: StrokeStyle(lineWidth: 2, dash: [2.5, 3.5]))
                StyledSymbol(name: "figure.walk", size: 15, weight: .semibold)
                    .foregroundStyle(tint)
            }
            .frame(width: 40, height: 40)
            .accessibilityHidden(true)
            Text("Count your steps with Apple Health",
                 comment: "Today: the slim invite to connect Apple Health, in the steps card's place")
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: connect) {
                Text("Connect", comment: "Connects Apple Health from the Today note")
                    .font(.ui(13, .semibold))
                    .foregroundStyle(DS.silver)
                    .padding(.horizontal, 13)
                    .frame(height: 32)
                    .background(Capsule().fill(tint.opacity(scheme == .dark ? 0.2 : 0.16)))
                    .overlay(Capsule().strokeBorder(tint.opacity(0.3), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Shows Apple Health's permission sheet",
                                      comment: "VoiceOver hint on the steps invite's Connect button"))
            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Don't show again", comment: "Closes a Today note for good"))
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
    }
}
