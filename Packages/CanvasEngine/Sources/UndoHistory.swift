import Compression
import Foundation
import KidsArtCore

public struct TileCoord: Hashable, Sendable {
    public let tx: Int
    public let ty: Int

    public init(tx: Int, ty: Int) {
        self.tx = tx
        self.ty = ty
    }
}

private struct TileDiff: Sendable {
    let coord: TileCoord
    let originX: Int
    let originY: Int
    let width: Int
    let height: Int
    let beforeCompressed: Data
    let afterCompressed: Data
}

public struct UndoHistoryEntry: Identifiable, Equatable, Sendable {
    /// 0 = initial state before recorded frames; 1...N = after step N.
    public let stepIndex: Int
    public let label: String
    public let isCurrent: Bool
    public let isRedo: Bool

    public var id: Int { stepIndex }

    public init(stepIndex: Int, label: String, isCurrent: Bool, isRedo: Bool) {
        self.stepIndex = stepIndex
        self.label = label
        self.isCurrent = isCurrent
        self.isRedo = isRedo
    }
}

private struct UndoFrame: Sendable {
    let label: String
    let tileDiffs: [TileDiff]
}

/// Memory-efficient 64x64 LZ4-compressed tile delta Undo/Redo stack for Undo Guy.
public final class TileDeltaUndoStack {
    public let tileSize: Int
    public let maxSteps: Int
    private var undoFrames: [UndoFrame] = []
    private var redoFrames: [UndoFrame] = []
    private var didTrimHistory: Bool = false

    public init(
        tileSize: Int = CanvasConstants.undoTileSize,
        maxSteps: Int = CanvasConstants.maxUndoSteps
    ) {
        self.tileSize = tileSize
        self.maxSteps = maxSteps
    }

    public var canUndo: Bool { !undoFrames.isEmpty }
    public var canRedo: Bool { !redoFrames.isEmpty }
    public var undoCount: Int { undoFrames.count }
    public var redoCount: Int { redoFrames.count }

    /// Ordered history timeline from step 0 ("Starting Canvas" or "Earlier State") through all undoable/redoable actions.
    public var historyEntries: [UndoHistoryEntry] {
        var list: [UndoHistoryEntry] = [
            UndoHistoryEntry(
                stepIndex: 0,
                label: didTrimHistory ? "Earlier State (oldest kept)" : "Starting Canvas",
                isCurrent: undoFrames.isEmpty,
                isRedo: false
            )
        ]
        for (idx, frame) in undoFrames.enumerated() {
            list.append(
                UndoHistoryEntry(
                    stepIndex: idx + 1,
                    label: frame.label,
                    isCurrent: idx == undoFrames.count - 1,
                    isRedo: false
                )
            )
        }
        for (offset, frame) in redoFrames.reversed().enumerated() {
            list.append(
                UndoHistoryEntry(
                    stepIndex: undoFrames.count + offset + 1,
                    label: frame.label,
                    isCurrent: false,
                    isRedo: true
                )
            )
        }
        return list
    }

    public func clear() {
        undoFrames.removeAll()
        redoFrames.removeAll()
        didTrimHistory = false
    }

    /// Captures all 64x64 tiles intersecting `dirtyRect` between `before` and `after` snapshots.
    public func recordChange(
        label: String,
        dirtyRect: DirtyRect,
        before: PixelBuffer,
        after: PixelBuffer
    ) {
        let clamped = dirtyRect.clamped(width: before.width, height: before.height)
        guard !clamped.isEmpty else { return }

        let minTX = clamped.minX / tileSize
        let maxTX = (clamped.maxX - 1) / tileSize
        let minTY = clamped.minY / tileSize
        let maxTY = (clamped.maxY - 1) / tileSize

        var diffs: [TileDiff] = []
        for ty in minTY...maxTY {
            for tx in minTX...maxTX {
                let ox = tx * tileSize
                let oy = ty * tileSize
                let tw = min(tileSize, before.width - ox)
                let th = min(tileSize, before.height - oy)
                let beforeTile = before.extractTile(x: ox, y: oy, tileWidth: tw, tileHeight: th)
                let afterTile = after.extractTile(x: ox, y: oy, tileWidth: tw, tileHeight: th)
                if beforeTile == afterTile { continue }

                let beforeData = Self.compressLZ4(beforeTile)
                let afterData = Self.compressLZ4(afterTile)
                diffs.append(
                    TileDiff(
                        coord: TileCoord(tx: tx, ty: ty),
                        originX: ox,
                        originY: oy,
                        width: tw,
                        height: th,
                        beforeCompressed: beforeData,
                        afterCompressed: afterData
                    )
                )
            }
        }

        guard !diffs.isEmpty else { return }
        undoFrames.append(UndoFrame(label: label, tileDiffs: diffs))
        if undoFrames.count > maxSteps {
            undoFrames.removeFirst(undoFrames.count - maxSteps)
            didTrimHistory = true
        }
        redoFrames.removeAll()
    }

