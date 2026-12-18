import Foundation
import KidsArtCore
import Observation
import ProceduralBrushes

public enum PuppetExpression: String, Equatable, Sendable, Codable {
    case neutral
    case bigSmile
    case surprised
}

public struct PuppetPose: Equatable, Sendable, Codable {
    public var leftArmRaise: Double = 0.0   // 0..1
    public var rightArmRaise: Double = 0.0  // 0..1
    public var jumpHeight: Double = 0.0     // 0..1
    public var wiggleOffset: Double = 0.0   // -1..1
    public var headBob: Double = 0.0        // -1..1
    public var expression: PuppetExpression = .neutral
    public var discoActive: Bool = false

    public init() {}

    public mutating func apply(_ action: PuppetAction) {
        switch action {
        case .waveLeft:
            leftArmRaise = leftArmRaise > 0.5 ? 0.0 : 1.0
        case .waveRight:
            rightArmRaise = rightArmRaise > 0.5 ? 0.0 : 1.0
        case .jump:
            jumpHeight = 1.0
        case .danceWiggle:
            wiggleOffset = wiggleOffset >= 0 ? -1.0 : 1.0
        case .spinHead:
            headBob = headBob >= 0 ? -1.0 : 1.0
        case .bigSmile:
            expression = .bigSmile
        case .surprised:
            expression = .surprised
        case .discoLights:
            discoActive.toggle()
        }
    }

    /// Advances decay physics by one step; returns `true` only if the pose visibly changed.
    @discardableResult
    public mutating func decayStep() -> Bool {
        let prev = self
        jumpHeight = jumpHeight > 0.01 ? max(0.0, jumpHeight - 0.14) : 0.0
        wiggleOffset = abs(wiggleOffset) > 0.02 ? wiggleOffset * 0.82 : 0.0
        headBob = abs(headBob) > 0.02 ? headBob * 0.85 : 0.0
        return self != prev
    }
}

public struct PuppetKeyEvent: Equatable, Sendable, Codable {
    public var timeOffset: TimeInterval
    public var action: PuppetAction

    public init(timeOffset: TimeInterval, action: PuppetAction) {
        self.timeOffset = timeOffset
        self.action = action
    }
}

/// Live keyboard-performed Digital Puppet Theater with performance recording & frame rendering.
@Observable
@MainActor
public final class DigitalPuppetsSession {
    public static let defaultWidth = 800
    public static let defaultHeight = 600

    public var character: PuppetCharacterID = .roboBop
    /// Number of puppets performing together on stage (1 = Solo, 2 = Duet, 3 = Full Trio Band).
    public var castCount: Int = 1
    public var backdropScene: BackgroundSceneID = .starryNight
    /// Optional custom stage backdrop copied from the user's Paint canvas.
    public var customBackdrop: PixelBuffer?
    public var customBodyColor: RGBAColor?
    public var pose: PuppetPose = PuppetPose()
    public var isRecording: Bool = false
    public private(set) var recordedEvents: [PuppetKeyEvent] = []
    public private(set) var recordingDuration: TimeInterval = 0

    private var recordStartTime: TimeInterval?
    private var cachedBackdropScene: BackgroundSceneID?
    private var cachedBackdropWidth: Int = 0
    private var cachedBackdropHeight: Int = 0
    private var cachedBackdropBuffer: PixelBuffer?

    public init() {}

    public func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    public func startRecording() {
        recordedEvents.removeAll()
        recordStartTime = ProcessInfo.processInfo.systemUptime
        recordingDuration = 0
        isRecording = true
    }

    public func stopRecording() {
        guard isRecording else { return }
        if let start = recordStartTime {
            recordingDuration = max(1.0, ProcessInfo.processInfo.systemUptime - start)
        }
        isRecording = false
        recordStartTime = nil
    }

    public func perform(_ action: PuppetAction) {
        pose.apply(action)
        if isRecording, let start = recordStartTime {
            let dt = ProcessInfo.processInfo.systemUptime - start
            recordedEvents.append(PuppetKeyEvent(timeOffset: dt, action: action))
            recordingDuration = max(recordingDuration, dt + 0.5)
        }
    }

    /// Returns `true` only if the puppet moved during this physics tick (0% idle redraws).
    @discardableResult
    public func tickPhysics() -> Bool {
        pose.decayStep()
    }

    /// Active ordered cast based on selected lead puppet and `castCount` (1...3).
    public var activeCast: [PuppetCharacterID] {
        let clamped = max(1, min(3, castCount))
        let others = PuppetCharacterID.allCases.filter { $0 != character }
        switch clamped {
        case 1:
            return [character]
        case 2:
            return [character, others[0]]
        default:
            // Center the lead puppet with both co-stars flanking left and right!
            return [others[0], character, others[1]]
        }
    }

