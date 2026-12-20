import AVFoundation
import Foundation
import KidsArtCore

/// Synthesizes clean-room procedural PCM sound effects for Milestone 0 cues.
public enum SoundSynthesizer {
    public static let sampleRate: Double = 44_100.0

    public static func makeFormat() -> AVAudioFormat {
        AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
    }

    /// Produces a crunchy early-90s ~11 kHz / 7-bit speaker rendition of a synthesized PCM buffer.
    public static func applyRetroLoFiQuantization(to source: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let dst = AVAudioPCMBuffer(pcmFormat: source.format, frameCapacity: source.frameCapacity),
              let srcData = source.floatChannelData?[0],
              let dstData = dst.floatChannelData?[0] else {
            return nil
        }
        let count = Int(source.frameLength)
        dst.frameLength = source.frameLength

        // 4x sample-and-hold (44.1 kHz -> 11.025 kHz) + 64-step (~7-bit) quantization
        let holdFactor = 4
        let quantLevels: Float = 48.0
        var heldSample: Float = 0
        for i in 0..<count {
            if i % holdFactor == 0 {
                let raw = max(-0.95, min(0.95, srcData[i]))
                heldSample = (raw * quantLevels).rounded() / quantLevels
            }
            dstData[i] = max(-0.95, min(0.95, heldSample))
        }
        return dst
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
        case .wackyBrushPop: duration = 0.09
        case .mixerWhir: duration = 0.36
        case .stampThump: duration = 0.14
        case .truckVroom: duration = 0.16
        case .truckScreech: duration = 0.24
        case .explosionBoom: duration = 0.65
        case .blackHoleWhoosh: duration = 0.72
        case .countdownBeep: duration = 0.16
        case .broomSweep: duration = 0.45
        case .typewriterClack: duration = 0.04
        case .backgroundChime: duration = 0.42
        case .kioskLock: duration = 0.22
        case .puppetBoing: duration = 0.26
        case .slideTransition: duration = 0.28
        case .cameraShutter: duration = 0.09
        case .brushBubblePop: duration = 0.11
        case .brushSprayHiss: duration = 0.12
        case .brushLeafRustle: duration = 0.13
        case .brushAuroraSynth: duration = 0.22
        case .brushSparkleChime: duration = 0.18
        case .brushZap: duration = 0.12
        case .brushFootstepThud: duration = 0.11
        case .brushSplatterSquelch: duration = 0.13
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

            case .wackyBrushPop:
                let baseFreq = 320.0 + Double(variant % 4) * 110.0
                let freq = baseFreq + u * 480.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * env * 0.24

            case .mixerWhir:
                // Mechanical kitchen blender FM whir
                let mod = sin(2.0 * Double.pi * 24.0 * t) * 120.0
                let freq = 260.0 + u * 280.0 + mod
                sample = (Float(sin(2.0 * Double.pi * freq * t)) * 0.28 + nextNoise() * 0.12) * env

            case .stampThump:
                // Punchy low rubber-stamp thump (variant shifts pitch slightly)
                let startFreq = max(75.0, 190.0 - Double(variant) * 24.0)
                let freq = startFreq * (1.0 - 0.65 * u)
                let thud = Float(sin(2.0 * Double.pi * freq * t)) * Float(exp(-u * 8.0)) * 0.55
                let tap = nextNoise() * Float(exp(-u * 18.0)) * 0.22
                sample = thud + tap

            case .truckVroom:
                // Low rumbling saw-like truck engine
                let freq = 72.0 + Double(variant % 3) * 14.0 + u * 35.0
                let saw = Float((t * freq).truncatingRemainder(dividingBy: 1.0) * 2.0 - 1.0)
                sample = (saw * 0.22 + nextNoise() * 0.08) * env

            case .truckScreech:
                // Tire brake screech
                let vibrato = sin(2.0 * Double.pi * 28.0 * t) * 70.0
                let freq = 1480.0 - u * 420.0 + vibrato
                sample = (Float(sin(2.0 * Double.pi * freq * t)) * 0.24 + nextNoise() * 0.10) * decay

            case .explosionBoom:
                // Classic cartoon TNT boom
                let sub = Float(sin(2.0 * Double.pi * (110.0 * (1.0 - 0.72 * u)) * t)) * Float(exp(-u * 3.5)) * 0.62
                let rumble = nextNoise() * Float(exp(-u * 4.0)) * 0.45
                sample = sub + rumble

            case .blackHoleWhoosh:
                // Sci-fi descending vortex swirl
                let swirl = sin(2.0 * Double.pi * (8.0 + u * 14.0) * t) * 90.0
                let freq = 520.0 * (1.0 - 0.8 * u) + swirl
                sample = (Float(sin(2.0 * Double.pi * freq * t)) * 0.30 + nextNoise() * 0.14) * env

            case .countdownBeep:
                let freq = 660.0 + Double(variant % 4) * 110.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.30

            case .broomSweep:
                // Whooshing bristle sweep
                let swish = nextNoise() * env * 0.28
                let tone = Float(sin(2.0 * Double.pi * (280.0 + u * 180.0) * t)) * env * 0.10
                sample = swish + tone

            case .typewriterClack:
                // Crisp mechanical typewriter key strike
                let click = nextNoise() * Float(exp(-u * 22.0)) * 0.42
                let ping = Float(sin(2.0 * Double.pi * 1650.0 * t)) * Float(exp(-u * 14.0)) * 0.16
                sample = click + ping

            case .backgroundChime:
                // Warm 3-note arpeggio chord
                let freq = u < 0.33 ? 523.25 : (u < 0.66 ? 659.25 : 783.99)
                sample = Float(sin(2.0 * Double.pi * freq * t)) * Float(exp(-u * 2.8)) * 0.26

            case .kioskLock:
                // Gentle two-tone lock chime
                let freq = u < 0.5 ? 440.0 : 587.33
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.24

            case .puppetBoing:
                // Springy cartoon puppet bounce
                let freq = 220.0 + sin(u * Double.pi * 6.0) * 140.0 + u * 260.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * decay * 0.34

            case .slideTransition:
                // Rising theatrical xylophone swoop
                let freq = 380.0 + u * u * 640.0
                sample = Float(sin(2.0 * Double.pi * freq * t)) * env * 0.24

            case .cameraShutter:
                // Crisp snapshot click
                let click = nextNoise() * Float(exp(-u * 18.0)) * 0.40
                let snap = Float(sin(2.0 * Double.pi * 1200.0 * t)) * Float(exp(-u * 12.0)) * 0.18
                sample = click + snap

            case .brushBubblePop:
                // Rising soap bubble bloop-pop
                let freq = (360.0 + Double(variant % 4) * 90.0) * (1.0 + 1.45 * u * u)
                sample = Float(sin(2.0 * Double.pi * freq * t)) * env * 0.28

            case .brushSprayHiss:
                // Soft airy aerosol spray can hiss
                let hiss = nextNoise() * env * 0.22
                let sheen = Float(sin(2.0 * Double.pi * (2400.0 + Double(variant % 3) * 320.0) * t)) * env * 0.05
                sample = hiss + sheen

            case .brushLeafRustle:
                // Gentle woodland leaf rustle + woody tap
                let rustle = nextNoise() * Float(sin(u * Double.pi * 2.0)) * 0.18
                let wood = Float(sin(2.0 * Double.pi * (440.0 + Double(variant % 4) * 70.0) * t)) * decay * 0.16
                sample = rustle + wood

            case .brushAuroraSynth:
                // Shimmering northern lights harmonic pad
                let base = 440.0 + Double(variant % 4) * 110.0
                let vib = sin(2.0 * Double.pi * 7.0 * t) * 12.0
                let pad = sin(2.0 * Double.pi * (base + vib) * t)
                let shimmer = sin(2.0 * Double.pi * (base * 1.5) * t) * 0.45
                sample = Float(pad + shimmer) * env * 0.20

            case .brushSparkleChime:
                // High twinkling starlight glockenspiel
                let notes = [1046.5, 1318.5, 1568.0, 2093.0]
                let f = notes[variant % notes.count]
                let bell = sin(2.0 * Double.pi * f * t) + sin(2.0 * Double.pi * f * 2.5 * t) * 0.25
                sample = Float(bell) * Float(exp(-u * 6.5)) * 0.22

            case .brushZap:
                // Electric lightning sawtooth chirp
                let freq = 1100.0 - u * 720.0 + sin(u * 40.0) * 120.0
                let saw = Float((t * freq).truncatingRemainder(dividingBy: 1.0) * 2.0 - 1.0)
                sample = (saw * 0.20 + nextNoise() * 0.08) * decay

            case .brushFootstepThud:
                // Playful alternating paw/boot pat
                let freq = (165.0 + Double(variant % 2) * 35.0) * (1.0 - 0.55 * u)
                let thump = Float(sin(2.0 * Double.pi * freq * t)) * Float(exp(-u * 9.0)) * 0.42
                let pat = nextNoise() * Float(exp(-u * 16.0)) * 0.14
                sample = thump + pat

            case .brushSplatterSquelch:
                // Wet paint droplet splat & drip
                let sweep = 520.0 - 340.0 * u + sin(u * 26.0) * 85.0
                let glop = Float(sin(2.0 * Double.pi * sweep * t)) * decay * 0.28
                let wet = nextNoise() * Float(exp(-u * 10.0)) * 0.20
                sample = glop + wet
            }

            channel[i] = max(-0.95, min(0.95, sample))
        }

        return buffer
    }
}
