//
//  FriendsPhotoDetail.swift
//  GymWorkout
//
//  One photo check-in with its comments (2026-11-28): the photo, who and
//  when, caption and tag, reactions, then the comments, live while the
//  sheet is open. The input bar sits at the bottom (300 characters).
//  Touch and hold a comment: delete it (mine, or any on my post), report
//  it, or block its author (also someone who isn't the member's friend: a
//  friend of the poster). ⋯ on the post: delete (mine) or report. The
//  member's own post hidden after reports shows marked, can't take new
//  reactions or comments, and can still be deleted.
//
//  2026-12-07: as a Threads post in black and white (the owner's pick "A ·
//  Threads đơn sắc"): who and when, the caption, the photo, the reaction
//  icons, then the comments as replies; the ⋯ menu is the feed's
//  (`FriendsPhotoPostMenu`).
//

import SwiftUI

struct FriendsPhotoDetail: View {
    /// The post as it was when opened; the live one from the service wins.
    var initial: FriendPhotoPost

    static let commentLimit = 300

    private var photos: FriendsPhotoService { .shared }
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var sending = false
    @State private var toast: String?
    @State private var scroll = ScrollPosition(edge: .top)
    @State private var reportingComment: FriendPhotoComment?
    @State private var blockingComment: FriendPhotoComment?
    @FocusState private var inputFocused: Bool

