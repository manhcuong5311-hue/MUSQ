//
//  GreetingHeader.swift
//  GymWorkout
//
//  The Train tab's title line. On today it says hello for a moment, then
//  rolls on to a line about the day: what to train when nothing's done yet,
//  praise for yesterday's session, a cheer mid-workout, congratulations once
//  today's is complete, a welcome back after a break. Pick another day on
//  the calendar and it talks about that one instead: what's planned, what
//  was trained, or what to train. The lines change from day to day so they
//  don't wear thin. Today's play once per launch, so switching tabs doesn't
//  greet you again; another day's play each time it's picked.
//

import SwiftUI

struct GreetingHeader: View {
    /// What the picked day calls for (see `Greeting`).
    var greeting: Greeting

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var text: String

    /// Days already greeted, and today's lines already played, this launch.
    private static var greetedDays: Set<Date> = []
    private static var playedKeys: Set<String> = []

    init(greeting: Greeting) {
        self.greeting = greeting
        _text = State(initialValue: Self.hasPlayed(greeting)
                      ? greeting.lines.last ?? ""
                      : Self.sequence(for: greeting).first ?? "")
    }

    private static func hasPlayed(_ greeting: Greeting) -> Bool {
        !greeting.replays && playedKeys.contains(greeting.key)
    }

    /// The hello only comes first the first time a day is greeted; new lines
    /// later the same day (the workout completed) go straight to themselves.
    private static func sequence(for greeting: Greeting) -> [String] {
        guard let hello = greeting.hello, !greetedDays.contains(greeting.day) else { return greeting.lines }
        return [hello] + greeting.lines
    }

    var body: some View {
        ZStack(alignment: .leading) {
            // Every line of the day holds the header's height, so a longer
            // one rolling in never moves the page below.
            ForEach([greeting.hello].compactMap { $0 } + greeting.lines, id: \.self) { line in
                self.line(line).hidden()
            }
            self.line(text)
                .id(text)
                .transition(reduceMotion
                    ? .opacity
                    : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                                  removal: .move(edge: .top).combined(with: .opacity)))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(greeting.lines.last ?? "")
        .accessibilityAddTraits(.isHeader)
        .task(id: greeting.key) { await play() }
    }

    /// One size on every day: a long line takes a second row. Until
    /// 2026-12-24 it shrank to stay on one, to 60% on the longest, so the
    /// tab's title had another size each day.
    private func line(_ text: String) -> some View {
        Text(text)
            .trainFont(.greeting)
            .foregroundStyle(DS.silver)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 0.55, dampingFraction: 0.85)
    }

    private func play() async {
        if Self.hasPlayed(greeting) {
            withAnimation(animation) { text = greeting.lines.last ?? text }
            return
        }
        let lines = Self.sequence(for: greeting)
        if !greeting.replays { Self.playedKeys.insert(greeting.key) }
        if greeting.hello != nil { Self.greetedDays.insert(greeting.day) }
        for (index, line) in lines.enumerated() {
            if index > 0 {
                try? await Task.sleep(for: .seconds(index == 1 ? 2.4 : 2.8))
                guard !Task.isCancelled else { return }
            }
            withAnimation(animation) { text = line }
        }
    }
}

/// The header's lines for one day.
struct Greeting: Equatable {
    /// "Good morning, Sam"; only today says hello.
    let hello: String?
    /// What follows the hello, the last one staying.
    let lines: [String]
    /// The day picked, at midnight.
    let day: Date
    /// Changes whenever the lines do, so they play again.
    let key: String
    /// Plays every time it's shown, rather than once per launch: another
    /// day, picked on purpose.
    let replays: Bool

    /// Where the lifter stands today.
    enum Moment: Equatable {
        /// Nothing logged, ever.
        case firstWorkout
        /// Today's workout is complete.
        case doneToday(sets: Int)
        /// Sets done today, not completed yet.
        case inProgress(sets: Int)
        /// Groups planned today, no sets yet.
        case planned([MuscleGroup])
        /// Trained yesterday, nothing yet today.
        case yesterday([MuscleGroup])
        /// Two or three days since the last workout.
        case rested(days: Int)
        /// Four days or more.
        case comeback(days: Int)

