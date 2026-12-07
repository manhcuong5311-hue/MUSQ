//
//  FriendsAvatars.swift
//  GymWorkout
//
//  MUSQ Friends profile photos (2026-12-05, owner: "thêm phần để avt
//  riêng"). A member may set one photo; the emoji stays (still required)
//  and shows everywhere the photo can't: while it loads, on any error, to
//  people who aren't friends yet (requests, Add a friend) and for members
//  with no photo. Only the member and their accepted friends see a photo.
//
//  Sending (FriendsService.setAvatar / removeAvatar, callables
//  friendsAvatarSet / friendsAvatarRemove): the picked picture's centred
//  square is drawn again at ≤ 512 px as JPEG ≤ 300 KB with no metadata
//  (FriendsPhotoImage.prepareAvatar); the server checks it with OpenAI
//  moderation before anyone else can see it (10 changes per UTC day).
//
//  Reading: a live Firestore listener on the member's own
//  friendInbox/{uid}/avatars (one copy per photo they may see, theirs and
//  each friend's, written only by the server) says whose photo is where
//  ("friendAvatars/{32 hex}.jpg", a new path for every upload, so a path
//  is a version and its bytes never change). Until that listener has
//  heard from the server, the paths friendsSync / friendsFeed returned
//  stand in (`path(for:fallback:)`). The JPEG is read like a photo
//  check-in's: Storage's REST endpoint with the member's ID token
//  (storage.rules allow it exactly while their inbox holds the copy; no
//  download URL is ever made).
//
//  Kept small: decoded at ≤ 320 px (the biggest avatar is 76 pt at 3×) in a
//  byte-bounded memory cache, and the JPEG on disk in Caches/friend-avatars
//  by avatar id. A photo leaves memory and disk as soon as its copy leaves
//  the live inbox (changed, removed, unfriended, blocked, account deleted);
//  the whole folder goes on sign-out or another account, and files unused
//  for 30 days at launch.
//
//  The listener starts and stops with the photo feed's
//  (FriendsPhotoService.startListening / stopListening / clear), on the same
//  Firestore instance.
//
//  DEBUG `-friends.sample`: sample friends carry made-up paths, drawn as
//  generated placeholders; setting a photo keeps it on the device.
//

import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import FirebaseFunctions
import Foundation
import ImageIO
import Observation
import UIKit

/// The server's limits (functions/src/friendsAvatarRules.ts), mirrored.
nonisolated enum FriendAvatarLimits {
    /// The JPEG's side when the picture allows it (never upscaled).
    static let side: CGFloat = 512
    /// Pictures smaller than this are refused (the server's floor too).
    static let minSide: CGFloat = 64
    /// The JPEG's bytes, before base64.
    static let maxBytes = 300_000
    static let jpegQualities: [CGFloat] = [0.8, 0.7, 0.6, 0.5]
    /// Photo changes per member per UTC day (refused ones count).
    static let changesPerDay = 10
    /// Decoded no larger than this on the device: the biggest avatar
    /// (76 pt) at 3×, with a little to spare.
    static let displayPixels = 320
}

/// friendInbox/{uid}/avatars/{avatarId}: one profile photo the member may
/// see, theirs (`authorId` "me") or a friend's (`authorId` = `Friend.id`).
/// No uid of anyone in it.
nonisolated struct FriendAvatarCopy: Hashable, Identifiable, Sendable {
    /// The avatar id (32 lowercase hex), also the document id.
    var id: String
    var authorId: String
    var isMine: Bool
    /// "friendAvatars/{id}.jpg"
    var imagePath: String
    /// Pixels (square), 64–512.
    var side: Int
    /// ISO 8601: when the photo was set.
    var updatedAt: String?

    /// nil when the document lacks a well-formed image path.
    init?(documentId: String, data: [String: Any]) {
        guard let path = FriendsPhotoFields.text(data["imagePath"]),
              let avatarId = FriendsAvatarImage.avatarId(in: path) else { return nil }
        let author = FriendsPhotoFields.text(data["authorId"]) ?? "me"
        self.id = avatarId
        self.authorId = author
        self.isMine = data["isMine"] as? Bool ?? (author == "me")
        self.imagePath = path
        self.side = FriendsPhotoFields.int(data["side"]) ?? Int(FriendAvatarLimits.side)
        self.updatedAt = FriendsPhotoFields.time(data["updatedAt"])
    }

    var updatedDate: Date? { updatedAt.flatMap(FriendsTime.date) }
}

