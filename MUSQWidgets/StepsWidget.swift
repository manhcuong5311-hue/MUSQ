//
//  StepsWidget.swift
//  MUSQWidgets
//
//  The Steps widget (2026-11-30, owner: steps on the Lock Screen of every
//  iPhone, Dynamic Island or not): today's steps on the Lock Screen —
//  circular (a gauge with the number), rectangular ("6,240 steps", a bar,
//  "1,760 to go · 14:05") and inline ("6,240 steps · 14:05").
//
//  Fed by the App Group TodaySnapshot the app writes after each Apple Health
//  read (`LiveActivityManager`). The extension can't read Health itself (no
//  entitlement, and Health is locked with the phone), so the number is as
//  fresh as MUSQ's last read — on opening the app, while it's open, and the
//  background wakes HealthKit gives it, at most hourly — and always says
//  when that was. An earlier day's count, or none, shows a calm placeholder,
//  never a made-up 0. The app reloads this widget only when the count moves
//  by 50 or more or crosses the goal (`TodaySnapshot.save`); the timeline's
//  own reload every half hour picks up smaller moves.
//

import SwiftUI
import WidgetKit

struct StepsEntry: TimelineEntry {
    let date: Date
    let snapshot: TodaySnapshot
    let style: IslandStyle
}

struct StepsProvider: TimelineProvider {
    func placeholder(in context: Context) -> StepsEntry {
        StepsEntry(date: Date(), snapshot: .sample, style: .current)
    }

    func getSnapshot(in context: Context, completion: @escaping (StepsEntry) -> Void) {
        let snap = context.isPreview ? .sample : (TodaySnapshot.load() ?? .empty)
        completion(StepsEntry(date: Date(), snapshot: snap.normalized(), style: .current))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StepsEntry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        let stored = TodaySnapshot.load() ?? .empty
        // At midnight yesterday's count goes (the placeholder) even when
        // WidgetKit doesn't reload on time.
        let midnight = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now))
            ?? now.addingTimeInterval(24 * 3600)
        let entries = [
            StepsEntry(date: now, snapshot: stored.normalized(for: now), style: .current),
            StepsEntry(date: midnight, snapshot: stored.normalized(for: midnight), style: .current),
        ]
        let next = min(now.addingTimeInterval(30 * 60), midnight.addingTimeInterval(60))
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

