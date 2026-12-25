// Films an x-ray lesson of the app's Foundations course for the website, drawn
// by RealityKit exactly as the app draws it (same model, colours and camera).
//
//   swiftc -O lesson_video.swift -o <scratch>/lesson_video
//   lesson_video <Foundations_x.usdc> <Foundations_x.json> <out.mp4 | out folder> [w=640] [h=800] [bg=0x111111]
//                [kbps=450 | q=0.6] [gop=120] [from=1] [to=<last>] [frames=12,340]   (frames: PNG stills into a folder instead of a film)
//
// The film has no words in it, so one file serves every language; the page
// shows the lines beside it. Adapted from the course's own rk_bai.swift.
import AVFoundation
import AppKit
import Foundation
import Metal
import RealityKit
import VideoToolbox
import simd

struct Timeline: Decodable {
    struct Mat: Decodable { let kind: String; let keys: [[Double]] }
    struct Pic: Decodable { let v: Double; let up: Double; let x: Double }
    let fps: Double; let frames: [Int]; let materials: [String: Mat]; let camera: [[Double]]; let pic: Pic
}

/// The value between two keys (straight line), without the frame column.
func sample(_ keys: [[Double]], _ f: Double) -> [Double] {
    if f <= keys[0][0] { return Array(keys[0].dropFirst()) }
    if f >= keys[keys.count - 1][0] { return Array(keys[keys.count - 1].dropFirst()) }
    var lo = 0, hi = keys.count - 1
    while hi - lo > 1 { let m = (lo + hi) / 2; if keys[m][0] <= f { lo = m } else { hi = m } }
    let a = keys[lo], b = keys[hi], t = (f - a[0]) / (b[0] - a[0])
    return (1..<a.count).map { a[$0] + (b[$0] - a[$0]) * t }
}

let linear = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
func color(_ r: Double, _ g: Double, _ b: Double) -> NSColor {
    NSColor(cgColor: CGColor(colorSpace: linear, components: [CGFloat(r), CGFloat(g), CGFloat(b), 1])!)!
}

