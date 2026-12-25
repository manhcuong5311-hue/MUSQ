//
//  EquipmentCatalog.swift
//  GymWorkout
//
//  The gear a user can say they have, and what each exercise needs. The
//  library dims (or hides) lifts that need gear the user doesn't have.
//
//  `Exercise.equipment` stays as the 26 upper-case strings other services
//  compare; this maps them — plus the exercise name for MACHINE lifts and
//  for lifts that need a bench, a bar or a dip station — onto user-facing
//  gear. An equipment string this file doesn't know needs no gear, so a new
//  lift is never hidden by mistake.
//

import Foundation
import Observation

// MARK: - Gear

enum GearGroup: String, CaseIterable, Identifiable {
    case freeWeights, benches, cables, chestShoulders, backArms, legs, core, cardio, smallGear

    var id: String { rawValue }

    var title: String {
        switch self {
        case .freeWeights: String(localized: "Free weights")
        case .benches: String(localized: "Racks, benches & bars")
        case .cables: String(localized: "Cables & Smith machine")
        case .chestShoulders: String(localized: "Chest & shoulder machines")
        case .backArms: String(localized: "Back & arm machines")
        case .legs: String(localized: "Leg & glute machines")
        case .core: String(localized: "Core & lower back")
        case .cardio: String(localized: "Cardio & conditioning")
        case .smallGear: String(localized: "Small gear")
        }
    }

    /// The group's items, in catalog order.
    var items: [GearID] { GearID.allCases.filter { $0.group == self } }
}

/// One thing a user can tick: one machine, as it stands on a gym floor, and
/// only if a lift in the library uses it. The raw value names its picture,
/// `equip-<rawValue>` in Assets.xcassets/Equipment (made from the app's own
/// 3D models, see Tools/equipment-pictures).
///
/// Splitting a type: raise `EquipmentStore.listVersion` and say in
/// `EquipmentCatalog.split` what an old tick stands for, so nobody who chose
/// their gear one by one loses a lift.
enum GearID: String, CaseIterable, Codable, Identifiable {
    // Free weights
    case dumbbells
    case barbell
    case ezBar = "ez-bar"
    case trapBar = "trap-bar"
    case safetyBar = "safety-bar"
    case kettlebell
    case landmine
    // Racks, benches & bars
    case squatRack = "squat-rack"
    case bench
    case pullUpBar = "pull-up-bar"
    case dipStation = "dip-station"
    case preacher
    case dipBelt = "dip-belt"
    // Cables & Smith machine
    case cable
    case smith
    // Chest & shoulder machines
    case chestPress = "chest-press"
    case inclinePress = "incline-press"
    case declinePress = "decline-press"
    case pecDeck = "pec-deck"
    case shoulderPress = "shoulder-press"
    case lateralRaise = "lateral-raise"
    // Back & arm machines
    case latPulldown = "lat-pulldown"
    case cableRow = "cable-row"
    case leverPulldown = "lever-pulldown"
    case rowMachine = "row-machine"
    case kneelingRow = "kneeling-row"
    case highRow = "high-row"
    case tBarRow = "t-bar-row"
    case pullover
    case assisted
    case curlMachine = "curl-machine"
    // Leg & glute machines
    case legPress = "leg-press"
    case verticalLegPress = "vertical-leg-press"
    case hackSquat = "hack-squat"
    case verticalHackSquat = "vertical-hack-squat"
    case vSquat = "v-squat"
    case pendulumSquat = "pendulum-squat"
    case beltSquat = "belt-squat"
    case sissySquat = "sissy-squat"
    case legExtension = "leg-extension"
    case lyingLegCurl = "lying-leg-curl"
    case seatedLegCurl = "seated-leg-curl"
    case standingLegCurl = "standing-leg-curl"
    case hipAbAd = "hip-ab-ad"
    case hipThrust = "hip-thrust"
    case gluteKickback = "glute-kickback"
    case standingCalf = "standing-calf"
    case seatedCalf = "seated-calf"
    case tibialis
    // Core & lower back
    case backExtension = "back-extension"
    case ghd
    case reverseHyper = "reverse-hyper"
    case abCrunch = "ab-crunch"
    case abCoaster = "ab-coaster"
    // Cardio & conditioning
    case rower
    case sled
    case battleRopes = "battle-ropes"
    case plyoBox = "plyo-box"
    // Small gear
    case bands
    case jumpRope = "jump-rope"
    case medicineBall = "medicine-ball"
    case stabilityBall = "stability-ball"
    case sliders
    case abWheel = "ab-wheel"
    case wristRoller = "wrist-roller"

