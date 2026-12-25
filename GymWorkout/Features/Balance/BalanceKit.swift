//
//  BalanceKit.swift
//  GymWorkout
//
//  What Balance's sheet (`BalanceSheet`) and the pillar pages say in the same
//  words: how a pillar stands in a few words, and its one way in (today's
//  log, or how scoring starts). A pillar with nothing to score says why,
//  never a 0.
//

import Foundation

enum BalanceKit {

    /// Train's score is held back in a paused week, though the pillar is
    /// otherwise "scored".
    static func isPausedTrain(_ score: PillarScore, paused: Bool) -> Bool {
        paused && score.pillar == .train && score.score == nil
    }

    /// A pillar in a few words: its summary, or why it has no score.
    static func caption(_ score: PillarScore, paused: Bool) -> String {
        if isPausedTrain(score, paused: paused) {
            return String(localized: "Paused this week", comment: "Balance: Train while the week is paused")
        }
        switch score.status {
        case .scored, .needsMore: return score.summary
        case .notTracked: return String(localized: "Not tracked", comment: "Balance: a pillar with no data")
        case .off:
            // Eat still on in Settings but with nothing it may score (kidney
            // disease and calorie numbers hidden): not the user's off switch.
            if score.pillar == .eat && BalanceSettings.shared.scoresEat {
                return String(localized: "Nothing to score", comment: "Balance: Eat with neither protein nor calories scored")
            }
            return String(localized: "Off in Settings", comment: "Balance: a pillar the user stopped scoring")
        }
    }

    /// A pillar's one way in. Today's eating check-in and "Slept about…" are
    /// offered while today has none, whatever the pillar's status
    /// (`BalanceScore.todayInvitation`), so a pillar scored from them keeps
    /// its way in; a pillar with no score yet says how scoring starts. Sleep
    /// with nothing to estimate offers Apple Health until it's connected.
    /// Nil for a pillar that's off, and for Train (always scored).
    static func invitation(for score: PillarScore, today input: BalanceInputs?, health: AppleHealth?) -> BalanceAction? {
        if score.status == .off { return nil }
        let scored = score.status == .scored
        let offer = input.flatMap { BalanceScore.todayInvitation($0, pillar: score.pillar) }
        switch score.pillar {
        case .train:
            return nil
        case .eat:
            guard let offer else { return nil }
            guard scored else {
                return BalanceAction(pillar: .eat,
                                     text: String(localized: "Two taps each evening: how protein went, and eating against your plan."),
                                     kind: offer.kind)
            }
            return offer
        case .sleep:
            if let offer {
                return scored ? offer
                    : BalanceAction(pillar: .sleep,
                                    text: String(localized: "Tap about how long you slept each morning, or connect Apple Health."),
                                    kind: offer.kind)
            }
            guard !scored, let health, health.access == .notAsked else { return nil }
            return BalanceAction(pillar: .sleep,
                                 text: String(localized: "Connect Apple Health to score sleep from your Watch or iPhone."),
                                 kind: .connectHealth)
        }
    }
}

extension Balance {
    /// The three parts as every page shows them: Eat, Sleep, Train.
    var inOrder: [PillarScore] { [eat, sleep, train] }
}
