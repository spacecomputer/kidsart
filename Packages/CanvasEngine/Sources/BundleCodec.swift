import CoreGraphics
import CoreText
import Foundation
import KidsArtCore
import ProceduralBrushes

public enum KidsArtBundleError: Error, LocalizedError {
    case invalidBundleStructure
    case encodingFailed
    case decodingFailed

    public var errorDescription: String? {
        switch self {
        case .invalidBundleStructure: "The selected .kidart bundle is missing required files."
        case .encodingFailed: "Failed to encode artwork into a .kidart bundle."
        case .decodingFailed: "Failed to read canvas image data from the .kidart bundle."
        }
    }
}

/// Reads and writes `.kidart` directory bundles (`manifest.json`, `canvas.png`, and optional `audio/voice_note.wav`).
public enum KidsArtBundleCodec {
    public static let fileExtension = "kidart"
    public static let manifestFilename = "manifest.json"
    public static let canvasFilename = "canvas.png"
    public static let audioDirName = "audio"
    public static let voiceNoteFilename = "voice_note.wav"
    public static let quickLookDirName = "QuickLook"
    public static let quickLookThumbnailFilename = "Thumbnail.png"

    public static func makeFileWrapper(
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil
    ) throws -> FileWrapper {
        var updatedManifest = manifest
        updatedManifest.width = buffer.width
        updatedManifest.height = buffer.height
        updatedManifest.updatedAt = Date()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let manifestData = try encoder.encode(updatedManifest)

        guard let pngData = buffer.pngData() else {
            throw KidsArtBundleError.encodingFailed
        }

        let root = FileWrapper(directoryWithFileWrappers: [:])
        let manifestWrapper = FileWrapper(regularFileWithContents: manifestData)
        manifestWrapper.preferredFilename = manifestFilename
        let canvasWrapper = FileWrapper(regularFileWithContents: pngData)
        canvasWrapper.preferredFilename = canvasFilename

        root.addFileWrapper(manifestWrapper)
        root.addFileWrapper(canvasWrapper)

        if let voiceNoteWAV, !voiceNoteWAV.isEmpty {
            let wavWrapper = FileWrapper(regularFileWithContents: voiceNoteWAV)
            wavWrapper.preferredFilename = voiceNoteFilename
            let audioDir = FileWrapper(directoryWithFileWrappers: [voiceNoteFilename: wavWrapper])
            audioDir.preferredFilename = audioDirName
            root.addFileWrapper(audioDir)
        }

        if let thumbData = buffer.thumbnailPNGData(maxDimension: 512) {
            let thumbWrapper = FileWrapper(regularFileWithContents: thumbData)
            thumbWrapper.preferredFilename = quickLookThumbnailFilename
            let qlDir = FileWrapper(directoryWithFileWrappers: [quickLookThumbnailFilename: thumbWrapper])
            qlDir.preferredFilename = quickLookDirName
            root.addFileWrapper(qlDir)
        }
        return root
    }

    public static func writeBundle(
        to url: URL,
        buffer: PixelBuffer,
        manifest: KidsArtManifest,
        voiceNoteWAV: Data? = nil
    ) throws {
        let wrapper = try makeFileWrapper(buffer: buffer, manifest: manifest, voiceNoteWAV: voiceNoteWAV)
        try wrapper.write(to: url, options: [.atomic, .withNameUpdating], originalContentsURL: nil)
    }

    public static func readBundle(from url: URL) throws -> (PixelBuffer, KidsArtManifest) {
        let (buf, manifest, _) = try readBundleWithAudio(from: url)
        return (buf, manifest)
    }

