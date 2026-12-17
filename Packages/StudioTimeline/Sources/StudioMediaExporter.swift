@preconcurrency import AVFoundation
import CoreGraphics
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

/// Native macOS Animated GIF (ImageIO) and H.264 MP4 (AVAssetWriter) exporter for KidsArt Studio.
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

    /// Exports a sequence of PixelBuffer frames to a playable H.264 `.mp4` movie using AVAssetWriter.
    public static func exportMP4(
        frames: [PixelBuffer],
        fps: Int = 10,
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
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        input.expectsMediaDataInRealTime = false

        let pixelBufferAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: pixelBufferAttrs
        )

        guard writer.canAdd(input) else {
            throw StudioExportError.writerFailed("AVAssetWriter cannot accept H.264 video input.")
        }
        writer.add(input)

        guard writer.startWriting() else {
            throw StudioExportError.writerFailed(writer.error?.localizedDescription ?? "Unknown start error.")
        }
        writer.startSession(atSourceTime: .zero)

        for (index, frame) in frames.enumerated() {
            while !input.isReadyForMoreMediaData {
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

        input.markAsFinished()
        await writer.finishWriting()
        if writer.status != .completed {
            throw StudioExportError.writerFailed(writer.error?.localizedDescription ?? "Writer did not complete.")
        }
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
