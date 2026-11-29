//
//  TodayPillarRings.swift
//  GymWorkout
//
//  Today's Overview card (owner-approved 2026-11-28, "A · 3 vòng ngang"):
//  Train, Eat and Sleep as three rings side by side, each that pillar's
//  rolling 7-day score from Balance (`PillarScore.score`, 0-100), the number
//  counting up and the arc in its band's colour — green from 65, orange from
//  45, red under it, grey with no score (`PillarRing`). Under them one plain
//  line about the weakest pillar (`PillarPages.todayCoachLine`). A tap on a
//  ring, or on the line, opens that pillar's page; the header's "7 days ›"
//  still opens the Balance sheet.
//  - Each ring stands on its pillar's scene (owner's pick "B · Ba ô cảnh",
//    2026-11-29, over a morning-to-night strip and a plain mist): the same
//    art as the page it opens, in a rounded tile, the ring on a white disc
//    like the page's, the name on the scene's fog. As the card scrolls into
//    view the three count up one after another, Train, Eat, Sleep.
//  - The page a tile opens zooms out of the tile and back into it on Back
//    (2026-11-29, `MotionKit`); so does the page the coach line opens, out
//    of that pillar's tile just above it.
//
//  - It is Balance's Rings look (Settings › Balance), the default for anyone
//    who never picked one; `TodayCoachLayout` draws it in place of
//    `BalanceCard`, which keeps the bars, the triangle and the ring.
//  - Unlike the triangle and the ring it needs nothing scored: a pillar
//    with no score keeps its grey ring and says why under its name ("Not
//    tracked", "1 of 4 nights", "Paused this week"), never a 0.
//  - One number a ring and no Balance number beside them: the pages carry
//    the detail, and the sheet keeps Balance itself.
//  - No chips under the line (owner, 2026-11-29): a review round had added
//    Balance's one-tap buttons there (the eating check-in, "Log sleep",
//    the lever's button), and the owner took them out. Eating is logged
//    from the Food card's breakfast, lunch and dinner tiles and its snacks;
//    the rest from the dock and the pillar pages.
//  - A paused week's line says so, and opens the Balance sheet (Resume).
//

import SwiftUI
import UIKit

