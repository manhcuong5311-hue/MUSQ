//
//  TrainKit.swift
//  GymWorkout
//
//  The Train tab's type (2026-12-24, owner: the letters on Train were
//  uneven). Until then the tab mixed letter-spaced capitals from 7 to 12 pt
//  with system text in some twenty sizes, and its greeting changed size with
//  the length of the day's line.
//
//  Now every word on Train, on its pages and in its sheets takes its size
//  from `TrainType`: one face, sentence case, two greys, and the same kind of
//  thing the same size wherever it stands. The sizes are those of Today and
//  Progress, and grow with the reader's text size as theirs do.
//
//  The same day the owner picked the tab's colours (look "B"): Today's pale
//  green top, white cards, and two colours that mean something. Green is
//  ready or done, orange isn't there yet (`MuscleCardState.tint`), and black
//  stays for what's chosen and for the one button.
//

import SwiftUI

/// What a line of text is, which decides its size, weight and spacing.
enum TrainType {
    /// The tab's greeting.
    case greeting
    /// A sheet's name; the rest timer's time.
    case page
    /// The name of a page opened from another, beside its back button.
    case pushed
    /// The heading over a group of cards or rows; a page's one big button.
    case section
    /// A card's, a row's or an exercise's name; the numbers of a set.
    case title
    /// Sentences, values, and the buttons beside them.
    case body
    /// The line under a name: what it holds, how far it is.
    case detail
    /// Weekdays, column names, dates under a chart, a card's small print.
    case small
    /// A day's plan under its date, where a word has 44 points.
    case tiny

    /// On iPhone, and on iPad.
    var sizes: (compact: CGFloat, regular: CGFloat) {
        switch self {
        case .greeting: return (24, 32)
        case .page: return (22, 26)
        case .pushed: return (20, 24)
        case .section: return (17, 20)
        case .title: return (16, 17)
        case .body: return (15, 16)
        case .detail: return (13, 14)
        case .small: return (12, 13)
        case .tiny: return (10.5, 11.5)
        }
    }

    var weight: Font.Weight {
        switch self {
        case .page, .pushed: return .bold
        case .greeting, .section, .title, .tiny: return .semibold
        case .body, .detail, .small: return .regular
        }
    }

    var em: CGFloat {
        switch self {
        case .greeting, .page, .pushed: return -0.022
        case .section: return -0.012
        case .title: return -0.008
        case .body, .detail, .small, .tiny: return 0
        }
    }
}

extension TrainType {
    /// How wide the longest single word in `texts` is, at the reader's text
    /// size: the least a column needs for no name to break inside a word
    /// ("Isquiotibial / es").
    func longestWord(in texts: [String], _ weight: UIFont.Weight, regular: Bool, typeSize: DynamicTypeSize) -> CGFloat {
        let font = UIFont.systemFont(ofSize: (regular ? sizes.regular : sizes.compact) * typeSize.goalScale, weight: weight)
        return texts.flatMap { $0.split(whereSeparator: \.isWhitespace) }
            .map { (String($0) as NSString).size(withAttributes: [.font: font]).width.rounded(.up) }
            .max() ?? 0
    }
}

extension View {
    /// Text on Train. `digits` keeps numbers in line and from jumping as
    /// they change.
    func trainFont(_ type: TrainType, _ weight: Font.Weight? = nil, digits: Bool = false) -> some View {
        modifier(TrainFont(type: type, weight: weight ?? type.weight, digits: digits))
    }
}

private struct TrainFont: ViewModifier {
    let type: TrainType
    let weight: Font.Weight
    let digits: Bool

    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        let size = layout.value(type.sizes.compact, type.sizes.regular)
        content
            .goalFont(size, weight, digits: digits)
            .trackingEm(type.em, size: size)
    }
}

/// The heading over a group of cards or rows, what it covers beside it
/// ("Recommended today · Lower"), and what goes at its end.
struct TrainHeading<End: View>: View {
    let title: String
    var note: String?
    @ViewBuilder let end: End

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            text
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            end
        }
    }

    private var text: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                name.fixedSize()
                if let note { noteText(note).fixedSize() }
            }
            VStack(alignment: .leading, spacing: 2) {
                name
                if let note { noteText(note) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var name: some View {
        Text(verbatim: title)
            .trainFont(.section)
            .foregroundStyle(DS.silver)
    }

    private func noteText(_ note: String) -> some View {
        Text(verbatim: note)
            .trainFont(.body, digits: true)
            .foregroundStyle(ProgressTone.text2)
    }
}

extension TrainHeading where End == EmptyView {
    init(_ title: String, note: String? = nil) {
        self.init(title: title, note: note) { EmptyView() }
    }
}

// MARK: - Cards

extension EnvironmentValues {
    /// Inside a white pane (the iPad's Today pane), where Train's cards are
    /// grey: white on white, they'd be lost.
    @Entry var isOnTrainPane = false
}

extension View {
    /// Train's one card, white on the page's ground.
    func trainCard(radius: CGFloat = 22) -> some View {
        modifier(TrainCardGround(radius: radius))
    }

    /// The ground of a small button that floats on the page: back, the
    /// schedule, "Plan".
    func trainFloat<S: InsettableShape>(in shape: S) -> some View {
        modifier(TrainFloatGround(shape: shape))
    }
}

/// Back, beside the name of a page opened from Train.
struct TrainBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.silver)
                .frame(width: 40, height: 40)
                .trainFloat(in: Circle())
                // 44 points under the thumb, 40 on the line.
                .contentShape(Circle().inset(by: -2))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel("Back")
    }
}

