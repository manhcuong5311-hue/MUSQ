//
//  Paywall.swift
//  GymWorkout
//
//  Opens the Premium sheet from anywhere: a common mistake, Preset 2 or 3,
//  the stretches, the Profile card. One sheet,
//  presented by RootView, so no screen has to host it. Onboarding presents
//  its own (it has to finish onboarding when the sheet closes).
//

import Observation

@Observable
final class Paywall {
    /// What the person tapped, which the sheet's headline speaks to.
    enum Reason: String, Identifiable {
        case onboarding, mistake, preset, profile
        /// The Ask MUSQ coach bar on Today.
        case coach
        /// Logging a meal from a photo.
        case mealScan
        /// Raised from the goal photo on Today and Progress.
        case goalPhoto
        /// The library's Stretch filter without a plan: the stretches and
        /// warm-ups are Premium and Pro only (2026-11-30, owner: "premium vs
        /// pro mới truy cập được giãn cơ").
        case stretch
        var id: String { rawValue }
    }

    var reason: Reason?

    func show(_ reason: Reason) { self.reason = reason }
}

/// What Premium unlocks, in one place.
enum Premium {
    /// Saved presets a free account can save per group: Preset 1.
    static let freePresets = 1
}