@MainActor func run() throws {
    let a = CommandLine.arguments
    func opt(_ name: String) -> String? { a.first { $0.hasPrefix(name + "=") }.map { String($0.dropFirst(name.count + 1)) } }
    let tl = try JSONDecoder().decode(Timeline.self, from: Data(contentsOf: URL(fileURLWithPath: a[2])))
    let W = Int(opt("w") ?? "640")!, H = Int(opt("h") ?? "800")!
    // A bit rate unless a quality is asked for: these films are mostly still, dark ground.
    let rate: [String: Any] = opt("q").map { [AVVideoQualityKey: Double($0)!] } ?? [AVVideoAverageBitRateKey: Int(opt("kbps") ?? "450")! * 1000]
    // A neutral ground: the slightest tint breaks up into coloured blocks when the film is compressed.
    let bg = Int((opt("bg") ?? "0x111111").dropFirst(2), radix: 16)!
    let stills = opt("frames")?.split(separator: ",").map { Double($0)! }

    let model = try Entity.load(contentsOf: URL(fileURLWithPath: a[1]))
    var slots: [(entity: Entity, index: Int, name: String, original: any RealityKit.Material)] = []
    func walk(_ e: Entity) {
        if let mc = e.components[ModelComponent.self] {
            for (i, m) in mc.materials.enumerated() where m.name.map({ tl.materials[$0] != nil }) ?? false { slots.append((e, i, m.name!, m)) }
        }
        e.children.forEach(walk)
    }
    walk(model)
    let missing = Set(tl.materials.keys).subtracting(slots.map(\.name))
    if !missing.isEmpty { print("materials missing from the model:", missing.sorted().prefix(6)) }
    func anims(_ e: Entity) -> [(Entity, AnimationResource)] { e.availableAnimations.map { (e, $0) } + e.children.flatMap(anims) }

    let renderer = try RealityRenderer()
    renderer.entities.append(model)
    renderer.cameraSettings.colorBackground = .color(CGColor(srgbRed: CGFloat(bg >> 16 & 255) / 255, green: CGFloat(bg >> 8 & 255) / 255, blue: CGFloat(bg & 255) / 255, alpha: 1))
    let cam = PerspectiveCamera(); renderer.entities.append(cam); renderer.activeCamera = cam
    // The lights ride with the camera, as in the app: key, fill, top and two rims.
    let lightSpecs: [(Float, SIMD3<Float>)] = [(5200, [-1.4, 1.6, 1.8]), (2200, [1.8, 0.4, 1.2]), (2400, [0, 2.2, 0.4]), (6000, [1.7, 0.9, -1.6]), (5000, [-1.7, 0.7, -1.5])]
    let lights = lightSpecs.map { spec in let l = DirectionalLight(); l.light.intensity = spec.0; cam.addChild(l); return l }
    let controllers = anims(model).map { $0.0.playAnimation($0.1) }
    let aspect = Float(W) / Float(H)

    let dev = MTLCreateSystemDefaultDevice()!
    var cache: CVMetalTextureCache?
    CVMetalTextureCacheCreate(nil, nil, dev, nil, &cache)
    let attrs: [String: Any] = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H,
                                kCVPixelBufferMetalCompatibilityKey as String: true, kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]]

    func draw(_ f: Double, into buffer: CVPixelBuffer) throws {
        var ref: CVMetalTexture?
        CVMetalTextureCacheCreateTextureFromImage(nil, cache!, buffer, [kCVMetalTextureUsage as String: MTLTextureUsage([.renderTarget, .shaderRead]).rawValue] as CFDictionary, .bgra8Unorm_srgb, W, H, 0, &ref)
        let tex = CVMetalTextureGetTexture(ref!)!
        for c in controllers { c.time = (f - 1) / tl.fps; c.pause() }
        for s in slots {
            guard var mc = s.entity.components[ModelComponent.self], let m = tl.materials[s.name] else { continue }
            let v = sample(m.keys, f)
            if v[3] < 0.004 {
                var clear = UnlitMaterial(color: .black); clear.blending = .transparent(opacity: .init(floatLiteral: 0))
                clear.writesDepth = false
                mc.materials[s.index] = clear
            } else if m.kind == "unlit" {
                var u = UnlitMaterial(color: color(v[0], v[1], v[2]))
                u.blending = .transparent(opacity: .init(floatLiteral: Float(v[3])))
                mc.materials[s.index] = u
            } else if var p = s.original as? PhysicallyBasedMaterial {
                p.baseColor = .init(tint: color(v[0], v[1], v[2]))
                p.blending = v[3] < 0.999 ? .transparent(opacity: .init(floatLiteral: Float(v[3]))) : .opaque
                p.emissiveColor = .init(color: color(v[4], v[5], v[6])); p.emissiveIntensity = 1
                mc.materials[s.index] = p
            }
            s.entity.components.set(mc)
        }
        let c = sample(tl.camera, f)
        let az = c[0] * .pi / 180, el = c[1] * .pi / 180, size = c[2]
        let center = SIMD3<Float>(Float(c[3]), Float(c[5]), Float(-c[4]))
        let dir = SIMD3<Float>(Float(sin(az) * cos(el)), Float(sin(el)), Float(cos(az) * cos(el)))
        let right = simd_normalize(simd_cross(SIMD3<Float>(0, 1, 0), dir)), up = simd_cross(dir, right)
        let target = center + up * Float(tl.pic.up * size) + right * Float(tl.pic.x * size)
        let D: Float = 12, V0 = Float(tl.pic.v * size), V = aspect < 0.8 ? V0 * 0.8 / aspect : V0
        cam.camera.fieldOfViewInDegrees = 2 * atan(V / 2 / D) * 180 / .pi
        cam.camera.near = 1; cam.camera.far = 40
        cam.look(at: target, from: target + dir * D, relativeTo: nil)
        for (l, spec) in zip(lights, lightSpecs) { l.look(at: .zero, from: spec.1, relativeTo: cam) }
        for _ in 0..<(stills == nil ? 1 : 3) {
            let sem = DispatchSemaphore(value: 0)
            try renderer.updateAndRender(deltaTime: 0.0001, cameraOutput: try RealityRenderer.CameraOutput(.singleProjection(colorTexture: tex)), onComplete: { _ in sem.signal() })
            _ = sem.wait(timeout: .now() + 30)
        }
    }

    if let stills {
        try FileManager.default.createDirectory(atPath: a[3], withIntermediateDirectories: true)
        var pb: CVPixelBuffer?
        CVPixelBufferCreate(nil, W, H, kCVPixelFormatType_32BGRA, attrs as CFDictionary, &pb)
        for f in stills {
            try draw(f, into: pb!)
            CVPixelBufferLockBaseAddress(pb!, .readOnly)
            let info = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
            let cg = CGContext(data: CVPixelBufferGetBaseAddress(pb!), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb!),
                               space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!.makeImage()!
            try NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[3] + "/f\(String(format: "%04d", Int(f))).png"))
            CVPixelBufferUnlockBaseAddress(pb!, .readOnly)
        }
        print("stills", stills.count)
        return
    }

    let out = URL(fileURLWithPath: a[3])
    try? FileManager.default.removeItem(at: out)
    let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
    writer.shouldOptimizeForNetworkUse = true
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
        AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
        AVVideoCompressionPropertiesKey: rate.merging([AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                                          AVVideoMaxKeyFrameIntervalKey: Int(opt("gop") ?? "120")!, AVVideoAllowFrameReorderingKey: true, AVVideoExpectedSourceFrameRateKey: 24]) { a, _ in a }])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: attrs)
    writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
    let first = Int(opt("from") ?? "1")!, last = opt("to").map { Int($0)! } ?? tl.frames.last!
    let t0 = Date(); var n = 0
    for f in first...last {
        try autoreleasepool {
            while !input.isReadyForMoreMediaData { usleep(2000) }
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            try draw(Double(f), into: pb!)
            adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(f - first), timescale: CMTimeScale(tl.fps)))
        }
        n += 1
    }
    input.markAsFinished()
    let sem = DispatchSemaphore(value: 0)
    writer.finishWriting { sem.signal() }
    sem.wait()
    let bytes = (try? FileManager.default.attributesOfItem(atPath: out.path)[.size] as? Int) ?? 0
    print(out.lastPathComponent, n, "frames", String(format: "%.1f s to film, %.2f MB, %@", -t0.timeIntervalSinceNow, Double(bytes) / 1e6, "\(writer.status == .completed ? "ok" : "\(writer.error!)")"))
}
try MainActor.assumeIsolated { try run() }
