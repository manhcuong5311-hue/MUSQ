//
//  MascotSprite.swift
//  GymWorkout
//
//  The MUSQ mascot (2026-12-01): the owner's own sprite sheets (ChatGPT
//  Images, 12 frames a move), cut, set to one grey, one head size and one
//  canvas per move by `Tools/mascot` (cut_sheets.py, package.py), and
//  approved move by move on the gallery page. Each move ships as one
//  horizontal WebP strip, `Resources/Mascot/mascot_<move>.webp`, its frames
//  side by side with the feet on the bottom edge. A strip is cut into
//  frames once and kept.
//
//  Every move is packed at one scale (the head the same size), so a view
//  sizes the mascot by the standing pose's height and every other move
//  keeps its own canvas at that scale: a jump stands taller, a push-up lies
//  low, and the head never changes size between moves.
//

import SwiftUI
import UIKit

/// The owner-approved moves (gallery, 2026-12-01); the raw value is the strip's name.
enum MascotMove: String, CaseIterable {
    case stand = "bow"                    // frame 0 is the idle pose; the whole move is a bow
    case run = "run_b"                    // side view, facing right, a loop
    case think = "think_a"
    case thinkAlt = "think_b"
    case thinkCheer = "think_cheer"       // scratches his head, then cheers
    case celebrate = "celebrate_jump"
    case clap
    case curl
    case drink
    case eatA = "eat_a"
    case eatB = "eat_b"
    case fallGetUp = "fall_getup"
    case flex
    case headPat = "head_pat_love"        // blushes: praised
    case jumpA = "jump_a"
    case jumpB = "jump_b"
    case pointSide = "point_side"         // points to the viewer's right
    case pushAway = "push_away"
    case pushUp = "pushup"                // side view
    case shy
    case sleepy                           // rubs his eyes
    case stretchA = "sleepy_stretch_a"    // yawns and stretches
    case stretchB = "sleepy_stretch_b"
    case stretchC = "sleepy_stretch_c"
    case squat
    case startled
    case stomp = "stomp_angry"
    case thumbsUp = "thumbs_up"
    case tickled
    case wave                             // the first day's hello on Today (2026-12-24)

    var frameCount: Int { 12 }
}

/// Frames cut from each strip, cut once per move and shared. A decoded
/// strip is about 3 MB, so only the 8 moves used last are kept.
@MainActor
enum MascotFrames {
    private static var cache: [MascotMove: [UIImage]] = [:]
    private static var recent: [MascotMove] = []
    private static let kept = 8

    static func frames(_ move: MascotMove) -> [UIImage] {
        if let hit = cache[move] {
            if recent.last != move { recent.removeAll { $0 == move }; recent.append(move) }
            return hit
        }
        guard let url = Bundle.main.url(forResource: "mascot_" + move.rawValue, withExtension: "webp"),
              let strip = UIImage(contentsOfFile: url.path)?.cgImage else { return [] }
        let width = strip.width / move.frameCount
        let frames = (0..<move.frameCount).compactMap { index in
            strip.cropping(to: CGRect(x: index * width, y: 0, width: width, height: strip.height))
                .map { UIImage(cgImage: $0) }
        }
        cache[move] = frames
        recent.append(move)
        if recent.count > kept { cache[recent.removeFirst()] = nil }
        return frames
    }

    /// A move's canvas in pixels.
    static func pixelSize(_ move: MascotMove) -> CGSize {
        frames(move).first.map { CGSize(width: $0.size.width * $0.scale, height: $0.size.height * $0.scale) }
            ?? CGSize(width: 1, height: 1)
    }

    /// Points for `move`'s canvas when the standing pose is `standHeight` tall.
    static func size(_ move: MascotMove, standHeight: CGFloat) -> CGSize {
        let scale = standHeight / pixelSize(.stand).height
        let pixels = pixelSize(move)
        return CGSize(width: pixels.width * scale, height: pixels.height * scale)
    }
}

