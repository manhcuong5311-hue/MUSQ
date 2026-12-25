//
//  BalanceSumCard.swift
//  GymWorkout
//
//  The first card of "How your score works" (2026-12-24): Eat, Sleep and
//  Train as rings, each leading to its part further down, and the sum they
//  make under them: (average + lowest) ÷ 2. A paused week keeps the rings
//  empty; with fewer than two parts scored there is no sum, only what's
//  still missing.
//

import SwiftUI

struct BalanceSumCard: View {
    let balance: Balance
    /// A ring was tapped.
    let open: (BalancePillar) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(DailyStore.self) private var daily: DailyStore?

    var body: some View {
        let rings = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        VStack(spacing: 0) {
            rings {
                ForEach(balance.inOrder, id: \.pillar) { part in
                    PartColumn(part: part, paused: balance.paused, isLowest: part.pillar == lowest) { open(part.pillar) }
                }
            }
            ProgressRule(inset: 0)
                .padding(.top, 16)
                .padding(.bottom, 10)
            outcome
        }
        .padding(.horizontal, layout.value(10, 18))
        .padding(.vertical, layout.value(20, 24))
        .progressCard()
    }

    /// The weakest part, unless they're all level.
    private var lowest: BalancePillar? {
        Set(balance.scored.compactMap(\.score)).count > 1 ? balance.lever : nil
    }

    @ViewBuilder
    private var outcome: some View {
        if balance.paused {
            // The window is also paused when last week's pause still covers
            // most of these 7 days (Mon–Wed after it).
            words(String(localized: "Paused", comment: "Balance: the week is left out"),
                  daily?.isPaused(week: Date()) == false
                      ? BalanceScore.backSoon
                      : String(localized: "This week is left out of your Balance and keeps your streak in Progress. Turn the pause off below to count it again."))
        } else if let score = balance.score, let word = balance.word {
            let scores = balance.scored.compactMap(\.score)
            BalanceSum(scores: scores, score: score, word: word)
        } else {
            words(String(localized: "Track one more to see your Balance"),
                  String(localized: "Balance needs two of Train, Eat and Sleep scored. Each pillar below says what it still needs."))
        }
    }

