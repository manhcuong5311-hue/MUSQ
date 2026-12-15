//
//  PillarInsights.swift
//  GymWorkout
//
//  The pillar pages (owner-approved 2026-11-28, "Sương núi": a calm
//  lakeside landscape, one big ring, the page misted in the pillar's
//  colour). This is what Train, Eat and Sleep each say under their ring,
//  worked out from the same rolling 7 days `BalanceScore` scores, so the
//  Today card's ring, the page's ring, the chart's last dot and the Balance
//  sheet always agree. Data only: the views draw it.
//
//  - Colour means something: 65 and up is good (green), 45-64 a warning
//    (orange), under 45 low (red), no score grey. The ring holds the one
//    big number on a page; every number comes with a plain line; the tips
//    follow the band.
//  - The coach line, the insight and the tips start from the pillar's
//    weakest part, the one that lifts the score most: Train's showing up
//    (60%) against its muscles' sets (40%); Eat's protein, calories and
//    water, weakest first as Balance's own action ranks them; Sleep's
//    nights (80%) against how regular the bedtimes are (20%).
//  - Charts are one point a day. The score is the 7 days ending that day,
//    scored as Balance scores a past week (each day finished, paused weeks
//    left out the same way), and today's point is the ring's number.
//    Workouts, meals and nights are grouped by day once, so a year of
//    windows costs a few milliseconds, not a scan of every meal per day.
//    "Your range" is the middle of the last 90 days (the 10th to the 90th
//    percentile), from 21 points.
//  - No heart rate or HRV: the app doesn't read them.
//  - Sleep numbers (Apple Health's, or the user's own logs) stay out of
//    the AI question unless the user includes them, as on the Balance
//    sheet: `askQuestion` leaves them out, `askQuestionWithSleep` has them.
//

import Foundation

// MARK: - Bands

/// What a pillar score's colour says: good from 65, a warning from 45, low
/// under it; untracked without a score. The ring's arc and word, today's
/// chart dot, the tips' dots and the breakdown all follow it.
enum PillarBand: Hashable {
    case good, warning, low, untracked

    init(score: Int?) {
        guard let score else {
            self = .untracked
            return
        }
        self = score >= 65 ? .good : score >= 45 ? .warning : .low
    }

    /// The tips card's band, beside its "Tips for this level": "45–64%".
    var rangeLabel: String {
        switch self {
        case .good: return String(localized: "65–100%", comment: "Pillar page, tips card: the score band the tips are for (good)")
        case .warning: return String(localized: "45–64%", comment: "Pillar page, tips card: the score band the tips are for (warning)")
        case .low: return String(localized: "Under 45%", comment: "Pillar page, tips card: the score band the tips are for (low)")
        case .untracked: return String(localized: "Not tracked")
        }
    }
}

// MARK: - What a page shows

/// One of the two cards under the coach line: the icon and label, the
/// value with its unit, then a status row — `status` in the tone's colour
/// after `trend`'s mark, and `note` in grey after a middle dot ("▼ 58 min ·
/// goal 8 h").
struct PillarStat: Identifiable, Hashable {
    /// ▼ less than before (or short), ▲ more, ● the status says how it stands.
    enum Trend: Hashable { case down, up, steady }

    let id: String
    /// An SF Symbol name; `StyledSymbol` draws its Solar icon where there is one.
    let symbol: String
    let label: String
    /// "6 h 03", "77", "2"; "—" with nothing to show.
    let value: String
    /// "/ 149 g", "min"; nil when the value needs none.
    let unit: String?
    /// The grey words after the status: "goal 8 h", "today", "640 kcal left".
    let note: String
    let tone: PillarBand
    /// The short coloured status: "58 min", "steady", "on plan".
    let status: String
    let trend: Trend
    /// The status as VoiceOver says it, where the short one leans on
    /// `trend`'s mark: "72 g still to eat" for "▼ 72 g".
    var spokenStatus: String? = nil
}

/// The insight card: a tile icon, a title and a few plain sentences.
struct PillarInsight: Hashable {
    let symbol: String
    let title: String
    let text: String
}

/// One tip: a dot in the tone's colour, `lead` in bold, then `rest`.
struct PillarTip: Identifiable, Hashable {
    let id: String
    let tone: PillarBand
    let lead: String
    let rest: String
}

/// A chart point, one a day (the day's start); nil where nothing was
/// tracked that day.
struct PillarPoint: Identifiable, Hashable {
    var id: Date { day }
    let day: Date
    let value: Double?
}

/// One tab of the chart card: the score, or one of the pillar's own series.
struct PillarSeries: Identifiable, Hashable {
    /// What the values are, for `text(_:)`.
    enum Kind: Hashable { case score, sets, volume, minutes, calories, protein, water, hours, spread }

    /// "score", "sets", "volume", "minutes", "calories", "protein", "water",
    /// "hours", "spread", "deep".
    let id: String
    /// The tab: "Score", "Sets", "Hours".
    let title: String
    /// "%", "sets", "kg" or "lb", "min", "kcal", "g", "L", "h".
    let unit: String
    let isPercent: Bool
    /// One a day, oldest first, the last on the range's end.
    let points: [PillarPoint]
    /// The points' average; nil with none.
    let average: Double?
    /// "Your range": the 10th to the 90th percentile of the 90 days ending
    /// on the last point, once 21 of them have a value; nil before.
    let range: ClosedRange<Double>?
    /// The y axis.
    let domain: ClosedRange<Double>
    /// "Avg 69% · 30 nights"; "No data yet" with none.
    let summary: String
    let kind: Kind
    /// The plan's or the goal's daily value, for a reference line: the
    /// calories, protein and water plan, the sleep goal (hours). Nil for the
    /// score and Train's series.
    let target: Double?

    /// A value as the chart writes it: "69%", "14 sets", "5,180 kg",
    /// "1,820 kcal", "1.75 L", "6 h 03".
    func text(_ value: Double) -> String {
        let whole = Int(value.rounded())
        switch kind {
        case .score:
            return "\(whole)%"
        case .sets:
            return whole == 1 ? String(localized: "1 set") : String(localized: "\(whole) sets", comment: "Pillar chart: completed sets")
        case .volume:
            return "\(whole.formatted())\u{00A0}\(unit)"
        case .minutes, .spread:
            return String(localized: "\(whole) min", comment: "Pillar chart: minutes")
        case .calories:
            return String(localized: "\(whole.formatted()) kcal", comment: "Pillar chart: calories eaten, 1,820 kcal")
        case .protein:
            return String(localized: "\(whole) g", comment: "Pillar chart: grams of protein")
        case .water:
            return DailyStore.litres(Int((value * 1_000).rounded()))
        case .hours:
            return HealthFormat.sleep(minutes: Int((value * 60).rounded()))
        }
    }

    /// "59–79%", the range as the header shows it beside "Your range", as
    /// approved: the unit once, after the second number, when both ends
    /// close on the same one ("1,820–2,100 kcal", "8–14 sets"); both kept
    /// when they differ ("750 ml–1.5 L") or carry digits ("6 h 03–7 h 30").
    /// A range that is one value (12 sets every workout) says it once.
    var rangeText: String? {
        guard let range else { return nil }
        let low = text(range.lowerBound)
        let high = text(range.upperBound)
        guard low != high else { return high }
        return "\(low.dropLast(Self.sharedUnit(low, high).count))–\(high)"
    }

    /// The unit two values both end in: their common ending after its last
    /// digit ("%", " kcal"), or "" when there is none.
    private static func sharedUnit(_ a: String, _ b: String) -> String {
        let common = String(zip(a.reversed(), b.reversed()).prefix { $0.0 == $0.1 }.map(\.0).reversed())
        guard let digit = common.lastIndex(where: \.isNumber) else { return common }
        return String(common[common.index(after: digit)...])
    }
}

/// One part of the breakdown bar: always low, warning, good, in that order.
struct PillarBucket: Identifiable, Hashable {
    /// "low", "warning", "good".
    let id: String
    let tone: PillarBand
    /// "Short · under 5 h 45".
    let label: String
    let count: Int
    /// The noun for `count`: "nights", "day", "groups".
    let unit: String
}

/// A timeline row.
struct PillarEvent: Identifiable, Hashable {
    let id: String
    let symbol: String
    let title: String
    let detail: String
    let date: Date
}

/// The chart's span, by its days.
enum PillarRange: Int, CaseIterable, Identifiable {
    case month = 30, quarter = 90, half = 180, year = 365

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .month: return String(localized: "1M", comment: "Pillar chart range: one month. Keep it very short (Vietnamese 1T)")
        case .quarter: return String(localized: "3M", comment: "Pillar chart range: three months. Keep it very short (Vietnamese 3T)")
        case .half: return String(localized: "6M", comment: "Pillar chart range: six months. Keep it very short (Vietnamese 6T)")
        case .year: return String(localized: "1Y", comment: "Pillar chart range: one year. Keep it very short (Vietnamese 1N)")
        }
    }
}

/// A pillar page, apart from its chart and breakdown (which follow the
/// range picked: `PillarPages.series`, `.buckets`).
struct PillarPage: Hashable {
    let pillar: BalancePillar
    /// The ring's number: the pillar's 7-day score, as on Today.
    let score: Int?
    let status: PillarScore.Status
    let band: PillarBand
    /// The word in the ring: "On track", "A bit short", "Not tracked".
    let word: String
    /// Two short sentences with "\n" between them (the coach line's break).
    let coach: String
    /// "Last 7 days · protein 45% · calories 40% · water 15%".
    let meta: String
    /// Always two.
    let stats: [PillarStat]
    let insight: PillarInsight?
    /// The band beside the tips card's "Tips for this level": "45–64%".
    let tipsLabel: String
    /// Two or three, most useful first.
    let tips: [PillarTip]
    /// What "Ask AI to improve" fills the chat with (never sent by itself):
    /// the pillar's numbers, in the user's words. Sleep's leaves the sleep
    /// numbers out, as the Balance sheet does until the user includes them.
    let askQuestion: String
    /// Newest first; Eat's is today's, in the order of the day.
    let timeline: [PillarEvent]
    /// Sleep only: the question with the sleep numbers in, for when the user
    /// chooses to include them. Nil elsewhere, and with no sleep to share.
    let askQuestionWithSleep: String?

    /// The coach line's two sentences.
    var coachLines: [String] { coach.components(separatedBy: "\n") }
}

/// The Today card's one line under its three rings: `lead` in bold, then
/// `rest`; a tap opens `pillar`'s page.
struct PillarCoachLine: Hashable {
    let pillar: BalancePillar
    /// "Sleep is holding you back."
    let lead: String
    /// "2 short nights in a row: go easy today, lights out by 21:30."
    let rest: String
    /// The line speaks of the week, not a pillar (a paused week): a tap
    /// opens the Balance sheet, where Resume is, rather than a page.
    var opensBalance = false

    var text: String { "\(lead) \(rest)" }
}

// MARK: - Pages

enum PillarPages {

    /// A pillar's page: the ring's score and word, the coach line, the two
    /// cards, the insight, the tips, the AI question and the timeline.
    /// `store` gives the weight unit (kilograms without it), `health` the
    /// time Apple Health was last read (Sleep's "updated" line).
    @MainActor
    static func page(_ pillar: BalancePillar, input: BalanceInputs, store: WorkoutStore?, health: AppleHealth?) -> PillarPage {
        let context = PillarContext(input, unit: store?.unit ?? .kg, refreshed: health?.lastRefresh)
        switch pillar {
        case .train: return trainPage(TrainFacts(context), context)
        case .eat: return eatPage(EatFacts(context), context)
        case .sleep: return sleepPage(SleepFacts(context), context)
        }
    }

    /// The chart card's tabs, one point a day from the range's start (or
    /// the first day with data, whichever is later, but at least a week)
    /// through `endingAt`'s day, never past today. The first is the
    /// pillar's rolling 7-day score; then Train's sets, volume (in `unit`)
    /// and estimated minutes a session; Eat's calories, protein and water
    /// (each only while it counts toward Eat); Sleep's hours asleep, the
    /// bedtime spread and deep sleep (when Apple Health has stages). With
    /// Apple Health connected, Sleep reaches back as far as it's read (84
    /// nights, `earliestDay`); without it, to the first night logged.
    @MainActor
    static func series(_ pillar: BalancePillar, input: BalanceInputs, range: PillarRange, endingAt: Date,
                       unit: WeightUnit = .kg) -> [PillarSeries] {
        let span = PillarSpan(input, range: range, endingAt: endingAt, earliest: earliestDay(pillar, input: input))
        let today = input.calendar.startOfDay(for: input.now)
        let ring = span.end == today ? BalanceScore.current(input).pillar(pillar).score : nil
        switch pillar {
        case .train:
            let days = TrainDays(input)
            let scores = trainScores(input, days: days, span: span, ring: ring)
            return trainSeries(input, days: days, span: span, scores: scores, unit: unit)
        case .eat:
            let days = EatDays(input)
            let scores = eatScores(input, days: days, span: span, ring: ring)
            return eatSeries(input, days: days, span: span, scores: scores)
        case .sleep:
            let days = SleepDays(input)
            let scores = sleepScores(input, days: days, span: span, ring: ring)
            return sleepSeries(input, days: days, span: span, scores: scores)
        }
    }

    /// The ranges the data reaches: a month always, and each longer one once
    /// the data goes back past the one before it (Sleep with Apple Health
    /// connected: its 84 nights reach 3 months at most). The chart shows
    /// the others greyed, as the approved row always has all four.
    @MainActor
    static func availableRanges(_ pillar: BalancePillar, input: BalanceInputs) -> [PillarRange] {
        let cal = input.calendar
        let today = cal.startOfDay(for: input.now)
        guard let first = earliestDay(pillar, input: input) else { return [.month] }
        let span = (cal.dateComponents([.day], from: first, to: today).day ?? 0) + 1
        var ranges: [PillarRange] = [.month]
        if span > PillarRange.month.rawValue { ranges.append(.quarter) }
        if span > PillarRange.quarter.rawValue { ranges.append(.half) }
        if span > PillarRange.half.rawValue { ranges.append(.year) }
        return ranges
    }

    /// The first day with anything to chart: Train's first workout, Eat's
    /// first meal, check-in or glass of water, Sleep's first night (Apple
    /// Health's, logged or estimated). The chart's back arrow stops here.
    /// With Apple Health connected, Sleep stops at the first night it's
    /// read for (`AppleHealth` reads 84): windows before it would be scored
    /// from logs and estimates alone, beside ones scored from the Watch.
    @MainActor
    static func earliestDay(_ pillar: BalancePillar, input: BalanceInputs) -> Date? {
        let cal = input.calendar
        switch pillar {
        case .train:
            return input.sessions.filter(\.hasCompletedSets).map { cal.startOfDay(for: $0.day) }.min()
        case .eat:
            let daily = input.daily
            let checks = daily.checkIns.compactMap { DayKey.date($0.day, calendar: cal) }.min()
            return [daily.meals.first?.date, daily.water.first?.date, checks].compactMap { $0 }.min()
                .map { cal.startOfDay(for: $0) }
        case .sleep:
            let daily = input.daily
            let logs = daily.sleepLogs.compactMap { DayKey.date($0.day, calendar: cal) }.min()
            let estimates = input.settings.estimatesSleep
                ? daily.sleepEstimates.compactMap { DayKey.date($0.day, calendar: cal) }.min() : nil
            guard let first = [input.nights.first?.day, logs, estimates].compactMap({ $0 }).min().map({ cal.startOfDay(for: $0) })
            else { return nil }
            guard input.healthConnected || !input.nights.isEmpty,
                  let read = cal.date(byAdding: .day, value: -83, to: cal.startOfDay(for: input.now)) else { return first }
            return max(first, cal.startOfDay(for: read))
        }
    }

    /// The breakdown card, low, warning and good in that order: Sleep's
    /// nights of the range by length (short, a bit short, enough), Eat's
    /// days by protein (calories with kidney disease, where protein is the
    /// doctor's call), Train's split muscles by this week's sets (the 7 days
    /// ending `endingAt`; the range doesn't apply).
    @MainActor
    static func buckets(_ pillar: BalancePillar, input: BalanceInputs, range: PillarRange, endingAt: Date) -> [PillarBucket] {
        switch pillar {
        case .train: return trainBuckets(input, endingAt: endingAt)
        case .eat: return eatBuckets(input, span: PillarSpan(input, range: range, endingAt: endingAt,
                                                             earliest: earliestDay(.eat, input: input)))
        case .sleep: return sleepBuckets(input, span: PillarSpan(input, range: range, endingAt: endingAt,
                                                                 earliest: earliestDay(.sleep, input: input)))
        }
    }

    /// The breakdown card's title: "Last 30 nights", "Protein · last 30
    /// days", "Muscle groups · this week" (with the end date once the
    /// chart is paged back).
    @MainActor
    static func bucketsTitle(_ pillar: BalancePillar, input: BalanceInputs, range: PillarRange, endingAt: Date) -> String {
        let cal = input.calendar
        let today = cal.startOfDay(for: input.now)
        let span = PillarSpan(input, range: range, endingAt: endingAt, earliest: earliestDay(pillar, input: input))
        let isNow = span.end == today
        let date = span.end.formatted(.dateTime.day().month(.abbreviated))
        let n = span.shown.count
        switch pillar {
        case .train:
            return isNow ? String(localized: "Muscle groups · this week", comment: "Train page, breakdown card title")
                : String(localized: "Muscle groups · week to \(date)", comment: "Train page, breakdown card title, paged back: the week's last day")
        case .eat:
            let kidney = input.profile?.health?.has(.kidneyDisease) ?? false
            if kidney {
                return isNow ? String(localized: "Calories · last \(n) days", comment: "Eat page, breakdown card title")
                    : String(localized: "Calories · \(n) days to \(date)", comment: "Eat page, breakdown card title, paged back")
            }
            return isNow ? String(localized: "Protein · last \(n) days", comment: "Eat page, breakdown card title")
                : String(localized: "Protein · \(n) days to \(date)", comment: "Eat page, breakdown card title, paged back")
        case .sleep:
            return isNow ? String(localized: "Last \(n) nights", comment: "Sleep page, breakdown card title")
                : String(localized: "\(n) nights to \(date)", comment: "Sleep page, breakdown card title, paged back")
        }
    }

    /// The Today card's line under its rings: about the weakest scored
    /// pillar (ties go sleep, then eat, then train, as Balance's lever
    /// does), or, while every scored pillar is good, an invitation to the
    /// one not tracked yet; in a paused week, that it's paused (a tap opens
    /// the Balance sheet). Nil with nothing scored and nothing to invite.
    @MainActor
    static func todayCoach(_ balance: Balance, input: BalanceInputs) -> (pillar: BalancePillar, text: String)? {
        todayCoachLine(balance, input: input).map { ($0.pillar, $0.text) }
    }

    /// `todayCoach` with its bold lead apart.
    @MainActor
    static func todayCoachLine(_ balance: Balance, input: BalanceInputs) -> PillarCoachLine? {
        // A paused week names no pillar to work on, as Balance's card holds
        // its lever back: the line says the week is left out, and a tap
        // opens the Balance sheet, where Resume is (the card's header
        // already says "Paused").
        if balance.paused {
            return PillarCoachLine(pillar: .train,
                                   lead: String(localized: "This week is paused.", comment: "Train page coach line, first sentence"),
                                   rest: String(localized: "It's left out of your Balance. Resume it in the details.",
                                                comment: "Today, Overview card, after the bold part 'This week is paused.': the details are the Balance sheet"),
                                   opensBalance: true)
        }
        let weakest = balance.scored.min { a, b in
            (a.score ?? 0, a.pillar.tieOrder) < (b.score ?? 0, b.pillar.tieOrder)
        }
        let invite = invitation(balance, input: input)
        if let invite, weakest.map({ PillarBand(score: $0.score) == .good }) ?? true { return invite }
        guard let weakest else { return nil }
        let context = PillarContext(input, balance: balance)
        let band = PillarBand(score: weakest.score)
        if band == .good {
            let all = balance.scored.count == 3
            return PillarCoachLine(pillar: weakest.pillar,
                                   lead: all ? String(localized: "All three on track.", comment: "Today, Overview card: every pillar is good")
                                             : String(localized: "On track.", comment: "Today, Overview card: the scored pillars are good"),
                                   rest: String(localized: "Keep the same rhythm.", comment: "Today, Overview card: every pillar is good"))
        }
        let lead: String
        switch (weakest.pillar, band == .low) {
        case (.train, true): lead = String(localized: "Training is holding you back.", comment: "Today, Overview card: Train is the weakest, low score")
        case (.train, false): lead = String(localized: "Training needs attention.", comment: "Today, Overview card: Train is the weakest, middle score")
        case (.eat, true): lead = String(localized: "Eating is holding you back.", comment: "Today, Overview card: Eat is the weakest, low score")
        case (.eat, false): lead = String(localized: "Eating needs attention.", comment: "Today, Overview card: Eat is the weakest, middle score")
        case (.sleep, true): lead = String(localized: "Sleep is holding you back.", comment: "Today, Overview card: Sleep is the weakest, low score")
        case (.sleep, false): lead = String(localized: "Sleep needs attention.", comment: "Today, Overview card: Sleep is the weakest, middle score")
        }
        let rest: String
        switch weakest.pillar {
        case .train: rest = trainTodayLine(TrainFacts(context))
        case .eat: rest = eatTodayLine(EatFacts(context), context)
        case .sleep: rest = sleepTodayLine(SleepFacts(context), context)
        }
        return PillarCoachLine(pillar: weakest.pillar, lead: lead, rest: rest)
    }

