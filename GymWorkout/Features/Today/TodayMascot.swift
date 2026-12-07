//
//  TodayMascot.swift
//  GymWorkout
//
//  The mascot beside Ask MUSQ on Today (owner-approved plan, 2026-12-01):
//  - When the app opens (launched, or back after a minute away) he bows;
//    at night he's asleep instead. The very first time, he points at Ask
//    MUSQ beside him for about ten seconds, then flexes (owner, 2026-12-01);
//    that plays once, and counts as seen once 3 s of it has been on screen.
//  - Idle he stands and breathes, and every 30 to 60 s by day he makes a
//    small move of his own: a flex, a think or a bow (owner-agreed,
//    2026-12-01). Not under Reduce Motion.
//  - Left alone he dozes off (owner, 2026-12-01): a minute with Today on
//    screen and nothing done there, and he yawns into his sleep pose, palms
//    together against his cheek (the last frame of "Buồn ngủ"), and holds
//    it, breathing, a "z Z" rising over his head, until the member does
//    something: scrolls Today, comes back to it, opens or closes a sheet,
//    logs something or taps him. A tap or a scroll wakes him with a start.
//  - From 22:00 to 04:00 he is already asleep when Today opens. Only a tap
//    on him (or something logged) wakes him then, and ten seconds later he
//    dozes off again.
//  - A tap pokes him: tickled, shy, startled, waving them off, in turn; four
//    quick taps and he stomps, eight and he falls over and gets back up.
//  - The day's moments play when Today is on screen (`MascotDirector`): he
//    drinks with their water, eats with their meal, yawns and stretches
//    when last night is logged, celebrates a finished workout, blushes when
//    all three of Train · Eat · Sleep are green and claps at the step goal
//    (each of those two once a day).
//  Decorative for VoiceOver: everything he reacts to is said elsewhere.
//

import SwiftUI

struct TodayMascot: View {
    var metrics: TodayMetrics
    /// Train, Eat and Sleep all in the green band (65+).
    var ringsGreen: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The root's scan and log sheets, My meals and the paywall cover Today too.
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?

    @State private var director = MascotDirector.shared
    @State private var isShown = false
    /// What he's playing now; nil: standing, or asleep.
    @State private var playing: MascotPerformance?
    /// Holding his sleep pose until something wakes him.
    @State private var asleep = false
    /// When the member last did something on Today. A plain object, so a
    /// scroll, which marks it on every frame, redraws nothing.
    @State private var activity = MascotActivityClock()
    @State private var taps: [Date] = []
    @State private var tapTurn = 0
    @State private var hapticTick = 0
    /// Today just came into view; taken by the next `resume()`.
    @State private var justAppeared = false
    /// When the first-launch point at Ask MUSQ started playing.
    @State private var introStartedAt: Date?

    static let standHeight: CGFloat = 56
    private static let reactions: [MascotMove] = [.tickled, .shy, .startled, .pushAway]
    /// His small moves of his own while awake: a flex, a think, a bow.
    private static let fidgets: [MascotMove] = [.flex, .thinkAlt, .stand]
    /// The sleep pose: the last frame of "Buồn ngủ", palms together against his cheek.
    private static let sleepFrame = MascotMove.sleepy.frameCount - 1
    /// At night, how long after he was woken he dozes off again.
    private static let dozeAfterAtNight: TimeInterval = 10
    /// The app was just opened (launched, or back after a while away): the
    /// next time he's on screen he greets them. Once per opening, for the app.
    private static var opened = true
    /// When the app last went to the background.
    private static var wentAway: Date?
    /// Set once the first-launch point at Ask MUSQ has been seen.
    private static let introKey = "mascot.intro.askMUSQ"
    /// About ten seconds at 10 fps: the arm comes up (0-6), points with a
    /// little jab now and then (6, 5, 4, 5), and comes down (7-11).
    private static let introPointing: [Int] = Array(0...6)
        + Array(repeating: [6, 6, 6, 6, 6, 5, 4, 5], count: 11).flatMap { $0 }
        + Array(7...11)

    private var canPlay: Bool {
        scenePhase == .active && isShown && !todaySheetUp
            && primaryAction?.request == nil && primaryAction?.showsMyMeals != true && paywall?.reason == nil
    }

