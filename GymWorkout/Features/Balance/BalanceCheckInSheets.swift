//
//  BalanceCheckInSheets.swift
//  GymWorkout
//
//  Balance's two-tap logs (2026-11-22; the new look 2026-12-24), for days
//  without a meal log or without sleep data: the evening eating check-in
//  (how protein went, and eating against the plan) and the morning "Slept
//  about…". Both are the user's own answers about today, kept in MUSQ's log
//  (`DailyStore`), never written to Apple Health. An answer saves itself, so
//  there's no button to do it; opening a check-in that's already done shows
//  it, ready to change or clear.
//
//  Grey answers, black once picked: none is graded in a colour.
//

import SwiftUI

// MARK: - The day asked about

/// A check-in is about the day it was opened on, also when the answer comes
/// a little past midnight (2026-12-25). Left open through the night, "today"
/// and "last night" mean the new day from four in the morning on: the sheet
/// moves to it as the app comes back on screen.
private enum CheckInDay {
    static func isOver(_ opened: Date, now: Date = Date()) -> Bool {
        let calendar = Calendar.current
        let fourHoursAgo = calendar.date(byAdding: .hour, value: -4, to: now) ?? now
        return calendar.startOfDay(for: fourHoursAgo) > calendar.startOfDay(for: opened)
    }
}

// MARK: - Eating check-in

struct EatCheckInSheet: View {
    @Environment(DailyStore.self) private var daily
    /// For the protein target and the kidney rule; the sheet still works
    /// where a caller leaves them out.
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    /// The day asked about (`CheckInDay`).
    @State private var day = Date()
    @State private var protein: EatCheckIn.Protein?
    @State private var plan: EatCheckIn.Plan?
    /// Today's check-in was already there: each tap saves, and Done closes.
    @State private var isEditing = false
    @State private var didLoad = false

    /// With kidney disease protein is the doctor's call, and Balance
    /// doesn't score it.
    private var asksProtein: Bool { !(store?.profile?.health?.has(.kidneyDisease) ?? false) }
    /// With calories hidden in Settings, eating isn't set against the plan.
    private var asksPlan: Bool { !BalanceSettings.shared.hidesCalories }

    private var nutrition: NutritionPlan? {
        store?.profile.flatMap { NutritionPlan(profile: $0, measured: health?.measuredActivity) }
    }

    var body: some View {
        CheckInPage(title: String(localized: "Eating check-in"),
                    button: isEditing ? String(localized: "Done") : String(localized: "Cancel"),
                    question: String(localized: "How did you eat today?"),
                    note: String(localized: "Your own answer, kept on this device. On a day you log meals, the log counts instead."),
                    clearTitle: isEditing ? String(localized: "Clear today's check-in") : nil,
                    clear: { daily.clearCheckIn(on: day) }) {
            if asksProtein {
                CheckInCard(title: String(localized: "Protein", comment: "Eating check-in question"),
                            hint: nutrition.map {
                                String(localized: "Your target is about \(Int($0.protein)) g.",
                                       comment: "Eating check-in: the day's protein target")
                            }) {
                    CheckInAnswers(options: EatCheckIn.Protein.allCases, columns: 3, picked: protein,
                                   title: { Self.title($0) }, pick: { choose(protein: $0) })
                }
            }
            if asksPlan {
                CheckInCard(title: String(localized: "Eating against your plan", comment: "Eating check-in question"),
                            hint: String(localized: "Roughly your calories, not to the gram.")) {
                    CheckInAnswers(options: EatCheckIn.Plan.allCases, columns: 3, picked: plan,
                                   title: { Self.title($0) }, pick: { choose(plan: $0) })
                }
            }
            if !asksProtein && !asksPlan {
                BalanceTextCard(texts: [String(localized: "With your settings there's nothing to check in on: eating isn't scored.")])
            }
        }
        .sensoryFeedback(.selection, trigger: protein)
        .sensoryFeedback(.selection, trigger: plan)
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            load()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, CheckInDay.isOver(day) else { return }
            day = Date()
            load()
        }
    }

    /// The day's check-in, when there is one. Either answer may be missing: a
    /// question that wasn't asked that day is shown unpicked.
    private func load() {
        let existing = daily.checkIn(on: day)
        protein = existing?.protein
        plan = existing?.plan
        isEditing = existing != nil
    }

    private func choose(protein value: EatCheckIn.Protein) {
        protein = value
        commit()
    }

    private func choose(plan value: EatCheckIn.Plan) {
        plan = value
        commit()
    }

    /// A new check-in saves once every question asked has an answer, then
    /// closes itself; today's existing one saves each tap. A question not
    /// asked (protein with kidney disease, the plan with calories hidden) is
    /// saved as no answer, so it never counts if that setting changes later.
    private func commit() {
        let proteinAnswer = asksProtein ? protein : nil
        let planAnswer = asksPlan ? plan : nil
        guard proteinAnswer != nil || planAnswer != nil else { return }
        if !isEditing && ((asksProtein && proteinAnswer == nil) || (asksPlan && planAnswer == nil)) { return }
        daily.setCheckIn(proteinAnswer, planAnswer, on: day)
        guard !isEditing else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            dismiss()
        }
    }

    static func title(_ option: EatCheckIn.Protein) -> String {
        switch option {
        case .hit: return String(localized: "Hit it", comment: "Eating check-in: protein target reached")
        // Its own key: "Close" alone is the Close button.
        case .close: return String(localized: "balance.checkIn.protein.close", defaultValue: "Close",
                                   comment: "Eating check-in: protein nearly reached (close to the target)")
        case .missed: return String(localized: "Missed", comment: "Eating check-in: protein well short")
        }
    }

    static func title(_ option: EatCheckIn.Plan) -> String {
        switch option {
        case .aboutRight: return String(localized: "About right", comment: "Eating check-in: eating against the plan")
        case .bitOff: return String(localized: "A bit off", comment: "Eating check-in: eating against the plan")
        case .wayOff: return String(localized: "Way off", comment: "Eating check-in: eating against the plan")
        }
    }
}