    /// The word in a pillar page's ring: its band's word once scored; with
    /// no score, what Today's Overview card says under the same ring
    /// ("Paused this week", "2 of 4 days", "Off in Settings", "Not
    /// tracked", `BalanceKit.caption`), so the words don't change with the
    /// tap.
    static func ringWord(_ score: PillarScore, paused: Bool) -> String {
        guard score.score != nil else { return BalanceKit.caption(score, paused: paused) }
        return word(score.pillar, band: PillarBand(score: score.score))
    }

    /// The word in a pillar's ring for its band.
    static func word(_ pillar: BalancePillar, band: PillarBand) -> String {
        switch (pillar, band) {
        case (_, .untracked): return String(localized: "Not tracked")
        case (.train, .good): return String(localized: "pillar.word.train.good", defaultValue: "On track",
                                            comment: "Train ring word, score 65 and up; inside the ring, keep it short")
        case (.train, .warning): return String(localized: "pillar.word.train.warning", defaultValue: "Building",
                                               comment: "Train ring word, score 45-64; inside the ring, keep it short")
        case (.train, .low): return String(localized: "pillar.word.train.low", defaultValue: "Falling behind",
                                           comment: "Train ring word, score under 45; inside the ring, keep it short")
        case (.eat, .good): return String(localized: "pillar.word.eat.good", defaultValue: "On plan",
                                          comment: "Eat ring word, score 65 and up; inside the ring, keep it short")
        case (.eat, .warning): return String(localized: "pillar.word.eat.warning", defaultValue: "Needs attention",
                                             comment: "Eat ring word, score 45-64; inside the ring, keep it short")
        case (.eat, .low): return String(localized: "pillar.word.eat.low", defaultValue: "Off plan",
                                         comment: "Eat ring word, score under 45; inside the ring, keep it short")
        case (.sleep, .good): return String(localized: "pillar.word.sleep.good", defaultValue: "Well rested",
                                            comment: "Sleep ring word, score 65 and up; inside the ring, keep it short")
        case (.sleep, .warning): return String(localized: "pillar.word.sleep.warning", defaultValue: "A bit short",
                                               comment: "Sleep ring word, score 45-64; inside the ring, keep it short")
        case (.sleep, .low): return String(localized: "pillar.word.sleep.low", defaultValue: "Short on sleep",
                                           comment: "Sleep ring word, score under 45; inside the ring, keep it short")
        }
    }
}

// MARK: - The 7 days, read once for a page

/// What every pillar's page reads: the inputs, the Balance Today shows,
/// today and the user's weight unit.
private struct PillarContext {
    let input: BalanceInputs
    let balance: Balance
    let cal: Calendar
    let today: Date
    let unit: WeightUnit
    /// When Apple Health was last read, if today.
    let refreshed: Date?

    init(_ input: BalanceInputs, balance: Balance? = nil, unit: WeightUnit = .kg, refreshed: Date? = nil) {
        self.input = input
        self.balance = balance ?? BalanceScore.current(input)
        cal = input.calendar
        today = input.calendar.startOfDay(for: input.now)
        self.unit = unit
        self.refreshed = refreshed.flatMap { input.calendar.isDate($0, inSameDayAs: input.now) ? $0 : nil }
    }

    /// The goal Balance's result follows: the plan's, else the profile's.
    var goal: FitnessGoal? { input.plan?.effectiveGoal ?? input.profile?.goal }

    /// "Today", "Yesterday", a weekday this week ("Thursday"), else the
    /// date ("22 Nov").
    func dayLabel(_ day: Date) -> String {
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: day), to: today).day ?? 0
        switch days {
        case 0: return String(localized: "Today", comment: "Pillar page: a day in the timeline")
        case 1: return String(localized: "Yesterday", comment: "Pillar page: a day in the timeline")
        case 2..<7: return day.formatted(.dateTime.weekday(.wide))
        default: return day.formatted(.dateTime.day().month(.abbreviated))
        }
    }

    /// `dayLabel` inside a sentence: "today", "yesterday", "Thursday".
    func dayInSentence(_ day: Date) -> String {
        switch cal.dateComponents([.day], from: cal.startOfDay(for: day), to: today).day ?? 0 {
        case 0: return String(localized: "today", comment: "Pillar page: today, inside a sentence")
        case 1: return String(localized: "yesterday", comment: "Pillar page: yesterday, inside a sentence")
        default: return dayLabel(day)
        }
    }

    /// A time of day as the locale writes it: "22:38", "10:38 PM".
    func clock(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }

    /// The share of today's food the day has usually reached by now (the
    /// meals' shares: breakfast 25%, lunch 35%, a snack 10%), so a card
    /// at breakfast isn't red for a day still to come.
    var dayShare: Double {
        switch cal.component(.hour, from: input.now) {
        case 4..<11: return 0.25
        case 11..<15: return 0.6
        case 15..<17: return 0.7
        default: return 1
        }
    }
}

/// Train's 7 days as the score counts them.
private struct TrainFacts {
    struct Session {
        let day: Date
        /// The groups with a completed set, in the session's order.
        let groups: [MuscleGroup]
        let sets: Int
        let volume: Double
        /// From the sets' times; nil when they were ticked after the fact
        /// (all at one time, so no real length).
        let minutes: Int?
        let session: WorkoutSession
    }

    enum Weak { case none, showingUp, coverage }

    let score: Int?
    let band: PillarBand
    let paused: Bool
    let everTrained: Bool
    let goal: Int
    /// Training days set in the plan (else the goal is the default 3).
    let goalSet: Bool
    let trained: Int
    let target: Double
    /// The split's muscles, as the score orders them.
    let groups: [MuscleGroup]
    let sets: [MuscleGroup: Double]
    let reached: Int
    /// The muscle with the fewest sets, while under target.
    let lagging: MuscleGroup?
    /// The muscle with the most sets, once past 20.
    let heaviest: MuscleGroup?
    let showingUp: Double
    let coverage: Double?
    /// The part whose shortfall costs the most points.
    let weak: Weak
    /// The window's workouts, newest first.
    let inWindow: [Session]
    /// The last three workouts, newest first.
    let recent: [Session]
    /// The next planned training days (today if planned and not trained
    /// yet), as many as there are workouts left.
    let next: [Date]

    var left: Int { max(0, goal - trained) }

    func setsOf(_ group: MuscleGroup) -> Double { sets[group] ?? 0 }

    init(_ c: PillarContext) {
        let input = c.input, cal = c.cal
        score = c.balance.train.score
        band = PillarBand(score: c.balance.train.score)
        let now = BalanceScore.currentWindow(input)
        paused = now.paused
        // The same days `trainScore` counts: a paused week leading the
        // window is left out, and the goal and target shrink to the rest.
        let pausedDays: Set<Date> = now.paused ? [] : now.pausedDays
        let window = now.window
        let share = BalanceScore.unpausedShare(window, pausedDays, cal)
        let setsStart = BalanceScore.dayStarts(window, cal).first { !pausedDays.contains($0) } ?? window.start
        let done = input.sessions.filter(\.hasCompletedSets)
        everTrained = !done.isEmpty
        let trained = Set(done.filter { $0.day >= window.start && $0.day < window.end }.map { cal.startOfDay(for: $0.day) })
            .subtracting(pausedDays).count
        self.trained = trained
        let goal = BalanceScore.trainGoal(input, unpaused: share)
        self.goal = goal
        goalSet = BalanceScore.weeklyGoal(input) != nil
        let target = BalanceScore.trainTarget(input, unpaused: share)
        self.target = target
        let groups = input.splitGroups.sorted { $0.rawValue < $1.rawValue }
        self.groups = groups
        let sets = MuscleActivityCalculator().effectiveSets(from: input.sessions, start: setsStart, end: window.end)
        self.sets = sets
        reached = groups.filter { (sets[$0] ?? 0) >= target }.count
        let fewest = groups.min { (sets[$0] ?? 0) < (sets[$1] ?? 0) }
        lagging = fewest.flatMap { (sets[$0] ?? 0) < target ? $0 : nil }
        let most = groups.max { (sets[$0] ?? 0) < (sets[$1] ?? 0) }
        heaviest = most.flatMap { (sets[$0] ?? 0) > 20 ? $0 : nil }
        let showingUp = min(1, Double(trained) / Double(goal))
        self.showingUp = showingUp
        let coverage: Double? = groups.isEmpty ? nil
            : groups.map { min(1, (sets[$0] ?? 0) / target) }.reduce(0, +) / Double(groups.count)
        self.coverage = coverage
        // Points each part leaves on the table: (1 − part) × its weight.
        let showShort = (1 - showingUp) * 0.6
        let coverShort = coverage.map { (1 - $0) * 0.4 } ?? 0
        weak = showShort <= 0 && coverShort <= 0 ? .none : showShort >= coverShort ? .showingUp : .coverage

        let weight = input.profile?.weightKg ?? 70
        func entry(_ session: WorkoutSession) -> Session {
            var trainedGroups: [MuscleGroup] = []
            for exercise in session.exercises where !exercise.completedSets.isEmpty && !trainedGroups.contains(exercise.group) {
                trainedGroups.append(exercise.group)
            }
            let minutes = TrainingEnergy.estimate(session, weightKg: weight)?.minutes
            return Session(day: cal.startOfDay(for: session.day), groups: trainedGroups, sets: session.completedSetCount,
                           volume: session.volume, minutes: minutes.flatMap { $0 > 5 ? $0 : nil }, session: session)
        }
        let newest = done.sorted { $0.day > $1.day }
        inWindow = newest.filter { $0.day >= window.start && $0.day < window.end }.map(entry)
        recent = newest.prefix(3).map(entry)

        var next: [Date] = []
        let weekdays = Set(input.profile?.weekdays ?? [])
        let left = max(0, goal - trained)
        if left > 0, !weekdays.isEmpty {
            let trainedToday = done.contains { cal.isDate($0.day, inSameDayAs: c.today) }
            for offset in 0..<7 where next.count < left {
                guard let day = cal.date(byAdding: .day, value: offset, to: c.today) else { continue }
                if offset == 0 && trainedToday { continue }
                if weekdays.contains(cal.component(.weekday, from: day)) { next.append(day) }
            }
        }
        self.next = next
    }
}

/// Eat's 7 days as the score counts them, and today so far.
private struct EatFacts {
    struct Day {
        let day: Date
        let entry: BalanceScore.EatDay
        /// The meal log's calories, only where the log scored that part (as
        /// `BalanceScore.eatDay` takes it): nil on a day the check-in
        /// answered for, or a partial log the day isn't judged on.
        let kcal: Int?
        /// The log's protein, likewise only where the log scored it.
        let proteinG: Int?
    }

    let score: Int?
    let status: PillarScore.Status
    let band: PillarBand
    let plan: NutritionPlan?
    let kidney: Bool
    let hidesCalories: Bool
    let waterCounts: Bool
    let scoresEat: Bool
    /// Weakest first, only parts that were scored (Balance's own ranking).
    let parts: [BalanceScore.EatPart]
    /// The window's days with a part, oldest first: finished days, and
    /// today once its log counts or it's checked in.
    let days: [Day]
    let proteinHits: Int, proteinDays: Int
    let calorieGood: Int, calorieDays: Int
    let waterGood: Int, waterDays: Int
    /// Calendar days in a row, back from yesterday, with protein short of a
    /// hit; a day with nothing scored (or paused) ends the run.
    let proteinStreak: Int
    /// Those days' average grams short, where the log had them.
    let proteinShortG: Int?
    /// The logged days mostly over the plan (true) or under (false).
    let over: Bool?
    /// Something was logged for Eat before these 7 days (a meal, a glass, a
    /// check-in), so a thin week doesn't say "yet" or "first" to someone
    /// coming back.
    let returning: Bool
    /// A meal logged in the 7 days, though with no plan meals can't score.
    let windowHasMeals: Bool
    let todayMeals: [MealEntry]
    let todayKcal: Int
    /// Nil when no meal today tells protein.
    let todayProtein: Int?
    let todayWater: Int
    let waterTarget: Int
    let todayCheck: EatCheckIn?

    var weakest: BalanceScore.EatPart? { parts.first }

    init(_ c: PillarContext) {
        let input = c.input, cal = c.cal, daily = input.daily
        let eat = c.balance.eat
        score = eat.score
        status = eat.status
        band = PillarBand(score: eat.score)
        plan = input.plan
        kidney = input.profile?.health?.has(.kidneyDisease) ?? false
        hidesCalories = input.settings.hidesCalories
        waterCounts = input.waterCounts
        scoresEat = input.settings.scoresEat
        parts = BalanceScore.eatScorable(input) ? BalanceScore.currentEatParts(input) : []

        // The window's days, as `eatWeek` reads them. Its meals, glasses and
        // check-ins are picked out by day once, rather than each day
        // scanning everything ever logged.
        let now = BalanceScore.currentWindow(input)
        returning = PillarPages.earliestDay(.eat, input: input).map { $0 < now.window.start } ?? false
        let pausedDays: Set<Date> = now.paused ? [] : now.pausedDays
        let window = EatDays(input, from: now.window.start)
        var finished: [Day] = []
        var todayDay: Day?
        var todayFromLog = false
        var windowHasMeals = false
        for day in BalanceScore.dayStarts(now.window, cal) where day <= c.today && !pausedDays.contains(day) {
            let meals = window.meals[day] ?? []
            let check = window.checks[day]
            let result = window.day(day, today: c.today, input)
            if !meals.isEmpty { windowHasMeals = true }
            // The log's numbers only where the log scored that part, as
            // `BalanceScore.eatDay` decides: a log of half the plan or more
            // speaks for the day; a smaller one only on a finished day with
            // no check-in (calories), or with no check-in at all (protein).
            // Elsewhere the check-in answered, and a partial log would read
            // as a whole day of eating.
            let kcal = meals.reduce(0) { $0 + $1.kcal }
            let covers = input.plan.map { Double(kcal) >= 0.5 * $0.calories } ?? false
            let known = meals.contains { $0.carriesMacros || $0.proteinG > 0 }
            let logCalories = input.plan != nil && !meals.isEmpty && !hidesCalories
                && (covers || (day < c.today && check == nil))
            let logProtein = input.plan != nil && known && !kidney && (covers || check == nil)
            let entry = Day(day: day, entry: result.day,
                            kcal: logCalories ? kcal : nil,
                            proteinG: logProtein ? meals.reduce(0, { $0 + $1.proteinG }) : nil)
            if day == c.today {
                todayDay = entry
                todayFromLog = result.todayFromLog
            } else {
                finished.append(entry)
            }
        }
        // Today's log so far counts only when it doesn't lower the score;
        // otherwise only its water does, as in `eatWeek`.
        if let today = todayDay {
            let values = finished.compactMap(\.entry.value)
            let bar = values.isEmpty ? 0.85 : values.reduce(0, +) / Double(values.count)
            if todayFromLog, let value = today.entry.value, value < bar {
                let water = BalanceScore.eatWater(input, drunk: window.water[c.today] ?? 0, hasFood: false)
                finished.append(Day(day: c.today, entry: BalanceScore.EatDay(water: water), kcal: nil, proteinG: nil))
            } else {
                finished.append(today)
            }
        }
        self.windowHasMeals = windowHasMeals
        // The parts' days as the Balance sheet counts them (water on days
        // with water alone too); the scored days for the rest.
        proteinDays = finished.filter { $0.entry.protein != nil }.count
        proteinHits = finished.filter { ($0.entry.protein ?? 0) >= 0.9 }.count
        calorieDays = finished.filter { $0.entry.calories != nil }.count
        calorieGood = finished.filter { ($0.entry.calories ?? 0) >= 0.9 }.count
        waterDays = finished.filter { $0.entry.water != nil }.count
        waterGood = finished.filter { ($0.entry.water ?? 0) >= 1 }.count
        let days = finished.filter { $0.entry.value != nil }
        self.days = days

        // Back a calendar day at a time from yesterday, as Sleep's short
        // nights are counted: a day with nothing scored, or paused, ends
        // the run rather than being stepped over.
        var streak = 0
        var short: [Int] = []
        var expected = cal.date(byAdding: .day, value: -1, to: c.today).map { cal.startOfDay(for: $0) }
        for day in days.reversed() where day.day < c.today {
            guard let wanted = expected, day.day == wanted,
                  let protein = day.entry.protein, protein < 0.9 else { break }
            streak += 1
            if let grams = day.proteinG, let plan = input.plan { short.append(max(0, Int(plan.protein) - grams)) }
            expected = cal.date(byAdding: .day, value: -1, to: wanted).map { cal.startOfDay(for: $0) }
        }
        proteinStreak = streak
        proteinShortG = short.isEmpty ? nil : short.reduce(0, +) / short.count

        var overDays = 0, underDays = 0
        if let plan = input.plan {
            for day in days where day.day < c.today {
                guard let kcal = day.kcal, day.entry.calories != nil else { continue }
                if Double(kcal) > 1.1 * plan.calories { overDays += 1 }
                if Double(kcal) < 0.9 * plan.calories { underDays += 1 }
            }
        }
        over = overDays > underDays ? true : underDays > overDays ? false : nil

        let meals = (window.meals[c.today] ?? []).sorted { $0.date < $1.date }
        todayMeals = meals
        todayKcal = meals.reduce(0) { $0 + $1.kcal }
        todayProtein = meals.contains(where: { $0.carriesMacros || $0.proteinG > 0 }) ? meals.reduce(0, { $0 + $1.proteinG }) : nil
        todayWater = window.water[c.today] ?? 0
        waterTarget = daily.waterTarget
        todayCheck = window.checks[c.today]
    }
}

/// Sleep's 7 nights as the score counts them, and the last two nights.
private struct SleepFacts {
    enum Source: Hashable {
        case health(AppleHealth.SleepNight)
        /// Hours logged by hand: exact minutes.
        case log
        /// "Slept about…": the band's middle.
        case estimate(SleepEstimate.Band)
    }

    struct Night {
        let day: Date
        /// As shown: Apple Health's time asleep, a logged night's exact
        /// minutes, an estimate's band middle.
        let minutes: Int
        let source: Source

        /// Measured or logged to the minute; an estimate is only a band
        /// ("6–7 h"), so it's never stated to the minute or compared so.
        var isExact: Bool {
            if case .estimate = source { return false }
            return true
        }
    }

    enum Weak { case none, length, regularity }

