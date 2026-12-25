//
//  StretchPlayerView.swift
//  GymWorkout
//
//  The stretch player (2026-11-28 prototype): a full-screen sheet with the
//  stretch's model looping, a big countdown ring per side, the side named
//  ("Right leg", then "Left leg" by itself), one or two cues, and big
//  Pause / Skip side / Done controls. Simpler than the trainer on purpose:
//  no ghosts, no common mistakes. The second side is the same model shown
//  as its mirror image (the rendered view flipped across), so one export
//  covers both sides.
//

import SwiftUI

struct StretchPlayerView: View {
    let stretch: Stretch
    /// Where in a routine this stretch sits ("1 of 5"); a routine of one
    /// shows no place (2026-12-25).
    var position = 1
    var total = 1
    /// Starts on this side instead of the stretch's first (DEBUG shots).
    var startSide: Stretch.Side? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(DailyStore.self) private var daily: DailyStore?
    @AppStorage(ModelLook.storageKey) private var look: ModelLook = .charcoal

    @State private var sideIndex = 0
    @State private var remaining: Double = 0
    @State private var paused = false
    @State private var finished = false
    /// The countdown waits for the model (the female body takes seconds to
    /// load), or starts anyway after 15 s if it never shows.
    @State private var modelReady = false
    /// Haptic triggers: a side switch, the end.
    @State private var switches = 0
    @State private var ends = 0
    /// Mirrors scenePhase for the tick loop: the hold only counts while the
    /// app is active (locked or backgrounded time never counts).
    @State private var active = true

    private var order: [Stretch.Side] { stretch.order }
    private var side: Stretch.Side { order[min(sideIndex, order.count - 1)] }
    private var seconds: Double { Double(stretch.seconds) }
    private var progress: Double { finished ? 1 : max(0, min(1, 1 - remaining / seconds)) }

    var body: some View {
        ZStack {
            DS.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                // The speaker at the end of the target line reaches below
                // the header: drawn over the stage, so all its 44 pt answer
                // the thumb.
                header
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.top, 8)
                    .zIndex(SpeakNameButton.isShown ? 1 : 0)

                stage
                    .padding(.horizontal, DS.Metric.viewportInset)
                    .padding(.top, 12)

                panel
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.top, 18)

