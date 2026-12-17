# Milestone 2 Audit Report, Brainstorm & Fix Plan

> **Audit Scope:** Post-Milestone 2 (`v0.3.0-rc`) review of Talking Alphabet & Typewriter, Coloring Book Backgrounds & Stampscapes, Sound Art microphone monitoring, 16×16 Pattern Editor, Small Kids Mode, test coverage, and documentation alignment.

---

## 1. Audit Findings (Bugs, Performance & Runtime Traps)

### P0 — Critical Runtime & Performance Issues

1. **Synchronous Main-Thread Autosave Storm in Small Kids Mode**
   * **Location:** `Packages/KidsArtUI/Sources/KidsArtWorkspaceView.swift` (`.onChange(of: session.canvasRevision)`) & `Packages/KidsArtUI/Sources/SmallKidsModeController.swift` (`performAutosave`).
   * **Problem:** Every pointer drag increments `session.canvasRevision` at 60–120 Hz. In Small Kids Mode, `.onChange(of: session.canvasRevision)` encodes a full `1600 × 1200` RGBA8 PNG (`~7.68 MB` raw) and writes a `.kidart` bundle **synchronously on `@MainActor` on every single mouse move**, causing severe drawing lag!
   * **Planned Fix:** Replace immediate autosave with a debounced `scheduleAutosave(session:)` (`2.5s` idle delay after last revision) that copies `PixelBuffer` bytes once and performs PNG compression + disk write on a background `Task.detached(priority: .utility)`.

2. **TCC Privacy Crash Risk (`NSMicrophoneUsageDescription`) When Launching Without an `.app` Bundle**
   * **Location:** `Packages/AudioEngine/Sources/MicrophoneLevelMonitor.swift` (`startMonitoring()`).
   * **Problem:** Calling `AVCaptureDevice.requestAccess(for: .audio)` without an `Info.plist` containing `NSMicrophoneUsageDescription` can trigger a macOS TCC `SIGABRT` crash when packaged or launched from certain contexts.
   * **Planned Fix:**
     1. Guard `AVCaptureDevice.requestAccess` by checking `Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil`; if absent (e.g., bare `swift run`), transition cleanly to `.unavailable` with a friendly status banner explaining how to launch via `KidsArt.app`.
     2. Add `App/Info.plist` (declaring `NSMicrophoneUsageDescription` and `.kidart` `UTExportedTypeDeclarations` / `CFBundleDocumentTypes`) plus a `Scripts/build_app.sh` script that wraps `.build/debug/KidsArtApp` into a launchable `KidsArt.app` bundle!

### P1 — High-Impact UX & AppKit Correctness Bugs

3. **AppKit Fullscreen vs. `NSApplication.presentationOptions` Conflict in Small Kids Mode**
   * **Location:** `Packages/KidsArtUI/Sources/SmallKidsModeController.swift` (`enter(window:)`).
   * **Problem:** Setting `NSApplication.shared.presentationOptions = [.hideDock, .hideMenuBar]` immediately after calling `window.toggleFullScreen(nil)` conflicts with macOS native fullscreen presentation rules (which require `.fullScreen` or auto-hide options during fullscreen space transitions). Also, `⌘Q` can still quit the app if a toddler mashes keys.
   * **Planned Fix:** Let native fullscreen handle Dock/MenuBar hiding (or apply `[.autoHideDock, .autoHideMenuBar]` cleanly without conflicting flags), and wire `AppDelegate.applicationShouldTerminate` to block accidental `⌘Q` while Small Kids Mode is active!

4. **Typewriter Box Focus, Shortcut Interference (`C`/`N`/`R`), and Stale Visibility Across Tool Switches**
   * **Location:** `Packages/KidsArtUI/Sources/KidsArtWorkspaceView.swift`, `MetalCanvasView.swift`, `CanvasSession.swift`.
   * **Problem:**
     * Switching from `Talking ABC` to another tool (e.g., `Eraser` or `Paint Can`) leaves `session.isTypewriterBoxVisible == true` stuck floating over the canvas.
     * Clicking the canvas in Typewriter mode hands first responder to `CanvasMTKHostView` rather than auto-focusing the SwiftUI `TextField`.
     * Root `.onKeyPress("cnrCNR")` and `CanvasMTKHostView.keyDown` should explicitly yield whenever `isTypewriterBoxVisible == true` so typing words containing `c`, `n`, or `r` never triggers palette/color shortcuts.
   * **Planned Fix:** Auto-dismiss `isTypewriterBoxVisible` in `CanvasSession.selectTool(_:)`, bind `@FocusState private var isTypewriterFocused` when opening the Typewriter box, and guard `C`/`N`/`R` handlers when the Typewriter box is visible.

### P2 — Visual Polish & Edge-Case Refinements

5. **Pattern-Filled Text Contrast When Active Color Is Black**
   * **Location:** `Packages/CanvasEngine/Sources/TextRasterizer.swift` (`line 92`).
   * **Problem:** `baseColor = pattern.isForegroundPixel(x: px, y: py) ? color : .black` renders solid black glyphs with zero pattern visible whenever the user selects Black (`#000000`).
   * **Planned Fix:** Use a contrast-aware secondary tone (`color.isDark ? RGBAColor(hex: 0xE2E8F0) : RGBAColor(hex: 0x1E293B)` or `.white` with crisp foreground contrast) so 16×16 patterns remain clearly visible in every color, including Black and White!

