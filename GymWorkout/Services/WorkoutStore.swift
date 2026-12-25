//
//  WorkoutStore.swift
//  GymWorkout
//
//  The single owner of workout history. Every change goes through here and is
//  written to a JSON file in Application Support, so history survives a
//  relaunch. The file format is plain Codable, which keeps it easy to swap for
//  SwiftData or iCloud later without touching the views.
//

import Foundation
import Observation

@Observable
final class WorkoutStore {

    private(set) var sessions: [WorkoutSession] = []
    var experience: TrainingExperience = .beginner {
        didSet { if experience != oldValue && !isLoading { save() } }
    }
    var unit: WeightUnit = .kg {
        didSet { if unit != oldValue && !isLoading { save() } }
    }
    var rest: RestSetting = .auto {
        didSet { if rest != oldValue && !isLoading { save() } }
    }
    /// The onboarding answers; nil until onboarding is finished.
    var profile: UserProfile? {
        didSet {
            if profile?.health != oldValue?.health { adaptedPresets = [:] }
            if !isLoading { keepGoal(of: oldValue) }
            if profile != oldValue && !isLoading { save() }
        }
    }
    /// The weekly goals before today's, oldest first, so Progress judges a
    /// week by the goal it was trained toward: raising 3 days to 4 doesn't
    /// turn ten good weeks into misses (2026-12-23).
    private(set) var pastGoals: [PastGoal] = []

    struct PastGoal: Codable, Hashable {
        /// The first day of the week the goal was changed in: every earlier
        /// week had it.
        let until: Date
        /// Workouts a week; nil without a schedule.
        let workouts: Int?
    }
    /// Built-in presets adapted to the health answers, by `presetKey`. The
    /// adaptation scans the library for each ruled-out exercise, and Train
    /// asks for every group's list on each render.
    @ObservationIgnored private var adaptedPresets: [String: [PresetItem]] = [:]
    /// Exercises saved with the heart, by name.
    private(set) var saved: Set<String> = []
    /// The user's own presets, keyed by `presetKey`: `MuscleGroup.rawValue`
    /// for Preset 1 (the one list earlier builds saved), "chest#2" and
    /// "chest#3" for the others.
    private(set) var customPresets: [String: [PresetItem]] = [:]
    /// Rest after each set of an exercise, by exercise name, where the user
    /// picked one on the set list (2026-11-27): `ExerciseRest` raw values.
    /// Exercises without one follow `rest`. Kept as plain numbers so a
    /// choice a later build adds never makes the file unreadable.
    private(set) var restOverrides: [String: Int] = [:]

    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored private let calendar = Calendar.current

    init(fileURL: URL = WorkoutStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
    }

    // MARK: - Reading

    func session(on day: Date) -> WorkoutSession? {
        let start = calendar.startOfDay(for: day)
        return sessions.first { $0.day == start }
    }

    func exercises(for group: MuscleGroup, on day: Date) -> [WorkoutExercise] {
        session(on: day)?.exercises.filter { $0.group == group } ?? []
    }

    func level(for group: MuscleGroup, on day: Date) -> PresetLevel? {
        guard let session = session(on: day) else { return nil }
        if let mine = session.mineGroups,
           let saved = PresetLevel.saved.first(where: { mine.contains(Self.presetKey(group, $0)) }) {
            return saved
        }
        return session.levels[group.rawValue]
    }

    func exercise(id: UUID) -> WorkoutExercise? {
        for session in sessions {
            if let match = session.exercises.first(where: { $0.id == id }) { return match }
        }
        return nil
    }

    func day(ofExercise id: UUID) -> Date? {
        sessions.first { $0.exercises.contains { $0.id == id } }?.day
    }

    /// The exercise's sets the last earlier day it was done — what this
    /// session is trying to beat.
    func previousPerformance(forExercise id: UUID) -> PreviousPerformance? {
        guard let item = exercise(id: id), let day = day(ofExercise: id) else { return nil }
        return PerformanceHistory.previous(of: item.exerciseName, before: day, in: sessions)
    }

    /// Workouts finished with Complete Workout. Ads wait for the first ones.
    var completedWorkoutCount: Int {
        sessions.reduce(0) { $0 + ($1.completedAt == nil ? 0 : 1) }
    }

    /// Days with at least one completed set — the calendar's markers.
    var trainedDays: Set<Date> {
        Set(sessions.filter(\.hasCompletedSets).map(\.day))
    }

    var recoverySettings: RecoverySettings { RecoverySettings(experience: experience) }

