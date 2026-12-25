//
//  ProgressSleepCards.swift
//  GymWorkout
//
//  Two cards on the Sleep page (2026-12-23), where the Progress tab's Sleep
//  tile leads: how long the nights are, against the length that earns full
//  credit, and last night's stages.
//

import SwiftUI

/// "7 h 19 a night" over the nights themselves, seven or thirty of them.
struct SleepNightsCard: View {
    let input: BalanceInputs

    @Environment(AppleHealth.self) private var health
    /// The last range picked, here and on the Steps page.
    @AppStorage("progress.healthRange") private var range: HealthTrendRange = .week

    /// Whether the last 30 days hold a night: else there's nothing to chart.
    static func hasNights(_ input: BalanceInputs, health: AppleHealth) -> Bool {
        ProgressSleep(input: input, health: health, score: BalanceScore.current(input).sleep).hasRecent
    }

    var body: some View {
        NightsChart(sleep: ProgressSleep(input: input, health: health, score: BalanceScore.current(input).sleep, range: range),
                    range: $range)
    }
}

/// The card itself. It holds the picked night, so a finger moving along the
/// bars doesn't work the nights out again.
private struct NightsChart: View {
    let sleep: ProgressSleep
    @Binding var range: HealthTrendRange

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picked: Date?

    var body: some View {
        let s = min(typeSize.goalScale, 1.3)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                figure.text(size: 28 * s, small: 16 * s)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                ProgressRangePicker(range: $range, onCard: true)
            }
            ProgressBarChart(bars: sleep.bars, goal: sleep.isJudged ? Double(sleep.full) : nil,
                             barWidth: range == .week ? 20 : 6.5, height: 84, picked: $picked, summary: summary)
        }
        .padding(16)
        .pillarPageCard(.sleep)
        .onChange(of: range) { picked = nil }
    }

    private var figure: ProgressFigure {
        if let picked, let bar = sleep.bars.first(where: { $0.id == picked }) {
            let length = bar.value > 0 ? ProgressFigure(HealthFormat.sleep(minutes: Int(bar.value))) : ProgressFigure("–", small: "")
            return length.adding(note: ProgressDates.day(bar.id))
        }
        guard let average = sleep.average else { return ProgressFigure("–", small: "") }
        return ProgressFigure(String(localized: "\(HealthFormat.sleep(minutes: average)) a night", comment: "Sleep page: the average night, 7 h 19 a night"))
    }

    private var summary: String {
        guard let average = sleep.average else { return ProgressWords.noData }
        return String(localized: "Sleep over the last \(range.days) days: \(HealthFormat.sleepSpoken(minutes: average)) a night on average.",
                      comment: "VoiceOver, Progress sleep card")
    }
}

/// Last night as one bar split by stage, each stage's time under it.
struct SleepStagesCard: View {
    let night: AppleHealth.SleepNight

    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Stage: Identifiable {
        let id: Int
        let title: String
        let minutes: Int
        let colour: Color
    }

    private var stages: [Stage] {
        [Stage(id: 0, title: String(localized: "Deep", comment: "Sleep stage"), minutes: night.deepMinutes, colour: ProgressTone.deepSleep),
         // Its own key: "Core" alone is the muscle group.
         Stage(id: 1, title: String(localized: "health.sleepStage.core", defaultValue: "Core",
                                    comment: "Sleep stage, Apple Health's Core sleep (not the core muscles)"),
               minutes: night.coreMinutes, colour: ProgressTone.coreSleep),
         Stage(id: 2, title: String(localized: "REM", comment: "Sleep stage"), minutes: night.remMinutes, colour: ProgressTone.remSleep)]
            .filter { $0.minutes > 0 }
    }

    var body: some View {
        let s = min(typeSize.goalScale, 1.3)
        let stages = stages
        let list = L10n.labelList(stages.map { "\($0.title) \(HealthFormat.sleepSpoken(minutes: $0.minutes))" })
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                Text("Last night", comment: "Sleep page card label")
                Spacer(minLength: 8)
                Text(verbatim: HealthFormat.sleep(minutes: night.asleepMinutes))
            }
            .font(.ui(17 * s, .semibold))
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            bar(stages)
            HStack(alignment: .top, spacing: 8) {
                ForEach(stages) { stage in
                    if stage.id != stages.first?.id { Spacer(minLength: 0) }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(stage.colour).frame(width: 9, height: 9)
                            Text(verbatim: stage.title)
                                .font(.ui(13.5 * s))
                                .foregroundStyle(PillarPageInk.secondary)
                        }
                        Text(verbatim: HealthFormat.sleep(minutes: stage.minutes))
                            .font(.ui(15 * s, .semibold))
                            .foregroundStyle(DS.silver)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pillarPageCard(.sleep)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: L10n.sentences([
            String(localized: "Last night \(HealthFormat.sleepSpoken(minutes: night.asleepMinutes)).", comment: "VoiceOver, Progress sleep card"),
            String(localized: "Last night's sleep stages: \(list).",
                   comment: "VoiceOver, Progress sleep card: e.g. Deep 1 hour 5 minutes, Core 4 hours, REM 1 hour 30 minutes")])))
    }

    private func bar(_ stages: [Stage]) -> some View {
        let total = CGFloat(max(stages.reduce(0) { $0 + $1.minutes }, 1)), gap: CGFloat = 3
        return GeometryReader { box in
            let room = max(0, box.size.width - gap * CGFloat(max(stages.count - 1, 0)))
            HStack(spacing: gap) {
                ForEach(stages) { stage in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(stage.colour)
                        .frame(width: room * CGFloat(stage.minutes) / total)
                }
            }
        }
        .frame(height: 14)
        .clipShape(Capsule())
    }
}
