//
//  MotionKit.swift
//  GymWorkout
//
//  The app's motion pieces (owner-approved 2026-11-29, "Làm cả 6 luôn").
//  MUSQ moves calmly: one main motion on a screen, 0.3 to 0.8 s, colour
//  that means something, every motion off with Reduce Motion, VoiceOver
//  given the final words and state at once, and nothing moving off screen
//  or while the app is in the background.
//
//  - Zoom pages (`zoomScope`, `ZoomButton`, `zoomDestination`): a page
//    opens out of the tile or card that was tapped and shrinks back into it
//    on Back and on the swipes (iOS 18's zoom navigation transition). Each
//    navigation stack's root owns one namespace and hands it to the stack's
//    pages through the environment. A page zooms only when a tap on its
//    tile pushed it (the tile's `ZoomButton` notes the tap in its own
//    action, so no gesture is added) and the tile is on screen (at least
//    half of it in its scroll view, on the page on top), so a page opened
//    any other way (a sheet's button, another row that opens the same
//    page, a launch argument) slides in as it always did; with Reduce
//    Motion every page does.
//  - Arrivals and counts (`arrives`, `CountUpText`): new rows slide up a
//    few points and fade in one after another, 0.12 s apart; a number
//    counts through every value on its way to its new one.
//  - The typing placeholder (`TypingPlaceholder`): example phrases typed
//    out and deleted in turn in an empty field.
//  - Success moments (`successPop`, `DrawnCheck`, `SuccessMoments`,
//    `ConfettiBurst`, `confettiHost`): a gentle pop, a check drawn along its
//    stroke, each moment remembered in a small UserDefaults key so it plays
//    once a day or once per event, and a light burst of confetti for a new
//    record.
//  - `-motion.demo confetti|stamp|water|meals3|workout` (DEBUG): that moment
//    plays once after launch, for screenshots on a simulator nobody taps
//    (`MotionDemo`).
//

import SwiftUI

// MARK: - Zoom pages

/// One navigation stack's zoom (`zoomScope`): the namespace its tiles and
/// pages share, and which tiles are on screen now. Nonisolated, so the
/// environment can compare it anywhere (the sources by identity).
nonisolated struct ZoomScope: Equatable {
    let namespace: Namespace.ID
    let sources: ZoomSources

    static func == (a: ZoomScope, b: ZoomScope) -> Bool {
        a.namespace == b.namespace && a.sources === b.sources
    }
}

/// The zoom tiles on screen now, by id: on the page on top, and at least
/// half in their scroll view; and the tile last tapped. A plain object,
/// read only as a page is pushed and never observed, so a tile scrolling
/// past redraws nothing.
final class ZoomSources {
    /// Each id's tiles on screen, by the token of the tile's modifier (two
    /// tiles may share an id).
    private var onScreen: [AnyHashable: Set<UUID>] = [:]
    /// The tile last tapped and when (`ZoomButton`).
    private var tapped: (id: AnyHashable, at: Date)?

    func set(_ id: AnyHashable, token: UUID, onScreen shown: Bool) {
        if shown {
            onScreen[id, default: []].insert(token)
        } else if var tokens = onScreen[id] {
            tokens.remove(token)
            onScreen[id] = tokens.isEmpty ? nil : tokens
        }
    }

    func isOnScreen(_ id: AnyHashable) -> Bool {
        onScreen[id] != nil
    }

    /// A tap on `id`'s tile, about to push its page.
    func noteTap(_ id: AnyHashable) {
        tapped = (id, Date())
    }

    /// `id`'s tile was tapped within the last second: the page being pushed
    /// is that tap's.
    func wasJustTapped(_ id: AnyHashable) -> Bool {
        guard let tapped, tapped.id == id else { return false }
        return Date().timeIntervalSince(tapped.at) < 1
    }
}

extension EnvironmentValues {
    /// The zoom of the navigation stack a view is in (`zoomScope`); nil
    /// outside one, where tiles and pages don't zoom.
    @Entry var zoomScope: ZoomScope? = nil
}

extension View {
    /// Gives a navigation stack its zoom: pages pushed in it open out of the
    /// tile that was tapped (`ZoomButton`, `zoomDestination`). Goes on the
    /// `NavigationStack` itself, outside it, so the pushed pages get it too;
    /// `namespace` is the root's own `@Namespace`, one per stack.
    func zoomScope(_ namespace: Namespace.ID) -> some View {
        modifier(ZoomScopeRoot(namespace: namespace))
    }

