//
//  SavedMealCard.swift
//  GymWorkout
//
//  A saved meal as a photo card (2026-11-29, the owner's layout "A · Thẻ
//  ảnh"), the one look the quick log's My meals row and the tab bar's
//  hold-the-button popup share: the member's photo on top, square-ish and
//  rounded (with none, a soft gradient behind the main food's emoji), the
//  name on up to two lines and "1 bowl · 477 kcal" under it.
//
//  - The best suggestion wears an accent border and a short badge on its
//    photo ("Usually 7:30", "For dinner"), only when the host says so
//    (`SavedMealSuggestions`).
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
    /// The accent border of the top suggestion.
    var highlighted = false
    /// "Add photo" on a card with no photo (a meal just saved).
    var addPhotoHint = false
    /// Bumped as the card is logged: the check mark is drawn in over the
    /// photo and the card pops. The first value never plays.
    var stamp = 0
    var width: CGFloat = SavedMealCard.width
    /// The app's language, for the amount words ("1 bowl", "1 tô").
    var locale = AIService.appLocale

    /// Where no row width is known (previews, the debug gallery); a row
    /// works its cards' width out from its own (`width(forRow:)`).
    static let width: CGFloat = 108
    static let cornerRadius: CGFloat = 18
    /// The space between cards in a row.
    static let spacing: CGFloat = 10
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
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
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
        .background(shape.fill(DS.silver.opacity(0.05)))
        .overlay(shape.strokeBorder(highlighted ? FoodPalette.energyEnd.opacity(0.85) : DS.silver.opacity(0.08),
                                    lineWidth: highlighted ? 1.5 : 1))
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
                .font(.ui(13.5, .semibold))
                .foregroundStyle(DS.silver.opacity(dimmed ? 0.8 : 1))
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
            // Down to three quarters of its size, as far as it shrank
            // before ("1 plate · 659 kcal" on a 104 pt card), in steps, since
            // a shrinking line can't be measured against the energy alone.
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
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(_ words: String, size: CGFloat) -> some View {
        Text(words)
            .font(.ui(size, .medium))
            .monospacedDigit()
            .foregroundStyle(DS.silver.opacity(0.6))
            .lineLimit(1)
    }
}

/// The top suggestion's reason on its photo: white on the accent, so it
/// reads on any photo. Its full words where they fit ("Thường lúc 7:30"),
/// else the short ones ("Thường 19:00", which a two-digit hour needs on a
/// card's photo), shrinking a little before they'd be cut.
struct SavedMealBadgeChip: View {
    var badge: SavedMealBadge

    /// The accent pink, a shade deeper in dark mode: white 10.5 pt text on
    /// dark mode's brighter `energyEnd` (#FF4F9A) was 3.1:1, under the 4.5:1
    /// small text needs (review 2026-11-29); #C81E6A is about 5.5:1, and
    /// light mode's #DB2777 about 4.6:1. The card's border keeps `energyEnd`.
    static let fill = Color(light: 0xDB2777, dark: 0xC81E6A)

    var body: some View {
        ViewThatFits(in: .horizontal) {
            chip(badge.text)
                .fixedSize()
            chip(badge.shortText)
        }
        .accessibilityHidden(true)
    }

    private func chip(_ words: String) -> some View {
        Text(words)
            .font(.ui(10.5, .bold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .background(Capsule().fill(Self.fill))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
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
                .foregroundStyle(FoodPalette.energyStart)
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

/// A saved meal's photo filling its frame; with none, a soft gradient in
/// its main food's colours behind that food's emoji (`SavedMealLook`).
/// `image` stands in for the saved photo (the editor's draft). Otherwise a
/// card-sized copy, read and decoded off the main thread the first time
/// (`SavedMealPhotoStore.thumbnail`), the gradient showing for that moment:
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

/// The gradient and emoji of a saved meal with no photo.
struct SavedMealPlaceholder: View {
    var meal: SavedMeal
    var emojiSize: CGFloat = 40

    var body: some View {
        let palette = SavedMealLook.palette(for: meal)
        LinearGradient(colors: [palette.top, palette.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                // A plate under the emoji.
                Circle()
                    .fill(.white.opacity(0.22))
                    .frame(width: emojiSize * 1.75, height: emojiSize * 1.75)
            }
            .overlay {
                Text(verbatim: SavedMealLook.emoji(for: meal))
                    .font(.system(size: emojiSize))
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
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
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(DS.silver.opacity(0.04))
                .frame(width: photoWidth, height: SavedMealCard.photoHeight(width))
                .overlay { SavedMealCameraPlusGlyph(size: 24).foregroundStyle(DS.silver.opacity(0.7)) }
            SavedMealCardText(title: SavedMealText.addTitle, detail: " ", dimmed: true)
        }
        .padding(6)
        .padding(.bottom, 4)
        .frame(width: width, alignment: .leading)
        .overlay(shape.strokeBorder(DS.silver.opacity(0.25), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])))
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
                    .symbolRenderingMode(.hierarchical)
                    .background(Circle().fill(DS.surface).padding(1))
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
    var locale = AIService.appLocale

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
        .background(DS.surface)
    }
}

/// The fit against the plan's share: a check when it fits, an arrow up or
/// down by how much it's off, and the share beside it.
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
        fit.kind == .fits ? DS.rhythmDue : FoodPalette.energyStart
    }
}

// MARK: - Look and words

/// A saved meal's emoji and gradient when it has no photo.
enum SavedMealLook {
    struct Palette {
        let top: Color
        let bottom: Color
    }

