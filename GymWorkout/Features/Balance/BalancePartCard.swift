//
//  BalancePartCard.swift
//  GymWorkout
//
//  Eat, Sleep or Train on "How your score works" (2026-12-24): its score in
//  one row that opens on what it's made of. Each thing it scores has its
//  points out of the most it can give (`BalancePoints`) and a bar, green
//  from nine tenths of them; under them, in small print, what else
//  there is to know. A part without a score says why, with its way in.
//

import SwiftUI

struct BalancePartCard: View {
    let part: PillarScore
    let paused: Bool
    let isOpen: Bool
    /// What the action card says, not said again in here.
    let saidAbove: String?
    /// Its check-in, while it has no score.
    let offer: BalanceAction?
    /// VoiceOver goes to the row a ring opened.
    let focus: AccessibilityFocusState<BalancePillar?>.Binding
    let toggle: () -> Void
    let perform: (BalanceAction) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: toggle) { row }
                .buttonStyle(ProgressPress())
                .dsHover(.highlight, radius: 22)
                .accessibilityLabel(part.score.map { String(localized: "\(part.pillar.title), \($0) of 100", comment: "Balance, VoiceOver: a pillar's score") }
                                    ?? L10n.labelList([part.pillar.title, caption]))
                .accessibilityValue(isOpen ? String(localized: "Expanded") : String(localized: "Collapsed"))
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused(focus, equals: part.pillar)
            if isOpen {
                content
                    .padding(.horizontal, inset)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // What opens stays inside the card while its bottom edge moves.
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .progressCard()
    }

    private var inset: CGFloat { layout.value(16, 20) }
    private var caption: String { BalanceKit.caption(part, paused: paused) }

    // MARK: The row

    private var row: some View {
        HStack(spacing: layout.value(11, 14)) {
            StyledSymbol(name: part.pillar.symbol, size: layout.value(19, 22) * min(typeSize.goalScale, 1.3))
                .foregroundStyle(DS.silver)
                .opacity(part.isScored ? 1 : 0.3)
            if let score = part.score {
                name.frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: score.formatted())
                    .goalFont(layout.value(20, 23), .bold, digits: true)
                    .trackingEm(-0.03, size: 20)
                    .foregroundStyle(DS.silver)
                    .fixedSize()
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        name
                        Spacer(minLength: 0)
                        why.lineLimit(1)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        why
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Image(systemName: "chevron.down")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ProgressTone.faint)
                .rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .padding(.horizontal, inset)
        .padding(.vertical, 10)
        .frame(minHeight: layout.value(58, 64))
        .contentShape(Rectangle())
    }

    private var name: some View {
        Text(verbatim: part.pillar.title)
            .goalFont(layout.value(16, 18), .semibold)
            .trackingEm(-0.012, size: 16)
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }

    private var why: some View {
        Text(verbatim: caption)
            .goalFont(layout.value(14, 15.5))
            .foregroundStyle(ProgressTone.text2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: What it's made of

    private var content: some View {
        let points = points
        let notes = notes
        let reason = reason
        return VStack(alignment: .leading, spacing: 0) {
            ProgressRule(inset: 0)
            ForEach(Array(points.enumerated()), id: \.offset) { index, item in
                if index > 0 { ProgressRule(inset: 0) }
                IngredientRow(points: item)
            }
            if let reason {
                Text(verbatim: reason)
                    .goalFont(layout.value(14.5, 16))
                    .cssLineHeight(14.5, 1.35)
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 14)
            }
            if !notes.isEmpty {
                if !points.isEmpty || reason != nil { ProgressRule(inset: 0) }
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(notes.enumerated()), id: \.offset) { _, note in NoteLine(note: note) }
                }
                .padding(.top, 13)
                .padding(.bottom, 16)
            }
            if let offer {
                ProgressRule(inset: 0)
                BalanceActionRow(action: offer, perform: perform)
                    .padding(.vertical, 12)
            }
        }
    }

    /// What it scores, protein first wherever its points are kept.
    private var points: [BalancePoints] {
        let all = part.parts.compactMap(\.points)
        return all.filter(\.ingredient.isProtein) + all.filter { !$0.ingredient.isProtein }
    }

    /// The rest of what the part says. Of a scored ingredient, only what its
    /// row leaves out: the target, what a number means, from where it counts
    /// as enough.
    private var notes: [PartNote] {
        // The muscle furthest behind names the sets that are enough.
        let hasNudge = part.parts.contains { $0.nudge != nil }
        return part.parts.flatMap { item -> [PartNote] in
            if let nudge = item.nudge { return [PartNote(label: item.label, text: nudge == saidAbove ? item.value : nudge)] }
            // Protein answered in check-ins, without a plan, has its points
            // on "Source", which still has its own words to say.
            guard let ingredient = item.points?.ingredient, item.detail != nil || !ingredient.isProtein else {
                return [PartNote(label: item.label, text: item.value, detail: item.detail)]
            }
            return [item.detail, hasNudge ? nil : ingredient.enough].compactMap { $0 }
                .map { PartNote(label: ingredient.title, text: $0) }
        }
    }

    /// Why there's no score yet.
    private var reason: String? {
        if BalanceKit.isPausedTrain(part, paused: paused) { return nil }
        switch part.status {
        case .scored:
            return nil
        case .off:
            // Eat still on in Settings but with nothing it may score: its
            // Note part says why; this says how to get it back.
            if part.pillar == .eat && BalanceSettings.shared.scoresEat {
                return String(localized: "Show calorie numbers again in Settings › Balance to score eating.",
                              comment: "Balance sheet, Eat card. Settings › Balance names MUSQ's own screens")
            }
            return String(localized: "You turned this off in Settings › Balance, so it doesn't count.",
                          comment: "Balance sheet: a pillar turned off. Settings › Balance names MUSQ's own screens")
        case .needsMore(let have, let need):
            switch part.pillar {
            case .sleep:
                return String(localized: "Scores from \(need) nights in the 7 days; \(have) so far.",
                              comment: "Balance sheet: Sleep needs more nights")
            default:
                return String(localized: "Scores from \(need) days in the 7; \(have) so far.",
                              comment: "Balance sheet: Eat needs more days")
            }
        case .notTracked:
            switch part.pillar {
            case .eat:
                return String(localized: "Nothing to score yet: no meals logged and no evening check-ins in these 7 days.")
            case .sleep:
                return String(localized: "No sleep in these 7 days: Apple Health had none, and there are no estimates.")
            case .train:
                return nil
            }
        }
    }
}

