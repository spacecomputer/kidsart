# Milestones 4–7 (`v1.1.0` – `v1.5.0`) Comprehensive Audit Report & Hardening Fix Plan

**Audit Date:** 2026-12-17  
**Scope:** End-to-end audit of Milestones 4, 5, 6, and 7:
* **Milestone 4 (`v1.1.0`–`v1.2.1`):** `.kidshow` bundles, AAC soundtracks, Custom Puppet Colors, Chalk Pencil, Paint Can Linear/Radial Gradients, Moving Van Magic Wand + `Esc`/`Delete`, Finder `.kidart`/`.kidshow` open, `AppIcon.icns`, `diskutil` DMG packaging.
* **Milestone 5 (`v1.3.0`):** System Clipboard (`⌘X`/`⌘C`/`⌘V`), Rotate 90° CW/CCW, 1-Page Printable PDF Export (`⌥⌘E`), 5th Monochrome Palette, `Shift`-click Undo Guy Redo, `Spacebar` Stamp/ABC audio.
* **Milestone 6 (`v1.4.0`):** `PCM16WavCodec`, TCC-safe `VoiceRecorder`, `.kidart` Drawing Voice Notes (`⌥⌘R`), `.kidshow` Slide Voiceovers, Wacky TV voiceover playback, and MP4 voiceover + ducked soundtrack mixing.
* **Milestone 7 (`v1.5.0`):** Classic `4:3` (`1600×1200`) & Widescreen `16:9` (`1920×1080`) canvas presets, `Star Wipe ★` & `Firecracker 🧨` transitions, Wacky TV Click-to-Advance Storybook Mode, Horizontal Stamp Flip (`F`), and 7 bonus clean-room stamps.

---

## 1. Executive Summary

`KidsArt v1.5.0` builds cleanly with **0 compiler warnings** under Swift 6 strict concurrency, passes **64 / 64 automated unit tests** across all 6 Swift packages, and packages a clean `2.2 MB` macOS installer (`build/KidsArt-1.5.0.dmg`).

A deep cross-feature audit of Milestones 4–7 uncovered **3 P0 data/fidelity bugs**, **4 P1 usability & state-sync bugs**, **2 P2 polish opportunities**, **8 missing boundary/regression tests**, and **minor documentation drift** in `ARCHITECTURE.md`, `UI_UX_SPEC.md`, and `README.md`.

---

## 2. Code & UX Audit Findings

### P0 — Fidelity & Cross-Feature Data Loss Bugs
1. **Transparent PNG Copy/Paste Turns Magic Wand & Lasso Shapes Into Opaque White Boxes (`PixelBuffer.swift:840-863`, `KidsArtWorkspaceView.swift:726-736`):**
   * `CanvasSession.copySelectionOrCanvas()` correctly produces a `PixelBuffer` with `.clear` (`alpha = 0`) corners outside a Magic Wand or Lasso mask and writes transparent PNG bytes to `NSPasteboard`.
   * However, `PixelBuffer.fromPNGData(_:)` always initializes the destination buffer with `fillColor: .white` (`alpha = 255`), destroying transparency on paste (`⌘V`) so pasted Magic Wand/Lasso shapes overwrite nearby artwork with a solid white rectangle!
   * **Fix:** Add `preserveTransparency: Bool = false` to `PixelBuffer.fromPNGData(_:preserveTransparency:)` (filling with `.clear` and un-premultiplying alpha channels when `true`), and use `preserveTransparency: true` inside `handlePasteFromPasteboard()`!
2. **Paint Drawing Voice Notes Silently Dropped When Sent to SlideShow or Imported (`SlideShowWorkspaceView.swift:45, 344-354`, `SlideShowEngine.swift:172`):**
   * Recording a Voice Note on a Paint drawing (`session.voiceNoteWAV`), then clicking **"Add Paint"** in SlideShow — or clicking **"Import…"** on a saved `.kidart` bundle containing `audio/voice_note.wav` — drops the voice note instead of attaching it to `slide.recordedAudioWAV`!
   * **Fix:** Add `recordedAudioWAV: Data? = nil` to `SlideShowSession.addPaintingSlide(...)`, pass `paintSession.voiceNoteWAV` on **"Add Paint"**, and use `KidsArtBundleCodec.readBundleWithAudio(from:)` inside `importSlideFromDisk()`.
