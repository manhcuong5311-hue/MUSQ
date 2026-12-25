//
//  StretchCatalog.swift
//  GymWorkout
//
//  Stretches (2026-11-28 prototype): the female model's stretch exports
//  (`~/Desktop/Gian co`; the owner's decision of 2026-11-14 keeps the female
//  model for stretches only), played by `StretchPlayerView` as a timed hold
//  per side. Kept apart from `SampleData.exercises` on purpose, so recovery,
//  volume and the training plan never count a stretch as a lift.
//
//  Names stay English in every language, like exercise names; the target
//  muscle and the cues are `LocalizedStringResource`s, so the compiler
//  extracts them into Localizable.xcstrings for Vietnamese.
//

import Foundation

struct Stretch: Identifiable, Hashable {
    enum Sides: Hashable {
        /// Held once, centred (child's pose).
        case one
        /// Held on one side, then on the other: the model shows its own side
        /// first and its mirror image for the second.
        case both
    }

    /// What the side label names: "Right leg", "Left arm", "Right side".
    enum Limb: Hashable {
        case leg, arm, side
    }

    /// A still hold, or a warm-up drill that keeps moving for its time.
    enum Kind: Hashable {
        case hold, dynamic
    }

    let id: String
    /// English everywhere, like exercise names.
    let name: String
    /// The muscle the stretch lengthens, shown under the name.
    let target: LocalizedStringResource
    let kind: Kind
    let sides: Sides
    let limb: Limb
    /// Which side the export itself stretches; the mirror is the other one.
    let modelSide: Side
    /// Hold per side, in seconds.
    let seconds: Int
    /// One or two short cues, shown under the countdown.
    let cues: [LocalizedStringResource]
    /// Model resource name (Resources/Models/Stretch).
    let resource: String
    let framing: ModelFraming
    /// Clip time the library tile is shot at.
    let tileStill: TimeInterval

    enum Side: Hashable {
        case right, left
        var other: Side { self == .right ? .left : .right }
    }

    /// Asset-catalog tile, named like the exercises' `lib-*` renders.
    var tileID: String { "lib-stretch-" + id }

    static func == (a: Stretch, b: Stretch) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// The sides in the order the player holds them.
    var order: [Side] {
        sides == .both ? [modelSide, modelSide.other] : [modelSide]
    }

    func label(for side: Side) -> LocalizedStringResource {
        if sides == .one { return kind == .dynamic ? "Keep moving" : "Hold" }
        return switch (limb, side) {
        case (.leg, .right): "Right leg"
        case (.leg, .left): "Left leg"
        case (.arm, .right): "Right arm"
        case (.arm, .left): "Left arm"
        case (.side, .right): "Right side"
        case (.side, .left): "Left side"
        }
    }
}

extension Stretch {
    /// The catalog's shorthand: a 30-second hold, a three-quarter view.
    init(_ id: String, _ name: String, target: LocalizedStringResource, kind: Kind = .hold,
         sides: Sides = .one, limb: Limb = .side, seconds: Int = 30,
         cues: [LocalizedStringResource], resource: String,
         framing: ModelFraming = ModelFraming(yaw: 0.6, zoom: 1.0, offset: [0, 0, 0]),
         tileStill: TimeInterval = 4) {
        self.init(id: id, name: name, target: target, kind: kind, sides: sides, limb: limb,
                  modelSide: .right, seconds: seconds, cues: cues, resource: resource,
                  framing: framing, tileStill: tileStill)
    }
}

