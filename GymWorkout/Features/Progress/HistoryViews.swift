//
//  HistoryViews.swift
//  GymWorkout
//
//  What was logged, read-only: one day's workout, and one exercise across
//  every day it was done. Both are pushed from the Progress tab and share
//  its pages' frame: one number, one picture, one sentence, then the lists
//  (2026-12-23). Editing stays in Train.
//
//  Also the header the Settings pages share.
//

import SwiftUI

// MARK: - One workout

struct SessionHistoryView: View {
    var sessionID: UUID

    @Environment(WorkoutStore.self) private var store
    @Environment(\.dsLayout) private var layout
    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        if let session = store.sessions.first(where: { $0.id == sessionID }) {
            page(session)
        } else {
            ProgressPageFrame(title: ProgressNames.workouts) {
                EmptyView()
            } lead: {
                ProgressHeadline(title: String(localized: "This workout is no longer in your history.").asHeadline)
                    .modifier(ProgressLeadInset())
            } details: {
                EmptyView()
            }
        }
    }

    private func page(_ session: WorkoutSession) -> some View {
        let done = session.exercises.filter { !$0.completedSets.isEmpty }
        let records = Set(done.map(\.exerciseName))
            .subtracting(ProgressInsights.counterweightLifts)
            .reduce(into: Set<UUID>()) { $0.formUnion(PerformanceHistory.recordSetIDs(for: $1, in: store.sessions)) }
        let beaten = done.filter { $0.completedSets.contains { records.contains($0.id) } }.count
        let groups = Self.groups(done)
        return ProgressPageFrame(title: ProgressDates.day(session.day)) {
            // "Today" and "Yesterday" leave the date open.
            if Self.isRecent(session.day) {
                ProgressPageNote(text: session.day.formatted(.dateTime.day().month(.abbreviated)))
            }
        } lead: {
            ProgressLead(gap: layout.value(6, 2), headline: ProgressHeadline(
                status: beaten > 0 ? ProgressStatus(mark: .record, text: String(localized: "\(beaten) new records", comment: "Week recap: personal records set this week, 1 or more; the exercise names follow below: 1 new record")) : nil,
                title: ProgressWords.firstThree(groups.map(\.shortTitle)),
                detail: session.completedAt == nil
                    ? String(localized: "Still in progress — finish it from Train.", comment: "Train is the name of the Train tab") : nil)) {
                ProgressLeadNumber(value: Double(session.completedSetCount)) {
                    ProgressFigure(ProgressWords.sets(Int($0.rounded())))
                }
            } chart: {
                ProgressMuscleFigures(fills: Self.fills(done))
                    .frame(maxHeight: layout.value(240, 400))
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: String(localized: "Groups worked: \(L10n.labelList(groups.map(\.title)))",
                                                             comment: "VoiceOver: the muscle groups a workout reached")))
            }
        } details: {
            if let work = work(session, done: done) {
                ProgressPair {
                    ProgressFactCard(title: String(localized: "Exercises"), figure: ProgressFigure(done.count.formatted()))
                    ProgressFactCard(title: work.title, figure: work.figure)
                }
            }
            if !session.exercises.isEmpty { list(session, records: records) }
        }
    }

    /// How much was done: the weight lifted, or the reps where nothing was
    /// loaded. Nil for holds alone.
    private func work(_ session: WorkoutSession, done: [WorkoutExercise]) -> (title: String, figure: ProgressFigure)? {
        if session.volume > 0 {
            return (ProgressNames.weightLifted, ProgressFigure(ProgressWords.lifted(session.volume, unit: store.unit)))
        }
        let reps = done.filter { !$0.isTimed }.flatMap(\.completedSets).reduce(0) { $0 + $1.reps }
        guard reps > 0 else { return nil }
        return (String(localized: "Reps", comment: "Progress, one workout without weights: a small card's title; every rep of the day added up"),
                ProgressFigure(reps.formatted()))
    }

    private func list(_ session: WorkoutSession, records: Set<UUID>) -> some View {
        VStack(spacing: 0) {
            ForEach(session.exercises) { exercise in
                Button { router?.push(.exerciseHistory(exercise.exerciseName)) } label: {
                    row(exercise, records: records)
                }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight, radius: 16)
                if exercise.id != session.exercises.last?.id { ProgressRule() }
            }
        }
        .progressCard()
    }

    private func row(_ exercise: WorkoutExercise, records: Set<UUID>) -> some View {
        let sets = ProgressSets(sets: exercise.completedSets, measure: exercise.setMeasure, unit: store.unit, records: records)
        return HStack(spacing: 12) {
            ProgressExercisePicture(name: exercise.exerciseName, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: exercise.exerciseName)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if sets.hasRecord { ProgressMark(kind: .record, size: 12) }
                }
                if exercise.completedSets.isEmpty {
                    Text("Not done")
                        .font(.ui(13))
                        .foregroundStyle(ProgressTone.text3)
                } else {
                    sets.text
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            ProgressChevron()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: L10n.labelList([exercise.exerciseName] + (exercise.completedSets.isEmpty
            ? [String(localized: "Not done")] : sets.spoken))))
    }

    /// In the order they were trained.
    private static func groups(_ done: [WorkoutExercise]) -> [MuscleGroup] {
        done.reduce(into: []) { groups, exercise in
            if !groups.contains(exercise.group) { groups.append(exercise.group) }
        }
    }

    private static func isRecent(_ day: Date) -> Bool {
        Calendar.current.isDateInToday(day) || Calendar.current.isDateInYesterday(day)
    }

    /// The groups' muscles in ink: a workout has no goal to be judged by.
    /// Of the chest, the heads an exercise's model lights.
    private static func fills(_ done: [WorkoutExercise]) -> [BodyRegion: Color] {
        let main = DS.silver.opacity(0.78), helper = ProgressTone.running
        var fills: [BodyRegion: Color] = [:]
        for group in groups(done) {
            for region in group.bodyRegions { fills[region] = main }
        }
        let chest = done.filter { $0.group == .chest }
        guard !chest.isEmpty else { return fills }
        for (index, region) in BodyRegion.chestHeads.enumerated() {
            let ranks = chest.map { exercise -> ActivationRank? in
                guard let heads = exercise.chestHeads ?? ChestPaint.heads(forExerciseNamed: exercise.exerciseName) else { return .primary }
                return [heads.upper, heads.middle, heads.lower][index]
            }
            fills[region] = ranks.contains(.primary) ? main : ranks.contains(.secondary) ? helper : nil
        }
        return fills
    }
}

