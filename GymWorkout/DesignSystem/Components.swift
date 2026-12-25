//
//  Components.swift
//  GymWorkout
//
//  Shared primitives from the Anatomy Trainer design system.
//

import CoreText
import SwiftUI
import UIKit

// MARK: - Labels

/// Section eyebrow: `CONTINUE TRAINING`, `MUSCLE GROUPS`, …
///
/// Literal text is localized (`SectionEyebrow(text: "HISTORY")`); a String
/// is shown as given, so data and already-localized text pass straight
/// through. The same holds for MetaLine, WideButton, FilterChip,
/// MonoSegmentedControl and MistakeBanner below; the
/// callouts always show their text as given.
///
/// The as-given init is generic over `StringProtocol`, the shape SwiftUI's
/// `Text` uses (2026-11-23). With a plain `String` parameter, Swift 6.4
/// picked that disfavored init for many literal calls (a lone literal, a
/// trailing closure, a non-literal size), so the text was never extracted
/// and showed in English in Vietnamese.
struct SectionEyebrow: View {
    var text: String
    var size: CGFloat
    var em: CGFloat
    var color: Color

    @Environment(\.dsLayout) private var layout

    @_disfavoredOverload
    init<S: StringProtocol>(text: S, size: CGFloat = 11, em: CGFloat = 0.10, color: Color = DS.silver.opacity(0.45)) {
        self.text = String(text)
        self.size = size
        self.em = em
        self.color = color
    }

    init(text: String.LocalizationValue, size: CGFloat = 11, em: CGFloat = 0.10,
         color: Color = DS.silver.opacity(0.45)) {
        self.init(text: String(localized: text), size: size, em: em, color: color)
    }

    /// The default size grows to 12 in regular; a size the caller chose is
    /// left alone.
    private var resolvedSize: CGFloat {
        size == 11 && layout.isRegular ? 12 : size
    }

    var body: some View {
        Text(text)
            .font(.mono(resolvedSize, .semibold))
            .trackingEm(em, size: resolvedSize)
            .foregroundStyle(color)
    }
}

/// Monospaced meta line under a title: `CHEST · BARBELL · INTERMEDIATE`.
struct MetaLine: View {
    var text: String
    var size: CGFloat
    var em: CGFloat
    var color: Color

    @Environment(\.dsLayout) private var layout

    @_disfavoredOverload
    init<S: StringProtocol>(text: S, size: CGFloat = 9.5, em: CGFloat = 0.08, color: Color = DS.silver.opacity(0.4)) {
        self.text = String(text)
        self.size = size
        self.em = em
        self.color = color
    }

    init(text: String.LocalizationValue, size: CGFloat = 9.5, em: CGFloat = 0.08,
         color: Color = DS.silver.opacity(0.4)) {
        self.init(text: String(localized: text), size: size, em: em, color: color)
    }

    /// The default size grows to 10.5 in regular, like `SectionEyebrow`.
    private var resolvedSize: CGFloat {
        size == 9.5 && layout.isRegular ? 10.5 : size
    }

    var body: some View {
        Text(text)
            .font(.mono(resolvedSize, .medium))
            .trackingEm(em, size: resolvedSize)
            .foregroundStyle(color)
    }
}

// MARK: - Buttons

/// The 34pt circular header control (back, favourite, overflow); 40pt in
/// regular unless the caller sets a diameter.
struct CircleIconButton<Content: View>: View {
    var diameter: CGFloat? = nil
    var background: Color = DS.silver.opacity(0.08)
    var border: Color? = nil
    var action: () -> Void
    @ViewBuilder var content: () -> Content

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let side = diameter ?? (layout.isRegular ? 40 : 34)
        Button(action: action) {
            ZStack {
                Circle().fill(background)
                if let border {
                    Circle().strokeBorder(border, lineWidth: 1)
                }
                content()
            }
            .frame(width: side, height: side)
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
    }
}

