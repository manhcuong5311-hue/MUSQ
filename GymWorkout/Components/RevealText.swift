//
//  RevealText.swift
//  GymWorkout
//
//  Words that write themselves out (owner-approved 2026-11-29, "Làm cả 6
//  luôn"): an answer that has just arrived shows a word at a time, each word
//  fading in, at about 40 characters a second, a long one sped up so the
//  whole never takes more than 2.5 s; a tap shows it all. Only text that has
//  just arrived writes out: the coach's new reply (`CoachChatView`), the meal
//  scan's note (`MealScanSheet`), and the pillar page's coach line the first
//  time that page opens in a session. The chat's history, and any screen
//  opened again, show whole.
//
//  - The whole text is laid out from the first frame and a `TextRenderer`
//    draws only the words reached so far, so the text never changes size
//    while it writes: a bubble doesn't grow line by line, and a scroll to it
//    lands where it will end. Each word, with the space after it, is a run
//    of its own (`RevealWord`) and fades in from the moment it starts.
//  - It waits, laid out but not drawn, until it's on screen
//    (`onFirstSight`): a note below the fold writes out when it's scrolled
//    to, not before.
//  - VoiceOver reads the whole text at once. Reduce Motion shows it whole,
//    and so does anything that cuts it short: the app going to the
//    background, the text going away or changing.
//  - `onFirstSight` is also the start signal of the charts' draw-ins
//    (`PillarChartCard`, `WeeklyVolumeChart`): a card far down a page
//    appears with the page, long before anyone scrolls to it.
//

import SwiftUI

// MARK: - Pace

/// How fast a reveal writes: about 40 characters a second, faster for a long
/// text so the whole takes 2.5 s at most, the last word's fade included.
struct RevealPace: Equatable {
    /// Characters a second.
    var speed: Double

    /// The pace for a short text.
    static let usualSpeed: Double = 40
    /// From the first word starting to the last one fully in, at most.
    static let longest: Double = 2.5
    /// How long one word takes to fade in.
    static let fade: Double = 0.25

    /// The pace for `count` characters written in one go.
    init(characters count: Int) {
        speed = max(Self.usualSpeed, Double(count) / (Self.longest - Self.fade))
    }

    /// Texts written one after another at one pace, so that together they
    /// still take 2.5 s at most (the pillar page's two coach lines): the pace,
    /// and when each one starts, the first after `delay`.
    static func sequence(_ texts: [String], after delay: Double = 0) -> (pace: RevealPace, delays: [Double]) {
        let pace = RevealPace(characters: texts.reduce(0) { $0 + $1.count })
        var delays: [Double] = []
        var written = 0
        for text in texts {
            delays.append(delay + Double(written) / pace.speed)
            written += text.count
        }
        return (pace, delays)
    }
}

// MARK: - The view

/// Text that writes itself out a word at a time, when `animates` is true,
/// the first time it's on screen; plain text otherwise. Style it as a
/// `Text`: font, colour, line spacing and tracking reach it from outside.
///
/// - `once`: a key that writes out only the first time this session; the
///   next view with the same key shows whole straight away (the pillar
///   page's coach lines, one key a line).
/// - `delay`, `pace`: when it starts and how fast it goes, to write several
///   texts as one (`RevealPace.sequence`). By default it starts at once, at
///   its own pace.
/// - `onSkip`: the reader tapped it to see it all, so a group of lines can
///   all finish together.
/// - `onFinish`: it shows whole after being asked to write out (written to
///   the end, tapped, or cut short), once. The chat notes the answer as
///   written out, so a bubble its lazy stack builds again doesn't write a
///   second time.
struct RevealText: View {
    private let text: AttributedString
    private let animates: Bool
    private let onceKey: String?
    private let delay: Double
    private let pace: RevealPace?
    private let onSkip: (() -> Void)?
    private let onFinish: (() -> Void)?

