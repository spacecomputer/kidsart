# Milestone 8 (`v1.6.0`) Audit Report & Hardening Fix Plan

**Audit Date:** 2026-12-17  
**Scope:** Full audit of Milestone 8 (`v1.6.0`): `ArtworkGalleryStore` & `ArtworkGallerySheet`, Finder Drag-and-Drop, Classic 1-Click Undo Guy Toggle, `Option`-Rainbow Wacky Brushes, 2 new Coloring Pages (*Pirate Ship*, *Robot Lab*), 2 new Stampscapes (*Snowy Hills*, *Rainbow Sky*), and 2 new Hidden Pictures (*Pirate Ship*, *Giant Squid*).

---

## 1. Executive Summary

`KidsArt v1.6.0` builds cleanly with **0 compiler warnings**, passes **74 / 74 automated tests** across all 6 Swift packages, and packages a `2.3 MB` native DMG installer (`build/KidsArt-1.6.0.dmg`).

A line-by-line engineering audit of Milestone 8 surfaced **2 P0 data-safety / memory bugs**, **3 P1 kiosk-lock / thread-safety / UX bugs**, **2 P2 polish opportunities**, **5 missing regression test cases**, and **minor documentation updates** in `UI_UX_SPEC.md`, `DEVELOPMENT_ROADMAP.md`, and `README.md`.

---

## 2. Code & UX Audit Findings

