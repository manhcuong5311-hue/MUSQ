//
//  SavedMeal.swift
//  GymWorkout
//
//  My meals (2026-11-29, the owner's "Bữa của tôi", layout "A · Thẻ ảnh"):
//  meals the member eats again and again, saved with their foods at the
//  portions eaten, a usual meal of the day and, if they like, their own
//  photo, so logging one is a single tap on its card: on the quick log's
//  Food tab, between the say/type card and TODAY, and in the popup the tab
//  bar's big button opens when it is held.
//
//  - The foods are kept exactly as a logged meal keeps them
//    (`MealEntry.Item`: grams, count, the table's ref, the basis, the
//    numbers before rounding), so a tap logs the same meal again, number for
//    number; half or one and a half portions scale them as the meal editor
//    would (`SavedMealPortions`). A saved meal made from a logged one drops
//    what the scan sent about the photo (its own grams and calories), which
//    describe that one photo, not the meal.
//  - The usual meal of the day (`slot`, nil for any) only says what the meal
//    is usually for: the suggestions put it first at that meal, and its card
//    says "For dinner". It never decides where a meal logged from it goes:
//    that's the meal it is time for, or the tile the quick log came from
//    (`DailyStore.logSavedMeal`).
//  - The photo stays on this device (`SavedMealPhotoStore`), named by an id
//    of its own (`photoID`), so a new photo is a new file and a card never
//    shows the old one from a cache. A meal logged from a saved meal gets a
//    copy under its own id (`MealPhotoStore`), which stays when the saved
//    meal is changed or deleted.
//  - Habits aren't stored: they are read from the meals logged from a saved
//    meal (`MealEntry.savedMealID`), so an undo or a deleted meal takes its
//    log out of them at once (`SavedMealSuggestions`).
//  - Kept with the day's log in daily.json (`DailyStore`), up to 30, in the
//    member's order (a new one first), and read leniently: a saved meal that
//    can't be read is left out, a food that can't be read is left out of its
//    meal, and a field that can't be read takes its default, so nothing
//    about My meals ever sets the whole file aside. A build from before My
//    meals ignores them.
//

import Foundation

/// One of the member's saved meals: tap its card to log it.
struct SavedMeal: Codable, Hashable, Identifiable {
    var id = UUID()
    /// What the member called it; empty only in a file edited by hand (its
    /// foods' names then stand in, `displayName`).
    var name: String
    /// The foods at the portions eaten, as a logged meal holds them, so
    /// logging it reproduces them.
    var items: [MealEntry.Item]
    /// The meal of the day it is usually for; nil, any.
    var slot: MealSlot? = nil
    /// The member's photo of it, on this device only (`SavedMealPhotoStore`);
    /// nil without one.
    var photoID: UUID? = nil
    var createdAt = Date()

    /// The most the member keeps.
    static let maxCount = 30
    /// The longest name the editor takes.
    static let nameLimit = 60
}

extension SavedMeal {
    var kcal: Int { items.reduce(0) { $0 + $1.kcal } }
    var proteinG: Int { items.reduce(0) { $0 + $1.proteinG } }
    var fatG: Int { items.reduce(0) { $0 + $1.fatG } }
    var carbsG: Int { items.reduce(0) { $0 + $1.carbsG } }

    /// Whether its protein, fat and carbs mean something (`MealEntry.carriesMacros`):
    /// not when every food was typed in by hand without any.
    var carriesMacros: Bool { items.contains { $0.carriesMacros(in: .manual) } }

    /// The food giving the most energy: its emoji stands for the meal on a
    /// card with no photo, and the editor's one suggested change is to it.
    var mainItem: MealEntry.Item? { items.max { $0.kcal < $1.kcal } }

    /// The member's name for it, else its foods' ("Phở bò + Trứng luộc").
    var displayName: String {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard typed.isEmpty else { return typed }
        return Self.title(from: items)
    }

    /// A name from foods, as the quick log names a typed meal
    /// (`QuickLogText.mealTitle`): one food's name, two joined, or the first
    /// and how many more.
    static func title(from items: [MealEntry.Item]) -> String {
        var seen = Set<String>()
        let names = items.map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
        guard let first = names.first else { return String(localized: "Meal") }
        switch names.count {
        case 1: return first
        case 2: return String(localized: "\(first) + \(names[1])", comment: "A typed meal's name from its two foods: Beef pho + Boiled egg")
        default:
            return String(localized: "\(first) + \(names.count - 1) more",
                          comment: "A typed meal's name from its first food and how many others: Beef pho + 2 more")
        }
    }

