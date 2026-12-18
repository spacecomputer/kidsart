# Milestones 9–10 (`v1.7.0` – `v1.8.0`) Audit Report & Hardening Fix Plan

**Audit Date:** 2026-12-18  
**Scope:** End-to-end engineering, UX, security, test, and documentation audit of Milestones 9 (`v1.7.0` / `v1.7.1`) and 10 (`v1.8.0`): `Option`-Alternate Electric Mixers, Digital Puppets 1–3 cast ensemble + Paint backdrop, Stamp & Pattern Editor Pro, Wacky TV Theater & live soundtrack, Coloring Book Pack multi-page PDF exporter, `.kidstamp` shareable custom asset packs (`CustomAssetPackCodec`), Undo Guy History Peek (`jumpToUndoStep`), and 4 new scenes (*Treehouse*, *Butterflies*, *Coral Reef*, *Candy Land*).

---

## 1. Executive Summary

`KidsArt v1.8.0` compiles with **0 warnings**, passes **94 / 94 automated tests** across all 6 Swift packages (`StudioTimelineTests` 17, `StampKitTests` 7, `ProceduralBrushesTests` 10, `KidsArtCoreTests` 15, `CanvasEngineTests` 37, `AudioEngineTests` 8), and packages a `2.4 MB` native DMG installer (`build/KidsArt-1.8.0.dmg`).

A rigorous line-by-line audit of Milestones 9–10 uncovered **3 P0 interactive/crash/data-safety bugs**, **3 P1 kiosk/UX/history bugs**, **1 P2 documentation drift item (`ARCHITECTURE.md`)**, and **5 missing edge-case regression tests**.

---

## 2. Code, Security & UX Audit Findings

