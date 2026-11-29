//
//  SavedMealsRow.swift
//  GymWorkout
//
//  My meals on the quick log's Food tab (2026-11-29, the owner's layout
//  "A · Thẻ ảnh", "có thể kéo list sang phải nếu có nhiều"): between the
//  say/type card and TODAY, "MY MEALS" with Edit, then the saved meals as
//  photo cards in a row that scrolls sideways when there are many, snapping
//  card by card, the next card peeking past the edge. A tap logs one at
//  once; a press and hold offers it at another meal or portion, to edit or
//  to delete, over a bigger preview with its foods and how it fits the plan.
//
//  - The first card is the best suggestion for the meal at hand (the tile
//    the quick log came from, else the meal it is time for), with an accent
//    border and a short badge, only when there is a real reason
//    (`SavedMealSuggestions`). The order, the badge and the highlighted card
//    stay as the row opened while the sheet is up, so a card tapped stays
//    where it was, its stamp in sight, and the highlight never jumps to the
//    second card as the first is logged (review 2026-11-29).
//  - The cards' width comes from the row's: three and a quarter show on
//    any phone, the next one peeking (`SavedMealCard.width(forRow:)`).
//  - A tap logs the meal as a new one (its name, foods, a copy of its photo
//    and its link to the saved meal, `DailyStore.logSavedMeal`) to the tile's
//    meal, else the meal it is time for: a saved meal's usual meal never
//    overrides the time. The card stamps, the host plays the success haptic
//    and shows "Logged Beef pho · Undo"; Undo takes back exactly that meal
//    and its photo copy.
//  - The row ends with a dashed "Save a meal" card (30 at most); with
//    nothing saved yet, one wide dashed invitation stands in its place.
//  - A meal logged 3 times in two weeks and not saved gets a slim offer
//    above the row ("Beef pho 3 times in 2 weeks. Save it to My meals?");
//    closed, that set of foods is never offered again.
//  - A meal just saved here goes first, and without a photo its card says
//    "Add photo" (a tap there opens it in the editor).
//  - The cards sit in a hosting controller of their own inside the List
//    row (`SavedMealsOwnHost`): a List gives every context menu in a row to
//    the whole row, so a press and hold on the third card opened the first
//    card's menu. The row slides on past the page's gutters to the List's
//    edges, the first card still lined up with the page's cards (QA
//    2026-11-29: cards were cut at the gutters, the next one short of the
//    screen's edge).
//
//  Shown while the Food tab has no words typed or said and no meal being put
//  together (`QuickLogContent`). Also here: the THIS MEAL toggle "Also save
//  to My meals" (`SavedMealAlsoSaveRow`) and the editor and manage sheets
//  the quick log presents (`savedMealSheets`).
//

import SwiftUI
import UIKit

// MARK: - The section

struct SavedMealsSection: View {
    /// The tile the quick log came from; nil, the meal it is time for.
    var sheetSlot: MealSlot?
    /// A meal just saved in this quick log: first in the row, and "Add
    /// photo" on its card while it has none.
    var pinned: UUID?
    /// A card logged its meal: the host's toast with Undo and haptic.
    var onLogged: (MealEntry) -> Void
    /// Opens the saved meal editor (the host presents it).
    var onEdit: (SavedMealEdit) -> Void
    /// Opens the manage list (Edit in the header).
    var onManage: () -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?
    /// The ranking the row opened with (its order, badge and top card), for
    /// the saved meals as they were then (`orderKey`).
    @State private var opened: [SavedMealSuggestion] = []
    @State private var orderKey = ""
    /// Bumped per meal as its card logs it, for the stamp.
    @State private var stamps: [UUID: Int] = [:]
    /// Asked before deleting (a card's menu).
    @State private var deleting: SavedMeal?
    /// Offers closed here, gone at once (UserDefaults keeps them for good).
    @State private var closedOffers: Set<String> = []
    /// The offer as last worked out (`SavedMealOfferMemo`).
    @State private var offerMemo = SavedMealOfferMemo()

