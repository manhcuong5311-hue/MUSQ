//
//  LifterStage.swift
//  GymWorkout
//
//  The lifter behind the workout player (2026-12-24, the owner: "có thể để
//  model chạy nền hoặc ẩn … thường cho chạy 1 tí rồi ẩn được rồi vì nó nóng
//  máy và tốn pin"). The model shows one rep, goes back to its first frame
//  and is then replaced by a picture of itself: a paused 3D scene still
//  draws sixty times a second, a picture costs nothing. Play brings the
//  model back in the picture's place; resting and hidden, there is neither.
//

import RealityKit
import SwiftUI

/// What the member chose for the lifter, kept for every workout.
enum LifterChoice: String, CaseIterable, Identifiable {
    /// One rep when an exercise opens, then still.
    case brief
    /// Moving for as long as a set is on screen.
    case always
    /// Not there: the plain screen with the bigger numbers.
    case hidden

    static let storageKey = "workout.lifter"
    var id: String { rawValue }

    var title: String {
        switch self {
        case .brief: return String(localized: "Moves, then stands still", comment: "Workout player, the 3D lifter behind the sets: shows one rep, then stops")
        case .always: return String(localized: "Keeps moving", comment: "Workout player, the 3D lifter behind the sets")
        case .hidden: return String(localized: "workout.lifter.hidden", defaultValue: "Hidden", comment: "Workout player, the 3D lifter behind the sets is not shown")
        }
    }
}

/// Where the lifter is: moving, on the way, or a picture. Owned by the
/// player, so a lifter that has shown its rep stays still for the exercise's
/// other sets.
@Observable
final class LifterMotion {
    enum Phase {
        /// A picture, or nothing yet.
        case still
        /// The model loads, its picture in front when there is one.
        case loading
        case moving
        /// Stopped, its picture being taken.
        case posing
        /// Stopped, and no picture could be taken: the paused model stays.
        case frozen
    }

    /// What stands over the stage.
    enum Cover {
        /// A sheet: the stage is still drawn behind it.
        case sheet
        /// The technique page: the stage is off screen, and that page has the
        /// same body on its own.
        case page
    }

    private(set) var phase = Phase.still
    @ObservationIgnored private var cover: Cover?
    /// What was left of the rep when the technique page opened.
    @ObservationIgnored private var left: TimeInterval?
    /// A sheet came over a rep not seen yet: it follows once the sheet has
    /// gone, for good when true.
    @ObservationIgnored private var owed: Bool?
    /// What is on stage: the exercise, its look and the stage's size.
    private(set) var key = ""
    /// When the rep on screen is over; nil while it keeps moving.
    private(set) var ends: Date?
    private(set) var length: TimeInterval = LifterMotion.rep
    /// The viewer's turn, kept from model to picture and back.
    var yaw: Double = 0
    /// The model is in the view tree.
    private(set) var isLive = false
    /// Stops at the clip's first frame, or right where it is.
    private(set) var rewinds = true

    private var pictures: [(key: String, image: UIImage)] = []
    @ObservationIgnored private var changing: Task<Void, Never>?
    /// The model before has just gone and the next one waits a moment.
    @ObservationIgnored private var isWaiting = false

    /// One rep: 533 of the 549 clips last this long, so the lifter stops
    /// where the next rep would begin.
    static let rep: TimeInterval = 7.96
    /// After a turn by hand, at least this much longer.
    private static let afterTurn: TimeInterval = 4

    var picture: UIImage? { pictures.last { $0.key == key }?.image }

    /// Puts an exercise on stage: moving until its rep has been seen, or for
    /// good; else its picture. Without `moves` (Reduce Motion, a phone saving
    /// its battery) the model only comes to have its picture taken.
    func show(_ key: String, moves: Bool, always: Bool) {
        if key != self.key {
            self.key = key
            yaw = 0
            owed = nil
            hasRetried = false
        } else if isLive || isWaiting, phase != .still {
            // On stage or on its way: a new choice only changes how long it moves.
            switch phase {
            case .loading: wanted = always ? nil : moves ? Self.rep : 0
            case .moving: play(always: always)
            default: if always { load(for: nil) }
            }
            return
        }
        if always {
            load(for: nil)
        } else if picture == nil {
            load(for: moves ? Self.rep : 0)
        } else {
            leave()
        }
    }

