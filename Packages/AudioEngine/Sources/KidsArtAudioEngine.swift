import AVFoundation
import Foundation
import KidsArtCore
import Observation

/// Pure logic rate-limiter preventing continuous pointer drags from overwhelming the mixer.
public struct AudioCueDebouncer: Sendable {
    private var lastTriggerTimes: [AudioCueID: TimeInterval] = [:]

    public init() {}

    public func minimumInterval(for cue: AudioCueID) -> TimeInterval {
        switch cue {
        case .pencilScratch, .eraserScrub: 0.065
        case .wackyBrushPop, .brushBubblePop, .brushSprayHiss, .brushLeafRustle,
             .brushAuroraSynth, .brushSparkleChime, .brushZap, .brushFootstepThud,
             .brushSplatterSquelch:
            0.075
        case .shapeDrag, .truckVroom: 0.085
        case .mixerWhir: 0.12
        case .toolSelect, .colorPick, .paintSplash, .shapeCommit, .clearPop, .undoGuy,
             .redoPop, .ideaChime, .stampThump, .truckScreech, .explosionBoom,
             .blackHoleWhoosh, .countdownBeep, .broomSweep,
             .typewriterClack, .backgroundChime, .kioskLock,
             .puppetBoing, .slideTransition, .cameraShutter:
            0.02
        }
    }

    public mutating func shouldTrigger(_ cue: AudioCueID, at timestamp: TimeInterval) -> Bool {
        let minInterval = minimumInterval(for: cue)
        if let last = lastTriggerTimes[cue], (timestamp - last) < minInterval {
            return false
        }
        lastTriggerTimes[cue] = timestamp
        return true
    }

    public mutating func reset() {
        lastTriggerTimes.removeAll()
    }
}

/// Polyphonic low-latency audio mixer + AVSpeechSynthesizer for Undo Guy & Talking Help.
@Observable
@MainActor
public final class KidsArtAudioEngine {
    public var isMuted: Bool = false {
        didSet {
            if isMuted {
                stopSpeaking()
                stopLoopingMusic()
            }
        }
    }
    public var isSpeechEnabled: Bool = true
    public var classroomLanguage: ClassroomLanguage = .english
    /// When enabled, plays crunchy 11 kHz / 7-bit retro Mac speaker variants of synthesized sound effects.
    public var isRetroLoFiAudioEnabled: Bool = false

    private let engine = AVAudioEngine()
    private var playerPool: [AVAudioPlayerNode] = []
    private var pitchPool: [AVAudioUnitTimePitch] = []
    private var nextPlayerIndex: Int = 0
    private var cachedBuffers: [AudioCueID: [AVAudioPCMBuffer]] = [:]
    private var cachedRetroBuffers: [AudioCueID: [AVAudioPCMBuffer]] = [:]
    private var debouncer = AudioCueDebouncer()
    private var isEngineStarted: Bool = false

    private let speechSynthesizer = AVSpeechSynthesizer()
    private var voicePlayer: AVAudioPlayer?
    private var musicPlayer: AVAudioPlayer?
    private var lastUndoLineIndex: Int = -1

    public static let undoGuyLines: [String] = [
        "Uh-oh!",
        "Oops!",
        "I made a boo-boo!",
        "Wait a minute!",
        "Oh no!",
        "My bad!",
        "Yikes!"
    ]

    public init(preload: Bool = true) {
        if preload {
            setupMixerGraph()
        }
    }

    private func setupMixerGraph() {
        let format = SoundSynthesizer.makeFormat()
        let poolSize = 8
        for _ in 0..<poolSize {
            let node = AVAudioPlayerNode()
            let pitch = AVAudioUnitTimePitch()
            engine.attach(node)
            engine.attach(pitch)
            engine.connect(node, to: pitch, format: format)
            engine.connect(pitch, to: engine.mainMixerNode, format: format)
            playerPool.append(node)
            pitchPool.append(pitch)
        }

        for cue in AudioCueID.allCases {
            var variants: [AVAudioPCMBuffer] = []
            for v in 0..<4 {
                if let buf = SoundSynthesizer.synthesizeBuffer(for: cue, variant: v) {
                    variants.append(buf)
                }
            }
            cachedBuffers[cue] = variants
        }
    }

    private func ensureStarted() {
        guard !isEngineStarted else { return }
        do {
            try engine.start()
            isEngineStarted = true
        } catch {
            // Headless CI or systems without audio output stay silent gracefully.
            isEngineStarted = false
        }
    }

