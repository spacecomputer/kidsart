import AppKit
import KidsArtCore
import StudioTimeline
import SwiftUI
import UniformTypeIdentifiers

/// Renders a PixelBuffer cleanly inside SwiftUI.
public struct PixelBufferImageView: View {
    public let buffer: PixelBuffer
    public let revision: UInt64

    public init(buffer: PixelBuffer, revision: UInt64 = 0) {
        self.buffer = buffer
        self.revision = revision
    }

    public var body: some View {
        let _ = revision
        if let cgImage = buffer.makeCGImage() {
            Image(nsImage: NSImage(cgImage: cgImage, size: NSSize(width: buffer.width, height: buffer.height)))
                .resizable()
                .interpolation(.none)
                .aspectRatio(Double(buffer.width) / Double(buffer.height), contentMode: .fit)
        } else {
            Color.white
        }
    }
}

@MainActor
public enum StudioExportPanels {
    public static func exportGIF(frames: [PixelBuffer], fps: Double, defaultName: String) -> String? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.gif]
        panel.nameFieldStringValue = "\(defaultName).gif"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try StudioMediaExporter.exportAnimatedGIF(frames: frames, fps: fps, to: url)
            return "Exported Animated GIF to \(url.lastPathComponent)!"
        } catch {
            return "GIF export failed: \(error.localizedDescription)"
        }
    }

    public static func exportMP4(frames: [PixelBuffer], fps: Int, defaultName: String) async -> String? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.nameFieldStringValue = "\(defaultName).mp4"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try await StudioMediaExporter.exportMP4(frames: frames, fps: fps, to: url)
            return "Exported H.264 Movie to \(url.lastPathComponent)!"
        } catch {
            return "MP4 export failed: \(error.localizedDescription)"
        }
    }
}