struct TodayPillarRings: View {
    let balance: Balance
    /// The line under the rings: its lead in bold, then the rest; nil hides
    /// the row (nothing scored and nothing to invite).
    let line: PillarCoachLine?
    let onOpenPillar: (BalancePillar) -> Void
    let onOpenBalance: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.colorScheme) private var scheme
    /// The rings' row, measured, so three rings that don't fit side by side
    /// (a 320 pt Display Zoom phone) shrink together instead of touching.
    @State private var rowWidth: CGFloat = 0

    /// The coach line as one plain sentence (`PillarPages.todayCoach`).
    init(balance: Balance, coach: (pillar: BalancePillar, text: String)?,
         onOpenPillar: @escaping (BalancePillar) -> Void, onOpenBalance: @escaping () -> Void) {
        self.init(balance: balance,
                  coachLine: coach.map { PillarCoachLine(pillar: $0.pillar, lead: "", rest: $0.text) },
                  onOpenPillar: onOpenPillar, onOpenBalance: onOpenBalance)
    }

    /// The coach line with its lead in bold, as approved
    /// (`PillarPages.todayCoachLine`): "**Sleep is holding you back.** 2
    /// short nights in a row: go easy today, lights out by 21:30."
    init(balance: Balance, coachLine: PillarCoachLine?,
         onOpenPillar: @escaping (BalancePillar) -> Void, onOpenBalance: @escaping () -> Void) {
        self.balance = balance
        self.line = coachLine
        self.onOpenPillar = onOpenPillar
        self.onOpenBalance = onOpenBalance
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            tiles
                .padding(.top, layout.value(10, 12))
            if let line {
                coachRow(line)
                    .padding(.top, 14)
            }
        }
        .padding(layout.value(16, 18))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(DS.surface)
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 12, y: 4))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }

    // MARK: Header

    /// "Overview" and "7 days ›": the whole row opens the Balance sheet.
    private var header: some View {
        Button(action: onOpenBalance) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Overview", comment: "Today: the card with the Train, Eat and Sleep rings (Vietnamese Tổng quan)")
                    .font(.ui(17, .bold))
                    .tracking(-0.2)
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                Spacer(minLength: 8)
                TodayEyebrow(text: meta)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.45))
            }
            .frame(minHeight: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "Overview, \(meta)", comment: "Today, Overview card header, VoiceOver: Overview, 7 days"))
        .accessibilityHint(String(localized: "Opens what's behind your Balance", comment: "Balance card, VoiceOver hint"))
        .accessibilityAddTraits(.isHeader)
    }

    /// "7 days" (the eyebrow capitalises it), or "Paused" while this week
    /// is left out, as Balance's card says.
    private var meta: String {
        balance.paused
            ? String(localized: "Paused", comment: "Balance: the week is left out")
            : String(localized: "7 days", comment: "Today, Overview card: the rings score the last 7 days; a tap opens the Balance sheet")
    }

    // MARK: Scene tiles

    /// `PillarRing`'s tile size, 88 pt.
    private static let ringSize: CGFloat = 88
    private static let tileSpacing: CGFloat = 8
    private static let tileHeight: CGFloat = 170
    /// The ring's top inside its tile: its centre about 41% down, where the
    /// mockup has it, the scene's hills and lake behind its lower half.
    private static let ringTop: CGFloat = 26
    /// Between the counts' starts, Train, then Eat, then Sleep.
    private static let stagger: Double = 0.14

    /// 1 wherever a ring fits its tile with a little room each side (every
    /// phone at standard zoom, 375 pt and up, and iPad); under it only on a
    /// narrower row, so the three shrink together.
    private var ringScale: CGFloat {
        guard rowWidth > 0 else { return 1 }
        let tile = (rowWidth - 2 * Self.tileSpacing) / 3
        return min(1, max(0.6, (tile - 8) / Self.ringSize))
    }

    /// Train, Eat and Sleep, each in an equal tile.
    private var tiles: some View {
        HStack(spacing: Self.tileSpacing) {
            ForEach(Array(balance.pillars.enumerated()), id: \.element.pillar) { order, score in
                tile(score, order: order)
            }
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rowWidth = $0 }
    }

    /// One pillar: its scene, the ring on its disc, the name (and, with no
    /// score, why) on the scene's fog at the foot. Opens the pillar's page.
    private func tile(_ score: PillarScore, order: Int) -> some View {
        let band = PillarBand(score: score.score)
        let scale = ringScale
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        // The pillar's page opens out of its scene and shrinks back into
        // it when a tap here opened it (2026-11-29, `MotionKit`).
        return ZoomButton(id: score.pillar, cornerRadius: 18) { onOpenPillar(score.pillar) } label: {
            ZStack(alignment: .top) {
                PillarTileArt(pillar: score.pillar)
                // The scene's fog thickening into the card, the name's ground.
                LinearGradient(colors: [DS.surface.opacity(0), DS.surface.opacity(0.9)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 66)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                PillarRing(score: score.score, band: band, word: nil, size: .tile,
                           track: Color.white.opacity(scheme == .dark ? 0.16 : 0.55),
                           delay: Double(order) * Self.stagger)
                    .scaleEffect(scale)
                    .frame(width: Self.ringSize * scale, height: Self.ringSize * scale)
                    .padding(.top, Self.ringTop * scale)
                VStack(spacing: 1) {
                    Text(score.pillar.title)
                        .font(.ui(14, .bold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if let note = note(score) {
                        Text(note)
                            .font(.ui(11))
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 11)
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.tileHeight)
            .clipShape(shape)
            .overlay(shape.strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.05), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken(score, band: band))
        .accessibilityHint(String(localized: "Opens this pillar's page", comment: "Today, Overview card, VoiceOver hint on a ring"))
    }

    /// Under a ring with no score, why: "Not tracked", "1 of 4 nights",
    /// "Paused this week", "Off in Settings". Nil under a scored ring, whose
    /// number says it all.
    private func note(_ score: PillarScore) -> String? {
        score.isScored ? nil : BalanceKit.caption(score, paused: balance.paused)
    }

    /// VoiceOver for a ring: "Sleep, 64 of 100, A bit short", or "Sleep.
    /// Not tracked".
    private func spoken(_ score: PillarScore, band: PillarBand) -> String {
        guard let value = score.score else {
            return [score.pillar.title, BalanceKit.caption(score, paused: balance.paused)].joined(separator: ". ")
        }
        let word = PillarPages.word(score.pillar, band: band)
        return String(localized: "\(score.pillar.title), \(value) of 100, \(word)",
                      comment: "Today, Overview card, VoiceOver: a pillar's ring: Sleep, 64 of 100, A bit short")
    }

    // MARK: Coach line

    /// The soft row under the rings: the pillar's symbol in its band's
    /// colour, the line, a chevron. Opens that pillar's page.
    private func coachRow(_ line: PillarCoachLine) -> some View {
        // A paused week's line is about the week: grey, and it opens the
        // Balance sheet, where Resume is.
        let band = line.opensBalance ? PillarBand.untracked : PillarBand(score: balance.pillar(line.pillar).score)
        return Button { line.opensBalance ? onOpenBalance() : onOpenPillar(line.pillar) } label: {
            HStack(alignment: .top, spacing: 10) {
                StyledSymbol(name: line.opensBalance ? "pause.circle.fill" : line.pillar.symbol, size: 15, weight: .bold)
                    .foregroundStyle(PillarPalette.tone(band))
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                Text(Self.coachText(line))
                    .font(.ui(14))
                    .cssLineHeight(14, 1.4)
                    .foregroundStyle(DS.silver)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.35))
                    .frame(height: 20)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.silver.opacity(scheme == .dark ? 0.06 : 0.04)))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(line.text.trimmingCharacters(in: .whitespaces))
        .accessibilityHint(line.opensBalance
            ? String(localized: "Opens what's behind your Balance", comment: "Balance card, VoiceOver hint")
            : String(localized: "Opens the \(line.pillar.title) page",
                     comment: "Today, Overview card, VoiceOver hint on the coach line: Opens the Sleep page"))
    }

    /// The lead in bold, then the rest, as one paragraph; with no lead (the
    /// plain-sentence form) the sentence alone.
    private static func coachText(_ line: PillarCoachLine) -> AttributedString {
        guard !line.lead.isEmpty else { return AttributedString(line.rest) }
        var lead = AttributedString(line.lead)
        lead.inlinePresentationIntent = .stronglyEmphasized
        return lead + AttributedString(" " + line.rest)
    }
}

// MARK: - Scene

/// A pillar's scene behind its tile, the art its page opens on
/// (`PillarPalette.artName`, light and dark): scaled to fill a little taller
/// than the tile (or its width, on a wide iPad tile) and set 58% of the way
/// down, so the hills and the lake sit behind the ring's lower half and the
/// sky above it. The sky's top colour backs any edge the art leaves.
private struct PillarTileArt: View {
    let pillar: BalancePillar

    /// The art's own proportions (1320 × 1259 px at 3×).
    private static let ratio: CGFloat = 1320 / 1259

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let height = max(size.width / Self.ratio, size.height * 1.12)
            Image(PillarPalette.artName(pillar))
                .resizable()
                .interpolation(.high)
                .frame(width: height * Self.ratio, height: height)
                .position(x: size.width / 2, y: (size.height - height) * 0.58 + height / 2)
        }
        .background(PillarPalette.sky(pillar))
        .accessibilityHidden(true)
    }
}

