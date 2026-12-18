import Foundation
import KidsArtCore
import Observation
import ProceduralBrushes

public enum SlideSourceKind: String, Sendable, Codable {
    case painting
    case moopie
    case stampimator
    case digitalPuppet
}

public struct SlideShowItem: Identifiable, Sendable {
    public let id: UUID
    public var title: String
    public var sourceKind: SlideSourceKind
    /// 1 frame for a static painting, or N frames for an animated Moopie / Stampimator / Puppet clip.
    public var frames: [PixelBuffer]
    public var durationSeconds: Double
    public var transition: SlideTransition
    public var spokenNarration: String
    /// Optional child-recorded 44.1 kHz mono WAV voiceover for this slide.
    public var recordedAudioWAV: Data?

    public init(
        id: UUID = UUID(),
        title: String,
        sourceKind: SlideSourceKind,
        frames: [PixelBuffer],
        durationSeconds: Double = 2.5,
        transition: SlideTransition = .crossDissolve,
        spokenNarration: String = "",
        recordedAudioWAV: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.sourceKind = sourceKind
        self.frames = frames.isEmpty ? [PixelBuffer(width: 800, height: 600, fillColor: .white)] : frames
        self.durationSeconds = max(0.5, durationSeconds)
        self.transition = transition
        self.spokenNarration = spokenNarration
        self.recordedAudioWAV = recordedAudioWAV
    }

    public var thumbnail: PixelBuffer { frames[0] }
}

/// Renders classic Kid Pix SlideShow transitions between two equally-sized PixelBuffers.
public enum SlideTransitionRenderer {
    public static func blend(
        from src: PixelBuffer,
        to dst: PixelBuffer,
        transition: SlideTransition,
        progress rawProgress: Double
    ) -> PixelBuffer {
        let t = min(1.0, max(0.0, rawProgress))
        let w = dst.width
        let h = dst.height
        let out = PixelBuffer(width: w, height: h, fillColor: .white)

        if transition == .cut || t >= 0.999 {
            return PixelBuffer(copying: dst)
        }
        if t <= 0.001 {
            return PixelBuffer(copying: src)
        }

        switch transition {
        case .cut:
            return PixelBuffer(copying: dst)

        case .crossDissolve:
            let alpha = Int((t * 255.0).rounded())
            let inv = 255 - alpha
            for y in 0..<h {
                for x in 0..<w {
                    let a = src.pixel(x: x, y: y)
                    let b = dst.pixel(x: x, y: y)
                    out.setPixel(
                        x: x, y: y,
                        color: RGBAColor(
                            r: UInt8((Int(a.r) * inv + Int(b.r) * alpha) / 255),
                            g: UInt8((Int(a.g) * inv + Int(b.g) * alpha) / 255),
                            b: UInt8((Int(a.b) * inv + Int(b.b) * alpha) / 255),
                            a: 255
                        )
                    )
                }
            }

        case .wipeLeft:
            let splitX = Int((Double(w) * t).rounded())
            for y in 0..<h {
                for x in 0..<w {
                    out.setPixel(x: x, y: y, color: x < splitX ? dst.pixel(x: x, y: y) : src.pixel(x: x, y: y))
                }
            }

        case .irisCircle:
            let cx = Double(w) * 0.5
            let cy = Double(h) * 0.5
            let maxR = hypot(cx, cy)
            let curR = maxR * t
            let curRSq = curR * curR
            for y in 0..<h {
                let dy = Double(y) - cy
                for x in 0..<w {
                    let dx = Double(x) - cx
                    let inside = (dx * dx + dy * dy) <= curRSq
                    out.setPixel(x: x, y: y, color: inside ? dst.pixel(x: x, y: y) : src.pixel(x: x, y: y))
                }
            }

        case .starWipe:
            let cx = Double(w) * 0.5
            let cy = Double(h) * 0.5
            let maxR = hypot(cx, cy) * 1.45
            let curR = maxR * t
            for y in 0..<h {
                let dy = Double(y) - cy
                for x in 0..<w {
                    let dx = Double(x) - cx
                    let dist = hypot(dx, dy)
                    let angle = atan2(dy, dx)
                    // 5-pointed star boundary modulation
                    let starFactor = 0.62 + 0.38 * cos(5.0 * (angle + Double.pi * 0.5))
                    let inside = dist <= curR * starFactor
                    out.setPixel(x: x, y: y, color: inside ? dst.pixel(x: x, y: y) : src.pixel(x: x, y: y))
                }
            }

        case .firecracker:
            let cx = Double(w) * 0.5
            let cy = Double(h) * 0.5
            let maxR = hypot(cx, cy) * 1.35
            let blastR = maxR * t
            let ringWidth = max(14.0, Double(min(w, h)) * 0.08)
            let sparkYellow = RGBAColor(hex: 0xFFD500)
            let sparkOrange = RGBAColor(hex: 0xFF5500)
            for y in 0..<h {
                let dy = Double(y) - cy
                for x in 0..<w {
                    let dx = Double(x) - cx
                    let dist = hypot(dx, dy)
                    let angle = atan2(dy, dx)
                    let spike = 0.78 + 0.22 * cos(12.0 * angle)
                    let edge = blastR * spike
                    if dist <= edge - ringWidth {
                        out.setPixel(x: x, y: y, color: dst.pixel(x: x, y: y))
                    } else if dist <= edge {
                        // Fiery comic starburst shockwave ring
                        let band = Int((angle + Double.pi) * 6.0) % 2 == 0
                        out.setPixel(x: x, y: y, color: band ? sparkYellow : sparkOrange)
                    } else {
                        out.setPixel(x: x, y: y, color: src.pixel(x: x, y: y))
                    }
                }
            }

        case .checkerboard:
            let tile = max(16, min(w, h) / 12)
            for y in 0..<h {
                let ty = y / tile
                for x in 0..<w {
                    let tx = x / tile
                    let threshold = ((tx + ty) % 2 == 0) ? 0.35 : 0.72
                    let useDst = t >= threshold
                    out.setPixel(x: x, y: y, color: useDst ? dst.pixel(x: x, y: y) : src.pixel(x: x, y: y))
                }
            }

        case .curtains:
            let halfOpen = Int((Double(w) * 0.5 * t).rounded())
            let midX = w / 2
            for y in 0..<h {
                for x in 0..<w {
                    let revealed = abs(x - midX) <= halfOpen
                    out.setPixel(x: x, y: y, color: revealed ? dst.pixel(x: x, y: y) : src.pixel(x: x, y: y))
                }
            }
        }

        return out
    }
}

