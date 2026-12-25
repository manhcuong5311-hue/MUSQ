//
//  SavedMealEditor.swift
//  GymWorkout
//
//  A saved meal's editor (2026-11-29, My meals), light and simple like the
//  bottle editor: its photo at the top (take one with MUSQ's camera, choose
//  one from the library, or remove it; kept on the device only), its name,
//  its foods with their portions, the totals, how it fits the plan's share
//  for its meal with one change to Apply when it's far off, and the meal it
//  is usually for. Save is ready once it has a name and a food; Delete,
//  for one already saved, asks first, and the meals logged from it stay.
//
//  - Portions step simply: a counted food by halves, in the table's piece
//    word ("1½ eggs"); a food by weight by 10 g (5 g for a small one), with
//    the table's serving one tap away ("1 bowl"); a food with neither, as a
//    multiple, by halves. The numbers follow as the meal editor works them
//    out (`MealReviewFood`: the table's at the grams set, or what the food
//    came with, scaled), so a saved meal logs exactly what the editor shows.
//  - Foods are added from MUSQ's food table (the food search the meal
//    editor and the quick log share), or typed in by hand.
//  - Opened empty from the row's "Save a meal" card, on a saved meal from a
//    card's Edit or the manage list, or filled in from a logged meal (the
//    meal editor's "Save to My meals", an offer to save a meal logged again
//    and again), which it then counts as logged from the new saved meal.
//
//  Also here: `SavedMealPortions` (half and one and a half portions, as
//  logging and the one change scale them) and the meal editor's "Save to My
//  meals" row (`MealEditorSavedMealRow`).
//

import PhotosUI
import SwiftUI
import UIKit

// MARK: - What opens

/// A saved meal open in the editor: a new one, empty or filled in from a
/// logged meal, or one in My meals.
struct SavedMealEdit: Identifiable {
    let id = UUID()
    var meal: SavedMeal
    var isNew: Bool
    /// The photo it opens with: the saved meal's own, or a logged meal's.
    var photo: UIImage?
    /// That photo isn't a saved meal's yet (a logged meal's, a demo's): Save
    /// keeps a copy of it.
    var photoIsNew = false
    /// Logged meals that count as logged from it once it's saved: the meal
    /// it was filled in from, or all the repeats an offer found.
    var linkedMealIDs: [UUID] = []
    /// The meal of the day its fit is worked out for while it has no usual
    /// meal: the quick log's, or the logged meal's.
    var contextSlot: MealSlot? = nil

    /// The row's "Save a meal": nothing in it yet.
    static func new(contextSlot: MealSlot? = nil) -> SavedMealEdit {
        SavedMealEdit(meal: SavedMeal(name: "", items: []), isNew: true, contextSlot: contextSlot)
    }

    /// A saved meal to change: a card's Edit, the manage list.
    static func existing(_ meal: SavedMeal, contextSlot: MealSlot? = nil) -> SavedMealEdit {
        SavedMealEdit(meal: meal, isNew: false, photo: meal.photoID.flatMap(SavedMealPhotoStore.photo(id:)),
                      contextSlot: contextSlot)
    }

    /// A logged meal to save: its name, its foods at their portions, its
    /// meal of the day and its photo (`SavedMeal(from:)`). `linking`: the
    /// logged meals it then counts for, the meal itself by default.
    static func from(_ entry: MealEntry, linking: [UUID]? = nil) -> SavedMealEdit {
        SavedMealEdit(meal: SavedMeal(from: entry), isNew: true, photo: MealPhotoStore.photo(for: entry.id), photoIsNew: true,
                      linkedMealIDs: linking ?? [entry.id], contextSlot: entry.mealSlot)
    }
}

// MARK: - Editor

struct SavedMealEditor: View {
    let edit: SavedMealEdit
    /// After Save, with the meal as saved (a new one's id may differ).
    var onSaved: ((SavedMeal) -> Void)? = nil

