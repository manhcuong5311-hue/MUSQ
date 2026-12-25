//
//  ExerciseSearch.swift
//  GymWorkout
//
//  One search for the library's lifts, on the Exercises tab and in Train's
//  "Add exercise" (2026-12-24). Until then both looked for the letters as
//  typed, and "pull up", "push up", "T bar" or "close grip" found nothing:
//  a quarter of the names are written with a hyphen, two taps away on the
//  iPhone's keyboard.
//

import Foundation

enum ExerciseSearch {
    /// Whether a search finds a lift by its name, or by its muscle or its
    /// equipment, in English or as shown. An empty search finds them all.
    static func finds(_ exercise: Exercise, _ query: String) -> Bool {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { return true }
        // A list asks for every lift, several times over (its counts): the
        // library is searched once for what's typed.
        if last.query != typed { last = (typed, names(for: typed)) }
        return last.names.contains(exercise.name)
    }

    /// The same for a short list with words of its own (the stretches).
    static func finds(in texts: [String], _ query: String) -> Bool {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { return true }
        let entry = Entry(name: "", texts: texts), sought = Words(typed)
        return entry.holds(typed, sought) || entry.holdsEachWord(of: sought)
    }

    private static var last: (query: String, names: Set<String>) = ("", [])

    /// The lifts that hold what's typed, hyphens, spaces and accents aside.
    /// Without any, those that hold each of its words: "smith squat".
    private static func names(for typed: String) -> Set<String> {
        let query = Words(typed)
        let found = entries.filter { $0.holds(typed, query) }
        return Set((found.isEmpty ? entries.filter { $0.holdsEachWord(of: query) } : found).map(\.name))
    }

    private static let entries = SampleData.exercises.map {
        Entry(name: $0.name, texts: [$0.name, $0.meta, $0.localizedMeta])
    }

    /// What a lift can be found by.
    private struct Entry {
        let name: String
        let texts: [String]
        let words: [Words]

        init(name: String, texts: [String]) {
            self.name = name
            self.texts = texts
            words = texts.map(Words.init)
        }

        func holds(_ typed: String, _ query: Words) -> Bool {
            texts.contains { $0.localizedCaseInsensitiveContains(typed) } || words.contains { $0.holds(query) }
        }

        func holdsEachWord(of query: Words) -> Bool {
            let mine = words.flatMap { query.hasAccents ? $0.written : $0.plain }
            return (query.hasAccents ? query.written : query.plain).allSatisfy { word in mine.contains { $0.hasPrefix(word) } }
        }
    }

    /// A text's words in lower case, as written and without their accents.
    private struct Words {
        let written: [String]
        let plain: [String]
        /// Someone who types "tạ đòn" means the barbell, not "tạ đơn".
        var hasAccents: Bool { written != plain }

        init(_ text: String) {
            written = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
            plain = written.map {
                $0.folding(options: .diacriticInsensitive, locale: nil)
                    .replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "ß", with: "ss")
            }
        }

        /// The query's letters run on from the start of one of the words:
        /// "tbar" in "T-Bar Row", not in "Straight-Bar Pushdown".
        func holds(_ query: Words) -> Bool {
            let mine = query.hasAccents ? written : plain
            let sought = (query.hasAccents ? query.written : query.plain).joined()
            guard !sought.isEmpty else { return false }
            return mine.indices.contains { mine[$0...].joined().hasPrefix(sought) }
        }
    }
}
