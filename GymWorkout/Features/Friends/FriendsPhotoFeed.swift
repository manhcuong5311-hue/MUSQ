//
//  FriendsPhotoFeed.swift
//  GymWorkout
//
//  The Friends feed with photo check-ins (2026-11-28): the stories row,
//  then photo cards and the activity cards (FeedCard) mixed newest first.
//  Photos arrive live from FriendsPhotoService's listener; activity
//  events still page in 30 at a time from FriendsService.
//
//  2026-12-07: the Threads look (the owner's pick "A · Threads đơn sắc"):
//  edge-to-edge rows with hairlines between them, the photo under the
//  name and caption, reactions as black-and-white icons.
//

import SwiftUI

struct FriendsPhotoFeed: View {
    var myEmoji: String
    var onPost: () -> Void
    var onOpenStory: ([FriendPhotoStory], Int) -> Void
    var onOpenPost: (FriendPhotoPost) -> Void
    var onToast: (String) -> Void

    private var service: FriendsService { .shared }
    private var photos: FriendsPhotoService { .shared }

    private enum Entry: Identifiable {
        case photo(FriendPhotoPost)
        case event(FriendFeedItem)

        var id: String {
            switch self {
            case .photo(let p): return "p-" + p.id
            case .event(let e): return "e-" + e.id
            }
        }

        var date: Date {
            switch self {
            case .photo(let p): return p.createdDate ?? .distantPast
            case .event(let e): return e.createdDate ?? .distantPast
            }
        }
    }

    /// Photos and events by time. While older events are still to page in,
    /// photos older than the last loaded event wait, so they don't sit at
    /// the bottom above events that come later.
    private var entries: [Entry] {
        let now = Date.now
        // The member's own post hidden after reports stays, marked.
        var posts = photos.posts.filter { (!$0.hidden || $0.isMine) && !$0.isExpired(now: now) }
        if service.feedHasMore, let oldest = service.feed.compactMap(\.createdDate).min() {
            posts = posts.filter { ($0.createdDate ?? .distantPast) >= oldest }
        }
        let all = posts.map(Entry.photo) + service.feed.map(Entry.event)
        return all.sorted { $0.date > $1.date }
    }

    var body: some View {
        let entries = entries
        LazyVStack(alignment: .leading, spacing: 0) {
            FriendsPhotoStories(myEmoji: myEmoji, onPost: onPost, onOpen: onOpenStory)
                .padding(.vertical, 14)
            FriendsHairline()

            if entries.isEmpty && !service.feedLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
            } else if entries.isEmpty {
                emptyState
            }
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                if index > 0 { FriendsHairline() }
                switch entry {
                case .photo(let post):
                    FriendsPhotoCard(post: post,
                                     onOpen: { onOpenPost(post) },
                                     onToast: onToast)
                case .event(let item):
                    FeedCard(item: item)
                        .onAppear {
                            if item.id == service.feed.last?.id, service.feedHasMore {
                                Task { await service.loadFeed(reset: false) }
                            }
                        }
                }
            }
            if !entries.isEmpty { FriendsHairline() }
            if service.feedHasMore && !service.feed.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "camera")
                .font(.system(size: 26))
                .foregroundStyle(FriendsInk.fg)
                .frame(width: 60, height: 60)
                .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
                .padding(.bottom, 4)
                .accessibilityHidden(true)
            Text("Nothing here yet")
                .font(.ui(17, .semibold))
                .foregroundStyle(FriendsInk.fg)
            Text("Share a gym photo. Your friends' photos and workouts show up here.")
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.vertical, 36)
    }
}

/// A photo check-in in the feed, as a Threads post: avatar, name and time
/// (⋯ reports or deletes it), the caption and workout tag, the photo, then
/// the reactions and the comment count.
struct FriendsPhotoCard: View {
    var post: FriendPhotoPost
    var onOpen: () -> Void
    var onToast: (String) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            FriendAvatar(emoji: post.emoji,
                         photoPath: FriendsAvatarService.shared.path(for: post.isMine ? "me" : post.authorId),
                         size: 36)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(post.isMine ? String(localized: "You") : post.displayName)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text(FriendsTime.short(post.createdDate))
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg2)
                    FriendsPhotoPostMenu(post: post, onToast: onToast)
                        .padding(.trailing, -8)
                }
                .frame(height: 22)
                if let caption = post.caption, !caption.isEmpty {
                    Text(caption)
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let tag = post.tag, !tag.isEmpty {
                    FriendsPhotoTagChip(text: tag)
                        .padding(.top, 2)
                }
                Button(action: onOpen) {
                    Color.clear
                        .aspectRatio(4 / 5, contentMode: .fit)
                        .overlay { FriendPhotoAsyncImage(post: post) }
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(FriendsInk.hair, lineWidth: 0.5))
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityHint(String(localized: "Opens the photo and its comments"))
                .padding(.top, 10)

                if post.hidden {
                    Label(String(localized: "Hidden after reports. Only you can see it."), systemImage: "eye.slash")
                        .font(.ui(14))
                        .foregroundStyle(FriendsInk.fg2)
                        .padding(.top, 12)
                } else {
                    FriendsPhotoReactionBar(post: post, onComments: onOpen, onError: onToast)
                        .padding(.top, 8)
                }
            }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 14)
        .padding(.bottom, post.hidden ? 14 : 6)
    }
}
