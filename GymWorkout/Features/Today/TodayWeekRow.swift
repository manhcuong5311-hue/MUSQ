//
//  TodayWeekRow.swift
//  GymWorkout
//
//  The week over Today (2026-12-24, on the owner's journey of 2026-11-27):
//  a green tick for a day with everything done, an orange ring for one that
//  isn't there, today's filling as the day goes. Swipe back for earlier
//  weeks; a tap on a day shows what it held (`TodayDayCard`).
//
//  - A day with nothing logged, before the member began or in a paused week
//    is only its date in grey: neither good nor bad (the owner's rule,
//    `GoalTone`).
//  - Days to come wear a dot when they're training days on the schedule.
//

import SwiftUI

struct TodayWeekRow: View {
    let journey: Journey
    /// How much of today is done, 0...1 (`TodaySteps.share`).
    let share: Double
    /// The day whose card is open.
    @Binding var picked: Date?

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var week: Int?

    var body: some View {
        let last = journey.weeks.count - 1
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 0) {
                // Numbered from the end (0 this week, -1 the one before), so
                // today's week keeps its place as older ones are added. It
                // has to be ForEach's own id: `scrollPosition` goes by that
                // one, and with the array's index 0 was the oldest week.
                ForEach(-last...0, id: \.self) { back in
                    let days = journey.weeks[back + last]
                    HStack(spacing: 0) {
                        ForEach(days) { day in
                            cell(day, inThisWeek: back == 0, opensWeek: day.id == days.first?.id)
                        }
                    }
                    .padding(.bottom, Self.halo)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $week)
        .defaultScrollAnchor(.trailing)
        .scrollDisabled(last == 0)
        .frame(height: side + labelHeight + layout.value(6, 8) + Self.halo)
        .padding(.bottom, -Self.halo)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(localized: "Your journey", comment: "Today: the line of days toward the goal"))
        .accessibilityActions {
            if shown > -last {
                Button(String(localized: "Previous week", comment: "Today, VoiceOver: shows the week before in the row of days")) { move(-1) }
            }
            if shown < 0 {
                Button(String(localized: "Next week", comment: "Today, VoiceOver: shows the week after in the row of days")) { move(1) }
            }
        }
        // A new day starts on its own week.
        .onChange(of: journey.today?.date) { week = 0 }
    }

    /// 0: this week, -1 the one before.
    private var shown: Int { week ?? 0 }

    private func move(_ step: Int) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) { week = shown + step }
    }

    private var scale: CGFloat { min(typeSize.goalScale, 1.12) }
    private var side: CGFloat { layout.value(38, 46) * scale }
    private var labelHeight: CGFloat { layout.value(15, 18) * scale }
    /// Room for the ring round the picked day, which reaches out of its circle.
    private static let halo: CGFloat = 4

    // MARK: A day

    private func cell(_ day: JourneyDay, inThisWeek: Bool, opensWeek: Bool) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
                picked = day.isToday || picked == day.date ? nil : day.date
            }
        } label: {
            VStack(spacing: layout.value(6, 8)) {
                Text(verbatim: label(day, inThisWeek: inThisWeek, opensWeek: opensWeek))
                    .font(.ui(layout.value(12, 14) * scale, day.isToday ? .bold : .medium))
                    .foregroundStyle(day.isToday ? DS.silver : ProgressTone.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(height: labelHeight)
                mark(day)
                    .frame(width: side, height: side)
                    .background {
                        if picked == day.date {
                            Circle().strokeBorder(DS.silver, lineWidth: 1.5).padding(-Self.halo)
                        }
                    }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .accessibilityLabel(spoken(day))
        .accessibilityHint(day.isToday ? "" : String(localized: "Shows what's left that day", comment: "Journey day hint"))
        .accessibilityAddTraits(picked == day.date ? .isSelected : [])
    }

    /// The weekday; in earlier weeks, where the circles are ticks, the date.
    private func label(_ day: JourneyDay, inThisWeek: Bool, opensWeek: Bool) -> String {
        let calendar = Calendar.current
        if inThisWeek {
            return calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1]
        }
        return opensWeek ? day.date.formatted(.dateTime.day().month(.abbreviated)) : Self.number(day.date)
    }

    @ViewBuilder
    private func mark(_ day: JourneyDay) -> some View {
        let number = Text(verbatim: Self.number(day.date)).monospacedDigit()
        let line = side * 0.11
        if day.isToday {
            if share >= 1 {
                tick
            } else {
                ZStack {
                    TodayRing(progress: share, size: side, lineWidth: line, track: ProgressTone.idle)
                    number
                        .font(.ui(side * 0.38, .bold))
                        .foregroundStyle(DS.silver)
                }
            }
        } else if day.isFuture {
            ZStack {
                Circle().fill(ProgressTone.idle.opacity(0.7))
                number
                    .font(.ui(side * 0.37, .medium))
                    .foregroundStyle(ProgressTone.text3)
                    .overlay(alignment: .bottom) {
                        if journey.trains(on: day.date) {
                            Circle().fill(ProgressTone.text3)
                                .frame(width: side * 0.095, height: side * 0.095)
                                .offset(y: side * 0.12)
                        }
                    }
            }
        } else if day.allDone {
            tick
        } else if day.hasLog, !day.isPaused {
            ZStack {
                ShortRing(progress: day.progress, lineWidth: line)
                number
                    .font(.ui(side * 0.38, .semibold))
                    .foregroundStyle(DS.silver)
            }
        } else {
            number
                .font(.ui(side * 0.37, .medium))
                .foregroundStyle(ProgressTone.text3)
        }
    }

    private var tick: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [ProgressTone.reachedTop, ProgressTone.reached],
                                         startPoint: .top, endPoint: .bottom))
            Image(systemName: "checkmark")
                .font(.system(size: side * 0.4, weight: .heavy))
                .foregroundStyle(.white)
        }
    }

    /// The date alone: "24", without the word some languages add to it.
    static func number(_ date: Date) -> String {
        Calendar.current.component(.day, from: date).formatted()
    }

    private func spoken(_ day: JourneyDay) -> String {
        let date = day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        guard day.total > 0 else { return date }
        return String(localized: "\(date): \(day.done.count) of \(day.total) done", comment: "Journey day for VoiceOver: Tuesday 24 November: 2 of 3 done")
    }
}

