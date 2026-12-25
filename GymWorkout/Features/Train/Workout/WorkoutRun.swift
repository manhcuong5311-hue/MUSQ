//
//  WorkoutRun.swift
//  GymWorkout
//
//  One workout gone through in the player (2026-12-24): which exercise is on
//  screen, which of its sets is next, and what comes after it. Everything
//  logged is the store's, read again on each look, so the group's page, the
//  Lock Screen and the player always show the same sets. Kept here is only
//  what the store has no place for: the exercise in view, the ones put off,
//  a set picked on its circle, and a number still being pressed.
//

import Foundation
import Observation

@Observable
final class WorkoutRun {
    enum Phase { case sets, finished }

    /// The set the screen is on: the next one to do, one picked, or a done
    /// one opened again.
    struct Target: Equatable {
        var number: Int
        var set: WorkoutSet
    }

    /// The day it was opened on, also once midnight has passed.
    let day: Date
    /// The group it was opened from: its exercises come first.
    let group: MuscleGroup?
    /// The hold being timed.
    let clock = HoldClock()

    private(set) var phase = Phase.sets
    private(set) var exerciseID: UUID?
    private(set) var pickedSetID: UUID?
    /// Put off with Do Later: they come back once the others are done.
    private var later: [UUID] {
        get { WorkoutPlayer.shared.putOff }
        set { WorkoutPlayer.shared.putOff = newValue }
    }
    /// The rest ran out and the screen went on by itself: the black button
    /// is pale, and takes no press, until that has been seen.
    private(set) var isSettling = false
    /// A bodyweight lift given a weight of its own.
    private(set) var loaded: Set<UUID> = []
    /// Last session's sets of the exercise on screen, and its record sets.
    private(set) var previous: PreviousPerformance?
    private(set) var records: Set<UUID> = []

    @ObservationIgnored private let store: WorkoutStore
    @ObservationIgnored private let restTimer: RestTimer
    @ObservationIgnored private let openedAt = Date()
    /// The black button takes no press before this.
    @ObservationIgnored private var heldUntil = Date.distantPast
    /// What a hold was meant to last, for when its tick is taken back: the
    /// seconds held are written over it.
    @ObservationIgnored private var goals: [UUID: Int] = [:]
    /// An exercise already finished, opened again from the list.
    @ObservationIgnored private var looksBack = false
    /// The name and the done sets `previous` and `records` were read for.
    @ObservationIgnored private var readFor: [String] = []
    /// Names swapped away, so Swap keeps bringing new ones.
    @ObservationIgnored private var shown: Set<String> = []

    init(day: Date, group: MuscleGroup?, first: UUID?, store: WorkoutStore, restTimer: RestTimer) {
        self.day = day
        self.group = group
        self.store = store
        self.restTimer = restTimer
        exerciseID = startingExercise(first)
        if exerciseID == nil { phase = .finished }
    }

    /// The screen is up: reads what the first exercise was last time.
    func begin() { catchUp() }

    // MARK: - The exercises

    var session: WorkoutSession? { store.session(on: day) }

    /// The day's exercises as its lists show them, the group it was opened
    /// from first.
    var exercises: [WorkoutExercise] {
        guard let session else { return [] }
        let groups = session.groups
        let ordered = group.map { first in groups.filter { $0 == first } + groups.filter { $0 != first } } ?? groups
        return ordered.flatMap { group in session.exercises.filter { $0.group == group } }
    }

    var current: WorkoutExercise? { exerciseID.flatMap { id in session?.exercises.first { $0.id == id } } }

    /// Still has sets to do, and wasn't ended early.
    static func isOpen(_ exercise: WorkoutExercise) -> Bool {
        !exercise.isCompleted && exercise.sets.contains { !$0.isCompleted }
    }

