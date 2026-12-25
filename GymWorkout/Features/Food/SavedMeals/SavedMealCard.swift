//
//  SavedMealCard.swift
//  GymWorkout
//
//  A saved meal as a photo card (2026-11-29, the owner's layout "A · Thẻ
//  ảnh"), the one look the quick log's My meals row and the tab bar's
//  hold-the-button popup share: the member's photo on top, square-ish and
//  rounded (with none, the main food's emoji on grey), the name on up to two
//  lines and "1 bowl · 477 kcal" under it.
//
//  - The best suggestion wears a short badge on its photo ("Usually 7:30",
//    "For dinner"), only when the host says so (`SavedMealSuggestions`).
//  - A tap logs it (the host's): bump `stamp` and a check mark is drawn in
//    over the photo as the card pops, then fades (`MotionKit`); Reduce
//    Motion keeps it still and just shows the mark.
//  - A meal just saved without a photo can say "Add photo" on its card.
//  - The cards are labels only: the host wraps them in its button, menu and
//    VoiceOver hint and actions. Each reads as one element, "Beef pho, 477
//    kcal, suggested for dinner" (`SavedMealText.spoken`).
//
//  Also here: the dashed "Save a meal" card the row ends with
//  (`SavedMealAddCard`), the same size, and the bigger card a long press
//  previews (`SavedMealPreview`), with the foods and the fit.
//

import SwiftUI
import UIKit

// MARK: - Card

struct SavedMealCard: View {
    var meal: SavedMeal
    /// The reason to show on its photo: pass it for the top suggestion only.
    var badge: SavedMealBadge? = nil
    /// It stands on a white card (the popup), so its own is grey.
    var isOnCard = false
    /// "Add photo" on a card with no photo (a meal just saved).
    var addPhotoHint = false
    /// Bumped as the card is logged: the check mark is drawn in over the
    /// photo and the card pops. The first value never plays.
    var stamp = 0
    var width: CGFloat = SavedMealCard.width
    /// The app's language, for the amount words ("1 bowl", "1 tô").
    var locale = FoodLanguage.tag

    /// Where no row width is known (previews, the debug gallery); a row
    /// works its cards' width out from its own (`width(forRow:)`).
    static let width: CGFloat = 108
    static let cornerRadius: CGFloat = 19
    static let photoRadius: CGFloat = 14
    /// The space between cards in a row.
    static let spacing: CGFloat = 9
    /// The edge of a card that isn't there yet ("Save a meal").
    static let dashes = Color(hex: 0x7F848A, opacity: 0.42)
    static let dashStyle = StrokeStyle(lineWidth: 1.6, dash: [5, 4.5])
    /// The widest a card gets, and how much of the next one shows at the
    /// row's edge, as a share of a card.
    static let maxWidth: CGFloat = 112
    static let peek: CGFloat = 0.25

