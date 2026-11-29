//
//  WaterBottle.swift
//  GymWorkout
//
//  The member's own bottles (2026-11-29, the owner's layout "A · Kệ bình",
//  the bottle shelf): what water is logged in, one tap each, in place of
//  the plain water buttons of earlier builds. Each has a name (empty: its
//  style's own, in the app's language), a size up to 2 L (from 100 ml in
//  the editor; a water button of earlier builds as small as 50 ml keeps its
//  size when it becomes a bottle), a style
//  (a glass, a bottle, a tumbler, a paper cup, a shaker or a mug: the glyph
//  the shelf, the dock and the editor draw, `WaterBottleGlyph`) and one of
//  five calm colours; exactly one is the default, the one Today's dock and
//  its one-tap rows log. Six at most.
//
//  Kept with the day's log in daily.json (`DailyStore`), and read leniently:
//  a bottle that can't be read is left out and a field that can't be read
//  takes its default, so nothing about a bottle ever sets the whole file
//  aside. Files from before the shelf have water buttons instead, which
//  become bottles once (`migrated(from:)`), so nobody loses their amounts.
//

import Foundation

/// One of the member's own bottles: tap it on the shelf to log it.
nonisolated struct WaterBottle: Codable, Hashable, Identifiable {
    /// What it looks like (`WaterBottleGlyph`), and its name until the
    /// member gives it one.
    nonisolated enum Style: String, Codable, CaseIterable, Identifiable {
        case glass, bottle, tumbler, paperCup, shaker, mug
        var id: String { rawValue }
    }

    /// Five calm colours to tell the bottles apart, blue first (the colours
    /// themselves are `WaterBottle.Tint.color`, beside the shelf).
    nonisolated enum Tint: String, Codable, CaseIterable, Identifiable {
        case blue, teal, lilac, rose, sand
        var id: String { rawValue }
    }

    /// Part of a bottle, from its press-and-hold menu.
    nonisolated enum Portion: Int, CaseIterable, Identifiable {
        case quarter = 1, half, threeQuarters, full
        var id: Int { rawValue }

        /// This much of a bottle of `size` ml: all of it exactly its size
        /// (a 473 ml bottle's "Full" logs 473 ml, as a tap does), a part to
        /// the nearest 5 ml.
        func ml(of size: Int) -> Int {
            if self == .full { return size }
            return max(5, Int((Double(size) * Double(rawValue) / 4 / 5).rounded()) * 5)
        }
    }

    var id = UUID()
    /// What the member called it; empty: the style's name (`displayName`).
    var name: String
    var ml: Int
    var style: Style
    var tint: Tint
    /// The one Today's dock and its one-tap rows log.
    var isDefault: Bool

    static let maxCount = 6
    /// What a bottle can hold, in ml: down to 50 ml, the smallest water
    /// button earlier builds could save (`DailyStore.waterAmountRange`), so
    /// one becomes a bottle of its own amount; up to 2 L.
    static let sizeRange = 50...2_000
    /// The editor's slider, in ml, and its step: 100 ml to 2 L in 50s (a
    /// smaller bottle from earlier builds keeps its size until the slider
    /// moves); also the amounts the quick log offers to save as a bottle.
    static let editorSizes = 100...2_000
    static let sizeStep = 50
    /// The editor's quick sizes.
    static let quickSizes = [250, 350, 500, 750, 1_000]
    /// The longest name the editor takes.
    static let nameLimit = 24
    /// A new member's bottles (and the water buttons of earlier builds): a
    /// glass and a bottle.
    static let starterSizes = [250, 500]
}

