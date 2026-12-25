//
//  ProgressKit.swift
//  GymWorkout
//
//  The Progress tab's look (2026-12-23, the owner picked "B, iPad mức 2"):
//  one set of colours, marks, charts and cards for the front page and every
//  page behind it.
//
//  Each colour says one thing (the owner's rule): green, a goal reached;
//  orange, one missed; grey, a day or a week still running, or nothing to
//  judge; black, numbers, trend lines and charts without a goal. A dotted
//  line is always the goal, and bars always start at zero.
//
//  Charts draw in once, where they're first seen; Reduce Motion shows them
//  whole. Each one is a single stop for VoiceOver, read by its caller's
//  words.
//

import SwiftUI

// MARK: - Colours

enum ProgressTone {
    /// A goal reached.
    static let reached = Color(light: 0x1FA84C, dark: 0x2FC45E)
    /// A goal missed. Measured against `reached`: 3:1 on the card, and a
    /// colour-blind reader still has the goal line and the "!" sign.
    static let missed = Color(light: 0xF06F1A, dark: 0xFF8F33)

    /// The light ends of the bars' and rings' gradients.
    static let reachedTop = Color(light: 0x3DB95E, dark: 0x74E08C)
    static let ringStart = Color(light: 0x55C97B, dark: 0x74E08C)
    static let missedTop = Color(light: 0xF88B45, dark: 0xFFAA62)

    static let text2 = ink(0.60, 0.62)
    static let text3 = ink(0.56, 0.58)
    /// Chevrons.
    static let faint = ink(0.22, 0.24)
    static let hairline = ink(0.07, 0.09)
    /// Grey buttons and the switch.
    static let track = ink(0.065, 0.10)
    /// An arc, bar or ring still to fill, and days without data.
    static let idle = ink(0.085, 0.13)
    /// Today or this week, still running.
    static let running = ink(0.36, 0.46)
    /// On the figure: a muscle trained without a goal to judge it by, a step
    /// darker than one not trained.
    static let helper = ink(0.24, 0.34)
    /// Past bars in a chart without a goal.
    static let neutral = ink(0.15, 0.20)

    /// Where a trend line starts; it ends in ink.
    static let lineStart = Color(light: 0xA3A6AA, dark: 0x73777D)
    /// Labels and buttons that float on the ground.
    static let pill = Color(light: 0xFFFFFF, dark: 0x2A2E33)
    /// The switch's thumb on a card, whose dark is lighter than the page's.
    static let pillOnCard = Color(light: 0xFFFFFF, dark: 0x51565D)
    static let glass = Color(uiColor: UIColor {
        UIColor(white: 1, alpha: $0.userInterfaceStyle == .dark ? 0.07 : 0.66)
    })
    /// The iPhone page's pale green top. The iPad has the plain ground
    /// (owner, 2026-12-23: too much green there).
    static let mist = Color(light: 0xE2F5E6, dark: 0x0A170E)
    /// Round a trend's last dot, on the page.
    static let dotRing = Color(light: 0xFFFFFF, dark: 0x08090A)

    /// Last night's stages, in the Sleep page's own purple.
    static let deepSleep = Color(light: 0x4A4F96, dark: 0xC6C8E8)
    static let coreSleep = Color(light: 0x8C90CC, dark: 0x8C90CC)
    static let remSleep = Color(light: 0xC6C8E8, dark: 0x5A5FA6)

    /// The app's foreground at one opacity in light and another in dark.
    private static func ink(_ light: Double, _ dark: Double) -> Color {
        Color(uiColor: UIColor {
            $0.userInterfaceStyle == .dark
                ? UIColor(Color(hex: 0xF5F6F7, opacity: dark))
                : UIColor(Color(hex: 0x08090A, opacity: light))
        })
    }
}

enum ProgressMotion {
    /// A page's one main motion: its ring, bars or line drawing in.
    static let draw = Animation.easeOut(duration: 0.7)
    static let change = Animation.easeOut(duration: 0.35)
}

// MARK: - Verdicts

/// A few words on where something stands, with the sign that says it before
/// the words are read.
struct ProgressStatus: Hashable {
    enum Mark: Hashable { case reached, missed, record, up, plain }
    var mark: Mark = .plain
    var text: String
}

/// Green tick, orange "!", green cup or green arrow.
struct ProgressMark: View {
    enum Kind { case reached, missed, record, up }
    let kind: Kind
    var size: CGFloat = 15