    /// A card's width in a row `rowWidth` wide whose first card starts
    /// `leading` in: three whole cards (more on a wider screen, at most 112
    /// pt each) and a quarter of the next peeking at the edge, so the row
    /// reads as one that scrolls on every phone (review 2026-11-29: at a
    /// fixed 108 pt the fourth card showed 4-15 pt on most iPhones and none
    /// on an SE). Never under `minimum`; where one more card would take them
    /// under it, the whole cards stay at 112 pt and more of the next shows.
    static func width(forRow rowWidth: CGFloat, leading: CGFloat = 0, minimum: CGFloat = 96) -> CGFloat {
        let room = rowWidth - leading
        guard room.isFinite, room > 0 else { return width }
        var count: CGFloat = 3
        while true {
            let fitted = ((room - count * spacing) / (count + peek)).rounded(.down)
            if fitted <= maxWidth {
                return fitted >= minimum ? fitted : count > 3 ? maxWidth : minimum
            }
            count += 1
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        let photoWidth = width - 12
        VStack(alignment: .leading, spacing: 7) {
            SavedMealPhoto(meal: meal, emojiSize: photoWidth * 0.38)
                .frame(width: photoWidth, height: Self.photoHeight(width))
                .clipShape(RoundedRectangle(cornerRadius: Self.photoRadius, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if let badge { SavedMealBadgeChip(badge: badge).padding(6) }
                }
                .overlay(alignment: .bottom) {
                    if addPhotoHint, meal.photoID == nil { SavedMealAddPhotoHint().padding(.bottom, 7) }
                }
                .overlay { SavedMealStamp(trigger: stamp) }
            SavedMealCardText(title: meal.displayName, detail: SavedMealText.detail(meal, locale: locale),
                              energy: SavedMealText.energy(meal))
        }
        .padding(6)
        .padding(.bottom, 4)
        .frame(width: width, alignment: .leading)
        .background(shape.fill(isOnCard ? ProgressTone.track : DS.surfaceRaised))
        .contentShape(shape)
        .successPop(trigger: stamp)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SavedMealText.spoken(meal, badge: badge))
    }

    /// The photo's height on a card `width` wide: a little wider than tall.
    static func photoHeight(_ width: CGFloat) -> CGFloat {
        ((width - 12) * 0.86).rounded()
    }
}

/// The name on two lines (room kept for two, so a row's cards line up) and
/// the amount and energy under it: whole, a size smaller where it doesn't
/// fit, else the energy alone, which always shows (QA 2026-11-29: "≈ ¼ plate
/// · 206 kcal" was cut to "206 k…" on a card).
private struct SavedMealCardText: View {
    var title: String
    var detail: String
    /// The energy alone ("206 kcal"); nil where there's none to fall back on.
    var energy: String? = nil
    var dimmed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.ui(14, .semibold))
                .foregroundStyle(dimmed ? ProgressTone.text2 : DS.silver)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
            // Down to three quarters of its size, as far as it shrank
            // before ("1 plate · 659 kcal" on a 104 pt card), in steps, since
            // a shrinking line can't be measured against the energy alone.
            ZStack(alignment: .leading) {
                // A small line takes the tallest one's room: a row's cards
                // end on one line.
                line(" ", size: 11.5).hidden()
                ViewThatFits(in: .horizontal) {
                    line(detail, size: 11.5)
                    line(detail, size: 10.5)
                    line(detail, size: 9.5)
                    line(detail, size: 8.75)
                    if let energy {
                        line(energy, size: 11.5)
                            // The last resort, on the narrowest card.
                            .minimumScaleFactor(0.75)
                    }
                }
            }
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(_ words: String, size: CGFloat) -> some View {
        Text(words)
            .font(.ui(size, .medium))
            .monospacedDigit()
            .foregroundStyle(ProgressTone.text2)
            .lineLimit(1)
    }
}

/// The top suggestion's reason on its photo: white on black, so it reads on
/// any photo. Its full words where they fit ("Thường lúc 7:30"), else the
/// short ones ("Thường 19:00", which a two-digit hour needs on a card's
/// photo), else a clock and the time alone, which is never cut.
struct SavedMealBadgeChip: View {
    var badge: SavedMealBadge

    private static let fill = Color(hex: 0x08090A, opacity: 0.82)

    var body: some View {
        ViewThatFits(in: .horizontal) {
            chip(badge.text)
                .fixedSize()
            if let time = badge.time {
                chip(badge.shortText)
                    .fixedSize()
                chip(time, clock: true)
                    .fixedSize()
            }
            chip(badge.shortText)
        }
        .accessibilityHidden(true)
    }

    private func chip(_ words: String, clock: Bool = false) -> some View {
        HStack(spacing: 4) {
            if clock {
                Image(systemName: "clock.fill")
                    .font(.system(size: 9, weight: .bold))
            }
            Text(words)
                .font(.ui(11, .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(Self.fill))
    }
}

/// "Add photo" on a card with none.
private struct SavedMealAddPhotoHint: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "camera.fill")
                .font(.system(size: 9, weight: .bold))
            Text("Add photo", comment: "My meals: a small hint on the card of a meal just saved without a photo")
                .font(.ui(10.5, .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(Color.black.opacity(0.75))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(.white.opacity(0.88)))
        .accessibilityHidden(true)
    }
}

/// The check mark drawn in over a card's photo as it's logged (owner-
/// approved motion, 2026-11-29): a white disc pops in, the mark draws along
/// its stroke, both fade after a moment. Reduce Motion: the mark shows and
/// fades, nothing scales.
private struct SavedMealStamp: View {
    var trigger: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var drawn = false
    /// The value it was made with, or last played: a card made again (a
    /// lazy row scrolled back) never replays an old stamp.
    @State private var played: Int

