//
//  RecoveryInfoSheet.swift
//  GymWorkout
//
//  Shown when a group still recovering is tapped. Informs, never blocks:
//  "Train Anyway" is always one tap away. A group with more than one part
//  (Shoulders, Back) is broken down by part, so it's clear what is actually
//  tired and what can still be trained.
//
//  A group almost or partly ready opens its exercises straight away since
//  2026-12-24 (the planner suggests it, and the sheet then warned against
//  it); the same facts open from the recovery line on its page.
//

import SwiftUI

struct RecoveryInfoSheet: View {
    /// A bottom sheet on iPhone; on iPad a popover pointing at the tapped
    /// card, which sizes itself and closes with a tap outside or Esc.
    enum Presentation { case sheet, popover }

    var group: MuscleGroup
    var record: MuscleTrainingRecord
    var presentation: Presentation = .sheet
    /// Nil on the group's own page, where the exercises are already open.
    var onViewExercises: (() -> Void)? = nil
    var onTrainAnyway: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 440

    var body: some View {
        switch presentation {
        case .sheet:
            // Scrolls only where large text is taller than a small phone.
            ScrollView {
                content(showsCancel: true)
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.top, 26)
                    .padding(.bottom, 12)
                    // Fit the sheet to its content: the part list is longer for Back than
                    // for Triceps.
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 + 20 }
            }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
                .presentationDetents([.height(height)])
                .presentationDragIndicator(.visible)
                .presentationBackground(DS.surface)
                .presentationCornerRadius(DS.Metric.sheetRadius)
        case .popover:
            // A popover hugs its content, so there is nothing to measure;
            // a tap outside replaces Cancel, and Esc does the same.
            content(showsCancel: false)
                .padding(20)
                .fixedSize(horizontal: false, vertical: true)
                .background {
                    Button("Close") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .frame(width: 0, height: 0)
                        .opacity(0)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
        }
    }

    private func content(showsCancel: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // The group, then its state, as on its card.
            Text(group.title)
                .trainFont(.page)
                .foregroundStyle(DS.silver)
                .accessibilityAddTraits(.isHeader)
            MuscleStateLabel(state: MuscleCardState(record.status), type: .body)
                .padding(.top, 3)

            Group {
                if record.mainParts.count > 1 || !record.sideNotes.isEmpty {
                    partList
                } else {
                    facts
                }
            }
            .padding(.top, 18)

            Text(message)
                .trainFont(.detail)
                .lineSpacing(3)
                .foregroundStyle(ProgressTone.text2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 18)

            if let onViewExercises, let onTrainAnyway {
                HStack(spacing: 9) {
                    TrainWideButton(title: String(localized: "View Exercises"), prominent: false) {
                        dismiss()
                        onViewExercises()
                    }
                    TrainWideButton(title: record.status == .partlyReady ? String(localized: "Train") : String(localized: "Train Anyway")) {
                        dismiss()
                        onTrainAnyway()
                    }
                }
                .padding(.top, 22)
            }

            if showsCancel {
                Button(onTrainAnyway == nil ? "Close" : "Cancel") { dismiss() }
                    .trainFont(.body, .semibold)
                    .foregroundStyle(ProgressTone.text2)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                    .padding(.top, 4)
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Single part

    private var facts: some View {
        VStack(alignment: .leading, spacing: 12) {
            fact(String(localized: "Last trained", comment: "Recovery sheet: label over the day a muscle group was last trained"),
                 lastTrained)
            fact(String(localized: "Estimated recovery target", comment: "Recovery sheet: label over the hours a muscle group needs in all, e.g. 48 hours"), RecoveryText.hours(record.recoveryTargetHours))
            fact(String(localized: "Estimated time left", comment: "Recovery sheet: label over the hours left until a muscle is recovered, e.g. 35 hours"),
                 record.hoursRemaining > 0
                 ? RecoveryText.hours(record.hoursRemaining)
                 : String(localized: "Ready", comment: "Recovery status"))
        }
    }

    /// "Yesterday · Trained 23 hours ago", or the day alone where the second
    /// half would only say "yesterday" again.
    private var lastTrained: String {
        let trained = record.lastTrainedAt
        let day = RecoveryText.day(trained, asLabel: true)
        if case .yesterday = RecoveryText.DayCase(trained), Date().timeIntervalSince(trained) >= 24 * 3600 { return day }
        return "\(day) · \(RecoveryText.trainedAgo(trained))"
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .trainFont(.detail)
                .foregroundStyle(ProgressTone.text2)
            Text(value)
                .trainFont(.body, .semibold, digits: true)
                .foregroundStyle(DS.silver)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - By part

    /// The parts a session for the group works, then any other recent load
    /// in the group.
    private var partList: some View {
        let byPart = Dictionary(uniqueKeysWithValues: record.parts.map { ($0.part, $0) })
        let others = record.parts.filter { !record.mainParts.contains($0.part) && $0.status != .ready }
        return VStack(alignment: .leading, spacing: 12) {
            Text("By muscle", comment: "Recovery sheet: over the list of the group's muscles")
                .trainFont(.detail)
                .foregroundStyle(ProgressTone.text2)
            ForEach(record.mainParts) { part in
                partRow(part, byPart[part])
            }
            ForEach(others) { entry in
                partRow(entry.part, entry)
            }
        }
    }

    private func partRow(_ part: MusclePart, _ entry: MusclePartRecord?) -> some View {
        let state = rowState(entry)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(part.title)
                    .trainFont(.body, .semibold)
                    .foregroundStyle(DS.silver)
                if let entry {
                    Text(detail(entry))
                        .trainFont(.small)
                        .foregroundStyle(ProgressTone.text2)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                MuscleStateLabel(state: state)
                if let entry, entry.isTired {
                    Text(RecoveryText.remaining(entry.hoursRemaining))
                        .trainFont(.small, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                }
            }
            .layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
    }

    /// "Helped today · Chest Press Machine +2".
    private func detail(_ entry: MusclePartRecord) -> String {
        guard let first = entry.exercises.first else { return RecoveryText.load(entry) }
        let exercises = entry.exercises.count > 1
            ? String(localized: "recovery.exercisesMore", defaultValue: "\(first) +\(entry.exercises.count - 1)",
                     comment: "Recovery sheet row: the first exercise that worked the muscle, then how many more (1 or more): Chest Press Machine +2")
            : first
        return "\(RecoveryText.load(entry)) · \(exercises)"
    }

    /// Helper-only load is shown as ready: it never holds the group back.
    private func rowState(_ entry: MusclePartRecord?) -> MuscleCardState {
        guard let entry, entry.isTired else { return .ready }
        return MuscleCardState(entry.status)
    }

    // MARK: - Message

    private var message: String {
        switch record.status {
        case .partlyReady:
            // Labels, with the parts as their titles and the day as a value
            // (2026-12-15), so no language has to fit a list or a day into
            // the middle of a sentence. One key, so a translation can still
            // put the parts in its own order.
            let tired = RecoveryText.list(record.tiredParts.map(\.part))
            let ready = RecoveryText.list(record.readyParts)
            let day = RecoveryText.day(record.lastTrainedAt)
            return String(localized: "Still recovering: \(tired). Last trained: \(day). Ready: \(ready). You can still train this group — go lighter on exercises that lean on the recovering muscles.",
                          comment: "Recovery sheet, group partly ready: the tired muscles as titles (“Front delts” or “Side delts, Rear delts”), the day they were trained (“Yesterday”, “Mon 21 Sep”), the ready muscles as titles")
        default:
            return String(localized: "You trained this muscle recently. Recovery time is only an estimate and can vary.")
        }
    }
}
