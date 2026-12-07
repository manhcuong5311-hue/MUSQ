//
//  FriendsPhotoStories.swift
//  GymWorkout
//
//  The stories row at the top of the Friends feed (2026-11-28): me first
//  with a + to post, then each friend with a photo in the last 24 h,
//  a gradient ring until seen, grey after. Tap = full-screen viewer.
//  2026-12-07: black and white: an ink ring until seen, a thin grey one
//  after, an ink + on mine (the owner's pick "A · Threads đơn sắc").
//

import SwiftUI

struct FriendsPhotoStories: View {
    var myEmoji: String
    var onPost: () -> Void
    var onOpen: ([FriendPhotoStory], Int) -> Void

    private var photos: FriendsPhotoService { .shared }
    private var avatars: FriendsAvatarService { .shared }

    var body: some View {
        let stories = FriendsPhotoRing.ordered()
        let mine = stories.first(where: \.isMine)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                meTile(mine, all: stories)
                ForEach(Array(stories.enumerated()), id: \.element.authorId) { index, story in
                    if !story.isMine {
                        tile(story) { onOpen(stories, index) }
                    }
                }
            }
            .padding(.vertical, 2)
            .padding(.horizontal, DS.Metric.gutter)
        }
        .scrollClipDisabled()
    }

    private func meTile(_ mine: FriendPhotoStory?, all: [FriendPhotoStory]) -> some View {
        VStack(spacing: 6) {
            Button {
                if let mine, let i = all.firstIndex(where: { $0.authorId == mine.authorId && $0.isMine }) {
                    onOpen(all, i)
                } else {
                    onPost()
                }
            } label: {
                FriendPhotoStoryAvatar(emoji: myEmoji, photoPath: avatars.myPath, size: 64, story: mine)
            }
            .buttonStyle(.plain)
            .overlay(alignment: .bottomTrailing) {
                Button(action: onPost) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(FriendsInk.onFg)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(FriendsInk.fg))
                        .overlay(Circle().strokeBorder(DS.ink, lineWidth: 2))
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .offset(x: 6, y: 6)
                .accessibilityLabel(String(localized: "Share a photo"))
            }
            .accessibilityLabel(mine == nil ? String(localized: "Share a photo")
                                : String(localized: "Your photo", comment: "VoiceOver, my story in the stories row"))
            Text("You")
                .font(.ui(12, .medium))
                .foregroundStyle(FriendsInk.fg)
        }
        .frame(width: 72)
    }

    private func tile(_ story: FriendPhotoStory, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            VStack(spacing: 6) {
                FriendPhotoStoryAvatar(emoji: story.emoji, photoPath: avatars.path(for: story.authorId),
                                       size: 64, story: story)
                Text(story.displayName)
                    .font(.ui(12, story.hasUnseen ? .medium : .regular))
                    .foregroundStyle(story.hasUnseen ? FriendsInk.fg : FriendsInk.fg2)
                    .lineLimit(1)
            }
            .frame(width: 72)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(story.hasUnseen
            ? String(localized: "New photo from \(story.displayName)", comment: "VoiceOver, a story not seen yet")
            : String(localized: "Photo from \(story.displayName)", comment: "VoiceOver, a friend's photo"))
    }
}
