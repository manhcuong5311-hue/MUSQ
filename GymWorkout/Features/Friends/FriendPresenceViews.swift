//
//  FriendPresenceViews.swift
//  GymWorkout
//
//  Friends beside the member's own days, muscle groups and exercises
//  (2026-12-14, "training together"; the data is FriendsTrainingService):
//  - `FriendPresenceStack`: their avatars, with where each one is: a ring
//    while they train, a check once they're done, nothing while it's still
//    to come;
//  - `FriendPresenceButton`: the same, opening a bubble with who it is,
//    what they train and four cheers, one tap for all of them;
//  - `FriendPresenceSlot` + `.friendPresence(_:)`: the avatars inside a card
//    or a row that is itself a button, so each keeps its own tap.
//

import SwiftUI

// MARK: - Words

enum FriendPresenceText {
    /// "Alex", "Alex and Minh", "Alex, Huy and Minh", "Alex, Huy and 2
    /// more".
    static func names(_ people: [FriendPresence]) -> String {
        let names = people.map { shortName($0.friend) }
        if names.count <= 3 { return names.formatted(.list(type: .and)) }
        return String(localized: "\(names[0]), \(names[1]) and \(names.count - 2) more",
                      comment: "Friends who train the same: Alex, Minh and 3 more")
    }

    /// The given name is enough in a sentence: "Alex Carter" → "Alex",
    /// "Nguyễn Thảo Vy" → "Vy", unless two friends share it.
    static func shortName(_ friend: Friend) -> String {
        let given = givenName(friend.displayName)
        let same = FriendsService.shared.friends.filter { givenName($0.displayName) == given }
        return same.count > 1 ? friend.displayName : given
    }

    /// The first word, or the last of a name written the Vietnamese way,
    /// family name first.
    static func givenName(_ name: String) -> String {
        let words = name.split(separator: " ").map(String.init)
        guard let first = words.first, let last = words.last else { return name }
        return isFamilyName(first) && !isFamilyName(last) ? last : first
    }

    private static func isFamilyName(_ word: String) -> Bool {
        let plain = word.lowercased().replacingOccurrences(of: "đ", with: "d").folding(options: .diacriticInsensitive, locale: nil)
        return vietnameseFamilyNames.contains(plain)
    }

    /// The common ones, without their marks; not those that are as often a
    /// given name (Mai, Hà, Châu, Lý).
    private static let vietnameseFamilyNames: Set<String> = [
        "nguyen", "tran", "le", "pham", "huynh", "hoang", "phan", "vu", "vo", "dang", "bui", "do", "ho", "ngo", "duong",
        "dao", "doan", "trinh", "truong", "dinh", "phung", "luong", "luu",
    ]

    /// Where one friend is, after their name: "training now".
    static func phase(_ phase: FriendPresence.Phase) -> String {
        switch phase {
        case .training: return String(localized: "training now", comment: "A friend's state, after their name: Alex · training now")
        case .planned: return String(localized: "later today", comment: "A friend's state, after their name: Alex · later today")
        case .done: return String(localized: "done today", comment: "A friend's state, after their name: Alex · done today")
        }
    }

    /// The line for a day: "Alex is training with you", "Friday: Alex and
    /// Minh train legs too".
    static func day(_ people: [FriendPresence], on day: Date, mine: [MuscleGroup], meTraining: Bool,
                    calendar: Calendar = .current) -> String? {
        guard let first = people.first else { return nil }
        let who = names(people)
        let one = people.count == 1
        if first.phase == .training {
            if meTraining {
                return one ? String(localized: "\(who) is training with you", comment: "One friend is working out right now, as the member is")
                    : String(localized: "\(who) are training with you", comment: "Several friends are working out right now, as the member is: Alex and Minh are…")
            }
            return one ? String(localized: "\(who) is training now", comment: "One friend is working out right now")
                : String(localized: "\(who) are training now", comment: "Several friends are working out right now: Alex and Minh are…")
        }
        return plan(people, on: day, mine: mine, calendar: calendar)
    }

