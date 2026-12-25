//
//  BalanceActionCard.swift
//  GymWorkout
//
//  What to do now on "How your score works" (2026-12-24): the one action
//  that raises the score fastest, or the step toward a first score, and
//  under it today's check-ins still open for the parts already scored. A
//  part without a score has its own in its card (`BalancePartCard`).
//

import SwiftUI

struct BalanceActionCard: View {
    /// The lowest part's action; nil in a paused week.
    let action: BalanceAction?
    /// There's a score below 100. Without one, the action leads to it.
    let canRise: Bool
    let offers: [BalanceAction]
    let perform: (BalanceAction) -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let action {
                BalanceActionRow(action: action,
                                 lead: canRise
                                     ? String(localized: "To raise it fastest", comment: "Balance sheet: the small line over the one action that raises the Eat · Sleep · Train score the most: To raise it fastest / 1.15 L of water to go today.")
                                     : String(localized: "Next step", comment: "Balance sheet: the step toward a Balance"),
                                 perform: perform)
                    .padding(.vertical, 14)
            }
            ForEach(offers.indices, id: \.self) { index in
                if index > 0 || action != nil { ProgressRule(inset: 0) }
                BalanceActionRow(action: offers[index], perform: perform)
                    .padding(.vertical, 10)
            }
        }
        .padding(.leading, layout.value(18, 20))
        .padding(.trailing, layout.value(14, 16))
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressCard()
    }
}

/// An action in its own words, its button beside them, or under them where
/// the two don't fit. Some have nothing to tap.
struct BalanceActionRow: View {
    let action: BalanceAction
    /// The small line over the card's main action, which is larger, with a
    /// black button. The others have a grey one.
    var lead: String?
    let perform: (BalanceAction) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let title = action.buttonTitle {
            if typeSize.isAccessibilitySize {
                stacked(title)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        words
                            // Room for a few words a line is enough beside
                            // the button.
                            .frame(minWidth: 0, idealWidth: 130 * typeSize.goalScale, maxWidth: .infinity, alignment: .leading)
                        button(title)
                            .fixedSize()
                    }
                    stacked(title)
                }
            }
        } else {
            words.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func stacked(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            words
            button(title)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let lead {
                Text(verbatim: lead)
                    .goalFont(layout.value(13, 14.5))
                    .foregroundStyle(ProgressTone.text2)
            }
            Text(verbatim: action.text)
                .goalFont(lead == nil ? layout.value(15, 16.5) : layout.value(17, 19), lead == nil ? .medium : .semibold)
                .trackingEm(-0.014, size: 17)
                .foregroundStyle(DS.silver)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func button(_ title: String) -> some View {
        Button { perform(action) } label: {
            if lead == nil {
                SheetPill(title: title)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            } else {
                Text(verbatim: title)
                    .goalFont(layout.value(16, 17), .semibold)
                    .foregroundStyle(DS.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 18)
                    .frame(minHeight: layout.value(44, 48))
                    .background(Capsule().fill(DS.silver))
                    .contentShape(Capsule())
            }
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 24)
    }
}
