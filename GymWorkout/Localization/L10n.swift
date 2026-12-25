//
//  L10n.swift
//  GymWorkout
//
//  Vietnamese (2026-11-02) for text that lives in data rather than in view
//  literals: the coaching copy in SampleData, muscle, equipment and
//  difficulty names, stance notes and the x-ray demos. The app's own UI
//  strings go through Localizable.xcstrings the usual way (Text("…"),
//  String(localized:)).
//
//  The data table is `<lang>.lproj/Content.strings`, keyed by the English
//  string itself, so a sentence edited in SampleData simply shows in English
//  until it is translated again — Tools/localization lists those. Exercise
//  names never go through here: they stay English in every language.
//

import Foundation

enum L10n {
    /// The current language's version of a data string, or the string itself.
    static func content(_ english: String) -> String {
        guard !english.isEmpty else { return english }
        return Bundle.main.localizedString(forKey: english, value: english, table: "Content")
    }

    /// The language MUSQ is showing, in that language ("English",
    /// "Tiếng Việt"), for the Language row in Settings.
    static var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        let name = Locale(identifier: code).localizedString(forLanguageCode: code) ?? code
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    /// Items joined as a list in the language MUSQ is showing (2026-12-15).
    /// English and Vietnamese keep the joins every screen was checked
    /// with: "Chest, back & legs" and "Ngực, lưng và chân", from the
    /// catalog keys "%@, %@" and "%@ & %@". Other languages use the
    /// system's list format, which knows each language's own commas and
    /// "and" ("、" in Japanese, "e" before an i-sound in Spanish).
    static func list(_ items: [String]) -> String {
        let items = items.filter { !$0.isEmpty }
        guard AppLanguage.isReviewed else {
            // The app's language, not the device's: a phone set to a
            // language MUSQ lacks shows MUSQ in its next language.
            return items.formatted(.list(type: .and).locale(Locale(identifier: AppLanguage.tag)))
        }
        guard var joined = items.first else { return "" }
        for (index, item) in items.enumerated().dropFirst() {
            joined = index == items.count - 1
                ? String(localized: "\(joined) & \(item)", comment: "The last two items of a list, e.g. 'Chest, back & legs'")
                : String(localized: "\(joined), \(item)", comment: "Two items of a longer list, e.g. 'Chest, back'")
        }
        return joined
    }

    /// Names in a label slot, e.g. "Recovering: Chest, Back, Legs"
    /// (2026-12-15: the owner chose labels over sentences that put muscle
    /// or day names mid-sentence, so no language has to agree a verb or
    /// an adjective with them). Joined with the language's list comma
    /// only, the catalog key "%@, %@" ("、" in Japanese).
    static func labelList(_ items: [String]) -> String {
        let items = items.filter { !$0.isEmpty }
        guard var joined = items.first else { return "" }
        for item in items.dropFirst() {
            joined = String(localized: "\(joined), \(item)", comment: "Two items of a longer list, e.g. 'Chest, back'")
        }
        return joined
    }

    /// A muscle's or a machine's name, kept in capitals in the data
    /// ("PECTORALIS MAJOR", "EZ BAR"), in sentence case for the lines set in
    /// it (2026-12-24, the Train tab): "Pectoralis major", "EZ bar". German
    /// keeps the capital of its nouns and gets back the ß that capitals lose.
    static func sentenceCase(_ capitals: String) -> String {
        let locale = Locale(identifier: AppLanguage.tag)
        switch AppLanguage.code {
        case "ja", "ko", "zh": return capitals
        case "de":
            return [("Gross", "Groß"), ("Gesäss", "Gesäß"), ("+ Seitl.", "+ seitl."), ("Sz-", "SZ-")]
                .reduce(capitals.capitalized(with: locale)) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        default:
            // The EZ bar, the "barra W" of Brazil: letters that name a shape.
            let words = capitals.split(separator: " ").map { ["EZ", "W"].contains($0) ? String($0) : $0.lowercased(with: locale) }
            let line = words.joined(separator: " ")
            return line.prefix(1).uppercased(with: locale) + line.dropFirst()
        }
    }

