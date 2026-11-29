//
//  PillarRing.swift
//  GymWorkout
//
//  The pillar ring (owner-approved 2026-11-28): a pillar's rolling 7-day
//  score as an arc from 12 o'clock, the same ring at two sizes, so a tap on
//  Today's small one opens a page with its big one.
//
//  - Colour is the score's band, never the pillar's: green from 65, orange
//    from 45, red under it (`PillarPalette.arc`), each arc a gradient from a
//    mid-tone tail at 12 o'clock to a deeper head at the score. No score
//    leaves the grey track alone and a "—", never a 0.
//  - The arc is drawn as the mockup drew it: short overlapping strokes mixed
//    tail → head in OKLab, a round cap in the tail colour at 12 o'clock and
//    one in the head colour at the score, drawn last, so a full ring closes
//    on its head and the gradient's seam never shows. Every part follows the
//    same progress (trims and one rotation), so the arc draws in as one.
//  - The first time the ring is seen the arc draws in and the number counts
//    up from 0 through every whole number to the score, easing gently into
//    it (owner 2026-11-29: "tăng dần từ 0… nhẹ nhàng"); the hero waits for
//    its page to finish sliding in, Today's rings start once scrolled into
//    view (`PillarRingReveal`). Later changes count from the old score.
//    Reduce Motion shows the score at once.
//  - Hero (the pillar page, about 200 pt): a thin wash track, one soft
//    shadow under the arc, a frosted white disc (the app's raised grey in
//    dark) holding the one big number on the page (60 pt) and the status
//    word in the band's deep colour. Tile (Today's Overview card, 88 pt,
//    owner's pick B 2026-11-29): the same disc and shadow, smaller, on the
//    pillar's scene, the number (22 pt) and no word; the three tiles count
//    up one after another (`delay`). Compact (92 pt, now only in previews):
//    a neutral track, the number (22 pt) inside, no word.
//

import SwiftUI

struct PillarRing: View {
    enum Size {
        /// The pillar page's ring: about 200 pt across, a frosted disc in the
        /// middle with the number (60 pt) and the status word.
        case hero
        /// Today's Overview card's scene tiles: 88 pt on the pillar's art, a
        /// white disc with the number (22 pt), no word.
        case tile
        /// A plain ring on a card: 92 pt, the number (22 pt) inside, no word.
        case compact
    }

    let score: Int?
    let band: PillarBand
    /// The status word under the number, hero only: "Short on sleep",
    /// "Not tracked".
    let word: String?
    let size: Size
    /// The faint full circle under the arc. Nil gives the neutral one a card
    /// takes; the hero passes its pillar's wash, tuned to its sky
    /// (`PillarPalette.track`).
    let track: Color?
    /// Seconds added before the draw-in, so Today's three tiles count up one
    /// after another.
    let delay: Double

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// False until the ring first appears; then the arc draws in from 12
    /// o'clock and the number rolls up from 0.
    @State private var revealed = false

    init(score: Int?, band: PillarBand, word: String?, size: Size, track: Color? = nil, delay: Double = 0) {
        self.score = score
        self.band = band
        self.word = word
        self.size = size
        self.track = track
        self.delay = delay
    }

