// Draws the stand-in memes used for screenshots, into samples/. They are
// original drawings, so the screenshots can be published freely. Run from
// the repository root on a Mac:
//
//     swift tool/screenshots/make_samples.swift
import AppKit

struct Sample {
    let name: String
    let top: String
    let bottom: String
    let background: (Double, Double, Double)
    let mood: Int  // which face to draw
}

let samples: [Sample] = [
    Sample(name: "01", top: "WHEN THE BUILD", bottom: "PASSES FIRST TRY", background: (0.98, 0.80, 0.18), mood: 0),
    Sample(name: "02", top: "IT WORKS", bottom: "ON MY MACHINE", background: (0.25, 0.47, 0.95), mood: 1),
    Sample(name: "03", top: "MONDAY", bottom: "AGAIN", background: (0.93, 0.33, 0.31), mood: 2),
    Sample(name: "04", top: "ONE MORE", bottom: "EPISODE", background: (0.15, 0.68, 0.52), mood: 3),
    Sample(name: "05", top: "NO THOUGHTS", bottom: "JUST VIBES", background: (0.62, 0.42, 0.92), mood: 0),
    Sample(name: "06", top: "DEADLINE?", bottom: "WHAT DEADLINE", background: (0.98, 0.55, 0.20), mood: 1),
    Sample(name: "07", top: "ME EXPLAINING", bottom: "MY FOLDERS", background: (0.10, 0.10, 0.12), mood: 3),
    Sample(name: "08", top: "404: MOTIVATION", bottom: "NOT FOUND", background: (0.93, 0.36, 0.62), mood: 2),
    Sample(name: "09", top: "SEND", bottom: "SNACKS", background: (0.20, 0.72, 0.86), mood: 0),
    Sample(name: "10", top: "FRIDAY", bottom: "DEPLOY", background: (0.55, 0.75, 0.25), mood: 2),
    Sample(name: "11", top: "I SAVED IT", bottom: "SOMEWHERE", background: (0.85, 0.85, 0.88), mood: 1),
    Sample(name: "12", top: "LOW BATTERY", bottom: "HIGH HOPES", background: (0.35, 0.30, 0.75), mood: 3),
]

let size = 600.0
let impact = NSFont(name: "Impact", size: 62) ?? .boldSystemFont(ofSize: 62)

func caption(_ text: String, y: Double) {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    // Classic meme lettering: white with a black outline.
    let attributes: [NSAttributedString.Key: Any] = [
        .font: impact, .foregroundColor: NSColor.white,
        .strokeColor: NSColor.black, .strokeWidth: -4.0, .paragraphStyle: style,
    ]
    NSAttributedString(string: text, attributes: attributes)
        .draw(in: NSRect(x: 10, y: y, width: size - 20, height: 80))
}

func face(mood: Int, dark: Bool) {
    let skin = dark ? NSColor(white: 0.95, alpha: 1) : NSColor(white: 1, alpha: 0.92)
    let ink = NSColor(white: 0.07, alpha: 1)
    skin.setFill()
    NSBezierPath(ovalIn: NSRect(x: 180, y: 170, width: 240, height: 240)).fill()
    ink.setFill()
    ink.setStroke()
    switch mood {
    case 0:  // delighted
        NSBezierPath(ovalIn: NSRect(x: 240, y: 310, width: 30, height: 40)).fill()
        NSBezierPath(ovalIn: NSRect(x: 330, y: 310, width: 30, height: 40)).fill()
        let smile = NSBezierPath()
        smile.appendArc(withCenter: NSPoint(x: 300, y: 270), radius: 60, startAngle: 200, endAngle: 340)
        smile.lineWidth = 12
        smile.stroke()
    case 1:  // sunglasses
        NSBezierPath(roundedRect: NSRect(x: 215, y: 300, width: 75, height: 45), xRadius: 10, yRadius: 10).fill()
        NSBezierPath(roundedRect: NSRect(x: 310, y: 300, width: 75, height: 45), xRadius: 10, yRadius: 10).fill()
        NSRect(x: 205, y: 328, width: 190, height: 10).fill()
        NSRect(x: 260, y: 235, width: 80, height: 12).fill()
    case 2:  // tired
        NSRect(x: 230, y: 320, width: 50, height: 10).fill()
        NSRect(x: 320, y: 320, width: 50, height: 10).fill()
        let frown = NSBezierPath()
        frown.appendArc(withCenter: NSPoint(x: 300, y: 200), radius: 50, startAngle: 40, endAngle: 140)
        frown.lineWidth = 12
        frown.stroke()
    default:  // wide-eyed
        NSBezierPath(ovalIn: NSRect(x: 225, y: 295, width: 55, height: 55)).fill()
        NSBezierPath(ovalIn: NSRect(x: 320, y: 295, width: 55, height: 55)).fill()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: 245, y: 320, width: 18, height: 18)).fill()
        NSBezierPath(ovalIn: NSRect(x: 340, y: 320, width: 18, height: 18)).fill()
        ink.setFill()
        NSBezierPath(ovalIn: NSRect(x: 280, y: 215, width: 40, height: 45)).fill()
    }
}

for sample in samples {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let (r, g, b) = sample.background
    NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: size, height: size).fill()
    // A lighter disc behind the face gives the flat colour some depth.
    NSColor(white: 1, alpha: 0.14).setFill()
    NSBezierPath(ovalIn: NSRect(x: 110, y: 100, width: 380, height: 380)).fill()
    face(mood: sample.mood, dark: r + g + b < 0.6)
    caption(sample.top, y: size - 100)
    caption(sample.bottom, y: 18)
    NSGraphicsContext.current?.flushGraphics()
    let png = bitmap.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: "tool/screenshots/samples/\(sample.name).png"))
}
print("Wrote \(samples.count) samples")
