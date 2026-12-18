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
    public let audioEngine: KidsArtAudioEngine

    @Environment(\.dismiss) private var dismiss
    @State private var frameIndex: Int = 0
    @State private var isPlaying: Bool = true
    @State private var activeEffect: WackyTVEffect = .normal
    @State private var speedMultiplier: Double = 1.0
    @State private var lastSpokenFrame: Int?

    public init(
        frames: [PixelBuffer],
        narrationsByFrame: [Int: String],
        audioClipsByFrame: [Int: Data] = [:],
        audioEngine: KidsArtAudioEngine
    ) {
        self.frames = frames
        self.narrationsByFrame = narrationsByFrame
        self.audioClipsByFrame = audioClipsByFrame
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 16) {
            // Retro rabbit-ear antennas header
            HStack {
                Text("📺 Wacky TV")
                    .font(.title2.weight(.black))
                Spacer()
                Text("Frame \(min(frames.count, frameIndex + 1)) / \(max(1, frames.count))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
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
                    } else {
                        Text("Add slides to watch them on Wacky TV!")
                            .foregroundStyle(.white)
                    }

                    // Retro TV Effect Knobs
                    HStack(spacing: 8) {
                        Button {
                            isPlaying.toggle()
                        } label: {
                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .frame(width: 28, height: 24)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)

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

                        Picker("Speed", selection: $speedMultiplier) {
                            Text("0.5×").tag(0.5)
                            Text("1×").tag(1.0)
                            Text("2×").tag(2.0)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 130)
                    }
                }
                .padding(20)
            }
        }
        .padding(20)
        .frame(width: 820, height: 640)
        .task(id: "\(isPlaying)-\(speedMultiplier)-\(activeEffect.rawValue)") {
            guard isPlaying, !frames.isEmpty else { return }
            while !Task.isCancelled && isPlaying {
                if lastSpokenFrame != frameIndex {
                    if let clip = audioClipsByFrame[frameIndex] {
                        lastSpokenFrame = frameIndex
                        audioEngine.playWAVData(clip)
                    } else if let note = narrationsByFrame[frameIndex] {
                        lastSpokenFrame = frameIndex
                        audioEngine.speak(note)
                    }
                }
                let delayMs = max(25, Int((100.0 / max(0.25, speedMultiplier)).rounded()))
                try? await Task.sleep(for: .milliseconds(delayMs))
                if !Task.isCancelled && isPlaying {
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
        .onDisappear {
            audioEngine.stopSpeaking()
        }
    }
}
