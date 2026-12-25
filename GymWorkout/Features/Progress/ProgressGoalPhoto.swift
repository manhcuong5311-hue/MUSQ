//
//  ProgressGoalPhoto.swift
//  GymWorkout
//
//  The goal photo on the Progress tab (2026-12-23): a row under the front
//  page's tiles, and a card on the weight page. Both open the goal, or its
//  setup, through the tab's `GoalLauncher`.
//

import SwiftUI

/// What the row and the card say, and the picture they show.
private struct GoalPhotoWords {
    let photo: UIImage?
    let hasGoal: Bool
    /// "Free" while the first photo is; "Premium" once a new one needs a
    /// plan. None once there's a goal, or with a plan.
    let tag: String?
    /// "34% of the way".
    let progress: String?

    init(store: WorkoutStore, purchases: Purchases) {
        let goals = GoalStore.shared
        photo = goals.photo
        hasGoal = goals.hasGoal
        tag = hasGoal || purchases.isPremium ? nil
            : AIService.shared.freeGoalPhotoUsed == true ? "Premium"
            : String(localized: "progress.goalPhoto.free", defaultValue: "Free", comment: "Progress: a small tag, the first goal photo costs nothing")
        guard let state = goals.progress(profile: store.profile, experience: store.experience, trainedDays: store.trainedDays) else {
            progress = nil
            return
        }
        progress = GoalWords.isMeasured(state)
            ? String(localized: "\(GoalWords.percent(GoalWords.shownFraction(state))) of the way",
                     comment: "Progress: how far along the goal photo's goal is: 34% of the way")
            : state.look.summary
    }
}

/// The front page's last row.
struct ProgressGoalRow: View {
    let open: () -> Void

    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(\.dsLayout) private var layout

    var body: some View {
        let words = GoalPhotoWords(store: store, purchases: purchases)
        Button(action: open) {
            HStack(spacing: 14) {
                GoalPhotoPicture(photo: words.photo, icon: 25)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: ProgressNames.goalPhoto)
                        .font(.ui(layout.value(16, 17), .semibold))
                        .foregroundStyle(DS.silver)
                    Text(verbatim: words.progress
                         ?? String(localized: "See yourself at your goal", comment: "Progress, goal photo row: what the photo shows; one short line, 24 characters at most"))
                        .font(.ui(layout.value(13, 14)))
                        .foregroundStyle(ProgressTone.text2)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if let tag = words.tag { ProgressTag(text: tag) }
                ProgressChevron()
            }
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .frame(maxWidth: .infinity, minHeight: 76)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .progressCard()
        .dsHover(.highlight, radius: 22)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// The weight page's card.
struct ProgressGoalCard: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    /// The Progress tab's own: its sheets hang above every page.
    @Environment(GoalLauncher.self) private var launcher: GoalLauncher?

    var body: some View {
        if let launcher, GoalPhotoCard.isAvailable(for: store.profile) {
            let words = GoalPhotoWords(store: store, purchases: purchases)
            Button { launcher.open(profile: store.profile, purchases: purchases, paywall: paywall) } label: {
                HStack(spacing: 16) {
                    GoalPhotoPicture(photo: words.photo, icon: 38)
                        .frame(width: 84, height: 104)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: words.hasGoal
                             ? String(localized: "Your goal")
                             : String(localized: "You at your goal", comment: "Progress, weight page: the goal photo card's title; the picture shows the user at their goal"))
                            .font(.ui(17, .semibold))
                            .foregroundStyle(DS.silver)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(verbatim: words.progress
                             ?? String(localized: "Made from your photo", comment: "Progress, weight page: under “You at your goal”; the goal photo is made from the user's own photo"))
                            .font(.ui(14))
                            .foregroundStyle(ProgressTone.text2)
                            .fixedSize(horizontal: false, vertical: true)
                        if let tag = words.tag { ProgressTag(text: tag).padding(.top, 3) }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    ProgressChevron()
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            .progressCard()
            .dsHover(.highlight, radius: 22)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
        }
    }
}

/// The photo, or a lifter where it will be.
private struct GoalPhotoPicture: View {
    let photo: UIImage?
    let icon: CGFloat

    @Environment(\.dsLayout) private var layout

    var body: some View {
        Group {
            if let photo {
                Color.clear.overlay { Image(uiImage: photo).resizable().scaledToFill() }.clipped()
            } else {
                // The iPad has no green but what is a result (owner, 2026-12-23).
                let quiet = layout.isRegular || DS.isPad
                (quiet ? ProgressTone.track : ProgressTone.mist)
                    .overlay {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.system(size: icon, weight: .regular))
                            .foregroundStyle(quiet ? DS.silver : ProgressTone.reached)
                    }
            }
        }
        .accessibilityHidden(true)
    }
}

/// "Free", outlined.
private struct ProgressTag: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.ui(11, .bold))
            .foregroundStyle(DS.silver)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .overlay(Capsule().strokeBorder(DS.silver, lineWidth: 1.2))
            .fixedSize()
    }
}
