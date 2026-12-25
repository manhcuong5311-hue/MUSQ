//
//  TodayMascot.swift
//  GymWorkout
//
//  The mascot on Today's line (2026-12-24, the owner's pick: the action
//  line): he stands beside the next thing to do and does it — eats at a
//  meal, curls before a workout, drinks, runs for the steps still to go,
//  stretches after a night — and cheers when the whole day is done. Until
//  then he stood beside Ask MUSQ (2026-12-01); his habits came with him:
//  - When the app opens (launched, or back after a minute away) he does his
//    move once and holds it, breathing; on a member's first day he waves
//    first. Every 30 to 60 s by day he does it once more. Not under Reduce
//    Motion.
//  - When the next thing changes he walks over to it with the line's own
//    motion and takes up the new one.
//  - Left alone he dozes off: a minute with Today on screen and nothing
//    done there, and he yawns into his sleep pose, palms together against
//    his cheek, and holds it, a "z Z" rising over his head, until the
//    member does something: scrolls Today, comes back to it, opens or
//    closes a sheet, logs something or taps him. A tap or a scroll wakes
//    him with a start.
//  - From 22:00 to 04:00 he is already asleep when Today opens. Only a tap
//    on him (or something logged) wakes him then, and ten seconds later he
//    dozes off again.
//  - A tap pokes him: tickled, shy, startled, waving them off, in turn; four
//    quick taps and he stomps, eight and he falls over and gets back up.
//  - The day's moments play when Today is on screen (`MascotDirector`): he
//    drinks with their water, eats with their meal, stretches when last
//    night is logged, celebrates a finished workout and claps at the step
//    goal (once a day).
//  One view for as long as Today is up, whatever row he stands beside, so a
//  move started at one row is finished at the next.
//  Decorative for VoiceOver: everything he reacts to is said elsewhere.
//

import SwiftUI

struct TodayMascot: View {
    /// What he's at.
    enum Role: Hashable {
        case eat, eatMore, lift, drink, run, wakeUp, stretch, cheerOn, celebrate

        fileprivate var move: MascotMove {
            switch self {
            case .eat: return .eatA
            case .eatMore: return .eatB
            case .lift: return .curl
            case .drink: return .drink
            case .run: return .run
            case .wakeUp: return .stretchA
            case .stretch: return .stretchB
            case .cheerOn: return .thumbsUp
            case .celebrate: return .celebrate
            }
        }

        /// The frame he holds once he has done it.
        fileprivate var pose: Int {
            switch self {
            case .eat, .eatMore, .lift, .cheerOn: return 6
            case .drink: return 5
            case .run: return 3
            case .wakeUp, .stretch: return 9
            case .celebrate: return 2
            }
        }

        /// His move played through, then on to the pose he holds.
        fileprivate func performance() -> MascotPerformance {
            MascotPerformance(move: move, fps: self == .celebrate ? 11 : 9,
                              sequence: Array(0..<move.frameCount) + Array(0...pose))
        }
    }

    var role: Role
    /// How tall he stands.
    var standHeight: CGFloat
    /// Today's steps have reached their goal: he claps, once a day.
    var stepsReached: Bool
    /// The member's first day: he waves as the app opens.
    var isFirstDay = false
    /// Counts the times the member scrolled the page.
    var scrolls = 0

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The root's scan and log sheets, My meals and the paywall cover Today too.
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?

    @State private var director = MascotDirector.shared
    @State private var isShown = false
    /// Scrolled into view: false until the scroll view says so (as the
    /// line's in `TodayPage`), or he'd never doze off after a tab change.
    @State private var isInView = false
    /// What he's playing now; nil: holding his pose, or asleep.
    @State private var playing: MascotPerformance?
    /// Holding his sleep pose until something wakes him.
    @State private var asleep = false
    /// When the member last did something on Today. A plain object, so
    /// marking it redraws nothing.
    @State private var activity = MascotActivityClock()
    @State private var taps: [Date] = []
    @State private var tapTurn = 0
    @State private var hapticTick = 0
    /// Today just came into view; taken by the next `resume()`.
    @State private var justAppeared = false

    private static let reactions: [MascotMove] = [.tickled, .shy, .startled, .pushAway]
    /// The sleep pose: the last frame of "Buồn ngủ", palms together against his cheek.
    private static let sleepFrame = MascotMove.sleepy.frameCount - 1
    /// At night, how long after he was woken he dozes off again.
    private static let dozeAfterAtNight: TimeInterval = 10
    /// The app was just opened (launched, or back after a while away): the
    /// next time he's on screen he does his move. Once per opening, for the app.
    private static var opened = true
    /// When the app last went to the background.
    private static var wentAway: Date?