    var body: some View {
        let slot = SavedMealSuggestions.targetSlot(sheetSlot: sheetSlot, meals: daily.meals)
        let key = Self.key(daily.savedMeals, pinned: pinned)
        let shown = held(ranking(for: slot), key: key)
        let offer = daily.canAddSavedMeal ? offerMemo.offer(daily: daily) : nil
        Section {
            if let offer, !closedOffers.contains(offer.signature) {
                offerRow(offer)
            }
            if daily.savedMeals.isEmpty {
                inviteRow(slot: slot)
            } else {
                cardsRow(shown, slot: slot, key: key)
            }
        } header: {
            header
        } footer: {
            if !daily.canAddSavedMeal {
                Text(SavedMealsRowText.full)
                    .font(.ui(12.5))
                    .foregroundStyle(DS.silver.opacity(0.55))
            }
        }
    }

    // MARK: Order

    /// The saved meals and the pinned one, in a key: a meal added, deleted
    /// or moved makes a new order; an edit keeps it.
    private static func key(_ meals: [SavedMeal], pinned: UUID?) -> String {
        meals.map(\.id.uuidString).joined(separator: ",") + "|" + (pinned?.uuidString ?? "")
    }

    private func ranking(for slot: MealSlot) -> [SavedMealSuggestion] {
        SavedMealSuggestions.ranked(daily.savedMeals, for: slot, meals: daily.meals, pinned: pinned)
    }

