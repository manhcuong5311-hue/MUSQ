//
//  WorkoutPlayerView.swift
//  GymWorkout
//
//  The workout player's screens (2026-12-24, the owner's pick: style C, and
//  A when the lifter is hidden). C: the lifter on the grey stage, one panel
//  under him that keeps its place and its shape for the whole workout: the
//  exercise, its sets, two numbers and the black button. Hidden, the same
//  things stand on a plain pale ground, larger. While resting only the upper
//  part changes, from the lifter to the clock.
//

import Combine
import SwiftUI

struct WorkoutPlayerView: View {
    let run: WorkoutRun

    @Environment(WorkoutStore.self) private var store
    @Environment(RestTimer.self) private var restTimer
    @Environment(TrainRouter.self) private var router
    @Environment(Paywall.self) private var paywall
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage(LifterChoice.storageKey) private var choice: LifterChoice = .brief
    /// What the small picture brings back after Hide.
    @AppStorage("workout.lifter.shown") private var shownChoice: LifterChoice = .brief
    @AppStorage(ModelLook.storageKey) private var look: ModelLook = .charcoal

    @State private var player = WorkoutPlayer.shared
    @State private var motion = LifterMotion()
    /// The small picture was tapped: the lifter comes back moving.
    @State private var wantsRep = false
    @State private var typing: Typing?
    /// The number keys pressed so far.
    @State private var typed = ""
    @State private var sheet: Sheet?
    /// The exercise Finish Exercise asks about.
    @State private var ending: WorkoutExercise?
    @State private var note: Note?
    /// The cover has slid up, or the technique page has gone again.
    @State private var isUp = false
    /// An iPad window too low for the lifter and for the plain screen.
    @State private var isShort = false

    enum Typing: Equatable { case weight, count }

    enum Sheet: Identifiable {
        case edit(WorkoutExercise)
        case choose(WorkoutExercise)

        var id: String {
            switch self {
            case .edit(let exercise): return "edit" + exercise.id.uuidString
            case .choose(let exercise): return "choose" + exercise.id.uuidString
            }
        }
    }

    /// A line under the header after a change that can be taken back.
    struct Note: Identifiable, Equatable {
        enum Undo: Equatable {
            case show(UUID)
            /// The exercise as it was, with the numbers entered.
            case swap(WorkoutExercise)
        }

        let id = UUID()
        var text: String
        var undo: Undo?
    }

