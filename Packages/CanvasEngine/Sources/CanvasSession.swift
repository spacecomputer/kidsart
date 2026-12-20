import Foundation
import KidsArtCore
import Observation
import ProceduralBrushes
import StampKit

/// Central @MainActor canvas controller managing drawing tools, procedural Wacky Brushes,
/// Electric Mixer, Moving Van, Rubber Stamps, Hidden Pictures, theatrical Big Erasers,
/// and 64x64 LZ4 tile-diff Undo Guy history.
@Observable
@MainActor
public final class CanvasSession {
    public internal(set) var committedBuffer: PixelBuffer
    public internal(set) var previewBuffer: PixelBuffer
    public internal(set) var manifest: KidsArtManifest
    public let undoStack: TileDeltaUndoStack
    public let stampLibrary: StampLibrary
    public let patternLibrary: PatternLibrary

    /// Incremented whenever GPU textures need re-upload.
    public internal(set) var canvasRevision: UInt64 = 0
    public internal(set) var previewRevision: UInt64 = 0
    public internal(set) var hasPreviewContent: Bool = false

    // Active Tool & Sub-Options (Milestone 0)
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

    // Milestone 1 Options
    public var activeWackyBrush: WackyBrushID = .soapBubbles
    public var activeMixerScope: ElectricMixerScope = .megaMixer
    public var activeMixerMode: ElectricMixerMode = .scrambleTiles

    public var hiddenPictureModeActive: Bool = false
    public var activeHiddenPicture: HiddenPictureID = .butterfly
    public var activeBigEraserAnimation: BigEraserType?

    public var movingVanSelectionMode: MovingVanSelectionMode = .rectangle
    public var movingVanCopyMode: Bool = false
    public internal(set) var floatingSelection: MovingVanFloatingSelection?

    public var activeStampCategory: StampCategory = .animals
    public var activeStampID: String = "cat"
    public var activeStampSize: StampSizeTier = .normal
    public var flipStampHorizontally: Bool = false

    // Milestone 2 Options (Talking ABC, Typewriter, Sound Art, Backgrounds)
    public var textToolMode: TextToolMode = .talkingAlphabet
    public var activeAlphabetGlyph: String = "A"
    public var activeVoicePreset: VoicePreset = .classic
    public var activeTextFont: TextFontPreset = .rounded
    public var textUsePatternFill: Bool = false
    public var typewriterDraftText: String = ""
    public var typewriterFontSize: Double = 72
    public var typewriterAnchorX: Double = Double(CanvasConstants.defaultWidth) * 0.5
    public var typewriterAnchorY: Double = Double(CanvasConstants.defaultHeight) * 0.5
    public var isTypewriterBoxVisible: Bool = false

    public var activeBackgroundCategory: BackgroundCategory = .coloringPages

    /// Live Sound Art microphone telemetry fed from MicrophoneLevelMonitor.
    public var soundArtLevel: Double = 0
    public var soundArtPitch: Double = 0.5

    /// Optional recorded 44.1 kHz mono WAV voice note attached to this drawing (.kidart).
    public var voiceNoteWAV: Data?

    // Interactive feedback state
    public var currentIdeaPrompt: String?
    public var lastStatusBanner: String?
    public internal(set) var undoGuyMoodCounter: UInt64 = 0
    public internal(set) var lastUndoWasUndo: Bool = true
    /// Optional classic 1991 Kid Pix 1-click Undo Guy toggle mode (click alternates Undo/Redo; ⌘Z always multi-step).
    public var classicUndoGuyToggleMode: Bool = false
    /// When enabled (or while holding Option), Electric Mixer runs alternate variations (Confetti, RGB Static, Solarize, etc.).
    public var electricMixerAlternateMode: Bool = false
    /// Active classroom language for Idea Machine prompts & spoken feedback.
    public var classroomLanguage: ClassroomLanguage = .english

    // Retro 1991 Skin & CRT/Audio Preferences
    private static let skinDefaultsKey = "KidsArt.workspaceSkin"
    private static let backdropDefaultsKey = "KidsArt.retroBackdrop"
    private static let crispPixelsDefaultsKey = "KidsArt.retroCrispPixels"
    private static let loFiAudioDefaultsKey = "KidsArt.retroLoFiAudio"

