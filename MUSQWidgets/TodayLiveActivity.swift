//
//  TodayLiveActivity.swift
//  MUSQWidgets
//
//  The opt-in Today Live Activity: water ring, kcal eaten / target, meals and
//  the next training day, with +250 ml (AddWaterIntent, run in the app) and
//  Log meal (opens musq://quicklog/food). Drawn in IslandStyle.current.
//
//  2026-11-30 (owner: "có thể thêm vào dynamic islands không? Với màn hình
//  phụ khoá với iphone thường"): with Apple Health connected the activity
//  leads with today's steps — compact: a steps ring and "6.2K"; minimal:
//  the ring; expanded: the count big, a goal bar, "1,760 to go · 14:05",
//  water and kcal small, the two buttons; Lock Screen (what an iPhone
//  without a Dynamic Island shows, and StandBy): the ring, "6,240 steps",
//  "1,760 to go · water · kcal" and "as of 14:05", under Apple's 160 pt,
//  with the buttons. The count is as fresh as MUSQ's last Health read (the
//  app pushes on each one), so it always says when that was. Without Health
//  the water and kcal layouts stay as they were. A new day not read yet
//  shows a dash, never yesterday's count or a 0.
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct TodayLiveActivity: Widget {
    /// Previews pin a style; the real widget reads the shared setting.
    var style: IslandStyle? = nil

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TodayActivityAttributes.self) { context in
            let theme = WidgetTheme(style ?? context.state.style ?? .current,
                                    stepsHue: context.state.stepsTone ?? .current)
            let isOld = context.state.isOld(attributesDay: context.attributes.day, isStale: context.isStale)
            let state = isOld ? context.state.newDay : context.state
            Group {
                if state.showsSteps {
                    TodayStepsLockScreenView(state: state, theme: theme, isNewDay: isOld)
                } else {
                    TodayLockScreenView(state: state, theme: theme, isNewDay: isOld)
                }
            }
            .activityBackgroundTint(theme.activityBackground)
            .activitySystemActionForegroundColor(theme.systemActionTint)
            .widgetURL(MUSQLink.today)
        } dynamicIsland: { context in
            let theme = WidgetTheme(style ?? context.state.style ?? .current,
                                    stepsHue: context.state.stepsTone ?? .current)
            // Past midnight without an update (the app suspended): yesterday's
            // numbers must not read as today's — zeros and "New day".
            let isOld = context.state.isOld(attributesDay: context.attributes.day, isStale: context.isStale)
            let state = isOld ? context.state.newDay : context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if state.showsSteps {
                        TodayStepsIslandCount(state: state, theme: theme)
                    } else {
                        TodayIslandMetric(title: L("Water"), value: WidgetFormat.litres(state.waterML), unit: "L",
                                          progress: state.waterProgress, color: theme.islandWater,
                                          icon: "drop.fill", theme: theme)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if state.showsSteps {
                        TodayStepsIslandSide(state: state, theme: theme)
                    } else {
                        TodayIslandMetric(title: L("Kcal"), value: WidgetFormat.number(state.kcalEaten), unit: nil,
                                          progress: state.kcalProgress, color: theme.islandKcal,
                                          icon: "flame.fill", theme: theme, trailing: true, sensitive: true)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    if !state.showsSteps {
                        TodayIslandCenter(state: state, theme: theme, isNewDay: isOld)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if state.showsSteps {
                        VStack(spacing: 8) {
                            StepsGoalBar(progress: state.stepsProgress, color: theme.islandSteps,
                                         track: .white.opacity(0.16))
                                .frame(height: 6)
                            Text(state.stepsLine(isNewDay: isOld))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            TodayActions(theme: theme, onDark: true, height: 32)
                        }
                        .padding(.top, 4)
                    } else {
                        TodayActions(theme: theme, onDark: true, height: 34)
                            .padding(.top, 6)
                    }
                }
            } compactLeading: {
                if state.showsSteps {
                    // The steps ring with the walker small in it.
                    StepsRingGlyph(progress: state.stepsProgress, color: theme.islandSteps, theme: theme,
                                   lineWidth: theme.style == .minimal ? 2 : 2.8, glyph: 9)
                        .frame(width: 23, height: 23)
                        .padding(.leading, 2)
                } else {
                    // The glyph alone, at the workout glyph's size: a ring
                    // around an 8 pt drop read as a blob at arm's length.
                    Image(systemName: "drop.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.islandWater)
                        .padding(.leading, 2)
                }
            } compactTrailing: {
                if state.showsSteps {
                    // "6.2K", "10K" from ten thousand: the full count would
                    // widen the island, and "10.4K" / "10,4 N" didn't fit
                    // the 44 pt (2026-11-30 review). The scale factor only
                    // guards a wider locale.
                    Text(state.steps.map { WidgetFormat.compactSteps($0) } ?? "—")
                        .musqNumber(15, theme.style == .minimal ? .medium : .bold)
                        .foregroundStyle(theme.islandSteps)
                        .contentTransition(.numericText(value: Double(state.steps ?? 0)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: 44, alignment: .trailing)
                        .padding(.trailing, 2)
                } else {
                    // Compact form ("1.4K"): the full number widened the island
                    // into the status bar.
                    Text(WidgetFormat.compact(state.kcalEaten))
                        .musqNumber(15, theme.style == .minimal ? .medium : .bold)
                        .foregroundStyle(theme.islandKcal)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)   // "1,4 mil" (es, pt-BR) is wider than the slot
                        .frame(maxWidth: 44, alignment: .trailing)
                        .privacySensitive()
                        .padding(.trailing, 2)
                }
            } minimal: {
                if state.showsSteps {
                    StepsRingGlyph(progress: state.stepsProgress, color: theme.islandSteps, theme: theme,
                                   lineWidth: theme.style == .minimal ? 2 : 3, glyph: 8)
                } else {
                    // The water ring alone: the progress is the information.
                    MetricRing(progress: state.waterProgress, color: theme.islandWater, theme: theme,
                               lineWidth: theme.style == .minimal ? 2 : 3.5)
                }
            }
            .keylineTint(state.showsSteps ? theme.islandSteps : theme.islandWater)
            .contentMargins(.horizontal, 18, for: .expanded)
            .widgetURL(MUSQLink.today)
        }
    }
}

