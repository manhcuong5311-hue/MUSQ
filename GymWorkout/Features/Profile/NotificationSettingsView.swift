//
//  NotificationSettingsView.swift
//  GymWorkout
//
//  Profile › Settings › Notifications (2026-11-27): the nudges (see
//  `Nudges.swift`), each type on or off, with the permission ask at the
//  bottom where the thumb is when notifications aren't allowed yet. The
//  rules sit in one footnote: three a day at most, never in quiet hours
//  (22:30-7:30, or around the member's own sleep once it's known,
//  2026-11-29), and everything worked out on the phone. DEBUG builds also show how often
//  each type went out and was opened.
//
//  2026-12-14: what friends set off (FriendsPushService), three switches of
//  their own; these come from the server, so also while MUSQ isn't open.
//

import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {
    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    /// Nil until read.
    @State private var status: UNAuthorizationStatus?
    @AppStorage(NudgeKind.optedInKey) private var optedIn = false

    private var isAllowed: Bool {
        guard let status else { return true }
        return [.authorized, .provisional, .ephemeral].contains(status)
    }

    var body: some View {
        ZStack {
            DS.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                HistoryHeader(title: String(localized: "Notifications"), meta: headerMeta,
                              maxWidth: 620, onBack: { dismiss() })
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        typesSection
                        friendsSection
                        #if DEBUG
                        statsSection
                        #endif
                    }
                    .dsReadable(620)
                    .dsGutter()
                    .padding(.top, 6)
                    .padding(.bottom, 32)
                }
            }
        }
        // The one action, in thumb reach, only while it's needed.
        .safeAreaInset(edge: .bottom) {
            if !isAllowed {
                VStack(spacing: 8) {
                    Text(status == .denied
                         ? String(localized: "Notifications are off for MUSQ in iOS Settings.")
                         : String(localized: "Allow notifications to get these nudges."))
                        .font(.ui(layout.value(12, 13.5)))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    WideButton(title: status == .denied ? String(localized: "Open Settings")
                                                        : String(localized: "Turn on notifications"),
                               prominent: true, fontSize: 15, verticalPadding: 16, action: allow)
                }
                .dsReadable(620)
                .dsGutter()
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(DS.ink.ignoresSafeArea(edges: .bottom))
            } else if !optedIn {
                WideButton(title: String(localized: "Turn on nudges"),
                           prominent: true, fontSize: 15, verticalPadding: 16) {
                    optedIn = true
                    NudgeScheduler.shared.replanSoon()
                }
                .dsReadable(620)
                .dsGutter()
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(DS.ink.ignoresSafeArea(edges: .bottom))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .dsBackShortcuts { dismiss() }
        .task { await readStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await readStatus() } }
        }
    }

    /// "NUDGES AND FRIENDS"
    private var headerMeta: String {
        String(localized: "Nudges and friends",
               comment: "Notification settings header: the two groups of switches below").uppercased()
    }

    private var typesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: "NUDGES")
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(NudgeKind.allCases.enumerated()), id: \.element) { index, kind in
                    if index > 0 { Hairline(opacity: 0.06) }
                    NudgeToggleRow(kind: kind)
                }
            }
            .padding(.horizontal, layout.value(14, 18))
            .background(RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt))
            .opacity(isAllowed && optedIn ? 1 : 0.55)

            Text(quietFootnote)
                .font(.ui(layout.value(11.5, 13)))
                .cssLineHeight(layout.value(11.5, 13), 1.45)
                .foregroundStyle(DS.silver.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
    }

    /// The rules in one line, with this member's quiet hours tonight
    /// (2026-11-29: from half an hour before the usual bedtime to a quarter
    /// hour after tomorrow's usual wake-up, 22:30-7:30 until those are
    /// known).
    private var quietFootnote: String {
        let quiet = NudgePlanner.quietHours(MealSchedule.shared.pattern, after: Date(), calendar: .current)
        let start = TodayView.time(quiet.start / 60, quiet.start % 60)
        let end = TodayView.time(quiet.end / 60, quiet.end % 60)
        return String(localized: "At most 3 a day, never between \(start) and \(end). Worked out on your \(DS.deviceNoun) from what you log; nothing is sent anywhere.",
                      comment: "Notification settings footnote; the quiet hours' start and end: never between 10:30 PM and 7:30 AM; the last value is iPhone or iPad")
    }

    /// What friends do: a notification unless turned off here.
    private var friendsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: "FRIENDS")
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(FriendPushKind.allCases.enumerated()), id: \.element) { index, kind in
                    if index > 0 { Hairline(opacity: 0.06) }
                    FriendPushToggleRow(kind: kind)
                }
            }
            .padding(.horizontal, layout.value(14, 18))
            .background(RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt))
            .opacity(isAllowed ? 1 : 0.55)

            Text("At night they arrive without a sound. Mute one friend from their page on the Friends tab.")
                .font(.ui(layout.value(11.5, 13)))
                .cssLineHeight(layout.value(11.5, 13), 1.45)
                .foregroundStyle(DS.silver.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
    }

    #if DEBUG
    /// Sent and opened per type, to see which nudges work. DEBUG only.
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: "DEBUG · SENT / OPENED")
            VStack(spacing: 0) {
                ForEach(NudgeKind.allCases) { kind in
                    let sent = UserDefaults.standard.integer(forKey: kind.sentKey)
                    let opened = UserDefaults.standard.integer(forKey: kind.openedKey)
                    HStack {
                        Text(kind.title)
                            .font(.ui(13))
                            .foregroundStyle(DS.silver.opacity(0.8))
                        Spacer()
                        Text("\(sent) / \(opened)")
                            .font(.mono(12, .semibold))
                            .foregroundStyle(DS.silver.opacity(0.6))
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, layout.value(14, 18))
            .background(RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt))
        }
    }
    #endif

    private func readStatus() async {
        status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    private func allow() {
        if status == .denied {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            return
        }
        optedIn = true
        Task {
            // DailyStore's ask, so the reminder rows learn the answer too.
            _ = await daily.requestNotifications()
            await readStatus()
            NudgeScheduler.shared.replanSoon()
            await FriendsPushService.shared.refresh()
        }
    }
}