    var body: some View {
        Group {
            switch kind {
            case .reached:
                Image(systemName: "checkmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, ProgressTone.reached)
            case .missed:
                Image(systemName: "exclamationmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, ProgressTone.missed)
            case .record:
                Image(systemName: "trophy.fill")
                    .foregroundStyle(ProgressTone.reached)
            case .up:
                Image(systemName: "arrowtriangle.up.fill")
                    .foregroundStyle(ProgressTone.reached)
            }
        }
        .font(.system(size: size, weight: .bold))
        .accessibilityHidden(true)
    }
}

struct ProgressStatusLine: View {
    let status: ProgressStatus
    var size: CGFloat = 12.8
    /// Two beside a picture, where one is too narrow.
    var lines = 1

    var body: some View {
        HStack(alignment: lines > 1 ? .firstTextBaseline : .center, spacing: 5) {
            switch status.mark {
            case .reached: ProgressMark(kind: .reached, size: size * 1.12)
            case .missed: ProgressMark(kind: .missed, size: size * 1.12)
            case .record: ProgressMark(kind: .record, size: size * 0.98)
            case .up: ProgressMark(kind: .up, size: size * 0.72)
            case .plain: EmptyView()
            }
            Text(status.text)
                .font(.ui(size, .semibold))
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(lines)
                .minimumScaleFactor(0.78)
                .multilineTextAlignment(.leading)
        }
    }
}

// MARK: - Numbers

/// A number with its words: "7 h 19 /night", "8/9", "+10% · 8 wk". The
/// numbers are large and black, the words small and grey, so the figure is
/// read before its unit in every language's order.
struct ProgressFigure: Hashable {
    struct Run: Hashable {
        var text: String
        var large: Bool
        /// Quieter than a unit: what the number covers ("7-day average").
        var isNote = false
    }

    private(set) var runs: [Run]

    /// Every number in `text` large, everything else small. Where only one
    /// of several numbers leads ("8/12 weeks on target"), the caller wraps it
    /// in `lead(_:)` and the rest stays small, wherever a language puts it.
    init(_ text: String) {
        if let open = text.firstIndex(of: Self.leadOpen), let close = text[open...].firstIndex(of: Self.leadClose) {
            runs = [Run(text: String(text[..<open]), large: false),
                    Run(text: String(text[text.index(after: open)..<close]), large: true),
                    Run(text: String(text[text.index(after: close)...]), large: false)].filter { !$0.text.isEmpty }
            return
        }
        var runs: [Run] = []
        let characters = Array(text)
        for (index, character) in characters.enumerated() {
            let next = index + 1 < characters.count ? characters[index + 1] : nil
            let previous = index > 0 ? characters[index - 1] : nil
            let large: Bool
            if character.isNumber {
                large = true
            } else if Self.signs.contains(character) {
                large = next?.isNumber == true && previous?.isNumber != true
            } else if Self.separators.contains(character) {
                large = previous?.isNumber == true && next?.isNumber == true
            } else {
                large = false
            }
            if runs.last?.large == large {
                runs[runs.count - 1].text.append(character)
            } else {
                runs.append(Run(text: String(character), large: large))
            }
        }
        self.runs = runs
    }

    /// `value` large and `small` after it, whatever they hold ("8" "/9").
    init(_ value: String, small: String) {
        runs = [Run(text: value, large: true), Run(text: small, large: false)]
    }

    /// The same figure with small words after it.
    func adding(small text: String) -> ProgressFigure {
        var copy = self
        copy.runs.append(Run(text: text, large: false))
        return copy
    }

    /// The same figure with a quiet note after it: "7-day average", a
    /// tapped bar's day.
    func adding(note text: String) -> ProgressFigure {
        var copy = self
        copy.runs.append(Run(text: "\u{2002}\(text)", large: false, isNote: true))
        return copy
    }

    /// As one string, for VoiceOver.
    var plain: String { runs.map(\.text).joined().replacingOccurrences(of: "\u{2002}", with: ", ") }

    /// Marks the part of a localized sentence to set large. Unicode's own
    /// isolate signs: they draw nothing.
    static func lead(_ text: String) -> String { "\(leadOpen)\(text)\(leadClose)" }
    private static let leadOpen: Character = "\u{2068}", leadClose: Character = "\u{2069}"

    /// Decimal and grouping separators: they belong to the number only
    /// between two digits ("9.213", "1 234" with French's narrow space).
    private static let separators: Set<Character> = [".", ",", "\u{202F}", "'", "’"]
    private static let signs: Set<Character> = ["+", "-", "−"]

    func text(size: CGFloat, small: CGFloat, smallColor: Color = ProgressTone.text2) -> Text {
        var whole = AttributedString()
        for (index, run) in runs.enumerated() {
            var part = AttributedString(run.text)
            part.font = run.large ? .ui(size, .bold) : run.isNote ? .ui(max(12, small * 0.61), .medium) : .ui(small, .semibold)
            part.foregroundColor = run.large ? DS.silver : smallColor
            part.tracking = run.large ? size * -0.032 : run.isNote ? 0 : small * -0.012
            // "+10%": a breath between the number and a sign set small.
            if run.large, index + 1 < runs.count, runs[index + 1].text.hasPrefix("%") {
                part[part.index(beforeCharacter: part.endIndex)..<part.endIndex].tracking = size * 0.05
            }
            whole += part
        }
        return Text(whole)
    }
}

/// A figure that counts to its value as it first appears, and again from the
/// old value when it changes.
struct ProgressCount: View {
    let value: Double
    var from: Double = 0
    var size: CGFloat
    var small: CGFloat
    /// The words read by VoiceOver; the figure's own when nil.
    var spoken: String? = nil
    let figure: (Double) -> ProgressFigure

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double?

    var body: some View {
        CountingFigure(value: shown ?? (reduceMotion ? value : from), size: size, small: small, figure: figure)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken ?? figure(value).plain))
            .onAppear {
                guard shown == nil else { return }
                withAnimation(reduceMotion ? nil : MotionKit.countCurve(duration: 0.7)) { shown = value }
            }
            .onChange(of: value) { _, new in
                withAnimation(reduceMotion ? nil : MotionKit.countCurve(duration: 0.35)) { shown = new }
            }
    }
}

