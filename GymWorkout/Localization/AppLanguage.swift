//
//  AppLanguage.swift
//  GymWorkout
//
//  The language MUSQ is showing, as one value every feature reads
//  (2026-12-15, getting ready for languages after English and Vietnamese).
//  It is the app's own localization, the lproj iOS picked from the
//  iPhone's languages or the app's Language setting, not the device's
//  language: a phone set to a language MUSQ doesn't have shows English,
//  and the screens, the AI coach, the food words and dictation then agree.
//  iOS restarts the app when its language changes, so the values are
//  read once.
//

import Foundation

nonisolated enum AppLanguage {
    /// The lproj MUSQ is showing, as a BCP-47 tag: "en" or "vi" today,
    /// later "es", "pt-BR", "ja", "ko", "zh-Hant".
    static let tag: String = (Bundle.main.preferredLocalizations.first ?? "en")
        .replacingOccurrences(of: "_", with: "-")

    /// The tag's language alone: "en", "vi", "pt", "zh".
    static let code: String = String(tag.split(separator: "-").first ?? "en").lowercased()

    /// English or Vietnamese: the two languages every screen, sentence and
    /// pill on the models was checked in by eye. Guards for longer or
    /// differently built languages leave these two exactly as they were.
    static var isReviewed: Bool { code == "en" || code == "vi" }
}
