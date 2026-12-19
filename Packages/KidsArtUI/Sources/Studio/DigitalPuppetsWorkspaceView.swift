import AudioEngine
import CanvasEngine
import KidsArtCore
import StudioTimeline
import SwiftUI

public struct DigitalPuppetsWorkspaceView: View {
    public let puppets: DigitalPuppetsSession
    public let paintSession: CanvasSession?
    public let audioEngine: KidsArtAudioEngine
    public let onSendToSlideShow: ([PixelBuffer], String) -> Void

    @State private var tickRevision: UInt64 = 0
    @State private var statusMessage: String?
    @State private var isExporting: Bool = false
    @State private var selectedSoundtrack: StudioSoundtrackStyle = .playfulMarimba
    @FocusState private var isStageFocused: Bool

    public init(
        puppets: DigitalPuppetsSession,
        paintSession: CanvasSession? = nil,
        audioEngine: KidsArtAudioEngine,
        onSendToSlideShow: @escaping ([PixelBuffer], String) -> Void
    ) {
        self.puppets = puppets
        self.paintSession = paintSession
        self.audioEngine = audioEngine
        self.onSendToSlideShow = onSendToSlideShow
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Left Puppet Cast & Stage Controls
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Lead Puppet")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        ForEach(PuppetCharacterID.allCases) { char in
                            Button {
                                puppets.character = char
                                tickRevision &+= 1
                                audioEngine.playCue(.puppetBoing)
                            } label: {
                                HStack {
                                    Text(char.emoji)
                                    Text(char.displayName)
                                        .font(.caption.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(7)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(puppets.character == char ? Color.accentColor.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        Text("Stage Cast")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Picker("Cast", selection: Binding(
                            get: { puppets.castCount },
                            set: { newVal in
                                puppets.castCount = newVal
                                tickRevision &+= 1
                                audioEngine.playCue(.toolSelect)
                            }
                        )) {
                            Text("Solo").tag(1)
                            Text("Duet").tag(2)
                            Text("Trio!").tag(3)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()

                        Divider()

                        Text("Puppet Color")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        HStack(spacing: 4) {
                            Button("Auto") {
                                puppets.customBodyColor = nil
                                tickRevision &+= 1
                                audioEngine.playCue(.colorPick)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)

                            ForEach([2, 4, 5, 8, 11], id: \.self) { idx in
                                let col = ColorPalette.classic16.colors[idx]
                                Button {
                                    puppets.customBodyColor = col
                                    tickRevision &+= 1
                                    audioEngine.playCue(.colorPick)
                                } label: {
                                    Circle()
                                        .fill(col.swiftUIColor)
                                        .frame(width: 18, height: 18)
                                        .overlay(Circle().strokeBorder(puppets.customBodyColor == col ? Color.accentColor : Color.black.opacity(0.25), lineWidth: puppets.customBodyColor == col ? 2 : 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Divider()

                        Text("Stage Backdrop")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        if let paint = paintSession {
                            Button {
                                puppets.setCustomBackdrop(from: paint.committedBuffer)
                                tickRevision &+= 1
                                audioEngine.playCue(.backgroundChime)
                                statusMessage = "Loaded your Paint drawing onto the Puppet Stage!"
                            } label: {
                                Label("My Paint Canvas", systemImage: "paintbrush.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(puppets.customBackdrop != nil ? .teal : .secondary)
                        }

                        ForEach(BackgroundSceneID.scenes(in: .stampscapes)) { scene in
                            Button(scene.displayName) {
                                puppets.clearCustomBackdrop()
                                puppets.backdropScene = scene
                                tickRevision &+= 1
                                audioEngine.playCue(.backgroundChime)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .tint(puppets.customBackdrop == nil && puppets.backdropScene == scene ? .accentColor : .secondary)
                        }

                        Divider()

                        Button {
                            puppets.toggleRecording()
                            audioEngine.playCue(.cameraShutter)
                        } label: {
                            Label(
                                puppets.isRecording ? "Stop Recording" : "Record Show",
                                systemImage: puppets.isRecording ? "stop.circle.fill" : "record.circle"
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(puppets.isRecording ? .red : .orange)

                        if !puppets.recordedEvents.isEmpty {
                            Text("Recorded \(puppets.recordedEvents.count) moves!")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(10)
                }
                .frame(width: 176)
                .background(Color(nsColor: .windowBackgroundColor))

                Divider()

                // Live Puppet Theater Stage
                ZStack(alignment: .top) {
                    Color(nsColor: .underPageBackgroundColor)

                    GeometryReader { geo in
                        let aspect = Double(DigitalPuppetsSession.defaultWidth) / Double(DigitalPuppetsSession.defaultHeight)
                        let availW = max(100, geo.size.width - 32)
                        let availH = max(100, geo.size.height - 32)
                        let fitW = min(availW, availH * aspect)
                        let fitH = fitW / aspect

                        PixelBufferImageView(
                            buffer: puppets.renderCurrentFrame(),
                            revision: tickRevision
                        )
                        .frame(width: fitW, height: fitH)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(puppets.isRecording ? Color.red : Color.black.opacity(0.3), lineWidth: puppets.isRecording ? 4 : 2)
                        )
                        .shadow(radius: 8)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }

                    StudioStatusBannerView(message: $statusMessage, isBusy: isExporting)
                }
            }

            Divider()

            // Bottom Puppet Performance Action Keys & Export Bar
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(PuppetAction.allCases) { action in
                            Button {
                                trigger(action)
                            } label: {
                                Text(action.displayName)
                                    .font(.caption.weight(.bold))
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                Divider().frame(height: 36)

                Button {
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    let showTitle: String = switch puppets.castCount {
                    case 2: "\(puppets.character.displayName) Duet"
                    case 3: "Puppet Trio Show"
                    default: "\(puppets.character.displayName) Show"
                    }
                    onSendToSlideShow(frames, showTitle)
                    audioEngine.playCue(.cameraShutter)
                    statusMessage = "Sent \(showTitle) to SlideShow!"
                } label: {
                    Label("SlideShow", systemImage: "film.stack")
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    let poster = puppets.renderCurrentFrame()
                    let posterTitle = puppets.castCount == 3 ? "Puppet Trio Poster" : "\(puppets.character.displayName) Poster"
                    isExporting = true
                    statusMessage = "Saving Puppet poster to Gallery…"
                    Task {
                        statusMessage = await StudioExportPanels.savePosterToGalleryAsync(buffer: poster, title: posterTitle)
                        audioEngine.playCue(.cameraShutter)
                        isExporting = false
                    }
                } label: {
                    Label("Gallery", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)
                .help("Save current Puppet stage into My Artwork Gallery")

                Button("GIF") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .gif, defaultFileName: "PuppetShow.gif") else { return }
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    isExporting = true
                    statusMessage = "Exporting Puppet GIF…"
                    Task {
                        statusMessage = await StudioExportPanels.exportGIFAsync(frames: frames, fps: 10, to: url)
                        isExporting = false
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isExporting)

                StudioSoundtrackPicker(selection: $selectedSoundtrack)

                Button("MP4") {
                    guard let url = StudioExportPanels.pickSaveURL(contentType: .mpeg4Movie, defaultFileName: "PuppetShow.mp4") else { return }
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    let soundtrack = selectedSoundtrack
                    isExporting = true
                    statusMessage = "Exporting Puppet MP4…"
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4Async(frames: frames, fps: 10, soundtrack: soundtrack, to: url)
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
        .focusable()
        .focused($isStageFocused)
        .onAppear {
            isStageFocused = true
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "adwsjklADWSJKL ")) { press in
            switch press.characters.lowercased() {
            case "a": trigger(.waveLeft); return .handled
            case "d": trigger(.waveRight); return .handled
            case "w": trigger(.spinHead); return .handled
            case "s": trigger(.danceWiggle); return .handled
            case " ": trigger(.jump); return .handled
            case "j": trigger(.bigSmile); return .handled
            case "k": trigger(.surprised); return .handled
            case "l": trigger(.discoLights); return .handled
            default: return .ignored
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(55))
                if !Task.isCancelled && puppets.tickPhysics() {
                    tickRevision &+= 1
                }
            }
        }
    }

    private func trigger(_ action: PuppetAction) {
        isStageFocused = true
        puppets.perform(action)
        tickRevision &+= 1
        let cue: AudioCueID = switch action {
        case .jump: .puppetBoing
        case .waveLeft, .waveRight: .wackyBrushPop
        case .spinHead: .shapeDrag
        case .danceWiggle: .mixerWhir
        case .bigSmile: .ideaChime
        case .surprised: .undoGuy
        case .discoLights: .backgroundChime
        }
        audioEngine.playCue(cue)
    }
}
