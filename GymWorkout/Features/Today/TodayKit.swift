//
//  TodayKit.swift
//  GymWorkout
//
//  What Today's page and the pages next to it share (2026-11-21): the
//  actions the page calls, the identity colours, the small text pieces,
//  chips, water's Undo toast, the macro bar, the active-energy note, the
//  steps' words and the reminders sheet.
//

import SwiftUI

// MARK: - Colours

/// One identity colour per habit, used on rings, glyphs and lines; values
/// stay silver. Kept apart from Train's rhythm colours (green, yellow and red
/// mean recovery there) and from activation, which means muscles.
enum TodayTone {
    static let workout = DS.activation
    static let water = Color(light: 0x1F74E0, dark: 0x4A9DFF)
    static let violet = Color(light: 0x6E56CF, dark: 0x9F8CFF)
    static let pink = Color(light: 0xC0266C, dark: 0xFF6FAE)
}

// MARK: - Actions

/// What Today's page can ask the tab to do; the tab owns the sheets.
struct TodayActions {
    var addWater: (WaterBottle) -> Void
    var undoWater: () -> Void
    var logWeight: () -> Void
    var weightHistory: () -> Void
    var reminders: () -> Void
    var editProfile: () -> Void
    var openTrain: () -> Void
    /// Plans the suggested groups on today (Train's Add to Today for each).
    var planDay: ([MuscleGroup]) -> Void
    /// Opens the coach chat, for every tier (2026-11-27: Free gets a few
    /// questions a day; the chat itself says when they're used up).
    var askCoach: () -> Void
    /// Opens Progress on one of its pages.
    var openProgress: (ProgressFocus.Target) -> Void
    /// Opens the quick log (2026-11-22) on water, a walk or a meal, typed
    /// or spoken: a custom water amount and today's glasses, steps from a
    /// walk without the phone, or a meal by hand (free for everyone).
    var quickLog: (QuickLogKind) -> Void = { _ in }
    /// Pushes a pillar's page (2026-11-28, "Sương núi").
    var openPillar: (BalancePillar) -> Void = { _ in }
    /// Opens the goal (2026-11-23): the Goal page, or the goal photo setup
    /// when there is none yet.
    var openGoal: () -> Void = {}
    /// The Food page (2026-11-27): the day's energy bar, macros and meals.
    var openFood: () -> Void = {}
    /// The quick log on a meal of the day (2026-11-28).
    var logMeal: (MealSlot) -> Void = { _ in }
    /// Hours slept last night, logged by hand.
    var logSleep: () -> Void = {}
    /// The day's list, to add, take off and reorder (2026-12-24); true opens
    /// it on what can be added.
    var arrange: (Bool) -> Void = { _ in }
    /// The free Foundations course.
    var openFoundations: () -> Void = {}
    /// The stretches, on the Exercises tab (Pro).
    var openStretches: () -> Void = {}

    /// What a tap on the steps does: with every step today
    /// added by hand, the walk log; otherwise Progress's steps page.
    func openSteps(_ metrics: TodayMetrics) -> () -> Void {
        guard metrics.stepsAllManual else { return { openProgress(.steps) } }
        let log = quickLog
        return { log(.steps) }
    }
}

// MARK: - Counts

/// Counts in words where a count stands alone ("18 sets" beside a big
/// number, " · " parts): the app's existing plural keys, so their
/// translations carry over. A sentence takes the count into its own key.
enum TodayCount {
    static func sets(_ count: Int) -> String {
        String(localized: "\(count) sets")
    }

    static func exercises(_ count: Int) -> String {
        String(localized: "\(count) exercises")
    }

    /// "6 exercises · 18 sets".
    static func session(exercises: Int, sets: Int) -> String {
        "\(Self.exercises(exercises)) · \(Self.sets(sets))"
    }
}

// MARK: - Text pieces

