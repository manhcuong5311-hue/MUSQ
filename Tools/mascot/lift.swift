import Foundation
import Vision
import CoreImage
import AppKit

let args = CommandLine.arguments
let input = URL(fileURLWithPath: args[1]); let outDir = URL(fileURLWithPath: args[2])
let ci = CIImage(contentsOf: input)!
let handler = VNImageRequestHandler(ciImage: ci)
let req = VNGenerateForegroundInstanceMaskRequest()
try handler.perform([req])
guard let obs = req.results?.first else { print("no subject"); exit(1) }
let ctx = CIContext()
print("instances:", obs.allInstances.count)
for inst in obs.allInstances {
    let mask = try obs.generateScaledMaskForImage(forInstances: IndexSet(integer: inst), from: handler)
    let m = CIImage(cvPixelBuffer: mask)
    // bounding box of the mask
    let cg = ctx.createCGImage(m, from: m.extent)!
    let rep = NSBitmapImageRep(cgImage: cg)
    var minX = Int.max, minY = Int.max, maxX = 0, maxY = 0
    for y in stride(from: 0, to: rep.pixelsHigh, by: 2) { for x in stride(from: 0, to: rep.pixelsWide, by: 2) {
        if let c = rep.colorAt(x: x, y: y), c.redComponent > 0.5 { minX = min(minX,x); maxX = max(maxX,x); minY = min(minY,y); maxY = max(maxY,y) } } }
    print("inst \(inst): x \(minX)-\(maxX) y \(minY)-\(maxY)")
    let maskURL = outDir.appendingPathComponent("mask_\(inst).png")
    try ctx.writePNGRepresentation(of: m, to: maskURL, format: .L8, colorSpace: CGColorSpaceCreateDeviceGray())
}