### P0 — Data Safety, Collision & Memory Bugs
1. **`ArtworkGalleryStore.saveToGallery` Same-Second Collision & Path-Traversal / Dotfile Sanitization (`ArtworkGalleryStore.swift:59-70`):**
   * Filenames use 1-second granularity (`yyyyMMdd-HHmmss`): clicking **"Save Current"** twice within one second silently overwrites the first drawing.
   * Sanitization replaces `/` and `:`, but does not strip leading `.` (creating hidden dotfiles skipped by `.skipsHiddenFiles`), backslashes `\`, or `..` traversal sequences.
   * **Fix:** Sanitize filenames strictly (strip leading dots, remove `..`, replace `/`, `:`, `\` with `-`) and append a collision counter (`-2`, `-3`, …) whenever `FileManager.default.fileExists(atPath: targetURL.path)` is true.
2. **Unconfirmed Permanent Delete & Full-Resolution Thumbnail RAM Spike in `ArtworkGallerySheet` (`ArtworkGallerySheet.swift:121, 183-190`, `ArtworkGalleryStore.swift:117`):**
   * Clicking the trash button immediately calls `FileManager.default.removeItem` with **no confirmation dialog** and **no macOS Trash recovery**—a single accidental tap permanently erases a child's artwork!
   * `ArtworkGalleryStore.scan` loads raw full-resolution `1600×1200` / `1920×1080` PNG bytes for every card, and `ArtworkGallerySheet` re-decodes `NSImage(data:)` inside SwiftUI `body` on every redraw.
   * **Fix:**
     * Move deleted drawings safely to **macOS Trash** (`FileManager.default.trashItem(at:resultingItemURL:)`, falling back to `removeItem` only when Trash is unsupported such as `/tmp` in tests) and add a `.confirmationDialog` before deleting in `ArtworkGallerySheet`.
     * Generate fast downscaled `<= 360px` PNG thumbnails via `CGImageSourceCreateThumbnailAtIndex` inside `ArtworkGalleryStore.scan` (background thread) so 50+ gallery artworks stay lightweight and scroll smoothly at 120 fps.

### P1 — Kiosk Integrity, Thread Safety & UX Bugs
3. **Small Kids Mode Gaps: `saveNow` Missing `voiceNoteWAV` + Gallery Shortcut & Drag-and-Drop Bypass (`SmallKidsModeController.swift:122`, `KidsArtWorkspaceView.swift:66-76`):**
   * `scheduleAutosave` now saves `voiceNoteWAV`, but `saveNow(session:)` still omits `voiceNoteWAV`.
   * While `smallKidsMode.isActive == true`, pressing `⇧⌘G` still opens `ArtworkGallerySheet` (exposing Delete controls & TextField) and Finder drag-and-drop is still active over the kiosk lock.
   * **Fix:** Pass `voiceNoteWAV: session.voiceNoteWAV` inside `saveNow(session:)`, and block `.kidsArtOpenGallery` and `handleDroppedFileProviders` while `smallKidsMode.isActive` is `true`.
4. **Non-Thread-Safe `NSImage(contentsOf:)` Off-Main-Thread in Finder Drop (`KidsArtWorkspaceView.swift:831-839`):**
   * `handleDroppedFileURL` currently creates `NSImage` + `tiffRepresentation` + `NSBitmapImageRep` → PNG inside `Task.detached`, doing 3 redundant image re-encodes and touching AppKit's `NSImage` off `@MainActor`.
   * **Fix:** Add `PixelBuffer.fromImageData(_ data: Data, preserveTransparency: Bool = false)` backed directly by thread-safe `ImageIO` (`CGImageSourceCreateWithData`, which natively decodes PNG, JPEG, TIFF, HEIC, GIF, WebP, and BMP in one zero-AppKit pass) and use it in `handleDroppedFileURL`.
5. **Undo Guy Label Doesn't Indicate `"Redo!"` in Classic 1-Click Mode (`BottomOptionsTray.swift:874`):**
   * When `classicUndoGuyToggleMode == true` and the user clicks Undo Guy once, the *next* click will Redo, yet the label still says `"Undo Guy"` instead of `"Redo!"`.
   * **Fix:** Compute `nextClickIsRedo = (session.classicUndoGuyToggleMode && session.lastUndoWasUndo && session.canRedo) || (!session.canUndo && session.canRedo)` and display `"Redo!"` accordingly.

### P2 — Persistence & Polish
6. **Persist `Classic 1-Click Undo Guy` Preference via `@AppStorage` (`KidsArtApp.swift`):**
   * Persist `KidsArt.classicUndoGuyToggleMode` in `KidsArtApp` via `@AppStorage` (synced to `session.classicUndoGuyToggleMode` on appear/change) so classrooms keep their preferred Undo Guy behavior across launches while keeping unit-test `CanvasSession` instances 100% isolated.
7. **Multi-Region Flood-Fill Verification on New Coloring Pages:**
   * Verify *every* enclosed region of `.pirateShip` (hull, sail, cabin, sun) and `.robotWorkshop` (head, belly screen, arms, legs) holds Paint Can fills cleanly without leaks.

---

## 3. Test Coverage Gap Analysis (+5 New Regression Tests → 79 Total)

| Target | New Test Cases |
| :--- | :--- |
| **`KidsArtCoreTests`** | 1. `PixelBuffer.fromImageData` decodes both PNG (with transparency preserved) and JPEG data via thread-safe `ImageIO` without AppKit. |
| **`ProceduralBrushesTests`** | 2. Multi-region Paint Can containment across all enclosed shapes of `.pirateShip` (hull, sail, cabin, sun) and `.robotWorkshop` (head, screen, arms, legs).<br>3. `Option`-key alternate rainbow mode across multiple Wacky Brushes (`.pineTree`, `.soapBubbles`, `.sprayCan`) preserving `baseColor`. |
| **`CanvasEngineTests`** | 4. `ArtworkGalleryStore.saveToGallery` rapid same-second saves create distinct non-overwriting bundles, sanitize `"../bad"` and `".hidden"` titles safely, and produce downscaled thumbnails (`<= 360px`).<br>5. `ArtworkGalleryStore.deleteEntry` safely removes entries even from non-Trash temporary directories. |

---

## 4. Documentation Alignment Updates

1. **[docs/UI_UX_SPEC.md](UI_UX_SPEC.md):** Document **My Artwork Gallery (`⇧⌘G`)**, **Finder Drag-and-Drop**, and **Classic 1-Click Undo Guy Mode**.
2. **[docs/DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md):** Add `v1.6.1` hardening bullet under Milestone 8 with exact final test count (`79` tests).
3. **[README.md](../README.md):** Link `MILESTONE8_AUDIT_AND_FIX_PLAN.md` in the Documentation Suite table and bump to `v1.6.1` (`79` tests).

---

## 5. Prioritized Fix Plan (`v1.6.1` Hardening & Polish)

1. **Step 1 — Core & Gallery Store Hardening (P0/P1):**
   * Add `PixelBuffer.fromImageData(_:preserveTransparency:)` (thread-safe `ImageIO` decoder for PNG/JPEG/HEIC/TIFF/GIF) and delegate `fromPNGData` to it.
   * Harden `ArtworkGalleryStore`: strict filename sanitization (no leading `.`, `..`, `\`), collision-proof unique filenames (`-2`, `-3`), downscaled `<= 360px` thumbnails via `CGImageSourceCreateThumbnailAtIndex`, and Trash-first deletion (`trashItem` with `removeItem` fallback).
2. **Step 2 — UI, Kiosk & Preference Fixes (P0/P1/P2):**
   * Add delete confirmation dialog in `ArtworkGallerySheet`.
   * Pass `voiceNoteWAV` in `SmallKidsModeController.saveNow`, and block Gallery & Drag-and-Drop when `smallKidsMode.isActive`.
   * Switch `handleDroppedFileURL` to thread-safe `PixelBuffer.fromImageData` (zero `NSImage` off-main-thread).
   * Fix `UndoGuyView` `"Redo!"` label in Classic 1-Click Mode and persist `classicUndoGuyToggleMode` via `@AppStorage` in `KidsArtApp`.
3. **Step 3 — Add 5 New Regression Tests (+5 → 79 Total) & Sync Docs:**
   * Add tests in `KidsArtCoreTests`, `ProceduralBrushesTests`, and `CanvasEngineTests`.
   * Sync `docs/UI_UX_SPEC.md`, `docs/DEVELOPMENT_ROADMAP.md`, `README.md`, and bump `Packaging/Info.plist` (`1.6.1` / `161`).
4. **Step 4 — Verify Tests, Build `v1.6.1` DMG & Live Launch Check:**
   * Run `swift test` (0 warnings, **79/79** pass), build `build/KidsArt-1.6.1.dmg`, and smoke-test live `KidsArt.app`.