    /// Which exercises suit the profile's health answers.
    var safety: ExerciseSafety { ExerciseSafety(profile: profile) }

    /// The preset level a group opens on when the day doesn't have one yet.
    var suggestedLevel: PresetLevel {
        ProgramAdvisor.suggestedLevel(for: profile, experience: experience)
    }

    /// The list a group starts from: the user's first saved preset, else
    /// the suggested one.
    func defaultLevel(for group: MuscleGroup) -> PresetLevel {
        savedLevels(for: group).first ?? suggestedLevel
    }

    /// The last day each exercise had a completed set.
    var lastDoneDates: [String: Date] {
        var dates: [String: Date] = [:]
        for session in sessions {
            for exercise in session.exercises where !exercise.completedSets.isEmpty {
                dates[exercise.exerciseName] = max(dates[exercise.exerciseName] ?? .distantPast, session.day)
            }
        }
        return dates
    }

    /// The walk to suggest after a workout, for a weight-loss goal only.
    var walkSuggestion: WalkSuggestion? {
        guard let profile, profile.goal == .loseWeight else { return nil }
        return ProgramAdvisor.walk(for: profile, experience: experience)
    }

    func recoveryRecords(at date: Date = Date()) -> [MuscleGroup: MuscleTrainingRecord] {
        RecoveryCalculator(settings: recoverySettings).records(from: sessions, now: date)
    }

    /// The same, from the days before `day` alone: what that day's workout
    /// starts from. Its own sets don't make the muscle being trained a tired
    /// one (2026-12-24).
    func recoveryRecords(at date: Date, before day: Date) -> [MuscleGroup: MuscleTrainingRecord] {
        let start = Calendar.current.startOfDay(for: day)
        return RecoveryCalculator(settings: recoverySettings).records(from: sessions.filter { $0.day < start }, now: date)
    }

    /// Every group the split trains, for Balance's weekly sets.
    var roundSplit: Set<MuscleGroup> {
        Set(ProgramAdvisor.rotation(for: profile).joined()).intersection(PresetProvider.trainableGroups)
    }

    // MARK: - Presets → plan

    /// The exercises a preset would add, not yet saved. Pass these back to a
    /// mutation to save them with the same ids. With a `day`, each comes
    /// filled with last time's weights and reps (`prefilled`) — what the
    /// list logs on; without one, just the names and targets.
    func preview(_ group: MuscleGroup, level: PresetLevel, on day: Date? = nil) -> [WorkoutExercise] {
        // The user's own lists stay as they saved them; the built-in ones
        // follow the health answers (see `ExerciseSafety`).
        let items = level.isSaved
            ? customPresets[Self.presetKey(group, level)] ?? []
            : adaptedPreset(group, level: level)
        return items.compactMap { item in
            guard let exercise = makeExercise(item.exerciseName, group: group, sets: item.sets, reps: item.reps) else {
                return nil
            }
            return day.map { prefilled(exercise, on: $0) } ?? exercise
        }
    }

    private func adaptedPreset(_ group: MuscleGroup, level: PresetLevel) -> [PresetItem] {
        // Not presetKey: that is the saved presets' key, the same for Basic
        // and Advanced, so one level would answer for both.
        let key = "\(group.rawValue)|\(level.rawValue)"
        if let cached = adaptedPresets[key] { return cached }
        let items = safety.adapted(PresetProvider.preset(for: group, level: level)?.items ?? [], group: group, level: level)
        adaptedPresets[key] = items
        return items
    }

    /// Saves `planned` (usually a preview) as the group's plan for the day if
    /// the day has none for that group yet.
    func ensurePlan(_ group: MuscleGroup, on day: Date, level: PresetLevel,
                    planned: [WorkoutExercise]) {
        mutateSession(on: day) { session in
            // A group already on the day keeps its level: exercises added
            // from the library aren't the user's saved list, say.
            guard !session.exercises.contains(where: { $0.group == group }) else { return }
            setLevel(level, for: group, in: &session)
            session.exercises.append(contentsOf: planned)
            // New work reopens a finished workout so it can be completed again.
            if !planned.isEmpty { session.completedAt = nil }
        }
    }

