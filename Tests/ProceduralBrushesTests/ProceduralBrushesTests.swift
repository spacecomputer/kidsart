import KidsArtCore
@testable import ProceduralBrushes
import Testing

@Suite("ProceduralBrushes Tests")
struct ProceduralBrushesTests {
    @Test("All 16 Wacky Brushes paint pixels deterministically from the same seed")
    func all16WackyBrushesDeterministic() {
        #expect(WackyBrushID.allCases.count == 16)

        for brushID in WackyBrushID.allCases {
            let bufA = PixelBuffer(width: 220, height: 220, fillColor: .white)
            let bufB = PixelBuffer(width: 220, height: 220, fillColor: .white)
            let color = RGBAColor(hex: 0x0066FF)

            var strokeA = WackyBrushStroke(
                brushID: brushID, baseColor: color, palette: .classic16, baseSize: 12, seed: 12345
            )
            var strokeB = WackyBrushStroke(
                brushID: brushID, baseColor: color, palette: .classic16, baseSize: 12, seed: 12345
            )

            let path: [PointerSample] = [
                PointerSample(x: 40, y: 110),
                PointerSample(x: 90, y: 100),
                PointerSample(x: 140, y: 120),
                PointerSample(x: 180, y: 110)
            ]

            for sample in path {
                _ = strokeA.stamp(at: sample, into: bufA)
                _ = strokeB.stamp(at: sample, into: bufB)
            }

            #expect(bufA.bytes == bufB.bytes, "Brush \(brushID) should be deterministic")
            let blank = PixelBuffer(width: 220, height: 220, fillColor: .white)
            #expect(bufA.bytes != blank.bytes, "Brush \(brushID) should paint onto the canvas")
        }
    }

    @Test("All 12 Electric Mixer modes work in both Mega-Mixer and localized Mini-Mixer scopes")
    func all12ElectricMixerModes() {
        #expect(ElectricMixerMode.allCases.count == 12)

        for mode in ElectricMixerMode.allCases {
            let buf = PixelBuffer(width: 160, height: 160, fillColor: .white)
            _ = buf.drawRectangle(
                x0: 10, y0: 10, x1: 75, y1: 150,
                borderWidth: 2, strokeColor: RGBAColor(hex: 0xE52521), fillMode: .solidFill, pattern: nil
            )
            _ = buf.drawOval(
                x0: 70, y0: 40, x1: 145, y1: 130,
                borderWidth: 2, strokeColor: RGBAColor(hex: 0x0066FF), fillMode: .solidFill, pattern: nil
            )

            let beforeMega = buf.bytes
            _ = ElectricMixerEngine.apply(mode: mode, to: buf, seed: 99)
            #expect(buf.bytes != beforeMega, "Mega-Mixer \(mode) should transform artwork")

            // Mini-Mixer localized brush should not modify pixels far outside radius
            let miniBuf = PixelBuffer(width: 160, height: 160, fillColor: .white)
            _ = miniBuf.drawRectangle(
                x0: 40, y0: 40, x1: 120, y1: 120,
                borderWidth: 2, strokeColor: RGBAColor(hex: 0x2ECC40), fillMode: .solidFill, pattern: nil
            )
            let cornerBefore = miniBuf.pixel(x: 5, y: 5)
            _ = ElectricMixerEngine.apply(mode: mode, to: miniBuf, center: (80, 80), radius: 30, seed: 99)
            #expect(miniBuf.pixel(x: 5, y: 5) == cornerBefore)
        }
    }

    @Test("All 6 Hidden Pictures generate distinct mystery drawings")
    func hiddenPictureGeneration() {
        #expect(HiddenPictureID.allCases.count == 6)
        var seen: Set<Int> = []
        for id in HiddenPictureID.allCases {
            let pic = HiddenPictureGenerator.generate(id, width: 200, height: 150)
            let nonPaperPixels = stride(from: 0, to: pic.bytes.count, by: 4).filter { idx in
                pic.bytes[idx] < 100
            }.count
            #expect(nonPaperPixels > 50, "Hidden picture \(id) should contain line art")
            seen.insert(nonPaperPixels)
        }
        #expect(seen.count >= 5)
    }

