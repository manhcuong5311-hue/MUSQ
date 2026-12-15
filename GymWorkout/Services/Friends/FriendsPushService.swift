//
//  FriendsPushService.swift
//  GymWorkout
//
//  Friends' notifications that reach the phone while MUSQ isn't open
//  (2026-12-14): a friend started training, cheered or nudged. The server
//  sends them through Firebase Cloud Messaging and picks the words
//  (functions/src/friendsPush.ts); here this phone says which ones it wants.
//
//  Nothing is registered, with Apple, Google or MUSQ's server, until the
//  member is signed in with a Friends profile, iOS lets MUSQ notify, and one
//  of the three switches in Profile › Notifications is on; turning that
//  around takes it back. Registered is the phone's Firebase installation id
//  with its language and time zone, so a notification reads right and stays
//  silent at night.
//
//  With the app open nothing pops up from iOS: the live line, the cheer and
//  the nudge banner say the same on screen.
//

import FirebaseAuth
import FirebaseMessaging
import Foundation
import UIKit
import UserNotifications

/// The three kinds, as the server names them (friendsPushRules.ts).
nonisolated enum FriendPushKind: String, CaseIterable, Identifiable, Sendable {
    case training, cheer, nudge

    var id: String { rawValue }

    /// `@AppStorage` key, on unless turned off. Nudges keep the switch they
    /// had when only an open app could fetch them.
    var storageKey: String { self == .nudge ? "friends.nudge.notify" : "friends.push.\(rawValue)" }
    var isOn: Bool { UserDefaults.standard.object(forKey: storageKey) as? Bool ?? true }

    /// The kind of a notification that came from the server.
    init?(_ content: UNNotificationContent) {
        guard let kind = (content.userInfo["push"] as? String).flatMap(FriendPushKind.init(rawValue:)) else { return nil }
        self = kind
    }
}

nonisolated struct FriendsPushRequest: Encodable, Sendable {
    var fid: String
    /// None: the server forgets this phone.
    var kinds: [String]
    var lang: String?
    var timeZone: String?
}

final class FriendsPushService: NSObject {
    static let shared = FriendsPushService()

    /// What the server was last told of this phone; without kinds, it was
    /// told to forget it and Google is still to be.
    private struct Registration: Codable {
        var uid: String
        var fid: String
        var kinds: [String]
        var lang: String
        var timeZone: String
        var at: Date
    }

    private static let key = "friends.push.registration"
    /// Told again this often: a phone the server hasn't heard from for 60
    /// days gets nothing more.
    private static let refreshAfter: TimeInterval = 7 * 24 * 3600

    /// Apple's token for this launch.
    private var apnsToken: Data?
    /// The last piece of work started (see `inTurn`).
    private var queue: Task<Void, Never>?
    /// Signing out: a sync on its way can't register the phone again.
    private var isLeaving = false