    var body: some View {
        GeometryReader { geo in
            let place = WorkoutPlace(geo, typeSize: typeSize)
            screen(place)
                .frame(width: place.size.width, height: place.size.height)
                .onChange(of: onStage(place), initial: true) { _, state in setStage(state) }
                .onReceive(Self.strain) { _ in setStage(onStage(place)) }
                .onChange(of: place.isShort && (place.form != .side || choice == .hidden), initial: true) { isShort = $1 }
                .offset(x: -place.safe.leading, y: -place.safe.top)
        }
        .ignoresSafeArea(.keyboard)
        .background(WorkoutGround().ignoresSafeArea())
        // The clock and the battery in white over the grey stage. Only a
        // change made once the screen is there reaches the status bar.
        .toolbarColorScheme(!isUp || isPlain || run.phase == .finished || look == .highContrast ? nil : .dark, for: .navigationBar)
        .task {
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            isUp = true
        }
        .onDisappear { isUp = false }
        .modifier(events)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            // On the exercise it was opened for: a tick on the Lock Screen
            // can move the player on under it.
            case .edit(let exercise):
                TargetEditorSheet(exercise: exercise) { sets, reps in run.edit(exercise.id, sets: sets, reps: reps) }
            case .choose(let exercise):
                ExercisePickerView(group: exercise.group, title: String(localized: "Choose Another"),
                                   alreadyAdded: Set(run.exercises.map(\.exerciseName))) { swap(exercise.id, to: $0) }
            }
        }
        .confirmationDialog(endTitle, isPresented: Binding(get: { ending != nil }, set: { if !$0 { ending = nil } }),
                            titleVisibility: .visible, presenting: ending) { exercise in
            Button(String(localized: "Finish exercise", comment: "Button: ends an exercise with sets still undone")) {
                change { run.endExercise(exercise.id) }
            }
        }
        // Under the technique page its own shortcuts count.
        .background { if DS.isPad, !isCovered { Color.clear.dsBackShortcuts { close() } } }
        .accessibilityAction(.escape) { close() }
    }

    // MARK: - State

    private var exercise: WorkoutExercise? { run.current }
    private var isResting: Bool { restTimer.isVisible && run.phase == .sets }
    private var isHolding: Bool { run.clock.start != nil }

    private var model: SampleData.ExerciseModel? {
        exercise.flatMap { ExerciseCatalog.exercise(named: $0.exerciseName) }.flatMap(SampleData.model(for:))
    }

    /// Without a lifter: hidden, no room for one, or an exercise that has none.
    private var isPlain: Bool { choice == .hidden || isShort || (run.phase == .sets && model == nil) }

    private var cover: LifterMotion.Cover? {
        !router.path.isEmpty ? .page : sheet != nil || paywall.reason != nil ? .sheet : nil
    }

    private var isCovered: Bool { cover != nil }

    private var turn: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                              removal: .move(edge: .leading).combined(with: .opacity))
    }

    /// Every change of the screen goes through here, so all of it moves as one.
    private func change(_ body: () -> Void) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.36), body)
    }

    private func close() {
        closeKeys()
        run.commit()
        player.close()
    }

    // MARK: - The lifter

    /// The phone turns hot or cools down, or starts to save its battery.
    private static let strain = NotificationCenter.default
        .publisher(for: ProcessInfo.thermalStateDidChangeNotification)
        .merge(with: NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange))
        .receive(on: DispatchQueue.main)

    private struct OnStage: Equatable {
        /// Nil: nobody on stage, resting or finished or the plain screen.
        var key: String?
        var always = false
    }

    private func onStage(_ place: WorkoutPlace) -> OnStage {
        guard !isPlain, !isResting, run.phase == .sets, let model else { return OnStage() }
        return OnStage(key: LifterStage.key(model, look: look, size: place.stage.size, band: place.band),
                       always: choice == .always)
    }

    private func setStage(_ state: OnStage) {
        guard let key = state.key else {
            motion.leave()
            return
        }
        // Moving by itself is a comfort; a phone that is hot, or saving its
        // battery, gets the picture.
        let device = ProcessInfo.processInfo
        let moves = !reduceMotion && !device.isLowPowerModeEnabled
            && device.thermalState != .serious && device.thermalState != .critical
        motion.show(key, moves: moves, always: state.always && moves)
        if wantsRep {
            wantsRep = false
            motion.play(always: state.always && moves)
        }
    }

    private func hideLifter() {
        shownChoice = choice
        change { choice = .hidden }
    }

    private func showLifter() {
        wantsRep = true
        change { choice = shownChoice == .hidden ? .brief : shownChoice }
    }

    // MARK: - Screens

    private func screen(_ place: WorkoutPlace) -> some View {
        ZStack(alignment: .topLeading) {
            if run.phase == .finished {
                WorkoutFinish(run: run, place: place)
                    .transition(.opacity)
            } else if let exercise {
                if isShort {
                    // The panel's things, with nothing above them.
                    panel(exercise, place)
                        .frame(width: place.size.width, height: place.size.height, alignment: .bottom)
                } else if isPlain {
                    plain(exercise, place)
                        .transition(.opacity)
                } else {
                    staged(exercise, place)
                        .transition(.opacity)
                }
            }
            // In a low window the number keys need its place.
            if !isShort || typing == nil { header(place) }
            if let note {
                noteView(note)
                    .frame(maxWidth: 460)
                    .padding(.horizontal, place.gutter)
                    .frame(width: place.size.width)
                    .padding(.top, place.headerBottom + 10)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
    }

    /// C: the lifter, or the clock, above the panel.
    private func staged(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        ZStack(alignment: .topLeading) {
            stageGround(place)

            if isResting {
                restClock(diameter: place.restDiameter, isPlain: false)
                    .frame(width: place.restDiameter + WorkoutPlace.restSides)
                    .frame(width: place.stage.width, height: place.band.upperBound - place.band.lowerBound)
                    .offset(y: place.band.lowerBound - 4)
                    .transition(.opacity)
            } else if let model {
                LifterStage(exerciseName: exercise.exerciseName, model: model, motion: motion,
                            stageKey: LifterStage.key(model, look: look, size: place.stage.size, band: place.band),
                            isActive: !isCovered, band: place.band, size: place.stage.size)
                    .transition(.opacity)
                // Tall machines reach up behind the header: they fade into
                // the ground under it.
                stageGround(place)
                    .mask(alignment: .top) {
                        LinearGradient(stops: [.init(color: .black.opacity(0.92), location: 0),
                                               .init(color: .black.opacity(0.8), location: 0.7),
                                               .init(color: .clear, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: place.headerBottom + 30)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                // The number keys reach over them.
                if typing == nil {
                    lifterControls
                        .padding(.trailing, place.gutter)
                        .frame(width: place.stage.width, alignment: .trailing)
                        .offset(y: place.band.upperBound - 14 - 50)
                        .transition(.opacity)
                }
            }

            // The number keys close with a tap on the stage.
            if typing != nil {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: closeKeys)
                    .accessibilityHidden(true)
            }

            panel(exercise, place)
                .frame(width: place.size.width, height: place.size.height, alignment: place.panelAlignment)
        }
    }

    /// The grey studio floor, the same as behind the model everywhere else,
    /// a little darker under the header for its white letters.
    private func stageGround(_ place: WorkoutPlace) -> some View {
        ViewportGround(inner: look.groundInner, outer: look.groundOuter,
                       rx: DS.modelGroundSpot.rx, ry: DS.modelGroundSpot.ry,
                       cx: place.stage.width / 2 / place.size.width, cy: DS.modelGroundSpot.cy,
                       stop: DS.modelGroundSpot.stop)
            .frame(width: place.size.width, height: place.size.height)
            .overlay(alignment: .top) {
                if look != .highContrast {
                    // Eased, so no edge shows where it ends.
                    LinearGradient(stops: [.init(color: .black.opacity(0.28), location: 0),
                                           .init(color: .black.opacity(0.23), location: 0.35),
                                           .init(color: .black.opacity(0.12), location: 0.6),
                                           .init(color: .black.opacity(0.04), location: 0.82),
                                           .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: place.headerBottom + 130)
                }
            }
    }

    /// The panel: always there, always the same height but for the keys.
    private func panel(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        VStack(spacing: 0) {
            if typing != nil {
                keys(exercise, place)
                    .transition(.opacity)
            } else {
                ZStack {
                    panelSets(exercise, place)
                        .id(exercise.id)
                        .transition(turn)
                }
                goButton(height: place.goHeight)
                    .padding(.top, 12)
            }
        }
        .padding(.horizontal, WorkoutPlace.panelInset)
        .padding(.top, typing != nil ? 14 : 20)
        .padding(.bottom, place.panelFoot)
        .frame(width: place.panelWidth)
        .background { if !isShort { panelGround(place) } }
        .padding(place.form == .phone ? 0 : 24)
    }

    @ViewBuilder
    private func panelGround(_ place: WorkoutPlace) -> some View {
        if place.form == .phone {
            UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38, style: .continuous)
                .fill(WorkoutTone.panel)
        } else {
            RoundedRectangle(cornerRadius: 38, style: .continuous)
                .fill(WorkoutTone.panel)
                .shadow(color: .black.opacity(0.16), radius: 24, y: 8)
        }
    }

    private func panelSets(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        let many = exercise.sets.count > 4
        let size: CGFloat = many ? 36 : 42
        let spacing: CGFloat = many ? 6 : 8
        let circles = CGFloat(exercise.sets.count + 1) * size + CGFloat(exercise.sets.count) * spacing
        let isNext = isResting && run.isNewExercise
        // A button beside the circles keeps its width; they go under its edge.
        let hasPill = run.isCorrecting || (isNext && run.canDoLater) || (isShort && isResting)
        return VStack(spacing: 0) {
            Text(verbatim: exercise.exerciseName)
                .workoutFont(26, .bold)
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: place.nameHeight)
                .offset(y: isNext ? 4.5 + (place.scale - 1) * 6 : 0)
                .overlay(alignment: .topLeading) {
                    if isNext {
                        // It grows upwards from its foot, clear of the name.
                        Text(WorkoutWords.nextExercise)
                            .workoutFont(13, .semibold)
                            .foregroundStyle(ProgressTone.text2)
                            .fixedSize()
                            .frame(height: 5, alignment: .bottom)
                    }
                }
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 10) {
                setCircles(exercise, size: size, spacing: spacing, unit: nil)
                    .frame(maxWidth: hasPill ? circles : min(circles, place.contentWidth - 94))
                    .layoutPriority(1)
                Spacer(minLength: 0)
                trailing(exercise)
                    .layoutPriority(hasPill ? 2 : 0)
            }
            .frame(height: place.rowHeight)
            .padding(.top, 10)
            numbers(exercise, place)
                .frame(height: place.tileHeight)
                .padding(.top, 14)
        }
    }

    // MARK: - The plain screen

    /// A: the same things without the lifter, larger, on a pale ground.
    private func plain(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        let rows = plainRows(exercise)
        return ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    if isResting {
                        VStack(spacing: 16) {
                            restClock(diameter: place.plainRestDiameter(rows: rows), isPlain: true)
                                .frame(width: place.plainRestDiameter(rows: rows) + WorkoutPlace.restSides)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            restLine(exercise, place)
                        }
                        .transition(.opacity)
                    } else {
                        plainTop(exercise, place)
                            .id(exercise.id)
                            .transition(turn)
                    }
                }
                // It gives way before the numbers and the button move.
                .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                ZStack {
                    plainNumbers(exercise, place)
                        .id(exercise.id)
                        .transition(turn)
                }
                .padding(.top, 16)
                goButton(height: place.plainGoHeight)
                    .padding(.top, 14)
            }
            .padding(.top, place.headerBottom + 14)
            .padding(.bottom, place.plainFoot)
            .padding(.horizontal, WorkoutPlace.panelInset)
            .frame(width: place.plainWidth)
            // Read as one screen while the keys are up.
            .accessibilityHidden(typing != nil)

            if typing != nil {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: closeKeys)
                    .accessibilityHidden(true)
                keys(exercise, place)
                    .padding(.horizontal, WorkoutPlace.panelInset)
                    .padding(.top, 14)
                    .padding(.bottom, place.panelFoot)
                    .frame(width: place.plainWidth)
                    .background {
                        panelGround(place)
                            .shadow(color: .black.opacity(0.08), radius: 20, y: -4)
                    }
                    .padding(place.form == .phone ? 0 : 24)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: place.size.width, height: place.size.height)
    }

    /// How many rows of numbers there are: a hold has one, twice as high.
    private func plainRows(_ exercise: WorkoutExercise) -> Int { exercise.isTimed || run.hasWeight ? 2 : 1 }

    private func plainTop(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        let count = exercise.sets.count
        let spacing: CGFloat = count > 4 ? 10 : 15
        // As large as fit in a row; more than six scroll.
        let room = place.plainWidth - 2 * WorkoutPlace.panelInset - CGFloat(count) * spacing
        let size = max(42, min(count > 6 ? 44 : count > 4 ? 50 : 60, room / CGFloat(count + 1)))
        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: exercise.exerciseName)
                        .workoutFont(exercise.exerciseName.count > 20 ? 25 : 29, .bold)
                        .foregroundStyle(DS.silver)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    aim(exercise)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if model != nil { picture(exercise) }
            }
            Spacer(minLength: 12)
            setCircles(exercise, size: size, spacing: spacing, unit: store.unit)
                .frame(maxWidth: CGFloat(count + 1) * size + CGFloat(count) * spacing)
            // Room for what the done sets were, or to take a tick back.
            ZStack {
                if run.isCorrecting { untickButton(plate: WorkoutTone.row) }
            }
            .frame(height: 50)
            .padding(.top, 24)
            Spacer(minLength: 0)
        }
    }

    /// "8–10 reps · Last time 30 kg × 9", on two lines where one is too short.
    @ViewBuilder
    private func aim(_ exercise: WorkoutExercise) -> some View {
        let target = Text(verbatim: targetText(exercise)).foregroundStyle(ProgressTone.text2)
        Group {
            if let sets = lastTime {
                let last = Text(verbatim: "\(Self.lastTimeWords) ").foregroundStyle(ProgressTone.text2)
                    + Text(verbatim: sets).foregroundStyle(DS.silver).fontWeight(.semibold)
                ViewThatFits(in: .horizontal) {
                    (target + Text(verbatim: "  ·  ").foregroundStyle(ProgressTone.text2) + last).fixedSize()
                    VStack(alignment: .leading, spacing: 1) {
                        target
                        last
                    }
                }
            } else {
                target
            }
        }
        .workoutFont(17, .regular, digits: true)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    /// The exercise's picture; a tap brings the lifter back.
    private func picture(_ exercise: WorkoutExercise) -> some View {
        Button(action: showLifter) {
            RenderSlot(id: ExerciseCatalog.exercise(named: exercise.exerciseName)?.slotID ?? "")
                .frame(width: 84, height: 84)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DS.ink)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(DS.silver))
                        .offset(x: 5, y: 5)
                }
                .contentShape(Rectangle())
                .dsHover(.highlight, radius: 24)
        }
        .buttonStyle(WorkoutPress())
        .accessibilityLabel(String(localized: "Show the lifter", comment: "VoiceOver, workout player: brings the 3D lifter back behind the sets"))
    }

    @ViewBuilder
    private func plainNumbers(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        if run.target == nil {
            allDone(fill: WorkoutTone.row, height: plainRows(exercise) == 2 ? 2 * place.plainRowHeight + 10 : place.plainRowHeight)
        } else if let start = run.clock.start {
            WorkoutHoldClock(start: start, goal: run.count, fill: WorkoutTone.row, height: 2 * place.plainRowHeight + 10,
                             radius: 52, showsLeft: true)
        } else if exercise.isTimed {
            WorkoutNumberWide(number: countNumber(exercise), height: 2 * place.plainRowHeight + 10,
                              fill: WorkoutTone.row, keyFill: WorkoutTone.rowKey, radius: 52)
        } else {
            VStack(spacing: 10) {
                if run.hasWeight { WorkoutNumberRow(number: weightNumber, height: place.plainRowHeight) }
                WorkoutNumberRow(number: countNumber(exercise), height: place.plainRowHeight)
            }
        }
    }

    /// Over the rows while resting: the sets, or the exercise that comes next.
    @ViewBuilder
    private func restLine(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        ZStack {
            if run.isNewExercise, !run.isCorrecting {
                HStack(spacing: 12) {
                    RenderSlot(id: ExerciseCatalog.exercise(named: exercise.exerciseName)?.slotID ?? "")
                        .frame(width: 58, height: 58)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(WorkoutWords.nextExercise)
                            .workoutFont(15, .medium)
                            .foregroundStyle(ProgressTone.text2)
                            .lineLimit(1)
                        Text(verbatim: exercise.exerciseName)
                            .workoutFont(exercise.exerciseName.count > 16 ? 19 : 23, .bold)
                            .foregroundStyle(DS.silver)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if run.canDoLater { laterButton(plate: WorkoutTone.row, height: 50) }
                }
                .transition(.opacity)
            } else {
                HStack(spacing: 12) {
                    let count = exercise.sets.count
                    setCircles(exercise, size: 44, spacing: 10, unit: nil)
                        .frame(maxWidth: CGFloat(count + 1) * 44 + CGFloat(count) * 10)
                    if run.isCorrecting { untickButton(plate: WorkoutTone.row) }
                }
                .transition(.opacity)
            }
        }
        .frame(height: place.restLineHeight)
    }

    // MARK: - Pieces

    private func setCircles(_ exercise: WorkoutExercise, size: CGFloat, spacing: CGFloat, unit: WeightUnit?) -> some View {
        WorkoutSetCircles(exercise: exercise, targetID: run.target?.set.id, records: run.records,
                          size: size, spacing: spacing, unit: unit,
                          pick: { id in change { run.pick(id) } },
                          add: { change { run.addSet() } },
                          finish: { finishSet($0) },
                          untick: { id in change { run.untick(id) } },
                          delete: { id in change { run.deleteSet(id) } })
    }

    /// Beside the circles: what to aim for and what it was last time, or the
    /// one thing that can be done there now.
    @ViewBuilder
    private func trailing(_ exercise: WorkoutExercise) -> some View {
        if run.isCorrecting {
            untickButton(plate: WorkoutTone.tile)
        } else if isResting, run.isNewExercise, run.canDoLater {
            laterButton(plate: WorkoutTone.tile, height: 42)
        } else if isShort, isResting, let ends = restTimer.endsAt {
            WorkoutRestTime(ends: ends)
        } else {
            VStack(alignment: .trailing, spacing: 1) {
                // Beside many sets only the numbers: their words stand below.
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: targetText(exercise)).workoutFont(17, .medium, digits: true).fixedSize()
                    Text(verbatim: targetText(exercise)).workoutFont(14, .medium, digits: true).fixedSize()
                    Text(verbatim: exercise.setMeasure.label(exercise.repRange))
                        .workoutFont(17, .medium, digits: true)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .foregroundStyle(ProgressTone.text2)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(targetText(exercise))
                if let step = run.stepDue {
                    Button { change { run.takeStep() } } label: {
                        ViewThatFits(in: .horizontal) {
                            stepText(step).fixedSize()
                            (Text(Image(systemName: "arrow.up")) + Text(verbatim: " +\(store.unit.format(step))"))
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                        }
                        .workoutFont(13, .semibold, digits: true)
                        .foregroundStyle(DS.rhythmDue)
                        .contentShape(Rectangle().inset(by: -10))
                    }
                    .buttonStyle(WorkoutPress())
                    .accessibilityLabel(stepWords(step))
                } else if let last = lastTime {
                    ViewThatFits(in: .horizontal) {
                        Text(verbatim: "\(Self.lastTimeWords) \(last)").fixedSize()
                        (Text(Image(systemName: "clock.arrow.circlepath")) + Text(verbatim: " \(last)")).fixedSize()
                        Text(verbatim: last).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .workoutFont(13, .regular, digits: true)
                    .foregroundStyle(ProgressTone.text2)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Self.lastTimeWords), \(last)")
                }
            }
        }
    }

    private func stepText(_ step: Double) -> Text {
        Text(Image(systemName: "arrow.up")) + Text(verbatim: " " + stepWords(step))
    }

    private func stepWords(_ step: Double) -> String {
        String(localized: "Try +\(store.unit.format(step))",
               comment: "Chip on the set list: every set last time reached the top of the target, so add this much weight, e.g. Try +2.5 kg")
    }

    private func untickButton(plate: Color) -> some View {
        Button {
            if let id = run.target?.set.id { change { run.untick(id) } }
        } label: {
            pill(WorkoutWords.untick, plate: plate, height: 42)
        }
        .buttonStyle(WorkoutPress())
    }

    private func laterButton(plate: Color, height: CGFloat) -> some View {
        Button(action: doLater) { pill(WorkoutWords.doLater, plate: plate, height: height) }
            .buttonStyle(WorkoutPress())
    }

    private func pill(_ title: String, plate: Color, height: CGFloat) -> some View {
        Text(verbatim: title)
            .workoutFont(18, .semibold)
            .foregroundStyle(DS.silver)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 17)
            .frame(height: height)
            .background(Capsule().fill(plate))
            .contentShape(Capsule())
            .dsHover(.highlight)
    }

    @ViewBuilder
    private func numbers(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        if run.target == nil {
            allDone(fill: WorkoutTone.tile, height: place.tileHeight)
        } else if let start = run.clock.start {
            WorkoutHoldClock(start: start, goal: run.count, fill: WorkoutTone.tile, height: place.tileHeight)
        } else if !exercise.isTimed, run.hasWeight {
            HStack(spacing: 10) {
                WorkoutNumberTile(number: weightNumber, height: place.tileHeight)
                WorkoutNumberTile(number: countNumber(exercise), height: place.tileHeight)
            }
        } else {
            WorkoutNumberWide(number: countNumber(exercise), height: place.tileHeight)
        }
    }

    /// An exercise already done, looked at again.
    private func allDone(fill: Color, height: CGFloat) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(ProgressTone.reached)
                .accessibilityHidden(true)
            Text("All sets done")
                .foregroundStyle(DS.silver)
        }
        .workoutFont(22, .semibold)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(fill))
    }

    private var weightNumber: WorkoutNumber {
        let number = run.target?.number ?? 1
        let weight = run.weight
        return WorkoutNumber(
            value: weight.map { store.unit.number($0) } ?? "–",
            unit: store.unit.symbol,
            label: store.unit == .kg
                ? String(localized: "Set \(number) weight in kilograms")
                : String(localized: "Set \(number) weight in pounds"),
            spoken: weight.map { store.unit.format($0) } ?? String(localized: "No weight yet", comment: "VoiceOver: a set's weight, none entered"),
            canGoDown: (weight ?? 0) > 0,
            up: run.stepDue.map(stepWords),
            step: { way in withAnimation(.easeOut(duration: 0.12)) { run.stepWeight(Double(way)) } },
            type: { openKeys(.weight) })
    }

    private func countNumber(_ exercise: WorkoutExercise) -> WorkoutNumber {
        let number = run.target?.number ?? 1
        let count = run.count
        let phrase = String(localized: "\(count) reps", comment: "A set's reps, 0 or more: 1 rep, 10 reps")
        return WorkoutNumber(
            value: exercise.isTimed ? SetLogging.clock(count) : count.formatted(),
            unit: exercise.isTimed ? "" : WorkoutWords.unit(of: phrase, count: count),
            label: exercise.isTimed ? String(localized: "Set \(number) time") : String(localized: "Set \(number) reps"),
            spoken: exercise.isTimed ? SetMeasure.clock(count) : phrase,
            canGoDown: count > exercise.setMeasure.step,
            step: { way in withAnimation(.easeOut(duration: 0.12)) { run.stepCount(way) } },
            type: { openKeys(.count) })
    }

    private func openKeys(_ new: Typing) {
        typed = ""
        change { typing = new }
    }

    /// Done, or a tap beside the keys: takes what was typed.
    private func closeKeys() {
        guard let typing, let exercise else { return }
        if let number = WorkoutNumberPad.number(typed, kind: keysKind(typing, exercise)) {
            if typing == .weight { run.enter(weight: store.unit.toKilograms(number)) } else { run.enter(count: Int(number)) }
        }
        // The black button comes up under the thumb that pressed Done.
        run.markMoved()
        change { self.typing = nil }
    }

    private func keysKind(_ typing: Typing, _ exercise: WorkoutExercise) -> WorkoutNumberPad.Kind {
        typing == .weight ? .weight(store.unit) : exercise.isTimed ? .time : .reps
    }

    private func keys(_ exercise: WorkoutExercise, _ place: WorkoutPlace) -> some View {
        let number = typing == .weight ? weightNumber : countNumber(exercise)
        return WorkoutNumberPad(
            kind: keysKind(typing ?? .count, exercise),
            title: String(localized: "Set \(run.target?.number ?? 1)", comment: "One set of an exercise, by its number"),
            unit: number.unit, current: number.value, spoken: number.spoken,
            goHeight: place.goHeight, keyHeight: place.keyHeight, plate: WorkoutTone.tile,
            typed: $typed, done: closeKeys)
            .id(typing)
    }

    private func restClock(diameter: CGFloat, isPlain: Bool) -> some View {
        WorkoutRestClock(timer: restTimer, diameter: diameter, next: WorkoutWords.afterRest(set: run.nextNumber),
                         ink: isPlain ? DS.silver : stageInk,
                         faint: isPlain ? ProgressTone.text2 : stageInk.opacity(0.92),
                         track: isPlain ? ProgressTone.idle : stageInk.opacity(0.2),
                         plate: isPlain ? WorkoutTone.row : stagePlate,
                         inside: isPlain ? WorkoutTone.row : stagePlate,
                         showsSteps: typing == nil)
    }

    /// On the grey stage in white over darker plates, to be read in a bright
    /// gym; the high-contrast look's stage is pale.
    private var stageInk: Color { look == .highContrast ? Color(hex: 0x08090A) : .white }
    private var stagePlate: Color { look == .highContrast ? stageInk.opacity(0.1) : .black.opacity(0.3) }

    /// Play or pause, and Hide: always at the same place.
    private var lifterControls: some View {
        HStack(spacing: 10) {
            let moves = motion.phase == .moving || motion.phase == .loading
            Button {
                if moves { motion.pose(rewinds: false) } else { motion.play(always: choice == .always) }
            } label: {
                ZStack {
                    Circle().fill(stagePlate)
                    if motion.phase == .loading {
                        ProgressView().tint(stageInk).accessibilityHidden(true)
                    } else {
                        if let ends = motion.ends { LifterCountdown(ends: ends, length: motion.length, tint: stageInk) }
                        Image(systemName: moves ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(stageInk)
                    }
                }
                .frame(width: 50, height: 50)
                .contentShape(Circle())
                .dsHover(.highlight)
            }
            .disabled(motion.phase == .loading || motion.phase == .posing)
            .accessibilityLabel(moves ? "Pause" : "Play")
            Button(action: hideLifter) {
                Group {
                    // A long word would stand on the lifter's feet.
                    if Self.hideWord.count > 5 {
                        Image(systemName: "eye.slash.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 50)
                    } else {
                        Text(verbatim: Self.hideWord)
                            .workoutFont(18, .semibold)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 20)
                    }
                }
                .foregroundStyle(stageInk)
                .frame(height: 50)
                .background(Capsule().fill(stagePlate))
                .contentShape(Capsule())
                .dsHover(.highlight)
            }
            .accessibilityLabel(Self.hideWord)
            .accessibilityHint(String(localized: "Hides the lifter and makes the numbers larger", comment: "VoiceOver hint on Hide in the workout player"))
        }
        .buttonStyle(WorkoutPress())
    }

    // MARK: - Words

    private static let hideWord = String(localized: "Hide")

    private func targetText(_ exercise: WorkoutExercise) -> String {
        let range = exercise.setMeasure.label(exercise.repRange)
        return exercise.isTimed ? range
            : String(localized: "progress.sets.reps", defaultValue: "\(range) reps", comment: "Reps a set, a number or a range: 8–10 reps")
    }

    private static let lastTimeWords = String(localized: "Last time", comment: "Before last session's sets on the set list")

    /// Last time's set in the place of the one on screen.
    private var lastTime: String? {
        guard let exercise, let previous = run.previous, !previous.sets.isEmpty else { return nil }
        let index = (run.target?.number ?? exercise.sets.count) - 1
        guard let set = previous.set(at: index) ?? previous.sets.last else { return nil }
        return SetText.short(set, measure: exercise.setMeasure, unit: store.unit)
    }

    private var endTitle: String {
        let left = (ending ?? exercise).map { $0.sets.count - $0.completedSets.count } ?? 0
        return String(localized: "\(left) sets not done yet",
                      comment: "Asked by Complete Workout while sets are left, 1 or more: 1 set not done yet, 35 sets not done yet")
    }

    // MARK: - The black button

    private struct Go {
        var title: String
        var symbol: String?
        var action: () -> Void
    }

    private var go: Go {
        guard let target = run.target else {
            let isLast = !run.hasNext
            return Go(title: isLast ? String(localized: "Done") : WorkoutWords.nextExercise,
                      symbol: isLast ? "checkmark" : "arrow.right") { run.moveOn() }
        }
        let number = target.number
        if run.isCorrecting {
            return Go(title: String(localized: "Save Set \(number)", comment: "The big button of the workout player: a done set was opened to be corrected"),
                      symbol: "checkmark") { run.closeCorrection() }
        }
        // Before a hold the same press starts its clock: both arms are busy after it.
        if isResting, exercise?.isTimed != true {
            return Go(title: String(localized: "Start Now", comment: "The big button of the workout player while resting: ends the rest and goes on to the next set"),
                      symbol: "play.fill") {
                run.markMoved()
                restTimer.skip()
            }
        }
        if exercise?.isTimed == true, !isHolding {
            return Go(title: String(localized: "Start Set \(number)", comment: "The big button of the workout player for a timed hold: starts its clock"),
                      symbol: "play.fill") { run.startHold() }
        }
        return Go(title: String(localized: "Finish Set \(number)", comment: "The big button of the workout player: marks this set done"),
                  symbol: "checkmark") { run.finishSet() }
    }

    private func goButton(height: CGFloat) -> some View {
        let go = go
        return WorkoutGoButton(title: go.title, symbol: go.symbol, height: height) {
            // The second tap of a double tap isn't meant for the next screen.
            guard !run.justMoved else { return }
            change(go.action)
        }
        .disabled(run.isSettling)
        // The number keys' Done has it while they are up.
        .keyboardShortcut(isCovered || typing != nil ? nil : .defaultAction)
    }

    private func finishSet(_ id: UUID) { change { _ = run.finishSet(id) } }

    // MARK: - Header

    private func header(_ place: WorkoutPlace) -> some View {
        let onStage = !isPlain && run.phase == .sets
        let ink = onStage ? stageInk : DS.silver
        let plate = onStage ? stagePlate : WorkoutTone.row
        return HStack(spacing: 12) {
            Button(action: close) {
                WorkoutRoundLabel(symbol: "chevron.down", tint: ink, plate: plate, isRaised: !onStage)
            }
            .buttonStyle(WorkoutPress())
            .accessibilityLabel("Close")
            if run.phase == .sets, let exercise {
                Spacer(minLength: 0)
                VStack(spacing: 6) {
                    title(ink: ink)
                    WorkoutBars(exercises: run.exercises, track: onStage ? stageInk.opacity(0.28) : ProgressTone.idle)
                        .padding(.horizontal, 4)
                }
                .frame(maxWidth: 420)
                Spacer(minLength: 0)
                Menu {
                    options(exercise)
                } label: {
                    WorkoutRoundLabel(symbol: "ellipsis", tint: ink, plate: plate, isRaised: !onStage)
                }
                .buttonStyle(WorkoutPress())
                .accessibilityLabel("More options")
            } else {
                Spacer(minLength: 0)
                // A wrong tick on the last set is put right from here.
                if run.phase == .finished {
                    Menu {
                        exerciseList
                    } label: {
                        pill(String(localized: "Edit"), plate: plate, height: WorkoutPlace.headerHeight)
                            .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
                    }
                    .buttonStyle(WorkoutPress())
                }
            }
        }
        .frame(height: WorkoutPlace.headerHeight)
        .padding(.leading, place.headerLead)
        .padding(.trailing, place.gutter)
        .frame(width: place.size.width)
        .padding(.top, place.headerTop)
    }

    /// "Exercise 1/3", with the workout's exercises behind it.
    @ViewBuilder
    private func title(ink: Color) -> some View {
        let count = run.exercises.count
        if count > 1 {
            Menu {
                exerciseList
            } label: {
                titleLine(count, ink: ink)
            }
            .buttonStyle(.plain)
        } else {
            titleLine(count, ink: ink)
        }
    }

    private func titleLine(_ count: Int, ink: Color) -> some View {
        let index = (run.exercises.firstIndex { $0.id == run.exerciseID } ?? 0) + 1
        return HStack(spacing: 5) {
            Text("Exercise \(index)/\(count)", comment: "Workout player, over the bars: which of the workout's exercises is on screen, e.g. Exercise 1/3")
                .workoutFont(15, .semibold, digits: true)
                .lineLimit(1)
            if count > 1 {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .opacity(0.7)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(ink)
        .frame(minHeight: 24)
        .contentShape(Rectangle().inset(by: -10))
    }

    /// A check mark drawn as a plain picture: a menu calls a row with the
    /// symbol itself "selected".
    private static let doneMark: Image = {
        let symbol = UIImage(systemName: "checkmark.circle") ?? UIImage()
        let picture = UIGraphicsImageRenderer(size: symbol.size).image { _ in symbol.draw(at: .zero) }
        return Image(uiImage: picture.withRenderingMode(.alwaysTemplate))
    }()

    /// The workout's exercises; a tap goes to one, done or not.
    private var exerciseList: some View {
        ForEach(run.exercises) { exercise in
            let isShown = run.phase == .sets && exercise.id == run.exerciseID
            Button {
                guard !isShown else { return }
                closeKeys()
                change { run.show(exercise.id) }
            } label: {
                if isShown {
                    Label(exercise.exerciseName, systemImage: "arrowtriangle.right.fill")
                } else if !WorkoutRun.isOpen(exercise) {
                    Label { Text(verbatim: exercise.exerciseName) } icon: { Self.doneMark }
                } else {
                    // A mark on every row keeps the names in one line.
                    Label(exercise.exerciseName, systemImage: "circle")
                }
                Text(verbatim: "\(exercise.completedSets.count)/\(exercise.sets.count)")
            }
        }
    }

    @ViewBuilder
    private func options(_ exercise: WorkoutExercise) -> some View {
        Section {
            if run.canDoLater { Button(WorkoutWords.doLater, systemImage: "arrow.uturn.down", action: doLater) }
            if run.canSwap {
                Button(String(localized: "Swap for a Similar One", comment: "Workout player menu: another exercise for the same muscles in this one's place"),
                       systemImage: "arrow.triangle.2.circlepath", action: swapSimilar)
                Button("Choose Another", systemImage: "list.bullet") { open(.choose(exercise)) }
            }
        }
        Section {
            Button(exercise.isTimed ? "Edit Sets & Time" : "Edit Sets & Reps", systemImage: "slider.horizontal.3") { open(.edit(exercise)) }
            restMenu(exercise)
            if !exercise.isTimed, !run.hasWeight {
                Button(String(localized: "Add Weight", comment: "Workout player menu, a bodyweight lift: shows a weight beside its reps"),
                       systemImage: "scalemass") { change { run.addWeight() } }
            }
        }
        Section {
            if model != nil {
                Button(String(localized: "See the Technique in 3D", comment: "Workout player menu: opens the exercise's 3D page with its tips and mistakes"),
                       systemImage: "cube") { openTechnique(exercise) }
                Menu {
                    Picker(selection: Binding(get: { choice }, set: { setChoice($0) })) {
                        ForEach(LifterChoice.allCases) { Text(verbatim: $0.title).tag($0) }
                    } label: { EmptyView() }
                    .pickerStyle(.inline)
                } label: {
                    Label(String(localized: "Lifter", comment: "Workout player menu: how the 3D lifter behind the sets behaves"),
                          systemImage: "figure.strengthtraining.traditional")
                    Text(verbatim: choice.title)
                }
            }
        }
        Section {
            if WorkoutRun.isOpen(exercise) {
                Button(String(localized: "Finish exercise", comment: "Button: ends an exercise with sets still undone"),
                       systemImage: "flag") { ending = exercise }
            }
            if run.session?.hasCompletedSets == true {
                Button("Complete Workout", systemImage: "flag.checkered") { change { run.endWorkout() } }
            }
        }
    }

    private func restMenu(_ exercise: WorkoutExercise) -> some View {
        let name = exercise.exerciseName
        let picked = store.restChoice(forExerciseNamed: name)
        return Menu {
            Picker(selection: Binding(get: { picked }, set: { store.setRestChoice($0, forExerciseNamed: name) })) {
                ForEach(ExerciseRest.allCases) { option in
                    Text(option == .auto
                         ? String(localized: "Auto · \(SetLogging.clock(RestSetting.auto.seconds(after: exercise) ?? 0))",
                                  comment: "Rest choice: Auto, then the rest it gives this exercise")
                         : option.title)
                        .tag(Optional(option))
                }
            } label: { EmptyView() }
            .pickerStyle(.inline)
            if picked != nil {
                Button(String(localized: "Same as Settings (\(store.rest.title))",
                              comment: "Rest choice: follow the rest set in Settings, e.g. Auto or 1:30"),
                       systemImage: "arrow.uturn.backward") { store.setRestChoice(nil, forExerciseNamed: name) }
            }
        } label: {
            Label("Rest after each set", systemImage: "timer")
            Text(verbatim: store.restSeconds(after: exercise).map(SetLogging.clock) ?? RestSetting.off.title)
        }
    }

    // MARK: - Actions

    private func open(_ sheet: Sheet) {
        closeKeys()
        run.commit()
        self.sheet = sheet
    }

    private func openTechnique(_ exercise: WorkoutExercise) {
        closeKeys()
        run.commit()
        let page = TrainRoute.trainer(exerciseName: exercise.exerciseName)
        guard motion.makeWay() else {
            router.push(page)
            return
        }
        // Two models with the same body never load at once (`LifterMotion.load`).
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            router.push(page)
        }
    }

    private func setChoice(_ new: LifterChoice) {
        guard new != choice else { return }
        if new == .hidden { hideLifter() } else {
            wantsRep = choice == .hidden
            change { choice = new }
        }
    }

    private func doLater() {
        // The next exercise has the same button in the same place.
        guard !run.justMoved, let exercise else { return }
        closeKeys()
        change {
            run.doLater()
            note = Note(text: String(localized: "\(exercise.exerciseName) comes later", comment: "Note in the workout player after Do Later, with Undo: the exercise's name"),
                        undo: .show(exercise.id))
        }
    }

    private func swapSimilar() {
        guard let name = run.similar() else {
            change { note = Note(text: String(localized: "No other exercise like this to swap in yet.")) }
            return
        }
        if let id = exercise?.id { swap(id, to: name) }
    }

    private func swap(_ id: UUID, to name: String) {
        change {
            guard let old = run.swap(id, to: name) else { return }
            note = Note(text: String(localized: "Swapped for \(name)", comment: "An exercise name"), undo: .swap(old))
        }
    }

    private func undo(_ note: Note) {
        change {
            switch note.undo {
            case .show(let id): run.show(id)
            case .swap(let old): run.putBack(old)
            case nil: break
            }
            self.note = nil
        }
    }

    private func noteView(_ note: Note) -> some View {
        HStack(spacing: 10) {
            Text(verbatim: note.text)
                .workoutFont(16, .semibold)
                .lineLimit(3)
                .padding(.vertical, note.undo == nil ? 0 : 7)
            if note.undo != nil {
                Button { undo(note) } label: {
                    Text("Undo")
                        .workoutFont(16, .bold)
                        .fixedSize()
                        .padding(10)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WorkoutPress())
            }
        }
        .foregroundStyle(DS.ink)
        .padding(.leading, 18)
        .padding(.trailing, note.undo == nil ? 18 : 8)
        .padding(.vertical, note.undo == nil ? 12 : 3)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(DS.silver)
            .shadow(color: .black.opacity(0.18), radius: 14, y: 5))
        .accessibilityElement(children: .contain)
    }

    // MARK: - What happens by itself

    private struct Awake: Equatable {
        var exercise: WorkoutExercise?
        var rest: Date?
        var hold: Date?
        var isTyping: Bool
        /// Back in the app, the time starts again.
        var isActive: Bool
    }

    private var events: WorkoutEvents<Awake> {
        WorkoutEvents(run: run, motion: motion, note: $note, cover: cover,
                      awake: Awake(exercise: exercise, rest: restTimer.endsAt, hold: run.clock.start,
                                   isTyping: typing != nil, isActive: scenePhase == .active),
                      change: change) { typing = nil }
    }
}

