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

/// Classroom speech language presets for Talking Alphabet, Undo Guy, and Idea Machine prompts.
public enum ClassroomLanguage: String, CaseIterable, Identifiable, Sendable, Codable {
    case english = "en-US"
    case spanish = "es-ES"
    case french = "fr-FR"
    case japanese = "ja-JP"

    public var id: String { rawValue }
    public var voiceLocale: String { rawValue }

    public var displayName: String {
        switch self {
        case .english: "English"
        case .spanish: "Español"
        case .french: "Français"
        case .japanese: "日本語"
        }
    }

    public var undoGuyLines: [String] {
        switch self {
        case .english:
            ["Uh-oh!", "Oops!", "I made a boo-boo!", "Wait a minute!", "Oh no!", "My bad!", "Yikes!"]
        case .spanish:
            ["¡Ups!", "¡Ay no!", "¡Me equivoqué!", "¡Espera un momento!", "¡Qué lío!", "¡Caramba!"]
        case .french:
            ["Oups !", "Oh là là !", "J'ai fait une bêtise !", "Attends une seconde !", "Aïe aïe aïe !"]
        case .japanese:
            ["あちゃー！", "おっと！", "まちがえちゃった！", "ちょっと待って！", "やりなおし！"]
        }
    }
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

    public static let spanish: [String] = [
        "¡Dibuja un dinosaurio morado andando en patineta en la luna!",
        "¡Dibuja un pulpo simpático horneando tres pasteles gigantes!",
        "¡Dibuja un castillo hecho de sandía y ladrillos de arcoíris!",
        "¡Dibuja un barco pirata navegando en un plato de sopa de tomate!",
        "¡Dibuja un pingüino astronauta tocando el saxofón en Marte!",
        "¡Dibuja un gato mago convirtiendo brócoli en helados brillantes!"
    ]

    public static let french: [String] = [
        "Dessine un dinosaure violet faisant du skateboard sur la lune !",
        "Dessine une pieuvre gentille qui prépare trois gâteaux géants !",
        "Dessine un château fait de pastèques et de briques arc-en-ciel !",
        "Dessine un bateau pirate voguant sur un bol de soupe à la tomate !",
        "Dessine un pingouin astronaute jouant du saxophone sur Mars !",
        "Dessine un chat magicien transformant des brocolis en glaces !"
    ]

    public static let japanese: [String] = [
        "月の上でスケボーに乗るむらさき色のきょうりゅうをかこう！",
        "大きなバースデーケーキを３つやくやさしいタコをかこう！",
        "スイカとにじ色のレンガでできたおしろをかこう！",
        "トマトスープの海をすすむかいぞくせんをかこう！",
        "火星でサックスをふくうちゅうペンギンをかこう！",
        "アイスクリームのおしろを守るダンスロボットをかこう！"
    ]

    public static func prompts(for language: ClassroomLanguage) -> [String] {
        switch language {
        case .english: all
        case .spanish: spanish
        case .french: french
        case .japanese: japanese
        }
    }

    public static func randomPrompt(
        for language: ClassroomLanguage = .english,
        excluding previous: String? = nil
    ) -> String {
        let pool = prompts(for: language)
        let candidates = pool.filter { $0 != previous }
        return candidates.randomElement() ?? pool[0]
    }
}
