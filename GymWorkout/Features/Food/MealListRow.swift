//
//  MealListRow.swift
//  GymWorkout
//
//  One of the day's meals as the Food page and the quick log list it
//  (2026-12-24): a round picture, its name, which meal it was and when, and
//  its energy. Its macros, its foods and whether it was scanned or typed are
//  in the meal itself, a tap away.
//

import SwiftUI

extension MealEntry {
    /// What the member called it, "Meal" when it has no name.
    var shownTitle: String { title.isEmpty ? String(localized: "Meal") : title }

    /// "Lunch · 12:05".
    var whenLine: String { "\(mealSlot.title) · \(date.formatted(date: .omitted, time: .shortened))" }

    /// Its main food's emoji, the one giving the most energy.
    var emoji: String {
        guard let item = items.max(by: { $0.kcal < $1.kcal }) else { return "🍽️" }
        if let ref = item.ref, let own = FoodEmoji.byID[ref] { return own }
        return MealFoodLook.emoji(for: MealReviewFood(saved: item, mealSource: source, locale: FoodLanguage.tag))
    }
}

struct MealListRow: View {
    var meal: MealEntry
    /// Off for a member who hides calorie numbers.
    var showsEnergy = true

    var body: some View {
        LoggedRow(title: meal.shownTitle, detail: meal.whenLine,
                  figure: showsEnergy ? ProgressFigure(meal.kcal.formatted(), small: " " + String(localized: "kcal")) : nil) {
            MealPicture(meal: meal)
        }
    }
}

/// Something the member logged: a round picture, its name, when, and how
/// much at the end.
struct LoggedRow<Picture: View>: View {
    var title: String
    var detail: String
    var figure: ProgressFigure?
    @ViewBuilder var picture: Picture

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // The amount goes under the name where large text leaves it no room.
        let stacked = typeSize.isAccessibilitySize
        HStack(spacing: layout.value(13, 15)) {
            picture
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: title)
                    .goalFont(layout.value(16, 17), .semibold)
                    .trackingEm(-0.012, size: 16)
                    .foregroundStyle(DS.silver)
                    .lineLimit(stacked ? 3 : 2)
                Text(verbatim: detail)
                    .goalFont(layout.value(13, 14), .medium, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .lineLimit(stacked ? 2 : 1)
                    .minimumScaleFactor(0.8)
                if stacked { amount.padding(.top, 2) }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !stacked { amount.fixedSize() }
        }
        .padding(.vertical, 10)
        .frame(minHeight: 66)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var amount: some View {
        if let figure {
            figure.text(size: layout.value(17, 18) * typeSize.goalScale, small: layout.value(13.5, 14.5) * typeSize.goalScale)
                .monospacedDigit()
                .lineLimit(1)
        }
    }
}

/// The grey round a row has where there's no photo, a symbol in it.
struct LoggedGlyph<Symbol: View>: View {
    @ViewBuilder var symbol: Symbol

    @Environment(\.dsLayout) private var layout

    var body: some View {
        symbol
            .foregroundStyle(DS.silver)
            .frame(width: layout.value(44, 50), height: layout.value(44, 50))
            .background(Circle().fill(ProgressTone.track))
            .accessibilityHidden(true)
    }
}

/// A meal's photo in a circle; with none, its main food's emoji on grey.
struct MealPicture: View {
    var meal: MealEntry

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let size = layout.value(44, 50) as CGFloat
        Group {
            if let photo = MealPhotoStore.photo(for: meal.id) {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(verbatim: meal.emoji)
                    .font(.system(size: size * 0.52))
                    .frame(width: size, height: size)
                    .background(ProgressTone.track)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// A meal of the day with nothing logged: its symbol in a grey ring, the
/// size of a meal's picture.
struct EmptyMealPicture: View {
    var slot: MealSlot

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let size = layout.value(44, 50) as CGFloat
        StyledSymbol(name: slot.symbol, size: size * 0.4, weight: .semibold)
            .foregroundStyle(ProgressTone.text2)
            .frame(width: size, height: size)
            .background(Circle().strokeBorder(ProgressTone.idle, lineWidth: 2))
            .accessibilityHidden(true)
    }
}
