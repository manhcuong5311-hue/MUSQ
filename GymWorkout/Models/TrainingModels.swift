//
//  TrainingModels.swift
//  GymWorkout
//
//  Domain types behind the Train and Muscles tabs: training muscle groups,
//  how an exercise loads them, presets, and the logged workout history.
//
//  Exercises themselves are NOT redefined here — `SampleData.exercises` is the
//  database, and workouts refer to an exercise by its (unique, stable) name.
//

import Foundation

// MARK: - Muscle groups

/// The groups the app plans and tracks training by. Coarser than the
/// anatomical names in `MuscleActivation` (e.g. "Anterior Deltoid" and
/// "Posterior Deltoid" are both Shoulders).
enum MuscleGroup: String, CaseIterable, Codable, Identifiable, Hashable {
    case chest, back, shoulders, biceps, triceps, forearms
    case abs, glutes, quads, hamstrings, calves, adductors

    var id: String { rawValue }

    /// The group's name on screen, localized; `rawValue` is the stored key.
    var title: String {
        switch self {
        case .chest: return String(localized: "Chest", comment: "Muscle group")
        case .back: return String(localized: "muscleGroup.back", defaultValue: "Back",
                                  comment: "Muscle group (not the back button)")
        case .shoulders: return String(localized: "Shoulders", comment: "Muscle group")
        case .biceps: return String(localized: "Biceps", comment: "Muscle group")
        case .triceps: return String(localized: "Triceps", comment: "Muscle group")
        case .forearms: return String(localized: "Forearms", comment: "Muscle group")
        case .abs: return String(localized: "Abs & Core", comment: "Muscle group")
        case .glutes: return String(localized: "Glutes", comment: "Muscle group")
        case .quads: return String(localized: "Quads", comment: "Muscle group")
        case .hamstrings: return String(localized: "Hamstrings", comment: "Muscle group")
        case .calves: return String(localized: "Calves", comment: "Muscle group")
        case .adductors: return String(localized: "Adductors", comment: "Muscle group")
        }
    }

    enum Area { case upper, lower, core }

    /// Used to compare a group against its neighbours ("less trained than
    /// your other upper-body muscle groups").
    var area: Area {
        switch self {
        case .chest, .back, .shoulders, .biceps, .triceps, .forearms: return .upper
        case .glutes, .quads, .hamstrings, .calves, .adductors: return .lower
        case .abs: return .core
        }
    }

    /// The group an anatomical muscle name belongs to — the group of its
    /// `MusclePart`, so the two can never disagree.
    init?(muscleName name: String) {
        guard let part = MusclePart(muscleName: name) else { return nil }
        self = part.group
    }

    /// The parts recovery tracks inside this group.
    var parts: [MusclePart] { MusclePart.allCases.filter { $0.group == self } }
}

/// The finer muscles recovery is tracked by. A group is only as tired as the
/// parts a session for it actually needs: a chest day works the front delts
/// as a helper, not the side or rear delts, so it must not rule out a
/// shoulder session the next day.
enum MusclePart: String, CaseIterable, Codable, Identifiable, Hashable {
    case chest
    case frontDelts, sideDelts, rearDelts
    case lats, upperBack, lowerBack
    case biceps, triceps, forearms, abs
    case glutes, quads, hamstrings, calves, adductors

    var id: String { rawValue }

    var group: MuscleGroup {
        switch self {
        case .chest: return .chest
        case .frontDelts, .sideDelts, .rearDelts: return .shoulders
        case .lats, .upperBack, .lowerBack: return .back
        case .biceps: return .biceps
        case .triceps: return .triceps
        case .forearms: return .forearms
        case .abs: return .abs
        case .glutes: return .glutes
        case .quads: return .quads
        case .hamstrings: return .hamstrings
        case .calves: return .calves
        case .adductors: return .adductors
        }
    }

    var title: String {
        switch self {
        case .frontDelts: return String(localized: "Front delts", comment: "Muscle part")
        case .sideDelts: return String(localized: "Side delts", comment: "Muscle part")
        case .rearDelts: return String(localized: "Rear delts", comment: "Muscle part")
        case .lats: return String(localized: "Lats", comment: "Muscle part")
        case .upperBack: return String(localized: "Upper back", comment: "Muscle part")
        case .lowerBack: return String(localized: "Lower back", comment: "Muscle part")
        default: return group.title
        }
    }

