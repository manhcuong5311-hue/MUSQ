//
//  ProgressMusclesPage.swift
//  GymWorkout
//
//  Behind the Muscle groups tile (2026-12-23): the body, front and back,
//  with what has had its sets and what hasn't; a "+" that puts a short
//  muscle in the next workout; every group's sets.
//
//  Sets are counted as Train's page counts them (`ProgressMuscles`), so the
//  two never disagree on what "enough" is.
//

import SwiftUI

struct ProgressMusclesPage: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @State private var range: HealthTrendRange = .week

    var body: some View {
        let input = BalanceBuilder.inputs(store: store, daily: daily, health: health,
                                          plan: BalanceBuilder.plan(store: store, health: health), keyLifts: false)
        MusclesPageContent(muscles: ProgressMuscles(input: input, range: range), range: $range)
            .background { if DS.isPad { shortcuts } }
    }

    /// ⌥⌘1 and ⌥⌘2 pick 7 and 30 days, as they did on the old tab.
    private var shortcuts: some View {
        ZStack {
            Button("7 days") { range = .week }.keyboardShortcut("1", modifiers: [.command, .option])
            Button("30 days") { range = .month }.keyboardShortcut("2", modifiers: [.command, .option])
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }
}

/// The page itself. It holds the picked group, so a pointer moving down the
/// list doesn't count every set again.
private struct MusclesPageContent: View {
    let muscles: ProgressMuscles
    @Binding var range: HealthTrendRange

    @Environment(WorkoutStore.self) private var store
    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(TrainRouter.self) private var router: TrainRouter?
    /// The group a finger picked on the figure, or a pointer in the list.
    @State private var picked: MuscleGroup?