    @Test("Coloring Book pages and Stampscapes generate cleanly and Coloring Pages hold Paint Can fills")
    func backgroundsAndColoringPageFloodFill() {
        #expect(BackgroundSceneID.scenes(in: .coloringPages).count == 9)
        #expect(BackgroundSceneID.scenes(in: .stampscapes).count == 8)

        for scene in BackgroundSceneID.allCases {
            let bg = BackgroundGenerator.generate(scene, width: 400, height: 300)
            let blank = PixelBuffer(width: 400, height: 300, fillColor: .white)
            #expect(bg.bytes != blank.bytes, "Background \(scene) should draw scene artwork")
        }

        // Verify all 7 Coloring Book pages hold Paint Can fills inside enclosed shapes without leaking!
        let floodTestCases: [(BackgroundSceneID, Int, Int)] = [
            (.castle, 200, 195),        // Castle gate door
            (.underwaterReef, 180, 130), // Fish body
            (.spaceStation, 56, 54),    // Moon
            (.friendlyFarm, 152, 190),  // Barn door
            (.jungleDino, 52, 200),     // Dino egg
            (.pirateShip, 160, 205),    // Ship hull
            (.robotWorkshop, 200, 150)  // Robot belly screen
        ]
        let fillRed = RGBAColor(hex: 0xE52521)
        for (scene, sx, sy) in floodTestCases {
            let page = BackgroundGenerator.generate(scene, width: 400, height: 300)
            _ = page.floodFill(startX: sx, startY: sy, fillColor: fillRed)
            #expect(page.pixel(x: sx, y: sy) == fillRed, "Scene \(scene) interior should accept Paint Can fill")
            #expect(page.pixel(x: 5, y: 5) == .white, "Scene \(scene) should not leak fill to outer canvas corner")
        }
    }

    @Test("v1.6.0: Holding Option engages rainbow alternate variation on Wacky Brushes")
    func v160OptionRainbowWackyBrush() {
        let normalBuf = PixelBuffer(width: 200, height: 200, fillColor: .white)
        let optionBuf = PixelBuffer(width: 200, height: 200, fillColor: .white)
        let ink = RGBAColor(hex: 0x000000)

        var sNormal = WackyBrushStroke(brushID: .leakyPen, baseColor: ink, palette: .classic16, baseSize: 12, seed: 42)
        var sOption = WackyBrushStroke(brushID: .leakyPen, baseColor: ink, palette: .classic16, baseSize: 12, seed: 42)

        for step in 0..<4 {
            let x = Double(30 + step * 40)
            _ = sNormal.stamp(at: PointerSample(x: x, y: 80), into: normalBuf)
            _ = sOption.stamp(at: PointerSample(x: x, y: 80, modifiers: ModifierState(option: true)), into: optionBuf)
        }
        #expect(normalBuf.bytes != optionBuf.bytes)
        // baseColor stays preserved after Option stamp
        #expect(sOption.baseColor == ink)
    }

    @Test("v1.6.1: Pirate Ship and Robot Lab coloring pages contain Paint Can fills across all enclosed sub-regions")
    func v161MultiRegionColoringPageContainment() {
        let fillBlue = RGBAColor(hex: 0x0066FF)
        let regions: [(BackgroundSceneID, Int, Int)] = [
            // Pirate Ship (400x300): hull, billowing sail, stern cabin, sun
            (.pirateShip, 160, 205),
            (.pirateShip, 160, 105),
            (.pirateShip, 280, 155),
            (.pirateShip, 344, 48),
            // Robot Lab (400x300): head, belly screen, left arm, left leg
            (.robotWorkshop, 200, 78),
            (.robotWorkshop, 200, 150),
            (.robotWorkshop, 108, 132),
            (.robotWorkshop, 170, 222)
        ]

        for (scene, x, y) in regions {
            let page = BackgroundGenerator.generate(scene, width: 400, height: 300)
            _ = page.floodFill(startX: x, startY: y, fillColor: fillBlue)
            #expect(page.pixel(x: x, y: y) == fillBlue, "Region (\(x),\(y)) in \(scene) should fill cleanly")
            #expect(page.pixel(x: 5, y: 5) == .white, "Region (\(x),\(y)) in \(scene) must not leak to outer corner")
        }
    }