    /// Whole sentences, each its own catalog key, shown one after the
    /// other (2026-12-15). Japanese and Chinese put no space between
    /// sentences; the other languages put one.
    static func sentences(_ parts: [String?]) -> String {
        let separator = AppLanguage.code == "ja" || AppLanguage.code == "zh" ? "" : " "
        return parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: separator)
    }
}

extension Date {
    /// The day of the month as a bare number, for a day's small circle or
    /// cell. The system's own form adds a word in Korean, Japanese and
    /// Chinese (24일, 24日), too wide there.
    var dayNumber: String {
        Calendar.current.component(.day, from: self).formatted(.number.grouping(.never))
    }
}

extension String {
    /// This data string as shown on screen, `L10n.content(self)`.
    var localizedContent: String { L10n.content(self) }

    /// A weekday or month name from the calendar's own lists
    /// (`shortWeekdaySymbols`), which have no capitalization context, as
    /// the first word of a chip or a label (2026-12-19): "Lun", "Seg."
    /// with the capital of the language MUSQ is showing. English and
    /// Vietnamese are left exactly as they were.
    nonisolated var sentenceStart: String {
        guard !AppLanguage.isReviewed, let first else { return self }
        return String(first).uppercased(with: Locale(identifier: AppLanguage.tag)) + dropFirst()
    }

    /// A Japanese headline that wraps between two phrases, never inside a
    /// word (2026-12-23): after a full stop or a comma, and where kana ends
    /// and a new word starts ("トレーニングの|準備ができています。"). Any two other
    /// characters are held together. Other languages are left as they are.
    nonisolated var headlineWrapped: String {
        guard AppLanguage.code == "ja" else { return self }
        return Self.wrappedBetweenPhrases(self)
    }

    /// Chinese, Japanese and Korean words in one piece (2026-12-24): a line
    /// may break between any two of their characters, which cuts a short
    /// label in half ("脂|肪 22 g"). Letters and digits are left as they are,
    /// so VoiceOver still reads a number as one.
    nonisolated var wordsHeldTogether: String {
        func isEastAsian(_ character: Character) -> Bool {
            guard let scalar = character.unicodeScalars.first?.value else { return false }
            return (0x3040...0x30FF).contains(scalar) || (0x3400...0x9FFF).contains(scalar) || (0xAC00...0xD7A3).contains(scalar)
        }
        var held = ""
        var last: Character?
        for character in self {
            if let last, isEastAsian(last), isEastAsian(character) { held += "\u{2060}" }
            held.append(character)
            last = character
        }
        return held
    }

    nonisolated static func wrappedBetweenPhrases(_ text: String) -> String {
        let characters = Array(text)
        guard var wrapped = characters.first.map({ String($0) }) else { return text }
        func isHiragana(_ character: Character) -> Bool { ("\u{3041}"..."\u{309F}").contains(character) }
        for (before, after) in zip(characters, characters.dropFirst()) {
            // "お疲れさま", "ご記録": the polite prefix belongs to its word.
            let endsPhrase = "。、！？!?".contains(before)
                || (isHiragana(before) && !isHiragana(after) && after.isLetter && !"おご".contains(before))
            let takesSpace = before.isWhitespace || after.isWhitespace
            wrapped += (endsPhrase || takesSpace ? "" : "\u{2060}") + String(after)
        }
        return wrapped
    }
}

extension Date.FormatStyle {
    /// This date format where the date opens a line, a title, a chip or a
    /// label (2026-12-19). Spanish and Portuguese write weekday and month
    /// names in lower case ("jueves", "segunda-feira"); here the format
    /// puts on the capital the language wants at the start: "Jueves ·
    /// Entrenado: Pecho.", "Qui., 17 de dez.". A date inside a sentence
    /// keeps the plain format. English and Vietnamese keep the format
    /// exactly as before, as every screen was checked in them.
    nonisolated var sentenceStart: Date.FormatStyle {
        guard !AppLanguage.isReviewed else { return self }
        var style = self
        style.capitalizationContext = .beginningOfSentence
        return style
    }
}
