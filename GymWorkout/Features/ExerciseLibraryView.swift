//
//  ExerciseLibraryView.swift
//  GymWorkout
//
//  Screen 1b — Exercise Library. The category filter is live, plus a Saved
//  filter for the exercises hearted in the 3D view, and a level filter under
//  the button top right. Every option shows how many exercises it would
//  list, and the list says how many it shows.
//
//  On the phone (2026-11-30, owner's layout A): the search is a pill on the
//  title row beside the level menu, opening over the row while in use, and
//  the groups are cards, each a body with the group lit the way the Muscles
//  tab lights a worked group, then Stretch and Saved.
//
//  The stretches are Pro only (2026-11-30: first Premium and Pro, owner:
//  "premium vs pro mới truy cập được giãn cơ"; later that day "à tôi muốn
//  đổi stretching chỉ cho pro thôi"): without Pro, Premium included, the
//  Stretch filter wears a lock and PRO and opens the paywall, and no stretch
//  plays.
//
//  On iPad (regular width) the list becomes a grid of thumbnail cards under
//  a large title, with the chips laid out flat when they fit. Wide windows
//  trade the chips and the level menu for a filter rail down the leading
//  side. The filtering itself is shared, so every layout counts the same.
//
//  An exercise's 3D trainer zooms out of the row or card tapped and back
//  into it on Back (2026-11-29, owner-approved motion, `MotionKit`).
//

import SwiftUI

struct ExerciseLibraryView: View {
    @Binding var tab: AppTab

    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    @State private var filter: MuscleGroupName = .all
    /// Only exercises saved with the heart; replaces the category filter.
    @State private var savedOnly = false
    /// The stretches (2026-11-28 prototype) instead of the lifts; they live
    /// in `StretchCatalog`, not in the library's exercises. Shown only with
    /// Pro (`showsStretches`).
    @State private var stretchOnly = false
    /// Today's stretch action opens the library on them, once (2026-12-24).
    static var opensStretches = false
    /// The stretch open in the player.
    @State private var playing: Stretch?
    /// The locked Stretch filter opened the paywall: Pro bought there opens
    /// the stretches by itself, as a common mistake tapped without a plan
    /// shows once the plan is on (`Exercise3DView`), rather than leaving the
    /// library on All. Premium bought there doesn't (it has no stretches).
    /// Cleared when the sheet closes without Pro.
    @State private var stretchAfterPurchase = false
    /// The phone's card row, for the cards' width; zero until measured.
    @State private var cardRowWidth: CGFloat = 0
    /// The phone's search pill as laid out, for its prompt; zero until
    /// measured.
    @State private var pillRoom: CGFloat = 0
    /// Nil shows every level.
    @State private var level: Difficulty?
    @State private var query = ""
    @State private var path: [Exercise] = []
    /// The stack's zoom (2026-11-29, `MotionKit`): an exercise's 3D trainer
    /// opens out of its row (its card on iPad) and shrinks back into it.
    @Namespace private var zoomSpace
    @FocusState private var searchFocused: Bool
    /// The grid's scroll view, for its column count; zero until measured.
    @State private var gridWidth: CGFloat = 0

    @Environment(\.dsLayout) private var layout

    /// The user's gear; lifts needing something else are dimmed to the
    /// bottom or hidden (see `EquipmentCatalog`).
    @State private var gear = EquipmentStore.shared
    @State private var showGearSetup = false
    /// A muscle group's tip tile asks here (2026-12-18): the tile's own row
    /// leaves the tree when an iPad window crosses compact and regular, and
    /// the tip's offer and paywall would close with it (`FoundationsTipAsk`).
    @State private var tipAsk = FoundationsTipAsk()

    /// Everything the list shows, gear-ready lifts first. Each part keeps
    /// the library's own order.
    private var visible: [Exercise] {
        let parts = visibleParts
        return parts.ready + parts.missing
    }

    /// The listed lifts split by gear: `missing` is empty when hiding.
    private var visibleParts: (ready: [Exercise], missing: [Exercise]) {
        var ready: [Exercise] = []
        var missing: [Exercise] = []
        for exercise in SampleData.exercises where inScope(exercise) && fits(exercise, level) && matchesQuery(exercise) {
            if gear.canDo(exercise) {
                ready.append(exercise)
            } else if gear.mode == .dim {
                missing.append(exercise)
            }
        }
        return (ready, missing)
    }

    /// Lifts the filters match that the gear rules out, for the hide count.
    private var hiddenCount: Int {
        guard gear.mode == .hide else { return 0 }
        return SampleData.exercises.filter {
            inScope($0) && fits($0, level) && matchesQuery($0) && !gear.canDo($0)
        }.count
    }

    /// Dimmed lifts are still listed, so they count; hidden ones don't.
    private func listed(_ exercise: Exercise) -> Bool {
        gear.mode == .dim || gear.canDo(exercise)
    }

    // Each filter on its own, so a count can leave one out: a chip counts
    // what its group would list at the chosen level, a level what it would
    // list in the chosen group.

    private func inScope(_ exercise: Exercise) -> Bool {
        savedOnly ? store.isSaved(exercise.name) : inGroup(exercise, filter)
    }

    private func inGroup(_ exercise: Exercise, _ group: MuscleGroupName) -> Bool {
        group == .all || exercise.category == group
    }

    private func fits(_ exercise: Exercise, _ level: Difficulty?) -> Bool {
        level == nil || exercise.difficulty == level
    }

    /// By name, or by a muscle or a machine typed in either language.
    private func matchesQuery(_ exercise: Exercise) -> Bool { ExerciseSearch.finds(exercise, query) }

