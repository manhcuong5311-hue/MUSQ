//
//  PillarHero.swift
//  GymWorkout
//
//  The top of a pillar page (owner-approved 2026-11-28, "Sương núi"): the
//  pillar's calm lakeside, full-bleed from the very top of the screen so the
//  status bar and the navigation bar sit on its sky, the big ring on the water, and
//  under it the page misted in the pillar's colour, fading to the app's
//  ground by the middle of the page (fade option A).
//
//  - The art is baked (Assets › Pillars: pillar-art-sleep, -eat, -train,
//    each with a dark appearance; JPEG, no alpha): the scene only, no ring
//    or text. Its last rows are exactly the pillar's mist, so the hero melts
//    into `PillarMistBackground` with no seam.
//  - Colour means the score, never the pillar: the arc, the status word and
//    every dot follow the band (`PillarPalette`). The pillar only picks the
//    scene, its mist and the ring's faint track.
//  - Proportions are the approved 390 pt mockup's: the art 390 × 372 from
//    the top of the screen, the ring's centre at (195, 222), just above the
//    waterline (237). The art scales with the width; on iPad the hero stops
//    at 440 pt and the art, still the full width, runs on above it.
//  - The header reads light on Sleep's dusk and on every dark-mode sky, dark
//    on Eat's and Train's pale mornings (`PillarPalette.headerScheme`, which
//    the page gives its navigation bar, and so the status bar; the colours
//    are `PillarHeaderInk`).
//

import SwiftUI
import UIKit

// MARK: - Palette

/// Every colour the pillar pages draw with, in one place, light and dark.
///
/// Two families, never mixed: what a score means (the band: green good from
/// 65, orange a warning from 45, red low under it, grey not tracked) and
/// where the page is (the pillar's scene: its mist, its sky, the ring's
/// track on that sky). Values are the approved mockups' (gen_pages.py,
/// 2026-11-28), measured for contrast there.
enum PillarPalette {

    // MARK: What a score means

    /// The arc's two ends: `tail` at 12 o'clock, `head` where the score ends.
    /// The tails are mid-tones (the 11-28 review: a pale tail melted into
    /// Train's sage sky), so the start of the arc always shows.
    static func arc(_ band: PillarBand) -> (tail: Color, head: Color) {
        let light = arcHex(band, dark: false)
        let dark = arcHex(band, dark: true)
        return (Color(light: light.tail, dark: dark.tail), Color(light: light.head, dark: dark.head))
    }

    /// The status word's colour: the ring's "Short on sleep", a card's
    /// "58 min". At least 4.5:1 on the ring's disc and on the cards in either
    /// appearance (light 5.7, 5.3 and 5.0:1 on white; dark 6.6:1 and up on
    /// the dark disc).
    static func deep(_ band: PillarBand) -> Color {
        switch band {
        case .low: return Color(light: 0xBE2F37, dark: 0xFF7B7B)
        case .warning: return Color(light: 0xA85407, dark: 0xFFB259)
        case .good: return Color(light: 0x18804A, dark: 0x5EDB8A)
        case .untracked: return Color(light: 0x6B7079, dark: 0x9AA0A8)
        }
    }

    /// Dots and small marks: a tip's dot, today's chart dot, the breakdown
    /// bar. The arc's head family, so a dot reads as the ring's colour.
    static func tone(_ band: PillarBand) -> Color {
        switch band {
        case .low: return Color(light: 0xE5484D, dark: 0xF0525A)
        case .warning: return Color(light: 0xF08A24, dark: 0xF7882D)
        case .good: return Color(light: 0x2FA84F, dark: 0x2FB864)
        case .untracked: return Color(light: 0x8C9198, dark: 0x6B7079)
        }
    }

    /// The one soft shadow under the hero's arc: the band's deep shade at
    /// 24% in light, black at 35% in dark. No glow, no halo.
    static func arcShadow(_ band: PillarBand) -> Color {
        let shade: UInt32
        switch band {
        case .low: shade = 0x9E2A34
        case .warning: shade = 0xA84C0E
        case .good: shade = 0x13683A
        case .untracked: shade = 0x6B7079
        }
        return dynamic(light: shade, 0.24, dark: 0x000000, 0.35)
    }

