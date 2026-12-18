import Foundation
import KidsArtCore

/// Procedurally generates clean-room mystery brass-rubbing illustrations
/// revealed by the Hidden Picture eraser mode.
public enum HiddenPictureGenerator {
    public static func generate(
        _ id: HiddenPictureID,
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight
    ) -> PixelBuffer {
        let buffer = PixelBuffer(width: width, height: height, fillColor: RGBAColor(hex: 0xFAF6EA))
        let ink = RGBAColor(hex: 0x263238)
        let accent = RGBAColor(hex: 0x546E7A)
        let cx = width / 2
        let cy = height / 2
        let unit = min(width, height) / 10
        let stroke = max(4, unit / 14)

        // Subtle vintage halftone paper dots so revealed areas feel like a real rubbing!
        for y in stride(from: 8, to: height, by: 16) {
            for x in stride(from: (y / 16) % 2 == 0 ? 8 : 16, to: width, by: 16) {
                buffer.setPixel(x: x, y: y, color: RGBAColor(hex: 0xDDD6C5))
            }
        }

        switch id {
        case .butterfly:
            let pat = Pattern16x16.builtInPatterns[1] // Polka dots
            // Upper wings
            _ = buffer.drawOval(
                x0: cx - unit * 4, y0: cy - unit * 3, x1: cx - unit / 3, y1: cy + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: pat,
                patternBackground: RGBAColor(hex: 0xFFE8A3)
            )
            _ = buffer.drawOval(
                x0: cx + unit / 3, y0: cy - unit * 3, x1: cx + unit * 4, y1: cy + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: pat,
                patternBackground: RGBAColor(hex: 0xFFE8A3)
            )
            // Lower wings
            _ = buffer.drawOval(
                x0: cx - unit * 3, y0: cy, x1: cx - unit / 4, y1: cy + unit * 3,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: cx + unit / 4, y0: cy, x1: cx + unit * 3, y1: cy + unit * 3,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            // Inner wing spots
            _ = buffer.drawDisc(cx: cx - unit * 2, cy: cy + unit + unit / 2, radius: unit / 2, color: RGBAColor(hex: 0xFAF6EA))
            _ = buffer.drawDisc(cx: cx + unit * 2, cy: cy + unit + unit / 2, radius: unit / 2, color: RGBAColor(hex: 0xFAF6EA))
            // Body & antennae
            _ = buffer.drawOval(
                x0: cx - unit / 3, y0: cy - unit * 2, x1: cx + unit / 3, y1: cy + unit * 3,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            var arc = 0.0
            _ = buffer.drawStrokeSegment(
                from: (Double(cx - unit / 4), Double(cy - unit * 2)),
                to: (Double(cx - unit), Double(cy - unit * 3 - unit / 2)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            _ = buffer.drawStrokeSegment(
                from: (Double(cx + unit / 4), Double(cy - unit * 2)),
                to: (Double(cx + unit), Double(cy - unit * 3 - unit / 2)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )

        case .rocketShip:
            let stripes = Pattern16x16.builtInPatterns[2]
            // Body
            _ = buffer.drawOval(
                x0: cx - unit * 2, y0: cy - unit * 4, x1: cx + unit * 2, y1: cy + unit * 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: stripes,
                patternBackground: RGBAColor(hex: 0xE3F2FD)
            )
            // Porthole window
            _ = buffer.drawOval(
                x0: cx - unit, y0: cy - unit * 2, x1: cx + unit, y1: cy,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawDisc(cx: cx, cy: cy - unit, radius: unit * 2 / 3, color: RGBAColor(hex: 0xFFF9C4))
            // Fins & booster flame
            _ = buffer.drawRectangle(
                x0: cx - unit * 3, y0: cy + unit / 2, x1: cx - unit, y1: cy + unit * 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: cx + unit, y0: cy + unit / 2, x1: cx + unit * 3, y1: cy + unit * 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: cx - unit, y0: cy + unit * 2, x1: cx + unit, y1: cy + unit * 4,
                borderWidth: stroke, strokeColor: accent, fillMode: .solidFill, pattern: nil
            )
            // Stars around rocket
            for (sx, sy) in [(cx - unit * 4, cy - unit * 3), (cx + unit * 4, cy - unit * 2), (cx - unit * 4, cy + unit * 2)] {
                _ = buffer.drawDisc(cx: sx, cy: sy, radius: unit / 3, color: ink)
            }

        case .dinosaur:
            let checker = Pattern16x16.builtInPatterns[0]
            // Friendly brontosaurus silhouette
            _ = buffer.drawOval(
                x0: cx - unit * 3, y0: cy - unit / 2, x1: cx + unit * 2, y1: cy + unit * 2 + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: checker,
                patternBackground: RGBAColor(hex: 0xDCEDC8)
            )
            // Long neck & head
            var arc = 0.0
            _ = buffer.drawStrokeSegment(
                from: (Double(cx + unit), Double(cy)),
                to: (Double(cx + unit * 3), Double(cy - unit * 3)),
                strokeWidth: unit, color: ink, arcDistance: &arc
            )
            _ = buffer.drawOval(
                x0: cx + unit * 2 + unit / 2, y0: cy - unit * 3 - unit / 2,
                x1: cx + unit * 4 + unit / 2, y1: cy - unit * 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawDisc(cx: cx + unit * 3 + unit / 2, cy: cy - unit * 3, radius: unit / 6, color: .white)
            // Tail & legs
            _ = buffer.drawStrokeSegment(
                from: (Double(cx - unit * 2 - unit / 2), Double(cy + unit)),
                to: (Double(cx - unit * 4 - unit / 2), Double(cy + unit * 2)),
                strokeWidth: unit / 2, color: ink, arcDistance: &arc
            )
            _ = buffer.drawRectangle(
                x0: cx - unit * 2, y0: cy + unit * 2, x1: cx - unit, y1: cy + unit * 4,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: cx + unit / 2, y0: cy + unit * 2, x1: cx + unit + unit / 2, y1: cy + unit * 4,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )

        case .sailboat:
            let waves = Pattern16x16.builtInPatterns[4]
            // Ocean waves along bottom
            _ = buffer.drawRectangle(
                x0: 0, y0: cy + unit * 2, x1: width - 1, y1: height - 1,
                borderWidth: stroke, strokeColor: accent, fillMode: .patternFill, pattern: waves,
                patternBackground: RGBAColor(hex: 0xE1F5FE)
            )
            // Hull
            _ = buffer.drawRectangle(
                x0: cx - unit * 3, y0: cy + unit, x1: cx + unit * 3, y1: cy + unit * 2 + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            // Mast & sails
            var arc = 0.0
            _ = buffer.drawStrokeSegment(
                from: (Double(cx), Double(cy + unit)),
                to: (Double(cx), Double(cy - unit * 3 - unit / 2)),
                strokeWidth: stroke * 2, color: ink, arcDistance: &arc
            )
            _ = buffer.drawRectangle(
                x0: cx + stroke, y0: cy - unit * 3, x1: cx + unit * 3, y1: cy + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Sun
            _ = buffer.drawDisc(cx: cx - unit * 3, cy: cy - unit * 3, radius: unit, color: accent)

        case .pirateShip:
            let checker = Pattern16x16.builtInPatterns[0]
            // Sea floor waves
            _ = buffer.drawRectangle(
                x0: 0, y0: cy + unit * 2, x1: width - 1, y1: height - 1,
                borderWidth: stroke, strokeColor: accent, fillMode: .patternFill, pattern: Pattern16x16.builtInPatterns[4],
                patternBackground: RGBAColor(hex: 0xE0F2FE)
            )
            // Galleon hull
            _ = buffer.drawRectangle(
                x0: cx - unit * 3 - unit / 2, y0: cy + unit / 2, x1: cx + unit * 3 + unit / 2, y1: cy + unit * 2 + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            // Mast & striped sail
            _ = buffer.drawRectangle(
                x0: cx - unit / 5, y0: cy - unit * 3 - unit / 2, x1: cx + unit / 5, y1: cy + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: cx - unit * 2, y0: cy - unit * 2 - unit / 2, x1: cx + unit * 2 + unit / 2, y1: cy,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: checker,
                patternBackground: RGBAColor(hex: 0xFFF8E1)
            )
            // Flag on top
            _ = buffer.drawRectangle(
                x0: cx + unit / 5, y0: cy - unit * 3 - unit / 2, x1: cx + unit * 2, y1: cy - unit * 2 - unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .solidFill, pattern: nil
            )

        case .friendlySquid:
            let polka = Pattern16x16.builtInPatterns[1]
            // Domed mantle head
            _ = buffer.drawOval(
                x0: cx - unit * 2, y0: cy - unit * 3 - unit / 2, x1: cx + unit * 2, y1: cy + unit / 2,
                borderWidth: stroke, strokeColor: ink, fillMode: .patternFill, pattern: polka,
                patternBackground: RGBAColor(hex: 0xFCE4EC)
            )
            // Big expressive eyes
            _ = buffer.drawDisc(cx: cx - unit * 3 / 4, cy: cy - unit / 2, radius: unit / 2, color: .white)
            _ = buffer.drawDisc(cx: cx + unit * 3 / 4, cy: cy - unit / 2, radius: unit / 2, color: .white)
            _ = buffer.drawDisc(cx: cx - unit * 3 / 4, cy: cy - unit / 2, radius: unit / 4, color: ink)
            _ = buffer.drawDisc(cx: cx + unit * 3 / 4, cy: cy - unit / 2, radius: unit / 4, color: ink)
            // 6 curling tentacles
            var arc = 0.0
            for i in -2...3 {
                let startX = Double(cx) + Double(i) * Double(unit) * 0.65
                let endX = startX + Double(i) * Double(unit) * 0.5
                _ = buffer.drawStrokeSegment(
                    from: (startX, Double(cy + unit / 2)),
                    to: (endX, Double(cy + unit * 3 + unit / 2)),
                    strokeWidth: max(stroke, unit / 3),
                    color: ink,
                    arcDistance: &arc
                )
            }
        }

        return buffer
    }
}