nonisolated enum FriendAvatarError: Error, Equatable, Sendable {
    /// OpenAI moderation refused the photo (it counts toward the day's 10).
    case rejected
    /// 10 photo changes today (UTC).
    case dailyLimit
    /// Moderation couldn't be reached (not counted).
    case checkUnavailable
    /// The picture's shorter side is under 64 px.
    case tooSmall
    /// Still over 300 KB at JPEG 0.5, or the server said "image too large".
    case tooLarge
    /// The picker gave nothing readable, or the server couldn't read it.
    case unreadableImage
    /// The server failed storing it (not counted): try again.
    case failed
    case friends(FriendsError)

    var message: String {
        switch self {
        case .rejected:
            return String(localized: "This photo can't be used. Pick another one.",
                          comment: "Friends profile photo error: OpenAI moderation refused the photo")
        case .dailyLimit:
            return String(localized: "That's \(FriendAvatarLimits.changesPerDay) photo changes today. Try again tomorrow.",
                          comment: "Friends profile photo error: the daily cap on changing the photo (10)")
        case .checkUnavailable:
            return String(localized: "Photos can't be checked right now. Try again later.",
                          comment: "Friends profile photo error: the automatic safety check is unavailable")
        case .tooSmall:
            return String(localized: "This photo is too small.",
                          comment: "Friends profile photo error: under 64 pixels")
        case .tooLarge:
            return String(localized: "This photo is too big.", comment: "Friends photo error")
        case .unreadableImage:
            return String(localized: "This photo can't be read.", comment: "Friends photo error")
        case .failed:
            return String(localized: "Couldn't save your photo. Try again.",
                          comment: "Friends profile photo error: the server failed storing it")
        case .friends(let inner):
            return inner.message
        }
    }

    /// The server's errors (functions/src/reasons.ts and friendsAvatar.ts),
    /// read before FriendsService.map, which would take "avatar-limit" for
    /// the friends cap and an unknown precondition for a server fault.
    static func map(_ error: Error) -> FriendAvatarError {
        if let known = error as? FriendAvatarError { return known }
        if let friends = error as? FriendsError { return .friends(friends) }
        let ns = error as NSError
        if ns.domain == FunctionsErrorDomain, let code = FunctionsErrorCode(rawValue: ns.code) {
            let message = ns.localizedDescription.lowercased()
            if message.contains("avatar-not-allowed") { return .rejected }
            if message.contains("avatar-limit") { return .dailyLimit }
            if code == .unavailable && message.contains("ai-unavailable") { return .checkUnavailable }
            if message.hasPrefix("image") { return message.contains("too large") ? .tooLarge : .unreadableImage }
            switch code {
            case .internal, .aborted, .dataLoss, .unknown: return .failed
            default: break
            }
        }
        return .friends(FriendsService.map(error))
    }

    /// A rare clash with another write to the profile ("aborted: try
    /// again"): worth one more try at once.
    static func isConflict(_ error: Error) -> Bool {
        let ns = error as NSError
        return ns.domain == FunctionsErrorDomain && FunctionsErrorCode(rawValue: ns.code) == .aborted
    }
}

