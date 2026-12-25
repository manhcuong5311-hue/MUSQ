//
//  SpeakNameButton.swift
//  GymWorkout
//
//  The speaker beside an exercise's or a stretch's name (2026-12-15): a
//  tap says the name in American English (`NameSpeaker`). It shows in
//  every app language, since names stay English in all of them. Silver
//  like every control, never the activation color: faint until tapped,
//  full while the name is said, its waves moving then unless Reduce Motion
//  is on.
//
//  It sits at the end of the grey target line under the title, right
//  after that line's last word (`speakerAtEnd`), so the title lays out
//  exactly as it did before the speaker; a 44-pt square around the small
//  glyph answers the thumb. The owner picked this look on 2026-12-16 over
//  a glyph right after the title, which cost long names their width, and
//  a round button by the heart.
//

import SwiftUI

struct SpeakNameButton: View {
    /// The name exactly as its title shows it.
    var name: String
    /// The glyph's point size; nil is 11, or 12 in regular.
    var size: CGFloat? = nil

    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    /// Whether the speaker shows: the phone has the voice.
    static var isShown: Bool { NameSpeaker.shared.hasVoice }

    var body: some View {
        let speaker = NameSpeaker.shared
        let isSpeaking = speaker.speaking == name
        if speaker.hasVoice {
            Button { speaker.speak(name) } label: {
                icon(isSpeaking, size: Self.glyphSize(size, regular: layout.isRegular))
                    // 44 pt to the touch: a square around the glyph, drawn
                    // over the line and the title, which don't move
                    // (`speakerAtEnd`).
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(SpeakerHover())
            .accessibilityLabel(String(localized: "Hear the name",
                                       comment: "VoiceOver label of the speaker beside an exercise's or a stretch's name; a tap says the name aloud"))
            .accessibilityHint(String(localized: "Says the name in American English",
                                      comment: "VoiceOver hint of the speaker beside an exercise's or a stretch's name: a tap says that name aloud. The voice is always American English: names stay English in every language"))
            .accessibilityAddTraits(.startsMediaSession)
            // Never on in the background, or behind Control Center or a call.
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { speaker.stop() }
            }
            .task { speaker.prepare() }
        }
    }

    /// The glyph's size: `size`, else 11, or 12 in regular.
    static func glyphSize(_ size: CGFloat?, regular: Bool) -> CGFloat {
        size ?? (regular ? 12 : 11)
    }

    private func icon(_ isSpeaking: Bool, size: CGFloat) -> some View {
        Image(systemName: isSpeaking ? "speaker.wave.2.fill" : "speaker.wave.2")
            .font(.system(size: size, weight: .regular))
            .foregroundStyle(DS.silver.opacity(isSpeaking ? 1 : 0.5))
            .symbolEffect(.variableColor.iterative, isActive: isSpeaking && !reduceMotion)
            .contentTransition(.symbolEffect(.replace))
    }
}

extension View {
    /// This line, the grey target line under a title, with the speaker
    /// for `name` right after its last word; the line alone, as before,
    /// when the phone has no American English voice. `size` is the
    /// glyph's (`SpeakNameButton`).
    @ViewBuilder
    func speakerAtEnd(name: String, size: CGFloat? = nil) -> some View {
        if SpeakNameButton.isShown {
            SpeakerAfterLine(spacing: SpeakerAfterLine.spacing) {
                self
                SpeakerRoom(size: size)
            }
            // The speaker goes where the line's text ends, which only the
            // text's own layout knows: on a line that wraps, that's on its
            // last row, not after the longest one.
            .overlayPreferenceValue(Text.LayoutKey.self, alignment: .topLeading) { texts in
                SpeakerOverRow(texts: texts, name: name, size: size)
            }
        } else {
            self
        }
    }
}

/// The line and the speaker's room. The line lays out as it does
/// alone, as many rows high, so the header keeps its height; it gives up
/// only the glyph's width, so a long line truncates before the glyph could
/// be cut. The speaker itself is drawn over the row (`SpeakerOnSpot`).
private struct SpeakerAfterLine: Layout {
    /// From the line's last letter to the speaker.
    static let spacing: CGFloat = 6

    var spacing: CGFloat