    let score: Int?
    let status: PillarScore.Status
    let band: PillarBand
    let scoresSleep: Bool
    /// The length that earns full credit, minutes.
    let full: Int
    let goal: Int
    /// The window's nights as the score counts them, oldest first.
    let nights: [Night]
    let average: Int?
    let reached: Int
    /// Midpoint spread of the window's Apple Health nights, minutes (5+).
    let spread: Double?
    let regularity: Double?
    let weak: Weak
    /// The night woken from today, and the one before (Apple Health first,
    /// then a logged night, then an estimate).
    let lastNight: Night?
    let nightBefore: Night?
    /// Nights in a row under `full`, to last night (or the night before
    /// when last night isn't in yet).
    let shortStreak: Int
    /// The usual wake time (median of the last 7), minutes after midnight.
    let wake: Int?
    /// When the user usually falls asleep (median of the last 7 Apple
    /// Health nights), minutes after midnight; nil without them.
    let usualBed: Int?
    /// The suggested lights-out: the usual wake time less the goal.
    let bedtime: (hour: Int, minute: Int)
    let cutting: Bool
    let reminderOn: Bool
    let healthConnected: Bool
    let healthAvailable: Bool
    /// Any Apple Health night in the window.
    let fromHealth: Bool
    /// A night before these 7 (Apple Health's, logged or estimated), so a
    /// thin week doesn't say "yet" or "first" to someone coming back (a
    /// Watch left off this week isn't new).
    let returning: Bool

    /// The week's nights are long enough: the average at full credit, and
    /// neither last night nor a run of nights short.
    var enough: Bool {
        (average ?? 0) >= full && shortStreak < 2 && (lastNight.map { $0.minutes >= full - 75 } ?? true)
    }

    init(_ c: PillarContext) {
        let input = c.input, cal = c.cal, daily = input.daily
        let sleep = c.balance.sleep
        score = sleep.score
        status = sleep.status
        band = PillarBand(score: sleep.score)
        scoresSleep = input.settings.scoresSleep
        let full = BalanceScore.sleepFull(input)
        self.full = Int(full)
        goal = input.sleepGoalMinutes

        // The nights `sleepScore` counts: Apple Health's, then estimates
        // where there's none. A night logged by hand is scored as its
        // band (an estimate, at 90%) but shown as logged.
        let now = BalanceScore.currentWindow(input)
        let pausedDays: Set<Date> = now.paused ? [] : now.pausedDays
        let byDay = Dictionary(input.nights.map { ($0.day, $0) }, uniquingKeysWith: { _, last in last })
        var nights: [Night] = []
        var credits: [Double] = []
        var measured: [AppleHealth.SleepNight] = []
        for day in BalanceScore.dayStarts(now.window, cal) where day <= c.today && !pausedDays.contains(day) {
            if let night = byDay[day] {
                nights.append(Night(day: day, minutes: night.asleepMinutes, source: .health(night)))
                credits.append(BalanceScore.sleepCredit(Double(night.asleepMinutes), full: full))
                measured.append(night)
            } else if input.settings.estimatesSleep, let estimate = daily.sleepEstimate(on: day) {
                // The log, while the estimate is still the one it set.
                if let log = daily.sleepLog(on: day), SleepEstimate.Band(minutes: log.minutes) == estimate.band {
                    nights.append(Night(day: day, minutes: log.minutes, source: .log))
                } else {
                    nights.append(Night(day: day, minutes: estimate.band.minutes, source: .estimate(estimate.band)))
                }
                credits.append(0.9 * BalanceScore.sleepCredit(Double(estimate.band.minutes), full: full))
            }
        }
        self.nights = nights
        fromHealth = !measured.isEmpty
        average = nights.isEmpty ? nil : nights.map(\.minutes).reduce(0, +) / nights.count
        reached = nights.filter { Double($0.minutes) >= full }.count
        let spread = BalanceScore.midpointSpread(measured, calendar: cal)
        self.spread = spread
        let regularity = spread.map { BalanceScore.sleepRegularity(spread: $0) }
        self.regularity = regularity
        if credits.isEmpty {
            weak = .none
        } else {
            let lengthShort = (1 - credits.reduce(0, +) / Double(credits.count)) * (regularity == nil ? 1 : 0.8)
            let regularShort = regularity.map { (1 - $0) * 0.2 } ?? 0
            weak = lengthShort <= 0 && regularShort <= 0 ? .none : lengthShort >= regularShort ? .length : .regularity
        }

        // The last two nights as Today shows them: exact logs over estimates.
        func night(on day: Date) -> Night? {
            if let health = byDay[day] { return Night(day: day, minutes: health.asleepMinutes, source: .health(health)) }
            if let log = daily.sleepLog(on: day) { return Night(day: day, minutes: log.minutes, source: .log) }
            if input.settings.estimatesSleep, let estimate = daily.sleepEstimate(on: day) {
                return Night(day: day, minutes: estimate.band.minutes, source: .estimate(estimate.band))
            }
            return nil
        }
        let yesterday = cal.date(byAdding: .day, value: -1, to: c.today) ?? c.today
        lastNight = night(on: c.today)
        nightBefore = night(on: yesterday)
        var streak = 0
        var day = lastNight == nil ? yesterday : c.today
        while streak < 14, let found = night(on: day), Double(found.minutes) < full {
            streak += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        shortStreak = streak

        // Circular medians (`SleepTimes`, shared with the meal times), so
        // 23:30 and 00:30 sit an hour apart.
        wake = SleepTimes.usualWake(input.nights.suffix(7), calendar: cal)
        usualBed = SleepTimes.usualBed(input.nights.suffix(7), calendar: cal)
        bedtime = BalanceScore.bedtime(input)
        cutting = input.plan?.effectiveGoal == .loseWeight
        reminderOn = daily.bedtimeReminder.isOn
        healthConnected = input.healthConnected
        healthAvailable = input.healthAvailable
        returning = PillarPages.earliestDay(.sleep, input: input).map { $0 < now.window.start } ?? false
    }
}

// MARK: - Train page

private extension PillarPages {

    static func trainPage(_ f: TrainFacts, _ c: PillarContext) -> PillarPage {
        let bandWord = PillarPages.word(.train, band: f.band)
        return PillarPage(pillar: .train, score: f.score, status: c.balance.train.status, band: f.band,
                          word: PillarPages.ringWord(c.balance.train, paused: c.balance.paused),
                          coach: trainCoach(f).joined(separator: "\n"), meta: trainMeta(f), stats: trainStats(f),
                          insight: trainInsight(f, c), tipsLabel: f.band.rangeLabel, tips: trainTips(f, c),
                          askQuestion: trainQuestion(f, c, word: bandWord), timeline: trainTimeline(f, c),
                          askQuestionWithSleep: nil)
    }

    static func setsText(_ value: Double) -> String { BalanceScore.setsText(value) }

    /// "1 set", "12 sets".
    static func setCount(_ count: Int) -> String {
        count == 1 ? String(localized: "1 set") : String(localized: "\(count) sets", comment: "Pillar chart: completed sets")
    }

    static func trainCoach(_ f: TrainFacts) -> [String] {
        let rest = String(localized: "Rest counts too.", comment: "Train page coach line, second sentence")
        guard f.everTrained else {
            return [String(localized: "No workouts logged yet.", comment: "Train page coach line, first sentence"),
                    String(localized: "Your first one starts the score.", comment: "Train page coach line, second sentence")]
        }
        guard f.score != nil else {
            return [String(localized: "This week is paused.", comment: "Train page coach line, first sentence"),
                    String(localized: "Training isn't scored while you rest.", comment: "Train page coach line, second sentence")]
        }
        let target = Int(f.target)
        switch f.weak {
        case .none:
            return [String(localized: "Training is on track.", comment: "Train page coach line, first sentence"), rest]
        case .showingUp:
            if f.band == .good {
                return [String(localized: "A good week so far.", comment: "Train page coach line, first sentence"),
                        f.left == 1 ? String(localized: "1 more workout makes \(f.goal).", comment: "Train page coach line: one workout left to the weekly goal")
                                    : String(localized: "\(f.left) more workouts make \(f.goal).", comment: "Train page coach line: workouts left to the weekly goal")]
            }
            if f.band == .low {
                if f.trained == 0 {
                    return [String(localized: "No workouts in the last 7 days.", comment: "Train page coach line, first sentence"),
                            String(localized: "One short session restarts it.", comment: "Train page coach line, second sentence")]
                }
                return [f.trained == 1 ? String(localized: "1 workout in the last 7 days.", comment: "Train page coach line, first sentence")
                                       : String(localized: "\(f.trained) workouts in the last 7 days.", comment: "Train page coach line, first sentence"),
                        String(localized: "One more session lifts it most.", comment: "Train page coach line, second sentence")]
            }
            return [String(localized: "\(f.trained) of \(f.goal) workouts this week.", comment: "Train page coach line, first sentence"),
                    f.left == 1 ? String(localized: "1 more reaches your goal.", comment: "Train page coach line: one workout left")
                                : String(localized: "\(f.left) more reach your goal.", comment: "Train page coach line: workouts left")]
        case .coverage:
            guard let lagging = f.lagging else {
                return [String(localized: "Training is on track.", comment: "Train page coach line, first sentence"), rest]
            }
            if f.band == .good {
                return [String(localized: "A good week so far.", comment: "Train page coach line, first sentence"),
                        String(localized: "Furthest behind: \(lagging.title).", comment: "Train page coach line: the muscle group furthest behind")]
            }
            if f.band == .low {
                return [String(localized: "Most muscles are under target.", comment: "Train page coach line, first sentence"),
                        String(localized: "\(f.reached) of \(f.groups.count) have \(target)+ sets.",
                               comment: "Train page coach line: muscle groups at the weekly set target")]
            }
            return [String(localized: "You're showing up.", comment: "Train page coach line, first sentence"),
                    String(localized: "\(lagging.title): \(setsText(f.setsOf(lagging))) of \(target) sets so far.",
                           comment: "Train page coach line: the muscle group furthest behind, its sets of the target")]
        }
    }

    /// The window and what the score weighs, before the first workout too
    /// (the coach line already says there's none); a paused week says so.
    static func trainMeta(_ f: TrainFacts) -> String {
        let days = String(localized: "Last 7 days", comment: "Pillar page meta line: the score's window")
        guard f.score != nil || !f.everTrained else {
            return String(localized: "Paused this week", comment: "Train page meta line")
        }
        if f.groups.isEmpty {
            return "\(days) · " + String(localized: "showing up 100%", comment: "Train page meta line: what the score weighs")
        }
        return "\(days) · " + String(localized: "showing up 60%", comment: "Train page meta line: what the score weighs")
            + " · " + String(localized: "coverage 40%", comment: "Train page meta line: what the score weighs (sets for each muscle)")
    }

    static func trainStats(_ f: TrainFacts) -> [PillarStat] {
        let scored = f.score != nil
        let share = Double(f.trained) / Double(max(1, f.goal))
        let workoutsTone: PillarBand = !scored ? .untracked : share >= 1 ? .good : share >= 0.5 ? .warning : .low
        let workouts = PillarStat(id: "workouts", symbol: "dumbbell.fill",
                                  label: String(localized: "Workouts", comment: "Train page card label"),
                                  value: "\(f.trained)", unit: "/ \(f.goal)",
                                  note: String(localized: "this week", comment: "Train page card note: the last 7 days"),
                                  tone: workoutsTone,
                                  status: f.left == 0 ? String(localized: "goal met", comment: "Train page card status: weekly workouts reached")
                                                      : String(localized: "\(f.left) to go", comment: "Train page card status: workouts left this week"),
                                  trend: .steady)
        guard !f.groups.isEmpty else {
            let sets = f.inWindow.reduce(0) { $0 + $1.sets }
            return [workouts, PillarStat(id: "sets", symbol: "checklist",
                                         label: String(localized: "Sets", comment: "Train page card label"),
                                         value: "\(sets)", unit: nil,
                                         note: String(localized: "this week", comment: "Train page card note: the last 7 days"),
                                         tone: .untracked, status: String(localized: "done", comment: "Train page card status: sets done"),
                                         trend: .steady)]
        }
        let target = Int(f.target)
        let musclesTone: PillarBand
        let status: String
        if let lagging = f.lagging {
            musclesTone = !scored ? .untracked : f.setsOf(lagging) >= f.target / 2 ? .warning : .low
            status = String(localized: "\(lagging.title) \(setsText(f.setsOf(lagging)))/\(target)",
                            comment: "Train page card status: the muscle group furthest behind and its sets of the target: Abs & Core 2/10")
        } else {
            musclesTone = scored ? .good : .untracked
            status = String(localized: "all at target", comment: "Train page card status: every muscle group reached its sets")
        }
        let muscles = PillarStat(id: "muscles", symbol: "checklist",
                                 label: String(localized: "Muscles at target", comment: "Train page card label: muscle groups with their weekly sets"),
                                 value: "\(f.reached)", unit: "/ \(f.groups.count)",
                                 note: String(localized: "\(target)+ sets each", comment: "Train page card note: the weekly set target"),
                                 tone: musclesTone, status: status, trend: .steady)
        return [workouts, muscles]
    }

    /// The days of `next` as words: "Saturday and Sunday".
    static func dayList(_ days: [Date], _ c: PillarContext) -> String {
        days.map { day in
            c.cal.isDate(day, inSameDayAs: c.today)
                ? String(localized: "today", comment: "Pillar page: today, inside a sentence")
                : day.formatted(.dateTime.weekday(.wide))
        }.formatted(.list(type: .and))
    }

    /// "Quads + Glutes", "Chest + Back + 3 more".
    static func groupsText(_ groups: [MuscleGroup]) -> String {
        guard groups.count > 3 else { return groups.map(\.title).joined(separator: " + ") }
        let first = groups.prefix(2).map(\.title).joined(separator: " + ")
        // A key of its own: the meal list's "Beef pho + 2 more" has the same
        // English but another noun in Vietnamese (dishes, not muscle groups).
        return String(localized: "pillar.groups.more", defaultValue: "\(first) + \(groups.count - 2) more",
                      comment: "Pillar page: muscle groups of a session: Chest + Back + 3 more (more muscle groups, not dishes)")
    }

    static func trainInsight(_ f: TrainFacts, _ c: PillarContext) -> PillarInsight? {
        guard f.everTrained else {
            return PillarInsight(symbol: "dumbbell.fill",
                                 title: String(localized: "Start small", comment: "Train page insight title"),
                                 text: String(localized: "A first workout of 20 to 30 minutes is enough. Showing up is 60% of this score, so the first session moves it most.",
                                              comment: "Train page insight"))
        }
        guard f.score != nil else {
            return PillarInsight(symbol: "dumbbell.fill",
                                 title: String(localized: "Rest is part of the plan", comment: "Train page insight title"),
                                 text: String(localized: "A paused week isn't scored. Everything you log is still kept.", comment: "Train page insight"))
        }
        let target = Int(f.target)
        if f.weak == .showingUp || f.inWindow.isEmpty {
            var text = String(localized: "Workouts are 60% of this score, so each session lifts it most.", comment: "Train page insight")
            if let last = f.recent.first {
                text += " " + String(localized: "Your last one was \(c.dayInSentence(last.day)): \(groupsText(last.groups)), \(setCount(last.sets)).",
                                     comment: "Train page insight: the last workout's day (today, yesterday, Thursday), muscle groups and sets")
            }
            if !f.next.isEmpty {
                text += " " + String(localized: "Next planned: \(dayList(f.next, c)).", comment: "Train page insight: the next planned training days")
            }
            return PillarInsight(symbol: "dumbbell.fill",
                                 title: String(localized: "Showing up counts most", comment: "Train page insight title"), text: text)
        }
        // Most muscles short: which, and when to catch up.
        if f.weak == .coverage, f.band != .good, !f.groups.isEmpty {
            let behind = f.groups.filter { f.setsOf($0) < f.target }.sorted { f.setsOf($0) < f.setsOf($1) }.prefix(3)
            let list = behind.map { "\($0.title) \(setsText(f.setsOf($0)))" }.formatted(.list(type: .and))
            var text = String(localized: "Each muscle in your split aims for \(target) sets a week, and \(f.reached) of \(f.groups.count) are there. Furthest behind: \(list).",
                              comment: "Train page insight: the weekly set target, muscle groups at it, then the furthest behind with their sets")
            text += " " + (f.next.isEmpty
                ? String(localized: "A few sets for each in your next sessions catches them up.", comment: "Train page insight")
                : f.next.count == 1
                ? String(localized: "Your next session, \(dayList(f.next, c)), is the chance to catch up.",
                         comment: "Train page insight: the only planned training day left")
                : String(localized: "Your next sessions, \(dayList(f.next, c)), are the chance to catch up.",
                         comment: "Train page insight: the next planned training days"))
            return PillarInsight(symbol: "checklist",
                                 title: String(localized: "Sets for each muscle", comment: "Train page insight title"), text: text)
        }
        // The window's biggest session, and what's left.
        guard let best = f.inWindow.max(by: { $0.sets < $1.sets }) else { return nil }
        var text = best.volume > 0
            ? String(localized: "\(setCount(best.sets)) and \(c.unit.total(best.volume)) lifted.",
                     comment: "Train page insight: a session's sets (12 sets) and volume (4,893 kg)")
            : String(localized: "\(setCount(best.sets)) done.", comment: "Train page insight: a session's sets (12 sets)")
        if let lagging = f.lagging {
            let need = Int((f.target - f.setsOf(lagging)).rounded(.up))
            text += " " + (need <= 6
                ? String(localized: "\(lagging.title): \(setsText(f.setsOf(lagging))) of \(target) sets this week. \(need) more next session gets it there.",
                         comment: "Train page insight: the muscle group furthest behind, its sets, the target and the sets it still needs")
                : String(localized: "\(lagging.title): \(setsText(f.setsOf(lagging))) of \(target) sets this week. 3 or 4 in each of your next sessions gets it there.",
                         comment: "Train page insight: the muscle group furthest behind, its sets and the target"))
        } else {
            text += " " + String(localized: "Every muscle in your split has \(target)+ sets this week. Past about 20, more doesn't add more.",
                                 comment: "Train page insight: all muscle groups reached the weekly target")
        }
        return PillarInsight(symbol: "dumbbell.fill",
                             title: "\(groupsText(best.groups)) · \(c.dayLabel(best.day))",
                             text: text)
    }

    static func trainTips(_ f: TrainFacts, _ c: PillarContext) -> [PillarTip] {
        guard f.everTrained else {
            return [PillarTip(id: "days", tone: .untracked,
                              lead: String(localized: "Pick 2 or 3 days a week", comment: "Train tip, bold part"),
                              rest: String(localized: "you can keep, and put them in your plan.", comment: "Train tip, after the bold part")),
                    PillarTip(id: "start", tone: .untracked,
                              lead: String(localized: "Start light:", comment: "Train tip, bold part"),
                              rest: String(localized: "6 to 8 sets in a first session is plenty.", comment: "Train tip, after the bold part"))]
        }
        // A paused week has no score, so its tips' dots stay grey.
        guard f.score != nil else {
            return [PillarTip(id: "rest", tone: .untracked,
                              lead: String(localized: "Rest counts too:", comment: "Train tip, bold part"),
                              rest: String(localized: "muscles grow between sessions.", comment: "Train tip, after the bold part")),
                    PillarTip(id: "return", tone: .untracked,
                              lead: String(localized: "Coming back:", comment: "Train tip, bold part"),
                              rest: String(localized: "start a little lighter than you left off.", comment: "Train tip, after the bold part"))]
        }
        let target = Int(f.target)
        var sessions: PillarTip?
        if f.left > 0 {
            let lead = f.left == 1 ? String(localized: "1 more workout", comment: "Train tip, bold part")
                : String(localized: "\(f.left) more workouts", comment: "Train tip, bold part")
            let rest = f.next.isEmpty
                ? String(localized: "for your \(f.goal) this week.", comment: "Train tip, after the bold part '2 more workouts': the weekly workout goal")
                : String(localized: "for your \(f.goal) this week: \(dayList(f.next, c)).",
                         comment: "Train tip, after the bold part '2 more workouts': the weekly goal, then the next planned days")
            sessions = PillarTip(id: "sessions", tone: Double(f.trained) / Double(max(1, f.goal)) >= 0.5 ? .warning : .low, lead: lead, rest: rest)
        }
        var lagging: PillarTip?
        if let group = f.lagging {
            let need = Int((f.target - f.setsOf(group)).rounded(.up))
            lagging = PillarTip(id: "lagging", tone: f.setsOf(group) >= f.target / 2 ? .warning : .low,
                                lead: String(localized: "\(group.title) \(setsText(f.setsOf(group)))/\(target) sets:",
                                             comment: "Train tip, bold part: the muscle group furthest behind, its sets of the target"),
                                rest: need <= 6
                                    ? String(localized: "add \(need) next session.", comment: "Train tip, after the bold part: sets to add")
                                    : String(localized: "add 3 or 4 in each of your next sessions.", comment: "Train tip, after the bold part"))
        }
        var tips = (f.weak == .coverage ? [lagging, sessions] : [sessions, lagging]).compactMap { $0 }
        if let heavy = f.heaviest {
            tips.append(PillarTip(id: "volume", tone: .warning,
                                  lead: String(localized: "\(heavy.title), \(setsText(f.setsOf(heavy))) sets:",
                                               comment: "Train tip, bold part: a muscle group past 20 sets this week"),
                                  rest: String(localized: "past about 20 a week, more doesn't add more.", comment: "Train tip, after the bold part")))
        } else if f.band == .good || tips.count < 2 {
            tips.append(PillarTip(id: "volume", tone: .good,
                                  lead: String(localized: "Stay under 20 sets", comment: "Train tip, bold part"),
                                  rest: String(localized: "for each muscle a week: more isn't better.", comment: "Train tip, after the bold part")))
        }
        if tips.count < 2 {
            tips.append(PillarTip(id: "rest", tone: .good,
                                  lead: String(localized: "Rest counts too:", comment: "Train tip, bold part"),
                                  rest: String(localized: "muscles grow between sessions.", comment: "Train tip, after the bold part")))
        }
        if !f.goalSet, tips.count < 3 {
            tips.append(PillarTip(id: "plan", tone: .warning,
                                  lead: String(localized: "Set your training days", comment: "Train tip, bold part"),
                                  rest: String(localized: "in your plan, so the goal is yours, not 3.", comment: "Train tip, after the bold part")))
        }
        return Array(tips.prefix(3))
    }

