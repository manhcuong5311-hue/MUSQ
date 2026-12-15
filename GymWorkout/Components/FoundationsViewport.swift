//
//  FoundationsViewport.swift
//  GymWorkout
//
//  The RealityKit scene behind a Foundations lesson (2026-12-15). Unlike the
//  x-ray demos (`XRayViewport`), the lesson is played the way it was made in
//  Blender: the clip is set to the lesson's frame every frame, the camera
//  follows the lesson's own camera part by part, and the colours change as
//  the lesson changes them — a mark turning green or amber, a bar fading in
//  for the real lift. Both come from the lesson's timeline
//  (`Foundations_<id>.json`), sampled straight-line between its keys.
//
//  The Blender camera is orthographic; here it is a narrow perspective one
//  twelve metres away, which looks the same. Its picture is the lesson's 4:5
//  frame, fitted inside whatever shape the view is. The viewer can turn,
//  tilt and pinch on top of it; a new part brings the lesson's view back.
//

import SwiftUI
import RealityKit
import UIKit

/// A lesson's camera and colours, frame by frame.
struct FoundationsTimeline: Decodable {
    struct Material: Decodable {
        /// `pbr` or `unlit` (the glowing marks and the floor).
        let kind: String
        /// frame, r, g, b (linear), alpha, then emission r, g, b.
        let keys: [[Float]]
    }
    /// The 4:5 picture: its height as a share of the camera's size, and how
    /// far its centre sits up and across from the camera's.
    struct Picture: Decodable { let v: Float; let up: Float; let x: Float }

    let fps: Double
    let frames: [Int]
    let materials: [String: Material]
    /// frame, turn (°), height (°), size (m), centre x, y, z (Blender's axes).
    let camera: [[Float]]
    let pic: Picture

    static func load(_ id: String) -> FoundationsTimeline? {
        guard let url = Bundle.main.url(forResource: "Foundations_\(id)", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(FoundationsTimeline.self, from: data)
    }

    /// The values at `frame`, straight-line between keys, frame dropped.
    static func sample(_ keys: [[Float]], at frame: Float) -> [Float] {
        guard let first = keys.first, let last = keys.last else { return [] }
        if frame <= first[0] { return Array(first.dropFirst()) }
        if frame >= last[0] { return Array(last.dropFirst()) }
        var lo = 0, hi = keys.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if keys[mid][0] <= frame { lo = mid } else { hi = mid }
        }
        let a = keys[lo], b = keys[hi]
        let t = (frame - a[0]) / max(b[0] - a[0], 0.0001)
        return (1..<a.count).map { a[$0] + (b[$0] - a[$0]) * t }
    }
}

@Observable
final class FoundationsStage {
    enum Status: Equatable { case loading, ready, failed(String) }

    let lesson: Foundations.Lesson
    /// The frames it plays: the whole lesson, or a tip's preview.
    let range: ClosedRange<Double>
    var status: Status = .loading
    /// Frames since the model went on stage: the first few draw nothing
    /// while RealityKit readies the meshes, so `ready` waits for them.
    private var warmUp = 0
    /// The frame on screen, refreshed about ten times a second.
    private(set) var frame: Double
    private(set) var paused = false
    /// Half speed.
    var slow = false
    private(set) var finished = false
    /// The part on screen.
    private(set) var partIndex = 0
    /// Called once, when the last frame is reached.
    @ObservationIgnored var onFinish: (() -> Void)?

