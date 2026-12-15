//
//  FriendsPhotoComponents.swift
//  GymWorkout
//
//  Pieces the Friends photo check-ins share (2026-11-28): the avatar with
//  a 24 h story ring, the reaction bar of a photo, the bottom camera buttons, the requests
//  that open the viewer and the post detail, and the error line.
//  Photos are only ever shown to friends; nothing here reads Apple Health.
//
//  2026-12-07: black and white (the owner's pick "A · Threads đơn sắc"):
//  ink story rings, the reactions as icons (🔥 flame, 💪 dumbbell, 👏 hands,
//  ❤️ heart; filled when they're mine), a flat camera button, and the ⋯
//  menu a photo carries in the feed and in its detail.
//

import SwiftUI

// MARK: - Story ring

/// The 24 h ring: who has a fresh photo, and the row's order.
enum FriendsPhotoRing {
    static func isFresh(_ story: FriendPhotoStory?) -> Bool {
        story?.posts.contains { $0.isStory() && !$0.hidden } ?? false
    }

    /// The fresh story of a friend (opaque friend id), or mine.
    @MainActor static func story(friendId: String?, isMe: Bool) -> FriendPhotoStory? {
        let s = FriendsPhotoService.shared.stories.first {
            isMe ? $0.isMine : (!$0.isMine && $0.authorId == friendId)
        }
        return isFresh(s) ? s : nil
    }

    /// The row's order: mine first, then friends not seen yet, newest first.
    @MainActor static func ordered() -> [FriendPhotoStory] {
        let fresh = FriendsPhotoService.shared.stories.filter { isFresh($0) }
        let mine = fresh.filter(\.isMine)
        let others = fresh.filter { !$0.isMine }.sorted {
            if $0.hasUnseen != $1.hasUnseen { return $0.hasUnseen }
            return ($0.latest?.createdDate ?? .distantPast) > ($1.latest?.createdDate ?? .distantPast)
        }
        return mine + others
    }
}

/// The emoji avatar (or profile photo), with an ink ring while its owner
/// has a photo not seen yet (and on mine), a thin grey one once seen; no
/// ring 24 h after the photo.
struct FriendPhotoStoryAvatar: View {
    var emoji: String
    /// Their profile photo (FriendAvatar's `photoPath`); nil shows the emoji.
    var photoPath: String? = nil
    var size: CGFloat = 44
    var story: FriendPhotoStory?

    private var ringWidth: CGFloat { size >= 56 ? 2 : 1.75 }
    /// The space between the ring and the picture.
    private static let gap: CGFloat = 2.5

    var body: some View {
        if let story, FriendsPhotoRing.isFresh(story) {
            let bright = story.isMine || story.hasUnseen
            FriendAvatar(emoji: emoji, photoPath: photoPath, size: size - (ringWidth + Self.gap) * 2)
                .frame(width: size, height: size)
                .overlay {
                    Circle().strokeBorder(bright ? FriendsInk.fg : FriendsInk.fg2.opacity(0.5),
                                          lineWidth: bright ? ringWidth : 1)
                }
        } else {
            FriendAvatar(emoji: emoji, photoPath: photoPath, size: size)
        }
    }
}

// MARK: - Reactions

/// The reactions as black-and-white icons (2026-12-07), filled when they're
/// the member's. The server keeps the emoji; an emoji with no icon shows as
/// itself.
enum FriendsReactionIcon {
    private static let symbols: [String: String] = [
        "🔥": "flame", "💪": "dumbbell", "👏": "hands.clap", "❤️": "heart", "❤": "heart",
    ]

    static func symbol(for emoji: String, filled: Bool) -> String? {
        symbols[emoji].map { filled ? $0 + ".fill" : $0 }
    }
}

/// A post's reactions in a row of icons with their counts, Threads style,
/// and the comment count after them when there's a way to the comments.
/// One reaction per person: `onReact` gets the emoji tapped (the caller
/// toggles).
struct FriendsReactionRow: View {
    var counts: [String: Int]
    var mine: String?
    var comments: Int? = nil
    var onReact: (String) -> Void
    var onComments: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 2) {
            ForEach(FriendsCatalog.reactions, id: \.self) { e in
                reaction(e)
            }
            if let comments, let onComments {
                Button(action: onComments) {
                    item(symbol: "bubble.left", emoji: "", count: comments, strong: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(comments == 1 ? String(localized: "1 comment")
                                    : String(localized: "\(comments) comments", comment: "VoiceOver, comments on a friend's photo"))
            }
            Spacer(minLength: 0)
        }
        // Each icon's tap area reaches 8 pt past it: the first icon lines
        // up with the text above.
        .padding(.leading, -8)
    }

    private func reaction(_ e: String) -> some View {
        let count = counts[e] ?? 0
        let isMine = mine == e
        return Button {
            onReact(e)
        } label: {
            item(symbol: FriendsReactionIcon.symbol(for: e, filled: isMine), emoji: e, count: count, strong: isMine)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isMine)
        .accessibilityLabel(String(localized: "React \(e), \(count)", comment: "VoiceOver, a reaction button and its count"))
        .accessibilityAddTraits(isMine ? .isSelected : [])
    }

    private func item(symbol: String?, emoji: String, count: Int, strong: Bool) -> some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 18))
                    .symbolEffect(.bounce, value: strong)
            } else {
                Text(emoji).font(.system(size: 16))
            }
            if count > 0 {
                Text("\(count)")
                    .font(.ui(13, strong ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(strong ? FriendsInk.fg : FriendsInk.fg2)
            }
        }
        .foregroundStyle(FriendsInk.fg)
        .padding(.horizontal, 8)
        .frame(minWidth: 36, minHeight: 36)
        .contentShape(Rectangle())
    }
}

