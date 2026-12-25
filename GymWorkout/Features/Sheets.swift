//
//  Sheets.swift
//  GymWorkout
//
//  The two bottom panels the 3D view raises:
//   • `MusclePanelSheet` — screen 1d, Muscle Activation.
//   • `MistakeBar`       — screen 1e, a tapped technique cue: its common
//                          mistake, shown on the model with Premium.
//
//  Both are drawn in-canvas rather than as system sheets: the design specifies
//  its own 26pt shoulder, hairline and grabber, and a system sheet would bring
//  chrome that fights it.
//
//  Their content lives apart from the panels (`MuscleActivationContent`,
//  `MistakeContent`): on iPad the trainer has room to show it beside the
//  model, in its inspector (`CueDetailContent`), instead of over it. The
//  panels only wrap that content in a `SheetScaffold`.
//

import SwiftUI

// MARK: - Muscle activation (1d)

struct MusclePanelSheet: View {
    var exerciseName: String
    var muscles: [MuscleActivation]
    var stabilisers: [String]
    /// The live model's chest paint, for the map's chest bands.
    var chest: ChestPaint.Heads? = nil
    var onDone: () -> Void

    var body: some View {
        SheetScaffold(grabberBottomSpacing: 18) {
            MuscleActivationContent(exerciseName: exerciseName, muscles: muscles,
                                    stabilisers: stabilisers, chest: chest, onDone: onDone)
        }
    }
}

/// Which muscles the lift works and how hard: front and back on the studio
/// ground, the activation bars, and the stabilisers left out.
struct MuscleActivationContent: View {
    /// Upper-cased, for the sheet's eyebrow.
    var exerciseName: String = ""
    var muscles: [MuscleActivation]
    var stabilisers: [String]
    /// How the live model paints the chest's three heads; the map's chest
    /// bands follow it.
    var chest: ChestPaint.Heads? = nil
    /// Drawn in the iPad trainer's inspector rather than in a sheet: an
    /// eyebrow for a header, both figures at one height, a size up
    /// throughout.
    var inline: Bool = false
    /// The sheet's Done; nil draws none.
    var onDone: (() -> Void)? = nil

    /// The inspector column, which the figures are sized to.
    @State private var columnWidth: CGFloat = 0

    var body: some View {
        if inline {
            inlineBody
        } else {
            sheetBody
        }
    }

    // MARK: Sheet

