//
//  ExerciseProgressChart.swift
//  GymWorkout
//
//  Progress under an exercise's sets (2026-12-07). From an exercise's second
//  session on, the list shows each session's top set under "+ Set", with an
//  arrow up when today's top set is heavier than last time's, or has more
//  reps at the same weight. The owner approved three looks side by side — a
//  line, a bar per session and one compact line — and kept all three as a
//  Preferences choice; Auto, the default, takes a new one each week. Mono like
//  the rest of the list; the green of progress (`DS.rhythmDue`, the Progress
//  tab's "up") is its only colour, on the arrow and today's mark.
//

import SwiftUI

// MARK: - Style

/// The chart's look, picked in Preferences.
enum ProgressChartStyle: String, CaseIterable, Identifiable {
    case auto, line, bars, compact

    static let storageKey = "train.progressChart.style"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: String(localized: "progressChart.auto", defaultValue: "Auto",
                           comment: "Progress chart look: changes every week")
        case .line: String(localized: "progressChart.line", defaultValue: "Line",
                           comment: "Progress chart look: a line through the sessions")
        case .bars: String(localized: "progressChart.bars", defaultValue: "Bars",
                           comment: "Progress chart look: a bar per session")
        case .compact: String(localized: "progressChart.compact", defaultValue: "Compact",
                              comment: "Progress chart look: the gain in big type and a small line")
        }
    }

    /// One line under the picker on what the look is.
    var detail: String {
        switch self {
        case .auto: String(localized: "A new look every week: line, bars, then compact.",
                           comment: "Progress chart look Auto, described")
        case .line: String(localized: "A line through your sessions, weight × reps on each.",
                           comment: "Progress chart look Line, described")
        case .bars: String(localized: "A bar per session, weight and reps inside.",
                           comment: "Progress chart look Bars, described")
        case .compact: String(localized: "Just the gain, in big type, with a small line.",
                              comment: "Progress chart look Compact, described")
        }
    }

    /// The look on screen. Auto takes line, bars and compact in turn, a new
    /// one each Monday.
    func resolved(on date: Date = Date(), calendar: Calendar = .current) -> ProgressChartStyle {
        guard self == .auto else { return self }
        let looks: [ProgressChartStyle] = [.line, .bars, .compact]
        // A Monday: weeks are counted from it, whatever day starts the
        // user's week.
        let reference = DateComponents(calendar: calendar, year: 2026, month: 1, day: 5).date ?? .distantPast
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: reference),
                                           to: calendar.startOfDay(for: date)).day ?? 0
        let week = Int((Double(days) / 7).rounded(.down))
        return looks[((week % looks.count) + looks.count) % looks.count]
    }
}

// MARK: - Data

/// An exercise's top set per session, oldest first, ending on the logger's
/// day: what it did, or (nothing done yet) what's planned.
struct ExerciseProgress {
    enum Kind { case loaded, reps, hold }

    struct Point: Identifiable {
        let day: Date
        /// Kilograms; nil or 0 without a load.
        let weight: Double?
        /// Reps, or seconds held.
        let reps: Int
        /// Nothing done on the day yet: its top set as planned.
        let isPlanned: Bool
        var id: Date { day }
    }

    /// Today's top set against the last session's, when it went up.
    enum Gain: Equatable {
        /// Heavier, in kilograms.
        case weight(Double)
        /// More reps: at the same weight for a loaded lift.
        case reps(Int)
        case seconds(Int)
    }

    static let maxPoints = 5

    let kind: Kind
    let points: [Point]
    let gain: Gain?

    /// Nil with fewer than two sessions to show: a first time has nothing to
    /// compare.
    init?(item: WorkoutExercise, day: Date, sessions: [WorkoutSession], calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: day)
        let measure = item.setMeasure
        var earlier: [(day: Date, sets: [WorkoutSet])] = []
        var today: [WorkoutSet] = []
        for session in sessions.sorted(by: { $0.day > $1.day }) where session.day <= start {
            let done = session.exercises
                .filter { $0.exerciseName == item.exerciseName && $0.setMeasure == measure }
                .flatMap(\.completedSets)
            guard !done.isEmpty else { continue }
            if session.day == start {
                today = done
            } else {
                earlier.append((session.day, done))
                if earlier.count == Self.maxPoints { break }
            }
        }
        guard !earlier.isEmpty else { return nil }

