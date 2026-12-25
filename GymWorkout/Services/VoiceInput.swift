//
//  VoiceInput.swift
//  GymWorkout
//
//  Speaking a quick log (2026-11-22): water, a walk or a meal; and a meal
//  scan's note, in the app's language (`appLocale`). On iOS 26
//  the words are heard on the device by Apple's dictation model
//  (`SpeechAnalyzer` + `DictationTranscriber`, which has Vietnamese as well
//  as English); the audio never leaves the phone and nothing is kept.
//  Earlier iOS has no in-app mic here: the sheet's text field takes the
//  keyboard's own dictation instead, so MUSQ never sends audio anywhere.
//
//  Review fix (2026-11-22): a start that fails part-way lets go of
//  everything it had set up (tap, engine, analyzer, audio session, so other
//  apps' audio isn't left ducked); a stop while the mic is still getting
//  ready makes that start let go instead of turning on; setting the mic up
//  and letting it go run one at a time across the app.
//
//  Review fixes (2026-11-23): a stop while the mic is getting ready (the
//  model downloading) ends that start before it touches the audio session;
//  two stops at once are one (the second waits for the first, so what was
//  heard is final for both); `reset` clears the words heard so far for the
//  rest of a session too, and keeps "no mic here" and "access off"; a
//  language without on-device dictation reports `.unavailable` (the
//  keyboard's mic), never English heard as Vietnamese.
//
//  2026-12-15: the mic shares the audio session with the voice that says
//  an exercise's name (`NameSpeaker`), through `AudioSessionGate`, which
//  now holds the one-at-a-time turn: a start stops the name and claims
//  the session before setting it up for recording. A language after
//  English and Vietnamese is heard in the device's region when dictation
//  has that pair, else in the language's home region (`appLocale`).
//
//  2026-12-24: iOS can cut the mic while it listens: a call, an alarm or
//  Siri, the app leaving the screen, a headset plugged in or out. Nothing
//  is heard from then on, so the screen that started it is told (`onCut`)
//  and stops as after a tap, instead of saying "Listening…" to no one.
//

import AVFoundation
import Foundation
import Observation
import Speech
import UIKit

@Observable
final class VoiceInput {
    enum State: Equatable {
        case idle
        case preparing
        case listening
        /// No in-app mic here (older iOS, a locale without on-device
        /// dictation): use the keyboard's mic.
        case unavailable
        /// Microphone access turned off for MUSQ.
        case denied
        case failed
    }

    private(set) var state: State = .idle
    /// What was heard so far: finished phrases plus the one in progress.
    private(set) var transcript = ""
    /// A stop is letting the mic go: what was heard isn't final yet.
    private(set) var isStopping = false

    @ObservationIgnored private var stopAction: (() async -> Void)?
    @ObservationIgnored private var resultsTask: Task<Void, Never>?
    /// The stop letting the mic go, which another stop waits for.
    @ObservationIgnored private var stopping: Task<Void, Never>?
    /// The phrases heard and finished this session; `reset` clears them.
    @ObservationIgnored private var finished = ""
    /// Bumped by every start and stop: a start still getting ready when it
    /// was stopped (the sheet closed, the mic let go) sees it and lets go.
    @ObservationIgnored private var attempt = 0
    /// The start whose words fill `transcript`; a start that was stopped
    /// while getting ready never writes there.
    @ObservationIgnored private var liveAttempt = 0
    /// What the screen does when iOS cuts the mic, until it's stopped.
    @ObservationIgnored private var onCut: (() -> Void)?

    /// Whether the in-app mic can work on this iOS.
    static var isSupported: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    /// The language MUSQ itself shows, for words that go into its own text
    /// (a meal scan's note is read in it): Vietnamese as vi-VN and English
    /// as en-US, whatever the device's region (2026-11-22). Another
    /// language (2026-12-15) in the device's region, es-MX for Spanish in
    /// Mexico, unless that region writes it another way (zh-Hant on a phone
    /// set to China); `start` takes the language's home region (es-ES,
    /// zh-TW) when dictation lacks the pair. Never the device's own
    /// language when it isn't MUSQ's.
    static var appLocale: Locale {
        let language = Bundle.main.preferredLocalizations.first ?? ""
        if language.hasPrefix("vi") { return Locale(identifier: "vi-VN") }
        if language.hasPrefix("en") { return Locale(identifier: "en-US") }
        return regionalLocale(tag: AppLanguage.tag, region: Locale.current.region)
    }