    private func words(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: title)
                .goalFont(17, .semibold)
                .trackingEm(-0.014, size: 17)
                .foregroundStyle(DS.silver)
            Text(verbatim: text)
                .goalFont(14)
                .cssLineHeight(14, 1.35)
                .foregroundStyle(ProgressTone.text2)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
        .padding(.horizontal, 8)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - A part's ring

/// Its ring, its score, its name, and a word where there's one to say. In
/// accessibility sizes the words stand beside the ring.
private struct PartColumn: View {
    let part: PillarScore
    let paused: Bool
    let isLowest: Bool
    let action: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) { face }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 18)
            .accessibilityLabel(score.map { String(localized: "\(part.pillar.title), \($0) of 100", comment: "Balance, VoiceOver: a pillar's score") }
                                ?? part.pillar.title)
            .accessibilityValue(state ?? "")
            .accessibilityHint(String(localized: "Goes to its details below",
                                      comment: "Balance sheet, VoiceOver hint on Eat's, Sleep's or Train's ring: a tap scrolls to what its score is made of"))
    }

    private var face: some View {
        let isRow = typeSize.isAccessibilitySize
        let arrangement = isRow ? AnyLayout(HStackLayout(spacing: 18)) : AnyLayout(VStackLayout(spacing: 11))
        return arrangement {
            ring
            VStack(alignment: isRow ? .leading : .center, spacing: 3) {
                Text(verbatim: score.map { $0.formatted() } ?? "–")
                    .goalFont(layout.value(24, 30), .bold, digits: true)
                    .trackingEm(-0.03, size: layout.value(24, 30))
                    .foregroundStyle(DS.silver)
                Text(verbatim: part.pillar.title)
                    .goalFont(layout.value(14, 16), .semibold)
                    .foregroundStyle(DS.silver)
                if let state {
                    Text(verbatim: state)
                        .goalFont(layout.value(12, 13.5))
                        .foregroundStyle(ProgressTone.text2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity, alignment: isRow ? .leading : .center)
        .contentShape(Rectangle())
    }

    private var ring: some View {
        let size = layout.value(70, 88) * min(typeSize.goalScale, 1.2)
        return TodayRing(progress: Double(score ?? 0) / 100, reached: PillarBand(score: score) == .good,
                         size: size, lineWidth: size * 0.114)
            .overlay {
                StyledSymbol(name: part.pillar.symbol, size: size * 0.354)
                    .foregroundStyle(DS.silver)
                    .opacity(score == nil ? 0.3 : 1)
            }
    }

    /// Held back while the week is paused, like the whole score.
    private var score: Int? { paused ? nil : part.score }

    private var state: String? {
        if paused { return String(localized: "Paused", comment: "Balance: the week is left out") }
        if isLowest { return String(localized: "Lowest", comment: "Progress, under one of three rings: good, but the lowest of the three") }
        switch part.status {
        case .scored: return nil
        case .needsMore, .notTracked: return BalanceKit.caption(part, paused: false)
        case .off:
            // On in Settings, with nothing it may score: not switched off.
            return part.pillar == .eat && BalanceSettings.shared.scoresEat
                ? String(localized: "Not scored")
                : String(localized: "Off", comment: "Balance sheet, under Eat's, Sleep's or Train's ring: the member turned its score off")
        }
    }
}

// MARK: - The sum

/// ( 96 + 92 ) ÷ 2 = 94, each number over what it is. On a phone too narrow
/// for the line, and in accessibility sizes, it's set like a receipt.
private struct BalanceSum: View {
    let average: Int
    let lowest: Int
    let score: Int
    let word: String

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    init(scores: [Int], score: Int, word: String) {
        let mean = Double(scores.reduce(0, +)) / Double(max(scores.count, 1))
        let lowest = scores.min() ?? score
        // The whole number next to the average that makes the sum on screen
        // come out as the score: the nearest, or the one under it.
        let nearest = Int(mean.rounded())
        self.average = Int((Double(nearest + lowest) / 2).rounded()) == score ? nearest : Int(mean.rounded(.down))
        self.lowest = lowest
        self.score = score
        self.word = word
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                receipt
            } else {
                ViewThatFits(in: .horizontal) {
                    line(wraps: false)
                    line(wraps: true)
                    receipt
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Score \(score), \(word): halfway between your average, \(average), and your lowest, \(lowest).",
                                   comment: "Balance sheet, VoiceOver, for ( 96 + 92 ) ÷ 2 = 94: the score, its word (Strong, Pretty good, Building or Getting going), the average of the parts and the lowest part: Score 94, Strong: halfway between your average, 96, and your lowest, 92."))
    }

    private var averageName: String { String(localized: "Average", comment: "Balance part") }
    private var lowestName: String { String(localized: "Lowest", comment: "Progress, under one of three rings: good, but the lowest of the three") }
    private var scoreName: String { String(localized: "Score", comment: "Pillar chart tab: the 7-day score") }

    // MARK: On one line

    private enum Term {
        case sign(String, CGFloat)
        case number(Int, String, CGFloat)
    }

    /// `wraps`: the names share the width evenly, on two lines or a little
    /// smaller, where they don't fit as they are.
    private func line(wraps: Bool) -> some View {
        let small: CGFloat = layout.value(24, 28), large: CGFloat = layout.value(32, 38)
        let terms: [Term] = [.sign("(", large), .number(average, averageName, large), .sign("+", small),
                             .number(lowest, lowestName, large), .sign(")", large), .sign("÷ 2", small), .sign("=", small),
                             .number(score, scoreName, layout.value(46, 56))]
        return HStack(alignment: .top, spacing: wraps ? 6 : 0) {
            ForEach(terms.indices, id: \.self) { index in
                if index > 0, !wraps { Spacer(minLength: 5) }
                switch terms[index] {
                case .sign(let text, let size): sign(text, size)
                case .number(let value, let name, let size): number(value, name, size, wraps: wraps)
                }
            }
        }
        .padding(.horizontal, wraps ? 0 : layout.value(10, 16))
    }

    /// Every sign and number stands in a box as high as the score's line, so
    /// they share one middle whatever their size.
    private var boxHeight: CGFloat { layout.value(56, 68) * typeSize.goalScale }

    private func sign(_ text: String, _ size: CGFloat) -> some View {
        Text(verbatim: text)
            .goalFont(size)
            .foregroundStyle(ProgressTone.text3)
            .frame(minHeight: boxHeight)
            .fixedSize()
    }

    private func number(_ value: Int, _ name: String, _ size: CGFloat, wraps: Bool) -> some View {
        VStack(spacing: -3) {
            figure(value, size)
                .frame(minHeight: boxHeight)
            label(name, wraps: wraps)
                // Reaches a little under the signs beside its number, which
                // keep even gaps.
                .padding(.horizontal, -8)
        }
        .frame(maxWidth: wraps ? .infinity : nil)
    }

    @ViewBuilder
    private func label(_ name: String, wraps: Bool) -> some View {
        let size: CGFloat = layout.value(12, 13.5)
        let text = Text(verbatim: name)
            .goalFont(size)
            .foregroundStyle(ProgressTone.text2)
            .multilineTextAlignment(.center)
        if wraps {
            let words = name.split(separator: " ").map(String.init)
            ZStack(alignment: .top) {
                // Of the name only its longest word decides whether the
                // line fits, so no word is ever broken in two.
                Text(verbatim: words.max { $0.count < $1.count } ?? name)
                    .goalFont(size * 0.8)
                    .fixedSize()
                    .hidden()
                text.lineLimit(words.count > 1 ? 2 : 1)
                    .minimumScaleFactor(0.78)
                    .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity)
            }
        } else {
            text.fixedSize()
        }
    }

    private func figure(_ value: Int, _ size: CGFloat) -> some View {
        Text(verbatim: value.formatted())
            .goalFont(size, .bold, digits: true)
            .trackingEm(-0.04, size: size)
            .foregroundStyle(DS.silver)
            .fixedSize()
    }

    // MARK: Like a receipt

    private var receipt: some View {
        VStack(spacing: 8) {
            entry(averageName, "", average)
            entry(lowestName, "+", lowest)
            entry(nil, "÷ 2", nil)
            ProgressRule(inset: 0)
            entry(scoreName, "=", score, size: 34)
        }
        .padding(.top, 6)
        .padding(.horizontal, 8)
    }

    private func entry(_ name: String?, _ sign: String, _ value: Int?, size: CGFloat = 26) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(verbatim: name ?? "")
                .goalFont(15)
                .foregroundStyle(ProgressTone.text2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: sign)
                .goalFont(20)
                .foregroundStyle(ProgressTone.text3)
                .fixedSize()
            if let value { figure(value, size) }
        }
    }
}
