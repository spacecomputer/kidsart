import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import StudioTimeline
import SwiftUI
import UniformTypeIdentifiers

public struct SlideShowWorkspaceView: View {
    public let slideShow: SlideShowSession
    public let paintSession: CanvasSession
    public let moopies: MoopiesSession
    public let stampimator: StampimatorSession
    public let puppets: DigitalPuppetsSession
    public let audioEngine: KidsArtAudioEngine

    @State private var showWackyTV = false
    @State private var tvFrames: [PixelBuffer] = []
    @State private var tvNarrations: [Int: String] = [:]
    @State private var tvAudioClips: [Int: Data] = [:]
    @State private var tvSlideStarts: [Int] = []
    @State private var voiceRecorder = VoiceRecorder()
    @State private var recordingSlideID: UUID?
    @State private var statusMessage: String?
    @State private var isExporting: Bool = false
    @State private var selectedSoundtrack: StudioSoundtrackStyle = .playfulMarimba

    public init(
        slideShow: SlideShowSession,
        paintSession: CanvasSession,
        moopies: MoopiesSession,
        stampimator: StampimatorSession,
        puppets: DigitalPuppetsSession,
        audioEngine: KidsArtAudioEngine
    ) {
        self.slideShow = slideShow
        self.paintSession = paintSession
        self.moopies = moopies
        self.stampimator = stampimator
        self.puppets = puppets
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top SlideShow Add & Play Toolbar
            HStack(spacing: 8) {
                Button {
                    slideShow.addPaintingSlide(
                        from: paintSession.committedBuffer,
                        title: "Painting \(slideShow.slides.count + 1)",
                        recordedAudioWAV: paintSession.voiceNoteWAV
                    )
                    audioEngine.playCue(.cameraShutter)
                } label: {
                    Label("Add Paint", systemImage: "paintbrush.fill")
                }
                .buttonStyle(.bordered)

                Button {
                    slideShow.addAnimatedSlide(
                        frames: moopies.frames,
                        title: "Moopie \(slideShow.slides.count + 1)",
                        sourceKind: .moopie
                    )
                    audioEngine.playCue(.cameraShutter)
                } label: {
                    Label("Add Moopie", systemImage: "sparkles.tv")
                }
                .buttonStyle(.bordered)

                Button {
                    let frames = stampimator.renderLoopFrames(frameCount: 20, stampLibrary: paintSession.stampLibrary)
                    slideShow.addAnimatedSlide(
                        frames: frames,
                        title: "Stampimator \(slideShow.slides.count + 1)",
                        sourceKind: .stampimator
                    )
                    audioEngine.playCue(.cameraShutter)
                } label: {
                    Label("Add Stampimator", systemImage: "figure.walk.motion")
                }
                .buttonStyle(.bordered)

                Button {
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    slideShow.addAnimatedSlide(
                        frames: frames,
                        title: "\(puppets.character.displayName)",
                        sourceKind: .digitalPuppet
                    )
                    audioEngine.playCue(.cameraShutter)
                } label: {
                    Label("Add Puppet", systemImage: "theatermasks.fill")
                }
                .buttonStyle(.bordered)

                Button {
                    importSlideFromDisk()
                } label: {
                    Label("Import…", systemImage: "folder.badge.plus")
                }
                .buttonStyle(.bordered)
                .help("Import a saved .kidart or .png picture as a slide")

                Button {
                    openSlideShowBundle()
                } label: {
                    Image(systemName: "folder")
                }
                .buttonStyle(.bordered)
                .help("Open a saved .kidshow storyboard")

                Button {
                    saveSlideShowBundle()
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
                .disabled(slideShow.slides.isEmpty)
                .help("Save this storyboard as a .kidshow project")

                Spacer()

                StudioSoundtrackPicker(selection: $selectedSoundtrack)

                Button {
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    tvFrames = timeline.frames
                    tvNarrations = timeline.narrationsByFrame
                    tvAudioClips = timeline.audioClipsByFrame
                    tvSlideStarts = timeline.slideStartFrames
                    audioEngine.playCue(.slideTransition)
                    showWackyTV = true
                } label: {
                    Label("Wacky TV 📺", systemImage: "play.tv.fill")
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(slideShow.slides.isEmpty || isExporting)

                Button("GIF") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .gif, defaultFileName: "MySlideShow.gif") else { return }
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    isExporting = true
                    statusMessage = "Exporting SlideShow GIF…"
                    Task {
                        statusMessage = await StudioExportPanels.exportGIFAsync(frames: timeline.frames, fps: 10, to: url)
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(slideShow.slides.isEmpty || isExporting)

                Button("MP4") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .mpeg4Movie, defaultFileName: "MySlideShow.mp4") else { return }
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    let soundtrack = selectedSoundtrack
                    isExporting = true
                    statusMessage = "Exporting SlideShow MP4…"
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4Async(
                            frames: timeline.frames,
                            fps: 10,
                            soundtrack: soundtrack,
                            voiceClipsByFrame: timeline.audioClipsByFrame,
                            to: url
                        )
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(slideShow.slides.isEmpty || isExporting)
            }
            .padding(12)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            // Storyboard Grid
            ZStack(alignment: .top) {
                Color(nsColor: .underPageBackgroundColor)

                if slideShow.slides.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 56))
                            .foregroundStyle(.secondary)
                        Text("Your SlideShow Storyboard Is Empty")
                            .font(.title2.bold())
                        Text("Click \"Add Paint\", \"Add Moopie\", \"Add Stampimator\", or \"Add Puppet\" above to build your movie!")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                            ForEach(Array(slideShow.slides.enumerated()), id: \.element.id) { index, slide in
                                slideCard(index: index, slide: slide)
                            }
                        }
                        .padding(16)
                    }
                }

                StudioStatusBannerView(message: $statusMessage, isBusy: isExporting)
            }

            // Selected Slide Inspector Bar
            if let selIdx = slideShow.slides.firstIndex(where: { $0.id == slideShow.selectedSlideID }) {
                Divider()
                HStack(spacing: 12) {
                    Text("#\(selIdx + 1)")
                        .font(.headline)

                    TextField(
                        "Slide title",
                        text: Binding(
                            get: { slideShow.slides[selIdx].title },
                            set: { slideShow.slides[selIdx].title = $0 }
                        )
                    )
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 130)

                    Picker("Transition", selection: Binding(
                        get: { slideShow.slides[selIdx].transition },
                        set: { slideShow.slides[selIdx].transition = $0 }
                    )) {
                        ForEach(SlideTransition.allCases) { tr in
                            Text(tr.displayName).tag(tr)
                        }
                    }
                    .frame(width: 175)

                    HStack(spacing: 4) {
                        Text("Time \(String(format: "%.1fs", slideShow.slides[selIdx].durationSeconds))")
                            .font(.caption.monospacedDigit())
                        Slider(
                            value: Binding(
                                get: { slideShow.slides[selIdx].durationSeconds },
                                set: { slideShow.slides[selIdx].durationSeconds = $0 }
                            ),
                            in: 1.0...6.0,
                            step: 0.5
                        )
                        .frame(width: 100)
                    }

                    TextField(
                        "Spoken narration for this slide…",
                        text: Binding(
                            get: { slideShow.slides[selIdx].spokenNarration },
                            set: { slideShow.slides[selIdx].spokenNarration = $0 }
                        )
                    )
                    .textFieldStyle(.roundedBorder)

                    Button {
                        audioEngine.speak(slideShow.slides[selIdx].spokenNarration)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                    }
                    .buttonStyle(.bordered)
                    .disabled(slideShow.slides[selIdx].spokenNarration.trimmingCharacters(in: .whitespaces).isEmpty)
                    .help("Speak typed narration")

                    Divider().frame(height: 26)

                    let slideID = slideShow.slides[selIdx].id
                    let isRecThis = voiceRecorder.isRecording && recordingSlideID == slideID
                    Button {
                        toggleSlideVoiceRecording(for: slideID)
                    } label: {
                        if isRecThis {
                            HStack(spacing: 4) {
                                Image(systemName: "stop.circle.fill")
                                Text(String(format: "%.1fs", voiceRecorder.elapsedSeconds))
                                    .font(.caption2.monospacedDigit().bold())
                            }
                        } else {
                            Image(systemName: "mic.fill")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(isRecThis ? .red : .pink)
                    .help(isRecThis ? "Stop voiceover recording" : "Record voiceover for this slide (up to 15s)")

                    if let wav = slideShow.slides[selIdx].recordedAudioWAV {
                        Button {
                            audioEngine.playWAVData(wav)
                        } label: {
                            Image(systemName: "play.fill")
                        }
                        .buttonStyle(.bordered)
                        .tint(.pink)
                        .help("Play recorded voiceover")

                        Button {
                            audioEngine.stopVoicePlayback()
                            slideShow.slides[selIdx].recordedAudioWAV = nil
                            statusMessage = "Cleared slide voiceover."
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(.bordered)
                        .help("Remove recorded voiceover")
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 58)
                .background(Color(nsColor: .windowBackgroundColor))
            }
        }
        .onChange(of: slideShow.selectedSlideID) { _, newID in
            if voiceRecorder.isRecording, let recID = recordingSlideID, recID != newID {
                if let wav = voiceRecorder.stopRecording(),
                   let idx = slideShow.slides.firstIndex(where: { $0.id == recID }) {
                    slideShow.slides[idx].recordedAudioWAV = wav
                    statusMessage = "Saved voiceover for Slide #\(idx + 1)!"
                }
                recordingSlideID = nil
            }
        }
        .onChange(of: voiceRecorder.permissionState) { _, state in
            switch state {
            case .denied:
                statusMessage = "Microphone access denied — enable it in System Settings to record slide voiceovers."
            case .missingUsageDescription:
                statusMessage = "Launch via KidsArt.app (Scripts/build_app.sh) to record slide voiceovers."
            case .unavailable:
                statusMessage = "No microphone detected for voiceover recording."
            default:
                break
            }
        }
        .onDisappear {
            if voiceRecorder.isRecording, let recID = recordingSlideID,
               let wav = voiceRecorder.stopRecording(),
               let idx = slideShow.slides.firstIndex(where: { $0.id == recID }) {
                slideShow.slides[idx].recordedAudioWAV = wav
            }
            recordingSlideID = nil
            audioEngine.stopSpeaking()
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtSaveSlideShow)) { _ in
            if slideShow.slides.isEmpty {
                statusMessage = "Add at least one slide before saving a .kidshow project!"
            } else {
                saveSlideShowBundle()
            }
        }
        .sheet(isPresented: $showWackyTV) {
            WackyTVModalView(
                frames: tvFrames,
                narrationsByFrame: tvNarrations,
                audioClipsByFrame: tvAudioClips,
                slideStartFrames: tvSlideStarts,
                initialSoundtrack: selectedSoundtrack,
                audioEngine: audioEngine
            )
        }
    }

    private func toggleSlideVoiceRecording(for slideID: UUID) {
        if voiceRecorder.isRecording {
            let targetID = recordingSlideID ?? slideID
            if let wav = voiceRecorder.stopRecording(),
               let idx = slideShow.slides.firstIndex(where: { $0.id == targetID }) {
                slideShow.slides[idx].recordedAudioWAV = wav
                let secs = PCM16WavCodec.durationSeconds(of: wav)
                statusMessage = String(format: "Recorded %.1fs voiceover for Slide #%d!", secs, idx + 1)
                audioEngine.playCue(.cameraShutter)
            }
            recordingSlideID = nil
        } else {
            audioEngine.stopSpeaking()
            recordingSlideID = slideID
            statusMessage = "Recording slide voiceover…"
            voiceRecorder.startRecording { wav in
                if let idx = slideShow.slides.firstIndex(where: { $0.id == slideID }) {
                    slideShow.slides[idx].recordedAudioWAV = wav
                    statusMessage = "Saved 15s voiceover to Slide #\(idx + 1)!"
                    audioEngine.playCue(.cameraShutter)
                }
                recordingSlideID = nil
            }
        }
    }

    private func saveSlideShowBundle() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: SlideShowBundleCodec.fileExtension) ?? .package]
        panel.nameFieldStringValue = "MyMovie.kidshow"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let slidesCopy = slideShow.slides
        isExporting = true
        statusMessage = "Saving .kidshow project…"
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                do {
                    try SlideShowBundleCodec.writeBundle(slides: slidesCopy, to: url)
                    return "Saved storyboard to \(url.lastPathComponent)!"
                } catch {
                    return "Save failed: \(error.localizedDescription)"
                }
            }.value
            statusMessage = result
            isExporting = false
        }
    }

    private func openSlideShowBundle() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: SlideShowBundleCodec.fileExtension) ?? .package]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        isExporting = true
        statusMessage = "Opening \(url.lastPathComponent)…"
        Task {
            let result: Result<[SlideShowItem], Error> = await Task.detached(priority: .userInitiated) {
                Result { try SlideShowBundleCodec.readBundle(from: url) }
            }.value
            switch result {
            case .success(let loaded):
                slideShow.slides = loaded
                slideShow.selectedSlideID = loaded.first?.id
                audioEngine.playCue(.backgroundChime)
                statusMessage = "Opened \(url.lastPathComponent) (\(loaded.count) slides)!"
            case .failure(let error):
                statusMessage = "Could not open storyboard: \(error.localizedDescription)"
            }
            isExporting = false
        }
    }

    private func importSlideFromDisk() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: KidsArtBundleCodec.fileExtension) ?? .package,
            .png
        ]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK else { return }
        let urls = panel.urls
        guard !urls.isEmpty else { return }

        isExporting = true
        statusMessage = "Importing slides…"
        Task {
            let decoded: [(String, PixelBuffer, Data?)] = await Task.detached(priority: .userInitiated) {
                var items: [(String, PixelBuffer, Data?)] = []
                for url in urls {
                    let name = url.deletingPathExtension().lastPathComponent
                    if url.pathExtension.lowercased() == "png" {
                        if let data = try? Data(contentsOf: url), let buf = PixelBuffer.fromPNGData(data) {
                            items.append((name, buf, nil))
                        }
                    } else if let (buf, _, voiceWAV) = try? KidsArtBundleCodec.readBundleWithAudio(from: url) {
                        items.append((name, buf, voiceWAV))
                    }
                }
                return items
            }.value

            for (name, buf, voiceWAV) in decoded {
                slideShow.addPaintingSlide(from: buf, title: name, recordedAudioWAV: voiceWAV)
            }
            if !decoded.isEmpty {
                audioEngine.playCue(.cameraShutter)
                statusMessage = "Imported \(decoded.count) slide\(decoded.count == 1 ? "" : "s")!"
            } else {
                statusMessage = "No valid .kidart or .png images found."
            }
            isExporting = false
        }
    }

    private func slideCard(index: Int, slide: SlideShowItem) -> some View {
        let isSelected = slideShow.selectedSlideID == slide.id
        return VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                PixelBufferImageView(buffer: slide.thumbnail)
                    .frame(height: 140)
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                HStack(spacing: 4) {
                    Text("#\(index + 1) • \(slide.transition.displayName)")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.ultraThickMaterial, in: Capsule())

                    if slide.recordedAudioWAV != nil {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.pink, in: Capsule())
                            .help("Has recorded voiceover")
                    }
                }
                .padding(6)
            }

            HStack {
                Text(slide.title)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Spacer()
                Button {
                    slideShow.moveSlide(id: slide.id, offset: -1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.plain)
                .disabled(index == 0)

                Button {
                    slideShow.moveSlide(id: slide.id, offset: 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.plain)
                .disabled(index == slideShow.slides.count - 1)

                Button {
                    slideShow.duplicateSlide(id: slide.id)
                } label: {
                    Image(systemName: "plus.square.on.square")
                }
                .buttonStyle(.plain)

                Button {
                    slideShow.deleteSlide(id: slide.id)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.18), lineWidth: isSelected ? 2.5 : 1)
        )
        .onTapGesture {
            slideShow.selectedSlideID = slide.id
        }
    }
}
