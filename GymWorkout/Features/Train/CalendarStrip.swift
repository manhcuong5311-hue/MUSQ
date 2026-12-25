//
//  CalendarStrip.swift
//  GymWorkout
//
//  Compact horizontal day picker at the top of Train. Three weeks back and a
//  week ahead; today is outlined, the selected day is filled, and days with
//  logged sets carry a small green dot. The iPad's two-pane Train lays the same
//  days out as a month-style grid instead (`CalendarGrid`), which doubles as
//  a glance at three weeks of training.
//
//  Since the schedule editor (2026-11-27) today and the days ahead also
//  show the plan: the day's name, or a moon on a rest day. A logged dot wins
//  over the plan. Long-press a day from today on (or use its accessibility
//  action) to plan it in the editor. Until 2026-12-24 the name was 7 pt
//  capitals, cut to initials past nine letters; now it is a readable size and
//  takes a second line instead (`PlanName`).
//

import SwiftUI

/// What the schedule holds for a day, as the calendar shows it.
enum CalendarDayMark: Hashable {
    case none
    case rest
    /// The day's name, e.g. "Push".
    case train(String)

    /// The training day's name, nil on any other day or without one.
    var planName: String? {
        guard case .train(let name) = self else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Read after the date by VoiceOver.
    var accessibilityText: String? {
        switch self {
        case .none: return nil
        case .rest: return String(localized: "Rest day")
        case .train(let name):
            return name.isEmpty ? String(localized: "Training day")
                : String(localized: "Plan: \(name)", comment: "The day's planned split day: Plan: Push")
        }
    }
}

struct CalendarStrip: View {
    @Binding var selection: Date
    /// Start-of-day dates that get the completion dot.
    var markedDays: Set<Date>
    /// The schedule's plan for a day; only asked for today and later.
    var plan: (Date) -> CalendarDayMark = { _ in .none }
    /// Opens the schedule editor on a day, from today on. Nil hides it.
    var onPlanDay: ((Date) -> Void)? = nil
    /// Friends who train the same that day; only asked for today and later.
    var friends: (Date) -> [FriendPresence] = { _ in [] }

    /// The days either side of today that can be picked, in both the strip
    /// and the grid.
    static let range = -21...7

    @Environment(\.dsLayout) private var layout

    private let days: [Date] = {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return CalendarStrip.range.map { calendar.startOfDay($0, from: today) }
    }()

    var body: some View {
        let today = Calendar.current.startOfDay(for: Date())
        let beside = Dictionary(uniqueKeysWithValues: days.filter { $0 >= today }.map { ($0, friends($0)) })
        let hasFriends = beside.values.contains { !$0.isEmpty }
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: layout.isRegular ? 8 : 6) {
                    ForEach(days, id: \.self) { day in
                        let upcoming = day >= today
                        DayChip(
                            day: day,
                            isSelected: Calendar.current.isDate(day, inSameDayAs: selection),
                            isToday: Calendar.current.isDateInToday(day),
                            isMarked: markedDays.contains(day),
                            mark: upcoming ? plan(day) : .none,
                            friends: beside[day] ?? [],
                            hasFriendsRow: hasFriends,
                            onPlan: upcoming ? onPlanDay.map { open -> () -> Void in { open(day) } } : nil
                        ) {
                            withAnimation(.easeOut(duration: 0.18)) { selection = day }
                        }
                        .id(day)
                    }
                }
                // Every chip as tall as the tallest, whose plan has a name
                // on two lines.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, layout.gutter)
            }
            .onAppear { proxy.scrollTo(Calendar.current.startOfDay(for: selection), anchor: .center) }
            .modifier(PadKeepsSelectionInView(selection: $selection, proxy: proxy))
        }
    }
}

/// iPad only; the phone's strip neither measures nor follows the selection.
private struct PadKeepsSelectionInView: ViewModifier {
    @Binding var selection: Date
    var proxy: ScrollViewProxy

