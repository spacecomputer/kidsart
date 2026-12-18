import AppKit
import AudioEngine
import KidsArtCore
import StudioTimeline
import SwiftUI

/// Retro CRT television modal player for watching SlideShows with live Wacky TV effects
/// (Normal, Reverse, Upside-Down, Mirror Flip, Kaleidoscope, and Speed Control).
public struct WackyTVModalView: View {
    public let frames: [PixelBuffer]
    public let narrationsByFrame: [Int: String]
    public let audioClipsByFrame: [Int: Data]
    public let slideStartFrames: [Int]
    public let initialSoundtrack: StudioSoundtrackStyle
    public let audioEngine: KidsArtAudioEngine

    @Environment(\.dismiss) private var dismiss
    @State private var frameIndex: Int = 0
    @State private var isPlaying: Bool = true
    @State private var waitForClickMode: Bool = false
    @State private var isTheaterExpanded: Bool = false
    @State private var activeSoundtrack: StudioSoundtrackStyle
    @State private var cachedMusicWAVs: [StudioSoundtrackStyle: Data] = [:]
    @State private var activeEffect: WackyTVEffect = .normal
    @State private var speedMultiplier: Double = 1.0
    @State private var lastSpokenFrame: Int?

    public init(
        frames: [PixelBuffer],
        narrationsByFrame: [Int: String],
        audioClipsByFrame: [Int: Data] = [:],
        slideStartFrames: [Int] = [],
        initialSoundtrack: StudioSoundtrackStyle = .none,
        audioEngine: KidsArtAudioEngine
    ) {
        self.frames = frames
        self.narrationsByFrame = narrationsByFrame
        self.audioClipsByFrame = audioClipsByFrame
        self.slideStartFrames = slideStartFrames
        self.initialSoundtrack = initialSoundtrack
        self.audioEngine = audioEngine
        _activeSoundtrack = State(initialValue: initialSoundtrack)
    }

    private var effectiveSlideStarts: [Int] {
        slideStartFrames.isEmpty ? (frames.isEmpty ? [] : [0]) : slideStartFrames
    }

    private var currentSlideNumber: Int {
        let starts = effectiveSlideStarts
        guard !starts.isEmpty else { return 1 }
        return (starts.lastIndex(where: { $0 <= frameIndex }) ?? 0) + 1
    }

    private var modalSize: CGSize {
        guard isTheaterExpanded else { return CGSize(width: 860, height: 650) }
        if let visible = NSScreen.main?.visibleFrame {
            return CGSize(
                width: max(860, min(1160, visible.width - 80)),
                height: max(650, min(800, visible.height - 90))
            )
        }
        return CGSize(width: 1120, height: 780)
    }

    public var body: some View {
        VStack(spacing: 16) {
            // Retro rabbit-ear antennas header
            HStack {
                Text("📺 Wacky TV")
                    .font(.title2.weight(.black))
                Spacer()
                if waitForClickMode {
                    Text("Click TV or press → / Space to turn page")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                    Text("Slide \(currentSlideNumber) / \(max(1, effectiveSlideStarts.count))")
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(.secondary)
                } else {
                    Text("Frame \(min(frames.count, frameIndex + 1)) / \(max(1, frames.count))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Picker("Music", selection: $activeSoundtrack) {
                    ForEach(StudioSoundtrackStyle.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .labelsHidden()
                .frame(width: 145)
                .help("Play live synthesized background music while watching Wacky TV")

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isTheaterExpanded.toggle()
                    }
                } label: {
                    Label(
                        isTheaterExpanded ? "Compact TV" : "Theater",
                        systemImage: isTheaterExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right"
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Expand Wacky TV to Theater size")

                Button("Close") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }

            // Chunky Retro CRT TV Cabinet
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.35, green: 0.22, blue: 0.52), Color(red: 0.20, green: 0.12, blue: 0.34)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.orange, lineWidth: 4))

                VStack(spacing: 12) {
                    if !frames.isEmpty {
                        let rawFrame = frames[frameIndex % frames.count]
                        let filtered = WackyTVFilter.apply(activeEffect, to: rawFrame)
                        PixelBufferImageView(buffer: filtered, revision: UInt64(frameIndex))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Color.black, lineWidth: 5)
                            )
                            .shadow(color: .black.opacity(0.45), radius: 8)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if waitForClickMode {
                                    stepSlide(delta: 1)
                                }
                            }
                    } else {
                        Text("Add slides to watch them on Wacky TV!")
                            .foregroundStyle(.white)
                    }

