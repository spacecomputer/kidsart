import KidsArtCore
import SwiftUI

/// Clean-room 16x16 pixel-art sprite renderer for Retro 1991 Mode.
/// Pixel grid legends:
///   '.' = transparent
///   'K' = ink black (inverts to white when selected)
///   'W' = paper white (inverts to deep cobalt when selected)
///   'G' = mid gray / dither
///   'Y' = classic yellow accent
///   'R' = classic red/pink accent
///   'B' = classic blue accent
///   'P' = classic purple/violet accent
public struct RetroPixelSpriteView: View {
    public let rows: [String]
    public let isSelected: Bool

    public init(rows: [String], isSelected: Bool = false) {
        self.rows = rows
        self.isSelected = isSelected
    }

    public var body: some View {
        Canvas(opaque: false, rendersAsynchronously: false) { context, size in
            let gridH = max(1, rows.count)
            let gridW = max(1, rows.first?.count ?? 16)
            let cellW = size.width / CGFloat(gridW)
            let cellH = size.height / CGFloat(gridH)

            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = pixelColor(for: ch, inverted: isSelected) else { continue }
                    let rect = CGRect(
                        x: floor(CGFloat(x) * cellW),
                        y: floor(CGFloat(y) * cellH),
                        width: ceil(cellW),
                        height: ceil(cellH)
                    )
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .drawingGroup()
    }

    private func pixelColor(for ch: Character, inverted: Bool) -> Color? {
        switch ch {
        case ".":
            return nil
        case "K":
            return inverted ? .white : .black
        case "W":
            return inverted ? Color(red: 0.11, green: 0.17, blue: 0.56) : .white
        case "G":
            return inverted ? Color(white: 0.78) : Color(white: 0.58)
        case "Y":
            return inverted ? Color(red: 1.0, green: 0.94, blue: 0.45) : Color(red: 0.98, green: 0.80, blue: 0.10)
        case "R":
            return inverted ? Color(red: 1.0, green: 0.65, blue: 0.72) : Color(red: 0.92, green: 0.36, blue: 0.36)
        case "B":
            return inverted ? Color(red: 0.65, green: 0.85, blue: 1.0) : Color(red: 0.16, green: 0.38, blue: 0.88)
        case "P":
            return inverted ? Color(red: 0.88, green: 0.72, blue: 1.0) : Color(red: 0.48, green: 0.22, blue: 0.82)
        default:
            return nil
        }
    }
}

/// Clean-room 16x16 pixel-art sprite catalog for Retro 1991 tool rail & chrome.
public enum RetroPixelSprites {
    public static func rows(for tool: ToolID) -> [String] {
        switch tool {
        case .wackyPencil: return pencil
        case .line: return line
        case .rectangle: return rectangle
        case .oval: return oval
        case .wackyBrush: return brush
        case .electricMixer: return mixer
        case .paintCan: return paintBucket
        case .eraser: return eraser
        case .talkingText: return alphabetA
        case .rubberStamp: return stamp
        case .movingVan: return movingVan
        case .backgrounds: return backgrounds
        case .ideaMachine: return ideaBulb
        case .help: return helpQuestion
        }
    }

    // Upright stubby wooden pencil (classic top-of-rail silhouette)
    public static let pencil: [String] = [
        "................",
        "......KKKK......",
        ".....KRRRRK.....",
        ".....KGGGGK.....",
        ".....KYYYYK.....",
        ".....KYKYKY.....",
        ".....KYKYKY.....",
        ".....KYKYKY.....",
        ".....KYKYKY.....",
        ".....KWWWWK.....",
        "......KWWK......",
        "......KWWK......",
        ".......KK.......",
        ".......KK.......",
        "................",
        "................"
    ]

    // Crisp diagonal line with endpoint ticks
    public static let line: [String] = [
        "................",
        "................",
        "..KK............",
        "..KKK...........",
        "....KK..........",
        ".....KK.........",
        "......KK........",
        ".......KK.......",
        "........KK......",
        ".........KK.....",
        "..........KK....",
        "...........KK...",
        "............KKK.",
        ".............KK.",
        "................",
        "................"
    ]