    /// Marks this view as a tile a page opens out of: the page pushed with
    /// the same `id` (`zoomDestination`) grows out of it, clipped to
    /// `cornerRadius`, and shrinks back into it, when a tap on it pushed the
    /// page. `ZoomButton` puts it on its label and notes the tap; on its
    /// own it only tracks whether the tile is on screen. Does nothing
    /// outside a `zoomScope`.
    func zoomSource(id: some Hashable, cornerRadius: CGFloat) -> some View {
        modifier(ZoomSourceTile(id: AnyHashable(id), cornerRadius: cornerRadius))
    }

    /// Opens this page out of the tile with the same `id` (`ZoomButton`)
    /// when a tap on that tile pushed it and the tile is on screen, and
    /// shrinks it back into the tile on Back and on the swipes. Otherwise,
    /// and with Reduce Motion, the page slides in as usual. Goes on the
    /// page's root, as the navigation destination returns it.
    func zoomDestination(id: some Hashable) -> some View {
        modifier(ZoomDestinationPage(id: AnyHashable(id)))
    }
}

/// A button whose page opens out of it (owner-approved 2026-11-29): its
/// label is the zoom's tile (`zoomSource`, clipped to `cornerRadius`), and
/// its action notes the tap before running, so the page that action pushes
/// with the same `id` zooms out of the label (`zoomDestination`), while the
/// same page opened any other way slides in. A press by VoiceOver or a
/// keyboard counts as a tap. It reads the stack's zoom where it's drawn,
/// inside the stack, so it works from the body of a view that owns the
/// stack too. Styled like any button (`buttonStyle` around it).
struct ZoomButton<Label: View>: View {
    private let id: AnyHashable
    private let cornerRadius: CGFloat
    private let action: () -> Void
    private let label: Label

    @Environment(\.zoomScope) private var scope

    init(id: some Hashable, cornerRadius: CGFloat, action: @escaping () -> Void,
         @ViewBuilder label: () -> Label) {
        self.id = AnyHashable(id)
        self.cornerRadius = cornerRadius
        self.action = action
        self.label = label()
    }

    var body: some View {
        Button {
            scope?.sources.noteTap(id)
            action()
        } label: {
            label.zoomSource(id: id, cornerRadius: cornerRadius)
        }
    }
}

/// The stack's zoom, handed to everything under it.
private struct ZoomScopeRoot: ViewModifier {
    let namespace: Namespace.ID
    @State private var sources = ZoomSources()

    func body(content: Content) -> some View {
        content.environment(\.zoomScope, ZoomScope(namespace: namespace, sources: sources))
    }
}

/// A tile a page zooms out of, which keeps `ZoomSources` told whether it's
/// on screen.
private struct ZoomSourceTile: ViewModifier {
    let id: AnyHashable
    let cornerRadius: CGFloat

    @Environment(\.zoomScope) private var scope
    /// This tile's place in `ZoomSources`, apart from any other with its id.
    @State private var token = UUID()
    /// On the page on top: between its appearing and its disappearing
    /// (a page pushed over it, the tab left).
    @State private var appeared = false
    /// At least half in its scroll view (always, outside one).
    @State private var inView = true

    func body(content: Content) -> some View {
        // Whether there's a scope never changes for a view, so the tile
        // keeps one identity either way.
        if let scope {
            content
                .matchedTransitionSource(id: id, in: scope.namespace) { source in
                    source.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                }
                .onGeometryChange(for: Bool.self) { proxy in
                    guard let visible = proxy.bounds(of: .scrollView) else { return true }
                    let tile = CGRect(origin: .zero, size: proxy.size)
                    let shown = tile.intersection(visible)
                    return !shown.isNull && shown.height >= tile.height * 0.5
                } action: { visible in
                    inView = visible
                    scope.sources.set(id, token: token, onScreen: appeared && visible)
                }
                .onAppear {
                    appeared = true
                    scope.sources.set(id, token: token, onScreen: inView)
                }
                .onDisappear {
                    appeared = false
                    scope.sources.set(id, token: token, onScreen: false)
                }
                .onChange(of: id) { old, new in
                    scope.sources.set(old, token: token, onScreen: false)
                    scope.sources.set(new, token: token, onScreen: appeared && inView)
                }
        } else {
            content
        }
    }
}

