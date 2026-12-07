//
//  MascotDirector.swift
//  GymWorkout
//
//  What the mascot by Ask MUSQ on Today reacts to (owner-approved plan,
//  2026-12-01): the moments the app already knows about, posted where they
//  happen (`DailyStore` for water, meals and sleep; `SetLogging` for a
//  record; Train's finish mark for a finished workout; Today for the rings
//  and the step goal). Today's mascot plays the newest one still fresh when
//  it is on screen, so a meal logged from the quick log sheet plays as the
//  sheet closes, and a workout finished on Train plays when Today is
//  opened next.
//

import Foundation
import Observation

enum MascotEvent: String {
    case water, meal, sleepLogged, workoutDone, record, ringsGreen, stepGoal

    /// How long after it happened it is still worth playing.
    var freshFor: TimeInterval {
        switch self {
        case .workoutDone, .record: return 30 * 60
        default: return 90
        }
    }
}

@Observable
final class MascotDirector {
    static let shared = MascotDirector()

    struct Posted: Equatable {
        let event: MascotEvent
        let at: Date
        let id = UUID()
    }

    /// The newest event not played yet.
    private(set) var pending: Posted?
    /// Meals take turns between the two eating moves.
    @ObservationIgnored private var meals = 0

    func post(_ event: MascotEvent, at date: Date = Date()) {
        pending = Posted(event: event, at: date)
    }

    /// The pending event, if still fresh, as what to play; clears it.
    func take(now: Date = Date()) -> MascotPerformance? {
        guard let posted = pending else { return nil }
        pending = nil
        guard now.timeIntervalSince(posted.at) < posted.event.freshFor else { return nil }
        return performance(for: posted.event)
    }

    func performance(for event: MascotEvent) -> MascotPerformance {
        switch event {
        case .water:
            return MascotPerformance(move: .drink, fps: 9)
        case .meal:
            meals += 1
            return MascotPerformance(move: meals.isMultiple(of: 2) ? .eatB : .eatA, fps: 9)
        case .sleepLogged:
            return MascotPerformance(move: [.stretchA, .stretchB, .stretchC].randomElement() ?? .stretchA, fps: 9)
        case .workoutDone:
            return MascotPerformance(move: .celebrate, fps: 11)
        case .record:
            return MascotPerformance(move: Bool.random() ? .jumpA : .jumpB, fps: 11)
        case .ringsGreen:
            return MascotPerformance(move: .headPat, fps: 9)
        case .stepGoal:
            return MascotPerformance(move: .clap, repeats: 2, fps: 12)
        }
    }
}
