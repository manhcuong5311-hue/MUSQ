//
//  SetLogging.swift
//  GymWorkout
//
//  Logging sets, shared by the muscle group's list and anywhere else a set
//  is ticked off (2026-11-27): the owner wants sets and rest out on the
//  list, under each exercise, with big controls near the thumb, and the
//  exercise screen kept for watching the model and reading how to do it.
//
//  `SetLogger` is one exercise's sets; `RestChip` picks the rest after its
//  sets; `SetLoggingBar` is the list's pinned "Done set" bar. The set rows
//  themselves (`SetRow`, `SetColumns`, `WeightField`) moved here from
//  `ExerciseDetailView`, with a `thumb` size for the list.
//

import SwiftUI

// MARK: - Rest per exercise

/// The rest after each set of one exercise, picked on the list. Stored by
/// raw value in `WorkoutStore.restOverrides`; an exercise without one
/// follows the Settings rest (`RestSetting`).
enum ExerciseRest: Int, CaseIterable, Identifiable {
    case auto = -1
    case off = 0
    case s45 = 45
    case s60 = 60
    case s90 = 90
    case s120 = 120
    case s180 = 180

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .auto: return String(localized: "Auto", comment: "Rest timer setting")
        case .off: return String(localized: "Off", comment: "Rest timer setting")
        default: return SetLogging.clock(rawValue)
        }
    }

    /// Seconds of rest after a set of `exercise`; nil when off. Auto rests
    /// as the Settings' Auto does.
    func seconds(after exercise: WorkoutExercise) -> Int? {
        switch self {
        case .auto: return RestSetting.auto.seconds(after: exercise)
        case .off: return nil
        default: return rawValue
        }
    }
}

// MARK: - Actions

enum SetLogging {
    /// After a set was ticked or unticked: starts the rest after one marked
    /// done today, celebrates one that set a record, and completes the
    /// exercise once every set is done. True when that just completed it.
    @discardableResult
    static func afterToggle(exerciseID: UUID, setID: UUID, store: WorkoutStore, restTimer: RestTimer) -> Bool {
        restTimer.startIfDone(exerciseID: exerciseID, setID: setID, store: store)
        if celebrateRecord(exerciseID: exerciseID, setID: setID, store: store) {
            // The rest bar's mascot jumps for it (2026-12-01).
            restTimer.mascotMove = Bool.random() ? .jumpA : .jumpB
        }
        guard let exercise = store.exercise(id: exerciseID), !exercise.isCompleted,
              !exercise.sets.isEmpty, exercise.sets.allSatisfy(\.isCompleted) else { return false }
        store.completeExercise(id: exerciseID)
        return true
    }

    /// A set just marked done that is a new record: a light burst of
    /// confetti and its success haptic over the tab's stack (`ConfettiCenter`,
    /// `confettiHost`, owner-approved 2026-11-29). Kept rare, so it stays a
    /// moment: the set carries the row's "PR" tag
    /// (`PerformanceHistory.recordSetIDs`) and also beats the best of every
    /// other day (`beatsOtherDays`), so a first workout's ramp (40×10,
    /// 50×8, 60×6) and each extra rep on today's own best don't burst; and
    /// it plays once per exercise in a session (`SuccessMoments`, by the
    /// workout exercise's id), so a run of records bursts once and an
    /// untick and tick doesn't play it twice. Every tick reaches here (the
    /// rows, the list's Done set bar, a hold's timer, the Live Activity);
    /// the host plays only a burst that's fresh while the app is active.
    /// Called inside the tick's own handler, before SwiftUI looks at the
    /// Done set bar's haptic, which then gives way to the burst's
    /// (`ConfettiCenter.isFresh`): one success haptic for a record.
    @discardableResult
    private static func celebrateRecord(exerciseID: UUID, setID: UUID, store: WorkoutStore) -> Bool {
        guard let exercise = store.exercise(id: exerciseID),
              exercise.sets.contains(where: { $0.id == setID && $0.isCompleted }),
              PerformanceHistory.recordSetIDs(for: exercise.exerciseName, in: store.sessions).contains(setID),
              PerformanceHistory.beatsOtherDays(setID, of: exercise.exerciseName, in: store.sessions),
              SuccessMoments.claim(.record, id: exerciseID) else { return false }
        ConfettiCenter.shared.fire()
        return true
    }

    /// After a set was deleted: the exercise is complete once what's left
    /// is all done (and something is).
    @discardableResult
    static func afterRemove(exerciseID: UUID, store: WorkoutStore) -> Bool {
        guard let exercise = store.exercise(id: exerciseID), !exercise.isCompleted,
              !exercise.sets.isEmpty, exercise.sets.allSatisfy(\.isCompleted) else { return false }
        store.completeExercise(id: exerciseID)
        return true
    }

    /// The first set not done yet.
    static func nextOpenSet(of exercise: WorkoutExercise) -> (number: Int, set: WorkoutSet)? {
        guard let index = exercise.sets.firstIndex(where: { !$0.isCompleted }) else { return nil }
        return (index + 1, exercise.sets[index])
    }

