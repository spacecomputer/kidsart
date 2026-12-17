import Foundation
import KidsArtCore
@testable import StampKit
import Testing

@Suite("StampKit Tests")
struct StampKitTests {
    @MainActor
    @Test("Built-in library populates all 7 thematic categories with valid 32x32 stamps")
    func builtInLibraryCategories() {
        let library = StampLibrary(storageURL: nil)
        let thematicCategories = StampCategory.allCases.filter { $0 != .myStamps }
        #expect(thematicCategories.count == 7)

        for cat in thematicCategories {
            let items = library.stamps(in: cat)
            #expect(!items.isEmpty, "Category \(cat) should have built-in stamps")
            for item in items {
                #expect(item.pixels.count == 32 * 32 * 4)
                let opaqueCount = stride(from: 3, to: item.pixels.count, by: 4).filter { item.pixels[$0] > 0 }.count
                #expect(opaqueCount > 20, "Stamp \(item.name) should have visible pixels")
            }
        }
    }

    @Test("4-tier modifier resolution scales stamps via Option, Shift, and Option+Shift")
    func modifierSizeScaling() {
        #expect(StampSizeTier.resolved(base: .normal, modifiers: ModifierState()) == .normal)
        #expect(StampSizeTier.resolved(base: .normal, modifiers: ModifierState(option: true)) == .medium)
        #expect(StampSizeTier.resolved(base: .normal, modifiers: ModifierState(shift: true)) == .large)
        #expect(StampSizeTier.resolved(base: .normal, modifiers: ModifierState(shift: true, option: true)) == .giant)
    }

    @MainActor
    @Test("Custom Stamp Editor stamp persists to disk, reloads into My Stamps, and stamps onto PixelBuffer")
    func customStampSaveAndRender() {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtStamps-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempFile) }

        let library = StampLibrary(storageURL: tempFile)
        var custom = StampItem.makeBlank(name: "Pixel Heart")
        for y in 10...20 {
            for x in 10...20 {
                custom.setPixel(x: x, y: y, color: RGBAColor(hex: 0xE52521))
            }
        }
        library.saveCustomStamp(custom)
        #expect(library.stamps(in: .myStamps).contains(where: { $0.id == custom.id }))

        // Reload in a brand new StampLibrary to verify disk persistence
        let reloaded = StampLibrary(storageURL: tempFile)
        #expect(reloaded.stamps(in: .myStamps).contains(where: { $0.id == custom.id && $0.name == "Pixel Heart" }))

        let canvas = PixelBuffer(width: 200, height: 200, fillColor: .white)
        let dirty = custom.stamp(centeredAt: 100, cy: 100, sizeTier: .medium, into: canvas)
        #expect(!dirty.isEmpty)
        #expect(canvas.pixel(x: 100, y: 100) == RGBAColor(hex: 0xE52521))
    }

    @MainActor
    @Test("Audit regression: Crescent Moon stamp has a genuine transparent cutout")
    func crescentMoonTransparentCutout() {
        let library = StampLibrary(storageURL: nil)
        let moon = library.stamp(withID: "moon")
        #expect(moon != nil)
        if let moon {
            // Left crescent body is opaque yellow
            #expect(moon.pixel(x: 8, y: 16).a == 255)
            // Right cutout cavity is genuinely transparent
            #expect(moon.pixel(x: 21, y: 13).a == 0)
        }
    }
}