    var body: some View {
        let metrics = PillarRingMetrics(size)
        let value = score.map { min(100, max(0, $0)) }
        let shown = revealed || reduceMotion
        ZStack {
            Circle()
                .inset(by: metrics.inset)
                .stroke(trackColor, lineWidth: metrics.trackWidth)
            if let value, value > 0 {
                PillarArc(progress: shown ? CGFloat(value) / 100 : 0, band: band, metrics: metrics,
                          shadow: size != .compact)
            }
            if let disc = metrics.disc {
                PillarRingDisc(diameter: disc)
            }
            figure(value, shown: shown, metrics)
        }
        .frame(width: metrics.side, height: metrics.side)
        .animation(reduceMotion ? nil : .smooth(duration: 0.7), value: score)
        .modifier(PillarRingReveal(onScreen: size == .hero, reveal: reveal))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(value))
    }

    // MARK: The number and the word

    /// "35%" (the "%" small and grey beside it), or a grey "—" with no
    /// score; on the hero the status word under it.
    private func figure(_ value: Int?, shown: Bool, _ metrics: PillarRingMetrics) -> some View {
        VStack(spacing: 5) {
            if let value {
                let number = shown ? value : 0
                HStack(alignment: .firstTextBaseline, spacing: metrics.percentGap) {
                    // The room the final number takes (hidden), and the
                    // count drawn in it from the right: the "%" stays put
                    // while the digits grow from 0 to the score.
                    Text(verbatim: "\(value)")
                        .font(.ui(metrics.number, .bold))
                        .tracking(metrics.numberTracking)
                        .monospacedDigit()
                        .hidden()
                        .overlay(alignment: .trailing) {
                            CountingNumber(value: Double(number))
                                .font(.ui(metrics.number, .bold))
                                .tracking(metrics.numberTracking)
                                .monospacedDigit()
                                .foregroundStyle(numberColor)
                                .fixedSize()
                        }
                    Text(verbatim: "%")
                        .font(.ui(metrics.percent, .semibold))
                        .foregroundStyle(percentColor)
                }
            } else {
                Text(verbatim: "—")
                    .font(.ui(metrics.number, .semibold))
                    .foregroundStyle(dashColor)
            }
            if size == .hero, let word {
                Text(word)
                    .font(.ui(15, .semibold))
                    .tracking(-0.1)
                    .foregroundStyle(PillarPalette.deep(band))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: metrics.textWidth)
        .padding(.top, size == .hero ? 2 : 0)
    }

    /// On a disc (the hero, the tiles) the disc's own ink; on a card the
    /// app's foreground.
    private var numberColor: Color {
        size != .compact ? Color(light: 0x15171A, dark: 0xF5F6F7) : DS.silver
    }

    private var percentColor: Color {
        size != .compact ? Color(light: 0x7E838C, dark: 0x8C929A) : DS.silver.opacity(0.5)
    }

    private var dashColor: Color {
        size != .compact ? Color(light: 0xA0A4AB, dark: 0x6B7079) : DS.silver.opacity(0.35)
    }

    private var trackColor: Color {
        track ?? DS.silver.opacity(scheme == .dark ? 0.10 : 0.07)
    }

    /// VoiceOver: "35 of 100, Short on sleep", or the word alone with no
    /// score. Callers that know the pillar say it instead.
    private func spoken(_ value: Int?) -> String {
        let number = value.map { String(localized: "\($0) of 100", comment: "Pillar ring, VoiceOver: the score out of 100") }
        let parts = [number, word].compactMap { $0 }
        return parts.isEmpty ? String(localized: "Not tracked") : parts.joined(separator: ", ")
    }

    // MARK: Motion

    private func reveal() {
        guard !revealed else { return }
        guard !reduceMotion else {
            revealed = true
            return
        }
        // One animation for the arc and the count, so they land together:
        // a soft start and a long, slowing finish into the score. The hero
        // starts once its page has slid in (about 0.35 s), so the count is
        // seen from 0; Today's tiles start as they come into view, each
        // `delay` after the one before.
        let ease = Animation.timingCurve(0.22, 0.61, 0.36, 1, duration: size == .hero ? 1.6 : 1.3)
        withAnimation(ease.delay((size == .hero ? 0.35 : 0.1) + delay)) {
            revealed = true
        }
    }
}

/// A whole number that counts through every value between its old and new
/// one while an animation runs (0, 1, 2 … 57) instead of jumping to the end:
/// SwiftUI steps `value` along the animation's curve and the text shows it
/// rounded. With no animation (Reduce Motion) it shows the value at once.
private struct CountingNumber: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(verbatim: "\(Int(value.rounded()))")
    }
}

// MARK: - Pieces

/// When the draw-in starts. The hero is on screen as its page is pushed, so
/// it starts on appearing. Today's rings sit low in a scroll view whose
/// cards all appear at launch, far below the fold, so theirs waits until
/// half the ring is in the scroll view's visible part, and the number rolls
/// up where it's seen. Outside a scroll view (a preview) it starts at once.
private struct PillarRingReveal: ViewModifier {
    /// Starts on appearing (the hero).
    let onScreen: Bool
    let reveal: () -> Void

    func body(content: Content) -> some View {
        if onScreen {
            content.onAppear(perform: reveal)
        } else {
            content.onGeometryChange(for: Bool.self) { proxy in
                guard let visible = proxy.bounds(of: .scrollView) else { return true }
                let ring = CGRect(origin: .zero, size: proxy.size)
                let shown = ring.intersection(visible)
                return !shown.isNull && shown.height >= ring.height * 0.5
            } action: { visible in
                if visible { reveal() }
            }
        }
    }
}

