@testable import CanvasEngine
import CoreGraphics
import Foundation
import KidsArtCore
import Metal
import ProceduralBrushes
import StampKit
import Testing

@Suite("CanvasEngine Tests")
struct CanvasEngineTests {
    @Test("Scanline flood fill stays inside enclosed rectangle")
    func floodFillInsideRectangle() {
        let buf = PixelBuffer(width: 120, height: 120, fillColor: .white)
        let border = RGBAColor(hex: 0x000000)
        let fill = RGBAColor(hex: 0xE52521)

        _ = buf.drawRectangle(
            x0: 20,
            y0: 20,
            x1: 80,
            y1: 80,
            borderWidth: 4,
            strokeColor: border,
            fillMode: .outline,
            pattern: nil
        )
        _ = buf.floodFill(startX: 50, startY: 50, fillColor: fill)

        #expect(buf.pixel(x: 50, y: 50) == fill)
        #expect(buf.pixel(x: 24, y: 24) == fill)
        #expect(buf.pixel(x: 5, y: 5) == .white)
        #expect(buf.pixel(x: 110, y: 110) == .white)
    }

    @Test("Pattern flood fill tiles 16x16 mask accurately")
    func patternFloodFill() {
        let buf = PixelBuffer(width: 64, height: 64, fillColor: .white)
        let checker = Pattern16x16.builtInPatterns[0]
        let blue = RGBAColor(hex: 0x0066FF)
        _ = buf.floodFill(startX: 10, startY: 10, fillColor: blue, pattern: checker)

        #expect(buf.pixel(x: 0, y: 0) == blue)
        #expect(buf.pixel(x: 4, y: 0) == .white)
        #expect(buf.pixel(x: 4, y: 4) == blue)
    }

    @Test("64x64 LZ4 tile-diff undo/redo restores exact pixels across 30 steps")
    func undoRedoRoundTrip() {
        let buf = PixelBuffer(width: 300, height: 240, fillColor: .white)
        let undo = TileDeltaUndoStack(tileSize: 64, maxSteps: 40)
        var snapshots: [[UInt8]] = [buf.bytes]

        for step in 0..<30 {
            let before = PixelBuffer(copying: buf)
            let color = ColorPalette.classic16.colors[(step + 2) % 16]
            let x = (step * 17) % 240 + 20
            let y = (step * 13) % 180 + 20
            let dirty = buf.drawRectangle(
                x0: x,
                y0: y,
                x1: x + 35,
                y1: y + 25,
                borderWidth: 3,
                strokeColor: color,
                fillMode: step % 2 == 0 ? .solidFill : .outline,
                pattern: nil
            )
            undo.recordChange(label: "Step \(step)", dirtyRect: dirty, before: before, after: buf)
            snapshots.append(buf.bytes)
        }

        #expect(undo.undoCount == 30)

        for idx in stride(from: 29, through: 0, by: -1) {
            _ = undo.undo(into: buf)
            #expect(buf.bytes == snapshots[idx])
        }
        #expect(!undo.canUndo)
        #expect(undo.redoCount == 30)

        for idx in 1...30 {
            _ = undo.redo(into: buf)
            #expect(buf.bytes == snapshots[idx])
        }
        #expect(!undo.canRedo)
    }

    @Test("PNG and .kidart bundle round-trip preserves dimensions, manifest, and pixels")
    func kidartBundleRoundTrip() throws {
        let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
        _ = buf.drawOval(
            x0: 30,
            y0: 20,
            x1: 120,
            y1: 100,
            borderWidth: 4,
            strokeColor: RGBAColor(hex: 0x009E60),
            fillMode: .solidFill,
            pattern: nil
        )
        let manifest = KidsArtManifest(width: 160, height: 120, paletteID: "neon")

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtTest-\(UUID().uuidString).kidart")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        try KidsArtBundleCodec.writeBundle(to: tempDir, buffer: buf, manifest: manifest)
        let (loadedBuf, loadedManifest) = try KidsArtBundleCodec.readBundle(from: tempDir)

        #expect(loadedBuf.width == 160)
        #expect(loadedBuf.height == 120)
        #expect(loadedManifest.paletteID == "neon")
        #expect(loadedBuf.pixel(x: 75, y: 60) == RGBAColor(hex: 0x009E60))
    }

    @MainActor
    @Test("CanvasSession Shift-constrains square, supports eyedropper, undo, and emits audio cues")
    func sessionDrawingAndUndo() {
        let session = CanvasSession(width: 200, height: 200)
        var emittedCues: [AudioCueID] = []
        session.onAudioCue = { cue, _ in emittedCues.append(cue) }

        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = RGBAColor(hex: 0x8A2BE2)

        session.beginPointer(PointerSample(x: 20, y: 20, modifiers: ModifierState(shift: true)))
        session.movePointer(PointerSample(x: 80, y: 40, modifiers: ModifierState(shift: true)))
        session.endPointer(PointerSample(x: 80, y: 40, modifiers: ModifierState(shift: true)))

        // Shift forced a 60x60 square from (20,20) to (80,80)
        #expect(session.committedBuffer.pixel(x: 70, y: 70) == RGBAColor(hex: 0x8A2BE2))
        #expect(session.canUndo)
        #expect(emittedCues.contains(.shapeCommit))

        // Eyedropper samples the drawn purple pixel
        session.activeColor = .black
        session.eyedropperActive = true
        session.beginPointer(PointerSample(x: 50, y: 50))
        #expect(session.activeColor == RGBAColor(hex: 0x8A2BE2))
        #expect(!session.eyedropperActive)

        // Undo Guy restores white canvas
        session.undo()
        #expect(session.committedBuffer.pixel(x: 70, y: 70) == .white)
        #expect(emittedCues.contains(.undoGuy))
    }

    @Test("Metal canvas shader library compiles vertex and fragment entrypoints")
    func metalShaderCompilation() {
        guard let device = MTLCreateSystemDefaultDevice() else { return }
        let library = CanvasMetalLibrary.makeLibrary(device: device)
        #expect(library != nil)
        #expect(library?.makeFunction(name: "kidsartCanvasVertex") != nil)
        #expect(library?.makeFunction(name: "kidsartCanvasFragment") != nil)
    }

    @MainActor
    @Test("QA: Wacky Pencil rainbow/dashed, Line preview, Eraser, and out-of-bounds drags")
    func qaAllDrawingToolsAndBounds() {
        let session = CanvasSession(width: 200, height: 200)

        // 1. Wacky Pencil rainbow stroke + out-of-bounds drag safety
        session.selectTool(.wackyPencil)
        session.pencilStyle = .rainbow
        session.strokeWidth = .thick
        session.beginPointer(PointerSample(x: 10, y: 50))
        session.movePointer(PointerSample(x: 180, y: 50))
        session.movePointer(PointerSample(x: 260, y: 50)) // out-of-bounds right
        session.movePointer(PointerSample(x: -40, y: 50)) // out-of-bounds left
        session.endPointer(PointerSample(x: 100, y: 50))
        #expect(session.committedBuffer.pixel(x: 100, y: 50) != .white)

        // 2. Line tool populates previewBuffer while dragging and clears it on mouseUp
        session.selectTool(.line)
        session.activeColor = RGBAColor(hex: 0x0066FF)
        session.strokeWidth = .medium
        session.beginPointer(PointerSample(x: 20, y: 120))
        session.movePointer(PointerSample(x: 160, y: 125, modifiers: ModifierState(shift: true)))
        #expect(session.hasPreviewContent)
        #expect(session.previewBuffer.pixel(x: 90, y: 120) == RGBAColor(hex: 0x0066FF))
        session.endPointer(PointerSample(x: 160, y: 125, modifiers: ModifierState(shift: true)))
        #expect(!session.hasPreviewContent)
        #expect(session.committedBuffer.pixel(x: 90, y: 120) == RGBAColor(hex: 0x0066FF))

        // 3. Round eraser clears drawn line back to white
        session.selectTool(.eraser)
        session.eraserShape = .circle
        session.eraserSize = .medium
        session.beginPointer(PointerSample(x: 90, y: 120))
        session.endPointer(PointerSample(x: 90, y: 120))
        #expect(session.committedBuffer.pixel(x: 90, y: 120) == .white)
    }

    @MainActor
    @Test("QA: Whole-canvas transforms (Flip, Invert, Clear) are fully undoable and bump canvasRevision")
    func qaTransformsAndRevisions() {
        let session = CanvasSession(width: 120, height: 120)
        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = RGBAColor(hex: 0xE52521)
        session.beginPointer(PointerSample(x: 10, y: 10))
        session.endPointer(PointerSample(x: 40, y: 40))

        let revAfterDraw = session.canvasRevision
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == RGBAColor(hex: 0xE52521))

