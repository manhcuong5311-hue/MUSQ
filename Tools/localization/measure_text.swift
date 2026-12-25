// measure_text.swift: text measures for pills.py (2026-12-15).
//
// CoreText on the Mac, in the faces the app draws: the system font for the
// cue pills and the x-ray captions, the monospaced one for the mistake
// banner and the muscle legend, with each language's own fallback fonts for
// Chinese, Japanese and Korean. The lab's screenshots put it within about
// 2-4 pt of the phone. A pill job runs the app's fit rule: `fit` below is a
// copy of `PillFitter` in GymWorkout/DesignSystem/Components.swift, with
// NSFont for UIFont. Keep the two in step.
//
//   swift measure_text.swift REQUEST.json RESULT.json
//
// REQUEST {"pills": {"size": 12, "pad": 12, "min": 96, "bold": false,
//                    "jobs": [[words, english, lang], ...]},
//          "texts": [[words, face, size, weight, tracking, lang, width], ...]}
// face is "ui" or "mono", weight "medium", "semibold" or "bold"; a width of
// 0 measures one line.
// RESULT {"pills": [{kind, size, room, single, singleHeight, english, width, height, lines,
//                    parts}, ...],
//         "texts": [{lines, widest, single, height, parts}, ...]}
// kind is "one", "shrunk", "two" or "overflow"; width and height are the
// words' own, without the pill's padding; parts are the lines' words.

import AppKit
import CoreText
import Foundation

// MARK: - The app's rule (PillFitter)

let widthAllowance: CGFloat = 1.10
let smallestScale: CGFloat = 10.5 / 12
let sizeStep: CGFloat = 0.5
let lastResortScale: CGFloat = 0.8
let slack: CGFloat = 1

struct Fit {
    var kind: String
    var size: CGFloat
    var room: CGFloat
    /// Lines at the room less the slack, as the rule counts them.
    var lines = 1
}

/// `PillFitter.work`, line for line.
func fit(_ text: String, english: String, lang: String, size fontSize: CGFloat, pad paddingH: CGFloat,
         minimum minimumWidth: CGFloat, bold: Bool) -> Fit {
    let englishPill = width(english, size: fontSize, bold: bold, lang: "en") + 2 * paddingH
    let room = max(widthAllowance * englishPill, minimumWidth) - 2 * paddingH
    if width(text, size: fontSize, bold: bold, lang: lang) + slack <= room {
        return Fit(kind: "one", size: fontSize, room: room)
    }
    var size = fontSize - sizeStep
    while size >= fontSize * smallestScale - 0.001 {
        if width(text, size: size, bold: bold, lang: lang) + slack <= room {
            return Fit(kind: "shrunk", size: size, room: room)
        }
        size -= sizeStep
    }
    let lines = layout(text, font: font(fontSize, weight: bold ? .bold : .semibold, mono: false, lang: lang),
                       tracking: 0, lang: lang, width: room - slack).parts.count
    return Fit(kind: lines <= 2 ? "two" : "overflow", size: fontSize, room: room, lines: lines)
}

// MARK: - Measuring

var fonts: [String: CTFont] = [:]

/// The system face (or its monospaced cut) with `lang`'s fallback fonts.
func font(_ size: CGFloat, weight: NSFont.Weight, mono: Bool, lang: String) -> CTFont {
    let key = "\(size)|\(weight.rawValue)|\(mono)|\(lang)"
    if let known = fonts[key] { return known }
    let base: CTFont = mono ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                            : NSFont.systemFont(ofSize: size, weight: weight)
    var made = base
    if let cascade = CTFontCopyDefaultCascadeListForLanguages(base, [lang] as CFArray) {
        let descriptor = CTFontDescriptorCreateWithAttributes([kCTFontCascadeListAttribute: cascade] as CFDictionary)
        made = CTFontCreateCopyWithAttributes(base, size, nil, descriptor)
    }
    fonts[key] = made
    return made
}

func string(_ text: String, font: CTFont, tracking: CGFloat, lang: String) -> CFAttributedString {
    var attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTLanguageAttributeName as String): lang,
    ]
    if tracking != 0 { attributes[NSAttributedString.Key(kCTKernAttributeName as String)] = tracking }
    return NSAttributedString(string: text, attributes: attributes) as CFAttributedString
}

func width(_ text: String, size: CGFloat, bold: Bool, lang: String) -> CGFloat {
    let f = font(size, weight: bold ? .bold : .semibold, mono: false, lang: lang)
    return CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(string(text, font: f, tracking: 0, lang: lang)), nil, nil, nil))
}

