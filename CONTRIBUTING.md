# Contributing to KidsArt

Thank you for helping build a free, open-source, joyful native macOS creative studio for kids, families, and classrooms!

## Core Rules (Non-Negotiable)

1. **100% Clean-Room Only:** Never copy, extract, decompile, or bundle proprietary artwork, stamps, audio, fonts, or code from commercial *Kid Pix* releases. All code, stamps, coloring pages, shaders, and sound effects must be original works or compatible MIT / CC0-1.0 contributions.
2. **100% Offline & Child-Safe:** Never add analytics, telemetry, ads, account logins, or network calls.
3. **Zero Compiler Warnings & Swift 6 Strict Concurrency:** Every PR must pass `swift test` and `./Scripts/build_app.sh debug` cleanly with zero warnings.

## Quick Local Workflow

```bash
# Run all unit & integration tests across all 6 Swift packages
swift test

# Build a native macOS KidsArt.app bundle (with AppIcon.icns & Info.plist)
./Scripts/build_app.sh debug
open build/KidsArt.app

# Build an optimized release DMG installer
./Scripts/package_dmg.sh
```

## Great Ways to Contribute

* **Add a Wacky Brush:** Extend `WackyBrushID` in `Packages/KidsArtCore/Sources/Milestone1Types.swift`, implement deterministic drawing in `Packages/ProceduralBrushes/Sources/WackyBrushEngine.swift`, and verify it passes `ProceduralBrushesTests`.
* **Add an Electric Mixer Mode:** Extend `ElectricMixerMode` and add a Mega/Mini transform in `ElectricMixerEngine.swift`.
* **Add Original 32×32 Stamps or Coloring Pages:** Add clean-room pixel stamps in `Packages/StampKit/Sources/StampLibrary.swift` or closed-outline Coloring Pages in `Packages/ProceduralBrushes/Sources/BackgroundGenerator.swift` (ensure Paint Can flood-fill containment passes in `ProceduralBrushesTests`).
* **Add Sound Packs or Localization:** Contribute synthesized or CC0 foley SFX in `Packages/AudioEngine/` or localize prompts in `IdeaPrompts`.
