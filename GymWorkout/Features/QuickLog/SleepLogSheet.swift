//
//  SleepLogSheet.swift
//  GymWorkout
//
//  Hours slept last night, logged by hand from Today's dock (2026-11-27,
//  the owner's "lazy thumb" Today): one big number, a slider in quarter
//  hours, four one-tap amounts and Save at the bottom where the thumb is.
//  Kept in MUSQ's own log (`DailyStore.logSleep`), never written to Apple
//  Health; Balance's Sleep pillar reads the same night.
//
//  2026-11-29: one compact "Woke at" row under the slider, set to the usual
//  wake-up. With the hours it gives the bedtime too, and two such nights in
//  two weeks time the meal windows and nudges when Apple Health has no
//  nights (`MealSchedule`). It sits above the one-tap amounts so it shows
//  at the sheet's first height, and its time is saved only when it's this
//  night's own or the member set it: an untouched usual time would only
//  teach the meal times what they already think (and never a Health
//  reading, which MUSQ doesn't keep).
//

import SwiftUI

struct SleepLogSheet: View {
    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout

    /// Minutes, in quarter hours.
    @State private var minutes = 450
    /// When the user woke, in minutes after midnight: the night's own when
    /// it was logged with one, else today's usual wake-up the meal times
    /// use.
    @State private var wake = WakeTimes.defaultWake
    /// Whether `wake` is saved with the night: once the user sets it, or
    /// when this night was logged with it. The usual time left as it was
    /// says nothing new (a median saved back would hold the meal times
    /// where they are), so it isn't saved.
    @State private var wakeCounts = false
    @State private var didLoad = false

    private static let presets = [360, 420, 480, 540]
    private static let range = 180.0...720.0

    var body: some View {
        let logged = daily.sleepLog(on: Date())
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 16) {
                        Image(systemName: "bed.double.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(SleepLogSheet.tint)
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(SleepLogSheet.tint.opacity(0.16)))
                            .accessibilityHidden(true)
                            .padding(.top, 4)
                        Text(HealthFormat.sleep(minutes: minutes))
                            .font(.ui(44, .bold))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver)
                            .contentTransition(.numericText())
                            .animation(.snappy, value: minutes)
                            .accessibilityHidden(true)
                        Slider(value: Binding(get: { Double(minutes) },
                                              set: { minutes = Int(($0 / 15).rounded()) * 15 }),
                               in: Self.range, step: 15)
                            .tint(SleepLogSheet.tint)
                            .accessibilityLabel(String(localized: "Hours slept", comment: "Sleep log slider"))
                            .accessibilityValue(HealthFormat.sleep(minutes: minutes))
                        wakeRow
                        HStack(spacing: 8) {
                            ForEach(Self.presets, id: \.self) { preset in
                                QuickChip(title: HealthFormat.sleep(minutes: preset), filled: minutes == preset) {
                                    minutes = preset
                                }
                            }
                        }
                        if logged != nil {
                            Button(String(localized: "Remove last night's log", comment: "Sleep log: deletes the night logged by hand"),
                                   role: .destructive) {
                                daily.clearSleepLog(on: Date())
                                dismiss()
                            }
                            .font(.ui(14, .semibold))
                            .frame(minHeight: 44)
                        }
                    }
                    .padding(.horizontal, DS.Metric.gutter)
                    .frame(maxWidth: 480)
                    .frame(maxWidth: .infinity)
                }
                // The thumb's button, at the bottom.
                WideButton(title: String(localized: "Save", comment: "Sleep log: saves last night's hours"),
                           prominent: true, fontSize: 17, verticalPadding: 16, cornerRadius: 16) {
                    // This morning's wake-up can't be later than now.
                    let saves = wakeCounts && wake <= SleepTimes.minuteOfDay(Date(), calendar: .current)
                    daily.logSleep(minutes: minutes, wakeMinutes: saves ? wake : nil)
                    AccessibilityNotification.Announcement(
                        String(localized: "Logged \(HealthFormat.sleep(minutes: minutes)) of sleep",
                               comment: "VoiceOver after logging last night's sleep: Logged 7 h 30 of sleep")).post()
                    dismiss()
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.bottom, 12)
                .frame(maxWidth: 480)
            }
            .background(DS.ink.ignoresSafeArea())
            .navigationTitle(String(localized: "Last night's sleep", comment: "Sleep log sheet title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DS.ink)
        .sensoryFeedback(.selection, trigger: minutes)
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            if let logged { minutes = logged.minutes }
            if let own = logged?.wakeMinutes {
                wake = own
                wakeCounts = true
            } else {
                wake = MealSchedule.shared.times.wake
                wakeCounts = false
            }
        }
    }

    /// "Woke at 6:45": one compact row, a tap opens the time. The picker
    /// carries the label for VoiceOver; the row's words and glyph would
    /// only repeat it.
    private var wakeRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "sunrise.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(SleepLogSheet.tint)
                .frame(width: 22)
                .accessibilityHidden(true)
            Text("Woke at", comment: "Sleep log: the time the user woke up this morning")
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver)
                .accessibilityHidden(true)
            Spacer(minLength: 8)
            DatePicker(String(localized: "Woke at", comment: "Sleep log: the time the user woke up this morning"),
                       selection: wakeDate, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .tint(SleepLogSheet.tint)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .frame(minHeight: 52)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DS.surface))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
    }

    /// Today at the wake-up minute; setting it counts as the user's own.
    private var wakeDate: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: wake / 60, minute: wake % 60, second: 0, of: Date()) ?? Date() },
                set: { date in
                    wake = SleepTimes.minuteOfDay(date, calendar: .current)
                    wakeCounts = true
                })
    }

    /// Sleep's indigo on the dock and here.
    static let tint = Color(light: 0x4F46E5, dark: 0x8B8CFF)
}
