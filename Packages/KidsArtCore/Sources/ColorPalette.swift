import Foundation

/// 8-bit RGBA color value used directly by the raster backing store and palette definitions.
public struct RGBAColor: Equatable, Hashable, Sendable, Codable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8
    public var a: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(hex: UInt32, alpha: UInt8 = 255) {
        self.r = UInt8((hex >> 16) & 0xFF)
        self.g = UInt8((hex >> 8) & 0xFF)
        self.b = UInt8(hex & 0xFF)
        self.a = alpha
    }

    public static let white = RGBAColor(r: 255, g: 255, b: 255, a: 255)
    public static let black = RGBAColor(r: 0, g: 0, b: 0, a: 255)
    public static let clear = RGBAColor(r: 0, g: 0, b: 0, a: 0)

    /// Squared Euclidean RGB distance for flood-fill tolerance checks.
    public func colorDistanceSquared(to other: RGBAColor) -> Int {
        let dr = Int(r) - Int(other.r)
        let dg = Int(g) - Int(other.g)
        let db = Int(b) - Int(other.b)
        let da = Int(a) - Int(other.a)
        return dr * dr + dg * dg + db * db + da * da
    }

    /// Linearly interpolates between `self` and `other` for `t` in `[0, 1]`.
    public func lerp(to other: RGBAColor, t: Double) -> RGBAColor {
        let clamped = max(0.0, min(1.0, t))
        let inv = 1.0 - clamped
        return RGBAColor(
            r: UInt8((Double(r) * inv + Double(other.r) * clamped).rounded()),
            g: UInt8((Double(g) * inv + Double(other.g) * clamped).rounded()),
            b: UInt8((Double(b) * inv + Double(other.b) * clamped).rounded()),
            a: UInt8((Double(a) * inv + Double(other.a) * clamped).rounded())
        )
    }

    /// Computes a playful, high-contrast companion color for Linear & Radial Paint Can gradients.
    public func gradientPartner() -> RGBAColor {
        let rf = Double(r) / 255.0
        let gf = Double(g) / 255.0
        let bf = Double(b) / 255.0
        let maxC = max(rf, gf, bf)
        let minC = min(rf, gf, bf)
        let delta = maxC - minC
        let luminance = 0.299 * rf + 0.587 * gf + 0.114 * bf

        // Neutral / grayscale colors pair with a bright sky-gold or slate accent
        if delta < 0.08 {
            return luminance < 0.5
                ? RGBAColor(hex: 0x5DADE2) // Sky blue partner for black/dark gray
                : RGBAColor(hex: 0xFFD166) // Sunny gold partner for white/silver
        }

        var hue: Double
        if maxC == rf {
            hue = ((gf - bf) / delta).truncatingRemainder(dividingBy: 6.0) / 6.0
        } else if maxC == gf {
            hue = (((bf - rf) / delta) + 2.0) / 6.0
        } else {
            hue = (((rf - gf) / delta) + 4.0) / 6.0
        }
        if hue < 0 { hue += 1.0 }

        // Shift hue ~55° for an analogous cheerful rainbow blend, brightened gently toward sunny white
        let shifted = RGBAColor.fromHue(hue + 0.15)
        return shifted.lerp(to: .white, t: luminance < 0.45 ? 0.35 : 0.20)
    }

    /// Creates a saturated rainbow color from a normalized hue in [0, 1).
    public static func fromHue(_ hue: Double) -> RGBAColor {
        let h = (hue.truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0) * 6.0
        let i = Int(h)
        let f = h - Double(i)
        let q = 1.0 - f
        let (r, g, b): (Double, Double, Double) = switch i % 6 {
        case 0: (1.0, f, 0.0)
        case 1: (q, 1.0, 0.0)
        case 2: (0.0, 1.0, f)
        case 3: (0.0, q, 1.0)
        case 4: (f, 0.0, 1.0)
        default: (1.0, 0.0, q)
        }
        return RGBAColor(
            r: UInt8((r * 255.0).rounded()),
            g: UInt8((g * 255.0).rounded()),
            b: UInt8((b * 255.0).rounded()),
            a: 255
        )
    }
}