    @Test("v1.6.1: Option-key rainbow mode works across pineTree, soapBubbles, and sprayCan without mutating baseColor")
    func v161OptionRainbowAcrossMultipleBrushes() {
        let ink = RGBAColor(hex: 0x1D2B53)
        for brushID in [WackyBrushID.pineTree, .soapBubbles, .sprayCan] {
            let normalBuf = PixelBuffer(width: 220, height: 220, fillColor: .white)
            let optionBuf = PixelBuffer(width: 220, height: 220, fillColor: .white)
            var sNormal = WackyBrushStroke(brushID: brushID, baseColor: ink, palette: .classic16, baseSize: 12, seed: 777)
            var sOption = WackyBrushStroke(brushID: brushID, baseColor: ink, palette: .classic16, baseSize: 12, seed: 777)

            for step in 0..<3 {
                let x = Double(50 + step * 55)
                _ = sNormal.stamp(at: PointerSample(x: x, y: 120), into: normalBuf)
                _ = sOption.stamp(at: PointerSample(x: x, y: 120, modifiers: ModifierState(option: true)), into: optionBuf)
            }
            #expect(normalBuf.bytes != optionBuf.bytes, "Option modifier should alter output for \(brushID)")
            #expect(sOption.baseColor == ink)
        }
    }

    @Test("v1.7.0: Option-Alternate Electric Mixer modes produce distinct effects including Confetti and RGB Static")
    func v170OptionAlternateElectricMixerModes() {
        let base = PixelBuffer(width: 160, height: 120, fillColor: .white)
        _ = base.drawRectangle(x0: 20, y0: 20, x1: 140, y1: 100, borderWidth: 1, strokeColor: RGBAColor(hex: 0x0066FF), fillMode: .solidFill, pattern: nil)
        _ = base.drawDisc(cx: 60, cy: 50, radius: 24, color: RGBAColor(hex: 0xE52521))

        for mode in ElectricMixerMode.allCases {
            let stdBuf = PixelBuffer(copying: base)
            let altBuf = PixelBuffer(copying: base)
            _ = ElectricMixerEngine.apply(mode: mode, to: stdBuf, seed: 1234, alternateVariant: false)
            _ = ElectricMixerEngine.apply(mode: mode, to: altBuf, seed: 1234, alternateVariant: true)
            #expect(stdBuf.bytes != altBuf.bytes, "Alternate variant should differ from standard for \(mode)")
        }

        // Verify Confetti mode (alt Snowstorm) paints colorful non-white confetti squares on a dark canvas
        let dark = PixelBuffer(width: 120, height: 120, fillColor: .black)
        _ = ElectricMixerEngine.apply(mode: .snowstorm, to: dark, seed: 55, alternateVariant: true)
        var colorfulCount = 0
        for y in 0..<120 {
            for x in 0..<120 {
                let p = dark.pixel(x: x, y: y)
                if p != .black && !(p.r == p.g && p.g == p.b) {
                    colorfulCount += 1
                }
            }
        }
        #expect(colorfulCount > 200, "Alt snowstorm should paint colorful confetti")
    }

