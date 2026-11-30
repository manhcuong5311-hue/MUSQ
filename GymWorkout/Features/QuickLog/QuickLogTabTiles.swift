//
//  QuickLogTabTiles.swift
//  GymWorkout
//
//  The quick log's Water / Walk / Food switch as three raised tiles
//  (2026-11-29, the owner's mockup "B · Ô nổi": "nước, đi bộ và đồ ăn dịch
//  sát lên trên, kèm icon đẹp có chiều sâu", and the one picked moves).
//  The sheet pins them right under its navigation bar (`safeAreaInset` on
//  its List, `QuickLogSheet`), where the segmented switch they replace sat
//  below the List's own top margin, far from the title; the List's rows
//  scroll under them.
//
//  Each tile holds a deep icon over the switch's mono caps word: a rounded
//  square of the tab's colour, light at the top and deep at the bottom,
//  with a gloss over its top, a faint shade along its bottom edge and a
//  soft shadow of its colour under it, and a white glyph drawn as shapes so
//  its parts can move: a drop, a walker, a bowl with chopsticks. Every tile
//  keeps its icon in full colour, picked or not, so the row always looks
//  rich; the tile picked says so with a border and a glow of its colour
//  and its word at full strength.
//
//  Motion (`MotionKit`'s rules: calm, once, nothing off screen): the tile
//  picked lifts a few points and settles, its icon pops, and its glyph acts
//  once. The drop falls in, lands with a squash and a ripple; the walker
//  takes four quick steps leaning in; the bowl steams while its chopsticks
//  dip in and come back. The tab the sheet opens on plays a softer version
//  once the sheet is up. A tap on the tab that's on does nothing. With
//  Reduce Motion nothing moves: the border and the colours change, cross-
//  faded by the sheet's own short tab animation (`pick`).
//

import SwiftUI

// MARK: - Tiles

/// The quick log's tabs as three raised tiles side by side, with the
/// sheet's ground behind them reaching up under the navigation bar, so the
/// rows scrolled up under them never show above them. `sideInset` lines the
/// tiles up with the List's cards (`quickLogCardInset` measures it); a tap
/// goes through the sheet's own `pick`, the one way to switch, which also
/// clears what the tab before heard or read.
struct QuickLogTabTiles: View {
    let selection: QuickLogKind
    /// How far in from the List's edges its cards sit.
    var sideInset: CGFloat = 16
    /// Whether the tab the sheet opens on plays once the sheet is up. Not
    /// when something opens over the sheet at that same moment (My meals'
    /// "Save a meal" opens its editor 0.45 s in, `savesMealOnOpen`): the
    /// play would run while the sheet is being covered and pushed back.
    var playsOnOpen = true
    let pick: (QuickLogKind) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Each tab's motion, bumped as it's picked; the tab the sheet opens on
    /// gets one soft play.
    @State private var plays: [QuickLogKind: QuickLogTabPlay] = [:]

    /// The List's coordinate space, where a card's edge is measured
    /// (`quickLogCardInset`, whose geometry closure runs off the main
    /// actor).
    nonisolated static let listSpace = "quicklog.list"
    /// From the navigation bar down to the tiles.
    static let topGap: CGFloat = 8
    /// From the tiles down to the bar's own edge; the List's top margin
    /// (`listTopMargin`) adds the rest of the gap above the first card.
    static let bottomGap: CGFloat = 4
    /// The List's top margin under the tiles, in place of the inset-grouped
    /// List's own, which is sized for a list with nothing pinned over it.
    static let listTopMargin: CGFloat = 12
    /// How far below the bar the rows fade out as they pass under it.
    private static let fadeHeight: CGFloat = 10

    var body: some View {
        HStack(spacing: 8) {
            ForEach(QuickLogKind.tabs, id: \.self) { kind in
                QuickLogTabTile(kind: kind, isOn: kind == selection, play: plays[kind] ?? QuickLogTabPlay()) {
                    pick(kind)
                }
            }
        }
        // One group read in order, as tabs ("Water, selected, tab, 1 of 3").
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        // Read before the List's rows, right after the title and Done, as
        // the switch was when it was the List's first row: pinned over the
        // List (`safeAreaInset`), the tiles are its sibling built after it,
        // which VoiceOver could otherwise reach only past every row.
        .accessibilitySortPriority(1)
        .padding(.horizontal, sideInset)
        .padding(.top, Self.topGap)
        .padding(.bottom, Self.bottomGap)
        .background(alignment: .top) { ground }
        .sensoryFeedback(.selection, trigger: selection)
        // Whatever picked it (a tile, the "meal on the Food tab" row): the
        // tab now on plays, and only it.
        .onChange(of: selection) { _, new in
            plays[new, default: QuickLogTabPlay()].bump(subtle: false)
        }
        // The tab the sheet opens on, once, softly, when the sheet is up
        // (not while it's still sliding in), unless a tab was picked first.
        .task {
            guard playsOnOpen, !reduceMotion else { return }
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            if plays.isEmpty { plays[selection, default: QuickLogTabPlay()].bump(subtle: true) }
        }
    }