    /// The saved meals as they are now, in the order the row opened with
    /// and with the badge and top card it opened with: a card logged here
    /// would otherwise jump to the end, and its highlight to the next card
    /// with a reason, mid-row (as the popup holds them,
    /// `SavedMealsPopup.shown`). Before the order is taken, or once the
    /// saved meals change, the live ranking.
    private func held(_ live: [SavedMealSuggestion], key: String) -> [SavedMealSuggestion] {
        guard orderKey == key, !opened.isEmpty else { return live }
        let byID = Dictionary(live.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let kept = opened.compactMap { frozen -> SavedMealSuggestion? in
            guard var now = byID[frozen.id] else { return nil }
            now.badge = frozen.badge
            now.isTop = frozen.isTop
            return now
        }
        // The key holds every id, so none is new here; just in case.
        let fresh = live.filter { suggestion in !opened.contains { $0.id == suggestion.id } }
        return kept + fresh
    }

    private func takeOrder(slot: MealSlot, key: String) {
        opened = ranking(for: slot)
        orderKey = key
    }

    // MARK: Rows

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(SavedMealsRowText.eyebrow)
                .font(.mono(10.5, .semibold))
                .trackingEm(0.10, size: 10.5)
                .foregroundStyle(DS.silver.opacity(0.6))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            if !daily.savedMeals.isEmpty {
                Button(String(localized: "Edit")) { onManage() }
                    .font(.ui(13, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.8))
                    .accessibilityLabel(SavedMealsRowText.editSpoken)
            }
        }
        .textCase(nil)
    }

    /// The cards in a row that scrolls sideways, the first card lined up
    /// with the page's cards, in a host of their own
    /// (`SavedMealsOwnHost`) so each card's press and hold opens its own
    /// menu.
    private func cardsRow(_ shown: [SavedMealSuggestion], slot: MealSlot, key: String) -> some View {
        // Read here, in the body, so a change redraws the row: the host
        // calls the closure below later, outside it.
        let plan = SavedMealSuggestions.planCalories(store: store, health: health)
        let stamps = stamps
        let asking = deleting
        let canAdd = daily.canAddSavedMeal
        let pinned = pinned
        return SavedMealsOwnHost { rowWidth, bleed in
            SavedMealsCardStrip(
                shown: shown, slot: slot, plan: plan, rowWidth: rowWidth, bleed: bleed,
                pinned: pinned, stamps: stamps, canAdd: canAdd, deleting: asking,
                onLog: { meal, slot, scale in log(meal, slot: slot, scale: scale) },
                onEdit: onEdit,
                onDelete: { deleting = $0 },
                onConfirmDelete: { meal in
                    deleting = nil
                    withAnimation(.easeOut(duration: 0.2)) { daily.deleteSavedMeal(id: meal.id) }
                },
                onCancelDelete: { deleting = nil })
        }
        .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 2, trailing: 0))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .onAppear { takeOrder(slot: slot, key: key) }
        .onChange(of: key) { _, new in takeOrder(slot: slot, key: new) }
    }

    /// No saved meals yet: one wide dashed card in the row's place.
    private func inviteRow(slot: MealSlot) -> some View {
        let shape = RoundedRectangle(cornerRadius: SavedMealCard.cornerRadius, style: .continuous)
        return Button {
            onEdit(.new(contextSlot: slot))
        } label: {
            HStack(spacing: 14) {
                SavedMealCameraPlusGlyph(size: 22)
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .frame(width: 58, height: 58)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DS.silver.opacity(0.05)))
                VStack(alignment: .leading, spacing: 5) {
                    Text(SavedMealsRowText.invitation)
                        .font(.ui(14.5, .semibold))
                        .foregroundStyle(DS.silver)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .bold))
                        Text(SavedMealText.addTitle)
                            .font(.ui(13, .semibold))
                    }
                    .foregroundStyle(FoodPalette.energyEnd)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(shape.strokeBorder(DS.silver.opacity(0.25), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])))
            .contentShape(shape)
        }
        .buttonStyle(SavedMealCardPressStyle())
        .dsHover(.highlight, radius: SavedMealCard.cornerRadius)
        .accessibilityElement(children: .combine)
        .accessibilityHint(SavedMealsRowText.addHint)
        // 6 pt from the row's top and bottom, as the cards sit: closer, the
        // section's rounded corners cut into the card's.
        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    /// "Beef pho 3 times in 2 weeks. Save it to My meals?" with Save, which
    /// opens the editor filled in from the latest of them, and a close
    /// button that puts that set of foods away for good.
    private func offerRow(_ offer: SavedMealRepeat) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return HStack(alignment: .center, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(FoodPalette.energyEnd)
                .frame(width: 30, height: 30)
                .background(Circle().fill(FoodPalette.energyEnd.opacity(0.14)))
                .accessibilityHidden(true)
            Text(offer.message)
                .font(.ui(13.5, .semibold))
                .foregroundStyle(DS.silver.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                onEdit(.from(offer.meal, linking: offer.mealIDs))
            } label: {
                Text(String(localized: "Save"))
                    .font(.ui(13.5, .semibold))
                    .foregroundStyle(DS.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Capsule().fill(DS.silver))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint(SavedMealsRowText.offerSaveHint)
            Button {
                SavedMealSuggestions.dismissOffer(offer.signature)
                _ = withAnimation(.easeOut(duration: 0.2)) { closedOffers.insert(offer.signature) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.55))
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SavedMealsRowText.offerDismiss)
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 6)
        .background(shape.fill(FoodPalette.energyEnd.opacity(0.07)))
        .overlay(shape.strokeBorder(FoodPalette.energyEnd.opacity(0.18), lineWidth: 1))
        .accessibilityElement(children: .contain)
        // Clear of the section's rounded corners, as the invitation is.
        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    // MARK: Actions

    /// Logs the meal (`scale` times its portions) to `slot`, stamps its card
    /// and hands the meal to the host for the toast.
    private func log(_ meal: SavedMeal, slot: MealSlot, scale: Double = 1) {
        let entry = withAnimation(.easeOut(duration: 0.2)) {
            daily.logSavedMeal(meal, slot: slot, scale: scale)
        }
        stamps[meal.id, default: 0] += 1
        onLogged(entry)
    }
}

// MARK: - The cards

/// The row's cards (the section's state, given in): a tap logs one, a press
/// and hold opens its menu over the bigger preview (`SavedMealPreview`, with
/// the fit for the meal at hand); the dashed "Save a meal" card last. Made
/// lazily, as they scroll in. A delete asks on the card itself, so on iOS
/// 26, where the question points at what it's about, it points at that card
/// (it pointed at the row's middle from the row).
private struct SavedMealsCardStrip: View {
    var shown: [SavedMealSuggestion]
    var slot: MealSlot
    /// The plan's daily calories, for the preview's fit; nil, none.
    var plan: Int?
    /// The row's width, which the cards' is worked out from; 0 before the
    /// row is laid out.
    var rowWidth: CGFloat
    /// The room past each side of the row to the List's edges (the page's
    /// gutter), which the cards slide on to; 0 before it's measured.
    var bleed: CGFloat = 0
    var pinned: UUID?
    var stamps: [UUID: Int]
    var canAdd: Bool
    /// The meal a card's Delete asks about.
    var deleting: SavedMeal?
    var onLog: (SavedMeal, MealSlot, Double) -> Void
    var onEdit: (SavedMealEdit) -> Void
    var onDelete: (SavedMeal) -> Void
    var onConfirmDelete: (SavedMeal) -> Void
    var onCancelDelete: () -> Void