    /// "0:45", "1:30".
    static func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// "40 kg × 10 · 40 kg × 9": last time's sets on one line.
    static func lastTimeLine(_ previous: PreviousPerformance, unit: WeightUnit) -> String {
        previous.sets.map { SetText.short($0, measure: previous.measure, unit: unit) }.joined(separator: " · ")
    }

    /// The same, for the eye: a weight every set shared is said once, "162.5
    /// kg × 11 · 10 · 9", so the line is whole on a phone (2026-12-24; it
    /// was cut after the second set).
    static func lastTimeShort(_ previous: PreviousPerformance, unit: WeightUnit) -> String {
        guard previous.measure == .reps, let first = previous.sets.first, let weight = first.weight, weight > 0,
              previous.sets.allSatisfy({ $0.weight == weight }) else { return lastTimeLine(previous, unit: unit) }
        return ([SetText.short(first, measure: .reps, unit: unit)] + previous.sets.dropFirst().map { "\($0.reps)" })
            .joined(separator: " · ")
    }
}

// MARK: - Timed holds

/// The clock of a timed hold, one for the page. The row counts it, and the
/// bar's "Done Set" stops it too: until 2026-12-24 the clock was the row's
/// own, so the bar saved the planned seconds while it ran on.
@Observable
final class HoldClock {
    private(set) var setID: UUID?
    private(set) var start: Date?

    func begin(_ id: UUID) {
        setID = id
        start = Date()
    }

    /// Stops the clock and gives the seconds held; nil when none runs.
    @discardableResult
    func stop() -> Int? {
        defer {
            setID = nil
            start = nil
        }
        return start.map { max(1, Int(Date().timeIntervalSince($0))) }
    }
}

/// Keeps the screen on while a hold is timed: the phone lies on the floor
/// and nobody touches it. For ten minutes at most, for a clock left running.
struct HoldKeepsScreenOn: ViewModifier {
    var clock: HoldClock

    func body(content: Content) -> some View {
        content.task(id: clock.start) {
            guard clock.start != nil else { return }
            UIApplication.shared.isIdleTimerDisabled = true
            defer { UIApplication.shared.isIdleTimerDisabled = false }
            try? await Task.sleep(for: .seconds(600))
        }
    }
}

// MARK: - Set logger

/// One exercise's sets on the list: last time on one line, a big row per
/// set and "+ Set". Works on a list not yet added to the day: `prepare`
/// writes it in (keeping its ids) before the first change.
///
/// Since 2026-12-07 the sets come filled with last time's weights and reps
/// (`WorkoutStore.prefilled`), "Try +2.5 kg" says when the weight went up a
/// step because every set reached the top of the target, and from the
/// second session on a progress chart sits under "+ Set"
/// (`ExerciseProgressChart`), live as sets are ticked.
struct SetLogger: View {
    var item: WorkoutExercise
    var day: Date
    var focus: FocusState<UUID?>.Binding
    var clock: HoldClock
    var metrics: SetRow.Metrics = .thumb
    var prepare: () -> Void = {}
    /// Every set is done: the exercise has just been completed.
    var onFinished: () -> Void = {}

    @Environment(WorkoutStore.self) private var store
    @Environment(RestTimer.self) private var restTimer
    @Environment(\.dsLayout) private var layout

    var body: some View {
        let canLog = store.canLog(on: day)
        let previous = PerformanceHistory.previous(of: item.exerciseName, before: day, in: store.sessions)
            .flatMap { $0.measure == item.setMeasure ? $0 : nil }
        let records = PerformanceHistory.recordSetIDs(for: item.exerciseName, in: store.sessions)
        let bodyweight = ExerciseCatalog.isBodyweight(item.exerciseName)
        let progress = ExerciseProgress(item: item, day: day, sessions: store.sessions)
        VStack(alignment: .leading, spacing: 8) {
            if let previous {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    (Text("Last time", comment: "Before last session's sets on the set list")
                        .foregroundStyle(ProgressTone.text2)
                     + Text(verbatim: "  " + SetLogging.lastTimeShort(previous, unit: store.unit))
                        .foregroundStyle(DS.silver)
                        .fontWeight(.semibold))
                    .trainFont(.detail, digits: true)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(String(localized: "Last time, \(RecoveryText.day(previous.day)): \(SetLogging.lastTimeLine(previous, unit: store.unit))",
                                               comment: "VoiceOver: a day, then last session's sets"))
                    if let step = suggestedStep(after: previous) {
                        Spacer(minLength: 4)
                        stepChip(step)
                    }
                }
                .padding(.horizontal, metrics.inset)
            }

            SetColumns(measure: item.setMeasure, unit: store.unit, metrics: metrics)

            ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                SetRow(
                    number: index + 1,
                    set: set,
                    measure: item.setMeasure,
                    unit: store.unit,
                    placeholderWeight: previous?.set(at: index)?.weight,
                    isBodyweight: bodyweight,
                    isRecord: records.contains(set.id),
                    canLog: canLog,
                    focus: focus,
                    clock: clock,
                    nextSetID: index + 1 < item.sets.count ? item.sets[index + 1].id : nil,
                    onToggle: { toggle(set.id) },
                    onReps: { reps in
                        prepare()
                        store.setReps(reps, exerciseID: item.id, setID: set.id)
                    },
                    onWeight: { kg in
                        // An empty field losing focus isn't a change.
                        guard kg != set.weight else { return }
                        prepare()
                        store.setWeight(kg, exerciseID: item.id, setID: set.id)
                    },
                    onHold: { seconds in
                        prepare()
                        withAnimation(.easeOut(duration: 0.15)) {
                            store.completeHold(seconds: seconds, exerciseID: item.id, setID: set.id)
                        }
                        if SetLogging.afterToggle(exerciseID: item.id, setID: set.id, store: store, restTimer: restTimer) {
                            onFinished()
                        }
                    },
                    onDelete: item.sets.count > 1 ? {
                        if clock.setID == set.id { clock.stop() }
                        prepare()
                        store.removeSet(exerciseID: item.id, setID: set.id)
                        if SetLogging.afterRemove(exerciseID: item.id, store: store) { onFinished() }
                    } : nil,
                    metrics: metrics
                )
            }

