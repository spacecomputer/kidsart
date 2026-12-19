# KidsArt `v2.0.0` — End-to-End System Audit & Public Launch Plan

**Audit Date:** 2026-12-19  
**Audited Baseline:** `KidsArt v2.0.0` (build `200`, `0bd80b7`, **117 / 117** tests passing, **0** compiler warnings, `2.5 MB` verified DMG).  
**Scope:** Full end-to-end audit of Phase 1 (`v1.9.0`), Phase 2 (`v1.10.0`), Phase 3 (`v2.0.0`), macOS AppKit/SwiftUI lifecycle, Metal GPU compute parity, audio/speech, App Sandbox packaging, and public release readiness.

---

## 1. Executive Summary

`KidsArt v2.0.0` delivers 100% feature parity with classic *Kid Pix 1.0 / 2.0 / Studio* plus modern 2027 macOS capabilities across 6 Swift packages, 117 passing tests, and verified Release DMG packaging.

However, a rigorous end-to-end pre-launch audit caught **3 P0 bugs** (upside-down AppKit `NSCursor` rendering, main-thread UI freeze on 12MP photo import/Sobel conversion, and cold-launch Finder double-click dropped URLs), **3 P1 polish/efficiency bugs** (`MetalMixerRunner` per-click texture churn + 1-LSB drift, `dwellTimer` focus-loss leak, and `Goodies` canvas transforms while in Studio tabs), and **4 missing pre-launch regression tests** (+4 → **121 tests total**). Fixing these before tagging `v2.0.0` ensures a spotless public launch.

---

## 2. End-to-End Audit Findings (Phases 1, 2, 3 & System Seams)

### P0 — Must Fix Before Public Launch
1. **Phase 1 — `ToolCursorFactory` Draws `NSImage(flipped: true)` Upside-Down in macOS `NSCursor` (`ToolCursorFactory.swift:58-285`):**
   * On macOS AppKit, passing an `NSImage(size:flipped: true)` into `NSCursor(image:hotSpot:)` causes WindowServer to rasterize the custom drawing handler upside-down while keeping `hotSpot` anchored in top-left coordinates—making the pencil tip, paint bucket spout, and eyedropper tip visually misaligned from the click point!
   * **Fix:** Redraw all 7 custom cursors using standard non-flipped AppKit coordinates (`NSImage(size: size, flipped: false)`, Y-up) with positive `+π/4` rotation and top-left `NSCursor` hotspots verified mathematically (e.g., Pencil tip at bottom-left `(3, 3)` in Y-up → `hotSpot: NSPoint(x: 3, y: 25)` in top-left!).

2. **Phase 2 — Main-Thread UI Freeze on Large Photo Imports / Sobel Conversion & Kiosk Bypass (`CanvasSession.swift:725-755`, `KidsArtWorkspaceView.swift:825-845`, `KidsArtApp.swift:178-180`):**
   * `KidsArtWorkspaceView.importPhotoBackdrop` decodes the image off-main-thread, then hands raw 12MP iPhone photos (`4032×3024`) synchronously to `@MainActor session.importPhotoBackdrop(...)`, blocking the UI for 1–2 seconds during bilinear `scaledToFill` + 3-pass Sobel `toColoringPageLineArt`.
   * **Goodies → Turn Canvas into Coloring Page** calls `session.convertCanvasToColoringPage()` directly on `@MainActor` (stuttering on `1920×1080` widescreen) and bypasses both Small Kids Mode and Studio workspace switching.
   * **Fix:**
     * Run `scaledToFill` and `toColoringPageLineArt` inside `Task.detached(priority: .userInitiated)` with an `isProcessingPhoto` re-entrancy guard, then commit the precomputed `PixelBuffer` via `session.applyPrecomputedCanvas(_:label:cue:banner:)` in `< 2ms` on `@MainActor`.
     * Route **Turn Canvas into Coloring Page** through `.kidsArtConvertToColoringPage` notification (switching to `.paint` and guarded in Small Kids Mode).

