import Foundation

/// Top-level creative workspaces matching the classic Kid Pix Studio suite.
public enum WorkspaceMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case paint
    case moopies
    case stampimator
    case digitalPuppets
    case slideShow

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .paint: "Paint"
        case .moopies: "Moopies"
        case .stampimator: "Stampimator"
        case .digitalPuppets: "Puppets"
        case .slideShow: "SlideShow"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .paint: "paintbrush.fill"
        case .moopies: "sparkles.tv"
        case .stampimator: "figure.walk.motion"
        case .digitalPuppets: "theatermasks.fill"
        case .slideShow: "film.stack"
        }
    }
}

/// Animated brush styles that paint phase-shifted motion across all 8 Moopies frames.
public enum MoopieBrushStyle: String, CaseIterable, Identifiable, Sendable, Codable {
    case shimmeringBubbles
    case rainbowFireflies
    case bouncingStars
    case dancingConfetti
    case wigglingWorms
    case snowfall

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .shimmeringBubbles: "Bubbles"
        case .rainbowFireflies: "Fireflies"
        case .bouncingStars: "Bouncing Stars"
        case .dancingConfetti: "Confetti"
        case .wigglingWorms: "Wiggly Worms"
        case .snowfall: "Snowfall"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .shimmeringBubbles: "bubbles.and.sparkles.fill"
        case .rainbowFireflies: "sparkle"
        case .bouncingStars: "star.fill"
        case .dancingConfetti: "party.popper.fill"
        case .wigglingWorms: "scribble.variable"
        case .snowfall: "snowflake"
        }
    }
}

public enum StampPathLoopMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case loop
    case bounce
    case hopAndBounce

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .loop: "Loop"
        case .bounce: "Bounce"
        case .hopAndBounce: "Hop & Bounce"
        }
    }
}

public enum PuppetCharacterID: String, CaseIterable, Identifiable, Sendable, Codable {
    case roboBop
    case barnabyMonster
    case pipAstroCat

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .roboBop: "Robo-Bop"
        case .barnabyMonster: "Barnaby Monster"
        case .pipAstroCat: "Pip Astro-Cat"
        }
    }

    public var emoji: String {
        switch self {
        case .roboBop: "🤖"
        case .barnabyMonster: "👾"
        case .pipAstroCat: "🐱"
        }
    }
}

public enum PuppetAction: String, CaseIterable, Identifiable, Sendable, Codable {
    case waveLeft
    case waveRight
    case jump
    case danceWiggle
    case spinHead
    case bigSmile
    case surprised
    case discoLights

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .waveLeft: "Wave Left (A)"
        case .waveRight: "Wave Right (D)"
        case .jump: "Jump! (Space)"
        case .danceWiggle: "Dance (S)"
        case .spinHead: "Head Bob (W)"
        case .bigSmile: "Big Grin (J)"
        case .surprised: "Whoa! (K)"
        case .discoLights: "Disco! (L)"
        }
    }

    public var keyHint: String {
        switch self {
        case .waveLeft: "A"
        case .waveRight: "D"
        case .jump: "Space"
        case .danceWiggle: "S"
        case .spinHead: "W"
        case .bigSmile: "J"
        case .surprised: "K"
        case .discoLights: "L"
        }
    }
}

public enum SlideTransition: String, CaseIterable, Identifiable, Sendable, Codable {
    case cut
    case crossDissolve
    case wipeLeft
    case irisCircle
    case starWipe
    case firecracker
    case checkerboard
    case curtains

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cut: "Cut"
        case .crossDissolve: "Dissolve"
        case .wipeLeft: "Wipe"
        case .irisCircle: "Iris"
        case .starWipe: "Star Wipe ★"
        case .firecracker: "Firecracker 🧨"
        case .checkerboard: "Checker"
        case .curtains: "Curtains"
        }
    }
}

/// Real-time retro CRT playback filters inside Wacky TV.
public enum WackyTVEffect: String, CaseIterable, Identifiable, Sendable, Codable {
    case normal
    case reverse
    case upsideDown
    case mirrorFlip
    case kaleidoscope

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .normal: "Normal"
        case .reverse: "Reverse ⏪"
        case .upsideDown: "Upside Down 🙃"
        case .mirrorFlip: "Mirror 🪞"
        case .kaleidoscope: "Kaleido ❄️"
        }
    }
}

/// Optional clean-room synthesized background soundtrack muxed into exported MP4 movies.
public enum StudioSoundtrackStyle: String, CaseIterable, Identifiable, Sendable, Codable {
    case none
    case playfulMarimba
    case retroChiptune
    case spaceSynth

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "Silent"
        case .playfulMarimba: "Marimba 🎵"
        case .retroChiptune: "Chiptune 🕹️"
        case .spaceSynth: "Space Synth 🚀"
        }
    }
}
