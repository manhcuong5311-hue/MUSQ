//
//  WaterBottleEditor.swift
//  GymWorkout
//
//  A bottle's editor (2026-11-29, the bottle shelf), light and simple: its
//  name (empty keeps its style's name), its size on a slider from 100 ml to
//  2 L in 50s with five quick sizes, its style and its colour, each change
//  shown at once on the bottle at the top. Save puts it on the shelf
//  (`DailyStore`); Delete, for a bottle already there and never the last,
//  takes it off after a confirm, and the water logged with it stays logged.
//  Opened from the shelf's tiles and its "Add bottle" tile, and from the
//  quick log's "Save … as a bottle".
//

import SwiftUI

struct WaterBottleEditor: View {
    let edit: WaterBottleEdit

    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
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
                colorSection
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
        .background(DS.ink.ignoresSafeArea())
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    // MARK: Sections

    /// The bottle as it will look on the shelf, following every change.
    private var preview: some View {
        let tint = draft.tint.color
        return Section {
            VStack(spacing: 12) {
                WaterBottleGlyph(style: draft.style)
                    .foregroundStyle(tint)
                    .frame(width: 50, height: 50)
                    .frame(width: 92, height: 92)
                    .background(Circle().fill(tint.opacity(0.14)))
                VStack(spacing: 2) {
                    Text(draft.displayName)
                        .font(.ui(19, .bold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(DailyStore.litres(draft.ml))
                        .font(.ui(14, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver.opacity(0.6))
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
                .font(.ui(16))
                .foregroundStyle(DS.silver)
                .focused($naming)
                .submitLabel(.done)
                .onSubmit { naming = false }
                .onChange(of: draft.name) { _, name in
                    if name.count > WaterBottle.nameLimit { draft.name = String(name.prefix(WaterBottle.nameLimit)) }
                }
                .frame(minHeight: 30)
                .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "NAME"))
        }
    }

    /// The slider runs 100 ml–2 L; a smaller bottle from earlier builds
    /// (`WaterBottle.sizeRange`) shows its own size above it, with the
    /// slider at its start, and keeps it until the slider moves.
    private var sizeSection: some View {
        let range = WaterBottle.editorSizes
        let parts = Self.parts(draft.ml)
        return Section {
            VStack(alignment: .leading, spacing: 14) {
                BigValue(value: parts.value, unit: parts.unit, size: 28)
                Slider(value: Binding(get: { Double(min(max(draft.ml, range.lowerBound), range.upperBound)) },
                                      set: { draft.ml = Int(($0 / Double(WaterBottle.sizeStep)).rounded()) * WaterBottle.sizeStep }),
                       in: Double(range.lowerBound)...Double(range.upperBound), step: Double(WaterBottle.sizeStep)) {
                    Text(Self.sizeTitle)
                } minimumValueLabel: {
                    Text(DailyStore.litres(range.lowerBound))
                        .font(.ui(12, .medium))
                        .foregroundStyle(DS.silver.opacity(0.55))
                } maximumValueLabel: {
                    Text(DailyStore.litres(range.upperBound))
                        .font(.ui(12, .medium))
                        .foregroundStyle(DS.silver.opacity(0.55))
                }
                .tint(DS.silver)
                .accessibilityLabel(Self.sizeTitle)
                .accessibilityValue(DailyStore.litres(draft.ml))
                HStack(spacing: 8) {
                    ForEach(WaterBottle.quickSizes, id: \.self) { size in
                        quickSize(size)
                    }
                }
            }
            .padding(.vertical, 8)
            .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "water.bottle.header.size", defaultValue: "SIZE",
                          comment: "Water bottle editor: the section with the bottle's size"))
        }
    }

    private func quickSize(_ size: Int) -> some View {
        let isOn = draft.ml == size
        return Button {
            withAnimation(.snappy(duration: 0.2)) { draft.ml = size }
        } label: {
            Text(size.formatted())
                .font(.ui(14, .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isOn ? DS.ink : DS.silver)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(Capsule().fill(isOn ? DS.silver : DS.silver.opacity(0.07)))
                .overlay(Capsule().strokeBorder(DS.silver.opacity(isOn ? 0 : 0.10), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel(DailyStore.litres(size))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var styleSection: some View {
        let tint = draft.tint.color
        return Section {
            HStack(spacing: 6) {
                ForEach(WaterBottle.Style.allCases) { style in
                    let isOn = draft.style == style
                    let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { draft.style = style }
                    } label: {
                        WaterBottleGlyph(style: style)
                            .foregroundStyle(isOn ? tint : DS.silver.opacity(0.7))
                            .frame(width: 26, height: 26)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(shape.fill(isOn ? tint.opacity(0.16) : DS.silver.opacity(0.05)))
                            .overlay(shape.strokeBorder(isOn ? tint.opacity(0.7) : Color.clear, lineWidth: 1.5))
                            .contentShape(shape)
                    }
                    .buttonStyle(.plain)
                    .dsHover(.highlight, radius: 12)
                    .accessibilityLabel(style.title)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .padding(.vertical, 6)
            .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "water.bottle.header.style", defaultValue: "STYLE",
                          comment: "Water bottle editor: the section with the bottle's style (glass, bottle, tumbler…)"),
                   trailing: draft.style.title)
        }
    }

    private var colorSection: some View {
        Section {
            HStack(spacing: 0) {
                ForEach(WaterBottle.Tint.allCases) { tint in
                    let isOn = draft.tint == tint
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { draft.tint = tint }
                    } label: {
                        Circle()
                            .fill(tint.color)
                            .frame(width: 30, height: 30)
                            .padding(4)
                            .overlay(Circle().strokeBorder(isOn ? DS.silver : Color.clear, lineWidth: 2))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tint.title)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
            .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "water.bottle.header.color", defaultValue: "COLOR",
                          comment: "Water bottle editor: the section with the bottle's colour"),
                   trailing: draft.tint.title)
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                naming = false
                confirmsDelete = true
            } label: {
                Text("Delete bottle", comment: "Water bottle editor: takes the bottle off the shelf (asks first)")
                    .font(.ui(15, .semibold))
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .listRowBackground(DS.surface)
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

    /// "750" "ml", "1.25" "L".
    private static func parts(_ ml: Int) -> (value: String, unit: String) {
        if ml < 1_000 {
            return (ml.formatted(), String(localized: "ml", comment: "Unit: millilitres, beside a water amount (750 ml)"))
        }
        return ((Double(ml) / 1_000).formatted(.number.precision(.fractionLength(0...2))),
                String(localized: "L", comment: "Unit: litres, beside a water amount (1.25 L)"))
    }

    /// A section's mono title, with what's chosen on its right.
    private func header(_ title: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.mono(10.5, .semibold))
                .trackingEm(0.10, size: 10.5)
                .foregroundStyle(DS.silver.opacity(0.6))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(.ui(13, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.7))
            }
        }
        .textCase(nil)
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
