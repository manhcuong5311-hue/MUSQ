//
//  ExercisePickerView.swift
//  GymWorkout
//
//  Picks an exercise from the existing library: exercises that train the
//  current group first, then everything else. Search covers both. One the
//  health answers rule out stays in the list, last and saying so, as on the
//  group's page (2026-12-24: the sheet recommended it like the others).
//
//  On iPad it's a form sheet that opens ready to type, with the section
//  titles held at the top as the list scrolls under them.
//

import SwiftUI

struct ExercisePickerView: View {
    var group: MuscleGroup
    var title: String
    /// Names already in the group's list, marked rather than hidden.
    var alreadyAdded: Set<String> = []
    var onPick: (String) -> Void

    /// The presenting window's tier: the sheet's own is resolved inside.
    @Environment(\.dsLayout) private var layout

    var body: some View {
        PickerContent(group: group, title: title, alreadyAdded: alreadyAdded, onPick: onPick)
            .dsLayoutRoot()
            .background(DS.surface.ignoresSafeArea())
            // Outside the layout root: sized by the window it opens over.
            .dsSheetSizing(.form)
            // A form sheet on iPad isn't dragged down; the phone's still is.
            .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
            .presentationBackground(DS.surface)
            .presentationCornerRadius(DS.Metric.sheetRadius)
    }
}

/// The picker inside its sheet, where `dsLayout` is the sheet's own.
private struct PickerContent: View {
    var group: MuscleGroup
    var title: String
    var alreadyAdded: Set<String>
    var onPick: (String) -> Void

    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @State private var query = ""
    /// The lifts the health answers rule out, by name, with why: "Not
    /// advised with knee pain". Read once, as the sheet opens.
    @State private var cautions: [String: String] = [:]
    @FocusState private var searchFocused: Bool

    private func matches(_ exercise: Exercise) -> Bool { ExerciseSearch.finds(exercise, query) }

    private var recommended: [Exercise] {
        advisedFirst(ExerciseCatalog.exercises(for: group).filter(matches))
    }

    private var others: [Exercise] {
        let shown = Set(ExerciseCatalog.exercises(for: group).map(\.name))
        return advisedFirst(SampleData.exercises.filter { !shown.contains($0.name) && matches($0) })
    }

    private func advisedFirst(_ exercises: [Exercise]) -> [Exercise] {
        guard !cautions.isEmpty else { return exercises }
        return exercises.filter { cautions[$0.name] == nil } + exercises.filter { cautions[$0.name] != nil }
    }

    /// The sheet's side margin: the phone's gutter, or the tier's.
    private var gutter: CGFloat { layout.isRegular ? layout.gutter : DS.Metric.gutter }

    var body: some View {
        let regular = layout.isRegular
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .trainFont(.page)
                        .foregroundStyle(DS.silver)
                        .accessibilityAddTraits(.isHeader)
                    Text(group.title)
                        .trainFont(.body)
                        .foregroundStyle(ProgressTone.text2)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .trainFont(.body, .semibold)
                    .fixedSize()
                    .foregroundStyle(DS.silver)
                    .buttonStyle(.plain)
                    .applying(DS.isPad) { close in
                        close
                            .keyboardShortcut(.cancelAction)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .dsHover(.highlight)
                            .padding(.horizontal, -10)
                    }
            }
            .padding(.horizontal, gutter)
            .padding(.top, regular ? 28 : 24)

            searchField
                .padding(.horizontal, gutter)
                .padding(.top, 16)