    // MARK: Where the page is

    /// The page's mist: the colour the art's fog ends in, which the page
    /// background holds under the hero and fades out by mid-page.
    static func mist(_ pillar: BalancePillar) -> Color {
        Color(light: mistHex(pillar, dark: false), dark: mistHex(pillar, dark: true))
    }

    /// The very top of the art, measured off the shipped images: what shows
    /// above the hero when the page is pulled down past its top.
    static func sky(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .sleep: return Color(light: 0x5B6298, dark: 0x121528)
        case .eat: return Color(light: 0xEEE4EC, dark: 0x17141B)
        case .train: return Color(light: 0xCAE0DE, dark: 0x101918)
        }
    }

    /// The hero ring's thin wash track, tuned to its sky: white on Sleep's
    /// dusk, a warm or a cool shade on Eat's and Train's pale mornings, white
    /// at 10% on every dark sky.
    static func track(_ pillar: BalancePillar) -> Color {
        switch pillar {
        case .sleep: return dynamic(light: 0xFFFFFF, 0.14, dark: 0xFFFFFF, 0.10)
        case .eat: return dynamic(light: 0x8A5A44, 0.10, dark: 0xFFFFFF, 0.10)
        case .train: return dynamic(light: 0x2F5E5E, 0.10, dark: 0xFFFFFF, 0.10)
        }
    }

    /// The asset catalog's image set for a pillar's scene.
    static func artName(_ pillar: BalancePillar) -> String {
        "pillar-art-\(pillar.rawValue)"
    }

    /// The scheme the hero's header reads in: `.dark` (light text, a light
    /// status bar) on Sleep's dusk and on every dark-mode sky; `.light` on
    /// Eat's and Train's pale mornings. For the page's status bar, for
    /// instance `.toolbarColorScheme(_, for: .navigationBar)` while the art
    /// is under it.
    static func headerScheme(_ pillar: BalancePillar, _ scheme: ColorScheme) -> ColorScheme {
        scheme == .dark || pillar == .sleep ? .dark : .light
    }

    // MARK: The arc's gradient

    /// The arc's colours from tail to head, one per stroke of `PillarRing`'s
    /// arc, mixed in OKLab so the middle never muddies: stroke i takes the mix
    /// at ((i + 0.5) / count)^0.9, as the mockup drew it. Worked out once per
    /// band, appearance and count.
    static func arcRamp(_ band: PillarBand, dark: Bool, count: Int) -> [Color] {
        let count = max(1, count)
        let key = RampKey(band: band, dark: dark, count: count)
        if let ramp = arcRamps[key] { return ramp }
        let ends = arcHex(band, dark: dark)
        let tail = OKLab(hex: ends.tail)
        let head = OKLab(hex: ends.head)
        let ramp = (0..<count).map { index in
            tail.mixed(with: head, pow((Double(index) + 0.5) / Double(count), 0.9)).color
        }
        arcRamps[key] = ramp
        return ramp
    }

    // MARK: The mist's fade

    /// The page background's gradient, top to bottom of a box `end` tall:
    /// the pillar's mist held to `hold` (the hero's foot), then 32 stops
    /// eased by smootherstep(t^1.3) and mixed in OKLab down to the page's
    /// ground (`DS.ink`) at `end`. SwiftUI blends between the stops in sRGB,
    /// but they sit so close that the fade never muddies.
    static func mistStops(_ pillar: BalancePillar, dark: Bool, hold: CGFloat, end: CGFloat) -> [Gradient.Stop] {
        let ramp = mistRamp(pillar, dark: dark)
        guard end > 0 else { return [Gradient.Stop(color: ramp[0], location: 0)] }
        let start = min(max(hold / end, 0), 1)
        let last = CGFloat(ramp.count - 1)
        var stops = [Gradient.Stop(color: ramp[0], location: 0)]
        for (index, color) in ramp.enumerated() {
            stops.append(Gradient.Stop(color: color, location: start + (1 - start) * CGFloat(index) / last))
        }
        return stops
    }

    // MARK: Values

    private static func arcHex(_ band: PillarBand, dark: Bool) -> (tail: UInt32, head: UInt32) {
        switch (band, dark) {
        case (.low, false): return (0xF07A75, 0xE0444A)
        case (.warning, false): return (0xF99D35, 0xEE7417)
        case (.good, false): return (0x5CBF63, 0x1F9A55)
        case (.untracked, false): return (0xC4C8CE, 0xA0A4AB)
        case (.low, true): return (0xFF8C84, 0xF0525A)
        case (.warning, true): return (0xFFB35E, 0xF7882D)
        case (.good, true): return (0x6FD98A, 0x2FB864)
        case (.untracked, true): return (0x5A6068, 0x7E838C)
        }
    }

    private static func mistHex(_ pillar: BalancePillar, dark: Bool) -> UInt32 {
        switch (pillar, dark) {
        case (.sleep, false): return 0xE5DFF1
        case (.eat, false): return 0xFBE9DD
        case (.train, false): return 0xE3EFE7
        case (.sleep, true): return 0x1B1929
        case (.eat, true): return 0x211A19
        case (.train, true): return 0x131B18
        }
    }

    /// A colour whose opacity also changes with the appearance (the track is
    /// 14% white on Sleep's light dusk, 10% on its night). sRGB, as
    /// `Color(hex:)`; built from UIKit alone, since the provider may run off
    /// the main actor.
    private static func dynamic(light: UInt32, _ lightOpacity: Double, dark: UInt32, _ darkOpacity: Double) -> Color {
        Color(uiColor: UIColor { trait in
            let isDark = trait.userInterfaceStyle == .dark
            let hex = isDark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: CGFloat(isDark ? darkOpacity : lightOpacity))
        })
    }

    /// `DS.ink` in an appearance, as sRGB hex, so the fade lands exactly on
    /// the page's ground whatever the token holds.
    private static func groundHex(dark: Bool) -> UInt32 {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard UIColor(DS.ink).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return dark ? 0x08090A : 0xF5F6F7
        }
        let byte = { (value: CGFloat) in UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return byte(red) << 16 | byte(green) << 8 | byte(blue)
    }

    /// The fade's 33 colours (t = 0, 1/32 … 1), worked out once per pillar
    /// and appearance.
    private static func mistRamp(_ pillar: BalancePillar, dark: Bool) -> [Color] {
        let key = MistKey(pillar: pillar, dark: dark)
        if let ramp = mistRamps[key] { return ramp }
        let mist = OKLab(hex: mistHex(pillar, dark: dark))
        let ground = OKLab(hex: groundHex(dark: dark))
        let steps = 32
        let ramp = (0...steps).map { index in
            mist.mixed(with: ground, smootherstep(pow(Double(index) / Double(steps), 1.3))).color
        }
        mistRamps[key] = ramp
        return ramp
    }

    /// 6t⁵ − 15t⁴ + 10t³: eases in and out with no kink at either end.
    private static func smootherstep(_ t: Double) -> Double {
        let t = min(max(t, 0), 1)
        return t * t * t * (t * (t * 6 - 15) + 10)
    }

    private struct RampKey: Hashable {
        let band: PillarBand
        let dark: Bool
        let count: Int
    }

    private struct MistKey: Hashable {
        let pillar: BalancePillar
        let dark: Bool
    }

    private static var arcRamps: [RampKey: [Color]] = [:]
    private static var mistRamps: [MistKey: [Color]] = [:]
}

