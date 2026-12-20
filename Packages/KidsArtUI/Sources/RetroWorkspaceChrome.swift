import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import StampKit
import SwiftUI

// MARK: - Retro 1991 Classic Top Header Strip

public struct RetroHeaderStrip: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    @Binding public var workspaceMode: WorkspaceMode
    public let isSmallKidsMode: Bool
    public let onExitSmallKidsMode: () -> Void
    public let onToggleSmallKidsMode: () -> Void
    public let onOpenGallery: () -> Void
    public let onOpenBundle: () -> Void
    public let onSaveBundle: () -> Void
    public let onExportPNG: () -> Void
    public let onPrint: () -> Void
    public let onClear: () -> Void
    public let onOpenStampEditor: () -> Void
    public let onOpenPatternEditor: () -> Void
    public let onOpenVoiceNote: () -> Void

    private static let clockFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "h:mm a"
        return df
    }()

    public init(
        session: CanvasSession,
        audioEngine: KidsArtAudioEngine,
        workspaceMode: Binding<WorkspaceMode>,
        isSmallKidsMode: Bool,
        onExitSmallKidsMode: @escaping () -> Void,
        onToggleSmallKidsMode: @escaping () -> Void,
        onOpenGallery: @escaping () -> Void,
        onOpenBundle: @escaping () -> Void,
        onSaveBundle: @escaping () -> Void,
        onExportPNG: @escaping () -> Void,
        onPrint: @escaping () -> Void,
        onClear: @escaping () -> Void,
        onOpenStampEditor: @escaping () -> Void,
        onOpenPatternEditor: @escaping () -> Void,
        onOpenVoiceNote: @escaping () -> Void
    ) {
        self.session = session
        self.audioEngine = audioEngine
        self._workspaceMode = workspaceMode
        self.isSmallKidsMode = isSmallKidsMode
        self.onExitSmallKidsMode = onExitSmallKidsMode
        self.onToggleSmallKidsMode = onToggleSmallKidsMode
        self.onOpenGallery = onOpenGallery
        self.onOpenBundle = onOpenBundle
        self.onSaveBundle = onSaveBundle
        self.onExportPNG = onExportPNG
        self.onPrint = onPrint
        self.onClear = onClear
        self.onOpenStampEditor = onOpenStampEditor
        self.onOpenPatternEditor = onOpenPatternEditor
        self.onOpenVoiceNote = onOpenVoiceNote
    }

    public var body: some View {
        HStack(spacing: 12) {
            // Classic pixel art icon badge on far left
            RetroPixelSpriteView(rows: RetroPixelSprites.pencil, isSelected: false)
                .frame(width: 18, height: 18)

            if !isSmallKidsMode {
                Menu("File") {
                    Button("Artwork Gallery…", action: onOpenGallery)
                    Divider()
                    Button("Open Drawing…", action: onOpenBundle)
                    Button("Save Drawing…", action: onSaveBundle)
                    Button("Export PNG…", action: onExportPNG)
                    Button("Print…", action: onPrint)
                    Divider()
                    Button("Clear Canvas", role: .destructive, action: onClear)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)

                Menu("Edit") {
                    Button("Undo") { session.undo() }
                        .disabled(!session.canUndo)
                    Button("Redo") { session.redo() }
                        .disabled(!session.canRedo)
                    Divider()
                    Button("Flip Horizontal") { session.flipHorizontal() }
                    Button("Flip Vertical") { session.flipVertical() }
                    Button("Rotate 90° Clockwise") { session.rotate90Clockwise() }
                    Button("Rotate 90° Counter-Clockwise") { session.rotate90CounterClockwise() }
                    Button("Invert Colors") { session.invertColors() }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)

                Menu("Goodies") {
                    Button("Idea Machine!") {
                        session.triggerIdeaMachine()
                        if let prompt = session.currentIdeaPrompt {
                            audioEngine.speak(prompt)
                        }
                    }
                    Button("Backgrounds & Coloring Pages") {
                        workspaceMode = .paint
                        session.selectTool(.backgrounds)
                    }
                    Button("Stamp Editor…", action: onOpenStampEditor)
                    Button("16×16 Pattern Editor…", action: onOpenPatternEditor)
                    Button("Record Voice Note…", action: onOpenVoiceNote)
                    Divider()
                    Button("Next Color Palette") { session.cyclePalette(forward: true) }
                    Button("Small Kids Mode", action: onToggleSmallKidsMode)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)

                Menu("Switcheroo") {
                    ForEach(WorkspaceMode.allCases) { mode in
                        Button {
                            workspaceMode = mode
                            audioEngine.playCue(.toolSelect)
                        } label: {
                            if workspaceMode == mode {
                                Label(mode.displayName, systemImage: "checkmark")
                            } else {
                                Text(mode.displayName)
                            }
                        }
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)

                Menu("Retro") {
                    Section("Desktop Backdrop") {
                        ForEach(RetroBackdropStyle.allCases) { style in
                            Button {
                                session.retroBackdrop = style
                                audioEngine.playCue(.toolSelect)
                            } label: {
                                if session.retroBackdrop == style {
                                    Label(style.displayName, systemImage: "checkmark")
                                } else {
                                    Text(style.displayName)
                                }
                            }
                        }
                    }
                    Divider()
                    Toggle("Crisp Nearest Pixels", isOn: Binding(
                        get: { session.retroCrispPixels },
                        set: { session.retroCrispPixels = $0 }
                    ))
                    Toggle("Lo-Fi 11 kHz Retro Sound", isOn: Binding(
                        get: { session.retroLoFiAudio },
                        set: {
                            session.retroLoFiAudio = $0
                            audioEngine.isRetroLoFiAudioEnabled = $0
                            audioEngine.playCue(.toolSelect)
                        }
                    ))
                    Toggle("Mute Sound", isOn: Binding(
                        get: { audioEngine.isMuted },
                        set: { audioEngine.isMuted = $0 }
                    ))
                    Divider()
                    Button("Return to Modern macOS Skin") {
                        session.setWorkspaceSkin(.modern)
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)
            } else {
                Text("KidsArt 1991")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
            }

            if workspaceMode != .paint && !isSmallKidsMode {
                Button {
                    workspaceMode = .paint
                    audioEngine.playCue(.toolSelect)
                } label: {
                    Text("◀ Paint")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.11, green: 0.17, blue: 0.56))
                        .foregroundStyle(.white)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Return to Paint Canvas (⌘1)")

                Text("[\(workspaceMode.displayName)]")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
            }

            Spacer()

            if isSmallKidsMode {
                SmallKidsExitGatePill(onUnlock: onExitSmallKidsMode)
            } else {
                Button {
                    session.setWorkspaceSkin(.modern)
                } label: {
                    Text("Modern UI")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .help("Switch back to Modern macOS Skin (⇧⌘R)")
            }

            // Live classic 12-hour digital clock
            TimelineView(.periodic(from: .now, by: 15)) { context in
                Text(Self.clockFormatter.string(from: context.date))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
            }

            // Classic '?' Help balloon toggle
            Button {
                session.selectTool(.help)
                if let banner = session.lastStatusBanner {
                    audioEngine.speak(banner)
                }
            } label: {
                RetroPixelSpriteView(
                    rows: RetroPixelSprites.helpQuestion,
                    isSelected: session.helpModeActive
                )
                .frame(width: 16, height: 16)
                .padding(2)
                .background(session.helpModeActive ? Color(red: 0.11, green: 0.17, blue: 0.56) : Color.white)
                .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .help("Talking Help Mode")
        }
        .padding(.horizontal, 8)
        .frame(height: 28)
        .background(Color.white)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black)
                .frame(height: 2)
        }
    }
}