// MARK: - One exercise over time

struct ExerciseHistoryView: View {
    var exerciseName: String

    @Environment(WorkoutStore.self) private var store
    @Environment(\.dsLayout) private var layout
    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        let log = ExerciseLog(name: exerciseName, sessions: store.sessions, unit: store.unit)
        ProgressPageFrame(title: exerciseName, titleLines: 2) {
            ProgressExercisePicture(name: exerciseName, size: layout.value(44, 52))
        } lead: {
            if log.days.isEmpty {
                ProgressHeadline(title: String(localized: "No completed sets yet.").asHeadline).modifier(ProgressLeadInset())
            } else {
                lead(log)
            }
        } details: {
            if !log.days.isEmpty {
                facts(log)
                history(log)
            }
        }
    }

    // MARK: Lead

    private func lead(_ log: ExerciseLog) -> some View {
        ProgressLead(bleeds: log.line.count > 1, gap: log.startsLow ? layout.value(-34, -44) : 4,
                     headline: ProgressHeadline(title: log.headline, detail: log.detail)) {
            ProgressLeadNumber(value: log.now, from: log.first) { value in
                let figure = log.figure(value)
                return log.note.map { figure.adding(note: $0) } ?? figure
            }
        } chart: {
            if log.line.count > 1 {
                ProgressTrendLine(points: log.points, look: .page, minimumSpan: log.minimumSpan, draws: true)
                    .frame(height: layout.value(180, 240))
            } else {
                ProgressTwoDots(filled: 1, radius: 9)
                    .frame(maxWidth: 300)
                    .frame(height: 120)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
    }

    // MARK: Records

    @ViewBuilder
    private func facts(_ log: ExerciseLog) -> some View {
        let facts = log.facts
        ForEach(Array(stride(from: 0, to: facts.count, by: 2)), id: \.self) { start in
            ProgressPair {
                ForEach(facts[start..<min(start + 2, facts.count)]) { fact in
                    ProgressFactCard(title: fact.title, figure: fact.figure, status: ProgressStatus(text: fact.note))
                }
            }
        }
    }

    // MARK: Days

    private func history(_ log: ExerciseLog) -> some View {
        let sessions = Dictionary(store.sessions.map { ($0.day, $0.id) }, uniquingKeysWith: { first, _ in first })
        return VStack(alignment: .leading, spacing: 0) {
            ProgressCardTitle(text: String(localized: "History"))
                .padding(.horizontal, 16)
                .padding(.top, 15)
                .padding(.bottom, 2)
            LazyVStack(spacing: 0) {
                ForEach(log.days) { day in
                    if let session = sessions[day.day] {
                        Button { router?.push(.session(session)) } label: { row(day, log: log, opens: true) }
                            .buttonStyle(ProgressPress())
                            .dsHover(.highlight, radius: 16)
                            .accessibilityHint("Opens that day's workout")
                    } else {
                        row(day, log: log, opens: false)
                    }
                    if day.id != log.days.last?.id { ProgressRule() }
                }
            }
        }
        .progressCard()
    }

    private func row(_ day: ExerciseDay, log: ExerciseLog, opens: Bool) -> some View {
        let sets = ProgressSets(sets: day.sets, measure: day.measure, unit: store.unit,
                                records: log.kind == .assistance ? [] : day.recordSetIDs)
        let volume = day.measure == .reps ? day.sets.reduce(0) { $0 + ($1.weight ?? 0) * Double($1.reps) } : 0
        let lifted = volume > 0 && log.kind != .assistance ? store.unit.total(volume) : nil
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: ProgressDates.day(day.day))
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                    if sets.hasRecord { ProgressMark(kind: .record, size: 12) }
                }
                sets.text
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            if let lifted {
                Text(verbatim: lifted)
                    .font(.ui(13.5, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(1)
                    .fixedSize()
            }
            if opens { ProgressChevron() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: L10n.labelList([ProgressDates.day(day.day)] + sets.spoken
            + (lifted.map { ["\(ProgressNames.weightLifted) \($0)"] } ?? []))))
    }
}

