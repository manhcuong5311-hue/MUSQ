//
//  FriendsBoard.swift
//  GymWorkout
//
//  This week's board (2026-11-28): me and my friends ranked by workouts
//  this week, then streak. Each friend row carries the one-tap nudge.
//
//  2026-12-07: the Threads look (the owner's pick "A · Threads đơn sắc"):
//  flat rows with hairlines, plain rank numbers, an ink goal ring and an
//  outlined Nudge button.
//

import SwiftUI

struct FriendsBoard: View {
    var nudged: Set<String>
    var onNudge: (Friend, FriendNudgeKind) -> Void
    var onOpen: (Friend) -> Void
    /// Opens the viewer on a friend's (or my) photo of the last 24 h.
    var onStory: ((FriendPhotoStory) -> Void)? = nil

    private var service: FriendsService { .shared }
    private var avatars: FriendsAvatarService { .shared }

    /// Where the hairline between rows starts: past the rank and avatar.
    private static let lineInset: CGFloat = DS.Metric.gutter + 18 + 12 + 44 + 12

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(service.board.enumerated()), id: \.element.id) { index, row in
                if index > 0 { FriendsHairline(inset: Self.lineInset) }
                if row.isMe {
                    FriendRow(rank: index + 1, emoji: row.emoji, photoPath: avatars.myPath, name: String(localized: "You"),
                              week: row.week, isMe: true,
                              story: FriendsPhotoRing.story(friendId: nil, isMe: true),
                              onStory: onStory)
                } else if let f = service.friend(row.id) {
                    FriendRow(rank: index + 1, emoji: f.emoji, photoPath: avatars.path(for: f.id, fallback: f.avatarPath),
                              name: f.displayName, week: f.week, isMe: false,
                              nudgedToday: nudged.contains(f.id),
                              onNudge: { kind in onNudge(f, kind) },
                              onOpen: { onOpen(f) },
                              story: FriendsPhotoRing.story(friendId: f.id, isMe: false),
                              onStory: onStory)
                }
            }
            FriendsHairline()
            Text("Week runs Monday to Sunday.")
                .font(.ui(13))
                .foregroundStyle(FriendsInk.fg2)
                .padding(.top, 14)
        }
        .padding(.top, 4)
    }
}

struct FriendRow: View {
    var rank: Int
    var emoji: String
    /// Their profile photo (FriendAvatar's `photoPath`); nil shows the emoji.
    var photoPath: String? = nil
    var name: String
    var week: FriendWeek
    var isMe: Bool
    var nudgedToday = false
    var onNudge: ((FriendNudgeKind) -> Void)? = nil
    var onOpen: (() -> Void)? = nil
    /// A photo from the last 24 h: the avatar gets its ring and opens it.
    var story: FriendPhotoStory? = nil
    var onStory: ((FriendPhotoStory) -> Void)? = nil

    static let kinds = FriendNudgeKind.allCases

    var body: some View {
        HStack(spacing: 12) {
            Text(rank, format: .number)
                .font(.ui(15, .semibold))
                .foregroundStyle(isMe ? FriendsInk.fg : FriendsInk.fg2)
                .monospacedDigit()
                .frame(width: 18)
            avatar
            Button {
                onOpen?()
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.ui(15, .semibold))
                            .foregroundStyle(FriendsInk.fg)
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Text(week.workouts == 1 ? String(localized: "1 workout")
                                 : String(localized: "\(week.workouts) workouts", comment: "Weekly board, workouts this week"))
                            if week.streak > 0 {
                                HStack(spacing: 4) {
                                    Text(verbatim: "·")
                                    Image(systemName: "flame")
                                        .font(.system(size: 11, weight: .medium))
                                    Text(week.streak, format: .number)
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(String(localized: "\(week.streak)-day streak"))
                            }
                        }
                        .font(.ui(14))
                        .foregroundStyle(FriendsInk.fg2)
                        .monospacedDigit()
                        .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    if let pct = week.goalPct {
                        FriendGoalRing(pct: pct)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(onOpen == nil)

            if let onNudge {
                nudgeButton(onNudge)
            }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.vertical, 10)
    }

    /// The avatar, ringed and tappable while there's a fresh photo.
    @ViewBuilder private var avatar: some View {
        if let story, let onStory {
            Button { onStory(story) } label: {
                FriendPhotoStoryAvatar(emoji: emoji, photoPath: photoPath, size: 44, story: story)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isMe ? String(localized: "Your photo", comment: "VoiceOver, my story in the stories row")
                                : String(localized: "Photo from \(name)", comment: "VoiceOver, a friend's photo"))
        } else {
            FriendAvatar(emoji: emoji, photoPath: photoPath, size: 44)
        }
    }

    /// Tap = "Time to train!"; hold = the four templates.
    private func nudgeButton(_ send: @escaping (FriendNudgeKind) -> Void) -> some View {
        Menu {
            ForEach(Self.kinds, id: \.self) { kind in
                Button(kind.message) { send(kind) }
            }
        } label: {
            Text(nudgedToday ? String(localized: "Nudged", comment: "Weekly board: the nudge button once this friend was nudged today (short)")
                 : String(localized: "Nudge"))
                .font(.ui(14, .semibold))
                .foregroundStyle(nudgedToday ? FriendsInk.fg2 : FriendsInk.fg)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(FriendsInk.line, lineWidth: 1))
                .contentShape(Rectangle())
        } primaryAction: {
            send(.train)
        }
        .tint(FriendsInk.fg)
        .fixedSize()
        .disabled(nudgedToday)
        .accessibilityLabel(nudgedToday ? String(localized: "Nudged today")
                            : String(localized: "Nudge \(name)", comment: "VoiceOver, the nudge button on a friend's row"))
        .accessibilityHint(String(localized: "Sends \"Time to train!\". Touch and hold for more."))
    }
}