            Button {
                prepare()
                withAnimation { store.addSet(exerciseID: item.id) }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                    Text("Set", comment: "Button: adds one more set to the exercise")
                }
                .trainFont(.body, .semibold)
                .foregroundStyle(DS.silver)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: metrics.radius, style: .continuous)
                        .strokeBorder(DS.silver.opacity(0.16), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                )
                .contentShape(Rectangle())
                .dsHover(.highlight, radius: metrics.radius)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Add Set")

            if let progress {
                ExerciseProgressChart(progress: progress)
                    .padding(.top, 4)
            }

            // Moving on with sets left: the exercise ends here, and the
            // sets not done stay undone (they don't count).
            if canLog, !item.isCompleted, !item.completedSets.isEmpty,
               item.completedSets.count < item.sets.count {
                Button {
                    focus.wrappedValue = nil
                    // A hold given up ends too: its set stays undone.
                    if item.sets.contains(where: { $0.id == clock.setID }) { clock.stop() }
                    prepare()
                    withAnimation { store.completeExercise(id: item.id) }
                    onFinished()
                } label: {
                    Text("Finish exercise", comment: "Button: ends an exercise with sets still undone")
                        .trainFont(.body, .semibold)
                        .foregroundStyle(DS.silver)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .dsHover(.highlight, radius: metrics.radius)
                }
                .buttonStyle(.borderless)
                .accessibilityHint(String(localized: "Moves on; the sets not done don't count",
                                          comment: "VoiceOver hint on Finish exercise"))
            }

            if !canLog {
                Text("Sets can be marked done on the day.")
                    .trainFont(.detail)
                    .foregroundStyle(ProgressTone.text2)
            }
        }
        // A plan filled from an older day than the last one done before it
        // (planned ahead, trained again since) takes the newer numbers.
        .task(id: previous?.day) {
            guard let latest = previous?.day, let filledFrom = item.prefilledFrom, filledFrom != latest else { return }
            store.refreshPrefill(exerciseID: item.id)
        }
    }

    /// The weight step to suggest: every set last time reached the top of
    /// the target (`ProgressionStep`), and no set done today has got there
    /// yet. Kilograms.
    private func suggestedStep(after previous: PreviousPerformance) -> Double? {
        guard !item.isCompleted,
              let step = ProgressionStep.increment(after: previous, target: item.repRange, unit: store.unit) else { return nil }
        let goal = (previous.sets.compactMap(\.weight).max() ?? 0) + step
        return item.completedSets.contains(where: { ($0.weight ?? 0) >= goal - 0.001 }) ? nil : step
    }

    /// "↑ Try +2.5 kg", in the green of progress. The sets already carry
    /// it; a tap puts it back on the sets not done, from the bottom of the
    /// target.
    private func stepChip(_ step: Double) -> some View {
        Button {
            focus.wrappedValue = nil
            prepare()
            withAnimation(.easeOut(duration: 0.15)) { store.addProgressionStep(exerciseID: item.id) }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "arrow.up")
                    .imageScale(.small)
                Text("Try +\(store.unit.format(step))",
                     comment: "Chip on the set list: every set last time reached the top of the target, so add this much weight, e.g. Try +2.5 kg")
                    .lineLimit(1)
            }
            .trainFont(.small, .semibold, digits: true)
            .foregroundStyle(DS.rhythmDue)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .overlay(Capsule().strokeBorder(DS.rhythmDue.opacity(0.45), lineWidth: 1))
            .fixedSize()
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .dsHover(.highlight)
        }
        .buttonStyle(.borderless)
        // A taller tap target than it takes on the line.
        .padding(.vertical, -6)
        .accessibilityHint(String(localized: "Every set last time reached the top of the target. Puts the sets not done on the next weight up.",
                                  comment: "VoiceOver hint on the Try +2.5 kg chip"))
    }

    private func toggle(_ setID: UUID) {
        focus.wrappedValue = nil
        prepare()
        withAnimation(.easeOut(duration: 0.15)) {
            store.toggleSet(exerciseID: item.id, setID: setID)
        }
        if SetLogging.afterToggle(exerciseID: item.id, setID: setID, store: store, restTimer: restTimer) {
            onFinished()
        }
    }
}