    // Stippled classic rectangle box
    public static let rectangle: [String] = [
        "................",
        "................",
        "..KKKKKKKKKKKK..",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        "..KWGWGWGWGWGK..",
        "..KKKKKKKKKKKK..",
        "................",
        "................",
        "................"
    ]

    // Stippled classic oval
    public static let oval: [String] = [
        "................",
        "................",
        ".....KKKKKK.....",
        "...KKWGWGWGKK...",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        ".KWGWGWGWGWGWGK.",
        ".KGWGWGWGWGWGWK.",
        ".KWGWGWGWGWGWGK.",
        ".KGWGWGWGWGWGWK.",
        "..KWGWGWGWGWGK..",
        "..KGWGWGWGWGWK..",
        "...KKWGWGWGKK...",
        ".....KKKKKK.....",
        "................",
        "................"
    ]

    // Angled artist paintbrush with dark bristles
    public static let brush: [String] = [
        "................",
        "..KK............",
        ".KYYK...........",
        "..KYYK..........",
        "...KYYK.........",
        "....KYYK........",
        ".....KYYK.......",
        "......KGGK......",
        ".......KGGK.....",
        ".......KKKKK....",
        "........KKKKK...",
        "........KKKKKK..",
        ".........KKKKK..",
        "..........KKK...",
        "...........K....",
        "................"
    ]

    // Hand-cranked retro eggbeater / Electric Mixer
    public static let mixer: [String] = [
        "................",
        "....KKKKKKKK....",
        "...KGGGGGGGGK...",
        "...KGGGGGGGGK...",
        "....KKKKKKK.KK..",
        ".......K....K...",
        ".......K...KK...",
        "......KKK.......",
        ".....K.K.K......",
        "....K..K..K.....",
        "....K.K.K.K.....",
        "....K..K..K.....",
        ".....K.K.K......",
        "......KKK.......",
        "................",
        "................"
    ]

    // Tilted pouring Paint Bucket with splash drop
    public static let paintBucket: [String] = [
        "................",
        ".....KKKK.......",
        "....K....K......",
        "...K..KKKK......",
        "....KKWWWWKK....",
        "...KWWWWWWWWK...",
        "..KWWGGGGWWWWK..",
        "..KWWGGGGWWWK...",
        "...KWWWWWWWK....",
        "....KWWWWWK..K..",
        ".....KWWWK..KK..",
        "......KKK...KK..",
        ".............K..",
        "............KK..",
        "............KK..",
        "................"
    ]

    // Classic slanted two-tone pink & paper eraser
    public static let eraser: [String] = [
        "................",
        "................",
        ".......KKKKKK...",
        "......KRRRRRRK..",
        ".....KRRRRRRRK..",
        "....KRRRRRRRK...",
        "...KRRRRRRRK....",
        "..KWWWWWWWK.....",
        ".KWWWWWWWK......",
        ".KWWWWWWK.......",
        ".KWWWWWKK.......",
        ".KWWWWK.K.......",
        "..KKKKKK........",
        "................",
        "................",
        "................"
    ]

    // Bold classic serif capital "A"
    public static let alphabetA: [String] = [
        "................",
        ".......KK.......",
        "......KKKK......",
        ".....KK..KK.....",
        ".....KK..KK.....",
        "....KK....KK....",
        "....KK....KK....",
        "...KKKKKKKKKK...",
        "...KKKKKKKKKK...",
        "..KK........KK..",
        "..KK........KK..",
        "..KK........KK..",
        ".KKKK......KKKK.",
        "................",
        "................",
        "................"
    ]

    // Wooden-knob rubber stamp
    public static let stamp: [String] = [
        "................",
        "......KKKK......",
        ".....KYYYYK.....",
        ".....KYYYYK.....",
        "......KKKK......",
        ".......KK.......",
        "......KYYK......",
        ".....KYYYYK.....",
        "...KKKKKKKKKK...",
        "..KGGGGGGGGGGK..",
        "..KKKKKKKKKKKK..",
        "..KRRRRRRRRRRK..",
        "..KKKKKKKKKKKK..",
        "................",
        "................",
        "................"
    ]

