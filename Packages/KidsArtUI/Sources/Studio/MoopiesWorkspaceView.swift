import AudioEngine
import KidsArtCore
import StudioTimeline
import SwiftUI

public struct MoopiesWorkspaceView: View {
    public let moopies: MoopiesSession
    public let audioEngine: KidsArtAudioEngine
    public let onSendToSlideShow: ([PixelBuffer], String) -> Void
    @State private var statusMessage: String?
    @State private var isExporting: Bool = false
    @State private var selectedSoundtrack: StudioSoundtrackStyle = .playfulMarimba

    public init(
        moopies: MoopiesSession,
        audioEngine: KidsArtAudioEngine,
        onSendToSlideShow: @escaping ([PixelBuffer], String) -> Void
    ) {
        self.moopies = moopies
        self.audioEngine = audioEngine
        self.onSendToSlideShow = onSendToSlideShow
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Left Moopies sidebar: animated brushes + colors + backdrops
                VStack(alignment: .leading, spacing: 10) {
                    Text("Moopies Brushes")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    ForEach(MoopieBrushStyle.allCases) { brush in
                        Button {
                            moopies.activeBrush = brush
                            audioEngine.playCue(.toolSelect)
                        } label: {
                            Label(brush.displayName, systemImage: brush.systemSymbolName)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 5)
                                .padding(.horizontal, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(moopies.activeBrush == brush ? Color.accentColor.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Divider()

                    Text("Colors")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(24), spacing: 4), count: 4), spacing: 4) {
                        ForEach(Array(ColorPalette.classic16.colors.prefix(12).enumerated()), id: \.offset) { _, color in
                            Button {
                                moopies.activeColor = color
                                audioEngine.playCue(.colorPick)
                            } label: {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(color.swiftUIColor)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .strokeBorder(moopies.activeColor == color ? Color.accentColor : Color.black.opacity(0.25), lineWidth: moopies.activeColor == color ? 2.5 : 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider()

                    Menu("Backdrop") {
                        Button("Blank White") { moopies.clearAllFrames() }
                        ForEach(BackgroundSceneID.scenes(in: .stampscapes)) { scene in
                            Button(scene.displayName) {
                                moopies.applyBackdrop(scene)
                                audioEngine.playCue(.backgroundChime)
                            }
                        }
                    }
                    .controlSize(.small)

                    Spacer()
                }
                .padding(10)
                .frame(width: 158)
                .background(Color(nsColor: .windowBackgroundColor))

                Divider()

                // Interactive Animated Canvas Stage
                ZStack(alignment: .top) {
                    Color(nsColor: .underPageBackgroundColor)

                    GeometryReader { geo in
                        let aspect = Double(moopies.width) / Double(moopies.height)
                        let availW = max(100, geo.size.width - 32)
                        let availH = max(100, geo.size.height - 32)
                        let fitW = min(availW, availH * aspect)
                        let fitH = fitW / aspect

                        PixelBufferImageView(
                            buffer: moopies.currentRenderedBuffer(),
                            revision: moopies.revision &+ UInt64(moopies.currentFrameIndex)
                        )
                        .frame(width: fitW, height: fitH)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.black.opacity(0.25), lineWidth: 2))
                        .shadow(radius: 6)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let cx = (value.location.x / max(1, fitW)) * Double(moopies.width)
                                    let cy = (value.location.y / max(1, fitH)) * Double(moopies.height)
                                    moopies.paintAnimatedStroke(atX: cx, y: cy)
                                    audioEngine.playCue(.wackyBrushPop, intensity: 0.85)
                                }
                        )
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }

                    StudioStatusBannerView(message: $statusMessage, isBusy: isExporting)
                }
            }

            Divider()

            // Bottom Moopies Filmstrip & Export Bar
            HStack(spacing: 12) {
                Button {
                    moopies.isPlaying.toggle()
                } label: {
                    Label(moopies.isPlaying ? "Pause" : "Play", systemImage: moopies.isPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Toggle("Onion Skin", isOn: Binding(
                    get: { moopies.onionSkinEnabled },
                    set: { moopies.onionSkinEnabled = $0 }
                ))
                .toggleStyle(.button)

                HStack(spacing: 4) {
                    ForEach(0..<MoopiesSession.frameCount, id: \.self) { idx in
                        Button("\(idx + 1)") {
                            moopies.isPlaying = false
                            moopies.currentFrameIndex = idx
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(moopies.currentFrameIndex == idx ? .accentColor : .secondary)
                    }
                }

                Spacer()

                Button {
                    onSendToSlideShow(moopies.frames.map { PixelBuffer(copying: $0) }, "My Moopie")
                    audioEngine.playCue(.cameraShutter)
                    statusMessage = "Sent Moopie loop to SlideShow!"
                } label: {
                    Label("Add to SlideShow", systemImage: "film.stack")
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    let poster = moopies.frames[moopies.currentFrameIndex % max(1, moopies.frames.count)]
                    isExporting = true
                    statusMessage = "Saving Moopie poster to Gallery…"
                    Task {
                        statusMessage = await StudioExportPanels.savePosterToGalleryAsync(buffer: poster, title: "Moopie Poster")
                        audioEngine.playCue(.cameraShutter)
                        isExporting = false
                    }
                } label: {
                    Label("Gallery", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)
                .help("Save current Moopie frame into My Artwork Gallery")

                Button("Export GIF") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .gif, defaultFileName: "MyMoopie.gif") else { return }
                    let frames = moopies.frames
                    let fps = moopies.fps
                    isExporting = true
                    statusMessage = "Exporting Moopie GIF…"
                    Task {
                        statusMessage = await StudioExportPanels.exportGIFAsync(frames: frames, fps: fps, to: url)
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)

                StudioSoundtrackPicker(selection: $selectedSoundtrack)

                Button("Export MP4") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .mpeg4Movie, defaultFileName: "MyMoopie.mp4") else { return }
                    let loopFrames = moopies.frames + moopies.frames + moopies.frames
                    let fps = Int(moopies.fps)
                    let soundtrack = selectedSoundtrack
                    isExporting = true
                    statusMessage = "Exporting Moopie MP4…"
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4Async(frames: loopFrames, fps: fps, soundtrack: soundtrack, to: url)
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
        .task(id: moopies.isPlaying) {
            guard moopies.isPlaying else { return }
            while !Task.isCancelled && moopies.isPlaying {
                let delayMs = max(50, Int((1000.0 / max(2.0, moopies.fps)).rounded()))
                try? await Task.sleep(for: .milliseconds(delayMs))
                if !Task.isCancelled && moopies.isPlaying {
                    moopies.advanceFrame()
                }
            }
        }
    }
}
