//
//  ProgressStrengthPage.swift
//  GymWorkout
//
//  Behind the Strength tile (2026-12-23): how much stronger the main lifts
//  are than eight weeks ago as one line, each lift's estimated max, and the
//  way to every record.
//

import SwiftUI

struct ProgressStrengthPage: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dsLayout) private var layout
    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        let insights = ProgressInsights(sessions: store.sessions, profile: store.profile)
        let strength = ProgressStrength(insights: insights)
        ProgressPageFrame(title: ProgressNames.strength) {
            if strength.state == .rated {
                ProgressPageNote(text: ProgressWords.weeks(strength.weeks))
            }
        } lead: {
            if strength.state == .rated {
                rated(strength)
            } else {
                empty(strength)
            }
        } details: {
            if !strength.lifts.isEmpty { lifts(strength, today: insights.today) }
            records(strength)
        }
    }

    // MARK: Lead

    private func rated(_ strength: ProgressStrength) -> some View {
        let last = Double(max(strength.series.count - 1, 1))
        let points = strength.series.enumerated().map { ProgressTrendLine.Point(x: Double($0.offset) / last, y: $0.element) }
        // A line that starts low begins beside the number, not under it.
        let top = strength.series.max() ?? 0, bottom = strength.series.min() ?? 0
        let early = strength.series.prefix((strength.series.count + 1) / 2).max() ?? 0
        let startsLow = top - bottom > 0.02 && early - bottom <= (top - bottom) * 0.7
        return ProgressLead(bleeds: true, gap: startsLow ? layout.value(-34, -44) : 4, headline: headline(strength)) {
            ProgressLeadNumber(value: strength.change,
                               spoken: "\(strength.percent), \(ProgressWords.weeks(strength.weeks))") { value in
                ProgressFigure(value.formatted(.percent.precision(.fractionLength(0)).sign(strategy: .always(includingZero: false))))
            }
        } chart: {
            ProgressTrendLine(points: points, look: .page, minimumSpan: 0.06, draws: true)
                .frame(height: layout.value(190, 250))
        }
    }

    private func headline(_ strength: ProgressStrength) -> ProgressHeadline {
        switch strength.trend {
        case .up:
            return ProgressHeadline(title: ProgressNames.gettingStronger,
                                    detail: strength.risen(unit: store.unit))
        case .holding:
            return ProgressHeadline(title: String(localized: "Your strength is holding", comment: "Progress, strength page: the main lifts stayed about the same"),
                                    detail: strength.risen(unit: store.unit))
        case .down:
            return ProgressHeadline(title: String(localized: "Your lifts are down a little", comment: "Progress, strength page: the main lifts have been lower for three weeks"),
                                    detail: String(localized: "Lower for three weeks in a row.", comment: "Progress, strength page: under “Your lifts are down a little”"))
        }
    }

    private func empty(_ strength: ProgressStrength) -> some View {
        ProgressLead(gap: 0, headline: ProgressHeadline(
            title: strength.emptyText,
            detail: strength.state == .needsWeight
                ? String(localized: "Enter the weight when you mark a set done.", comment: "Progress, strength page, no weights logged yet; a set is marked done with a check mark")
                : String(localized: "Your line starts on the second day.", comment: "Progress, strength page: the trend line needs a lift done on two days"))) {
            EmptyView()
        } chart: {
            ProgressTwoDots(filled: strength.state == .needsRepeat(done: 1) ? 1 : 0, radius: 9)
                .frame(maxWidth: 300)
                .frame(height: 130)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
    }

    // MARK: Lifts

    private func lifts(_ strength: ProgressStrength, today: Date) -> some View {
        let lines = strength.lifts.map { $0.weekly(strength.weeks, today: today) }
        let values = lines.flatMap { $0 }
        let low = min(values.min() ?? 0, 0), high = max(values.max() ?? 0, low + 0.06)
        return VStack(alignment: .leading, spacing: 0) {
            ProgressCardTitle(text: ProgressNames.estimatedMax)
                .padding(.horizontal, 16)
                .padding(.top, 15)
                .padding(.bottom, 3)
            ForEach(Array(strength.lifts.enumerated()), id: \.element.id) { index, lift in
                Button { router?.push(.exerciseHistory(lift.name)) } label: {
                    LiftRow(lift: lift, line: lines[index], scale: low...high, unit: store.unit)
                }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight, radius: 16)
                ProgressRule()
            }
            ProgressNote(text: String(localized: "Estimated from your best set.", comment: "Progress, strength page: under the lifts' estimated maxes"))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
        }
        .progressCard()
    }

    // MARK: Records

    @ViewBuilder
    private func records(_ strength: ProgressStrength) -> some View {
        let count = Set(store.sessions.flatMap { session in
            session.exercises.filter { !$0.completedSets.isEmpty }.map(\.exerciseName)
        }).count
        if count > 0 {
            Button { router?.push(.progress(.allRecords)) } label: {
                ProgressRow(title: ProgressNames.records, detail: detail(count, new: strength.records), minHeight: 66) {
                    ProgressMark(kind: .record, size: 19).frame(width: 28)
                } end: {
                    EmptyView()
                }
            }
            .buttonStyle(ProgressPress())
            .progressCard()
            .dsHover(.highlight, radius: 22)
        }
    }

    private func detail(_ count: Int, new: Int) -> String {
        let all = String(localized: "\(count) exercises", comment: "A workout's summary: exercises done, 1 or more: 1 exercise, 4 exercises")
        guard new > 0 else { return all }
        let fresh = String(localized: "\(new) new this week", comment: "Progress, personal records: records set this week, 1 or more, after the number of exercises: 22 exercises · 2 new this week")
        return "\(all) · \(fresh)"
    }
}

