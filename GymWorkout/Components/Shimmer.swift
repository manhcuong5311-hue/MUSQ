//
//  Shimmer.swift
//  GymWorkout
//
//  The loading shimmer (owner-approved 2026-11-29, "Làm cả 6 luôn"): a soft
//  light sweeping across a rounded placeholder, where a spinner used to
//  turn, while something is still on its way: a 3D model loading
//  (`USDZViewport`), the foods of a meal being read from its photo
//  (`MealScanSheet`).
//
//  - One calm pass, left to right, eased in and out, every 1.8 s, resting
//    off the edge between passes. Every shimmer on screen keeps the same
//    beat. The light is white: soft on the dark ground, stronger on the
//    light one, where grey placeholders need more to show it.
//  - Core Animation moves it, in the render server (`ShimmerSweep`), as it
//    turned the spinner it replaced: it keeps sweeping while the app's main
//    thread is busy (a 3D model being set up stalls it for half a second
//    just before the model shows, which froze a band SwiftUI redrew every
//    frame), and it costs the app nothing a frame.
//  - It moves only where it's seen. Under Reduce Motion it isn't drawn at
//    all and the placeholder stays still; it stops in the background, off
//    screen, and out of its scroll view's sight.
//  - Kept to the placeholder's shape (`shimmer(in:)`), or to several shapes
//    at once (`shimmer(mask:)`), so one light crosses a whole skeleton.
//    The light is hidden from VoiceOver; the screen says in words what it's
//    waiting for ("Reading your meal…", or the 3D placeholder's own "Loading
//    the 3D model").
//

import SwiftUI
import UIKit

/// The light: a soft band of `highlight` crossing its frame left to right,
/// then resting a moment off the right edge. Lay it over a placeholder and
/// keep it to the placeholder's shape (`shimmer(in:)`, `shimmer(mask:)`).
struct ShimmerBand: View {
    /// The band at its brightest; nil for the app's sheen in the current
    /// appearance.
    var highlight: Color? = nil

    /// One pass and the rest after it, in seconds.
    static let period: Double = 1.8
    /// The share of the period the light spends crossing.
    static let crossing: Double = 0.75

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @State private var appeared = false
    /// Some of it is in its scroll view's visible part.
    @State private var inSight = true

    var body: some View {
        let moves = appeared && inSight && !reduceMotion && scenePhase == .active
        let color = highlight ?? Color.white.opacity(scheme == .dark ? 0.12 : 0.6)
        ShimmerSweep(color: UIColor(color), moves: moves)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { appeared = true }
            .onDisappear { appeared = false }
            .onGeometryChange(for: Bool.self) { proxy in
                guard let visible = proxy.bounds(of: .scrollView) else { return true }
                return CGRect(origin: .zero, size: proxy.size).intersects(visible)
            } action: { inSight = $0 }
    }
}

/// The band as a Core Animation layer (`ShimmerBand`): a gradient of the
/// light swept across the view's width by an endless keyframe animation the
/// render server plays, put back on the shared beat each time it starts.
/// Hidden, and its animation taken off, whenever it shouldn't move.
private struct ShimmerSweep: UIViewRepresentable {
    var color: UIColor
    var moves: Bool

    func makeUIView(context: Context) -> ShimmerSweepView {
        ShimmerSweepView()
    }

    func updateUIView(_ view: ShimmerSweepView, context: Context) {
        view.update(color: color, moves: moves)
    }
}

private final class ShimmerSweepView: UIView {
    private let band = CAGradientLayer()
    private var color: UIColor?
    private var moves = false
    /// The size the sweep was last laid out for.
    private var laidOut: CGSize = .zero

    private static let animationKey = "shimmer.sweep"

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        band.startPoint = CGPoint(x: 0, y: 0.5)
        band.endPoint = CGPoint(x: 1, y: 0.5)
        band.isHidden = true
        layer.addSublayer(band)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func update(color: UIColor, moves: Bool) {
        if color != self.color {
            self.color = color
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            band.colors = [color.withAlphaComponent(0).cgColor, color.cgColor, color.withAlphaComponent(0).cgColor]
            CATransaction.commit()
        }
        if moves != self.moves {
            self.moves = moves
            restart()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOut else { return }
        laidOut = bounds.size
        restart()
    }

    /// Lays the band out for the view's size and starts its sweep where the
    /// shared beat is now (or stops it).
    private func restart() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        band.removeAnimation(forKey: Self.animationKey)
        let width = bounds.width
        let bandWidth = max(width * 0.55, 56)
        band.bounds = CGRect(x: 0, y: 0, width: bandWidth, height: bounds.height)
        band.position = CGPoint(x: -bandWidth / 2, y: bounds.midY)
        guard moves, width > 0, bounds.height > 0 else {
            band.isHidden = true
            return
        }
        band.isHidden = false
        // Off the left edge to off the right, eased in and out, then resting
        // off the right for the rest of the period.
        let sweep = CAKeyframeAnimation(keyPath: "position.x")
        sweep.values = [-bandWidth / 2, width + bandWidth / 2, width + bandWidth / 2]
        sweep.keyTimes = [0, NSNumber(value: ShimmerBand.crossing), 1]
        sweep.timingFunctions = [CAMediaTimingFunction(controlPoints: 0.45, 0, 0.55, 1),
                                 CAMediaTimingFunction(name: .linear)]
        sweep.duration = ShimmerBand.period
        sweep.repeatCount = .infinity
        sweep.isRemovedOnCompletion = false
        // Every band on the same beat: as far into its pass as the clock is
        // into the period.
        let into = Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: ShimmerBand.period)
        sweep.beginTime = band.convertTime(CACurrentMediaTime(), from: nil) - into
        band.add(sweep, forKey: Self.animationKey)
    }
}

extension View {
    /// A soft light sweeps across this view while `active`, kept inside
    /// `shape`: for a placeholder that is one shape.
    func shimmer<S: Shape>(_ active: Bool = true, in shape: S, highlight: Color? = nil) -> some View {
        overlay {
            if active {
                ShimmerBand(highlight: highlight)
                    .clipShape(shape)
            }
        }
    }

    /// A soft light sweeps across this view while `active`, only where
    /// `mask` draws: give it the placeholders' shapes drawn solid, so one
    /// light crosses them all whatever their own fill.
    func shimmer<Mask: View>(_ active: Bool = true, highlight: Color? = nil,
                             @ViewBuilder mask: () -> Mask) -> some View {
        let shapes = mask()
        return overlay {
            if active {
                ShimmerBand(highlight: highlight)
                    .mask { shapes }
            }
        }
    }
}

/// A rounded placeholder with the light crossing it: where something will
/// show once it has loaded.
struct ShimmerPlaceholder: View {
    var cornerRadius: CGFloat = 12
    var fill: Color = DS.silver.opacity(0.08)
    var highlight: Color? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        shape
            .fill(fill)
            .shimmer(in: shape, highlight: highlight)
            .accessibilityHidden(true)
    }
}
