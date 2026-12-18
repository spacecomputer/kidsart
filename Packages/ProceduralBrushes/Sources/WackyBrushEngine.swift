import Foundation
import KidsArtCore

/// Stateful procedural brush runner supporting all 16 classic Wacky Brushes.
public struct WackyBrushStroke: Sendable {
    public let brushID: WackyBrushID
    public private(set) var baseColor: RGBAColor
    public let palette: ColorPalette
    public let baseSize: Int
    private var rng: DeterministicRNG
    private var lastPoint: (x: Double, y: Double)?
    private var recentNodes: [(x: Double, y: Double)] = []
    private var arcDistance: Double = 0
    private var stepCount: Int = 0
    private var activeDripOrigin: (x: Double, y: Double)?
    private var activeDripDepth: Double = 0
    private var activeDripColor: RGBAColor?

    public init(
        brushID: WackyBrushID,
        baseColor: RGBAColor,
        palette: ColorPalette,
        baseSize: Int,
        seed: UInt64
    ) {
        self.brushID = brushID
        self.baseColor = baseColor
        self.palette = palette
        self.baseSize = max(4, baseSize)
        self.rng = DeterministicRNG(seed: seed)
    }

    @discardableResult
    public mutating func stamp(at sample: PointerSample, into buffer: PixelBuffer) -> DirtyRect {
        let modifierScale = sample.modifiers.shift ? 1.85 : (sample.modifiers.option ? 1.45 : 1.0)
        let clampedPressure = max(0.25, min(1.8, sample.pressure))
        let pressureScale = abs(clampedPressure - 1.0) < 0.01 ? 1.0 : (0.55 + clampedPressure * 0.55)
        let size = max(4, Int((Double(baseSize) * modifierScale * pressureScale).rounded()))
        let prev = lastPoint ?? (sample.x, sample.y)
        let dx = sample.x - prev.x
        let dy = sample.y - prev.y
        let dist = hypot(dx, dy)
        arcDistance += dist
        stepCount += 1

        // Holding Option (⌥) activates classic alternate rainbow variation across all 16 Wacky Brushes!
        let savedBaseColor = baseColor
        if sample.modifiers.option {
            baseColor = RGBAColor.fromHue(arcDistance / 160.0 + Double(stepCount % 12) / 12.0)
        }
        defer {
            baseColor = savedBaseColor
            lastPoint = (sample.x, sample.y)
        }

        let ix = Int(sample.x.rounded())
        let iy = Int(sample.y.rounded())

        switch brushID {
        case .leakyPen:
            activeDripOrigin = (sample.x, sample.y)
            activeDripDepth = 0
            activeDripColor = baseColor
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            var dummy = arcDistance
            dirty.formUnion(buffer.drawStrokeSegment(
                from: prev, to: (sample.x, sample.y),
                strokeWidth: max(4, size / 2), color: baseColor, arcDistance: &dummy
            ))
            // Gravity paint drips
            if rng.nextUnit() < 0.45 {
                let dripLen = rng.nextInt(18...(size * 5 + 24))
                let dripW = max(2, size / 4)
                var dArc = 0.0
                dirty.formUnion(buffer.drawStrokeSegment(
                    from: (sample.x, sample.y),
                    to: (sample.x, sample.y + Double(dripLen)),
                    strokeWidth: dripW,
                    color: baseColor,
                    arcDistance: &dArc
                ))
                dirty.formUnion(buffer.drawDisc(
                    cx: ix, cy: iy + dripLen, radius: max(2, dripW / 2 + 1), color: baseColor
                ))
            }
            return dirty

        case .pineTree:
            guard stepCount == 1 || dist >= Double(size) * 0.9 else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            return drawPineTree(cx: ix, baseY: iy, height: Int(Double(size) * 3.4), into: buffer)

        case .soapBubbles:
            guard stepCount == 1 || dist >= Double(size) * 0.65 else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            let r = rng.nextInt(max(6, size / 2)...max(12, size * 2))
            let ox = ix + rng.nextInt(-size...size)
            let oy = iy + rng.nextInt(-size...size)
            return drawBubble(cx: ox, cy: oy, radius: r, into: buffer)

        case .concentricCircles:
            guard stepCount == 1 || dist >= Double(size) * 0.5 else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            let maxR = max(12, size * 2)
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let rings = 4
            for ring in stride(from: rings, through: 1, by: -1) {
                let r = (maxR * ring) / rings
                let col = ring % 2 == 0
                    ? palette.colors[(stepCount + ring) % palette.colors.count]
                    : baseColor
                dirty.formUnion(buffer.drawDisc(cx: ix, cy: iy, radius: r, color: col))
            }
            return dirty

        case .northernLights:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let ribbonH = max(36, size * 5)
            let col = RGBAColor.fromHue(arcDistance / 420.0)
            let halfH = ribbonH / 2
            let widthSpan = max(3, size / 3)
            for dxOff in -widthSpan...widthSpan {
                let px = ix + dxOff
                for dyOff in -halfH...halfH {
                    let norm = 1.0 - abs(Double(dyOff)) / Double(max(1, halfH))
                    let alpha = UInt8(max(18, min(190, Int(norm * norm * 185.0))))
                    let c = RGBAColor(r: col.r, g: col.g, b: col.b, a: alpha)
                    buffer.setPixel(x: px, y: iy + dyOff, color: c)
                }
            }
            dirty.formUnion(DirtyRect(
                minX: ix - widthSpan, minY: iy - halfH,
                maxX: ix + widthSpan + 1, maxY: iy + halfH + 1
            ).clamped(width: buffer.width, height: buffer.height))
            return dirty

        case .connectingDots:
            guard stepCount == 1 || dist >= Double(max(14, size)) else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let maxConnectDist = Double(size) * 8.0 + 90.0
            for node in recentNodes.suffix(12) {
                if hypot(sample.x - node.x, sample.y - node.y) <= maxConnectDist {
                    var dummy = 0.0
                    dirty.formUnion(buffer.drawStrokeSegment(
                        from: node, to: (sample.x, sample.y),
                        strokeWidth: max(2, size / 5),
                        color: baseColor,
                        arcDistance: &dummy
                    ))
                }
            }
            let dotColor = palette.colors[stepCount % palette.colors.count]
            dirty.formUnion(buffer.drawDisc(cx: ix, cy: iy, radius: max(4, size / 3), color: dotColor))
            recentNodes.append((sample.x, sample.y))
            if recentNodes.count > 24 { recentNodes.removeFirst() }
            return dirty

        case .echoShapes:
            guard stepCount == 1 || dist >= Double(size) * 0.7 else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            for echo in 0..<3 {
                let offset = echo * max(8, size / 2)
                let half = max(6, size - echo * 3)
                let col = palette.colors[(stepCount + echo * 3) % palette.colors.count]
                dirty.formUnion(buffer.drawRectangle(
                    x0: ix - half + offset, y0: iy - half + offset,
                    x1: ix + half + offset, y1: iy + half + offset,
                    borderWidth: 3, strokeColor: col, fillMode: .outline, pattern: nil
                ))
            }
            return dirty

        case .rainbowRibbon:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let bands = 5
            let bandW = max(3, size / 2)
            for b in 0..<bands {
                let off = Double((b - bands / 2) * bandW)
                let col = RGBAColor.fromHue((arcDistance / 320.0) + Double(b) * 0.14)
                var dummy = 0.0
                dirty.formUnion(buffer.drawStrokeSegment(
                    from: (prev.x, prev.y + off),
                    to: (sample.x, sample.y + off),
                    strokeWidth: bandW,
                    color: col,
                    arcDistance: &dummy
                ))
            }
            return dirty

        case .splatter:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let count = rng.nextInt(5...12)
            let spread = max(18, Int(Double(size) * 2.8 + min(80.0, sample.velocity * 0.04)))
            for _ in 0..<count {
                let ox = ix + rng.nextInt(-spread...spread)
                let oy = iy + rng.nextInt(-spread...spread)
                let r = rng.nextInt(1...max(3, size / 2))
                let col = rng.nextUnit() < 0.7 ? baseColor : palette.colors[rng.nextInt(0...(palette.colors.count - 1))]
                dirty.formUnion(buffer.drawDisc(cx: ox, cy: oy, radius: r, color: col))
            }
            return dirty

        case .footprints:
            guard stepCount == 1 || dist >= Double(max(18, size * 2)) else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            let angle = dist > 0.5 ? atan2(dy, dx) : 0.0
            let side: Double = (stepCount % 2 == 0) ? 1.0 : -1.0
            let perpX = -sin(angle) * Double(size) * 0.8 * side
            let perpY = cos(angle) * Double(size) * 0.8 * side
            return drawPawPrint(
                cx: sample.x + perpX,
                cy: sample.y + perpY,
                angle: angle,
                scale: Double(size) * 0.6,
                color: baseColor,
                into: buffer
            )

        case .sprayCan:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let radius = Double(max(14, size * 2))
            let dots = max(24, size * 4)
            for _ in 0..<dots {
                let a = rng.nextUnit() * 2.0 * Double.pi
                let r = sqrt(rng.nextUnit()) * radius
                let px = Int((sample.x + cos(a) * r).rounded())
                let py = Int((sample.y + sin(a) * r).rounded())
                buffer.setPixel(x: px, y: py, color: baseColor)
            }
            let ir = Int(ceil(radius))
            dirty.formUnion(DirtyRect(
                minX: ix - ir, minY: iy - ir, maxX: ix + ir + 1, maxY: iy + ir + 1
            ).clamped(width: buffer.width, height: buffer.height))
            return dirty

        case .kaleidoscope:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let cx = Double(buffer.width) * 0.5
            let cy = Double(buffer.height) * 0.5
            let rx0 = prev.x - cx
            let ry0 = prev.y - cy
            let rx1 = sample.x - cx
            let ry1 = sample.y - cy
            let petals = 6
            for k in 0..<petals {
                let theta = (Double(k) / Double(petals)) * 2.0 * Double.pi
                let cosT = cos(theta)
                let sinT = sin(theta)
                let p0 = (cx + rx0 * cosT - ry0 * sinT, cy + rx0 * sinT + ry0 * cosT)
                let p1 = (cx + rx1 * cosT - ry1 * sinT, cy + rx1 * sinT + ry1 * cosT)
                let col = k % 2 == 0 ? baseColor : RGBAColor.fromHue(arcDistance / 360.0 + Double(k) / Double(petals))
                var dummy = 0.0
                dirty.formUnion(buffer.drawStrokeSegment(
                    from: p0, to: p1, strokeWidth: max(3, size / 2), color: col, arcDistance: &dummy
                ))
            }
            return dirty

        case .fuzzyCaterpillar:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let hairs = 10
            let maxLen = Double(max(12, size * 2))
            for _ in 0..<hairs {
                let a = rng.nextUnit() * 2.0 * Double.pi
                let l = rng.nextRange(maxLen * 0.4...maxLen)
                var dummy = 0.0
                dirty.formUnion(buffer.drawStrokeSegment(
                    from: (sample.x, sample.y),
                    to: (sample.x + cos(a) * l, sample.y + sin(a) * l),
                    strokeWidth: 2,
                    color: baseColor,
                    arcDistance: &dummy
                ))
            }
            return dirty

        case .mosaicBlocks:
            let tile = max(12, size * 2)
            let gx = (ix / tile) * tile
            let gy = (iy / tile) * tile
            let jitter = rng.nextInt(-25...25)
            let col = RGBAColor(
                r: UInt8(max(0, min(255, Int(baseColor.r) + jitter))),
                g: UInt8(max(0, min(255, Int(baseColor.g) + jitter))),
                b: UInt8(max(0, min(255, Int(baseColor.b) + jitter))),
                a: 255
            )
            return buffer.drawRectangle(
                x0: gx, y0: gy, x1: gx + tile - 2, y1: gy + tile - 2,
                borderWidth: 1, strokeColor: col, fillMode: .solidFill, pattern: nil
            )

        case .galaxyStars:
            guard stepCount == 1 || dist >= Double(size) * 0.8 else {
                return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            }
            let spread = max(12, size * 2)
            let sx = ix + rng.nextInt(-spread...spread)
            let sy = iy + rng.nextInt(-spread...spread)
            let r = rng.nextInt(max(8, size / 2)...max(16, size * 2))
            let col = rng.nextUnit() < 0.5 ? baseColor : RGBAColor.fromHue(rng.nextUnit())
            return drawStar(cx: sx, cy: sy, radius: r, color: col, into: buffer)

        case .zigZagLightning:
            var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
            let jitter = Double(max(10, size * 2))
            let midX = (prev.x + sample.x) * 0.5 + rng.nextRange(-jitter...jitter)
            let midY = (prev.y + sample.y) * 0.5 + rng.nextRange(-jitter...jitter)
            var dummy = 0.0
            dirty.formUnion(buffer.drawStrokeSegment(
                from: prev, to: (midX, midY),
                strokeWidth: max(3, size / 3), color: baseColor, arcDistance: &dummy
            ))
            dirty.formUnion(buffer.drawStrokeSegment(
                from: (midX, midY), to: (sample.x, sample.y),
                strokeWidth: max(3, size / 3), color: baseColor, arcDistance: &dummy
            ))
            return dirty
        }
    }