public struct ColorPalette: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let colors: [RGBAColor]

    public init(id: String, name: String, colors: [RGBAColor]) {
        self.id = id
        self.name = name
        self.colors = colors
    }

    public static let classic16 = ColorPalette(
        id: "classic16",
        name: "Classic 16",
        colors: [
            RGBAColor(hex: 0x000000), // Black
            RGBAColor(hex: 0xFFFFFF), // White
            RGBAColor(hex: 0xE52521), // Bright Red
            RGBAColor(hex: 0xFF7B00), // Tangerine
            RGBAColor(hex: 0xFFD500), // Sunny Yellow
            RGBAColor(hex: 0x2ECC40), // Apple Green
            RGBAColor(hex: 0x009E60), // Forest Green
            RGBAColor(hex: 0x00C2D1), // Cyan Sky
            RGBAColor(hex: 0x0066FF), // Cobalt Blue
            RGBAColor(hex: 0x1D2B53), // Midnight Navy
            RGBAColor(hex: 0x8A2BE2), // Grape Purple
            RGBAColor(hex: 0xFF4F9A), // Bubblegum Pink
            RGBAColor(hex: 0x8B4513), // Chocolate Brown
            RGBAColor(hex: 0xD2B48C), // Sand Tan
            RGBAColor(hex: 0x7F8C8D), // Slate Gray
            RGBAColor(hex: 0xBDC3C7)  // Silver
        ]
    )

    public static let pastelPop = ColorPalette(
        id: "pastel",
        name: "Pastel Pop",
        colors: [
            RGBAColor(hex: 0x2D3142),
            RGBAColor(hex: 0xFFFFFF),
            RGBAColor(hex: 0xFFADAD),
            RGBAColor(hex: 0xFFD6A5),
            RGBAColor(hex: 0xFDFFB6),
            RGBAColor(hex: 0xCAFFBF),
            RGBAColor(hex: 0x9BF6FF),
            RGBAColor(hex: 0xA0C4FF),
            RGBAColor(hex: 0xBDB2FF),
            RGBAColor(hex: 0xFFC6FF),
            RGBAColor(hex: 0xF4ACB7),
            RGBAColor(hex: 0xD8E2DC),
            RGBAColor(hex: 0xFFE5D9),
            RGBAColor(hex: 0xCDEAC0),
            RGBAColor(hex: 0xB5838D),
            RGBAColor(hex: 0x6D6875)
        ]
    )

    public static let neonLaser = ColorPalette(
        id: "neon",
        name: "Neon Laser",
        colors: [
            RGBAColor(hex: 0x0B0914),
            RGBAColor(hex: 0xF8F9FA),
            RGBAColor(hex: 0xFF0055),
            RGBAColor(hex: 0xFF5500),
            RGBAColor(hex: 0xFFEE00),
            RGBAColor(hex: 0x55FF00),
            RGBAColor(hex: 0x00FFAA),
            RGBAColor(hex: 0x00EEFF),
            RGBAColor(hex: 0x0088FF),
            RGBAColor(hex: 0x6600FF),
            RGBAColor(hex: 0xCC00FF),
            RGBAColor(hex: 0xFF00BB),
            RGBAColor(hex: 0xFF88CC),
            RGBAColor(hex: 0xAAFF66),
            RGBAColor(hex: 0x66FFFF),
            RGBAColor(hex: 0x4A4E69)
        ]
    )

    public static let earthNature = ColorPalette(
        id: "earth",
        name: "Earth & Critters",
        colors: [
            RGBAColor(hex: 0x1E1B18),
            RGBAColor(hex: 0xFAF6F0),
            RGBAColor(hex: 0x9B2226),
            RGBAColor(hex: 0xCA6702),
            RGBAColor(hex: 0xEE9B00),
            RGBAColor(hex: 0xE9D8A6),
            RGBAColor(hex: 0x94D2BD),
            RGBAColor(hex: 0x0A9396),
            RGBAColor(hex: 0x005F73),
            RGBAColor(hex: 0x386641),
            RGBAColor(hex: 0x6A994E),
            RGBAColor(hex: 0xA7C957),
            RGBAColor(hex: 0x7F4F24),
            RGBAColor(hex: 0x936639),
            RGBAColor(hex: 0xB08968),
            RGBAColor(hex: 0x582F0E)
        ]
    )

    public static let monochrome = ColorPalette(
        id: "monochrome",
        name: "Ink & Charcoal",
        colors: [
            RGBAColor(hex: 0x000000),
            RGBAColor(hex: 0xFFFFFF),
            RGBAColor(hex: 0x1A1A1A),
            RGBAColor(hex: 0x333333),
            RGBAColor(hex: 0x4D4D4D),
            RGBAColor(hex: 0x666666),
            RGBAColor(hex: 0x808080),
            RGBAColor(hex: 0x999999),
            RGBAColor(hex: 0xB3B3B3),
            RGBAColor(hex: 0xCCCCCC),
            RGBAColor(hex: 0xE6E6E6),
            RGBAColor(hex: 0x2C3E50), // Blueprint Indigo
            RGBAColor(hex: 0x5D6D7E), // Graphite Blue
            RGBAColor(hex: 0x4A3728), // Dark Sepia
            RGBAColor(hex: 0x8D6E63), // Warm Chalk
            RGBAColor(hex: 0xD7CCC8)  // Parchment
        ]
    )

    /// High-contrast 1991 early-Mac 16-color strip ordered like the classic vertical color bar.
    public static let retro1991 = ColorPalette(
        id: "retro1991",
        name: "Retro 1991",
        colors: [
            RGBAColor(hex: 0x000000), // Ink Black
            RGBAColor(hex: 0xFFFFFF), // Paper White
            RGBAColor(hex: 0x8B4513), // Warm Brown
            RGBAColor(hex: 0x7E7E7E), // Classic Gray
            RGBAColor(hex: 0xEE1D23), // CRT Red
            RGBAColor(hex: 0xFF7F00), // Tangerine
            RGBAColor(hex: 0xFFEE00), // Bright Yellow
            RGBAColor(hex: 0x4CE022), // Neon Lime
            RGBAColor(hex: 0x008A2E), // Kelly Green
            RGBAColor(hex: 0x22DDFF), // Electric Cyan
            RGBAColor(hex: 0x0055FF), // Royal Blue
            RGBAColor(hex: 0x28199E), // Deep Cobalt
            RGBAColor(hex: 0x8B18FF), // Grape Violet
            RGBAColor(hex: 0xFF14B8), // Hot Magenta
            RGBAColor(hex: 0xFF88CC), // Bubblegum Rose
            RGBAColor(hex: 0xC8C8C8)  // Platinum Silver
        ]
    )

    public static let allPalettes: [ColorPalette] = [
        .classic16,
        .retro1991,
        .pastelPop,
        .neonLaser,
        .earthNature,
        .monochrome
    ]
}