        let planned = item.sets.filter { !$0.isCompleted }
        let everySet = earlier.flatMap(\.sets) + today + planned
        let kind: Kind = measure == .time ? .hold : everySet.contains { ($0.weight ?? 0) > 0 } ? .loaded : .reps

        var points = earlier.reversed().compactMap { entry in
            Self.top(of: entry.sets, kind: kind).map {
                Point(day: entry.day, weight: $0.weight, reps: $0.reps, isPlanned: false)
            }
        }
        if let best = Self.top(of: today, kind: kind) {
            points.append(Point(day: start, weight: best.weight, reps: best.reps, isPlanned: false))
        } else if let target = Self.top(of: planned, kind: kind), kind != .loaded || (target.weight ?? 0) > 0 {
            points.append(Point(day: start, weight: target.weight, reps: target.reps, isPlanned: true))
        }
        points = Array(points.suffix(Self.maxPoints))
        guard points.count >= 2 else { return nil }

        self.kind = kind
        self.points = points
        self.gain = Self.gain(points, kind: kind, on: start)
    }

    /// The heaviest set, the one with more reps when two tie; the most reps
    /// or the longest hold without a load.
    static func top(of sets: [WorkoutSet], kind: Kind) -> WorkoutSet? {
        switch kind {
        case .loaded: sets.max { (($0.weight ?? 0), $0.reps) < (($1.weight ?? 0), $1.reps) }
        case .reps, .hold: sets.max { $0.reps < $1.reps }
        }
    }

    private static func gain(_ points: [Point], kind: Kind, on day: Date) -> Gain? {
        guard points.count >= 2, let last = points.last, !last.isPlanned, last.day == day else { return nil }
        let before = points[points.count - 2]
        switch kind {
        case .loaded:
            let now = last.weight ?? 0, then = before.weight ?? 0
            if now > then + 0.001 { return .weight(now - then) }
            if abs(now - then) <= 0.001, last.reps > before.reps { return .reps(last.reps - before.reps) }
            return nil
        case .reps: return last.reps > before.reps ? .reps(last.reps - before.reps) : nil
        case .hold: return last.reps > before.reps ? .seconds(last.reps - before.reps) : nil
        }
    }

    /// Each point's height from 0 to 1: heavier is higher, and at the same
    /// weight more reps climb a little, never as far as the next weight
    /// up — so a weight added and a rep gained both read as a step up.
    var heights: [Double] {
        let values: [Double]
        switch kind {
        case .reps, .hold:
            values = points.map { Double($0.reps) }
        case .loaded:
            let weights = Set(points.map { $0.weight ?? 0 }).sorted()
            let gaps = zip(weights, weights.dropFirst()).map { $1 - $0 }.filter { $0 > 0.001 }
            let step = gaps.min() ?? 2.5
            let perRep = step / Double((points.map(\.reps).max() ?? 10) + 1)
            values = points.map { ($0.weight ?? 0) + Double($0.reps) * perRep }
        }
        guard let low = values.min(), let high = values.max(), high - low > 0.0001 else {
            return values.map { _ in 0.5 }
        }
        return values.map { ($0 - low) / (high - low) }
    }

    // MARK: Text

    /// "42.5×10", "12", "45s".
    func inline(_ point: Point, unit: WeightUnit) -> String {
        switch kind {
        case .loaded: "\(load(point, unit: unit))×\(point.reps)"
        case .reps: "\(point.reps)"
        case .hold: SetMeasure.clock(point.reps)
        }
    }

    /// "42.5 × 10": the compact look's before → after.
    func spaced(_ point: Point, unit: WeightUnit) -> String {
        kind == .loaded ? "\(load(point, unit: unit)) × \(point.reps)" : inline(point, unit: unit)
    }

    /// A bar's first line: the weight, the reps or the time.
    func primary(_ point: Point, unit: WeightUnit) -> String {
        kind == .loaded ? load(point, unit: unit) : inline(point, unit: unit)
    }

    /// A bar's second line: "×10" under a weight.
    func secondary(_ point: Point) -> String? {
        kind == .loaded ? "×\(point.reps)" : nil
    }

    private func load(_ point: Point, unit: WeightUnit) -> String {
        guard let weight = point.weight, weight > 0 else {
            return String(localized: "BW", comment: "Weight field placeholder: short for bodyweight")
        }
        return unit.number(weight)
    }

    /// "Today", else the day as digits: "12/4" in English, "4/12" in Vietnamese.
    func dayLabel(_ point: Point, calendar: Calendar = .current) -> String {
        calendar.isDateInToday(point.day) ? String(localized: "Today")
            : point.day.formatted(.dateTime.day().month(.defaultDigits))
    }

    /// "+2.5 kg", "+2 reps", "+5s".
    func headline(_ gain: Gain, unit: WeightUnit) -> String {
        switch gain {
        case .weight(let kg): "+\(unit.format(kg))"
        case .reps(let count):
            String(localized: "+\(count) reps", comment: "Progress chart: more reps than last time, 1 or more: +1 rep, +2 reps")
        case .seconds(let seconds): "+\(SetMeasure.clock(seconds))"
        }
    }

    /// "vs 12/4", or "same 42.5 kg · vs 12/4" for reps gained at a weight.
    func caption(_ gain: Gain, unit: WeightUnit) -> String {
        let before = points[points.count - 2]
        let date = before.day.formatted(.dateTime.day().month(.defaultDigits))
        if case .reps = gain, kind == .loaded, let weight = before.weight, weight > 0 {
            return String(localized: "same \(unit.format(weight)) · vs \(date)",
                          comment: "Progress chart: more reps at the same weight (42.5 kg) than on a date (12/4)")
        }
        return String(localized: "vs \(date)", comment: "Progress chart: compared with the session on a date, e.g. vs 12/4")
    }

    var title: String {
        String(localized: "Progress · \(points.count) sessions",
               comment: "Progress chart header under an exercise: the number of sessions drawn, 2 or more")
    }

    /// What VoiceOver reads for the whole chart.
    func spoken(unit: WeightUnit) -> String {
        // Keys for the punctuation too (2026-12-15), so a language can use
        // its own colon, comma and full stop.
        let sessions = L10n.labelList(points.map {
            String(localized: "progress.chart.spoken.session", defaultValue: "\(dayLabel($0)): \(spaced($0, unit: unit))",
                   comment: "VoiceOver, progress chart: a session's day, then its best set: “12/4: 60 kg × 8”, “Today: 60 kg × 10”")
        })
        guard let gain else { return sessions }
        return L10n.sentences([
            String(localized: "progress.chart.spoken.gain", defaultValue: "\(headline(gain, unit: unit)), \(caption(gain, unit: unit)).",
                   comment: "VoiceOver, progress chart: the gain, then what it's compared with: “+2 reps, vs 12/4.”"),
            sessions,
        ])
    }
}

