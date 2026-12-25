// Films the app's stretches for the website, one silent square loop each, drawn by RealityKit as the app draws them:
// the studio light (NeutralStudio.hdr), the charcoal skin, two rims (USDZViewport.swift, ModelLook.swift), on the grey
// ground of the site's exercise cards.
//
//   swiftc -O stretch_video.swift -o <scratch>/stretch_video
//   stretch_video <models folder> <NeutralStudio.hdr> <loops.json> <out folder> [size=540] [h=<size>] [ground=app] [q=0.55] [stills=1] [id ...]
//
// The models folder needs Models/Stretch and Models/Shared side by side in one place (links will do). ground=app draws the
// app's own stage (ModelLook, modelGroundSpot) instead of the site's cards, for the film inside the home page's phone.
//
// Writes <id>.mp4 (not with stills=1) and <id>.png, the moment the app's own tile shows. Framings: loops.py.
import AVFoundation
import AppKit
import CoreImage
import Foundation
import Metal
import RealityKit
import simd

struct Loop: Decodable { let res: String; let yaw, pitch, zoom: Float; let off: [Float]; let still: Double; let frames: Int; let fps: Double }

// The bind pose's box, the same for every stretch model (stretch_frame.py), and the app's camera.
let longest: Float = 1.89009, center = SIMD3<Float>(0.00003, 0.94604, 0.11135)
let distance: Float = 2.05, fov: Float = 32
let skin = NSColor(srgbRed: 0x4A / 255, green: 0x4E / 255, blue: 0x55 / 255, alpha: 1)

/// The site's --studio gradient: radial-gradient(120% 95% at 50% 32%, …).
func studio(_ w: Int, _ h: Int, app: Bool) -> [UInt8] {
    let stops: [(Double, SIMD3<Double>)] = app ? [(0, [163, 168, 176]), (1, [44, 47, 51])]
        : [(0, [163, 168, 176]), (0.42, [117, 122, 130]), (0.82, [63, 67, 73]), (1, [44, 47, 51])]
    let middle = app ? 0.40 : 0.32
    var px = [UInt8](repeating: 255, count: w * h * 4)
    var noise = SystemRandomNumberGenerator()
    for y in 0..<h {
        for x in 0..<w {
            let dx = (Double(x) + 0.5) / Double(w) - 0.5, dy = (Double(y) + 0.5) / Double(h) - middle
            let t = min(1, ((dx / 1.2) * (dx / 1.2) + (dy / 0.95) * (dy / 0.95)).squareRoot())
            var i = 0
            while i < stops.count - 2 && t > stops[i + 1].0 { i += 1 }
            let k = (t - stops[i].0) / (stops[i + 1].0 - stops[i].0)
            let c = stops[i].1 + (stops[i + 1].1 - stops[i].1) * k
            let d = Double.random(in: 0..<1, using: &noise)  // dithered, so the slow ramp doesn't band
            let o = (y * w + x) * 4
            px[o] = UInt8(c.z + d); px[o + 1] = UInt8(c.y + d); px[o + 2] = UInt8(c.x + d)
        }
    }
    return px
}