/// Squared glass control that sits inside a viewport (muscles worked, key
/// tips): 32pt, or 38pt in regular unless the caller sets a side.
struct GlassSquareButton<Content: View>: View {
    var side: CGFloat? = nil
    var action: () -> Void
    @ViewBuilder var content: () -> Content

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let side = side ?? (layout.isRegular ? 38 : 32)
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(DS.glass(0.72))
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(DS.silver.opacity(0.10), lineWidth: 1)
                content()
            }
            .frame(width: side, height: side)
            .background(.ultraThinMaterial.opacity(0.001))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 10)
    }
}

/// Full-width action button. Silver when prominent, glass otherwise. Its
/// width doesn't change in regular — cap it with `.dsCTA()` where it would
/// otherwise span a whole iPad column.
struct WideButton: View {
    var title: String
    var prominent: Bool
    var fontSize: CGFloat
    var verticalPadding: CGFloat
    var cornerRadius: CGFloat
    var border: Color?
    var action: () -> Void

    @Environment(\.dsLayout) private var layout

    @_disfavoredOverload
    init<S: StringProtocol>(title: S, prominent: Bool, fontSize: CGFloat = 13.5, verticalPadding: CGFloat = 13,
                            cornerRadius: CGFloat = 13, border: Color? = nil, action: @escaping () -> Void) {
        self.title = String(title)
        self.prominent = prominent
        self.fontSize = fontSize
        self.verticalPadding = verticalPadding
        self.cornerRadius = cornerRadius
        self.border = border
        self.action = action
    }

    init(title: String.LocalizationValue, prominent: Bool, fontSize: CGFloat = 13.5, verticalPadding: CGFloat = 13,
         cornerRadius: CGFloat = 13, border: Color? = nil, action: @escaping () -> Void) {
        self.init(title: String(localized: title), prominent: prominent, fontSize: fontSize,
                  verticalPadding: verticalPadding, cornerRadius: cornerRadius, border: border, action: action)
    }