private struct CountingFigure: View, Animatable {
    var value: Double
    let size: CGFloat
    let small: CGFloat
    let figure: (Double) -> ProgressFigure

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        figure(value).text(size: size, small: small)
    }
}

// MARK: - The week's ring

/// The week as a ring of one arc per planned workout, filled clockwise from
/// the top. `parts` 0 (no weekly goal) is one plain ring.
struct ProgressWeekRing: View {
    let done: Int
    let parts: Int
    let size: CGFloat
    /// All grey: a paused week.
    var muted = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        RingArcs(parts: parts, muted: muted, shown: drawn || reduceMotion ? Double(done) : 0)
            .frame(width: size, height: size)
            .onFirstSight {
                withAnimation(reduceMotion ? nil : ProgressMotion.draw) { drawn = true }
            }
            .animation(reduceMotion ? nil : ProgressMotion.change, value: done)
            .accessibilityHidden(true)
    }
}

private struct RingArcs: View, Animatable {
    let parts: Int
    let muted: Bool
    /// Arcs filled so far, a fraction for the one being drawn.
    var shown: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    var body: some View {
        Canvas { context, box in
            let side = min(box.width, box.height)
            let radius = side * 0.428, width = side * 0.115
            let centre = CGPoint(x: box.width / 2, y: box.height / 2)
            let stroke = StrokeStyle(lineWidth: width, lineCap: .round)
            guard parts > 0 else {
                let circle = Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                                    width: radius * 2, height: radius * 2))
                context.stroke(circle, with: .color(ProgressTone.idle), style: stroke)
                return
            }
            let slot = 360 / Double(parts)
            // The rounded ends reach past an arc by half its width.
            let cap = Double(width / 2 / radius) * 180 / .pi
            let gap = 5.5
            let filled = max(1, min(Double(parts), shown.rounded(.up)))
            for index in 0..<parts {
                let start = Double(index) * slot + gap / 2 + cap
                let end = max(start + 0.1, Double(index + 1) * slot - gap / 2 - cap)
                context.stroke(Self.arc(centre, radius, start, end), with: .color(ProgressTone.idle), style: stroke)
                let share = min(max(shown - Double(index), 0), 1)
                guard share > 0, !muted else { continue }
                let reach = start + (end - start) * share
                let from = ProgressTone.ringStart.mix(with: ProgressTone.reached, by: Double(index) / filled)
                let to = ProgressTone.ringStart.mix(with: ProgressTone.reached, by: min(1, Double(index + 1) / filled))
                context.stroke(Self.arc(centre, radius, start, reach),
                               with: .linearGradient(Gradient(colors: [from, to]),
                                                     startPoint: Self.point(centre, radius, start),
                                                     endPoint: Self.point(centre, radius, end)),
                               style: stroke)
            }
        }
    }

    /// Degrees run clockwise from the top.
    private static func arc(_ centre: CGPoint, _ radius: CGFloat, _ from: Double, _ to: Double) -> Path {
        Path {
            $0.addArc(center: centre, radius: radius, startAngle: .degrees(from - 90),
                      endAngle: .degrees(to - 90), clockwise: false)
        }
    }

    private static func point(_ centre: CGPoint, _ radius: CGFloat, _ degrees: Double) -> CGPoint {
        let angle = (degrees - 90) * .pi / 180
        return CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
    }
}

// MARK: - A part's ring

/// Eat, Sleep or Train as a small ring round its icon: green from the score
/// the app calls good, orange below it, empty without one.
struct ProgressPartRing: View {
    let symbol: String
    let score: Int?
    let size: CGFloat
    var lineWidth: CGFloat? = nil
    /// The icon's point size; a third of the ring by default.
    var icon: CGFloat? = nil
    /// Paused: the ring keeps its place without a score.
    var muted = false
    /// Too early to judge: how far it has come, in grey.
    var running = false