    public var workspaceSkin: WorkspaceSkin = .modern {
        didSet {
            UserDefaults.standard.set(workspaceSkin.rawValue, forKey: Self.skinDefaultsKey)
        }
    }
    public var retroBackdrop: RetroBackdropStyle = .circuitBoard {
        didSet {
            UserDefaults.standard.set(retroBackdrop.rawValue, forKey: Self.backdropDefaultsKey)
        }
    }
    public var retroCrispPixels: Bool = true {
        didSet {
            UserDefaults.standard.set(retroCrispPixels, forKey: Self.crispPixelsDefaultsKey)
        }
    }
    public var retroLoFiAudio: Bool = false {
        didSet {
            UserDefaults.standard.set(retroLoFiAudio, forKey: Self.loFiAudioDefaultsKey)
        }
    }

    /// Hook called by CanvasSession whenever a tool emits a sound cue.
    public var onAudioCue: ((AudioCueID, Double) -> Void)?
    /// Hook called when Talking Alphabet or Typewriter requests spoken speech.
    public var onSpeakText: ((String, VoicePreset) -> Void)?

    // Transient stroke tracking (shared with internal extensions)
    var snapshotBeforeStroke: PixelBuffer?
    var strokeStartPoint: (x: Double, y: Double)?
    var lastPointerPoint: (x: Double, y: Double)?
    var activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
    var strokeArcDistance: Double = 0
    var activeWackyStroke: WackyBrushStroke?
    var lastStampPoint: (x: Double, y: Double)?
    var strokeSeedCounter: UInt64 = 1

    // Moving Van transient drag state
    var isDraggingFloatingSelection: Bool = false
    var movingVanDragOffset: (dx: Int, dy: Int) = (0, 0)
    var movingVanSourceRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
    var lassoPoints: [(x: Double, y: Double)] = []
    var snapshotBeforeMovingVan: PixelBuffer?

    // Hidden Picture cached backing layer
    var cachedHiddenPictureID: HiddenPictureID?
    var cachedHiddenPictureBuffer: PixelBuffer?

    public init(
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight,
        stampLibrary: StampLibrary = StampLibrary(),
        patternLibrary: PatternLibrary = PatternLibrary()
    ) {
        self.committedBuffer = PixelBuffer(width: width, height: height, fillColor: .white)
        self.previewBuffer = PixelBuffer(width: width, height: height, fillColor: .clear)
        self.manifest = KidsArtManifest(width: width, height: height)
        self.undoStack = TileDeltaUndoStack()
        self.stampLibrary = stampLibrary
        self.patternLibrary = patternLibrary
        self.typewriterAnchorX = Double(width) * 0.5
        self.typewriterAnchorY = Double(height) * 0.5
        if let firstStamp = stampLibrary.stamps(in: .animals).first {
            self.activeStampID = firstStamp.id
        }
        if let rawSkin = UserDefaults.standard.string(forKey: Self.skinDefaultsKey),
           let savedSkin = WorkspaceSkin(rawValue: rawSkin) {
            self.workspaceSkin = savedSkin
        }
        if let rawBackdrop = UserDefaults.standard.string(forKey: Self.backdropDefaultsKey),
           let savedBackdrop = RetroBackdropStyle(rawValue: rawBackdrop) {
            self.retroBackdrop = savedBackdrop
        }
        if UserDefaults.standard.object(forKey: Self.crispPixelsDefaultsKey) != nil {
            self.retroCrispPixels = UserDefaults.standard.bool(forKey: Self.crispPixelsDefaultsKey)
        }
        if UserDefaults.standard.object(forKey: Self.loFiAudioDefaultsKey) != nil {
            self.retroLoFiAudio = UserDefaults.standard.bool(forKey: Self.loFiAudioDefaultsKey)
        }
    }

    public func toggleWorkspaceSkin() {
        setWorkspaceSkin(workspaceSkin == .modern ? .retro1991 : .modern)
    }

