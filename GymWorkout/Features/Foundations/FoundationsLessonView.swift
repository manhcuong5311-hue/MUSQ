//
//  FoundationsLessonView.swift
//  GymWorkout
//
//  A Foundations lesson (2026-12-15, the owner's layout C): the x-ray model
//  on top playing the lesson, a bar of its parts coloured by kind (green
//  right, amber wrong, white the real lift), and the whole lesson as a list
//  under it — parts watched dimmed, the part on screen open with its line,
//  its second line and how far it has got. The last part is the real lift,
//  which "Open" takes to its own page. A base move with a tip keeps the
//  tip's offer pinned at the bottom: locked with PREMIUM for a free account,
//  one tap to the tip with Premium or Pro.
//

import SwiftUI

struct FoundationsLessonView: View {
    let lesson: Foundations.Lesson

    @Environment(\.dismiss) private var dismiss
    @Environment(Purchases.self) private var purchases
    @Environment(FoundationsRouter.self) private var router
    @State private var stage: FoundationsStage
    /// The rows have moved up under the grabber (`PartsFade`).
    @State private var partsScrolled = false
    @State private var partsHeight: CGFloat = 0

    init(lesson: Foundations.Lesson) {
        self.lesson = lesson
        _stage = State(initialValue: FoundationsStage(lesson: lesson))
    }

    private var premium: Bool { purchases.isPremium }
    private var tips: [Foundations.Lesson] { (lesson.tips ?? []).compactMap { Foundations.lesson($0) } }

    /// The next lesson on the path, past a tip the account can't open.
    private var next: Foundations.Lesson? {
        let all = Foundations.course.sections.flatMap(\.lessons).compactMap { Foundations.lesson($0) }
        guard let i = all.firstIndex(of: lesson) else { return nil }
        return all[(i + 1)...].first { !$0.isTip || premium }
    }