    @Environment(DailyStore.self) private var daily
    /// The plan, for the fit; without them there is no fit line.
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @State private var name: String
    @State private var foods: [MealReviewFood]
    @State private var slot: MealSlot?
    @State private var photo: UIImage?
    /// The photo was taken, chosen or removed here.
    @State private var photoChanged = false
    @State private var search: MealFoodSearchRequest?
    @State private var showsCamera = false
    @State private var pickerItem: PhotosPickerItem?
    /// The library photo still loading; one taken or picked since makes it
    /// old, and it's dropped.
    @State private var loadID: UUID?
    @State private var photoProblem: String?
    @State private var confirmsDelete = false
    /// Bumped as a suggested change is applied, for the haptic.
    @State private var applied = 0
    /// Saved, the sheet on its way down: the 30th meal saved doesn't flash
    /// "Up to 30 saved meals" as it goes.
    @State private var saved = false
    @FocusState private var naming: Bool

    init(edit: SavedMealEdit, onSaved: ((SavedMeal) -> Void)? = nil) {
        self.edit = edit
        self.onSaved = onSaved
        let locale = FoodLanguage.tag
        _name = State(initialValue: edit.meal.name)
        _foods = State(initialValue: edit.meal.items.map { MealReviewFood(saved: $0, mealSource: .manual, locale: locale) })
        _slot = State(initialValue: edit.meal.slot)
        _photo = State(initialValue: edit.photo)
    }

    private var locale: String { FoodLanguage.tag }

