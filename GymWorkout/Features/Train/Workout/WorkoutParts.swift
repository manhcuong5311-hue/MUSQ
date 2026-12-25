//
//  WorkoutParts.swift
//  GymWorkout
//
//  What the workout player's screens are made of (2026-12-24): its letters
//  and colours, the circles of the sets, the numbers with their big − and +,
//  the clock of a rest, the number keys, and the one black button.
//

import SwiftUI

// MARK: - Look

enum WorkoutTone {
    /// The panel under the lifter, its tiles and their keys.
    static let panel = Color(light: 0xFAFAFB, dark: 0x15181C)
    static let tile = Color(light: 0xECEDEF, dark: 0x22262B)
    static let key = Color(light: 0xFFFFFF, dark: 0x363B42)
    /// The plain screen's rows and theirs.
    static let row = Color(light: 0xFFFFFF, dark: 0x1B1E22)
    static let rowKey = Color(light: 0xEFF0F2, dark: 0x2C3137)
}

extension View {
    /// The player's letters. They start large, so they grow less with the
    /// reader's text size than a page's: words by a third, numbers a little.
    func workoutFont(_ size: CGFloat, _ weight: Font.Weight = .regular, digits: Bool = false) -> some View {
        modifier(WorkoutFont(size: size, weight: weight, digits: digits))
    }
}

private struct WorkoutFont: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    let digits: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        let scaled = size * min(typeSize.goalScale, size < 24 ? 1.3 : 1.1)
        let font = Font.system(size: scaled, weight: weight)
        content
            .font(digits ? font.monospacedDigit() : font)
            .tracking(size >= 24 ? -0.025 * scaled : size >= 17 ? -0.01 * scaled : 0)
    }
}

/// A press gives a little; the numbers' keys and the circles.
struct WorkoutPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.62 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - The black button

/// The one thing to do now, always at the same place and as wide as the hand.
struct WorkoutGoButton: View {
    let title: String
    var symbol: String?
    var height: CGFloat = 80
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                if let symbol {
                    Image(systemName: symbol)
                        .workoutFont(23, .bold)
                        .accessibilityHidden(true)
                }
                Text(verbatim: title)
                    .workoutFont(25, .semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
            .foregroundStyle(DS.ink)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Capsule().fill(DS.silver))
            .opacity(isEnabled ? 1 : 0.32)
            .animation(.easeOut(duration: 0.3), value: isEnabled)
            .contentShape(Capsule())
            .dsHover(.highlight)
        }
        .buttonStyle(WorkoutPress())
    }
}

/// A round button of the header.
struct WorkoutRoundLabel: View {
    let symbol: String
    var size: CGFloat = 46
    let tint: Color
    let plate: Color
    var isRaised = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.37, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(Circle().fill(plate)
                .shadow(color: .black.opacity(isRaised ? 0.08 : 0), radius: 8, y: 3))
            .contentShape(Circle())
            .dsHover(.highlight)
    }
}

/// The exercises of the workout, a bar each: orange as its sets are done,
/// green once they all are. One ended early keeps the part that was done.
struct WorkoutBars: View {
    let exercises: [WorkoutExercise]
    let track: Color