    /// Switches Basic/Advanced. Exercises already started are kept; the rest
    /// are replaced by the other preset.
    func switchLevel(_ group: MuscleGroup, on day: Date, to level: PresetLevel) {
        // Filled from the history before the session is opened for writing:
        // reading `sessions` inside the mutation would overlap it.
        let planned = preview(group, level: level, on: day)
        mutateSession(on: day) { session in
            setLevel(level, for: group, in: &session)
            let started = session.exercises.filter { $0.group == group && !$0.completedSets.isEmpty }
            let names = Set(started.map(\.exerciseName))
            session.exercises.removeAll { $0.group == group && $0.completedSets.isEmpty }
            let fresh = planned.filter { !names.contains($0.exerciseName) }
            session.exercises.append(contentsOf: fresh)
        }
    }

    /// Puts a group's list back as it was before a switch, its level with
    /// it. What was logged since stays: an exercise with sets done keeps
    /// them, and one that wasn't on the list is added to it.
    func restoreExercises(_ exercises: [WorkoutExercise], level: PresetLevel?, for group: MuscleGroup, on day: Date) {
        mutateSession(on: day) { session in
            var logged = session.exercises.filter { $0.group == group && !$0.completedSets.isEmpty }
            let at = session.exercises.firstIndex { $0.group == group } ?? session.exercises.count
            session.exercises.removeAll { $0.group == group }
            let kept = exercises.map { old -> WorkoutExercise in
                // By name too: a lift on both lists came back from the
                // switch with a new id.
                guard let index = logged.firstIndex(where: { $0.id == old.id })
                        ?? logged.firstIndex(where: { $0.exerciseName == old.exerciseName }) else { return old }
                return logged.remove(at: index)
            }
            session.exercises.insert(contentsOf: kept + logged, at: min(at, session.exercises.count))
            setLevel(level, for: group, in: &session)
        }
    }

    /// "Add to Today" from the Muscles tab: the user's first preset or the
    /// suggested one, unless the group is already planned today.
    func addToToday(_ group: MuscleGroup) {
        let level = self.level(for: group, on: Date()) ?? defaultLevel(for: group)
        ensurePlan(group, on: Date(), level: level, planned: preview(group, level: level, on: Date()))
    }

    /// Records which list a day's plan follows without touching its exercises
    /// — after saving the plan as the user's own list, say.
    func markLevel(_ level: PresetLevel, for group: MuscleGroup, on day: Date) {
        mutateSession(on: day) { setLevel(level, for: group, in: &$0) }
    }

    func removeGroup(_ group: MuscleGroup, on day: Date) {
        mutateSession(on: day) { session in
            session.exercises.removeAll { $0.group == group }
            session.levels[group.rawValue] = nil
            let keys = Self.presetKeys(group)
            session.mineGroups?.removeAll { keys.contains($0) }
            if session.mineGroups?.isEmpty == true { session.mineGroups = nil }
        }
    }

    // MARK: - Editing the plan

    func addExercise(named name: String, to group: MuscleGroup, on day: Date) {
        let target = ExerciseCatalog.measure(forExerciseNamed: name).defaultTarget
        guard let made = makeExercise(name, group: group, sets: 3, reps: target) else { return }
        let exercise = prefilled(made, on: day)
        mutateSession(on: day) { session in
            session.exercises.append(exercise)
            session.completedAt = nil
        }
    }

    func removeExercise(id: UUID) {
        mutateExercises { $0.removeAll { $0.id == id } }
    }

    /// Swaps in another exercise with the same sets and target. Swapping
    /// between reps and a timed hold takes the new kind's default target.
    /// Not one with a set done: the Lock Screen may have marked it while the
    /// list to choose from was open.
    func replaceExercise(id: UUID, with name: String) {
        // Built before the write: filling it reads `sessions`.
        guard let current = exercise(id: id), current.completedSets.isEmpty,
              let replacement = swapped(current, to: name, on: day(ofExercise: id)) else { return }
        mutateExercise(id: id) { $0 = replacement }
    }

    /// Puts an exercise back as it was before a swap, with its numbers, as
    /// long as nothing was done of the one that took its place.
    func restoreExercise(_ old: WorkoutExercise) {
        guard let now = exercise(id: old.id), now.completedSets.isEmpty else { return }
        mutateExercise(id: old.id) { $0 = old }
    }