    /// Advances gravity paint drips downward while the pointer dwells stationary on `.leakyPen`.
    @discardableResult
    public mutating func tickDwellDrip(into buffer: PixelBuffer) -> DirtyRect {
        guard brushID == .leakyPen, let origin = activeDripOrigin else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
        let maxDripDepth = Double(max(72, baseSize * 14))
        guard activeDripDepth < maxDripDepth else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        let prevY = origin.y + activeDripDepth
        let stepLen = Double(rng.nextInt(6...14))
        activeDripDepth = min(maxDripDepth, activeDripDepth + stepLen)
        let nextY = origin.y + activeDripDepth
        let dripW = max(2, baseSize / 4)
        let color = activeDripColor ?? baseColor
        var dArc = 0.0
        var dirty = buffer.drawStrokeSegment(
            from: (origin.x, prevY),
            to: (origin.x, nextY),
            strokeWidth: dripW,
            color: color,
            arcDistance: &dArc
        )
        dirty.formUnion(buffer.drawDisc(
            cx: Int(origin.x.rounded()),
            cy: Int(nextY.rounded()),
            radius: max(2, dripW / 2 + 1),
            color: color
        ))
        return dirty
    }

    // MARK: - Procedural Motif Helpers

    private mutating func drawPineTree(cx: Int, baseY: Int, height: Int, into buffer: PixelBuffer) -> DirtyRect {
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        let trunkColor = RGBAColor(hex: 0x7F4F24)
        let leafColor = baseColor == .black || baseColor == .white ? RGBAColor(hex: 0x009E60) : baseColor
        let trunkW = max(4, height / 10)
        let trunkH = max(8, height / 4)

        // Trunk
        dirty.formUnion(buffer.drawRectangle(
            x0: cx - trunkW / 2, y0: baseY - trunkH,
            x1: cx + trunkW / 2, y1: baseY,
            borderWidth: 1, strokeColor: trunkColor, fillMode: .solidFill, pattern: nil
        ))

        // Layered evergreen boughs
        let tiers = 4
        for tier in 0..<tiers {
            let tierBottom = baseY - trunkH + 4 - (tier * height) / (tiers + 1)
            let tierTop = tierBottom - max(10, height / 3)
            let halfW = max(6, ((tiers - tier) * height) / 6)
            for y in tierTop...tierBottom {
                let frac = Double(y - tierTop) / Double(max(1, tierBottom - tierTop))
                let span = Int((Double(halfW) * frac).rounded())
                for x in (cx - span)...(cx + span) {
                    buffer.setPixel(x: x, y: y, color: leafColor)
                }
            }
            dirty.formUnion(DirtyRect(
                minX: cx - halfW, minY: tierTop, maxX: cx + halfW + 1, maxY: tierBottom + 1
            ).clamped(width: buffer.width, height: buffer.height))
        }
        return dirty
    }