    var body: some View {
        HStack(spacing: exercises.count > 10 ? 3 : 6) {
            ForEach(exercises) { exercise in
                let share = Double(exercise.completedSets.count) / Double(max(exercise.sets.count, 1))
                GeometryReader { box in
                    ZStack(alignment: .leading) {
                        Capsule().fill(track)
                        if share > 0 {
                            Capsule()
                                .fill(share >= 1 ? ProgressTone.reached : ProgressTone.missed)
                                .frame(width: max(6, box.size.width * share))
                        }
                    }
                }
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

// MARK: - The sets

/// The exercise's sets: done, the one on screen, still to do, and one more.
/// A tap on a circle goes to that set.
struct WorkoutSetCircles: View {
    let exercise: WorkoutExercise
    /// The set the screen is on.
    let targetID: UUID?
    let records: Set<UUID>
    var size: CGFloat = 42
    var spacing: CGFloat = 8
    /// What each done set was, under its circle.
    var unit: WeightUnit?
    var pick: (UUID) -> Void
    var add: () -> Void
    var finish: (UUID) -> Void
    var untick: (UUID) -> Void
    var delete: (UUID) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// More than fit: the row scrolls, and goes on under its edges.
    @State private var overflows = false

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                        circle(set, number: index + 1).id(set.id)
                    }
                    addButton
                }
                // The ring round a set opened again reaches past the row.
                .padding(5)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            // The mask cuts the sides; under the circles stand their results.
            .scrollClipDisabled()
            .onScrollGeometryChange(for: Bool.self) { $0.contentSize.width > $0.containerSize.width + 1 } action: { overflows = $1 }
            .mask {
                if overflows {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 5)
                        Rectangle()
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 24)
                    }
                    .padding(.vertical, -60)
                } else {
                    Rectangle().padding(-60)
                }
            }
            .padding(-5)
            .onChange(of: overflows ? targetID : nil, initial: true) { _, id in
                guard let id else { return }
                withAnimation(.easeOut(duration: 0.25)) { reader.scrollTo(id, anchor: .center) }
            }
        }
    }

    private func circle(_ set: WorkoutSet, number: Int) -> some View {
        let isTarget = set.id == targetID
        return Button { pick(set.id) } label: {
            ZStack {
                if set.isCompleted {
                    Circle().fill(LinearGradient(colors: [ProgressTone.reachedTop, ProgressTone.reached], startPoint: .top, endPoint: .bottom))
                    Image(systemName: records.contains(set.id) ? "trophy.fill" : "checkmark")
                        .font(.system(size: size * (records.contains(set.id) ? 0.38 : 0.42), weight: .bold))
                        .foregroundStyle(.white)
                        // VoiceOver calls a check mark "selected".
                        .accessibilityHidden(true)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                } else if isTarget {
                    Circle().fill(DS.silver)
                    Text(verbatim: number.formatted())
                        .font(.system(size: size * 0.46, weight: .bold))
                        .foregroundStyle(DS.ink)
                } else {
                    Circle().fill(WorkoutTone.key)
                    Circle().strokeBorder(ProgressTone.idle, lineWidth: 1.5)
                    Text(verbatim: number.formatted())
                        .font(.system(size: size * 0.46, weight: .semibold))
                        .foregroundStyle(ProgressTone.text2)
                }
            }
            .frame(width: size, height: size)
            .overlay {
                // A done set opened again.
                if isTarget, set.isCompleted {
                    Circle().strokeBorder(DS.silver, lineWidth: 2.5).padding(-5)
                }
            }
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.35), value: set.isCompleted)
            .overlay(alignment: .bottom) { result(of: set) }
            // Taller than it looks: 44 points under the thumb.
            .contentShape(Rectangle().inset(by: -max(spacing / 2, (44 - size) / 2)))
            .dsHover(.highlight)
        }
        .buttonStyle(WorkoutPress())
        .contextMenu {
            if set.isCompleted {
                Button(WorkoutWords.untick, systemImage: "arrow.uturn.backward") { untick(set.id) }
            } else {
                Button(String(localized: "Done Set", comment: "Button: marks the next set done"), systemImage: "checkmark") { finish(set.id) }
            }
            if exercise.sets.count > 1 {
                Button("Delete Set", systemImage: "trash", role: .destructive) { delete(set.id) }
            }
        }
        .accessibilityLabel(String(localized: "Set \(number)", comment: "One set of an exercise, by its number"))
        .accessibilityValue(spoken(set))
        .accessibilityAddTraits(isTarget ? .isSelected : [])
    }

    private func spoken(_ set: WorkoutSet) -> String {
        let state = set.isCompleted
            ? String(localized: "set.done", defaultValue: "Done", comment: "VoiceOver value: the set is marked done")
            : String(localized: "Not done")
        guard set.isCompleted, let unit else { return state }
        return "\(state), \(SetText.short(set, measure: exercise.setMeasure, unit: unit))"
    }

    @ViewBuilder
    private func result(of set: WorkoutSet) -> some View {
        if set.isCompleted, let unit {
            Text(verbatim: short(set, unit: unit))
                .workoutFont(15, .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: size + max(spacing - 4, 2))
                .fixedSize(horizontal: true, vertical: true)
                .offset(y: 26)
                .accessibilityHidden(true)
        }
    }

    /// "30 × 9", "12", "0:45": no unit, there is one under the numbers.
    private func short(_ set: WorkoutSet, unit: WeightUnit) -> String {
        if exercise.isTimed { return SetLogging.clock(set.reps) }
        guard let weight = set.weight, weight > 0 else { return set.reps.formatted() }
        return "\(unit.number(weight)) × \(set.reps.formatted())"
    }

    private var addButton: some View {
        Button(action: add) {
            ZStack {
                Circle().strokeBorder(DS.silver.opacity(0.24), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                Image(systemName: "plus")
                    .font(.system(size: size * 0.36, weight: .semibold))
                    .foregroundStyle(ProgressTone.text2)
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle().inset(by: -max(spacing / 2, (44 - size) / 2)))
            .dsHover(.highlight)
        }
        .buttonStyle(WorkoutPress())
        .accessibilityLabel("Add Set")
    }
}

