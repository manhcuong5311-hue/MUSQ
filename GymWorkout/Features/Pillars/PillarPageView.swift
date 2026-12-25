//
//  PillarPageView.swift
//  GymWorkout
//
//  A pillar's page (owner-approved 2026-11-28, "Sương núi"), opened from
//  Progress and from Today's line: Train, Eat or Sleep on its own, over the
//  same rolling 7 days Balance scores. The pillar's calm lakeside runs from
//  the very top of the screen with the one big ring on the water
//  (`PillarHero`); the page under it is misted in the pillar's colour and
//  clears to the app's ground by halfway down (`PillarMistBackground`).
//  Then, in the approved order: the coach line and what the score weighs,
//  two cards of today's numbers, an insight, the tips for this band with
//  "Ask AI to improve", the chart and its breakdown (`PillarChartCard`), and
//  the timeline.
//
//  - Every word and number comes from `PillarPages` (Services/
//    PillarInsights.swift), worked out from the same inputs as Balance
//    whenever they change, so the ring here, the ring in Progress and the
//    chart's last point always agree. This file only lays them out.
//  - Colour means something: green good (65 and up), orange a warning
//    (45-64), red low (under 45), grey not tracked (`PillarPalette`). The
//    pillar's own hue is only for icons, tiles, the meta line and the soft
//    shadow under the cards; a status is never in it.
//  - One big number on the page, the ring's. The cards' values are the
//    day's, smaller; the chart's header is a sentence.
//  - "Ask AI to improve" puts the question in the chat's field and never
//    sends it. On Sleep the question leaves every sleep number out unless
//    "Include my sleep (Apple Health)" is on, as on the Balance sheet; the
//    switch is off each time the page opens.
//  - The navigation bar is the system's, kept on the art's sky: clear at
//    rest, with back, the pillar's name over today's date and info drawn as
//    the approved glass circles in the header's ink (`PillarHeaderInk`), so
//    the status bar takes that ink too (white on Sleep's dusk and every
//    dark sky). Once the page has scrolled 50 pt the bar takes the app's
//    chrome and its own ink, so back is always in reach and the clock never
//    sits on a card. On iOS 26 and later the bar's own glass and the scroll
//    edge's blur stay off the art at rest.
//  - The page is worked out in a view of its own (`PillarPageBody`), so the
//    bar's change on scrolling never works it out again; it follows the
//    stores it reads, as Today does.
//  - The type grows with Dynamic Type as the Goal page's does
//    (`DynamicTypeSize.goalScale`), rows wrap rather than clip, and the two
//    cards stack at the accessibility sizes.
//

import SwiftUI

/// A pillar's page: its ring, what's behind the score, what to do next, its
/// chart and its latest days.
struct PillarPageView: View {
    let pillar: BalancePillar
    /// Opens Ask MUSQ with a question in its field (never sent by itself);
    /// nil where the chat isn't available, and "Ask AI to improve" hides.
    let onAsk: ((String) -> Void)?
    /// A tap on a timeline row. Nil (the default) leaves the rows as text,
    /// with no chevron, rather than promising a tap that goes nowhere.
    let onEvent: ((PillarEvent) -> Void)?

