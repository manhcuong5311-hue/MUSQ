//
//  ProgressHome.swift
//  GymWorkout
//
//  The Progress tab's front page (2026-12-23, the owner picked "B, iPad mức
//  2"): the week as one large ring, then six tiles. A tile is a name, a
//  number, a few words with a sign, and one small picture; a tap opens the
//  page behind it (`ProgressPage`), where the rest is.
//
//  - iPhone: the week's card, then the tiles two by two.
//  - iPad upright: the same, the week's card with twelve weeks of bars.
//  - iPad on its side: the week's card as a column beside the tiles.
//

import SwiftUI

struct ProgressHome: View {
    @Binding var tab: AppTab
    let goalLauncher: GoalLauncher

    private enum Sheet: Int, Identifiable {
        case weight, sleep, schedule
        var id: Int { rawValue }
    }

    @Environment(WorkoutStore.self) private var store
    @Environment(DailyStore.self) private var daily
    @Environment(AppleHealth.self) private var health
    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    @Environment(TrainRouter.self) private var router: TrainRouter?
    @Environment(\.dsLayout) private var layout
    @Environment(\.progressDay) private var day
    @State private var sheet: Sheet?
    /// The iPhone's, for the ring and the figure on a narrow one.
    @State private var width: CGFloat = 390

