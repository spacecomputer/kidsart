import Foundation
import KidsArtCore

/// Whole-canvas (Mega-Mixer) and localized brush (Mini-Mixer) distortion engine
/// implementing all 12 classic Electric Mixer modes.
public enum ElectricMixerEngine {
    /// Applies an Electric Mixer effect across the full canvas or within an optional circular brush region.
    @discardableResult
    public static func apply(
        mode: ElectricMixerMode,
        to buffer: PixelBuffer,
        center: (x: Int, y: Int)? = nil,
        radius: Int? = nil,
        seed: UInt64 = 42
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
                    buffer.setPixel(x: x, y: y, color: RGBAColor(r: 255 &- p.r, g: 255 &- p.g, b: 255 &- p.b, a: p.a))
                }
            }

        case .scrambleTiles:
            let tileSize = useCircle ? 24 : 64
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
                    for dy in 0..<tileSize {
                        let dstY = bounds.minY + ty * tileSize + dy
                        let srcY = bounds.minY + sty * tileSize + dy
                        guard dstY < bounds.maxY, srcY < bounds.maxY else { continue }
                        for dx in 0..<tileSize {
                            let dstX = bounds.minX + tx * tileSize + dx
                            let srcX = bounds.minX + stx * tileSize + dx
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
                    let sy = max(0, y - shift)
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: x, y: sy))
                }
            }

        case .raindrops:
            let dropCount = useCircle ? 1 : 6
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
                            let amp = sin(d * 0.24) * (1.0 - d / 220.0) * 10.0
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
            for _ in 0..<flakes {
                let fx = rng.nextInt(bounds.minX...(bounds.maxX - 1))
                let fy = rng.nextInt(bounds.minY...(bounds.maxY - 1))
                guard insideRegion(fx, fy) else { continue }
                let r = rng.nextInt(2...6)
                let snowColor = rng.nextUnit() < 0.8 ? RGBAColor.white : RGBAColor(hex: 0xD6F0FF)
                _ = buffer.drawDisc(cx: fx, cy: fy, radius: r, color: snowColor)
            }

        case .kaleidoscopeFold:
            let midX = bounds.minX + bounds.width / 2
            let midY = bounds.minY + bounds.height / 2
            for y in bounds.minY..<bounds.maxY {
                let sy = y < midY ? y : (2 * midY - 1 - y)
                let clampedSY = max(bounds.minY, min(bounds.maxY - 1, sy))
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let sx = x < midX ? x : (2 * midX - 1 - x)
                    let clampedSX = max(bounds.minX, min(bounds.maxX - 1, sx))
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: clampedSX, y: clampedSY))
                }
            }

        case .swirlVortex:
            let maxR = Double(useCircle ? (radius ?? 80) : min(w, h) / 2)
            for y in bounds.minY..<bounds.maxY {
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let dx = Double(x - cx)
                    let dy = Double(y - cy)
                    let dist = hypot(dx, dy)
                    if dist < maxR {
                        let factor = 1.0 - (dist / maxR)
                        let theta = factor * factor * 2.6
                        let cosT = cos(theta)
                        let sinT = sin(theta)
                        let sx = max(0, min(w - 1, Int((Double(cx) + dx * cosT - dy * sinT).rounded())))
                        let sy = max(0, min(h - 1, Int((Double(cy) + dx * sinT + dy * cosT).rounded())))
                        buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                    }
                }
            }

        case .pixelate:
            let block = useCircle ? 10 : 18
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
                    let rotated = modeShift == 1
                        ? RGBAColor(r: p.g, g: p.b, b: p.r, a: p.a)
                        : RGBAColor(r: p.b, g: p.r, b: p.g, a: p.a)
                    buffer.setPixel(x: x, y: y, color: rotated)
                }
            }

        case .hallOfMirrors:
            let tiles = 2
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
                        let v = UInt8(rng.nextInt(0...255))
                        buffer.setPixel(x: x, y: y, color: RGBAColor(r: v, g: v, b: v, a: 255))
                    }
                }
            }

        case .oceanWave:
            let amp = useCircle ? 10.0 : 18.0
            for y in bounds.minY..<bounds.maxY {
                let waveX = sin(Double(y) * 0.065) * amp
                for x in bounds.minX..<bounds.maxX where insideRegion(x, y) {
                    let waveY = cos(Double(x) * 0.05) * (amp * 0.45)
                    let sx = max(0, min(w - 1, Int((Double(x) + waveX).rounded())))
                    let sy = max(0, min(h - 1, Int((Double(y) + waveY).rounded())))
                    buffer.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
                }
            }
        }

        return bounds
    }
}