    var id: String { rawValue }

    var group: GearGroup {
        switch self {
        case .dumbbells, .barbell, .ezBar, .trapBar, .safetyBar, .kettlebell, .landmine: .freeWeights
        case .squatRack, .bench, .pullUpBar, .dipStation, .preacher, .dipBelt: .benches
        case .cable, .smith: .cables
        case .chestPress, .inclinePress, .declinePress, .pecDeck, .shoulderPress, .lateralRaise: .chestShoulders
        case .latPulldown, .cableRow, .leverPulldown, .rowMachine, .kneelingRow, .highRow, .tBarRow,
             .pullover, .assisted, .curlMachine: .backArms
        case .legPress, .verticalLegPress, .hackSquat, .verticalHackSquat, .vSquat, .pendulumSquat,
             .beltSquat, .sissySquat, .legExtension, .lyingLegCurl, .seatedLegCurl, .standingLegCurl,
             .hipAbAd, .hipThrust, .gluteKickback, .standingCalf, .seatedCalf, .tibialis: .legs
        case .backExtension, .ghd, .reverseHyper, .abCrunch, .abCoaster: .core
        case .rower, .sled, .battleRopes, .plyoBox: .cardio
        case .bands, .jumpRope, .medicineBall, .stabilityBall, .sliders, .abWheel, .wristRoller: .smallGear
        }
    }