/// Real-time retro CRT playback filter applied inside Wacky TV.
public enum WackyTVFilter {
    public static func apply(_ effect: WackyTVEffect, to buffer: PixelBuffer) -> PixelBuffer {
        switch effect {
        case .normal, .reverse:
            return buffer
        case .upsideDown:
            let copy = PixelBuffer(copying: buffer)
            copy.flipVertical()
            return copy
        case .mirrorFlip:
            let copy = PixelBuffer(copying: buffer)
            copy.flipHorizontal()
            return copy
        case .kaleidoscope:
            let copy = PixelBuffer(copying: buffer)
            _ = ElectricMixerEngine.apply(mode: .kaleidoscopeFold, to: copy, seed: 1)
            return copy
        }
    }
}

/// Storyboard controller managing ordered slides (paintings, Moopies, Stampimator, Puppets),
/// playback timelines, and export preparation.
@Observable
@MainActor
public final class SlideShowSession {
    public static let exportWidth = 800
    public static let exportHeight = 600

    public var slides: [SlideShowItem] = []
    public var selectedSlideID: UUID?

    public init() {}

    public func addPaintingSlide(
        from buffer: PixelBuffer,
        title: String = "My Painting",
        recordedAudioWAV: Data? = nil
    ) {
        let scaled = Self.resize(buffer, width: Self.exportWidth, height: Self.exportHeight)
        let item = SlideShowItem(
            title: title,
            sourceKind: .painting,
            frames: [scaled],
            durationSeconds: 2.5,
            transition: .crossDissolve,
            recordedAudioWAV: recordedAudioWAV
        )
        slides.append(item)
        selectedSlideID = item.id
    }