/// A day that fell short: orange as far as it got.
private struct ShortRing: View {
    let progress: Double
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().strokeBorder(ProgressTone.missed.opacity(0.22), lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(ProgressTone.missed, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0 ? 1 : 0)
        }
    }
}

// MARK: - A day's card

/// What a day held, under the week: enough with a green tick, not enough
/// with an orange "!", not logged with an empty grey circle; the plan for a
/// day to come.
struct TodayDayCard: View {
    let day: JourneyDay
    let trains: Bool
    let close: () -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How long after a day a forgotten tick can still be made (`Journey`).
    private var canTick: Bool {
        !day.isFuture && Calendar.current.days(from: day.date, to: Date()) <= 2
    }

    var body: some View {
        VStack(alignment: .leading, spacing: layout.value(10, 12)) {
            HStack(spacing: 8) {
                Text(verbatim: day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .goalFont(layout.value(16, 18), .semibold)
                    .foregroundStyle(DS.silver)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                if day.total > 0 {
                    Text(verbatim: "\(day.done.count)/\(day.total)")
                        .goalFont(layout.value(15, 17), .semibold, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .accessibilityLabel(Text("\(day.done.count) of \(day.total) done", comment: "Today's habits: 1 of 3 done"))
                }
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(ProgressTone.text3)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(-12)
                .padding(.leading, 6)
                .accessibilityLabel(String(localized: "Close"))
            }
            if items.isEmpty {
                Text(verbatim: sentence)
                    .goalFont(layout.value(14, 15.5), .medium)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: layout.value(136, 170) * typeSize.goalScale), spacing: 10, alignment: .leading)],
                          alignment: .leading, spacing: layout.value(2, 4)) {
                    ForEach(items, id: \.item) { row($0) }
                }
            }
        }
        .padding(layout.value(16, 20))
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard(radius: layout.value(22, 24))
        .accessibilityElement(children: .contain)
    }

    private struct Entry {
        let item: JourneyItem
        let title: String
        let tone: GoalTone

        var isDone: Bool { tone == .enough }
    }

    /// One of the member's own that is gone: the day still counts it.
    private static var deleted: String {
        String(localized: "Deleted action", comment: "Today, a past day's card: stands for one of the member's own actions they deleted since; its name isn't kept")
    }

    private var items: [Entry] {
        func entries(_ items: [JourneyItem], _ tone: GoalTone) -> [Entry] {
            items.map { Entry(item: $0, title: daily.routine.title(of: $0) ?? Self.deleted, tone: tone) }
        }
        return entries(day.missed.filter(day.short.contains), .short) + entries(day.missed.filter { !day.short.contains($0) }, .none)
            + entries(day.done, .enough)
    }

    /// The member's own tick, still theirs to change.
    private func ticked(_ entry: Entry) -> DayTask? {
        guard case .task(let task) = entry.item, task.isTicked, canTick, daily.routine.title(of: task) != nil else { return nil }
        return task
    }

    @ViewBuilder
    private func row(_ entry: Entry) -> some View {
        let task = ticked(entry)
        let label = HStack(spacing: 7) {
            if entry.tone == .none {
                Image(systemName: "circle")
                    .font(.system(size: layout.value(16, 18), weight: .semibold))
                    .foregroundStyle(ProgressTone.faint)
                    .accessibilityHidden(true)
            } else {
                ProgressMark(kind: entry.isDone ? .reached : .missed, size: layout.value(16, 18))
            }
            Text(verbatim: entry.title)
                .goalFont(layout.value(15, 16.5), .medium)
                .foregroundStyle(entry.tone == .none ? ProgressTone.text2 : DS.silver)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.leading)
        }
        // A finger's height where a tap ticks it.
        .frame(maxWidth: .infinity, minHeight: task != nil ? 44 : layout.value(32, 36), alignment: .leading)
        .contentShape(Rectangle())
        let spoken: String = switch entry.tone {
        case .enough: String(localized: "today.state.done", defaultValue: "Done", comment: "Today's workout state: finished (not the Done button)")
        case .short: String(localized: "Missed", comment: "Eating check-in: protein well short")
        case .none: String(localized: "Not logged")
        }
        if let task {
            Button {
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { daily.setTicked(task, !entry.isDone, on: day.date) }
            } label: { label }
                .buttonStyle(ProgressPress())
                .accessibilityLabel(entry.title)
                .accessibilityValue(spoken)
                .accessibilityHint(entry.isDone ? TodayWords.markNotDone : TodayWords.markDone)
        } else {
            label
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(entry.title)
                .accessibilityValue(spoken)
        }
    }

    private var sentence: String {
        guard day.isFuture else { return String(localized: "Nothing logged this day.", comment: "Journey panel, a day before the user began or without anything logged") }
        return trains ? String(localized: "A training day on your schedule.", comment: "Journey panel, a coming training day")
            : String(localized: "Rest day on your schedule. A walk still counts, and you can train any day.", comment: "Journey panel, a coming rest day")
    }
}