    private func drawBubble(cx: Int, cy: Int, radius: Int, into buffer: PixelBuffer) -> DirtyRect {
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        let tint = RGBAColor(r: baseColor.r, g: baseColor.g, b: baseColor.b, a: 70)
        dirty.formUnion(buffer.drawDisc(cx: cx, cy: cy, radius: radius, color: tint))
        dirty.formUnion(buffer.drawOval(
            x0: cx - radius, y0: cy - radius,
            x1: cx + radius, y1: cy + radius,
            borderWidth: 2, strokeColor: baseColor, fillMode: .outline, pattern: nil
        ))
        // Gloss highlight dot
        let hOff = max(2, radius / 3)
        dirty.formUnion(buffer.drawDisc(
            cx: cx - hOff, cy: cy - hOff, radius: max(2, radius / 5), color: .white
        ))
        return dirty
    }

    private func drawPawPrint(
        cx: Double,
        cy: Double,
        angle: Double,
        scale: Double,
        color: RGBAColor,
        into buffer: PixelBuffer
    ) -> DirtyRect {
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        let padR = max(4, Int((scale * 0.7).rounded()))
        dirty.formUnion(buffer.drawDisc(cx: Int(cx.rounded()), cy: Int(cy.rounded()), radius: padR, color: color))

        // Three toes ahead along heading angle
        let toeOffsets: [(Double, Double)] = [(-0.55, 1.1), (0.0, 1.35), (0.55, 1.1)]
        let toeR = max(2, Int((scale * 0.35).rounded()))
        let cosA = cos(angle)
        let sinA = sin(angle)
        for (lat, fwd) in toeOffsets {
            let tx = cx + (fwd * cosA - lat * sinA) * scale
            let ty = cy + (fwd * sinA + lat * cosA) * scale
            dirty.formUnion(buffer.drawDisc(cx: Int(tx.rounded()), cy: Int(ty.rounded()), radius: toeR, color: color))
        }
        return dirty
    }

    private func drawStar(cx: Int, cy: Int, radius: Int, color: RGBAColor, into buffer: PixelBuffer) -> DirtyRect {
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        var points: [(Double, Double)] = []
        for i in 0..<10 {
            let r = (i % 2 == 0) ? Double(radius) : Double(radius) * 0.42
            let angle = -Double.pi / 2.0 + Double(i) * (Double.pi / 5.0)
            points.append((Double(cx) + cos(angle) * r, Double(cy) + sin(angle) * r))
        }
        for i in 0..<points.count {
            var dummy = 0.0
            dirty.formUnion(buffer.drawStrokeSegment(
                from: points[i], to: points[(i + 1) % points.count],
                strokeWidth: max(2, radius / 6), color: color, arcDistance: &dummy
            ))
        }
        dirty.formUnion(buffer.drawDisc(cx: cx, cy: cy, radius: max(2, radius / 3), color: color))
        return dirty
    }
}