    public func setCustomBackdrop(from source: PixelBuffer) {
        let targetW = Self.defaultWidth
        let targetH = Self.defaultHeight
        let scaled = PixelBuffer(width: targetW, height: targetH, fillColor: .white)
        for y in 0..<targetH {
            let sy = min(source.height - 1, (y * source.height) / targetH)
            for x in 0..<targetW {
                let sx = min(source.width - 1, (x * source.width) / targetW)
                scaled.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
            }
        }
        customBackdrop = scaled
    }

    public func clearCustomBackdrop() {
        customBackdrop = nil
    }

    private func cachedBackdrop(width: Int, height: Int) -> PixelBuffer {
        if let custom = customBackdrop {
            if custom.width == width && custom.height == height {
                return custom
            }
            let resized = PixelBuffer(width: width, height: height, fillColor: .white)
            for y in 0..<height {
                let sy = min(custom.height - 1, (y * custom.height) / height)
                for x in 0..<width {
                    let sx = min(custom.width - 1, (x * custom.width) / width)
                    resized.setPixel(x: x, y: y, color: custom.pixel(x: sx, y: sy))
                }
            }
            return resized
        }
        if let cached = cachedBackdropBuffer,
           cachedBackdropScene == backdropScene,
           cachedBackdropWidth == width,
           cachedBackdropHeight == height {
            return cached
        }
        let generated = BackgroundGenerator.generate(backdropScene, width: width, height: height)
        cachedBackdropScene = backdropScene
        cachedBackdropWidth = width
        cachedBackdropHeight = height
        cachedBackdropBuffer = generated
        return generated
    }

    public func renderCurrentFrame(
        width: Int = DigitalPuppetsSession.defaultWidth,
        height: Int = DigitalPuppetsSession.defaultHeight
    ) -> PixelBuffer {
        Self.renderPuppetStage(
            cast: activeCast,
            leadCharacter: character,
            backdropBuffer: cachedBackdrop(width: width, height: height),
            pose: pose,
            leadCustomBodyColor: customBodyColor
        )
    }

    /// Renders either the recorded puppet performance (or a lively 16-frame demo loop if no recording yet).
    public func renderPerformanceFrames(
        fps: Int = 10,
        width: Int = DigitalPuppetsSession.defaultWidth,
        height: Int = DigitalPuppetsSession.defaultHeight
    ) -> [PixelBuffer] {
        let eventsToReplay: [PuppetKeyEvent]
        let totalDuration: TimeInterval
        if recordedEvents.isEmpty {
            eventsToReplay = [
                PuppetKeyEvent(timeOffset: 0.1, action: .waveLeft),
                PuppetKeyEvent(timeOffset: 0.4, action: .jump),
                PuppetKeyEvent(timeOffset: 0.7, action: .bigSmile),
                PuppetKeyEvent(timeOffset: 1.0, action: .waveRight),
                PuppetKeyEvent(timeOffset: 1.3, action: .discoLights)
            ]
            totalDuration = 1.8
        } else {
            eventsToReplay = recordedEvents
            totalDuration = max(1.2, min(10.0, recordingDuration))
        }

        let backdrop = cachedBackdrop(width: width, height: height)
        let frameCount = max(8, Int((totalDuration * Double(fps)).rounded()))
        var simPose = PuppetPose()
        var nextEventIdx = 0
        var frames: [PixelBuffer] = []

        for i in 0..<frameCount {
            let t = Double(i) / Double(fps)
            while nextEventIdx < eventsToReplay.count && eventsToReplay[nextEventIdx].timeOffset <= t {
                simPose.apply(eventsToReplay[nextEventIdx].action)
                nextEventIdx += 1
            }
            frames.append(
                Self.renderPuppetStage(
                    cast: activeCast,
                    leadCharacter: character,
                    backdropBuffer: backdrop,
                    pose: simPose,
                    leadCustomBodyColor: customBodyColor
                )
            )
            simPose.decayStep()
        }
        return frames
    }

    /// Clean-room procedural rasterizer for all 3 articulated Digital Puppets.
    public static func renderPuppetFrame(
        character: PuppetCharacterID,
        backdropScene: BackgroundSceneID,
        pose: PuppetPose,
        width: Int = defaultWidth,
        height: Int = defaultHeight
    ) -> PixelBuffer {
        let backdrop = BackgroundGenerator.generate(backdropScene, width: width, height: height)
        return renderPuppetFrame(character: character, backdropBuffer: backdrop, pose: pose)
    }