    /// Keyword-matched so the names already used across `SampleData` (and
    /// library meta labels such as `MID-BACK` or `POSTERIOR CHAIN`) all
    /// resolve without a lookup table per exercise. Order matters: the
    /// specific deltoid heads are tested before plain "deltoid".
    init?(muscleName name: String) {
        let n = name.lowercased()
        func has(_ words: String...) -> Bool { words.contains { n.contains($0) } }

        if has("biceps femoris", "hamstring", "semitendinosus", "semimembranosus") { self = .hamstrings }
        else if has("pector", "chest") { self = .chest }
        else if has("anterior deltoid", "front delt") { self = .frontDelts }
        else if has("posterior deltoid", "rear delt", "rotator cuff", "infraspinatus", "teres minor",
                    "supraspinatus", "subscapularis") { self = .rearDelts }
        else if has("deltoid", "delt") { self = .sideDelts }
        else if has("latissimus", "lats", "teres") { self = .lats }
        // Quadratus lumborum before the quads, which "quad" would match.
        else if has("erector", "spinae", "lower back", "posterior chain", "quadratus lumborum") { self = .lowerBack }
        else if has("trapez", "rhomboid", "levator scapulae", "back") { self = .upperBack }
        else if has("glute") { self = .glutes }
        else if has("quad", "rectus femoris", "vastus") { self = .quads }
        else if has("adductor") { self = .adductors }
        else if has("abdomin", "oblique", "core", "abs") { self = .abs }
        else if has("brachioradialis", "forearm", "wrist", "grip", "finger", "digitorum", "pollicis", "carpi") { self = .forearms }
        else if has("biceps", "brachialis") { self = .biceps }
        else if has("triceps") { self = .triceps }
        // The shin's tibialis anterior and the fibularis (peroneal) muscles
        // count with the calves: the lower leg is one part to recover.
        else if has("gastrocnemius", "soleus", "calf", "calves", "tibialis", "fibularis", "peroneus") { self = .calves }
        else { return nil }
    }
}

// MARK: - Exercise → muscle contribution

enum ContributionRole: String, Codable, Hashable {
    case primary, secondary

    /// Effective sets one completed set adds to a muscle in this role. The one
    /// place these weights live — change them here and every calculation,
    /// including newly logged history, follows.
    var defaultWeight: Double {
        switch self {
        case .primary: return 1.0
        case .secondary: return 0.5
        }
    }
}

struct ExerciseMuscleContribution: Codable, Hashable {
    let muscle: MuscleGroup
    let role: ContributionRole
    /// Effective sets per completed set.
    let weight: Double

    init(muscle: MuscleGroup, role: ContributionRole, weight: Double? = nil) {
        self.muscle = muscle
        self.role = role
        self.weight = weight ?? role.defaultWeight
    }
}

/// The same load at the finer level recovery uses: a bench press works the
/// chest as a primary mover and only the front delts (not all of Shoulders)
/// as a helper.
struct MusclePartContribution: Codable, Hashable {
    let part: MusclePart
    let role: ContributionRole
    /// Effective sets per completed set.
    let weight: Double

    init(part: MusclePart, role: ContributionRole, weight: Double? = nil) {
        self.part = part
        self.role = role
        self.weight = weight ?? role.defaultWeight
    }
}

// MARK: - Presets

enum PresetLevel: String, Codable, CaseIterable, Hashable {
    case basic, advanced
    /// The user's own presets for the group, Preset 1 to 3. Never written
    /// into `WorkoutSession.levels` (see `mineGroups`), so a file stays
    /// readable by builds that predate them. `mine` is Preset 1, the one
    /// list earlier builds saved.
    case mine, mine2, mine3

    static let saved: [PresetLevel] = [.mine, .mine2, .mine3]

    /// 1, 2 or 3 for a saved preset.
    var slot: Int? { Self.saved.firstIndex(of: self).map { $0 + 1 } }
    var isSaved: Bool { slot != nil }

    /// "PRESET 2", "BASIC".
    var title: String { name.uppercased() }
    /// "Preset 2", "Basic".
    var name: String {
        slot.map { String(localized: "Preset \($0)") }
            ?? (self == .basic ? String(localized: "Basic", comment: "Built-in preset level")
                               : String(localized: "Advanced", comment: "Built-in preset level"))
    }
}

/// A set target: reps, or seconds for a timed exercise (see `SetMeasure`).
struct RepRange: Codable, Hashable {
    var lower: Int
    var upper: Int

