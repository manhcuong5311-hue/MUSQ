//
//  TodayLine.swift
//  GymWorkout
//
//  The day as a line of actions (2026-12-24, the owner: "nó là kiểu Action
//  cho Users"): green down to where the member is, the next thing to do
//  large and black with its button, the rest still to come. The order, and
//  what's on it, is the member's (`DayRoutine`); which one is next and what
//  each stands at is worked out in `TodaySteps`.
//
//  - A tap on a row does what its button says: logs a meal, opens Train,
//    ticks one of the member's own. A done row opens what was logged.
//    Press and hold for more of it, off the list, or the order.
//  - The next one is the only black button on the page. A meal scans where
//    the plan has scans left and logs by hand otherwise: no paywall here.
//  - The rows before it fold into one when it would sit under the bars, on
//    a small phone or with an ad; a tap opens them.
//  - The mascot stands beside it and does it (`TodayMascot`).
//  - Colours (`GoalTone`): green is done; orange not enough yet, a night
//    under its goal or a workout begun; grey nothing logged. The buttons
//    are black.
//

import SwiftUI

// MARK: - Sizes

private struct LineSize {
    let layout: DSLayout
    let typeSize: DynamicTypeSize

    var scale: CGFloat { typeSize.goalScale }

    /// The nodes' column.
    var column: CGFloat { layout.value(38, 54) }
    var gap: CGFloat { layout.value(14, 20) }
    var doneNode: CGFloat { layout.value(30, 44) }
    var node: CGFloat { layout.value(38, 54) }
    var thread: CGFloat { layout.value(4, 5) }

    var doneRow: CGFloat { max(44, layout.value(44, 64) * scale) }
    var row: CGFloat { max(44, layout.value(56, 80) * scale) }

    var name: CGFloat { layout.value(16, 20) }
    var value: CGFloat { layout.value(15, 19) }

    var title: CGFloat { layout.value(22, 30) }
    var detail: CGFloat { layout.value(15, 18) }
    var titleTop: CGFloat { layout.value(13, 19) }
    /// The large node sits beside the title's first line.
    var titleCentre: CGFloat { titleTop + title * scale * 0.597 }

    /// How tall the mascot stands, and how far over the block's foot. At his
    /// work he reaches about an eighth higher, and still stays clear of the
    /// row above.
    var stands: CGFloat { layout.value(105, 166) }
    var foot: CGFloat { layout.value(8, 12) }
    var block: CGFloat { layout.value(130, 204) }

    var top: CGFloat { layout.value(12, 21) }
    var bottom: CGFloat { layout.value(8, 11) }
    var side: CGFloat { layout.value(16, 30) }
}

// MARK: - The card

struct TodayLineCard: View {
    let steps: TodaySteps
    let metrics: TodayMetrics
    let streak: Int
    let actions: TodayActions
    /// After midnight, before the member's own day is over.
    var isNight = false
    /// The day it shows: a new one folds its rows again.
    var day = Date()
    /// On screen with nothing over it: the next meal may breathe.
    var isLive = true
    /// Ticked a moment ago in front of the member: their ticks draw in.
    var stamped: Set<String> = []
    /// Bumped once breakfast, lunch and dinner are all in.
    var mealsPop = 0
    /// Bumped once the whole day is done.
    var finishPop = 0
    /// From the card's top to the bars under the page, on iPhone; nil keeps
    /// every row.
    var room: CGFloat? = nil
    /// Counts the times the member scrolled the page.
    var scrolls = 0
    let tick: (DayTask) -> Void
    /// Opens the list for editing; true: on what can be added.
    let arrange: (_ adding: Bool) -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases: Purchases?
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Read so the scan button turns into Log with the last scan used.
    @AppStorage(MealScanQuota.dayKey) private var quotaDay = ""
    @AppStorage(MealScanQuota.remainingKey) private var quotaLeft = -1
    @State private var unfolded = false
    /// Laid out and on screen: from then on its changes move. What the page
    /// still finds out as it opens (its width, the room over the bars) is
    /// there at once.
    @State private var isSettled = false

