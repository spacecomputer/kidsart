import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct DirtyRect: Equatable, Sendable {
    public var minX: Int
    public var minY: Int
    public var maxX: Int // exclusive
    public var maxY: Int // exclusive

    public init(minX: Int, minY: Int, maxX: Int, maxY: Int) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    public var isEmpty: Bool { minX >= maxX || minY >= maxY }
    public var width: Int { max(0, maxX - minX) }
    public var height: Int { max(0, maxY - minY) }

    public mutating func formUnion(_ other: DirtyRect) {
        guard !other.isEmpty else { return }
        if isEmpty {
            self = other
        } else {
            minX = min(minX, other.minX)
            minY = min(minY, other.minY)
            maxX = max(maxX, other.maxX)
            maxY = max(maxY, other.maxY)
        }
    }

    public func clamped(width: Int, height: Int) -> DirtyRect {
        DirtyRect(
            minX: max(0, min(width, minX)),
            minY: max(0, min(height, minY)),
            maxX: max(0, min(width, maxX)),
            maxY: max(0, min(height, maxY))
        )
    }
}

/// CPU/Apple-Silicon-friendly RGBA8 raster pixel buffer with fast drawing primitives
/// and iterative scanline flood fill.
public final class PixelBuffer: @unchecked Sendable {
    public let width: Int
    public let height: Int
    public private(set) var bytes: [UInt8]

    public init(
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight,
        fillColor: RGBAColor = .white
    ) {
        self.width = width
        self.height = height
        self.bytes = [UInt8](repeating: 0, count: width * height * 4)
        fillAll(with: fillColor)
    }

    public init(copying other: PixelBuffer) {
        self.width = other.width
        self.height = other.height
        self.bytes = other.bytes
    }

    public var fullRect: DirtyRect {
        DirtyRect(minX: 0, minY: 0, maxX: width, maxY: height)
    }

    public func fillAll(with color: RGBAColor) {
        bytes.withUnsafeMutableBytes { raw in
            let ptr = raw.bindMemory(to: UInt8.self)
            let count = width * height
            for i in 0..<count {
                let offset = i * 4
                ptr[offset] = color.r
                ptr[offset + 1] = color.g
                ptr[offset + 2] = color.b
                ptr[offset + 3] = color.a
            }
        }
    }

    @inline(__always)
    public func pixel(x: Int, y: Int) -> RGBAColor {
        guard x >= 0, y >= 0, x < width, y < height else { return .clear }
        let idx = (y * width + x) * 4
        return RGBAColor(r: bytes[idx], g: bytes[idx + 1], b: bytes[idx + 2], a: bytes[idx + 3])
    }