    var body: some View {
        NavigationStack {
            List {
                photoSection
                nameSection
                foodsSection
                usualMealSection
                if canDelete { deleteSection }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(14)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .dsReadable(DS.Layout.columnWidth)
            .background(DS.ink.ignoresSafeArea())
            .navigationTitle(edit.isNew ? SavedMealText.addTitle
                             : String(localized: "Edit saved meal", comment: "My meals editor's title, changing a saved meal"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Save")) { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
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
        .sheet(item: $search) { request in
            MealFoodSearchSheet(locale: locale, request: request, allowsManualFoods: true) { food in
                withAnimation { foods.append(food) }
            }
        }
        .inAppCamera(isPresented: $showsCamera, .savedMeal) { image in
            loadID = nil
            setPhoto(image)
        }
        .onChange(of: pickerItem) { _, item in load(item) }
        .sensoryFeedback(.success, trigger: applied)
        // A swipe down doesn't drop changes: Cancel does.
        .interactiveDismissDisabled(hasChanges)
        .dsLayoutRoot()
        .background(DS.ink.ignoresSafeArea())
        .dsSheetSizing(.form)
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.ink)
        .presentationCornerRadius(DS.Metric.sheetRadius)
    }

    // MARK: Sections

    /// The photo, or the meal's gradient and emoji, with Take photo, Choose
    /// photo and, with one, Remove.
    private var photoSection: some View {
        Section {
            VStack(spacing: 12) {
                // The cards' own shape, a little wider than tall, so the
                // photo is framed here as its card will frame it.
                SavedMealPhoto(meal: draft, image: .some(photo), emojiSize: 64)
                    .frame(width: 250, height: 250 * 0.86)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        if loadID != nil {
                            MealShimmer().clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(photo == nil
                        ? String(localized: "No photo yet", comment: "VoiceOver: the saved meal editor's photo area, with no photo")
                        : String(localized: "Your photo of this meal", comment: "VoiceOver: the saved meal editor's photo"))
                    .accessibilityAddTraits(.isImage)
                HStack(spacing: 8) {
                    if InAppCamera.isAvailable {
                        Button {
                            naming = false
                            showsCamera = true
                        } label: {
                            photoButtonLabel(String(localized: "Take photo", comment: "My meals editor: opens the camera for a photo of the meal"),
                                             symbol: "camera.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                        photoButtonLabel(String(localized: "Choose photo", comment: "My meals editor: picks a photo of the meal from the library"),
                                         symbol: "photo.on.rectangle")
                    }
                    .buttonStyle(.plain)
                    if photo != nil {
                        Button {
                            withAnimation(.easeOut(duration: 0.2)) {
                                photo = nil
                                photoChanged = true
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(DS.silver.opacity(0.8))
                                .frame(width: 44, height: 40)
                                .background(Capsule().fill(DS.silver.opacity(0.07)))
                                .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(localized: "Remove photo", comment: "My meals editor: takes the photo off the saved meal"))
                    }
                }
                if let photoProblem {
                    Text(photoProblem)
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                } else if photo == nil {
                    Text("A photo of your own plate makes it easy to spot.",
                         comment: "My meals editor: under the photo area while the saved meal has no photo")
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
    }

    private func photoButtonLabel(_ title: String, symbol: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
            Text(title)
                .font(.ui(14, .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(DS.silver)
        .padding(.horizontal, 14)
        .frame(minHeight: 40)
        .background(Capsule().fill(DS.silver.opacity(0.07)))
        .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
        .contentShape(Capsule())
    }

    private var nameSection: some View {
        Section {
            TextField(String(localized: "Name"), text: $name,
                      prompt: Text(foods.isEmpty
                                   ? String(localized: "Beef pho, Chicken rice…", comment: "My meals editor: the name field's placeholder, with no foods yet; examples of meal names")
                                   : QuickLogText.mealTitle(foods)))
                .font(.ui(16))
                .foregroundStyle(DS.silver)
                .focused($naming)
                .submitLabel(.done)
                .onSubmit { naming = false }
                .onChange(of: name) { _, typed in
                    if typed.count > SavedMeal.nameLimit { name = String(typed.prefix(SavedMeal.nameLimit)) }
                }
                .frame(minHeight: 30)
                .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "NAME"))
        } footer: {
            // My meals full (an offer or a meal saved from elsewhere): why
            // Save stays grey.
            if edit.isNew && !daily.canAddSavedMeal && !saved {
                Text(SavedMealsRowText.full)
                    .font(.ui(12.5))
                    .foregroundStyle(DS.silver.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// The foods with their portions, Add food, the totals, the fit and the
    /// one change.
    private var foodsSection: some View {
        Section {
            ForEach(foods) { food in
                SavedMealFoodRow(food: binding(for: food), locale: locale) { remove(food) }
                    .listRowBackground(DS.surface)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            remove(food)
                        } label: {
                            Label(String(localized: "Delete"), systemImage: "trash")
                        }
                    }
            }
            Button {
                naming = false
                search = MealFoodSearchRequest()
            } label: {
                Label(String(localized: "Add food", comment: "Meal scan review: adds a food from MUSQ's food table"),
                      systemImage: "plus.circle")
                    .font(.ui(14.5, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.85))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(DS.surface)
            if !foods.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    MealTotalsRow(foods: foods)
                    if let fit { SavedMealFitLine(fit: fit) }
                    if let adjustment { adjustmentRow(adjustment) }
                }
                .padding(.vertical, 6)
                .listRowBackground(DS.surface)
            }
        } header: {
            header(String(localized: "FOODS", comment: "My meals editor: the section with the saved meal's foods and their portions"))
        } footer: {
            if foods.isEmpty {
                Text("Add the foods of this meal at the portions you usually have.",
                     comment: "My meals editor: under the foods while there are none")
                    .font(.ui(12.5))
                    .foregroundStyle(DS.silver.opacity(0.55))
            }
        }
    }

    /// "Steamed white rice: use 220 g to fit ~700 kcal" with Apply.
    private func adjustmentRow(_ adjustment: SavedMealAdjustment) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "wand.and.stars")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DS.silver)
                .accessibilityHidden(true)
            Text(adjustment.text)
                .font(.ui(13))
                .foregroundStyle(DS.silver.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 6)
            Button {
                apply(adjustment)
            } label: {
                Text("Apply", comment: "My meals editor: makes the one suggested change to a food's amount")
                    .font(.ui(13.5, .semibold))
                    .foregroundStyle(DS.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Capsule().fill(DS.silver))
                    .padding(.vertical, 6)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Apply: \(adjustment.text)",
                                       comment: "VoiceOver: the button that makes the saved meal editor's suggested change; the change"))
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(ProgressTone.track))
    }

    /// Any, or the meal it is usually for, as chips that wrap.
    private var usualMealSection: some View {
        Section {
            FlowLayout(spacing: 8) {
                slotChip(nil)
                ForEach(MealSlot.allCases) { slotChip($0) }
            }
            .padding(.vertical, 6)
            .listRowBackground(DS.surface)
        } header: {
            header(String(localized: "USUAL MEAL", comment: "My meals editor: the section with the meal of the day a saved meal is usually for"))
        } footer: {
            Text("It's suggested first at that meal. A tap still logs it to the meal it's time for.",
                 comment: "My meals editor: under the usual meal picker")
                .font(.ui(12.5))
                .foregroundStyle(DS.silver.opacity(0.55))
        }
    }

    private func slotChip(_ choice: MealSlot?) -> some View {
        let isOn = slot == choice
        return Button {
            withAnimation(.snappy(duration: 0.2)) { slot = choice }
        } label: {
            HStack(spacing: 5) {
                if let choice {
                    Image(systemName: choice.symbol)
                        .font(.system(size: 11, weight: .bold))
                }
                Text(choice?.title ?? String(localized: "Any", comment: "My meals editor: a saved meal not tied to one meal of the day"))
                    .font(.ui(14, .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isOn ? DS.ink : DS.silver)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(Capsule().fill(isOn ? DS.silver : DS.silver.opacity(0.07)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(isOn ? 0 : 0.10), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                naming = false
                confirmsDelete = true
            } label: {
                Text("Delete saved meal", comment: "My meals editor: takes the saved meal out of My meals (asks first)")
                    .font(.ui(15, .semibold))
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .listRowBackground(DS.surface)
            // On the button, so on iPad it points at it.
            .confirmationDialog(String(localized: "Delete \(edit.meal.displayName)?",
                                       comment: "My meals editor: asks before deleting a saved meal: Delete Beef pho?"),
                                isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button(String(localized: "Delete"), role: .destructive) {
                    daily.deleteSavedMeal(id: edit.meal.id)
                    dismiss()
                }
                Button(String(localized: "Cancel"), role: .cancel) {}
            } message: {
                Text("Meals you logged with it stay in your log.",
                     comment: "My meals editor: deleting a saved meal keeps the meals already logged from it")
            }
        }
    }

    // MARK: Pieces

    /// The meal as it stands, for the photo's emoji and gradient.
    private var draft: SavedMeal {
        var meal = edit.meal
        meal.name = name
        meal.items = foods.map(\.logged)
        meal.slot = slot
        return meal
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A name and a food, and room for a new one.
    private var canSave: Bool {
        !trimmedName.isEmpty && !foods.isEmpty && (!edit.isNew || daily.canAddSavedMeal) && loadID == nil
    }

    private var canDelete: Bool {
        !edit.isNew && daily.savedMeal(id: edit.meal.id) != nil
    }

    private var hasChanges: Bool {
        name != edit.meal.name || foods.map(\.logged) != edit.meal.items || slot != edit.meal.slot || photoChanged
            || (edit.isNew && !foods.isEmpty)
    }

    /// The plan's daily calories (nil: no fit line).
    private var planCalories: Int? {
        SavedMealSuggestions.planCalories(store: store, health: health)
    }

    /// The meal the fit is worked out for: its usual one, else the one it
    /// was opened for, else the one it's time for.
    private var fitSlot: MealSlot {
        slot ?? edit.contextSlot ?? SavedMealSuggestions.targetSlot(sheetSlot: nil, meals: daily.meals)
    }

    private var fit: SavedMealFit? {
        SavedMealSuggestions.fit(kcal: MealReviewFood.totals(foods).kcal, slot: fitSlot, planCalories: planCalories)
    }

    private var adjustment: SavedMealAdjustment? {
        SavedMealSuggestions.adjustment(for: foods.map(\.logged), slot: fitSlot, planCalories: planCalories, locale: locale)
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(.mono(10.5, .semibold))
            .trackingEm(0.10, size: 10.5)
            .foregroundStyle(DS.silver.opacity(0.6))
            .accessibilityAddTraits(.isHeader)
            .textCase(nil)
    }

    /// A row's food by its id, so a row that's going away never reads past
    /// the end of the list.
    private func binding(for food: MealReviewFood) -> Binding<MealReviewFood> {
        Binding(get: { foods.first { $0.id == food.id } ?? food },
                set: { changed in
                    guard let index = foods.firstIndex(where: { $0.id == changed.id }) else { return }
                    foods[index] = changed
                })
    }

    private func remove(_ food: MealReviewFood) {
        withAnimation { foods.removeAll { $0.id == food.id } }
    }

    /// The suggested change: that food at its new amount, as the fit worked
    /// it out.
    private func apply(_ adjustment: SavedMealAdjustment) {
        guard let index = foods.firstIndex(where: { $0.id == adjustment.itemID }) else { return }
        withAnimation(.snappy(duration: 0.25)) {
            foods[index] = MealReviewFood(saved: adjustment.item, mealSource: .manual, locale: locale)
        }
        applied += 1
        AccessibilityNotification.Announcement(SavedMealSuggestions.fit(kcal: adjustment.total, slot: fitSlot,
                                                                         planCalories: planCalories)?.text ?? adjustment.text).post()
    }

    /// A photo taken or chosen: its middle square, as the cards show it.
    private func setPhoto(_ image: UIImage) {
        withAnimation(.easeOut(duration: 0.2)) {
            photo = SavedMealPhotoStore.squared(image)
            photoChanged = true
            photoProblem = nil
        }
    }

    /// A photo from the library, upright and at most 2,048 px before it's
    /// cut to its square (`PickedPhoto`).
    private func load(_ item: PhotosPickerItem?) {
        guard let item else { return }
        pickerItem = nil
        let id = UUID()
        loadID = id
        photoProblem = nil
        Task {
            let image = await PickedPhoto.load(item)
            guard loadID == id else { return }
            loadID = nil
            if let image {
                setPhoto(image)
            } else {
                photoProblem = String(localized: "That photo couldn't be loaded. Try another one.")
            }
        }
    }

    /// Saves the meal: its name trimmed, its foods as the rows show them,
    /// its usual meal, and its photo (a new one under a new id; the old file
    /// goes with the update). A new one goes first in My meals and the
    /// logged meals it was made from count as logged from it.
    private func save() {
        guard canSave else { return }
        naming = false
        var meal = edit.meal
        meal.name = String(trimmedName.prefix(SavedMeal.nameLimit))
        meal.items = foods.map(\.logged)
        meal.slot = slot
        let keptPhoto = meal.photoID
        if photoChanged || edit.photoIsNew {
            meal.photoID = photo.map { SavedMealPhotoStore.save($0) }
        }
        if edit.isNew || daily.savedMeal(id: meal.id) == nil {
            guard let added = daily.addSavedMeal(meal) else {
                if let made = meal.photoID, made != keptPhoto { SavedMealPhotoStore.delete(id: made) }
                return
            }
            saved = true
            meal = added
            if !edit.linkedMealIDs.isEmpty { daily.linkMeals(edit.linkedMealIDs, to: added.id) }
        } else {
            daily.updateSavedMeal(meal)
        }
        onSaved?(meal)
        dismiss()
    }
}

// MARK: - A food's row

/// A food with its portion: its emoji, name and "1 bowl · 477 kcal", − amount
/// + on the right, and a remove button at the end, as the meal editor's
/// foods have it (review 2026-11-29: a swipe alone hid it, and the stepper's
/// minus stops at its last step); a food by weight has its serving as a chip
/// under it ("1 bowl"). VoiceOver: one adjustable element, "Phở bò tái, 1
/// bowl, 674 grams, 477 kcal", with the serving and Remove as actions.
private struct SavedMealFoodRow: View {
    @Binding var food: MealReviewFood
    var locale: String
    var onRemove: () -> Void

    var body: some View {
        let logged = food.logged
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                MealFoodThumb(food: food, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(detail(logged))
                        .font(.ui(12.5))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 6)
                stepper(logged)
                Button(action: onRemove) {
                    Image(systemName: "minus.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .frame(width: 28, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.leading, -4)
            }
            if let serving = servingWords {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { food.setServing() }
                } label: {
                    Text(serving)
                        .font(.ui(12.5, .semibold))
                        .foregroundStyle(food.isAtServing ? DS.ink : DS.silver.opacity(0.85))
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Capsule().fill(food.isAtServing ? DS.silver : DS.silver.opacity(0.07)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.leading, 50)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(food.name)
        .accessibilityValue(spokenValue(logged))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step(up: true)
            case .decrement: step(up: false)
            @unknown default: break
            }
        }
        .accessibilityActions {
            if let serving = servingWords {
                Button(serving) { food.setServing() }
            }
            Button(String(localized: "Remove \(food.name)",
                          comment: "VoiceOver: the button that takes a food out of the meal; the food's name"), action: onRemove)
        }
    }

    /// The table's serving, for a food by weight that has one: "1 bowl".
    private var servingWords: String? {
        guard food.control == .amount, let serving = food.servingGrams, serving > 0,
              let word = food.sizeWord, !word.isEmpty else { return nil }
        return FoodAmount.one(word, locale: locale)
    }

    /// − amount +, each end grey past its last step.
    private func stepper(_ logged: MealEntry.Item) -> some View {
        HStack(spacing: 0) {
            stepButton("minus", enabled: food.portionStep(up: false) != nil) { step(up: false) }
            Text(amount(logged))
                .font(.ui(14, .semibold))
                .monospacedDigit()
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(minWidth: 52)
                .contentTransition(.numericText())
            stepButton("plus", enabled: food.portionStep(up: true) != nil) { step(up: true) }
        }
        .background(Capsule().fill(DS.silver.opacity(0.07)))
        .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
        .fixedSize()
    }

    private func stepButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(DS.silver.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func step(up: Bool) {
        guard let next = food.portionStep(up: up) else { return }
        withAnimation(.snappy(duration: 0.18)) { food = next }
    }

    /// In the stepper: "150 g", "1½ eggs", "×1½".
    private func amount(_ logged: MealEntry.Item) -> String {
        switch food.control {
        case .amount:
            return String(localized: "\(logged.grams) g", comment: "My meals: a food's grams (a saved meal's food, its suggested change): 220 g")
        case .count, .multiplier:
            return food.amountWords(locale: locale) ?? FoodAmount.count(food.count)
        }
    }

    /// Under the name: the servings and energy for a food by weight ("≈ ¾
    /// bowl · 318 kcal"), the grams and energy for a counted one, the energy
    /// alone otherwise.
    private func detail(_ logged: MealEntry.Item) -> String {
        if food.control == .amount, let words = food.amountWords(locale: locale), !words.isEmpty {
            return String(localized: "\(words) · \(logged.kcal) kcal", comment: "A food by amount: 1 bowl · 459 kcal")
        }
        if food.control == .count, logged.grams > 0 {
            return String(localized: "\(logged.grams) g · \(logged.kcal) kcal",
                          comment: "My meals editor: a counted food's weight and energy: 100 g · 155 kcal")
        }
        return String(localized: "\(logged.kcal) kcal", comment: "A food's energy: 459 kcal")
    }

    /// "1 bowl, 674 grams, 477 kcal".
    private func spokenValue(_ logged: MealEntry.Item) -> String {
        var parts: [String] = []
        if let words = food.amountWords(locale: locale, spoken: true) { parts.append(words) }
        if logged.grams > 0 { parts.append(String(localized: "\(logged.grams) grams", comment: "VoiceOver: a food's grams")) }
        parts.append(String(localized: "\(logged.kcal) kcal", comment: "A food's energy: 459 kcal"))
        return parts.joined(separator: ", ")
    }
}

// MARK: - Portions

extension MealReviewFood {
    /// The saved meal editor's step (see the header): 10 g up or down (5 g
    /// for a food whose serving is under 40 g) from 10 g to 3 kg, half a
    /// piece from ½ to what 3 kg holds, half a portion from ×½ to ×3. Nil
    /// past an end. A counted food back at the count it came with takes the
    /// grams it came with again.
    func portionStep(up: Bool) -> MealReviewFood? {
        var next = self
        func halves(_ value: Double) -> Double {
            up ? ((value + 1e-6) / 0.5).rounded(.down) * 0.5 + 0.5 : ((value - 1e-6) / 0.5).rounded(.up) * 0.5 - 0.5
        }
        switch control {
        case .amount:
            let step: Double = (servingGrams ?? sliderBase) < 40 ? 5 : 10
            let value = up ? ((grams + 1e-6) / step).rounded(.down) * step + step
                           : ((grams - 1e-6) / step).rounded(.up) * step - step
            guard value >= step, value <= Self.gramLimits.upperBound else { return nil }
            next.grams = value
            next.gramBounds = min(gramBounds.lowerBound, value)...max(gramBounds.upperBound, value)
        case .count:
            let value = halves(count)
            let most = pieceGrams > 0 ? min(Self.countLimits.upperBound, Self.gramLimits.upperBound / pieceGrams)
                                      : Self.countLimits.upperBound
            guard value >= 0.5, value <= most + 1e-9 else { return nil }
            next.count = value
            if pieceGrams > 0 { next.grams = abs(value - startCount) < 1e-9 ? startGrams : value * pieceGrams }
        case .multiplier:
            let value = halves(count)
            guard value >= 0.5, value <= Self.multiplierLimits.upperBound + 1e-9 else { return nil }
            next.count = value
        }
        return next
    }

    /// The table's serving ("1 bowl"), for a food by weight.
    mutating func setServing() {
        guard control == .amount, let serving = servingGrams, serving > 0 else { return }
        grams = serving
        gramBounds = min(gramBounds.lowerBound, serving)...max(gramBounds.upperBound, serving)
    }

    /// At the table's serving to the gram.
    var isAtServing: Bool {
        guard control == .amount, let serving = servingGrams else { return false }
        return abs(grams.rounded() - serving.rounded()) < 0.5
    }

    /// `factor` times the portion it came with: its grams to the whole gram
    /// (1 g to 3 kg), its pieces and their grams (100 pieces or 3 kg at
    /// most), or its multiple.
    mutating func scalePortion(by factor: Double) {
        guard factor.isFinite, factor > 0 else { return }
        switch control {
        case .amount:
            grams = min(max((startGrams * factor).rounded(), Self.gramLimits.lowerBound), Self.gramLimits.upperBound)
        case .count:
            var pieces = Self.withinCountLimits(startCount * factor)
            if pieceGrams > 0 {
                pieces = min(pieces, Self.gramLimits.upperBound / pieceGrams)
                grams = pieces * pieceGrams
            }
            count = pieces
        case .multiplier:
            count = min(max(startCount * factor, 0.01), Self.countLimits.upperBound)
        }
    }
}

/// A saved meal's foods at another portion: a card's "Log ½ portion" and
/// "Log 1½ portions" (`DailyStore.logSavedMeal`) and the editor's one
/// change. Each food goes through the meal editor's own model
/// (`MealReviewFood`), so its grams, pieces, energy, macros and numbers
/// before rounding stay as consistent as the editor keeps them: a table food
/// takes the table's numbers at its new whole grams, anything else scales
/// what it came with.
enum SavedMealPortions {
    /// The portions a card's menu offers, besides the whole one.
    static let half = 0.5
    static let oneAndAHalf = 1.5

    /// The foods at `scale` times their portions, each keeping its id; at 1
    /// exactly as given.
    static func scaled(_ items: [MealEntry.Item], by scale: Double, locale: String = FoodLanguage.tag) -> [MealEntry.Item] {
        guard scale.isFinite, scale > 0, abs(scale - 1) > 1e-9 else { return items }
        return items.map { item in
            var food = MealReviewFood(saved: item, mealSource: .manual, locale: locale)
            food.scalePortion(by: scale)
            var scaled = food.logged
            scaled.id = item.id
            return scaled
        }
    }
}

// MARK: - The meal editor's "Save to My meals"

/// Under a logged meal's foods in the meal editor: "Save to My meals",
/// which opens the saved meal editor with the meal's name, its foods at
/// their portions as they stand, its meal of the day and its photo (to add a
/// photo or rename it before saving); for a meal logged from a saved meal
/// still in My meals, or whose foods are saved already at about these
/// portions (QA 2026-11-29: it offered to save a typed meal a second time),
/// "In My meals" with that meal's name, which opens it to change. Save to
/// My meals ends in a chevron, not a "Save" of its own just above the
/// editor's Save, which saves the meal (QA 2026-11-29: two "Save"s, one
/// over the other, were easy to mix up).
struct MealEditorSavedMealRow: View {
    /// The meal as it opened.
    let meal: MealEntry
    var title: String
    var foods: [MealReviewFood]
    var slot: MealSlot
    var photo: UIImage?

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    @State private var edit: SavedMealEdit?

    var body: some View {
        // The log's copy: saved from here a moment ago, it's linked now.
        let id = daily.meals.first { $0.id == meal.id }?.savedMealID ?? meal.savedMealID
        let saved = id.flatMap(daily.savedMeal(id:))
            ?? SavedMealSuggestions.savedMeal(matching: foods.map(\.logged), in: daily.savedMeals)
        // My meals full: says so and opens nothing, rather than an editor
        // whose Save stays grey for no reason it gives (review 2026-11-29).
        let full = saved == nil && !daily.canAddSavedMeal
        if !foods.isEmpty {
            Button {
                open(saved)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: saved == nil ? "bookmark" : "bookmark.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DS.silver)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(ProgressTone.track))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(saved == nil
                             ? String(localized: "Save to My meals", comment: "Meal editor: saves the meal to My meals, to log it again with one tap")
                             : String(localized: "In My meals", comment: "Meal editor: the meal was logged from (or saved as) one of My meals"))
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                        Text(saved?.displayName
                             ?? (full ? SavedMealsRowText.full
                                 : String(localized: "Log it again with one tap", comment: "Meal editor: under Save to My meals, what saving does")))
                            .font(.ui(12.5))
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .lineLimit(full ? 3 : 1)
                            .fixedSize(horizontal: false, vertical: full)
                    }
                    Spacer(minLength: 8)
                    if saved != nil {
                        Text(String(localized: "Edit"))
                            .font(.ui(13.5, .semibold))
                            .foregroundStyle(DS.silver)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(DS.silver.opacity(0.08)))
                    } else if !full {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(DS.silver.opacity(0.45))
                            .padding(.trailing, 4)
                            .accessibilityHidden(true)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.silver.opacity(0.045)))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(full)
            .dsHover(.highlight, radius: 18)
            .accessibilityElement(children: .combine)
            .accessibilityHint(full ? ""
                : saved == nil
                ? String(localized: "Opens it to add a photo or a name before saving", comment: "VoiceOver hint on Save to My meals in the meal editor")
                : String(localized: "Opens the saved meal to change it", comment: "VoiceOver hint on In My meals in the meal editor"))
            .sheet(item: $edit) { edit in
                SavedMealEditor(edit: edit)
                    .environment(daily)
                    .environment(store)
                    .environment(health)
            }
        }
    }

    /// The saved meal it's from, or a new one of the meal as it stands.
    private func open(_ saved: SavedMeal?) {
        if let saved {
            edit = .existing(saved, contextSlot: slot)
            return
        }
        var entry = meal
        let typed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.title = typed.isEmpty ? QuickLogText.mealTitle(foods) : typed
        entry.items = foods.map(\.logged)
        entry.slot = slot
        var draft = SavedMealEdit.from(entry)
        draft.photo = photo
        edit = draft
    }
}

// MARK: - Previews

private struct SavedMealEditorPreview: View {
    @State private var daily = DailyStore(fileURL: URL.temporaryDirectory.appending(path: "saved-meal-editor-preview-daily.json"))

    var body: some View {
        let items = [MealEntry.Item(name: "Phở bò tái", grams: 674, kcal: 477, proteinG: 31, fatG: 8, carbsG: 72,
                                    ref: "vn.pho_bo_tai", basis: "table", unit: "g")]
        SavedMealEditor(edit: .existing(SavedMeal(name: "Phở bò tái", items: items, slot: .breakfast)))
            .environment(daily)
    }
}

#Preview("Saved meal editor") {
    SavedMealEditorPreview()
}
