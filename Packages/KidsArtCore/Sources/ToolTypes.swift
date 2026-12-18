import Foundation

/// The 14 classic left-dock tool slots inspired by classic Mac Kid Pix.
public enum ToolID: String, CaseIterable, Identifiable, Sendable, Codable {
    case wackyPencil
    case line
    case rectangle
    case oval
    case wackyBrush
    case electricMixer
    case paintCan
    case eraser
    case movingVan
    case rubberStamp
    case talkingText
    case backgrounds
    case ideaMachine
    case help

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .wackyPencil: "Wacky Pencil"
        case .line: "Line"
        case .rectangle: "Rectangle"
        case .oval: "Oval"
        case .wackyBrush: "Wacky Brush"
        case .electricMixer: "Electric Mixer"
        case .paintCan: "Paint Can"
        case .eraser: "Eraser"
        case .movingVan: "Moving Van"
        case .rubberStamp: "Rubber Stamp"
        case .talkingText: "Talking ABC"
        case .backgrounds: "Backgrounds"
        case .ideaMachine: "Idea Machine"
        case .help: "Help"
        }
    }

    public var spokenHelpText: String {
        switch self {
        case .wackyPencil: "Wacky Pencil. Draw freehand lines, dots, dashes, chalk, rainbow, or sound art ink."
        case .line: "Line Tool. Drag to draw straight lines. Hold Shift to snap angles."
        case .rectangle: "Rectangle Tool. Drag to draw boxes. Hold Shift for a square."
        case .oval: "Oval Tool. Drag to draw circles and eggs. Hold Shift for a circle."
        case .wackyBrush: "Wacky Brush. Paint with 16 magic procedural tricks like bubbles, pine trees, and northern lights!"
        case .electricMixer: "Electric Mixer. Scramble, melt, swirl, or kaleido-fold your whole picture or brush area!"
        case .paintCan: "Paint Can. Click inside any shape to pour solid paint, patterns, or gradients."
        case .eraser: "Eraser. Scrub out mistakes, blow up the page with dynamite, or uncover a hidden picture!"
        case .movingVan: "Moving Van. Pick up part of your picture with a box, lasso, or magic wand and drive it somewhere new!"
        case .rubberStamp: "Rubber Stamp. Click or drag to stamp stickers. Hold Option or Shift for giant stamps!"
        case .talkingText: "Talking A B C. Stamp talking letters or type full sentences and hear them read aloud!"
        case .backgrounds: "Backgrounds. Pick coloring book pages to flood-fill or colorful Stampscapes!"
        case .ideaMachine: "Idea Machine. Click to hear a silly drawing idea!"
        case .help: "Help Mode. Click any tool to hear what it does."
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .wackyPencil: "pencil.tip"
        case .line: "line.diagonal"
        case .rectangle: "rectangle"
        case .oval: "oval"
        case .wackyBrush: "paintbrush.pointed.fill"
        case .electricMixer: "tornado"
        case .paintCan: "drop.fill"
        case .eraser: "eraser.fill"
        case .movingVan: "box.truck.fill"
        case .rubberStamp: "seal.fill"
        case .talkingText: "textformat.abc"
        case .backgrounds: "photo.artframe"
        case .ideaMachine: "lightbulb.fill"
        case .help: "questionmark.circle.fill"
        }
    }

    /// True for tools currently implemented and interactive in this build (all 14 classic tools!).
    public var isImplemented: Bool {
        true
    }

    /// True if clicking the tool activates an interactive canvas drawing mode.
    public var isCanvasDrawingTool: Bool {
        switch self {
        case .wackyPencil, .line, .rectangle, .oval, .wackyBrush, .electricMixer,
             .paintCan, .eraser, .movingVan, .rubberStamp, .talkingText:
            true
        default:
            false
        }
    }
}

public enum PencilStyle: String, CaseIterable, Identifiable, Sendable, Codable {
    case solid
    case dashed
    case dotted
    case chalk
    case rainbow
    case soundArt

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .solid: "Solid"
        case .dashed: "Dashed"
        case .dotted: "Dotted"
        case .chalk: "Chalk"
        case .rainbow: "Rainbow"
        case .soundArt: "Sound Art"
        }
    }
}

public enum ShapeFillMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case outline
    case solidFill
    case patternFill

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .outline: "Outline"
        case .solidFill: "Solid"
        case .patternFill: "Pattern"
        }
    }
}

public enum PaintFillMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case solid
    case pattern
    case linearGradient
    case radialGradient

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .solid: "Solid Paint"
        case .pattern: "Pattern Paint"
        case .linearGradient: "Linear"
        case .radialGradient: "Radial"
        }
    }
}

public enum EraserShape: String, CaseIterable, Identifiable, Sendable, Codable {
    case square
    case circle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .square: "Square"
        case .circle: "Round"
        }
    }
}

public enum StrokeWidthPreset: Int, CaseIterable, Identifiable, Sendable, Codable {
    case thin = 2
    case medium = 6
    case thick = 14
    case jumbo = 28

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .thin: "Thin"
        case .medium: "Medium"
        case .thick: "Thick"
        case .jumbo: "Jumbo"
        }
    }

    public var pixelWidth: Int { rawValue }
}

public enum EraserSizePreset: Int, CaseIterable, Identifiable, Sendable, Codable {
    case small = 16
    case medium = 36
    case large = 68

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Big"
        }
    }

    public var pixelDiameter: Int { rawValue }
}

public struct ModifierState: Equatable, Sendable {
    public var shift: Bool
    public var option: Bool
    public var command: Bool

    public init(shift: Bool = false, option: Bool = false, command: Bool = false) {
        self.shift = shift
        self.option = option
        self.command = command
    }
}

public struct PointerSample: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var timestamp: TimeInterval
    public var velocity: Double
    public var pressure: Double
    public var modifiers: ModifierState

    public init(
        x: Double,
        y: Double,
        timestamp: TimeInterval = 0,
        velocity: Double = 0,
        pressure: Double = 1.0,
        modifiers: ModifierState = ModifierState()
    ) {
        self.x = x
        self.y = y
        self.timestamp = timestamp
        self.velocity = velocity
        self.pressure = pressure
        self.modifiers = modifiers
    }
}

public enum CanvasAspectPreset: String, CaseIterable, Identifiable, Sendable, Codable {
    case classic4x3
    case widescreen16x9

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic4x3: "Classic 4:3 (1600×1200)"
        case .widescreen16x9: "Widescreen 16:9 (1920×1080)"
        }
    }

    public var width: Int {
        switch self {
        case .classic4x3: 1600
        case .widescreen16x9: 1920
        }
    }

    public var height: Int {
        switch self {
        case .classic4x3: 1200
        case .widescreen16x9: 1080
        }
    }
}

public enum CanvasConstants {
    public static let defaultWidth = CanvasAspectPreset.classic4x3.width
    public static let defaultHeight = CanvasAspectPreset.classic4x3.height
    public static let undoTileSize = 64
    public static let maxUndoSteps = 40
}
