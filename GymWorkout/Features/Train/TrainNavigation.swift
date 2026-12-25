//
//  TrainNavigation.swift
//  GymWorkout
//
//  Navigation shared by the Train and Progress tabs: both can open a muscle
//  group's preset, an exercise's sets, and the full 3D trainer; the Progress
//  tab also opens its own pages and the workout history.
//

import SwiftUI
import Observation

enum TrainRoute: Hashable {
    /// `level` opens an unplanned group on that preset instead of the one
    /// it would open on.
    case preset(MuscleGroup, day: Date, level: PresetLevel? = nil)
    case exercise(UUID)
    case trainer(exerciseName: String)
    /// A logged day, read-only.
    case session(UUID)
    /// One exercise across every day it was done, read-only.
    case exerciseHistory(String)
    /// A page behind one of the Progress tab's tiles.
    case progress(ProgressPage)
}

/// Owns a tab's navigation path so screens deep in the stack can push after
/// doing some work first (e.g. saving a preview before opening its sets).
@Observable
final class TrainRouter {
    var path: [TrainRoute] = []

    func push(_ route: TrainRoute) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
}

extension View {
    /// The tab's pages. An exercise's sets and its 3D trainer zoom out of
    /// the exercise's row on the group's list when a tap on the row opened
    /// them (2026-11-29, `MotionKit`): the row's `ZoomButton` carries the
    /// route its tap pushes (`MusclePresetView`), so the trainer opened from
    /// the exercise's own page slides in as before. Progress's pages zoom
    /// out of their tiles the same way (2026-12-23); the others slide.
    func trainDestinations() -> some View {
        navigationDestination(for: TrainRoute.self) { route in
            switch route {
            case .preset(let group, let day, let level):
                MusclePresetView(group: group, day: day, initialLevel: level)
            case .exercise(let id):
                // Pushed on every device; only the iPad preset screen embeds
                // it as a pane instead, without a route.
                ExerciseDetailView(workoutExerciseID: id, presentation: .pushed)
                    .zoomDestination(id: route)
            case .trainer(let name):
                if let exercise = ExerciseCatalog.exercise(named: name) {
                    Exercise3DView(exercise: exercise)
                        .zoomDestination(id: route)
                }
            case .session(let id):
                SessionHistoryView(sessionID: id)
            case .exerciseHistory(let name):
                ExerciseHistoryView(exerciseName: name)
            case .progress(let page):
                ProgressPageView(page: page)
                    .zoomDestination(id: route)
            }
        }
    }
}

// MARK: - Wording

/// Recovery wording in one place. Always phrased as an estimate.
///
/// Muscle parts sit in label slots ("Recovering: Front delts"), never
/// inside a sentence, and every day case has a sentence of its own
/// (2026-12-15), so each language words them its own way.
enum RecoveryText {
    static func trainedAgo(_ date: Date, now: Date = Date()) -> String {
        let hours = now.timeIntervalSince(date) / 3600
        if hours < 1 { return String(localized: "Trained less than an hour ago") }
        if hours < 24 {
            return String(localized: "Trained \(Int(hours)) hours ago",
                          comment: "Recovery: whole hours since a muscle was trained, 1 to 23: Trained 1 hour ago, Trained 5 hours ago")
        }
        let days = Calendar.current.days(from: date, to: now)
        return days <= 1 ? String(localized: "Trained yesterday")
            : String(localized: "Trained \(days) days ago", comment: "Recovery: days since a muscle was trained, 2 or more")
    }

