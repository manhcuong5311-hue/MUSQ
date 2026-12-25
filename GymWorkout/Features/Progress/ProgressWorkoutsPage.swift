//
//  ProgressWorkoutsPage.swift
//  GymWorkout
//
//  Behind the week's ring (2026-12-23): twelve weeks of workouts against the
//  goal, or of the weight lifted; the month's trained days; the latest
//  workouts.
//

import SwiftUI

struct ProgressWorkoutsPage: View {
    private enum Shown: Hashable { case workouts, lifted }

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @State private var shown: Shown = .workouts

    /// Open on the weight lifted from Sunday's notification, which tells it.
    init(showsLifted: Bool = false) {
        if showsLifted { _shown = State(initialValue: .lifted) }
    }

    var body: some View {
        let week = ProgressWeek(store: store, daily: daily)
        let lifted = ProgressLifted(insights: week.insights, unit: store.unit)
        ProgressPageFrame(title: ProgressNames.workouts) {
            ProgressPageNote(text: ProgressWords.weeks(ProgressWeek.weekCount))
        } lead: {
            VStack(alignment: .leading, spacing: 18) {
                ProgressSwitch(options: [(.workouts, ProgressNames.workouts),
                                         (.lifted, lifted.usesSets ? Self.setsTitle : ProgressNames.weightLifted)],
                               selection: $shown)
                    .frame(maxWidth: 260)
                    .modifier(ProgressLeadInset())
                switch shown {
                case .workouts: WorkoutsLead(week: week)
                case .lifted: LiftedLead(lifted: lifted)
                }
            }
        } details: {
            switch shown {
            case .workouts: ProgressCalendarCard(sessions: week.insights.sessions)
            case .lifted: LiftedFacts(lifted: lifted)
            }
            if !week.insights.sessions.isEmpty { ProgressLatestWorkouts(sessions: week.insights.sessions) }
        }
    }

    private static var setsTitle: String {
        String(localized: "Sets", comment: "Progress, workouts page: the switch's second choice for someone who logs no weights")
    }
}

/// The iPhone lead's side margin; on iPad the card has its own.
struct ProgressLeadInset: ViewModifier {
    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        content.padding(.horizontal, layout.isRegular ? 0 : 20)
    }
}

// MARK: - Twelve weeks

private struct WorkoutsLead: View {
    let week: ProgressWeek

    @Environment(\.dsLayout) private var layout
    @State private var picked: Date?

    var body: some View {
        ProgressLead(headline: ProgressHeadline(title: week.steadiness, detail: detail)) {
            number
        } chart: {
            ProgressBarChart(bars: week.bars, goal: week.goal.map(Double.init), barWidth: layout.value(16, 20),
                             height: layout.value(126, 180), picked: $picked, summary: summary)
        }
    }

    /// Weeks in a row on goal, else the weeks that met it; without a goal,
    /// this week's workouts.
    @ViewBuilder
    private var number: some View {
        if week.streak >= 2, week.goal != nil {
            ProgressLeadNumber(value: Double(week.streak), spoken: week.streakSentence, picked: pickedFigure) {
                ProgressFigure(String(localized: "progress.streak.inARow", defaultValue: "\(Int($0.rounded())) weeks in a row",
                                      comment: "Progress, workouts page, the big number: weeks in a row that met the goal, 2 or more"))
            }
        } else if week.goal != nil, week.isJudged {
            let judged = week.judged
            ProgressLeadNumber(value: Double(week.met), spoken: Self.met(week.met, of: judged), picked: pickedFigure) {
                ProgressFigure(Self.met(Int($0.rounded()), of: judged, marked: true))
            }
        } else {
            ProgressLeadNumber(value: Double(week.done), picked: pickedFigure) {
                ProgressFigure(ProgressWords.workoutsThisWeek(Int($0.rounded())))
            }
        }
    }

    /// "8/12 weeks on target".
    private static func met(_ met: Int, of judged: Int, marked: Bool = false) -> String {
        let count = met.formatted()
        return String(localized: "\(marked ? ProgressFigure.lead(count) : count)/\(judged.formatted()) weeks on target",
                      comment: "Progress, workouts page, the big number: weeks that met the goal, then the weeks counted: 8/12 weeks on target")
    }

    /// The headline is the week's own sentence until there are three weeks
    /// to judge; the line under it would only repeat it.
    private var detail: String? {
        week.steadiness == week.headline ? nil : week.thisWeekSentence
    }

