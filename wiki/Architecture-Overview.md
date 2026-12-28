# Architecture Overview

KidsArt is a zero-dependency **Swift 6.2** workspace built exclusively on Apple system frameworks (`SwiftUI`, `AppKit`, `Metal`, `MetalKit`, `AVFoundation`, `Accelerate`, `ImageIO`, `CoreGraphics`, `CoreText`) with strict concurrency (`SWIFT_STRICT_CONCURRENCY = complete`).

For the full deep-dive technical specification, see [`docs/ARCHITECTURE.md`](https://github.com/spacecomputer/kidsart/blob/main/docs/ARCHITECTURE.md).

---

## 7 Local Swift Packages (`Package.swift`)

```text
KidsArtApp (App/KidsArtApp.swift) & Xcode/KidsArt.xcodeproj
 └── KidsArtUI          SwiftUI chrome (Modern + Retro 1991), MTKView bridge, Studio views, custom NSCursors
      ├── CanvasEngine   CanvasSession (@Observable), 64x64 LZ4 Undo stack, Metal compute runner, bundle codecs
      ├── StudioTimeline Moopies, Stampimator, Digital Puppets, SlideShow, Wacky TV, GIF & H.264/AAC MP4 exporter
      ├── AudioEngine    AVAudioEngine 8-voice pool, AVAudioUnitTimePitch, procedural SFX + 11 kHz Lo-Fi, AVSpeech
      ├── ProceduralBrushes  16 Wacky Brushes, 12 Electric Mixers (CPU fallback), Coloring Pages & Stampscapes
      ├── StampKit       42 clean-room 32x32 built-in stamps + persistent My Stamps store
      └── KidsArtCore    PixelBuffer (RGBA8), RGBAColor, 6 ColorPalettes, 16x16 Patterns, WAV codec, shared models
```

---

## Key Engineering Highlights

- **Hybrid SwiftUI + AppKit `MTKView` Canvas:** `MetalCanvasView` (`Packages/KidsArtUI/Sources/MetalCanvasView.swift`) bridges low-latency coalesced AppKit mouse/pressure events directly into `CanvasSession` while presenting committed + live-preview RGBA8 textures at up to 120Hz ProMotion (with toggleable bilinear or nearest-neighbor fragment sampling).
- **GPU Metal Compute Mixers (`CanvasShaders.metal` + `MetalMixerRunner`):** 7 full-canvas Mega-Mixer modes run via `MTLComputePipelineState` using cached reusable scratch textures, with automatic seamless CPU fallback on headless hosts verified to `<= 1/255` channel parity.
- **64×64 LZ4 Tile-Diff Undo Stack (`UndoHistory.swift`):** Every stroke, fill, mixer, or Big Eraser records only changed 64×64 pixel tiles compressed via Apple `Compression` (`COMPRESSION_LZ4`), keeping 40-step history instantaneous and memory-bounded.
- **Zero External Dependencies:** `git clone` → `swift test` works immediately offline with zero CocoaPods, Carthage, or third-party SPM packages.