    private var sheetBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    MetaLine(text: exerciseName, em: 0.10)
                    Text("Muscles Worked")
                        .font(.ui(22, .semibold))
                        .tracking(-0.45)
                        .foregroundStyle(DS.silver)
                        .padding(.top, 5)
                }
                Spacer(minLength: 8)
                if let onDone {
                    Button("Done", action: onDone)
                        .font(.ui(13, .semibold))
                        .foregroundStyle(DS.silver)
                        .buttonStyle(.plain)
                        .padCancelShortcut()
                }
            }

            bodyMap
                .padding(.top, 18)

            VStack(alignment: .leading, spacing: 17) {
                ForEach(muscles) { muscle in
                    MuscleActivationRow(muscle: muscle)
                }
            }
            .padding(.top, 20)

            if !notedStabilisers.isEmpty {
                Hairline(opacity: 0.07).padding(.top, 22)

                Text(stabiliserNote)
                    .font(.ui(11.5))
                    .cssLineHeight(11.5, 1.55)
                    .foregroundStyle(DS.silver.opacity(0.42))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
            }
        }
    }

    /// The stabilisers the note names. A stance's own rows can promote one of
    /// the exercise's stabilisers (the Wide stances light the adductors), and
    /// the note must not then call that muscle hidden (2026-11-21).
    private var notedStabilisers: [String] {
        stabilisers.filter { name in
            !muscles.contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        }
    }

    /// Names this lift's own stabilisers — the muscles under the 20% cut:
    /// "Hidden stabilizers (under 20%): Obliques, Rotator cuff" (2026-12-15:
    /// a label, so no language has to agree "hidden" with the names). The
    /// count only picks the label's plural form.
    private var stabiliserNote: String {
        let names = L10n.labelList(notedStabilisers.map { L10n.content($0) })
        return String(localized: "muscles.hiddenStabilizers", defaultValue: "\(notedStabilisers.count) hidden stabilizers (under 20%): \(names)",
                      comment: "Muscles Worked, under the list: a label, then the lift's stabilizers, each under 20% of the work, which the list leaves out. The count picks the label's form and isn't shown: Hidden stabilizer (under 20%): Rotator cuff; Hidden stabilizers (under 20%): Obliques, Rotator cuff")
    }

    /// Front and back side by side on the studio ground, both always shown so
    /// back-of-body work (lats, triceps, glutes) is never a tap away.
    private var bodyMap: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(BodySide.allCases, id: \.self) { side in
                    VStack(spacing: 8) {
                        BodyMapFigure(side: side, muscles: muscles, chest: chest)
                        Text(side.title)
                            .font(.mono(9, .semibold))
                            .trackingEm(0.10, size: 9)
                            .foregroundStyle(DS.silver.opacity(0.4))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 16)
            .padding(.bottom, 12)
            // Tall enough to read a single muscle at a glance, but capped by
            // the screen so the panel still fits on a small phone.
            .containerRelativeFrame(.vertical) { height, _ in min(370, height * 0.46) }
            .background(
                ViewportGround(inner: DS.viewportInner, outer: DS.viewportOuter,
                               rx: 0.90, ry: 0.70, cx: 0.5, cy: 0.45)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            )

            legend(size: 9)
        }
    }

    private func legend(size: CGFloat) -> some View {
        HStack(spacing: 16) {
            legendItem(DS.activation, ActivationRank.primary.title.uppercased(), size: size)
            legendItem(ActivationRank.secondary.barColor, ActivationRank.secondary.title.uppercased(), size: size)
        }
        .frame(maxWidth: .infinity)
    }

    private func legendItem(_ color: Color, _ title: String, size: CGFloat) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title)
                .font(.mono(size, .medium))
                .trackingEm(0.08, size: size)
                .foregroundStyle(DS.silver.opacity(0.5))
        }
    }

    // MARK: Inline (iPad inspector)

    private var inlineBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionEyebrow(text: "MUSCLES WORKED")

            // A fixed figure height rather than the sheet's share of the
            // screen: inside a scroll view that share would be measured
            // against the scroll view, not the window.
            BodyMapPair(source: .muscles(muscles, chest: chest), figureHeight: inlineFigureHeight)
                .padding(.top, 22)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
                .background(
                    ViewportGround(inner: DS.viewportInner, outer: DS.viewportOuter,
                                   rx: 0.90, ry: 0.70, cx: 0.5, cy: 0.45, aspectLocked: true)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                )
                .padding(.top, 14)

            legend(size: 10)
                .padding(.top, 14)

            VStack(alignment: .leading, spacing: 18) {
                ForEach(muscles) { muscle in
                    MuscleActivationRow(muscle: muscle)
                }
            }
            .padding(.top, 22)

            if !notedStabilisers.isEmpty {
                Hairline(opacity: 0.07).padding(.top, 22)

                Text(stabiliserNote)
                    .font(.ui(12))
                    .cssLineHeight(12, 1.55)
                    .foregroundStyle(DS.silver.opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 14)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { columnWidth = $0 }
    }

    /// 280pt figures, shrunk only as far as a 360pt inspector needs to keep
    /// the pair clear of the tile's rounded edges.
    private var inlineFigureHeight: CGFloat {
        guard columnWidth > 0 else { return 260 }
        let fit = (columnWidth - 40) / (2 * BodyMapCanvas.aspect + 0.10)
        return min(280, max(160, fit))
    }
}

// MARK: - Technique cue (1e)

