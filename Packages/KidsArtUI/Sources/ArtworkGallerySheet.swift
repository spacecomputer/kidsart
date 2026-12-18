import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import SwiftUI

/// Kid-friendly visual Gallery & Autosave Recovery sheet for browsing, opening,
/// deleting, and one-click saving `.kidart` masterpieces without Finder dialogs.
public struct ArtworkGallerySheet: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    public let onOpenArtwork: (URL) -> Void
    public let onSendToSlideShow: (PixelBuffer, String, Data?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var entries: [ArtworkGalleryEntry] = []
    @State private var isLoading: Bool = true
    @State private var saveTitle: String = "My Masterpiece"
    @State private var statusMessage: String?
    @State private var entryPendingDelete: ArtworkGalleryEntry?

    public init(
        session: CanvasSession,
        audioEngine: KidsArtAudioEngine,
        onOpenArtwork: @escaping (URL) -> Void,
        onSendToSlideShow: @escaping (PixelBuffer, String, Data?) -> Void
    ) {
        self.session = session
        self.audioEngine = audioEngine
        self.onOpenArtwork = onOpenArtwork
        self.onSendToSlideShow = onSendToSlideShow
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header + One-Click Save to Gallery bar
            HStack(spacing: 10) {
                Label("My Artwork Gallery", systemImage: "photo.on.rectangle.angled")
                    .font(.title2.bold())
                    .foregroundStyle(.orange)

                Spacer()

                TextField("Title for current drawing…", text: $saveTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 190)

                Button {
                    saveCurrentToGallery()
                } label: {
                    Label("Save Current", systemImage: "square.and.arrow.down.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(16)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            if let statusMessage {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.orange)
                    Text(statusMessage)
                        .font(.caption.bold())
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Color.accentColor.opacity(0.1))
            }

            // Thumbnail Grid
            if isLoading {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Loading your drawings…")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if entries.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "paintbrush.pointed")
                        .font(.system(size: 52))
                        .foregroundStyle(.secondary)
                    Text("Your Gallery Is Ready!")
                        .font(.title3.bold())
                    Text("Click \"Save Current\" above to keep your drawing here—or turn on Small Kids Mode for automatic saves.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 14)], spacing: 14) {
                        ForEach(entries) { entry in
                            galleryCard(entry)
                        }
                    }
                    .padding(16)
                }
                .background(Color(nsColor: .underPageBackgroundColor))
            }
        }
        .frame(width: 780, height: 560)
        .confirmationDialog(
            "Move \"\(entryPendingDelete?.title ?? "Drawing")\" to Trash?",
            isPresented: Binding(
                get: { entryPendingDelete != nil },
                set: { if !$0 { entryPendingDelete = nil } }
            )
        ) {
            Button("Move to Trash", role: .destructive) {
                if let entry = entryPendingDelete {
                    deleteEntry(entry)
                }
                entryPendingDelete = nil
            }
            Button("Keep Drawing", role: .cancel) {
                entryPendingDelete = nil
            }
        } message: {
            Text("You can always restore it later from the macOS Trash.")
        }
        .task {
            await reloadEntries()
        }
    }

    private func galleryCard(_ entry: ArtworkGalleryEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                if let data = entry.thumbnailPNGData, let nsImage = NSImage(data: data) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 130)
                        .frame(maxWidth: .infinity)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                } else {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white)
                        .frame(height: 130)
                }

                HStack(spacing: 4) {
                    if entry.isAutosave {
                        Text("Autosave")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue, in: Capsule())
                    }
                    if entry.hasVoiceNote {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.pink, in: Capsule())
                    }
                }
                .padding(6)
            }

            Text(entry.title)
                .font(.subheadline.bold())
                .lineLimit(1)

            Text(entry.updatedAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                Button("Open") {
                    onOpenArtwork(entry.url)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    sendEntryToSlideShow(entry)
                } label: {
                    Image(systemName: "film.stack")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Add to SlideShow")

                Spacer()

                Button(role: .destructive) {
                    entryPendingDelete = entry
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Move to Trash")
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.15), lineWidth: 1))
    }

    private func reloadEntries() async {
        isLoading = true
        let loaded = await Task.detached(priority: .userInitiated) {
            ArtworkGalleryStore.loadEntries()
        }.value
        entries = loaded
        isLoading = false
    }

    private func saveCurrentToGallery() {
        let bufferCopy = PixelBuffer(copying: session.committedBuffer)
        let manifest = session.manifest
        let voiceWAV = session.voiceNoteWAV
        let title = saveTitle
        Task {
            let result: Result<URL, Error> = await Task.detached(priority: .userInitiated) {
                Result {
                    try ArtworkGalleryStore.saveToGallery(
                        buffer: bufferCopy,
                        manifest: manifest,
                        voiceNoteWAV: voiceWAV,
                        title: title
                    )
                }
            }.value
            switch result {
            case .success(let savedURL):
                audioEngine.playCue(.cameraShutter)
                statusMessage = "Saved \"\(savedURL.deletingPathExtension().lastPathComponent)\" to Gallery!"
                await reloadEntries()
            case .failure(let error):
                statusMessage = "Could not save: \(error.localizedDescription)"
            }
        }
    }

    private func sendEntryToSlideShow(_ entry: ArtworkGalleryEntry) {
        let url = entry.url
        let title = entry.title
        Task {
            let decoded: (PixelBuffer, Data?)? = await Task.detached(priority: .userInitiated) {
                guard let (buf, _, voice) = try? KidsArtBundleCodec.readBundleWithAudio(from: url) else {
                    return nil
                }
                return (buf, voice)
            }.value
            if let (buf, voice) = decoded {
                onSendToSlideShow(buf, title, voice)
                audioEngine.playCue(.cameraShutter)
                statusMessage = "Sent \"\(title)\" to SlideShow!"
            }
        }
    }

    private func deleteEntry(_ entry: ArtworkGalleryEntry) {
        try? ArtworkGalleryStore.deleteEntry(at: entry.url)
        entries.removeAll { $0.id == entry.id }
        audioEngine.playCue(.eraserScrub)
    }
}
