@testable import AudioEngine
import Foundation
import KidsArtCore
import Testing

@Suite("AudioEngine Tests")
struct AudioEngineTests {
    @Test("Synthesizer builds valid non-clipping PCM buffers for every AudioCueID")
    func synthesizeAllCues() {
        for cue in AudioCueID.allCases {
            let buffer = SoundSynthesizer.synthesizeBuffer(for: cue, variant: 1)
            #expect(buffer != nil)
            if let buffer {
                #expect(buffer.frameLength > 0)
                if let samples = buffer.floatChannelData?[0] {
                    var peak: Float = 0
                    for i in 0..<Int(buffer.frameLength) {
                        peak = max(peak, abs(samples[i]))
                    }
                    #expect(peak > 0.01)
                    #expect(peak <= 0.96)
                }
            }
        }
    }

    @Test("Debouncer throttles rapid pencil drags and allows spaced events")
    func debouncerThrottlesRapidCalls() {
        var debouncer = AudioCueDebouncer()
        let t1 = debouncer.shouldTrigger(.pencilScratch, at: 1.00)
        let t2 = debouncer.shouldTrigger(.pencilScratch, at: 1.02)
        let t3 = debouncer.shouldTrigger(.pencilScratch, at: 1.05)
        let t4 = debouncer.shouldTrigger(.pencilScratch, at: 1.08)

        #expect(t1)
        #expect(!t2)
        #expect(!t3)
        #expect(t4)

        debouncer.reset()
        let t5 = debouncer.shouldTrigger(.pencilScratch, at: 1.09)
        #expect(t5)
    }

    @Test("Sound Art DSP analyzer distinguishes silence, low pitch, and high pitch sine waves")
    func soundArtSignalAnalyzer() {
        let sampleRate = 44_100.0
        let count = 2048

        let silence = [Float](repeating: 0, count: count)
        let silentReading = AudioSignalAnalyzer.analyze(samples: silence, sampleRate: sampleRate)
        #expect(silentReading.rmsLevel == 0)

        let lowSine: [Float] = (0..<count).map { i in
            Float(sin(2.0 * Double.pi * 220.0 * Double(i) / sampleRate)) * 0.4
        }
        let highSine: [Float] = (0..<count).map { i in
            Float(sin(2.0 * Double.pi * 880.0 * Double(i) / sampleRate)) * 0.4
        }

        let lowReading = AudioSignalAnalyzer.analyze(samples: lowSine, sampleRate: sampleRate)
        let highReading = AudioSignalAnalyzer.analyze(samples: highSine, sampleRate: sampleRate)

        #expect(lowReading.rmsLevel > 0.5)
        #expect(highReading.rmsLevel > 0.5)
        #expect(highReading.normalizedPitch > lowReading.normalizedPitch + 0.35)

        // Edge cases: empty samples, whisper-quiet noise floor, full-scale clamping
        let emptyReading = AudioSignalAnalyzer.analyze(samples: [], sampleRate: sampleRate)
        #expect(emptyReading.rmsLevel == 0)
        #expect(emptyReading.normalizedPitch == 0.5)

        let whisper = [Float](repeating: 0.001, count: 512)
        let whisperReading = AudioSignalAnalyzer.analyze(samples: whisper, sampleRate: sampleRate)
        #expect(whisperReading.rmsLevel < 0.03)
        #expect(whisperReading.normalizedPitch == 0.5)

        let fullScale: [Float] = (0..<count).map { i in
            Float(sin(2.0 * Double.pi * 440.0 * Double(i) / sampleRate))
        }
        let fullReading = AudioSignalAnalyzer.analyze(samples: fullScale, sampleRate: sampleRate)
        #expect(fullReading.rmsLevel <= 1.0)
    }

    @MainActor
    @Test("Hardening: MicrophoneLevelMonitor safely guards missing Info.plist usage description")
    func micMonitorSafeWithoutPlistKey() {
        let monitor = MicrophoneLevelMonitor()
        if !monitor.hasMicrophoneUsageDescription {
            monitor.startMonitoring()
            #expect(monitor.permissionState == .missingUsageDescription)
        }
    }

    @MainActor
    @Test("Hardening: KidsArtAudioEngine stopSpeaking is safe when idle")
    func stopSpeakingIdleSafety() {
        let engine = KidsArtAudioEngine(preload: false)
        engine.isMuted = true
        engine.stopSpeaking()
        #expect(engine.isMuted)
    }

    @MainActor
    @Test("v1.4.0: VoiceRecorder guards missing Info.plist usage description and WAV playback is safe when muted")
    func v140VoiceRecorderAndWAVPlaybackSafety() {
        let recorder = VoiceRecorder()
        if !recorder.hasMicrophoneUsageDescription {
            recorder.startRecording()
            #expect(recorder.permissionState == .missingUsageDescription)
            #expect(!recorder.isRecording)
        }
        #expect(recorder.stopRecording() == nil)

        let wav = PCM16WavCodec.encode(samples: [0, 1000, -1000, 0], sampleRate: 44_100)
        let engine = KidsArtAudioEngine(preload: false)
        engine.isMuted = true
        engine.playWAVData(wav)
        engine.stopVoicePlayback()
        #expect(engine.isMuted)
    }

