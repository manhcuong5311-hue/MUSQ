//
//  WorkoutPlayer.swift
//  GymWorkout
//
//  The workout on one screen at a time (2026-12-24, the owner: "khi ấn bắt
//  đầu thì chỉ hiện 1 page 1 bài … toàn nút to dễ ấn dễ nhìn"): Start on
//  Today, on Train or on a group's page opens it over the whole app, one
//  exercise to a screen, and every press leads to the next thing to do. The
//  group's page stays as the overview, with its sets still logged in place.
//
//  This file is the door: what is open, the cover over the tabs, and what
//  happens when it closes. `WorkoutRun` is the order of things,
//  `WorkoutPlayerView` the screens, `LifterStage` the model behind them.
//

import Observation
import StoreKit
import SwiftUI

/// The one workout on screen, if any. Asked from anywhere (`open`), shown by
/// RootView (`workoutPlayerHost`), so it stays up when the tab under it
/// changes.
@Observable
final class WorkoutPlayer {
    static let shared = WorkoutPlayer()

    struct Opening: Identifiable, Equatable {
        let id = UUID()
        /// Start of the day it was opened on, kept past midnight.
        let day: Date
        /// The group whose page it was opened from: its exercises come first.
        var group: MuscleGroup?
        /// The exercise to open on; nil finds the one to go on with.
        var exerciseID: UUID?
    }

    fileprivate(set) var opening: Opening?
    /// The exercise on screen; the Live Activity shows the same one.
    var exerciseID: UUID?
    /// The one that was on screen when it closed: the group's page opens it.
    private(set) var lastExerciseID: UUID?
    var isOpen: Bool { opening != nil }

    /// Put off with Do Later, in that order. Kept when the player closes, so
    /// Continue goes on with the same exercise, here and on the group's page.
    var putOff: [UUID] = []

    /// Workouts completed in the player this launch: Train goes back to its
    /// first page, where the finished workout is.
    private(set) var completions = 0
    /// The ad and the rating wait for the cover to be down.
    @ObservationIgnored fileprivate var finished = false
    @ObservationIgnored fileprivate var afterClosing: [() -> Void] = []
    /// The cover is there: only then does something happen once it has gone.
    @ObservationIgnored fileprivate var isUp = false

    /// iOS tells that the phone turned hot only to an app that has asked once
    /// how hot it is; the lifter stands still then.
    private init() { _ = ProcessInfo.processInfo.thermalState }

    /// Opens the player on `day`'s workout. Before its first set, the Live
    /// Activity comes up with it.
    func open(on day: Date = Date(), group: MuscleGroup? = nil, exerciseID: UUID? = nil, store: WorkoutStore) {
        guard opening == nil, let session = store.session(on: day), !session.exercises.isEmpty else { return }
        if !session.hasCompletedSets { LiveActivityManager.shared.beginWorkout(on: day) }
        opening = Opening(day: session.day, group: group, exerciseID: exerciseID)
        touch()
    }

    /// Closes it; `action` runs once the cover is down (now, when it is not up).
    func close(then action: (() -> Void)? = nil) {
        UserDefaults.standard.removeObject(forKey: Self.lastKey)
        guard isOpen else {
            action?()
            return
        }
        if let action, isUp { afterClosing.append(action) }
        opening = nil
        lastExerciseID = exerciseID
        exerciseID = nil
        LiveActivityManager.shared.dropUntouchedStart()
        if !isUp { action?() }
    }

    /// Closes it after Complete Workout.
    func closeFinished() {
        finished = true
        completions += 1
        close()
    }

    // MARK: Kept through a relaunch

    private static let lastKey = "workout.player.last"
    /// How long an untouched workout is still the one going on.
    private static let lasts: TimeInterval = 2 * 3600

    /// Something was done in it just now.
    func touch() {
        guard let opening else { return }
        UserDefaults.standard.set(["day": opening.day.timeIntervalSinceReferenceDate,
                                   "group": opening.group?.rawValue ?? "",
                                   "at": Date().timeIntervalSinceReferenceDate] as [String: Any],
                                  forKey: Self.lastKey)
    }

