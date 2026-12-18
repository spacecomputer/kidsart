import Foundation
import KidsArtCore

/// A 32x32 RGBA pixel-art stamp (built-in or user-created in the Stamp Editor).
public struct StampItem: Identifiable, Equatable, Sendable, Codable {
    public static let gridSize = 32

    public let id: String
    public var name: String
    public var category: StampCategory
    /// 32 * 32 RGBA8 pixels (alpha = 0 means transparent).
    public var pixels: [UInt8]
    public var isCustom: Bool

    public init(
        id: String,
        name: String,
        category: StampCategory,
        pixels: [UInt8],
        isCustom: Bool = false
    ) {
        precondition(pixels.count == Self.gridSize * Self.gridSize * 4, "Stamp must be 32x32 RGBA")
        self.id = id
        self.name = name
        self.category = category
        self.pixels = pixels
        self.isCustom = isCustom
    }

    public func pixel(x: Int, y: Int) -> RGBAColor {
        guard x >= 0, y >= 0, x < Self.gridSize, y < Self.gridSize else { return .clear }
        let idx = (y * Self.gridSize + x) * 4
        return RGBAColor(r: pixels[idx], g: pixels[idx + 1], b: pixels[idx + 2], a: pixels[idx + 3])
    }

    public mutating func setPixel(x: Int, y: Int, color: RGBAColor) {
        guard x >= 0, y >= 0, x < Self.gridSize, y < Self.gridSize else { return }
        let idx = (y * Self.gridSize + x) * 4
        pixels[idx] = color.r
        pixels[idx + 1] = color.g
        pixels[idx + 2] = color.b
        pixels[idx + 3] = color.a
    }

    /// Stamps this 32x32 graphic centered at `(cx, cy)` using crisp nearest-neighbor scaling,
    /// optionally mirrored horizontally for facing-pair scenes.
    @discardableResult
    public func stamp(
        centeredAt cx: Int,
        cy: Int,
        sizeTier: StampSizeTier,
        opacity: Double = 1.0,
        flippedHorizontally: Bool = false,
        into buffer: PixelBuffer
    ) -> DirtyRect {
        let targetSize = sizeTier.pixelSize
        let startX = cx - targetSize / 2
        let startY = cy - targetSize / 2
        let minX = max(0, startX)
        let maxX = min(buffer.width - 1, startX + targetSize - 1)
        let minY = max(0, startY)
        let maxY = min(buffer.height - 1, startY + targetSize - 1)
        let clampedOpacity = min(1.0, max(0.0, opacity))
        guard minX <= maxX, minY <= maxY, clampedOpacity > 0.01 else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        for py in minY...maxY {
            let sy = ((py - startY) * Self.gridSize) / targetSize
            for px in minX...maxX {
                let rawSX = ((px - startX) * Self.gridSize) / targetSize
                let sx = flippedHorizontally ? (Self.gridSize - 1 - rawSX) : rawSX
                let c = pixel(x: sx, y: sy)
                if c.a > 0 {
                    let outAlpha = clampedOpacity >= 0.999
                        ? c.a
                        : UInt8((Double(c.a) * clampedOpacity).rounded())
                    if outAlpha > 0 {
                        buffer.setPixel(x: px, y: py, color: RGBAColor(r: c.r, g: c.g, b: c.b, a: outAlpha))
                    }
                }
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    public static func makeBlank(name: String = "My Stamp") -> StampItem {
        StampItem(
            id: "custom-\(UUID().uuidString)",
            name: name,
            category: .myStamps,
            pixels: [UInt8](repeating: 0, count: gridSize * gridSize * 4),
            isCustom: true
        )
    }
}
