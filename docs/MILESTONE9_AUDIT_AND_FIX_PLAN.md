# Milestone 9 (`v1.7.0`) Audit Report & Hardening Fix Plan

**Audit Date:** 2026-12-17  
**Scope:** Full audit of Milestone 9 (`v1.7.0`): `Option`-Alternate Electric Mixer modes (12 variants), Digital Puppets Solo/Duet/Trio ensemble + custom Paint backdrop + action-matched SFX, Stamp & Pattern Editor Pro (`Flip`, `Rotate 90°`, `From Moving Van`, tile-shift nudging, custom deletion), Wacky TV Theater mode & live looping synthesized soundtrack, +7 bonus clean-room stamps (42 built-in total), and +6 Idea Machine prompts (16 total).

---

## 1. Executive Summary

`KidsArt v1.7.0` builds cleanly with **0 compiler warnings**, passes **85 / 85 automated tests** across all 6 Swift packages (`StudioTimelineTests` 16, `StampKitTests` 6, `ProceduralBrushesTests` 8, `KidsArtCoreTests` 15, `CanvasEngineTests` 33, `AudioEngineTests` 7), and packages a `2.4 MB` native DMG installer (`build/KidsArt-1.7.0.dmg`).

A line-by-line engineering and UX audit of Milestone 9 uncovered **2 P0 visual/audio bugs**, **3 P1 data-safety & rendering bugs**, **2 P2 audio/UX polish items**, and **5 missing edge-case regression tests**.

---

## 2. Code & UX Audit Findings

### P0 — Visual Contrast & Wacky TV Playback Bugs
1. **`ElectricMixerEngine` `.invert` Alternate (Solarize) Collapses Black Ink and White Paper to Identical Black (`ElectricMixerEngine.swift:62-65`):**
   * The current formula `p.c >= 128 ? (255 &- p.c) &* 2 : p.c &* 2` maps **both** pure black `(0, 0, 0)` and pure white `(255, 255, 255)` to `(0, 0, 0)`! Running `Alt + Invert` on any black-on-white drawing or coloring book page makes the entire drawing vanish into solid black.
   * Additionally, `.kaleidoscopeFold` Alternate (`ElectricMixerEngine.swift:195-198`) swaps raw pixel offsets `lx` and `ly`; on non-square canvases (`16:9`) or edge-clipped Mini-Mixer regions where `height > width`, `bounds.minX + ly` clamps against `bounds.maxX - 1` and smears a flat stripe.
   * **Fix:**
     * Upgrade `Alt + Invert` to a high-contrast **Neon Chalkboard Solarize** that maps pure white paper (`> 245`) to deep midnight indigo (`#141036`), pure black outlines (`< 20`) to glowing electric cyan (`#00F5FF`), and solarizes midtone colors vibrantly—so every coloring page and doodle pops!
     * Normalize `(lx, ly)` proportionally against the quadrant `(halfW, halfH)` in `Alt + Kaleidoscope Fold` so 8-way diagonal mirroring stays crisp across `4:3`, `16:9`, and clipped edge Mini-Mixer circles.

2. **`WackyTVModalView` Click Mode Music Sync, Main-Thread WAV Re-Synthesis & Small-Display Clipping (`WackyTVModalView.swift:200, 251-273`):**
   * Toggling `waitForClickMode` from `false → true` while playback is paused (`isPlaying == false`) never invokes `syncSoundtrackPlayback()`, leaving Storybook mode silent until the user re-selects a track.
   * `syncSoundtrackPlayback()` re-synthesizes 3.6 seconds of 44.1 kHz PCM audio (~160k samples) synchronously on `@MainActor` on every Play/Pause click.
   * Theater mode hardcodes `.frame(width: 1160, height: 820)`, which can overflow vertically on 13" MacBook Air displays (`1440×900` logical points minus menu bar and Dock).
   * **Fix:**
     * Call `syncSoundtrackPlayback()` from `.onChange(of: waitForClickMode)` AND `.onChange(of: audioEngine.isMuted)` so muting/unmuting or switching into Click Mode immediately syncs live music.
     * Cache synthesized soundtrack WAV buffers by `StudioSoundtrackStyle` so Play/Pause and track toggles are instantaneous with zero main-thread hitch.
     * Clamp Theater sheet dimensions against `NSScreen.main?.visibleFrame` (e.g., `min(1160, visibleW - 80)` × `min(800, visibleH - 90)`) so Wacky TV Theater always fits cleanly on every Mac display.

