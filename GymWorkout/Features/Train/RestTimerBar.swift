//
//  RestTimerBar.swift
//  GymWorkout
//
//  The running rest, floated over the bottom of whatever screen is open: the
//  time left, ±15 s, and Skip, each a full 44pt target for a thumb between
//  sets (2026-11-27). On the set list it sits just above the Done Set bar. Draws nothing when no rest is running. In
//  regular width it is a centred pill at most 480pt wide, so a rest on a
//  1000pt column doesn't become a toolbar.
//

import SwiftUI

struct RestTimerBar: View {
    @Environment(RestTimer.self) private var timer
    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(spacing: 0) {
            if let endsAt = timer.endsAt {
                running(until: endsAt)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if timer.finishedAt != nil {
                finished
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.22), value: timer.endsAt == nil)
        .animation(.easeOut(duration: 0.22), value: timer.finishedAt == nil)
    }

    private func running(until endsAt: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let remaining = max(0, endsAt.timeIntervalSince(context.date))
            let seconds = Int(remaining.rounded(.up))
            card {
                // Large text, or a small phone in a language with a long
                // word for rest, takes the gaps first, then the mascot's
                // place: the time is never cut (2026-12-24).
                ViewThatFits(in: .horizontal) {
                    row(seconds, spacing: 12, mascot: true)
                    row(seconds, spacing: 8, mascot: true)
                    row(seconds, spacing: 8, mascot: false)
                }
            } progress: {
                timer.duration > 0 ? remaining / timer.duration : 0
            }
        }
    }

    private func row(_ seconds: Int, spacing: CGFloat, mascot: Bool) -> some View {
        HStack(spacing: spacing) {
            // The mascot keeps training through the rest (2026-12-01):
            // the move of the group just trained, a jump after a record.
            // A jump rises out of the card; nothing clips it.
            if mascot {
                MascotPlayer(performance: MascotPerformance(move: timer.mascotMove, repeats: 0, fps: 10),
                             standHeight: layout.isRegular ? 42 : 38)
                    .frame(width: 40, height: 44, alignment: .bottom)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(String(localized: "rest.timer.title", defaultValue: "Rest", comment: "Over the rest timer's countdown, between two sets"))
                    .trainFont(.detail)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(ProgressTone.text2)
                Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                    .trainFont(.page, digits: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(DS.silver)
                    .contentTransition(.numericText(countsDown: true))
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Rest, \(seconds) seconds left")

            Spacer(minLength: 0)

            adjustButton("−15", seconds: -15)
            adjustButton("+15", seconds: 15)

            Button("Skip") {
                timer.skip()
            }
            .trainFont(.body, .semibold)
            // On one line: the row gave "Bỏ qua" too little room and
            // broke it in two, with space to spare beside the time.
            .fixedSize()
            .foregroundStyle(DS.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(Capsule().fill(DS.silver))
            .buttonStyle(.plain)
            .dsHover(.highlight)
        }
    }

    private var finished: some View {
        card {
            HStack(spacing: 8) {
                Image(systemName: "bell.fill")
                    .trainFont(.detail, .semibold)
                    .accessibilityHidden(true)
                Text("Rest over — time for your next set")
                    .trainFont(.body, .semibold)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(DS.silver)
            .padding(.vertical, 8)
        } progress: { 0 }
        .onTapGesture { timer.skip() }
    }

    private func adjustButton(_ title: String, seconds: Int) -> some View {
        Button(title) {
            timer.add(seconds)
        }
        .trainFont(.detail, .semibold, digits: true)
        .fixedSize()
        .foregroundStyle(DS.silver)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .background(Capsule().fill(DS.silver.opacity(0.08)))
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel(seconds > 0 ? "Add 15 seconds" : "Remove 15 seconds")
    }

    /// The floating surface, with the time left drawn along its bottom edge.
    private func card<Content: View>(@ViewBuilder _ content: () -> Content,
                                     progress: () -> Double) -> some View {
        let fraction = min(max(progress(), 0), 1)
        let regular = layout.isRegular
        let radius: CGFloat = regular ? 22 : 18
        return content()
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(DS.surfaceRaised)
            )
            .overlay(alignment: .bottomLeading) {
                GeometryReader { geo in
                    Capsule()
                        .fill(DS.silver.opacity(0.55))
                        .frame(width: geo.size.width * fraction, height: regular ? 3 : 2)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .padding(.horizontal, regular ? 22 : 18)
                .padding(.bottom, 1)
            }
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(DS.silver.opacity(0.10), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 14, y: 4)
            // Regular: a centred pill in the content column. The nil frames
            // leave compact laid out exactly as before.
            .frame(maxWidth: regular ? 480 : nil)
            .frame(maxWidth: regular ? .infinity : nil)
            .padding(.horizontal, regular ? 0 : 12)
            .padding(.bottom, regular ? 16 : 8)
    }
}

extension View {
    /// Floats the rest timer over the bottom of a pushed screen. Tab roots get
    /// it from `TabBarView`. Adds nothing inside a pane that has set
    /// `restTimerInsetSuppressed()`, so an embedded screen on iPad doesn't
    /// draw a second timer next to its host's.
    func restTimerInset() -> some View {
        modifier(RestTimerInset())
    }

    /// Marks this subtree as hosted by a screen that already shows the rest
    /// timer — an iPad detail pane embedding a pushed screen.
    func restTimerInsetSuppressed() -> some View {
        environment(\.restTimerInsetSuppressed, true)
    }
}

extension EnvironmentValues {
    /// The rest card steps aside while a weight is typed on the phone: the
    /// keyboard's Done button lay over its Skip. Not `restTimerInsetSuppressed`,
    /// which rebuilds the page under it, and the field would lose its cursor.
    @Entry var restTimerStepsAside: Bool = false
}

private struct RestTimerInset: ViewModifier {
    @Environment(\.restTimerInsetSuppressed) private var suppressed
    @Environment(\.restTimerStepsAside) private var stepsAside

    func body(content: Content) -> some View {
        if suppressed {
            content
        } else {
            content.safeAreaInset(edge: .bottom, spacing: 0) {
                if !stepsAside { RestTimerBar() }
            }
        }
    }
}
