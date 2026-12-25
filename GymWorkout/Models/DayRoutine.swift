//
//  DayRoutine.swift
//  GymWorkout
//
//  What Today asks for, in the member's own order (2026-12-24, the owner:
//  an action list, "thêm bớt chỉnh trước sau là được"): up to three all-day
//  numbers at the top, then the day's actions one after another, with the
//  member's own among them ("Read for 10 minutes").
//
//  An edit counts from its own day on. Each item keeps the days it was on
//  (`Span`), so the days already lived keep the result they had, and a
//  streak never drops because the list was changed.
//
//  Saved with the daily log (`DailyStore`). Items are kept by string ids and
//  read one by one: an id from a newer build stays in its place unread, one
//  that can't be read takes no other with it, and nothing in here can make
//  the whole log fail to load. What the member names an action stays on
//  this phone: never in a chat, a post, an ad or a report.
//

import Foundation

/// An all-day number at the top of Today.
enum DayRing: String, CaseIterable, Identifiable, Hashable {
    case food, water, steps

    var id: String { "ring.\(rawValue)" }

    init?(id: String) {
        guard id.hasPrefix("ring.") else { return nil }
        self.init(rawValue: String(id.dropFirst(5)))
    }
}

/// One action on Today's line.
enum DayTask: Hashable, Identifiable {
    case sleep, weighIn, workout, stretch
    case meal(MealSlot)
    /// One of the member's own (`DayRoutine.own`).
    case own(UUID)

    var id: String {
        switch self {
        case .sleep: return "sleep"
        case .weighIn: return "weighIn"
        case .workout: return "workout"
        case .stretch: return "stretch"
        case .meal(let slot): return "meal.\(slot.rawValue)"
        case .own(let id): return "own.\(id.uuidString)"
        }
    }

    init?(id: String) {
        switch id {
        case "sleep": self = .sleep
        case "weighIn": self = .weighIn
        case "workout": self = .workout
        case "stretch": self = .stretch
        default:
            if id.hasPrefix("meal."), let slot = MealSlot(rawValue: String(id.dropFirst(5))) {
                self = .meal(slot)
            } else if id.hasPrefix("own."), let own = UUID(uuidString: String(id.dropFirst(4))) {
                self = .own(own)
            } else {
                return nil
            }
        }
    }

    /// Ticked by hand: nothing else in the app knows it was done.
    var isTicked: Bool {
        switch self {
        case .stretch, .own: return true
        default: return false
        }
    }
}

/// An action the member made up: a name and a symbol, ticked once a day.
struct OwnTask: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var symbol: String

    static let nameLimit = 40
    static let maxCount = 12
    /// SF Symbols, the first one picked for a new action; none that already
    /// stands for one of the app's own.
    static let symbols = ["star.fill", "book.fill", "heart.fill", "leaf.fill", "cup.and.saucer.fill",
                          "timer", "figure.mind.and.body", "pencil", "music.note", "house.fill"]
}

struct DayRoutine: Equatable {
    /// Days an item was on: from `from` (nil: since the start) up to the day
    /// before `to` (nil: still on), as day keys ("2026-12-24").
    struct Span: Codable, Equatable {
        var from: String?
        var to: String?

        func holds(_ day: String) -> Bool {
            if let from, day < from { return false }
            if let to, day >= to { return false }
            return true
        }
    }

    static let defaultRings: [DayRing] = [.food, .water, .steps]
    static let defaultLine: [DayTask] = [.sleep, .weighIn, .meal(.breakfast), .meal(.lunch), .workout, .meal(.dinner)]
    /// Where the app's own actions belong when one is put back.
    private static let usualOrder: [DayTask] = [.sleep, .weighIn, .meal(.breakfast), .meal(.lunch), .meal(.snack),
                                                .workout, .stretch, .meal(.dinner)]

    /// Item ids, in order; ones this build doesn't know are kept.
    private var ringIDs = DayRoutine.defaultRings.map(\.id)
    private var lineIDs = DayRoutine.defaultLine.map(\.id)
    /// The member's own actions, on the line or put aside.
    private(set) var own: [OwnTask] = []
    /// Only for items ever added or taken off.
    private var spans: [String: [Span]] = [:]