    private var motion: Animation? { isSettled && !reduceMotion ? .smooth(duration: 0.45) : nil }
    private var size: LineSize { LineSize(layout: layout, typeSize: typeSize) }
    private var hasMascot: Bool { !typeSize.isAccessibilitySize }

    var body: some View {
        let _ = (quotaDay, quotaLeft)
        let items = items
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                row(item, above: index > 0 ? link(items[index - 1], item) : nil,
                    below: index + 1 < items.count ? link(item, items[index + 1]) : nil)
                    .transition(.opacity)
            }
        }
        .padding(.top, size.top)
        .padding(.bottom, size.bottom)
        .padding(.horizontal, size.side)
        .animation(motion, value: items.map(\.key))
        .overlayPreferenceValue(MascotSpot.self) { spot in
            GeometryReader { box in
                if let spot, hasMascot {
                    let block = box[spot]
                    TodayMascot(role: role, standHeight: size.stands, stepsReached: metrics.stepsKnown && metrics.stepsReached,
                                isFirstDay: steps.isFirstDay, scrolls: scrolls)
                        .position(x: block.maxX - TodayMascot.width(standHeight: size.stands) / 2 + layout.value(2, -8),
                                  y: block.maxY - size.foot - size.stands * 0.53)
                        .animation(motion, value: items.map(\.key))
                }
            }
        }
        .progressCard(radius: layout.value(22, 24))
        .onChange(of: day) { unfolded = false }
        .task {
            try? await Task.sleep(for: .milliseconds(700))
            isSettled = true
        }
    }

    // MARK: What's on it

    private struct Item: Identifiable {
        enum Kind {
            case folded(done: Int, of: Int)
            case step(TodayStep, isNext: Bool)
            case water, walk, finish, goodNight
            case add
        }

        let id: String
        let kind: Kind
        /// Behind the member: the line runs green from here.
        var isPassed = false
        /// The green line reaches it.
        var isReached = false

        /// What a change of moves the rows.
        var key: String {
            switch kind {
            case .folded(let done, let of): return "\(id) \(done)/\(of)"
            case .step(let step, let isNext): return "\(id) \(step.state) \(isNext)"
            default: return "\(id) \(kind)"
            }
        }
    }

    private var nextTask: DayTask? {
        if case .step(let task) = steps.next { return task }
        return nil
    }

    private var items: [Item] {
        let next = nextTask
        var items = steps.steps.map { step in
            Item(id: step.id, kind: .step(step, isNext: step.task == next), isPassed: step.isDone,
                 isReached: step.isDone || step.task == next)
        }
        let before = next.flatMap { task in steps.steps.firstIndex { $0.task == task } } ?? steps.steps.count
        let folded = folds(of: before)
        if folded > 0 {
            let done = steps.steps[..<folded].count(where: \.isDone)
            items.replaceSubrange(0..<folded, with: [Item(id: "folded", kind: .folded(done: done, of: folded),
                                                          isPassed: done == folded, isReached: done == folded)])
        }
        switch steps.next {
        case .water: items.append(Item(id: "last", kind: .water, isReached: true))
        case .walk: items.append(Item(id: "last", kind: .walk, isReached: true))
        case .wholeDay: items.append(Item(id: "last", kind: .finish, isPassed: true, isReached: true))
        case .step: break
        case nil: if isNight { items.append(Item(id: "last", kind: .goodNight, isReached: true)) }
        }
        items.append(Item(id: "add", kind: .add))
        return items
    }

    /// How many of the first `count` rows fold into one, so the block after
    /// them shows whole over the bars: the oldest first.
    private func folds(of count: Int) -> Int {
        guard !unfolded, let room, room > 0, count > 1, steps.next != nil || isNight else { return 0 }
        var left = room - size.top - size.block * max(1, scale) - 6
        let heights = steps.steps[..<count].map { $0.isDone ? size.doneRow : size.row }
        guard heights.reduce(0, +) > left else { return 0 }
        left -= size.doneRow
        var kept = 0
        for height in heights.reversed() {
            guard height <= left else { break }
            left -= height
            kept += 1
        }
        return count - kept > 1 ? count - kept : 0
    }

    private var scale: CGFloat { typeSize.goalScale }

    private func link(_ from: Item, _ to: Item) -> LineLink {
        if case .add = to.kind { return .dashed }
        return from.isPassed && to.isReached ? .done : .ahead
    }

    private var role: TodayMascot.Role {
        switch steps.next {
        case .step(.meal(let slot)): return slot == .breakfast || slot == .lunch ? .eat : .eatMore
        case .step(.workout): return .lift
        case .step(.sleep): return .wakeUp
        case .step(.stretch): return .stretch
        case .step: return .cheerOn
        case .water: return .drink
        case .walk: return .run
        case .wholeDay: return .celebrate
        case nil: return .cheerOn
        }
    }

    // MARK: Rows

    @ViewBuilder
    private func row(_ item: Item, above: LineLink?, below: LineLink?) -> some View {
        switch item.kind {
        case .folded(let done, let of):
            foldedRow(done: done, of: of, above: above, below: below)
        case .step(let step, let isNext):
            if isNext {
                block(content(of: step), symbol: symbol(step, size: size.node * 0.42), begun: step.share, above: above, below: below)
                    .modifier(HeldRow())
                    .contextMenu { menu(step) }
            } else {
                stepRow(step, above: above, below: below)
            }
        case .water:
            block(waterContent, symbol: glyph("drop.fill"), above: above, below: below)
        case .walk:
            block(walkContent, symbol: glyph("figure.walk"), above: above, below: below)
        case .finish:
            finishBlock(above: above, below: below)
        case .goodNight:
            block(BlockContent(title: TodayWords.goodNight), symbol: glyph("moon.fill"), above: above, below: below)
        case .add:
            addRow(above: above)
        }
    }

    private func stepRow(_ step: TodayStep, above: LineLink?, below: LineLink?) -> some View {
        Button { act(on: step) } label: {
            LineRow(above: above, below: below, minHeight: step.isDone ? size.doneRow : size.row, size: size) {
                if step.isDone {
                    DoneNode(isMissed: step.state == .missed, size: size.doneNode, draws: stamped.contains(step.id))
                        .successPop(trigger: mealPlace(step) == nil ? 0 : mealsPop, peak: 1.18, delay: mealPlace(step) ?? 0)
                } else {
                    AheadNode(size: size.node, begun: step.share) { symbol(step, size: size.node * 0.4) }
                }
            } content: {
                stepWords(step)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .modifier(HeldRow())
        .contextMenu { menu(step) }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(step.name)
        .accessibilityValue(spoken(step))
        .accessibilityHint(step.task.isTicked ? (step.isDone ? TodayWords.markNotDone : TodayWords.markDone) : "")
    }

    private func stepWords(_ step: TodayStep) -> some View {
        let name = Text(verbatim: step.name)
            .goalFont(size.name, .semibold)
            .trackingEm(-0.012, size: size.name)
            .foregroundStyle(step.state == .quiet ? ProgressTone.text2 : DS.silver)
        let value = step.value.map {
            Text(verbatim: $0)
                .goalFont(size.value, .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
        }
        return HStack(spacing: layout.value(10, 14)) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    name
                    value
                }
                .padding(.vertical, 8)
                Spacer(minLength: 4)
            } else {
                name.lineLimit(1).minimumScaleFactor(0.75).layoutPriority(1)
                Spacer(minLength: 4)
                if let photo = step.photo, let image = MealPhotoStore.photo(for: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: layout.value(32, 46), height: layout.value(32, 46))
                        .clipShape(RoundedRectangle(cornerRadius: layout.value(10, 14), style: .continuous))
                }
                value.lineLimit(1).minimumScaleFactor(0.75)
            }
            if !step.isDone { trailing(step) }
        }
    }

    /// The grey button at a row's end; the whole row takes the tap.
    @ViewBuilder
    private func trailing(_ step: TodayStep) -> some View {
        switch step.task {
        case .stretch, .own:
            Circle()
                .strokeBorder(ProgressTone.faint, lineWidth: 2)
                .frame(width: layout.value(28, 36), height: layout.value(28, 36))
                .padding(.horizontal, layout.value(4, 5))
        case .workout:
            if step.state != .quiet { RoundGlyph(symbol: "play.fill", scale: 0.8) }
        case .sleep:
            if step.state != .quiet { RoundGlyph(symbol: "plus") }
        case .meal, .weighIn:
            RoundGlyph(symbol: "plus")
        }
    }

    private func foldedRow(done: Int, of count: Int, above: LineLink?, below: LineLink?) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { unfolded = true }
        } label: {
            LineRow(above: above, below: below, minHeight: size.doneRow, size: size) {
                if done == count {
                    DoneNode(size: size.doneNode)
                } else {
                    AheadNode(size: size.doneNode, begun: Double(done) / Double(max(count, 1))) {
                        Image(systemName: "ellipsis").font(.system(size: size.doneNode * 0.4, weight: .bold))
                    }
                }
            } content: {
                HStack(spacing: 8) {
                    Text("\(done) of \(count) done", comment: "Today's habits: 1 of 3 done")
                        .goalFont(size.name, .semibold, digits: true)
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down")
                        .font(.system(size: layout.value(13, 15), weight: .semibold))
                        .foregroundStyle(ProgressTone.text3)
                        .frame(width: layout.value(36, 46))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .accessibilityElement(children: .combine)
    }

    private func addRow(above: LineLink?) -> some View {
        LineRow(above: above, below: nil, minHeight: size.row, size: size) {
            ZStack {
                Circle().fill(DS.surfaceRaised)
                Circle().strokeBorder(ProgressTone.faint, style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                Image(systemName: "plus")
                    .font(.system(size: size.node * 0.36, weight: .semibold))
                    .foregroundStyle(ProgressTone.text2)
            }
            .frame(width: size.node, height: size.node)
            .accessibilityHidden(true)
        } content: {
            HStack(spacing: 10) {
                Button { arrange(true) } label: {
                    Text(verbatim: TodayWords.addAction)
                        .goalFont(size.name, .semibold)
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: size.row, alignment: .leading)
                        // The node before it takes the tap too.
                        .padding(.leading, size.column + size.gap)
                        .contentShape(Rectangle())
                        .padding(.leading, -(size.column + size.gap))
                }
                .buttonStyle(ProgressPress())
                Button { arrange(false) } label: {
                    Text(verbatim: TodayWords.reorder)
                        .goalFont(layout.value(14, 16), .semibold)
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .padding(.horizontal, layout.value(14, 18))
                        .frame(minHeight: layout.value(36, 42))
                        .background(Capsule().fill(ProgressTone.track))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ProgressPress())
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    // MARK: The next one

    private struct BlockButton {
        var title: String
        var symbol: String
        /// VoiceOver's, where the title is too short to stand alone.
        var spoken: String? = nil
        var action: () -> Void
    }

    private struct BlockContent {
        var title: String
        var detail: String? = nil
        var main: BlockButton? = nil
        var second: BlockButton? = nil
    }

    private func block(_ content: BlockContent, symbol: some View, begun: Double? = nil,
                       above: LineLink?, below: LineLink?) -> some View {
        LineRow(above: above, below: below, centre: size.titleCentre, minHeight: size.block, size: size) {
            ZStack {
                Circle().fill(DS.silver)
                symbol.foregroundStyle(DS.ink)
            }
            .frame(width: size.node, height: size.node)
            .background {
                // Clear of the line, which runs on behind it.
                if let begun, begun > 0 {
                    Circle().fill(DS.surfaceRaised).padding(-6)
                    BegunArc(share: begun, lineWidth: 3).padding(-6)
                }
            }
            .modifier(MealFocusBreathing(isFocused: steps.isMealTime, moves: steps.isMealTime && isLive && !reduceMotion))
            .accessibilityHidden(true)
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                blockTitle(content.title)
                if let detail = content.detail {
                    Text(verbatim: detail)
                        .goalFont(size.detail, .medium, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .padding(.top, layout.value(1, 4))
                }
                if let main = content.main {
                    buttons(main, content.second)
                        .padding(.top, layout.value(11, 18))
                }
            }
            .padding(.top, size.titleTop)
            .padding(.bottom, size.foot)
            .padding(.trailing, hasMascot ? TodayMascot.width(standHeight: size.stands) + layout.value(3, 16) : 0)
        }
        .anchorPreference(key: MascotSpot.self, value: .bounds) { $0 }
        .accessibilityElement(children: .contain)
    }

    private func blockTitle(_ title: String) -> some View {
        Text(verbatim: title)
            .goalFont(size.title, .bold)
            .trackingEm(-0.024, size: size.title)
            .foregroundStyle(DS.silver)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(steps.next == .wholeDay || steps.next == nil ? title
                : "\(String(localized: "Next", comment: "Tag on the habit to do next")), \(title)")
    }

    /// Both words, else the second as its symbol: never under the mascot.
    private func buttons(_ main: BlockButton, _ second: BlockButton?) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                mainPill(main)
                if let second { secondPill(second) }
            }
            .fixedSize()
            HStack(spacing: 8) {
                mainPill(main)
                if let second { secondRound(second) }
            }
            .fixedSize()
            HStack(spacing: 8) {
                mainPill(main)
                if let second { secondRound(second) }
            }
        }
    }

    private func mainPill(_ button: BlockButton) -> some View {
        Button(action: button.action) {
            HStack(spacing: layout.value(7, 9)) {
                StyledSymbol(name: button.symbol, size: layout.value(14, 17) * scale, weight: .bold)
                Text(verbatim: button.title)
                    .goalFont(layout.value(15, 18), .semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(DS.ink)
            .padding(.leading, layout.value(15, 21))
            .padding(.trailing, layout.value(17, 24))
            .frame(minHeight: layout.value(44, 52))
            .background(Capsule().fill(DS.silver))
            .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .accessibilityLabel(button.spoken ?? button.title)
    }

    private func secondPill(_ button: BlockButton) -> some View {
        Button(action: button.action) {
            Text(verbatim: button.title)
                .goalFont(layout.value(15, 18), .semibold)
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .padding(.horizontal, layout.value(16, 24))
                .frame(minHeight: layout.value(44, 52))
                .background(Capsule().fill(ProgressTone.track))
                .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .accessibilityLabel(button.spoken ?? button.title)
    }

    private func secondRound(_ button: BlockButton) -> some View {
        Button(action: button.action) {
            StyledSymbol(name: button.symbol, size: layout.value(15, 18), weight: .semibold)
                .foregroundStyle(DS.silver)
                .frame(width: layout.value(44, 52), height: layout.value(44, 52))
                .background(Circle().fill(ProgressTone.track))
                .contentShape(Circle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .accessibilityLabel(button.spoken ?? button.title)
    }

    private func content(of step: TodayStep) -> BlockContent {
        var content = BlockContent(title: step.name, detail: step.value)
        let log = TabPrimaryAction.Mode.log
        switch step.task {
        case .meal(let slot):
            let byHand = BlockButton(title: log.title, symbol: "plus", spoken: log.spoken) { actions.logMeal(slot) }
            let mode = TabPrimaryAction.mode(purchases)
            if mode == .scan, let primaryAction {
                content.main = BlockButton(title: mode.title, symbol: mode.symbol, spoken: mode.spoken) {
                    primaryAction.tap(purchases, meal: slot)
                }
                content.second = byHand
            } else {
                content.main = byHand
            }
        case .workout:
            if metrics.state == .inProgress {
                content.main = BlockButton(title: String(localized: "Continue"), symbol: "play.fill",
                                           spoken: String(localized: "Continue workout"), action: startWorkout)
            } else {
                content.detail = metrics.posterExercises.isEmpty ? nil
                    : TodayCount.session(exercises: metrics.posterExercises.count,
                                         sets: metrics.posterExercises.reduce(0) { $0 + $1.sets.count })
                content.main = BlockButton(title: String(localized: "Start", comment: "Balance action button"), symbol: "play.fill",
                                           spoken: String(localized: "Start workout"), action: startWorkout)
                content.second = BlockButton(title: TodayWords.view, symbol: "chevron.right",
                                             spoken: String(localized: "See workout"), action: actions.openTrain)
            }
        case .sleep:
            content.detail = String(localized: "Goal \(HealthFormat.sleep(minutes: metrics.sleepGoalMinutes))",
                                    comment: "Pillar chart: label on the sleep goal's line, Goal 8 h")
            content.main = BlockButton(title: log.title, symbol: "plus",
                                       spoken: String(localized: "Log last night's sleep", comment: "Dock sleep button"),
                                       action: actions.logSleep)
        case .weighIn:
            if let last = daily.latestWeight {
                content.detail = String(localized: "Last \(store.unit.bodyWeight(last.kg)), \(last.date.formatted(.relative(presentation: .named)))",
                                        comment: "Last weigh-in and when, as the system writes a past day: Last 74.2 kg, yesterday")
            }
            content.main = BlockButton(title: log.title, symbol: "plus", spoken: String(localized: "Log weight"),
                                       action: actions.logWeight)
        case .stretch, .own:
            let done = BlockButton(title: String(localized: "Done"), symbol: "checkmark", spoken: TodayWords.markDone) {
                tick(step.task)
            }
            if step.task == .stretch, purchases?.isPro == true {
                // One played to the end ticks it by itself.
                let start = String(localized: "Start", comment: "Balance action button")
                content.main = BlockButton(title: start, symbol: "play.fill", spoken: "\(start), \(step.name)", action: actions.openStretches)
                content.second = done
            } else {
                content.main = done
            }
        }
        return content
    }

    private var waterContent: BlockContent {
        let bottle = metrics.defaultBottle
        return BlockContent(title: DayRing.water.title,
                            detail: TodayWords.left(DailyStore.inLitres(max(0, metrics.waterTarget - metrics.waterMl))),
                            main: BlockButton(title: "+" + DailyStore.litres(bottle.ml), symbol: "drop.fill",
                                              spoken: WaterShelfText.addSpoken(bottle)) { actions.addWater(bottle) })
    }

    private var walkContent: BlockContent {
        BlockContent(title: DayRing.steps.title, detail: TodayWords.left(metrics.stepsLeft.formatted()),
                     main: BlockButton(title: TabPrimaryAction.Mode.log.title, symbol: "plus",
                                       spoken: String(localized: "Log a walk", comment: "Dock walk button")) { actions.quickLog(.steps) })
    }

    private func finishBlock(above: LineLink?, below: LineLink?) -> some View {
        LineRow(above: above, below: below, centre: size.titleCentre, minHeight: size.block, size: size) {
            DoneNode(size: size.node, draws: finishPop > 0)
                .successPop(trigger: finishPop, peak: 1.16)
        } content: {
            VStack(alignment: .leading, spacing: layout.value(3, 6)) {
                blockTitle(String(localized: "All done", comment: "Beside “Your day”: every habit that counts today is done"))
                if streak > 1 {
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: size.detail * 0.9 * scale, weight: .semibold))
                        Text(verbatim: TodayWords.daysInARow(streak))
                            .goalFont(size.detail, .semibold, digits: true)
                            .lineLimit(2)
                    }
                    .foregroundStyle(DS.silver)
                }
            }
            .padding(.top, size.titleTop)
            .padding(.bottom, size.foot)
            .padding(.trailing, hasMascot ? TodayMascot.width(standHeight: size.stands) + layout.value(3, 16) : 0)
        }
        .anchorPreference(key: MascotSpot.self, value: .bounds) { $0 }
        .accessibilityElement(children: .combine)
    }

    // MARK: Doing

    private func act(on step: TodayStep) {
        switch step.task {
        case .meal(let slot):
            if step.isDone { actions.openFood() } else { actions.logMeal(slot) }
        case .sleep:
            if step.isDone, metrics.lastNightMinutes != nil { actions.openPillar(.sleep) } else { actions.logSleep() }
        case .weighIn:
            if step.isDone { actions.weightHistory() } else { actions.logWeight() }
        case .workout:
            actions.openTrain()
        case .stretch, .own:
            tick(step.task)
        }
    }

    /// What Train's own Start does: a suggestion is planned on today first,
    /// then the workout player opens over Today, and closes back to it.
    private func startWorkout() {
        if metrics.state == .recommended { actions.planDay(metrics.posterGroups) }
        WorkoutPlayer.shared.open(store: store)
        // Nothing in it to begin with: Train, where exercises are added.
        if !WorkoutPlayer.shared.isOpen { actions.openTrain() }
    }

    @ViewBuilder
    private func menu(_ step: TodayStep) -> some View {
        if case .meal(let slot) = step.task {
            // The Food page, for a list without the ring that opens it.
            Button(String(localized: "food.page", defaultValue: "Food", comment: "The Food page: its title, and the card on Today that opens it"),
                   systemImage: "fork.knife") { actions.openFood() }
            if step.isDone { Button(TabPrimaryAction.Mode.log.title, systemImage: "plus") { actions.logMeal(slot) } }
        }
        Button(TodayWords.reorder, systemImage: "arrow.up.arrow.down") { arrange(false) }
        if daily.routine.line.contains(step.task) {
            Button(TodayWords.takeOff, systemImage: "minus.circle") {
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) {
                    daily.editRoutine { routine, today in routine.remove(step.task, on: today) }
                }
            }
        }
    }

    // MARK: Pieces

    /// When a meal's tick pops as the three are in, one after another.
    private func mealPlace(_ step: TodayStep) -> Double? {
        guard case .meal(let slot) = step.task, let place = MealSlot.main.firstIndex(of: slot) else { return nil }
        return Double(place) * 0.12
    }

    @ViewBuilder
    private func symbol(_ step: TodayStep, size: CGFloat) -> some View {
        if case .own = step.task {
            // The member's pick, as they saw it.
            Image(systemName: step.symbol).font(.system(size: size, weight: .semibold))
        } else {
            StyledSymbol(name: step.symbol, size: size, weight: .semibold)
        }
    }

    private func glyph(_ name: String) -> some View {
        StyledSymbol(name: name, size: size.node * 0.42, weight: .semibold)
    }

    private func spoken(_ step: TodayStep) -> String {
        let state: String? = switch step.state {
        case .done: String(localized: "today.state.done", defaultValue: "Done", comment: "Today's workout state: finished (not the Done button)")
        case .missed: String(localized: "Missed", comment: "Eating check-in: protein well short")
        case .todo: TodayWords.notDone
        case .quiet: nil
        }
        return [state, step.value].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Along the line

private enum LineLink { case done, ahead, dashed }

/// Held for its menu, a row lifts off the card with the card's own ground
/// under it.
private struct HeldRow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(DS.surfaceRaised.padding(.horizontal, -Lifted.margin))
            .contentShape(.contextMenuPreview, Lifted())
    }

    private struct Lifted: Shape {
        static let margin: CGFloat = 8

        func path(in rect: CGRect) -> Path {
            RoundedRectangle(cornerRadius: 16, style: .continuous).path(in: rect.insetBy(dx: -Self.margin, dy: 0))
        }
    }
}

/// Where the mascot stands: beside the next thing to do.
private struct MascotSpot: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// A row with its node on the line, the line running through it.
private struct LineRow<Node: View, Content: View>: View {
    let above: LineLink?
    let below: LineLink?
    /// The node's centre from the row's top; in the middle when nil.
    var centre: CGFloat? = nil
    let minHeight: CGFloat
    let size: LineSize
    @ViewBuilder let node: Node
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: centre == nil ? .leading : .topLeading)
            .padding(.leading, size.column + size.gap)
            .background {
                GeometryReader { box in
                    let y = centre ?? box.size.height / 2
                    ZStack(alignment: .topLeading) {
                        if let above { thread(above, height: y, y: 0) }
                        if let below { thread(below, height: max(0, box.size.height - y), y: y) }
                        node.position(x: size.column / 2, y: y)
                    }
                }
            }
    }

    @ViewBuilder
    private func thread(_ link: LineLink, height: CGFloat, y: CGFloat) -> some View {
        Group {
            if link == .dashed {
                DashedThread(width: size.thread)
            } else {
                Rectangle().fill(link == .done ? ProgressTone.reached : ProgressTone.idle)
            }
        }
        .frame(width: size.thread, height: height)
        .offset(x: (size.column - size.thread) / 2, y: y)
        .accessibilityHidden(true)
    }
}

private struct DashedThread: View {
    let width: CGFloat

    var body: some View {
        GeometryReader { box in
            Path { path in
                path.move(to: CGPoint(x: width / 2, y: 0))
                path.addLine(to: CGPoint(x: width / 2, y: box.size.height))
            }
            .stroke(ProgressTone.idle, style: StrokeStyle(lineWidth: width, dash: [4, 5]))
        }
    }
}

/// A green tick, or an orange "!" for a night under its goal.
private struct DoneNode: View {
    var isMissed = false
    let size: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Until it's on screen: the tick then draws in.
    @State private var waiting: Bool

    init(isMissed: Bool = false, size: CGFloat, draws: Bool = false) {
        self.isMissed = isMissed
        self.size = size
        _waiting = State(initialValue: draws)
    }

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: isMissed ? [ProgressTone.missedTop, ProgressTone.missed]
                                                          : [ProgressTone.reachedTop, ProgressTone.reached],
                                         startPoint: .top, endPoint: .bottom))
            if isMissed {
                Image(systemName: "exclamationmark")
                    .font(.system(size: size * 0.5, weight: .heavy))
            } else {
                DrawnCheck(size: size * 0.46, weight: .heavy, waiting: waiting)
            }
        }
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .scaleEffect(waiting && !reduceMotion ? 0.6 : 1)
        .onAppear {
            guard waiting else { return }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.4)) { waiting = false }
        }
        .accessibilityHidden(true)
    }
}

/// How much of an action is done, on its node's edge.
private struct BegunArc: View {
    let share: Double
    let lineWidth: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().strokeBorder(ProgressTone.idle, lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: share)
                .stroke(ProgressTone.missed, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(reduceMotion ? nil : ProgressMotion.change, value: share)
    }
}

/// Still to come: a grey ring round the action's symbol, orange as far as
/// it's done.
private struct AheadNode<Glyph: View>: View {
    let size: CGFloat
    var begun: Double? = nil
    @ViewBuilder let glyph: Glyph

    var body: some View {
        ZStack {
            Circle().fill(DS.surfaceRaised)
            Circle().fill(ProgressTone.idle.opacity(0.35))
            if let begun, begun > 0 {
                BegunArc(share: begun, lineWidth: size * 0.09)
            } else {
                Circle().strokeBorder(ProgressTone.idle, lineWidth: 2)
            }
            glyph.foregroundStyle(ProgressTone.text2)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