    /// `exercise` with `name` in its place: the same id, group and set
    /// count, no sets done. The target stays when the new exercise moves the
    /// same way; otherwise it takes its own (a fly swapped in for a bench
    /// press doesn't keep 6-10 reps). For lists not saved to a day yet; with
    /// the list's `day`, filled with last time's numbers (`prefilled`).
    func swapped(_ exercise: WorkoutExercise, to name: String, on day: Date? = nil) -> WorkoutExercise? {
        let measure = ExerciseCatalog.measure(forExerciseNamed: name)
        let samePattern = MovementPattern(exerciseNamed: name) == MovementPattern(exerciseNamed: exercise.exerciseName)
        let kept = measure == exercise.setMeasure && samePattern ? exercise.repRange : ExerciseRotation.target(for: name)
        let target = safety.adjusted(kept, measure: measure)
        guard var replacement = makeExercise(name, group: exercise.group,
                                             sets: exercise.sets.count, reps: target) else { return nil }
        replacement.id = exercise.id
        return day.map { prefilled(replacement, on: $0) } ?? replacement
    }

    /// Reorders within one group's block, leaving other groups in place.
    func moveExercises(in group: MuscleGroup, on day: Date, from source: IndexSet, to destination: Int) {
        mutateSession(on: day) { session in
            let slots = session.exercises.indices.filter { session.exercises[$0].group == group }
            let block = slots.map { session.exercises[$0] }
            // Same semantics as SwiftUI's `move(fromOffsets:toOffset:)`.
            let moving = source.map { block[$0] }
            var reordered = block.enumerated().filter { !source.contains($0.offset) }.map(\.element)
            let insertAt = destination - source.filter { $0 < destination }.count
            reordered.insert(contentsOf: moving, at: min(max(insertAt, 0), reordered.count))
            for (slot, exercise) in zip(slots, reordered) { session.exercises[slot] = exercise }
        }
    }

    /// Changes the set count and rep target. Completed sets are never removed.
    /// A new target sends the unfinished sets to its lower bound; the same one
    /// keeps their reps. Sets added copy the last one's weight and reps.
    func updateTarget(id: UUID, sets count: Int, reps range: RepRange) {
        mutateExercise(id: id) { exercise in
            if exercise.repRange != range {
                for index in exercise.sets.indices where !exercise.sets[index].isCompleted {
                    exercise.sets[index].reps = range.lower
                }
                exercise.prefilledFrom = nil
            }
            exercise.repRange = range
            while exercise.sets.count < count {
                let last = exercise.sets.last
                exercise.sets.append(WorkoutSet(reps: last?.reps ?? range.lower,
                                                weight: exercise.isTimed ? nil : last?.weight))
            }
            while exercise.sets.count > max(count, exercise.completedSets.count),
                  let last = exercise.sets.lastIndex(where: { !$0.isCompleted }) {
                exercise.sets.remove(at: last)
            }
        }
    }

    // MARK: - Logging sets

    /// Marks a set done or not done. A set marked done with no weight entered
    /// takes the weight shown as its placeholder — the same set last time —
    /// so repeating last session's load is a single tap.
    func toggleSet(exerciseID: UUID, setID: UUID) {
        guard let day = day(ofExercise: exerciseID) else { return }
        let stamp = completionTime(on: day)
        let previous = previousPerformance(forExercise: exerciseID)
        mutateExercise(id: exerciseID) { exercise in
            guard let index = exercise.sets.firstIndex(where: { $0.id == setID }) else { return }
            exercise.sets[index].isCompleted.toggle()
            exercise.sets[index].completedAt = exercise.sets[index].isCompleted ? stamp : nil
            if exercise.sets[index].isCompleted, exercise.sets[index].weight == nil, !exercise.isTimed,
               previous?.measure == exercise.setMeasure {
                exercise.sets[index].weight = previous?.set(at: index)?.weight
            }
            if !exercise.sets[index].isCompleted { exercise.isCompleted = false }
        }
    }

    func setReps(_ reps: Int, exerciseID: UUID, setID: UUID) {
        mutateExercise(id: exerciseID) { exercise in
            guard let index = exercise.sets.firstIndex(where: { $0.id == setID }) else { return }
            exercise.sets[index].reps = max(1, reps)
            exercise.prefilledFrom = nil
        }
    }

    /// Sets a set's weight, in kilograms (nil clears it). Later sets not yet
    /// done follow it when they were blank or had its old weight — last
    /// time's, say (2026-12-07) — so a working weight is typed once; a later
    /// set with a weight of its own (a pyramid) keeps it.
    func setWeight(_ kg: Double?, exerciseID: UUID, setID: UUID) {
        mutateExercise(id: exerciseID) { exercise in
            guard let index = exercise.sets.firstIndex(where: { $0.id == setID }),
                  exercise.sets[index].weight != kg else { return }
            let old = exercise.sets[index].weight
            exercise.sets[index].weight = kg
            exercise.prefilledFrom = nil
            guard kg != nil else { return }
            for later in exercise.sets.indices where later > index && !exercise.sets[later].isCompleted
                && (exercise.sets[later].weight == nil || exercise.sets[later].weight == old) {
                exercise.sets[later].weight = kg
            }
        }
    }

