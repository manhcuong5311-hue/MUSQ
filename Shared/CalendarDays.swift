import Foundation

/// Steps and counts in whole days, for days kept by `startOfDay` (2026-12-24).
///
/// A day doesn't always start at 00:00: where clocks go forward at midnight
/// (Chile, Egypt, Lebanon, the Azores) one day a year starts at 01:00, and
/// where they go back to it (Cuba, the Azores) one has two midnights. A plain
/// `date(byAdding: .day, …)` keeps the clock time, so from such a day it
/// lands an hour beside the start of the day it means, finds nothing kept
/// under it and, in a loop, never gets back; `dateComponents([.day], …)`
/// counts one day too few from it on every later day.
nonisolated extension Calendar {
    /// The start of the day `days` after `date`'s (before it when negative).
    func startOfDay(_ days: Int, from date: Date) -> Date {
        let day = startOfDay(for: date)
        return startOfDay(for: self.date(byAdding: .day, value: days, to: day) ?? day)
    }

    /// Calendar days from `start`'s day to `end`'s: 1 from yesterday to today.
    func days(from start: Date, to end: Date) -> Int {
        Int((startOfDay(for: end).timeIntervalSince(startOfDay(for: start)) / 86_400).rounded())
    }
}