    var body: some View {
        let size = layout.isRegular ? (fontSize * 1.1 * 2).rounded() / 2 : fontSize
        let padding = layout.isRegular ? verticalPadding + 2 : verticalPadding
        Button(action: action) {
            Text(title)
                .font(.ui(size, .semibold))
                .foregroundStyle(prominent ? DS.ink : DS.silver)
                .frame(maxWidth: .infinity)
                .padding(.vertical, padding)
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(prominent ? DS.silver : DS.silver.opacity(0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(border ?? (prominent ? DS.silver : DS.silver.opacity(0.10)),
                                      lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: cornerRadius)
    }
}

// MARK: - Filter chip

struct FilterChip: View {
    var title: String
    var selected: Bool
    /// A small SF Symbol ahead of the title: the lock on a filter only Pro
    /// opens (the library's Stretch chip on iPad, 2026-11-30).
    var symbol: String?
    var action: () -> Void

    @Environment(\.dsLayout) private var layout

    @_disfavoredOverload
    init<S: StringProtocol>(title: S, selected: Bool, symbol: String? = nil, action: @escaping () -> Void) {
        self.title = String(title)
        self.selected = selected
        self.symbol = symbol
        self.action = action
    }

    init(title: String.LocalizationValue, selected: Bool, symbol: String? = nil, action: @escaping () -> Void) {
        self.init(title: String(localized: title), selected: selected, symbol: symbol, action: action)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol {
                    // Unread: the chip's own label says what it means
                    // ("Stretch, 30, Pro"), not the symbol's name.
                    Image(systemName: symbol)
                        .font(.system(size: layout.isRegular ? 10 : 9, weight: .semibold))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.ui(layout.isRegular ? 13.5 : 12.5, .semibold))
            }
            .foregroundStyle(selected ? DS.ink : DS.silver.opacity(0.6))
            .padding(.horizontal, layout.isRegular ? 15 : 13)
            .padding(.vertical, layout.isRegular ? 8 : 7)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(selected ? DS.silver : DS.silver.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(selected ? DS.silver : DS.silver.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 11)
    }
}

// MARK: - Monospaced segmented control

struct MonoSegmentedControl<Value: Hashable>: View {
    var options: [(value: Value, title: String)]
    @Binding var selection: Value

    var fontSize: CGFloat
    var em: CGFloat
    var itemPaddingH: CGFloat
    var itemPaddingV: CGFloat
    var itemRadius: CGFloat
    var trackRadius: CGFloat
    var trackPadding: CGFloat
    var trackColor: Color
    var inactiveBackground: Color
    var fillsWidth: Bool

    @Environment(\.dsLayout) private var layout

    /// Titles shown as given: built from data or already localized.
    @_disfavoredOverload
    init<S: StringProtocol>(options: [(value: Value, title: S)], selection: Binding<Value>,
                            fontSize: CGFloat = 9.5, em: CGFloat = 0.08, itemPaddingH: CGFloat = 11,
                            itemPaddingV: CGFloat = 6, itemRadius: CGFloat = 8, trackRadius: CGFloat = 10,
                            trackPadding: CGFloat = 3, trackColor: Color = DS.silver.opacity(0.06),
                            inactiveBackground: Color = .clear, fillsWidth: Bool = false) {
        self.options = options.map { (value: $0.value, title: String($0.title)) }
        self._selection = selection
        self.fontSize = fontSize
        self.em = em
        self.itemPaddingH = itemPaddingH
        self.itemPaddingV = itemPaddingV
        self.itemRadius = itemRadius
        self.trackRadius = trackRadius
        self.trackPadding = trackPadding
        self.trackColor = trackColor
        self.inactiveBackground = inactiveBackground
        self.fillsWidth = fillsWidth
    }

    /// A literal list, `[(.week, "THIS WEEK"), (.month, "THIS MONTH")]`:
    /// the titles are localized.
    init(options: [(value: Value, title: String.LocalizationValue)], selection: Binding<Value>,
         fontSize: CGFloat = 9.5, em: CGFloat = 0.08, itemPaddingH: CGFloat = 11, itemPaddingV: CGFloat = 6,
         itemRadius: CGFloat = 8, trackRadius: CGFloat = 10, trackPadding: CGFloat = 3,
         trackColor: Color = DS.silver.opacity(0.06), inactiveBackground: Color = .clear,
         fillsWidth: Bool = false) {
        self.init(options: options.map { ($0.value, String(localized: $0.title)) }, selection: selection,
                  fontSize: fontSize, em: em, itemPaddingH: itemPaddingH, itemPaddingV: itemPaddingV,
                  itemRadius: itemRadius, trackRadius: trackRadius, trackPadding: trackPadding,
                  trackColor: trackColor, inactiveBackground: inactiveBackground, fillsWidth: fillsWidth)
    }

    var body: some View {
        let size = layout.isRegular ? fontSize + 1 : fontSize
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isOn = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.title)
                        .font(.mono(size, .semibold))
                        .trackingEm(em, size: size)
                        .foregroundStyle(isOn ? DS.ink : DS.silver.opacity(0.5))
                        // Even shares: a long word ("BELAKANG ¾") takes the
                        // padding's room before it is cut (2026-12-23).
                        .lineLimit(1)
                        .minimumScaleFactor(fillsWidth ? 0.8 : 1)
                        .frame(maxWidth: fillsWidth ? .infinity : nil)
                        .padding(.horizontal, fillsWidth ? min(itemPaddingH, 4) : itemPaddingH)
                        .padding(.vertical, layout.isRegular ? itemPaddingV + 2 : itemPaddingV)
                        .background(
                            RoundedRectangle(cornerRadius: itemRadius, style: .continuous)
                                .fill(isOn ? DS.silver : inactiveBackground)
                        )
                }
                .buttonStyle(.plain)
                .dsHover(.highlight, radius: itemRadius)
                // VoiceOver says which option is on, not just "button".
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(trackPadding)
        .background(
            RoundedRectangle(cornerRadius: trackRadius, style: .continuous)
                .fill(trackColor)
        )
        // A full-width track across an iPad column reads as a toolbar, not
        // a control; nil keeps compact exactly as it was.
        .frame(maxWidth: fillsWidth && layout.isRegular ? 440 : nil)
    }
}

// MARK: - Viewport annotations

/// The label-plus-leader-plus-dot callout anchored to a point on the model.
struct AnnotationCallout: View {
    enum Direction { case pointsRight, pointsLeft }