struct Layout {
    var parts: [String]
    var widest: CGFloat
    var single: CGFloat
    var height: CGFloat
}

/// The words broken to `width` as CoreText breaks them (0: one line).
func layout(_ text: String, font f: CTFont, tracking: CGFloat, lang: String, width maxWidth: CGFloat) -> Layout {
    let attributed = string(text, font: f, tracking: tracking, lang: lang)
    let single = CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(attributed), nil, nil, nil))
    let baseHeight = CTFontGetAscent(f) + CTFontGetDescent(f) + CTFontGetLeading(f)
    let typesetter = CTTypesetterCreateWithAttributedString(attributed)
    let length = CFAttributedStringGetLength(attributed)
    let units = Array(text.utf16)
    var start = 0
    var parts: [String] = []
    var widest: CGFloat = 0, height: CGFloat = 0
    while start < length {
        let count = maxWidth > 0 ? max(CTTypesetterSuggestLineBreak(typesetter, start, Double(maxWidth)), 1) : length - start
        let line = CTTypesetterCreateLine(typesetter, CFRange(location: start, length: count))
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let w = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading)) - CGFloat(CTLineGetTrailingWhitespaceWidth(line))
        widest = max(widest, w)
        height += max(baseHeight, ascent + descent + leading)
        parts.append(String(decoding: units[start..<start + count], as: UTF16.self))
        start += count
    }
    return Layout(parts: parts, widest: widest, single: single, height: height)
}

func weight(_ name: String) -> NSFont.Weight {
    switch name {
    case "regular": return .regular
    case "medium": return .medium
    case "bold": return .bold
    default: return .semibold
    }
}

// MARK: - Jobs

let args = CommandLine.arguments
guard args.count == 3 else {
    FileHandle.standardError.write("usage: swift measure_text.swift REQUEST.json RESULT.json\n".data(using: .utf8)!)
    exit(2)
}
let request = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: args[1]))) as! [String: Any]
var result: [String: Any] = [:]

func number(_ value: Any?) -> CGFloat { CGFloat((value as? NSNumber)?.doubleValue ?? 0) }
func round2(_ value: CGFloat) -> Double { (Double(value) * 100).rounded() / 100 }

if let pills = request["pills"] as? [String: Any] {
    let size = number(pills["size"]), pad = number(pills["pad"]), minimum = number(pills["min"])
    let bold = pills["bold"] as? Bool ?? false
    var out: [[String: Any]] = []
    for job in pills["jobs"] as! [[String]] {
        let (text, english, lang) = (job[0], job[1], job[2])
        let made = fit(text, english: english, lang: lang, size: size, pad: pad, minimum: minimum, bold: bold)
        let face = font(made.size, weight: bold ? .bold : .semibold, mono: false, lang: lang)
        // What SwiftUI is given: one line at its own width, or the room.
        let drawn = layout(text, font: face, tracking: 0, lang: lang, width: made.kind == "two" || made.kind == "overflow" ? made.room : 0)
        let fullSize = layout(text, font: font(size, weight: bold ? .bold : .semibold, mono: false, lang: lang),
                              tracking: 0, lang: lang, width: 0)
        let row: [String: Any] = [
            "kind": made.kind, "size": round2(made.size), "room": round2(made.room),
            "single": round2(fullSize.single), "singleHeight": round2(fullSize.height),
            "english": round2(width(english, size: size, bold: bold, lang: "en")),
            "width": round2(made.kind == "overflow" ? made.room : drawn.widest),
            "height": round2(made.kind == "overflow" ? 2 * fullSize.height : drawn.height),
            // An overflow's own count: the lines it would need at the pill's size.
            "lines": made.kind == "overflow" ? made.lines : drawn.parts.count,
            "parts": drawn.parts,
        ]
        out.append(row)
    }
    result["pills"] = out
}

if let texts = request["texts"] as? [[Any]] {
    var out: [[String: Any]] = []
    for job in texts {
        let text = job[0] as! String, face = job[1] as! String
        let size = number(job[2]), tracking = number(job[4]), maxWidth = number(job[6])
        let lang = job[5] as! String
        let f = font(size, weight: weight(job[3] as! String), mono: face == "mono", lang: lang)
        let made = layout(text, font: f, tracking: tracking, lang: lang, width: maxWidth)
        out.append(["lines": made.parts.count, "widest": round2(made.widest), "single": round2(made.single),
                    "height": round2(made.height), "parts": made.parts])
    }
    result["texts"] = out
}

try JSONSerialization.data(withJSONObject: result).write(to: URL(fileURLWithPath: args[2]))
