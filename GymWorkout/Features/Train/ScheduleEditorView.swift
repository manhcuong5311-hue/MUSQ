//
//  ScheduleEditorView.swift
//  GymWorkout
//
//  The training schedule, opened from the calendar button at the top of
//  Train (2026-11-27). Two ways to plan, one sheet:
//
//  - Weekly: tap the days to train (the rest are rest days, with a moon),
//    then pick a split: Full Body, Upper / Lower, Front / Back, Push / Pull
//    / Legs, the bro split, or Custom days the user names and fills with
//    muscle groups, in an order they can change.
//  - By date: a month calendar; tap a date and set it to one of the split's
//    days or to rest. Dates left alone follow the weekly days.
//
//  Big taps, little text, and the one primary action, Save schedule, at the
//  foot where the thumb is. Onboarding opens the same sheet on its Custom
//  days only (`Scope.customDays`).
//

import SwiftUI

struct ScheduleEditorView: View {
    enum Scope {
        /// Both modes, the weekdays and the split.
        case full
        /// Only a Custom split's days, for onboarding, whose own pages ask
        /// for the weekdays and the split.
        case customDays
    }

    var initial: TrainingSchedule
    /// Lower-body focus, for the built-in splits' days.
    var lowerFocus: Bool
    var experience: TrainingExperience?
    var scope: Scope
    var onSave: (TrainingSchedule) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: TrainingSchedule
    /// The draft as the sheet opened, to tell whether anything was changed.
    @State private var opened: TrainingSchedule
    /// The days Custom was filled with when it was first picked here.
    @State private var filledIn: [ScheduleDay] = []
    /// The custom day whose bin was tapped.
    @State private var deleting: ScheduleDay?
    @State private var mode: TrainingSchedule.Mode
    @State private var selectedDate: Date
    @State private var month: Date
    /// Custom days renamed in this sheet: their field shows the name as
    /// typed, never read as a built-in day of another language (2026-12-16).
    @State private var renamed: Set<UUID> = []

    private var calendar: Calendar { .current }