/// Everything the player does without being asked, kept apart from how it
/// looks: following the store, ending a rest, the haptics, the screen's lock.
private struct WorkoutEvents<Awake: Equatable>: ViewModifier {
    let run: WorkoutRun
    let motion: LifterMotion
    @Binding var note: WorkoutPlayerView.Note?
    let cover: LifterMotion.Cover?
    /// Changes with every touch that matters.
    let awake: Awake
    let change: (() -> Void) -> Void
    let stopTyping: () -> Void

    @Environment(RestTimer.self) private var restTimer
    @Environment(\.scenePhase) private var scenePhase
    @State private var player = WorkoutPlayer.shared
    @State private var hasBegun = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard !hasBegun else { return }
                hasBegun = true
                run.begin()
            }
            // Ticked on the Lock Screen, changed by a sheet or by the player itself.
            .onChange(of: run.session) { _, session in
                guard session?.exercises.isEmpty == false else {
                    player.close()
                    return
                }
                change { run.catchUp() }
                player.touch()
            }
            .onChange(of: run.exerciseID, initial: true) { _, id in
                player.exerciseID = id
                stopTyping()
                guard hasBegun, let name = run.current?.exerciseName else { return }
                AccessibilityNotification.Announcement(name).post()
            }
            .onChange(of: run.target?.set.id) { stopTyping() }
            .onChange(of: restTimer.isVisible) { run.markMoved() }
            // The rest is over: a moment to read which set comes, then the set.
            .task(id: restTimer.finishedAt) {
                guard let over = restTimer.finishedAt else { return }
                if over.timeIntervalSinceNow > -1 {
                    AccessibilityNotification.Announcement(WorkoutWords.afterRest(set: run.nextNumber)).post()
                }
                do { try await Task.sleep(for: .seconds(max(0, 2 + over.timeIntervalSinceNow))) } catch { return }
                run.settle()
                change { restTimer.skip() }
            }
            .task(id: note?.id) {
                guard let shown = note else { return }
                AccessibilityNotification.Announcement(shown.text).post()
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                change { note = nil }
            }
            .onChange(of: cover, initial: true) { _, cover in motion.cover(by: cover) }
            .onChange(of: scenePhase) { _, phase in if phase != .active { run.commit() } }
            .sensoryFeedback(trigger: run.doneCount) { old, new in
                // A record's confetti brings its own.
                new > old && !ConfettiCenter.shared.isFresh ? .success : nil
            }
            // The screen stays on through a set and its rest, and goes dark
            // as usual five minutes after the last touch.
            .task(id: awake) {
                UIApplication.shared.isIdleTimerDisabled = true
                let rest = max(0, restTimer.endsAt?.timeIntervalSinceNow ?? 0)
                do { try await Task.sleep(for: .seconds(rest + 300)) } catch { return }
                UIApplication.shared.isIdleTimerDisabled = false
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

/// The ring round Pause: how much of the lifter's rep is left.
private struct LifterCountdown: View {
    let ends: Date
    let length: TimeInterval
    let tint: Color

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            Circle()
                .trim(from: 0, to: min(max(ends.timeIntervalSince(context.date) / max(length, 0.1), 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(1.5)
        }
        .accessibilityHidden(true)
    }
}

/// The pale green ground of the plain screen and of the end.
struct WorkoutGround: View {
    var isStrong = false

    var body: some View {
        LinearGradient(stops: [.init(color: isStrong ? Color(light: 0xCDEFD6, dark: 0x0F2416) : Color(light: 0xDDF4E2, dark: 0x0C1B11), location: 0),
                               .init(color: isStrong ? Color(light: 0xDDF4E3, dark: 0x0B1810) : Color(light: 0xEAF6ED, dark: 0x0A120D), location: 0.5),
                               .init(color: Color(light: 0xF5F6F7, dark: 0x08090A), location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }
}
