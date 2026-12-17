import Foundation
import Metal

public enum CanvasMetalLibrary {
    /// Loads the compiled Metal library if present, or compiles `CanvasShaders.metal`
    /// directly via the macOS Metal runtime (no offline MetalToolchain component required).
    public static func makeLibrary(device: any MTLDevice) -> (any MTLLibrary)? {
        if let compiled = try? device.makeDefaultLibrary(bundle: Bundle.module) {
            return compiled
        }
        guard let shaderURL = Bundle.module.url(
            forResource: "CanvasShaders",
            withExtension: "metal",
            subdirectory: "Shaders"
        ) ?? Bundle.module.url(forResource: "CanvasShaders", withExtension: "metal"),
              let source = try? String(contentsOf: shaderURL, encoding: .utf8) else {
            return nil
        }
        return try? device.makeLibrary(source: source, options: nil)
    }
}