    var text: String
    var direction: Direction = .pointsRight
    var borderColor: Color = DS.silver.opacity(0.16)
    var leaderLength: CGFloat = 46
    var lineTint: Color = DS.silver
    var dotColor: Color = DS.silver
    var ringColor: Color = DS.silver.opacity(0.14)
    var fontSize: CGFloat = 12
    var paddingH: CGFloat = 12
    var paddingV: CGFloat = 7
    var cornerRadius: CGFloat = 13
    var shadowed: Bool = true
    var ringed: Bool = true

    @Environment(\.dsAnnotationScale) private var scale

    private var pill: some View {
        CalloutPill(text: text, borderColor: borderColor, fontSize: fontSize,
                    paddingH: paddingH, paddingV: paddingV,
                    cornerRadius: cornerRadius, shadowed: shadowed)
    }

    private var leader: some View {
        LinearGradient(
            colors: [lineTint.opacity(0.65), lineTint.opacity(0.2)],
            startPoint: direction == .pointsRight ? .leading : .trailing,
            endPoint: direction == .pointsRight ? .trailing : .leading
        )
        .frame(width: leaderLength * scale, height: 1)
    }

    private var dot: some View {
        CalloutDot(color: dotColor, ringColor: ringed ? ringColor : .clear)
    }

    var body: some View {
        HStack(spacing: 0) {
            if direction == .pointsRight {
                pill
                leader
                dot.padding(.leading, -3 * scale)
            } else {
                dot.padding(.trailing, -3 * scale)
                leader
                pill
            }
        }
    }
}

/// The glass label of a callout.
struct CalloutPill: View {
    var text: String
    /// The label's English. In a language whose pills were never checked
    /// by eye, the words are fitted to the English pill's width
    /// (`PillFitter`, 2026-12-15). Without it, and always in English and
    /// Vietnamese, the text takes one line at its own width.
    var english: String? = nil
    var borderColor: Color = DS.silver.opacity(0.16)
    var fontSize: CGFloat = 12
    var paddingH: CGFloat = 12
    var paddingV: CGFloat = 7
    var cornerRadius: CGFloat = 13
    var shadowed: Bool = true

    @Environment(\.dsAnnotationScale) private var scale
    @Environment(\.legibilityWeight) private var legibilityWeight

    /// Grows with the scale but stops at 13.5: on a big viewport the label
    /// should read as a label, not a headline.
    private var resolvedFontSize: CGFloat {
        scale == 1 ? fontSize : min(fontSize * scale, max(fontSize, 13.5))
    }

    var body: some View {
        if AppLanguage.isReviewed || english == nil {
            // English and Vietnamese: the pill every lift was laid out and
            // checked with by eye, exactly as it always was. Never fitted.
            glass(oneLine)
        } else {
            fitted
        }
    }

    /// The words on one line at their own width.
    private var oneLine: some View {
        Text(text)
            .font(.ui(resolvedFontSize, .semibold))
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            .fixedSize()
    }