// MARK: - Screenshots

#if DEBUG
/// `-pillar.demo sleep|eat|train` (2026-11-29): Today opens with that
/// pillar's page pushed, once a launch, for screenshots on a simulator
/// nobody taps. RootView turns to Today; TodayView pushes the page.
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

extension TodayPillarRings {
    /// A week for the preview, each pillar scored or, with nil, 1 of 4
    /// nights in.
    static func previewBalance(train: Int?, eat: Int?, sleep: Int?) -> Balance {
        let now = Date()
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: now)) ?? now
        func score(_ pillar: BalancePillar, _ value: Int?) -> PillarScore {
            PillarScore(pillar: pillar, score: value,
                        status: value == nil ? .needsMore(have: 1, need: 4) : .scored,
                        summary: value == nil ? "1 of 4 nights" : "",
                        parts: [], marks: [])
        }
        return Balance(window: DateInterval(start: start, end: now),
                       train: score(.train, train), eat: score(.eat, eat), sleep: score(.sleep, sleep),
                       score: nil, lever: nil, action: nil, notes: [], result: nil, paused: false)
    }
}

#Preview("Overview card") {
    ScrollView {
        VStack(spacing: 16) {
            TodayPillarRings(balance: TodayPillarRings.previewBalance(train: 78, eat: 56, sleep: 35),
                             coachLine: PillarCoachLine(pillar: .sleep, lead: "Sleep is holding you back.",
                                                        rest: "2 short nights in a row: go easy today, lights out by 21:30."),
                             onOpenPillar: { _ in }, onOpenBalance: {})
            TodayPillarRings(balance: TodayPillarRings.previewBalance(train: 90, eat: 72, sleep: nil),
                             coach: (pillar: .sleep, text: "Sleep: 1 of 4 nights. Log each night to see your score."),
                             onOpenPillar: { _ in }, onOpenBalance: {})
        }
        .padding(20)
    }
    .background(DS.ink)
}
#endif
