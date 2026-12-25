//
//  TodayCards.swift
//  GymWorkout
//
//  The Today tab's pieces (2026-11-21): the rings hero (the owner had no
//  preference among rings, tiles and a summary card), the cards' frame and
//  rows, the weigh-in and water sheets, and the plan sheet that reopens
//  onboarding's result pages.
//

import Charts
import SwiftUI

// MARK: - Card pieces

struct ProgressBar: View {
    var value: Double
    var color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.16))
                Capsule().fill(color)
                    .frame(width: geo.size.width * max(0, min(1, value)))
                    .opacity(value > 0 ? 1 : 0)
            }
        }
        .frame(height: 6)
        .animation(.easeOut(duration: 0.3), value: value)
        .accessibilityHidden(true)
    }
}

// MARK: - Sheets

/// Logs a weigh-in on two wheels: whole units and tenths.
struct WeightLogSheet: View {
    var unit: WeightUnit
    var startKg: Double
    var onSave: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var whole = 70
    @State private var tenth = 0
    @State private var didLoad = false

    private var range: ClosedRange<Int> { unit == .kg ? 30...250 : 66...550 }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Picker("Weight", selection: $whole) {
                        ForEach(range, id: \.self) { Text(verbatim: "\($0)").tag($0) }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 110)
                    .clipped()
                    Text(verbatim: Locale.current.decimalSeparator ?? ".")
                        .font(.ui(22, .semibold))
                        .foregroundStyle(DS.silver)
                    Picker("Tenths", selection: $tenth) {
                        ForEach(0...9, id: \.self) { Text(verbatim: "\($0)").tag($0) }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 70)
                    .clipped()
                    Text(unit.symbol)
                        .font(.ui(18, .semibold))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .padding(.leading, 6)
                    Spacer(minLength: 0)
                }
                .frame(height: 170)
                Text("Weigh in at the same time each day, ideally in the morning before breakfast.")
                    .font(.ui(13))
                    .foregroundStyle(DS.silver.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                WideButton(title: "Save", prominent: true, fontSize: 15, verticalPadding: 14) {
                    onSave(unit.toKilograms(Double(whole) + Double(tenth) / 10))
                    dismiss()
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.top, 8)
            .navigationTitle(String(localized: "Log weight"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            let value = unit.fromKilograms(startKg)
            let rounded = (value * 10).rounded() / 10
            whole = min(max(Int(rounded), range.lowerBound), range.upperBound)
            tenth = Int(((rounded - Double(Int(rounded))) * 10).rounded()) % 10
        }
    }
}

/// Onboarding's four result pages again, from the Today tab: the plan and
/// how every number was worked out. With Apple Health connected, `plan`
/// carries the steps that set its daily activity (`plan.measured`), and the
/// calories page says so and where to turn it off.
struct PlanSheet: View {
    var plan: NutritionPlan
    var profile: UserProfile
    var experience: TrainingExperience
    var unit: WeightUnit
    var builtInPresetGroups: [MuscleGroup] = PresetProvider.trainableGroups

    @Environment(\.dismiss) private var dismiss
    @State private var draft = OnboardingDraft()
    @State private var page: OnboardingView.Step = .resultBody
    @State private var didLoad = false

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                ForEach(OnboardingView.Step.results, id: \.self) { step in
                    OnboardingResult(step: step, plan: plan, profile: profile, draft: draft, isEditing: false,
                                     bodyTitle: String(localized: "Your plan"),
                                     builtInPresetGroups: builtInPresetGroups)
                        // Room for the page dots under each page.
                        .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 36) }
                        .tag(step)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .background(DS.ink.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
        }
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            draft.load(profile, experience: experience, unit: unit)
        }
    }
}

/// Every weigh-in, newest first; swipe to delete one logged by mistake.
struct WeightHistorySheet: View {
    var unit: WeightUnit
    /// Called after a delete, so the plan's weight follows the new average.
    var onChange: () -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(daily.weights.reversed()) { entry in
                    HStack {
                        Text(entry.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year().sentenceStart))
                        Spacer()
                        Text(unit.bodyWeight(entry.kg))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            daily.deleteWeight(id: entry.id)
                            onChange()
                        } label: {
                            Label(String(localized: "Delete"), systemImage: "trash")
                        }
                    }
                }
            }
            .overlay {
                if daily.weights.isEmpty {
                    Text("No weigh-ins yet.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(String(localized: "Weigh-ins"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
        }
    }
}