    var body: some View {
        let width = lineWidth ?? size * 0.135
        let radius = (size - width) / 2
        // The rounded ends count inside the share, so 97% still shows a gap.
        let cap = Double(width / 2 / (2 * .pi * radius))
        let share = muted ? 0 : Double(score ?? 0) / 100
        let good = PillarBand(score: score) == .good
        let ends = running ? [ProgressTone.running, ProgressTone.running]
            : good ? [ProgressTone.reached, ProgressTone.ringStart] : [ProgressTone.missed, ProgressTone.missedTop]
        ZStack {
            Circle().strokeBorder(ProgressTone.idle, lineWidth: width)
            if share >= 0.995 {
                Circle().strokeBorder(ends[0], lineWidth: width)
            } else if share > 0 {
                Circle()
                    .inset(by: width / 2)
                    .trim(from: cap, to: max(cap + 0.001, share - cap))
                    .stroke(LinearGradient(colors: ends, startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: width, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: symbol)
                .font(.system(size: icon ?? size * 0.33, weight: .semibold))
                .foregroundStyle(DS.silver.opacity(score == nil || muted ? 0.3 : 1))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Bars

/// One day's or week's bar.
struct ProgressColumn: Hashable, Identifiable {
    enum Kind: Hashable {
        case reached, missed
        /// Still running: the grey track reaches the goal, the darker grey
        /// how far it has come.
        case running
        /// A chart without a goal: grey, the latest one in ink.
        case past, latest
        /// Nothing to judge (no data, paused, before the first workout): a dot.
        case empty
    }

    /// The day, or the week's first day.
    let id: Date
    var value: Double
    var kind: Kind
    /// Its own goal, where the bars don't all share one: the dotted line
    /// steps from one to the next.
    var goal: Double? = nil
    /// Under the bar; nil for none.
    var label: String? = nil
    /// Bold: today, this week.
    var isNow = false
    /// The day and its number, for VoiceOver and when the bar is tapped.
    var spoken: String = ""
}

/// Rounded bars from zero, the goal a dotted line across them.
struct ProgressBars: View {
    let bars: [ProgressColumn]
    var goal: Double? = nil
    /// The scale's top; the tallest bar or the goal when nil.
    var top: Double? = nil
    var barWidth: CGFloat = 10
    /// The bar tapped, the others stepping back.
    var picked: Date? = nil
    /// Grows from dots the first time it's seen (an inner page's chart).
    var draws = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grown = false

    var body: some View {
        BarsCanvas(bars: bars, goal: goal, top: scaleTop, barWidth: barWidth, picked: picked,
                   shown: !draws || grown || reduceMotion ? 1 : 0)
            .onFirstSight {
                withAnimation(reduceMotion ? nil : ProgressMotion.draw) { grown = true }
            }
            .accessibilityHidden(true)
    }

    private var scaleTop: Double {
        if let top { return max(top, 0.0001) }
        return max(bars.map { max($0.value, $0.goal ?? 0) }.max() ?? 0, goal ?? 0, 0.0001) * 1.02
    }

    /// The middle of bar `index` across `width`.
    static func centre(_ index: Int, of count: Int, width: CGFloat, barWidth: CGFloat) -> CGFloat {
        let bar = fitted(barWidth, count: count, width: width)
        guard count > 1 else { return width / 2 }
        return bar / 2 + CGFloat(index) * (width - bar) / CGFloat(count - 1)
    }

    /// `barWidth`, or less where that many bars wouldn't leave a gap.
    static func fitted(_ barWidth: CGFloat, count: Int, width: CGFloat) -> CGFloat {
        guard count > 1, width > 0 else { return barWidth }
        return max(1, min(barWidth, width / CGFloat(count) * 0.72))
    }
}

private struct BarsCanvas: View, Animatable {
    let bars: [ProgressColumn]
    let goal: Double?
    let top: Double
    let barWidth: CGFloat
    let picked: Date?
    var shown: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    var body: some View {
        Canvas { context, box in
            let width = ProgressBars.fitted(barWidth, count: bars.count, width: box.width)
            func height(_ value: Double) -> CGFloat {
                let full = max(width, CGFloat(value / top) * box.height)
                return max(width, full * shown)
            }
            func shape(_ x: CGFloat, _ height: CGFloat) -> (path: Path, rect: CGRect) {
                let rect = CGRect(x: x, y: box.height - height, width: width, height: height)
                return (Path(roundedRect: rect, cornerRadius: width / 2, style: .circular), rect)
            }
            func fill(_ x: CGFloat, _ height: CGFloat, _ colours: [Color], in context: GraphicsContext) {
                let bar = shape(x, height)
                context.fill(bar.path, with: .linearGradient(Gradient(colors: colours),
                                                             startPoint: CGPoint(x: x, y: bar.rect.minY),
                                                             endPoint: CGPoint(x: x, y: bar.rect.maxY)))
            }
            for (index, bar) in bars.enumerated() {
                let x = ProgressBars.centre(index, of: bars.count, width: box.width, barWidth: barWidth) - width / 2
                var layer = context
                if let picked, picked != bar.id { layer.opacity = 0.32 }
                switch bar.kind {
                case .reached:
                    fill(x, height(bar.value), [ProgressTone.reachedTop, ProgressTone.reached], in: layer)
                case .missed:
                    fill(x, height(bar.value), [ProgressTone.missedTop, ProgressTone.missed], in: layer)
                case .running:
                    layer.fill(shape(x, height(max(goal ?? bar.value, bar.value))).path, with: .color(ProgressTone.idle))
                    if bar.value > 0 {
                        layer.fill(shape(x, height(bar.value)).path, with: .color(ProgressTone.running))
                    }
                case .past:
                    // The one picked turns black: the big number is its own now.
                    layer.fill(shape(x, height(bar.value)).path, with: .color(picked == bar.id ? DS.silver : ProgressTone.neutral))
                case .latest:
                    layer.fill(shape(x, height(bar.value)).path, with: .color(DS.silver))
                case .empty:
                    layer.fill(shape(x, width).path, with: .color(ProgressTone.idle))
                }
            }
            context.stroke(line(across: box), with: .color(ProgressTone.text3.opacity(0.8)),
                           style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [1.4, 4.6]))
        }
    }

    /// The goal across the chart: level, or a step halfway between two bars
    /// with different ones.
    private func line(across box: CGSize) -> Path {
        let goals = bars.contains { $0.goal != nil } ? bars.map(\.goal) : [goal]
        func y(_ goal: Double) -> CGFloat { box.height - CGFloat(goal / top) * box.height }
        func middle(_ index: Int) -> CGFloat {
            ProgressBars.centre(index, of: bars.count, width: box.width, barWidth: barWidth)
        }
        return Path { path in
            var last: Double?
            for (index, goal) in goals.enumerated() {
                defer { last = goal }
                guard let goal else { continue }
                let start = index == 0 ? 0 : (middle(index - 1) + middle(index)) / 2
                let end = index == goals.count - 1 ? box.width : (middle(index) + middle(index + 1)) / 2
                if last == nil { path.move(to: CGPoint(x: start, y: y(goal))) }
                if let last, last != goal { path.addLine(to: CGPoint(x: start, y: y(goal))) }
                path.addLine(to: CGPoint(x: end, y: y(goal)))
            }
        }
    }
}

/// A page's bars: tapping one shows its day and number where the page's
/// big number stands (`picked`), and the labels sit under their bars.
struct ProgressBarChart: View {
    let bars: [ProgressColumn]
    var goal: Double? = nil
    var top: Double? = nil
    var barWidth: CGFloat
    var height: CGFloat
    @Binding var picked: Date?
    /// The whole chart in a sentence.
    let summary: String

    var body: some View {
        VStack(spacing: 10) {
            ProgressBars(bars: bars, goal: goal, top: top, barWidth: barWidth, picked: picked, draws: true)
                .frame(height: height)
                .contentShape(Rectangle())
                .overlay {
                    GeometryReader { box in
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { point in pick(point.x, width: box.size.width) }
                            .simultaneousGesture(scrub(width: box.size.width))
                    }
                }
            labels
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: summary))
        .accessibilityChildren {
            ForEach(bars) { bar in
                Text(verbatim: bar.spoken)
            }
        }
        .sensoryFeedback(.selection, trigger: picked) { _, new in new != nil }
    }

    private var labels: some View {
        GeometryReader { box in
            ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                if let label = bar.label {
                    let x = ProgressBars.centre(index, of: bars.count, width: box.size.width, barWidth: barWidth)
                    let isFirst = index == 0, isLast = index == bars.count - 1
                    // The ends hold their words inside the chart.
                    let wide = bars.count > 7
                    Text(verbatim: label)
                        .font(.ui(12, bar.isNow ? .bold : .medium))
                        .foregroundStyle(bar.isNow ? DS.silver : ProgressTone.text3)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(width: 0, alignment: wide && isFirst ? .leading : wide && isLast ? .trailing : .center)
                        .position(x: wide && isFirst ? 0 : wide && isLast ? box.size.width : x, y: 8)
                }
            }
        }
        .frame(height: 16)
    }

    private func pick(_ x: CGFloat, width: CGFloat) {
        let new = nearest(x, width: width)
        withAnimation(ProgressMotion.change) { picked = picked == new ? nil : new }
    }

    private func nearest(_ x: CGFloat, width: CGFloat) -> Date? {
        bars.indices.min {
            abs(ProgressBars.centre($0, of: bars.count, width: width, barWidth: barWidth) - x)
                < abs(ProgressBars.centre($1, of: bars.count, width: width, barWidth: barWidth) - x)
        }.map { bars[$0].id }
    }

    /// A sideways drag runs along the bars; an up-and-down one still scrolls.
    private func scrub(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                let new = nearest(drag.location.x, width: width)
                if picked != new { picked = new }
            }
            .onEnded { _ in withAnimation(ProgressMotion.change) { picked = nil } }
    }
}

// MARK: - Lines

/// A trend: one black line from grey, its last point a dot, the goal a
/// dotted line.
struct ProgressTrendLine: View {
    struct Point: Hashable {
        /// 0...1 across the chart.
        var x: Double
        var y: Double
    }