/// A colour in OKLab (Björn Ottosson, 2020), where an even mix looks even.
/// The arc's tail → head and the mist → ground fade are mixed here, then
/// handed to SwiftUI as close-set sRGB colours.
private struct OKLab {
    var l: Double
    var a: Double
    var b: Double

    init(l: Double, a: Double, b: Double) {
        self.l = l
        self.a = a
        self.b = b
    }

    /// From an sRGB hex colour.
    init(hex: UInt32) {
        let red = Self.linear(Double((hex >> 16) & 0xFF) / 255)
        let green = Self.linear(Double((hex >> 8) & 0xFF) / 255)
        let blue = Self.linear(Double(hex & 0xFF) / 255)
        let lms = (l: cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue),
                   m: cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue),
                   s: cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue))
        l = 0.2104542553 * lms.l + 0.7936177850 * lms.m - 0.0040720468 * lms.s
        a = 1.9779984951 * lms.l - 2.4285922050 * lms.m + 0.4505937099 * lms.s
        b = 0.0259040371 * lms.l + 0.7827717662 * lms.m - 0.8086757660 * lms.s
    }

    /// `t` of the way to `other` (0 is self, 1 is other).
    func mixed(with other: OKLab, _ t: Double) -> OKLab {
        OKLab(l: l + (other.l - l) * t, a: a + (other.a - a) * t, b: b + (other.b - b) * t)
    }

    /// Back to sRGB, clamped into gamut.
    var color: Color {
        let lms = (l: pow(l + 0.3963377774 * a + 0.2158037573 * b, 3),
                   m: pow(l - 0.1055613458 * a - 0.0638541728 * b, 3),
                   s: pow(l - 0.0894841775 * a - 1.2914855480 * b, 3))
        let red = 4.0767416621 * lms.l - 3.3077115913 * lms.m + 0.2309699292 * lms.s
        let green = -1.2684380046 * lms.l + 2.6097574011 * lms.m - 0.3413193965 * lms.s
        let blue = -0.0041960863 * lms.l - 0.7034186147 * lms.m + 1.7076147010 * lms.s
        return Color(.sRGB, red: Self.gamma(red), green: Self.gamma(green), blue: Self.gamma(blue), opacity: 1)
    }

    private static func linear(_ channel: Double) -> Double {
        channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }

    private static func gamma(_ channel: Double) -> Double {
        let value = min(max(channel, 0), 1)
        return value <= 0.0031308 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
    }
}

