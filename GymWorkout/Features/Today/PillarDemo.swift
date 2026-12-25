//
//  PillarDemo.swift
//  GymWorkout
//
//  Launch arguments that open a pillar's page, or scroll Today, for
//  screenshots on a simulator nobody taps (2026-11-29; in a file of its own
//  since 2026-12-24, when the Overview card's rings left Today).
//

import SwiftUI

#if DEBUG
/// `-pillar.demo sleep|eat|train` (2026-11-29): Today opens with that
/// pillar's page pushed, once a launch. RootView turns to Today; TodayView
/// pushes the page.
enum PillarDemo {
    /// The pillar the launch arguments name, if any (read through the
    /// standard defaults, like every `-key value` argument).
    static var requested: BalancePillar? {
        UserDefaults.standard.string(forKey: "pillar.demo").flatMap { BalancePillar(rawValue: $0.lowercased()) }
    }

    private static var taken = false
    private static var scrolled = false

    /// The pillar to push, the first time it's asked for only, so coming
    /// back to Today doesn't push it again.
    static func take() -> BalancePillar? {
        guard !taken, let pillar = requested else { return nil }
        taken = true
        return pillar
    }

    /// `-pillar.scroll <points>` (2026-11-29): once a launch, a moment after
    /// the demo page (or Today) is up, the screen's main scroll view moves
    /// that far down, so the cards under the first screen can be shot on a
    /// simulator nobody taps. The biggest vertical scroll view on screen is
    /// the page's; the offset stops at the end of its content.
    static func scrollIfAsked() async {
        let target = UserDefaults.standard.double(forKey: "pillar.scroll")
        guard target > 0, !scrolled else { return }
        scrolled = true
        try? await Task.sleep(for: .milliseconds(1_600))
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return }
        var best: UIScrollView?
        var bestArea: CGFloat = 0
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let scroll = view as? UIScrollView, scroll.contentSize.height > scroll.bounds.height + 1 {
                let frame = scroll.convert(scroll.bounds, to: window).intersection(window.bounds)
                let area = frame.isNull ? 0 : frame.width * frame.height
                if area >= bestArea {
                    best = scroll
                    bestArea = area
                }
            }
            view.subviews.forEach(visit)
        }
        visit(window)
        guard let scroll = best else { return }
        let top = -scroll.adjustedContentInset.top
        let end = max(top, scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height)
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: min(top + target, end)), animated: false)
    }
}
#endif