/// One exercise's days, a number for each, and what they add up to.
private struct ExerciseLog {
    enum Kind {
        /// The day's best estimated max.
        case estimatedMax
        /// Its longest hold.
        case hold
        /// Its most reps.
        case reps
        /// The lightest counterweight of a machine that helps: less is
        /// stronger.
        case assistance
    }

    struct Fact: Identifiable {
        let title: String
        let figure: ProgressFigure
        let note: String
        var id: String { title }
    }

    let kind: Kind
    /// Newest first.
    let days: [ExerciseDay]
    /// Oldest first: the better of each day and the one before it, so a
    /// light day isn't a dip, and the last is the number on the Strength
    /// page (`ProgressInsights.KeyLift.current`). Loads in kilograms.
    let line: [(day: Date, value: Double)]
    private let record: ExerciseRecord?
    /// Of a counterweight, the least.
    private let lightest: LoggedSet?
    private let unit: WeightUnit

    init(name: String, sessions: [WorkoutSession], unit: WeightUnit) {
        self.unit = unit
        days = PerformanceHistory.days(of: name, in: sessions)
        record = PerformanceHistory.record(for: name, in: sessions)
        let isLoaded = record?.bestSet != nil
        let kind: Kind = record?.measure == .time ? .hold : !isLoaded ? .reps
            : ProgressInsights.counterweightLifts.contains(name) ? .assistance : .estimatedMax
        self.kind = kind
        lightest = kind == .assistance ? PerformanceHistory.lightest(of: name, in: sessions) : nil
        let values = days.reversed().compactMap { day -> (day: Date, value: Double)? in
            let value: Double?
            switch kind {
            case .estimatedMax: value = day.sets.compactMap { PerformanceHistory.estimatedMax(weight: $0.weight, reps: $0.reps) }.max()
            case .assistance: value = day.sets.compactMap(\.weight).filter { $0 > 0 }.min()
            case .hold, .reps: value = day.sets.map { Double($0.reps) }.max()
            }
            return value.map { (day.day, $0) }
        }
        line = values.enumerated().map { index, item in
            guard index > 0 else { return item }
            let before = values[index - 1].value
            return (item.day, kind == .assistance ? min(before, item.value) : max(before, item.value))
        }
    }

