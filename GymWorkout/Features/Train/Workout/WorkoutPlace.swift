//
//  WorkoutPlace.swift
//  GymWorkout
//
//  Where the workout player's things go on a screen of a given size: a
//  phone (the panel is the screen's foot), an iPad upright (the panel is a
//  card at the bottom) and one on its side (a card at the right, the lifter
//  in the rest). On a small phone the lifter and the clock get smaller, the
//  buttons never do.
//

import SwiftUI

struct WorkoutPlace {
    enum Form { case phone, card, side }

    static let panelInset: CGFloat = 20
    static let headerHeight: CGFloat = 46
    private static let cardMargin: CGFloat = 24

    /// The whole screen, under the status bar and the home line too.
    let size: CGSize
    let safe: EdgeInsets
    /// How much larger the reader's text is, as far as the player goes along.
    let scale: CGFloat
    /// What an iPad window's own buttons take of its top corner.
    private let windowButtons: CGFloat

    init(_ geo: GeometryProxy, typeSize: DynamicTypeSize) {
        safe = geo.safeAreaInsets
        size = CGSize(width: geo.size.width + safe.leading + safe.trailing,
                      height: geo.size.height + safe.top + safe.bottom)
        scale = min(max(typeSize.goalScale, 1), 1.3)
        if #available(iOS 26.0, *), DS.isPad {
            windowButtons = geo.containerCornerInsets.topLeading.width
        } else {
            windowButtons = 0
        }
    }

    var form: Form {
        if size.width < 600 { return .phone }
        return size.width >= 900 && size.width > size.height ? .side : .card
    }

    /// A small window of an iPad.
    var isShort: Bool { size.height < 560 }

    // MARK: Header

    var gutter: CGFloat { form == .phone ? 20 : 28 }
    var headerLead: CGFloat { max(gutter, windowButtons + 8) }
    var headerTop: CGFloat { safe.top < 30 ? max(safe.top, 14) + 6 : safe.top }
    var headerBottom: CGFloat { headerTop + Self.headerHeight }

    // MARK: Panel

    var panelWidth: CGFloat {
        switch form {
        case .phone: return size.width
        case .card: return min(560, size.width - 2 * Self.cardMargin)
        case .side: return 430
        }
    }
    var contentWidth: CGFloat { panelWidth - 2 * Self.panelInset }
    var panelAlignment: Alignment { form == .side ? .bottomTrailing : .bottom }
    /// Clear of the home line.
    var panelFoot: CGFloat { form == .phone ? max(safe.bottom + 4, 16) : Self.panelInset }

    var nameHeight: CGFloat { 32 * min(scale, 1.12) }
    /// Two lines stand beside the sets' circles.
    var rowHeight: CGFloat { 42 + (scale - 1) * 24 }
    var tileHeight: CGFloat { 130 + (min(scale, 1.1) - 1) * 70 }
    var goHeight: CGFloat { isShort ? 64 : 80 }
    var keyHeight: CGFloat { isShort ? 40 : size.height < 700 ? 54 : 62 }

    private var panelHeight: CGFloat { 20 + nameHeight + 10 + rowHeight + 14 + tileHeight + 12 + goHeight + panelFoot }

    // MARK: Stage

    /// Between the header and the panel, where the lifter stands.
    var band: ClosedRange<CGFloat> {
        let foot: CGFloat
        switch form {
        case .phone: foot = panelHeight
        case .card: foot = panelHeight + Self.cardMargin
        case .side: foot = Self.cardMargin
        }
        return headerBottom...max(headerBottom + 80, size.height - foot)
    }

    /// No more of the screen than is seen: every pixel of it is drawn sixty
    /// times a second while the lifter moves.
    var stage: CGRect {
        switch form {
        case .phone, .card:
            return CGRect(x: 0, y: 0, width: size.width, height: min(size.height, band.upperBound + 40))
        case .side:
            return CGRect(x: 0, y: 0, width: size.width - panelWidth - 2 * Self.cardMargin, height: size.height)
        }
    }

    /// The two quarter-minute buttons stand at the clock's lower corners.
    static let restSides: CGFloat = 94

    var restDiameter: CGFloat {
        let height = band.upperBound - band.lowerBound - 26
        return max(130, min(form == .phone ? 268 : 340, height, stage.width - 2 * gutter - Self.restSides))
    }

    // MARK: Plain

    var plainWidth: CGFloat { min(size.width, 560) }
    var plainRowHeight: CGFloat { size.height < 640 ? 84 : 100 }
    var plainGoHeight: CGFloat { 84 }
    var plainFoot: CGFloat { form == .phone ? max(safe.bottom + 8, 16) : max(28, (size.height - 920) / 2) }

    /// Under the rest's clock: the sets, or the next exercise in two lines.
    var restLineHeight: CGFloat { 58 * scale }

    func plainRestDiameter(rows: Int) -> CGFloat {
        let numbers = rows == 1 ? plainRowHeight : 2 * plainRowHeight + 10
        let below = plainFoot + plainGoHeight + 14 + numbers + 16 + restLineHeight + 16
        let height = size.height - headerBottom - 14 - below - 14
        return max(130, min(form == .phone ? 272 : 320, height, plainWidth - 2 * Self.panelInset - Self.restSides))
    }
}
