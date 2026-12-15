//
//  FriendsTrainingService.swift
//  GymWorkout
//
//  MUSQ Friends "training together" (2026-12-14). Two live lists from the
//  member's own inbox on the server, both written only by it:
//  - friendInbox/{me}/training: what each friend shares of their plan and
//    today's workout, so their avatar can stand beside the same day, muscle
//    group or exercise here (`presence(...)`);
//  - friendInbox/{me}/cheers: a friend's cheer, which pops up over whatever
//    is on screen (`cheer`).
//  And the other way: `postIfNeeded` sends the member's own
//  (`FriendsTrainingSnapshot`) a moment after the schedule or the workout
//  changes, and only when it differs from what friends already have.
//
//  Nothing goes out until the member turns it on: the app asks once
//  (`shouldAsk`), and the switch is in the Friends profile. "Hide today"
//  (`hidesToday`) takes today back at once, its workout in the feed too
//  (FriendsActivity), and lasts until midnight; that day stays hidden after.
//
//  Listens while the app is open (RootView). With the rules or functions not
//  deployed yet, everything here stays empty and quiet.
//
//  DEBUG `-friends.sample`: sample friends follow the member's own schedule.
//

import FirebaseFirestore
import Foundation
import Observation
import UIKit

@Observable
final class FriendsTrainingService {
    static let shared = FriendsTrainingService()

    /// What each friend shares, by friend id.
    private(set) var trainings: [String: FriendTraining] = [:]
    /// The cheer to show now; the root view calls `cheerShown()` once it's
    /// gone.
    private(set) var cheer: FriendCheer?
    /// What the member cheered each friend with this launch, by friend id,
    /// so the button can say so.
    private(set) var cheered: [String: String] = [:]
    /// The days "Hide today" was turned on for ("yyyy-MM-dd"), the last few.
    private(set) var hiddenDays = Set(UserDefaults.standard.stringArray(forKey: FriendsTrainingService.hiddenKey) ?? [])
    /// The account the one-time question was answered on.
    private var askedUID: String? = UserDefaults.standard.string(forKey: FriendsTrainingService.askedKey)
    /// Goes up each minute while someone is training: a workout with no news
    /// stops being live without any event to say so.
    private var tick = 0

    @ObservationIgnored private weak var store: WorkoutStore?
    @ObservationIgnored private var registrations: [ListenerRegistration] = []
    @ObservationIgnored private var listeningUID: String?
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var cheerQueue: [FriendCheer] = []
    @ObservationIgnored private var seenCheers = UserDefaults.standard.stringArray(forKey: FriendsTrainingService.seenKey) ?? []
    @ObservationIgnored private var postScheduled = false
    @ObservationIgnored private var posting: Task<Void, Never>?

    private static let hiddenKey = "friends.training.hiddenDays"
    private static let askedKey = "friends.training.asked"
    private static let seenKey = "friends.training.cheersSeen"
    private static let postedKey = "friends.training.posted"
    /// A workout going on is sent again this often even when nothing friends
    /// see has changed, so it stays live (`FriendTraining.liveFor`).
    private static let heartbeat: TimeInterval = 8 * 60
    /// The plan's days move on, and a copy lasts 8 days on the server.
    private static let refreshAfter: TimeInterval = 24 * 3600
    /// Cheers older than this came while the app was closed: shown as one.
    private static let freshCheer: TimeInterval = 2 * 60

    private var friends: FriendsService { .shared }

    private init() {}

    /// AppStores, once: follows the live workout store from then on.
    func attach(store: WorkoutStore) {
        self.store = store
        observe()
        #if DEBUG
        if friends.usesSampleData { loadSample() }
        #endif
    }

    // MARK: - Who's beside what

    /// Friends training at this moment, whatever they train.
    func liveNow(now: Date = Date()) -> [FriendPresence] {
        present(now) { $0.isLive(now) ? (.training, $0.groups) : nil }
    }

    /// Friends who train on a day the member trains too, sharing a part of
    /// the body with `groups`.
    func presence(on day: Date, groups: [MuscleGroup], now: Date = Date()) -> [FriendPresence] {
        let parts = Set(BodyPart.of(groups))
        guard !parts.isEmpty else { return [] }
        return present(now) { training in
            training.status(on: day, now: now).flatMap { parts.isDisjoint(with: BodyPart.of($0.groups)) ? nil : $0 }
        }
    }