// MARK: - Chart

/// The chart under an exercise's "+ Set", in the look picked in Preferences.
struct ExerciseProgressChart: View {
    var progress: ExerciseProgress

    @Environment(WorkoutStore.self) private var store
    @AppStorage(ProgressChartStyle.storageKey) private var style: ProgressChartStyle = .auto

    var body: some View {
        Group {
            switch style.resolved() {
            case .bars: ProgressBarsChart(progress: progress, unit: store.unit)
            case .compact: ProgressCompactChart(progress: progress, unit: store.unit)
            default: ProgressLineChart(progress: progress, unit: store.unit)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surfaceAlt))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Progress"))
        .accessibilityValue(progress.spoken(unit: store.unit))
    }
}

/// The green of progress.
private let progressUp = DS.rhythmDue

/// "Progress · 5 sessions" and, when today went up, "↑ +2.5 kg / vs 12/4".
private struct ProgressHeader: View {
    var progress: ExerciseProgress
    var unit: WeightUnit

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(progress.title)
                .trainFont(.detail, digits: true)
                .foregroundStyle(ProgressTone.text2)
            Spacer(minLength: 4)
            if let gain = progress.gain {
                VStack(alignment: .trailing, spacing: 2) {
                    GainLabel(text: progress.headline(gain, unit: unit), type: .section)
                    Text(progress.caption(gain, unit: unit))
                        .trainFont(.small, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .multilineTextAlignment(.trailing)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
            }
        }
        .animation(.easeOut(duration: 0.25), value: progress.gain)
    }
}

