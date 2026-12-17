import CoreGraphics
import Foundation
import KidsArtCore
import ProceduralBrushes

/// Milestone 2 extensions: Talking Alphabet, Typewriter text boxes, and Backgrounds / Coloring Pages.
extension CanvasSession {
    func handleTalkingTextPointerDown(at sample: PointerSample) {
        switch textToolMode {
        case .talkingAlphabet:
            let tier = StampSizeTier.resolved(base: activeStampSize, modifiers: sample.modifiers)
            let fontSize = CGFloat(tier.pixelSize) * 1.1
            let pattern: Pattern16x16? = textUsePatternFill ? activePattern : nil
            let dirty = TextRasterizer.render(
                text: activeAlphabetGlyph,
                fontPreset: activeTextFont,
                fontSize: fontSize,
                color: activeColor,
                pattern: pattern,
                centeredAt: Int(sample.x.rounded()),
                cy: Int(sample.y.rounded()),
                into: committedBuffer
            )
            activeStrokeDirtyRect.formUnion(dirty)
            if let before = snapshotBeforeStroke, !activeStrokeDirtyRect.isEmpty {
                undoStack.recordChange(
                    label: "Alphabet: \(activeAlphabetGlyph)",
                    dirtyRect: activeStrokeDirtyRect,
                    before: before,
                    after: committedBuffer
                )
            }
            snapshotBeforeStroke = nil
            strokeStartPoint = nil
            lastPointerPoint = nil
            canvasRevision &+= 1
            onAudioCue?(.stampThump, 0.9)
            onSpeakText?(activeAlphabetGlyph, activeVoicePreset)

        case .typewriter:
            typewriterAnchorX = sample.x
            typewriterAnchorY = sample.y
            isTypewriterBoxVisible = true
            snapshotBeforeStroke = nil
            strokeStartPoint = nil
            lastPointerPoint = nil
            onAudioCue?(.typewriterClack, 1.0)
        }
    }

    /// Commits typed Typewriter text onto the committed canvas at the active anchor with Undo Guy support.
    public func commitTypewriterText(_ text: String? = nil) {
        let content = (text ?? typewriterDraftText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else {
            isTypewriterBoxVisible = false
            return
        }

        commitFloatingSelectionIfNeeded()
        let before = PixelBuffer(copying: committedBuffer)
        let pattern: Pattern16x16? = textUsePatternFill ? activePattern : nil
        let dirty = TextRasterizer.render(
            text: content,
            fontPreset: activeTextFont,
            fontSize: CGFloat(typewriterFontSize),
            color: activeColor,
            pattern: pattern,
            centeredAt: Int(typewriterAnchorX.rounded()),
            cy: Int(typewriterAnchorY.rounded()),
            into: committedBuffer
        )

        if !dirty.isEmpty {
            undoStack.recordChange(
                label: "Typewriter Text",
                dirtyRect: dirty,
                before: before,
                after: committedBuffer
            )
        }

        isTypewriterBoxVisible = false
        typewriterDraftText = ""
        canvasRevision &+= 1
        onAudioCue?(.typewriterClack, 1.0)
        onSpeakText?(content, activeVoicePreset)
    }

    /// Applies a Coloring Book page or Stampscape backdrop with full Undo Guy support.
    public func applyBackground(_ scene: BackgroundSceneID) {
        commitFloatingSelectionIfNeeded()
        let before = PixelBuffer(copying: committedBuffer)
        let generated = BackgroundGenerator.generate(
            scene,
            width: committedBuffer.width,
            height: committedBuffer.height
        )
        committedBuffer = generated
        undoStack.recordChange(
            label: "Background: \(scene.displayName)",
            dirtyRect: committedBuffer.fullRect,
            before: before,
            after: committedBuffer
        )
        canvasRevision &+= 1
        lastStatusBanner = scene.category == .coloringPages
            ? "Coloring Page: \(scene.displayName) — Grab the Paint Can to fill!"
            : "Stampscape: \(scene.displayName) — Ready for Rubber Stamps!"
        onAudioCue?(.backgroundChime, 1.0)
    }
}
