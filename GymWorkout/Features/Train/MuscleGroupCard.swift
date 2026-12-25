//
//  MuscleGroupCard.swift
//  GymWorkout
//
//  A muscle group on the Train tab: name, recovery state, one line of detail,
//  and a small body-map figure with the group lit. Recovering groups fade a
//  little but stay fully tappable — nothing here ever locks a workout.
//
//  The edge says the state from across the grid, in two colours since
//  2026-12-24 (owner): green, ready to train; orange, not all the way
//  recovered. Until then there were three, with a yellow for "done this
//  round", a legend, and a setting of their own in Profile.
//

import SwiftUI

enum MuscleCardState: Hashable {
    case ready, partlyReady, almostReady, recovering, completedToday, completed, inProgress, planned

    init(_ status: RecoveryStatus?) {
        switch status {
        case .none, .ready: self = .ready
        case .partlyReady: self = .partlyReady
        case .almostReady: self = .almostReady
        case .recovering: self = .recovering
        }
    }

    var label: String {
        switch self {
        case .ready: return String(localized: "Ready", comment: "Muscle group state")
        case .partlyReady: return String(localized: "Partly ready", comment: "Muscle group state")
        case .almostReady: return String(localized: "Almost ready", comment: "Muscle group state")
        case .recovering: return String(localized: "Recovering", comment: "Muscle group state")
        case .completedToday: return String(localized: "Completed today", comment: "Muscle group state")
        case .completed: return String(localized: "Completed", comment: "Muscle group state")
        case .inProgress: return String(localized: "In progress", comment: "Muscle group state")
        case .planned: return String(localized: "Planned", comment: "Muscle group state")
        }
    }

