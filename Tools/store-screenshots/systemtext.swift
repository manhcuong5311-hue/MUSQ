// Lines of text in the system font, as pictures, for the languages SF Pro has no letters for: the system picks its own heavy
// Korean, Japanese and Traditional Chinese beside SF, the way the app itself looks. make_set.py compiles and runs it.
// stdin: [{"text","lang","size","weight","track","color":[r,g,b],"out"?}]   stdout: [{"width","top","bottom","baseline"}]
// `out` is written when it is given: the baseline is `baseline` px below the picture's top, the text starts 20 px in.
import AppKit

struct Line: Decodable {
    var text, lang: String
    var size: Double
    var weight: String
    var track: Double
    var color: [Double]
    var out: String?
}
struct Size: Encodable { var width, top, bottom, baseline: Double }

let weights: [String: NSFont.Weight] = ["medium": .medium, "semibold": .semibold, "bold": .bold, "heavy": .heavy, "black": .black]
let lines = try JSONDecoder().decode([Line].self, from: FileHandle.standardInput.readDataToEndOfFile())
var sizes: [Size] = []
for l in lines {
    let text = NSAttributedString(string: l.text, attributes: [
        .font: NSFont.systemFont(ofSize: l.size, weight: weights[l.weight]!),
        .foregroundColor: NSColor(srgbRed: l.color[0] / 255, green: l.color[1] / 255, blue: l.color[2] / 255, alpha: 1),
        .kern: l.track * l.size,
        NSAttributedString.Key(kCTLanguageAttributeName as String): l.lang,
    ])
    let line = CTLineCreateWithAttributedString(text)
    let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    let width = CTLineGetTypographicBounds(line, nil, nil, nil) - l.track * l.size
    let above = ceil(ink.maxY) + 20, below = ceil(-ink.minY) + 20
    sizes.append(Size(width: width, top: ink.maxY, bottom: -ink.minY, baseline: above))
    guard let out = l.out else { continue }
    let w = Int(ceil(width)) + 40, h = Int(above + max(below, 20))
    let bitmap = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    bitmap.textPosition = CGPoint(x: 20, y: Double(h) - above)
    CTLineDraw(line, bitmap)
    try NSBitmapImageRep(cgImage: bitmap.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
}
FileHandle.standardOutput.write(try JSONEncoder().encode(sizes))