        var name: String {
            switch self {
            case .firstWorkout: return "first"
            case .doneToday: return "done"
            case .inProgress: return "progress"
            case .planned: return "planned"
            case .yesterday: return "yesterday"
            case .rested: return "rested"
            case .comeback: return "comeback"
            }
        }
    }

    /// - Parameters:
    ///   - selected: the day picked on the calendar.
    ///   - next: the split's day the planner suggests for it, as a title
    ///     (`ProgramAdvisor.SplitDay.dayTitle`), e.g. "Lower day".
    ///   - roomy: the header has an iPad's width, so a longer name still fits
    ///     the line.
    init(name: String?, sessions: [WorkoutSession], selected: Date, next: String?,
         roomy: Bool = false, now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: selected)
        // Lines longer than a hello only take the name when it's short, so
        // they still fit the header's one line.
        let shortName = (name?.count ?? 0) <= (roomy ? 18 : 10) ? name : nil
        // Changes daily, so the lines do; steady through the day, so a
        // redraw never swaps them.
        let ordinal = calendar.ordinality(of: .day, in: .era, for: day) ?? 0

        if day == today {
            let moment = Self.moment(sessions: sessions, today: today, calendar: calendar)
            let seed = ordinal &+ moment.name.count
            hello = Self.pick(Self.hellos(hour: calendar.component(.hour, from: now), name: name), seed)
            lines = Self.lines(for: moment, name: shortName, next: next, seed: seed)
            replays = false
        } else {
            let session = sessions.first { calendar.isDate($0.day, inSameDayAs: day) }
            let when = When(day, today: today, calendar: calendar)
            hello = nil
            lines = day < today
                ? Self.pastLines(session, when: when, seed: ordinal)
                : Self.futureLines(session, when: when, next: next, seed: ordinal)
            replays = true
        }
        self.day = day
        // Anything that changes the lines plays them again: a new day, the
        // workout moving on, another set done, a new name.
        key = "\(day.timeIntervalSinceReferenceDate)|\(hello ?? "")|\(lines.joined(separator: "|"))"
    }

    static func moment(sessions: [WorkoutSession], today: Date, calendar: Calendar) -> Moment {
        let logged = sessions.filter(\.hasCompletedSets)
        if let session = sessions.first(where: { calendar.isDate($0.day, inSameDayAs: today) }) {
            if session.completedAt != nil, session.hasCompletedSets {
                return .doneToday(sets: session.completedSetCount)
            }
            if session.hasCompletedSets { return .inProgress(sets: session.completedSetCount) }
            if !session.groups.isEmpty { return .planned(session.groups) }
        }
        guard let last = logged.filter({ $0.day < today }).max(by: { $0.day < $1.day }) else {
            return .firstWorkout
        }
        let days = calendar.days(from: last.day, to: today)
        switch days {
        case ...1: return .yesterday(trained(last))
        case 2...3: return .rested(days: days)
        default: return .comeback(days: days)
        }
    }

    // MARK: - Today

    /// Each with the name and without it, so a language can put the name
    /// where it reads naturally.
    private static func hellos(hour: Int, name: String?) -> [String] {
        switch hour {
        case 5..<12:
            return name.map {
                [String(localized: "Good morning, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Morning, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Hello, \($0)", comment: "Train greeting with the user's name")]
            } ?? [String(localized: "Good morning", comment: "Train greeting"),
                  String(localized: "Morning", comment: "Train greeting"),
                  String(localized: "Hello", comment: "Train greeting")]
        case 12..<17:
            return name.map {
                [String(localized: "Good afternoon, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Hey, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Hello, \($0)", comment: "Train greeting with the user's name")]
            } ?? [String(localized: "Good afternoon", comment: "Train greeting"),
                  String(localized: "Hey", comment: "Train greeting"),
                  String(localized: "Hello", comment: "Train greeting")]
        case 17..<22:
            return name.map {
                [String(localized: "Good evening, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Evening, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Hello, \($0)", comment: "Train greeting with the user's name")]
            } ?? [String(localized: "Good evening", comment: "Train greeting"),
                  String(localized: "Evening", comment: "Train greeting"),
                  String(localized: "Hello", comment: "Train greeting")]
        default:
            return name.map {
                [String(localized: "Hello, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Hi, \($0)", comment: "Train greeting with the user's name"),
                 String(localized: "Still up, \($0)?", comment: "Train greeting late at night, with the user's name")]
            } ?? [String(localized: "Hello", comment: "Train greeting"),
                  String(localized: "Hi", comment: "Train greeting"),
                  String(localized: "Still up?", comment: "Train greeting late at night")]
        }
    }

    /// - Parameter next: the split's day as a title ("Push day"), named in
    ///   a label slot (2026-12-15: "Next up: Push day"), so no language has
    ///   to fit it into the middle of a sentence.
    private static func lines(for moment: Moment, name: String?, next: String?, seed: Int) -> [String] {
        let ask = next.map {
            [String(localized: "Today: \($0)", comment: "Train greeting: the split's day for today, as a title: “Today: Push day”"),
             String(localized: "Ready to train: \($0)",
                    comment: "A split's day or a muscle group as a title: “Ready to train: Push day” (Train greeting), “Ready to train: Chest” (training reminder)"),
             String(localized: "Next up: \($0)", comment: "Train greeting: the split's day for today, as a title: “Next up: Push day”")]
        } ?? [String(localized: "What are we training today?"), String(localized: "What's on today?"),
              String(localized: "Pick a group to start.")]
        // The first line follows a hello that already said the name.
        func first(_ options: [String]) -> String { pick(options, seed, 1) }
        func last(_ options: [String]) -> String { pick(options, seed, 2) }
        switch moment {
        case .firstWorkout:
            return [first([String(localized: "Welcome to MUSQ."), String(localized: "Let's log your first workout."),
                           String(localized: "Every routine starts here.")]),
                    last([String(localized: "Pick a group below to start."), String(localized: "Your first set starts here."),
                          String(localized: "Tap a group to begin.")])]
        case .doneToday(let sets):
            // Usually plays without a hello (the workout is completed later
            // in the day), so it can take the name.
            let done = name.map { String(localized: "Workout done. Nice work, \($0)!", comment: "With the user's name") }
                ?? String(localized: "Workout done. Nice work!")
            let count = String(localized: "\(sets) sets today. Strong work.",
                               comment: "Train greeting: sets done today, 1 or more: 1 set today. Strong work.")
            return [first([done, String(localized: "That's a wrap for today."), count,
                           String(localized: "Another one in the books."), String(localized: "Done and dusted!")]),
                    last([String(localized: "Rest up. You earned it."), String(localized: "Recovery starts now."),
                          String(localized: "See you next session."), String(localized: "Eat well, sleep well.")])]
        case .inProgress(let sets):
            let count = String(localized: "\(sets) sets in. Keep going!",
                               comment: "Train greeting: sets done so far today, 1 or more: 1 set in. Keep going!")
            return [first([count, String(localized: "Nice pace. Keep it up."), String(localized: "You're in the zone.")]),
                    last([String(localized: "Finish strong."), String(localized: "One set at a time."),
                          String(localized: "Keep it rolling.")])]
        case .planned(let groups):
            let listed = names(groups)
            return [first([listed.map {
                               String(localized: "On the plan today: \($0)",
                                      comment: "Train greeting: one or two muscle groups planned, as titles: “On the plan today: Chest, Abs”")
                           } ?? String(localized: "On the plan today: \(groups.count) groups",
                                       comment: "Train greeting: three or more muscle groups planned: “On the plan today: 4 groups”"),
                           String(localized: "Your workout's ready."),
                           listed.map {
                               String(localized: "Today: \($0). Let's go.",
                                      comment: "Train greeting: one or two muscle groups planned, as titles: “Today: Chest, Abs. Let's go.”")
                           } ?? String(localized: "Today: \(groups.count) groups. Let's go.",
                                       comment: "Train greeting: three or more muscle groups planned: “Today: 4 groups. Let's go.”")]),
                    last([String(localized: "Ready when you are."), String(localized: "The first set's the hardest."),
                          String(localized: "Time to move.")])]
        case .yesterday(let groups):
            let named = names(groups).map {
                [String(localized: "Yesterday: \($0). Nice!",
                        comment: "Train greeting: one or two muscle groups trained yesterday, as titles: “Yesterday: Chest, Abs. Nice!”"),
                 String(localized: "Yesterday: \($0). Solid.",
                        comment: "Train greeting: one or two muscle groups trained yesterday, as titles: “Yesterday: Chest, Abs. Solid.”")]
            } ?? [String(localized: "Big session yesterday. Solid.")]
            return [first([String(localized: "Great session yesterday."), String(localized: "Strong one yesterday!")] + named),
                    last(ask)]
        case .rested(let days):
            return [first([String(localized: "\(days) days of rest. Feeling fresh?"), String(localized: "Feeling recharged?"),
                           String(localized: "Good to see you again.")]),
                    last(ask)]
        case .comeback(let days):
            return [first([String(localized: "Welcome back!"), String(localized: "It's been \(days) days. Missed you!"),
                           String(localized: "Every comeback starts with one set.")]),
                    last(next.map {
                        [String(localized: "Ease in: \($0)", comment: "Train greeting after a break: the split's day, as a title: “Ease in: Leg day”"),
                         String(localized: "Start light: \($0)", comment: "Train greeting after a break: the split's day, as a title: “Start light: Leg day”")]
                    } ?? [String(localized: "Let's start light today."), String(localized: "One workout at a time.")])]
        }
    }

    // MARK: - Another day

    /// A picked day other than today: a case for each word, so every
    /// sentence that names the day is one key (2026-12-15).
    private enum When {
        case yesterday
        case tomorrow
        /// "Wednesday" within the week, else "Wed 14 Oct": inside a
        /// sentence, and as the label that opens a line (2026-12-19:
        /// "Miércoles · Entrenado: Pecho.", "el miércoles" in a sentence).
        case date(String, title: String)

        init(_ day: Date, today: Date, calendar: Calendar) {
            let offset = calendar.days(from: today, to: day)
            switch offset {
            case -1: self = .yesterday
            case 1: self = .tomorrow
            default:
                let format: Date.FormatStyle = (-6...6).contains(offset)
                    ? .dateTime.weekday(.wide)
                    : .dateTime.weekday(.abbreviated).day().month(.abbreviated)
                self = .date(day.formatted(format), title: day.formatted(format.sentenceStart))
            }
        }

        /// "Yesterday", "Tomorrow", "Wednesday", "Wed 14 Oct": the day as a
        /// label, "Wednesday: Chest."
        var title: String {
            switch self {
            case .yesterday: return String(localized: "Yesterday")
            case .tomorrow: return String(localized: "Tomorrow", comment: "Train greeting: a day as a label, “Tomorrow: Push day.”")
            case .date(_, let title): return title
            }
        }
    }

    private static func pastLines(_ session: WorkoutSession?, when: When, seed: Int) -> [String] {
        if let session, session.hasCompletedSets {
            let groups = trained(session)
            let sets = session.completedSetCount
            let day = when.title
            // Every line names the day, as before 2026-12-15 ("Trained
            // chest yesterday."), now as a label in front.
            let lines = names(groups).map {
                [String(localized: "\(day) · Trained: \($0).",
                        comment: "Train greeting on a past day: the day as a label (Yesterday, Wednesday, Wed 14 Oct), then one or two muscle groups trained, as titles: “Yesterday · Trained: Chest.”, “Wednesday · Trained: Chest, Abs.”"),
                 String(localized: "\(day): \($0).",
                        comment: "Train greeting, a day as a label, then one or two muscle groups or a split's day, as titles: “Wednesday: Chest, Abs.”, “Tomorrow: Push day.”"),
                 String(localized: "\(day): \($0). Nice!",
                        comment: "Train greeting, a past day as a label, then one or two muscle groups trained, as titles: “Wednesday: Chest, Abs. Nice!”")]
            } ?? [String(localized: "\(day) · Trained: \(groups.count) groups.",
                         comment: "Train greeting on a past day: the day as a label (Yesterday, Wednesday, Wed 14 Oct), then three or more muscle groups trained: “Wednesday · Trained: 4 groups.”"),
                  String(localized: "\(day): \(groups.count) groups.",
                         comment: "Train greeting, a day as a label, then three or more muscle groups: “Wednesday: 4 groups.”"),
                  String(localized: "\(day): \(groups.count) groups. Nice!",
                         comment: "Train greeting, a past day as a label, then three or more muscle groups trained: “Wednesday: 4 groups. Nice!”")]
            return [pick(lines, seed, 1),
                    pick([String(localized: "\(sets) sets logged. Nice work!",
                                 comment: "Train greeting on a past day: sets logged, 1 or more: 1 set logged. Nice work!"),
                          String(localized: "Solid session."), String(localized: "Every set counts."),
                          String(localized: "That one paid off.")], seed, 2)]
        }
        if let session, !session.groups.isEmpty {
            return [pick(planned(session.groups, when: when, past: true), seed, 1),
                    pick([String(localized: "Trained it? Log your sets below."),
                          String(localized: "Did you train? Log it below.")], seed, 2)]
        }
        let empty: [String]
        switch when {
        case .date(let day, _):
            empty = [String(localized: "Nothing logged on \(day).", comment: "A weekday or a date: “Nothing logged on Wednesday.”, “Nothing logged on Mon 21 Sep.”"),
                     String(localized: "\(day) was a rest day.", comment: "A weekday or a date: “Wednesday was a rest day.”"),
                     String(localized: "A quiet day on \(day).", comment: "A weekday or a date: “A quiet day on Wednesday.”")]
        default:
            empty = [String(localized: "Nothing logged yesterday.", comment: "Train greeting on the day before today"),
                     String(localized: "Yesterday was a rest day.", comment: "Train greeting on the day before today"),
                     String(localized: "A quiet day yesterday.", comment: "Train greeting on the day before today")]
        }
        return [pick(empty, seed, 1),
                pick([String(localized: "Trained that day? Log it below."), String(localized: "Rest days count too."),
                      String(localized: "Recovery is training too.")], seed, 2)]
    }

    private static func futureLines(_ session: WorkoutSession?, when: When, next: String?, seed: Int) -> [String] {
        if let session, !session.groups.isEmpty {
            return [pick(planned(session.groups, when: when, past: false), seed, 1),
                    pick([String(localized: "Looking good."), String(localized: "Future you says thanks."),
                          String(localized: "Plan ahead, show up ready.")], seed, 2)]
        }
        let ask: [String]
        switch when {
        case .date(let day, _):
            ask = [String(localized: "What's the plan for \(day)?", comment: "A weekday or a date: “What's the plan for Wednesday?”"),
                   String(localized: "Planning \(day)?", comment: "A weekday or a date: “Planning Wednesday?”"),
                   String(localized: "Looking ahead to \(day)?", comment: "A weekday or a date: “Looking ahead to Wednesday?”")]
        default:
            ask = [String(localized: "What's the plan for tomorrow?", comment: "Train greeting on the day after today"),
                   String(localized: "Planning tomorrow?", comment: "Train greeting on the day after today"),
                   String(localized: "Looking ahead to tomorrow?", comment: "Train greeting on the day after today")]
        }
        let day = when.title
        return [pick(ask, seed, 1),
                pick(next.map {
                    [String(localized: "Suggested: \($0)", comment: "Train greeting on a coming day: the split's day, as a title: “Suggested: Push day”"),
                     String(localized: "\(day): \($0).",
                            comment: "Train greeting, a day as a label, then one or two muscle groups or a split's day, as titles: “Wednesday: Chest, Abs.”, “Tomorrow: Push day.”"),
                     String(localized: "Best fit: \($0)", comment: "Train greeting on a coming day: the split's day, as a title: “Best fit: Push day”")]
                } ?? [String(localized: "What will you train?"), String(localized: "Pick a group to plan it.")], seed, 2)]
    }

    /// A day's planned groups, the lines to pick from. Each names the day,
    /// as before 2026-12-15 ("Chest & abs planned for Wednesday."), now as
    /// a label in front. A past day with nothing logged always says the
    /// groups were planned ("Wednesday's plan: chest."); a day to come may
    /// also just name them ("Wednesday: Chest.").
    private static func planned(_ groups: [MuscleGroup], when: When, past: Bool) -> [String] {
        let day = when.title
        let listed = names(groups)
        let plan = listed.map {
            String(localized: "\(day) · Planned: \($0).",
                   comment: "Train greeting on another day: the day as a label (Yesterday, Tomorrow, Wednesday, Wed 14 Oct), then one or two muscle groups planned for it, as titles: “Tomorrow · Planned: Chest.”, “Wednesday · Planned: Chest, Abs.”")
        } ?? String(localized: "\(day) · Planned: \(groups.count) groups.",
                    comment: "Train greeting on another day: the day as a label (Yesterday, Tomorrow, Wednesday, Wed 14 Oct), then three or more muscle groups planned for it: “Wednesday · Planned: 4 groups.”")
        if past { return [plan] }
        return [plan,
                listed.map {
                    String(localized: "\(day): \($0).",
                           comment: "Train greeting, a day as a label, then one or two muscle groups or a split's day, as titles: “Wednesday: Chest, Abs.”, “Tomorrow: Push day.”")
                } ?? String(localized: "\(day): \(groups.count) groups.",
                            comment: "Train greeting, a day as a label, then three or more muscle groups: “Wednesday: 4 groups.”")]
    }

    // MARK: - Words

    /// The groups a day actually trained, in plan order: planned groups
    /// with no sets done don't get the praise.
    private static func trained(_ session: WorkoutSession) -> [MuscleGroup] {
        var seen: [MuscleGroup] = []
        for exercise in session.exercises where !exercise.completedSets.isEmpty && !seen.contains(exercise.group) {
            seen.append(exercise.group)
        }
        return seen
    }

    /// "Chest", "Abs & Core", "Chest, Abs": one or two groups as titles,
    /// for a label slot (2026-12-15). In a pair Abs & Core is just "Abs",
    /// as it was "abs" before, so two groups don't read as three. Nil for
    /// three or more, which a line counts instead ("Wednesday · Trained:
    /// 4 groups."), so it still fits the header.
    private static func names(_ groups: [MuscleGroup]) -> String? {
        switch groups.count {
        case 1: return groups[0].title
        case 2:
            return L10n.labelList(groups.map {
                $0 == .abs
                    ? String(localized: "muscleGroup.abs.pair", defaultValue: "Abs",
                             comment: "Muscle group Abs & Core, short, named as a title next to one other group so the pair doesn't read as three groups: “Chest, Abs” (Train greeting: “Wednesday · Trained: Chest, Abs.”)")
                    : $0.title
            })
        default: return nil
        }
    }

    /// One of `options` for the day's seed. Each line of a sequence passes
    /// its own `slot`, so lines don't move in step and repeat each other.
    private static func pick(_ options: [String], _ seed: Int, _ slot: Int = 0) -> String {
        var mixed = UInt64(truncatingIfNeeded: seed &* 3 &+ slot) &* 0x9E37_79B9_7F4A_7C15
        mixed ^= mixed >> 29
        return options[Int(mixed % UInt64(options.count))]
    }
}