// MARK: - Rest chip

/// "Rest 1:30": the rest after each set of this exercise. Opens a short
/// list of choices; one picked here wins over the Settings rest for this
/// exercise on every day.
struct RestChip: View {
    var exercise: WorkoutExercise

    @Environment(WorkoutStore.self) private var store

    var body: some View {
        let name = exercise.exerciseName
        let choice = store.restChoice(forExerciseNamed: name)
        let seconds = store.restSeconds(after: exercise)
        let title = seconds.map { String(localized: "Rest \(SetLogging.clock($0))", comment: "Chip: the rest after each set, e.g. Rest 1:30") }
            ?? String(localized: "Rest off", comment: "Chip: no rest timer after this exercise's sets")
        Menu {
            Picker(selection: Binding(get: { choice },
                                      set: { store.setRestChoice($0, forExerciseNamed: name) })) {
                ForEach(ExerciseRest.allCases) { option in
                    Text(option == .auto
                         ? String(localized: "Auto · \(SetLogging.clock(RestSetting.auto.seconds(after: exercise) ?? 0))",
                                  comment: "Rest choice: Auto, then the rest it gives this exercise")
                         : option.title)
                        .tag(Optional(option))
                }
            } label: {
                Text("Rest after each set")
            }
            .pickerStyle(.inline)

            if choice != nil {
                Button(String(localized: "Same as Settings (\(store.rest.title))",
                              comment: "Rest choice: follow the rest set in Settings, e.g. Auto or 1:30"),
                       systemImage: "arrow.uturn.backward") {
                    store.setRestChoice(nil, forExerciseNamed: name)
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: seconds == nil ? "timer.slash" : "timer")
                    .imageScale(.small)
                Text(title)
                    .lineLimit(1)
            }
            .trainFont(.detail, .semibold, digits: true)
            .fixedSize()
            .foregroundStyle(DS.silver)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(Capsule().fill(DS.silver.opacity(0.07)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(choice == nil ? 0.08 : 0.3), lineWidth: 1))
            .padding(.vertical, 5)
            .contentShape(Rectangle())
            .dsHover(.highlight)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(title)
        .accessibilityHint("Choose the rest after each set of \(name).")
    }
}

// MARK: - Bottom bar

/// The list's pinned bar, in the thumb's reach while a workout is going:
/// the sets done so far and one big button.
struct SetLoggingBar: View {
    var title: String
    var symbol: String = "checkmark"
    /// What the button acts on, e.g. "Glute Bridge · Set 2".
    var caption: String? = nil
    var done: Int = 0
    var total: Int = 0
    /// Nothing left to do, though some sets weren't done.
    var isFinished = false
    var enabled: Bool = true
    var action: () -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(spacing: 10) {
            if total > 0 {
                HStack(spacing: 10) {
                    if let caption {
                        Text(caption)
                            .trainFont(.detail, digits: true)
                            .foregroundStyle(ProgressTone.text2)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer(minLength: 8)
                    Text("\(done) of \(total) sets")
                        .trainFont(.detail, .semibold, digits: true)
                        .foregroundStyle(DS.silver)
                        .fixedSize()
                }
                .accessibilityElement(children: .combine)
                TrainBar(done: done, total: total, isFinished: isFinished)
            }

            Button(action: action) {
                HStack(spacing: 8) {
                    // VoiceOver calls a check mark "selected".
                    Image(systemName: symbol)
                        .accessibilityHidden(true)
                    Text(title)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                .trainFont(.section)
                .foregroundStyle(enabled ? DS.ink : DS.silver.opacity(0.45))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 58)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(enabled ? DS.silver : DS.silver.opacity(0.08))
                )
                .contentShape(Rectangle())
                .dsHover(.highlight, radius: 18)
            }
            .buttonStyle(.plain)
            .disabled(!enabled)
            // A set that is a new record has the burst's haptic instead,
            // a beat later with the confetti, so the two never stack
            // (`SetLogging.celebrateRecord`). Under the workout player the
            // tick is the player's.
            .sensoryFeedback(trigger: done) { old, new in
                new > old && !ConfettiCenter.shared.isFresh && !WorkoutPlayer.shared.isOpen ? .success : nil
            }
        }
        .padding(.horizontal, layout.isRegular ? 20 : DS.Metric.gutter)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: layout.isRegular ? 560 : nil)
        .frame(maxWidth: .infinity)
        .background {
            DS.ink
                .overlay(alignment: .top) {
                    Rectangle().fill(DS.silver.opacity(0.08)).frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

// MARK: - Set row

/// Column labels over the set rows, on the rows' own grid.
struct SetColumns: View {
    var measure: SetMeasure
    var unit: WeightUnit
    /// The rows' grid; nil takes the screen's (compact or regular).
    var metrics: SetRow.Metrics? = nil

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let m = metrics ?? SetRow.Metrics.of(layout)
        HStack(spacing: m.spacing) {
            label(String(localized: "Set", comment: "Set logger column: the set's number"),
                  width: m.numberWidth, max: nil, alignment: .leading)
            if measure == .reps {
                label(unit.symbol, width: m.weightWidth, max: m.weightMax)
                label(String(localized: "set.column.reps", defaultValue: "Reps", comment: "Set logger column: how many repetitions"),
                      width: m.countWidth, max: m.countMax, priority: 2)
            } else {
                label(String(localized: "set.column.time", defaultValue: "Time", comment: "Set logger column: a timed set's seconds"),
                      width: m.holdWidth + m.spacing + m.countWidth,
                      max: m.countMax.map { m.holdWidth + m.spacing + $0 }, alignment: .leading)
            }
            Spacer(minLength: 0)
            // The rows' record and done slots, so the columns line up.
            if m.recordSlot > 0 {
                Color.clear.frame(width: m.recordSlot, height: 0)
            }
            Color.clear.frame(width: m.doneSize, height: 0)
        }
        .padding(.horizontal, m.inset)
        .padding(.bottom, -3)
        // The columns are as wide as the controls under them, which don't
        // grow: a bigger "Serie" would run into "Tiempo".
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }

    /// `alignment` is passed in rather than read from the text, which is
    /// localized: Set and Time start their columns, the rest are centred.
    private func label(_ text: String, width: CGFloat, max: CGFloat?, alignment: Alignment = .center,
                       priority: Double = 1) -> some View {
        Text(text)
            .trainFont(.small)
            .foregroundStyle(ProgressTone.text3)
            // "Serie" runs a little past the number's column, never cut.
            .lineLimit(1)
            .fixedSize()
            .modifier(SetColumnWidth(width: width, max: max, alignment: alignment, priority: priority))
    }
}

/// A column of the set grid: fixed on the phone. In regular it grows from
/// `width` to `max` as the row widens, ahead of the gap before the done
/// button — identically in the header and in every row, so they align.
///
/// The count's column has the higher `priority`: it takes its width first
/// and leaves the weight's column its least. Side by side as equals, the
/// weight took half of a 375pt phone's row and pushed the done button 20pt
/// past the edge (2026-12-24).
struct SetColumnWidth: ViewModifier {
    var width: CGFloat
    var max: CGFloat?
    var alignment: Alignment = .center
    var priority: Double = 1

    func body(content: Content) -> some View {
        if let max {
            content
                .frame(minWidth: width, maxWidth: max, alignment: alignment)
                .layoutPriority(priority)
        } else {
            content.frame(width: width, alignment: alignment)
        }
    }
}

struct SetRow: View {
    var number: Int
    var set: WorkoutSet
    var measure: SetMeasure
    var unit: WeightUnit
    /// The same set last time — shown greyed in an empty weight field.
    var placeholderWeight: Double?
    var isBodyweight: Bool
    /// Beat every earlier set of the exercise.
    var isRecord: Bool
    var canLog: Bool
    var focus: FocusState<UUID?>.Binding
    /// The page's clock for timed holds.
    var clock: HoldClock
    /// The set below, whose weight Return moves on to (iPad).
    var nextSetID: UUID? = nil
    var onToggle: () -> Void
    var onReps: (Int) -> Void
    var onWeight: (Double?) -> Void
    /// A timed hold stopped after this many seconds.
    var onHold: (Int) -> Void
    var onDelete: (() -> Void)?
    /// The row's grid and control sizes; nil takes the screen's.
    var metrics: Metrics? = nil

    static let spacing: CGFloat = 10
    static let inset: CGFloat = 10
    static let numberWidth: CGFloat = 26
    static let weightWidth: CGFloat = 66
    static let countWidth: CGFloat = 96
    static let holdWidth: CGFloat = 34

    /// The row's grid and control sizes, shared with `SetColumns`. Regular
    /// rows are sized for an iPad propped on a bench: 44pt targets and 16pt
    /// figures, still narrow enough (with a PR tag) for a 360pt column.
    struct Metrics {
        var spacing: CGFloat
        var inset: CGFloat
        var numberWidth: CGFloat
        var weightWidth: CGFloat
        var countWidth: CGFloat
        var holdWidth: CGFloat
        var controlHeight: CGFloat
        var stepWidth: CGFloat
        var doneSize: CGFloat
        var rowPadding: CGFloat
        var radius: CGFloat
        /// How far the weight and count columns may grow; nil keeps them
        /// fixed.
        var weightMax: CGFloat? = nil
        var countMax: CGFloat? = nil
        /// Kept for the PR tag on every row, so a record doesn't shift the
        /// columns; 0 on the phone, where the tag just takes its room.
        var recordSlot: CGFloat = 0

        static let compact = Metrics(spacing: SetRow.spacing, inset: SetRow.inset,
                                     numberWidth: SetRow.numberWidth, weightWidth: SetRow.weightWidth,
                                     countWidth: SetRow.countWidth, holdWidth: SetRow.holdWidth,
                                     controlHeight: 34, stepWidth: 30, doneSize: 36,
                                     rowPadding: 8, radius: 14)
        // 372pt at the minimum widths: the narrowest logger column.
        static let regular = Metrics(spacing: 8, inset: 10, numberWidth: 30, weightWidth: 88,
                                     countWidth: 120, holdWidth: 44, controlHeight: 44, stepWidth: 40,
                                     doneSize: 44, rowPadding: 6, radius: 16,
                                     weightMax: 132, countMax: 176, recordSlot: 30)

        /// The set list's rows (2026-11-27, "lazy thumb"): 44pt steps and
        /// a 48pt done button, on a phone too. The PR tag takes the set
        /// number's place rather than room of its own.
        /// 310pt at the minimum widths, which a 375pt phone's card leaves.
        static let thumb = Metrics(spacing: 8, inset: 4, numberWidth: 26, weightWidth: 80,
                                   countWidth: 124, holdWidth: 44, controlHeight: 44, stepWidth: 44,
                                   doneSize: 48, rowPadding: 2, radius: 16,
                                   weightMax: 110, countMax: 150, recordOnNumber: true)

        /// Puts the PR tag where the set's number goes.
        var recordOnNumber = false

        static func of(_ layout: DSLayout) -> Metrics { layout.isRegular ? .regular : .compact }
    }

    @Environment(\.dsLayout) private var layout

    /// When this set's timed hold started; nil when it isn't running.
    private var holdStart: Date? { clock.setID == set.id ? clock.start : nil }

    private var m: Metrics { metrics ?? .of(layout) }

    var body: some View {
        HStack(spacing: m.spacing) {
            numberCell

            if measure == .reps {
                WeightField(weight: set.weight, unit: unit, placeholder: placeholder,
                            isWord: placeholderWeight == nil, setID: set.id, focus: focus, nextSetID: nextSetID,
                            height: m.controlHeight, onCommit: onWeight)
                    .modifier(SetColumnWidth(width: m.weightWidth, max: m.weightMax))
                    .accessibilityLabel(unit == .kg ? "Set \(number) weight in kilograms"
                                                    : "Set \(number) weight in pounds")
                counter
            } else if let holdStart {
                runningHold(since: holdStart)
            } else {
                holdButton
                counter
            }

            Spacer(minLength: 0)

            if m.recordOnNumber {
                // The tag is on the number.
            } else if m.recordSlot > 0 {
                // Beside the done button, in a slot every row keeps.
                ZStack {
                    if isRecord { recordTag }
                }
                .frame(width: m.recordSlot)
            } else if isRecord {
                recordTag
            }

            doneButton
        }
        .padding(.horizontal, m.inset)
        .padding(.vertical, m.rowPadding)
    }

    /// The set's number, which a tap or a hold opens the set's menu on. Not
    /// a `.contextMenu` on the row: the set list is a List, which hands every
    /// context menu in a row to the row as a whole, so a hold on any set
    /// lifted the exercise's card and deleted its first set (2026-12-25; the
    /// bottle shelf had the same).
    @ViewBuilder
    private var numberCell: some View {
        if let onDelete {
            Menu {
                // The menu covers the number it stands for.
                Button(String(localized: "Delete Set \(number)", comment: "Set logger: the menu of a set's number; deletes that set"),
                       systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                numberLabel
                    .frame(width: m.numberWidth, height: m.controlHeight, alignment: .leading)
                    // 44 points wide under the thumb: from the card's edge to
                    // the weight.
                    .padding(.leading, 10)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
                    .dsHover(.highlight, radius: 10)
            }
            .buttonStyle(.borderless)
            .padding(.leading, -10)
            .padding(.trailing, -8)
        } else {
            numberLabel
                .frame(width: m.numberWidth, alignment: .leading)
        }
    }

    @ViewBuilder
    private var numberLabel: some View {
        if m.recordOnNumber && isRecord {
            recordTag
        } else {
            // Two digits fit their column at the largest text sizes.
            Text("\(number)")
                .trainFont(.title, digits: true)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(set.isCompleted ? ProgressTone.text2 : DS.silver)
                .accessibilityLabel("Set \(number)")
        }
    }

    /// A new best: the Progress tab's cup, the same in every language
    /// ("PR" until 2026-12-24, which ran out of its column as "REKORD").
    private var recordTag: some View {
        ProgressMark(kind: .record, size: layout.value(15, 16))
            .accessibilityHidden(false)
            .accessibilityLabel(m.recordOnNumber ? String(localized: "Set \(number), personal record")
                                                 : String(localized: "Personal record"))
    }

    /// Last time's weight, or what the box is for: a dash there looked
    /// switched off, and sets were saved without their weight.
    private var placeholder: String {
        if let placeholderWeight { return unit.number(placeholderWeight) }
        return isBodyweight ? String(localized: "BW", comment: "Weight field placeholder: short for bodyweight") : unit.symbol
    }

    // MARK: Reps or seconds

    private var counter: some View {
        HStack(spacing: 0) {
            stepButton("minus") { onReps(set.reps - measure.step) }
                .disabled(set.reps <= measure.step)
            Text(measure == .time ? SetMeasure.clock(set.reps) : "\(set.reps)")
                .trainFont(.title, digits: true)
                .foregroundStyle(DS.silver)
                .frame(maxWidth: .infinity)
            stepButton("plus") { onReps(set.reps + measure.step) }
        }
        .modifier(SetColumnWidth(width: m.countWidth, max: m.countMax, priority: 2))
        .background(Capsule().fill(DS.silver.opacity(0.06)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(measure == .time ? "Set \(number) time" : "Set \(number) reps")
        .accessibilityValue(measure.value(set.reps))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onReps(set.reps + measure.step)
            case .decrement: if set.reps > measure.step { onReps(set.reps - measure.step) }
            @unknown default: break
            }
        }
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: m.stepWidth > 40 ? 14 : (layout.isRegular ? 12 : 11), weight: .bold))
                .foregroundStyle(DS.silver.opacity(0.75))
                .frame(width: m.stepWidth, height: m.controlHeight)
                .contentShape(Rectangle())
                .dsHover(.highlight)
        }
        .buttonStyle(.plain)
    }