/// A big number with its unit or denominator small beside it: "750 / 2.5 L".
struct BigValue: View {
    var value: String
    var unit: String? = nil
    var size: CGFloat
    var weight: Font.Weight = .bold
    var color: Color = DS.silver
    var unitColor: Color = DS.silver.opacity(0.55)

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: max(2, size * 0.1)) {
            Text(value)
                .font(.ui(size, weight))
                .tracking(-0.02 * size)
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText())
            if let unit {
                Text(unit)
                    .font(.ui(max(12, (size * 0.48).rounded()), .semibold))
                    .foregroundStyle(unitColor)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// A mono eyebrow: "TODAY'S SESSION".
struct TodayEyebrow: View {
    var text: String
    var size: CGFloat = 10.5
    var opacity: Double = 0.6

    var body: some View {
        Text(text)
            .font(.mono(size, .semibold))
            .trackingEm(0.10, size: size)
            .foregroundStyle(DS.silver.opacity(opacity))
            .textCase(.uppercase)
            .lineLimit(1)
    }
}

/// "Estimates for general guidance, not medical advice."
struct TodayFootnote: View {
    var body: some View {
        Text("Estimates for general guidance, not medical advice.")
            .font(.ui(12))
            .foregroundStyle(DS.silver.opacity(0.55))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 8)
    }
}

// MARK: - Controls

/// A capsule action, tinted unless it is the page's one filled control.
struct QuickChip: View {
    var title: String
    var symbol: String? = nil
    var filled = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 12, weight: .bold))
                }
                Text(title)
                    .font(.ui(14, .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .fixedSize()
            .foregroundStyle(filled ? DS.ink : DS.silver)
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(Capsule().fill(filled ? DS.silver : DS.silver.opacity(0.07)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(filled ? 0 : 0.10), lineWidth: 1))
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Water

/// The words the water pieces share.
enum TodayWaterText {
    /// "Custom amount…" in the water menus.
    static var custom: String {
        String(localized: "Custom amount…", comment: "Opens the water log for an amount of one's own")
    }
}

/// For a few seconds after a glass is added, on every layout: what went in,
/// and the Undo that takes back exactly that glass.
struct WaterUndoToast: View {
    var ml: Int
    var onUndo: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "drop.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(DS.silver)
                .accessibilityHidden(true)
            Text("Added \(DailyStore.litres(ml))", comment: "Toast after logging water: Added 250 ml")
                .font(.ui(14.5, .semibold))
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 12)
            Button(action: onUndo) {
                Text("Undo")
                    .font(.ui(14.5, .semibold))
                    .foregroundStyle(DS.silver)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(Capsule().fill(DS.silver.opacity(0.10)))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Undo the last glass"))
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 52)
        .frame(maxWidth: 440)
        .background(Capsule().fill(DS.surfaceRaised)
            .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.12), radius: 18, y: 6))
        .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
    }
}

/// The words of Today's steps.
enum TodayHealthText {
    static var opensProgress: String {
        String(localized: "Opens your trends in Progress", comment: "VoiceOver hint on Today's steps and sleep")
    }

    /// The steps pieces' hint: the walk log when every step today was added
    /// by hand (`TodayMetrics.stepsAllManual`), else Progress's trends.
    static func stepsHint(_ m: TodayMetrics) -> String {
        m.stepsAllManual
            ? String(localized: "Opens today's walks", comment: "VoiceOver hint on Today's steps when every step today was added by hand")
            : opensProgress
    }

    /// "Steps today: 8,240 of 8,000.", and how many were added by hand.
    static func stepsSpoken(_ m: TodayMetrics) -> String {
        let line = String(localized: "Steps today: \(m.stepsToday ?? 0) of \(m.stepsGoal).",
                          comment: "VoiceOver: today's steps against the goal")
        guard m.manualStepsToday > 0 else { return line }
        if m.stepsAllManual {
            return L10n.sentences([line, String(localized: "All added by you.", comment: "VoiceOver, after today's steps: every step today was added by hand")])
        }
        return L10n.sentences([line, String(localized: "Including \(m.manualStepsToday) you added.",
                                            comment: "VoiceOver, after today's steps: how many the user added by hand")])
    }
}

// MARK: - Reminders

/// The water target, the member's bottles (2026-11-29) and both reminders
/// in one place, for layouts that fold them into a single row.
struct RemindersSheet: View {
    /// The profile's recommended water target, in millilitres.
    var recommended: Int

    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @State private var showsDenied = false
    /// A bottle open in its editor (`WaterBottlesSection`).
    @State private var bottleEdit: WaterBottleEdit?