    /// The one asked for; else the one begun last; else the first to do.
    /// Within the group it was opened from before the others.
    private func startingExercise(_ asked: UUID?) -> UUID? {
        let all = exercises
        if let asked, all.contains(where: { $0.id == asked }) {
            looksBack = !all.contains { $0.id == asked && Self.isOpen($0) }
            return asked
        }
        let open = all.filter(Self.isOpen)
        return (Self.goOn(with: open.filter { $0.group == group }) ?? Self.goOn(with: open))?.id
    }

    /// The one to go on with among exercises that still have sets to do: the
    /// one begun last, else the first; one put off only when no other is left.
    static func goOn(with open: [WorkoutExercise]) -> WorkoutExercise? {
        let now = open.filter { !WorkoutPlayer.shared.putOff.contains($0.id) }
        let list = now.isEmpty ? open : now
        func last(_ exercise: WorkoutExercise) -> Date { exercise.completedSets.compactMap(\.completedAt).max() ?? .distantPast }
        return list.filter { !$0.completedSets.isEmpty }.max { last($0) < last($1) } ?? list.first
    }

    /// The next exercise to do after `id`, round to the top; the ones put
    /// off come once nothing else is left.
    private func next(after id: UUID?) -> WorkoutExercise? {
        let all = exercises
        let start = all.firstIndex { $0.id == id }.map { $0 + 1 } ?? 0
        let open = (all[start...] + all[..<start]).filter { $0.id != id && Self.isOpen($0) }
        return open.first { !later.contains($0.id) } ?? later.lazy.compactMap { id in open.first { $0.id == id } }.first
    }

    /// Another exercise is waiting, so this one can be put off.
    var canDoLater: Bool { current.map { Self.isOpen($0) } == true && hasNext }
    var hasNext: Bool { next(after: exerciseID) != nil }

    /// Opens an exercise: the next one, or one picked from the list, from
    /// the last screen too.
    func show(_ id: UUID) {
        commit()
        clock.stop()
        pickedSetID = nil
        phase = .sets
        exerciseID = id
        later.removeAll { $0 == id }
        looksBack = !(current.map(Self.isOpen) ?? false)
        isSettling = false
        markMoved()
        read()
    }

    /// The machine is taken: this one goes behind the others.
    func doLater() {
        guard let id = current?.id, let next = next(after: id) else { return }
        show(next.id)
        later.append(id)
    }

    /// On to the next exercise, or to the end of the workout.
    func moveOn() {
        if let next = next(after: exerciseID) {
            show(next.id)
        } else {
            endWorkout()
        }
    }

    /// To the last screen, also with sets left; every exercise can still be
    /// opened again from there.
    func endWorkout() {
        commit()
        clock.stop()
        // The last set started a rest too; nothing follows it.
        restTimer.skip()
        pickedSetID = nil
        isSettling = false
        markMoved()
        guard session?.hasCompletedSets == true else {
            // Every exercise ended without a set: no workout to celebrate.
            WorkoutPlayer.shared.close()
            return
        }
        phase = .finished
    }

    /// The player is closing: nothing pressed is lost, a hold is given up.
    func leave() {
        commit()
        clock.stop()
    }

    /// Ends an exercise with sets left; they don't count.
    func endExercise(_ id: UUID) {
        guard let exercise = store.exercise(id: id), Self.isOpen(exercise) else { return }
        commit()
        if id == exerciseID { clock.stop() }
        store.completeExercise(id: id)
        if id == exerciseID { moveOn() }
    }

    /// After any change to the day's sets, made here, on the Lock Screen or
    /// by a sheet: lets go of what is no longer there, and leaves an
    /// exercise whose last set was done.
    func catchUp() {
        guard phase == .sets else { return }
        if let held = clock.setID, current?.sets.contains(where: { $0.id == held && !$0.isCompleted }) != true { clock.stop() }
        if let picked = pickedSetID, current?.sets.contains(where: { $0.id == picked }) != true { pickedSetID = nil }
        read()
        guard !looksBack, pickedSetID == nil, current.map(Self.isOpen) != true else { return }
        moveOn()
    }