    static func trainQuestion(_ f: TrainFacts, _ c: PillarContext, word: String) -> String {
        var lines: [String] = []
        if let score = f.score {
            lines.append(String(localized: "My MUSQ Train score for the last 7 days: \(score)/100 (\(word)).",
                                comment: "AI question line, Train page: the score and its word"))
        } else {
            lines.append(String(localized: "My MUSQ Train score for the last 7 days isn't scored (paused or no workouts yet).",
                                comment: "AI question line, Train page"))
        }
        if let goal = c.goal { lines.append(String(localized: "Goal: \(goal.title).", comment: "AI question line")) }
        lines.append(f.goalSet
                     ? String(localized: "Workouts: \(f.trained) of \(f.goal) planned days.", comment: "AI question line, Train page")
                     : String(localized: "Workouts: \(f.trained) (no training days set; the goal counts as \(f.goal)).", comment: "AI question line, Train page"))
        if !f.groups.isEmpty {
            var line = String(localized: "Muscles at \(Int(f.target))+ sets this week: \(f.reached) of \(f.groups.count).",
                              comment: "AI question line, Train page")
            let behind = f.groups.filter { f.setsOf($0) < f.target }.sorted { f.setsOf($0) < f.setsOf($1) }.prefix(4)
            if !behind.isEmpty {
                line += " " + String(localized: "Behind: \(behind.map { "\($0.title) \(setsText(f.setsOf($0)))" }.joined(separator: ", ")).",
                                     comment: "AI question line, Train page: muscle groups under target with their sets")
            }
            lines.append(line)
        }
        if !f.inWindow.isEmpty {
            let sessions = f.inWindow.prefix(5).map { s -> String in
                var text = "\(c.dayLabel(s.day)) \(groupsText(s.groups)), \(setCount(s.sets))"
                if s.volume > 0 { text += ", \(c.unit.total(s.volume))" }
                return text
            }
            lines.append(String(localized: "Sessions: \(sessions.joined(separator: "; ")).", comment: "AI question line, Train page: the week's sessions"))
        }
        lines.append(String(localized: "How exactly do I lift my Train score this week?", comment: "AI question, Train page: the question itself"))
        return String(lines.joined(separator: "\n").prefix(1_900))
    }

    static func trainTimeline(_ f: TrainFacts, _ c: PillarContext) -> [PillarEvent] {
        var events: [PillarEvent] = []
        var records = 0
        for session in f.recent {
            let last = session.session.exercises.flatMap(\.completedSets).compactMap(\.completedAt).max() ?? session.day
            var detail = [c.dayLabel(session.day), setCount(session.sets)]
            if session.volume > 0 { detail.append(c.unit.total(session.volume)) }
            if let minutes = session.minutes {
                detail.append(String(localized: "~\(minutes) min", comment: "Train timeline: a session's estimated length"))
            }
            events.append(PillarEvent(id: "session-\(Int(session.day.timeIntervalSince1970))", symbol: "dumbbell.fill",
                                      title: groupsText(session.groups), detail: detail.joined(separator: " · "), date: last))
            // The session's best record, if it set one (two at most).
            guard records < 2, let record = bestRecord(in: session.session, c) else { continue }
            records += 1
            events.append(PillarEvent(id: "record-\(record.id)", symbol: "trophy.fill",
                                      title: String(localized: "New record · \(record.name)", comment: "Train timeline: a personal record and the exercise"),
                                      detail: "\(c.dayLabel(session.day)) · \(record.detail)", date: record.date))
        }
        return events.sorted { $0.date > $1.date }
    }

    /// The session's record set with the highest estimated max (else the
    /// most reps, the longest hold): what it was, and the exercise.
    static func bestRecord(in session: WorkoutSession, _ c: PillarContext) -> (id: UUID, name: String, detail: String, date: Date)? {
        var best: (id: UUID, name: String, detail: String, date: Date, rank: Double)?
        var seen: Set<String> = []
        for exercise in session.exercises where !exercise.completedSets.isEmpty && !seen.contains(exercise.exerciseName) {
            seen.insert(exercise.exerciseName)
            let ids = PerformanceHistory.recordSetIDs(for: exercise.exerciseName, in: c.input.sessions)
            let sets = session.exercises.filter { $0.exerciseName == exercise.exerciseName }.flatMap(\.completedSets)
            for set in sets where ids.contains(set.id) {
                let date = set.completedAt ?? session.day
                if !exercise.isTimed, let estimate = PerformanceHistory.estimatedMax(weight: set.weight, reps: set.reps) {
                    let kilos = c.unit.fromKilograms(estimate).formatted(.number.precision(.fractionLength(0...1)))
                    let detail = String(localized: "est. 1RM \(kilos)\u{00A0}\(c.unit.symbol)",
                                        comment: "Train timeline: a record's estimated one-rep max: est. 1RM 123.5 kg")
                    if (best?.rank ?? -1) < 10_000 + estimate { best = (set.id, exercise.exerciseName, detail, date, 10_000 + estimate) }
                } else if (best?.rank ?? -1) < Double(set.reps) {
                    best = (set.id, exercise.exerciseName, exercise.setMeasure.value(set.reps), date, Double(set.reps))
                }
            }
        }
        return best.map { ($0.id, $0.name, $0.detail, $0.date) }
    }

    static func trainTodayLine(_ f: TrainFacts) -> String {
        if f.weak == .coverage, let lagging = f.lagging {
            return String(localized: "\(lagging.title): \(setsText(f.setsOf(lagging))) of \(Int(f.target)) sets. Add a few next session.",
                          comment: "Today, Overview card, after the bold part: the muscle group furthest behind")
        }
        if f.left > 0 {
            return String(localized: "\(f.trained) of \(f.goal) workouts this week: \(f.left) more to go.",
                          comment: "Today, Overview card, after the bold part: workouts this week")
        }
        return String(localized: "Training is on track. Rest counts too.")
    }
}

// MARK: - Eat page

private extension PillarPages {

    static func eatPage(_ f: EatFacts, _ c: PillarContext) -> PillarPage {
        let bandWord = PillarPages.word(.eat, band: f.band)
        return PillarPage(pillar: .eat, score: f.score, status: f.status, band: f.band,
                          word: PillarPages.ringWord(c.balance.eat, paused: c.balance.paused),
                          coach: eatCoach(f).joined(separator: "\n"), meta: eatMeta(f), stats: eatStats(f, c),
                          insight: eatInsight(f, c), tipsLabel: f.band.rangeLabel, tips: eatTips(f, c),
                          askQuestion: eatQuestion(f, c, word: bandWord), timeline: eatTimeline(f, c),
                          askQuestionWithSleep: nil)
    }

    static func grams(_ value: Double) -> Int { Int(value.rounded()) }

    static func eatCoach(_ f: EatFacts) -> [String] {
        switch f.status {
        case .off:
            if f.scoresEat {
                return [String(localized: "Eating has nothing to score.", comment: "Eat page coach line, first sentence"),
                        String(localized: "Calorie numbers are hidden, and protein is your doctor's call.", comment: "Eat page coach line, second sentence")]
            }
            return [String(localized: "Eating isn't scored.", comment: "Eat page coach line, first sentence"),
                    String(localized: "You turned it off in Settings › Balance.", comment: "Pillar page coach line. Settings › Balance names MUSQ's own screens")]
        case .notTracked:
            let checkIn = String(localized: "Check in tonight: two taps.", comment: "Eat page coach line, second sentence")
            // Meals score only against a plan; check-ins score without one.
            if f.plan == nil, f.windowHasMeals {
                return [String(localized: "Meals count once your plan is set.",
                               comment: "Eat page coach line, first sentence: meals were logged, but with no nutrition plan they can't be scored"),
                        checkIn]
            }
            // "Yet" only for someone new (nothing before these 7 days).
            return [f.returning
                        ? String(localized: "No meals or check-ins in the last 7 days.", comment: "Eat page coach line, first sentence: someone who logged before")
                        : String(localized: "No meals or check-ins yet.", comment: "Eat page coach line, first sentence"),
                    checkIn]
        case .needsMore(let have, let need):
            let left = need - have
            return [String(localized: "\(have) of \(need) days logged.", comment: "Eat page coach line: days logged of the 4 the score needs"),
                    left == 1 ? String(localized: "1 more day shows your score.", comment: "Eat page coach line, second sentence")
                              : String(localized: "\(left) more days show your score.", comment: "Eat page coach line, second sentence")]
        case .scored:
            break
        }
        let calorieOK = f.calorieDays > 0 && f.calorieGood * 2 >= f.calorieDays
        if f.band == .good {
            let line = String(localized: "Eating is on plan.", comment: "Eat page coach line, first sentence")
            let allGood = f.proteinHits == f.proteinDays && f.calorieGood == f.calorieDays && f.waterGood == f.waterDays
            switch allGood ? nil : f.weakest {
            case .protein: return [line, String(localized: "Protein is the one to watch.", comment: "Eat page coach line, second sentence")]
            case .calories: return [line, String(localized: "Calories drift a little.", comment: "Eat page coach line, second sentence")]
            case .water: return [line, String(localized: "Water is a little behind.", comment: "Eat page coach line, second sentence")]
            case nil: return [line, String(localized: "Keep the same portions.", comment: "Eat page coach line, second sentence")]
            }
        }
        switch f.weakest {
        case .protein:
            let short = f.proteinStreak >= 2
                ? String(localized: "protein was short \(f.proteinStreak) days in a row.", comment: "Eat page coach line, after 'Calories are fine, but'")
                : String(localized: "protein hit only \(f.proteinHits) of \(f.proteinDays) days.", comment: "Eat page coach line, after 'Calories are fine, but'")
            if calorieOK {
                return [String(localized: "Calories are fine, but", comment: "Eat page coach line, first line; the second goes on with protein"), short]
            }
            let first = f.proteinStreak >= 2
                ? String(localized: "Protein was short \(f.proteinStreak) days in a row.", comment: "Eat page coach line, first sentence")
                : String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days.", comment: "Eat page coach line, first sentence")
            // Scored from check-ins with no plan (a profile from before the
            // plan's questions): no grams to aim for.
            guard let plan = f.plan else {
                return [first, String(localized: "A protein source at each meal helps most.", comment: "Eat page coach line, second sentence, no nutrition plan")]
            }
            return [first, String(localized: "Aim for about \(grams(plan.protein)) g a day.", comment: "Eat page coach line: the plan's daily protein")]
        case .calories:
            let off = f.calorieDays - f.calorieGood
            let first = String(localized: "Calories were off \(off) of \(f.calorieDays) days.", comment: "Eat page coach line, first sentence")
            switch f.over {
            case true?: return [first, String(localized: "Mostly over the plan.", comment: "Eat page coach line, second sentence")]
            case false?: return [first, String(localized: "Mostly under the plan.", comment: "Eat page coach line, second sentence")]
            case nil:
                guard let plan = f.plan else {
                    return [first, String(localized: "Finish your plan for a daily target.",
                                          comment: "Eat page coach line, second sentence: no nutrition plan yet (Today's 'Finish your plan')")]
                }
                return [first, String(localized: "Aim for about \(Int(plan.calories).formatted()) kcal a day.", comment: "Eat page coach line: the plan's daily calories")]
            }
        case .water:
            return [String(localized: "Food is close to plan.", comment: "Eat page coach line, first sentence"),
                    String(localized: "Water reached the target \(f.waterGood) of \(f.waterDays) days.", comment: "Eat page coach line, second sentence")]
        case nil:
            return [String(localized: "Eating needs attention.", comment: "Eat page coach line, first sentence"),
                    String(localized: "Check in each evening.", comment: "Eat page coach line, second sentence")]
        }
    }

    /// The window and what the score weighs, whatever the status (the coach
    /// line above says how many days are in); off says where to turn it on.
    static func eatMeta(_ f: EatFacts) -> String {
        if f.status == .off {
            return String(localized: "Not scored · Settings › Balance", comment: "Pillar page meta line. Settings › Balance names MUSQ's own screens")
        }
        // The weights, shared out again when a part can't count.
        let protein = f.kidney ? 0 : 0.45, calories = f.hidesCalories ? 0 : 0.40, water = f.waterCounts ? 0.15 : 0
        let total = max(0.01, protein + calories + water)
        func percent(_ weight: Double) -> Int { Int((weight / total * 100).rounded()) }
        var parts = [String(localized: "Last 7 days", comment: "Pillar page meta line: the score's window")]
        if protein > 0 { parts.append(String(localized: "protein \(percent(protein))%", comment: "Eat page meta line: what the score weighs")) }
        if calories > 0 { parts.append(String(localized: "calories \(percent(calories))%", comment: "Eat page meta line: what the score weighs")) }
        if water > 0 { parts.append(String(localized: "water \(percent(water))%", comment: "Eat page meta line: what the score weighs")) }
        return parts.joined(separator: " · ")
    }

    static func litresNumber(_ ml: Int) -> String {
        (Double(ml) / 1_000).formatted(.number.precision(.fractionLength(0...2)))
    }

    static func eatStats(_ f: EatFacts, _ c: PillarContext) -> [PillarStat] {
        let today = String(localized: "today", comment: "Eat page card note")
        var stats: [PillarStat] = []
        if !f.kidney, let plan = f.plan {
            let target = grams(plan.protein)
            if let eaten = f.todayProtein {
                let pace = Double(eaten) / max(1, plan.protein * c.dayShare)
                let tone: PillarBand = pace >= 0.9 ? .good : pace >= 0.5 ? .warning : .low
                let done = Double(eaten) >= 0.9 * plan.protein
                stats.append(PillarStat(id: "protein", symbol: "bolt.fill",
                                        label: String(localized: "Protein", comment: "Eat page card label"),
                                        value: "\(eaten)", unit: "/ \(target) g", note: today, tone: tone,
                                        status: done ? String(localized: "on target", comment: "Eat page card status: protein reached")
                                            : tone == .good ? String(localized: "on pace", comment: "Eat page card status: protein on pace for the time of day")
                                            : String(localized: "\(max(0, target - eaten)) g", comment: "Eat page card status: protein still to eat today"),
                                        trend: done || tone == .good ? .steady : .down,
                                        spokenStatus: done || tone == .good ? nil
                                            : String(localized: "\(max(0, target - eaten)) g still to eat", comment: "Eat page card, VoiceOver: protein still to eat today")))
            } else {
                stats.append(PillarStat(id: "protein", symbol: "bolt.fill",
                                        label: String(localized: "Protein", comment: "Eat page card label"),
                                        value: "—", unit: "/ \(target) g", note: today, tone: .untracked,
                                        status: String(localized: "not logged", comment: "Pillar page card status: nothing logged"), trend: .steady))
            }
        }
        if !f.hidesCalories, let plan = f.plan {
            let target = Int(plan.calories)
            let eaten = f.todayKcal
            if f.todayMeals.isEmpty {
                // "—" as Protein's beside it: nothing logged isn't 0 eaten.
                stats.append(PillarStat(id: "calories", symbol: "flame.fill",
                                        label: String(localized: "Calories", comment: "Eat page card label"),
                                        value: "—", unit: "/ \(target.formatted())", note: today, tone: .untracked,
                                        status: String(localized: "not logged", comment: "Pillar page card status: nothing logged"), trend: .steady))
            } else if Double(eaten) > 1.1 * plan.calories {
                let over = eaten - target
                stats.append(PillarStat(id: "calories", symbol: "flame.fill",
                                        label: String(localized: "Calories", comment: "Eat page card label"),
                                        value: eaten.formatted(), unit: "/ \(target.formatted())",
                                        note: String(localized: "plan \(target.formatted())", comment: "Eat page card note: the plan's calories"),
                                        tone: Double(eaten) > 1.3 * plan.calories ? .low : .warning,
                                        status: String(localized: "\(over.formatted()) over", comment: "Eat page card status: kcal over the plan"),
                                        trend: .up,
                                        spokenStatus: String(localized: "\(over.formatted()) kcal over plan", comment: "Eat page card, VoiceOver: kcal over the plan today")))
            } else {
                // Under the plan: fine while the day is still going, not
                // once most of it has passed with little logged.
                let left = max(0, target - eaten)
                let pace = Double(eaten) / max(1, plan.calories * c.dayShare)
                let tone: PillarBand = Double(eaten) >= 0.9 * plan.calories || pace >= 0.9 ? .good : pace >= 0.5 ? .warning : .low
                let status = Double(eaten) >= 0.9 * plan.calories
                    ? String(localized: "on plan", comment: "Eat page card status: calories within the plan")
                    : tone == .good ? String(localized: "on pace", comment: "Eat page card status: calories on pace for the time of day")
                    : String(localized: "behind", comment: "Eat page card status: well under the calories expected by this time of day")
                stats.append(PillarStat(id: "calories", symbol: "flame.fill",
                                        label: String(localized: "Calories", comment: "Eat page card label"),
                                        value: eaten.formatted(), unit: "/ \(target.formatted())",
                                        note: left > 0 ? String(localized: "\(left.formatted()) kcal left", comment: "Eat page card note: calories left today")
                                            : String(localized: "plan reached", comment: "Eat page card note"),
                                        tone: tone, status: status, trend: tone == .good ? .steady : .down,
                                        spokenStatus: tone == .good ? nil
                                            : String(localized: "behind for this time of day", comment: "Eat page card, VoiceOver: well under the calories expected by now")))
            }
        }
        if stats.count < 2, f.waterCounts {
            let drunk = f.todayWater, target = f.waterTarget
            let pace = Double(drunk) / max(1, Double(target) * c.dayShare)
            let tone: PillarBand = drunk >= target || pace >= 0.9 ? .good : pace >= 0.5 ? .warning : .low
            stats.append(PillarStat(id: "water", symbol: "drop.fill",
                                    label: String(localized: "Water", comment: "Eat page card label"),
                                    value: litresNumber(drunk), unit: "/ \(DailyStore.litres(target))", note: today, tone: tone,
                                    status: drunk >= target ? String(localized: "done", comment: "Eat page card status: water target reached")
                                        : String(localized: "\(target - drunk) ml to go", comment: "Eat page card status: water left today"),
                                    trend: .steady))
        }
        if stats.count < 2 {
            stats.append(PillarStat(id: "meals", symbol: "fork.knife",
                                    label: String(localized: "Meals", comment: "Eat page card label"),
                                    value: "\(f.todayMeals.count)", unit: nil, note: today,
                                    tone: f.todayMeals.isEmpty ? .untracked : .good,
                                    status: f.todayMeals.isEmpty ? String(localized: "not logged", comment: "Pillar page card status: nothing logged")
                                        : String(localized: "logged", comment: "Eat page card status: something logged today (meals, or water)"),
                                    trend: .steady))
        }
        // Still one short (no plan, or kidney disease with calories hidden,
        // and water not counting): today's water as plain information, grey
        // and with no target, as it isn't scored.
        if stats.count < 2 {
            stats.append(PillarStat(id: "water", symbol: "drop.fill",
                                    label: String(localized: "Water", comment: "Eat page card label"),
                                    value: f.todayWater > 0 ? litresNumber(f.todayWater) : "—",
                                    unit: f.todayWater > 0 ? "L" : nil, note: today, tone: .untracked,
                                    status: f.todayWater > 0 ? String(localized: "logged", comment: "Eat page card status: something logged today (meals, or water)")
                                        : String(localized: "not logged", comment: "Pillar page card status: nothing logged"),
                                    trend: .steady))
        }
        return Array(stats.prefix(2))
    }