    /// Six soft gradients, light and dark, by the kind of the main food.
    static let palettes: [Palette] = [
        // Broths, noodles, stews: peach to coral.
        Palette(top: Color(light: 0xFFE3CC, dark: 0x4A2E22), bottom: Color(light: 0xFFB59A, dark: 0x6E3727)),
        // Rice, grains, bread: cream to amber.
        Palette(top: Color(light: 0xFFF1C9, dark: 0x463B1D), bottom: Color(light: 0xF6CB74, dark: 0x6C5420)),
        // Greens and fruit: mint to leaf.
        Palette(top: Color(light: 0xDDF5E3, dark: 0x1F3B2A), bottom: Color(light: 0xA3E0B5, dark: 0x2D5A3C)),
        // Dairy, eggs, sweets: lilac to sky.
        Palette(top: Color(light: 0xEDE6FF, dark: 0x2E2945), bottom: Color(light: 0xC3D3FF, dark: 0x2B3D63)),
        // Drinks and shakes: sky to teal.
        Palette(top: Color(light: 0xDDF3FF, dark: 0x1D3646), bottom: Color(light: 0x9CD8EA, dark: 0x22505E)),
        // Meat, fish and the rest: rose to peach.
        Palette(top: Color(light: 0xFFE4EC, dark: 0x45242F), bottom: Color(light: 0xFFC1AE, dark: 0x6A3437)),
    ]

    static func palette(for meal: SavedMeal) -> Palette {
        let category = meal.mainItem?.ref.flatMap { FoodTable.shared.entry(id: $0)?.category }
        switch category {
        case "noodle soup", "noodles", "soup", "stew", "curry", "dumplings": return palettes[0]
        case "rice dish", "grains", "bread", "sandwich", "pastry", "breakfast", "sushi", "pizza": return palettes[1]
        case "salad", "vegetable", "fruit", "tofu", "beans", "nuts": return palettes[2]
        case "dairy", "eggs", "dessert", "sweets": return palettes[3]
        case "drink", "supplement", "alcohol": return palettes[4]
        case "meat", "fish", "seafood", "grill", "fried": return palettes[5]
        default:
            // Steady for each meal, launch after launch.
            let seed = meal.id.uuidString.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
            return palettes[seed % palettes.count]
        }
    }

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
    /// foods · 650 kcal" for several.
    static func detail(_ meal: SavedMeal, locale: String) -> String {
        guard meal.items.count == 1, let item = meal.items.first else {
            return String(localized: "\(meal.items.count) foods · \(meal.kcal) kcal",
                          comment: "My meals: a saved meal's card line: how many foods and its energy: 3 foods · 650 kcal")
        }
        guard let words = MealReviewFood(saved: item, mealSource: .manual, locale: locale).amountWords(locale: locale),
              !words.isEmpty else {
            return String(localized: "\(meal.kcal) kcal", comment: "A food's energy: 459 kcal")
        }
        return String(localized: "\(words) · \(meal.kcal) kcal", comment: "A food by amount: 1 bowl · 459 kcal")
    }

    /// The energy alone, where a card has no room for the amount too:
    /// "477 kcal".
    static func energy(_ meal: SavedMeal) -> String {
        String(localized: "\(meal.kcal) kcal", comment: "A food's energy: 459 kcal")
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
        let base = String(localized: "\(meal.displayName), \(meal.kcal) kcal",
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
            SavedMealCard(meal: pho, badge: .usually(minute: 450), highlighted: true)
            SavedMealCard(meal: pho, addPhotoHint: true)
            SavedMealAddCard()
        }
        .padding()
    }
    .background(DS.ink)
}
