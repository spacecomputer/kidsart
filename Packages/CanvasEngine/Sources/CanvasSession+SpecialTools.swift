import Foundation
import KidsArtCore
import ProceduralBrushes

/// Rubber Stamps, Mega-Mixer trigger, Hidden Picture brass-rubbing, Big Erasers, and Shape helpers.
extension CanvasSession {
    // MARK: - Live Hover Ghost Preview (Rubber Stamps & Talking Alphabet)

    public func updateHoverPreview(at sample: PointerSample) {
        guard snapshotBeforeStroke == nil, floatingSelection == nil, !eyedropperActive else { return }

        if activeTool == .rubberStamp, let stamp = activeStamp {
            previewBuffer.fillAll(with: .clear)
            let tier = StampSizeTier.resolved(base: activeStampSize, modifiers: sample.modifiers)
            _ = stamp.stamp(
                centeredAt: Int(sample.x.rounded()),
                cy: Int(sample.y.rounded()),
                sizeTier: tier,
                opacity: 0.55,
                flippedHorizontally: flipStampHorizontally,
                into: previewBuffer
            )
            hasPreviewContent = true
            previewRevision &+= 1
        } else if activeTool == .talkingText && textToolMode == .talkingAlphabet {
            previewBuffer.fillAll(with: .clear)
            let tier = StampSizeTier.resolved(base: activeStampSize, modifiers: sample.modifiers)
            let fontSize = CGFloat(tier.pixelSize) * 1.1
            let pattern: Pattern16x16? = textUsePatternFill ? activePattern : nil
            _ = TextRasterizer.render(
                text: activeAlphabetGlyph,
                fontPreset: activeTextFont,
                fontSize: fontSize,
                color: activeColor,
                pattern: pattern,
                opacity: 0.55,
                centeredAt: Int(sample.x.rounded()),
                cy: Int(sample.y.rounded()),
                into: previewBuffer
            )
            hasPreviewContent = true
            previewRevision &+= 1
        } else if hasPreviewContent {
            clearPreview()
        }
    }

    public func clearHoverPreview() {
        guard floatingSelection == nil, snapshotBeforeStroke == nil else { return }
        clearPreview()
    }

    // MARK: - Rubber Stamp Helper

    func stampActiveSticker(at sample: PointerSample) {
        guard let stamp = activeStamp else { return }
        let tier = StampSizeTier.resolved(base: activeStampSize, modifiers: sample.modifiers)
        let dirty = stamp.stamp(
            centeredAt: Int(sample.x.rounded()),
            cy: Int(sample.y.rounded()),
            sizeTier: tier,
            flippedHorizontally: flipStampHorizontally,
            into: committedBuffer
        )
        activeStrokeDirtyRect.formUnion(dirty)
        lastStampPoint = (sample.x, sample.y)
        canvasRevision &+= 1
        let intensity = min(1.5, 0.75 + Double(tier.rawValue) * 0.15)
        onAudioCue?(.stampThump, intensity)
    }

    // MARK: - Electric Mixer Direct Trigger (Whole Page Button)