    /// The state as VoiceOver says it inside a card's description, in
    /// lower case where the language has it: "Chest, ready, 6 exercises".
    /// Its own words rather than `label` lowercased (2026-12-15).
    var spokenLabel: String {
        switch self {
        case .ready: return String(localized: "ready", comment: "VoiceOver, a muscle card's state, after the group's name: Chest, ready, 6 exercises")
        case .partlyReady: return String(localized: "partly ready", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .almostReady: return String(localized: "almost ready", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .recovering: return String(localized: "recovering", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .completedToday: return String(localized: "completed today", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .completed: return String(localized: "completed", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .inProgress: return String(localized: "in progress", comment: "VoiceOver, a muscle card's state, after the group's name")
        case .planned: return String(localized: "planned", comment: "VoiceOver, a muscle card's state, after the group's name")
        }
    }

    var symbol: String {
        switch self {
        case .ready: return "circle.fill"
        case .partlyReady: return "circle.bottomhalf.filled"
        case .almostReady: return "circle.lefthalf.filled"
        case .recovering: return "circle"
        case .completedToday, .completed: return "checkmark.circle.fill"
        // Not another broken ring: planned and in progress looked the same.
        case .inProgress: return "smallcircle.filled.circle"
        case .planned: return "circle.dashed"
        }
    }

    /// The state's colour, on a card's edge and on its mark: green for ready
    /// or done, orange for not all the way recovered or sets still to do,
    /// grey for a plan not begun.
    var tint: Color {
        switch self {
        case .ready, .completedToday, .completed: return ProgressTone.reached
        case .partlyReady, .almostReady, .recovering, .inProgress: return ProgressTone.missed
        case .planned: return ProgressTone.running
        }
    }
}

struct MuscleGroupCard<Accessory: View>: View {
    typealias Size = MuscleCardSize

    var group: MuscleGroup
    var state: MuscleCardState
    var detail: String
    var secondaryDetail: String? = nil
    /// Off on a past day, whose cards are for logging: how a muscle is today
    /// says nothing about that day. Its edge has no colour then, either.
    var showsState = true
    /// The phone's metrics unless an iPad grid asks for more.
    var size: Size = .standard
    /// Friends who train the group that day.
    var friends: [FriendPresence] = []
    /// Some card of the grid has friends: every card keeps their line, so
    /// the rows stay level.
    var hasFriendsRow = false
    var action: () -> Void
    /// A control in the bottom-right corner, kept out of the card's own
    /// button: the presets menu on the Train tab.
    @ViewBuilder var accessory: () -> Accessory

    private var hasAccessory: Bool { Accessory.self != EmptyView.self }

    var body: some View {
        let m = size.metrics
        Button(action: action) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    // On two lines where a language's name is too long for
                    // one ("Abdos et gainage"): never cut, never shrunk.
                    Text(group.title)
                        .trainFont(m.name)
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    if showsState {
                        MuscleStateLabel(state: state)
                            .padding(.top, m.stateGap)
                    }

                    Spacer(minLength: 8)

                    // On two lines where one is too short, at the one size:
                    // never cut, never shrunk (2026-12-24).
                    Text(detail)
                        .trainFont(.small, digits: true)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                    if let secondaryDetail {
                        Text(secondaryDetail)
                            .trainFont(.small, digits: true)
                            .foregroundStyle(ProgressTone.text3)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                }
                // One gap, not one on each side of the spacer: "Đang phục
                // hồi" on one line on a 375pt phone (2026-12-24).
                Spacer(minLength: m.spacing)
                // Shorter with an accessory, so the figure clears it.
                MiniBodyMap(group: group, lineWidth: m.lineWidth)
                    .frame(width: m.figureWidth,
                           height: hasAccessory ? m.figureHeightWithAccessory : m.figureHeight)
                    // A recovering group steps back by its figure; its words
                    // stay as dark as the other cards' (2026-12-24).
                    .opacity(state == .recovering ? 0.5 : 1)
            }
            .padding(.bottom, hasFriendsRow ? m.friend + 8 : 0)
            .overlay(alignment: .bottomLeading) {
                FriendPresenceSlot(people: friends, size: m.friend).offset(x: -3, y: 3)
            }
            .padding(.vertical, m.padding)
            .padding(.horizontal, m.sides)
            .frame(maxWidth: .infinity, minHeight: m.minHeight, alignment: .topLeading)
            .progressCard(radius: m.radius)
            .overlay {
                if showsState {
                    RoundedRectangle(cornerRadius: m.radius, style: .continuous)
                        .strokeBorder(state.tint.opacity(0.85), lineWidth: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.labelList([group.title, showsState ? state.spokenLabel : nil, detail, secondaryDetail]
            .compactMap { $0 }))
        .friendPresence(friends, size: m.friend)
        .overlay(alignment: .bottomTrailing) {
            // Centred under the figure: the 44pt control's middle on the
            // figure's, whatever the figure's width.
            accessory()
                .padding(.trailing, m.sides + m.figureWidth / 2 - 22)
                .padding(.bottom, m.accessoryBottom)
        }
        // Last, so the lift carries the ⋯ with the card instead of leaving
        // it behind.
        .dsHover(.lift, radius: m.radius)
    }
}

extension MuscleGroupCard where Accessory == EmptyView {
    init(group: MuscleGroup, state: MuscleCardState, detail: String, secondaryDetail: String? = nil,
         size: Size = .standard, action: @escaping () -> Void) {
        self.init(group: group, state: state, detail: detail, secondaryDetail: secondaryDetail,
                  size: size, action: action, accessory: { EmptyView() })
    }
}

/// How big a group card (or a planned group's row) draws. Kept outside the
/// generic card so the Train tab can pass one around.
enum MuscleCardSize: Hashable {
    /// The phone's two-column grid; today's metrics, used on every iPhone.
    case standard
    /// The iPad grids: Recovering, More muscle groups, a past day's log.
    case regular
    /// The iPad's Recommended row: a taller card with a figure big enough to
    /// read the lit muscles from a stand.
    case hero

    struct Metrics {
        /// Above and below, and at the sides.
        var padding: CGFloat
        var sides: CGFloat
        var minHeight: CGFloat
        var spacing: CGFloat
        var name: TrainType
        var stateGap: CGFloat
        var figureWidth: CGFloat
        var figureHeight: CGFloat
        /// A touch lower than the figure is at its width, so its feet stay
        /// clear of the ⋯ below.
        var figureHeightWithAccessory: CGFloat
        var lineWidth: CGFloat
        var radius: CGFloat = 22
        var accessoryBottom: CGFloat
        /// A friend's face.
        var friend: CGFloat
    }

    var metrics: Metrics {
        switch self {
        case .standard:
            // Two points less at the sides: "Đang phục hồi" stays on one line
            // on a 375pt phone.
            return Metrics(padding: 14, sides: 12, minHeight: 112, spacing: 6, name: .title, stateGap: 4,
                           figureWidth: 30, figureHeight: 74, figureHeightWithAccessory: 56,
                           lineWidth: 0.5, accessoryBottom: 3, friend: 22)
        case .regular:
            return Metrics(padding: 18, sides: 18, minHeight: 136, spacing: 8, name: .title, stateGap: 5,
                           figureWidth: 40, figureHeight: 96, figureHeightWithAccessory: 74,
                           lineWidth: 0.5, accessoryBottom: 5, friend: 26)
        case .hero:
            return Metrics(padding: 20, sides: 20, minHeight: 176, spacing: 12, name: .section, stateGap: 6,
                           figureWidth: 56, figureHeight: 132, figureHeightWithAccessory: 116,
                           lineWidth: 0.75, accessoryBottom: 6, friend: 28)
        }
    }
}

/// A muscle group's state, its mark before it in the state's colour. The mark
/// is for the eye only: the words say it all.
struct MuscleStateLabel: View {
    var state: MuscleCardState
    var type: TrainType = .small

    @Environment(\.dsLayout) private var layout

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: state.symbol)
                .goalFont(layout.value(type.sizes.compact, type.sizes.regular) * 0.72, .semibold)
                // Its middle on the letters' middle.
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                .foregroundStyle(state.tint)
                .accessibilityHidden(true)
            Text(state.label)
                .trainFont(type, .semibold)
                .foregroundStyle([.ready, .partlyReady, .completedToday, .completed].contains(state)
                                 ? DS.silver : ProgressTone.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The group lit on the existing body map, from the side it's best seen.
struct MiniBodyMap: View {
    var group: MuscleGroup
    var color: Color = DS.activation
    /// Hairline at phone sizes; a larger figure can take a firmer outline.
    var lineWidth: CGFloat = 0.5

    var body: some View {
        BodyMapCanvas(
            side: group.preferredSide,
            fills: Dictionary(group.bodyRegions.map { ($0, color) }, uniquingKeysWith: { a, _ in a }),
            lineWidth: lineWidth
        )
        .accessibilityHidden(true)
    }
}