/// A page that zooms out of its tile, when it can.
private struct ZoomDestinationPage: ViewModifier {
    let id: AnyHashable

    @Environment(\.zoomScope) private var scope
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Whether the page zooms, decided the first time it's drawn (as it's
    /// pushed, while its tile is still on screen and its tap just noted)
    /// and kept for the page's life: it shrinks back into the same tile,
    /// and nothing that changes later (the tile covered by the page, Reduce
    /// Motion switched in Settings) swaps the page for a new one, which
    /// would start its state over.
    @State private var decision = ZoomDecision()

    func body(content: Content) -> some View {
        let zooms = decision.decide {
            guard let scope, !reduceMotion else { return false }
            return scope.sources.isOnScreen(id) && scope.sources.wasJustTapped(id)
        }
        if zooms, let scope {
            content.navigationTransition(.zoom(sourceID: id, in: scope.namespace))
        } else {
            content
        }
    }
}

/// A page's zoom, decided once (`ZoomDestinationPage`). A plain object, so
/// deciding while the page is drawn changes no state.
private final class ZoomDecision {
    private var zooms: Bool?

    func decide(_ now: () -> Bool) -> Bool {
        if let zooms { return zooms }
        let decided = now()
        zooms = decided
        return decided
    }
}

// MARK: - Timing

/// The kit's shared beats, for pieces that line up with its own (a total
/// landing with the last row to arrive).
enum MotionKit {
    /// Between one new row's arrival and the next (`arrives`).
    static let stagger: Double = 0.12
    /// A count's ease: a soft start and a long, slowing finish, as the
    /// pillar rings count up.
    static func countCurve(duration: Double) -> Animation {
        .timingCurve(0.22, 0.61, 0.36, 1, duration: duration)
    }
}

// MARK: - Arrivals

extension View {
    /// A new row's arrival (owner-approved 2026-11-29): as it first appears
    /// it slides up a few points and fades in, `order` × 0.12 s after the
    /// first of its batch. Nil leaves it where it is, a row that was already
    /// there. Reduce Motion shows it at once.
    func arrives(order: Int?) -> some View {
        modifier(Arrival(order: order))
    }
}

private struct Arrival: ViewModifier {
    let order: Int?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Set as the row is made, so a row that later stops being new (the
    /// next reading) finishes the arrival it began.
    @State private var arrived: Bool

    init(order: Int?) {
        self.order = order
        _arrived = State(initialValue: order == nil)
    }

    func body(content: Content) -> some View {
        let shown = arrived || reduceMotion
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
            .onAppear {
                guard !arrived else { return }
                guard !reduceMotion, let order else {
                    arrived = true
                    return
                }
                withAnimation(.easeOut(duration: 0.38).delay(Double(order) * MotionKit.stagger)) {
                    arrived = true
                }
            }
    }
}

// MARK: - Counting

/// A whole number written out by `text` ("477 kcal", "1 bowl · 674 g ·
/// 477 kcal") that counts through every value on its way to `value`
/// instead of jumping. `fromZero` counts up from 0 as it first appears,
/// after `delay` (a food just read); otherwise it shows its value at once
/// and counts only on a later change, from the old value. VoiceOver reads
/// the final words at once; Reduce Motion shows them at once.
struct CountUpText: View {
    private let value: Int
    private let fromZero: Bool
    private let delay: Double
    private let duration: Double
    private let text: (Int) -> String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// What's drawn now; nil until it first appears.
    @State private var shown: Double?

    init(_ value: Int, fromZero: Bool = false, delay: Double = 0, duration: Double = 0.6,
         text: @escaping (Int) -> String = { $0.formatted() }) {
        self.value = value
        self.fromZero = fromZero
        self.delay = delay
        self.duration = duration
        self.text = text
    }

    var body: some View {
        CountingText(value: shown ?? (fromZero && !reduceMotion ? 0 : Double(value)), text: text)
            .accessibilityLabel(Text(verbatim: text(value)))
            .onAppear {
                guard shown == nil else { return }
                guard fromZero, !reduceMotion else {
                    shown = Double(value)
                    return
                }
                shown = 0
                withAnimation(MotionKit.countCurve(duration: duration).delay(delay)) {
                    shown = Double(value)
                }
            }
            .onChange(of: value) { _, new in
                withAnimation(reduceMotion ? nil : MotionKit.countCurve(duration: duration)) {
                    shown = Double(new)
                }
            }
    }
}

/// The count's words at a value SwiftUI steps along the animation's curve,
/// rounded, so every whole number shows on the way.
private struct CountingText: View, Animatable {
    var value: Double
    let text: (Int) -> String

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(verbatim: text(Int(value.rounded())))
    }
}