    /// Saves a timed hold's length and marks the set done.
    func completeHold(seconds: Int, exerciseID: UUID, setID: UUID) {
        setReps(seconds, exerciseID: exerciseID, setID: setID)
        if exercise(id: exerciseID)?.sets.first(where: { $0.id == setID })?.isCompleted == false {
            toggleSet(exerciseID: exerciseID, setID: setID)
        }
    }

    /// One more set, a copy of the last one: its weight and reps.
    func addSet(exerciseID: UUID) {
        mutateExercise(id: exerciseID) { exercise in
            let last = exercise.sets.last
            exercise.sets.append(WorkoutSet(reps: last?.reps ?? exercise.repRange.lower,
                                            weight: exercise.isTimed ? nil : last?.weight))
            exercise.isCompleted = false
        }
    }

    func removeSet(exerciseID: UUID, setID: UUID) {
        mutateExercise(id: exerciseID) { $0.sets.removeAll { $0.id == setID } }
    }

    func completeExercise(id: UUID) {
        mutateExercise(id: id) { $0.isCompleted = true }
    }

    /// Marks the day's workout finished and saves the effective sets it
    /// produced. Only completed sets count.
    func completeWorkout(on day: Date) {
        mutateSession(on: day) { session in
            session.completedAt = Date()
        }
    }

    /// Effective completed sets per muscle for one session.
    private static func effectiveSets(of session: WorkoutSession) -> [String: Double] {
        var totals: [String: Double] = [:]
        for exercise in session.exercises {
            let done = Double(exercise.completedSets.count)
            for contribution in exercise.contributions where done > 0 {
                totals[contribution.muscle.rawValue, default: 0] += done * contribution.weight
            }
        }
        return totals
    }

    func setWalkDone(_ done: Bool, on day: Date) {
        mutateSession(on: day) { $0.walkDone = done ? true : nil }
    }

    // MARK: - The user's own presets

    /// Where a saved preset lives in `customPresets` and `mineGroups`.
    static func presetKey(_ group: MuscleGroup, _ level: PresetLevel) -> String {
        guard let slot = level.slot, slot > 1 else { return group.rawValue }
        return "\(group.rawValue)#\(slot)"
    }

    private static func presetKeys(_ group: MuscleGroup) -> Set<String> {
        Set(PresetLevel.saved.map { presetKey(group, $0) })
    }

    /// The group's saved presets, Preset 1 first.
    func savedLevels(for group: MuscleGroup) -> [PresetLevel] {
        PresetLevel.saved.filter { customPresets[Self.presetKey(group, $0)] != nil }
    }

    /// The saved preset `exercises` are, if any: the same exercises, in any
    /// order, with the same sets and targets. Saved exercises no longer in
    /// the library are left out of the comparison.
    func matchingPreset(_ exercises: [WorkoutExercise], for group: MuscleGroup) -> PresetLevel? {
        let byName = { (a: PresetItem, b: PresetItem) in a.exerciseName < b.exerciseName }
        let items = exercises.map { Self.presetItem($0) }.sorted(by: byName)
        return savedLevels(for: group).first { level in
            let saved = (customPresets[Self.presetKey(group, level)] ?? [])
                .filter { ExerciseCatalog.exercise(named: $0.exerciseName) != nil }
            return !saved.isEmpty && saved.sorted(by: byName) == items
        }
    }

    /// A saved preset as it is now, to hand back to `restoreCustomPreset`
    /// for an undo. Nil when the slot is empty.
    func customPreset(for group: MuscleGroup, _ level: PresetLevel) -> [PresetItem]? {
        guard level.isSaved else { return nil }
        return customPresets[Self.presetKey(group, level)]
    }

    /// Puts back a saved preset (or its absence) captured before a change.
    func restoreCustomPreset(_ items: [PresetItem]?, for group: MuscleGroup, _ level: PresetLevel) {
        guard level.isSaved else { return }
        customPresets[Self.presetKey(group, level)] = items
        if items == nil { forgetPreset(group, level) }
        save()
    }

    /// Saves `exercises` as one of the group's presets. The group opens on
    /// its first saved preset.
    func saveCustomPreset(_ exercises: [WorkoutExercise], for group: MuscleGroup, as level: PresetLevel) {
        guard level.isSaved, !exercises.isEmpty else { return }
        customPresets[Self.presetKey(group, level)] = exercises.map { Self.presetItem($0) }
        save()
    }

