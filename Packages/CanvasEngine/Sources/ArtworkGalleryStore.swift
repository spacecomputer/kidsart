import CoreGraphics
import Foundation
import ImageIO
import KidsArtCore
import UniformTypeIdentifiers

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

/// Manages one-click saving, browsing, and safe Trash cleanup of `.kidart` masterpieces in
/// `~/Pictures/KidsArt Gallery/` and `~/Pictures/KidsArt Autosave/`.
public enum ArtworkGalleryStore {
    public static let maxThumbnailDimension: Int = 360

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

    /// Strictly sanitizes user-entered gallery titles to prevent hidden dotfiles or path traversal.
    public static func sanitizeTitle(_ raw: String) -> String {
        var cleaned = raw
            .replacingOccurrences(of: "\0", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        while cleaned.hasPrefix(".") {
            cleaned.removeFirst()
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        cleaned = cleaned
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "\\", with: "-")
            .replacingOccurrences(of: ":", with: "-")

        while cleaned.contains("..") {
            cleaned = cleaned.replacingOccurrences(of: "..", with: "-")
        }

        while cleaned.hasPrefix(".") || cleaned.hasPrefix("-") {
            cleaned.removeFirst()
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return cleaned.isEmpty ? "My Picture" : cleaned
    }

    /// Saves a `.kidart` bundle directly into the Gallery directory with a collision-proof unique filename.
    @discardableResult
    public static func saveToGallery(
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil,
        title: String = "My Picture",
        galleryDirectory: URL = defaultGalleryDirectory()
    ) throws -> URL {
        try FileManager.default.createDirectory(at: galleryDirectory, withIntermediateDirectories: true)
        let baseName = sanitizeTitle(title)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: Date())

        var candidate = galleryDirectory.appendingPathComponent(
            "\(baseName) \(stamp).\(KidsArtBundleCodec.fileExtension)",
            isDirectory: true
        )
        var suffix = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = galleryDirectory.appendingPathComponent(
                "\(baseName) \(stamp)-\(suffix).\(KidsArtBundleCodec.fileExtension)",
                isDirectory: true
            )
            suffix += 1
        }

        try KidsArtBundleCodec.writeBundle(
            to: candidate,
            buffer: buffer,
            manifest: manifest,
            voiceNoteWAV: voiceNoteWAV
        )
        return candidate.resolvingSymlinksInPath()
    }

    /// Scans both Gallery and Autosave directories for `.kidart` bundles, sorted newest-first,
    /// generating lightweight downscaled PNG thumbnails (`<= 360px`) for smooth scrolling.
    public static func loadEntries(
        galleryDirectory: URL = defaultGalleryDirectory(),
        autosaveDirectory: URL = defaultAutosaveDirectory()
    ) -> [ArtworkGalleryEntry] {
        var entries: [ArtworkGalleryEntry] = []
        entries.append(contentsOf: scan(directory: galleryDirectory, isAutosave: false))
        entries.append(contentsOf: scan(directory: autosaveDirectory, isAutosave: true))
        return entries.sorted { $0.updatedAt > $1.updatedAt }
    }

    /// Moves a saved gallery drawing safely to macOS Trash (falling back to removeItem when Trash is unavailable).
    public static func deleteEntry(at url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        } catch {
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
            }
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
            let thumbData = makeDownscaledThumbnailPNG(from: canvasURL, maxPixelSize: maxThumbnailDimension)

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

    private static func makeDownscaledThumbnailPNG(from imageURL: URL, maxPixelSize: Int) -> Data? {
        guard let source = CGImageSourceCreateWithURL(imageURL as CFURL, nil) else {
            return try? Data(contentsOf: imageURL)
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return try? Data(contentsOf: imageURL)
        }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(dest, thumb, nil)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return out as Data
    }
}