### P0 — Interactive Hit-Testing, Crash Prevention & Atomic PDF Export
1. **`UndoGuyView` History Popover Button Stretches Across the Entire Undo Guy Hit Target (`BottomOptionsTray.swift:937-951`):**
   * The top-left History clock `Button` applies `.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)` *directly on the `Button`* inside `ZStack(alignment: .topTrailing)`. That expands the History button's frame over 100% of `UndoGuyView`, overlapping Undo Guy's click area and anchoring the `.popover` to the full dock tile instead of the small clock icon!
   * **Fix:** Move the History clock button into an `.overlay(alignment: .topLeading)` with a compact `24×24` frame (and hide/disable it cleanly if desired, keeping Undo Guy's main 1-click surface 100% unobstructed!).

2. **`CustomAssetPackCodec` & `CanvasSession.importCustomAssetPack` Precondition Crash / Unbounded Input Risk (`CustomAssetPackCodec.swift:51-62, 89-116`):**
   * `StampItem` relies on synthesized `Codable` decoding, which bypasses `StampItem.init(id:name:category:pixels:isCustom:)` (`precondition(pixels.count == 4096)`). If a caller passes an unvalidated `CustomAssetPack` directly to `importCustomAssetPack(_:)` with a malformed stamp pixel array, `StampItem(...)` on line 93 triggers a fatal `precondition` crash!
   * `CustomAssetPackCodec.decode` also accepts arbitrarily large files and unbounded stamp/pattern counts with no size cap.
   * **Fix:**
     * Guard `rawStamp.pixels.count == StampItem.gridSize * StampItem.gridSize * 4` and `rawPattern.rows.count == 16` inside **both** `CustomAssetPackCodec.decode` and `CanvasSession.importCustomAssetPack(_:)` (skipping malformed items safely—zero crashes!).
     * Cap `.kidstamp` input size (`<= 16 MB`) and imported pack items (`<= 256` stamps and `<= 256` patterns per file) to prevent memory DoS from malformed files.

3. **`KidsArtBundleCodec.exportColoringBookPackPDF` Non-Atomic Direct Write, Missing Parent Dir, Force-Unwrap & Re-Entrancy (`BundleCodec.swift:126-231`, `KidsArtWorkspaceView.swift:785-805`):**
   * `CGContext(url as CFURL, ...)` writes directly to `url` without ensuring parent directories exist and without atomic temp-file replacement—leaving a half-written corrupt PDF on disk if any page fails.
   * `drawCenteredPDFText` force-unwraps `CFAttributedStringCreate(...)!`.
   * Clicking **File → Export Coloring Book Pack (PDF)…** twice rapidly can spawn concurrent exports.
   * **Fix:**
     * Create parent directories (`createDirectory`), render to a temporary `.pdf` URL in `FileManager.default.temporaryDirectory`, close the PDF context cleanly, and atomically move/replace `url` (`replaceItemAt` / `moveItem`).
     * Remove the `!` force-unwrap in `drawCenteredPDFText` (`guard let attrStr = ... else { return }`).
     * Add `@State private var isExportingColoringBook = false` re-entrancy guard in `KidsArtWorkspaceView.exportColoringBookPackPDF()`.

### P1 — Kiosk Integrity, File Open Parity & Undo History Accuracy
4. **Small Kids Mode Kiosk Guard on `openDocumentURL` & `.kidstamp` Missing from `File → Open…` (`KidsArtWorkspaceView.swift:678-705`):**
   * `openDocumentURL(_:)` guards `.kidstamp` when `smallKidsMode.isActive == true`, but does **not** guard `.kidart`, `.kidshow`, or `.png`—meaning an external Finder double-click (`.onOpenURL`) could hijack a toddler's locked Small Kids Mode session!
   * `File → Open…` (`openBundle()`) lists `.kidart`, `.kidshow`, and `.png`, omitting `.kidstamp` even though `openDocumentURL` supports `.kidstamp`.
   * **Fix:** Add `guard !smallKidsMode.isActive else { return }` at the top of `openDocumentURL(_:)` and `openBundle()`, and include `UTType(filenameExtension: CustomAssetPackCodec.fileExtension)` in `openBundle().allowedContentTypes`.

5. **`TileDeltaUndoStack.historyEntries` Misleading `"Starting Canvas"` Label After Trimming Past `maxSteps` (`UndoHistory.swift:56-103`):**
   * Once a child performs > 40 strokes, the oldest frames are dropped (`undoFrames.removeFirst(...)`), yet step `0` still claims `"Starting Canvas"` even though jumping to step `0` restores stroke #5 rather than the blank canvas.
   * **Fix:** Track `private var didTrimHistory = false` (set when `undoFrames` trims oldest frames, reset in `clear()`), and label step `0` `"Earlier State (oldest kept)"` once trimmed vs. `"Starting Canvas"` before trimming.

6. **Incomplete Multi-Region Paint Can Verification on Milestone 10 Coloring Pages (`BackgroundGenerator.swift:443-512`):**
   * Current `v1.8.0` test checks 2 regions on `.treehouseFort` and 2 on `.butterflyGarden`, leaving the roof triangle, leafy canopy, door, sun, lower butterfly wings, head, and garden flowers untested for flood-fill leaks.
   * **Fix:** Add an exhaustive multi-region Paint Can containment test covering every enclosed sub-region of `.treehouseFort` and `.butterflyGarden`.

### P2 — Documentation Drift
7. **Outdated Topology & Feature Notes in `docs/ARCHITECTURE.md` (`ARCHITECTURE.md:26-55`):**
   * `ARCHITECTURE.md` still stops at `MILESTONES_4_TO_7_AUDIT_AND_FIX_PLAN.md` and omits `.kidstamp` (`CustomAssetPackCodec`), `exportColoringBookPackPDF`, `UndoHistoryEntry` / `jumpToUndoStep`, `Option`-Alternate Electric Mixers, Digital Puppets 1–3 ensemble, and Wacky TV Theater + live music.
   * **Fix:** Sync `docs/ARCHITECTURE.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `README.md` (linking `MILESTONES_9_TO_10_AUDIT_AND_FIX_PLAN.md` and updating to `v1.8.1` with **99 automated tests**).

---

## 3. Test Coverage Gap Analysis (+5 New Regression Tests → 99 Total)

| Target | New Test Cases |
| :--- | :--- |
| **`ProceduralBrushesTests`** | 1. Exhaustive multi-region Paint Can containment across **all** enclosed shapes of `.treehouseFort` (canopy leaves, triangle roof, cabin, window, door, trunk, sun) and `.butterflyGarden` (all 4 wings, wing spots, torso, head, both garden flowers). |
| **`CanvasEngineTests`** | 2. `KidsArtBundleCodec.exportColoringBookPackPDF` throws `encodingFailed` on empty `scenes`, creates missing parent directories automatically, and atomically overwrites an existing PDF file cleanly.<br>3. `CustomAssetPackCodec.encode` throws `emptyPack` on empty packs, `decode` throws `invalidPackFormat` on invalid JSON and enforces the `<= 16 MB` / `<= 256` item caps.<br>4. `CanvasSession.importCustomAssetPack` safely skips malformed `Pattern16x16` (`rows.count != 16`) and malformed JSON-decoded stamps without crashing on `precondition`.<br>5. `TileDeltaUndoStack` updates step `0` label from `"Starting Canvas"` to `"Earlier State (oldest kept)"` after exceeding `maxSteps` and resets cleanly on `clear()`. |

---

## 4. Brainstorming — Future Roadmap Ideas (Post-`v1.8.1`)

With `v1.8.1` delivering **99 automated tests**, 100% classic *Kid Pix 1.0/2.0/Studio* parity, and classroom activity/sharing workflows, strong candidates for **Milestone 11 (`v1.9.0`)** include:
* **International Classroom Localization Pack (`es`, `fr`, `ja`):** Switchable UI & **Talking Alphabet / Idea Machine** language presets (using macOS `AVSpeechSynthesisVoice` locales so kids can hear letters and drawing prompts in English, Spanish, French, or Japanese!).
* **Quick Look & Thumbnail Generator Script / Preview Helper:** Generate high-DPI Finder cover previews inside `.kidart` and `.kidshow` packages (`preview.png` / `QuickLook/Thumbnail.png`) so Finder Cover Flow & Quick Look display rich artwork thumbnails automatically.
* **Custom Background Photo Import (`Goodies → Import Photo as Backdrop…`):** Let kids import any photo (PNG/JPEG/HEIC) scaled cleanly to fill the canvas as a traceable/paintable backdrop—plus a **Coloring Page Line-Art Filter** (Sobel edge detector) that turns *any* photo into a black-and-white Paint-Can coloring sheet!
* **Moopies & Stampimator Quick-Send to Gallery:** Save animated Moopie/Stampimator posters directly into `ArtworkGalleryStore`.

---

## 5. Prioritized Fix Plan (`v1.8.1` Hardening & Polish)

1. **Step 1 — Fix P0 Undo Guy Hit-Testing & Hardened `.kidstamp` / PDF Codecs:**
   * Move `UndoGuyView`'s History clock button into a compact `.overlay(alignment: .topLeading)` in `BottomOptionsTray.swift`.
   * Harden `CustomAssetPackCodec.swift` (`<= 16 MB` size cap, `<= 256` item cap, malformed-pixel/row guards in both `decode` and `importCustomAssetPack`).
   * Make `KidsArtBundleCodec.exportColoringBookPackPDF` create parent directories, write atomically via temp file, and remove the `!` force-unwrap.
2. **Step 2 — Kiosk Guard, File Open Parity & Undo History Trim Label (P1):**
   * Guard `openDocumentURL` & `openBundle` against `smallKidsMode.isActive`, add `.kidstamp` to `openBundle().allowedContentTypes`, and add `isExportingColoringBook` re-entrancy guard in `KidsArtWorkspaceView.swift`.
   * Track `didTrimHistory` in `TileDeltaUndoStack` (`UndoHistory.swift`) so step `0` accurately labels `"Earlier State (oldest kept)"` once trimmed.
3. **Step 3 — Add 5 New Regression Tests (+5 → 99 Total) & Sync All Docs:**
   * Add tests to `ProceduralBrushesTests.swift` (+1 → 11) and `CanvasEngineTests.swift` (+4 → 41).
   * Bump `Packaging/Info.plist` (`1.8.1` / `181`) and sync `docs/ARCHITECTURE.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `README.md`.
4. **Step 4 — Verify 99 Tests, Build `v1.8.1` DMG & Live Smoke-Test:**
   * Run `swift test` (0 warnings, **99 / 99** pass), build `build/KidsArt-1.8.1.dmg`, and verify live `KidsArt.app` launch.