    enum Look { case tile, page, row }

    let points: [Point]
    var goal: Double? = nil
    /// "Goal 72", on the goal's line.
    var goalText: String? = nil
    var look: Look = .tile
    /// The least the scale spans, so a few hundred grams aren't a cliff.
    var minimumSpan: Double = 0
    /// One scale for several lines (the lifts); its own when nil.
    var domain: ClosedRange<Double>? = nil
    var draws = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dsLayout) private var layout
    @State private var drawn = false

    var body: some View {
        let scale = scale
        // On iPhone a page's line runs over the page's own ground; on iPad,
        // and in every tile, it's on a card.
        LineCanvas(points: points, goal: goal, look: look, scale: scale,
                   ring: look == .page && !layout.isRegular ? ProgressTone.dotRing : DS.surfaceRaised,
                   shown: !draws || drawn || reduceMotion ? 1 : 0)
            .overlay {
                if let goal, let goalText {
                    GeometryReader { box in
                        goalLabel(goalText, spot: spot(for: goalText, goal: goal, scale: scale, box: box.size))
                    }
                }
            }
            .onFirstSight {
                withAnimation(reduceMotion ? nil : ProgressMotion.draw) { drawn = true }
            }
            .accessibilityHidden(true)
    }

    /// Where the goal's words sit clear of the trend: at the left if they
    /// can, over the goal's line or under it. On a page the pill sits on the
    /// line itself. Nil in a tile with no room: its page names the goal.
    private func spot(for text: String, goal: Double, scale: ClosedRange<Double>, box: CGSize) -> CGPoint? {
        let isPage = look == .page
        let font = UIFont.systemFont(ofSize: isPage ? 13 : 11, weight: .semibold)
        let width = (text as NSString).size(withAttributes: [.font: font]).width + (isPage ? 38 : 0)
        let half: CGFloat = isPage ? 15 : 6.5
        let y = Self.y(goal, scale, height: box.height, look: look)
        let left: CGFloat = isPage ? 20 : 0, right = box.width - width - (isPage ? 20 : 12)
        let isLow = goal <= (scale.lowerBound + scale.upperBound) / 2
        let heights = isPage ? [y] : isLow ? [y - 9, y + 9] : [y + 9, y - 9]
        let insets = Self.insets(look)
        let line = points.map { point in
            CGPoint(x: insets.leading + (box.width - insets.leading - insets.trailing) * CGFloat(point.x),
                    y: Self.y(point.y, scale, height: box.height, look: look))
        }
        func isClear(_ x: CGFloat, _ middle: CGFloat) -> Bool {
            guard middle - half > -4, middle + half < box.height + (isPage ? half : 6) else { return false }
            let band = (middle - half - 2)...(middle + half + 2)
            // The line's own points under the words, and where it enters
            // and leaves them.
            var heights = line.filter { $0.x >= x - 4 && $0.x <= x + width + 4 }.map(\.y)
            for edge in [x - 4, x + width + 4] {
                if let next = line.firstIndex(where: { $0.x >= edge }), next > 0 {
                    let a = line[next - 1], b = line[next]
                    heights.append(a.y + (b.y - a.y) * (edge - a.x) / max(b.x - a.x, 0.001))
                }
            }
            guard let low = heights.min(), let high = heights.max() else { return true }
            return high < band.lowerBound || low > band.upperBound
        }
        for x in [left, right] {
            for middle in heights where isClear(x, middle) { return CGPoint(x: x, y: middle) }
        }
        return isPage ? CGPoint(x: left, y: y) : nil
    }