    /// Reads the history for the exercise on screen, only when it or its done
    /// sets changed: both go through every session.
    private func read() {
        guard let current else { return }
        let key = [current.exerciseName] + current.completedSets.map { "\($0.id)·\($0.weight ?? 0)·\($0.reps)" }
        guard key != readFor else { return }
        if key.first != readFor.first {
            previous = PerformanceHistory.previous(of: current.exerciseName, before: day, in: store.sessions)
                .flatMap { $0.measure == current.setMeasure ? $0 : nil }
            // Planned before the last time it was done: takes the newer numbers.
            if let latest = previous?.day, let filledFrom = current.prefilledFrom, filledFrom != latest {
                store.refreshPrefill(exerciseID: current.id)
            }
        }
        records = PerformanceHistory.recordSetIDs(for: current.exerciseName, in: store.sessions)
        readFor = key
    }

    // MARK: - The set

    var target: Target? {
        guard let current else { return nil }
        if let id = clock.setID ?? pickedSetID, let index = current.sets.firstIndex(where: { $0.id == id }) {
            return Target(number: index + 1, set: current.sets[index])
        }
        return SetLogging.nextOpenSet(of: current).map { Target(number: $0.number, set: $0.set) }
    }

    /// A done set is open again, to be put right.
    var isCorrecting: Bool { target?.set.isCompleted == true }

    /// The set that follows the rest: the one on screen, or the next to do
    /// while a done one is open. Nil when the exercise has none left.
    var nextNumber: Int? {
        if let target, !target.set.isCompleted { return target.number }
        return current.flatMap(SetLogging.nextOpenSet)?.number
    }

    /// The rest on screen leads to another exercise than the one whose set
    /// was done last, here or on the Lock Screen.
    var isNewExercise: Bool {
        // A finished one opened again isn't what comes next.
        guard current.map(Self.isOpen) == true else { return false }
        let done = (session?.exercises ?? []).flatMap { exercise in
            exercise.completedSets.compactMap { set in set.completedAt.map { (id: exercise.id, at: $0) } }
        }
        guard let last = done.max(by: { $0.at < $1.at }) else { return false }
        return last.id != exerciseID
    }

    /// A tap on a set's circle: does that one now, or opens a done one.
    func pick(_ setID: UUID) {
        commit()
        guard clock.setID == nil, let set = current?.sets.first(where: { $0.id == setID }) else { return }
        isSettling = false
        // The circle that is already open closes again.
        pickedSetID = pickedSetID == setID ? nil : setID
        if !set.isCompleted, current.flatMap(SetLogging.nextOpenSet)?.set.id == setID { pickedSetID = nil }
        if pickedSetID == nil { catchUp() }
    }

    func addSet() {
        guard let id = current?.id else { return }
        commit()
        store.addSet(exerciseID: id)
        looksBack = false
        pickedSetID = nil
    }

    func deleteSet(_ setID: UUID) {
        guard let current, current.sets.count > 1 else { return }
        commit()
        if clock.setID == setID { clock.stop() }
        store.removeSet(exerciseID: current.id, setID: setID)
        SetLogging.afterRemove(exerciseID: current.id, store: store)
        catchUp()
    }

    /// Takes a set's tick back; it is then the one to do.
    func untick(_ setID: UUID) {
        guard let current, let set = current.sets.first(where: { $0.id == setID && $0.isCompleted }) else { return }
        commit()
        // The rest it started goes with it.
        let latest = (session?.exercises ?? []).flatMap(\.completedSets).compactMap(\.completedAt).max()
        if let latest, set.completedAt == latest { restTimer.skip() }
        store.toggleSet(exerciseID: current.id, setID: setID)
        if current.isTimed {
            store.setReps(goals.removeValue(forKey: setID) ?? current.repRange.lower, exerciseID: current.id, setID: setID)
        }
        looksBack = false
        pickedSetID = nil
        read()
    }

