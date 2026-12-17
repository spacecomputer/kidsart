# Post-Milestone 1 Engineering Audit & Milestone 2 Preparation Plan

> **Audit Date:** December 2026 | **Build Target:** macOS 15+ / macOS 27 (Swift 6.2+ / Swift 6.4.2)  
> **Scope:** Full codebase audit after completing Milestone 0 (`v0.1.0-alpha`) and Milestone 1 (`v0.2.0-beta`), cleanup/refactoring performed, and technical blueprint for **Milestone 2 (`v0.3.0-rc`)**.

---

## 1. Codebase Health & Audit Findings

### 1.1 Architecture & Compiler Verification
* **Clean Acyclic Package Graph:**
  `KidsArtCore` → (`ProceduralBrushes`, `StampKit`, `AudioEngine`) → `CanvasEngine` → `KidsArtUI` → `KidsArtApp`
* **Strict Concurrency & Warnings:** `swift build --build-tests` compiles cleanly under Swift 6 strict concurrency with **zero compiler warnings**.
* **Clean-Room Compliance:** 100% original code, procedural brushes, 32×32 pixel stamps, hidden picture generators, and synthesized PCM audio buffers—zero third-party or proprietary *Kid Pix* assets.

### 1.2 Issues Found & Fixed During Audit

| # | Severity | Location | Finding | Resolution |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **High** | `CanvasEngine/MovingVanSelection.swift` | `pointInPolygon` used `max(0.00001, yj - yi)`, clamping negative edge deltas to `+0.00001` and breaking ray-casting on half of every lasso polygon. | Replaced with exact even-odd ray-casting `(xj - xi) * (y - yi) / (yj - yi) + xi` (safe because `(yi > y) != (yj > y)` guarantees `yi != yj`) + added CW/CCW Lasso regression test. |
| **2** | **Medium** | `StampKit/StampLibrary.swift` & `KidsArtCore/PixelBuffer.swift` | `"moon"` (*Crescent Moon*) rendered as a full yellow circle because `PixelBuffer.setPixel` ignores `a == 0` and the cutout loop was a no-op. | Added `clearPixel(x:y:)` and `clearDisc(cx:cy:radius:)` to `PixelBuffer`, updated `"moon"` to carve a real transparent crescent, and added an automated regression test. |
| **3** | **Medium** | `CanvasEngine/CanvasSession+MovingVan.swift` | `commitFloatingSelectionIfNeeded()` passed `committedBuffer.fullRect` to `undoStack.recordChange(...)`, scanning all ~500 tiles on every move. | Tracked `movingVanSourceRect` and passed the exact `source ∪ destination` dirty rect to tile-diff Undo Guy. |
| **4** | **Medium** | `KidsArtUI/MetalCanvasView.swift` | `resetCursorRects()` left Milestone 1 tools (`wackyBrush`, `electricMixer`, `movingVan`, `rubberStamp`) with default `.arrow` cursor. | Mapped drawing/stamping tools to `.crosshair` and active Moving Van floating selections to `.openHand`. |
| **5** | **Medium** | `KidsArtCore/PixelBuffer.swift` | `makeCGImage()` declared `CGImageAlphaInfo.premultipliedLast` while `PixelBuffer` stores straight RGBA8. | Switched `makeCGImage()` to `CGImageAlphaInfo.last` so transparent stamps/buffers encode accurately. |
| **6** | **Low** | `KidsArtCore/ToolTypes.swift`, `KidsArtUI/LeftToolDock.swift` | Stale property name `ToolID.isAvailableInMilestone0` remained after Milestone 1 shipped. | Renamed cleanly to `ToolID.isImplemented` across core, UI, and tests. |
| **7** | **Low** | `App/KidsArtApp.swift` | Used deprecated `NSApplication.shared.activate(ignoringOtherApps: true)`. | Updated to modern `NSApplication.shared.activate()`. |
| **8** | **Refactor** | `CanvasEngine/CanvasSession.swift` | Grew to ~1,000 lines before Milestone 2. | Decomposed cleanly into `CanvasSession.swift` (core state, dispatch, undo, transforms), `CanvasSession+MovingVan.swift`, and `CanvasSession+SpecialTools.swift`, plus deduplicated whole-canvas transforms and Shift axis constraining. |

---

## 2. Milestone 2 (`v0.3.0-rc`) Implementation Blueprint

Milestone 2 completes the full classic *Kid Pix 1.0 / 2.0* experience and unlocks the final two dock slots (**Talking ABC** and **Backgrounds**) plus **Sound Art**, **Pattern Editor**, and **Small Kids Mode**.

### 2.1 Feature Workstreams

