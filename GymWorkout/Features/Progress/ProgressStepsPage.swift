//
//  ProgressStepsPage.swift
//  GymWorkout
//
//  Behind the Steps tile (2026-12-23): the days' steps against the goal,
//  the average as the page's number. Today is still running, so it's grey
//  and left out of the average.
//

import SwiftUI

struct ProgressStepsPage: View {
    @Environment(AppleHealth.self) private var health
    @Environment(\.dsLayout) private var layout
    /// The last range picked, here and on the Sleep page.
    @AppStorage("progress.healthRange") private var range: HealthTrendRange = .week
    @State private var picked: Date?

    var body: some View {
        let steps = ProgressSteps(health: health, range: range)
        ProgressPageFrame(title: ProgressNames.steps) {
            if steps.hasSteps { ProgressRangePicker(range: $range) }
        } lead: {
            // Apple Health connected and silent: the way to its settings.
            // Never asked: a button that asks.
            let detail = steps.hasSteps ? steps.detail : health.access == .asked ? ProgressWords.checkAccess : nil
            VStack(alignment: .leading, spacing: 20) {
                ProgressLead(headline: ProgressHeadline(title: steps.headline, detail: detail)) {
                    ProgressLeadNumber(value: Double(steps.average ?? steps.today), picked: pickedFigure(steps)) {
                        let count = Int($0.rounded())
                        return ProgressFigure(steps.average != nil
                                              ? String(localized: "progress.steps.average", defaultValue: "\(count) a day", comment: "Progress, steps page: the average, a very large number and small grey words: 9,213 a day. The number counts steps")
                                              : String(localized: "\(count) steps today", comment: "Today's steps"))
                    }
                } chart: {
                    ProgressBarChart(bars: steps.bars, goal: Double(steps.goal),
                                     barWidth: range == .week ? layout.value(26, 34) : layout.value(8, 12),
                                     height: layout.value(176, 220), picked: $picked,
                                     summary: L10n.sentences([steps.headline, detail]))
                }
                if !steps.hasSteps, health.access == .notAsked {
                    ProgressMainButton(title: HealthCopy.connectTitle) { connect() }
                        .modifier(ProgressLeadInset())
                }
            }
        } details: {
            ProgressPair {
                ProgressFactCard(title: String(localized: "progress.steps.goal", defaultValue: "Goal", comment: "Progress, steps page: a small card's title over the daily goal: 8,000"),
                                 figure: ProgressFigure(HealthFormat.steps(steps.goal)),
                                 status: ProgressStatus(text: String(localized: "progress.steps.aDay", defaultValue: "Steps a day", comment: "Progress, steps page: under the daily goal's number: 8,000, Steps a day")))
                if let best = steps.best {
                    ProgressFactCard(title: String(localized: "progress.steps.most", defaultValue: "Most", comment: "Progress, steps page: a small card's title over the day with the most steps: 11,057, Yesterday"),
                                     figure: ProgressFigure(HealthFormat.steps(best.steps)),
                                     status: ProgressStatus(text: ProgressDates.day(best.day)))
                }
            }
            switch health.access {
            case .asked: source(String(localized: "From Apple Health"), hint: String(localized: "Open Health")) { HealthCopy.openHealthApp() }
            // Steps logged by hand so far.
            case .notAsked where steps.hasSteps: source(HealthCopy.connectTitle) { connect() }
            case .notAsked, .unavailable: EmptyView()
            }
        }
        .onChange(of: range) { picked = nil }
        .task { if health.lastRefresh == nil { await health.refresh() } }
    }

    private func pickedFigure(_ steps: ProgressSteps) -> ProgressFigure? {
        guard let picked, let bar = steps.bars.first(where: { $0.id == picked }) else { return nil }
        return ProgressFigure(HealthFormat.steps(Int(bar.value))).adding(note: ProgressDates.day(bar.id))
    }

    private func connect() {
        Task { await health.connect() }
    }

    private func source(_ title: String, hint: String = "", action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ProgressRow(title: title) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(light: 0xFF2D55, dark: 0xFF375F))
                    .frame(width: 38, height: 38)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(ProgressTone.pill))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(ProgressTone.hairline, lineWidth: 1))
                    .accessibilityHidden(true)
            } end: {
                EmptyView()
            }
        }
        .buttonStyle(ProgressPress())
        .progressCard()
        .dsHover(.highlight, radius: 22)
        .accessibilityHint(Text(verbatim: hint))
    }
}

private extension ProgressSteps {
    var headline: String {
        guard hasSteps else { return ProgressWords.noData }
        guard let average else {
            return today >= goal ? String(localized: "Today's goal reached", comment: "Progress, steps page: today's steps met the goal")
                : String(localized: "Your average shows tomorrow", comment: "Progress, steps page: the first day with steps; an average needs a finished day")
        }
        if average >= goal { return String(localized: "Your average beats your goal", comment: "Progress, steps page: the average day's steps are at the goal or over it") }
        if Double(average) >= Double(goal) * 0.8 {
            return String(localized: "Your average is close to your goal", comment: "Progress, steps page: the average day's steps are 80 to 99% of the goal")
        }
        return String(localized: "Your average is below your goal", comment: "Progress, steps page: the average day's steps are under 80% of the goal")
    }

    /// "Goal reached on 4 days." Today's own steps are a tap on its bar.
    var detail: String? {
        reached > 0 ? String(localized: "Goal reached on \(reached) days.", comment: "VoiceOver, Progress steps card") : nil
    }
}