        session.flipHorizontal()
        #expect(session.canvasRevision > revAfterDraw)
        #expect(session.committedBuffer.pixel(x: 95, y: 25) == RGBAColor(hex: 0xE52521))
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .white)

        session.invertColors()
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .black)

        session.clearCanvas()
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .white)

        // Undo Clear -> Undo Invert -> Undo Flip -> back to original red box at (25, 25)
        session.undo()
        session.undo()
        session.undo()
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == RGBAColor(hex: 0xE52521))
    }

    @MainActor
    @Test("QA: Help mode and palette cycling C/N/R work cleanly")
    func qaHelpModeAndPaletteShortcuts() {
        let session = CanvasSession(width: 100, height: 100)
        session.selectTool(.help)
        #expect(session.helpModeActive)

        session.selectTool(.paintCan)
        #expect(!session.helpModeActive)
        #expect(session.lastStatusBanner == ToolID.paintCan.spokenHelpText)
        // Help click should not switch active drawing tool away from wackyPencil
        #expect(session.activeTool == .wackyPencil)

        let initialPalette = session.activePalette.id
        session.cyclePalette(forward: true)
        #expect(session.activePalette.id != initialPalette)

        let prevIndex = session.activeColorIndex
        session.nextColor()
        #expect(session.activeColorIndex == (prevIndex + 1) % 16)

        let beforeRandom = session.activeColorIndex
        session.randomColor()
        #expect(session.activeColorIndex != beforeRandom)
    }

    @MainActor
    @Test("Milestone 1: Moving Van cuts, drives, drops, and Undo Guy restores original spot")
    func milestone1MovingVanCutAndCopy() {
        let session = CanvasSession(width: 200, height: 200)
        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = RGBAColor(hex: 0xE52521)
        session.beginPointer(PointerSample(x: 20, y: 20))
        session.endPointer(PointerSample(x: 60, y: 60))
        #expect(session.committedBuffer.pixel(x: 40, y: 40) == RGBAColor(hex: 0xE52521))

        // Select box (15,15)-(65,65) with Moving Van
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .rectangle
        session.movingVanCopyMode = false
        session.beginPointer(PointerSample(x: 15, y: 15))
        session.endPointer(PointerSample(x: 65, y: 65))
        #expect(session.floatingSelection != nil)
        // Original region was cut to white
        #expect(session.committedBuffer.pixel(x: 40, y: 40) == .white)

        // Drag floating selection +80px right
        session.beginPointer(PointerSample(x: 40, y: 40))
        session.movePointer(PointerSample(x: 120, y: 40))
        session.endPointer(PointerSample(x: 120, y: 40))
        session.commitFloatingSelectionIfNeeded()

        #expect(session.committedBuffer.pixel(x: 120, y: 40) == RGBAColor(hex: 0xE52521))
        #expect(session.committedBuffer.pixel(x: 40, y: 40) == .white)

        // Undo Guy restores the box back to (40, 40)
        session.undo()
        #expect(session.committedBuffer.pixel(x: 40, y: 40) == RGBAColor(hex: 0xE52521))
        #expect(session.committedBuffer.pixel(x: 120, y: 40) == .white)
    }

    @MainActor
    @Test("Milestone 1: Rubber Stamp, Hidden Picture reveal, and Big Eraser with Undo rescue")
    func milestone1StampsHiddenPictureAndBigEraser() {
        let session = CanvasSession(width: 240, height: 180)

        // Stamp a cat at (100, 90)
        session.selectTool(.rubberStamp)
        session.activeStampID = "cat"
        session.beginPointer(PointerSample(x: 100, y: 90))
        session.endPointer(PointerSample(x: 100, y: 90))
        let stampedCenter = session.committedBuffer.pixel(x: 100, y: 90)
        #expect(stampedCenter != .white)

        // Firecracker Big Eraser clears canvas, and Undo Guy rescues the stamped cat!
        session.beginBigEraser(.firecracker)
        #expect(session.activeBigEraserAnimation == .firecracker)
        session.finishBigEraser()
        #expect(session.activeBigEraserAnimation == nil)
        #expect(session.committedBuffer.pixel(x: 100, y: 90) == .white)

        session.undo()
        #expect(session.committedBuffer.pixel(x: 100, y: 90) == stampedCenter)

        // Hidden Picture eraser reveals mystery under-image
        session.selectTool(.eraser)
        session.hiddenPictureModeActive = true
        session.activeHiddenPicture = .butterfly
        session.eraserSize = .large
        session.beginPointer(PointerSample(x: 120, y: 90))
        session.endPointer(PointerSample(x: 120, y: 90))
        #expect(session.committedBuffer.pixel(x: 120, y: 90) != .white)
    }

    @MainActor
    @Test("Audit regression: Moving Van lasso ray-casting works on both clockwise and CCW polygons")
    func movingVanLassoPointInPolygonAndTransport() {
        let diamondCW: [(x: Double, y: Double)] = [
            (50, 10), (90, 50), (50, 90), (10, 50)
        ]
        let diamondCCW = Array(diamondCW.reversed())

        #expect(MovingVanFloatingSelection.pointInPolygon(x: 50, y: 50, polygon: diamondCW))
        #expect(MovingVanFloatingSelection.pointInPolygon(x: 50, y: 50, polygon: diamondCCW))
        #expect(!MovingVanFloatingSelection.pointInPolygon(x: 12, y: 12, polygon: diamondCW))
        #expect(!MovingVanFloatingSelection.pointInPolygon(x: 88, y: 88, polygon: diamondCCW))

        // End-to-end lasso lift, move, drop, and undo
        let session = CanvasSession(width: 200, height: 200)
        session.selectTool(.oval)
        session.shapeFillMode = .solidFill
        session.activeColor = RGBAColor(hex: 0x0066FF)
        session.beginPointer(PointerSample(x: 30, y: 30))
        session.endPointer(PointerSample(x: 70, y: 70))
        #expect(session.committedBuffer.pixel(x: 50, y: 50) == RGBAColor(hex: 0x0066FF))

        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .lasso
        session.movingVanCopyMode = false
        session.beginPointer(PointerSample(x: 50, y: 15))
        session.movePointer(PointerSample(x: 85, y: 50))
        session.movePointer(PointerSample(x: 50, y: 85))
        session.movePointer(PointerSample(x: 15, y: 50))
        session.endPointer(PointerSample(x: 50, y: 15))

        #expect(session.floatingSelection != nil)
        #expect(session.committedBuffer.pixel(x: 50, y: 50) == .white)

        // Drive lasso selection right by +70px
        session.beginPointer(PointerSample(x: 50, y: 50))
        session.movePointer(PointerSample(x: 120, y: 50))
        session.endPointer(PointerSample(x: 120, y: 50))
        session.commitFloatingSelectionIfNeeded()

        #expect(session.committedBuffer.pixel(x: 120, y: 50) == RGBAColor(hex: 0x0066FF))
        session.undo()
        #expect(session.committedBuffer.pixel(x: 50, y: 50) == RGBAColor(hex: 0x0066FF))
        #expect(session.committedBuffer.pixel(x: 120, y: 50) == .white)
    }

    @Test("Milestone 2: TextRasterizer renders upright text and pattern-filled text cleanly")
    func textRasterizerOrientationAndPattern() {
        let buf = PixelBuffer(width: 240, height: 240, fillColor: .white)
        let dirty = TextRasterizer.render(
            text: "T",
            fontPreset: .boldPoster,
            fontSize: 120,
            color: RGBAColor(hex: 0x0066FF),
            pattern: nil,
            centeredAt: 120,
            cy: 120,
            into: buf
        )
        #expect(!dirty.isEmpty)

        // Count painted pixels in top half vs bottom half of dirty rect:
        // An upright capital "T" has its wide crossbar in the TOP half!
        let midY = (dirty.minY + dirty.maxY) / 2
        var topInk = 0
        var bottomInk = 0
        for y in dirty.minY..<dirty.maxY {
            for x in dirty.minX..<dirty.maxX where buf.pixel(x: x, y: y) != .white {
                if y < midY { topInk += 1 } else { bottomInk += 1 }
            }
        }
        #expect(topInk > bottomInk, "Capital T should have more ink in top half (upright, not flipped)")

        // Empty / whitespace text produces empty DirtyRect safely
        let emptyDirty = TextRasterizer.render(
            text: "\n\n",
            fontPreset: .rounded,
            fontSize: 64,
            color: .black,
            centeredAt: 120,
            cy: 120,
            into: buf
        )
        #expect(emptyDirty.isEmpty)

        // Multiline text renders ink in both top and bottom halves
        let multiBuf = PixelBuffer(width: 300, height: 300, fillColor: .white)
        let multiDirty = TextRasterizer.render(
            text: "KID\nART",
            fontPreset: .rounded,
            fontSize: 64,
            color: RGBAColor(hex: 0xE52521),
            centeredAt: 150,
            cy: 150,
            into: multiBuf
        )
        #expect(multiDirty.height > 80)

        // Pattern-filled colored text mixes both foreground and secondary pattern pixels
        let patBuf = PixelBuffer(width: 240, height: 240, fillColor: .white)
        let checker = Pattern16x16.builtInPatterns[0]
        let patDirty = TextRasterizer.render(
            text: "B",
            fontPreset: .boldPoster,
            fontSize: 130,
            color: RGBAColor(hex: 0xE52521),
            pattern: checker,
            centeredAt: 120,
            cy: 120,
            into: patBuf
        )
        #expect(!patDirty.isEmpty)
        var uniqueColors: Set<RGBAColor> = []
        for y in patDirty.minY..<patDirty.maxY {
            for x in patDirty.minX..<patDirty.maxX {
                let p = patBuf.pixel(x: x, y: y)
                if p != .white { uniqueColors.insert(p) }
            }
        }
        #expect(uniqueColors.count >= 2, "Pattern-filled text should render multiple tones")
    }

    @MainActor
    @Test("Milestone 2: Talking Alphabet scales up with Option, Shift, and Option+Shift modifiers")
    func talkingAlphabetModifierScaling() {
        let session = CanvasSession(width: 500, height: 500)
        session.selectTool(.talkingText)
        session.textToolMode = .talkingAlphabet
        session.activeAlphabetGlyph = "M"

        func countInkAfterStamp(modifiers: ModifierState) -> Int {
            session.clearCanvas()
            session.beginPointer(PointerSample(x: 250, y: 250, modifiers: modifiers))
            session.endPointer(PointerSample(x: 250, y: 250, modifiers: modifiers))
            var ink = 0
            for y in 0..<500 {
                for x in 0..<500 where session.committedBuffer.pixel(x: x, y: y) != .white {
                    ink += 1
                }
            }
            return ink
        }

        let normalInk = countInkAfterStamp(modifiers: ModifierState())
        let optionInk = countInkAfterStamp(modifiers: ModifierState(option: true))
        let shiftInk = countInkAfterStamp(modifiers: ModifierState(shift: true))
        let giantInk = countInkAfterStamp(modifiers: ModifierState(shift: true, option: true))

        #expect(normalInk > 100)
        #expect(optionInk > normalInk)
        #expect(shiftInk > optionInk)
        #expect(giantInk > shiftInk)
    }

    @MainActor
    @Test("Milestone 2: Talking Alphabet, Typewriter, Sound Art, and Backgrounds integrate with Undo Guy")
    func milestone2SessionIntegration() {
        let session = CanvasSession(width: 300, height: 220)
        var spoken: [(String, VoicePreset)] = []
        session.onSpeakText = { text, voice in spoken.append((text, voice)) }

        // 1. Talking Alphabet stamp + spoken letter
        session.selectTool(.talkingText)
        session.textToolMode = .talkingAlphabet
        session.activeAlphabetGlyph = "K"
        session.activeVoicePreset = .robot
        session.beginPointer(PointerSample(x: 150, y: 110))
        session.endPointer(PointerSample(x: 150, y: 110))
        #expect(spoken.last?.0 == "K")
        #expect(spoken.last?.1 == .robot)
        #expect(session.canUndo)

        // 2. Typewriter commit + Undo
        session.textToolMode = .typewriter
        session.typewriterDraftText = "HI!"
        session.commitTypewriterText()
        #expect(spoken.last?.0 == "HI!")
        #expect(!session.isTypewriterBoxVisible)

        // 3. Sound Art voice-reactive pencil stroke
        session.selectTool(.wackyPencil)
        session.pencilStyle = .soundArt
        session.soundArtLevel = 0.8
        session.soundArtPitch = 0.33
        session.beginPointer(PointerSample(x: 40, y: 40))
        session.movePointer(PointerSample(x: 100, y: 40))
        session.endPointer(PointerSample(x: 100, y: 40))
        #expect(session.committedBuffer.pixel(x: 70, y: 40) != .white)

        // 4. Background apply + Undo restore
        let beforeBg = session.committedBuffer.bytes
        session.applyBackground(.starryNight)
        #expect(session.committedBuffer.bytes != beforeBg)
        session.undo()
        #expect(session.committedBuffer.bytes == beforeBg)
    }

    @MainActor
    @Test("Hardening: Black pattern text contrast, Typewriter auto-dismiss, and Hover Ghost preview")
    func milestone2HardeningRegressions() {
        // 1. Black pattern-filled text renders both black and light contrast pixels
        let buf = PixelBuffer(width: 240, height: 240, fillColor: .white)
        let checker = Pattern16x16.builtInPatterns[0]
        let dirty = TextRasterizer.render(
            text: "B",
            fontPreset: .boldPoster,
            fontSize: 130,
            color: .black,
            pattern: checker,
            centeredAt: 120,
            cy: 120,
            into: buf
        )
        var tones: Set<RGBAColor> = []
        for y in dirty.minY..<dirty.maxY {
            for x in dirty.minX..<dirty.maxX {
                let p = buf.pixel(x: x, y: y)
                if p != .white { tones.insert(p) }
            }
        }
        #expect(tones.count >= 2, "Black pattern text should use contrasting light secondary pixels")

        // 2. Switching away from Talking ABC auto-dismisses the floating Typewriter box
        let session = CanvasSession(width: 240, height: 240)
        session.selectTool(.talkingText)
        session.textToolMode = .typewriter
        session.beginPointer(PointerSample(x: 120, y: 120))
        #expect(session.isTypewriterBoxVisible)
        session.selectTool(.eraser)
        #expect(!session.isTypewriterBoxVisible)

        // 3. Live Hover Ghost preview populates translucent preview pixels for Rubber Stamp & Talking ABC
        session.selectTool(.rubberStamp)
        session.activeStampID = "cat"
        session.updateHoverPreview(at: PointerSample(x: 120, y: 120, modifiers: ModifierState(shift: true)))
        #expect(session.hasPreviewContent)
        let ghostPixel = session.previewBuffer.pixel(x: 120, y: 120)
        #expect(ghostPixel.a > 0 && ghostPixel.a < 255)
        session.clearHoverPreview()
        #expect(!session.hasPreviewContent)
    }

    @MainActor
    @Test("v1.2.0: Wacky Pencil Chalk style renders porous paper-grain texture and undoes cleanly")
    func v120ChalkPencilStrokeAndUndo() {
        let session = CanvasSession(width: 160, height: 120)
        session.selectTool(.wackyPencil)
        session.pencilStyle = .chalk
        session.strokeWidth = .thick
        session.activeColor = RGBAColor(hex: 0x1D2B53)

        session.beginPointer(PointerSample(x: 30, y: 60))
        session.movePointer(PointerSample(x: 130, y: 60))
        session.endPointer(PointerSample(x: 130, y: 60))

        var paintedPixels = 0
        var untouchedPaperPixels = 0
        for y in 54...66 {
            for x in 34...126 {
                if session.committedBuffer.pixel(x: x, y: y) == .white {
                    untouchedPaperPixels += 1
                } else {
                    paintedPixels += 1
                }
            }
        }
        #expect(paintedPixels > 200, "Chalk stroke should deposit substantial pigment along the stroke")
        #expect(untouchedPaperPixels > 30, "Chalk stroke should preserve porous paper-tooth gaps")

        session.undo()
        for y in 50...70 {
            for x in 20...140 {
                #expect(session.committedBuffer.pixel(x: x, y: y) == .white)
            }
        }
    }

    @MainActor
    @Test("v1.2.0: Paint Can Linear & Radial gradients stay enclosed, blend smoothly, and undo cleanly")
    func v120PaintCanGradientFills() {
        let session = CanvasSession(width: 160, height: 160)
        session.selectTool(.rectangle)
        session.shapeFillMode = .outline
        session.strokeWidth = .medium
        session.activeColor = .black
        session.beginPointer(PointerSample(x: 20, y: 20))
        session.endPointer(PointerSample(x: 120, y: 120))

        // 1. Linear gradient inside the box
        session.selectTool(.paintCan)
        session.paintFillMode = .linearGradient
        session.activeColor = RGBAColor(hex: 0xE52521)
        session.beginPointer(PointerSample(x: 70, y: 70))
        session.endPointer(PointerSample(x: 70, y: 70))

        let topLinear = session.committedBuffer.pixel(x: 70, y: 26)
        let midLinear = session.committedBuffer.pixel(x: 70, y: 70)
        let botLinear = session.committedBuffer.pixel(x: 70, y: 114)
        #expect(topLinear != botLinear)
        #expect(midLinear != topLinear && midLinear != botLinear)
        #expect(session.committedBuffer.pixel(x: 5, y: 5) == .white, "Gradient must not leak outside rectangle")

        // Undo back to white interior before testing Radial gradient
        session.undo()
        #expect(session.committedBuffer.pixel(x: 70, y: 70) == .white)

        // 2. Radial gradient inside the box
        session.paintFillMode = .radialGradient
        session.activeColor = RGBAColor(hex: 0x0066FF)
        session.beginPointer(PointerSample(x: 70, y: 70))
        session.endPointer(PointerSample(x: 70, y: 70))

        let centerRadial = session.committedBuffer.pixel(x: 70, y: 70)
        let edgeRadial = session.committedBuffer.pixel(x: 26, y: 26)
        #expect(centerRadial != edgeRadial)
        #expect(session.committedBuffer.pixel(x: 145, y: 145) == .white)

        session.undo()
        #expect(session.committedBuffer.pixel(x: 70, y: 70) == .white)
    }

    @MainActor
    @Test("v1.2.0: Moving Van Magic Wand lifts contiguous shape without clobbering background and undoes cleanly")
    func v120MovingVanMagicWand() {
        let session = CanvasSession(width: 240, height: 180)
        let red = RGBAColor(hex: 0xE52521)
        let blue = RGBAColor(hex: 0x0066FF)

        // Draw a red oval on the left
        session.selectTool(.oval)
        session.shapeFillMode = .solidFill
        session.activeColor = red
        session.beginPointer(PointerSample(x: 20, y: 40))
        session.endPointer(PointerSample(x: 80, y: 100))
        #expect(session.committedBuffer.pixel(x: 50, y: 70) == red)

        // Draw a blue rectangle on the right where we'll drive the red oval nearby
        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = blue
        session.beginPointer(PointerSample(x: 110, y: 40))
        session.endPointer(PointerSample(x: 180, y: 100))
        #expect(session.committedBuffer.pixel(x: 115, y: 45) == blue)

        // Magic Wand click on the red oval and drag +90px right over the blue rectangle
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.movingVanCopyMode = false
        session.beginPointer(PointerSample(x: 50, y: 70))
        #expect(session.floatingSelection != nil)
        #expect(session.committedBuffer.pixel(x: 50, y: 70) == .white)

        session.movePointer(PointerSample(x: 140, y: 70))
        session.endPointer(PointerSample(x: 140, y: 70))
        session.commitFloatingSelectionIfNeeded()

        // Red oval center moved to (140, 70), while blue rectangle's top-left corner at (115, 45)
        // stays blue because Magic Wand masked out the oval's transparent bounding corners!
        #expect(session.committedBuffer.pixel(x: 140, y: 70) == red)
        #expect(session.committedBuffer.pixel(x: 115, y: 45) == blue)
        #expect(session.committedBuffer.pixel(x: 50, y: 70) == .white)

        // Undo Guy restores red oval back to (50, 70) and leaves blue rectangle intact at (140, 70)
        session.undo()
        #expect(session.committedBuffer.pixel(x: 50, y: 70) == red)
        #expect(session.committedBuffer.pixel(x: 140, y: 70) == blue)
    }

    @MainActor
    @Test("v1.2.1: Magic Wand Copy mode clones shape while preserving original pixels")
    func v121MagicWandCopyMode() {
        let session = CanvasSession(width: 220, height: 140)
        let green = RGBAColor(hex: 0x2ECC40)

        session.selectTool(.oval)
        session.shapeFillMode = .solidFill
        session.activeColor = green
        session.beginPointer(PointerSample(x: 20, y: 30))
        session.endPointer(PointerSample(x: 70, y: 80))

        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.movingVanCopyMode = true
        session.beginPointer(PointerSample(x: 45, y: 55))
        #expect(session.floatingSelection != nil)
        // Copy mode leaves the original green oval untouched!
        #expect(session.committedBuffer.pixel(x: 45, y: 55) == green)

        session.movePointer(PointerSample(x: 150, y: 55))
        session.endPointer(PointerSample(x: 150, y: 55))
        session.commitFloatingSelectionIfNeeded()

        #expect(session.committedBuffer.pixel(x: 45, y: 55) == green)
        #expect(session.committedBuffer.pixel(x: 150, y: 55) == green)
    }

    @MainActor
    @Test("v1.2.1: Magic Wand refuses lifting blank full-canvas white background")
    func v121MagicWandBlankBackgroundGuard() {
        let session = CanvasSession(width: 160, height: 120)
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.beginPointer(PointerSample(x: 80, y: 60))

        #expect(session.floatingSelection == nil, "Magic Wand should not lift full blank white paper background")
        #expect(session.lastStatusBanner != nil)
    }

    @MainActor
    @Test("v1.2.1: Moving Van Escape cancels cleanly without Undo entry and Delete removes with Undo rescue")
    func v121MovingVanCancelAndDelete() {
        let session = CanvasSession(width: 200, height: 140)
        let orange = RGBAColor(hex: 0xFF7B00)

        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = orange
        session.beginPointer(PointerSample(x: 30, y: 30))
        session.endPointer(PointerSample(x: 80, y: 80))
        let undoCountBeforeVan = session.undoStack.undoCount

        // 1. Lift with Magic Wand, drag away, then Cancel (Escape) -> restores exact pixels & no new Undo entry
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.beginPointer(PointerSample(x: 55, y: 55))
        session.movePointer(PointerSample(x: 140, y: 55))
        session.endPointer(PointerSample(x: 140, y: 55))
        #expect(session.floatingSelection != nil)

        session.cancelFloatingSelection()
        #expect(session.floatingSelection == nil)
        #expect(session.committedBuffer.pixel(x: 55, y: 55) == orange)
        #expect(session.committedBuffer.pixel(x: 140, y: 55) == .white)
        #expect(session.undoStack.undoCount == undoCountBeforeVan)

        // 2. Lift again and Delete -> clears shape and Undo Guy rescues it!
        session.beginPointer(PointerSample(x: 55, y: 55))
        session.endPointer(PointerSample(x: 55, y: 55))
        session.deleteFloatingSelection()
        #expect(session.floatingSelection == nil)
        #expect(session.committedBuffer.pixel(x: 55, y: 55) == .white)
        #expect(session.undoStack.undoCount == undoCountBeforeVan + 1)

        session.undo()
        #expect(session.committedBuffer.pixel(x: 55, y: 55) == orange)
    }

    @MainActor
    @Test("v1.2.1: Thin 2px Chalk deposits visible grain and Paint Can Gradient handles out-of-bounds safely")
    func v121ThinChalkAndGradientBoundsSafety() {
        let session = CanvasSession(width: 120, height: 100)
        session.selectTool(.wackyPencil)
        session.pencilStyle = .chalk
        session.strokeWidth = .thin
        session.activeColor = .black

        session.beginPointer(PointerSample(x: 20, y: 50))
        session.movePointer(PointerSample(x: 90, y: 50))
        session.endPointer(PointerSample(x: 90, y: 50))

        var painted = 0
        for y in 46...54 {
            for x in 20...90 where session.committedBuffer.pixel(x: x, y: y) != .white {
                painted += 1
            }
        }
        #expect(painted > 40, "Thin 2px Chalk stroke should still visibly render paper grain")

        // Out-of-bounds Paint Can Gradient click should be a safe no-op
        let bytesBefore = session.committedBuffer.bytes
        session.selectTool(.paintCan)
        session.paintFillMode = .radialGradient
        session.beginPointer(PointerSample(x: -25, y: 500))
        session.endPointer(PointerSample(x: -25, y: 500))
        #expect(session.committedBuffer.bytes == bytesBefore)
    }

    @MainActor
    @Test("v1.3.0: Rotate 90° CW/CCW and Cut/Copy/Paste integrate with Moving Van and Undo Guy")
    func v130RotateAndClipboardFlow() {
        let session = CanvasSession(width: 160, height: 160)
        let purple = RGBAColor(hex: 0x8A2BE2)

        // Draw top-left purple box
        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = purple
        session.beginPointer(PointerSample(x: 10, y: 10))
        session.endPointer(PointerSample(x: 40, y: 40))
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == purple)

        // 1. Rotate 90° CW -> top-right (~134, 25), then Undo Guy restores (25, 25)
        session.rotate90Clockwise()
        #expect(session.committedBuffer.pixel(x: 134, y: 25) == purple)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .white)
        session.undo()
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == purple)

        // 2. Lift with Magic Wand, Copy, Cancel, then Paste into centered Moving Van selection!
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.beginPointer(PointerSample(x: 25, y: 25))
        session.endPointer(PointerSample(x: 25, y: 25))
        let copied = session.copySelectionOrCanvas()
        #expect(copied.width >= 30 && copied.height >= 30)
        session.cancelFloatingSelection()

        session.pasteImage(copied)
        #expect(session.activeTool == .movingVan)
        #expect(session.floatingSelection != nil)
        session.commitFloatingSelectionIfNeeded()
        // Pasted centered at (80, 80) while original stays at (25, 25)
        #expect(session.committedBuffer.pixel(x: 80, y: 80) == purple)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == purple)

        // 3. Undo Guy undoes the Paste cleanly
        session.undo()
        #expect(session.committedBuffer.pixel(x: 80, y: 80) == .white)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == purple)

        // 4. Cut full canvas clears to white and returns the purple artwork; Undo Guy rescues it!
        let cutCanvas = session.cutSelectionOrCanvas()
        #expect(cutCanvas.pixel(x: 25, y: 25) == purple)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .white)
        session.undo()
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == purple)
    }

    @Test("v1.4.0: .kidart bundle preserves optional attached voice_note.wav and remains backwards-compatible")
    func v140KidArtVoiceNoteBundleRoundTrip() throws {
        let buf = PixelBuffer(width: 120, height: 90, fillColor: RGBAColor(hex: 0x00C2D1))
        let manifest = KidsArtManifest(width: 120, height: 90, paletteID: "classic16")
        let wav = PCM16WavCodec.encode(samples: (0..<2205).map { Int16(($0 * 17) % 8000) }, sampleRate: 44_100)

        let withVoiceURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtVoice-\(UUID().uuidString).kidart")
        let plainURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtPlain-\(UUID().uuidString).kidart")
        defer {
            try? FileManager.default.removeItem(at: withVoiceURL)
            try? FileManager.default.removeItem(at: plainURL)
        }

        try KidsArtBundleCodec.writeBundle(to: withVoiceURL, buffer: buf, manifest: manifest, voiceNoteWAV: wav)
        let (loadedBuf, _, loadedVoice) = try KidsArtBundleCodec.readBundleWithAudio(from: withVoiceURL)
        #expect(loadedBuf.pixel(x: 60, y: 45) == RGBAColor(hex: 0x00C2D1))
        #expect(loadedVoice == wav)

        try KidsArtBundleCodec.writeBundle(to: plainURL, buffer: buf, manifest: manifest, voiceNoteWAV: nil)
        let (_, _, missingVoice) = try KidsArtBundleCodec.readBundleWithAudio(from: plainURL)
        #expect(missingVoice == nil)
    }

    @MainActor
    @Test("v1.5.0: Widescreen 16:9 canvas reset and horizontal Rubber Stamp flip work cleanly")
    func v150WidescreenAndFlippedStamp() {
        let session = CanvasSession(width: 200, height: 150)
        session.resetNewDocument(preset: .widescreen16x9)
        #expect(session.committedBuffer.width == 1920)
        #expect(session.committedBuffer.height == 1080)
        #expect(session.manifest.width == 1920 && session.manifest.height == 1080)

        // Compare normal vs flipped rubber stamp output on a compact session
        let s1 = CanvasSession(width: 140, height: 140)
        s1.selectTool(.rubberStamp)
        s1.activeStampID = "sailboat"
        s1.flipStampHorizontally = false
        s1.beginPointer(PointerSample(x: 70, y: 70))
        s1.endPointer(PointerSample(x: 70, y: 70))

        let s2 = CanvasSession(width: 140, height: 140)
        s2.selectTool(.rubberStamp)
        s2.activeStampID = "sailboat"
        s2.flipStampHorizontally = true
        s2.beginPointer(PointerSample(x: 70, y: 70))
        s2.endPointer(PointerSample(x: 70, y: 70))

        #expect(s1.committedBuffer.bytes != s2.committedBuffer.bytes)
    }

    @MainActor
    @Test("v1.5.1: Magic Wand copy -> PNG -> transparent paste preserves shape mask without white box corners")
    func v151MagicWandTransparentClipboardPaste() {
        let session = CanvasSession(width: 200, height: 160)
        let red = RGBAColor(hex: 0xE52521)
        let blue = RGBAColor(hex: 0x0066FF)

        // Draw a small red circle on the left and a large blue backdrop box at the center
        session.selectTool(.oval)
        session.shapeFillMode = .solidFill
        session.activeColor = red
        session.beginPointer(PointerSample(x: 10, y: 50))
        session.endPointer(PointerSample(x: 50, y: 90))

        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = blue
        session.beginPointer(PointerSample(x: 65, y: 45))
        session.endPointer(PointerSample(x: 135, y: 115))

        // Lift red circle with Magic Wand, copy to PNG, cancel lift, decode with preserveTransparency: true, and paste!
        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.beginPointer(PointerSample(x: 30, y: 70))
        session.endPointer(PointerSample(x: 30, y: 70))
        let copied = session.copySelectionOrCanvas()
        session.cancelFloatingSelection()

        guard let png = copied.pngData(),
              let pastedBuf = PixelBuffer.fromPNGData(png, preserveTransparency: true) else {
            Issue.record("PNG clipboard round-trip failed")
            return
        }

        session.pasteImage(pastedBuf)
        session.commitFloatingSelectionIfNeeded()

        // Center of pasted red circle at (100, 80) is red, while bounding corner at (82, 62) stays BLUE (not white!)
        #expect(session.committedBuffer.pixel(x: 100, y: 80) == red)
        #expect(session.committedBuffer.pixel(x: 82, y: 62) == blue)
    }

    @MainActor
    @Test("v1.5.1: resetNewDocument(preset: .widescreen16x9) clears voiceNoteWAV and Undo history")
    func v151ResetNewDocumentClearsVoiceAndUndo() {
        let session = CanvasSession(width: 200, height: 150)
        session.voiceNoteWAV = PCM16WavCodec.encode(samples: [100, -100, 200], sampleRate: 44_100)
        session.selectTool(.wackyPencil)
        session.beginPointer(PointerSample(x: 20, y: 20))
        session.endPointer(PointerSample(x: 40, y: 40))
        #expect(session.canUndo)
        #expect(session.voiceNoteWAV != nil)

        session.resetNewDocument(preset: .widescreen16x9)
        #expect(session.committedBuffer.width == 1920 && session.committedBuffer.height == 1080)
        #expect(session.voiceNoteWAV == nil)
        #expect(!session.canUndo)
    }

    @Test("v1.6.0: ArtworkGalleryStore saves, lists Gallery + Autosave entries with voice badges, and deletes cleanly")
    func v160ArtworkGalleryStoreLifecycle() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtGalleryTest-\(UUID().uuidString)", isDirectory: true)
        let galleryDir = root.appendingPathComponent("Gallery", isDirectory: true)
        let autosaveDir = root.appendingPathComponent("Autosave", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let buf = PixelBuffer(width: 120, height: 90, fillColor: RGBAColor(hex: 0xFFD500))
        let wav = PCM16WavCodec.encode(samples: [0, 3000, -3000, 0], sampleRate: 44_100)

        let savedURL = try ArtworkGalleryStore.saveToGallery(
            buffer: buf,
            manifest: KidsArtManifest(width: 120, height: 90),
            voiceNoteWAV: wav,
            title: "Space Cat",
            galleryDirectory: galleryDir
        )

        try FileManager.default.createDirectory(at: autosaveDir, withIntermediateDirectories: true)
        let autoURL = autosaveDir.appendingPathComponent("Autosave.kidart", isDirectory: true)
        try KidsArtBundleCodec.writeBundle(to: autoURL, buffer: buf, manifest: KidsArtManifest(width: 120, height: 90))

        let entries = ArtworkGalleryStore.loadEntries(galleryDirectory: galleryDir, autosaveDirectory: autosaveDir)
        #expect(entries.count == 2)
        let galleryItem = entries.first { $0.url.resolvingSymlinksInPath() == savedURL.resolvingSymlinksInPath() }
        let autoItem = entries.first { $0.url.resolvingSymlinksInPath() == autoURL.resolvingSymlinksInPath() }
        #expect(galleryItem != nil && galleryItem?.hasVoiceNote == true && galleryItem?.isAutosave == false)
        #expect(galleryItem?.thumbnailPNGData != nil)
        #expect(autoItem != nil && autoItem?.isAutosave == true && autoItem?.hasVoiceNote == false)

        try ArtworkGalleryStore.deleteEntry(at: savedURL)
        let afterDelete = ArtworkGalleryStore.loadEntries(galleryDirectory: galleryDir, autosaveDirectory: autosaveDir)
        #expect(afterDelete.count == 1)
    }

    @MainActor
    @Test("v1.6.0: Classic 1-Click Undo Guy mode toggles Undo/Redo while Shift-click always Redoes")
    func v160ClassicUndoGuyToggleMode() {
        let session = CanvasSession(width: 120, height: 120)
        let red = RGBAColor(hex: 0xE52521)
        let blue = RGBAColor(hex: 0x0066FF)

        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = red
        session.beginPointer(PointerSample(x: 10, y: 10))
        session.endPointer(PointerSample(x: 40, y: 40))

        session.activeColor = blue
        session.beginPointer(PointerSample(x: 60, y: 60))
        session.endPointer(PointerSample(x: 90, y: 90))

        // Classic 1-Click Toggle Mode: click 1 undoes blue, click 2 redoes blue, click 3 undoes blue again
        session.classicUndoGuyToggleMode = true
        session.handleUndoGuyClick(shiftHeld: false)
        #expect(session.committedBuffer.pixel(x: 75, y: 75) == .white)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == red)

        session.handleUndoGuyClick(shiftHeld: false)
        #expect(session.committedBuffer.pixel(x: 75, y: 75) == blue)

        session.handleUndoGuyClick(shiftHeld: false)
        #expect(session.committedBuffer.pixel(x: 75, y: 75) == .white)

        // Modern Multi-Step Mode: Shift-click Redoes, normal clicks step back all the way to blank!
        session.classicUndoGuyToggleMode = false
        session.handleUndoGuyClick(shiftHeld: true)
        #expect(session.committedBuffer.pixel(x: 75, y: 75) == blue)

        session.handleUndoGuyClick(shiftHeld: false)
        session.handleUndoGuyClick(shiftHeld: false)
        #expect(session.committedBuffer.pixel(x: 25, y: 25) == .white)
    }

    @Test("v1.6.1: ArtworkGalleryStore prevents same-second overwrites, sanitizes dangerous titles, and downscales thumbnails")
    func v161GalleryCollisionSanitizationAndThumbnails() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtGalleryHardening-\(UUID().uuidString)", isDirectory: true)
        let galleryDir = root.appendingPathComponent("Gallery", isDirectory: true)
        let autosaveDir = root.appendingPathComponent("Autosave", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        // Large 800x600 canvas to verify thumbnail downscaling <= 360px
        let bigBuf = PixelBuffer(width: 800, height: 600, fillColor: RGBAColor(hex: 0x00C2D1))
        let manifest = KidsArtManifest(width: 800, height: 600)

        // Rapid same-second saves with identical title must produce 2 distinct bundles (no overwrite!)
        let url1 = try ArtworkGalleryStore.saveToGallery(buffer: bigBuf, manifest: manifest, title: "Twin", galleryDirectory: galleryDir)
        let url2 = try ArtworkGalleryStore.saveToGallery(buffer: bigBuf, manifest: manifest, title: "Twin", galleryDirectory: galleryDir)
        #expect(url1 != url2)

        // Dangerous traversal & leading-dot titles sanitize cleanly inside galleryDir and remain visible!
        #expect(ArtworkGalleryStore.sanitizeTitle("  ...hidden ") == "hidden")
        #expect(!ArtworkGalleryStore.sanitizeTitle("../escape/path").contains(".."))
        #expect(!ArtworkGalleryStore.sanitizeTitle("../escape/path").contains("/"))
        let url3 = try ArtworkGalleryStore.saveToGallery(buffer: bigBuf, manifest: manifest, title: ".secret/../art", galleryDirectory: galleryDir)
        #expect(url3.deletingLastPathComponent().resolvingSymlinksInPath() == galleryDir.resolvingSymlinksInPath())

        let entries = ArtworkGalleryStore.loadEntries(galleryDirectory: galleryDir, autosaveDirectory: autosaveDir)
        #expect(entries.count == 3)
        if let thumbData = entries.first?.thumbnailPNGData, let thumbBuf = PixelBuffer.fromPNGData(thumbData) {
            #expect(max(thumbBuf.width, thumbBuf.height) <= ArtworkGalleryStore.maxThumbnailDimension)
        } else {
            Issue.record("Expected downscaled thumbnail PNG data")
        }
    }

    @Test("v1.6.1: ArtworkGalleryStore.deleteEntry safely removes entries from non-Trash temporary directories")
    func v161GalleryDeleteFallback() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtGalleryDelete-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let buf = PixelBuffer(width: 64, height: 48, fillColor: .white)
        let saved = try ArtworkGalleryStore.saveToGallery(buffer: buf, manifest: KidsArtManifest(width: 64, height: 48), title: "Temp", galleryDirectory: root)
        #expect(FileManager.default.fileExists(atPath: saved.path))

        try ArtworkGalleryStore.deleteEntry(at: saved)
        #expect(!FileManager.default.fileExists(atPath: saved.path))

        // Deleting an already-absent URL is a safe no-op
        try ArtworkGalleryStore.deleteEntry(at: saved)
    }

    @MainActor
    @Test("v1.7.0: CanvasSession Option-Alternate Electric Mixer works in Mega & Mini scopes with Undo Guy")
    func v170SessionAlternateElectricMixer() {
        let session = CanvasSession(width: 160, height: 120)
        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill
        session.activeColor = RGBAColor(hex: 0x1D2B53)
        session.beginPointer(PointerSample(x: 10, y: 10))
        session.endPointer(PointerSample(x: 150, y: 110))
        let beforeMix = PixelBuffer(copying: session.committedBuffer)

        // Mega-Mixer with alternateVariant: true (Confetti mode on Snowstorm)
        session.selectTool(.electricMixer)
        session.activeMixerMode = .snowstorm
        session.applyMegaMixerNow(alternateVariant: true)
        #expect(session.committedBuffer.bytes != beforeMix.bytes)

        // Undo Guy restores cleanly
        session.undo()
        #expect(session.committedBuffer.bytes == beforeMix.bytes)

        // Mini-Mixer with Option modifier held
        session.activeMixerScope = .miniMixer
        session.activeMixerMode = .tvStatic
        session.beginPointer(PointerSample(x: 80, y: 60, modifiers: ModifierState(option: true)))
        session.endPointer(PointerSample(x: 80, y: 60, modifiers: ModifierState(option: true)))
        #expect(session.committedBuffer.bytes != beforeMix.bytes)
        session.undo()
        #expect(session.committedBuffer.bytes == beforeMix.bytes)
    }

    @MainActor
    @Test("v1.7.1: MovingVanFloatingSelection.maskedPixelBuffer clears non-masked Magic Wand corners for stamp conversion")
    func v171MovingVanMaskedPixelBufferForStamp() {
        let session = CanvasSession(width: 160, height: 160)
        let purple = RGBAColor(hex: 0x8A2BE2)

        // Draw a solid purple circle on a yellow background so bounding corners contain yellow pixels
        session.committedBuffer.fillAll(with: RGBAColor(hex: 0xFFD500))
        _ = session.committedBuffer.drawDisc(cx: 80, cy: 80, radius: 30, color: purple)

        session.selectTool(.movingVan)
        session.movingVanSelectionMode = .magicWand
        session.beginPointer(PointerSample(x: 80, y: 80))
        guard let floating = session.floatingSelection else {
            Issue.record("Expected Magic Wand floating selection")
            return
        }

        let masked = floating.maskedPixelBuffer()
        #expect(masked.pixel(x: masked.width / 2, y: masked.height / 2) == purple)
        // Top-left corner of the circle's bounding box must be cleared to transparent (.clear), NOT yellow!
        #expect(masked.pixel(x: 0, y: 0).a == 0)

        let stamp = StampItem.fromPixelBuffer(masked, name: "Purple Dot")
        #expect(stamp.pixel(x: 16, y: 16) == purple)
        #expect(stamp.pixel(x: 1, y: 1).a == 0, "Masked circle corners stay transparent in the resulting 32x32 stamp")
    }

    @Test("v1.8.0: KidsArtBundleCodec.exportColoringBookPackPDF generates valid multi-page PDF with cover + all coloring pages")
    func v180ColoringBookPackPDFExport() throws {
        let pdfURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtColoringBook-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: pdfURL) }

        let coloringPages = BackgroundSceneID.scenes(in: .coloringPages)
        #expect(coloringPages.count == 9)

        try KidsArtBundleCodec.exportColoringBookPackPDF(scenes: coloringPages, to: pdfURL)
        guard let provider = CGDataProvider(url: pdfURL as CFURL),
              let doc = CGPDFDocument(provider) else {
            Issue.record("Expected readable multi-page CGPDFDocument")
            return
        }
        // Cover page + 9 coloring pages = 10 pages total!
        #expect(doc.numberOfPages == coloringPages.count + 1)
    }

    @MainActor
    @Test("v1.8.0: CustomAssetPackCodec (.kidstamp) round-trips custom stamps/patterns and protects built-in IDs on import")
    func v180CustomAssetPackRoundTripAndImport() throws {
        let packURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClassroomPack-\(UUID().uuidString).kidstamp")
        defer { try? FileManager.default.removeItem(at: packURL) }

        let sourceSession = CanvasSession(
            width: 120,
            height: 90,
            stampLibrary: StampLibrary(storageURL: nil),
            patternLibrary: PatternLibrary(storageURL: nil)
        )
        var customStamp = StampItem.makeBlank(name: "Star Sticker")
        customStamp.setPixel(x: 16, y: 16, color: RGBAColor(hex: 0xFFD500))
        sourceSession.stampLibrary.saveCustomStamp(customStamp)

        let customPattern = Pattern16x16(id: "custom-pat-stripes", name: "My Stripes", rows: [UInt16](repeating: 0xF0F0, count: 16))
        sourceSession.patternLibrary.saveCustomPattern(customPattern)

        let pack = sourceSession.buildCustomAssetPack(title: "Room 4B Pack")
        #expect(pack.stamps.count == 1)
        #expect(pack.patterns.count == 1)
        try CustomAssetPackCodec.write(pack, to: packURL)

        let decoded = try CustomAssetPackCodec.read(from: packURL)
        #expect(decoded.stamps.count == 1 && decoded.patterns.count == 1)

        // Importing into a fresh session preserves both assets and refuses overwriting built-in IDs!
        let targetSession = CanvasSession(
            width: 120,
            height: 90,
            stampLibrary: StampLibrary(storageURL: nil),
            patternLibrary: PatternLibrary(storageURL: nil)
        )
        let result = targetSession.importCustomAssetPack(decoded)
        #expect(result.stampsImported == 1 && result.patternsImported == 1)
        #expect(targetSession.stampLibrary.stamp(withID: customStamp.id) != nil)
        #expect(targetSession.patternLibrary.patterns.contains(where: { $0.id == customPattern.id }))

        // Attempting to import a stamp/pattern using a built-in ID ("cat") remaps it safely without clobbering "cat"
        let collidingStamp = StampItem(id: "cat", name: "Impostor Cat", category: .myStamps, pixels: customStamp.pixels, isCustom: true)
        let collidingPack = CustomAssetPack(title: "Collision Test", stamps: [collidingStamp], patterns: [])
        _ = targetSession.importCustomAssetPack(collidingPack)
        #expect(targetSession.stampLibrary.stamp(withID: "cat")?.isCustom == false)
    }

    @MainActor
    @Test("v1.8.0: Undo Guy History Peek lists steps and jumpToUndoStep restores exact pixels backward and forward")
    func v180UndoHistoryPeekAndJumpToStep() {
        let session = CanvasSession(width: 120, height: 120)
        let red = RGBAColor(hex: 0xE52521)
        let green = RGBAColor(hex: 0x2ECC40)
        let blue = RGBAColor(hex: 0x0066FF)

        session.selectTool(.rectangle)
        session.shapeFillMode = .solidFill

        session.activeColor = red
        session.beginPointer(PointerSample(x: 10, y: 10))
        session.endPointer(PointerSample(x: 35, y: 35))

        session.activeColor = green
        session.beginPointer(PointerSample(x: 45, y: 45))
        session.endPointer(PointerSample(x: 70, y: 70))

        session.activeColor = blue
        session.beginPointer(PointerSample(x: 80, y: 80))
        session.endPointer(PointerSample(x: 105, y: 105))

        let entries = session.undoHistoryEntries
        #expect(entries.count == 4) // step 0 (Starting Canvas) + 3 shapes
        #expect(entries.last?.isCurrent == true && entries.last?.stepIndex == 3)

        // Jump straight back from step 3 -> step 1 (only red box remains!)
        session.jumpToUndoStep(1)
        #expect(session.committedBuffer.pixel(x: 22, y: 22) == red)
        #expect(session.committedBuffer.pixel(x: 55, y: 55) == .white)
        #expect(session.committedBuffer.pixel(x: 92, y: 92) == .white)
        #expect(session.undoHistoryEntries[1].isCurrent == true)
        #expect(session.undoHistoryEntries[2].isRedo == true && session.undoHistoryEntries[3].isRedo == true)

        // Jump forward to step 3 (all 3 boxes restored!) and clamp out-of-range safely
        session.jumpToUndoStep(999)
        #expect(session.committedBuffer.pixel(x: 22, y: 22) == red)
        #expect(session.committedBuffer.pixel(x: 55, y: 55) == green)
        #expect(session.committedBuffer.pixel(x: 92, y: 92) == blue)

        // Jump to step 0 (clean blank white canvas)
        session.jumpToUndoStep(-5)
        #expect(session.committedBuffer.pixel(x: 22, y: 22) == .white)
    }

    @Test("v1.8.1: exportColoringBookPackPDF rejects empty scenes, creates missing parent dirs, and overwrites atomically")
    func v181ColoringBookPDFEdgeCases() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtPDFHardening-\(UUID().uuidString)", isDirectory: true)
        let nestedURL = root
            .appendingPathComponent("NestedDir", isDirectory: true)
            .appendingPathComponent("Booklet.pdf")
        defer { try? FileManager.default.removeItem(at: root) }

        // Empty scene list must throw cleanly without creating an output file
        var threwEmpty = false
        do {
            try KidsArtBundleCodec.exportColoringBookPackPDF(scenes: [], to: nestedURL)
        } catch {
            threwEmpty = true
        }
        #expect(threwEmpty)
        #expect(!FileManager.default.fileExists(atPath: nestedURL.path))

        // Creates missing NestedDir and writes 1 cover + 2 pages = 3 pages
        try KidsArtBundleCodec.exportColoringBookPackPDF(scenes: [.castle, .treehouseFort], to: nestedURL)
        if let p1 = CGDataProvider(url: nestedURL as CFURL), let d1 = CGPDFDocument(p1) {
            #expect(d1.numberOfPages == 3)
        } else {
            Issue.record("Expected 3-page PDF")
        }

        // Atomic overwrite at the same URL produces 1 cover + 1 page = 2 pages
        try KidsArtBundleCodec.exportColoringBookPackPDF(scenes: [.butterflyGarden], to: nestedURL)
        if let p2 = CGDataProvider(url: nestedURL as CFURL), let d2 = CGPDFDocument(p2) {
            #expect(d2.numberOfPages == 2)
        } else {
            Issue.record("Expected overwritten 2-page PDF")
        }
    }

    @Test("v1.8.1: CustomAssetPackCodec rejects empty/invalid/oversized payloads and caps item count at 256")
    func v181CustomAssetPackErrorAndCapHardening() throws {
        var threwEmpty = false
        do { _ = try CustomAssetPackCodec.encode(CustomAssetPack()) } catch CustomAssetPackError.emptyPack { threwEmpty = true }
        #expect(threwEmpty)

        var threwInvalid = false
        do { _ = try CustomAssetPackCodec.decode(Data("{bad-json".utf8)) } catch CustomAssetPackError.invalidPackFormat { threwInvalid = true }
        #expect(threwInvalid)

        var threwLarge = false
        do {
            let huge = Data(repeating: 0x20, count: CustomAssetPackCodec.maxFileSizeBytes + 1)
            _ = try CustomAssetPackCodec.decode(huge)
        } catch CustomAssetPackError.fileTooLarge {
            threwLarge = true
        }
        #expect(threwLarge)

        // Cap enforcement: 300 patterns encode and decode capped at maxItemsPerCategory (256)
        let manyPatterns = (0..<300).map { i in
            Pattern16x16(id: "custom-cap-\(i)", name: "Pat \(i)", rows: [UInt16](repeating: UInt16(i % 255), count: 16))
        }
        let data = try CustomAssetPackCodec.encode(CustomAssetPack(title: "Big", patterns: manyPatterns))
        let decoded = try CustomAssetPackCodec.decode(data)
        #expect(decoded.patterns.count == CustomAssetPackCodec.maxItemsPerCategory)
    }

    @MainActor
    @Test("v1.8.1: importCustomAssetPack safely skips malformed JSON-decoded stamps and invalid pattern row counts")
    func v181ImportSkipsMalformedAssetsWithoutCrashing() throws {
        // Synthesize JSON containing a stamp with truncated pixel array (only 4 bytes instead of 4096)
        // plus one invalid 3-row pattern and one valid 16-row pattern!
        let malformedJSON = """
        {
          "version": 1,
          "title": "Malformed Pack",
          "createdAt": "2026-12-18T00:00:00Z",
          "stamps": [
            { "id": "bad-stamp", "name": "Broken", "category": "myStamps", "pixels": [255, 0, 0, 255], "isCustom": true }
          ],
          "patterns": [
            { "id": "bad-pat", "name": "Short", "rows": [1, 2, 3] },
            { "id": "good-pat", "name": "Good", "rows": [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16] }
          ]
        }
        """
        let rawDecoder = JSONDecoder()
        rawDecoder.dateDecodingStrategy = .iso8601
        let unvalidatedPack = try rawDecoder.decode(CustomAssetPack.self, from: Data(malformedJSON.utf8))
        #expect(unvalidatedPack.stamps.count == 1 && unvalidatedPack.stamps[0].pixels.count == 4)

        let session = CanvasSession(
            width: 80,
            height: 80,
            stampLibrary: StampLibrary(storageURL: nil),
            patternLibrary: PatternLibrary(storageURL: nil)
        )
        // Must skip the broken stamp and broken pattern without hitting StampItem precondition!
        let imported = session.importCustomAssetPack(unvalidatedPack)
        #expect(imported.stampsImported == 0)
        #expect(imported.patternsImported == 1)
        #expect(session.patternLibrary.patterns.contains(where: { $0.id == "good-pat" }))
    }

    @Test("v1.8.1: TileDeltaUndoStack updates step 0 label after trimming past maxSteps and resets on clear")
    func v181UndoHistoryTrimmedLabelAccuracy() {
        let stack = TileDeltaUndoStack(tileSize: 32, maxSteps: 3)
        let buf = PixelBuffer(width: 64, height: 64, fillColor: .white)
        #expect(stack.historyEntries.first?.label == "Starting Canvas")

        for step in 0..<5 {
            let before = PixelBuffer(copying: buf)
            let dirty = buf.drawDisc(cx: 10 + step * 8, cy: 20, radius: 4, color: RGBAColor(r: UInt8(step * 40), g: 100, b: 200, a: 255))
            stack.recordChange(label: "Step \(step + 1)", dirtyRect: dirty, before: before, after: buf)
        }

        #expect(stack.undoCount == 3)
        #expect(stack.historyEntries.first?.label == "Earlier State (oldest kept)")

        stack.clear()
        #expect(stack.historyEntries.first?.label == "Starting Canvas")
    }

    @MainActor
    @Test("v1.9.0: CanvasSession Leaky Pen dwell drips integrate cleanly into single Undo Guy step")
    func v190SessionLeakyPenDwellDripsAndUndo() {
        let session = CanvasSession(width: 160, height: 240)
        session.selectTool(.wackyBrush)
        session.activeWackyBrush = .leakyPen
        session.activeColor = RGBAColor(hex: 0xE52521)

        var emittedCues: [AudioCueID] = []
        session.onAudioCue = { cue, _ in emittedCues.append(cue) }

        session.beginPointer(PointerSample(x: 80, y: 40))
        #expect(emittedCues.contains(.brushSplatterSquelch))
        for _ in 0..<6 {
            #expect(session.tickActiveStrokeDwell() == true)
        }
        session.endPointer(PointerSample(x: 80, y: 40))

        // After mouseUp, dwell ticks must cleanly stop!
        #expect(session.tickActiveStrokeDwell() == false)
        // A single Undo Guy click removes BOTH the initial dab and all dwell-drip paint!
        session.undo()
        for y in 30..<220 {
            #expect(session.committedBuffer.pixel(x: 80, y: y) == .white)
        }
    }

    @MainActor
    @Test("v1.9.0: CanvasSession pressureScaledWidth and bespoke per-brush audio cues work accurately")
    func v190PressureWidthAndBespokeBrushCues() {
        #expect(CanvasSession.pressureScaledWidth(base: 14, pressure: 1.0) == 14)
        #expect(CanvasSession.pressureScaledWidth(base: 14, pressure: 0.3) < 14)
        #expect(CanvasSession.pressureScaledWidth(base: 14, pressure: 1.6) > 14)

        let session = CanvasSession(width: 160, height: 120)
        session.selectTool(.wackyBrush)
        var lastCue: AudioCueID?
        session.onAudioCue = { cue, _ in lastCue = cue }

        for (brush, expected) in [
            (WackyBrushID.soapBubbles, AudioCueID.brushBubblePop),
            (WackyBrushID.sprayCan, AudioCueID.brushSprayHiss),
            (WackyBrushID.zigZagLightning, AudioCueID.brushZap),
            (WackyBrushID.galaxyStars, AudioCueID.brushSparkleChime)
        ] {
            session.activeWackyBrush = brush
            session.beginPointer(PointerSample(x: 80, y: 60))
            session.endPointer(PointerSample(x: 80, y: 60))
            #expect(lastCue == expected, "Brush \(brush) should emit \(expected)")
        }
    }

    @MainActor
    @Test("v1.10.0: Photo backdrop import, Coloring Page filter, and localized Idea Machine integrate with Undo Guy")
    func v1100PhotoImportColoringFilterAndLocalizedIdeas() {
        let session = CanvasSession(width: 200, height: 150)

        // 1. Localized Idea Machine prompts follow classroomLanguage
        session.classroomLanguage = .spanish
        session.triggerIdeaMachine()
        #expect(IdeaPrompts.spanish.contains(session.currentIdeaPrompt ?? ""))

        session.classroomLanguage = .japanese
        session.triggerIdeaMachine()
        #expect(IdeaPrompts.japanese.contains(session.currentIdeaPrompt ?? ""))

        // 2. Import photo as backdrop, convert to coloring page, and verify Undo Guy steps back cleanly
        let photo = PixelBuffer(width: 120, height: 90, fillColor: RGBAColor(hex: 0x00A8E8))
        _ = photo.drawRectangle(x0: 30, y0: 20, x1: 90, y1: 70, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)

        session.importPhotoBackdrop(photo, asColoringPage: false)
        #expect(session.committedBuffer.pixel(x: 5, y: 5).b > 200)

        session.convertCanvasToColoringPage()
        #expect(session.committedBuffer.pixel(x: 5, y: 5) == .white)
        #expect(session.committedBuffer.pixel(x: 100, y: 75) == .white)

        // Undo Coloring Page filter -> restores blue photo; Undo Photo Import -> restores blank white canvas!
        session.undo()
        #expect(session.committedBuffer.pixel(x: 5, y: 5).b > 200)
        session.undo()
        #expect(session.committedBuffer.pixel(x: 5, y: 5) == .white)
    }

    @Test("v1.10.0: Studio Poster snapshot saves cleanly into ArtworkGalleryStore and loads back with thumbnail")
    func v1100StudioPosterGallerySave() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtStudioPoster-\(UUID().uuidString)", isDirectory: true)
        let galleryDir = root.appendingPathComponent("Gallery", isDirectory: true)
        let autosaveDir = root.appendingPathComponent("Autosave", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let poster = PixelBuffer(width: 800, height: 600, fillColor: RGBAColor(hex: 0x8A2BE2))
        let manifest = KidsArtManifest(width: 800, height: 600)
        let savedURL = try ArtworkGalleryStore.saveToGallery(
            buffer: poster,
            manifest: manifest,
            title: "Puppet Trio Poster",
            galleryDirectory: galleryDir
        )
        let entries = ArtworkGalleryStore.loadEntries(galleryDirectory: galleryDir, autosaveDirectory: autosaveDir)
        #expect(entries.count == 1)
        #expect(entries[0].url.resolvingSymlinksInPath() == savedURL.resolvingSymlinksInPath())
        #expect(entries[0].thumbnailPNGData != nil)
    }

    @MainActor
    @Test("v2.0.0: MetalMixerRunner compiles and executes all 7 GPU compute mixer kernels (standard + Alt)")
    func v200MetalComputeElectricMixers() {
        let runner = MetalMixerRunner()
        let gpuModes: [ElectricMixerMode] = [
            .invert, .pixelate, .kaleidoscopeFold, .swirlVortex,
            .hallOfMirrors, .oceanWave, .colorSwitcheroo
        ]

        let base = PixelBuffer(width: 200, height: 150, fillColor: .white)
        _ = base.drawRectangle(x0: 25, y0: 20, x1: 175, y1: 130, borderWidth: 1, strokeColor: RGBAColor(hex: 0x0066FF), fillMode: .solidFill, pattern: nil)
        _ = base.drawDisc(cx: 75, cy: 60, radius: 24, color: RGBAColor(hex: 0xE52521))
        _ = base.drawRectangle(x0: 110, y0: 80, x1: 145, y1: 110, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)

        for mode in gpuModes {
            guard let kernel = MetalMixerRunner.kernelName(for: mode) else {
                Issue.record("Expected GPU kernel mapping for \(mode)")
                continue
            }
            let stdBuf = PixelBuffer(copying: base)
            let altBuf = PixelBuffer(copying: base)
            if runner.isGPUAvailable {
                #expect(runner.runComputeKernel(named: kernel, on: stdBuf, seed: 42, alternateVariant: false))
                #expect(runner.runComputeKernel(named: kernel, on: altBuf, seed: 42, alternateVariant: true))
            } else {
                _ = runner.applyMegaMixer(mode: mode, to: stdBuf, seed: 42, alternateVariant: false)
                _ = runner.applyMegaMixer(mode: mode, to: altBuf, seed: 42, alternateVariant: true)
            }
            #expect(stdBuf.bytes != base.bytes, "GPU mixer \(mode) should mutate canvas")
            #expect(stdBuf.bytes != altBuf.bytes, "GPU mixer \(mode) Alt should differ from standard")
        }

        // Verify GPU Alt+Invert Neon Chalkboard keeps white paper and black ink distinct!
        let contrastBuf = PixelBuffer(width: 80, height: 80, fillColor: .white)
        _ = contrastBuf.drawRectangle(x0: 20, y0: 20, x1: 60, y1: 60, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
        _ = runner.applyMegaMixer(mode: .invert, to: contrastBuf, seed: 1, alternateVariant: true)
        #expect(contrastBuf.pixel(x: 5, y: 5) != contrastBuf.pixel(x: 40, y: 40))
    }

    @Test("v2.0.0: 100-Step mixed Undo/Redo stress test achieves pixel-exact round-trip back to step 0 and forward to step 100")
    func v200HundredStepUndoRedoStressTest() {
        let stack = TileDeltaUndoStack(tileSize: 64, maxSteps: 100)
        let buffer = PixelBuffer(width: 256, height: 192, fillColor: .white)
        let step0Bytes = buffer.bytes

        var step50Bytes: [UInt8] = []
        let palette = ColorPalette.classic16.colors

        for step in 0..<100 {
            let before = PixelBuffer(copying: buffer)
            let color = palette[step % palette.count]
            let dirty: DirtyRect
            switch step % 5 {
            case 0:
                let x0 = (step * 13) % 200
                let y0 = (step * 17) % 140
                dirty = buffer.drawRectangle(
                    x0: x0, y0: y0, x1: x0 + 36, y1: y0 + 28,
                    borderWidth: 2, strokeColor: color, fillMode: .solidFill, pattern: nil
                )
            case 1:
                var arc = 0.0
                dirty = buffer.drawStrokeSegment(
                    from: (Double((step * 7) % 240), Double((step * 11) % 180)),
                    to: (Double((step * 23 + 40) % 240), Double((step * 19 + 30) % 180)),
                    strokeWidth: 8, color: color, arcDistance: &arc
                )
            case 2:
                dirty = buffer.floodFill(startX: (step * 29) % 256, startY: (step * 31) % 192, fillColor: color)
            case 3:
                buffer.invertColors()
                dirty = buffer.fullRect
            default:
                buffer.flipHorizontal()
                dirty = buffer.fullRect
            }
            stack.recordChange(label: "Stress #\(step + 1)", dirtyRect: dirty, before: before, after: buffer)
            if step == 49 {
                step50Bytes = buffer.bytes
            }
        }

        let step100Bytes = buffer.bytes
        let recordedCount = stack.undoCount
        #expect(recordedCount >= 80, "Stress test should record at least 80 distinct mutating steps")

        // Unwind all steps back to step 0 and assert byte-for-byte identity
        while stack.canUndo {
            _ = stack.undo(into: buffer)
        }
        #expect(buffer.bytes == step0Bytes, "Unwinding all steps must restore exact step 0 pixels")

        // Replay all steps forward to step 100 and assert byte-for-byte identity
        while stack.canRedo {
            _ = stack.redo(into: buffer)
        }
        #expect(buffer.bytes == step100Bytes, "Replaying all steps must restore exact step 100 pixels")
        #expect(!step50Bytes.isEmpty)
    }

    @Test("v2.0.0: .kidart bundle embeds QuickLook/Thumbnail.png <= 512px alongside canvas.png")
    func v200KidArtBundleQuickLookThumbnail() throws {
        let bundleURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("QuickLookArt-\(UUID().uuidString).kidart", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: bundleURL) }

        let canvas = PixelBuffer(width: 1000, height: 750, fillColor: RGBAColor(hex: 0x00A8E8))
        let manifest = KidsArtManifest(width: 1000, height: 750)
        try KidsArtBundleCodec.writeBundle(to: bundleURL, buffer: canvas, manifest: manifest)

        let thumbURL = bundleURL
            .appendingPathComponent(KidsArtBundleCodec.quickLookDirName, isDirectory: true)
            .appendingPathComponent(KidsArtBundleCodec.quickLookThumbnailFilename)
        #expect(FileManager.default.fileExists(atPath: thumbURL.path))
        let thumbData = try Data(contentsOf: thumbURL)
        let thumbBuf = PixelBuffer.fromPNGData(thumbData)
        #expect(thumbBuf != nil && max(thumbBuf?.width ?? 0, thumbBuf?.height ?? 0) <= 512)
    }

    @MainActor
    @Test("v2.0.0 Pre-Launch: GPU MetalMixerRunner matches CPU ElectricMixerEngine within <= 1/255 and reuses cached textures")
    func v200PreLaunchGPUvsCPUParityAndTextureCache() {
        let runner = MetalMixerRunner()
        let base = PixelBuffer(width: 144, height: 108, fillColor: .white)
        _ = base.drawRectangle(x0: 16, y0: 14, x1: 128, y1: 94, borderWidth: 1, strokeColor: RGBAColor(hex: 0x2ECC40), fillMode: .solidFill, pattern: nil)
        _ = base.drawDisc(cx: 54, cy: 48, radius: 20, color: RGBAColor(hex: 0xE52521))
        _ = base.drawRectangle(x0: 76, y0: 54, x1: 112, y1: 82, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)

        for (mode, alt) in [
            (ElectricMixerMode.invert, false),
            (ElectricMixerMode.invert, true),
            (ElectricMixerMode.pixelate, false),
            (ElectricMixerMode.hallOfMirrors, false),
            (ElectricMixerMode.kaleidoscopeFold, false)
        ] {
            let gpuBuf = PixelBuffer(copying: base)
            let cpuBuf = PixelBuffer(copying: base)
            _ = runner.applyMegaMixer(mode: mode, to: gpuBuf, seed: 7, alternateVariant: alt)
            _ = ElectricMixerEngine.apply(mode: mode, to: cpuBuf, seed: 7, alternateVariant: alt)

            var maxDelta = 0
            for i in 0..<gpuBuf.bytes.count {
                let d = abs(Int(gpuBuf.bytes[i]) - Int(cpuBuf.bytes[i]))
                if d > maxDelta { maxDelta = d }
            }
            #expect(maxDelta <= 1, "GPU and CPU output for \(mode) (alt=\(alt)) diverged by \(maxDelta)/255")
        }

        // Verify scratch texture cache resizes cleanly when switching canvas dimensions (4:3 -> 16:9)
        let wide = PixelBuffer(width: 192, height: 108, fillColor: RGBAColor(hex: 0x0066FF))
        _ = runner.applyMegaMixer(mode: .invert, to: wide, seed: 1, alternateVariant: false)
        #expect(wide.pixel(x: 96, y: 54) == RGBAColor(r: 255, g: 153, b: 0, a: 255))
    }

    @MainActor
    @Test("v2.0.0 Pre-Launch: CanvasSession.applyPrecomputedCanvas commits cleanly with Undo Guy rescue")
    func v200PreLaunchApplyPrecomputedCanvasUndo() {
        let session = CanvasSession(width: 160, height: 120)
        let precomputed = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xFF4F9A))

        session.applyPrecomputedCanvas(precomputed, label: "Async Photo", cue: .backgroundChime, banner: "Done!")
        #expect(session.committedBuffer.pixel(x: 80, y: 60) == RGBAColor(hex: 0xFF4F9A))
        #expect(session.lastStatusBanner == "Done!")

        session.undo()
        #expect(session.committedBuffer.pixel(x: 80, y: 60) == .white)
    }

    @MainActor
    @Test("v2.0.0 Pre-Launch: PendingOpenURLStore buffers cold-launch Finder URLs and drains exactly once")
    func v200PreLaunchPendingOpenURLStore() {
        let store = PendingOpenURLStore()
        let url = URL(fileURLWithPath: "/tmp/ColdLaunchTest.kidart")
        #expect(store.drain() == nil)
        store.store(url)
        #expect(store.drain() == url)
        #expect(store.drain() == nil, "Second drain after consuming cold-launch URL must return nil")
    }

    @MainActor
    @Test("Retro 1991 Mode: CanvasSession switches skins cleanly and selects Retro 1991 palette")
    func retro1991SkinToggleSessionState() {
        let session = CanvasSession(width: 160, height: 120)
        let originalSkin = session.workspaceSkin
        defer { session.setWorkspaceSkin(originalSkin) }

        session.setWorkspaceSkin(.retro1991)
        #expect(session.workspaceSkin == .retro1991)
        #expect(session.activePalette.id == ColorPalette.retro1991.id)

        session.toggleWorkspaceSkin()
        #expect(session.workspaceSkin == .modern)
    }
}
