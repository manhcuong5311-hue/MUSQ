//
//  FoundationsKit.swift
//  GymWorkout
//
//  What the Foundations screens share (2026-12-15): the full-screen cover
//  that holds the course, its navigation, the colours of a part's kind, the
//  lesson pictures and the PREMIUM tag on the tips.
//
//  The course opens over whatever opened it (Today, the library, an
//  exercise's setup) and keeps its own stack: the course page, a lesson, and
//  the real lift's own page when a lesson's "Open" is tapped. It carries its
//  own `Paywall` too, so a paywall asked for in there (a tip, or a mistake on
//  the real lift's page) shows over the course rather than behind it.
//  A tip outside the course opens alone, with no course page under it
//  (`FoundationsTipOpener`, 2026-12-18).
//

import SwiftUI
import UIKit

/// The Foundations table's text for an English string (`Foundations.text`).
func FT(_ english: String) -> String { Foundations.text(english) }

enum FoundationsRoute: Hashable {
    case lesson(String)
    case exercise(Exercise)
}

@Observable
final class FoundationsRouter {
    var path: [FoundationsRoute] = []
    /// The tip being offered to an account without Premium.
    var unlock: Foundations.Lesson?

    /// A lesson, or a locked tip's offer.
    func open(_ lesson: Foundations.Lesson, premium: Bool) {
        if lesson.isTip && !premium {
            unlock = lesson
        } else {
            path.append(.lesson(lesson.id))
        }
    }

    /// Swaps the lesson on screen for the next one.
    func replace(with lesson: Foundations.Lesson) {
        if case .lesson = path.last { path.removeLast() }
        path.append(.lesson(lesson.id))
    }

    func open(exercise: Exercise) { path.append(.exercise(exercise)) }
}

/// The course, full screen; `start` opens straight onto a lesson, with the
/// course page under it.
///
/// `alone` (2026-12-18) opens that lesson with nothing under it, for a tip
/// outside the course (`Foundations.looseTips`) opened from a lift's Setup
/// or its muscle group's row: its close button, and Done at its end (it has
/// no next lesson), close the cover, back onto where it was opened. Alone,
/// the lesson plays as it is; `FoundationsTipOpener` offers a locked tip to
/// a free account before it gets here.
struct FoundationsCover: View {
    var start: String? = nil
    var alone = false

    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @State private var router = FoundationsRouter()
    @State private var paywall = Paywall()

    var body: some View {
        NavigationStack(path: $router.path) {
            root
                .navigationDestination(for: FoundationsRoute.self) { route in
                    switch route {
                    case .lesson(let id):
                        if let lesson = Foundations.lesson(id) {
                            FoundationsLessonView(lesson: lesson)
                                .id(id)
                        }
                    case .exercise(let exercise):
                        Exercise3DView(exercise: exercise)
                    }
                }
        }
        .environment(router)
        .environment(paywall)
        .environment(\.colorScheme, .dark)
        .environment(\.insideFoundations, true)
        .tint(DS.silver)
        .sheet(item: $router.unlock) { tip in
            FoundationsUnlockSheet(tip: tip)
                .environment(router)
        }
        .sheet(item: $paywall.reason) { reason in
            PremiumView(reason: reason, profile: store.profile, plan: paywall.plan)
                .environment(purchases)
        }
        .onAppear {
            if !alone, let start, router.path.isEmpty, let lesson = Foundations.lesson(start) {
                router.open(lesson, premium: purchases.isPremium)
            }
        }
    }

    /// The stack's first page: the course, or the lesson alone.
    @ViewBuilder private var root: some View {
        if alone, let start, let lesson = Foundations.lesson(start) {
            FoundationsLessonView(lesson: lesson)
        } else {
            FoundationsCourseView()
        }
    }
}

/// Opens a tip from outside the course (2026-12-18): set `tip` to one. With
/// Premium or Pro it plays at once, full screen and alone; a free account
/// gets the tip's offer first (`FoundationsUnlockSheet`, then the paywall),
/// as a locked tip on the course does, and a purchase there goes straight on
/// to the tip.
struct FoundationsTipOpener: ViewModifier {
    @Binding var tip: Foundations.Lesson?

    @Environment(Purchases.self) private var purchases
    @State private var router = FoundationsRouter()
    @State private var playing: Foundations.Lesson?

    func body(content: Content) -> some View {
        content
            .onChange(of: tip) { _, asked in
                guard let asked else { return }
                tip = nil
                if purchases.isPremium { playing = asked } else { router.unlock = asked }
            }
            // Bought, the offer puts the tip on `router.path` and closes
            // (`FoundationsUnlockSheet`); there is no stack out here, so the
            // tip plays once the offer has gone.
            .sheet(item: $router.unlock, onDismiss: {
                if case .lesson(let id)? = router.path.last { playing = Foundations.lesson(id) }
                router.path = []
            }) { offer in
                FoundationsUnlockSheet(tip: offer)
                    .environment(router)
            }
            .fullScreenCover(item: $playing) { FoundationsCover(start: $0.id, alone: true) }
    }
}

/// Where a page asks for a tip outside the course (2026-12-18). A page that
/// sets one (`\.foundationsTipAsk`) keeps its `FoundationsTipOpener` on its
/// root, so the offer, its paywall and the lesson stay up when the window
/// changes: turning an 11-inch iPad drops the lift page's Setup section, and
/// a sheet whose modifier leaves the tree closes, mid-purchase too. A tip
/// row or tile with none opens the tip itself.
@Observable final class FoundationsTipAsk {
    var tip: Foundations.Lesson?
}

