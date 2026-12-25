//
//  FriendsTrainingModels.swift
//  GymWorkout
//
//  MUSQ Friends "training together" (2026-12-14, the owner: friends far
//  apart should still see when they train the same thing). What one friend
//  shares (`FriendTraining`), where that puts them beside the member's own
//  days, muscle groups and exercises (`FriendPresence`), and what the
//  member's app sends of theirs (`FriendsTrainingSnapshot`). Worked out
//  here, with no server or screen in it; FriendsTrainingService.swift does
//  the listening and posting.
//
//  Shared: the muscle groups of the coming week, today's exercises by name,
//  and that a workout is going on or done. Never weights, reps, places or
//  Apple Health data; the server has no field for them either
//  (functions/src/friendsTrainingRules.ts).
//

import FirebaseFirestore
import Foundation

// MARK: - The body as people say it

/// Chest, back, shoulders, arms, legs, abs: what a sentence about a friend's
/// day names ("Alex and Minh train legs too"), rather than five leg muscles
/// in a row.
enum BodyPart: String, CaseIterable {
    case chest, back, shoulders, arms, legs, abs

    init(_ group: MuscleGroup) {
        switch group {
        case .chest: self = .chest
        case .back: self = .back
        case .shoulders: self = .shoulders
        case .biceps, .triceps, .forearms: self = .arms
        case .glutes, .quads, .hamstrings, .calves, .adductors: self = .legs
        case .abs: self = .abs
        }
    }

    /// Lower case, for the middle of a sentence.
    var name: String {
        switch self {
        case .chest: return String(localized: "bodyPart.chest", defaultValue: "chest",
                                   comment: "Lower case, in a sentence about a friend's workout: Alex trains chest too")
        case .back: return String(localized: "bodyPart.back", defaultValue: "back",
                                  comment: "Lower case, in a sentence about a friend's workout: Alex trains back too")
        case .shoulders: return String(localized: "bodyPart.shoulders", defaultValue: "shoulders",
                                       comment: "Lower case, in a sentence about a friend's workout: Alex trains shoulders too")
        case .arms: return String(localized: "bodyPart.arms", defaultValue: "arms",
                                  comment: "Lower case, in a sentence about a friend's workout: Alex trains arms too")
        case .legs: return String(localized: "bodyPart.legs", defaultValue: "legs",
                                  comment: "Lower case, in a sentence about a friend's workout: Alex trains legs too")
        case .abs: return String(localized: "bodyPart.abs", defaultValue: "abs",
                                 comment: "Lower case, in a sentence about a friend's workout: Alex trains abs too")
        }
    }

    /// On its own, as a label: "Legs" under a friend's name (2026-12-15:
    /// its own key rather than the sentence word with a capital put on in
    /// code, which only works where a capital is the whole difference).
    var label: String {
        switch self {
        case .chest: return String(localized: "bodyPart.label.chest", defaultValue: "Chest",
                                   comment: "On its own as a label, under a friend's name in the bubble: Chest · Barbell Bench Press. First of a list: Chest and arms")
        case .back: return String(localized: "bodyPart.label.back", defaultValue: "Back",
                                  comment: "On its own as a label, under a friend's name in the bubble: Back · Lat Pulldown. First of a list: Back and arms")
        case .shoulders: return String(localized: "bodyPart.label.shoulders", defaultValue: "Shoulders",
                                       comment: "On its own as a label, under a friend's name in the bubble: Shoulders · Overhead Press. First of a list: Shoulders and arms")
        case .arms: return String(localized: "bodyPart.label.arms", defaultValue: "Arms",
                                  comment: "On its own as a label, under a friend's name in the bubble: Arms · Barbell Curl. First of a list: Arms and legs")
        case .legs: return String(localized: "bodyPart.label.legs", defaultValue: "Legs",
                                  comment: "On its own as a label, under a friend's name in the bubble: Legs · Barbell Back Squat. First of a list: Legs and abs")
        case .abs: return String(localized: "bodyPart.label.abs", defaultValue: "Abs",
                                 comment: "On its own as a label, under a friend's name in the bubble: Abs · Plank")
        }
    }

    /// The parts a list of groups trains, each once, in the list's order.
    static func of(_ groups: [MuscleGroup]) -> [BodyPart] { groups.map(BodyPart.init).uniqued() }

    /// "chest and arms", or "full body" from five parts up.
    static func text(_ parts: [BodyPart]) -> String {
        if parts.count >= 5 {
            return String(localized: "bodyPart.all", defaultValue: "full body",
                          comment: "Lower case, in a sentence about a friend's workout: Alex trains full body too")
        }
        return parts.map(\.name).formatted(.list(type: .and))
    }

    /// The same as a label: "Chest and arms", or "Full body" from five
    /// parts up. The first part in its label form, the rest as in a
    /// sentence, so the list reads as one phrase.
    static func label(_ parts: [BodyPart]) -> String {
        if parts.count >= 5 {
            return String(localized: "bodyPart.label.all", defaultValue: "Full body",
                          comment: "On its own as a label, under a friend's name in the bubble, for five body parts or more: Full body")
        }
        guard let first = parts.first else { return "" }
        return ([first.label] + parts.dropFirst().map(\.name)).formatted(.list(type: .and))
    }
}

