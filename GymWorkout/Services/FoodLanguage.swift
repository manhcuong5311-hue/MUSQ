//
//  FoodLanguage.swift
//  GymWorkout
//
//  The language the food code works in (2026-12-15): the food table's
//  names and size words, the food search, and the words a meal is typed or
//  said in. English and Vietnamese exactly as before; another app language
//  once the app ships food names for it (Resources/FoodNames-<tag>.json,
//  `FoodNames`, Tools/food-table/README.md), English until then. The AI
//  calls send the app's own language instead (`AppLanguage.tag`): the
//  server writes in it.
//

import Foundation

nonisolated enum FoodLanguage {
    /// "en" or "vi", as the app always used; another app language ("es",
    /// "pt-BR") when its food names ship and read, else "en". Read once.
    static let tag: String = {
        switch AppLanguage.code {
        case "vi": return "vi"
        case "en": return "en"
        default: return FoodNames.current == nil ? "en" : AppLanguage.tag
        }
    }()

    /// Whether a meal typed or said in the app's language can be read into
    /// its foods: English and Vietnamese, and a language with its own phrase
    /// words (Resources/FoodWords-<tag>.json, read by FoodPhraseParser).
    /// Elsewhere the quick log's Food tab has no mic and no typed examples,
    /// which would only fail; a food's name typed there still finds it.
    static let readsTypedMeals: Bool = AppLanguage.isReviewed || hasPhraseWords

    /// The language a meal's words are read in (FoodPhraseParser): the food
    /// language, or the app's own when it has phrase words but no food names.
    static let phraseLanguage: String = !AppLanguage.isReviewed && hasPhraseWords ? AppLanguage.tag : tag

    /// The phrase language for words read with the food language `locale`:
    /// `phraseLanguage` for the app's own, `locale` itself otherwise (a
    /// check in another language), so English and Vietnamese read as always.
    static func phraseLanguage(for locale: String) -> String {
        locale == tag ? phraseLanguage : locale
    }

    /// The app language's FoodWords file ships and reads (2026-12-15).
    private static var hasPhraseWords: Bool {
        FoodPhraseParser.supportsLanguage(AppLanguage.tag)
    }

    /// A size word's plural category for an amount ("one" or "other"), by
    /// the language's rule for the amounts the app shows (½, 1, 1½, 2):
    /// Spanish says "one" for exactly 1; Brazilian Portuguese for anything
    /// under 2 (its whole part 0 or 1); Japanese, Korean and Chinese have
    /// no plural; any other language goes by English as the app words it
    /// ("one" up to 1: "¾ egg", "1½ eggs"). The same rule as
    /// Tools/food-table/build.py `names-check`.
    static func pluralCategory(_ count: Double, language: String) -> String {
        let tag = language.replacingOccurrences(of: "_", with: "-").lowercased()
        let code = tag.split(separator: "-").first.map(String.init) ?? tag
        switch code {
        case "es": return count == 1 ? "one" : "other"
        case "pt" where tag != "pt-pt": return count >= 0 && count < 2 ? "one" : "other"
        case "ja", "ko", "zh": return "other"
        default: return count <= 1 ? "one" : "other"
        }
    }
}
