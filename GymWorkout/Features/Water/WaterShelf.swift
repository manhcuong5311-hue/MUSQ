//
//  WaterShelf.swift
//  GymWorkout
//
//  The bottle shelf (2026-11-29, the owner's layout "A · Kệ bình"): water
//  logged with the member's own bottles, simple and beautiful. A big bottle
//  fills to today's water against the target, with a gentle wave as water
//  goes in, "1.25 / 2.5 L" and how many of the default bottle are left under
//  it; then the member's bottles as tiles, each its glyph in its colour, its
//  name and size, and a dashed "Add bottle" tile. A tap on a tile logs that
//  bottle (the host's success haptic and Undo toast; the fill rises). Press
//  and hold one for a quarter, a half or three quarters of it, or to edit
//  it, make it the default or delete it.
//
//  On the quick log's Water tab, first, so its tiles are on the first
//  screen of a small phone and above the Undo toast (the say/type card, the
//  custom amount and today's glasses under it); and, without the big bottle
//  and with a tap opening the editor
//  (`WaterBottleEditor`), in the water settings ("Water & reminders"). The
//  host owns the editor sheet and the Undo (`onLog`, `onEdit`); the shelf
//  makes a bottle the default or deletes it itself, in `DailyStore`.
//
//  Reduce Motion: no wave, and the fill moves at once. VoiceOver: each tile
//  "Gym bottle, 750 ml", "Logs it", with its menu as actions; the big bottle
//  "1.25 of 2.5 litres" and what's left.
//

import SwiftUI
import UIKit

// MARK: - Shelf

struct WaterShelf: View {
    /// What a tap on a tile does.
    enum Mode {
        /// Logs the bottle: the quick log's Water tab, under the big bottle.
        case log
        /// Opens it in the editor: the water settings, no big bottle.
        case manage
    }

    var mode: Mode = .log
    /// Today's water and the day's target, in ml.
    var drunk = 0
    var target = 2_250
    /// The target counts: not with a heart or kidney condition, unless the
    /// member set their own. Without it the big bottle stays empty with a
    /// dashed outline and no quarter marks (as Today's dashed water ring
    /// shows no progress: the target hidden on purpose isn't a bottle to
    /// fill), and the doctor's line shows in place of what's left.
    var showsTarget = true
    /// Logs `ml` of a bottle: all of it from a tap, part from its menu.
    var onLog: (WaterBottle, Int) -> Void = { _, _ in }
    /// Opens the editor on a bottle, or on a new one (nil).
    var onEdit: (WaterBottle?) -> Void

    @Environment(DailyStore.self) private var daily
    /// Bumped per bottle as it's logged, for its tile's pop.
    @State private var pops: [UUID: Int] = [:]

    static let columns = 3

