//
//  MealFocusBreathing.swift
//  GymWorkout
//
//  The soft breathing of the meal whose time it is, on Today's line and on
//  the tab bar's Log button (2026-11-29; in a file of its own since
//  2026-12-24, when the food card it began on left Today).
//

import SwiftUI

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
    /// The focus may move now.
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