                controls
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.top, 18)
                    .padding(.bottom, 8)
            }
        }
        .onAppear {
            start()
            // A hands-free hold: keep the screen on while the player shows.
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            NameSpeaker.shared.stop()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in active = phase == .active }
        .task { await tick() }
        .sensoryFeedback(.impact(weight: .heavy), trigger: switches)
        .sensoryFeedback(.success, trigger: ends)
        .statusBarHidden(false)
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                // Smaller to stay on one line; the longest name ("Reverse
                // Lunge with Overhead Reach") takes two, as in the library.
                ViewThatFits(in: .horizontal) {
                    ForEach([20, 18.5, 17, 15.5, 14.5], id: \.self) { size in
                        name(size).lineLimit(1)
                    }
                    name(16).lineLimit(2)
                }
                HStack(spacing: 6) {
                    Circle().fill(DS.activation).frame(width: 6, height: 6)
                    Text(stretch.target)
                        .font(.mono(10.5, .semibold))
                        .textCase(.uppercase)
                        .trackingEm(0.08, size: 10.5)
                        .foregroundStyle(DS.silver.opacity(0.55))
                        // A line that only just fits gives the speaker its
                        // room by shrinking a little, not by losing its end.
                        .minimumScaleFactor(0.85)
                        // The speaker, right after this line's last word:
                        // the name above keeps all its width.
                        .speakerAtEnd(name: stretch.name, size: 12)
                }
            }
            Spacer(minLength: 8)
            // Only in a routine: a stretch opened by itself said "1 of 1".
            if total > 1 {
                Text("\(position) of \(total)", comment: "Stretch player: this stretch's place in the routine, e.g. 1 of 5")
                    .font(.mono(10.5, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.45))
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(DS.silver.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
    }

    private func name(_ size: CGFloat) -> some View {
        Text(stretch.name)
            .font(.ui(size, .semibold))
            .tracking(-0.3)
            .foregroundStyle(DS.silver)
    }

    /// The model, whole, on the studio ground.
    private var stage: some View {
        ZStack(alignment: .topLeading) {
            ViewportGround(inner: look.groundInner, outer: look.groundOuter,
                           rx: DS.modelGroundSpot.rx, ry: DS.modelGroundSpot.ry,
                           cx: 0.5, cy: DS.modelGroundSpot.cy, stop: DS.modelGroundSpot.stop)
            // The other side is the picture flipped across (2026-11-28). A
            // -1 x scale on the model's pivot was tried first: RealityKit
            // drew the mirrored figure pale and see-through, and flipping the
            // materials' face culling did not help, while flipping the
            // rendered view is an exact mirror, lighting and all, and a drag
            // still turns the figure the way the finger goes.
            USDZViewport(resource: stretch.resource, framing: framing, look: look, isActive: !paused,
                         onReady: { modelReady = true })
                .scaleEffect(x: side == stretch.modelSide ? 1 : -1, y: 1)
        }
        .environment(\.colorScheme, .dark)
        .clipShape(RoundedRectangle(cornerRadius: DS.Metric.viewportRadius, style: .continuous))
        .frame(maxHeight: .infinity)
    }

    /// The countdown, the side and the cues.
    private var panel: some View {
        HStack(alignment: .center, spacing: 20) {
            ring
                .frame(width: 128, height: 128)

            VStack(alignment: .leading, spacing: 0) {
                (finished ? Text("All done") : Text(stretch.label(for: side)))
                    .font(.ui(26, .semibold))
                    .tracking(-0.5)
                    .foregroundStyle(DS.silver)
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.25), value: sideIndex)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                if let next = nextSide, !finished {
                    thenLine(next)
                        .font(.ui(12.5, .medium))
                        .foregroundStyle(DS.silver.opacity(0.45))
                        .padding(.top, 3)
                }

                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(stretch.cues.enumerated()), id: \.offset) { _, cue in
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Circle().fill(DS.activation).frame(width: 5, height: 5)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                            Text(String(localized: cue).headlineWrapped)
                                .font(.ui(14, .medium))
                                .foregroundStyle(DS.silver.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.top, 12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(DS.silver.opacity(0.10), lineWidth: 10)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(DS.activation, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.1), value: progress)
            VStack(spacing: 0) {
                if finished {
                    Image(systemName: "checkmark")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(DS.silver)
                } else {
                    Text("\(Int(remaining.rounded(.up)))")
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.easeOut(duration: 0.2), value: Int(remaining.rounded(.up)))
                    Text("SEC")
                        .font(.mono(9.5, .semibold))
                        .trackingEm(0.12, size: 9.5)
                        .foregroundStyle(DS.silver.opacity(0.45))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(finished ? Text("All done")
                            : Text("\(Int(remaining.rounded(.up))) seconds left",
                                   comment: "Stretch player: VoiceOver for the countdown"))
    }

    private var controls: some View {
        HStack(spacing: 10) {
            if finished {
                bigButton("Again", icon: "arrow.counterclockwise", primary: true) { restart() }
            } else {
                bigButton(paused ? "Resume" : "Pause", icon: paused ? "play.fill" : "pause.fill",
                          primary: true) { paused.toggle() }
                bigButton(nextSide == nil ? "Skip" : "Skip side", icon: "forward.end.fill",
                          primary: false) { advance() }
            }
            bigButton("Done", icon: "checkmark", primary: false) { dismiss() }
        }
    }

    private func bigButton(_ title: LocalizedStringResource, icon: String, primary: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.ui(15.5, .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(primary ? DS.ink : DS.silver)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(primary ? DS.silver : DS.silver.opacity(0.08))
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    /// The side held after this one, one whole sentence per side
    /// (2026-12-15), so each language words it its own way.
    private func thenLine(_ side: Stretch.Side) -> Text {
        switch (stretch.limb, side) {
        case (.leg, .right): Text("Then right leg", comment: "Stretch player: the side held after this one")
        case (.leg, .left): Text("Then left leg", comment: "Stretch player: the side held after this one")
        case (.arm, .right): Text("Then right arm", comment: "Stretch player: the side held after this one")
        case (.arm, .left): Text("Then left arm", comment: "Stretch player: the side held after this one")
        case (.side, .right): Text("Then right side", comment: "Stretch player: the side held after this one (a side bend, the neck)")
        case (.side, .left): Text("Then left side", comment: "Stretch player: the side held after this one (a side bend, the neck)")
        }
    }

    // MARK: - Timing

    private var nextSide: Stretch.Side? {
        sideIndex + 1 < order.count ? order[sideIndex + 1] : nil
    }

    private var framing: ModelFraming {
        #if DEBUG
        // `STRETCH_FRAMING=yaw,zoom,x,y,z[,pitch]` (SIMCTL_CHILD_…) tries a
        // framing without a rebuild.
        let f = ProcessInfo.processInfo.environment["STRETCH_FRAMING"]?
            .split(separator: ",").compactMap { Float($0) } ?? []
        if f.count == 5 || f.count == 6 {
            return ModelFraming(yaw: f[0], zoom: f[1], offset: [f[2], f[3], f[4]], pitch: f.count == 6 ? f[5] : 0)
        }
        #endif
        return stretch.framing
    }

    private func start() {
        if let startSide, let index = order.firstIndex(of: startSide) { sideIndex = index }
        remaining = seconds
    }

    private func restart() {
        sideIndex = 0
        remaining = seconds
        finished = false
        paused = false
    }

    /// The next side, or the end after the last.
    private func advance() {
        guard !finished else { return }
        if sideIndex + 1 < order.count {
            sideIndex += 1
            remaining = seconds
            switches += 1
        } else {
            remaining = 0
            finished = true
            ends += 1
            // Today's list, where it has the stretch on it.
            daily?.setTicked(.stretch, true)
        }
    }

    /// Counts down by the clock, so a slow frame never stretches the hold. A
    /// step is capped at half a second and skipped while the app is not
    /// active, so time spent locked or in the background (the task is
    /// suspended, then wakes with one huge step) is never taken off the side.
    private func tick() async {
        var last = Date()
        let opened = Date()
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(100))
            let now = Date()
            let elapsed = min(now.timeIntervalSince(last), 0.5)
            last = now
            if !modelReady && now.timeIntervalSince(opened) > 15 { modelReady = true }
            guard active, modelReady, !paused, !finished else { continue }
            remaining -= elapsed
            if remaining <= 0 { advance() }
        }
    }
}