    init(pillar: BalancePillar, onAsk: ((String) -> Void)?, onEvent: ((PillarEvent) -> Void)? = nil) {
        self.pillar = pillar
        self.onAsk = onAsk
        self.onEvent = onEvent
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var showsInfo = false
    /// The page has scrolled the art's sky out from under the bar, which
    /// then takes the app's chrome and its own ink.
    @State private var scrolled = false

    /// How far the page scrolls before the bar takes its own ground: past
    /// it, the white title over Sleep's sky would meet the paler horizon.
    private static let barThreshold: CGFloat = 50

    /// The info button's words.
    fileprivate static var infoLabel: String {
        String(localized: "pillar.info", defaultValue: "How this score works",
               comment: "Pillar page header, VoiceOver: the info button that explains the score")
    }

    var body: some View {
        let threshold = Self.barThreshold
        ScrollView(showsIndicators: false) {
            PillarPageBody(pillar: pillar, onAsk: onAsk, onEvent: onEvent)
                .equatable()
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > threshold
        } action: { _, past in
            withAnimation(.easeOut(duration: 0.2)) { scrolled = past }
        }
        // The art starts at the very top of the screen, under the status bar
        // and the bar.
        .ignoresSafeArea(edges: .top)
        .modifier(PillarPageEdgeEffect(hidden: !scrolled))
        .background(DS.ink.ignoresSafeArea())
        .navigationTitle(pillar.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        // The custom back circle hides the system one, which also turns off
        // the edge swipe back: keep the swipe (SwipeBack.swift).
        .keepsSwipeBack()
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            PillarPageToolbar(pillar: pillar, ink: PillarHeaderInk(pillar: pillar, scheme: scheme, scrolled: scrolled),
                              onBack: { dismiss() }, onInfo: { showsInfo = true })
        }
        // Clear on the art, the app's chrome once scrolled. The bar's ground
        // stays "visible" (clear) at rest so iOS honours its colour scheme:
        // the status bar in the header's ink. Scrolled, the page's own scheme
        // is named rather than nil, which left Sleep's bar dark in light mode.
        .toolbarBackground(scrolled ? AnyShapeStyle(DS.chrome) : AnyShapeStyle(Color.clear), for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .toolbarColorScheme(scrolled ? scheme : PillarPalette.headerScheme(pillar, scheme), for: .navigationBar)
        // ⌘[ and Esc on an iPad keyboard; VoiceOver's two-finger scrub.
        .dsBackShortcuts { dismiss() }
        .accessibilityAction(.escape) { dismiss() }
        .sheet(isPresented: $showsInfo) {
            PillarPageInfoSheet(pillar: pillar, canAsk: onAsk != nil)
        }
    }
}

// MARK: - The bar

/// Back, the pillar's name over "Today, 28 Nov", info: the approved glass
/// circles in the header's ink, with no system glass behind them.
private struct PillarPageToolbar: ToolbarContent {
    let pillar: BalancePillar
    let ink: PillarHeaderInk
    let onBack: () -> Void
    let onInfo: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            PillarNavCircle(symbol: "chevron.left", glyph: 17, ink: ink, label: String(localized: "Back"), action: onBack)
        }
        .pillarBare()
        ToolbarItem(placement: .principal) {
            VStack(spacing: 1) {
                Text(pillar.title)
                    .font(.ui(17, .bold))
                    .tracking(-0.2)
                    .foregroundStyle(ink.title)
                    .accessibilityAddTraits(.isHeader)
                Text(dateLine)
                    .font(.ui(13, .medium))
                    .foregroundStyle(ink.date)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .shadow(color: ink.shadow, radius: ink.shadowRadius, x: 0, y: ink.shadowRadius)
        }
        .pillarBare()
        ToolbarItem(placement: .topBarTrailing) {
            PillarNavCircle(symbol: "info", glyph: 15, ink: ink, label: PillarPageView.infoLabel, action: onInfo)
        }
        .pillarBare()
    }

    /// "Today, 28 Nov" (Vietnamese "Hôm nay, 28 thg 11"): the ring scores the
    /// 7 days up to today. Shares the meal list's "Today, …" phrase.
    private var dateLine: String {
        let day = Date.now.formatted(.dateTime.day().month(.abbreviated))
        return String(localized: "Today, \(day)")
    }
}

/// A 36 pt glass circle (44 pt to tap), as the mockup's: translucent white
/// with a hairline on the art, the app's grey on the chrome; the glyph in
/// the header's ink.
private struct PillarNavCircle: View {
    let symbol: String
    let glyph: CGFloat
    let ink: PillarHeaderInk
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: glyph, weight: .semibold))
                .foregroundStyle(ink.glyph)
                .frame(width: 36, height: 36)
                .background(Circle().fill(ink.glass))
                .overlay(Circle().strokeBorder(ink.glassLine, lineWidth: 0.5))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(PillarNavPress())
        .dsHover()
        .accessibilityLabel(label)
    }
}

private extension ToolbarContent {
    /// No shared glass behind the item on iOS 26 and later: the page draws
    /// the approved circles itself.
    @ToolbarContentBuilder
    func pillarBare() -> some ToolbarContent {
        if #available(iOS 26.0, *) {
            sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}

/// iOS 26 and later blur the scroll view's top edge under the bar: off
/// while the art rests there, on once the page has scrolled.
private struct PillarPageEdgeEffect: ViewModifier {
    let hidden: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.scrollEdgeEffectHidden(hidden, for: .top)
        } else {
            content
        }
    }
}

// MARK: - Body

