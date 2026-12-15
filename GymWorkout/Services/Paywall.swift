//
//  Paywall.swift
//  GymWorkout
//
//  Opens the Premium sheet from anywhere: a common mistake, Preset 2 or 3,
//  the stretches (which it offers Pro for), the Profile card. One sheet,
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
        /// The library's Stretch filter without Pro: the stretches and
        /// warm-ups are Pro only (2026-11-30: first Premium and Pro, owner:
        /// "premium vs pro mới truy cập được giãn cơ"; then the same day "à
        /// tôi muốn đổi stretching chỉ cho pro thôi"), so a Premium member
        /// gets here too, for the upgrade.
        case stretch
        /// A training tip in the Foundations course (2026-12-15): the tips
        /// are Premium and Pro, the lessons free (owner: "Pro và premium mới
        /// có mẹo, còn cái giải thích thường là free").
        case tip
        var id: String { rawValue }
    }

    var reason: Reason?
    /// The plan the sheet opens on, as if tapped there, when it's on offer:
    /// set by the tap that opened it (2026-11-30, Profile's Pro card links
    /// "Or Premium" to Premium Yearly, so the sheet doesn't open on the Pro
    /// plan the card has just sold); nil opens on the sheet's own first plan.
    private(set) var plan: String?

    func show(_ reason: Reason, plan: String? = nil) {
        self.plan = plan
        self.reason = reason
    }
}

/// What Premium unlocks, in one place.
enum Premium {
    /// Saved presets a free account can save per group: Preset 1.
    static let freePresets = 1
}