    private var pickedFigure: ProgressFigure? {
        guard let picked, let bar = week.bars.first(where: { $0.id == picked }) else { return nil }
        let count = Int(bar.value)
        let head = bar.goal.map { ProgressFigure("\(count)", small: "/\(Int($0))") } ?? ProgressFigure("\(count)", small: "")
        return head.adding(note: ProgressDates.week(from: bar.id))
    }

    private var summary: String {
        week.goal == nil ? week.headline : L10n.sentences([week.streakSentence, week.thisWeekSentence ?? week.headline])
    }
}

private struct LiftedLead: View {
    let lifted: ProgressLifted

    @Environment(\.dsLayout) private var layout
    @State private var picked: Date?

    var body: some View {
        ProgressLead(headline: ProgressHeadline(title: lifted.headline, detail: lifted.detail)) {
            ProgressLeadNumber(value: lifted.now, picked: pickedFigure) { value in
                ProgressFigure(lifted.thisWeek(value))
            }
        } chart: {
            ProgressBarChart(bars: lifted.bars, barWidth: layout.value(16, 20), height: layout.value(126, 180),
                             picked: $picked, summary: "\(lifted.thisWeek(lifted.now)). \(lifted.headline)")
        }
    }

    private var pickedFigure: ProgressFigure? {
        guard let picked, let bar = lifted.bars.first(where: { $0.id == picked }) else { return nil }
        return ProgressFigure(lifted.amount(bar.value)).adding(note: ProgressDates.week(from: bar.id))
    }
}

private struct LiftedFacts: View {
    let lifted: ProgressLifted

    var body: some View {
        ProgressPair {
            if !lifted.usesSets {
                ProgressFactCard(title: String(localized: "Sets this week", comment: "Progress, workouts page: a small card's title over a number"),
                                 figure: ProgressFigure(lifted.sets.formatted()), status: lifted.setsStatus)
            }
            if let best = lifted.best {
                ProgressFactCard(title: String(localized: "Highest week", comment: "Progress, workouts page: a small card's title; the week with the most weight lifted, of twelve"),
                                 figure: ProgressFigure(lifted.amount(lifted.usesSets ? Double(best.sets) : best.volume)),
                                 status: ProgressStatus(text: ProgressDates.week(from: best.start)))
            }
        }
    }
}

// MARK: - The month

/// The month as a calendar, trained days in green. A trained day opens its
/// workout.
struct ProgressCalendarCard: View {
    /// Workouts with sets done.
    let sessions: [WorkoutSession]
    var now: Date = Date()

    @Environment(TrainRouter.self) private var router: TrainRouter?
    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Months back from this one: 0 or less.
    @State private var offset = 0

    private var calendar: Calendar { Calendar.current }

