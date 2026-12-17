import AVFoundation
import Foundation
import KidsArtCore

/// Synthesizes clean-room procedural PCM sound effects for Milestone 0 cues.
public enum SoundSynthesizer {
    public static let sampleRate: Double = 44_100.0

    public static func makeFormat() -> AVAudioFormat {
        AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
    }

    public static func synthesizeBuffer(for cue: AudioCueID, variant: Int = 0) -> AVAudioPCMBuffer? {
        let format = makeFormat()
        let duration: Double
        switch cue {
        case .toolSelect: duration = 0.055
        case .pencilScratch: duration = 0.045
        case .shapeDrag: duration = 0.06
        case .shapeCommit: duration = 0.08
        case .paintSplash: duration = 0.18
        case .eraserScrub: duration = 0.055
        case .clearPop: duration = 0.24
        case .undoGuy: duration = 0.22
        case .redoPop: duration = 0.12
        case .colorPick: duration = 0.05
        case .ideaChime: duration = 0.34
        }

        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        let total = Int(frameCount)
        var rngState: UInt64 = UInt64(abs(variant) + 1) &* 6364136223846793005 &+ 1442695040888963407

        @inline(__always)
        func nextNoise() -> Float {
            rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
            let val = Float((rngState >> 32) & 0xFFFF) / 32768.0 - 1.0
            return val
        }

        for i in 0..<total {
            let t = Double(i) / sampleRate
            let u = Double(i) / Double(max(1, total - 1))
            let env = Float(sin(u * Double.pi))
            let decay = Float(exp(-u * 5.0))
            var sample: Float = 0

            switch cue {
            case .toolSelect:
                let freq = 520.0 + Double(variant % 4) * 60.0 + u * 260.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.28

            case .pencilScratch:
                let chirp = Float(sin(2.0 * Double.pi * (950.0 + Double(variant % 5) * 140.0) * t))
                sample = (nextNoise() * 0.55 + chirp * 0.45) * env * 0.16

            case .shapeDrag:
                let freq = 340.0 + u * 220.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * env * 0.12

            case .shapeCommit:
                let freq = 660.0 - u * 240.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.30

            case .paintSplash:
                // Filtered liquid glug + bubble sweep
                let bubble = sin(2.0 * Double.pi * (240.0 + 520.0 * u * u) * t)
                let splashNoise = nextNoise() * Float(exp(-u * 7.0)) * 0.22
                sample = (Float(bubble) * decay * 0.32) + splashNoise

            case .eraserScrub:
                let squeak = Float(sin(2.0 * Double.pi * (1400.0 + 300.0 * sin(u * 18.0)) * t))
                sample = (nextNoise() * 0.5 + squeak * 0.5) * env * 0.15

            case .clearPop:
                let sweep = sin(2.0 * Double.pi * (480.0 * (1.0 - u * 0.7)) * t)
                let burst = nextNoise() * Float(exp(-u * 6.0)) * 0.25
                sample = Float(sweep) * decay * 0.35 + burst

            case .undoGuy:
                // Playful descending cartoon boing
                let wobble = sin(2.0 * Double.pi * 16.0 * t) * 45.0
                let freq = 420.0 - u * 180.0 + wobble
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.32

            case .redoPop:
                let freq = 340.0 + u * 360.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.28

            case .colorPick:
                let freq = 820.0 + Double(variant % 6) * 55.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.22

            case .ideaChime:
                // Cheerful 2-note fifth chime
                let f1 = u < 0.45 ? 523.25 : 783.99
                sample = Float(sin(2.0 * Double.pi * f1 * t)) * Float(exp(-u * 3.2)) * 0.28
            }

            channel[i] = max(-0.95, min(0.95, sample))
        }

        return buffer
    }
}
