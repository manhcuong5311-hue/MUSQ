//
//  ProgressScorePage.swift
//  GymWorkout
//
//  Behind the Eat · Sleep · Train tile (2026-12-23): the score week by week,
//  its three parts as rings that open their own pages, and what the weight
//  did meanwhile.
//

import SwiftUI

struct ProgressScorePage: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health

    var body: some View {
        let plan = BalanceBuilder.plan(store: store, health: health)
        let input = BalanceBuilder.inputs(store: store, daily: daily, health: health, plan: plan, keyLifts: false)
        ScorePageContent(score: ProgressScore(input: input, withHistory: true),
                         weight: ProgressWeight(store: store, daily: daily, plan: plan, input: input))
    }
}

/// The page itself. It holds the picked week, so a finger moving along the
/// bars doesn't work twelve weeks of scores out again.
private struct ScorePageContent: View {
    let score: ProgressScore
    let weight: ProgressWeight

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(TrainRouter.self) private var router: TrainRouter?
    @State private var picked: Date?
    @State private var showsBalance = false
    /// The iPhone's.
    @State private var width: CGFloat = 390

    var body: some View {
        ProgressPageFrame(title: ProgressNames.score) {
            if score.hasWeeks { ProgressPageNote(text: ProgressWords.weeks(ProgressWeek.weekCount)) }
        } lead: {
            lead(score)
        } details: {
            parts(score)
            if let monthly = weight.monthlySentence(store.unit) { result(weight, monthly) }
            howItWorks
        }
        .balanceSheet(isPresented: $showsBalance)
    }

    // MARK: Lead

    @ViewBuilder
    private func lead(_ score: ProgressScore) -> some View {
        let headline = headline(score)
        if score.hasWeeks {
            ProgressLead(headline: headline) {
                // Without a score (a paused week) a dash keeps the place where
                // a picked bar's number shows.
                ProgressLeadNumber(value: Double(score.number ?? 0), picked: pickedFigure(score)) {
                    score.number == nil ? ProgressFigure("–", small: "") : ProgressFigure(ProgressWords.percent(Int($0.rounded())))
                }
                .accessibilityHidden(score.number == nil)
            } chart: {
                ProgressBarChart(bars: score.bars, top: 100, barWidth: layout.value(16, 20), height: layout.value(138, 190),
                                 picked: $picked, summary: summary(score, headline))
            }
        } else {
            headline.modifier(ProgressLeadInset())
        }
    }

    private func headline(_ score: ProgressScore) -> ProgressHeadline {
        if score.balance.paused {
            guard !daily.isPaused(week: Date()) else { return ProgressHeadline(title: ProgressWords.weekPaused) }
            return ProgressHeadline(title: ProgressWords.paused,
                                    detail: BalanceScore.backSoon)
        }
        guard let number = score.number else { return ProgressHeadline(title: score.status.text) }
        let low = score.balance.scored.min { ($0.score ?? 0) < ($1.score ?? 0) }
        // The part that pulls the number down, when one clearly does.
        let detail = low.flatMap { part -> String? in
            guard let value = part.score, value <= number - 8 else { return nil }
            return String(localized: "Lowest: \(part.pillar.title), \(ProgressWords.percent(value)).",
                          comment: "Progress, Eat · Sleep · Train page: the part with the lowest score, Eat, Sleep or Train as a label, then its score: Lowest: Eat, 66%.")
        }
        return ProgressHeadline(title: score.trend ?? score.status.text, detail: detail)
    }

    private func pickedFigure(_ score: ProgressScore) -> ProgressFigure? {
        guard let picked, let bar = score.bars.first(where: { $0.id == picked }) else { return nil }
        let figure = bar.kind == .empty ? ProgressFigure("–", small: "") : ProgressFigure(ProgressWords.percent(Int(bar.value)))
        return figure.adding(note: bar.isNow ? ProgressWords.last7Days : ProgressDates.week(from: bar.id))
    }

    private func summary(_ score: ProgressScore, _ headline: ProgressHeadline) -> String {
        L10n.labelList([ProgressNames.score, ProgressWords.weeks(ProgressWeek.weekCount), headline.title])
    }

    // MARK: Parts