    var body: some View {
        let today = calendar.startOfDay(for: now)
        let month = start(of: offset)
        let byDay = Dictionary(sessions.map { (calendar.startOfDay(for: $0.day), $0.id) }, uniquingKeysWith: { first, _ in first })
        let days = byDay.keys.filter { calendar.isDate($0, equalTo: month, toGranularity: .month) }.count
        let first = sessions.map(\.day).min().map { calendar.isDate($0, equalTo: month, toGranularity: .month) || $0 >= month } ?? true
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(verbatim: ProgressDates.month(month, now: now))
                        .font(.ui(17, .semibold))
                        .trackingEm(-0.012, size: 17)
                        .foregroundStyle(DS.silver)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: ProgressWords.workouts(days))
                        .font(.ui(14, .medium))
                        .foregroundStyle(ProgressTone.text2)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                Spacer(minLength: 4)
                step(-1, enabled: !first, symbol: "chevron.left",
                     label: String(localized: "Previous month", comment: "Progress, calendar: VoiceOver"))
                step(1, enabled: offset < 0, symbol: "chevron.right",
                     label: String(localized: "Next month", comment: "Progress, calendar: VoiceOver"))
            }
            weekdays
            grid(month, today: today, byDay: byDay)
        }
        .padding(.horizontal, layout.value(14, 20))
        .padding(.top, layout.value(8, 14))
        .padding(.bottom, layout.value(10, 18))
        .progressCard()
    }

    private func step(_ by: Int, enabled: Bool, symbol: String, label: String) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : ProgressMotion.change) { offset += by }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(enabled ? DS.silver : ProgressTone.faint)
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(Text(verbatim: label))
    }

    private var weekdays: some View {
        let names = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return HStack(spacing: 0) {
            ForEach(0..<names.count, id: \.self) { index in
                Text(verbatim: names[(first + index) % names.count])
                    .font(.ui(12, .semibold))
                    .foregroundStyle(ProgressTone.text3)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private func grid(_ month: Date, today: Date, byDay: [Date: UUID]) -> some View {
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let weekday = calendar.component(.weekday, from: month)
        let lead = (weekday - calendar.firstWeekday + 7) % 7
        let rows = (lead + count + 6) / 7
        return VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        let number = row * 7 + column - lead + 1
                        Group {
                            if number >= 1, number <= count,
                               let day = calendar.date(byAdding: .day, value: number - 1, to: month) {
                                cell(number, day: day, today: today, session: byDay[calendar.startOfDay(for: day)])
                            } else {
                                Color.clear
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: layout.value(44, 46), maxHeight: layout.value(44, 46))
                    }
                }
            }
        }
        .id(offset)
        .transition(.opacity)
    }

    @ViewBuilder
    private func cell(_ number: Int, day: Date, today: Date, session: UUID?) -> some View {
        let isToday = calendar.isDate(day, inSameDayAs: today)
        let disc: CGFloat = layout.value(31, 36)
        let label = Text(verbatim: number.formatted())
            .font(.ui(layout.value(13.5, 15), session != nil || isToday ? .bold : .medium))
            .monospacedDigit()
        if let session {
            Button {
                router?.push(.session(session))
            } label: {
                label
                    // Black on the green in both looks: white falls under 4.5:1.
                    .foregroundStyle(Color(hex: 0x08090A))
                    .frame(width: disc, height: disc)
                    .background(Circle().fill(LinearGradient(colors: [ProgressTone.reachedTop, ProgressTone.reached],
                                                             startPoint: .top, endPoint: .bottom)))
                    .overlay {
                        if isToday { Circle().strokeBorder(DS.silver, lineWidth: 2).padding(-4.5) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            .accessibilityLabel(Text(verbatim: day.formatted(.dateTime.weekday(.wide).day().month(.wide))))
            .accessibilityValue(Text("Trained", comment: "Progress, calendar, VoiceOver: a day with a workout"))
        } else {
            label
                .foregroundStyle(isToday ? DS.silver : day > today ? ProgressTone.faint : ProgressTone.text2)
                .frame(width: disc, height: disc)
                .overlay {
                    if isToday { Circle().strokeBorder(DS.silver, lineWidth: 2) }
                }
                .accessibilityHidden(true)
        }
    }

    private func start(of offset: Int) -> Date {
        let month = calendar.dateInterval(of: .month, for: now)?.start ?? now
        return calendar.date(byAdding: .month, value: offset, to: month) ?? month
    }
}

// MARK: - Latest workouts

/// The last three workouts, and the way to all of them.
struct ProgressLatestWorkouts: View {
    let sessions: [WorkoutSession]

    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        let latest = sessions.sorted { $0.day > $1.day }.prefix(3)
        VStack(spacing: 0) {
            ForEach(latest) { session in
                ProgressWorkoutRow(session: session)
                ProgressRule()
            }
            Button { router?.push(.progress(.allWorkouts)) } label: {
                ProgressRow(title: ProgressNames.allWorkouts, minHeight: 54) {
                    EmptyView()
                } end: {
                    ProgressRowNumber(text: sessions.count.formatted())
                }
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 16)
        }
        .progressCard()
    }
}

/// A grey number at the end of a row.
struct ProgressRowNumber: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.ui(15, .semibold))
            .monospacedDigit()
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
    }
}

/// One day's workout: the day, the muscles, the sets.
struct ProgressWorkoutRow: View {
    let session: WorkoutSession

    @Environment(TrainRouter.self) private var router: TrainRouter?

    var body: some View {
        Button { router?.push(.session(session.id)) } label: {
            ProgressRow(title: RecoveryText.day(session.day, asLabel: true),
                        detail: ProgressWords.firstThree(session.groups.map(\.shortTitle))) {
                EmptyView()
            } end: {
                VStack(alignment: .trailing, spacing: 2) {
                    ProgressRowNumber(text: ProgressWords.sets(session.completedSetCount))
                    if session.completedAt == nil {
                        Text("In progress", comment: "Progress, a workout's row: today's workout isn't finished yet")
                            .font(.ui(12))
                            .foregroundStyle(ProgressTone.text3)
                    }
                }
            }
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 16)
    }
}