    /// The lifter moves again.
    func play(always: Bool) {
        let wanted = always ? nil : Self.rep
        switch phase {
        case .loading:
            self.wanted = wanted
        case .moving:
            length = Self.rep
            ends = always ? nil : ends ?? Date().addingTimeInterval(Self.rep)
        case .still, .posing, .frozen:
            load(for: wanted)
        }
    }

    func cover(by new: Cover?) {
        guard new != cover else { return }
        let old = cover
        cover = new
        switch new {
        case .sheet:
            // Even paused, the model would be drawn behind the sheet for as
            // long as it is open: its picture takes over.
            guard phase == .moving else { return }
            if (ends?.timeIntervalSinceNow ?? Self.rep) > Self.rep / 2 { owed = ends == nil }
            pose(rewinds: true)
        case .page:
            guard phase == .moving else { return }
            left = ends.map { max(0.5, $0.timeIntervalSinceNow) }
            ends = nil
        case nil:
            if phase == .still { isLive = false }
            if let owed {
                self.owed = nil
                play(always: owed)
            } else if old == .page, phase == .loading {
                // Off screen a model stops loading. It starts again once the
                // page's own has gone.
                load(for: wanted, after: 0.8)
            } else if let left, phase == .moving {
                ends = Date().addingTimeInterval(left)
            }
            left = nil
        }
    }

    /// The technique page is about to open: a model that still loads, or is
    /// just leaving, goes off the stage first. True when there was one, and
    /// the page gives it a moment.
    func makeWay() -> Bool {
        guard isLive, phase == .loading || phase == .still else { return false }
        changing?.cancel()
        // One on its way comes back once the page has closed.
        isWaiting = phase == .loading
        isLive = false
        return true
    }

    /// The model never came: its picture stays, or the empty stage.
    func giveUp() {
        guard phase == .loading, cover != .page else { return }
        leave()
    }

    /// Nothing on stage: a rest, or the plain screen.
    func leave() {
        changing?.cancel()
        isWaiting = false
        isLive = false
        ends = nil
        left = nil
        owed = nil
        phase = .still
    }

    /// How long the model on its way will move; nil for good.
    @ObservationIgnored private var wanted: TimeInterval?
    /// When the player opened. It slides up for half a second, and a model
    /// loaded meanwhile would make it stutter.
    @ObservationIgnored private let opened = Date()

    private func load(for length: TimeInterval?, after pause: TimeInterval = 0.25) {
        changing?.cancel()
        wanted = length
        ends = nil
        phase = .loading
        let slide = 0.5 + opened.timeIntervalSinceNow
        let pause = max(pause, slide)
        guard isLive || isWaiting || slide > 0 || cover == .page else {
            isLive = true
            return
        }
        // Every lifter shares one body file: a scene released while the next
        // one loads can leave its meshes undrawn, so the old one goes first.
        // One asked for meanwhile (an iPad window being resized) waits again.
        isLive = false
        isWaiting = true
        // Under the technique page nothing loads; its closing asks again.
        guard cover != .page else { return }
        changing = Task {
            do { try await Task.sleep(for: .seconds(pause)) } catch { return }
            isWaiting = false
            isLive = true
        }
    }

    /// The model is framed and shows.
    func ready() {
        guard phase == .loading else { return }
        phase = .moving
        length = wanted ?? Self.rep
        switch cover {
        case nil:
            ends = wanted.map { Date().addingTimeInterval(max($0, 0.1)) }
        case .page:
            left = wanted.map { max($0, 0.5) }
        case .sheet:
            // Only its picture for now.
            if wanted != 0 { owed = wanted == nil }
            length = 0
            pose(rewinds: true)
        }
    }

    /// Turned by hand while it moves: it goes on a little.
    func turned() {
        guard phase == .moving, let ends, ends.timeIntervalSinceNow < Self.afterTurn - 1 else { return }
        self.ends = Date().addingTimeInterval(Self.afterTurn)
    }

    /// Stops it: at the end of its rep, or on the member's press, where it is.
    func pose(rewinds: Bool) {
        guard phase == .moving else { return }
        self.rewinds = rewinds
        ends = nil
        phase = .posing
    }

    /// Nothing of it was drawn after all: it loads once more.
    func cameUpEmpty() {
        guard phase == .moving, !hasRetried else { return }
        hasRetried = true
        load(for: wanted)
    }