    @ViewBuilder
    private func goalLabel(_ text: String, spot: CGPoint?) -> some View {
        switch look {
        case .page:
            HStack(spacing: 5) {
                Image(systemName: "flag.fill").font(.system(size: 9.5, weight: .bold))
                Text(verbatim: text).font(.ui(13, .semibold))
            }
            .foregroundStyle(DS.silver)
            .padding(.horizontal, 11)
            .frame(height: 27)
            .background(Capsule().fill(ProgressTone.pill).shadow(color: .black.opacity(0.10), radius: 5, y: 2))
            .fixedSize()
            .frame(width: 0, alignment: .leading)
            .position(spot ?? .zero)
        case .tile, .row:
            if let spot {
                Text(verbatim: text)
                    .font(.ui(11, .semibold))
                    .foregroundStyle(ProgressTone.text3)
                    .fixedSize()
                    .frame(width: 0, alignment: .leading)
                    .position(spot)
            }
        }
    }

    private var scale: ClosedRange<Double> {
        if let domain { return domain }
        let values = points.map(\.y) + (goal.map { [$0] } ?? [])
        let low = values.min() ?? 0, high = values.max() ?? 1
        guard high - low < max(minimumSpan, 0.0001) else { return low...high }
        let middle = (low + high) / 2, half = max(minimumSpan, 0.0001) / 2
        return (middle - half)...(middle + half)
    }

    fileprivate static func insets(_ look: Look) -> EdgeInsets {
        switch look {
        case .tile: return EdgeInsets(top: 7, leading: 1.5, bottom: 5, trailing: 7)
        case .page: return EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 30)
        case .row: return EdgeInsets(top: 5, leading: 1.5, bottom: 5, trailing: 5)
        }
    }

    fileprivate static func y(_ value: Double, _ scale: ClosedRange<Double>, height: CGFloat, look: Look) -> CGFloat {
        let insets = insets(look)
        let share = (value - scale.lowerBound) / max(scale.upperBound - scale.lowerBound, 0.0001)
        return insets.top + (height - insets.top - insets.bottom) * CGFloat(1 - share)
    }
}

