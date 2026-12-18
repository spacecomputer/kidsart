import Foundation
import KidsArtCore
import StampKit

public enum CustomAssetPackError: Error, Sendable {
    case invalidPackFormat
    case emptyPack
}

/// Shareable offline classroom pack containing user-created 32x32 Rubber Stamps and 16x16 Patterns (`.kidstamp`).
public struct CustomAssetPack: Equatable, Sendable, Codable {
    public var version: Int
    public var title: String
    public var createdAt: Date
    public var stamps: [StampItem]
    public var patterns: [Pattern16x16]

    public init(
        version: Int = 1,
        title: String = "My KidsArt Pack",
        createdAt: Date = Date(),
        stamps: [StampItem] = [],
        patterns: [Pattern16x16] = []
    ) {
        self.version = version
        self.title = title
        self.createdAt = createdAt
        self.stamps = stamps
        self.patterns = patterns
    }

    public var isEmpty: Bool {
        stamps.isEmpty && patterns.isEmpty
    }
}

/// JSON file codec for `.kidstamp` shareable custom stamp & pattern packs.
public enum CustomAssetPackCodec {
    public static let fileExtension = "kidstamp"

    public static func encode(_ pack: CustomAssetPack) throws -> Data {
        guard !pack.isEmpty else {
            throw CustomAssetPackError.emptyPack
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(pack)
    }

    public static func decode(_ data: Data) throws -> CustomAssetPack {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard var decoded = try? decoder.decode(CustomAssetPack.self, from: data) else {
            throw CustomAssetPackError.invalidPackFormat
        }
        // Validate strict bitmap dimensions before importing into user libraries
        let expectedStampBytes = StampItem.gridSize * StampItem.gridSize * 4
        decoded.stamps = decoded.stamps.filter { $0.pixels.count == expectedStampBytes }
        decoded.patterns = decoded.patterns.filter { $0.rows.count == 16 }
        return decoded
    }

    public static func write(_ pack: CustomAssetPack, to url: URL) throws {
        let data = try encode(pack)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    public static func read(from url: URL) throws -> CustomAssetPack {
        let data = try Data(contentsOf: url)
        return try decode(data)
    }
}

extension CanvasSession {
    /// Collects all user-created custom stamps and custom 16x16 patterns into a shareable `.kidstamp` pack.
    public func buildCustomAssetPack(title: String = "My KidsArt Pack") -> CustomAssetPack {
        let customStamps = stampLibrary.stamps.filter(\.isCustom)
        let customPatterns = patternLibrary.patterns.filter { !patternLibrary.isBuiltIn(id: $0.id) }
        return CustomAssetPack(title: title, stamps: customStamps, patterns: customPatterns)
    }

    /// Imports validated custom stamps and 16x16 patterns from a `.kidstamp` pack without overwriting built-ins.
    @discardableResult
    public func importCustomAssetPack(_ pack: CustomAssetPack) -> (stampsImported: Int, patternsImported: Int) {
        let builtInStampIDs = Set(StampLibrary.generateBuiltInStamps().map(\.id))
        var stampCount = 0
        for rawStamp in pack.stamps {
            let safeID = builtInStampIDs.contains(rawStamp.id)
                ? "custom-imported-\(UUID().uuidString)"
                : rawStamp.id
            let imported = StampItem(
                id: safeID,
                name: rawStamp.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Imported Stamp" : rawStamp.name,
                category: .myStamps,
                pixels: rawStamp.pixels,
                isCustom: true
            )
            stampLibrary.saveCustomStamp(imported)
            stampCount += 1
        }

        var patternCount = 0
        for rawPattern in pack.patterns {
            let safeID = patternLibrary.isBuiltIn(id: rawPattern.id)
                ? "custom-pat-\(UUID().uuidString)"
                : rawPattern.id
            let imported = Pattern16x16(
                id: safeID,
                name: rawPattern.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Imported Pattern" : rawPattern.name,
                rows: rawPattern.rows
            )
            patternLibrary.saveCustomPattern(imported)
            patternCount += 1
        }

        if stampCount > 0 || patternCount > 0 {
            lastStatusBanner = "Imported \(stampCount) stamp\(stampCount == 1 ? "" : "s") and \(patternCount) pattern\(patternCount == 1 ? "" : "s")!"
            onAudioCue?(.ideaChime, 1.0)
        }
        return (stampCount, patternCount)
    }
}
