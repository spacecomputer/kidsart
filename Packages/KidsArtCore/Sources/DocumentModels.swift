import Foundation

/// Metadata stored inside `.kidart` package bundles (`manifest.json`).
public struct KidsArtManifest: Codable, Equatable, Sendable {
    public var formatVersion: Int
    public var width: Int
    public var height: Int
    public var paletteID: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        formatVersion: Int = 1,
        width: Int = CanvasConstants.defaultWidth,
        height: Int = CanvasConstants.defaultHeight,
        paletteID: String = ColorPalette.classic16.id,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.formatVersion = formatVersion
        self.width = width
        self.height = height
        self.paletteID = paletteID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// Sound effect identifiers shared between drawing engines and the audio synthesizer/mixer.
public enum AudioCueID: String, CaseIterable, Sendable {
    case toolSelect
    case pencilScratch
    case shapeDrag
    case shapeCommit
    case paintSplash
    case eraserScrub
    case clearPop
    case undoGuy
    case redoPop
    case colorPick
    case ideaChime
    // Milestone 1 SFX
    case wackyBrushPop
    case mixerWhir
    case stampThump
    case truckVroom
    case truckScreech
    case explosionBoom
    case blackHoleWhoosh
    case countdownBeep
    case broomSweep
    // Milestone 2 SFX
    case typewriterClack
    case backgroundChime
    case kioskLock
    // Milestone 3 Studio SFX
    case puppetBoing
    case slideTransition
    case cameraShutter
    // Milestone 11 Bespoke Wacky Brush SFX
    case brushBubblePop
    case brushSprayHiss
    case brushLeafRustle
    case brushAuroraSynth
    case brushSparkleChime
    case brushZap
    case brushFootstepThud
    case brushSplatterSquelch
}

/// Whimsical creative prompts for the Idea Machine ("Pick a Draw Me").
public enum IdeaPrompts {
    public static let all: [String] = [
        "Draw a purple dinosaur riding a skateboard on the moon!",
        "Draw a friendly octopus baking three giant birthday cakes!",
        "Draw a castle made out of watermelon slices and rainbow bricks!",
        "Draw a tiny robot walking five polka-dot dogs in the rain!",
        "Draw a pirate ship sailing across a bowl of tomato soup!",
        "Draw a sleepy dragon wearing fuzzy bunny slippers!",
        "Draw a treehouse with a rocket booster attached to the roof!",
        "Draw an astronaut penguin playing a saxophone on Mars!",
        "Draw a submarine shaped like a banana exploring a coral reef!",
        "Draw a wizard cat turning broccoli into glowing ice cream cones!",
        "Draw a friendly yeti hosting a snowball pancake breakfast!",
        "Draw a yellow school bus flying past Saturn's sparkling rings!",
        "Draw a triceratops wearing sunglasses at a tropical beach!",
        "Draw a glowing treasure chest guarded by three disco robots!",
        "Draw a giant cupcake house with cotton-candy clouds overhead!",
        "Draw a superhero owl rescuing a runaway kite in a rainbow storm!"
    ]

    public static func randomPrompt(excluding previous: String? = nil) -> String {
        let candidates = all.filter { $0 != previous }
        return candidates.randomElement() ?? all[0]
    }
}
