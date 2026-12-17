import Foundation
import KidsArtCore
import Observation

/// Central @MainActor canvas controller managing drawing tools, live shape preview,
/// tile-diff Undo Guy history, color palettes, and audio event emission.
@Observable
@MainActor
public final class CanvasSession {
    public private(set) var committedBuffer: PixelBuffer
    public private(set) var previewBuffer: PixelBuffer
    public private(set) var manifest: KidsArtManifest
    public let undoStack: TileDeltaUndoStack

    /// Incremented whenever GPU textures need re-upload.
    public private(set) var canvasRevision: UInt64 = 0
    public private(set) var previewRevision: UInt64 = 0
    public private(set) var hasPreviewContent: Bool = false

    // Active Tool & Sub-Options
    public var activeTool: ToolID = .wackyPencil
    public var eyedropperActive: Bool = false
    public var helpModeActive: Bool = false

    public var activeColor: RGBAColor = ColorPalette.classic16.colors[2] // Bright Red
    public var activePaletteIndex: Int = 0
    public var activeColorIndex: Int = 2

    public var pencilStyle: PencilStyle = .solid
    public var strokeWidth: StrokeWidthPreset = .medium
    public var shapeFillMode: ShapeFillMode = .outline
    public var paintFillMode: PaintFillMode = .solid
    public var activePattern: Pattern16x16 = Pattern16x16.builtInPatterns[0]
    public var eraserShape: EraserShape = .square
    public var eraserSize: EraserSizePreset = .medium
    public var useCrispNearestSampling: Bool = false

    // Interactive feedback state
    public var currentIdeaPrompt: String?
    public var lastStatusBanner: String?
    public private(set) var undoGuyMoodCounter: UInt64 = 0
    public private(set) var lastUndoWasUndo: Bool = true

    /// Hook called by CanvasSession whenever a tool emits a sound cue.
    public var onAudioCue: ((AudioCueID, Double) -> Void)?

    // Transient stroke tracking
    private var snapshotBeforeStroke: PixelBuffer?
    private var strokeStartPoint: (x: Double, y: Double)?
    private var lastPointerPoint: (x: Double, y: Double)?
    private var activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
    private var strokeArcDistance: Double = 0

    public init(
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight
    ) {
        self.committedBuffer = PixelBuffer(width: width, height: height, fillColor: .white)
        self.previewBuffer = PixelBuffer(width: width, height: height, fillColor: .clear)
        self.manifest = KidsArtManifest(width: width, height: height)
        self.undoStack = TileDeltaUndoStack()
    }

    public var activePalette: ColorPalette {
        ColorPalette.allPalettes[activePaletteIndex % ColorPalette.allPalettes.count]
    }

    public var canUndo: Bool { undoStack.canUndo }
    public var canRedo: Bool { undoStack.canRedo }

    // MARK: - Tool & Color Selection

    public func selectTool(_ tool: ToolID) {
        if tool == .help {
            helpModeActive.toggle()
            eyedropperActive = false
            onAudioCue?(.toolSelect, 1.0)
            lastStatusBanner = helpModeActive
                ? "Help Mode ON: Click any tool to hear what it does!"
                : nil
            return
        }

        if helpModeActive {
            lastStatusBanner = tool.spokenHelpText
            onAudioCue?(.ideaChime, 1.0)
            helpModeActive = false
            return
        }

        if tool == .ideaMachine {
            triggerIdeaMachine()
            return
        }

        eyedropperActive = false
        activeTool = tool
        onAudioCue?(.toolSelect, 1.0)
        if !tool.isAvailableInMilestone0 {
            lastStatusBanner = "\(tool.displayName) arrives in Milestone 1/2!"
        } else {
            lastStatusBanner = nil
        }
    }

    public func triggerIdeaMachine() {
        let prompt = IdeaPrompts.randomPrompt(excluding: currentIdeaPrompt)
        currentIdeaPrompt = prompt
        lastStatusBanner = prompt
        onAudioCue?(.ideaChime, 1.0)
    }