    init(_ lower: Int, _ upper: Int) {
        self.lower = lower
        self.upper = max(lower, upper)
    }

    var label: String { lower == upper ? "\(lower)" : "\(lower)–\(upper)" }
}

/// What a set counts. Most exercises count reps; holds such as Plank count
/// seconds. A timed exercise keeps the same fields — its `RepRange` and each
/// set's `reps` hold seconds — so planning, editing and logging need no
/// second path.
enum SetMeasure: String, Codable, Hashable {
    case reps, time

    /// Default target when an exercise is added by hand.
    var defaultTarget: RepRange {
        switch self {
        case .reps: return RepRange(10, 12)
        case .time: return RepRange(30, 45)
        }
    }

    /// One tap of a set's stepper.
    var step: Int { self == .time ? 5 : 1 }

    /// "10–12" or "30–45s".
    func label(_ range: RepRange) -> String {
        self == .time ? String(localized: "\(range.label)s", comment: "A target in seconds, e.g. 30–45s") : range.label
    }

    /// "10 reps", or a held time: "45s", "1:05".
    func value(_ count: Int) -> String {
        self == .time ? Self.clock(count)
            : (count == 1 ? String(localized: "\(count) rep") : String(localized: "\(count) reps"))
    }

    /// "45s" under a minute, "1:05" from a minute on.
    static func clock(_ seconds: Int) -> String {
        seconds < 60 ? String(localized: "\(seconds)s", comment: "Seconds, abbreviated: 45s")
                     : String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

struct PresetItem: Codable, Hashable {
    let exerciseName: String
    let sets: Int
    let reps: RepRange
}

struct ExercisePreset: Hashable {
    let group: MuscleGroup
    let level: PresetLevel
    let items: [PresetItem]
}

// MARK: - Workout history

struct WorkoutSet: Identifiable, Codable, Hashable {
    var id = UUID()
    /// Reps done — or seconds held, for a timed exercise.
    var reps: Int
    /// Load in kilograms, whatever unit the user sees. Nil means none was
    /// entered: bodyweight, or not logged.
    var weight: Double? = nil
    var isCompleted = false
    /// When the set was marked done — what recovery times are measured from.
    var completedAt: Date? = nil
}

struct WorkoutExercise: Identifiable, Codable, Hashable {
    var id = UUID()
    /// Key into `SampleData.exercises`.
    var exerciseName: String
    /// The muscle group this exercise was planned under.
    var group: MuscleGroup
    var repRange: RepRange
    var sets: [WorkoutSet]
    /// Snapshot of how the exercise loads each muscle when it was logged, so
    /// history stays stable if the exercise data is edited later.
    var contributions: [ExerciseMuscleContribution]
    /// The same snapshot per `MusclePart`, for recovery. Nil in history saved
    /// before parts existed; recovery then looks the exercise up again.
    var partContributions: [MusclePartContribution]? = nil
    /// How the exercise's model painted the chest's three heads when it was
    /// logged, for the muscle map's chest bands. Nil in history saved before
    /// the bands existed, or for a model with no chest lit; the map then
    /// looks the exercise up again.
    var chestHeads: ChestPaint.Heads? = nil
    var isCompleted = false
    /// Reps or time. Nil in history saved before timed sets existed, which
    /// was all reps.
    var measure: SetMeasure? = nil
    /// The earlier day whose weights and reps fill the sets, while the user
    /// hasn't changed them (`WorkoutStore.prefilled`, 2026-12-07). Nil once
    /// they have, and for anything planned before then.
    var prefilledFrom: Date? = nil

    var completedSets: [WorkoutSet] { sets.filter(\.isCompleted) }
    var isTimed: Bool { measure == .time }
    var setMeasure: SetMeasure { measure ?? .reps }
    /// "3 × 10–12" or "3 × 30–45s".
    var targetLabel: String { "\(sets.count) × \(setMeasure.label(repRange))" }

    /// Weight × reps over completed sets, in kilograms. Timed sets carry no
    /// volume.
    var volume: Double {
        guard !isTimed else { return 0 }
        return completedSets.reduce(0) { $0 + ($1.weight ?? 0) * Double($1.reps) }
    }
}

struct WorkoutSession: Identifiable, Codable, Hashable {
    var id = UUID()
    /// Start of the calendar day the session belongs to.
    var day: Date
    var exercises: [WorkoutExercise] = []
    /// Basic/Advanced per muscle group, keyed by `MuscleGroup.rawValue`.
    var levels: [String: PresetLevel] = [:]
    /// Groups whose plan came from one of the user's presets, by
    /// `WorkoutStore.presetKey`: `MuscleGroup.rawValue` for Preset 1,
    /// "chest#2" for Preset 2. Kept apart from `levels` so older builds,
    /// which don't know those levels, still decode the file.
    var mineGroups: [String]? = nil
    var completedAt: Date? = nil
    /// Effective completed sets per muscle, keyed by `MuscleGroup.rawValue`,
    /// saved when the workout is completed.
    var effectiveSets: [String: Double] = [:]
    /// The walk suggested after a weight-loss workout was done. Nil when
    /// none was logged.
    var walkDone: Bool? = nil

    var groups: [MuscleGroup] {
        var seen: [MuscleGroup] = []
        for exercise in exercises where !seen.contains(exercise.group) { seen.append(exercise.group) }
        return seen
    }

    var hasCompletedSets: Bool { exercises.contains { !$0.completedSets.isEmpty } }
    var completedSetCount: Int { exercises.reduce(0) { $0 + $1.completedSets.count } }
    /// Weight × reps over completed sets, in kilograms.
    var volume: Double { exercises.reduce(0) { $0 + $1.volume } }
}

// MARK: - Recovery

enum TrainingExperience: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate, advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: return String(localized: "Beginner", comment: "Training experience")
        case .intermediate: return String(localized: "Intermediate", comment: "Training experience")
        case .advanced: return String(localized: "Advanced", comment: "Training experience")
        }
    }
}