/// 16x16 seamless bitmask pattern used by Paint Can and Shape pattern fills.
public struct Pattern16x16: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: String
    public let name: String
    /// 16 rows of 16-bit masks; bit 1 = active foreground color, bit 0 = secondary/white background.
    public let rows: [UInt16]

    public init(id: String, name: String, rows: [UInt16]) {
        precondition(rows.count == 16, "Pattern16x16 requires exactly 16 rows")
        self.id = id
        self.name = name
        self.rows = rows
    }

    public func isForegroundPixel(x: Int, y: Int) -> Bool {
        let wrappedY = ((y % 16) + 16) % 16
        let wrappedX = ((x % 16) + 16) % 16
        let bit = (rows[wrappedY] >> (15 - wrappedX)) & 1
        return bit == 1
    }

    public static let builtInPatterns: [Pattern16x16] = [
        Pattern16x16(
            id: "checker",
            name: "Checkerboard",
            rows: (0..<16).map { row in
                (row / 4) % 2 == 0 ? 0xF0F0 : 0x0F0F
            }
        ),
        Pattern16x16(
            id: "polka",
            name: "Polka Dots",
            rows: [
                0x0000, 0x0600, 0x0F00, 0x0F00,
                0x0600, 0x0000, 0x0000, 0x0000,
                0x0000, 0x0060, 0x00F0, 0x00F0,
                0x0060, 0x0000, 0x0000, 0x0000
            ]
        ),
        Pattern16x16(
            id: "stripes",
            name: "Diagonal Stripes",
            rows: (0..<16).map { row in
                let shift = row % 4
                let base: UInt16 = 0b1100_1100_1100_1100
                return (base >> shift) | (base << (16 - shift))
            }
        ),
        Pattern16x16(
            id: "bricks",
            name: "Bricks",
            rows: [
                0xFFFF, 0x8080, 0x8080, 0x8080,
                0x8080, 0x8080, 0x8080, 0x8080,
                0xFFFF, 0x0808, 0x0808, 0x0808,
                0x0808, 0x0808, 0x0808, 0x0808
            ]
        ),
        Pattern16x16(
            id: "waves",
            name: "Ocean Waves",
            rows: [
                0x0000, 0x380E, 0x4411, 0x82A0,
                0x0000, 0x0000, 0x0000, 0x0000,
                0x0000, 0x0380, 0x0440, 0xA820,
                0x0000, 0x0000, 0x0000, 0x0000
            ]
        ),
        Pattern16x16(
            id: "stars",
            name: "Tiny Stars",
            rows: [
                0x0000, 0x0400, 0x0E00, 0x1F00,
                0x0E00, 0x0400, 0x0000, 0x0000,
                0x0000, 0x0040, 0x00E0, 0x01F0,
                0x00E0, 0x0040, 0x0000, 0x0000
            ]
        ),
        Pattern16x16(
            id: "grid",
            name: "Graph Paper",
            rows: [
                0xFFFF, 0x8080, 0x8080, 0x8080,
                0x8080, 0x8080, 0x8080, 0x8080,
                0xFFFF, 0x8080, 0x8080, 0x8080,
                0x8080, 0x8080, 0x8080, 0x8080
            ]
        ),
        Pattern16x16(
            id: "hearts",
            name: "Hearts",
            rows: [
                0x0000, 0x6C00, 0xFE00, 0xFE00,
                0x7C00, 0x3800, 0x1000, 0x0000,
                0x0000, 0x006C, 0x00FE, 0x00FE,
                0x007C, 0x0038, 0x0010, 0x0000
            ]
        )
    ]
}
