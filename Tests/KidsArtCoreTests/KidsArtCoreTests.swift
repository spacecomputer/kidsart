import Foundation
@testable import KidsArtCore
import Testing

@Suite("KidsArtCore Tests")
struct KidsArtCoreTests {
    @Test("All 14 classic left-dock tools exist and are implemented in Milestone 2")
    func classicToolCount() {
        #expect(ToolID.allCases.count == 14)
        for tool in ToolID.allCases {
            #expect(tool.isImplemented, "Tool \(tool) should be implemented in Milestone 2")
        }
    }

    @MainActor
    @Test("PatternLibrary saves and reloads custom 16x16 patterns from disk")
    func patternLibrarySaveCustom() throws {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtPatterns-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempFile) }

        let lib = PatternLibrary(storageURL: tempFile)
        let initialCount = lib.patterns.count
        let custom = Pattern16x16(
            id: "test-custom-pat",
            name: "Diagonal Dots",
            rows: (0..<16).map { UInt16(1 << (15 - $0)) }
        )
        lib.saveCustomPattern(custom)
        #expect(lib.patterns.count == initialCount + 1)
        #expect(lib.patterns.last == custom)

        // Reload in a fresh PatternLibrary instance
        let reloaded = PatternLibrary(storageURL: tempFile)
        #expect(reloaded.patterns.contains(custom))
    }

    @Test("Palettes contain 16 colors each across all 5 themes including Monochrome")
    func palettesHave16Colors() {
        #expect(ColorPalette.allPalettes.count == 5)
        for palette in ColorPalette.allPalettes {
            #expect(palette.colors.count == 16)
        }
    }

    @Test("Rainbow hue mapping produces saturated primary colors")
    func rainbowHueColors() {
        let red = RGBAColor.fromHue(0.0)
        let green = RGBAColor.fromHue(1.0 / 3.0)
        let blue = RGBAColor.fromHue(2.0 / 3.0)
        #expect(red.r == 255 && red.g == 0 && red.b == 0)
        #expect(green.r == 0 && green.g == 255 && green.b == 0)
        #expect(blue.r == 0 && blue.g == 0 && blue.b == 255)
    }

    @Test("16x16 patterns wrap negative and large coordinates cleanly")
    func patternTilingWrap() {
        let checker = Pattern16x16.builtInPatterns[0]
        #expect(checker.isForegroundPixel(x: 0, y: 0) == checker.isForegroundPixel(x: 16, y: 16))
        #expect(checker.isForegroundPixel(x: 1, y: 1) == checker.isForegroundPixel(x: -15, y: -15))
    }

    @Test("Idea Machine avoids immediate repeat")
    func ideaPromptNoRepeat() {
        let first = IdeaPrompts.all[0]
        for _ in 0..<20 {
            let next = IdeaPrompts.randomPrompt(excluding: first)
            #expect(next != first)
        }
    }

    @Test("v1.2.1: RGBAColor lerp clamps bounds and gradientPartner produces distinct colors across palette")
    func colorLerpAndGradientPartner() {
        let red = RGBAColor(r: 200, g: 0, b: 0, a: 255)
        let blue = RGBAColor(r: 0, g: 0, b: 200, a: 255)

        #expect(red.lerp(to: blue, t: -0.5) == red)
        #expect(red.lerp(to: blue, t: 0.0) == red)
        #expect(red.lerp(to: blue, t: 1.0) == blue)
        #expect(red.lerp(to: blue, t: 1.5) == blue)

        let mid = red.lerp(to: blue, t: 0.5)
        #expect(mid.r == 100 && mid.g == 0 && mid.b == 100)

        // Every color in Classic 16 (including black, white, gray) gets a visibly distinct partner
        for color in ColorPalette.classic16.colors {
            let partner = color.gradientPartner()
            #expect(partner.colorDistanceSquared(to: color) > 2500, "Gradient partner for \(color) should be clearly distinct")
        }
    }

    @Test("v1.2.1: PixelBuffer findContiguousRegion handles out-of-bounds, 1x1 pixels, and tolerance")
    func contiguousRegionEdgeCases() {
        let buf = PixelBuffer(width: 40, height: 40, fillColor: .white)
        #expect(buf.findContiguousRegion(startX: -1, startY: 10) == nil)
        #expect(buf.findContiguousRegion(startX: 40, startY: 10) == nil)
        #expect(buf.findContiguousRegion(startX: 10, startY: 40) == nil)

        // Isolated 1x1 red pixel
        let red = RGBAColor(r: 220, g: 20, b: 20, a: 255)
        buf.setPixel(x: 15, y: 15, color: red)
        let single = buf.findContiguousRegion(startX: 15, startY: 15, tolerance: 8)
        #expect(single != nil)
        #expect(single?.bounds == DirtyRect(minX: 15, minY: 15, maxX: 16, maxY: 16))
        #expect(single?.mask == [true])

        // Adjacent near-red pixel matches when tolerance is >= 10
        buf.setPixel(x: 16, y: 15, color: RGBAColor(r: 215, g: 25, b: 20, a: 255))
        let pair = buf.findContiguousRegion(startX: 15, startY: 15, tolerance: 12)
        #expect(pair?.bounds == DirtyRect(minX: 15, minY: 15, maxX: 17, maxY: 16))
        #expect(pair?.mask == [true, true])
    }

    @Test("v1.3.0: PixelBuffer pdfData writes valid PDF sheet and rotate90 / scaledToFit transform pixels cleanly")
    func v130PDFRotateAndScale() {
        let buf = PixelBuffer(width: 100, height: 100, fillColor: .white)
        let red = RGBAColor(hex: 0xE52521)
        _ = buf.drawRectangle(
            x0: 10, y0: 10, x1: 30, y1: 30,
            borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil
        )

        // 1. Valid 1-page printable PDF header
        let pdf = buf.pdfData()
        #expect(pdf != nil)
        if let pdf {
            let header = String(decoding: pdf.prefix(5), as: UTF8.self)
            #expect(header == "%PDF-")
            #expect(pdf.count > 500)
        }

        // 2. Rotate 90° CW moves top-left red block (20,20) to top-right (~79,20)
        buf.rotate90(clockwise: true)
        #expect(buf.pixel(x: 79, y: 20) == red)
        #expect(buf.pixel(x: 20, y: 20) == .white)

        // 3. Rotate 90° CCW brings it back to top-left (20,20)
        buf.rotate90(clockwise: false)
        #expect(buf.pixel(x: 20, y: 20) == red)

        // 4. scaledToFit shrinks oversized buffers while preserving aspect ratio
        let big = PixelBuffer(width: 400, height: 200, fillColor: red)
        let small = big.scaledToFit(maxWidth: 100, maxHeight: 100)
        #expect(small.width == 100 && small.height == 50)
        #expect(small.pixel(x: 50, y: 25) == red)
    }

    @Test("v1.4.0: PCM16WavCodec round-trips PCM16, resamples 48kHz to 44.1kHz, and rejects corrupt data")
    func v140WavCodecRoundTrip() {
        let original: [Int16] = (0..<4410).map { i in
            let s = sin(2.0 * Double.pi * 440.0 * Double(i) / 44_100.0) * 0.5
            return Int16((s * Double(Int16.max)).rounded())
        }
        let wav = PCM16WavCodec.encode(samples: original, sampleRate: 44_100)
        #expect(String(decoding: wav.prefix(4), as: UTF8.self) == "RIFF")

        let decoded = PCM16WavCodec.decode(wav)
        #expect(decoded != nil)
        #expect(decoded?.sampleRate == 44_100)
        #expect(decoded?.samples == original)
        #expect(abs(PCM16WavCodec.durationSeconds(of: wav) - 0.1) < 0.005)

        // 48kHz float input resamples cleanly to ~44.1kHz mono WAV
        let floats48k: [Float] = (0..<4800).map { Float(sin(2.0 * Double.pi * 330.0 * Double($0) / 48_000.0) * 0.4) }
        let resampledWAV = PCM16WavCodec.encode(floatSamples: floats48k, inputSampleRate: 48_000, targetSampleRate: 44_100)
        let decoded44k = PCM16WavCodec.decode(resampledWAV)
        #expect(decoded44k?.sampleRate == 44_100)
        #expect(abs((decoded44k?.samples.count ?? 0) - 4410) <= 5)

        // Corrupt / truncated buffers return nil safely
        #expect(PCM16WavCodec.decode(Data("not-a-wav".utf8)) == nil)
        #expect(PCM16WavCodec.durationSeconds(of: Data()) == 0)
    }
}