    // MARK: Timed hold

    private var holdButton: some View {
        Button {
            clock.begin(set.id)
        } label: {
            Image(systemName: "play.fill")
                .font(.system(size: layout.isRegular ? 13 : 11, weight: .bold))
                .foregroundStyle(DS.silver)
                .frame(width: m.holdWidth, height: m.controlHeight)
                .background(Circle().fill(DS.silver.opacity(0.08)))
                .dsHover(.highlight)
        }
        .buttonStyle(.plain)
        // One hold at a time.
        .disabled(!canLog || set.isCompleted || clock.start != nil)
        .opacity(canLog && !set.isCompleted && clock.start == nil ? 1 : 0.35)
        .accessibilityLabel("Start timing set \(number)")
    }

    /// Counts up from the start; Stop saves the time and marks the set done.
    private func runningHold(since start: Date) -> some View {
        TimelineView(.periodic(from: start, by: 1)) { context in
            let elapsed = max(0, Int(context.date.timeIntervalSince(start)))
            HStack(spacing: m.spacing) {
                Button {
                    if let seconds = clock.stop() { onHold(seconds) }
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: layout.isRegular ? 13 : 11, weight: .bold))
                        .foregroundStyle(DS.ink)
                        .frame(width: m.holdWidth, height: m.controlHeight)
                        .background(Circle().fill(DS.silver))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop timing set \(number)")

                HStack(spacing: 4) {
                    Text(SetMeasure.clock(elapsed))
                        .trainFont(.title, digits: true)
                        .foregroundStyle(DS.silver)
                        .contentTransition(.numericText())
                    Text("/ \(SetMeasure.clock(set.reps))")
                        .trainFont(.detail, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                }
                .modifier(SetColumnWidth(width: m.countWidth, max: m.countMax, priority: 2))
                .accessibilityElement(children: .combine)
            }
            .layoutPriority(m.countMax == nil ? 0 : 1)
            // One tap on the wrist when the target time is reached.
            .sensoryFeedback(.success, trigger: elapsed >= set.reps) { old, new in !old && new }
        }
    }

