//
//  Foundations.swift
//  GymWorkout
//
//  The Foundations course (2026-12-15, the owner's "Nền tảng"): fifteen
//  x-ray lessons made in Blender — an opening, the ten base moves that each
//  end in a real lift, the two directions of pushing and of pulling, and two
//  training tips. The thirteen lessons are free for everyone; the two tips
//  need Premium or Pro, and a free account sees them locked, with a preview
//  (owner, 2026-12-15: "Pro và premium mới có mẹo, còn cái giải thích
//  thường là free").
//
//  Data: `FoundationsCourse.json` (the course and its English text) and one
//  `Foundations_<id>.json` per lesson (what the camera and each material do,
//  frame by frame), both written by the course's tools/khoa_cho_app.py; the
//  models are `Foundations_<id>.usdc`, each a small layer over the shared
//  `FoundationsBody.usdc`. The text goes through the "Foundations" strings
//  table, keyed by the English (`Foundations.text`).
//

import Foundation
import Observation

enum Foundations {
    struct Course: Decodable {
        struct Section: Decodable {
            /// English, e.g. `PUSH`.
            let title: String
            let lessons: [String]
        }
        let fps: Double
        let sections: [Section]
        let lessons: [Lesson]
    }

    struct Lesson: Decodable, Identifiable, Hashable {
        enum Kind: String, Decodable { case intro, basic, tip, direction }

        let id: String
        let kind: Kind
        let title: String
        /// The real lift it is shown with, e.g. `Push-up` under Push forward.
        let subtitle: String?
        /// The last frame; the first is 1.
        let frames: Int
        let seconds: Double
        /// A tip's one practical line (the bench's height, the stick's length).
        let note: String?
        /// Library exercises built on this move, and those that use it too.
        let lifts: [String]
        let alsoLifts: [String]
        let parts: [Part]
        /// A base move's tips (Squat has two), and a tip's base move.
        let tips: [String]?
        let tipFor: String?
        /// A tip's question on its offer (`Can't squat deep yet?`) and its
        /// one-line promise (`Touch the bench, then stand up`).
        let hook: String?
        let tagline: String?
        /// A tip's five seconds shown before it is bought: first, last frame.
        let preview: [Int]?