    // Scene state, touched every frame, so outside observation.
    @ObservationIgnored private var now: Double
    @ObservationIgnored private let timeline: FoundationsTimeline?
    @ObservationIgnored let root = Entity()
    @ObservationIgnored let camera = PerspectiveCamera()
    @ObservationIgnored private var controllers: [AnimationPlaybackController] = []
    @ObservationIgnored private var groups: [Group] = []
    @ObservationIgnored private var applied: Double = -1
    @ObservationIgnored var subscription: EventSubscription?
    /// Viewport width over height.
    @ObservationIgnored var aspect: Float = 0.8
    /// The viewer's own turn and tilt (degrees) and pinch, on top of the
    /// lesson's camera; eased into `shown`.
    @ObservationIgnored var dragYaw: Float = 0
    @ObservationIgnored var dragPitch: Float = 0
    @ObservationIgnored var pinch: Float = 1
    @ObservationIgnored var touching = false
    @ObservationIgnored private var shown: (yaw: Float, pitch: Float, pinch: Float) = (0, 0, 1)

    /// One model entity's materials the timeline drives.
    private struct Group {
        let entity: Entity
        var slots: [(index: Int, name: String, kind: String, original: any RealityKit.Material)]
        var last: [[Float]]
    }

    init(lesson: Foundations.Lesson, range: ClosedRange<Double>? = nil) {
        self.lesson = lesson
        let range = range ?? 1...lesson.lastFrame
        self.range = range
        self.frame = range.lowerBound
        self.now = range.lowerBound
        self.timeline = FoundationsTimeline.load(lesson.id)
        self.partIndex = Self.part(in: lesson, at: range.lowerBound)
    }

    private static func part(in lesson: Foundations.Lesson, at frame: Double) -> Int {
        lesson.parts.lastIndex { Double($0.start) <= frame } ?? 0
    }

    /// How far into the part on screen, 0 to 1.
    var partFraction: Double {
        guard lesson.parts.indices.contains(partIndex) else { return 0 }
        let p = lesson.parts[partIndex]
        return min(max((frame - Double(p.start)) / Double(max(p.end - p.start, 1)), 0), 1)
    }

    // MARK: Controls

    func togglePause() {
        if finished { restart(); return }
        paused.toggle()
    }

    func pause() { paused = true }

    func restart() {
        seek(to: range.lowerBound)
        paused = false
    }

    /// Jumps to a frame and plays on from it.
    func seek(to f: Double) {
        now = min(max(f, range.lowerBound), range.upperBound)
        finished = false
        paused = false
        frame = now
        partIndex = Self.part(in: lesson, at: now)
        resetUserView()
    }

    func resetUserView() {
        dragYaw = 0; dragPitch = 0; pinch = 1
    }

    // MARK: Scene

    /// Lights that ride with the camera, as the x-ray demos have them: a key
    /// high on the left, a fill on the right, one from above, two rims.
    func setUpCamera() {
        camera.camera.near = 6
        camera.camera.far = 20
        let lights: [(Float, SIMD3<Float>)] = [(5_200, [-1.4, 1.6, 1.8]), (2_200, [1.8, 0.4, 1.2]),
                                               (2_400, [0, 2.2, 0.4]), (6_000, [1.7, 0.9, -1.6]), (5_000, [-1.7, 0.7, -1.5])]
        for (intensity, from) in lights {
            let light = DirectionalLight()
            light.light.intensity = intensity
            camera.addChild(light)
            light.look(at: .zero, from: from, relativeTo: camera)
        }
    }

    /// Takes the loaded model (already on stage under `root`), finds the
    /// materials the timeline drives and holds the clip at the first frame.
    func attach(_ model: Entity) {
        root.addChild(model)
        let driven = timeline?.materials ?? [:]
        func walk(_ entity: Entity) {
            if let mc = entity.components[ModelComponent.self] {
                var slots: [(index: Int, name: String, kind: String, original: any RealityKit.Material)] = []
                for (i, m) in mc.materials.enumerated() {
                    if let name = m.name, let d = driven[name] { slots.append((index: i, name: name, kind: d.kind, original: m)) }
                }
                if !slots.isEmpty {
                    groups.append(Group(entity: entity, slots: slots, last: Array(repeating: [], count: slots.count)))
                }
            }
            for clip in entity.availableAnimations {
                let controller = entity.playAnimation(clip, transitionDuration: 0, startsPaused: true)
                controllers.append(controller)
            }
            for child in entity.children { walk(child) }
        }
        walk(model)
        applied = -1
        apply()
    }

