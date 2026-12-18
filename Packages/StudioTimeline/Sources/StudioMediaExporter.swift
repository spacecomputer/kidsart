@preconcurrency import AVFoundation
import CoreGraphics
import CoreMedia
import CoreVideo
import Foundation
import ImageIO
import KidsArtCore
import UniformTypeIdentifiers

public enum StudioExportError: Error, LocalizedError {
    case emptyFrames
    case destinationCreationFailed
    case writerFailed(String)

    public var errorDescription: String? {
        switch self {
        case .emptyFrames: "There are no frames to export."
        case .destinationCreationFailed: "Could not create the output file destination."
        case .writerFailed(let msg): "Video export failed: \(msg)"
        }
    }
}

/// Native macOS Animated GIF (ImageIO) and H.264 + AAC MP4 (AVAssetWriter) exporter for KidsArt Studio.
public enum StudioMediaExporter {
    /// Exports a sequence of PixelBuffer frames to a looping Animated GIF.
    public static func exportAnimatedGIF(
        frames: [PixelBuffer],
        fps: Double = 10.0,
        to url: URL
    ) throws {
        guard !frames.isEmpty else { throw StudioExportError.emptyFrames }
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.gif.identifier as CFString,
            frames.count,
            nil
        ) else {
            throw StudioExportError.destinationCreationFailed
        }