    init(trigger: Int) {
        self.trigger = trigger
        _played = State(initialValue: trigger)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.94))
                .frame(width: 36, height: 36)
                .shadow(color: .black.opacity(0.2), radius: 6, y: 2)
            DrawnCheck(size: 15, weight: .heavy, waiting: !drawn)
                .foregroundStyle(ProgressTone.reached)
        }
        .scaleEffect(shown || reduceMotion ? 1 : 0.5)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: trigger) {
            // The value it appeared with is the card appearing, not a log.
            let mine = trigger
            guard mine != played else { return }
            played = mine
            drawn = false
            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.3, bounce: 0.4)) { shown = true }
            drawn = true
            do {
                try await Task.sleep(for: .milliseconds(1_200))
                withAnimation(.easeOut(duration: 0.3)) { shown = false }
                try await Task.sleep(for: .milliseconds(350))
                drawn = false
            } catch {
                // Cut short by the card going away: nothing left up. By a
                // newer log: that one plays on.
                if played == mine {
                    shown = false
                    drawn = false
                }
            }
        }
    }
}

// MARK: - Photo

/// A saved meal's photo filling its frame; with none, its main food's emoji
/// on grey (`SavedMealLook`).
/// `image` stands in for the saved photo (the editor's draft). Otherwise a
/// card-sized copy, read and decoded off the main thread the first time
/// (`SavedMealPhotoStore.thumbnail`), the emoji showing for that moment:
/// a row or popup of thirty cards had read and decoded thirty 640 px JPEGs
/// on the main thread as it came up (review 2026-11-29). `full`: the stored
/// photo itself, for the long press's bigger preview.
struct SavedMealPhoto: View {
    var meal: SavedMeal
    var image: UIImage?? = nil
    var emojiSize: CGFloat = 40
    var full = false

    /// The card-sized copy once it's made, for the photo it was made from.
    @State private var loaded: (id: UUID, image: UIImage)?

    var body: some View {
        let photo: UIImage? = image ?? stored
        Group {
            if let photo {
                Color.clear
                    .overlay {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
            } else {
                SavedMealPlaceholder(meal: meal, emojiSize: emojiSize)
            }
        }
        .accessibilityHidden(true)
        .task(id: image == nil && !full ? meal.photoID : nil) {
            guard image == nil, !full, let id = meal.photoID, SavedMealPhotoStore.cachedThumbnail(id: id) == nil else { return }
            guard let made = await SavedMealPhotoStore.thumbnail(id: id), !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.15)) { loaded = (id, made) }
        }
    }

    /// The saved photo: the full one, or the card-sized copy when it's made
    /// (from memory only: nothing is read from disk here).
    private var stored: UIImage? {
        guard let id = meal.photoID else { return nil }
        if full { return SavedMealPhotoStore.photo(id: id) }
        return SavedMealPhotoStore.cachedThumbnail(id: id) ?? (loaded?.id == id ? loaded?.image : nil)
    }
}

/// A saved meal with no photo.
struct SavedMealPlaceholder: View {
    var meal: SavedMeal
    var emojiSize: CGFloat = 40

    var body: some View {
        Color(light: 0xECEEF1, dark: 0x2A2E33)
            .overlay {
                Text(verbatim: SavedMealLook.emoji(for: meal))
                    .font(.system(size: emojiSize))
            }
    }
}

// MARK: - Add card

/// The dashed card at the end of the row: "Save a meal", a camera with a
/// plus, the same size as a meal's card (its text keeps the same two lines
/// and a blank second line). A label: the host's button opens the editor.
struct SavedMealAddCard: View {
    var width: CGFloat = SavedMealCard.width

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: SavedMealCard.cornerRadius, style: .continuous)
        let photoWidth = width - 12
        VStack(alignment: .leading, spacing: 7) {
            Color.clear
                .frame(width: photoWidth, height: SavedMealCard.photoHeight(width))
                .overlay { SavedMealCameraPlusGlyph(size: 24).foregroundStyle(ProgressTone.text2) }
            SavedMealCardText(title: SavedMealText.addTitle, detail: " ", dimmed: true)
        }
        .padding(6)
        .padding(.bottom, 4)
        .frame(width: width, alignment: .leading)
        .overlay(shape.strokeBorder(SavedMealCard.dashes, style: SavedMealCard.dashStyle))
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SavedMealText.addTitle)
    }
}

