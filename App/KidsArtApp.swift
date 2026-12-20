import AppKit
import AudioEngine
import CanvasEngine
import KidsArtCore
import KidsArtUI
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Prevent toddlers from accidentally quitting with ⌘Q while Small Kids Mode is locked.
        if SmallKidsQuitGuard.isLocked {
            return .terminateCancel
        }
        return .terminateNow
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let first = urls.first else { return }
        Task { @MainActor in
            PendingOpenURLStore.shared.store(first)
            NotificationCenter.default.post(name: .kidsArtOpenURL, object: first)
        }
    }
}

@main
struct KidsArtApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var session = CanvasSession()
    @State private var audioEngine = KidsArtAudioEngine()
    @AppStorage("KidsArt.classicUndoGuyToggleMode") private var storedClassicUndoGuyMode = false
    @AppStorage("KidsArt.classroomLanguage") private var storedClassroomLanguage = ClassroomLanguage.english.rawValue

    var body: some Scene {
        WindowGroup("KidsArt") {
            KidsArtWorkspaceView(session: session, audioEngine: audioEngine)
                .onAppear {
                    session.classicUndoGuyToggleMode = storedClassicUndoGuyMode
                    let lang = ClassroomLanguage(rawValue: storedClassroomLanguage) ?? .english
                    session.classroomLanguage = lang
                    audioEngine.classroomLanguage = lang
                    audioEngine.isRetroLoFiAudioEnabled = session.retroLoFiAudio
                    session.onAudioCue = { cue, intensity in
                        audioEngine.playCue(cue, intensity: intensity)
                    }
                    session.onSpeakText = { text, voice in
                        audioEngine.speak(text, voice: voice)
                    }
                }
        }
        .defaultSize(width: 1240, height: 840)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Canvas (4:3 Classic)") {
                    NotificationCenter.default.post(
                        name: .kidsArtNewDocument,
                        object: CanvasAspectPreset.classic4x3.rawValue
                    )
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("New Widescreen Canvas (16:9)") {
                    NotificationCenter.default.post(
                        name: .kidsArtNewDocument,
                        object: CanvasAspectPreset.widescreen16x9.rawValue
                    )
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])

                Button("Open…") {
                    NotificationCenter.default.post(name: .kidsArtOpenDocument, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("My Artwork Gallery…") {
                    NotificationCenter.default.post(name: .kidsArtOpenGallery, object: nil)
                }
                .keyboardShortcut("g", modifiers: [.command, .shift])
            }

            CommandGroup(replacing: .saveItem) {
                Button("Save…") {
                    NotificationCenter.default.post(name: .kidsArtSaveDocument, object: nil)
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Export PNG…") {
                    NotificationCenter.default.post(name: .kidsArtExportPNG, object: nil)
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Export Printable PDF…") {
                    NotificationCenter.default.post(name: .kidsArtExportPDF, object: nil)
                }
                .keyboardShortcut("e", modifiers: [.option, .command])

                Button("Export Coloring Book Pack (PDF)…") {
                    NotificationCenter.default.post(name: .kidsArtExportColoringBookPDF, object: nil)
                }
            }

            CommandGroup(replacing: .printItem) {
                Button("Print…") {
                    NotificationCenter.default.post(name: .kidsArtPrintCanvas, object: nil)
                }
                .keyboardShortcut("p", modifiers: .command)
            }

            CommandGroup(replacing: .undoRedo) {
                Button("Undo") {
                    session.undo()
                }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!session.canUndo)

                Button("Redo") {
                    session.redo()
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!session.canRedo)
            }

            CommandGroup(replacing: .pasteboard) {
                Button("Cut") {
                    NotificationCenter.default.post(name: .kidsArtCut, object: nil)
                }
                .keyboardShortcut("x", modifiers: .command)

                Button("Copy") {
                    NotificationCenter.default.post(name: .kidsArtCopy, object: nil)
                }
                .keyboardShortcut("c", modifiers: .command)

                Button("Paste") {
                    NotificationCenter.default.post(name: .kidsArtPaste, object: nil)
                }
                .keyboardShortcut("v", modifiers: .command)
            }

            CommandMenu("Goodies") {
                Button("Pick a Draw Me Idea!") {
                    session.triggerIdeaMachine()
                    if let prompt = session.currentIdeaPrompt {
                        audioEngine.speak(prompt)
                    }
                }
                .keyboardShortcut("i", modifiers: .command)

                Button("32×32 Stamp Editor…") {
                    NotificationCenter.default.post(name: .kidsArtOpenStampEditor, object: nil)
                }

                Button("16×16 Pattern Editor…") {
                    NotificationCenter.default.post(name: .kidsArtOpenPatternEditor, object: nil)
                }

                Button("Export My Stamps & Patterns (.kidstamp)…") {
                    NotificationCenter.default.post(name: .kidsArtExportStampPack, object: nil)
                }

                Button("Import Stamps & Patterns (.kidstamp)…") {
                    NotificationCenter.default.post(name: .kidsArtImportStampPack, object: nil)
                }

                Button("Import Photo as Backdrop…") {
                    NotificationCenter.default.post(name: .kidsArtImportPhotoBackdrop, object: false)
                }

                Button("Import Photo as Coloring Page…") {
                    NotificationCenter.default.post(name: .kidsArtImportPhotoBackdrop, object: true)
                }

                Button("Turn Canvas into Coloring Page") {
                    NotificationCenter.default.post(name: .kidsArtConvertToColoringPage, object: nil)
                }

                Button("Record Voice Note…") {
                    NotificationCenter.default.post(name: .kidsArtOpenVoiceNote, object: nil)
                }
                .keyboardShortcut("r", modifiers: [.option, .command])

                Button("Small Kids Mode") {
                    NotificationCenter.default.post(name: .kidsArtToggleSmallKidsMode, object: nil)
                }
                .keyboardShortcut("k", modifiers: [.option, .command])

                Divider()

                Button("Flip Horizontal") {
                    NotificationCenter.default.post(name: .kidsArtCanvasTransform, object: "flipH")
                }

                Button("Flip Vertical") {
                    NotificationCenter.default.post(name: .kidsArtCanvasTransform, object: "flipV")
                }

                Button("Rotate 90° Clockwise") {
                    NotificationCenter.default.post(name: .kidsArtCanvasTransform, object: "rotCW")
                }

                Button("Rotate 90° Counter-Clockwise") {
                    NotificationCenter.default.post(name: .kidsArtCanvasTransform, object: "rotCCW")
                }

                Button("Invert Colors") {
                    NotificationCenter.default.post(name: .kidsArtCanvasTransform, object: "invert")
                }

                Divider()

                Button("Next Color Palette") {
                    session.cyclePalette(forward: true)
                }

                Menu("Classroom Language (\(session.classroomLanguage.displayName))") {
                    ForEach(ClassroomLanguage.allCases) { lang in
                        Button {
                            session.classroomLanguage = lang
                            audioEngine.classroomLanguage = lang
                            storedClassroomLanguage = lang.rawValue
                            session.lastStatusBanner = "Language: \(lang.displayName)"
                            audioEngine.speak(lang.displayName)
                        } label: {
                            if session.classroomLanguage == lang {
                                Label(lang.displayName, systemImage: "checkmark")
                            } else {
                                Text(lang.displayName)
                            }
                        }
                    }
                }

                Toggle("Retro 1991 Skin", isOn: Binding(
                    get: { session.workspaceSkin.isRetro },
                    set: { session.setWorkspaceSkin($0 ? .retro1991 : .modern) }
                ))
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Menu("Retro Desktop Backdrop (\(session.retroBackdrop.displayName))") {
                    ForEach(RetroBackdropStyle.allCases) { style in
                        Button {
                            session.retroBackdrop = style
                            if !session.workspaceSkin.isRetro {
                                session.setWorkspaceSkin(.retro1991)
                            }
                        } label: {
                            if session.retroBackdrop == style {
                                Label(style.displayName, systemImage: "checkmark")
                            } else {
                                Text(style.displayName)
                            }
                        }
                    }
                }

                Toggle("Lo-Fi 11 kHz Retro Sound", isOn: Binding(
                    get: { session.retroLoFiAudio },
                    set: {
                        session.retroLoFiAudio = $0
                        audioEngine.isRetroLoFiAudioEnabled = $0
                    }
                ))

                Toggle("Classic 1-Click Undo Guy", isOn: Binding(
                    get: { session.classicUndoGuyToggleMode },
                    set: {
                        session.classicUndoGuyToggleMode = $0
                        storedClassicUndoGuyMode = $0
                    }
                ))

                Toggle("Mute Sound Effects", isOn: Binding(
                    get: { audioEngine.isMuted },
                    set: { audioEngine.isMuted = $0 }
                ))
                .keyboardShortcut("m", modifiers: [.command, .shift])
            }

            CommandMenu("Switcheroo") {
                Button("Paint Canvas") {
                    NotificationCenter.default.post(name: .kidsArtSwitchWorkspaceMode, object: WorkspaceMode.paint.rawValue)
                }
                .keyboardShortcut("1", modifiers: .command)

                Button("Moopies (Moving Pictures)") {
                    NotificationCenter.default.post(name: .kidsArtSwitchWorkspaceMode, object: WorkspaceMode.moopies.rawValue)
                }
                .keyboardShortcut("2", modifiers: .command)

                Button("Stampimator") {
                    NotificationCenter.default.post(name: .kidsArtSwitchWorkspaceMode, object: WorkspaceMode.stampimator.rawValue)
                }
                .keyboardShortcut("3", modifiers: .command)

                Button("Digital Puppets") {
                    NotificationCenter.default.post(name: .kidsArtSwitchWorkspaceMode, object: WorkspaceMode.digitalPuppets.rawValue)
                }
                .keyboardShortcut("4", modifiers: .command)

                Button("SlideShow & Wacky TV") {
                    NotificationCenter.default.post(name: .kidsArtSwitchWorkspaceMode, object: WorkspaceMode.slideShow.rawValue)
                }
                .keyboardShortcut("5", modifiers: .command)
            }
        }
    }
}