    init() {}

    // MARK: Reading

    var rings: [DayRing] { ringIDs.compactMap(DayRing.init(id:)) }

    var line: [DayTask] {
        lineIDs.compactMap(DayTask.init(id:)).filter { task in
            guard case .own(let id) = task else { return true }
            return own.contains { $0.id == id }
        }
    }

    /// The numbers taken off the top.
    var ringsAside: [DayRing] { DayRing.allCases.filter { !ringIDs.contains($0.id) } }

    /// The app's and the member's actions not on the line.
    var tasksAside: [DayTask] {
        (Self.usualOrder + own.map { DayTask.own($0.id) }).filter { !lineIDs.contains($0.id) }
    }

    /// As a new member has it, the own actions put aside.
    var isStandard: Bool { rings == Self.defaultRings && line == Self.defaultLine }

    func ownTask(_ id: UUID) -> OwnTask? { own.first { $0.id == id } }

    /// Whether the day asked for it: today's list for today, the list of
    /// that day for one gone by.
    func asked(for ring: DayRing, on day: String) -> Bool { asked(ring.id, in: ringIDs, on: day) }

    func asked(for task: DayTask, on day: String) -> Bool { asked(task.id, in: lineIDs, on: day) }

    /// Put on the list that very day: it counts then only once done, so
    /// adding one in the evening never undoes a whole day.
    func began(_ ring: DayRing, on day: String) -> Bool { began(ring.id, on: day) }

    func began(_ task: DayTask, on day: String) -> Bool { began(task.id, on: day) }