    /// A later language's words, fitted to the English pill (2026-12-15).
    @ViewBuilder
    private var fitted: some View {
        let fit = PillFitter.fit(
            text: text, english: english ?? text,
            fontSize: resolvedFontSize, paddingH: paddingH * scale,
            minimumWidth: PillFitter.minimumWidth * scale,
            bold: legibilityWeight == .bold
        )
        let words = Text(text)
            .font(.ui(fit.fontSize, .semibold))
            .foregroundStyle(DS.silver)
        switch fit.kind {
        case .oneLine:
            glass(oneLine)
        case .shrunk:
            glass(words.lineLimit(1).fixedSize())
        case .twoLines, .overflow:
            // Two centered lines in the room. Words too long for them
            // (`.overflow`, an error in pills.py), or broken where CoreText
            // didn't break them (Korean words, Japanese phrases), shrink
            // rather than end in an ellipsis.
            glass(PillWordsLayout(width: fit.room) {
                words
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(PillFitter.lastResortScale)
            })
        }
    }

    private func glass(_ words: some View) -> some View {
        words
            .padding(.horizontal, paddingH * scale)
            .padding(.vertical, paddingV * scale)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius * scale, style: .continuous)
                    .fill(DS.glass(0.66))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius * scale, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            )
            .shadow(color: .black.opacity(shadowed ? 0.4 : 0), radius: 8, y: 4)
    }
}

/// Offers the words of a two-line pill the pill's room and takes the size
/// they use, so the pill is as wide as its longer line (2026-12-15). SwiftUI
/// breaks the lines itself, so a break that differs from `PillFitter`'s
/// measure still stays inside the room.
private struct PillWordsLayout: Layout {
    var width: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: nil)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center,
                              proposal: ProposedViewSize(width: width, height: nil))
    }
}

/// How a callout's words sit in their pill (`PillFitter`).
nonisolated struct PillFit: Equatable, Sendable {
    nonisolated enum Kind: Equatable, Sendable {
        /// One line at the pill's own size, drawn as in English.
        case oneLine
        /// One line at a smaller size, never below 10.5 pt on a phone.
        case shrunk
        /// Two centered lines at the pill's own size.
        case twoLines
        /// Too long even for two lines: two lines that may shrink to 0.8.
        /// `Tools/localization/pills.py` reports each one as an error.
        case overflow
    }

    var kind: Kind
    var fontSize: CGFloat
    /// The width the words may take: the pill's cap less its side padding.
    var room: CGFloat
}