    private func parts(_ score: ProgressScore) -> some View {
        let lowest = score.balance.scored.min { ($0.score ?? 0, $0.pillar.tieOrder) < ($1.score ?? 0, $1.pillar.tieOrder) }?.pillar
        return HStack(alignment: .top, spacing: 0) {
            ForEach(score.parts, id: \.pillar) { part in
                Button { router?.push(.progress(.pillar(part.pillar))) } label: {
                    PartColumn(part: part, paused: score.balance.paused, waiting: score.isWaiting, isLowest: part.pillar == lowest,
                               isNarrow: width < 350)
                }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight, radius: 18)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .progressCard()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { if !layout.isRegular { width = $0 + 32 } }
    }

    // MARK: How it's calculated

    /// Balance's sheet: the week day by day, each part's rules and sources,
    /// a pause for the week. It opened from Today until 2026-12-24.
    private var howItWorks: some View {
        Button { showsBalance = true } label: {
            ProgressRow(title: String(localized: "How it's calculated"), minHeight: 56) { EmptyView() } end: { EmptyView() }
        }
        .buttonStyle(ProgressPress())
        .progressCard()
        .dsHover(.highlight, radius: 22)
    }

    // MARK: The result

    /// What all of it did for the weight.
    private func result(_ weight: ProgressWeight, _ monthly: String) -> some View {
        Button { router?.push(.progress(.weight)) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: monthly)
                        .font(.ui(15.5, .semibold))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    if let status = weight.monthlyStatus { ProgressStatusLine(status: status, size: 13) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                ProgressTrendLine(points: weight.points(store.unit), look: .row, minimumSpan: store.unit.fromKilograms(2))
                    .frame(width: layout.value(76, 120), height: 34)
                ProgressChevron()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(ProgressPress())
        .progressCard()
        .dsHover(.highlight, radius: 22)
    }
}

/// One part: its ring, its score, its name, how it stands.
private struct PartColumn: View {
    let part: PillarScore
    let paused: Bool
    /// Too few days logged for the whole score: the parts aren't judged yet.
    let waiting: Bool
    let isLowest: Bool

    @Environment(\.dsLayout) private var layout
    /// The page's, for three rings on the narrowest iPhone.
    var isNarrow = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressPartRing(symbol: part.pillar.symbol, score: score, size: layout.value(isNarrow ? 74 : 88, 104), lineWidth: 10,
                             icon: layout.value(25, 29), muted: paused, running: waiting)
            Group {
                if let score, !paused {
                    ProgressFigure(ProgressWords.percent(score)).text(size: 22, small: 14)
                } else {
                    ProgressFigure("–", small: "").text(size: 22, small: 14)
                }
            }
            .padding(.top, 13)
            Text(verbatim: part.pillar.title)
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver)
                .padding(.top, 2)
            ProgressStatusLine(status: status, size: 13)
                .padding(.top, 5)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, 4)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// Nothing trained yet is no score, not a zero.
    private var score: Int? { waiting && part.score == 0 ? nil : part.score }

    private var status: ProgressStatus {
        if paused { return ProgressStatus(text: ProgressWords.paused) }
        guard score != nil else { return ProgressStatus(text: ProgressWords.noScore) }
        // Its number is there, but the week isn't judged yet.
        if waiting { return ProgressStatus(text: ProgressWords.last7Days) }
        guard PillarBand(score: part.score) == .good else {
            return ProgressStatus(mark: .missed, text: String(localized: "Needs work", comment: "Progress, under Eat's, Sleep's or Train's ring: a score under 65; 12 characters at most"))
        }
        return isLowest && (part.score ?? 0) < 80
            ? ProgressStatus(text: String(localized: "Lowest", comment: "Progress, under one of three rings: good, but the lowest of the three"))
            : ProgressStatus(mark: .reached, text: String(localized: "Good", comment: "Progress, under Eat's, Sleep's or Train's ring: a score of 65 or more; 12 characters at most"))
    }
}

extension ProgressScore {
    /// Whether any of the weeks, this one included, has a score to draw.
    var hasWeeks: Bool { weeks.contains { $0.balance.score != nil } || balance.score != nil }
}

extension ProgressWeight {
    /// "Weight down 1 kg a month."
    func monthlySentence(_ unit: WeightUnit) -> String? {
        guard let monthly else { return nil }
        let amount = unit.bodyWeight(abs(monthly))
        let shown = (unit.fromKilograms(abs(monthly)) * 10).rounded() / 10
        if shown == 0 { return String(localized: "Weight about the same", comment: "Progress, Eat · Sleep · Train page: the weight hasn't changed over the last month") }
        return monthly < 0
            ? String(localized: "Weight down \(amount) a month", comment: "Progress, Eat · Sleep · Train page: the last month's change: Weight down 1 kg a month")
            : String(localized: "Weight up \(amount) a month", comment: "Progress, Eat · Sleep · Train page: the last month's change: Weight up 1 kg a month")
    }
}
