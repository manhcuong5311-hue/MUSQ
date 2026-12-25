//
//  BalancePoints.swift
//  GymWorkout
//
//  A part's score taken apart (2026-12-24): what it scores, how each of
//  them went, and the points it gave out of the most it can give. A part's
//  mosts add up to 100 and its points to the score shown, so the sheet can
//  be added up by hand: Eat 92 = 45/45 + 40/40 + 7/15.
//
//  Every share is asked of `BalanceScore`'s own formula with the other
//  ingredients at nothing, never from a copy of its weights. A day that
//  leaves one of Eat's three out (a kidney condition, hidden calories, water
//  not counted) gives its weight to the others, and the points are the
//  average of the days.
//

import Foundation

/// One thing a part scores, and how it went over the 7 days. Numbers only:
/// the words are the sheet's, and Progress scores twelve weeks at a time
/// without needing any.
enum BalanceIngredient: Hashable {
    case protein(hit: Int, of: Int)
    case plan(close: Int, of: Int)
    case water(reached: Int, of: Int)
    /// `full`: the minutes from which a night counts in full.
    case nights(enough: Int, of: Int, full: Int)
    /// How far the middle of the nights spreads, in minutes.
    case bedtimes(spread: Int)
    case workouts(done: Int, goal: Int)
    /// `sets`: how many a muscle needs to be enough.
    case muscles(enough: Int, of: Int, sets: Int)
}

struct BalancePoints: Hashable {
    let ingredient: BalanceIngredient
    let earned: Int
    let most: Int

    /// How much of its most it gave, 0-1.
    var share: Double { most > 0 ? Double(earned) / Double(most) : 0 }
}

// MARK: - The three parts

extension BalancePoints {
    /// Showing up, then coverage; showing up alone when the split has no
    /// muscles.
    static func train(days: Int, goal: Int, sets: [MuscleGroup: Double], groups: [MuscleGroup],
                      target: Double) -> [BalancePoints] {
        func value(_ days: Int, _ sets: [MuscleGroup: Double]) -> Double {
            BalanceScore.trainValue(trainedDays: days, goal: goal, sets: sets, groups: groups, target: target)
        }
        var shares = [Share(ingredient: .workouts(done: days, goal: goal), earned: value(days, [:]), most: value(goal, [:]))]
        if !groups.isEmpty {
            let enough = groups.filter { (sets[$0] ?? 0) >= target }.count
            let all = Dictionary(uniqueKeysWithValues: groups.map { ($0, target) })
            shares.append(Share(ingredient: .muscles(enough: enough, of: groups.count, sets: Int(target)),
                                earned: value(0, sets), most: value(0, all)))
        }
        return split(shares, score: Int((value(days, sets) * 100).rounded()))
    }

    /// By part, for the parts that were scored; none without a scored day.
    /// `went`: how each part went, counted by `BalanceScore.eatScore`.
    static func eat(_ days: [BalanceScore.EatDay],
                    went: [BalanceScore.EatPart: BalanceIngredient]) -> [BalanceScore.EatPart: BalancePoints] {
        let values = days.compactMap(\.value)
        guard !values.isEmpty else { return [:] }
        func average(_ part: BalanceScore.EatPart, whole: Bool) -> Double {
            days.compactMap { $0.share(of: part, whole: whole) }.reduce(0, +) / Double(values.count)
        }
        var parts: [BalanceScore.EatPart] = []
        var shares: [Share] = []
        for part in [BalanceScore.EatPart.protein, .calories, .water] {
            let most = average(part, whole: true)
            guard most > 0, let ingredient = went[part] else { continue }
            parts.append(part)
            shares.append(Share(ingredient: ingredient, earned: average(part, whole: false), most: most))
        }
        let points = split(shares, score: Int((values.reduce(0, +) / Double(values.count) * 100).rounded()))
        return Dictionary(uniqueKeysWithValues: zip(parts, points))
    }

    /// The nights' length, then a steady bedtime once there are nights
    /// enough to judge one. `nights` and `regularity` are 0-1.
    static func sleep(nights: Double, regularity: Double?, enough: Int, of count: Int, full: Int,
                      spread: Int?) -> [BalancePoints] {
        let none = regularity.map { _ in 0.0 }
        var shares = [Share(ingredient: .nights(enough: enough, of: count, full: full),
                            earned: BalanceScore.sleepValue(nights: nights, regularity: none),
                            most: BalanceScore.sleepValue(nights: 1, regularity: none))]
        if let regularity, let spread {
            shares.append(Share(ingredient: .bedtimes(spread: spread),
                                earned: BalanceScore.sleepValue(nights: 0, regularity: regularity),
                                most: BalanceScore.sleepValue(nights: 0, regularity: 1)))
        }
        return split(shares, score: Int((BalanceScore.sleepValue(nights: nights, regularity: regularity) * 100).rounded()))
    }
}

private extension BalanceScore.EatDay {
    /// What `part` alone gives this day, 0-1, or with `whole` the most it
    /// can give. Nil on a day that isn't scored.
    func share(of part: BalanceScore.EatPart, whole: Bool) -> Double? {
        func kept(_ value: Double?, _ own: BalanceScore.EatPart) -> Double? {
            value.map { own == part ? (whole ? 1 : $0) : 0 }
        }
        return BalanceScore.EatDay(protein: kept(protein, .protein), calories: kept(calories, .calories),
                                   water: kept(water, .water)).value
    }
}

// MARK: - Whole points

extension BalancePoints {
    /// An ingredient's part of the whole before rounding, 0-1.
    struct Share {
        let ingredient: BalanceIngredient
        let earned: Double
        let most: Double
    }

    /// Whole points that still add up: the mosts to 100, what was earned to
    /// `score`, and none past its most.
    static func split(_ shares: [Share], score: Int) -> [BalancePoints] {
        let most = whole(shares.map { $0.most * 100 }, total: 100, upTo: shares.map { _ in 100 })
        let earned = whole(shares.map { $0.earned * 100 }, total: score, upTo: most,
                           first: shares.map { $0.earned >= $0.most - 1e-9 })
        return shares.indices.map { BalancePoints(ingredient: shares[$0].ingredient, earned: earned[$0], most: most[$0]) }
    }

    /// Rounded down, then the points left over go to the largest fractions.
    /// `first` come before them: six days out of six never read 44/45 while
    /// there's a point to give.
    private static func whole(_ exact: [Double], total: Int, upTo limits: [Int], first: [Bool]? = nil) -> [Int] {
        // The hair keeps a 45 that arithmetic left at 44.999… a 45.
        var points = exact.map { Int(($0 + 1e-6).rounded(.down)) }
        let order = exact.indices.sorted { a, b in
            if let first, first[a] != first[b] { return first[a] }
            let left = exact[a] - Double(points[a]), right = exact[b] - Double(points[b])
            return left == right ? a < b : left > right
        }
        var left = total - points.reduce(0, +)
        while left > 0 {
            let before = left
            for index in order where left > 0 && points[index] < limits[index] {
                points[index] += 1
                left -= 1
            }
            guard left < before else { break }
        }
        return points
    }
}