    // Cute retro purple Moving Van truck
    public static let movingVan: [String] = [
        "................",
        "................",
        "................",
        ".KKKKKKKKK......",
        ".KPPPPPPPKKKK...",
        ".KPPPPPPPKWWKK..",
        ".KPPPPPPPKWWWK..",
        ".KPPPPPPPKKKKK..",
        ".KPPPPPPPKPPPK..",
        ".KKKKKKKKKKKKK..",
        "..KKK.....KKK...",
        "..KWK.....KWK...",
        "..KKK.....KKK...",
        "................",
        "................",
        "................"
    ]

    // Smiling retro Undo Guy face
    public static let undoGuy: [String] = [
        "................",
        "....KKKKKKKK....",
        "...KWWWWWWWWK...",
        "..KWWKKWWKKWWK..",
        ".KWWWKKWWKKWWWK.",
        ".KWWWWWWWWWWWWK.",
        ".KWWWWWWWWWWWWK.",
        ".KWWKWWWWWWKWWK.",
        ".KWWWKKKKKKWWWK.",
        ".KWWWWKRRKWWWWK.",
        "..KWWWWKKWWWWK..",
        "...KWWWWWWWWK...",
        "....KKKKKKKK....",
        "................",
        "................",
        "................"
    ]

    // Surprised "Uh-oh!" retro Undo Guy face (alternates on click!)
    public static let undoGuySurprised: [String] = [
        "................",
        "....KKKKKKKK....",
        "...KWWWWWWWWK...",
        "..KWWKKWWKKWWK..",
        ".KWWKWWKKWWKWWK.",
        ".KWWWKKWWKKWWWK.",
        ".KWWWWWWWWWWWWK.",
        ".KWWWWWKKWWWWWK.",
        ".KWWWWKRRKWWWWK.",
        ".KWWWWKRRKWWWWK.",
        "..KWWWWKKWWWWK..",
        "...KWWWWWWWWK...",
        "....KKKKKKKK....",
        "................",
        "................",
        "................"
    ]

    // Framed picture / Backgrounds / Sound Art icon
    public static let backgrounds: [String] = [
        "................",
        ".KKKKKKKKKKKKKK.",
        ".KWWWWWWWWWWWWK.",
        ".KWYYWWWWWWWWWK.",
        ".KWYYWWWWKKWWWK.",
        ".KWWWWWWKKKKWWK.",
        ".KWWKKWKKKKKKWK.",
        ".KWKKKKWKKKKKWK.",
        ".KGGGGGGGGGGGGK.",
        ".KGGGGGGGGGGGGK.",
        ".KKKKKKKKKKKKKK.",
        "................",
        "................",
        "................",
        "................",
        "................"
    ]

    // Idea Machine lightbulb
    public static let ideaBulb: [String] = [
        ".......K........",
        "..K...KKK...K...",
        "....KKYYYKK.....",
        "...KYYYYYYYK....",
        "..KYYWWYYYYYK...",
        "..KYYWYYYYYYK...",
        "..KYYYYYYYYYK...",
        "...KYYYYYYYK....",
        "....KKYYYKK.....",
        ".....KGGGK......",
        ".....KKKKK......",
        ".....KGGGK......",
        "......KKK.......",
        "................",
        "................",
        "................"
    ]

    // Classic Help '?' mark
    public static let helpQuestion: [String] = [
        "................",
        ".....KKKKKK.....",
        "....KKWWWWKK....",
        "...KK......KK...",
        "...KK......KK...",
        "..........KK....",
        "........KKK.....",
        ".......KK.......",
        ".......KK.......",
        "................",
        ".......KK.......",
        ".......KK.......",
        "................",
        "................",
        "................",
        "................"
    ]