    /// What covers a protein gap, as the evening nudge says it.
    static func proteinFood(_ gap: Int) -> String {
        gap <= 22 ? String(localized: "A Greek yogurt adds about 20 g.", comment: "Eat page: a food that covers about 20 g of protein")
            : gap <= 40 ? String(localized: "A chicken breast adds about 35 g.", comment: "Eat page: a food that covers about 35 g of protein")
            : String(localized: "A chicken breast and a Greek yogurt add about 55 g.", comment: "Eat page: foods that cover about 55 g of protein")
    }

    static func eatInsight(_ f: EatFacts, _ c: PillarContext) -> PillarInsight? {
        switch f.status {
        case .off:
            return nil
        case .notTracked, .needsMore:
            // With no plan, meals can't score: the check-in is the way in.
            if f.plan == nil {
                return PillarInsight(symbol: "fork.knife",
                                     title: String(localized: "Two taps a day is enough", comment: "Eat page insight title"),
                                     text: String(localized: "Check in each evening on protein and portions: 4 days in a week give a score. Logged meals count too once you finish your plan.",
                                                  comment: "Eat page insight, no nutrition plan yet (Today's 'Finish your plan')"))
            }
            return PillarInsight(symbol: "fork.knife",
                                 title: String(localized: "Two taps a day is enough", comment: "Eat page insight title"),
                                 text: f.returning
                                     ? String(localized: "Check in each evening on protein and portions, or log your meals: a scan is quickest. 4 days in a week give a score.",
                                              comment: "Eat page insight, for someone who has logged before")
                                     : String(localized: "Check in each evening on protein and portions, or log your meals: a scan is quickest. 4 days in a week give your first score.",
                                              comment: "Eat page insight"))
        case .scored:
            break
        }
        let allGood = f.proteinHits == f.proteinDays && f.calorieGood == f.calorieDays && f.waterGood == f.waterDays
        switch allGood && f.band == .good ? nil : f.weakest {
        case .protein:
            // Scored from check-ins with no plan: no grams to aim for.
            guard let plan = f.plan else {
                let week = f.proteinStreak >= 2
                    ? String(localized: "The last \(f.proteinStreak) days were short.", comment: "Eat page insight")
                    : String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days this week.", comment: "Eat page insight")
                return PillarInsight(symbol: "bolt.fill",
                                     title: String(localized: "Add protein to each meal", comment: "Eat page insight title"),
                                     text: week + " " + String(localized: "A protein source at each meal helps most: eggs, chicken breast, fish, tofu, Greek yogurt. Finish your plan for a daily target in grams.",
                                                               comment: "Eat page insight, no nutrition plan yet (Today's 'Finish your plan')"))
            }
            let target = grams(plan.protein)
            let title: String
            switch MealSlot.current(at: c.input.now) {
            case .breakfast?: title = String(localized: "Add protein to breakfast", comment: "Eat page insight title")
            case .lunch?: title = String(localized: "Add protein to lunch", comment: "Eat page insight title")
            case .dinner?: title = String(localized: "Add protein to dinner", comment: "Eat page insight title")
            default: title = String(localized: "Add protein to each meal", comment: "Eat page insight title")
            }
            var text = f.todayProtein.map {
                String(localized: "Today you've had \($0) g of protein; your plan is about \(target) g.",
                       comment: "Eat page insight: protein eaten today and the plan's")
            } ?? String(localized: "Your plan is about \(target) g of protein a day.", comment: "Eat page insight")
            if f.proteinStreak >= 2 {
                text += " " + (f.proteinShortG.map {
                    String(localized: "The last \(f.proteinStreak) days were each about \($0) g short.", comment: "Eat page insight")
                } ?? String(localized: "The last \(f.proteinStreak) days were short.", comment: "Eat page insight"))
            } else if f.proteinDays > 0 {
                text += " " + String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days this week.", comment: "Eat page insight")
            }
            let gap = f.todayProtein.map { target - $0 } ?? f.proteinShortG ?? target / 4
            text += " " + proteinFood(max(0, gap))
            return PillarInsight(symbol: "bolt.fill", title: title, text: text)
        case .calories:
            guard let plan = f.plan else {
                return PillarInsight(symbol: "flame.fill",
                                     title: String(localized: "Calories need your plan", comment: "Eat page insight title, no nutrition plan yet"),
                                     text: String(localized: "Your check-ins said eating was about right \(f.calorieGood) of \(f.calorieDays) days. Finish your plan for a daily calorie target, and logged meals count too.",
                                                  comment: "Eat page insight, no nutrition plan yet (Today's 'Finish your plan'): days the check-in said About right"))
            }
            let kcal = Int(plan.calories).formatted()
            var text = String(localized: "Your plan is about \(kcal) kcal a day, and a day within about 10% of it counts in full: \(f.calorieGood) of \(f.calorieDays) days were.",
                              comment: "Eat page insight: the plan's calories, then days about right")
            switch f.over {
            case true?: text += " " + String(localized: "Most days were over: a smaller dinner is the easy fix.", comment: "Eat page insight")
            case false?: text += " " + String(localized: "Most days were under: too little slows recovery and costs muscle.", comment: "Eat page insight")
            case nil: break
            }
            return PillarInsight(symbol: "flame.fill",
                                 title: String(localized: "Eat close to your plan", comment: "Eat page insight title"), text: text)
        case .water:
            return PillarInsight(symbol: "drop.fill",
                                 title: String(localized: "A few more glasses", comment: "Eat page insight title"),
                                 text: String(localized: "\(DailyStore.litres(f.todayWater)) of \(DailyStore.litres(f.waterTarget)) today, and the target was reached \(f.waterGood) of \(f.waterDays) days. A glass with each meal and one in the afternoon usually covers it.",
                                              comment: "Eat page insight: water today, its target, then days reached"))
        case nil:
            break
        }
        var text = ""
        if f.proteinDays > 0 {
            text = String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days this week.", comment: "Eat page insight")
        }
        if f.calorieDays > 0 {
            text += (text.isEmpty ? "" : " ") + String(localized: "Calories were about right \(f.calorieGood) of \(f.calorieDays) days.", comment: "Eat page insight")
        }
        text += (text.isEmpty ? "" : " ") + String(localized: "Keep logging, so the score keeps following what you eat.", comment: "Eat page insight")
        return PillarInsight(symbol: "fork.knife",
                             title: String(localized: "Eating is on plan", comment: "Eat page insight title"), text: text)
    }

    static func eatTips(_ f: EatFacts, _ c: PillarContext) -> [PillarTip] {
        let checkIn = PillarTip(id: "checkin", tone: .untracked,
                                lead: String(localized: "Check in tonight:", comment: "Eat tip, bold part"),
                                rest: String(localized: "two taps for protein and portions.", comment: "Eat tip, after the bold part"))
        let scan = PillarTip(id: "scan", tone: .untracked,
                             lead: String(localized: "Or scan a meal:", comment: "Eat tip, bold part"),
                             rest: String(localized: "it fills in calories and protein for you.", comment: "Eat tip, after the bold part"))
        switch f.status {
        case .off:
            return [PillarTip(id: "off", tone: .untracked,
                              lead: String(localized: "Eat is off:", comment: "Eat tip, bold part"),
                              rest: String(localized: "turn it on in Settings › Balance to get tips here.", comment: "Pillar tip. Settings › Balance names MUSQ's own screens")),
                    scan]
        case .notTracked, .needsMore:
            return [checkIn, scan]
        case .scored:
            break
        }
        var byPart: [BalanceScore.EatPart: PillarTip] = [:]
        if !f.kidney, f.proteinDays > 0, f.proteinHits < f.proteinDays {
            byPart[.protein] = PillarTip(id: "protein", tone: f.band == .good ? .warning : f.band,
                                         lead: String(localized: "One protein source each meal:", comment: "Eat tip, bold part"),
                                         rest: String(localized: "eggs, chicken breast, fish, tofu, Greek yogurt.", comment: "Eat tip, after the bold part"))
        }
        if !f.hidesCalories, f.calorieDays > 0 {
            if f.calorieGood * 2 >= f.calorieDays && f.weakest != .calories {
                byPart[.calories] = PillarTip(id: "calories", tone: .good,
                                              lead: String(localized: "Calories are on plan:", comment: "Eat tip, bold part"),
                                              rest: String(localized: "keep your portions.", comment: "Eat tip, after the bold part"))
            } else {
                let tone: PillarBand = f.band == .good ? .warning : f.band
                switch f.over {
                case true?:
                    byPart[.calories] = PillarTip(id: "calories", tone: tone,
                                                  lead: String(localized: "A smaller dinner:", comment: "Eat tip, bold part"),
                                                  rest: String(localized: "most days were over the plan.", comment: "Eat tip, after the bold part"))
                case false?:
                    byPart[.calories] = PillarTip(id: "calories", tone: tone,
                                                  lead: String(localized: "Don't skip meals:", comment: "Eat tip, bold part"),
                                                  rest: String(localized: "most days were under the plan.", comment: "Eat tip, after the bold part"))
                case nil:
                    byPart[.calories] = PillarTip(id: "calories", tone: tone,
                                                  lead: String(localized: "Log every meal for 3 days:", comment: "Eat tip, bold part"),
                                                  rest: String(localized: "a scan shows where the calories go.", comment: "Eat tip, after the bold part"))
                }
            }
        }
        if f.waterCounts {
            let left = f.waterTarget - f.todayWater
            if left > 0 {
                let glasses = max(1, Int((Double(left) / 250).rounded(.up)))
                let afternoon = BalanceScore.clock(17, 0, c.input)
                let lead = glasses == 1 ? String(localized: "1 more glass of water", comment: "Eat tip, bold part")
                    : String(localized: "\(glasses) more glasses of water", comment: "Eat tip, bold part")
                let hour = c.cal.component(.hour, from: c.input.now)
                if hour >= 20 {
                    // Not a litre before bed: tomorrow instead.
                    byPart[.water] = PillarTip(id: "water", tone: .warning,
                                               lead: String(localized: "Water tomorrow:", comment: "Eat tip, bold part"),
                                               rest: String(localized: "a glass with each meal and one in the afternoon.", comment: "Eat tip, after the bold part"))
                } else {
                    let rest = hour < 17
                        ? String(localized: "before \(afternoon) (\(left) ml to go).", comment: "Eat tip, after the bold part: a time of day, then the water left")
                        : String(localized: "this evening (\(left) ml to go).", comment: "Eat tip, after the bold part: the water left")
                    byPart[.water] = PillarTip(id: "water", tone: .warning, lead: lead, rest: rest)
                }
            } else {
                byPart[.water] = PillarTip(id: "water", tone: .good,
                                           lead: String(localized: "Water done for today:", comment: "Eat tip, bold part"),
                                           rest: String(localized: "keep the same glasses tomorrow.", comment: "Eat tip, after the bold part"))
            }
        }
        // Weakest part first, then the rest in the score's order.
        let order = f.parts + [BalanceScore.EatPart.protein, .calories, .water].filter { !f.parts.contains($0) }
        var tips = order.compactMap { byPart[$0] }
        if tips.count < 2 { tips.append(checkIn) }
        return Array(tips.prefix(3))
    }

    static func eatQuestion(_ f: EatFacts, _ c: PillarContext, word: String) -> String {
        var lines: [String] = []
        switch f.status {
        case .scored:
            if let score = f.score {
                lines.append(String(localized: "My MUSQ Eat score for the last 7 days: \(score)/100 (\(word)).",
                                    comment: "AI question line, Eat page: the score and its word"))
            }
        case .needsMore(let have, let need):
            lines.append(String(localized: "My MUSQ Eat log for the last 7 days: \(have) of the \(need) days it needs to score.",
                                comment: "AI question line, Eat page"))
        case .notTracked, .off:
            lines.append(String(localized: "I want to eat better for my training.", comment: "AI question line, Eat page, no score"))
        }
        if let goal = c.goal { lines.append(String(localized: "Goal: \(goal.title).", comment: "AI question line")) }
        if let plan = f.plan {
            var plans: [String] = []
            if !f.hidesCalories { plans.append(String(localized: "\(Int(plan.calories).formatted()) kcal", comment: "AI question, Eat page: the plan's calories")) }
            if !f.kidney { plans.append(String(localized: "\(grams(plan.protein)) g protein", comment: "AI question, Eat page: the plan's protein")) }
            if f.waterCounts { plans.append(String(localized: "\(DailyStore.litres(f.waterTarget)) water", comment: "AI question, Eat page: the water target")) }
            if !plans.isEmpty {
                lines.append(String(localized: "My plan a day: \(plans.joined(separator: ", ")).", comment: "AI question line, Eat page"))
            }
        }
        var week: [String] = []
        if f.proteinDays > 0 { week.append(String(localized: "protein hit \(f.proteinHits) of \(f.proteinDays) days", comment: "AI question, Eat page")) }
        if f.calorieDays > 0 { week.append(String(localized: "calories about right \(f.calorieGood) of \(f.calorieDays) days", comment: "AI question, Eat page")) }
        if f.waterDays > 0 { week.append(String(localized: "water target \(f.waterGood) of \(f.waterDays) days", comment: "AI question, Eat page")) }
        if !week.isEmpty { lines.append(String(localized: "This week: \(week.joined(separator: "; ")).", comment: "AI question line, Eat page")) }
        var today: [String] = []
        if !f.todayMeals.isEmpty && !f.hidesCalories { today.append(String(localized: "\(f.todayKcal.formatted()) kcal", comment: "AI question, Eat page: eaten today")) }
        if let protein = f.todayProtein, !f.kidney { today.append(String(localized: "\(protein) g protein", comment: "AI question, Eat page: eaten today")) }
        if f.waterCounts && f.todayWater > 0 { today.append(String(localized: "\(DailyStore.litres(f.todayWater)) water", comment: "AI question, Eat page: drunk today")) }
        if !today.isEmpty { lines.append(String(localized: "Today so far: \(today.joined(separator: ", ")).", comment: "AI question line, Eat page")) }
        lines.append(String(localized: "What should I change first, and what could I eat today to fix it?",
                            comment: "AI question, Eat page: the question itself"))
        return String(lines.joined(separator: "\n").prefix(1_900))
    }

    static func eatTimeline(_ f: EatFacts, _ c: PillarContext) -> [PillarEvent] {
        var events: [PillarEvent] = f.todayMeals.map { meal -> PillarEvent in
            let name = meal.title.trimmingCharacters(in: .whitespaces)
            var detail = [c.clock(meal.date)]
            if !f.hidesCalories { detail.append(String(localized: "\(meal.kcal.formatted()) kcal", comment: "Eat timeline: a meal's calories")) }
            if !f.kidney, meal.carriesMacros || meal.proteinG > 0 {
                detail.append(String(localized: "\(meal.proteinG) g protein", comment: "Eat timeline: a meal's protein"))
            }
            return PillarEvent(id: "meal-\(meal.id)", symbol: "fork.knife",
                               title: name.isEmpty ? meal.mealSlot.title : "\(meal.mealSlot.title) · \(name)",
                               detail: detail.joined(separator: " · "), date: meal.date)
        }
        if let glass = c.input.daily.entries(on: c.today).last {
            events.append(PillarEvent(id: "water-\(glass.id)", symbol: "drop.fill",
                                      title: String(localized: "Water · \(glass.ml) ml", comment: "Eat timeline: the day's last glass of water"),
                                      detail: "\(c.clock(glass.date)) · \(litresNumber(f.todayWater)) / \(DailyStore.litres(f.waterTarget))",
                                      date: glass.date))
        }
        if let check = f.todayCheck {
            var answers: [String] = []
            if let protein = check.protein {
                answers.append(String(localized: "Protein: \(EatCheckInSheet.title(protein))", comment: "Eat timeline: the evening check-in's protein answer"))
            }
            if let plan = check.plan {
                answers.append(String(localized: "Plan: \(EatCheckInSheet.title(plan))", comment: "Eat timeline: the evening check-in's answer on eating against the plan"))
            }
            let evening = c.cal.date(bySettingHour: 21, minute: 0, second: 0, of: c.today) ?? c.today
            events.append(PillarEvent(id: "checkin-\(check.id)", symbol: "checklist",
                                      title: String(localized: "Evening check-in", comment: "Eat timeline"),
                                      detail: answers.joined(separator: " · "), date: max(evening, events.map(\.date).max() ?? evening)))
        }
        return events.sorted { $0.date < $1.date }
    }

    static func eatTodayLine(_ f: EatFacts, _ c: PillarContext) -> String {
        switch f.weakest {
        case .protein:
            if f.proteinStreak >= 2 {
                return String(localized: "Protein short \(f.proteinStreak) days in a row: add some to your next meal.",
                              comment: "Today, Overview card, after the bold part")
            }
            guard let plan = f.plan else {
                return String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days: a protein source at each meal helps most.",
                              comment: "Today, Overview card, after the bold part; no nutrition plan yet")
            }
            return String(localized: "Protein hit \(f.proteinHits) of \(f.proteinDays) days: aim for \(grams(plan.protein)) g today.",
                          comment: "Today, Overview card, after the bold part")
        case .calories:
            guard let plan = f.plan else {
                return String(localized: "Calories off \(f.calorieDays - f.calorieGood) of \(f.calorieDays) days: finish your plan for a daily target.",
                              comment: "Today, Overview card, after the bold part; no nutrition plan yet (Today's 'Finish your plan')")
            }
            return String(localized: "Calories off \(f.calorieDays - f.calorieGood) of \(f.calorieDays) days: aim for about \(Int(plan.calories).formatted()) kcal.",
                          comment: "Today, Overview card, after the bold part")
        case .water:
            let left = max(0, f.waterTarget - f.todayWater)
            return left > 0
                ? String(localized: "\(left) ml of water to go today.", comment: "Today, Overview card, after the bold part")
                : String(localized: "Water is done today: keep it up.", comment: "Today, Overview card, after the bold part")
        case nil:
            return String(localized: "Check in this evening.")
        }
    }
}

// MARK: - Sleep page

private extension PillarPages {

    static func sleepPage(_ f: SleepFacts, _ c: PillarContext) -> PillarPage {
        let bandWord = PillarPages.word(.sleep, band: f.band)
        return PillarPage(pillar: .sleep, score: f.score, status: f.status, band: f.band,
                          word: PillarPages.ringWord(c.balance.sleep, paused: c.balance.paused),
                          coach: sleepCoach(f, c).joined(separator: "\n"), meta: sleepMeta(f, c), stats: sleepStats(f),
                          insight: sleepInsight(f, c), tipsLabel: f.band.rangeLabel, tips: sleepTips(f, c),
                          askQuestion: sleepQuestion(f, c, word: bandWord, includeSleep: false), timeline: sleepTimeline(f, c),
                          askQuestionWithSleep: f.nights.isEmpty && f.lastNight == nil ? nil
                              : sleepQuestion(f, c, word: bandWord, includeSleep: true))
    }

    static func length(_ minutes: Int) -> String { HealthFormat.sleep(minutes: max(0, minutes)) }

    static func bedtimeText(_ f: SleepFacts, _ c: PillarContext) -> String {
        BalanceScore.clock(f.bedtime.hour, f.bedtime.minute, c.input)
    }

