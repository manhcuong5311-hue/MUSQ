//
//  FoundationsEntries.swift
//  GymWorkout
//
//  Where the Foundations course is found (2026-12-15): a card on Today
//  until the thirteen free lessons are watched (or the card is closed), a
//  card at the top of the library (with one muscle group picked, that
//  group's base moves as tiles instead), and a line in an exercise's setup
//  that goes to the base move it is built on (Back Squat → Squat).
//

import SwiftUI

/// Today: the course offered, with how far the member is. Closing it hides
/// it for good; it also goes once the badge is earned.
struct FoundationsTodayCard: View {
    @AppStorage("today.foundations.hidden") private var hidden = false
    @Environment(\.colorScheme) private var scheme
    @State private var opens = false

    private var progress: FoundationsProgress { .shared }

    var body: some View {
        if !hidden && !progress.badgeEarned && !Foundations.lessons.isEmpty {
            card
                .padding(.top, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
                .fullScreenCover(isPresented: $opens) { FoundationsCover() }
        }
    }

    private var card: some View {
        let next = progress.next ?? Foundations.freeLessons.first
        return HStack(spacing: 12) {
            Button { opens = true } label: {
                HStack(spacing: 12) {
                    FoundationsThumb(id: next?.id ?? "squat", side: 52, radius: 13)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(FT("FOUNDATIONS · FREE"))
                            .font(.mono(9, .semibold))
                            .trackingEm(0.14, size: 9)
                            .foregroundStyle(DS.silver.opacity(0.45))
                        Text(FT("Learn the ten base moves"))
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        HStack(spacing: 8) {
                            Text(String(format: FT("%d min · %d/%d lessons"), Foundations.minutes(progress.secondsLeft),
                                        progress.freeDone, progress.freeTotal))
                                .font(.ui(12.5, .medium))
                                .foregroundStyle(DS.silver.opacity(0.6))
                                .lineLimit(1)
                            if progress.started {
                                FoundationsBar(fraction: Double(progress.freeDone) / Double(max(progress.freeTotal, 1)),
                                               tint: FoundationsTone.right, height: 3)
                                    .frame(maxWidth: 70)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeOut(duration: 0.2)) { hidden = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(FT("Hide"))
        }
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(DS.silver.opacity(scheme == .dark ? 0.08 : 0.04), lineWidth: 1))
    }
}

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
                    Text(String(format: FT("Ten moves behind %d exercises."), Foundations.coveredCount))
                        .font(.ui(12.5))
                        .foregroundStyle(DS.silver.opacity(0.6))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        Text(String(format: FT("%d/%d lessons"), progress.freeDone, progress.freeTotal).uppercased())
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
                        Text(String(format: FT("Base move · %@"), FT(lesson.title)))
                            .font(.ui(14.5, .semibold))
                            .foregroundStyle(DS.silver)
                            .lineLimit(1)
                        Text(String(format: FT("Learn it in %d seconds"), Int(lesson.seconds.rounded())))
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

/// The library on one muscle group (2026-12-15): the base moves its
/// exercises are built on (`Foundations.lessons(for:)`), as picture tiles
/// three across (owner's pick B), each one tap from its lesson; nothing for
/// a group without one (Arms).
struct FoundationsGroupCard: View {
    let group: MuscleGroupName

    @State private var opening: Opening?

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
            }
        }
        .fullScreenCover(item: $opening) { FoundationsCover(start: $0.start) }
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
        VStack(alignment: .leading, spacing: 7) {
            Color(white: 0.13)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let image = UIImage(named: "Foundations_thumb_\(lesson.id).jpg") {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if progress.isDone(lesson) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(.white, FoundationsTone.right)
                            .padding(7)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    Text(String(format: FT("%d sec"), Int(lesson.seconds.rounded())))
                        .font(.mono(9.5, .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.black.opacity(0.45)))
                        .padding(7)
                }
            VStack(alignment: .leading, spacing: 1) {
                Text(FT(lesson.title))
                    .font(.ui(14, .semibold))
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(String(format: FT("%d exercises"), Foundations.liftCount(lesson, in: group)))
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
        return progress.isDone(lesson) ? base + ", " + FT("All done") : base
    }
}