    // Iconic Black Diamond '?' Surprise tile (bottom-right of classic tray!)
    public static let diamondQuestion: [String] = [
        ".......KK.......",
        "......KKKK......",
        ".....KKKKKK.....",
        "....KKKWWKKK....",
        "...KKWWKKWWKK...",
        "..KKWWKKKKWWKK..",
        ".KKKKKKKWKKKKKK.",
        "KKKKKKKWWKKKKKKK",
        "KKKKKKWWKKKKKKKK",
        ".KKKKKKWWKKKKKK.",
        "..KKKKKKKKKKKK..",
        "...KKKKWWKKKK...",
        "....KKKWWKKK....",
        ".....KKKKKK.....",
        "......KKKK......",
        ".......KK.......",
    ]

    // Crisp 1-bit pixel eyedropper
    public static let eyedropper: [String] = [
        "................",
        "..........KKK...",
        ".........KKKKK..",
        "........KKKKKK..",
        ".......KKKKKK...",
        "......KKKWWK....",
        ".....KKWWWK.....",
        "....KKWWWK......",
        "...KKWWWK.......",
        "..KKWWWK........",
        ".KKWWWK.........",
        ".KWWKK..........",
        ".KKK............",
        ".K..............",
        "................",
        "................"
    ]

    // Classic black-outlined white pointer arrow for color strip selection
    public static let pointerArrow: [String] = [
        "KK..............",
        "KWK.............",
        "KWWK............",
        "KWWWK...........",
        "KWWWWK..........",
        "KWWWWWK.........",
        "KWWWWWWK........",
        "KWWWWWWWK.......",
        "KWWWWWWWWK......",
        "KWWWWWKKKK......",
        "KWWKWWK.........",
        "KWK.KWWK........",
        "KK..KWWK........",
        ".....KWWK.......",
        ".....KKK........",
        "................"
    ]
}

/// Tiled early-90s Mac desktop wallpaper peeking around the crisp black-framed canvas in Retro 1991 Mode.
public struct RetroDesktopBackdropView: View {
    public let style: RetroBackdropStyle

    public init(style: RetroBackdropStyle) {
        self.style = style
    }

    public var body: some View {
        Canvas(opaque: true, rendersAsynchronously: false) { context, size in
            switch style {
            case .circuitBoard:
                drawCircuitBoard(in: context, size: size)
            case .classicGrayDither:
                drawGrayDither(in: context, size: size)
            case .tealGrid:
                drawTealGrid(in: context, size: size)
            case .midnightStars:
                drawMidnightStars(in: context, size: size)
            }
        }
        .ignoresSafeArea()
    }