    /// Deletes one of the group's presets. Days planned from it keep their
    /// exercises and read as the suggested preset from then on.
    func deleteCustomPreset(for group: MuscleGroup, _ level: PresetLevel) {
        guard level.isSaved else { return }
        customPresets[Self.presetKey(group, level)] = nil
        forgetPreset(group, level)
        save()
    }

    /// Days planned from a deleted preset read as the preset they fell back
    /// to (`levels`) once it is gone.
    private func forgetPreset(_ group: MuscleGroup, _ level: PresetLevel) {
        let key = Self.presetKey(group, level)
        for index in sessions.indices {
            sessions[index].mineGroups?.removeAll { $0 == key }
            if sessions[index].mineGroups?.isEmpty == true { sessions[index].mineGroups = nil }
        }
    }

    /// Records a group's level: Basic and Advanced in `levels`; a saved
    /// preset as its key in `mineGroups`, with the suggested preset in
    /// `levels` for builds that don't know it.
    private func setLevel(_ level: PresetLevel?, for group: MuscleGroup, in session: inout WorkoutSession) {
        var mine = session.mineGroups ?? []
        let keys = Self.presetKeys(group)
        mine.removeAll { keys.contains($0) }
        if let level, level.isSaved {
            mine.append(Self.presetKey(group, level))
            session.levels[group.rawValue] = suggestedLevel.isSaved ? .basic : suggestedLevel
        } else {
            session.levels[group.rawValue] = level
        }
        session.mineGroups = mine.isEmpty ? nil : mine
    }

    private static func presetItem(_ exercise: WorkoutExercise) -> PresetItem {
        PresetItem(exerciseName: exercise.exerciseName, sets: exercise.sets.count, reps: exercise.repRange)
    }

    // MARK: - Rest per exercise

    /// The rest picked for this exercise, or nil when it follows the
    /// Settings rest.
    func restChoice(forExerciseNamed name: String) -> ExerciseRest? {
        restOverrides[name].flatMap(ExerciseRest.init(rawValue:))
    }

    /// Picks the exercise's own rest; nil goes back to the Settings rest.
    func setRestChoice(_ choice: ExerciseRest?, forExerciseNamed name: String) {
        guard restOverrides[name] != choice?.rawValue else { return }
        restOverrides[name] = choice?.rawValue
        save()
    }

    /// Seconds of rest after a set of `exercise`: its own choice, else the
    /// Settings rest. Nil when the rest is off.
    func restSeconds(after exercise: WorkoutExercise) -> Int? {
        if let choice = restChoice(forExerciseNamed: exercise.exerciseName) {
            return choice.seconds(after: exercise)
        }
        return rest.seconds(after: exercise)
    }

    // MARK: - Saved exercises

    func isSaved(_ name: String) -> Bool { saved.contains(name) }

    func toggleSaved(_ name: String) {
        if saved.contains(name) { saved.remove(name) } else { saved.insert(name) }
        save()
    }

    // MARK: - From the library

    /// The group an exercise is planned under when added from the library:
    /// the group of its library label (a deadlift's "posterior chain" is back
    /// work), else its first primary muscle.
    static func planningGroup(forExerciseNamed name: String) -> MuscleGroup? {
        if let exercise = ExerciseCatalog.exercise(named: name),
           let part = MusclePart(muscleName: exercise.primaryMuscle) {
            return part.group
        }
        return ExerciseCatalog.contributions(forExerciseNamed: name).first { $0.role == .primary }?.muscle
    }

    func isInToday(_ name: String) -> Bool {
        session(on: Date())?.exercises.contains { $0.exerciseName == name } ?? false
    }

    /// Adds the exercise to today's workout under its planning group, unless
    /// it is already there. Returns the group it lives under today.
    @discardableResult
    func addToToday(exerciseNamed name: String) -> MuscleGroup? {
        if let existing = session(on: Date())?.exercises.first(where: { $0.exerciseName == name }) {
            return existing.group
        }
        guard let group = Self.planningGroup(forExerciseNamed: name) else { return nil }
        addExercise(named: name, to: group, on: Date())
        return group
    }

    /// Future days can be planned but not logged.
    func canLog(on day: Date) -> Bool {
        calendar.startOfDay(for: day) <= calendar.startOfDay(for: Date())
    }

    // MARK: - Last time's numbers (2026-12-07)