        var isTip: Bool { kind == .tip }
        var lastFrame: Double { Double(frames) }
        static func == (a: Lesson, b: Lesson) -> Bool { a.id == b.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    struct Part: Decodable, Hashable {
        /// Right and wrong are the dots' green and amber; the real lift is
        /// white, as are the opening's and the two directions' parts.
        enum Kind: String, Decodable { case right, wrong, real, intro, direction }

        let start: Int
        let end: Int
        let type: Kind
        /// Short, e.g. `Knees`; shown over the opening's parts.
        let label: String
        let line: String
        let sub: String?
        /// The real lift's library name(s).
        let lifts: [String]?

        var frames: ClosedRange<Double> { Double(start)...Double(end) }
    }

    static let course: Course = {
        guard let url = Bundle.main.url(forResource: "FoundationsCourse", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let course = try? JSONDecoder().decode(Course.self, from: data) else {
            assertionFailure("FoundationsCourse.json missing or unreadable")
            return Course(fps: 24, sections: [], lessons: [])
        }
        return course
    }()

    static var lessons: [Lesson] { course.lessons }

    static func lesson(_ id: String) -> Lesson? { lessons.first { $0.id == id } }

    /// The thirteen that count for the badge: everything but the tips.
    static var freeLessons: [Lesson] { lessons.filter { !$0.isTip } }

    /// `Foundations` table text: the current language's version of an
    /// English string from the course or its screens.
    static func text(_ english: String) -> String {
        guard !english.isEmpty else { return english }
        return Bundle.main.localizedString(forKey: english, value: english, table: "Foundations")
    }

    /// 1-based among the free lessons, for `LESSON 2 · 7 PARTS`.
    static func number(of lesson: Lesson) -> Int? {
        freeLessons.firstIndex(of: lesson).map { $0 + 1 }
    }

    /// `0:42`.
    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Whole minutes, at least one.
    static func minutes(_ seconds: Double) -> Int { max(1, Int((seconds / 60).rounded())) }

    // MARK: Exercises

    private static let byName: [String: Exercise] = {
        var map: [String: Exercise] = [:]
        for e in SampleData.exercises where map[e.name] == nil { map[e.name] = e }
        return map
    }()

    static func exercise(named name: String) -> Exercise? { byName[name] }

    /// The base move an exercise is built on: the lesson listing it among
    /// its own lifts, else one it uses as well.
    static func lesson(forExercise name: String) -> Lesson? {
        baseMove[name]
    }

    private static let baseMove: [String: Lesson] = {
        var map: [String: Lesson] = [:]
        for lesson in lessons where lesson.kind == .basic {
            for name in lesson.lifts where map[name] == nil { map[name] = lesson }
        }
        for lesson in lessons where lesson.kind == .basic {
            for name in lesson.alsoLifts where map[name] == nil { map[name] = lesson }
        }
        return map.filter { byName[$0.key] != nil }
    }()

    /// How many library exercises use a lesson's move.
    static func liftCount(_ lesson: Lesson) -> Int {
        Set(lesson.lifts + lesson.alsoLifts).filter { byName[$0] != nil }.count
    }

    /// Library exercises built from the ten moves (`Ten moves behind 270
    /// exercises.`).
    static var coveredCount: Int { baseMove.count }

    /// The base moves a library muscle group is built on, in course order
    /// (owner 2026-12-15: legs squat, hinge and lunge; chest the forward
    /// push; back both pulls). The rest follow the lifts: most shoulder
    /// lifts press overhead, core braces, turns and carries. Arms has none:
    /// curls and extensions are single-joint moves the course doesn't teach.
    static func lessons(for group: MuscleGroupName) -> [Lesson] {
        let ids: [String]
        switch group {
        case .chest: ids = ["day_ngang"]
        case .back: ids = ["keo_ngang", "keo_doc"]
        case .shoulders: ids = ["day_doc"]
        case .legs: ids = ["squat", "hip_hinge", "lunge"]
        case .core: ids = ["gong_bung", "xoay_than", "mang_vac"]
        case .arms, .all: ids = []
        }
        return ids.compactMap { lesson($0) }
    }

    /// How many of a group's exercises are built on a lesson's move.
    static func liftCount(_ lesson: Lesson, in group: MuscleGroupName) -> Int {
        baseMove.filter { $0.value.id == lesson.id && byName[$0.key]?.category == group }.count
    }

    // MARK: Tips outside the course

    /// Tips that belong to no base move and are not on the course's path
    /// (2026-12-18: the owner put "Don't shrug" outside the Foundations
    /// lessons, as a tip for the shoulder lifts, in their Setup). The JSON
    /// lists them after the course with `tipFor` null and in no section, so
    /// the course page, `next`, the counts and the badge never see them:
    /// those walk `course.sections` or `freeLessons`, which leaves every tip
    /// out. Only the unlock sheet's list of tips (all tips) shows them too.
    static let looseTips: [Lesson] = lessons.filter { $0.isTip && $0.tipFor == nil }

    /// The loose tips that list an exercise (or the stance's own coaching
    /// name, e.g. "Chest-Supported Lateral Raise (Feet on Floor)", so one
    /// stance could get a tip without the other), for its Setup.
    static func tips(forExercise name: String, stance: String? = nil) -> [Lesson] {
        looseTips.filter { tip in
            tip.lifts.contains(name) || (stance.map { tip.lifts.contains($0) } ?? false)
        }
    }

    /// The loose tips with lifts in a muscle group, for its row of tiles in
    /// the library, after its base moves.
    static func tips(for group: MuscleGroupName) -> [Lesson] {
        looseTips.filter { tipLiftCount($0, in: group) > 0 }
    }

    /// How many of a group's library exercises a loose tip lists.
    static func tipLiftCount(_ tip: Lesson, in group: MuscleGroupName) -> Int {
        Set(tip.lifts).filter { byName[$0]?.category == group }.count
    }
}

/// An exercise's border in the library, from the base move it is built on.
enum FoundationsMark {
    /// That lesson isn't watched yet: soft red.
    case toLearn
    /// Watched in the last `FoundationsProgress.freshDays` days: soft green.
    case justLearned
}

/// Which lessons this phone has watched to the end, and when. Kept on the device.
@Observable
final class FoundationsProgress {
    static let shared = FoundationsProgress()

    private static let key = "foundations.done"
    private static let datesKey = "foundations.doneAt"
    /// How long an exercise stays green once its base move is learned, before
    /// it goes back to no border (owner, 2026-12-15: "mấy ngày").
    static let freshDays = 3.0
    private(set) var done: Set<String>
    /// When each lesson was first watched to the end; none for those watched
    /// before 2026-12-15, which count as learned long ago.
    private(set) var doneAt: [String: Date]

    private init() {
        done = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
        let stamps = UserDefaults.standard.dictionary(forKey: Self.datesKey) as? [String: Double] ?? [:]
        doneAt = stamps.mapValues { Date(timeIntervalSince1970: $0) }
    }

    func markDone(_ id: String) {
        guard !done.contains(id) else { return }
        done.insert(id)
        doneAt[id] = .now
        UserDefaults.standard.set(done.sorted(), forKey: Self.key)
        UserDefaults.standard.set(doneAt.mapValues(\.timeIntervalSince1970), forKey: Self.datesKey)
    }

    func isDone(_ lesson: Foundations.Lesson) -> Bool { done.contains(lesson.id) }

    /// The library's border on an exercise (owner, 2026-12-15): soft red
    /// until its base move's lesson is watched, soft green for `freshDays`
    /// after, then none. Nil too for an exercise no lesson lists.
    func mark(forExercise name: String, now: Date = .now) -> FoundationsMark? {
        guard let lesson = Foundations.lesson(forExercise: name) else { return nil }
        guard done.contains(lesson.id) else { return .toLearn }
        guard let at = doneAt[lesson.id], now.timeIntervalSince(at) < Self.freshDays * 86_400 else { return nil }
        return .justLearned
    }

    var freeDone: Int { Foundations.freeLessons.filter { done.contains($0.id) }.count }
    var freeTotal: Int { Foundations.freeLessons.count }
    /// `Solid Foundations`: the thirteen free lessons, tips not counted.
    var badgeEarned: Bool { freeTotal > 0 && freeDone == freeTotal }
    var started: Bool { freeDone > 0 }

    /// The first free lesson not watched yet, in course order.
    var next: Foundations.Lesson? { Foundations.freeLessons.first { !done.contains($0.id) } }

    /// What the free lessons left would take.
    var secondsLeft: Double {
        Foundations.freeLessons.filter { !done.contains($0.id) }.reduce(0) { $0 + $1.seconds }
    }
}