    /// iOS may end the app while another one is in front (music, a message):
    /// a workout that was on screen comes back with it.
    fileprivate func reopen(store: WorkoutStore) {
        guard opening == nil, store.profile != nil,
              let last = UserDefaults.standard.dictionary(forKey: Self.lastKey),
              let day = last["day"] as? Double, let at = last["at"] as? Double else { return }
        UserDefaults.standard.removeObject(forKey: Self.lastKey)
        let start = Date(timeIntervalSinceReferenceDate: day)
        guard Date().timeIntervalSinceReferenceDate - at < Self.lasts, !Self.isLedElsewhere,
              let session = store.session(on: start), session.completedAt == nil,
              session.exercises.contains(where: WorkoutRun.isOpen) else { return }
        opening = Opening(day: session.day, group: (last["group"] as? String).flatMap(MuscleGroup.init(rawValue:)))
        touch()
    }

    /// The app was launched by a notification or a link to another page: that
    /// page opens, the workout goes on from Continue.
    private static var isLedElsewhere: Bool {
        if let route = NudgeRouter.shared.pending, route != .train { return true }
        return DeepLinkRouter.shared.pending.flatMap(DeepLinkRouter.destination(of:)).map { $0 != .train } ?? false
    }
}

extension View {
    /// Shows the player over every tab. Goes inside RootView's
    /// `.environment` calls, which its cover then inherits.
    func workoutPlayerHost() -> some View { modifier(WorkoutPlayerHost()) }
}

private struct WorkoutPlayerHost: ViewModifier {
    @Environment(WorkoutStore.self) private var store
    @Environment(RestTimer.self) private var restTimer
    @Environment(Ads.self) private var ads
    @Environment(\.requestReview) private var requestReview
    @State private var player = WorkoutPlayer.shared

    func body(content: Content) -> some View {
        @Bindable var player = player
        content
            .fullScreenCover(item: $player.opening, onDismiss: closed) { opening in
                WorkoutPlayerCover(opening: opening, store: store, restTimer: restTimer)
            }
            .task { player.reopen(store: store) }
    }

    private func closed() {
        player.isUp = false
        if player.finished {
            player.finished = false
            ads.moment(.workoutCompleted)
            ReviewPrompt.workoutCompleted(count: store.completedWorkoutCount, request: requestReview)
        }
        let actions = player.afterClosing
        player.afterClosing = []
        actions.forEach { $0() }
    }
}

/// The player in its cover: a stack of its own, so the technique page opens
/// over it and comes back to it, and the paywall and the confetti that the
/// tabs below can't show from under a cover.
struct WorkoutPlayerCover: View {
    let opening: WorkoutPlayer.Opening

    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @State private var run: WorkoutRun
    @State private var router = TrainRouter()
    @State private var paywall = Paywall()

    init(opening: WorkoutPlayer.Opening, store: WorkoutStore, restTimer: RestTimer) {
        self.opening = opening
        _run = State(initialValue: WorkoutRun(day: opening.day, group: opening.group, first: opening.exerciseID,
                                              store: store, restTimer: restTimer))
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            WorkoutPlayerView(run: run)
                .toolbar(.hidden, for: .navigationBar)
                .trainDestinations()
        }
        .environment(router)
        .environment(paywall)
        .confettiHost(inPlayer: true)
        // A friend's cheer, over the player as over the tabs.
        .overlay(alignment: .top) { cheer }
        .animation(.spring(duration: 0.5, bounce: 0.35), value: FriendsTrainingService.shared.cheer?.id)
        .sheet(item: $paywall.reason) { reason in
            PremiumView(reason: reason, profile: store.profile, plan: paywall.plan)
                .environment(purchases)
        }
        .tint(DS.silver)
        .onAppear { WorkoutPlayer.shared.isUp = true }
        .onDisappear { run.leave() }
        .dsLayoutRoot()
    }

    @ViewBuilder
    private var cheer: some View {
        if let cheer = FriendsTrainingService.shared.cheer {
            FriendCheerPopup(cheer: cheer, onDone: { FriendsTrainingService.shared.cheerShown() })
                .id(cheer.id)
        }
    }
}