    private var cardWidth: CGFloat {
        rowWidth > 0 ? SavedMealCard.width(forRow: rowWidth) : SavedMealCard.width
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: SavedMealCard.spacing) {
                ForEach(shown) { suggestion in
                    card(suggestion)
                }
                if canAdd {
                    Button {
                        onEdit(.new(contextSlot: slot))
                    } label: {
                        SavedMealAddCard(width: cardWidth)
                    }
                    .buttonStyle(SavedMealCardPressStyle())
                    .dsHover(.highlight, radius: SavedMealCard.cornerRadius)
                    .accessibilityHint(SavedMealsRowText.addHint)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, 4)
        }
        .scrollTargetBehavior(.viewAligned)
        // Out to the List's edges, the first card (and each one it snaps
        // to) still at the row's: a card scrolled by slides off the screen,
        // and the next one peeks at the screen's edge, not the gutter's.
        .contentMargins(.horizontal, bleed, for: .scrollContent)
        .padding(.horizontal, -bleed)
        // As tall as the cards, for the row's height.
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A saved meal's card: a tap logs it, a press and hold opens its menu.
    private func card(_ suggestion: SavedMealSuggestion) -> some View {
        let meal = suggestion.meal
        let badge = suggestion.isTop ? suggestion.badge : nil
        let hint = meal.id == pinned && meal.photoID == nil
        let width = cardWidth
        return Button {
            onLog(meal, slot, 1)
        } label: {
            SavedMealCard(meal: meal, badge: badge, highlighted: suggestion.isTop, addPhotoHint: hint,
                          stamp: stamps[meal.id] ?? 0, width: width)
        }
        .buttonStyle(SavedMealCardPressStyle())
        .overlay(alignment: .top) {
            if hint {
                // The "Add photo" chip at the foot of the photo opens the
                // editor; the rest of the card logs the meal.
                Button {
                    onEdit(.existing(meal, contextSlot: slot))
                } label: {
                    Color.clear
                        .frame(width: width - 12, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 6 + SavedMealCard.photoHeight(width) - 36)
                .accessibilityHidden(true)
            }
        }
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: SavedMealCard.cornerRadius, style: .continuous))
        .contextMenu {
            menu(meal)
        } preview: {
            SavedMealPreview(meal: meal, badge: badge,
                             fit: SavedMealSuggestions.fit(kcal: meal.kcal, slot: slot, planCalories: plan))
        }
        .dsHover(.highlight, radius: SavedMealCard.cornerRadius)
        .accessibilityLabel(SavedMealText.spoken(meal, badge: badge))
        .accessibilityHint(String(localized: "Logs it", comment: "VoiceOver hint on a saved meal's card in the quick log: a tap logs the meal"))
        .accessibilityActions {
            if hint {
                Button(String(localized: "Add photo", comment: "My meals: a small hint on the card of a meal just saved without a photo")) {
                    onEdit(.existing(meal, contextSlot: slot))
                }
            }
            ForEach(MealSlot.allCases) { choice in
                Button(SavedMealsRowText.logAsSpoken(choice)) { onLog(meal, choice, 1) }
            }
            Button(SavedMealsRowText.logHalf) { onLog(meal, slot, SavedMealPortions.half) }
            Button(SavedMealsRowText.logOneAndAHalf) { onLog(meal, slot, SavedMealPortions.oneAndAHalf) }
            Button(String(localized: "Edit")) { onEdit(.existing(meal, contextSlot: slot)) }
            Button(String(localized: "Delete")) { onDelete(meal) }
        }
        .confirmationDialog(String(localized: "Delete \(meal.displayName)?",
                                   comment: "My meals editor: asks before deleting a saved meal: Delete Beef pho?"),
                            isPresented: Binding(get: { deleting?.id == meal.id }, set: { if !$0 { onCancelDelete() } }),
                            titleVisibility: .visible) {
            Button(String(localized: "Delete"), role: .destructive) { onConfirmDelete(meal) }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text("Meals you logged with it stay in your log.",
                 comment: "My meals editor: deleting a saved meal keeps the meals already logged from it")
        }
    }

    /// The card's press-and-hold menu: another meal, half or one and a half
    /// portions, then edit and delete.
    @ViewBuilder
    private func menu(_ meal: SavedMeal) -> some View {
        Section {
            Menu {
                ForEach(MealSlot.allCases) { choice in
                    Button(choice.title, systemImage: choice.symbol) { onLog(meal, choice, 1) }
                }
            } label: {
                Label(SavedMealsRowText.logAs, systemImage: "fork.knife")
            }
            Button(SavedMealsRowText.logHalf, systemImage: "minus.circle") {
                onLog(meal, slot, SavedMealPortions.half)
            }
            Button(SavedMealsRowText.logOneAndAHalf, systemImage: "plus.circle") {
                onLog(meal, slot, SavedMealPortions.oneAndAHalf)
            }
        }
        Section {
            Button(String(localized: "Edit"), systemImage: "pencil") { onEdit(.existing(meal, contextSlot: slot)) }
            Button(String(localized: "Delete"), systemImage: "trash", role: .destructive) { onDelete(meal) }
        }
    }
}