    /// One frame: move on (unless paused), then pose, colour and frame it.
    func tick(_ dt: TimeInterval) {
        guard timeline != nil else { return }
        if status == .loading {
            warmUp += 1
            if warmUp >= 4 { status = .ready }
        }
        if status == .ready && !paused && !finished {
            // A long frame (the model just loaded, the app came back)
            // moves on by one short step, never past a whole part.
            now += min(dt, 1.0 / 20) * (timeline?.fps ?? 24) * (slow ? 0.5 : 1)
            if now >= range.upperBound {
                now = range.upperBound
                finished = true
                paused = true
                onFinish?()
            }
        }
        let part = Self.part(in: lesson, at: now)
        if part != partIndex {
            partIndex = part
            // A new part shows its own view again.
            if !touching { resetUserView() }
        }
        if abs(now - frame) >= 2 || (finished && frame != now) { frame = now }
        apply()
        let k = Float(1 - exp(-dt * 7))
        shown.yaw += (dragYaw - shown.yaw) * k
        shown.pitch += (dragPitch - shown.pitch) * k
        shown.pinch += (pinch - shown.pinch) * k
        placeCamera()
    }

    private func apply() {
        guard let timeline, now != applied else { return }
        applied = now
        let time = (now - 1) / timeline.fps
        for c in controllers where c.isValid { c.time = time }
        let f = Float(now)
        for g in groups.indices {
            var changed = false
            var values: [[Float]] = []
            for (s, slot) in groups[g].slots.enumerated() {
                let v = FoundationsTimeline.sample(timeline.materials[slot.name]?.keys ?? [], at: f)
                values.append(v)
                let last = groups[g].last[s]
                if last.count != v.count || zip(last, v).contains(where: { abs($0 - $1) > 0.0015 }) { changed = true }
            }
            guard changed, var mc = groups[g].entity.components[ModelComponent.self] else { continue }
            for (s, slot) in groups[g].slots.enumerated() where slot.index < mc.materials.count {
                if groups[g].last[s] != values[s] {
                    mc.materials[slot.index] = Self.material(slot.kind, values[s], original: slot.original)
                }
            }
            groups[g].last = values
            groups[g].entity.components.set(mc)
        }
    }

    private static let clear: UnlitMaterial = {
        var m = UnlitMaterial(color: .black)
        m.blending = .transparent(opacity: .init(floatLiteral: 0))
        // Or a hidden chair still cuts its shape out of the floor.
        m.writesDepth = false
        return m
    }()

    private static let linear = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!

    private static func color(_ r: Float, _ g: Float, _ b: Float) -> UIColor {
        UIColor(cgColor: CGColor(colorSpace: linear, components: [CGFloat(r), CGFloat(g), CGFloat(b), 1])
                 ?? UIColor.black.cgColor)
    }

    private static func material(_ kind: String, _ v: [Float], original: any RealityKit.Material) -> any RealityKit.Material {
        guard v.count >= 7 else { return original }
        // Fully faded: nothing drawn at all (a see-through PBR still shines).
        if v[3] < 0.004 { return clear }
        let blending: PhysicallyBasedMaterial.Blending = v[3] < 0.999 ? .transparent(opacity: .init(floatLiteral: v[3])) : .opaque
        if kind == "unlit" {
            var m = UnlitMaterial(color: color(v[0], v[1], v[2]))
            m.blending = v[3] < 0.999 ? .transparent(opacity: .init(floatLiteral: v[3])) : .opaque
            return m
        }
        guard var m = original as? PhysicallyBasedMaterial else { return original }
        m.baseColor = .init(tint: color(v[0], v[1], v[2]))
        m.blending = blending
        m.emissiveColor = .init(color: color(v[4], v[5], v[6]))
        m.emissiveIntensity = 1
        return m
    }