    public func selectColor(at index: Int) {
        let colors = activePalette.colors
        guard colors.indices.contains(index) else { return }
        activeColorIndex = index
        activeColor = colors[index]
        eyedropperActive = false
        onAudioCue?(.colorPick, 1.0)
    }

    public func cyclePalette(forward: Bool = true) {
        let count = ColorPalette.allPalettes.count
        if forward {
            activePaletteIndex = (activePaletteIndex + 1) % count
        } else {
            activePaletteIndex = (activePaletteIndex - 1 + count) % count
        }
        let colors = activePalette.colors
        if activeColorIndex < colors.count {
            activeColor = colors[activeColorIndex]
        } else if let first = colors.first {
            activeColorIndex = 0
            activeColor = first
        }
        lastStatusBanner = "Palette: \(activePalette.name)"
        onAudioCue?(.colorPick, 1.0)
    }

    public func nextColor() {
        let count = activePalette.colors.count
        guard count > 0 else { return }
        selectColor(at: (activeColorIndex + 1) % count)
    }

    public func randomColor() {
        let count = activePalette.colors.count
        guard count > 1 else { return }
        var next = Int.random(in: 0..<count)
        if next == activeColorIndex {
            next = (next + 1) % count
        }
        selectColor(at: next)
    }

    // MARK: - Pointer Drawing Pipeline

    public func beginPointer(_ sample: PointerSample) {
        let px = Int(sample.x.rounded())
        let py = Int(sample.y.rounded())

        if eyedropperActive {
            let sampled = committedBuffer.pixel(x: px, y: py)
            if sampled.a > 0 {
                activeColor = sampled
            }
            eyedropperActive = false
            onAudioCue?(.colorPick, 1.0)
            return
        }

        guard activeTool.isCanvasDrawingTool else { return }

        snapshotBeforeStroke = PixelBuffer(copying: committedBuffer)
        strokeStartPoint = (sample.x, sample.y)
        lastPointerPoint = (sample.x, sample.y)
        activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        strokeArcDistance = 0

        switch activeTool {
        case .wackyPencil:
            let color = pencilStyle == .rainbow ? RGBAColor.fromHue(0) : activeColor
            let dirty = committedBuffer.drawDisc(
                cx: px,
                cy: py,
                radius: strokeWidth.pixelWidth / 2,
                color: color
            )
            activeStrokeDirtyRect.formUnion(dirty)
            canvasRevision &+= 1
            onAudioCue?(.pencilScratch, 1.0)

        case .eraser:
            let dirty: DirtyRect = switch eraserShape {
            case .square:
                committedBuffer.drawSquareBrush(
                    cx: px,
                    cy: py,
                    size: eraserSize.pixelDiameter,
                    color: .white
                )
            case .circle:
                committedBuffer.drawDisc(
                    cx: px,
                    cy: py,
                    radius: eraserSize.pixelDiameter / 2,
                    color: .white
                )
            }
            activeStrokeDirtyRect.formUnion(dirty)
            canvasRevision &+= 1
            onAudioCue?(.eraserScrub, 1.0)

        case .paintCan:
            let pattern: Pattern16x16? = paintFillMode == .pattern ? activePattern : nil
            let dirty = committedBuffer.floodFill(
                startX: px,
                startY: py,
                fillColor: activeColor,
                pattern: pattern
            )
            activeStrokeDirtyRect.formUnion(dirty)
            if let before = snapshotBeforeStroke, !activeStrokeDirtyRect.isEmpty {
                undoStack.recordChange(
                    label: "Paint Can",
                    dirtyRect: activeStrokeDirtyRect,
                    before: before,
                    after: committedBuffer
                )
            }
            snapshotBeforeStroke = nil
            strokeStartPoint = nil
            lastPointerPoint = nil
            canvasRevision &+= 1
            onAudioCue?(.paintSplash, 1.0)

        case .line, .rectangle, .oval:
            renderShapePreview(to: sample)
            onAudioCue?(.shapeDrag, 1.0)

        default:
            break
        }
    }