3. **System Seam — Cold-Launch Finder Double-Click Race Drops `.kidart` / `.kidshow` / `.kidstamp` URLs (`KidsArtApp.swift:26-29`, `KidsArtWorkspaceView.swift:90-95`):**
   * When a user double-clicks a `.kidart`, `.kidshow`, or `.kidstamp` file in Finder while KidsArt is *not* yet running, `AppDelegate.application(_:open:)` fires and posts `.kidsArtOpenURL` **before** SwiftUI's `KidsArtWorkspaceView` mounts `.onReceive(.kidsArtOpenURL)`, silently dropping the file open!
   * **Fix:** Add a `@MainActor` `PendingOpenURLStore` that buffers `pendingURL` inside `application(_:open:)`, posts `.kidsArtOpenURL` for warm launches, and drains `pendingURL` inside `KidsArtWorkspaceView.onAppear` for cold launches!

### P1 — Performance, Resource Lifecycle & Workspace UX Polish
4. **Phase 3 — `MetalMixerRunner` Per-Click `16 MB` Texture Churn & 1-LSB Midtone Parity Drift (`MetalMixerRunner.swift:91-114`, `CanvasShaders.metal:73-75`):**
   * Every click on **Mix Now!** allocates two brand-new `MTLTexture` objects (`~16 MB` at `1920×1080`) instead of reusing cached scratch textures keyed by `(width, height)`.
   * `mixerInvertKernel` `Alt` midtones use `0.5` / `0.25` instead of `128.0 / 255.0` / `64.0 / 255.0`, causing 1-LSB rounding drift vs CPU `ElectricMixerEngine`.
   * **Fix:** Cache `cachedSrcTex` / `cachedDstTex` by `(width, height)` inside `MetalMixerRunner` and align `mixerInvertKernel` constants to `128.0 / 255.0` and `64.0 / 255.0`.

5. **Phase 1 — `MetalCanvasView` Leaky Pen `dwellTimer` Cleanup on Focus Loss / Mid-Stroke Tool Switch (`MetalCanvasView.swift:236-252`):**
   * If a user switches apps (`⌘Tab`) or changes tools mid-drag before `mouseUp`, `dwellTimer` continues firing every 75ms until the next `mouseUp`.
   * **Fix:** Auto-call `stopDwellTimer()` inside the timer tick whenever `session.tickActiveStrokeDwell()` returns `false`, and also stop it in `resignFirstResponder()`.

6. **System Seam — `Goodies` Canvas Transforms Silent When Viewing Studio Tabs (`KidsArtApp.swift:194-212`):**
   * Clicking **Goodies → Flip Horizontal / Flip Vertical / Rotate 90° / Invert Colors** while inside Moopies, Stampimator, Digital Puppets, or SlideShow mutates the hidden Paint canvas without switching back to Paint.
   * **Fix:** Route `Goodies` canvas transforms through `.kidsArtCanvasTransform` notification so KidsArt switches cleanly to `.paint` (and respects Small Kids Mode locks).

### P2 — Release Packaging & Hygiene
7. **Codesign Verification, SHA-256 Output & Build Cleanup (`Scripts/qa_smoke.sh`, `build/`):**
   * Add `codesign --verify --deep --strict "$APP_BUNDLE"` and print the `shasum -a 256` of `build/KidsArt-2.0.0.dmg` inside `Scripts/qa_smoke.sh` (ready to paste straight into `Packaging/kidsart.rb`!).
   * Prune stale `KidsArt-1.*.dmg` installers from `build/` so only the flagship `KidsArt.app` and `KidsArt-2.0.0.dmg` remain.

---

## 3. Missing Pre-Launch Regression Tests (+4 → 121 Total)

