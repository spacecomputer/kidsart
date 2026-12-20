import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import StampKit
import StudioTimeline
import SwiftUI
import UniformTypeIdentifiers

public extension Notification.Name {
    static let kidsArtNewDocument = Notification.Name("org.kidsart.newDocument")
    static let kidsArtOpenDocument = Notification.Name("org.kidsart.openDocument")
    static let kidsArtOpenGallery = Notification.Name("org.kidsart.openGallery")
    static let kidsArtOpenURL = Notification.Name("org.kidsart.openURL")
    static let kidsArtSaveDocument = Notification.Name("org.kidsart.saveDocument")
    static let kidsArtSaveSlideShow = Notification.Name("org.kidsart.saveSlideShow")
    static let kidsArtExportPNG = Notification.Name("org.kidsart.exportPNG")
    static let kidsArtExportPDF = Notification.Name("org.kidsart.exportPDF")
    static let kidsArtExportColoringBookPDF = Notification.Name("org.kidsart.exportColoringBookPDF")
    static let kidsArtExportStampPack = Notification.Name("org.kidsart.exportStampPack")
    static let kidsArtImportStampPack = Notification.Name("org.kidsart.importStampPack")
    static let kidsArtImportPhotoBackdrop = Notification.Name("org.kidsart.importPhotoBackdrop")
    static let kidsArtConvertToColoringPage = Notification.Name("org.kidsart.convertToColoringPage")
    static let kidsArtCanvasTransform = Notification.Name("org.kidsart.canvasTransform")
    static let kidsArtPrintCanvas = Notification.Name("org.kidsart.printCanvas")
    static let kidsArtCut = Notification.Name("org.kidsart.cut")
    static let kidsArtCopy = Notification.Name("org.kidsart.copy")
    static let kidsArtPaste = Notification.Name("org.kidsart.paste")
    static let kidsArtOpenStampEditor = Notification.Name("org.kidsart.openStampEditor")
    static let kidsArtOpenPatternEditor = Notification.Name("org.kidsart.openPatternEditor")
    static let kidsArtOpenVoiceNote = Notification.Name("org.kidsart.openVoiceNote")
    static let kidsArtToggleSmallKidsMode = Notification.Name("org.kidsart.toggleSmallKidsMode")
    static let kidsArtSwitchWorkspaceMode = Notification.Name("org.kidsart.switchWorkspaceMode")
}

public struct KidsArtWorkspaceView: View {
    public let session: CanvasSession
    public let audioEngine: KidsArtAudioEngine
    @State private var workspaceMode: WorkspaceMode = .paint
    @State private var moopies = MoopiesSession()
    @State private var stampimator = StampimatorSession()
    @State private var puppets = DigitalPuppetsSession()
    @State private var slideShow = SlideShowSession()
    @State private var micMonitor = MicrophoneLevelMonitor()
    @State private var smallKidsMode = SmallKidsModeController()
    @State private var showClearConfirm = false
    @State private var currentFileURL: URL?
    @State private var showStampEditor = false
    @State private var stampBeingEdited: StampItem?
    @State private var showPatternEditor = false
    @State private var patternBeingEdited: Pattern16x16?
    @State private var showVoiceNoteSheet = false
    @State private var showArtworkGallery = false
    @State private var isDropTargeted = false
    @State private var isExportingColoringBook = false
    @State private var isProcessingPhoto = false
    @FocusState private var isTypewriterFocused: Bool
    @State private var typewriterDragStartAnchor: (x: Double, y: Double)?

    public init(session: CanvasSession, audioEngine: KidsArtAudioEngine) {
        self.session = session
        self.audioEngine = audioEngine
    }