    private struct Fit {
        /// The row's size, never wider than offered.
        var size: CGSize
        /// What the line is offered: the width beside the speaker, and the
        /// height it takes alone.
        var lineProposal: ProposedViewSize
        var room: CGSize
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let fit = fit(proposal, subviews) else {
            return subviews.first?.sizeThatFits(proposal) ?? .zero
        }
        return fit.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let fit = fit(proposal, subviews) else {
            subviews.first?.place(at: bounds.origin, proposal: proposal)
            return
        }
        subviews[0].place(at: bounds.origin, proposal: fit.lineProposal)
        // Unseen: the room only keeps the line short enough.
        subviews[1].place(at: CGPoint(x: bounds.maxX - fit.room.width, y: bounds.midY),
                          anchor: .leading, proposal: .unspecified)
    }

    private func fit(_ proposal: ProposedViewSize, _ subviews: Subviews) -> Fit? {
        guard subviews.count == 2 else { return nil }
        let room = subviews[1].sizeThatFits(.unspecified)
        let width = spacing + room.width
        let alone = subviews[0].sizeThatFits(proposal)
        let lineProposal = ProposedViewSize(width: proposal.width.map { max(0, $0 - width) },
                                            height: alone.height)
        let line = subviews[0].sizeThatFits(lineProposal)
        // Text rounds its width up to the pixel, which may pass the width
        // it was offered: the row keeps to what it's offered.
        let size = CGSize(width: min(line.width + width, proposal.width ?? .infinity),
                          height: max(alone.height, line.height))
        return Fit(size: size, lineProposal: lineProposal, room: room)
    }
}

/// The speaker, over the row it shares with the line, right after the
/// line's last word.
private struct SpeakerOverRow: View {
    /// The line's text, laid out.
    var texts: Text.LayoutKey.Value
    var name: String
    var size: CGFloat?

    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { proxy in
            SpeakerOnSpot(end: end(in: proxy), spacing: SpeakerAfterLine.spacing) {
                SpeakerRoom(size: size)
                SpeakNameButton(name: name, size: size)
            }
        }
    }

    /// Where the line's text ends: the end of its last row (the row's left
    /// end in a right-to-left language), on that row's middle; nil should
    /// the text's layout be unknown.
    private func end(in proxy: GeometryProxy) -> SpeakerLineEnd? {
        guard let text = texts.last, let row = text.layout.last else { return nil }
        let origin = proxy[text.origin]
        let bounds = row.typographicBounds
        let rightToLeft = direction == .rightToLeft
        // The row's middle: its baseline, raised by half of what its
        // letters reach above the baseline less what they reach below.
        return SpeakerLineEnd(x: origin.x + (rightToLeft ? bounds.rect.minX : bounds.rect.maxX),
                              y: origin.y + bounds.origin.y - (bounds.ascent - bounds.descent) / 2,
                              rightToLeft: rightToLeft)
    }
}

/// Where the line ends in its row, as the row's `GeometryReader` sees
/// it: from the row's left edge, whichever way the language runs.
private struct SpeakerLineEnd {
    var x: CGFloat
    var y: CGFloat
    var rightToLeft: Bool
}

/// The speaker, over the row: the glyph `spacing` past where the line
/// ends, its middle on the middle of the line's last row, with the 44-pt
/// square to touch centred on it; at the row's end should where the line
/// ends be unknown. The room is the glyph's size, unseen.
private struct SpeakerOnSpot: Layout {
    var end: SpeakerLineEnd?
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let glyph = subviews[0].sizeThatFits(.unspecified)
        // The glyph's middle, from the row's leading edge, which is its
        // right edge in a right-to-left language: SwiftUI lays the row out
        // from there.
        var middle = CGPoint(x: bounds.width - glyph.width / 2, y: bounds.height / 2)
        if let end {
            let past = spacing + glyph.width / 2
            middle = CGPoint(x: end.rightToLeft ? bounds.width - (end.x - past) : end.x + past, y: end.y)
        }
        for subview in subviews {
            subview.place(at: CGPoint(x: bounds.minX + middle.x, y: bounds.minY + middle.y),
                          anchor: .center, proposal: .unspecified)
        }
    }
}

/// The pointer's highlight on iPad: it hugs the glyph, since the 44-pt
/// square around it is for the thumb.
private struct SpeakerHover: ViewModifier {
    func body(content: Content) -> some View {
        if DS.isPad {
            content
                .contentShape(.hoverEffect, Circle().inset(by: 10))
                .hoverEffect(.highlight)
        } else {
            content
        }
    }
}

/// The speaker's room: the glyph's size, unseen.
private struct SpeakerRoom: View {
    var size: CGFloat?

    @Environment(\.dsLayout) private var layout

    var body: some View {
        Image(systemName: "speaker.wave.2")
            .font(.system(size: SpeakNameButton.glyphSize(size, regular: layout.isRegular), weight: .regular))
            .hidden()
            .accessibilityHidden(true)
    }
}
