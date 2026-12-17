import CanvasEngine
import KidsArtCore
import StampKit
import SwiftUI

public struct BottomOptionsTray: View {
    public let session: CanvasSession
    public let onOpenStampEditor: (StampItem?) -> Void

    public init(
        session: CanvasSession,
        onOpenStampEditor: @escaping (StampItem?) -> Void = { _ in }
    ) {
        self.session = session
        self.onOpenStampEditor = onOpenStampEditor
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

        default:
            HStack(spacing: 8) {
                Image(systemName: session.activeTool.systemSymbolName)
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.activeTool.displayName)
                        .font(.headline)
                    Text("Scheduled for Milestone 2 in the 2027 roadmap.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 8)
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

            if session.activeMixerScope == .megaMixer {
                Button {
                    session.applyMegaMixerNow()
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
                    Image(systemName: mode == .rectangle ? "rectangle.dashed" : "lasso")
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
                infoBadge(icon: "box.truck.fill", text: "Drag to select, then drag to drive it!")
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
                    if mode == .solid {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(session.activeColor.swiftUIColor)
                            .frame(width: 30, height: 26)
                    } else {
                        PatternThumbnailView(
                            pattern: session.activePattern,
                            foreground: session.activeColor
                        )
                        .frame(width: 30, height: 26)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                } action: {
                    session.paintFillMode = mode
                }
            }
        }
    }

    private var patternStrip: some View {
        HStack(spacing: 6) {
            ForEach(Pattern16x16.builtInPatterns) { pattern in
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

    public init(session: CanvasSession) {
        self.session = session
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.5)) {
                    isPressed = true
                }
                session.undo()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                    isPressed = false
                }
            } label: {
                VStack(spacing: 3) {
                    undoFace
                        .scaleEffect(isPressed ? 1.15 : 1.0)
                        .rotationEffect(.degrees(isPressed ? -8 : 0))
                        .animation(.spring(response: 0.25, dampingFraction: 0.55), value: session.undoGuyMoodCounter)

                    Text(session.canUndo ? "Undo Guy" : "All Good!")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(session.canUndo ? .primary : .secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(session.canUndo ? Color.yellow.opacity(0.24) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(session.canUndo ? Color.orange : Color.primary.opacity(0.15), lineWidth: 2)
                )
            }
            .buttonStyle(.plain)
            .disabled(!session.canUndo)
            .help("Undo last action (⌘Z)")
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
