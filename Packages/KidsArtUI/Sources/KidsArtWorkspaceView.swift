import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import StampKit
import SwiftUI
import UniformTypeIdentifiers

public extension Notification.Name {
    static let kidsArtOpenDocument = Notification.Name("org.kidsart.openDocument")
    static let kidsArtSaveDocument = Notification.Name("org.kidsart.saveDocument")
    static let kidsArtExportPNG = Notification.Name("org.kidsart.exportPNG")
    static let kidsArtPrintCanvas = Notification.Name("org.kidsart.printCanvas")
    static let kidsArtOpenStampEditor = Notification.Name("org.kidsart.openStampEditor")
}

public struct KidsArtWorkspaceView: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    @State private var showClearConfirm = false
    @State private var currentFileURL: URL?
    @State private var showStampEditor = false
    @State private var stampBeingEdited: StampItem?

    public init(session: CanvasSession, audioEngine: KidsArtAudioEngine) {
        self.session = session
        self.audioEngine = audioEngine
    }

    public var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            HStack(spacing: 0) {
                LeftToolDock(session: session, audioEngine: audioEngine)
                Divider()
                canvasStage
            }
            Divider()
            BottomOptionsTray(session: session) { stampToEdit in
                stampBeingEdited = stampToEdit
                showStampEditor = true
            }
        }
        .frame(minWidth: 960, minHeight: 680)
        .sheet(isPresented: $showStampEditor) {
            StampEditorSheet(session: session, initialStamp: stampBeingEdited)
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenStampEditor)) { _ in
            stampBeingEdited = session.activeStamp
            showStampEditor = true
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "cnrCNR")) { press in
            switch press.characters.lowercased() {
            case "c":
                session.cyclePalette(forward: true)
                return .handled
            case "n":
                session.nextColor()
                return .handled
            case "r":
                session.randomColor()
                return .handled
            default:
                return .ignored
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenDocument)) { _ in
            openBundle()
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtSaveDocument)) { _ in
            saveBundle()
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtExportPNG)) { _ in
            exportPNG()
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtPrintCanvas)) { _ in
            printCanvas()
        }
        .confirmationDialog(
            "Start a Fresh White Canvas?",
            isPresented: $showClearConfirm
        ) {
            Button("Clear Canvas", role: .destructive) {
                session.clearCanvas()
            }
            Button("Keep Drawing", role: .cancel) {}
        } message: {
            Text("Don't worry—Undo Guy can still bring your drawing back!")
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette.fill")
                    .foregroundStyle(.orange)
                Text(currentFileURL?.deletingPathExtension().lastPathComponent ?? "Untitled Drawing")
                    .font(.headline)
            }

            Spacer()

            Button {
                session.triggerIdeaMachine()
                if let prompt = session.currentIdeaPrompt {
                    audioEngine.speak(prompt)
                }
            } label: {
                Label("Idea!", systemImage: "lightbulb.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("Get a silly drawing prompt")

            Toggle(isOn: Binding(
                get: { session.useCrispNearestSampling },
                set: { session.useCrispNearestSampling = $0 }
            )) {
                Label("Retro Pixels", systemImage: "square.grid.3x3.fill")
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .help("Toggle classic crisp pixel scaling")

            Button {
                audioEngine.isMuted.toggle()
            } label: {
                Image(systemName: audioEngine.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help(audioEngine.isMuted ? "Unmute sound effects" : "Mute sound effects")

            Divider().frame(height: 18)

            Button {
                openBundle()
            } label: {
                Label("Open", systemImage: "folder")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                saveBundle()
            } label: {
                Label("Save", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                exportPNG()
            } label: {
                Label("PNG", systemImage: "photo")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                printCanvas()
            } label: {
                Image(systemName: "printer")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("Print drawing")

            Button(role: .destructive) {
                showClearConfirm = true
            } label: {
                Label("Clear", systemImage: "trash")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var canvasStage: some View {
        ZStack(alignment: .top) {
            Color(nsColor: .underPageBackgroundColor)

            GeometryReader { geo in
                let aspect = Double(session.committedBuffer.width) / Double(session.committedBuffer.height)
                let availW = max(100, geo.size.width - 28)
                let availH = max(100, geo.size.height - 28)
                let fitW = min(availW, availH * aspect)
                let fitH = fitW / aspect

                ZStack {
                    MetalCanvasView(
                        session: session,
                        canvasRevision: session.canvasRevision,
                        previewRevision: session.previewRevision,
                        useCrispNearestSampling: session.useCrispNearestSampling,
                        activeTool: session.activeTool,
                        eyedropperActive: session.eyedropperActive
                    )

                    if let bigEraser = session.activeBigEraserAnimation {
                        BigEraserOverlayView(type: bigEraser) {
                            session.finishBigEraser()
                        }
                    }
                }
                .frame(width: fitW, height: fitH)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(Color.black.opacity(0.25), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }

            if let banner = session.lastStatusBanner {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.yellow)
                    Text(banner)
                        .font(.subheadline.weight(.semibold))
                    Button {
                        session.lastStatusBanner = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThickMaterial, in: Capsule())
                .shadow(radius: 4)
                .padding(.top, 14)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    // MARK: - File & Print Operations

    private func saveBundle() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: KidsArtBundleCodec.fileExtension) ?? .package]
        panel.nameFieldStringValue = currentFileURL?.lastPathComponent ?? "MyPicture.kidart"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try KidsArtBundleCodec.writeBundle(
                to: url,
                buffer: session.committedBuffer,
                manifest: session.manifest
            )
            currentFileURL = url
            session.lastStatusBanner = "Saved \(url.lastPathComponent)!"
        } catch {
            session.lastStatusBanner = "Save failed: \(error.localizedDescription)"
        }
    }

    private func openBundle() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: KidsArtBundleCodec.fileExtension) ?? .package,
            .png
        ]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            if url.pathExtension.lowercased() == "png" {
                let data = try Data(contentsOf: url)
                if let buf = PixelBuffer.fromPNGData(data) {
                    session.load(buffer: buf, manifest: KidsArtManifest(width: buf.width, height: buf.height))
                    currentFileURL = nil
                }
            } else {
                let (buf, manifest) = try KidsArtBundleCodec.readBundle(from: url)
                session.load(buffer: buf, manifest: manifest)
                currentFileURL = url
            }
        } catch {
            session.lastStatusBanner = "Could not open file: \(error.localizedDescription)"
        }
    }

    private func exportPNG() {
        guard let pngData = session.committedBuffer.pngData() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "MyPicture.png"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try pngData.write(to: url, options: .atomic)
            session.lastStatusBanner = "Exported PNG to \(url.lastPathComponent)!"
        } catch {
            session.lastStatusBanner = "Export failed: \(error.localizedDescription)"
        }
    }

    private func printCanvas() {
        guard let cgImage = session.committedBuffer.makeCGImage() else { return }
        let nsImage = NSImage(
            cgImage: cgImage,
            size: NSSize(width: session.committedBuffer.width, height: session.committedBuffer.height)
        )
        let imageView = NSImageView(frame: NSRect(origin: .zero, size: nsImage.size))
        imageView.image = nsImage
        imageView.imageScaling = .scaleProportionallyUpOrDown

        let printInfo = NSPrintInfo.shared
        printInfo.orientation = .landscape
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = true

        let op = NSPrintOperation(view: imageView, printInfo: printInfo)
        op.showsPrintPanel = true
        op.run()
    }
}
