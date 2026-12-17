import AudioEngine
import CanvasEngine
import KidsArtCore
import StudioTimeline
import SwiftUI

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
    @State private var statusMessage: String?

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
                    slideShow.addPaintingSlide(from: paintSession.committedBuffer, title: "Painting \(slideShow.slides.count + 1)")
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

                Spacer()

                Button {
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    tvFrames = timeline.frames
                    tvNarrations = timeline.narrationsByFrame
                    audioEngine.playCue(.slideTransition)
                    showWackyTV = true
                } label: {
                    Label("Watch on Wacky TV 📺", systemImage: "play.tv.fill")
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(slideShow.slides.isEmpty)

                Button("Export GIF") {
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    statusMessage = StudioExportPanels.exportGIF(frames: timeline.frames, fps: 10, defaultName: "MySlideShow")
                }
                .buttonStyle(.bordered)
                .disabled(slideShow.slides.isEmpty)

                Button("Export MP4") {
                    let timeline = slideShow.buildFlattenedTimeline(fps: 10)
                    Task {
                        statusMessage = await StudioExportPanels.exportMP4(frames: timeline.frames, fps: 10, defaultName: "MySlideShow")
                    }
                }
                .buttonStyle(.bordered)
                .disabled(slideShow.slides.isEmpty)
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

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThickMaterial, in: Capsule())
                        .padding(.top, 10)
                }
            }

            // Selected Slide Inspector Bar
            if let selIdx = slideShow.slides.firstIndex(where: { $0.id == slideShow.selectedSlideID }) {
                Divider()
                HStack(spacing: 14) {
                    Text("Slide #\(selIdx + 1)")
                        .font(.headline)

                    Picker("Transition", selection: Binding(
                        get: { slideShow.slides[selIdx].transition },
                        set: { slideShow.slides[selIdx].transition = $0 }
                    )) {
                        ForEach(SlideTransition.allCases) { tr in
                            Text(tr.displayName).tag(tr)
                        }
                    }
                    .frame(width: 185)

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
                }
                .padding(.horizontal, 14)
                .frame(height: 58)
                .background(Color(nsColor: .windowBackgroundColor))
            }
        }
        .sheet(isPresented: $showWackyTV) {
            WackyTVModalView(
                frames: tvFrames,
                narrationsByFrame: tvNarrations,
                audioEngine: audioEngine
            )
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

                Text("#\(index + 1) • \(slide.transition.displayName)")
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.ultraThickMaterial, in: Capsule())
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