/// "↑ +2.5 kg" in green.
private struct GainLabel: View {
    var text: String
    var type: TrainType

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "arrow.up")
                .imageScale(.small)
            Text(text)
                .contentTransition(.numericText())
        }
        .trainFont(type, .bold, digits: true)
        .foregroundStyle(progressUp)
        .lineLimit(1)
    }
}

// MARK: Line

/// A: a line through the sessions, weight × reps over each point, today's a
/// solid dot (green when it went up), a planned one hollow.
private struct ProgressLineChart: View {
    var progress: ExerciseProgress
    var unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressHeader(progress: progress, unit: unit)
            plot.frame(height: 122)
                // The labels stand a session apart: past this size they'd
                // run into each other.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
    }

    private var plot: some View {
        GeometryReader { geo in
            let points = progress.points
            let heights = progress.heights
            let width = geo.size.width, height = geo.size.height
            let top: CGFloat = 32, bottom = height - 28, side: CGFloat = 24
            let xs = points.indices.map { side + CGFloat($0) * (width - 2 * side) / CGFloat(max(points.count - 1, 1)) }
            let ys = heights.map { bottom - CGFloat($0) * (bottom - top) }
            let last = points.count - 1
            let planned = points[last].isPlanned
            let lastColor = progress.gain != nil ? progressUp : DS.silver
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: xs[0], y: bottom + 6))
                    for index in points.indices { path.addLine(to: CGPoint(x: xs[index], y: ys[index])) }
                    path.addLine(to: CGPoint(x: xs[last], y: bottom + 6))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [DS.silver.opacity(planned ? 0.06 : 0.10), DS.silver.opacity(0)],
                                     startPoint: .top, endPoint: .bottom))
                Path { path in
                    path.move(to: CGPoint(x: xs[0], y: ys[0]))
                    for index in 1..<max(last, 1) { path.addLine(to: CGPoint(x: xs[index], y: ys[index])) }
                }
                .stroke(DS.silver.opacity(0.7), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                Path { path in
                    path.move(to: CGPoint(x: xs[last - 1], y: ys[last - 1]))
                    path.addLine(to: CGPoint(x: xs[last], y: ys[last]))
                }
                .stroke(planned ? DS.silver.opacity(0.3) : lastColor,
                        style: StrokeStyle(lineWidth: planned ? 1.5 : 2.5, lineCap: .round, dash: planned ? [3, 4] : []))

                ForEach(0..<last, id: \.self) { index in
                    Circle()
                        .fill(DS.surfaceAlt)
                        .frame(width: 8, height: 8)
                        .overlay(Circle().strokeBorder(DS.silver.opacity(0.7), lineWidth: 2))
                        .position(x: xs[index], y: ys[index])
                    Text(progress.inline(points[index], unit: unit))
                        .trainFont(.tiny, .medium, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize()
                        .position(x: xs[index], y: ys[index] - 14)
                }

                if planned {
                    Circle()
                        .strokeBorder(DS.silver.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [2.5, 2.5]))
                        .frame(width: 12, height: 12)
                        .position(x: xs[last], y: ys[last])
                } else {
                    Circle().fill(lastColor.opacity(0.16)).frame(width: 22, height: 22)
                        .position(x: xs[last], y: ys[last])
                    Circle().fill(lastColor).frame(width: 11, height: 11)
                        .position(x: xs[last], y: ys[last])
                }
                Text(progress.inline(points[last], unit: unit))
                    .trainFont(.small, .bold, digits: true)
                    .foregroundStyle(planned ? ProgressTone.text2 : DS.silver)
                    .fixedSize()
                    .position(x: xs[last] - 6, y: ys[last] - 18)

                ForEach(points.indices, id: \.self) { index in
                    let isLast = index == last
                    Text(progress.dayLabel(points[index]))
                        .trainFont(.tiny, isLast ? .semibold : .regular, digits: true)
                        .foregroundStyle(isLast ? DS.silver : ProgressTone.text2)
                        .fixedSize()
                        .position(x: isLast ? xs[index] - 8 : xs[index], y: height - 6)
                }
            }
        }
    }
}