    // MARK: Done

    private var doneButton: some View {
        Button(action: onToggle) {
            Image(systemName: "checkmark")
                // "Selected" to VoiceOver, on sets not done too: the button's
                // value says it.
                .accessibilityHidden(true)
                .font(.system(size: m.doneSize > 44 ? 17 : (layout.isRegular ? 15 : 13), weight: .bold))
                .foregroundStyle(set.isCompleted ? .white : DS.silver.opacity(0.55))
                .frame(width: m.doneSize, height: m.doneSize)
                .background {
                    // The workout player's green tick.
                    if set.isCompleted {
                        Circle().fill(LinearGradient(colors: [ProgressTone.reachedTop, ProgressTone.reached],
                                                     startPoint: .top, endPoint: .bottom))
                    } else {
                        Circle().fill(DS.silver.opacity(0.07))
                    }
                }
                .overlay(Circle().strokeBorder(DS.silver.opacity(set.isCompleted ? 0 : 0.14), lineWidth: 1))
                .dsHover(.highlight)
        }
        .buttonStyle(.plain)
        .disabled(!canLog || holdStart != nil)
        .opacity(canLog ? 1 : 0.4)
        .accessibilityLabel("Set \(number) done")
        // Its own key: the set's state, not the keyboard's Done button.
        .accessibilityValue(set.isCompleted
                            ? String(localized: "set.done", defaultValue: "Done",
                                     comment: "VoiceOver value: the set is marked done")
                            : String(localized: "Not done"))
    }
}