    /// Friends who train one muscle group on a day.
    func presence(for group: MuscleGroup, on day: Date, now: Date = Date()) -> [FriendPresence] {
        present(now) { training in
            training.status(on: day, now: now).flatMap { $0.groups.contains(group) ? $0 : nil }
        }
    }

    /// Friends with this exercise in today's workout.
    func presence(for exercise: String, now: Date = Date()) -> [FriendPresence] {
        present(now) { training in
            training.status(of: exercise, now: now).map { ($0, training.groups) }
        }
    }

    private func present(_ now: Date, _ status: (FriendTraining) -> (phase: FriendPresence.Phase, groups: [MuscleGroup])?) -> [FriendPresence] {
        _ = tick
        guard !trainings.isEmpty else { return [] }
        return friends.friends.compactMap { friend in
            guard let training = trainings[friend.id], let found = status(training) else { return nil }
            let live = found.phase == .training
            return FriendPresence(friend: friend, phase: found.phase, groups: found.groups,
                                  exercise: live ? training.current : nil, since: live ? training.startedAt : nil)
        }
        .sorted(by: FriendPresence.order)
    }

    // MARK: - What the member shares

    var isSharing: Bool { friends.me?.share.training == true }

    /// The one-time question: once there's a friend who would see it, until
    /// it's answered on this account.
    var shouldAsk: Bool {
        guard let me = friends.me, !me.share.training, !friends.friends.isEmpty else { return false }
        return askedUID != uid
    }

    /// Answers the question. Turning it on saves it to the profile first, so
    /// a failure leaves the question up; the post follows from `me` changing.
    func answer(_ share: Bool) async throws {
        if share { try await setSharing(true) }
        noteAnswered()
    }

    /// Also once the member saved their profile with the switch in front of
    /// them: whatever they chose there is the answer.
    func noteAnswered() {
        askedUID = uid
        UserDefaults.standard.set(uid, forKey: Self.askedKey)
    }

    private func setSharing(_ on: Bool) async throws {
        guard let me = friends.me else { throw FriendsError.notSignedIn }
        var share = me.share
        share.training = on
        let saved = try await friends.saveProfile(name: me.displayName, emoji: me.emoji, share: share)
        // A server from before this switch drops it.
        if saved.share.training != on { throw FriendsError.unavailable }
    }

    var hidesToday: Bool { hiddenDays.contains(DayKey.make(Date())) }

    func setHidesToday(_ hides: Bool) {
        let today = DayKey.make(Date())
        if hides { hiddenDays.insert(today) } else { hiddenDays.remove(today) }
        hiddenDays = Set(hiddenDays.sorted().suffix(14))
        UserDefaults.standard.set(hiddenDays.sorted(), forKey: Self.hiddenKey)
        schedulePost(after: 0)
        // The feed and the week's board follow, either way.
        FriendsActivity.shared.postSoon()
    }

    // MARK: - Posting