    private var registration: Registration? {
        get { UserDefaults.standard.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Registration.self, from: $0) } }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key) }
    }

    private var friends: FriendsService { .shared }

    /// Signed in, with a Friends profile and a switch on.
    private var isWanted: Bool {
        AIService.shared.isConfigured && !friends.usesSampleData && Auth.auth().currentUser != nil && friends.me != nil
            && !isLeaving && FriendPushKind.allCases.contains(where: \.isOn)
    }

    /// One thing at a time, each from how things stand when its turn comes:
    /// two switches flipped in a row would cross on the way to the server.
    private func inTurn(_ work: @escaping () async -> Void) async {
        let before = queue
        let task = Task {
            await before?.value
            await work()
        }
        queue = task
        await task.value
    }

    // MARK: - Registering

    /// Brings the registration in line with the account, the permission and
    /// the switches: after each friends sync, and when one of them changes.
    func refresh() async {
        guard friends.me != nil else { return }
        await inTurn { await self.update() }
    }

    private func update() async {
        guard isWanted, await NudgeScheduler.isAllowed() else { return await forget() }
        #if DEBUG
        // `-friends.push.fid <id>`: stands in for Apple and Google against
        // the local emulators, which have no push service.
        if AIService.usesEmulator, let fid = UserDefaults.standard.string(forKey: "friends.push.fid") { return await tell(fid) }
        #endif
        if let apnsToken { register(apnsToken) } else { UIApplication.shared.registerForRemoteNotifications() }
    }

    /// Right after the member chose to share their training: iOS's own
    /// question, once, so they hear of friends' workouts in turn.
    func askOnce() async {
        guard !friends.usesSampleData else { return }
        let center = UNUserNotificationCenter.current()
        if await center.notificationSettings().authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        await refresh()
    }

    /// The app delegate, once Apple answered. Without network or the push
    /// entitlement it doesn't; the next time the app opens asks again.
    func received(_ token: Data) {
        Task {
            await inTurn {
                self.apnsToken = token
                if self.isWanted { self.register(token) }
            }
        }
    }

    private func register(_ token: Data) {
        let messaging = Messaging.messaging()
        messaging.delegate = self
        messaging.apnsToken = token
        // The id arrives through the delegate.
        messaging.register { _ in }
    }

    fileprivate func registered(_ fid: String) async {
        await inTurn { await self.tell(fid) }
    }

    /// Tells the server, when something it knows has changed or grown old.
    private func tell(_ fid: String) async {
        guard isWanted, let uid = Auth.auth().currentUser?.uid else { return }
        let new = Registration(uid: uid, fid: fid, kinds: FriendPushKind.allCases.filter(\.isOn).map(\.rawValue),
                               lang: Bundle.main.preferredLocalizations.first ?? "en", timeZone: TimeZone.current.identifier, at: Date())
        if let last = registration, last.uid == new.uid, last.fid == new.fid, last.kinds == new.kinds, last.lang == new.lang,
           last.timeZone == new.timeZone, new.at.timeIntervalSince(last.at) < Self.refreshAfter { return }
        do {
            try await friends.setPush(FriendsPushRequest(fid: fid, kinds: new.kinds, lang: new.lang, timeZone: new.timeZone))
            registration = new
        } catch {
            // Not deployed yet, or no network: the next refresh tries again.
        }
    }

    // MARK: - Taking it back

    /// The switches are off, or iOS no longer allows it.
    private func forget() async {
        guard registration != nil else { return }
        UIApplication.shared.unregisterForRemoteNotifications()
        apnsToken = nil
        if await tellToForget() { await unregister() }
    }

    /// Before signing out, while the account can still ask the server to
    /// forget this phone. A few seconds at most.
    func leave() async {
        isLeaving = true
        await tellToForget(timeout: 3)
    }

    /// Signed out, or the account is gone: nothing more arrives here, with
    /// or without network.
    func signedOut() {
        isLeaving = false
        guard registration != nil else { return }
        UIApplication.shared.unregisterForRemoteNotifications()
        apnsToken = nil
        Task { await inTurn { await self.unregister() } }
    }

    @discardableResult
    private func tellToForget(timeout: TimeInterval = 30) async -> Bool {
        guard var last = registration else { return true }
        guard !last.kinds.isEmpty else { return true }
        do {
            try await friends.setPush(FriendsPushRequest(fid: last.fid, kinds: []), timeout: timeout)
        } catch { return false }
        last.kinds = []
        registration = last
        return true
    }

    private func unregister() async {
        guard AIService.shared.isConfigured else { return }
        #if DEBUG
        if AIService.usesEmulator, UserDefaults.standard.string(forKey: "friends.push.fid") != nil { registration = nil; return }
        #endif
        let isDone = await withCheckedContinuation { reply in
            Messaging.messaging().unregister { reply.resume(returning: $0 == nil) }
        }
        if isDone { registration = nil }
    }

    // MARK: - Arriving

    /// One came while the app is open: a workout and a cheer are already on
    /// screen (FriendsTrainingService listens); a nudge comes with a sync.
    func arrivedWhileOpen(_ kind: FriendPushKind) {
        if kind == .nudge { Task { await friends.refresh() } }
    }

    /// The app opened: what they said is on screen, and old news later.
    func clearSeen() {
        Self.removeDelivered { $0 == .training || $0 == .cheer }
    }

    static func removeDelivered(where matches: @escaping @Sendable (FriendPushKind) -> Bool) {
        Task {
            let center = UNUserNotificationCenter.current()
            let ids = await center.deliveredNotifications()
                .filter { FriendPushKind($0.request.content).map(matches) ?? false }.map(\.request.identifier)
            if !ids.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ids) }
        }
    }
}

extension FriendsPushService: MessagingDelegate {
    /// The phone's id, after `register` and whenever it changes.
    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistration installationId: String?) {
        guard let installationId else { return }
        Task { @MainActor in await FriendsPushService.shared.registered(installationId) }
    }
}