    var title: String {
        switch self {
        case .dumbbells: String(localized: "Dumbbells")
        case .barbell: String(localized: "Barbell & plates")
        case .ezBar: String(localized: "EZ bar")
        case .trapBar: String(localized: "Trap bar")
        case .safetyBar: String(localized: "Safety squat bar")
        case .kettlebell: String(localized: "Kettlebell")
        case .landmine: String(localized: "Landmine")
        case .squatRack: String(localized: "Squat rack")
        case .bench: String(localized: "Bench")
        case .pullUpBar: String(localized: "Pull-up bar")
        case .dipStation: String(localized: "Dip station")
        case .preacher: String(localized: "Preacher bench")
        case .dipBelt: String(localized: "Dip belt")
        case .cable: String(localized: "Cable station")
        case .smith: String(localized: "Smith machine")
        case .chestPress: String(localized: "Chest press")
        case .inclinePress: String(localized: "Incline chest press")
        case .declinePress: String(localized: "Decline chest press")
        case .pecDeck: String(localized: "Pec deck")
        case .shoulderPress: String(localized: "Shoulder press")
        case .lateralRaise: String(localized: "Lateral raise machine")
        case .latPulldown: String(localized: "Lat pulldown machine")
        case .cableRow: String(localized: "Seated cable row")
        case .leverPulldown: String(localized: "Lever pulldown machine")
        case .rowMachine: String(localized: "Seated row machine")
        case .kneelingRow: String(localized: "Kneeling row machine")
        case .highRow: String(localized: "High row machine")
        case .tBarRow: String(localized: "T-bar row machine")
        case .pullover: String(localized: "Pullover machine")
        case .assisted: String(localized: "Assisted pull-up / dip")
        case .curlMachine: String(localized: "Biceps curl machine")
        case .legPress: String(localized: "Leg press")
        case .verticalLegPress: String(localized: "Vertical leg press")
        case .hackSquat: String(localized: "Hack squat")
        case .verticalHackSquat: String(localized: "Vertical hack squat")
        case .vSquat: String(localized: "V-squat")
        case .pendulumSquat: String(localized: "Pendulum squat")
        case .beltSquat: String(localized: "Belt squat machine")
        case .sissySquat: String(localized: "Sissy squat bench")
        case .legExtension: String(localized: "Leg extension")
        case .lyingLegCurl: String(localized: "Lying leg curl")
        case .seatedLegCurl: String(localized: "Seated leg curl")
        case .standingLegCurl: String(localized: "Standing leg curl")
        case .hipAbAd: String(localized: "Hip abduction / adduction")
        case .hipThrust: String(localized: "Hip thrust machine")
        case .gluteKickback: String(localized: "Glute kickback machine")
        case .standingCalf: String(localized: "Standing calf machine")
        case .seatedCalf: String(localized: "Seated calf machine")
        case .tibialis: String(localized: "Tibialis machine")
        case .backExtension: String(localized: "Back extension bench")
        case .ghd: String(localized: "Glute-ham bench (GHD)")
        case .reverseHyper: String(localized: "Reverse hyper")
        case .abCrunch: String(localized: "Ab crunch machine")
        case .abCoaster: String(localized: "Ab coaster")
        case .rower: String(localized: "Rowing machine")
        case .sled: String(localized: "Weight sled")
        case .battleRopes: String(localized: "Battle ropes")
        case .plyoBox: String(localized: "Plyo box")
        case .bands: String(localized: "Resistance bands")
        case .jumpRope: String(localized: "Jump rope")
        case .medicineBall: String(localized: "Medicine ball")
        case .stabilityBall: String(localized: "Stability ball")
        case .sliders: String(localized: "Sliders")
        case .abWheel: String(localized: "Ab wheel")
        case .wristRoller: String(localized: "Wrist roller")
        }
    }

    /// Shown when the item has no rendered picture.
    var symbol: String {
        switch self {
        case .dumbbells: return "dumbbell.fill"
        case .kettlebell, .landmine: return "figure.strengthtraining.functional"
        case .pullUpBar, .dipStation, .assisted: return "figure.climbing"
        default: break
        }
        return switch group {
        case .freeWeights, .benches: "figure.strengthtraining.traditional"
        case .cables, .chestShoulders: "gearshape.2.fill"
        case .backArms: "figure.rower"
        case .legs: "figure.step.training"
        case .core: "figure.core.training"
        case .cardio: "figure.mixed.cardio"
        case .smallGear: "figure.flexibility"
        }
    }

    var imageName: String { "equip-\(rawValue)" }
}

// MARK: - Presets

enum GearPreset: String, CaseIterable, Identifiable {
    case fullGym, smallGym, home, bodyweight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fullGym: String(localized: "Full gym")
        case .smallGym: String(localized: "Small gym")
        case .home: String(localized: "Home")
        case .bodyweight: String(localized: "Bodyweight only")
        }
    }

    var detail: String {
        switch self {
        case .fullGym: String(localized: "All equipment")
        case .smallGym: String(localized: "Free weights, cables, a few machines")
        case .home: String(localized: "Dumbbells, bench, bands")
        case .bodyweight: String(localized: "No equipment")
        }
    }

    var symbol: String {
        switch self {
        case .fullGym: "building.2.fill"
        case .smallGym: "dumbbell.fill"
        case .home: "house.fill"
        case .bodyweight: "figure.walk"
        }
    }

    var gear: Set<GearID> {
        switch self {
        case .fullGym:
            Set(GearID.allCases)
        case .smallGym:
            Set<GearID>([.dumbbells, .barbell, .ezBar, .kettlebell, .squatRack, .bench, .pullUpBar,
                         .dipStation, .cable, .smith, .latPulldown, .cableRow, .legPress, .legExtension,
                         .lyingLegCurl, .seatedLegCurl])
                .union(GearGroup.smallGear.items)
        case .home:
            // A doorway pull-up bar is common at home, so it is in.
            Set<GearID>([.dumbbells, .kettlebell, .bench, .pullUpBar]).union(GearGroup.smallGear.items)
        case .bodyweight:
            []
        }
    }
}