    /// "Today", "Yesterday", "Mon 21 Sep". `asLabel` for a day that
    /// stands on its own, a title or a row that opens with it: a language
    /// that writes weekdays in lower case puts its capital on there
    /// ("Jue, 17 dic"); inside a sentence it stays "jue, 17 dic".
    static func day(_ date: Date, now: Date = Date(), asLabel: Bool = false) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) { return String(localized: "Yesterday") }
        let format = Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated)
        return date.formatted(asLabel ? format.sentenceStart : format)
    }

    static func hours(_ value: Double) -> String {
        String(localized: "\(Int(value.rounded(.up))) hours",
               comment: "Recovery sheet: hours, rounded up, 1 or more: 1 hour, 35 hours")
    }

    static func remaining(_ hours: Double) -> String {
        String(localized: "~\(Int(hours.rounded(.up)))h remaining", comment: "Estimated recovery time left, in hours")
    }

    // MARK: Parts

    /// "Front delts", "Side delts, Rear delts": the parts' names for a
    /// label slot, each as its title.
    static func list(_ parts: [MusclePart]) -> String {
        L10n.labelList(parts.map(\.title))
    }

    /// "Recovering: Front delts", "Recovering: Side delts, Rear delts".
    static func recovering(_ parts: [MusclePart]) -> String {
        String(localized: "Recovering: \(list(parts))",
               comment: "Label, then the muscles still recovering, each as its title: “Recovering: Front delts”, “Recovering: Side delts, Rear delts”")
    }

    /// "Ready: Side delts, Rear delts".
    static func ready(_ parts: [MusclePart]) -> String {
        String(localized: "Ready: \(list(parts))",
               comment: "Label, then the muscles recovered, each as its title: “Ready: Side delts, Rear delts”")
    }

    /// The day a sentence is about: today, yesterday, or another day by its
    /// date ("Mon 21 Sep"). Each case has whole sentences of its own, so a
    /// language words the day where and how it needs to. Decided on the
    /// dates, as `day`'s words are in the current language.
    enum DayCase {
        case today, yesterday
        /// Another day, as `day(_:now:)` writes it: "Mon 21 Sep".
        case date(String)

        init(_ date: Date, now: Date = Date()) {
            let calendar = Calendar.current
            if calendar.isDate(date, inSameDayAs: now) {
                self = .today
            } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
                      calendar.isDate(date, inSameDayAs: yesterday) {
                self = .yesterday
            } else {
                self = .date(RecoveryText.day(date, now: now))
            }
        }
    }

    /// Recent load that doesn't hold the group back, as a label: "Front
    /// delts: helped yesterday", "Lower back: trained yesterday".
    static func sideNote(_ record: MusclePartRecord, now: Date = Date()) -> String {
        let part = record.part.title
        let helped = record.kind == .indirect
        switch DayCase(record.lastTrainedAt, now: now) {
        case .today:
            return helped
                ? String(localized: "\(part): helped today",
                         comment: "A muscle worked by another group's exercises today, as a label: “Front delts: helped today”")
                : String(localized: "\(part): trained today",
                         comment: "A muscle trained today, as a label: “Lower back: trained today”")
        case .yesterday:
            return helped
                ? String(localized: "\(part): helped yesterday",
                         comment: "A muscle worked by another group's exercises yesterday, as a label: “Front delts: helped yesterday”")
                : String(localized: "\(part): trained yesterday",
                         comment: "A muscle trained yesterday, as a label: “Lower back: trained yesterday”")
        case .date(let day):
            return helped
                ? String(localized: "\(part): helped on \(day)",
                         comment: "A muscle worked by another group's exercises, as a label, then a date: “Front delts: helped on Mon 21 Sep”")
                : String(localized: "\(part): trained on \(day)",
                         comment: "A muscle trained on a day, as a label, then a date: “Lower back: trained on Mon 21 Sep”")
        }
    }

    /// How the part was worked that day: "Trained yesterday", "Helped
    /// yesterday", "Helped a lot yesterday".
    static func load(_ record: MusclePartRecord, now: Date = Date()) -> String {
        switch (record.kind, DayCase(record.lastTrainedAt, now: now)) {
        case (.direct, .today):
            return String(localized: "Trained today", comment: "Recovery sheet: how a muscle was worked, and when")
        case (.direct, .yesterday):
            return String(localized: "Trained yesterday")
        case (.direct, .date(let day)):
            return String(localized: "Trained on \(day)",
                          comment: "Recovery sheet: how a muscle was worked, then a date: “Trained on Mon 21 Sep”")
        case (.heavyIndirect, .today):
            return String(localized: "Helped a lot today",
                          comment: "Recovery sheet: a muscle that helped other exercises in many sets today")
        case (.heavyIndirect, .yesterday):
            return String(localized: "Helped a lot yesterday",
                          comment: "Recovery sheet: a muscle that helped other exercises in many sets yesterday")
        case (.heavyIndirect, .date(let day)):
            return String(localized: "Helped a lot on \(day)",
                          comment: "Recovery sheet: a muscle that helped other exercises in many sets, then a date: “Helped a lot on Mon 21 Sep”")
        case (.indirect, .today):
            return String(localized: "Helped today", comment: "Recovery sheet: a muscle that helped other exercises today")
        case (.indirect, .yesterday):
            return String(localized: "Helped yesterday", comment: "Recovery sheet: a muscle that helped other exercises yesterday")
        case (.indirect, .date(let day)):
            return String(localized: "Helped on \(day)",
                          comment: "Recovery sheet: a muscle that helped other exercises, then a date: “Helped on Mon 21 Sep”")
        }
    }
}

/// A logged set in a few characters, the same everywhere it is listed.
enum SetText {
    /// "60 kg × 10", "12 reps" without a load, "45s" for a hold.
    static func short(_ set: WorkoutSet, measure: SetMeasure, unit: WeightUnit) -> String {
        if measure == .time { return SetMeasure.clock(set.reps) }
        guard let weight = set.weight, weight > 0 else { return measure.value(set.reps) }
        return String(localized: "\(unit.format(weight)) × \(set.reps)", comment: "A logged set, load × reps: “60 kg × 10”")
    }
}