nonisolated extension WaterBottle {
    /// What the shelf calls it: the member's own name, else its style's in
    /// the app's language ("Glass"), so a bottle made by the app follows a
    /// language change.
    var displayName: String {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? style.title : typed
    }

    /// How many more of it reach `target` from `drunk`, rounded up; 0 once
    /// it's reached.
    func countToGo(drunk: Int, target: Int) -> Int {
        let left = target - drunk
        guard left > 0, ml > 0 else { return 0 }
        return Int((Double(left) / Double(ml)).rounded(.up))
    }

    /// A size a bottle can hold (`sizeRange`, 50 ml–2 L).
    static func clampedSize(_ ml: Int) -> Int {
        min(max(ml, sizeRange.lowerBound), sizeRange.upperBound)
    }

    /// A new bottle for the editor: `ml` (inside the editor's 100 ml–2 L)
    /// in the style its size suggests, in the first colour none of `others`
    /// wears yet, with no name of its own.
    static func new(ml: Int = 500, among others: [WaterBottle]) -> WaterBottle {
        let size = min(max(ml, editorSizes.lowerBound), editorSizes.upperBound)
        let used = Set(others.map(\.tint))
        let tint = Tint.allCases.first { !used.contains($0) } ?? Tint.allCases[others.count % Tint.allCases.count]
        return WaterBottle(name: "", ml: size, style: .suggested(for: size), tint: tint, isDefault: false)
    }

    /// The water buttons of builds before 2026-11-29 as bottles, so nobody
    /// loses their amounts: each amount (50 ml to 1.5 L, all inside
    /// `sizeRange`) a bottle in the style its size suggests (250 ml a glass,
    /// 500 ml a bottle), named by that style, in the palette's colours in
    /// turn; the first button, the one Today's dock added, is the default.
    /// No buttons: a new member's two.
    static func migrated(from presets: [Int]) -> [WaterBottle] {
        var seen = Set<Int>()
        let sizes = presets.filter { $0 > 0 }.map(clampedSize).filter { seen.insert($0).inserted }
        let kept = (sizes.isEmpty ? starterSizes : sizes).prefix(maxCount)
        return kept.enumerated().map { index, ml in
            WaterBottle(name: "", ml: ml, style: .suggested(for: ml),
                        tint: Tint.allCases[index % Tint.allCases.count], isDefault: index == 0)
        }
    }

    /// The list as the shelf keeps it: sizes inside 50 ml–2 L, names no
    /// longer than the editor takes, no id twice, at most six (the default
    /// among them), exactly one default (the first, when none is); none at
    /// all gives a new member's two.
    static func normalized(_ list: [WaterBottle]) -> [WaterBottle] {
        var ids = Set<UUID>()
        var bottles: [WaterBottle] = list.map { bottle in
            var bottle = bottle
            if !ids.insert(bottle.id).inserted {
                bottle.id = UUID()
                ids.insert(bottle.id)
            }
            bottle.ml = clampedSize(bottle.ml)
            if bottle.name.count > nameLimit { bottle.name = String(bottle.name.prefix(nameLimit)) }
            return bottle
        }
        guard !bottles.isEmpty else { return migrated(from: starterSizes) }
        if bottles.count > maxCount {
            let defaultIndex = bottles.firstIndex(where: \.isDefault) ?? 0
            var kept = Array(bottles.prefix(maxCount))
            if defaultIndex >= maxCount { kept[maxCount - 1] = bottles[defaultIndex] }
            bottles = kept
        }
        let chosen = bottles.firstIndex(where: \.isDefault) ?? 0
        for index in bottles.indices { bottles[index].isDefault = index == chosen }
        return bottles
    }

    /// Written out so a bottle saved by a later build, or edited by hand,
    /// still reads: only the size is needed (a whole number or not); a
    /// missing or unknown id, name, style, colour or default flag takes its
    /// default. In an extension, so the memberwise initializer stays.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let size = try? container.decode(Double.self, forKey: .ml), size.isFinite, abs(size) < 1_000_000 else {
            throw DecodingError.dataCorruptedError(forKey: .ml, in: container, debugDescription: "A bottle needs its size")
        }
        let ml = Self.clampedSize(Int(size.rounded()))
        self.ml = ml
        id = (try? container.decode(UUID.self, forKey: .id)) ?? UUID()
        name = (try? container.decode(String.self, forKey: .name)) ?? ""
        style = (try? container.decode(Style.self, forKey: .style)) ?? .suggested(for: ml)
        tint = (try? container.decode(Tint.self, forKey: .tint)) ?? .blue
        isDefault = (try? container.decode(Bool.self, forKey: .isDefault)) ?? false
    }
}

