import Foundation
import KidsArtCore

/// Whole-canvas (Mega-Mixer) and localized brush (Mini-Mixer) distortion engine
/// implementing all 12 classic Electric Mixer modes.
public enum ElectricMixerEngine {
    /// Applies an Electric Mixer effect across the full canvas or within an optional circular brush region.
    /// Set `alternateVariant` (via Option key or Alt toggle) to trigger classic alternate Mixer variations
    /// (e.g. Confetti burst, RGB TV static, Solarize invert, Melt Up, Reverse Swirl, 3x3 Mirrors).
    @discardableResult
    public static func apply(
        mode: ElectricMixerMode,
        to buffer: PixelBuffer,
        center: (x: Int, y: Int)? = nil,
        radius: Int? = nil,
        seed: UInt64 = 42,
        alternateVariant: Bool = false
    ) -> DirtyRect {
        let w = buffer.width
        let h = buffer.height
        let source = PixelBuffer(copying: buffer)
        var rng = DeterministicRNG(seed: seed)

        let bounds: DirtyRect
        let useCircle: Bool
        let cx: Int
        let cy: Int
        let rSq: Int

        if let c = center, let r = radius {
            useCircle = true
            cx = c.x
            cy = c.y
            rSq = r * r
            bounds = DirtyRect(minX: c.x - r, minY: c.y - r, maxX: c.x + r + 1, maxY: c.y + r + 1)
                .clamped(width: w, height: h)
        } else {
            useCircle = false
            cx = w / 2
            cy = h / 2
            rSq = (w * w + h * h)
            bounds = buffer.fullRect
        }

        guard !bounds.isEmpty else { return bounds }

        @inline(__always)
        func insideRegion(_ x: Int, _ y: Int) -> Bool {
            if !useCircle { return true }
            let dx = x - cx
            let dy = y - cy
            return dx * dx + dy * dy <= rSq
        }

        switch mode {
        case .invert:
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let p = source.pixel(x: x, y: y)
                    if alternateVariant {
                        // Neon Chalkboard Solarize: keeps white paper and black ink vividly distinct!
                        if p.r > 245 && p.g > 245 && p.b > 245 {
                            buffer.setPixel(x: x, y: y, color: RGBAColor(r: 20, g: 16, b: 54, a: p.a))
                        } else if p.r < 20 && p.g < 20 && p.b < 20 {
                            buffer.setPixel(x: x, y: y, color: RGBAColor(r: 0, g: 245, b: 255, a: p.a))
                        } else {
                            let sr: UInt8 = p.r >= 128 ? (255 &- p.r) &* 2 : min(255, p.r &+ 64)
                            let sg: UInt8 = p.g >= 128 ? (255 &- p.g) &* 2 : min(255, p.g &+ 64)
                            let sb: UInt8 = p.b >= 128 ? (255 &- p.b) &* 2 : min(255, p.b &+ 64)
                            buffer.setPixel(x: x, y: y, color: RGBAColor(r: sr, g: sg, b: sb, a: p.a))
                        }
                    } else {
                        buffer.setPixel(x: x, y: y, color: RGBAColor(r: 255 &- p.r, g: 255 &- p.g, b: 255 &- p.b, a: p.a))
                    }
                }
            }

        case .scrambleTiles:
            let tileSize = alternateVariant ? (useCircle ? 14 : 36) : (useCircle ? 24 : 64)
            let cols = max(1, bounds.width / tileSize)
            let rows = max(1, bounds.height / tileSize)
            let totalTiles = cols * rows
            var perm = Array(0..<totalTiles)
            if totalTiles > 1 {
                for i in stride(from: totalTiles - 1, through: 1, by: -1) {
                    let j = rng.nextInt(0...i)
                    perm.swapAt(i, j)
                }
            }
            for ty in 0..<rows {
                for tx in 0..<cols {
                    let srcIndex = perm[ty * cols + tx]
                    let stx = srcIndex % cols
                    let sty = srcIndex / cols
                    let flipTile = alternateVariant && ((tx + ty) % 2 == 1)
                    for dy in 0..<tileSize {
                        let dstY = bounds.minY + ty * tileSize + dy
                        let srcDY = flipTile ? (tileSize - 1 - dy) : dy
                        let srcY = bounds.minY + sty * tileSize + srcDY
                        guard dstY < bounds.maxY, srcY < bounds.maxY else { continue }
                        for dx in 0..<tileSize {
                            let dstX = bounds.minX + tx * tileSize + dx
                            let srcDX = flipTile ? (tileSize - 1 - dx) : dx
                            let srcX = bounds.minX + stx * tileSize + srcDX
                            guard dstX < bounds.maxX, srcX < bounds.maxX else { continue }
                            if insideRegion(dstX, dstY) {
                                buffer.setPixel(x: dstX, y: dstY, color: source.pixel(x: srcX, y: srcY))
                            }
                        }
                    }
                }
            }

