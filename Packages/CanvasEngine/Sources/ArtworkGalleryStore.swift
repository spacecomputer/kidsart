import Foundation
import KidsArtCore

/// Represents a saved `.kidart` drawing discovered in the user's Gallery or Autosave folder.
public struct ArtworkGalleryEntry: Identifiable, Equatable, Sendable {
    public let id: URL
    public let url: URL
    public let title: String
    public let updatedAt: Date
    public let isAutosave: Bool
    public let hasVoiceNote: Bool
    public let thumbnailPNGData: Data?

    public init(
        url: URL,
        title: String,
        updatedAt: Date,
        isAutosave: Bool,
        hasVoiceNote: Bool,
        thumbnailPNGData: Data?
    ) {
        self.id = url
        self.url = url
        self.title = title
        self.updatedAt = updatedAt
        self.isAutosave = isAutosave
        self.hasVoiceNote = hasVoiceNote
        self.thumbnailPNGData = thumbnailPNGData
    }
}

/// Manages one-click saving, browsing, and cleanup of `.kidart` masterpieces in
/// `~/Pictures/KidsArt Gallery/` and `~/Pictures/KidsArt Autosave/`.
public enum ArtworkGalleryStore {
    public static func defaultGalleryDirectory() -> URL {
        if let pictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first {
            return pictures.appendingPathComponent("KidsArt Gallery", isDirectory: true)
        }
        return FileManager.default.temporaryDirectory.appendingPathComponent("KidsArt Gallery", isDirectory: true)
    }

    public static func defaultAutosaveDirectory() -> URL {
        if let pictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first {
            return pictures.appendingPathComponent("KidsArt Autosave", isDirectory: true)
        }
        return FileManager.default.temporaryDirectory.appendingPathComponent("KidsArt Autosave", isDirectory: true)
    }

    /// Saves a `.kidart` bundle directly into the Gallery directory with a clean, unique filename.
    @discardableResult
    public static func saveToGallery(
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil,
        title: String = "My Picture",
        galleryDirectory: URL = defaultGalleryDirectory()
    ) throws -> URL {
        try FileManager.default.createDirectory(at: galleryDirectory, withIntermediateDirectories: true)
        let sanitized = title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let baseName = sanitized.isEmpty ? "My Picture" : sanitized

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: Date())
        let filename = "\(baseName) \(stamp).\(KidsArtBundleCodec.fileExtension)"
        let targetURL = galleryDirectory.appendingPathComponent(filename, isDirectory: true)

        try KidsArtBundleCodec.writeBundle(
            to: targetURL,
            buffer: buffer,
            manifest: manifest,
            voiceNoteWAV: voiceNoteWAV
        )
        return targetURL.resolvingSymlinksInPath()
    }

    /// Scans both Gallery and Autosave directories for `.kidart` bundles, sorted newest-first.
    public static func loadEntries(
        galleryDirectory: URL = defaultGalleryDirectory(),
        autosaveDirectory: URL = defaultAutosaveDirectory()
    ) -> [ArtworkGalleryEntry] {
        var entries: [ArtworkGalleryEntry] = []
        entries.append(contentsOf: scan(directory: galleryDirectory, isAutosave: false))
        entries.append(contentsOf: scan(directory: autosaveDirectory, isAutosave: true))
        return entries.sorted { $0.updatedAt > $1.updatedAt }
    }

    public static func deleteEntry(at url: URL) throws {
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private static func scan(directory: URL, isAutosave: Bool) -> [ArtworkGalleryEntry] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var result: [ArtworkGalleryEntry] = []
        for url in urls where url.pathExtension.lowercased() == KidsArtBundleCodec.fileExtension {
            let canvasURL = url.appendingPathComponent(KidsArtBundleCodec.canvasFilename)
            guard FileManager.default.fileExists(atPath: canvasURL.path) else { continue }

            let attrs = try? url.resourceValues(forKeys: [.contentModificationDateKey])
            let updatedAt = attrs?.contentModificationDate ?? Date.distantPast
            let voiceURL = url
                .appendingPathComponent(KidsArtBundleCodec.audioDirName, isDirectory: true)
                .appendingPathComponent(KidsArtBundleCodec.voiceNoteFilename)
            let hasVoice = FileManager.default.fileExists(atPath: voiceURL.path)
            let thumbData = try? Data(contentsOf: canvasURL)

            let resolvedURL = url.resolvingSymlinksInPath()
            result.append(
                ArtworkGalleryEntry(
                    url: resolvedURL,
                    title: resolvedURL.deletingPathExtension().lastPathComponent,
                    updatedAt: updatedAt,
                    isAutosave: isAutosave,
                    hasVoiceNote: hasVoice,
                    thumbnailPNGData: thumbData
                )
            )
        }
        return result
    }
}
