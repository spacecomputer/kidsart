import CoreGraphics
import CoreText
import Foundation
import KidsArtCore

/// Renders Talking Alphabet glyphs and Typewriter strings cleanly into a PixelBuffer
/// using CoreText, supporting solid color, contrast-aware 16x16 pattern fills, centered
/// multiline text, and translucent hover ghosts.
public enum TextRasterizer {
    @discardableResult
    public static func render(
        text: String,
        fontPreset: TextFontPreset,
        fontSize: CGFloat,
        color: RGBAColor,
        pattern: Pattern16x16? = nil,
        opacity: Double = 1.0,
        centeredAt cx: Int,
        cy: Int,
        into buffer: PixelBuffer
    ) -> DirtyRect {
        let trimmed = text.trimmingCharacters(in: .newlines)
        guard !trimmed.isEmpty, opacity > 0.01 else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        let ctFont = CTFontCreateWithName(fontPreset.postScriptFamily as CFString, max(16, fontSize), nil)
        var alignment = CTTextAlignment.center
        let paragraphStyle = withUnsafePointer(to: &alignment) { alignPtr -> CTParagraphStyle in
            var setting = CTParagraphStyleSetting(
                spec: .alignment,
                valueSize: MemoryLayout<CTTextAlignment>.size,
                value: alignPtr
            )
            return CTParagraphStyleCreate(&setting, 1)
        }

        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): ctFont,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1.0, alpha: 1.0),
            NSAttributedString.Key(kCTParagraphStyleAttributeName as String): paragraphStyle
        ]
        let attrString = NSAttributedString(string: trimmed, attributes: attrs)
        let framesetter = CTFramesetterCreateWithAttributedString(attrString)

        let maxBoxW = CGFloat(max(120, buffer.width - 40))
        let maxBoxH = CGFloat(max(80, buffer.height - 40))
        let suggested = CTFramesetterSuggestFrameSizeWithConstraints(
            framesetter,
            CFRange(location: 0, length: attrString.length),
            nil,
            CGSize(width: maxBoxW, height: maxBoxH),
            nil
        )

        let pad: Int = 12
        let maskW = max(16, Int(ceil(suggested.width)) + pad * 2)
        let maskH = max(16, Int(ceil(suggested.height)) + pad * 2)

        // Render alpha coverage mask in grayscale 8-bit CGContext (row 0 is visual top in memory)
        var alphaMask = [UInt8](repeating: 0, count: maskW * maskH)
        let graySpace = CGColorSpaceCreateDeviceGray()
        alphaMask.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(
                data: raw.baseAddress,
                width: maskW,
                height: maskH,
                bitsPerComponent: 8,
                bytesPerRow: maskW,
                space: graySpace,
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return }

            ctx.setFillColor(gray: 0.0, alpha: 1.0)
            ctx.fill(CGRect(x: 0, y: 0, width: maskW, height: maskH))
            ctx.textMatrix = .identity

            let path = CGPath(
                rect: CGRect(x: CGFloat(pad), y: CGFloat(pad), width: suggested.width + 4, height: suggested.height + 4),
                transform: nil
            )
            let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: attrString.length), path, nil)
            CTFrameDraw(frame, ctx)
        }

        // Composite mask centered at (cx, cy) into PixelBuffer (both row 0 = visual top)
        let originX = cx - maskW / 2
        let originY = cy - maskH / 2
        let minX = max(0, originX)
        let maxX = min(buffer.width - 1, originX + maskW - 1)
        let minY = max(0, originY)
        let maxY = min(buffer.height - 1, originY + maskH - 1)
        guard minX <= maxX, minY <= maxY else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }

        // Contrast-aware secondary color so Black and White pattern fills both pop clearly
        let luminance = 0.299 * Double(color.r) + 0.587 * Double(color.g) + 0.114 * Double(color.b)
        let secondaryPatternColor = luminance < 120.0
            ? RGBAColor(hex: 0xCBD5E1)
            : RGBAColor(hex: 0x1E293B)
        let clampedOpacity = min(1.0, max(0.0, opacity))

        for py in minY...maxY {
            let my = py - originY
            for px in minX...maxX {
                let mx = px - originX
                let coverage = alphaMask[my * maskW + mx]
                if coverage > 12 {
                    let baseColor: RGBAColor
                    if let pattern {
                        baseColor = pattern.isForegroundPixel(x: px, y: py) ? color : secondaryPatternColor
                    } else {
                        baseColor = color
                    }
                    let scaledAlpha = UInt8((Double(coverage) * clampedOpacity).rounded())
                    if scaledAlpha > 0 {
                        let blended = RGBAColor(r: baseColor.r, g: baseColor.g, b: baseColor.b, a: scaledAlpha)
                        buffer.setPixel(x: px, y: py, color: blended)
                    }
                }
            }
        }

        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }
}