// MARK: - Hero

/// The top of a pillar page: the pillar's scene and the big ring on its
/// water. The page's navigation bar sits on its sky (`PillarPageView`: back,
/// the pillar's name over today's date, info, in `PillarHeaderInk`), so the
/// status bar can take the header's ink too, white on Sleep's dusk.
///
/// Put it first in the page's scroll view, with the scroll view running
/// under the status bar and the bar (`.ignoresSafeArea(edges: .top)`), so
/// the art starts at the very top of the screen as approved; the hero finds
/// the status bar itself and keeps the ring clear of the bar under it. A
/// scroll view that keeps the safe area works too, as does a sheet. Its
/// height is `height(forWidth:)`; the sky colour carries on above it, so a
/// pull past the top never shows a gap.
struct PillarHero: View {
    let pillar: BalancePillar
    let page: PillarPage

    /// How far the status bar reaches down into the hero while the page rests
    /// at its top (see `measure`). Nil before the first layout, when the hero
    /// is taken to start at the top of the screen, as the page should put it.
    @State private var statusReach: CGFloat?
    /// The width `statusReach` was measured at: a new one (an iPad turned, a
    /// window resized) measures again.
    @State private var measuredWidth: CGFloat = 0

    init(pillar: BalancePillar, page: PillarPage) {
        self.pillar = pillar
        self.page = page
    }

    /// The approved mockup's proportions, on its 390 pt width.
    fileprivate enum Proportions {
        static let width: CGFloat = 390
        /// The art's height: it starts at the top of the screen.
        static let height: CGFloat = 372
        /// The ring's centre, from the top.
        static let ringCentre: CGFloat = 222
        static let waterline: CGFloat = 237
        /// iPad: the hero stops growing here.
        static let maxHeight: CGFloat = 440
    }

    /// The navigation bar's row under the status bar, which the ring keeps
    /// clear of: a standard bar's height.
    fileprivate static let navHeight: CGFloat = 44
    fileprivate static let navGap: CGFloat = 2

    /// The hero's height on a page this wide: the art's 372/390 of the width
    /// (the whole of it, status bar included), up to 440 pt on iPad.
    /// `PillarMistBackground` holds the mist this far down.
    static func height(forWidth width: CGFloat) -> CGFloat {
        guard width.isFinite, width > 0 else { return Proportions.height }
        return min(width * Proportions.height / Proportions.width, Proportions.maxHeight)
    }

    var body: some View {
        PillarHeroLayout(statusReach: statusReach ?? Self.windowTopInset) {
            art
            ring
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            measure(frame)
        }
    }

    // MARK: Parts