    /// `exercise` with its sets filled from the last day before `day` it was
    /// done: each set's weight and reps, so repeating them is a tap per set.
    /// When every set then reached the top of the target, the weight goes up
    /// a step and the reps start again from the bottom (`ProgressionStep`).
    /// A first time, an exercise already started, or one done another way
    /// then (reps, now a hold) stays as it is.
    func prefilled(_ exercise: WorkoutExercise, on day: Date) -> WorkoutExercise {
        guard exercise.completedSets.isEmpty,
              let previous = PerformanceHistory.previous(of: exercise.exerciseName, before: day, in: sessions),
              previous.measure == exercise.setMeasure else { return exercise }
        let step = ProgressionStep.increment(after: previous, target: exercise.repRange, unit: unit)
        var filled = exercise
        for index in filled.sets.indices {
            guard let last = previous.set(at: index) else { continue }
            if let step, let weight = last.weight {
                filled.sets[index].weight = weight + step
                filled.sets[index].reps = exercise.repRange.lower
            } else {
                filled.sets[index].weight = exercise.isTimed ? nil : last.weight
                filled.sets[index].reps = last.reps
            }
        }
        filled.prefilledFrom = previous.day
        return filled
    }

    /// A plan filled from an older day than the last one the exercise was
    /// done before it (planned ahead, then trained again in between): its
    /// sets, still untouched, take the newer numbers.
    func refreshPrefill(exerciseID: UUID) {
        guard let current = exercise(id: exerciseID), let day = day(ofExercise: exerciseID),
              current.prefilledFrom != nil, current.completedSets.isEmpty else { return }
        let refreshed = prefilled(current, on: day)
        guard refreshed.prefilledFrom != current.prefilledFrom else { return }
        mutateExercise(id: exerciseID) { $0 = refreshed }
    }

    /// "Try +2.5 kg": the sets not done yet take last time's weight and a
    /// step, from the bottom of the target.
    func addProgressionStep(exerciseID: UUID) {
        guard let current = exercise(id: exerciseID),
              let previous = previousPerformance(forExercise: exerciseID),
              let step = ProgressionStep.increment(after: previous, target: current.repRange, unit: unit) else { return }
        mutateExercise(id: exerciseID) { exercise in
            for index in exercise.sets.indices where !exercise.sets[index].isCompleted {
                guard let weight = previous.set(at: index)?.weight else { continue }
                exercise.sets[index].weight = weight + step
                exercise.sets[index].reps = exercise.repRange.lower
            }
            exercise.prefilledFrom = nil
        }
    }

    // MARK: - Helpers

    private func makeExercise(_ name: String, group: MuscleGroup, sets: Int, reps: RepRange) -> WorkoutExercise? {
        guard ExerciseCatalog.exercise(named: name) != nil else { return nil }
        return WorkoutExercise(
            exerciseName: name,
            group: group,
            repRange: reps,
            sets: (0..<max(1, sets)).map { _ in WorkoutSet(reps: reps.lower) },
            contributions: ExerciseCatalog.contributions(forExerciseNamed: name),
            partContributions: ExerciseCatalog.partContributions(forExerciseNamed: name),
            chestHeads: ChestPaint.heads(forExerciseNamed: name),
            measure: ExerciseCatalog.measure(forExerciseNamed: name)
        )
    }

    /// Now for today, and for a workout that runs past midnight (its last set
    /// was a moment ago); early evening of the day itself when logging a past
    /// day, so recovery is measured from that day rather than from today.
    private func completionTime(on day: Date) -> Date {
        let start = calendar.startOfDay(for: day)
        let now = Date()
        // The workout player still open on the day it was started.
        if start == calendar.startOfDay(for: now) || WorkoutPlayer.shared.opening?.day == start { return now }
        let last = session(on: start)?.exercises.flatMap(\.completedSets).compactMap(\.completedAt).max()
        if let last, last <= now, now.timeIntervalSince(last) < 3 * 3600 { return now }
        return calendar.date(byAdding: .hour, value: 18, to: start) ?? start
    }

    private func mutateSession(on day: Date, _ change: (inout WorkoutSession) -> Void) {
        let start = calendar.startOfDay(for: day)
        if let index = sessions.firstIndex(where: { $0.day == start }) {
            change(&sessions[index])
            refreshSnapshot(&sessions[index])
            if sessions[index].exercises.isEmpty && sessions[index].completedAt == nil {
                sessions.remove(at: index)
            }
        } else {
            var session = WorkoutSession(day: start)
            change(&session)
            guard !session.exercises.isEmpty else { return }
            sessions.append(session)
            sessions.sort { $0.day < $1.day }
        }
        save()
    }

