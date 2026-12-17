import Foundation
@testable import KidsArtCore
import Testing

@Suite("KidsArtCore Tests")
struct KidsArtCoreTests {
    @Test("All 14 classic left-dock tools exist")
    func classicToolCount() {
        #expect(ToolID.allCases.count == 14)
        #expect(ToolID.wackyPencil.isAvailableInMilestone0)
        #expect(ToolID.wackyBrush.isAvailableInMilestone0)
        #expect(ToolID.electricMixer.isAvailableInMilestone0)
        #expect(ToolID.movingVan.isAvailableInMilestone0)
        #expect(ToolID.rubberStamp.isAvailableInMilestone0)
        #expect(ToolID.paintCan.isAvailableInMilestone0)
        #expect(ToolID.eraser.isAvailableInMilestone0)
        #expect(!ToolID.talkingText.isAvailableInMilestone0)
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