        let fileProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFLoopCount: 0
            ]
        ]
        CGImageDestinationSetProperties(destination, fileProps as CFDictionary)

        let delay = 1.0 / max(1.0, fps)
        let frameProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: delay,
                kCGImagePropertyGIFUnclampedDelayTime: delay
            ]
        ]

        for frame in frames {
            guard let cgImage = frame.makeCGImage() else { continue }
            CGImageDestinationAddImage(destination, cgImage, frameProps as CFDictionary)
        }

        guard CGImageDestinationFinalize(destination) else {
            throw StudioExportError.destinationCreationFailed
        }
    }

    /// Exports a sequence of PixelBuffer frames to a playable H.264 `.mp4` movie using AVAssetWriter,
    /// optionally muxing a clean-room synthesized AAC background soundtrack and/or recorded WAV voiceovers!
    public static func exportMP4(
        frames: [PixelBuffer],
        fps: Int = 10,
        soundtrack: StudioSoundtrackStyle = .none,
        voiceClipsByFrame: [Int: Data] = [:],
        to url: URL
    ) async throws {
        guard let first = frames.first else { throw StudioExportError.emptyFrames }
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        // H.264 prefers even dimensions
        let width = first.width % 2 == 0 ? first.width : first.width - 1
        let height = first.height % 2 == 0 ? first.height : first.height - 1
        let safeFPS = max(1, min(60, fps))

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height
        ]
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = false

        let pixelBufferAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: pixelBufferAttrs
        )

        guard writer.canAdd(videoInput) else {
            throw StudioExportError.writerFailed("AVAssetWriter cannot accept H.264 video input.")
        }
        writer.add(videoInput)

        // Decode any recorded slide voiceovers so we can mix them into the AAC track
        let sampleRate: Double = 44_100
        let decodedVoiceClips: [(startSample: Int, samples: [Float])] = voiceClipsByFrame
            .sorted { $0.key < $1.key }
            .compactMap { frameIndex, wavData in
                guard let decoded = PCM16WavCodec.decode(wavData), !decoded.samples.isEmpty else { return nil }
                let floats = decoded.samples.map { Float($0) / Float(Int16.max) }
                let normalized = PCM16WavCodec.resample(floats, fromRate: Double(decoded.sampleRate), toRate: sampleRate)
                let startSample = max(0, Int((Double(frameIndex) / Double(safeFPS) * sampleRate).rounded()))
                return (startSample, normalized)
            }

        // Optional AAC audio track (enabled whenever soundtrack OR voiceover clips are present)
        let includeAudioTrack = soundtrack != .none || !decodedVoiceClips.isEmpty
        var audioInput: AVAssetWriterInput?
        if includeAudioTrack {
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 96_000
            ]
            let aInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            aInput.expectsMediaDataInRealTime = false
            if writer.canAdd(aInput) {
                writer.add(aInput)
                audioInput = aInput
            }
        }

        guard writer.startWriting() else {
            throw StudioExportError.writerFailed(writer.error?.localizedDescription ?? "Unknown start error.")
        }
        writer.startSession(atSourceTime: .zero)

        // Write H.264 video frames
        for (index, frame) in frames.enumerated() {
            while !videoInput.isReadyForMoreMediaData {
                try await Task.sleep(for: .milliseconds(5))
            }

            guard let pool = adaptor.pixelBufferPool else {
                throw StudioExportError.writerFailed("Pixel buffer pool unavailable.")
            }
            var cvPixelBuffer: CVPixelBuffer?
            let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &cvPixelBuffer)
            guard status == kCVReturnSuccess, let pb = cvPixelBuffer else {
                throw StudioExportError.writerFailed("Could not allocate CVPixelBuffer.")
            }

            copyRGBA(from: frame, intoBGRA: pb, width: width, height: height)
            let time = CMTime(value: CMTimeValue(index), timescale: CMTimeScale(safeFPS))
            if !adaptor.append(pb, withPresentationTime: time) {
                throw StudioExportError.writerFailed(writer.error?.localizedDescription ?? "Failed appending frame \(index).")
            }
        }
        videoInput.markAsFinished()

        // Write clean-room synthesized AAC soundtrack mixed with any recorded slide voiceovers
        if let aInput = audioInput, includeAudioTrack {
            let totalDuration = max(0.05, Double(frames.count) / Double(safeFPS))
            let totalSamples = Int((totalDuration * sampleRate).rounded())
            let chunkSize = 4096
            var writtenSamples = 0

            while writtenSamples < totalSamples {
                while !aInput.isReadyForMoreMediaData {
                    try await Task.sleep(for: .milliseconds(5))
                }
                let count = min(chunkSize, totalSamples - writtenSamples)
                if let sampleBuf = makeMixedAudioSampleBuffer(
                    style: soundtrack,
                    voiceClips: decodedVoiceClips,
                    startSample: writtenSamples,
                    sampleCount: count,
                    sampleRate: sampleRate
                ) {
                    if !aInput.append(sampleBuf) {
                        throw StudioExportError.writerFailed(
                            writer.error?.localizedDescription ?? "Failed appending synthesized audio samples."
                        )
                    }
                }
                writtenSamples += count
            }
            aInput.markAsFinished()
        }

        await writer.finishWriting()
        if writer.status != .completed {
            throw StudioExportError.writerFailed(writer.error?.localizedDescription ?? "Writer did not complete.")
        }
    }

    private static func makeMixedAudioSampleBuffer(
        style: StudioSoundtrackStyle,
        voiceClips: [(startSample: Int, samples: [Float])],
        startSample: Int,
        sampleCount: Int,
        sampleRate: Double
    ) -> CMSampleBuffer? {
        // Cheerful pentatonic melodies (C5, D5, E5, G5, A5, C6)
        let notes: [Double] = switch style {
        case .playfulMarimba: [523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 587.33]
        case .retroChiptune:  [523.25, 587.33, 659.25, 783.99, 1046.50, 783.99, 659.25, 783.99]
        case .spaceSynth:     [261.63, 329.63, 392.00, 523.25, 440.00, 392.00, 329.63, 293.66]
        case .none:           [440.0]
        }

        var pcm = [Int16](repeating: 0, count: sampleCount)
        let beatDuration = style == .spaceSynth ? 0.45 : 0.25

        for i in 0..<sampleCount {
            let globalIdx = startSample + i
            let t = Double(globalIdx) / sampleRate
            let beatIndex = Int(t / beatDuration)
            let beatLocal = t.truncatingRemainder(dividingBy: beatDuration) / beatDuration
            let freq = notes[beatIndex % notes.count]

            let musicVal: Double
            switch style {
            case .playfulMarimba:
                let env = exp(-beatLocal * 6.0)
                let fundamental = sin(2.0 * Double.pi * freq * t)
                let overtone = sin(2.0 * Double.pi * freq * 4.0 * t) * 0.22 * exp(-beatLocal * 12.0)
                musicVal = (fundamental + overtone) * env * 0.35

            case .retroChiptune:
                let env = beatLocal < 0.85 ? 1.0 : (1.0 - beatLocal) / 0.15
                let square = sin(2.0 * Double.pi * freq * t) >= 0 ? 1.0 : -1.0
                let bass = sin(2.0 * Double.pi * (freq * 0.5) * t)
                musicVal = (square * 0.14 + bass * 0.18) * env

            case .spaceSynth:
                let env = sin(beatLocal * Double.pi)
                let vibrato = sin(2.0 * Double.pi * 5.0 * t) * 4.0
                let pad = sin(2.0 * Double.pi * (freq + vibrato) * t)
                let fifth = sin(2.0 * Double.pi * (freq * 1.5) * t) * 0.4
                musicVal = (pad + fifth) * env * 0.28

            case .none:
                musicVal = 0
            }

            var voiceVal = 0.0
            var voiceActive = false
            for clip in voiceClips {
                let rel = globalIdx - clip.startSample
                if rel >= 0 && rel < clip.samples.count {
                    voiceVal += Double(clip.samples[rel])
                    voiceActive = true
                }
            }

            // Gently duck background music while a child's recorded voiceover is speaking
            let mixed = (voiceActive ? musicVal * 0.35 : musicVal) + voiceVal * 0.90
            let clamped = max(-0.95, min(0.95, mixed))
            pcm[i] = Int16((clamped * Double(Int16.max)).rounded())
        }

        var asbd = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 2,
            mFramesPerPacket: 1,
            mBytesPerFrame: 2,
            mChannelsPerFrame: 1,
            mBitsPerChannel: 16,
            mReserved: 0
        )

        var formatDesc: CMAudioFormatDescription?
        guard CMAudioFormatDescriptionCreate(
            allocator: kCFAllocatorDefault,
            asbd: &asbd,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &formatDesc
        ) == noErr, let formatDesc else {
            return nil
        }

        let byteCount = sampleCount * MemoryLayout<Int16>.size
        var blockBuffer: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(
            allocator: kCFAllocatorDefault,
            memoryBlock: nil,
            blockLength: byteCount,
            blockAllocator: kCFAllocatorDefault,
            customBlockSource: nil,
            offsetToData: 0,
            dataLength: byteCount,
            flags: 0,
            blockBufferOut: &blockBuffer
        ) == noErr, let blockBuffer else {
            return nil
        }

        let copyStatus = pcm.withUnsafeBytes { rawPtr in
            guard let base = rawPtr.baseAddress else { return OSStatus(-1) }
            return CMBlockBufferReplaceDataBytes(
                with: base,
                blockBuffer: blockBuffer,
                offsetIntoDestination: 0,
                dataLength: byteCount
            )
        }
        guard copyStatus == noErr else { return nil }

        let pts = CMTime(value: CMTimeValue(startSample), timescale: CMTimeScale(sampleRate))
        var sampleBuffer: CMSampleBuffer?
        let status = CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: kCFAllocatorDefault,
            dataBuffer: blockBuffer,
            formatDescription: formatDesc,
            sampleCount: sampleCount,
            presentationTimeStamp: pts,
            packetDescriptions: nil,
            sampleBufferOut: &sampleBuffer
        )
        return status == noErr ? sampleBuffer : nil
    }

    /// Synthesizes a seamless looping 44.1 kHz mono WAV buffer for live Wacky TV soundtrack playback.
    public static func synthesizeSoundtrackWAV(
        style: StudioSoundtrackStyle,
        durationSeconds: Double? = nil,
        sampleRate: Double = 44_100.0
    ) -> Data? {
        guard style != .none else { return nil }
        let notes: [Double] = switch style {
        case .playfulMarimba: [523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 587.33]
        case .retroChiptune:  [523.25, 587.33, 659.25, 783.99, 1046.50, 783.99, 659.25, 783.99]
        case .spaceSynth:     [261.63, 329.63, 392.00, 523.25, 440.00, 392.00, 329.63, 293.66]
        case .none:           [440.0]
        }
        let beatDuration = style == .spaceSynth ? 0.45 : 0.25
        let phraseDuration = durationSeconds ?? (beatDuration * Double(notes.count))
        let sampleCount = max(1, Int((phraseDuration * sampleRate).rounded()))
        var pcm = [Int16](repeating: 0, count: sampleCount)

        for i in 0..<sampleCount {
            let t = Double(i) / sampleRate
            let beatIndex = Int(t / beatDuration)
            let beatLocal = t.truncatingRemainder(dividingBy: beatDuration) / beatDuration
            let freq = notes[beatIndex % notes.count]

            let musicVal: Double
            switch style {
            case .playfulMarimba:
                let env = exp(-beatLocal * 6.0)
                let fundamental = sin(2.0 * Double.pi * freq * t)
                let overtone = sin(2.0 * Double.pi * freq * 4.0 * t) * 0.22 * exp(-beatLocal * 12.0)
                musicVal = (fundamental + overtone) * env * 0.35
            case .retroChiptune:
                let env = beatLocal < 0.85 ? 1.0 : (1.0 - beatLocal) / 0.15
                let square = sin(2.0 * Double.pi * freq * t) >= 0 ? 1.0 : -1.0
                let bass = sin(2.0 * Double.pi * (freq * 0.5) * t)
                musicVal = (square * 0.14 + bass * 0.18) * env
            case .spaceSynth:
                let env = sin(beatLocal * Double.pi)
                let vibrato = sin(2.0 * Double.pi * 5.0 * t) * 4.0
                let pad = sin(2.0 * Double.pi * (freq + vibrato) * t)
                let fifth = sin(2.0 * Double.pi * (freq * 1.5) * t) * 0.4
                musicVal = (pad + fifth) * env * 0.28
            case .none:
                musicVal = 0
            }
            let clamped = max(-0.95, min(0.95, musicVal))
            pcm[i] = Int16((clamped * Double(Int16.max)).rounded())
        }

        return PCM16WavCodec.encode(samples: pcm, sampleRate: Int(sampleRate))
    }

    private static func copyRGBA(from src: PixelBuffer, intoBGRA dst: CVPixelBuffer, width: Int, height: Int) {
        CVPixelBufferLockBaseAddress(dst, [])
        defer { CVPixelBufferUnlockBaseAddress(dst, []) }
        guard let base = CVPixelBufferGetBaseAddress(dst) else { return }
        let dstBytesPerRow = CVPixelBufferGetBytesPerRow(dst)
        let dstPtr = base.assumingMemoryBound(to: UInt8.self)

        for y in 0..<height {
            let dstRow = y * dstBytesPerRow
            for x in 0..<width {
                let p = src.pixel(x: x, y: y)
                let off = dstRow + x * 4
                dstPtr[off] = p.b
                dstPtr[off + 1] = p.g
                dstPtr[off + 2] = p.r
                dstPtr[off + 3] = p.a
            }
        }
    }
}