// MARK: - Sleep estimate

struct SleepEstimateSheet: View {
    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    /// The day asked about (`CheckInDay`): the one that night ended on.
    @State private var day = Date()
    @State private var band: SleepEstimate.Band?
    @State private var isEditing = false
    @State private var didLoad = false

    var body: some View {
        CheckInPage(title: String(localized: "Sleep", comment: "Sleep estimate sheet title"),
                    button: String(localized: "Cancel"),
                    question: String(localized: "How long did you sleep last night?"),
                    note: String(localized: "A rough guess is fine. Your estimate counts a little less than a measured night; with sleep tracking on an Apple Watch or iPhone, Apple Health fills it in."),
                    clearTitle: isEditing ? String(localized: "Clear today's estimate") : nil,
                    clear: { daily.clearSleepEstimate(on: day) }) {
            CheckInAnswers(options: SleepEstimate.Band.allCases, columns: 2, picked: band,
                           title: { Self.title($0) }, pick: choose)
                .padding(16)
                .progressCard()
        }
        .sensoryFeedback(.selection, trigger: band)
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            load()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, CheckInDay.isOver(day) else { return }
            day = Date()
            load()
        }
    }

    private func load() {
        let existing = daily.sleepEstimate(on: day)
        band = existing?.band
        isEditing = existing != nil
    }

    /// One tap: saved for the day asked about, and the sheet closes.
    private func choose(_ option: SleepEstimate.Band) {
        band = option
        daily.setSleepEstimate(option, on: day)
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            dismiss()
        }
    }

    static func title(_ option: SleepEstimate.Band) -> String {
        switch option {
        case .under6: return String(localized: "Under 6 h", comment: "Sleep estimate option")
        case .sixToSeven: return String(localized: "6–7 h", comment: "Sleep estimate option")
        case .sevenToEight: return String(localized: "7–8 h", comment: "Sleep estimate option")
        case .overEight: return String(localized: "Over 8 h", comment: "Sleep estimate option")
        }
    }
}

// MARK: - Pieces

/// The page both are: the title with the button that closes it, the
/// question over its answers, then where they're kept and, once today has
/// some, the way to clear them.
private struct CheckInPage<Answers: View>: View {
    let title: String
    let button: String
    let question: String
    let note: String
    /// Nil until today has an answer.
    let clearTitle: String?
    let clear: () -> Void
    @ViewBuilder let answers: Answers

    @Environment(\.dismiss) private var dismiss
    /// The presenting window's tier: the sheet's own is resolved inside.
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView(showsIndicators: false) {
            BalanceColumn(maxWidth: DS.Layout.formWidth) {
                SheetHeading(question)
                    .padding(.horizontal, 6)
                answers
                VStack(alignment: .leading, spacing: 6) {
                    SheetNote(note)
                    if let clearTitle {
                        Button {
                            clear()
                            dismiss()
                        } label: {
                            SheetPill(title: clearTitle)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(ProgressPress())
                        .dsHover(.highlight, radius: 22)
                    }
                }
                .padding(.horizontal, 6)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .balanceTitleBar(title, button: button, maxWidth: DS.Layout.formWidth) { dismiss() }
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDetents(layout.isRegular || typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }
}

/// One question of several, with its answers.
private struct CheckInCard<Answers: View>: View {
    let title: String
    let hint: String?
    @ViewBuilder let answers: Answers

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            BalanceRowWords(title: title, detail: hint)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            answers
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
    }
}

/// Answers as big grey buttons, the picked one black: `columns` in a row
/// while each keeps to one line, else one under another.
private struct CheckInAnswers<Option: Hashable>: View {
    let options: [Option]
    let columns: Int
    let picked: Option?
    let title: (Option) -> String
    let pick: (Option) -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        ViewThatFits(in: .horizontal) {
            VStack(spacing: 6) {
                ForEach(Array(stride(from: 0, to: options.count, by: columns)), id: \.self) { start in
                    HStack(spacing: 6) {
                        ForEach(options[start..<min(start + columns, options.count)], id: \.self) { answer($0, inRow: true) }
                    }
                }
            }
            VStack(spacing: 6) {
                ForEach(options, id: \.self) { answer($0, inRow: false) }
            }
        }
    }

    private func answer(_ option: Option, inRow: Bool) -> some View {
        let isPicked = option == picked
        return Button { pick(option) } label: {
            Text(verbatim: title(option))
                .goalFont(layout.value(15, 17), .semibold)
                .foregroundStyle(isPicked ? DS.ink : DS.silver)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: inRow, vertical: true)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: layout.value(50, 56))
                .background(Capsule().fill(isPicked ? DS.silver : ProgressTone.track))
                .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 28)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}