// MARK: - What each exercise needs

enum EquipmentCatalog {
    /// Gear `exercise` needs; empty when it needs nothing (bodyweight).
    static func requiredGear(for exercise: Exercise) -> Set<GearID> {
        if let cached = cache[exercise.name] { return cached }
        return compute(exercise)
    }

    /// Built once for the whole library, so a filter pass is set work only.
    private static let cache: [String: Set<GearID>] = {
        var map: [String: Set<GearID>] = [:]
        for exercise in SampleData.exercises where map[exercise.name] == nil {
            map[exercise.name] = compute(exercise)
        }
        return map
    }()

    static func compute(_ exercise: Exercise) -> Set<GearID> {
        let name = exercise.name.lowercased()
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }

        switch exercise.equipment {
        case "MACHINE":
            guard let gear = machine(for: name) else { return [] }
            // Done on a bench beside or under the Smith bar; every other
            // machine has its own seat.
            if gear == .smith, has("bench", "incline", "decline", "hip thrust", "bulgarian",
                                   "shoulder press") { return [.smith, .bench] }
            return [gear]
        case "BELT":
            return [.beltSquat]
        default:
            break
        }

        var gear: Set<GearID> = []
        switch exercise.equipment {
        case "BARBELL", "PLATE": gear.insert(.barbell)
        case "EZ BAR": gear.insert(.ezBar)
        case "TRAP BAR": gear.insert(.trapBar)
        case "SAFETY BAR": gear.insert(.safetyBar)
        case "DUMBBELL": gear.insert(.dumbbells)
        case "KETTLEBELL": gear.insert(.kettlebell)
        case "LANDMINE": gear.insert(.landmine)
        case "CABLE":
            // A lat pulldown or seated row station, or a cable station's
            // high or low pulley (`isMet` accepts either).
            // Seated on the floor in front of the pulley (2026-12-22), the
            // station's own seat and thigh pads are in the way: a cable tower.
            if has("lat pulldown"), !has("floor-seated") {
                gear.insert(.latPulldown)
            } else if has("seated cable row", "low cable row", "single-arm cable row") {
                gear.insert(.cableRow)
            } else {
                gear.insert(.cable)
            }
        case "BENCH": gear.insert(.bench)
        case "DIP BELT": gear.insert(.dipBelt)
        case "TOWEL": gear.insert(.pullUpBar) // the towels hang over a bar
        case "BAND": gear.insert(.bands)
        case "MEDICINE BALL": gear.insert(.medicineBall)
        case "SWISS BALL": gear.insert(.stabilityBall)
        case "SLIDERS": gear.insert(.sliders)
        case "AB WHEEL": gear.insert(.abWheel)
        case "WRIST ROLLER": gear.insert(.wristRoller)
        case "JUMP ROPE": gear.insert(.jumpRope)
        case "SLED": gear.insert(.sled)
        case "ROWER": gear.insert(.rower)
        case "BATTLE ROPE": gear.insert(.battleRopes)
        case "PLYO BOX": gear.insert(.plyoBox)
        default:
            break // BODYWEIGHT, or a string this file doesn't know
        }

        if has("medicine ball") { gear.insert(.medicineBall) }