    public func setWorkspaceSkin(_ skin: WorkspaceSkin) {
        workspaceSkin = skin
        if skin == .retro1991 {
            selectPalette(id: ColorPalette.retro1991.id)
            lastStatusBanner = "Retro 1991 Skin activated! Welcome back to classic Mac paint!"
        } else {
            lastStatusBanner = "Modern macOS Skin activated."
        }
        onAudioCue?(.toolSelect, 1.0)
    }

    public func selectPalette(id: String) {
        guard let idx = ColorPalette.allPalettes.firstIndex(where: { $0.id == id }) else { return }
        activePaletteIndex = idx
        manifest.paletteID = activePalette.id
    }

    public var activePalette: ColorPalette {
        ColorPalette.allPalettes[activePaletteIndex % ColorPalette.allPalettes.count]
    }

    public var activeStamp: StampItem? {
        stampLibrary.stamp(withID: activeStampID)
            ?? stampLibrary.stamps(in: activeStampCategory).first
            ?? stampLibrary.stamps.first
    }

    public var canUndo: Bool { undoStack.canUndo }
    public var canRedo: Bool { undoStack.canRedo }

    // MARK: - Tool & Color Selection

    public func selectTool(_ tool: ToolID) {
        if activeTool == .movingVan && tool != .movingVan {
            commitFloatingSelectionIfNeeded()
        }
        if activeTool == .talkingText && tool != .talkingText {
            isTypewriterBoxVisible = false
        }
        if activeTool != tool {
            clearPreview()
        }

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
        lastStatusBanner = nil
    }