    private func count(in group: MuscleGroupName) -> Int {
        SampleData.exercises.filter { inGroup($0, group) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    private var savedCount: Int {
        SampleData.exercises.filter { store.isSaved($0.name) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    private func count(at level: Difficulty?) -> Int {
        SampleData.exercises.filter { inScope($0) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    // MARK: - Choosing a filter

    /// No Pro (no plan, or Premium): the Stretch filter wears a lock and
    /// opens the paywall.
    private var stretchLocked: Bool { !purchases.isPro }

    /// The Foundations course card (2026-12-15): over the whole library
    /// only, not a search, a group, Saved or the stretches.
    private var showsFoundations: Bool {
        query.isEmpty && !savedOnly && !stretchOnly && filter == .all && level == nil
    }

    /// One muscle group picked: its base moves instead (2026-12-15), when
    /// the course teaches any (not Arms).
    private var showsGroupFoundations: Bool {
        query.isEmpty && !savedOnly && !stretchOnly && filter != .all && level == nil
            && !Foundations.lessons(for: filter).isEmpty
    }

    /// The stretches are on screen: picked, and the account still has Pro.
    /// Pro that lapses while they're on (a refund, an expiry, a move down to
    /// Premium) sends the library back to All (`onChange` below); this keeps
    /// them hidden even before that runs.
    private var showsStretches: Bool { stretchOnly && purchases.isPro }

    /// The player's binding: nothing plays for an account without Pro,
    /// whatever set `playing`, and Pro that lapses closes it.
    private var stretchPlayer: Binding<Stretch?> {
        Binding(get: { purchases.isPro ? playing : nil },
                set: { playing = $0 })
    }

    private func selectGroup(_ group: MuscleGroupName) {
        savedOnly = false
        stretchOnly = false
        filter = group
    }

    private func selectSaved() {
        savedOnly = true
        stretchOnly = false
    }

    /// The stretches with Pro; the paywall without it, and the stretches
    /// once Pro is bought there (`stretchAfterPurchase`).
    private func selectStretch() {
        guard purchases.isPro else {
            stretchAfterPurchase = true
            paywall.show(.stretch)
            return
        }
        stretchOnly = true
        savedOnly = false
    }

    /// What the Stretch filter counts: the stretches the search leaves, as
    /// every other filter counts what it would list, or, locked, all of them
    /// (the card advertises the whole set, and VoiceOver reads it so).
    private var stretchCount: Int {
        stretchLocked ? StretchCatalog.all.count : stretches.count
    }

    /// Plays a stretch with Pro; opens the paywall without it.
    private func play(_ stretch: Stretch) {
        guard purchases.isPro else {
            paywall.show(.stretch)
            return
        }
        playing = stretch
    }

    /// "Chest, 52 exercises": a filter as VoiceOver reads it.
    private func countLabel(_ title: String, _ count: Int) -> String {
        String(localized: "\(title), \(count) exercises",
               comment: "VoiceOver: a library filter, then how many exercises it holds: Chest, 1 exercise; Chest, 52 exercises")
    }

    /// "Stretch, 30, Pro": a locked filter as VoiceOver reads it.
    private func lockedLabel(_ title: String, _ count: Int) -> String {
        String(localized: "\(title), \(count), Pro",
               comment: "VoiceOver: a library filter only MUSQ Pro opens (Stretch), how many it holds, then the plan it needs")
    }

    private var opensProHint: String {
        String(localized: "Opens Pro",
               comment: "VoiceOver hint on the locked Stretch filter: tapping it opens the sheet that offers MUSQ Pro")
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                DS.ink.ignoresSafeArea()

                if layout.isRegular {
                    regularPage
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        phoneHeader
                            .padding(.horizontal, DS.Metric.gutter)

                        groupCards.padding(.top, 14)

                        resultLine.padding(.top, 12)

                        list.padding(.top, 10)
                    }
                    .padding(.top, 22)
                }

                // ⌘F, while the library itself is on screen.
                if DS.isPad && path.isEmpty {
                    searchShortcut
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBarView(selection: $tab)
            }
            .navigationDestination(for: Exercise.self) { exercise in
                Exercise3DView(exercise: exercise)
                    .zoomDestination(id: exercise.id)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .zoomScope(zoomSpace)
        .tint(DS.silver)
        .sheet(isPresented: $showGearSetup) {
            EquipmentSetupView()
        }
        .fullScreenCover(item: stretchPlayer) { stretch in
            StretchPlayerView(stretch: stretch)
        }
        .environment(\.foundationsTipAsk, tipAsk)
        .modifier(FoundationsTipOpener(tip: $tipAsk.tip))
        .onChange(of: purchases.isPro) { _, pro in
            if pro {
                // Pro bought from the locked Stretch filter: on to the
                // stretches.
                if stretchAfterPurchase {
                    stretchAfterPurchase = false
                    withAnimation(.easeOut(duration: 0.18)) {
                        stretchOnly = true
                        savedOnly = false
                    }
                }
                return
            }
            // Pro that lapses (a refund, an expiry, a move down to Premium)
            // while the stretches are on: back to All, and no stretch left
            // playing.
            playing = nil
            if stretchOnly {
                stretchOnly = false
                savedOnly = false
                filter = .all
            }
        }
        .onChange(of: paywall.reason) { _, reason in
            // The sheet closed without Pro (nothing bought, or Premium): Pro
            // bought some other time doesn't jump the library to the
            // stretches.
            if reason == nil && !purchases.isPro { stretchAfterPurchase = false }
        }
        .onAppear {
            if Self.opensStretches {
                Self.opensStretches = false
                if purchases.isPro { selectStretch() }
            }
            // The first open of the tab asks what gear the user has.
            if !gear.hasChosen { showGearSetup = true }
        }
        .onChange(of: showGearSetup) { _, shown in
            // Swiped away the first time: keep every lift (full gym) and
            // don't ask again — My equipment is in the filter menu.
            if !shown && !gear.hasChosen { gear.hasChosen = true }
        }
    }

    // MARK: - Header and search (phone)

    /// The closed pill's width where the row has room: "Search exercises"
    /// whole (about 116pt of words at 15pt, plus `pillChrome`; at 158 it
    /// ended "exerci…"), beside the title and the level menu. A 375pt phone
    /// leaves it about 164.
    private static let pillWidth: CGFloat = 168
    /// The closed pill's narrowest. The title has the row first, so on a
    /// 320pt one (Display Zoom on an SE or a mini, an iPad in Slide Over)
    /// "Exercises" stays whole and the pill takes what's left, about 110pt,
    /// with the short prompt (`searchPrompt`).
    private static let pillMinWidth: CGFloat = 96
    /// The pill around its words: 12 either side, the magnifier (about 15)
    /// and the 7 after it, rounded up.
    private static let pillChrome: CGFloat = 47

    /// Open while it's typed in, and still open, with the words, once the
    /// keyboard goes down (a scroll of the list puts it away).
    private var searchOpen: Bool { searchFocused || !query.isEmpty }

    /// "Search exercises" when the pill as laid out has room for it, else
    /// "Search", rather than a prompt cut to "Search ex…". Measured as UIKit
    /// sets the same 15pt system font; `pillRoom` is the pill's width.
    private var searchPrompt: Text {
        let words = String(localized: "Search exercises")
        let needed = (words as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 15)]).width
            + Self.pillChrome
        return pillRoom == 0 || pillRoom >= needed ? Text(words) : Text("Search")
    }

    /// The title, the search pill and the level menu on one row (2026-11-30,
    /// owner: the search up top, beside the filter button). A tap on the pill
    /// opens it over the whole row: the title fades, the keyboard comes up,
    /// and Cancel stands in for the level menu while the keyboard is up.
    ///
    /// The title is laid out first (priority 2), then the pill (1), so a
    /// narrow row narrows the pill, never the title; where the row has room
    /// the pill stops at `pillWidth` and the spacer takes the rest.
    private var phoneHeader: some View {
        HStack(spacing: 0) {
            if !searchOpen {
                Text("Exercises")
                    .font(.ui(28, .semibold))
                    .tracking(-0.7)
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .transition(.opacity)
                    .layoutPriority(2)
                Spacer(minLength: 10)
            }

            searchPill
                .frame(minWidth: searchOpen ? nil : Self.pillMinWidth,
                       maxWidth: searchOpen ? .infinity : Self.pillWidth)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pillRoom = $0 }
                .layoutPriority(1)

            if searchFocused {
                // The frame and shape inside the label: outside a button they
                // wouldn't widen what a tap hits past the word itself. Fixed
                // to its width, since the pill (priority 1, no maximum while
                // open) would otherwise take all but its padding.
                Button {
                    cancelSearch()
                } label: {
                    Text("Cancel")
                        .font(.ui(15, .medium))
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.leading, 12)
                .transition(.opacity)
            } else {
                // The circle as tall as the pill (mockup A). 5 + the 3 its
                // 44pt tap frame leaves around it: 8 from the pill. The -3
                // puts the circle's edge, not the tap frame's, on the gutter,
                // as the mockup has it; the frame reaches into the gutter.
                levelMenu(diameter: 38)
                    .padding(.leading, 5)
                    .padding(.trailing, -3)
                    .transition(.opacity)
            }
        }
        .frame(height: 44)
        .animation(.snappy(duration: 0.3), value: searchOpen)
        .animation(.snappy(duration: 0.3), value: searchFocused)
    }

    /// The search field in a capsule, in the look the full-width field had.
    /// Closed it shows the prompt; open, the words and their clear button.
    private var searchPill: some View {
        HStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(0.4))
                    .accessibilityHidden(true)

                TextField(
                    "",
                    text: $query,
                    prompt: searchPrompt
                        .font(.ui(15))
                        .foregroundStyle(DS.silver.opacity(0.35))
                )
                .font(.ui(15))
                .foregroundStyle(DS.silver)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
                .accessibilityLabel(Text("Search exercises"))
                .accessibilityAddTraits(.isSearchField)
            }
            .padding(.leading, 12)
            .padding(.trailing, query.isEmpty ? 12 : 2)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .overlay {
                // Until the keyboard is up, a tap anywhere on the pill (the
                // glass and the padding too, not only the words) opens it.
                // Gone while typing, so a tap places the cursor.
                if !searchFocused {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { searchFocused = true }
                        .accessibilityHidden(true)
                }
            }

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(DS.silver.opacity(0.3))
                        .frame(width: 30, height: 38)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 4)
                .accessibilityLabel("Clear search")
            }
        }
        .frame(height: 38)
        .background(Capsule().fill(DS.surfaceDim))
        .overlay(
            Capsule()
                .strokeBorder(DS.silver.opacity(searchFocused ? 0.2 : 0.07), lineWidth: 1)
                .allowsHitTesting(false)
        )
    }

    /// Cancel: the words cleared, the keyboard down, the pill closed.
    private func cancelSearch() {
        query = ""
        searchFocused = false
    }

    // MARK: - Filters

    /// All levels, Beginner, Intermediate, Advanced — each with what it
    /// would list.
    private func levelMenu(diameter: CGFloat) -> some View {
        Menu {
            Section("Level") {
                levelOption(nil)
                ForEach(Difficulty.allCases, id: \.self) { levelOption($0) }
            }
            Section("Equipment") {
                Button {
                    showGearSetup = true
                } label: {
                    Label(String(localized: "My equipment"), systemImage: "dumbbell")
                    Text(gearSummary)
                }
                ForEach(EquipmentStore.Mode.allCases) { option in
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) { gear.mode = option }
                    } label: {
                        if gear.mode == option {
                            Label(option.title, systemImage: "checkmark")
                        } else {
                            Text(option.title)
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(level == nil ? DS.silver : DS.ink)
                .frame(width: diameter, height: diameter)
                .background(Circle().fill(level == nil ? DS.silver.opacity(0.08) : DS.silver))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .menuOrder(.fixed)
        .dsHover(.highlight)
        .accessibilityLabel(level.map { String(localized: "Level filter, \($0.title)",
                                               comment: "VoiceOver: the level filter and the level it is set to") }
                            ?? String(localized: "Level filter"))
    }

    private func levelOption(_ option: Difficulty?) -> some View {
        let title = option?.title ?? String(localized: "All levels")
        let count = count(at: option)
        return Button {
            withAnimation(.easeOut(duration: 0.18)) { level = option }
        } label: {
            if option == level {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
            Text("\(count) exercises", comment: "Level filter menu: exercises at this level, 1 or more: 1 exercise, 12 exercises")
        }
    }

    /// How many the list shows, and the level filter when one is on, to
    /// clear it from here.
    private var resultLine: some View {
        HStack {
            MetaLine(text: resultText, em: 0.08)
            Spacer()
            if gear.mode == .hide && !gear.hasEverything {
                gearButton()
            }
            if let level {
                clearLevelButton(level)
            }
        }
        .frame(minHeight: 24)
        .padding(.horizontal, DS.Metric.gutter)
    }

    /// "12 SHOWN · 4 DIMMED" when gear dims some, "12 EXERCISES · 4 HIDDEN"
    /// when it hides them, else the plain count.
    private var resultText: String {
        if showsStretches {
            let n = stretches.count
            return String(localized: "\(n) STRETCHES", comment: "Exercise library count when the Stretch chip is on: 1 STRETCH, 30 STRETCHES")
        }
        let parts = visibleParts
        let shown = parts.ready.count
        if !parts.missing.isEmpty {
            return String(localized: "\(shown) SHOWN · \(parts.missing.count) DIMMED",
                          comment: "Exercise library count: lifts the user's gear allows, and lifts dimmed for missing gear")
        }
        let hidden = hiddenCount
        let base = String(localized: "\(shown) EXERCISES", comment: "Exercise library count: 1 EXERCISE, 52 EXERCISES")
        if hidden > 0 {
            return base + " · " + String(localized: "\(hidden) HIDDEN",
                                         comment: "Exercise library: lifts hidden because the user lacks the equipment")
        }
        return base
    }

    /// The filter menu's line under My equipment.
    private var gearSummary: String {
        if let preset = gear.matchingPreset { return preset.title }
        return String(localized: "\(gear.owned.count) items")
    }

    /// A small capsule that opens My equipment, beside the count when gear
    /// is dimming or hiding lifts.
    private func gearButton(size: CGFloat = 9) -> some View {
        Button {
            showGearSetup = true
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "dumbbell")
                    .font(.system(size: size, weight: .bold))
                Text("MY GEAR")
                    .font(.mono(size, .semibold))
                    .trackingEm(0.09, size: size)
            }
            .foregroundStyle(DS.silver.opacity(0.75))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(DS.silver.opacity(0.08)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel("My equipment")
    }

    /// "No smith machine" — what keeps a dimmed lift out of reach.
    private func missingPill(_ exercise: Exercise) -> some View {
        let missing = gear.missing(for: exercise)
        let first = missing.first?.title ?? ""
        let text = missing.count > 1
            ? String(localized: "No \(first) +\(missing.count - 1)",
                     comment: "Dimmed exercise: the first missing equipment and how many more")
            : String(localized: "No \(first)", comment: "Dimmed exercise: the equipment the user doesn't have")
        return Text(text.uppercased())
            .font(.mono(8.5, .semibold))
            .trackingEm(0.06, size: 8.5)
            .foregroundStyle(DS.silver.opacity(0.8))
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(Capsule().fill(DS.glass(0.85)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(0.12), lineWidth: 1))
            .accessibilityHidden(true)
    }

    /// "Needs: Smith machine, Bench" (2026-12-15: a label, so no language
    /// has to agree "needs" with the names).
    private func missingHint(_ exercise: Exercise) -> String {
        let names = L10n.labelList(gear.missing(for: exercise).map(\.title))
        return String(localized: "Needs: \(names)", comment: "VoiceOver: equipment a dimmed exercise needs, as a label then the list: Needs: Smith machine, Bench")
    }

    /// The divider above the dimmed lifts.
    private var missingHeader: some View {
        HStack(spacing: 8) {
            SectionEyebrow(text: "NEEDS EQUIPMENT YOU DON'T HAVE")
            Spacer(minLength: 8)
            gearButton()
        }
        .padding(.top, 18)
        .padding(.bottom, 4)
        .accessibilityAddTraits(.isHeader)
    }

    /// `size` is the label's mono size: 9 beside the phone's result line,
    /// 10 beside the larger iPad one.
    private func clearLevelButton(_ level: Difficulty, size: CGFloat = 9) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { self.level = nil }
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(level.dotColor)
                    .frame(width: 5, height: 5)
                Text(level.title.uppercased())
                    .font(.mono(size, .semibold))
                    .trackingEm(0.09, size: size)
                Image(systemName: "xmark")
                    .font(.system(size: size - 1, weight: .bold))
            }
            .foregroundStyle(DS.silver.opacity(0.75))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(DS.silver.opacity(0.08)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel("Clear level filter, \(level.title)")
    }

    // MARK: - Group cards (phone)

    private static let cardSpacing: CGFloat = 8

    /// The groups as cards (2026-11-30, the owner's layout A, "vừa chữ vừa
    /// hình"): All, the six groups, then Stretch and Saved. The row scrolls
    /// sideways a card at a time, its ends on the page gutter.
    private var groupCards: some View {
        let width = cardWidth
        let labelSize = cardLabelSize(width: width)
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Self.cardSpacing) {
                ForEach(MuscleGroupName.allCases) { group in
                    let isOn = !savedOnly && !showsStretches && filter == group
                    let groupCount = count(in: group)
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) { selectGroup(group) }
                    } label: {
                        LibraryCard(title: group.title, count: groupCount, isOn: isOn, width: width,
                                    labelSize: labelSize) {
                            GroupFigure(group: group)
                                .equatable()
                        }
                    }
                    .buttonStyle(CardPressStyle())
                    .accessibilityLabel(countLabel(group.title, groupCount))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
                stretchCard(width: width, labelSize: labelSize)
                savedCard(width: width, labelSize: labelSize)
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, DS.Metric.gutter, for: .scrollContent)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardRowWidth = $0 }
    }

    /// About 86pt, sized so four cards and a quarter of the next fill the
    /// row (three and a quarter on a narrow one): the card cut off at the
    /// edge says the row goes on. The 92pt cap is for a wide compact window
    /// (an iPad in Split View), where four would grow large; three only come
    /// on a row under about 384pt (a 375pt phone: about 102pt each), and
    /// capped there they'd show 60% of the fourth instead of a quarter.
    private var cardWidth: CGFloat {
        guard cardRowWidth > 0 else { return 86 }
        let room = cardRowWidth - DS.Metric.gutter
        for whole in [4, 3] {
            let width = (room - CGFloat(whole) * Self.cardSpacing) / (CGFloat(whole) + 0.25)
            if width >= 78 { return whole == 3 ? width : min(width, 92) }
        }
        return 78
    }

    /// Each group's whole catalog, the most its card can count: the cards'
    /// one label size is measured on these, so a search narrowing the counts
    /// never changes it under the fingers.
    private static let catalogCounts: [MuscleGroupName: Int] = {
        var counts = Dictionary(grouping: SampleData.exercises, by: \.category).mapValues(\.count)
        counts[.all] = SampleData.exercises.count
        return counts
    }()

    /// One label size for every card (mockup A: the names alike, 12pt), or
    /// a step under it for all of them when the widest ("Shoulders 56" on a
    /// 393pt phone) wouldn't fit its card, rather than that one alone
    /// shrinking.
    private func cardLabelSize(width: CGFloat) -> CGFloat {
        var labels: [(title: String, count: Int?)] = MuscleGroupName.allCases.map {
            ($0.title, Self.catalogCounts[$0] ?? 0)
        }
        labels.append((String(localized: "Stretch"), StretchCatalog.all.count))
        labels.append((String(localized: "Saved"), store.saved.isEmpty ? nil : store.saved.count))
        return CardLabel.fittingSize(labels, cardWidth: width)
    }

    /// The stretches' card: a stretching figure on the same ground, with a
    /// lock and PRO for an account without Pro, whose tap opens the paywall
    /// instead.
    private func stretchCard(width: CGFloat, labelSize: CGFloat) -> some View {
        let title = String(localized: "Stretch")
        let count = stretchCount
        return Button {
            withAnimation(.easeOut(duration: 0.18)) { selectStretch() }
        } label: {
            LibraryCard(title: title, count: count, isOn: showsStretches, width: width,
                        labelSize: labelSize, locked: stretchLocked) {
                Image(systemName: "figure.flexibility")
                    .font(.system(size: 34, weight: .regular))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .offset(y: stretchLocked ? 6 : 0)
            }
        }
        .buttonStyle(CardPressStyle())
        .accessibilityLabel(stretchLocked ? lockedLabel(title, count) : countLabel(title, count))
        .accessibilityHint(stretchLocked ? opensProHint : "")
        .accessibilityAddTraits(showsStretches ? .isSelected : [])
    }

    /// The saved lifts' card: the heart they're saved with, and the count
    /// once there is one.
    private func savedCard(width: CGFloat, labelSize: CGFloat) -> some View {
        let title = String(localized: "Saved")
        return Button {
            withAnimation(.easeOut(duration: 0.18)) { selectSaved() }
        } label: {
            LibraryCard(title: title, count: store.saved.isEmpty ? nil : savedCount, isOn: savedOnly, width: width,
                        labelSize: labelSize) {
                Image(systemName: savedOnly ? "heart.fill" : "heart")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundStyle(DS.silver.opacity(0.7))
            }
        }
        .buttonStyle(CardPressStyle())
        .accessibilityLabel(countLabel(title, savedCount))
        .accessibilityAddTraits(savedOnly ? .isSelected : [])
    }

    /// iPad's chips: All, Saved, Stretch, then the groups, each with what it
    /// would list. Stretch shows a lock without Pro.
    @ViewBuilder
    private var chipButtons: some View {
        ForEach(MuscleGroupName.allCases) { group in
            FilterChip(title: "\(group.title) · \(count(in: group))",
                       selected: !savedOnly && !showsStretches && group == filter) {
                withAnimation(.easeOut(duration: 0.18)) { selectGroup(group) }
            }
            if group == .all {
                FilterChip(title: store.saved.isEmpty ? "Saved" : "Saved · \(savedCount)",
                           selected: savedOnly) {
                    withAnimation(.easeOut(duration: 0.18)) { selectSaved() }
                }
                FilterChip(title: "Stretch · \(stretchCount)", selected: showsStretches,
                           symbol: stretchLocked ? "lock.fill" : nil) {
                    withAnimation(.easeOut(duration: 0.18)) { selectStretch() }
                }
                // Read as the phone card and the rail read it: "Stretch, 30,
                // Pro" when locked.
                .accessibilityLabel(stretchLocked ? lockedLabel(String(localized: "Stretch"), stretchCount)
                                                  : countLabel(String(localized: "Stretch"), stretchCount))
                .accessibilityHint(stretchLocked ? opensProHint : "")
            }
        }
    }

    // MARK: - Results

    /// A scroll of the list puts the keyboard away; the search keeps its
    /// words in the open pill.
    @ViewBuilder
    private var list: some View {
        if showsStretches {
            stretchList
        } else {
            liftList
        }
    }

    /// The stretches, each opening the player.
    private var stretchList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 10) {
                // Warm-up drills first (before a session), then the holds.
                ForEach([Stretch.Kind.dynamic, .hold], id: \.self) { kind in
                    let items = stretches.filter { $0.kind == kind }
                    if !items.isEmpty {
                        Text(kind == .dynamic ? "WARM-UP" : "STRETCH")
                            .font(.mono(10, .semibold))
                            .trackingEm(0.12, size: 10)
                            .foregroundStyle(DS.silver.opacity(0.45))
                            .padding(.top, kind == .dynamic ? 2 : 14)
                        ForEach(items) { stretch in
                            Button { play(stretch) } label: { StretchRow(stretch: stretch) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                if stretches.isEmpty {
                    Text("No exercises match.")
                        .font(.ui(13))
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 8)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private var stretches: [Stretch] {
        StretchCatalog.all.filter { ExerciseSearch.finds(in: [$0.name, String(localized: $0.target)], query) }
    }

    private var liftList: some View {
        ScrollView(showsIndicators: false) {
            let parts = visibleParts
            LazyVStack(spacing: 10) {
                if showsFoundations {
                    FoundationsLibraryCard()
                        .padding(.bottom, 4)
                } else if showsGroupFoundations {
                    FoundationsGroupCard(group: filter)
                        .padding(.bottom, 4)
                }
                ForEach(parts.ready) { exercise in
                    row(exercise, dimmed: false)
                }
                if !parts.missing.isEmpty {
                    missingHeader
                    ForEach(parts.missing) { exercise in
                        row(exercise, dimmed: true)
                    }
                }
                if parts.ready.isEmpty && parts.missing.isEmpty {
                    Text(savedOnly && query.isEmpty
                         ? "Tap the heart on any exercise to save it here."
                         : "No exercises match.")
                        .font(.ui(13))
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 8)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    /// A phone row; a dimmed one still opens, so the lift can be studied.
    private func row(_ exercise: Exercise, dimmed: Bool) -> some View {
        let friends = FriendsTrainingService.shared.presence(for: exercise.name)
        // Its 3D trainer opens out of the row (`MotionKit`).
        return ZoomButton(id: exercise.id, cornerRadius: 14) {
            path.append(exercise)
        } label: {
            ExerciseRow(exercise: exercise, isSaved: store.isSaved(exercise.name),
                        caution: store.safety.tag(for: exercise.name), friends: friends)
                .opacity(dimmed ? 0.4 : 1)
                .overlay(alignment: .bottomTrailing) {
                    if dimmed {
                        missingPill(exercise).padding(.bottom, 14)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityHint(dimmed ? missingHint(exercise) : "")
        .friendPresence(friends)
    }

    // MARK: - Regular (iPad)

    /// Wide windows put a filter rail beside the grid; narrower ones keep the
    /// search and chips above it. The rail and the controls above are
    /// optional slots around one grid, so a resize across the two keeps the
    /// grid — and its scroll position — rather than building a new one.
    private var regularPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            regularHeader
                .dsGutter()

            if !layout.isWide {
                VStack(alignment: .leading, spacing: 0) {
                    regularSearchField
                        .dsReadable(520, alignment: .leading)
                        .dsGutter()

                    regularChips
                        .padding(.top, 16)
                }
                .padding(.top, 18)
            }

            HStack(alignment: .top, spacing: layout.isWide ? layout.paneGap - Self.liftRoom : 0) {
                if layout.isWide {
                    filterRail
                        .frame(width: Self.railWidth)
                        .padding(.top, Self.liftRoom)
                }
                grid
            }
            .padding(.leading, layout.isWide ? layout.gutter : 0)
            .padding(.top, layout.isWide ? 24 - Self.liftRoom : 20 - Self.liftRoom)
        }
        .padding(.top, 28)
    }

    private static let railWidth: CGFloat = 232
    /// Clear space around the grid inside its scroll view, so a card lifting
    /// under the pointer isn't clipped at the scroll view's edge.
    private static let liftRoom: CGFloat = 6

    /// The large title with the count under it. Wide windows put the search
    /// beside it; the level filter is then in the rail.
    private var regularHeader: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Exercises")
                    .font(.ui(layout.text(.largeTitle), .semibold))
                    .tracking(layout.largeTitleTracking)
                    .foregroundStyle(DS.silver)

                HStack(spacing: 10) {
                    MetaLine(text: resultText, em: 0.08)
                    if !layout.isWide, let level {
                        clearLevelButton(level, size: 10)
                            .transition(.opacity)
                    }
                    if !layout.isWide && gear.mode == .hide && !gear.hasEverything {
                        gearButton(size: 10)
                    }
                }
                .frame(minHeight: 22, alignment: .leading)
            }

            Spacer(minLength: 24)

            if layout.isWide {
                regularSearchField
                    .frame(width: 340)
            } else {
                levelMenu(diameter: 40)
            }
        }
    }

    private var regularSearchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DS.silver.opacity(0.4))

            TextField(
                "",
                text: $query,
                prompt: Text("Search exercises")
                    .font(.ui(15))
                    .foregroundStyle(DS.silver.opacity(0.35))
            )
            .font(.ui(15))
            .foregroundStyle(DS.silver)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .focused($searchFocused)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(DS.silver.opacity(0.3))
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(DS.surfaceDim)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(DS.silver.opacity(searchFocused ? 0.2 : 0.07), lineWidth: 1)
        )
        .animation(.easeOut(duration: 0.15), value: searchFocused)
    }

    /// Flat when every chip fits across, scrolling as on the phone when not.
    private var regularChips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chipButtons }
                .dsGutter()
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { chipButtons }
                    .dsGutter()
            }
        }
    }

    private var searchShortcut: some View {
        Button("Search") { searchFocused = true }
            .keyboardShortcut("f", modifiers: .command)
            .frame(width: 0, height: 0)
            .opacity(0)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }

    // MARK: Filter rail (wide)

    /// The chips and the level menu as one list down the leading side. It
    /// hugs its rows, and only scrolls when the window is too short for them.
    private var filterRail: some View {
        ViewThatFits(in: .vertical) {
            railContent
            ScrollView(showsIndicators: false) { railContent }
        }
        .dsPane()
        .padding(.bottom, 16)
    }

    private var railContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            railEyebrow("BROWSE")

            railRow(MuscleGroupName.all.title, count: count(in: .all), isOn: !savedOnly && !showsStretches && filter == .all) {
                GroupGlyph(group: .all, isOn: !savedOnly && !showsStretches && filter == .all)
            } action: {
                selectGroup(.all)
            }

            railRow(String(localized: "Saved"), count: savedCount, isOn: savedOnly) {
                Image(systemName: savedOnly ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(savedOnly ? 1 : 0.55))
            } action: {
                selectSaved()
            }

            // Without Pro: the lock and PRO in place of the count, and the
            // paywall on a tap.
            railRow(String(localized: "Stretch"), count: stretchCount, isOn: showsStretches,
                    locked: stretchLocked) {
                Image(systemName: "figure.flexibility")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(showsStretches ? 1 : 0.55))
            } action: {
                selectStretch()
            }

            ForEach(MuscleGroupName.allCases.filter { $0 != .all }) { group in
                let isOn = !savedOnly && !showsStretches && filter == group
                railRow(group.title, count: count(in: group), isOn: isOn) {
                    GroupGlyph(group: group, isOn: isOn)
                } action: {
                    selectGroup(group)
                }
            }

            railEyebrow("LEVEL")
                .padding(.top, 18)

            railRow(String(localized: "All levels"), count: count(at: nil), isOn: level == nil) {
                Circle()
                    .strokeBorder(DS.silver.opacity(level == nil ? 0.8 : 0.4), lineWidth: 1.2)
                    .frame(width: 9, height: 9)
            } action: {
                level = nil
            }

            ForEach(Difficulty.allCases, id: \.self) { option in
                railRow(option.title, count: count(at: option), isOn: level == option) {
                    Circle()
                        .fill(option.dotColor)
                        .frame(width: 8, height: 8)
                } action: {
                    level = option
                }
            }

            railEyebrow("EQUIPMENT")
                .padding(.top, 18)

            railRow(String(localized: "My equipment"), detail: gearSummary, isOn: false) {
                Image(systemName: "dumbbell")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(0.55))
            } action: {
                showGearSetup = true
            }

            ForEach(EquipmentStore.Mode.allCases) { option in
                railRow(option.title, detail: "", isOn: gear.mode == option) {
                    Image(systemName: option == .dim ? "circle.lefthalf.filled" : "eye.slash")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DS.silver.opacity(gear.mode == option ? 1 : 0.55))
                } action: {
                    gear.mode = option
                }
            }
        }
        .padding(10)
    }

    private func railEyebrow(_ text: String.LocalizationValue) -> some View {
        SectionEyebrow(text: text)
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)
    }

    /// A 44pt row: glyph, name, and what it would list. Selection is the tab
    /// bar's own silver wash, so the rail reads as navigation, not as a
    /// form.
    private func railRow<Glyph: View>(
        _ title: String, count: Int, isOn: Bool, locked: Bool = false,
        @ViewBuilder glyph: () -> Glyph,
        action: @escaping () -> Void
    ) -> some View {
        railRow(title, detail: "\(count)",
                accessibility: locked ? lockedLabel(title, count) : countLabel(title, count),
                isOn: isOn, locked: locked, glyph: glyph, action: action)
    }

    /// The same row with any short text on the trailing side (the equipment
    /// rows show the preset name, or nothing). `locked` puts the lock and
    /// PRO there instead (Stretch without Pro).
    private func railRow<Glyph: View>(
        _ title: String, detail: String, accessibility: String? = nil, isOn: Bool, locked: Bool = false,
        @ViewBuilder glyph: () -> Glyph,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { action() }
        } label: {
            HStack(spacing: 12) {
                glyph()
                    .frame(width: 20, height: 28)
                Text(title)
                    .font(.ui(15, isOn ? .semibold : .medium))
                    .foregroundStyle(isOn ? DS.silver : DS.silver.opacity(0.6))
                    .lineLimit(1)
                Spacer(minLength: 8)
                if locked {
                    ProLockBadge(size: 8.5)
                } else {
                    Text(detail)
                        .font(.mono(10.5, .semibold))
                        .trackingEm(0.04, size: 10.5)
                        .foregroundStyle(DS.silver.opacity(isOn ? 0.6 : 0.35))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background {
                if isOn {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DS.silver.opacity(0.09))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .accessibilityLabel(accessibility ?? L10n.labelList([title, detail]))
        .accessibilityHint(locked ? opensProHint : "")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Grid

    private var grid: some View {
        let parts = visibleParts
        let spacing: CGFloat = 16
        let inset = gridInsets
        let measured = gridWidth > 0 ? gridWidth : fallbackGridWidth
        let available = max(0, measured - inset.leading - inset.trailing)
        // Three across from an iPad mini up. Only a Split View narrower than
        // that drops to two, rather than squeezing three cards to ~140pt.
        let columns = layout.columnCount(fitting: available, minimum: DS.Layout.gridCardMin,
                                         spacing: spacing, range: 2...5)
        // Past 240pt the 400px thumbnails go soft, so the grid stops
        // growing there and leaves the rest of the row empty.
        let widest = CGFloat(columns) * DS.Layout.gridCardMax + CGFloat(columns - 1) * spacing

        return ScrollView(showsIndicators: false) {
            Group {
                if showsStretches {
                    LazyVStack(spacing: 10) {
                        ForEach(stretches) { stretch in
                            Button { play(stretch) } label: { StretchRow(stretch: stretch) }
                                .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: 640, alignment: .leading)
                } else if parts.ready.isEmpty && parts.missing.isEmpty {
                    emptyState
                } else {
                  VStack(alignment: .leading, spacing: 22) {
                    if showsFoundations {
                        FoundationsLibraryCard()
                            .frame(maxWidth: 560, alignment: .leading)
                    } else if showsGroupFoundations {
                        FoundationsGroupCard(group: filter)
                            .frame(maxWidth: 560, alignment: .leading)
                    }
                    LazyVGrid(columns: DS.flexibleColumns(columns, spacing: spacing),
                              alignment: .leading, spacing: 24) {
                        ForEach(parts.ready) { exercise in
                            card(exercise)
                        }
                        if !parts.missing.isEmpty {
                            Section {
                                ForEach(parts.missing) { exercise in
                                    card(exercise, dimmed: true)
                                }
                            } header: {
                                missingHeader
                            }
                        }
                    }
                    .frame(maxWidth: widest, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                  }
                }
            }
            .padding(inset)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
    }

    /// The rail's own gutter is outside the scroll view; the narrower layout
    /// pads the grid itself, so the scroll view (and a lifted card) runs to
    /// the screen edge.
    private var gridInsets: EdgeInsets {
        EdgeInsets(top: Self.liftRoom,
                   leading: layout.isWide ? Self.liftRoom : layout.gutter,
                   bottom: DS.Layout.logButtonFoot,
                   trailing: layout.gutter)
    }

    /// What the grid will measure, for the first pass before it has.
    private var fallbackGridWidth: CGFloat {
        let rail = layout.isWide ? Self.railWidth + layout.paneGap - Self.liftRoom + layout.gutter : 0
        return max(0, layout.containerWidth - rail)
    }

    private func card(_ exercise: Exercise, dimmed: Bool = false) -> some View {
        let isSaved = store.isSaved(exercise.name)
        let friends = FriendsTrainingService.shared.presence(for: exercise.name)
        // Its 3D trainer opens out of the card (`MotionKit`).
        return ZoomButton(id: exercise.id, cornerRadius: 20) {
            path.append(exercise)
        } label: {
            ExerciseCard(exercise: exercise, isSaved: isSaved, caution: store.safety.tag(for: exercise.name),
                         friends: friends)
                .opacity(dimmed ? 0.4 : 1)
                .overlay(alignment: .topLeading) {
                    if dimmed {
                        missingPill(exercise).padding(10)
                    }
                }
        }
        .buttonStyle(CardPressStyle())
        .accessibilityHint(dimmed ? missingHint(exercise) : "")
        .friendPresence(friends, size: 28)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contextMenu {
            Button {
                store.toggleSaved(exercise.name)
            } label: {
                Label(isSaved ? "Remove from Saved" : "Save", systemImage: isSaved ? "heart.slash" : "heart")
            }
            let inToday = store.isInToday(exercise.name)
            Button {
                store.addToToday(exerciseNamed: exercise.name)
            } label: {
                Label(inToday ? "In Today" : "Add to Today", systemImage: inToday ? "checkmark" : "plus")
            }
            .disabled(inToday)
        }
    }

    private var emptyState: some View {
        let savedHint = savedOnly && query.isEmpty
        return VStack(spacing: 14) {
            Image(systemName: savedHint ? "heart" : "magnifyingglass")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(DS.silver.opacity(0.3))
            Text(savedHint
                 ? "Tap the heart on any exercise to save it here."
                 : "No exercises match.")
                .font(.ui(15))
                .cssLineHeight(15, 1.45)
                .multilineTextAlignment(.center)
                .foregroundStyle(DS.silver.opacity(0.5))
                .frame(maxWidth: 320)
        }
        .frame(maxWidth: .infinity)
        // Centred a little above the middle of what the grid would fill.
        .containerRelativeFrame(.vertical) { height, _ in height * 0.8 }
    }
}

// MARK: - Card (iPad)

/// One exercise in the iPad grid: the render as a square tile, with what
/// the phone row puts in its meta line — 3D, saved, level — pinned to the
/// tile as glass. No chevron; the whole card opens the trainer.
struct ExerciseCard: View {
    var exercise: Exercise
    var isSaved = false
    /// "NOT ADVISED · KNEE" when the health answers rule it out.
    var caution: String? = nil
    /// Friends with this exercise in today's workout.
    var friends: [FriendPresence] = []

    private var hasModel: Bool { SampleData.model(for: exercise) != nil }

    private var tile: RoundedRectangle {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            thumbnail

            Text(exercise.name)
                .font(.ui(15.5, .semibold))
                .tracking(-0.15)
                .foregroundStyle(DS.silver)
                .multilineTextAlignment(.leading)
                // Two lines held for every card, so a row's names and meta
                // lines stay level.
                .lineLimit(2, reservesSpace: true)
                // The longest names need it on the narrowest cards.
                .minimumScaleFactor(0.85)
                .padding(.top, 12)

            // 10pt rather than the regular 10.5, so a muscle and its
            // equipment still fit across the narrowest card.
            MetaLine(text: exercise.localizedMeta, size: 10, em: 0.06)
                .lineLimit(1)
                .padding(.top, 5)
        }
        .frame(maxWidth: DS.Layout.gridCardMax, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var thumbnail: some View {
        tile
            .fill(DS.surfaceDim)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                RenderSlot(id: exercise.slotID)
                    .clipShape(tile)
            }
            .overlay {
                // Soft red until the base move's lesson is learned, soft
                // green for a few days after (`FoundationsProgress.mark`).
                if let mark = FoundationsProgress.shared.mark(forExercise: exercise.name) {
                    tile.strokeBorder(mark.border, lineWidth: 2)
                } else {
                    tile.strokeBorder(DS.silver.opacity(0.07), lineWidth: 1)
                }
            }
            .overlay(alignment: .topTrailing) {
                badges.padding(10)
            }
            .overlay(alignment: .topLeading) {
                FriendPresenceSlot(people: friends, size: 28).padding(8)
            }
            .overlay(alignment: .bottomLeading) {
                difficulty.padding(10)
            }
            .overlay(alignment: .bottomTrailing) {
                if let caution {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DS.silver.opacity(0.75))
                        .glassPill()
                        .padding(10)
                        .accessibilityLabel(caution)
                }
            }
            .dsHover(.lift, radius: 20)
    }

    @ViewBuilder
    private var badges: some View {
        // Keyed on the model, like the row's badge: it claims "3D".
        if hasModel || isSaved {
            HStack(spacing: 6) {
                if hasModel {
                    Text("3D")
                        .font(.mono(9, .semibold))
                        .trackingEm(0.10, size: 9)
                }
                if isSaved {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 9.5, weight: .semibold))
                        .accessibilityLabel("Saved")
                }
            }
            .foregroundStyle(DS.silver.opacity(0.75))
            .glassPill()
        }
    }

    private var difficulty: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(exercise.difficulty.dotColor)
                .frame(width: 5, height: 5)
            Text(exercise.difficulty.title.uppercased())
                .font(.mono(9, .semibold))
                .trackingEm(0.09, size: 9)
                .foregroundStyle(DS.silver.opacity(0.7))
        }
        .glassPill()
    }
}

private extension View {
    /// The capsule of glass a badge sits in over a card's render.
    func glassPill() -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Capsule().fill(DS.glass(0.72)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
    }
}

/// A card gives a little under the finger.
private struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// A body the size of a glyph with the group lit: the filter rail's icon
/// for each muscle group, drawn from the same map as the Muscles tab.
private struct GroupGlyph: View {
    var group: MuscleGroupName
    var isOn: Bool

    var body: some View {
        // "All" lights the whole figure, so it is lit softer to weigh no more
        // than a single group does.
        let color = group == .all
            ? DS.silver.opacity(isOn ? 0.6 : 0.35)
            : DS.silver.opacity(isOn ? 0.9 : 0.5)
        BodyMapCanvas(side: group.mapSide,
                      fills: Dictionary(group.mapRegions.map { ($0, color) }, uniquingKeysWith: { a, _ in a }),
                      lineWidth: 0.4)
            .frame(width: 26 * BodyMapCanvas.aspect, height: 26)
            .accessibilityHidden(true)
    }
}

private extension MuscleGroupName {
    /// The view a group's figure is drawn from: the back for Back, the front
    /// for the rest (Arms shows its biceps and forearms there).
    var mapSide: BodySide { self == .back ? .back : .front }

    /// What the figure lights; "All" is every muscle the front view shows
    /// (the card's figure adds the neck, `GroupFigure`).
    var mapRegions: [BodyRegion] {
        switch self {
        case .all:
            return BodyRegion.chestHeads + [.obliques, .abs, .biceps, .triceps, .trapezius, .deltoids,
                                            .adductors, .quadriceps, .tibialis, .calves, .forearm]
        case .chest: return BodyRegion.chestHeads
        case .back: return [.upperBack, .lats, .lowerBack, .trapezius]
        case .shoulders: return [.deltoids]
        case .arms: return [.biceps, .triceps, .forearm]
        case .legs: return [.quadriceps, .adductors, .tibialis, .calves]
        case .core: return [.abs, .obliques]
        }
    }
}

// MARK: - Group card (phone)

/// One card of the phone's group row: art on the studio ground the Muscles
/// tab's map stands on, then the name and its count. The chosen card wears a
/// 2pt ring in the foreground colour (selection is interaction: silver,
/// never the activation orange); the others a hairline.
private struct LibraryCard<Art: View>: View {
    var title: String
    /// Nil leaves the number off (Saved, with nothing saved yet).
    var count: Int?
    var isOn: Bool
    var width: CGFloat
    /// The row's one label size (`CardLabel.fittingSize`).
    var labelSize: CGFloat = CardLabel.size
    /// A lock and PRO over the art: a filter only Pro opens.
    var locked = false
    @ViewBuilder var art: Art

    private var card: RoundedRectangle {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
    }

    var body: some View {
        VStack(spacing: 0) {
            studio
                .padding([.horizontal, .top], 5)
            // The label has the card's width but `CardLabel.inset` either
            // side, not the art's 5.
            Text(CardLabel.text(title, count: count, size: labelSize))
                .lineLimit(1)
                // Only a count wider than the catalog's (other digits) can
                // outgrow the size the row was measured for.
                .minimumScaleFactor(0.9)
                .padding(.horizontal, CardLabel.inset)
                .frame(maxHeight: .infinity)
        }
        .frame(width: width, height: 124)
        .background(card.fill(DS.surface))
        .overlay(card.strokeBorder(isOn ? DS.silver : DS.silver.opacity(0.08), lineWidth: isOn ? 2 : 1))
        .contentShape(card)
    }

    /// The art on its ground, flattened into one layer: nothing in it moves,
    /// so scrolling the row never redraws it.
    private var studio: some View {
        ZStack {
            ViewportGround(inner: DS.viewportInner, outer: DS.viewportOuter,
                           rx: 0.55, ry: 0.75, cx: 0.5, cy: 0.45)
            art
        }
        .frame(height: 86)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .drawingGroup()
        .overlay(alignment: .top) {
            if locked {
                ProLockBadge()
                    .padding(.top, 6)
            }
        }
    }
}

/// A card's label, "Chest 52": the name in the foreground colour, its count
/// in grey, at one size for the whole row.
private enum CardLabel {
    /// Mockup A's: every card's name at about 12pt.
    static let size: CGFloat = 12
    /// Room either side of the label inside the card.
    static let inset: CGFloat = 3

    static func text(_ title: String, count: Int?, size: CGFloat) -> AttributedString {
        var name = AttributedString(title)
        name.font = .ui(size, .semibold)
        name.foregroundColor = DS.silver
        guard let count else { return name }
        var number = AttributedString(" " + count.formatted())
        number.font = .ui(size, .medium)
        number.foregroundColor = DS.silver.opacity(0.45)
        return name + number
    }

    /// `size`, or the size, a tenth of a point at a time, at which the
    /// widest of `labels` fits a card `cardWidth` wide (not under 10). On a
    /// 402pt phone "Shoulders 56" takes the English row to about 11.5; the
    /// Vietnamese labels fit at 12, and so does everything on a 375pt phone
    /// (three wider cards).
    static func fittingSize(_ labels: [(title: String, count: Int?)], cardWidth: CGFloat) -> CGFloat {
        let room = cardWidth - 2 * inset
        let widest = labels.map { width($0.title, count: $0.count) }.max() ?? 0
        guard widest > room, room > 0 else { return size }
        return max(10, (size * room / widest * 10).rounded(.down) / 10)
    }

    /// The label's width at `size`, as UIKit sets the same system fonts.
    private static func width(_ title: String, count: Int?) -> CGFloat {
        let text = NSMutableAttributedString(
            string: title, attributes: [.font: UIFont.systemFont(ofSize: size, weight: .semibold)])
        if let count {
            text.append(NSAttributedString(
                string: " " + count.formatted(), attributes: [.font: UIFont.systemFont(ofSize: size, weight: .medium)]))
        }
        return text.size().width.rounded(.up)
    }
}

/// A group's card art: one view of the body (`mapSide`), the group lit in the
/// orange the Muscles tab's map gives its hardest-worked groups and the 3D
/// models paint a worked muscle, everything else idle. "All" lights the
/// whole figure a step softer. Equatable, so a keystroke in the search, which
/// re-counts every card, doesn't redraw the figures.
private struct GroupFigure: View, Equatable {
    var group: MuscleGroupName

    var body: some View {
        let color = group == .all ? DS.activationSoft : DS.activation
        // "All" lights the neck as well, so the whole figure reads lit; the
        // rail's glyph keeps the regions it always had.
        let regions = group.mapRegions + (group == .all ? [.neck] : [])
        BodyMapCanvas(side: group.mapSide,
                      fills: Dictionary(regions.map { ($0, color) }, uniquingKeysWith: { a, _ in a }),
                      lineWidth: 0.5)
            .frame(width: 74 * BodyMapCanvas.aspect, height: 74)
            .accessibilityHidden(true)
    }
}

/// A small lock and PRO: on a filter only Pro opens (the stretches, Pro only
/// since 2026-11-30; PREMIUM before that day's change). The paywall's own
/// PRO capsule, in miniature.
private struct ProLockBadge: View {
    var size: CGFloat = 8

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "lock.fill")
                .font(.system(size: size - 0.5, weight: .bold))
            // The tier name stays as it is in every language, as on the
            // paywall.
            Text(String(localized: "PRO", comment: "Tag on a locked filter: needs MUSQ Pro"))
                .font(.mono(size, .semibold))
                .trackingEm(0.06, size: size)
                .lineLimit(1)
        }
        .foregroundStyle(DS.ink)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Capsule().fill(DS.silver))
        .accessibilityHidden(true)
    }
}