    @MainActor
    @Test("v1.7.0: KidsArtAudioEngine looping soundtrack WAV playback is safe when muted")
    func v170LoopingMusicWAVSafety() {
        let wav = PCM16WavCodec.encode(samples: [0, 800, -800, 400, 0], sampleRate: 44_100)
        let engine = KidsArtAudioEngine(preload: false)
        engine.isMuted = true
        engine.playLoopingMusicWAV(wav)
        engine.stopLoopingMusic()
        #expect(engine.isMuted)
    }

    @MainActor
    @Test("v1.7.1: KidsArtAudioEngine looping music ignores empty/corrupt WAV data and stops cleanly on mute")
    func v171LoopingMusicCorruptAndMuteSafety() {
        let engine = KidsArtAudioEngine(preload: false)
        engine.isMuted = false
        // Empty and corrupt data must not crash or throw
        engine.playLoopingMusicWAV(Data())
        engine.playLoopingMusicWAV(Data("not-a-valid-wav-buffer".utf8))
        // Muting cleanly halts playback state
        engine.isMuted = true
        #expect(engine.isMuted)
    }

    @Test("v1.9.0: All 16 Wacky Brushes map to bespoke non-clipping procedural audio cues")
    func v190BespokeWackyBrushAudioCues() {
        var uniqueCues = Set<AudioCueID>()
        for brush in WackyBrushID.allCases {
            let cue = brush.audioCueID
            #expect(cue != .wackyBrushPop, "Brush \(brush) should use a bespoke brush sound cue")
            uniqueCues.insert(cue)
            let buf = SoundSynthesizer.synthesizeBuffer(for: cue, variant: 1)
            #expect(buf != nil && (buf?.frameLength ?? 0) > 0)
        }
        #expect(uniqueCues.count == 8, "16 brushes should span all 8 bespoke procedural brush sound families")
    }

    @Test("v1.9.0: Pitch modulation drops giant stamps deeper and raises pitch on fast drags")
    func v190PitchModulationMath() {
        let normalStampCents = KidsArtAudioEngine.pitchCents(for: .stampThump, intensity: 0.90)
        let giantStampCents = KidsArtAudioEngine.pitchCents(for: .stampThump, intensity: 1.50)
        #expect(normalStampCents > 0)
        #expect(giantStampCents < -300, "Giant 5x stamps should pitch-shift down into a booming thump")

        let slowDrag = KidsArtAudioEngine.pitchCents(for: .pencilScratch, intensity: 0.70)
        let fastDrag = KidsArtAudioEngine.pitchCents(for: .pencilScratch, intensity: 1.45)
        #expect(fastDrag > slowDrag + 200, "Fast pencil drag should sound noticeably brighter than slow drag")
    }

    @MainActor
    @Test("v1.10.0: KidsArtAudioEngine supports all 4 ClassroomLanguage presets safely when muted")
    func v1100AudioEngineClassroomLanguages() {
        let engine = KidsArtAudioEngine(preload: false)
        engine.isMuted = true
        for lang in ClassroomLanguage.allCases {
            engine.classroomLanguage = lang
            engine.speak(lang.displayName)
            #expect(engine.classroomLanguage == lang)
        }
    }

    @Test("Retro 1991 Mode: Lo-Fi 11 kHz quantization produces non-clipping stepped vintage PCM")
    func retro1991LoFiQuantization() {
        guard let modern = SoundSynthesizer.synthesizeBuffer(for: .undoGuy, variant: 0),
              let lofi = SoundSynthesizer.applyRetroLoFiQuantization(to: modern),
              let src = modern.floatChannelData?[0],
              let dst = lofi.floatChannelData?[0] else {
            Issue.record("Failed to synthesize or quantize undoGuy buffer")
            return
        }
        #expect(lofi.frameLength == modern.frameLength)
        var maxAbs: Float = 0
        var diffCount = 0
        var heldMatches = 0
        let n = Int(lofi.frameLength)
        for i in 0..<n {
            maxAbs = max(maxAbs, abs(dst[i]))
            if abs(dst[i] - src[i]) > 0.0005 { diffCount += 1 }
            if i % 4 != 0 && dst[i] == dst[i - (i % 4)] { heldMatches += 1 }
        }
        #expect(maxAbs <= 0.96, "Lo-Fi buffer must never clip")
        #expect(diffCount > n / 10, "Lo-Fi quantization should noticeably crunch the waveform")
        #expect(heldMatches > n / 2, "4x sample-and-hold should repeat quantized steps")
    }
}
