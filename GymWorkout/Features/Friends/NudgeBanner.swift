//
//  NudgeBanner.swift
//  GymWorkout
//
//  The banner at the top of Friends when a nudge came in (2026-11-28):
//  "🔥 Lan: Time to train!" with Nudge back. The server marks nudges
//  delivered when the app fetches them; this only shows them.
//  2026-12-07: black and white, a hairline box (the Threads look).
//

import SwiftUI

struct NudgeBanner: View {
    var nudge: FriendNudge
    /// Nil when the sender isn't a friend any more (no Nudge back then).
    var onNudgeBack: (() -> Void)?
    var nudgedBack: Bool
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            FriendAvatar(emoji: nudge.fromEmoji,
                         photoPath: FriendsAvatarService.shared.path(for: nudge.fromId, fallback: nudge.fromAvatarPath),
                         size: 38)
            VStack(alignment: .leading, spacing: 1) {
                Text(nudge.fromName)
                    .font(.ui(15, .semibold))
                    .foregroundStyle(FriendsInk.fg)
                    .lineLimit(1)
                Text(nudge.kind.message)
                    .font(.ui(15))
                    .foregroundStyle(FriendsInk.fg)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let onNudgeBack {
                Button(action: onNudgeBack) {
                    Text(nudgedBack ? LocalizedStringKey("Sent") : LocalizedStringKey("Nudge back"))
                }
                .buttonStyle(FriendsButtonStyle(filled: !nudgedBack, height: 32, wide: false))
                .fixedSize()
                .disabled(nudgedBack)
            }
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(FriendsInk.fg2)
                    .frame(width: 22, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Dismiss"))
        }
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(FriendsInk.hair, lineWidth: 1))
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityElement(children: .contain)
    }
}