        // What the lift is done on, read from its name.
        if has("pull-up", "chin-up", "hanging", "toe-to-bar") {
            gear.insert(.pullUpBar)
        }
        if has("inverted row") {
            // A bar at about hip height: the Smith bar, or a barbell in a
            // rack (`isMet`). A pull-up bar is too high to lie under.
            gear.insert(.smith)
        }
        if has("chest dip", "captain's chair") {
            gear.insert(.dipStation)
        }
        if has("sissy squat") {
            gear.insert(.sissySquat)
        }
        if has("step-up", "box squat") {
            gear.insert(.plyoBox)
        }
        if has("preacher") {
            gear.insert(.preacher)
        } else if has("bench", "incline", "decline", "hip thrust", "spider", "seal row",
                       "chest-supported", "skull crusher", "larsen", "pullover", "bulgarian",
                       "rear-foot-elevated", "concentration curl", "dumbbell lying")
                    || (has("dumbbell fly") && !has("reverse"))
                    || onBench.contains(exercise.name) {
            gear.insert(.bench)
        }
        if has("back extension", "hip extension") {
            gear.insert(.backExtension)
        }
        if fromRack.contains(exercise.name) {
            gear.insert(.squatRack)
        }
        return gear
    }

    /// Barbell lifts that start with the bar in a rack. Bench presses are not
    /// here: the bench has its own uprights.
    private static let fromRack: Set<String> = [
        "Back Squat", "Front Squat", "Box Squat", "Pause Squat", "Safety Bar Squat", "Zercher Squat",
        "Heel-Elevated Squat", "Cyclist Squat", "Barbell Sumo Squat", "Split Squat",
        "Barbell Bulgarian Split Squat", "Barbell Step-Up", "Barbell Thruster",
        "Good Morning", "Seated Good Morning", "Rack Pull", "Barbell Standing Calf Raise",
        "Barbell Floor Press", "Behind-the-Neck Press", "Z Press", "Push Jerk", "Split Jerk",
        "Behind-the-Back Barbell Shrug", "Behind-the-Back Wrist Curl", "Barbell Static Hold",
    ]

    /// Lifts whose set-up has you lie on a bench, lean on it or set its back,
    /// though the name doesn't say so. One you only sit on is not here: any
    /// chair does for a seated calf raise or a wrist curl over the knees.
    private static let onBench: Set<String> = [
        "Neutral-Grip Dumbbell Press", "Dumbbell Squeeze Press",
        "One-Arm Dumbbell Row", "Feet-Elevated Inverted Row",
        "Dumbbell Shoulder Press", "Neutral-Grip Dumbbell Shoulder Press", "Arnold Press",
        "Seated Dumbbell Press", "Seated Barbell Overhead Press",
        "Y-Raise", "Powell Raise",
        "Seated Dumbbell Curl", "Wrist Curl", "Seated Good Morning",
    ]

    /// Whether `owned` covers `gear` for this lift. Some needs have a
    /// stand-in: a cable station for a cable pulldown or seated row, a
    /// dumbbell or kettlebell for a plate (PLATE), a barbell in a rack for
    /// the Smith bar of an inverted row, and a bench for the box of a step-up
    /// or box squat (not of a jump).
    static func isMet(_ gear: GearID, for exercise: Exercise, owned: Set<GearID>) -> Bool {
        if owned.contains(gear) { return true }
        switch (gear, exercise.equipment) {
        case (.latPulldown, "CABLE"), (.cableRow, "CABLE"): return owned.contains(.cable)
        case (.barbell, "PLATE"): return !owned.isDisjoint(with: [.dumbbells, .kettlebell])
        case (.smith, "BODYWEIGHT"): return owned.isSuperset(of: [.barbell, .squatRack])
        case (.plyoBox, "BARBELL"), (.plyoBox, "DUMBBELL"): return owned.contains(.bench)
        default: return false
        }
    }

    /// MACHINE has no subtype, so the machine comes from the name. Order
    /// matters: "Smith Machine Calf Raise" is a Smith lift, "Leg Press Calf
    /// Raise" a leg-press one. Nil for a machine this file doesn't know, so
    /// a new lift is never hidden by mistake.
    private static func machine(for name: String) -> GearID? {
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        if has("smith") { return .smith }
        // Legs & glutes
        if has("belt squat") { return .beltSquat }
        if has("pendulum") { return .pendulumSquat }
        if has("vertical hack") { return .verticalHackSquat }
        if has("hack squat") { return .hackSquat }
        if has("v-squat") { return .vSquat }
        if has("vertical leg press") { return .verticalLegPress }
        if has("leg press", "single-leg press", "calf press") { return .legPress }
        if has("leg extension", "single-leg extension") { return .legExtension }
        if has("seated leg curl") { return .seatedLegCurl }
        if has("standing leg curl", "kneeling leg curl") { return .standingLegCurl }
        if has("leg curl", "single-leg curl") { return .lyingLegCurl }
        if has("tibialis") { return .tibialis }
        if has("seated calf") { return .seatedCalf }
        if has("calf") { return .standingCalf }
        if has("abduction", "adduction") { return .hipAbAd }
        if has("hip thrust") { return .hipThrust }
        if has("glute press", "glute kickback") { return .gluteKickback }
        // Core & lower back
        if has("glute-ham") { return .ghd }
        if has("reverse hyper") { return .reverseHyper }
        if has("ab coaster") { return .abCoaster }
        // Seated back to front on the lat pulldown station, the arms hooked
        // round its thigh rollers (2026-12-22).
        if has("seated leg raise") { return .latPulldown }
        if has("crunch") { return .abCrunch }
        // Chest & shoulders
        if has("pec deck") { return .pecDeck }
        if has("incline chest press") { return .inclinePress }
        if has("decline chest press") { return .declinePress }
        if has("chest press") { return .chestPress }
        if has("shoulder press") { return .shoulderPress }
        if has("lateral raise") { return .lateralRaise }
        // Back & arms
        if has("assisted dip", "machine pull-up") { return .assisted }
        if has("preacher", "biceps curl", "machine curl") { return .curlMachine }
        if has("pullover") { return .pullover }
        if has("pulldown") { return .leverPulldown }
        if has("t-bar") { return .tBarRow }
        if has("high row") { return .highRow }
        if has("kneeling"), has("row") { return .kneelingRow }
        if has("row") { return .rowMachine }
        return nil
    }

    // MARK: Lists saved by an older version

    /// What a tick from list version 1 (32 broader types) stands for now.
    private static let split: [String: Set<GearID>] = [
        "barbell": [.barbell, .squatRack],
        "safety-bar": [.safetyBar, .squatRack],
        "cable": [.cable, .cableRow],
        "chest-press": [.chestPress, .inclinePress, .declinePress],
        "shoulder-press": [.shoulderPress, .lateralRaise],
        "lat-pulldown": [.latPulldown, .leverPulldown, .pullover],
        "row-machine": [.rowMachine, .kneelingRow, .highRow, .tBarRow],
        "preacher": [.preacher, .curlMachine],
        "leg-press": [.legPress, .verticalLegPress],
        "hack-squat": [.hackSquat, .verticalHackSquat, .vSquat],
        "leg-curl": [.lyingLegCurl, .seatedLegCurl, .standingLegCurl],
        "calf-machine": [.standingCalf, .seatedCalf, .tibialis],
        "glute-machine": [.hipThrust, .gluteKickback],
        "back-extension": [.backExtension, .ghd, .reverseHyper],
        "other-machines": [.beltSquat, .abCrunch, .abCoaster],
        "small-gear": [.bands, .medicineBall, .stabilityBall, .sliders, .abWheel, .wristRoller],
        "conditioning": [.rower, .sled, .battleRopes, .plyoBox, .jumpRope],
    ]

    /// The presets as list version 1 saved them.
    private static let oldPresets: [Set<String>: GearPreset] = [
        ["dumbbells", "barbell", "ez-bar", "kettlebell", "bench", "pull-up-bar", "dip-station", "cable",
         "smith", "leg-press", "leg-extension", "leg-curl", "lat-pulldown", "small-gear"]: .smallGym,
        ["dumbbells", "kettlebell", "bench", "pull-up-bar", "small-gear"]: .home,
    ]

    /// A version 1 list in today's types. Whoever picked a preset keeps that
    /// preset; a list ticked one by one keeps every machine it covered.
    static func upgraded(_ saved: Set<String>) -> Set<GearID> {
        if let preset = oldPresets[saved] { return preset.gear }
        return saved.reduce(into: []) { gear, id in
            if let parts = split[id] {
                gear.formUnion(parts)
            } else if let same = GearID(rawValue: id) {
                gear.insert(same)
            }
        }
    }
}