// MARK: - Typing placeholder

/// An empty field's placeholder that types (owner-approved 2026-11-29):
/// each example phrase typed out about 55 ms a character, held about 1.6 s
/// and deleted about 22 ms a character, then the next, in turn. Its own
/// view, so only it redraws as it types. The caller lays it over the field
/// in the field's own font and in place of the field's prompt; it's hidden
/// from VoiceOver, where the field keeps its plain prompt as its label. It
/// holds still off screen, while `paused` (a sheet over it) and while the
/// app isn't active, and starts its phrase over when it may move again.
/// The first phrase waits a moment (`landing`) for the sheet the field is
/// on to finish sliding up, so the two never move at once.
struct TypingPlaceholder: View {
    let phrases: [String]
    var paused = false

    @Environment(\.scenePhase) private var scenePhase
    @State private var shown = ""
    @State private var index = 0
    @State private var onScreen = true
    /// The first wait (`landing`) is over.
    @State private var landed = false

    static let typing: Duration = .milliseconds(55)
    static let hold: Duration = .milliseconds(1_600)
    static let deleting: Duration = .milliseconds(22)
    /// Between one phrase gone and the next begun.
    static let gap: Duration = .milliseconds(450)
    /// Before the very first phrase: about a sheet's slide up.
    static let landing: Duration = .milliseconds(600)

    var body: some View {
        Text(verbatim: shown)
            .lineLimit(1)
            .truncationMode(.tail)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
            .task(id: scenePhase == .active && !paused && onScreen) {
                guard scenePhase == .active, !paused, onScreen, !phrases.isEmpty else { return }
                await type()
            }
    }

    /// Types, holds and deletes each phrase in turn, until cancelled.
    private func type() async {
        shown = ""
        do {
            if !landed {
                try await Task.sleep(for: Self.landing)
                landed = true
            }
            while true {
                let phrase = phrases[index % phrases.count]
                var typed = ""
                for character in phrase {
                    typed.append(character)
                    shown = typed
                    try await Task.sleep(for: Self.typing)
                }
                try await Task.sleep(for: Self.hold)
                while !typed.isEmpty {
                    typed.removeLast()
                    shown = typed
                    try await Task.sleep(for: Self.deleting)
                }
                try await Task.sleep(for: Self.gap)
                index += 1
            }
        } catch {
            // Cancelled: it holds where it is until it may move again.
        }
    }
}

// MARK: - Pop and stamp

extension View {
    /// A gentle pop each time `trigger` changes (owner-approved 2026-11-29):
    /// after `delay`, up to `peak` in 0.16 s and back on `settle`'s spring
    /// (1 → 1.06 → 1 by default). `start` under 1 begins it smaller, for a
    /// mark that pops in. The first value never pops; Reduce Motion keeps
    /// the view still.
    func successPop<Trigger: Equatable>(trigger: Trigger, peak: CGFloat = 1.06, from start: CGFloat = 1,
                                        delay: Double = 0, settle: Spring = .smooth) -> some View {
        modifier(SuccessPop(trigger: trigger, peak: peak, start: start, delay: delay, settle: settle))
    }
}

private struct SuccessPop<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let peak: CGFloat
    let start: CGFloat
    let delay: Double
    let settle: Spring

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // The content closure runs off the main actor: it takes a copy.
        let still = reduceMotion
        content.keyframeAnimator(initialValue: CGFloat(1), trigger: trigger) { view, scale in
            view.scaleEffect(still ? 1 : scale)
        } keyframes: { _ in
            MoveKeyframe(start)
            LinearKeyframe(start, duration: max(delay, 0.001))
            CubicKeyframe(peak, duration: 0.16)
            SpringKeyframe(CGFloat(1), duration: 0.38, spring: settle)
        }
    }
}