    private func drawCircuitBoard(in context: GraphicsContext, size: CGSize) {
        // Deep emerald PCB substrate
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.02, green: 0.14, blue: 0.06)))

        let tile: CGFloat = 48
        let cols = Int(ceil(size.width / tile))
        let rows = Int(ceil(size.height / tile))
        let traceBright = Color(red: 0.16, green: 0.68, blue: 0.28)
        let traceDark = Color(red: 0.08, green: 0.42, blue: 0.16)
        let goldPad = Color(red: 0.86, green: 0.72, blue: 0.22)
        let chipBlack = Color(red: 0.05, green: 0.06, blue: 0.07)
        let pinSilver = Color(red: 0.76, green: 0.80, blue: 0.78)

        for r in 0...rows {
            for c in 0...cols {
                let ox = CGFloat(c) * tile
                let oy = CGFloat(r) * tile

                // Horizontal & vertical copper bus lines
                context.fill(Path(CGRect(x: ox, y: oy + 8, width: tile, height: 2)), with: .color(traceDark))
                context.fill(Path(CGRect(x: ox + 10, y: oy, width: 2, height: tile)), with: .color(traceDark))
                context.fill(Path(CGRect(x: ox, y: oy + 30, width: tile, height: 2)), with: .color(traceBright))
                context.fill(Path(CGRect(x: ox + 34, y: oy, width: 2, height: tile)), with: .color(traceBright))

                // Stepped retro trace dog-leg
                var trace = Path()
                trace.move(to: CGPoint(x: ox + 18, y: oy))
                trace.addLine(to: CGPoint(x: ox + 18, y: oy + 16))
                trace.addLine(to: CGPoint(x: ox + 26, y: oy + 24))
                trace.addLine(to: CGPoint(x: ox + 26, y: oy + tile))
                context.stroke(trace, with: .color(traceBright), lineWidth: 2)

                // Alternating DIP IC chip or solder pads
                if (r + c).isMultiple(of: 2) {
                    let chipRect = CGRect(x: ox + 14, y: oy + 14, width: 16, height: 20)
                    context.fill(Path(chipRect), with: .color(chipBlack))
                    context.stroke(Path(chipRect), with: .color(traceBright.opacity(0.6)), lineWidth: 1)
                    for pin in 0..<4 {
                        let py = oy + 17 + CGFloat(pin) * 4
                        context.fill(Path(CGRect(x: ox + 11, y: py, width: 3, height: 2)), with: .color(pinSilver))
                        context.fill(Path(CGRect(x: ox + 30, y: py, width: 3, height: 2)), with: .color(pinSilver))
                    }
                } else {
                    // Gold via rings
                    for (vx, vy) in [(ox + 10, oy + 30), (ox + 34, oy + 8), (ox + 26, oy + 38)] {
                        context.fill(Path(CGRect(x: vx - 2, y: vy - 2, width: 5, height: 5)), with: .color(goldPad))
                        context.fill(Path(CGRect(x: vx, y: vy, width: 1, height: 1)), with: .color(chipBlack))
                    }
                }
            }
        }
    }

    private func drawGrayDither(in context: GraphicsContext, size: CGSize) {
        // Classic 1991 50% alternating pixel checkerboard
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.72)))
        let step: CGFloat = 4
        let cols = Int(ceil(size.width / step))
        let rows = Int(ceil(size.height / step))
        var darkDots = Path()
        for r in 0..<rows {
            for c in 0..<cols where (r + c).isMultiple(of: 2) {
                darkDots.addRect(CGRect(x: CGFloat(c) * step, y: CGFloat(r) * step, width: step, height: step))
            }
        }
        context.fill(darkDots, with: .color(Color(white: 0.42)))
    }

    private func drawTealGrid(in context: GraphicsContext, size: CGSize) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.16, green: 0.44, blue: 0.48)))
        let step: CGFloat = 16
        var grid = Path()
        var x: CGFloat = 0
        while x < size.width {
            grid.addRect(CGRect(x: x, y: 0, width: 1, height: size.height))
            x += step
        }
        var y: CGFloat = 0
        while y < size.height {
            grid.addRect(CGRect(x: 0, y: y, width: size.width, height: 1))
            y += step
        }
        context.fill(grid, with: .color(Color(red: 0.25, green: 0.58, blue: 0.62)))
    }

    private func drawMidnightStars(in context: GraphicsContext, size: CGSize) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.05, green: 0.08, blue: 0.20)))
        let tile: CGFloat = 44
        let cols = Int(ceil(size.width / tile))
        let rows = Int(ceil(size.height / tile))
        for r in 0...rows {
            for c in 0...cols {
                let hash = (r &* 73856093) ^ (c &* 19349663)
                let sx = CGFloat(c) * tile + CGFloat(abs(hash) % 32) + 4
                let sy = CGFloat(r) * tile + CGFloat(abs(hash >> 4) % 32) + 4
                if abs(hash) % 3 == 0 {
                    // 3x3 retro cross star
                    context.fill(Path(CGRect(x: sx - 2, y: sy, width: 5, height: 1)), with: .color(.white))
                    context.fill(Path(CGRect(x: sx, y: sy - 2, width: 1, height: 5)), with: .color(.white))
                } else {
                    let starColor: Color = (abs(hash) % 5 == 0) ? Color(red: 1.0, green: 0.92, blue: 0.45) : Color(white: 0.82)
                    context.fill(Path(CGRect(x: sx, y: sy, width: 2, height: 2)), with: .color(starColor))
                }
            }
        }
    }
}