    public func movePointer(_ sample: PointerSample) {
        guard snapshotBeforeStroke != nil,
              let start = strokeStartPoint,
              let prev = lastPointerPoint else { return }

        switch activeTool {
        case .wackyPencil:
            let targetPoint: (x: Double, y: Double)
            if sample.modifiers.shift {
                let dx = abs(sample.x - start.x)
                let dy = abs(sample.y - start.y)
                targetPoint = dx >= dy ? (sample.x, start.y) : (start.x, sample.y)
            } else {
                targetPoint = (sample.x, sample.y)
            }
            let dirty = committedBuffer.drawStrokeSegment(
                from: prev,
                to: targetPoint,
                strokeWidth: strokeWidth.pixelWidth,
                color: activeColor,
                style: pencilStyle,
                isSquare: false,
                arcDistance: &strokeArcDistance
            )
            activeStrokeDirtyRect.formUnion(dirty)
            lastPointerPoint = targetPoint
            canvasRevision &+= 1
            let speedRatio = min(2.0, max(0.6, sample.velocity / 500.0))
            onAudioCue?(.pencilScratch, speedRatio)

        case .eraser:
            let targetPoint: (x: Double, y: Double)
            if sample.modifiers.shift {
                let dx = abs(sample.x - start.x)
                let dy = abs(sample.y - start.y)
                targetPoint = dx >= dy ? (sample.x, start.y) : (start.x, sample.y)
            } else {
                targetPoint = (sample.x, sample.y)
            }
            var dummyArc = 0.0
            let dirty = committedBuffer.drawStrokeSegment(
                from: prev,
                to: targetPoint,
                strokeWidth: eraserSize.pixelDiameter,
                color: .white,
                style: .solid,
                isSquare: eraserShape == .square,
                arcDistance: &dummyArc
            )
            activeStrokeDirtyRect.formUnion(dirty)
            lastPointerPoint = targetPoint
            canvasRevision &+= 1
            onAudioCue?(.eraserScrub, 1.0)

        case .line, .rectangle, .oval:
            renderShapePreview(to: sample)
            lastPointerPoint = (sample.x, sample.y)

        default:
            break
        }
    }

    public func endPointer(_ sample: PointerSample) {
        guard let before = snapshotBeforeStroke else { return }

        if activeTool == .line || activeTool == .rectangle || activeTool == .oval {
            clearPreview()
            let dirty = drawActiveShape(into: committedBuffer, to: sample)
            activeStrokeDirtyRect.formUnion(dirty)
            canvasRevision &+= 1
            onAudioCue?(.shapeCommit, 1.0)
        }

        if !activeStrokeDirtyRect.isEmpty {
            undoStack.recordChange(
                label: activeTool.displayName,
                dirtyRect: activeStrokeDirtyRect,
                before: before,
                after: committedBuffer
            )
        }

        snapshotBeforeStroke = nil
        strokeStartPoint = nil
        lastPointerPoint = nil
        activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
    }

    // MARK: - Shape Helpers

    private func renderShapePreview(to sample: PointerSample) {
        previewBuffer.fillAll(with: .clear)
        _ = drawActiveShape(into: previewBuffer, to: sample)
        hasPreviewContent = true
        previewRevision &+= 1
    }

    private func clearPreview() {
        if hasPreviewContent {
            previewBuffer.fillAll(with: .clear)
            hasPreviewContent = false
            previewRevision &+= 1
        }
    }

    private func constrainedEndPoint(
        start: (x: Double, y: Double),
        end: (x: Double, y: Double),
        shiftHeld: Bool,
        isLine: Bool
    ) -> (x: Double, y: Double) {
        guard shiftHeld else { return end }
        let dx = end.x - start.x
        let dy = end.y - start.y
        if isLine {
            let angle = atan2(dy, dx)
            let snap = (angle / (Double.pi / 4.0)).rounded() * (Double.pi / 4.0)
            let len = hypot(dx, dy)
            return (start.x + cos(snap) * len, start.y + sin(snap) * len)
        } else {
            let side = max(abs(dx), abs(dy))
            let sx = dx >= 0 ? side : -side
            let sy = dy >= 0 ? side : -side
            return (start.x + sx, start.y + sy)
        }
    }

