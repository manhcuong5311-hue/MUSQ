//
//  ProgressWeightPage.swift
//  GymWorkout
//
//  Behind the Weight tile (2026-12-23): the 7-day average over 90 days with
//  the goal as a dotted line, the month's change against the plan, the
//  week's water, and every weigh-in. "+" logs one.
//

import SwiftUI

struct ProgressWeightPage: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(\.dsLayout) private var layout
    @Environment(TrainRouter.self) private var router: TrainRouter?
    @Environment(\.progressDay) private var day
    @State private var logsWeight = false
    @State private var showsWeighIns = false

    var body: some View {
        let plan = BalanceBuilder.plan(store: store, health: health)
        let input = BalanceBuilder.inputs(store: store, daily: daily, health: health, plan: plan, keyLifts: false)
        let weight = ProgressWeight(store: store, daily: daily, plan: plan, input: input)
        ProgressPageFrame(title: ProgressNames.weight) {
            if weight.state != .none {
                HStack(spacing: 4) {
                    ProgressPageNote(text: String(localized: "90 days", comment: "Progress, weight page, beside the title: the time the line covers"))
                    ProgressPlusButton(label: String(localized: "Log weight")) { logsWeight = true }
                }
            }
        } lead: {
            VStack(alignment: .leading, spacing: 20) {
                lead(weight)
                if weight.state == .none {
                    ProgressMainButton(title: String(localized: "Log weight")) { logsWeight = true }
                        .modifier(ProgressLeadInset())
                }
            }
        } details: {
            facts(weight, waterCounts: input.waterCounts)
            if !daily.weights.isEmpty { weighIns }
            ProgressGoalCard()
        }
        // Under the sheets, as on the front page.
        .id(day)
        .sheet(isPresented: $logsWeight) {
            WeightLogSheet(unit: store.unit, startKg: daily.latestWeight?.kg ?? store.profile?.weightKg ?? 70) { kg in
                daily.logWeight(kg)
                store.followWeighIns(of: daily)
            }
        }
        .sheet(isPresented: $showsWeighIns) {
            WeightHistorySheet(unit: store.unit) { store.followWeighIns(of: daily) }
                .environment(daily)
        }
    }

    // MARK: Lead

    private func lead(_ weight: ProgressWeight) -> some View {
        let unit = store.unit
        return ProgressLead(bleeds: true, gap: 6,
                            headline: ProgressHeadline(title: weight.headline, detail: weight.detail(unit))) {
            if let kg = weight.kg {
                let note = weight.average != nil ? String(localized: "7-day average", comment: "Under the weight trend")
                    : weight.state == .none ? weight.status.text
                    : String(localized: "Last weigh-in")
                ProgressLeadNumber(value: kg, from: weight.line.first?.kg ?? kg, spoken: "\(unit.bodyWeight(kg)), \(note)") {
                    ProgressFigure(unit.bodyWeight($0)).adding(note: note)
                }
            }
        } chart: {
            ProgressTrendLine(points: points(weight), goal: weight.chartGoal.map(unit.fromKilograms),
                              goalText: weight.chartGoal.map { String(localized: "Goal \(unit.bodyWeight($0))") },
                              look: .page, minimumSpan: unit.fromKilograms(2), draws: true)
                .frame(height: layout.value(190, 250))
        }
    }

    /// Before a weigh-in, the weight from the profile as the line's first
    /// dot.
    private func points(_ weight: ProgressWeight) -> [ProgressTrendLine.Point] {
        let points = weight.points(store.unit)
        guard points.isEmpty, let kg = weight.kg else { return points }
        return [ProgressTrendLine.Point(x: 0.5, y: store.unit.fromKilograms(kg))]
    }

    // MARK: Facts

    @ViewBuilder
    private func facts(_ weight: ProgressWeight, waterCounts: Bool) -> some View {
        let monthly = weight.monthlyText(store.unit)
        // To the nearest 100 ml: "1.7 L".
        let litres = (daily.averageWater(days: 7) + 50) / 100 * 100
        if monthly != nil || waterCounts || litres > 0 {
            ProgressPair {
                if let monthly {
                    ProgressFactCard(title: String(localized: "Per month", comment: "Progress, weight page: a small card's title over the last 30 days' change: −1 kg"),
                                     figure: ProgressFigure(monthly), status: weight.monthlyStatus)
                }
                if waterCounts {
                    water(litres)
                } else if litres > 0 {
                    // A heart or kidney condition: no target to drink to,
                    // only what was logged.
                    ProgressFactCard(title: Self.waterTitle, figure: ProgressFigure(DailyStore.litres(litres)),
                                     status: ProgressStatus(text: ProgressWords.last7Days))
                }
            }
        }
    }

    /// The week's average, and the way to Eat's page, where water is scored.
    private func water(_ average: Int) -> some View {
        let target = daily.waterTarget
        return Button { router?.push(.progress(.pillar(.eat))) } label: {
            ProgressFactCard(title: Self.waterTitle,
                             figure: average > 0 ? ProgressFigure(DailyStore.litres(average)) : ProgressFigure("–", small: ""),
                             status: average >= target && average > 0
                                 ? ProgressStatus(mark: .reached, text: ProgressWords.goalReached)
                                 : ProgressStatus(text: String(localized: "Goal \(DailyStore.litres(target))")),
                             opens: true)
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 22)
    }

    private static var waterTitle: String {
        String(localized: "Water per day", comment: "Progress, weight page: a small card's title over the week's average water: 1.7 L")
    }

    private var weighIns: some View {
        Button { showsWeighIns = true } label: {
            ProgressRow(title: String(localized: "All weigh-ins", comment: "Progress, weight page: the row that lists every weigh-in"), minHeight: 56) {
                EmptyView()
            } end: {
                ProgressRowNumber(text: daily.weights.count.formatted())
            }
        }
        .buttonStyle(ProgressPress())
        .progressCard()
        .dsHover(.highlight, radius: 22)
    }
}

extension WorkoutStore {
    /// The plan's weight follows the 7-day average: after a weigh-in is
    /// logged or deleted, and as the window moves on to a new day. With no
    /// weigh-in this week it stays as it was.
    func followWeighIns(of daily: DailyStore) {
        guard let trend = daily.trendWeight(), let profile else { return }
        // To the tenth it's shown with, in the user's unit: 160 lb is then
        // the same number as a goal of 160 lb, and the plan sees it reached.
        let average = unit.toKilograms((unit.fromKilograms(trend) * 10).rounded() / 10)
        if profile.weightKg != average { self.profile?.weightKg = average }
    }
}
