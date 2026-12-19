import AudioEngine
import CanvasEngine
import KidsArtCore
import StampKit
import StudioTimeline
import SwiftUI

public struct StampimatorWorkspaceView: View {
    public let stampimator: StampimatorSession
    public let paintSession: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    public let onSendToSlideShow: ([PixelBuffer], String) -> Void

    @State private var selectedStampCategory: StampCategory = .animals
    @State private var statusMessage: String?
    @State private var isExporting: Bool = false
    @State private var isRecordingPath: Bool = false
    @State private var selectedSoundtrack: StudioSoundtrackStyle = .playfulMarimba

    public init(
        stampimator: StampimatorSession,
        paintSession: CanvasSession,
        audioEngine: KidsArtAudioEngine,
        onSendToSlideShow: @escaping ([PixelBuffer], String) -> Void
    ) {
        self.stampimator = stampimator
        self.paintSession = paintSession
        self.audioEngine = audioEngine
        self.onSendToSlideShow = onSendToSlideShow
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Left Actor Roster & Stamp Picker
                VStack(alignment: .leading, spacing: 10) {
                    Text("Actors (\(stampimator.actors.count)/\(StampimatorSession.maxActors))")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    if stampimator.actors.isEmpty {
                        Text("Pick a stamp below, then drag on stage to draw its path!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(stampimator.actors) { actor in
                            HStack(spacing: 6) {
                                Button {
                                    stampimator.selectedActorID = actor.id
                                } label: {
                                    HStack(spacing: 4) {
                                        if let stamp = paintSession.stampLibrary.stamp(withID: actor.stampID) {
                                            StampPreviewView(stamp: stamp).frame(width: 22, height: 22)
                                        }
                                        Text(actor.name)
                                            .font(.caption.weight(.semibold))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    stampimator.removeActor(id: actor.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(5)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(stampimator.selectedActorID == actor.id ? Color.accentColor.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
                            )
                        }
                    }

                    if let selIdx = stampimator.actors.firstIndex(where: { $0.id == stampimator.selectedActorID }) {
                        Picker("Motion", selection: Binding(
                            get: { stampimator.actors[selIdx].loopMode },
                            set: { stampimator.actors[selIdx].loopMode = $0 }
                        )) {
                            ForEach(StampPathLoopMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    Divider()

                    Text("Add Stamp Actor")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    Picker("Category", selection: $selectedStampCategory) {
                        ForEach(StampCategory.allCases) { cat in
                            Text(cat.displayName).tag(cat)
                        }
                    }
                    .labelsHidden()

                    ScrollView {
                        LazyVGrid(columns: [GridItem(.fixed(42)), GridItem(.fixed(42)), GridItem(.fixed(42))], spacing: 6) {
                            ForEach(paintSession.stampLibrary.stamps(in: selectedStampCategory)) { stamp in
                                Button {
                                    let x = Double.random(in: 220...580)
                                    let y = Double.random(in: 180...420)
                                    if stampimator.addActor(stamp: stamp, at: PathPoint(x: x, y: y)) != nil {
                                        audioEngine.playCue(.stampThump)
                                    } else {
                                        statusMessage = "Stage is full (max \(StampimatorSession.maxActors) actors) — remove one to add another!"
                                    }
                                } label: {
                                    StampPreviewView(stamp: stamp)
                                        .frame(width: 36, height: 36)
                                        .padding(3)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .controlBackgroundColor)))
                                }
                                .buttonStyle(.plain)
                                .help("Add \(stamp.name) to stage")
                            }
                        }
                    }

                    Menu("Stage Backdrop") {
                        Button("Use My Paint Canvas!") {
                            stampimator.setBackdrop(fromCanvas: paintSession.committedBuffer)
                            audioEngine.playCue(.backgroundChime)
                        }
                        Divider()
                        ForEach(BackgroundSceneID.scenes(in: .stampscapes)) { scene in
                            Button(scene.displayName) {
                                stampimator.setBackdrop(scene: scene)
                                audioEngine.playCue(.backgroundChime)
                            }
                        }
                    }
                    .controlSize(.small)
                }
                .padding(10)
                .frame(width: 175)
                .background(Color(nsColor: .windowBackgroundColor))

                Divider()

                // Live Path-Recording Stage
                ZStack(alignment: .top) {
                    Color(nsColor: .underPageBackgroundColor)

                    GeometryReader { geo in
                        let aspect = Double(stampimator.width) / Double(stampimator.height)
                        let availW = max(100, geo.size.width - 32)
                        let availH = max(100, geo.size.height - 32)
                        let fitW = min(availW, availH * aspect)
                        let fitH = fitW / aspect

                        let rendered = stampimator.renderFrame(
                            atNormalizedTime: stampimator.normalizedTime,
                            stampLibrary: paintSession.stampLibrary,
                            includeGuides: stampimator.showPathGuides
                        )

                        PixelBufferImageView(
                            buffer: rendered,
                            revision: UInt64((stampimator.normalizedTime * 1000).rounded())
                        )
                        .frame(width: fitW, height: fitH)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.black.opacity(0.25), lineWidth: 2))
                        .shadow(radius: 6)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard let actorID = stampimator.selectedActorID else { return }
                                    let pt = PathPoint(
                                        x: (value.location.x / max(1, fitW)) * Double(stampimator.width),
                                        y: (value.location.y / max(1, fitH)) * Double(stampimator.height)
                                    )
                                    if !isRecordingPath {
                                        isRecordingPath = true
                                        stampimator.startRecordingPath(for: actorID, at: pt)
                                    } else {
                                        stampimator.appendPathPoint(for: actorID, point: pt)
                                    }
                                }
                                .onEnded { _ in
                                    isRecordingPath = false
                                    audioEngine.playCue(.shapeCommit)
                                }
                        )
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }

                    StudioStatusBannerView(message: $statusMessage, isBusy: isExporting)
                }
            }

