import Foundation
import KidsArtCore

/// Clean-room generator for Paint-Can-ready Coloring Book Pages and full-color Stampscapes.
public enum BackgroundGenerator {
    public static func generate(
        _ scene: BackgroundSceneID,
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight
    ) -> PixelBuffer {
        let buffer = PixelBuffer(width: width, height: height, fillColor: .white)
        let w = width
        let h = height
        let stroke = max(4, min(w, h) / 140)
        let ink = RGBAColor.black

        switch scene {
        // MARK: - Coloring Book Pages (Closed crisp black outlines on pure white)

        case .castle:
            // Ground horizon line (closed left-to-right)
            var arc = 0.0
            let groundY = (h * 3) / 4
            _ = buffer.drawStrokeSegment(
                from: (0, Double(groundY)), to: (Double(w - 1), Double(groundY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Main castle wall
            _ = buffer.drawRectangle(
                x0: w * 28 / 100, y0: h * 42 / 100, x1: w * 72 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Left & right towers
            _ = buffer.drawRectangle(
                x0: w * 18 / 100, y0: h * 26 / 100, x1: w * 30 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 70 / 100, y0: h * 26 / 100, x1: w * 82 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Center keep
            _ = buffer.drawRectangle(
                x0: w * 42 / 100, y0: h * 20 / 100, x1: w * 58 / 100, y1: h * 42 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Arched gate door
            _ = buffer.drawRectangle(
                x0: w * 44 / 100, y0: h * 54 / 100, x1: w * 56 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Pointed roofs (closed triangles)
            drawTriangleOutline(buffer, x0: w * 16 / 100, y0: h * 26 / 100, x1: w * 24 / 100, y1: h * 11 / 100, x2: w * 32 / 100, y2: h * 26 / 100, stroke: stroke, color: ink)
            drawTriangleOutline(buffer, x0: w * 68 / 100, y0: h * 26 / 100, x1: w * 76 / 100, y1: h * 11 / 100, x2: w * 84 / 100, y2: h * 26 / 100, stroke: stroke, color: ink)
            drawTriangleOutline(buffer, x0: w * 40 / 100, y0: h * 20 / 100, x1: w * 50 / 100, y1: h * 7 / 100, x2: w * 60 / 100, y2: h * 20 / 100, stroke: stroke, color: ink)
            // Sun & puffy cloud
            _ = buffer.drawOval(
                x0: w * 8 / 100, y0: h * 6 / 100, x1: w * 18 / 100, y1: h * 20 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 78 / 100, y0: h * 6 / 100, x1: w * 94 / 100, y1: h * 17 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .underwaterReef:
            // Sandy seafloor
            var arc = 0.0
            let floorY = h * 78 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(floorY)), to: (Double(w - 1), Double(floorY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Big friendly fish
            _ = buffer.drawOval(
                x0: w * 24 / 100, y0: h * 28 / 100, x1: w * 64 / 100, y1: h * 58 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            drawTriangleOutline(buffer, x0: w * 62 / 100, y0: h * 43 / 100, x1: w * 78 / 100, y1: h * 28 / 100, x2: w * 78 / 100, y2: h * 58 / 100, stroke: stroke, color: ink)
            _ = buffer.drawOval(
                x0: w * 32 / 100, y0: h * 36 / 100, x1: w * 38 / 100, y1: h * 44 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Bubbles
            for (bx, by, r) in [(w * 16 / 100, h * 22 / 100, w / 28), (w * 20 / 100, h * 14 / 100, w / 36), (w * 84 / 100, h * 20 / 100, w / 24)] {
                _ = buffer.drawOval(
                    x0: bx - r, y0: by - r, x1: bx + r, y1: by + r,
                    borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
                )
            }
            // Treasure chest on seafloor
            _ = buffer.drawRectangle(
                x0: w * 12 / 100, y0: h * 62 / 100, x1: w * 34 / 100, y1: floorY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 21 / 100, y0: h * 67 / 100, x1: w * 25 / 100, y1: h * 73 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .spaceStation:
            // Planet surface crater horizon
            _ = buffer.drawOval(
                x0: -w / 8, y0: h * 72 / 100, x1: w + w / 8, y1: h * 140 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Ringed planet in top-right sky
            _ = buffer.drawOval(
                x0: w * 60 / 100, y0: h * 18 / 100, x1: w * 92 / 100, y1: h * 32 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 68 / 100, y0: h * 10 / 100, x1: w * 84 / 100, y1: h * 36 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Rocketship on launchpad
            _ = buffer.drawOval(
                x0: w * 28 / 100, y0: h * 18 / 100, x1: w * 46 / 100, y1: h * 66 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 33 / 100, y0: h * 30 / 100, x1: w * 41 / 100, y1: h * 42 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 20 / 100, y0: h * 54 / 100, x1: w * 28 / 100, y1: h * 70 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 46 / 100, y0: h * 54 / 100, x1: w * 54 / 100, y1: h * 70 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Floating moon
            _ = buffer.drawOval(
                x0: w * 8 / 100, y0: h * 10 / 100, x1: w * 20 / 100, y1: h * 26 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .friendlyFarm:
            var arc = 0.0
            let groundY = h * 74 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(groundY)), to: (Double(w - 1), Double(groundY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Big Barn
            _ = buffer.drawRectangle(
                x0: w * 20 / 100, y0: h * 38 / 100, x1: w * 56 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            drawTriangleOutline(buffer, x0: w * 16 / 100, y0: h * 38 / 100, x1: w * 38 / 100, y1: h * 16 / 100, x2: w * 60 / 100, y2: h * 38 / 100, stroke: stroke, color: ink)
            // Barn doors
            _ = buffer.drawRectangle(
                x0: w * 31 / 100, y0: h * 52 / 100, x1: w * 45 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Silo beside barn
            _ = buffer.drawRectangle(
                x0: w * 56 / 100, y0: h * 28 / 100, x1: w * 68 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 56 / 100, y0: h * 20 / 100, x1: w * 68 / 100, y1: h * 36 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Sun & Apple Tree
            _ = buffer.drawOval(
                x0: w * 8 / 100, y0: h * 8 / 100, x1: w * 18 / 100, y1: h * 22 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 80 / 100, y0: h * 50 / 100, x1: w * 86 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 72 / 100, y0: h * 28 / 100, x1: w * 94 / 100, y1: h * 54 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .jungleDino:
            var arc = 0.0
            let groundY = h * 76 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(groundY)), to: (Double(w - 1), Double(groundY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Volcano in background
            drawTriangleOutline(buffer, x0: w * 56 / 100, y0: groundY, x1: w * 74 / 100, y1: h * 20 / 100, x2: w * 94 / 100, y2: groundY, stroke: stroke, color: ink)
            // Friendly dino body + neck + head
            _ = buffer.drawOval(
                x0: w * 18 / 100, y0: h * 46 / 100, x1: w * 52 / 100, y1: h * 68 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 24 / 100, y0: h * 64 / 100, x1: w * 31 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 40 / 100, y0: h * 64 / 100, x1: w * 47 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 44 / 100, y0: h * 24 / 100, x1: w * 52 / 100, y1: h * 52 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 44 / 100, y0: h * 16 / 100, x1: w * 60 / 100, y1: h * 28 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Giant dino egg
            _ = buffer.drawOval(
                x0: w * 8 / 100, y0: h * 58 / 100, x1: w * 18 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        // MARK: - Full-Color Stampscapes

        case .starryNight:
            fillVerticalGradient(
                buffer,
                top: RGBAColor(hex: 0x0B1033),
                bottom: RGBAColor(hex: 0x263B7A)
            )
            // Glowing moon
            _ = buffer.drawDisc(cx: w * 80 / 100, cy: h * 20 / 100, radius: min(w, h) / 11, color: RGBAColor(hex: 0xFFF3B0))
            // Twinkling deterministic starfield
            var rng = DeterministicRNG(seed: 2027)
            for _ in 0..<95 {
                let sx = rng.nextInt(10...(w - 10))
                let sy = rng.nextInt(10...(h * 72 / 100))
                let r = rng.nextInt(2...5)
                let col = rng.nextUnit() < 0.7 ? RGBAColor.white : RGBAColor(hex: 0xFFE66D)
                _ = buffer.drawDisc(cx: sx, cy: sy, radius: r, color: col)
            }
            // Rolling dark midnight hills
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 68 / 100, x1: w * 70 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0x162447), fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 35 / 100, y0: h * 72 / 100, x1: w * 120 / 100, y1: h * 135 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0x1F4068), fillMode: .solidFill, pattern: nil
            )

        case .sunnyMeadow:
            fillVerticalGradient(
                buffer,
                top: RGBAColor(hex: 0x4FC3F7),
                bottom: RGBAColor(hex: 0xE1F5FE)
            )
            // Warm sun
            _ = buffer.drawDisc(cx: w * 16 / 100, cy: h * 18 / 100, radius: min(w, h) / 10, color: RGBAColor(hex: 0xFFD500))
            // Fluffy white clouds
            for (cx, cy) in [(w * 48 / 100, h * 18 / 100), (w * 78 / 100, h * 24 / 100)] {
                let r = min(w, h) / 16
                _ = buffer.drawDisc(cx: cx - r, cy: cy, radius: r, color: .white)
                _ = buffer.drawDisc(cx: cx, cy: cy - r / 2, radius: r + 8, color: .white)
                _ = buffer.drawDisc(cx: cx + r, cy: cy, radius: r, color: .white)
            }
            // Lush green hills
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 62 / 100, x1: w * 72 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0x66BB6A), fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 30 / 100, y0: h * 66 / 100, x1: w * 125 / 100, y1: h * 135 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0x43A047), fillMode: .solidFill, pattern: nil
            )

        case .deepOcean:
            fillVerticalGradient(
                buffer,
                top: RGBAColor(hex: 0x00B4D8),
                bottom: RGBAColor(hex: 0x03045E)
            )
            // Rising bubbles
            var rng = DeterministicRNG(seed: 777)
            for _ in 0..<35 {
                let bx = rng.nextInt(20...(w - 20))
                let by = rng.nextInt(20...(h * 78 / 100))
                let r = rng.nextInt(6...22)
                _ = buffer.drawOval(
                    x0: bx - r, y0: by - r, x1: bx + r, y1: by + r,
                    borderWidth: 2, strokeColor: RGBAColor(hex: 0xCAF0F8), fillMode: .outline, pattern: nil
                )
            }
            // Golden seabed
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 76 / 100, x1: w * 116 / 100, y1: h * 135 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xE9C46A), fillMode: .solidFill, pattern: nil
            )

        case .desertSunset:
            fillVerticalGradient(
                buffer,
                top: RGBAColor(hex: 0x5E2B97),
                bottom: RGBAColor(hex: 0xFF7B00)
            )
            // Giant sunset sun on horizon
            _ = buffer.drawDisc(cx: w / 2, cy: h * 64 / 100, radius: min(w, h) / 6, color: RGBAColor(hex: 0xFFD500))
            // Layered desert dunes
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 66 / 100, x1: w * 70 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xD96B27), fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 32 / 100, y0: h * 70 / 100, x1: w * 120 / 100, y1: h * 135 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xA8431B), fillMode: .solidFill, pattern: nil
            )

        case .pirateShip:
            // Closed sea horizon
            var arc = 0.0
            let seaY = h * 76 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(seaY)), to: (Double(w - 1), Double(seaY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Ship hull (closed box + cabin)
            _ = buffer.drawRectangle(
                x0: w * 22 / 100, y0: h * 58 / 100, x1: w * 78 / 100, y1: seaY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 60 / 100, y0: h * 46 / 100, x1: w * 78 / 100, y1: h * 58 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Portholes
            for px in [w * 34 / 100, w * 46 / 100, w * 58 / 100] {
                _ = buffer.drawOval(
                    x0: px - w * 3 / 100, y0: h * 64 / 100, x1: px + w * 3 / 100, y1: h * 71 / 100,
                    borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
                )
            }
            // Mast & big billowing rectangular sail + pirate pennant flag
            _ = buffer.drawRectangle(
                x0: w * 46 / 100, y0: h * 14 / 100, x1: w * 49 / 100, y1: h * 58 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 26 / 100, y0: h * 24 / 100, x1: w * 64 / 100, y1: h * 48 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            drawTriangleOutline(
                buffer,
                x0: w * 49 / 100, y0: h * 14 / 100,
                x1: w * 66 / 100, y1: h * 18 / 100,
                x2: w * 49 / 100, y2: h * 22 / 100,
                stroke: stroke, color: ink
            )
            // Sun
            _ = buffer.drawOval(
                x0: w * 80 / 100, y0: h * 8 / 100, x1: w * 92 / 100, y1: h * 24 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .robotWorkshop:
            // Closed floor line
            var arc = 0.0
            let floorY = h * 80 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(floorY)), to: (Double(w - 1), Double(floorY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Giant friendly robot torso, head, belly screen, arms & legs
            _ = buffer.drawRectangle(
                x0: w * 34 / 100, y0: h * 36 / 100, x1: w * 66 / 100, y1: h * 68 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 40 / 100, y0: h * 42 / 100, x1: w * 60 / 100, y1: h * 58 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 38 / 100, y0: h * 16 / 100, x1: w * 62 / 100, y1: h * 36 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Eyes & antenna bulb
            _ = buffer.drawOval(x0: w * 43 / 100, y0: h * 22 / 100, x1: w * 49 / 100, y1: h * 29 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 51 / 100, y0: h * 22 / 100, x1: w * 57 / 100, y1: h * 29 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 47 / 100, y0: h * 6 / 100, x1: w * 53 / 100, y1: h * 14 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            // Arms & legs
            _ = buffer.drawRectangle(x0: w * 20 / 100, y0: h * 40 / 100, x1: w * 34 / 100, y1: h * 48 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawRectangle(x0: w * 66 / 100, y0: h * 40 / 100, x1: w * 80 / 100, y1: h * 48 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawRectangle(x0: w * 38 / 100, y0: h * 68 / 100, x1: w * 47 / 100, y1: floorY, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawRectangle(x0: w * 53 / 100, y0: h * 68 / 100, x1: w * 62 / 100, y1: floorY, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)

        case .winterWonderland:
            fillVerticalGradient(buffer, top: RGBAColor(hex: 0x3B82F6), bottom: RGBAColor(hex: 0xE0F2FE))
            // Snowy rolling hills
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 62 / 100, x1: w * 68 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xF8FAFC), fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 35 / 100, y0: h * 66 / 100, x1: w * 115 / 100, y1: h * 135 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xE2E8F0), fillMode: .solidFill, pattern: nil
            )
            // Falling snow dots
            var rng = DeterministicRNG(seed: 0x5A0F_2027)
            for _ in 0..<85 {
                let sx = rng.nextInt(0...(w - 1))
                let sy = rng.nextInt(0...(h * 70 / 100))
                let r = rng.nextInt(2...max(4, min(w, h) / 140))
                _ = buffer.drawDisc(cx: sx, cy: sy, radius: r, color: .white)
            }

        case .rainbowSky:
            fillVerticalGradient(buffer, top: RGBAColor(hex: 0x7DD3FC), bottom: RGBAColor(hex: 0xFEF9C3))
            // Giant pastel rainbow arc across sky
            let bands: [RGBAColor] = [
                RGBAColor(hex: 0xFF6B6B),
                RGBAColor(hex: 0xFFA94D),
                RGBAColor(hex: 0xFFE066),
                RGBAColor(hex: 0x69DB7C),
                RGBAColor(hex: 0x4DABF7),
                RGBAColor(hex: 0xB197FC)
            ]
            let cx = Double(w) * 0.5
            let cy = Double(h) * 0.85
            let maxR = Double(min(w, h)) * 0.72
            let bandThick = Double(min(w, h)) * 0.055
            for y in 0..<h {
                let dy = Double(y) - cy
                for x in 0..<w {
                    let dx = Double(x) - cx
                    let dist = hypot(dx, dy)
                    let idx = Int((maxR - dist) / bandThick)
                    if idx >= 0 && idx < bands.count && y < h * 80 / 100 {
                        buffer.setPixel(x: x, y: y, color: bands[idx])
                    }
                }
            }
            // Fluffy clouds anchoring both ends of the rainbow
            for (cloudX, cloudY) in [(w * 16 / 100, h * 76 / 100), (w * 84 / 100, h * 76 / 100)] {
                let cr = min(w, h) / 11
                _ = buffer.drawDisc(cx: cloudX - cr, cy: cloudY, radius: cr, color: .white)
                _ = buffer.drawDisc(cx: cloudX, cy: cloudY - cr / 2, radius: cr + cr / 5, color: .white)
                _ = buffer.drawDisc(cx: cloudX + cr, cy: cloudY, radius: cr, color: .white)
            }

        case .treehouseFort:
            // Closed grass ground line
            var arc = 0.0
            let groundY = h * 82 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(groundY)), to: (Double(w - 1), Double(groundY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Sturdy tree trunk
            _ = buffer.drawRectangle(
                x0: w * 40 / 100, y0: h * 50 / 100, x1: w * 60 / 100, y1: groundY,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Big fluffy leafy canopy behind the wooden fort
            _ = buffer.drawOval(
                x0: w * 18 / 100, y0: h * 10 / 100, x1: w * 82 / 100, y1: h * 56 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Wooden treehouse fort cabin (filled white first so Paint Can fills cabin separately from leaves!)
            _ = buffer.drawRectangle(
                x0: w * 32 / 100, y0: h * 30 / 100, x1: w * 68 / 100, y1: h * 54 / 100,
                borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 32 / 100, y0: h * 30 / 100, x1: w * 68 / 100, y1: h * 54 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Fort roof triangle + window + door
            drawTriangleOutline(
                buffer,
                x0: w * 28 / 100, y0: h * 30 / 100,
                x1: w * 50 / 100, y1: h * 15 / 100,
                x2: w * 72 / 100, y2: h * 30 / 100,
                stroke: stroke, color: ink
            )
            _ = buffer.drawRectangle(
                x0: w * 38 / 100, y0: h * 36 / 100, x1: w * 48 / 100, y1: h * 46 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            _ = buffer.drawRectangle(
                x0: w * 54 / 100, y0: h * 38 / 100, x1: w * 63 / 100, y1: h * 54 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )
            // Sun
            _ = buffer.drawOval(
                x0: w * 82 / 100, y0: h * 8 / 100, x1: w * 94 / 100, y1: h * 24 / 100,
                borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil
            )

        case .butterflyGarden:
            // Closed meadow line
            var arc = 0.0
            let meadowY = h * 80 / 100
            _ = buffer.drawStrokeSegment(
                from: (0, Double(meadowY)), to: (Double(w - 1), Double(meadowY)),
                strokeWidth: stroke, color: ink, arcDistance: &arc
            )
            // Giant Paint-Can-ready butterfly: 4 large closed wings + center body + head
            _ = buffer.drawOval(x0: w * 18 / 100, y0: h * 14 / 100, x1: w * 46 / 100, y1: h * 46 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 54 / 100, y0: h * 14 / 100, x1: w * 82 / 100, y1: h * 46 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 24 / 100, y0: h * 44 / 100, x1: w * 46 / 100, y1: h * 68 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 54 / 100, y0: h * 44 / 100, x1: w * 76 / 100, y1: h * 68 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            // Wing spots
            _ = buffer.drawOval(x0: w * 26 / 100, y0: h * 22 / 100, x1: w * 38 / 100, y1: h * 36 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 62 / 100, y0: h * 22 / 100, x1: w * 74 / 100, y1: h * 36 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            // Butterfly torso & head (white fill first for crisp Paint Can separation)
            _ = buffer.drawOval(x0: w * 46 / 100, y0: h * 26 / 100, x1: w * 54 / 100, y1: h * 66 / 100, borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil)
            _ = buffer.drawOval(x0: w * 46 / 100, y0: h * 26 / 100, x1: w * 54 / 100, y1: h * 66 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            _ = buffer.drawOval(x0: w * 45 / 100, y0: h * 14 / 100, x1: w * 55 / 100, y1: h * 27 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            // Two big garden flowers on the left and right
            for fx in [w * 14 / 100, w * 86 / 100] {
                _ = buffer.drawRectangle(x0: fx - stroke, y0: h * 64 / 100, x1: fx + stroke, y1: meadowY, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
                _ = buffer.drawOval(x0: fx - w * 6 / 100, y0: h * 54 / 100, x1: fx + w * 6 / 100, y1: h * 68 / 100, borderWidth: stroke, strokeColor: ink, fillMode: .outline, pattern: nil)
            }

        case .coralReef:
            fillVerticalGradient(buffer, top: RGBAColor(hex: 0x06B6D4), bottom: RGBAColor(hex: 0x0C4A6E))
            // Sandy ocean floor
            _ = buffer.drawOval(
                x0: -w / 8, y0: h * 76 / 100, x1: w * 112 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xFDE68A), fillMode: .solidFill, pattern: nil
            )
            // Vibrant coral mounds
            let corals: [(Int, Int, Int, RGBAColor)] = [
                (w * 16 / 100, h * 76 / 100, min(w, h) / 7, RGBAColor(hex: 0xFF6B6B)),
                (w * 32 / 100, h * 80 / 100, min(w, h) / 9, RGBAColor(hex: 0xF472B6)),
                (w * 72 / 100, h * 78 / 100, min(w, h) / 8, RGBAColor(hex: 0xFB923C)),
                (w * 86 / 100, h * 75 / 100, min(w, h) / 7, RGBAColor(hex: 0xC084FC))
            ]
            for (cx, cy, r, col) in corals {
                _ = buffer.drawDisc(cx: cx, cy: cy, radius: r, color: col)
                _ = buffer.drawDisc(cx: cx - r / 2, cy: cy - r / 2, radius: r / 2, color: col)
                _ = buffer.drawDisc(cx: cx + r / 2, cy: cy - r / 2, radius: r / 2, color: col)
            }
            // Shimmering bubbles rising to the surface
            var rng = DeterministicRNG(seed: 0xC02A_1EEF)
            for _ in 0..<45 {
                let bx = rng.nextInt(0...(w - 1))
                let by = rng.nextInt((h * 8 / 100)...(h * 72 / 100))
                let br = rng.nextInt(4...max(8, min(w, h) / 70))
                _ = buffer.drawOval(x0: bx - br, y0: by - br, x1: bx + br, y1: by + br, borderWidth: 2, strokeColor: RGBAColor(r: 224, g: 247, b: 250, a: 180), fillMode: .outline, pattern: nil)
            }

        case .candyLand:
            fillVerticalGradient(buffer, top: RGBAColor(hex: 0xFBCFE8), bottom: RGBAColor(hex: 0xFEF08A))
            // Pastel frosting hills
            _ = buffer.drawOval(
                x0: -w / 6, y0: h * 64 / 100, x1: w * 65 / 100, y1: h * 130 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xA7F3D0), fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawOval(
                x0: w * 38 / 100, y0: h * 62 / 100, x1: w * 116 / 100, y1: h * 132 / 100,
                borderWidth: 0, strokeColor: RGBAColor(hex: 0xF9A8D4), fillMode: .solidFill, pattern: nil
            )
            // Giant colorful lollipops dotting the candy hills
            let lollies: [(Int, Int, RGBAColor)] = [
                (w * 18 / 100, h * 50 / 100, RGBAColor(hex: 0xEF4444)),
                (w * 46 / 100, h * 54 / 100, RGBAColor(hex: 0x3B82F6)),
                (w * 78 / 100, h * 48 / 100, RGBAColor(hex: 0xA855F7))
            ]
            for (lx, ly, col) in lollies {
                let r = min(w, h) / 13
                _ = buffer.drawRectangle(x0: lx - 4, y0: ly, x1: lx + 4, y1: h * 74 / 100, borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil)
                _ = buffer.drawDisc(cx: lx, cy: ly, radius: r, color: col)
                _ = buffer.drawDisc(cx: lx, cy: ly, radius: r * 2 / 3, color: .white)
                _ = buffer.drawDisc(cx: lx, cy: ly, radius: r / 3, color: col)
            }
        }

        return buffer
    }

    private static func fillVerticalGradient(_ buffer: PixelBuffer, top: RGBAColor, bottom: RGBAColor) {
        let h = max(1, buffer.height - 1)
        for y in 0..<buffer.height {
            let t = Double(y) / Double(h)
            let c = RGBAColor(
                r: UInt8((Double(top.r) + (Double(bottom.r) - Double(top.r)) * t).rounded()),
                g: UInt8((Double(top.g) + (Double(bottom.g) - Double(top.g)) * t).rounded()),
                b: UInt8((Double(top.b) + (Double(bottom.b) - Double(top.b)) * t).rounded()),
                a: 255
            )
            for x in 0..<buffer.width {
                buffer.setPixel(x: x, y: y, color: c)
            }
        }
    }

    private static func drawTriangleOutline(
        _ buffer: PixelBuffer,
        x0: Int, y0: Int,
        x1: Int, y1: Int,
        x2: Int, y2: Int,
        stroke: Int,
        color: RGBAColor
    ) {
        var arc = 0.0
        _ = buffer.drawStrokeSegment(from: (Double(x0), Double(y0)), to: (Double(x1), Double(y1)), strokeWidth: stroke, color: color, arcDistance: &arc)
        _ = buffer.drawStrokeSegment(from: (Double(x1), Double(y1)), to: (Double(x2), Double(y2)), strokeWidth: stroke, color: color, arcDistance: &arc)
        _ = buffer.drawStrokeSegment(from: (Double(x2), Double(y2)), to: (Double(x0), Double(y0)), strokeWidth: stroke, color: color, arcDistance: &arc)
    }
}