// MARK: - Island pieces

private struct TodayIslandMetric: View {
    var title: String
    var value: String
    var unit: String?
    var progress: Double
    var color: Color
    var icon: String
    var theme: WidgetTheme
    var trailing = false
    var sensitive = false

    var body: some View {
        HStack(spacing: 8) {
            if trailing { numbers }
            MetricRing(progress: progress, color: color, theme: theme)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(color)
                }
                .frame(width: 38, height: 38)
            if !trailing { numbers }
        }
        .frame(maxWidth: .infinity, alignment: trailing ? .trailing : .leading)
        .padding(.top, 4)
    }

    private var numbers: some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 0) {
            TrackedLabel(text: title, theme: theme, size: 10, color: .white.opacity(0.55))
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value).musqNumber(18, theme.numberWeight == .light ? .regular : .bold)
                if let unit {
                    Text(unit).musqNumber(11, .semibold).foregroundStyle(.white.opacity(0.6))
                }
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .privacySensitive(sensitive)
        }
    }
}

private struct TodayIslandCenter: View {
    var state: TodayActivityAttributes.ContentState
    var theme: WidgetTheme
    var isNewDay = false

    var body: some View {
        let next = state.nextLine(isNewDay: isNewDay)
        VStack(spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: state.lineIcon(isNewDay: isNewDay))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.islandAccent)
                Text(next.title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Text(next.detail)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.55))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.top, 4)
    }
}

/// +250 ml (intent, runs in the app) and Log meal (opens the app).
struct TodayActions: View {
    var theme: WidgetTheme
    var onDark: Bool
    var height: CGFloat

    var body: some View {
        HStack(spacing: 8) {
            Button(intent: AddWaterIntent(ml: 250)) {
                if onDark {
                    theme.darkPrimaryPill("+250 ml", "drop.fill", accent: theme.islandWater, height: height)
                } else {
                    theme.cardPrimaryPill("+250 ml", "drop.fill", accent: theme.cardWater, height: height)
                }
            }
            .buttonStyle(.plain)
            Link(destination: MUSQLink.quickLogFood) {
                if onDark {
                    theme.darkSecondaryPill(L("Log meal"), "fork.knife", height: height)
                } else {
                    theme.cardSecondaryPill(L("Log meal"), "fork.knife", height: height)
                }
            }
        }
    }
}

