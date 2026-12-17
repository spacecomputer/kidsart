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

    @Test("Palettes contain 16 colors each")
    func palettesHave16Colors() {
        #expect(ColorPalette.allPalettes.count == 4)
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
}
