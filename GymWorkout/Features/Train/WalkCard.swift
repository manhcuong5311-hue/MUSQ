//
//  WalkCard.swift
//  GymWorkout
//
//  After a weight-loss workout is completed: how far to walk today, and a
//  way to tick it off.
//

import SwiftUI

struct WalkCard: View {
    var walk: WalkSuggestion
    var isDone: Bool
    var onDone: (Bool) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(AppleHealth.self) private var health: AppleHealth?

    /// The member's own goal for the day, as on Today's steps ring; at least
    /// this walk.
    private var dayGoal: Int { max(health?.stepsGoal ?? WalkSuggestion.dailySteps, walk.steps) }

    /// An iPad column wide enough that a full-width button would only
    /// stretch; inside the narrow Today pane the phone's layout fits.
    private var isRoomy: Bool { layout.isRegular && layout.containerWidth >= DS.Layout.formWidth }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isDone ? "checkmark" : "figure.walk")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isDone ? .white : DS.silver)
                    .frame(width: 40, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isDone ? ProgressTone.reached : DS.silver.opacity(0.08))
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isDone ? String(localized: "Walk done", comment: "Walk card: today's walk is ticked off")
                         : String(localized: "Next · Walk", comment: "Walk card, after a workout: what comes next, a walk"))
                        .trainFont(.detail)
                        .foregroundStyle(ProgressTone.text2)
                    Text("\(walk.steps) steps", comment: "Walk card: the suggested walk's steps, 3,000 to 5,000: 3,000 steps")
                        .trainFont(.section, digits: true)
                        .foregroundStyle(DS.silver)
                    Text(walk.detail)
                        .trainFont(.detail, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                }
                Spacer(minLength: 0)
            }

            if !isDone {
                Text("An easy-paced walk today keeps your weight-loss progress moving. Aim for \(dayGoal)+ steps across the whole day.",
                     comment: "Walk card; the day's steps: 8,000")
                    .trainFont(.detail)
                    .lineSpacing(3)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .dsReadable(480, alignment: .leading)
            }

            TrainWideButton(title: isDone ? String(localized: "Undo") : String(localized: "I've Done My Walk"),
                            prominent: !isDone) {
                onDone(!isDone)
            }
            .frame(width: isRoomy ? 220 : nil)
        }
        .padding(14)
        .trainCard()
    }
}