/// The ring's measurements in each size, from the approved mockups: the
/// hero's 13 pt arc on a 92 pt radius (197 pt across) around a 150 pt disc,
/// its track 7 pt; Today's 10 pt arc on a 40 pt radius in 92 pt, its track
/// as wide as the arc.
private struct PillarRingMetrics {
    let side: CGFloat
    let lineWidth: CGFloat
    /// From the frame's edge to the arc's centre line.
    let inset: CGFloat
    let trackWidth: CGFloat
    /// How many short strokes the arc's gradient is drawn in.
    let segments: Int
    let disc: CGFloat?
    let number: CGFloat
    let numberTracking: CGFloat
    let percent: CGFloat
    let percentGap: CGFloat
    /// The widest the number and the word may run inside the ring.
    let textWidth: CGFloat

    init(_ size: PillarRing.Size) {
        switch size {
        case .hero:
            side = 197
            lineWidth = 13
            inset = 6.5
            trackWidth = 7
            segments = 40
            disc = 150
            number = 60
            numberTracking = -1.8
            percent = 26
            percentGap = 3
            textWidth = 132
        case .tile:
            side = 88
            lineWidth = 9
            inset = 5.5
            trackWidth = 7
            segments = 32
            disc = 61
            number = 22
            numberTracking = -0.6
            percent = 10
            percentGap = 1
            textWidth = 54
        case .compact:
            side = 92
            lineWidth = 10
            inset = 6
            trackWidth = 10
            segments = 28
            disc = nil
            number = 22
            numberTracking = -0.5
            percent = 11
            percentGap = 1
            textWidth = 68
        }
    }

    /// The arc's centre-line radius.
    var radius: CGFloat { side / 2 - inset }
}

/// The score's arc: the tail's round cap at 12 o'clock, the strokes mixed
/// tail → head, the head's round cap at the score on top. Strokes overlap by
/// almost a stroke each, so no hairline shows between them.
private struct PillarArc: View {
    /// 0…1 of the circle.
    let progress: CGFloat
    let band: PillarBand
    let metrics: PillarRingMetrics
    /// The hero's one soft shadow in the band's deep shade; none on a card.
    let shadow: Bool

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let ramp = PillarPalette.arcRamp(band, dark: scheme == .dark, count: metrics.segments)
        let ends = PillarPalette.arc(band)
        let count = CGFloat(ramp.count)
        ZStack {
            if shadow {
                Circle()
                    .inset(by: metrics.inset)
                    .trim(from: 0, to: progress)
                    .stroke(PillarPalette.arcShadow(band),
                            style: StrokeStyle(lineWidth: metrics.lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .offset(y: 1.8)
                    .blur(radius: 3)
            }
            cap(ends.tail)
            ForEach(ramp.indices, id: \.self) { index in
                Circle()
                    .inset(by: metrics.inset)
                    .trim(from: progress * CGFloat(index) / count,
                          to: progress * min(1, (CGFloat(index) + 1.9) / count))
                    .stroke(ramp[index], style: StrokeStyle(lineWidth: metrics.lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            cap(ends.head)
                .rotationEffect(.degrees(360 * progress))
        }
        .opacity(progress > 0 ? 1 : 0)
    }

    /// A round end on the arc's centre line at 12 o'clock.
    private func cap(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: metrics.lineWidth, height: metrics.lineWidth)
            .offset(y: -metrics.radius)
    }
}

/// The hero's disc: white over a blur of the scene in light (a frosted
/// white, 93%), the app's raised grey in dark, a hairline rim and one soft
/// shadow under it.
private struct PillarRingDisc: View {
    let diameter: CGFloat

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            Circle()
                .fill(dark ? Color.black.opacity(0.35) : Color(hex: 0x1B1F3A, opacity: 0.10))
                .offset(y: 3)
                .blur(radius: 6)
            Circle()
                .fill(.ultraThinMaterial)
            Circle()
                .fill(dark ? Color(hex: 0x1B1E22, opacity: 0.86) : Color.white.opacity(0.93))
            Circle()
                .inset(by: 0.4)
                .stroke(Color.white.opacity(dark ? 0.10 : 1), lineWidth: 0.8)
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Rings") {
    VStack(spacing: 28) {
        HStack(spacing: 8) {
            PillarRing(score: 78, band: .good, word: nil, size: .compact)
            PillarRing(score: 56, band: .warning, word: nil, size: .compact)
            PillarRing(score: 35, band: .low, word: nil, size: .compact)
            PillarRing(score: nil, band: .untracked, word: nil, size: .compact)
        }
        HStack(spacing: 12) {
            PillarRing(score: 100, band: .good, word: "On track", size: .hero)
            PillarRing(score: nil, band: .untracked, word: "Not tracked", size: .hero)
        }
        .scaleEffect(0.8)
    }
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.ink)
}
#endif