nonisolated extension WaterBottle.Style {
    /// The style its size suggests: up to about 200 ml a paper cup, 250 a
    /// glass, 350 a mug, a bottle up to a litre, a tumbler past it.
    static func suggested(for ml: Int) -> WaterBottle.Style {
        switch ml {
        case ..<220: return .paperCup
        case ..<330: return .glass
        case ..<430: return .mug
        case ...1_000: return .bottle
        default: return .tumbler
        }
    }

    /// The style's name, which is also a bottle's name until the member
    /// gives it one.
    var title: String {
        switch self {
        case .glass:
            return String(localized: "water.bottle.style.glass", defaultValue: "Glass",
                          comment: "A water bottle's style, and its name until the member names it: a drinking glass")
        case .bottle:
            return String(localized: "water.bottle.style.bottle", defaultValue: "Bottle",
                          comment: "A water bottle's style, and its name until the member names it: a water bottle")
        case .tumbler:
            return String(localized: "water.bottle.style.tumbler", defaultValue: "Tumbler",
                          comment: "A water bottle's style, and its name until the member names it: a big insulated cup with a lid and a straw")
        case .paperCup:
            return String(localized: "water.bottle.style.paperCup", defaultValue: "Paper cup",
                          comment: "A water bottle's style, and its name until the member names it: a takeaway paper cup with a lid")
        case .shaker:
            return String(localized: "water.bottle.style.shaker", defaultValue: "Shaker",
                          comment: "A water bottle's style, and its name until the member names it: a gym shaker bottle")
        case .mug:
            return String(localized: "water.bottle.style.mug", defaultValue: "Mug",
                          comment: "A water bottle's style, and its name until the member names it: a mug with a handle")
        }
    }
}

nonisolated extension WaterBottle.Tint {
    /// The colour's name, for VoiceOver and the editor.
    var title: String {
        switch self {
        case .blue: return String(localized: "water.bottle.tint.blue", defaultValue: "Blue", comment: "A water bottle's colour")
        case .teal: return String(localized: "water.bottle.tint.teal", defaultValue: "Teal", comment: "A water bottle's colour")
        case .lilac: return String(localized: "water.bottle.tint.lilac", defaultValue: "Lilac", comment: "A water bottle's colour")
        case .rose: return String(localized: "water.bottle.tint.rose", defaultValue: "Rose", comment: "A water bottle's colour")
        case .sand: return String(localized: "water.bottle.tint.sand", defaultValue: "Sand", comment: "A water bottle's colour")
        }
    }
}

/// The bottles in daily.json, read one by one: one that can't be read is
/// left out rather than taking the whole file down with it (DailyStore sets
/// an unreadable daily.json aside), and anything but a list reads as none.
/// Written as the plain list.
nonisolated struct WaterBottleList: Codable {
    var bottles: [WaterBottle]

    init(_ bottles: [WaterBottle]) {
        self.bottles = bottles
    }

    init(from decoder: Decoder) throws {
        bottles = []
        guard var list = try? decoder.unkeyedContainer() else { return }
        while !list.isAtEnd {
            if let bottle = try? list.decode(WaterBottle.self) {
                bottles.append(bottle)
            } else if (try? list.decode(Skipped.self)) == nil {
                // Nothing moves the list on: stop rather than spin.
                break
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(bottles)
    }

    /// Steps over one element that isn't a bottle.
    private struct Skipped: Decodable {
        init(from decoder: Decoder) throws {}
    }
}