/// A part's colour: green right, amber wrong, white for the real lift and
/// the parts that only show (the opening, the two directions).
enum FoundationsTone {
    static let right = Color(hex: 0x5FC48C)
    static let wrong = Color(hex: 0xE59B3A)
    static let neutral = Color(hex: 0xF5F6F7)
    static let ground = Color(hex: 0x0B0C0E)
    static let panel = Color(hex: 0x15171A)

    static func color(_ kind: Foundations.Part.Kind) -> Color {
        switch kind {
        case .right: return right
        case .wrong: return wrong
        case .real, .intro, .direction: return neutral
        }
    }

    /// `RIGHT`, `WRONG`, `REAL LIFT`; the opening's and the directions'
    /// parts show their own label instead.
    static func label(_ part: Foundations.Part) -> String {
        switch part.type {
        case .right: return FT("RIGHT")
        case .wrong: return FT("WRONG")
        case .real: return FT("REAL LIFT")
        case .intro, .direction: return FT(part.label).uppercased()
        }
    }

    /// The dark ground the renders were lit for.
    static var background: some View {
        RadialGradient(colors: [Color(white: 0.15), Color(white: 0.045)],
                       center: UnitPoint(x: 0.5, y: 0.25), startRadius: 30, endRadius: 620)
            .ignoresSafeArea()
    }
}

/// A lesson's still, from the course's renders. A locked tip's is blurred,
/// so it gives nothing away (owner, 2026-12-15).
struct FoundationsThumb: View {
    let id: String
    var side: CGFloat = 58
    var radius: CGFloat = 14
    var locked = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(white: 0.13))
            if let image = UIImage(named: "Foundations_thumb_\(id).jpg") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: side, height: side)
                    .blur(radius: locked ? side * 0.11 : 0, opaque: true)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
            if locked {
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.black.opacity(0.42))
                Image(systemName: "lock.fill")
                    .font(.system(size: side * 0.26, weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.9))
            }
        }
        .frame(width: side, height: side)
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// `Tip: <name>`. A locked tip keeps `Tip:` and blurs its name, so a free
/// account can't read which tip it is (owner, 2026-12-15); the unlock sheet
/// still names all of them.
struct FoundationsTipName: View {
    let title: String
    var locked = false

    var body: some View {
        let format = FT("Tip: %@")
        if locked, let hole = format.range(of: "%@") {
            let before = format[..<hole.lowerBound].trimmingCharacters(in: .whitespaces)
            let after = format[hole.upperBound...].trimmingCharacters(in: .whitespaces)
            // The words around the name take the room first and the blurred name
            // takes any cut: in a narrow tile (105 pt on a 375-pt phone) an equal
            // split cut es "Consejo:" to "Consej…".
            HStack(spacing: 4) {
                if !before.isEmpty { Text(verbatim: before).layoutPriority(1) }
                Text(verbatim: FT(title))
                    .blur(radius: 4.5)
                    .accessibilityHidden(true)
                if !after.isEmpty { Text(verbatim: after).layoutPriority(1) }
            }
        } else {
            Text(String(format: format, FT(title)))
        }
    }
}

extension FoundationsMark {
    /// Soft on purpose, so a long list stays calm (owner: "đỏ nhẹ mờ",
    /// "xanh nhẹ mờ"); the app's own waiting red and done green.
    var border: Color {
        switch self {
        case .toLearn: return DS.rhythmWaiting.opacity(0.42)
        case .justLearned: return DS.rhythmDue.opacity(0.5)
        }
    }
}

/// A lock and PREMIUM, as the paywall's own capsule: the tips need Premium
/// or Pro. The tier name stays as it is in every language.
struct FoundationsPremiumTag: View {
    var size: CGFloat = 9.5

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill")
                .font(.system(size: size - 1, weight: .bold))
            Text(verbatim: "PREMIUM")
                .font(.mono(size, .semibold))
                .trackingEm(0.08, size: size)
                .lineLimit(1)
        }
        .foregroundStyle(DS.ink)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(DS.silver))
        .environment(\.colorScheme, .dark)
        .accessibilityLabel("Premium")
    }
}

/// The badge's mark: a spine of stacked vertebrae in a ring that fills with
/// the free lessons watched.
struct FoundationsBadgeMark: View {
    var fraction: Double
    var side: CGFloat = 76

    var body: some View {
        ZStack {
            Circle().fill(Color(white: 0.09))
            Circle().stroke(DS.silver.opacity(0.10), lineWidth: 4)
            Circle()
                .trim(from: 0, to: max(fraction, 0.001))
                .stroke(FoundationsTone.right, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: side * 0.035) {
                ForEach(0..<6, id: \.self) { i in
                    Capsule()
                        .fill(DS.silver.opacity(fraction >= 1 ? 0.95 : 0.75))
                        .frame(width: side * (0.30 - CGFloat(abs(i - 2)) * 0.025), height: side * 0.045)
                }
            }
            .overlay(Rectangle().fill(DS.silver.opacity(0.75)).frame(width: 1.5))
            .padding(.vertical, side * 0.2)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// A thin progress bar.
struct FoundationsBar: View {
    var fraction: Double
    var tint: Color = DS.silver
    var height: CGFloat = 4

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(DS.silver.opacity(0.12))
                Capsule().fill(tint)
                    .frame(width: max(height, geo.size.width * min(max(fraction, 0), 1)))
                    .opacity(fraction > 0 ? 1 : 0)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

extension EnvironmentValues {
    /// True inside the course: an exercise page opened from a lesson does not
    /// offer the course again (`FoundationsBaseMoveLine`).
    @Entry var insideFoundations = false
    /// The page's tip ask, if it keeps one (`FoundationsTipAsk`).
    @Entry var foundationsTipAsk: FoundationsTipAsk? = nil
}
