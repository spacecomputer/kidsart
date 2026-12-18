import Foundation
import KidsArtCore

/// Moving Van marquee/lasso selection, floating transport, and optimized dirty-rect commit.
extension CanvasSession {
    func beginMovingVan(at sample: PointerSample) {
        let px = Int(sample.x.rounded())
        let py = Int(sample.y.rounded())

        if let floating = floatingSelection {
            if floating.contains(x: px, y: py) {
                isDraggingFloatingSelection = true
                movingVanDragOffset = (px - floating.originX, py - floating.originY)
                onAudioCue?(.truckVroom, 1.0)
                return
            } else {
                commitFloatingSelectionIfNeeded()
            }
        }

        if movingVanSelectionMode == .magicWand {
            guard let region = committedBuffer.findContiguousRegion(startX: px, startY: py, tolerance: 18),
                  region.bounds.width >= 2,
                  region.bounds.height >= 2 else {
                clearPreview()
                return
            }

            let bounds = region.bounds
            let mask = region.mask
            let totalCanvasPixels = max(1, committedBuffer.width * committedBuffer.height)
            let matchedPixels = mask.reduce(0) { $0 + ($1 ? 1 : 0) }
            let sampledPixel = committedBuffer.pixel(x: px, y: py)
            let isWhitePaper = sampledPixel.colorDistanceSquared(to: .white) <= 18 * 18
            if isWhitePaper && Double(matchedPixels) / Double(totalCanvasPixels) >= 0.85 {
                clearPreview()
                lastStatusBanner = "Click inside a colored shape or enclosed area to pick it up with Magic Wand!"
                onAudioCue?(.toolSelect, 0.8)
                return
            }

            let copyInsteadOfCut = movingVanCopyMode || sample.modifiers.option

            snapshotBeforeMovingVan = PixelBuffer(copying: committedBuffer)
            movingVanSourceRect = bounds
            let lifted = PixelBuffer(width: bounds.width, height: bounds.height, fillColor: .clear)
            for ly in 0..<bounds.height {
                let rowOffset = ly * bounds.width
                for lx in 0..<bounds.width where mask[rowOffset + lx] {
                    let gx = bounds.minX + lx
                    let gy = bounds.minY + ly
                    lifted.setPixel(x: lx, y: ly, color: committedBuffer.pixel(x: gx, y: gy))
                    if !copyInsteadOfCut {
                        committedBuffer.setPixel(x: gx, y: gy, color: .white)
                    }
                }
            }

            let selection = MovingVanFloatingSelection(
                pixels: lifted,
                mask: mask,
                originX: bounds.minX,
                originY: bounds.minY
            )
            floatingSelection = selection
            isDraggingFloatingSelection = true
            movingVanDragOffset = (px - bounds.minX, py - bounds.minY)
            previewBuffer.fillAll(with: .clear)
            _ = selection.composite(into: previewBuffer, drawBorder: true)
            hasPreviewContent = true
            canvasRevision &+= 1
            previewRevision &+= 1
            onAudioCue?(.truckVroom, 0.9)
            return
        }

        // Start a brand new marquee or lasso selection
        strokeStartPoint = (sample.x, sample.y)
        lastPointerPoint = (sample.x, sample.y)
        lassoPoints = [(sample.x, sample.y)]
        isDraggingFloatingSelection = false
        renderMovingVanMarqueePreview(to: sample)
    }

    func moveMovingVan(to sample: PointerSample) {
        let px = Int(sample.x.rounded())
        let py = Int(sample.y.rounded())

        if isDraggingFloatingSelection, var floating = floatingSelection {
            floating.originX = px - movingVanDragOffset.dx
            floating.originY = py - movingVanDragOffset.dy
            floatingSelection = floating
            previewBuffer.fillAll(with: .clear)
            _ = floating.composite(into: previewBuffer, drawBorder: true)
            hasPreviewContent = true
            previewRevision &+= 1
            onAudioCue?(.truckVroom, 0.9)
            return
        }

        guard strokeStartPoint != nil else { return }
        if movingVanSelectionMode == .lasso {
            lassoPoints.append((sample.x, sample.y))
        }
        renderMovingVanMarqueePreview(to: sample)
        lastPointerPoint = (sample.x, sample.y)
    }