// MARK: - Lock Screen / banner

struct TodayLockScreenView: View {
    var state: TodayActivityAttributes.ContentState
    var theme: WidgetTheme
    var isNewDay = false

    var body: some View {
        let next = state.nextLine(isNewDay: isNewDay)
        VStack(spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                // Water ring with kcal ring nested inside (glass/minimal) or
                // a single bold ring with the litres in it (bold).
                ZStack {
                    MetricRing(progress: state.waterProgress, color: theme.cardWater, theme: theme)
                        .frame(width: 64, height: 64)
                    if theme.style == .bold {
                        VStack(spacing: -2) {
                            Text(WidgetFormat.litres(state.waterML))
                                .musqNumber(19, theme.numberWeight)
                                .foregroundStyle(theme.cardPrimary)
                            Text("L").musqNumber(10, .bold).foregroundStyle(theme.cardSecondary)
                        }
                    } else {
                        MetricRing(progress: state.kcalProgress, color: theme.cardKcal, theme: theme)
                            .frame(width: 44, height: 44)
                        Image(systemName: "drop.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.cardWater)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 0) {
                        stat(title: L("Water"), value: WidgetFormat.water(state.waterML),
                             detail: L("of \(WidgetFormat.water(state.waterTargetML))"), color: theme.cardWater,
                             emphasized: theme.style == .bold)
                        stat(title: L("Kcal"), value: WidgetFormat.number(state.kcalEaten),
                             detail: L("of \(WidgetFormat.number(state.kcalTarget))"), color: theme.cardKcal,
                             sensitive: true)
                        stat(title: L("Meals"), value: "\(state.mealsCount)",
                             detail: String(localized: "widget.today.mealsUnit", defaultValue: "\(state.mealsCount) meals",
                                            comment: "Live Activity: the small word under the number of meals logged today. The number isn't in it; it only picks the form: meal, meals"),
                             color: theme.cardPrimary)
                    }
                    HStack(spacing: 5) {
                        Image(systemName: state.lineIcon(isNewDay: isNewDay))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.style == .minimal ? theme.cardPrimary : theme.cardWorkout)
                        Text(next.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.cardPrimary)
                        Text(next.detail)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.cardSecondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            TodayActions(theme: theme, onDark: false, height: 36)
        }
        .padding(16)
    }

    private func stat(title: String, value: String, detail: String, color: Color,
                      emphasized: Bool = false, sensitive: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            TrackedLabel(text: title, theme: theme, size: 10, color: theme.cardSecondary)
            Text(value)
                .musqNumber(18, theme.numberWeight == .light ? .regular : .bold)
                .foregroundStyle(emphasized ? theme.cardPrimary : color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .privacySensitive(sensitive)
            Text(detail)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(theme.cardSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .privacySensitive(sensitive)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Steps (2026-11-30)

/// A progress ring with the walker in it: the compact and minimal island.
struct StepsRingGlyph: View {
    var progress: Double
    var color: Color
    var theme: WidgetTheme
    var lineWidth: CGFloat
    var glyph: CGFloat

    var body: some View {
        MetricRing(progress: progress, color: color, theme: theme, lineWidth: lineWidth)
            .overlay {
                Image(systemName: "figure.walk")
                    .font(.system(size: glyph, weight: .heavy))
                    .foregroundStyle(color)
            }
    }
}

/// A capsule bar of today's steps against the goal.
struct StepsGoalBar: View {
    var progress: Double
    var color: Color
    var track: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(color)
                    .frame(width: max(geo.size.height, geo.size.width * min(1, progress)))
                    .opacity(progress > 0 ? 1 : 0)
                    .widgetAccentable()
            }
        }
    }
}

/// Expanded island, leading: the steps ring and the count, big.
private struct TodayStepsIslandCount: View {
    var state: TodayActivityAttributes.ContentState
    var theme: WidgetTheme

    var body: some View {
        HStack(spacing: 9) {
            StepsRingGlyph(progress: state.stepsProgress, color: theme.islandSteps, theme: theme,
                           lineWidth: theme.style == .minimal ? 2 : 4, glyph: 13)
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                TrackedLabel(text: L("Steps"), theme: theme, size: 10, color: .white.opacity(0.55))
                Text(state.steps.map { WidgetFormat.steps($0) } ?? "—")
                    .musqNumber(24, theme.numberWeight == .light ? .regular : .heavy)
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(state.steps ?? 0)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }
}

/// Expanded island, trailing: water and kcal, small.
private struct TodayStepsIslandSide: View {
    var state: TodayActivityAttributes.ContentState
    var theme: WidgetTheme

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 4) {
                Text(WidgetFormat.water(state.waterML))
                    .musqNumber(14, theme.numberWeight == .light ? .regular : .bold)
                Image(systemName: "drop.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(theme.islandWater)
            }
            HStack(spacing: 4) {
                Text(verbatim: "\(WidgetFormat.number(state.kcalEaten)) kcal")
                    .musqNumber(14, theme.numberWeight == .light ? .regular : .bold)
                    .privacySensitive()
                Image(systemName: "flame.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(theme.islandKcal)
            }
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.top, 8)
    }
}

/// The Lock Screen card with steps (and what an iPhone without a Dynamic
/// Island shows on its Lock Screen): the steps ring, "6,240 steps", "1,760
/// to go · 1.5 L · 1420 kcal", "as of 14:05", and the two buttons — about
/// 140 pt, under Apple's 160. Always-On dims the colours and the buttons
/// (they can't be pressed there anyway).
struct TodayStepsLockScreenView: View {
    var state: TodayActivityAttributes.ContentState
    var theme: WidgetTheme
    var isNewDay = false

    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                StepsRingGlyph(progress: state.stepsProgress, color: theme.cardSteps, theme: theme,
                               lineWidth: theme.style == .minimal ? 2.5 : 7, glyph: 20)
                    .frame(width: 64, height: 64)
                    .opacity(dimmed ? 0.6 : 1)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(state.steps.map { WidgetFormat.steps($0) } ?? "—")
                            .musqNumber(28, theme.numberWeight)
                            .foregroundStyle(theme.cardPrimary)
                            .contentTransition(.numericText(value: Double(state.steps ?? 0)))
                        Text(state.steps.map { WidgetFormat.stepsUnit($0) } ?? L("steps"))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.cardSecondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    HStack(spacing: 4) {
                        Text(state.stepsLeftText(isNewDay: isNewDay))
                            .foregroundStyle(state.stepsReached && !dimmed ? theme.cardSteps : theme.cardPrimary)
                        Text(verbatim: "·").foregroundStyle(theme.cardSecondary)
                        Text(WidgetFormat.water(state.waterML))
                            .foregroundStyle(theme.cardSecondary)
                        Text(verbatim: "·").foregroundStyle(theme.cardSecondary)
                        Text(verbatim: "\(WidgetFormat.number(state.kcalEaten)) kcal")
                            .foregroundStyle(theme.cardSecondary)
                            .privacySensitive()
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    if let asOf = state.asOfText(isNewDay: isNewDay) {
                        Text(asOf)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.cardSecondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            TodayActions(theme: theme, onDark: false, height: 34)
                .opacity(dimmed ? 0.45 : 1)
        }
        .padding(16)
    }
}

extension TodayActivityAttributes.ContentState {
    /// "1,760 to go", "Goal reached", or "New day" on a card from an
    /// earlier day (its count is yesterday's).
    func stepsLeftText(isNewDay: Bool) -> String {
        if isNewDay || steps == nil { return L("New day") }
        if stepsReached { return L("Goal reached") }
        return L("\(stepsLeft ?? 0) to go")
    }

    /// "as of 14:05": when MUSQ last read Apple Health; nil on a new day.
    func asOfText(isNewDay: Bool) -> String? {
        guard !isNewDay, steps != nil, let stepsAsOf else { return nil }
        return L("as of \(stepsAsOf.formatted(date: .omitted, time: .shortened))")
    }

    /// The expanded island's line under the goal bar: "1,760 to go · 14:05",
    /// or "New day · Open MUSQ".
    func stepsLine(isNewDay: Bool) -> String {
        guard !isNewDay, steps != nil else { return "\(L("New day")) · \(L("Open MUSQ"))" }
        guard let stepsAsOf else { return stepsLeftText(isNewDay: false) }
        return "\(stepsLeftText(isNewDay: false)) · \(stepsAsOf.formatted(date: .omitted, time: .shortened))"
    }
}

// MARK: - New day

extension TodayActivityAttributes.ContentState {
    /// What a card from an earlier day shows after midnight: nothing logged
    /// yet (the app brings the real numbers on its next run).
    var newDay: Self {
        var s = self
        s.waterML = 0; s.kcalEaten = 0; s.mealsCount = 0
        s.trainedToday = false
        // Yesterday's steps aren't today's, and 0 would be a guess: a dash
        // until the app reads today's (the goal stays, and the layout).
        s.steps = nil
        s.stepsAsOf = nil
        return s
    }

    /// The training line, or "New day · Open MUSQ" on a card from an
    /// earlier day (its plan is yesterday's).
    func nextLine(isNewDay: Bool) -> (title: String, detail: String) {
        if isNewDay { return (L("New day"), L("Open MUSQ")) }
        return WidgetFormat.nextTraining(label: nextTrainingLabel, day: nextTrainingDay,
                                         time: nextTrainingTime, isTrainingDay: isTrainingDay,
                                         trainedToday: trainedToday)
    }

    func lineIcon(isNewDay: Bool) -> String {
        if isNewDay { return "sunrise.fill" }
        if trainedToday { return "checkmark.circle.fill" }
        return isTrainingDay ? "dumbbell.fill" : "moon.zzz.fill"
    }
}

// MARK: - Previews

private let todayPreviewAttributes = TodayActivityAttributes(day: Calendar.current.startOfDay(for: Date()))

extension TodayActivityAttributes.ContentState {
    /// Preview-only: workout done, next one tomorrow.
    static var previewTrained: Self {
        var s = sample
        s.waterML = 2750; s.kcalEaten = 2380; s.mealsCount = 4
        s.trainedToday = true
        s.nextTrainingLabel = "Legs"
        s.nextTrainingDay = Calendar.current.date(byAdding: .day, value: 1, to: Date())
        return s
    }
}

#Preview("Today lock · Bold", as: .content, using: todayPreviewAttributes) {
    TodayLiveActivity(style: .bold)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.previewTrained
    TodayActivityAttributes.ContentState.sampleWithoutSteps
}

#Preview("Today lock · Glass", as: .content, using: todayPreviewAttributes) {
    TodayLiveActivity(style: .glass)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.previewTrained
}

#Preview("Today lock · Minimal", as: .content, using: todayPreviewAttributes) {
    TodayLiveActivity(style: .minimal)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.previewTrained
}

#Preview("Today expanded · Bold", as: .dynamicIsland(.expanded), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .bold)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.sampleWithoutSteps
}

#Preview("Today expanded · Glass", as: .dynamicIsland(.expanded), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .glass)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}

#Preview("Today expanded · Minimal", as: .dynamicIsland(.expanded), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .minimal)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.previewTrained
}

#Preview("Today compact · Bold", as: .dynamicIsland(.compact), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .bold)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
    TodayActivityAttributes.ContentState.sampleWithoutSteps
}

#Preview("Today compact · Glass", as: .dynamicIsland(.compact), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .glass)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}

#Preview("Today compact · Minimal", as: .dynamicIsland(.compact), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .minimal)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}

#Preview("Today minimal · Bold", as: .dynamicIsland(.minimal), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .bold)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}

#Preview("Today minimal · Glass", as: .dynamicIsland(.minimal), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .glass)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}

#Preview("Today minimal · Minimal", as: .dynamicIsland(.minimal), using: todayPreviewAttributes) {
    TodayLiveActivity(style: .minimal)
} contentStates: {
    TodayActivityAttributes.ContentState.sample
}
