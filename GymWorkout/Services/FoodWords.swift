//
//  FoodWords.swift
//  GymWorkout
//
//  The words a meal is typed or said in, for an app language after English
//  and Vietnamese (2026-12-15): one flat file per language,
//  Resources/FoodWords-<tag>.json (not in an .lproj), read by
//  FoodPhraseParser. Units, number words, "and" and "with", negations, meal
//  words, fillers and the like, how the language orders a food's name and
//  whether it writes spaces between words. A file that reads turns typed
//  and spoken meals on for its language (`FoodPhraseParser.supportsLanguage`,
//  `FoodLanguage.readsTypedMeals`), so none ships until its words are
//  written and checked. English and Vietnamese keep theirs in code
//  (`PhraseLexicon`), exactly as before, and never read a file. The format
//  is in Tools/food-table/FOOD_WORDS.md, with a template beside it.
//

import Foundation

nonisolated struct FoodWords: Sendable {
    /// A phrase a language's file says it reads, and the foods it gives.
    nonisolated struct Test: Sendable {
        nonisolated struct Food: Sendable {
            /// The table id it matches; nil for a food read without a match.
            var id: String?
            var count: Double?
            /// The grams it comes to (`ParsedFood.amountGrams`).
            var grams: Double?
            var kcal: Int?
            /// The food's words as read (`ParsedFood.name`, 2026-12-19).
            var name: String?
        }

        var phrase: String
        var foods: [Food]
    }

    /// The tag, as in the file's name ("es", "pt-BR", "zh-Hant").
    let language: String
    /// The word a food's name is about comes first ("arroz con pollo",
    /// Vietnamese); false: last ("fried rice", "鶏の唐揚げ").
    let headFirst: Bool
    /// Written without spaces between words (Japanese, Chinese): runs of
    /// Han and kana are split into the words the parser knows.
    let segment: Bool
    /// Diacritics tell the language's words apart, as Vietnamese tones do.
    let marksMatter: Bool
    /// Dictation locales, the best first ("es-ES", "es-MX").
    let speechLocales: [String]
    /// Endings written onto a word (Korean particles: "밥을", "우유랑"), cut
    /// off when what's before them is a word the parser knows.
    let particles: [String]
    /// Words cut short before an apostrophe and the next word (French "d’",
    /// "l’", "qu’", 2026-12-19): they come off as words of their own, as the
    /// names write them ("d’eau" is "d" and "eau").
    let elisions: [String]
    /// Ends of compounds written as one word that say what the food is
    /// (German "Brötchen", 2026-12-19): a word the names don't have reads as
    /// its longest such end ("Käsebrötchen" as "Brötchen").
    let compoundEnds: [String]
    /// A count said in words right after its food, with no unit (Indonesian
    /// "telur dua", 2026-12-20). Always so where `headFirst` is false.
    let countAfter: Bool

    /// Unit words by the family they belong to ("bowl": ["tazón",
    /// "tazones"]); the family decides how a food is counted.
    let units: [String: [String]]
    /// Units that may come before their number ("大さじ2").
    let unitsBeforeNumber: [String]
    /// Units that may follow their food with no number, one of them
    /// (Indonesian "bakso semangkuk", 2026-12-20).
    let unitsAfterFood: [String]
    /// Weight and volume words and their grams ("gramo": 1, "kilo": 1000,
    /// "litro": 1000); ml counts as grams.
    let weights: [String: Double]

    /// Number words and their values ("dos": 2, "veintidós": 22, "media":
    /// 0.5, "un par": 2).
    let numbers: [String: Double]
    /// Words that multiply the number before them ("mil": 1000, "docena":
    /// 12, "百": 100).
    let multipliers: [String: Double]
    /// Words inside a number ("treinta y dos"), never "and" there.
    let numberJoiners: [String]
    /// Words that make the number before them a fraction ("tres cuartos"),
    /// by their denominator ("cuarto": 4).
    let fractions: [String: Double]
    /// Half more after a number or a unit ("una taza y media", "1個半").
    let halfAfter: [String]
    /// Between an amount and its food ("200 g de arroz").
    let links: [String]
    /// Between two numbers in a name ("café 3 en 1").
    let inNames: [String]

    /// Words that join two foods ("y") and a dish's parts ("con").
    let and: [String]
    let with: [String]
    /// Eating and drinking, which start another food mid-phrase.
    let verbs: [String]
    /// What wasn't eaten: before a verb ("no comí"), alone ("me salté"),
    /// before a meal ("sin desayuno"), or after the food ("食べなかった").
    let negationsBeforeVerb: [String]
    let negationsAlone: [String]
    let negationsBeforeMeal: [String]
    let negationsAfter: [String]
    let negatedVerbs: [String]
    let meals: [String]
    let contrasts: [String]
    let leadJoiners: [String]
    let modifiers: [String]
    let fillers: [String]
    let stopwords: [String]
    let kcal: [String]
    let protein: [String]
    let fat: [String]
    let carbs: [String]
    let dateWords: [String]
    let dayParts: [String]
    let timeUnits: [String]
    let hourUnits: [String]
    let timeBefore: [String]
    let currencies: [String]
    /// Everyday words the table's names say another way ("coca": "cola").
    let synonyms: [String: String]
    /// Spellings read as the names write them.
    let spellings: [String: String]
    let plainWords: [String]
    let friedWords: [String]
    /// What a bare word usually means, by table id ("café": "black_coffee").
    let usual: [String: String]
    /// Plural endings and their singular ones ("es" → "", "ces" → "z").
    let plurals: [(plural: String, singular: String)]
    let tests: [Test]

    // MARK: Reading

    /// The file's version this app reads.
    static let version = 1

    /// A language's words: read on first use and kept; nil for English and
    /// Vietnamese (in code), and while no file that reads ships for it.
    static func named(_ language: String) -> FoodWords? {
        let code = language.split(separator: "-").first.map { $0.lowercased() } ?? ""
        guard !language.isEmpty, code != "en", code != "vi" else { return nil }
        return cache.words(language)
    }

    /// The bundled file for a language; nil when there's none or it doesn't
    /// read as version 1 for that language.
    static func load(_ language: String, bundle: Bundle = .main) -> FoodWords? {
        guard let url = bundle.url(forResource: "FoodWords-" + language, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try FoodWords(data: data, language: language)
        } catch {
            #if DEBUG
            print("FoodWords-\(language).json: \(error)")
            #endif
            return nil
        }
    }

    /// Reads a file: a key it can't read counts as empty rather than losing
    /// the rest; the version and the language must be right.
    init(data: Data, language: String) throws {
        guard let file = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw Self.error("not a JSON object")
        }
        guard (file["version"] as? NSNumber)?.intValue == Self.version else { throw Self.error("version must be \(Self.version)") }
        // A copied template or another language's file never reads as this one.
        guard file["language"] as? String == language else { throw Self.error("language must be \"\(language)\"") }
        self.language = language
        headFirst = (file["headFirst"] as? NSNumber)?.boolValue ?? false
        segment = (file["segment"] as? NSNumber)?.boolValue ?? false
        marksMatter = (file["marksMatter"] as? NSNumber)?.boolValue ?? false
        speechLocales = Self.strings(file["speechLocales"])
        particles = Self.strings(file["particles"])
        elisions = Self.strings(file["elisions"])
        compoundEnds = Self.strings(file["compoundEnds"])
        countAfter = (file["countAfter"] as? NSNumber)?.boolValue ?? false
        units = Self.groups(file["units"])
        unitsBeforeNumber = Self.strings(file["unitsBeforeNumber"])
        unitsAfterFood = Self.strings(file["unitsAfterFood"])
        weights = Self.numbers(file["weights"])
        numbers = Self.numbers(file["numbers"])
        multipliers = Self.numbers(file["multipliers"])
        numberJoiners = Self.strings(file["numberJoiners"])
        fractions = Self.numbers(file["fractions"])
        halfAfter = Self.strings(file["halfAfter"])
        links = Self.strings(file["links"])
        inNames = Self.strings(file["inNames"])
        and = Self.strings(file["and"])
        with = Self.strings(file["with"])
        verbs = Self.strings(file["verbs"])
        let negations = Self.groups(file["negations"])
        negationsBeforeVerb = negations["verb"] ?? []
        negationsAlone = negations["alone"] ?? []
        negationsBeforeMeal = negations["meal"] ?? []
        negationsAfter = negations["after"] ?? []
        negatedVerbs = Self.strings(file["negatedVerbs"])
        meals = Self.strings(file["meals"])
        contrasts = Self.strings(file["contrasts"])
        leadJoiners = Self.strings(file["leadJoiners"])
        modifiers = Self.strings(file["modifiers"])
        fillers = Self.strings(file["fillers"])
        stopwords = Self.strings(file["stopwords"])
        kcal = Self.strings(file["kcal"])
        protein = Self.strings(file["protein"])
        fat = Self.strings(file["fat"])
        carbs = Self.strings(file["carbs"])
        dateWords = Self.strings(file["dateWords"])
        dayParts = Self.strings(file["dayParts"])
        timeUnits = Self.strings(file["timeUnits"])
        hourUnits = Self.strings(file["hourUnits"])
        timeBefore = Self.strings(file["timeBefore"])
        currencies = Self.strings(file["currencies"])
        synonyms = Self.texts(file["synonyms"])
        spellings = Self.texts(file["spellings"])
        plainWords = Self.strings(file["plainWords"])
        friedWords = Self.strings(file["friedWords"])
        usual = Self.texts(file["usual"])
        plurals = ((file["plurals"] as? [Any]) ?? []).compactMap { pair in
            guard let pair = pair as? [String], pair.count == 2, !pair[0].isEmpty else { return nil }
            return (pair[0], pair[1])
        }
        tests = ((file["tests"] as? [Any]) ?? []).compactMap { test in
            guard let test = test as? [String: Any], let phrase = test["phrase"] as? String else { return nil }
            let foods = ((test["foods"] as? [Any]) ?? []).compactMap { food -> Test.Food? in
                guard let food = food as? [String: Any] else { return nil }
                return Test.Food(id: food["id"] as? String, count: (food["count"] as? NSNumber)?.doubleValue,
                                 grams: (food["grams"] as? NSNumber)?.doubleValue, kcal: (food["kcal"] as? NSNumber)?.intValue,
                                 name: food["name"] as? String)
            }
            return Test(phrase: phrase, foods: foods)
        }
    }

    private static func error(_ what: String) -> Error {
        DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "FoodWords: " + what))
    }

    /// A list of words, trimmed, empty ones left out.
    private static func strings(_ value: Any?) -> [String] {
        ((value as? [Any]) ?? []).compactMap { ($0 as? String).flatMap(word) }
    }

    /// Words with a number each ("dos": 2).
    private static func numbers(_ value: Any?) -> [String: Double] {
        var result: [String: Double] = [:]
        for (key, value) in (value as? [String: Any]) ?? [:] {
            guard let name = word(key), let number = value as? NSNumber, number.doubleValue.isFinite else { continue }
            result[name] = number.doubleValue
        }
        return result
    }

    /// Words with a word each ("coca": "cola").
    private static func texts(_ value: Any?) -> [String: String] {
        var result: [String: String] = [:]
        for (key, value) in (value as? [String: Any]) ?? [:] {
            guard let name = word(key), let text = (value as? String).flatMap(word) else { continue }
            result[name] = text
        }
        return result
    }

    /// Lists of words by name ("bowl": ["tazón"]).
    private static func groups(_ value: Any?) -> [String: [String]] {
        var result: [String: [String]] = [:]
        for (key, list) in (value as? [String: Any]) ?? [:] {
            let words = strings(list)
            if !words.isEmpty { result[key] = words }
        }
        return result
    }

    private static func word(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: Kept files

    private static let cache = Cache()

    /// Files read, by tag (nil: none, or one that doesn't read).
    private nonisolated final class Cache: @unchecked Sendable {
        private let lock = NSLock()
        private var files: [String: FoodWords?] = [:]

        func words(_ language: String) -> FoodWords? {
            lock.lock()
            defer { lock.unlock() }
            if let known = files[language] { return known }
            let words = FoodWords.load(language)
            files[language] = words
            return words
        }
    }
}