    @discardableResult
    public func undo(into buffer: PixelBuffer) -> DirtyRect? {
        guard let frame = undoFrames.popLast() else { return nil }
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        for diff in frame.tileDiffs {
            let uncompressedCount = diff.width * diff.height * 4
            let tileBytes = Self.decompressLZ4(diff.beforeCompressed, expectedSize: uncompressedCount)
            buffer.writeTile(
                x: diff.originX,
                y: diff.originY,
                tileWidth: diff.width,
                tileHeight: diff.height,
                data: tileBytes
            )
            dirty.formUnion(
                DirtyRect(
                    minX: diff.originX,
                    minY: diff.originY,
                    maxX: diff.originX + diff.width,
                    maxY: diff.originY + diff.height
                )
            )
        }
        redoFrames.append(frame)
        return dirty
    }

    @discardableResult
    public func redo(into buffer: PixelBuffer) -> DirtyRect? {
        guard let frame = redoFrames.popLast() else { return nil }
        var dirty = DirtyRect(minX: 0, minY: 0, maxX: 0, maxY: 0)
        for diff in frame.tileDiffs {
            let uncompressedCount = diff.width * diff.height * 4
            let tileBytes = Self.decompressLZ4(diff.afterCompressed, expectedSize: uncompressedCount)
            buffer.writeTile(
                x: diff.originX,
                y: diff.originY,
                tileWidth: diff.width,
                tileHeight: diff.height,
                data: tileBytes
            )
            dirty.formUnion(
                DirtyRect(
                    minX: diff.originX,
                    minY: diff.originY,
                    maxX: diff.originX + diff.width,
                    maxY: diff.originY + diff.height
                )
            )
        }
        undoFrames.append(frame)
        return dirty
    }

    private static func compressLZ4(_ bytes: [UInt8]) -> Data {
        let srcCount = bytes.count
        let dstCapacity = max(64, srcCount + 64)
        var dst = [UInt8](repeating: 0, count: dstCapacity)
        let compressedSize = bytes.withUnsafeBytes { srcPtr -> Int in
            dst.withUnsafeMutableBytes { dstPtr in
                guard let srcBase = srcPtr.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let dstBase = dstPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                    return 0
                }
                return compression_encode_buffer(
                    dstBase,
                    dstCapacity,
                    srcBase,
                    srcCount,
                    nil,
                    COMPRESSION_LZ4
                )
            }
        }
        if compressedSize > 0 && compressedSize < srcCount {
            // Prefix 1 = LZ4 compressed
            var result = Data([1])
            result.append(contentsOf: dst.prefix(compressedSize))
            return result
        } else {
            // Prefix 0 = raw fallback if incompressible
            var result = Data([0])
            result.append(contentsOf: bytes)
            return result
        }
    }

    private static func decompressLZ4(_ data: Data, expectedSize: Int) -> [UInt8] {
        guard let flag = data.first else { return [UInt8](repeating: 0, count: expectedSize) }
        let payload = data.dropFirst()
        if flag == 0 {
            return Array(payload)
        }
        var dst = [UInt8](repeating: 0, count: expectedSize)
        let decodedSize = payload.withUnsafeBytes { srcPtr -> Int in
            dst.withUnsafeMutableBytes { dstPtr in
                guard let srcBase = srcPtr.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let dstBase = dstPtr.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                    return 0
                }
                return compression_decode_buffer(
                    dstBase,
                    expectedSize,
                    srcBase,
                    payload.count,
                    nil,
                    COMPRESSION_LZ4
                )
            }
        }
        if decodedSize == expectedSize {
            return dst
        }
        return [UInt8](repeating: 0, count: expectedSize)
    }
}