    func endMovingVan(at sample: PointerSample) {
        if isDraggingFloatingSelection {
            isDraggingFloatingSelection = false
            onAudioCue?(.truckScreech, 1.0)
            return
        }

        guard let start = strokeStartPoint else { return }
        defer {
            strokeStartPoint = nil
            lastPointerPoint = nil
        }

        let copyInsteadOfCut = movingVanCopyMode || sample.modifiers.option
        let bounds: DirtyRect
        var mask: [Bool]?

        if movingVanSelectionMode == .lasso && lassoPoints.count >= 3 {
            let minX = Int(floor(lassoPoints.map(\.x).min() ?? start.x))
            let maxX = Int(ceil(lassoPoints.map(\.x).max() ?? sample.x))
            let minY = Int(floor(lassoPoints.map(\.y).min() ?? start.y))
            let maxY = Int(ceil(lassoPoints.map(\.y).max() ?? sample.y))
            bounds = DirtyRect(minX: minX, minY: minY, maxX: maxX + 1, maxY: maxY + 1)
                .clamped(width: committedBuffer.width, height: committedBuffer.height)
            guard bounds.width >= 4, bounds.height >= 4 else {
                clearPreview()
                return
            }
            var polyMask = [Bool](repeating: false, count: bounds.width * bounds.height)
            for ly in 0..<bounds.height {
                for lx in 0..<bounds.width {
                    if MovingVanFloatingSelection.pointInPolygon(
                        x: Double(bounds.minX + lx) + 0.5,
                        y: Double(bounds.minY + ly) + 0.5,
                        polygon: lassoPoints
                    ) {
                        polyMask[ly * bounds.width + lx] = true
                    }
                }
            }
            mask = polyMask
        } else {
            let left = Int(min(start.x, sample.x).rounded())
            let right = Int(max(start.x, sample.x).rounded())
            let top = Int(min(start.y, sample.y).rounded())
            let bottom = Int(max(start.y, sample.y).rounded())
            bounds = DirtyRect(minX: left, minY: top, maxX: right + 1, maxY: bottom + 1)
                .clamped(width: committedBuffer.width, height: committedBuffer.height)
            guard bounds.width >= 4, bounds.height >= 4 else {
                clearPreview()
                return
            }
        }

        snapshotBeforeMovingVan = PixelBuffer(copying: committedBuffer)
        movingVanSourceRect = bounds
        let lifted = PixelBuffer(width: bounds.width, height: bounds.height, fillColor: .clear)
        for ly in 0..<bounds.height {
            for lx in 0..<bounds.width {
                if let mask, !mask[ly * bounds.width + lx] { continue }
                let gx = bounds.minX + lx
                let gy = bounds.minY + ly
                lifted.setPixel(x: lx, y: ly, color: committedBuffer.pixel(x: gx, y: gy))
                if !copyInsteadOfCut {
                    committedBuffer.setPixel(x: gx, y: gy, color: .white)
                }
            }
        }

        let selection = MovingVanFloatingSelection(
            pixels: lifted,
            mask: mask,
            originX: bounds.minX,
            originY: bounds.minY
        )
        floatingSelection = selection
        previewBuffer.fillAll(with: .clear)
        _ = selection.composite(into: previewBuffer, drawBorder: true)
        hasPreviewContent = true
        canvasRevision &+= 1
        previewRevision &+= 1
        onAudioCue?(.truckVroom, 0.85)
    }

    public func commitFloatingSelectionIfNeeded() {
        guard let floating = floatingSelection else { return }
        let destRect = floating.composite(into: committedBuffer, drawBorder: false)
        var dirty = movingVanSourceRect
        dirty.formUnion(destRect)

        if let before = snapshotBeforeMovingVan, !dirty.isEmpty {
            undoStack.recordChange(
                label: "Moving Van",
                dirtyRect: dirty,
                before: before,
                after: committedBuffer
            )
        }
        floatingSelection = nil
        snapshotBeforeMovingVan = nil
        movingVanSourceRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        isDraggingFloatingSelection = false
        clearPreview()
        canvasRevision &+= 1
    }

    /// Cancels an active floating Moving Van selection (e.g. pressing Escape), restoring
    /// the original pre-lift canvas cleanly without recording an Undo step.
    public func cancelFloatingSelection() {
        guard floatingSelection != nil else { return }
        if let before = snapshotBeforeMovingVan {
            committedBuffer = before
        }
        floatingSelection = nil
        snapshotBeforeMovingVan = nil
        movingVanSourceRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        isDraggingFloatingSelection = false
        clearPreview()
        canvasRevision &+= 1
        onAudioCue?(.toolSelect, 0.9)
    }