    var body: some View {
        @Bindable var daily = daily
        NavigationStack {
            Form {
                Section {
                    Stepper(value: Binding(get: { daily.waterTarget },
                                           set: { daily.waterTargetOverride = $0 == recommended ? nil : $0 }),
                            in: 1_000...5_000, step: 250) {
                        LabeledContent(String(localized: "Daily target"), value: DailyStore.litres(daily.waterTarget))
                    }
                    if daily.waterTargetOverride != nil && daily.waterTargetOverride != recommended {
                        Button(String(localized: "Use the recommended \(DailyStore.litres(recommended))",
                                      comment: "Resets the water target: Use the recommended 2.5 L")) {
                            daily.waterTargetOverride = nil
                        }
                    }
                } header: {
                    Text("Water", comment: "Settings section")
                } footer: {
                    Text("EFSA's adequate intake is about 2.0 L of water a day for women and 2.5 L for men, food included, and more in pregnancy and while breastfeeding. Training and heat add to it, so MUSQ sets that much as your drinks target. With a heart or kidney condition, ask your doctor: some need to limit fluids.")
                }
                WaterBottlesSection(edit: $bottleEdit)
                Section {
                    Toggle(String(localized: "Water reminders"),
                           isOn: Binding(get: { daily.waterReminder.isOn }, set: { set(water: $0) }))
                    if daily.waterReminder.isOn {
                        Picker(String(localized: "From"), selection: $daily.waterReminder.startHour) {
                            ForEach(5...12, id: \.self) { Text(TodayView.hour($0)).tag($0) }
                        }
                        Picker(String(localized: "Until"), selection: $daily.waterReminder.endHour) {
                            ForEach(14...23, id: \.self) { Text(TodayView.hour($0)).tag($0) }
                        }
                        Picker(String(localized: "Every"), selection: $daily.waterReminder.everyHours) {
                            ForEach([1, 2, 3], id: \.self) {
                                Text(String(localized: "\($0) h", comment: "Reminder interval in hours: 2 h")).tag($0)
                            }
                        }
                    }
                } footer: {
                    Text("No reminders outside these hours, and none for the rest of the day once you reach your target.")
                }
                Section {
                    Toggle(String(localized: "Morning weigh-in"),
                           isOn: Binding(get: { daily.weighInReminder.isOn }, set: { set(weighIn: $0) }))
                    if daily.weighInReminder.isOn {
                        DatePicker(String(localized: "Time"), selection: weighInTime, displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    if daily.notificationsDenied {
                        Text("Notifications are off for MUSQ in iOS Settings, so no reminders can arrive. Turn them on there.")
                    } else {
                        Text("Weigh in at the same time each day, ideally in the morning before breakfast.")
                    }
                }
            }
            .navigationTitle(String(localized: "Water & reminders"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
            .alert(String(localized: "Notifications are off"), isPresented: $showsDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Turn on notifications for MUSQ in iOS Settings to get reminders.")
            }
            .sheet(item: $bottleEdit) { edit in
                WaterBottleEditor(edit: edit)
                    .environment(daily)
            }
        }
    }

    private var weighInTime: Binding<Date> {
        Binding(get: {
                    var parts = DateComponents()
                    parts.hour = daily.weighInReminder.hour
                    parts.minute = daily.weighInReminder.minute
                    return Calendar.current.date(from: parts) ?? Date()
                },
                set: { date in
                    let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                    daily.weighInReminder.hour = parts.hour ?? 7
                    daily.weighInReminder.minute = parts.minute ?? 0
                })
    }

    private func set(water isOn: Bool) {
        guard isOn else { daily.waterReminder.isOn = false; return }
        Task {
            if await daily.requestNotifications() { daily.waterReminder.isOn = true } else { showsDenied = true }
        }
    }

    private func set(weighIn isOn: Bool) {
        guard isOn else { daily.weighInReminder.isOn = false; return }
        Task {
            if await daily.requestNotifications() { daily.weighInReminder.isOn = true } else { showsDenied = true }
        }
    }
}
