//
//  WaterShelf.swift
//  GymWorkout
//
//  The bottle shelf (2026-11-29, the owner's layout "A · Kệ bình"): water
//  logged with the member's own bottles. A tile each: its glyph, its size
//  and its name, a star on the default one, and a dashed "Add bottle" tile.
//  A tap on a tile logs that bottle (the host's success haptic and Undo
//  toast, and the Water ring over it fills). Press and hold one for a
//  quarter, a half or three quarters of it, or to edit it, make it the
//  default or delete it.
//
//  On the quick log's Water tab, right under the field; and, with a tap
//  opening the editor (`WaterBottleEditor`), in the water settings ("Water &
//  reminders"). The host owns the editor sheet and the Undo (`onLog`,
//  `onEdit`); the shelf makes a bottle the default or deletes it itself, in
//  `DailyStore`.
//
//  VoiceOver: each tile "Gym bottle, 750 ml", "Logs it", with its menu as
//  actions.
//
//  2026-12-24: the tiles are drawn in ink on white, no colour of their own
//  (colour says how the day stands, `GoalTone`); the big bottle that filled
//  over them gave way to the Water ring on the tab (`QuickLogTabs`). The
//  colour a member gave a bottle stays saved (`WaterBottle.tint`).
//

import SwiftUI
import UIKit

// MARK: - Shelf

struct WaterShelf: View {
    /// What a tap on a tile does.
    enum Mode {
        /// Logs the bottle: the quick log's Water tab, white tiles on the
        /// page's ground.
        case log
        /// Opens it in the editor: the water settings, grey tiles on a
        /// white card.
        case manage
    }

    var mode: Mode = .log
    /// Logs `ml` of a bottle: all of it from a tap, part from its menu.
    var onLog: (WaterBottle, Int) -> Void = { _, _ in }
    /// Opens the editor on a bottle, or on a new one (nil).
    var onEdit: (WaterBottle?) -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Bumped per bottle as it's logged, for its tile's pop.
    @State private var pops: [UUID: Int] = [:]

    private static let radius: CGFloat = 20
    /// Two to a row where large text needs the room.
    private var columns: Int { typeSize.isAccessibilitySize ? 2 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            tiles
            if !daily.canAddBottle {
                Text(WaterShelfText.full)
                    .goalFont(13)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, mode == .log ? 8 : 0)
            }
        }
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
        let columns = columns
        let rows = stride(from: 0, to: items.count, by: columns).map {
            Array(items[$0..<min($0 + columns, items.count)])
        }
        return VStack(spacing: 9) {
            ForEach(rows.indices, id: \.self) { index in
                HStack(spacing: 9) {
                    ForEach(rows[index]) { item in
                        switch item {
                        case .bottle(let bottle): tile(bottle)
                        case .add: addTile
                        }
                    }
                    ForEach(0..<(columns - rows[index].count), id: \.self) { _ in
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
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        let parts = WaterShelfText.parts(bottle.ml)
        return Menu {
            menu(bottle)
        } label: {
            VStack(spacing: 2) {
                WaterBottleGlyph(style: bottle.style)
                    .foregroundStyle(DS.silver)
                    .frame(width: 48, height: 48)
                    .padding(.bottom, 5)
                ProgressFigure(parts.value, small: " " + parts.unit)
                    .text(size: 18 * typeSize.goalScale, small: 13 * typeSize.goalScale)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(bottle.displayName)
                    .goalFont(13, .medium)
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 128, maxHeight: .infinity)
            .background(shape.fill(mode == .log ? DS.surfaceRaised : ProgressTone.track))
            .overlay(alignment: .topTrailing) {
                if bottle.isDefault {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DS.silver)
                        .padding(11)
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
        .dsHover(.highlight, radius: Self.radius)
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
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        return Button {
            onEdit(nil)
        } label: {
            VStack(spacing: 11) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .medium))
                Text(WaterShelfText.add)
                    .goalFont(13.5, .semibold)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(ProgressTone.text2)
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 128, maxHeight: .infinity)
            .overlay(shape.strokeBorder(Color(hex: 0x7F848A, opacity: 0.42), style: StrokeStyle(lineWidth: 1.6, dash: [5, 4.5])))
            .contentShape(shape)
        }
        .buttonStyle(WaterTilePressStyle())
        .dsHover(.highlight, radius: Self.radius)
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

/// The glyphs as template images, for menus, which draw images but not
/// views (Today's water ring): tinted like the menu's text, made once a style.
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

/// The shelf's words, and those Today's water ring shares with it.
enum WaterShelfText {
    /// Over the member's bottles, on the quick log and in the water settings.
    static var section: String {
        String(localized: "My bottles", comment: "Water settings: the section with the member's own bottles")
    }

    static var add: String {
        String(localized: "Add bottle", comment: "Water shelf: the dashed tile that makes a new bottle")
    }

    static var makeDefault: String {
        String(localized: "Make default", comment: "A water bottle's menu: Today's water button logs this bottle from now on")
    }

    static var full: String {
        String(localized: "Up to \(WaterBottle.maxCount) bottles. Delete one to add another.",
               comment: "Water shelf: the most bottles one can have; press and hold a bottle to delete it")
    }

    /// "750" "ml", "1.25" "L".
    static func parts(_ ml: Int) -> (value: String, unit: String) {
        if ml < 1_000 {
            return (ml.formatted(), String(localized: "ml", comment: "Unit: millilitres, beside a water amount (750 ml)"))
        }
        return ((Double(ml) / 1_000).formatted(.number.precision(.fractionLength(0...2))),
                String(localized: "L", comment: "Unit: litres, beside a water amount (1.25 L)"))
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