// MARK: - Retro 1991 Single-Column Left Tool Rail + Vertical Color Strip

public struct RetroLeftToolRail: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    @State private var showUndoHistoryPopover = false

    private static let classicRailTools: [ToolID] = [
        .wackyPencil,
        .line,
        .rectangle,
        .oval,
        .wackyBrush,
        .electricMixer,
        .paintCan,
        .eraser,
        .talkingText,
        .rubberStamp,
        .movingVan
    ]

    public init(session: CanvasSession, audioEngine: KidsArtAudioEngine) {
        self.session = session
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Classic single-column tool cells
            VStack(spacing: 0) {
                ForEach(Self.classicRailTools) { tool in
                    let selected = session.activeTool == tool && !session.eyedropperActive
                    Button {
                        let prev = session.lastStatusBanner
                        session.selectTool(tool)
                        if let banner = session.lastStatusBanner, banner != prev {
                            audioEngine.speak(banner)
                        }
                    } label: {
                        ZStack {
                            Rectangle()
                                .fill(selected ? Color(red: 0.11, green: 0.17, blue: 0.56) : Color.white)
                            RetroPixelSpriteView(
                                rows: RetroPixelSprites.rows(for: tool),
                                isSelected: selected
                            )
                            .frame(width: 22, height: 22)
                        }
                        .frame(width: 46, height: 28)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help(tool.displayName)
                    .accessibilityLabel(tool.displayName)
                }

                // Undo Guy directly at bottom of tool stack (just like 1991!)
                Button {
                    let shift = NSEvent.modifierFlags.contains(.shift)
                    session.handleUndoGuyClick(shiftHeld: shift)
                } label: {
                    ZStack {
                        Rectangle()
                            .fill(Color.white)
                        RetroPixelSpriteView(
                            rows: session.undoGuyMoodCounter.isMultiple(of: 2)
                                ? RetroPixelSprites.undoGuy
                                : RetroPixelSprites.undoGuySurprised,
                            isSelected: false
                        )
                        .frame(width: 22, height: 22)
                        .opacity(session.canUndo || session.canRedo ? 1.0 : 0.45)
                    }
                    .frame(width: 46, height: 28)
                    .overlay(Rectangle().stroke(.black, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(!session.canUndo && !session.canRedo)
                .contextMenu {
                    Button("Undo History Peek…") {
                        showUndoHistoryPopover = true
                    }
                    if session.canUndo {
                        Button("Undo") { session.undo() }
                    }
                    if session.canRedo {
                        Button("Redo") { session.redo() }
                    }
                }
                .popover(isPresented: $showUndoHistoryPopover, arrowEdge: .trailing) {
                    retroUndoHistoryPopover
                }
                .help("Undo Guy (Click: Undo · Shift-Click: Redo · Right-Click: History)")
                .accessibilityLabel("Undo Guy")
            }

            // Thin black divider + mini Eyedropper & Palette cycler cap
            HStack(spacing: 0) {
                Button {
                    session.eyedropperActive.toggle()
                    audioEngine.playCue(.toolSelect)
                } label: {
                    ZStack {
                        Rectangle()
                            .fill(session.eyedropperActive ? Color(red: 0.11, green: 0.17, blue: 0.56) : Color.white)
                        RetroPixelSpriteView(
                            rows: RetroPixelSprites.eyedropper,
                            isSelected: session.eyedropperActive
                        )
                        .frame(width: 14, height: 14)
                    }
                    .frame(width: 23, height: 20)
                    .overlay(Rectangle().stroke(.black, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Eyedropper (Pick color from canvas)")

                Button {
                    session.cyclePalette(forward: true)
                    audioEngine.playCue(.colorPick)
                } label: {
                    Text("P")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                        .frame(width: 23, height: 20)
                        .background(Color(white: 0.90))
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Cycle Color Palette (\(session.activePalette.name))")
            }

            // Iconic vertical zero-gap color strip directly under Undo Guy!
            GeometryReader { geo in
                let colors = session.activePalette.colors
                let rowH = max(10, geo.size.height / CGFloat(max(1, colors.count)))
                VStack(spacing: 0) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { idx, color in
                        let isActive = session.activeColor == color
                        Button {
                            session.selectColor(at: idx)
                        } label: {
                            ZStack(alignment: .trailing) {
                                Rectangle()
                                    .fill(color.swiftUIColor)
                                    .frame(width: 44, height: rowH)
                                if isActive {
                                    RetroPixelSpriteView(rows: RetroPixelSprites.pointerArrow, isSelected: false)
                                        .frame(width: 14, height: 14)
                                        .padding(.trailing, 3)
                                }
                            }
                            .overlay(
                                Rectangle()
                                    .stroke(isActive ? Color.black : Color.black.opacity(0.28), lineWidth: isActive ? 1.5 : 0.5)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Color \(idx + 1)")
                    }
                }
                .frame(width: 44)
                .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
                .padding(.horizontal, 1)
            }
            .padding(.bottom, 2)
        }
        .frame(width: 48)
        .background(Color.white)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.black)
                .frame(width: 2)
        }
    }

    private var retroUndoHistoryPopover: some View {
        let entries: [UndoHistoryEntry] = Array(session.undoHistoryEntries.reversed())
        return VStack(alignment: .leading, spacing: 6) {
            Text("UNDO GUY HISTORY")
                .font(.system(size: 11, weight: .black, design: .monospaced))
            Divider()
            ScrollView {
                VStack(spacing: 3) {
                    ForEach(entries) { entry in
                        Button {
                            session.jumpToUndoStep(entry.stepIndex)
                            showUndoHistoryPopover = false
                        } label: {
                            HStack {
                                Text(entry.isCurrent ? "▶" : " ")
                                    .font(.system(size: 10, design: .monospaced))
                                Text("\(entry.stepIndex). \(entry.label)")
                                    .font(.system(size: 11, design: .monospaced))
                                Spacer()
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(entry.isCurrent ? Color(red: 0.11, green: 0.17, blue: 0.56) : Color.clear)
                            .foregroundStyle(entry.isCurrent ? .white : .black)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: 200)
        }
        .padding(10)
        .frame(width: 220)
        .background(Color.white)
    }
}

// MARK: - Retro 1991 Crisp Bottom Options Strip

public struct RetroBottomOptionsStrip: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    public let onOpenStampEditor: (StampItem?) -> Void
    public let onOpenPatternEditor: (Pattern16x16?) -> Void
    public let onSpeakText: (String, VoicePreset) -> Void

    public init(
        session: CanvasSession,
        audioEngine: KidsArtAudioEngine,
        onOpenStampEditor: @escaping (StampItem?) -> Void,
        onOpenPatternEditor: @escaping (Pattern16x16?) -> Void,
        onSpeakText: @escaping (String, VoicePreset) -> Void
    ) {
        self.session = session
        self.audioEngine = audioEngine
        self.onOpenStampEditor = onOpenStampEditor
        self.onOpenPatternEditor = onOpenPatternEditor
        self.onSpeakText = onSpeakText
    }

    public var body: some View {
        HStack(spacing: 0) {
            // Left spacer aligned with left tool rail
            Rectangle()
                .fill(Color.white)
                .frame(width: 48)
                .overlay(alignment: .trailing) {
                    Rectangle().fill(Color.black).frame(width: 2)
                }

            // Tool-specific crisp square black-bordered tiles
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    toolSpecificTiles
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }

            // Right-side iconic Black Diamond '?' Surprise tile + classic 50% gray dither block
            HStack(spacing: 4) {
                RetroOptionTile(isSelected: false, helpText: "Surprise Me! Randomize option or Idea Machine") {
                    RetroPixelSpriteView(rows: RetroPixelSprites.diamondQuestion, isSelected: false)
                        .frame(width: 28, height: 28)
                } action: {
                    triggerSurpriseForActiveTool()
                }

                RetroDitherBlockView()
                    .frame(width: 28, height: 40)
                    .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
            }
            .padding(.trailing, 8)
            .padding(.leading, 4)
        }
        .frame(height: 56)
        .background(Color.white)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black)
                .frame(height: 2)
        }
    }

    @ViewBuilder
    private var toolSpecificTiles: some View {
        switch session.activeTool {
        case .paintCan:
            paintCanTiles
        case .wackyPencil, .line:
            pencilTiles
        case .rectangle, .oval:
            shapeTiles
        case .wackyBrush:
            wackyBrushTiles
        case .electricMixer:
            mixerTiles
        case .eraser:
            eraserTiles
        case .talkingText:
            talkingTextTiles
        case .rubberStamp:
            stampTiles
        case .movingVan:
            movingVanTiles
        case .backgrounds:
            backgroundsTiles
        case .ideaMachine, .help:
            ideaTiles
        }
    }

    private var paintCanTiles: some View {
        HStack(spacing: 6) {
            ForEach(PaintFillMode.allCases) { mode in
                RetroOptionTile(isSelected: session.paintFillMode == mode, helpText: mode.displayName) {
                    switch mode {
                    case .solid:
                        Rectangle()
                            .fill(session.activeColor.swiftUIColor)
                            .frame(width: 24, height: 24)
                            .overlay(Rectangle().stroke(.black, lineWidth: 1))
                    case .pattern:
                        PatternThumbnailView(pattern: session.activePattern, foreground: .black)
                            .frame(width: 26, height: 26)
                    case .linearGradient:
                        LinearGradient(
                            colors: [session.activeColor.swiftUIColor, session.activeColor.gradientPartner().swiftUIColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(width: 24, height: 24)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                    case .radialGradient:
                        RadialGradient(
                            colors: [session.activeColor.swiftUIColor, session.activeColor.gradientPartner().swiftUIColor],
                            center: .center,
                            startRadius: 2,
                            endRadius: 14
                        )
                        .frame(width: 24, height: 24)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                    }
                } action: {
                    session.paintFillMode = mode
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            // Iconic crisp 1-bit pattern swatches matching the screenshot's bottom row!
            ForEach(session.patternLibrary.patterns) { pattern in
                RetroOptionTile(
                    isSelected: session.paintFillMode == .pattern && session.activePattern == pattern,
                    helpText: pattern.name
                ) {
                    PatternThumbnailView(pattern: pattern, foreground: .black)
                        .frame(width: 28, height: 28)
                } action: {
                    session.activePattern = pattern
                    session.paintFillMode = .pattern
                }
            }

            RetroOptionTile(isSelected: false, helpText: "Open 16×16 Pattern Editor") {
                Text("+")
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
            } action: {
                onOpenPatternEditor(session.activePattern)
            }
        }
    }

    private var pencilTiles: some View {
        HStack(spacing: 6) {
            ForEach(StrokeWidthPreset.allCases) { preset in
                RetroOptionTile(isSelected: session.strokeWidth == preset, helpText: preset.displayName) {
                    let dot = max(4, min(26, CGFloat(preset.pixelWidth)))
                    Circle()
                        .fill(Color.black)
                        .frame(width: dot, height: dot)
                } action: {
                    session.strokeWidth = preset
                }
            }

            if session.activeTool == .wackyPencil {
                Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

                ForEach(PencilStyle.allCases) { style in
                    RetroOptionTile(isSelected: session.pencilStyle == style, helpText: style.displayName) {
                        Text(String(style.displayName.prefix(4)).uppercased())
                            .font(.system(size: 9, weight: .black, design: .monospaced))
                            .foregroundStyle(.black)
                    } action: {
                        session.pencilStyle = style
                    }
                }
            }
        }
    }

    private var shapeTiles: some View {
        HStack(spacing: 6) {
            ForEach(ShapeFillMode.allCases) { mode in
                RetroOptionTile(isSelected: session.shapeFillMode == mode, helpText: mode.displayName) {
                    if mode == .outline {
                        Rectangle()
                            .stroke(.black, lineWidth: 2)
                            .frame(width: 22, height: 22)
                    } else if mode == .solidFill {
                        Rectangle()
                            .fill(session.activeColor.swiftUIColor)
                            .frame(width: 22, height: 22)
                            .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
                    } else {
                        PatternThumbnailView(pattern: session.activePattern, foreground: .black)
                            .frame(width: 24, height: 24)
                    }
                } action: {
                    session.shapeFillMode = mode
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(StrokeWidthPreset.allCases) { preset in
                RetroOptionTile(isSelected: session.strokeWidth == preset, helpText: preset.displayName) {
                    let dot = max(4, min(24, CGFloat(preset.pixelWidth)))
                    Circle().fill(Color.black).frame(width: dot, height: dot)
                } action: {
                    session.strokeWidth = preset
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(session.patternLibrary.patterns) { pattern in
                RetroOptionTile(
                    isSelected: session.shapeFillMode == .patternFill && session.activePattern == pattern,
                    helpText: pattern.name
                ) {
                    PatternThumbnailView(pattern: pattern, foreground: .black)
                        .frame(width: 28, height: 28)
                } action: {
                    session.activePattern = pattern
                    session.shapeFillMode = .patternFill
                }
            }
        }
    }

    private var wackyBrushTiles: some View {
        HStack(spacing: 6) {
            ForEach(WackyBrushID.allCases) { brush in
                RetroOptionTile(isSelected: session.activeWackyBrush == brush, helpText: brush.displayName) {
                    VStack(spacing: 1) {
                        Image(systemName: brush.systemSymbolName)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.black)
                        Text(String(brush.displayName.prefix(5)).uppercased())
                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .lineLimit(1)
                    }
                } action: {
                    session.activeWackyBrush = brush
                }
            }
        }
    }

    private var mixerTiles: some View {
        HStack(spacing: 6) {
            ForEach(ElectricMixerScope.allCases) { scope in
                RetroOptionTile(isSelected: session.activeMixerScope == scope, helpText: scope.displayName) {
                    Text(scope == .megaMixer ? "MEGA" : "MINI")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                } action: {
                    session.activeMixerScope = scope
                }
            }

            RetroOptionTile(isSelected: session.electricMixerAlternateMode, helpText: "Option-Alternate Mixer Variant") {
                Text("ALT")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(session.electricMixerAlternateMode ? Color(red: 0.11, green: 0.17, blue: 0.56) : .black)
            } action: {
                session.electricMixerAlternateMode.toggle()
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(ElectricMixerMode.allCases) { mode in
                RetroOptionTile(isSelected: session.activeMixerMode == mode, helpText: mode.displayName) {
                    VStack(spacing: 1) {
                        Image(systemName: mode.systemSymbolName)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black)
                        Text(String(mode.displayName.prefix(5)).uppercased())
                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .lineLimit(1)
                    }
                } action: {
                    session.activeMixerMode = mode
                    if session.activeMixerScope == .megaMixer {
                        session.applyMegaMixerNow()
                    }
                }
            }
        }
    }

    private var eraserTiles: some View {
        HStack(spacing: 6) {
            ForEach(EraserSizePreset.allCases) { size in
                RetroOptionTile(
                    isSelected: !session.hiddenPictureModeActive && session.eraserSize == size,
                    helpText: size.displayName
                ) {
                    let dim = max(6, min(26, CGFloat(size.rawValue) * 0.40))
                    if session.eraserShape == .circle {
                        Circle().stroke(.black, lineWidth: 2).frame(width: dim, height: dim)
                    } else {
                        Rectangle().stroke(.black, lineWidth: 2).frame(width: dim, height: dim)
                    }
                } action: {
                    session.hiddenPictureModeActive = false
                    session.eraserSize = size
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            RetroOptionTile(
                isSelected: session.hiddenPictureModeActive,
                helpText: "Hidden Picture Scratch-Off"
            ) {
                VStack(spacing: 1) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                    Text("HIDE")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                }
            } action: {
                session.hiddenPictureModeActive.toggle()
            }

            ForEach(BigEraserType.allCases) { big in
                RetroOptionTile(
                    isSelected: false,
                    helpText: big.displayName
                ) {
                    VStack(spacing: 1) {
                        Image(systemName: Self.bigEraserSymbol(for: big))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black)
                        Text(String(big.displayName.prefix(5)).uppercased())
                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                    }
                } action: {
                    session.beginBigEraser(big)
                }
            }
        }
    }

    private var talkingTextTiles: some View {
        HStack(spacing: 6) {
            ForEach(TextToolMode.allCases) { mode in
                RetroOptionTile(isSelected: session.textToolMode == mode, helpText: mode.displayName) {
                    Text(mode == .talkingAlphabet ? "ABC" : "TYPE")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                } action: {
                    session.textToolMode = mode
                    session.isTypewriterBoxVisible = (mode == .typewriter)
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(AlphabetGlyphCatalog.all, id: \.self) { glyph in
                RetroOptionTile(isSelected: session.activeAlphabetGlyph == glyph, helpText: "Letter \(glyph)") {
                    Text(glyph)
                        .font(.system(size: 17, weight: .black, design: .serif))
                        .foregroundStyle(.black)
                } action: {
                    session.activeAlphabetGlyph = glyph
                    session.textToolMode = .talkingAlphabet
                    session.isTypewriterBoxVisible = false
                    onSpeakText(glyph, session.activeVoicePreset)
                }
            }
        }
    }

    private var stampTiles: some View {
        HStack(spacing: 6) {
            // Cycle category tile
            RetroOptionTile(isSelected: false, helpText: "Next Stamp Category (\(session.activeStampCategory.displayName))") {
                VStack(spacing: 1) {
                    Text("CAT")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                    Text(String(session.activeStampCategory.displayName.prefix(4)).uppercased())
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                }
                .foregroundStyle(.black)
            } action: {
                let all = StampCategory.allCases
                if let idx = all.firstIndex(of: session.activeStampCategory) {
                    let next = all[(idx + 1) % all.count]
                    session.activeStampCategory = next
                    if let first = session.stampLibrary.stamps(in: next).first {
                        session.activeStampID = first.id
                    }
                }
            }

            // Stamp size cycler
            RetroOptionTile(isSelected: false, helpText: "Stamp Size (\(session.activeStampSize.label))") {
                Text(session.activeStampSize.label)
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
            } action: {
                let tiers = StampSizeTier.allCases
                if let idx = tiers.firstIndex(of: session.activeStampSize) {
                    session.activeStampSize = tiers[(idx + 1) % tiers.count]
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(session.stampLibrary.stamps(in: session.activeStampCategory)) { stamp in
                RetroOptionTile(isSelected: session.activeStampID == stamp.id, helpText: stamp.name) {
                    StampPreviewView(stamp: stamp)
                        .frame(width: 28, height: 28)
                        .scaleEffect(x: session.flipStampHorizontally ? -1 : 1, y: 1)
                } action: {
                    session.activeStampID = stamp.id
                }
            }

            RetroOptionTile(isSelected: false, helpText: "Open Stamp Editor") {
                Text("+")
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
            } action: {
                onOpenStampEditor(session.activeStamp)
            }
        }
    }

    private var movingVanTiles: some View {
        HStack(spacing: 6) {
            ForEach(MovingVanSelectionMode.allCases) { mode in
                RetroOptionTile(isSelected: session.movingVanSelectionMode == mode, helpText: mode.displayName) {
                    Text(String(mode.displayName.prefix(5)).uppercased())
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                } action: {
                    session.movingVanSelectionMode = mode
                }
            }

            RetroOptionTile(isSelected: session.movingVanCopyMode, helpText: "Copy instead of Move") {
                Text("COPY")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
            } action: {
                session.movingVanCopyMode.toggle()
            }
        }
    }

    private var backgroundsTiles: some View {
        HStack(spacing: 6) {
            ForEach(BackgroundCategory.allCases) { cat in
                RetroOptionTile(isSelected: session.activeBackgroundCategory == cat, helpText: cat.displayName) {
                    Text(cat == .coloringPages ? "COLOR" : "SCENE")
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                } action: {
                    session.activeBackgroundCategory = cat
                }
            }

            Rectangle().fill(Color.black).frame(width: 1.5, height: 34)

            ForEach(BackgroundSceneID.allCases.filter { $0.category == session.activeBackgroundCategory }) { scene in
                RetroOptionTile(isSelected: false, helpText: scene.displayName) {
                    Text(String(scene.displayName.prefix(5)).uppercased())
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                } action: {
                    session.applyBackground(scene)
                }
            }
        }
    }

    private var ideaTiles: some View {
        HStack(spacing: 8) {
            RetroOptionTile(isSelected: false, helpText: "New Idea Machine Prompt!") {
                RetroPixelSpriteView(rows: RetroPixelSprites.ideaBulb, isSelected: false)
                    .frame(width: 24, height: 24)
            } action: {
                session.triggerIdeaMachine()
                if let prompt = session.currentIdeaPrompt {
                    audioEngine.speak(prompt)
                }
            }
            if let prompt = session.currentIdeaPrompt {
                Text(prompt)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .lineLimit(1)
            }
        }
    }

    private func triggerSurpriseForActiveTool() {
        switch session.activeTool {
        case .paintCan:
            if let pat = session.patternLibrary.patterns.randomElement() {
                session.activePattern = pat
                session.paintFillMode = .pattern
            }
            session.selectColor(at: Int.random(in: 0..<session.activePalette.colors.count))
        case .wackyBrush:
            if let brush = WackyBrushID.allCases.randomElement() {
                session.activeWackyBrush = brush
            }
            session.selectColor(at: Int.random(in: 0..<session.activePalette.colors.count))
        case .electricMixer:
            if let mode = ElectricMixerMode.allCases.randomElement() {
                session.activeMixerMode = mode
                if session.activeMixerScope == .megaMixer {
                    session.applyMegaMixerNow()
                }
            }
        case .rubberStamp:
            let all = session.stampLibrary.stamps
            if let pick = all.randomElement() {
                session.activeStampCategory = pick.category
                session.activeStampID = pick.id
            }
        default:
            session.triggerIdeaMachine()
            if let prompt = session.currentIdeaPrompt {
                audioEngine.speak(prompt)
            }
        }
        audioEngine.playCue(.ideaChime)
    }

    private static func bigEraserSymbol(for big: BigEraserType) -> String {
        switch big {
        case .firecracker: "flame.fill"
        case .blackHole: "circle.dashed"
        case .countdown: "3.circle.fill"
        case .giantBroom: "wind"
        case .curtainDrop: "rectangle.split.2x1.fill"
        }
    }
}

/// Crisp 40x40 sharp-cornered classic Mac square option tile with thick double-black selected border.
private struct RetroOptionTile<Content: View>: View {
    let isSelected: Bool
    let helpText: String
    @ViewBuilder let content: () -> Content
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Rectangle()
                    .fill(Color.white)
                content()
            }
            .frame(width: 40, height: 40)
            .overlay(
                Rectangle()
                    .stroke(Color.black, lineWidth: isSelected ? 3 : 1)
            )
            .overlay(
                Rectangle()
                    .inset(by: 3)
                    .stroke(isSelected ? Color.black : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(helpText)
    }
}

/// Classic 50% black-and-white dither block capping the bottom-right strip.
private struct RetroDitherBlockView: View {
    var body: some View {
        Canvas(opaque: true, rendersAsynchronously: false) { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            let step: CGFloat = 2
            var dots = Path()
            let cols = Int(ceil(size.width / step))
            let rows = Int(ceil(size.height / step))
            for r in 0..<rows {
                for c in 0..<cols where (r + c).isMultiple(of: 2) {
                    dots.addRect(CGRect(x: CGFloat(c) * step, y: CGFloat(r) * step, width: step, height: step))
                }
            }
            context.fill(dots, with: .color(.black))
        }
    }
}
