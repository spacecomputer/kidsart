# Milestone 3 Audit Report, Brainstorm & v1.0.0 Hardening Plan

> **Audit Scope:** Post-Milestone 3 (`v1.0.0` Studio) review of `StudioTimeline` (*Moopies*, *Stampimator*, *Digital Puppets*, *SlideShow*, *Wacky TV*, *Animated GIF & H.264 MP4 Exporter*), Studio UI views, performance, test coverage, and documentation alignment.

---

## 1. Audit Findings (Bugs, Performance & UX Issues)

### P0 — Main-Thread Export Freeze

1. **Synchronous / `@MainActor` GIF & MP4 Encoding Freezes UI Without Progress Feedback**
   * **Location:** `Packages/KidsArtUI/Sources/Studio/PixelBufferImageView.swift` (`StudioExportPanels.exportGIF`, `StudioExportPanels.exportMP4`), `SlideShowWorkspaceView.swift`, `MoopiesWorkspaceView.swift`, `StampimatorWorkspaceView.swift`, `DigitalPuppetsWorkspaceView.swift`.
   * **Problem:** `StudioExportPanels.exportGIF` runs synchronously on `@MainActor`, and `buildFlattenedTimeline` + `StudioMediaExporter.exportMP4` execute heavy `800 × 600` pixel loops on the main actor. Exporting a multi-slide SlideShow (~150+ frames) causes macOS beachballing until completion with zero progress UI.
   * **Planned Fix:**
     * Move `buildFlattenedTimeline`, `exportAnimatedGIF`, and `exportMP4` encoding into `Task.detached(priority: .userInitiated)` off `@MainActor`.
     * Display a shared `Exporting…` progress pill in Studio toolbars while encoding and disable duplicate export clicks while busy.

### P1 — CPU Efficiency, Focus & Playback Polish

2. **Digital Puppets Regenerates Full `800 × 600` Backdrop Every 55ms Even When Idle**
   * **Location:** `Packages/StudioTimeline/Sources/DigitalPuppetsEngine.swift` (`renderPuppetFrame`) & `DigitalPuppetsWorkspaceView.swift` (`.task` physics loop).
   * **Problem:** `renderCurrentFrame()` calls `BackgroundGenerator.generate(backdropScene, ...)` from scratch 18 times per second, even when the puppet is sitting completely still!
   * **Planned Fix:**
     * Cache the generated backdrop `PixelBuffer` inside `DigitalPuppetsSession` (recomputing only when `backdropScene` changes).
     * Have `tickPhysics()` return `Bool` (`didChange`) and only increment `tickRevision` when `pose` actually moved—reducing idle CPU usage to ~0%!

3. **Digital Puppets Keyboard Controls Don't Auto-Focus On Tab Switch**
   * **Location:** `Packages/KidsArtUI/Sources/Studio/DigitalPuppetsWorkspaceView.swift` (`line 182`).
   * **Problem:** `.focusable()` waits for the user to click or tab into the stage before `A`/`D`/`W`/`S`/`Space`/`J`/`K`/`L` keys respond.
   * **Planned Fix:** Bind `@FocusState private var isStageFocused: Bool` and set `isStageFocused = true` in `.onAppear` (and whenever clicking any puppet action button).

4. **Wacky TV Narration Repeats on Effect Toggle & Persists After Dismiss**
   * **Location:** `Packages/KidsArtUI/Sources/Studio/WackyTVModalView.swift` (`lines 110–126`).
   * **Problem:** `.task(id: "\(isPlaying)-\(speedMultiplier)-\(activeEffect.rawValue)")` restarts on every effect button click—re-triggering `audioEngine.speak(note)` if paused/toggled on a narrated frame—and closing Wacky TV mid-sentence does not stop `AVSpeechSynthesizer`.
   * **Planned Fix:**
     * Track `@State private var lastSpokenFrame: Int?` so toggling speed/effects never repeats narration on the same frame.
     * Add `audioEngine.stopSpeaking()` and invoke it in `WackyTVModalView.onDisappear`.

5. **Stampimator Silent Failure & Misleading Sound When Reaching 6-Actor Cap**
   * **Location:** `Packages/KidsArtUI/Sources/Studio/StampimatorWorkspaceView.swift` (`lines 92–96`).
   * **Problem:** Clicking a 7th stamp silently drops the actor while still playing `stampThump`.
   * **Planned Fix:** Check `if stampimator.addActor(...) != nil` before playing `stampThump`; when full, display `"Stage is full (max 6 actors) — remove one to add another!"`.

### P2 — Feature Parity & Toast Polish

6. **SlideShow Missing "Import `.kidart` / `.png` File" Button**
   * **Location:** `Packages/KidsArtUI/Sources/Studio/SlideShowWorkspaceView.swift` (`lines 39–85`).
   * **Problem:** Kids can add live canvases from the 4 in-memory tabs, but cannot yet import previously saved `.kidart` bundles or `.png` pictures directly into a SlideShow storyboard.
   * **Planned Fix:** Add an **"Import File…"** button (`NSOpenPanel` supporting `.kidart` + `.png`) that appends imported drawings as slides.

