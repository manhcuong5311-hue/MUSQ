//
//  GoalTone.swift
//  GymWorkout
//
//  Where a number stands against its goal, on Today and the pages it opens
//  (the owner, 2026-12-24: "xám là chưa có thông tin, cam là làm chưa đủ,
//  xanh là làm đủ"): grey, nothing known yet; orange, some but not enough;
//  green, enough. The day still running makes no difference here. On
//  Progress today's own bar stays grey until the day is over.
//

import SwiftUI

enum GoalTone: Hashable {
    case none, short, enough

    /// `share` of the goal done; `reached` where enough isn't exactly 1.
    init(share: Double?, reached: Bool? = nil) {
        guard let share, share > 0 else {
            self = .none
            return
        }
        self = reached ?? (share >= 1) ? .enough : .short
    }

    /// The gradient of a ring or a bar, from its light end.
    var ends: [Color] {
        switch self {
        case .none: return [ProgressTone.idle, ProgressTone.idle]
        case .short: return [ProgressTone.missedTop, ProgressTone.missed]
        case .enough: return [ProgressTone.ringStart, ProgressTone.reached]
        }
    }
}

/// How far a number has come, along a rounded grey track.
struct GoalBar: View {
    let share: Double
    var tone: GoalTone
    let height: CGFloat

    init(share: Double, tone: GoalTone? = nil, height: CGFloat) {
        self.share = min(max(share, 0), 1)
        self.tone = tone ?? GoalTone(share: share)
        self.height = height
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        GeometryReader { box in
            let width = box.size.width * (drawn || reduceMotion ? share : 0)
            ZStack(alignment: .leading) {
                Capsule().fill(ProgressTone.idle)
                // Never shorter than round.
                Capsule()
                    .fill(LinearGradient(colors: tone.ends, startPoint: .leading, endPoint: .trailing))
                    .frame(width: share > 0 ? max(height, width) : 0)
            }
        }
        .frame(height: height)
        .animation(reduceMotion ? nil : ProgressMotion.change, value: share)
        .animation(reduceMotion ? nil : ProgressMotion.change, value: tone)
        .onFirstSight { withAnimation(reduceMotion ? nil : ProgressMotion.draw) { drawn = true } }
        .accessibilityHidden(true)
    }
}