    @ObservationIgnored private var hasRetried = false

    /// Its picture, or nil when none could be taken.
    func pictured(_ image: UIImage?) {
        guard phase == .posing else { return }
        guard let image else {
            if hasRetried {
                phase = .frozen
            } else {
                hasRetried = true
                load(for: 0)
            }
            return
        }
        pictures.removeAll { $0.key == key }
        pictures.append((key, image))
        // The exercise on screen and the one before it.
        pictures = pictures.suffix(2)
        phase = .still
        // The model goes once the picture stands in front of it.
        changing?.cancel()
        changing = Task {
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
            // The technique page loads its own body now: it goes afterwards.
            guard cover != .page else { return }
            isLive = false
        }
    }
}

/// The lifter over the stage's ground, standing in `band` of a stage `size`.
struct LifterStage: View {
    let exerciseName: String
    let model: SampleData.ExerciseModel
    let motion: LifterMotion
    /// What this view would have on stage: the motion follows a moment later.
    let stageKey: String
    /// Not covered: a page or a sheet over the player pauses the model.
    var isActive = true
    /// From the header's foot to the top of what covers the stage below.
    let band: ClosedRange<CGFloat>
    let size: CGSize

    @AppStorage(ModelLook.storageKey) private var look: ModelLook = .charcoal
    @Environment(\.scenePhase) private var scenePhase
    @State private var camera = StageCamera()
    @State private var turnedFrom: Double?

    /// The model, its colour and its place: a picture only fits all three.
    static func key(_ model: SampleData.ExerciseModel, look: ModelLook, size: CGSize, band: ClosedRange<CGFloat>) -> String {
        "\(model.resource)|\(look.rawValue)|\(Int(size.width))×\(Int(size.height))|\(Int(band.lowerBound))-\(Int(band.upperBound))"
    }

    var body: some View {
        ZStack {
            if motion.isLive, motion.key == stageKey {
                USDZViewport(resource: model.resource, framing: framing, speed: model.speed,
                             externalYaw: motion.yaw, look: look,
                             isActive: isActive && (motion.phase == .loading || motion.phase == .moving),
                             onReady: motion.ready, onFailed: motion.giveUp,
                             rewindsWhenPaused: motion.phase == .posing && motion.rewinds, showsLoading: false)
                    .background(StageMarker(camera: camera))
                    .transition(.identity)
            }
            // In front of the model while it loads, and instead of it once
            // it stands still.
            if let picture = motion.picture, motion.key == stageKey, motion.phase == .still || motion.phase == .loading {
                Image(uiImage: picture)
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .transition(.asymmetric(insertion: .identity,
                                            removal: .opacity.animation(.easeOut(duration: 0.25).delay(0.2))))
            } else if motion.phase == .loading {
                ModelLoadingFigure()
                    .frame(height: (band.upperBound - band.lowerBound) * 1.1)
                    .frame(maxWidth: 380)
                    .position(x: size.width / 2, y: band.lowerBound + (band.upperBound - band.lowerBound) * 0.48)
                    .transition(.opacity)
            }
        }
        .frame(width: size.width, height: size.height)
        .id(motion.key)
        .contentShape(Rectangle())
        .onTapGesture { if motion.phase == .still { motion.play(always: false) } }
        .gesture(turn)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "\(exerciseName), 3D model", comment: "VoiceOver: the lifter doing an exercise behind the workout player; the value is the exercise's name"))
        .accessibilityAddTraits(.isImage)
        .task(id: motion.ends) {
            guard let ends = motion.ends else { return }
            do { try await Task.sleep(for: .seconds(max(0, ends.timeIntervalSinceNow))) } catch { return }
            motion.pose(rewinds: true)
        }
        // The net under `LifterMotion.load`: an empty stage would look broken.
        .task(id: motion.phase == .moving && isActive && scenePhase == .active) {
            guard motion.phase == .moving, isActive, scenePhase == .active else { return }
            do { try await Task.sleep(for: .milliseconds(600)) } catch { return }
            let isEmpty = await camera.isEmpty()
            guard isEmpty, !Task.isCancelled else { return }
            motion.cameUpEmpty()
        }
        // Counted for each exercise, and only while the app is in front.
        .task(id: motion.phase == .loading && scenePhase == .active ? motion.key : nil) {
            guard motion.phase == .loading, scenePhase == .active else { return }
            do { try await Task.sleep(for: .seconds(25)) } catch { return }
            motion.giveUp()
        }
        .task(id: motion.phase == .posing && scenePhase == .active) {
            guard motion.phase == .posing, scenePhase == .active else { return }
            // The paused pose has to be drawn before it is photographed: a
            // busy phone gets a few tries.
            for wait in [motion.length > 0 ? 120 : 500, 500, 1_000] {
                do { try await Task.sleep(for: .milliseconds(wait)) } catch { return }
                let image = await camera.picture()
                guard !Task.isCancelled else { return }
                if let image {
                    motion.pictured(image)
                    return
                }
            }
            motion.pictured(nil)
        }
    }

    /// A drag across the stage turns the lifter once; a picture can't turn,
    /// so the model comes back for it.
    private var turn: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                let from = turnedFrom ?? motion.yaw
                if turnedFrom == nil {
                    turnedFrom = from
                    if motion.phase == .still { motion.play(always: false) }
                }
                motion.yaw = from + Double(value.translation.width / min(max(size.width, 1), 560)) * 2 * .pi
                motion.turned()
            }
            .onEnded { _ in
                turnedFrom = nil
                motion.turned()
            }
    }

    /// The lift's framing, moved into `band`. Every lift was framed for a
    /// card of its own height, the lifter and his gear in its middle 88%;
    /// here that is the band's height, less a little at its foot, where the
    /// feet stand clear of the two buttons. The view goes on around it, so
    /// nothing that reaches out of the band is cut.
    private var framing: ModelFraming {
        let own = model.framing
        let card = (band.upperBound - band.lowerBound) * 0.96 / 0.88
        let top = band.lowerBound - 0.07 * card
        let share = Float(card / max(size.height, 1))
        // 2 × distance × tan(half the field of view): the view's height at the model.
        let lift = 1.1757 * Float((size.height / 2 - top - card / 2) / max(size.height, 1))
        return ModelFraming(yaw: own.yaw, zoom: own.zoom * share,
                            offset: own.offset * share + [0, lift, 0], pitch: own.pitch)
    }
}

