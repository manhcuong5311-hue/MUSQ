//
//  FoodNames.swift
//  GymWorkout
//
//  The food table in a third language (2026-12-15): app-only data, one
//  flat file per language, Resources/FoodNames-<tag>.json (not in an
//  .lproj, never sent anywhere): each food's name and other names by its
//  table id, and the size words ("bowl", "egg") by their English word, in
//  the plural forms the language needs. English and Vietnamese stay in the
//  table itself (FoodTable.json, whose version this doesn't touch). Made
//  and checked with Tools/food-table/build.py (`names-template <tag>`,
//  `names-check <tag>`); the format is in Tools/food-table/README.md. No
//  file ships yet, so nothing here runs in English or Vietnamese.
//

import Foundation

nonisolated struct FoodNames: Sendable {
    /// A food's name in the language, and its other names for the search.
    nonisolated struct Food: Hashable, Sendable {
        var name: String
        var aka: [String]
    }

    /// The language's tag, as in the file's name ("es", "pt-BR").
    let language: String
    private let foods: [String: Food]
    /// Each English size word's forms, by plural category ("one", "other").
    private let sizes: [String: [String: String]]
    /// Every form of a size word, to all of its forms.
    private let forms: [String: [String: String]]

    /// What build.py's template puts before a word still to translate: a
    /// word with it counts as missing, and the English one shows.
    static let untranslated = "[translate]"

    // MARK: Reading

    /// The app language's names, read once on first use; nil in English and
    /// Vietnamese (the table has those) and while no file ships for it.
    static let current: FoodNames? = AppLanguage.isReviewed ? nil : load(AppLanguage.tag)

    /// A language's names: the app language's, else read on first use and
    /// kept (a check in another language); nil for English and Vietnamese.
    static func named(_ language: String) -> FoodNames? {
        guard language != "en", language != "vi" else { return nil }
        if let current, current.language == language { return current }
        return cache.names(language)
    }

    /// The bundled file for a language; nil when there's none or it doesn't
    /// read as version 1.
    static func load(_ language: String) -> FoodNames? {
        guard let url = Bundle.main.url(forResource: "FoodNames-" + language, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? FoodNames(data: data, language: language)
    }

    /// Reads a file. A food or size word it can't read is left out (it shows
    /// in English) rather than losing the rest.
    init(data: Data, language: String) throws {
        let file = try JSONDecoder().decode(FoodNamesFile.self, from: data)
        guard file.version == 1 else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "FoodNames: version \(file.version)"))
        }
        self.language = language
        var foods: [String: Food] = [:]
        for (id, value) in file.foods {
            guard let food = value.value, let name = Self.word(food.name) else { continue }
            foods[id] = Food(name: name, aka: (food.aka ?? []).compactMap(Self.word))
        }
        var sizes: [String: [String: String]] = [:]
        var forms: [String: [String: String]] = [:]
        // In order, so a form two size words share always finds the same set.
        for english in file.sizes.keys.sorted() {
            let words = (file.sizes[english]?.value ?? [:]).compactMapValues(Self.word)
            guard !words.isEmpty else { continue }
            sizes[english] = words
            for word in words.values where forms[word] == nil { forms[word] = words }
        }
        self.foods = foods
        self.sizes = sizes
        self.forms = forms
    }

    /// A word as written, trimmed; nil when empty or still to translate.
    private static func word(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix(untranslated) else { return nil }
        return trimmed
    }

    // MARK: Lookups

    /// A table food's name ("Huevo duro"); nil when the file hasn't got it.
    func name(_ id: String) -> String? {
        foods[id]?.name
    }

    /// A table food's other names, which the food search finds it by too.
    func otherNames(_ id: String) -> [String] {
        foods[id]?.aka ?? []
    }

    /// An English size word in the language, in its form for one ("one",
    /// else "other"); nil when the file hasn't got it.
    func sizeWord(_ english: String) -> String? {
        sizes[english].flatMap { $0["one"] ?? $0["other"] }
    }

    /// One of the language's size words in the form an amount needs
    /// (`FoodLanguage.pluralCategory`); nil for a word that isn't one.
    func form(of word: String, count: Double) -> String? {
        guard let words = forms[word] else { return nil }
        return words[FoodLanguage.pluralCategory(count, language: language)] ?? words["other"] ?? words["one"]
    }

    // MARK: Kept files

    private static let cache = Cache()

    /// Files read for a language other than the app's, by tag (nil: none).
    private nonisolated final class Cache: @unchecked Sendable {
        private let lock = NSLock()
        private var files: [String: FoodNames?] = [:]

        func names(_ language: String) -> FoodNames? {
            lock.lock()
            defer { lock.unlock() }
            if let known = files[language] { return known }
            let names = FoodNames.load(language)
            files[language] = names
            return names
        }
    }
}

// MARK: - The file

/// FoodNames-<tag>.json: `{"version": 1, "language": "<tag>", "sizes":
/// {"<English size word>": {"one": "…", "other": "…"}}, "foods": {"<food
/// id>": {"name": "…", "aka": ["…"]}}}`.
private nonisolated struct FoodNamesFile: Decodable {
    nonisolated struct RawFood: Decodable {
        var name: String
        var aka: [String]?
    }

    var version: Int
    var sizes: [String: FoodNamesLossy<[String: String]>]
    var foods: [String: FoodNamesLossy<RawFood>]

    private enum CodingKeys: String, CodingKey { case version, sizes, foods }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        sizes = try container.decodeIfPresent([String: FoodNamesLossy<[String: String]>].self, forKey: .sizes) ?? [:]
        foods = try container.decodeIfPresent([String: FoodNamesLossy<RawFood>].self, forKey: .foods) ?? [:]
    }
}

/// One value that may fail on its own.
private nonisolated struct FoodNamesLossy<Value: Decodable>: Decodable {
    var value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}
