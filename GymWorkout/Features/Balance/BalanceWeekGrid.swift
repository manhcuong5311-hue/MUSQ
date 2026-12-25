//
//  BalanceWeekGrid.swift
//  GymWorkout
//
//  The last 7 days on "How your score works" (2026-12-24): a row each for
//  Eat, Sleep and Train, a circle a day. Green with a tick, done; half an
//  orange ring, part-way; orange with "!", not done; a grey dash, a planned
//  rest day; dashed, nothing known.
//

import SwiftUI
import UIKit

struct BalanceWeekGrid: View {
    let balance: Balance

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Inside the card; an iPhone 390 pt wide until it's measured.
    @State private var width: CGFloat = 330

    var body: some View {
        let calendar = Calendar.current
        let days = BalanceScore.dayStarts(balance.window, calendar)
        let today = calendar.startOfDay(for: Date())
        // In accessibility sizes the names stand over the circles.
        let isStacked = typeSize.isAccessibilitySize
        let names = isStacked ? 0 : nameWidth
        let dot = min(layout.value(32, 40), (width - names) / CGFloat(max(days.count, 1)) - 3)
        VStack(alignment: .leading, spacing: isStacked ? 18 : 13) {
            HStack(spacing: 0) {
                if !isStacked { Color.clear.frame(width: names, height: 1) }
                ForEach(days, id: \.self) { day in
                    Text(verbatim: calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: day) - 1])
                        .goalFont(layout.value(12, 13.5), day == today ? .bold : .medium)
                        .foregroundStyle(day == today ? DS.silver : ProgressTone.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            ForEach(balance.inOrder, id: \.pillar) { part in
                let row = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 9)) : AnyLayout(HStackLayout(spacing: 0))
                row {
                    name(part.pillar)
                        .padding(.trailing, isStacked ? 0 : Self.nameGap)
                        .frame(width: isStacked ? nil : names, alignment: .leading)
                    HStack(spacing: 0) {
                        ForEach(days.indices, id: \.self) { index in
                            BalanceMarkDot(mark: Self.mark(part, index), size: max(dot, 12))
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(part, days: days))
            }

            legend
                .padding(.top, 4)
                .accessibilityHidden(true)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .padding(.horizontal, layout.value(14, 20))
        .padding(.vertical, layout.value(16, 20))
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
    }

    private static func mark(_ part: PillarScore, _ index: Int) -> BalanceMark {
        index < part.marks.count ? part.marks[index] : .noData
    }

    // MARK: Names

    /// Between the longest name and the first circle.
    private static let nameGap: CGFloat = 7

    private var iconSize: CGFloat { layout.value(17, 20) * min(typeSize.goalScale, 1.3) }

    private func name(_ pillar: BalancePillar) -> some View {
        HStack(spacing: 7) {
            StyledSymbol(name: pillar.symbol, size: iconSize)
            Text(verbatim: pillar.title)
                .goalFont(layout.value(15, 17), .semibold)
                .trackingEm(-0.012, size: 15)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .foregroundStyle(DS.silver)
    }

    /// As wide as the longest of the three names with its icon, leaving the
    /// circles most of the card. Past that a long one ("Allenamento",
    /// "S'entraîner") is set a little smaller, never cut short.
    private var nameWidth: CGFloat {
        let font = UIFont.systemFont(ofSize: layout.value(15, 17) * typeSize.goalScale, weight: .semibold)
        let longest = balance.inOrder.map { ($0.pillar.title as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let rest = iconSize * 1.25 + 7 + Self.nameGap + 1
        let most = max(width * 0.36, rest + longest * 0.7)
        return max(layout.value(66, 92), min(rest + longest.rounded(.up), most))
    }

    // MARK: Legend

    /// Only the marks on the grid.
    @ViewBuilder
    private var legend: some View {
        let shown = Set(balance.inOrder.flatMap(\.marks))
        let marks = [BalanceMark.full, .half, .empty, .rest, .noData].filter(shown.contains)
        ViewThatFits(in: .horizontal) {
            // Four and more run from edge to edge.
            HStack(spacing: marks.count > 3 ? 0 : 18) {
                ForEach(marks.indices, id: \.self) { index in
                    if index > 0, marks.count > 3 { Spacer(minLength: 10) }
                    legendItem(marks[index])
                }
            }
            FlowLayout(spacing: 12) {
                ForEach(marks, id: \.self) { legendItem($0) }
            }
        }
    }

    private func legendItem(_ mark: BalanceMark) -> some View {
        HStack(spacing: 6) {
            BalanceMarkDot(mark: mark, size: 15 * min(typeSize.goalScale, 1.3))
            Text(verbatim: Self.word(mark))
                .goalFont(layout.value(12, 13.5))
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private static func word(_ mark: BalanceMark) -> String {
        switch mark {
        // Own keys for Done and Not done: alone they are the Done button and
        // a workout not done, which read wrong on the Eat and Sleep rows.
        case .full: return String(localized: "balance.grid.done", defaultValue: "Done",
                                  comment: "Balance habit grid: a day the habit was done (Train, Eat or Sleep)")
        case .half: return String(localized: "Partly", comment: "Balance habit grid: a day part-way")
        case .empty: return String(localized: "balance.grid.notDone", defaultValue: "Not done",
                                   comment: "Balance habit grid: a day the habit wasn't done (Train, Eat or Sleep)")
        case .rest: return String(localized: "Rest day", comment: "Balance habit grid: a planned rest day")
        case .noData: return String(localized: "No data", comment: "Balance habit grid")
        }
    }

    // MARK: VoiceOver

    /// "Train: Monday done, Tuesday rest day, …"
    private func spoken(_ part: PillarScore, days: [Date]) -> String {
        let items = days.enumerated().map { index, day in
            Self.spokenDay(day.formatted(.dateTime.weekday(.wide)), Self.mark(part, index))
        }
        return String(localized: "\(part.pillar.title): \(L10n.labelList(items))",
                      comment: "VoiceOver, Balance habit grid: Train, Eat or Sleep, then each day and how it went: Train: Monday done, Tuesday rest day")
    }

    /// "Monday done": a key per mark with the weekday in it, so each
    /// language orders the two and writes the word in its own case.
    private static func spokenDay(_ weekday: String, _ mark: BalanceMark) -> String {
        switch mark {
        case .full: return String(localized: "balance.grid.spoken.done", defaultValue: "\(weekday) done",
                                  comment: "VoiceOver, Balance habit grid: a weekday the habit was done (Train, Eat or Sleep), e.g. Monday done")
        case .half: return String(localized: "balance.grid.spoken.partly", defaultValue: "\(weekday) partly",
                                  comment: "VoiceOver, Balance habit grid: a weekday part-way, e.g. Monday partly")
        case .empty: return String(localized: "balance.grid.spoken.notDone", defaultValue: "\(weekday) not done",
                                   comment: "VoiceOver, Balance habit grid: a weekday the habit wasn't done (Train, Eat or Sleep), e.g. Monday not done")
        case .rest: return String(localized: "balance.grid.spoken.rest", defaultValue: "\(weekday) rest day",
                                  comment: "VoiceOver, Balance habit grid: a planned rest day, e.g. Sunday rest day")
        case .noData: return String(localized: "balance.grid.spoken.noData", defaultValue: "\(weekday) no data",
                                    comment: "VoiceOver, Balance habit grid: a day with nothing to score, e.g. Monday no data")
        }
    }
}

/// One day of one part.
private struct BalanceMarkDot: View {
    let mark: BalanceMark
    let size: CGFloat

    var body: some View {
        Group {
            switch mark {
            case .full:
                disc(.enough, "checkmark")
            case .half:
                TodayRing(progress: 0.5, size: size, lineWidth: max(size * 0.115, 2))
            case .empty:
                disc(.short, "exclamationmark")
            case .rest:
                Circle().fill(ProgressTone.track)
                    .overlay {
                        Capsule().fill(ProgressTone.running)
                            .frame(width: size * 0.3, height: max(size * 0.08, 1.5))
                    }
            case .noData:
                Circle()
                    .strokeBorder(ProgressTone.faint, style: StrokeStyle(lineWidth: size > 20 ? 1.6 : 1.3, dash: [3, 3.6]))
            }
        }
        .frame(width: size, height: size)
    }

    private func disc(_ tone: GoalTone, _ symbol: String) -> some View {
        Circle()
            .fill(LinearGradient(colors: tone.ends, startPoint: .top, endPoint: .bottom))
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(.white)
            }
    }
}