    public func applyMegaMixerNow(alternateVariant: Bool? = nil) {
        commitFloatingSelectionIfNeeded()
        let useAlt = alternateVariant ?? electricMixerAlternateMode
        let before = PixelBuffer(copying: committedBuffer)
        strokeSeedCounter &+= 1
        let dirty = MetalMixerRunner.shared.applyMegaMixer(
            mode: activeMixerMode,
            to: committedBuffer,
            seed: strokeSeedCounter &* 0xBF58_476D,
            alternateVariant: useAlt
        )
        undoStack.recordChange(
            label: "Mixer: \(activeMixerMode.displayName)\(useAlt ? " Alt" : "")",
            dirtyRect: dirty,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        onAudioCue?(.mixerWhir, 1.0)
    }

    // MARK: - Hidden Picture Brass-Rubbing Reveal

    private func ensureHiddenPictureBuffer() -> PixelBuffer {
        if let cached = cachedHiddenPictureBuffer,
           cachedHiddenPictureID == activeHiddenPicture,
           cached.width == committedBuffer.width,
           cached.height == committedBuffer.height {
            return cached
        }
        let generated = HiddenPictureGenerator.generate(
            activeHiddenPicture,
            width: committedBuffer.width,
            height: committedBuffer.height
        )
        cachedHiddenPictureID = activeHiddenPicture
        cachedHiddenPictureBuffer = generated
        return generated
    }

    func revealHiddenPicture(atX cx: Int, y cy: Int, diameter: Int) -> DirtyRect {
        let hidden = ensureHiddenPictureBuffer()
        let r = max(4, diameter / 2)
        let rSq = r * r
        let minX = max(0, cx - r)
        let maxX = min(committedBuffer.width - 1, cx + r)
        let minY = max(0, cy - r)
        let maxY = min(committedBuffer.height - 1, cy + r)
        guard minX <= maxX, minY <= maxY else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
        for py in minY...maxY {
            let dy = py - cy
            for px in minX...maxX {
                let dx = px - cx
                if eraserShape == .square || (dx * dx + dy * dy <= rSq) {
                    committedBuffer.setPixel(x: px, y: py, color: hidden.pixel(x: px, y: py))
                }
            }
        }
        return DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
    }

    // MARK: - Theatrical Big Erasers

    public func beginBigEraser(_ type: BigEraserType) {
        commitFloatingSelectionIfNeeded()
        activeBigEraserAnimation = type
        switch type {
        case .firecracker: onAudioCue?(.explosionBoom, 1.0)
        case .blackHole: onAudioCue?(.blackHoleWhoosh, 1.0)
        case .countdown: onAudioCue?(.countdownBeep, 1.0)
        case .giantBroom: onAudioCue?(.broomSweep, 1.0)
        case .curtainDrop: onAudioCue?(.clearPop, 1.0)
        }
    }

    public func finishBigEraser() {
        guard let type = activeBigEraserAnimation else { return }
        activeBigEraserAnimation = nil
        let before = PixelBuffer(copying: committedBuffer)
        committedBuffer.fillAll(with: .white)
        undoStack.recordChange(
            label: "Big Eraser: \(type.displayName)",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
    }

    // MARK: - Shape Helpers

    func renderShapePreview(to sample: PointerSample) {
        previewBuffer.fillAll(with: .clear)
        _ = drawActiveShape(into: previewBuffer, to: sample)
        hasPreviewContent = true
        previewRevision &+= 1
    }

    func clearPreview() {
        if hasPreviewContent {
            previewBuffer.fillAll(with: .clear)
            hasPreviewContent = false
            previewRevision &+= 1
        }
    }

    private func constrainedEndPoint(
        start: (x: Double, y: Double),
        end: (x: Double, y: Double),
        shiftHeld: Bool,
        isLine: Bool
    ) -> (x: Double, y: Double) {
        guard shiftHeld else { return end }
        let dx = end.x - start.x
        let dy = end.y - start.y
        if isLine {
            let angle = atan2(dy, dx)
            let snap = (angle / (Double.pi / 4.0)).rounded() * (Double.pi / 4.0)
            let len = hypot(dx, dy)
            return (start.x + cos(snap) * len, start.y + sin(snap) * len)
        } else {
            let side = max(abs(dx), abs(dy))
            let sx = dx >= 0 ? side : -side
            let sy = dy >= 0 ? side : -side
            return (start.x + sx, start.y + sy)
        }
    }

    func drawActiveShape(into buffer: PixelBuffer, to sample: PointerSample) -> DirtyRect {
        guard let start = strokeStartPoint else {
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
        let end = constrainedEndPoint(
            start: start,
            end: (sample.x, sample.y),
            shiftHeld: sample.modifiers.shift,
            isLine: activeTool == .line
        )
        let pattern: Pattern16x16? = shapeFillMode == .patternFill ? activePattern : nil

        switch activeTool {
        case .line:
            var arc = 0.0
            return buffer.drawStrokeSegment(
                from: start,
                to: end,
                strokeWidth: strokeWidth.pixelWidth,
                color: activeColor,
                style: .solid,
                isSquare: false,
                arcDistance: &arc
            )

        case .rectangle:
            return buffer.drawRectangle(
                x0: Int(start.x.rounded()),
                y0: Int(start.y.rounded()),
                x1: Int(end.x.rounded()),
                y1: Int(end.y.rounded()),
                borderWidth: strokeWidth.pixelWidth,
                strokeColor: activeColor,
                fillMode: shapeFillMode,
                pattern: pattern
            )

        case .oval:
            return buffer.drawOval(
                x0: Int(start.x.rounded()),
                y0: Int(start.y.rounded()),
                x1: Int(end.x.rounded()),
                y1: Int(end.y.rounded()),
                borderWidth: strokeWidth.pixelWidth,
                strokeColor: activeColor,
                fillMode: shapeFillMode,
                pattern: pattern
            )

        default:
            return DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        }
    }
}