// MARK: - The picture

/// Takes the model's picture out of the RealityKit view under it, clear
/// where the stage shows through.
@MainActor
final class StageCamera {
    fileprivate weak var marker: UIView?

    fileprivate func picture() async -> UIImage? {
        guard let image = await shot(), Self.showsSomething(image) else { return nil }
        // Ready to draw, so putting it up never drops a frame.
        return await image.byPreparingForDisplay() ?? image
    }

    /// The scene is up without its lifter; false when that can't be told.
    fileprivate func isEmpty() async -> Bool {
        await shot().map { !Self.showsSomething($0) } ?? false
    }

    private func shot() async -> UIImage? {
        guard let view = sceneView, view.window != nil else { return nil }
        return await withCheckedContinuation { done in
            view.snapshot(saveToHDR: false) { done.resume(returning: $0) }
        }
    }

    /// The scene nearest the marker: the page under the player may have one too.
    private var sceneView: ARView? {
        var around = marker?.superview
        while let view = around {
            if let found = Self.firstScene(in: view) { return found }
            around = view.superview
        }
        return nil
    }

    private static func firstScene(in view: UIView) -> ARView? {
        if let scene = view as? ARView { return scene }
        for child in view.subviews {
            if let found = firstScene(in: child) { return found }
        }
        return nil
    }

    /// A picture taken too early, or of a scene not drawn, is empty: the
    /// paused model is better than that.
    private static func showsSomething(_ image: UIImage) -> Bool {
        guard let source = image.cgImage else { return false }
        let side = 24
        var alpha = [UInt8](repeating: 0, count: side * side)
        let drawn = alpha.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(data: bytes.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                          bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return false }
            context.draw(source, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        let filled = alpha.filter { $0 > 40 }.count
        // All of it filled is a ground, not a lifter.
        return drawn && filled > 3 && filled < side * side - 3
    }
}

/// An empty view beside the model, to find its scene from.
private struct StageMarker: UIViewRepresentable {
    let camera: StageCamera

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        camera.marker = view
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { camera.marker = view }
}