            Divider()

            HStack(spacing: 12) {
                Button {
                    stampimator.isPlaying.toggle()
                } label: {
                    Label(stampimator.isPlaying ? "Pause" : "Play", systemImage: stampimator.isPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Toggle("Show Paths", isOn: Binding(
                    get: { stampimator.showPathGuides },
                    set: { stampimator.showPathGuides = $0 }
                ))
                .toggleStyle(.button)

                Spacer()

                Button {
                    let frames = stampimator.renderLoopFrames(frameCount: 24, stampLibrary: paintSession.stampLibrary)
                    onSendToSlideShow(frames, "Stampimator Show")
                    audioEngine.playCue(.cameraShutter)
                    statusMessage = "Sent Stampimator animation to SlideShow!"
                } label: {
                    Label("Add to SlideShow", systemImage: "film.stack")
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    let poster = stampimator.renderFrame(
                        atNormalizedTime: stampimator.normalizedTime,
                        stampLibrary: paintSession.stampLibrary,
                        includeGuides: false
                    )
                    isExporting = true
                    statusMessage = "Saving Stampimator poster to Gallery…"
                    Task {
                        statusMessage = await StudioExportPanels.savePosterToGalleryAsync(buffer: poster, title: "Stampimator Poster")
                        audioEngine.playCue(.cameraShutter)
                        isExporting = false
                    }
                } label: {
                    Label("Gallery", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)
                .help("Save current Stampimator stage into My Artwork Gallery")

                Button("Export GIF") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .gif, defaultFileName: "Stampimator.gif") else { return }
                    let frames = stampimator.renderLoopFrames(frameCount: 24, stampLibrary: paintSession.stampLibrary)
                    isExporting = true
                    statusMessage = "Exporting Stampimator GIF…"
                    Task {
                        statusMessage = await StudioExportPanels.exportGIFAsync(frames: frames, fps: 12, to: url)
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)

                StudioSoundtrackPicker(selection: $selectedSoundtrack)

                Button("Export MP4") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .mpeg4Movie, defaultFileName: "Stampimator.mp4") else { return }
                    let frames = stampimator.renderLoopFrames(frameCount: 30, stampLibrary: paintSession.stampLibrary)
                    let soundtrack = selectedSoundtrack
                    isExporting = true
                    statusMessage = "Exporting Stampimator MP4…"
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4Async(frames: frames, fps: 12, soundtrack: soundtrack, to: url)
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)
            }
            .padding(.horizontal, 12)
            .frame(height: 64)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .task(id: stampimator.isPlaying) {
            guard stampimator.isPlaying else { return }
            while !Task.isCancelled && stampimator.isPlaying {
                try? await Task.sleep(for: .milliseconds(45))
                if !Task.isCancelled && stampimator.isPlaying {
                    stampimator.advance(deltaSeconds: 0.045)
                }
            }
        }
    }
}
