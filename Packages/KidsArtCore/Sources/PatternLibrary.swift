import Foundation
import Observation

/// Manages built-in and persistent custom user-created 16x16 patterns for Paint Can, Shapes, and Text.
@Observable
@MainActor
public final class PatternLibrary {
    public private(set) var patterns: [Pattern16x16]
    public let storageURL: URL?

    public init(storageURL: URL? = PatternLibrary.defaultStorageURL()) {
        self.storageURL = storageURL
        var combined = Pattern16x16.builtInPatterns
        if let url = storageURL,
           let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode([Pattern16x16].self, from: data) {
            for pat in saved where pat.rows.count == 16 && !combined.contains(where: { $0.id == pat.id }) {
                combined.append(pat)
            }
        }
        self.patterns = combined
    }

    public func isBuiltIn(id: String) -> Bool {
        Pattern16x16.builtInPatterns.contains(where: { $0.id == id })
    }

    public func saveCustomPattern(_ pattern: Pattern16x16) {
        if let idx = patterns.firstIndex(where: { $0.id == pattern.id }) {
            patterns[idx] = pattern
        } else {
            patterns.append(pattern)
        }
        persistCustomPatterns()
    }

    /// Removes a user-created custom pattern by ID (never deletes built-in patterns).
    @discardableResult
    public func deleteCustomPattern(id: String) -> Bool {
        guard !isBuiltIn(id: id), let idx = patterns.firstIndex(where: { $0.id == id }) else { return false }
        patterns.remove(at: idx)
        persistCustomPatterns()
        return true
    }

    private func persistCustomPatterns() {
        guard let url = storageURL else { return }
        let builtInIDs = Set(Pattern16x16.builtInPatterns.map(\.id))
        let custom = patterns.filter { !builtInIDs.contains($0.id) }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(custom)
            try data.write(to: url, options: .atomic)
        } catch {
            // Silently ignore disk persistence failures in restricted environments.
        }
    }

    public static func defaultStorageURL() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("KidsArt", isDirectory: true)
            .appendingPathComponent("custom_patterns.json")
    }
}