| Target | New Test Cases |
| :--- | :--- |
| **`CanvasEngineTests`** | 1. **GPU-vs-CPU Parity Test:** Verify `MetalMixerRunner` matches `ElectricMixerEngine` within `<= 1/255` channel delta across `Invert`, `Alt+Invert`, `Pixelate`, `Hall of Mirrors`, and `Kaleidoscope` (and reuses cached textures across repeated calls!).<br>2. **Precomputed Async Photo Backdrop Commit:** Verify `CanvasSession.applyPrecomputedCanvas(_:label:cue:banner:)` commits pixels cleanly and supports Undo Guy round-trip.<br>3. **Cold-Launch `PendingOpenURLStore`:** Verify storing a URL before view mount drains exactly once and returns `nil` afterward. |
| **`KidsArtCoreTests` / `KidsArtUI`** | 4. **Cursor Geometry & Hotspot Audit:** Verify every `ToolID` (plus Eyedropper & Help Mode) produces a valid cursor with non-zero dimensions and hotspot strictly inside `[0, width] × [0, height]` (tested via a clean testable helper in `KidsArtCore` or `CanvasEngineTests`). |

---

## 4. Public Launch Plan (`v2.0.0` Ready-to-Ship Checklist)

### Stage A — Pre-Launch Hardening Sprint (Code Fixes & 121 Tests)
1. **Step 1 — Fix P0 Cursors, Off-Main-Thread Photo/Sobel & Cold-Launch URL Queue:**
   * Convert all 7 `ToolCursorFactory` cursors to non-flipped `flipped: false` AppKit drawing with verified top-left hotspots.
   * Offload `scaledToFill` + `toColoringPageLineArt` to `Task.detached`, add `applyPrecomputedCanvas`, route `.kidsArtConvertToColoringPage` and `.kidsArtCanvasTransform`, and add `PendingOpenURLStore` for Finder cold-launch double-click.
2. **Step 2 — Optimize GPU `MetalMixerRunner`, Fix `dwellTimer` & Harden `qa_smoke.sh`:**
   * Cache scratch `MTLTexture`s in `MetalMixerRunner` and align `mixerInvertKernel` `64.0/255.0` constants.
   * Auto-stop `dwellTimer` on `false` tick and `resignFirstResponder()`.
   * Add `codesign --verify --deep --strict` + `shasum -a 256` output to `Scripts/qa_smoke.sh`, and prune legacy `build/KidsArt-1.*.dmg` files.
3. **Step 3 — Add 4 Pre-Launch Regression Tests (+4 → 121 Total) & Sync Docs:**
   * Add GPU-vs-CPU parity, `applyPrecomputedCanvas`, `PendingOpenURLStore`, and cursor/hotspot tests.
   * Sync `README.md` (`121 tests`), `DEVELOPMENT_ROADMAP.md`, and `REMAINING_TASKS_AND_RELEASE_PLAN.md`.
4. **Step 4 — Final Verification & Clean `v2.0.0` Build:**
   * Run `swift test` (0 warnings, **121 / 121** pass), run `./Scripts/package_dmg.sh && ./Scripts/qa_smoke.sh`, capture `KidsArt-2.0.0.dmg` SHA-256, and live-launch `build/KidsArt.app`.

### Stage B — Public Distribution Steps (Maintainer Action When Publishing)
1. **Clean Git Tag & Release Notes:**
   * Commit final hardening fixes, tag `git tag -a v2.0.0 -m "KidsArt v2.0.0 — Flagship 2027 Native macOS Release"`, and push tag to GitHub.
2. **Signed & Notarized Universal Release (Optional with Apple Developer ID):**
   ```bash
   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" \
   NOTARY_PROFILE="kidsart-notary" \
   ./Scripts/package_dmg.sh --universal
   ./Scripts/qa_smoke.sh
   ```
3. **Publish GitHub Release & Update Homebrew Cask:**
   * Upload `build/KidsArt-2.0.0.dmg` to the `v2.0.0` GitHub Release.
   * Paste the printed `shasum -a 256` into `Packaging/kidsart.rb` (replacing `:no_check`) and open the Homebrew Cask PR.
4. **Verify Clean Install on a Fresh Mac / Guest Account:**
   * Mount `KidsArt-2.0.0.dmg`, drag `KidsArt.app` to `/Applications`, double-click a `.kidart` file from Finder to verify cold-launch, test Microphone permission prompt lazily on Sound Art / Voice Note, and test Small Kids Mode (`⌥⌘K`).
