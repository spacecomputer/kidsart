import AppKit
import CanvasEngine
import Foundation
import KidsArtCore
import Observation
import SwiftUI

/// Global @MainActor lock flag checked by AppDelegate to block accidental ⌘Q in Small Kids Mode.
@MainActor
public enum SmallKidsQuitGuard {
    public static var isLocked: Bool = false
}

/// Manages Small Kids Mode (preschool fullscreen kiosk lock, debounced off-main-thread autosave,
/// and safe restoration on exit).
@Observable
@MainActor
public final class SmallKidsModeController {
    public private(set) var isActive: Bool = false
    public private(set) var lastAutosaveDate: Date?
    public let autosaveDirectory: URL

    private var enteredFullscreenByUs: Bool = false
    private var appliedAutoHidePresentation: Bool = false
    private var previousPresentationOptions: NSApplication.PresentationOptions = []
    private var pendingAutosaveTask: Task<Void, Never>?

    public init(autosaveDirectory: URL? = nil) {
        if let custom = autosaveDirectory {
            self.autosaveDirectory = custom
        } else if let picturesDir = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first {
            self.autosaveDirectory = picturesDir.appendingPathComponent("KidsArt Autosave", isDirectory: true)
        } else {
            self.autosaveDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("KidsArt Autosave", isDirectory: true)
        }
    }

    public func toggle(window: NSWindow?) {
        if isActive {
            exit(window: window)
        } else {
            enter(window: window)
        }
    }

    public func enter(window: NSWindow?) {
        guard !isActive else { return }
        isActive = true
        SmallKidsQuitGuard.isLocked = true

        // Let macOS native fullscreen manage Dock/MenuBar hiding cleanly without conflicting
        // NSApplication.PresentationOptions flags during space animation.
        if let window {
            if !window.styleMask.contains(.fullScreen) {
                enteredFullscreenByUs = true
                window.toggleFullScreen(nil)
            } else {
                enteredFullscreenByUs = false
            }
            appliedAutoHidePresentation = false
        } else {
            previousPresentationOptions = NSApplication.shared.presentationOptions
            NSApplication.shared.presentationOptions = [.autoHideDock, .autoHideMenuBar]
            appliedAutoHidePresentation = true
        }
    }

    public func exit(window: NSWindow?) {
        guard isActive else { return }
        isActive = false
        SmallKidsQuitGuard.isLocked = false
        pendingAutosaveTask?.cancel()
        pendingAutosaveTask = nil

        if appliedAutoHidePresentation {
            NSApplication.shared.presentationOptions = previousPresentationOptions
            appliedAutoHidePresentation = false
        }
        if enteredFullscreenByUs, let window, window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
        enteredFullscreenByUs = false
    }

    /// Debounces autosaves so rapid 120Hz drags never block @MainActor with PNG encoding.
    public func scheduleAutosave(session: CanvasSession, delaySeconds: Double = 2.5) {
        pendingAutosaveTask?.cancel()
        let directory = autosaveDirectory
        let delayMs = max(50, Int((delaySeconds * 1000.0).rounded()))

        pendingAutosaveTask = Task { @MainActor [weak self, weak session] in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled, let self, let session else { return }
            let snapshot = PixelBuffer(copying: session.committedBuffer)
            let manifest = session.manifest
            let voiceWAV = session.voiceNoteWAV
            let saved = await Task.detached(priority: .utility) { () -> Bool in
                do {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    let target = directory.appendingPathComponent("Autosave.kidart")
                    try KidsArtBundleCodec.writeBundle(to: target, buffer: snapshot, manifest: manifest, voiceNoteWAV: voiceWAV)
                    return true
                } catch {
                    return false
                }
            }.value
            if saved {
                self.lastAutosaveDate = Date()
            }
        }
    }

    /// Immediately writes a snapshot off the main actor (used on enter / tests).
    public func saveNow(session: CanvasSession) async -> URL? {
        let snapshot = PixelBuffer(copying: session.committedBuffer)
        let manifest = session.manifest
        let voiceWAV = session.voiceNoteWAV
        let directory = autosaveDirectory
        let target = directory.appendingPathComponent("Autosave.kidart")
        let ok = await Task.detached(priority: .utility) { () -> Bool in
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try KidsArtBundleCodec.writeBundle(to: target, buffer: snapshot, manifest: manifest, voiceNoteWAV: voiceWAV)
                return true
            } catch {
                return false
            }
        }.value
        if ok {
            lastAutosaveDate = Date()
            return target
        }
        return nil
    }
}

/// Parent exit gate pill requiring a 2.5-second continuous press-and-hold (or ⌥⌘K) to exit Small Kids Mode.
public struct SmallKidsExitGatePill: View {
    public let onUnlock: () -> Void

    @State private var holdProgress: Double = 0
    @State private var isHolding: Bool = false
    @State private var holdTask: Task<Void, Never>?

    public init(onUnlock: @escaping () -> Void) {
        self.onUnlock = onUnlock
    }

    public var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.2), lineWidth: 2.5)
                    .frame(width: 20, height: 20)
                Circle()
                    .trim(from: 0, to: holdProgress)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 20, height: 20)
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .bold))
            }

            Text(isHolding ? "Keep Holding…" : "Small Kids Mode (Hold 2.5s or ⌥⌘K)")
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThickMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.orange.opacity(0.6), lineWidth: 1.5))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isHolding else { return }
                    startHold()
                }
                .onEnded { _ in
                    cancelHold()
                }
        )
        .accessibilityLabel("Exit Small Kids Mode")
        .accessibilityHint("Hold for 2.5 seconds or press Option Command K to exit preschool lock")
    }

    private func startHold() {
        isHolding = true
        holdProgress = 0
        holdTask?.cancel()
        holdTask = Task { @MainActor in
            let steps = 50
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                holdProgress = Double(i) / Double(steps)
            }
            isHolding = false
            holdProgress = 0
            onUnlock()
        }
    }

    private func cancelHold() {
        holdTask?.cancel()
        holdTask = nil
        isHolding = false
        withAnimation(.easeOut(duration: 0.15)) {
            holdProgress = 0
        }
    }
}
