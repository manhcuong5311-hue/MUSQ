//
//  ExerciseSpeech.swift
//  GymWorkout
//
//  What the speaker beside a title says (2026-12-15): the name exactly as
//  the title shows it, less a note in brackets ("Hack Squat (Stances)"
//  says "Hack Squat"), or, for the few names an English voice reads wrong,
//  the same name in plain words. Checked by ear with the Mac's en-US
//  voices; confirm on an iPhone. English kept in code, never in
//  Content.strings: names stay English in every language.
//

import Foundation

nonisolated enum ExerciseSpeech {
    /// The name as shown → what the voice says instead.
    static let overrides: [String: String] = [
        // Said "one hundred eighty".
        "Landmine 180": "Landmine One-Eighty",
        // "EZ" came out spelled, letter by letter.
        "EZ Bar Drag Curl": "Easy Bar Drag Curl",
        "EZ Bar Spider Curl": "Easy Bar Spider Curl",
        "EZ-Bar 21s": "Easy Bar Twenty-Ones",
        // "21s" came out closest to "twenty-first".
        "21s Curl": "Twenty-Ones Curl",
        // A stretch (2026-12-23): the slash was read as a fraction.
        "90/90 Hip Stretch": "Ninety-Ninety Hip Stretch",
    ]

    /// What the voice says for `name`, the text the title shows.
    static func spoken(_ name: String) -> String {
        let shown = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let words = overrides[shown] { return words }
        // A note in brackets isn't part of the name: "Lunge (Lean)" in an
        // old workout says "Lunge".
        let bare = shown.replacingOccurrences(of: #"\s*\([^)]*\)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        guard !bare.isEmpty else { return shown }
        return overrides[bare] ?? bare
    }
}
