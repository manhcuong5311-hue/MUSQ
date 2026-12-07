//
//  FriendsComponents.swift
//  GymWorkout
//
//  Small pieces the Friends screens share (2026-11-28): the emoji avatar,
//  the big bottom button, the toast, the goal ring and the on-device
//  "nudged today" list that greys a friend's nudge button until tomorrow.
//
//  2026-12-05: the avatar shows the person's profile photo over the emoji
//  when they have one (FriendsAvatars.swift); the emoji stays underneath,
//  so it's what shows while the photo loads or when it can't.
//
//  2026-12-07: the Threads look in black and white (the owner's pick "A ·
//  Threads đơn sắc", no colour, the grey light ground): `FriendsInk`, the
//  flat buttons, the mono reaction icons and the short times ("5m", "3h").
//

import SwiftUI
import UIKit

// MARK: - The black-and-white look

/// The Friends screens' palette (2026-12-07): the app's ink ground, silver
/// type, a grey second line and hairlines. No accent colour here: the
/// orange stays for muscles, and red or green don't mark anything.
enum FriendsInk {
    /// Names, titles, icons and the filled buttons.
    static let fg = DS.silver
    /// The second line: times, counts, hints.
    static let fg2 = Color(light: 0x7E8187, dark: 0x8B8E93)
    /// Hairlines between rows and round quiet boxes.
    static let hair = dynamic(light: UIColor(white: 0, alpha: 0.11), dark: UIColor(white: 1, alpha: 0.15))
    /// The outline of a button or a field that isn't filled.
    static let line = dynamic(light: UIColor(white: 0, alpha: 0.17), dark: UIColor(white: 1, alpha: 0.25))
    /// The well under an emoji avatar.
    static let fill = Color(light: 0xE8E9EB, dark: 0x1B1D20)
    /// Type on a filled button.
    static let onFg = DS.ink
    /// A switch that's on: ink, and a lighter grey in dark mode so the
    /// white knob still shows.
    static let toggle = Color(light: 0x08090A, dark: 0x9A9DA3)

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// A hairline between Friends rows, from `inset` to the edge.
struct FriendsHairline: View {
    var inset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(FriendsInk.hair)
            .frame(height: 0.5)
            .padding(.leading, inset)
            .accessibilityHidden(true)
    }
}

/// A friend's emoji on a soft round well, or their profile photo in the
/// same circle.
struct FriendAvatar: View {
    var emoji: String
    /// The person's profile photo (a Storage path from
    /// `FriendsAvatarService.path(for:fallback:)`); nil shows the emoji.
    var photoPath: String? = nil
    /// A picture shown as it is, over `photoPath` (the member's own photo
    /// while it's sent, or the one just picked).
    var photo: UIImage? = nil
    var size: CGFloat = 44

