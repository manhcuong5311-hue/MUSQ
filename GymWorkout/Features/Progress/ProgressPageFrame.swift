//
//  ProgressPageFrame.swift
//  GymWorkout
//
//  The pages behind the Progress front page, and the frame they share
//  (2026-12-23): one big number, one chart, one sentence, then the details
//  in cards.
//
//  - iPhone: the number and its chart stand on the page's pale green top,
//    the cards under them.
//  - iPad: the number and its chart fill the first card. A window as wide as
//    a landscape iPad's sets the details beside it; a narrower one under it.
//

import SwiftUI

// MARK: - Pages

/// Where the front page's tiles, and the rows on their pages, lead.
enum ProgressPage: Hashable {
    case workouts, strength, muscles, weight, steps, score
    /// The workouts page, open on the weight lifted.
    case lifted
    /// Eat's, Sleep's or Train's own page, the one Today opens.
    case pillar(BalancePillar)
    case allWorkouts, allRecords
}

struct ProgressPageView: View {
    let page: ProgressPage

    @Environment(\.progressDay) private var day
    @Environment(\.askCoach) private var askCoach

    var body: some View {
        Group {
            switch page {
            case .workouts: ProgressWorkoutsPage()
            case .lifted: ProgressWorkoutsPage(showsLifted: true)
            case .strength: ProgressStrengthPage()
            case .muscles: ProgressMusclesPage()
            case .weight: ProgressWeightPage()
            case .steps: ProgressStepsPage()
            case .score: ProgressScorePage()
            case .pillar(let pillar): PillarPageView(pillar: pillar, onAsk: askCoach)
            case .allWorkouts: ProgressAllWorkoutsPage()
            case .allRecords: ProgressAllRecordsPage()
            }
        }
        // The weight page rebuilds itself, under its sheets.
        .id(page == .weight ? nil : day)
    }
}

// MARK: - Frame

extension DSLayout {
    /// An iPad on its side: the week beside its tiles, a page's picture
    /// beside its lists. Upright they stack, on the largest iPad too, or
    /// the tiles are too narrow for their words.
    var isSideBySide: Bool { isWide && containerWidth > containerHeight }
}

struct ProgressPageFrame<Trailing: View, Lead: View, Details: View>: View {
    let title: String
    /// Two for an exercise's name.
    var titleLines = 1
    /// Beside the title: what the numbers cover, the range menu, "+".
    @ViewBuilder let trailing: Trailing
    @ViewBuilder let lead: Lead
    @ViewBuilder let details: Details

    @Environment(\.dsLayout) private var layout

    var body: some View {
        ScrollView(showsIndicators: false) {
            if layout.isRegular {
                // One view in both layouts, so turning the iPad keeps the
                // month and the bar picked.
                let arrangement = layout.isSideBySide ? AnyLayout(HStackLayout(alignment: .top, spacing: 14))
                    : AnyLayout(VStackLayout(spacing: 14))
                arrangement {
                    leadCard.frame(maxWidth: .infinity)
                    VStack(spacing: 14) { details }.frame(maxWidth: .infinity)
                }
                .dsReadable(maxWidth)
                .dsGutter()
                .padding(.top, 6)
                .padding(.bottom, 40)
            } else {
                VStack(spacing: 24) {
                    lead.frame(maxWidth: .infinity, alignment: .leading)
                    VStack(spacing: 10) { details }.padding(.horizontal, 16)
                }
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
        }
        .progressPage(title: title, titleLines: titleLines, maxWidth: maxWidth) { trailing }
    }

    /// Stacked, a column that a page's words and bars stay easy to read in.
    private var maxWidth: CGFloat { layout.isSideBySide ? DS.Layout.dashboardMaxWidth : 720 }

    private var leadCard: some View {
        lead
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            // A line that runs to the edges ends at the card's corners.
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .progressCard()
    }
}

extension View {
    /// A scrolling page under Progress: the ground, the header with its back
    /// button, and the ways back (the edge swipe, ⌘[ and Esc, VoiceOver's
    /// scrub).
    func progressPage<Trailing: View>(title: String, titleLines: Int = 1, maxWidth: CGFloat,
                                      @ViewBuilder trailing: () -> Trailing) -> some View {
        modifier(ProgressPageChrome(title: title, titleLines: titleLines, maxWidth: maxWidth, trailing: trailing()))
    }
}

private struct ProgressPageChrome<Trailing: View>: ViewModifier {
    let title: String
    let titleLines: Int
    let maxWidth: CGFloat
    let trailing: Trailing

    @Environment(\.dsLayout) private var layout
    @Environment(\.dismiss) private var dismiss
    @State private var scrolled = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > 6
            } action: { _, now in
                scrolled = now
            }
            .safeAreaInset(edge: .top, spacing: 0) { header }
            .progressGround()
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden()
            .keepsSwipeBack()
            .restTimerInset()
            .dsBackShortcuts { dismiss() }
            .accessibilityAction(.escape) { dismiss() }
    }

    private var header: some View {
        HStack(spacing: layout.value(12, 14)) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DS.silver)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(layout.isRegular ? DS.surfaceRaised : ProgressTone.glass))
                    .overlay(Circle().strokeBorder(ProgressTone.hairline, lineWidth: 1))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .dsHover(.highlight)
            .accessibilityLabel("Back")

            Text(verbatim: title)
                .font(.ui(layout.value(20, 30), .bold))
                .trackingEm(-0.022, size: layout.value(20, 30))
                .foregroundStyle(DS.silver)
                .lineLimit(titleLines)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            trailing
        }
        .dsReadable(maxWidth)
        .padding(.horizontal, layout.isRegular ? layout.gutter : 14)
        .padding(.top, layout.value(6, 14))
        .padding(.bottom, layout.value(6, 12))
        .background { ProgressTopStrip(shown: scrolled) }
    }
}

