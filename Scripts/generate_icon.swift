#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

/// Generates a 100% original clean-room KidsArt macOS AppIcon.icns using CoreGraphics + iconutil.
func renderIcon(size: Int) -> CGImage? {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    // macOS icon safe inset rounded squircle
    let inset = s * 0.08
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let corner = rect.width * 0.22
    let bgPath = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    // Cheerful sky-to-sunset gradient background
    let gradColors = [
        CGColor(red: 0.14, green: 0.62, blue: 0.98, alpha: 1.0),
        CGColor(red: 0.56, green: 0.24, blue: 0.92, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: gradColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    }

    // Playful paint splatters
    let splatters: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0.24, 0.78, 0.09, 1.00, 0.84, 0.00), // Yellow
        (0.76, 0.76, 0.08, 1.00, 0.30, 0.58), // Pink
        (0.80, 0.28, 0.07, 0.18, 0.85, 0.38), // Green
        (0.22, 0.26, 0.06, 1.00, 0.48, 0.00)  // Orange
    ]
    for (nx, ny, nr, r, g, b) in splatters {
        ctx.setFillColor(red: r, green: g, blue: b, alpha: 0.92)
        let rad = s * nr
        ctx.fillEllipse(in: CGRect(x: s * nx - rad, y: s * ny - rad, width: rad * 2, height: rad * 2))
    }

    // Crisp white central art sheet / palette oval
    let sheetRect = CGRect(x: s * 0.22, y: s * 0.20, width: s * 0.56, height: s * 0.56)
    ctx.setFillColor(red: 1.0, green: 0.99, blue: 0.96, alpha: 1.0)
    ctx.fillEllipse(in: sheetRect)
    ctx.setStrokeColor(red: 0.15, green: 0.15, blue: 0.22, alpha: 0.25)
    ctx.setLineWidth(max(1.5, s * 0.015))
    ctx.strokeEllipse(in: sheetRect)

    // Rainbow paint dots around the palette
    let dots: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0.36, 0.58, 0.90, 0.15, 0.13), // Red
        (0.50, 0.65, 1.00, 0.55, 0.00), // Orange
        (0.64, 0.58, 1.00, 0.84, 0.00), // Yellow
        (0.65, 0.42, 0.18, 0.80, 0.25), // Green
        (0.50, 0.34, 0.00, 0.45, 1.00)  // Blue
    ]
    let dotR = s * 0.055
    for (nx, ny, r, g, b) in dots {
        ctx.setFillColor(red: r, green: g, blue: b, alpha: 1.0)
        ctx.fillEllipse(in: CGRect(x: s * nx - dotR, y: s * ny - dotR, width: dotR * 2, height: dotR * 2))
    }

    // Chunky diagonal cartoon pencil across the palette
    ctx.saveGState()
    ctx.translateBy(x: s * 0.52, y: s * 0.48)
    ctx.rotate(by: -0.62)
    let pw = s * 0.11
    let ph = s * 0.48
    // Yellow pencil body
    ctx.setFillColor(red: 1.0, green: 0.82, blue: 0.10, alpha: 1.0)
    ctx.fill(CGRect(x: -pw / 2, y: -ph * 0.35, width: pw, height: ph * 0.72))
    // Pink eraser cap
    ctx.setFillColor(red: 1.0, green: 0.42, blue: 0.65, alpha: 1.0)
    ctx.fill(CGRect(x: -pw / 2, y: ph * 0.37, width: pw, height: ph * 0.14))
    // Silver ferrule
    ctx.setFillColor(red: 0.80, green: 0.84, blue: 0.88, alpha: 1.0)
    ctx.fill(CGRect(x: -pw / 2, y: ph * 0.32, width: pw, height: ph * 0.06))
    // Sharpened wood tip + dark graphite point
    ctx.setFillColor(red: 0.94, green: 0.78, blue: 0.58, alpha: 1.0)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: -pw / 2, y: -ph * 0.35))
    ctx.addLine(to: CGPoint(x: pw / 2, y: -ph * 0.35))
    ctx.addLine(to: CGPoint(x: 0, y: -ph * 0.55))
    ctx.closePath()
    ctx.fillPath()

    ctx.setFillColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: -pw * 0.22, y: -ph * 0.46))
    ctx.addLine(to: CGPoint(x: pw * 0.22, y: -ph * 0.46))
    ctx.addLine(to: CGPoint(x: 0, y: -ph * 0.55))
    ctx.closePath()
    ctx.fillPath()
    ctx.restoreGState()

    ctx.restoreGState()

    // Crisp rim stroke
    ctx.addPath(bgPath)
    ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.35)
    ctx.setLineWidth(max(1.0, s * 0.014))
    ctx.strokePath()

    return ctx.makeImage()
}

let args = CommandLine.arguments
let outPath = args.count > 1 ? args[1] : "Packaging/AppIcon.icns"
let iconsetDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("KidsArtIcon-\(UUID().uuidString).iconset", isDirectory: true)
try FileManager.default.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconsetDir) }

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (filename, px) in specs {
    guard let img = renderIcon(size: px) else { continue }
    let rep = NSBitmapImageRep(cgImage: img)
    if let png = rep.representation(using: .png, properties: [:]) {
        try png.write(to: iconsetDir.appendingPathComponent(filename))
    }
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetDir.path, "-o", outPath]
try process.run()
process.waitUntilExit()
if process.terminationStatus == 0 {
    print("Generated clean-room AppIcon.icns at \(outPath)")
} else {
    fputs("iconutil failed with status \(process.terminationStatus)\n", stderr)
    exit(1)
}