/// A camera with a small plus: saving a meal, with its photo.
struct SavedMealCameraPlusGlyph: View {
    var size: CGFloat = 24

    var body: some View {
        Image(systemName: "camera")
            .font(.system(size: size, weight: .regular))
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .background(Circle().fill(DS.surfaceRaised).padding(-1.5))
                    .offset(x: size * 0.22, y: size * 0.18)
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

/// What a long press on a card previews above its menu: the photo bigger,
/// the name, the foods with their amounts, the energy and macros, and the
/// fit against the plan's share for the meal at hand (`SavedMealFit`).
struct SavedMealPreview: View {
    var meal: SavedMeal
    var badge: SavedMealBadge? = nil
    var fit: SavedMealFit? = nil
    var locale = FoodLanguage.tag

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The cards' shape (a little wider than tall), so the plate the
            // camera's square guide framed isn't cut at the top and bottom
            // (a 280 × 190 frame took 16 % off each).
            SavedMealPhoto(meal: meal, emojiSize: 64, full: true)
                .frame(width: 280, height: (280 * 0.86).rounded())
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if let badge { SavedMealBadgeChip(badge: badge).padding(10) }
                }
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(meal.displayName)
                        .font(.ui(18, .bold))
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    BigValue(value: meal.kcal.formatted(),
                             unit: String(localized: "kcal", comment: "Unit: kilocalories, beside a meal's energy"), size: 20)
                        .fixedSize()
                }
                // The name gives way to the amount, which always shows.
                ForEach(meal.items.prefix(4)) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(item.name)
                            .font(.ui(13))
                            .foregroundStyle(DS.silver.opacity(0.75))
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text(SavedMealText.foodAmount(item, locale: locale))
                            .font(.ui(12.5))
                            .monospacedDigit()
                            .foregroundStyle(DS.silver.opacity(0.55))
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                if meal.items.count > 4 {
                    Text(String(localized: "+ \(meal.items.count - 4) more", comment: "My meals: under the first four foods of a saved meal's preview, how many more: + 2 more"))
                        .font(.ui(13))
                        .foregroundStyle(DS.silver.opacity(0.55))
                }
                if meal.carriesMacros {
                    Text("P \(meal.proteinG) g · F \(meal.fatG) g · C \(meal.carbsG) g",
                         comment: "A meal's macros, one letter each: P protein, F fat, C carbs (P 38 g · F 15 g · C 57 g)")
                        .font(.ui(12.5, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DS.silver.opacity(0.6))
                }
                if let fit { SavedMealFitLine(fit: fit) }
            }
            .padding(.horizontal, 4)
        }
        .padding(12)
        .frame(width: 304, alignment: .leading)
        .background(DS.surfaceRaised)
    }
}