    /// The screen moved on under the thumb a moment ago: the second tap of a
    /// double tap isn't an answer to what is there now.
    var justMoved: Bool { Date() < heldUntil }
    func markMoved(for seconds: TimeInterval = 0.8) { heldUntil = max(heldUntil, Date().addingTimeInterval(seconds)) }

    /// The screen goes on by itself after a rest. A thumb on its way to
    /// "Start Now" would land on "Finish Set", and no set is done this soon.
    func settle() {
        guard current?.isTimed == false, target?.set.isCompleted == false else { return }
        isSettling = true
        settling?.cancel()
        settling = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2.5)) } catch { return }
            self?.isSettling = false
        }
    }

    @ObservationIgnored private var settling: Task<Void, Never>?

    /// Sets done in the workout, for the tick's haptic.
    var doneCount: Int { session?.completedSetCount ?? 0 }

    /// Marks the set done, with the numbers on screen or the seconds held.
    /// True when it did.
    @discardableResult
    func finishSet(_ setID: UUID? = nil) -> Bool {
        let shown = setID == nil || setID == target?.set.id ? weight : nil
        commit()
        let wanted = setID ?? target?.set.id
        guard let current, let set = current.sets.first(where: { $0.id == wanted }), !set.isCompleted else { return false }
        // What the screen showed is what was lifted.
        if set.weight == nil, let shown, !current.isTimed { store.setWeight(shown, exerciseID: current.id, setID: set.id) }
        let held = clock.setID == set.id ? clock.stop() : nil
        if let held {
            goals[set.id] = set.reps
            store.completeHold(seconds: held, exerciseID: current.id, setID: set.id)
        } else {
            store.toggleSet(exerciseID: current.id, setID: set.id)
        }
        SetLogging.afterToggle(exerciseID: current.id, setID: set.id, store: store, restTimer: restTimer)
        pickedSetID = nil
        markMoved()
        looksBack = looksBack && self.current?.sets.contains { !$0.isCompleted } == true
        catchUp()
        return true
    }

    /// Closes a done set that was opened again.
    func closeCorrection() {
        commit()
        pickedSetID = nil
        markMoved()
        catchUp()
    }

    func startHold() {
        guard let target, !target.set.isCompleted else { return }
        commit()
        // Holding is not resting.
        restTimer.skip()
        clock.begin(target.set.id)
        markMoved()
    }

    // MARK: - Its numbers

    /// A number being pressed: written half a second after the last press,
    /// since every change writes the whole history to disk.
    private struct Draft: Equatable {
        let exerciseID: UUID
        let setID: UUID
        var weight: Double?
        var hasWeight = false
        var count: Int?
    }

    private var draft: Draft?
    @ObservationIgnored private var saver: Task<Void, Never>?

    /// Kilograms; nil until one is entered. A set without one shows last
    /// time's, else the one of the set before it, which ticking it writes.
    var weight: Double? {
        guard let current, let target else { return nil }
        if let draft, draft.setID == target.set.id, draft.hasWeight { return draft.weight }
        if let weight = target.set.weight { return weight }
        guard !target.set.isCompleted, !current.isTimed else { return nil }
        return previous?.set(at: target.number - 1)?.weight ?? current.sets.prefix(target.number - 1).last { $0.weight != nil }?.weight
    }

    /// Reps, or seconds held.
    var count: Int {
        guard let target else { return 0 }
        if let draft, draft.setID == target.set.id, let count = draft.count { return count }
        return target.set.reps
    }

    /// Whether the screen has a weight: always, but for a hold and for a
    /// bodyweight lift nobody loaded.
    var hasWeight: Bool {
        guard let current, !current.isTimed else { return false }
        return (weight ?? 0) > 0 || loaded.contains(current.id) || !ExerciseCatalog.isBodyweight(current.exerciseName)
    }

    func addWeight() {
        if let id = current?.id { loaded.insert(id) }
    }

    /// One press of − (-1) or + (1).
    func stepWeight(_ way: Double) {
        guard let current else { return }
        let unit = store.unit
        guard let weight else {
            if way > 0 { enter(weight: unit.toKilograms(Self.firstWeight(current.exerciseName, unit: unit))) }
            return
        }
        let grain: Double = unit == .kg ? 100 : 10
        let value = (unit.fromKilograms(weight) * grain).rounded() / grain
        let next = max(0, value + way * Self.step(current.exerciseName, from: value, up: way > 0, unit: unit))
        // Down to nothing on a bodyweight lift keeps its keys on screen.
        loaded.insert(current.id)
        enter(weight: unit.toKilograms(next))
    }

    func stepCount(_ way: Int) {
        guard let step = current?.setMeasure.step else { return }
        // Seconds go to the next five, whatever was held before.
        let next = way > 0 ? (count / step + 1) * step : ((count + step - 1) / step - 1) * step
        enter(count: next)
    }

    func enter(weight: Double) {
        edit {
            $0.weight = weight
            $0.hasWeight = true
        }
    }

    func enter(count: Int) {
        let least = current?.setMeasure.step ?? 1
        edit { $0.count = max(least, count) }
    }

    private func edit(_ change: (inout Draft) -> Void) {
        guard let current, let target else { return }
        if draft?.setID != target.set.id { commit() }
        var new = draft ?? Draft(exerciseID: current.id, setID: target.set.id)
        change(&new)
        draft = new
        saver?.cancel()
        saver = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
            self?.commit()
        }
    }

    /// Writes a number still waiting to be saved.
    func commit() {
        saver?.cancel()
        saver = nil
        guard let draft else { return }
        if store.exercise(id: draft.exerciseID)?.sets.contains(where: { $0.id == draft.setID }) == true {
            if draft.hasWeight { store.setWeight(draft.weight, exerciseID: draft.exerciseID, setID: draft.setID) }
            if let count = draft.count { store.setReps(count, exerciseID: draft.exerciseID, setID: draft.setID) }
        }
        self.draft = nil
    }

    /// Where + starts on a lift done for the first time: the empty bar, or a
    /// light pair.
    private static func firstWeight(_ name: String, unit: WeightUnit) -> Double {
        switch ExerciseCatalog.exercise(named: name)?.equipment {
        case "BARBELL", "SAFETY BAR", "TRAP BAR", "LANDMINE": return unit == .kg ? 20 : 45
        case "EZ BAR": return unit == .kg ? 10 : 25
        default: return unit == .kg ? 5 : 10
        }
    }

    /// Plates go up by 2.5 kg (5 lb); light dumbbells and kettlebells by less.
    private static func step(_ name: String, from value: Double, up: Bool, unit: WeightUnit) -> Double {
        let light = unit == .kg ? 10.0 : 20.0
        let equipment = ExerciseCatalog.exercise(named: name)?.equipment
        guard equipment == "DUMBBELL" || equipment == "KETTLEBELL", up ? value < light : value <= light else {
            return unit == .kg ? 2.5 : 5
        }
        return unit == .kg ? 1 : 2.5
    }

    // MARK: - Going up

    /// The weight step due: every set last time reached the top of the
    /// target, and no set today has got there yet (`SetLogger` asks the same).
    var stepDue: Double? {
        guard let current, let previous, let target, !current.isCompleted, !target.set.isCompleted,
              let step = ProgressionStep.increment(after: previous, target: current.repRange, unit: store.unit),
              // The plan is filled in with the step already taken, each set
              // from its own weight of last time.
              let own = previous.set(at: target.number - 1)?.weight, (weight ?? 0) < own + step - 0.001 else { return nil }
        let goal = (previous.sets.compactMap(\.weight).max() ?? 0) + step
        return current.completedSets.contains { ($0.weight ?? 0) >= goal - 0.001 } ? nil : step
    }

    /// Puts the sets not done on that step.
    func takeStep() {
        guard let id = current?.id else { return }
        saver?.cancel()
        draft = nil
        store.addProgressionStep(exerciseID: id)
    }

    // MARK: - Another exercise in its place

    /// Only before its first set: swapping drops what was logged.
    var canSwap: Bool { current.map { $0.completedSets.isEmpty } ?? false }

    /// A similar lift not done lately and not in the workout; nil when there
    /// is none.
    func similar() -> String? {
        guard let current else { return nil }
        let taken = Set(exercises.map(\.exerciseName))
        shown.insert(current.exerciseName)
        let level = store.level(for: current.group, on: day) ?? store.defaultLevel(for: current.group)
        return ExerciseRotation.replacement(for: current.exerciseName,
                                            context: store.rotationContext(for: current.group, level: level, on: day),
                                            avoid: taken.union(shown), thenAvoid: taken)
    }

    /// Puts `name` in the place of the exercise `id`; returns that one as it
    /// was, for Undo.
    func swap(_ id: UUID, to name: String) -> WorkoutExercise? {
        commit()
        guard let old = store.exercise(id: id), old.completedSets.isEmpty, old.exerciseName != name else { return nil }
        shown.insert(name)
        store.replaceExercise(id: id, with: name)
        changed(id)
        return old
    }

    /// Takes a swap back, with the numbers the exercise had.
    func putBack(_ old: WorkoutExercise) {
        commit()
        store.restoreExercise(old)
        changed(old.id)
    }

    private func changed(_ id: UUID) {
        loaded.remove(id)
        guard id == exerciseID else { return }
        clock.stop()
        pickedSetID = nil
        read()
    }

    func edit(_ id: UUID, sets: Int, reps: RepRange) {
        commit()
        store.updateTarget(id: id, sets: sets, reps: reps)
        catchUp()
    }

    // MARK: - The end

    struct Summary: Equatable {
        var exercises = 0
        var sets = 0
        /// Sets still to do, without those of an exercise ended early.
        var left = 0
        var minutes = 0
        /// Exercises with a set better than on any other day.
        var records = 0

        /// How much of the workout was done.
        var share: Double { left == 0 ? 1 : Double(sets) / Double(max(sets + left, 1)) }
    }

    var summary: Summary {
        guard let session else { return Summary() }
        let done = session.exercises.filter { !$0.completedSets.isEmpty }
        // As on Today; one too short for that, by the clock since it opened.
        let minutes = TrainingEnergy.length(of: session) ?? {
            let times = done.flatMap(\.completedSets).compactMap(\.completedAt)
            guard let first = times.min(), let last = times.max() else { return 0 }
            let taken = Int((last.timeIntervalSince(min(openedAt, first)) / 60).rounded())
            return min(TrainingEnergy.shortest, max(1, taken))
        }()
        let records = done.filter { exercise in
            let marked = PerformanceHistory.recordSetIDs(for: exercise.exerciseName, in: store.sessions)
            return exercise.completedSets.contains {
                marked.contains($0.id) && PerformanceHistory.beatsOtherDays($0.id, of: exercise.exerciseName, in: store.sessions)
            }
        }.count
        let left = session.exercises.filter(Self.isOpen).reduce(0) { $0 + $1.sets.count - $1.completedSets.count }
        return Summary(exercises: done.count, sets: session.completedSetCount, left: left, minutes: minutes, records: records)
    }

    /// Complete Workout, with Train's tick and Today's mascot told, since the
    /// player's own end screen has already celebrated it.
    func completeWorkout() {
        commit()
        store.completeWorkout(on: day)
        if let id = session?.id, SuccessMoments.claim(.workout, id: id) { MascotDirector.shared.post(.workoutDone) }
    }
}
