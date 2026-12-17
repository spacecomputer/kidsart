import Foundation
import KidsArtCore
import Observation
import ProceduralBrushes

/// 8-frame looping Moopies (Moving Pictures) animation session where every brush stroke
/// paints phase-shifted motion across all frames automatically.
@Observable
@MainActor
public final class MoopiesSession {
    public static let defaultWidth = 800
    public static let defaultHeight = 600
    public static let frameCount = 8

    public let width: Int
    public let height: Int
    public private(set) var frames: [PixelBuffer]
    public var currentFrameIndex: Int = 0
    public var isPlaying: Bool = true
    public var fps: Double = 10.0
    public var onionSkinEnabled: Bool = false
    public var activeBrush: MoopieBrushStyle = .shimmeringBubbles
    public var activeColor: RGBAColor = ColorPalette.classic16.colors[7] // Cyan Sky
    public private(set) var revision: UInt64 = 0

    private var strokeCounter: UInt64 = 1

    public init(width: Int = MoopiesSession.defaultWidth, height: Int = MoopiesSession.defaultHeight) {
        self.width = width
        self.height = height
        self.frames = (0..<Self.frameCount).map { _ in
            PixelBuffer(width: width, height: height, fillColor: .white)
        }
    }

    public func advanceFrame() {
        currentFrameIndex = (currentFrameIndex + 1) % frames.count
    }

    public func clearAllFrames() {
        for frame in frames {
            frame.fillAll(with: .white)
        }
        revision &+= 1
    }

    public func applyBackdrop(_ scene: BackgroundSceneID) {
        let bg = BackgroundGenerator.generate(scene, width: width, height: height)
        for i in 0..<frames.count {
            frames[i] = PixelBuffer(copying: bg)
        }
        revision &+= 1
    }

    /// Paints an animated motif across all 8 frames with continuous phase-shifted motion!
    public func paintAnimatedStroke(atX x: Double, y: Double) {
        strokeCounter &+= 1
        let baseSeed = strokeCounter &* 0x9E37_79B9
        let cx = Int(x.rounded())
        let cy = Int(y.rounded())

        for frameIdx in 0..<frames.count {
            let phase = (Double(frameIdx) / Double(frames.count)) * 2.0 * Double.pi
            let frame = frames[frameIdx]
            var rng = DeterministicRNG(seed: baseSeed ^ UInt64(frameIdx + 1))

            switch activeBrush {
            case .shimmeringBubbles:
                let rise = Int((Double(frameIdx) * 9.0).rounded())
                let sway = Int((sin(phase) * 10.0).rounded())
                let r = 10 + Int((sin(phase) * 3.0).rounded())
                let bx = cx + sway
                let by = cy - rise
                let tint = RGBAColor(r: activeColor.r, g: activeColor.g, b: activeColor.b, a: 85)
                _ = frame.drawDisc(cx: bx, cy: by, radius: r, color: tint)
                _ = frame.drawOval(
                    x0: bx - r, y0: by - r, x1: bx + r, y1: by + r,
                    borderWidth: 2, strokeColor: activeColor, fillMode: .outline, pattern: nil
                )
                _ = frame.drawDisc(cx: bx - r / 3, cy: by - r / 3, radius: max(2, r / 4), color: .white)

            case .rainbowFireflies:
                let col = RGBAColor.fromHue(Double(frameIdx) / Double(frames.count) + Double(strokeCounter % 12) / 12.0)
                let ox = Int((cos(phase) * 18.0).rounded())
                let oy = Int((sin(phase * 2.0) * 12.0).rounded())
                let glowR = 6 + (frameIdx % 3) * 3
                _ = frame.drawDisc(cx: cx + ox, cy: cy + oy, radius: glowR + 4, color: RGBAColor(r: col.r, g: col.g, b: col.b, a: 90))
                _ = frame.drawDisc(cx: cx + ox, cy: cy + oy, radius: glowR, color: col)

            case .bouncingStars:
                let bounceY = Int((sin(phase * 0.5) * 32.0).rounded())
                let r = 11 + (frameIdx % 2) * 3
                let col = frameIdx % 2 == 0 ? activeColor : RGBAColor(hex: 0xFFD500)
                _ = frame.drawDisc(cx: cx, cy: cy - bounceY, radius: r / 2, color: col)
                _ = frame.drawRectangle(
                    x0: cx - 3, y0: cy - bounceY - r, x1: cx + 3, y1: cy - bounceY + r,
                    borderWidth: 1, strokeColor: col, fillMode: .solidFill, pattern: nil
                )
                _ = frame.drawRectangle(
                    x0: cx - r, y0: cy - bounceY - 3, x1: cx + r, y1: cy - bounceY + 3,
                    borderWidth: 1, strokeColor: col, fillMode: .solidFill, pattern: nil
                )

            case .dancingConfetti:
                for k in 0..<4 {
                    let spread = 24
                    let dx = rng.nextInt(-spread...spread)
                    let dy = rng.nextInt(-spread...spread) + frameIdx * 4
                    let col = ColorPalette.classic16.colors[(frameIdx + k * 3 + Int(strokeCounter % 16)) % 16]
                    _ = frame.drawRectangle(
                        x0: cx + dx - 4, y0: cy + dy - 3, x1: cx + dx + 4, y1: cy + dy + 3,
                        borderWidth: 1, strokeColor: col, fillMode: .solidFill, pattern: nil
                    )
                }

            case .wigglingWorms:
                let col = activeColor
                for seg in 0..<4 {
                    let wx = cx + seg * 10 - 15
                    let wy = cy + Int((sin(phase + Double(seg) * 0.9) * 11.0).rounded())
                    _ = frame.drawDisc(cx: wx, cy: wy, radius: 7, color: col)
                }

            case .snowfall:
                let fallY = (cy + frameIdx * 12) % max(1, height)
                let driftX = cx + Int((sin(phase) * 14.0).rounded())
                _ = frame.drawDisc(cx: driftX, cy: fallY, radius: 5, color: RGBAColor(hex: 0xB3E5FC))
                _ = frame.drawDisc(cx: driftX, cy: fallY, radius: 3, color: .white)
            }
        }
        revision &+= 1
    }

    public func currentRenderedBuffer() -> PixelBuffer {
        guard onionSkinEnabled else {
            return frames[currentFrameIndex]
        }
        let prevIndex = (currentFrameIndex - 1 + frames.count) % frames.count
        let out = PixelBuffer(copying: frames[currentFrameIndex])
        let prev = frames[prevIndex]
        for y in 0..<height {
            for x in 0..<width {
                let curP = out.pixel(x: x, y: y)
                let prevP = prev.pixel(x: x, y: y)
                if curP == .white && prevP != .white {
                    out.setPixel(x: x, y: y, color: RGBAColor(r: prevP.r, g: prevP.g, b: prevP.b, a: 72))
                }
            }
        }
        return out
    }
}