    /// Discards the currently floating Moving Van selection (e.g. pressing Delete/Backspace)
    /// and records the removal on the Undo stack if pixels were cut from the canvas.
    public func deleteFloatingSelection() {
        guard floatingSelection != nil else { return }
        if let before = snapshotBeforeMovingVan, !movingVanSourceRect.isEmpty, before.bytes != committedBuffer.bytes {
            undoStack.recordChange(
                label: "Delete Selection",
                dirtyRect: movingVanSourceRect,
                before: before,
                after: committedBuffer
            )
        }
        floatingSelection = nil
        snapshotBeforeMovingVan = nil
        movingVanSourceRect = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        isDraggingFloatingSelection = false
        clearPreview()
        canvasRevision &+= 1
        onAudioCue?(.eraserScrub, 1.0)
    }

    /// Returns a standalone PixelBuffer containing the active Moving Van selection (masked)
    /// or the full committed canvas if no selection is floating.
    public func copySelectionOrCanvas() -> PixelBuffer {
        if let floating = floatingSelection {
            let out = PixelBuffer(width: floating.width, height: floating.height, fillColor: .clear)
            for y in 0..<floating.height {
                for x in 0..<floating.width {
                    if let mask = floating.mask, !mask[y * floating.width + x] { continue }
                    out.setPixel(x: x, y: y, color: floating.pixels.pixel(x: x, y: y))
                }
            }
            onAudioCue?(.cameraShutter, 0.85)
            return out
        }
        onAudioCue?(.cameraShutter, 0.85)
        return PixelBuffer(copying: committedBuffer)
    }

    /// Cuts the active Moving Van selection (or full canvas if none floating) and returns its pixels.
    public func cutSelectionOrCanvas() -> PixelBuffer {
        let copied = copySelectionOrCanvas()
        if floatingSelection != nil {
            deleteFloatingSelection()
        } else {
            clearCanvas()
        }
        return copied
    }

    /// Pastes an external or copied PixelBuffer centered onto the canvas as a movable
    /// Moving Van floating selection (fully undoable on drop or cancellable via Escape).
    public func pasteImage(_ image: PixelBuffer) {
        commitFloatingSelectionIfNeeded()
        activeTool = .movingVan
        isTypewriterBoxVisible = false

        let fitted = image.scaledToFit(
            maxWidth: max(32, committedBuffer.width - 24),
            maxHeight: max(32, committedBuffer.height - 24)
        )
        let originX = max(0, (committedBuffer.width - fitted.width) / 2)
        let originY = max(0, (committedBuffer.height - fitted.height) / 2)

        snapshotBeforeMovingVan = PixelBuffer(copying: committedBuffer)
        movingVanSourceRect = DirtyRect(
            minX: originX,
            minY: originY,
            maxX: min(committedBuffer.width, originX + fitted.width),
            maxY: min(committedBuffer.height, originY + fitted.height)
        )
        let selection = MovingVanFloatingSelection(
            pixels: fitted,
            mask: nil,
            originX: originX,
            originY: originY
        )
        floatingSelection = selection
        isDraggingFloatingSelection = false
        previewBuffer.fillAll(with: .clear)
        _ = selection.composite(into: previewBuffer, drawBorder: true)
        hasPreviewContent = true
        previewRevision &+= 1
        lastStatusBanner = "Pasted! Drag to move, click outside to drop, or press Esc to cancel."
        onAudioCue?(.stampThump, 1.0)
    }

    private func renderMovingVanMarqueePreview(to sample: PointerSample) {
        guard let start = strokeStartPoint else { return }
        previewBuffer.fillAll(with: .clear)
        let dashColor = RGBAColor(hex: 0x0066FF)
        if movingVanSelectionMode == .lasso && lassoPoints.count >= 2 {
            var dummy = 0.0
            for i in 1..<lassoPoints.count {
                _ = previewBuffer.drawStrokeSegment(
                    from: lassoPoints[i - 1],
                    to: lassoPoints[i],
                    strokeWidth: 3,
                    color: dashColor,
                    style: .dashed,
                    arcDistance: &dummy
                )
            }
        } else {
            _ = previewBuffer.drawRectangle(
                x0: Int(start.x.rounded()),
                y0: Int(start.y.rounded()),
                x1: Int(sample.x.rounded()),
                y1: Int(sample.y.rounded()),
                borderWidth: 3,
                strokeColor: dashColor,
                fillMode: .outline,
                pattern: nil
            )
        }
        hasPreviewContent = true
        previewRevision &+= 1
    }
}