// MARK: Bars

/// B: a bar per session, as tall as its step up, weight and reps inside;
/// today's solid (green when it went up), a planned one dashed.
private struct ProgressBarsChart: View {
    var progress: ExerciseProgress
    var unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ProgressHeader(progress: progress, unit: unit)
            bars.dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
    }

    private var bars: some View {
        let points = progress.points
        let heights = progress.heights
        let last = points.count - 1
        let lastColor = progress.gain != nil ? progressUp : DS.silver
        return HStack(alignment: .bottom, spacing: 7) {
            ForEach(points.indices, id: \.self) { index in
                let point = points[index]
                let isLast = index == last
                let shape = UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 4,
                                                   bottomTrailingRadius: 4, topTrailingRadius: 10,
                                                   style: .continuous)
                VStack(spacing: 6) {
                    ZStack(alignment: .top) {
                        if isLast && point.isPlanned {
                            shape.strokeBorder(DS.silver.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        } else {
                            shape.fill(isLast ? lastColor : DS.silver.opacity(0.08))
                        }
                        VStack(spacing: 1) {
                            Text(progress.primary(point, unit: unit))
                                .trainFont(.detail, .semibold, digits: true)
                                .minimumScaleFactor(0.8)
                            if let secondary = progress.secondary(point) {
                                Text(secondary)
                                    .trainFont(.tiny, .medium, digits: true)
                            }
                        }
                        .lineLimit(1)
                        .foregroundStyle(isLast && !point.isPlanned ? DS.ink
                                         : isLast ? ProgressTone.text2 : DS.silver)
                        .padding(.top, 8)
                        .padding(.horizontal, 3)
                    }
                    .frame(height: 46 + CGFloat(heights[index]) * 46)
                    Text(progress.dayLabel(point))
                        .trainFont(.tiny, isLast ? .semibold : .regular, digits: true)
                        .foregroundStyle(isLast ? DS.silver : ProgressTone.text2)
                        .lineLimit(1)
                        .fixedSize()
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: Compact

/// C: the gain in big type over "42.5 × 10 → 45 × 8", a small line on the
/// right. Without a gain, the header and the before → after.
private struct ProgressCompactChart: View {
    var progress: ExerciseProgress
    var unit: WeightUnit

    var body: some View {
        let points = progress.points
        let before = points[points.count - 2], last = points[points.count - 1]
        // The line under the words where a heavy weight or a large text size
        // leaves it no room beside them: the numbers are never cut.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 12) {
                words(before, last)
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 5) {
                    spark.frame(width: 118, height: 34)
                    days(points[0], last)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                words(before, last)
                VStack(alignment: .trailing, spacing: 5) {
                    spark.frame(height: 34)
                    days(points[0], last)
                }
            }
        }
    }

    private func words(_ before: ExerciseProgress.Point, _ last: ExerciseProgress.Point) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            if let gain = progress.gain {
                GainLabel(text: progress.headline(gain, unit: unit), type: .page)
            } else {
                Text(progress.title)
                    .trainFont(.detail, digits: true)
                    .foregroundStyle(ProgressTone.text2)
            }
            HStack(spacing: 0) {
                Text(progress.spaced(before, unit: unit))
                    .foregroundStyle(ProgressTone.text2)
                Text(verbatim: "  →  ")
                    .foregroundStyle(ProgressTone.text2)
                Text(progress.spaced(last, unit: unit))
                    .foregroundStyle(last.isPlanned ? ProgressTone.text2 : DS.silver)
            }
            .trainFont(.detail, .semibold, digits: true)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .animation(.easeOut(duration: 0.25), value: progress.gain)
    }

    private func days(_ first: ExerciseProgress.Point, _ last: ExerciseProgress.Point) -> some View {
        Text(verbatim: "\(progress.dayLabel(first)) → \(progress.dayLabel(last))")
            .trainFont(.tiny, .regular, digits: true)
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
            .fixedSize()
    }

    private var spark: some View {
        GeometryReader { geo in
            let points = progress.points
            let heights = progress.heights
            let width = geo.size.width, height = geo.size.height
            let xs = points.indices.map { 4 + CGFloat($0) * (width - 8) / CGFloat(max(points.count - 1, 1)) }
            let ys = heights.map { height - 4 - CGFloat($0) * (height - 8) }
            let last = points.count - 1
            let planned = points[last].isPlanned
            let lastColor = progress.gain != nil ? progressUp : DS.silver
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: xs[0], y: ys[0]))
                    for index in 1..<max(last, 1) { path.addLine(to: CGPoint(x: xs[index], y: ys[index])) }
                }
                .stroke(DS.silver.opacity(0.45), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                Path { path in
                    path.move(to: CGPoint(x: xs[last - 1], y: ys[last - 1]))
                    path.addLine(to: CGPoint(x: xs[last], y: ys[last]))
                }
                .stroke(planned ? DS.silver.opacity(0.3) : lastColor,
                        style: StrokeStyle(lineWidth: planned ? 1.4 : 2.2, lineCap: .round, dash: planned ? [2, 3] : []))
                ForEach(0..<last, id: \.self) { index in
                    Circle().fill(DS.silver.opacity(0.45)).frame(width: 4, height: 4)
                        .position(x: xs[index], y: ys[index])
                }
                if planned {
                    Circle().strokeBorder(DS.silver.opacity(0.4), lineWidth: 1.2).frame(width: 8, height: 8)
                        .position(x: xs[last], y: ys[last])
                } else {
                    Circle().fill(lastColor).frame(width: 8, height: 8)
                        .position(x: xs[last], y: ys[last])
                }
            }
        }
    }
}

