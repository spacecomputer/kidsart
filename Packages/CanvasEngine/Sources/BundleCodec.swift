import Foundation
import KidsArtCore

public enum KidsArtBundleError: Error, LocalizedError {
    case invalidBundleStructure
    case encodingFailed
    case decodingFailed

    public var errorDescription: String? {
        switch self {
        case .invalidBundleStructure: "The selected .kidart bundle is missing required files."
        case .encodingFailed: "Failed to encode artwork into a .kidart bundle."
        case .decodingFailed: "Failed to read canvas image data from the .kidart bundle."
        }
    }
}

/// Reads and writes `.kidart` directory bundles (`manifest.json`, `canvas.png`, and optional `audio/voice_note.wav`).
public enum KidsArtBundleCodec {
    public static let fileExtension = "kidart"
    public static let manifestFilename = "manifest.json"
    public static let canvasFilename = "canvas.png"
    public static let audioDirName = "audio"
    public static let voiceNoteFilename = "voice_note.wav"

    public static func makeFileWrapper(
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil
    ) throws -> FileWrapper {
        var updatedManifest = manifest
        updatedManifest.width = buffer.width
        updatedManifest.height = buffer.height
        updatedManifest.updatedAt = Date()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let manifestData = try encoder.encode(updatedManifest)

        guard let pngData = buffer.pngData() else {
            throw KidsArtBundleError.encodingFailed
        }

        let root = FileWrapper(directoryWithFileWrappers: [:])
        let manifestWrapper = FileWrapper(regularFileWithContents: manifestData)
        manifestWrapper.preferredFilename = manifestFilename
        let canvasWrapper = FileWrapper(regularFileWithContents: pngData)
        canvasWrapper.preferredFilename = canvasFilename

        root.addFileWrapper(manifestWrapper)
        root.addFileWrapper(canvasWrapper)

        if let voiceNoteWAV, !voiceNoteWAV.isEmpty {
            let wavWrapper = FileWrapper(regularFileWithContents: voiceNoteWAV)
            wavWrapper.preferredFilename = voiceNoteFilename
            let audioDir = FileWrapper(directoryWithFileWrappers: [voiceNoteFilename: wavWrapper])
            audioDir.preferredFilename = audioDirName
            root.addFileWrapper(audioDir)
        }
        return root
    }

    public static func writeBundle(
        to url: URL,
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil
    ) throws {
        let wrapper = try makeFileWrapper(buffer: buffer, manifest: manifest, voiceNoteWAV: voiceNoteWAV)
        try wrapper.write(to: url, options: [.atomic, .withNameUpdating], originalContentsURL: nil)
    }

    public static func readBundle(from url: URL) throws -> (PixelBuffer, KidsArtManifest) {
        let (buf, manifest, _) = try readBundleWithAudio(from: url)
        return (buf, manifest)
    }

    public static func readBundleWithAudio(from url: URL) throws -> (PixelBuffer, KidsArtManifest, Data?) {
        let manifestURL = url.appendingPathComponent(manifestFilename)
        let canvasURL = url.appendingPathComponent(canvasFilename)

        guard FileManager.default.fileExists(atPath: canvasURL.path) else {
            throw KidsArtBundleError.invalidBundleStructure
        }

        let pngData = try Data(contentsOf: canvasURL)
        guard let buffer = PixelBuffer.fromPNGData(pngData) else {
            throw KidsArtBundleError.decodingFailed
        }

        let manifest: KidsArtManifest
        if FileManager.default.fileExists(atPath: manifestURL.path) {
            let data = try Data(contentsOf: manifestURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            manifest = try decoder.decode(KidsArtManifest.self, from: data)
        } else {
            manifest = KidsArtManifest(width: buffer.width, height: buffer.height)
        }

        let voiceURL = url
            .appendingPathComponent(audioDirName, isDirectory: true)
            .appendingPathComponent(voiceNoteFilename)
        let voiceNoteWAV = FileManager.default.fileExists(atPath: voiceURL.path)
            ? (try? Data(contentsOf: voiceURL))
            : nil

        return (buffer, manifest, voiceNoteWAV)
    }
}
