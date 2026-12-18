import AVFoundation
import Foundation
import KidsArtCore
import Observation
import os

/// Thread-safe accumulator for microphone PCM tap callbacks.
private final class RecordedSampleBuffer: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock(initialState: ([Float](), 44_100.0))

    func reset(sampleRate: Double) {
        lock.withLock { state in
            state.0.removeAll(keepingCapacity: true)
            state.1 = sampleRate
        }
    }

    func append(_ samples: [Float], maxSamples: Int) -> Int {
        lock.withLock { state in
            let remaining = max(0, maxSamples - state.0.count)
            if remaining > 0 {
                state.0.append(contentsOf: samples.prefix(remaining))
            }
            return state.0.count
        }
    }

    func snapshot() -> (samples: [Float], sampleRate: Double) {
        lock.withLock { state in
            (state.0, state.1)
        }
    }
}

/// TCC-safe macOS microphone voice recorder capturing up to 15 seconds of mono 44.1 kHz WAV audio
/// for .kidart drawing voice notes and .kidshow SlideShow slide voiceovers.
@Observable
@MainActor
public final class VoiceRecorder {
    public static let maxDurationSeconds: Double = 15.0

    public private(set) var isRecording: Bool = false
    public private(set) var elapsedSeconds: Double = 0
    public private(set) var inputLevel: Double = 0
    public private(set) var permissionState: MicrophonePermissionState = .idle

    private var captureEngine: AVAudioEngine?
    private let sampleBuffer = RecordedSampleBuffer()
    private var autoStopHandler: ((Data) -> Void)?

    public init() {}

    public var hasMicrophoneUsageDescription: Bool {
        Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil
    }

    public func startRecording(onAutoStop: ((Data) -> Void)? = nil) {
        guard !isRecording else { return }
        autoStopHandler = onAutoStop

        guard hasMicrophoneUsageDescription else {
            permissionState = .missingUsageDescription
            return
        }

        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            beginCapture()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.beginCapture()
                    } else {
                        self.permissionState = .denied
                    }
                }
            }
        case .denied, .restricted:
            permissionState = .denied
        @unknown default:
            permissionState = .unavailable
        }
    }

    @discardableResult
    public func stopRecording() -> Data? {
        guard isRecording else { return nil }
        if let engine = captureEngine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            captureEngine = nil
        }
        isRecording = false
        inputLevel = 0
        permissionState = .idle
        autoStopHandler = nil

        let (samples, rate) = sampleBuffer.snapshot()
        guard !samples.isEmpty else { return nil }
        return PCM16WavCodec.encode(
            floatSamples: samples,
            inputSampleRate: rate,
            targetSampleRate: PCM16WavCodec.standardSampleRate
        )
    }

    private func beginCapture() {
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            permissionState = .unavailable
            return
        }

        let sampleRate = format.sampleRate
        let maxSamples = Int((Self.maxDurationSeconds * sampleRate).rounded())
        sampleBuffer.reset(sampleRate: sampleRate)
        elapsedSeconds = 0
        inputLevel = 0

        let bufferBox = sampleBuffer
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] pcmBuffer, _ in
            guard let channelData = pcmBuffer.floatChannelData?[0] else { return }
            let count = Int(pcmBuffer.frameLength)
            let chunk = Array(UnsafeBufferPointer(start: channelData, count: count))
            let total = bufferBox.append(chunk, maxSamples: maxSamples)
            let reading = AudioSignalAnalyzer.analyze(samples: chunk, sampleRate: sampleRate)
            let seconds = Double(total) / sampleRate
            let hitLimit = total >= maxSamples

            Task { @MainActor [weak self] in
                guard let self, self.isRecording else { return }
                self.inputLevel = reading.rmsLevel
                self.elapsedSeconds = min(Self.maxDurationSeconds, seconds)
                if hitLimit {
                    let handler = self.autoStopHandler
                    if let wav = self.stopRecording() {
                        handler?(wav)
                    }
                }
            }
        }

        do {
            try engine.start()
            captureEngine = engine
            isRecording = true
            permissionState = .active
        } catch {
            inputNode.removeTap(onBus: 0)
            permissionState = .unavailable
        }
    }
}