    func body(content: Content) -> some View {
        if DS.isPad {
            content
                // An iPad window rotates and resizes under the strip (Split
                // View, Stage Manager), which would leave the selection off to
                // one side or out of sight.
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { _ in
                    proxy.scrollTo(Calendar.current.startOfDay(for: selection), anchor: .center)
                }
                // The arrow keys can pick a day that's scrolled out of view;
                // bring it in, moving no further than that.
                .onChange(of: selection) { _, day in
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo(Calendar.current.startOfDay(for: day))
                    }
                }
        } else {
            content
        }
    }
}

/// The strip's days as a grid of whole weeks, for the iPad's Today pane: a
/// row per week from the locale's first weekday, with the days outside the
/// range left blank. Days of a month other than the selected day's are
/// dimmed, as a wall calendar does, so the numbers can't be misread across
/// the month's turn.
struct CalendarGrid: View {
    @Binding var selection: Date
    var markedDays: Set<Date>
    var plan: (Date) -> CalendarDayMark = { _ in .none }
    var onPlanDay: ((Date) -> Void)? = nil
    var friends: (Date) -> [FriendPresence] = { _ in [] }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let selected = calendar.startOfDay(for: selection)

        VStack(alignment: .leading, spacing: 12) {
            header(selected: selected, today: today)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(weekdaySymbols(calendar).enumerated()), id: \.offset) { _, symbol in
                    Text(symbol.sentenceStart)
                        .trainFont(.small)
                        .foregroundStyle(ProgressTone.text3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 2)
                        .accessibilityHidden(true)
                }
                ForEach(cells(calendar, today: today, selected: selected), id: \.date) { cell in
                    if cell.inRange {
                        DayChip(
                            day: cell.date,
                            isSelected: cell.date == selected,
                            isToday: cell.date == today,
                            isMarked: markedDays.contains(cell.date),
                            mark: cell.date >= today ? plan(cell.date) : .none,
                            friends: cell.date >= today ? friends(cell.date) : [],
                            onPlan: cell.date >= today ? onPlanDay.map { open -> () -> Void in { open(cell.date) } } : nil,
                            kind: .cell(dimmed: !calendar.isDate(cell.date, equalTo: selected, toGranularity: .month))
                        ) {
                            withAnimation(.easeOut(duration: 0.18)) { selection = cell.date }
                        }
                    } else {
                        Color.clear
                            .frame(minHeight: DayChip.cellHeight)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    /// "December 2026", the year dimmed. English and Vietnamese keep the
    /// month, a space, then the year; other languages take the order of
    /// their own date format (2026-12-15), the year still dimmed.
    private func monthTitle(_ date: Date) -> Text {
        if AppLanguage.isReviewed {
            return Text(date.formatted(.dateTime.month(.wide)))
                .foregroundStyle(DS.silver)
                + Text(" " + date.formatted(.dateTime.year()))
                .foregroundStyle(ProgressTone.text3)
        }
        var title = date.formatted(.dateTime.month(.wide).year().sentenceStart.attributedStyle)
        title.replaceAttributes(AttributeContainer.dateField(.year),
                                with: AttributeContainer.foregroundColor(ProgressTone.text3))
        return Text(title).foregroundStyle(DS.silver)
    }

    /// The selected day's month, and a way back to today once off it.
    private func header(selected: Date, today: Date) -> some View {
        HStack(alignment: .firstTextBaseline) {
            monthTitle(selected)
                .trainFont(.section)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button {
                withAnimation(.easeOut(duration: 0.18)) { selection = today }
            } label: {
                Text("Today")
                    .trainFont(.detail, .semibold)
                    .foregroundStyle(DS.silver)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(DS.silver.opacity(0.07)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .dsHover(.highlight)
            // Kept in place while hidden, so the header never shifts.
            .opacity(selected == today ? 0 : 1)
            .disabled(selected == today)
            .accessibilityHidden(selected == today)
        }
    }

    /// Short weekday names, starting from the locale's first weekday.
    private func weekdaySymbols(_ calendar: Calendar) -> [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private struct Cell {
        var date: Date
        var inRange: Bool
    }

    /// Whole weeks from the one holding the first day of the range to the
    /// one holding its last. A first week the range only clips the end of
    /// would be a row of blanks, so the grid starts a week later instead,
    /// unless the selected day is in it.
    private func cells(_ calendar: Calendar, today: Date, selected: Date) -> [Cell] {
        let range = CalendarStrip.range
        let first = calendar.startOfDay(range.lowerBound, from: today)
        let last = calendar.startOfDay(range.upperBound, from: today)
        guard var start = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
              let end = calendar.dateInterval(of: .weekOfYear, for: last)?.end else { return [] }
        let next = calendar.startOfDay(7, from: start)
        if start < first, calendar.days(from: first, to: next) < 4, selected >= next {
            start = next
        }
        var cells: [Cell] = []
        var day = start
        while day < end {
            cells.append(Cell(date: day, inRange: day >= first && day <= last))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = calendar.startOfDay(for: next)
        }
        return cells
    }
}

private struct DayChip: View {
    /// The strip's chip names its weekday; a grid cell sits under a header
    /// that already does, and may be dimmed as another month's.
    enum Kind: Equatable {
        case strip
        case cell(dimmed: Bool)
    }

    /// A grid cell's least height; its width is the column's.
    static let cellHeight: CGFloat = 52

    var day: Date
    var isSelected: Bool
    var isToday: Bool
    var isMarked: Bool
    var mark: CalendarDayMark = .none
    /// Friends who train the same that day.
    var friends: [FriendPresence] = []
    /// Some day of the strip has friends: every chip keeps their row, so
    /// the strip stays level.
    var hasFriendsRow = false
    /// Opens the schedule editor on this day; nil for a past day.
    var onPlan: (() -> Void)? = nil
    var kind: Kind = .strip
    var action: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            switch kind {
            case .strip: chip
            case .cell(let dimmed): cell(dimmed: dimmed)
            }
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 13)
        .modifier(PlanDayMenu(onPlan: onPlan))
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(L10n.labelList([isToday ? String(localized: "Today") : nil,
                                            isMarked ? String(localized: "Workout logged") : nil,
                                            mark.accessibilityText,
                                            friends.isEmpty ? nil : FriendPresenceText.accessibility(friends)]
            .compactMap { $0 }))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var chip: some View {
        VStack(spacing: 4) {
            Text(day.formatted(.dateTime.weekday(.abbreviated)).sentenceStart)
                .trainFont(.small, .medium)
                .foregroundStyle(isSelected ? DS.ink.opacity(0.75) : isToday ? DS.silver : ProgressTone.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            number
            markRow
            if hasFriendsRow { faces(ground: isSelected ? DS.silver : DS.surfaceRaised) }
        }
        .padding(.horizontal, 2)
        // Wider with larger letters, so a weekday or a plan's name still fits.
        .frame(width: layout.value(48, 54) * max(1, min(typeSize.goalScale, 1.4)))
        .padding(.top, layout.value(8, 10))
        .padding(.bottom, layout.value(7, 9))
        .frame(maxHeight: .infinity, alignment: .top)
        .background(ground)
        .overlay(outline)
        .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    /// Friends' faces on a line of their own, its height kept without any:
    /// three at most, the day's own line says how many.
    private func faces(ground: Color) -> some View {
        FriendPresenceStack(people: Array(friends.prefix(3)), size: 14, showsState: false, ground: ground)
            .padding(.vertical, -3)
            .frame(height: 14)
    }

    private func cell(dimmed: Bool) -> some View {
        VStack(spacing: 3) {
            number
            markRow
        }
        .padding(.top, 7)
        .padding(.bottom, 5)
        .padding(.horizontal, 2)
        // Another month's day reads as such until it's picked.
        .opacity(dimmed && !isSelected ? 0.45 : 1)
        .frame(maxWidth: .infinity, minHeight: Self.cellHeight, maxHeight: .infinity, alignment: .top)
        .background(ground)
        .overlay(outline)
        // Half over the lower edge: a cell has no room for a third line.
        .overlay(alignment: .bottom) { faces(ground: DS.surface).offset(y: 7) }
        .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private var number: some View {
        Text(day.dayNumber)
            .trainFont(.section, isToday || isSelected ? .semibold : .regular)
            .foregroundStyle(isSelected ? DS.ink : DS.silver)
    }

    /// The logged dot, else the plan: a moon on a rest day, the day's name
    /// on a training day.
    private var markRow: some View {
        let tint = isSelected ? DS.ink.opacity(0.75) : ProgressTone.text2
        return ZStack(alignment: .top) {
            // One line of the plan's type, whatever the day holds.
            Text(verbatim: " ").trainFont(.tiny).hidden()
            if isMarked {
                dot.frame(height: 12)
            } else if mark == .rest {
                Image(systemName: "moon.fill")
                    .trainFont(.tiny)
                    .foregroundStyle(tint)
            } else if let name = mark.planName {
                PlanName(name: name)
                    .foregroundStyle(tint)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var dot: some View {
        Circle()
            .fill(ProgressTone.reached)
            .frame(width: 5.5, height: 5.5)
    }

    /// The strip's chips float on the page, the grid's cells lie on a white
    /// pane.
    private var ground: some View {
        RoundedRectangle(cornerRadius: 13, style: .continuous)
            .fill(isSelected ? DS.silver : kind == .strip ? ProgressTone.glass : DS.silver.opacity(0.04))
    }

    private var outline: some View {
        RoundedRectangle(cornerRadius: 13, style: .continuous)
            .strokeBorder(isToday && !isSelected ? DS.silver.opacity(0.45) : DS.silver.opacity(0.07),
                          lineWidth: 1)
    }
}

/// A plan's name across a day of the calendar, always at the one size: on one
/// line where it fits, else on two, broken between words ("Full / Body A") or
/// where its language breaks a long word ("Unter- / körper"), and as initials
/// only when neither fits.
struct PlanName: View {
    let name: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            lines([name])
            lines(Self.atSpace(name))
            lines(Self.insideWord(name))
            lines([Self.initials(name)])
        }
    }

    private func lines(_ texts: [String]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(texts.enumerated()), id: \.offset) { _, text in
                Text(verbatim: text)
                    .trainFont(.tiny)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }

    /// Two lines as even as the words allow.
    static func atSpace(_ name: String) -> [String] {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.count > 1 else { return [name] }
        let halves = (1..<words.count).map { cut in
            [words[..<cut].joined(separator: " "), words[cut...].joined(separator: " ")]
        }
        return halves.min { longest($0) < longest($1) } ?? [name]
    }

    /// Two lines with a hyphen where the language allows one, as even as can be.
    static func insideWord(_ name: String) -> [String] {
        let text = name as NSString
        let locale = Locale(identifier: AppLanguage.tag) as CFLocale
        var halves: [[String]] = []
        var index = text.length
        while index > 1 {
            let cut = CFStringGetHyphenationLocationBeforeIndex(text as CFString, index, CFRange(location: 0, length: text.length),
                                                                0, locale, nil)
            guard cut > 0, cut < index else { break }
            halves.append([text.substring(to: cut) + "-", text.substring(from: cut)])
            index = cut
        }
        return halves.min { longest($0) < longest($1) } ?? [name]
    }

    static func initials(_ name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        return words.count > 1 ? words.compactMap(\.first).map(String.init).joined().uppercased()
            : name.count > 3 ? name.prefix(3) + "." : name
    }

    private static func longest(_ lines: [String]) -> Int { lines.map(\.count).max() ?? 0 }
}

/// A day from today on can be planned from its chip: a long press opens a
/// menu with one item, also offered to VoiceOver as an action.
private struct PlanDayMenu: ViewModifier {
    var onPlan: (() -> Void)?

    func body(content: Content) -> some View {
        if let onPlan {
            content
                .contextMenu {
                    Button(action: onPlan) {
                        Label("Plan this day", systemImage: "calendar.badge.plus")
                    }
                }
                .accessibilityAction(named: Text("Plan this day"), onPlan)
        } else {
            content
        }
    }
}