/// Fits a later language's words into about the width of the label's
/// English pill (2026-12-15). Label points are shared by every language and
/// were placed around the English pills, so a pill much wider than its
/// English one runs into the lifter or the next pill.
///
/// The cap is 1.10 × the English pill's width, at least 96 pt. The words
/// take the first that fits: one line at the pill's size; one line smaller,
/// in 0.5 pt steps down to 10.5 pt on a phone; two lines at the pill's
/// size; else two lines that may shrink to 0.8. Measured in the face the
/// pill draws (semibold, bold with Bold Text on), with 1 pt to spare.
/// English and Vietnamese never come here (`CalloutPill`).
///
/// `Tools/localization/pills.py` checks every language with a copy of this
/// rule (`measure_text.swift`): keep the two in step.
nonisolated enum PillFitter {
    static let widthAllowance: CGFloat = 1.10
    static let minimumWidth: CGFloat = 96
    /// The smallest face as a share of the pill's own: 10.5 pt of 12.
    static let smallestScale: CGFloat = 10.5 / 12
    static let sizeStep: CGFloat = 0.5
    static let lastResortScale: CGFloat = 0.8
    static let slack: CGFloat = 1

    nonisolated private final class Entry: Sendable {
        let fit: PillFit
        init(_ fit: PillFit) { self.fit = fit }
    }

    /// Fits already worked out, by words, English and face.
    nonisolated(unsafe) private static let cache: NSCache<NSString, Entry> = {
        let cache = NSCache<NSString, Entry>()
        cache.countLimit = 3000
        return cache
    }()

    /// `fontSize`, `paddingH` and `minimumWidth` as the pill draws them,
    /// scaled on an iPad stage.
    static func fit(text: String, english: String, fontSize: CGFloat, paddingH: CGFloat,
                    minimumWidth: CGFloat, bold: Bool) -> PillFit {
        let key = "\(fontSize) \(paddingH) \(minimumWidth) \(bold)\u{1F}\(english)\u{1F}\(text)" as NSString
        if let known = cache.object(forKey: key) { return known.fit }
        let fit = work(text: text, english: english, fontSize: fontSize, paddingH: paddingH,
                       minimumWidth: minimumWidth, bold: bold)
        cache.setObject(Entry(fit), forKey: key)
        return fit
    }

    private static func work(text: String, english: String, fontSize: CGFloat, paddingH: CGFloat,
                             minimumWidth: CGFloat, bold: Bool) -> PillFit {
        let englishPill = width(english, size: fontSize, bold: bold, language: "en") + 2 * paddingH
        let room = max(widthAllowance * englishPill, minimumWidth) - 2 * paddingH
        let language = AppLanguage.tag
        if width(text, size: fontSize, bold: bold, language: language) + slack <= room {
            return PillFit(kind: .oneLine, fontSize: fontSize, room: room)
        }
        var size = fontSize - sizeStep
        while size >= fontSize * smallestScale - 0.001 {
            if width(text, size: size, bold: bold, language: language) + slack <= room {
                return PillFit(kind: .shrunk, fontSize: size, room: room)
            }
            size -= sizeStep
        }
        let lines = lineCount(text, size: fontSize, bold: bold, language: language, width: room - slack)
        return PillFit(kind: lines <= 2 ? .twoLines : .overflow, fontSize: fontSize, room: room)
    }

    private static func words(_ text: String, size: CGFloat, bold: Bool, language: String) -> CFAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .semibold),
            // The language's own fallback faces for Chinese, Japanese, Korean.
            NSAttributedString.Key(kCTLanguageAttributeName as String): language,
        ]) as CFAttributedString
    }

    private static func width(_ text: String, size: CGFloat, bold: Bool, language: String) -> CGFloat {
        let line = CTLineCreateWithAttributedString(words(text, size: size, bold: bold, language: language))
        return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    /// Lines the words take when broken to `width`, as CoreText breaks them.
    private static func lineCount(_ text: String, size: CGFloat, bold: Bool, language: String,
                                  width: CGFloat) -> Int {
        let string = words(text, size: size, bold: bold, language: language)
        let typesetter = CTTypesetterCreateWithAttributedString(string)
        let length = CFAttributedStringGetLength(string)
        var start = 0, lines = 0
        while start < length {
            start += max(CTTypesetterSuggestLineBreak(typesetter, start, Double(width)), 1)
            lines += 1
        }
        return lines
    }
}

/// The dot a callout's leader ends on, with its soft ring.
struct CalloutDot: View {
    var color: Color = DS.silver
    var ringColor: Color = DS.silver.opacity(0.14)

    @Environment(\.dsAnnotationScale) private var scale

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 7 * scale, height: 7 * scale)
            .background(
                Circle()
                    .fill(ringColor)
                    .frame(width: 15 * scale, height: 15 * scale)
            )
    }
}

/// A callout whose label stays put while its dot follows a moving point.
///
/// `AnnotationCallout` can only draw a level leader; this one runs the leader
/// at whatever angle the dot needs. Lay it over the whole viewport: every
/// point is in the viewport's own coordinates.
struct TrackedCallout: View {
    var text: String
    /// The label's English, which a later language's pill is fitted to
    /// (`CalloutPill`, 2026-12-15).
    var english: String? = nil
    /// Middle of the label's edge the leader leaves from.
    var labelPoint: CGPoint
    /// Which side of `labelPoint` the label sits on.
    var labelSide: HorizontalEdge
    var dot: CGPoint
    var borderColor: Color = DS.silver.opacity(0.16)
    var action: () -> Void

    /// Clear space kept between the label and the viewport's edges.
    static let edgeMargin: CGFloat = 8