7. **Studio Status Banners Never Auto-Dismiss or Offer Close `×`**
   * **Location:** `MoopiesWorkspaceView.swift`, `StampimatorWorkspaceView.swift`, `DigitalPuppetsWorkspaceView.swift`, `SlideShowWorkspaceView.swift`.
   * **Planned Fix:** Introduce a shared dismissible `StudioStatusBannerView` with a close `×` button and automatic 4-second fade-out.

---

## 2. Test Coverage & Documentation Audit Status

### Completed During This Audit
* **Expanded Automated Tests (40/40 Passing across 6 suites):**
  * Added **Moopies Onion Skin** ghost-blending verification (`StudioTimelineTests`).
  * Added **Stampimator 6-actor cap**, `hopAndBounce` vertical hop math, and canvas backdrop rescaling tests (`StudioTimelineTests`).
  * Added **SlideShow** empty-timeline, reorder, duplicate, and delete tests (`StudioTimelineTests`).
  * Added **Wacky TV Kaleidoscope** 4-quadrant symmetry verification (`StudioTimelineTests`).
  * Added **StudioMediaExporter** empty-frames error handling (`StudioExportError.emptyFrames`) and odd-dimension H.264 `.mp4` even-clamping (`161×121` → `160×120`) tests (`StudioTimelineTests`).
* **Synchronized Documentation:**
  * Updated `docs/UI_UX_SPEC.md` with Section 7 covering the 5-module Studio Suite, `Switcheroo` shortcuts (`⌘1–⌘5`), and Wacky TV controls.
  * Updated `README.md` (`40 tests` + link to this audit report).

### Regression Tests to Add Alongside the Hardening Fixes
* `DigitalPuppetsSession.tickPhysics()` returns `false` once settled (verifying 0% idle redraws) and caches its backdrop across identical `backdropScene` frames.
* `KidsArtAudioEngine.stopSpeaking()` safely clears active speech state without crashing in headless CI.
* Async off-main-thread `StudioMediaExporter` GIF/MP4 round-trip stress test (20+ frames from `SlideShowSession.buildFlattenedTimeline`).

---

## 3. Brainstorm: Post-v1.0.0 Studio Delights (v1.1 Candidates)

1. **Audio Track Muxing into `.mp4` Exports:** Render spoken SlideShow narration (`AVSpeechSynthesizer.write(_:toBufferCallback:)`) and cheerful synthesized chiptune background loops directly into an AAC audio track inside `StudioMediaExporter.exportMP4`!
2. **`.kidshow` Project Save/Load:** Persist full SlideShow storyboards (slides, durations, transitions, narrations) as a `.kidshow` package bundle so kids can save movies in progress and finish them tomorrow.
3. **Custom macOS App Icon (`AppIcon.icns`) & QuickLook Extension:** Design a vibrant clean-room paint-splatter & smiling-pencil macOS app icon bundled in `Packaging/AppIcon.icns` and shipped inside `Scripts/build_app.sh`.
4. **Puppet Soundboard & Custom Puppet Colors:** Let kids recolor *Robo-Bop*, *Barnaby*, and *Pip* with the active palette before recording their show!

---

## 4. Prioritized v1.0.0 Hardening Sprint Plan — *Completed*

| Step | Priority | Status | Task | Target Files |
| :-: | :-: | :-: | :--- | :--- |
| **1** | **P0** | ✅ Done | Off-main-thread async GIF & MP4 export (`Task.detached`) + `isExporting` progress indicator | `PixelBufferImageView.swift`, `StudioMediaExporter.swift`, Studio views |
| **2** | **P1** | ✅ Done | Cache Digital Puppets backdrop + idle-zero `tickPhysics() -> Bool` + `@FocusState` auto-focus | `DigitalPuppetsEngine.swift`, `DigitalPuppetsWorkspaceView.swift` |
| **3** | **P1** | ✅ Done | Wacky TV narration deduplication (`lastSpokenFrame`) + `audioEngine.stopSpeaking()` on dismiss | `WackyTVModalView.swift`, `KidsArtAudioEngine.swift` |
| **4** | **P1** | ✅ Done | Stampimator 6-actor full feedback + SlideShow `"Import…"` (`.kidart` / `.png`) + dismissible auto-fading `StudioStatusBannerView` | `StampimatorWorkspaceView.swift`, `SlideShowWorkspaceView.swift`, `MoopiesWorkspaceView.swift` |
| **5** | **Bonus** | ✅ Done | Clean-room macOS App Icon generator (`Scripts/generate_icon.swift` → `Packaging/AppIcon.icns`) integrated into `Scripts/build_app.sh` | `Scripts/generate_icon.swift`, `Packaging/Info.plist`, `Scripts/build_app.sh` |
| **6** | **Verify** | ✅ Done | Added regression tests (41/41 passing), built production release `build/KidsArt.app`, and smoke-tested live | `Tests/StudioTimelineTests/*`, `Tests/AudioEngineTests/*` |
