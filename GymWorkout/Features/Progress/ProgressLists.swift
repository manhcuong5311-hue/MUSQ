//
//  ProgressLists.swift
//  GymWorkout
//
//  The two whole lists behind the Progress pages (2026-12-23): every
//  workout, month by month, and every exercise's personal record.
//

import SwiftUI

// MARK: - Every workout

struct ProgressAllWorkoutsPage: View {
    @Environment(WorkoutStore.self) private var store

    private struct Month: Identifiable {
        let id: Date
        var sessions: [WorkoutSession]
    }

    var body: some View {
        let sessions = store.sessions.filter(\.hasCompletedSets).sorted { $0.day > $1.day }
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 26) {
                if sessions.isEmpty {
                    Text("Every workout with a set marked done is listed here, newest first.")
                        .font(.ui(16))
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
                ForEach(Self.months(sessions)) { month in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            ProgressCardTitle(text: ProgressDates.month(month.id))
                            Text(verbatim: ProgressWords.workouts(month.sessions.count))
                                .font(.ui(14, .medium))
                                .foregroundStyle(ProgressTone.text2)
                        }
                        .padding(.horizontal, 4)
                        VStack(spacing: 0) {
                            ForEach(month.sessions) { session in
                                ProgressWorkoutRow(session: session)
                                if session.id != month.sessions.last?.id { ProgressRule() }
                            }
                        }
                        .progressCard()
                    }
                }
            }
            .modifier(ProgressListColumn())
        }
        .progressPage(title: ProgressNames.allWorkouts, maxWidth: ProgressListColumn.maxWidth) {
            if !sessions.isEmpty { ProgressRowNumber(text: sessions.count.formatted()).padding(.trailing, 6) }
        }
    }

    private static func months(_ sessions: [WorkoutSession]) -> [Month] {
        let calendar = Calendar.current
        return sessions.reduce(into: []) { months, session in
            let start = calendar.dateInterval(of: .month, for: session.day)?.start ?? session.day
            if months.last?.id == start {
                months[months.count - 1].sessions.append(session)
            } else {
                months.append(Month(id: start, sessions: [session]))
            }
        }
    }
}

// MARK: - Every record

/// Each exercise's best and the day it was set, newest first, so this week's
/// open the list.
struct ProgressAllRecordsPage: View {
    private struct Best: Identifiable {
        let name: String
        let figure: ProgressFigure
        let day: Date
        let isNew: Bool
        var id: String { name }
    }

    @Environment(WorkoutStore.self) private var store
    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        let new = ProgressInsights(sessions: store.sessions, profile: store.profile).recordSetsThisWeek
        let records = PerformanceHistory.records(in: store.sessions)
            .compactMap { best(of: $0, new: new[$0.exerciseName]) }
            .sorted { ($0.day, $1.name) > ($1.day, $0.name) }
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                if records.isEmpty {
                    Text("No completed sets yet.")
                        .font(.ui(16))
                        .foregroundStyle(ProgressTone.text2)
                        .padding(.horizontal, 4)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(records) { record in
                            row(record)
                            if record.id != records.last?.id { ProgressRule() }
                        }
                    }
                    .progressCard()
                }
            }
            .modifier(ProgressListColumn())
        }
        .progressPage(title: ProgressNames.records, maxWidth: ProgressListColumn.maxWidth) {
            if !new.isEmpty {
                HStack(spacing: 6) {
                    ProgressMark(kind: .record, size: 13)
                    Text(verbatim: String(localized: "\(new.count) new", comment: "Progress, personal records, beside a cup: records set this week, 1 or more: 2 new"))
                        .font(.ui(14, .semibold))
                        .foregroundStyle(ProgressTone.text2)
                }
                .lineLimit(1)
                .padding(.trailing, 6)
            }
        }
    }

    private func row(_ record: Best) -> some View {
        Button { router?.push(.exerciseHistory(record.name)) } label: {
            HStack(spacing: 12) {
                ProgressExercisePicture(name: record.name, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: record.name)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 5) {
                        if record.isNew { ProgressMark(kind: .record, size: 11.5) }
                        Text(verbatim: ProgressDates.day(record.day))
                            .font(.ui(13))
                            .foregroundStyle(ProgressTone.text2)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                record.figure.text(size: 17, small: 13)
                    .monospacedDigit()
                    .lineLimit(1)
                ProgressChevron()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 16)
    }

    /// The set that made this week's record; else the heaviest one, the
    /// longest hold or the most reps, and on a machine whose weight helps
    /// the lightest.
    private func best(of record: ExerciseRecord, new: LoggedSet?) -> Best? {
        let helps = ProgressInsights.counterweightLifts.contains(record.exerciseName)
        let lightest = helps ? PerformanceHistory.lightest(of: record.exerciseName, in: store.sessions) : nil
        guard let set = new ?? lightest ?? record.heaviest ?? record.bestUnloaded else { return nil }
        return Best(name: record.exerciseName, figure: figure(set, isTimed: record.measure == .time), day: set.day, isNew: new != nil)
    }

    private func figure(_ set: LoggedSet, isTimed: Bool) -> ProgressFigure {
        if isTimed { return ProgressFigure(SetMeasure.clock(set.reps), small: "") }
        if let weight = set.weight, weight > 0 {
            return ProgressFigure(store.unit.format(weight)).adding(small: " × \(set.reps.formatted())")
        }
        return ProgressFigure(String(localized: "\(set.reps) reps", comment: "Progress, personal records: the most reps of an exercise done without weight: 15 reps"))
    }
}

/// A list page's column.
private struct ProgressListColumn: ViewModifier {
    static var maxWidth: CGFloat { 720 }

    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: Self.maxWidth, alignment: .leading)
            .padding(.horizontal, layout.isRegular ? layout.gutter : 16)
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
            .padding(.bottom, 40)
    }
}