/// SwiftUI content in a hosting controller of its own, inside a List row.
/// A List hands every context menu in a row to the row as a whole: a press
/// and hold on any card opened the first card's menu (as the bottle shelf
/// found, `WaterShelf`). Hosted on their own, the cards' menus are their
/// own again. As tall as the content at the row's width, which the content
/// is made for (the cards' width comes from it): made again at a new width
/// before it's measured, so its height is never the old width's. Also told
/// how far the row's sides are from the List's (`bleed`, measured once it's
/// laid out), which the cards slide on to; that never changes its height.
private struct SavedMealsOwnHost<Content: View>: UIViewControllerRepresentable {
    var content: (_ width: CGFloat, _ bleed: CGFloat) -> Content

    final class Coordinator {
        /// The row's width as last measured; 0 before the first layout.
        var width: CGFloat = 0
        /// The room from the row's sides to the List's; 0 before it's known.
        var bleed: CGFloat = 0
        /// The newest content, for a measurement made after an update.
        var content: ((CGFloat, CGFloat) -> Content)?
    }

    /// Measures the room from its view's sides to the List's after each
    /// layout, and lets the List's cell it sits in draw past its sides while
    /// it's there: the List's cells cut what they hold at their own edges,
    /// the page's gutters, which is where the cards stopped (QA 2026-11-29).
    /// The cell cuts again as the row leaves it, since it may hold another
    /// row next (one with swipe actions, whose row slides sideways).
    final class Host: UIHostingController<Content> {
        var onBleed: ((CGFloat) -> Void)?
        /// The cell it sits in, and whether that cell cut at its edges.
        private weak var cell: UIView?
        private var cellClipped = true

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            guard let start = view.superview else { return }
            let ancestors = sequence(first: start, next: { $0.superview })
            // The List: the first scroll view the row sits in.
            guard let list = ancestors.first(where: { $0 is UIScrollView }) else { return }
            let rowCell = ancestors.first { $0 is UICollectionViewCell || $0 is UITableViewCell }
            if rowCell !== cell {
                releaseCell()
                cell = rowCell
                cellClipped = rowCell?.clipsToBounds ?? true
            }
            if let cell, cell.clipsToBounds { cell.clipsToBounds = false }
            let frame = view.convert(view.bounds, to: list)
            let room = min(frame.minX - list.bounds.minX, list.bounds.maxX - frame.maxX)
            onBleed?(room.isFinite ? max(0, room.rounded()) : 0)
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            // Back in a cell after `viewWillDisappear` gave the last one back.
            view.setNeedsLayout()
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            releaseCell()
        }