/// One cue opened in place on the iPad trainer's inspector: its common
/// mistake in words, and the correct-form / common-mistake switch for the
/// model. On iPhone a tapped cue is the `MistakeBar`.
struct CueDetailContent: View {
    var cue: TechniqueCue
    var number: Int
    var mode: FormMode
    var mistakeLocked: Bool = false
    /// The mistake is playing on the model.
    var showsMistake: Bool = false
    /// Whether that mistake has a yellow ghost over the model to key.
    var drawsGhost: Bool = false
    /// Opens the cue's x-ray demo (`XRayDemos`); nil draws no button.
    var onShowXRay: (() -> Void)? = nil
    var onSelectMode: (FormMode) -> Void
    /// The card's collapse; nil draws none.
    var onClose: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    MetaLine(text: "TECHNIQUE CUE \(String(format: "%02d", number))", em: 0.10)
                    Text(cue.title.localizedContent)
                        .font(.ui(20, .semibold))
                        .tracking(-0.4)
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                }
                Spacer(minLength: 0)
                if let onClose {
                    Button(action: onClose) {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(DS.silver.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                    .dsHover(.highlight)
                    .accessibilityLabel("Close cue")
                }
            }

            MistakeContent(cue: cue, drawsGhost: showsMistake && drawsGhost)
                .padding(.top, 16)

            FormModeToggle(mode: mode, mistakeLocked: mistakeLocked, onSelect: onSelectMode)
                .padding(.top, 20)

            if let onShowXRay {
                XRayButton(action: onShowXRay)
                    .padding(.top, 10)
            }
        }
    }
}

/// Opens a cue's x-ray demo: the glass `WideButton`, with a see-through cube
/// ahead of its title.
private struct XRayButton: View {
    var action: () -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: "cube.transparent")
                    .font(.system(size: layout.isRegular ? 14 : 13, weight: .semibold))
                Text("See It in 3D X-Ray")
                    .font(.ui(layout.isRegular ? 15 : 13.5, .semibold))
            }
            .foregroundStyle(DS.silver)
            .frame(maxWidth: .infinity)
            .padding(.vertical, layout.isRegular ? 15 : 13)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(DS.silver.opacity(0.07))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(DS.silver.opacity(0.10), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 13)
        .accessibilityHint("Shows the bones under see-through muscle, from any angle and in slow motion")
    }
}

/// Correct form or common mistake, as one 44pt two-segment switch in the
/// `MonoSegmentedControl` style — with a lock on the mistake for a free
/// account, which that control can't draw. A tap only asks: the caller
/// decides (and opens the paywall instead), so the switch shows `mode`, not
/// the tap.
private struct FormModeToggle: View {
    var mode: FormMode
    var mistakeLocked: Bool
    var onSelect: (FormMode) -> Void

    var body: some View {
        HStack(spacing: 4) {
            segment(.correct, title: String(localized: "CORRECT FORM"), locked: false)
            segment(.mistake, title: String(localized: "COMMON MISTAKE"), locked: mistakeLocked)
        }
        .padding(3)
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(DS.silver.opacity(0.06))
        )
        // The cap `MonoSegmentedControl` puts on a full-width track, so the
        // switch doesn't run the width of a card in the stacked inspector.
        .frame(maxWidth: 440, alignment: .leading)
    }

    private func segment(_ value: FormMode, title: String, locked: Bool) -> some View {
        let isOn = mode == value
        return Button { onSelect(value) } label: {
            HStack(spacing: 5) {
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .semibold))
                }
                Text(title)
                    .font(.mono(10.5, .semibold))
                    .trackingEm(0.08, size: 10.5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isOn ? DS.ink : DS.silver.opacity(0.55))
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isOn ? DS.silver : .clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 8)
        .accessibilityLabel(value == .correct ? "Show correct form" : "Show common mistake")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityHint(locked ? "Comes with Premium" : "")
    }
}

// MARK: - Common mistake (compact)