/// The ground carried over the top of the screen once the page scrolls, with
/// a short fade under it, so cards never run through the clock or the title.
struct ProgressTopStrip: View {
    let shown: Bool

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let colour = layout.isRegular || DS.isPad ? DS.ink : ProgressTone.mist
        colour
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [colour, colour.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 14)
                    .offset(y: 14)
            }
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: shown)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// "12 weeks", at the end of a header.
struct ProgressPageNote: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.ui(14, .semibold))
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
            .padding(.trailing, 6)
    }
}

// MARK: - Lead

/// The page's number, its chart and what they mean, in that order.
struct ProgressLead<Top: View, Chart: View>: View {
    /// The chart runs to both edges: a line, not bars.
    var bleeds = false
    /// Between the number and the chart; negative lets a rising line start
    /// beside the number.
    var gap: CGFloat = 16
    let headline: ProgressHeadline
    @ViewBuilder let top: Top
    @ViewBuilder let chart: Chart

    @Environment(\.dsLayout) private var layout

    var body: some View {
        // On iPad the card's own padding holds everything but the line.
        let inset: CGFloat = layout.isRegular ? 0 : 20
        VStack(alignment: .leading, spacing: 0) {
            top.padding(.horizontal, inset)
            chart
                .padding(.horizontal, bleeds ? (layout.isRegular ? -24 : 0) : inset)
                .padding(.top, gap)
            headline
                .padding(.horizontal, inset)
                .padding(.top, bleeds ? 14 : 20)
        }
    }
}

/// The page's number. While a bar is tapped, that bar's number and day stand
/// in its place.
struct ProgressLeadNumber: View {
    let value: Double
    var from: Double = 0
    /// Read by VoiceOver; the figure's own words when nil.
    var spoken: String? = nil
    var picked: ProgressFigure? = nil
    let figure: (Double) -> ProgressFigure

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let size: CGFloat = layout.value(66, 72), small: CGFloat = layout.value(26, 28)
        // Not an overlay: "77%" is narrower than a week's number and its dates.
        ZStack(alignment: .leading) {
            ProgressCount(value: value, from: from, size: size, small: small, spoken: spoken, figure: figure)
                .opacity(picked == nil ? 1 : 0)
            if let picked {
                picked.text(size: size, small: small)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
    }
}

/// What the chart means: one sentence, and one quieter line under it.
struct ProgressHeadline: View {
    /// A sign and a few words over the sentence ("Train more" over "Abs").
    var status: ProgressStatus? = nil
    let title: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 5) {
                if let status { ProgressStatusLine(status: status, size: 15) }
                Text(verbatim: title)
                    .font(.ui(27, .bold))
                    .trackingEm(-0.024, size: 27)
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let detail {
                Text(verbatim: detail)
                    .font(.ui(16))
                    .cssLineHeight(16, 1.32)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Cards

/// Two small cards side by side, as tall as each other.
struct ProgressPair<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dsLayout) private var layout

    var body: some View {
        HStack(alignment: .top, spacing: layout.value(10, 14)) { content }
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One fact under a chart: what it is, its number, how it stands.
struct ProgressFactCard: View {
    let title: String
    let figure: ProgressFigure
    var status: ProgressStatus? = nil
    /// Opens a page: a chevron says so.
    var opens = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(verbatim: title)
                    .font(.ui(14, .semibold))
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                if opens { ProgressChevron() }
            }
            figure.text(size: 27, small: 15)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 8)
            if let status {
                ProgressStatusLine(status: status, size: 13).padding(.top, 6)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .progressCard()
        .accessibilityElement(children: .combine)
    }
}

/// One line of a card: a name, a quieter line under it, and what's at its
/// end.
struct ProgressRow<Icon: View, End: View>: View {
    let title: String
    var detail: String? = nil
    var opens = true
    var minHeight: CGFloat = 62
    @ViewBuilder let icon: Icon
    @ViewBuilder let end: End

    var body: some View {
        HStack(spacing: 14) {
            icon
            VStack(alignment: .leading, spacing: 2.5) {
                Text(verbatim: title)
                    .font(.ui(15.5, .semibold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail {
                    Text(verbatim: detail)
                        .font(.ui(13))
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            end
            if opens { ProgressChevron() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Between two rows of a card.
struct ProgressRule: View {
    var inset: CGFloat = 16

    var body: some View {
        Rectangle()
            .fill(ProgressTone.hairline)
            .frame(height: 1)
            .padding(.horizontal, inset)
            .accessibilityHidden(true)
    }
}

/// A card's own title, over its rows.
struct ProgressCardTitle: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.ui(17, .semibold))
            .trackingEm(-0.012, size: 17)
            .foregroundStyle(DS.silver)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// One small line that says how a number is worked out.
struct ProgressNote: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.ui(13))
            .cssLineHeight(13, 1.4)
            .foregroundStyle(ProgressTone.text3)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Buttons whose whole card is the target: it dims while pressed.
struct ProgressPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