// MARK: - A friend's training

/// What one friend shares, as their app last sent it
/// (friendInbox/{me}/training/{friend id}).
struct FriendTraining: Hashable {
    enum State: String { case none, training, done }

    /// Their own days ("yyyy-MM-dd") and the groups planned on each.
    var plan: [String: [MuscleGroup]] = [:]
    /// Their own day that everything below is about.
    var day: String
    var state: State = .none
    var groups: [MuscleGroup] = []
    /// Catalog names, as this build spells them.
    var exercises: [String] = []
    var done: [String] = []
    var current: String?
    var startedAt: Date?
    var endedAt: Date?
    var updatedAt: Date

    /// A workout with no news for this long isn't going on any more: its
    /// app was closed, or the phone went offline.
    static let liveFor: TimeInterval = 35 * 60

    func isLive(_ now: Date) -> Bool {
        state == .training && now.timeIntervalSince(updatedAt) < Self.liveFor
    }

    /// Where they are on a day of the member's calendar, and with what. A
    /// plan goes by its date; a workout by its time, so it reads right for a
    /// friend in another time zone.
    func status(on day: Date, now: Date, calendar: Calendar = .current) -> (phase: FriendPresence.Phase, groups: [MuscleGroup])? {
        if calendar.isDate(day, inSameDayAs: now) {
            if isLive(now) { return (.training, groups) }
            if workedOut(today: now, calendar: calendar) { return (.done, groups) }
        } else if day < now {
            return nil
        }
        guard let planned = plan[DayKey.make(day, calendar: calendar)], !planned.isEmpty else { return nil }
        return (.planned, planned)
    }

    /// Where they are with an exercise today.
    func status(of exercise: String, now: Date, calendar: Calendar = .current) -> FriendPresence.Phase? {
        let live = isLive(now)
        if live, current == exercise { return .training }
        if live || workedOut(today: now, calendar: calendar) {
            if done.contains(exercise) { return .done }
            return live && exercises.contains(exercise) ? .planned : nil
        }
        guard state == .none, day == DayKey.make(now, calendar: calendar) else { return nil }
        return exercises.contains(exercise) ? .planned : nil
    }

    /// Their last workout was on the member's today.
    private func workedOut(today now: Date, calendar: Calendar) -> Bool {
        state != .none && calendar.isDate(endedAt ?? startedAt ?? updatedAt, inSameDayAs: now)
    }
}

extension FriendTraining {
    /// Nil without a time (nothing says how old it is). A group or state a
    /// later build adds is left out rather than losing the rest.
    init?(data: [String: Any]) {
        guard let updated = (data["updatedAt"] as? Timestamp)?.dateValue(), let day = data["day"] as? String else { return nil }
        func groups(_ value: Any?) -> [MuscleGroup] { (value as? [String] ?? []).compactMap(MuscleGroup.init(rawValue:)) }
        func names(_ value: Any?) -> [String] { (value as? [String] ?? []).map(Self.catalogName) }
        self.init(plan: (data["plan"] as? [String: Any] ?? [:]).mapValues(groups), day: day,
                  state: (data["state"] as? String).flatMap(State.init(rawValue:)) ?? .none,
                  groups: groups(data["groups"]), exercises: names(data["exercises"]), done: names(data["done"]),
                  current: (data["current"] as? String).map(Self.catalogName),
                  startedAt: (data["startedAt"] as? Timestamp)?.dateValue(),
                  endedAt: (data["endedAt"] as? Timestamp)?.dateValue(), updatedAt: updated)
    }

    /// A name from another build as this one's catalog has it (exercises
    /// merged or renamed since).
    static func catalogName(_ name: String) -> String { ExerciseCatalog.exercise(named: name)?.name ?? name }
}

// MARK: - Beside the member's own

/// A friend beside one of the member's days, muscle groups or exercises.
struct FriendPresence: Identifiable, Hashable {
    enum Phase: Int { case training, planned, done }

    var friend: Friend
    var phase: Phase
    /// What they train then.
    var groups: [MuscleGroup]
    /// The exercise they're on, while training.
    var exercise: String?
    /// When they started, while training; nil otherwise.
    var since: Date?

    var id: String { friend.id }

    /// Training now first, then still to come, then done; by name within.
    static func order(_ a: FriendPresence, _ b: FriendPresence) -> Bool {
        if a.phase != b.phase { return a.phase.rawValue < b.phase.rawValue }
        return a.friend.displayName.localizedCaseInsensitiveCompare(b.friend.displayName) == .orderedAscending
    }
}

/// A cheer on its way to the screen: one friend's, or several that came
/// while the app was closed.
struct FriendCheer: Identifiable, Hashable {
    var id: String
    var friends: [Friend]
    var emoji: String
}

// MARK: - What the member's app sends

nonisolated struct FriendsTrainingSnapshot: Encodable, Hashable, Sendable {
    var plan: [String: [String]] = [:]
    var day: String
    var state = "none"
    var groups: [String] = []
    var exercises: [String] = []
    var done: [String] = []
    var current: String?
    var startedAt: String?
    var endedAt: String?
    /// "Hide today" is on: the server takes `day`'s workout out of the feed
    /// as well.
    var hidesToday = false
}

