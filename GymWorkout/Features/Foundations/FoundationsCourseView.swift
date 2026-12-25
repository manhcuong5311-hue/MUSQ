//
//  FoundationsCourseView.swift
//  GymWorkout
//
//  The course page (2026-12-15, the owner's approved design, screens 1–2):
//  a big x-ray still of the Back Squat, the course in one line, how far the
//  member is, one button that carries on, then the path of lessons — ticked
//  when watched, each tip just under its base move, locked with PREMIUM for a
//  free account — and the badge the thirteen free lessons earn. Scrolled, a
//  glass bar keeps the title and the count.
//

import SwiftUI
import UIKit

struct FoundationsCourseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(Purchases.self) private var purchases
    @Environment(FoundationsRouter.self) private var router
    @State private var scrolled = false

    private var progress: FoundationsProgress { .shared }
    private var premium: Bool { purchases.isPremium }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                hero
                intro
                    .padding(.horizontal, 24)
                path
                    .padding(.horizontal, 20)
                    .padding(.top, 34)
                badge
                    .padding(.horizontal, 20)
                    .padding(.top, 30)
                    .padding(.bottom, 40)
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 300 } action: { _, now in
            withAnimation(.easeOut(duration: 0.2)) { scrolled = now }
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) { topBar }
        .background(FoundationsTone.background)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
    }

    // MARK: Top

    private var hero: some View {
        ZStack(alignment: .bottom) {
            RadialGradient(colors: [Color(white: 0.20), .clear], center: UnitPoint(x: 0.5, y: 0.55), startRadius: 10, endRadius: 260)
            if let image = UIImage(named: "Foundations_hero.png") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(.top, 54)
            }
        }
        .frame(height: layout.isRegular ? 460 : 400)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            CircleIconButton(diameter: 38, background: scrolled ? DS.silver.opacity(0.08) : Color.black.opacity(0.35),
                             border: DS.silver.opacity(0.12), action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.silver)
            }
            .accessibilityLabel("Back")
            Spacer(minLength: 0)
            if scrolled {
                Text(verbatim: "\(progress.freeDone)/\(progress.freeTotal)")
                    .font(.mono(11, .semibold))
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().strokeBorder(DS.silver.opacity(0.18), lineWidth: 1))
            }
        }
        .overlay {
            if scrolled {
                Text(FT("Foundations"))
                    .font(.ui(17, .semibold))
                    .foregroundStyle(DS.silver)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .background {
            if scrolled {
                Rectangle().fill(.ultraThinMaterial)
                    .overlay(alignment: .bottom) { Rectangle().fill(DS.silver.opacity(0.08)).frame(height: 1) }
                    .ignoresSafeArea(edges: .top)
            }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 0) {
            let total = Foundations.freeLessons.reduce(0) { $0 + $1.seconds }
            Text(String.localizedStringWithFormat(FT("FREE · %d LESSONS · %d MIN"), progress.freeTotal, Foundations.minutes(total)))
                .font(.mono(10.5, .semibold))
                .trackingEm(0.16, size: 10.5)
                .foregroundStyle(DS.silver.opacity(0.5))
            Text(FT("Foundations"))
                .font(.system(size: 46, weight: .bold, design: .serif))
                .tracking(-0.8)
                .foregroundStyle(DS.silver)
                .padding(.top, 8)
            Text(String.localizedStringWithFormat(FT("Ten moves behind %d exercises."), Foundations.coveredCount))
                .font(.ui(16))
                .foregroundStyle(DS.silver.opacity(0.72))
                .padding(.top, 6)

            HStack(alignment: .firstTextBaseline) {
                Text(String.localizedStringWithFormat(FT("%d/%d lessons"), progress.freeDone, progress.freeTotal))
                    .font(.ui(14, .semibold))
                    .foregroundStyle(DS.silver)
                Spacer()
                Text(progress.badgeEarned ? FT("All done")
                     : String.localizedStringWithFormat(FT("About %d min left"), Foundations.minutes(progress.secondsLeft)))
                    .font(.ui(14))
                    .foregroundStyle(DS.silver.opacity(0.5))
            }
            .padding(.top, 22)
            FoundationsBar(fraction: Double(progress.freeDone) / Double(max(progress.freeTotal, 1)))
                .padding(.top, 9)

            continueButton
                .padding(.top, 20)
        }
    }

    /// One button that carries on: the first free lesson not watched yet,
    /// or the opening again once all are.
    private var continueButton: some View {
        let next = progress.next ?? Foundations.freeLessons.first
        let verb = progress.badgeEarned ? FT("Watch again") : progress.started ? FT("Continue") : FT("Start")
        return Button {
            if let next { router.open(next, premium: premium) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "play.fill").font(.system(size: 13, weight: .bold))
                Text(verb).font(.ui(17, .semibold))
                if let next {
                    Text(verbatim: "· \(FT(next.title))")
                        .font(.ui(17))
                        .foregroundStyle(Color.black.opacity(0.5))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(Color(hex: 0x08090A))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Capsule().fill(Color(hex: 0xF5F6F7)))
            .shadow(color: .white.opacity(0.08), radius: 18, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: Path

    private var path: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(Foundations.course.sections.enumerated()), id: \.offset) { index, section in
                Text(FT(section.title))
                    .font(.mono(10.5, .semibold))
                    .trackingEm(0.16, size: 10.5)
                    .foregroundStyle(DS.silver.opacity(0.45))
                    .padding(.leading, 4)
                    .padding(.top, index == 0 ? 0 : 26)
                    .padding(.bottom, 8)
                ForEach(section.lessons, id: \.self) { id in
                    if let lesson = Foundations.lesson(id) {
                        if lesson.isTip { tipRow(lesson) } else { lessonRow(lesson) }
                    }
                }
            }
        }
    }

    private func meta(_ lesson: Foundations.Lesson) -> String {
        String.localizedStringWithFormat(FT("%d PARTS · %@"), lesson.parts.count, Foundations.clock(lesson.seconds))
    }

    private func lessonRow(_ lesson: Foundations.Lesson) -> some View {
        let done = progress.isDone(lesson)
        return Button { router.open(lesson, premium: premium) } label: {
            HStack(spacing: 14) {
                FoundationsThumb(id: lesson.id, side: 60)
                VStack(alignment: .leading, spacing: 5) {
                    Text(FT(lesson.title))
                        .font(.ui(16.5, .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(DS.silver)
                        .lineLimit(1)
                    Text(meta(lesson))
                        .font(.mono(10, .medium))
                        .trackingEm(0.12, size: 10)
                        .foregroundStyle(DS.silver.opacity(0.42))
                }
                Spacer(minLength: 8)
                if done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 21))
                        .foregroundStyle(Color.black, FoundationsTone.right)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.3))
                }
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? Text(verbatim: "✓") : Text(verbatim: ""))
    }

    /// A tip, just under its base move, joined to it by a line.
    private func tipRow(_ tip: Foundations.Lesson) -> some View {
        let locked = !premium
        let done = progress.isDone(tip)
        return HStack(alignment: .top, spacing: 0) {
            // From under the base move's picture, round into the tip.
            Path { p in
                p.move(to: CGPoint(x: 1, y: 0))
                p.addLine(to: CGPoint(x: 1, y: 26))
                p.addQuadCurve(to: CGPoint(x: 13, y: 38), control: CGPoint(x: 1, y: 38))
            }
            .stroke(DS.silver.opacity(0.16), lineWidth: 1.5)
            .frame(width: 16, height: 40)
            .padding(.leading, 33)

            Button { router.open(tip, premium: premium) } label: {
                HStack(spacing: 12) {
                    FoundationsThumb(id: tip.id, side: 46, radius: 12, locked: locked)
                    VStack(alignment: .leading, spacing: 6) {
                        FoundationsTipName(title: tip.title, locked: locked)
                            .font(.ui(15, .semibold))
                            .foregroundStyle(DS.silver)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        HStack(spacing: 7) {
                            if locked { FoundationsPremiumTag(size: 8.5) }
                            Text(meta(tip))
                                .font(.mono(9.5, .medium))
                                .trackingEm(0.12, size: 9.5)
                                .foregroundStyle(DS.silver.opacity(0.42))
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 4)
                    if done && !locked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(Color.black, FoundationsTone.right)
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(DS.silver.opacity(0.3))
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.silver.opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 14)
            .padding(.bottom, 6)
        }
    }

    // MARK: Badge

    private var badge: some View {
        let fraction = Double(progress.freeDone) / Double(max(progress.freeTotal, 1))
        let earned = progress.badgeEarned
        return HStack(alignment: .center, spacing: 18) {
            FoundationsBadgeMark(fraction: fraction)
            VStack(alignment: .leading, spacing: 0) {
                Text(earned ? "\(FT("BADGE")) · \(FT("EARNED"))" : FT("BADGE"))
                    .font(.mono(9.5, .semibold))
                    .trackingEm(0.16, size: 9.5)
                    .foregroundStyle(earned ? FoundationsTone.right : DS.silver.opacity(0.45))
                Text(FT("Solid Foundations"))
                    .font(.system(size: 25, weight: .bold, design: .serif))
                    .foregroundStyle(DS.silver)
                    .padding(.top, 5)
                Text(earned ? FT("You know the ten base moves.")
                     : String.localizedStringWithFormat(FT("Finish the %d free lessons to earn it. Tips don't count."), progress.freeTotal))
                    .font(.ui(13.5))
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 5)
                if !earned {
                    HStack(spacing: 10) {
                        FoundationsBar(fraction: fraction, tint: FoundationsTone.right, height: 3)
                        Text(verbatim: "\(progress.freeDone)/\(progress.freeTotal)")
                            .font(.mono(10, .semibold))
                            .foregroundStyle(DS.silver.opacity(0.5))
                    }
                    .padding(.top, 12)
                }
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(DS.silver.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(DS.silver.opacity(0.09), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
