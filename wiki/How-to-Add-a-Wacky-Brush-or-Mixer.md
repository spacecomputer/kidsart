# How to Add a Wacky Brush or Electric Mixer

Adding a new procedural **Wacky Brush** or **Electric Mixer** is one of the best *Good First Issues* in KidsArt! Everything is self-contained, deterministic, and backed by fast Swift Testing snapshot tests.

---

## Adding a New Wacky Brush (5 Steps)

1. **Add the enum case** in [`Packages/KidsArtCore/Sources/Milestone1Types.swift`](https://github.com/spacecomputer/kidsart/blob/main/Packages/KidsArtCore/Sources/Milestone1Types.swift) under `WackyBrushID`:
   - Add `displayName`, `systemSymbolName`, and map `audioCueID` to one of the 8 bespoke brush sound families (or add a new procedural synth in `SoundSynthesizer.swift`).
2. **Implement deterministic drawing math** in [`Packages/ProceduralBrushes/Sources/WackyBrushEngine.swift`](https://github.com/spacecomputer/kidsart/blob/main/Packages/ProceduralBrushes/Sources/WackyBrushEngine.swift):
   - Use the stroke's seeded PRNG (`nextRandom()`) rather than global `Int.random` so golden-hash tests remain 100% deterministic across runs!
   - Honor `rainbowMode` (`⌥ Option`) by shifting color via `RGBAColor.fromHue(...)`.
   - Return the tight `DirtyRect` covering all modified pixels so the 64×64 LZ4 Undo stack stays fast.
3. **UI Updates Automatically:** Both `BottomOptionsTray` (Modern) and `RetroBottomOptionsStrip` (Retro 1991) iterate `WackyBrushID.allCases`, so your new brush appears automatically in both skins!
4. **Add a Deterministic Test** in [`Tests/ProceduralBrushesTests/ProceduralBrushesTests.swift`](https://github.com/spacecomputer/kidsart/blob/main/Tests/ProceduralBrushesTests/ProceduralBrushesTests.swift) verifying pixels change, stay in-bounds, and produce a repeatable FNV-1a hash.
5. **Run `swift test`** and verify **0 compiler warnings**!

---

## Adding a New Electric Mixer (CPU + Optional Metal Compute Kernel)

1. **Register the mode** in `ElectricMixerMode` (`Packages/KidsArtCore/Sources/Milestone1Types.swift`), including its `alternateDisplayName` for `⌥ Option` mode.
2. **Implement the CPU reference pass** in [`Packages/ProceduralBrushes/Sources/ElectricMixerEngine.swift`](https://github.com/spacecomputer/kidsart/blob/main/Packages/ProceduralBrushes/Sources/ElectricMixerEngine.swift) (supporting both `alternateVariant == false` and `true`).
3. *(Optional GPU Acceleration)* Add a compute kernel to [`Packages/CanvasEngine/Sources/Shaders/CanvasShaders.metal`](https://github.com/spacecomputer/kidsart/blob/main/Packages/CanvasEngine/Sources/Shaders/CanvasShaders.metal) and map it in `MetalMixerRunner.kernelName(for:)`.
4. **Verify GPU-vs-CPU Parity (`<= 1/255`):** Add your mode to `v200PreLaunchGPUvsCPUParityAndTextureCache` in [`Tests/CanvasEngineTests/CanvasEngineTests.swift`](https://github.com/spacecomputer/kidsart/blob/main/Tests/CanvasEngineTests/CanvasEngineTests.swift).
