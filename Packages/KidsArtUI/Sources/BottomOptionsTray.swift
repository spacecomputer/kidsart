import AppKit
import CanvasEngine
import KidsArtCore
import StampKit
import SwiftUI

public struct BottomOptionsTray: View {
    public let session: CanvasSession
    public let onOpenStampEditor: (StampItem?) -> Void
    public let onOpenPatternEditor: (Pattern16x16?) -> Void
    public let onSpeakText: (String, VoicePreset) -> Void

    public init(
        session: CanvasSession,
        onOpenStampEditor: @escaping (StampItem?) -> Void = { _ in },
        onOpenPatternEditor: @escaping (Pattern16x16?) -> Void = { _ in },
        onSpeakText: @escaping (String, VoicePreset) -> Void = { _, _ in }
    ) {
        self.session = session
        self.onOpenStampEditor = onOpenStampEditor
        self.onOpenPatternEditor = onOpenPatternEditor
        self.onSpeakText = onSpeakText
    }

    public var body: some View {
        HStack(spacing: 12) {
            UndoGuyView(session: session)
                .frame(width: 102, height: 74)

            Divider()
                .padding(.vertical, 8)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    toolSpecificOptions
                }
                .padding(.vertical, 6)
                .padding(.trailing, 12)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 90)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private var toolSpecificOptions: some View {
        switch session.activeTool {
        case .wackyPencil:
            strokeWidthStrip
            trayDivider
            pencilStyleStrip

        case .line:
            strokeWidthStrip
            trayDivider
            infoBadge(icon: "angle", text: "Hold ⇧ Shift to snap 45°")

        case .rectangle, .oval:
            strokeWidthStrip
            trayDivider
            shapeFillStrip
            if session.shapeFillMode == .patternFill {
                trayDivider
                patternStrip
            }

        case .wackyBrush:
            strokeWidthStrip
            trayDivider
            wackyBrushStrip

        case .electricMixer:
            mixerScopeStrip
            trayDivider
            mixerModesStrip

        case .paintCan:
            paintFillStrip
            if session.paintFillMode == .pattern {
                trayDivider
                patternStrip
            }

        case .eraser:
            eraserShapeStrip
            trayDivider
            eraserSizeStrip
            trayDivider
            hiddenPictureStrip
            trayDivider
            bigEraserStrip

        case .movingVan:
            movingVanStrip

        case .rubberStamp:
            rubberStampStrip

        case .talkingText:
            talkingTextStrip

        case .backgrounds:
            backgroundsStrip

        case .ideaMachine:
            Button {
                session.triggerIdeaMachine()
            } label: {
                Label("New Silly Drawing Idea!", systemImage: "sparkles")
                    .font(.headline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)

        case .help:
            infoBadge(icon: "questionmark.circle.fill", text: "Help Mode: Click any tool on the left to hear what it does!")
        }
    }

    private var trayDivider: some View {
        Divider()
            .frame(height: 52)
    }

    // MARK: - Milestone 1 Trays

    private var wackyBrushStrip: some View {
        HStack(spacing: 6) {
            ForEach(WackyBrushID.allCases) { brush in
                TrayTileButton(
                    title: brush.displayName,
                    isSelected: session.activeWackyBrush == brush
                ) {
                    Image(systemName: brush.systemSymbolName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(session.activeWackyBrush == brush ? Color.accentColor : session.activeColor.swiftUIColor)
                } action: {
                    session.activeWackyBrush = brush
                }
            }
        }
    }

    private var mixerScopeStrip: some View {
        HStack(spacing: 6) {
            ForEach(ElectricMixerScope.allCases) { scope in
                TrayTileButton(
                    title: scope.displayName,
                    isSelected: session.activeMixerScope == scope
                ) {
                    Image(systemName: scope == .megaMixer ? "rectangle.dashed" : "circle.dashed")
                        .font(.system(size: 20, weight: .semibold))
                } action: {
                    session.activeMixerScope = scope
                }
            }

            TrayTileButton(
                title: "Alt (⌥)",
                isSelected: session.electricMixerAlternateMode
            ) {
                Image(systemName: "sparkles")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(session.electricMixerAlternateMode ? .orange : .secondary)
            } action: {
                session.electricMixerAlternateMode.toggle()
            }
            .help("Toggle alternate Mixer variation (Confetti, RGB Static, Solarize, Melt Up, Reverse Swirl) — or hold Option!")

            if session.activeMixerScope == .megaMixer {
                Button {
                    let optionHeld = NSEvent.modifierFlags.contains(.option)
                    session.applyMegaMixerNow(alternateVariant: session.electricMixerAlternateMode || optionHeld)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "tornado")
                            .font(.title3.bold())
                        Text("Mix Now!")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 62)
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
            }
        }
    }

    private var mixerModesStrip: some View {
        HStack(spacing: 6) {
            ForEach(ElectricMixerMode.allCases) { mode in
                TrayTileButton(
                    title: mode.displayName,
                    isSelected: session.activeMixerMode == mode
                ) {
                    Image(systemName: mode.systemSymbolName)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(session.activeMixerMode == mode ? .purple : .primary)
                } action: {
                    session.activeMixerMode = mode
                }
            }
        }
    }

    private var hiddenPictureStrip: some View {
        HStack(spacing: 6) {
            TrayTileButton(
                title: "Hidden Pic",
                isSelected: session.hiddenPictureModeActive
            ) {
                Text("🔍")
                    .font(.system(size: 22))
            } action: {
                session.hiddenPictureModeActive.toggle()
            }

            if session.hiddenPictureModeActive {
                ForEach(HiddenPictureID.allCases) { pic in
                    TrayTileButton(
                        title: pic.displayName,
                        isSelected: session.activeHiddenPicture == pic
                    ) {
                        Image(systemName: "photo.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.teal)
                    } action: {
                        session.activeHiddenPicture = pic
                    }
                }
            }
        }
    }

    private var bigEraserStrip: some View {
        HStack(spacing: 6) {
            ForEach(BigEraserType.allCases) { big in
                TrayTileButton(
                    title: big.displayName,
                    isSelected: session.activeBigEraserAnimation == big
                ) {
                    Text(big.emoji)
                        .font(.system(size: 24))
                } action: {
                    session.beginBigEraser(big)
                }
            }
        }
    }

    private var movingVanStrip: some View {
        HStack(spacing: 8) {
            ForEach(MovingVanSelectionMode.allCases) { mode in
                TrayTileButton(
                    title: mode.displayName,
                    isSelected: session.movingVanSelectionMode == mode
                ) {
                    let symbolName: String = switch mode {
                    case .rectangle: "rectangle.dashed"
                    case .lasso: "lasso"
                    case .magicWand: "wand.and.stars"
                    }
                    Image(systemName: symbolName)
                        .font(.system(size: 20, weight: .semibold))
                } action: {
                    session.movingVanSelectionMode = mode
                }
            }

            trayDivider

            TrayTileButton(
                title: "Copy (⌥)",
                isSelected: session.movingVanCopyMode
            ) {
                Image(systemName: "plus.square.on.square")
                    .font(.system(size: 20, weight: .semibold))
            } action: {
                session.movingVanCopyMode.toggle()
            }

            if session.floatingSelection != nil {
                Button {
                    session.commitFloatingSelectionIfNeeded()
                } label: {
                    Label("Drop Here", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .padding(.horizontal, 12)
                        .frame(height: 54)
                }
                .buttonStyle(.borderedProminent)
            } else {
                infoBadge(
                    icon: session.movingVanSelectionMode == .magicWand ? "wand.and.stars" : "box.truck.fill",
                    text: session.movingVanSelectionMode == .magicWand
                        ? "Click any colored shape to pick it up and drive it!"
                        : "Drag to select, then drag to drive it!"
                )
            }
        }
    }

    private var rubberStampStrip: some View {
        HStack(spacing: 8) {
            // Size pills (also controlled by Option / Shift / Option+Shift)
            VStack(spacing: 3) {
                HStack(spacing: 3) {
                    ForEach(StampSizeTier.allCases) { tier in
                        Button(tier.label) {
                            session.activeStampSize = tier
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(session.activeStampSize == tier ? .accentColor : .secondary)
                    }
                }
                HStack(spacing: 4) {
                    Button {
                        onOpenStampEditor(session.activeStamp)
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        onOpenStampEditor(nil)
                    } label: {
                        Label("New", systemImage: "plus")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Toggle(isOn: Binding(
                        get: { session.flipStampHorizontally },
                        set: { session.flipStampHorizontally = $0 }
                    )) {
                        Label("Flip", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .toggleStyle(.button)
                    .controlSize(.mini)
                    .help("Mirror stamp horizontally (F)")
                }
            }

            trayDivider

            // Category selector
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 3) {
                    ForEach(StampCategory.allCases.prefix(4)) { cat in
                        categoryPill(cat)
                    }
                }
                HStack(spacing: 3) {
                    ForEach(StampCategory.allCases.dropFirst(4)) { cat in
                        categoryPill(cat)
                    }
                }
            }

            trayDivider

            // Stamps in selected category
            let stamps = session.stampLibrary.stamps(in: session.activeStampCategory)
            if stamps.isEmpty {
                Button {
                    onOpenStampEditor(nil)
                } label: {
                    Label("Create Your First Stamp!", systemImage: "paintbrush.fill")
                        .padding(.horizontal, 10)
                        .frame(height: 54)
                }
                .buttonStyle(.borderedProminent)
            } else {
                ForEach(stamps) { stamp in
                    TrayTileButton(
                        title: stamp.name,
                        isSelected: session.activeStampID == stamp.id
                    ) {
                        StampPreviewView(stamp: stamp)
                            .frame(width: 34, height: 34)
                            .scaleEffect(x: session.flipStampHorizontally ? -1 : 1, y: 1)
                    } action: {
                        session.activeStampID = stamp.id
                    }
                }
            }
        }
    }

    private func categoryPill(_ category: StampCategory) -> some View {
        Button(category.displayName) {
            session.activeStampCategory = category
            if let first = session.stampLibrary.stamps(in: category).first {
                session.activeStampID = first.id
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)
        .tint(session.activeStampCategory == category ? .accentColor : .secondary)
    }

    // MARK: - Milestone 2 Trays (Talking ABC, Typewriter, Backgrounds)

    private var talkingTextStrip: some View {
        HStack(spacing: 8) {
            // Mode & Voice controls
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(TextToolMode.allCases) { mode in
                        Button(mode.displayName) {
                            session.textToolMode = mode
                            if mode == .typewriter {
                                session.isTypewriterBoxVisible = true
                            } else {
                                session.isTypewriterBoxVisible = false
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(session.textToolMode == mode ? .accentColor : .secondary)
                    }
                }
                HStack(spacing: 3) {
                    ForEach(VoicePreset.allCases) { voice in
                        Button(voice.displayName) {
                            session.activeVoicePreset = voice
                            onSpeakText(voice.displayName, voice)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(session.activeVoicePreset == voice ? .purple : .secondary)
                    }
                }
            }

            trayDivider

            // Font & Pattern Text controls
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 3) {
                    ForEach(TextFontPreset.allCases) { font in
                        Button(font.displayName) {
                            session.activeTextFont = font
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(session.activeTextFont == font ? .accentColor : .secondary)
                    }
                }
                HStack(spacing: 4) {
                    Toggle("Pattern Fill", isOn: Binding(
                        get: { session.textUsePatternFill },
                        set: { session.textUsePatternFill = $0 }
                    ))
                    .toggleStyle(.button)
                    .controlSize(.mini)

                    if session.textToolMode == .talkingAlphabet {
                        ForEach(StampSizeTier.allCases) { tier in
                            Button(tier.label) {
                                session.activeStampSize = tier
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .tint(session.activeStampSize == tier ? .accentColor : .secondary)
                        }
                    } else {
                        Button("Type Box") {
                            session.isTypewriterBoxVisible = true
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                    }
                }
            }

            trayDivider

            if session.textToolMode == .talkingAlphabet {
                HStack(spacing: 4) {
                    ForEach(AlphabetGlyphCatalog.all, id: \.self) { glyph in
                        Button {
                            session.activeAlphabetGlyph = glyph
                            onSpeakText(glyph, session.activeVoicePreset)
                        } label: {
                            Text(glyph)
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .frame(width: 34, height: 52)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(session.activeAlphabetGlyph == glyph ? Color.accentColor.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(session.activeAlphabetGlyph == glyph ? Color.accentColor : Color.primary.opacity(0.18), lineWidth: session.activeAlphabetGlyph == glyph ? 2 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Letter \(glyph)")
                    }
                }
            } else {
                HStack(spacing: 8) {
                    Text("Size \(Int(session.typewriterFontSize))pt")
                        .font(.caption.bold())
                    Slider(
                        value: Binding(
                            get: { session.typewriterFontSize },
                            set: { session.typewriterFontSize = $0 }
                        ),
                        in: 28...160
                    )
                    .frame(width: 110)

                    infoBadge(icon: "cursorarrow.click", text: "Click canvas to place text box!")
                }
            }
        }
    }

    private var backgroundsStrip: some View {
        HStack(spacing: 8) {
            VStack(spacing: 4) {
                ForEach(BackgroundCategory.allCases) { cat in
                    Button(cat.displayName) {
                        session.activeBackgroundCategory = cat
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(session.activeBackgroundCategory == cat ? .accentColor : .secondary)
                }
            }

            trayDivider

            ForEach(BackgroundSceneID.scenes(in: session.activeBackgroundCategory)) { scene in
                TrayTileButton(
                    title: scene.displayName,
                    isSelected: false
                ) {
                    Image(systemName: scene.systemSymbolName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(scene.category == .coloringPages ? Color.primary : Color.teal)
                } action: {
                    session.applyBackground(scene)
                }
            }
        }
    }

    // MARK: - Milestone 0 Trays

    private var strokeWidthStrip: some View {
        HStack(spacing: 6) {
            ForEach(StrokeWidthPreset.allCases) { preset in
                TrayTileButton(
                    title: preset.displayName,
                    isSelected: session.strokeWidth == preset
                ) {
                    Circle()
                        .fill(session.activeColor.swiftUIColor)
                        .frame(
                            width: CGFloat(min(28, max(5, preset.pixelWidth))),
                            height: CGFloat(min(28, max(5, preset.pixelWidth)))
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.75)
                        )
                } action: {
                    session.strokeWidth = preset
                }
            }
        }
    }

    private var pencilStyleStrip: some View {
        HStack(spacing: 6) {
            ForEach(PencilStyle.allCases) { style in
                TrayTileButton(
                    title: style.displayName,
                    isSelected: session.pencilStyle == style
                ) {
                    switch style {
                    case .solid:
                        Capsule()
                            .fill(session.activeColor.swiftUIColor)
                            .frame(width: 34, height: 6)
                    case .dashed:
                        HStack(spacing: 4) {
                            Capsule().fill(session.activeColor.swiftUIColor).frame(width: 11, height: 5)
                            Capsule().fill(session.activeColor.swiftUIColor).frame(width: 11, height: 5)
                        }
                    case .dotted:
                        HStack(spacing: 4) {
                            Circle().fill(session.activeColor.swiftUIColor).frame(width: 6, height: 6)
                            Circle().fill(session.activeColor.swiftUIColor).frame(width: 6, height: 6)
                            Circle().fill(session.activeColor.swiftUIColor).frame(width: 6, height: 6)
                        }
                    case .chalk:
                        ZStack {
                            Capsule()
                                .fill(session.activeColor.swiftUIColor.opacity(0.65))
                                .frame(width: 34, height: 9)
                            HStack(spacing: 3) {
                                Circle().fill(.white.opacity(0.75)).frame(width: 2.5, height: 2.5).offset(y: -1.5)
                                Circle().fill(.white.opacity(0.65)).frame(width: 2, height: 2).offset(y: 1.5)
                                Circle().fill(.white.opacity(0.8)).frame(width: 2.5, height: 2.5).offset(y: -1)
                                Circle().fill(.white.opacity(0.7)).frame(width: 2, height: 2).offset(y: 2)
                                Circle().fill(.white.opacity(0.75)).frame(width: 2.5, height: 2.5).offset(y: -1.5)
                            }
                        }
                    case .rainbow:
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.red, .orange, .yellow, .green, .blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 36, height: 8)
                    case .soundArt:
                        VStack(spacing: 2) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.pink)
                            Capsule()
                                .fill(Color.pink.opacity(0.3))
                                .frame(width: 30, height: 5)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.pink)
                                        .frame(width: max(4, 30 * session.soundArtLevel), height: 5)
                                }
                        }
                    }
                } action: {
                    session.pencilStyle = style
                }
            }
        }
    }

    private var shapeFillStrip: some View {
        HStack(spacing: 6) {
            ForEach(ShapeFillMode.allCases) { mode in
                TrayTileButton(
                    title: mode.displayName,
                    isSelected: session.shapeFillMode == mode
                ) {
                    switch mode {
                    case .outline:
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(session.activeColor.swiftUIColor, lineWidth: 3)
                            .frame(width: 28, height: 24)
                    case .solidFill:
                        RoundedRectangle(cornerRadius: 4)
                            .fill(session.activeColor.swiftUIColor)
                            .frame(width: 28, height: 24)
                    case .patternFill:
                        PatternThumbnailView(
                            pattern: session.activePattern,
                            foreground: session.activeColor
                        )
                        .frame(width: 28, height: 24)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                } action: {
                    session.shapeFillMode = mode
                }
            }
        }
    }

    private var paintFillStrip: some View {
        HStack(spacing: 6) {
            ForEach(PaintFillMode.allCases) { mode in
                TrayTileButton(
                    title: mode.displayName,
                    isSelected: session.paintFillMode == mode
                ) {
                    let primary = session.activeColor.swiftUIColor
                    let partner = session.activeColor.gradientPartner().swiftUIColor
                    switch mode {
                    case .solid:
                        RoundedRectangle(cornerRadius: 4)
                            .fill(primary)
                            .frame(width: 30, height: 26)
                    case .pattern:
                        PatternThumbnailView(
                            pattern: session.activePattern,
                            foreground: session.activeColor
                        )
                        .frame(width: 30, height: 26)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    case .linearGradient:
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [primary, partner],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 30, height: 26)
                    case .radialGradient:
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                RadialGradient(
                                    colors: [primary, partner],
                                    center: .center,
                                    startRadius: 1,
                                    endRadius: 18
                                )
                            )
                            .frame(width: 30, height: 26)
                    }
                } action: {
                    session.paintFillMode = mode
                }
            }
        }
    }

    private var patternStrip: some View {
        HStack(spacing: 6) {
            ForEach(session.patternLibrary.patterns) { pattern in
                TrayTileButton(
                    title: pattern.name,
                    isSelected: session.activePattern == pattern
                ) {
                    PatternThumbnailView(pattern: pattern, foreground: session.activeColor)
                        .frame(width: 32, height: 32)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.75)
                        )
                } action: {
                    session.activePattern = pattern
                }
            }

            Button {
                onOpenPatternEditor(session.activePattern)
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "plus.square.dashed")
                        .font(.title3)
                    Text("Edit 16×16")
                        .font(.system(size: 9, weight: .bold))
                }
                .padding(.horizontal, 8)
                .frame(height: 62)
            }
            .buttonStyle(.bordered)
        }
    }

    private var eraserShapeStrip: some View {
        HStack(spacing: 6) {
            ForEach(EraserShape.allCases) { shape in
                TrayTileButton(
                    title: shape.displayName,
                    isSelected: !session.hiddenPictureModeActive && session.eraserShape == shape
                ) {
                    if shape == .square {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.pink.opacity(0.75))
                            .frame(width: 24, height: 24)
                    } else {
                        Circle()
                            .fill(Color.pink.opacity(0.75))
                            .frame(width: 26, height: 26)
                    }
                } action: {
                    session.hiddenPictureModeActive = false
                    session.eraserShape = shape
                }
            }
        }
    }

    private var eraserSizeStrip: some View {
        HStack(spacing: 6) {
            ForEach(EraserSizePreset.allCases) { size in
                TrayTileButton(
                    title: size.displayName,
                    isSelected: session.eraserSize == size
                ) {
                    let dim: CGFloat = switch size {
                    case .small: 12
                    case .medium: 22
                    case .large: 34
                    }
                    Group {
                        if session.eraserShape == .square {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.gray, lineWidth: 1.5))
                        } else {
                            Circle()
                                .fill(Color.white)
                                .overlay(Circle().strokeBorder(.gray, lineWidth: 1.5))
                        }
                    }
                    .frame(width: dim, height: dim)
                } action: {
                    session.eraserSize = size
                }
            }
        }
    }

    private func infoBadge(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.1)))
    }
}