    /// The same for a day's plan, whoever is training at the moment.
    static func plan(_ people: [FriendPresence], on day: Date, mine: [MuscleGroup], calendar: Calendar = .current) -> String? {
        guard !people.isEmpty else { return nil }
        let who = names(people)
        let one = people.count == 1
        // What all of them share with the member; without one part in common
        // the line only says they train that day.
        let common = shared(people, mine)
        let parts = common.isEmpty ? nil : BodyPart.text(common)
        if calendar.isDateInToday(day) {
            if people.allSatisfy({ $0.phase == .done }) {
                // One friend and several are their own keys, as below: the
                // verb follows the number in many languages.
                if one {
                    return parts.map { String(localized: "friends.presence.trainedPartToday.one", defaultValue: "\(who) trained \($0) today",
                                              comment: "One friend who finished the same body part today: Alex trained legs today") }
                        ?? String(localized: "friends.presence.trainedToday.one", defaultValue: "\(who) trained today",
                                  comment: "One friend who finished a workout today: Alex trained today")
                }
                return parts.map { String(localized: "\(who) trained \($0) today", comment: "Several friends who finished the same body part today: Alex and Minh trained legs today") }
                    ?? String(localized: "\(who) trained today", comment: "Several friends who finished a workout today: Alex and Minh trained today")
            }
            if one {
                return parts.map { String(localized: "\(who) trains \($0) today too", comment: "One friend, then the body part the member trains today as well: Alex trains legs today too") }
                    ?? String(localized: "\(who) trains today too", comment: "One friend who trains today, as the member does")
            }
            return parts.map { String(localized: "\(who) train \($0) today too", comment: "Several friends, then the body part the member trains today as well: Alex and Minh train legs today too") }
                ?? String(localized: "\(who) train today too", comment: "Several friends who train today, as the member does")
        }
        // The weekday opens the line: the date format puts the capital on
        // where the language wants one ("Friday", "Thứ Sáu").
        var style = Date.FormatStyle.dateTime.weekday(.wide)
        style.capitalizationContext = .beginningOfSentence
        let weekday = day.formatted(style)
        if one {
            return parts.map { String(localized: "\(weekday): \(who) trains \($0) too", comment: "A day ahead, one friend, the body part both train: Friday: Alex trains legs too") }
                ?? String(localized: "\(weekday): \(who) trains too", comment: "A day ahead, one friend who trains then as well: Friday: Alex trains too")
        }
        return parts.map { String(localized: "\(weekday): \(who) train \($0) too", comment: "A day ahead, several friends, the body part they all train: Friday: Alex and Minh train legs too") }
            ?? String(localized: "\(weekday): \(who) train too", comment: "A day ahead, several friends who train then as well: Friday: Alex and Minh train too")
    }

    /// The parts the member and every one of them train.
    private static func shared(_ people: [FriendPresence], _ mine: [MuscleGroup]) -> [BodyPart] {
        BodyPart.of(mine).filter { part in people.allSatisfy { BodyPart.of($0.groups).contains(part) } }
    }

    /// Beside an exercise: "Alex does this today too".
    static func exercise(_ people: [FriendPresence]) -> String? {
        guard let first = people.first else { return nil }
        let who = names(people)
        let one = people.count == 1
        switch first.phase {
        case .training:
            return one ? String(localized: "\(who) is on this exercise now", comment: "One friend is doing this exercise right now")
                : String(localized: "\(who) do this today too", comment: "Several friends have this exercise in today's workout")
        case .planned, .done:
            return one ? String(localized: "\(who) does this today too", comment: "One friend has this exercise in today's workout")
                : String(localized: "\(who) do this today too", comment: "Several friends have this exercise in today's workout")
        }
    }

    /// Under a friend's name in the bubble: "Legs · Barbell Back Squat".
    static func detail(_ presence: FriendPresence) -> String {
        let parts = BodyPart.label(BodyPart.of(presence.groups))
        if presence.phase == .training, let exercise = presence.exercise { return "\(parts) · \(exercise)" }
        return parts
    }

