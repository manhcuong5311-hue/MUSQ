//
//  AudioSessionGate.swift
//  GymWorkout
//
//  Who has the app's audio session (2026-12-15): the mic that hears a quick
//  log or a meal scan's note (`VoiceInput`), the voice that says an
//  exercise's name (`NameSpeaker`), or no one. The mic's turn moved here
//  from VoiceInput, so the voice knows about it too. The mic always wins:
//  it stops a name being said before it sets the session up for recording,
//  and no name is said from then until the mic has let the session go. A
//  mic that only waits for its dictation model to download doesn't have
//  the session yet, so names can still be said (2026-12-24).
//  A late "done" switches the session off only for the claim that is
//  still the latest, so neither side ever cuts the other one off.
//

import Foundation

@MainActor
enum AudioSessionGate {
    enum Owner { case none, mic, speech }

    /// Who set the audio session up last and hasn't let it go.
    private(set) static var owner: Owner = .none
    /// Counts claims: a release from an older one (a name that ended after
    /// the mic or a newer name took over) changes nothing.
    private static var claims = 0

    /// Whether a mic setup or teardown is running, app-wide, and who waits
    /// for it: they run one at a time, so a late teardown never switches
    /// off the audio session a newer start has just turned on.
    private static var busy = false
    private static var waiters: [CheckedContinuation<Void, Never>] = []

    /// The mic has the session, from setting it up to letting it go: no
    /// name is said then.
    static var micHasIt: Bool { owner == .mic }

    /// Waits until no other mic setup or teardown is running.
    static func takeTurn() async {
        guard busy else { busy = true; return }
        await withCheckedContinuation { waiters.append($0) }
    }

    /// Hands the turn to the next one waiting, if any.
    static func endTurn() {
        if waiters.isEmpty { busy = false } else { waiters.removeFirst().resume() }
    }

    /// Takes the session for `newOwner`, before setting it up. The number
    /// goes back to `release`.
    static func claim(_ newOwner: Owner) -> Int {
        claims += 1
        owner = newOwner
        return claims
    }

    /// Lets the session go for `claim`. True only when no one has claimed
    /// it since: the caller still had it and switches it off.
    static func release(_ claim: Int) -> Bool {
        guard claim == claims, owner != .none else { return false }
        owner = .none
        return true
    }
}
