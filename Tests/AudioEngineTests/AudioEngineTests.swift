@testable import AudioEngine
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
}