// MARK: - Profile

/// Asked during onboarding to shape suggestions — never to limit what can be
/// trained.
enum Sex: String, Codable, CaseIterable, Identifiable {
    case female, male, unspecified

    var id: String { rawValue }

    var title: String {
        switch self {
        case .female: return String(localized: "Female")
        case .male: return String(localized: "Male")
        case .unspecified: return String(localized: "Prefer not to say")
        }
    }
}

/// `loseWeight` is "Lose fat" and `getFit` "Stay fit" on screen since the
/// plan onboarding (2026-11-21); the raw values stay what profiles saved.
enum FitnessGoal: String, Codable, CaseIterable, Identifiable {
    case loseWeight, buildMuscle, recomp, getFit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .loseWeight: return String(localized: "Lose fat", comment: "Fitness goal")
        case .buildMuscle: return String(localized: "Build muscle", comment: "Fitness goal")
        case .recomp: return String(localized: "Recomp", comment: "Fitness goal: lose fat and build muscle at the same time")
        case .getFit: return String(localized: "Stay fit", comment: "Fitness goal: keep the weight, train for health")
        }
    }

    /// Losing or gaining toward a target weight.
    var hasTarget: Bool { self == .loseWeight || self == .buildMuscle }
}

/// The onboarding answers. Experience lives on the store next to it, since
/// recovery reads it on its own.
/// How the week's sessions divide the body.
///
/// Full Body, Bro split and Custom came with the schedule editor
/// (2026-11-27). Builds before it only know the first three and would set
/// the whole workouts file aside on an unknown value, so `UserProfile.split`
/// only ever stores `legacy`; the real choice lives in
/// `UserProfile.schedule`, a key those builds skip.
enum TrainingSplit: String, Codable, CaseIterable, Identifiable {
    case upperLower, frontBack, pushPullLegs
    case fullBody, bro, custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .upperLower: return String(localized: "Upper / Lower", comment: "Training split")
        case .frontBack: return String(localized: "Front / Back", comment: "Training split")
        case .pushPullLegs: return String(localized: "Push / Pull / Legs", comment: "Training split")
        case .fullBody: return String(localized: "Full Body", comment: "Training split: the whole body every session")
        case .bro: return String(localized: "Bro split", comment: "Training split: chest, back, legs, shoulders, arms on their own days")
        case .custom: return String(localized: "Custom", comment: "Training split the user builds")
        }
    }

    /// Known to builds before the schedule editor.
    var isLegacy: Bool { self == .upperLower || self == .frontBack || self == .pushPullLegs }

    /// The nearest split older builds know, the only kind written to
    /// `UserProfile.split`: full body trains front and back each session,
    /// a bro or custom week reads closest to push / pull / legs.
    var legacy: TrainingSplit {
        switch self {
        case .upperLower, .frontBack, .pushPullLegs: return self
        case .fullBody: return .frontBack
        case .bro, .custom: return .pushPullLegs
        }
    }
}

