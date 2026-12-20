import AppKit
import CanvasEngine
import KidsArtCore
import Metal
import MetalKit
import SwiftUI

public struct MetalCanvasView: NSViewRepresentable {
    public let session: CanvasSession
    public let canvasRevision: UInt64
    public let previewRevision: UInt64
    public let useCrispNearestSampling: Bool
    public let activeTool: ToolID
    public let eyedropperActive: Bool
    public let textToolMode: TextToolMode
    public let hasFloatingSelection: Bool
    public let helpModeActive: Bool
    public let isRetroSkin: Bool

    public init(
        session: CanvasSession,
        canvasRevision: UInt64,
        previewRevision: UInt64,
        useCrispNearestSampling: Bool,
        activeTool: ToolID,
        eyedropperActive: Bool,
        textToolMode: TextToolMode = .talkingAlphabet,
        hasFloatingSelection: Bool = false,
        helpModeActive: Bool = false,
        isRetroSkin: Bool = false
    ) {
        self.session = session
        self.canvasRevision = canvasRevision
        self.previewRevision = previewRevision
        self.useCrispNearestSampling = useCrispNearestSampling
        self.activeTool = activeTool
        self.eyedropperActive = eyedropperActive
        self.textToolMode = textToolMode
        self.hasFloatingSelection = hasFloatingSelection
        self.helpModeActive = helpModeActive
        self.isRetroSkin = isRetroSkin
    }

    public func makeNSView(context: Context) -> CanvasMTKHostView {
        CanvasMTKHostView(session: session)
    }

    public func updateNSView(_ nsView: CanvasMTKHostView, context: Context) {
        nsView.syncFromSession()
    }
}

@MainActor
public final class CanvasMTKHostView: MTKView, MTKViewDelegate {
    private let session: CanvasSession
    private var commandQueue: (any MTLCommandQueue)?
    private var pipelineState: (any MTLRenderPipelineState)?
    private var committedTexture: (any MTLTexture)?
    private var previewTexture: (any MTLTexture)?

    private var lastSyncedCanvasRev: UInt64 = .max
    private var lastSyncedPreviewRev: UInt64 = .max
    private var lastSyncedNearest: Bool?
    private var lastEventTime: TimeInterval = 0
    private var lastEventCanvasPos: (x: Double, y: Double)?
    private var lastHoverCanvasPos: (x: Double, y: Double)?
    private var hoverTrackingArea: NSTrackingArea?
    private var dwellTimer: Timer?

    public override var isFlipped: Bool { true }
    public override var acceptsFirstResponder: Bool { true }

    public init(session: CanvasSession) {
        self.session = session
        let defaultDevice = MTLCreateSystemDefaultDevice()
        super.init(frame: .zero, device: defaultDevice)

        self.delegate = self
        self.enableSetNeedsDisplay = true
        self.isPaused = true
        self.framebufferOnly = false
        self.colorPixelFormat = .bgra8Unorm
        self.clearColor = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)

        if let device = self.device {
            setupMetal(device: device)
        }
        syncFromSession()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    private func setupMetal(device: any MTLDevice) {
        commandQueue = device.makeCommandQueue()
        guard let library = CanvasMetalLibrary.makeLibrary(device: device),
              let vertexFn = library.makeFunction(name: "kidsartCanvasVertex"),
              let fragmentFn = library.makeFunction(name: "kidsartCanvasFragment") else {
            return
        }

        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertexFn
        desc.fragmentFunction = fragmentFn
        desc.colorAttachments[0].pixelFormat = colorPixelFormat
        pipelineState = try? device.makeRenderPipelineState(descriptor: desc)

        ensureTextures(
            device: device,
            width: session.committedBuffer.width,
            height: session.committedBuffer.height
        )
    }

    private func ensureTextures(device: any MTLDevice, width: Int, height: Int) {
        if let tex = committedTexture, tex.width == width, tex.height == height {
            return
        }
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        desc.usage = [.shaderRead]
        committedTexture = device.makeTexture(descriptor: desc)
        previewTexture = device.makeTexture(descriptor: desc)
        lastSyncedCanvasRev = .max
        lastSyncedPreviewRev = .max
    }

