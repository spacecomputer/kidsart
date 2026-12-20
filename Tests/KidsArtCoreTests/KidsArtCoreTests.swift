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

    @Test("Palettes contain 16 colors each across all 6 themes including Retro 1991 and Monochrome")
    func palettesHave16Colors() {
        #expect(ColorPalette.allPalettes.count == 6)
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

    @Test("v1.5.1: PixelBuffer.fromPNGData preserves transparent alpha when requested and composites white by default")
    func v151TransparentPNGDecode() {
        let src = PixelBuffer(width: 40, height: 40, fillColor: .clear)
        let red = RGBAColor(hex: 0xE52521)
        _ = src.drawDisc(cx: 20, cy: 20, radius: 10, color: red)
        guard let png = src.pngData() else {
            Issue.record("Failed encoding PNG")
            return
        }

        let opaque = PixelBuffer.fromPNGData(png, preserveTransparency: false)
        #expect(opaque?.pixel(x: 2, y: 2) == .white)
        #expect(opaque?.pixel(x: 20, y: 20) == red)

        let transparent = PixelBuffer.fromPNGData(png, preserveTransparency: true)
        #expect(transparent?.pixel(x: 2, y: 2).a == 0, "Transparent corners must stay alpha=0 when preserveTransparency=true")
        #expect(transparent?.pixel(x: 20, y: 20) == red)
    }

    @Test("v1.5.1: PixelBuffer.rotate90 works safely on non-square 16:9 widescreen dimensions")
    func v151Rotate90NonSquareWidescreen() {
        let buf = PixelBuffer(width: 192, height: 108, fillColor: .white)
        let green = RGBAColor(hex: 0x2ECC40)
        _ = buf.drawRectangle(x0: 8, y0: 8, x1: 30, y1: 30, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)

        buf.rotate90(clockwise: true)
        #expect(buf.width == 192 && buf.height == 108)
        var greenPixels = 0
        for y in 0..<buf.height {
            for x in 0..<buf.width where buf.pixel(x: x, y: y) == green {
                greenPixels += 1
            }
        }
        #expect(greenPixels > 100, "Rotated widescreen canvas should preserve centered artwork")

        buf.rotate90(clockwise: false)
        #expect(buf.width == 192 && buf.height == 108)
    }

    @Test("v1.5.1: PCM16WavCodec.decode handles Data slices, data-before-fmt chunks, and rejects WAVs missing fmt")
    func v151WavCodecSliceAndChunkSafety() {
        let samples: [Int16] = [0, 4000, -4000, 8000, -8000, 0]
        let wav = PCM16WavCodec.encode(samples: samples, sampleRate: 44_100)

        // 1. Slice with startIndex > 0 decodes cleanly without crashing
        var prefixed = Data([0xAA, 0xBB, 0xCC, 0xDD])
        prefixed.append(wav)
        let slice = prefixed[4...]
        let decodedSlice = PCM16WavCodec.decode(slice)
        #expect(decodedSlice?.samples == samples)
        #expect(decodedSlice?.sampleRate == 44_100)

        // 2. Malformed RIFF/WAVE containing only a "data" chunk and NO "fmt " chunk is rejected
        var noFmt = Data()
        noFmt.append(contentsOf: "RIFF".utf8)
        noFmt.append(contentsOf: [40, 0, 0, 0])
        noFmt.append(contentsOf: "WAVE".utf8)
        noFmt.append(contentsOf: "data".utf8)
        noFmt.append(contentsOf: [24, 0, 0, 0])
        noFmt.append(Data(repeating: 0x11, count: 24))
        #expect(PCM16WavCodec.decode(noFmt) == nil)
    }

    @Test("v1.6.1: PixelBuffer.fromImageData decodes both transparent PNG and JPEG data cleanly")
    func v161FromImageDataPNGAndJPEG() {
        let src = PixelBuffer(width: 60, height: 40, fillColor: .clear)
        let blue = RGBAColor(hex: 0x0066FF)
        _ = src.drawRectangle(x0: 15, y0: 10, x1: 45, y1: 30, borderWidth: 1, strokeColor: blue, fillMode: .solidFill, pattern: nil)

        guard let png = src.pngData(), let jpg = src.jpegData(compressionQuality: 0.95) else {
            Issue.record("Failed encoding PNG/JPEG test fixtures")
            return
        }

        let decodedPNG = PixelBuffer.fromImageData(png, preserveTransparency: true)
        #expect(decodedPNG?.width == 60 && decodedPNG?.height == 40)
        #expect(decodedPNG?.pixel(x: 2, y: 2).a == 0)
        #expect(decodedPNG?.pixel(x: 30, y: 20) == blue)

        let decodedJPG = PixelBuffer.fromImageData(jpg, preserveTransparency: true)
        #expect(decodedJPG?.width == 60 && decodedJPG?.height == 40)
        let center = decodedJPG?.pixel(x: 30, y: 20) ?? .white
        #expect(center.b > 180 && center.r < 60, "JPEG center should decode close to cobalt blue")
    }

    @MainActor
    @Test("v1.7.0: PatternLibrary deletes custom patterns safely while protecting built-ins and IdeaPrompts expanded")
    func v170PatternDeleteAndIdeaPrompts() {
        let storage = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtPatternDelete-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: storage) }

        let library = PatternLibrary(storageURL: storage)
        guard let builtInID = Pattern16x16.builtInPatterns.first?.id else {
            Issue.record("Expected built-in patterns")
            return
        }
        #expect(library.isBuiltIn(id: builtInID))
        #expect(library.deleteCustomPattern(id: builtInID) == false)

        let custom = Pattern16x16(id: "custom-zigzag-test", name: "ZigZag", rows: [UInt16](repeating: 0xAAAA, count: 16))
        library.saveCustomPattern(custom)
        #expect(library.patterns.contains(where: { $0.id == custom.id }))
        #expect(library.deleteCustomPattern(id: custom.id) == true)
        #expect(!library.patterns.contains(where: { $0.id == custom.id }))

        let reloaded = PatternLibrary(storageURL: storage)
        #expect(!reloaded.patterns.contains(where: { $0.id == custom.id }))
        #expect(IdeaPrompts.all.count >= 16)
    }

    @Test("v1.10.0: ClassroomLanguage provides localized Undo Guy lines and Idea Machine prompts for all 4 locales")
    func v1100MultilingualClassroomPack() {
        #expect(ClassroomLanguage.allCases.count == 4)
        for lang in ClassroomLanguage.allCases {
            #expect(!lang.undoGuyLines.isEmpty)
            let prompts = IdeaPrompts.prompts(for: lang)
            #expect(prompts.count >= 6)
            let first = IdeaPrompts.randomPrompt(for: lang)
            let second = IdeaPrompts.randomPrompt(for: lang, excluding: first)
            #expect(prompts.contains(first))
            #expect(prompts.contains(second))
            #expect(first != second)
        }
    }

    @Test("v1.10.0: PixelBuffer.scaledToFill center-crops cleanly across portrait and widescreen ratios")
    func v1100ScaledToFillAspectCrop() {
        // Portrait 100x200 with a bright red square strictly in the center (y = 75..125)
        let portrait = PixelBuffer(width: 100, height: 200, fillColor: .black)
        let red = RGBAColor(hex: 0xE52521)
        _ = portrait.drawRectangle(x0: 25, y0: 75, x1: 75, y1: 125, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)

        let landscape = portrait.scaledToFill(width: 160, height: 120)
        #expect(landscape.width == 160 && landscape.height == 120)
        // Center stays bright red after center-crop scaling
        let center = landscape.pixel(x: 80, y: 60)
        #expect(center.r > 200 && center.g < 60 && center.b < 60)
    }

    @Test("v1.10.0: PixelBuffer.toColoringPageLineArt extracts Paint-Can-enclosed black outlines on white paper")
    func v1100PhotoToColoringPageSobelFilter() {
        let photo = PixelBuffer(width: 200, height: 160, fillColor: RGBAColor(hex: 0x74C0FC))
        _ = photo.drawRectangle(
            x0: 50, y0: 40, x1: 150, y1: 120,
            borderWidth: 1, strokeColor: RGBAColor(hex: 0x1D2B53), fillMode: .solidFill, pattern: nil
        )

        let lineArt = photo.toColoringPageLineArt()
        // Interior and exterior should be crisp pure white, separated by pure black edges
        #expect(lineArt.pixel(x: 100, y: 80) == .white)
        #expect(lineArt.pixel(x: 10, y: 10) == .white)

        // Paint Can flood-fill inside the extracted box stays enclosed without leaking into the exterior!
        let fillYellow = RGBAColor(hex: 0xFFD500)
        _ = lineArt.floodFill(startX: 100, startY: 80, fillColor: fillYellow)
        #expect(lineArt.pixel(x: 100, y: 80) == fillYellow)
        #expect(lineArt.pixel(x: 10, y: 10) == .white, "Sobel coloring page border must enclose Paint Can fills")
    }

    @Test("v2.0.0 Pre-Launch: All 14 classic Left Dock ToolIDs expose complete labels, symbols, and spoken help text")
    func v200PreLaunchToolRosterCompleteness() {
        #expect(ToolID.allCases.count == 14)
        let uniqueIDs = Set(ToolID.allCases.map(\.id))
        #expect(uniqueIDs.count == 14)
        for tool in ToolID.allCases {
            #expect(!tool.displayName.isEmpty)
            #expect(!tool.systemSymbolName.isEmpty)
            #expect(!tool.spokenHelpText.isEmpty)
        }
    }

    @Test("Retro 1991 Mode: WorkspaceSkin, RetroBackdropStyle, and Retro 1991 palette are complete")
    func retro1991SkinAndPaletteTypes() {
        #expect(WorkspaceSkin.allCases == [.modern, .retro1991])
        #expect(!WorkspaceSkin.modern.isRetro)
        #expect(WorkspaceSkin.retro1991.isRetro)
        #expect(RetroBackdropStyle.allCases.count == 4)
        for style in RetroBackdropStyle.allCases {
            #expect(!style.displayName.isEmpty)
        }
        #expect(ColorPalette.retro1991.colors.count == 16)
        #expect(ColorPalette.allPalettes.contains(.retro1991))
    }
}
