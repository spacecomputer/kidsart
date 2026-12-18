import Foundation
import KidsArtCore

/// Represents a lifted pixel region currently riding in the Moving Van.
public struct MovingVanFloatingSelection: Sendable {
    public let pixels: PixelBuffer
    /// Per-pixel mask (width * height) indicating which pixels belong to a lasso selection.
    public let mask: [Bool]?
    public var originX: Int
    public var originY: Int

    public var width: Int { pixels.width }
    public var height: Int { pixels.height }

    public init(pixels: PixelBuffer, mask: [Bool]?, originX: Int, originY: Int) {
        self.pixels = pixels
        self.mask = mask
        self.originX = originX
        self.originY = originY
    }

    public func contains(x: Int, y: Int) -> Bool {
        x >= originX && x < originX + width && y >= originY && y < originY + height
    }

    /// Returns a copy of `pixels` with any lasso/magic-wand masked-out pixels set to `.clear`.
    public func maskedPixelBuffer() -> PixelBuffer {
        guard let mask else { return PixelBuffer(copying: pixels) }
        let out = PixelBuffer(width: width, height: height, fillColor: .clear)
        for y in 0..<height {
            for x in 0..<width where mask[y * width + x] {
                out.setPixel(x: x, y: y, color: pixels.pixel(x: x, y: y))
            }
        }
        return out
    }

    /// Composites the lifted selection onto a target buffer (preview or committed).
    @discardableResult
    public func composite(into target: PixelBuffer, drawBorder: Bool) -> DirtyRect {
        let minX = max(0, originX)
        let maxX = min(target.width - 1, originX + width - 1)
        let minY = max(0, originY)
        let maxY = min(target.height - 1, originY + height - 1)
        guard minX <= maxX, minY <= maxY else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        for py in minY...maxY {
            let sy = py - originY
            for px in minX...maxX {
                let sx = px - originX
                if let mask, !mask[sy * width + sx] { continue }
                let c = pixels.pixel(x: sx, y: sy)
                if c.a > 0 {
                    target.setPixel(x: px, y: py, color: c)
                }
            }
        }

        if drawBorder {
            let dashColor = RGBAColor(hex: 0x0066FF)
            for px in minX...maxX where ((px / 6) % 2 == 0) {
                target.setPixel(x: px, y: minY, color: dashColor)
                target.setPixel(x: px, y: maxY, color: dashColor)
            }
            for py in minY...maxY where ((py / 6) % 2 == 0) {
                target.setPixel(x: minX, y: py, color: dashColor)
                target.setPixel(x: maxX, y: py, color: dashColor)
            }
        }

        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    /// Even-odd ray-casting point-in-polygon helper for freehand lasso selection.
    public static func pointInPolygon(x: Double, y: Double, polygon: [(x: Double, y: Double)]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let xi = polygon[i].x
            let yi = polygon[i].y
            let xj = polygon[j].x
            let yj = polygon[j].y
            if (yi > y) != (yj > y) {
                let intersectX = (xj - xi) * (y - yi) / (yj - yi) + xi
                if x < intersectX {
                    inside.toggle()
                }
            }
            j = i
        }
        return inside
    }
}