// MARK: - Row

struct ExerciseRow: View {
    var exercise: Exercise
    var isSaved = false
    /// "NOT ADVISED · KNEE" when the health answers rule it out.
    var caution: String? = nil
    /// Friends with this exercise in today's workout.
    var friends: [FriendPresence] = []


    var body: some View {
        HStack(spacing: 13) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.surfaceDim)
                .frame(width: 68, height: 68)
                .overlay(
                    RenderSlot(id: exercise.slotID)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                )
                .overlay {
                    // Soft red until the base move's lesson is learned, soft
                    // green for a few days after (`FoundationsProgress.mark`).
                    if let mark = FoundationsProgress.shared.mark(forExercise: exercise.name) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(mark.border, lineWidth: 2)
                    }
                }

            VStack(alignment: .leading, spacing: 0) {
                Text(exercise.name)
                    .font(.ui(15, .semibold))
                    .tracking(-0.1)
                    .foregroundStyle(DS.silver)

                MetaLine(text: exercise.localizedMeta, em: 0.06)
                    .padding(.top, 5)

                HStack(spacing: 6) {
                    Circle()
                        .fill(exercise.difficulty.dotColor)
                        .frame(width: 5, height: 5)
                    Text(exercise.difficulty.title.uppercased())
                        .font(.mono(9, .semibold))
                        .trackingEm(0.09, size: 9)
                        .foregroundStyle(DS.silver.opacity(0.5))

                    // Not in the design doc: marks which exercises ship a 3D
                    // model, so it is visible before tapping in. Keyed on the
                    // model, not on `hasTrainer` — the badge claims "3D", and
                    // an exercise can have its model before its coaching.
                    if SampleData.model(for: exercise) != nil {
                        Text("3D")
                            .font(.mono(8.5, .semibold))
                            .trackingEm(0.10, size: 8.5)
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(DS.silver.opacity(0.08))
                            )
                    }
                    if isSaved {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(DS.silver.opacity(0.6))
                            .accessibilityLabel("Saved")
                    }
                    if !friends.isEmpty {
                        // On this line, so the name keeps the row's width.
                        Spacer(minLength: 4)
                        FriendPresenceSlot(people: friends).padding(.vertical, -7).offset(x: 6)
                    }
                }
                .padding(.top, 8)

                if let caution {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 8, weight: .semibold))
                        Text(caution)
                            .font(.mono(8.5, .semibold))
                            .trackingEm(0.06, size: 8.5)
                    }
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .padding(.top, 6)
                }
            }
            // The whole width first: friends stand at the end of their line.
            .layoutPriority(1)

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DS.silver.opacity(0.28))
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) { Hairline(opacity: 0.06) }
    }
}