        case .meltDrip:
            var colShifts = [Int](repeating: 0, count: bounds.width)
            for i in 0..<bounds.width {
                let wave = sin(Double(bounds.minX + i) * 0.08) * 14.0
                let jitter = rng.nextRange(0...18.0)
                colShifts[i] = max(2, Int((wave + 16.0 + jitter).rounded()))
            }
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let shift = colShifts[x - bounds.minX]
                    // Alternate variant rises upward like playful flames!
                    let sy = alternateVariant ? min(h - 1, y + shift) : max(0, y - shift)
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: x, y: sy))
                }
            }

        case .raindrops:
            let dropCount = useCircle ? 1 : (alternateVariant ? 10 : 6)
            let freq = alternateVariant ? 0.42 : 0.24
            let strength = alternateVariant ? 15.0 : 10.0
            var drops: [(Double, Double)] = []
            if useCircle {
                drops.append((Double(cx), Double(cy)))
            } else {
                for _ in 0..<dropCount {
                    drops.append((Double(rng.nextInt(0...(w - 1))), Double(rng.nextInt(0...(h - 1)))))
                }
            }
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    var ox = 0.0
                    var oy = 0.0
                    for (dx0, dy0) in drops {
                        let vx = Double(x) - dx0
                        let vy = Double(y) - dy0
                        let d = hypot(vx, vy)
                        if d > 1.0 && d < 220.0 {
                            let amp = sin(d * freq) * (1.0 - d / 220.0) * strength
                            ox += (vx / d) * amp
                            oy += (vy / d) * amp
                        }
                    }
                    let sx = max(0, min(w - 1, Int((Double(x) + ox).rounded())))
                    let sy = max(0, min(h - 1, Int((Double(y) + oy).rounded())))
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                }
            }

        case .snowstorm:
            let flakes = useCircle ? 45 : 420
            let confettiPalette: [RGBAColor] = [
                RGBAColor(hex: 0xE52521),
                RGBAColor(hex: 0xFFD500),
                RGBAColor(hex: 0x2ECC40),
                RGBAColor(hex: 0x00A8E8),
                RGBAColor(hex: 0xFF4F9D),
                RGBAColor(hex: 0xFF7B00)
            ]
            for _ in 0..<flakes {
                let fx = rng.nextInt(bounds.minX...(bounds.maxX - 1))
                let fy = rng.nextInt(bounds.minY...(bounds.maxY - 1))
                guard insideRegion(fx, fy) else { continue }
                let r = rng.nextInt(2...6)
                if alternateVariant {
                    // Classic Kid Pix Confetti mode!
                    let color = confettiPalette[rng.nextInt(0...(confettiPalette.count - 1))]
                    _ = buffer.drawSquareBrush(cx: fx, cy: fy, size: r * 2, color: color)
                } else {
                    let snowColor = rng.nextUnit() < 0.8 ? RGBAColor.white : RGBAColor(hex: 0xD6F0FF)
                    _ = buffer.drawDisc(cx: fx, cy: fy, radius: r, color: snowColor)
                }
            }

        case .kaleidoscopeFold:
            let midX = bounds.minX + bounds.width / 2
            let midY = bounds.minY + bounds.height / 2
            let halfW = max(1, midX - bounds.minX)
            let halfH = max(1, midY - bounds.minY)
            for y in bounds.minY..<bounds.maxY {
                let sy = y < midY ? y : (2 * midY - 1 - y)
                let clampedSY = max(bounds.minY, min(bounds.maxY - 1, sy))
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let sx = x < midX ? x : (2 * midX - 1 - x)
                    var clampedSX = max(bounds.minX, min(bounds.maxX - 1, sx))
                    var finalSY = clampedSY
                    if alternateVariant {
                        // Normalized 8-way diagonal mirror across any aspect ratio (4:3, 16:9, or edge Mini-Mixer)
                        let nx = Double(clampedSX - bounds.minX) / Double(halfW)
                        let ny = Double(finalSY - bounds.minY) / Double(halfH)
                        if ny > nx {
                            clampedSX = max(bounds.minX, min(bounds.maxX - 1, bounds.minX + Int((ny * Double(halfW)).rounded())))
                            finalSY = max(bounds.minY, min(bounds.maxY - 1, bounds.minY + Int((nx * Double(halfH)).rounded())))
                        }
                    }
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: clampedSX, y: finalSY))
                }
            }

        case .swirlVortex:
            let maxR = Double(useCircle ? (radius ?? 80) : min(w, h) / 2)
            let swirlStrength = alternateVariant ? -3.8 : 2.6
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let dx = Double(x - cx)
                    let dy = Double(y - cy)
                    let dist = hypot(dx, dy)
                    if dist < maxR {
                        let factor = 1.0 - (dist / maxR)
                        let theta = factor * factor * swirlStrength
                        let cosT = cos(theta)
                        let sinT = sin(theta)
                        let sx = max(0, min(w - 1, Int((Double(cx) + dx * cosT - dy * sinT).rounded())))
                        let sy = max(0, min(h - 1, Int((Double(cy) + dx * sinT + dy * cosT).rounded())))
                        buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                    }
                }
            }

        case .pixelate:
            let block = alternateVariant ? (useCircle ? 20 : 36) : (useCircle ? 10 : 18)
            for y in bounds.minY..<bounds.maxY {
                let sy = min(h - 1, (y / block) * block + block / 2)
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let sx = min(w - 1, (x / block) * block + block / 2)
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                }
            }

        case .colorSwitcheroo:
            let modeShift = rng.nextInt(1...2)
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let p = source.pixel(x: x, y: y)
                    // Keep pure paper white untouched so drawings pop dramatically!
                    if p.r > 245 && p.g > 245 && p.b > 245 { continue }
                    if alternateVariant {
                        // Hue complement + channel swap pop
                        let popped = RGBAColor(r: 255 &- p.b, g: 255 &- p.r, b: 255 &- p.g, a: p.a)
                        buffer.setPixel(x: x, y: y, color: popped)
                    } else {
                        let rotated = modeShift == 1
                            ? RGBAColor(r: p.g, g: p.b, b: p.r, a: p.a)
                            : RGBAColor(r: p.b, g: p.r, b: p.g, a: p.a)
                        buffer.setPixel(x: x, y: y, color: rotated)
                    }
                }
            }

        case .hallOfMirrors:
            let tiles = alternateVariant ? 3 : 2
            for y in bounds.minY..<bounds.maxY {
                let localY = y - bounds.minY
                let sy = bounds.minY + ((localY * tiles) % max(1, bounds.height))
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let localX = x - bounds.minX
                    let sx = bounds.minX + ((localX * tiles) % max(1, bounds.width))
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                }
            }

        case .tvStatic:
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    if rng.nextUnit() < 0.35 {
                        if alternateVariant {
                            // Classic RGB Color TV Static!
                            let r = UInt8(rng.nextInt(0...255))
                            let g = UInt8(rng.nextInt(0...255))
                            let b = UInt8(rng.nextInt(0...255))
                            buffer.setPixel(x: x, y: y, color: RGBAColor(r: r, g: g, b: b, a: 255))
                        } else {
                            let v = UInt8(rng.nextInt(0...255))
                            buffer.setPixel(x: x, y: y, color: RGBAColor(r: v, g: v, b: v, a: 255))
                        }
                    }
                }
            }

        case .oceanWave:
            let amp = alternateVariant ? (useCircle ? 18.0 : 30.0) : (useCircle ? 10.0 : 18.0)
            let freqX = alternateVariant ? 0.11 : 0.065
            let freqY = alternateVariant ? 0.095 : 0.05
            for y in bounds.minY..<bounds.maxY {
                let waveX = sin(Double(y) * freqX) * amp
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let waveY = cos(Double(x) * freqY) * (amp * (alternateVariant ? 0.85 : 0.45))
                    let sx = max(0, min(w - 1, Int((Double(x) + waveX).rounded())))
                    let sy = max(0, min(h - 1, Int((Double(y) + waveY).rounded())))
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                }
            }
        }

        return bounds
    }
}