/// Everything under the bar: the hero, then the page in the approved order.
/// Worked out from the same inputs as Today's Balance whenever what it reads
/// changes (the stores are observed), and not when the page only scrolls:
/// it's compared by its pillar alone (`.equatable()`), so the bar's change
/// leaves it be.
private struct PillarPageBody: View, Equatable {
    let pillar: BalancePillar
    let onAsk: ((String) -> Void)?
    let onEvent: ((PillarEvent) -> Void)?
    /// Whether there's a chat to ask and rows to tap, for `==`.
    private let asks: Bool
    private let taps: Bool

    init(pillar: BalancePillar, onAsk: ((String) -> Void)?, onEvent: ((PillarEvent) -> Void)?) {
        self.pillar = pillar
        self.onAsk = onAsk
        self.onEvent = onEvent
        asks = onAsk != nil
        taps = onEvent != nil
    }

    /// The pillar, and whether there's a chat to ask and rows to tap; the
    /// closures themselves can't be compared, and a new one does the same.
    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.pillar == b.pillar && a.asks == b.asks && a.taps == b.taps
    }

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Bumped when the app comes back, so a new day (or Apple Health's new
    /// night) redraws the page even when nothing it observes has changed.
    @State private var refresh = 0

    var body: some View {
        let _ = refresh
        // What the page reads is observed, so a new set, meal or night
        // works it out again.
        let input = makeInput()
        let page = PillarPages.page(pillar, input: input, store: store, health: health)
        VStack(spacing: 0) {
            PillarHero(pillar: pillar, page: page)
            content(page, input: input)
        }
        .background(alignment: .top) { PillarMistBackground(pillar: pillar) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh &+= 1 }
        }
        #if DEBUG
        // `-pillars.selftest`: the pages checked against Balance once a
        // launch (`PillarPages.selfTest`); a failure stops a debug build.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-pillars.selftest") else { return }
            PillarPages.checkOnce(input: makeInput())
        }
        #endif
    }

    /// What `BalanceScore` reads, from the same stores and plan as Today
    /// (without the key-lift work, which only Balance's result chip needs).
    private func makeInput(now: Date = Date()) -> BalanceInputs {
        BalanceBuilder.inputs(store: store, daily: daily, health: health,
                              plan: BalanceBuilder.plan(store: store, health: health, now: now),
                              keyLifts: false, now: now)
    }

    // MARK: Content

    /// Everything under the hero, in the approved order, 16 pt from the
    /// edges and at most 600 pt wide (centred on iPad).
    private func content(_ page: PillarPage, input: BalanceInputs) -> some View {
        let s = typeSize.goalScale
        return VStack(alignment: .leading, spacing: 0) {
            coach(page, scale: s)
            Text(page.meta)
                .font(.ui(12.5 * s, .medium))
                .foregroundStyle(PillarPageInk.meta(pillar))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
                .padding(.top, 6)
            // Where the Progress tab's Sleep tile leads (2026-12-23): the
            // nights' length, then last night with its stages. The small
            // "Last night" card steps aside for the latter.
            let stages = pillar == .sleep ? health.lastNight.flatMap { $0.hasStages ? $0 : nil } : nil
            if pillar == .sleep, SleepNightsCard.hasNights(input, health: health) {
                SleepNightsCard(input: input)
                    .padding(.top, 14)
            }
            if let stages {
                SleepStagesCard(night: stages)
                    .padding(.top, 12)
            }
            stats(page, without: stages == nil ? nil : "lastNight")
                .padding(.top, pillar == .sleep ? 12 : 14)
            if let insight = page.insight {
                insightCard(insight, scale: s)
                    .padding(.top, 12)
            }
            PillarPageTipsCard(pillar: pillar, page: page, onAsk: onAsk)
                .padding(.top, 12)
            // The chart and the breakdown under it; worked out off the
            // render path, again whenever the page's numbers move.
            PillarChartCard(pillar: pillar, input: input, unit: store.unit, revision: page.hashValue)
                .padding(.top, 12)
            timelineCard(page, scale: s)
                .padding(.top, 12)
            TodayFootnote()
                .padding(.horizontal, 4)
        }
        .frame(maxWidth: DS.Layout.readableWidth)
        .padding(.horizontal, 16)
        .padding(.bottom, 34)
        .frame(maxWidth: .infinity)
    }

    /// Two short sentences, each on its own line, 22 pt bold. The first time
    /// a pillar's page opens in a session they write themselves out
    /// (2026-11-29, `RevealText`), the second line after the first, as the
    /// ring draws in; every later open shows them whole.
    private func coach(_ page: PillarPage, scale s: CGFloat) -> some View {
        CoachLines(pillar: pillar, lines: page.coachLines.map { Self.keepingLastWordsTogether($0) }, scale: s)
    }

    /// The coach lines (`coach`): one write-out across both, starting 0.35 s
    /// in with the hero ring, at the reveal's pace for the two together; a
    /// tap on either shows both whole. VoiceOver reads both at once.
    private struct CoachLines: View {
        let pillar: BalancePillar
        let lines: [String]
        let scale: CGFloat

        @State private var skipped = false

        var body: some View {
            let s = scale
            let timing = RevealPace.sequence(lines, after: 0.35)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    RevealText(line, animates: !skipped, once: "pillar.coach.\(pillar.rawValue).\(index)",
                               delay: timing.delays[index], pace: timing.pace, onSkip: { skipped = true })
                        .font(.ui(22 * s, .bold))
                        .tracking(-0.3)
                        .cssLineHeight(22 * s, 1.25)
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.top, 2)
            .accessibilityElement(children: .combine)
        }
    }

    /// The two cards side by side and the same height; stacked at the
    /// accessibility sizes.
    private func stats(_ page: PillarPage, without shown: String? = nil) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return layout {
            ForEach(page.stats.filter { $0.id != shown }) { stat in
                PillarPageStatCard(pillar: pillar, stat: stat)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A tile icon and a title over a few plain sentences.
    private func insightCard(_ insight: PillarInsight, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                StyledSymbol(name: insight.symbol, size: 15 * s)
                    .foregroundStyle(PillarPageInk.icon(for: insight.symbol, pillar))
                    .frame(width: 30 * s, height: 30 * s)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PillarPageInk.tile(for: insight.symbol, pillar)))
                    .accessibilityHidden(true)
                Text(insight.title)
                    .font(.ui(16 * s, .bold))
                    .tracking(-0.1)
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(insight.text)
                .font(.ui(14 * s))
                .cssLineHeight(14 * s, 1.45)
                .foregroundStyle(PillarPageInk.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(pillar)
    }

    // MARK: Timeline

    /// Train's and Sleep's latest first; Eat's today, in the order of the
    /// day. A line saying what will show here while there's nothing yet.
    private func timelineCard(_ page: PillarPage, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            TodayEyebrow(text: String(localized: "Timeline",
                                      comment: "Pillar page: title of the card listing the latest workouts, meals or nights (Vietnamese Dòng thời gian)"),
                         size: 10.5 * s)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            if page.timeline.isEmpty {
                Text(emptyTimeline)
                    .font(.ui(13.5 * s))
                    .foregroundStyle(PillarPageInk.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 10)
            } else {
                ForEach(Array(page.timeline.enumerated()), id: \.element.id) { index, event in
                    if index > 0 { Hairline(opacity: 0.07) }
                    eventRow(event, scale: s)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(pillar)
    }

    @ViewBuilder
    private func eventRow(_ event: PillarEvent, scale s: CGFloat) -> some View {
        if let onEvent {
            Button {
                onEvent(event)
            } label: {
                eventLabel(event, scale: s, chevron: true)
            }
            .buttonStyle(.plain)
            .dsHover(.highlight, radius: 12)
        } else {
            eventLabel(event, scale: s, chevron: false)
                .accessibilityElement(children: .combine)
        }
    }

    private func eventLabel(_ event: PillarEvent, scale s: CGFloat, chevron: Bool) -> some View {
        HStack(spacing: 12) {
            StyledSymbol(name: event.symbol, size: 16 * s)
                .foregroundStyle(PillarPageInk.icon(for: event.symbol, pillar))
                .frame(width: 36 * s, height: 36 * s)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(PillarPageInk.tile(for: event.symbol, pillar)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(event.title)
                    .font(.ui(14.5 * s, .semibold))
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
                Text(event.detail)
                    .font(.ui(12.5 * s))
                    .monospacedDigit()
                    .foregroundStyle(PillarPageInk.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * s, weight: .semibold))
                    .foregroundStyle(PillarPageInk.chevron)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var emptyTimeline: String {
        switch pillar {
        case .train:
            return String(localized: "Your workouts will show here.", comment: "Train page timeline with no workouts yet")
        case .eat:
            return String(localized: "Today's meals, water and check-in will show here.",
                          comment: "Eat page timeline with nothing logged today")
        case .sleep:
            return String(localized: "Your nights will show here.", comment: "Sleep page timeline with no nights yet")
        }
    }

    // MARK: Words

    /// The last two words joined by a no-break space, so a sentence that
    /// wraps never leaves one word alone on its last line.
    private static func keepingLastWordsTogether(_ line: String) -> String {
        guard let last = line.lastIndex(of: " "), line[..<last].contains(" ") else { return line }
        var text = line
        text.replaceSubrange(last...last, with: "\u{00A0}")
        return text
    }
}

// MARK: - Metric card

/// One of the two cards under the coach line: the icon and label, the value
/// with its unit, then the status in its band's colour after its mark
/// (▼ less or short, ▲ more, ● how it stands) and the note in grey: "▼ 58 min
/// · goal 8 h". The status and the note go on two lines when one won't fit.
private struct PillarPageStatCard: View {
    let pillar: BalancePillar
    let stat: PillarStat

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let s = typeSize.goalScale
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                StyledSymbol(name: stat.symbol, size: 13 * s)
                    .foregroundStyle(PillarPageInk.icon(for: stat.symbol, pillar))
                    .accessibilityHidden(true)
                Text(stat.label)
                    .font(.ui(12.5 * s, .medium))
                    .foregroundStyle(PillarPageInk.secondary)
                    .lineLimit(2)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(stat.value)
                    .font(.ui(26 * s, .bold))
                    .tracking(-0.5)
                    .monospacedDigit()
                    .foregroundStyle(DS.silver)
                    .contentTransition(.numericText())
                    .animation(reduceMotion ? nil : .snappy, value: stat.value)
                if let unit = stat.unit {
                    Text(unit)
                        .font(.ui(13 * s, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(PillarPageInk.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.top, 6)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) {
                    status(scale: s)
                    Text(verbatim: "· " + stat.note)
                        .font(.ui(12 * s))
                        .foregroundStyle(PillarPageInk.secondary)
                        .lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    status(scale: s)
                    Text(stat.note)
                        .font(.ui(12 * s))
                        .foregroundStyle(PillarPageInk.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, 3)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .pillarPageCard(pillar, radius: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// The mark and the status, in the band's text colour (4.5:1 and up on
    /// the card). On its own line it may wrap rather than run off the card.
    private func status(scale s: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            PillarPageTrendMark(trend: stat.trend)
                .alignmentGuide(.firstTextBaseline) { $0.height + 1.5 * s }
            Text(stat.status)
                .font(.ui(12 * s, .semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(PillarPalette.deep(stat.tone))
    }

    /// "Protein, 77 out of 149 g, 72 g still to eat, today".
    private var spoken: String {
        var parts = [stat.label]
        if stat.value != "—" {
            if let unit = stat.unit, unit.hasPrefix("/ ") {
                parts.append(String(localized: "\(stat.value) out of \(String(unit.dropFirst(2)))",
                                    comment: "Pillar page card, VoiceOver: a value out of its target, 77 out of 149 g"))
            } else {
                parts.append([stat.value, stat.unit].compactMap { $0 }.joined(separator: " "))
            }
        }
        parts.append(stat.spokenStatus ?? stat.status)
        parts.append(stat.note)
        // The language's list comma ("、" in Japanese) for VoiceOver's pauses.
        return L10n.labelList(parts)
    }
}

/// The status's mark, drawn rather than typed (▼ ▲ ● read differently from
/// font to font): a small triangle down or up, or a dot.
private struct PillarPageTrendMark: View {
    let trend: PillarStat.Trend

    var body: some View {
        switch trend {
        case .steady:
            Circle()
                .frame(width: 6, height: 6)
        case .down:
            PillarPageTriangle(pointsDown: true)
                .frame(width: 7, height: 6)
        case .up:
            PillarPageTriangle(pointsDown: false)
                .frame(width: 7, height: 6)
        }
    }
}

/// Nonisolated, since SwiftUI asks a shape for its path off the main actor.
nonisolated private struct PillarPageTriangle: Shape {
    var pointsDown: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if pointsDown {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Tips

/// "Tips for this level" and the band ("45–64%", in its colour), two or
/// three tips each with a dot in its band's colour and a bold lead, then the
/// black "Ask AI to improve" (only where the chat is available).
private struct PillarPageTipsCard: View {
    let pillar: BalancePillar
    let page: PillarPage
    let onAsk: ((String) -> Void)?

    /// Off each time the page opens: sleep numbers leave the phone only in
    /// a question this was turned on for, as on the Balance sheet.
    @State private var includesSleep = false

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = typeSize.goalScale
        VStack(alignment: .leading, spacing: 0) {
            header(scale: s)
                .padding(.bottom, 6)
            ForEach(Array(page.tips.enumerated()), id: \.element.id) { index, tip in
                if index > 0 { Hairline(opacity: 0.07) }
                row(tip, scale: s)
            }
            if let onAsk {
                // Sleep only, and only with a night to share.
                if page.askQuestionWithSleep != nil {
                    Hairline(opacity: 0.07)
                    sleepToggle(scale: s)
                        .padding(.top, 12)
                }
                askButton(onAsk, scale: s)
                    .padding(.top, 12)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(pillar)
    }

    private func header(scale s: CGFloat) -> some View {
        let title = TodayEyebrow(text: String(localized: "Tips for this level",
                                              comment: "Pillar page: title of the tips card; the score band follows it (Vietnamese Mẹo cho mức này)"),
                                 size: 10.5 * s)
        let band = Text(page.tipsLabel)
            .font(.mono(10.5 * s, .semibold))
            .trackingEm(0.09, size: 10.5 * s)
            .textCase(.uppercase)
            .foregroundStyle(PillarPalette.deep(page.band))
            .lineLimit(1)
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                title
                Spacer(minLength: 8)
                band
            }
            VStack(alignment: .leading, spacing: 4) {
                title
                band
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func row(_ tip: PillarTip, scale s: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Circle()
                .fill(PillarPalette.tone(tip.tone))
                .frame(width: 8, height: 8)
                .alignmentGuide(.firstTextBaseline) { $0.height + 1.5 }
                .accessibilityHidden(true)
            Text(Self.tipText(tip, scale: s))
                .foregroundStyle(DS.silver)
                .cssLineHeight(14 * s, 1.4)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    /// The tip's one sentence: its bold part (`**…**` in the key) semibold,
    /// the rest regular, wherever the language puts the bold part.
    private static func tipText(_ tip: PillarTip, scale s: CGFloat) -> AttributedString {
        var text = AttributedString()
        for run in tip.text.runs {
            let bold = run.inlinePresentationIntent?.contains(.stronglyEmphasized) ?? false
            var part = AttributedString(String(tip.text[run.range].characters))
            part.font = bold ? Font.ui(14 * s, .semibold) : Font.ui(14 * s)
            text.append(part)
        }
        return text
    }

    /// The Balance sheet's switch and words: off by default, and what turning
    /// it on shares.
    private func sleepToggle(scale s: CGFloat) -> some View {
        Toggle(isOn: $includesSleep) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Include my sleep (Apple Health)")
                    .font(.ui(14.5 * s, .semibold))
                    .foregroundStyle(DS.silver)
                Text(String(localized: "Off unless you turn it on. When it's on, your sleep numbers go with this question, and with your next ones in the chat, and stay in the chat on this \(DS.deviceNoun) until you clear it. Without it, the question says sleep isn't shared.",
                            comment: "Balance sheet: under Include my sleep. The interpolation is iPhone or iPad"))
                    .font(.ui(12 * s))
                    .foregroundStyle(PillarPageInk.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(DS.silver)
    }

    /// Fills the chat's field with the page's question (with the sleep
    /// numbers only when they're included); the user sends it from there.
    private func askButton(_ onAsk: @escaping (String) -> Void, scale s: CGFloat) -> some View {
        Button {
            onAsk(includesSleep ? (page.askQuestionWithSleep ?? page.askQuestion) : page.askQuestion)
        } label: {
            HStack(spacing: 8) {
                StyledSymbol(name: "sparkles", size: 15 * s)
                    .accessibilityHidden(true)
                Text(String(localized: "Ask AI to improve",
                            comment: "Pillar page: the button that opens Ask MUSQ with a question about this pillar, never sent by itself (Vietnamese Hỏi AI cải thiện)"))
                    .font(.ui(15.5 * s, .semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(DS.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.silver))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 16)
        .accessibilityHint(String(localized: "Opens the chat with this question filled in. Nothing is sent until you tap Send there."))
    }
}

// MARK: - How it works

/// The hero's info: what the score covers, how this pillar is scored (the
/// Balance sheet's own words), what the colours mean, how the chart reads,
/// and where the numbers stay.
private struct PillarPageInfoSheet: View {
    let pillar: BalancePillar
    /// The page offers Ask AI, so the privacy line says sleep can go in a
    /// question.
    let canAsk: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let s = typeSize.goalScale
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    paragraph(String(localized: "This score covers the last 7 days, today included, and moves as you log. It's the same number as in Progress and in Balance.",
                                     comment: "Pillar page info sheet: what the ring's score is"),
                              scale: s)
                    section(pillar.title, explainer, scale: s)
                    bands(scale: s)
                    section(String(localized: "The chart", comment: "Pillar page info sheet: section title"),
                            String(localized: "Each point is the score of the 7 days ending that day; today's is the ring's. Your range is the middle of your last 90 days, once 21 of them have data.",
                                   comment: "Pillar page info sheet: how the chart reads"),
                            scale: s)
                    paragraph(canAsk
                              ? String(localized: "Worked out on this device each time and never saved. Sleep is read from Apple Health and stays on the device unless you include it in a question to MUSQ.")
                              : String(localized: "Worked out on this device each time and never saved. Sleep is read from Apple Health and stays on the device."),
                              scale: s)
                    Text(String(localized: "Sources: Schoenfeld, Ogborn & Krieger 2017; Baz-Valle et al. 2022; Pelland et al. 2024; Bickel 2011 (training volume). Helms 2014 (protein in a cut). Nedeltcheva 2010; Lamon 2021; Spiegel 2004; Lauderdale 2008 (sleep)."))
                        .font(.ui(12.5 * s))
                        .foregroundStyle(PillarPageInk.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    TodayFootnote()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .frame(maxWidth: DS.Layout.formWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DS.ink.ignoresSafeArea())
            .navigationTitle(String(localized: "How \(pillar.title) is scored",
                                    comment: "Pillar page info sheet title: How Sleep is scored"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
        }
        .tint(DS.silver)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// The Balance sheet's "How Balance works" line for this pillar, word for
    /// word, so its translation carries over.
    private var explainer: String {
        switch pillar {
        case .train:
            return String(localized: "Showing up (60%): days trained against your weekly goal; more sessions never beat recovering. Coverage (40%): each muscle in your split, up to 6 effective sets a week for beginners, 10 intermediate, 12 advanced, or 6 on Maintain. Past about 20 sets earns nothing more.")
        case .eat:
            return BalanceSettings.shared.hidesCalories
                ? String(localized: "Protein against 90% of your plan's, and water, from your meal log or the evening check-in. Calories are hidden in your settings, so they don't count. Scores from 4 days.")
                : String(localized: "Protein (45%) against 90% of your plan's, eating against your plan's calories (40%) and water (15%), from your meal log or the evening check-in. Scores from 4 days.")
        case .sleep:
            return String(localized: "Nights long enough (80%), full from 7 h or an hour under your goal, and a steady sleep time (20%). From Apple Health, or your own estimates, which count a little less. Scores from 4 nights.")
        }
    }

    /// Each band with its range and this pillar's ring word: "65–100% On
    /// track", grey "Not tracked".
    private func bands(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            TodayEyebrow(text: String(localized: "What the colors mean", comment: "Pillar page info sheet: the score bands' title"),
                         size: 10.5 * s)
                .accessibilityAddTraits(.isHeader)
            ForEach([PillarBand.good, .warning, .low, .untracked], id: \.self) { band in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle()
                        .fill(PillarPalette.tone(band))
                        .frame(width: 8, height: 8)
                        .alignmentGuide(.firstTextBaseline) { $0.height + 1 }
                        .accessibilityHidden(true)
                    Text(band.rangeLabel)
                        .font(.ui(13.5 * s, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver)
                        .frame(minWidth: 86 * s, alignment: .leading)
                    Text(band == .untracked
                         ? String(localized: "Not enough to score yet", comment: "Pillar page info sheet: what the grey ring means")
                         : PillarPages.words(pillar, band: band))
                        .font(.ui(13.5 * s))
                        .foregroundStyle(PillarPalette.deep(band))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func section(_ title: String, _ text: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.ui(15 * s, .semibold))
                .foregroundStyle(DS.silver)
                .accessibilityAddTraits(.isHeader)
            paragraph(text, scale: s)
        }
    }

    private func paragraph(_ text: String, scale s: CGFloat) -> some View {
        Text(text)
            .font(.ui(14 * s))
            .cssLineHeight(14 * s, 1.45)
            .foregroundStyle(PillarPageInk.body)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Inks and cards

/// The pillar pages' own inks (the designer's notes, 2026-11-28), apart from
/// what a score means (`PillarPalette`): each pillar's icon tint and tile,
/// its meta line, the hue of its cards' shadow, and the pages' greys, light
/// and dark. Water keeps Today's blue wherever it shows.
enum PillarPageInk {
    /// Labels, units, notes, dates, the chart's tabs.
    static let secondary = Color(light: 0x5F636B, dark: 0x9AA0A8)
    /// The insight's and the info sheet's sentences.
    static let body = Color(light: 0x3B3E44, dark: 0xC9CDD3)
    static let chevron = Color(light: 0xA0A4AB, dark: 0x6B7079)
    /// The chart's tab track and range arrows, and the tab that's on.
    static let track = Color(light: 0xEEF0F2, dark: 0x202329)
    static let trackOn = Color(light: 0xFFFFFF, dark: 0x2E3238)
    static let waterTile = Color(light: 0xE8F1FB, dark: 0x14243A)

    private static let sleepIcon = Color(light: 0x5A5FA6, dark: 0xAEB2F2)
    private static let eatIcon = Color(light: 0x9C5D4B, dark: 0xE7A58F)
    private static let trainIcon = Color(light: 0x2E6F6C, dark: 0x7FCBBF)
    private static let sleepTile = Color(light: 0xECEBF8, dark: 0x25263F)
    private static let eatTile = Color(light: 0xFBEDE5, dark: 0x33241F)
    private static let trainTile = Color(light: 0xE4F1EC, dark: 0x1B2E2A)
    /// The meta line on the mist, 5.2:1 and up there.
    private static let sleepMeta = Color(light: 0x545A72, dark: 0xADABD3)
    private static let eatMeta = Color(light: 0x62564F, dark: 0xD3B5AA)
    private static let trainMeta = Color(light: 0x4E5A57, dark: 0xA6C6BD)

    static func icon(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .train: return trainIcon
        case .eat: return eatIcon
        case .sleep: return sleepIcon
        }
    }

    static func tile(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .train: return trainTile
        case .eat: return eatTile
        case .sleep: return sleepTile
        }
    }

    static func meta(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .train: return trainMeta
        case .eat: return eatMeta
        case .sleep: return sleepMeta
        }
    }

    /// The hue of the cards' soft shadow (the light appearance only).
    static func shadow(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .train: return Color(hex: 0x346460)
        case .eat: return Color(hex: 0x966040)
        case .sleep: return Color(hex: 0x4A448C)
        }
    }

    /// An icon's tint: the pillar's, or water's blue.
    static func icon(for symbol: String, _ pillar: BalancePillar) -> Color {
        symbol == "drop.fill" ? TodayTone.water : icon(pillar)
    }

    /// An icon's tile: the pillar's, or water's.
    static func tile(for symbol: String, _ pillar: BalancePillar) -> Color {
        symbol == "drop.fill" ? waterTile : tile(pillar)
    }
}

extension View {
    /// A card on a pillar page: the surface, rounded, with a soft shadow in
    /// the pillar's hue on the light ground and a hairline edge on the dark
    /// one, as Today's cards.
    func pillarPageCard(_ pillar: BalancePillar, radius: CGFloat = 20) -> some View {
        modifier(PillarPageCardGround(pillar: pillar, radius: radius))
    }
}

private struct PillarPageCardGround: ViewModifier {
    let pillar: BalancePillar
    let radius: CGFloat

    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let light = scheme != .dark
        let hue = PillarPageInk.shadow(pillar)
        return content
            .background {
                shape
                    .fill(DS.surface)
                    .shadow(color: hue.opacity(light ? 0.05 : 0), radius: 1, y: 1)
                    .shadow(color: hue.opacity(light ? 0.075 : 0), radius: 10, y: 6)
            }
            .overlay {
                shape.strokeBorder(DS.silver.opacity(light ? 0 : 0.06), lineWidth: 1)
            }
    }
}
