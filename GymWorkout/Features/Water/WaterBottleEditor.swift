//
//  WaterBottleEditor.swift
//  GymWorkout
//
//  A bottle's editor (2026-11-29, the bottle shelf), light and simple: its
//  name (empty keeps its style's name), its size on a slider from 100 ml to
//  2 L in 50s with five quick sizes, and its style, each change shown at
//  once on the bottle at the top. Save puts it on the shelf (`DailyStore`);
//  Delete, for a bottle already there and never the last, takes it off after
//  a confirm, and the water logged with it stays logged. Opened from the
//  shelf's tiles and its "Add bottle" tile, and from the quick log's "Save
//  bottle".
//
//  2026-12-24: bottles are drawn in ink, so they have no colour to pick any
//  more; the one a member picked before stays saved (`WaterBottle.tint`).
//

import SwiftUI

struct WaterBottleEditor: View {
    let edit: WaterBottleEdit

    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: WaterBottle
    @State private var confirmsDelete = false
    @FocusState private var naming: Bool

    init(edit: WaterBottleEdit) {
        self.edit = edit
        _draft = State(initialValue: edit.bottle)
    }

    var body: some View {
        NavigationStack {
            List {
                preview
                nameSection
                sizeSection
                styleSection
                if canDelete { deleteSection }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(14)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .dsReadable(DS.Layout.columnWidth)
            .background(DS.ink.ignoresSafeArea())
            .navigationTitle(edit.isNew
                             ? String(localized: "New bottle", comment: "Water bottle editor's title, making a new bottle")
                             : String(localized: "Edit bottle", comment: "Water bottle editor's title, changing one of the member's bottles"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Save")) { save() }
                        .fontWeight(.semibold)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button {
                        naming = false
                    } label: {
                        Image(systemName: "keyboard.chevron.compact.down")
                    }
                    .accessibilityLabel(String(localized: "Hide keyboard"))
                }
            }
        }
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    // MARK: Sections

    /// The bottle as it will look on the shelf, following every change.
    private var preview: some View {
        Section {
            VStack(spacing: 12) {
                WaterBottleGlyph(style: draft.style)
                    .foregroundStyle(DS.silver)
                    .frame(width: 50, height: 50)
                    .frame(width: 92, height: 92)
                    .background(Circle().fill(DS.surfaceRaised))
                VStack(spacing: 3) {
                    Text(draft.displayName)
                        .goalFont(20, .bold)
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(DailyStore.litres(draft.ml))
                        .goalFont(15, .medium, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .contentTransition(.numericText())
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .animation(.snappy(duration: 0.25), value: draft)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WaterShelfText.spoken(draft))
        }
    }

    private var nameSection: some View {
        Section {
            TextField(String(localized: "Name"), text: $draft.name, prompt: Text(draft.style.title))
                .goalFont(17)
                .foregroundStyle(DS.silver)
                .focused($naming)
                .submitLabel(.done)
                .onSubmit { naming = false }
                .onChange(of: draft.name) { _, name in
                    if name.count > WaterBottle.nameLimit { draft.name = String(name.prefix(WaterBottle.nameLimit)) }
                }
                .frame(minHeight: 54)
                .sheetRow(leading: 16)
        } header: {
            SheetHeading(String(localized: "Name"))
        }
    }

    /// The slider runs 100 ml–2 L; a smaller bottle from earlier builds
    /// (`WaterBottle.sizeRange`) shows its own size above it, with the
    /// slider at its start, and keeps it until the slider moves.
    private var sizeSection: some View {
        let range = WaterBottle.editorSizes
        let parts = WaterShelfText.parts(draft.ml)
        return Section {
            VStack(alignment: .leading, spacing: 10) {
                ProgressFigure(parts.value, small: " " + parts.unit)
                    .text(size: 28 * typeSize.goalScale, small: 16 * typeSize.goalScale)
                    .monospacedDigit()
                    .lineLimit(1)
                SheetSlider(value: $draft.ml, range: range, step: WaterBottle.sizeStep, title: Self.sizeTitle,
                            spoken: DailyStore.litres(draft.ml))
                HStack(spacing: 7) {
                    ForEach(WaterBottle.quickSizes, id: \.self) { size in
                        quickSize(size)
                    }
                }
            }
            .padding(16)
            .listRowInsets(EdgeInsets())
            .listRowBackground(DS.surfaceRaised)
        } header: {
            SheetHeading(Self.sizeTitle)
        }
    }

    private func quickSize(_ size: Int) -> some View {
        let isOn = draft.ml == size
        return Button {
            withAnimation(.snappy(duration: 0.2)) { draft.ml = size }
        } label: {
            Text(size.formatted())
                .goalFont(14.5, .semibold, digits: true)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(isOn ? DS.ink : DS.silver)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Capsule().fill(isOn ? DS.silver : ProgressTone.track))
                .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight)
        .accessibilityLabel(DailyStore.litres(size))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var styleSection: some View {
        Section {
            HStack(spacing: 6) {
                ForEach(WaterBottle.Style.allCases) { style in
                    let isOn = draft.style == style
                    let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { draft.style = style }
                    } label: {
                        WaterBottleGlyph(style: style)
                            .foregroundStyle(isOn ? DS.ink : DS.silver)
                            .frame(width: 26, height: 26)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(shape.fill(isOn ? DS.silver : ProgressTone.track))
                            .contentShape(shape)
                    }
                    .buttonStyle(ProgressPress())
                    .dsHover(.highlight, radius: 14)
                    .accessibilityLabel(style.title)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .padding(12)
            .listRowInsets(EdgeInsets())
            .listRowBackground(DS.surfaceRaised)
        } header: {
            SheetHeading(String(localized: "water.bottle.style", defaultValue: "Style",
                                comment: "Water bottle editor: the heading over the bottle's kinds to pick from (glass, bottle, tumbler…); the one picked is named beside it"),
                         end: draft.style.title)
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                naming = false
                confirmsDelete = true
            } label: {
                Text("Delete bottle", comment: "Water bottle editor: takes the bottle off the shelf (asks first)")
                    .goalFont(16, .semibold)
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
            .sheetRow(leading: 16)
            // On the button, so on iPad it points at it.
            .confirmationDialog(String(localized: "Delete \(edit.bottle.displayName)?",
                                       comment: "Water bottle editor: asks before deleting a bottle: Delete Gym bottle?"),
                                isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button(String(localized: "Delete"), role: .destructive) {
                    daily.deleteBottle(id: edit.bottle.id)
                    dismiss()
                }
                Button(String(localized: "Cancel"), role: .cancel) {}
            } message: {
                Text("Water you logged with it stays in your log.",
                     comment: "Water bottle editor: deleting a bottle keeps the water already logged with it")
            }
        }
    }

    // MARK: Pieces

    /// A bottle on the shelf, never the last one.
    private var canDelete: Bool {
        !edit.isNew && daily.waterBottles.count > 1 && daily.bottle(id: edit.bottle.id) != nil
    }

    private static var sizeTitle: String {
        String(localized: "water.bottle.size", defaultValue: "Size",
               comment: "Water bottle editor: the slider for the bottle's size, for VoiceOver")
    }

    /// Saves the draft: its name trimmed (empty keeps the style's), its
    /// size inside what a bottle can hold (`WaterBottle.sizeRange`); a new
    /// bottle goes at the end of the shelf.
    private func save() {
        var bottle = draft
        bottle.name = bottle.name.trimmingCharacters(in: .whitespacesAndNewlines)
        bottle.ml = WaterBottle.clampedSize(bottle.ml)
        if edit.isNew || daily.bottle(id: bottle.id) == nil {
            daily.addBottle(bottle)
        } else {
            daily.updateBottle(bottle)
        }
        dismiss()
    }
}

// MARK: - Previews

private struct WaterBottleEditorPreview: View {
    var isNew: Bool
    @State private var daily = DailyStore(fileURL: URL.temporaryDirectory.appending(path: "bottle-editor-preview-daily.json"))

    var body: some View {
        let edit = isNew ? WaterBottleEdit.new(among: daily.waterBottles)
                         : WaterBottleEdit(bottle: daily.defaultBottle, isNew: false)
        WaterBottleEditor(edit: edit)
            .environment(daily)
    }
}

#Preview("Bottle editor · new") {
    WaterBottleEditorPreview(isNew: true)
}

#Preview("Bottle editor · edit · dark") {
    WaterBottleEditorPreview(isNew: false)
        .preferredColorScheme(.dark)
}
