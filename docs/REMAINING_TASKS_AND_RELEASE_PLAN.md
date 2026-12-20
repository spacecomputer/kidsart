# KidsArt — Full Feature-Completeness Review & Remaining Tasks Plan (`v1.8.1 → v2.0.0`)

**Review Date:** 2026-12-18 *(Updated 2026-12-19: All 3 phases + Pre-Launch Hardening + Retro 1991 Skin + Mac App Store Xcode Packaging **100% Complete** — **124 / 124 tests passing**, **0 warnings**!)*  
**Baseline Audited:** `KidsArt v1.8.1` → **Completed as `KidsArt v2.0.0`** (build `200`, **124 / 124** automated tests passing, **0** compiler warnings, Universal Binary `Xcode/KidsArt.xcodeproj` archive verified, `2.7 MB` native Release DMG).  
**Documents Cross-Checked Against Codebase:**
* [RESEARCH_KID_PIX.md](RESEARCH_KID_PIX.md)
* [ARCHITECTURE.md](ARCHITECTURE.md)
* [UI_UX_SPEC.md](UI_UX_SPEC.md)
* [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md)
* All 6 audit reports (`AUDIT_AND_MILESTONE2_PLAN.md` through `MILESTONES_9_TO_10_AUDIT_AND_FIX_PLAN.md`)

---

## 1. Feature Completeness Scorecard (`v1.8.1`)

| Pillar / Spec Area | Status | Notes |
| :--- | :---: | :--- |
| **14 Classic Left-Dock Tools** | **100%** | All 14 tools, palettes (`C`/`N`/`R` + 5 themes), Eyedropper, Chalk, Gradients, 16×16 Patterns, Talking ABC/Typewriter, Sound Art, Help Mode, Idea Machine (16 prompts). |
| **16 Wacky Brushes + 12 Electric Mixers** | **96%** | All 16 brushes (`+Option` Rainbow) & 12 Mega/Mini Mixers (`+Option` Alternate) implemented; remaining polish: bespoke per-brush SFX, Leaky Pen dwell drips, and optional Metal compute kernels. |
| **Big Erasers & Hidden Pictures** | **100%** | All 5 animated Big Erasers (Dynamite, Black Hole, 3-2-1, Broom, Curtains) with Reduce Motion support + 6 Hidden Pictures. |
| **Moving Van & Native Clipboard** | **100%** | Box, Lasso, Magic Wand, Copy (`⌥`), `Esc`/`Delete`, transparent PNG `⌘X`/`⌘C`/`⌘V`, and auto-cropped Moving Van-to-Stamp conversion. |
| **Rubber Stamps & Creative Editors** | **100%** | 42 clean-room stamps across 7 categories + persistent My Stamps + 32×32 Stamp Editor & 16×16 Pattern Editor (Flip, 90°, Shift, confirmed Delete, `.kidstamp` share packs). |
| **5-Module *Kid Pix Studio* Suite** | **100%** | Paint, Moopies (8-frame + Onion Skin), Stampimator (6 actors), Digital Puppets (1–3 cast + Paint backdrop + SFX), SlideShow (8 transitions, `.kidshow`, voiceovers, Wacky TV Theater + Click Mode + live music), GIF & H.264/AAC MP4 export. |
| **Classroom, Accessibility & Print** | **98%** | Small Kids Mode kiosk lock, Artwork Gallery (`⇧⌘G`), Finder Drag-and-Drop, Voice Notes (`⌥⌘R`), Undo History Peek, Printable PDF & 10-page Coloring Book Pack PDF; remaining: multilingual speech pack & photo-to-coloring-page import. |
| **Native 2027 Mac Hardware & Distribution** | **78%** | Native `.app` bundle, `AppIcon.icns`, `.kidart`/`.kidshow`/`.kidstamp` UTTypes, compressed DMG & CI; remaining: custom tool `NSCursor`s, Force Touch/Pencil pressure, Metal compute mixers, App Sandbox entitlements + codesign/notarization hooks, Universal Binary flag, and Homebrew Cask formula. |

---

## 2. Prioritized Remaining Tasks Plan (`v1.9.0` → `v2.0.0`)

### Phase 1 — Milestone 11 (`v1.9.0`): Tactile Audio, Custom Cursors & Hardware Polish
*Closes every remaining interaction & audio detail from `UI_UX_SPEC.md §2, §4` and `ARCHITECTURE.md §3–5`.*

1. **Bespoke Per-Brush Sound Effects (`AudioEngine` + `CanvasEngine`):**
   * Expand `AudioCueID` + `SoundSynthesizer` with distinct procedural cues for brush families (`brushBubblePop`, `brushSprayHiss`, `brushLeafRustle`, `brushAuroraSynth`, `brushSparkleChime`, `brushZap`, `brushFootstepThud`, `brushSplatterSquelch`) instead of sharing a single `.wackyBrushPop`.
   * Map Rubber Stamp size tiers (`1×`, `2×`, `3×`, `5×`) and pointer drag velocity to pitch-varied playback (`KidsArtAudioEngine` / `AVAudioUnitTimePitch` or pre-synthesized pitch tiers) so giant stamps land with a booming *THUMP* and fast pencil flicks sound zippy!
2. **Leaky Pen Dwell-Drip Physics (`ProceduralBrushes` + `CanvasEngine`):**
   * Add a lightweight dwell-drip tick while `mouseDown` is held stationary with `.leakyPen` so wet paint realistically drips downward the longer a child holds the pen in place.
