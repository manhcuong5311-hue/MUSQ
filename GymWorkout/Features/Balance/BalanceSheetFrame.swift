//
//  BalanceSheetFrame.swift
//  GymWorkout
//
//  What "How your score works", the pages inside it and the two check-ins
//  over it are set in (2026-12-24): the title that stays while the page
//  scrolls under it, one column of cards, a card of plain text, and the
//  words of a row.
//

import SwiftUI

extension View {
    /// The sheet's title over the page it scrolls, on Progress's ground.
    func balanceTitleBar(_ title: String, button: String, maxWidth: CGFloat, close: @escaping () -> Void) -> some View {
        modifier(BalanceTitleBar(title: title, button: button, maxWidth: maxWidth, close: close))
    }
}

private struct BalanceTitleBar: ViewModifier {
    let title: String
    let button: String
    let maxWidth: CGFloat
    let close: () -> Void

    @Environment(\.dsLayout) private var layout
    @State private var scrolled = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > 6
            } action: { _, now in
                scrolled = now
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                SheetTitleBar(title: title, button: button, isQuiet: true, action: close)
                    // It has margins of its own, 16 wider than the column's.
                    .dsReadable(maxWidth + 32)
                    .padding(.horizontal, layout.isRegular ? layout.gutter - 16 : 0)
                    .background { ProgressTopStrip(shown: scrolled) }
            }
            .progressGround()
    }
}

/// The cards of a page, one under another.
struct BalanceColumn<Content: View>: View {
    var maxWidth = BalanceSheet.maxWidth
    @ViewBuilder let content: Content

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(spacing: layout.value(10, 14)) { content }
            .dsReadable(maxWidth)
            .padding(.horizontal, layout.isRegular ? layout.gutter : 16)
            .padding(.top, 6)
            .padding(.bottom, 32)
    }
}

/// A few paragraphs, under what they're about.
struct BalanceTextCard: View {
    var pillar: BalancePillar?
    var title: String?
    let texts: [String]

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let name = title ?? pillar?.title {
                HStack(spacing: 9) {
                    if let pillar {
                        StyledSymbol(name: pillar.symbol, size: 17 * min(typeSize.goalScale, 1.3))
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: name)
                        .goalFont(layout.value(16, 18), .semibold)
                        .trackingEm(-0.012, size: 16)
                        .accessibilityAddTraits(.isHeader)
                }
                .foregroundStyle(DS.silver)
            }
            ForEach(texts, id: \.self) { text in
                Text(verbatim: text)
                    .goalFont(layout.value(15, 16.5))
                    .cssLineHeight(15, 1.42)
                    .foregroundStyle(DS.silver.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(layout.value(16, 20))
        .progressCard()
    }
}

/// A row's title with a quieter line under it.
struct BalanceRowWords: View {
    let title: String
    var detail: String?

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title)
                .goalFont(layout.value(16, 18), .semibold)
                .trackingEm(-0.012, size: 16)
                .foregroundStyle(DS.silver)
            if let detail {
                Text(verbatim: detail)
                    .goalFont(layout.value(13, 14.5))
                    .foregroundStyle(ProgressTone.text2)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