    /// A saved meal of a logged one (the meal editor's "Save to My meals",
    /// the quick log's "Also save to My meals", an offer for a meal logged
    /// again and again): its name (or `name`), its foods at their portions
    /// with ids of their own, and its meal of the day as the usual one. The
    /// photo is copied by the caller (`DailyStore.saveMeal`, the editor).
    init(from meal: MealEntry, name: String? = nil, now: Date = Date()) {
        let typed = (name ?? meal.title).trimmingCharacters(in: .whitespacesAndNewlines)
        let items = meal.items.map { Self.savedItem($0, mealSource: meal.source) }
        self.init(name: String((typed.isEmpty ? Self.title(from: items) : typed).prefix(Self.nameLimit)),
                  items: items, slot: meal.mealSlot, createdAt: now)
    }

    /// A logged food as a saved meal keeps it: a new id, and what it is
    /// (typed in by hand, the table's, an estimate) said outright for a food
    /// from before that was said (`MealReviewFood(saved:)`'s rule), so it
    /// reads the same whichever meal it is logged into. What the scan sent
    /// about the photo (its grams and calories, the AI model's own) is left
    /// behind with that photo.
    static func savedItem(_ item: MealEntry.Item, mealSource: MealEntry.Source) -> MealEntry.Item {
        var saved = item
        saved.id = UUID()
        if saved.basis == nil {
            if saved.ref == nil && mealSource == .manual {
                saved.basis = MealReviewFood.manualBasis
            } else {
                saved.basis = saved.ref == nil ? "estimate" : "table"
            }
        }
        saved.aiGrams = nil
        saved.aiKcal = nil
        saved.modelGrams = nil
        saved.modelKcal = nil
        return saved
    }

    /// The list as My meals keeps it: no id twice, names no longer than the
    /// editor takes, only meals with foods, at most 30 (the first ones, in
    /// the member's order).
    static func normalized(_ list: [SavedMeal]) -> [SavedMeal] {
        var ids = Set<UUID>()
        var meals: [SavedMeal] = []
        for meal in list where !meal.items.isEmpty {
            var meal = meal
            if !ids.insert(meal.id).inserted {
                meal.id = UUID()
                ids.insert(meal.id)
            }
            if meal.name.count > nameLimit { meal.name = String(meal.name.prefix(nameLimit)) }
            meals.append(meal)
            if meals.count == maxCount { break }
        }
        return meals
    }

    /// Written out so a saved meal from a later build, or edited by hand,
    /// still reads: only its foods are needed (one that can't be read is
    /// left out; none left and it isn't a meal); a missing or unknown id,
    /// name, meal of the day, photo or date takes its default. In an
    /// extension, so the memberwise initializer stays.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let items = (try? container.decode(SavedMealItems.self, forKey: .items))?.items ?? []
        guard !items.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .items, in: container, debugDescription: "A saved meal needs its foods")
        }
        self.items = items
        id = (try? container.decode(UUID.self, forKey: .id)) ?? UUID()
        name = (try? container.decode(String.self, forKey: .name)) ?? ""
        slot = (try? container.decodeIfPresent(MealSlot.self, forKey: .slot)) ?? nil
        photoID = (try? container.decodeIfPresent(UUID.self, forKey: .photoID)) ?? nil
        createdAt = (try? container.decode(Date.self, forKey: .createdAt)) ?? .distantPast
    }
}

/// My meals in daily.json, read one by one: one that can't be read is left
/// out rather than taking the whole file down with it (DailyStore sets an
/// unreadable daily.json aside), and anything but a list reads as none.
/// Written as the plain list.
struct SavedMealList: Codable {
    var meals: [SavedMeal]

    init(_ meals: [SavedMeal]) {
        self.meals = meals
    }

    init(from decoder: Decoder) throws {
        meals = []
        guard var list = try? decoder.unkeyedContainer() else { return }
        while !list.isAtEnd {
            if let meal = try? list.decode(SavedMeal.self) {
                meals.append(meal)
            } else if (try? list.decode(SavedMealSkipped.self)) == nil {
                // Nothing moves the list on: stop rather than spin.
                break
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(meals)
    }
}

/// A saved meal's foods, read one by one, as `SavedMealList` reads meals.
private struct SavedMealItems: Decodable {
    var items: [MealEntry.Item] = []

    init(from decoder: Decoder) throws {
        guard var list = try? decoder.unkeyedContainer() else { return }
        while !list.isAtEnd {
            if let item = try? list.decode(MealEntry.Item.self) {
                items.append(item)
            } else if (try? list.decode(SavedMealSkipped.self)) == nil {
                break
            }
        }
    }
}

/// Steps over one element that can't be read.
private struct SavedMealSkipped: Decodable {
    init(from decoder: Decoder) throws {}
}