private struct TrainCardGround: ViewModifier {
    let radius: CGFloat
    @Environment(\.isOnTrainPane) private var isOnPane

    func body(content: Content) -> some View {
        if isOnPane {
            content.background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(DS.surfaceAlt))
        } else {
            content.progressCard(radius: radius)
        }
    }
}

private struct TrainFloatGround<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.dsLayout) private var layout

    func body(content: Content) -> some View {
        content
            .background(shape.fill(layout.isRegular ? DS.surfaceRaised : ProgressTone.glass))
            .overlay(shape.strokeBorder(ProgressTone.hairline, lineWidth: 1))
    }
}

/// How many of the sets are done: orange until they all are, then green.
struct TrainBar: View {
    let done: Int
    let total: Int
    /// Ended with sets left: nothing more to do, so green as well.
    var isFinished = false
    var height: CGFloat = 5

    private var share: CGFloat { total > 0 ? min(1, CGFloat(done) / CGFloat(total)) : 0 }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(ProgressTone.idle)
                if done > 0 {
                    Capsule()
                        .fill(isFinished || done >= total ? ProgressTone.reached : ProgressTone.missed)
                        // A dot at least, for the first set of many.
                        .frame(width: max(height, geo.size.width * share))
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Two to five choices on one line, the picked one raised: the switch of the
/// Progress tab, with room for a group's five lists. Its letters are one size
/// throughout: a step smaller when the choices need it, then closer together,
/// and the row scrolls where a language's words are longer still.
struct TrainSwitch<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    @Namespace private var space
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(.detail)
            row(.small)
            row(.small, sides: 5)
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) { row(.small, sides: 10).fixedSize() }
                    .onChange(of: selection, initial: true) { _, picked in
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) { reader.scrollTo(picked, anchor: .center) }
                    }
            }
        }
        .padding(3)
        .background(Capsule().fill(ProgressTone.track))
        .clipShape(Capsule())
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func row(_ type: TrainType, sides: CGFloat = 9) -> some View {
        SwitchColumns {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                Button {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) { selection = option.value }
                } label: {
                    Text(verbatim: option.title)
                        .trainFont(type, .semibold)
                        .foregroundStyle(on ? DS.silver : ProgressTone.text2)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, sides)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if on {
                                Capsule().fill(ProgressTone.pill)
                                    .shadow(color: .black.opacity(0.10), radius: 3, y: 1)
                                    // One of its own for each of the rows tried.
                                    .matchedGeometryEffect(id: "\(type) \(sides)", in: space)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// The switch's choices side by side: all as wide as each other where the
/// longest fits its share, else each as wide as its words, sharing what's
/// left over.
private struct SwitchColumns: Layout {
    private func ideals(_ subviews: Subviews) -> [CGSize] { subviews.map { $0.sizeThatFits(.unspecified) } }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideals = ideals(subviews)
        let least = ideals.map(\.width).reduce(0, +)
        return CGSize(width: max(least, proposal.width ?? least), height: ideals.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let widths = ideals(subviews).map(\.width), count = CGFloat(subviews.count)
        let share = bounds.width / count
        let isEven = (widths.max() ?? 0) <= share
        let spare = max(0, bounds.width - widths.reduce(0, +)) / count
        var x = bounds.minX
        for (view, ideal) in zip(subviews, widths) {
            let width = isEven ? share : ideal + spare
            view.place(at: CGPoint(x: x, y: bounds.minY),
                       proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width
        }
    }
}

/// A button across the page: black for what the page is for, grey for the
/// other way.
struct TrainWideButton: View {
    let title: String
    var symbol: String?
    var prominent = true
    /// The page's one big button, under the thumb.
    var isLarge = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let symbol {
                    Image(systemName: symbol)
                        .accessibilityHidden(true)
                }
                Text(verbatim: title)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .trainFont(isLarge ? .section : .title)
            .foregroundStyle(prominent ? DS.ink : DS.silver)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: isLarge ? 58 : 50)
            .background(RoundedRectangle(cornerRadius: isLarge ? 18 : 16, style: .continuous)
                .fill(prominent ? DS.silver : ProgressTone.track))
            .contentShape(RoundedRectangle(cornerRadius: isLarge ? 18 : 16, style: .continuous))
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: isLarge ? 18 : 16)
    }
}
