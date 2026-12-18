import Foundation

public enum TextToolMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case talkingAlphabet
    case typewriter

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .talkingAlphabet: "ABC Stamps"
        case .typewriter: "Typewriter"
        }
    }
}

public enum VoicePreset: String, CaseIterable, Identifiable, Sendable, Codable {
    case classic
    case robot
    case squeaky
    case monster

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic: "Classic"
        case .robot: "Robot"
        case .squeaky: "Squeaky"
        case .monster: "Monster"
        }
    }

    public var pitchMultiplier: Float {
        switch self {
        case .classic: 1.12
        case .robot: 0.78
        case .squeaky: 1.65
        case .monster: 0.56
        }
    }

    public var speechRate: Float {
        switch self {
        case .classic: 0.50
        case .robot: 0.58
        case .squeaky: 0.54
        case .monster: 0.42
        }
    }
}

public enum TextFontPreset: String, CaseIterable, Identifiable, Sendable, Codable {
    case rounded
    case playful
    case retroMono
    case boldPoster

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .rounded: "Rounded"
        case .playful: "Playful"
        case .retroMono: "Retro Pixel"
        case .boldPoster: "Poster"
        }
    }

    public var postScriptFamily: String {
        switch self {
        case .rounded: "Arial Rounded MT Bold"
        case .playful: "Chalkboard SE"
        case .retroMono: "Menlo-Bold"
        case .boldPoster: "AvenirNext-Heavy"
        }
    }
}

public enum AlphabetGlyphCatalog {
    public static let letters: [String] = (65...90).compactMap { UnicodeScalar($0).map(String.init) }
    public static let digits: [String] = (0...9).map(String.init)
    public static let symbols: [String] = ["!", "?", "★", "♥"]
    public static let all: [String] = letters + digits + symbols
}

public enum BackgroundCategory: String, CaseIterable, Identifiable, Sendable, Codable {
    case coloringPages
    case stampscapes

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .coloringPages: "Coloring Pages"
        case .stampscapes: "Stampscapes"
        }
    }
}

public enum BackgroundSceneID: String, CaseIterable, Identifiable, Sendable, Codable {
    // Coloring Pages (Paint Can friendly B&W line art)
    case castle
    case underwaterReef
    case spaceStation
    case friendlyFarm
    case jungleDino
    case pirateShip
    case robotWorkshop
    case treehouseFort
    case butterflyGarden

    // Full-color Stampscape backdrops
    case starryNight
    case sunnyMeadow
    case deepOcean
    case desertSunset
    case winterWonderland
    case rainbowSky
    case coralReef
    case candyLand

    public var id: String { rawValue }

    public var category: BackgroundCategory {
        switch self {
        case .castle, .underwaterReef, .spaceStation, .friendlyFarm, .jungleDino,
             .pirateShip, .robotWorkshop, .treehouseFort, .butterflyGarden:
            .coloringPages
        case .starryNight, .sunnyMeadow, .deepOcean, .desertSunset,
             .winterWonderland, .rainbowSky, .coralReef, .candyLand:
            .stampscapes
        }
    }

    public var displayName: String {
        switch self {
        case .castle: "Castle"
        case .underwaterReef: "Ocean Reef"
        case .spaceStation: "Space Base"
        case .friendlyFarm: "Sunny Farm"
        case .jungleDino: "Dino Valley"
        case .pirateShip: "Pirate Ship"
        case .robotWorkshop: "Robot Lab"
        case .treehouseFort: "Treehouse"
        case .butterflyGarden: "Butterflies"
        case .starryNight: "Starry Night"
        case .sunnyMeadow: "Meadow"
        case .deepOcean: "Deep Sea"
        case .desertSunset: "Desert Sun"
        case .winterWonderland: "Snowy Hills"
        case .rainbowSky: "Rainbow Sky"
        case .coralReef: "Coral Reef"
        case .candyLand: "Candy Land"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .castle: "building.columns.fill"
        case .underwaterReef: "fish.fill"
        case .spaceStation: "sparkles"
        case .friendlyFarm: "house.fill"
        case .jungleDino: "leaf.fill"
        case .pirateShip: "sailboat.fill"
        case .robotWorkshop: "gearshape.2.fill"
        case .treehouseFort: "tree.fill"
        case .butterflyGarden: "ladybug.fill"
        case .starryNight: "moon.stars.fill"
        case .sunnyMeadow: "sun.max.fill"
        case .deepOcean: "water.waves"
        case .desertSunset: "sun.horizon.fill"
        case .winterWonderland: "snowflake"
        case .rainbowSky: "rainbow"
        case .coralReef: "tortoise.fill"
        case .candyLand: "birthday.cake.fill"
        }
    }

    public static func scenes(in category: BackgroundCategory) -> [BackgroundSceneID] {
        allCases.filter { $0.category == category }
    }
}