        /// The cell cuts at its edges again, as it did.
        func releaseCell() {
            cell?.clipsToBounds = cellClipped
            cell = nil
        }
    }

    /// The row going away gives its cell back as it was.
    static func dismantleUIViewController(_ host: Host, coordinator: Coordinator) {
        host.releaseCell()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> Host {
        let coordinator = context.coordinator
        let host = Host(rootView: content(coordinator.width, coordinator.bleed))
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        host.sizingOptions = [.intrinsicContentSize]
        return host
    }

    func updateUIViewController(_ host: Host, context: Context) {
        let coordinator = context.coordinator
        coordinator.content = content
        host.onBleed = { [weak host] bleed in
            guard bleed != coordinator.bleed else { return }
            coordinator.bleed = bleed
            // Once this layout pass is over, not inside it.
            DispatchQueue.main.async {
                guard let host, let content = coordinator.content else { return }
                host.rootView = content(coordinator.width, coordinator.bleed)
            }
        }
        host.rootView = content(coordinator.width, coordinator.bleed)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController host: Host,
                      context: Context) -> CGSize? {
        let width = proposal.width ?? 360
        let coordinator = context.coordinator
        if width.isFinite, width > 0, width != coordinator.width {
            coordinator.width = width
            host.rootView = content(width, coordinator.bleed)
        }
        let fitted = host.sizeThatFits(in: CGSize(width: width, height: 1_000))
        return CGSize(width: width, height: fitted.height)
    }
}

/// `SavedMealsSection`'s offer to save a meal logged again and again, worked
/// out again only when what it reads changes: it holds each meal of the
/// last two weeks against every other, too much for every pass of the quick
/// log (a focus change, a toast, an Undo), where it ran while the row showed
/// (review 2026-11-29). A plain object, so the body can keep it up to date.
final class SavedMealOfferMemo {
    private var key: Int?
    private var offer: SavedMealRepeat?

    /// The offer for the log as it is (`SavedMealSuggestions.repeatedMeal`).
    func offer(daily: DailyStore, now: Date = Date()) -> SavedMealRepeat? {
        let calendar = Calendar.current
        // A day either side of the offer's 14, so a meal at the window's
        // edge still changes the key.
        let since = calendar.date(byAdding: .day, value: -(SavedMealSuggestions.offerDays + 1), to: now) ?? now
        var hasher = Hasher()
        for meal in daily.meals where meal.date >= since { hasher.combine(meal) }
        hasher.combine(daily.savedMeals)
        hasher.combine(SavedMealSuggestions.dismissedOffers)
        hasher.combine(calendar.startOfDay(for: now))
        let key = hasher.finalize()
        if key != self.key {
            self.key = key
            offer = SavedMealSuggestions.repeatedMeal(in: daily.meals, saved: daily.savedMeals, now: now)
        }
        return offer
    }
}

// MARK: - THIS MEAL's toggle

/// In the quick log's THIS MEAL, above Log meal: "Also save to My meals".
/// On, Log meal logs the meal and saves it (its name, foods at their
/// portions and meal of the day), first in the row. Off, and grey, when My
/// meals is full. For foods already saved at about these portions
/// (`alreadySaved`), "In My meals" with that meal's name instead of the
/// switch: on, it saved a second copy (QA 2026-11-29).
struct SavedMealAlsoSaveRow: View {
    @Binding var isOn: Bool
    /// The saved meal these foods already are
    /// (`SavedMealSuggestions.savedMeal(matching:in:)`), if any.
    var alreadySaved: SavedMeal? = nil

    @Environment(DailyStore.self) private var daily

    var body: some View {
        if let alreadySaved {
            HStack(spacing: 12) {
                icon(filled: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "In My meals", comment: "Meal editor: the meal was logged from (or saved as) one of My meals"))
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                    Text(alreadySaved.displayName)
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .accessibilityElement(children: .combine)
        } else {
            toggle
        }
    }

    private func icon(filled: Bool) -> some View {
        Image(systemName: filled ? "bookmark.fill" : "bookmark")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(FoodPalette.energyEnd)
            .frame(width: 34, height: 34)
            .background(Circle().fill(FoodPalette.energyEnd.opacity(0.14)))
            .accessibilityHidden(true)
    }