    var body: some View {
        let home = Snapshot(store: store, daily: daily, health: health)
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Progress", comment: "Tab 3's large title (was Muscle Progress)")
                    .font(.ui(layout.value(28, 34), .semibold))
                    .trackingEm(-0.025, size: layout.value(28, 34))
                    .foregroundStyle(DS.silver)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.leading, layout.value(4, 2))
                    .padding(.top, layout.value(12, 24))
                    .padding(.bottom, layout.value(11, 20))
                VStack(spacing: gap) {
                    if layout.isSideBySide {
                        HStack(alignment: .top, spacing: gap) {
                            week(home.week).frame(width: columnWidth)
                            tiles(home)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        week(home.week)
                        tiles(home)
                    }
                    if GoalPhotoCard.isAvailable(for: store.profile) {
                        ProgressGoalRow {
                            goalLauncher.open(profile: store.profile, purchases: purchases, paywall: paywall)
                        }
                    }
                }
            }
            .dsReadable(DS.Layout.dashboardMaxWidth)
            .padding(.horizontal, layout.isRegular ? layout.gutter : 16)
            // On iPad the Log button floats over the last row's end.
            .padding(.bottom, layout.value(24, 104))
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .modifier(ScrolledUnderClock())
        .progressGround()
        // As on Today: the plan is judged by the weight it is now.
        .onAppear { store.followWeighIns(of: daily) }
        .task { if health.lastRefresh == nil { await health.refresh() } }
        // Under the sheet: midnight must not close one half filled in.
        .id(day)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .weight:
                WeightLogSheet(unit: store.unit, startKg: daily.latestWeight?.kg ?? store.profile?.weightKg ?? 70) { kg in
                    daily.logWeight(kg)
                    store.followWeighIns(of: daily)
                }
            case .sleep:
                SleepLogSheet().environment(daily)
            case .schedule:
                // On its weekly half: the days that make the week's goal.
                ScheduleEditorView(initial: ProgramAdvisor.editableSchedule(for: store.profile, experience: store.experience),
                                   lowerFocus: ProgramAdvisor.isLowerFocused(store.profile),
                                   experience: store.experience) { schedule in
                    store.profile?.apply(schedule)
                }
            }
        }
    }

    private var gap: CGFloat { layout.value(10, 14) }

    /// The week's column on an iPad on its side.
    private var columnWidth: CGFloat {
        let row = min(DS.Layout.dashboardMaxWidth, layout.containerWidth - 2 * layout.gutter)
        return min(420, max(280, row * 0.355))
    }

    /// Every number on the page, worked out once per change.
    private struct Snapshot {
        let week: ProgressWeek
        let strength: ProgressStrength
        let muscles: ProgressMuscles
        let weight: ProgressWeight
        let score: ProgressScore
        let sleep: ProgressSleep
        let steps: ProgressSteps
        let health: ProgressHealth

        init(store: WorkoutStore, daily: DailyStore, health: AppleHealth) {
            let plan = BalanceBuilder.plan(store: store, health: health)
            let input = BalanceBuilder.inputs(store: store, daily: daily, health: health, plan: plan, keyLifts: false)
            week = ProgressWeek(store: store, daily: daily)
            strength = ProgressStrength(insights: week.insights)
            muscles = ProgressMuscles(input: input)
            weight = ProgressWeight(store: store, daily: daily, plan: plan, input: input)
            score = ProgressScore(input: input)
            sleep = ProgressSleep(input: input, health: health, score: score.balance.sleep)
            steps = ProgressSteps(health: health)
            self.health = ProgressHealth(health: health, hasNights: sleep.hasRecent, hasSteps: steps.hasSteps)
        }
    }

    private func open(_ page: ProgressPage) { router?.push(.progress(page)) }

    // MARK: The week

    @ViewBuilder
    private func week(_ week: ProgressWeek) -> some View {
        let look: WeekCard.Look = layout.isSideBySide ? .column : layout.isRegular ? .row : width < 350 ? .tiny : width < 385 ? .small : .phone
        let action = action(for: week)
        if case .first = week.state {
            WeekCard(week: week, look: look, action: action, part: .all)
        } else {
            ZoomButton(id: TrainRoute.progress(.workouts), cornerRadius: 22) { open(.workouts) } label: {
                WeekCard(week: week, look: look, action: action, part: .words)
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 22)
            .accessibilityLabel(Text(verbatim: week.spoken))
            // A button of its own, over the card's: "Resume", "Set training
            // days".
            .overlay {
                if action != nil { WeekCard(week: week, look: look, action: action, part: .action) }
            }
        }
    }

    private func action(for week: ProgressWeek) -> WeekCard.Action? {
        switch week.state {
        case .first:
            return WeekCard.Action(title: String(localized: "progress.week.start", defaultValue: "Start workout",
                                                 comment: "Progress, a small black button beside the week ring, for someone who has never trained; one or two short words in every language")) { tab = .train }
        case .noGoal where store.profile != nil:
            return WeekCard.Action(title: String(localized: "progress.week.setDays", defaultValue: "Set training days",
                                                 comment: "Progress, a small black button beside the week ring, for someone without a weekly schedule; as short as the language allows")) { sheet = .schedule }
        case .paused:
            return WeekCard.Action(title: String(localized: "Resume")) { daily.setPaused(false, week: Date()) }
        default:
            return nil
        }
    }

    // MARK: The tiles

    @ViewBuilder
    private func tiles(_ home: Snapshot) -> some View {
        VStack(spacing: gap) {
            HStack(spacing: gap) {
                strength(home.strength)
                muscles(home.muscles)
            }
            HStack(spacing: gap) {
                weight(home.weight)
                score(home.score)
            }
            switch home.health {
            case .tiles, .loading:
                HStack(spacing: gap) {
                    sleep(home.sleep, loading: home.health == .loading)
                    if home.steps.hasSteps || health.access != .unavailable {
                        steps(home.steps, loading: home.health == .loading)
                    }
                }
                // Walks logged by hand fill the tile that would offer it.
                if home.steps.hasSteps, health.access == .notAsked { HealthConnectCard(asked: false) }
            case .connect:
                HealthConnectCard(asked: false)
            case .noData:
                HealthConnectCard(asked: true)
            case .hidden:
                EmptyView()
            }
        }
    }

    /// - Parameter instead: what a tap does while there's no page to open yet.
    private func tile<Face: View>(_ page: ProgressPage, spoken: [String?], instead: (() -> Void)? = nil,
                                  @ViewBuilder face: () -> Face) -> some View {
        ZoomButton(id: TrainRoute.progress(page), cornerRadius: 22) {
            if let instead { instead() } else { open(page) }
        } label: { face() }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 22)
            .accessibilityLabel(Text(verbatim: L10n.labelList(spoken.compactMap { $0 })))
    }

    private func strength(_ strength: ProgressStrength) -> some View {
        let rated = strength.state == .rated
        var filled = 0
        if case .needsRepeat(let done) = strength.state { filled = done }
        let figure = rated ? ProgressFigure(strength.percent).adding(small: " · \(strength.weeksText)") : nil
        return tile(.strength, spoken: [ProgressNames.strength, figure?.plain, rated ? strength.status.text : strength.emptyText]) {
            TileFace(title: ProgressNames.strength, figure: figure, status: rated ? strength.status : nil,
                     words: rated ? nil : strength.emptyText) {
                if rated {
                    ProgressTrendLine(points: Self.points(strength.series), minimumSpan: 0.04)
                        .modifier(PictureHeight(height: lineHeight))
                } else {
                    ProgressTwoDots(filled: filled)
                        .frame(height: layout.value(36, 54))
                }
            }
        }
    }

    private func muscles(_ muscles: ProgressMuscles) -> some View {
        let weak = muscles.weak
        let figure = muscles.isEmpty ? nil : ProgressFigure(muscles.reached.formatted(), small: "/\(muscles.main.count.formatted())")
        let status = muscles.isEmpty ? nil
            : !weak.isEmpty ? ProgressStatus(mark: .missed, text: ProgressMuscles.trainMore)
            : muscles.reached == muscles.main.count ? muscles.allTrained
            : ProgressStatus(text: muscles.waiting)
        let height: CGFloat = layout.isRegular ? 156 : width < 350 ? 82 : width < 385 ? 96 : 102
        let trailing: CGFloat = layout.isRegular ? 18 : width < 350 ? 6 : width < 385 ? 9 : 12
        let figureWidth = height * BodyMapCanvas.aspect
        let fills = muscles.fills()
        func face(_ sides: [BodySide]) -> some View {
            let room = figureWidth * CGFloat(sides.count) + 14 * CGFloat(sides.count - 1)
            return TileFace(title: ProgressNames.muscles, figure: figure, status: status,
                            words: muscles.isEmpty ? muscles.emptyText : nil,
                            name: weak.first.map { weak.count > 1 ? "\($0.group.shortTitle) +\((weak.count - 1).formatted())" : $0.group.shortTitle },
                            beside: room + trailing - layout.value(14, 18) + 4) {
                EmptyView()
            }
            .overlay(alignment: .bottomTrailing) {
                HStack(spacing: 14) {
                    ForEach(sides, id: \.self) { side in
                        BodyMapCanvas(side: side, fills: fills)
                            .frame(width: figureWidth, height: height)
                    }
                }
                .padding(.trailing, trailing)
                .padding(.bottom, layout.value(9, 14))
                .accessibilityHidden(true)
            }
        }
        return tile(.muscles, spoken: [ProgressNames.muscles, figure?.plain, muscles.isEmpty ? muscles.emptyText : status?.text]
                    + weak.map(\.group.title)) {
            // The front on iPhone; on iPad the back too, where the words
            // leave room for it.
            if layout.isRegular {
                ViewThatFits(in: .horizontal) {
                    face([.front, .back])
                    face([.front])
                }
            } else {
                face([.front])
            }
        }
    }

    private func weight(_ weight: ProgressWeight) -> some View {
        let unit = store.unit
        let figure = weight.kg.map { ProgressFigure(unit.bodyWeight($0)) }
        // Until there's a trend, the tile's own "+" logs a weigh-in.
        let logs = weight.state != .rated
        return tile(.weight, spoken: [ProgressNames.weight, figure?.plain, weight.status.text]) {
            TileFace(title: ProgressNames.weight, figure: figure, status: weight.status) {
                ProgressTrendLine(points: Self.points(weight, unit: unit),
                                  goal: weight.chartGoal.map(unit.fromKilograms),
                                  goalText: weight.chartGoal.map {
                                      String(localized: "Goal \(unit.fromKilograms($0).formatted(.number.precision(.fractionLength(0...1))))")
                                  },
                                  minimumSpan: unit.fromKilograms(2))
                    .modifier(PictureHeight(height: lineHeight))
                    .padding(.trailing, logs ? 50 : 0)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if logs {
                Button { sheet = .weight } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DS.silver)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(ProgressTone.track))
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight)
                .padding(layout.value(9, 14))
                .accessibilityLabel(Text("Log weight"))
            }
        }
    }

    private func score(_ score: ProgressScore) -> some View {
        let figure = score.number.map { ProgressFigure(ProgressWords.percent($0)) }
        let waiting = score.isWaiting
        // Nothing logged reads as no score yet, not as 0; a paused week shows none.
        let shown = score.parts.map { score.balance.paused || waiting && $0.score == 0 ? nil : $0.score }
        let parts = zip(score.parts, shown).map { part, score in
            score.map { "\(part.pillar.title) \(ProgressWords.percent($0))" }
        }
        return tile(.score, spoken: [ProgressNames.score, figure?.plain, score.status.text] + parts) {
            TileFace(title: ProgressNames.score, figure: figure ?? (waiting ? nil : ProgressFigure("–", small: "")),
                     status: waiting ? nil : score.status, words: waiting ? score.status.text : nil) {
                HStack(spacing: 0) {
                    ForEach(Array(zip(score.parts, shown)), id: \.0.pillar) { part, value in
                        if part.pillar != score.parts.first?.pillar { Spacer(minLength: 4) }
                        ProgressPartRing(symbol: part.pillar.symbol, score: value,
                                         size: partRing, muted: score.balance.paused, running: waiting)
                    }
                }
            }
        }
    }

    private func sleep(_ sleep: ProgressSleep, loading: Bool) -> some View {
        let figure = sleep.average.map {
            ProgressFigure(HealthFormat.sleepWithUnits(minutes: $0)).adding(small: "\u{2009}\(ProgressWords.perNight)")
        }
        let empty = loading ? nil : sleep.emptyText
        // Without a night in a month, the tile logs last night instead.
        let logs = !sleep.hasRecent && !loading
        return tile(.pillar(.sleep), spoken: [ProgressNames.sleep, figure?.plain, sleep.hasNights ? sleep.status.text : empty],
                    instead: logs ? { sheet = .sleep } : nil) {
            TileFace(title: ProgressNames.sleep, figure: figure, status: sleep.hasNights ? sleep.status : nil,
                     words: sleep.hasNights ? nil : empty) {
                ProgressBars(bars: sleep.bars, goal: sleep.hasNights && sleep.isJudged ? Double(sleep.full) : nil, barWidth: layout.value(10, 16))
                    .modifier(PictureHeight(height: layout.value(36, 62)))
            }
        }
    }

    private func steps(_ steps: ProgressSteps, loading: Bool) -> some View {
        let figure = steps.average.map {
            ProgressFigure(HealthFormat.steps($0)).adding(small: "\u{2009}\(ProgressWords.perDay)")
        } ?? (steps.hasSteps ? ProgressFigure(String(localized: "\(steps.today) steps today", comment: "Today's steps")) : nil)
        // Nights logged by hand, Apple Health never asked: the tile asks.
        let connects = !steps.hasSteps && health.access == .notAsked
        let empty = loading ? nil : connects ? HealthCopy.connectTitle : ProgressWords.noData
        return tile(.steps, spoken: [ProgressNames.steps, figure?.plain, steps.hasSteps ? steps.status.text : empty],
                    instead: connects ? { Task { await health.connect() } } : nil) {
            TileFace(title: ProgressNames.steps, figure: figure, status: steps.hasSteps ? steps.status : nil,
                     words: steps.hasSteps ? nil : empty) {
                ProgressBars(bars: steps.bars, goal: steps.hasSteps ? Double(steps.goal) : nil, barWidth: layout.value(10, 16))
                    .modifier(PictureHeight(height: layout.value(36, 62)))
            }
        }
    }

    private var lineHeight: CGFloat { layout.value(38, 64) }

    /// Three in a row in half the narrowest column: larger, and they push
    /// the tile beside theirs.
    private var partRing: CGFloat {
        layout.isRegular ? (layout.containerWidth < 600 ? 50 : layout.isSideBySide ? 57 : 64) : width < 350 ? 33 : 38
    }

    /// Evenly spaced, oldest first.
    private static func points(_ series: [Double]) -> [ProgressTrendLine.Point] {
        guard series.count > 1 else { return series.map { ProgressTrendLine.Point(x: 1, y: $0) } }
        return series.enumerated().map { ProgressTrendLine.Point(x: Double($0.offset) / Double(series.count - 1), y: $0.element) }
    }

    /// The weight line, or its first dot at the left: a start, not an end.
    private static func points(_ weight: ProgressWeight, unit: WeightUnit) -> [ProgressTrendLine.Point] {
        let points = weight.points(unit)
        guard points.count <= 1, let y = points.first?.y ?? weight.kg.map(unit.fromKilograms) else { return points }
        return [ProgressTrendLine.Point(x: 0.07, y: y)]
    }
}