/// The 58 female-model exports: 30 of 2026-11-28 (the owner's README_VI table
/// on HIKSEMI `Gian_Co_16_Bai_20261018`) and 28 of 2026-12-23 (README_VI in
/// `Gian_Co_Moi_20261223`), all on the finished female body of that day.
/// Moving warm-up drills first, then still holds, each in the order they were
/// made. Where a stretch has a right and a left side, the right one is
/// exported and the player mirrors it for the left.
enum StretchCatalog {
    static let all: [Stretch] = [
        // MARK: Warm-up drills
        Stretch("marching-in-place", "Marching in Place", target: "Glutes & hamstrings", kind: .dynamic,
                cues: ["Lift each knee almost to hip height", "Stand tall, swing the arms"],
                resource: "MarchingInPlace",
                framing: ModelFraming(yaw: 0.5, zoom: 0.929, offset: [-0.038, 0.057, -0.021]), tileStill: 0.67),
        Stretch("arm-circles", "Arm Circles", target: "Shoulders", kind: .dynamic,
                cues: ["Start small, grow the circles", "Ribs down, neck relaxed"],
                resource: "ArmCircles",
                framing: ModelFraming(yaw: 0.7, zoom: 0.864, offset: [0.011, 0.016, 0.009]), tileStill: 6.83),
        Stretch("standing-trunk-rotation", "Standing Trunk Rotation", target: "Obliques & upper back", kind: .dynamic,
                cues: ["Turn from the ribs, hips face forward", "Smooth and controlled"],
                resource: "StandingTrunkRotation",
                framing: ModelFraming(yaw: 0.3, zoom: 0.942, offset: [-0.012, 0.057, -0.004]), tileStill: 2.67),
        Stretch("hip-hinge", "Hip Hinge", target: "Hamstrings & glutes", kind: .dynamic,
                cues: ["Push the hips back, back flat", "Soft knees, stand tall again"],
                resource: "HipHingeStretch",
                framing: ModelFraming(yaw: 1.4, zoom: 0.937, offset: [-0.007, 0.054, -0.038]), tileStill: 1.67),
        Stretch("knee-to-wall-ankle", "Knee-to-Wall Ankle Mobilization", target: "Calves", kind: .dynamic,
                sides: .both, limb: .leg,
                cues: ["Front heel stays down", "Knee tracks over the toes"],
                resource: "KneeToWallAnkle",
                framing: ModelFraming(yaw: 1.7, zoom: 0.962, offset: [-0.012, 0.063, 0.092]), tileStill: 1.33),
        Stretch("front-back-leg-swings", "Front-to-Back Leg Swings", target: "Hamstrings & hip flexors", kind: .dynamic,
                sides: .both, limb: .leg,
                cues: ["Hold the rack for balance", "Let the swing grow, torso still"],
                resource: "FrontBackLegSwings",
                framing: ModelFraming(yaw: 1.57, zoom: 0.942, offset: [0, 0.053, -0.067]), tileStill: 2.67),
        Stretch("lateral-leg-swings", "Lateral Leg Swings", target: "Adductors & outer hips", kind: .dynamic,
                sides: .both, limb: .leg,
                cues: ["Hold the bar for balance", "Swing across and out, hips square"],
                resource: "LateralLegSwings",
                framing: ModelFraming(yaw: 2.7, zoom: 0.947, offset: [0.096, 0.041, -0.046]), tileStill: 2.67),
        Stretch("reverse-lunge-reach", "Reverse Lunge with Overhead Reach", target: "Hip flexors & lats", kind: .dynamic,
                cues: ["Step back, reach both arms up", "Squeeze the back glute"],
                resource: "ReverseLungeReach",
                framing: ModelFraming(yaw: 1.4, zoom: 0.9, offset: [0.03, 0.033, 0.174]), tileStill: 6.33),
        Stretch("worlds-greatest", "World's Greatest Stretch", target: "Hip flexors & obliques", kind: .dynamic,
                sides: .both, limb: .leg, seconds: 45,
                cues: ["Turn the chest to the front leg, arm up", "Hips still, back knee off the mat"],
                resource: "WorldsGreatestStretch",
                framing: ModelFraming(yaw: -1.2, zoom: 0.882, offset: [-0.007, 0.042, 0.018]), tileStill: 4),
        Stretch("adductor-rock-back", "Adductor Rock-Back", target: "Adductors", kind: .dynamic,
                sides: .both, limb: .leg, seconds: 40,
                cues: ["One leg out to the side, knee straight", "Rock the hips back, back stays flat"],
                resource: "AdductorRockBack",
                framing: ModelFraming(yaw: 2.6, zoom: 0.874, offset: [0.077, 0.076, 0.102], pitch: 0.08), tileStill: 2),
        Stretch("cat-cow", "Cat-Cow", target: "Lower back & abs", kind: .dynamic,
                seconds: 45,
                cues: ["Breathe in, let the belly drop", "Breathe out, round the back"],
                resource: "CatCow",
                framing: ModelFraming(yaw: -1.2, zoom: 0.974, offset: [0.007, 0.137, 0.232], pitch: 0.12), tileStill: 6),
        Stretch("open-book", "Open Book", target: "Chest & obliques", kind: .dynamic,
                sides: .both, limb: .arm, seconds: 60,
                cues: ["Knees together, hips still", "Open the arm, chest and head follow"],
                resource: "OpenBook",
                framing: ModelFraming(yaw: -1.34, zoom: 1.027, offset: [0.025, 0.362, 0.119], pitch: 0.34), tileStill: 4),
        Stretch("lower-trunk-rotation", "Lower Trunk Rotation", target: "Lower back & obliques", kind: .dynamic,
                seconds: 60,
                cues: ["Knees together, roll them side to side", "Shoulders and arms stay on the mat"],
                resource: "LowerTrunkRotation",
                framing: ModelFraming(yaw: -0.79, zoom: 0.864, offset: [0.008, 0.285, 0.101], pitch: 0.42), tileStill: 6),
        Stretch("wall-angels", "Wall Angels", target: "Chest", kind: .dynamic,
                seconds: 45,
                cues: ["Slide the arms from a W up to a Y", "Head, upper back and hands stay on the wall"],
                resource: "WallAngels",
                framing: ModelFraming(yaw: -0.5, zoom: 0.803, offset: [-0.020, -0.012, 0.104]), tileStill: 4),

        // MARK: Holds
        Stretch("rack-chest-stretch", "Rack Chest Stretch", target: "Chest", sides: .both, limb: .arm,
                cues: ["Forearm on the upright, elbow at shoulder height", "Turn the chest away gently"],
                resource: "RackChestStretch",
                framing: ModelFraming(yaw: -0.35, zoom: 0.946, offset: [0.021, 0.063, -0.008]), tileStill: 2.5),
        Stretch("cross-body-shoulder", "Cross-Body Shoulder Stretch", target: "Rear delts", sides: .both, limb: .arm,
                cues: ["Hold the upper arm, pull it across the chest", "Shoulder stays down"],
                resource: "CrossBodyShoulderStretch",
                framing: ModelFraming(yaw: 0.5, zoom: 0.935, offset: [-0.034, 0.056, -0.019]), tileStill: 1.67),
        Stretch("overhead-triceps", "Overhead Triceps Stretch", target: "Triceps", sides: .both, limb: .arm,
                cues: ["Hand down the back, elbow up", "Ease the elbow back with the other hand"],
                resource: "OverheadTricepsStretch",
                framing: ModelFraming(yaw: 0.8, zoom: 0.813, offset: [-0.03, -0.014, -0.031]), tileStill: 1.5),
        Stretch("bench-lat-stretch", "Kneeling Bench Lat Stretch", target: "Lats",
                cues: ["Hands on the bench, sit the hips back", "Let the chest sink"],
                resource: "BenchLatStretch",
                framing: ModelFraming(yaw: 1.57, zoom: 0.988, offset: [0, 0.055, 0.186]), tileStill: 6.17),
        Stretch("half-kneeling-hip-flexor", "Half-Kneeling Hip Flexor Stretch", target: "Hip flexors & quads",
                sides: .both, limb: .leg,
                cues: ["Tuck the pelvis, squeeze the back glute", "Shift forward, then pull the back foot up"],
                resource: "HalfKneelingHipFlexorStretch",
                framing: ModelFraming(yaw: 1.57, zoom: 1.023, offset: [0, 0.066, 0.144]), tileStill: 4.5),
        Stretch("supine-hamstring", "Supine Hamstring Stretch", target: "Hamstrings", sides: .both, limb: .leg,
                cues: ["Strap around the foot, leg long", "Other leg stays on the mat"],
                resource: "SupineHamstringStretch",
                framing: ModelFraming(yaw: 1.57, zoom: 0.769, offset: [0, -0.036, -0.017]), tileStill: 3.67),
        Stretch("figure-four-glute", "Figure-4 Glute Stretch", target: "Glutes", sides: .both, limb: .leg,
                cues: ["Ankle across the other knee", "Pull the other thigh toward the chest"],
                resource: "FigureFourGluteStretch",
                framing: ModelFraming(yaw: 1.3, zoom: 0.889, offset: [0.005, -0.005, 0.019]), tileStill: 4),
        Stretch("wall-calf", "Wall Calf Stretch", target: "Calves", sides: .both, limb: .leg,
                cues: ["Back heel down, toes forward", "Lean in until you feel the calf stretch"],
                resource: "WallCalfStretch",
                framing: ModelFraming(yaw: 1.75, zoom: 0.926, offset: [-0.012, 0.058, 0.065]), tileStill: 7),
        Stretch("neck-side-bend", "Neck Side-Bend Stretch", target: "Upper traps & neck", sides: .both, limb: .side,
                cues: ["Tilt the head toward the opposite shoulder", "Pull the head gently, both shoulders relaxed down"],
                resource: "NeckSideBendStretch",
                framing: ModelFraming(yaw: 0.35, zoom: 0.832, offset: [-0.064, -0.006, -0.023]), tileStill: 2),
        Stretch("rack-biceps", "Rack Biceps Stretch", target: "Biceps", sides: .both, limb: .arm,
                cues: ["Palm on the upright, arm straight", "Turn the body away slowly"],
                resource: "RackBicepsStretch",
                framing: ModelFraming(yaw: -0.35, zoom: 0.938, offset: [0.097, 0.055, -0.035]), tileStill: 2.5),
        Stretch("wrist-flexor-extensor", "Wrist Flexor & Extensor Stretch", target: "Forearms", sides: .both, limb: .arm,
                cues: ["Arm straight, pull the fingers back", "Then bend the wrist, palm toward you"],
                resource: "WristFlexorExtensorStretch",
                framing: ModelFraming(yaw: 0.6, zoom: 0.933, offset: [-0.045, 0.056, -0.031]), tileStill: 4.17),
        Stretch("clasped-hands-chest", "Clasped-Hands Chest Opener", target: "Chest & front delts",
                cues: ["Clasp hands behind, shoulders back and down", "Lift the chest, not the chin"],
                resource: "ClaspedHandsChestOpener",
                framing: ModelFraming(yaw: 1.2, zoom: 0.933, offset: [0.025, 0.055, 0.065]), tileStill: 2.5),
        Stretch("rack-upper-back", "Rack Upper-Back Stretch", target: "Upper back",
                cues: ["Hold the upright, sit back", "Round the upper back, spread the shoulder blades"],
                resource: "RackUpperBackStretch",
                framing: ModelFraming(yaw: 1.75, zoom: 0.939, offset: [0.004, 0.052, -0.024]), tileStill: 2.33),
        Stretch("standing-side-bend", "Standing Side Bend", target: "Obliques", sides: .both, limb: .side,
                cues: ["Reach one arm up, lean to the opposite side", "Hips stay level, no twisting"],
                resource: "StandingSideBend",
                framing: ModelFraming(yaw: 0.2, zoom: 0.79, offset: [0.081, -0.034, 0.016]), tileStill: 4.67),
        Stretch("childs-pose", "Child's Pose", target: "Lower back & lats",
                cues: ["Sit the hips to the heels", "Reach the arms forward, breathe into the back"],
                resource: "ChildsPose",
                framing: ModelFraming(yaw: 1.57, zoom: 0.971, offset: [0, 0.075, 0.116]), tileStill: 2.33),
        Stretch("cobra", "Cobra Stretch", target: "Abs",
                cues: ["Press up, hips on the mat", "Shoulders away from the ears"],
                resource: "CobraStretch",
                framing: ModelFraming(yaw: 1.4, zoom: 0.739, offset: [0.023, -0.053, 0.131]), tileStill: 2.33),
        Stretch("double-knee-to-chest", "Double Knee-to-Chest", target: "Lower back",
                cues: ["Hug both knees in", "Head and shoulders relaxed on the mat"],
                resource: "DoubleKneeToChest",
                framing: ModelFraming(yaw: 1.57, zoom: 0.838, offset: [0, 0, 0.021]), tileStill: 2),
        Stretch(
            id: "standing-quad-stretch",
            name: "Standing Quad Stretch",
            target: "Quadriceps",
            kind: .hold,
            sides: .both,
            limb: .leg,
            modelSide: .right,
            seconds: 30,
            cues: ["Knees together, hips forward", "Breathe slowly, no bouncing"],
            resource: "StandingQuadStretch",
            // Nearly side-on from the stretched (right) side, a little
            // toward the front, so the knee pointing down, the heel at the
            // glute and the lit quad all read; the rack she holds stays behind
            // her on the right. Picked on stills (yaw -0.9 put the rack's
            // upright in front of her).
            framing: ModelFraming(yaw: 1.3, zoom: 0.95, offset: [0.03, 0, 0]),
            tileStill: 3.33
        ),
        Stretch("butterfly", "Butterfly Stretch", target: "Adductors",
                cues: ["Soles together, sit tall", "Let the knees fall, no pushing"],
                resource: "ButterflyStretch",
                framing: ModelFraming(yaw: 0.35, zoom: 1.261, offset: [0.012, 0.219, 0.098]), tileStill: 2.33),
        Stretch("bench-shin", "Bench Shin Stretch", target: "Shins", sides: .both, limb: .leg,
                cues: ["Top of the toes on the floor behind", "Press the ankle down gently"],
                resource: "BenchShinStretch",
                framing: ModelFraming(yaw: 1.6, zoom: 1.16, offset: [0.002, 0.178, -0.059]), tileStill: 6.67),
        Stretch("standing-sleeper", "Standing Sleeper Stretch", target: "Rotator cuff", sides: .both, limb: .arm,
                cues: ["Shoulder against the post, elbow at 90°", "Press the wrist down slowly"],
                resource: "StandingSleeperStretch",
                framing: ModelFraming(yaw: -0.5, zoom: 0.953, offset: [0.024, 0.065, -0.013]), tileStill: 2.5),
        Stretch("racked-bar-lat", "Racked-Bar Lat Stretch", target: "Lats",
                cues: ["Hands on the bar, hips back", "Drop the chest between the arms"],
                resource: "RackedBarLatStretch",
                framing: ModelFraming(yaw: 1.57, zoom: 0.941, offset: [0, 0.053, -0.204]), tileStill: 4.17),
        Stretch("pigeon-pose", "Pigeon Pose", target: "Glutes",
                sides: .both, limb: .leg,
                cues: ["Front shin across the mat, back leg long", "Hips level, fold from the hips"],
                resource: "PigeonPose",
                framing: ModelFraming(yaw: 1, zoom: 0.961, offset: [-0.019, 0.219, 0.166], pitch: 0.22), tileStill: 4.12),
        Stretch("ninety-ninety-hip", "90/90 Hip Stretch", target: "Glutes",
                sides: .both, limb: .leg,
                cues: ["Both knees bent 90°, legs on the mat", "Long back, lean over the front shin"],
                resource: "NinetyNinetyHipStretch",
                framing: ModelFraming(yaw: 0.9, zoom: 1.138, offset: [-0.159, 0.492, 0.087], pitch: 0.35), tileStill: 4.12),
        Stretch("frog-stretch", "Frog Stretch", target: "Adductors",
                cues: ["Forearms down, knees wide, shins parallel", "Back flat, ease the hips back"],
                resource: "FrogStretch",
                framing: ModelFraming(yaw: -2.53, zoom: 1.023, offset: [0.058, 0.243, 0.217], pitch: 0.15), tileStill: 4.12),
        Stretch("couch-stretch", "Couch Stretch", target: "Hip flexors & quads",
                sides: .both, limb: .leg,
                cues: ["Top of the back foot on the box", "Squeeze the glute, rise tall, no arching"],
                resource: "CouchStretch",
                framing: ModelFraming(yaw: 1.2, zoom: 1.171, offset: [0.012, 0.173, 0.031]), tileStill: 4.12),
        Stretch("side-lunge-stretch", "Standing Side Lunge Stretch", target: "Adductors",
                sides: .both, limb: .leg,
                cues: ["Shift to one side, other leg straight", "Both feet flat, toes forward"],
                resource: "SideLungeStretch",
                framing: ModelFraming(yaw: -0.3, zoom: 0.981, offset: [-0.059, 0.076, 0.018]), tileStill: 4.12),
        Stretch("deep-squat-hold", "Deep Squat Hold", target: "Adductors",
                cues: ["Feet flat, toes out, hips below the knees", "Elbows gently press the knees out"],
                resource: "DeepSquatHold",
                framing: ModelFraming(yaw: -0.55, zoom: 0.950, offset: [0.022, 0.06, -0.013]), tileStill: 4.12),
        Stretch("happy-baby", "Happy Baby", target: "Adductors & glutes",
                cues: ["Hold the ankles, shins straight up", "Ease the knees toward the armpits"],
                resource: "HappyBaby",
                framing: ModelFraming(yaw: -0.6, zoom: 0.983, offset: [-0.021, 0.305, 0.073], pitch: 0.3), tileStill: 4.12),
        Stretch("supine-spinal-twist", "Supine Spinal Twist", target: "Glutes & obliques",
                sides: .both, limb: .side,
                cues: ["Bring one knee across the body", "Both shoulders stay on the mat"],
                resource: "SupineSpinalTwist",
                framing: ModelFraming(yaw: -0.8, zoom: 0.740, offset: [0.012, 0.408, 0.025], pitch: 0.8), tileStill: 4.12),
        Stretch("seated-figure-four", "Seated Figure-4 Stretch", target: "Glutes",
                sides: .both, limb: .leg,
                cues: ["Ankle across the other thigh", "Back straight, lean forward from the hips"],
                resource: "SeatedFigureFourStretch",
                framing: ModelFraming(yaw: 1.2, zoom: 1.222, offset: [0.003, 0.197, -0.271]), tileStill: 4.12),
        Stretch("crossed-leg-side-bend", "Crossed-Leg Side Bend", target: "Glutes & outer hips",
                sides: .both, limb: .side,
                cues: ["Outer leg crosses behind, hips away from the wall", "Arm overhead, lean toward the wall"],
                resource: "CrossedLegSideBend",
                framing: ModelFraming(yaw: 1, zoom: 0.800, offset: [0.024, -0.034, 0.037]), tileStill: 4.12),
        Stretch("seated-hamstring", "Seated Hamstring Stretch", target: "Hamstrings",
                sides: .both, limb: .leg,
                cues: ["Other foot against the inner thigh", "Long back, fold from the hips"],
                resource: "SeatedSingleLegHamstringStretch",
                framing: ModelFraming(yaw: 1.2, zoom: 1.105, offset: [-0.066, 0.191, 0.032], pitch: 0.1), tileStill: 4.12),
        Stretch("bench-hamstring", "Bench Hamstring Stretch", target: "Hamstrings",
                sides: .both, limb: .leg,
                cues: ["Heel on the bench, knee straight, toes up", "Back flat, push the hips back"],
                resource: "BenchHamstringStretch",
                framing: ModelFraming(yaw: 1.75, zoom: 0.963, offset: [0.029, 0.039, -0.158]), tileStill: 4.12),
        Stretch("seated-straddle", "Seated Straddle Stretch", target: "Adductors & hamstrings",
                cues: ["Legs wide, kneecaps and toes up", "Long back, slide the hands forward"],
                resource: "SeatedStraddleStretch",
                framing: ModelFraming(yaw: -0.48, zoom: 0.858, offset: [0.013, 0.078, -0.02], pitch: 0.15), tileStill: 4.12),
        Stretch("half-split", "Half Split", target: "Hamstrings",
                sides: .both, limb: .leg,
                cues: ["Hips over the back knee, front leg straight", "Toes up, long back"],
                resource: "HalfSplit",
                framing: ModelFraming(yaw: 1.2, zoom: 0.861, offset: [-0.012, 0.035, -0.031]), tileStill: 4.12),
        Stretch("downward-dog", "Downward Dog", target: "Hamstrings & calves",
                cues: ["Push the floor away, hips up and back", "Soft knees, heels sink toward the floor"],
                resource: "DownwardDog",
                framing: ModelFraming(yaw: -2, zoom: 0.991, offset: [0.044, 0.115, 0.096]), tileStill: 4.12),
        Stretch("step-calf", "Step Calf Stretch", target: "Calves",
                cues: ["Front of the feet on the step, hands on the wall", "Knees straight, lower the heels and hold"],
                resource: "StepCalfStretch",
                framing: ModelFraming(yaw: 2.2, zoom: 0.937, offset: [0.019, -0.029, -0.026]), tileStill: 4.12),
        Stretch("standing-forward-fold", "Standing Forward Fold", target: "Hamstrings",
                cues: ["Soft knees, fold from the hips", "Let the head hang, no bouncing"],
                resource: "StandingForwardFold",
                framing: ModelFraming(yaw: -2.1, zoom: 0.938, offset: [-0.035, 0.044, -0.059]), tileStill: 4.12),
        Stretch("thread-the-needle", "Thread the Needle", target: "Upper back & rear delts",
                sides: .both, limb: .arm,
                cues: ["Slide one arm under the chest, shoulder down", "Hips over the knees, no weight on the neck"],
                resource: "ThreadTheNeedle",
                framing: ModelFraming(yaw: 1.2, zoom: 0.969, offset: [0.005, 0.195, 0.217], pitch: 0.25), tileStill: 4.12),
        Stretch("seated-spinal-twist", "Seated Spinal Twist", target: "Glutes & obliques",
                sides: .both, limb: .side,
                cues: ["Foot over the other leg, sit tall", "Turn from the ribs, elbow outside the knee"],
                resource: "SeatedSpinalTwist",
                framing: ModelFraming(yaw: 2.1, zoom: 1.110, offset: [-0.017, 0.228, 0.074], pitch: 0.1), tileStill: 4.12),
        Stretch("childs-pose-side-reach", "Child's Pose with Side Reach", target: "Lats",
                sides: .both, limb: .side,
                cues: ["Walk both hands to the opposite side", "Hips stay on the heels, breathe into the ribs"],
                resource: "ChildsPoseSideReach",
                framing: ModelFraming(yaw: 1, zoom: 1.144, offset: [0, 0.422, 0.121], pitch: 0.45), tileStill: 4.12),
        Stretch("dead-hang", "Dead Hang", target: "Lats",
                seconds: 20,
                cues: ["Step up to the bar, no jumping", "Arms long, shoulders lightly engaged"],
                resource: "DeadHang",
                framing: ModelFraming(yaw: -2.77, zoom: 0.851, offset: [-0.006, -0.080, 0.080]), tileStill: 4.12),
        Stretch("neck-flexion", "Neck Flexion Stretch", target: "Upper traps & neck",
                cues: ["Tuck the chin, lower the head slowly", "Hands rest on the head, no pulling"],
                resource: "NeckFlexionStretch",
                framing: ModelFraming(yaw: -2.3, zoom: 0.896, offset: [0, 0.017, 0]), tileStill: 4.12),
    ]

    static func stretch(id: String) -> Stretch? { all.first { $0.id == id } }
}