/// A set's weight, typed in the user's unit and saved in kilograms when the
/// field loses focus or the app is left: the Lock Screen's Done Set takes the
/// saved one. Empty shows the placeholder (last time's weight). A tap
/// picks the whole number, so typing replaces it; a second one puts the
/// cursor in it (2026-12-24: the old weight had to be deleted digit by digit).
struct WeightField: View {
    var weight: Double?
    var unit: WeightUnit
    var placeholder: String
    /// The placeholder is a word ("kg"), not last time's number.
    var isWord = false
    var setID: UUID
    var focus: FocusState<UUID?>.Binding
    /// Where Return moves on to on iPad; nil there ends the typing.
    var nextSetID: UUID? = nil
    /// The field's height; nil takes the screen's.
    var height: CGFloat? = nil
    var onCommit: (Double?) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @State private var text = ""

    private var isFocused: Bool { focus.wrappedValue == setID }

    var body: some View {
        let regular = layout.isRegular
        let radius: CGFloat = regular ? 12 : 10
        TextField("", text: $text)
            .keyboardType(.decimalPad)
            .focused(focus, equals: setID)
            .multilineTextAlignment(.center)
            .trainFont(.title, digits: true)
            .foregroundStyle(DS.silver)
            .frame(maxWidth: .infinity)
            .frame(height: height ?? (regular ? 44 : 34))
            .overlay {
                if text.isEmpty {
                    Text(placeholder)
                        .trainFont(isWord ? .body : .title, .regular, digits: true)
                        .foregroundStyle(ProgressTone.text3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 6)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(DS.silver.opacity(isFocused ? 0.13 : 0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(DS.silver.opacity(isFocused ? 0.35 : 0), lineWidth: 1)
            )
            // Last time's weight, which the eye reads in an empty box.
            .accessibilityValue(text.isEmpty && !isWord ? placeholder : text)
            .onAppear(perform: show)
            .onChange(of: weight) { if !isFocused { show() } }
            .onChange(of: unit) { show() }
            .onChange(of: focus.wrappedValue) { old, new in
                if old == setID && new != setID { commit() }
                if new == setID { pickAll() }
            }
            .onChange(of: scenePhase) { _, phase in if phase != .active, isFocused { commit() } }
            .onSubmit(commit)
            .modifier(PadWeightEntry(text: $text, focus: focus, nextSetID: nextSetID))
    }

    private func show() {
        text = weight.map(unit.number) ?? ""
    }

    private func pickAll() {
        guard !text.isEmpty else { return }
        Task { @MainActor in
            // Once the tap has put its cursor down.
            try? await Task.sleep(for: .milliseconds(60))
            guard isFocused else { return }
            UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil)
        }
    }

    private func commit() {
        let typed = text.trimmingCharacters(in: .whitespaces)
        if typed.isEmpty {
            onCommit(nil)
        } else if let kg = unit.parse(typed) {
            onCommit(kg)
            text = unit.number(kg)
        } else {
            show()
        }
    }
}

/// iPad has no decimal pad: the full keyboard (or a hardware one) can type
/// anything. Keep the field to digits and one decimal separator as it's
/// typed, and let Return walk down the sets. The phone's decimal pad needs
/// none of this.
private struct PadWeightEntry: ViewModifier {
    @Binding var text: String
    var focus: FocusState<UUID?>.Binding
    var nextSetID: UUID?

    func body(content: Content) -> some View {
        if DS.isPad {
            content
                .submitLabel(nextSetID == nil ? .done : .next)
                .onChange(of: text) { _, new in
                    let clean = Self.sanitized(new)
                    if clean != new { text = clean }
                }
                // The field saves itself as focus leaves it.
                .onSubmit { focus.wrappedValue = nextSetID }
        } else {
            content
        }
    }

    /// Digits and the first decimal separator, as the locale writes it
    /// (`WeightUnit.parse` reads either "." or ",").
    static func sanitized(_ value: String) -> String {
        let separator: Character = Locale.current.decimalSeparator == "," ? "," : "."
        var result = ""
        var hasSeparator = false
        for character in value {
            if ("0"..."9").contains(character) {
                result.append(character)
            } else if character == "." || character == ",", !hasSeparator {
                // A whole-number weight never needs a leading separator.
                if result.isEmpty { result.append("0") }
                result.append(separator)
                hasSeparator = true
            }
        }
        return String(result.prefix(7))
    }
}