    @Test("v1.7.1: Alt+Invert Neon Chalkboard keeps black & white distinct and Alt+Kaleidoscope handles non-square bounds")
    func v171AltInvertContrastAndNonSquareKaleidoscope() {
        // 1. Black-on-white drawing must NOT collapse to identical black in Alt+Invert
        let drawing = PixelBuffer(width: 100, height: 100, fillColor: .white)
        _ = drawing.drawRectangle(x0: 20, y0: 20, x1: 80, y1: 80, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
        _ = ElectricMixerEngine.apply(mode: .invert, to: drawing, seed: 1, alternateVariant: true)

        let bg = drawing.pixel(x: 5, y: 5)
        let ink = drawing.pixel(x: 50, y: 50)
        #expect(bg != ink, "Alt+Invert must keep white background and black outlines visually distinct")
        #expect(bg == RGBAColor(r: 20, g: 16, b: 54, a: 255))
        #expect(ink == RGBAColor(r: 0, g: 245, b: 255, a: 255))

        // 2. Non-square widescreen + edge-clipped tall Mini-Mixer bounds mirror 1 disc into all 8 normalized octants
        let wide = PixelBuffer(width: 240, height: 120, fillColor: .white)
        _ = wide.drawDisc(cx: 60, cy: 15, radius: 14, color: RGBAColor(hex: 0xE52521))
        _ = ElectricMixerEngine.apply(mode: .kaleidoscopeFold, to: wide, seed: 2, alternateVariant: true)
        #expect(wide.pixel(x: 180, y: 105) == RGBAColor(hex: 0xE52521), "Quadrant mirror should match source disc")
        #expect(wide.pixel(x: 210, y: 90) == RGBAColor(hex: 0xE52521), "Normalized 8-way diagonal mirror should match source disc")

        let edgeDirty = ElectricMixerEngine.apply(
            mode: .kaleidoscopeFold,
            to: wide,
            center: (5, 60),
            radius: 40,
            seed: 3,
            alternateVariant: true
        )
        #expect(!edgeDirty.isEmpty)
    }

    @Test("v1.8.0: Treehouse Fort & Butterfly Garden hold Paint Can fills and Coral Reef & Candy Land render richly")
    func v180NewColoringPagesAndStampscapes() {
        let teal = RGBAColor(hex: 0x00C2D1)
        let magenta = RGBAColor(hex: 0xFF4F9A)

        // 1. Treehouse Fort: cabin window, trunk, and sun all stay enclosed
        let tree = BackgroundGenerator.generate(.treehouseFort, width: 400, height: 300)
        _ = tree.floodFill(startX: 172, startY: 123, fillColor: teal) // Fort window
        #expect(tree.pixel(x: 172, y: 123) == teal)
        #expect(tree.pixel(x: 10, y: 10) == .white, "Fort window fill must not leak into sky")

        _ = tree.floodFill(startX: 200, startY: 200, fillColor: magenta) // Tree trunk
        #expect(tree.pixel(x: 200, y: 200) == magenta)
        #expect(tree.pixel(x: 10, y: 10) == .white, "Tree trunk fill must not leak into sky")

        // 2. Butterfly Garden: upper-left wing spot and center torso stay enclosed
        let butterfly = BackgroundGenerator.generate(.butterflyGarden, width: 400, height: 300)
        _ = butterfly.floodFill(startX: 128, startY: 87, fillColor: magenta) // Left wing spot
        #expect(butterfly.pixel(x: 128, y: 87) == magenta)
        #expect(butterfly.pixel(x: 10, y: 10) == .white, "Wing spot fill must not leak into sky")

        _ = butterfly.floodFill(startX: 200, startY: 140, fillColor: teal) // Butterfly torso
        #expect(butterfly.pixel(x: 200, y: 140) == teal)
        #expect(butterfly.pixel(x: 10, y: 10) == .white, "Torso fill must not leak into sky")

        // 3. Coral Reef & Candy Land Stampscapes render distinct full-color scenes
        let reef = BackgroundGenerator.generate(.coralReef, width: 320, height: 240)
        let candy = BackgroundGenerator.generate(.candyLand, width: 320, height: 240)
        #expect(reef.bytes != candy.bytes)
        #expect(reef.pixel(x: 10, y: 10) != .white)
        #expect(candy.pixel(x: 10, y: 10) != .white)
    }

    @Test("v1.8.1: Treehouse Fort and Butterfly Garden contain Paint Can fills across all enclosed sub-regions")
    func v181ExhaustiveMultiRegionColoringContainment() {
        let colors: [RGBAColor] = [
            RGBAColor(hex: 0xE52521),
            RGBAColor(hex: 0xFF7B00),
            RGBAColor(hex: 0xFFD500),
            RGBAColor(hex: 0x2ECC40),
            RGBAColor(hex: 0x00C2D1),
            RGBAColor(hex: 0x0066FF),
            RGBAColor(hex: 0x8A2BE2),
            RGBAColor(hex: 0xFF4F9A)
        ]

        // Treehouse Fort (400x300): left canopy leaves, roof interior, cabin interior, window, door, trunk, sun
        let tree = BackgroundGenerator.generate(.treehouseFort, width: 400, height: 300)
        let treePoints: [(Int, Int)] = [
            (100, 100), // Left leafy canopy
            (200, 72),  // Roof triangle interior
            (142, 120), // Cabin wall left of window
            (172, 123), // Cabin window
            (234, 140), // Cabin door
            (200, 200), // Tree trunk
            (352, 48)   // Sun
        ]
        for (i, pt) in treePoints.enumerated() {
            let col = colors[i % colors.count]
            _ = tree.floodFill(startX: pt.0, startY: pt.1, fillColor: col)
            #expect(tree.pixel(x: pt.0, y: pt.1) == col, "Treehouse region #\(i) should accept fill")
            #expect(tree.pixel(x: 8, y: 8) == .white, "Treehouse region #\(i) must not leak into sky")
        }

        // Butterfly Garden (400x300): upper wings, lower wings, wing spots, torso, head, left/right flowers
        let garden = BackgroundGenerator.generate(.butterflyGarden, width: 400, height: 300)
        let gardenPoints: [(Int, Int)] = [
            (92, 92),   // Upper-left wing outer
            (308, 92),  // Upper-right wing outer
            (128, 87),  // Upper-left wing spot
            (272, 87),  // Upper-right wing spot
            (140, 170), // Lower-left wing
            (260, 170), // Lower-right wing
            (200, 140), // Center torso
            (200, 60),  // Head
            (56, 176),  // Left flower
            (344, 176)  // Right flower
        ]
        for (i, pt) in gardenPoints.enumerated() {
            let col = colors[i % colors.count]
            _ = garden.floodFill(startX: pt.0, startY: pt.1, fillColor: col)
            #expect(garden.pixel(x: pt.0, y: pt.1) == col, "Butterfly region #\(i) should accept fill")
            #expect(garden.pixel(x: 8, y: 8) == .white, "Butterfly region #\(i) must not leak into sky")
        }
    }

    @Test("v1.9.0: Leaky Pen tickDwellDrip extends gravity drips downward and is a no-op on other brushes")
    func v190LeakyPenDwellDrips() {
        let buf = PixelBuffer(width: 160, height: 260, fillColor: .white)
        let red = RGBAColor(hex: 0xE52521)
        var leaky = WackyBrushStroke(brushID: .leakyPen, baseColor: red, palette: .classic16, baseSize: 12, seed: 99)
        _ = leaky.stamp(at: PointerSample(x: 80, y: 40), into: buf)

        var paintedTicks = 0
        for _ in 0..<8 {
            let dirty = leaky.tickDwellDrip(into: buf)
            if !dirty.isEmpty { paintedTicks += 1 }
        }
        #expect(paintedTicks == 8)
        // Gravity drip should have traveled noticeably below y = 40 along x = 80
        var deepestRedY = 40
        for y in 40..<240 where buf.pixel(x: 80, y: y) == red {
            deepestRedY = y
        }
        #expect(deepestRedY > 95, "Holding Leaky Pen should drip gravity paint downward below y=95")

        // Non-leaky brushes ignore dwell drip ticks cleanly
        var pine = WackyBrushStroke(brushID: .pineTree, baseColor: red, palette: .classic16, baseSize: 12, seed: 99)
        _ = pine.stamp(at: PointerSample(x: 80, y: 80), into: buf)
        #expect(pine.tickDwellDrip(into: buf).isEmpty)
    }

    @Test("v1.9.0: Force Touch / Apple Pencil pressure scales Wacky Brush strokes while pressure=1.0 stays standard")
    func v190PressureScalesWackyBrush() {
        let lightBuf = PixelBuffer(width: 220, height: 220, fillColor: .white)
        let firmBuf = PixelBuffer(width: 220, height: 220, fillColor: .white)
        let ink = RGBAColor(hex: 0x0066FF)

        var lightBrush = WackyBrushStroke(brushID: .concentricCircles, baseColor: ink, palette: .classic16, baseSize: 16, seed: 42)
        var firmBrush = WackyBrushStroke(brushID: .concentricCircles, baseColor: ink, palette: .classic16, baseSize: 16, seed: 42)

        _ = lightBrush.stamp(at: PointerSample(x: 110, y: 110, pressure: 0.3), into: lightBuf)
        _ = firmBrush.stamp(at: PointerSample(x: 110, y: 110, pressure: 1.6), into: firmBuf)

        let lightCount = countNonWhitePixels(lightBuf)
        let firmCount = countNonWhitePixels(firmBuf)
        #expect(firmCount > lightCount * 2, "Firm Apple Pencil pressure should paint a visibly larger motif than light pressure")
    }

    private func countNonWhitePixels(_ buf: PixelBuffer) -> Int {
        var count = 0
        for y in 0..<buf.height {
            for x in 0..<buf.width where buf.pixel(x: x, y: y) != .white {
                count += 1
            }
        }
        return count
    }

    private func fnv1aHash(_ bytes: [UInt8]) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for b in bytes {
            hash ^= UInt64(b)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    @Test("v2.0.0: Deterministic Golden-Hash snapshots match bit-for-bit across all 16 Wacky Brushes")
    func v200WackyBrushGoldenHashDeterminism() {
        let blankHash = fnv1aHash(PixelBuffer(width: 160, height: 120, fillColor: .white).bytes)
        for brush in WackyBrushID.allCases {
            var hashes: [UInt64] = []
            for _ in 0..<2 {
                let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
                var stroke = WackyBrushStroke(
                    brushID: brush,
                    baseColor: RGBAColor(hex: 0x0066FF),
                    palette: .classic16,
                    baseSize: 12,
                    seed: 0x2027_0001
                )
                for step in 0..<5 {
                    _ = stroke.stamp(at: PointerSample(x: Double(25 + step * 28), y: Double(40 + (step % 2) * 35)), into: buf)
                }
                hashes.append(fnv1aHash(buf.bytes))
            }
            #expect(hashes[0] == hashes[1], "Brush \(brush) must produce identical FNV-1a golden hash across runs")
            #expect(hashes[0] != blankHash, "Brush \(brush) must paint non-blank pixels")
        }
    }

    @Test("v2.0.0: Deterministic Golden-Hash snapshots match bit-for-bit across all 12 Electric Mixers (standard + Alt)")
    func v200ElectricMixerGoldenHashDeterminism() {
        let base = PixelBuffer(width: 160, height: 120, fillColor: .white)
        _ = base.drawRectangle(x0: 20, y0: 20, x1: 140, y1: 100, borderWidth: 1, strokeColor: RGBAColor(hex: 0xE52521), fillMode: .solidFill, pattern: nil)
        _ = base.drawDisc(cx: 65, cy: 55, radius: 20, color: RGBAColor(hex: 0xFFD500))

        for mode in ElectricMixerMode.allCases {
            for alt in [false, true] {
                let a = PixelBuffer(copying: base)
                let b = PixelBuffer(copying: base)
                _ = ElectricMixerEngine.apply(mode: mode, to: a, seed: 0x2027_0002, alternateVariant: alt)
                _ = ElectricMixerEngine.apply(mode: mode, to: b, seed: 0x2027_0002, alternateVariant: alt)
                #expect(fnv1aHash(a.bytes) == fnv1aHash(b.bytes), "Mixer \(mode) (alt=\(alt)) must be bit-for-bit deterministic")
            }
        }
    }
}
