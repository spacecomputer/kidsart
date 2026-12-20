import Foundation

/// Visual UI chrome skin for the KidsArt workspace.
public enum WorkspaceSkin: String, CaseIterable, Identifiable, Codable, Sendable {
    case modern
    case retro1991

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .modern: "Modern macOS"
        case .retro1991: "Retro 1991"
        }
    }

    public var isRetro: Bool {
        self == .retro1991
    }
}

/// Optional tiled desktop wallpaper shown behind the hard-framed canvas in Retro 1991 Mode.
public enum RetroBackdropStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case circuitBoard
    case classicGrayDither
    case tealGrid
    case midnightStars

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .circuitBoard: "PCB Circuit Board"
        case .classicGrayDither: "50% Gray Dither"
        case .tealGrid: "Teal Pixel Grid"
        case .midnightStars: "Midnight Stars"
        }
    }
}