/// A lift: its picture, its estimated max, how much it moved, its line. All
/// the lines share one scale, so a steeper one gained more.
private struct LiftRow: View {
    let lift: ProgressInsights.KeyLift
    let line: [Double]
    let scale: ClosedRange<Double>
    let unit: WeightUnit

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let moved = lift.shownChange(unit)
        HStack(spacing: 12) {
            ProgressExercisePicture(name: lift.name, size: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: lift.name)
                    .font(.ui(layout.value(14.5, 15.5), .semibold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    ProgressFigure(unit.total(lift.current)).text(size: 17, small: 13)
                    if moved >= 1 {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            ProgressMark(kind: .up, size: 8.5)
                            Text(verbatim: amount(moved)).font(.ui(13, .semibold))
                        }
                    } else if moved <= -1 {
                        Text(verbatim: "−\(amount(moved))").font(.ui(13, .semibold))
                    }
                    if lift.newRecord { ProgressMark(kind: .record, size: 12) }
                }
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
            }
            Spacer(minLength: 4)
            ProgressTrendLine(points: points, look: .row, domain: scale)
                .frame(width: layout.value(54, 96), height: 30)
            ProgressChevron()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken(moved)))
    }

    private var points: [ProgressTrendLine.Point] {
        let last = Double(max(line.count - 1, 1))
        return line.enumerated().map { ProgressTrendLine.Point(x: Double($0.offset) / last, y: $0.element) }
    }

    /// "8 kg", without its sign.
    private func amount(_ moved: Int) -> String { unit.total(unit.toKilograms(Double(abs(moved)))) }

    private func spoken(_ moved: Int) -> String {
        var parts = [lift.name, unit.total(lift.current)]
        if moved != 0 { parts.append((moved > 0 ? "+" : "−") + amount(moved)) }
        if lift.newRecord { parts.append(String(localized: "New record", comment: "Progress, VoiceOver: a lift with a record this week")) }
        return parts.joined(separator: ", ")
    }
}

/// An exercise's tile picture on a grey square.
struct ProgressExercisePicture: View {
    let name: String
    let size: CGFloat

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
            // The renders are lit for a light ground: grey behind them in dark.
            .fill(scheme == .dark ? Color(hex: 0x9FA3AE) : DS.surfaceDim)
            .overlay {
                if let exercise = ExerciseCatalog.exercise(named: name) {
                    RenderSlot(id: exercise.slotID)
                } else {
                    // Logged once, no longer in the app.
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: size * 0.38, weight: .medium))
                        .foregroundStyle(ProgressTone.text3)
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.23, style: .continuous))
            .accessibilityHidden(true)
    }
}