    /// The sheet's ground behind the tiles, up under the navigation bar
    /// too, and a short fade below them so a row passing under them fades
    /// out instead of being cut. The ground takes the taps between the
    /// tiles, so a row hidden under them can't be tapped through; the fade
    /// lets them through to the rows it shows.
    private var ground: some View {
        DS.ink
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [DS.ink, DS.ink.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.fadeHeight)
                    .offset(y: Self.fadeHeight)
                    .allowsHitTesting(false)
            }
            .accessibilityHidden(true)
    }
}

extension View {
    /// On a card's row background in the quick log's List: reports how far
    /// in from the List's edge the card sits (the List picks it by device
    /// and width: 16 points on an iPhone 17 Pro), so the tab tiles pinned
    /// over the List line up with its cards wherever it's shown. Only a
    /// margin a card could have counts, never a row caught mid-transition.
    func quickLogCardInset(_ report: @escaping (CGFloat) -> Void) -> some View {
        onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .named(QuickLogTabTiles.listSpace)).minX
        } action: { inset in
            if inset >= 0, inset <= 80 { report(inset.rounded()) }
        }
    }

    /// On the quick log's content, inside its navigation stack: the bar
    /// left clear over the tiles' ground, which reaches up under it. Before
    /// iOS 26 the bar takes its standard look as soon as the List scrolls a
    /// point (a material and a hairline at its foot), a band of its own 8
    /// points over the tiles though no row can show under it any more, so
    /// its background is hidden there. iOS 26's bar draws none, and the
    /// ground covers its scroll edge effect: left as it is.
    func quickLogClearBar() -> some View {
        modifier(QuickLogClearBar())
    }
}

/// `quickLogClearBar()`.
private struct QuickLogClearBar: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        }
    }
}

/// One tile's motion: how many times it has played, and whether the latest
/// is the soft one the sheet opens with.
nonisolated private struct QuickLogTabPlay: Equatable, Sendable {
    var count = 0
    var subtle = false

    mutating func bump(subtle: Bool) {
        count += 1
        self.subtle = subtle
    }
}

// MARK: - Tile