6. **Multiline Text Centering & Stale Comment Cleanup**
   * **Location:** `Packages/CanvasEngine/Sources/TextRasterizer.swift` (`lines 65–73`).
   * **Problem:** Line 73 contains a stale comment (`flipping Y because CGContext is bottom-left`) even though rows are already top-down upright; multiline text defaults to left-aligned rather than centered inside the centered stamp rect.
   * **Planned Fix:** Remove stale comment and apply `CTTextAlignment.center` via `CTParagraphStyle` for multiline Typewriter stamps.

---

## 2. Test Coverage & Documentation Audit Status

### Completed During This Audit
* **Expanded Automated Tests (32/32 Passing):**
  * Verified **all 5 Coloring Book pages** (`.castle`, `.underwaterReef`, `.spaceStation`, `.friendlyFarm`, `.jungleDino`) hold Paint Can flood fills inside enclosed shapes without leaking to the outer canvas (`ProceduralBrushesTests`).
  * Added **CoreText orientation, multiline, empty-string, and pattern-text tests** (`CanvasEngineTests`).
  * Added **Talking Alphabet 4-tier modifier scaling test** (`Option`, `Shift`, `Option+Shift`) (`CanvasEngineTests`).
  * Added **Sound Art `vDSP` edge-case tests** (empty buffer, quiet noise floor clamping, full-scale sine clamping) (`AudioEngineTests`).
* **Synchronized Documentation:**
  * Updated `docs/ARCHITECTURE.md` with the exact Milestone 2 module tree.
  * Updated `docs/UI_UX_SPEC.md` to match verified Dock (`112 pt`) and Tray (`90 pt`) dimensions and accurately tag shipped vs. planned tray features.

### Tests to Add Alongside the Fix Plan
* `TextRasterizer` Black-color pattern fill contrast regression test (verifying `>= 2` distinct pixel colors even when `color == .black`).
* `CanvasSession` tool-switch test verifying `isTypewriterBoxVisible` auto-dismisses when switching away from `.talkingText`.
* `SmallKidsModeController` debounced background autosave test using an injectable temporary `autosaveDirectory` URL.

---

## 3. Brainstorm: High-Value Polish Ideas Before Milestone 3

1. **Live Rubber Stamp & Alphabet Ghost Preview on Hover (`MetalCanvasView`):**
   * Track `mouseMoved` (`NSTrackingArea`) when **Rubber Stamp** or **Talking Alphabet** is active and render a semi-transparent ghost onto `previewBuffer` (dynamically rescaling live when `Option` or `Shift` is held via `flagsChanged(with:)`!). Kids immediately see *exact* stamp/letter placement and giant size before clicking!
2. **Real `KidsArt.app` Bundle Packaging Script (`Scripts/build_app.sh`):**
   * Generates a proper `KidsArt.app` bundle with `App/Info.plist` (`NSMicrophoneUsageDescription`, `.kidart` Finder document icon/association, macOS app metadata) so **Sound Art** microphone permissions work natively and double-clicking `.kidart` files opens `KidsArt.app`!
3. **Custom Pattern & Custom Stamp Persistence Across Launches:**
   * Persist user-created `"My Stamps"` and custom `16×16` patterns as JSON inside `~/Library/Application Support/KidsArt/` so kids' custom creations are still waiting for them the next time they open the app!
4. **Typewriter Drag-to-Reposition Handle:**
   * Add a subtle drag handle pill on top of the floating Typewriter box so kids can nudge their typed sentence into the perfect spot before clicking **"Stamp Text"**!

---

## 4. Prioritized Execution Plan (Milestone 2 Hardening Sprint) — *Completed*

| Step | Priority | Status | Task | Target Files |
| :-: | :-: | :-: | :--- | :--- |
| **1** | **P0** | ✅ Done | Debounced background-thread autosave + injectable autosave dir + safe fullscreen/kiosk presentation & `⌘Q` guard | `SmallKidsModeController.swift`, `KidsArtWorkspaceView.swift`, `KidsArtApp.swift` |
| **2** | **P0** | ✅ Done | `NSMicrophoneUsageDescription` safety guard + `Packaging/Info.plist` + `Scripts/build_app.sh` `.app` bundler | `MicrophoneLevelMonitor.swift`, `Packaging/Info.plist`, `Scripts/build_app.sh` |
| **3** | **P1** | ✅ Done | Auto-dismiss Typewriter on tool switch, `@FocusState` auto-focus, `C`/`N`/`R` shortcut guard during typing, drag handle | `CanvasSession.swift`, `KidsArtWorkspaceView.swift`, `MetalCanvasView.swift` |
| **4** | **P2** | ✅ Done | Contrast-aware pattern text fill (fixes Black pattern text) + centered multiline `CTParagraphStyle` + clean comment | `TextRasterizer.swift` |
| **5** | **Bonus** | ✅ Done | Persist custom `"My Stamps"` and custom `16×16` patterns in `Application Support/KidsArt/` + live hover ghost preview for Stamps/Alphabet (`flagsChanged` + `mouseMoved`) | `StampLibrary.swift`, `PatternLibrary.swift`, `MetalCanvasView.swift` |
| **6** | **Verify** | ✅ Done | Added regression tests (34/34 passing), built `build/KidsArt.app`, and verified live launch | `Tests/*`, `build/KidsArt.app` |