    var body: some View {
        Text(emoji)
            .font(.system(size: size * 0.5))
            .frame(width: size, height: size)
            .background(Circle().fill(FriendsInk.fill))
            .overlay {
                if photo != nil || photoPath != nil {
                    FriendAvatarPhoto(path: photoPath, local: photo)
                        .frame(width: size, height: size)
                        .clipShape(Circle())
                }
            }
            .overlay(Circle().strokeBorder(FriendsInk.hair, lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}

/// A profile photo filling its circle, through FriendsAvatarService's
/// caches. Nothing (so the emoji under it) until it's there, and when it
/// can't be had.
private struct FriendAvatarPhoto: View {
    let path: String?
    let local: UIImage?

    @State private var loaded: UIImage?
    /// The path `loaded` belongs to: a new path never shows the last one's.
    @State private var loadedPath: String?

    init(path: String?, local: UIImage?) {
        self.path = path
        self.local = local
        // From memory on the first frame, so a row coming back on screen
        // doesn't flash its emoji.
        let cached = path.flatMap { FriendsAvatarService.shared.cachedImage(path: $0) }
        _loaded = State(initialValue: cached)
        _loadedPath = State(initialValue: cached == nil ? nil : path)
    }

    private var shown: UIImage? {
        if let local { return local }
        guard let path else { return nil }
        if loadedPath == path, let loaded { return loaded }
        return FriendsAvatarService.shared.cachedImage(path: path)
    }

    var body: some View {
        ZStack {
            if let shown {
                Image(uiImage: shown)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            }
        }
        .task(id: path) {
            guard let path else { return }
            let service = FriendsAvatarService.shared
            if let hit = service.cachedImage(path: path) {
                loaded = hit
                loadedPath = path
                return
            }
            let image = await service.image(path: path)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                loaded = image
                loadedPath = path
            }
        }
    }
}

/// The member's own avatar: the photo on its way (with a spinner), else
/// their profile photo, else their emoji.
struct FriendMyAvatar: View {
    var emoji: String
    var size: CGFloat = 44

    private var avatars: FriendsAvatarService { .shared }

    var body: some View {
        let pending = avatars.pendingMine
        FriendAvatar(emoji: emoji, photoPath: pending == nil ? avatars.myPath : nil, photo: pending, size: size)
            .overlay {
                if avatars.isSaving || pending != nil {
                    ZStack {
                        Circle().fill(.black.opacity(0.35))
                        ProgressView().tint(.white)
                    }
                    .frame(width: size, height: size)
                    .accessibilityHidden(true)
                }
            }
    }
}

/// A Friends button in the Threads look (2026-12-07): filled ink (white
/// in dark mode) for the main action, a thin outline for the rest; 10 pt
/// corners when small, 12 at thumb height.
struct FriendsButtonStyle: ButtonStyle {
    var filled = true
    var height: CGFloat = 34
    /// Takes the row's width (Accept and Decline); else hugs its label.
    var wide = true

    func makeBody(configuration: Configuration) -> some View {
        FriendsButtonBody(label: configuration.label, pressed: configuration.isPressed,
                          filled: filled, height: height, wide: wide)
    }
}

/// The big thumb-height action at the bottom of a Friends screen.
struct FriendsPrimaryButtonStyle: ButtonStyle {
    var filled = true

    func makeBody(configuration: Configuration) -> some View {
        FriendsButtonBody(label: configuration.label, pressed: configuration.isPressed,
                          filled: filled, height: 50, wide: true)
    }
}

/// What both button styles draw (a view, so it can read isEnabled).
private struct FriendsButtonBody<Label: View>: View {
    let label: Label
    let pressed: Bool
    let filled: Bool
    let height: CGFloat
    let wide: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: height >= 44 ? 12 : 10, style: .continuous)
        label
            .font(.ui(height >= 44 ? 16 : 14, .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, wide ? 8 : 14)
            .frame(maxWidth: wide ? .infinity : nil)
            .frame(height: height)
            .foregroundStyle(filled ? FriendsInk.onFg : FriendsInk.fg)
            .background {
                if filled {
                    shape.fill(FriendsInk.fg)
                } else {
                    shape.strokeBorder(FriendsInk.line, lineWidth: 1)
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (pressed ? 0.6 : 1) : 0.35)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

/// A thin ring for a goal percentage (0–100).
struct FriendGoalRing: View {
    var pct: Int
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            Circle().stroke(FriendsInk.hair, lineWidth: 2.5)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(pct, 0), 100)) / 100)
                .stroke(FriendsInk.fg, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(pct)")
                .font(.ui(size * 0.33, .semibold))
                .foregroundStyle(FriendsInk.fg)
                .monospacedDigit()
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel(String(localized: "Goal \(pct) percent", comment: "VoiceOver, a friend's goal progress"))
    }
}

/// A short message that floats over the bottom bar and goes by itself.
struct FriendsToast: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.ui(15, .semibold))
            .foregroundStyle(DS.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(DS.silver))
            .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// A friend picked for the detail sheet; the sheet reads the live friend
/// from the service by id, so it follows a mute or a refresh.
struct FriendRef: Identifiable, Hashable {
    let id: String
}

/// The friends nudged today, kept on this device so a button can say
/// "Nudged today" before the server has to refuse it (one a day per friend).
/// "Today" is the server's day, in UTC (nudgeCheck resets at UTC midnight,
/// 07:00 in Vietnam), so the button frees up exactly when the server does.
enum NudgedToday {
    private static let key = "friends.nudgedToday"

    private static var today: String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "UTC")
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: .now)
    }

    static func ids() -> Set<String> {
        guard let stored = UserDefaults.standard.dictionary(forKey: key),
              stored["day"] as? String == today,
              let ids = stored["ids"] as? [String] else { return [] }
        return Set(ids)
    }

    static func add(_ id: String) {
        var set = ids()
        set.insert(id)
        UserDefaults.standard.set(["day": today, "ids": Array(set)], forKey: key)
    }
}

extension View {
    /// Centres a Friends page and keeps it to a readable width on iPad.
    func friendsColumn() -> some View {
        frame(maxWidth: 640).frame(maxWidth: .infinity)
    }
}

/// The screen's line for a failed Friends call.
func friendsMessage(_ error: Error) -> String {
    (error as? FriendsError)?.message ?? String(localized: "Friends can't be reached right now.", comment: "Friends error")
}

// MARK: - Short times

extension FriendsTime {
    /// A feed time the Threads way (2026-12-07): "now", "5m", "3h", "2d",
    /// then the date ("Dec 3").
    static func short(_ date: Date?, now: Date = .now) -> String {
        guard let date else { return "" }
        let seconds = max(0, now.timeIntervalSince(date))
        switch seconds {
        case ..<60:
            return String(localized: "friends.time.now", defaultValue: "now",
                          comment: "Friends: a post or request less than a minute old (short, beside a name)")
        case ..<3_600:
            let m = Int(seconds / 60)
            return String(localized: "\(m)m", comment: "Friends: minutes since a post, short (5m)")
        case ..<86_400:
            let h = Int(seconds / 3_600)
            return String(localized: "\(h)h", comment: "Friends: hours since a post, short (3h)")
        case ..<(7 * 86_400):
            let d = Int(seconds / 86_400)
            return String(localized: "\(d)d", comment: "Friends: days since a post, short (2d)")
        default:
            return date.formatted(.dateTime.day().month(.abbreviated))
        }
    }
}