/// A tab's tile: its icon over its mono caps word (the words, size and
/// tracking of the switch it replaces), on the card surface. Off, a
/// hairline border and the word dimmed; on, a border and a soft glow of the
/// tab's colour and the word at full strength.
private struct QuickLogTabTile: View {
    let kind: QuickLogKind
    let isOn: Bool
    let play: QuickLogTabPlay
    let action: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let radius: CGFloat = 16

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        let size: CGFloat = layout.isRegular ? 12 : 11
        let dark = colorScheme == .dark
        // The animator's closures run off the main actor: they take copies.
        let still = reduceMotion
        let lift: CGFloat = play.subtle ? 0 : 4
        Button(action: action) {
            VStack(spacing: 7) {
                QuickLogTabIcon(kind: kind, play: play)
                Text(kind.tabTitle)
                    .font(.mono(size, .semibold))
                    .trackingEm(0.08, size: size)
                    .foregroundStyle(isOn ? DS.silver : DS.silver.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.top, 11)
            .padding(.bottom, 10)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity)
            .background {
                // Off, a whisper of a shadow keeps the tile raised off the
                // light ground (none shows on the dark one, where the
                // border's top light does it).
                shape.fill(DS.surface)
                    .shadow(color: isOn ? kind.tabTint.opacity(dark ? 0.3 : 0.2) : .black.opacity(dark ? 0 : 0.04),
                            radius: isOn ? 10 : 3, y: isOn ? 4 : 1)
            }
            .overlay {
                if isOn {
                    shape.strokeBorder(kind.tabTint, lineWidth: 1.5)
                } else {
                    shape.strokeBorder(LinearGradient(colors: [DS.silver.opacity(dark ? 0.14 : 0.08),
                                                               DS.silver.opacity(dark ? 0.07 : 0.08)],
                                                      startPoint: .top, endPoint: .bottom),
                                       lineWidth: 1)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(QuickLogTabTileStyle(still: still))
        .dsHover(.highlight, radius: Self.radius)
        // Lifts and settles as it's picked; not for the soft opening play.
        .keyframeAnimator(initialValue: CGFloat(0), trigger: play) { view, offset in
            view.offset(y: still ? 0 : offset)
        } keyframes: { _ in
            MoveKeyframe(CGFloat(0))
            CubicKeyframe(-lift, duration: 0.14)
            SpringKeyframe(0, duration: 0.31, spring: Spring(duration: 0.34, bounce: 0.2))
        }
        .accessibilityLabel(kind.tabSpoken)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A soft press: the tile sinks a little under the finger; with Reduce
/// Motion it dims instead.
private struct QuickLogTabTileStyle: ButtonStyle {
    var still: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !still ? 0.97 : 1)
            .opacity(configuration.isPressed && still ? 0.75 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Icon

/// A tab's icon: a rounded square of its colour, light at the top and deep
/// at the bottom, glossed over its top, shaded along its bottom edge and
/// floating on a soft shadow of its colour, its white glyph inside. It pops
/// as its tile is picked (softer on the opening play).
private struct QuickLogTabIcon: View {
    let kind: QuickLogKind
    let play: QuickLogTabPlay

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let side: CGFloat = 34
    private static let radius: CGFloat = 10
    /// The glyph's square inside the icon.
    static let glyphSide: CGFloat = 22

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        let still = reduceMotion
        let subtle = play.subtle
        ZStack {
            shape.fill(LinearGradient(colors: [kind.iconTop, kind.iconBottom], startPoint: .top, endPoint: .bottom)
                // The faint shade along the bottom edge.
                .shadow(.inner(color: .black.opacity(0.2), radius: 1.5, y: -1.5)))
            // The gloss over the top third.
            shape.fill(LinearGradient(stops: [.init(color: .white.opacity(0.34), location: 0),
                                              .init(color: .white.opacity(0), location: 0.42)],
                                      startPoint: .top, endPoint: .bottom))
            // Light catching the top edge.
            shape.strokeBorder(LinearGradient(stops: [.init(color: .white.opacity(0.45), location: 0),
                                                      .init(color: .white.opacity(0), location: 0.3)],
                                              startPoint: .top, endPoint: .bottom),
                               lineWidth: 0.75)
            QuickLogTabGlyph(kind: kind, play: play)
                .frame(width: Self.glyphSide, height: Self.glyphSide)
                .shadow(color: .black.opacity(0.16), radius: 1, y: 0.75)
        }
        .frame(width: Self.side, height: Self.side)
        .compositingGroup()
        .shadow(color: kind.tabTint.opacity(colorScheme == .dark ? 0.3 : 0.35), radius: 5, y: 4)
        .keyframeAnimator(initialValue: CGFloat(1), trigger: play) { view, scale in
            view.scaleEffect(still ? 1 : scale)
        } keyframes: { _ in
            MoveKeyframe(CGFloat(1))
            CubicKeyframe(subtle ? 1 : 0.85, duration: 0.07)
            CubicKeyframe(subtle ? 1.06 : 1.12, duration: 0.17)
            SpringKeyframe(1, duration: 0.36, spring: Spring(duration: 0.36, bounce: 0.3))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Glyphs

/// The tab's white glyph, on its square.
private struct QuickLogTabGlyph: View {
    let kind: QuickLogKind
    let play: QuickLogTabPlay

    var body: some View {
        switch kind {
        case .water: QuickLogWaterGlyph(play: play)
        case .steps: QuickLogWalkGlyph(play: play)
        case .food: QuickLogFoodGlyph(play: play)
        }
    }
}

/// A smooth drop, a curve of the icon's blue inside it for its roundness.
/// Picked, it falls in from a little above, lands with a squash and
/// settles, and a ripple spreads under it and fades.
private struct QuickLogWaterGlyph: View {
    let play: QuickLogTabPlay

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let still = reduceMotion
        let amount: CGFloat = play.subtle ? 0.6 : 1
        ZStack {
            QuickLogGlyphShape(part: .ripple)
                .stroke(.white, lineWidth: 1.2)
                .keyframeAnimator(initialValue: QuickLogRipple(), trigger: play) { view, ripple in
                    view.scaleEffect(still ? 1 : ripple.scale, anchor: QuickLogGlyphShape.rippleCentre)
                        .opacity(still ? 0 : ripple.opacity)
                } keyframes: { _ in
                    KeyframeTrack(\.scale) {
                        MoveKeyframe(CGFloat(0.45))
                        LinearKeyframe(0.45, duration: 0.17)
                        LinearKeyframe(1.2, duration: 0.5, timingCurve: .easeOut)
                    }
                    KeyframeTrack(\.opacity) {
                        MoveKeyframe(0.0)
                        LinearKeyframe(0, duration: 0.17)
                        LinearKeyframe(0.8 * amount, duration: 0.06)
                        LinearKeyframe(0, duration: 0.44, timingCurve: .easeOut)
                    }
                }
            ZStack {
                QuickLogGlyphShape(part: .drop)
                    .fill(.white)
                QuickLogGlyphShape(part: .dropShine)
                    .stroke(QuickLogKind.water.iconBottom.opacity(0.35),
                            style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
            .keyframeAnimator(initialValue: QuickLogDropFall(), trigger: play) { view, fall in
                view.scaleEffect(x: still ? 1 : fall.squashX, y: still ? 1 : fall.squashY,
                                 anchor: QuickLogGlyphShape.dropBottom)
                    .offset(y: still ? 0 : fall.y)
                    .opacity(still ? 1 : fall.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.y) {
                    MoveKeyframe(-4 * amount)
                    LinearKeyframe(0, duration: 0.16, timingCurve: .easeIn)
                }
                KeyframeTrack(\.opacity) {
                    MoveKeyframe(amount < 1 ? 0.6 : 0.35)
                    LinearKeyframe(1, duration: 0.12, timingCurve: .easeOut)
                }
                KeyframeTrack(\.squashX) {
                    MoveKeyframe(CGFloat(1))
                    LinearKeyframe(1, duration: 0.15)
                    CubicKeyframe(1 + 0.14 * amount, duration: 0.07)
                    SpringKeyframe(1, duration: 0.42, spring: Spring(duration: 0.42, bounce: 0.35))
                }
                KeyframeTrack(\.squashY) {
                    MoveKeyframe(CGFloat(1))
                    LinearKeyframe(1, duration: 0.15)
                    CubicKeyframe(1 - 0.14 * amount, duration: 0.07)
                    SpringKeyframe(1, duration: 0.42, spring: Spring(duration: 0.42, bounce: 0.35))
                }
            }
        }
    }
}

/// A walking figure in mid-stride, its far limbs a shade softer for depth.
/// Picked, it bobs and leans in while its legs and arms swap four times
/// (twice on the opening play), ending where it started; each swap passes
/// through a real step, the leg swinging through bent and lifted
/// (`QuickLogWalkerShape`).
private struct QuickLogWalkGlyph: View {
    let play: QuickLogTabPlay

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let still = reduceMotion
        let subtle = play.subtle
        // The swaps: the second pair not on the opening play.
        let swaps: CGFloat = subtle ? 2 : 4
        let bob: CGFloat = subtle ? 0.8 : 1.2
        let late: CGFloat = subtle ? 0 : 1.2
        let lean: Double = subtle ? 3 : 6
        Color.clear
            .keyframeAnimator(initialValue: QuickLogStride(), trigger: play) { view, stride in
                let now = still ? QuickLogStride() : stride
                let limbs = StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                view.overlay {
                    ZStack {
                        QuickLogWalkerShape(phase: now.phase, part: .farLimbs)
                            .stroke(Color.white.opacity(0.55), style: limbs)
                        QuickLogWalkerShape(phase: now.phase, part: .torso)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: 2.7, lineCap: .round))
                        QuickLogWalkerShape(phase: now.phase, part: .head)
                            .fill(Color.white)
                        QuickLogWalkerShape(phase: now.phase, part: .nearLimbs)
                            .stroke(Color.white, style: limbs)
                    }
                    .rotationEffect(.degrees(now.lean), anchor: UnitPoint(x: 0.5, y: 0.94))
                    .offset(y: now.bob)
                }
            } keyframes: { _ in
                // At an even pace: the shape eases each swap in and out (a
                // cosine), resting a beat in each pose like a pendulum.
                KeyframeTrack(\.phase) {
                    MoveKeyframe(CGFloat(0))
                    LinearKeyframe(swaps, duration: 0.175 * Double(swaps))
                }
                // Highest as the legs pass each other.
                KeyframeTrack(\.bob) {
                    MoveKeyframe(CGFloat(0))
                    CubicKeyframe(-bob, duration: 0.0875)
                    CubicKeyframe(0, duration: 0.0875)
                    CubicKeyframe(-bob, duration: 0.0875)
                    CubicKeyframe(0, duration: 0.0875)
                    CubicKeyframe(-late, duration: 0.0875)
                    CubicKeyframe(0, duration: 0.0875)
                    CubicKeyframe(-late, duration: 0.0875)
                    CubicKeyframe(0, duration: 0.0875)
                }
                KeyframeTrack(\.lean) {
                    MoveKeyframe(0.0)
                    CubicKeyframe(lean, duration: 0.16)
                    LinearKeyframe(lean, duration: 0.36)
                    SpringKeyframe(0, duration: 0.3, spring: .smooth)
                }
            }
    }
}

/// A bowl of rice with a pair of chopsticks resting in it on the right,
/// cut clear of the bowl by a thin gap, and two wisps of steam, hidden at
/// rest. Picked, the wisps rise and fade one after the other while the
/// chopsticks dip in and come back.
private struct QuickLogFoodGlyph: View {
    let play: QuickLogTabPlay

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let still = reduceMotion
        let subtle = play.subtle
        let dip: CGFloat = subtle ? -10 : -16
        let steam = subtle ? 0.7 : 0.95
        ZStack {
            QuickLogGlyphShape(part: .rice)
                .fill(Color.white.opacity(0.62))
            QuickLogGlyphShape(part: .bowlLip)
                .fill(Color.white)
            QuickLogGlyphShape(part: .bowl)
                .fill(Color.white)
            QuickLogGlyphShape(part: .bowlFoot)
                .fill(Color.white)
            // The gap around the chopsticks, cut out of what's under them.
            chopsticks(width: 1.5 + 2 * 1.1, dip: dip, still: still)
                .blendMode(.destinationOut)
            chopsticks(width: 1.5, dip: dip, still: still)
            wisp(.steamLeft, delay: 0.05, peak: steam, still: still)
            wisp(.steamRight, delay: 0.22, peak: steam, still: still)
        }
        .compositingGroup()
    }

    /// The pair, turning about their top ends (the hand) as they dip.
    private func chopsticks(width: CGFloat, dip: CGFloat, still: Bool) -> some View {
        QuickLogGlyphShape(part: .chopsticks)
            .stroke(Color.white, style: StrokeStyle(lineWidth: width, lineCap: .round))
            .keyframeAnimator(initialValue: CGFloat(0), trigger: play) { view, angle in
                view.rotationEffect(.degrees(still ? 0 : angle), anchor: QuickLogGlyphShape.chopsticksHand)
            } keyframes: { _ in
                MoveKeyframe(CGFloat(0))
                CubicKeyframe(dip, duration: 0.22)
                SpringKeyframe(0, duration: 0.38, spring: Spring(duration: 0.38, bounce: 0.25))
            }
    }

    /// A wisp of steam: after `delay`, rises 6 points over 0.9 s, showing
    /// and fading on the way.
    private func wisp(_ part: QuickLogGlyphShape.Part, delay: Double, peak: Double, still: Bool) -> some View {
        QuickLogGlyphShape(part: part)
            .stroke(Color.white, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            .keyframeAnimator(initialValue: QuickLogSteam(), trigger: play) { view, steam in
                view.offset(y: still ? 0 : steam.rise)
                    .opacity(still ? 0 : steam.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.rise) {
                    MoveKeyframe(CGFloat(2))
                    LinearKeyframe(2, duration: delay)
                    LinearKeyframe(-4, duration: 0.9, timingCurve: .easeOut)
                }
                KeyframeTrack(\.opacity) {
                    MoveKeyframe(0.0)
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(peak, duration: 0.25, timingCurve: .easeOut)
                    LinearKeyframe(peak, duration: 0.2)
                    LinearKeyframe(0, duration: 0.45, timingCurve: .easeIn)
                }
            }
    }
}

// MARK: - Motion values

nonisolated private struct QuickLogDropFall: Sendable {
    var y: CGFloat = 0
    var squashX: CGFloat = 1
    var squashY: CGFloat = 1
    var opacity: Double = 1
}

nonisolated private struct QuickLogRipple: Sendable {
    var scale: CGFloat = 0.45
    var opacity: Double = 0
}

/// The walker's stride: `phase` how many swaps it's through (0 the rest
/// pose, 1 the other, 2 the rest pose again…), `bob` in points, `lean` in
/// degrees.
nonisolated private struct QuickLogStride: Sendable {
    var phase: CGFloat = 0
    var bob: CGFloat = 0
    var lean: Double = 0
}

nonisolated private struct QuickLogSteam: Sendable {
    var rise: CGFloat = 0
    var opacity: Double = 0
}

// MARK: - Shapes

/// The drop's and the bowl's parts on a unit square, scaled to their
/// frame. Strokes (the shine, the ripple, the chopsticks, the steam) are
/// open paths stroked by the caller in points.
nonisolated private struct QuickLogGlyphShape: Shape {
    nonisolated enum Part {
        case drop, dropShine, ripple
        case rice, bowlLip, bowl, bowlFoot, chopsticks, steamLeft, steamRight
    }

    var part: Part

    /// Where the drop squashes from, and where the ripple spreads from.
    static let dropBottom = UnitPoint(x: 0.5, y: 0.92)
    static let rippleCentre = UnitPoint(x: 0.5, y: 0.94)
    /// The chopsticks' top ends, which they turn about as they dip.
    static let chopsticksHand = UnitPoint(x: 0.94, y: 0.08)

    func path(in rect: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
            CGRect(origin: p(x, y), size: CGSize(width: width * rect.width, height: height * rect.height))
        }
        var path = Path()
        switch part {
        case .drop:
            // A point at the top swelling into a round bottom (a circle of
            // radius 0.32 about (0.5, 0.6), its quarters as cubics).
            path.move(to: p(0.5, 0.03))
            path.addCurve(to: p(0.82, 0.6), control1: p(0.56, 0.14), control2: p(0.82, 0.36))
            path.addCurve(to: p(0.5, 0.92), control1: p(0.82, 0.777), control2: p(0.677, 0.92))
            path.addCurve(to: p(0.18, 0.6), control1: p(0.323, 0.92), control2: p(0.18, 0.777))
            path.addCurve(to: p(0.5, 0.03), control1: p(0.18, 0.36), control2: p(0.44, 0.14))
            path.closeSubpath()
        case .dropShine:
            path.move(to: p(0.302, 0.57))
            path.addQuadCurve(to: p(0.43, 0.811), control: p(0.276, 0.754))
        case .ripple:
            path.addEllipse(in: box(0.12, 0.87, 0.76, 0.14))
        case .rice:
            path.move(to: p(0.13, 0.555))
            path.addQuadCurve(to: p(0.73, 0.555), control: p(0.43, 0.2))
            path.closeSubpath()
        case .bowlLip:
            path.addRoundedRect(in: box(0.04, 0.515, 0.78, 0.07),
                                cornerSize: CGSize(width: 0.035 * rect.width, height: 0.035 * rect.height),
                                style: .continuous)
        case .bowl:
            path.move(to: p(0.06, 0.55))
            path.addLine(to: p(0.8, 0.55))
            path.addCurve(to: p(0.43, 0.87), control1: p(0.8, 0.74), control2: p(0.63, 0.87))
            path.addCurve(to: p(0.06, 0.55), control1: p(0.23, 0.87), control2: p(0.06, 0.74))
            path.closeSubpath()
        case .bowlFoot:
            path.addRoundedRect(in: box(0.33, 0.85, 0.2, 0.075),
                                cornerSize: CGSize(width: 0.025 * rect.width, height: 0.025 * rect.height),
                                style: .continuous)
        case .chopsticks:
            path.move(to: p(0.55, 0.5))
            path.addLine(to: p(0.9, 0.05))
            path.move(to: p(0.62, 0.53))
            path.addLine(to: p(0.98, 0.11))
        case .steamLeft:
            path.move(to: p(0.26, 0.33))
            path.addCurve(to: p(0.26, 0.07), control1: p(0.18, 0.24), control2: p(0.34, 0.16))
        case .steamRight:
            path.move(to: p(0.43, 0.3))
            path.addCurve(to: p(0.43, 0.04), control1: p(0.35, 0.21), control2: p(0.51, 0.13))
        }
        return path
    }
}

/// The walker on a unit square, facing right: a head, a torso leaning in a
/// little, and each side's arm and leg swinging between their two stride
/// poses as `phase` runs on (0, at rest: the near arm swung forward, clear
/// of the torso, and the near leg pushing off behind; 1 the other way
/// round; 2 back again, and so on). A limb swings by turning about its
/// joints, so it keeps its length on the way instead of cutting across,
/// and the limbs never meet on one line as they pass each other: the leg
/// swinging through bends its knee and lifts its foot, and the arms part,
/// the one swinging forward bending at the elbow. Limbs and torso are open
/// paths, stroked by the caller.
nonisolated private struct QuickLogWalkerShape: Shape {
    nonisolated enum Part { case head, torso, nearLimbs, farLimbs }

    var phase: CGFloat
    var part: Part

    private static let head = CGPoint(x: 0.56, y: 0.125)
    private static let headRadius: CGFloat = 0.098
    private static let neck = CGPoint(x: 0.525, y: 0.285)
    private static let shoulder = CGPoint(x: 0.52, y: 0.33)
    private static let hip = CGPoint(x: 0.445, y: 0.56)
    private static let armForward = (elbow: CGPoint(x: 0.625, y: 0.445), hand: CGPoint(x: 0.725, y: 0.49))
    private static let armBack = (elbow: CGPoint(x: 0.4, y: 0.43), hand: CGPoint(x: 0.315, y: 0.52))
    private static let legForward = (knee: CGPoint(x: 0.565, y: 0.735), foot: CGPoint(x: 0.635, y: 0.93))
    private static let legBack = (knee: CGPoint(x: 0.415, y: 0.75), foot: CGPoint(x: 0.275, y: 0.885))

    /// As the legs pass, the one swinging through: its thigh turned on
    /// forward and its shin back (radians, forward positive), a bent knee
    /// and a foot lifted clear of the one standing.
    private static let swingThigh: CGFloat = 12 * .pi / 180
    private static let swingShin: CGFloat = -35 * .pi / 180
    /// As the arms pass: the one swinging forward a little ahead and bent
    /// at the elbow, the one swinging back a little behind and straighter.
    private static let leadUpper: CGFloat = 6 * .pi / 180
    private static let leadFore: CGFloat = 30 * .pi / 180
    private static let trailUpper: CGFloat = -6 * .pi / 180
    private static let trailFore: CGFloat = -4 * .pi / 180

    func path(in rect: CGRect) -> Path {
        func p(_ point: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX + point.x * rect.width, y: rect.minY + point.y * rect.height)
        }
        // 1 in the rest pose (the near arm forward, the near leg back), 0 in
        // the other, eased in and out of each.
        let t = (cos(phase * .pi) + 1) / 2
        // 0 in either pose, 1 as the limbs pass each other.
        let across = sin(phase * .pi)
        let pass = across * across
        // The near leg swings through on the first swap, the third…, the
        // far one on the others; each side's arm swings the other way.
        let nearLegSwings = Int(phase.rounded(.down)).isMultiple(of: 2)
        var path = Path()
        // From `root` through its joint (knee, elbow) to its end (foot,
        // hand), between pose `a` (t = 0) and pose `b` (t = 1), each segment
        // turned on by its bend × `pass`.
        func limb(from root: CGPoint, _ a: (CGPoint, CGPoint), _ b: (CGPoint, CGPoint),
                  bend: (upper: CGFloat, lower: CGFloat)) {
            let joint = Self.turned(from: root, a: (root, a.0), b: (root, b.0), t, by: bend.upper * pass)
            let end = Self.turned(from: joint, a: (a.0, a.1), b: (b.0, b.1), t, by: bend.lower * pass)
            path.move(to: p(root))
            path.addLine(to: p(joint))
            path.addLine(to: p(end))
        }
        let swingLeg = (upper: Self.swingThigh, lower: Self.swingShin)
        let lead = (upper: Self.leadUpper, lower: Self.leadFore)
        let trail = (upper: Self.trailUpper, lower: Self.trailFore)
        let still: (upper: CGFloat, lower: CGFloat) = (0, 0)
        switch part {
        case .head:
            let radius = Self.headRadius * rect.width
            let centre = p(Self.head)
            path.addEllipse(in: CGRect(x: centre.x - radius, y: centre.y - radius, width: 2 * radius, height: 2 * radius))
        case .torso:
            path.move(to: p(Self.neck))
            path.addLine(to: p(Self.hip))
        case .nearLimbs:
            limb(from: Self.hip, Self.legForward, Self.legBack, bend: nearLegSwings ? swingLeg : still)
            limb(from: Self.shoulder, Self.armBack, Self.armForward, bend: nearLegSwings ? trail : lead)
        case .farLimbs:
            limb(from: Self.hip, Self.legBack, Self.legForward, bend: nearLegSwings ? still : swingLeg)
            limb(from: Self.shoulder, Self.armForward, Self.armBack, bend: nearLegSwings ? lead : trail)
        }
        return path
    }

    /// Where a segment ends, from `start`: the segment as it runs in pose
    /// `a` and in pose `b`, its angle (from straight down, forward
    /// positive) and length eased between the two by `t`, then turned on
    /// by `extra`. Exactly pose `a`'s at 0 and `b`'s at 1.
    private static func turned(from start: CGPoint, a: (CGPoint, CGPoint), b: (CGPoint, CGPoint),
                               _ t: CGFloat, by extra: CGFloat) -> CGPoint {
        let angleA = atan2(a.1.x - a.0.x, a.1.y - a.0.y)
        let angleB = atan2(b.1.x - b.0.x, b.1.y - b.0.y)
        let lengthA = hypot(a.1.x - a.0.x, a.1.y - a.0.y)
        let lengthB = hypot(b.1.x - b.0.x, b.1.y - b.0.y)
        let angle = angleA + (angleB - angleA) * t + extra
        let length = lengthA + (lengthB - lengthA) * t
        return CGPoint(x: start.x + sin(angle) * length, y: start.y + cos(angle) * length)
    }
}

// MARK: - Tabs' words and colours

private extension QuickLogKind {
    /// The tabs, in order.
    static let tabs: [QuickLogKind] = [.water, .steps, .food]

    /// The mono caps word under its icon.
    var tabTitle: String {
        switch self {
        case .water: return String(localized: "WATER", comment: "Quick log tab: the word under one of three tiles side by side, keep it short")
        case .steps: return String(localized: "WALK", comment: "Quick log tab: the word under one of three tiles side by side, keep it short")
        case .food: return String(localized: "FOOD", comment: "Quick log tab: the word under one of three tiles side by side, keep it short")
        }
    }

    /// What VoiceOver calls its tile, in plain words.
    var tabSpoken: String {
        switch self {
        case .water: return String(localized: "Water", comment: "Quick log tab, as VoiceOver says it: logs water")
        case .steps: return String(localized: "Walk", comment: "Quick log tab, as VoiceOver says it: logs a walk without the phone or Watch")
        case .food: return String(localized: "Food", comment: "Quick log tab, as VoiceOver says it: logs a meal")
        }
    }

    /// The tab's colour, the app's own for it: the picked tile's border and
    /// glow, and the glow under its icon. The walk is the member's steps
    /// colour (2026-11-30 review: the "+ Walk" pill and the dock's Walk
    /// button open this tab in it, and it turned green here).
    var tabTint: Color {
        switch self {
        case .water: return TodayTone.water
        case .steps: return HealthTone.steps
        case .food: return FoodPalette.energyEnd
        }
    }

    /// The icon's gradient, light at the top to deep at the bottom. In
    /// light mode the deep ends are the tab colours above (water's blue, the
    /// picked steps colour, the energy bar's pink); in dark mode both ends
    /// sit a little deeper, so the icons don't glare off the dark tiles.
    var iconTop: Color {
        switch self {
        case .water: return Color(light: 0x8EC2FF, dark: 0x7CB2F4)
        case .steps: return Self.walkIcon.top
        case .food: return Color(light: 0xFDA35C, dark: 0xF4924C)
        }
    }

    var iconBottom: Color {
        switch self {
        case .water: return Color(light: 0x1F74E0, dark: 0x1860C2)
        case .steps: return Self.walkIcon.bottom
        case .food: return Color(light: 0xDB2777, dark: 0xBF1E65)
        }
    }

    /// The walk icon's two ends in each steps colour (`StepsTone`): the
    /// deep end is the pick's light-mode colour, the top a light tint of it.
    private static var walkIcon: (top: Color, bottom: Color) {
        switch HealthPalette.shared.steps {
        case .teal: return (Color(light: 0x5EEAD4, dark: 0x55D3BF), Color(light: 0x0F9E94, dark: 0x0C8279))
        case .lime: return (Color(light: 0xC6F07A, dark: 0xB2D86E), Color(light: 0x5E9E12, dark: 0x4D820F))
        case .aqua: return (Color(light: 0x67E8F9, dark: 0x5DD1E0), Color(light: 0x0E9FB8, dark: 0x0B8297))
        }
    }
}

// MARK: - Previews

#Preview("Quick log tabs") {
    @Previewable @State var kind = QuickLogKind.food
    VStack {
        QuickLogTabTiles(selection: kind) { new in
            withAnimation(.easeOut(duration: 0.15)) { kind = new }
        }
        Spacer()
    }
    .background(DS.ink)
}