/// The SF checkmark, drawn in along its stroke as `waiting` turns false (a
/// meal's tile stamping, owner-approved 2026-11-29): hidden while waiting
/// for its moment, then revealed from the short stroke's tip round to the
/// long one's in about 0.4 s. Shown whole when it first appears not
/// waiting, and at once with Reduce Motion. Colour and the rest come from
/// around it, as an `Image` would take them.
struct DrawnCheck: View {
    let size: CGFloat
    var weight: Font.Weight = .heavy
    var waiting = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// How much of the stroke is drawn.
    @State private var progress: CGFloat
    /// Seen through the stroke's mask, from waiting until the draw-in ends;
    /// otherwise the glyph shows as it is. The mask is in place before the
    /// draw starts, so the stroke animates from nothing.
    @State private var masked: Bool

    init(size: CGFloat, weight: Font.Weight = .heavy, waiting: Bool = false) {
        self.size = size
        self.weight = weight
        self.waiting = waiting
        _progress = State(initialValue: waiting ? 0 : 1)
        _masked = State(initialValue: waiting)
    }

    var body: some View {
        let glyph = Image(systemName: "checkmark").font(.system(size: size, weight: weight))
        Group {
            if masked {
                glyph.mask {
                    CheckStroke()
                        .trim(from: 0, to: progress)
                        .stroke(style: StrokeStyle(lineWidth: size * 0.75, lineCap: .butt, lineJoin: .round))
                }
            } else {
                glyph
            }
        }
        .onChange(of: waiting) { _, isWaiting in
            if isWaiting {
                masked = true
                progress = 0
            } else if reduceMotion {
                progress = 1
                masked = false
            } else {
                withAnimation(.easeOut(duration: 0.4)) {
                    progress = 1
                } completion: {
                    // Unless it went back to waiting meanwhile.
                    if progress == 1 { masked = false }
                }
            }
        }
    }
}

/// The checkmark's path in its glyph's frame, the mask `DrawnCheck` draws
/// along: the short stroke down to the corner, then the long one up, each
/// end a little past the glyph's tip so the whole glyph shows once drawn.
private struct CheckStroke: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.47))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.minY + rect.height * 0.9))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 1.02, y: rect.minY + rect.height * 0.02))
        return path
    }
}

// MARK: - Success moments

/// The success moments' memory (owner-approved 2026-11-29): each plays once
/// a day or once per event, kept in a small UserDefaults key, so a relaunch,
/// a return to the tab or an undo and redo never plays it twice.
enum SuccessMoments {
    /// The moments that play once a day.
    enum Daily: String {
        /// The water target reached: Today's water ring bounces.
        case water = "motion.moment.water"
        /// Breakfast, lunch and dinner all logged: their three ticks on
        /// Today's line pop one after another.
        case meals = "motion.moment.meals"
        /// Everything the day asked for is done (2026-12-24): the line ends
        /// on a tick of its own, and the mascot cheers.
        case wholeDay = "motion.moment.wholeDay"
    }

    /// The moments that play once per event, each remembered by its id.
    enum Event: String {
        /// A new record: confetti, once per exercise in a session (by the
        /// workout exercise's id, `SetLogging.celebrateRecord`).
        case record = "motion.moment.records"
        /// A finished workout: its mark pops.
        case workout = "motion.moment.workouts"
    }

    /// How many event ids each list keeps, the newest.
    private static let remembered = 60

    static func hasPlayed(_ moment: Daily, on date: Date = Date()) -> Bool {
        UserDefaults.standard.string(forKey: moment.rawValue) == dayKey(date)
    }

    /// True the first time `moment` is asked for on `date`'s day, which is
    /// then remembered; false after.
    @discardableResult
    static func claim(_ moment: Daily, on date: Date = Date()) -> Bool {
        guard !hasPlayed(moment, on: date) else { return false }
        UserDefaults.standard.set(dayKey(date), forKey: moment.rawValue)
        return true
    }

    /// True the first time the event `id` is asked for, which is then
    /// remembered; false after.
    @discardableResult
    static func claim(_ event: Event, id: UUID) -> Bool {
        let defaults = UserDefaults.standard
        let key = id.uuidString
        var ids = defaults.stringArray(forKey: event.rawValue) ?? []
        guard !ids.contains(key) else { return false }
        ids.append(key)
        defaults.set(Array(ids.suffix(remembered)), forKey: event.rawValue)
        return true
    }

    /// "2026-11-29" by the device's calendar.
    private static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}

// MARK: - Confetti

