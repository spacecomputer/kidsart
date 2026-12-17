import Foundation
import KidsArtCore
import Observation
import ProceduralBrushes
import StampKit

public struct PathPoint: Equatable, Sendable, Codable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct StampActor: Identifiable, Equatable, Sendable, Codable {
    public let id: UUID
    public var stampID: String
    public var name: String
    public var sizeTier: StampSizeTier
    public var loopMode: StampPathLoopMode
    public var path: [PathPoint]

    public init(
        id: UUID = UUID(),
        stampID: String,
        name: String,
        sizeTier: StampSizeTier = .medium,
        loopMode: StampPathLoopMode = .bounce,
        path: [PathPoint]
    ) {
        self.id = id
        self.stampID = stampID
        self.name = name
        self.sizeTier = sizeTier
        self.loopMode = loopMode
        self.path = path
    }

    /// Evaluates the actor's `(x, y)` coordinate at normalized animation time `t ∈ [0, 1]`.
    public func position(atNormalizedTime t: Double) -> PathPoint {
        guard !path.isEmpty else { return PathPoint(x: 400, y: 300) }
        guard path.count > 1 else { return path[0] }

        let wrapped = t - floor(t)
        let effectiveT: Double
        switch loopMode {
        case .loop:
            effectiveT = wrapped
        case .bounce, .hopAndBounce:
            effectiveT = wrapped < 0.5 ? (wrapped * 2.0) : ((1.0 - wrapped) * 2.0)
        }

        let scaled = effectiveT * Double(path.count - 1)
        let idx0 = min(path.count - 1, max(0, Int(floor(scaled))))
        let idx1 = min(path.count - 1, idx0 + 1)
        let frac = scaled - Double(idx0)

        let p0 = path[idx0]
        let p1 = path[idx1]
        let bx = p0.x + (p1.x - p0.x) * frac
        var by = p0.y + (p1.y - p0.y) * frac

        if loopMode == .hopAndBounce {
            by -= abs(sin(wrapped * 6.0 * Double.pi)) * 28.0
        }
        return PathPoint(x: bx, y: by)
    }
}

/// Path-based animation stage allowing up to 6 animated Rubber Stamp actors to glide, bounce,
/// and hop along recorded paths simultaneously.
@Observable
@MainActor
public final class StampimatorSession {
    public static let defaultWidth = 800
    public static let defaultHeight = 600
    public static let maxActors = 6

    public let width: Int
    public let height: Int
    public var backdrop: PixelBuffer
    public var actors: [StampActor] = []
    public var selectedActorID: UUID?
    public var isPlaying: Bool = true
    public var normalizedTime: Double = 0.0
    public var showPathGuides: Bool = true

    public init(
        width: Int = StampimatorSession.defaultWidth,
        height: Int = StampimatorSession.defaultHeight,
        initialBackdropScene: BackgroundSceneID = .sunnyMeadow
    ) {
        self.width = width
        self.height = height
        self.backdrop = BackgroundGenerator.generate(initialBackdropScene, width: width, height: height)
    }

    public func setBackdrop(scene: BackgroundSceneID) {
        backdrop = BackgroundGenerator.generate(scene, width: width, height: height)
    }

    public func setBackdrop(fromCanvas source: PixelBuffer) {
        let resized = PixelBuffer(width: width, height: height, fillColor: .white)
        for y in 0..<height {
            let sy = (y * source.height) / max(1, height)
            for x in 0..<width {
                let sx = (x * source.width) / max(1, width)
                resized.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
            }
        }
        backdrop = resized
    }

    @discardableResult
    public func addActor(
        stamp: StampItem,
        at point: PathPoint = PathPoint(x: 400, y: 300),
        sizeTier: StampSizeTier = .medium,
        loopMode: StampPathLoopMode = .hopAndBounce
    ) -> StampActor? {
        guard actors.count < Self.maxActors else { return nil }
        let actor = StampActor(
            stampID: stamp.id,
            name: stamp.name,
            sizeTier: sizeTier,
            loopMode: loopMode,
            path: [point]
        )
        actors.append(actor)
        selectedActorID = actor.id
        return actor
    }

    public func startRecordingPath(for actorID: UUID, at point: PathPoint) {
        guard let idx = actors.firstIndex(where: { $0.id == actorID }) else { return }
        actors[idx].path = [point]
        selectedActorID = actorID
    }

    public func appendPathPoint(for actorID: UUID, point: PathPoint) {
        guard let idx = actors.firstIndex(where: { $0.id == actorID }) else { return }
        if let last = actors[idx].path.last, hypot(point.x - last.x, point.y - last.y) < 4.0 {
            return
        }
        actors[idx].path.append(point)
    }

    public func removeActor(id: UUID) {
        actors.removeAll { $0.id == id }
        if selectedActorID == id {
            selectedActorID = actors.last?.id
        }
    }

    public func advance(deltaSeconds: Double, cycleDuration: Double = 3.2) {
        guard isPlaying else { return }
        normalizedTime = (normalizedTime + deltaSeconds / max(0.5, cycleDuration))
            .truncatingRemainder(dividingBy: 1.0)
    }

    public func renderFrame(
        atNormalizedTime t: Double,
        stampLibrary: StampLibrary,
        includeGuides: Bool = false
    ) -> PixelBuffer {
        let frame = PixelBuffer(copying: backdrop)

        if includeGuides {
            for actor in actors where actor.path.count >= 2 {
                let guideColor = actor.id == selectedActorID
                    ? RGBAColor(hex: 0xFF0055)
                    : RGBAColor(hex: 0xFFFFFF, alpha: 180)
                var arc = 0.0
                for i in 1..<actor.path.count {
                    _ = frame.drawStrokeSegment(
                        from: (actor.path[i - 1].x, actor.path[i - 1].y),
                        to: (actor.path[i].x, actor.path[i].y),
                        strokeWidth: 3,
                        color: guideColor,
                        style: .dashed,
                        arcDistance: &arc
                    )
                }
            }
        }

        for actor in actors {
            guard let stamp = stampLibrary.stamp(withID: actor.stampID) else { continue }
            let pos = actor.position(atNormalizedTime: t)
            _ = stamp.stamp(
                centeredAt: Int(pos.x.rounded()),
                cy: Int(pos.y.rounded()),
                sizeTier: actor.sizeTier,
                into: frame
            )
        }
        return frame
    }

    /// Renders a full looping sequence of frames for SlideShow, Wacky TV, or GIF/MP4 export.
    public func renderLoopFrames(frameCount: Int = 24, stampLibrary: StampLibrary) -> [PixelBuffer] {
        let safeCount = max(2, frameCount)
        return (0..<safeCount).map { i in
            let t = Double(i) / Double(safeCount)
            return renderFrame(atNormalizedTime: t, stampLibrary: stampLibrary, includeGuides: false)
        }
    }
}