// MARK: - Rows

/// "Enough protein  6 of 6 days  45/45" over its bar.
private struct IngredientRow: View {
    let points: BalancePoints

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    title.lineLimit(1)
                    went.lineLimit(1)
                    Spacer(minLength: 0)
                    figure
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        title
                        went
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    figure
                }
            }
            GoalBar(share: points.share, tone: GoalTone(share: points.share, reached: isEnough), height: layout.value(6, 8))
        }
        .padding(.top, 12)
        .padding(.bottom, 13)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(VoiceOverText.pauses([
            points.ingredient.title, points.ingredient.went,
            String(localized: "\(points.earned) of \(points.most) points",
                   comment: "Balance sheet, VoiceOver: what one of the things a score is made of gave, then the most it can give: 7 of 15 points")
        ]))
    }

    /// From nine tenths of its points, as Today counts a goal as reached
    /// ("Enough water, 0 of 7 days" is never green). The rings above keep
    /// the line Progress colours a whole score by.
    private var isEnough: Bool { points.share >= 0.9 }

    private var title: some View {
        Text(verbatim: points.ingredient.title)
            .goalFont(layout.value(15, 16.5), .medium)
            .trackingEm(-0.01, size: 15)
            .foregroundStyle(DS.silver)
    }

    private var went: some View {
        Text(verbatim: points.ingredient.went)
            .goalFont(layout.value(13, 14.5), digits: true)
            .foregroundStyle(ProgressTone.text2)
    }

    private var figure: some View {
        (Text(verbatim: points.earned.formatted()).foregroundStyle(DS.silver)
            + Text(verbatim: "/\(points.most.formatted())").foregroundStyle(ProgressTone.text3))
            .goalFont(layout.value(15, 16.5), .semibold, digits: true)
            .fixedSize()
    }
}

private struct PartNote {
    let label: String
    let text: String
    var detail: String?
}

