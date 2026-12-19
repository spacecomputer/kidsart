import Foundation
import KidsArtCore
import Metal
import ProceduralBrushes

private struct MixerComputeParams {
    var width: UInt32
    var height: UInt32
    var alternate: UInt32
    var seed: UInt32
}

/// GPU-accelerated Metal Compute runner for whole-canvas Electric Mixer passes,
/// with automatic seamless CPU `ElectricMixerEngine` fallback on headless hosts or CPU-only modes.
@MainActor
public final class MetalMixerRunner {
    public static let shared = MetalMixerRunner()

    private let device: (any MTLDevice)?
    private let commandQueue: (any MTLCommandQueue)?
    private let library: (any MTLLibrary)?
    private var pipelineCache: [String: any MTLComputePipelineState] = [:]
    private var cachedSrcTexture: (any MTLTexture)?
    private var cachedDstTexture: (any MTLTexture)?
    private var cachedTexSize: (width: Int, height: Int) = (0, 0)

    public init(device: (any MTLDevice)? = MTLCreateSystemDefaultDevice()) {
        self.device = device
        self.commandQueue = device?.makeCommandQueue()
        if let device {
            self.library = CanvasMetalLibrary.makeLibrary(device: device)
        } else {
            self.library = nil
        }
    }

    public var isGPUAvailable: Bool {
        device != nil && commandQueue != nil && library != nil
    }

    /// Maps GPU-supported Mega-Mixer modes to their Metal compute kernel names.
    public static func kernelName(for mode: ElectricMixerMode) -> String? {
        switch mode {
        case .invert: "mixerInvertKernel"
        case .pixelate: "mixerPixelateKernel"
        case .kaleidoscopeFold: "mixerKaleidoscopeKernel"
        case .swirlVortex: "mixerSwirlKernel"
        case .hallOfMirrors: "mixerHallOfMirrorsKernel"
        case .oceanWave: "mixerOceanWaveKernel"
        case .colorSwitcheroo: "mixerColorSwitcherooKernel"
        case .scrambleTiles, .meltDrip, .raindrops, .snowstorm, .tvStatic:
            nil
        }
    }

    /// Applies a full-canvas Mega-Mixer pass on GPU when supported, falling back transparently to CPU.
    @discardableResult
    public func applyMegaMixer(
        mode: ElectricMixerMode,
        to buffer: PixelBuffer,
        seed: UInt64 = 42,
        alternateVariant: Bool = false
    ) -> DirtyRect {
        if let kernel = Self.kernelName(for: mode),
           runComputeKernel(named: kernel, on: buffer, seed: seed, alternateVariant: alternateVariant) {
            return buffer.fullRect
        }
        return ElectricMixerEngine.apply(
            mode: mode,
            to: buffer,
            seed: seed,
            alternateVariant: alternateVariant
        )
    }

    /// Executes a named Metal compute kernel on `buffer` in place; returns `true` on GPU success.
    @discardableResult
    public func runComputeKernel(
        named functionName: String,
        on buffer: PixelBuffer,
        seed: UInt64 = 42,
        alternateVariant: Bool = false
    ) -> Bool {
        guard let device,
              let commandQueue,
              let pipeline = pipelineState(named: functionName),
              buffer.width > 0, buffer.height > 0 else {
            return false
        }

        let w = buffer.width
        let h = buffer.height

        guard let (srcTex, dstTex) = scratchTextures(device: device, width: w, height: h),
              let cmdBuffer = commandQueue.makeCommandBuffer(),
              let encoder = cmdBuffer.makeComputeCommandEncoder() else {
            return false
        }

        let region = MTLRegionMake2D(0, 0, w, h)
        let bytesPerRow = w * 4
        buffer.bytes.withUnsafeBytes { raw in
            guard let ptr = raw.baseAddress else { return }
            srcTex.replace(region: region, mipmapLevel: 0, withBytes: ptr, bytesPerRow: bytesPerRow)
        }

        var params = MixerComputeParams(
            width: UInt32(w),
            height: UInt32(h),
            alternate: alternateVariant ? 1 : 0,
            seed: UInt32(truncatingIfNeeded: seed)
        )

        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(srcTex, index: 0)
        encoder.setTexture(dstTex, index: 1)
        encoder.setBytes(&params, length: MemoryLayout<MixerComputeParams>.size, index: 0)

        let tgW = min(16, max(1, pipeline.threadExecutionWidth))
        let tgH = min(16, max(1, pipeline.maxTotalThreadsPerThreadgroup / tgW))
        let threadsPerGroup = MTLSize(width: tgW, height: tgH, depth: 1)
        let threadgroups = MTLSize(
            width: (w + tgW - 1) / tgW,
            height: (h + tgH - 1) / tgH,
            depth: 1
        )
        encoder.dispatchThreadgroups(threadgroups, threadsPerThreadgroup: threadsPerGroup)
        encoder.endEncoding()

        cmdBuffer.commit()
        cmdBuffer.waitUntilCompleted()
        guard cmdBuffer.status == .completed else { return false }

        var outputBytes = [UInt8](repeating: 0, count: w * h * 4)
        outputBytes.withUnsafeMutableBytes { raw in
            guard let ptr = raw.baseAddress else { return }
            dstTex.getBytes(ptr, bytesPerRow: bytesPerRow, from: region, mipmapLevel: 0)
        }
        buffer.writeTile(x: 0, y: 0, tileWidth: w, tileHeight: h, data: outputBytes)
        return true
    }

    private func scratchTextures(
        device: any MTLDevice,
        width: Int,
        height: Int
    ) -> (any MTLTexture, any MTLTexture)? {
        if cachedTexSize.width == width,
           cachedTexSize.height == height,
           let src = cachedSrcTexture,
           let dst = cachedDstTexture {
            return (src, dst)
        }
        let srcDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        srcDesc.usage = [.shaderRead]
        srcDesc.storageMode = .shared

        let dstDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        dstDesc.usage = [.shaderWrite]
        dstDesc.storageMode = .shared

        guard let src = device.makeTexture(descriptor: srcDesc),
              let dst = device.makeTexture(descriptor: dstDesc) else {
            return nil
        }
        cachedSrcTexture = src
        cachedDstTexture = dst
        cachedTexSize = (width, height)
        return (src, dst)
    }

    private func pipelineState(named functionName: String) -> (any MTLComputePipelineState)? {
        if let cached = pipelineCache[functionName] {
            return cached
        }
        guard let device,
              let library,
              let fn = library.makeFunction(name: functionName),
              let state = try? device.makeComputePipelineState(function: fn) else {
            return nil
        }
        pipelineCache[functionName] = state
        return state
    }
}
