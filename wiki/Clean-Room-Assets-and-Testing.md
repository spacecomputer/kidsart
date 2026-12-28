# Clean-Room Assets & Testing Guide

---

## Strict Clean-Room Rule

KidsArt is an **independent, 100% clean-room open-source tribute**. Every pull request must uphold these rules:
- **Never copy, extract, trace, or decompile** copyrighted artwork, stamps, fonts, audio clips, or code from commercial *Kid Pix* releases or other proprietary software.
- **Original or CC0 / MIT Only:** All new Rubber Stamps, Patterns, Coloring Pages, Stampscapes, Hidden Pictures, pixel icons, and SFX must be original community creations or verified CC0 / MIT assets.
- **Zero Network Calls:** PRs introducing analytics, telemetry, remote update checks, or third-party tracking SDKs will not be accepted.

---

## Contributing Clean-Room Artwork & Audio

- **32×32 Rubber Stamps (`Packages/StampKit/Sources/`):** Built-in stamps are defined procedurally in Swift using clean palette legends so they require zero binary bloat and render crisp at `1×`, `2×`, `3×`, and `5×`.
- **16×16 Tileable Patterns (`Packages/KidsArtCore/Sources/ColorPalette.swift`):** 16 rows of `UInt16` bitmasks (`1` = foreground, `0` = background).
- **Coloring Pages & Stampscapes (`Packages/ProceduralBrushes/Sources/BackgroundArtGenerator.swift`):** Coloring Pages must enclose regions with crisp solid black lines on pure white so the Paint Can flood-fill stays neatly inside each region!
- **Procedural Sound Effects (`Packages/AudioEngine/Sources/SoundSynthesizer.swift`):** Pure Swift PCM synthesis (`44.1 kHz` float mono, strictly clamped within `[-0.95, 0.95]` so nothing ever clips—tested automatically across every `AudioCueID`!).

---

## Running the 124-Test Suite

```bash
swift test
```

All 6 test suites must pass with **zero compiler warnings**:
- `KidsArtCoreTests` (20 tests) — `PixelBuffer`, palettes, patterns, Sobel Coloring Page, Retro skin types, WAV codec
- `ProceduralBrushesTests` (15 tests) — 16 Wacky Brushes, 12 Electric Mixers, golden-hash determinism
- `StampKitTests` (7 tests) — 42 stamps, persistence, auto-cropping, editing/deletion
- `CanvasEngineTests` (52 tests) — Flood fill, 100-step LZ4 Undo/Redo stress, GPU-vs-CPU Metal parity, Moving Van, `.kidart`/`.kidstamp` codecs, cold-launch URLs
- `StudioTimelineTests` (18 tests) — Moopies, Stampimator, Digital Puppets, SlideShow, `.kidshow`, GIF & H.264/AAC MP4 export
- `AudioEngineTests` (12 tests) — Every `AudioCueID` non-clipping check, pitch modulation, `vDSP` Sound Art, Lo-Fi 11 kHz quantization