    var body: some View {
        ProgressPageFrame(title: ProgressNames.muscles) {
            ProgressRangePicker(range: $range)
        } lead: {
            ProgressLead(gap: layout.value(6, 0), headline: headline(muscles)) {
                EmptyView()
            } chart: {
                ProgressMuscleFigures(fills: muscles.fills(only: picked), callout: callout(muscles)) { group in
                    withAnimation(reduceMotion ? nil : ProgressMotion.change) { picked = group == picked ? nil : group }
                }
                .frame(maxHeight: layout.value(290, 440))
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(muscles)))
            }
        } details: {
            if !muscles.weak.isEmpty { additions(muscles) }
            list(muscles)
        }
    }

    // MARK: Lead

    /// The muscle to train, by name; a picked one with its sets.
    private func callout(_ muscles: ProgressMuscles) -> ProgressMuscleFigures.Callout? {
        if let picked, let row = muscles.row(of: picked) {
            return .init(group: picked, text: "\(picked.shortTitle) · \(ProgressWords.sets(row.count))")
        }
        return (muscles.weak.first?.group).map { .init(group: $0, text: $0.shortTitle) }
    }

    private func headline(_ muscles: ProgressMuscles) -> ProgressHeadline {
        let target = Int(muscles.target.rounded(.up))
        if muscles.isEmpty {
            guard !muscles.isPaused else { return ProgressHeadline(title: muscles.emptyText) }
            return ProgressHeadline(title: muscles.emptyText,
                                    detail: String(localized: "Sets you mark done show up here.", comment: "Progress, muscles page, nothing trained yet; a set is marked done with a check mark"))
        }
        if muscles.weak.isEmpty {
            guard muscles.reached < muscles.main.count else {
                return ProgressHeadline(title: muscles.allTrained.text,
                                        detail: range == .week
                                            ? String(localized: "Each main group got at least \(target) sets.", comment: "Progress, muscles page: every muscle group in the plan reached the weekly target, 6 to 12 sets; other groups, listed below as Other groups, may have fewer")
                                            : String(localized: "Each main group averaged at least \(target) sets a week.", comment: "Progress, muscles page, 30 days: every muscle group in the plan averaged the weekly target or more, 6 to 12 sets"))
            }
            guard !muscles.isPaused else { return ProgressHeadline(title: muscles.waiting) }
            return ProgressHeadline(title: muscles.waiting,
                                    detail: String(localized: "Aim for \(target) sets a week for each group.", comment: "Progress, muscles page, first week of training: the weekly target, 6 to 12 sets"))
        }
        if muscles.weak.count == 1, let weak = muscles.weak.first {
            return ProgressHeadline(status: ProgressStatus(mark: .missed, text: ProgressMuscles.trainMore),
                                    title: weak.group.shortTitle,
                                    detail: range == .week
                                        ? String(localized: "\(weak.count) of \(target) sets in the last 7 days.", comment: "Progress, muscles page: the short muscle's sets, then the target: 3 of 10 sets in the last 7 days.")
                                        : String(localized: "\(weak.count) of \(target) sets a week.", comment: "Progress, muscles page, 30 days: the short muscle's average sets a week, then the target: 3 of 10 sets a week."))
        }
        return ProgressHeadline(status: nil,
                                title: String(localized: "\(muscles.weak.count) muscle groups need work", comment: "Progress, muscles page: groups short of their sets, 2 or more"),
                                detail: ProgressWords.firstThree(muscles.weak.map(\.group.shortTitle)))
    }

    private func spoken(_ muscles: ProgressMuscles) -> String {
        "\(ProgressNames.muscles), \(muscles.reached)/\(muscles.main.count)"
    }

    // MARK: Adding what's short

    /// The shortest groups, three at most: the words open the group's
    /// exercises, the "+" puts them in the next workout.
    private func additions(_ muscles: ProgressMuscles) -> some View {
        let next = ProgressNextWorkout(store: store)
        let rows = Array(muscles.weak.prefix(3))
        return VStack(spacing: 0) {
            ForEach(rows) { row in
                let planned = next.includes(row.group, store: store)
                HStack(spacing: 0) {
                    Button { router?.push(.preset(row.group, day: next.day)) } label: {
                        ProgressRow(title: row.group.shortTitle, detail: planned ? next.plannedText : next.addText, opens: false) {
                            EmptyView()
                        } end: {
                            EmptyView()
                        }
                    }
                    .buttonStyle(ProgressPress())
                    ProgressPlusButton(done: planned, label: "\(next.addText): \(row.group.title)") {
                        withAnimation(ProgressMotion.change) { next.add(row.group, store: store) }
                    }
                    .padding(.trailing, 12)
                }
                if row.id != rows.last?.id { ProgressRule() }
            }
        }
        .progressCard()
    }

    // MARK: Every group

    private func list(_ muscles: ProgressMuscles) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ProgressCardTitle(text: range == .week
                              ? String(localized: "Sets, last 7 days", comment: "Progress, muscles page: a card's title over each group's sets")
                              : String(localized: "Sets a week", comment: "Progress, muscles page, 30 days: a card's title over each group's average sets a week"))
                .padding(.bottom, 6)
            ForEach(muscles.main) { row in
                MuscleRow(row: row, target: muscles.target, picked: $picked) { open(row.group) }
            }
            if !muscles.others.isEmpty {
                Text("Other groups", comment: "Progress, muscles page: over the muscles that only help in this plan")
                    .font(.ui(13.5, .semibold))
                    .foregroundStyle(ProgressTone.text2)
                    .padding(.top, 14)
                    .padding(.bottom, 2)
                    .accessibilityAddTraits(.isHeader)
                ForEach(muscles.others) { row in
                    MuscleRow(row: row, target: muscles.target, picked: $picked) { open(row.group) }
                }
            }
            ProgressNote(text: String(localized: "A muscle that helps in an exercise counts as half a set.", comment: "Progress, muscles page: under the list of sets"))
                .padding(.top, 12)
        }
        .padding(.horizontal, 16)
        .padding(.top, 15)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
    }

    private func open(_ group: MuscleGroup) {
        router?.push(.preset(group, day: Calendar.current.startOfDay(for: Date())))
    }
}