    private func drawActiveShape(into buffer: PixelBuffer, to sample: PointerSample) -> DirtyRect {
        guard let start = strokeStartPoint else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
        let end = constrainedEndPoint(
            start: start,
            end: (sample.x, sample.y),
            shiftHeld: sample.modifiers.shift,
            isLine: activeTool == .line
        )
        let pattern: Pattern16x16? = shapeFillMode == .patternFill ? activePattern : nil

        switch activeTool {
        case .line:
            var arc = 0.0
            return buffer.drawStrokeSegment(
                from: start,
                to: end,
                strokeWidth: strokeWidth.pixelWidth,
                color: activeColor,
                style: .solid,
                isSquare: false,
                arcDistance: &arc
            )

        case .rectangle:
            return buffer.drawRectangle(
                x0: Int(start.x.rounded()),
                y0: Int(start.y.rounded()),
                x1: Int(end.x.rounded()),
                y1: Int(end.y.rounded()),
                borderWidth: strokeWidth.pixelWidth,
                strokeColor: activeColor,
                fillMode: shapeFillMode,
                pattern: pattern
            )

        case .oval:
            return buffer.drawOval(
                x0: Int(start.x.rounded()),
                y0: Int(start.y.rounded()),
                x1: Int(end.x.rounded()),
                y1: Int(end.y.rounded()),
                borderWidth: strokeWidth.pixelWidth,
                strokeColor: activeColor,
                fillMode: shapeFillMode,
                pattern: pattern
            )

        default:
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
    }

    // MARK: - Undo Guy & Whole-Canvas Transforms

    public func undo() {
        guard undoStack.undo(into: committedBuffer) != nil else { return }
        lastUndoWasUndo = true
        undoGuyMoodCounter &+= 1
        canvasRevision &+= 1
        onAudioCue?(.undoGuy, 1.0)
    }

    public func redo() {
        guard undoStack.redo(into: committedBuffer) != nil else { return }
        lastUndoWasUndo = false
        undoGuyMoodCounter &+= 1
        canvasRevision &+= 1
        onAudioCue?(.redoPop, 1.0)
    }

    public func clearCanvas() {
        let before = PixelBuffer(copying: committedBuffer)
        committedBuffer.fillAll(with: .white)
        undoStack.recordChange(
            label: "Clear Canvas",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(.clearPop, 1.0)
    }

    public func flipHorizontal() {
        let before = PixelBuffer(copying: committedBuffer)
        committedBuffer.flipHorizontal()
        undoStack.recordChange(
            label: "Flip Horizontal",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(.toolSelect, 1.0)
    }

    public func flipVertical() {
        let before = PixelBuffer(copying: committedBuffer)
        committedBuffer.flipVertical()
        undoStack.recordChange(
            label: "Flip Vertical",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(.toolSelect, 1.0)
    }

    public func invertColors() {
        let before = PixelBuffer(copying: committedBuffer)
        committedBuffer.invertColors()
        undoStack.recordChange(
            label: "Invert Colors",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(.clearPop, 1.0)
    }

    // MARK: - Document Load / Save

    public func load(buffer: PixelBuffer, manifest: KidsArtManifest) {
        self.committedBuffer = buffer
        self.previewBuffer = PixelBuffer(width: buffer.width, height: buffer.height, fillColor: .clear)
        self.manifest = manifest
        self.undoStack.clear()
        if let idx = ColorPalette.allPalettes.firstIndex(where: { $0.id == manifest.paletteID }) {
            self.activePaletteIndex = idx
        }
        self.canvasRevision &+= 1
        self.previewRevision &+= 1
    }

    public func resetNewDocument() {
        self.committedBuffer = PixelBuffer(
            width: CanvasConstants.defaultWidth,
            height: CanvasConstants.defaultHeight,
            fillColor: .white
        )
        self.previewBuffer = PixelBuffer(
            width: CanvasConstants.defaultWidth,
            height: CanvasConstants.defaultHeight,
            fillColor: .clear
        )
        self.manifest = KidsArtManifest(paletteID: activePalette.id)
        self.undoStack.clear()
        self.canvasRevision &+= 1
        self.previewRevision &+= 1
    }
}