    var body: some View {
        Group {
            if let playing {
                MascotPlayer(performance: playing, standHeight: Self.standHeight)
            } else if asleep {
                sleeping
            } else {
                idle
            }
        }
        // As tall as the Ask bar; a jump, a stretch or his sleep pose rises above it.
        .frame(width: 46, height: 48, alignment: .bottom)
        .contentShape(Rectangle())
        .onTapGesture(perform: poke)
        .sensoryFeedback(.impact(weight: .light), trigger: hapticTick)
        .accessibilityHidden(true)
        // Today scrolled under the member's thumb moves him on screen.
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { _ in scrolled() }
        .onAppear { isShown = true; justAppeared = true }
        .onDisappear { isShown = false }
        .onChange(of: director.pending) { playPending() }
        .onChange(of: canPlay) { if canPlay { resume() } else { covered() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { Self.wentAway = Date() }
        }
        // While he's on screen: time to doze off?
        .task(id: canPlay) { await watchIdle() }
        .onChange(of: metrics.stepsReached, initial: true) { _, reached in
            if reached, Self.claimToday("mascot.moment.steps") { director.post(.stepGoal) }
        }
        .onChange(of: ringsGreen, initial: true) { _, green in
            if green, Self.claimToday("mascot.moment.rings") { director.post(.ringsGreen) }
        }
    }

    /// Standing and breathing.
    @ViewBuilder
    private var idle: some View {
        if reduceMotion {
            MascotSprite(move: .stand, standHeight: Self.standHeight)
        } else {
            TimelineView(.animation(minimumInterval: 1 / 12, paused: !canPlay)) { context in
                let breath = sin(context.date.timeIntervalSinceReferenceDate * 2.4)
                MascotSprite(move: .stand, standHeight: Self.standHeight)
                    .scaleEffect(x: 1 - 0.004 * breath, y: 1 + 0.012 * breath, anchor: .bottom)
            }
        }
    }

    /// His sleep pose held, breathing slowly, a "z Z" rising over his head.
    private var sleeping: some View {
        let size = MascotFrames.size(.sleepy, standHeight: Self.standHeight)
        return Group {
            if reduceMotion {
                MascotSprite(move: .sleepy, frame: Self.sleepFrame, standHeight: Self.standHeight)
            } else {
                TimelineView(.animation(minimumInterval: 1 / 12, paused: !canPlay)) { context in
                    let breath = sin(context.date.timeIntervalSinceReferenceDate * 1.6)
                    MascotSprite(move: .sleepy, frame: Self.sleepFrame, standHeight: Self.standHeight)
                        .scaleEffect(x: 1, y: 1 + 0.012 * breath, anchor: .bottom)
                }
            }
        }
        // From the top right of his head, which leans right on his palms:
        // the Z's start at the corner of a fixed box, so their changing
        // size doesn't move where they start.
        .overlay(alignment: .bottom) {
            SleepingZs(paused: !canPlay)
                .frame(width: 20, height: 20, alignment: .bottomLeading)
                .offset(x: 10 + size.width * 0.27, y: -size.height * 0.92)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Playing

    private func play(_ performance: MascotPerformance, then done: (() -> Void)? = nil) {
        asleep = false
        playing = performance
        guard let duration = performance.duration else { return }
        let id = performance.id
        Task {
            try? await Task.sleep(for: .seconds(duration + 0.25))
            if playing?.id == id {
                playing = nil
                done?()
                playPending()
            }
        }
    }

    /// The newest of the day's moments, while it's fresh: it wakes him.
    private func playPending() {
        guard canPlay, playing == nil, let next = director.take() else { return }
        activity.mark()
        play(next)
    }

    /// A tap: wakes him if he's asleep or nodding off; otherwise the next
    /// reaction, a stomp after four quick taps, a fall after eight.
    private func poke() {
        let now = Date()
        hapticTick += 1
        activity.mark()
        if asleep || playing?.move == .sleepy {
            taps = []
            wake()
            return
        }
        // Poked during the point at Ask MUSQ: they've seen him.
        if playing?.move == .pointSide {
            Self.markIntroSeen()
            introStartedAt = nil
        }
        taps = taps.filter { now.timeIntervalSince($0) < 2.5 } + [now]
        if taps.count >= 8 {
            taps = []
            play(MascotPerformance(move: .fallGetUp, fps: 11))
        } else if taps.count >= 4 {
            if playing?.move != .stomp { play(MascotPerformance(move: .stomp, fps: 11)) }
        } else if playing == nil || playing?.move == .pointSide
                    || Self.reactions.contains(playing!.move) || Self.fidgets.contains(playing!.move) {
            tapTurn += 1
            play(MascotPerformance(move: Self.reactions[tapTurn % Self.reactions.count], fps: 11))
        }
    }

    // MARK: - Opening, sleep

    /// Today is in front: just shown, a sheet closed, the app came back.
    /// The first time ever he points at Ask MUSQ; else the day's moment if
    /// one is waiting; at night he's asleep when Today opens or comes into
    /// view; by day he bows when the app was just opened, and a dozing
    /// mascot wakes (the member is at work).
    private func resume() {
        let now = Date()
        let night = Self.isNight(now)
        let appeared = justAppeared
        justAppeared = false
        // Back after a while away counts as opening the app again.
        if let away = Self.wentAway {
            Self.wentAway = nil
            if now.timeIntervalSince(away) >= Self.awayForGreeting { Self.opened = true }
        }
        let opened = Self.opened
        Self.opened = false
        if !night { activity.mark() }
        if opened || appeared { activity.nextFidget = now.addingTimeInterval(Self.fidgetGap()) }
        if Self.introPending {
            startIntro()
        } else if director.pending != nil {
            playPending()
        } else if night {
            if opened || appeared, playing == nil { asleep = true }
        } else if opened {
            greet()
        } else if asleep || playing?.move == .sleepy {
            wake()
        }
    }

    /// Something covers Today. The point at Ask MUSQ stops; seen for 3 s it
    /// counts, otherwise it plays again next time.
    private func covered() {
        guard playing?.move == .pointSide else { return }
        if let started = introStartedAt, Date().timeIntervalSince(started) >= 3 { Self.markIntroSeen() }
        introStartedAt = nil
        playing = nil
    }

    /// The app was just opened: a bow.
    private func greet() {
        play(MascotPerformance(move: .stand, fps: 10))
    }

    /// The first time ever: he points at Ask MUSQ beside him for about ten
    /// seconds, then flexes.
    private func startIntro() {
        introStartedAt = Date()
        play(MascotPerformance(move: .pointSide, fps: 10, sequence: Self.introPointing)) {
            Self.markIntroSeen()
            introStartedAt = nil
            play(MascotPerformance(move: .flex, fps: 10))
        }
    }

    /// He moved on screen: the member scrolled Today. By day that wakes
    /// him, even mid-yawn; at night only a tap does.
    private func scrolled() {
        guard !Self.isNight(Date()) else { return }
        activity.mark()
        if canPlay, asleep || playing?.move == .sleepy { wake() }
    }

    /// Once a second while he's on screen: left alone long enough, he
    /// dozes off; otherwise, by day, now and then a small move of his own
    /// (which doesn't count as the member doing something). Restarted by
    /// `.task(id:)` whenever `canPlay` changes.
    private func watchIdle() async {
        guard canPlay else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            guard !asleep, playing == nil, director.pending == nil else { continue }
            let now = Date()
            let night = Self.isNight(now)
            if now.timeIntervalSince(activity.last) >= (night ? Self.dozeAfterAtNight : Self.dozeAfter) {
                fallAsleep()
            } else if !night, !reduceMotion, now >= activity.nextFidget {
                activity.nextFidget = now.addingTimeInterval(Self.fidgetGap())
                play(MascotPerformance(move: Self.fidgets.randomElement() ?? .stand, fps: 10))
            }
        }
    }

    /// He yawns, rubs his eyes and settles his cheek on his palms.
    private func fallAsleep() {
        if reduceMotion {
            asleep = true
            return
        }
        play(MascotPerformance(move: .sleepy, fps: 8)) { asleep = true }
    }

    /// Woken with a start; then he stands, and the doze clock runs again.
    private func wake() {
        activity.mark()
        play(MascotPerformance(move: .startled, fps: 11))
    }

    // MARK: - Helpers

    /// How long Today sits untouched by day before he dozes off.
    private static var dozeAfter: TimeInterval {
        #if DEBUG
        // `-mascot.doze 6` (a launch argument): after 6 s, for testing.
        let seconds = UserDefaults.standard.double(forKey: "mascot.doze")
        if seconds > 0 { return seconds }
        #endif
        return 60
    }

    /// How long the app must have been away for coming back to count as
    /// opening it.
    private static var awayForGreeting: TimeInterval {
        #if DEBUG
        // `-mascot.away 2` (a launch argument): after 2 s away, for testing.
        let seconds = UserDefaults.standard.double(forKey: "mascot.away")
        if seconds > 0 { return seconds }
        #endif
        return 60
    }

    private static var introPending: Bool { !UserDefaults.standard.bool(forKey: introKey) }

    private static func markIntroSeen() {
        UserDefaults.standard.set(true, forKey: introKey)
    }

    /// 30 to 60 s between his small moves.
    private static func fidgetGap() -> TimeInterval {
        #if DEBUG
        // `-mascot.fidget 5` (a launch argument): every 5 s, for testing.
        let seconds = UserDefaults.standard.double(forKey: "mascot.fidget")
        if seconds > 0 { return seconds }
        #endif
        return .random(in: 30...60)
    }

    static func isNight(_ date: Date) -> Bool {
        #if DEBUG
        // `-mascot.night YES` (a launch argument): any hour is night, for testing.
        if UserDefaults.standard.bool(forKey: "mascot.night") { return true }
        #endif
        let hour = Calendar.current.component(.hour, from: date)
        return hour >= 22 || hour < 4
    }

    /// True the first time `key` is asked for today; remembered after.
    private static func claimToday(_ key: String) -> Bool {
        let day = Calendar.current.startOfDay(for: Date()).timeIntervalSinceReferenceDate
        guard UserDefaults.standard.double(forKey: key) != day else { return false }
        UserDefaults.standard.set(day, forKey: key)
        return true
    }
}

/// When the member last did something on Today, and when the mascot next
/// moves on his own. A plain class, not observed: marking it on every frame
/// of a scroll redraws nothing.
private final class MascotActivityClock {
    private(set) var last = Date()
    /// When he next makes a small move of his own.
    var nextFidget = Date()

    func mark() { last = Date() }
}

/// "Z Z z" floating up from a sleeping mascot's head (owner, 2026-12-01):
/// each Z starts small at the top of his head and grows as it rises, swaying
/// a little as it drifts up and right, then fades; a new one about every
/// second, so three are in the air at once, the smallest lowest. Its
/// bottom-left corner is where they start. Reduce Motion: a faint, still
/// "z Z".
private struct SleepingZs: View {
    var paused: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds one Z takes from his head to gone.
    private static let cycle = 3.0
    private static let inTheAir = 3
    /// How far a Z rises, in points.
    private static let rise: CGFloat = 28

    var body: some View {
        if reduceMotion {
            Text(verbatim: "z Z")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(DS.silver.opacity(0.45))
        } else {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: paused)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                ZStack(alignment: .bottomLeading) {
                    ForEach(0..<Self.inTheAir, id: \.self) { index in
                        let phase = (t / Self.cycle + Double(index) / Double(Self.inTheAir))
                            .truncatingRemainder(dividingBy: 1)
                        Text(verbatim: "Z")
                            .font(.system(size: 9 + 7 * phase, weight: .heavy, design: .rounded))
                            .foregroundStyle(DS.silver.opacity(0.85 * Self.fade(phase)))
                            .rotationEffect(.degrees(-10 + 12 * sin(phase * .pi * 3)))
                            .offset(x: 4 * phase + 2.5 * sin(phase * .pi * 4), y: -Self.rise * phase)
                    }
                }
            }
        }
    }

    /// In over the first 15% of its rise, out over the last 30%.
    private static func fade(_ phase: Double) -> Double {
        min(1, phase / 0.15) * min(1, (1 - phase) / 0.3)
    }
}