/// One nudge type: icon, name, a line of what it does, and its switch.
private struct NudgeToggleRow: View {
    let kind: NudgeKind
    @AppStorage private var isOn: Bool
    @Environment(\.dsLayout) private var layout

    init(kind: NudgeKind) {
        self.kind = kind
        _isOn = AppStorage(wrappedValue: true, kind.storageKey)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: kind.symbol)
                    .font(.system(size: layout.value(15, 17), weight: .regular))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(kind.title)
                        .font(.ui(layout.value(14.5, 16), .semibold))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(kind.detail(for: MealSchedule.shared.times))
                        .font(.ui(layout.value(12, 13.5)))
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .tint(DS.silver)
        .padding(.vertical, layout.value(13, 16))
        .onChange(of: isOn) { _, _ in
            // Choosing a type is a yes to nudges.
            UserDefaults.standard.set(true, forKey: NudgeKind.optedInKey)
            NudgeScheduler.shared.replanSoon()
        }
    }
}

/// One thing friends set off; the app shows it on screen either way.
private struct FriendPushToggleRow: View {
    let kind: FriendPushKind
    @AppStorage private var isOn: Bool
    @Environment(\.dsLayout) private var layout

    init(kind: FriendPushKind) {
        self.kind = kind
        _isOn = AppStorage(wrappedValue: true, kind.storageKey)
    }

    private var symbol: String {
        switch kind {
        case .training: return "person.2"
        case .cheer: return "hands.clap"
        case .nudge: return "hand.wave"
        }
    }

    private var title: String {
        switch kind {
        case .training: return String(localized: "Friends training", comment: "Notification settings: a friend started a workout")
        case .cheer: return String(localized: "Cheers", comment: "Notification settings: a friend cheered the member on")
        case .nudge: return String(localized: "Friend nudges", comment: "Notification settings: a friend sent a nudge")
        }
    }

    private var detail: String {
        switch kind {
        case .training: return String(localized: "When a friend starts a workout. At most 3 a day, never at night.",
                                      comment: "Notification settings: what the Friends training switch does")
        case .cheer: return String(localized: "When a friend cheers you on.", comment: "Notification settings: what the Cheers switch does")
        case .nudge: return String(localized: "When a friend nudges you to train, drink water or log a meal.",
                                   comment: "Notification settings: what the Friend nudges switch does")
        }
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: layout.value(15, 17), weight: .regular))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.ui(layout.value(14.5, 16), .semibold))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(detail)
                        .font(.ui(layout.value(12, 13.5)))
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .tint(DS.silver)
        .padding(.vertical, layout.value(13, 16))
        .onChange(of: isOn) { _, _ in Task { await FriendsPushService.shared.refresh() } }
    }
}

#Preview("Notifications · iPhone") {
    NavigationStack {
        NotificationSettingsView()
    }
    .environment(DailyStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview-daily.json")))
    .dsPreview(.phone)
}