// MARK: - Schedule

/// One day the user built for a Custom split: a name and its groups.
struct ScheduleDay: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var groups: [MuscleGroup]
}

/// A date picked by hand in the By-date schedule: a rest day, or a day's
/// groups. The groups are a copy, so a later change of split doesn't
/// rewrite a date already planned.
struct DatedPlan: Codable, Hashable {
    var isRest: Bool
    var name: String? = nil
    var groups: [MuscleGroup] = []

    static let rest = DatedPlan(isRest: true)
}

/// How the user's training week runs (2026-11-27). Weekly: training
/// weekdays, every other day a rest day, the split's days laid on them in
/// turn. By date: the same week, with single dates set by hand on top.
/// Profiles saved before it have none; `ProgramAdvisor.schedule(for:)`
/// reads their split and weekdays as a weekly schedule.
struct TrainingSchedule: Codable, Hashable {
    enum Mode: String, Codable, CaseIterable, Identifiable {
        case weekly, byDate
        var id: String { rawValue }
    }

    var mode: Mode = .weekly
    var split: TrainingSplit = .pushPullLegs
    /// Training days, as `Calendar` weekday numbers (1 = Sunday); the rest
    /// of the week is rest. Empty in a By-date schedule with no weekly days.
    var weekdays: [Int] = []
    /// A Custom split's days, in rotation order.
    var customDays: [ScheduleDay] = []
    /// Dates set by hand, keyed by `key(for:)`. Only read in By-date mode.
    var dated: [String: DatedPlan] = [:]
    /// The week the rotation counts from, so it runs on across weeks when
    /// the days don't divide the week evenly. Nil reads as a fixed Monday.
    var anchor: Date? = nil

    init(mode: Mode = .weekly, split: TrainingSplit = .pushPullLegs, weekdays: [Int] = [],
         customDays: [ScheduleDay] = [], dated: [String: DatedPlan] = [:], anchor: Date? = nil) {
        self.mode = mode
        self.split = split
        self.weekdays = weekdays
        self.customDays = customDays
        self.dated = dated
        self.anchor = anchor
    }

    private enum CodingKeys: String, CodingKey { case mode, split, weekdays, customDays, dated, anchor }

    /// Every field optional, and a value a later build adds (a new split,
    /// a new muscle group) falls back rather than failing the profile.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = (try? c.decodeIfPresent(Mode.self, forKey: .mode)) ?? .weekly
        split = (try? c.decodeIfPresent(TrainingSplit.self, forKey: .split)) ?? .pushPullLegs
        weekdays = ((try? c.decodeIfPresent([Int].self, forKey: .weekdays)) ?? []).filter { (1...7).contains($0) }
        customDays = (try? c.decodeIfPresent([ScheduleDay].self, forKey: .customDays)) ?? []
        dated = (try? c.decodeIfPresent([String: DatedPlan].self, forKey: .dated)) ?? [:]
        anchor = try? c.decodeIfPresent(Date.self, forKey: .anchor)
    }

    /// "2026-11-27", in the calendar's own time zone.
    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Drops hand-set dates more than `days` before `now`, so the list
    /// doesn't grow forever.
    mutating func pruneDated(before now: Date = Date(), keepingDays days: Int = 30, calendar: Calendar = .current) {
        guard let cutoff = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now)) else { return }
        let cutoffKey = Self.key(for: cutoff, calendar: calendar)
        // The keys sort as dates.
        dated = dated.filter { $0.key >= cutoffKey }
    }
}

struct UserProfile: Codable, Hashable {
    var sex: Sex
    var goal: FitnessGoal
    var heightCm: Double
    var weightKg: Double
    /// Sessions a week the lifter plans on. Nil in profiles saved before the
    /// question existed.
    var daysPerWeek: Int? = nil
    /// Nil in profiles saved before the question existed, which keep the
    /// rotation they had (see `ProgramAdvisor.split(for:)`).
    var split: TrainingSplit? = nil
    /// What the app calls the lifter, set in Profile; nil until they give one.
    var name: String? = nil

