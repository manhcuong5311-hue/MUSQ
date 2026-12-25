//
//  TrainView.swift
//  GymWorkout
//
//  Tab 1. Open the app and see: the day, what's suggested, what's still
//  recovering, what has gone longest without training, and the workout in
//  progress. Every group stays tappable.
//
//  On iPad the same day reads at iPad scale. A regular column (portrait, a
//  Split View) keeps the phone's single scroll with larger type, the planned
//  groups side by side and wider card grids. A wide one splits into a Today
//  pane (the calendar as a grid and the workout in progress, at phone width)
//  beside the muscle groups. The phone keeps its own tree untouched.
//
//  The user's schedule (2026-11-27, `ScheduleEditorView`, the calendar
//  button top right) decides what's recommended: a planned day suggests its
//  own groups, recovering ones flagged on their cards; a rest day shows a
//  calm rest card with Train anyway; a day with nothing set falls back to
//  the recovery-based planner, as before.
//
//  2026-12-24 (owner's pick "B"): Today's pale green top, white cards, a
//  green edge on a group ready to train and an orange one on a group that
//  isn't (`MuscleCardState.tint`). The yellow edge for "done this round",
//  the legend and the card colours in Profile went with it.
//
//  2026-11-29 (owner-approved motion, `MotionKit`): an exercise's sets and
//  its 3D trainer zoom out of the exercise's row; a set that beats every
//  earlier one plays a light burst of confetti over the tab; finishing the
//  workout pops its mark.
//

import StoreKit
import SwiftUI

struct TrainView: View {
    @Binding var tab: AppTab

