//
//  PillarChartCard.swift
//  GymWorkout
//
//  The chart and the breakdown on a pillar page (owner-approved 2026-11-28,
//  "Sương núi"). The first card charts the pillar a day at a time: its
//  rolling 7-day score, then the pillar's own numbers (Train's sets, volume
//  and time a workout; Eat's calories, protein and water; Sleep's hours,
//  regularity and deep sleep), over one, three or six months or a year,
//  paged back a range at a time. The card under it sorts the same days into
//  low, warning and good, so the two always speak of the same stretch.
//
//  - Colour means something, so the line is plain ink and only today's
//    point is coloured, by its band, on the Score tab; any other last point
//    is ink, as are the other tabs, which have no band. "Your range" is a
//    neutral wash behind the line and the average a dashed rule; neither
//    ever carries a status colour. The line breaks where days have nothing.
//  - One big number on a page, and it is the ring's: the header here is a
//    sentence ("Avg 69% · 30 nights"), and the chart doesn't scrub, so it
//    never catches the page's scroll (as the weight trend on Today).
//  - Worked out off the render path: `PillarPages.series` and `.buckets` run
//    when the card appears, when the range or the days shown change (on the
//    tap itself, so the chart follows the finger), and when the page says
//    its data moved (`revision`). Each range and stretch stays cached until
//    then, so going back to one is free.
//  - Empty is said in words: an invitation to log a workout, log a meal or
//    check in, connect Apple Health or log a night, or "nothing in these
//    days" once the user is paging back past their data.
//  - VoiceOver reads the chart as one element: the days shown, the average,
//    your range and the latest value.
//  - The chart draws in (2026-11-29, owner-approved with the app's other
//    motion) each time one first comes into sight: on the page, and on a
//    new tab, range or stretch. The line is revealed left to right under a
//    mask in 1.1 s, easing out, while the axes stay put; your range, the
//    plan's line and the average fade in as it arrives, and the last
//    point's dot pops in at the end. All of it is simply there under Reduce
//    Motion, and VoiceOver's reading never waits for it.
//

import Charts
import SwiftUI

/// A pillar page's chart card and, under it, its breakdown card: both follow
/// the range and the days picked here.
struct PillarChartCard: View {
    let pillar: BalancePillar
    let input: BalanceInputs
    /// Train's volume in the user's unit (`store.unit`), or pound users see
    /// kilograms.
    var unit: WeightUnit = .kg
    /// Anything that changes with the data under the chart: the page passes
    /// its page's hash. A new value works the cached charts out again.
    var revision: Int = 0

    /// The tab shown, by series id ("score", "hours", …).
    @State private var tab = PillarChartCard.firstTab
    @State private var range = PillarChartCard.firstRange
    /// The last day shown; nil for today.
    @State private var endingAt: Date?
    /// The charts and the breakdown for the range and days shown.
    @State private var shown: PillarChartLoad?
    @State private var cache: [PillarChartCacheKey: PillarChartLoad] = [:]

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var today: Date { input.calendar.startOfDay(for: input.now) }

