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
        case .wackyPencil: "Wacky Pencil. Draw freehand lines, dots, dashes, or rainbow ink."
        case .line: "Line Tool. Drag to draw straight lines. Hold Shift to snap angles."
        case .rectangle: "Rectangle Tool. Drag to draw boxes. Hold Shift for a square."
        case .oval: "Oval Tool. Drag to draw circles and eggs. Hold Shift for a circle."
        case .wackyBrush: "Wacky Brush. Coming soon in Milestone 1 with magic procedural brushes."
        case .electricMixer: "Electric Mixer. Coming soon in Milestone 1 to scramble your picture."
        case .paintCan: "Paint Can. Click inside any shape to pour color or patterns."
        case .eraser: "Eraser. Scrub out mistakes with square or round erasers."
        case .movingVan: "Moving Van. Coming soon in Milestone 1 to pick up and move drawings."
        case .rubberStamp: "Rubber Stamp. Coming soon in Milestone 1 with stickers and a stamp editor."
        case .talkingText: "Talking A B C. Coming soon in Milestone 2."
        case .backgrounds: "Backgrounds. Coming soon in Milestone 2."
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

    /// True for tools active in Milestone 0 (canvas drawing + Idea Machine + Help).
    public var isAvailableInMilestone0: Bool {
        switch self {
        case .wackyPencil, .line, .rectangle, .oval, .paintCan, .eraser, .ideaMachine, .help:
            true
        case .wackyBrush, .electricMixer, .movingVan, .rubberStamp, .talkingText, .backgrounds:
            false
        }
    }

    /// True if clicking the tool activates an interactive canvas drawing mode.
    public var isCanvasDrawingTool: Bool {
        switch self {
        case .wackyPencil, .line, .rectangle, .oval, .paintCan, .eraser:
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
    case rainbow

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .solid: "Solid"
        case .dashed: "Dashed"
        case .dotted: "Dotted"
        case .rainbow: "Rainbow"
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

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .solid: "Solid Paint"
        case .pattern: "Pattern Paint"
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

public enum CanvasConstants {
    public static let defaultWidth = 1600
    public static let defaultHeight = 1200
    public static let undoTileSize = 64
    public static let maxUndoSteps = 40
}