    /// The member's own actions a day asked for, in the list's order.
    func ownTasks(on day: String) -> [OwnTask] {
        guard !own.isEmpty else { return [] }
        let order = Dictionary(lineIDs.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        return own.filter { asked(for: .own($0.id), on: day) }
            .sorted { (order[DayTask.own($0.id).id] ?? .max) < (order[DayTask.own($1.id).id] ?? .max) }
    }

    /// An item without days of its own has been where it is from the start.
    private func asked(_ id: String, in list: [String], on day: String) -> Bool {
        guard let spans = spans[id] else { return list.contains(id) }
        return spans.contains { $0.holds(day) }
    }

    private func began(_ id: String, on day: String) -> Bool {
        spans[id]?.contains { $0.from == day } == true
    }

    // MARK: Editing

    mutating func add(_ ring: DayRing, on day: String) {
        guard !ringIDs.contains(ring.id) else { return }
        let before = Self.defaultRings.prefix { $0 != ring }.map(\.id)
        ringIDs.insert(ring.id, at: Self.place(after: before, in: ringIDs))
        begin(ring.id, on: day)
    }

    mutating func remove(_ ring: DayRing, on day: String) {
        guard ringIDs.contains(ring.id) else { return }
        ringIDs.removeAll { $0 == ring.id }
        end(ring.id, on: day)
    }

    /// One of the app's actions goes back where it belongs in a day; the
    /// member's own go to the end.
    mutating func add(_ task: DayTask, on day: String) {
        guard !lineIDs.contains(task.id) else { return }
        if Self.usualOrder.contains(task) {
            let before = Self.usualOrder.prefix { $0 != task }.map(\.id)
            lineIDs.insert(task.id, at: Self.place(after: before, in: lineIDs))
        } else {
            lineIDs.append(task.id)
        }
        begin(task.id, on: day)
    }

    mutating func remove(_ task: DayTask, on day: String) {
        guard lineIDs.contains(task.id) else { return }
        lineIDs.removeAll { $0 == task.id }
        end(task.id, on: day)
    }

    /// The order the member dragged them into; ids this build doesn't know
    /// follow.
    mutating func reorder(_ rings: [DayRing]) {
        let ids = rings.map(\.id)
        guard Set(ids) == Set(self.rings.map(\.id)) else { return }
        ringIDs = ids + ringIDs.filter { !ids.contains($0) }
    }

    mutating func reorder(_ line: [DayTask]) {
        let ids = line.map(\.id)
        guard Set(ids) == Set(self.line.map(\.id)) else { return }
        lineIDs = ids + lineIDs.filter { !ids.contains($0) }
    }

    var canAddOwn: Bool { own.count < OwnTask.maxCount }

    /// A new action of the member's, at the end of the line.
    mutating func add(_ task: OwnTask, on day: String) {
        let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canAddOwn, !name.isEmpty else { return }
        var task = task
        task.name = String(name.prefix(OwnTask.nameLimit))
        own.append(task)
        add(.own(task.id), on: day)
    }

    /// A new name or symbol; its days and ticks stay.
    mutating func update(_ task: OwnTask) {
        let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let index = own.firstIndex(where: { $0.id == task.id }) else { return }
        own[index].name = String(name.prefix(OwnTask.nameLimit))
        own[index].symbol = task.symbol
    }

    /// Gone for good. The days already lived keep their result (`Journey`).
    mutating func delete(_ id: UUID) {
        let key = DayTask.own(id).id
        own.removeAll { $0.id == id }
        lineIDs.removeAll { $0 == key }
        spans[key] = nil
    }

    /// The list a new member has, from `day` on. The member's own actions
    /// are put aside, not deleted.
    mutating func reset(on day: String) {
        for ring in ringsAside { add(ring, on: day) }
        for task in line where !Self.defaultLine.contains(task) { remove(task, on: day) }
        for task in Self.defaultLine { add(task, on: day) }
        reorder(Self.defaultRings)
        reorder(Self.defaultLine)
    }

    /// Right after the last of `ids` in the list; first when none is there.
    private static func place(after ids: [String], in list: [String]) -> Int {
        list.lastIndex(where: ids.contains).map { $0 + 1 } ?? 0
    }

    /// Off and on again the same day leaves no gap.
    private mutating func begin(_ id: String, on day: String) {
        var days = spans[id] ?? []
        if let last = days.last, last.to == nil {
            return
        } else if days.last?.to == day {
            days[days.count - 1].to = nil
        } else {
            days.append(Span(from: day))
        }
        spans[id] = days
    }

    /// Off from `day` on; an item added that very day never counted.
    private mutating func end(_ id: String, on day: String) {
        var days = spans[id] ?? [Span()]
        guard let last = days.last, last.to == nil else { return }
        if let from = last.from, from >= day {
            days.removeLast()
        } else {
            days[days.count - 1].to = day
        }
        spans[id] = days
    }
}

// MARK: - Saving

extension DayRoutine: Codable {
    private enum Key: String, CodingKey { case rings, line, own, spans }

    /// Reads what it can: anything missing or unreadable is as a new
    /// member has it, and never an error (the whole log is in one file).
    init(from decoder: Decoder) throws {
        self.init()
        guard let box = try? decoder.container(keyedBy: Key.self) else { return }
        if let rings = try? box.decode([String].self, forKey: .rings) { ringIDs = Self.unique(rings) }
        if let line = try? box.decode([String].self, forKey: .line) { lineIDs = Self.unique(line) }
        if let own = try? box.decode([Readable<OwnTask>].self, forKey: .own) {
            var seen = Set<UUID>()
            self.own = own.compactMap(\.value).filter { !$0.name.isEmpty && seen.insert($0.id).inserted }
        }
        if let spans = try? box.decode([String: Readable<[Span]>].self, forKey: .spans) {
            self.spans = spans.compactMapValues(\.value)
        }
    }

    /// One item, or nothing where it can't be read.
    private struct Readable<Value: Decodable>: Decodable {
        let value: Value?

        init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: Key.self)
        try box.encode(ringIDs, forKey: .rings)
        try box.encode(lineIDs, forKey: .line)
        try box.encode(own, forKey: .own)
        try box.encode(spans, forKey: .spans)
    }

    private static func unique(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }
    }
}