@MainActor func run() async throws {
    let a = CommandLine.arguments
    func opt(_ name: String) -> String? { a.first { $0.hasPrefix(name + "=") }.map { String($0.dropFirst(name.count + 1)) } }
    let loops = try JSONDecoder().decode([String: Loop].self, from: Data(contentsOf: URL(fileURLWithPath: a[3])))
    let wanted = a.dropFirst(5).filter { !$0.contains("=") }
    let W = Int(opt("size") ?? "540")!, H = opt("h").map { Int($0)! } ?? W, stillsOnly = opt("stills") != nil
    let quality = Double(opt("q") ?? "0.55")!

    let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, nil)!
    let light = try await EnvironmentResource(equirectangular: CGImageSourceCreateImageAtIndex(src, 0, nil)!)
    let dev = MTLCreateSystemDefaultDevice()!
    let ci = CIContext(mtlDevice: dev, options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])
    let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    let ground = studio(W * 2, H * 2, app: opt("ground") == "app"), whole = CGRect(x: 0, y: 0, width: W, height: H)
    // Drawn at twice the size and scaled down: clean edges.
    let td = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: W * 2, height: H * 2, mipmapped: false)
    td.usage = [.renderTarget, .shaderRead]; td.storageMode = .shared
    let tex = dev.makeTexture(descriptor: td)!

    for id in wanted.isEmpty ? loops.keys.sorted() : Array(wanted) {
        let l = loops[id]!
        let model = try await Entity(contentsOf: URL(fileURLWithPath: a[1] + "/" + l.res + ".usdc"))
        let renderer = try RealityRenderer()
        renderer.cameraSettings.colorBackground = .outputTexture()
        let pivot = Entity(); renderer.entities.append(pivot)
        let cam = PerspectiveCamera(); cam.camera.fieldOfViewInDegrees = fov; cam.position = [0, 0, distance]
        renderer.entities.append(cam); renderer.activeCamera = cam
        let studioLight = Entity()
        studioLight.components.set(ImageBasedLightComponent(source: .single(light), intensityExponent: 0))
        pivot.addChild(studioLight); pivot.addChild(model)
        for (power, from) in [(6500, [1.7, 0.9, -1.6]), (5200, [-1.7, 0.7, -1.5])] as [(Float, SIMD3<Float>)] {
            let rim = DirectionalLight(); rim.light.intensity = power
            rim.look(at: .zero, from: from, relativeTo: nil); renderer.entities.append(rim)
        }
        var controllers: [AnimationPlaybackController] = []
        func dress(_ e: Entity, rig: Bool, shoe: Bool) {
            let rig = rig || e.name == "Anatomy_MasterRig", shoe = shoe || e.name.contains("Sneaker")
            if e.name == "DARK_Floor" { e.isEnabled = false }
            e.components.set(ImageBasedLightReceiverComponent(imageBasedLight: studioLight))
            if let clip = e.availableAnimations.first { controllers.append(e.playAnimation(clip.repeat())) }
            if rig, !shoe, var mc = e.components[ModelComponent.self] {
                mc.materials = mc.materials.map { m in
                    guard var p = m as? PhysicallyBasedMaterial else { return m }
                    p.specular = .init(floatLiteral: 0.1)
                    if p.baseColor.texture == nil, let c = p.baseColor.tint.usingColorSpace(.sRGB),
                       max(c.redComponent, c.greenComponent, c.blueComponent) < 0.2,
                       abs(c.redComponent - c.greenComponent) < 0.02, abs(c.greenComponent - c.blueComponent) < 0.02 {
                        p.baseColor = .init(tint: skin)
                    }
                    return p
                }
                e.components.set(mc)
            }
            e.children.forEach { dress($0, rig: rig, shoe: shoe) }
        }
        dress(model, rig: false, shoe: false)
        let scale = l.zoom / longest
        model.scale = SIMD3(repeating: scale)
        model.position = -center * scale + SIMD3(l.off[0], l.off[1], l.off[2])
        pivot.transform.rotation = simd_quatf(angle: l.pitch, axis: [1, 0, 0]) * simd_quatf(angle: l.yaw, axis: [0, 1, 0])

        func draw(_ seconds: Double, passes: Int = 1) throws -> CIImage {
            for c in controllers { c.time = seconds; c.pause() }
            for _ in 0..<passes {
                ground.withUnsafeBytes { tex.replace(region: MTLRegionMake2D(0, 0, W * 2, H * 2), mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: W * 8) }
                let sem = DispatchSemaphore(value: 0)
                try renderer.updateAndRender(deltaTime: 0.0001, cameraOutput: try RealityRenderer.CameraOutput(.singleProjection(colorTexture: tex)), onComplete: { _ in sem.signal() })
                _ = sem.wait(timeout: .now() + 30)
            }
            var px = [UInt8](repeating: 0, count: W * H * 16)
            tex.getBytes(&px, bytesPerRow: W * 8, from: MTLRegionMake2D(0, 0, W * 2, H * 2), mipmapLevel: 0)
            let big = CIImage(bitmapData: Data(px), bytesPerRow: W * 8, size: CGSize(width: W * 2, height: H * 2), format: .BGRA8, colorSpace: srgb)
            return big.applyingFilter("CILanczosScaleTransform", parameters: ["inputScale": 0.5]).cropped(to: whole)
        }

        _ = try draw(l.still, passes: 4)
        let poster = ci.createCGImage(try draw(l.still, passes: 2), from: whole)!
        try NSBitmapImageRep(cgImage: poster).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[4] + "/\(id).png"))
        if stillsOnly { print(id, "still"); continue }

        let out = URL(fileURLWithPath: a[4] + "/\(id).mp4")
        try? FileManager.default.removeItem(at: out)
        let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
            AVVideoCompressionPropertiesKey: [AVVideoQualityKey: quality, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                                              AVVideoMaxKeyFrameIntervalKey: 240, AVVideoAllowFrameReorderingKey: true, AVVideoExpectedSourceFrameRateKey: 24]])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H,
            kCVPixelBufferMetalCompatibilityKey as String: true, kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]])
        writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
        let t0 = Date()
        for f in 0..<l.frames {
            try autoreleasepool {
                while !input.isReadyForMoreMediaData { usleep(2000) }
                var pb: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
                ci.render(try draw(Double(f) / l.fps), to: pb!, bounds: whole, colorSpace: srgb)
                adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(l.fps)))
            }
        }
        input.markAsFinished()
        await writer.finishWriting()
        let bytes = (try? FileManager.default.attributesOfItem(atPath: out.path)[.size] as? Int) ?? 0
        print(id, l.frames, "frames", String(format: "%.0f s to film, %.0f KB, %@", -t0.timeIntervalSinceNow, Double(bytes) / 1e3, writer.status == .completed ? "ok" : "\(writer.error!)"))
    }
}
try await run()