/// One frame of a move, at the scale where the standing pose is
/// `standHeight` tall; feet on the bottom edge. Decorative: hidden from
/// VoiceOver.
struct MascotSprite: View {
    var move: MascotMove
    var frame: Int = 0
    var standHeight: CGFloat
    /// Mirror it (a run facing left, a point to the left).
    var flipped = false

    var body: some View {
        let frames = MascotFrames.frames(move)
        let size = MascotFrames.size(move, standHeight: standHeight)
        Group {
            if frames.isEmpty {
                Color.clear
            } else {
                Image(uiImage: frames[((frame % frames.count) + frames.count) % frames.count])
                    .resizable()
                    .interpolation(.high)
                    .scaleEffect(x: flipped ? -1 : 1)
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }
}

/// What the mascot is doing: a move played `repeats` times (0: for as long
/// as it's shown), at `fps`. A new `id` restarts it.
struct MascotPerformance: Equatable {
    var move: MascotMove
    var repeats = 1
    var fps: Double = 10
    var flipped = false
    /// The move's frames in this order instead of 0 to 11: a pose held, a
    /// gesture repeated, a move that ends on another pose.
    var sequence: [Int]? = nil
    var id = UUID()

    static let idle = MascotPerformance(move: .stand, repeats: 0, fps: 0)

    /// Frames in one play-through.
    var length: Int { sequence?.count ?? move.frameCount }

    /// Seconds a played-through performance lasts (nil: it loops).
    var duration: Double? {
        repeats > 0 && fps > 0 ? Double(length * repeats) / fps : nil
    }

    /// The move's frame at `step` of the play-through(s).
    func frame(at step: Int) -> Int {
        let index = ((step % length) + length) % length
        return sequence?[index] ?? index
    }

    /// What Reduce Motion shows: a played move's end, or a sequence's
    /// held pose (its middle); a loop's first frame.
    var stillFrame: Int {
        guard repeats > 0 else { return frame(at: 0) }
        return sequence == nil ? frame(at: length - 1) : frame(at: length / 2)
    }
}

/// Plays a performance: frames advance with the clock while it runs, a
/// played-through one holds its last frame, and fps 0 holds frame 0.
/// Reduce Motion: frame 0 of a loop, the last frame of a played move.
struct MascotPlayer: View {
    var performance: MascotPerformance
    var standHeight: CGFloat
    /// Holds still and asks for no frames.
    var isPaused = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var startedID: UUID?

    var body: some View {
        let total = performance.repeats > 0 ? performance.length * performance.repeats : Int.max
        Group {
            if performance.fps <= 0 || reduceMotion {
                MascotSprite(move: performance.move, frame: reduceMotion ? performance.stillFrame : performance.frame(at: 0),
                             standHeight: standHeight, flipped: performance.flipped)
            } else {
                TimelineView(.animation(minimumInterval: 1 / performance.fps, paused: isPaused)) { context in
                    // A loop runs on the clock, so a caller may rebuild it on
                    // every render; a played move counts from its own start.
                    let elapsed = performance.repeats == 0 ? context.date.timeIntervalSinceReferenceDate
                        : startedID == performance.id ? context.date.timeIntervalSince(start) : 0
                    let step = min(Int(max(0, elapsed) * performance.fps), total - 1)
                    MascotSprite(move: performance.move, frame: performance.frame(at: step), standHeight: standHeight,
                                 flipped: performance.flipped)
                }
            }
        }
        // Poses swap at once: a surrounding animation would cross-fade two mascots.
        .transition(.identity)
        .onAppear { restart() }
        .onChange(of: performance.id) { restart() }
    }

    private func restart() {
        start = Date()
        startedID = performance.id
    }
}

/// A move played once when it appears, after `delay`: until then he
/// stands, after it he holds its last frame (a bow ends standing, a cheer
/// with his arms up).
struct MascotOnce: View {
    var move: MascotMove
    var standHeight: CGFloat
    var delay: Double = 0.4
    var fps: Double = 10

    @State private var performance = MascotPerformance.idle

    var body: some View {
        MascotPlayer(performance: performance, standHeight: standHeight)
            .task {
                try? await Task.sleep(for: .seconds(delay))
                performance = MascotPerformance(move: move, fps: fps)
            }
    }
}