    var now: Double { line.last?.value ?? 0 }
    var first: Double { line.first?.value ?? now }

    /// Between the two numbers as the page writes them, in whole kilograms or
    /// pounds, reps or seconds.
    private var moved: Int {
        func shown(_ value: Double) -> Int {
            Int((kind == .estimatedMax || kind == .assistance ? unit.fromKilograms(value) : value).rounded())
        }
        return (shown(now) - shown(first)) * (kind == .assistance ? -1 : 1)
    }

    /// The number with its unit: "99 kg", "9 reps", "45s", "1:05".
    func figure(_ value: Double) -> ProgressFigure {
        switch kind {
        case .estimatedMax, .assistance: return ProgressFigure(unit.total(value))
        case .reps: return ProgressFigure(SetMeasure.reps.value(Int(value.rounded())))
        case .hold: return Self.hold(Int(value.rounded()))
        }
    }

    private static func hold(_ seconds: Int) -> ProgressFigure {
        seconds < 60 ? ProgressFigure(SetMeasure.clock(seconds)) : ProgressFigure(SetMeasure.clock(seconds), small: "")
    }

    /// What the number is, after it.
    var note: String? {
        switch kind {
        case .estimatedMax: return ProgressNames.estimatedMax
        case .assistance: return Self.assistance
        case .hold, .reps: return nil
        }
    }

    private static var assistance: String {
        String(localized: "Assistance weight", comment: "Progress, an exercise on a machine that helps (Assisted Dip): the counterweight picked on it, after its number: 35 kg Assistance weight")
    }

    var headline: String {
        guard line.count > 1 else {
            return String(localized: "Do it again to see progress", comment: "Progress, an exercise's page: it was done on one day only; “it” is the exercise")
        }
        return moved > 0 ? ProgressNames.gettingStronger
            : moved < 0 && kind == .assistance
            ? String(localized: "More assistance than when you started", comment: "Progress, an exercise on a machine that helps (Assisted Dip): the counterweight picked is heavier than on the first day, so it helps more")
            : moved < 0 ? String(localized: "Lower than when you started", comment: "Progress, an exercise's page: the number is under the first day's")
            : String(localized: "Same as when you started", comment: "Progress, an exercise's page: the number is about the first day's")
    }

    /// "First day: 89 kg".
    var detail: String? {
        guard line.count > 1 else {
            return String(localized: "Your line starts on the second day.", comment: "Progress, strength page: the trend line needs a lift done on two days")
        }
        let start = String(localized: "First day: \(figure(first).plain).", comment: "Progress, an exercise's page, under “You're getting stronger”: the number on the first day it was done: First day: 89 kg. — First day: 8 reps.")
        return L10n.sentences([start, kind == .assistance
            ? String(localized: "Less assistance means more strength.", comment: "Progress, an exercise on a machine that helps (Assisted Dip): why a smaller number is better") : nil])
    }

    // MARK: The line