// MARK: - The week's card

/// The ring with this week's workouts, the sentence that says what it
/// means, and on iPad the twelve weeks before it.
private struct WeekCard: View {
    enum Look { case phone, small, tiny, row, column }
    /// The card is drawn twice where it has a button of its own: once as
    /// the button that opens the page, once with only the inner button.
    enum Part { case all, words, action }

    struct Action {
        let title: String
        let run: () -> Void
    }

    let week: ProgressWeek
    let look: Look
    let action: Action?
    let part: Part

    @Environment(\.dsLayout) private var layout

    var body: some View {
        content
            .modifier(CardGround(shown: part != .action))
            .overlay(alignment: .topTrailing) {
                if part == .words {
                    ProgressChevron(size: layout.value(13, 14))
                        .padding(.top, layout.value(18, 24))
                        .padding(.trailing, layout.value(15, 22))
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch look {
        case .phone, .small, .tiny:
            HStack(spacing: look == .tiny ? 14 : look == .small ? 18 : 20) {
                ring(look == .tiny ? 104 : look == .small ? 124 : 134)
                VStack(alignment: .leading, spacing: 0) {
                    words(size: look == .tiny ? 19 : 22, alignment: .leading)
                    beneath.padding(.top, action == nil ? 13 : 15)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 16)
            .padding(.trailing, 14)
            .frame(height: look == .phone ? 166 : 156)
        case .row:
            // Smaller in a narrow window (Split View, Stage Manager).
            let narrow = layout.containerWidth < 600
            HStack(spacing: narrow ? 24 : 32) {
                ring(narrow ? 164 : 208)
                VStack(alignment: .leading, spacing: 0) {
                    words(size: narrow ? 23 : 27, alignment: .leading).padding(.trailing, 24)
                    if action != nil {
                        beneath.padding(.top, 18)
                    } else {
                        weeks(height: 84...84).padding(.top, 18)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(24)
        case .column:
            // As tall as the tiles' three rows. A sentence of two lines or a
            // button takes its room from the bars, then from the ring, so
            // it never makes the page longer.
            VStack(spacing: 0) {
                GeometryReader { box in
                    ring(min(box.size.width, box.size.height)).frame(maxWidth: .infinity)
                }
                .frame(minHeight: 224, idealHeight: 224, maxHeight: 256)
                .layoutPriority(1)
                words(size: 27, alignment: .center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 28)
                if action != nil { beneath.padding(.top, 18) }
                if week.bars.dropLast().contains(where: { $0.kind != .empty }) {
                    ProgressRule(inset: 0).padding(.top, 26)
                    weeks(height: 60...170).padding(.top, 21)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    // MARK: Pieces

    private var showsWords: Bool { part != .action }

    @ViewBuilder
    private func ring(_ size: CGFloat) -> some View {
        if showsWords {
            let number = size * (layout.isRegular ? 0.367 : 0.358), small = size * (layout.isRegular ? 0.156 : 0.164)
            ProgressWeekRing(done: min(week.done, week.goal ?? 0), parts: week.goal ?? 0, size: size, muted: week.state == .paused)
                .overlay {
                    WeekCount(done: week.done, goal: week.goal, size: number, small: small)
                        .frame(maxWidth: size * 0.68)
                }
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }

    private func words(size: CGFloat, alignment: TextAlignment) -> some View {
        let sentence = Text(verbatim: week.headline)
            .font(.ui(size, .bold))
            .trackingEm(-0.024, size: size)
            .cssLineHeight(size, 1.22)
            .foregroundStyle(DS.silver)
            .multilineTextAlignment(alignment)
        return BalancedLines(alignment: alignment) {
            sentence
                .lineLimit(look == .column || look == .row ? 2 : 3)
                .minimumScaleFactor(0.75)
            // The ruler: never cut or shrunk, so its height tells its lines.
            sentence
                .hidden()
                .accessibilityHidden(true)
        }
        .opacity(showsWords ? 1 : 0)
        .accessibilityHidden(!showsWords)
    }

    /// Under the sentence: the button, the streak, or how the weeks went.
    @ViewBuilder
    private var beneath: some View {
        if let action {
            ProgressMainButton(title: action.title, action: action.run)
                .opacity(part == .words ? 0 : 1)
                .accessibilityHidden(part == .words)
        } else if let streak = week.streakText {
            flame(streak, size: 15)
        } else if let line = week.weeksLine {
            Text(verbatim: line)
                .font(.ui(15, .semibold))
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private func flame(_ text: String, size: CGFloat, color: Color = ProgressTone.text2) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "flame.fill")
                .font(.system(size: size + 1, weight: .semibold))
                .foregroundStyle(DS.silver)
            Text(verbatim: text)
                .font(.ui(size, .semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    /// iPad: how the last twelve weeks went.
    private func weeks(height: ClosedRange<CGFloat>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let streak = week.streakSentence ?? week.streakText {
                flame(streak, size: look == .column ? 17 : 16, color: DS.silver)
            } else {
                Text(verbatim: week.onGoalText ?? ProgressWords.weeks(ProgressWeek.weekCount))
                    .font(.ui(look == .column ? 17 : 16, .semibold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            ProgressBars(bars: week.bars, goal: week.goal.map(Double.init), barWidth: 12, draws: true)
                .frame(minHeight: height.lowerBound, idealHeight: height.lowerBound, maxHeight: height.upperBound)
                .padding(.top, 18)
            HStack {
                Text(verbatim: week.bars.first?.label ?? "")
                Spacer(minLength: 8)
                Text(verbatim: week.bars.last?.label ?? "")
            }
            .font(.ui(12, .medium))
            .foregroundStyle(ProgressTone.text3)
            .lineLimit(1)
            .padding(.top, 9)
        }
        .opacity(showsWords ? 1 : 0)
    }

    private struct CardGround: ViewModifier {
        let shown: Bool

        func body(content: Content) -> some View {
            if shown {
                content.frame(maxWidth: .infinity).progressCard()
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            } else {
                content.frame(maxWidth: .infinity)
            }
        }
    }
}

/// "3/4" in the ring, counting up as the ring draws.
private struct WeekCount: View {
    let done: Int
    let goal: Int?
    let size: CGFloat
    let small: CGFloat

    var body: some View {
        ProgressCount(value: Double(done), size: size, small: small) { value in
            ProgressFigure(Int(value.rounded()).formatted(), small: goal.map { "/\($0.formatted())" } ?? "")
        }
    }
}

/// Wraps a text at the narrowest width that keeps its line count, so two
/// lines are about as long as each other. Its two views are the text and a
/// hidden copy without a limit, which it measures.
private struct BalancedLines: Layout {
    var alignment: TextAlignment = .leading

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        guard let width = proposal.width, width.isFinite, width > 0 else { return subviews[0].sizeThatFits(proposal) }
        let size = subviews[0].sizeThatFits(ProposedViewSize(width: balanced(width, subviews), height: proposal.height))
        return alignment == .center ? CGSize(width: width, height: size.height) : size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let width = alignment == .center ? balanced(bounds.width, subviews) : bounds.width
        let x = alignment == .center ? bounds.midX - width / 2 : bounds.minX
        for view in subviews {
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }

    private func balanced(_ width: CGFloat, _ subviews: Subviews) -> CGFloat {
        func height(_ view: LayoutSubview, _ width: CGFloat) -> CGFloat {
            view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        }
        let ruler = subviews[1], full = height(ruler, width)
        // Too long for its lines: all the width there is, in smaller type.
        guard full <= height(subviews[0], width) + 0.5 else { return width }
        var low = width * 0.45, high = width
        while high - low > 1.5 {
            let middle = (low + high) / 2
            if height(ruler, middle) <= full + 0.5 { high = middle } else { low = middle }
        }
        return min(width, high.rounded(.up))
    }
}

private extension ProgressWeek {
    /// "8/12 weeks on target", without a streak to tell.
    var onGoalText: String? {
        guard goal != nil, isJudged else { return nil }
        return String(localized: "\(met.formatted())/\(judged.formatted()) weeks on target",
                      comment: "Progress, workouts page, the big number: weeks that met the goal, then the weeks counted: 8/12 weeks on target")
    }

    /// Without a streak: last week while this one has nothing to say yet,
    /// else the weeks on target, once there is one.
    var weeksLine: String? { lastWeekText ?? (met > 0 ? onGoalText : nil) }

    /// The card for VoiceOver.
    var spoken: String {
        L10n.labelList([ProgressNames.workouts, goal.map { "\(done)/\($0)" } ?? "\(done)", headline, streakText ?? weeksLine].compactMap { $0 })
    }
}

// MARK: - A tile

/// What a tile shows: its name, its number and verdict, or the few words
/// that say how to get one, and the picture under them.
private struct TileFace<Picture: View>: View {
    let title: String
    var figure: ProgressFigure? = nil
    var status: ProgressStatus? = nil
    /// Where there's no number yet.
    var words: String? = nil
    /// Under the verdict: the muscle to train.
    var name: String? = nil
    /// Kept free at the right for a picture beside the words.
    var beside: CGFloat = 0
    @ViewBuilder let picture: Picture

    @Environment(\.dsLayout) private var layout

    /// The least that words on more than one line ask for, when the tile
    /// chooses how large a picture fits beside them.
    private static var wrapped: CGFloat { 104 }

    var body: some View {
        let regular = layout.isRegular
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(verbatim: title)
                    .font(.ui(regular ? 16 : 14, .semibold))
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                ProgressChevron(size: regular ? 13 : 12)
            }
            Group {
                if let figure {
                    figure.text(size: regular ? 34 : 27, small: regular ? 17 : 15)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.top, regular ? 8 : 5)
                }
                if let words {
                    Text(verbatim: words)
                        .font(.ui(regular ? 18 : 15, .semibold))
                        .trackingEm(-0.012, size: regular ? 18 : 15)
                        .cssLineHeight(regular ? 18 : 15, 1.26)
                        .foregroundStyle(DS.silver)
                        .lineLimit(beside > 0 ? 3 : 2)
                        .minimumScaleFactor(0.75)
                        .multilineTextAlignment(.leading)
                        .frame(idealWidth: Self.wrapped)
                        .padding(.top, regular ? 12 : 9)
                }
                if let status {
                    let lines = beside > 0 && name == nil ? 2 : 1
                    ProgressStatusLine(status: status, size: regular ? 14 : 12.8, lines: lines)
                        .frame(idealWidth: lines > 1 ? Self.wrapped : nil)
                        .padding(.top, regular ? 5 : 3)
                }
                if let name {
                    Text(verbatim: name)
                        .font(.ui(regular ? 17 : 16, .bold))
                        .trackingEm(-0.012, size: 16)
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                        .multilineTextAlignment(.leading)
                        .padding(.top, regular ? 7 : 7)
                }
            }
            .padding(.trailing, beside)
            // The charts grow on an iPad on its side, never up to the words.
            Spacer(minLength: layout.isSideBySide ? 14 : 0)
            picture
        }
        .padding(.horizontal, regular ? 18 : 14)
        .padding(.top, regular ? 15 : 14)
        .padding(.bottom, regular ? 18 : 13)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: layout.isSideBySide ? nil : regular ? 202 : 142)
        // Three rows end above the Log button on an 11-inch iPad on its side.
        .frame(minHeight: layout.isSideBySide ? 194 : nil, maxHeight: layout.isSideBySide ? .infinity : nil)
        .progressCard()
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// A tile's chart. On an iPad on its side the tiles share out the height of
/// the week's column, and a chart takes some of what they gain.
private struct PictureHeight: ViewModifier {
    let height: CGFloat
    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        let least = layout.isSideBySide ? height * 0.9 : height
        content.frame(minHeight: least, idealHeight: least, maxHeight: layout.isSideBySide ? height * 1.8 : height)
    }
}

// MARK: - Apple Health

/// In place of the sleep and steps tiles while neither has anything to
/// show: "Connect", or where access is changed once it was asked for.
private struct HealthConnectCard: View {
    let asked: Bool

    @Environment(AppleHealth.self) private var health
    @Environment(\.dsLayout) private var layout
    @State private var connecting = false

    var body: some View {
        // "Check access in the Health app" needs a phone's whole width: its
        // button goes under the words.
        let under = asked && !layout.isRegular
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                icon
                words
                Spacer(minLength: 4)
                if !under { button }
            }
            if under { button.padding(.leading, 62) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, under ? 14 : 0)
        .frame(maxWidth: .infinity, minHeight: 92, maxHeight: layout.isSideBySide ? .infinity : nil)
        .progressCard()
    }

    private var icon: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(Color(light: 0xFF2D55, dark: 0xFF375F))
            .frame(width: 48, height: 48)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ProgressTone.pill)
                .shadow(color: .black.opacity(0.10), radius: 3, y: 1))
            .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: asked ? ProgressWords.noData
                 : String(localized: "Sleep and steps", comment: "Progress, a card's title: what connecting Apple Health adds; one line beside a button"))
                .font(.ui(layout.value(16, 17), .semibold))
                .foregroundStyle(DS.silver)
            Text(verbatim: asked ? ProgressWords.checkAccess
                 : String(localized: "From Apple Health"))
                .font(.ui(layout.value(13, 14)))
                .foregroundStyle(ProgressTone.text2)
        }
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }

    private var button: some View {
        Button {
            if asked {
                HealthCopy.openHealthApp()
            } else if !connecting {
                connecting = true
                Task {
                    await health.connect()
                    connecting = false
                }
            }
        } label: {
            Text(verbatim: asked ? String(localized: "Open Health") : String(localized: "Connect"))
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .padding(.horizontal, 17)
                .frame(minHeight: 40)
                .background(Capsule().fill(ProgressTone.track))
                .frame(minHeight: 44)
                .contentShape(Capsule())
                .fixedSize()
        }
        .buttonStyle(ProgressPress())
        .disabled(connecting)
        .dsHover(.highlight)
    }
}

// MARK: - Under the clock

/// Paints the ground behind the clock once the page has scrolled. Today's
/// page wears it too (2026-12-24).
struct ScrolledUnderClock: ViewModifier {
    @State private var scrolled = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > 6
            } action: { _, now in
                scrolled = now
            }
            .overlay(alignment: .top) {
                // Nothing of its own height: its background reaches up
                // through the status bar.
                Color.clear
                    .frame(height: 0)
                    .background { ProgressTopStrip(shown: scrolled) }
            }
    }
}
