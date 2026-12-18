import Foundation

/// Pure-Swift RIFF/WAVE 16-bit signed mono PCM codec with linear resampling.
/// Used across VoiceRecorder, .kidart voice notes, .kidshow slide voiceovers, and MP4 mixing.
public enum PCM16WavCodec {
    public static let standardSampleRate: Int = 44_100

    /// Encodes 16-bit signed mono PCM samples into a standard RIFF/WAVE `.wav` buffer.
    public static func encode(samples: [Int16], sampleRate: Int = standardSampleRate) -> Data {
        let safeRate = max(8_000, sampleRate)
        let dataByteCount = samples.count * MemoryLayout<Int16>.size
        let riffChunkSize = 36 + dataByteCount
        let byteRate = safeRate * 2 // mono * 16-bit

        var data = Data(capacity: 44 + dataByteCount)
        data.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
        appendLittleEndian(UInt32(riffChunkSize), to: &data)
        data.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"

        // "fmt " subchunk
        data.append(contentsOf: [0x66, 0x6D, 0x74, 0x20])
        appendLittleEndian(UInt32(16), to: &data)         // PCM fmt chunk size
        appendLittleEndian(UInt16(1), to: &data)          // AudioFormat = 1 (PCM)
        appendLittleEndian(UInt16(1), to: &data)          // NumChannels = 1 (Mono)
        appendLittleEndian(UInt32(safeRate), to: &data)   // SampleRate
        appendLittleEndian(UInt32(byteRate), to: &data)   // ByteRate
        appendLittleEndian(UInt16(2), to: &data)          // BlockAlign
        appendLittleEndian(UInt16(16), to: &data)         // BitsPerSample

        // "data" subchunk
        data.append(contentsOf: [0x64, 0x61, 0x74, 0x61])
        appendLittleEndian(UInt32(dataByteCount), to: &data)

        samples.withUnsafeBytes { raw in
            if let base = raw.baseAddress {
                data.append(base.assumingMemoryBound(to: UInt8.self), count: dataByteCount)
            }
        }
        return data
    }

    /// Resamples mono floating-point audio in `[-1, 1]` to `targetSampleRate` and encodes as 16-bit WAV.
    public static func encode(
        floatSamples: [Float],
        inputSampleRate: Double,
        targetSampleRate: Int = standardSampleRate
    ) -> Data {
        guard !floatSamples.isEmpty, inputSampleRate > 0 else {
            return encode(samples: [], sampleRate: targetSampleRate)
        }
        let resampled = resample(
            floatSamples,
            fromRate: inputSampleRate,
            toRate: Double(max(8_000, targetSampleRate))
        )
        let pcm16: [Int16] = resampled.map { sample in
            let clamped = max(-0.98, min(0.98, Double(sample)))
            return Int16((clamped * Double(Int16.max)).rounded())
        }
        return encode(samples: pcm16, sampleRate: targetSampleRate)
    }

    /// Decodes a 16-bit signed mono (or multi-channel downmixed) PCM WAV buffer into `(samples, sampleRate)`.
    /// Safely handles `Data` slices and validates that both `"fmt "` and `"data"` chunks are present.
    public static func decode(_ data: Data) -> (samples: [Int16], sampleRate: Int)? {
        let bytes = Array(data)
        guard bytes.count >= 44 else { return nil }
        guard String(decoding: bytes[0..<4], as: UTF8.self) == "RIFF",
              String(decoding: bytes[8..<12], as: UTF8.self) == "WAVE" else {
            return nil
        }

        var offset = 12
        var sawFmtChunk = false
        var sampleRate = 0
        var channels: UInt16 = 0
        var bitsPerSample: UInt16 = 0
        var audioFormat: UInt16 = 0
        var pcmRange: Range<Int>?

        while offset + 8 <= bytes.count {
            let chunkID = String(decoding: bytes[offset..<(offset + 4)], as: UTF8.self)
            let chunkSize = Int(readUInt32LE(bytes, at: offset + 4))
            let bodyStart = offset + 8
            let bodyEnd = min(bytes.count, bodyStart + chunkSize)

            if chunkID == "fmt ", bodyStart + 16 <= bodyEnd {
                audioFormat = readUInt16LE(bytes, at: bodyStart)
                channels = readUInt16LE(bytes, at: bodyStart + 2)
                sampleRate = Int(readUInt32LE(bytes, at: bodyStart + 4))
                bitsPerSample = readUInt16LE(bytes, at: bodyStart + 14)
                sawFmtChunk = true
            } else if chunkID == "data" {
                pcmRange = bodyStart..<bodyEnd
            }

            if sawFmtChunk && pcmRange != nil {
                break
            }

            // WAV chunks are word-aligned (padded to even byte boundaries)
            let advance = chunkSize + (chunkSize % 2)
            guard advance >= 0, bodyStart <= bytes.count - advance else { break }
            offset = bodyStart + advance
        }

        guard sawFmtChunk, audioFormat == 1, bitsPerSample == 16, channels >= 1, sampleRate > 0, let pcmRange else {
            return nil
        }

        let frameBytes = Int(channels) * 2
        let frameCount = (pcmRange.upperBound - pcmRange.lowerBound) / max(2, frameBytes)
        var out = [Int16](repeating: 0, count: frameCount)
        for i in 0..<frameCount {
            let base = pcmRange.lowerBound + i * frameBytes
            // Mix down to mono if multi-channel
            var sum = 0
            for ch in 0..<Int(channels) {
                let sample = Int16(bitPattern: readUInt16LE(bytes, at: base + ch * 2))
                sum += Int(sample)
            }
            out[i] = Int16(max(Int(Int16.min), min(Int(Int16.max), sum / Int(channels))))
        }
        return (out, sampleRate)
    }

    public static func durationSeconds(of data: Data) -> Double {
        guard let decoded = decode(data), decoded.sampleRate > 0 else { return 0 }
        return Double(decoded.samples.count) / Double(decoded.sampleRate)
    }

    public static func resample(_ samples: [Float], fromRate: Double, toRate: Double) -> [Float] {
        guard !samples.isEmpty, fromRate > 0, toRate > 0 else { return [] }
        if abs(fromRate - toRate) < 1.0 { return samples }
        let ratio = fromRate / toRate
        let outCount = max(1, Int((Double(samples.count) / ratio).rounded()))
        var out = [Float](repeating: 0, count: outCount)
        let lastIdx = samples.count - 1
        for i in 0..<outCount {
            let srcPos = Double(i) * ratio
            let idx0 = min(lastIdx, Int(srcPos))
            let idx1 = min(lastIdx, idx0 + 1)
            let frac = Float(srcPos - Double(idx0))
            out[i] = samples[idx0] * (1.0 - frac) + samples[idx1] * frac
        }
        return out
    }

    private static func appendLittleEndian<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { raw in
            data.append(contentsOf: raw)
        }
    }

    private static func readUInt16LE(_ bytes: [UInt8], at offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
    }

    private static func readUInt32LE(_ bytes: [UInt8], at offset: Int) -> UInt32 {
        UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
    }
}