// MARK: - A number

/// What a number on screen is, what it reads as, and what its keys do.
struct WorkoutNumber {
    let value: String
    let unit: String
    /// "Set 2 weight in kilograms".
    let label: String
    /// Said by VoiceOver.
    let spoken: String
    var canGoDown = true
    /// "Try +2.5 kg": the step due since last time.
    var up: String?
    let step: (Int) -> Void
    /// Opens the number keys.
    let type: () -> Void
}

extension View {
    /// − and + for VoiceOver's swipe, the keys for its double tap.
    fileprivate func spoken(_ number: WorkoutNumber, hint: String? = nil) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(number.label)
            .accessibilityValue(hint.map { "\(number.spoken), \($0)" } ?? number.spoken)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(String(localized: "Opens the number keys", comment: "VoiceOver hint: a set's weight or reps in the workout player"))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: number.step(1)
                case .decrement: if number.canGoDown { number.step(-1) }
                @unknown default: break
                }
            }
            .accessibilityAction { number.type() }
    }
}

/// − or +, repeating while it's held.
private struct StepKey: View {
    let symbol: String
    let fill: Color
    /// Round when nil, else as wide as it can be.
    var size: CGFloat?
    var height: CGFloat = 60
    var isEnabled = true
    let action: () -> Void

    @State private var presses = 0

    var body: some View {
        Button {
            presses += 1
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size.map { $0 * 0.34 } ?? 23, weight: .semibold))
                .foregroundStyle(DS.silver)
                .frame(maxWidth: size ?? .infinity)
                .frame(height: size ?? height)
                .background(Capsule().fill(fill))
                .contentShape(Capsule())
                .dsHover(.highlight)
        }
        .buttonStyle(WorkoutPress())
        .buttonRepeatBehavior(.enabled)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
        .sensoryFeedback(.selection, trigger: presses)
    }
}

/// On the panel: the number over its two keys.
struct WorkoutNumberTile: View {
    let number: WorkoutNumber
    var height: CGFloat = 130

    var body: some View {
        VStack(spacing: 5) {
            Button(action: number.type) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: number.value)
                        .workoutFont(46, .semibold, digits: true)
                        .foregroundStyle(DS.silver)
                        .contentTransition(.numericText())
                    Text(verbatim: number.unit)
                        .workoutFont(18, .medium)
                        .foregroundStyle(ProgressTone.text2)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(WorkoutPress())
            HStack(spacing: 8) {
                StepKey(symbol: "minus", fill: WorkoutTone.key, isEnabled: number.canGoDown) { number.step(-1) }
                StepKey(symbol: "plus", fill: WorkoutTone.key) { number.step(1) }
            }
        }
        .padding(.top, 3)
        .padding([.horizontal, .bottom], 8)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(WorkoutTone.tile))
        .spoken(number)
    }
}

/// One number across the panel, its keys at both ends: a hold's seconds, or
/// the reps of a lift without a weight.
struct WorkoutNumberWide: View {
    let number: WorkoutNumber
    var height: CGFloat = 130
    var fill = WorkoutTone.tile
    var keyFill = WorkoutTone.key
    var radius: CGFloat = 34