    private var live: FriendPhotoPost? { photos.posts.first { $0.id == initial.id } }
    /// Gone from the live feed (deleted, expired, reported, unfriended).
    private var isGone: Bool { live == nil && (photos.loaded || photos.wasReported(initial.id)) }
    private var post: FriendPhotoPost { live ?? initial }
    private var comments: [FriendPhotoComment] {
        photos.comments(for: initial.id).filter { !$0.hidden }.sorted { ($0.createdDate ?? .distantPast) < ($1.createdDate ?? .distantPast) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if isGone {
                        gone
                            .padding(.horizontal, DS.Metric.gutter)
                    } else {
                        if post.hidden {
                            hiddenNotice
                                .padding(.horizontal, DS.Metric.gutter)
                                .padding(.bottom, 14)
                        }
                        meta
                            .padding(.horizontal, DS.Metric.gutter)
                        FriendsHairline()
                            .padding(.top, 6)
                        commentList
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 16)
                .friendsColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollPosition($scroll)
            .onChange(of: comments.count) { old, new in
                guard new > old else { return }
                // To the very end, once the new row has its place. Scrolling
                // to the row itself stopped at the keyboard, and the input bar
                // covered the comment just sent (2026-12-25).
                Task {
                    try? await Task.sleep(for: .milliseconds(60))
                    withAnimation(.easeOut(duration: 0.25)) { scroll.scrollTo(edge: .bottom) }
                }
            }
            .background(DS.ink.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isGone && !post.hidden { inputBar }
            }
            .overlay(alignment: .bottom) {
                if let toast {
                    FriendsToast(text: toast)
                        .padding(.bottom, 90)
                        .allowsHitTesting(false)
                }
            }
            .animation(.spring(duration: 0.3), value: toast)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .bold))
                    }
                    .accessibilityLabel(String(localized: "Close"))
                }
                if !isGone {
                    ToolbarItem(placement: .primaryAction) {
                        FriendsPhotoPostMenu(post: post, onToast: { toast = $0 }, onDeleted: { dismiss() })
                    }
                }
            }
        }
        .presentationBackground(DS.ink)
        .presentationDragIndicator(.visible)
        .onAppear { photos.listenComments(initial.id) }
        .onDisappear { photos.stopComments(initial.id) }
        .task(id: toast) {
            guard toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.2))
            toast = nil
        }
        .onChange(of: text) { _, new in
            if new.count > Self.commentLimit { text = String(new.prefix(Self.commentLimit)) }
        }
        .confirmationDialog(String(localized: "Report this comment?"),
                            isPresented: Binding(get: { reportingComment != nil },
                                                 set: { if !$0 { reportingComment = nil } }),
                            titleVisibility: .visible, presenting: reportingComment) { c in
            ForEach(FriendPhotoReportReason.allCases) { reason in
                Button(reason.title) { reportComment(c, reason) }
            }
        } message: { _ in
            Text("MUSQ reviews every report within 24 hours.")
        }
        .confirmationDialog(String(localized: "Block \(blockingComment?.displayName ?? "")?"),
                            isPresented: Binding(get: { blockingComment != nil },
                                                 set: { if !$0 { blockingComment = nil } }),
                            titleVisibility: .visible, presenting: blockingComment) { c in
            Button(String(localized: "Block"), role: .destructive) { blockAuthor(c) }
        } message: { _ in
            Text("You won't see each other's photos or comments, and they can't send you requests. They aren't told.")
        }
    }

    // MARK: - Parts

    private var photo: some View {
        // Capped at about 45% of the screen so the comments start on the
        // first screen (owner check 2026-11-28).
        Color.clear
            .aspectRatio(4 / 5, contentMode: .fit)
            .frame(maxHeight: 360)
            .overlay { FriendPhotoAsyncImage(post: post) }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(FriendsInk.hair, lineWidth: 0.5))
    }

    private var meta: some View {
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
                    Text(FriendsTime.short(post.createdDate))
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg2)
                    Spacer(minLength: 0)
                }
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
                photo
                    .padding(.top, 10)
                if !post.hidden {
                    FriendsPhotoReactionBar(post: post, onError: { toast = $0 })
                        .padding(.top, 8)
                }
            }
        }
    }

    private var hiddenNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "eye.slash")
                .font(.system(size: 14))
                .foregroundStyle(FriendsInk.fg)
            Text("Hidden after reports. Your friends can't see it while MUSQ reviews it. You can still delete it.")
                .font(.ui(14))
                .foregroundStyle(FriendsInk.fg2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(FriendsInk.hair, lineWidth: 1))
    }

    @ViewBuilder private var commentList: some View {
        let comments = comments
        if comments.isEmpty {
            Text(post.isMine ? String(localized: "No comments yet.")
                 : String(localized: "Be the first to comment.", comment: "Empty comments on a friend's photo"))
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(comments.enumerated()), id: \.element.id) { index, c in
                    if index > 0 { FriendsHairline(inset: DS.Metric.gutter + 44) }
                    commentRow(c).id(c.id)
                }
            }
        }
    }

    private func commentRow(_ c: FriendPhotoComment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // A commenter who isn't the member's friend has no photo here
            // (their id matches no copy): the emoji.
            FriendAvatar(emoji: c.emoji,
                         photoPath: FriendsAvatarService.shared.path(for: c.isMine ? "me" : c.authorId),
                         size: 32)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(c.isMine ? String(localized: "You") : c.displayName)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                        .lineLimit(1)
                    Text(FriendsTime.short(c.createdDate))
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg2)
                }
                Text(c.text)
                    .font(.ui(15))
                    .foregroundStyle(FriendsInk.fg)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .contextMenu {
            if photos.canDelete(c, on: post) {
                Button(role: .destructive) { deleteComment(c) } label: {
                    Label(String(localized: "Delete comment"), systemImage: "trash")
                }
            }
            if !c.isMine {
                Button { reportingComment = c } label: {
                    Label(String(localized: "Report comment"), systemImage: "exclamationmark.bubble")
                }
                Button(role: .destructive) { blockingComment = c } label: {
                    Label(String(localized: "Block \(c.displayName)"), systemImage: "hand.raised")
                }
            }
        }
    }

    @ViewBuilder private var gone: some View {
        let reported = photos.wasReported(initial.id)
        VStack(spacing: 10) {
            Image(systemName: reported ? "flag" : "photo")
                .font(.system(size: 24))
                .foregroundStyle(FriendsInk.fg)
                .frame(width: 60, height: 60)
                .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
                .padding(.bottom, 4)
                .accessibilityHidden(true)
            Text(reported ? String(localized: "Thanks for reporting") : String(localized: "This photo is gone"))
                .font(.ui(17, .semibold))
                .foregroundStyle(FriendsInk.fg)
            Text(reported
                 ? String(localized: "You won't see this photo any more. MUSQ reviews every report within 24 hours.")
                 : String(localized: "It was deleted, it expired, or it's no longer shared with you."))
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var inputBar: some View {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(alignment: .trailing, spacing: 4) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField(String(localized: "Add a comment"), text: $text, axis: .vertical)
                    .font(.ui(15))
                    .lineLimit(1...4)
                    .focused($inputFocused)
                    .tint(FriendsInk.fg)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .strokeBorder(FriendsInk.line, lineWidth: 1))
                Button(action: send) {
                    Group {
                        if sending {
                            ProgressView().tint(FriendsInk.onFg)
                        } else {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    .foregroundStyle(trimmed.isEmpty ? FriendsInk.fg2 : FriendsInk.onFg)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(trimmed.isEmpty ? FriendsInk.fill : FriendsInk.fg))
                }
                .buttonStyle(.plain)
                .disabled(trimmed.isEmpty || sending)
                .accessibilityLabel(String(localized: "Send"))
            }
            if text.count > Self.commentLimit - 50 {
                Text("\(text.count)/\(Self.commentLimit)")
                    .font(.ui(11.5, .medium))
                    .monospacedDigit()
                    .foregroundStyle(text.count >= Self.commentLimit ? FriendsInk.fg : FriendsInk.fg2)
                    .padding(.trailing, 52)
            }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        // Down through the home-indicator strip too, so comments never
        // show under the bar.
        .background(DS.ink.opacity(0.96).ignoresSafeArea(edges: .bottom))
    }

    // MARK: - Actions

    private func send() {
        let typed = text
        let body = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, !sending else { return }
        sending = true
        Task {
            defer { sending = false }
            do {
                _ = try await photos.addComment(post, text: body)
                // Only what was sent goes: what was typed after it while it
                // was on its way is the next comment (2026-12-25).
                if text.hasPrefix(typed) {
                    text = String(text.dropFirst(typed.count).drop(while: \.isWhitespace))
                }
            } catch {
                toast = friendsPhotoMessage(error)
            }
        }
    }

    private func deleteComment(_ c: FriendPhotoComment) {
        Task {
            do { try await photos.deleteComment(post, c) }
            catch { toast = friendsPhotoMessage(error) }
        }
    }

    private func blockAuthor(_ c: FriendPhotoComment) {
        Task {
            do {
                try await FriendsService.shared.block(commentAuthor: c, on: post)
                toast = String(localized: "Blocked \(c.displayName)")
            } catch {
                toast = friendsPhotoMessage(error)
            }
        }
    }

    private func reportComment(_ c: FriendPhotoComment, _ reason: FriendPhotoReportReason) {
        Task {
            do {
                try await photos.report(c, on: post, reason: reason)
                toast = String(localized: "Thanks — we'll take a look.")
            } catch {
                toast = friendsPhotoMessage(error)
            }
        }
    }
}