    public static func readBundleWithAudio(from url: URL) throws -> (PixelBuffer, KidsArtManifest, Data?) {
        let manifestURL = url.appendingPathComponent(manifestFilename)
        let canvasURL = url.appendingPathComponent(canvasFilename)

        guard FileManager.default.fileExists(atPath: canvasURL.path) else {
            throw KidsArtBundleError.invalidBundleStructure
        }

        let pngData = try Data(contentsOf: canvasURL)
        guard let buffer = PixelBuffer.fromPNGData(pngData) else {
            throw KidsArtBundleError.decodingFailed
        }

        let manifest: KidsArtManifest
        if FileManager.default.fileExists(atPath: manifestURL.path) {
            let data = try Data(contentsOf: manifestURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            manifest = try decoder.decode(KidsArtManifest.self, from: data)
        } else {
            manifest = KidsArtManifest(width: buffer.width, height: buffer.height)
        }

        let voiceURL = url
            .appendingPathComponent(audioDirName, isDirectory: true)
            .appendingPathComponent(voiceNoteFilename)
        let voiceNoteWAV = FileManager.default.fileExists(atPath: voiceURL.path)
            ? (try? Data(contentsOf: voiceURL))
            : nil

        return (buffer, manifest, voiceNoteWAV)
    }

    /// Exports a multi-page US Letter Landscape printable Coloring Book Pack PDF (cover + all coloring pages).
    /// Writes atomically via a temporary PDF file and ensures parent directories exist.
    public static func exportColoringBookPackPDF(
        scenes: [BackgroundSceneID] = BackgroundSceneID.scenes(in: .coloringPages),
        bookTitle: String = "KidsArt Coloring Book",
        to url: URL,
        pageSize: CGSize = CGSize(width: 792, height: 612)
    ) throws {
        guard !scenes.isEmpty else {
            throw KidsArtBundleError.encodingFailed
        }

        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)

        let tempURL = fm.temporaryDirectory
            .appendingPathComponent("KidsArtColoringBook-\(UUID().uuidString).pdf")
        defer { try? fm.removeItem(at: tempURL) }

        var mediaBox = CGRect(origin: .zero, size: pageSize)
        guard let ctx = CGContext(tempURL as CFURL, mediaBox: &mediaBox, nil) else {
            throw KidsArtBundleError.encodingFailed
        }

        let margin: CGFloat = 36

        // Page 1: Classroom Cover Page
        ctx.beginPDFPage(nil)
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(mediaBox)

        // Playful double border frame
        ctx.setStrokeColor(CGColor(red: 0.12, green: 0.12, blue: 0.16, alpha: 1))
        ctx.setLineWidth(4)
        ctx.stroke(mediaBox.insetBy(dx: margin, dy: margin))
        ctx.setLineWidth(1.5)
        ctx.stroke(mediaBox.insetBy(dx: margin + 10, dy: margin + 10))

        drawCenteredPDFText(
            bookTitle,
            fontName: "MarkerFelt-Wide",
            fontSize: 48,
            y: pageSize.height * 0.62,
            pageWidth: pageSize.width,
            in: ctx
        )
        drawCenteredPDFText(
            "\(scenes.count) Printable Coloring Pages • Made with KidsArt",
            fontName: "Helvetica-Bold",
            fontSize: 18,
            y: pageSize.height * 0.50,
            pageWidth: pageSize.width,
            in: ctx
        )
        drawCenteredPDFText(
            "Artist Name: ______________________________________",
            fontName: "Helvetica",
            fontSize: 20,
            y: pageSize.height * 0.28,
            pageWidth: pageSize.width,
            in: ctx
        )
        ctx.endPDFPage()

        // Pages 2..N: Crisp 1200x900 coloring pages fitted neatly inside printable margins
        for (idx, scene) in scenes.enumerated() {
            let buf = BackgroundGenerator.generate(scene, width: 1200, height: 900)
            guard let cgImage = buf.makeCGImage() else {
                throw KidsArtBundleError.encodingFailed
            }

            ctx.beginPDFPage(nil)
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            ctx.fill(mediaBox)

            let headerY = pageSize.height - margin - 18
            drawCenteredPDFText(
                "\(idx + 1). \(scene.displayName)",
                fontName: "Helvetica-Bold",
                fontSize: 16,
                y: headerY,
                pageWidth: pageSize.width,
                in: ctx
            )

            let availRect = CGRect(
                x: margin,
                y: margin,
                width: pageSize.width - margin * 2,
                height: pageSize.height - margin * 2 - 28
            )
            let aspect = CGFloat(buf.width) / CGFloat(buf.height)
            let fitW = min(availRect.width, availRect.height * aspect)
            let fitH = fitW / aspect
            let drawRect = CGRect(
                x: availRect.midX - fitW / 2,
                y: availRect.midY - fitH / 2,
                width: fitW,
                height: fitH
            )
            ctx.draw(cgImage, in: drawRect)
            ctx.setStrokeColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
            ctx.setLineWidth(2)
            ctx.stroke(drawRect)
            ctx.endPDFPage()
        }

        ctx.closePDF()

        if fm.fileExists(atPath: url.path) {
            _ = try fm.replaceItemAt(url, withItemAt: tempURL)
        } else {
            try fm.moveItem(at: tempURL, to: url)
        }
    }

    private static func drawCenteredPDFText(
        _ text: String,
        fontName: String,
        fontSize: CGFloat,
        y: CGFloat,
        pageWidth: CGFloat,
        in ctx: CGContext
    ) {
        let font = CTFontCreateWithName(fontName as CFString, fontSize, nil)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: CGColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1)
        ]
        guard let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary) else {
            return
        }
        let line = CTLineCreateWithAttributedString(attrStr)
        let lineBounds = CTLineGetBoundsWithOptions(line, [])
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: (pageWidth - lineBounds.width) / 2, y: y)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
