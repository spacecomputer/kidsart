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

    @MainActor
    @Test("v1.5.0: Horizontal stamp flip mirrors pixels and all 7 bonus stamps load cleanly")
    func v150StampFlipAndBonusPack() {
        let library = StampLibrary(storageURL: nil)
        let bonusIDs = ["penguin", "comet", "volcano", "sailboat", "icecream", "cactus", "dragon"]
        for id in bonusIDs {
            #expect(library.stamp(withID: id) != nil, "Bonus stamp \(id) should exist")
        }

        // Verify flippedHorizontally mirrors an asymmetric stamp (Green Dragon flame faces right vs left)
        guard let dragon = library.stamp(withID: "dragon") else { return }
        let normalBuf = PixelBuffer(width: 120, height: 120, fillColor: .white)
        let flippedBuf = PixelBuffer(width: 120, height: 120, fillColor: .white)

        _ = dragon.stamp(centeredAt: 60, cy: 60, sizeTier: .normal, flippedHorizontally: false, into: normalBuf)
        _ = dragon.stamp(centeredAt: 60, cy: 60, sizeTier: .normal, flippedHorizontally: true, into: flippedBuf)

        #expect(normalBuf.bytes != flippedBuf.bytes)
        // Normal dragon flame is on the right half (x > 75); flipped dragon flame is on the left half (x < 45)
        let flameOrange = RGBAColor(hex: 0xFF5500)
        var normalRightFlame = false
        var flippedLeftFlame = false
        for y in 40...65 {
            for x in 76...92 where normalBuf.pixel(x: x, y: y) == flameOrange { normalRightFlame = true }
            for x in 28...44 where flippedBuf.pixel(x: x, y: y) == flameOrange { flippedLeftFlame = true }
        }
        #expect(normalRightFlame)
        #expect(flippedLeftFlame)
    }

    @MainActor
    @Test("v1.7.0: Stamp transform helpers, Moving Van conversion, custom deletion, and 7 bonus stamps")
    func v170StampTransformsDeleteAndBonusPack() {
        let storage = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtStampDelete-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: storage) }

        let library = StampLibrary(storageURL: storage)
        for id in ["owl", "moon", "triceratops", "schoolbus", "cupcake", "treasure", "yeti"] {
            #expect(library.stamp(withID: id) != nil, "v1.7.0 bonus stamp \(id) should exist")
        }

        // Built-in stamps cannot be deleted
        #expect(library.deleteCustomStamp(id: "owl") == false)
        #expect(library.stamp(withID: "owl") != nil)

        // Convert a PixelBuffer (Moving Van selection) into a 32x32 custom stamp, transform it, save, and delete
        let cutout = PixelBuffer(width: 64, height: 64, fillColor: .white)
        let red = RGBAColor(hex: 0xE52521)
        let blue = RGBAColor(hex: 0x0066FF)
        _ = cutout.drawRectangle(x0: 4, y0: 4, x1: 24, y1: 24, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
        _ = cutout.drawRectangle(x0: 25, y0: 4, x1: 44, y1: 24, borderWidth: 1, strokeColor: blue, fillMode: .solidFill, pattern: nil)

        let converted = StampItem.fromPixelBuffer(cutout, name: "Two-Tone Box")
        // Auto-cropped: red is on left half, blue on right half, and 1px outer border is transparent!
        #expect(converted.pixel(x: 6, y: 16) == red)
        #expect(converted.pixel(x: 25, y: 16) == blue)
        #expect(converted.pixel(x: 0, y: 0).a == 0, "1px outer border remains transparent")

        let flipped = converted.flippedHorizontally()
        #expect(flipped.pixel(x: 31 - 6, y: 16) == red)
        #expect(flipped.pixel(x: 31 - 25, y: 16) == blue)

        let rotated = converted.rotated90CW()
        #expect(rotated.pixel(x: 31 - 16, y: 6) == red)

        library.saveCustomStamp(converted)
        #expect(library.stamp(withID: converted.id) != nil)
        #expect(library.deleteCustomStamp(id: converted.id) == true)
        #expect(library.stamp(withID: converted.id) == nil)

        // Reloading from disk confirms deletion persisted
        let reloaded = StampLibrary(storageURL: storage)
        #expect(reloaded.stamp(withID: converted.id) == nil)
    }

    @Test("v1.7.1: StampItem.fromPixelBuffer auto-crops loose white margins and handles blank buffers safely")
    func v171StampFromPixelBufferAutoCropAndBlankGuard() {
        // Tiny green square tucked inside a huge 120x120 white canvas should expand to fill the 32x32 stamp!
        let loose = PixelBuffer(width: 120, height: 120, fillColor: .white)
        let green = RGBAColor(hex: 0x2ECC40)
        _ = loose.drawRectangle(x0: 80, y0: 85, x1: 95, y1: 100, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)

        let cropped = StampItem.fromPixelBuffer(loose, name: "Green Gem")
        #expect(cropped.pixel(x: 16, y: 16) == green, "Auto-cropped shape should be centered at (16, 16)")
        #expect(cropped.pixel(x: 5, y: 5) == green, "Auto-cropped shape should fill the interior of the 32x32 grid")
        #expect(cropped.pixel(x: 0, y: 0).a == 0, "1px outer breathing margin stays transparent")

        // All-blank white buffer returns a clean transparent stamp without crashing
        let blank = PixelBuffer(width: 64, height: 64, fillColor: .white)
        let emptyStamp = StampItem.fromPixelBuffer(blank, name: "Blank")
        #expect(emptyStamp.pixels.allSatisfy { $0 == 0 })
    }
}