// MARK: - A group's row

private struct MuscleRow: View {
    let row: ProgressMuscles.Row
    let target: Double
    @Binding var picked: MuscleGroup?
    let open: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            // Groups without exercises of their own have no page to open.
            if PresetProvider.trainableGroups.contains(row.group) {
                Button(action: open) { label }
                    .buttonStyle(ProgressPress())
                    .dsHover(.highlight, radius: 10)
            } else {
                label
            }
        }
        // iPad's pointer: the row it's on shows on the figure.
        .onHover { inside in
            guard inside || picked == row.group else { return }
            withAnimation(reduceMotion ? nil : ProgressMotion.change) { picked = inside ? row.group : nil }
        }
    }

    private var label: some View {
        let missed = row.state == .missed
        return HStack(spacing: 10) {
            HStack(spacing: 5) {
                Text(verbatim: row.group.shortTitle)
                    .font(.ui(layout.value(14.5, 15.5), missed ? .bold : .medium))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                if missed { ProgressMark(kind: .missed, size: 14) }
                Spacer(minLength: 0)
            }
            .frame(width: layout.value(116, 150))
            MuscleBar(row: row, target: target)
            Text(verbatim: row.count.formatted())
                .font(.ui(15, .bold))
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                .frame(minWidth: 24, alignment: .trailing)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(row.group.title), \(ProgressWords.sets(row.count))"))
        .accessibilityValue(Text(verbatim: missed ? ProgressMuscles.trainMore : ""))
    }
}

private struct MuscleBar: View {
    let row: ProgressMuscles.Row
    let target: Double

    var body: some View {
        GeometryReader { box in
            let share = min(1, target > 0 ? row.sets / target : 1)
            ZStack(alignment: .leading) {
                Capsule().fill(ProgressTone.idle)
                if share > 0 {
                    Capsule()
                        .fill(LinearGradient(colors: colours, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(box.size.height, box.size.width * share))
                }
            }
        }
        .frame(height: 10)
    }

    private var colours: [Color] {
        switch row.state {
        case .reached: return [ProgressTone.reachedTop, ProgressTone.reached]
        case .missed: return [ProgressTone.missedTop, ProgressTone.missed]
        case .running, .helper: return [ProgressTone.running, ProgressTone.running]
        }
    }
}

// MARK: - The body

/// Front and back side by side, one muscle named in the space between them.
struct ProgressMuscleFigures: View {
    struct Callout: Hashable {
        let group: MuscleGroup
        let text: String
    }

    let fills: [BodyRegion: Color]
    var callout: Callout? = nil
    /// The muscle under a finger; nil beside the body.
    var pick: ((MuscleGroup?) -> Void)? = nil

    /// Between the figures, as a share of their height.
    private static let gap: CGFloat = 0.085

    var body: some View {
        GeometryReader { box in
            let height = box.size.height, width = height * BodyMapCanvas.aspect
            let back = width + height * Self.gap
            ZStack(alignment: .topLeading) {
                BodyMapCanvas(side: .front, fills: fills)
                    .frame(width: width, height: height)
                BodyMapCanvas(side: .back, fills: fills)
                    .frame(width: width, height: height)
                    .offset(x: back)
                if let callout, let spot = Self.spot(callout.group) {
                    // The map's own box: x from 36, y from 92, 1,265 high.
                    let unit = height / 1265
                    let point = CGPoint(x: (spot.x - 36) * unit + (spot.side == .back ? back : 0), y: (spot.y - 92) * unit)
                    let middle = CGPoint(x: width + height * Self.gap / 2, y: point.y)
                    Path { $0.move(to: point); $0.addLine(to: middle) }
                        .stroke(DS.silver.opacity(0.75), lineWidth: 1)
                    Text(verbatim: callout.text)
                        .font(.ui(13, .bold))
                        .foregroundStyle(DS.silver)
                        .padding(.horizontal, 11)
                        .frame(height: 26)
                        .background(Capsule().fill(ProgressTone.pill).shadow(color: .black.opacity(0.14), radius: 5, y: 2))
                        .fixedSize()
                        .position(middle)
                    Circle()
                        .fill(.white)
                        .overlay(Circle().strokeBorder(Color(hex: 0x08090A), lineWidth: 2.2))
                        .frame(width: 12, height: 12)
                        .position(point)
                }
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                let onBack = tap.location.x > width + height * Self.gap / 2
                let point = CGPoint(x: tap.location.x - (onBack ? back : 0), y: tap.location.y)
                let region = BodyMapCanvas.region(at: point, height: height, side: onBack ? .back : .front)
                pick?(region.flatMap { region in MuscleGroup.allCases.first { $0.bodyRegions.contains(region) } })
            }, including: pick == nil ? .subviews : .all)
        }
        .aspectRatio(2 * BodyMapCanvas.aspect + Self.gap, contentMode: .fit)
    }