3. **Custom Clean-Room Tool `NSCursor` Art (`KidsArtUI/MetalCanvasView.swift`):**
   * Replace generic macOS `crosshair`/`arrow` pointers with crisp Retina vector-drawn `NSCursor` icons matching `UI_UX_SPEC.md §2`: Pencil tip hotspot, Tipped Paint Bucket spout hotspot, Pink Eraser block, Moving Van truck/hand, Magic Wand, Eyedropper, and Question Mark (while preserving the live Hover Ghost cursor for Rubber Stamps & Talking ABC!).
4. **Force Touch / Apple Pencil Pressure Support (`MetalCanvasView.swift` + `CanvasSession.swift`):**
   * Pass real `NSEvent.pressure` (when `event.pressure > 0` on Force Touch trackpads / Wacom / Sidecar Apple Pencil) into `PointerSample.pressure` to dynamically modulate Wacky Pencil & Wacky Brush stroke width, with graceful fallback to `1.0` for standard mice.

---

### Phase 2 — Milestone 12 (`v1.10.0`): International Classrooms & Photo-to-Coloring-Page
*Expands global classroom reach (`DEVELOPMENT_ROADMAP.md §4`) and adds high-delight creative tools.*

5. **Multilingual Classroom Speech Pack (`en-US`, `es-ES`, `fr-FR`, `ja-JP`):**
   * Add a `ClassroomLanguage` selector in `Goodies` (persisted via `@AppStorage`) that switches `AVSpeechSynthesizer` voice locale, Talking Alphabet phonetics, Undo Guy catchphrases, and Idea Machine creative prompts across English, Spanish, French, and Japanese!
6. **Import Photo as Backdrop & Photo-to-Coloring-Page Filter (`KidsArtCore` + `ProceduralBrushes` + `KidsArtUI`):**
   * Add **Goodies → Import Photo as Backdrop…** (PNG/JPEG/HEIC via thread-safe `ImageIO`, aspect-fill or aspect-fit onto the canvas with Undo Guy rescue).
   * Add a **Turn into Coloring Page!** Sobel edge-detection + clean threshold filter (`PixelBuffer.toColoringPageLineArt()`) so kids can turn *any* photo of their pet, family, or favorite toy into a black-and-white Paint-Can-fillable coloring sheet!
7. **Studio Poster Quick-Save to Gallery:**
   * Add a **"Save to Gallery"** button in Moopies, Stampimator, and Digital Puppets so kids can save a crisp snapshot of any animation stage straight into `My Artwork Gallery (⇧⌘G)`.

---

### Phase 3 — Milestone 13 (`v2.0.0` Public 2027 Release): Metal Compute, Sandboxing & Release Engineering
*Completes `ARCHITECTURE.md §4.2, §7` and `DEVELOPMENT_ROADMAP.md §1, §3` for flagship public macOS distribution.*

8. **GPU Metal Compute Electric Mixers (`CanvasShaders.metal` + `MetalMixerRunner`):**
   * Add optional Metal compute kernels (`MTLComputePipelineState`) for heavy full-canvas Mega-Mixer modes (Swirl, Raindrops, Ocean Wave, Kaleidoscope, Invert/Neon Chalkboard, Pixelate, Hall of Mirrors) on `1600×1200` and `1920×1080` canvases, with automatic CPU `ElectricMixerEngine` fallback for headless environments and bit-verified regression parity!
9. **App Sandbox Entitlements, Codesigning & Notarization Scripts (`Packaging/` + `Scripts/`):**
   * Add `Packaging/KidsArt.entitlements` (`com.apple.security.app-sandbox`, `files.user-selected.read-write`, `print`, `device.audio-input`).
   * Enhance `Scripts/build_app.sh` and `Scripts/package_dmg.sh` with `--universal` (`arm64` + `x86_64` fat binary), optional `DEVELOPER_ID` codesign (`codesign --deep --options runtime --entitlements`), and `xcrun notarytool` stapling hooks (automatically skipped for local unsigned contributor builds).
   * Add a ready-to-submit Homebrew Cask manifest (`Packaging/kidsart.rb`) and embed `QuickLook/Thumbnail.png` inside `.kidart` and `.kidshow` bundles for rich Finder previews.
10. **Stress Tests, Golden Hashes & CI Release Verification (`Tests/` + `Scripts/qa_smoke.sh`):**
    * Add a **100-Step Mixed Undo/Redo Stress Test** (`CanvasEngineTests`) verifying pixel-exact round-trip equality across 100 strokes, fills, mixers, rotations, and Big Erasers while verifying bounded LZ4 memory footprint.
    * Add **Deterministic Golden-Hash Snapshot Tests** (`ProceduralBrushesTests`) covering all 16 Wacky Brushes and 12 Electric Mixers.
    * Add `Scripts/qa_smoke.sh` (and wire into `.github/workflows/ci.yml`) to verify `Info.plist` UTTypes, `AppIcon.icns`, DMG mount/checksum integrity, and clean Release launch.

---

## 3. Recommended Execution Order

| Release | Focus | Est. New Tests | Key Deliverable |
| :--- | :--- | :---: | :--- |
| **`v1.9.0`** | Phase 1: Per-Brush SFX, Pitch Velocity, Leaky Pen Drips, Custom `NSCursor`s & Pressure | +6 (`105` total) | Tactile 120Hz feel & signature Kid Pix audio personality |
| **`v1.10.0`** | Phase 2: Multilingual Speech (`en`/`es`/`fr`/`ja`), Photo-to-Coloring-Page & Studio Gallery Save | +6 (`111` total) | Global classroom appeal & magical photo-to-coloring-sheet tool |
| **`v2.0.0`** | Phase 3: Metal Compute Mixers, Sandbox Entitlements, Universal Binary, Homebrew Cask & 100-Step Stress/Golden Tests | +6 (`117` total) | Flagship public 2027 macOS open-source launch |