    public func syncFromSession() {
        guard let device = self.device else {
            needsDisplay = true
            return
        }
        let buf = session.committedBuffer
        ensureTextures(device: device, width: buf.width, height: buf.height)

        if lastSyncedCanvasRev != session.canvasRevision, let tex = committedTexture {
            upload(buffer: buf, to: tex)
            lastSyncedCanvasRev = session.canvasRevision
            needsDisplay = true
        }

        if lastSyncedPreviewRev != session.previewRevision, let pTex = previewTexture {
            upload(buffer: session.previewBuffer, to: pTex)
            lastSyncedPreviewRev = session.previewRevision
            needsDisplay = true
        }

        let effectiveNearest = session.useCrispNearestSampling || (session.workspaceSkin.isRetro && session.retroCrispPixels)
        if lastSyncedNearest != effectiveNearest {
            lastSyncedNearest = effectiveNearest
            needsDisplay = true
        }
        window?.invalidateCursorRects(for: self)
    }

    private func upload(buffer: PixelBuffer, to texture: any MTLTexture) {
        let region = MTLRegionMake2D(0, 0, buffer.width, buffer.height)
        buffer.bytes.withUnsafeBytes { raw in
            guard let ptr = raw.baseAddress else { return }
            texture.replace(
                region: region,
                mipmapLevel: 0,
                withBytes: ptr,
                bytesPerRow: buffer.width * 4
            )
        }
    }

    // MARK: - MTKViewDelegate

