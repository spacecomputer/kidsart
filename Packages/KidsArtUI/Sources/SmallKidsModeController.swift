import AppKit
import CanvasEngine
import Foundation
import KidsArtCore
import Observation
import SwiftUI

/// Manages Small Kids Mode (preschool fullscreen kiosk lock + autosave + safe restoration).
@Observable
@MainActor
public final class SmallKidsModeController {
    public private(set) var isActive: Bool = false
    private var enteredFullscreenByUs: Bool = false
    private var previousPresentationOptions: NSApplication.PresentationOptions = []

    public init() {}

    public func toggle(window: NSWindow?) {
        if isActive {
            exit(window: window)
        } else {
            enter(window: window)
        }
    }

    public func enter(window: NSWindow?) {
        guard !isActive else { return }
        previousPresentationOptions = NSApplication.shared.presentationOptions
        isActive = true

        if let window, !window.styleMask.contains(.fullScreen) {
            enteredFullscreenByUs = true
            window.toggleFullScreen(nil)
        } else {
            enteredFullscreenByUs = false
        }
        NSApplication.shared.presentationOptions = [.hideDock, .hideMenuBar]
    }

    public func exit(window: NSWindow?) {
        guard isActive else { return }
        isActive = false
        NSApplication.shared.presentationOptions = previousPresentationOptions
        if enteredFullscreenByUs, let window, window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
        enteredFullscreenByUs = false
    }

    /// Safely autosaves the active canvas to `~/Pictures/KidsArt Autosave/Autosave.kidart`.
    public func performAutosave(session: CanvasSession) {
        guard let picturesDir = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first else {
            return
        }
        let folder = picturesDir.appendingPathComponent("KidsArt Autosave", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let target = folder.appendingPathComponent("Autosave.kidart")
            try KidsArtBundleCodec.writeBundle(
                to: target,
                buffer: session.committedBuffer,
                manifest: session.manifest
            )
        } catch {
            // Silently ignore autosave permission issues in sandboxed/headless runs.
        }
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