    private var toggle: some View {
        let canSave = daily.canAddSavedMeal
        let on = isOn && canSave
        return Toggle(isOn: Binding(get: { on }, set: { isOn = $0 })) {
            HStack(spacing: 12) {
                icon(filled: on)
                VStack(alignment: .leading, spacing: 2) {
                    Text(SavedMealsRowText.alsoSave)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(canSave
                         ? String(localized: "Log it again with one tap", comment: "Meal editor: under Save to My meals, what saving does")
                         : SavedMealsRowText.full)
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(DS.silver)
        .disabled(!canSave)
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

// MARK: - Sheets

extension View {
    /// The saved meal editor and the manage list, as the quick log presents
    /// them, with the stores they read. `onNew`: a new saved meal was saved
    /// (the row puts it first).
    func savedMealSheets(edit: Binding<SavedMealEdit?>, manages: Binding<Bool>,
                         onNew: @escaping (SavedMeal) -> Void) -> some View {
        modifier(SavedMealSheets(edit: edit, manages: manages, onNew: onNew))
    }
}

private struct SavedMealSheets: ViewModifier {
    @Binding var edit: SavedMealEdit?
    @Binding var manages: Bool
    var onNew: (SavedMeal) -> Void

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(AppleHealth.self) private var health: AppleHealth?

    func body(content: Content) -> some View {
        content
            .sheet(item: $edit) { edit in
                SavedMealEditor(edit: edit) { saved in
                    if edit.isNew { onNew(saved) }
                }
                .environment(daily)
                .environment(store)
                .environment(health)
            }
            .sheet(isPresented: $manages) {
                SavedMealsManageList()
                    .environment(daily)
                    .environment(store)
                    .environment(health)
            }
    }
}

// MARK: - Words

enum SavedMealsRowText {
    static var eyebrow: String {
        String(localized: "MY MEALS", comment: "Quick log Food tab: the section with the member's saved meals as photo cards")
    }

    static var editSpoken: String {
        String(localized: "Edit My meals", comment: "VoiceOver: the Edit button over the quick log's saved meals; opens the list to reorder or delete them")
    }

    static var invitation: String {
        String(localized: "Save meals you eat often and log them in one tap",
               comment: "Quick log Food tab: the dashed card in place of the saved meals while none are saved; opens the editor")
    }

    static var addHint: String {
        String(localized: "Opens the editor to save a meal", comment: "VoiceOver hint on Save a meal in the quick log")
    }

    static var full: String {
        String(localized: "Up to \(SavedMeal.maxCount) saved meals. Delete one to save another.",
               comment: "Quick log: the most saved meals one can keep; Edit over the row deletes one")
    }

    static var alsoSave: String {
        String(localized: "Also save to My meals", comment: "Quick log THIS MEAL: a switch; on, Log meal also saves the meal to My meals")
    }

    /// The submenu of a card's menu with the four meals.
    static var logAs: String {
        String(localized: "Log as", comment: "A saved meal's press-and-hold menu: a submenu with Breakfast, Lunch, Dinner and Snack; logs it to the one picked")
    }

    static var logHalf: String {
        String(localized: "Log ½ portion", comment: "A saved meal's press-and-hold menu: logs half of each food")
    }

    static var logOneAndAHalf: String {
        String(localized: "Log 1½ portions", comment: "A saved meal's press-and-hold menu: logs one and a half times each food")
    }

    /// "Log as breakfast", a card's VoiceOver action.
    static func logAsSpoken(_ slot: MealSlot) -> String {
        switch slot {
        case .breakfast: return String(localized: "Log as breakfast", comment: "VoiceOver action on a saved meal's card: logs it to breakfast")
        case .lunch: return String(localized: "Log as lunch", comment: "VoiceOver action on a saved meal's card: logs it to lunch")
        case .dinner: return String(localized: "Log as dinner", comment: "VoiceOver action on a saved meal's card: logs it to dinner")
        case .snack: return String(localized: "Log as a snack", comment: "VoiceOver action on a saved meal's card: logs it as a snack")
        }
    }

    static var offerSaveHint: String {
        String(localized: "Opens it to add a photo or a name before saving", comment: "VoiceOver hint on Save to My meals in the meal editor")
    }

    static var offerDismiss: String {
        String(localized: "Don't offer this again", comment: "VoiceOver: the close button on the quick log's offer to save a meal logged again and again")
    }
}
