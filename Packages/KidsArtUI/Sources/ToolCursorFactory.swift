import AppKit
import KidsArtCore

/// Synthesizes and caches crisp Retina clean-room `NSCursor` artwork with accurate tool hotspots.
/// Uses standard non-flipped AppKit coordinates (`flipped: false`, Y-up) so WindowServer always renders
/// cursors upright, paired with top-left `NSCursor` hotspots (`y_topLeft = size.height - y_up`).
@MainActor
public enum ToolCursorFactory {
    private static var cache: [String: NSCursor] = [:]

    public static func cursor(
        for tool: ToolID,
        eyedropperActive: Bool,
        textToolMode: TextToolMode,
        hasFloatingSelection: Bool,
        helpModeActive: Bool = false,
        isRetroSkin: Bool = false
    ) -> NSCursor {
        if isRetroSkin {
            return retroCursor(
                for: tool,
                eyedropperActive: eyedropperActive,
                textToolMode: textToolMode,
                hasFloatingSelection: hasFloatingSelection,
                helpModeActive: helpModeActive
            )
        }
        if helpModeActive {
            return cached(key: "help") { makeHelpCursor() }
        }
        if eyedropperActive {
            return cached(key: "eyedropper") { makeEyedropperCursor() }
        }

        switch tool {
        case .wackyPencil:
            return cached(key: "pencil") { makePencilCursor() }
        case .paintCan:
            return cached(key: "paintCan") { makePaintCanCursor() }
        case .eraser:
            return cached(key: "eraser") { makeEraserCursor() }
        case .wackyBrush:
            return cached(key: "wackyBrush") { makeWackyBrushCursor() }
        case .electricMixer:
            return cached(key: "electricMixer") { makeElectricMixerCursor() }
        case .movingVan:
            return hasFloatingSelection ? .openHand : .crosshair
        case .talkingText:
            return textToolMode == .typewriter ? .iBeam : .crosshair
        case .line, .rectangle, .oval, .rubberStamp:
            return .crosshair
        case .help:
            return cached(key: "help") { makeHelpCursor() }
        case .backgrounds, .ideaMachine:
            return .arrow
        }
    }

    private static func cached(key: String, builder: () -> NSCursor) -> NSCursor {
        if let existing = cache[key] {
            return existing
        }
        let created = builder()
        cache[key] = created
        return created
    }

    private static func makePencilCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            // Y-up: +45 deg points (-15.5, 0) to bottom-left (3, 3) -> top-left hotspot (3, 25)
            ctx.translateBy(x: 14, y: 14)
            ctx.rotate(by: CGFloat.pi / 4)

            NSColor.white.setStroke()
            let body = NSBezierPath(roundedRect: NSRect(x: -10, y: -3.5, width: 18, height: 7), xRadius: 1.5, yRadius: 1.5)
            body.lineWidth = 3.0
            body.stroke()

            NSColor(red: 1.0, green: 0.80, blue: 0.15, alpha: 1).setFill()
            body.fill()
            NSColor.black.setStroke()
            body.lineWidth = 1.2
            body.stroke()

            let cap = NSBezierPath(roundedRect: NSRect(x: 6, y: -3.5, width: 5, height: 7), xRadius: 1.5, yRadius: 1.5)
            NSColor(red: 1.0, green: 0.45, blue: 0.65, alpha: 1).setFill()
            cap.fill()
            NSColor.black.setStroke()
            cap.lineWidth = 1.2
            cap.stroke()

            let tip = NSBezierPath()
            tip.move(to: NSPoint(x: -10, y: -3.5))
            tip.line(to: NSPoint(x: -15.5, y: 0))
            tip.line(to: NSPoint(x: -10, y: 3.5))
            tip.close()
            NSColor(red: 0.94, green: 0.80, blue: 0.62, alpha: 1).setFill()
            tip.fill()
            NSColor.black.setStroke()
            tip.lineWidth = 1.2
            tip.stroke()

            let lead = NSBezierPath()
            lead.move(to: NSPoint(x: -13.2, y: -1.4))
            lead.line(to: NSPoint(x: -15.5, y: 0))
            lead.line(to: NSPoint(x: -13.2, y: 1.4))
            lead.close()
            NSColor.black.setFill()
            lead.fill()