    /// The scene at its own proportions and the full width, standing on the
    /// hero's bottom edge, where its fog turns into the page's mist. On iPad,
    /// where the hero stops at 440 pt, the art runs on above the hero (out of
    /// sight, or under the status bar) rather than being cut short; above it
    /// the sky's top colour carries on for a pull past the top.
    private var art: some View {
        Image(PillarPalette.artName(pillar))
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fill)
            .background(alignment: .top) {
                PillarPalette.sky(pillar)
                    .frame(height: Self.skyReach)
                    .offset(y: 1 - Self.skyReach)
            }
            .accessibilityHidden(true)
    }

    /// How far the sky's colour carries on above the art.
    private static let skyReach: CGFloat = 1_200

    /// The big ring, read as one element: "Sleep, 35 of 100", "Short on
    /// sleep".
    private var ring: some View {
        PillarRing(score: page.score, band: page.band, word: page.word, size: .hero,
                   track: PillarPalette.track(pillar))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(ringLabel)
            .accessibilityValue(page.word)
    }

    private var ringLabel: String {
        guard let score = page.score else { return pillar.title }
        return String(localized: "\(pillar.title), \(score) of 100", comment: "Balance, VoiceOver: a pillar's score")
    }

    // MARK: The status bar

    /// Where the status bar ends, against where the hero starts while the
    /// page rests at its top: the whole inset when the scroll view runs under
    /// the status bar (the art then starts at the top of the screen, as
    /// approved); nothing when the hero already starts below it (a page that
    /// keeps the safe area, a sheet). Taken from the first layout, and again
    /// only for a new width, so scrolling never moves the ring.
    private func measure(_ frame: CGRect) {
        guard statusReach == nil || abs(frame.width - measuredWidth) > 0.5 else { return }
        let top = Self.windowTopInset
        measuredWidth = frame.width
        statusReach = min(top, max(0, top - frame.minY))
    }

    /// The window's top safe area: the status bar and the Dynamic Island's
    /// room. A scroll view's content isn't told it, so the hero asks the
    /// window.
    private static var windowTopInset: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let window = scene?.keyWindow ?? scene?.windows.first
        return window?.safeAreaInsets.top ?? 0
    }
}

/// The page header's colours on a pillar's sky, as measured on the mockups:
/// white on Sleep's dusk (5.1:1 and up, with a faint shadow), near-black on
/// Eat's and Train's mornings (6.7:1 and up), near-white on every dark sky.
/// Once the page has scrolled and the bar has its own ground, the app's
/// silver on it (`scrolled`).
struct PillarHeaderInk {
    let title: Color
    let date: Color
    let glyph: Color
    let glass: Color
    let glassLine: Color
    let shadow: Color
    let shadowRadius: CGFloat

    init(pillar: BalancePillar, scheme: ColorScheme, scrolled: Bool = false) {
        if scrolled {
            title = DS.silver
            date = PillarPageInk.secondary
            glyph = DS.silver
            glass = DS.silver.opacity(0.08)
            glassLine = .clear
            shadow = .clear
            shadowRadius = 0
        } else if scheme == .dark {
            title = Color(hex: 0xF5F6F7)
            date = Color(hex: 0xD5D8DD)
            glyph = Color(hex: 0xF5F6F7)
            glass = Color.white.opacity(0.12)
            glassLine = Color.white.opacity(0.16)
            shadow = .clear
            shadowRadius = 0
        } else if pillar == .sleep {
            title = .white
            date = .white
            glyph = .white
            glass = Color.white.opacity(0.18)
            glassLine = Color.white.opacity(0.26)
            shadow = Color(hex: 0x1E1E50, opacity: 0.25)
            shadowRadius = 1
        } else {
            title = Color(hex: 0x15171A)
            date = Color(hex: pillar == .eat ? 0x4A4E56 : 0x454B50)
            glyph = Color(hex: 0x15171A)
            glass = Color.white.opacity(0.55)
            glassLine = Color.white.opacity(0.7)
            shadow = .clear
            shadowRadius = 0
        }
    }
}

