//
//  TodayDock.swift
//  GymWorkout
//
//  Today's quick-log dock (2026-11-27, the owner's "lazy thumb"): big round
//  buttons pinned just above the tab bar, where the thumb already is. Water
//  adds a glass on a tap (press and hold for an amount), Walk and Sleep open
//  their logs, the mic opens the quick log already listening, and "Your
//  day" opens the full day panel. Vivid colours, one per habit.
//
//  2026-11-29 (the bottle shelf, `WaterShelf`): the water button is the
//  member's default bottle, its size and glyph ("+750 ml"); a tap logs it,
//  and pressing and holding lists the other bottles and "Custom amount…",
//  which opens the quick log's Water tab.
//
//  2026-11-29 (owner-approved motion, `MotionKit`): when the day's water
//  target is reached, the water button bounces once with a success haptic,
//  once a day (`SuccessMoments`). Reached under a sheet (the quick log's
//  water, the Your day panel) or a pushed page, it waits until the dock is
//  seen again, and after a meal's stamp on the food card when one is about
//  to play (`TodayMoments`); Reduce Motion keeps the button still and the
//  haptic. The button stays at full strength until its bounce has played,
//  then fades back with its check like every done habit.
//
//  2026-11-30 (owner: steps were hard to find): the Walk button shows
//  today's count under its ring ("6.2K") once it is known, in the member's
//  steps colour (`HealthTone.steps`, as on the steps card and in Progress);
//  a tap still logs a walk. With the goal reached the disc fades with its
//  check like every done habit, but the count keeps its strength.
//

import SwiftUI

struct TodayDock: View {
    var metrics: TodayMetrics
    var actions: TodayActions

    @Environment(\.dsChrome) private var windowChrome
    @Environment(\.scenePhase) private var scenePhase
    /// One of Today's sheets is up (`TodayView`); the root's scan or log
    /// sheet and the paywall are read from their own objects.
    @Environment(\.todaySheetUp) private var todaySheetUp
    @Environment(TabPrimaryAction.self) private var primaryAction: TabPrimaryAction?
    @Environment(Paywall.self) private var paywall: Paywall?
    /// Today's success moments in turn: the food card's go first
    /// (`TodayMoments`).
    @Environment(TodayMoments.self) private var moments: TodayMoments?
    /// Bumped on each glass, for the haptic.
    @State private var glasses = 0
    /// The water target reached and its bounce not played yet: it waits for
    /// the dock to be seen.
    @State private var waterWaiting = false
    /// Bumped as the water button bounces, with its success haptic.
    @State private var waterBounce = 0
    /// The bounce playing: the button keeps its full strength until it ends.
    @State private var waterSettling = false
    /// Today itself on screen: false under the Food page or a pillar's page.
    @State private var isShown = false

    static let mic = DS.activation