    /// `tag`'s language in `region` (es in MX → es-MX), or in the
    /// language's home region when that region writes it another way (zh-Hant
    /// in CN → zh-TW) or there is none.
    private static func regionalLocale(tag: String, region: Locale.Region?) -> Locale {
        let language = Locale.Language(identifier: tag)
        guard let code = language.languageCode else { return Locale(identifier: tag) }
        let script = Locale.Language(identifier: language.maximalIdentifier).script
        if let region,
           Locale.Language(identifier: Locale.Language(languageCode: code, region: region).maximalIdentifier).script == script {
            return Locale(identifier: "\(code.identifier)-\(region.identifier)")
        }
        return homeLocale(of: Locale(identifier: tag)) ?? Locale(identifier: tag)
    }

    /// A locale's language in its home region: es-MX → es-ES, zh-HK →
    /// zh-TW, pt-PT → pt-BR, vi-VN stays. Nil for a code that is no
    /// language.
    private static func homeLocale(of locale: Locale) -> Locale? {
        guard let code = locale.language.languageCode else { return nil }
        let full = Locale.Language(identifier: locale.language.maximalIdentifier)
        // An unknown code fills in as another language's.
        guard full.languageCode == code else { return nil }
        let home = Locale.Language(identifier: Locale.Language(languageCode: code, script: full.script).maximalIdentifier)
        guard let region = home.region else { return nil }
        return Locale(identifier: "\(code.identifier)-\(region.identifier)")
    }

    /// Starts listening; `transcript` fills as words arrive. `onCut` is
    /// called, once, if iOS cuts the mic while it listens: the screen stops
    /// it then (`stop`), which keeps what was heard.
    func start(locale: Locale = .current, onCut: @escaping () -> Void) async {
        guard state != .listening, state != .preparing, !isStopping else { return }
        transcript = ""
        finished = ""
        guard Self.isSupported else { state = .unavailable; return }
        attempt += 1
        let mine = attempt
        self.onCut = onCut
        state = .preparing
        guard await AVAudioApplication.requestRecordPermission() else {
            if attempt == mine { state = .denied }
            return
        }
        guard #available(iOS 26.0, *) else { state = .unavailable; return }
        // An exercise's name being said stops: the session becomes the mic's.
        NameSpeaker.shared.stop()
        await AudioSessionGate.takeTurn()
        defer { AudioSessionGate.endTurn() }
        // Stopped while asking or waiting: never turn the mic on.
        guard attempt == mine else { return }
        do {
            let letGo = try await startAnalyzer(locale: locale, attempt: mine)
            if attempt == mine {
                stopAction = letGo
                state = .listening
            } else {
                // Stopped while getting ready: let go of the mic at once.
                liveAttempt = 0
                resultsTask?.cancel()
                resultsTask = nil
                await letGo()
            }
        } catch VoiceError.unsupportedLocale {
            if attempt == mine { state = .unavailable }
        } catch VoiceError.stopped {
            // Stopped while getting ready: `stop` has set the state.
        } catch {
            // `startAnalyzer` has already let go of what it set up.
            if attempt == mine { state = .failed }
        }
    }

