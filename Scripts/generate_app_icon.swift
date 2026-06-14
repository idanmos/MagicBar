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
        NSColor(calibratedRed: 0.08, green: 0.09, blue: 0.11, alpha: 1),
        NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.20, alpha: 1)
    ])!.draw(in: tilePath, angle: -90)

    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    NSColor.white.withAlphaComponent(0.16).setStroke()
    tilePath.lineWidth = r(4)
    tilePath.stroke()

    let glow = NSRect(x: r(194), y: r(260), width: r(636), height: r(390))
    let glowPath = roundedRect(glow, radius: r(180))
    NSGradient(colors: [
        NSColor(calibratedRed: 0.08, green: 0.64, blue: 1.0, alpha: 0.38),
        NSColor(calibratedRed: 0.20, green: 0.35, blue: 1.0, alpha: 0.10),
        NSColor.clear
    ])!.draw(in: glowPath, angle: 90)

    let bar = NSRect(x: r(206), y: r(392), width: r(612), height: r(226))
    let barPath = roundedRect(bar, radius: r(113))
    NSGraphicsContext.current?.cgContext.setShadow(
        offset: CGSize(width: 0, height: -r(22)),
        blur: r(36),
        color: NSColor.black.withAlphaComponent(0.34).cgColor
    )
    NSGradient(colors: [
        NSColor(calibratedWhite: 1.0, alpha: 0.98),
        NSColor(calibratedRed: 0.72, green: 0.88, blue: 1.0, alpha: 0.96)
    ])!.draw(in: barPath, angle: -90)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    NSColor.white.withAlphaComponent(0.72).setStroke()
    barPath.lineWidth = r(5)
    barPath.stroke()

    let appColors = [
        NSColor(calibratedRed: 0.08, green: 0.50, blue: 1.0, alpha: 1),
        NSColor(calibratedRed: 0.10, green: 0.78, blue: 0.96, alpha: 1),
        NSColor(calibratedRed: 0.42, green: 0.36, blue: 1.0, alpha: 1),
        NSColor(calibratedRed: 0.18, green: 0.82, blue: 0.48, alpha: 1)
    ]

    for (index, color) in appColors.enumerated() {
        let x = r(334 + CGFloat(index) * 118)
        let appRect = NSRect(x: x, y: r(468), width: r(74), height: r(74))
        let appPath = roundedRect(appRect, radius: r(20))
        NSGradient(colors: [
            color.highlight(withLevel: 0.18) ?? color,
            color.shadow(withLevel: 0.14) ?? color
        ])!.draw(in: appPath, angle: -90)

        NSColor.white.withAlphaComponent(0.42).setStroke()
        appPath.lineWidth = r(2)
        appPath.stroke()
    }

    let dotY = r(304)
    for x in [r(384), r(512), r(640)] {
        let dot = NSBezierPath(ovalIn: NSRect(x: x - r(21), y: dotY - r(21), width: r(42), height: r(42)))
        NSColor.white.withAlphaComponent(0.92).setFill()
        dot.fill()
    }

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