/// One stretch in the library: its tile, name, target muscle and hold.
struct StretchRow: View {
    var stretch: Stretch

    var body: some View {
        HStack(spacing: 13) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.surfaceDim)
                .frame(width: 68, height: 68)
                .overlay(
                    RenderSlot(id: stretch.tileID)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                )

            VStack(alignment: .leading, spacing: 0) {
                Text(stretch.name)
                    .font(.ui(15, .semibold))
                    .tracking(-0.1)
                    .foregroundStyle(DS.silver)

                Text(stretch.target)
                    .font(.mono(10.5, .semibold))
                    .textCase(.uppercase)
                    .trackingEm(0.06, size: 10.5)
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .padding(.top, 5)

                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .font(.system(size: 9, weight: .semibold))
                    Text(holdText)
                        .font(.mono(9, .semibold))
                        .trackingEm(0.09, size: 9)
                }
                .foregroundStyle(DS.silver.opacity(0.5))
                .padding(.top, 8)
            }

            Spacer(minLength: 8)

            Image(systemName: "play.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DS.silver.opacity(0.35))
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) { Hairline(opacity: 0.06) }
        .contentShape(Rectangle())
    }

    /// "30 S · EACH SIDE", or "30 S" for a centred hold.
    private var holdText: String {
        stretch.sides == .both
            ? String(localized: "\(stretch.seconds) S · EACH SIDE", comment: "Stretch row: hold time per side")
            : String(localized: "\(stretch.seconds) S", comment: "Stretch row: hold time")
    }
}
