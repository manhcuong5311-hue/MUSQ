//
//  FriendDetailSheet.swift
//  GymWorkout
//
//  One friend (2026-11-28): their week, the four nudges, mute, and the
//  safety actions (remove, block, report), each behind a confirmation.
//  2026-12-05: their profile photo, and "Inappropriate photo" among the
//  report reasons while they have one.
//  2026-12-07: a Threads profile in black and white (the owner's pick "A ·
//  Threads đơn sắc"): name and avatar side by side, plain stats, outlined
//  nudges, flat rows with hairlines; the confirmations stay the system's.
//

import SwiftUI

struct FriendDetailSheet: View {
    var friendId: String
    var nudged: Set<String>
    /// Sends the nudge; the last argument shows its result in this sheet.
    var onNudge: (Friend, FriendNudgeKind, @escaping (String) -> Void) -> Void
    /// A message for the Friends tab, shown once this sheet is gone.
    var onToast: (String) -> Void

    private var service: FriendsService { .shared }
    private var avatars: FriendsAvatarService { .shared }
    @Environment(\.dismiss) private var dismiss

    @State private var confirmRemove = false
    @State private var confirmBlock = false
    @State private var confirmReport = false
    @State private var error: String?
    /// This sheet's own toast (the tab's is hidden behind the sheet).
    @State private var toast: String?
    @State private var isReporting = false

    private var friend: Friend? { service.friend(friendId) }

    /// Their profile photo, when they have one the member may see.
    private func photoPath(_ f: Friend) -> String? { avatars.path(for: f.id, fallback: f.avatarPath) }

    var body: some View {
        Group {
            if let f = friend {
                content(f)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .overlay(alignment: .bottom) {
            if let toast {
                FriendsToast(text: toast)
                    .padding(.bottom, 24)
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(duration: 0.3), value: toast)
        .task(id: toast) {
            guard toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.2))
            toast = nil
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DS.ink)
    }

    private func content(_ f: Friend) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(f.displayName)
                            .font(.ui(24, .bold))
                            .tracking(-0.4)
                            .foregroundStyle(FriendsInk.fg)
                            .lineLimit(2)
                        Group {
                            if let last = f.lastActiveDate {
                                Text("Active \(last.formatted(.relative(presentation: .named)))",
                                     comment: "Friend detail: Active 2 hours ago")
                            } else if let since = f.sinceDate {
                                Text("Friends since \(since.formatted(date: .abbreviated, time: .omitted))")
                            }
                        }
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg2)
                    }
                    Spacer(minLength: 0)
                    FriendAvatar(emoji: f.emoji, photoPath: photoPath(f), size: 64)
                }
                .padding(.top, 28)

                HStack(alignment: .top, spacing: 16) {
                    // The labels take the number for their plural form; the
                    // number itself is the big one above them.
                    stat("\(f.week.workouts)", String(localized: "friendDetail.workoutsThisWeek", defaultValue: "\(f.week.workouts) workouts this week",
                                                      comment: "Friend detail: small label under a big number: how many workouts this friend did this week. The number shows above, so the forms leave it out: workout this week, workouts this week"))
                    stat("\(f.week.streak)", String(localized: "friendDetail.dayStreak", defaultValue: "\(f.week.streak) day streak",
                                                    comment: "Friend detail: small label under a big number: the days of this friend's streak. The number shows above, so the forms leave it out: day streak"))
                    if let pct = f.week.goalPct {
                        stat("\(pct)%", String(localized: "goal progress", comment: "Friend detail: small label under a big percentage: how much of the friend's goal is already reached (62% done, not 62% left)"))
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(nudged.contains(f.id) ? LocalizedStringKey("Nudged today") : LocalizedStringKey("Nudge"))
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(FriendRow.kinds, id: \.self) { kind in
                            Button {
                                onNudge(f, kind) { toast = $0 }
                            } label: {
                                Text(kind.message)
                                    .font(.ui(14, .semibold))
                                    .foregroundStyle(FriendsInk.fg)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.85)
                                    .padding(.horizontal, 8)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(FriendsInk.line, lineWidth: 1))
                                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .disabled(nudged.contains(f.id))
                            .opacity(nudged.contains(f.id) ? 0.35 : 1)
                        }
                    }
                }

                VStack(spacing: 0) {
                    FriendsHairline()
                    Toggle(isOn: Binding(
                        get: { f.muted },
                        set: { new in Task { await run { try await service.setMuted(f, new) } } })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mute nudges").font(.ui(15, .semibold)).foregroundStyle(FriendsInk.fg)
                            Text("You won't see nudges from \(f.displayName).")
                                .font(.ui(13)).foregroundStyle(FriendsInk.fg2)
                        }
                    }
                    .tint(FriendsInk.toggle)
                    .padding(.vertical, 12)
                    FriendsHairline()
                    safetyRow(String(localized: "Remove friend"), "person.badge.minus") { confirmRemove = true }
                    FriendsHairline(inset: 36)
                    safetyRow(String(localized: "Block"), "hand.raised") { confirmBlock = true }
                    FriendsHairline(inset: 36)
                    safetyRow(String(localized: "Report"), "exclamationmark.bubble") { confirmReport = true }
                        .disabled(isReporting)
                    FriendsHairline()
                }

                if let error {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.ui(14, .medium))
                        .foregroundStyle(FriendsInk.fg)
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 24)
            .friendsColumn()
        }
        .confirmationDialog(String(localized: "Remove \(f.displayName)?"), isPresented: $confirmRemove, titleVisibility: .visible) {
            Button(String(localized: "Remove"), role: .destructive) {
                Task { await run(done: String(localized: "Removed \(f.displayName)")) { try await service.remove(f) } }
            }
        } message: {
            Text("You'll stop seeing each other's activity. You can add them again later.")
        }
        .confirmationDialog(String(localized: "Block \(f.displayName)?"), isPresented: $confirmBlock, titleVisibility: .visible) {
            Button(String(localized: "Block"), role: .destructive) {
                Task { await run(done: String(localized: "Blocked \(f.displayName)")) { try await service.block(f) } }
            }
        } message: {
            Text("They're removed and can't send you requests or nudges again.")
        }
        .confirmationDialog(String(localized: "Report \(f.displayName)?"), isPresented: $confirmReport, titleVisibility: .visible) {
            ForEach(FriendReportReason.offered(hasPhoto: photoPath(f) != nil)) { reason in
                Button(reason.title) { report(f, reason) }
            }
        } message: {
            Text("MUSQ reviews every report within 24 hours. To stop seeing them too, block them.")
        }
    }

    /// Sends the report, then closes the sheet with the thanks on the tab
    /// (an error stays here).
    private func report(_ f: Friend, _ reason: FriendReportReason) {
        guard !isReporting else { return }
        isReporting = true
        error = nil
        Task {
            defer { isReporting = false }
            do {
                try await service.report(f, reason: reason)
                onToast(String(localized: "Thanks — we'll take a look."))
                dismiss()
            } catch {
                self.error = friendsMessage(error)
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.ui(20, .semibold))
                .foregroundStyle(FriendsInk.fg)
                .monospacedDigit()
            Text(label)
                .font(.ui(13))
                .foregroundStyle(FriendsInk.fg2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func safetyRow(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 16))
                    .frame(width: 24)
                Text(title).font(.ui(15))
                Spacer()
            }
            .foregroundStyle(FriendsInk.fg)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func run(done: String? = nil, _ work: () async throws -> Void) async {
        error = nil
        do {
            try await work()
            if let done {
                onToast(done)
                dismiss()
            }
        } catch {
            self.error = friendsMessage(error)
        }
    }
}
