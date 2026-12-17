import AudioEngine
import CanvasEngine
import KidsArtCore
import SwiftUI

public struct LeftToolDock: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine

    public init(session: CanvasSession, audioEngine: KidsArtAudioEngine) {
        self.session = session
        self.audioEngine = audioEngine
    }

    private let columns = [
        GridItem(.fixed(44), spacing: 6),
        GridItem(.fixed(44), spacing: 6)
    ]

    private let colorColumns = [
        GridItem(.fixed(20), spacing: 4),
        GridItem(.fixed(20), spacing: 4),
        GridItem(.fixed(20), spacing: 4),
        GridItem(.fixed(20), spacing: 4)
    ]

    public var body: some View {
        VStack(spacing: 10) {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(ToolID.allCases) { tool in
                    ToolDockButton(
                        tool: tool,
                        isSelected: session.activeTool == tool && !session.eyedropperActive,
                        isHelpHighlighted: session.helpModeActive && tool == .help
                    ) {
                        let previousBanner = session.lastStatusBanner
                        session.selectTool(tool)
                        if let banner = session.lastStatusBanner,
                           banner != previousBanner || tool == .ideaMachine {
                            audioEngine.speak(banner)
                        }
                    }
                }
            }

            Divider()
                .padding(.horizontal, 6)

            colorPaletteSection

            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 5)
        .frame(width: 112)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var colorPaletteSection: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(session.activeColor.swiftUIColor)
                    .frame(width: 52, height: 28)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(Color.primary.opacity(0.35), lineWidth: 1.5)
                    )
                    .accessibilityLabel("Active color")

                Button {
                    session.eyedropperActive.toggle()
                    audioEngine.playCue(.toolSelect)
                } label: {
                    Image(systemName: "eyedropper")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 30, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(session.eyedropperActive ? Color.accentColor : Color.secondary.opacity(0.15))
                        )
                        .foregroundStyle(session.eyedropperActive ? .white : .primary)
                }
                .buttonStyle(.plain)
                .help("Pick color from canvas")
                .accessibilityLabel("Eyedropper")
            }

            LazyVGrid(columns: colorColumns, spacing: 4) {
                ForEach(Array(session.activePalette.colors.enumerated()), id: \.offset) { idx, color in
                    Button {
                        session.selectColor(at: idx)
                    } label: {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color.swiftUIColor)
                            .frame(width: 20, height: 20)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(
                                        session.activeColor == color ? Color.accentColor : Color.black.opacity(0.25),
                                        lineWidth: session.activeColor == color ? 2.5 : 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Color swatch \(idx + 1)")
                }
            }

            HStack(spacing: 4) {
                Button {
                    session.cyclePalette(forward: false)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.bold())
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Text(session.activePalette.name)
                    .font(.system(size: 9, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity)

                Button {
                    session.cyclePalette(forward: true)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            .help("Press C to cycle palettes, N for next color, R for random color")
        }
    }
}

private struct ToolDockButton: View {
    let tool: ToolID
    let isSelected: Bool
    let isHelpHighlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(backgroundFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .strokeBorder(borderColor, lineWidth: isSelected || isHelpHighlighted ? 2.5 : 1)
                    )
                    .shadow(color: .black.opacity(isSelected ? 0.18 : 0.08), radius: isSelected ? 3 : 1, y: 1)

                Image(systemName: tool.systemSymbolName)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(foregroundColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if !tool.isAvailableInMilestone0 {
                    Text("SOON")
                        .font(.system(size: 6.5, weight: .heavy))
                        .padding(.horizontal, 3)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.orange.opacity(0.9)))
                        .foregroundStyle(.white)
                        .padding(3)
                }
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .help(tool.spokenHelpText)
        .accessibilityLabel(tool.displayName)
        .accessibilityHint(tool.spokenHelpText)
    }

    private var backgroundFill: Color {
        if isHelpHighlighted {
            return Color.yellow.opacity(0.85)
        }
        if isSelected {
            return Color.accentColor
        }
        return tool.isAvailableInMilestone0
            ? Color(nsColor: .controlBackgroundColor)
            : Color(nsColor: .controlBackgroundColor).opacity(0.55)
    }

    private var borderColor: Color {
        if isHelpHighlighted { return .orange }
        if isSelected { return Color.primary.opacity(0.75) }
        return Color.primary.opacity(0.18)
    }

    private var foregroundColor: Color {
        if isHelpHighlighted { return .black }
        if isSelected { return .white }
        return tool.isAvailableInMilestone0 ? .primary : .secondary
    }
}