    private var canPlay: Bool {
        scenePhase == .active && isShown && isInView && !todaySheetUp
            && primaryAction?.request == nil && primaryAction?.showsMyMeals != true && paywall?.reason == nil
    }

    /// His place on the line: an arm or a dumbbell may reach out of it.
    static func width(standHeight: CGFloat) -> CGFloat { (standHeight * 0.6).rounded() }

    var body: some View {
        Group {
            if let playing {
                MascotPlayer(performance: playing, standHeight: standHeight, isPaused: !canPlay)
            } else if asleep {
                sleeping
            } else {
                idle
            }
        }
        .frame(width: Self.width(standHeight: standHeight), height: standHeight * 1.06, alignment: .bottom)
        .background(alignment: .bottom) { shadow }
        .contentShape(Rectangle())
        .onTapGesture(perform: poke)
        .sensoryFeedback(.impact(weight: .light), trigger: hapticTick)
        .accessibilityHidden(true)
        .onScrollVisibilityChange(threshold: 0.4) { isInView = $0 }
        .onAppear { isShown = true; justAppeared = true }
        .onDisappear { isShown = false }
        .onChange(of: scrolls) { scrolled() }
        .onChange(of: role) { settle() }
        .onChange(of: director.pending) { playPending() }
        .onChange(of: canPlay) { if canPlay { resume() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { Self.wentAway = Date() }
        }
        // While he's on screen: time to doze off?
        .task(id: canPlay) { await watchIdle() }
        .onChange(of: stepsReached, initial: true) { _, reached in
            if reached, Self.claimToday("mascot.moment.steps") { director.post(.stepGoal) }
        }
    }

    /// A soft one under his feet, so he stands on the card.
    private var shadow: some View {
        Ellipse()
            .fill(RadialGradient(colors: [.black.opacity(0.16), .black.opacity(0)], center: .center,
                                 startRadius: 0, endRadius: standHeight * 0.27))
            .frame(width: standHeight * 0.54, height: standHeight * 0.09)
            .offset(y: standHeight * 0.036)
    }

    /// His pose held, breathing.
    @ViewBuilder
    private var idle: some View {
        if reduceMotion {
            MascotSprite(move: role.move, frame: role.pose, standHeight: standHeight)
        } else {
            TimelineView(.animation(minimumInterval: 1 / 12, paused: !canPlay)) { context in
                let breath = sin(context.date.timeIntervalSinceReferenceDate * 2.4)
                MascotSprite(move: role.move, frame: role.pose, standHeight: standHeight)
                    .scaleEffect(x: 1 - 0.003 * breath, y: 1 + 0.008 * breath, anchor: .bottom)
            }
        }
    }

    /// His sleep pose held, breathing slowly, a "z Z" rising over his head.
    private var sleeping: some View {
        let size = MascotFrames.size(.sleepy, standHeight: standHeight)
        return Group {
            if reduceMotion {
                MascotSprite(move: .sleepy, frame: Self.sleepFrame, standHeight: standHeight)
            } else {
                TimelineView(.animation(minimumInterval: 1 / 12, paused: !canPlay)) { context in
                    let breath = sin(context.date.timeIntervalSinceReferenceDate * 1.6)
                    MascotSprite(move: .sleepy, frame: Self.sleepFrame, standHeight: standHeight)
                        .scaleEffect(x: 1, y: 1 + 0.008 * breath, anchor: .bottom)
                }
            }
        }
        // From beside his head, which leans right on his palms, up to the
        // top of it: the row above stays clear. They start at the corner of
        // a fixed box, so their changing size doesn't move where.
        .overlay(alignment: .bottom) {
            SleepingZs(paused: !canPlay, scale: standHeight / 105)
                .frame(width: 20, height: 20, alignment: .bottomLeading)
                .offset(x: 10 + standHeight * 0.25, y: -size.height * 0.74)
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
            try? await Task.sleep(for: .seconds(duration + 0.1))
            if playing?.id == id {
                playing = nil
                done?()
                playPending()
            }
        }
    }

    /// The next thing to do changed: he takes it up, once what he's playing
    /// (their meal, their glass) is over; that ends on the new pose by itself.
    private func settle() {
        guard playing == nil, !asleep, canPlay, !reduceMotion else { return }
        play(role.performance())
    }

    /// The newest of the day's moments, while it's fresh: it wakes him.
    private func playPending() {
        guard canPlay, playing == nil || playing?.move == role.move, let next = director.take() else { return }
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
        taps = taps.filter { now.timeIntervalSince($0) < 2.5 } + [now]
        if taps.count >= 8 {
            taps = []
            play(MascotPerformance(move: .fallGetUp, fps: 11))
        } else if taps.count >= 4 {
            if playing?.move != .stomp { play(MascotPerformance(move: .stomp, fps: 11)) }
        } else if playing.map({ $0.move == role.move || Self.reactions.contains($0.move) }) ?? true {
            tapTurn += 1
            play(MascotPerformance(move: Self.reactions[tapTurn % Self.reactions.count], fps: 11))
        }
    }

    // MARK: - Opening, sleep

    /// Today is in front: just shown, a sheet closed, the app came back.
    /// The day's moment if one is waiting; at night he's asleep when Today
    /// opens or comes into view; by day he does his move when the app was
    /// just opened, and a dozing mascot wakes (the member is at work).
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
        if director.pending != nil {
            playPending()
        } else if night {
            if opened || appeared, playing == nil { asleep = true }
        } else if opened {
            guard !reduceMotion else { return }
            if isFirstDay {
                play(MascotPerformance(move: .wave, fps: 9)) { settle() }
            } else {
                play(role.performance())
            }
        } else if asleep || playing?.move == .sleepy {
            wake()
        }
    }

