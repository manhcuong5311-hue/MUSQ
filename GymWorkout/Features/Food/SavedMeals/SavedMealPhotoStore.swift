//
//  SavedMealPhotoStore.swift
//  GymWorkout
//
//  The member's photos of their saved meals (2026-11-29, My meals), kept on
//  this device only and never uploaded: a square JPEG of at most 640 px at
//  Application Support/Daily/saved-meal-photos/<photo id>.jpg. Each photo
//  has an id of its own (`SavedMeal.photoID`), so taking a new one writes a
//  new file and no card or cache ever shows the old one; the old file goes
//  when the saved meal is saved with the new one (`DailyStore`).
//
//  Apart from the logged meals' pictures (`MealPhotoStore`), whose folder is
//  pruned of meals no longer in the log: a saved meal's photo isn't a logged
//  meal's. A meal logged from a saved meal gets its own copy there
//  (`copy(_:toMeal:)`), which stays with that meal whatever happens to the
//  saved one.
//
//  The camera's square card is a viewfinder over a 3:4 photo, so the photo
//  is cut to its middle square, what the card showed; one from the library
//  likewise, as the cards show a square.
//

import UIKit

nonisolated enum SavedMealPhotoStore {
    /// Photos already read, by photo id.
    nonisolated(unsafe) private static let cache: NSCache<NSUUID, UIImage> = {
        let cache = NSCache<NSUUID, UIImage>()
        cache.countLimit = 40
        return cache
    }()

    /// The longest side kept, in pixels: sharp enough for the editor's
    /// header on a 3x screen, small on disk.
    static let maxPixel: CGFloat = 640

    static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Daily", isDirectory: true)
            .appendingPathComponent("saved-meal-photos", isDirectory: true)
    }

    private static func url(for id: UUID) -> URL {
        folder.appendingPathComponent("\(id.uuidString).jpg")
    }

    /// Keeps the photo (cut to its middle square, at most 640 px) under a
    /// new id, which it returns: shown at once from memory, written to disk
    /// off the main thread. A photo that can't be encoded is still shown
    /// this launch.
    @MainActor
    @discardableResult
    static func save(_ photo: UIImage) -> UUID {
        let id = UUID()
        let square = squared(photo)
        cache.setObject(square, forKey: id as NSUUID)
        guard let data = square.jpegData(compressionQuality: 0.75) else { return id }
        let target = url(for: id)
        Task.detached(priority: .utility) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: target, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        return id
    }

    /// The photo with that id, when there is one.
    static func photo(id: UUID) -> UIImage? {
        if let cached = cache.object(forKey: id as NSUUID) { return cached }
        guard let image = UIImage(contentsOfFile: url(for: id).path) else { return nil }
        cache.setObject(image, forKey: id as NSUUID)
        return image
    }

    // MARK: Card-sized copies (review 2026-11-29)

    /// The cards' copies: a card's photo is about 100 pt wide, so 300 px is
    /// sharp on a 3x screen, and a copy is a tenth of a whole photo decoded
    /// (about 0.35 MB, not 1.6). Made off the main thread, once a launch.
    nonisolated(unsafe) private static let thumbnails: NSCache<NSUUID, UIImage> = {
        let cache = NSCache<NSUUID, UIImage>()
        cache.countLimit = 40
        return cache
    }()

    static let thumbnailPixel: CGFloat = 300

    /// The card-sized copy when it's already made; nil until `thumbnail(id:)`
    /// has made it. Memory only, cheap enough for a view's body.
    static func cachedThumbnail(id: UUID) -> UIImage? {
        thumbnails.object(forKey: id as NSUUID)
    }

    /// The card-sized copy, read and decoded off the main thread (from the
    /// photo in memory when it was just taken and its file may not be
    /// written yet). Nil when the photo is gone.
    static func thumbnail(id: UUID) async -> UIImage? {
        if let made = cachedThumbnail(id: id) { return made }
        let file = url(for: id)
        let made = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let source = cache.object(forKey: id as NSUUID) ?? UIImage(contentsOfFile: file.path) else { return nil }
            return source.preparingThumbnail(of: CGSize(width: thumbnailPixel, height: thumbnailPixel)) ?? source
        }.value
        if let made { thumbnails.setObject(made, forKey: id as NSUUID) }
        return made
    }

    static func delete(id: UUID) {
        cache.removeObject(forKey: id as NSUUID)
        thumbnails.removeObject(forKey: id as NSUUID)
        try? FileManager.default.removeItem(at: url(for: id))
    }

    /// A copy for a meal logged from the saved meal, under the meal's id
    /// (`MealPhotoStore`), so Today's rows and the meal editor show it and it
    /// goes with that meal. Nothing without a photo.
    @MainActor
    static func copy(_ id: UUID?, toMeal mealID: UUID) {
        guard let id, let photo = photo(id: id) else { return }
        MealPhotoStore.save(photo, for: mealID)
    }

    /// A logged meal's picture kept as a saved meal's photo too (saving a
    /// scanned meal to My meals): its new photo id, or nil when the meal
    /// has none.
    @MainActor
    static func adopt(mealPhotoOf mealID: UUID) -> UUID? {
        MealPhotoStore.photo(for: mealID).map { save($0) }
    }

    /// Removes photos no saved meal uses (a crash between writing a photo
    /// and saving the meal, a log restored from before). Only photos older
    /// than two days, and never when `ids` is empty, so a log that failed
    /// to load loses nothing.
    static func prune(keeping ids: Set<UUID>) {
        guard !ids.isEmpty,
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])
        else { return }
        let cutoff = Date().addingTimeInterval(-2 * 24 * 3600)
        for file in files where file.pathExtension == "jpg" {
            guard let id = UUID(uuidString: file.deletingPathExtension().lastPathComponent), !ids.contains(id) else { continue }
            let modified = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date()
            if modified < cutoff { try? FileManager.default.removeItem(at: file) }
        }
    }

    /// The photo's middle square, upright, at most 640 px, drawn at scale 1.
    @MainActor
    static func squared(_ image: UIImage) -> UIImage {
        let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let side = min(size.width, size.height)
        guard side > 0 else { return image }
        let target = min(side, maxPixel)
        let ratio = target / side
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: target, height: target), format: format).image { _ in
            let drawn = CGSize(width: size.width * ratio, height: size.height * ratio)
            image.draw(in: CGRect(x: (target - drawn.width) / 2, y: (target - drawn.height) / 2,
                                  width: drawn.width, height: drawn.height))
        }
    }
}
