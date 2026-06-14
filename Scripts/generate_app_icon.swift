import AppKit
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconsetURL = root.appendingPathComponent("Assets/AppIcon.iconset", isDirectory: true)
let resourcesURL = root.appendingPathComponent("Resources", isDirectory: true)

try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: resourcesURL, withIntermediateDirectories: true)

struct IconOutput {
    let filename: String
    let pixels: Int
}

let outputs = [
    IconOutput(filename: "icon_16x16.png", pixels: 16),
    IconOutput(filename: "icon_16x16@2x.png", pixels: 32),
    IconOutput(filename: "icon_32x32.png", pixels: 32),
    IconOutput(filename: "icon_32x32@2x.png", pixels: 64),
    IconOutput(filename: "icon_128x128.png", pixels: 128),
    IconOutput(filename: "icon_128x128@2x.png", pixels: 256),
    IconOutput(filename: "icon_256x256.png", pixels: 256),
    IconOutput(filename: "icon_256x256@2x.png", pixels: 512),
    IconOutput(filename: "icon_512x512.png", pixels: 512),
    IconOutput(filename: "icon_512x512@2x.png", pixels: 1024)
]

func roundedRect(_ rect: NSRect, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func drawIcon(pixels: Int) -> NSBitmapImageRep {
    let size = CGFloat(pixels)
    let scale = size / 1024
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high

    let canvas = NSRect(x: 0, y: 0, width: size, height: size)
    NSColor.clear.setFill()
    canvas.fill()

    func r(_ value: CGFloat) -> CGFloat { value * scale }

    let tile = NSRect(x: r(112), y: r(112), width: r(800), height: r(800))
    let tilePath = roundedRect(tile, radius: r(190))

    NSGraphicsContext.current?.cgContext.setShadow(
        offset: CGSize(width: 0, height: -r(34)),
        blur: r(54),
        color: NSColor.black.withAlphaComponent(0.34).cgColor
    )

    NSGradient(colors: [
        NSColor(calibratedRed: 0.10, green: 0.17, blue: 0.24, alpha: 1),
        NSColor(calibratedRed: 0.07, green: 0.10, blue: 0.15, alpha: 1)
    ])!.draw(in: tilePath, angle: -90)

    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    NSColor.white.withAlphaComponent(0.10).setStroke()
    tilePath.lineWidth = r(4)
    tilePath.stroke()

    let glow = NSRect(x: r(208), y: r(246), width: r(608), height: r(360))
    let glowPath = roundedRect(glow, radius: r(180))
    NSGradient(colors: [
        NSColor(calibratedRed: 0.10, green: 0.78, blue: 1.0, alpha: 0.30),
        NSColor(calibratedRed: 0.36, green: 0.34, blue: 1.0, alpha: 0.12),
        NSColor.clear
    ])!.draw(in: glowPath, angle: 90)

    let bar = NSRect(x: r(226), y: r(414), width: r(572), height: r(196))
    let barPath = roundedRect(bar, radius: r(98))
    NSGraphicsContext.current?.cgContext.setShadow(
        offset: CGSize(width: 0, height: -r(18)),
        blur: r(30),
        color: NSColor.black.withAlphaComponent(0.28).cgColor
    )
    NSGradient(colors: [
        NSColor.white.withAlphaComponent(0.86),
        NSColor(calibratedRed: 0.78, green: 0.91, blue: 1.0, alpha: 0.70)
    ])!.draw(in: barPath, angle: -90)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    NSColor.white.withAlphaComponent(0.52).setStroke()
    barPath.lineWidth = r(3)
    barPath.stroke()

    let innerBar = NSRect(x: r(284), y: r(474), width: r(456), height: r(76))
    let innerPath = roundedRect(innerBar, radius: r(38))
    NSGradient(colors: [
        NSColor(calibratedRed: 0.10, green: 0.18, blue: 0.26, alpha: 0.94),
        NSColor(calibratedRed: 0.18, green: 0.33, blue: 0.42, alpha: 0.90)
    ])!.draw(in: innerPath, angle: -90)

    let dotY = r(310)
    for x in [r(396), r(512), r(628)] {
        let dot = NSBezierPath(ovalIn: NSRect(x: x - r(17), y: dotY - r(17), width: r(34), height: r(34)))
        NSColor.white.withAlphaComponent(0.78).setFill()
        dot.fill()
    }

    let highlight = NSRect(x: r(250), y: r(636), width: r(524), height: r(70))
    let highlightPath = roundedRect(highlight, radius: r(35))
    NSColor.white.withAlphaComponent(0.13).setFill()
    highlightPath.fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func writePNG(_ rep: NSBitmapImageRep, to url: URL) throws {
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    try data.write(to: url, options: .atomic)
}

for output in outputs {
    try writePNG(drawIcon(pixels: output.pixels), to: iconsetURL.appendingPathComponent(output.filename))
}

try writePNG(drawIcon(pixels: 1024), to: resourcesURL.appendingPathComponent("MagicBarIcon.png"))

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = [
    "-c", "icns",
    iconsetURL.path,
    "-o", resourcesURL.appendingPathComponent("AppIcon.icns").path
]
try process.run()
process.waitUntilExit()

guard process.terminationStatus == 0 else {
    throw CocoaError(.fileWriteUnknown)
}