    /// Re-arms after every change: what's read here is what a post is made
    /// of, plus the profile and friends that decide whether one goes out.
    private func observe() {
        withObservationTracking {
            _ = store?.sessions
            _ = store?.profile
            _ = friends.me
            _ = friends.friends.isEmpty
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.observe()
                self?.schedulePost()
            }
        }
    }

    /// Several changes in a burst (sets ticked, a day planned) make one post.
    private func schedulePost(after seconds: Double = 2.5) {
        guard !postScheduled else { return }
        postScheduled = true
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            self.postScheduled = false
            await self.postIfNeeded()
        }
    }

    /// Posts now what changed, kept alive a moment in the background (the
    /// app going to the background calls this).
    func postSoon() {
        let app = UIApplication.shared
        var assertion = UIBackgroundTaskIdentifier.invalid
        func end() {
            guard assertion != .invalid else { return }
            app.endBackgroundTask(assertion)
            assertion = .invalid
        }
        assertion = app.beginBackgroundTask(withName: "Friends training") { MainActor.assumeIsolated { end() } }
        Task {
            await self.postIfNeeded()
            end()
        }
    }

    /// Sends the snapshot when friends would see something new, one post at
    /// a time. Nothing while the switch is off or there's no one to see it.
    func postIfNeeded() async {
        let previous = posting
        let task = Task {
            await previous?.value
            await self.post()
        }
        posting = task
        await task.value
    }

    private func post(now: Date = Date()) async {
        guard !friends.usesSampleData, let store, let uid, isSharing, !friends.friends.isEmpty else { return }
        let snapshot = FriendsTrainingSnapshot.make(sessions: store.sessions, profile: store.profile,
                                                    hidden: hiddenDays, now: now)
        let signature = FriendsActivity.signature(snapshot)
        let defaults = UserDefaults.standard
        let last = defaults.dictionary(forKey: Self.postedKey) ?? [:]
        let age = now.timeIntervalSince1970 - (last["at"] as? Double ?? 0)
        let isSame = last["uid"] as? String == uid && last["signature"] as? String == signature
        if isSame, age < (snapshot.state == "training" ? Self.heartbeat : Self.refreshAfter) { return }
        do {
            try await friends.postTraining(snapshot)
            defaults.set(["uid": uid, "signature": signature, "at": now.timeIntervalSince1970], forKey: Self.postedKey)
        } catch {
            // The next change, or the next time the app opens, tries again.
        }
    }

    // MARK: - Cheers

    /// Sends a cheer to each of them, shown as sent at once; taken back for
    /// the ones it doesn't reach, and the first reason thrown.
    func sendCheer(to people: [Friend], emoji: String) async throws {
        let before = cheered
        for friend in people { cheered[friend.id] = emoji }
        var failure: Error?
        for friend in people {
            do {
                try await friends.cheer(friend, emoji: emoji)
            } catch {
                cheered[friend.id] = before[friend.id]
                failure = failure ?? error
            }
        }
        if let failure { throw failure }
    }

    /// The cheer on screen is gone: the next one, if any.
    func cheerShown() {
        cheer = cheerQueue.isEmpty ? nil : cheerQueue.removeFirst()
    }

    private func receive(_ documents: [QueryDocumentSnapshot], now: Date = Date()) {
        let unseen = documents.compactMap { document -> (id: String, friend: Friend, emoji: String, at: Date)? in
            let data = document.data()
            guard !seenCheers.contains(document.documentID), let at = (data["createdAt"] as? Timestamp)?.dateValue(),
                  now.timeIntervalSince(at) < 24 * 3600, let emoji = data["emoji"] as? String,
                  FriendsCatalog.reactions.contains(emoji),
                  let friend = (data["fromId"] as? String).flatMap(friends.friend), !friend.muted else { return nil }
            return (document.documentID, friend, emoji, at)
        }
        .sorted { $0.at < $1.at }
        guard !unseen.isEmpty else { return }
        seenCheers = (seenCheers + unseen.map(\.id)).suffix(200)
        UserDefaults.standard.set(seenCheers, forKey: Self.seenKey)

        let fresh = unseen.filter { now.timeIntervalSince($0.at) < Self.freshCheer }
        let older = unseen.filter { now.timeIntervalSince($0.at) >= Self.freshCheer }
        if let last = older.last {
            var people: [Friend] = []
            for item in older.reversed() where !people.contains(where: { $0.id == item.friend.id }) { people.append(item.friend) }
            cheerQueue.append(FriendCheer(id: last.id, friends: people, emoji: last.emoji))
        }
        cheerQueue += fresh.map { FriendCheer(id: $0.id, friends: [$0.friend], emoji: $0.emoji) }
        if cheer == nil { cheerShown() }
    }

    // MARK: - Listening

    private var uid: String? {
        friends.usesSampleData ? "sample" : FriendsPhotoService.shared.currentUID()
    }

    /// Attaches both live lists while the app is open (safe to call again):
    /// after each friends sync, so a first friend starts it.
    func startListening() {
        #if DEBUG
        if friends.usesSampleData { loadSample(); return }
        #endif
        guard let uid, let db = FriendsPhotoService.shared.firestore(), !friends.friends.isEmpty else { return }
        if let listeningUID, listeningUID != uid { clear() }
        guard registrations.isEmpty else { return }
        listeningUID = uid
        generation += 1
        let attach = generation
        let inbox = db.collection("friendInbox").document(uid)
        registrations = [
            inbox.collection("training").addSnapshotListener { [weak self] snapshot, error in
                MainActor.assumeIsolated {
                    guard let self, self.generation == attach else { return }
                    // No access (rules not deployed, signed out meanwhile).
                    guard error == nil, let snapshot else { self.stopListening(); return }
                    self.trainings = Dictionary(uniqueKeysWithValues: snapshot.documents.compactMap { document in
                        FriendTraining(data: document.data()).map { (document.documentID, $0) }
                    })
                }
            },
            inbox.collection("cheers").order(by: "createdAt", descending: true).limit(to: 20)
                .addSnapshotListener { [weak self] snapshot, _ in
                    MainActor.assumeIsolated {
                        guard let self, self.generation == attach, let snapshot else { return }
                        self.receive(snapshot.documents)
                    }
                },
        ]
        startClock()
    }

    /// Detaches (the app left the screen); what's shown stays.
    func stopListening() {
        registrations.forEach { $0.remove() }
        registrations = []
        generation += 1
        clock?.cancel()
        clock = nil
    }

    /// Signed out, or another account.
    func clear() {
        stopListening()
        listeningUID = nil
        trainings = [:]
        cheered = [:]
        cheer = nil
        cheerQueue = []
        UserDefaults.standard.removeObject(forKey: Self.postedKey)
    }

    /// A friend removed or blocked here: gone from every screen at once (the
    /// server takes their copy away too).
    func forget(_ friendID: String) {
        trainings[friendID] = nil
        cheered[friendID] = nil
        cheerQueue.removeAll { $0.friends.contains { $0.id == friendID } }
        if cheer?.friends.contains(where: { $0.id == friendID }) == true { cheerShown() }
    }

    private func startClock() {
        clock?.cancel()
        clock = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                guard let self else { return }
                if self.trainings.values.contains(where: { $0.state == .training }) { self.tick += 1 }
            }
        }
    }

    // MARK: - Sample data (DEBUG)

    #if DEBUG
    /// Sample friends on the member's own schedule: Alex trains the same
    /// groups now, Minh will later, Linh is done, Huy shares another day.
    private func loadSample(now: Date = Date()) {
        guard let store, trainings.isEmpty else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        func groups(_ date: Date) -> [MuscleGroup] {
            if case .train(let day) = ProgramAdvisor.plan(on: date, profile: store.profile, calendar: calendar) { return day.groups }
            return store.session(on: date)?.groups ?? []
        }
        let days = (0..<FriendsTrainingSnapshot.planDays).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let mine = groups(today).isEmpty ? [MuscleGroup.quads, .glutes, .hamstrings, .calves] : groups(today)
        let planned = days.filter { !groups($0).isEmpty }
        func plan(_ dates: [Date]) -> [String: [MuscleGroup]] {
            Dictionary(uniqueKeysWithValues: dates.map { (DayKey.make($0), $0 == today ? mine : groups($0)) })
        }
        let exercises = mine.flatMap { group in
            store.preview(group, level: store.defaultLevel(for: group)).map(\.exerciseName)
        }
        let key = DayKey.make(today)
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }
        trainings = [
            "s-alex": FriendTraining(plan: plan(planned.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)), day: key,
                                     state: .training, groups: mine, exercises: exercises,
                                     done: Array(exercises.prefix(1)), current: exercises.dropFirst().first,
                                     startedAt: ago(24), updatedAt: ago(1)),
            "s-minh": FriendTraining(plan: plan([today] + planned.filter { $0 != today }), day: key,
                                     groups: mine, exercises: exercises, updatedAt: ago(200)),
            "s-linh": FriendTraining(plan: plan([today]), day: key, state: .done, groups: Array(mine.prefix(2)),
                                     exercises: exercises, done: Array(exercises.prefix(3)),
                                     startedAt: ago(96), endedAt: ago(41), updatedAt: ago(41)),
            "s-huy": FriendTraining(plan: plan(Array(planned.dropFirst(2).prefix(1))), day: key, updatedAt: ago(900)),
        ]
        // `-friends.cheer 20`: Alex cheers after so many seconds.
        if let after = UserDefaults.standard.string(forKey: "friends.cheer"), let alex = friends.friend("s-alex") {
            Task {
                try? await Task.sleep(for: .seconds(Double(after) ?? 2))
                self.cheer = FriendCheer(id: UUID().uuidString, friends: [alex], emoji: "💪")
            }
        }
    }
    #endif
}