    public static func renderPuppetFrame(
        character: PuppetCharacterID,
        backdropBuffer: PixelBuffer,
        pose: PuppetPose,
        customBodyColor: RGBAColor? = nil
    ) -> PixelBuffer {
        renderPuppetStage(
            cast: [character],
            leadCharacter: character,
            backdropBuffer: backdropBuffer,
            pose: pose,
            leadCustomBodyColor: customBodyColor
        )
    }

    /// Renders 1–3 articulated puppets together on stage over any backdrop buffer.
    public static func renderPuppetStage(
        cast: [PuppetCharacterID],
        leadCharacter: PuppetCharacterID,
        backdropBuffer: PixelBuffer,
        pose: PuppetPose,
        leadCustomBodyColor: RGBAColor? = nil
    ) -> PixelBuffer {
        let buffer = PixelBuffer(copying: backdropBuffer)
        let width = buffer.width
        let height = buffer.height

        // Optional Disco Spotlights!
        if pose.discoActive {
            let beams: [(Int, RGBAColor)] = [
                (width / 4, RGBAColor(r: 255, g: 0, b: 140, a: 70)),
                (width / 2, RGBAColor(r: 0, g: 240, b: 255, a: 70)),
                ((width * 3) / 4, RGBAColor(r: 255, g: 220, b: 0, a: 70))
            ]
            for (bx, col) in beams {
                _ = buffer.drawDisc(cx: bx, cy: height / 3, radius: height / 3, color: col)
            }
        }

        // Puppet stage curtains along bottom
        _ = buffer.drawRectangle(
            x0: 0, y0: height * 84 / 100, x1: width - 1, y1: height - 1,
            borderWidth: 4, strokeColor: RGBAColor(hex: 0x7F1D1D), fillMode: .solidFill, pattern: nil
        )

        let members = cast.isEmpty ? [leadCharacter] : Array(cast.prefix(3))
        let baseUnit = Double(min(width, height)) / 10.0
        let scale: Double
        let slotsX: [Int]
        switch members.count {
        case 1:
            scale = 1.0
            slotsX = [width / 2]
        case 2:
            scale = 0.78
            slotsX = [width * 30 / 100, width * 70 / 100]
        default:
            scale = 0.62
            slotsX = [width * 19 / 100, width / 2, width * 81 / 100]
        }

        let unit = max(12, Int((baseUnit * scale).rounded()))
        let armReachFactor = members.count > 1 ? 2.4 : 3.0

        for (idx, member) in members.enumerated() {
            let isLead = member == leadCharacter
            var memberPose = pose
            if !isLead {
                // Co-stars dance in playful mirror-harmony with the lead puppet!
                swap(&memberPose.leftArmRaise, &memberPose.rightArmRaise)
                memberPose.wiggleOffset = -pose.wiggleOffset * 0.85
                memberPose.headBob = -pose.headBob * 0.85
                memberPose.jumpHeight = pose.jumpHeight * 0.85
            }
            let cx = slotsX[idx] + Int((memberPose.wiggleOffset * Double(width) * 0.045).rounded())
            let cy = height * 56 / 100 - Int((memberPose.jumpHeight * Double(height) * 0.16).rounded())
            drawSinglePuppet(
                character: member,
                customBodyColor: isLead ? leadCustomBodyColor : nil,
                pose: memberPose,
                cx: cx,
                cy: cy,
                unit: unit,
                armReachFactor: armReachFactor,
                into: buffer
            )
        }

        return buffer
    }