/// A tapped cue on iPhone: its common mistake in words, under the model.
/// With Premium the mistake also plays on the model as a yellow ghost; a free
/// account reads it, and the button that shows it on the model wears a lock.
struct MistakeBar: View {
    var cue: TechniqueCue
    /// The mistake is playing on the model.
    var onModel: Bool
    /// A yellow ghost is drawn over the model; the key says what it is.
    var drawsGhost: Bool
    /// Showing the mistake on the model is Premium's: the button wears a
    /// lock, and tapping it is the caller's cue to open the paywall.
    var modelLocked: Bool
    var onShowOnModel: () -> Void
    /// Opens the cue's x-ray demo; nil when the cue has none.
    var onShowXRay: (() -> Void)? = nil
    var onDone: () -> Void

    var body: some View {
        SheetScaffold(bottomPadding: 26, grabberBottomSpacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                MistakeContent(cue: cue, drawsGhost: onModel && drawsGhost, onDone: onDone)

                if !onModel {
                    showOnModelButton
                        .padding(.top, 14)
                }

                if let onShowXRay {
                    XRayButton(action: onShowXRay)
                        .padding(.top, 9)
                }
            }
        }
    }

    /// The glass `WideButton`, with a lock ahead of its title when locked.
    private var showOnModelButton: some View {
        Button(action: onShowOnModel) {
            HStack(spacing: 5) {
                if modelLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                }
                Text("See It on the Model")
                    .font(.ui(13.5, .semibold))
            }
            .foregroundStyle(DS.silver)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(DS.silver.opacity(0.07))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(DS.silver.opacity(0.10), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint(modelLocked ? "Comes with Premium" : "")
    }
}

/// What the playing mistake is, and the key to its yellow ghost.
struct MistakeContent: View {
    var cue: TechniqueCue
    /// A yellow ghost is drawn over the model; the key says what it is.
    var drawsGhost: Bool
    /// The bar's Done; nil draws none.
    var onDone: (() -> Void)? = nil

    @Environment(\.dsLayout) private var layout

    var body: some View {
        if layout.isRegular {
            regularBody
        } else {
            compactBody
        }
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("COMMON MISTAKE")
                    .font(.mono(9.5, .semibold))
                    .trackingEm(0.11, size: 9.5)
                    .foregroundStyle(DS.activationText)
                Spacer(minLength: 8)
                if let onDone {
                    Button("Done", action: onDone)
                        .font(.ui(13, .semibold))
                        .foregroundStyle(DS.silver)
                        .buttonStyle(.plain)
                        .padCancelShortcut()
                }
            }

            Text(cue.mistake.localizedContent)
                .font(.ui(14))
                .cssLineHeight(14, 1.5)
                .foregroundStyle(DS.silver.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

            if drawsGhost {
                HStack(spacing: 8) {
                    ghostKey
                    Text("Yellow shows the mistake · the model shows correct form")
                        .font(.ui(12))
                        .foregroundStyle(DS.silver.opacity(0.5))
                }
                .padding(.top, 10)
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// A size up, and the key wraps in a narrow inspector column.
    private var regularBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("COMMON MISTAKE")
                .font(.mono(10, .semibold))
                .trackingEm(0.11, size: 10)
                .foregroundStyle(DS.activationText)

            Text(cue.mistake.localizedContent)
                .font(.ui(14.5))
                .cssLineHeight(14.5, 1.5)
                .foregroundStyle(DS.silver.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 9)

            if drawsGhost {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    // Level with the first line's x-height, not its baseline.
                    ghostKey
                        .alignmentGuide(.firstTextBaseline) { d in d.height + 2 }
                    Text("Yellow shows the mistake · the model shows correct form")
                        .font(.ui(13))
                        .cssLineHeight(13, 1.4)
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 12)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var ghostKey: some View {
        Capsule()
            .fill(DS.fault)
            .overlay(Capsule().strokeBorder(DS.faultShade, lineWidth: 0.5))
            .frame(width: 18, height: 4)
    }
}

private extension View {
    /// Esc closes an in-canvas panel on iPad; nothing changes on iPhone.
    @ViewBuilder
    func padCancelShortcut() -> some View {
        if DS.isPad {
            keyboardShortcut(.cancelAction)
        } else {
            self
        }
    }
}