    static func wakeText(_ f: SleepFacts, _ c: PillarContext) -> String? {
        f.wake.map { BalanceScore.clock($0 / 60, $0 % 60, c.input) }
    }

    static func usualBedText(_ f: SleepFacts, _ c: PillarContext) -> String? {
        f.usualBed.map { BalanceScore.clock($0 / 60, $0 % 60, c.input) }
    }

    static func sleepCoach(_ f: SleepFacts, _ c: PillarContext) -> [String] {
        switch f.status {
        case .off:
            return [String(localized: "Sleep isn't scored.", comment: "Sleep page coach line, first sentence"),
                    String(localized: "You turned it off in Settings › Balance.", comment: "Pillar page coach line. Settings › Balance names MUSQ's own screens")]
        case .notTracked:
            // "Yet" only for someone new (no night before these 7).
            return [f.returning
                        ? String(localized: "No sleep data in the last 7 days.", comment: "Sleep page coach line, first sentence: a returning user")
                        : String(localized: "No sleep data yet.", comment: "Sleep page coach line, first sentence"),
                    f.healthAvailable && !f.healthConnected
                        ? String(localized: "Connect Apple Health, or log a night.", comment: "Sleep page coach line, second sentence")
                        : String(localized: "Log last night from Today.", comment: "Sleep page coach line, second sentence")]
        case .needsMore(let have, let need):
            let left = need - have
            return [String(localized: "\(have) of \(need) nights so far.", comment: "Sleep page coach line: nights of the 4 the score needs"),
                    left == 1 ? String(localized: "1 more night shows your score.", comment: "Sleep page coach line, second sentence")
                              : String(localized: "\(left) more nights show your score.", comment: "Sleep page coach line, second sentence")]
        case .scored:
            break
        }
        let bed = bedtimeText(f, c)
        let average = f.average.map { length($0) } ?? ""
        let spread = Int((f.spread ?? 0).rounded())
        switch f.band {
        case .low where f.shortStreak >= 2:
            return [String(localized: "You slept short \(f.shortStreak) nights in a row.", comment: "Sleep page coach line, first sentence"),
                    String(localized: "Go easy in training today.", comment: "Sleep page coach line, second sentence")]
        case .good:
            let overall = String(localized: "A good week overall.", comment: "Sleep page coach line, first sentence")
            if f.shortStreak >= 2 {
                return [overall, String(localized: "The last \(f.shortStreak) nights were short: lights out by \(bed).",
                                        comment: "Sleep page coach line: short nights in a row, then the suggested bedtime")]
            }
            if let last = f.lastNight, last.minutes < f.full - 75 {
                return [overall, String(localized: "Last night was short: lights out by \(bed).",
                                        comment: "Sleep page coach line: the suggested bedtime")]
            }
            if f.weak == .regularity, (f.regularity ?? 1) < 1 {
                return [String(localized: "Long enough sleep.", comment: "Sleep page coach line, first sentence"),
                        String(localized: "Your bedtime moves about \(spread) min.", comment: "Sleep page coach line: the spread of sleep midpoints")]
            }
            if (f.average ?? 0) < f.full {
                return [String(localized: "\(average) a night this week.", comment: "Sleep page coach line: the average night, 6 h 26"),
                        String(localized: "A little earlier tonight: lights out by \(bed).", comment: "Sleep page coach line: the suggested bedtime")]
            }
            let second: String
            if f.reminderOn {
                second = String(localized: "Keep your wind-down reminder.", comment: "Sleep page coach line, second sentence")
            } else if let usual = usualBedText(f, c) {
                second = String(localized: "Keep your \(usual) bedtime.", comment: "Sleep page coach line: when the user usually falls asleep")
            } else {
                second = String(localized: "Keep the same routine.", comment: "Sleep page coach line, second sentence")
            }
            return [String(localized: "Well rested this week.", comment: "Sleep page coach line, first sentence"), second]
        default:
            if f.weak == .regularity {
                return [String(localized: "Your bedtime moves about \(spread) min.", comment: "Sleep page coach line: the spread of sleep midpoints"),
                        String(localized: "The same time each night helps most.", comment: "Sleep page coach line, second sentence")]
            }
            return [String(localized: "\(average) a night this week.", comment: "Sleep page coach line: the average night, 6 h 26"),
                    String(localized: "Lights out by \(bed) tonight.", comment: "Sleep page coach line: the suggested bedtime")]
        }
    }

    /// The window and when Apple Health was read, or what the score weighs,
    /// whatever the status (the coach line above says how many nights are
    /// in); off says where to turn it on.
    static func sleepMeta(_ f: SleepFacts, _ c: PillarContext) -> String {
        let nights = String(localized: "Last 7 nights", comment: "Sleep page meta line: the score's window")
        if f.status == .off {
            return String(localized: "Not scored · Settings › Balance", comment: "Pillar page meta line. Settings › Balance names MUSQ's own screens")
        }
        if f.fromHealth, let refreshed = c.refreshed {
            return "\(nights) · " + String(localized: "updated \(c.clock(refreshed))", comment: "Sleep page meta line: when Apple Health was last read")
        }
        // Regularity counts from 5 Apple Health nights: once scored, when
        // the week has them; before, when Apple Health is connected.
        if f.status == .scored ? f.spread != nil : f.healthConnected {
            return "\(nights) · " + String(localized: "length 80%", comment: "Sleep page meta line: what the score weighs")
                + " · " + String(localized: "regularity 20%", comment: "Sleep page meta line: what the score weighs")
        }
        return "\(nights) · " + String(localized: "length 100%", comment: "Sleep page meta line: what the score weighs")
    }

    static func lengthTone(_ minutes: Int, _ f: SleepFacts) -> PillarBand {
        minutes >= f.full ? .good : minutes >= f.full - 75 ? .warning : .low
    }

    static func sleepStats(_ f: SleepFacts) -> [PillarStat] {
        let goal = String(localized: "goal \(length(f.goal))", comment: "Sleep page card note: the sleep goal, 8 h")
        let last: PillarStat
        if let night = f.lastNight {
            let tone = lengthTone(night.minutes, f)
            let value: String
            if case .estimate(let band) = night.source { value = SleepEstimateSheet.title(band) } else { value = length(night.minutes) }
            let status: String
            var trend = PillarStat.Trend.steady
            var spoken: String?
            // A change in minutes only between two nights known to the
            // minute; an estimate's band says how it stands instead.
            if let before = f.nightBefore, night.isExact, before.isExact {
                let change = night.minutes - before.minutes
                if abs(change) < 10 {
                    status = String(localized: "same", comment: "Sleep page card status: last night about the same as the night before")
                } else {
                    status = length(abs(change))
                    trend = change < 0 ? .down : .up
                    spoken = change < 0
                        ? String(localized: "\(length(abs(change))) less than the night before", comment: "Sleep page card, VoiceOver: 58 min less than the night before")
                        : String(localized: "\(length(abs(change))) more than the night before", comment: "Sleep page card, VoiceOver: 24 min more than the night before")
                }
            } else {
                switch tone {
                case .good: status = String(localized: "enough", comment: "Sleep page card status: last night long enough")
                case .warning: status = String(localized: "a bit short", comment: "Sleep page card status")
                default: status = String(localized: "short", comment: "Sleep page card status")
                }
            }
            last = PillarStat(id: "lastNight", symbol: "bed.double.fill",
                              label: String(localized: "Last night", comment: "Sleep page card label"),
                              value: value, unit: nil, note: goal, tone: tone, status: status, trend: trend,
                              spokenStatus: spoken)
        } else {
            last = PillarStat(id: "lastNight", symbol: "bed.double.fill",
                              label: String(localized: "Last night", comment: "Sleep page card label"),
                              value: "—", unit: nil, note: goal, tone: .untracked,
                              status: String(localized: "not logged", comment: "Pillar page card status: nothing logged"), trend: .steady)
        }
        let note = String(localized: "bedtime spread", comment: "Sleep page card note: how much the middle of sleep moves")
        let regular: PillarStat
        if let spread = f.spread {
            let minutes = Int(spread.rounded())
            let tone: PillarBand = spread <= 30 ? .good : spread <= 60 ? .warning : .low
            regular = PillarStat(id: "regularity", symbol: "clock.fill",
                                 label: String(localized: "Regularity", comment: "Sleep page card label: how regular bedtimes are"),
                                 value: "±\(minutes)", unit: String(localized: "min", comment: "Sleep page card unit: minutes"),
                                 note: note, tone: tone,
                                 status: tone == .good ? String(localized: "steady", comment: "Sleep page card status: bedtimes within 30 min")
                                     : tone == .warning ? String(localized: "uneven", comment: "Sleep page card status: bedtimes move 30-60 min")
                                     : String(localized: "irregular", comment: "Sleep page card status: bedtimes move over an hour"),
                                 trend: .steady)
        } else {
            regular = PillarStat(id: "regularity", symbol: "clock.fill",
                                 label: String(localized: "Regularity", comment: "Sleep page card label: how regular bedtimes are"),
                                 value: "—", unit: nil, note: note, tone: .untracked,
                                 status: f.healthConnected ? String(localized: "needs 5 nights", comment: "Sleep page card status: Apple Health nights needed")
                                     : String(localized: "needs Apple Health", comment: "Sleep page card status"),
                                 trend: .steady)
        }
        return [last, regular]
    }

    static func sleepInsight(_ f: SleepFacts, _ c: PillarContext) -> PillarInsight? {
        switch f.status {
        case .off:
            return nil
        case .notTracked, .needsMore:
            let first = f.healthConnected
                ? String(localized: "Apple Health reads your Watch or iPhone sleep each morning.", comment: "Sleep page insight")
                : String(localized: "Connect Apple Health to read your Watch or iPhone sleep, or log each night from Today.", comment: "Sleep page insight")
            return PillarInsight(symbol: "moon.fill",
                                 title: String(localized: "Track a few nights", comment: "Sleep page insight title"),
                                 text: first + " " + (f.returning
                                     ? String(localized: "4 nights in a week give a score.", comment: "Sleep page insight, for someone who has tracked nights before")
                                     : String(localized: "4 nights in a week give your first score.", comment: "Sleep page insight")))
        case .scored:
            break
        }
        let bed = bedtimeText(f, c)
        let goal = length(max(f.goal, 420))
        if f.weak == .regularity, let spread = f.spread {
            return PillarInsight(symbol: "clock.fill",
                                 title: String(localized: "A steadier bedtime", comment: "Sleep page insight title"),
                                 text: String(localized: "The middle of your sleep moves about \(Int(spread.rounded())) min from night to night; within 30 min, weekends too, is steady. Lights out near \(bed) every night is the easiest fix.",
                                              comment: "Sleep page insight: the spread of sleep midpoints, then the suggested bedtime"))
        }
        var text: String
        if let night = f.lastNight, case .estimate(let band) = night.source {
            // "Slept about…": the band, never a length to the minute.
            text = String(localized: "Last night (your estimate): \(SleepEstimateSheet.title(band)).",
                          comment: "Sleep page insight: last night from the user's own 'Slept about…' answer, a band such as 6–7 h or Under 6 h")
        } else if let night = f.lastNight {
            if let before = f.nightBefore, before.isExact, abs(night.minutes - before.minutes) >= 10 {
                let change = length(abs(night.minutes - before.minutes))
                text = night.minutes < before.minutes
                    ? String(localized: "Last night you slept \(length(night.minutes)), \(change) less than the night before.", comment: "Sleep page insight")
                    : String(localized: "Last night you slept \(length(night.minutes)), \(change) more than the night before.", comment: "Sleep page insight")
            } else {
                text = String(localized: "Last night you slept \(length(night.minutes)).", comment: "Sleep page insight")
            }
        } else {
            let average = f.average.map { length($0) } ?? ""
            text = String(localized: "You slept \(average) a night this week.", comment: "Sleep page insight: the average night")
        }
        if f.band == .good {
            text += " " + String(localized: "\(f.reached) of \(f.nights.count) nights reached \(length(f.full)) or more.", comment: "Sleep page insight")
        }
        if let wake = wakeText(f, c) {
            text += " " + String(localized: "You usually wake at \(wake), so lights out by \(bed) gets you \(goal).",
                                 comment: "Sleep page insight: the usual wake time, the suggested bedtime and the sleep goal")
        } else {
            text += " " + String(localized: "Lights out by \(bed) gets you \(goal).", comment: "Sleep page insight: the suggested bedtime and the sleep goal")
        }
        if f.cutting, (f.average ?? 999) < 390 {
            // Nedeltcheva 2010 (and Lamon 2021): short sleep in a deficit
            // shifts the loss from fat to lean mass. The source stays here,
            // not in the copy (owner 2026-11-03: no research notes in what
            // the user reads).
            text += " " + String(localized: "In a cut, short sleep shifts the loss from fat to muscle.",
                                 comment: "Sleep page insight: why short sleep matters while losing fat")
        }
        let title = f.band == .low ? String(localized: "Sleep is the key right now", comment: "Sleep page insight title, low score")
            : f.enough ? String(localized: "Your sleep is working", comment: "Sleep page insight title, nights long enough")
            : String(localized: "A little more sleep", comment: "Sleep page insight title, nights a bit short")
        return PillarInsight(symbol: "moon.fill", title: title, text: text)
    }

    static func sleepTips(_ f: SleepFacts, _ c: PillarContext) -> [PillarTip] {
        switch f.status {
        case .off:
            return [PillarTip(id: "off", tone: .untracked,
                              lead: String(localized: "Sleep is off:", comment: "Sleep tip, bold part"),
                              rest: String(localized: "turn it on in Settings › Balance to get tips here.", comment: "Pillar tip. Settings › Balance names MUSQ's own screens")),
                    PillarTip(id: "log", tone: .untracked,
                              lead: String(localized: "You can still log nights", comment: "Sleep tip, bold part"),
                              rest: String(localized: "from Today's sleep button.", comment: "Sleep tip, after the bold part"))]
        case .notTracked, .needsMore:
            let health = f.healthAvailable && !f.healthConnected
                ? PillarTip(id: "health", tone: .untracked,
                            lead: String(localized: "Connect Apple Health", comment: "Sleep tip, bold part"),
                            rest: String(localized: "to read your Watch or iPhone sleep.", comment: "Sleep tip, after the bold part"))
                : PillarTip(id: "health", tone: .untracked,
                            lead: String(localized: "Wear your Watch to bed", comment: "Sleep tip, bold part"),
                            rest: String(localized: "so Apple Health records the night.", comment: "Sleep tip, after the bold part"))
            return [health, PillarTip(id: "log", tone: .untracked,
                                      lead: String(localized: "Or log each night", comment: "Sleep tip, bold part"),
                                      rest: String(localized: "from Today's sleep button in the morning.", comment: "Sleep tip, after the bold part"))]
        case .scored:
            break
        }
        let bed = bedtimeText(f, c)
        let lightsOut: PillarTip = {
            let lead = String(localized: "Lights out by \(bed)", comment: "Sleep tip, bold part: the suggested bedtime")
            let rest = wakeText(f, c).map {
                String(localized: "tonight: you usually wake at \($0).", comment: "Sleep tip, after the bold part: the usual wake time")
            } ?? String(localized: "tonight for \(length(max(f.goal, 420))) of sleep.", comment: "Sleep tip, after the bold part: the sleep goal")
            return PillarTip(id: "bedtime", tone: f.band == .low ? .low : .warning, lead: lead, rest: rest)
        }()
        let steady: PillarTip = {
            if let spread = f.spread, spread <= 30 {
                return PillarTip(id: "regular", tone: .good,
                                 lead: String(localized: "Steady bedtimes:", comment: "Sleep tip, bold part"),
                                 rest: String(localized: "the middle of your sleep moves only \(Int(spread.rounded())) min.", comment: "Sleep tip, after the bold part"))
            }
            return PillarTip(id: "regular", tone: .warning,
                             lead: String(localized: "Same bedtime every night:", comment: "Sleep tip, bold part"),
                             rest: String(localized: "within 30 min, weekends too.", comment: "Sleep tip, after the bold part"))
        }()
        // Caffeine's half-life is about 5 hours: none in the 7 or 8 before bed.
        let cutoffMinutes = ((f.bedtime.hour * 60 + f.bedtime.minute - 450) % 1_440 + 1_440) % 1_440 / 60 * 60
        let coffee = PillarTip(id: "coffee", tone: .warning,
                               lead: String(localized: "No coffee after \(BalanceScore.clock(cutoffMinutes / 60, 0, c.input))",
                                            comment: "Sleep tip, bold part: a time of day"),
                               rest: String(localized: "and screens off 30 min before bed.", comment: "Sleep tip, after the bold part"))
        switch f.band {
        case .low:
            let easy = PillarTip(id: "training", tone: .warning,
                                 lead: String(localized: "Go easy in training today:", comment: "Sleep tip, bold part"),
                                 rest: String(localized: "1 or 2 fewer sets, longer rests between sets.", comment: "Sleep tip, after the bold part"))
            return f.weak == .regularity ? [steady, lightsOut, easy] : [lightsOut, easy, coffee]
        case .warning:
            return f.weak == .regularity ? [steady, lightsOut, coffee] : [lightsOut, steady, coffee]
        default:
            var tips: [PillarTip] = []
            if f.enough {
                let lead = usualBedText(f, c).map {
                    String(localized: "Keep your \($0) bedtime:", comment: "Sleep tip, bold part: when the user usually falls asleep")
                } ?? String(localized: "Keep the same routine:", comment: "Sleep tip, bold part")
                tips.append(PillarTip(id: "bedtime", tone: .good, lead: lead,
                                      rest: String(localized: "it's working.", comment: "Sleep tip, after the bold part")))
            } else {
                tips.append(lightsOut)
            }
            tips.append(steady)
            if !f.reminderOn {
                tips.append(PillarTip(id: "reminder", tone: .good,
                                      lead: String(localized: "A wind-down reminder", comment: "Sleep tip, bold part"),
                                      rest: String(localized: "keeps the habit easy.", comment: "Sleep tip, after the bold part")))
            } else if !f.enough {
                tips.append(coffee)
            }
            return tips
        }
    }

    /// The Sleep page's question. Without `includeSleep` no sleep number
    /// goes in (not the score either: it could be worked back to them).
    static func sleepQuestion(_ f: SleepFacts, _ c: PillarContext, word: String, includeSleep: Bool) -> String {
        var lines: [String] = []
        if includeSleep {
            if let score = f.score {
                lines.append(String(localized: "My MUSQ Sleep score for the last 7 nights: \(score)/100 (\(word)).",
                                    comment: "AI question line, Sleep page: the score and its word"))
            }
            if let average = f.average {
                var line = String(localized: "Average \(length(average)) a night; \(f.reached) of \(f.nights.count) nights \(length(f.full))+.",
                                  comment: "AI question line, Sleep page")
                if let spread = f.spread {
                    line += " " + String(localized: "Bedtime spread \(Int(spread.rounded())) min.", comment: "AI question line, Sleep page")
                }
                lines.append(line)
            }
            if let night = f.lastNight {
                switch night.source {
                case .health(let health):
                    lines.append(String(localized: "Last night \(length(night.minutes)) (\(c.clock(health.start))–\(c.clock(health.end))).",
                                        comment: "AI question line, Sleep page: last night's sleep, then when it began and ended"))
                case .estimate(let band):
                    lines.append(String(localized: "Last night (my estimate): \(SleepEstimateSheet.title(band)).",
                                        comment: "AI question line, Sleep page: the user's own 'Slept about…' answer, a band such as 6–7 h"))
                case .log:
                    lines.append(String(localized: "Last night about \(length(night.minutes)).", comment: "AI question line, Sleep page"))
                }
            }
        } else {
            lines.append(String(localized: "I want to sleep better to support my training.", comment: "AI question line, Sleep page without sleep numbers"))
        }
        var goals: [String] = []
        if let goal = c.goal { goals.append(String(localized: "Goal: \(goal.title).", comment: "AI question line")) }
        goals.append(String(localized: "Sleep goal: \(length(f.goal)).", comment: "AI question line, Sleep page"))
        lines.append(goals.joined(separator: " "))
        if !includeSleep { lines.append(String(localized: "Sleep numbers: not shared.", comment: "AI question line, Sleep page")) }
        lines.append(String(localized: "What should I change first to sleep longer and keep a steadier bedtime?",
                            comment: "AI question, Sleep page: the question itself"))
        return String(lines.joined(separator: "\n").prefix(1_900))
    }