            ScrollView(showsIndicators: false) {
                // Held headers only where the list is long enough to lose
                // its place in; the phone keeps them scrolling away.
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: regular ? [.sectionHeaders] : []) {
                    if !recommended.isEmpty {
                        section(String(localized: "Recommended for \(group.title)",
                                       comment: "Exercise picker: heading over the exercises that train the muscle group named, e.g. Recommended for Chest"), recommended)
                    }
                    if !others.isEmpty {
                        section(String(localized: "All exercises", comment: "Exercise picker: heading over the rest of the library"), others)
                    }
                    if recommended.isEmpty && others.isEmpty {
                        Text("No exercises match “\(query)”.")
                            .trainFont(.body)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(ProgressTone.text2)
                            .padding(.top, 30)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, gutter)
                .padding(.bottom, 30)
            }
            .padding(.top, 6)
        }
        .modifier(SearchFocusOnOpen(enabled: regular, focus: $searchFocused))
        .onAppear {
            cautions = Dictionary(SampleData.exercises.compactMap { exercise in
                store.safety.concerns(for: exercise.name).first.map { (exercise.name, $0.notAdvised) }
            }, uniquingKeysWith: { first, _ in first })
        }
    }

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .trainFont(.body)
                .foregroundStyle(ProgressTone.text2)
            TextField("", text: $query,
                      prompt: Text("Search exercises").foregroundStyle(ProgressTone.text3))
                .focused($searchFocused)
                .trainFont(.body)
                .foregroundStyle(DS.silver)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(DS.surfaceDim))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
            .strokeBorder(DS.silver.opacity(0.07), lineWidth: 1))
    }

    private func section(_ title: String, _ exercises: [Exercise]) -> some View {
        Section {
            ForEach(exercises) { exercise in
                Button {
                    onPick(exercise.name)
                    dismiss()
                } label: {
                    pickerRow(exercise)
                }
                .buttonStyle(.plain)
                // Already in the list: a second one would split its sets.
                .disabled(alreadyAdded.contains(exercise.name))
            }
        } header: {
            TrainHeading(title)
                .padding(.top, 20)
                .padding(.bottom, 6)
                .frame(maxWidth: layout.isRegular ? .infinity : nil, alignment: .leading)
                // A held header covers the rows passing under it.
                .background(layout.isRegular ? DS.surface : .clear)
        }
    }

    private func pickerRow(_ exercise: Exercise) -> some View {
        let role = ExerciseCatalog.role(of: group, in: exercise)
        let regular = layout.isRegular
        let thumb: CGFloat = regular ? 56 : 46
        let radius: CGFloat = regular ? 13 : 11
        return HStack(spacing: regular ? 14 : 12) {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(DS.surfaceDim)
                .frame(width: thumb, height: thumb)
                .overlay(RenderSlot(id: exercise.slotID)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous)))

            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .trainFont(.title)
                    .foregroundStyle(DS.silver)
                Text(exercise.sentenceMeta)
                    .trainFont(.detail)
                    .foregroundStyle(ProgressTone.text2)
                if let caution = cautions[exercise.name] {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "exclamationmark.triangle")
                            .goalFont(layout.value(9, 9.5), .semibold)
                        Text(caution)
                            .trainFont(.small)
                    }
                    .foregroundStyle(ProgressTone.text2)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 6)

            if alreadyAdded.contains(exercise.name) {
                tag(String(localized: "exercise.tag.added", defaultValue: "Added", comment: "Exercise picker tag: already in the list"))
            } else if let role {
                tag(role == .primary ? ActivationRank.primary.title : ActivationRank.secondary.title)
            }
        }
        .padding(.vertical, regular ? 11 : 9)
        .overlay(alignment: .bottom) { Hairline(opacity: 0.06) }
        .contentShape(Rectangle())
        .dsHover(.highlight, radius: 12)
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .trainFont(.small, .semibold)
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(DS.silver.opacity(0.07)))
    }
}

/// Opens the iPad picker with the cursor in the search field, so typing
/// starts at once — with a hardware keyboard the usual way in.
private struct SearchFocusOnOpen: ViewModifier {
    var enabled: Bool
    var focus: FocusState<Bool>.Binding

    func body(content: Content) -> some View {
        if enabled {
            content.defaultFocus(focus, true)
        } else {
            content
        }
    }
}

extension View {
    /// Applies `transform` only when `condition` holds. For conditions fixed
    /// for the run (the device), so the view's identity never flips.
    @ViewBuilder
    fileprivate func applying<V: View>(_ condition: Bool, _ transform: (Self) -> V) -> some View {
        if condition { transform(self) } else { self }
    }
}