    public func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        needsDisplay = true
    }

    public func draw(in view: MTKView) {
        guard let drawable = currentDrawable,
              let passDesc = currentRenderPassDescriptor,
              let queue = commandQueue,
              let pipeline = pipelineState,
              let committedTexture,
              let previewTexture,
              let cmdBuffer = queue.makeCommandBuffer(),
              let encoder = cmdBuffer.makeRenderCommandEncoder(descriptor: passDesc) else {
            return
        }

        var useNearest = session.useCrispNearestSampling || (session.workspaceSkin.isRetro && session.retroCrispPixels)
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentTexture(committedTexture, index: 0)
        encoder.setFragmentTexture(previewTexture, index: 1)
        encoder.setFragmentBytes(&useNearest, length: MemoryLayout<Bool>.size, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()

        cmdBuffer.present(drawable)
        cmdBuffer.commit()
    }

    // MARK: - Pointer, Hover Ghost & Cursor Handling

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = hoverTrackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    public override func resetCursorRects() {
        let cursor = ToolCursorFactory.cursor(
            for: session.activeTool,
            eyedropperActive: session.eyedropperActive,
            textToolMode: session.textToolMode,
            hasFloatingSelection: session.floatingSelection != nil,
            helpModeActive: session.helpModeActive,
            isRetroSkin: session.workspaceSkin.isRetro
        )
        addCursorRect(bounds, cursor: cursor)
    }

    public override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil {
            stopDwellTimer()
        }
    }

    public override func resignFirstResponder() -> Bool {
        stopDwellTimer()
        return super.resignFirstResponder()
    }

    private func startDwellTimerIfNeeded() {
        stopDwellTimer()
        guard session.activeTool == .wackyBrush && session.activeWackyBrush == .leakyPen else { return }
        dwellTimer = Timer.scheduledTimer(withTimeInterval: 0.075, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.session.tickActiveStrokeDwell() {
                    self.syncFromSession()
                } else {
                    self.stopDwellTimer()
                }
            }
        }
    }

    private func stopDwellTimer() {
        dwellTimer?.invalidate()
        dwellTimer = nil
    }

    private func makeSample(from event: NSEvent) -> PointerSample {
        let local = convert(event.locationInWindow, from: nil)
        let w = max(1.0, bounds.width)
        let h = max(1.0, bounds.height)
        let cx = (local.x / w) * Double(session.committedBuffer.width)
        let cy = (local.y / h) * Double(session.committedBuffer.height)

        let dt = max(0.001, event.timestamp - lastEventTime)
        let velocity: Double
        if let prev = lastEventCanvasPos, lastEventTime > 0 {
            velocity = hypot(cx - prev.x, cy - prev.y) / dt
        } else {
            velocity = 0
        }
        lastEventTime = event.timestamp
        lastEventCanvasPos = (cx, cy)

        let flags = event.modifierFlags
        let modifiers = ModifierState(
            shift: flags.contains(.shift),
            option: flags.contains(.option),
            command: flags.contains(.command)
        )
        let pressure = event.pressure > 0 ? Double(event.pressure) : 1.0
        return PointerSample(
            x: cx,
            y: cy,
            timestamp: event.timestamp,
            velocity: velocity,
            pressure: pressure,
            modifiers: modifiers
        )
    }

    public override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        lastEventTime = 0
        lastEventCanvasPos = nil
        let sample = makeSample(from: event)
        session.beginPointer(sample)
        startDwellTimerIfNeeded()
        syncFromSession()
    }

    public override func mouseDragged(with event: NSEvent) {
        let sample = makeSample(from: event)
        session.movePointer(sample)
        syncFromSession()
    }

    public override func mouseUp(with event: NSEvent) {
        stopDwellTimer()
        let sample = makeSample(from: event)
        session.endPointer(sample)
        lastEventCanvasPos = nil
        syncFromSession()
    }

    public override func mouseMoved(with event: NSEvent) {
        let sample = makeSample(from: event)
        lastHoverCanvasPos = (sample.x, sample.y)
        session.updateHoverPreview(at: sample)
        syncFromSession()
    }

    public override func mouseExited(with event: NSEvent) {
        lastHoverCanvasPos = nil
        session.clearHoverPreview()
        syncFromSession()
    }

    public override func flagsChanged(with event: NSEvent) {
        super.flagsChanged(with: event)
        guard let hoverPos = lastHoverCanvasPos else { return }
        let flags = event.modifierFlags
        let sample = PointerSample(
            x: hoverPos.x,
            y: hoverPos.y,
            timestamp: event.timestamp,
            modifiers: ModifierState(
                shift: flags.contains(.shift),
                option: flags.contains(.option),
                command: flags.contains(.command)
            )
        )
        session.updateHoverPreview(at: sample)
        syncFromSession()
    }

    public override func keyDown(with event: NSEvent) {
        guard !session.isTypewriterBoxVisible else {
            super.keyDown(with: event)
            return
        }
        // Moving Van floating selection keyboard controls: Escape cancels, Delete/Backspace discards.
        if session.floatingSelection != nil {
            if event.keyCode == 53 { // Escape
                session.cancelFloatingSelection()
                syncFromSession()
                return
            }
            if event.keyCode == 51 || event.keyCode == 117 { // Backspace / Forward Delete
                session.deleteFloatingSelection()
                syncFromSession()
                return
            }
        }
        // Ignore modifier chords (e.g. Cmd+C, Cmd+N, Cmd+R) so menu commands pass through.
        let nonShiftModifiers = event.modifierFlags.intersection([.command, .control, .option])
        if nonShiftModifiers.isEmpty {
            // Classic Kid Pix Spacebar: speak active Talking ABC glyph or Rubber Stamp name!
            if event.keyCode == 49 {
                if session.activeTool == .talkingText {
                    session.onSpeakText?(session.activeAlphabetGlyph, session.activeVoicePreset)
                    return
                } else if session.activeTool == .rubberStamp, let stamp = session.activeStamp {
                    session.onAudioCue?(.stampThump, 0.9)
                    session.onSpeakText?(stamp.name, session.activeVoicePreset)
                    return
                }
            }
            if let chars = event.charactersIgnoringModifiers?.lowercased() {
                switch chars {
                case "c":
                    session.cyclePalette(forward: !event.modifierFlags.contains(.shift))
                    return
                case "n":
                    session.nextColor()
                    return
                case "r":
                    session.randomColor()
                    return
                case "f":
                    if session.activeTool == .rubberStamp {
                        session.flipStampHorizontally.toggle()
                        session.onAudioCue?(.toolSelect, 0.9)
                        if let hoverPos = lastHoverCanvasPos {
                            let sample = PointerSample(x: hoverPos.x, y: hoverPos.y, timestamp: event.timestamp)
                            session.updateHoverPreview(at: sample)
                            syncFromSession()
                        }
                        return
                    }
                default:
                    break
                }
            }
        }
        super.keyDown(with: event)
    }
}