    @State private var pillSize: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let anchor = anchor(in: geo.size)
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: anchor)
                    path.addLine(to: dot)
                }
                .stroke(
                    LinearGradient(
                        colors: [DS.silver.opacity(0.65), DS.silver.opacity(0.2)],
                        startPoint: unit(anchor, in: geo.size),
                        endPoint: unit(dot, in: geo.size)
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)

                CalloutDot()
                    .position(dot)
                    .allowsHitTesting(false)

                Button(action: action) {
                    CalloutPill(text: text, english: english, borderColor: borderColor)
                }
                .buttonStyle(.plain)
                // On the pill itself: anywhere higher, the hover shape would
                // cover the whole viewport. iPad only.
                .dsHover(.highlight)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { pillSize = $0 }
                // Pin the label's edge-middle to the anchor.
                .alignmentGuide(.leading) { d in
                    labelSide == .leading ? d.width - anchor.x : -anchor.x
                }
                .alignmentGuide(.top) { d in d.height / 2 - anchor.y }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
    }

    /// `labelPoint`, moved just far enough that the whole label stays inside
    /// the viewport. Label points are unit fractions laid out on one device
    /// width while the label keeps its own size, so on a narrower screen a
    /// label near an edge would otherwise be cut off by the viewport's clip.
    private func anchor(in size: CGSize) -> CGPoint {
        let m = Self.edgeMargin
        let w = pillSize.width, h = pillSize.height
        let minX = labelSide == .leading ? m + w : m
        let maxX = labelSide == .leading ? size.width - m : size.width - m - w
        let minY = m + h / 2
        let maxY = size.height - m - h / 2
        return CGPoint(
            x: minX <= maxX ? min(max(labelPoint.x, minX), maxX) : labelPoint.x,
            y: minY <= maxY ? min(max(labelPoint.y, minY), maxY) : labelPoint.y
        )
    }

    private func unit(_ p: CGPoint, in size: CGSize) -> UnitPoint {
        UnitPoint(x: p.x / max(size.width, 1), y: p.y / max(size.height, 1))
    }
}

// MARK: - Muscle activation row

struct MuscleActivationRow: View {
    var muscle: MuscleActivation
    var nameSize: CGFloat = 14.5
    var barHeight: CGFloat = 7
    var showsPercent: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(muscle.name.localizedContent)
                    .font(.ui(nameSize, .semibold))
                    .foregroundStyle(DS.silver)
                Spacer(minLength: 8)
                Text(muscle.rank.title.uppercased())
                    .font(.mono(8.5, .semibold))
                    .trackingEm(0.10, size: 8.5)
                    .foregroundStyle(muscle.rank.tagForeground)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(muscle.rank.tagBackground)
                    )
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(DS.silver.opacity(0.08))
                    Capsule()
                        .fill(muscle.rank.barColor)
                        .frame(width: geo.size.width * muscle.fraction)
                }
            }
            .frame(height: barHeight)
            .padding(.top, 9)

            HStack {
                Text(muscle.activation)
                    .font(.mono(9.5, .medium))
                    .trackingEm(0.06, size: 9.5)
                    .foregroundStyle(DS.silver.opacity(0.42))
                if showsPercent {
                    Spacer(minLength: 8)
                    Text(muscle.percentLabel)
                        .font(.mono(9.5, .medium))
                        .foregroundStyle(DS.silver.opacity(0.3))
                }
            }
            .padding(.top, 6)
        }
    }
}

// MARK: - Sheets

/// The ground under a bottom panel: rounded shoulders and a top hairline only
/// (CSS `border-top` + `border-radius: r r 0 0`). The body deliberately runs
/// past the bottom of the screen so the stroke's bottom edge never shows as a
/// stray line above the home indicator.
struct PanelGround: View {
    var radius: CGFloat
    var fill: Color = DS.surface
    var border: Color

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: radius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: radius,
            style: .continuous
        )
    }

    var body: some View {
        shape
            .fill(fill)
            .overlay(shape.strokeBorder(border, lineWidth: 1))
            .padding(.bottom, -80)
            .ignoresSafeArea(edges: .bottom)
    }
}