3. **`PCM16WavCodec.decode` Slice-Index Crash Hazard & Missing `"fmt "` Chunk Requirement (`PCM16WavCodec.swift:64-100`):**
   * Subscripting `data[0..<4]` assumes `data.startIndex == 0` (crashes if passed a `Data` slice!).
   * Breaking immediately on encountering `"data"` without requiring `sawFmtChunk == true` allows malformed `RIFF....WAVEdata...` payloads with no `"fmt "` chunk (or `"data"` preceding `"fmt "`) to decode silently with wrong format assumptions.
   * **Fix:** Normalize slice indexing via `let bytes = Array(data)` (or `startIndex`-relative offsets), scan both `"fmt "` and `"data"` chunks cleanly without early break before `"fmt "`, and require `sawFmtChunk == true` before returning decoded PCM samples.

### P1 — Usability & State Synchronization Bugs
4. **`New Canvas (⌘N)` & `New Widescreen Canvas (⇧⌘N)` Do Not Clear `currentFileURL` (`KidsArtApp.swift:48-56`, `KidsArtWorkspaceView.swift`):**
   * Opening `MyDragon.kidart` and then pressing `⌘N` or `⇧⌘N` resets the canvas pixels, but leaves `currentFileURL` pointing at `MyDragon.kidart` (title bar still says `MyDragon` and `⌘S` defaults to overwriting it!) and doesn't switch back to Paint mode if invoked from Studio.
   * **Fix:** Route `⌘N` and `⇧⌘N` through a `.kidsArtNewDocument` notification carrying `CanvasAspectPreset.rawValue` so `KidsArtWorkspaceView` clears `currentFileURL = nil`, switches `workspaceMode = .paint`, and resets the session cleanly.
5. **Switching Slides While Recording Voiceover Leaves Active Recording Orphaned (`SlideShowWorkspaceView.swift`):**
   * If a child starts recording on Slide #1 and taps Slide #2 mid-recording, `recordingSlideID` stays on Slide #1 while the Slide #2 inspector shows an un-lit pink mic button; tapping it stops Slide #1's recording instead of recording Slide #2! Also, slide cards in the storyboard grid lack a visual indicator showing which slides have recorded voiceovers.
   * **Fix:** Add `.onChange(of: slideShow.selectedSlideID)` to stop and save any active recording cleanly before changing slides; display live elapsed seconds (`0.0s / 15s`) while recording; and show a `🎤` badge on storyboard cards that have `recordedAudioWAV != nil`.
6. **Wacky TV Click Mode Lacks Keyboard Navigation (`←`/`→`/`Space`) & Jumps Back to Slide 1 on Toggle (`WackyTVModalView.swift`):**
   * Toggling **Click Mode** on while viewing Slide #2 resets `frameIndex` back to Slide #1 instead of snapping to the current slide's start frame, and header still shows `"Frame 16 / 45"` instead of `"Slide 2 / 3"`.
   * **Fix:** Snap to the active slide's start frame when entering Click Mode, show `"Slide X / N"` in the header during Click Mode, and bind `.onKeyPress` (`←`, `→`, `Space`) to step slides smoothly!
7. **Synchronous Main-Thread `.kidart` / `.png` Read in `openDocumentURL` (`KidsArtWorkspaceView.swift:641-657`):**
   * `.kidshow` opens asynchronously via `Task.detached`, whereas opening a large `1920×1080` `.kidart` or `.png` still decodes synchronously on `@MainActor`.
   * **Fix:** Decode `.kidart` and `.png` in `openDocumentURL(_:)` asynchronously via `Task.detached(priority: .userInitiated)` too.

### P2 — Visual Polish & Ergonomics
8. **Rubber Stamp Tray Thumbnails Don't Visually Mirror When `Flip` Mode Is Active (`BottomOptionsTray.swift:372`):**
   * Applying `.scaleEffect(x: session.flipStampHorizontally ? -1 : 1, y: 1)` to `StampPreviewView` in the Bottom Options Tray gives children instant visual confirmation that Flip mode is ON.
9. **Remove Stale Intermediate DMGs in `build/` When Packaging (`Scripts/package_dmg.sh`):**
   * `build/` currently accumulates old version DMGs (`1.1.0`, `1.2.0`, `1.2.1`, `1.3.0`, `1.4.0`, `1.5.0`); keeping `build/` tidy or documenting release artifacts avoids confusion.

---

## 3. Test Coverage Gap Analysis

Current suite: **64 tests** across 6 targets (`KidsArtCoreTests`: 10, `ProceduralBrushesTests`: 4, `StampKitTests`: 5, `CanvasEngineTests`: 26, `StudioTimelineTests`: 13, `AudioEngineTests`: 6).

