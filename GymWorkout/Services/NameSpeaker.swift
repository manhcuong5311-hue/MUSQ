//
//  NameSpeaker.swift
//  GymWorkout
//
//  Says an exercise's or a stretch's name out loud in American English
//  (2026-12-15), for the speaker beside the title: names stay English in
//  every language, and this is how to hear one said. One voice, picked
//  once: an American English voice on the phone, premium, then enhanced,
//  else the standard one, never a novelty voice or a Personal Voice; with
//  none, the speaker hides. The synthesizer is made when the first speaker
//  shows, not at launch, and kept: one freed mid-word cuts the word off.
//
//  Review fix (2026-12-16): the voices on the phone are listed off the
//  main actor (60-130 ms), so the page whose speaker shows first never
//  waits for them; the voice and the synthesizer are made on the main
//  actor once one is picked. A tap meanwhile is said then: only the
//  latest tap's name, once.
//
//  The audio session is set up on every tap, since the mic and an ad's
//  video change it in between: playback, so the name plays with the
//  silent switch on (the user asked for it), with music ducked and a
//  podcast paused, and let go when the name is done, with a notice that
//  brings their audio back. `AudioSessionGate` keeps it from ever
//  switching off the mic's session. A name stops when its page closes
//  (before an ad can open), when the app leaves the foreground, and when
//  a call or an alarm interrupts it.
//

import AVFoundation
import Observation

@MainActor
@Observable
final class NameSpeaker: NSObject {
    static let shared = NameSpeaker()

    /// The name being said, as its title shows it; nil when quiet.
    private(set) var speaking: String?
    /// False once it's known the phone has no American English voice: the
    /// speaker hides.
    private(set) var hasVoice = true

    @ObservationIgnored private var prepared = false
    /// The voice is being picked, off the main actor.
    @ObservationIgnored private var picking = false
    /// The name tapped while the voice was being picked, said once it is;
    /// a later tap replaces it, a stop drops it.
    @ObservationIgnored private var pending: String?
    @ObservationIgnored private var voice: AVSpeechSynthesisVoice?
    @ObservationIgnored private var synthesizer: AVSpeechSynthesizer?
    /// The name being said, held so that its "done" can be told from an
    /// older one's.
    @ObservationIgnored private var current: AVSpeechUtterance?
    /// Bumped by every name said: a stop's fallback for an older one does
    /// nothing.
    @ObservationIgnored private var generation = 0
    /// `AudioSessionGate`'s number for the session the current name set up.
    @ObservationIgnored private var claim = 0
    @ObservationIgnored private var interruptions: (any NSObjectProtocol)?

    private override init() {
        super.init()
    }

    /// Picks the voice and makes the synthesizer, once: when the first
    /// speaker shows, so the first tap doesn't wait for them. The voices
    /// are listed off the main actor; `ready` takes it from there.
    func prepare() {
        guard !prepared else { return }
        prepared = true
        picking = true
        Task {
            let identifier = await Task.detached(priority: .userInitiated) {
                NameSpeaker.americanVoiceIdentifier()
            }.value
            self.ready(voiceIdentifier: identifier)
        }
    }

    /// The voice is picked: makes it and the synthesizer, or hides the
    /// speaker when the phone has no American English voice. A name tapped
    /// meanwhile is said now.
    private func ready(voiceIdentifier: String?) {
        picking = false
        voice = voiceIdentifier.flatMap { AVSpeechSynthesisVoice(identifier: $0) }
        guard voice != nil else {
            pending = nil
            hasVoice = false
            return
        }
        let synthesizer = AVSpeechSynthesizer()
        // The app's own session, set up on every tap below.
        synthesizer.usesApplicationAudioSession = true
        synthesizer.delegate = self
        self.synthesizer = synthesizer
        // A call or an alarm: the name stops and lets the session go.
        interruptions = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(), queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.stop()
            }
        }
        if let name = pending {
            pending = nil
            speak(name)
        }
    }

    /// Says `name`, the text its title shows, from the start, even when
    /// it's being said already. While the voice is still being picked, it's
    /// said once it is, unless another tap or a stop comes first.
    func speak(_ name: String) {
        prepare()
        guard !picking else {
            pending = name
            return
        }
        guard let synthesizer, let voice else { return }
        // The session is the mic's until it lets go.
        guard !AudioSessionGate.micHasIt else { return }
        if current != nil { synthesizer.stopSpeaking(at: .immediate) }
        let session = AVAudioSession.sharedInstance()
        let claim = AudioSessionGate.claim(.speech)
        do {
            try session.setCategory(.playback, mode: .voicePrompt,
                                    options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
            try session.setActive(true)
        } catch {
            // A call has the audio: say nothing, and let go of a session
            // an earlier name may have left on.
            if AudioSessionGate.release(claim) { deactivate(retrying: true) }
            return
        }
        let utterance = AVSpeechUtterance(string: ExerciseSpeech.spoken(name))
        utterance.voice = voice
        // A little slower than the default 0.5, so every word comes out clearly.
        utterance.rate = 0.45
        // This voice, not VoiceOver's, which may be a Vietnamese one.
        utterance.prefersAssistiveTechnologySettings = false
        generation += 1
        current = utterance
        self.claim = claim
        speaking = name
        synthesizer.speak(utterance)
    }

    /// Stops the name being said; its session is let go once it has. A
    /// name still waiting for the voice is never said.
    func stop() {
        pending = nil
        if speaking != nil { speaking = nil }
        guard let synthesizer, current != nil else { return }
        synthesizer.stopSpeaking(at: .immediate)
        // `didCancel` lets the session go; should none come (a name stopped
        // before it began), this does.
        let stopped = generation
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self, self.generation == stopped, self.current != nil else { return }
            self.finish()
        }
    }

    /// The synthesizer is done with the utterance `id`: the current name,
    /// or an older one a newer tap cut off, which changes nothing.
    private func ended(_ id: ObjectIdentifier) {
        guard let current, ObjectIdentifier(current) == id else { return }
        finish()
    }

    /// Lets the session go if the name still has it (the mic may have
    /// taken it meanwhile), telling other apps they can play again.
    private func finish() {
        current = nil
        if speaking != nil { speaking = nil }
        if AudioSessionGate.release(claim) { deactivate(retrying: true) }
    }

    /// Switches the session off, with the notice. Refused while the last
    /// sound is still playing out, it's tried once more a moment later, if
    /// no one has claimed the session since, so music never stays ducked.
    private func deactivate(retrying: Bool) {
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            guard retrying else { return }
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(300))
                guard let self, AudioSessionGate.owner == .none else { return }
                self.deactivate(retrying: false)
            }
        }
    }

    /// The identifier of an installed American English voice, the best on
    /// the phone: premium, then enhanced, else the standard one. Never a
    /// novelty voice or a Personal Voice. Sorted, so it's the same voice on
    /// every launch. Nonisolated: it runs off the main actor (`prepare`),
    /// touching nothing of the speaker's, and hands back only a String.
    nonisolated private static func americanVoiceIdentifier() -> String? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "en-US" && $0.voiceTraits.isDisjoint(with: [.isNoveltyVoice, .isPersonalVoice]) }
            .sorted { $0.identifier < $1.identifier }
        let voice = voices.first { $0.quality == .premium }
            ?? voices.first { $0.quality == .enhanced }
            ?? AVSpeechSynthesisVoice(language: "en-US")
        return voice?.identifier
    }
}

extension NameSpeaker: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.ended(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.ended(id) }
    }
}