    private static func drawSinglePuppet(
        character: PuppetCharacterID,
        customBodyColor: RGBAColor?,
        pose: PuppetPose,
        cx: Int,
        cy: Int,
        unit: Int,
        armReachFactor: Double = 3.0,
        into buffer: PixelBuffer
    ) {
        let (defaultBody, accentColor, defaultHead): (RGBAColor, RGBAColor, RGBAColor) = switch character {
        case .roboBop:
            (RGBAColor(hex: 0x94A3B8), RGBAColor(hex: 0x00C2D1), RGBAColor(hex: 0xCBD5E1))
        case .barnabyMonster:
            (RGBAColor(hex: 0x8A2BE2), RGBAColor(hex: 0x2ECC40), RGBAColor(hex: 0xA855F7))
        case .pipAstroCat:
            (RGBAColor(hex: 0xF8FAFC), RGBAColor(hex: 0xFF7B00), RGBAColor(hex: 0xFFA94D))
        }
        let bodyColor = customBodyColor ?? defaultBody
        let headColor = customBodyColor ?? defaultHead

        // Articulated Left & Right Arms
        let armReach = max(unit * 2, Int((Double(unit) * armReachFactor).rounded()))
        let leftHandY = cy + unit - Int((pose.leftArmRaise * Double(unit) * 2.4).rounded())
        let rightHandY = cy + unit - Int((pose.rightArmRaise * Double(unit) * 2.4).rounded())
        var arc = 0.0
        _ = buffer.drawStrokeSegment(
            from: (Double(cx - unit), Double(cy)),
            to: (Double(cx - armReach), Double(leftHandY)),
            strokeWidth: max(4, unit / 2), color: accentColor, arcDistance: &arc
        )
        _ = buffer.drawDisc(cx: cx - armReach, cy: leftHandY, radius: max(3, unit / 3), color: bodyColor)

        _ = buffer.drawStrokeSegment(
            from: (Double(cx + unit), Double(cy)),
            to: (Double(cx + armReach), Double(rightHandY)),
            strokeWidth: max(4, unit / 2), color: accentColor, arcDistance: &arc
        )
        _ = buffer.drawDisc(cx: cx + armReach, cy: rightHandY, radius: max(3, unit / 3), color: bodyColor)

        // Torso
        _ = buffer.drawRectangle(
            x0: cx - unit * 3 / 2, y0: cy - unit / 2,
            x1: cx + unit * 3 / 2, y1: cy + unit * 2 + unit / 2,
            borderWidth: max(2, unit / 14), strokeColor: .black, fillMode: .outline, pattern: nil
        )
        _ = buffer.drawRectangle(
            x0: cx - unit * 3 / 2 + 3, y0: cy - unit / 2 + 3,
            x1: cx + unit * 3 / 2 - 3, y1: cy + unit * 2 + unit / 2 - 3,
            borderWidth: 1, strokeColor: bodyColor, fillMode: .solidFill, pattern: nil
        )
        // Belly badge
        _ = buffer.drawDisc(cx: cx, cy: cy + unit, radius: max(4, unit / 2), color: accentColor)

        // Head (bobs left/right)
        let hx = cx + Int((pose.headBob * Double(unit) * 0.45).rounded())
        let hy = cy - unit * 2
        if character == .pipAstroCat {
            // Cat ears
            _ = buffer.drawDisc(cx: hx - unit, cy: hy - unit, radius: max(4, unit / 2), color: headColor)
            _ = buffer.drawDisc(cx: hx + unit, cy: hy - unit, radius: max(4, unit / 2), color: headColor)
        } else if character == .roboBop {
            // Antenna
            _ = buffer.drawRectangle(
                x0: hx - 3, y0: hy - unit * 2, x1: hx + 3, y1: hy - unit,
                borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil
            )
            _ = buffer.drawDisc(cx: hx, cy: hy - unit * 2, radius: max(3, unit / 3), color: RGBAColor(hex: 0xE52521))
        }

        _ = buffer.drawDisc(cx: hx, cy: hy, radius: max(6, unit * 4 / 3), color: headColor)

        // Eyes & Expression
        let eyeR = pose.expression == .surprised ? max(3, unit / 3) : max(2, unit / 4)
        _ = buffer.drawDisc(cx: hx - unit / 2, cy: hy - unit / 4, radius: eyeR, color: .white)
        _ = buffer.drawDisc(cx: hx + unit / 2, cy: hy - unit / 4, radius: eyeR, color: .white)
        _ = buffer.drawDisc(cx: hx - unit / 2, cy: hy - unit / 4, radius: max(2, eyeR / 2), color: .black)
        _ = buffer.drawDisc(cx: hx + unit / 2, cy: hy - unit / 4, radius: max(2, eyeR / 2), color: .black)

        switch pose.expression {
        case .neutral:
            _ = buffer.drawRectangle(
                x0: hx - unit / 2, y0: hy + unit / 3, x1: hx + unit / 2, y1: hy + unit / 2,
                borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil
            )
        case .bigSmile:
            _ = buffer.drawOval(
                x0: hx - unit * 2 / 3, y0: hy + unit / 4, x1: hx + unit * 2 / 3, y1: hy + unit * 3 / 4,
                borderWidth: 1, strokeColor: RGBAColor(hex: 0xE52521), fillMode: .solidFill, pattern: nil
            )
        case .surprised:
            _ = buffer.drawDisc(cx: hx, cy: hy + unit / 2, radius: max(3, unit / 3), color: .black)
        }
    }
}