extension FriendsTrainingSnapshot {
    /// Days of the plan that go out: today and the week after.
    static let planDays = 8
    static let maxExercises = 30
    /// With no set done for this long, a workout left open is over.
    static let workoutGap: TimeInterval = 45 * 60

    /// - Parameter hidden: the days "Hide today" was on for ("yyyy-MM-dd"):
    ///   their plan and workout stay out, also a hidden evening's that runs
    ///   past midnight. The days ahead still go.
    static func make(sessions: [WorkoutSession], profile: UserProfile?, hidden: Set<String>,
                     now: Date = Date(), calendar: Calendar = .current) -> FriendsTrainingSnapshot {
        let today = calendar.startOfDay(for: now)
        func key(_ date: Date) -> String { DayKey.make(date, calendar: calendar) }
        let shown = sessions.filter { !hidden.contains(key($0.day)) }
        let running = running(in: shown, now: now, calendar: calendar)
        let session = running ?? shown.first { $0.day == today }

        var snapshot = FriendsTrainingSnapshot(day: key(session?.day ?? today), hidesToday: hidden.contains(key(today)))
        for offset in 0..<planDays {
            guard let date = calendar.date(byAdding: .day, value: offset, to: today), !hidden.contains(key(date)) else { continue }
            let groups = groups(on: date, sessions: sessions, profile: profile, calendar: calendar)
            if !groups.isEmpty { snapshot.plan[key(date)] = groups.map(\.rawValue) }
        }
        guard let session else { return snapshot }

        let listed = session.exercises.filter { ExerciseCatalog.exercise(named: $0.exerciseName) != nil }.prefix(maxExercises)
        snapshot.exercises = listed.map(\.exerciseName).uniqued()
        snapshot.groups = session.groups.map(\.rawValue)
        guard session.hasCompletedSets else { return snapshot }

        let times = session.setTimes
        snapshot.startedAt = times.min().map(FriendsTime.string)
        if running != nil {
            snapshot.state = "training"
            snapshot.done = listed.filter(\.isFinished).map(\.exerciseName).uniqued()
            snapshot.current = current(in: Array(listed))
        } else {
            snapshot.state = "done"
            snapshot.endedAt = (session.completedAt ?? times.max()).map(FriendsTime.string)
            let trained = session.exercises.filter { !$0.completedSets.isEmpty }
            snapshot.groups = trained.map(\.group.rawValue).uniqued()
            snapshot.done = listed.filter { !$0.completedSets.isEmpty }.map(\.exerciseName).uniqued()
        }
        return snapshot
    }

    /// What the member trains on a day: what's already on its list, then
    /// what the schedule says.
    static func groups(on day: Date, sessions: [WorkoutSession], profile: UserProfile?, calendar: Calendar = .current) -> [MuscleGroup] {
        let start = calendar.startOfDay(for: day)
        var groups = sessions.first { $0.day == start }?.groups ?? []
        if case .train(let planned) = ProgramAdvisor.plan(on: start, profile: profile, calendar: calendar) {
            groups += planned.groups.filter { !groups.contains($0) }
        }
        return groups
    }

    /// The workout going on: today's, or yesterday's still running past
    /// midnight, with a set done lately and not completed yet.
    static func running(in sessions: [WorkoutSession], now: Date = Date(), calendar: Calendar = .current) -> WorkoutSession? {
        let today = calendar.startOfDay(for: now)
        let days = [today, calendar.startOfDay(-1, from: today)]
        return days.lazy.compactMap { day in sessions.first { $0.day == day } }.first { session in
            guard session.completedAt == nil, let last = session.setTimes.max() else { return false }
            return now.timeIntervalSince(last) < workoutGap
        }
    }

    /// The exercise of the last set done, or the next one in the list with
    /// sets to do once that one is finished.
    private static func current(in exercises: [WorkoutExercise]) -> String? {
        let last = exercises.indices.max {
            (exercises[$0].lastSetAt ?? .distantPast) < (exercises[$1].lastSetAt ?? .distantPast)
        }
        guard let last else { return nil }
        if !exercises[last].isFinished { return exercises[last].exerciseName }
        return (exercises[(last + 1)...] + exercises[..<last]).first { !$0.isFinished }?.exerciseName
    }
}

private extension WorkoutSession {
    var setTimes: [Date] { exercises.flatMap { $0.completedSets.compactMap(\.completedAt) } }
}

private extension WorkoutExercise {
    var isFinished: Bool { isCompleted || (!sets.isEmpty && sets.allSatisfy(\.isCompleted)) }
    var lastSetAt: Date? { completedSets.compactMap(\.completedAt).max() }
}

private extension Array where Element: Hashable {
    /// Each element once, in the order it first came.
    func uniqued() -> [Element] {
        var seen: Set<Element> = []
        return filter { seen.insert($0).inserted }
    }
}

nonisolated struct FriendsCheerRequest: Encodable, Sendable {
    var friendId: String
    var emoji: String
}