    private func mutateExercises(_ change: (inout [WorkoutExercise]) -> Void) {
        for index in sessions.indices {
            change(&sessions[index].exercises)
            refreshSnapshot(&sessions[index])
        }
        sessions.removeAll { $0.exercises.isEmpty && $0.completedAt == nil }
        save()
    }

    private func mutateExercise(id: UUID, _ change: (inout WorkoutExercise) -> Void) {
        for s in sessions.indices {
            if let e = sessions[s].exercises.firstIndex(where: { $0.id == id }) {
                change(&sessions[s].exercises[e])
                refreshSnapshot(&sessions[s])
                save()
                return
            }
        }
    }

    /// A completed workout's saved effective sets follow any later edit.
    private func refreshSnapshot(_ session: inout WorkoutSession) {
        session.effectiveSets = session.completedAt == nil ? [:] : Self.effectiveSets(of: session)
    }

    /// Notes the goal an edited profile had. The first change in a week is
    /// the one the weeks before it were trained toward.
    private func keepGoal(of old: UserProfile?) {
        guard let old, old.weeklyGoal != profile?.weeklyGoal,
              let week = calendar.dateInterval(of: .weekOfYear, for: Date())?.start,
              (pastGoals.last?.until ?? .distantPast) < week else { return }
        pastGoals.append(PastGoal(until: week, workouts: old.weeklyGoal))
    }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var version = 1
        var experience: TrainingExperience
        /// Nil in files saved before the setting existed.
        var unit: WeightUnit?
        var rest: RestSetting?
        var profile: UserProfile?
        var saved: [String]?
        /// Nil in files saved before the user's own presets existed.
        var customPresets: [String: [PresetItem]]?
        var sessions: [WorkoutSession]
        /// The profile's goal is Recomp, written as Stay fit (2026-11-21):
        /// builds before the plan onboarding don't know Recomp and would set
        /// the whole file aside.
        var recompGoal: Bool?
        /// Nil in files saved before rest could be picked per exercise.
        var restOverrides: [String: Int]?
        /// Nil in files saved before a goal was kept, and until one changes.
        var pastGoals: [PastGoal]?
    }

    static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Workouts", isDirectory: true)
            .appendingPathComponent("workouts.json")
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let snapshot = try? JSONDecoder.workouts.decode(Snapshot.self, from: data) else {
            // Set the history aside rather than let the next save write an
            // empty one over it.
            moveAsideUnreadableFile()
            return
        }
        isLoading = true
        sessions = snapshot.sessions.sorted { $0.day < $1.day }
        experience = snapshot.experience
        unit = snapshot.unit ?? .kg
        rest = snapshot.rest ?? .auto
        profile = snapshot.profile
        if snapshot.recompGoal == true { profile?.goal = .recomp }
        saved = Set(snapshot.saved ?? [])
        customPresets = snapshot.customPresets ?? [:]
        restOverrides = snapshot.restOverrides ?? [:]
        pastGoals = snapshot.pastGoals ?? []
        isLoading = false
    }

    /// Renames a file that no longer decodes to workouts.corrupt-<unix
    /// time>.json beside it, so the history can still be recovered.
    private func moveAsideUnreadableFile() {
        let stamp = Int(Date().timeIntervalSince1970)
        let name = "\(fileURL.deletingPathExtension().lastPathComponent).corrupt-\(stamp).\(fileURL.pathExtension)"
        let destination = fileURL.deletingLastPathComponent().appendingPathComponent(name)
        do {
            try FileManager.default.moveItem(at: fileURL, to: destination)
        } catch {
            assertionFailure("Couldn't set aside unreadable workouts: \(error)")
        }
    }

    private func save() {
        var stored = profile
        let recomp = stored?.goal == .recomp
        if recomp { stored?.goal = .getFit }
        let snapshot = Snapshot(experience: experience, unit: unit, rest: rest, profile: stored,
                                saved: saved.sorted(), customPresets: customPresets, sessions: sessions,
                                recompGoal: recomp ? true : nil,
                                restOverrides: restOverrides.isEmpty ? nil : restOverrides,
                                pastGoals: pastGoals.isEmpty ? nil : pastGoals)
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try JSONEncoder.workouts.encode(snapshot).write(to: fileURL, options: .atomic)
        } catch {
            assertionFailure("Couldn't save workouts: \(error)")
        }
    }
}

private extension JSONEncoder {
    static var workouts: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var workouts: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