/// The fit against the plan's share: a green check when it fits, an orange
/// arrow up or down by how much it's off, and the share beside it.
struct SavedMealFitLine: View {
    var fit: SavedMealFit

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint)
            // The share beside the verdict where both fit on one line (the
            // editor), else under it (a card's preview), never the verdict
            // broken over two lines.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    verdict
                    guide
                }
                .fixedSize()
                VStack(alignment: .leading, spacing: 2) {
                    verdict
                    guide
                }
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fit.spoken)
    }

    private var verdict: some View {
        Text(fit.text)
            .font(.ui(13, .semibold))
            .foregroundStyle(DS.silver.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var guide: some View {
        if fit.kind != .fits {
            Text(fit.guideText)
                .font(.ui(12.5))
                .foregroundStyle(DS.silver.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var symbol: String {
        switch fit.kind {
        case .fits: return "checkmark.circle.fill"
        case .over: return "arrow.up.circle.fill"
        case .under: return "arrow.down.circle.fill"
        }
    }

    private var tint: Color {
        fit.kind == .fits ? ProgressTone.reached : ProgressTone.missed
    }
}

// MARK: - Look and words

/// A saved meal's emoji when it has no photo.
enum SavedMealLook {
    /// The main food's emoji (`FoodEmoji`, then its name's words and kind).
    static func emoji(for meal: SavedMeal) -> String {
        guard let item = meal.mainItem else { return "🍽️" }
        if let ref = item.ref, let own = FoodEmoji.byID[ref] { return own }
        return MealFoodLook.emoji(for: MealReviewFood(saved: item, mealSource: .manual, locale: "en"))
    }
}

/// My meals' words shared by the cards, the row and the popup.
enum SavedMealText {
    /// The dashed card's title.
    static var addTitle: String {
        String(localized: "Save a meal", comment: "My meals: the dashed card at the end of the row and the popup's button; opens the editor to save a meal")
    }

    /// "1 bowl · 477 kcal" for a meal of one food (its amount words), "3
    /// foods · 650 kcal" for several; without the energy for a member who
    /// hides calorie numbers.
    static func detail(_ meal: SavedMeal, locale: String) -> String {
        let hidesCalories = BalanceSettings.shared.hidesCalories
        guard meal.items.count == 1, let item = meal.items.first else {
            guard !hidesCalories else {
                return String(localized: "\(meal.items.count) foods",
                              comment: "My meals: a saved meal's card line for a member who hides calorie numbers: how many foods, 2 or more: 3 foods")
            }
            return String(localized: "\(meal.items.count) foods · \(meal.kcal) kcal",
                          comment: "My meals: a saved meal's card line: how many foods, 2 or more (one food shows its amount instead), and its energy: 3 foods · 650 kcal")
        }
        let words = MealReviewFood(saved: item, mealSource: .manual, locale: locale).amountWords(locale: locale) ?? ""
        guard !hidesCalories else { return words }
        guard !words.isEmpty else {
            return String(localized: "\(meal.kcal) kcal", comment: "A food's energy: 459 kcal")
        }
        return String(localized: "\(words) · \(meal.kcal) kcal", comment: "A food by amount: 1 bowl · 459 kcal")
    }

    /// The energy alone, where a card has no room for the amount too:
    /// "477 kcal". Nil for a member who hides calorie numbers.
    static func energy(_ meal: SavedMeal) -> String? {
        BalanceSettings.shared.hidesCalories ? nil : String(localized: "\(meal.kcal) kcal", comment: "A food's energy: 459 kcal")
    }

    /// One food's amount and energy in the preview, beside its name: "1
    /// bowl · 477 kcal", "220 g · 286 kcal" with no amount words.
    static func foodAmount(_ item: MealEntry.Item, locale: String) -> String {
        let words = MealReviewFood(saved: item, mealSource: .manual, locale: locale).amountWords(locale: locale)
            ?? (item.grams > 0 ? String(localized: "\(item.grams) g", comment: "My meals: a food's grams (a saved meal's food, its suggested change): 220 g") : nil)
        guard let words, !words.isEmpty else {
            return String(localized: "\(item.kcal) kcal", comment: "A food's energy: 459 kcal")
        }
        return String(localized: "\(words) · \(item.kcal) kcal", comment: "A food by amount: 1 bowl · 459 kcal")
    }

    /// What VoiceOver reads for a card: "Beef pho, 477 kcal, suggested for
    /// dinner".
    static func spoken(_ meal: SavedMeal, badge: SavedMealBadge? = nil) -> String {
        let base = BalanceSettings.shared.hidesCalories ? meal.displayName
            : String(localized: "\(meal.displayName), \(meal.kcal) kcal",
                     comment: "VoiceOver: a saved meal's card: its name and energy: Beef pho, 477 kcal")
        guard let badge else { return base }
        return "\(base), \(badge.spoken)"
    }
}

// MARK: - Previews

#Preview("My meals cards") {
    let items = [MealEntry.Item(name: "Phở bò tái", grams: 674, kcal: 477, proteinG: 31, fatG: 8, carbsG: 72,
                                ref: "vn.pho_bo_tai", basis: "table", unit: "g")]
    let pho = SavedMeal(name: "Phở bò tái", items: items, slot: .breakfast)
    return ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: SavedMealCard.spacing) {
            SavedMealCard(meal: pho, badge: .usually(minute: 450))
            SavedMealCard(meal: pho, addPhotoHint: true)
            SavedMealAddCard()
        }
        .padding()
    }
    .background(DS.ink)
}