    /// Computes expressive pitch modulation (in cents) from pointer speed or stamp size intensity.
    /// Larger stamps shift deeper for a giant booming thump; faster pencil/brush drags brighten subtly.
    nonisolated public static func pitchCents(for cue: AudioCueID, intensity: Double) -> Float {
        let clamped = max(0.5, min(1.6, intensity))
        switch cue {
        case .stampThump:
            // Normal stamp (~0.90) -> +60 cents; Giant 5x stamp (~1.50) -> -420 cents booming thud!
            let normalized = (clamped - 0.90) / 0.60
            return Float(max(-480.0, min(180.0, 60.0 - normalized * 480.0)))
        case .pencilScratch, .eraserScrub, .truckVroom, .shapeDrag,
             .wackyBrushPop, .brushBubblePop, .brushSprayHiss, .brushLeafRustle,
             .brushAuroraSynth, .brushSparkleChime, .brushZap, .brushFootstepThud,
             .brushSplatterSquelch:
            // Faster movement (higher intensity) raises pitch gently for lively feedback
            return Float(max(-240.0, min(320.0, (clamped - 1.0) * 420.0)))
        default:
            return 0
        }
    }

    public func playCue(_ cue: AudioCueID, intensity: Double = 1.0) {
        guard !isMuted else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard debouncer.shouldTrigger(cue, at: now) else { return }

        if cue == .undoGuy {
            speakRandomUndoLine()
        }

        ensureStarted()
        guard isEngineStarted,
              !playerPool.isEmpty,
              let buffer = bufferForPlayback(cue: cue) else { return }

        let idx = nextPlayerIndex
        let node = playerPool[idx]
        nextPlayerIndex = (nextPlayerIndex + 1) % playerPool.count
        if idx < pitchPool.count {
            pitchPool[idx].pitch = Self.pitchCents(for: cue, intensity: intensity)
        }
        node.volume = Float(min(1.0, max(0.35, intensity * 0.85)))
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    private func bufferForPlayback(cue: AudioCueID) -> AVAudioPCMBuffer? {
        if isRetroLoFiAudioEnabled {
            if let retroVariants = cachedRetroBuffers[cue], let picked = retroVariants.randomElement() {
                return picked
            }
            if let modernVariants = cachedBuffers[cue] {
                let retroVariants = modernVariants.compactMap { SoundSynthesizer.applyRetroLoFiQuantization(to: $0) }
                cachedRetroBuffers[cue] = retroVariants
                if let picked = retroVariants.randomElement() {
                    return picked
                }
            }
        }
        return cachedBuffers[cue]?.randomElement()
    }

    public func stopSpeaking() {
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        stopVoicePlayback()
    }

    public func playWAVData(_ data: Data) {
        guard !isMuted, !data.isEmpty else { return }
        stopSpeaking()
        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = 0.95
            player.prepareToPlay()
            player.play()
            voicePlayer = player
        } catch {
            voicePlayer = nil
        }
    }

    public func stopVoicePlayback() {
        voicePlayer?.stop()
        voicePlayer = nil
    }

    /// Plays a gentle looping WAV soundtrack (such as Wacky TV background music) underneath voiceovers.
    public func playLoopingMusicWAV(_ data: Data) {
        stopLoopingMusic()
        guard !isMuted, !data.isEmpty else { return }
        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = 0.36
            player.numberOfLoops = -1
            player.prepareToPlay()
            player.play()
            musicPlayer = player
        } catch {
            musicPlayer = nil
        }
    }

    public func stopLoopingMusic() {
        musicPlayer?.stop()
        musicPlayer = nil
    }

    public func speak(_ text: String, voice: VoicePreset) {
        speak(text, pitch: voice.pitchMultiplier, rate: voice.speechRate)
    }

    public func speak(_ text: String, pitch: Float = 1.15, rate: Float = 0.52) {
        guard !isMuted, isSpeechEnabled else { return }
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: classroomLanguage.voiceLocale)
        utterance.pitchMultiplier = pitch
        utterance.rate = rate
        utterance.volume = 0.85
        speechSynthesizer.speak(utterance)
    }

    private func speakRandomUndoLine() {
        let lines = classroomLanguage.undoGuyLines
        guard !lines.isEmpty else { return }
        var idx = Int.random(in: 0..<lines.count)
        if lines.count > 1 && idx == lastUndoLineIndex {
            idx = (idx + 1) % lines.count
        }
        lastUndoLineIndex = idx
        speak(lines[idx], pitch: 1.25, rate: 0.55)
    }
}
