//
//  TodayArrange.swift
//  GymWorkout
//
//  The day's list, edited (2026-12-24, the owner: "action này có thể thêm
//  bớt chỉnh trước sau là được"): a minus takes an action off, a plus puts
//  one on, the handle drags it to its place. The numbers at the top of
//  Today and the line under them are two groups; the member's own actions
//  are made here too (`OwnTaskSheet`).
//
//  Every change is saved as it's made and counts from today on
//  (`DayRoutine`). Nothing here is lost by taking it off: it waits under
//  "Add".
//

import SwiftUI

struct TodayArrangeSheet: View {
    /// Opens on what can be added.
    var adding = false

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var editing: OwnTaskEdit?
    @State private var showsReminders = false
    @State private var asksReset = false

    private static let addID = "today.arrange.add"

    var body: some View {
        let routine = daily.routine
        VStack(spacing: 0) {
            header
            ScrollViewReader { reader in
                List {
                    if !routine.rings.isEmpty {
                        Section {
                            ForEach(routine.rings) { ring in
                                row(ring.title, take: { edit { $0.remove(ring, on: $1) } }) {
                                    StyledSymbol(name: ring.symbol, size: 19)
                                }
                            }
                            .onMove { from, to in
                                var rings = routine.rings
                                rings.move(fromOffsets: from, toOffset: to)
                                daily.editRoutine { routine, _ in routine.reorder(rings) }
                            }
                        } header: {
                            heading(String(localized: "All day", comment: "Today's list, edited: the group of numbers that run all day (calories, water, steps)"))
                        }
                    }
                    if !routine.line.isEmpty {
                        Section {
                            ForEach(routine.line) { task in
                                row(routine.title(of: task) ?? "", opens: opens(task), take: { edit { $0.remove(task, on: $1) } }) {
                                    TaskGlyph(task: task, symbol: routine.symbol(of: task))
                                }
                            }
                            .onMove { from, to in
                                var line = routine.line
                                line.move(fromOffsets: from, toOffset: to)
                                daily.editRoutine { routine, _ in routine.reorder(line) }
                            }
                        } header: {
                            heading(String(localized: "In order", comment: "Today's list, edited: the group of actions done one after another through the day"))
                        }
                    }
                    Section {
                        ForEach(routine.ringsAside) { ring in
                            addRow(ring.title, put: { edit { $0.add(ring, on: $1) } }) {
                                StyledSymbol(name: ring.symbol, size: 19)
                            }
                        }
                        ForEach(routine.tasksAside) { task in
                            addRow(routine.title(of: task) ?? "", opens: opens(task), put: { edit { $0.add(task, on: $1) } }) {
                                TaskGlyph(task: task, symbol: routine.symbol(of: task))
                            }
                        }
                        if routine.canAddOwn {
                            addRow(String(localized: "Your own action", comment: "Today's list, edited: the row that makes an action of the member's own, with a name and a symbol"),
                                   put: { editing = .new }) {
                                Image(systemName: "pencil").font(.system(size: 19, weight: .semibold))
                            }
                        }
                    } header: {
                        heading(String(localized: "Add", comment: "Journey row button: add a walk"))
                            .id(Self.addID)
                    } footer: {
                        if !routine.canAddOwn {
                            note(String(localized: "Up to \(OwnTask.maxCount) actions of your own. Delete one to add another.",
                                        comment: "Today's list, edited: the most actions of one's own a member can make"))
                        }
                    }
                    Section {
                        Button { showsReminders = true } label: {
                            HStack {
                                Text("Reminders", comment: "Today section")
                                    .goalFont(16, .semibold)
                                    .foregroundStyle(DS.silver)
                                Spacer(minLength: 8)
                                ProgressChevron(size: 13)
                            }
                            .padding(.leading, 10)
                            .frame(minHeight: Self.rowHeight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .rowGround()
                        if !routine.isStandard {
                            Button { asksReset = true } label: {
                                Text("Back to the standard list", comment: "Today's list, edited: puts back the actions and the order a new member has")
                                    .goalFont(16, .semibold)
                                    .foregroundStyle(DS.silver)
                                    .padding(.leading, 10)
                                    .frame(maxWidth: .infinity, minHeight: Self.rowHeight, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .rowGround()
                            .confirmationDialog(String(localized: "Back to the standard list?", comment: "Asks before Today's list goes back to what a new member has"),
                                                isPresented: $asksReset, titleVisibility: .visible) {
                                Button(String(localized: "Back to the standard list", comment: "Today's list, edited: puts back the actions and the order a new member has")) {
                                    edit { $0.reset(on: $1) }
                                }
                                Button(String(localized: "Cancel"), role: .cancel) {}
                            } message: {
                                Text("Your own actions stay under Add.", comment: "Under the question before Today's list goes back to the standard one; Add is the group on the same page")
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .listSectionSpacing(14)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, Self.rowHeight)
                // Always ready to drag: the handles show by themselves.
                .environment(\.editMode, .constant(.active))
                .onAppear {
                    if adding { reader.scrollTo(Self.addID, anchor: .top) }
                }
                // Rows fade out under the title instead of being cut.
                .overlay(alignment: .top) {
                    LinearGradient(colors: [DS.ink, DS.ink.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 14)
                        .allowsHitTesting(false)
                }
            }
        }
        .dsReadable(DS.Layout.columnWidth)
        .background(DS.ink.ignoresSafeArea())
        .sheet(item: $editing) { edit in
            OwnTaskSheet(edit: edit)
                .environment(daily)
        }
        .sheet(isPresented: $showsReminders) {
            RemindersSheet(recommended: DailyStore.waterTarget(for: store.profile))
                .environment(daily)
        }
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    private static let rowHeight: CGFloat = 54

    private func edit(_ change: @escaping (inout DayRoutine, String) -> Void) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { daily.editRoutine(change) }
    }

    private var header: some View {
        SheetTitleBar(title: String(localized: "Actions for the day", comment: "Title of the page where Today's list is edited"),
                      button: String(localized: "Done")) { dismiss() }
    }

    private func heading(_ text: String) -> some View {
        Text(verbatim: text)
            .goalFont(14, .semibold)
            .foregroundStyle(ProgressTone.text2)
            .textCase(nil)
    }

    private func note(_ text: String) -> some View {
        Text(verbatim: text)
            .goalFont(12.5)
            .foregroundStyle(ProgressTone.text2)
    }

    // MARK: Rows

    /// One of the member's own opens to be renamed or deleted.
    private func opens(_ task: DayTask) -> (() -> Void)? {
        guard case .own(let id) = task, let own = daily.routine.ownTask(id) else { return nil }
        return { editing = .existing(own) }
    }

    private func row(_ title: String, opens: (() -> Void)? = nil, take: @escaping () -> Void,
                     @ViewBuilder glyph: () -> some View) -> some View {
        HStack(spacing: 0) {
            Button(action: take) {
                RowSign(symbol: "minus", isFilled: false)
            }
            .buttonStyle(ProgressPress())
            .accessibilityLabel(String(localized: "Take \(title) off the list", comment: "VoiceOver, editing Today's list: the minus before an action: Take Weigh-in off the list"))
            // The name is read first: the system's handle is named after it.
            .accessibilitySortPriority(-1)
            words(title, opens: opens, glyph: glyph)
        }
        .rowGround()
    }

    private func addRow(_ title: String, opens: (() -> Void)? = nil, put: @escaping () -> Void,
                        @ViewBuilder glyph: () -> some View) -> some View {
        HStack(spacing: 0) {
            Button(action: put) {
                RowSign(symbol: "plus", isFilled: true)
            }
            .buttonStyle(ProgressPress())
            .accessibilityLabel(String(localized: "Add \(title)"))
            words(title, opens: opens ?? put, glyph: glyph)
        }
        .rowGround()
    }

    private func words(_ title: String, opens: (() -> Void)?, @ViewBuilder glyph: () -> some View) -> some View {
        let label = HStack(spacing: 14) {
            glyph()
                .foregroundStyle(DS.silver)
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)
            Text(verbatim: title)
                .goalFont(16, .semibold)
                .foregroundStyle(DS.silver)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 4)
        }
        .frame(minHeight: Self.rowHeight)
        .contentShape(Rectangle())
        return Group {
            if let opens {
                Button(action: opens) { label }.buttonStyle(ProgressPress())
            } else {
                label
            }
        }
    }
}

private extension View {
    func rowGround() -> some View {
        listRowBackground(DS.surfaceRaised)
            .listRowInsets(EdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 14))
            .listRowSeparatorTint(ProgressTone.hairline)
    }
}

/// The round minus or plus before a row.
private struct RowSign: View {
    let symbol: String
    let isFilled: Bool

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .heavy))
            .foregroundStyle(isFilled ? DS.ink : DS.silver)
            .frame(width: 26, height: 26)
            .background(Circle().fill(isFilled ? AnyShapeStyle(DS.silver) : AnyShapeStyle(ProgressTone.track)))
            .frame(width: 46, height: 46)
            .contentShape(Rectangle())
    }
}

/// An action's symbol: the app's drawn icon, or the member's own pick.
private struct TaskGlyph: View {
    let task: DayTask
    let symbol: String

    var body: some View {
        if case .own = task {
            Image(systemName: symbol).font(.system(size: 19, weight: .semibold))
        } else {
            StyledSymbol(name: symbol, size: 19)
        }
    }
}

// MARK: - One of the member's own

enum OwnTaskEdit: Identifiable {
    case new
    case existing(OwnTask)

    var id: String {
        switch self {
        case .new: return "new"
        case .existing(let task): return task.id.uuidString
        }
    }
}

/// A name and a symbol for an action of the member's own.
struct OwnTaskSheet: View {
    let edit: OwnTaskEdit

    @Environment(DailyStore.self) private var daily
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @State private var name: String
    @State private var symbol: String
    @State private var asksDelete = false
    @FocusState private var types: Bool

    init(edit: OwnTaskEdit) {
        self.edit = edit
        if case .existing(let task) = edit {
            _name = State(initialValue: task.name)
            _symbol = State(initialValue: task.symbol)
        } else {
            _name = State(initialValue: "")
            _symbol = State(initialValue: OwnTask.symbols[0])
        }
    }

    private var existing: OwnTask? {
        if case .existing(let task) = edit { return task }
        return nil
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitleBar(title: existing == nil
                          ? String(localized: "New action", comment: "Title of the page that makes an action of the member's own for Today's list")
                          : String(localized: "Your own action", comment: "Today's list, edited: the row that makes an action of the member's own, with a name and a symbol"),
                          button: existing == nil ? String(localized: "Add") : String(localized: "Save"),
                          isOn: !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, action: save)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    TextField(String(localized: "Name"), text: $name,
                              prompt: Text("e.g. Read for 10 minutes", comment: "In the empty name field of a member's own action for Today's list: an example").foregroundStyle(ProgressTone.text3))
                        .goalFont(18, .semibold)
                        .foregroundStyle(DS.silver)
                        .submitLabel(.done)
                        .focused($types)
                        .onSubmit(save)
                        .onChange(of: name) { _, now in
                            if now.count > OwnTask.nameLimit { name = String(now.prefix(OwnTask.nameLimit)) }
                        }
                        .padding(.horizontal, 18)
                        .frame(minHeight: 58)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surfaceRaised))
                        .contentShape(Rectangle())
                        .onTapGesture { types = true }
                    symbols
                    Text("Tap the circle when it's done, once a day", comment: "Under a member's own action for Today's list: how it is ticked")
                        .goalFont(13)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 6)
                    if existing != nil {
                        Button(role: .destructive) { asksDelete = true } label: {
                            Text("Delete")
                                .goalFont(16, .semibold)
                                .foregroundStyle(Color(uiColor: .systemRed))
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surfaceRaised))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(ProgressPress())
                        .padding(.top, 8)
                        .confirmationDialog(String(localized: "Delete this action?", comment: "Asks before one of the member's own actions is deleted from Today"),
                                            isPresented: $asksDelete, titleVisibility: .visible) {
                            Button(String(localized: "Delete"), role: .destructive, action: delete)
                            Button(String(localized: "Cancel"), role: .cancel) {}
                        } message: {
                            Text("To stop for a while, take it off the list instead.", comment: "Under the question before one of the member's own actions is deleted: taking it off keeps it under Add")
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .dsReadable(DS.Layout.formWidth)
        .background(DS.ink.ignoresSafeArea())
        .onAppear { if existing == nil { types = true } }
        .tint(DS.silver)
        .dsLayoutRoot()
        .dsSheetSizing(.form)
        .presentationDetents(layout.isRegular ? [.large] : [.fraction(0.72), .large])
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    private var symbols: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 14) {
            ForEach(OwnTask.symbols, id: \.self) { name in
                let isOn = name == symbol
                Button { symbol = name } label: {
                    Image(systemName: name)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isOn ? DS.ink : DS.silver)
                        .frame(width: 50, height: 50)
                        .background(Circle().fill(isOn ? AnyShapeStyle(DS.silver) : AnyShapeStyle(ProgressTone.track)))
                        .contentShape(Circle())
                }
                .buttonStyle(ProgressPress())
                .accessibilityLabel(Self.spoken(name))
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surfaceRaised))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(localized: "Choose a symbol", comment: "VoiceOver: the grid of symbols for a member's own action"))
        .sensoryFeedback(.selection, trigger: symbol)
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        withAnimation {
            daily.editRoutine { routine, today in
                if var task = existing {
                    task.name = name
                    task.symbol = symbol
                    routine.update(task)
                } else {
                    routine.add(OwnTask(name: name, symbol: symbol), on: today)
                }
            }
        }
        dismiss()
    }

    private func delete() {
        if let existing { withAnimation { daily.deleteOwnTask(existing.id) } }
        dismiss()
    }

    /// What each symbol shows, for VoiceOver.
    private static func spoken(_ symbol: String) -> String {
        switch symbol {
        case "star.fill": return String(localized: "Star", comment: "VoiceOver: a symbol for a member's own action")
        case "book.fill": return String(localized: "Book", comment: "VoiceOver: a symbol for a member's own action")
        case "heart.fill": return String(localized: "Heart", comment: "VoiceOver: a symbol for a member's own action")
        case "leaf.fill": return String(localized: "Leaf", comment: "VoiceOver: a symbol for a member's own action")
        case "cup.and.saucer.fill": return String(localized: "Cup", comment: "VoiceOver: a symbol for a member's own action")
        case "timer": return String(localized: "Timer", comment: "VoiceOver: a symbol for a member's own action")
        case "figure.mind.and.body": return String(localized: "Meditation", comment: "VoiceOver: a symbol for a member's own action")
        case "pencil": return String(localized: "Pencil", comment: "VoiceOver: a symbol for a member's own action")
        case "music.note": return String(localized: "Music", comment: "VoiceOver: a symbol for a member's own action")
        case "house.fill": return String(localized: "House", comment: "VoiceOver: a symbol for a member's own action")
        default: return symbol
        }
    }
}