    /// - Parameter focusDate: opens By date on that day.
    init(initial: TrainingSchedule, lowerFocus: Bool, experience: TrainingExperience? = nil,
         focusDate: Date? = nil, scope: Scope = .full, onSave: @escaping (TrainingSchedule) -> Void) {
        self.initial = initial
        self.lowerFocus = lowerFocus
        self.experience = experience
        self.scope = scope
        self.onSave = onSave
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let day = max(today, calendar.startOfDay(for: focusDate ?? today))
        var start = initial
        if scope == .customDays, start.customDays.isEmpty {
            start.customDays = Self.seedDays(from: .pushPullLegs, lowerFocus: lowerFocus)
        }
        _draft = State(initialValue: start)
        _opened = State(initialValue: start)
        _mode = State(initialValue: focusDate != nil ? .byDate : initial.mode)
        _selectedDate = State(initialValue: day)
        _month = State(initialValue: calendar.dateInterval(of: .month, for: day)?.start ?? day)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    switch scope {
                    case .customDays:
                        customDaysSection
                    case .full:
                        modePicker
                        if mode == .weekly {
                            weekdaysSection
                            friendsWeek(weeklySchedule)
                            splitSection
                            if draft.split == .custom { customDaysSection }
                        } else {
                            monthSection
                            dateSection
                            friendsWeek(byDateSchedule)
                        }
                    }
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .dsReadable(620)
            }
            .progressGround()
            .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
            .navigationTitle(scope == .customDays ? String(localized: "Your days") : String(localized: "Schedule"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .tint(DS.silver)
        // A swipe down doesn't drop days named and filled: Cancel or Save.
        .interactiveDismissDisabled(isChanged)
        .presentationDragIndicator(.visible)
        .presentationBackground(DS.ink)
    }

    // MARK: - Save

    /// The sheet holds something Save would write. A weekday turned off and
    /// on again doesn't count, nor do the days Custom filled in for a look.
    private var isChanged: Bool {
        func compared(_ schedule: TrainingSchedule) -> TrainingSchedule {
            var schedule = schedule
            schedule.weekdays.sort()
            if schedule.split != .custom, schedule.customDays == filledIn { schedule.customDays = [] }
            return schedule
        }
        return compared(draft) != compared(opened)
    }

    /// The week this sheet counts the rotation from when it changes.
    private var thisWeekStart: Date {
        calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? calendar.startOfDay(for: Date())
    }

    /// What Save writes. A changed rotation restarts from this week, so
    /// this week reads as the preview shows it.
    private var result: TrainingSchedule {
        var schedule = draft
        schedule.weekdays = draft.weekdays.sorted()
        if scope == .full { schedule.mode = mode }
        let changed = schedule.split != initial.split || Set(schedule.weekdays) != Set(initial.weekdays)
            || schedule.customDays != initial.customDays
        if changed || schedule.anchor == nil { schedule.anchor = thisWeekStart }
        return schedule
    }

    private var canSave: Bool {
        if draft.split == .custom || scope == .customDays,
           !draft.customDays.contains(where: { !$0.groups.isEmpty }) { return false }
        // Weekly with no days is allowed: the flexible plan, where every
        // day is open and Train suggests by recovery.
        return true
    }

    private var saveBar: some View {
        TrainWideButton(title: String(localized: "Save schedule"), isLarge: true) {
            onSave(result)
            dismiss()
        }
        .disabled(!canSave)
        .opacity(canSave ? 1 : 0.45)
        .dsCTA()
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(DS.ink.ignoresSafeArea())
    }

    // MARK: - Mode

    private var modePicker: some View {
        HStack(spacing: 8) {
            modeButton(.weekly, title: String(localized: "Weekly", comment: "Schedule mode: the same days every week"),
                       symbol: "repeat")
            modeButton(.byDate, title: String(localized: "By date", comment: "Schedule mode: plan single dates"),
                       symbol: "calendar")
        }
    }

    private func modeButton(_ value: TrainingSchedule.Mode, title: String, symbol: String) -> some View {
        let isOn = mode == value
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { mode = value }
        } label: {
            // The largest text sizes have no room for the symbol.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Image(systemName: symbol)
                    Text(title)
                        .lineLimit(1)
                }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .trainFont(.title)
            .foregroundStyle(isOn ? DS.ink : DS.silver)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isOn ? DS.silver : DS.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(DS.silver.opacity(isOn ? 0 : 0.08), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: - Weekly: days

    /// Weekday numbers in the locale's week order.
    private var weekOrder: [Int] { (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 } }

    /// The split's days, as the planner and the chips use them.
    private var templateDays: [ProgramAdvisor.SplitDay] {
        let trainable = Set(PresetProvider.trainableGroups)
        return ProgramAdvisor.days(of: draft.split, lowerFocus: lowerFocus, customDays: draft.customDays)
            .map { ProgramAdvisor.SplitDay(name: $0.name, groups: $0.groups.filter(trainable.contains), id: $0.id,
                                           savedName: $0.savedName) }
            .filter { !$0.groups.isEmpty }
    }

    private var weeklySchedule: TrainingSchedule {
        var schedule = result
        schedule.mode = .weekly
        return schedule
    }

    /// The week as it repeats: a date set by hand is not its weekday's.
    private var repeatingWeek: TrainingSchedule {
        var schedule = weeklySchedule
        schedule.dated = [:]
        return schedule
    }

    /// Who trains the same on the days ahead, as this schedule stands: it
    /// follows every day and split picked above.
    private func friendsWeek(_ schedule: TrainingSchedule) -> some View {
        let days = templateDays
        return FriendsWeekList { date in
            guard case .train(let day) = ProgramAdvisor.plan(on: date, schedule: schedule, days: days, calendar: calendar) else { return [] }
            return day.groups
        }
    }

    private var weekdaysSection: some View {
        let weekly = repeatingWeek
        let days = templateDays
        return VStack(alignment: .leading, spacing: 12) {
            TrainHeading(String(localized: "Training days", comment: "Schedule: heading over the days of the week"))
            // As tall as the day with the longest plan name.
            HStack(alignment: .top, spacing: 6) {
                ForEach(Array(weekOrder.enumerated()), id: \.element) { offset, weekday in
                    let date = calendar.date(byAdding: .day, value: offset, to: thisWeekStart) ?? thisWeekStart
                    let plan = ProgramAdvisor.plan(on: date, schedule: weekly, days: days, calendar: calendar)
                    weekdayToggle(weekday, plan: plan)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            hint(draft.weekdays.isEmpty
                 ? String(localized: "No fixed days · Train suggests by recovery",
                          comment: "Under the weekday toggles when none is on: the flexible plan. Train is the tab's name")
                 : String(localized: "\(draft.weekdays.count) days · Tap to switch train / rest",
                          comment: "Under the weekday toggles, 1 or more: 3 days · Tap to switch train / rest"))
        }
    }

    /// The small line under a calendar.
    private func hint(_ text: String) -> some View {
        Text(text)
            .trainFont(.detail, digits: true)
            .foregroundStyle(ProgressTone.text2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func weekdayToggle(_ weekday: Int, plan: ProgramAdvisor.DayPlan) -> some View {
        let isOn = draft.weekdays.contains(weekday)
        let name = CalendarDayMark(plan).planName
        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                if isOn { draft.weekdays.removeAll { $0 == weekday } } else { draft.weekdays.append(weekday) }
            }
        } label: {
            VStack(spacing: 5) {
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .trainFont(.title)
                Image(systemName: isOn ? "dumbbell.fill" : "moon.fill")
                    .trainFont(.small, .semibold)
                    .opacity(isOn ? 0.8 : 0.6)
                    .frame(height: 15)
                if let name {
                    PlanName(name: name)
                        .opacity(0.85)
                }
            }
            .foregroundStyle(isOn ? DS.ink : DS.silver)
            .padding(.vertical, 10)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, minHeight: 76, maxHeight: .infinity, alignment: .top)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(isOn ? DS.silver : DS.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(DS.silver.opacity(isOn ? 0 : 0.08), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
        .accessibilityValue(isOn ? (plan.accessibilityText ?? String(localized: "Training day"))
                                 : String(localized: "Rest day"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: - Weekly: split

    private var splitSection: some View {
        let count = draft.weekdays.count
        let best = count > 0 ? ProgramAdvisor.recommendedSplit(daysPerWeek: count, experience: experience) : nil
        return VStack(alignment: .leading, spacing: 10) {
            TrainHeading(String(localized: "Split", comment: "Schedule: heading over the ways to share the muscles between the days"))
            ForEach(Self.splitOrder) { split in
                OptionCard(symbol: OnboardingQuestion.symbol(split), title: split.title,
                           detail: splitDetail(split),
                           badge: split == best ? String(localized: "Best fit", comment: "Tag on the split that suits the days a week best") : nil,
                           isSelected: draft.split == split, isEvenType: true) {
                    withAnimation(.easeOut(duration: 0.15)) { pick(split) }
                }
            }
        }
    }

    /// Full Body first, the splits by how many days they take, Custom last.
    static let splitOrder: [TrainingSplit] = [.fullBody, .upperLower, .frontBack, .pushPullLegs, .bro, .custom]

    /// The split's days by name: "Chest · Back · Legs · Shoulders · Arms".
    /// Where its title already names them ("Front / Back"), the muscles of
    /// each day instead. A lower-body focus has an order of its own, so it
    /// always shows the days.
    private func splitDetail(_ split: TrainingSplit) -> String {
        if split == .custom, !draft.customDays.contains(where: { !$0.groups.isEmpty }) {
            return String(localized: "Name your days, pick the muscles.")
        }
        if !lowerFocus, [.upperLower, .frontBack, .pushPullLegs].contains(split) {
            return OnboardingQuestion.summary(split)
        }
        let customDays = split == .custom ? draft.customDays : []
        return ProgramAdvisor.days(of: split, lowerFocus: lowerFocus, customDays: customDays)
            .map(\.name).joined(separator: " · ")
    }

    /// Custom starts from the split it replaces, so there's something to
    /// edit rather than an empty list.
    private func pick(_ split: TrainingSplit) {
        if split == .custom, draft.customDays.isEmpty {
            draft.customDays = Self.seedDays(from: draft.split == .custom ? .pushPullLegs : draft.split,
                                             lowerFocus: lowerFocus)
            filledIn = draft.customDays
        }
        draft.split = split
    }

    static func seedDays(from split: TrainingSplit, lowerFocus: Bool) -> [ScheduleDay] {
        ProgramAdvisor.days(of: split, lowerFocus: lowerFocus)
            .map { ScheduleDay(name: $0.name, groups: $0.groups.filter(PresetProvider.trainableGroups.contains),
                               splitDayID: $0.id) }
    }

    // MARK: - Custom days

    private static let maxCustomDays = 7

    private var customDaysSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            TrainHeading(String(localized: "Your days · In order", comment: "A custom split's days, in rotation order"))
            ForEach($draft.customDays) { $day in
                customDayCard($day)
            }
            if draft.customDays.count < Self.maxCustomDays {
                Button {
                    withAnimation(.easeOut(duration: 0.15)) {
                        draft.customDays.append(ScheduleDay(name: String(localized: "Day \(draft.customDays.count + 1)",
                                                                         comment: "A new custom split day: Day 4"),
                                                            groups: []))
                    }
                } label: {
                    Label("Add day", systemImage: "plus")
                        .trainFont(.title)
                        .foregroundStyle(DS.silver)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 52)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(DS.silver.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func customDayCard(_ day: Binding<ScheduleDay>) -> some View {
        let id = day.wrappedValue.id
        let index = draft.customDays.firstIndex { $0.id == id } ?? 0
        let isFirst = index == 0, isLast = index == draft.customDays.count - 1
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("\(index + 1)")
                    .trainFont(.section, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .frame(minWidth: 18, alignment: .leading)
                    .accessibilityHidden(true)
                // A seeded day shows its name in the current language; a
                // new name is the user's own, so the seeded day goes.
                TextField(String(localized: "Day name"), text: Binding(get: {
                    renamed.contains(id) ? day.wrappedValue.name : day.wrappedValue.title
                }, set: {
                    day.wrappedValue.name = $0
                    day.wrappedValue.splitDayID = nil
                    renamed.insert(id)
                }))
                    .trainFont(.section)
                    .foregroundStyle(DS.silver)
                    .submitLabel(.done)
                    .accessibilityLabel(String(localized: "Name of day \(index + 1)"))
                iconButton("chevron.up", label: String(localized: "Move up"), disabled: isFirst) { move(id, by: -1) }
                iconButton("chevron.down", label: String(localized: "Move down"), disabled: isLast) { move(id, by: 1) }
                iconButton("trash", label: String(localized: "Delete day"), disabled: draft.customDays.count <= 1) {
                    if day.wrappedValue.groups.isEmpty { delete(id) } else { deleting = day.wrappedValue }
                }
                // Clear of "move down", which it sat 4pt from.
                .padding(.leading, 10)
                .confirmationDialog(day.wrappedValue.title,
                                    isPresented: Binding(get: { deleting?.id == id }, set: { if !$0 { deleting = nil } }),
                                    titleVisibility: .visible) {
                    Button("Delete day", role: .destructive) { delete(id) }
                }
            }
            LazyVGrid(columns: chipColumns(PresetProvider.trainableGroups.map(\.title), least: 100), spacing: 8) {
                ForEach(PresetProvider.trainableGroups) { group in
                    let isOn = day.wrappedValue.groups.contains(group)
                    BigChip(title: group.title, isOn: isOn, isOnCard: true) {
                        if isOn { day.wrappedValue.groups.removeAll { $0 == group } } else { day.wrappedValue.groups.append(group) }
                    }
                }
            }
        }
        .padding(14)
        .trainCard()
    }

    /// As many chips side by side as fit, each wide enough for the longest
    /// word among the names.
    private func chipColumns(_ names: [String], least: CGFloat) -> [GridItem] {
        let word = TrainType.body.longestWord(in: names, .semibold, regular: layout.isRegular, typeSize: typeSize)
        return [GridItem(.adaptive(minimum: max(least, word + 2 * BigChip.inset + 1)), spacing: 8)]
    }

    private func iconButton(_ symbol: String, label: String, disabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DS.silver.opacity(disabled ? 0.2 : 0.75))
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityLabel(label)
    }

    private func delete(_ id: UUID) {
        withAnimation(.easeOut(duration: 0.15)) { draft.customDays.removeAll { $0.id == id } }
    }

    private func move(_ id: UUID, by offset: Int) {
        guard let from = draft.customDays.firstIndex(where: { $0.id == id }) else { return }
        let to = from + offset
        guard draft.customDays.indices.contains(to) else { return }
        withAnimation(.easeOut(duration: 0.18)) { draft.customDays.swapAt(from, to) }
    }

    // MARK: - By date: month

    /// This month and the five after it.
    private var monthRange: ClosedRange<Date> {
        let first = calendar.dateInterval(of: .month, for: Date())?.start ?? Date()
        let last = calendar.date(byAdding: .month, value: 5, to: first) ?? first
        return first...last
    }

    private var byDateSchedule: TrainingSchedule {
        var schedule = result
        schedule.mode = .byDate
        return schedule
    }

    /// "December 2026", "Tháng 12 năm 2026": a heading, so it opens with a
    /// capital in Vietnamese too, which the system's own form leaves out.
    private var monthTitle: String {
        let title = month.formatted(.dateTime.month(.wide).year().sentenceStart)
        return title.prefix(1).uppercased(with: Locale(identifier: AppLanguage.tag)) + title.dropFirst()
    }

    private var monthSection: some View {
        let today = calendar.startOfDay(for: Date())
        let schedule = byDateSchedule
        let days = templateDays
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                iconButton("chevron.left", label: String(localized: "Previous month"),
                           disabled: month <= monthRange.lowerBound) { shiftMonth(-1) }
                Spacer()
                Text(monthTitle)
                    .trainFont(.section, digits: true)
                    .foregroundStyle(DS.silver)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                iconButton("chevron.right", label: String(localized: "Next month"),
                           disabled: month >= monthRange.upperBound) { shiftMonth(1) }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                ForEach(Array(weekOrder.enumerated()), id: \.offset) { _, weekday in
                    Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .trainFont(.small, .medium)
                        .foregroundStyle(ProgressTone.text2)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                ForEach(monthCells(), id: \.offset) { item in
                    if let date = item.element {
                        let plan = ProgramAdvisor.plan(on: date, schedule: schedule, days: days, calendar: calendar)
                        dateCell(date, plan: plan, isPast: date < today,
                                 isSet: schedule.dated[TrainingSchedule.key(for: date, calendar: calendar)] != nil)
                    } else {
                        Color.clear.frame(height: 54).accessibilityHidden(true)
                    }
                }
            }
            hint(String(localized: "Days you don't set follow your week", comment: "Under the By date calendar"))
        }
    }

    private func shiftMonth(_ offset: Int) {
        guard let next = calendar.date(byAdding: .month, value: offset, to: month) else { return }
        withAnimation(.easeOut(duration: 0.18)) {
            month = min(max(next, monthRange.lowerBound), monthRange.upperBound)
        }
    }

    /// The month's dates in week rows, nil for the blanks before the 1st.
    private func monthCells() -> [EnumeratedSequence<[Date?]>.Element] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        let leading = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading)
        var day = interval.start
        while day < interval.end {
            cells.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = calendar.startOfDay(for: next)
        }
        return Array(cells.enumerated())
    }

    private func dateCell(_ date: Date, plan: ProgramAdvisor.DayPlan, isPast: Bool, isSet: Bool) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let mark = CalendarDayMark(plan)
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { selectedDate = date }
        } label: {
            VStack(spacing: 2) {
                Text(date.dayNumber)
                    .trainFont(.title, isSelected ? .semibold : .regular, digits: true)
                Group {
                    if mark == .rest {
                        Image(systemName: "moon.fill")
                            .trainFont(.tiny)
                    } else if let name = mark.planName {
                        PlanName(name: name)
                    }
                }
                .opacity(0.85)
            }
            .foregroundStyle(isSelected ? DS.ink : DS.silver)
            .padding(.vertical, 7)
            .padding(.horizontal, 1)
            .frame(maxWidth: .infinity, minHeight: 54, maxHeight: .infinity, alignment: .top)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? DS.silver : DS.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                // A date set by hand is outlined.
                .strokeBorder(DS.silver.opacity(isSet && !isSelected ? 0.55 : 0.07), lineWidth: 1))
            .opacity(isPast ? 0.3 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isPast)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(mark.accessibilityText ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - By date: the picked date

    private var dateSection: some View {
        let key = TrainingSchedule.key(for: selectedDate, calendar: calendar)
        let current = draft.dated[key]
        return VStack(alignment: .leading, spacing: 12) {
            TrainHeading(selectedDate.formatted(.dateTime.weekday(.wide).day().month(.wide).sentenceStart))
            LazyVGrid(columns: chipColumns(templateDays.map(\.name), least: 104 * max(1, typeSize.goalScale)), spacing: 8) {
                BigChip(title: String(localized: "Auto", comment: "A date that follows the weekly schedule"),
                        symbol: "arrow.triangle.2.circlepath", isOn: current == nil) {
                    draft.dated[key] = nil
                }
                BigChip(title: String(localized: "Rest", comment: "Set a date as a rest day"),
                        symbol: "moon.fill", isOn: current?.isRest == true) {
                    draft.dated[key] = .rest
                }
                ForEach(Array(templateDays.enumerated()), id: \.offset) { _, day in
                    let isOn = current.map { !$0.isRest && $0.title == day.name && $0.groups == day.groups } ?? false
                    BigChip(title: day.name, isOn: isOn) {
                        // A custom day read in another language saves its
                        // own name, as before (2026-12-16).
                        draft.dated[key] = DatedPlan(isRest: false, name: day.savedName ?? day.name,
                                                     groups: day.groups, splitDayID: day.id)
                    }
                }
                // A date set from a day the split no longer has as it was
                // (its groups changed since): shown as set, under its name.
                if let current, !current.isRest, !current.groups.isEmpty,
                   !templateDays.contains(where: { $0.name == current.title && $0.groups == current.groups }) {
                    BigChip(title: current.title ?? String(localized: "schedule.date.setByHand", defaultValue: "Custom",
                                                                comment: "Schedule: the chip of a date whose muscles were picked by hand and have no name"),
                            isOn: true) {}
                        .accessibilityHint(String(localized: "Set before the split's days changed",
                                                  comment: "VoiceOver hint on a stale date chip"))
                }
            }
        }
    }
}

extension CalendarDayMark {
    init(_ plan: ProgramAdvisor.DayPlan) {
        switch plan {
        case .train(let day): self = .train(day.name)
        case .rest: self = .rest
        case .open: self = .none
        }
    }
}

extension ProgramAdvisor.DayPlan {
    var accessibilityText: String? { CalendarDayMark(self).accessibilityText }
}

/// A large toggle: filled when on. At least 48pt tall for the thumb.
private struct BigChip: View {
    var title: String
    var symbol: String? = nil
    var isOn: Bool
    /// On a white card, where a chip not chosen is grey.
    var isOnCard = false
    var action: () -> Void

    static let inset: CGFloat = 8

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.12)) { action() }
        } label: {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol).imageScale(.small)
                }
                // A long name takes a second line, never smaller letters.
                Text(title)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .trainFont(.body, .semibold)
            .foregroundStyle(isOn ? DS.ink : DS.silver)
            .padding(.horizontal, Self.inset)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 48, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(isOn ? DS.silver : isOnCard ? DS.silver.opacity(0.06) : DS.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(DS.silver.opacity(isOn ? 0 : 0.1), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