    var body: some View {
        VStack(spacing: 18) {
            if mode == .log { day }
            VStack(alignment: .leading, spacing: 10) {
                if mode == .log {
                    Text(WaterShelfText.eyebrow)
                        .font(.mono(10.5, .semibold))
                        .trackingEm(0.10, size: 10.5)
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .accessibilityAddTraits(.isHeader)
                }
                tiles
                if !daily.canAddBottle {
                    Text(WaterShelfText.full)
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: The day

    /// The big bottle, today's litres against the target, and what's left
    /// in the default bottle; one element for VoiceOver.
    private var day: some View {
        let bottle = daily.defaultBottle
        let left = bottle.countToGo(drunk: drunk, target: target)
        let litres = (Double(drunk) / 1_000).formatted(.number.precision(.fractionLength(0...2)))
        return VStack(spacing: 12) {
            WaterDayBottle(fraction: showsTarget ? Double(drunk) / Double(max(target, 1)) : 0, dashed: !showsTarget)
                .frame(width: 92, height: 150)
            VStack(spacing: 5) {
                BigValue(value: litres, unit: TodayWaterText.litresUnit(target: showsTarget ? target : nil), size: 30)
                Group {
                    if !showsTarget {
                        Text("Ask your doctor how much to drink.")
                            .foregroundStyle(DS.silver.opacity(0.65))
                    } else if left == 0 {
                        Label {
                            Text(WaterShelfText.reached)
                        } icon: {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(TodayTone.water)
                        }
                        .foregroundStyle(DS.silver.opacity(0.75))
                    } else {
                        Text(WaterShelfText.toGo(left, bottle))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver.opacity(0.65))
                    }
                }
                .font(.ui(13.5, .semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WaterShelfText.daySpoken(drunk: drunk, target: showsTarget ? target : nil))
        .accessibilityValue(!showsTarget ? String(localized: "Ask your doctor how much to drink.")
                            : left == 0 ? WaterShelfText.reached : WaterShelfText.toGoSpoken(left, bottle))
    }

    // MARK: Tiles

    private enum Item: Identifiable {
        case bottle(WaterBottle), add
        var id: String {
            switch self {
            case .bottle(let bottle): return bottle.id.uuidString
            case .add: return "add"
            }
        }
    }

    /// Three to a row, each row as tall as its tallest tile.
    private var tiles: some View {
        let items = daily.waterBottles.map(Item.bottle) + (daily.canAddBottle ? [.add] : [])
        let rows = stride(from: 0, to: items.count, by: Self.columns).map {
            Array(items[$0..<min($0 + Self.columns, items.count)])
        }
        return VStack(spacing: 10) {
            ForEach(rows.indices, id: \.self) { index in
                HStack(spacing: 10) {
                    ForEach(rows[index]) { item in
                        switch item {
                        case .bottle(let bottle): tile(bottle)
                        case .add: addTile
                        }
                    }
                    ForEach(0..<(Self.columns - rows[index].count), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// A tile is a menu whose tap is its primary action (log the bottle, or
    /// open it in the editor) and whose press and hold opens its menu. Not
    /// a button with `.contextMenu`: in a List row (the quick log, the
    /// water settings) a context menu belongs to the row as a whole, so a
    /// press and hold on any tile opened the first tile's menu (and its
    /// Delete deleted that bottle).
    private func tile(_ bottle: WaterBottle) -> some View {
        let tint = bottle.tint.color
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Menu {
            menu(bottle)
        } label: {
            VStack(spacing: 7) {
                WaterBottleGlyph(style: bottle.style)
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(tint.opacity(0.14)))
                VStack(spacing: 1) {
                    Text(bottle.displayName)
                        .font(.ui(13, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(DailyStore.litres(bottle.ml))
                        .font(.ui(12, .medium))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill(DS.silver.opacity(0.05)))
            .overlay(shape.strokeBorder(bottle.isDefault ? tint.opacity(0.6) : DS.silver.opacity(0.08),
                                        lineWidth: bottle.isDefault ? 1.5 : 1))
            .overlay(alignment: .topTrailing) {
                if bottle.isDefault {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(tint)
                        .padding(9)
                }
            }
            .contentShape(shape)
        } primaryAction: {
            switch mode {
            case .log: log(bottle, ml: bottle.ml)
            case .manage: onEdit(bottle)
            }
        }
        .menuStyle(.button)
        .buttonStyle(WaterTilePressStyle())
        .menuIndicator(.hidden)
        // A quarter first, as written, wherever the menu opens.
        .menuOrder(.fixed)
        .dsHover(.highlight, radius: 18)
        .successPop(trigger: pops[bottle.id, default: 0])
        .accessibilityLabel(bottle.isDefault ? WaterShelfText.spokenDefault(bottle) : WaterShelfText.spoken(bottle))
        .accessibilityHint(mode == .log ? WaterShelfText.logsIt : WaterShelfText.opensEditor)
        .accessibilityActions {
            if mode == .log {
                ForEach(WaterBottle.Portion.allCases.filter { $0 != .full }) { portion in
                    Button(WaterShelfText.portionAction(portion, of: bottle)) {
                        log(bottle, ml: portion.ml(of: bottle.ml))
                    }
                }
            }
            Button(String(localized: "Edit")) { onEdit(bottle) }
            if !bottle.isDefault {
                Button(WaterShelfText.makeDefault) { makeDefault(bottle) }
            }
            if daily.waterBottles.count > 1 {
                Button(String(localized: "Delete")) { delete(bottle) }
            }
        }
    }

    /// The tile's press-and-hold menu: part of the bottle (on the log's
    /// shelf), then edit, make it the default, delete it (never the last).
    @ViewBuilder
    private func menu(_ bottle: WaterBottle) -> some View {
        if mode == .log {
            Section {
                ForEach(WaterBottle.Portion.allCases) { portion in
                    Button(WaterShelfText.portion(portion, of: bottle)) {
                        log(bottle, ml: portion.ml(of: bottle.ml))
                    }
                }
            }
        }
        Section {
            Button(String(localized: "Edit"), systemImage: "pencil") { onEdit(bottle) }
            if !bottle.isDefault {
                Button(WaterShelfText.makeDefault, systemImage: "star") { makeDefault(bottle) }
            }
            if daily.waterBottles.count > 1 {
                Button(String(localized: "Delete"), systemImage: "trash", role: .destructive) { delete(bottle) }
            }
        }
    }

    private var addTile: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button {
            onEdit(nil)
        } label: {
            VStack(spacing: 7) {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .frame(width: 50, height: 50)
                    .background(Circle().strokeBorder(DS.silver.opacity(0.25),
                                                      style: StrokeStyle(lineWidth: 1.2, dash: [3.5, 3])))
                // Two lines like a bottle's (name, size), the second unseen,
                // so alone in a row it stands as tall as the bottles above.
                VStack(spacing: 1) {
                    Text(WaterShelfText.add)
                        .font(.ui(13, .semibold))
                        .foregroundStyle(DS.silver.opacity(0.8))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(verbatim: " ")
                        .font(.ui(12, .medium))
                        .lineLimit(1)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(shape.strokeBorder(DS.silver.opacity(0.22), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])))
            .contentShape(shape)
        }
        .buttonStyle(WaterTilePressStyle())
        .dsHover(.highlight, radius: 18)
        .accessibilityLabel(WaterShelfText.add)
    }

    // MARK: Actions

    private func log(_ bottle: WaterBottle, ml: Int) {
        pops[bottle.id, default: 0] += 1
        onLog(bottle, ml)
    }

    private func makeDefault(_ bottle: WaterBottle) {
        withAnimation(.easeOut(duration: 0.2)) { daily.makeDefaultBottle(id: bottle.id) }
        AccessibilityNotification.Announcement(WaterShelfText.nowDefault(bottle)).post()
    }

    private func delete(_ bottle: WaterBottle) {
        withAnimation(.easeOut(duration: 0.2)) { daily.deleteBottle(id: bottle.id) }
    }
}

private struct WaterTilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - The day's bottle

/// The day's water as a big bottle that fills to today's amount against the
/// target, in water's blue (the day's water, whatever the bottles' colours).
/// As water goes in the level rises on a soft spring and its surface sloshes
/// once, a wave that settles in under two seconds; more water while it
/// runs swells it again from where it stands, its surface travelling on (no
/// snap flat); water taken back lowers it with no wave. Past the target it
/// stays full. Reduce Motion: no wave, and the level moves at once. Drawn on
/// a 100 × 160 grid; hidden from VoiceOver (the shelf speaks for it).
struct WaterDayBottle: View {
    /// Today's water over the target; above 1 is full.
    var fraction: Double
    /// The target doesn't count (the doctor's amount): a dashed outline and
    /// no quarter marks (the shelf passes no fill with it).
    var dashed = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the latest swell began (set back to keep a running wave's
    /// height when the next glass restarts it); nil while the water lies
    /// still.
    @State private var sloshStart: Date?
    /// When the surface began to travel: kept while a wave runs, so a
    /// restarted wave carries on from where it was.
    @State private var travelStart: Date?

    /// The wave's length in seconds, its highest swell in points, and how
    /// long the swell takes to rise.
    static let sloshSeconds = 1.8
    static let swellHeight: CGFloat = 5
    static let riseSeconds = 0.18

    var body: some View {
        let level = min(max(fraction, 0), 1)
        let water = TodayTone.water
        GeometryReader { geo in
            let span = (DayBottleShape.emptyY - DayBottleShape.fullY) * geo.size.height
            ZStack {
                DayBottleShape(part: .body)
                    .fill(DS.silver.opacity(0.05))
                TimelineView(.animation(minimumInterval: nil, paused: sloshStart == nil || reduceMotion)) { context in
                    let wave = Self.wave(swellAfter: reduceMotion ? nil : sloshStart.map { context.date.timeIntervalSince($0) },
                                         travelAfter: travelStart.map { context.date.timeIntervalSince($0) } ?? 0)
                    ZStack {
                        WaterSurfaceShape(amplitude: wave.amplitude, phase: wave.phase, closed: true)
                            .fill(LinearGradient(colors: [water.opacity(0.72), water], startPoint: .top, endPoint: .bottom))
                        WaterSurfaceShape(amplitude: wave.amplitude, phase: wave.phase, closed: false)
                            .stroke(Color.white.opacity(0.45), lineWidth: 1.2)
                    }
                }
                .offset(y: CGFloat(1 - level) * span)
                .animation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.82), value: level)
                .clipShape(DayBottleShape(part: .body))
                if !dashed {
                    DayBottleShape(part: .ticks)
                        .fill(DS.silver.opacity(0.22))
                }
                DayBottleShape(part: .gloss)
                    .fill(Color.white.opacity(0.2))
                DayBottleShape(part: .body)
                    .stroke(DS.silver.opacity(0.2), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round,
                                                                       dash: dashed ? [4, 4] : []))
                DayBottleShape(part: .cap)
                    .fill(DS.silver.opacity(0.72))
            }
        }
        // More water: one wave. The next glass while it runs swells it
        // again from the height it has (its start set back that far up the
        // rise), and the surface travels on from where it is.
        .onChange(of: fraction) { old, new in
            guard new > old, !reduceMotion else { return }
            let now = Date()
            if let start = sloshStart, travelStart != nil {
                let height = Self.swell(after: now.timeIntervalSince(start))
                sloshStart = now.addingTimeInterval(-height * Self.riseSeconds)
            } else {
                sloshStart = now
                travelStart = now
            }
        }
        .task(id: sloshStart) {
            guard let start = sloshStart else { return }
            let left = Self.sloshSeconds - Date().timeIntervalSince(start)
            if left > 0 {
                do { try await Task.sleep(for: .seconds(left)) } catch { return }
            }
            sloshStart = nil
            travelStart = nil
        }
        .accessibilityHidden(true)
    }

    /// The swell's height, 0…1, `seconds` into a wave: rising over the
    /// first 0.18 s, then dying away; 0 outside the wave.
    static func swell(after seconds: TimeInterval) -> Double {
        guard seconds >= 0, seconds < sloshSeconds else { return 0 }
        return seconds < riseSeconds ? seconds / riseSeconds : exp(-(seconds - riseSeconds) * 2.6)
    }

    /// The surface `swellAfter` seconds into a wave whose surface has
    /// travelled `travelAfter` seconds (about one length a second); still
    /// with no wave.
    static func wave(swellAfter seconds: TimeInterval?, travelAfter travel: TimeInterval) -> (amplitude: CGFloat, phase: CGFloat) {
        guard let seconds else { return (0, 0) }
        return (swellHeight * CGFloat(swell(after: seconds)), CGFloat(travel * 2 * .pi * 1.1))
    }
}

/// The day's bottle on its 100 × 160 grid: the glass (`body`), its cap, the
/// quarter marks on its side and a gloss down its left.
nonisolated struct DayBottleShape: Shape {
    nonisolated enum Part { case body, cap, ticks, gloss }
    var part: Part

    /// The water's top when the target is reached, and when nothing is
    /// logged (just under the bottom), as fractions of the height.
    static let fullY: CGFloat = 0.19
    static let emptyY: CGFloat = 1.02

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100
        let sy = rect.height / 160
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        switch part {
        case .body:
            path.move(to: point(37, 14))
            path.addLine(to: point(37, 23))
            path.addCurve(to: point(10, 47), control1: point(37, 33), control2: point(10, 32))
            path.addLine(to: point(10, 143))
            path.addQuadCurve(to: point(27, 160), control: point(10, 160))
            path.addLine(to: point(73, 160))
            path.addQuadCurve(to: point(90, 143), control: point(90, 160))
            path.addLine(to: point(90, 47))
            path.addCurve(to: point(63, 23), control1: point(90, 32), control2: point(63, 33))
            path.addLine(to: point(63, 14))
            path.closeSubpath()
        case .cap:
            path.addRoundedRect(in: CGRect(x: rect.minX + 33 * sx, y: rect.minY, width: 34 * sx, height: 15 * sy),
                                cornerSize: CGSize(width: 4.5 * sx, height: 4.5 * sx), style: .continuous)
        case .ticks:
            for share in [0.25, 0.5, 0.75] as [CGFloat] {
                let y = (Self.fullY + (1 - share) * (Self.emptyY - Self.fullY)) * 160
                let width: CGFloat = share == 0.5 ? 11 : 7
                path.addRoundedRect(in: CGRect(x: rect.minX + (86 - width) * sx, y: rect.minY + (y - 0.75) * sy,
                                               width: width * sx, height: 1.5 * sy),
                                    cornerSize: CGSize(width: 0.75 * sy, height: 0.75 * sy))
            }
        case .gloss:
            path.addRoundedRect(in: CGRect(x: rect.minX + 17 * sx, y: rect.minY + 58 * sy, width: 5 * sx, height: 62 * sy),
                                cornerSize: CGSize(width: 2.5 * sx, height: 2.5 * sx), style: .continuous)
        }
        return path
    }
}

/// The water's surface across the bottle's frame at its full height
/// (`DayBottleShape.fullY`), a sine wave of `amplitude` points: closed, the
/// water under it (reaching well past the bottom, so the shelf can lower it
/// by offsetting the whole); open, just the surface line.
nonisolated private struct WaterSurfaceShape: Shape {
    var amplitude: CGFloat
    var phase: CGFloat
    var closed: Bool

    func path(in rect: CGRect) -> Path {
        let base = rect.minY + DayBottleShape.fullY * rect.height
        let wavelength = max(rect.width * 0.85, 1)
        let steps = 36
        var path = Path()
        for step in 0...steps {
            let x = rect.minX + rect.width * CGFloat(step) / CGFloat(steps)
            let y = base + amplitude * sin(2 * .pi * (x - rect.minX) / wavelength + phase)
            if step == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        if closed {
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY + 8))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY + 8))
            path.closeSubpath()
        }
        return path
    }
}

// MARK: - Bottle glyphs

/// A bottle style's glyph in the icon set's duotone manner (Solar Bold
/// Duotone, `IconStyle`): the vessel at half strength, its water, cap, lid,
/// straw, sleeve or handle at full. Square; the colour is the foreground
/// style around it. Hidden from VoiceOver (its tile or button speaks).
struct WaterBottleGlyph: View {
    var style: WaterBottle.Style

    var body: some View {
        ZStack {
            WaterGlyphShape(style: style, part: .vessel)
                .opacity(0.5)
            WaterGlyphShape(style: style, part: .detail)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The glyphs on the icon set's 24 × 24 grid, scaled to fit their frame.
nonisolated private struct WaterGlyphShape: Shape {
    nonisolated enum Part { case vessel, detail }
    var style: WaterBottle.Style
    var part: Part

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let scale = side / 24
        let transform = CGAffineTransform(translationX: rect.midX - side / 2, y: rect.midY - side / 2)
            .scaledBy(x: scale, y: scale)
        return Self.grid(style, part).applying(transform)
    }

    static func grid(_ style: WaterBottle.Style, _ part: Part) -> Path {
        var path = Path()
        switch (style, part) {
        case (.glass, .vessel):
            path.addPath(polygon([(4.5, 3, 1), (19.5, 3, 1), (17.2, 21, 2.2), (6.8, 21, 2.2)]))
        case (.glass, .detail):
            // The water in it.
            path.addPath(polygon([(6.9, 10.8, 0.8), (17.1, 10.8, 0.8), (15.85, 19.3, 1.4), (8.15, 19.3, 1.4)]))

        case (.bottle, .vessel):
            path.move(to: CGPoint(x: 9.9, y: 4.4))
            path.addLine(to: CGPoint(x: 14.1, y: 4.4))
            path.addLine(to: CGPoint(x: 14.1, y: 6.2))
            path.addCurve(to: CGPoint(x: 17.8, y: 10.2), control1: CGPoint(x: 14.1, y: 7.6), control2: CGPoint(x: 17.8, y: 8))
            path.addArc(tangent1End: CGPoint(x: 17.8, y: 22.2), tangent2End: CGPoint(x: 6.2, y: 22.2), radius: 3)
            path.addArc(tangent1End: CGPoint(x: 6.2, y: 22.2), tangent2End: CGPoint(x: 6.2, y: 10.2), radius: 3)
            path.addLine(to: CGPoint(x: 6.2, y: 10.2))
            path.addCurve(to: CGPoint(x: 9.9, y: 6.2), control1: CGPoint(x: 6.2, y: 8), control2: CGPoint(x: 9.9, y: 7.6))
            path.closeSubpath()
        case (.bottle, .detail):
            // The cap and the label.
            path.addRoundedRect(in: CGRect(x: 9.2, y: 1.6, width: 5.6, height: 3.2), cornerSize: CGSize(width: 1.1, height: 1.1))
            path.addRect(CGRect(x: 6.2, y: 12.6, width: 11.6, height: 4.6))

        case (.tumbler, .vessel):
            path.addPath(polygon([(6.2, 8.4, 0.4), (17.8, 8.4, 0.4), (16.1, 22, 2), (7.9, 22, 2)]))
        case (.tumbler, .detail):
            // The lid and the straw.
            path.addRoundedRect(in: CGRect(x: 5, y: 5.8, width: 14, height: 3.2), cornerSize: CGSize(width: 1.5, height: 1.5))
            path.addPath(Path(roundedRect: CGRect(x: -0.8, y: -5.6, width: 1.6, height: 6.2), cornerRadius: 0.8)
                .applying(CGAffineTransform(translationX: 12.6, y: 6.2).rotated(by: 25 * .pi / 180)))

        case (.paperCup, .vessel):
            path.addPath(polygon([(6.5, 7.2, 0.3), (17.5, 7.2, 0.3), (15.9, 22, 1.4), (8.1, 22, 1.4)]))
        case (.paperCup, .detail):
            // The lid's rim and dome, and the sleeve.
            path.addRoundedRect(in: CGRect(x: 5.4, y: 4.7, width: 13.2, height: 2.9), cornerSize: CGSize(width: 1.3, height: 1.3))
            path.addRoundedRect(in: CGRect(x: 8.2, y: 2.6, width: 7.6, height: 2.5), cornerSize: CGSize(width: 1.1, height: 1.1))
            path.addPath(polygon([(6.95, 11.4, 0.3), (17.05, 11.4, 0.3), (16.5, 16.6, 0.3), (7.5, 16.6, 0.3)]))

        case (.shaker, .vessel):
            path.addRoundedRect(in: CGRect(x: 6.6, y: 8.8, width: 10.8, height: 13.4), cornerSize: CGSize(width: 2.4, height: 2.4))
        case (.shaker, .detail):
            // The lid, its spout and loop, and the measure marks.
            path.addRoundedRect(in: CGRect(x: 6, y: 5.6, width: 12, height: 3.6), cornerSize: CGSize(width: 1.4, height: 1.4))
            path.addRoundedRect(in: CGRect(x: 8.4, y: 2.6, width: 4.2, height: 3.4), cornerSize: CGSize(width: 1.1, height: 1.1))
            path.addPath(Path(ellipseIn: CGRect(x: 14, y: 2.4, width: 3.4, height: 3.4))
                .strokedPath(StrokeStyle(lineWidth: 1.3)))
            for (y, width) in [(12.4, 2.6), (15.0, 1.8), (17.6, 2.6)] as [(CGFloat, CGFloat)] {
                path.addRoundedRect(in: CGRect(x: 8.6, y: y, width: width, height: 1.1), cornerSize: CGSize(width: 0.55, height: 0.55))
            }

        case (.mug, .vessel):
            path.addRoundedRect(in: CGRect(x: 3.4, y: 6.4, width: 12.6, height: 15), cornerSize: CGSize(width: 2.8, height: 2.8))
        case (.mug, .detail):
            // The handle, from the mug's side round and back (an open
            // stroke, so nothing of it lies over the mug), and the water's
            // top.
            var handle = Path()
            handle.move(to: CGPoint(x: 16, y: 10.4))
            handle.addArc(tangent1End: CGPoint(x: 20.3, y: 10.4), tangent2End: CGPoint(x: 20.3, y: 16.8), radius: 2.8)
            handle.addArc(tangent1End: CGPoint(x: 20.3, y: 16.8), tangent2End: CGPoint(x: 16, y: 16.8), radius: 2.8)
            handle.addLine(to: CGPoint(x: 16, y: 16.8))
            path.addPath(handle.strokedPath(StrokeStyle(lineWidth: 2.1, lineCap: .butt, lineJoin: .round)))
            path.addEllipse(in: CGRect(x: 5, y: 7.6, width: 9.4, height: 2.8))
        }
        return path
    }

    /// A closed polygon through `corners` (x, y, the corner's radius).
    static func polygon(_ corners: [(CGFloat, CGFloat, CGFloat)]) -> Path {
        var path = Path()
        guard corners.count > 2 else { return path }
        let points = corners.map { CGPoint(x: $0.0, y: $0.1) }
        path.move(to: CGPoint(x: (points[0].x + points[1].x) / 2, y: (points[0].y + points[1].y) / 2))
        for index in 1...points.count {
            path.addArc(tangent1End: points[index % points.count], tangent2End: points[(index + 1) % points.count],
                        radius: corners[index % corners.count].2)
        }
        path.closeSubpath()
        return path
    }
}

extension WaterBottle.Tint {
    /// Calm and apart from the colours that mean something (activation's
    /// orange, Train's recovery green, yellow and red): water's own blue, a
    /// teal, a lilac, a rose and a sand, each a little deeper on the light
    /// ground.
    @MainActor var color: Color {
        switch self {
        case .blue: return TodayTone.water
        case .teal: return Color(light: 0x0E8C82, dark: 0x45C9BD)
        case .lilac: return Color(light: 0x6F5BD3, dark: 0xA798F7)
        case .rose: return Color(light: 0xC2477A, dark: 0xF08FB4)
        case .sand: return Color(light: 0xA8741F, dark: 0xDDB46C)
        }
    }
}

/// The glyphs as template images, for menus, which draw images but not
/// views (Today's dock): tinted like the menu's text, made once a style.
@MainActor
enum WaterBottleMenuImage {
    private static var cache: [WaterBottle.Style: Image] = [:]

    static func image(_ style: WaterBottle.Style) -> Image {
        if let image = cache[style] { return image }
        let renderer = ImageRenderer(content: WaterBottleGlyph(style: style)
            .foregroundStyle(Color.black)
            .frame(width: 24, height: 24))
        renderer.scale = 3
        guard let rendered = renderer.uiImage else { return Image(systemName: "drop.fill") }
        let image = Image(uiImage: rendered.withRenderingMode(.alwaysTemplate))
        cache[style] = image
        return image
    }
}

// MARK: - Words

/// The shelf's words, and those the dock and Today's rows share with it.
enum WaterShelfText {
    static var eyebrow: String {
        String(localized: "MY BOTTLES", comment: "Water shelf: the member's own bottles, under today's water")
    }

    /// The water settings' section of bottles.
    static var section: String {
        String(localized: "My bottles", comment: "Water settings: the section with the member's own bottles")
    }

    static var add: String {
        String(localized: "Add bottle", comment: "Water shelf: the dashed tile that makes a new bottle")
    }

    static var makeDefault: String {
        String(localized: "Make default", comment: "A water bottle's menu: Today's water button logs this bottle from now on")
    }

    static var reached: String {
        String(localized: "Water target reached", comment: "Water shelf, under today's water: the day's target is reached")
    }

    static var full: String {
        String(localized: "Up to \(WaterBottle.maxCount) bottles. Delete one to add another.",
               comment: "Water shelf: the most bottles one can have; press and hold a bottle to delete it")
    }

    /// "Gym bottle, 750 ml", for VoiceOver.
    static func spoken(_ bottle: WaterBottle) -> String {
        String(localized: "water.bottle.spoken", defaultValue: "\(bottle.displayName), \(DailyStore.litres(bottle.ml))",
               comment: "VoiceOver: one of the member's water bottles, its name and size: Gym bottle, 750 ml")
    }

    /// "Gym bottle, 750 ml, default", for VoiceOver.
    static func spokenDefault(_ bottle: WaterBottle) -> String {
        String(localized: "water.bottle.spoken.default",
               defaultValue: "\(bottle.displayName), \(DailyStore.litres(bottle.ml)), default",
               comment: "VoiceOver: the member's default water bottle (the one Today's water button logs), its name and size: Gym bottle, 750 ml, default")
    }

    static var logsIt: String {
        String(localized: "water.bottle.hint.logs", defaultValue: "Logs it",
               comment: "VoiceOver hint on a water bottle: a tap logs one bottle of water")
    }

    static var opensEditor: String {
        String(localized: "water.bottle.hint.edits", defaultValue: "Opens it to change it",
               comment: "VoiceOver hint on a water bottle in the water settings: a tap opens the bottle's editor")
    }

    /// "Add Gym bottle, 750 ml": a button that logs a bottle, for VoiceOver.
    static func addSpoken(_ bottle: WaterBottle) -> String {
        String(localized: "water.bottle.add.spoken", defaultValue: "Add \(bottle.displayName), \(DailyStore.litres(bottle.ml))",
               comment: "VoiceOver: a button that logs one of the member's water bottles: Add Gym bottle, 750 ml")
    }

    /// "Glass · 250 ml": a bottle in Today's water menu.
    static func menuItem(_ bottle: WaterBottle) -> String {
        String(localized: "water.bottle.menu", defaultValue: "\(bottle.displayName) · \(DailyStore.litres(bottle.ml))",
               comment: "Today's water button, pressed and held: one of the member's other bottles, logged with a tap: Glass · 250 ml")
    }

    /// "Added Gym bottle · 750 ml": the quick log's toast after a bottle.
    static func added(_ bottle: WaterBottle) -> String {
        String(localized: "Added \(bottle.displayName) · \(DailyStore.litres(bottle.ml))",
               comment: "Quick log toast after a tap on a water bottle: Added Gym bottle · 750 ml")
    }

    /// "2 × Gym bottle to go": the default bottles left to the target.
    static func toGo(_ count: Int, _ bottle: WaterBottle) -> String {
        String(localized: "\(count) × \(bottle.displayName) to go",
               comment: "Under today's water: how many of the member's default bottle are left to reach the day's target: 2 × Gym bottle to go")
    }

    static func toGoSpoken(_ count: Int, _ bottle: WaterBottle) -> String {
        String(localized: "\(count) more of \(bottle.displayName) to reach your target",
               comment: "VoiceOver, under today's water: how many of the default bottle are left: 2 more of Gym bottle to reach your target")
    }

    /// "1.25 of 2.5 litres", or the day's water alone with no target.
    static func daySpoken(drunk: Int, target: Int?) -> String {
        guard let target else {
            return String(localized: "Water today: \(DailyStore.litres(drunk))",
                          comment: "VoiceOver: today's water with no target shown (the amount is the doctor's): Water today: 1.25 L")
        }
        let litres = { (ml: Int) in (Double(ml) / 1_000).formatted(.number.precision(.fractionLength(0...2))) }
        return String(localized: "\(litres(drunk)) of \(litres(target)) litres",
                      comment: "VoiceOver: today's water against the day's target, in litres: 1.25 of 2.5 litres")
    }

    /// "Gym bottle is now your default", for VoiceOver.
    static func nowDefault(_ bottle: WaterBottle) -> String {
        String(localized: "\(bottle.displayName) is now your default bottle",
               comment: "VoiceOver after Make default on a water bottle: Gym bottle is now your default bottle")
    }

    /// "¼ · 190 ml": part of a bottle in its menu.
    static func portion(_ portion: WaterBottle.Portion, of bottle: WaterBottle) -> String {
        let amount = DailyStore.litres(portion.ml(of: bottle.ml))
        switch portion {
        case .quarter:
            return String(localized: "¼ · \(amount)", comment: "A water bottle's menu: logs a quarter of the bottle: ¼ · 190 ml")
        case .half:
            return String(localized: "½ · \(amount)", comment: "A water bottle's menu: logs half the bottle: ½ · 375 ml")
        case .threeQuarters:
            return String(localized: "¾ · \(amount)", comment: "A water bottle's menu: logs three quarters of the bottle: ¾ · 565 ml")
        case .full:
            return String(localized: "Full · \(amount)", comment: "A water bottle's menu: logs the whole bottle: Full · 750 ml")
        }
    }

    /// "Log half: 375 ml": part of a bottle, as a VoiceOver action.
    static func portionAction(_ portion: WaterBottle.Portion, of bottle: WaterBottle) -> String {
        let amount = DailyStore.litres(portion.ml(of: bottle.ml))
        switch portion {
        case .quarter:
            return String(localized: "Log a quarter: \(amount)", comment: "VoiceOver action on a water bottle: logs a quarter of it: Log a quarter: 190 ml")
        case .half:
            return String(localized: "Log half: \(amount)", comment: "VoiceOver action on a water bottle: logs half of it: Log half: 375 ml")
        case .threeQuarters:
            return String(localized: "Log three quarters: \(amount)", comment: "VoiceOver action on a water bottle: logs three quarters of it: Log three quarters: 565 ml")
        case .full:
            return addSpoken(bottle)
        }
    }
}

/// The water settings' "My bottles" section ("Water & reminders"): the
/// shelf's tiles, a tap opening the editor through the host's `edit`; press
/// and hold one to make it the default or delete it.
struct WaterBottlesSection: View {
    @Binding var edit: WaterBottleEdit?

    @Environment(DailyStore.self) private var daily

    var body: some View {
        Section {
            WaterShelf(mode: .manage) { bottle in
                edit = bottle.map { WaterBottleEdit(bottle: $0, isNew: false) } ?? .new(among: daily.waterBottles)
            }
            .padding(.vertical, 6)
        } header: {
            Text(WaterShelfText.section)
        } footer: {
            Text("Tap a bottle to change it. Today's water button adds the default one; press and hold another to make it the default.",
                 comment: "Water settings, under the member's bottles")
        }
    }
}

/// A bottle open in the editor: a new one, or one on the shelf.
struct WaterBottleEdit: Identifiable {
    let id = UUID()
    var bottle: WaterBottle
    var isNew: Bool

    /// A new bottle of `ml` (500 ml by default) among the member's.
    static func new(ml: Int = 500, among bottles: [WaterBottle]) -> WaterBottleEdit {
        WaterBottleEdit(bottle: .new(ml: ml, among: bottles), isNew: true)
    }
}

// MARK: - Launch demo (DEBUG)

#if DEBUG
/// `-water.demo` (2026-11-29): Today opens the quick log on its Water tab,
/// the bottle shelf, a second after launch, for screenshots on a simulator
/// nobody taps; `-water.demo editor` then opens the editor on the default
/// bottle over it. Once a launch. Compiled out of Release.
enum WaterDemo {
    enum Mode: String { case shelf, editor }

    static let requested: Mode? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-water.demo") else { return nil }
        let next = index + 1 < arguments.count ? arguments[index + 1] : ""
        return Mode(rawValue: next) ?? .shelf
    }()

    private static var opened = false
    private static var edited = false

    /// True the first time Today asks, when the shelf was asked for.
    static func takeShelf() -> Bool {
        guard requested != nil, !opened else { return false }
        opened = true
        return true
    }

    /// True the first time the shelf's quick log asks, when the editor was
    /// asked for.
    static func takeEditor() -> Bool {
        guard requested == .editor, !edited else { return false }
        edited = true
        return true
    }
}
#endif
