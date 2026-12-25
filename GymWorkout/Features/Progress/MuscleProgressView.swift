//
//  MuscleProgressView.swift
//  GymWorkout
//
//  The Progress tab. Since 2026-12-23 (the owner picked "B, iPad mức 2") it
//  is one page, `ProgressHome`: the week as a ring over six tiles, each of
//  which opens a page of its own (`ProgressPage`). It replaced the three
//  sections Overview, Body and Strength.
//
//  This file is what holds the page: the stack and its pages, the tab bar,
//  the goal's sheets, and arriving from Today.
//

import Combine
import Observation
import SwiftUI

/// The page Progress should open on, asked for from outside the tab: Today's
/// steps, sleep and weight, Sunday's notification. One-shot and in memory only (the
/// root view owns it): Progress clears it on arrival, and a relaunch opens
/// the front page as usual.
@MainActor
@Observable
final class ProgressFocus {
    enum Target: Hashable { case steps, sleep, lifted, weight }

    var target: Target?
}

extension EnvironmentValues {
    /// The day Progress is showing. Its pages read the clock as they work
    /// their numbers out, so a new day builds them again.
    @Entry var progressDay: Date = .distantPast
}

struct MuscleProgressView: View {
    @Binding var tab: AppTab

    /// Set by Today and the root view; nil in previews.
    @Environment(ProgressFocus.self) private var progressFocus: ProgressFocus?
    @State private var router = TrainRouter()
    /// The goal's sheets live here, above the iPhone/iPad layouts, so a
    /// rotation that rebuilds the cards doesn't close them (review).
    @State private var goalLauncher = GoalLauncher()
    /// The tiles' pages open out of them (`ZoomButton`).
    @Namespace private var zoom
    @Environment(\.scenePhase) private var scenePhase
    @State private var day = Calendar.current.startOfDay(for: Date())

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            ProgressHome(tab: $tab, goalLauncher: goalLauncher)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    TabBarView(selection: $tab)
                }
                .trainDestinations()
                .toolbar(.hidden, for: .navigationBar)
        }
        .zoomScope(zoom)
        .environment(router)
        .environment(goalLauncher)
        .environment(\.progressDay, day)
        // Eat's, Sleep's and Train's pages ask MUSQ from here too.
        .coachChatHost()
        // A new record's confetti over the group lists the muscles page
        // pushes here, where sets are ticked as on Train (2026-11-29,
        // `SetLogging.celebrateRecord`).
        .confettiHost()
        .tint(DS.silver)
        .goalLauncher(goalLauncher)
        // Midnight, or coming back on another day: a new week must not open
        // on last week's closed ring.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            day = Calendar.current.startOfDay(for: Date())
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { day = Calendar.current.startOfDay(for: Date()) }
        }
        .onChange(of: progressFocus?.target, initial: true) { _, target in
            guard let target else { return }
            progressFocus?.target = nil
            switch target {
            case .steps: router.path = [.progress(.steps)]
            case .sleep: router.path = [.progress(.pillar(.sleep))]
            case .lifted: router.path = [.progress(.lifted)]
            case .weight: router.path = [.progress(.weight)]
            }
        }
    }
}

#Preview("Muscles · 11-inch portrait") {
    MuscleProgressView(tab: .constant(.muscles))
        .environment(WorkoutStore())
        .environment(DailyStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview-daily.json")))
        .environment(AppleHealth())
        .environment(RestTimer())
        .environment(Purchases())
        .environment(Ads(purchases: Purchases()))
        .environment(Paywall())
        .dsPreview(.pad11Portrait750)
}

#Preview("Muscles · 13-inch landscape") {
    MuscleProgressView(tab: .constant(.muscles))
        .environment(WorkoutStore())
        .environment(DailyStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview-daily.json")))
        .environment(AppleHealth())
        .environment(RestTimer())
        .environment(Purchases())
        .environment(Ads(purchases: Purchases()))
        .environment(Paywall())
        .dsPreview(.pad13Landscape1110)
}