    /// "Last night", "Night of 26 Nov" (the evening the night began).
    static func nightLabel(_ day: Date, _ c: PillarContext) -> String {
        if c.cal.isDate(day, inSameDayAs: c.today) { return String(localized: "Last night", comment: "Sleep timeline") }
        let evening = c.cal.date(byAdding: .day, value: -1, to: day) ?? day
        return String(localized: "Night of \(evening.formatted(.dateTime.day().month(.abbreviated)))",
                      comment: "Sleep timeline: the night that began that evening, Night of 26 Nov")
    }

    static func sleepTimeline(_ f: SleepFacts, _ c: PillarContext) -> [PillarEvent] {
        let input = c.input, daily = input.daily
        var events: [PillarEvent] = []
        let byDay = Dictionary(input.nights.map { ($0.day, $0) }, uniquingKeysWith: { _, last in last })
        var staged: AppleHealth.SleepNight?
        for offset in 0..<7 where events.count < 3 {
            guard let day = c.cal.date(byAdding: .day, value: -offset, to: c.today) else { continue }
            let morning = c.cal.date(bySettingHour: 7, minute: 0, second: 0, of: day) ?? day
            if let night = byDay[day] {
                events.append(PillarEvent(id: "night-\(Int(day.timeIntervalSince1970))", symbol: "bed.double.fill",
                                          title: String(localized: "Main sleep", comment: "Sleep timeline: a night from Apple Health"),
                                          detail: "\(nightLabel(day, c)) · \(c.clock(night.start)) → \(c.clock(night.end)) · \(length(night.asleepMinutes))",
                                          date: night.end))
                if staged == nil, night.hasStages { staged = night }
            } else if let log = daily.sleepLog(on: day) {
                events.append(PillarEvent(id: "log-\(Int(day.timeIntervalSince1970))", symbol: "bed.double.fill",
                                          title: String(localized: "Logged by hand", comment: "Sleep timeline: a night the user logged"),
                                          detail: "\(nightLabel(day, c)) · \(length(log.minutes))", date: morning))
            } else if input.settings.estimatesSleep, let estimate = daily.sleepEstimate(on: day) {
                events.append(PillarEvent(id: "estimate-\(Int(day.timeIntervalSince1970))", symbol: "bed.double.fill",
                                          title: String(localized: "Your estimate", comment: "Sleep timeline: a 'Slept about…' night"),
                                          detail: "\(nightLabel(day, c)) · \(SleepEstimateSheet.title(estimate.band))", date: morning))
            }
        }
        if let night = staged {
            events.append(PillarEvent(id: "stages-\(Int(night.day.timeIntervalSince1970))", symbol: "moon.fill",
                                      title: String(localized: "Stages · \(nightLabel(night.day, c))", comment: "Sleep timeline: a night's sleep stages"),
                                      detail: String(localized: "Deep \(length(night.deepMinutes)) · Core \(length(night.coreMinutes)) · REM \(length(night.remMinutes))",
                                                     comment: "Sleep timeline: minutes of each sleep stage (Apple Health's names)"),
                                      date: night.end.addingTimeInterval(-1)))
        }
        return events.sorted { $0.date > $1.date }
    }

    static func sleepTodayLine(_ f: SleepFacts, _ c: PillarContext) -> String {
        let bed = bedtimeText(f, c)
        if f.shortStreak >= 2 {
            return String(localized: "\(f.shortStreak) short nights in a row: go easy today, lights out by \(bed).",
                          comment: "Today, Overview card, after the bold part")
        }
        if f.weak == .regularity, let spread = f.spread {
            return String(localized: "Your bedtime moves about \(Int(spread.rounded())) min: aim for the same time tonight.",
                          comment: "Today, Overview card, after the bold part")
        }
        let average = f.average.map { length($0) } ?? ""
        return String(localized: "\(average) a night this week: lights out by \(bed) tonight.",
                      comment: "Today, Overview card, after the bold part: the average night, then the suggested bedtime")
    }

    /// An invitation to a pillar not scored yet: Sleep, then Eat, then
    /// Train, as Balance's action invites them.
    static func invitation(_ balance: Balance, input: BalanceInputs) -> PillarCoachLine? {
        let sleep = balance.sleep, eat = balance.eat
        if input.settings.scoresSleep {
            switch sleep.status {
            case .notTracked:
                return PillarCoachLine(pillar: .sleep,
                                       lead: String(localized: "Add sleep.", comment: "Today, Overview card: Sleep isn't tracked yet"),
                                       rest: input.healthAvailable && !input.healthConnected
                                           ? String(localized: "Connect Apple Health to see all three.", comment: "Today, Overview card")
                                           : String(localized: "Log last night to see all three.", comment: "Today, Overview card"))
            case .needsMore(let have, let need):
                return PillarCoachLine(pillar: .sleep,
                                       lead: String(localized: "Sleep: \(have) of \(need) nights.", comment: "Today, Overview card: nights logged of the 4 needed"),
                                       rest: String(localized: "Log each night to see your score.", comment: "Today, Overview card"))
            default: break
            }
        }
        if BalanceScore.eatScorable(input) {
            switch eat.status {
            case .notTracked:
                return PillarCoachLine(pillar: .eat,
                                       lead: String(localized: "Add eating.", comment: "Today, Overview card: Eat isn't tracked yet"),
                                       rest: String(localized: "Check in tonight: two taps.", comment: "Eat page coach line, second sentence"))
            case .needsMore(let have, let need):
                return PillarCoachLine(pillar: .eat,
                                       lead: String(localized: "Eat: \(have) of \(need) days.", comment: "Today, Overview card: days logged of the 4 needed"),
                                       rest: String(localized: "Check in tonight to see your score.", comment: "Today, Overview card"))
            default: break
            }
        }
        if !input.sessions.contains(where: \.hasCompletedSets) {
            return PillarCoachLine(pillar: .train,
                                   lead: String(localized: "Add training.", comment: "Today, Overview card: no workout logged yet"),
                                   rest: String(localized: "Log your first workout.", comment: "Today, Overview card"))
        }
        return nil
    }
}

// MARK: - Charts

/// The days a chart shows, and the ones its numbers need.
private struct PillarSpan {
    /// The last day shown (today at the latest).
    let end: Date
    /// Shown, oldest first: the range, from the first day with data, at
    /// least a week.
    let shown: [Date]
    /// The 90 days ending on `end`, for "your range".
    let stats: [Date]
    /// From 6 days before the first of either, so every day has its 7.
    let all: [Date]

    init(_ input: BalanceInputs, range: PillarRange, endingAt: Date, earliest: Date?) {
        let cal = input.calendar
        let today = cal.startOfDay(for: input.now)
        let end = min(cal.startOfDay(for: endingAt), today)
        self.end = end
        func back(_ days: Int, _ from: Date) -> Date {
            cal.startOfDay(for: cal.date(byAdding: .day, value: -days, to: from) ?? from)
        }
        let rangeStart = back(range.rawValue - 1, end)
        let start = min(max(rangeStart, earliest ?? end), back(6, end))
        shown = Self.days(from: start, through: end, cal)
        let statsStart = back(PillarRange.quarter.rawValue - 1, end)
        stats = Self.days(from: statsStart, through: end, cal)
        all = Self.days(from: back(6, min(start, statsStart)), through: end, cal)
    }

    static func days(from start: Date, through end: Date, _ cal: Calendar) -> [Date] {
        var days: [Date] = []
        var day = cal.startOfDay(for: start)
        while day <= end, days.count < 800 {
            days.append(day)
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = cal.startOfDay(for: next)
        }
        return days
    }

    /// Days in a paused week, among `all` (none without paused weeks).
    func pausedDays(_ input: BalanceInputs) -> Set<Date> {
        guard !input.daily.pausedWeeks.isEmpty else { return [] }
        return Set(all.filter { input.daily.isPaused(week: $0) })
    }

    /// The 7 days ending at `all[index]`, and which of them a past window
    /// leaves out, as `BalanceScore.current` does for its own: none when
    /// the window shows as paused as a whole (`paused`).
    func window(_ index: Int, paused days: Set<Date>) -> (days: ArraySlice<Date>, paused: Bool, left: Set<Date>) {
        let window = all[(index - 6)...index]
        let inWindow = Set(window.filter { days.contains($0) })
        let paused = days.contains(all[index]) || window.count - inWindow.count < 4
        return (window, paused, paused ? [] : inWindow)
    }
}

/// Workouts by day, grouped once.
private struct TrainDays {
    struct Day {
        var sets = 0
        var volume = 0.0
        var minutes: Int?
    }

    /// Effective sets by the day each set was done (its time, else the
    /// session's day), as `MuscleActivityCalculator.effectiveSets` counts.
    var sets: [Date: [MuscleGroup: Double]] = [:]
    /// Days with a completed set (the session's day).
    var trained: Set<Date> = []
    var first: Date?
    var sessions: [Date: Day] = [:]

    init(_ input: BalanceInputs) {
        let cal = input.calendar
        let weight = input.profile?.weightKg ?? 70
        for session in input.sessions {
            for exercise in session.exercises {
                for set in exercise.sets where set.isCompleted {
                    let day = cal.startOfDay(for: set.completedAt ?? session.day)
                    for contribution in exercise.contributions {
                        sets[day, default: [:]][contribution.muscle, default: 0] += contribution.weight
                    }
                }
            }
            guard session.hasCompletedSets else { continue }
            let day = cal.startOfDay(for: session.day)
            trained.insert(day)
            first = min(first ?? day, day)
            var entry = sessions[day] ?? Day()
            entry.sets += session.completedSetCount
            entry.volume += session.volume
            // Ticked after the fact (one time for every set): no real length.
            if let minutes = TrainingEnergy.estimate(session, weightKg: weight)?.minutes, minutes > 5 {
                entry.minutes = (entry.minutes ?? 0) + minutes
            }
            sessions[day] = entry
        }
    }
}

/// Meals, check-ins and water by day, grouped once.
private struct EatDays {
    var meals: [Date: [MealEntry]] = [:]
    var checks: [Date: EatCheckIn] = [:]
    var water: [Date: Int] = [:]

    /// Everything logged, or only from `start` on (a page's 7 days).
    init(_ input: BalanceInputs, from start: Date? = nil) {
        let cal = input.calendar
        let start = start.map { cal.startOfDay(for: $0) } ?? .distantPast
        for meal in input.daily.meals where meal.date >= start {
            meals[cal.startOfDay(for: meal.date), default: []].append(meal)
        }
        // The last check-in of a day wins, as `DailyStore.checkIn(on:)` reads it.
        for check in input.daily.checkIns {
            guard let day = DayKey.date(check.day, calendar: cal), day >= start else { continue }
            checks[cal.startOfDay(for: day)] = check
        }
        for glass in input.daily.water where glass.date >= start {
            water[cal.startOfDay(for: glass.date), default: 0] += glass.ml
        }
    }

    /// The day as `BalanceScore.eatDay` scores it.
    func day(_ day: Date, today: Date, _ input: BalanceInputs) -> (day: BalanceScore.EatDay, answeredCheckIn: Bool, todayFromLog: Bool) {
        BalanceScore.eatDay(input, day: day, today: today, meals: meals[day] ?? [], check: checks[day], waterDrunk: water[day] ?? 0)
    }
}

/// Nights by the day woken, grouped once.
private struct SleepDays {
    var nights: [Date: AppleHealth.SleepNight] = [:]
    var estimates: [Date: SleepEstimate] = [:]
    var logs: [Date: SleepLog] = [:]

    init(_ input: BalanceInputs) {
        let cal = input.calendar
        for night in input.nights { nights[cal.startOfDay(for: night.day)] = night }
        for estimate in input.daily.sleepEstimates {
            guard let day = DayKey.date(estimate.day, calendar: cal) else { continue }
            estimates[cal.startOfDay(for: day)] = estimate
        }
        for log in input.daily.sleepLogs {
            guard let day = DayKey.date(log.day, calendar: cal) else { continue }
            logs[cal.startOfDay(for: day)] = log
        }
    }

    /// A night's length for the charts: Apple Health's, else the user's own
    /// log (exact), else their estimate (its band's middle).
    func minutes(_ day: Date, estimates useEstimates: Bool) -> Int? {
        if let night = nights[day] { return night.asleepMinutes }
        if let log = logs[day] { return log.minutes }
        if useEstimates, let estimate = estimates[day] { return estimate.band.minutes }
        return nil
    }
}

private extension PillarPages {

    // MARK: Rolling scores

    /// Train's 7-day score for each day of `span` (from its seventh day),
    /// as `BalanceScore.compute` scores a past week: from the first workout
    /// on, none in a paused window, a leading paused week left out.
    static func trainScores(_ input: BalanceInputs, days: TrainDays, span: PillarSpan, ring: Int?) -> [Date: Double] {
        let today = input.calendar.startOfDay(for: input.now)
        let paused = span.pausedDays(input)
        let groups = input.splitGroups.sorted { $0.rawValue < $1.rawValue }
        var scores: [Date: Double] = [:]
        for index in span.all.indices where index >= 6 {
            let day = span.all[index]
            if day >= today {
                if day == today, let ring { scores[day] = Double(ring) }
                continue
            }
            guard let first = days.first, first <= day else { continue }
            let window = span.window(index, paused: paused)
            guard !window.paused else { continue }
            let share = window.left.isEmpty ? 1 : Double(window.days.count - window.left.count) / Double(window.days.count)
            var sets: [MuscleGroup: Double] = [:]
            var counting = false
            var trained = 0
            for windowDay in window.days {
                let left = window.left.contains(windowDay)
                if !left { counting = true }
                if counting { for (group, value) in days.sets[windowDay] ?? [:] { sets[group, default: 0] += value } }
                if !left, days.trained.contains(windowDay) { trained += 1 }
            }
            let value = BalanceScore.trainValue(trainedDays: trained, goal: BalanceScore.trainGoal(input, unpaused: share),
                                                sets: sets, groups: groups, target: BalanceScore.trainTarget(input, unpaused: share))
            scores[day] = Double(Int((value * 100).rounded()))
        }
        return scores
    }

    /// Eat's 7-day score for each day, as `eatScore` scores a past week:
    /// the average day with a part, from 4 such days.
    static func eatScores(_ input: BalanceInputs, days: EatDays, span: PillarSpan, ring: Int?) -> [Date: Double] {
        let today = input.calendar.startOfDay(for: input.now)
        guard BalanceScore.eatScorable(input) else {
            return ring.map { [today: Double($0)] } ?? [:]
        }
        let paused = span.pausedDays(input)
        var values: [Date: Double] = [:]
        for day in span.all where day < today {
            if let value = days.day(day, today: today, input).day.value { values[day] = value }
        }
        var scores: [Date: Double] = [:]
        for index in span.all.indices where index >= 6 {
            let day = span.all[index]
            if day >= today {
                if day == today, let ring { scores[day] = Double(ring) }
                continue
            }
            let window = span.window(index, paused: paused)
            let scored = window.days.filter { !window.left.contains($0) }.compactMap { values[$0] }
            guard scored.count >= 4 else { continue }
            scores[day] = Double(Int((scored.reduce(0, +) / Double(scored.count) * 100).rounded()))
        }
        return scores
    }

    /// Sleep's 7-day score for each day, as `sleepScore` scores a past
    /// week: Apple Health's nights, estimates where there's none, from 4
    /// nights, with regularity from 5 Health nights.
    static func sleepScores(_ input: BalanceInputs, days: SleepDays, span: PillarSpan, ring: Int?) -> [Date: Double] {
        let cal = input.calendar
        let today = cal.startOfDay(for: input.now)
        guard input.settings.scoresSleep else { return [:] }
        let paused = span.pausedDays(input)
        let full = BalanceScore.sleepFull(input)
        var scores: [Date: Double] = [:]
        for index in span.all.indices where index >= 6 {
            let day = span.all[index]
            if day >= today {
                if day == today, let ring { scores[day] = Double(ring) }
                continue
            }
            let window = span.window(index, paused: paused)
            var credits: [Double] = []
            var measured: [AppleHealth.SleepNight] = []
            for windowDay in window.days where !window.left.contains(windowDay) {
                if let night = days.nights[windowDay] {
                    credits.append(BalanceScore.sleepCredit(Double(night.asleepMinutes), full: full))
                    measured.append(night)
                } else if input.settings.estimatesSleep, let estimate = days.estimates[windowDay] {
                    credits.append(0.9 * BalanceScore.sleepCredit(Double(estimate.band.minutes), full: full))
                }
            }
            guard credits.count >= 4 else { continue }
            let regularity = BalanceScore.midpointSpread(measured, calendar: cal).map { BalanceScore.sleepRegularity(spread: $0) }
            let value = BalanceScore.sleepValue(nights: credits.reduce(0, +) / Double(credits.count), regularity: regularity)
            scores[day] = Double(Int((value * 100).rounded()))
        }
        return scores
    }

    // MARK: Series

    enum CountNoun { case days, nights, workouts }

    static func countText(_ n: Int, _ noun: CountNoun) -> String {
        switch noun {
        case .days: return n == 1 ? String(localized: "1 day", comment: "Pillar chart summary: how many days the average covers")
            : String(localized: "\(n) days", comment: "Pillar chart summary: how many days the average covers")
        case .nights: return n == 1 ? String(localized: "1 night", comment: "Pillar chart summary: how many nights the average covers")
            : String(localized: "\(n) nights", comment: "Pillar chart summary: how many nights the average covers")
        case .workouts: return n == 1 ? String(localized: "1 workout", comment: "Pillar chart summary: how many workouts the average covers")
            : String(localized: "\(n) workouts", comment: "Pillar chart summary: how many workouts the average covers")
        }
    }

    /// Linear between the two nearest of the sorted values.
    static func percentile(_ sorted: [Double], _ p: Double) -> Double {
        guard sorted.count > 1 else { return sorted.first ?? 0 }
        let k = Double(sorted.count - 1) * p
        let low = Int(k.rounded(.down)), high = min(sorted.count - 1, low + 1)
        return sorted[low] + (sorted[high] - sorted[low]) * (k - Double(low))
    }

    /// A round axis top at or above `value`: 1, 1.2, 1.5, 2, 2.5, 3, 4, 5,
    /// 6 or 8 × a power of ten.
    static func niceCeiling(_ value: Double) -> Double {
        guard value > 0 else { return 1 }
        let power = pow(10, (log10(value)).rounded(.down))
        let fraction = value / power
        let nice = [1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10].first { fraction <= $0 + 1e-9 } ?? 10
        return nice * power
    }

    /// One tab from values by day: points over `span.shown`, the average of
    /// those, "your range" over `span.stats`.
    static func makeSeries(id: String, title: String, unit: String, kind: PillarSeries.Kind, values: [Date: Double],
                           span: PillarSpan, noun: CountNoun, target: Double? = nil, floor: Double = 1) -> PillarSeries {
        let points = span.shown.map { PillarPoint(day: $0, value: values[$0]) }
        let shown = points.compactMap(\.value)
        let average = shown.isEmpty ? nil : shown.reduce(0, +) / Double(shown.count)
        let recent = span.stats.compactMap { values[$0] }.sorted()
        let range = recent.count >= 21 ? percentile(recent, 0.1)...percentile(recent, 0.9) : nil
        let isPercent = kind == .score
        let top = max(shown.max() ?? 0, target.map { $0 * 1.15 } ?? 0, floor)
        let domain: ClosedRange<Double> = isPercent ? 0...100 : 0...niceCeiling(top * 1.1)
        let series = PillarSeries(id: id, title: title, unit: unit, isPercent: isPercent, points: points, average: average,
                                  range: range, domain: domain, summary: "", kind: kind, target: target)
        let summary = average.map {
            String(localized: "Avg \(series.text($0)) · \(countText(shown.count, noun))",
                   comment: "Pillar chart summary: the average, then how many days it covers (Vietnamese starts with TB)")
        } ?? String(localized: "No data yet", comment: "Pillar chart summary: nothing in the range")
        return PillarSeries(id: id, title: title, unit: unit, isPercent: isPercent, points: points, average: average,
                            range: range, domain: domain, summary: summary, kind: kind, target: target)
    }