### P1 — Data Safety, Sticker Cropping & Puppet Stage Layout
3. **Unconfirmed Permanent Deletion in `StampEditorSheet` & `PatternEditorSheet` (`StampEditorSheet.swift:233`, `PatternEditorSheet.swift:191`):**
   * Clicking **Delete Stamp** or **Delete Pattern** permanently deletes a child's custom 32×32 stamp or 16×16 pattern immediately with no confirmation dialog.
   * **Fix:** Add `.confirmationDialog("Delete Custom Stamp?")` and `.confirmationDialog("Delete Custom Pattern?")` before calling `deleteCustomStamp` / `deleteCustomPattern`.

4. **`StampItem.fromPixelBuffer` Does Not Auto-Crop Loose Moving Van Margins (`StampModel.swift:124-143`):**
   * When a child selects a small drawing with a loose Moving Van box and clicks **From Moving Van** in the Stamp Editor, all empty white padding around the drawing is included in the scale, shrinking the sticker into a tiny dot inside the 32×32 grid.
   * **Fix:** Compute the tight bounding box of visible (non-transparent / non-paper-white) pixels before aspect-fit scaling into `32×32` (with a crisp 1px breathing margin), and handle all-blank buffers safely without dividing by zero.

5. **Digital Puppets Trio Hand Overlap & Generic SlideShow Title (`DigitalPuppetsEngine.swift:323-328`, `DigitalPuppetsWorkspaceView.swift:209`):**
   * In **Trio** mode (`castCount == 3`), `scale = 0.68` with `slotsX = [22%, 50%, 78%]` allows the center puppet's outstretched hands (`cx ± 3*unit`) to slightly overlap the flanking co-stars' arms.
   * Sending a Duet or Trio performance to SlideShow still uses the solo title `"\(character.displayName) Show"`.
   * **Fix:** Tune Trio stage spacing to `scale = 0.62` and `slotsX = [19%, 50%, 81%]` with arm reach `2.5 * unit` in multi-puppet mode so all 3 puppets dance with crisp separation, and title SlideShow clips `"Duet Show"` / `"Puppet Trio Show"` when `castCount > 1`.

### P2 — Audio Safety & Documentation Alignment
6. **`KidsArtAudioEngine.playLoopingMusicWAV` Corrupt Data Safety (`KidsArtAudioEngine.swift:158-172`):**
   * Verify empty/corrupt WAV data fails gracefully without leaving stale `musicPlayer` references, and confirm toggling `isMuted = true` stops looping music cleanly.
7. **Documentation Alignment:**
   * Sync [docs/UI_UX_SPEC.md](UI_UX_SPEC.md) with `StampEditorSheet` (`Flip`, `90°`, `From Moving Van`, confirmed Delete) and `PatternEditorSheet` (`Flip`, `Shift →/↓`, confirmed Delete).
   * Add `v1.7.1` hardening entry in [docs/DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) and link `MILESTONE9_AUDIT_AND_FIX_PLAN.md` in [README.md](../README.md) with the final **90-test** count.

---

## 3. Test Coverage Gap Analysis (+5 New Regression Tests → 90 Total)