### Missing Scenarios to Add (+8 New Regression Tests → 72 Total)
| Target | New Test Cases |
| :--- | :--- |
| **`KidsArtCoreTests`** | 1. `PixelBuffer.fromPNGData(_:preserveTransparency: true)` preserves transparent alpha (`a == 0`) while default (`false`) composites onto white paper.<br>2. `PixelBuffer.rotate90` on non-square `16:9` widescreen buffer (`192×108`) completes cleanly with centered bounds and zero crashes.<br>3. `PCM16WavCodec.decode` safely decodes `Data` slices (`startIndex > 0`), handles `"data"` before `"fmt "`, and rejects malformed WAVs missing a `"fmt "` chunk. |
| **`CanvasEngineTests`** | 4. End-to-end Magic Wand copy → PNG encode → `fromPNGData(preserveTransparency: true)` → `pasteImage` over a colored background preserves transparent corners (regression test for P0 white-box bug!).<br>5. `CanvasSession.resetNewDocument(preset: .widescreen16x9)` clears `voiceNoteWAV` and `undoStack` cleanly. |
| **`StudioTimelineTests`** | 6. `SlideShowSession.addPaintingSlide(..., recordedAudioWAV:)` carries Paint drawing voice notes straight into SlideShow and `buildFlattenedTimeline().audioClipsByFrame`.<br>7. `SlideShowSession.duplicateSlide(id:)` preserves `recordedAudioWAV` on the duplicated slide.<br>8. `SlideTransitionRenderer.blend` boundary checks (`t = 0.0` equals `src`, `t = 1.0` equals `dst`) across all 8 `SlideTransition` cases including `.starWipe` and `.firecracker`. |

---

## 4. Documentation & CI Alignment Findings

1. **[docs/ARCHITECTURE.md](ARCHITECTURE.md):**
   * Update Section 2 directory tree to list `PCM16WavCodec` (`KidsArtCore`), `VoiceRecorder` (`AudioEngine`), `VoiceNoteSheet` (`KidsArtUI`), and `MILESTONES_4_TO_7_AUDIT_AND_FIX_PLAN.md` (`docs/`).
2. **[docs/UI_UX_SPEC.md](UI_UX_SPEC.md):**
   * Section 1.2: Note `Shift`-click Undo Guy Redo.
   * Section 3 (Rubber Stamp): Document the **Flip ↔ (`F`)** horizontal mirror toggle.
   * Section 4 (Sound Matrix): Document Drawing Voice Note (`⌥⌘R`), SlideShow Voiceovers, and `Spacebar` Stamp/ABC speech.
   * Section 7 heading: Update `(v1.0.0)` → `(v1.5.x)` to match the updated 8-transition / Click Mode / Voiceover specs.
3. **[README.md](../README.md):**
   * Add `MILESTONES_4_TO_7_AUDIT_AND_FIX_PLAN.md` to the Documentation Suite table and update version (`v1.5.1`) and test count (`72` tests).

---

## 5. Prioritized Fix Plan (`v1.5.1` Hardening & Release Polish)

1. **Step 1 — Core & Codec Fixes (P0):**
   * Harden `PCM16WavCodec.decode` for `Data` slices and strict `"fmt "` chunk validation.
   * Add `preserveTransparency: Bool = false` to `PixelBuffer.fromPNGData(_:preserveTransparency:)` (un-premultiplying semi-transparent pixels cleanly) and use it in `handlePasteFromPasteboard()`.
2. **Step 2 — Cross-Feature Voiceover, New-Document & Studio UX Fixes (P0/P1/P2):**
   * Carry `voiceNoteWAV` into `SlideShowSession.addPaintingSlide` and `SlideShowWorkspaceView.importSlideFromDisk()`.
   * Route `⌘N` / `⇧⌘N` via `.kidsArtNewDocument` notification so `currentFileURL` clears and `workspaceMode` switches to `.paint`; decode `.kidart`/`.png` off-main-thread in `openDocumentURL`.
   * Stop/save in-progress SlideShow recording on slide switch, add live elapsed timer + `🎤` badge on recorded slide cards.
   * Upgrade `WackyTVModalView` Click Mode to snap to current slide, show `"Slide X / N"`, and handle `←` / `→` / `Space` keys.
   * Mirror `StampPreviewView` thumbnails in `BottomOptionsTray` when `flipStampHorizontally == true`.
3. **Step 3 — Expand Unit Tests Across All 3 Suites (+8 Tests → 72 Total):**
   * Add all 8 regression & boundary tests across `KidsArtCoreTests`, `CanvasEngineTests`, and `StudioTimelineTests`.
4. **Step 4 — Sync Docs, Bump `v1.5.1`, Run Full Tests & Package DMG:**
   * Sync `docs/ARCHITECTURE.md`, `docs/UI_UX_SPEC.md`, `README.md`, and `Packaging/Info.plist` (`1.5.1` / `151`).
   * Run `swift test` (0 warnings, **72/72** pass), build `build/KidsArt-1.5.1.dmg`, and verify live `KidsArt.app` launch.
