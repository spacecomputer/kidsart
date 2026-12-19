import Foundation
import KidsArtCore

public enum SlideShowBundleError: Error, LocalizedError {
    case invalidBundle
    case encodingFailed
    case decodingFailed

    public var errorDescription: String? {
        switch self {
        case .invalidBundle: "The selected .kidshow bundle is missing manifest or frames."
        case .encodingFailed: "Could not encode SlideShow frames into .kidshow bundle."
        case .decodingFailed: "Could not decode SlideShow frames from .kidshow bundle."
        }
    }
}

private struct SlideShowManifest: Codable {
    struct SlideEntry: Codable {
        var id: UUID
        var title: String
        var sourceKind: SlideSourceKind
        var durationSeconds: Double
        var transition: SlideTransition
        var spokenNarration: String
        var frameFiles: [String]
        var audioFile: String?
    }

    var formatVersion: Int
    var updatedAt: Date
    var slides: [SlideEntry]
}

/// Reads and writes `.kidshow` directory bundles preserving full SlideShow storyboards,
/// animated slide clips, transitions, durations, spoken narrations, and recorded WAV voiceovers.
public enum SlideShowBundleCodec {
    public static let fileExtension = "kidshow"
    private static let manifestFilename = "manifest.json"
    private static let framesDirName = "frames"
    private static let audioDirName = "audio"

    public static func writeBundle(slides: [SlideShowItem], to url: URL) throws {
        var entries: [SlideShowManifest.SlideEntry] = []
        var frameWrappers: [String: FileWrapper] = [:]
        var audioWrappers: [String: FileWrapper] = [:]

        for (slideIdx, slide) in slides.enumerated() {
            var fileNames: [String] = []
            for (frameIdx, frame) in slide.frames.enumerated() {
                guard let png = frame.pngData() else {
                    throw SlideShowBundleError.encodingFailed
                }
                let filename = "slide_\(slideIdx)_frame_\(frameIdx).png"
                let fw = FileWrapper(regularFileWithContents: png)
                fw.preferredFilename = filename
                frameWrappers[filename] = fw
                fileNames.append(filename)
            }

            var audioFileName: String?
            if let wav = slide.recordedAudioWAV, !wav.isEmpty {
                let name = "slide_\(slideIdx).wav"
                let fw = FileWrapper(regularFileWithContents: wav)
                fw.preferredFilename = name
                audioWrappers[name] = fw
                audioFileName = name
            }

            entries.append(
                SlideShowManifest.SlideEntry(
                    id: slide.id,
                    title: slide.title,
                    sourceKind: slide.sourceKind,
                    durationSeconds: slide.durationSeconds,
                    transition: slide.transition,
                    spokenNarration: slide.spokenNarration,
                    frameFiles: fileNames,
                    audioFile: audioFileName
                )
            )
        }

        let manifest = SlideShowManifest(formatVersion: 1, updatedAt: Date(), slides: entries)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let manifestData = try encoder.encode(manifest)

        let manifestWrapper = FileWrapper(regularFileWithContents: manifestData)
        manifestWrapper.preferredFilename = manifestFilename

        let framesDirWrapper = FileWrapper(directoryWithFileWrappers: frameWrappers)
        framesDirWrapper.preferredFilename = framesDirName

        var rootContents: [String: FileWrapper] = [
            manifestFilename: manifestWrapper,
            framesDirName: framesDirWrapper
        ]
        if !audioWrappers.isEmpty {
            let audioDirWrapper = FileWrapper(directoryWithFileWrappers: audioWrappers)
            audioDirWrapper.preferredFilename = audioDirName
            rootContents[audioDirName] = audioDirWrapper
        }

        if let coverFrame = slides.first?.frames.first,
           let thumbData = coverFrame.thumbnailPNGData(maxDimension: 512) {
            let thumbWrapper = FileWrapper(regularFileWithContents: thumbData)
            thumbWrapper.preferredFilename = "Thumbnail.png"
            let qlDir = FileWrapper(directoryWithFileWrappers: ["Thumbnail.png": thumbWrapper])
            qlDir.preferredFilename = "QuickLook"
            rootContents["QuickLook"] = qlDir
        }

        let root = FileWrapper(directoryWithFileWrappers: rootContents)
        try root.write(to: url, options: [.atomic, .withNameUpdating], originalContentsURL: nil)
    }

    public static func readBundle(from url: URL) throws -> [SlideShowItem] {
        let manifestURL = url.appendingPathComponent(manifestFilename)
        let framesDir = url.appendingPathComponent(framesDirName, isDirectory: true)
        let audioDir = url.appendingPathComponent(audioDirName, isDirectory: true)
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw SlideShowBundleError.invalidBundle
        }

        let data = try Data(contentsOf: manifestURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let manifest = try decoder.decode(SlideShowManifest.self, from: data)

        var result: [SlideShowItem] = []
        for entry in manifest.slides {
            var decodedFrames: [PixelBuffer] = []
            for file in entry.frameFiles {
                let frameURL = framesDir.appendingPathComponent(file)
                let png = try Data(contentsOf: frameURL)
                guard let buf = PixelBuffer.fromPNGData(png) else {
                    throw SlideShowBundleError.decodingFailed
                }
                decodedFrames.append(buf)
            }
            var loadedAudio: Data?
            if let audioFile = entry.audioFile {
                let audioURL = audioDir.appendingPathComponent(audioFile)
                if FileManager.default.fileExists(atPath: audioURL.path) {
                    loadedAudio = try? Data(contentsOf: audioURL)
                }
            }
            if !decodedFrames.isEmpty {
                result.append(
                    SlideShowItem(
                        id: entry.id,
                        title: entry.title,
                        sourceKind: entry.sourceKind,
                        frames: decodedFrames,
                        durationSeconds: entry.durationSeconds,
                        transition: entry.transition,
                        spokenNarration: entry.spokenNarration,
                        recordedAudioWAV: loadedAudio
                    )
                )
            }
        }
        return result
    }
}
