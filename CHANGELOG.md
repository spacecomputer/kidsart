# Changelog

All notable releases of **KidsArt** (free, open-source, clean-room native macOS tribute to classic 1990s *Kid Pix* & *Kid Pix Studio*).

---

## [2.0.0] — 2026-12-20 (Flagship 2027 Mac Release)

### Highlights
- **Retro 1991 Classic Mac Skin (`⇧⌘R`):** Live-toggleable classic workspace featuring original 1-bit pixel-art tool icons, single-column tool rail with cobalt-blue active inversion and expressive Undo Guy, zero-gap 16-color vertical swatch strip with pointer arrow, sharp square black-bordered bottom options strip with the Black Diamond `?` Surprise tile, tiled desktop backdrops (*PCB Circuit Board*, *50% Gray Dither*, *Teal Pixel Grid*, *Midnight Stars*), 1-bit pixel cursors, nearest-neighbor Metal pixel scaling, and optional **Lo-Fi 11 kHz Retro Speaker Audio**.
- **GPU Metal Compute Electric Mixers:** 7 `MTLComputePipelineState` kernels (`Invert/Solarize`, `Pixelate`, `Kaleidoscope`, `Swirl`, `Hall of Mirrors`, `Ocean Wave`, `Color Switcheroo`) with reusable scratch texture caching and seamless CPU fallback verified to `<= 1/255` channel parity.
- **Mac App Store & Universal Binary Packaging:** Added `Xcode/KidsArt.xcodeproj` (Universal `arm64` + `x86_64`), `Packaging/Assets.xcassets/AppIcon.appiconset`, `Packaging/PrivacyInfo.xcprivacy` (zero tracking / zero data collected), `Packaging/KidsArt.entitlements` (App Sandbox + Hardened Runtime), `Packaging/kidsart.rb` (Homebrew Cask), QuickLook thumbnails (`<= 512px`) inside `.kidart`/`.kidshow` bundles, and `docs/APP_STORE_SUBMISSION_GUIDE.md`.
- **Pre-Launch Hardening & Verification:** Non-flipped upright custom Retina `NSCursor` geometry, off-main-thread photo scaling and Sobel Coloring Page line-art conversion, cold-launch Finder double-click URL queueing (`PendingOpenURLStore`), Studio-safe `Goodies` canvas transforms, 100-step LZ4 Undo/Redo stress tests, FNV-1a deterministic golden hashes, and `Scripts/qa_smoke.sh` (`codesign --verify --deep --strict`, plist/privacy linting, DMG verification). **124 / 124 automated tests passing, 0 warnings.**

---

## [1.10.0] — 2026-12-19
- **Multilingual Classroom Speech Pack:** English, Español, Français, and 日本語 for `AVSpeechSynthesizer`, Undo Guy lines, and Idea Machine prompts.
- **Photo-to-Coloring-Page & Backdrop Import:** Import PNG/JPEG/HEIC photos via `ImageIO` or convert any photo/canvas into Paint-Can-fillable black-and-white line art via Sobel edge detection.
- **Studio Poster Quick-Save:** One-click save to My Artwork Gallery from Moopies, Stampimator, and Digital Puppets.

## [1.9.0] — 2026-12-18
- **Tactile Brush Audio & Velocity Pitch:** 8 bespoke procedural brush SFX families across all 16 Wacky Brushes + per-voice `AVAudioUnitTimePitch` modulation (booming `5×` giant stamps, velocity-brightened drags).
- **Leaky Pen Gravity Dwell-Drips, Custom Retina `NSCursor`s, & Force Touch / Apple Pencil Pressure Scaling.**

## [1.8.0 – 1.8.1] — 2026-12-18
- **10-Page Printable Coloring Book Pack PDF**, shareable offline **`.kidstamp`** custom stamp/pattern packs, **Undo Guy History Peek** (`jumpToUndoStep`), and +4 new scenes (9 Coloring Pages, 8 Stampscapes).

## [1.7.0 – 1.7.1] — 2026-12-18
- **`Option`-Alternate Electric Mixers** (all 12 modes including Confetti, RGB Static, Neon Chalkboard Solarize, 8-Way Kaleidoscope), **Digital Puppets Solo/Duet/Trio Ensemble**, **Wacky TV Theater & Live Looping Music**, **Moving Van Cutout-to-Stamp**, and +7 stamps (42 built-in stamps total).

## [1.6.0 – 1.6.1] — 2026-12-17
- **My Artwork Gallery (`⇧⌘G`)**, **Finder Drag-and-Drop**, **Classic 1-Click Undo Guy Mode**, and **`Option`-Rainbow Wacky Brushes**.

## [1.1.0 – 1.5.1] — 2026-12-17
- **`.kidshow` Storyboard Bundles**, **Synthesized AAC Soundtracks**, **Voice Notes & SlideShow Voiceovers (`PCM16WavCodec`)**, **Widescreen 16:9 Canvas**, **8 SlideShow Transitions + Wacky TV Click Mode**, **Native Clipboard (`⌘X`/`⌘C`/`⌘V`)**, **Chalk / Gradients / Magic Wand**, and **1-Page Printable PDF Export**.

## [0.1.0 – 1.0.0] — 2026-12-16 – 2026-12-17
- Complete 14-tool classic Mac paint workspace, 16 Wacky Brushes, 12 Electric Mixers, 5 animated Big Erasers, 6 Hidden Pictures, Moving Van, Rubber Stamps + 32×32 Stamp Editor, Talking ABC & Typewriter, Sound Art (`vDSP`), 16×16 Pattern Editor, Small Kids Mode kiosk lock, and full 5-module **KidsArt Studio** suite (*Paint*, *Moopies*, *Stampimator*, *Digital Puppets*, *SlideShow & Wacky TV*) with Animated GIF & H.264/AAC MP4 export.
