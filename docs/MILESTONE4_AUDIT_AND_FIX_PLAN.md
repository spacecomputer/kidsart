# Milestone 4 (`v1.1.0` & `v1.2.0`) Audit Report & Hardening Fix Plan

**Audit Date:** 2026-12-17  
**Scope:** Post-v1.0.0 Studio Delights (`v1.1.0`) and 100% UI/UX Spec Parity & Final Release Polish (`v1.2.0`) — covering `.kidshow` bundles, AAC soundtrack muxing, Custom Puppet Colors, Chalk/Charcoal Pencil, Paint Can Linear & Radial Gradients, Moving Van Magic Wand, `AppIcon.icns`, `package_dmg.sh`, test coverage across all 6 suites, CI, and full documentation alignment.

---

## 1. Executive Summary

`KidsArt v1.2.0` compiles cleanly with **zero compiler warnings** under Swift 6 strict concurrency, passes all **45/45 existing unit tests**, and packages a clean `2.1 MB` macOS DMG installer (`build/KidsArt-1.2.0.dmg`) using macOS 27's native `diskutil image create from`.

However, a deep line-by-line audit of Milestone 4 code, tests, UX flows, and documentation uncovered **2 P0 document/menu wiring bugs**, **3 P1 usability/performance edge cases**, **3 P2 polish/cleanup issues**, **10 missing unit test scenarios**, and **documentation/CI drift** in `ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `build_app.sh`, and `.github/workflows/ci.yml`.

---

## 2. Code & UX Audit Findings

### P0 — Critical Document & Menu Wiring Gaps
1. **Finder Double-Click / Open With Does Nothing for `.kidart` and `.kidshow` (`App/KidsArtApp.swift`, `KidsArtWorkspaceView.swift`):**
   * `Packaging/Info.plist` exports both `org.kidsart.document` (`.kidart`) and `org.kidsart.slideshow` (`.kidshow`), but neither `KidsArtApp` nor `KidsArtWorkspaceView` attaches `.onOpenURL` (or `NSApplicationDelegate.application(_:open:)`).
   * Furthermore, `File → Open…` (`⌘O`, `KidsArtWorkspaceView.openBundle()`) only accepts `.kidart` and `.png`, graying out `.kidshow` storyboards.
   * **Fix:** Add a unified `openDocumentURL(_ url: URL)` handler wired to `.onOpenURL`, `AppDelegate.application(_:open:)`, and `⌘O` so `.kidart`/`.png` load into Paint mode and `.kidshow` loads directly into SlideShow mode (`workspaceMode = .slideShow`).
2. **`File → Save…` (`⌘S`) Ignores Active SlideShow Workspace (`KidsArtWorkspaceView.swift`):**
   * Pressing `⌘S` while editing a SlideShow always triggers Paint's `.kidart` save dialog instead of saving the active `.kidshow` storyboard.
   * **Fix:** Route `⌘S` cleanly by active workspace: when in `.slideShow`, trigger `.kidshow` saving (posting a dedicated notification or shared handler); when in `.paint`, save `.kidart` as before.

### P1 — High-Impact Usability & Performance Issues
3. **Moving Van Magic Wand Can Trap User on Full Blank White Canvas (`CanvasSession+MovingVan.swift`):**
   * Clicking on the white canvas background with **Moving Van → Magic Wand** lifts the entire `1600×1200` white sheet into `floatingSelection`. Because `floating.contains(x:y:)` returns `true` for every pixel on screen, clicking outside cannot drop it!
   * Additionally, Moving Van currently lacks **Escape** (cancel floating selection and restore pre-lift pixels cleanly without polluting Undo) and **Delete / Backspace** (delete lifted selection with Undo rescue).
   * **Fix:**
     * Guard Magic Wand against lifting a full-canvas background sheet (if matched area covers `>= 85%` of the canvas and the sampled pixel is white canvas paper, refuse cleanly with a friendly status banner: *"Click inside a colored shape or enclosed area to pick it up with Magic Wand!"*).
     * Add `cancelFloatingSelection()` (`Escape`) and `deleteFloatingSelection()` (`Delete`/`Backspace`) to `CanvasSession+MovingVan.swift` and wire them in `CanvasMTKHostView.keyDown(with:)`.
4. **Synchronous Main-Thread PNG Decoding on `.kidshow` Open & Multi-File Slide Import (`SlideShowWorkspaceView.swift`):**
   * `saveSlideShowBundle()` properly runs off-main-thread via `Task.detached`, but `openSlideShowBundle()` (`L290–L305`) and `importSlideFromDisk()` (`L307–L334`) decode all slide PNGs synchronously on `@MainActor`, causing UI stalls on multi-frame animated storyboards.
   * **Fix:** Move `.kidshow` reading and multi-file `.kidart`/`.png` importing onto `Task.detached(priority: .userInitiated)` with `isExporting = true` and live status banner feedback.
5. **MP4 Soundtrack Mismatch & Missing Soundtrack Selector in Other Studio Modules (`StudioMediaExporter.swift`, `MoopiesWorkspaceView.swift`, `StampimatorWorkspaceView.swift`, `DigitalPuppetsWorkspaceView.swift`):**
   * In `StudioMediaExporter.exportMP4` (`L161`), `totalDuration = max(0.5, Double(frames.count) / Double(safeFPS))` can make the audio track longer than the video track for very short clips, and `aInput.append(sampleBuf)` discards failures silently.
   * `MoopiesWorkspaceView`, `StampimatorWorkspaceView`, and `DigitalPuppetsWorkspaceView` always export MP4 with `.playfulMarimba` because only `SlideShowWorkspaceView` exposes the `StudioSoundtrackStyle` picker.
   * **Fix:** Match AAC audio duration accurately to video duration (`Double(frames.count) / Double(safeFPS)`), check `aInput.append(sampleBuf)` errors cleanly, and expose a compact soundtrack picker on `Moopies`, `Stampimator`, and `DigitalPuppets` export bars (or a shared `StudioSoundtrackPicker` view).

### P2 — Polish & Cleanliness
6. **Stale Cursor After Switching `ABC Stamps ↔ Typewriter` (`MetalCanvasView.swift`):**
   * `MetalCanvasView` doesn't pass `textToolMode` or `hasFloatingSelection` as SwiftUI value properties, so toggling Typewriter mode or dropping a Moving Van selection doesn't immediately invalidate `NSCursor` rects until the next canvas revision.
   * **Fix:** Pass `textToolMode` and `hasFloatingSelection` into `MetalCanvasView`.
7. **Legacy "Milestone 2" Placeholder Strings (`BottomOptionsTray.swift:124`, `CanvasSession.swift:181`):**
   * Remove leftover `"Scheduled for Milestone 2 in the 2027 roadmap."` and `"\(tool.displayName) arrives in Milestone 2!"` strings now that all 14 tools are shipped.
8. **SlideShow Slide Title Editing (`SlideShowWorkspaceView.swift`):**
   * Kids can edit slide transition, duration, and spoken narration in the bottom inspector bar, but cannot rename a slide's title (e.g., `"Painting 1"` → `"Space Cat!"`). Adding an inline title `TextField` in the slide inspector bar makes `.kidshow` storyboards much more personal.

---

## 3. Test Coverage Gap Analysis

Current suite: **45 tests** across 6 targets (`KidsArtCoreTests`: 6, `ProceduralBrushesTests`: 4, `StampKitTests`: 4, `CanvasEngineTests`: 19, `StudioTimelineTests`: 7, `AudioEngineTests`: 5).

### Missing Scenarios to Add
| Target | New Test Cases |
| :--- | :--- |
| **`KidsArtCoreTests`** | 1. `RGBAColor.lerp(to:t:)` clamping (`-0.5`, `0`, `0.5`, `1`, `1.5`) & `RGBAColor.gradientPartner()` distinctness across black, white, gray, and all 16 classic colors.<br>2. `PixelBuffer.findContiguousRegion` edge cases (out-of-bounds → `nil`, isolated 1×1 pixel → `1×1` mask, tolerance matching). |
| **`CanvasEngineTests`** | 3. Moving Van **Magic Wand Copy mode (`⌥` / `movingVanCopyMode`)** preserving original shape.<br>4. Moving Van **Magic Wand blank-background guard** refusing full-canvas white lift.<br>5. Moving Van **`cancelFloatingSelection()` (`Esc`)** restoring pixels without pushing Undo, and **`deleteFloatingSelection()` (`Delete`)** removing shape with Undo rescue.<br>6. **Thin (`2px`) Chalk** stroke visibility & **Paint Can Gradient** out-of-bounds safety. |
| **`StudioTimelineTests`** | 7. `.kidshow` **multi-frame animated slide round-trip** (8-frame Moopie preserving `sourceKind` and all 8 frames).<br>8. `.kidshow` **error handling** (`invalidBundle` on missing manifest; `decodingFailed` on corrupt PNG frame).<br>9. `StudioMediaExporter` **all 4 soundtrack modes** (`.none` produces 0 audio tracks; `.retroChiptune` & `.spaceSynth` produce 1 valid AAC track matching video duration). |

---

## 4. Documentation, Scripts & CI Alignment Findings

1. **[docs/ARCHITECTURE.md](ARCHITECTURE.md):**
   * Update Section 2 directory tree (`LICENSE`, `CONTRIBUTING.md`, `Packaging/AppIcon.icns`, `.kidshow` UTType, `Scripts/package_dmg.sh`, `Scripts/generate_icon.swift`, `SlideShowBundleCodec`, `MILESTONE3/4_AUDIT_AND_FIX_PLAN.md`).
   * Update Section 3.4 to document **Linear & Radial Gradient Flood Fill** and **Magic Wand** contiguous selection.
   * Update Section 6 to document **`.kidshow` (`org.kidsart.slideshow`)** storyboard bundles alongside `.kidart`.
2. **[docs/DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md):**
   * Add **Milestone 4 — Studio Delights & 100% UI/UX Spec Parity (`v1.1.0` – `v1.2.1`) — *Implemented*** covering `.kidshow`, AAC soundtracks, custom Puppet colors, Chalk, Gradient Paint Can, Magic Wand, `AppIcon.icns`, and `diskutil` DMG packaging.
   * Update toolchain note to `Xcode 16.3+ / Xcode 27+` and reflect the live Swift Testing suite counts.
3. **[Scripts/build_app.sh](../Scripts/build_app.sh):** Update header comment to include `.kidshow` UTType and `AppIcon.icns`.
4. **[.github/workflows/ci.yml](../.github/workflows/ci.yml):** Add DMG packaging verification (`./Scripts/package_dmg.sh`) after `swift test` so release installer creation is continuously validated.
5. **[README.md](../README.md):** Link `MILESTONE4_AUDIT_AND_FIX_PLAN.md` in the Documentation Suite table and update version/test count upon completing the hardening sprint.

---

## 5. Prioritized Fix Plan (`v1.2.1` Hardening & Release Polish)

1. **Step 1 — Core & CanvasEngine Hardening:**
   * Guard Magic Wand against lifting full-canvas white paper background.
   * Add `cancelFloatingSelection()` (`Esc`) and `deleteFloatingSelection()` (`Delete`/`Backspace`) to `CanvasSession+MovingVan.swift` and bind them in `MetalCanvasView.swift`.
   * Pass `textToolMode` and `hasFloatingSelection` into `MetalCanvasView` for instant cursor updates.
   * Remove leftover Milestone 2 placeholder strings in `CanvasSession.swift` and `BottomOptionsTray.swift`.
2. **Step 2 — Document Open/Save & Studio Async/Export Hardening:**
   * Wire `.onOpenURL` + `AppDelegate.application(_:open:)` + `⌘O` to seamlessly open `.kidart`, `.png`, and `.kidshow` files (auto-switching to SlideShow for `.kidshow`).
   * Make `⌘S` workspace-aware (`.kidshow` in SlideShow, `.kidart` in Paint).
   * Move `.kidshow` open & multi-file slide import off `@MainActor` (`Task.detached`).
   * Add editable slide title field in `SlideShowWorkspaceView`, fix exact audio duration + append error check in `StudioMediaExporter.exportMP4`, and add compact `StudioSoundtrackPicker` to Moopies, Stampimator, and Digital Puppets.
3. **Step 3 — Expand Unit Tests Across All 3 Suites:**
   * Add all 9 targeted test scenarios across `KidsArtCoreTests`, `CanvasEngineTests`, and `StudioTimelineTests` (bringing total suite to **54+ tests**).
4. **Step 4 — Sync Docs, CI & Package `v1.2.1` Release:**
   * Update `docs/ARCHITECTURE.md`, `docs/DEVELOPMENT_ROADMAP.md`, `README.md`, `Scripts/build_app.sh`, `.github/workflows/ci.yml`, and bump `Packaging/Info.plist` to `1.2.1` (`CFBundleVersion` `121`).
   * Run `swift test` (0 warnings, all suites green), build & verify `build/KidsArt-1.2.1.dmg`, and perform a live launch smoke check.