/// A glass circle's press: a little smaller and dimmer while held.
struct PillarNavPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Sizes the hero to its width (`PillarHero.height(forWidth:)`) and places
/// its two parts, in order: the art standing on the bottom edge, the ring on
/// the water, clear of the navigation bar under the status bar.
private struct PillarHeroLayout: Layout {
    /// How far the status bar reaches down into the hero.
    var statusReach: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = Self.width(proposal)
        return CGSize(width: width, height: PillarHero.height(forWidth: width))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else {
            for subview in subviews {
                subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
            }
            return
        }
        let shape = PillarHero.Proportions.self
        let scale = bounds.width / shape.width
        let artHeight = shape.height * scale
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.maxY), anchor: .bottom,
                          proposal: ProposedViewSize(width: bounds.width, height: artHeight))

        // The ring where the mockup has it, 15 pt above the waterline. On
        // iPad, where the art runs on above a 440 pt hero, the waterline
        // rides higher: the ring follows it as far as the bar allows.
        let navBottom = statusReach + PillarHero.navGap + PillarHero.navHeight
        let radius = subviews[1].sizeThatFits(.unspecified).height / 2
        var centre = bounds.height * shape.ringCentre / shape.height
        if artHeight > bounds.height + 0.5 {
            let waterline = bounds.height - (shape.height - shape.waterline) * scale
            centre = min(centre, waterline - (shape.waterline - shape.ringCentre))
        }
        centre = max(centre, navBottom + 12 + radius)
        subviews[1].place(at: CGPoint(x: bounds.midX, y: bounds.minY + centre), anchor: .center,
                          proposal: .unspecified)
    }

    /// The width offered, or the mockup's when none is.
    private static func width(_ proposal: ProposedViewSize) -> CGFloat {
        guard let width = proposal.width, width.isFinite, width > 0 else { return PillarHero.Proportions.width }
        return width
    }
}

// MARK: - Mist

/// The page's background under the scrolling content: the pillar's mist,
/// held under the hero (where the art's fog ends in exactly this colour),
/// then fading to `DS.ink` by half the content's height (fade option A, as
/// approved: neutral by mid-page), and `DS.ink` below.
///
/// Use it as `.background(alignment: .top) { PillarMistBackground(pillar:) }`
/// on the scroll view's content, the hero first in it. The fade's stops are
/// mixed in OKLab (`PillarPalette.mistStops`); no noise overlay, as the app's
/// other gradients have none.
struct PillarMistBackground: View {
    let pillar: BalancePillar

    @Environment(\.colorScheme) private var scheme

    init(pillar: BalancePillar) {
        self.pillar = pillar
    }

    /// The shortest fade, for a page too short for half its height to clear
    /// the hero by much.
    private static let shortestFade: CGFloat = 240

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let hold = PillarHero.height(forWidth: size.width)
            let end = max(hold + Self.shortestFade, size.height * 0.5)
            ZStack(alignment: .top) {
                DS.ink
                LinearGradient(stops: PillarPalette.mistStops(pillar, dark: scheme == .dark, hold: hold, end: end),
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: end)
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Previews

#if DEBUG
fileprivate extension PillarPage {
    /// A page with just the ring's numbers, for the hero's previews.
    static func heroPreview(_ pillar: BalancePillar, score: Int?) -> PillarPage {
        let band = PillarBand(score: score)
        return PillarPage(pillar: pillar, score: score, status: score == nil ? .notTracked : .scored, band: band,
                          word: PillarPages.word(pillar, band: band), coach: "", meta: "", stats: [],
                          insight: nil, tipsLabel: band.rangeLabel, tips: [], askQuestion: "", timeline: [],
                          askQuestionWithSleep: nil)
    }
}

private struct PillarHeroPreview: View {
    let pillar: BalancePillar
    let score: Int?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PillarHero(pillar: pillar, page: .heroPreview(pillar, score: score))
                Color.clear.frame(height: 1_400)
            }
            .background(alignment: .top) { PillarMistBackground(pillar: pillar) }
        }
        .ignoresSafeArea(edges: .top)
        .background(DS.ink)
    }
}

#Preview("Sleep 35") { PillarHeroPreview(pillar: .sleep, score: 35) }
#Preview("Eat 56") { PillarHeroPreview(pillar: .eat, score: 56) }
#Preview("Train 78") { PillarHeroPreview(pillar: .train, score: 78) }
#Preview("Eat, not tracked") { PillarHeroPreview(pillar: .eat, score: nil) }
#endif