    init(_ text: String, animates: Bool = true, once key: String? = nil, delay: Double = 0,
         pace: RevealPace? = nil, onSkip: (() -> Void)? = nil, onFinish: (() -> Void)? = nil) {
        self.init(AttributedString(text), animates: animates, once: key, delay: delay, pace: pace,
                  onSkip: onSkip, onFinish: onFinish)
    }

    init(_ text: AttributedString, animates: Bool = true, once key: String? = nil, delay: Double = 0,
         pace: RevealPace? = nil, onSkip: (() -> Void)? = nil, onFinish: (() -> Void)? = nil) {
        self.text = text
        self.animates = animates
        self.onceKey = key
        self.delay = max(0, delay)
        self.pace = pace
        self.onSkip = onSkip
        self.onFinish = onFinish
    }

    private enum Phase { case waiting, writing, done }

    /// Nil until it first appears; then waiting (laid out, not yet seen),
    /// writing, or done (plain text, for good).
    @State private var phase: Phase?
    /// Seconds into the write-out, animated; each word fades in by it.
    @State private var elapsed: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            .onAppear(perform: settle)
            // Gone, changed or sent to the background mid-way: whole, at once.
            .onDisappear { finish() }
            .onChange(of: animates) { _, now in
                if !now { finish() }
            }
            .onChange(of: text) { finish() }
            .onChange(of: scenePhase) { _, now in
                if now == .background { finish() }
            }
    }

    @ViewBuilder
    private var content: some View {
        if (phase ?? firstPhase) == .done {
            Text(text)
        } else {
            let words = RevealWords(text)
            let plan = schedule(words)
            words.text
                .textRenderer(RevealRenderer(elapsed: elapsed, starts: plan.starts, fade: RevealPace.fade))
                .contentShape(Rectangle())
                .onTapGesture { finish(skipped: true) }
                // Read whole while it's still writing, or not yet drawn.
                .accessibilityLabel(Text(verbatim: String(text.characters)))
                .onFirstSight { start(until: plan.end) }
        }
    }

    /// What it starts as: waiting when asked to write out and nothing stands
    /// in the way (Reduce Motion, the background, a key already played),
    /// done otherwise. Worked out for the first frame, then kept (`settle`).
    private var firstPhase: Phase {
        guard animates, !reduceMotion, scenePhase != .background else { return .done }
        if let onceKey, RevealMemory.hasPlayed(onceKey) { return .done }
        return .waiting
    }

    /// Keeps the first phase, once; a once-only key counts as played from
    /// here, when the text first shows.
    private func settle() {
        guard phase == nil else { return }
        let first = firstPhase
        if first == .waiting, let onceKey { RevealMemory.markPlayed(onceKey) }
        phase = first
    }

    /// When each word starts, and when the last one is fully in.
    private func schedule(_ words: RevealWords) -> (starts: [Double], end: Double) {
        let pace = pace ?? RevealPace(characters: words.count)
        let starts = words.offsets.map { delay + Double($0) / pace.speed }
        return (starts, (starts.last ?? delay) + RevealPace.fade)
    }

    /// First on screen: writes out until `end`, unless something since says
    /// to show it whole.
    private func start(until end: Double) {
        settle()
        guard phase == .waiting else { return }
        guard !reduceMotion, scenePhase != .background else {
            finish()
            return
        }
        phase = .writing
        withAnimation(.linear(duration: end), completionCriteria: .logicallyComplete) {
            elapsed = end
        } completion: {
            finish()
        }
    }

    /// Shows the text whole, at once: tells `onSkip` when the reader tapped,
    /// and `onFinish` the first time a write-out ends.
    private func finish(skipped: Bool = false) {
        settle()
        guard let current = phase, current != .done else { return }
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { phase = .done }
        if skipped { onSkip?() }
        onFinish?()
    }
}

// MARK: - Words