#### Workstream A — Talking Alphabet & Floating Typewriter (`ToolID.talkingText`)
* **Core Types (`KidsArtCore`):**
  * `TextToolMode`: `.talkingAlphabet` (clickable stampable tiles `A–Z`, `0–9`, `! ? ★ ♥`) vs. `.typewriter` (floating editable text box).
  * `VoicePreset`: `.classic` (pitch `1.1`, rate `0.50`), `.robot` (pitch `0.75`, rate `0.58`), `.squeaky` (pitch `1.65`, rate `0.55`), `.monster` (pitch `0.55`, rate `0.42`).
  * `TextFontPreset`: `.rounded`, `.playfulMarker`, `.retroMono`, `.boldPoster`.
* **Rasterizer (`CanvasEngine/TextRasterizer.swift`):**
  * Renders crisp glyphs or multiline attributed strings into a `PixelBuffer` using `CGContext` + `CoreText` (`CTFramesetter`), supporting **solid color** AND **16×16 pattern masked text fills**.
* **Session & Audio:**
  * Clicking a letter in Talking Alphabet mode stamps it onto the canvas (scaling with `Option` / `Shift` / `Option+Shift` just like stamps!) and speaks the letter aloud via `KidsArtAudioEngine.speak(...)` using the active `VoicePreset`.
  * Typewriter mode places a draggable overlay box over the canvas; pressing Return or **"Stamp Text"** commits it to `committedBuffer` with Undo Guy support; **"Speak!"** reads the whole sentence aloud.

#### Workstream B — Coloring Book Backgrounds & Stampscapes (`ToolID.backgrounds`)
* **Generator (`ProceduralBrushes/BackgroundGenerator.swift`):**
  * Two categories in the Bottom Tray:
    1. **Coloring Pages** (crisp thick black outlines on pure white `#FFFFFF` so **Paint Can** flood-fills every region cleanly!): *Castle*, *Underwater Reef*, *Space Station*, *Friendly Farm*, *Jungle Dino*.
    2. **Stampscapes** (full-color scenic backdrops): *Starry Night Sky*, *Sunny Meadow*, *Deep Ocean*, *Desert Sunset*.
  * Applying a background records a single Undo Guy snapshot before replacing/compositing onto `committedBuffer`.

#### Workstream C — Sound Art (Microphone-Reactive Painting)
* **Audio Tap (`AudioEngine/MicrophoneLevelMonitor.swift`):**
  * Pure `SignalAnalyzer` helper (`Accelerate` / `vDSP`) computing normalized **RMS amplitude (`0...1`)** and **zero-crossing / spectral pitch (`0...1`)** from raw `[Float]` PCM frames—100% unit-testable with synthetic sine waves without requiring a physical microphone in CI!
  * Lazily requests macOS microphone permission (`AVCaptureDevice.requestAccess(for: .audio)`) **only** when the user enables **Sound Art** in the Wacky Pencil tray (never on app launch).
  * When active, pointer strokes scale radius by live voice amplitude and shift rainbow hue by vocal pitch!

#### Workstream D — 16×16 Custom Pattern Editor (`Goodies → Pattern Editor…`)
* **`PatternLibrary` (`KidsArtCore`):** `@Observable` store holding `Pattern16x16.builtInPatterns` plus custom user-created patterns.
* **`PatternEditorSheet` (`KidsArtUI`):** Interactive 16×16 click/drag bitmap editor with live tiled swatch preview (matching the `StampEditorSheet` UX). Saved patterns immediately appear in **Paint Can**, **Rectangle**, **Oval**, and **Typewriter** pattern strips.

#### Workstream E — Small Kids Mode (Preschool Kiosk Lock)
* **`SmallKidsModeController` (`KidsArtUI` / `App`):**
  * Toggled via `Goodies → Small Kids Mode (⌥⌘K)` or header lock icon (`🔒`).
  * Enters fullscreen kiosk mode using `NSApplication.shared.presentationOptions = [.hideDock, .hideMenuBar]`, hides destructive `Clear` / `Open` / `Save` / `Quit` chrome, and auto-saves `.kidart` snapshots periodically to `~/Pictures/KidsArt Autosave/`.
  * **Parent Exit Gate:** Pressing `⌥⌘K` or pressing-and-holding the corner `🔒` pill for **2.5 seconds** (with an animated circular progress ring) exits cleanly back to normal desktop mode.

---

## 3. Milestone 2 Acceptance Checklist — *Completed*

- [x] All 14 left-dock tools have `isImplemented == true` (zero `"SOON"` badges remaining!).
- [x] Talking Alphabet stamps & speaks `A–Z`/`0–9` with 4 voice presets; Typewriter commits solid & pattern-filled text boxes cleanly.
- [x] All Coloring Book pages flood-fill cleanly without leaking through line outlines.
- [x] Sound Art `SignalAnalyzer` passes deterministic unit tests for silent, loud, low-pitch, and high-pitch sine inputs, and gracefully degrades if microphone permission is denied.
- [x] 16×16 Pattern Editor creates live tiling patterns usable in Paint Can & Shapes.
- [x] Small Kids Mode enters/exits cleanly via `⌥⌘K` and 2.5s corner hold without leaving presentation options stuck on window close.
- [x] Full `swift test` (31/31 tests) and `swift build --product KidsArtApp` pass with zero warnings.