    /// Stops listening and keeps what was heard. While the mic is still
    /// getting ready, that start lets go of it instead of turning it on.
    /// A stop while another is letting the mic go waits for that one.
    func stop() async {
        if let stopping {
            await stopping.value
            return
        }
        attempt += 1
        onCut = nil
        let action = stopAction
        stopAction = nil
        if let action {
            isStopping = true
            // The app may be leaving the screen: a moment more to run, so
            // the last words are in and the mic is let go before it sleeps.
            let app = UIApplication.shared
            var assertion = UIBackgroundTaskIdentifier.invalid
            func end() {
                guard assertion != .invalid else { return }
                app.endBackgroundTask(assertion)
                assertion = .invalid
            }
            assertion = app.beginBackgroundTask(withName: "Voice") { MainActor.assumeIsolated { end() } }
            defer { end() }
            let results = resultsTask
            let letGo = Task {
                await AudioSessionGate.takeTurn()
                await action()
                // The last words can still be on their way to `transcript`.
                // Results that never end (no sound came) get a moment only.
                let enough = Task { try await Task.sleep(for: .milliseconds(300)); results?.cancel() }
                await results?.value
                enough.cancel()
                AudioSessionGate.endTurn()
            }
            stopping = letGo
            await letGo.value
            stopping = nil
            isStopping = false
        }
        resultsTask = nil
        if state == .listening || state == .preparing { state = .idle }
    }

    /// Clears what was heard, for the rest of a session that's on too. A
    /// mic that's on or getting ready keeps going; one that can't listen
    /// here, or has no access, still says so.
    func reset() {
        transcript = ""
        finished = ""
        if state == .failed { state = .idle }
    }

    #if DEBUG
    /// For screenshots: the mic as it shows while hearing these words, with
    /// no microphone on. A stop afterwards keeps them, as after a real one.
    func previewListening(heard: String) {
        attempt += 1
        state = .listening
        transcript = heard
    }
    #endif