    /// Score and one month, as the card opens. A debug build takes
    /// `-pillar.tab <id>` and `-pillar.range <days>` (30, 90, 180, 365) from
    /// the launch, so each tab and range can be shot on a simulator nobody
    /// taps (2026-11-29).
    private static var firstTab: String {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "pillar.tab") ?? "score"
        #else
        return "score"
        #endif
    }

    private static var firstRange: PillarRange {
        #if DEBUG
        return PillarRange(rawValue: UserDefaults.standard.integer(forKey: "pillar.range")) ?? .month
        #else
        return .month
        #endif
    }

    var body: some View {
        let key = cacheKey(range: range, endingAt: endingAt)
        VStack(spacing: 12) {
            chartCard
            breakdownCard
        }
        .task(id: key) { load(key) }
    }

    // MARK: Chart card

    private var chartCard: some View {
        let s = typeSize.goalScale
        let all = shown?.series ?? []
        let series = all.first(where: { $0.id == tab }) ?? all.first
        let hasTabs = all.count > 1
        return VStack(alignment: .leading, spacing: 0) {
            if shown == nil {
                // Holds the tabs' place for the moment before the first load.
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(PillarPageInk.track)
                    .frame(height: 21 * s + 12)
                    .accessibilityHidden(true)
            } else if hasTabs {
                tabs(all, selected: series?.id ?? "score")
            }
            header(series)
                .padding(.top, shown == nil || hasTabs ? 14 : 0)
            plotArea(series)
                .padding(.top, 10)
            rangeRow
                .padding(.top, 10)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(pillar)
    }

    /// Score first, then the pillar's own series: a white pill on a grey
    /// track, as the approved mockup draws it.
    private func tabs(_ all: [PillarSeries], selected: String) -> some View {
        let s = typeSize.goalScale
        return HStack(spacing: 2) {
            ForEach(all) { series in
                let isOn = series.id == selected
                Button {
                    select(tab: series.id)
                } label: {
                    Text(series.title)
                        .font(.ui(12.5 * s, .semibold))
                        .foregroundStyle(isOn ? DS.silver : PillarPageInk.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background {
                            if isOn {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(PillarPageInk.trackOn)
                                    .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.08), radius: 1, y: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .dsHover(.highlight, radius: 8)
                // VoiceOver says which tab is on, not just "button".
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PillarPageInk.track))
    }

    /// "Avg 69% · 30 nights" over the dates, "Your range 59–79%" on the
    /// right; stacked when the type is too big for one row.
    private func header(_ series: PillarSeries?) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 12) {
                summary(series)
                Spacer(minLength: 8)
                yourRange(series, alignment: .trailing)
            }
            VStack(alignment: .leading, spacing: 8) {
                summary(series)
                yourRange(series, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summary(_ series: PillarSeries?) -> some View {
        let s = typeSize.goalScale
        let parts = series.map { Self.split($0.summary) }
        let hasData = series?.average != nil
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(verbatim: parts?.lead ?? " ")
                    .font(.ui(15 * s, .semibold))
                    .foregroundStyle(hasData ? DS.silver : PillarPageInk.secondary)
                    .contentTransition(.numericText())
                if let rest = parts?.rest {
                    Text(verbatim: " · " + rest)
                        .font(.ui(15 * s, .medium))
                        .foregroundStyle(PillarPageInk.secondary)
                }
            }
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Text(verbatim: series.map(spanText) ?? " ")
                .font(.ui(12.5 * s))
                .monospacedDigit()
                .foregroundStyle(PillarPageInk.secondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }

    private func yourRange(_ series: PillarSeries?, alignment: HorizontalAlignment) -> some View {
        let s = typeSize.goalScale
        return VStack(alignment: alignment, spacing: 1) {
            if let text = series?.rangeText {
                Text(String(localized: "Your range",
                            comment: "Pillar chart header: the user's usual band over the last 90 days (Vietnamese Khoảng của bạn)"))
                    .font(.ui(12.5 * s))
                    .foregroundStyle(PillarPageInk.secondary)
                Text(verbatim: text)
                    .font(.ui(14 * s, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(DS.silver)
                    .contentTransition(.numericText())
            } else if series != nil {
                Text(String(localized: "Finding your range",
                            comment: "Pillar chart header: not enough days yet (21) for the user's usual band"))
                    .font(.ui(12.5 * s))
                    .foregroundStyle(PillarPageInk.secondary)
            }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    /// The chart, or a sentence where it has nothing to draw; the same
    /// height either way, so the card never jumps.
    private func plotArea(_ series: PillarSeries?) -> some View {
        ZStack {
            if let series, let load = shown {
                if series.average == nil {
                    empty(series, earliest: load.earliest)
                        .transition(.opacity)
                } else {
                    PillarChartPlot(pillar: pillar, series: series, endsToday: load.key.endingAt == nil)
                        // A new tab or stretch fades in rather than morphing
                        // one line into another.
                        .id("\(series.id)-\(load.key.range.rawValue)-\(load.key.endingAt?.timeIntervalSince1970 ?? 0)")
                        .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 170)
    }

    private func empty(_ series: PillarSeries, earliest: Date?) -> some View {
        let s = typeSize.goalScale
        return VStack(spacing: 8) {
            StyledSymbol(name: pillar.symbol, size: 17 * s)
                .foregroundStyle(PillarPageInk.icon(pillar))
                .accessibilityHidden(true)
            Text(emptyText(series, earliest: earliest))
                .font(.ui(13.5 * s))
                .foregroundStyle(PillarPageInk.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(DS.silver.opacity(0.03)))
    }

    /// What an empty chart says: why the score is missing, or what starts
    /// the chart, or that these days hold nothing.
    private func emptyText(_ series: PillarSeries, earliest: Date?) -> String {
        if series.kind == .score {
            if pillar == .sleep, !input.settings.scoresSleep {
                return L10n.sentences([String(localized: "Sleep isn't scored.", comment: "Sleep page coach line, first sentence"),
                                       String(localized: "You turned it off in Settings › Balance.",
                                              comment: "Pillar page coach line. Settings › Balance names MUSQ's own screens")])
            }
            if pillar == .eat, !input.settings.scoresEat {
                return L10n.sentences([String(localized: "Eating isn't scored.", comment: "Eat page coach line, first sentence"),
                                       String(localized: "You turned it off in Settings › Balance.",
                                              comment: "Pillar page coach line. Settings › Balance names MUSQ's own screens")])
            }
            if pillar == .eat, !BalanceScore.eatScorable(input) {
                return L10n.sentences([String(localized: "Eating has nothing to score.", comment: "Eat page coach line, first sentence"),
                                       String(localized: "Calorie numbers are hidden, and protein is your doctor's call.",
                                              comment: "Eat page coach line, second sentence")])
            }
        }
        if earliest != nil {
            if series.kind == .score {
                switch pillar {
                case .eat:
                    return String(localized: "Your score appears when a week has at least 4 logged days.",
                                  comment: "Eat page chart: logged, but no week with the 4 days the score needs yet")
                case .sleep:
                    return String(localized: "Your score appears when a week has at least 4 logged nights.",
                                  comment: "Sleep page chart: nights logged, but no week with the 4 the score needs yet")
                case .train:
                    break
                }
            }
            // Eat's own tabs hold today back until it's checked in or its
            // log reaches half the plan (`PillarPages.eatSeries`).
            if pillar == .eat, endingAt == nil, let earliest, input.calendar.startOfDay(for: earliest) == today {
                return String(localized: "Today shows here once you check in tonight, or from tomorrow.",
                              comment: "Eat page chart: only today has data, and a day still running isn't charted until it's checked in or over")
            }
            return String(localized: "Nothing in these days.", comment: "Pillar chart: the stretch shown has no data")
        }
        switch pillar {
        case .train:
            return String(localized: "Log a workout to start this chart.", comment: "Train page chart with no workouts yet")
        case .eat:
            return String(localized: "Log a meal, or check in tonight, to start this chart.",
                          comment: "Eat page chart with no meals, water or check-ins yet")
        case .sleep:
            return input.healthAvailable && !input.healthConnected
                ? String(localized: "Connect Apple Health, or log a night, to start this chart.",
                         comment: "Sleep page chart with no nights yet, Apple Health not connected")
                : String(localized: "Log a night from Today to start this chart.",
                         comment: "Sleep page chart with no nights yet")
        }
    }

    /// The ranges (1M 3M 6M 1Y) between arrows that page a range at a time,
    /// all four always, each an equal share of the row as approved. One the
    /// data doesn't reach yet (a new member's) is greyed like a spent arrow
    /// and can't be picked, so nothing promises an empty chart.
    private var rangeRow: some View {
        let s = typeSize.goalScale
        let end = endingAt ?? today
        // The ones the data reaches, and always the one picked.
        let reached = Set((shown?.ranges ?? [.month]) + [range])
        return HStack(spacing: 6) {
            arrow(back: true, enabled: canStepBack(end: end))
            HStack(spacing: 6) {
                ForEach(PillarRange.allCases) { item in
                    let isOn = item == range
                    let enabled = reached.contains(item)
                    Button {
                        show(range: item, endingAt: endingAt)
                    } label: {
                        Text(item.title)
                            .font(.ui(12.5 * s, .semibold))
                            .foregroundStyle(isOn ? DS.ink : PillarPageInk.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(isOn ? DS.silver : Color.clear))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .dsHover(.highlight)
                    .disabled(!enabled)
                    .opacity(enabled ? 1 : 0.35)
                    .accessibilityLabel(Self.spoken(item))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity)
            arrow(back: false, enabled: end < today)
        }
    }

    private func arrow(back: Bool, enabled: Bool) -> some View {
        let s = typeSize.goalScale
        return Button {
            step(back: back)
        } label: {
            Image(systemName: back ? "chevron.left" : "chevron.right")
                .font(.system(size: 11 * s, weight: .bold))
                .foregroundStyle(PillarPageInk.secondary)
                .frame(width: 30 * s, height: 30 * s)
                .background(Circle().fill(PillarPageInk.track))
                .frame(minWidth: 40, minHeight: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(back
            ? String(localized: "Earlier", comment: "Pillar chart, VoiceOver: the arrow that shows the range before this one")
            : String(localized: "Later", comment: "Pillar chart, VoiceOver: the arrow that shows the range after this one"))
    }

    // MARK: Breakdown card

    /// The days (or this week's muscles) by band: a 10 pt bar, then a
    /// legend row for each with its count. Always low, warning, good.
    private var breakdownCard: some View {
        let s = typeSize.goalScale
        let buckets = shown?.buckets ?? []
        return VStack(alignment: .leading, spacing: 0) {
            TodayEyebrow(text: shown?.bucketsTitle ?? " ", size: 10.5 * s)
                .accessibilityAddTraits(.isHeader)
            PillarBreakdownBar(buckets: buckets)
                .frame(height: 10)
                .padding(.top, 12)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(buckets) { bucket in
                    legendRow(bucket, scale: s)
                }
            }
            .padding(.top, 12)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(pillar)
    }

    private func legendRow(_ bucket: PillarBucket, scale s: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle()
                .fill(PillarPalette.tone(bucket.tone))
                .frame(width: 8, height: 8)
                .alignmentGuide(.firstTextBaseline) { $0.height + 1 }
                .accessibilityHidden(true)
            Text(bucket.label)
                .font(.ui(13.5 * s))
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(bucket.text)
                .font(.ui(13.5 * s, .semibold))
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Picking

    private func select(tab id: String) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            tab = id
        }
    }

    /// Shows a range and stretch, worked out here rather than waiting for the
    /// task, so the chart follows the tap at once.
    private func show(range newRange: PillarRange, endingAt newEnd: Date?) {
        let key = cacheKey(range: newRange, endingAt: newEnd)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            range = newRange
            endingAt = newEnd
            load(key)
        }
    }

    /// Back a whole range, the last page starting on the first day with
    /// data; forward a whole range, never past today.
    private func step(back: Bool) {
        let cal = input.calendar
        let end = endingAt ?? today
        let days = range.rawValue
        var target: Date
        if back {
            guard let earliest = shown?.earliest else { return }
            let stepped = cal.date(byAdding: .day, value: -days, to: end) ?? end
            let firstPage = cal.date(byAdding: .day, value: days - 1, to: cal.startOfDay(for: earliest)) ?? earliest
            target = max(stepped, firstPage)
            guard target < end else { return }
        } else {
            target = min(cal.date(byAdding: .day, value: days, to: end) ?? end, today)
        }
        target = cal.startOfDay(for: target)
        show(range: range, endingAt: target >= today ? nil : target)
    }

    /// There are days with data before the first one shown.
    private func canStepBack(end: Date) -> Bool {
        guard let earliest = shown?.earliest else { return false }
        let cal = input.calendar
        let start = cal.date(byAdding: .day, value: -(range.rawValue - 1), to: end) ?? end
        return cal.startOfDay(for: earliest) < cal.startOfDay(for: start)
    }

    // MARK: Loading

    private func cacheKey(range: PillarRange, endingAt: Date?) -> PillarChartCacheKey {
        PillarChartCacheKey(range: range, endingAt: endingAt, today: today, unit: unit, revision: revision)
    }

    /// The charts and breakdown for `key`, from the cache or worked out now.
    private func load(_ key: PillarChartCacheKey) {
        // Already on screen (a tap loaded it before the task came round).
        if shown?.key == key { return }
        // A new day, new data or another unit: everything cached is stale.
        if let cached = cache.keys.first, !cached.sameData(as: key) {
            cache.removeAll()
        }
        if let hit = cache[key] {
            shown = hit
            return
        }
        let end = key.endingAt ?? key.today
        let fresh = PillarChartLoad(
            key: key,
            series: PillarPages.series(pillar, input: input, range: key.range, endingAt: end, unit: key.unit),
            buckets: PillarPages.buckets(pillar, input: input, range: key.range, endingAt: end),
            bucketsTitle: PillarPages.bucketsTitle(pillar, input: input, range: key.range, endingAt: end),
            ranges: PillarPages.availableRanges(pillar, input: input),
            earliest: PillarPages.earliestDay(pillar, input: input))
        cache[key] = fresh
        shown = fresh
    }

    // MARK: Words

    /// "Avg 69%" and "30 nights" apart, so the count can be grey (and
    /// VoiceOver can read them with the language's comma).
    fileprivate static func split(_ summary: String) -> (lead: String, rest: String?) {
        guard let dot = summary.range(of: " · ") else { return (summary, nil) }
        return (String(summary[..<dot.lowerBound]), String(summary[dot.upperBound...]))
    }

    /// "29/10 – 28/11", with the years when the stretch crosses one.
    private func spanText(_ series: PillarSeries) -> String {
        guard let first = series.points.first?.day, let last = series.points.last?.day else { return " " }
        let cal = input.calendar
        let sameYear = cal.component(.year, from: first) == cal.component(.year, from: last)
        let format = sameYear ? Date.FormatStyle.dateTime.day().month(.defaultDigits)
                              : Date.FormatStyle.dateTime.day().month(.defaultDigits).year()
        return "\(first.formatted(format)) – \(last.formatted(format))"
    }

    /// The range as VoiceOver says it: "1M" reads as "1 month". The
    /// subscription periods' own plural keys, so their translations carry
    /// over ("1 month" is the English one-form of "%lld months").
    private static func spoken(_ range: PillarRange) -> String {
        switch range {
        case .month: return String(localized: "\(1) months")
        case .quarter: return String(localized: "\(3) months")
        case .half: return String(localized: "\(6) months")
        case .year: return String(localized: "\(1) years")
        }
    }
}

// MARK: - The chart

/// The chart itself: "your range" behind, the plan or goal and the average
/// as rules, the line in plain ink without markers, the last point as a dot
/// (in its band's colour on the Score tab when it's today's), the y axis on
/// the right.
///
/// The line stops at a day with nothing and starts again after it, so it
/// never draws numbers across days that have none; a day on its own between
/// gaps is a small ink dot. Train's sets, volume and time join up across
/// rest days, as each point there is a workout, not a day.
private struct PillarChartPlot: View {
    let pillar: BalancePillar
    let series: PillarSeries
    /// The range shown ends today, so its last day is today.
    let endsToday: Bool
    /// The days with a value, oldest first, each with its run of days in a
    /// row.
    private let values: [PillarChartValue]
    /// Days with a value and none either side: no line to draw for them.
    private let lonely: [PillarChartValue]

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The draw-in, once this chart first comes into sight (`drawIn`): how
    /// far the line has drawn, 0 to 1, left to right…
    @State private var drawn: CGFloat = 0
    /// …your range, the plan's line and the average fading in after it…
    @State private var guides: Double = 0
    /// …and the last point's dot popping in at the end.
    @State private var dotIn = false
    /// It has come into sight: starts the draw-in.
    @State private var seen = false

    /// How far the line layer's mask reaches past the plot, so the line's
    /// round ends and a point on the plot's edge are never cut.
    private static let bleed: CGFloat = 6

    init(pillar: BalancePillar, series: PillarSeries, endsToday: Bool) {
        self.pillar = pillar
        self.series = series
        self.endsToday = endsToday
        let joins = [PillarSeries.Kind.sets, .volume, .minutes].contains(series.kind)
        var values: [PillarChartValue] = []
        var run = 0
        var follows = false
        for point in series.points {
            guard let value = point.value else {
                follows = false
                continue
            }
            if !follows, !values.isEmpty, !joins { run += 1 }
            values.append(PillarChartValue(day: point.day, value: value, run: run))
            follows = true
        }
        self.values = values
        let sizes = Dictionary(grouping: values, by: \.run).mapValues(\.count)
        lonely = values.filter { sizes[$0.run] == 1 && $0.day != values.last?.day }
    }

    var body: some View {
        if let first = series.points.first?.day, let last = series.points.last?.day, first < last {
            chart(first: first, last: last)
        } else {
            Color.clear
        }
    }

    private func chart(first: Date, last: Date) -> some View {
        let s = typeSize.goalScale
        let latest = values.last
        let average = series.average
        let shift = labelShift(latest: latest, average: average, last: last)
        // The draw-in's stages; under Reduce Motion all of it is there.
        let guide = reduceMotion ? 1 : guides
        let reveal = reduceMotion ? 1 : drawn
        let dotShown = reduceMotion || dotIn
        return Chart {
            if let band = series.range {
                RectangleMark(xStart: .value("Start", first), xEnd: .value("End", last),
                              yStart: .value("Low", band.lowerBound), yEnd: .value("High", band.upperBound))
                    .foregroundStyle(PillarChartInk.band.opacity((scheme == .dark ? 0.16 : 0.10) * guide))
                    .cornerRadius(3)
            }
            if let target = series.target, series.kind != .score {
                RuleMark(y: .value("Target", target))
                    .foregroundStyle(PillarChartInk.target.opacity(guide))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, alignment: .leading, spacing: 2) {
                        Text(verbatim: targetLabel(target))
                            .font(.ui(10 * s, .medium))
                            .foregroundStyle(PillarChartInk.axis)
                            .opacity(guide)
                    }
            }
            if let average {
                RuleMark(y: .value("Average", average))
                    .foregroundStyle(PillarChartInk.average.opacity(guide))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    // In the right gutter, at the line's end; stepped off it
                    // when the last point sits on it.
                    .annotation(position: .trailing, alignment: .leading, spacing: 8) {
                        Text(String(localized: "Avg",
                                    comment: "Pillar chart: label on the dashed average line; very short (Vietnamese TB)"))
                            .font(.ui(10 * s, .semibold))
                            .foregroundStyle(PillarChartInk.line)
                            .offset(y: shift)
                            .opacity(guide)
                    }
            }
        }
        .chartXScale(domain: first...last)
        .chartYScale(domain: series.domain)
        .chartXAxis {
            AxisMarks(values: xTicks) { value in
                let date = value.as(Date.self)
                AxisValueLabel(anchor: Self.anchor(date, first: first, last: last), collisionResolution: .disabled) {
                    if let date {
                        Text(verbatim: date.formatted(.dateTime.day().month(.defaultDigits)))
                            .font(.ui(10 * s))
                            .foregroundStyle(PillarChartInk.axis)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: yTicks) { value in
                AxisGridLine()
                    .foregroundStyle(PillarChartInk.grid)
                AxisValueLabel {
                    // A label the "Avg" would sit on stays off.
                    if let tick = value.as(Double.self), !hidesTick(tick) {
                        Text(verbatim: tickLabel(tick))
                            .font(.ui(10 * s))
                            .foregroundStyle(PillarChartInk.axis)
                            .frame(minWidth: 24 * s, alignment: .leading)
                    }
                }
            }
        }
        // The line and the last point's dot ride over the plot, laid exactly
        // on it, so the line can draw in under a mask while the axes and
        // the guides stay where they are; the dot over the line, as before.
        .chartOverlay { proxy in
            GeometryReader { geo in
                if let plot = proxy.plotFrame {
                    let frame = geo[plot]
                    lineLayer(first: first, last: last)
                        .frame(width: frame.width, height: frame.height)
                        .mask(alignment: .leading) {
                            Rectangle()
                                .frame(width: (frame.width + Self.bleed * 2) * reveal,
                                       height: frame.height + Self.bleed * 2)
                                .offset(x: -Self.bleed)
                        }
                        .position(x: frame.midX, y: frame.midY)
                    if let latest, let point = proxy.position(for: (x: latest.day, y: latest.value)) {
                        PillarChartDot(color: dotColor(latest))
                            .scaleEffect(dotShown ? 1 : 0.2)
                            .opacity(dotShown ? 1 : 0)
                            .position(x: frame.minX + point.x, y: frame.minY + point.y)
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .onFirstSight { seen = true }
        .task(id: seen) { await drawIn() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityValue(spokenValue)
    }

    /// The line, broken where days have nothing, and the lone days' dots: a
    /// chart of its own with the same scales and no axes, so its plot is its
    /// whole frame, laid over the main chart's plot (`chart`).
    private func lineLayer(first: Date, last: Date) -> some View {
        Chart {
            ForEach(values) { point in
                LineMark(x: .value("Day", point.day), y: .value(series.title, point.value),
                         series: .value("Run", point.run))
                    .foregroundStyle(PillarChartInk.line)
                    .lineStyle(StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
            }
            ForEach(lonely) { point in
                PointMark(x: .value("Day", point.day), y: .value(series.title, point.value))
                    .symbolSize(18)
                    .foregroundStyle(PillarChartInk.line)
            }
        }
        .chartXScale(domain: first...last)
        .chartYScale(domain: series.domain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
    }

    /// Once in sight: the line across in 1.1 s, easing out; the guides
    /// fading in as it arrives; the dot popping in at the end. Under Reduce
    /// Motion everything is set at once, so turning it off later never
    /// leaves the chart half drawn; cut short (the page closes), it ends
    /// where it would have.
    private func drawIn() async {
        guard seen, drawn == 0 else { return }
        guard !reduceMotion else {
            drawn = 1
            guides = 1
            dotIn = true
            return
        }
        withAnimation(.easeOut(duration: 1.1)) { drawn = 1 }
        try? await Task.sleep(for: .milliseconds(800))
        withAnimation(Task.isCancelled ? nil : .easeOut(duration: 0.4)) { guides = 1 }
        try? await Task.sleep(for: .milliseconds(250))
        withAnimation(Task.isCancelled ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { dotIn = true }
    }

    // MARK: Pieces

    /// Today's dot in its band on the Score tab (the ring's colour). Any
    /// other last point stays ink: an older day's score (today has none, or
    /// the chart is paged back) isn't the ring's, and the other tabs have no
    /// bands.
    private func dotColor(_ latest: PillarChartValue) -> Color {
        guard series.kind == .score, endsToday, latest.day == series.points.last?.day else { return PillarChartInk.line }
        return PillarPalette.tone(PillarBand(score: Int(latest.value.rounded())))
    }

    /// How far "Avg" steps off its line when the last point (at the right
    /// edge) is on it: below a point above the line, above a point below.
    private func labelShift(latest: PillarChartValue?, average: Double?, last: Date) -> CGFloat {
        guard let latest, let average, latest.day == last else { return 0 }
        guard abs(latest.value - average) < span * 0.07 else { return 0 }
        return latest.value >= average ? 9 : -9
    }

    private var span: Double { max(series.domain.upperBound - series.domain.lowerBound, 1) }

    /// Five dates: both ends and three between; on a span of ten days or
    /// fewer (a new member's first week) both ends and the middle only, so
    /// neighbouring days' labels never crowd each other.
    private var xTicks: [Date] {
        let days = series.points.map(\.day)
        guard days.count > 2 else { return days }
        let last = days.count - 1
        let picks = days.count <= 10
            ? [0, last / 2, last]
            : [0, days.count / 4, days.count / 2, days.count * 3 / 4, last]
        var seen = Set<Int>()
        return picks.filter { seen.insert($0).inserted }.map { days[$0] }
    }

    /// The bottom, the middle and the top: 0, 50, 100 for the score.
    private var yTicks: [Double] {
        let low = series.domain.lowerBound, high = series.domain.upperBound
        return [low, (low + high) / 2, high]
    }

    private func hidesTick(_ tick: Double) -> Bool {
        guard let average = series.average else { return false }
        return abs(tick - average) < span * 0.09
    }

    /// The axis's short numbers: "100", "5K", "2.5"; the tab says the unit.
    private func tickLabel(_ value: Double) -> String {
        switch series.kind {
        case .volume, .calories:
            return value >= 1_000
                ? value.formatted(.number.notation(.compactName).precision(.significantDigits(1...2)))
                : Int(value.rounded()).formatted()
        case .water, .hours:
            return value.formatted(.number.precision(.fractionLength(0...2)))
        default:
            return Int(value.rounded()).formatted()
        }
    }

    /// The first label starts at the left edge and the last ends at the
    /// right one, so neither is cut off.
    private static func anchor(_ date: Date?, first: Date, last: Date) -> UnitPoint {
        guard let date else { return .top }
        if date == first { return .topLeading }
        if date == last { return .topTrailing }
        return .top
    }

    /// "Goal 8 h" on Sleep's hours, "Plan 2,020 kcal" on Eat's tabs.
    private func targetLabel(_ target: Double) -> String {
        let text = series.text(target)
        return series.kind == .hours
            ? String(localized: "Goal \(text)", comment: "Pillar chart: label on the sleep goal's line, Goal 8 h")
            : String(localized: "Plan \(text)", comment: "Pillar chart: label on the plan's daily line, Plan 2,020 kcal")
    }

    // MARK: VoiceOver

    private var spokenLabel: String {
        String(localized: "\(pillar.title) chart, \(series.title)",
               comment: "Pillar chart, VoiceOver: the pillar and the tab shown, Sleep chart, Hours")
    }

    /// "29 October to 28 November. Avg 69%, 30 nights. Your range 59–79%.
    /// Latest 35%, 28 November."
    private var spokenValue: String {
        let format = Date.FormatStyle.dateTime.day().month(.wide)
        var parts: [String] = []
        if let first = series.points.first?.day, let last = series.points.last?.day {
            parts.append(String(localized: "\(first.formatted(format)) to \(last.formatted(format))",
                                comment: "Pillar chart, VoiceOver: the days shown, 29 October to 28 November"))
        }
        // "Avg 69% · 30 nights" read as "Avg 69%, 30 nights".
        let summary = PillarChartCard.split(series.summary)
        parts.append(L10n.labelList([summary.lead, summary.rest ?? ""]))
        if let range = series.rangeText {
            parts.append(String(localized: "Your range \(range)",
                                comment: "Pillar chart, VoiceOver: the user's usual band, Your range 59–79%"))
        }
        if let latest = values.last {
            parts.append(String(localized: "Latest \(series.text(latest.value)), \(latest.day.formatted(format))",
                                comment: "Pillar chart, VoiceOver: the last value and its day, Latest 35%, 28 November"))
        }
        return VoiceOverText.pauses(parts)
    }
}

/// Today's dot: the colour, a ring of the card's ground round it so it
/// stands off the line, and a soft halo.
private struct PillarChartDot: View {
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.18))
                .frame(width: 16, height: 16)
            Circle()
                .fill(color)
                .frame(width: 9, height: 9)
                .overlay(Circle().stroke(DS.surface, lineWidth: 1.6))
        }
        .accessibilityHidden(true)
    }
}

/// The breakdown's bar: each band's share of the days, low, warning, good,
/// with a 2 pt gap between; an empty grey track with no days.
private struct PillarBreakdownBar: View {
    let buckets: [PillarBucket]

    var body: some View {
        let total = buckets.reduce(0) { $0 + $1.count }
        let parts = buckets.filter { $0.count > 0 }
        GeometryReader { geo in
            let gaps = CGFloat(max(0, parts.count - 1)) * 2
            HStack(spacing: 2) {
                if total == 0 {
                    Rectangle()
                        .fill(DS.silver.opacity(0.08))
                } else {
                    ForEach(parts) { bucket in
                        Rectangle()
                            .fill(PillarPalette.tone(bucket.tone))
                            .frame(width: max(0, (geo.size.width - gaps) * CGFloat(bucket.count) / CGFloat(total)))
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .accessibilityHidden(true)
    }
}

// MARK: - Values

/// The chart's inks: neutral throughout; only today's dot takes a band.
private enum PillarChartInk {
    /// The line and the "Avg" label.
    static let line = Color(light: 0x3B3E44, dark: 0xD5D8DD)
    /// "Your range": drawn at 10% (16% in dark).
    static let band = Color(hex: 0x8A8F96)
    /// The dashed average.
    static let average = Color(light: 0x7E838C, dark: 0x8C929A)
    /// Axis labels, 4.5:1 and up on the card.
    static let axis = Color(light: 0x6B7079, dark: 0x8C929A)
    static let grid = DS.silver.opacity(0.07)
    /// The plan's or the goal's line.
    static let target = DS.silver.opacity(0.22)
}

/// A day with a value, and which run of days in a row it's in.
private struct PillarChartValue: Identifiable {
    let day: Date
    let value: Double
    let run: Int
    var id: Date { day }
}

/// What a chart is worked out for: the range, its last day (nil for today),
/// and what the data underneath depends on.
private struct PillarChartCacheKey: Hashable {
    let range: PillarRange
    let endingAt: Date?
    let today: Date
    let unit: WeightUnit
    let revision: Int

    /// The same data underneath, whatever the range and days shown.
    func sameData(as other: PillarChartCacheKey) -> Bool {
        today == other.today && unit == other.unit && revision == other.revision
    }
}

/// One range and stretch, worked out: every tab's series, the breakdown and
/// what the range row needs.
private struct PillarChartLoad {
    let key: PillarChartCacheKey
    let series: [PillarSeries]
    let buckets: [PillarBucket]
    let bucketsTitle: String
    let ranges: [PillarRange]
    let earliest: Date?
}