    /// The lesson's camera at this frame, turned and pinched by the viewer:
    /// Blender's (x, y, z) is RealityKit's (x, z, −y).
    private func placeCamera() {
        guard let timeline else { return }
        let c = FoundationsTimeline.sample(timeline.camera, at: Float(now))
        guard c.count >= 6 else { return }
        let az = (c[0] + shown.yaw) * .pi / 180
        let el = min(max(c[1] + shown.pitch, -75), 85) * .pi / 180
        let size = c[2] / max(shown.pinch, 0.2)
        let center = SIMD3<Float>(c[3], c[5], -c[4])
        let dir = SIMD3<Float>(sin(az) * cos(el), sin(el), cos(az) * cos(el))
        let right = simd_normalize(simd_cross(SIMD3<Float>(0, 1, 0), dir))
        let up = simd_cross(dir, right)
        let target = center + up * (timeline.pic.up * size) + right * (timeline.pic.x * size)
        let distance: Float = 12
        let picture = timeline.pic.v * size
        // The 4:5 picture fitted inside the view: a narrower view needs more
        // height to show the picture's full width.
        let height = aspect < 0.8 ? picture * 0.8 / max(aspect, 0.2) : picture
        camera.camera.fieldOfViewInDegrees = 2 * atan(height / 2 / distance) * 180 / .pi
        camera.look(at: target, from: target + dir * distance, relativeTo: nil)
    }
}

struct FoundationsViewport: View {
    let stage: FoundationsStage
    /// Turn, tilt and pinch; off for the tip preview.
    var interactive = true

    @State private var dragStart: (yaw: Float, pitch: Float)?
    @State private var pinchStart: Float?

    var body: some View {
        GeometryReader { geo in
            RealityView { content in
                content.camera = .virtual
                stage.setUpCamera()
                content.add(stage.camera)
                content.add(stage.root)
                do {
                    let model = try await Entity(named: "Foundations_\(stage.lesson.id)", in: .main)
                    // On stage first, then the clip (`XRayStage.attach`).
                    stage.attach(model)
                    // `ready` after a few frames on stage (`tick`).
                    stage.subscription = content.subscribe(to: SceneEvents.Update.self) { [weak stage] event in
                        stage?.tick(event.deltaTime)
                    }
                } catch {
                    stage.status = .failed(error.localizedDescription)
                }
            }
            .opacity(stage.status == .ready ? 1 : 0)
            .animation(.easeOut(duration: 0.35), value: stage.status)
            .contentShape(Rectangle())
            .onGeometryChange(for: CGSize.self, of: \.size) { size in
                stage.aspect = Float(size.width / max(size.height, 1))
            }
            .gesture(gesture(size: geo.size), including: interactive ? .all : .none)
            .onTapGesture(count: 2) { if interactive { stage.resetUserView() } }
        }
    }

    /// A full-width swipe turns the model once round; a full-height one tips
    /// it half a turn, as in the x-ray demos.
    private func gesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .simultaneously(with: MagnifyGesture(minimumScaleDelta: 0.01))
            .onChanged { value in
                stage.touching = true
                if let pinch = value.second {
                    let start = pinchStart ?? stage.pinch
                    pinchStart = start
                    stage.pinch = min(max(start * Float(pinch.magnification), 0.6), 3)
                } else if let drag = value.first {
                    let start = dragStart ?? (stage.dragYaw, stage.dragPitch)
                    dragStart = start
                    stage.dragYaw = start.yaw - Float(drag.translation.width / max(size.width, 1)) * 360
                    stage.dragPitch = start.pitch + Float(drag.translation.height / max(size.height, 1)) * 180
                }
            }
            .onEnded { _ in
                dragStart = nil
                pinchStart = nil
                stage.touching = false
            }
    }
}
