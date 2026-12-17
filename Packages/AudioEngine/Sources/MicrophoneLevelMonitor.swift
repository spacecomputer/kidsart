import Accelerate
import AVFoundation
import Foundation
import Observation

public struct AudioSignalReading: Equatable, Sendable {
    /// Normalized RMS volume in [0, 1].
    public var rmsLevel: Double
    /// Normalized pitch estimate in [0, 1] (~120Hz..1200Hz mapped linearly).
    public var normalizedPitch: Double

    public init(rmsLevel: Double = 0, normalizedPitch: Double = 0.5) {
        self.rmsLevel = rmsLevel
        self.normalizedPitch = normalizedPitch
    }
}

/// Pure, hardware-independent audio DSP analyzer using Accelerate vDSP.
/// Computes RMS loudness and zero-crossing fundamental pitch for Sound Art painting.
public enum AudioSignalAnalyzer {
    public static func analyze(samples: [Float], sampleRate: Double = 44_100.0) -> AudioSignalReading {
        guard !samples.isEmpty, sampleRate > 0 else {
            return AudioSignalReading(rmsLevel: 0, normalizedPitch: 0.5)
        }

        // Compute RMS amplitude via vDSP_rmsqv
        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(samples.count))
        let normalizedRMS = min(1.0, max(0.0, Double(rms) * 3.5))

        // Estimate dominant frequency via zero-crossing rate (robust and ultra-low latency)
        var crossings = 0
        for i in 1..<samples.count {
            if (samples[i - 1] < 0 && samples[i] >= 0) || (samples[i - 1] >= 0 && samples[i] < 0) {
                crossings += 1
            }
        }
        let duration = Double(samples.count) / sampleRate
        let estimatedHz = duration > 0 ? (Double(crossings) / (2.0 * duration)) : 0
        let pitchNorm = min(1.0, max(0.0, (estimatedHz - 120.0) / 1080.0))

        return AudioSignalReading(
            rmsLevel: normalizedRMS,
            normalizedPitch: normalizedRMS < 0.03 ? 0.5 : pitchNorm
        )
    }
}

public enum MicrophonePermissionState: Equatable, Sendable {
    case idle
    case active
    case denied
    case missingUsageDescription
    case unavailable
}

/// Lazily taps the macOS microphone ONLY when Sound Art mode is activated by the user.
@Observable
@MainActor
public final class MicrophoneLevelMonitor {
    public private(set) var permissionState: MicrophonePermissionState = .idle
    public private(set) var latestReading: AudioSignalReading = AudioSignalReading()

    private var captureEngine: AVAudioEngine?

    public init() {}

    public var hasMicrophoneUsageDescription: Bool {
        Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil
    }

    public func startMonitoring() {
        guard permissionState != .active else { return }

        // Never call AVCaptureDevice.requestAccess without NSMicrophoneUsageDescription in Info.plist
        // to avoid macOS TCC SIGABRT crashes when running as a bare SwiftPM executable.
        guard hasMicrophoneUsageDescription else {
            permissionState = .missingUsageDescription
            return
        }

        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            beginAudioTap()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.beginAudioTap()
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

    public func stopMonitoring() {
        if let engine = captureEngine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            captureEngine = nil
        }
        latestReading = AudioSignalReading()
        if permissionState == .active {
            permissionState = .idle
        }
    }

    private func beginAudioTap() {
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            permissionState = .unavailable
            return
        }

        let sampleRate = format.sampleRate
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: channelData, count: count))
            let reading = AudioSignalAnalyzer.analyze(samples: samples, sampleRate: sampleRate)
            Task { @MainActor [weak self] in
                self?.latestReading = reading
            }
        }

        do {
            try engine.start()
            self.captureEngine = engine
            self.permissionState = .active
        } catch {
            inputNode.removeTap(onBus: 0)
            self.permissionState = .unavailable
        }
    }
}