                    // Retro TV Effect Knobs
                    HStack(spacing: 6) {
                        if waitForClickMode {
                            Button {
                                stepSlide(delta: -1)
                            } label: {
                                Image(systemName: "backward.frame.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                            .help("Previous slide")

                            Button {
                                stepSlide(delta: 1)
                            } label: {
                                Image(systemName: "forward.frame.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                            .help("Next slide")
                        } else {
                            Button {
                                isPlaying.toggle()
                            } label: {
                                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                    .frame(width: 26, height: 22)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                        }

                        Toggle("Click Mode", isOn: $waitForClickMode)
                            .toggleStyle(.button)
                            .controlSize(.small)
                            .tint(.yellow)
                            .help("Storybook mode: wait for a click to advance each slide")

                        ForEach(WackyTVEffect.allCases) { effect in
                            Button(effect.displayName) {
                                activeEffect = effect
                                audioEngine.playCue(.toolSelect)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .tint(activeEffect == effect ? .yellow : .white)
                        }

                        Spacer()

                        if !waitForClickMode {
                            Picker("Speed", selection: $speedMultiplier) {
                                Text("0.5×").tag(0.5)
                                Text("1×").tag(1.0)
                                Text("2×").tag(2.0)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 120)
                        }
                    }
                }
                .padding(20)
            }
        }
        .padding(isTheaterExpanded ? 12 : 20)
        .frame(width: modalSize.width, height: modalSize.height)
        .focusable()
        .onKeyPress(.rightArrow) {
            if waitForClickMode { stepSlide(delta: 1); return .handled }
            return .ignored
        }
        .onKeyPress(.leftArrow) {
            if waitForClickMode { stepSlide(delta: -1); return .handled }
            return .ignored
        }
        .onKeyPress(.space) {
            if waitForClickMode { stepSlide(delta: 1); return .handled }
            isPlaying.toggle()
            return .handled
        }
        .onChange(of: waitForClickMode) { _, clickMode in
            if clickMode {
                isPlaying = false
                let currentStart = effectiveSlideStarts.last(where: { $0 <= frameIndex }) ?? effectiveSlideStarts.first ?? 0
                frameIndex = currentStart
                lastSpokenFrame = nil
                triggerAudioForCurrentFrame()
            } else {
                isPlaying = true
            }
            syncSoundtrackPlayback()
        }
        .task(id: "\(isPlaying)-\(waitForClickMode)-\(speedMultiplier)-\(activeEffect.rawValue)") {
            guard !frames.isEmpty else { return }
            if waitForClickMode {
                triggerAudioForCurrentFrame()
                return
            }
            guard isPlaying else { return }
            while !Task.isCancelled && isPlaying && !waitForClickMode {
                triggerAudioForCurrentFrame()
                let delayMs = max(25, Int((100.0 / max(0.25, speedMultiplier)).rounded()))
                try? await Task.sleep(for: .milliseconds(delayMs))
                if !Task.isCancelled && isPlaying && !waitForClickMode {
                    let nextIdx: Int
                    if activeEffect == .reverse {
                        nextIdx = (frameIndex - 1 + frames.count) % frames.count
                    } else {
                        nextIdx = (frameIndex + 1) % frames.count
                    }
                    if nextIdx != frameIndex {
                        lastSpokenFrame = nil
                        frameIndex = nextIdx
                    }
                }
            }
        }
        .onAppear {
            syncSoundtrackPlayback()
        }
        .onChange(of: activeSoundtrack) { _, _ in
            syncSoundtrackPlayback()
        }
        .onChange(of: isPlaying) { _, _ in
            syncSoundtrackPlayback()
        }
        .onChange(of: audioEngine.isMuted) { _, _ in
            syncSoundtrackPlayback()
        }
        .onDisappear {
            audioEngine.stopSpeaking()
            audioEngine.stopLoopingMusic()
        }
    }

    private func syncSoundtrackPlayback() {
        let shouldPlayMusic = !audioEngine.isMuted && activeSoundtrack != .none && (isPlaying || waitForClickMode)
        guard shouldPlayMusic else {
            audioEngine.stopLoopingMusic()
            return
        }
        if let cached = cachedMusicWAVs[activeSoundtrack] {
            audioEngine.playLoopingMusicWAV(cached)
        } else if let wav = StudioMediaExporter.synthesizeSoundtrackWAV(style: activeSoundtrack) {
            cachedMusicWAVs[activeSoundtrack] = wav
            audioEngine.playLoopingMusicWAV(wav)
        }
    }

    private func triggerAudioForCurrentFrame() {
        guard lastSpokenFrame != frameIndex else { return }
        if let clip = audioClipsByFrame[frameIndex] {
            lastSpokenFrame = frameIndex
            audioEngine.playWAVData(clip)
        } else if let note = narrationsByFrame[frameIndex] {
            lastSpokenFrame = frameIndex
            audioEngine.speak(note)
        }
    }

    private func stepSlide(delta: Int) {
        let starts = effectiveSlideStarts
        guard !starts.isEmpty else { return }
        let currentSlideIdx = starts.lastIndex(where: { $0 <= frameIndex }) ?? 0
        let nextSlideIdx = (currentSlideIdx + delta + starts.count) % starts.count
        frameIndex = starts[nextSlideIdx]
        lastSpokenFrame = nil
        audioEngine.playCue(.slideTransition)
        triggerAudioForCurrentFrame()
    }
}