    private func lift(_ part: Foundations.Part) -> Exercise? {
        part.lifts?.compactMap(Foundations.exercise(named:)).first
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                ZStack(alignment: .bottomLeading) {
                    FoundationsViewport(stage: stage)
                    if case .failed = stage.status {
                        Text(FT("Model failed to load"))
                            .font(.ui(13))
                            .foregroundStyle(DS.silver.opacity(0.5))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if stage.status == .loading {
                        ProgressView().tint(DS.silver.opacity(0.4))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    playButton
                        .padding(.leading, 18)
                        .padding(.bottom, 10)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(FT("X-ray lesson"))
                .accessibilityHint(FT("Drag to turn · pinch to zoom · double-tap to reset"))

                FoundationsSegments(stage: stage)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 14)

                sheet
                    .frame(height: min(max(geo.size.height * 0.5, 330), 480))
            }
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(FoundationsTone.background)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .onAppear {
            let id = lesson.id
            stage.onFinish = { FoundationsProgress.shared.markDone(id) }
        }
        .onDisappear { stage.pause() }
        .onChange(of: router.unlock) { _, offer in if offer != nil { stage.pause() } }
    }

    // MARK: Header

    private var header: some View {
        ZStack {
            VStack(spacing: 3) {
                Text(FT(lesson.title))
                    .font(.ui(17, .semibold))
                    .tracking(-0.2)
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                Text(lesson.isTip ? String.localizedStringWithFormat(FT("TIP · %d PARTS"), lesson.parts.count)
                     : String.localizedStringWithFormat(FT("LESSON %d · %d PARTS"), Foundations.number(of: lesson) ?? 1, lesson.parts.count))
                    .font(.mono(9.5, .semibold))
                    .trackingEm(0.14, size: 9.5)
                    .foregroundStyle(DS.silver.opacity(0.45))
            }
            .padding(.horizontal, 70)
            HStack {
                CircleIconButton(diameter: 38, border: DS.silver.opacity(0.12), action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.silver)
                }
                .accessibilityLabel(FT("Close"))
                Spacer()
                Button { stage.slow.toggle() } label: {
                    Text(String(localized: "\(0.5.formatted())×", comment: "Playback speed as a multiple of normal, e.g. 0.5× is half speed"))
                        .font(.mono(11, .semibold))
                        .foregroundStyle(stage.slow ? Color(hex: 0x08090A) : DS.silver.opacity(0.85))
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(Capsule().fill(stage.slow ? Color(hex: 0xF5F6F7) : Color.clear))
                        .overlay(Capsule().strokeBorder(DS.silver.opacity(stage.slow ? 0 : 0.2), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(FT("Half speed"))
                .accessibilityAddTraits(stage.slow ? .isSelected : [])
            }
        }
        .frame(height: 46)
    }

    private var playButton: some View {
        Button(action: stage.togglePause) {
            Image(systemName: stage.finished ? "arrow.counterclockwise" : stage.paused ? "play.fill" : "pause.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(DS.silver)
                .frame(width: 40, height: 40)
                .background(Circle().fill(.ultraThinMaterial))
                .overlay(Circle().strokeBorder(DS.silver.opacity(0.14), lineWidth: 1))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .opacity(stage.status == .ready ? 1 : 0)
        .accessibilityLabel(stage.finished ? FT("Replay") : stage.paused ? FT("Play") : FT("Pause"))
    }

    // MARK: Parts

    private var sheet: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(DS.silver.opacity(0.2))
                .frame(width: 36, height: 4)
                .padding(.top, 8)
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(lesson.parts.enumerated()), id: \.offset) { index, part in
                            Group {
                                if index == stage.partIndex {
                                    FoundationsPartCard(stage: stage, part: part, lift: lift(part)) { exercise in
                                        router.open(exercise: exercise)
                                    }
                                    .padding(.vertical, 6)
                                } else {
                                    row(index, part)
                                }
                            }
                            .id(index)
                        }
                        if let note = lesson.note {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(DS.silver.opacity(0.45))
                                    .padding(.top, 1)
                                Text(FT(note))
                                    .font(.ui(13.5))
                                    .foregroundStyle(DS.silver.opacity(0.6))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.horizontal, 6)
                            .padding(.top, 12)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(FT("Good to know")): \(FT(note))")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 30)
                }
                // The rows fade out at both ends: the panel's edge cut a line
                // of text in half (2026-12-25). At rest the first part starts
                // right under the grabber, so the top fades only once scrolled.
                .mask { PartsFade(top: partsScrolled, foot: stage.finished ? 16 : 32).ignoresSafeArea(edges: .bottom) }
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top > 6
                } action: { _, scrolled in
                    withAnimation(.easeOut(duration: 0.15)) { partsScrolled = scrolled }
                }
                .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, height in
                    partsHeight = height
                }
                // The part before the current one stays in view, just clear
                // of the fade (22 pt, a row is 36 high): the current part
                // stands in the same place every time.
                .onChange(of: stage.partIndex) { _, index in
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo(max(index - 1, 0), anchor: UnitPoint(x: 0.5, y: 22 / max(partsHeight - 36, 100)))
                    }
                }
            }
            bottom
        }
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(FoundationsTone.panel)
                .overlay(
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(DS.silver.opacity(0.08), lineWidth: 1)
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func row(_ index: Int, _ part: Foundations.Part) -> some View {
        let past = index < stage.partIndex
        let color = FoundationsTone.color(part.type)
        let real = part.type == .real ? lift(part) : nil
        return Button { stage.seek(to: Double(part.start)) } label: {
            HStack(spacing: 14) {
                Group {
                    if past {
                        Circle().fill(color.opacity(0.85))
                    } else {
                        // Its kind's colour before it plays too (2026-12-25): in
                        // German or Japanese a coming mistake read as a step.
                        Circle().strokeBorder(part.type == .real ? DS.silver.opacity(0.38) : color.opacity(0.75), lineWidth: 1.5)
                    }
                }
                .frame(width: 11, height: 11)
                if let real {
                    (Text(FT("Real lift")).foregroundStyle(DS.silver.opacity(past ? 0.42 : 0.6))
                     + Text(verbatim: " · ").foregroundStyle(DS.silver.opacity(0.4))
                     + Text(real.name).fontWeight(.semibold).foregroundStyle(DS.silver.opacity(past ? 0.45 : 0.92)))
                        .font(.ui(15))
                        .lineLimit(1)
                } else {
                    Text(FT(part.line))
                        .font(.ui(15))
                        .foregroundStyle(DS.silver.opacity(past ? 0.42 : 0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)   // German: the longest lines lost their last word
                }
                Spacer(minLength: 6)
                if let real {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(DS.surfaceDim)
                        .frame(width: 34, height: 34)
                        .overlay(RenderSlot(id: real.slotID).clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous)))
                }
            }
            .padding(.vertical, 9)
            .padding(.horizontal, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(real == nil ? FoundationsTone.label(part) : "")
    }

    // MARK: Bottom

    private var bottom: some View {
        // Nothing to offer yet: no height at all, so the rows run on to the
        // end of the screen instead of stopping above an empty strip.
        let isEmpty = !stage.finished && tips.isEmpty
        return VStack(spacing: 10) {
            if stage.finished {
                if lesson.kind == .basic, Foundations.liftCount(lesson) > 0 {
                    Text(String.localizedStringWithFormat(FT("%d exercises in the app use this move"), Foundations.liftCount(lesson)))
                        .font(.mono(9.5, .semibold))
                        .trackingEm(0.1, size: 9.5)
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .textCase(.uppercase)
                }
                Button {
                    if let next { router.replace(with: next) } else { dismiss() }
                } label: {
                    HStack(spacing: 8) {
                        Text(next.map { String(format: FT("Next · %@"), FT($0.title)) } ?? FT("Done"))
                            .font(.ui(16.5, .semibold))
                            .lineLimit(1)
                        if next != nil {
                            Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold))
                        }
                    }
                    .foregroundStyle(Color(hex: 0x08090A))
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Capsule().fill(Color(hex: 0xF5F6F7)))
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            ForEach(tips, id: \.id) { tip in
                tipOffer(tip)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, isEmpty ? 0 : 6)
        .padding(.bottom, isEmpty ? 0 : 10)
        .animation(.easeOut(duration: 0.25), value: stage.finished)
    }

    /// A tip, pinned under a base move that has one (Squat has two).
    private func tipOffer(_ tip: Foundations.Lesson) -> some View {
        Button {
            stage.pause()
            router.open(tip, premium: premium)
        } label: {
            HStack(spacing: 12) {
                FoundationsThumb(id: tip.id, side: 46, radius: 12, locked: !premium)
                VStack(alignment: .leading, spacing: 3) {
                    if premium {
                        Text(FT("TRAINING TIP"))
                            .font(.mono(9, .semibold))
                            .trackingEm(0.14, size: 9)
                            .foregroundStyle(DS.silver.opacity(0.45))
                        Text(FT(tip.title))
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                    } else {
                        Text(FT(tip.hook ?? tip.title))
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                        FoundationsTipName(title: tip.title, locked: true)
                            .font(.ui(13))
                            .foregroundStyle(DS.silver.opacity(0.58))
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                Spacer(minLength: 6)
                if premium {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.35))
                } else {
                    FoundationsPremiumTag()
                }
            }
            .padding(11)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.silver.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The part on screen, open: its kind, its line, its second line, how far
/// it has got; the real lift's own row with "Open".
struct FoundationsPartCard: View {
    let stage: FoundationsStage
    let part: Foundations.Part
    let lift: Exercise?
    let open: (Exercise) -> Void

    var body: some View {
        let color = FoundationsTone.color(part.type)
        HStack(alignment: .top, spacing: 13) {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .shadow(color: color.opacity(0.7), radius: 6)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 0) {
                Text(FoundationsTone.label(part))
                    .font(.mono(9.5, .bold))
                    .trackingEm(0.14, size: 9.5)
                    .foregroundStyle(color)
                Text(FT(part.line))
                    .font(.ui(20, .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                if let sub = part.sub {
                    Text(FT(sub))
                        .font(.ui(14.5))
                        .foregroundStyle(DS.silver.opacity(0.62))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                if part.type == .real, let lift {
                    HStack(spacing: 11) {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(DS.surfaceDim)
                            .frame(width: 44, height: 44)
                            .overlay(RenderSlot(id: lift.slotID).clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(lift.name)
                                .font(.ui(15, .semibold))
                                .foregroundStyle(DS.silver)
                                .lineLimit(1)
                            Text(lift.localizedMeta)
                                .font(.mono(9, .medium))
                                .foregroundStyle(DS.silver.opacity(0.42))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Button { open(lift) } label: {
                            Text(FT("Open"))
                                .font(.ui(14, .semibold))
                                .foregroundStyle(Color(hex: 0x08090A))
                                .padding(.horizontal, 14)
                                .frame(height: 32)
                                .background(Capsule().fill(Color(hex: 0xF5F6F7)))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 12)
                }
                FoundationsPartProgress(stage: stage, tint: color)
                    .padding(.top, 14)
            }
        }
        .padding(15)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(color.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(color.opacity(0.26), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}

/// How far the part on screen has got; redrawn about ten times a second, on
/// its own so the list isn't.
struct FoundationsPartProgress: View {
    let stage: FoundationsStage
    let tint: Color

    var body: some View {
        FoundationsBar(fraction: stage.partFraction, tint: tint, height: 3)
            .animation(.linear(duration: 0.1), value: stage.frame)
    }
}

/// The lesson's parts as one bar, each as long as it lasts: filled once
/// watched, filling while on screen. A tap jumps to a part.
struct FoundationsSegments: View {
    let stage: FoundationsStage

    var body: some View {
        let lesson = stage.lesson
        GeometryReader { geo in
            let gap: CGFloat = 4
            let width = max(geo.size.width - gap * CGFloat(max(lesson.parts.count - 1, 0)), 0)
            HStack(spacing: gap) {
                ForEach(Array(lesson.parts.enumerated()), id: \.offset) { index, part in
                    let w = width * CGFloat(Double(part.end - part.start + 1) / Double(max(lesson.frames, 1)))
                    let fill = index < stage.partIndex ? 1 : index > stage.partIndex ? 0 : stage.partFraction
                    ZStack(alignment: .leading) {
                        Capsule().fill(DS.silver.opacity(0.13))
                        Capsule().fill(FoundationsTone.color(part.type))
                            .frame(width: max(0, w * CGFloat(fill)))
                    }
                    .frame(width: w, height: 3)
                    .contentShape(Rectangle().inset(by: -12))
                    .onTapGesture { stage.seek(to: Double(part.start)) }
                }
            }
        }
        .frame(height: 3)
        .accessibilityHidden(true)
    }
}

/// The mask of a lesson's rows: clear at both ends. The top stays clear for a
/// few points under the sheet's grabber, so no half line of text touches it.
private struct PartsFade: View {
    /// Whether rows have gone up under the grabber.
    let top: Bool
    /// How long the lower end is: short above the buttons of a finished
    /// lesson, where the list has little room.
    let foot: CGFloat

    private static let head: [Gradient.Stop] = [Gradient.Stop(color: Color.clear, location: 0.35),
                                                Gradient.Stop(color: Color.black, location: 1)]
    private static let tail: [Gradient.Stop] = [Gradient.Stop(color: Color.black, location: 0),
                                                Gradient.Stop(color: Color.clear, location: 0.7)]

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(stops: Self.head, startPoint: .top, endPoint: .bottom)
                .overlay(Rectangle().opacity(top ? 0 : 1))
                .frame(height: 30)
            Rectangle()
            LinearGradient(stops: Self.tail, startPoint: .top, endPoint: .bottom)
                .frame(height: foot)
        }
    }
}
