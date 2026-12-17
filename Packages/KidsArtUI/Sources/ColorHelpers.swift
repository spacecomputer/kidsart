import KidsArtCore
import SwiftUI

extension RGBAColor {
    public var swiftUIColor: Color {
        Color(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }

    public var isDark: Bool {
        let luminance = (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255.0
        return luminance < 0.52
    }
}

/// Renders a crisp 16x16 pattern preview tile in SwiftUI.
public struct PatternThumbnailView: View {
    public let pattern: Pattern16x16
    public let foreground: RGBAColor

    public init(pattern: Pattern16x16, foreground: RGBAColor) {
        self.pattern = pattern
        self.foreground = foreground
    }

    public var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            let cellW = size.width / 16.0
            let cellH = size.height / 16.0
            let fg = foreground.swiftUIColor
            for y in 0..<16 {
                for x in 0..<16 where pattern.isForegroundPixel(x: x, y: y) {
                    let rect = CGRect(
                        x: Double(x) * cellW,
                        y: Double(y) * cellH,
                        width: cellW + 0.25,
                        height: cellH + 0.25
                    )
                    context.fill(Path(rect), with: .color(fg))
                }
            }
        }
    }
}