            ctx.restoreGState()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 3, y: 25))
    }

    private static func makePaintCanCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.translateBy(x: 15, y: 15)
            ctx.rotate(by: CGFloat.pi / 4)

            let bucket = NSBezierPath(roundedRect: NSRect(x: -6, y: -7, width: 13, height: 14), xRadius: 2, yRadius: 2)
            NSColor.white.setStroke()
            bucket.lineWidth = 3.0
            bucket.stroke()
            NSColor(red: 0.86, green: 0.90, blue: 0.95, alpha: 1).setFill()
            bucket.fill()
            NSColor.black.setStroke()
            bucket.lineWidth = 1.3
            bucket.stroke()
            ctx.restoreGState()

            // Vivid paint droplet pouring at bottom-left Y-up (5.5, 4) -> top-left hotspot (5, 24)
            let drop = NSBezierPath(ovalIn: NSRect(x: 2.5, y: 2.5, width: 6, height: 7.5))
            NSColor.white.setStroke()
            drop.lineWidth = 2.4
            drop.stroke()
            NSColor(red: 0.0, green: 0.66, blue: 0.91, alpha: 1).setFill()
            drop.fill()
            NSColor.black.setStroke()
            drop.lineWidth = 1.1
            drop.stroke()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 5, y: 24))
    }

    private static func makeEraserCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.translateBy(x: 14, y: 14)
            ctx.rotate(by: CGFloat.pi / 5)

            let body = NSBezierPath(roundedRect: NSRect(x: -10, y: -5.5, width: 20, height: 11), xRadius: 2.5, yRadius: 2.5)
            NSColor.white.setStroke()
            body.lineWidth = 3.0
            body.stroke()
            NSColor(red: 1.0, green: 0.56, blue: 0.72, alpha: 1).setFill()
            body.fill()

            let sleeve = NSBezierPath(roundedRect: NSRect(x: 1, y: -5.5, width: 9, height: 11), xRadius: 2.0, yRadius: 2.0)
            NSColor(red: 0.25, green: 0.55, blue: 0.95, alpha: 1).setFill()
            sleeve.fill()

            NSColor.black.setStroke()
            body.lineWidth = 1.3
            body.stroke()
            ctx.restoreGState()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 6, y: 20))
    }

    private static func makeWackyBrushCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.translateBy(x: 14, y: 14)
            ctx.rotate(by: CGFloat.pi / 4)

            let handle = NSBezierPath(roundedRect: NSRect(x: -5, y: -2.5, width: 16, height: 5), xRadius: 2, yRadius: 2)
            NSColor.white.setStroke()
            handle.lineWidth = 2.8
            handle.stroke()
            NSColor(red: 0.55, green: 0.30, blue: 0.14, alpha: 1).setFill()
            handle.fill()
            NSColor.black.setStroke()
            handle.lineWidth = 1.2
            handle.stroke()

            let bristles = NSBezierPath(ovalIn: NSRect(x: -14, y: -4.5, width: 10, height: 9))
            NSColor.white.setStroke()
            bristles.lineWidth = 2.6
            bristles.stroke()
            NSColor(red: 0.95, green: 0.25, blue: 0.45, alpha: 1).setFill()
            bristles.fill()
            NSColor.black.setStroke()
            bristles.lineWidth = 1.2
            bristles.stroke()
            ctx.restoreGState()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 4, y: 24))
    }

    private static func makeElectricMixerCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            let ring = NSBezierPath(ovalIn: NSRect(x: 4, y: 4, width: 20, height: 20))
            NSColor.white.setStroke()
            ring.lineWidth = 4.0
            ring.stroke()
            NSColor.systemPurple.setStroke()
            ring.lineWidth = 2.2
            ring.stroke()

            let inner = NSBezierPath(ovalIn: NSRect(x: 9, y: 9, width: 10, height: 10))
            NSColor.systemOrange.setStroke()
            inner.lineWidth = 2.0
            inner.stroke()

            let dot = NSBezierPath(ovalIn: NSRect(x: 12.5, y: 12.5, width: 3, height: 3))
            NSColor.black.setFill()
            dot.fill()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 14, y: 14))
    }

    private static func makeEyedropperCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            ctx.translateBy(x: 14, y: 14)
            ctx.rotate(by: CGFloat.pi / 4)

            let tube = NSBezierPath(roundedRect: NSRect(x: -13, y: -2.5, width: 16, height: 5), xRadius: 2, yRadius: 2)
            NSColor.white.setStroke()
            tube.lineWidth = 2.8
            tube.stroke()
            NSColor.white.withAlphaComponent(0.9).setFill()
            tube.fill()
            NSColor.black.setStroke()
            tube.lineWidth = 1.2
            tube.stroke()

            let bulb = NSBezierPath(ovalIn: NSRect(x: 2, y: -5, width: 9, height: 10))
            NSColor.white.setStroke()
            bulb.lineWidth = 2.5
            bulb.stroke()
            NSColor.systemBlue.setFill()
            bulb.fill()
            NSColor.black.setStroke()
            bulb.lineWidth = 1.2
            bulb.stroke()
            ctx.restoreGState()
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 4, y: 24))
    }

    private static func makeHelpCursor() -> NSCursor {
        let size = NSSize(width: 28, height: 28)
        let img = NSImage(size: size, flipped: false) { _ in
            let badge = NSBezierPath(ovalIn: NSRect(x: 3, y: 3, width: 22, height: 22))
            NSColor.white.setStroke()
            badge.lineWidth = 3.0
            badge.stroke()
            NSColor.systemYellow.setFill()
            badge.fill()
            NSColor.black.setStroke()
            badge.lineWidth = 1.4
            badge.stroke()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.boldSystemFont(ofSize: 16),
                .foregroundColor: NSColor.black
            ]
            let q = NSAttributedString(string: "?", attributes: attrs)
            let qSize = q.size()
            q.draw(at: NSPoint(x: 14 - qSize.width / 2, y: 14 - qSize.height / 2))
            return true
        }
        return NSCursor(image: img, hotSpot: NSPoint(x: 14, y: 14))
    }

    // MARK: - Retro 1991 Crisp 1-Bit Pixel Cursors

    private static func retroCursor(
        for tool: ToolID,
        eyedropperActive: Bool,
        textToolMode: TextToolMode,
        hasFloatingSelection: Bool,
        helpModeActive: Bool
    ) -> NSCursor {
        if helpModeActive || tool == .help {
            return cached(key: "retro-help") {
                makeRetroPixelCursor(rows: RetroPixelSprites.diamondQuestion, hotSpot: NSPoint(x: 16, y: 16))
            }
        }
        if eyedropperActive {
            return cached(key: "retro-eyedropper") {
                makeRetroPixelCursor(rows: RetroPixelSprites.eyedropper, hotSpot: NSPoint(x: 3, y: 27))
            }
        }
        switch tool {
        case .wackyPencil:
            return cached(key: "retro-pencil") {
                makeRetroPixelCursor(rows: RetroPixelSprites.pencil, hotSpot: NSPoint(x: 15, y: 27))
            }
        case .paintCan:
            return cached(key: "retro-bucket") {
                makeRetroPixelCursor(rows: RetroPixelSprites.paintBucket, hotSpot: NSPoint(x: 26, y: 29))
            }
        case .eraser:
            return cached(key: "retro-eraser") {
                makeRetroPixelCursor(rows: RetroPixelSprites.eraser, hotSpot: NSPoint(x: 6, y: 24))
            }
        case .wackyBrush:
            return cached(key: "retro-brush") {
                makeRetroPixelCursor(rows: RetroPixelSprites.brush, hotSpot: NSPoint(x: 24, y: 29))
            }
        case .electricMixer:
            return cached(key: "retro-mixer") {
                makeRetroPixelCursor(rows: RetroPixelSprites.mixer, hotSpot: NSPoint(x: 16, y: 27))
            }
        case .movingVan:
            return hasFloatingSelection ? .openHand : .crosshair
        case .talkingText:
            return textToolMode == .typewriter ? .iBeam : .crosshair
        case .line, .rectangle, .oval, .rubberStamp:
            return .crosshair
        case .help:
            return cached(key: "retro-help") {
                makeRetroPixelCursor(rows: RetroPixelSprites.diamondQuestion, hotSpot: NSPoint(x: 16, y: 16))
            }
        case .backgrounds, .ideaMachine:
            return cached(key: "retro-arrow") {
                makeRetroPixelCursor(rows: RetroPixelSprites.pointerArrow, hotSpot: NSPoint(x: 2, y: 2))
            }
        }
    }

    private static func makeRetroPixelCursor(rows: [String], hotSpot: NSPoint) -> NSCursor {
        let gridH = max(1, rows.count)
        let gridW = max(1, rows.first?.count ?? 16)
        let scale: CGFloat = 2.0
        let size = NSSize(width: CGFloat(gridW) * scale, height: CGFloat(gridH) * scale)
        let img = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setShouldAntialias(false)
            // First pass: crisp 1-pixel white halo so 1-bit cursor stays legible on dark paint
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." {
                    let yUp = CGFloat(gridH - 1 - r) * scale
                    let x = CGFloat(c) * scale
                    ctx.setFillColor(NSColor.white.cgColor)
                    ctx.fill(CGRect(x: x - 1, y: yUp - 1, width: scale + 2, height: scale + 2))
                }
            }
            // Second pass: crisp 1-bit black/white pixels
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." {
                    let yUp = CGFloat(gridH - 1 - r) * scale
                    let x = CGFloat(c) * scale
                    let fillColor: NSColor = (ch == "W") ? .white : .black
                    ctx.setFillColor(fillColor.cgColor)
                    ctx.fill(CGRect(x: x, y: yUp, width: scale, height: scale))
                }
            }
            return true
        }
        return NSCursor(image: img, hotSpot: hotSpot)
    }
}