    /// Where a group's name points, in the map's own units: the side it
    /// shows best on, on the half nearer the other figure.
    private static func spot(_ group: MuscleGroup) -> (side: BodySide, x: CGFloat, y: CGFloat)? {
        switch group {
        case .chest: return (.front, 415, 378)
        case .abs: return (.front, 361, 560)
        case .biceps: return (.front, 526, 452)
        case .shoulders: return (.front, 505, 345)
        case .quads: return (.front, 445, 800)
        case .adductors: return (.front, 410, 745)
        case .forearms: return (.front, 562, 590)
        case .back: return (.back, 290, 440)
        case .triceps: return (.back, 206, 458)
        case .glutes: return (.back, 300, 700)
        case .hamstrings: return (.back, 288, 870)
        case .calves: return (.back, 285, 1090)
        }
    }
}

// MARK: - The next workout

/// The workout a muscle can still join: today's while it's open, else the
/// next training day's.
struct ProgressNextWorkout {
    let day: Date
    let isToday: Bool

    init(store: WorkoutStore, now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        func trains(_ day: Date) -> Bool {
            ProgramAdvisor.plan(on: day, profile: store.profile, calendar: calendar) != .rest
        }
        let session = store.session(on: today)
        let hasList = !(session?.exercises.isEmpty ?? true)
        if hasList ? session?.completedAt == nil : trains(today) {
            day = today
            isToday = true
        } else {
            let ahead = (1...14).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
            day = ahead.first(where: trains) ?? ahead.first ?? today
            isToday = false
        }
    }

    /// On that day's list, or what the schedule trains then anyway.
    func includes(_ group: MuscleGroup, store: WorkoutStore) -> Bool {
        if !store.exercises(for: group, on: day).isEmpty { return true }
        if case .train(let plan) = ProgramAdvisor.plan(on: day, profile: store.profile) { return plan.groups.contains(group) }
        return false
    }

    /// Only this muscle: Train goes on suggesting the rest of the day's
    /// under it (`TrainingPlanner.recommended(scheduled:planned:)`).
    func add(_ group: MuscleGroup, store: WorkoutStore) {
        let level = store.level(for: group, on: day) ?? store.defaultLevel(for: group)
        store.ensurePlan(group, on: day, level: level, planned: store.preview(group, level: level, on: day))
    }

    var addText: String {
        isToday ? String(localized: "Add to today's workout", comment: "Progress, muscles page: beside “+”, under a muscle's name")
            : String(localized: "Add to your next workout", comment: "Progress, muscles page: beside “+”, under a muscle's name")
    }

    /// "In your workout: Thu 24 Dec".
    var plannedText: String {
        String(localized: "In your workout: \(RecoveryText.day(day, asLabel: true))",
               comment: "Progress, muscles page: under a muscle that's in a coming workout, then its day as a label: “Today”, “Thu 24 Dec”")
    }
}
