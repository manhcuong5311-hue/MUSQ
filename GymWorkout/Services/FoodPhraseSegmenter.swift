//
//  FoodPhraseSegmenter.swift
//  GymWorkout
//
//  Words of a meal typed in a language that doesn't write spaces between
//  them, or glues endings on (2026-12-15), for FoodPhraseParser. Japanese
//  and Chinese runs of Han and kana are split into the words the parser
//  knows, the longest first: those of the food table's names (as the
//  system's tokenizer for the language cuts them) and the language's own
//  phrase words (FoodWords); the names themselves are cut the same way. A one-character word ("と", "个") counts only between
//  known words, so it never cuts an unknown word apart ("おにぎり" keeps its
//  "に"); what no known word covers goes to the system's tokenizer. Korean
//  writes spaces but glues particles and counters on ("밥을", "두개"):
//  they come off only when the rest is a word the parser knows and the
//  whole isn't.
//

import Foundation
import NaturalLanguage

nonisolated struct FoodPhraseSegmenter: Sendable {
    /// A piece of a run of letters as typed, and whether it is a particle
    /// cut off a word ("을" of "밥을").
    struct Piece: Sendable {
        var range: Range<String.Index>
        var particle = false
    }

    /// Folded words the parser knows: the index's and the phrase words'.
    let known: Set<String>
    /// Folded number words and unit words, for Korean counts glued
    /// together ("두개", "한공기").
    let numbers: Set<String>
    let units: Set<String>
    /// Split runs of Han and kana (Japanese, Chinese).
    let segments: Bool
    /// Folded particles, the longest first (Korean).
    let particles: [String]
    /// The system tokenizer's language ("ja", "zh-Hant").
    let language: String
    /// The longest known word, in characters.
    private let longest: Int

    init(known: Set<String>, numbers: Set<String>, units: Set<String>, segments: Bool, particles: [String], language: String) {
        self.known = known
        self.numbers = numbers
        self.units = units
        self.segments = segments
        self.particles = particles.sorted { $0.count > $1.count }
        self.language = language
        longest = min(known.map(\.count).max() ?? 1, 24)
    }

    /// The words of a run of letters typed (`run`, in `text`). `tokenizer`
    /// is made the first time the system's is needed, and kept for the
    /// rest of the text.
    func pieces(of text: String, in run: Range<String.Index>, tokenizer: inout NLTokenizer?) -> [Piece] {
        if segments {
            var pieces: [Piece] = []
            for (range, isCJK) in Self.scriptRuns(of: text, in: run) {
                pieces += isCJK ? split(text, range, tokenizer: &tokenizer) : [Piece(range: range)]
            }
            return pieces
        }
        if !particles.isEmpty, text[run].allSatisfy(Self.isHangul) {
            return korean(text, run)
        }
        return [Piece(range: run)]
    }

    // MARK: Japanese and Chinese

    /// A run of Han and kana as known words, the longest first; a
    /// one-character word only between known words or the run's ends;
    /// the rest by the system's tokenizer.
    func split(_ text: String, _ run: Range<String.Index>, tokenizer: inout NLTokenizer?) -> [Piece] {
        let starts = Array(text[run].indices)
        let folded = starts.map { FoodTable.fold(String(text[$0])) }
        let n = starts.count
        func index(_ i: Int) -> String.Index { i < n ? starts[i] : run.upperBound }
        /// The longest known word at character `i`, in characters; 0 for none.
        func knownLength(at i: Int) -> Int {
            var best = 0
            var word = ""
            for j in i..<min(n, i + longest) {
                word += folded[j]
                if known.contains(word) { best = j - i + 1 }
            }
            return best
        }
        var pieces: [Piece] = []
        var unknownFrom: Int?
        func flush(_ end: Int) {
            guard let start = unknownFrom else { return }
            pieces += tokens(text, index(start)..<index(end), tokenizer: &tokenizer)
            unknownFrom = nil
        }
        var i = 0
        while i < n {
            let length = knownLength(at: i)
            let fits = length >= 2 || (length == 1 && unknownFrom == nil && (i + 1 == n || knownLength(at: i + 1) > 0))
            if fits {
                flush(i)
                pieces.append(Piece(range: index(i)..<index(i + length)))
                i += length
            } else {
                if unknownFrom == nil { unknownFrom = i }
                i += 1
            }
        }
        flush(n)
        return pieces
    }

    /// The system tokenizer's words for a part of `text`; a gap it leaves
    /// is a piece of its own.
    private func tokens(_ text: String, _ range: Range<String.Index>, tokenizer: inout NLTokenizer?) -> [Piece] {
        let words = Self.tokens(text, range, language: language, tokenizer: &tokenizer)
        return words.map { Piece(range: $0) }
    }

    /// The system tokenizer's words for a part of `text`, gaps included, in
    /// order.
    static func tokens(_ text: String, _ range: Range<String.Index>, language: String, tokenizer: inout NLTokenizer?) -> [Range<String.Index>] {
        let words: NLTokenizer
        if let tokenizer {
            words = tokenizer
        } else {
            words = NLTokenizer(unit: .word)
            words.setLanguage(NLLanguage(rawValue: language))
            tokenizer = words
        }
        if words.string != text { words.string = text }
        var result: [Range<String.Index>] = []
        var covered = range.lowerBound
        words.enumerateTokens(in: range) { token, _ in
            let lower = max(token.lowerBound, covered), upper = min(token.upperBound, range.upperBound)
            guard lower < upper else { return true }
            if covered < lower { result.append(covered..<lower) }
            result.append(lower..<upper)
            covered = upper
            return true
        }
        if covered < range.upperBound { result.append(covered..<range.upperBound) }
        return result
    }

    // MARK: Korean

    /// A word typed with a count or a particle glued on: "두개" (two
    /// pieces), "밥을" (rice, object), "우유랑" (milk, and), "두개를". Only
    /// when the whole isn't known and the rest is.
    private func korean(_ text: String, _ run: Range<String.Index>) -> [Piece] {
        let starts = Array(text[run].indices)
        let folded = starts.map { FoodTable.fold(String(text[$0])) }
        let n = starts.count
        func index(_ i: Int) -> String.Index { i < n ? starts[i] : run.upperBound }
        let whole = folded.joined()
        guard !known.contains(whole) else { return [Piece(range: run)] }
        if let cuts = count(folded, upTo: n) {
            return zip([0] + cuts, cuts).map { Piece(range: index($0)..<index($1)) }
        }
        for particle in particles where whole.hasSuffix(particle) && whole.count > particle.count {
            let stem = n - particle.count
            let ending = Piece(range: index(stem)..<run.upperBound, particle: true)
            // Not a number alone: "오이" is a cucumber, not 5 with "이".
            let word = folded[..<stem].joined()
            if known.contains(word), !numbers.contains(word) { return [Piece(range: index(0)..<index(stem)), ending] }
            if let cuts = count(folded, upTo: stem) {
                return zip([0] + cuts, cuts).map { Piece(range: index($0)..<index($1)) } + [ending]
            }
        }
        return [Piece(range: run)]
    }

    /// Number words and one unit word after them that make up the first
    /// `end` characters exactly ("두"|"개", "한"|"공기", "이"|"십"|"삼"|"개"):
    /// where each word ends; nil when they don't. A place the rest couldn't
    /// be read from is never tried again (2026-12-24): "열하나" splits two
    /// ways, so counting aloud past thirty took minutes.
    private func count(_ folded: [String], upTo end: Int) -> [Int]? {
        var dead: Set<Int> = []
        func from(_ i: Int, afterNumber: Bool) -> [Int]? {
            guard !dead.contains(i) else { return nil }
            var word = ""
            for j in i..<end {
                word += folded[j]
                if afterNumber, j + 1 == end, units.contains(word) { return [end] }
                if numbers.contains(word), j + 1 < end, let rest = from(j + 1, afterNumber: true) { return [j + 1] + rest }
            }
            dead.insert(i)
            return nil
        }
        return end > 1 ? from(0, afterNumber: false) : nil
    }

    // MARK: Scripts

    /// Han, hiragana and katakana (with the prolonged sound mark and the
    /// iteration marks).
    static func isCJK(_ character: Character) -> Bool {
        character.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x3005...0x3007, 0x3040...0x30FF, 0x31F0...0x31FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF,
                 0xFF66...0xFF9F, 0x20000...0x3134F:
                return true
            default:
                return false
            }
        }
    }

    static func isHangul(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { scalar in
            switch scalar.value {
            case 0x1100...0x11FF, 0x3130...0x318F, 0xA960...0xA97F, 0xAC00...0xD7AF, 0xD7B0...0xD7FF: return true
            default: return false
            }
        }
    }

    /// A run of letters in parts of Han and kana and parts of anything
    /// else ("Lサイズ": "L", "サイズ").
    static func scriptRuns(of text: String, in run: Range<String.Index>) -> [(range: Range<String.Index>, isCJK: Bool)] {
        var runs: [(range: Range<String.Index>, isCJK: Bool)] = []
        var start = run.lowerBound
        var current: Bool?
        var i = run.lowerBound
        while i < run.upperBound {
            let cjk = isCJK(text[i])
            if let current, current != cjk {
                runs.append((start..<i, current))
                start = i
            }
            current = cjk
            i = text.index(after: i)
        }
        if let current, start < run.upperBound { runs.append((start..<run.upperBound, current)) }
        return runs
    }
}