private struct LineCanvas: View, Animatable {
    let points: [ProgressTrendLine.Point]
    let goal: Double?
    let look: ProgressTrendLine.Look
    let scale: ClosedRange<Double>
    /// Round the last dot.
    let ring: Color
    var shown: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    var body: some View {
        Canvas { context, box in
            let insets = ProgressTrendLine.insets(look)
            let line: CGFloat = look == .page ? 4 : look == .tile ? 2.6 : 2
            let dot: CGFloat = look == .page ? 7.5 : look == .tile ? 3.8 : 2.8
            func place(_ point: ProgressTrendLine.Point) -> CGPoint {
                CGPoint(x: insets.leading + (box.width - insets.leading - insets.trailing) * CGFloat(point.x),
                        y: ProgressTrendLine.y(point.y, scale, height: box.height, look: look))
            }
            if let goal {
                let y = ProgressTrendLine.y(goal, scale, height: box.height, look: look)
                context.stroke(Path { $0.move(to: CGPoint(x: 0, y: y)); $0.addLine(to: CGPoint(x: box.width, y: y)) },
                               with: .color(ProgressTone.text3.opacity(0.8)),
                               style: StrokeStyle(lineWidth: look == .page ? 1.6 : 1.4, lineCap: .round, dash: [1.4, 4.6]))
            }
            let places = points.map(place)
            guard let first = places.first, let last = places.last else { return }
            if places.count > 1 {
                let curve = Self.curve(places)
                var drawing = context
                drawing.clip(to: Path(CGRect(x: -20, y: -20, width: 20 + (last.x + line) * shown, height: box.height + 40)))
                if look != .row {
                    var area = curve
                    area.addLine(to: CGPoint(x: last.x, y: box.height))
                    area.addLine(to: CGPoint(x: first.x, y: box.height))
                    area.closeSubpath()
                    // Out before the dot, and in from the left where the
                    // line doesn't start at the edge, so the wash has no
                    // side of its own.
                    let span = max(last.x - first.x, 1)
                    let fadeIn = look == .page ? 0.0001 : min(0.4, 30 / span)
                    let fadeOut = look == .page ? 0.55 : min(0.4, 34 / span)
                    drawing.drawLayer { layer in
                        layer.clipToLayer { mask in
                            mask.fill(Path(CGRect(origin: .zero, size: box)),
                                      with: .linearGradient(Gradient(stops: [
                                        .init(color: look == .page ? .black : .clear, location: 0), .init(color: .black, location: fadeIn),
                                        .init(color: .black, location: 1 - fadeOut), .init(color: .clear, location: 1)
                                      ]), startPoint: CGPoint(x: first.x, y: 0), endPoint: CGPoint(x: last.x, y: 0)))
                        }
                        layer.fill(area, with: .linearGradient(Gradient(colors: [DS.silver.opacity(look == .page ? 0.10 : 0.13), DS.silver.opacity(0)]),
                                                               startPoint: CGPoint(x: 0, y: places.map(\.y).min() ?? 0),
                                                               endPoint: CGPoint(x: 0, y: box.height)))
                    }
                }
                drawing.stroke(curve, with: .linearGradient(Gradient(stops: [
                    .init(color: ProgressTone.lineStart, location: 0), .init(color: DS.silver, location: 0.6)
                ]), startPoint: CGPoint(x: first.x, y: 0), endPoint: CGPoint(x: last.x, y: 0)),
                               style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
            }
            var end = context
            end.opacity = min(1, max(0, (shown - 0.85) / 0.15))
            func circle(_ radius: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: last.x - radius, y: last.y - radius, width: radius * 2, height: radius * 2))
            }
            if look == .page { end.fill(circle(dot * 2.4), with: .color(DS.silver.opacity(0.14))) }
            end.fill(circle(dot + (look == .page ? 3.5 : 2.2)), with: .color(ring))
            end.fill(circle(dot), with: .color(DS.silver))
        }
    }

    /// A smooth line that never rises or falls where the numbers don't
    /// (monotone cubic, Fritsch and Carlson).
    static func curve(_ p: [CGPoint]) -> Path {
        var path = Path()
        guard let first = p.first else { return path }
        path.move(to: first)
        guard p.count > 1 else { return path }
        var slopes: [CGFloat] = []
        for i in 0..<(p.count - 1) {
            slopes.append((p[i + 1].y - p[i].y) / max(p[i + 1].x - p[i].x, 0.001))
        }
        var tangents = [CGFloat](repeating: 0, count: p.count)
        tangents[0] = slopes[0]
        tangents[p.count - 1] = slopes[p.count - 2]
        for i in 1..<max(p.count - 1, 1) where i < p.count - 1 {
            tangents[i] = slopes[i - 1] * slopes[i] <= 0 ? 0 : (slopes[i - 1] + slopes[i]) / 2
        }
        for i in 0..<(p.count - 1) {
            if slopes[i] == 0 {
                tangents[i] = 0
                tangents[i + 1] = 0
            } else {
                let a = tangents[i] / slopes[i], b = tangents[i + 1] / slopes[i]
                let sum = a * a + b * b
                if sum > 9 {
                    let t = 3 / sum.squareRoot()
                    tangents[i] = t * a * slopes[i]
                    tangents[i + 1] = t * b * slopes[i]
                }
            }
        }
        for i in 0..<(p.count - 1) {
            let step = (p[i + 1].x - p[i].x) / 3
            path.addCurve(to: p[i + 1],
                          control1: CGPoint(x: p[i].x + step, y: p[i].y + tangents[i] * step),
                          control2: CGPoint(x: p[i + 1].x - step, y: p[i + 1].y - tangents[i + 1] * step))
        }
        return path
    }
}

/// The strength line before there is one: two days to fill in, joined by
/// dots. The first fills once a lift has been done.
struct ProgressTwoDots: View {
    var filled = 0
    var radius: CGFloat = 6