    /// Tells `wasCut` when iOS takes the mic from `attempt`: a call, an
    /// alarm or Siri has the sound, the app left the screen, iOS's own audio
    /// started over, or the engine stopped itself as its input changed (a
    /// headset). The word is only passed on here, for the main actor's next
    /// turn: the engine's notice waits for its block, on the queue that
    /// stopping the engine waits for.
    private func watchForCut(engine: AVAudioEngine, attempt: Int) -> [any NSObjectProtocol] {
        let center = NotificationCenter.default
        let cut: @MainActor () -> Void = { [weak self] in self?.wasCut(attempt) }
        // Still running, it hears on: a notice from before it started.
        let changed: @MainActor () -> Void = { [weak engine] in if engine?.isRunning == false { cut() } }
        return [
            center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { notice in
                let type = notice.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                if type == AVAudioSession.InterruptionType.began.rawValue { Task { @MainActor in cut() } }
            },
            center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil) { _ in
                Task { @MainActor in cut() }
            },
            center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { _ in
                Task { @MainActor in cut() }
            },
            center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { _ in
                Task { @MainActor in changed() }
            },
        ]
    }

    /// The mic of `attempt` was cut, or its dictation ended by itself: the
    /// screen is told, once. A mic that's off, being stopped or not on yet
    /// changes nothing.
    private func wasCut(_ attempt: Int) {
        guard self.attempt == attempt, state == .listening, let onCut else { return }
        self.onCut = nil
        onCut()
    }

    private enum VoiceError: Error { case unsupportedLocale, noFormat, inBackground, stopped }

    /// Turns the mic on for `attempt` and returns what turns it off. If any
    /// step fails, what was already set up is let go before the error is
    /// thrown; a stop meanwhile (`attempt` moved on) ends it the same way,
    /// before the audio session is touched.
    @available(iOS 26.0, *)
    private func startAnalyzer(locale: Locale, attempt: Int) async throws -> () async -> Void {
        func stillWanted() throws {
            guard self.attempt == attempt else { throw VoiceError.stopped }
        }
        // English only for an English app: Vietnamese heard by the English
        // model is nonsense, and the keyboard's own mic does better.
        var match = await DictationTranscriber.supportedLocale(equivalentTo: locale)
        if match == nil, locale.language.languageCode == .english {
            match = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en-US"))
        }
        // Another language without dictation in the device's region
        // ("ja-US", 2026-12-15): its home region ("ja-JP"), never English.
        if match == nil, locale.language.languageCode != .english,
           let home = Self.homeLocale(of: locale), home.region != locale.region {
            match = await DictationTranscriber.supportedLocale(equivalentTo: home)
        }
        guard let supported = match else { throw VoiceError.unsupportedLocale }
        try stillWanted()
        let transcriber = DictationTranscriber(locale: supported, preset: .progressiveShortDictation)
        // The model downloads once per language, on first use.
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await request.downloadAndInstall()
        }
        try stillWanted()
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw VoiceError.noFormat
        }
        try stillWanted()
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        let (inputs, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let session = AVAudioSession.sharedInstance()
        let engine = AVAudioEngine()
        var isActive = false
        var isTapped = false
        var claim = 0
        var watching: [any NSObjectProtocol] = []
        do {
            try await analyzer.start(inputSequence: inputs)
            try stillWanted()
            // The app left meanwhile: the mic never comes on out of sight.
            guard UIApplication.shared.applicationState != .background else { throw VoiceError.inBackground }
            // The session is the mic's from here: a name said while the
            // model downloaded stops, and its late "done" never switches
            // the session off.
            NameSpeaker.shared.stop()
            claim = AudioSessionGate.claim(.mic)
            watching = watchForCut(engine: engine, attempt: attempt)
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            isActive = true
            let node = engine.inputNode
            let micFormat = node.outputFormat(forBus: 0)
            // No usable mic input (0 Hz or no channels): `installTap` would
            // crash and the tap divides by the rate. Fail here instead, and
            // the catch below lets go of the analyzer and audio session.
            guard micFormat.sampleRate > 0, micFormat.channelCount > 0 else { throw VoiceError.noFormat }
            node.installTap(onBus: 0, bufferSize: 4_096, format: micFormat,
                            block: Self.tap(from: micFormat, to: format, into: continuation))
            isTapped = true
            engine.prepare()
            try engine.start()
        } catch {
            // The mic busy in a call, a route change: let go of all of it,
            // so the analyzer stops and other apps' audio isn't left ducked.
            watching.forEach(NotificationCenter.default.removeObserver)
            engine.stop()
            if isTapped { engine.inputNode.removeTap(onBus: 0) }
            continuation.finish()
            await analyzer.cancelAndFinishNow()
            // Also once the mic has claimed the session but couldn't turn
            // it on (review fix 2026-12-16): a name may have left it on,
            // ducking music, and after the claim that name never switches
            // it off.
            if isActive || claim != 0 { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
            _ = AudioSessionGate.release(claim)
            throw error
        }

        liveAttempt = attempt
        finished = ""
        resultsTask = Task { [weak self] in
            do {
                for try await result in transcriber.results {
                    guard let self, self.liveAttempt == attempt else { continue }
                    let text = String(result.text.characters)
                    if result.isFinal {
                        self.finished = [self.finished, text].filter { !$0.isEmpty }.joined(separator: " ")
                        self.transcript = self.finished
                    } else {
                        self.transcript = [self.finished, text].filter { !$0.isEmpty }.joined(separator: " ")
                    }
                }
            } catch {}
            // Over by itself, not by a stop: nothing more is heard.
            self?.wasCut(attempt)
        }
        let node = engine.inputNode
        let micClaim = claim
        let watchers = watching
        return {
            watchers.forEach(NotificationCenter.default.removeObserver)
            engine.stop()
            node.removeTap(onBus: 0)
            continuation.finish()
            do {
                try await analyzer.finalizeAndFinishThroughEndOfInput()
            } catch {
                await analyzer.cancelAndFinishNow()
            }
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            _ = AudioSessionGate.release(micClaim)
        }
    }

    /// The microphone tap, off the main actor: converts each buffer to the
    /// model's format and hands it on.
    @available(iOS 26.0, *)
    private nonisolated static func tap(from source: AVAudioFormat, to target: AVAudioFormat,
                                        into continuation: AsyncStream<AnalyzerInput>.Continuation) -> AVAudioNodeTapBlock {
        let converter = AVAudioConverter(from: source, to: target)
        return { buffer, _ in
            guard let converter else { return }
            let ratio = target.sampleRate / source.sampleRate
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 16
            guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return }
            var consumed = false
            var error: NSError?
            converter.convert(to: output, error: &error) { _, status in
                if consumed {
                    status.pointee = .noDataNow
                    return nil
                }
                consumed = true
                status.pointee = .haveData
                return buffer
            }
            if error == nil, output.frameLength > 0 {
                continuation.yield(AnalyzerInput(buffer: output))
            }
        }
    }
}
