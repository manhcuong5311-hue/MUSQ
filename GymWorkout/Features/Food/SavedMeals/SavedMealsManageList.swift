//
//  SavedMealsManageList.swift
//  GymWorkout
//
//  My meals as a list (2026-11-29), opened by Edit over the quick log's
//  row: each saved meal with its photo, name, amount and energy and its
//  usual meal; drag one by its handle to change the order (the row's order
//  when no suggestion leads), tap one to change it in the editor, delete
//  one after a confirm (the meals logged from it stay in the log). "Save a
//  meal" under them while there's room. Light and simple, like the bottle
//  editor's sheet.
//

import SwiftUI

struct SavedMealsManageList: View {
    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @State private var edit: SavedMealEdit?
    /// Asked before deleting.
    @State private var deleting: SavedMeal?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if daily.savedMeals.isEmpty {
                        Text("No saved meals yet.", comment: "My meals list with nothing saved")
                            .font(.ui(14))
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .padding(.vertical, 4)
                            .listRowBackground(DS.surface)
                    }
                    ForEach(daily.savedMeals) { meal in
                        row(meal)
                            // On the row, so on iOS 26 the question points
                            // at the meal it's about (from the list it
                            // pointed at the top row).
                            .confirmationDialog(String(localized: "Delete \(meal.displayName)?",
                                                       comment: "My meals editor: asks before deleting a saved meal: Delete Beef pho?"),
                                                isPresented: Binding(get: { deleting?.id == meal.id },
                                                                     set: { if !$0 { deleting = nil } }),
                                                titleVisibility: .visible) {
                                Button(String(localized: "Delete"), role: .destructive) {
                                    withAnimation { daily.deleteSavedMeal(id: meal.id) }
                                }
                                Button(String(localized: "Cancel"), role: .cancel) {}
                            } message: {
                                Text("Meals you logged with it stay in your log.",
                                     comment: "My meals editor: deleting a saved meal keeps the meals already logged from it")
                            }
                    }
                    // No `.onDelete`: its red minus, then its Delete, then the
                    // question was three taps, and the question never stayed
                    // (QA 2026-11-29): the List puts a row whose Delete didn't
                    // remove it back as it was, which took the question up
                    // from that row down with it a moment later, and the meal
                    // stayed. The row's own minus asks at once (`row`).
                    .onMove { daily.moveSavedMeals(fromOffsets: $0, toOffset: $1) }
                } footer: {
                    if !daily.savedMeals.isEmpty {
                        Text("Drag to change the order. Tap a meal to change it.",
                             comment: "My meals list, under the saved meals")
                            .font(.ui(12.5))
                            .foregroundStyle(DS.silver.opacity(0.55))
                    }
                }
                Section {
                    if daily.canAddSavedMeal {
                        Button {
                            edit = .new()
                        } label: {
                            Label(SavedMealText.addTitle, systemImage: "plus.circle")
                                .font(.ui(14.5, .semibold))
                                .foregroundStyle(DS.silver.opacity(0.85))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(DS.surface)
                    }
                } footer: {
                    if !daily.canAddSavedMeal {
                        Text(SavedMealsRowText.full)
                            .font(.ui(12.5))
                            .foregroundStyle(DS.silver.opacity(0.55))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(14)
            .scrollContentBackground(.hidden)
            .dsReadable(DS.Layout.columnWidth)
            .background(DS.ink.ignoresSafeArea())
            // Always ready to drag: the handles show without a separate
            // Edit button.
            .environment(\.editMode, .constant(.active))
            .navigationTitle(SavedMealsPopupText.myMeals)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(item: $edit) { edit in
            SavedMealEditor(edit: edit)
                .environment(daily)
                .environment(store)
                .environment(health)
        }
        .dsLayoutRoot()
        .background(DS.ink.ignoresSafeArea())
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    /// A saved meal: the red minus that asks to delete it, its photo, name,
    /// "1 bowl · 477 kcal · Breakfast"; a tap on the rest opens it in the
    /// editor. The minus is the row's own button, drawn as the list's own
    /// delete control is: it asks at once, from this row, and nothing in the
    /// List puts the row back under the question (QA 2026-11-29).
    private func row(_ meal: SavedMeal) -> some View {
        HStack(spacing: 10) {
            Button {
                deleting = meal
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 22))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color(uiColor: .systemRed))
                    .frame(width: 30, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // VoiceOver deletes it with the row's Delete action.
            .accessibilityHidden(true)
            Button {
                edit = .existing(meal)
            } label: {
                HStack(spacing: 12) {
                    SavedMealPhoto(meal: meal, emojiSize: 20)
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(meal.displayName)
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                            .lineLimit(2)
                        Text(([SavedMealText.detail(meal, locale: AIService.appLocale)] + [meal.slot?.title].compactMap { $0 })
                            .joined(separator: " · "))
                            .font(.ui(12.5))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 6)
                }
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint(String(localized: "Opens the saved meal to change it", comment: "VoiceOver hint on In My meals in the meal editor"))
            .accessibilityActions {
                Button(String(localized: "Delete")) { deleting = meal }
            }
        }
        .listRowBackground(DS.surface)
    }
}

#Preview("My meals list") {
    @Previewable @State var daily = DailyStore(fileURL: URL.temporaryDirectory.appending(path: "saved-meals-manage-preview.json"))
    SavedMealsManageList()
        .environment(daily)
}