/// A new record's confetti, asked for wherever the set is logged
/// (`SetLogging`) and played by the host on screen (`confettiHost`).
@Observable
final class ConfettiCenter {
    static let shared = ConfettiCenter()

    /// One burst asked for: a new one each time.
    struct Burst: Equatable {
        let id = UUID()
        let at = Date()
    }

    /// The latest burst asked for.
    private(set) var latest: Burst?
    /// The burst a host has already played.
    @ObservationIgnored private var taken: UUID?
    /// When the latest burst was asked for, read without observing.
    @ObservationIgnored private var firedAt: Date?

    func fire() {
        let burst = Burst()
        firedAt = burst.at
        latest = burst
    }

    /// A burst was asked for in the last half second: the tick that set a
    /// record has just happened, and its haptic is the burst's. The Done
    /// set bar reads it to skip its own (`SetLoggingBar`), so a record gets
    /// one success haptic, not two stacked. Never observed, so reading it
    /// redraws nothing.
    var isFresh: Bool {
        firedAt.map { Date().timeIntervalSince($0) < 0.5 } ?? false
    }

    /// The burst to play now: the latest, if a host hasn't played it and
    /// it's fresh (under 1.5 s old), so a host coming back on screen later
    /// never plays an old one.
    func take() -> Burst? {
        guard let latest, latest.id != taken, Date().timeIntervalSince(latest.at) < 1.5 else { return nil }
        taken = latest.id
        return latest
    }
}

extension View {
    /// Plays a new record's confetti over this view (`ConfettiCenter`): a
    /// beat after the set is ticked, a light burst and the record's one
    /// success haptic (the Done set bar skips its own for it), and "New
    /// record" for VoiceOver. With Reduce Motion, the haptic and the words
    /// only. Goes on the `NavigationStack`, outside, of every tab whose
    /// pages log sets (Train, and Progress, which pushes the same lists),
    /// so it covers the pushed pages; only the selected tab is drawn, and
    /// a burst is played once (`take`). While the workout player covers the
    /// tabs, only its own host (`inPlayer`) plays them.
    func confettiHost(inPlayer: Bool = false) -> some View {
        modifier(ConfettiHost(inPlayer: inPlayer))
    }
}

private struct ConfettiHost: ViewModifier {
    let inPlayer: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The burst on screen now.
    @State private var playing: UUID?
    @State private var haptics = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                if let playing {
                    ConfettiBurst()
                        .id(playing)
                        .ignoresSafeArea()
                }
            }
            .sensoryFeedback(.success, trigger: haptics)
            .task(id: ConfettiCenter.shared.latest?.id) {
                guard scenePhase == .active, inPlayer == WorkoutPlayer.shared.isOpen,
                      let burst = ConfettiCenter.shared.take() else { return }
                // A beat after the set's tick (its check filling in), so the
                // record reads as its own moment; the tick's own haptic gave
                // way to this one (`ConfettiCenter.isFresh`).
                do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
                haptics += 1
                AccessibilityNotification.Announcement(
                    String(localized: "New record", comment: "VoiceOver, as confetti plays for a set that beat every earlier one of the exercise")
                ).post()
                guard !reduceMotion else { return }
                playing = burst.id
                do { try await Task.sleep(for: .seconds(ConfettiBurst.duration + 0.1)) } catch { return }
                if playing == burst.id { playing = nil }
            }
    }
}

/// A light burst of confetti (owner-approved 2026-11-29, a new record): 48
/// small pieces (violet, pink, blue, amber and green; never activation's
/// orange, which means muscles) fly out and up from a point a little above the
/// middle, tumble and fall under gravity, and are gone by 1.2 s. One Canvas
/// on the animation timeline, which stops with the burst; never
/// hit-testable, hidden from VoiceOver.
struct ConfettiBurst: View {
    /// Where the pieces start, in the view's unit square.
    var origin = UnitPoint(x: 0.5, y: 0.36)

    static let duration: TimeInterval = 1.2
    static let count = 48
    static let palette: [Color] = [TodayTone.violet, TodayTone.pink, TodayTone.water,
                                   Color(light: 0xD97706, dark: 0xFBBF24), Color(light: 0x16A34A, dark: 0x4ADE80)]