    // The plan onboarding's answers (2026-11-21, see `HealthModels.swift`
    // and `NutritionPlan`). Nil in profiles saved before those questions.
    var birthYear: Int? = nil
    var activity: DailyActivity? = nil
    var targetWeightKg: Double? = nil
    var pace: GoalPace? = nil
    /// Training days, as `Calendar` weekday numbers (1 = Sunday).
    var weekdays: [Int]? = nil
    var health: HealthAnswers? = nil
    var measurements: BodyMeasurements? = nil
    /// The schedule editor's week (2026-11-27). Nil in profiles saved
    /// before it, and until the schedule is first saved.
    var schedule: TrainingSchedule? = nil

    /// Saves a schedule and keeps the fields others read in step with it:
    /// `weekdays` (Today's training days), `daysPerWeek`, and `split` as the
    /// nearest split older builds know (see `TrainingSplit.legacy`). A
    /// By-date schedule with no weekly days leaves `weekdays` nil, which
    /// Today reads as any day being a training day.
    mutating func apply(_ schedule: TrainingSchedule) {
        var schedule = schedule
        schedule.pruneDated()
        self.schedule = schedule
        split = schedule.split.legacy
        if schedule.weekdays.isEmpty {
            weekdays = nil
        } else {
            weekdays = schedule.weekdays.sorted()
            daysPerWeek = schedule.weekdays.count
        }
    }

    /// Age this year, from the birth year.
    func age(at date: Date = Date(), calendar: Calendar = .current) -> Int? {
        birthYear.map { calendar.component(.year, from: date) - $0 }
    }

    var bmi: Double {
        let metres = heightCm / 100
        return metres > 0 ? weightKg / (metres * metres) : 0
    }
}

// MARK: - Settings

/// The unit weights are shown and typed in. Storage is always kilograms, so
/// switching never rewrites history.
enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg, lb

    var id: String { rawValue }
    var symbol: String { rawValue }

    private static let kilogramsPerPound = 0.45359237

    func fromKilograms(_ kg: Double) -> Double {
        self == .kg ? kg : kg / Self.kilogramsPerPound
    }

    func toKilograms(_ value: Double) -> Double {
        self == .kg ? value : value * Self.kilogramsPerPound
    }

    /// The step a lift goes up by once every set reached the top of its
    /// target (`ProgressionStep`): 2.5 kg, or 5 lb. In kilograms.
    var progressionStep: Double { self == .kg ? 2.5 : toKilograms(5) }

    /// A set's weight as typed: "62.5", "135". Kilograms keep quarter-plate
    /// precision; pounds round to a tenth so converted values stay clean.
    func number(_ kg: Double) -> String {
        fromKilograms(kg).formatted(.number.precision(.fractionLength(0...(self == .kg ? 2 : 1))).grouping(.never))
    }

    /// "62.5 kg", with a no-break space so the unit never wraps away from
    /// its number (it did in Vietnamese record lines, 2026-11-23).
    func format(_ kg: Double) -> String { "\(number(kg))\u{00A0}\(symbol)" }

    /// A total, rounded to a whole number and grouped: "3,240 kg".
    func total(_ kg: Double) -> String {
        "\(Int(fromKilograms(kg).rounded()).formatted())\u{00A0}\(symbol)"
    }

    /// Height in the system that goes with the unit: "172 cm", or "5′ 8″"
    /// alongside pounds.
    func height(_ cm: Double) -> String {
        guard self == .lb else {
            return String(localized: "\(Int(cm.rounded())) cm", comment: "A height in centimetres: 172 cm")
        }
        let inches = Int((cm / 2.54).rounded())
        return String(localized: "\(inches / 12)′ \(inches % 12)″", comment: "A height in feet and inches: 5′ 8″")
    }

    /// Reads what the user typed, accepting either decimal separator.
    /// Returns kilograms; nil for an empty or unreadable entry.
    func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value >= 0, value < 10_000 else { return nil }
        return toKilograms(value)
    }
}

/// How long the rest timer runs after a set is marked done.
enum RestSetting: String, Codable, CaseIterable, Identifiable {
    case auto, off, s60, s90, s120, s180

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return String(localized: "Auto", comment: "Rest timer setting")
        case .off: return String(localized: "Off", comment: "Rest timer setting")
        case .s60: return "1:00"
        case .s90: return "1:30"
        case .s120: return "2:00"
        case .s180: return "3:00"
        }
    }

    /// Seconds of rest after a set of `exercise`; nil when the timer is off.
    /// Auto rests longer for heavier, lower-rep targets: 3 min up to 6 reps,
    /// 2 min up to 9, 90 s above that, and a minute after a timed hold.
    func seconds(after exercise: WorkoutExercise) -> Int? {
        switch self {
        case .off: return nil
        case .s60: return 60
        case .s90: return 90
        case .s120: return 120
        case .s180: return 180
        case .auto:
            if exercise.isTimed { return 60 }
            if exercise.repRange.lower <= 6 { return 180 }
            if exercise.repRange.lower <= 9 { return 120 }
            return 90
        }
    }
}