    /// By date. A long log is thinned to the best of each stretch of time, or
    /// years of heavy and light days draw a saw; its first day and today's
    /// number stay as they are.
    var points: [ProgressTrendLine.Point] {
        guard let start = line.first?.day, let end = line.last?.day, end > start else { return [] }
        let span = end.timeIntervalSince(start), most = 36
        var shown = line
        if line.count > most {
            let stretches = Dictionary(grouping: line.dropFirst().dropLast()) {
                min(Int($0.day.timeIntervalSince(start) / span * Double(most)), most - 1)
            }
            let best = stretches.sorted { $0.key < $1.key }.compactMap { _, days in
                kind == .assistance ? days.min { $0.value < $1.value } : days.max { $0.value < $1.value }
            }
            shown = [line[0]] + best + [line[line.count - 1]]
        }
        return shown.map { ProgressTrendLine.Point(x: $0.day.timeIntervalSince(start) / span, y: $0.value) }
    }

    /// The least the scale spans, so one more rep isn't a cliff.
    var minimumSpan: Double {
        switch kind {
        case .estimatedMax, .assistance: return max(5, now * 0.08)
        case .hold: return max(15, now * 0.3)
        case .reps: return max(4, now * 0.3)
        }
    }

    /// Whether the line can begin beside the number instead of under it:
    /// never beside a note, whose length the language decides.
    var startsLow: Bool {
        let values = line.map(\.value)
        guard note == nil, values.count > 1, let top = values.max(), let bottom = values.min(), top - bottom >= minimumSpan * 0.6 else { return false }
        guard let start = line.first?.day, let end = line.last?.day else { return false }
        let half = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
        let early = line.filter { $0.day <= half }.map(\.value).max() ?? top
        return early - bottom <= (top - bottom) * 0.7
    }

    // MARK: Records

    var facts: [Fact] {
        guard let record else { return [] }
        var facts: [Fact] = []
        if let lightest, let weight = lightest.weight {
            facts.append(Fact(title: String(localized: "Lightest", comment: "Progress, an exercise on a machine that helps (Assisted Dip): the lightest assistance, a small card's title: 35 kg × 8"),
                              figure: load(weight, lightest.reps), note: ProgressDates.day(lightest.day)))
        } else if let heaviest = record.heaviest, let weight = heaviest.weight {
            facts.append(Fact(title: String(localized: "Heaviest", comment: "Record: the heaviest set"),
                              figure: load(weight, heaviest.reps), note: ProgressDates.day(heaviest.day)))
        } else if let best = record.bestUnloaded {
            facts.append(Fact(title: kind == .hold ? String(localized: "Longest hold") : String(localized: "Most reps"),
                              figure: kind == .hold ? Self.hold(best.reps) : ProgressFigure(best.reps.formatted()),
                              note: ProgressDates.day(best.day)))
        }
        facts.append(Fact(title: String(localized: "Days logged"), figure: ProgressFigure(record.dayCount.formatted()),
                          note: days.last.map { String(localized: "Since \(ProgressDates.date($0.day))",
                                                       comment: "Goal page: when the goal was set, e.g. Since 23 Nov 2026") } ?? ""))
        // Its best ever, once it's behind.
        if kind == .estimatedMax, let best = record.bestSet, let estimate = best.estimatedMax,
           unit.fromKilograms(estimate - now) >= 1 {
            facts.append(Fact(title: String(localized: "Highest estimated max", comment: "Progress, an exercise's page: a card's title; the best estimated max so far, when the latest is under it"),
                              figure: ProgressFigure(unit.total(estimate)), note: ProgressDates.day(best.day)))
        }
        if kind == .estimatedMax || kind == .assistance, let best = record.bestUnloaded {
            facts.append(Fact(title: String(localized: "Most reps"), figure: ProgressFigure(best.reps.formatted()),
                              note: ProgressDates.day(best.day)))
        }
        return facts
    }

    private func load(_ weight: Double, _ reps: Int) -> ProgressFigure {
        ProgressFigure(unit.format(weight)).adding(small: " × \(reps.formatted())")
    }
}

// MARK: - Shared