    public func triggerIdeaMachine() {
        let prompt = IdeaPrompts.randomPrompt(for: classroomLanguage, excluding: currentIdeaPrompt)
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

        if activeTool == .movingVan {
            beginMovingVan(at: sample)
            return
        }

        commitFloatingSelectionIfNeeded()

        snapshotBeforeStroke = PixelBuffer(copying: committedBuffer)
        strokeStartPoint = (sample.x, sample.y)
        lastPointerPoint = (sample.x, sample.y)
        activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        strokeArcDistance = 0
        strokeSeedCounter &+= 1

        switch activeTool {
        case .wackyPencil:
            let pressureWidth = Self.pressureScaledWidth(base: strokeWidth.pixelWidth, pressure: sample.pressure)
            let effectiveWidth = pencilStyle == .soundArt
                ? max(4, Int((6.0 + soundArtLevel * 44.0).rounded()))
                : pressureWidth
            let color: RGBAColor = switch pencilStyle {
            case .rainbow: RGBAColor.fromHue(0)
            case .soundArt: RGBAColor.fromHue(soundArtPitch)
            default: activeColor
            }
            let dirty: DirtyRect = if pencilStyle == .chalk {
                committedBuffer.drawChalkDisc(
                    cx: px,
                    cy: py,
                    radius: max(2, effectiveWidth / 2),
                    color: color
                )
            } else {
                committedBuffer.drawDisc(
                    cx: px,
                    cy: py,
                    radius: effectiveWidth / 2,
                    color: color
                )
            }
            activeStrokeDirtyRect.formUnion(dirty)
            canvasRevision &+= 1
            onAudioCue?(.pencilScratch, 1.0)

        case .wackyBrush:
            var brush = WackyBrushStroke(
                brushID: activeWackyBrush,
                baseColor: activeColor,
                palette: activePalette,
                baseSize: max(8, strokeWidth.pixelWidth * 2),
                seed: strokeSeedCounter &* 0x9E37_79B9
            )
            let dirty = brush.stamp(at: sample, into: committedBuffer)
            activeWackyStroke = brush
            activeStrokeDirtyRect.formUnion(dirty)
            canvasRevision &+= 1
            onAudioCue?(activeWackyBrush.audioCueID, 1.0)

        case .electricMixer:
            let useAlt = electricMixerAlternateMode || sample.modifiers.option
            if activeMixerScope == .megaMixer {
                let dirty = MetalMixerRunner.shared.applyMegaMixer(
                    mode: activeMixerMode,
                    to: committedBuffer,
                    seed: strokeSeedCounter &* 0xBF58_476D,
                    alternateVariant: useAlt
                )
                activeStrokeDirtyRect.formUnion(dirty)
                if let before = snapshotBeforeStroke, !activeStrokeDirtyRect.isEmpty {
                    undoStack.recordChange(
                        label: "Mixer: \(activeMixerMode.displayName)\(useAlt ? " Alt" : "")",
                        dirtyRect: activeStrokeDirtyRect,
                        before: before,
                        after: committedBuffer
                    )
                }
                snapshotBeforeStroke = nil
                strokeStartPoint = nil
                lastPointerPoint = nil
                canvasRevision &+= 1
                onAudioCue?(.mixerWhir, 1.0)
            } else {
                let dirty = ElectricMixerEngine.apply(
                    mode: activeMixerMode,
                    to: committedBuffer,
                    center: (px, py),
                    radius: 64,
                    seed: strokeSeedCounter &* 0xBF58_476D,
                    alternateVariant: useAlt
                )
                activeStrokeDirtyRect.formUnion(dirty)
                canvasRevision &+= 1
                onAudioCue?(.mixerWhir, 0.85)
            }

        case .rubberStamp:
            stampActiveSticker(at: sample)

        case .talkingText:
            handleTalkingTextPointerDown(at: sample)

        case .eraser:
            if hiddenPictureModeActive {
                let dirty = revealHiddenPicture(atX: px, y: py, diameter: eraserSize.pixelDiameter)
                activeStrokeDirtyRect.formUnion(dirty)
            } else {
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
            }
            canvasRevision &+= 1
            onAudioCue?(.eraserScrub, 1.0)

        case .paintCan:
            let dirty: DirtyRect
            switch paintFillMode {
            case .solid:
                dirty = committedBuffer.floodFill(
                    startX: px,
                    startY: py,
                    fillColor: activeColor,
                    pattern: nil
                )
            case .pattern:
                dirty = committedBuffer.floodFill(
                    startX: px,
                    startY: py,
                    fillColor: activeColor,
                    pattern: activePattern
                )
            case .linearGradient:
                dirty = committedBuffer.floodFillGradient(
                    startX: px,
                    startY: py,
                    startColor: activeColor,
                    endColor: activeColor.gradientPartner(),
                    radial: false
                )
            case .radialGradient:
                dirty = committedBuffer.floodFillGradient(
                    startX: px,
                    startY: py,
                    startColor: activeColor,
                    endColor: activeColor.gradientPartner(),
                    radial: true
                )
            }
            activeStrokeDirtyRect.formUnion(dirty)
            if let before = snapshotBeforeStroke, !activeStrokeDirtyRect.isEmpty {
                undoStack.recordChange(
                    label: "Paint Can (\(paintFillMode.displayName))",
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
        if activeTool == .movingVan {
            moveMovingVan(to: sample)
            return
        }

        guard snapshotBeforeStroke != nil,
              let start = strokeStartPoint,
              let prev = lastPointerPoint else { return }

        switch activeTool {
        case .wackyPencil:
            let targetPoint = shiftAxisConstrained(start: start, sample: sample)
            let pressureWidth = Self.pressureScaledWidth(base: strokeWidth.pixelWidth, pressure: sample.pressure)
            let effectiveWidth = pencilStyle == .soundArt
                ? max(4, Int((6.0 + soundArtLevel * 44.0).rounded()))
                : pressureWidth
            let effectiveColor = pencilStyle == .soundArt
                ? RGBAColor.fromHue(soundArtPitch)
                : activeColor
            let dirty = committedBuffer.drawStrokeSegment(
                from: prev,
                to: targetPoint,
                strokeWidth: effectiveWidth,
                color: effectiveColor,
                style: pencilStyle,
                isSquare: false,
                arcDistance: &strokeArcDistance
            )
            activeStrokeDirtyRect.formUnion(dirty)
            lastPointerPoint = targetPoint
            canvasRevision &+= 1
            let speedRatio = min(2.0, max(0.6, sample.velocity / 500.0))
            onAudioCue?(.pencilScratch, speedRatio)

        case .wackyBrush:
            if var brush = activeWackyStroke {
                let dirty = brush.stamp(at: sample, into: committedBuffer)
                activeWackyStroke = brush
                if !dirty.isEmpty {
                    activeStrokeDirtyRect.formUnion(dirty)
                    canvasRevision &+= 1
                    let velIntensity = 0.78 + min(0.65, sample.velocity / 2400.0)
                    onAudioCue?(activeWackyBrush.audioCueID, velIntensity)
                }
            }
            lastPointerPoint = (sample.x, sample.y)

        case .electricMixer where activeMixerScope == .miniMixer:
            let px = Int(sample.x.rounded())
            let py = Int(sample.y.rounded())
            let useAlt = electricMixerAlternateMode || sample.modifiers.option
            strokeSeedCounter &+= 1
            let dirty = ElectricMixerEngine.apply(
                mode: activeMixerMode,
                to: committedBuffer,
                center: (px, py),
                radius: 64,
                seed: strokeSeedCounter &* 0xBF58_476D,
                alternateVariant: useAlt
            )
            activeStrokeDirtyRect.formUnion(dirty)
            lastPointerPoint = (sample.x, sample.y)
            canvasRevision &+= 1
            onAudioCue?(.mixerWhir, 0.8)

        case .rubberStamp:
            let tier = StampSizeTier.resolved(base: activeStampSize, modifiers: sample.modifiers)
            let spacing = Double(tier.pixelSize) * 0.72
            if let last = lastStampPoint, hypot(sample.x - last.x, sample.y - last.y) >= spacing {
                stampActiveSticker(at: sample)
            }
            lastPointerPoint = (sample.x, sample.y)

        case .eraser:
            let targetPoint = shiftAxisConstrained(start: start, sample: sample)
            if hiddenPictureModeActive {
                let dist = hypot(targetPoint.x - prev.x, targetPoint.y - prev.y)
                let steps = max(1, Int(ceil(dist / 6.0)))
                for i in 0...steps {
                    let t = Double(i) / Double(steps)
                    let rx = Int((prev.x + (targetPoint.x - prev.x) * t).rounded())
                    let ry = Int((prev.y + (targetPoint.y - prev.y) * t).rounded())
                    activeStrokeDirtyRect.formUnion(revealHiddenPicture(atX: rx, y: ry, diameter: eraserSize.pixelDiameter))
                }
            } else {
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
            }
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
        if activeTool == .movingVan {
            endMovingVan(at: sample)
            return
        }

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
        activeWackyStroke = nil
        lastStampPoint = nil
        activeStrokeDirtyRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
    }

    /// Advances active post-stroke dwell physics (such as Leaky Pen gravity drips while holding mouse down).
    @discardableResult
    public func tickActiveStrokeDwell() -> Bool {
        guard snapshotBeforeStroke != nil,
              activeTool == .wackyBrush,
              var brush = activeWackyStroke else {
            return false
        }
        let dirty = brush.tickDwellDrip(into: committedBuffer)
        activeWackyStroke = brush
        guard !dirty.isEmpty else { return false }
        activeStrokeDirtyRect.formUnion(dirty)
        canvasRevision &+= 1
        onAudioCue?(.brushSplatterSquelch, 0.72)
        return true
    }

    /// Scales stroke width gently from Force Touch / Apple Pencil pressure while keeping standard mouse (`1.0`) unchanged.
    public static func pressureScaledWidth(base: Int, pressure: Double) -> Int {
        let clamped = max(0.25, min(1.8, pressure))
        if abs(clamped - 1.0) < 0.01 { return base }
        return max(2, Int((Double(base) * (0.55 + clamped * 0.55)).rounded()))
    }

    // MARK: - Undo Guy & Whole-Canvas Transforms

    public func undo() {
        commitFloatingSelectionIfNeeded()
        guard undoStack.undo(into: committedBuffer) != nil else { return }
        lastUndoWasUndo = true
        undoGuyMoodCounter &+= 1
        canvasRevision &+= 1
        onAudioCue?(.undoGuy, 1.0)
    }

    public func redo() {
        commitFloatingSelectionIfNeeded()
        guard undoStack.redo(into: committedBuffer) != nil else { return }
        lastUndoWasUndo = false
        undoGuyMoodCounter &+= 1
        canvasRevision &+= 1
        onAudioCue?(.redoPop, 1.0)
    }

    public var undoHistoryEntries: [UndoHistoryEntry] {
        undoStack.historyEntries
    }

    /// Jumps directly to any step in the 40-step LZ4 Undo/Redo history timeline (0 = starting canvas).
    public func jumpToUndoStep(_ targetStep: Int) {
        commitFloatingSelectionIfNeeded()
        let maxStep = undoStack.undoCount + undoStack.redoCount
        let clamped = max(0, min(maxStep, targetStep))
        let current = undoStack.undoCount
        guard clamped != current else { return }

        if clamped < current {
            for _ in 0..<(current - clamped) {
                _ = undoStack.undo(into: committedBuffer)
            }
            lastUndoWasUndo = true
            onAudioCue?(.undoGuy, 1.0)
        } else {
            for _ in 0..<(clamped - current) {
                _ = undoStack.redo(into: committedBuffer)
            }
            lastUndoWasUndo = false
            onAudioCue?(.redoPop, 1.0)
        }
        undoGuyMoodCounter &+= 1
        canvasRevision &+= 1
    }

    /// Handles clicking the Undo Guy dock character:
    /// - Shift-click always Redoes when available.
    /// - In Classic 1-Click Toggle Mode, repeated clicks alternate Undo ↔ Redo (1991 Kid Pix safety net).
    /// - In Modern Multi-Step Mode (default), clicks step backward through all 40 Undo levels.
    public func handleUndoGuyClick(shiftHeld: Bool) {
        if shiftHeld, canRedo {
            redo()
            return
        }
        if classicUndoGuyToggleMode {
            if lastUndoWasUndo && canRedo {
                redo()
            } else if canUndo {
                undo()
            } else if canRedo {
                redo()
            }
            return
        }
        if canUndo {
            undo()
        } else if canRedo {
            redo()
        }
    }

    public func clearCanvas() {
        performWholeCanvasTransform(label: "Clear Canvas", cue: .clearPop) {
            committedBuffer.fillAll(with: .white)
        }
    }

    public func flipHorizontal() {
        performWholeCanvasTransform(label: "Flip Horizontal", cue: .toolSelect) {
            committedBuffer.flipHorizontal()
        }
    }

    public func flipVertical() {
        performWholeCanvasTransform(label: "Flip Vertical", cue: .toolSelect) {
            committedBuffer.flipVertical()
        }
    }

    public func rotate90Clockwise() {
        performWholeCanvasTransform(label: "Rotate 90° CW", cue: .toolSelect) {
            committedBuffer.rotate90(clockwise: true)
        }
    }

    public func rotate90CounterClockwise() {
        performWholeCanvasTransform(label: "Rotate 90° CCW", cue: .toolSelect) {
            committedBuffer.rotate90(clockwise: false)
        }
    }

    public func invertColors() {
        performWholeCanvasTransform(label: "Invert Colors", cue: .clearPop) {
            committedBuffer.invertColors()
        }
    }

    /// Commits a precomputed canvas-sized `PixelBuffer` (e.g., from background photo scaling / Sobel filtering)
    /// in one Undo Guy step without blocking `@MainActor`.
    public func applyPrecomputedCanvas(
        _ precomputed: PixelBuffer,
        label: String,
        cue: AudioCueID = .backgroundChime,
        banner: String? = nil
    ) {
        let fitted = (precomputed.width == committedBuffer.width && precomputed.height == committedBuffer.height)
            ? precomputed
            : precomputed.scaledToFill(width: committedBuffer.width, height: committedBuffer.height)
        performWholeCanvasTransform(label: label, cue: cue) {
            committedBuffer.writeTile(
                x: 0,
                y: 0,
                tileWidth: committedBuffer.width,
                tileHeight: committedBuffer.height,
                data: fitted.bytes
            )
        }
        if let banner {
            lastStatusBanner = banner
        }
    }

    /// Imports an external photo scaled cleanly onto the canvas, optionally converting it into a coloring page.
    public func importPhotoBackdrop(_ photo: PixelBuffer, asColoringPage: Bool) {
        let fitted = photo.scaledToFill(width: committedBuffer.width, height: committedBuffer.height)
        let finalBuffer = asColoringPage ? fitted.toColoringPageLineArt() : fitted
        applyPrecomputedCanvas(
            finalBuffer,
            label: asColoringPage ? "Photo Coloring Page" : "Photo Backdrop",
            cue: .backgroundChime,
            banner: asColoringPage
                ? "Converted photo into a Paint-Can Coloring Page!"
                : "Loaded photo onto your canvas!"
        )
    }

    /// Applies the Sobel edge-detection line-art filter to turn the current canvas into a coloring page.
    public func convertCanvasToColoringPage() {
        let lineArt = committedBuffer.toColoringPageLineArt()
        applyPrecomputedCanvas(
            lineArt,
            label: "Coloring Page Filter",
            cue: .mixerWhir,
            banner: "Turned canvas into a Paint-Can Coloring Page!"
        )
    }

    private func performWholeCanvasTransform(
        label: String,
        cue: AudioCueID,
        mutate: () -> Void
    ) {
        commitFloatingSelectionIfNeeded()
        let before = PixelBuffer(copying: committedBuffer)
        mutate()
        undoStack.recordChange(
            label: label,
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(cue, 1.0)
    }

    private func shiftAxisConstrained(
        start: (x: Double, y: Double),
        sample: PointerSample
    ) -> (x: Double, y: Double) {
        guard sample.modifiers.shift else { return (sample.x, sample.y) }
        let dx = abs(sample.x - start.x)
        let dy = abs(sample.y - start.y)
        return dx >= dy ? (sample.x, start.y) : (start.x, sample.y)
    }

    // MARK: - Document Load / Save

    public func load(buffer: PixelBuffer, manifest: KidsArtManifest, voiceNoteWAV: Data? = nil) {
        commitFloatingSelectionIfNeeded()
        self.committedBuffer = buffer
        self.previewBuffer = PixelBuffer(width: buffer.width, height: buffer.height, fillColor: .clear)
        self.manifest = manifest
        self.voiceNoteWAV = voiceNoteWAV
        self.undoStack.clear()
        self.cachedHiddenPictureBuffer = nil
        if let idx = ColorPalette.allPalettes.firstIndex(where: { $0.id == manifest.paletteID }) {
            self.activePaletteIndex = idx
        }
        self.canvasRevision &+= 1
        self.previewRevision &+= 1
    }

    public func resetNewDocument(preset: CanvasAspectPreset = .classic4x3) {
        commitFloatingSelectionIfNeeded()
        self.committedBuffer = PixelBuffer(
            width: preset.width,
            height: preset.height,
            fillColor: .white
        )
        self.previewBuffer = PixelBuffer(
            width: preset.width,
            height: preset.height,
            fillColor: .clear
        )
        self.manifest = KidsArtManifest(width: preset.width, height: preset.height, paletteID: activePalette.id)
        self.voiceNoteWAV = nil
        self.typewriterAnchorX = Double(preset.width) * 0.5
        self.typewriterAnchorY = Double(preset.height) * 0.5
        self.undoStack.clear()
        self.cachedHiddenPictureBuffer = nil
        self.canvasRevision &+= 1
        self.previewRevision &+= 1
        self.lastStatusBanner = preset == .widescreen16x9
            ? "New Widescreen 16:9 Canvas (1920×1080)!"
            : nil
    }
}

/// Buffers Finder double-clicked URLs received before SwiftUI mounts `KidsArtWorkspaceView` on cold launch.
@MainActor
public final class PendingOpenURLStore {
    public static let shared = PendingOpenURLStore()
    private var pendingURL: URL?

    public init() {}

    public func store(_ url: URL) {
        pendingURL = url
    }

    public func drain() -> URL? {
        defer { pendingURL = nil }
        return pendingURL
    }
}