    /// VoiceOver, for a tag: "Alex, training now; Minh, later today".
    static func accessibility(_ people: [FriendPresence]) -> String {
        people.map { L10n.labelList([shortName($0.friend), phase($0.phase)]) }.joined(separator: "; ")
    }
}

// MARK: - One avatar

/// A friend's avatar with where they are: a ring while they train, a check
/// once they're done, nothing while it's still to come.
struct FriendPresenceAvatar: View {
    var presence: FriendPresence
    var size: CGFloat = 22
    /// Off where a face is too small to carry a mark (a calendar chip).
    var showsState = true
    var ground = DS.surfaceAlt

    var body: some View {
        FriendAvatar(emoji: presence.friend.emoji,
                     photoPath: FriendsAvatarService.shared.path(for: presence.friend.id, fallback: presence.friend.avatarPath),
                     size: size)
            .overlay { if showsState, presence.phase == .training { FriendLiveRing(size: size) } }
            .overlay(alignment: .bottomTrailing) {
                if showsState, presence.phase == .done { doneMark.offset(x: 2.5, y: 2.5) }
            }
    }

    private var doneMark: some View {
        let mark = max(9, size * 0.46)
        return Image(systemName: "checkmark")
            .font(.system(size: mark * 0.52, weight: .heavy))
            .foregroundStyle(ground)
            .frame(width: mark, height: mark)
            .background(Circle().fill(DS.silver))
            .overlay(Circle().strokeBorder(ground, lineWidth: 1).padding(-1))
    }
}

/// The ring round someone who's training now. On a large avatar a slow
/// pulse goes out from it (not with Reduce Motion): one thing moves on a
/// screen, not every small face of theirs.
private struct FriendLiveRing: View {
    var size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if size >= 30, !reduceMotion {
                Circle()
                    .strokeBorder(DS.silver, lineWidth: 1.5)
                    .frame(width: size + 5, height: size + 5)
                    .phaseAnimator([false, true]) { ring, out in
                        ring.scaleEffect(out ? 1.32 : 1).opacity(out ? 0 : 0.55)
                    } animation: { out in
                        out ? .easeOut(duration: 1.5) : .linear(duration: 0.01)
                    }
                    // Keeps the pulse from easing to its place as well when
                    // the page moves under it.
                    .geometryGroup()
            }
            Circle()
                .strokeBorder(DS.silver, lineWidth: 1.5)
                .frame(width: size + 5, height: size + 5)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Side by side

/// Friends' avatars side by side, the first three and how many more.
struct FriendPresenceStack: View {
    var people: [FriendPresence]
    var size: CGFloat = 22
    var limit = 3
    var showsState = true
    /// What the faces sit on, for the gap between them.
    var ground = DS.surfaceAlt

    var body: some View {
        let shown = people.prefix(people.count > limit ? limit - 1 : limit)
        let more = people.count - shown.count
        HStack(spacing: -size * 0.22) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, person in
                FriendPresenceAvatar(presence: person, size: size, showsState: showsState, ground: ground)
                    // A gap in the ground's colour keeps overlapping faces apart.
                    .background(Circle().fill(ground).padding(-2))
                    .zIndex(Double(shown.count - index))
            }
            if more > 0 {
                Text(verbatim: "+\(more)")
                    .font(.ui(size * 0.46, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(FriendsInk.fg)
                    .frame(width: size, height: size)
                    .background(Circle().fill(FriendsInk.fill))
                    .background(Circle().fill(ground).padding(-2))
            }
        }
        // The live ring reaches a little past the avatar.
        .padding(3)
    }
}

// MARK: - As a button

/// The avatars, opening the bubble: who they are, what they train, four
/// cheers.
struct FriendPresenceButton: View {
    var people: [FriendPresence]
    var size: CGFloat = 22
    /// Beside a page's title: as many faces as it leaves room for, at least
    /// the first.
    var yieldsWidth = false

    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: {
            faces
                // A thumb's width around a small face.
                .contentShape(Rectangle().inset(by: -9))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(FriendPresenceText.accessibility(people))
        .accessibilityHint(String(localized: "Cheer them on"))
        .popover(isPresented: $isOpen) {
            FriendCheerBubble(people: people)
        }
    }

