//
//  FriendsFeed.swift
//  GymWorkout
//
//  The Friends feed (2026-11-28): one card per summarised event, newest
//  first, with the fixed reaction bar. Pages of 30 from the server.
//
//  2026-12-07: FeedCard as a Threads post (the owner's pick "A · Threads
//  đơn sắc"): name and time on top, what happened under it, a small ink
//  badge on the avatar, the reactions as black-and-white icons.
//

import SwiftUI

struct FriendsFeed: View {
    private var service: FriendsService { .shared }

    var body: some View {
        LazyVStack(spacing: 10) {
            if service.feed.isEmpty && !service.feedLoaded {
                // The first page (and the post before it) is on its way.
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
            } else if service.feed.isEmpty {
                VStack(spacing: 8) {
                    Text("📭").font(.system(size: 40))
                    Text("Nothing here yet")
                        .font(.ui(17, .semibold))
                        .foregroundStyle(DS.silver)
                    Text("Workouts, water and streaks from you and your friends show up here.")
                        .font(.ui(14))
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
            }
            ForEach(service.feed, id: \.id) { item in
                FeedCard(item: item)
                    .onAppear {
                        if item.id == service.feed.last?.id, service.feedHasMore {
                            Task { await service.loadFeed(reset: false) }
                        }
                    }
            }
            if service.feedHasMore && !service.feed.isEmpty {
                ProgressView().padding(.vertical, 14)
            }
        }
    }
}

struct FeedCard: View {
    var item: FriendFeedItem

    private var service: FriendsService { .shared }

    private var isMe: Bool { item.friendId == "me" }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            FriendAvatar(emoji: item.emoji,
                         photoPath: FriendsAvatarService.shared.path(for: item.friendId, fallback: item.avatarPath),
                         size: 36)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: badge)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(FriendsInk.onFg)
                        .frame(width: 17, height: 17)
                        .background(Circle().fill(FriendsInk.fg))
                        .overlay(Circle().strokeBorder(DS.ink, lineWidth: 1.5))
                        .offset(x: 3, y: 3)
                        .accessibilityHidden(true)
                }
            VStack(alignment: .leading, spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.ui(15, .semibold))
                            .foregroundStyle(FriendsInk.fg)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(FriendsTime.short(item.createdDate))
                            .font(.ui(15))
                            .foregroundStyle(FriendsInk.fg2)
                    }
                    Text(headline)
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg)
                        .fixedSize(horizontal: false, vertical: true)
                    if let detail {
                        Text(detail)
                            .font(.ui(15))
                            .foregroundStyle(FriendsInk.fg2)
                    }
                }
                .accessibilityElement(children: .combine)
                FriendsReactionRow(counts: item.reactions, mine: item.myReaction) { e in
                    let mine = item.myReaction == e
                    Task { try? await service.react(item, emoji: mine ? nil : e) }
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 14)
        .padding(.bottom, 6)
    }

    private var name: String { isMe ? String(localized: "You") : item.displayName }

    /// What happened, without the name (it's on the line above).
    private var headline: String {
        let d = item.data
        switch item.eventKind {
        case .workout:
            if let title = workoutTitle {
                return String(localized: "Finished a workout · \(title)",
                              comment: "Feed, under the friend's name: the muscle groups trained, e.g. Chest and Triceps, or the workout's own title")
            }
            return String(localized: "Finished a workout", comment: "Feed, under the friend's name: a workout with no title")
        case .water:
            return String(localized: "Hit the water goal", comment: "Feed, under the friend's name")
        case .meals:
            let n = d.count ?? 0
            return String(localized: "Logged \(n) meals", comment: "Feed, under the friend's name: Logged 1 meal, Logged 3 meals")
        case .streak:
            let n = d.days ?? 0
            return String(localized: "On a \(n)-day streak", comment: "Feed, under the friend's name")
        case .pr:
            guard let ex = d.exercise else {
                return String(localized: "Set a PR on a lift", comment: "Feed, under the friend's name: a record on an exercise the post doesn't name")
            }
            return String(localized: "Set a PR on \(ex)", comment: "Feed, under the friend's name: Set a PR on Bench Press")
        case nil:
            return ""
        }
    }

    /// The groups in this reader's language when the keys came along,
    /// else the poster's English title.
    private var workoutTitle: String? {
        let groups = (item.data.groups ?? []).compactMap { MuscleGroup(rawValue: $0)?.title }
        if !groups.isEmpty { return groups.formatted(.list(type: .and)) }
        if let title = item.data.title, !title.isEmpty { return title }
        return nil
    }

    private var detail: String? {
        let d = item.data
        switch item.eventKind {
        case .workout:
            var parts: [String] = []
            if let m = d.minutes { parts.append(String(localized: "\(m) min", comment: "Feed, workout length")) }
            if let s = d.sets { parts.append(String(localized: "\(s) sets", comment: "Feed, sets in a workout")) }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        case .pr:
            guard let kg = d.kg else { return nil }
            return String(localized: "\(kg.formatted(.number.precision(.fractionLength(0...1)))) kg", comment: "Feed, a PR weight")
        default:
            return nil
        }
    }

    /// The ink badge on the avatar: what kind of thing happened.
    private var badge: String {
        switch item.eventKind {
        case .workout: return "dumbbell.fill"
        case .water: return "drop.fill"
        case .meals: return "fork.knife"
        case .streak: return "flame.fill"
        case .pr: return "trophy.fill"
        case nil: return "sparkles"
        }
    }
}

/// Grey rows while the first load runs.
struct FriendsLoadingPlaceholder: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { i in
                if i > 0 { FriendsHairline() }
                HStack(alignment: .top, spacing: 12) {
                    Circle().fill(FriendsInk.fill).frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        // Never read: redacted into grey bars.
                        Text(verbatim: "Someone").font(.ui(15, .semibold))
                        Text(verbatim: "Finished a workout").font(.ui(15))
                        Text(verbatim: "52 min · 18 sets").font(.ui(15))
                    }
                    Spacer()
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.vertical, 14)
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Loading"))
    }
}
