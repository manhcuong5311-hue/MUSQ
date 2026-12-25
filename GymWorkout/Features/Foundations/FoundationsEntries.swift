//
//  FoundationsEntries.swift
//  GymWorkout
//
//  Where the Foundations course is found (2026-12-15): a card at the top of
//  the library (with one muscle group picked, that group's base moves as
//  tiles instead), and a line in an exercise's setup
//  that goes to the base move it is built on (Back Squat → Squat). A tip
//  outside the course (2026-12-18) has a line in the Setup of each lift it
//  lists and a tile in its muscle group's row. Today offers the course at
//  the foot of its page until the free lessons are watched (`TodayHome`).
//

import SwiftUI

/// The library: the course above the exercises.
struct FoundationsLibraryCard: View {
    @Environment(\.colorScheme) private var scheme
    @State private var opens = false

    private var progress: FoundationsProgress { .shared }

    var body: some View {
        Button { opens = true } label: {
            HStack(spacing: 13) {
                FoundationsThumb(id: "squat", side: 60, radius: 14)
                VStack(alignment: .leading, spacing: 4) {
                    Text(FT("Foundations"))
                        .font(.ui(16, .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(DS.silver)
                    Text(String.localizedStringWithFormat(FT("Ten moves behind %d exercises."), Foundations.coveredCount))
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        Text(String.localizedStringWithFormat(FT("%d/%d lessons"), progress.freeDone, progress.freeTotal).uppercased())
                            .font(.mono(9.5, .semibold))
                            .trackingEm(0.1, size: 9.5)
                            .foregroundStyle(progress.badgeEarned ? FoundationsTone.right : DS.silver.opacity(0.45))
                        if progress.started && !progress.badgeEarned {
                            FoundationsBar(fraction: Double(progress.freeDone) / Double(max(progress.freeTotal, 1)),
                                           tint: FoundationsTone.right, height: 3)
                                .frame(maxWidth: 70)
                        }
                    }
                    .padding(.top, 2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.3))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.05), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fullScreenCover(isPresented: $opens) { FoundationsCover() }
    }
}

/// An exercise's setup: the base move it is built on, one tap from its
/// lesson. Nothing for an exercise no lesson lists.
struct FoundationsBaseMoveLine: View {
    let exercise: String

    @Environment(\.insideFoundations) private var insideFoundations
    @State private var opens = false

    var body: some View {
        if !insideFoundations, let lesson = Foundations.lesson(forExercise: exercise) {
            Button { opens = true } label: {
                HStack(spacing: 12) {
                    FoundationsThumb(id: lesson.id, side: 40, radius: 10)
                    VStack(alignment: .leading, spacing: 2) {
                        // A second line rather than a cut name: "Movimiento base ·
                        // Empuje horizontal" needs 254 pt, the iPad's column has 214.
                        Text(String(format: FT("Base move · %@"), FT(lesson.title)))
                            .font(.ui(14.5, .semibold))
                            .foregroundStyle(DS.silver)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(String.localizedStringWithFormat(FT("Learn it in %d seconds"), Int(lesson.seconds.rounded())))
                            .font(.ui(12.5))
                            .foregroundStyle(DS.silver.opacity(0.55))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(DS.silver.opacity(0.85))
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DS.silver.opacity(0.06)))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $opens) { FoundationsCover(start: lesson.id) }
        }
    }
}

/// An exercise's Setup, everything the course has for it (2026-12-18): the
/// base move it is built on, then each tip outside the course that lists it
/// ("Don't shrug" on the dumbbell raises and presses). An exercise no such
/// tip lists gets the base move's line alone, the very view it had before.
struct FoundationsSetupLead: View {
    let exercise: String
    /// The stance's own coaching name, when it has one (`ExerciseStance.coaching`).
    var stance: String? = nil

    @Environment(\.insideFoundations) private var insideFoundations

    /// Something to show: the phone's Setup drawer gets no lead without it.
    static func shows(_ exercise: String, stance: String? = nil) -> Bool {
        Foundations.lesson(forExercise: exercise) != nil
            || !Foundations.tips(forExercise: exercise, stance: stance).isEmpty
    }

    var body: some View {
        let tips = insideFoundations ? [] : Foundations.tips(forExercise: exercise, stance: stance)
        if tips.isEmpty {
            FoundationsBaseMoveLine(exercise: exercise)
        } else {
            VStack(spacing: 10) {
                FoundationsBaseMoveLine(exercise: exercise)
                ForEach(tips) { FoundationsTipLine(tip: $0) }
            }
        }
    }
}

/// A tip outside the course in an exercise's Setup (2026-12-18), drawn like
/// the base move's line. With Premium or Pro: its picture, `Tip: <name>`,
/// its one-line promise and play, which plays it alone, full screen. A free
/// account sees it locked, as a tip on the course is: the picture blurred,
/// the tip's question, PREMIUM and its name hidden; a tap brings the offer.
struct FoundationsTipLine: View {
    let tip: Foundations.Lesson

    @Environment(\.insideFoundations) private var insideFoundations
    @Environment(\.colorScheme) private var scheme
    @Environment(\.foundationsTipAsk) private var pageAsk
    @Environment(Purchases.self) private var purchases
    @State private var asked: Foundations.Lesson?
    /// The width the row's words get, and the locked question's on one line
    /// at its smallest: the question takes a second line only below that.
    @State private var wordsWidth: CGFloat = .infinity
    @State private var questionWidth: CGFloat = 0

    /// The smallest the row's words get on one line: below it the locked
    /// question takes a second line at full size, and the other lines
    /// truncate.
    private static let smallest: CGFloat = 0.85

    var body: some View {
        if !insideFoundations {
            let locked = !purchases.isPremium
            // The page's opener when it has one: on iPad this row leaves the
            // tree when the window turns (`FoundationsTipAsk`).
            Button { if let pageAsk { pageAsk.tip = tip } else { asked = tip } } label: {
                HStack(spacing: 12) {
                    FoundationsThumb(id: tip.id, side: 40, radius: 10, locked: locked)
                        // The lock is drawn for the course's dark screens;
                        // on a light page it stays light over the dimmed still.
                        .environment(\.colorScheme, locked ? .dark : scheme)
                    VStack(alignment: .leading, spacing: 2) {
                        if locked {
                            // One line, shrunk as far as 0.85 like the rest of
                            // the row; a second line, at full size, only when
                            // even that is too wide, as in a 320-pt window
                            // (Display Zoom, Slide Over): the row has 210 pt
                            // there and the Spanish question needs 249 at
                            // 0.85. The half point covers the measured
                            // width's rounding to the pixel grid.
                            let question = FT(tip.hook ?? tip.title)
                            let twoLines = wordsWidth < questionWidth + 0.5
                            Text(question)
                                .font(.ui(14.5, .semibold))
                                .foregroundStyle(DS.silver)
                                .lineLimit(twoLines ? 2 : 1)
                                .fixedSize(horizontal: false, vertical: twoLines)
                                .background(alignment: .leading) {
                                    Text(question)
                                        .font(.ui(14.5 * Self.smallest, .semibold))
                                        .fixedSize()
                                        .hidden()
                                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { questionWidth = $0 }
                                }
                            // PREMIUM under the question rather than at the
                            // row's end, as on the course's tip rows: the
                            // question gets the width (Spanish 287 pt at 14.5).
                            HStack(spacing: 7) {
                                FoundationsPremiumTag(size: 8.5)
                                FoundationsTipName(title: tip.title, locked: true)
                                    .font(.ui(12.5))
                                    .foregroundStyle(DS.silver.opacity(0.55))
                            }
                        } else {
                            FoundationsTipName(title: tip.title)
                                .font(.ui(14.5, .semibold))
                                .foregroundStyle(DS.silver)
                            if let tagline = tip.tagline {
                                Text(FT(tagline))
                                    .font(.ui(12.5))
                                    .foregroundStyle(DS.silver.opacity(0.55))
                            }
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(Self.smallest)
                    // Their full height: offered just its ideal height, the
                    // stack split it between its lines and shrank the PREMIUM
                    // tag's text to about 0.9 at some widths (Spanish on a
                    // 390-pt phone).
                    .fixedSize(horizontal: false, vertical: true)
                    // The words take the row's width themselves rather than
                    // leave it to a Spacer, which costs the HStack's 12 pt:
                    // with it the Spanish question keeps one line from the
                    // iPad inspector's 360-pt floor up.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wordsWidth = $0 }
                    if !locked {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(DS.silver.opacity(0.85))
                    }
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DS.silver.opacity(0.06)))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(locked: locked))
            .modifier(FoundationsTipOpener(tip: $asked))
        }
    }

    /// The locked name is blurred, so VoiceOver hears the question instead.
    private func spoken(locked: Bool) -> String {
        locked ? L10n.labelList([FT(tip.hook ?? tip.title), "Premium"])
            : L10n.labelList([String(format: FT("Tip: %@"), FT(tip.title)), tip.tagline.map(FT) ?? ""])
    }
}

/// The library on one muscle group (2026-12-15): the base moves its
/// exercises are built on (`Foundations.lessons(for:)`), as picture tiles
/// three across (owner's pick B), each one tap from its lesson; nothing for
/// a group without one (Arms). The x-ray set-ups the group's lifts open
/// follow as tiles of their own (`XRayDemos.skills(for:)`, 2026-12-16),
/// then the tips outside the course with lifts in the group (Shoulders:
/// "Don't shrug", 2026-12-18), locked for a free account.
struct FoundationsGroupCard: View {
    let group: MuscleGroupName

    @Environment(Purchases.self) private var purchases
    @Environment(\.foundationsTipAsk) private var pageAsk
    @State private var opening: Opening?
    @State private var xray: XRaySkill?
    /// A tip outside the course, asked for (`FoundationsTipOpener`) when
    /// the page keeps no opener of its own (`FoundationsTipAsk`).
    @State private var tip: Foundations.Lesson?

    private struct Opening: Identifiable {
        let start: String?
        var id: String { start ?? "" }
    }

    private var progress: FoundationsProgress { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3),
                      alignment: .leading, spacing: 10) {
                ForEach(Foundations.lessons(for: group)) { lesson in
                    Button { opening = Opening(start: lesson.id) } label: { tile(lesson) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(spoken(lesson))
                }
                ForEach(XRayDemos.skills(for: group)) { skill in
                    Button { xray = skill } label: { tile(skill) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(format: FT("X-ray · %@"), FT(skill.name)))
                }
                ForEach(Foundations.tips(for: group)) { lesson in
                    Button { if let pageAsk { pageAsk.tip = lesson } else { tip = lesson } } label: { tile(tip: lesson) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(spoken(tip: lesson))
                }
            }
        }
        .fullScreenCover(item: $opening) { FoundationsCover(start: $0.start) }
        .fullScreenCover(item: $xray) { XRayDemoView(demo: $0.demo, exerciseName: $0.exerciseName) }
        .modifier(FoundationsTipOpener(tip: $tip))
    }

    /// `FOUNDATIONS FOR LEGS`, and the whole course on the right.
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(String(format: FT("Foundations for %@"), group.title).uppercased())
                .font(.mono(9.5, .semibold))
                .trackingEm(0.12, size: 9.5)
                .foregroundStyle(DS.silver.opacity(0.5))
                .lineLimit(1)
            Spacer(minLength: 8)
            Button { opening = Opening(start: nil) } label: {
                HStack(spacing: 3) {
                    Text(FT("Whole course"))
                    Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold))
                }
                .font(.ui(12.5, .semibold))
                .foregroundStyle(DS.silver.opacity(0.6))
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 2)
    }

    /// The lesson's x-ray, its length on it, a tick once watched; its name
    /// and how many of the group's exercises it is behind under it.
    private func tile(_ lesson: Foundations.Lesson) -> some View {
        tile(image: "Foundations_thumb_\(lesson.id).jpg", seconds: lesson.seconds, done: progress.isDone(lesson),
             isXRay: false, title: FT(lesson.title), count: Foundations.liftCount(lesson, in: group))
    }

    /// An x-ray set-up: the same tile, with the x-ray cube by its length.
    private func tile(_ skill: XRaySkill) -> some View {
        tile(image: skill.thumbnail, seconds: skill.demo.duration / Double(skill.demo.speed), done: false,
             isXRay: true, title: FT(skill.name), count: skill.liftCount)
    }

    /// A tip outside the course: the lesson's tile; for a free account
    /// locked, as tips are on the course: the picture blurred, PREMIUM in
    /// its corner, and `Tip:` with the name hidden.
    private func tile(tip: Foundations.Lesson) -> some View {
        let locked = !purchases.isPremium
        return tile(image: "Foundations_thumb_\(tip.id).jpg", seconds: tip.seconds, done: progress.isDone(tip),
                    isXRay: false, title: locked ? tip.title : FT(tip.title),
                    count: Foundations.tipLiftCount(tip, in: group), locked: locked)
    }

    /// `locked` (a tip a free account can't open yet) takes the English
    /// `title`, which `FoundationsTipName` translates and hides.
    private func tile(image: String, seconds: Double, done: Bool, isXRay: Bool, title: String, count: Int,
                      locked: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Color(white: 0.13)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let image = UIImage(named: image) {
                        if locked {
                            // Blurred and dimmed as `FoundationsThumb` locks
                            // a tip (radius 0.11 of the side), so the still
                            // gives nothing away on the iPad's wider tiles too.
                            GeometryReader { geo in
                                Image(uiImage: image).resizable().scaledToFill()
                                    .frame(width: geo.size.width, height: geo.size.height)
                                    .blur(radius: geo.size.width * 0.11, opaque: true)
                            }
                            Color.black.opacity(0.42)
                        } else {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if locked {
                        FoundationsPremiumTag(size: 8.5)
                            .padding(7)
                    } else if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(.white, FoundationsTone.right)
                            .padding(7)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: 4) {
                        if isXRay {
                            Image(systemName: "cube.transparent").font(.system(size: 9, weight: .semibold))
                        }
                        Text(String.localizedStringWithFormat(FT("%d sec"), Int(seconds.rounded())))
                    }
                    .font(.mono(9.5, .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.black.opacity(0.45)))
                    .padding(7)
                }
            VStack(alignment: .leading, spacing: 1) {
                Group {
                    if locked { FoundationsTipName(title: title, locked: true) } else { Text(title) }
                }
                .font(.ui(14, .semibold))
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Text(String.localizedStringWithFormat(FT("%d exercises"), count))
                    .font(.ui(12))
                    .foregroundStyle(DS.silver.opacity(0.55))
                    .lineLimit(1)
            }
            .padding(.horizontal, 2)
        }
        .contentShape(Rectangle())
    }

    private func spoken(_ lesson: Foundations.Lesson) -> String {
        let base = String(format: FT("Base move · %@"), FT(lesson.title))
        return progress.isDone(lesson) ? L10n.labelList([base, FT("All done")]) : base
    }

    /// A locked tip's name is blurred, so VoiceOver hears its question.
    private func spoken(tip: Foundations.Lesson) -> String {
        guard purchases.isPremium else { return L10n.labelList([FT(tip.hook ?? tip.title), "Premium"]) }
        let name = String(format: FT("Tip: %@"), FT(tip.title))
        return progress.isDone(tip) ? L10n.labelList([name, FT("All done")]) : name
    }
}
