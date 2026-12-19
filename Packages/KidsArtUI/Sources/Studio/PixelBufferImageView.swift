import AppKit
import CanvasEngine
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

/// Shared dismissible, auto-fading status & export-progress pill for Studio workspaces.
public struct StudioStatusBannerView: View {
    @Binding public var message: String?
    public var isBusy: Bool

    public init(message: Binding<String?>, isBusy: Bool = false) {
        self._message = message
        self.isBusy = isBusy
    }

    public var body: some View {
        if isBusy || message != nil {
            HStack(spacing: 8) {
                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.orange)
                }

                Text(isBusy ? (message ?? "Exporting…") : (message ?? ""))
                    .font(.caption.bold())

                if !isBusy {
                    Button {
                        message = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss message")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.ultraThickMaterial, in: Capsule())
            .shadow(radius: 4)
            .padding(.top, 10)
            .task(id: "\(isBusy)-\(message ?? "")") {
                guard !isBusy, let current = message else { return }
                try? await Task.sleep(for: .seconds(4))
                if !Task.isCancelled && message == current {
                    withAnimation(.easeOut(duration: 0.2)) {
                        message = nil
                    }
                }
            }
        }
    }
}

/// Compact shared soundtrack selector for MP4 exports across all 4 Studio modules.
public struct StudioSoundtrackPicker: View {
    @Binding public var selection: StudioSoundtrackStyle

    public init(selection: Binding<StudioSoundtrackStyle>) {
        self._selection = selection
    }

    public var body: some View {
        Picker("Music", selection: $selection) {
            ForEach(StudioSoundtrackStyle.allCases) { style in
                Text(style.displayName).tag(style)
            }
        }
        .labelsHidden()
        .frame(width: 118)
        .help("Background soundtrack muxed into exported MP4 movies")
    }
}

@MainActor
public enum StudioExportPanels {
    public static func pickSaveURL(contentType: UTType, defaultFileName: String) -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [contentType]
        panel.nameFieldStringValue = defaultFileName
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }

    public static func exportGIFAsync(
        frames: [PixelBuffer],
        fps: Double,
        to url: URL
    ) async -> String {
        let frameCopies = frames.map { PixelBuffer(copying: $0) }
        return await Task.detached(priority: .userInitiated) {
            do {
                try StudioMediaExporter.exportAnimatedGIF(frames: frameCopies, fps: fps, to: url)
                return "Exported Animated GIF to \(url.lastPathComponent)!"
            } catch {
                return "GIF export failed: \(error.localizedDescription)"
            }
        }.value
    }

    public static func exportMP4Async(
        frames: [PixelBuffer],
        fps: Int,
        soundtrack: StudioSoundtrackStyle = .playfulMarimba,
        voiceClipsByFrame: [Int: Data] = [:],
        to url: URL
    ) async -> String {
        let frameCopies = frames.map { PixelBuffer(copying: $0) }
        return await Task.detached(priority: .userInitiated) {
            do {
                try await StudioMediaExporter.exportMP4(
                    frames: frameCopies,
                    fps: fps,
                    soundtrack: soundtrack,
                    voiceClipsByFrame: voiceClipsByFrame,
                    to: url
                )
                return "Exported H.264 Movie to \(url.lastPathComponent)!"
            } catch {
                return "MP4 export failed: \(error.localizedDescription)"
            }
        }.value
    }

    /// Saves a crisp snapshot of any Studio module stage directly into My Artwork Gallery (`.kidart`).
    public static func savePosterToGalleryAsync(
        buffer: PixelBuffer,
        title: String
    ) async -> String {
        let snapshot = PixelBuffer(copying: buffer)
        return await Task.detached(priority: .userInitiated) {
            do {
                let manifest = KidsArtManifest(width: snapshot.width, height: snapshot.height)
                let savedURL = try ArtworkGalleryStore.saveToGallery(
                    buffer: snapshot,
                    manifest: manifest,
                    title: title
                )
                return "Saved poster to Gallery (\(savedURL.deletingPathExtension().lastPathComponent))!"
            } catch {
                return "Gallery save failed: \(error.localizedDescription)"
            }
        }.value
    }
}