    @ViewBuilder
    private var faces: some View {
        if yieldsWidth {
            ViewThatFits(in: .horizontal) {
                FriendPresenceStack(people: people, size: size)
                FriendPresenceStack(people: people, size: size, limit: 2)
                FriendPresenceStack(people: Array(people.prefix(1)), size: size)
            }
        } else {
            FriendPresenceStack(people: people, size: size)
        }
    }
}

/// The room the avatars take inside a button's own label; the ones to tap
/// are laid over it by `.friendPresence(_:)` outside that button.
struct FriendPresenceSlot: View {
    var people: [FriendPresence]
    var size: CGFloat = 22

    var body: some View {
        if !people.isEmpty {
            FriendPresenceStack(people: people, size: size)
                .hidden()
                .anchorPreference(key: FriendPresenceSlotKey.self, value: .bounds) { $0 }
                .accessibilityHidden(true)
        }
    }
}

private struct FriendPresenceSlotKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

extension View {
    /// Lays the friends' button over the `FriendPresenceSlot` in this view.
    func friendPresence(_ people: [FriendPresence], size: CGFloat = 22) -> some View {
        overlayPreferenceValue(FriendPresenceSlotKey.self) { slot in
            if let slot, !people.isEmpty {
                GeometryReader { geo in
                    let frame = geo[slot]
                    FriendPresenceButton(people: people, size: size)
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                }
            }
        }
    }
}

// MARK: - The bubble

/// Who they are, what they train, and four cheers: one tap sends it to
/// everyone shown, then the bubble goes.
struct FriendCheerBubble: View {
    var people: [FriendPresence]

    @Environment(\.dismiss) private var dismiss
    @State private var error: String?

    private var service: FriendsTrainingService { .shared }
    /// The cheer all of them have from this launch.
    private var sent: String? {
        let cheers = Set(people.map { service.cheered[$0.id] })
        return cheers.count == 1 ? cheers.first ?? nil : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(people, content: row)
                }
                // The live ring reaches past the first avatar.
                .padding(4)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 250)
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                ForEach(FriendsCatalog.reactions, id: \.self, content: cheerButton)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: sent)
            if let error {
                Text(error)
                    .font(.ui(13))
                    .foregroundStyle(FriendsInk.fg2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(width: 280)
        .presentationCompactAdaptation(.popover)
        .presentationBackground(DS.surface)
    }

    private func row(_ person: FriendPresence) -> some View {
        HStack(spacing: 12) {
            FriendPresenceAvatar(presence: person, size: 38, ground: DS.surface)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(FriendPresenceText.shortName(person.friend))
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                    Text(FriendPresenceText.phase(person.phase))
                        .font(.ui(13))
                        .foregroundStyle(FriendsInk.fg2)
                        .layoutPriority(1)
                }
                .lineLimit(1)
                Text(FriendPresenceText.detail(person))
                    .font(.ui(13))
                    .foregroundStyle(FriendsInk.fg2)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func cheerButton(_ emoji: String) -> some View {
        Button { send(emoji) } label: {
            Image(systemName: FriendsReactionIcon.symbol(for: emoji, filled: sent == emoji) ?? "heart")
                .font(.system(size: 18))
                .foregroundStyle(FriendsInk.fg)
                .symbolEffect(.bounce, value: sent == emoji)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(sent == emoji ? FriendsInk.fill : .clear))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(FriendsInk.line, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "Cheer \(emoji)", comment: "VoiceOver: sends this cheer to a friend"))
        .accessibilityAddTraits(sent == emoji ? .isSelected : [])
    }

    private func send(_ emoji: String) {
        error = nil
        Task {
            do {
                try await service.sendCheer(to: people.map(\.friend), emoji: emoji)
                // Long enough to see it land.
                try await Task.sleep(for: .milliseconds(650))
                dismiss()
            } catch {
                self.error = friendsMessage(error)
            }
        }
    }
}