/// A day's sets of one exercise on a line: "80 kg × 7, 7, 6, 6", "9, 9, 8
/// reps", "45s, 40s". Sets that beat every earlier one are bold.
struct ProgressSets {
    let sets: [WorkoutSet]
    let measure: SetMeasure
    let unit: WeightUnit
    var records: Set<UUID> = []

    var hasRecord: Bool { sets.contains { records.contains($0.id) } }

    var text: some View {
        Text(line)
            .font(.ui(13.5, .medium))
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Each set on its own, for VoiceOver.
    var spoken: [String] {
        sets.map { set in
            let words = SetText.short(set, measure: measure, unit: unit)
            return records.contains(set.id)
                ? String(localized: "\(words), personal record", comment: "VoiceOver: a logged set, e.g. 60 kg × 10, that set a record") : words
        }
    }

    private var line: AttributedString {
        var line = AttributedString()
        for (index, group) in groups.enumerated() {
            if index > 0 { line += AttributedString("  ·  ") }
            line += words(group)
        }
        return line
    }

    /// Sets in a row with the same load.
    private var groups: [[WorkoutSet]] {
        sets.reduce(into: []) { groups, set in
            if let last = groups.last?.last, load(last) == load(set) {
                groups[groups.count - 1].append(set)
            } else {
                groups.append([set])
            }
        }
    }

    private func load(_ set: WorkoutSet) -> Double? {
        guard measure == .reps, let weight = set.weight, weight > 0 else { return nil }
        return weight
    }

    /// The sentence with the counts marked, so a language can put them
    /// first or last, then each count set in: a record in bold.
    private func words(_ group: [WorkoutSet]) -> AttributedString {
        let marker = "\u{2068}"
        let whole: String
        if measure == .time {
            whole = marker
        } else if let weight = group.first.flatMap(load) {
            whole = "\(unit.format(weight)) × \(marker)"
        } else {
            whole = String(localized: "progress.sets.reps", defaultValue: "\(marker) reps",
                           comment: "Progress, a day's sets without weight: each set's reps, then the word: 9, 9, 8 reps")
        }
        let parts = whole.components(separatedBy: marker)
        var line = AttributedString(parts.first ?? "")
        for (index, set) in group.enumerated() {
            if index > 0 { line += AttributedString(", ") }
            var count = AttributedString(measure == .time ? SetMeasure.clock(set.reps) : set.reps.formatted())
            if records.contains(set.id) {
                count.font = .ui(13.5, .bold)
                count.foregroundColor = DS.silver
            }
            line += count
        }
        return line + AttributedString(parts.dropFirst().joined())
    }
}

/// Back button, title and meta line — the pushed-screen header used across
/// the app.
struct HistoryHeader: View {
    var title: String
    var meta: String
    /// iPad: the cap of the content column below, so the back button lines
    /// up with the column rather than the window's edge. Nil spans the width.
    var maxWidth: CGFloat? = nil
    var onBack: () -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        HStack(spacing: layout.pt(12, 14)) {
            CircleIconButton(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: layout.pt(14, 16), weight: .semibold))
                    .foregroundStyle(DS.silver)
            }
            .accessibilityLabel("Back")

            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.ui(layout.text(.screenTitle), .semibold))
                    .tracking(layout.value(-0.25, -0.4))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    // Exercise names run to 45 letters.
                    .minimumScaleFactor(0.75)
                MetaLine(text: meta)
                    .padding(.top, layout.pt(3, 4))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .dsReadable(maxWidth ?? .infinity)
        // Regular pads by the gutter, so the header lines up with content
        // under `.dsGutter()`; the phone keeps its tighter 16.
        .padding(.horizontal, layout.isRegular ? layout.gutter : 16)
        .padding(.top, layout.pt(11, 16))
        .padding(.bottom, layout.pt(10, 14))
    }
}

private extension String {
    /// A sentence written for running text, shown as a headline: the
    /// headlines of these pages carry no full stop.
    var asHeadline: String { trimmingCharacters(in: CharacterSet(charactersIn: ".。")) }
}
