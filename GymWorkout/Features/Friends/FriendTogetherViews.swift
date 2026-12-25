//
//  FriendTogetherViews.swift
//  GymWorkout
//
//  "Training together" on Train and over the app (2026-12-14):
//  - `FriendsDayLine`: under the day's heading, who trains that day too, or
//    is training right now, with a one-tap cheer;
//  - `FriendsTogetherLine`: once the workout is done, "You and Alex trained
//    chest today";
//  - `FriendsTrainingAsk`: the one question before anything is shared;
//  - `FriendsTodayMenu`: hide today from friends, beside the day's title;
//  - `FriendCheerPopup`: a friend's cheer, popping up over any screen.
//

import SwiftUI

// MARK: - The day's line

struct FriendsDayLine: View {
    var day: Date
    /// What the member trains that day.
    var mine: [MuscleGroup]

    @Environment(WorkoutStore.self) private var store
    @State private var error: String?

    private var service: FriendsTrainingService { .shared }

    var body: some View {
        let isToday = Calendar.current.isDateInToday(day)
        let live = isToday ? service.liveNow() : []
        let people = live.isEmpty ? service.presence(on: day, groups: mine) : live
        let meTraining = FriendsTrainingSnapshot.running(in: store.sessions) != nil
        if let text = FriendPresenceText.day(people, on: day, mine: mine, meTraining: meTraining) {
            HStack(spacing: 12) {
                FriendPresenceButton(people: people, size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(text)
                        .trainFont(.body, .semibold)
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    if let detail = error ?? detail(live) {
                        Text(detail)
                            .trainFont(.detail)
                            .foregroundStyle(ProgressTone.text2)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if isToday { cheerButton(people) }
            }
            .padding(.leading, 11)
            .padding(.trailing, 6)
            .padding(.vertical, 9)
            .trainCard(radius: 18)
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
            .task(id: error) {
                guard error != nil else { return }
                do { try await Task.sleep(for: .seconds(4)) } catch { return }
                self.error = nil
            }
        }
    }

    /// One friend training now: what they're on and for how long.
    private func detail(_ live: [FriendPresence]) -> String? {
        guard live.count == 1, let person = live.first else { return nil }
        let text = FriendPresenceText.detail(person)
        guard let since = person.since else { return text }
        let minutes = max(1, Int(Date().timeIntervalSince(since) / 60))
        return text + " · " + String(localized: "\(minutes) min", comment: "How long a friend has been training: 24 min")
    }

    /// 👏 to everyone on the line, one tap.
    private func cheerButton(_ people: [FriendPresence]) -> some View {
        let sent = people.allSatisfy { service.cheered[$0.id] != nil }
        return Button {
            Task {
                do {
                    try await service.sendCheer(to: people.filter { service.cheered[$0.id] == nil }.map(\.friend), emoji: "👏")
                } catch {
                    self.error = friendsMessage(error)
                }
            }
        } label: {
            Image(systemName: sent ? "hands.clap.fill" : "hands.clap")
                .font(.system(size: 18))
                .foregroundStyle(DS.silver)
                .symbolEffect(.bounce, value: sent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Sent once; not `disabled`, which would grey the filled hands.
        .allowsHitTesting(!sent)
        .sensoryFeedback(.impact(weight: .light), trigger: sent)
        .accessibilityLabel(String(localized: "Cheer"))
        .accessibilityValue(sent ? String(localized: "Sent") : "")
    }
}

// MARK: - After the workout

/// "You and Alex trained chest today", with both faces. Nothing when no
/// friend trained the same.
struct FriendsTogetherLine: View {
    /// What the workout trained.
    var groups: [MuscleGroup]

    var body: some View {
        let people = FriendsTrainingService.shared.presence(on: Date(), groups: groups).filter { $0.phase != .planned }
        if !people.isEmpty, let me = FriendsService.shared.me {
            HStack(spacing: 10) {
                HStack(spacing: -7) {
                    FriendMyAvatar(emoji: me.emoji, size: 28)
                        .background(Circle().fill(DS.ink).padding(-2))
                        .zIndex(1)
                    FriendPresenceButton(people: people, size: 28)
                }
                Text(text(people))
                    .trainFont(.detail, .semibold)
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func text(_ people: [FriendPresence]) -> String {
        let common = BodyPart.of(groups).filter { part in people.allSatisfy { BodyPart.of($0.groups).contains(part) } }
        guard AppLanguage.isReviewed else { return listText(people, common) }
        let who = FriendPresenceText.names(people)
        // Several names bring their own "and": "You, Alex and Minh …".
        if common.isEmpty {
            return people.count == 1
                ? String(localized: "You and \(who) trained today", comment: "After a workout: one friend who trained today as well")
                : String(localized: "You, \(who) trained today", comment: "After a workout: several friends who trained today as well, as a list with its own “and”: You, Alex and Minh trained today")
        }
        let parts = BodyPart.text(common)
        return people.count == 1
            ? String(localized: "You and \(who) trained \(parts) today", comment: "After a workout, one friend, then the body part both trained: You and Alex trained chest today")
            : String(localized: "You, \(who) trained \(parts) today", comment: "After a workout, several friends as a list with its own “and”, then the body part they all trained: You, Alex and Minh trained chest today")
    }

    /// The line in the languages after English and Vietnamese (2026-12-15):
    /// "You" is one name of the list, so the language's own list format
    /// joins them all ("You, Alex and Minh", "あなた、Alex、Minh"). English
    /// and Vietnamese keep the lines above, checked on screen.
    private func listText(_ people: [FriendPresence], _ common: [BodyPart]) -> String {
        let you = String(localized: "friends.together.you", defaultValue: "You",
                         comment: "The member, as the first name of a list of people who trained the same today: You, Alex and Minh trained chest today")
        let names = people.map { FriendPresenceText.shortName($0.friend) }
        let everyone = names.count <= 3 ? L10n.list([you] + names)
            : String(localized: "\(you), \(names[0]) and \(names.count - 1) more",
                     comment: "Friends who train the same: Alex, Minh and 3 more")
        if common.isEmpty {
            return String(localized: "friends.together.trainedToday", defaultValue: "\(everyone) trained today",
                          comment: "After a workout: the member and the friends who trained today as well, as one list: You, Alex and Minh trained today")
        }
        let parts = BodyPart.text(common)
        return String(localized: "friends.together.trainedPartToday", defaultValue: "\(everyone) trained \(parts) today",
                      comment: "After a workout: the member and the friends who trained today as well, as one list, then the body part they all trained: You, Alex and Minh trained chest today")
    }
}

// MARK: - Asking once

/// The one question before anything is shared: shown on Train once there's
/// a friend who would see it, until it's answered.
struct FriendsTrainingAsk: View {
    @State private var isSaving = false
    @State private var error: String?

    private var service: FriendsTrainingService { .shared }

    var body: some View {
        if service.shouldAsk {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.8))
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(DS.silver.opacity(0.06)))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Train alongside your friends?")
                            .trainFont(.title)
                            .foregroundStyle(DS.silver)
                        Text("They'll see your plan, today's exercises and when you're training, with a notification when you start. Never your weights.")
                            .trainFont(.detail)
                            .foregroundStyle(ProgressTone.text2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: 8) {
                    Button("Not now") { answer(false) }
                        .buttonStyle(FriendsButtonStyle(filled: false, height: 44))
                    Button("Share") { answer(true) }
                        .buttonStyle(FriendsButtonStyle(filled: true, height: 44))
                }
                .disabled(isSaving)
                if let error {
                    Text(error)
                        .font(.ui(13))
                        .foregroundStyle(DS.silver.opacity(0.7))
                }
            }
            .padding(14)
            .trainCard()
            .transition(.opacity)
        }
    }

    private func answer(_ share: Bool) {
        isSaving = true
        error = nil
        Task {
            defer { isSaving = false }
            do {
                try await service.answer(share)
                if share { await FriendsPushService.shared.askOnce() }
            } catch {
                self.error = friendsMessage(error)
            }
        }
    }
}

// MARK: - Hide today

/// The eye beside the day's title while the member shares: what friends see
/// today, and hiding it until midnight.
struct FriendsTodayMenu: View {
    var size: CGFloat = 36

    private var service: FriendsTrainingService { .shared }

    var body: some View {
        if service.isSharing, !FriendsService.shared.friends.isEmpty {
            let hidden = service.hidesToday
            Menu {
                Section(hidden ? String(localized: "Friends don't see today's workout.")
                        : String(localized: "Friends see today's workout, without weights.")) {
                    Button(hidden ? String(localized: "Show today") : String(localized: "Hide today"),
                           systemImage: hidden ? "eye" : "eye.slash") {
                        withAnimation(.easeOut(duration: 0.2)) { service.setHidesToday(!hidden) }
                    }
                }
            } label: {
                Image(systemName: hidden ? "eye.slash" : "eye")
                    .font(.system(size: size * 0.39, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(hidden ? 1 : 0.6))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: size, height: size)
                    .trainFloat(in: Circle())
                    .contentShape(Circle().inset(by: -4))
            }
            .accessibilityLabel(String(localized: "What friends see today"))
            .accessibilityValue(hidden ? String(localized: "Hidden") : String(localized: "Shown"))
        }
    }
}

// MARK: - A cheer coming in

/// A friend's cheer over whatever is on screen: their face drops in from the
/// top with the emoji drifting down from it, and goes by itself.
struct FriendCheerPopup: View {
    var cheer: FriendCheer
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floats = false

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: -12) {
                ForEach(cheer.friends.prefix(3)) { friend in
                    FriendAvatar(emoji: friend.emoji,
                                 photoPath: FriendsAvatarService.shared.path(for: friend.id, fallback: friend.avatarPath),
                                 size: 42)
                        .background(Circle().fill(DS.surface).padding(-2))
                }
            }
            Text(text)
                .font(.ui(15.5, .semibold))
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
            Text(cheer.emoji)
                .font(.system(size: 28))
                .overlay { if !reduceMotion { floating } }
                .accessibilityHidden(true)
        }
        .padding(.leading, 8)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
        .background(Capsule().fill(DS.surface))
        .overlay(Capsule().strokeBorder(DS.silver.opacity(0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 18, y: 6)
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 6)
        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
        .sensoryFeedback(.success, trigger: cheer.id, condition: { _, _ in true })
        .onTapGesture(perform: onDone)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(String(localized: "Dismiss"))
        .onAppear {
            floats = true
            AccessibilityNotification.Announcement(text).post()
        }
        .task(id: cheer.id) {
            do { try await Task.sleep(for: .seconds(4)) } catch { return }
            onDone()
        }
    }

    private var text: String {
        let names = cheer.friends.map(FriendPresenceText.shortName)
        if names.count == 1 {
            return String(localized: "\(names[0]) is cheering you on", comment: "A friend's cheer pops up: Alex is cheering you on")
        }
        if names.count == 2 {
            return String(localized: "\(names.formatted(.list(type: .and))) cheered you on", comment: "Two friends' cheers: Alex and Minh cheered you on")
        }
        return String(localized: "\(names[0]) and \(names.count - 1) more cheered you on", comment: "Several friends' cheers: Alex and 3 more cheered you on")
    }

    /// Three more of the emoji drifting from the first and fading.
    private var floating: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                let side: CGFloat = [-16, 12, -3][index]
                Text(cheer.emoji)
                    .font(.system(size: 20))
                    .offset(x: floats ? side : 0, y: floats ? CGFloat(58 + index * 16) : 0)
                    .scaleEffect(floats ? 1.15 : 0.4)
                    .opacity(floats ? 0 : 1)
                    .animation(.easeOut(duration: 1.6).delay(0.25 + Double(index) * 0.22), value: floats)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - On an exercise

/// "Alex does this today too", a moment after an exercise opens; the face
/// stays in the page's header.
struct FriendExerciseNote: View {
    var exercise: String

    @State private var note: (person: FriendPresence, text: String)?

    var body: some View {
        ZStack {
            if let note {
                HStack(spacing: 8) {
                    FriendPresenceAvatar(presence: note.person, size: 24)
                    Text(note.text)
                        .font(.ui(13.5, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.leading, 7)
                .padding(.trailing, 14)
                .frame(height: 38)
                .background(Capsule().fill(DS.surface))
                .overlay(Capsule().strokeBorder(DS.silver.opacity(0.12), lineWidth: 1))
                .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
                .padding(.horizontal, DS.Metric.gutter)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
        }
        .allowsHitTesting(false)
        .animation(.spring(duration: 0.4), value: note?.text)
        .task {
            let people = FriendsTrainingService.shared.presence(for: exercise)
            guard let first = people.first, let text = FriendPresenceText.exercise(people) else { return }
            do {
                try await Task.sleep(for: .milliseconds(700))
                note = (first, text)
                try await Task.sleep(for: .seconds(3.5))
            } catch {}
            note = nil
        }
    }
}

// MARK: - In the schedule editor

/// The days ahead with a friend training the same, one line each. Nothing
/// without any.
struct FriendsWeekList: View {
    /// What the schedule being edited trains on a day.
    var plan: (Date) -> [MuscleGroup]

    var body: some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lines = (0..<FriendsTrainingSnapshot.planDays - 1).compactMap { offset -> (day: Date, people: [FriendPresence], text: String)? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            let mine = plan(day)
            let people = FriendsTrainingService.shared.presence(on: day, groups: mine)
            return FriendPresenceText.plan(people, on: day, mine: mine).map { (day, people, $0) }
        }
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                TrainHeading(String(localized: "With friends", comment: "Schedule editor: the days ahead a friend trains the same"))
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(lines, id: \.day) { line in
                        HStack(spacing: 10) {
                            FriendPresenceButton(people: line.people, size: 24)
                                .frame(minWidth: 70, alignment: .leading)
                            Text(line.text)
                                .trainFont(.body)
                                .foregroundStyle(DS.silver)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}
