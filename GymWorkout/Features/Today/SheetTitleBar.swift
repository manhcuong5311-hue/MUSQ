//
//  SheetTitleBar.swift
//  GymWorkout
//
//  The pieces of the sheets Today opens (2026-12-24): the title large on the
//  left and the button that closes it on the right, with no bar behind them;
//  a group's heading and the small line under it; the rows of their white
//  cards, the black button across one, a slider, and the grey round button a
//  row ends with.
//

import SwiftUI

struct SheetTitleBar: View {
    let title: String
    let button: String
    var isOn = true
    /// Glass, on a sheet whose own buttons do the work and this one only
    /// closes it.
    var isQuiet = false
    let action: () -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: title)
                .goalFont(layout.value(22, 26), .bold)
                .trackingEm(-0.022, size: 22)
                .foregroundStyle(DS.silver)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button(action: action) {
                Text(verbatim: button)
                    .goalFont(15, .semibold)
                    .foregroundStyle(isQuiet ? DS.silver : DS.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 17)
                    .frame(minHeight: 36)
                    .background { capsule }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            .disabled(!isOn)
            .fixedSize()
        }
        .padding(.leading, 22)
        .padding(.trailing, layout.value(16, 18))
        .padding(.top, layout.value(22, 20))
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private var capsule: some View {
        if isQuiet {
            Capsule().fill(ProgressTone.glass)
                .overlay(Capsule().strokeBorder(ProgressTone.hairline, lineWidth: 1))
        } else {
            Capsule().fill(DS.silver.opacity(isOn ? 1 : 0.3))
        }
    }
}

/// The grey round button at a row's end, and "+" on a meal still to log.
struct RoundGlyph: View {
    let symbol: String
    var scale: CGFloat = 1

    @Environment(\.dsLayout) private var layout

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: layout.value(15, 18) * scale, weight: .bold))
            .foregroundStyle(DS.silver)
            .frame(width: layout.value(36, 46), height: layout.value(36, 46))
            .background(Circle().fill(ProgressTone.track))
    }
}

/// The black button across a card: what the sheet is for.
struct SheetMainButton: View {
    let title: String
    var isOn = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .goalFont(16.5, .semibold)
                .foregroundStyle(DS.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Capsule().fill(DS.silver))
                .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 26)
        .disabled(!isOn)
        .opacity(isOn ? 1 : 0.35)
    }
}

/// A slider in whole steps, without the row of marks iOS draws under a
/// stepped one. VoiceOver goes up and down by the step.
struct SheetSlider: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    let title: String
    /// The value as VoiceOver says it.
    let spoken: String

    var body: some View {
        let number = Binding(get: { Double(min(max(value, range.lowerBound), range.upperBound)) },
                             set: { value = Int(($0 / Double(step)).rounded()) * step })
        let bounds = Double(range.lowerBound)...Double(range.upperBound)
        Slider(value: number, in: bounds)
            .tint(DS.silver)
            .sensoryFeedback(.selection, trigger: value)
            .accessibilityRepresentation {
                Slider(value: number, in: bounds, step: Double(step)) { Text(verbatim: title) }
                    .accessibilityValue(spoken)
            }
    }
}

/// A small grey button inside a row: "Save", "Log".
struct SheetPill: View {
    let title: String

    var body: some View {
        Text(verbatim: title)
            .goalFont(14.5, .semibold)
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 15)
            .frame(minHeight: 36)
            .background(Capsule().fill(ProgressTone.track))
    }
}

// MARK: - Lists

/// A group's title over its card, with what goes at its end: a total, a
/// button.
struct SheetHeading<End: View>: View {
    let title: String
    @ViewBuilder let end: End

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: title)
                .goalFont(17, .semibold)
                .trackingEm(-0.012, size: 17)
                .foregroundStyle(DS.silver)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            end
                .goalFont(14, .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(1)
        }
        .textCase(nil)
        .listRowInsets(EdgeInsets(top: 14, leading: 6, bottom: 9, trailing: 8))
    }
}

extension SheetHeading where End == Text? {
    init(_ title: String, end: String? = nil) {
        self.init(title: title) { end.map { Text(verbatim: $0) } }
    }
}

/// The small line under a card.
struct SheetNote: View {
    let text: String

    static let insets = EdgeInsets(top: 8, leading: 8, bottom: 0, trailing: 8)

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(verbatim: text)
            .goalFont(13)
            .foregroundStyle(ProgressTone.text2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textCase(nil)
            .listRowInsets(Self.insets)
    }
}

extension View {
    /// A row of a List's white card, its rule as wide as what it holds.
    func sheetRow(leading: CGFloat = 14, trailing: CGFloat = 16) -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: leading, bottom: 0, trailing: trailing))
            .listRowBackground(DS.surfaceRaised)
            .listRowSeparatorTint(ProgressTone.hairline)
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            .alignmentGuide(.listRowSeparatorTrailing) { $0[.trailing] }
    }

    /// Something in a List with a ground of its own, or none: clear of the
    /// corners the List cuts, `vertical` from the row's top and bottom.
    func sheetClearRow(vertical: CGFloat = 6) -> some View {
        listRowInsets(EdgeInsets(top: vertical, leading: 0, bottom: vertical, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

// MARK: - Rows

/// Two pieces side by side, the last at the far edge, or one under the other
/// where they don't both fit whole. They stay the same views either way, so
/// an open date picker isn't closed by a day with a longer name.
struct SideOrStack: Layout {
    var spacing: CGFloat = 12
    var lineSpacing: CGFloat = 6
    /// Side by side on their first lines rather than their middles.
    var onBaselines = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let across = across(subviews)
        let width = proposal.width ?? across.width
        guard across.width > width else {
            return CGSize(width: width.isFinite ? width : across.width, height: across.height)
        }
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
        return CGSize(width: width, height: sizes.map(\.height).reduce(0, +) + lineSpacing * CGFloat(max(0, sizes.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let across = across(subviews)
        guard across.width > bounds.width + 0.5 else {
            for (index, subview) in subviews.enumerated() {
                let size = subview.dimensions(in: .unspecified)
                let x = index == 0 ? bounds.minX : bounds.maxX - size.width
                let y = onBaselines ? bounds.minY + across.baseline - size[.firstTextBaseline] : bounds.midY - size.height / 2
                subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: size.width, height: size.height))
            }
            return
        }
        var y = bounds.minY
        for subview in subviews {
            let proposal = ProposedViewSize(width: bounds.width, height: nil)
            subview.place(at: CGPoint(x: bounds.minX, y: y), proposal: proposal)
            y += subview.sizeThatFits(proposal).height + lineSpacing
        }
    }

    private func across(_ subviews: Subviews) -> (width: CGFloat, height: CGFloat, baseline: CGFloat) {
        let sizes = subviews.map { $0.dimensions(in: .unspecified) }
        let width = sizes.map(\.width).reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        guard onBaselines else { return (width, sizes.map(\.height).max() ?? 0, 0) }
        let above = sizes.map { $0[.firstTextBaseline] }.max() ?? 0
        let below = sizes.map { $0.height - $0[.firstTextBaseline] }.max() ?? 0
        return (width, above + below, above)
    }
}