/// A photo's reactions (🔥 💪 👏 ❤️ as icons), one per person, toggled,
/// and its comment count when `onComments` opens them.
struct FriendsPhotoReactionBar: View {
    var post: FriendPhotoPost
    var onComments: (() -> Void)? = nil
    var onError: (String) -> Void = { _ in }

    var body: some View {
        FriendsReactionRow(counts: post.reactions, mine: post.myReaction,
                           comments: onComments == nil ? nil : post.commentCount,
                           onReact: react, onComments: onComments)
    }

    private func react(_ e: String) {
        let mine = post.myReaction == e
        Task {
            do { try await FriendsPhotoService.shared.react(post, emoji: mine ? nil : e) }
            catch { onError(friendsPhotoMessage(error)) }
        }
    }
}

/// The workout tag on a photo: "Chest day · 25 min" after a dumbbell, in
/// grey; a chip with a remove button in the composer.
struct FriendsPhotoTagChip: View {
    var text: String
    var onRemove: (() -> Void)? = nil

    var body: some View {
        if let onRemove {
            HStack(spacing: 6) {
                label
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(FriendsInk.fg2)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Remove workout tag"))
            }
            .padding(.leading, 12)
            .padding(.trailing, 4)
            .frame(height: 32)
            .overlay(Capsule().strokeBorder(FriendsInk.line, lineWidth: 1))
        } else {
            label
        }
    }

    private var label: some View {
        HStack(spacing: 5) {
            Image(systemName: "dumbbell")
                .font(.system(size: 11))
            Text(text)
                .font(.ui(14))
                .lineLimit(1)
        }
        .foregroundStyle(FriendsInk.fg2)
    }
}

// MARK: - Camera button

/// Camera (big, filled like every main action here) and library (small
/// square), side by side.
struct FriendsPhotoBottomButtons: View {
    var onCamera: () -> Void
    var onLibrary: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onCamera) {
                HStack(spacing: 8) {
                    Image(systemName: "camera")
                        .font(.system(size: 17, weight: .medium))
                    Text("Share a photo")
                }
            }
            .buttonStyle(FriendsPrimaryButtonStyle())
            Button(action: onLibrary) {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 18))
                    .foregroundStyle(FriendsInk.fg)
                    .frame(width: 50, height: 50)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(FriendsInk.line, lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Choose from library"))
        }
    }
}

// MARK: - A photo's ⋯ menu

/// ⋯ on a photo, in the feed and in its detail: Delete (the member's own,
/// after a confirmation) or Report (with a reason). Results go to
/// `onToast`; `onDeleted` runs once the photo is gone.
struct FriendsPhotoPostMenu: View {
    var post: FriendPhotoPost
    var onToast: (String) -> Void
    var onDeleted: () -> Void = {}

    private var photos: FriendsPhotoService { .shared }

    @State private var confirmDelete = false
    @State private var reporting = false

    var body: some View {
        Menu {
            if post.isMine {
                Button(role: .destructive) { confirmDelete = true } label: {
                    Label(String(localized: "Delete photo"), systemImage: "trash")
                }
            } else {
                Button { reporting = true } label: {
                    Label(String(localized: "Report photo"), systemImage: "exclamationmark.bubble")
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(FriendsInk.fg2)
                .frame(width: 34, height: 28)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(String(localized: "More options"))
        .confirmationDialog(String(localized: "Delete this photo?"), isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button(String(localized: "Delete"), role: .destructive) { delete() }
        } message: {
            Text("It's removed for your friends too, with its comments.")
        }
        .confirmationDialog(String(localized: "Report this photo?"), isPresented: $reporting,
                            titleVisibility: .visible) {
            ForEach(FriendPhotoReportReason.allCases) { reason in
                Button(reason.title) { report(reason) }
            }
        } message: {
            Text("MUSQ reviews every report within 24 hours.")
        }
    }

    private func delete() {
        Task {
            do {
                try await photos.delete(post)
                onDeleted()
            } catch {
                onToast(friendsPhotoMessage(error))
            }
        }
    }

    private func report(_ reason: FriendPhotoReportReason) {
        Task {
            do {
                try await photos.report(post, reason: reason)
                onToast(String(localized: "Thanks — we'll take a look."))
            } catch {
                onToast(friendsPhotoMessage(error))
            }
        }
    }
}

// MARK: - Requests

/// What the full-screen viewer walks through: each person's photos of the
/// last 24 h, story after story, starting at one of them.
struct FriendsPhotoViewerRequest: Identifiable {
    let id = UUID()
    var stories: [FriendPhotoStory]
    var start: Int
}

/// A post opened with its comments. Holds a copy so the sheet still has
/// something to show if the post goes away while it's open.
struct FriendsPhotoDetailRequest: Identifiable {
    var id: String { post.id }
    var post: FriendPhotoPost
}

/// Where a new photo comes from.
enum FriendsPhotoSource: Identifiable {
    case camera, library
    var id: Self { self }
}

/// The screen's line for a failed photo call.
@MainActor func friendsPhotoMessage(_ error: Error) -> String {
    if let e = error as? FriendsPhotoError { return e.message }
    if let e = error as? FriendsError { return e.message }
    return String(localized: "Friends can't be reached right now.", comment: "Friends error")
}