/// The text cut into words, each with the white space after it, as one
/// `Text` whose runs say which word they are, and how many characters come
/// before each word. Cut at white space only, so it lays out exactly as the
/// whole text does and the switch to plain text when done doesn't show.
private struct RevealWords {
    let text: Text
    let offsets: [Int]
    /// Characters in all.
    let count: Int

    init(_ source: AttributedString) {
        let characters = source.characters
        var pieces: [Range<AttributedString.Index>] = []
        var offsets: [Int] = []
        var start = characters.startIndex
        var startOffset = 0
        var offset = 0
        // In the white space after a word: the next letter starts a new one.
        var afterWord = false
        var index = characters.startIndex
        while index < characters.endIndex {
            if characters[index].isWhitespace {
                afterWord = true
            } else if afterWord {
                pieces.append(start..<index)
                offsets.append(startOffset)
                start = index
                startOffset = offset
                afterWord = false
            }
            offset += 1
            index = characters.index(after: index)
        }
        if start < characters.endIndex {
            pieces.append(start..<characters.endIndex)
            offsets.append(startOffset)
        }
        // Joined with `+` (deprecated from iOS 26, so no warning at this
        // target): the interpolation Apple suggests instead would make the
        // join a localizable key ("%@%@") in the string catalog.
        var text = Text(verbatim: "")
        for (number, piece) in pieces.enumerated() {
            text = text + Text(AttributedString(source[piece])).customAttribute(RevealWord(index: number))
        }
        self.text = text
        self.offsets = offsets
        self.count = offset
    }
}

/// Which word a run of the text belongs to, for `RevealRenderer`.
nonisolated private struct RevealWord: TextAttribute {
    let index: Int
}

/// Draws each word by when it starts: nothing before, a fade over `fade`
/// seconds, then the word as it is. Nonisolated, since SwiftUI may draw
/// text off the main actor.
nonisolated private struct RevealRenderer: TextRenderer {
    var elapsed: Double
    let starts: [Double]
    let fade: Double

    var animatableData: Double {
        get { elapsed }
        set { elapsed = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line {
                guard let word = run[RevealWord.self], word.index < starts.count else {
                    context.draw(run)
                    continue
                }
                let shown = min(max((elapsed - starts[word.index]) / fade, 0), 1)
                if shown >= 1 {
                    context.draw(run)
                } else if shown > 0 {
                    var faded = context
                    faded.opacity = context.opacity * shown
                    faded.draw(run)
                }
            }
        }
    }
}

/// The once-only write-outs already played since the app started.
enum RevealMemory {
    private static var played: Set<String> = []

    static func hasPlayed(_ key: String) -> Bool { played.contains(key) }

    static func markPlayed(_ key: String) { played.insert(key) }
}

// MARK: - First sight

extension View {
    /// Runs `action` once, the first time at least `share` of this view is in
    /// its scroll view's visible part (of the view, or of that visible part
    /// when the view is taller than it); at once outside a scroll view. For
    /// motion that should play where it's seen: a card far down a page
    /// appears with the page, long before anyone scrolls to it. Measured as
    /// `PillarRing` measures its draw-in.
    func onFirstSight(share: CGFloat = 0.4, perform action: @escaping () -> Void) -> some View {
        modifier(FirstSight(share: share, action: action))
    }
}

private struct FirstSight: ViewModifier {
    let share: CGFloat
    let action: () -> Void

    @State private var seen = false

    func body(content: Content) -> some View {
        let share = share
        content.onGeometryChange(for: Bool.self) { proxy in
            guard let visible = proxy.bounds(of: .scrollView) else { return true }
            let frame = CGRect(origin: .zero, size: proxy.size)
            guard frame.height > 0 else { return true }
            let shown = frame.intersection(visible)
            return !shown.isNull && shown.height >= min(frame.height, visible.height) * share
        } action: { visible in
            guard visible, !seen else { return }
            seen = true
            action()
        }
    }
}
