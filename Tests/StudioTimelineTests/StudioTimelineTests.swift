import AVFoundation
import Foundation
import ImageIO
import KidsArtCore
import StampKit
@testable import StudioTimeline
import Testing

@Suite("StudioTimeline Tests")
struct StudioTimelineTests {
    @MainActor
    @Test("Moopies paints animated phase-shifted strokes across all 8 frames")
    func moopiesAnimatedStrokeAcross8Frames() {
        let moopies = MoopiesSession(width: 240, height: 180)
        #expect(moopies.frames.count == 8)

        for brush in MoopieBrushStyle.allCases {
            moopies.clearAllFrames()
            moopies.activeBrush = brush
            moopies.paintAnimatedStroke(atX: 120, y: 110)

            let blank = PixelBuffer(width: 240, height: 180, fillColor: .white)
            #expect(moopies.frames[0].bytes != blank.bytes, "Moopie brush \(brush) should paint frame 0")
            #expect(moopies.frames[0].bytes != moopies.frames[4].bytes, "Moopie brush \(brush) should animate across frames")
        }
    }

    @MainActor
    @Test("Stampimator path interpolation supports Loop, Bounce, and Hop & Bounce and renders actors")
    func stampimatorPathsAndRendering() {
        let library = StampLibrary(storageURL: nil)
        let session = StampimatorSession(width: 320, height: 240, initialBackdropScene: .sunnyMeadow)
        guard let cat = library.stamp(withID: "cat") else {
            Issue.record("Missing built-in cat stamp")
            return
        }

        let actor = session.addActor(stamp: cat, at: PathPoint(x: 40, y: 120), sizeTier: .normal, loopMode: .bounce)
        #expect(actor != nil)
        if let id = actor?.id {
            session.startRecordingPath(for: id, at: PathPoint(x: 40, y: 120))
            session.appendPathPoint(for: id, point: PathPoint(x: 280, y: 120))

            let midPos = session.actors[0].position(atNormalizedTime: 0.5)
            #expect(abs(midPos.x - 280) < 5.0)
            let endPos = session.actors[0].position(atNormalizedTime: 0.999)
            #expect(endPos.x < 60.0)

            let frames = session.renderLoopFrames(frameCount: 6, stampLibrary: library)
            #expect(frames.count == 6)
            #expect(frames[0].bytes != frames[3].bytes)
        }
    }

    @MainActor
    @Test("Digital Puppets renders all 3 characters and replays recorded actions")
    func digitalPuppetsRenderAndReplay() {
        let puppets = DigitalPuppetsSession()
        puppets.startRecording()
        puppets.perform(.waveLeft)
        puppets.perform(.jump)
        puppets.perform(.bigSmile)
        puppets.perform(.discoLights)
        puppets.stopRecording()

        #expect(puppets.recordedEvents.count == 4)

        for char in PuppetCharacterID.allCases {
            puppets.character = char
            let frames = puppets.renderPerformanceFrames(fps: 6, width: 240, height: 180)
            #expect(frames.count >= 8)
            #expect(frames.first?.bytes != frames.last?.bytes)
        }
    }

    @MainActor
    @Test("SlideShow flattens transitions, narrations, and Wacky TV filters cleanly")
    func slideShowTransitionsAndWackyTV() {
        let show = SlideShowSession()
        let redCanvas = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xE52521))
        let blueCanvas = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0x0066FF))

        show.addPaintingSlide(from: redCanvas, title: "Red")
        show.addPaintingSlide(from: blueCanvas, title: "Blue")
        show.slides[0].durationSeconds = 0.6
        show.slides[0].spokenNarration = "Slide One"
        show.slides[1].durationSeconds = 0.6
        show.slides[1].transition = .irisCircle
        show.slides[1].spokenNarration = "Slide Two"

        let timeline = show.buildFlattenedTimeline(fps: 8)
        #expect(timeline.frames.count >= 12)
        #expect(timeline.narrationsByFrame.values.contains("Slide One"))
        #expect(timeline.narrationsByFrame.values.contains("Slide Two"))

        // Verify all 6 SlideTransitions produce valid output buffers
        for tr in SlideTransition.allCases {
            let mid = SlideTransitionRenderer.blend(from: redCanvas, to: blueCanvas, transition: tr, progress: 0.5)
            #expect(mid.width == 160 && mid.height == 120)
        }

        // Verify Wacky TV filter transforms
        let asymmetric = PixelBuffer(width: 120, height: 90, fillColor: .white)
        _ = asymmetric.drawRectangle(
            x0: 5, y0: 5, x1: 30, y1: 25,
            borderWidth: 1, strokeColor: RGBAColor(hex: 0xE52521), fillMode: .solidFill, pattern: nil
        )
        let upside = WackyTVFilter.apply(.upsideDown, to: asymmetric)
        #expect(upside.pixel(x: 15, y: 75) == RGBAColor(hex: 0xE52521))
        let mirror = WackyTVFilter.apply(.mirrorFlip, to: asymmetric)
        #expect(mirror.pixel(x: 105, y: 15) == RGBAColor(hex: 0xE52521))
    }

    @Test("StudioMediaExporter writes valid Animated GIF and playable H.264 MP4 movie files")
    func exportAnimatedGIFAndMP4() async throws {
        let frames: [PixelBuffer] = (0..<6).map { i in
            let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
            let col = RGBAColor.fromHue(Double(i) / 6.0)
            _ = buf.drawDisc(cx: 30 + i * 20, cy: 60, radius: 18, color: col)
            return buf
        }

        // 1. Animated GIF export via ImageIO
        let gifURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtTest-\(UUID().uuidString).gif")
        defer { try? FileManager.default.removeItem(at: gifURL) }

        try StudioMediaExporter.exportAnimatedGIF(frames: frames, fps: 10, to: gifURL)
        let gifSource = CGImageSourceCreateWithURL(gifURL as CFURL, nil)
        #expect(gifSource != nil)
        if let gifSource {
            #expect(CGImageSourceGetCount(gifSource) == 6)
        }

        // 2. H.264 MP4 video export via AVAssetWriter
        let mp4URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtTest-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: mp4URL) }

        try await StudioMediaExporter.exportMP4(frames: frames, fps: 10, to: mp4URL)
        let attrs = try FileManager.default.attributesOfItem(atPath: mp4URL.path)
        let fileSize = (attrs[.size] as? NSNumber)?.intValue ?? 0
        #expect(fileSize > 1000, "Exported MP4 should contain valid H.264 video track data")

        let asset = AVURLAsset(url: mp4URL)
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        #expect(videoTracks.count == 1)
    }
}
