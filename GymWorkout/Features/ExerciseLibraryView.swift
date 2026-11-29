//
//  ExerciseLibraryView.swift
//  GymWorkout
//
//  Screen 1b — Exercise Library. The category filter is live, plus a Saved
//  filter for the exercises hearted in the 3D view, and a level filter under
//  the button top right. Every option shows how many exercises it would
//  list, and the list says how many it shows.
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
    @State private var filter: MuscleGroupName = .all
    /// Only exercises saved with the heart; replaces the category filter.
    @State private var savedOnly = false
    /// The stretches (2026-11-28 prototype) instead of the lifts; they live
    /// in `StretchCatalog`, not in the library's exercises.
    @State private var stretchOnly = false
    /// The stretch open in the player.
    @State private var playing: Stretch?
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

    /// The meta line in English and as shown, so a muscle or equipment
    /// typed in either language finds the exercise.
    private func matchesQuery(_ exercise: Exercise) -> Bool {
        query.isEmpty
            || exercise.name.localizedCaseInsensitiveContains(query)
            || exercise.meta.localizedCaseInsensitiveContains(query)
            || exercise.localizedMeta.localizedCaseInsensitiveContains(query)
    }

    private func count(in group: MuscleGroupName) -> Int {
        SampleData.exercises.filter { inGroup($0, group) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    private var savedCount: Int {
        SampleData.exercises.filter { store.isSaved($0.name) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    private func count(at level: Difficulty?) -> Int {
        SampleData.exercises.filter { inScope($0) && fits($0, level) && matchesQuery($0) && listed($0) }.count
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                DS.ink.ignoresSafeArea()

                if layout.isRegular {
                    regularPage
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("Exercises")
                                .font(.ui(28, .semibold))
                                .tracking(-0.7)
                                .foregroundStyle(DS.silver)
                            Spacer()
                            levelMenu(diameter: 34)
                        }
                        .padding(.horizontal, DS.Metric.gutter)

                        searchField.padding(.top, 16)

                        filterChips.padding(.top, 14)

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
        .fullScreenCover(item: $playing) { stretch in
            StretchPlayerView(stretch: stretch)
        }
        .onAppear {
            // The first open of the tab asks what gear the user has.
            if !gear.hasChosen { showGearSetup = true }
        }
        .onChange(of: showGearSetup) { _, shown in
            // Swiped away the first time: keep every lift (full gym) and
            // don't ask again — My equipment is in the filter menu.
            if !shown && !gear.hasChosen { gear.hasChosen = true }
        }
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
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
            .focused($searchFocused)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(DS.surfaceDim)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(DS.silver.opacity(0.07), lineWidth: 1)
        )
        .padding(.horizontal, DS.Metric.gutter)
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
            Text(count == 1 ? "1 exercise" : "\(count) exercises")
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
        if stretchOnly {
            let n = stretches.count
            return n == 1 ? String(localized: "1 STRETCH")
                : String(localized: "\(n) STRETCHES", comment: "Exercise library count when the Stretch chip is on")
        }
        let parts = visibleParts
        let shown = parts.ready.count
        if !parts.missing.isEmpty {
            return String(localized: "\(shown) SHOWN · \(parts.missing.count) DIMMED",
                          comment: "Exercise library count: lifts the user's gear allows, and lifts dimmed for missing gear")
        }
        let hidden = hiddenCount
        let base = shown == 1 ? String(localized: "1 EXERCISE") : String(localized: "\(shown) EXERCISES")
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

    private func missingHint(_ exercise: Exercise) -> String {
        let names = gear.missing(for: exercise).map(\.title).joined(separator: ", ")
        return String(localized: "Needs \(names)", comment: "VoiceOver: equipment a dimmed exercise needs")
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

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                chipButtons
            }
            .padding(.horizontal, DS.Metric.gutter)
        }
    }

    /// All, Saved, then the groups, each with what it would list.
    @ViewBuilder
    private var chipButtons: some View {
        ForEach(MuscleGroupName.allCases) { group in
            FilterChip(title: "\(group.title) · \(count(in: group))",
                       selected: !savedOnly && !stretchOnly && group == filter) {
                withAnimation(.easeOut(duration: 0.18)) {
                    savedOnly = false
                    stretchOnly = false
                    filter = group
                }
            }
            if group == .all {
                FilterChip(title: store.saved.isEmpty ? "Saved" : "Saved · \(savedCount)",
                           selected: savedOnly) {
                    withAnimation(.easeOut(duration: 0.18)) { savedOnly = true; stretchOnly = false }
                }
                FilterChip(title: "Stretch · \(StretchCatalog.all.count)", selected: stretchOnly) {
                    withAnimation(.easeOut(duration: 0.18)) { stretchOnly = true; savedOnly = false }
                }
            }
        }
    }

    // MARK: - Results

    @ViewBuilder
    private var list: some View {
        if stretchOnly {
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
                            Button { playing = stretch } label: { StretchRow(stretch: stretch) }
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
    }

    private var stretches: [Stretch] {
        StretchCatalog.all.filter {
            query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
                || String(localized: $0.target).localizedCaseInsensitiveContains(query)
        }
    }

    private var liftList: some View {
        ScrollView(showsIndicators: false) {
            let parts = visibleParts
            LazyVStack(spacing: 10) {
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
    }

    /// A phone row; a dimmed one still opens, so the lift can be studied.
    private func row(_ exercise: Exercise, dimmed: Bool) -> some View {
        // Its 3D trainer opens out of the row (`MotionKit`).
        ZoomButton(id: exercise.id, cornerRadius: 14) {
            path.append(exercise)
        } label: {
            ExerciseRow(exercise: exercise, isSaved: store.isSaved(exercise.name),
                        caution: store.safety.tag(for: exercise.name))
                .opacity(dimmed ? 0.4 : 1)
                .overlay(alignment: .bottomTrailing) {
                    if dimmed {
                        missingPill(exercise).padding(.bottom, 14)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityHint(dimmed ? missingHint(exercise) : "")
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

            railRow(MuscleGroupName.all.title, count: count(in: .all), isOn: !savedOnly && !stretchOnly && filter == .all) {
                GroupGlyph(group: .all, isOn: !savedOnly && !stretchOnly && filter == .all)
            } action: {
                savedOnly = false
                stretchOnly = false
                filter = .all
            }

            railRow(String(localized: "Saved"), count: savedCount, isOn: savedOnly) {
                Image(systemName: savedOnly ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(savedOnly ? 1 : 0.55))
            } action: {
                savedOnly = true
                stretchOnly = false
            }

            railRow(String(localized: "Stretch"), count: StretchCatalog.all.count, isOn: stretchOnly) {
                Image(systemName: "figure.flexibility")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(stretchOnly ? 1 : 0.55))
            } action: {
                stretchOnly = true
                savedOnly = false
            }

            ForEach(MuscleGroupName.allCases.filter { $0 != .all }) { group in
                let isOn = !savedOnly && !stretchOnly && filter == group
                railRow(group.title, count: count(in: group), isOn: isOn) {
                    GroupGlyph(group: group, isOn: isOn)
                } action: {
                    savedOnly = false
                    stretchOnly = false
                    filter = group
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
        _ title: String, count: Int, isOn: Bool,
        @ViewBuilder glyph: () -> Glyph,
        action: @escaping () -> Void
    ) -> some View {
        railRow(title, detail: "\(count)",
                accessibility: count == 1 ? String(localized: "\(title), 1 exercise")
                                          : String(localized: "\(title), \(count) exercises"),
                isOn: isOn, glyph: glyph, action: action)
    }

    /// The same row with any short text on the trailing side (the equipment
    /// rows show the preset name, or nothing).
    private func railRow<Glyph: View>(
        _ title: String, detail: String, accessibility: String? = nil, isOn: Bool,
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
                Text(detail)
                    .font(.mono(10.5, .semibold))
                    .trackingEm(0.04, size: 10.5)
                    .foregroundStyle(DS.silver.opacity(isOn ? 0.6 : 0.35))
                    .lineLimit(1)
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
        .accessibilityLabel(accessibility ?? (detail.isEmpty ? title : "\(title), \(detail)"))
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
                if stretchOnly {
                    LazyVStack(spacing: 10) {
                        ForEach(stretches) { stretch in
                            Button { playing = stretch } label: { StretchRow(stretch: stretch) }
                                .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: 640, alignment: .leading)
                } else if parts.ready.isEmpty && parts.missing.isEmpty {
                    emptyState
                } else {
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
                   bottom: 28,
                   trailing: layout.gutter)
    }

    /// What the grid will measure, for the first pass before it has.
    private var fallbackGridWidth: CGFloat {
        let rail = layout.isWide ? Self.railWidth + layout.paneGap - Self.liftRoom + layout.gutter : 0
        return max(0, layout.containerWidth - rail)
    }

    private func card(_ exercise: Exercise, dimmed: Bool = false) -> some View {
        let isSaved = store.isSaved(exercise.name)
        // Its 3D trainer opens out of the card (`MotionKit`).
        return ZoomButton(id: exercise.id, cornerRadius: 20) {
            path.append(exercise)
        } label: {
            ExerciseCard(exercise: exercise, isSaved: isSaved, caution: store.safety.tag(for: exercise.name))
                .opacity(dimmed ? 0.4 : 1)
                .overlay(alignment: .topLeading) {
                    if dimmed {
                        missingPill(exercise).padding(10)
                    }
                }
        }
        .buttonStyle(CardPressStyle())
        .accessibilityHint(dimmed ? missingHint(exercise) : "")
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
                tile.strokeBorder(DS.silver.opacity(0.07), lineWidth: 1)
            }
            .overlay(alignment: .topTrailing) {
                badges.padding(10)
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
        BodyMapCanvas(side: group == .back ? .back : .front,
                      fills: Dictionary(regions.map { ($0, color) }, uniquingKeysWith: { a, _ in a }),
                      lineWidth: 0.4)
            .frame(width: 26 * BodyMapCanvas.aspect, height: 26)
            .accessibilityHidden(true)
    }

    private var regions: [BodyRegion] {
        switch group {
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

// MARK: - Row

struct ExerciseRow: View {
    var exercise: Exercise
    var isSaved = false
    /// "NOT ADVISED · KNEE" when the health answers rule it out.
    var caution: String? = nil

    var body: some View {
        HStack(spacing: 13) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.surfaceDim)
                .frame(width: 68, height: 68)
                .overlay(
                    RenderSlot(id: exercise.slotID)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                )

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
