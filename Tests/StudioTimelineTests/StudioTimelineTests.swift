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

        // 3. Empty frames error handling for both GIF and MP4
        let emptyURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtEmpty-\(UUID().uuidString).gif")
        #expect(throws: StudioExportError.self) {
            try StudioMediaExporter.exportAnimatedGIF(frames: [], fps: 10, to: emptyURL)
        }
        await #expect(throws: StudioExportError.self) {
            try await StudioMediaExporter.exportMP4(frames: [], fps: 10, to: emptyURL)
        }

        // 4. Odd dimensions (161x121) clamp cleanly to even H.264 dimensions (160x120)
        let oddFrames = [PixelBuffer(width: 161, height: 121, fillColor: RGBAColor(hex: 0x2ECC40))]
        let oddMP4 = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtOdd-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: oddMP4) }
        try await StudioMediaExporter.exportMP4(frames: oddFrames, fps: 10, to: oddMP4)
        let oddAsset = AVURLAsset(url: oddMP4)
        let oddTracks = try await oddAsset.loadTracks(withMediaType: .video)
        #expect(oddTracks.count == 1)
    }

    @MainActor
    @Test("Audit edge cases: Moopies onion skin, Stampimator 6-actor cap, SlideShow ops, and Wacky TV Kaleidoscope")
    func studioEdgeCases() {
        // 1. Moopies Onion Skin blends previous frame into blank white regions of current frame
        let moopies = MoopiesSession(width: 120, height: 90)
        _ = moopies.frames[0].drawDisc(cx: 60, cy: 45, radius: 15, color: RGBAColor(hex: 0xE52521))
        moopies.currentFrameIndex = 1
        moopies.onionSkinEnabled = false
        #expect(moopies.currentRenderedBuffer().pixel(x: 60, y: 45) == .white)
        moopies.onionSkinEnabled = true
        #expect(moopies.currentRenderedBuffer().pixel(x: 60, y: 45) != .white)

        // 2. Stampimator enforces max 6 actors, supports hopAndBounce, and rescales canvas backdrops
        let lib = StampLibrary(storageURL: nil)
        let stampimator = StampimatorSession(width: 200, height: 150)
        guard let cat = lib.stamp(withID: "cat") else { return }
        for i in 0..<6 {
            #expect(stampimator.addActor(stamp: cat, at: PathPoint(x: Double(20 + i * 20), y: 75)) != nil)
        }
        #expect(stampimator.addActor(stamp: cat, at: PathPoint(x: 100, y: 75)) == nil)

        let hopActor = StampActor(
            stampID: "cat", name: "Hopper", loopMode: .hopAndBounce,
            path: [PathPoint(x: 20, y: 100), PathPoint(x: 180, y: 100)]
        )
        let hoppedPos = hopActor.position(atNormalizedTime: 1.0 / 12.0)
        #expect(hoppedPos.y < 95.0, "hopAndBounce should hop upward above the straight path")

        let bigCanvas = PixelBuffer(width: 400, height: 300, fillColor: RGBAColor(hex: 0xFFD500))
        stampimator.setBackdrop(fromCanvas: bigCanvas)
        #expect(stampimator.backdrop.pixel(x: 100, y: 75) == RGBAColor(hex: 0xFFD500))

        // 3. SlideShow reorder, duplicate, delete, and empty timeline
        let show = SlideShowSession()
        let emptyTimeline = show.buildFlattenedTimeline(fps: 10)
        #expect(emptyTimeline.frames.isEmpty)

        show.addPaintingSlide(from: PixelBuffer(width: 100, height: 80, fillColor: .black), title: "First")
        show.addPaintingSlide(from: PixelBuffer(width: 100, height: 80, fillColor: .white), title: "Second")
        let firstID = show.slides[0].id
        show.moveSlide(id: firstID, offset: 1)
        #expect(show.slides[1].id == firstID)
        show.duplicateSlide(id: firstID)
        #expect(show.slides.count == 3)
        show.deleteSlide(id: firstID)
        #expect(show.slides.count == 2)

        // 4. Wacky TV Kaleidoscope mirrors top-left pixel symmetrically across all 4 quadrants
        let asym = PixelBuffer(width: 120, height: 90, fillColor: .white)
        _ = asym.drawDisc(cx: 20, cy: 18, radius: 6, color: RGBAColor(hex: 0x8A2BE2))
        let kaleido = WackyTVFilter.apply(.kaleidoscope, to: asym)
        #expect(kaleido.pixel(x: 20, y: 18) == RGBAColor(hex: 0x8A2BE2))
        #expect(kaleido.pixel(x: 99, y: 18) == RGBAColor(hex: 0x8A2BE2))
        #expect(kaleido.pixel(x: 20, y: 71) == RGBAColor(hex: 0x8A2BE2))
        #expect(kaleido.pixel(x: 99, y: 71) == RGBAColor(hex: 0x8A2BE2))

        // 5. Hardening: Digital Puppets tickPhysics() settles to false (0% idle redraws)
        let puppets = DigitalPuppetsSession()
        #expect(!puppets.tickPhysics())
        puppets.perform(.jump)
        #expect(puppets.tickPhysics())
        for _ in 0..<25 {
            _ = puppets.tickPhysics()
        }
        #expect(!puppets.tickPhysics(), "Settled puppet pose should return false to avoid idle redraws")
    }

    @MainActor
    @Test("v1.1: .kidshow bundle round-trip, AAC soundtrack MP4 muxing, and custom Puppet color")
    func v11SlideShowBundleSoundtrackAndPuppetColor() async throws {
        // 1. .kidshow storyboard bundle save & reload round-trip
        let show = SlideShowSession()
        show.addPaintingSlide(from: PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xE52521)), title: "Red Scene")
        show.addPaintingSlide(from: PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0x0066FF)), title: "Blue Scene")
        show.slides[0].spokenNarration = "Hello world!"
        show.slides[1].transition = .curtains
        show.slides[1].durationSeconds = 3.5

        let showURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtShow-\(UUID().uuidString).kidshow")
        defer { try? FileManager.default.removeItem(at: showURL) }

        try SlideShowBundleCodec.writeBundle(slides: show.slides, to: showURL)
        let loadedSlides = try SlideShowBundleCodec.readBundle(from: showURL)
        #expect(loadedSlides.count == 2)
        #expect(loadedSlides[0].title == "Red Scene")
        #expect(loadedSlides[0].spokenNarration == "Hello world!")
        #expect(loadedSlides[1].transition == .curtains)
        #expect(loadedSlides[1].durationSeconds == 3.5)
        #expect(loadedSlides[1].thumbnail.pixel(x: 40, y: 40) == RGBAColor(hex: 0x0066FF))

        // 2. MP4 export with Playful Marimba AAC audio soundtrack contains BOTH 1 video & 1 audio track!
        let frames: [PixelBuffer] = (0..<8).map { i in
            let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
            _ = buf.drawDisc(cx: 30 + i * 15, cy: 60, radius: 16, color: RGBAColor.fromHue(Double(i) / 8.0))
            return buf
        }
        let mp4URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtAudioMovie-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: mp4URL) }

        try await StudioMediaExporter.exportMP4(
            frames: frames,
            fps: 10,
            soundtrack: .playfulMarimba,
            to: mp4URL
        )
        let asset = AVURLAsset(url: mp4URL)
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        #expect(videoTracks.count == 1)
        #expect(audioTracks.count == 1, "Soundtrack MP4 should include a muxed AAC audio track")

        // 3. Custom Puppet color visibly changes rendered puppet pixels
        let puppets = DigitalPuppetsSession()
        let defaultFrame = puppets.renderCurrentFrame(width: 240, height: 180)
        puppets.customBodyColor = RGBAColor(hex: 0xFF4F9A)
        let pinkFrame = puppets.renderCurrentFrame(width: 240, height: 180)
        #expect(defaultFrame.bytes != pinkFrame.bytes)
    }

    @MainActor
    @Test("v1.2.1: .kidshow bundle preserves multi-frame animated Moopie slides")
    func v121KidShowAnimatedSlideRoundTrip() throws {
        let moopies = MoopiesSession(width: 160, height: 120)
        moopies.activeBrush = .rainbowFireflies
        moopies.paintAnimatedStroke(atX: 80, y: 60)

        let show = SlideShowSession()
        show.addAnimatedSlide(frames: moopies.frames, title: "Firefly Loop", sourceKind: .moopie)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtMoopieShow-\(UUID().uuidString).kidshow")
        defer { try? FileManager.default.removeItem(at: url) }

        try SlideShowBundleCodec.writeBundle(slides: show.slides, to: url)
        let loaded = try SlideShowBundleCodec.readBundle(from: url)

        #expect(loaded.count == 1)
        #expect(loaded[0].title == "Firefly Loop")
        #expect(loaded[0].sourceKind == .moopie)
        #expect(loaded[0].frames.count == 8)
        #expect(loaded[0].frames[0].bytes != loaded[0].frames[4].bytes)
    }

    @Test("v1.2.1: .kidshow bundle throws invalidBundle on missing manifest and decodingFailed on corrupt PNG")
    func v121KidShowBundleErrorPaths() throws {
        // 1. Missing manifest throws invalidBundle
        let emptyDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtEmptyShow-\(UUID().uuidString).kidshow")
        try FileManager.default.createDirectory(at: emptyDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyDir) }

        #expect(throws: SlideShowBundleError.self) {
            _ = try SlideShowBundleCodec.readBundle(from: emptyDir)
        }

        // 2. Valid manifest pointing to corrupt PNG throws decodingFailed
        let corruptDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtCorruptShow-\(UUID().uuidString).kidshow")
        let framesDir = corruptDir.appendingPathComponent("frames", isDirectory: true)
        try FileManager.default.createDirectory(at: framesDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: corruptDir) }

        let manifestJSON = """
        {
          "formatVersion": 1,
          "updatedAt": "2026-12-17T00:00:00Z",
          "slides": [{
            "id": "11111111-1111-1111-1111-111111111111",
            "title": "Broken",
            "sourceKind": "painting",
            "durationSeconds": 2.0,
            "transition": "cut",
            "spokenNarration": "",
            "frameFiles": ["bad.png"]
          }]
        }
        """
        try manifestJSON.data(using: .utf8)!.write(to: corruptDir.appendingPathComponent("manifest.json"))
        try Data("not-a-png".utf8).write(to: framesDir.appendingPathComponent("bad.png"))

        #expect(throws: SlideShowBundleError.self) {
            _ = try SlideShowBundleCodec.readBundle(from: corruptDir)
        }
    }

    @Test("v1.2.1: StudioMediaExporter handles silent (.none), Retro Chiptune, and Space Synth soundtracks accurately")
    func v121AllSoundtrackStylesExport() async throws {
        let frames: [PixelBuffer] = (0..<6).map { i in
            let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
            _ = buf.drawDisc(cx: 30 + i * 20, cy: 60, radius: 14, color: RGBAColor.fromHue(Double(i) / 6.0))
            return buf
        }

        for style in [StudioSoundtrackStyle.none, .retroChiptune, .spaceSynth] {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("KidsArtTrack-\(style.rawValue)-\(UUID().uuidString).mp4")
            defer { try? FileManager.default.removeItem(at: url) }

            try await StudioMediaExporter.exportMP4(frames: frames, fps: 10, soundtrack: style, to: url)
            let asset = AVURLAsset(url: url)
            let videoTracks = try await asset.loadTracks(withMediaType: .video)
            let audioTracks = try await asset.loadTracks(withMediaType: .audio)
            #expect(videoTracks.count == 1)
            if style == .none {
                #expect(audioTracks.isEmpty, "Silent MP4 should have 0 audio tracks")
            } else {
                #expect(audioTracks.count == 1, "\(style.displayName) MP4 should have 1 AAC audio track")
                let duration = try await asset.load(.duration)
                #expect(duration.seconds >= 0.4 && duration.seconds <= 1.0)
            }
        }
    }

    @MainActor
    @Test("v1.4.0: .kidshow bundle and flattened timeline preserve slide WAV voiceovers")
    func v140KidShowSlideVoiceoverRoundTrip() throws {
        let wav = PCM16WavCodec.encode(
            samples: (0..<4410).map { i in Int16((sin(Double(i) * 0.08) * 12000.0).rounded()) },
            sampleRate: 44_100
        )
        let show = SlideShowSession()
        show.addPaintingSlide(from: PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xFFD500)), title: "Sunny")
        show.slides[0].recordedAudioWAV = wav

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtVoiceShow-\(UUID().uuidString).kidshow")
        defer { try? FileManager.default.removeItem(at: url) }

        try SlideShowBundleCodec.writeBundle(slides: show.slides, to: url)
        let reloaded = try SlideShowBundleCodec.readBundle(from: url)
        #expect(reloaded.count == 1)
        #expect(reloaded[0].recordedAudioWAV == wav)

        let timeline = show.buildFlattenedTimeline(fps: 10)
        #expect(timeline.audioClipsByFrame[0] == wav)
    }

    @Test("v1.4.0: StudioMediaExporter muxes voiceover-only and voiceover+soundtrack MP4 movies")
    func v140MP4VoiceoverMuxing() async throws {
        let frames: [PixelBuffer] = (0..<8).map { i in
            let buf = PixelBuffer(width: 160, height: 120, fillColor: .white)
            _ = buf.drawDisc(cx: 30 + i * 15, cy: 60, radius: 14, color: RGBAColor(hex: 0xFF4F9A))
            return buf
        }
        let voiceWAV = PCM16WavCodec.encode(
            samples: (0..<8820).map { i in Int16((sin(2.0 * Double.pi * 300.0 * Double(i) / 44_100.0) * 14000.0).rounded()) },
            sampleRate: 44_100
        )

        // 1. Voiceover-only (soundtrack == .none) still produces a valid 1-video + 1-audio AAC MP4
        let voiceOnlyURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtVoiceOnly-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: voiceOnlyURL) }

        try await StudioMediaExporter.exportMP4(
            frames: frames,
            fps: 10,
            soundtrack: .none,
            voiceClipsByFrame: [0: voiceWAV],
            to: voiceOnlyURL
        )
        let voiceOnlyAsset = AVURLAsset(url: voiceOnlyURL)
        #expect(try await voiceOnlyAsset.loadTracks(withMediaType: .video).count == 1)
        #expect(try await voiceOnlyAsset.loadTracks(withMediaType: .audio).count == 1)

        // 2. Voiceover mixed with Playful Marimba soundtrack produces valid 1-video + 1-audio MP4
        let mixedURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("KidsArtVoiceMixed-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: mixedURL) }

        try await StudioMediaExporter.exportMP4(
            frames: frames,
            fps: 10,
            soundtrack: .playfulMarimba,
            voiceClipsByFrame: [2: voiceWAV],
            to: mixedURL
        )
        let mixedAsset = AVURLAsset(url: mixedURL)
        #expect(try await mixedAsset.loadTracks(withMediaType: .video).count == 1)
        #expect(try await mixedAsset.loadTracks(withMediaType: .audio).count == 1)
    }

    @MainActor
    @Test("v1.5.0: Star Wipe & Firecracker transitions render distinct mid-frames and slideStartFrames map accurately")
    func v150StarWipeFirecrackerAndStorybookStarts() {
        let src = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0x0066FF))
        let dst = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0x2ECC40))

        // 1. Star Wipe reveals dst at center while keeping src in outer corners at t = 0.45
        let starMid = SlideTransitionRenderer.blend(from: src, to: dst, transition: .starWipe, progress: 0.45)
        #expect(starMid.pixel(x: 80, y: 60) == RGBAColor(hex: 0x2ECC40))
        #expect(starMid.pixel(x: 2, y: 2) == RGBAColor(hex: 0x0066FF))

        // 2. Firecracker reveals dst at center, src in corners, and paints fiery shockwave sparks in between!
        let boomMid = SlideTransitionRenderer.blend(from: src, to: dst, transition: .firecracker, progress: 0.5)
        #expect(boomMid.pixel(x: 80, y: 60) == RGBAColor(hex: 0x2ECC40))
        #expect(boomMid.pixel(x: 2, y: 2) == RGBAColor(hex: 0x0066FF))
        let sparkYellow = RGBAColor(hex: 0xFFD500)
        let sparkOrange = RGBAColor(hex: 0xFF5500)
        var hasSparks = false
        for y in 0..<120 {
            for x in 0..<160 {
                let p = boomMid.pixel(x: x, y: y)
                if p == sparkYellow || p == sparkOrange { hasSparks = true }
            }
        }
        #expect(hasSparks, "Firecracker transition should render comic starburst sparks")

        // 3. Flattened timeline tracks exact slideStartFrames for Wacky TV Click-to-Advance Storybook Mode
        let show = SlideShowSession()
        show.addPaintingSlide(from: src, title: "Page 1")
        show.addPaintingSlide(from: dst, title: "Page 2")
        show.slides[0].durationSeconds = 1.0
        show.slides[1].durationSeconds = 1.0
        show.slides[1].transition = .starWipe

        let timeline = show.buildFlattenedTimeline(fps: 10)
        #expect(timeline.slideStartFrames.count == 2)
        #expect(timeline.slideStartFrames[0] == 0)
        #expect(timeline.slideStartFrames[1] > 10)
    }

    @MainActor
    @Test("v1.5.1: addPaintingSlide carries Paint voiceNoteWAV and duplicateSlide preserves recordedAudioWAV")
    func v151PaintVoiceCarryoverAndDuplicatePreservesAudio() {
        let wav = PCM16WavCodec.encode(samples: [0, 5000, -5000, 5000, 0], sampleRate: 44_100)
        let canvas = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xFF7B00))

        let show = SlideShowSession()
        show.addPaintingSlide(from: canvas, title: "Orange Tiger", recordedAudioWAV: wav)
        #expect(show.slides.count == 1)
        #expect(show.slides[0].recordedAudioWAV == wav)

        let timeline = show.buildFlattenedTimeline(fps: 10)
        #expect(timeline.audioClipsByFrame[0] == wav)

        show.duplicateSlide(id: show.slides[0].id)
        #expect(show.slides.count == 2)
        #expect(show.slides[1].recordedAudioWAV == wav)
    }

    @Test("v1.5.1: All 8 SlideTransition modes match exact src at t=0 and exact dst at t=1")
    func v151AllTransitionBoundaries() {
        let src = PixelBuffer(width: 120, height: 90, fillColor: RGBAColor(hex: 0xE52521))
        let dst = PixelBuffer(width: 120, height: 90, fillColor: RGBAColor(hex: 0x0066FF))

        for tr in SlideTransition.allCases {
            let start = SlideTransitionRenderer.blend(from: src, to: dst, transition: tr, progress: 0.0)
            let end = SlideTransitionRenderer.blend(from: src, to: dst, transition: tr, progress: 1.0)
            if tr == .cut {
                #expect(start.bytes == dst.bytes)
            } else {
                #expect(start.bytes == src.bytes, "Transition \(tr) at t=0 should match src")
            }
            #expect(end.bytes == dst.bytes, "Transition \(tr) at t=1 should match dst")
        }
    }

    @MainActor
    @Test("v1.7.0: Digital Puppets Solo/Duet/Trio cast, custom Paint backdrop, and Wacky TV soundtrack WAV synthesis")
    func v170PuppetsMultiCastBackdropAndSoundtrackWAV() {
        let puppets = DigitalPuppetsSession()
        puppets.character = .roboBop
        puppets.castCount = 1
        #expect(puppets.activeCast == [.roboBop])
        let soloFrame = puppets.renderCurrentFrame(width: 320, height: 240)

        puppets.castCount = 3
        #expect(puppets.activeCast.count == 3)
        #expect(puppets.activeCast[1] == .roboBop)
        let trioFrame = puppets.renderCurrentFrame(width: 320, height: 240)
        #expect(soloFrame.bytes != trioFrame.bytes, "Trio cast should render flanking co-stars")

        // Custom Paint backdrop replaces Stampscape background
        let brightCanvas = PixelBuffer(width: 160, height: 120, fillColor: RGBAColor(hex: 0xFFD500))
        puppets.setCustomBackdrop(from: brightCanvas)
        let customBgFrame = puppets.renderCurrentFrame(width: 320, height: 240)
        #expect(customBgFrame.pixel(x: 10, y: 10) == RGBAColor(hex: 0xFFD500))
        puppets.clearCustomBackdrop()
        #expect(puppets.customBackdrop == nil)

        // Wacky TV live soundtrack WAV synthesis
        #expect(StudioMediaExporter.synthesizeSoundtrackWAV(style: .none) == nil)
        for style in [StudioSoundtrackStyle.playfulMarimba, .retroChiptune, .spaceSynth] {
            let wav = StudioMediaExporter.synthesizeSoundtrackWAV(style: style, durationSeconds: 0.5)
            #expect(wav != nil)
            let decoded = wav.flatMap { PCM16WavCodec.decode($0) }
            #expect(decoded != nil && (decoded?.samples.count ?? 0) > 10_000)
        }
    }

    @MainActor
    @Test("v1.7.1: Digital Puppets renderPerformanceFrames preserves Trio cast + custom backdrop and clamps castCount")
    func v171PuppetsTrioPerformanceAndClamping() {
        let puppets = DigitalPuppetsSession()
        puppets.character = .pipAstroCat

        // Out-of-range castCount values clamp cleanly to 1...3
        puppets.castCount = 0
        #expect(puppets.activeCast.count == 1)
        puppets.castCount = 99
        #expect(puppets.activeCast.count == 3)
        #expect(puppets.activeCast[1] == .pipAstroCat)

        let bgColor = RGBAColor(hex: 0x00C2D1)
        let customCanvas = PixelBuffer(width: 200, height: 150, fillColor: bgColor)
        puppets.setCustomBackdrop(from: customCanvas)
        let frames = puppets.renderPerformanceFrames(fps: 5, width: 320, height: 240)
        #expect(frames.count >= 8)
        #expect(frames[0].pixel(x: 4, y: 4) == bgColor, "Performance export must preserve custom Paint backdrop")
        // Verify flanking left puppet (around x = 19% -> 60) and right puppet (around x = 81% -> 259) are drawn!
        #expect(frames[0].pixel(x: 60, y: 140) != bgColor)
        #expect(frames[0].pixel(x: 259, y: 140) != bgColor)
    }

    @MainActor
    @Test("v2.0.0: .kidshow bundle embeds QuickLook/Thumbnail.png <= 512px for Finder previews")
    func v200KidShowBundleQuickLookThumbnail() throws {
        let bundleURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("QuickLookShow-\(UUID().uuidString).kidshow", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: bundleURL) }

        let show = SlideShowSession()
        let bigSlide = PixelBuffer(width: 960, height: 720, fillColor: RGBAColor(hex: 0xFF7B00))
        show.addPaintingSlide(from: bigSlide, title: "Cover")
        try SlideShowBundleCodec.writeBundle(slides: show.slides, to: bundleURL)

        let thumbURL = bundleURL
            .appendingPathComponent("QuickLook", isDirectory: true)
            .appendingPathComponent("Thumbnail.png")
        #expect(FileManager.default.fileExists(atPath: thumbURL.path))
        let thumbBuf = PixelBuffer.fromPNGData(try Data(contentsOf: thumbURL))
        #expect(thumbBuf != nil && max(thumbBuf?.width ?? 0, thumbBuf?.height ?? 0) <= 512)
    }
}