/// "Average    7 h 12 a night": the words at the end of the line, or under
/// their name where they're a sentence.
private struct NoteLine: View {
    let note: PartNote

    @Environment(\.dsLayout) private var layout

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    label.lineLimit(1)
                    Spacer(minLength: 0)
                    text.lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    label
                    text
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if let detail = note.detail {
                Text(verbatim: detail)
                    .goalFont(layout.value(13, 14.5))
                    .foregroundStyle(ProgressTone.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var label: some View {
        Text(verbatim: note.label)
            .goalFont(layout.value(13, 14.5))
            .foregroundStyle(ProgressTone.text2)
    }

    private var text: some View {
        Text(verbatim: note.text)
            .goalFont(layout.value(13, 14.5), digits: true)
            .foregroundStyle(DS.silver.opacity(0.85))
    }
}

// MARK: - Words

private extension BalanceIngredient {
    var isProtein: Bool {
        if case .protein = self { return true }
        return false
    }

    var title: String {
        switch self {
        case .protein:
            return String(localized: "Enough protein", comment: "Balance sheet, what Eat's score is made of: protein at the day's target. Two or three short words; the days it was reached stand beside it: Enough protein, 5 of 6 days")
        case .plan:
            return String(localized: "Close to plan", comment: "Balance sheet, what Eat's score is made of: calories close to the plan's. Two or three short words; the days stand beside it: Close to plan, 5 of 6 days")
        case .water:
            return String(localized: "balance.points.water", defaultValue: "Enough water",
                          comment: "Balance sheet, what Eat's score is made of: water at the day's target. Two or three short words; the days it was reached stand beside it: Enough water, 5 of 6 days")
        case .nights:
            return String(localized: "Long enough", comment: "Balance part")
        case .bedtimes:
            return String(localized: "Steady bedtime", comment: "Balance sheet, what Sleep's score is made of: going to sleep at about the same time each night. Two or three short words; how far apart the nights are stands beside it: Steady bedtime, 29 min apart")
        case .workouts:
            return String(localized: "Enough workouts", comment: "Balance sheet, what Train's score is made of: workouts against the week's goal. Two or three short words; the count stands beside it: Enough workouts, 3 of 4 workouts")
        case .muscles:
            return String(localized: "Enough sets", comment: "Balance sheet, what Train's score is made of: muscles that got enough sets over the 7 days. Two or three short words; the count stands beside it: Enough sets, 7 of 9 muscles")
        }
    }

    /// Beside the title: how it went.
    var went: String {
        switch self {
        case .protein(let reached, let days), .plan(let reached, let days), .water(let reached, let days):
            return String(localized: "\(reached) of \(days) days", comment: "Balance: days trained of the weekly goal")
        case .nights(let enough, let nights, _):
            return String(localized: "\(enough) of \(nights) nights", comment: "Balance sheet, beside Long enough: the nights slept long enough, of the nights known (4 or more): 5 of 7 nights")
        case .bedtimes(let spread):
            return String(localized: "\(spread) min apart", comment: "Balance sheet, beside Steady bedtime: how far the nights are from each other on average, in minutes: 29 min apart")
        case .workouts(let done, let goal):
            return done > goal
                ? String(localized: "\(done) workouts · goal \(goal)", comment: "Balance: Train summary past the goal")
                : String(localized: "\(done) of \(goal) workouts", comment: "Balance: Train summary")
        case .muscles(let enough, let muscles, _):
            return String(localized: "\(enough) of \(muscles) muscles", comment: "Balance sheet, beside Enough sets: the muscle groups with enough sets, of those in the member's split (1 or more): 7 of 9 muscles")
        }
    }

    /// From where it counts as enough, where nothing else on the card says so.
    var enough: String? {
        switch self {
        case .nights(_, _, let full):
            return String(localized: "From \(HealthFormat.sleep(minutes: full)) a night", comment: "Balance sheet, after the label Long enough: the shortest night that counts in full, a length of time: From 7 h a night")
        case .muscles(_, _, let sets):
            return String(localized: "\(sets) sets a muscle in 7 days", comment: "Balance sheet, after the label Enough sets: how many sets (3 or more) each muscle group needs in 7 days")
        default:
            return nil
        }
    }
}