    public var body: some View {
        workspaceWithExportAndClipboardBindings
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

    private var workspaceWithDocumentBindings: some View {
        workspaceWithLifecycleBindings
            .onKeyPress(characters: CharacterSet(charactersIn: "cnrCNR")) { press in
                handleColorShortcut(press)
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtNewDocument)) { note in
                let preset = (note.object as? String).flatMap(CanvasAspectPreset.init(rawValue:)) ?? .classic4x3
                session.resetNewDocument(preset: preset)
                currentFileURL = nil
                workspaceMode = .paint
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenDocument)) { _ in
                openBundle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenGallery)) { _ in
                guard !smallKidsMode.isActive else { return }
                showArtworkGallery = true
            }
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDroppedFileProviders(providers)
            }
            .overlay {
                if isDropTargeted {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 4, dash: [10, 6]))
                        .padding(6)
                        .allowsHitTesting(false)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenURL)) { note in
                _ = PendingOpenURLStore.shared.drain()
                if let url = note.object as? URL {
                    openDocumentURL(url)
                }
            }
            .onOpenURL { url in
                _ = PendingOpenURLStore.shared.drain()
                openDocumentURL(url)
            }
            .onAppear {
                if let coldLaunchURL = PendingOpenURLStore.shared.drain() {
                    openDocumentURL(coldLaunchURL)
                }
            }
    }

    private var workspaceWithExportAndClipboardBindings: some View {
        workspaceWithDocumentBindings
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtSaveDocument)) { _ in
                handleSaveCommand()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtExportPNG)) { _ in
                exportPNG()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtExportPDF)) { _ in
                exportPDF()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtExportColoringBookPDF)) { _ in
                guard !smallKidsMode.isActive else { return }
                exportColoringBookPackPDF()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtExportStampPack)) { _ in
                guard !smallKidsMode.isActive else { return }
                exportCustomAssetPack()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtImportStampPack)) { _ in
                guard !smallKidsMode.isActive else { return }
                importCustomAssetPack()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtImportPhotoBackdrop)) { note in
                guard !smallKidsMode.isActive else { return }
                let asColoringPage = (note.object as? Bool) ?? false
                importPhotoBackdrop(asColoringPage: asColoringPage)
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtConvertToColoringPage)) { _ in
                guard !smallKidsMode.isActive else { return }
                convertCanvasToColoringPageAsync()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtCanvasTransform)) { note in
                guard !smallKidsMode.isActive, let kind = note.object as? String else { return }
                workspaceMode = .paint
                switch kind {
                case "flipH": session.flipHorizontal()
                case "flipV": session.flipVertical()
                case "rotCW": session.rotate90Clockwise()
                case "rotCCW": session.rotate90CounterClockwise()
                case "invert": session.invertColors()
                default: break
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtPrintCanvas)) { _ in
                printCanvas()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtCut)) { _ in
                handleCutToPasteboard()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtCopy)) { _ in
                handleCopyToPasteboard()
            }
            .onReceive(NotificationCenter.default.publisher(for: .kidsArtPaste)) { _ in
                handlePasteFromPasteboard()
            }
    }

    private var workspaceWithLifecycleBindings: some View {
        VStack(spacing: 0) {
            if session.workspaceSkin.isRetro {
                RetroHeaderStrip(
                    session: session,
                    audioEngine: audioEngine,
                    workspaceMode: $workspaceMode,
                    isSmallKidsMode: smallKidsMode.isActive,
                    onExitSmallKidsMode: { toggleSmallKidsMode() },
                    onToggleSmallKidsMode: { toggleSmallKidsMode() },
                    onOpenGallery: { showArtworkGallery = true },
                    onOpenBundle: { openBundle() },
                    onSaveBundle: { saveBundle() },
                    onExportPNG: { exportPNG() },
                    onPrint: { printCanvas() },
                    onClear: { showClearConfirm = true },
                    onOpenStampEditor: {
                        stampBeingEdited = session.activeStamp
                        showStampEditor = true
                    },
                    onOpenPatternEditor: {
                        patternBeingEdited = session.activePattern
                        showPatternEditor = true
                    },
                    onOpenVoiceNote: { showVoiceNoteSheet = true }
                )
            } else {
                headerBar
                Divider()
            }
            activeWorkspaceContent
        }
        .frame(minWidth: 1020, minHeight: 700)
        .onChange(of: session.retroLoFiAudio) { _, enabled in
            audioEngine.isRetroLoFiAudioEnabled = enabled
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtSwitchWorkspaceMode)) { note in
            if let raw = note.object as? String, let mode = WorkspaceMode(rawValue: raw) {
                workspaceMode = mode
                audioEngine.playCue(.toolSelect)
            }
        }
        .sheet(isPresented: $showStampEditor) {
            StampEditorSheet(session: session, initialStamp: stampBeingEdited)
        }
        .sheet(isPresented: $showPatternEditor) {
            PatternEditorSheet(session: session, initialPattern: patternBeingEdited)
        }
        .sheet(isPresented: $showVoiceNoteSheet) {
            VoiceNoteSheet(session: session, audioEngine: audioEngine)
        }
        .sheet(isPresented: $showArtworkGallery) {
            ArtworkGallerySheet(
                session: session,
                audioEngine: audioEngine,
                onOpenArtwork: { url in
                    openDocumentURL(url)
                },
                onSendToSlideShow: { buffer, title, voiceWAV in
                    slideShow.addPaintingSlide(from: buffer, title: title, recordedAudioWAV: voiceWAV)
                }
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenStampEditor)) { _ in
            stampBeingEdited = session.activeStamp
            showStampEditor = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenPatternEditor)) { _ in
            patternBeingEdited = session.activePattern
            showPatternEditor = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtOpenVoiceNote)) { _ in
            showVoiceNoteSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .kidsArtToggleSmallKidsMode)) { _ in
            toggleSmallKidsMode()
        }
        .onChange(of: isSoundArtActive) { _, active in
            if active {
                micMonitor.startMonitoring()
            } else {
                micMonitor.stopMonitoring()
            }
        }
        .onChange(of: micMonitor.latestReading) { _, reading in
            session.soundArtLevel = reading.rmsLevel
            session.soundArtPitch = reading.normalizedPitch
        }
        .onChange(of: micMonitor.permissionState) { _, state in
            handleMicPermissionState(state)
        }
        .onChange(of: session.isTypewriterBoxVisible) { _, visible in
            if visible {
                Task { @MainActor in
                    isTypewriterFocused = true
                }
            }
        }
        .onChange(of: session.canvasRevision) { _, _ in
            if smallKidsMode.isActive {
                smallKidsMode.scheduleAutosave(session: session)
            }
        }
        .onDisappear {
            micMonitor.stopMonitoring()
            smallKidsMode.exit(window: NSApplication.shared.keyWindow)
        }
    }

    private func handleSaveCommand() {
        if workspaceMode == .slideShow {
            NotificationCenter.default.post(name: .kidsArtSaveSlideShow, object: nil)
        } else {
            saveBundle()
        }
    }

    private func handleMicPermissionState(_ state: MicrophonePermissionState) {
        switch state {
        case .denied:
            session.lastStatusBanner = "Microphone access denied — enable it in System Settings to use Sound Art."
        case .missingUsageDescription:
            session.lastStatusBanner = "Run via KidsArt.app (Scripts/build_app.sh) to enable live Microphone Sound Art."
        case .unavailable:
            session.lastStatusBanner = "No microphone input detected for Sound Art."
        default:
            break
        }
    }

    @ViewBuilder
    private var activeWorkspaceContent: some View {
        switch workspaceMode {
        case .paint:
            if session.workspaceSkin.isRetro {
                HStack(spacing: 0) {
                    RetroLeftToolRail(session: session, audioEngine: audioEngine)
                    canvasStage
                }
                RetroBottomOptionsStrip(
                    session: session,
                    audioEngine: audioEngine,
                    onOpenStampEditor: { stampToEdit in
                        stampBeingEdited = stampToEdit
                        showStampEditor = true
                    },
                    onOpenPatternEditor: { patternToEdit in
                        patternBeingEdited = patternToEdit
                        showPatternEditor = true
                    },
                    onSpeakText: { text, voice in
                        audioEngine.speak(text, voice: voice)
                    }
                )
            } else {
                HStack(spacing: 0) {
                    LeftToolDock(session: session, audioEngine: audioEngine)
                    Divider()
                    canvasStage
                }
                Divider()
                BottomOptionsTray(
                    session: session,
                    onOpenStampEditor: { stampToEdit in
                        stampBeingEdited = stampToEdit
                        showStampEditor = true
                    },
                    onOpenPatternEditor: { patternToEdit in
                        patternBeingEdited = patternToEdit
                        showPatternEditor = true
                    },
                    onSpeakText: { text, voice in
                        audioEngine.speak(text, voice: voice)
                    }
                )
            }

        case .moopies:
            MoopiesWorkspaceView(
                moopies: moopies,
                audioEngine: audioEngine
            ) { frames, title in
                slideShow.addAnimatedSlide(frames: frames, title: title, sourceKind: .moopie)
            }

        case .stampimator:
            StampimatorWorkspaceView(
                stampimator: stampimator,
                paintSession: session,
                audioEngine: audioEngine
            ) { frames, title in
                slideShow.addAnimatedSlide(frames: frames, title: title, sourceKind: .stampimator)
            }

        case .digitalPuppets:
            DigitalPuppetsWorkspaceView(
                puppets: puppets,
                paintSession: session,
                audioEngine: audioEngine
            ) { frames, title in
                slideShow.addAnimatedSlide(frames: frames, title: title, sourceKind: .digitalPuppet)
            }

        case .slideShow:
            SlideShowWorkspaceView(
                slideShow: slideShow,
                paintSession: session,
                moopies: moopies,
                stampimator: stampimator,
                puppets: puppets,
                audioEngine: audioEngine
            )
        }
    }

    private func handleColorShortcut(_ press: KeyPress) -> KeyPress.Result {
        guard workspaceMode == .paint, !session.isTypewriterBoxVisible else { return .ignored }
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

    private var headerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette.fill")
                    .foregroundStyle(.orange)
                Text(currentFileURL?.deletingPathExtension().lastPathComponent ?? "KidsArt Studio")
                    .font(.headline)
                    .lineLimit(1)
            }

            if !smallKidsMode.isActive {
                HStack(spacing: 3) {
                    ForEach(WorkspaceMode.allCases) { mode in
                        Button {
                            workspaceMode = mode
                            audioEngine.playCue(.toolSelect)
                        } label: {
                            Label(mode.displayName, systemImage: mode.systemSymbolName)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(workspaceMode == mode ? Color.accentColor : Color.secondary.opacity(0.12))
                                )
                                .foregroundStyle(workspaceMode == mode ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer()

            if let voiceWAV = session.voiceNoteWAV {
                Button {
                    audioEngine.playWAVData(voiceWAV)
                } label: {
                    Label("Voice", systemImage: "waveform")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(.pink)
                .help("Play attached drawing voice note")
            }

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

            Button {
                session.toggleWorkspaceSkin()
            } label: {
                Label("Retro 91", systemImage: "desktopcomputer")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("Switch to Retro 1991 Classic Mac Skin (⇧⌘R)")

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

            if smallKidsMode.isActive {
                SmallKidsExitGatePill {
                    toggleSmallKidsMode()
                }
            } else {
                Button {
                    toggleSmallKidsMode()
                } label: {
                    Image(systemName: "lock.open.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Enter Small Kids Mode (⌥⌘K)")

                Divider().frame(height: 18)

                Button {
                    showArtworkGallery = true
                } label: {
                    Label("Gallery", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Browse saved & autosaved drawings (⇧⌘G)")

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
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var canvasStage: some View {
        let isRetro = session.workspaceSkin.isRetro
        return ZStack(alignment: .top) {
            if isRetro {
                RetroDesktopBackdropView(style: session.retroBackdrop)
            } else {
                Color(nsColor: .underPageBackgroundColor)
            }

            GeometryReader { geo in
                let aspect = Double(session.committedBuffer.width) / Double(session.committedBuffer.height)
                let pad: CGFloat = isRetro ? 8 : 28
                let availW = max(100, geo.size.width - pad)
                let availH = max(100, geo.size.height - pad)
                let fitW = min(availW, availH * aspect)
                let fitH = fitW / aspect

                ZStack {
                    MetalCanvasView(
                        session: session,
                        canvasRevision: session.canvasRevision,
                        previewRevision: session.previewRevision,
                        useCrispNearestSampling: session.useCrispNearestSampling || (isRetro && session.retroCrispPixels),
                        activeTool: session.activeTool,
                        eyedropperActive: session.eyedropperActive,
                        textToolMode: session.textToolMode,
                        hasFloatingSelection: session.floatingSelection != nil,
                        helpModeActive: session.helpModeActive,
                        isRetroSkin: isRetro
                    )

                    if let bigEraser = session.activeBigEraserAnimation {
                        BigEraserOverlayView(type: bigEraser) {
                            session.finishBigEraser()
                        }
                    }

                    if session.isTypewriterBoxVisible {
                        typewriterFloatingOverlay(canvasFitWidth: fitW, canvasFitHeight: fitH)
                    }
                }
                .frame(width: fitW, height: fitH)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: isRetro ? 0 : 4))
                .overlay(
                    RoundedRectangle(cornerRadius: isRetro ? 0 : 4)
                        .strokeBorder(isRetro ? Color.black : Color.black.opacity(0.25), lineWidth: 2)
                )
                .shadow(color: isRetro ? .clear : .black.opacity(0.18), radius: isRetro ? 0 : 8, y: isRetro ? 0 : 3)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }

            if let banner = session.lastStatusBanner {
                if isRetro {
                    HStack(spacing: 8) {
                        Text(banner)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                        Button {
                            session.lastStatusBanner = nil
                        } label: {
                            Text("✕")
                                .font(.system(size: 11, weight: .black, design: .monospaced))
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white)
                    .overlay(Rectangle().stroke(.black, lineWidth: 2))
                    .padding(.top, 8)
                } else {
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
    }

    // MARK: - Milestone 2 Helpers (Sound Art, Small Kids Mode, Floating Typewriter)

    private var isSoundArtActive: Bool {
        session.activeTool == .wackyPencil && session.pencilStyle == .soundArt
    }

    private func toggleSmallKidsMode() {
        let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first
        smallKidsMode.toggle(window: window)
        audioEngine.playCue(.kioskLock)
        if smallKidsMode.isActive {
            session.lastStatusBanner = "Small Kids Mode ON — Hold lock button 2.5s or press ⌥⌘K to exit."
            smallKidsMode.scheduleAutosave(session: session, delaySeconds: 0.25)
        } else {
            session.lastStatusBanner = nil
        }
    }

    private func typewriterFloatingOverlay(canvasFitWidth: CGFloat, canvasFitHeight: CGFloat) -> some View {
        let normX = session.typewriterAnchorX / Double(max(1, session.committedBuffer.width))
        let normY = session.typewriterAnchorY / Double(max(1, session.committedBuffer.height))
        let posX = min(max(135, CGFloat(normX) * canvasFitWidth), max(135, canvasFitWidth - 135))
        let posY = min(max(65, CGFloat(normY) * canvasFitHeight), max(65, canvasFitHeight - 65))

        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal")
                    .font(.caption2)
                Text("Drag to Move")
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if typewriterDragStartAnchor == nil {
                            typewriterDragStartAnchor = (session.typewriterAnchorX, session.typewriterAnchorY)
                        }
                        if let start = typewriterDragStartAnchor {
                            let scaleX = Double(session.committedBuffer.width) / Double(max(1, canvasFitWidth))
                            let scaleY = Double(session.committedBuffer.height) / Double(max(1, canvasFitHeight))
                            session.typewriterAnchorX = min(
                                Double(session.committedBuffer.width - 40),
                                max(40, start.x + Double(value.translation.width) * scaleX)
                            )
                            session.typewriterAnchorY = min(
                                Double(session.committedBuffer.height - 40),
                                max(40, start.y + Double(value.translation.height) * scaleY)
                            )
                        }
                    }
                    .onEnded { _ in
                        typewriterDragStartAnchor = nil
                    }
            )

            TextField(
                "Type words here…",
                text: Binding(
                    get: { session.typewriterDraftText },
                    set: { session.typewriterDraftText = $0 }
                )
            )
            .textFieldStyle(.roundedBorder)
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .frame(width: 240)
            .focused($isTypewriterFocused)
            .onSubmit {
                session.commitTypewriterText()
            }

            HStack(spacing: 8) {
                Button {
                    audioEngine.speak(session.typewriterDraftText, voice: session.activeVoicePreset)
                } label: {
                    Label("Speak!", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(session.typewriterDraftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Stamp Text") {
                    session.commitTypewriterText()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Cancel") {
                    session.isTypewriterBoxVisible = false
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(session.activeColor.swiftUIColor, lineWidth: 2)
        )
        .shadow(radius: 8)
        .position(x: posX, y: posY)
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
                manifest: session.manifest,
                voiceNoteWAV: session.voiceNoteWAV
            )
            currentFileURL = url
            session.lastStatusBanner = "Saved \(url.lastPathComponent)!"
        } catch {
            session.lastStatusBanner = "Save failed: \(error.localizedDescription)"
        }
    }

    private func openBundle() {
        guard !smallKidsMode.isActive else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: KidsArtBundleCodec.fileExtension) ?? .package,
            UTType(filenameExtension: SlideShowBundleCodec.fileExtension) ?? .package,
            UTType(filenameExtension: CustomAssetPackCodec.fileExtension) ?? .json,
            .png
        ]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        openDocumentURL(url)
    }

    private func openDocumentURL(_ url: URL) {
        guard !smallKidsMode.isActive else { return }
        let ext = url.pathExtension.lowercased()
        if ext == CustomAssetPackCodec.fileExtension {
            importCustomAssetPackURL(url)
            return
        }
        if ext == SlideShowBundleCodec.fileExtension {
            Task {
                let result: Result<[SlideShowItem], Error> = await Task.detached(priority: .userInitiated) {
                    Result { try SlideShowBundleCodec.readBundle(from: url) }
                }.value
                switch result {
                case .success(let loaded):
                    slideShow.slides = loaded
                    slideShow.selectedSlideID = loaded.first?.id
                    workspaceMode = .slideShow
                    audioEngine.playCue(.backgroundChime)
                case .failure(let error):
                    session.lastStatusBanner = "Could not open storyboard: \(error.localizedDescription)"
                }
            }
            return
        }

        Task {
            if ext == "png" {
                let result: Result<PixelBuffer?, Error> = await Task.detached(priority: .userInitiated) {
                    Result {
                        let data = try Data(contentsOf: url)
                        return PixelBuffer.fromPNGData(data)
                    }
                }.value
                switch result {
                case .success(let buf?):
                    session.load(buffer: buf, manifest: KidsArtManifest(width: buf.width, height: buf.height))
                    currentFileURL = nil
                    workspaceMode = .paint
                case .success(nil):
                    session.lastStatusBanner = "Could not decode PNG image."
                case .failure(let error):
                    session.lastStatusBanner = "Could not open file: \(error.localizedDescription)"
                }
            } else {
                let result: Result<(PixelBuffer, KidsArtManifest, Data?), Error> = await Task.detached(priority: .userInitiated) {
                    Result { try KidsArtBundleCodec.readBundleWithAudio(from: url) }
                }.value
                switch result {
                case .success(let (buf, manifest, voiceWAV)):
                    session.load(buffer: buf, manifest: manifest, voiceNoteWAV: voiceWAV)
                    currentFileURL = url
                    workspaceMode = .paint
                case .failure(let error):
                    session.lastStatusBanner = "Could not open file: \(error.localizedDescription)"
                }
            }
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

    private func exportPDF() {
        guard let pdfData = session.committedBuffer.pdfData() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "MyPicture.pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try pdfData.write(to: url, options: .atomic)
            session.lastStatusBanner = "Exported Printable PDF to \(url.lastPathComponent)!"
        } catch {
            session.lastStatusBanner = "PDF export failed: \(error.localizedDescription)"
        }
    }

    private func exportColoringBookPackPDF() {
        guard !isExportingColoringBook else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "KidsArt-Coloring-Book.pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        isExportingColoringBook = true
        session.lastStatusBanner = "Creating Coloring Book Pack PDF…"
        Task {
            defer { isExportingColoringBook = false }
            let result: Result<Int, Error> = await Task.detached(priority: .userInitiated) {
                Result {
                    let scenes = BackgroundSceneID.scenes(in: .coloringPages)
                    try KidsArtBundleCodec.exportColoringBookPackPDF(scenes: scenes, to: url)
                    return scenes.count
                }
            }.value
            switch result {
            case .success(let count):
                session.lastStatusBanner = "Saved \(count)-page Coloring Book Pack to \(url.lastPathComponent)!"
                audioEngine.playCue(.ideaChime)
            case .failure(let error):
                session.lastStatusBanner = "Coloring Book PDF failed: \(error.localizedDescription)"
            }
        }
    }

    private func exportCustomAssetPack() {
        let pack = session.buildCustomAssetPack()
        guard !pack.isEmpty else {
            session.lastStatusBanner = "Create a custom Stamp or 16×16 Pattern first to export a .kidstamp pack!"
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: CustomAssetPackCodec.fileExtension) ?? .json]
        panel.nameFieldStringValue = "MyStamps.\(CustomAssetPackCodec.fileExtension)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try CustomAssetPackCodec.write(pack, to: url)
            session.lastStatusBanner = "Exported \(pack.stamps.count) stamps & \(pack.patterns.count) patterns!"
            audioEngine.playCue(.cameraShutter)
        } catch {
            session.lastStatusBanner = "Pack export failed: \(error.localizedDescription)"
        }
    }

    private func importCustomAssetPack() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: CustomAssetPackCodec.fileExtension) ?? .json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importCustomAssetPackURL(url)
    }

    private func importCustomAssetPackURL(_ url: URL) {
        Task {
            let result: Result<CustomAssetPack, Error> = await Task.detached(priority: .userInitiated) {
                Result { try CustomAssetPackCodec.read(from: url) }
            }.value
            switch result {
            case .success(let pack):
                let imported = session.importCustomAssetPack(pack)
                if imported.stampsImported == 0 && imported.patternsImported == 0 {
                    session.lastStatusBanner = "No valid stamps or patterns found in \(url.lastPathComponent)."
                }
            case .failure(let error):
                session.lastStatusBanner = "Could not import .kidstamp pack: \(error.localizedDescription)"
            }
        }
    }

    private func importPhotoBackdrop(asColoringPage: Bool) {
        guard !isProcessingPhoto else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .heic, .image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        isProcessingPhoto = true
        let targetW = session.committedBuffer.width
        let targetH = session.committedBuffer.height
        session.lastStatusBanner = asColoringPage ? "Converting photo into Coloring Page…" : "Loading photo…"
        Task {
            defer { isProcessingPhoto = false }
            let processed: PixelBuffer? = await Task.detached(priority: .userInitiated) {
                guard let data = try? Data(contentsOf: url),
                      let decoded = PixelBuffer.fromImageData(data, preserveTransparency: false) else {
                    return nil
                }
                let fitted = decoded.scaledToFill(width: targetW, height: targetH)
                return asColoringPage ? fitted.toColoringPageLineArt() : fitted
            }.value
            if let finalBuffer = processed {
                workspaceMode = .paint
                session.applyPrecomputedCanvas(
                    finalBuffer,
                    label: asColoringPage ? "Photo Coloring Page" : "Photo Backdrop",
                    cue: .backgroundChime,
                    banner: asColoringPage
                        ? "Converted photo into a Paint-Can Coloring Page!"
                        : "Loaded photo onto your canvas!"
                )
            } else {
                session.lastStatusBanner = "Could not decode image \(url.lastPathComponent)."
            }
        }
    }

    private func convertCanvasToColoringPageAsync() {
        guard !isProcessingPhoto else { return }
        isProcessingPhoto = true
        workspaceMode = .paint
        let snapshot = PixelBuffer(copying: session.committedBuffer)
        session.lastStatusBanner = "Creating Coloring Page outlines…"
        Task {
            defer { isProcessingPhoto = false }
            let lineArt: PixelBuffer = await Task.detached(priority: .userInitiated) {
                snapshot.toColoringPageLineArt()
            }.value
            session.applyPrecomputedCanvas(
                lineArt,
                label: "Coloring Page Filter",
                cue: .mixerWhir,
                banner: "Turned canvas into a Paint-Can Coloring Page!"
            )
        }
    }

    // MARK: - Native macOS Clipboard (Cut / Copy / Paste)

    private func writeBufferToPasteboard(_ buffer: PixelBuffer) {
        guard let png = buffer.pngData() else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(png, forType: .png)
    }

    private func handleCopyToPasteboard() {
        if NSApp.keyWindow?.firstResponder is NSTextView {
            NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: nil)
            return
        }
        guard workspaceMode == .paint, !session.isTypewriterBoxVisible else { return }
        let buf = session.copySelectionOrCanvas()
        writeBufferToPasteboard(buf)
        session.lastStatusBanner = "Copied to Clipboard!"
    }

    private func handleCutToPasteboard() {
        if NSApp.keyWindow?.firstResponder is NSTextView {
            NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: nil)
            return
        }
        guard workspaceMode == .paint, !session.isTypewriterBoxVisible else { return }
        let buf = session.cutSelectionOrCanvas()
        writeBufferToPasteboard(buf)
        session.lastStatusBanner = "Cut to Clipboard!"
    }

    private func handlePasteFromPasteboard() {
        if NSApp.keyWindow?.firstResponder is NSTextView {
            NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
            return
        }
        guard workspaceMode == .paint, !session.isTypewriterBoxVisible else { return }
        let pb = NSPasteboard.general
        if let png = pb.data(forType: .png), let buf = PixelBuffer.fromPNGData(png, preserveTransparency: true) {
            session.pasteImage(buf)
            return
        }
        if let tiff = pb.data(forType: .tiff),
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]),
           let buf = PixelBuffer.fromPNGData(png, preserveTransparency: true) {
            session.pasteImage(buf)
            return
        }
        session.lastStatusBanner = "Clipboard has no image to paste."
    }

    // MARK: - Finder Drag-and-Drop (.kidart / .kidshow / Images)

    private func handleDroppedFileProviders(_ providers: [NSItemProvider]) -> Bool {
        guard !smallKidsMode.isActive else { return false }
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let resolvedURL: URL?
            if let data = item as? Data {
                resolvedURL = URL(dataRepresentation: data, relativeTo: nil)
            } else if let url = item as? URL {
                resolvedURL = url
            } else {
                resolvedURL = nil
            }
            guard let fileURL = resolvedURL else { return }
            Task { @MainActor in
                handleDroppedFileURL(fileURL)
            }
        }
        return true
    }

    private func handleDroppedFileURL(_ url: URL) {
        let ext = url.pathExtension.lowercased()
        if ext == KidsArtBundleCodec.fileExtension
            || ext == SlideShowBundleCodec.fileExtension
            || ext == CustomAssetPackCodec.fileExtension {
            openDocumentURL(url)
            return
        }
        // Drop an image file directly onto the Paint canvas via thread-safe ImageIO (no AppKit off-main-thread)!
        Task {
            let decoded: PixelBuffer? = await Task.detached(priority: .userInitiated) {
                guard let data = try? Data(contentsOf: url) else { return nil }
                return PixelBuffer.fromImageData(data, preserveTransparency: true)
            }.value

            if let buf = decoded {
                workspaceMode = .paint
                session.pasteImage(buf)
            } else {
                session.lastStatusBanner = "Drop a .kidart, .kidshow, PNG, or JPEG file onto KidsArt!"
            }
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