enum RecoveryStatus: Hashable {
    /// `partlyReady` is a group-level state: some of the parts a session for
    /// the group needs are still recovering, the rest are ready, so the group
    /// can be trained around them.
    case ready, partlyReady, almostReady, recovering

    var title: String {
        switch self {
        case .ready: return String(localized: "Ready", comment: "Recovery status")
        case .partlyReady: return String(localized: "Partly ready", comment: "Recovery status")
        case .almostReady: return String(localized: "Almost ready", comment: "Recovery status")
        case .recovering: return String(localized: "Recovering", comment: "Recovery status")
        }
    }

    var severity: Int {
        switch self {
        case .ready: return 0
        case .partlyReady: return 1
        case .almostReady: return 2
        case .recovering: return 3
        }
    }
}

/// How a part was worked on the day that counts for its recovery.
enum LoadKind: Hashable {
    /// Trained as a primary mover.
    case direct
    /// Only helped (a secondary mover), but in so many sets that it counts
    /// as training it.
    case heavyIndirect
    /// Only helped, in a moderate amount. Noted, never blocks training.
    case indirect

    /// Whether the load starts a full recovery window.
    var counts: Bool { self != .indirect }
}

/// One part's most relevant recent load and the estimate that follows.
struct MusclePartRecord: Identifiable, Hashable {
    let part: MusclePart
    let kind: LoadKind
    let lastTrainedAt: Date
    /// Effective sets on that day.
    let effectiveSets: Double
    let recoveryTargetHours: Double
    /// Indirect load tops out at `almostReady`.
    let status: RecoveryStatus
    let hoursRemaining: Double
    /// Exercises that loaded the part that day, in the order they were done.
    let exercises: [String]
    /// The latest day that counted as training the part (see
    /// `LoadKind.counts`). Earlier than `lastTrainedAt` when a later day only
    /// helped; nil when the part has only ever helped.
    var lastCountedAt: Date? = nil

    var id: MusclePart { part }
    /// Still recovering from load that counts as training it.
    var isTired: Bool { kind.counts && status != .ready }
}

/// A muscle group's recovery, built from its parts. The group is judged only
/// by `mainParts` — the parts a session for it actually trains — so leftover
/// fatigue in a helper part never locks the group.
struct MuscleTrainingRecord: Hashable {
    let muscle: MuscleGroup
    let lastTrainedAt: Date
    /// Effective sets on that day.
    let effectiveSets: Double
    let recoveryTargetHours: Double
    let status: RecoveryStatus
    /// Hours left until the estimate says "ready"; 0 once ready.
    let hoursRemaining: Double
    /// Every part of the group with a recent load, most fatigued first.
    var parts: [MusclePartRecord] = []
    /// The parts a session for this group mainly works.
    var mainParts: [MusclePart] = []

    /// Main parts still recovering from real training.
    var tiredParts: [MusclePartRecord] { parts.filter { $0.isTired && mainParts.contains($0.part) } }
    /// Main parts free to train.
    var readyParts: [MusclePart] {
        let tired = Set(tiredParts.map(\.part))
        return mainParts.filter { !tired.contains($0) }
    }
    /// Recent load that doesn't hold the group back: helper-only work, or
    /// training of a part the group's sessions don't target.
    var sideNotes: [MusclePartRecord] {
        parts.filter { $0.status != .ready && !($0.isTired && mainParts.contains($0.part)) }
    }
    /// Nothing in the group was trained directly — it only helped.
    var isIndirectOnly: Bool { parts.allSatisfy { $0.kind == .indirect } }
    /// The latest day that counted as training one of the group's main parts.
    /// A later day that only helped doesn't hide it, and work on a part the
    /// group's sessions don't target (lower back on a leg day) isn't
    /// training the group.
    var lastCountedAt: Date? {
        parts.filter { mainParts.contains($0.part) }.compactMap(\.lastCountedAt).max()
    }
}
