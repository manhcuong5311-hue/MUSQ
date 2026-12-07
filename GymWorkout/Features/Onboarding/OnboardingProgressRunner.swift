//
//  OnboardingProgressRunner.swift
//  GymWorkout
//
//  The questions' progress bar with the mascot on it (2026-12-01, the
//  owner's ask): he stands on the end of the filled part, runs along as the
//  bar grows to the next question (turned round, back to the last one) and
//  stands again when it stops. Reduce Motion: no running, he just moves.
//

import SwiftUI

struct OnboardingProgressRunner: View {
    /// 0...1, the question's place among the questions.
    var progress: CGFloat
    var barHeight: CGFloat
    var mascotHeight: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where the bar's end and the mascot are drawn; follows `progress`.
    @State private var shown: CGFloat?
    @State private var running = false
    @State private var facingLeft = false
    /// Which run is current, so an older one's end doesn't stop a newer one.
    @State private var runID = 0

    /// How long the bar takes to reach the next question, and he runs.
    private static let runTime: Double = 0.75
    private static let fps: Double = 12

    /// Room for the wider of the two poses, centred on the bar's end.
    private var slotWidth: CGFloat { mascotHeight * 0.78 }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let at = shown ?? progress
            ZStack(alignment: .leading) {
                Capsule().fill(DS.silver.opacity(0.12))
                Capsule().fill(DS.silver.opacity(0.85))
                    .frame(width: width * at)
            }
            .frame(height: barHeight)
            .overlay(alignment: .bottomLeading) {
                mascot
                    .frame(width: slotWidth, height: mascotHeight, alignment: .bottom)
                    // Feet on the bar's top edge; kept inside the bar's ends.
                    .offset(x: min(max(width * at - slotWidth / 2, -slotWidth * 0.2), width - slotWidth * 0.8),
                            y: -barHeight)
            }
        }
        .frame(height: barHeight)
        .onAppear { shown = progress }
        .onChange(of: progress) { old, new in move(from: old, to: new) }
    }

    @ViewBuilder
    private var mascot: some View {
        if running {
            TimelineView(.animation(minimumInterval: 1 / Self.fps)) { context in
                let frame = Int(context.date.timeIntervalSinceReferenceDate * Self.fps)
                MascotSprite(move: .run, frame: frame, standHeight: mascotHeight, flipped: facingLeft)
            }
            // Swap poses at once: the top bar's step animation otherwise
            // cross-fades them, and two mascots show for a moment.
            .transition(.identity)
        } else {
            MascotSprite(move: .stand, frame: 0, standHeight: mascotHeight)
                .transition(.identity)
        }
    }

    private func move(from old: CGFloat, to new: CGFloat) {
        guard old != new else { return }
        if reduceMotion {
            shown = new
            return
        }
        facingLeft = new < old
        runID += 1
        let id = runID
        running = true
        withAnimation(.easeInOut(duration: Self.runTime)) { shown = new }
        Task { @MainActor in
            // A few frames past the bar's stop, so he slows into the stand.
            try? await Task.sleep(for: .seconds(Self.runTime + 0.12))
            if runID == id { running = false }
        }
    }
}