    public func addAnimatedSlide(
        frames: [PixelBuffer],
        title: String,
        sourceKind: SlideSourceKind,
        durationSeconds: Double = 2.4,
        transition: SlideTransition = .irisCircle
    ) {
        let normalized = frames.map { Self.resize($0, width: Self.exportWidth, height: Self.exportHeight) }
        let item = SlideShowItem(
            title: title,
            sourceKind: sourceKind,
            frames: normalized,
            durationSeconds: durationSeconds,
            transition: transition
        )
        slides.append(item)
        selectedSlideID = item.id
    }

    public func moveSlide(id: UUID, offset: Int) {
        guard let idx = slides.firstIndex(where: { $0.id == id }) else { return }
        let target = idx + offset
        guard slides.indices.contains(target) else { return }
        slides.swapAt(idx, target)
    }

    public func duplicateSlide(id: UUID) {
        guard let idx = slides.firstIndex(where: { $0.id == id }) else { return }
        let orig = slides[idx]
        let copy = SlideShowItem(
            title: "\(orig.title) Copy",
            sourceKind: orig.sourceKind,
            frames: orig.frames.map { PixelBuffer(copying: $0) },
            durationSeconds: orig.durationSeconds,
            transition: orig.transition,
            spokenNarration: orig.spokenNarration,
            recordedAudioWAV: orig.recordedAudioWAV
        )
        slides.insert(copy, at: idx + 1)
        selectedSlideID = copy.id
    }

    public func deleteSlide(id: UUID) {
        slides.removeAll { $0.id == id }
        if selectedSlideID == id {
            selectedSlideID = slides.first?.id
        }
    }

    /// Expands all slides and inter-slide transitions into a flat sequence of frames at `fps`
    /// along with optional TTS narrations, recorded WAV voiceovers, and exact slide start frame indices.
    public func buildFlattenedTimeline(
        fps: Int = 10
    ) -> (frames: [PixelBuffer], narrationsByFrame: [Int: String], audioClipsByFrame: [Int: Data], slideStartFrames: [Int]) {
        guard !slides.isEmpty else { return ([], [:], [:], []) }
        let safeFPS = max(4, min(30, fps))
        let transitionFrameCount = max(2, safeFPS / 2) // 0.5s transition

        var output: [PixelBuffer] = []
        var narrations: [Int: String] = [:]
        var audioClips: [Int: Data] = [:]
        var slideStarts: [Int] = []

        for (slideIndex, slide) in slides.enumerated() {
            if slideIndex > 0, let prevLast = output.last, slide.transition != .cut {
                let nextFirst = slide.frames[0]
                for step in 1...transitionFrameCount {
                    let progress = Double(step) / Double(transitionFrameCount + 1)
                    output.append(
                        SlideTransitionRenderer.blend(
                            from: prevLast,
                            to: nextFirst,
                            transition: slide.transition,
                            progress: progress
                        )
                    )
                }
            }

            let slideStartFrame = output.count
            slideStarts.append(slideStartFrame)
            let trimmedNote = slide.spokenNarration.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedNote.isEmpty {
                narrations[slideStartFrame] = trimmedNote
            }
            if let wav = slide.recordedAudioWAV, !wav.isEmpty {
                audioClips[slideStartFrame] = wav
            }

            let holdFrames = max(4, Int((slide.durationSeconds * Double(safeFPS)).rounded()))
            for f in 0..<holdFrames {
                let srcFrame = slide.frames[f % slide.frames.count]
                output.append(srcFrame)
            }
        }

        return (output, narrations, audioClips, slideStarts)
    }

    public static func resize(_ source: PixelBuffer, width: Int, height: Int) -> PixelBuffer {
        if source.width == width && source.height == height {
            return PixelBuffer(copying: source)
        }
        let out = PixelBuffer(width: width, height: height, fillColor: .white)
        for y in 0..<height {
            let sy = (y * source.height) / max(1, height)
            for x in 0..<width {
                let sx = (x * source.width) / max(1, width)
                out.setPixel(x: x, y: y, color: source.pixel(x: sx, y: sy))
            }
        }
        return out
    }
}
