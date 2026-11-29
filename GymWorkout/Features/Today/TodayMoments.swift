//
//  TodayMoments.swift
//  GymWorkout
//
//  Today's success moments in turn (2026-11-29, owner-approved motion,
//  `MotionKit`). The dock's water bounce and the food card's stamps each
//  wait for Today to be seen again after a sheet, so one quick-log visit
//  that both reaches the water target and logs a meal used to close on two
//  moments at once, with two success haptics a tenth of a second apart:
//  against one main motion on a screen and no stacked haptics. They take
//  turns instead. The food card goes first (its stamp, then the three
//  tiles' pop when that was the day's third main meal); the water waits
//  while the card has one about to play and bounces a beat after it. A
//  stamp still waiting for the card to be scrolled to holds nothing up. No
//  two of Today's success haptics come closer than `gap`.
//

import SwiftUI

@Observable
final class TodayMoments {
    /// The food card has a stamp or the three tiles' pop about to play:
    /// the card in view, Today on screen with nothing over it, the app
    /// active. The water bounce waits while it's true.
    var foodQueued = false
    /// When the last of Today's success haptics played; never observed.
    @ObservationIgnored private var lastHaptic = Date.distantPast

    /// The least time between two of Today's success haptics, about as long
    /// as a pop takes to settle.
    static let gap: Double = 0.7

    /// A moment's success haptic plays now.
    func played() {
        lastHaptic = Date()
    }

    /// How long a moment waits before it plays: its own `beat`, or longer
    /// to keep `gap` after the last haptic.
    func wait(_ beat: Double) -> Duration {
        .seconds(max(beat, Self.gap - Date().timeIntervalSince(lastHaptic)))
    }
}
