//
//  QuickLogTabs.swift
//  GymWorkout
//
//  The quick log's three tabs (2026-12-24, the owner's pick "A · Ba vòng"):
//  Today's own rings for food, water and steps, in the member's own order,
//  so what's logged under them fills its ring at once. The tab picked
//  stands on a white card that slides from one to the next.
//
//  The colours are Today's (`GoalTone`): grey, nothing logged yet; orange,
//  not enough yet; green, enough.
//
//  While the keyboard is up on a phone each tab is one low line, its ring
//  beside its name, so what the words read as stays in sight.
//

import SwiftUI

struct QuickLogTabs: View {
    let selection: QuickLogKind
    /// One low line each: the keyboard is up.
    var isCompact = false
    /// Where the List's cards start (`quickLogCardInset`), so both line up.
    var sideInset: CGFloat = 16
    /// The sheet's one way to switch, which also clears what the tab before
    /// heard or read.
    let pick: (QuickLogKind) -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var space

    /// The List's coordinate space, where a card's edge is measured.
    nonisolated static let listSpace = "quicklog.list"

    var body: some View {
        let routine = daily.routine
        HStack(alignment: .top, spacing: layout.value(6, 10)) {
            ForEach((routine.rings + routine.ringsAside).map { QuickLogKind(ring: $0) }, id: \.self) { kind in
                tab(kind)
            }
        }
        // Read in order, as tabs.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        .padding(.horizontal, sideInset)
        .animation(.snappy(duration: 0.28), value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func tab(_ kind: QuickLogKind) -> some View {
        let isOn = kind == selection
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return Button { pick(kind) } label: {
            QuickLogTabLabel(kind: kind, isOn: isOn, isCompact: isCompact)
                .background {
                    if isOn {
                        Color.clear
                            .progressCard(radius: 22)
                            // Reduce Motion: it fades from one to the other.
                            .matchedGeometryEffect(id: reduceMotion ? "\(kind)" : "card", in: space)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 22)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// One tab's ring, name and what's left. Apart from the tabs, so typing in
/// the sheet never works the day's numbers out again.
private struct QuickLogTabLabel: View {
    let kind: QuickLogKind
    let isOn: Bool
    let isCompact: Bool

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(AppleHealth.self) private var health
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Where the day stands on it.
    private struct Standing {
        /// Nil: no goal, an empty ring.
        var share: Double?
        var reached = false
        /// Nil: nothing known yet.
        var note: String?
    }

    var body: some View {
        let standing = standing
        let side: CGFloat = isCompact ? 32 : layout.value(56, 68)
        let arrangement = isCompact ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 9))
        arrangement {
            TodayRing(progress: standing.share ?? 0, reached: standing.reached, size: side, lineWidth: side * 0.114,
                      track: isOn ? ProgressTone.idle : ProgressTone.neutral)
                .overlay {
                    StyledSymbol(name: kind.ring.symbol, size: side * 0.36)
                        .foregroundStyle(isOn ? DS.silver : ProgressTone.text2)
                }
            VStack(spacing: 3) {
                Text(verbatim: kind.tabTitle)
                    .goalFont(layout.value(15, 16.5), .semibold)
                    .trackingEm(-0.012, size: 15)
                    .foregroundStyle(isOn ? DS.silver : ProgressTone.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if !isCompact { note(standing) }
            }
        }
        .padding(.vertical, isCompact ? 8 : 12)
        .padding(.horizontal, isCompact ? 6 : 4)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        // In the label: a tab's value is whether it's the one picked.
        .accessibilityLabel(L10n.labelList([kind.tabTitle, standing.note ?? ""]))
    }

    private func note(_ standing: Standing) -> some View {
        HStack(spacing: 4) {
            if standing.reached {
                ProgressMark(kind: .reached, size: layout.value(12, 13.5) * typeSize.goalScale)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
            Text(verbatim: standing.note ?? "–")
                .goalFont(layout.value(12, 13.5), .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
                .contentTransition(.numericText())
                .lineLimit(typeSize >= .xxLarge ? 2 : 1)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
        }
    }

    private var standing: Standing {
        let now = Date()
        let metrics = TodayMetrics(store: store, daily: daily, plan: BalanceBuilder.plan(store: store, health: health),
                                   now: now, health: health)
        switch kind {
        case .food:
            let food = TodayFood(metrics: metrics, daily: daily, store: store)
            return Standing(share: food.share, reached: food.reached, note: note(food))
        case .water:
            // The amount is the doctor's: no goal to fill.
            guard metrics.waterCounts else { return Standing(note: DailyStore.inLitres(metrics.waterMl)) }
            return Standing(share: metrics.waterProgress, reached: metrics.waterReached,
                            note: metrics.waterReached ? TodayWords.enoughWater
                                : TodayWords.left(DailyStore.inLitres(metrics.waterTarget - metrics.waterMl)))
        case .steps:
            guard metrics.stepsKnown else { return Standing() }
            return Standing(share: metrics.stepsProgress, reached: metrics.stepsReached,
                            note: metrics.stepsReached ? TodayWords.reached
                                : TodayWords.left(String(localized: "\(metrics.stepsLeft) steps", comment: "Steps today: 6,240 steps")))
        }
    }

    private func note(_ food: TodayFood) -> String {
        func amount(_ number: Int) -> String {
            food.countsProtein ? String(localized: "\(number) g protein")
                : String(localized: "\(number.formatted()) kcal", comment: "Energy eaten today: 1,240 kcal")
        }
        switch food.standing {
        case .noGoal: return amount(food.eaten)
        case .left(let left): return TodayWords.left(amount(left))
        case .reached: return TodayWords.reached
        case .over(let over): return TodayWords.over(over)
        }
    }
}

extension QuickLogKind {
    init(ring: DayRing) {
        switch ring {
        case .food: self = .food
        case .water: self = .water
        case .steps: self = .steps
        }
    }

    /// Its ring on Today.
    var ring: DayRing {
        switch self {
        case .food: return .food
        case .water: return .water
        case .steps: return .steps
        }
    }

    var tabTitle: String {
        switch self {
        case .water: return String(localized: "Water", comment: "Quick log tab, as VoiceOver says it: logs water")
        case .steps: return String(localized: "quicklog.tab.walk", defaultValue: "Walk",
                                   comment: "Quick log tab, under one of three rings side by side: keep it to one short word, the one the help text uses for this tab")
        case .food: return String(localized: "Food", comment: "Quick log tab, as VoiceOver says it: logs a meal")
        }
    }
}

extension View {
    /// On a card's row background in the quick log's List: reports how far
    /// in from the List's edge the card sits (the List picks it by device
    /// and width), so the tabs over the List line up with its cards wherever
    /// it's shown. Only a margin a card could have counts, never a row
    /// caught mid-transition.
    func quickLogCardInset(_ report: @escaping (CGFloat) -> Void) -> some View {
        onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .named(QuickLogTabs.listSpace)).minX
        } action: { inset in
            if inset >= 0, inset <= 80 { report(inset.rounded()) }
        }
    }

    /// Rows fade out as they scroll up under the title and the tabs, over
    /// whatever ground is behind them.
    func fadesAtTop(_ height: CGFloat = 12) -> some View {
        mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: height)
                Color.black
            }
            .ignoresSafeArea()
        }
    }
}
