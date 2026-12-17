import AudioEngine
import KidsArtCore
import StudioTimeline
import SwiftUI

public struct DigitalPuppetsWorkspaceView: View {
    public let puppets: DigitalPuppetsSession
    public let audioEngine: KidsArtAudioEngine
    public let onSendToSlideShow: ([PixelBuffer], String) -> Void

    @State private var tickRevision: UInt64 = 0
    @State private var statusMessage: String?

    public init(
        puppets: DigitalPuppetsSession,
        audioEngine: KidsArtAudioEngine,
        onSendToSlideShow: @escaping ([PixelBuffer], String) -> Void
    ) {
        self.puppets = puppets
        self.audioEngine = audioEngine
        self.onSendToSlideShow = onSendToSlideShow
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Left Puppet Cast & Stage Controls
                VStack(alignment: .leading, spacing: 10) {
                    Text("Puppet Cast")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    ForEach(PuppetCharacterID.allCases) { char in
                        Button {
                            puppets.character = char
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

                    Divider()

                    Text("Stage Backdrop")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    ForEach(BackgroundSceneID.scenes(in: .stampscapes)) { scene in
                        Button(scene.displayName) {
                            puppets.backdropScene = scene
                            audioEngine.playCue(.backgroundChime)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(puppets.backdropScene == scene ? .accentColor : .secondary)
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

                    Spacer()
                }
                .padding(10)
                .frame(width: 168)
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

                    if let statusMessage {
                        Text(statusMessage)
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThickMaterial, in: Capsule())
                            .padding(.top, 10)
                    }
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
                    onSendToSlideShow(frames, "\(puppets.character.displayName) Show")
                    audioEngine.playCue(.cameraShutter)
                    statusMessage = "Sent Puppet Show to SlideShow!"
                } label: {
                    Label("SlideShow", systemImage: "film.stack")
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button("GIF") {
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    statusMessage = StudioExportPanels.exportGIF(frames: frames, fps: 10, defaultName: "PuppetShow")
                }
                .buttonStyle(.bordered)

                Button("MP4") {
                    let frames = puppets.renderPerformanceFrames(fps: 10)
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4(frames: frames, fps: 10, defaultName: "PuppetShow")
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 12)
            .frame(height: 64)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .focusable()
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
                if !Task.isCancelled {
                    puppets.tickPhysics()
                    tickRevision &+= 1
                }
            }
        }
    }

    private func trigger(_ action: PuppetAction) {
        puppets.perform(action)
        tickRevision &+= 1
        audioEngine.playCue(.puppetBoing)
    }
}
