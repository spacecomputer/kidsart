import Foundation
import Observation

/// Manages built-in and custom user-created 16x16 patterns for Paint Can, Shapes, and Text.
@Observable
@MainActor
public final class PatternLibrary {
    public private(set) var patterns: [Pattern16x16]

    public init() {
        self.patterns = Pattern16x16.builtInPatterns
    }

    public func saveCustomPattern(_ pattern: Pattern16x16) {
        if let idx = patterns.firstIndex(where: { $0.id == pattern.id }) {
            patterns[idx] = pattern
        } else {
            patterns.append(pattern)
        }
    }
}