    /// The member scrolled Today. By day that wakes him, even mid-yawn; at
    /// night only a tap does.
    private func scrolled() {
        guard !Self.isNight(Date()) else { return }
        activity.mark()
        if canPlay, asleep || playing?.move == .sleepy { wake() }
    }

    /// Once a second while he's on screen: left alone long enough, he
    /// dozes off; otherwise, by day, now and then he does his move once
    /// more (which doesn't count as the member doing something). Restarted
    /// by `.task(id:)` whenever `canPlay` changes.
    private func watchIdle() async {
        guard canPlay else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            guard !Self.isStill, !asleep, playing == nil, director.pending == nil else { continue }
            let now = Date()
            let night = Self.isNight(now)
            if now.timeIntervalSince(activity.last) >= (night ? Self.dozeAfterAtNight : Self.dozeAfter) {
                fallAsleep()
            } else if !night, !reduceMotion, now >= activity.nextFidget {
                activity.nextFidget = now.addingTimeInterval(Self.fidgetGap())
                play(role.performance())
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

    /// Woken with a start; then he's back at it, and the doze clock runs again.
    private func wake() {
        activity.mark()
        play(MascotPerformance(move: .startled, fps: 11))
    }

    // MARK: - Helpers

    /// `-mascot.still YES` (a launch argument): he neither dozes nor moves
    /// on his own, for the store's pictures.
    private static var isStill: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "mascot.still")
        #else
        return false
        #endif
    }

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
        if isStill { return false }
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
/// moves on his own. A plain class, not observed: marking it redraws nothing.
private final class MascotActivityClock {
    private(set) var last = Date()
    /// When he next does his move once more.
    var nextFidget = Date()

    func mark() { last = Date() }
}

/// "Z Z z" floating up from a sleeping mascot's head (owner, 2026-12-01):
/// each Z starts small beside his head and grows as it rises, swaying a
/// little as it drifts up and right, then fades; a new one about every
/// second, so three are in the air at once, the smallest lowest. Its
/// bottom-left corner is where they start. Reduce Motion: a faint, still
/// "z Z".
private struct SleepingZs: View {
    var paused: Bool
    /// Bigger with him.
    var scale: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds one Z takes from his head to gone.
    private static let cycle = 3.0
    private static let inTheAir = 3
    /// How far a Z rises and drifts at the size it was drawn for, in points.
    private static let rise: CGFloat = 23
    private static let drift: CGFloat = 5

    var body: some View {
        if reduceMotion {
            Text(verbatim: "z Z")
                .font(.system(size: 9 * scale, weight: .heavy, design: .rounded))
                .foregroundStyle(DS.silver.opacity(0.45))
        } else {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: paused)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                ZStack(alignment: .bottomLeading) {
                    ForEach(0..<Self.inTheAir, id: \.self) { index in
                        let phase = (t / Self.cycle + Double(index) / Double(Self.inTheAir))
                            .truncatingRemainder(dividingBy: 1)
                        Text(verbatim: "Z")
                            .font(.system(size: (7 + 5 * phase) * scale, weight: .heavy, design: .rounded))
                            .foregroundStyle(DS.silver.opacity(0.85 * Self.fade(phase)))
                            .rotationEffect(.degrees(-10 + 12 * sin(phase * .pi * 3)))
                            .offset(x: (Self.drift * phase + 1.2 * sin(phase * .pi * 4)) * scale, y: -Self.rise * phase * scale)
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