    var body: some View {
        Canvas { context, box in
            let edge = radius + 1.5
            let from = CGPoint(x: edge, y: box.height - edge - 1), to = CGPoint(x: box.width - edge, y: edge)
            let length = hypot(to.x - from.x, to.y - from.y)
            guard length > 4 * radius else { return }
            let step = CGPoint(x: (to.x - from.x) / length, y: (to.y - from.y) / length)
            let clear = radius + 5
            context.stroke(Path {
                $0.move(to: CGPoint(x: from.x + step.x * clear, y: from.y + step.y * clear))
                $0.addLine(to: CGPoint(x: to.x - step.x * clear, y: to.y - step.y * clear))
            }, with: .color(ProgressTone.faint), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: [0.1, 6]))
            for (index, centre) in [from, to].enumerated() {
                let circle = Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                                    width: radius * 2, height: radius * 2))
                if index < filled {
                    context.fill(circle, with: .color(DS.silver))
                } else {
                    context.stroke(circle, with: .color(ProgressTone.faint), lineWidth: 2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Cards and buttons

extension View {
    /// The tab's one card: white on the ground, a soft shadow in light and a
    /// hairline in dark.
    func progressCard(radius: CGFloat = 22) -> some View {
        modifier(ProgressCardGround(radius: radius))
    }

    /// The page's ground behind everything: the pale green top on iPhone,
    /// plain on iPad.
    func progressGround() -> some View {
        background { ProgressGround().ignoresSafeArea() }
    }
}

private struct ProgressCardGround: ViewModifier {
    let radius: CGFloat
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.background {
            if scheme == .dark {
                shape.fill(DS.surfaceRaised)
                    .overlay(shape.strokeBorder(.white.opacity(0.05), lineWidth: 1))
            } else {
                shape.fill(DS.surfaceRaised)
                    .shadow(color: Color(hex: 0x141828, opacity: 0.04), radius: 1, y: 1)
                    .shadow(color: Color(hex: 0x141828, opacity: 0.07), radius: 9, y: 6)
            }
        }
    }
}

/// The iPhone's pale green top. An iPad has none, in a narrow window either
/// (`layout.isRegular` is false there).
struct ProgressGround: View {
    @Environment(\.dsLayout) private var layout

    var body: some View {
        ZStack(alignment: .top) {
            DS.ink
            if !layout.isRegular, !DS.isPad {
                LinearGradient(stops: [.init(color: ProgressTone.mist, location: 0),
                                       .init(color: ProgressTone.mist, location: 0.32),
                                       .init(color: ProgressTone.mist.opacity(0), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 470)
            }
        }
    }
}

/// The black button a page has at most one of.
struct ProgressMainButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 20)
                .frame(minHeight: 44)
                .background(Capsule().fill(DS.silver))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
    }
}

/// The black "+" circle, a tick once it's done.
struct ProgressPlusButton: View {
    var done = false
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(done ? .clear : DS.silver)
                if done {
                    ProgressMark(kind: .reached, size: 26)
                } else {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DS.ink)
                }
            }
            .frame(width: 40, height: 40)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
        }
        // Not `disabled`, which would fade the tick; the row beside it says
        // the same to VoiceOver.
        .buttonStyle(ProgressPress())
        .allowsHitTesting(!done)
        .dsHover(.highlight)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityHidden(done)
    }
}

private extension View {
    /// Takes a touch 44 points tall while it's drawn, and laid out, `height`
    /// tall.
    func fingerHeight(from height: CGFloat) -> some View {
        let more = max(0, (44 - height) / 2)
        return padding(.vertical, more).contentShape(Rectangle()).padding(.vertical, -more)
    }
}

struct ProgressChevron: View {
    var size: CGFloat = 12

    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(ProgressTone.faint)
            .accessibilityHidden(true)
    }
}

/// Two choices in a grey capsule, the chosen one on a white thumb.
struct ProgressSwitch<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    /// On a card rather than the page's ground.
    var onCard = false

    @Namespace private var space
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                Button {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) { selection = option.value }
                } label: {
                    Text(verbatim: option.title)
                        .font(.ui(13.5, .semibold))
                        .foregroundStyle(on ? DS.silver : ProgressTone.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background {
                            if on {
                                Capsule().fill(onCard ? ProgressTone.pillOnCard : ProgressTone.pill)
                                    .shadow(color: .black.opacity(0.10), radius: 3, y: 1)
                                    .matchedGeometryEffect(id: "thumb", in: space)
                            }
                        }
                        .fingerHeight(from: 30)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(ProgressTone.track))
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// "7 days ⌄": a page's time range.
struct ProgressRangePicker: View {
    @Binding var range: HealthTrendRange
    /// On a card rather than the page's ground.
    var onCard = false

    var body: some View {
        Menu {
            Picker(selection: $range) {
                ForEach(HealthTrendRange.allCases, id: \.self) { option in
                    Text(verbatim: option.name).tag(option)
                }
            } label: {
                Text("Time range", comment: "Progress pages: the menu that picks 7 or 30 days")
            }
        } label: {
            HStack(spacing: 5) {
                Text(verbatim: range.name).font(.ui(14, .semibold))
                Image(systemName: "chevron.down").font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(ProgressTone.text2)
            }
            .foregroundStyle(DS.silver)
            .padding(.horizontal, 14)
            .frame(height: onCard ? 34 : 40)
            .background(Capsule().fill(onCard ? DS.surfaceRaised : ProgressTone.pill))
            .overlay(Capsule().strokeBorder(ProgressTone.hairline, lineWidth: 1))
            // 44 points to touch; the row keeps the pill's height.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, onCard ? -5 : -2)
        .dsHover(.highlight)
        .accessibilityLabel(Text("Time range", comment: "Progress pages: the menu that picks 7 or 30 days"))
        .accessibilityValue(Text(verbatim: range.name))
    }
}

/// The days a page looks back over. Steps and sleep share the last one
/// picked (`progress.healthRange`).
enum HealthTrendRange: Int, CaseIterable, Hashable {
    case week = 7
    case month = 30

    var days: Int { rawValue }

    /// "7 days", in a menu and on its button.
    var name: String {
        switch self {
        case .week: return String(localized: "7 days", comment: "Progress pages: the time range picked")
        case .month: return String(localized: "30 days", comment: "Progress pages: the time range picked")
        }
    }
}