    var body: some View {
        HStack(spacing: 4) {
            StepKey(symbol: "minus", fill: keyFill, size: 84, isEnabled: number.canGoDown) { number.step(-1) }
            Button(action: number.type) {
                VStack(spacing: -4) {
                    Text(verbatim: number.value)
                        .workoutFont(60, .semibold, digits: true)
                        .foregroundStyle(DS.silver)
                        .contentTransition(.numericText())
                    if !number.unit.isEmpty {
                        Text(verbatim: number.unit)
                            .workoutFont(18, .medium)
                            .foregroundStyle(ProgressTone.text2)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(WorkoutPress())
            StepKey(symbol: "plus", fill: keyFill, size: 84) { number.step(1) }
        }
        .padding(.horizontal, 23)
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
        .spoken(number)
    }
}

/// On the plain screen: a row to itself.
struct WorkoutNumberRow: View {
    let number: WorkoutNumber
    var height: CGFloat = 100

    var body: some View {
        HStack(spacing: 4) {
            StepKey(symbol: "minus", fill: WorkoutTone.rowKey, size: height - 22, isEnabled: number.canGoDown) { number.step(-1) }
            Button(action: number.type) {
                VStack(spacing: -5) {
                    Text(verbatim: number.value)
                        .workoutFont(58, .semibold, digits: true)
                        .foregroundStyle(DS.silver)
                        .contentTransition(.numericText())
                    HStack(spacing: 7) {
                        if !number.unit.isEmpty {
                            Text(verbatim: number.unit).foregroundStyle(ProgressTone.text2)
                        }
                        if let up = number.up {
                            Text(verbatim: "↑ \(up)").fontWeight(.semibold).foregroundStyle(DS.rhythmDue)
                        }
                    }
                    .workoutFont(18, .medium)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(WorkoutPress())
            StepKey(symbol: "plus", fill: WorkoutTone.rowKey, size: height - 22) { number.step(1) }
        }
        .padding(.horizontal, 11)
        .frame(height: height)
        .background(Capsule().fill(WorkoutTone.row)
            .shadow(color: .black.opacity(0.045), radius: 10, y: 3))
        .spoken(number, hint: number.up)
    }
}

// MARK: - A hold being timed

/// The seconds held, and how far they are towards the goal.
struct WorkoutHoldClock: View {
    let start: Date
    let goal: Int
    let fill: Color
    let height: CGFloat
    var radius: CGFloat = 34
    /// "13 seconds left", where there is room for it.
    var showsLeft = false

    var body: some View {
        TimelineView(.periodic(from: start, by: 1)) { context in
            let held = max(0, Int(context.date.timeIntervalSince(start) + 0.05))
            let digits = showsLeft ? height * 0.5 : height * 0.58
            VStack(spacing: showsLeft ? 10 : 7) {
                Text(verbatim: SetLogging.clock(held))
                    .font(.system(size: digits, weight: .semibold).monospacedDigit())
                    .tracking(-0.03 * digits)
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, -digits * 0.15)
                GoalBar(share: Double(held) / Double(max(goal, 1)), tone: held >= goal ? .enough : .short, height: 12)
                    .frame(maxWidth: 300)
                if showsLeft {
                    // Past the goal every second still counts.
                    Text(verbatim: held < goal ? String(localized: "\(goal - held) seconds left", comment: "Stretch player: VoiceOver for the countdown")
                         : "+\(SetLogging.clock(held - goal))")
                        .workoutFont(20, .medium, digits: true)
                        .foregroundStyle(held < goal ? ProgressTone.text2 : ProgressTone.reached)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .padding(.horizontal, 30)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Holding, \(held) of \(goal) seconds", comment: "VoiceOver: a timed hold running, seconds held of the seconds aimed for"))
            // One tap on the wrist when the time is reached.
            .sensoryFeedback(.success, trigger: held >= goal) { old, new in !old && new }
        }
    }
}

// MARK: - A rest

/// The rest running out: a ring that fills in orange and turns green, the
/// time in it, and fifteen seconds less or more at its lower corners.
struct WorkoutRestClock: View {
    let timer: RestTimer
    let diameter: CGFloat
    /// What comes when it's over: "On to set 3".
    let next: String
    let ink: Color
    let faint: Color
    let track: Color
    let plate: Color
    var inside: Color?
    /// Not while the number keys are up: they reach over them.
    var showsSteps = true

    private var line: CGFloat { diameter * 0.069 }
    private var isOver: Bool { timer.endsAt == nil }

    var body: some View {
        ZStack(alignment: .bottom) {
            ring.padding(.bottom, 10)
            if !isOver, showsSteps {
                HStack {
                    quarter(-15)
                    Spacer()
                    quarter(15)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: isOver)
    }

    private var ring: some View {
        ZStack {
            if let inside { Circle().fill(inside).padding(line - 0.5) }
            Circle().inset(by: line / 2).stroke(track, lineWidth: line)
            if let ends = timer.endsAt {
                // A step each point and a half: a rest is most of a workout,
                // so its clock draws no more than the eye can see.
                TimelineView(.periodic(from: .now, by: min(max(timer.duration / (diameter * .pi / 1.5), 0.1), 0.5))) { context in
                    arc(1 - ends.timeIntervalSince(context.date) / max(timer.duration, 1), tone: .short)
                }
            } else {
                arc(1, tone: .enough)
            }
            words
        }
        .frame(width: diameter, height: diameter)
    }

    private func arc(_ share: Double, tone: GoalTone) -> some View {
        Circle()
            .inset(by: line / 2)
            .trim(from: 0, to: min(max(share, 0.004), 1))
            .stroke(LinearGradient(colors: tone.ends, startPoint: .top, endPoint: .bottom),
                    style: StrokeStyle(lineWidth: line, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(spacing: 0) {
            Text(verbatim: isOver ? next
                 : String(localized: "rest.timer.title", defaultValue: "Rest", comment: "The rest between two sets, over the time left (not a rest day)"))
                .workoutFont(diameter * 0.078, .semibold)
                .foregroundStyle(faint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let ends = timer.endsAt {
                // In step with the end, so the last second is a whole one.
                TimelineView(.periodic(from: ends.addingTimeInterval(-600), by: 1)) { context in
                    let left = max(0, Int((ends.timeIntervalSince(context.date) - 0.05).rounded(.up)))
                    time(left)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Rest, \(left) seconds left")
                }
            } else {
                time(0).accessibilityHidden(true)
            }
        }
        .padding(.horizontal, line * 1.7)
        .offset(y: diameter * 0.012)
    }

    private func time(_ seconds: Int) -> some View {
        Text(verbatim: SetLogging.clock(seconds))
            .font(.system(size: diameter * 0.335, weight: .semibold).monospacedDigit())
            .tracking(-0.01 * diameter)
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.top, -diameter * 0.026)
    }

    private func quarter(_ seconds: Int) -> some View {
        Button { timer.add(seconds) } label: {
            Text(verbatim: seconds < 0 ? "−15" : "+15")
                .workoutFont(22, .semibold, digits: true)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .foregroundStyle(ink)
                .frame(width: 66, height: 66)
                .background(Circle().fill(plate)
                    .shadow(color: .black.opacity(inside == nil ? 0 : 0.07), radius: 8, y: 3))
                .contentShape(Circle())
                .dsHover(.highlight)
        }
        .buttonStyle(WorkoutPress())
        .accessibilityLabel(seconds < 0 ? "Remove 15 seconds" : "Add 15 seconds")
    }
}

/// Only the time left, in a window with no room for the clock.
struct WorkoutRestTime: View {
    let ends: Date

    var body: some View {
        TimelineView(.periodic(from: ends.addingTimeInterval(-600), by: 1)) { context in
            let left = max(0, Int((ends.timeIntervalSince(context.date) - 0.05).rounded(.up)))
            (Text(Image(systemName: "timer")) + Text(verbatim: " " + SetLogging.clock(left)))
                .workoutFont(26, .semibold, digits: true)
                .foregroundStyle(DS.silver)
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Rest, \(left) seconds left")
        }
    }
}

// MARK: - Number keys

/// Big keys for a number, where the panel's numbers were: no system
/// keyboard comes up over the thing being filled in.
struct WorkoutNumberPad: View {
    enum Kind: Equatable {
        case weight(WeightUnit)
        case reps
        case time
    }

    let kind: Kind
    /// "Set 2".
    let title: String
    let unit: String
    /// The number as it stands, until a key is pressed.
    let current: String
    /// The same for VoiceOver, with its unit: "No weight yet".
    let spoken: String
    var goHeight: CGFloat = 80
    var keyHeight: CGFloat = 62
    let plate: Color
    /// The keys pressed: the player's, so a tap beside the keys keeps them.
    @Binding var typed: String
    let done: () -> Void

    @State private var presses = 0

    private var separator: String { Locale.current.decimalSeparator ?? "." }

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: title)
                    .workoutFont(18, .medium)
                    .foregroundStyle(ProgressTone.text2)
                Spacer(minLength: 12)
                Text(verbatim: typed.isEmpty ? current : shown)
                    .workoutFont(54, .semibold, digits: true)
                    .foregroundStyle(DS.silver.opacity(typed.isEmpty ? 0.36 : 1))
                Text(verbatim: unit)
                    .workoutFont(22, .medium)
                    .foregroundStyle(ProgressTone.text2)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 6)
            .frame(height: 60)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: typed.isEmpty ? "\(title), \(spoken)" : "\(title), \(shown) \(unit)"))

            ForEach(0..<3) { row in
                HStack(spacing: 8) {
                    ForEach(1..<4) { column in digit(row * 3 + column) }
                }
            }
            HStack(spacing: 8) {
                if case .weight = kind {
                    key(separator, label: String(localized: "Decimal point", comment: "VoiceOver: the key for , or . on the number keys")) { press(separator) }
                } else {
                    Color.clear.frame(maxWidth: .infinity).frame(height: keyHeight)
                }
                digit(0)
                key(nil, symbol: "delete.left", label: String(localized: "Delete", comment: "VoiceOver: the key that takes the last digit back")) {
                    // The first press clears a number that was there.
                    presses += 1
                    typed = String(typed.dropLast())
                }
            }

            WorkoutGoButton(title: String(localized: "Done"), symbol: "checkmark", height: goHeight, action: done)
                .keyboardShortcut(.defaultAction)
                .padding(.top, 2)
        }
        .sensoryFeedback(.selection, trigger: presses)
    }

    private func digit(_ number: Int) -> some View {
        key(number.formatted(), label: number.formatted()) { press("\(number)") }
    }

    private func key(_ text: String?, symbol: String? = nil, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let symbol { Image(systemName: symbol).font(.system(size: 24, weight: .medium)) }
                if let text { Text(verbatim: text).workoutFont(28, .medium) }
            }
            .foregroundStyle(DS.silver)
            .frame(maxWidth: .infinity)
            .frame(height: keyHeight)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(plate))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .dsHover(.highlight, radius: 24)
        }
        .buttonStyle(WorkoutPress())
        .accessibilityLabel(label)
    }

    private func press(_ key: String) {
        presses += 1
        switch kind {
        case .weight(let unit):
            if key == separator {
                guard !typed.contains(separator) else { return }
                typed += typed.isEmpty ? "0" + key : key
                return
            }
            let parts = typed.components(separatedBy: separator)
            // Quarter plates in kilograms, half pounds; four digits before.
            guard parts.count == 2 ? parts[1].count < (unit == .kg ? 2 : 1) : parts[0].count < 4 else { return }
            typed = typed == "0" ? key : typed + key
        case .reps:
            guard typed.count < 3 else { return }
            typed = typed == "0" ? key : typed + key
        case .time:
            // As on a microwave: 1, 3, 0 is 1:30.
            guard typed.count < 4 else { return }
            typed = typed == "0" ? key : typed + key
        }
    }

    private var shown: String {
        kind == .time ? SetLogging.clock(Self.seconds(typed)) : typed
    }

    private static func seconds(_ typed: String) -> Int {
        let number = Int(typed) ?? 0
        return number / 100 * 60 + number % 100
    }

    /// The number the keys pressed make, in the unit on screen or in
    /// seconds; nil when none was.
    static func number(_ typed: String, kind: Kind) -> Double? {
        guard !typed.isEmpty else { return nil }
        if kind == .time { return Double(seconds(typed)) }
        return Double(typed.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: "."))
    }
}

// MARK: - Words

enum WorkoutWords {
    /// The button that opens the player: "Start", and "Continue" once sets are done.
    static func start(begun: Bool) -> String {
        begun ? String(localized: "Continue") : String(localized: "Start", comment: "Balance action button")
    }

    static let untick = String(localized: "workout.untick", defaultValue: "Uncheck", comment: "Button in the workout player: takes back the tick of a set marked done")
    static let doLater = String(localized: "Do Later", comment: "Button in the workout player: puts this exercise after the others, when its machine is taken. Keep it short")
    static let nextExercise = String(localized: "Next Exercise", comment: "Workout player: over the name of the exercise that comes next, and the button that goes to it")

    /// What comes when a rest is over: that set, or the next exercise.
    static func afterRest(set number: Int?) -> String {
        guard let number else { return nextExercise }
        return String(localized: "On to set \(number)", comment: "Workout player, the rest is over: which set comes now")
    }

    /// "reps", "sets", "minutes": the word of a counted phrase that is
    /// already translated in every language, without its number.
    static func unit(of phrase: String, count: Int) -> String {
        phrase.replacingOccurrences(of: count.formatted(), with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