/// Grabber + surface used by every bottom panel in the design.
///
/// A panel taller than the height it's offered (a row with seven muscles and
/// its stabilisers, a cue with long copy) scrolls under the grabber rather
/// than running its Done off the top of the screen (2026-11-03). One that
/// fits draws as it always has.
struct SheetScaffold<Content: View>: View {
    var bottomPadding: CGFloat = 34
    var grabberBottomSpacing: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(DS.silver.opacity(0.22))
                .frame(width: 38, height: 4)
                .padding(.top, 12)
                .padding(.bottom, grabberBottomSpacing)

            ViewThatFits(in: .vertical) {
                padded
                ScrollView { padded }
            }
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            PanelGround(radius: DS.Metric.sheetRadius, border: DS.silver.opacity(0.11))
        }
    }

    /// Inset inside the scroll view, so its indicator runs at the panel's
    /// edge and the last line scrolls clear of the home indicator.
    private var padded: some View {
        content()
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, bottomPadding)
    }
}

/// The `SHOWING COMMON MISTAKE · …` banner. Dark glass in either appearance,
/// like the labels on the model: it floats over the grey studio, over bright
/// machine parts, over the light page (a lift with a stance picker) and over
/// the white premium hero, and its pale text has to read on all of them.
struct MistakeBanner: View {
    var text: String

    @_disfavoredOverload
    init<S: StringProtocol>(text: S) {
        self.text = String(text)
    }

    init(text: String.LocalizationValue) {
        self.init(text: String(localized: text))
    }

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(DS.activation)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.mono(9.5, .semibold))
                .trackingEm(0.11, size: 9.5)
                .foregroundStyle(DS.activationTint)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(DS.activation.opacity(0.16))
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(DS.glass(0.82))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(DS.activation.opacity(0.5), lineWidth: 1)
        )
        .environment(\.colorScheme, .dark)
    }
}

/// The soft ring that marks *where* a fault shows up on the model.
struct FaultRing: View {
    var diameter: CGFloat = 112

    @Environment(\.dsAnnotationScale) private var scale

    var body: some View {
        let diameter = diameter * scale
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(stops: [
                            .init(color: DS.activation.opacity(0.26), location: 0),
                            .init(color: DS.activation.opacity(0), location: 0.68)
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter / 2
                    )
                )
            Circle()
                .strokeBorder(DS.activation.opacity(0.7), lineWidth: 1.5)
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
    }
}

// MARK: - Floating panel

/// The only overlay shape on iPad: a floating pane card near the bottom of
/// its container, as tall as its content up to 80% of the container, then
/// scrolling. Lay it over the full area it floats in.
struct FloatingPanel<Content: View>: View {
    @ViewBuilder var content: () -> Content

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                content()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(contentHeight, geo.size.height * 0.8))
            .frame(maxWidth: max(0, min(560, geo.size.width - 48)))
            .clipShape(RoundedRectangle(cornerRadius: DS.Layout.paneRadius, style: .continuous))
            .dsPane()
            .shadow(color: .black.opacity(0.22), radius: 24, y: 8)
            .padding(.bottom, 24)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
        }
    }
}

// MARK: - Divider

struct Hairline: View {
    var opacity: Double = 0.07
    var body: some View {
        Rectangle()
            .fill(DS.silver.opacity(opacity))
            .frame(height: 1)
    }
}

extension View {
    /// Paints the screen ground behind the status bar, so a page that
    /// scrolls under it doesn't run its text into the clock.
    func statusBarScrim() -> some View {
        overlay(alignment: .top) {
            // A zero-height strip at the top whose background reaches up
            // through the safe area, i.e. exactly the status bar's height.
            Color.clear
                .frame(height: 0)
                .background(DS.ink.ignoresSafeArea(edges: .top))
                .allowsHitTesting(false)
        }
    }
}