// MARK: - The user's gear

/// What the user has, and whether lifts they can't do are dimmed or hidden.
/// Kept on the device only (UserDefaults); never uploaded.
@Observable
final class EquipmentStore {
    static let shared = EquipmentStore()

    enum Mode: String, CaseIterable, Identifiable {
        case dim, hide
        var id: String { rawValue }
        var title: String {
            switch self {
            case .dim: String(localized: "Dim and move to bottom")
            case .hide: String(localized: "Hide")
            }
        }
    }

    private enum Key {
        static let owned = "equipment.owned"
        static let allGear = "equipment.allGear"
        static let mode = "equipment.mode"
        static let hasChosen = "equipment.hasChosen"
        static let listVersion = "equipment.listVersion"
    }

    /// Version of the saved list of types; 2 since the machines were split
    /// into single types. A list saved without one is version 1.
    private static let listVersion = 2

    private(set) var owned: Set<GearID>
    var mode: Mode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: Key.mode) }
    }
    /// False until the first-open sheet has been answered.
    var hasChosen: Bool {
        didSet { UserDefaults.standard.set(hasChosen, forKey: Key.hasChosen) }
    }

    private init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Key.allGear) == nil || defaults.bool(forKey: Key.allGear) {
            owned = Set(GearID.allCases)
        } else if let data = defaults.data(forKey: Key.owned),
                  let raw = try? JSONDecoder().decode([String].self, from: data) {
            owned = defaults.integer(forKey: Key.listVersion) >= Self.listVersion
                ? Set(raw.compactMap(GearID.init(rawValue:)))
                : EquipmentCatalog.upgraded(Set(raw))
        } else {
            owned = Set(GearID.allCases)
        }
        mode = Mode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .dim
        hasChosen = defaults.bool(forKey: Key.hasChosen)
    }

    var hasEverything: Bool { owned.isSuperset(of: GearID.allCases) }

    func setOwned(_ gear: Set<GearID>) {
        owned = gear
        let defaults = UserDefaults.standard
        // Full gym is kept as a flag, so gear added in a later version is on
        // for it too.
        defaults.set(hasEverything, forKey: Key.allGear)
        if let data = try? JSONEncoder().encode(gear.map(\.rawValue).sorted()) {
            defaults.set(data, forKey: Key.owned)
            defaults.set(Self.listVersion, forKey: Key.listVersion)
        }
    }

    /// Gear the lift needs that the user doesn't have, in catalog order.
    func missing(for exercise: Exercise) -> [GearID] {
        let need = EquipmentCatalog.requiredGear(for: exercise)
        guard !need.isEmpty else { return [] }
        return GearID.allCases.filter {
            need.contains($0) && !EquipmentCatalog.isMet($0, for: exercise, owned: owned)
        }
    }

    func canDo(_ exercise: Exercise) -> Bool {
        let owned = owned
        return EquipmentCatalog.requiredGear(for: exercise)
            .allSatisfy { EquipmentCatalog.isMet($0, for: exercise, owned: owned) }
    }

    /// The preset that matches the current gear exactly, if any.
    var matchingPreset: GearPreset? {
        GearPreset.allCases.first { $0.gear == owned }
    }
}