    var body: some View {
        let bottle = metrics.defaultBottle
        let others = metrics.waterBottles.filter { $0.id != bottle.id }
        let reached = metrics.waterCounts && metrics.waterReached
        HStack(alignment: .top, spacing: 0) {
            // The default bottle (2026-11-29): its size and glyph; press and
            // hold for the other bottles and any other amount.
            DockButton(symbol: "drop.fill", bottle: bottle.style,
                       title: String(localized: "+\(bottle.ml) ml", comment: "Adds a glass of water: +250 ml"),
                       tint: TodayTone.water,
                       progress: metrics.waterCounts ? metrics.waterProgress : nil,
                       // Faded back only once the target's bounce has
                       // played, so the bounce isn't on a dimmed button.
                       done: reached && !waterWaiting && !waterSettling,
                       bounce: waterBounce,
                       menu: others.map { other in
                           DockMenuItem(title: WaterShelfText.menuItem(other),
                                        image: WaterBottleMenuImage.image(other.style)) { addWater(other.ml) }
                       } + [DockMenuItem(title: TodayWaterText.custom, image: Image(systemName: "slider.horizontal.3")) {
                           actions.quickLog(.water)
                       }]) {
                addWater(bottle.ml)
            }
            .accessibilityLabel(WaterShelfText.addSpoken(bottle))
            .accessibilityValue("\(DailyStore.litres(metrics.waterMl)) / \(DailyStore.litres(metrics.waterTarget))")
            .accessibilityHint(others.isEmpty
                               ? String(localized: "Press and hold for another amount", comment: "Dock water button hint")
                               : String(localized: "Press and hold for your other bottles",
                                        comment: "Dock water button hint: pressing and holding lists the member's other water bottles"))
            .accessibilityActions {
                ForEach(others) { other in
                    Button(WaterShelfText.addSpoken(other)) { addWater(other.ml) }
                }
                Button(TodayWaterText.custom) { actions.quickLog(.water) }
            }

            // Today's count under the ring once it's known, in full
            // ("6,240": the dock has the room, and the owner found steps
            // hard to read), the name otherwise; VoiceOver hears both,
            // "Walk, 6,240 steps".
            DockButton(symbol: "figure.walk",
                       title: metrics.stepsKnown ? (metrics.stepsToday ?? 0).formatted()
                                                 : String(localized: "Walk", comment: "Dock: log a walk"),
                       titleIsValue: metrics.stepsKnown,
                       tint: HealthTone.steps,
                       progress: metrics.showsSteps ? metrics.stepsProgress : nil,
                       done: metrics.showsSteps && metrics.stepsProgress >= 1) {
                actions.quickLog(.steps)
            }
            .accessibilityLabel(String(localized: "Walk", comment: "Dock: log a walk"))
            .accessibilityValue(metrics.stepsKnown
                                ? String(localized: "\(HealthFormat.steps(metrics.stepsToday ?? 0)) steps",
                                         comment: "Dock walk button, VoiceOver: today's steps, 6,240 steps")
                                : "")
            .accessibilityHint(String(localized: "Log a walk", comment: "Dock walk button"))

            DockButton(symbol: "bed.double.fill", title: String(localized: "Sleep", comment: "Dock: log last night's sleep"),
                       tint: SleepLogSheet.tint,
                       progress: sleepProgress,
                       done: sleepProgress != nil) {
                actions.logSleep()
            }
            .accessibilityLabel(String(localized: "Log last night's sleep", comment: "Dock sleep button"))

            DockButton(symbol: "mic.fill", title: String(localized: "Say it", comment: "Dock: the quick log's mic"),
                       tint: Self.mic) {
                actions.voiceLog()
            }
            .accessibilityLabel(String(localized: "Log water, a walk or a meal"))
            .accessibilityHint(String(localized: "Type it or say it"))

            DockButton(symbol: "checklist", title: String(localized: "Your day", comment: "Today: the day's habits"),
                       tint: DS.silver, badge: tally, done: allDone) {
                actions.openYourDay()
            }
            .accessibilityLabel(String(localized: "Your day", comment: "Today: the day's habits"))
            .accessibilityValue(tally ?? "")
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background {
            DS.chrome
                .background(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Rectangle().fill(DS.silver.opacity(0.08)).frame(height: 1)
                }
                // Below the tab bar's own ground on the phone: none between them.
                .ignoresSafeArea(edges: windowChrome.isSidebar ? .bottom : [])
        }
        .sensoryFeedback(.increase, trigger: glasses)
        .sensoryFeedback(.success, trigger: waterBounce)
        .onAppear { isShown = true }
        .onDisappear { isShown = false }
        // The target reached (not at launch, where it may already be): the
        // bounce waits for the dock to be seen, unless it played today. A
        // glass taken back before then takes it back too.
        .onChange(of: reached) { old, reached in
            if reached && !old && !SuccessMoments.hasPlayed(.water) { waterWaiting = true }
            if !reached {
                waterWaiting = false
                waterSettling = false
            }
        }
        .task(id: waterWaiting && reached && mayCelebrate && !(moments?.foodQueued ?? false)) {
            guard waterWaiting, reached, mayCelebrate, !(moments?.foodQueued ?? false) else { return }
            // After the glass's own tick and the ring filling, and a beat
            // after a stamp on the food card (`TodayMoments`).
            do { try await Task.sleep(for: moments?.wait(0.35) ?? .milliseconds(350)) } catch { return }
            guard SuccessMoments.claim(.water) else {
                withAnimation(.easeOut(duration: 0.25)) { waterWaiting = false }
                return
            }
            waterBounce += 1
            moments?.played()
            waterSettling = true
            waterWaiting = false
        }
        // The bounce over (0.16 s up, about 0.4 s to settle), the button
        // fades back with its check.
        .task(id: waterSettling) {
            guard waterSettling else { return }
            try? await Task.sleep(for: .milliseconds(650))
            withAnimation(.easeOut(duration: 0.3)) { waterSettling = false }
        }
        #if DEBUG
        // `-motion.demo water` (2026-11-29): the water button bounces once
        // after launch, at full strength and then fading back as the real
        // one does, for screenshots (`MotionDemo`); nothing is remembered.
        .task {
            guard MotionDemo.take(.water) else { return }
            do { try await Task.sleep(for: .milliseconds(1_200)) } catch { return }
            waterSettling = true
            waterBounce += 1
            moments?.played()
        }
        #endif
    }

    /// Logs a bottle from the button or its menu, with the glass's tick.
    private func addWater(_ ml: Int) {
        glasses += 1
        // The glass that reaches the target: its bounce is due from the
        // same tap, so the button never starts fading first.
        if metrics.waterCounts, !metrics.waterReached, metrics.waterMl + ml >= metrics.waterTarget,
           !SuccessMoments.hasPlayed(.water) {
            waterWaiting = true
        }
        actions.addWater(ml)
    }

    /// The bounce may play now: the app active and Today on screen with
    /// nothing over it.
    private var mayCelebrate: Bool {
        scenePhase == .active && isShown && !todaySheetUp
            && primaryAction?.request == nil && primaryAction?.showsMyMeals != true && paywall?.reason == nil
    }

    /// Last night against the goal: Apple Health's night, else the one
    /// logged here by hand; no ring when neither has one.
    private var sleepProgress: Double? {
        guard let minutes = metrics.lastNightMinutes ?? metrics.manualSleepMinutes else { return nil }
        return min(1, Double(minutes) / Double(max(metrics.sleepGoalMinutes, 1)))
    }

    /// Everything that counts today is done.
    private var allDone: Bool {
        guard let tally else { return false }
        let parts = tally.split(separator: "/")
        return parts.count == 2 && parts[0] == parts[1]
    }

    /// "2/3": what counts today and how much of it is done.
    private var tally: String? {
        var items: [Bool] = []
        if metrics.waterCounts { items.append(metrics.waterReached) }
        if metrics.workoutCounts { items.append(metrics.workoutDone) }
        if metrics.weighInCounts { items.append(metrics.weighedIn) }
        guard !items.isEmpty else { return nil }
        return "\(items.filter { $0 }.count)/\(items.count)"
    }
}

/// One entry of a dock button's press-and-hold menu (the water button's
/// other bottles, 2026-11-29).
private struct DockMenuItem: Identifiable {
    let id = UUID()
    var title: String
    var image: Image
    var action: () -> Void
}

/// One round dock button: a tinted disc with its glyph (a progress ring
/// around it where there's a goal), a short name under it.
private struct DockButton: View {
    var symbol: String
    /// Drawn in place of the symbol: the default water bottle's glyph.
    var bottle: WaterBottle.Style? = nil
    var title: String
    /// The title is a reading (the Walk button's step count), not the
    /// button's name: it keeps its strength when the habit is done, and
    /// only the disc fades with its check — the count faded to the dock's
    /// faintest text on goal days (2026-11-30 review; the owner's
    /// complaint was that steps were hard to see).
    var titleIsValue = false
    var tint: Color
    var progress: Double? = nil
    var filled = false
    var badge: String? = nil
    /// Logged for today: the button fades back with a check, so the eye
    /// goes to what's left (owner, 2026-11-28). Still tappable.
    var done = false
    /// Bumped to bounce the disc once (water reached, 2026-11-29).
    var bounce = 0
    /// What pressing and holding offers (the water button's other bottles
    /// and any other amount); none, no menu.
    var menu: [DockMenuItem] = []
    var action: () -> Void