    @Environment(WorkoutStore.self) private var store
    @Environment(Ads.self) private var ads
    @Environment(Paywall.self) private var paywall
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var router = TrainRouter()
    /// The stack's zoom (2026-11-29, `MotionKit`): an exercise's sets and
    /// its 3D trainer open out of the exercise's row on the group's list.
    @Namespace private var zoomSpace
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())
    /// Complete Workout was tapped with sets still to do.
    @State private var asksToFinish = false
    /// The day the screen last took for today, so a return after midnight
    /// can tell the day has changed under it.
    @State private var today = Calendar.current.startOfDay(for: Date())
    @State private var infoGroup: MuscleGroup?
    /// The card whose recovery popover is open, in a regular-width iPad
    /// window. Chosen at tap time, so `infoGroup`'s sheet stays the phone's.
    @State private var popoverGroup: MuscleGroup?
    /// iPad wide: the Today pane's content height, so the pane hugs a short
    /// day instead of standing a near-empty card the window's full height.
    @State private var todayContentHeight: CGFloat?
    /// The schedule editor, open on a date when it came from the calendar.
    @State private var scheduleRequest: ScheduleRequest?
    /// Rest days the user chose to train anyway, this launch.
    @State private var trainAnywayDays: Set<Date> = []

    /// The phone's cards: two to a row, one from the text size where a name
    /// ("Hamstrings") is wider than half a phone leaves it.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize >= .xxLarge ? 1 : 2)
    }
    private var calendar: Calendar { .current }
    private var isToday: Bool { calendar.isDateInToday(selectedDay) }
    private var isPast: Bool { selectedDay < calendar.startOfDay(for: Date()) }

    /// The moment recovery is judged at: now for today, the same time of day
    /// on another selected day.
    private var referenceTime: Date {
        isToday ? Date() : selectedDay.addingTimeInterval(Date().timeIntervalSince(calendar.startOfDay(for: Date())))
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            ZStack {
                ProgressGround().ignoresSafeArea()

                if layout.isWide {
                    wideDashboard
                } else if layout.isRegular {
                    regularColumn
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 0) {
                            header
                            CalendarStrip(selection: $selectedDay, markedDays: store.trainedDays,
                                          plan: calendarMark, onPlanDay: planDayAction, friends: calendarFriends)
                                .padding(.top, 16)
                            friendsSection
                                .padding(.horizontal, DS.Metric.gutter)
                            content
                        }
                        .padding(.top, 22)
                        .padding(.bottom, 24)
                    }
                    .modifier(ScrolledUnderClock())
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBarView(selection: $tab)
            }
            .background { dayShortcuts }
            .trainDestinations()
            .toolbar(.hidden, for: .navigationBar)
        }
        .environment(router)
        .zoomScope(zoomSpace)
        // A new record's confetti, over the list and every page pushed on
        // it (2026-11-29, `SetLogging.celebrateRecord`).
        .confettiHost()
        .tint(DS.silver)
        .sheet(item: $infoGroup) { group in
            if let record = store.recoveryRecords(at: referenceTime)[group] {
                RecoveryInfoSheet(
                    group: group,
                    record: record,
                    onViewExercises: { router.push(.preset(group, day: selectedDay)) },
                    onTrainAnyway: {
                        planAnyway(group)
                        router.push(.preset(group, day: selectedDay))
                    }
                )
            }
        }
        .sheet(item: $scheduleRequest) { request in
            ScheduleEditorView(initial: ProgramAdvisor.editableSchedule(for: store.profile, experience: store.experience),
                               lowerFocus: ProgramAdvisor.isLowerFocused(store.profile),
                               experience: store.experience,
                               focusDate: request.date) { schedule in
                store.profile?.apply(schedule)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { followNewDay() }
        }
        // The workout player over the tab (2026-12-24) held the day.
        .onChange(of: WorkoutPlayer.shared.isOpen) { _, isOpen in
            if !isOpen { followNewDay() }
        }
        .onChange(of: WorkoutPlayer.shared.completions) { router.path = [] }
        // Posted at midnight while the app is open, and on wake when the
        // phone slept through it.
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                followNewDay()
            }
        }
    }

    /// Once midnight has passed, moves the selection to the new today if it
    /// was on the old one, so new sets aren't logged to yesterday. A day the
    /// user picked on purpose stays picked, and so does a workout still going.
    private func followNewDay() {
        let now = calendar.startOfDay(for: Date())
        guard now != today, !WorkoutPlayer.shared.isOpen else { return }
        if calendar.isDate(selectedDay, inSameDayAs: today) {
            if let going = LiveActivityManager.shared.liveSession(), going.day == selectedDay, going.hasCompletedSets { return }
            selectedDay = now
        }
        today = now
    }

    // MARK: - Header

    /// A hello by name, then a line about the day picked below (see
    /// `GreetingHeader`). The tab bar already says this is Train.
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            GreetingHeader(greeting: greeting())
            scheduleButton
        }
        .padding(.horizontal, DS.Metric.gutter)
    }

    // MARK: - Schedule

    /// Which editor to open: on a date, from the calendar, or as it was.
    private struct ScheduleRequest: Identifiable {
        let id = UUID()
        var date: Date?
    }

    /// The calendar button, top right. Only with a profile to save into.
    @ViewBuilder
    private var scheduleButton: some View {
        if store.profile != nil {
            Button {
                scheduleRequest = ScheduleRequest(date: nil)
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: layout.isRegular ? 19 : 17, weight: .semibold))
                    .foregroundStyle(DS.silver)
                    .frame(width: 44, height: 44)
                    .trainFloat(in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .dsHover(.highlight, radius: 22)
            .accessibilityLabel(String(localized: "Schedule"))
            .accessibilityHint(String(localized: "Pick training days, rest days and the split"))
        }
    }

    /// Opens the editor on a day: from a calendar chip's long press, or the
    /// selected day's plan line.
    private var planDayAction: ((Date) -> Void)? {
        guard store.profile != nil else { return nil }
        return { day in scheduleRequest = ScheduleRequest(date: day) }
    }

    /// "Plan" at the end of the first heading, today or on a day ahead: opens the editor
    /// on that date, to set it to rest or to another day.
    @ViewBuilder
    private var planDayButton: some View {
        if !isPast, let action = planDayAction {
            Button {
                action(calendar.startOfDay(for: selectedDay))
            } label: {
                Label("Plan", systemImage: "calendar.badge.plus")
                    .trainFont(.detail, .semibold)
                    .foregroundStyle(DS.silver)
                    .fixedSize()
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .trainFloat(in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Plan this day"))
        }
    }

    /// The schedule's plan for a calendar day.
    private func calendarMark(_ day: Date) -> CalendarDayMark {
        CalendarDayMark(ProgramAdvisor.plan(on: day, profile: store.profile, calendar: calendar))
    }

    // MARK: - Friends

    /// What the member trains on a day, for who trains the same.
    private func myGroups(on day: Date) -> [MuscleGroup] {
        FriendsTrainingSnapshot.groups(on: day, sessions: store.sessions, profile: store.profile, calendar: calendar)
    }

    private func calendarFriends(_ day: Date) -> [FriendPresence] {
        FriendsTrainingService.shared.presence(on: day, groups: myGroups(on: day))
    }

    /// The one-time question, then who trains that day too.
    @ViewBuilder
    private var friendsSection: some View {
        if !isPast {
            if isToday {
                FriendsTrainingAsk()
                    .padding(.top, 16)
            }
            FriendsDayLine(day: selectedDay, mine: myGroups(on: selectedDay))
                .padding(.top, 16)
        }
    }

    /// What the schedule holds for the selected day. A past day is a log, and
    /// a rest day turns open once the user trains anyway or has already
    /// planned something on it.
    private var dayPlan: ProgramAdvisor.DayPlan {
        guard !isPast else { return .open }
        let plan = ProgramAdvisor.plan(on: selectedDay, profile: store.profile, calendar: calendar)
        if plan == .rest {
            let day = calendar.startOfDay(for: selectedDay)
            let planned = !(store.session(on: selectedDay)?.exercises.isEmpty ?? true)
            if planned || trainAnywayDays.contains(day) { return .open }
        }
        return plan
    }

    /// What the recommendation suggests: the scheduled day's groups, none on
    /// a rest day, else the recovery planner's pick.
    private func suggestedGroups(planned: [MuscleGroup], records: [MuscleGroup: MuscleTrainingRecord]) -> [MuscleGroup] {
        let planner = TrainingPlanner(records: records, now: referenceTime,
                                      rotation: ProgramAdvisor.rotation(for: store.profile))
        switch dayPlan {
        case .train(let day): return planner.recommended(scheduled: day.groups, planned: planned)
        case .rest: return []
        case .open: return planner.recommended(planned: planned).filter { !planned.contains($0) }
        }
    }

    private var isRestDay: Bool { dayPlan == .rest }

    /// A rest day the user picked: a moon, two words, and the way out.
    private func restCard(large: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: large ? 16 : 14) {
            HStack(spacing: 14) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: large ? 26 : 22, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.8))
                    .frame(width: large ? 52 : 46, height: large ? 52 : 46)
                    .background(Circle().fill(DS.silver.opacity(0.06)))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Rest day")
                        .trainFont(.section)
                        .foregroundStyle(DS.silver)
                    Text("Muscles grow while you rest.")
                        .trainFont(.detail)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            TrainWideButton(title: String(localized: "Train anyway"), prominent: false) {
                withAnimation(.easeOut(duration: 0.2)) {
                    _ = trainAnywayDays.insert(calendar.startOfDay(for: selectedDay))
                }
            }
        }
        .padding(large ? 20 : 16)
        .trainCard()
    }

    /// - Parameter roomy: an iPad header, wide enough for a longer name.
    private func greeting(roomy: Bool = false) -> Greeting {
        let planned = store.session(on: selectedDay)?.groups ?? []
        // What the planner would suggest for that day, as a title to name
        // in a label slot ("Next up: Push day"); a past day is a log, so it
        // suggests nothing. A scheduled day names itself; a rest day names
        // nothing.
        let next: String?
        switch dayPlan {
        case .train(let day): next = day.name.isEmpty ? nil : day.dayTitle
        case .rest: next = nil
        case .open:
            let suggested = isPast ? [] : TrainingPlanner(records: store.recoveryRecords(at: referenceTime),
                                                          now: referenceTime,
                                                          rotation: ProgramAdvisor.rotation(for: store.profile))
                .recommended(planned: planned)
            next = splitDay(for: suggested)?.dayTitle
        }
        return Greeting(name: store.profile?.name, sessions: store.sessions,
                        selected: selectedDay, next: next, roomy: roomy)
    }

    /// The split's day a suggestion comes from: the one sharing most groups.
    private func splitDay(for groups: [MuscleGroup]) -> ProgramAdvisor.SplitDay? {
        guard !groups.isEmpty else { return nil }
        return ProgramAdvisor.days(for: store.profile)
            .max { $0.groups.filter(groups.contains).count < $1.groups.filter(groups.contains).count }
    }

    // MARK: - Headings

    /// The picked day, unless it's today: beside the first heading, as the
    /// calendar's row may have been scrolled away from it.
    private var dayNote: String? {
        isToday ? nil : selectedDay.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).sentenceStart)
    }

    /// A section's heading. The first one under the calendar (`leads`) also
    /// says which day it is and, on the phone, holds what's set for the
    /// whole day. Until 2026-12-24 a heading of its own stood above it,
    /// saying the same thing twice more ("TODAY", "Recommended Workout",
    /// "RECOMMENDED TODAY · LOWER").
    private func heading(_ title: String, note: String? = nil, leads: Bool = false) -> some View {
        let notes = [leads ? dayNote : nil, note].compactMap { $0 }
        return TrainHeading(title: title, note: notes.isEmpty ? nil : notes.joined(separator: " · ")) {
            if leads, !layout.isRegular, !isPast {
                HStack(spacing: 8) {
                    if isToday { FriendsTodayMenu() }
                    planDayButton
                }
            }
        }
    }

    /// The day's own heading, where there's no section to carry it: over a
    /// rest day's card, or the note that everything was trained.
    private var dayHeading: some View {
        TrainHeading(title: dayNote ?? String(localized: "Today")) {
            if !layout.isRegular {
                HStack(spacing: 8) {
                    if isToday { FriendsTodayMenu() }
                    planDayButton
                }
            }
        }
    }

    // MARK: - Content

    /// The day's groups, sorted into the sections the screen shows.
    private struct DayGroups {
        var records: [MuscleGroup: MuscleTrainingRecord]
        /// Every trainable group not planned: a past day's Log a workout.
        var trainable: [MuscleGroup]
        var recommended: [MuscleGroup] = []
        var recent: [MuscleGroup] = []
        var others: [MuscleGroup] = []
    }

    private func dayGroups(planned: [MuscleGroup]) -> DayGroups {
        let records = store.recoveryRecords(at: referenceTime)
        let trainable = ProgramAdvisor.ordered(PresetProvider.trainableGroups, for: store.profile)
            .filter { !planned.contains($0) }
        guard !isPast else { return DayGroups(records: records, trainable: trainable) }

        let recommended = suggestedGroups(planned: planned, records: records)
        let recent = trainable
            .filter { !recommended.contains($0) && (records[$0].map { $0.status != .ready } ?? false) }
            .sorted { (records[$0]?.lastTrainedAt ?? .distantPast) > (records[$1]?.lastTrainedAt ?? .distantPast) }
        // Least recently trained first, never-trained groups on top, so
        // what's been left out leads More muscle groups (after anything
        // still recovering). Compared by day, so groups from one session
        // keep the program's order (the sort is stable).
        let others = trainable
            .filter { !recommended.contains($0) && !recent.contains($0) }
            .sorted { trainedDay(records[$0]) < trainedDay(records[$1]) }
        return DayGroups(records: records, trainable: trainable,
                         recommended: recommended, recent: recent, others: others)
    }

    private var recommendedTitle: String {
        isToday ? String(localized: "Recommended today", comment: "Train: heading over the muscle groups suggested for today")
            : String(localized: "Recommended", comment: "Train: heading over the muscle groups suggested for a day ahead")
    }

    /// The split's day the suggestion comes from: "Lower".
    private func recommendedNote(_ recommended: [MuscleGroup]) -> String? {
        if case .train(let day) = dayPlan, !day.name.isEmpty { return day.name }
        return splitDay(for: recommended)?.name
    }

    private static let logTitle = String(localized: "Log a workout", comment: "Train, a past day: heading over the muscle groups to log")
    /// What the section holds: a group trained two days ago and recovered
    /// isn't in it ("Recently trained" until 2026-12-24).
    private static let recentTitle = String(localized: "Recovering", comment: "Recovery status")
    private static let othersTitle = String(localized: "More muscle groups", comment: "Train: heading over the rest of the muscle groups")

    private static let restedNote = String(localized:
        "Everything in the rotation was trained recently. Pick any group below — recovery times are only estimates.")

    @ViewBuilder
    private var content: some View {
        let session = store.session(on: selectedDay)
        let planned = session?.groups ?? []
        let groups = dayGroups(planned: planned)
        // The first section's heading leads the day.
        let leads = session?.exercises.isEmpty ?? true

        if let session, !leads {
            workoutSection(session)
                .padding(.top, 24)
        }

        if isPast {
            groupSection(Self.logTitle, groups: groups.trainable, records: groups.records, leads: leads)
        } else {
            let hasSuggestion = !isRestDay && !groups.recommended.isEmpty
            if isRestDay {
                VStack(alignment: .leading, spacing: 12) {
                    dayHeading
                    restCard()
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.top, 24)
            } else if hasSuggestion {
                groupSection(recommendedTitle, note: recommendedNote(groups.recommended),
                             groups: groups.recommended, records: groups.records, leads: leads)
            } else if planned.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    dayHeading
                    restedText
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.top, 24)
            }
            if !groups.recent.isEmpty {
                groupSection(Self.recentTitle, groups: groups.recent, records: groups.records)
            }
            if !groups.others.isEmpty {
                groupSection(Self.othersTitle, groups: groups.others, records: groups.records)
            }
        }
    }

    private var restedText: some View {
        Text(Self.restedNote)
            .trainFont(.body)
            .lineSpacing(3)
            .foregroundStyle(ProgressTone.text2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func groupSection(_ title: String, note: String? = nil, groups: [MuscleGroup],
                              records: [MuscleGroup: MuscleTrainingRecord], leads: Bool = false) -> some View {
        let friends = groupFriends(groups)
        return VStack(alignment: .leading, spacing: 12) {
            heading(title, note: note, leads: leads)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(groups) { group in
                    card(group, record: records[group], friends: friends)
                }
            }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, 24)
    }

    /// Friends training each group on the selected day; none on a past day.
    private func groupFriends(_ groups: [MuscleGroup]) -> [MuscleGroup: [FriendPresence]] {
        guard !isPast else { return [:] }
        return Dictionary(uniqueKeysWithValues: groups.map {
            ($0, FriendsTrainingService.shared.presence(for: $0, on: selectedDay))
        })
        .filter { !$0.value.isEmpty }
    }

    private func card(_ group: MuscleGroup, record: MuscleTrainingRecord?,
                      friends: [MuscleGroup: [FriendPresence]] = [:],
                      size: MuscleCardSize = .standard) -> some View {
        let state = isPast ? MuscleCardState.ready : MuscleCardState(record?.status)
        // What the group opens on: the user's own list, else the preset.
        let exerciseCount = store.preview(group, level: store.defaultLevel(for: group)).count
        let exercises = String(localized: "\(exerciseCount) exercises",
                               comment: "Exercises in a muscle group's list, 1 or more: 1 exercise, 6 exercises")
        // Recent load that doesn't hold the group back. A past day is a log,
        // not advice, so it shows none.
        let note: String? = isPast ? nil : record?.sideNotes.first.map { RecoveryText.sideNote($0, now: referenceTime) }
        let detail: String
        var secondary: String? = nil
        if let record, state == .partlyReady {
            // Name the parts, so a chest day reads as "front delts" rather
            // than "shoulders".
            detail = RecoveryText.recovering(record.tiredParts.map(\.part))
            secondary = RecoveryText.ready(record.readyParts)
        } else if let record, state != .ready {
            detail = RecoveryText.trainedAgo(record.lastTrainedAt, now: referenceTime)
            // "~38h remaining": the group's page and its recovery sheet say
            // that it's an estimate, and on what.
            secondary = RecoveryText.remaining(record.hoursRemaining)
        } else if !isPast, let last = record?.lastCountedAt {
            // READY alone can't tell a group trained two days ago from one
            // never trained, so say when it last was, where a recovering card
            // does. Helping on another group's day isn't training it.
            detail = RecoveryText.trainedAgo(last, now: referenceTime)
            secondary = note ?? exercises
        } else {
            detail = exercises
            secondary = note
        }
        // The sheet is for a group that should rest. One almost or partly
        // ready may well be suggested, so it opens on its exercises, whose
        // page says the same at its top.
        let recovering = !isPast && record?.status == .recovering
        let hasRecovery = !isPast && record.map { $0.status != .ready } == true
        return MuscleGroupCard(group: group, state: state, detail: detail, secondaryDetail: secondary, showsState: !isPast,
                               size: size, friends: friends[group] ?? [], hasFriendsRow: !friends.isEmpty) {
            if recovering {
                showRecovery(group)
            } else {
                router.push(.preset(group, day: selectedDay))
            }
        } accessory: {
            PresetMenu(group: group) { open(group, on: $0) }
        }
        // Only ever presented in a regular window (see `showRecovery`), so
        // the phone's cards never carry it.
        .onPad {
            $0.dsPopover(item: popoverItem(for: group)) { group in
                recoveryPopover(group)
            }
        }
        .modifier(PadContextMenu(radius: size.metrics.radius) {
            if hasRecovery {
                Section {
                    Button { showRecovery(group) } label: {
                        Label("Recovery details", systemImage: "clock.arrow.circlepath")
                    }
                }
            }
            PresetMenuSections(group: group) { open(group, on: $0) }
        })
    }

    /// The calendar day a group was last really trained; never sorts first.
    private func trainedDay(_ record: MuscleTrainingRecord?) -> Date {
        record?.lastCountedAt.map { calendar.startOfDay(for: $0) } ?? .distantPast
    }

    /// Opens the group on a preset picked from its ⋯ menu. A planned group
    /// switches to it as its page opens, keeping exercises already started,
    /// so the page's note can offer the old list back; an unplanned one only
    /// shows it until the user adds it.
    private func open(_ group: MuscleGroup, on level: PresetLevel) {
        router.push(.preset(group, day: selectedDay, level: level))
    }

    // MARK: - Recovery info

    /// A sheet on the phone, a popover on the card in a regular iPad window.
    /// The style is fixed here, at the tap, so a window resized while it's
    /// open never swaps one for the other.
    private func showRecovery(_ group: MuscleGroup) {
        if layout.isRegular {
            popoverGroup = group
        } else {
            infoGroup = group
        }
    }

    /// The popover's item as seen by one card: its own group or nothing, so
    /// only the tapped card presents.
    private func popoverItem(for group: MuscleGroup) -> Binding<MuscleGroup?> {
        Binding(
            get: { popoverGroup == group ? group : nil },
            set: { if $0 == nil, popoverGroup == group { popoverGroup = nil } }
        )
    }

    @ViewBuilder
    private func recoveryPopover(_ group: MuscleGroup) -> some View {
        if let record = store.recoveryRecords(at: referenceTime)[group] {
            RecoveryInfoSheet(
                group: group,
                record: record,
                presentation: .popover,
                onViewExercises: {
                    pushAfterPopover(.preset(group, day: selectedDay))
                },
                onTrainAnyway: {
                    planAnyway(group)
                    pushAfterPopover(.preset(group, day: selectedDay))
                }
            )
        }
    }

    /// Closes the popover, then pushes on the next turn of the run loop: a
    /// push in the same turn as the dismissal can be dropped.
    private func pushAfterPopover(_ route: TrainRoute) {
        popoverGroup = nil
        Task { @MainActor in router.push(route) }
    }

    /// "Train Anyway": plans the group on the selected day at the preset it
    /// would open on.
    private func planAnyway(_ group: MuscleGroup) {
        let level = store.level(for: group, on: selectedDay) ?? store.defaultLevel(for: group)
        store.ensurePlan(group, on: selectedDay, level: level,
                         planned: store.preview(group, level: level, on: selectedDay))
    }

    // MARK: - Workout in progress

    private func workoutSection(_ session: WorkoutSession) -> some View {
        workoutStack(session, leads: true)
            .padding(.horizontal, DS.Metric.gutter)
    }

    /// The phone's section, rows one per line: on iPhone, and at phone width
    /// in the iPad's Today pane.
    private func workoutStack(_ session: WorkoutSession, leads: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            workoutHeader(session, leads: leads)
                .padding(.bottom, 2)

            ForEach(session.groups) { group in
                workoutRow(group, in: session)
            }

            if store.canLog(on: selectedDay) {
                if session.completedAt != nil {
                    completedLine(session)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)
                    if isToday {
                        FriendsTogetherLine(groups: trainedGroups(session))
                            .padding(.top, 4)
                    }

                    if isToday, let walk = store.walkSuggestion {
                        walkCard(walk, session: session)
                            .padding(.top, 8)
                    }
                } else {
                    let starts = canStart(session)
                    if starts {
                        startButton(session)
                            .padding(.top, 4)
                    }
                    // Before the first set there is nothing to complete:
                    // Start says what to do.
                    if !starts || session.hasCompletedSets {
                        completeButton(session)
                            .padding(.top, starts ? 0 : 4)
                    }
                    if !starts, !session.hasCompletedSets {
                        Text(Self.completeHint)
                            .trainFont(.detail)
                            .foregroundStyle(ProgressTone.text2)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private static let completeHint = String(localized: "Mark at least one set done to complete the workout.")

    private func workoutHeader(_ session: WorkoutSession, leads: Bool = false) -> some View {
        let done = session.exercises.reduce(0) { $0 + $1.completedSets.count }
        let total = session.exercises.reduce(0) { $0 + $1.sets.count }
        return heading(session.completedAt != nil ? Self.doneTitle : Self.workoutTitle,
                       note: String(localized: "\(done) of \(total) sets", comment: "Sets done of the exercise's sets"),
                       leads: leads)
    }

    private static let workoutTitle = String(localized: "Your workout", comment: "Train: heading over the groups planned for the day")
    private static let doneTitle = String(localized: "Completed workout", comment: "Train: heading over a finished workout's groups")

    private func workoutRow(_ group: MuscleGroup, in session: WorkoutSession,
                            size: MuscleCardSize = .standard) -> some View {
        let exercises = session.exercises.filter { $0.group == group }
        let current = store.level(for: group, on: selectedDay)
        let radius = size.metrics.radius
        let friends = isPast ? [] : FriendsTrainingService.shared.presence(for: group, on: selectedDay)
        return Button {
            router.push(.preset(group, day: selectedDay))
        } label: {
            WorkoutGroupRow(group: group, exercises: exercises,
                            workoutCompleted: session.completedAt != nil, showsChevron: false,
                            size: size, friends: friends)
        }
        .buttonStyle(.plain)
        .friendPresence(friends, size: size == .standard ? 20 : 24)
        .overlay(alignment: .trailing) {
            PresetMenu(group: group, current: current) {
                open(group, on: $0)
            }
            // Centred on the row's reserved trailing slot.
            .padding(.trailing, size == .standard ? 6 : 8)
        }
        .dsHover(.lift, radius: radius)
        .modifier(PadContextMenu(radius: radius) {
            PresetMenuSections(group: group, current: current) { open(group, on: $0) }
        })
    }

    /// "✓ Workout completed · recovery updated", where Complete Workout was:
    /// the mark pops in as the workout is finished (`FinishMark`).
    private func completedLine(_ session: WorkoutSession) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(ProgressTone.reached)
                .modifier(FinishMark(sessionID: session.id, completedAt: session.completedAt))
                .accessibilityHidden(true)
            Text("Workout completed · recovery updated")
                .fixedSize(horizontal: false, vertical: true)
        }
        .trainFont(.detail, .semibold)
        .foregroundStyle(DS.silver)
    }

    /// The groups with a set done.
    private func trainedGroups(_ session: WorkoutSession) -> [MuscleGroup] {
        session.groups.filter { group in session.exercises.contains { $0.group == group && !$0.completedSets.isEmpty } }
    }

    /// The workout to train now has sets to do: the player opens on them.
    private func canStart(_ session: WorkoutSession) -> Bool {
        LiveActivityManager.shared.isGoingOn(selectedDay) && setsLeft(in: session) > 0
    }

    /// One exercise to a screen, from the one begun last or the first.
    private func startButton(_ session: WorkoutSession) -> some View {
        TrainWideButton(title: WorkoutWords.start(begun: session.hasCompletedSets), symbol: "play.fill", isLarge: true) {
            WorkoutPlayer.shared.open(on: selectedDay, store: store)
        }
        .accessibilityLabel(session.hasCompletedSets ? String(localized: "Continue workout") : String(localized: "Start workout"))
    }

    /// Asks once while today's workout still has sets to do: it can't be
    /// taken back, and the button is in the thumb's way from the first set
    /// on (2026-12-24). A past day is a log of what was done, so it doesn't.
    private func completeButton(_ session: WorkoutSession) -> some View {
        let left = LiveActivityManager.shared.isGoingOn(selectedDay) ? setsLeft(in: session) : 0
        return TrainWideButton(title: String(localized: "Complete Workout"), prominent: session.hasCompletedSets && left == 0) {
            if left > 0 { asksToFinish = true } else { finishWorkout() }
        }
        .disabled(!session.hasCompletedSets)
        .opacity(session.hasCompletedSets ? 1 : 0.5)
        .alert(String(localized: "\(left) sets not done yet",
                      comment: "Asked by Complete Workout while sets are left, 1 or more: 1 set not done yet, 35 sets not done yet"),
               isPresented: $asksToFinish) {
            Button("Keep Training", role: .cancel) {}
            Button("Complete Workout", action: finishWorkout)
        }
    }

    private func finishWorkout() {
        withAnimation(.easeOut(duration: 0.2)) { store.completeWorkout(on: selectedDay) }
        ads.moment(.workoutCompleted)
        ReviewPrompt.workoutCompleted(count: store.completedWorkoutCount, request: requestReview)
    }

    /// Sets still to do, without those of an exercise ended early.
    private func setsLeft(in session: WorkoutSession) -> Int {
        session.exercises.filter { !$0.isCompleted }.reduce(0) { $0 + $1.sets.count - $1.completedSets.count }
    }

    private func walkCard(_ walk: WalkSuggestion, session: WorkoutSession) -> some View {
        WalkCard(walk: walk, isDone: session.walkDone == true) { done in
            withAnimation(.easeOut(duration: 0.2)) { store.setWalkDone(done, on: selectedDay) }
        }
    }

    // MARK: - iPad: regular column

    /// One centred scroll, as on the phone, at iPad scale: the planned
    /// groups two to a row and the muscle groups in as many columns as fit.
    private var regularColumn: some View {
        let session = store.session(on: selectedDay)
        let planned = session?.groups ?? []
        let groups = dayGroups(planned: planned)
        let width = max(0, min(layout.containerWidth, DS.Layout.contentMaxWidth) - 2 * layout.gutter)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 16) {
                    GreetingHeader(greeting: greeting(roomy: true))
                    if isToday { FriendsTodayMenu(size: 44) }
                    scheduleButton
                }
                .padding(.horizontal, layout.gutter)
                CalendarStrip(selection: $selectedDay, markedDays: store.trainedDays,
                              plan: calendarMark, onPlanDay: planDayAction, friends: calendarFriends)
                    .padding(.top, 20)
                friendsSection
                    .dsReadable(560, alignment: .leading)
                    .padding(.horizontal, layout.gutter)
                VStack(alignment: .leading, spacing: layout.sectionSpacing) {
                    let hasWorkout = !(session?.exercises.isEmpty ?? true)
                    if let session, hasWorkout {
                        regularWorkoutSection(session, width: width)
                    }
                    sections(groups, planned: planned, width: width, leads: !hasWorkout)
                }
                .padding(.top, 28)
                .padding(.horizontal, layout.gutter)
            }
            .dsReadable(DS.Layout.contentMaxWidth)
            .padding(.top, 22)
            .padding(.bottom, DS.Layout.logButtonFoot)
        }
        .modifier(ScrolledUnderClock())
    }

    private func regularWorkoutSection(_ session: WorkoutSession, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            workoutHeader(session, leads: true)

            LazyVGrid(columns: DS.flexibleColumns(width >= 560 ? 2 : 1, spacing: 12), spacing: 12) {
                ForEach(session.groups) { group in
                    workoutRow(group, in: session, size: .regular)
                }
            }

            if store.canLog(on: selectedDay) {
                if session.completedAt != nil {
                    completedLine(session)
                        .padding(.top, 4)
                    if isToday {
                        FriendsTogetherLine(groups: trainedGroups(session))
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    if isToday, let walk = store.walkSuggestion {
                        walkCard(walk, session: session)
                            .dsReadable(560, alignment: .leading)
                            .padding(.top, 4)
                    }
                } else {
                    // The hint beside what it explains, the button at a
                    // button's width rather than the column's.
                    let starts = canStart(session)
                    HStack(alignment: .center, spacing: starts ? 12 : 20) {
                        if !starts, !session.hasCompletedSets {
                            Text(Self.completeHint)
                                .trainFont(.detail)
                                .foregroundStyle(ProgressTone.text2)
                                .dsReadable(420, alignment: .leading)
                        }
                        Spacer(minLength: 0)
                        if !starts || session.hasCompletedSets {
                            completeButton(session)
                                .frame(maxWidth: 260)
                                .layoutPriority(1)
                        }
                        if starts {
                            startButton(session)
                                .frame(maxWidth: 260)
                                .layoutPriority(1)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    // MARK: - iPad: wide dashboard

    /// A header across the column, then the Today pane (calendar grid and
    /// the workout, at phone width) beside the muscle groups, each scrolling
    /// on its own. Centred at the dashboard's width in a window larger than
    /// any iPad's own screen (Stage Manager on a display).
    private var wideDashboard: some View {
        let width = min(layout.containerWidth, DS.Layout.dashboardMaxWidth + 2 * layout.gutter)
        let paneWidth = layout.paneWidth(0.34, min: 340, max: 400)
        let trailingWidth = max(0, width - 2 * layout.gutter - paneWidth - layout.paneGap)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 24) {
                GreetingHeader(greeting: greeting(roomy: true))
                Text(today.formatted(.dateTime.weekday(.wide).day().month(.wide).sentenceStart))
                    .trainFont(.body, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(1)
                    .fixedSize()
                HStack(spacing: 12) {
                    if isToday { FriendsTodayMenu(size: 44) }
                    scheduleButton
                }
            }
            .padding(.horizontal, layout.gutter)
            .padding(.top, 22)

            HStack(alignment: .top, spacing: 0) {
                todayPane
                    .frame(width: paneWidth)
                    .environment(\.dsLayout, layout.with(containerWidth: paneWidth))
                    .padding(.leading, layout.gutter)
                    // Level with the foot of the sidebar card.
                    .padding(.bottom, 10)
                // The gap and gutter are inside the scroll, so the cards'
                // shadows and the hover lift aren't clipped at its edges.
                ScrollView(showsIndicators: false) {
                    trailingPane(width: trailingWidth)
                        .padding(.leading, layout.paneGap)
                        .padding(.trailing, layout.gutter)
                        .padding(.top, 16)
                        .padding(.bottom, DS.Layout.logButtonFoot)
                }
            }
            .padding(.top, 20)
        }
        .frame(maxWidth: width)
        .frame(maxWidth: .infinity)
    }

    private var todayPane: some View {
        let session = store.session(on: selectedDay)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                CalendarGrid(selection: $selectedDay, markedDays: store.trainedDays,
                             plan: calendarMark, onPlanDay: planDayAction, friends: calendarFriends)
                friendsSection
                Hairline()
                    .padding(.vertical, 20)
                if let session, !session.exercises.isEmpty {
                    workoutStack(session)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        TrainHeading(Self.workoutTitle)
                        emptyWorkout
                    }
                }
            }
            .padding(16)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { todayContentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        // As tall as its content, and scrolling only past the window's foot.
        .frame(maxHeight: todayContentHeight ?? .infinity, alignment: .top)
        .clipShape(RoundedRectangle(cornerRadius: DS.Layout.paneRadius, style: .continuous))
        .dsPane()
        .environment(\.isOnTrainPane, true)
    }

    /// Holds the workout's place in the Today pane until a group is picked.
    private var emptyWorkout: some View {
        Text(isPast ? "Pick a muscle group to log it" : isToday ? "Pick a muscle group to start"
             : "Pick a muscle group to plan it")
            .trainFont(.body)
            .foregroundStyle(ProgressTone.text2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(DS.silver.opacity(0.13), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
    }

    private func trailingPane(width: CGFloat) -> some View {
        let planned = store.session(on: selectedDay)?.groups ?? []
        let groups = dayGroups(planned: planned)
        return VStack(alignment: .leading, spacing: layout.sectionSpacing) {
            sections(groups, planned: planned, width: width, leads: true)
        }
    }

    // MARK: - iPad: group sections

    /// Recommended as hero cards, then the other groups in a grid, for
    /// `width` of column.
    @ViewBuilder
    private func sections(_ groups: DayGroups, planned: [MuscleGroup], width: CGFloat, leads: Bool) -> some View {
        if isPast {
            gridSection(Self.logTitle, groups: groups.trainable, records: groups.records,
                        width: width, leads: leads)
        } else {
            let hasSuggestion = !isRestDay && !groups.recommended.isEmpty
            if isRestDay {
                VStack(alignment: .leading, spacing: 14) {
                    dayHeading
                    restCard(large: true)
                        .frame(maxWidth: 520, alignment: .leading)
                }
            } else if hasSuggestion {
                heroSection(recommendedTitle, note: recommendedNote(groups.recommended), groups: groups.recommended,
                            records: groups.records, width: width, leads: leads)
            } else if planned.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    dayHeading
                    restedText
                        .frame(maxWidth: 520, alignment: .leading)
                }
            }
            if !groups.recent.isEmpty {
                gridSection(Self.recentTitle, groups: groups.recent, records: groups.records, width: width)
            }
            if !groups.others.isEmpty {
                gridSection(Self.othersTitle, groups: groups.others, records: groups.records, width: width)
            }
        }
    }

    /// Hero cards stay at least 215pt, where "Trained 4 days ago" still
    /// fits on one line beside the larger figure; they're never more than
    /// 420, where a lone one would turn into a banner.
    private func heroSection(_ title: String, note: String?, groups: [MuscleGroup],
                             records: [MuscleGroup: MuscleTrainingRecord],
                             width: CGFloat, leads: Bool) -> some View {
        let spacing: CGFloat = 14
        let fit = layout.columnCount(fitting: width, minimum: 215, spacing: spacing,
                                     range: layout.isWide ? 2...4 : 2...3)
        let count = max(1, min(groups.count, fit))
        let maxWidth = CGFloat(count) * 420 + CGFloat(count - 1) * spacing
        let friends = groupFriends(groups)
        return VStack(alignment: .leading, spacing: 14) {
            heading(title, note: note, leads: leads)
            LazyVGrid(columns: DS.flexibleColumns(count, spacing: spacing), spacing: spacing) {
                ForEach(groups) { group in
                    card(group, record: records[group], friends: friends, size: .hero)
                }
            }
            .frame(maxWidth: maxWidth, alignment: .leading)
        }
    }

    /// Regular cards at least 200pt wide, the narrowest that keeps "Partly
    /// ready" and "~35h remaining" each on a line beside the figure; two
    /// columns where three would be cramped.
    private func gridSection(_ title: String, groups: [MuscleGroup],
                             records: [MuscleGroup: MuscleTrainingRecord],
                             width: CGFloat, leads: Bool = false) -> some View {
        let spacing: CGFloat = 14
        let count = layout.columnCount(fitting: width, minimum: 200, spacing: spacing,
                                       range: layout.isWide ? 2...5 : 2...4)
        let friends = groupFriends(groups)
        return VStack(alignment: .leading, spacing: 14) {
            heading(title, leads: leads)
            LazyVGrid(columns: DS.flexibleColumns(count, spacing: spacing), spacing: spacing) {
                ForEach(groups) { group in
                    card(group, record: records[group], friends: friends, size: .regular)
                }
            }
        }
    }

    // MARK: - iPad: keyboard

    /// ← and → step through the calendar's days, ⌘T goes back to today. Only
    /// while the dashboard itself is showing, so the arrows never move the
    /// day under a pushed screen, a sheet or an open popover.
    @ViewBuilder
    private var dayShortcuts: some View {
        if DS.isPad, router.path.isEmpty, infoGroup == nil, popoverGroup == nil, scheduleRequest == nil,
           paywall.reason == nil, !WorkoutPlayer.shared.isOpen {
            ZStack {
                Button("Previous Day") { moveSelection(by: -1) }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                Button("Next Day") { moveSelection(by: 1) }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                Button("Today") {
                    withAnimation(.easeOut(duration: 0.18)) { selectedDay = calendar.startOfDay(for: Date()) }
                }
                .keyboardShortcut("t", modifiers: .command)
            }
            .frame(width: 0, height: 0)
            .opacity(0)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    /// Moves the selection by whole days, within the calendar's range.
    private func moveSelection(by days: Int) {
        let now = calendar.startOfDay(for: Date())
        let range = CalendarStrip.range
        let day = calendar.startOfDay(days, from: selectedDay)
        guard day >= calendar.startOfDay(range.lowerBound, from: now),
              day <= calendar.startOfDay(range.upperBound, from: now) else { return }
        withAnimation(.easeOut(duration: 0.18)) { selectedDay = day }
    }
}

/// A context menu on iPad (right-click, or a long press), with the lifted
/// preview rounded like the card; nothing on iPhone, where a long press on a
/// card stays what it is today.
private struct PadContextMenu<Items: View>: ViewModifier {
    var radius: CGFloat
    @ViewBuilder var items: () -> Items

    func body(content: Content) -> some View {
        if DS.isPad {
            content
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: radius, style: .continuous))
                .contextMenu { items() }
        } else {
            content
        }
    }
}

private extension View {
    /// `transform` on iPad only; on iPhone the view is left exactly as it is.
    @ViewBuilder func onPad<V: View>(@ViewBuilder _ transform: (Self) -> V) -> some View {
        if DS.isPad { transform(self) } else { self }
    }
}

/// The finished workout's mark (2026-11-29, a success moment, `MotionKit`):
/// as Complete Workout turns into "Workout completed", the check pops in,
/// from a little smaller to a little larger and settling, with a success
/// haptic. Once per workout (`SuccessMoments`) and only just after it was
/// completed, so a later look at the day, or at a past one, shows it still.
/// Reduce Motion keeps the mark still and the haptic.
private struct FinishMark: ViewModifier {
    let sessionID: UUID
    let completedAt: Date?

    @State private var pops = 0

    func body(content: Content) -> some View {
        content
            .successPop(trigger: pops, peak: 1.22, from: 0.55)
            .sensoryFeedback(.success, trigger: pops)
            .onAppear {
                guard let completedAt, Date().timeIntervalSince(completedAt) < 20,
                      SuccessMoments.claim(.workout, id: sessionID) else { return }
                pops += 1
                // Today's mascot celebrates it when Today is opened next (2026-12-01).
                MascotDirector.shared.post(.workoutDone)
            }
            #if DEBUG
            // `-motion.demo workout` (2026-11-29): the mark pops once after
            // launch, on a day Train shows finished, for screenshots
            // (`MotionDemo`); nothing is remembered.
            .task {
                guard MotionDemo.take(.workout) else { return }
                do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
                pops += 1
            }
            #endif
    }
}

/// One planned group inside today's workout, with its set progress.
struct WorkoutGroupRow: View {
    var group: MuscleGroup
    var exercises: [WorkoutExercise]
    /// A finished workout counts every group with logged sets as completed.
    var workoutCompleted = false
    /// Off when a control sits over the row's trailing edge instead.
    var showsChevron = true
    /// The phone's metrics, or the iPad grid's larger ones (`.hero` reads
    /// as `.regular`).
    var size: MuscleCardSize = .standard
    /// Friends who train the group that day.
    var friends: [FriendPresence] = []

    private var done: Int { exercises.reduce(0) { $0 + $1.completedSets.count } }
    private var total: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    /// None for a group without a single set in a finished workout, or whose
    /// exercises were all ended: it's neither done nor still planned.
    private var state: MuscleCardState? {
        let isEnded = workoutCompleted || (!exercises.isEmpty && exercises.allSatisfy(\.isCompleted))
        if isEnded && done == 0 { return nil }
        let finished = (workoutCompleted && done > 0)
            || (!exercises.isEmpty && exercises.allSatisfy { $0.isCompleted || $0.sets.allSatisfy(\.isCompleted) })
        // The day is the one picked above: "Completed today" only made the
        // rows uneven, one word or two lines (2026-12-24).
        if finished { return .completed }
        return done > 0 ? .inProgress : .planned
    }

    private var name: some View {
        HStack(spacing: 8) {
            Text(group.title)
                .trainFont(.title)
                .foregroundStyle(DS.silver)
            FriendPresenceSlot(people: friends, size: size == .standard ? 20 : 24)
                .padding(.vertical, -6)
        }
    }

    var body: some View {
        let regular = size != .standard
        HStack(spacing: regular ? 14 : 12) {
            MiniBodyMap(group: group)
                .frame(width: regular ? 32 : 26, height: regular ? 72 : 60)
            VStack(alignment: .leading, spacing: regular ? 6 : 5) {
                // The state beside the name, or under it where a longer
                // language or an iPad's narrower row has no room for both.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        name.fixedSize()
                        Spacer(minLength: 0)
                        if let state { MuscleStateLabel(state: state).fixedSize() }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        name
                        if let state { MuscleStateLabel(state: state) }
                    }
                }
                Text("\(exercises.count) exercises · \(done) of \(total) sets done",
                     comment: "A planned group's progress: its exercises, then sets done of its sets: 1 exercise · 0 of 3 sets done")
                    .trainFont(.detail, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
                TrainBar(done: done, total: total, isFinished: state == .completed, height: regular ? 6 : 5)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.3))
            } else {
                Color.clear.frame(width: 28, height: 1)
            }
        }
        .padding(.vertical, regular ? 14 : 12)
        .padding(.horizontal, regular ? 16 : 14)
        .trainCard(radius: size.metrics.radius)
        .accessibilityElement(children: .combine)
    }
}