    @inline(__always)
    public func setPixel(x: Int, y: Int, color: RGBAColor) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        let idx = (y * width + x) * 4
        if color.a == 255 {
            bytes[idx] = color.r
            bytes[idx + 1] = color.g
            bytes[idx + 2] = color.b
            bytes[idx + 3] = 255
        } else if color.a > 0 {
            let alpha = Int(color.a)
            let invAlpha = 255 - alpha
            bytes[idx] = UInt8((Int(color.r) * alpha + Int(bytes[idx]) * invAlpha) / 255)
            bytes[idx + 1] = UInt8((Int(color.g) * alpha + Int(bytes[idx + 1]) * invAlpha) / 255)
            bytes[idx + 2] = UInt8((Int(color.b) * alpha + Int(bytes[idx + 2]) * invAlpha) / 255)
            bytes[idx + 3] = UInt8(min(255, alpha + (Int(bytes[idx + 3]) * invAlpha) / 255))
        }
    }

    @inline(__always)
    public func clearPixel(x: Int, y: Int) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        let idx = (y * width + x) * 4
        bytes[idx] = 0
        bytes[idx + 1] = 0
        bytes[idx + 2] = 0
        bytes[idx + 3] = 0
    }

    @discardableResult
    public func clearDisc(cx: Int, cy: Int, radius: Int) -> DirtyRect {
        let r = max(0, radius)
        let rSq = r * r
        let minX = max(0, cx - r)
        let maxX = min(width - 1, cx + r)
        let minY = max(0, cy - r)
        let maxY = min(height - 1, cy + r)
        guard minX <= maxX, minY <= maxY else { return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0) }

        for py in minY...maxY {
            let dy = py - cy
            for px in minX...maxX {
                let dx = px - cx
                if dx * dx + dy * dy <= rSq {
                    clearPixel(x: px, y: py)
                }
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    @discardableResult
    public func drawDisc(cx: Int, cy: Int, radius: Int, color: RGBAColor) -> DirtyRect {
        let r = max(0, radius)
        let rSq = r * r
        let minX = max(0, cx - r)
        let maxX = min(width - 1, cx + r)
        let minY = max(0, cy - r)
        let maxY = min(height - 1, cy + r)
        guard minX <= maxX, minY <= maxY else { return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0) }

        for py in minY...maxY {
            let dy = py - cy
            for px in minX...maxX {
                let dx = px - cx
                if dx * dx + dy * dy <= rSq {
                    setPixel(x: px, y: py, color: color)
                }
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    /// Deterministic porous chalk/charcoal grain brush simulating pastel tooth on textured paper.
    @discardableResult
    public func drawChalkDisc(cx: Int, cy: Int, radius: Int, color: RGBAColor) -> DirtyRect {
        let r = max(2, radius)
        let rSq = r * r
        let rFloat = Double(r)
        let minX = max(0, cx - r)
        let maxX = min(width - 1, cx + r)
        let minY = max(0, cy - r)
        let maxY = min(height - 1, cy + r)
        guard minX <= maxX, minY <= maxY else { return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0) }

        for py in minY...maxY {
            let dy = py - cy
            for px in minX...maxX {
                let dx = px - cx
                let distSq = dx * dx + dy * dy
                guard distSq <= rSq else { continue }

                let distNorm = sqrt(Double(distSq)) / rFloat
                // Paper grain hash deterministic by canvas coordinate so strokes feel like real toothy paper
                var h = UInt64(bitPattern: Int64(px &* 73_856_093 ^ py &* 19_349_663 ^ ((px &+ py) &* 83_492_791)))
                h ^= h >> 33
                h &*= 0xFF51_AFD7_ED55_8CCD
                h ^= h >> 33
                let grain = Double(h & 0xFFFF) / 65535.0

                // Core deposits ~72% of grains; powdery outer edge fades out smoothly
                let threshold = distNorm < 0.65 ? 0.72 : max(0.18, 0.72 * (1.0 - (distNorm - 0.65) / 0.35))
                if grain <= threshold {
                    let alphaScale = 0.55 + 0.40 * (1.0 - distNorm * 0.6)
                    let chalkAlpha = UInt8(max(48, min(255, Int((Double(color.a) * alphaScale).rounded()))))
                    setPixel(x: px, y: py, color: RGBAColor(r: color.r, g: color.g, b: color.b, a: chalkAlpha))
                }
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    @discardableResult
    public func drawSquareBrush(cx: Int, cy: Int, size: Int, color: RGBAColor) -> DirtyRect {
        let half = max(1, size) / 2
        let minX = max(0, cx - half)
        let maxX = min(width - 1, cx - half + max(1, size) - 1)
        let minY = max(0, cy - half)
        let maxY = min(height - 1, cy - half + max(1, size) - 1)
        guard minX <= maxX, minY <= maxY else { return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0) }

        for py in minY...maxY {
            for px in minX...maxX {
                setPixel(x: px, y: py, color: color)
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    /// Draws a continuous capsule/square stroke between two points, optionally tracking arc-length
    /// for dashed, dotted, or rainbow pencil styles.
    @discardableResult
    public func drawStrokeSegment(
        from p0: (x: Double, y: Double),
        to p1: (x: Double, y: Double),
        strokeWidth: Int,
        color: RGBAColor,
        style: PencilStyle = .solid,
        isSquare: Bool = false,
        arcDistance: inout Double
    ) -> DirtyRect {
        let dx = p1.x - p0.x
        let dy = p1.y - p0.y
        let dist = hypot(dx, dy)
        let step = max(1.0, Double(max(1, strokeWidth)) * 0.25)
        let steps = max(1, Int(ceil(dist / step)))
        let radius = max(0, strokeWidth / 2)

        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        for i in 0...steps {
            let t = steps == 0 ? 0.0 : Double(i) / Double(steps)
            let x = p0.x + dx * t
            let y = p0.y + dy * t
            if i > 0 {
                arcDistance += dist / Double(steps)
            }

            let shouldPaint: Bool
            let activeColor: RGBAColor
            switch style {
            case .solid:
                shouldPaint = true
                activeColor = color
            case .dashed:
                let cycle = max(16.0, Double(strokeWidth) * 4.0)
                let phase = arcDistance.truncatingRemainder(dividingBy: cycle)
                shouldPaint = phase < cycle * 0.58
                activeColor = color
            case .dotted:
                let cycle = max(10.0, Double(strokeWidth) * 2.5)
                let phase = arcDistance.truncatingRemainder(dividingBy: cycle)
                shouldPaint = phase < max(2.0, Double(strokeWidth) * 0.45)
                activeColor = color
            case .chalk:
                shouldPaint = true
                activeColor = color
            case .rainbow:
                shouldPaint = true
                activeColor = RGBAColor.fromHue(arcDistance / 260.0)
            case .soundArt:
                shouldPaint = true
                activeColor = color
            }

            guard shouldPaint else { continue }
            let ix = Int(x.rounded())
            let iy = Int(y.rounded())
            if style == .chalk {
                dirty.formUnion(drawChalkDisc(cx: ix, cy: iy, radius: max(2, radius), color: activeColor))
            } else if isSquare {
                dirty.formUnion(drawSquareBrush(cx: ix, cy: iy, size: strokeWidth, color: activeColor))
            } else {
                dirty.formUnion(drawDisc(cx: ix, cy: iy, radius: radius, color: activeColor))
            }
        }
        return dirty
    }

    @discardableResult
    public func drawRectangle(
        x0: Int,
        y0: Int,
        x1: Int,
        y1: Int,
        borderWidth: Int,
        strokeColor: RGBAColor,
        fillMode: ShapeFillMode,
        pattern: Pattern16x16?,
        patternBackground: RGBAColor = .white
    ) -> DirtyRect {
        let left = min(x0, x1)
        let right = max(x0, x1)
        let top = min(y0, y1)
        let bottom = max(y0, y1)
        let halfBorder = max(1, borderWidth) / 2

        let cMinX = max(0, left - halfBorder)
        let cMaxX = min(width - 1, right + halfBorder)
        let cMinY = max(0, top - halfBorder)
        let cMaxY = min(height - 1, bottom + halfBorder)
        guard cMinX <= cMaxX, cMinY <= cMaxY else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        // Fill interior first if requested
        if fillMode != .outline {
            let fMinX = max(0, left)
            let fMaxX = min(width - 1, right)
            let fMinY = max(0, top)
            let fMaxY = min(height - 1, bottom)
            if fMinX <= fMaxX, fMinY <= fMaxY {
                for py in fMinY...fMaxY {
                    for px in fMinX...fMaxX {
                        let c: RGBAColor
                        if fillMode == .patternFill, let pattern {
                            c = pattern.isForegroundPixel(x: px, y: py) ? strokeColor : patternBackground
                        } else {
                            c = strokeColor
                        }
                        setPixel(x: px, y: py, color: c)
                    }
                }
            }
        }

        // Draw crisp border edges
        if borderWidth > 0 {
            var arc = 0.0
            _ = drawStrokeSegment(
                from: (Double(left), Double(top)),
                to: (Double(right), Double(top)),
                strokeWidth: borderWidth,
                color: strokeColor,
                isSquare: true,
                arcDistance: &arc
            )
            _ = drawStrokeSegment(
                from: (Double(right), Double(top)),
                to: (Double(right), Double(bottom)),
                strokeWidth: borderWidth,
                color: strokeColor,
                isSquare: true,
                arcDistance: &arc
            )
            _ = drawStrokeSegment(
                from: (Double(right), Double(bottom)),
                to: (Double(left), Double(bottom)),
                strokeWidth: borderWidth,
                color: strokeColor,
                isSquare: true,
                arcDistance: &arc
            )
            _ = drawStrokeSegment(
                from: (Double(left), Double(bottom)),
                to: (Double(left), Double(top)),
                strokeWidth: borderWidth,
                color: strokeColor,
                isSquare: true,
                arcDistance: &arc
            )
        }

        return DirtyRect(minX: cMinX, minY: cMinY, maxX: cMaxX + 1, maxY: cMaxY + 1)
    }

    @discardableResult
    public func drawOval(
        x0: Int,
        y0: Int,
        x1: Int,
        y1: Int,
        borderWidth: Int,
        strokeColor: RGBAColor,
        fillMode: ShapeFillMode,
        pattern: Pattern16x16?,
        patternBackground: RGBAColor = .white
    ) -> DirtyRect {
        let left = Double(min(x0, x1))
        let right = Double(max(x0, x1))
        let top = Double(min(y0, y1))
        let bottom = Double(max(y0, y1))
        let rx = max(0.5, (right - left) * 0.5)
        let ry = max(0.5, (bottom - top) * 0.5)
        let cx = left + rx
        let cy = top + ry

        let pad = max(1, borderWidth)
        let cMinX = max(0, Int(floor(left)) - pad)
        let cMaxX = min(width - 1, Int(ceil(right)) + pad)
        let cMinY = max(0, Int(floor(top)) - pad)
        let cMaxY = min(height - 1, Int(ceil(bottom)) + pad)
        guard cMinX <= cMaxX, cMinY <= cMaxY else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        if fillMode != .outline {
            for py in cMinY...cMaxY {
                let ny = (Double(py) - cy) / ry
                for px in cMinX...cMaxX {
                    let nx = (Double(px) - cx) / rx
                    if nx * nx + ny * ny <= 1.0 {
                        let c: RGBAColor
                        if fillMode == .patternFill, let pattern {
                            c = pattern.isForegroundPixel(x: px, y: py) ? strokeColor : patternBackground
                        } else {
                            c = strokeColor
                        }
                        setPixel(x: px, y: py, color: c)
                    }
                }
            }
        }

        if borderWidth > 0 {
            let circumferenceEstimate = Double.pi * (3 * (rx + ry) - sqrt((3 * rx + ry) * (rx + 3 * ry)))
            let segments = max(32, Int(ceil(circumferenceEstimate / 2.0)))
            let radius = max(0, borderWidth / 2)
            for i in 0..<segments {
                let theta = (Double(i) / Double(segments)) * 2.0 * Double.pi
                let px = Int((cx + rx * cos(theta)).rounded())
                let py = Int((cy + ry * sin(theta)).rounded())
                _ = drawDisc(cx: px, cy: py, radius: radius, color: strokeColor)
            }
        }

        return DirtyRect(minX: cMinX, minY: cMinY, maxX: cMaxX + 1, maxY: cMaxY + 1)
    }

    /// Non-recursive iterative scanline flood fill supporting solid and 16x16 pattern fills.
    @discardableResult
    public func floodFill(
        startX: Int,
        startY: Int,
        fillColor: RGBAColor,
        pattern: Pattern16x16? = nil,
        patternBackground: RGBAColor = .white,
        tolerance: Int = 12
    ) -> DirtyRect {
        guard startX >= 0, startY >= 0, startX < width, startY < height else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        let target = pixel(x: startX, y: startY)
        if pattern == nil, target == fillColor {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        let tolSq = tolerance * tolerance
        var visited = [Bool](repeating: false, count: width * height)

        @inline(__always)
        func matches(_ x: Int, _ y: Int) -> Bool {
            let idx = y * width + x
            if visited[idx] { return false }
            let p = pixel(x: x, y: y)
            return p.colorDistanceSquared(to: target) <= tolSq
        }

        var stack: [(Int, Int)] = [(startX, startY)]
        var minX = startX
        var maxX = startX
        var minY = startY
        var maxY = startY

        while let (seedX, seedY) = stack.popLast() {
            guard matches(seedX, seedY) else { continue }

            var left = seedX
            while left > 0, matches(left - 1, seedY) {
                left -= 1
            }

            var right = seedX
            while right + 1 < width, matches(right + 1, seedY) {
                right += 1
            }

            minX = min(minX, left)
            maxX = max(maxX, right)
            minY = min(minY, seedY)
            maxY = max(maxY, seedY)

            var aboveAdded = false
            var belowAdded = false

            for x in left...right {
                visited[seedY * width + x] = true
                let colorToWrite: RGBAColor
                if let pattern {
                    colorToWrite = pattern.isForegroundPixel(x: x, y: seedY) ? fillColor : patternBackground
                } else {
                    colorToWrite = fillColor
                }
                setPixel(x: x, y: seedY, color: colorToWrite)

                if seedY > 0 {
                    let upMatch = matches(x, seedY - 1)
                    if upMatch && !aboveAdded {
                        stack.append((x, seedY - 1))
                        aboveAdded = true
                    } else if !upMatch {
                        aboveAdded = false
                    }
                }

                if seedY + 1 < height {
                    let downMatch = matches(x, seedY + 1)
                    if downMatch && !belowAdded {
                        stack.append((x, seedY + 1))
                        belowAdded = true
                    } else if !downMatch {
                        belowAdded = false
                    }
                }
            }
        }

        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    /// Discovers a contiguous same-color region via iterative scanline search, returning a tight
    /// bounding box and packed boolean mask (width * height) for Magic Wand and Gradient Flood Fill.
    public func findContiguousRegion(
        startX: Int,
        startY: Int,
        tolerance: Int = 12
    ) -> (bounds: DirtyRect, mask: [Bool])? {
        guard startX >= 0, startY >= 0, startX < width, startY < height else {
            return nil
        }

        let target = pixel(x: startX, y: startY)
        let tolSq = tolerance * tolerance
        var visited = [Bool](repeating: false, count: width * height)

        @inline(__always)
        func matches(_ x: Int, _ y: Int) -> Bool {
            let idx = y * width + x
            if visited[idx] { return false }
            let p = pixel(x: x, y: y)
            return p.colorDistanceSquared(to: target) <= tolSq
        }

        var stack: [(Int, Int)] = [(startX, startY)]
        var minX = startX
        var maxX = startX
        var minY = startY
        var maxY = startY
        var matchedCount = 0

        while let (seedX, seedY) = stack.popLast() {
            guard matches(seedX, seedY) else { continue }

            var left = seedX
            while left > 0, matches(left - 1, seedY) {
                left -= 1
            }

            var right = seedX
            while right + 1 < width, matches(right + 1, seedY) {
                right += 1
            }

            minX = min(minX, left)
            maxX = max(maxX, right)
            minY = min(minY, seedY)
            maxY = max(maxY, seedY)

            var aboveAdded = false
            var belowAdded = false

            for x in left...right {
                visited[seedY * width + x] = true
                matchedCount += 1

                if seedY > 0 {
                    let upMatch = matches(x, seedY - 1)
                    if upMatch && !aboveAdded {
                        stack.append((x, seedY - 1))
                        aboveAdded = true
                    } else if !upMatch {
                        aboveAdded = false
                    }
                }

                if seedY + 1 < height {
                    let downMatch = matches(x, seedY + 1)
                    if downMatch && !belowAdded {
                        stack.append((x, seedY + 1))
                        belowAdded = true
                    } else if !downMatch {
                        belowAdded = false
                    }
                }
            }
        }

        guard matchedCount > 0 else { return nil }
        let bounds = DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
        var mask = [Bool](repeating: false, count: bounds.width * bounds.height)
        for ly in 0..<bounds.height {
            let globalRowOffset = (bounds.minY + ly) * width + bounds.minX
            let localRowOffset = ly * bounds.width
            for lx in 0..<bounds.width {
                mask[localRowOffset + lx] = visited[globalRowOffset + lx]
            }
        }
        return (bounds: bounds, mask: mask)
    }

    /// Fills a contiguous enclosed region with a smooth Linear (top-to-bottom) or Radial (center-to-edge) gradient.
    @discardableResult
    public func floodFillGradient(
        startX: Int,
        startY: Int,
        startColor: RGBAColor,
        endColor: RGBAColor,
        radial: Bool,
        tolerance: Int = 12
    ) -> DirtyRect {
        guard let region = findContiguousRegion(startX: startX, startY: startY, tolerance: tolerance) else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        let bounds = region.bounds
        let mask = region.mask
        let cx = Double(bounds.width - 1) * 0.5
        let cy = Double(bounds.height - 1) * 0.5
        let maxR = max(1.0, hypot(cx, cy))
        let denomY = Double(max(1, bounds.height - 1))

        for ly in 0..<bounds.height {
            let rowOffset = ly * bounds.width
            let gy = bounds.minY + ly
            for lx in 0..<bounds.width where mask[rowOffset + lx] {
                let t: Double
                if radial {
                    t = min(1.0, hypot(Double(lx) - cx, Double(ly) - cy) / maxR)
                } else {
                    t = Double(ly) / denomY
                }
                setPixel(x: bounds.minX + lx, y: gy, color: startColor.lerp(to: endColor, t: t))
            }
        }

        return bounds
    }

    public func flipHorizontal() {
        for y in 0..<height {
            let rowStart = y * width * 4
            for x in 0..<(width / 2) {
                let leftIdx = rowStart + x * 4
                let rightIdx = rowStart + (width - 1 - x) * 4
                for c in 0..<4 {
                    bytes.swapAt(leftIdx + c, rightIdx + c)
                }
            }
        }
    }

    public func flipVertical() {
        let rowBytes = width * 4
        for y in 0..<(height / 2) {
            let topStart = y * rowBytes
            let bottomStart = (height - 1 - y) * rowBytes
            for i in 0..<rowBytes {
                bytes.swapAt(topStart + i, bottomStart + i)
            }
        }
    }

    /// Rotates the canvas artwork 90 degrees clockwise (or counter-clockwise), scaling-to-fit
    /// centered inside the existing canvas dimensions on crisp white paper.
    public func rotate90(clockwise: Bool = true) {
        let copy = PixelBuffer(copying: self)
        fillAll(with: .white)

        // Rotated content dimensions would be (height x width); fit inside (width x height)
        let rotW = Double(copy.height)
        let rotH = Double(copy.width)
        let scale = min(Double(width) / max(1.0, rotW), Double(height) / max(1.0, rotH))
        let dstW = max(1, Int((rotW * scale).rounded()))
        let dstH = max(1, Int((rotH * scale).rounded()))
        let offsetX = (width - dstW) / 2
        let offsetY = (height - dstH) / 2

        for dy in 0..<dstH {
            let ry = Double(dy) / Double(max(1, dstH - 1)) * Double(max(0, copy.width - 1))
            for dx in 0..<dstW {
                let rx = Double(dx) / Double(max(1, dstW - 1)) * Double(max(0, copy.height - 1))
                let srcX: Int
                let srcY: Int
                if clockwise {
                    srcX = Int(ry.rounded())
                    srcY = (copy.height - 1) - Int(rx.rounded())
                } else {
                    srcX = (copy.width - 1) - Int(ry.rounded())
                    srcY = Int(rx.rounded())
                }
                setPixel(x: offsetX + dx, y: offsetY + dy, color: copy.pixel(x: srcX, y: srcY))
            }
        }
    }

    /// Returns a resized copy of this buffer using nearest-neighbor/box sampling to fit within max dimensions.
    public func scaledToFit(maxWidth: Int, maxHeight: Int) -> PixelBuffer {
        guard width > maxWidth || height > maxHeight else {
            return PixelBuffer(copying: self)
        }
        let scale = min(Double(maxWidth) / Double(max(1, width)), Double(maxHeight) / Double(max(1, height)))
        let newW = max(1, Int((Double(width) * scale).rounded()))
        let newH = max(1, Int((Double(height) * scale).rounded()))
        let out = PixelBuffer(width: newW, height: newH, fillColor: .clear)
        for y in 0..<newH {
            let sy = min(height - 1, Int((Double(y) / scale).rounded(.down)))
            for x in 0..<newW {
                let sx = min(width - 1, Int((Double(x) / scale).rounded(.down)))
                out.setPixel(x: x, y: y, color: pixel(x: sx, y: sy))
            }
        }
        return out
    }

    public func invertColors() {
        bytes.withUnsafeMutableBytes { raw in
            let ptr = raw.bindMemory(to: UInt8.self)
            let count = width * height
            for i in 0..<count {
                let idx = i * 4
                ptr[idx] = 255 &- ptr[idx]
                ptr[idx + 1] = 255 &- ptr[idx + 1]
                ptr[idx + 2] = 255 &- ptr[idx + 2]
            }
        }
    }

    // MARK: - Tile Extraction / Replacement (64x64 Undo Tiles)

    public func extractTile(x: Int, y: Int, tileWidth: Int, tileHeight: Int) -> [UInt8] {
        var tile = [UInt8](repeating: 0, count: tileWidth * tileHeight * 4)
        let rowBytes = tileWidth * 4
        for row in 0..<tileHeight {
            let srcOffset = ((y + row) * width + x) * 4
            let dstOffset = row * rowBytes
            tile.replaceSubrange(dstOffset..<(dstOffset + rowBytes), with: bytes[srcOffset..<(srcOffset + rowBytes)])
        }
        return tile
    }

    public func writeTile(x: Int, y: Int, tileWidth: Int, tileHeight: Int, data: [UInt8]) {
        let rowBytes = tileWidth * 4
        for row in 0..<tileHeight {
            let dstOffset = ((y + row) * width + x) * 4
            let srcOffset = row * rowBytes
            bytes.replaceSubrange(dstOffset..<(dstOffset + rowBytes), with: data[srcOffset..<(srcOffset + rowBytes)])
        }
    }

    // MARK: - CGImage & PNG Serialization

    public func makeCGImage() -> CGImage? {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }

    public func pngData() -> Data? {
        guard let cgImage = makeCGImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else { return nil }
        CGImageDestinationAddImage(destination, cgImage, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    /// Exports a crisp 1-page centered printable US Letter Landscape PDF sheet (`792 x 612 pt`).
    public func pdfData() -> Data? {
        guard let cgImage = makeCGImage() else { return nil }
        let pdfData = NSMutableData()
        var mediaBox = CGRect(x: 0, y: 0, width: 792, height: 612)
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        ctx.beginPDFPage(nil)
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(mediaBox)

        let margin: CGFloat = 36
        let availW = mediaBox.width - margin * 2
        let availH = mediaBox.height - margin * 2
        let aspect = CGFloat(width) / CGFloat(max(1, height))
        let drawW = min(availW, availH * aspect)
        let drawH = drawW / aspect
        let drawRect = CGRect(
            x: (mediaBox.width - drawW) * 0.5,
            y: (mediaBox.height - drawH) * 0.5,
            width: drawW,
            height: drawH
        )
        ctx.draw(cgImage, in: drawRect)
        ctx.endPDFPage()
        ctx.closePDF()
        return pdfData as Data
    }

    /// Encodes this buffer as JPEG data (useful for exports and ImageIO decoder verification).
    public func jpegData(compressionQuality: Double = 0.85) -> Data? {
        guard let cgImage = makeCGImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else { return nil }
        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: max(0.1, min(1.0, compressionQuality))
        ]
        CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    /// Thread-safe ImageIO decoder supporting PNG, JPEG, TIFF, HEIC, GIF, WebP, and BMP without AppKit.
    public static func fromImageData(_ data: Data, preserveTransparency: Bool = false) -> PixelBuffer? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }
        let width = cgImage.width
        let height = cgImage.height
        let buffer = PixelBuffer(width: width, height: height, fillColor: preserveTransparency ? .clear : .white)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        buffer.bytes.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(
                data: raw.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo.rawValue
            ) else { return }
            ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        if preserveTransparency {
            // Convert premultiplied RGBA from CGContext back to straight-alpha RGBA8
            let count = width * height
            for i in 0..<count {
                let idx = i * 4
                let a = Int(buffer.bytes[idx + 3])
                if a > 0 && a < 255 {
                    buffer.bytes[idx] = UInt8(min(255, (Int(buffer.bytes[idx]) * 255) / a))
                    buffer.bytes[idx + 1] = UInt8(min(255, (Int(buffer.bytes[idx + 1]) * 255) / a))
                    buffer.bytes[idx + 2] = UInt8(min(255, (Int(buffer.bytes[idx + 2]) * 255) / a))
                }
            }
        }
        return buffer
    }

    public static func fromPNGData(_ data: Data, preserveTransparency: Bool = false) -> PixelBuffer? {
        fromImageData(data, preserveTransparency: preserveTransparency)
    }

    /// Scales and center-crops this buffer to completely fill `(targetWidth, targetHeight)` with bilinear smoothing.
    public func scaledToFill(width targetWidth: Int, height targetHeight: Int) -> PixelBuffer {
        let outW = max(1, targetWidth)
        let outH = max(1, targetHeight)
        let out = PixelBuffer(width: outW, height: outH, fillColor: .white)
        guard width > 0, height > 0 else { return out }

        let scale = max(Double(outW) / Double(width), Double(outH) / Double(height))
        let cropW = Double(outW) / scale
        let cropH = Double(outH) / scale
        let originX = (Double(width) - cropW) * 0.5
        let originY = (Double(height) - cropH) * 0.5

        for y in 0..<outH {
            let sy = originY + (Double(y) + 0.5) / scale - 0.5
            let y0 = max(0, min(height - 1, Int(floor(sy))))
            let y1 = max(0, min(height - 1, y0 + 1))
            let fy = max(0.0, min(1.0, sy - Double(y0)))

            for x in 0..<outW {
                let sx = originX + (Double(x) + 0.5) / scale - 0.5
                let x0 = max(0, min(width - 1, Int(floor(sx))))
                let x1 = max(0, min(width - 1, x0 + 1))
                let fx = max(0.0, min(1.0, sx - Double(x0)))

                let c00 = pixel(x: x0, y: y0)
                let c10 = pixel(x: x1, y: y0)
                let c01 = pixel(x: x0, y: y1)
                let c11 = pixel(x: x1, y: y1)

                let w00 = (1.0 - fx) * (1.0 - fy)
                let w10 = fx * (1.0 - fy)
                let w01 = (1.0 - fx) * fy
                let w11 = fx * fy

                let r = UInt8(max(0, min(255, Int((Double(c00.r) * w00 + Double(c10.r) * w10 + Double(c01.r) * w01 + Double(c11.r) * w11).rounded()))))
                let g = UInt8(max(0, min(255, Int((Double(c00.g) * w00 + Double(c10.g) * w10 + Double(c01.g) * w01 + Double(c11.g) * w11).rounded()))))
                let b = UInt8(max(0, min(255, Int((Double(c00.b) * w00 + Double(c10.b) * w10 + Double(c01.b) * w01 + Double(c11.b) * w11).rounded()))))
                out.setPixel(x: x, y: y, color: RGBAColor(r: r, g: g, b: b, a: 255))
            }
        }
        return out
    }

    /// Converts any photo or drawing into crisp pure-black-on-white Paint-Can coloring book line art
    /// using a noise-smoothed 3x3 Sobel edge detector with bold outline thickening.
    public func toColoringPageLineArt(edgeThreshold: Int = 72) -> PixelBuffer {
        let out = PixelBuffer(width: width, height: height, fillColor: .white)
        guard width >= 3, height >= 3 else { return out }

        let count = width * height
        var luma = [Int](repeating: 255, count: count)
        for i in 0..<count {
            let idx = i * 4
            let a = Int(bytes[idx + 3])
            // Flatten semi-transparent pixels over white paper first
            let r = (Int(bytes[idx]) * a + 255 * (255 - a)) / 255
            let g = (Int(bytes[idx + 1]) * a + 255 * (255 - a)) / 255
            let b = (Int(bytes[idx + 2]) * a + 255 * (255 - a)) / 255
            luma[i] = (77 * r + 150 * g + 29 * b) >> 8
        }

        // Light 3x3 box blur suppresses camera/JPEG speckle noise while preserving major shape edges
        var smooth = luma
        for y in 1..<(height - 1) {
            let row = y * width
            for x in 1..<(width - 1) {
                let sum =
                    luma[row - width + x - 1] + luma[row - width + x] + luma[row - width + x + 1] +
                    luma[row + x - 1]         + luma[row + x]         + luma[row + x + 1] +
                    luma[row + width + x - 1] + luma[row + width + x] + luma[row + width + x + 1]
                smooth[row + x] = sum / 9
            }
        }

        // Sobel gradient magnitude + 1px dilation for crisp, Paint-Can-friendly coloring lines
        let thresh = max(16, edgeThreshold)
        var edges = [Bool](repeating: false, count: count)
        for y in 1..<(height - 1) {
            let row = y * width
            for x in 1..<(width - 1) {
                let tl = smooth[row - width + x - 1]
                let tc = smooth[row - width + x]
                let tr = smooth[row - width + x + 1]
                let ml = smooth[row + x - 1]
                let mr = smooth[row + x + 1]
                let bl = smooth[row + width + x - 1]
                let bc = smooth[row + width + x]
                let br = smooth[row + width + x + 1]

                let gx = -tl + tr - 2 * ml + 2 * mr - bl + br
                let gy = -tl - 2 * tc - tr + bl + 2 * bc + br
                if abs(gx) + abs(gy) >= thresh {
                    edges[row + x] = true
                }
            }
        }

        for y in 1..<(height - 1) {
            let row = y * width
            for x in 1..<(width - 1) where edges[row + x] {
                out.setPixel(x: x, y: y, color: .black)
                out.setPixel(x: x + 1, y: y, color: .black)
                out.setPixel(x: x, y: y + 1, color: .black)
            }
        }
        return out
    }

    /// Generates a downscaled PNG thumbnail (`<= maxDimension` px on longest edge) for QuickLook / Finder previews.
    public func thumbnailPNGData(maxDimension: Int = 512) -> Data? {
        let cap = max(32, maxDimension)
        guard width > cap || height > cap else {
            return pngData()
        }
        let scale = Double(cap) / Double(max(width, height))
        let dstW = max(1, Int((Double(width) * scale).rounded()))
        let dstH = max(1, Int((Double(height) * scale).rounded()))
        return scaledToFill(width: dstW, height: dstH).pngData()
    }
}