/// Profile photos on the device: paths, decoding and the disk cache.
nonisolated enum FriendsAvatarImage {
    /// Files unused this long are removed at launch.
    static let maxAge: TimeInterval = 30 * 24 * 60 * 60
    /// Files written this recently stay through a clean that doesn't list
    /// them (an upload's, before the live inbox carries it).
    static let graceAge: TimeInterval = 10 * 60

    /// The avatar id in a Storage path ("friendAvatars/{32 hex}.jpg"); nil
    /// for anything else.
    static func avatarId(in path: String) -> String? {
        let prefix = "friendAvatars/"
        let suffix = ".jpg"
        guard path.hasPrefix(prefix), path.hasSuffix(suffix),
              path.count == prefix.count + 32 + suffix.count else { return nil }
        let id = String(path.dropFirst(prefix.count).dropLast(suffix.count))
        return isAvatarId(id) ? id : nil
    }

    /// 32 lowercase hex characters.
    static func isAvatarId(_ id: String) -> Bool {
        id.unicodeScalars.count == 32
            && id.unicodeScalars.allSatisfy { (48...57).contains($0.value) || (97...102).contains($0.value) }
    }

    /// Decoded at once at ≤ `maxPixel` on the longer side (call it off the
    /// main thread), so drawing it never decodes on the main thread.
    static func thumbnail(_ data: Data, maxPixel: Int = FriendAvatarLimits.displayPixels) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }

    // MARK: Disk cache

    static var directory: URL? {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let dir = caches.appendingPathComponent("friend-avatars", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func fileURL(_ id: String) -> URL? {
        guard isAvatarId(id) else { return nil }
        return directory?.appendingPathComponent(id + ".jpg")
    }

    /// The photo from disk, or nil. Reading it marks it used (the 30-day
    /// clean keeps it).
    static func readDisk(_ id: String) -> UIImage? {
        guard let url = fileURL(id), let data = try? Data(contentsOf: url) else { return nil }
        try? FileManager.default.setAttributes([.modificationDate: Date()],
                                               ofItemAtPath: url.path(percentEncoded: false))
        return thumbnail(data)
    }

    static func writeDisk(_ id: String, data: Data) {
        guard let url = fileURL(id) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func removeDisk(_ id: String) {
        guard let url = fileURL(id) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// `all`: empties the folder (sign-out, another account). `keep`: removes
    /// every photo not in it (the live inbox's ids), except files written in
    /// the last minutes. Neither: removes files unused for 30 days.
    static func cleanDisk(keep: Set<String>? = nil, all: Bool = false, now: Date = Date()) {
        guard let dir = directory,
              let files = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
        for file in files {
            let id = file.deletingPathExtension().lastPathComponent
            let modified = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            let age = modified.map { now.timeIntervalSince($0) } ?? .infinity
            let remove: Bool
            if all {
                remove = true
            } else if let keep {
                remove = !keep.contains(id) && age > graceAge
            } else {
                remove = age > maxAge
            }
            if remove { try? FileManager.default.removeItem(at: file) }
        }
    }

    // MARK: Download

    enum Fetched: Sendable {
        /// Decoded for display, and the JPEG as it came (for the disk).
        case image(UIImage, Data)
        /// 401/403/404: the member can't see it (any more).
        case gone
        /// Offline, a server error, or not a picture.
        case failed
    }

    static func fetch(_ source: FriendsPhotoImage.Source) async -> Fetched {
        do {
            let data = try await FriendsPhotoImage.download(source)
            guard let image = thumbnail(data) else { return .failed }
            return .image(image, data)
        } catch FriendsPhotoError.gone {
            return .gone
        } catch {
            return .failed
        }
    }

    /// DEBUG sample screens: a gradient with a person, standing in for a photo.
    static func placeholder(_ id: String) -> UIImage {
        let side = CGFloat(FriendAvatarLimits.displayPixels)
        return FriendsPhotoImage.placeholder(seed: id, symbol: "person.fill", size: CGSize(width: side, height: side))
    }
}

/// A profile photo ready to send: the JPEG for the server and a small copy
/// to show at once.
struct FriendsAvatarDraft: Identifiable {
    let id = UUID()
    var prepared: FriendsPhotoImage.PreparedAvatar
    var thumbnail: UIImage
}

@MainActor
@Observable
final class FriendsAvatarService {
    static let shared = FriendsAvatarService()

    /// The live inbox's copies by person: "me" or a friend id.
    private(set) var copies: [String: FriendAvatarCopy] = [:]
    /// The listener is attached and has heard from the server for this
    /// account: from then on its copies decide whose photo shows.
    private(set) var loaded = false
    /// A photo is being sent or removed.
    private(set) var isSaving = false
    /// The member's own photo on its way (a small copy): their avatar shows
    /// it, with a spinner, until the server has it.
    private(set) var pendingMine: UIImage?
    /// What became of a photo sent without waiting (the first setup, whose
    /// screen is gone by then), for the Friends tab's toast; the tab sets it
    /// back to nil once shown.
    var notice: String?

    /// Right after a set or remove, the member's photo as the server answered
    /// (the live copy can come a moment after the answer).
    private var expectedMine: Expected?

    @ObservationIgnored private var registration: ListenerRegistration?
    @ObservationIgnored private var listeningUID: String?
    /// Bumped by every attach and detach, so a late callback of an old
    /// listener changes nothing.
    @ObservationIgnored private var listenerGeneration = 0
    @ObservationIgnored private var heardFromServer = false
    /// Bumped by `clear()`: work started before it doesn't land after it.
    @ObservationIgnored private var generation = 0
    /// Photos the server wouldn't send (no access): not asked for again
    /// until their copy comes back into the live inbox.
    @ObservationIgnored private var refused: Set<String> = []
    /// Decoded photos by avatar id, bounded by bytes (≈ 400 KB each).
    @ObservationIgnored private let memory = NSCache<NSString, UIImage>()
    @ObservationIgnored private var loading: [String: Task<UIImage?, Never>] = [:]
    @ObservationIgnored private var diskCleaned = false

    private struct Expected {
        var path: String?
        var since: Date
    }

    /// How long the answer of a set or remove outranks the live inbox.
    private static let expectWindow: TimeInterval = 20

    private init() {
        memory.countLimit = 120
        memory.totalCostLimit = 24 * 1024 * 1024
    }

    var usesSampleData: Bool { FriendsService.shared.usesSampleData }

    // MARK: Whose photo

    /// The Storage path of the photo to show for a person ("me" or a friend
    /// id), nil for the emoji. `fallback` is the path a callable returned
    /// with them (a feed item's, a nudge's). Once the live inbox has loaded,
    /// it decides; before that the callables' paths stand in. Request
    /// senders, non-friend commenters and anyone else get nil.
    func path(for authorId: String?, fallback: String? = nil) -> String? {
        guard let authorId, !authorId.isEmpty else { return nil }
        if authorId == "me", let expected = expectedMine,
           Date().timeIntervalSince(expected.since) < Self.expectWindow {
            return expected.path
        }
        if loaded { return copies[authorId]?.imagePath }
        let friends = FriendsService.shared
        if authorId == "me", let me = friends.me { return me.avatarPath }
        return fallback ?? friends.friend(authorId)?.avatarPath
    }

    /// The member's own photo (path), when they have one.
    var myPath: String? { path(for: "me") }

    // MARK: Images

    /// The photo if it's already in memory (a first frame without a flash).
    func cachedImage(path: String) -> UIImage? {
        guard let id = FriendsAvatarImage.avatarId(in: path) else { return nil }
        return memory.object(forKey: id as NSString)
    }

    /// The photo at `path`: memory, then disk, then the network; nil when it
    /// can't be had (no access, offline). Decoded off the main thread; asked
    /// twice at once, it loads once.
    func image(path: String) async -> UIImage? {
        guard let id = FriendsAvatarImage.avatarId(in: path) else { return nil }
        if let hit = memory.object(forKey: id as NSString) { return hit }
        if refused.contains(id) { return nil }
        if let running = loading[id] { return await running.value }
        let sample = usesSampleData
        // In `loading` before anything awaits, so a second caller waits for
        // this one instead of fetching a token and the photo again.
        let task = Task<UIImage?, Never> { [weak self] in
            let local = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                if let onDisk = FriendsAvatarImage.readDisk(id) { return onDisk }
                return sample ? FriendsAvatarImage.placeholder(id) : nil
            }.value
            if let local { return local }
            if sample { return nil }
            guard let source = await self?.source(path: path) else { return nil }
            let fetched = await Task.detached(priority: .userInitiated) {
                await FriendsAvatarImage.fetch(source)
            }.value
            switch fetched {
            case .image(let image, let data):
                if !Task.isCancelled {
                    Task.detached(priority: .utility) { FriendsAvatarImage.writeDisk(id, data: data) }
                }
                return image
            case .gone:
                self?.refused.insert(id)
                return nil
            case .failed:
                return nil
            }
        }
        loading[id] = task
        let image = await task.value
        // Only if it's still this load (forget/clear may have cancelled it).
        guard loading[id] == task else { return task.isCancelled ? nil : image }
        loading[id] = nil
        if let image { memory.setObject(image, forKey: id as NSString, cost: Self.cost(of: image)) }
        return image
    }

    // MARK: Listening

    /// Attaches the live inbox listener (FriendsPhotoService.startListening
    /// calls it with the feed's, on the same Firestore); safe to call again.
    func startListening(uid: String, db: Firestore) {
        cleanDiskOnce()
        if let listeningUID, listeningUID != uid { clear() }
        guard registration == nil else { return }
        listeningUID = uid
        heardFromServer = false
        listenerGeneration += 1
        let attach = listenerGeneration
        let query = db.collection("friendInbox").document(uid).collection("avatars")
        // Metadata changes too: a snapshot from the cache (offline, or a
        // restart with nothing cached) isn't the server's word, so it waits
        // for the one that is.
        registration = query.addSnapshotListener(includeMetadataChanges: true) { [weak self] snapshot, error in
            MainActor.assumeIsolated {
                guard let self, self.listenerGeneration == attach, self.listeningUID == uid else { return }
                if error != nil {
                    // Rules not deployed yet, signed out meanwhile…: the
                    // callables' paths stand in until the next start.
                    self.registration?.remove()
                    self.registration = nil
                    self.listenerGeneration += 1
                    self.heardFromServer = false
                    self.loaded = false
                    return
                }
                guard let snapshot else { return }
                if snapshot.metadata.isFromCache {
                    guard self.heardFromServer else { return }
                    self.apply(snapshot.documents, prune: false)
                } else {
                    let first = !self.heardFromServer
                    self.heardFromServer = true
                    self.apply(snapshot.documents, prune: first)
                }
            }
        }
    }

    /// Detaches the listener; the callables' paths stand in until the next
    /// start (what's cached stays).
    func stopListening() {
        registration?.remove()
        registration = nil
        listenerGeneration += 1
        heardFromServer = false
        loaded = false
    }

    /// Clears everything (signed out, another account, account deleted):
    /// memory and the whole disk folder.
    func clear() {
        stopListening()
        listeningUID = nil
        generation += 1
        copies = [:]
        expectedMine = nil
        pendingMine = nil
        notice = nil
        refused = []
        memory.removeAllObjects()
        loading.values.forEach { $0.cancel() }
        loading = [:]
        Task.detached(priority: .utility) { FriendsAvatarImage.cleanDisk(all: true) }
    }

    /// A friend removed or blocked here: their photo leaves memory and disk
    /// at once (the server takes their copy away too).
    func forget(authorId: String, path: String? = nil) {
        guard authorId != "me" else { return }
        var ids = Set<String>()
        if let copy = copies.removeValue(forKey: authorId) { ids.insert(copy.id) }
        if let path, let id = FriendsAvatarImage.avatarId(in: path) { ids.insert(id) }
        forgetImages(ids)
    }

    private func apply(_ documents: [QueryDocumentSnapshot], prune: Bool) {
        var next: [String: FriendAvatarCopy] = [:]
        for document in documents {
            guard let copy = FriendAvatarCopy(documentId: document.documentID, data: document.data()) else { continue }
            // One photo per person; two only for a moment mid-change, when
            // the newer one wins.
            if let other = next[copy.authorId],
               (other.updatedDate ?? .distantPast) > (copy.updatedDate ?? .distantPast) { continue }
            next[copy.authorId] = copy
        }
        let before = Set(copies.values.map(\.id))
        let after = Set(next.values.map(\.id))
        if next != copies { copies = next }
        if !loaded { loaded = true }
        // Back in the inbox (friends again): worth asking for again.
        refused.subtract(after.subtracting(before))
        if let expected = expectedMine, next["me"]?.imagePath == expected.path { expectedMine = nil }
        // Photos the member can't see any more leave the device.
        forgetImages(before.subtracting(after))
        if prune {
            // Also those that went while nothing listened.
            var keep = after
            if let path = expectedMine?.path, let id = FriendsAvatarImage.avatarId(in: path) { keep.insert(id) }
            Task.detached(priority: .utility) { FriendsAvatarImage.cleanDisk(keep: keep) }
        }
    }

    /// Drops photos from memory and from the disk cache.
    private func forgetImages(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        for id in ids {
            memory.removeObject(forKey: id as NSString)
            loading.removeValue(forKey: id)?.cancel()
        }
        Task.detached(priority: .utility) { for id in ids { FriendsAvatarImage.removeDisk(id) } }
    }

    private func cleanDiskOnce() {
        guard !diskCleaned else { return }
        diskCleaned = true
        Task.detached(priority: .background) { FriendsAvatarImage.cleanDisk() }
    }

    // MARK: Setting and removing

    /// The picked picture made ready to send, off the main thread (its
    /// centred square, ≤ 512 px, JPEG ≤ 300 KB, no metadata). Errors are
    /// `FriendAvatarError`.
    func prepare(_ image: UIImage) async throws -> FriendsAvatarDraft {
        do {
            let (prepared, thumbnail) = try await Task.detached(priority: .userInitiated) {
                () throws -> (FriendsPhotoImage.PreparedAvatar, UIImage) in
                // Pictures from MUSQ's camera and the picker are ≤ 2,048 px
                // already; anything bigger is brought down first.
                let prepared = try FriendsPhotoImage.prepareAvatar(FriendsPhotoImage.displayCopy(image))
                guard let thumbnail = FriendsAvatarImage.thumbnail(prepared.data) else {
                    throw FriendAvatarError.unreadableImage
                }
                return (prepared, thumbnail)
            }.value
            return FriendsAvatarDraft(prepared: prepared, thumbnail: thumbnail)
        } catch {
            throw FriendAvatarError.map(error)
        }
    }

    /// Sends a photo. The member's own avatar shows it at once (with a
    /// spinner); once the server has checked it, it's live for them and
    /// every friend, and shown from what was sent (no download). Errors are
    /// `FriendAvatarError`; the avatar goes back to what it was.
    func upload(_ draft: FriendsAvatarDraft) async throws {
        guard !isSaving else { return }
        isSaving = true
        pendingMine = draft.thumbnail
        defer {
            isSaving = false
            if pendingMine === draft.thumbnail { pendingMine = nil }
        }
        let generation = self.generation
        let old = myPath
        let me: FriendMe
        do {
            me = try await FriendsService.shared.setAvatar(draft.prepared)
        } catch {
            throw FriendAvatarError.map(error)
        }
        guard generation == self.generation, let path = me.avatarPath,
              let id = FriendsAvatarImage.avatarId(in: path) else { return }
        memory.setObject(draft.thumbnail, forKey: id as NSString, cost: Self.cost(of: draft.thumbnail))
        refused.remove(id)
        expectedMine = Expected(path: path, since: Date())
        let data = draft.prepared.data
        Task.detached(priority: .utility) { FriendsAvatarImage.writeDisk(id, data: data) }
        if let old, let oldId = FriendsAvatarImage.avatarId(in: old), oldId != id { forgetImages([oldId]) }
    }

    /// Sends the first setup's photo without waiting (its screen goes once
    /// the profile exists); a failure comes back as `notice`.
    func startUpload(_ draft: FriendsAvatarDraft) {
        Task {
            do {
                try await upload(draft)
            } catch {
                notice = FriendAvatarError.map(error).message
            }
            // What `showPending` put up goes either way (shown from the
            // cache on success).
            cancelPending(draft)
        }
    }

    /// Shows a photo in the member's own avatar before it's sent (the first
    /// setup, while the profile is made).
    func showPending(_ draft: FriendsAvatarDraft) {
        pendingMine = draft.thumbnail
    }

    func cancelPending(_ draft: FriendsAvatarDraft) {
        if pendingMine === draft.thumbnail { pendingMine = nil }
    }

    /// Takes the member's photo down for every friend at once (never
    /// capped). Errors are `FriendAvatarError`.
    func remove() async throws {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let generation = self.generation
        let old = myPath
        do {
            _ = try await FriendsService.shared.removeAvatar()
        } catch {
            throw FriendAvatarError.map(error)
        }
        guard generation == self.generation else { return }
        expectedMine = Expected(path: nil, since: Date())
        if let old, let id = FriendsAvatarImage.avatarId(in: old) { forgetImages([id]) }
    }

    // MARK: Firebase

    /// Storage's REST URL for the photo and the member's ID token.
    private func source(path: String) async -> FriendsPhotoImage.Source? {
        guard AIService.shared.isConfigured, FirebaseApp.app() != nil,
              let bucket = FirebaseApp.app()?.options.storageBucket, !bucket.isEmpty,
              let user = Auth.auth().currentUser,
              let token = try? await user.getIDToken() else { return nil }
        var emulator = false
        #if DEBUG
        emulator = AIService.usesEmulator
        #endif
        guard let url = FriendsPhotoImage.storageURL(bucket: bucket, path: path, emulator: emulator) else { return nil }
        return FriendsPhotoImage.Source(url: url, bearer: token)
    }

    /// Bytes a decoded image holds (the memory cache's cost).
    nonisolated private static func cost(of image: UIImage) -> Int {
        guard let cg = image.cgImage else {
            return Int(image.size.width * image.scale * image.size.height * image.scale * 4)
        }
        return cg.bytesPerRow * cg.height
    }
}
