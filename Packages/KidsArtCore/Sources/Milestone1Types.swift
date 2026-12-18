import Foundation

/// All 16 classic procedural Wacky Brush presets.
public enum WackyBrushID: String, CaseIterable, Identifiable, Sendable, Codable {
    case leakyPen
    case pineTree
    case soapBubbles
    case concentricCircles
    case northernLights
    case connectingDots
    case echoShapes
    case rainbowRibbon
    case splatter
    case footprints
    case sprayCan
    case kaleidoscope
    case fuzzyCaterpillar
    case mosaicBlocks
    case galaxyStars
    case zigZagLightning

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .leakyPen: "Leaky Pen"
        case .pineTree: "Pine Tree"
        case .soapBubbles: "Bubbles"
        case .concentricCircles: "Bullseye"
        case .northernLights: "Aurora"
        case .connectingDots: "Constellation"
        case .echoShapes: "Echo Shapes"
        case .rainbowRibbon: "Rainbow"
        case .splatter: "Splatter"
        case .footprints: "Footprints"
        case .sprayCan: "Spray Can"
        case .kaleidoscope: "Kaleido"
        case .fuzzyCaterpillar: "Fuzzy"
        case .mosaicBlocks: "Mosaic"
        case .galaxyStars: "Stars"
        case .zigZagLightning: "Lightning"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .leakyPen: "drop.halffull"
        case .pineTree: "tree.fill"
        case .soapBubbles: "bubbles.and.sparkles.fill"
        case .concentricCircles: "target"
        case .northernLights: "aqi.medium"
        case .connectingDots: "point.3.connected.trianglepath.dotted"
        case .echoShapes: "square.on.square"
        case .rainbowRibbon: "rainbow"
        case .splatter: "sprinkler.and.droplets.fill"
        case .footprints: "pawprint.fill"
        case .sprayCan: "aqi.low"
        case .kaleidoscope: "snowflake"
        case .fuzzyCaterpillar: "scribble.variable"
        case .mosaicBlocks: "square.grid.3x3.fill"
        case .galaxyStars: "sparkles"
        case .zigZagLightning: "bolt.fill"
        }
    }

    /// Bespoke procedural sound effect mapped to each Wacky Brush preset.
    public var audioCueID: AudioCueID {
        switch self {
        case .leakyPen, .splatter: .brushSplatterSquelch
        case .pineTree, .mosaicBlocks: .brushLeafRustle
        case .soapBubbles, .concentricCircles: .brushBubblePop
        case .northernLights, .rainbowRibbon: .brushAuroraSynth
        case .connectingDots, .galaxyStars: .brushSparkleChime
        case .echoShapes, .footprints: .brushFootstepThud
        case .sprayCan, .fuzzyCaterpillar: .brushSprayHiss
        case .kaleidoscope, .zigZagLightning: .brushZap
        }
    }
}

public enum ElectricMixerScope: String, CaseIterable, Identifiable, Sendable, Codable {
    case megaMixer
    case miniMixer

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .megaMixer: "Whole Page"
        case .miniMixer: "Mini Brush"
        }
    }
}

/// All 12 classic Electric Mixer distortion/effect presets.
public enum ElectricMixerMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case scrambleTiles
    case meltDrip
    case invert
    case raindrops
    case snowstorm
    case kaleidoscopeFold
    case swirlVortex
    case pixelate
    case colorSwitcheroo
    case hallOfMirrors
    case tvStatic
    case oceanWave

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .scrambleTiles: "Scramble"
        case .meltDrip: "Melt Drip"
        case .invert: "Invert"
        case .raindrops: "Raindrops"
        case .snowstorm: "Snowstorm"
        case .kaleidoscopeFold: "Kaleido Fold"
        case .swirlVortex: "Swirl"
        case .pixelate: "Pixelate"
        case .colorSwitcheroo: "Switcheroo"
        case .hallOfMirrors: "Mirrors"
        case .tvStatic: "TV Static"
        case .oceanWave: "Ocean Wave"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .scrambleTiles: "square.grid.2x2"
        case .meltDrip: "humidity.fill"
        case .invert: "circle.lefthalf.filled"
        case .raindrops: "drop.circle"
        case .snowstorm: "cloud.snow.fill"
        case .kaleidoscopeFold: "rhombus.fill"
        case .swirlVortex: "tornado"
        case .pixelate: "checkerboard.rectangle"
        case .colorSwitcheroo: "paintpalette.fill"
        case .hallOfMirrors: "rectangle.on.rectangle.angled"
        case .tvStatic: "tv"
        case .oceanWave: "water.waves"
        }
    }
}

/// Theatrical full-canvas clearing erasers + Hidden Picture brass-rubbing reveal.
public enum BigEraserType: String, CaseIterable, Identifiable, Sendable, Codable {
    case firecracker
    case blackHole
    case countdown
    case giantBroom
    case curtainDrop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .firecracker: "Dynamite"
        case .blackHole: "Black Hole"
        case .countdown: "3-2-1 Blast"
        case .giantBroom: "Giant Broom"
        case .curtainDrop: "Curtains"
        }
    }

    public var emoji: String {
        switch self {
        case .firecracker: "🧨"
        case .blackHole: "🕳️"
        case .countdown: "🚀"
        case .giantBroom: "🧹"
        case .curtainDrop: "🎭"
        }
    }
}

public enum HiddenPictureID: String, CaseIterable, Identifiable, Sendable, Codable {
    case butterfly
    case rocketShip
    case dinosaur
    case sailboat
    case pirateShip
    case friendlySquid

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .butterfly: "Butterfly"
        case .rocketShip: "Rocket"
        case .dinosaur: "Dino"
        case .sailboat: "Sailboat"
        case .pirateShip: "Pirate Ship"
        case .friendlySquid: "Giant Squid"
        }
    }
}

public enum MovingVanSelectionMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case rectangle
    case lasso
    case magicWand

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .rectangle: "Box"
        case .lasso: "Lasso"
        case .magicWand: "Magic Wand"
        }
    }
}

public enum StampCategory: String, CaseIterable, Identifiable, Sendable, Codable {
    case animals
    case space
    case dinosaurs
    case vehicles
    case food
    case nature
    case monsters
    case myStamps

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .animals: "Animals"
        case .space: "Space"
        case .dinosaurs: "Dinos"
        case .vehicles: "Vehicles"
        case .food: "Food"
        case .nature: "Nature"
        case .monsters: "Monsters"
        case .myStamps: "My Stamps"
        }
    }
}

public enum StampSizeTier: Int, CaseIterable, Identifiable, Sendable, Codable {
    case normal = 1
    case medium = 2
    case large = 3
    case giant = 5

    public var id: Int { rawValue }

    public var label: String { "\(rawValue)×" }

    public var pixelSize: Int {
        switch self {
        case .normal: 64
        case .medium: 112
        case .large: 192
        case .giant: 320
        }
    }

    /// Resolves effective stamp size from base tier + classic Option/Shift modifier keys.
    public static func resolved(base: StampSizeTier, modifiers: ModifierState) -> StampSizeTier {
        if modifiers.option && modifiers.shift { return .giant }
        if modifiers.shift { return .large }
        if modifiers.option { return .medium }
        return base
    }
}
