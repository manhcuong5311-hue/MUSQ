//
//  TodayStamps.swift
//  GymWorkout
//
//  What Today's line has already shown as done (2026-12-24). A meal logged
//  from the tab bar, a workout finished on Train: the line shows it still
//  to do until the member is back in front of it, then ticks it while they
//  watch (`TodayHome.stamp`). It carries over the food card's rule of
//  2026-11-29: a moment plays when it's seen, once per new entry.
//
//  In memory only: after a cold start the day shows as it stands.
//

import Observation
import SwiftUI

@Observable
final class TodayStamps {
    static let shared = TodayStamps()

    /// The day it holds, and the entries shown on it (`TodayStep.entries`).
    private var day: String?
    private var shown: Set<String> = []

    /// Steps done since the line was last seen. None on a day it hasn't
    /// shown yet: that day's first look is as it stands.
    func held(_ steps: [TodayStep], on day: String) -> Set<String> {
        guard day == self.day else { return [] }
        return Set(steps.filter { !$0.entries.isEmpty && $0.entries.isDisjoint(with: shown) }.map(\.id))
    }

    /// A day's first look is as it stands. Later ones leave what is new to
    /// be ticked in front of the member (review, 2026-12-24: a meal logged
    /// on another tab was already ticked on the way back).
    func begin(_ steps: [TodayStep], on day: String) {
        guard day != self.day else { return }
        self.day = day
        shown = Self.entries(steps)
    }

    /// The line shows these as they stand.
    func show(_ steps: [TodayStep], on day: String) {
        guard day == self.day else { return begin(steps, on: day) }
        let entries = Self.entries(steps)
        if !entries.isSubset(of: shown) { shown.formUnion(entries) }
    }

    private static func entries(_ steps: [TodayStep]) -> Set<String> {
        steps.reduce(into: []) { $0.formUnion($1.entries) }
    }

    /// Ticked right on the line: nothing to wait for.
    func show(entry: String) {
        shown.insert(entry)
    }
}

// MARK: - Words

/// Today's own words (2026-12-24); the rest it shares with the app.
enum TodayWords {
    /// "1,589 left": what a number still has to go, its unit already in it
    /// where it has one ("1.5 L left", "2.7 kg left").
    static func left(_ amount: String) -> String {
        String(localized: "\(amount) left",
               comment: "Today, under a number that fills through the day, or under the weight: what's still to go, '1,589 left' (calories or steps), '1.5 L left' (water), '2.7 kg left' (weight)")
    }

    static var reached: String {
        String(localized: "Reached", comment: "Today, under a number whose goal is reached: steps or calories")
    }

    /// Past the day's plan.
    static func over(_ kcal: Int) -> String {
        String(localized: "\(kcal.formatted()) over",
               comment: "Today, under the calories eaten: how far past the day's plan, '340 over'")
    }

    static var enoughWater: String {
        String(localized: "Enough water", comment: "Today, under the water drunk once the day's target is reached; short")
    }

    static func daysInARow(_ days: Int) -> String {
        String(localized: "\(days) days in a row", comment: "Today: how many days in a row everything was done, beside a flame")
    }

    static var addAction: String {
        String(localized: "Add an action", comment: "Today: the last row of the day's action list; opens the page where actions are added")
    }

    static var reorder: String { String(localized: "Reorder") }

    static var takeOff: String {
        String(localized: "Take off the list", comment: "Today, pressing and holding an action: removes it from the day's list; it can be put back")
    }

    static var notDone: String {
        String(localized: "Not done yet", comment: "Today, VoiceOver: an action still to do today")
    }

    static var markDone: String {
        String(localized: "Mark as done", comment: "Today, VoiceOver: ticks one of the member's own actions")
    }

    static var markNotDone: String {
        String(localized: "Mark as not done", comment: "Today, VoiceOver: takes the tick off one of the member's own actions")
    }

    static var view: String {
        String(localized: "View", comment: "Today, the small button beside Start: opens today's workout without starting it. A verb; short")
    }

    static var goodNight: String {
        String(localized: "Good night", comment: "Today, after midnight, when nothing is left to do: the last line of the day's list, beside the sleeping mascot")
    }
}