private struct TrayTileButton<Content: View>: View {
    let title: String
    let isSelected: Bool
    @ViewBuilder let content: () -> Content
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    content()
                }
                .frame(height: 34)

                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)
                    .foregroundStyle(isSelected ? Color.accentColor : .primary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(minWidth: 62, minHeight: 62)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.16), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

/// Classic animated Undo Guy character dock button with Shift/corner Redo support.
public struct UndoGuyView: View {
    public let session: CanvasSession
    @State private var isPressed = false
    @State private var showHistoryPopover = false

    public init(session: CanvasSession) {
        self.session = session
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.5)) {
                    isPressed = true
                }
                session.handleUndoGuyClick(shiftHeld: NSEvent.modifierFlags.contains(.shift))
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                    isPressed = false
                }
            } label: {
                VStack(spacing: 3) {
                    undoFace
                        .scaleEffect(isPressed ? 1.15 : 1.0)
                        .rotationEffect(.degrees(isPressed ? -8 : 0))
                        .animation(.spring(response: 0.25, dampingFraction: 0.55), value: session.undoGuyMoodCounter)

                    let nextClickIsRedo = (session.classicUndoGuyToggleMode && session.lastUndoWasUndo && session.canRedo)
                        || (!session.canUndo && session.canRedo)
                    Text(nextClickIsRedo ? "Redo!" : (session.canUndo ? "Undo Guy" : "All Good!"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle((session.canUndo || session.canRedo) ? .primary : .secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill((session.canUndo || session.canRedo) ? Color.yellow.opacity(0.24) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder((session.canUndo || session.canRedo) ? Color.orange : Color.primary.opacity(0.15), lineWidth: 2)
                )
            }
            .buttonStyle(.plain)
            .disabled(!session.canUndo && !session.canRedo)
            .help("Undo last action (⌘Z) • Shift-click to Redo (⇧⌘Z)")
            .accessibilityLabel("Undo Guy")

            if session.canRedo {
                Button {
                    session.redo()
                } label: {
                    Image(systemName: "arrow.uturn.forward.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.blue)
                        .background(Circle().fill(.white))
                }
                .buttonStyle(.plain)
                .padding(4)
                .help("Redo (⇧⌘Z)")
                .accessibilityLabel("Redo")
            }

            if session.canUndo || session.canRedo {
                Button {
                    showHistoryPopover.toggle()
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.orange)
                        .padding(3)
                        .background(Circle().fill(.white.opacity(0.92)))
                }
                .buttonStyle(.plain)
                .padding(4)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .help("Peek Undo History and jump to any step")
                .accessibilityLabel("Undo History")
                .popover(isPresented: $showHistoryPopover, arrowEdge: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Undo Guy History")
                            .font(.headline)
                        Text("Click any step to jump back or forward:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ScrollView {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(session.undoHistoryEntries.reversed()) { entry in
                                    Button {
                                        session.jumpToUndoStep(entry.stepIndex)
                                        showHistoryPopover = false
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: entry.isCurrent ? "checkmark.circle.fill" : (entry.isRedo ? "arrow.uturn.forward" : "clock"))
                                                .foregroundStyle(entry.isCurrent ? Color.accentColor : (entry.isRedo ? .secondary : .orange))
                                            Text("\(entry.stepIndex). \(entry.label)")
                                                .font(.caption.weight(entry.isCurrent ? .bold : .regular))
                                                .foregroundStyle(entry.isRedo ? .secondary : .primary)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(entry.isCurrent ? Color.accentColor.opacity(0.15) : Color.clear)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .frame(width: 240, height: 220)
                    }
                    .padding(12)
                }
            }
        }
    }

    private var undoFace: some View {
        let shocked = session.undoGuyMoodCounter % 2 == 1 && session.canUndo
        return ZStack {
            Circle()
                .fill(Color(red: 1.0, green: 0.84, blue: 0.28))
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.7), lineWidth: 2))

            // Eyes
            HStack(spacing: 8) {
                Circle()
                    .fill(.white)
                    .frame(width: shocked ? 10 : 8, height: shocked ? 10 : 8)
                    .overlay(Circle().fill(.black).frame(width: 4, height: 4))
                Circle()
                    .fill(.white)
                    .frame(width: shocked ? 10 : 8, height: shocked ? 10 : 8)
                    .overlay(Circle().fill(.black).frame(width: 4, height: 4))
            }
            .offset(y: -4)

            // Expressive mouth
            if shocked {
                Circle()
                    .fill(Color.red.opacity(0.85))
                    .frame(width: 10, height: 11)
                    .offset(y: 9)
            } else {
                Capsule()
                    .fill(Color.black.opacity(0.8))
                    .frame(width: 14, height: 4)
                    .offset(y: 9)
            }
        }
    }
}