    static func scoreSeries(_ scores: [Date: Double], span: PillarSpan, noun: CountNoun) -> PillarSeries {
        makeSeries(id: "score", title: String(localized: "Score", comment: "Pillar chart tab: the 7-day score"),
                   unit: "%", kind: .score, values: scores, span: span, noun: noun)
    }

    static func trainSeries(_ input: BalanceInputs, days: TrainDays, span: PillarSpan, scores: [Date: Double],
                            unit: WeightUnit) -> [PillarSeries] {
        var sets: [Date: Double] = [:], volume: [Date: Double] = [:], minutes: [Date: Double] = [:]
        for day in span.all {
            guard let session = days.sessions[day] else { continue }
            sets[day] = Double(session.sets)
            volume[day] = unit.fromKilograms(session.volume)
            if let length = session.minutes { minutes[day] = Double(length) }
        }
        return [scoreSeries(scores, span: span, noun: .days),
                makeSeries(id: "sets", title: String(localized: "Sets", comment: "Train chart tab: completed sets a workout"),
                           unit: String(localized: "sets", comment: "Train chart unit"), kind: .sets, values: sets, span: span,
                           noun: .workouts, floor: 10),
                makeSeries(id: "volume", title: String(localized: "Volume", comment: "Train chart tab: weight × reps a workout"),
                           unit: unit.symbol, kind: .volume, values: volume, span: span, noun: .workouts, floor: 1_000),
                // A key of its own: the plain "Time" is a reminder's time of
                // day; this tab is how long a workout lasted.
                makeSeries(id: "minutes", title: String(localized: "pillar.chart.time", defaultValue: "Time",
                                                        comment: "Train chart tab: a workout's estimated length (a duration, not a time of day)"),
                           unit: String(localized: "min", comment: "Sleep page card unit: minutes"), kind: .minutes, values: minutes,
                           span: span, noun: .workouts, floor: 60)]
    }

    /// Eat's own tabs, a point for each day the log speaks for: a finished
    /// day, or today once it's checked in or its log reaches half the plan
    /// (a running total would dip every morning and pull the average down,
    /// as the score holds today's log back too). With a plan, a day's
    /// calories and protein are charted where the log scored them, as
    /// `BalanceScore.eatDay` takes them; a check-in day with a small log is
    /// left out rather than charted as the day's eating.
    static func eatSeries(_ input: BalanceInputs, days: EatDays, span: PillarSpan, scores: [Date: Double]) -> [PillarSeries] {
        let kidney = input.profile?.health?.has(.kidneyDisease) ?? false
        let today = input.calendar.startOfDay(for: input.now)
        var kcal: [Date: Double] = [:], protein: [Date: Double] = [:], water: [Date: Double] = [:]
        for day in span.all where day <= today {
            let meals = days.meals[day] ?? []
            let check = days.checks[day]
            let finished = day < today
            let eaten = meals.reduce(0) { $0 + $1.kcal }
            let covers = input.plan.map { Double(eaten) >= 0.5 * $0.calories } ?? false
            guard finished || covers || check != nil else { continue }
            if !meals.isEmpty, input.plan == nil || covers || (finished && check == nil) {
                kcal[day] = Double(eaten)
                if meals.contains(where: { $0.carriesMacros || $0.proteinG > 0 }) {
                    protein[day] = Double(meals.reduce(0) { $0 + $1.proteinG })
                }
            }
            if let ml = days.water[day], ml > 0 { water[day] = Double(ml) / 1_000 }
        }
        var series = [scoreSeries(scores, span: span, noun: .days)]
        if !input.settings.hidesCalories {
            series.append(makeSeries(id: "calories", title: String(localized: "Calories", comment: "Eat chart tab"),
                                     unit: "kcal", kind: .calories, values: kcal, span: span, noun: .days,
                                     target: input.plan?.calories, floor: 2_000))
        }
        if !kidney {
            series.append(makeSeries(id: "protein", title: String(localized: "Protein", comment: "Eat chart tab"),
                                     unit: "g", kind: .protein, values: protein, span: span, noun: .days,
                                     target: input.plan?.protein, floor: 100))
        }
        if input.waterCounts {
            series.append(makeSeries(id: "water", title: String(localized: "Water", comment: "Eat chart tab"),
                                     unit: "L", kind: .water, values: water, span: span, noun: .days,
                                     target: Double(input.daily.waterTarget) / 1_000, floor: 2))
        }
        return series
    }

    static func sleepSeries(_ input: BalanceInputs, days: SleepDays, span: PillarSpan, scores: [Date: Double]) -> [PillarSeries] {
        let cal = input.calendar
        var hours: [Date: Double] = [:], deep: [Date: Double] = [:], spread: [Date: Double] = [:]
        var stages = false
        let shown = Set(span.shown)
        for day in span.all {
            if let minutes = days.minutes(day, estimates: input.settings.estimatesSleep) { hours[day] = Double(minutes) / 60 }
            if let night = days.nights[day], night.hasStages {
                deep[day] = Double(night.deepMinutes) / 60
                if shown.contains(day) { stages = true }
            }
        }
        // The spread of the 7 nights ending each day, from 5 Health nights.
        for index in span.all.indices where index >= 6 {
            let nights = span.all[(index - 6)...index].compactMap { days.nights[$0] }
            if let value = BalanceScore.midpointSpread(nights, calendar: cal) { spread[span.all[index]] = value }
        }
        var series = [scoreSeries(scores, span: span, noun: .nights),
                      makeSeries(id: "hours", title: String(localized: "Hours", comment: "Sleep chart tab: time asleep a night"),
                                 unit: "h", kind: .hours, values: hours, span: span, noun: .nights,
                                 target: Double(input.sleepGoalMinutes) / 60, floor: 9)]
        if !spread.isEmpty {
            series.append(makeSeries(id: "spread", title: String(localized: "Regularity", comment: "Sleep chart tab: how much bedtimes move"),
                                     unit: String(localized: "min", comment: "Sleep page card unit: minutes"), kind: .spread,
                                     values: spread, span: span, noun: .nights, floor: 90))
        }
        if stages {
            series.append(makeSeries(id: "deep", title: String(localized: "Deep", comment: "Sleep chart tab: deep sleep a night (Apple Health's stage)"),
                                     unit: "h", kind: .hours, values: deep, span: span, noun: .nights, floor: 2))
        }
        return series
    }

    // MARK: Breakdown

    static func bucket(_ tone: PillarBand, _ label: String, _ count: Int, singular: String, plural: String) -> PillarBucket {
        let id: String
        switch tone {
        case .low: id = "low"
        case .warning: id = "warning"
        default: id = "good"
        }
        return PillarBucket(id: id, tone: tone, label: label, count: count, unit: count == 1 ? singular : plural)
    }

    static func sleepBuckets(_ input: BalanceInputs, span: PillarSpan) -> [PillarBucket] {
        let days = SleepDays(input)
        let full = Int(BalanceScore.sleepFull(input))
        let half = full - 75
        var counts = [0, 0, 0]
        for day in span.shown {
            guard let minutes = days.minutes(day, estimates: input.settings.estimatesSleep) else { continue }
            counts[minutes >= full ? 2 : minutes >= half ? 1 : 0] += 1
        }
        let night = String(localized: "night", comment: "Sleep page breakdown: after the count of 1 night")
        let nights = String(localized: "nights", comment: "Sleep page breakdown: after a count of nights")
        return [bucket(.low, String(localized: "Short · under \(length(half))", comment: "Sleep page breakdown: nights under 5 h 45"),
                       counts[0], singular: night, plural: nights),
                bucket(.warning, String(localized: "A bit short · \(length(half)) – \(length(full - 1))",
                                        comment: "Sleep page breakdown: nights from 5 h 45 to 6 h 59"),
                       counts[1], singular: night, plural: nights),
                bucket(.good, String(localized: "Enough · \(length(full))+", comment: "Sleep page breakdown: nights of 7 h or more"),
                       counts[2], singular: night, plural: nights)]
    }

    static func eatBuckets(_ input: BalanceInputs, span: PillarSpan) -> [PillarBucket] {
        let today = input.calendar.startOfDay(for: input.now)
        let kidney = input.profile?.health?.has(.kidneyDisease) ?? false
        let days = EatDays(input)
        var counts = [0, 0, 0]
        if BalanceScore.eatScorable(input) {
            for day in span.shown where day < today || (day == today && days.checks[day] != nil) {
                let entry = days.day(day, today: today, input).day
                guard let value = kidney ? entry.calories : entry.protein else { continue }
                counts[value >= 0.9 ? 2 : value >= 0.5 ? 1 : 0] += 1
            }
        }
        let one = String(localized: "day", comment: "Eat page breakdown: after the count of 1 day")
        let many = String(localized: "days", comment: "Eat page breakdown: after a count of days")
        if kidney {
            return [bucket(.low, String(localized: "Way off · 20%+ from plan", comment: "Eat page breakdown: calorie days"), counts[0], singular: one, plural: many),
                    bucket(.warning, String(localized: "A bit off · 12–20%", comment: "Eat page breakdown: calorie days"), counts[1], singular: one, plural: many),
                    bucket(.good, String(localized: "About right · within 12%", comment: "Eat page breakdown: calorie days"), counts[2], singular: one, plural: many)]
        }
        // A protein day is a hit from 90% of its target, the target being
        // 90% of the plan, as Balance counts it.
        guard let plan = input.plan else {
            return [bucket(.low, String(localized: "Short", comment: "Eat page breakdown: protein days"), counts[0], singular: one, plural: many),
                    // A key of its own: the plain "Close" is the button.
                    bucket(.warning, String(localized: "pillar.bucket.close", defaultValue: "Close",
                                            comment: "Eat page breakdown: protein days close to the target, the check-in's Close answer (not the Close button)"),
                           counts[1], singular: one, plural: many),
                    bucket(.good, String(localized: "Hit", comment: "Eat page breakdown: protein days"), counts[2], singular: one, plural: many)]
        }
        let hit = Int((0.81 * plan.protein).rounded()), close = Int((0.45 * plan.protein).rounded())
        return [bucket(.low, String(localized: "Short · under \(close) g", comment: "Eat page breakdown: protein days under 67 g"),
                       counts[0], singular: one, plural: many),
                bucket(.warning, String(localized: "Close · \(close)–\(hit - 1) g", comment: "Eat page breakdown: protein days from 67 to 120 g"),
                       counts[1], singular: one, plural: many),
                bucket(.good, String(localized: "Hit · \(hit) g+", comment: "Eat page breakdown: protein days from 121 g"),
                       counts[2], singular: one, plural: many)]
    }

    static func trainBuckets(_ input: BalanceInputs, endingAt: Date) -> [PillarBucket] {
        let cal = input.calendar
        let today = cal.startOfDay(for: input.now)
        let end = min(cal.startOfDay(for: endingAt), today)
        let groups = input.splitGroups.sorted { $0.rawValue < $1.rawValue }
        var target = BalanceScore.volumeTarget(input)
        let sets: [MuscleGroup: Double]
        if end == today {
            // This week as the page's card counts it: from the first day
            // that isn't paused, against the target cut to those days.
            let facts = TrainFacts(PillarContext(input))
            sets = facts.sets
            target = facts.target
        } else {
            let windowEnd = cal.date(byAdding: .day, value: 1, to: end) ?? end
            let windowStart = cal.date(byAdding: .day, value: -7, to: windowEnd) ?? end
            sets = MuscleActivityCalculator().effectiveSets(from: input.sessions, start: windowStart, end: windowEnd)
        }
        var counts = [0, 0, 0]
        for group in groups {
            let done = sets[group] ?? 0
            counts[done >= target ? 2 : done >= target / 2 ? 1 : 0] += 1
        }
        let half = Int((target / 2).rounded(.up)), full = Int(target)
        let one = String(localized: "group", comment: "Train page breakdown: after the count of 1 muscle group")
        let many = String(localized: "groups", comment: "Train page breakdown: after a count of muscle groups")
        return [bucket(.low, String(localized: "Short · under \(half) sets", comment: "Train page breakdown: muscle groups under half the target"),
                       counts[0], singular: one, plural: many),
                bucket(.warning, String(localized: "Close · \(half)–\(full - 1) sets", comment: "Train page breakdown: muscle groups from half the target"),
                       counts[1], singular: one, plural: many),
                bucket(.good, String(localized: "At target · \(full)+ sets", comment: "Train page breakdown: muscle groups at the target"),
                       counts[2], singular: one, plural: many)]
    }
}

// MARK: - Self-test (DEBUG)

#if DEBUG
extension PillarPages {
    /// The pages against Balance itself, on the data at hand: each day's
    /// chart score over the last 4 weeks equals `BalanceScore.compute` for
    /// that week (within a point: a sum's order can move the last digit),
    /// today's point is the ring's number, every page has two cards, two or
    /// three tips and a question inside the chat's limit, and the breakdown
    /// runs low, warning, good; plus the bands, the percentile and a year
    /// of Train and Eat days inside 200 ms. Returns what failed, nothing
    /// when all held. Run once a launch by `checkOnce`.
    static func selfTest(input: BalanceInputs) -> [String] {
        var failures: [String] = []
        func check(_ holds: Bool, _ what: @autoclosure () -> String) {
            if !holds { failures.append(what()) }
        }
        check(PillarBand(score: 65) == .good && PillarBand(score: 64) == .warning && PillarBand(score: 45) == .warning
              && PillarBand(score: 44) == .low && PillarBand(score: nil) == .untracked, "the bands' cut-offs")
        let ramp = (1...21).map(Double.init)
        check(abs(percentile(ramp, 0.1) - 3) < 1e-9 && abs(percentile(ramp, 0.9) - 19) < 1e-9,
              "percentiles of 1...21: \(percentile(ramp, 0.1)), \(percentile(ramp, 0.9))")

        let today = input.calendar.startOfDay(for: input.now)
        let balance = BalanceScore.current(input)
        for pillar in BalancePillar.allCases {
            let series = series(pillar, input: input, range: .month, endingAt: today)
            guard let score = series.first, score.id == "score" else {
                failures.append("\(pillar): no score series")
                continue
            }
            let ring = balance.pillar(pillar).score
            check(score.points.last?.day == today && score.points.last?.value.map { Int($0) } == ring,
                  "\(pillar): today's point \(String(describing: score.points.last?.value)) against the ring \(String(describing: ring))")
            for point in score.points.suffix(29) where point.day < today {
                let reference = reference(pillar, input: input, day: point.day)
                let value = point.value.map { Int($0) }
                let same = value == reference || (value != nil && reference != nil && abs(value! - reference!) <= 1)
                check(same, "\(pillar) \(point.day.formatted(date: .numeric, time: .omitted)): chart \(String(describing: value)), Balance \(String(describing: reference))")
            }
            let page = page(pillar, input: input, store: nil, health: nil)
            check(page.stats.count == 2, "\(pillar): \(page.stats.count) cards")
            check((2...3).contains(page.tips.count), "\(pillar): \(page.tips.count) tips")
            check(page.askQuestion.count <= 1_900 && (page.askQuestionWithSleep?.count ?? 0) <= 1_900, "\(pillar): question too long")
            check(page.coachLines.count == 2, "\(pillar): coach line \(page.coach)")
            check(page.score == ring && page.band == PillarBand(score: ring), "\(pillar): page score \(String(describing: page.score))")
            let buckets = buckets(pillar, input: input, range: .month, endingAt: today)
            check(buckets.map(\.tone) == [.low, .warning, .good], "\(pillar): breakdown order")
        }
        let clock = ContinuousClock()
        for pillar in [BalancePillar.train, .eat] {
            let elapsed = clock.measure { _ = series(pillar, input: input, range: .year, endingAt: today) }
            check(elapsed < .milliseconds(200), "\(pillar): a year of days took \(elapsed)")
        }
        return failures
    }

    /// Balance's own score for the 7 days ending on `day`, a past day, as
    /// `BalanceScore.current` would have scored them (paused weeks alike).
    private static func reference(_ pillar: BalancePillar, input: BalanceInputs, day: Date) -> Int? {
        let cal = input.calendar
        guard let end = cal.date(byAdding: .day, value: 1, to: day),
              let start = cal.date(byAdding: .day, value: -7, to: end) else { return nil }
        let window = DateInterval(start: start, end: end)
        let days = BalanceScore.dayStarts(window, cal)
        let pausedDays = Set(days.filter { input.daily.isPaused(week: $0) })
        let paused = input.daily.isPaused(week: day) || days.count - pausedDays.count < 4
        return BalanceScore.compute(input, window: window, paused: paused, live: false,
                                    pausedDays: paused ? [] : pausedDays).pillar(pillar).score
    }

    /// `selfTest` once a launch (a pillar page's first appearance can call it).
    static func checkOnce(input: BalanceInputs) {
        guard !checked else { return }
        checked = true
        let failures = selfTest(input: input)
        if failures.isEmpty {
            print("Pillar pages self-test passed")
        } else {
            print("Pillar pages self-test failed: \(failures.joined(separator: "; "))")
            assertionFailure("Pillar pages self-test failed")
        }
    }

    private static var checked = false

    /// The three pages, their charts and breakdowns as text, for checking
    /// copy and numbers on real data without the views.
    static func debugReport(input: BalanceInputs, store: WorkoutStore?, health: AppleHealth?) -> String {
        let today = input.calendar.startOfDay(for: input.now)
        var out: [String] = []
        let balance = BalanceScore.current(input)
        if let line = todayCoachLine(balance, input: input) {
            out.append("TODAY [\(line.pillar)] \(line.lead) | \(line.rest)")
        }
        for pillar in BalancePillar.allCases {
            let page = page(pillar, input: input, store: store, health: health)
            out.append("==== \(pillar) score \(String(describing: page.score)) \(page.band) '\(page.word)' status \(page.status)")
            out.append("coach: \(page.coach.replacingOccurrences(of: "\n", with: " / "))")
            out.append("meta: \(page.meta)")
            for stat in page.stats {
                out.append("stat \(stat.id) [\(stat.symbol)] \(stat.label): \(stat.value) \(stat.unit ?? "") | \(stat.trend) \(stat.status) (\(stat.tone)) · \(stat.note)")
            }
            if let insight = page.insight { out.append("insight [\(insight.symbol)] \(insight.title): \(insight.text)") }
            out.append("tips (\(page.tipsLabel)):")
            for tip in page.tips { out.append("  (\(tip.tone)) \(tip.lead) \(tip.rest)") }
            out.append("ask: \(page.askQuestion.replacingOccurrences(of: "\n", with: " / "))")
            if let ask = page.askQuestionWithSleep { out.append("ask+sleep: \(ask.replacingOccurrences(of: "\n", with: " / "))") }
            for event in page.timeline {
                out.append("event [\(event.symbol)] \(event.title) — \(event.detail)")
            }
            out.append("ranges: \(availableRanges(pillar, input: input).map(\.title)) earliest \(String(describing: earliestDay(pillar, input: input)))")
            for series in series(pillar, input: input, range: .month, endingAt: today, unit: store?.unit ?? .kg) {
                let last = series.points.suffix(10).map { $0.value.map { series.text($0) } ?? "–" }.joined(separator: " ")
                out.append("series \(series.id) '\(series.title)' \(series.summary) range \(series.rangeText ?? "nil") domain \(series.domain) target \(String(describing: series.target)) points \(series.points.count) | \(last)")
            }
            let quarter = series(pillar, input: input, range: .quarter, endingAt: today).first
            out.append("3M score: \(quarter?.summary ?? "") range \(quarter?.rangeText ?? "nil")")
            out.append("breakdown '\(bucketsTitle(pillar, input: input, range: .month, endingAt: today))': "
                       + buckets(pillar, input: input, range: .month, endingAt: today).map { "\($0.label) \($0.count) \($0.unit)" }.joined(separator: " | "))
        }
        let clock = ContinuousClock()
        for pillar in BalancePillar.allCases {
            let elapsed = clock.measure { _ = series(pillar, input: input, range: .year, endingAt: today) }
            let page = clock.measure { _ = self.page(pillar, input: input, store: store, health: health) }
            out.append("time \(pillar): year series \(elapsed), page \(page)")
        }
        return out.joined(separator: "\n")
    }
}
#endif