    @State private var start = Date()
    @State private var pieces = ConfettiPiece.burst(count: ConfettiBurst.count)
    @State private var finished = false

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: finished)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                guard t >= 0, t < Self.duration else { return }
                let center = CGPoint(x: size.width * origin.x, y: size.height * origin.y)
                // Whole until 70% of the way, then fading out.
                let fade = min(1, max(0, (Self.duration - t) / (Self.duration * 0.3)))
                for piece in pieces {
                    let point = piece.position(at: t, from: center)
                    var pen = context
                    pen.opacity = fade
                    pen.translateBy(x: point.x, y: point.y)
                    pen.rotate(by: .radians(piece.phase + piece.spin * t))
                    // The tumble: the piece turning edge-on and back.
                    pen.scaleBy(x: max(0.2, abs(cos(piece.phase + piece.tumble * t))), y: 1)
                    let rect = CGRect(x: -piece.size.width / 2, y: -piece.size.height / 2,
                                      width: piece.size.width, height: piece.size.height)
                    pen.fill(piece.isDot ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: 1),
                             with: .color(piece.color))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            do { try await Task.sleep(for: .seconds(Self.duration)) } catch { return }
            finished = true
        }
    }
}

/// One piece of `ConfettiBurst`: how it was thrown and how it turns.
private struct ConfettiPiece {
    /// The throw's direction, in radians (screen coordinates: up is −π/2).
    let angle: Double
    /// Points a second at the throw.
    let speed: Double
    /// Radians a second, about its centre.
    let spin: Double
    /// Radians a second of its turning edge-on and back.
    let tumble: Double
    let phase: Double
    let size: CGSize
    let color: Color
    let isDot: Bool

    /// Points a second, each second, down.
    static let gravity = 620.0
    /// How quickly the air slows the throw, a second.
    static let drag = 1.9

    static func burst(count: Int) -> [ConfettiPiece] {
        let palette = ConfettiBurst.palette
        return (0..<count).map { index in
            let isDot = index % 5 == 0
            let width = isDot ? Double.random(in: 4...6) : Double.random(in: 5...9)
            let height = isDot ? width : Double.random(in: 3...4.5)
            // Mostly up, fanned out to either side.
            return ConfettiPiece(angle: -Double.pi / 2 + Double.random(in: -1.15...1.15),
                                 speed: Double.random(in: 240...520),
                                 spin: Double.random(in: -9...9),
                                 tumble: Double.random(in: 7...13),
                                 phase: Double.random(in: 0...(2 * Double.pi)),
                                 size: CGSize(width: width, height: height),
                                 color: palette[index % palette.count],
                                 isDot: isDot)
        }
    }

    /// Where it is `t` seconds after the throw from `origin`: the throw,
    /// slowed by the air, and the fall.
    func position(at t: Double, from origin: CGPoint) -> CGPoint {
        let travel = (1 - exp(-Self.drag * t)) / Self.drag
        return CGPoint(x: origin.x + cos(angle) * speed * travel,
                       y: origin.y + sin(angle) * speed * travel + 0.5 * Self.gravity * t * t)
    }
}

// MARK: - Screenshots

#if DEBUG
/// `-motion.demo confetti|stamp|water|meals3|workout` (2026-11-29): that
/// success moment plays once after launch, for screenshots on a simulator
/// nobody taps, without touching what's remembered (`SuccessMoments`).
/// RootView turns to its tab (`tab`); the piece that plays it asks once
/// (`take`): the confetti from RootView, the stamp and the three meals on
/// Today's line, the water on its ring, the workout's mark on Train's
/// finished workout (which needs a completed workout on the day Train
/// shows).
enum MotionDemo: String {
    case confetti, stamp, water, meals3, workout

    /// The moment the launch arguments name, if any (read through the
    /// standard defaults, like every `-key value` argument).
    static var requested: MotionDemo? {
        UserDefaults.standard.string(forKey: "motion.demo").flatMap { MotionDemo(rawValue: $0.lowercased()) }
    }

    private static var taken: Set<MotionDemo> = []

    /// True the first time `demo` is asked for, when it's the one named.
    static func take(_ demo: MotionDemo) -> Bool {
        guard requested == demo, !taken.contains(demo) else { return false }
        taken.insert(demo)
        return true
    }

    /// The tab its moment plays on.
    var tab: AppTab {
        switch self {
        case .confetti, .workout: return .train
        case .stamp, .water, .meals3: return .today
        }
    }
}
#endif