struct StepsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppGroup.WidgetKind.steps, provider: StepsProvider()) { entry in
            StepsWidgetView(entry: entry)
        }
        .configurationDisplayName(L("Steps"))
        .description(L("Today's steps from Apple Health, as of MUSQ's last update."))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct StepsWidgetView: View {
    var entry: StepsEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let theme = WidgetTheme(entry.style)
        let s = entry.snapshot
        Group {
            switch family {
            case .accessoryRectangular:
                StepsRectangular(s: s, theme: theme)
            case .accessoryInline:
                StepsInline(s: s)
            default:
                StepsCircular(s: s, theme: theme)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(MUSQLink.today)
    }
}

// MARK: - Words

private extension TodaySnapshot {
    /// "1,760 to go" or "Goal reached".
    var stepsLeftText: String {
        stepsReached ? L("Goal reached") : L("\(WidgetFormat.steps(stepsLeft ?? 0)) to go")
    }

    /// "14:05": when MUSQ last read Apple Health.
    var asOfTime: String? {
        stepsAsOf?.formatted(date: .omitted, time: .shortened)
    }

    /// No count to show: MUSQ hasn't read today's yet (an earlier day's
    /// snapshot), or Apple Health isn't connected.
    var placeholderLine: String {
        stepsGoal == nil ? L("Open MUSQ to count steps") : "\(L("New day")) · \(L("Open MUSQ"))"
    }
}

// MARK: - Circular

/// A gauge of today's steps against the goal with the number in it.
private struct StepsCircular: View {
    var s: TodaySnapshot
    var theme: WidgetTheme

    var body: some View {
        if let steps = s.steps {
            switch theme.style {
            case .bold:
                Gauge(value: s.stepsProgress) {
                    Image(systemName: "figure.walk")
                } currentValueLabel: {
                    number(steps, size: 15, weight: .heavy)
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .widgetAccentable()
            case .glass:
                Gauge(value: s.stepsProgress) {
                    Image(systemName: "figure.walk")
                } currentValueLabel: {
                    number(steps, size: 14, weight: .bold)
                }
                .gaugeStyle(.accessoryCircular)
                .widgetAccentable()
            case .minimal:
                ZStack {
                    AccessoryWidgetBackground().opacity(0.6)
                    MetricRing(progress: s.stepsProgress, color: .primary, theme: theme, lineWidth: 2)
                        .padding(3)
                    VStack(spacing: 0) {
                        Image(systemName: "figure.walk").font(.system(size: 9, weight: .semibold)).opacity(0.7)
                        number(steps, size: 13, weight: .regular)
                    }
                    .padding(.horizontal, 6)
                }
            }
        } else {
            // Calm placeholder: the walker and a dash, never a 0.
            ZStack {
                AccessoryWidgetBackground().opacity(0.6)
                VStack(spacing: 1) {
                    Image(systemName: "figure.walk").font(.system(size: 14, weight: .semibold))
                    Text(verbatim: "—").musqNumber(13, .semibold).opacity(0.7)
                }
            }
        }
    }

    /// "6,240", or "12K" from ten thousand, where five digits and a mark
    /// would shrink too far in the ring.
    private func number(_ steps: Int, size: CGFloat, weight: Font.Weight) -> some View {
        Text(steps >= 10_000 ? WidgetFormat.compactSteps(steps) : WidgetFormat.steps(steps))
            .musqNumber(size, weight)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

// MARK: - Rectangular

/// "6,240 steps", a bar, "1,760 to go · 14:05".
private struct StepsRectangular: View {
    var s: TodaySnapshot
    var theme: WidgetTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 12, weight: .bold))
                    .widgetAccentable()
                Text(s.steps.map { WidgetFormat.steps($0) } ?? "—")
                    .musqNumber(17, theme.style == .minimal ? .regular : .bold)
                Text(L("steps"))
                    .musqNumber(12, .medium)
                    .opacity(0.7)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            if theme.style == .minimal {
                StepsGoalBar(progress: s.steps == nil ? 0 : s.stepsProgress, color: .primary,
                             track: .primary.opacity(0.2))
                    .frame(height: 2)
                    .padding(.vertical, 2)
            } else {
                Gauge(value: s.steps == nil ? 0 : s.stepsProgress) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .tint(theme.style == .bold ? .white : nil)
                    .widgetAccentable()
            }

            Group {
                if s.steps != nil {
                    Text(s.asOfTime.map { "\(s.stepsLeftText) · \($0)" } ?? s.stepsLeftText)
                } else {
                    Text(s.placeholderLine)
                }
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Inline

/// "6,240 steps · 14:05" above the clock (the date line), shortened when
/// the line is narrow.
private struct StepsInline: View {
    var s: TodaySnapshot

    var body: some View {
        if let steps = s.steps {
            let count = L("\(WidgetFormat.steps(steps)) steps")
            ViewThatFits {
                if let time = s.asOfTime {
                    Label("\(count) · \(time)", systemImage: "figure.walk")
                }
                Label(count, systemImage: "figure.walk")
            }
        } else {
            Label("\(L("Steps")) · \(L("Open MUSQ"))", systemImage: "figure.walk")
        }
    }
}

// MARK: - Previews

private extension TodaySnapshot {
    static var previewStepsReached: TodaySnapshot {
        var s = TodaySnapshot.sample
        s.steps = 9_120
        return s
    }

    static var previewNewDay: TodaySnapshot {
        var s = TodaySnapshot.sample
        s.steps = nil
        s.stepsAsOf = nil
        return s
    }
}

#Preview("Steps circular", as: .accessoryCircular) {
    StepsWidget()
} timeline: {
    StepsEntry(date: .now, snapshot: .sample, style: .bold)
    StepsEntry(date: .now, snapshot: .sample, style: .glass)
    StepsEntry(date: .now, snapshot: .sample, style: .minimal)
    StepsEntry(date: .now, snapshot: .previewNewDay, style: .bold)
}

#Preview("Steps rectangular", as: .accessoryRectangular) {
    StepsWidget()
} timeline: {
    StepsEntry(date: .now, snapshot: .sample, style: .bold)
    StepsEntry(date: .now, snapshot: .previewStepsReached, style: .glass)
    StepsEntry(date: .now, snapshot: .sample, style: .minimal)
    StepsEntry(date: .now, snapshot: .previewNewDay, style: .bold)
    StepsEntry(date: .now, snapshot: .empty, style: .bold)
}

#Preview("Steps inline", as: .accessoryInline) {
    StepsWidget()
} timeline: {
    StepsEntry(date: .now, snapshot: .sample, style: .bold)
    StepsEntry(date: .now, snapshot: .previewNewDay, style: .bold)
}