    @ScaledMetric(relativeTo: .body) private var disc: CGFloat = 52

    var body: some View {
        let face = VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(filled ? AnyShapeStyle(tint) : AnyShapeStyle(tint.opacity(0.16)))
                if let progress {
                    Ring(progress: progress, color: tint, lineWidth: 3)
                        .padding(1.5)
                }
                if let bottle {
                    // The size the drawn icons take (`StyledSymbol`).
                    WaterBottleGlyph(style: bottle)
                        .frame(width: disc * 0.38 * 1.25, height: disc * 0.38 * 1.25)
                        .foregroundStyle(filled ? Color.white : tint)
                } else {
                    StyledSymbol(name: symbol, size: disc * 0.38)
                        .foregroundStyle(filled ? Color.white : tint)
                }
            }
            .frame(width: min(disc, 64), height: min(disc, 64))
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge)
                        .font(.ui(10.5, .bold))
                        .monospacedDigit()
                        .foregroundStyle(DS.ink)
                        .padding(.horizontal, 5)
                        .frame(height: 18)
                        .background(Capsule().fill(DS.silver))
                        .offset(x: 6, y: -4)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, tint)
                        .background(Circle().fill(DS.ink).padding(1))
                        .offset(x: 3, y: 3)
                }
            }
            .opacity(done ? 0.45 : 1)
            .successPop(trigger: bounce, peak: 1.16, settle: .bouncy)
            Text(title)
                .font(.ui(11, .semibold))
                .monospacedDigit()
                .foregroundStyle(DS.silver.opacity(done && !titleIsValue ? 0.4 : 0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())

        Group {
            if menu.isEmpty {
                Button(action: action) { face }
                    .buttonStyle(DockPressStyle())
                    .accessibilityElement(children: .ignore)
            } else {
                // A tap logs; pressing and holding lifts the button with
                // its menu over it. VoiceOver gets the same as actions on
                // the button (where it's used).
                Button(action: action) { face }
                    .buttonStyle(DockPressStyle())
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .contextMenu {
                        ForEach(menu) { item in
                            Button(action: item.action) {
                                Label {
                                    Text(item.title)
                                } icon: {
                                    item.image
                                }
                            }
                        }
                    }
                    .accessibilityElement(children: .ignore)
            }
        }
    }
}

private struct DockPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
