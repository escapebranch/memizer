// Draws docs/banner.png: the 1200×630 card at the top of the README, also
// used by the website as its link preview (assets/og.png there). Run from
// the repository root on a Mac, after the screenshots exist:
//
//     swift tool/make_banner.swift
//
// The mark uses the same numbers as lib/core/widgets/logo_mark.dart.
import AppKit
import CoreText

let width = 1200.0, height = 630.0

func grey(_ value: Int, _ alpha: Double = 1) -> NSColor {
    NSColor(srgbRed: Double(value) / 255, green: Double(value) / 255, blue: Double(value) / 255, alpha: alpha)
}
let background = grey(0x0a), white = grey(0xfa), muted = grey(0xa3), faint = grey(0x73)

// Uncut Sans is a variable font: register the file, then ask for a weight.
CTFontManagerRegisterFontsForURL(
    URL(fileURLWithPath: "assets/fonts/UncutSans-Variable.ttf") as CFURL, .process, nil)

func uncut(_ size: Double, weight: Double) -> NSFont {
    let wght = 0x7767_6874  // the four letters "wght" as a number
    let descriptor = NSFontDescriptor(fontAttributes: [
        .family: "Uncut Sans Variable",
        .variation: [wght: weight],
    ])
    return NSFont(descriptor: descriptor, size: size) ?? .boldSystemFont(ofSize: size)
}

let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

// ── Backdrop: graphite, a soft steel glow from the top, a faint grid ─────
background.setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()
NSGradient(colors: [
    NSColor(srgbRed: 0.38, green: 0.65, blue: 0.98, alpha: 0.16),
    NSColor(srgbRed: 0.38, green: 0.65, blue: 0.98, alpha: 0),
])!.draw(
    fromCenter: NSPoint(x: width * 0.45, y: height + 120), radius: 0,
    toCenter: NSPoint(x: width * 0.45, y: height + 120), radius: 620, options: [])
grey(0xff, 0.035).setStroke()
for x in stride(from: 0.0, through: width, by: 60) {
    NSBezierPath.strokeLine(from: NSPoint(x: x + 0.5, y: 0), to: NSPoint(x: x + 0.5, y: height))
}
for y in stride(from: 0.0, through: height, by: 60) {
    NSBezierPath.strokeLine(from: NSPoint(x: 0, y: y + 0.5), to: NSPoint(x: width, y: y + 0.5))
}

// ── Phones: two screenshots in rounded bezels, cut off by the bottom edge ─
func phone(_ file: String, x: Double, top: Double, phoneWidth: Double, degrees: Double) {
    guard let image = NSImage(contentsOfFile: "docs/screenshots/\(file).png") else {
        print("Missing docs/screenshots/\(file).png: run the screenshot generator first")
        return
    }
    let phoneHeight = phoneWidth * 2340 / 1080
    let context = NSGraphicsContext.current!
    context.saveGraphicsState()
    let transform = NSAffineTransform()
    transform.translateX(by: x + phoneWidth / 2, yBy: top - phoneHeight / 2)
    transform.rotate(byDegrees: degrees)
    transform.translateX(by: -phoneWidth / 2, yBy: -phoneHeight / 2)
    transform.concat()

    let bezel = NSRect(x: -7, y: -7, width: phoneWidth + 14, height: phoneHeight + 14)
    grey(0x17).setFill()
    NSBezierPath(roundedRect: bezel, xRadius: 36, yRadius: 36).fill()
    grey(0xff, 0.16).setStroke()
    NSBezierPath(roundedRect: bezel, xRadius: 36, yRadius: 36).stroke()

    let screen = NSRect(x: 0, y: 0, width: phoneWidth, height: phoneHeight)
    NSBezierPath(roundedRect: screen, xRadius: 30, yRadius: 30).addClip()
    image.draw(in: screen)
    context.restoreGraphicsState()
}
phone("sounds-light", x: 930, top: 520, phoneWidth: 230, degrees: -5)
phone("vault-dark", x: 730, top: 570, phoneWidth: 250, degrees: 4)

// ── The mark and the words ──────────────────────────────────────────────
/// Draws the mark with its top-left corner at (x, top), `size` points tall.
/// Its numbers have y pointing down and AppKit's points up, hence the flip.
func drawMark(x: Double, top: Double, size: Double) {
    let scale = size / 100
    func polygon(_ points: [(Double, Double)]) {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: x + points[0].0 * scale, y: top - points[0].1 * scale))
        for p in points.dropFirst() {
            path.line(to: NSPoint(x: x + p.0 * scale, y: top - p.1 * scale))
        }
        path.close()
        path.fill()
    }
    white.setFill()
    polygon([(0, 0), (26, 0), (26, 100), (0, 100)])
    polygon([(84, 0), (110, 0), (110, 100), (84, 100)])
    polygon([(0, 0), (26, 0), (68, 100), (42, 100)])
    polygon([(110, 0), (84, 0), (42, 100), (68, 100)])
    polygon([(120, 74), (146, 74), (146, 100), (120, 100)])
}

func draw(_ text: String, font: NSFont, color: NSColor, x: Double, baseline: Double, tracking: Double = 0) {
    NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .kern: tracking])
        .draw(at: NSPoint(x: x, y: baseline + font.descender))
}

let left = 80.0
drawMark(x: left, top: height - 84, size: 44)
draw("ESCAPEBRANCH", font: uncut(15, weight: 700), color: faint, x: left + 84, baseline: height - 118, tracking: 3.4)

draw("Memizer.", font: uncut(124, weight: 700), color: white, x: left - 6, baseline: 330, tracking: -5)
draw("Your memes,", font: uncut(58, weight: 400), color: muted, x: left - 2, baseline: 250, tracking: -1.8)
draw("out of your gallery.", font: uncut(58, weight: 400), color: muted, x: left - 2, baseline: 186, tracking: -1.8)
draw("A PRIVATE MEME VAULT FOR ANDROID", font: uncut(15, weight: 700), color: faint, x: left, baseline: 96, tracking: 3.4)

NSGraphicsContext.current?.flushGraphics()
try! bitmap.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "docs/banner.png"))
print("Wrote docs/banner.png")