// MARK: - Preferences swatch

/// A small drawing of a look, for the Preferences picker.
struct ProgressChartStylePreview: View {
    var style: ProgressChartStyle

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width, height = geo.size.height
            let levels: [CGFloat] = [0.15, 0.35, 0.45, 0.7, 1]
            switch style {
            case .auto:
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: width, height: height)
            case .line:
                let xs = levels.indices.map { 6 + CGFloat($0) * (width - 12) / 4 }
                let ys = levels.map { height - 8 - $0 * (height - 18) }
                ZStack(alignment: .topLeading) {
                    Path { path in
                        path.move(to: CGPoint(x: xs[0], y: ys[0]))
                        for index in 1..<4 { path.addLine(to: CGPoint(x: xs[index], y: ys[index])) }
                    }
                    .stroke(DS.silver.opacity(0.6), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    Path { path in
                        path.move(to: CGPoint(x: xs[3], y: ys[3]))
                        path.addLine(to: CGPoint(x: xs[4], y: ys[4]))
                    }
                    .stroke(progressUp, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    ForEach(0..<4, id: \.self) { index in
                        Circle().fill(DS.silver.opacity(0.6)).frame(width: 4, height: 4)
                            .position(x: xs[index], y: ys[index])
                    }
                    Circle().fill(progressUp).frame(width: 7, height: 7).position(x: xs[4], y: ys[4])
                }
            case .bars:
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(levels.indices, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(index == levels.count - 1 ? progressUp : DS.silver.opacity(0.18))
                            .frame(height: 8 + levels[index] * (height - 18))
                    }
                }
                .padding(.horizontal, 6)
                .frame(width: width, height: height - 4, alignment: .bottom)
            case .compact:
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 2) {
                        Image(systemName: "arrow.up").font(.system(size: 10, weight: .heavy))
                        // "+2,5" in Vietnamese: the number follows the locale.
                        Text(verbatim: "+" + (2.5).formatted(.number.precision(.fractionLength(1))))
                            .font(.ui(12, .bold))
                    }
                    .foregroundStyle(progressUp)
                    Capsule().fill(DS.silver.opacity(0.25)).frame(width: width * 0.6, height: 3)
                    Capsule().fill(DS.silver.opacity(0.15)).frame(width: width * 0.4, height: 3)
                }
                .padding(.horizontal, 8)
                .frame(width: width, height: height, alignment: .leading)
            }
        }
    }
}