| Target | New Test Cases |
| :--- | :--- |
| **`ProceduralBrushesTests`** | 1. `Alt + Invert` (Neon Chalkboard) keeps pure black and pure white visually distinct (`pixelBlack != pixelWhite`), and `Alt + Kaleidoscope Fold` handles widescreen `16:9` and tall edge-clipped Mini-Mixer bounds cleanly without smearing or crashes. |
| **`StampKitTests`** | 2. `StampItem.fromPixelBuffer` auto-crops loose white margins around a small shape so it fills the 32×32 stamp cleanly, and returns an empty transparent stamp safely on an all-blank buffer. |
| **`StudioTimelineTests`** | 3. `DigitalPuppetsSession.renderPerformanceFrames` preserves `castCount == 3` Trio cast & `customBackdrop` across all exported frames, and `activeCast` clamps out-of-range `castCount` values (`0 → 1`, `99 → 3`). |
| **`CanvasEngineTests`** | 4. `MovingVanFloatingSelection.maskedPixelBuffer()` clears masked-out bounding corners of a Magic Wand selection to `.clear` (`a == 0`), preserving exact silhouette transparency when converted into a Rubber Stamp. |
| **`AudioEngineTests`** | 5. `KidsArtAudioEngine.playLoopingMusicWAV` safely ignores empty/corrupt WAV data and toggling `isMuted = true` cleanly stops active looping playback. |

---

## 4. Brainstorming — Optional Next Horizon Ideas (Post-`v1.7.1`)

Once `v1.7.1` lands, KidsArt covers 100% of classic *Kid Pix 1.0 / 2.0 / Studio* plus modern 2027 macOS integrations. High-value ideas for future milestones (`v1.8+`):
* **Classroom Coloring Book Pack Export:** One-click multi-page printable PDF exporting all 7 Coloring Pages as a stapled printable activity booklet.
* **Custom Stamp / Pattern Share Bundles (`.kidstamp`):** Drag-and-drop import/export of custom stamps and 16×16 patterns between Macs in a classroom.
* **Quick Look Thumbnail Extension (`QLThumbnailProvider`):** Native Finder icon previews for `.kidart` and `.kidshow` files directly in macOS Finder & Spotlight.
* **Undo History Visual Filmstrip Peek:** Optional parent/teacher popover showing thumbnails of the last 10 Undo Guy steps for effortless jump-back.
* **Localization Pack (Spanish / French / Japanese):** Translate tool tooltips, *Idea Machine* prompts, and *Talking Alphabet* speech presets for international classrooms.

---

## 5. Prioritized Fix Plan (`v1.7.1` Hardening & Polish)

1. **Step 1 — Fix Electric Mixer Alt Math & Auto-Cropping Stamp Conversion (P0/P1):**
   * Upgrade `.invert` alternate to high-contrast Neon Chalkboard Solarize and normalize `.kaleidoscopeFold` alternate coordinates in `ElectricMixerEngine.swift`.
   * Add tight bounding-box auto-cropping + all-blank guard in `StampItem.fromPixelBuffer(_:)` (`StampModel.swift`).
2. **Step 2 — Harden Wacky TV, Digital Puppets & Editor Confirmations (P0/P1/P2):**
   * Sync `waitForClickMode` and `audioEngine.isMuted` changes in `WackyTVModalView.swift`, cache synthesized soundtrack WAVs per style, and clamp Theater sheet dimensions to `NSScreen.main?.visibleFrame`.
   * Add delete confirmation dialogs to `StampEditorSheet.swift` and `PatternEditorSheet.swift`.
   * Refine Digital Puppets Trio spacing (`scale = 0.62`, `[19%, 50%, 81%]`) in `DigitalPuppetsEngine.swift` and Duet/Trio SlideShow clip titles in `DigitalPuppetsWorkspaceView.swift`.
3. **Step 3 — Add 5 New Regression Tests (+5 → 90 Total) & Sync Docs:**
   * Add tests in `ProceduralBrushesTests`, `StampKitTests`, `StudioTimelineTests`, `CanvasEngineTests`, and `AudioEngineTests`.
   * Bump `Packaging/Info.plist` (`1.7.1` / `171`) and sync `docs/UI_UX_SPEC.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `README.md`.
4. **Step 4 — Verify 90 Tests, Build `v1.7.1` DMG & Live Smoke-Test:**
   * Run `swift test` (0 warnings, **90 / 90** pass), build `build/KidsArt-1.7.1.dmg`, and verify live `KidsArt.app` launch.
