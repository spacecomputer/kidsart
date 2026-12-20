# Development Roadmap & Contributor Guide (`KidsArt`)

> **Mission:** Build a free, open-source, clean-room native macOS tribute to classic *Kid Pix* ready for a flagship **v1.0 release in 2027**.

---

## 1. Developer Prerequisites & Environment Setup

### 1.1 Toolchain Requirements
* **Hardware:** Apple Silicon Mac (M1 or newer) recommended; Universal Binary (`arm64` + `x86_64`) builds supported for Intel Macs still on macOS 15+.
* **OS:** macOS 15 (Sequoia), macOS 26 (Tahoe), or macOS 27+.
* **IDE & Compiler:** Xcode 16.3+ / Xcode 27+ with **Swift 6.2+** toolchain.
* **No External Heavy Dependencies:** Built purely on Apple system frameworks (`SwiftUI`, `AppKit`, `Metal`, `MetalKit`, `CoreImage`, `AVFoundation`, `Accelerate`, `ImageIO`, `UniformTypeIdentifiers`) so `git clone` -> `open KidsArt.xcodeproj` (or `swift test`) works out of the box with zero third-party dependency headaches.

### 1.2 Recommended Project Bootstrap Steps (First Commit Scaffold)
1. Create the Xcode Workspace / Swift Package topology described in [ARCHITECTURE.md](ARCHITECTURE.md#L27-L49).
2. Enable **Swift 6 Strict Concurrency Checking** (`SWIFT_STRICT_CONCURRENCY = complete`) across all package targets from day one.
3. Configure **Metal Shader Validation** in the Debug scheme so compute/fragment shader errors fail loudly during development.
4. Set up `.github/workflows/ci.yml` on `macos-latest` runners to execute `swift test` across all core packages and `xcodebuild build` on every pull request.

---

## 2. Phased Release Roadmap (2026–2027)

### Milestone 0 — Foundation & Canvas Sandbox (`v0.1.0-alpha`) — *Implemented*
**Goal:** You can launch a native Mac window, draw at 120 fps, hear crisp sound effects, and click Undo Guy.
* [x] Local Swift Package skeleton (`KidsArtCore`, `CanvasEngine`, `AudioEngine`, `KidsArtUI`, `KidsArtApp`).
* [x] `MTKView` + `NSView` pointer coalescing bridge with `NSCursor` switching and runtime Metal shader loading.
* [x] `1600 × 1200` RGBA8 backing store + 64×64 LZ4 tile-diff **Undo Guy** stack.
* [x] Core UI shell: 14-slot Left Tool Dock, Color Picker (`C`/`N`/`R` shortcuts + Eyedropper), Bottom Dynamic Options Tray.
* [x] Initial 6 classic tools: **Wacky Pencil**, **Line**, **Rectangle**, **Oval**, **Paint Can** (scanline flood fill + 16×16 patterns), and **Eraser**, plus **Idea Machine** & **Help Mode**.
* [x] `AVAudioEngine` polyphonic SFX pool with clean-room procedural synth buffers + `AVSpeechSynthesizer` Undo Guy & Idea prompts.
* [x] Save/Open `.kidart` bundle + Export PNG & Print.

### Milestone 1 — The "Wacky" Magic (`v0.2.0-beta`) — *Implemented*
**Goal:** Deliver the signature Kid Pix chaos that makes kids squeal with delight.
* [x] **Wacky Brush Engine** (`ProceduralBrushes`) with 16 procedural brushes (Leaky Pen, Pine Tree, Bubbles, Concentric Circles, Northern Lights, Connecting Dots, Echo, Rainbow, Splatter, Footprints, Spray Can, Kaleidoscope, Fuzzy, Mosaic, Stars, Zig-Zag).
* [x] **Electric Mixer** (Mega-Mixer & Mini-Mixer): Scramble, Melt, Invert, Raindrops, Snowstorm, Kaleidoscope Fold, Swirl, Pixelate, Switcheroo, Hall of Mirrors, TV Static, Ocean Wave.
* [x] **Big Screen-Clearing Erasers:** Firecracker/Dynamite, Black Hole, Countdown (`3-2-1`), Giant Broom, Curtain Drop, and **Hidden Picture** brass-rubbing reveal mode + 4 starter mystery drawings.
* [x] **Moving Van:** Marquee & Lasso selection, floating drag sprite, `Option`/toggle cloning, engine vroom + brake screech audio, and Undo Guy support.
* [x] **Rubber Stamps + Stamp Editor** (`StampKit`): Clean-room 32×32 stamps across 7 categories + My Stamps, 4-tier modifier sizing (`Option`, `Shift`, `Option+Shift`, plus tray pills), drag spraying, and built-in 32×32 custom Stamp Editor sheet.

### Milestone 2 — Speech, Preschool Lock & Polish (`v0.3.0-rc`) — *Implemented*
**Goal:** Feature-complete classic *Kid Pix 1.0/2.0* experience, classroom-ready and accessible.
* [x] **Talking Alphabet & Typewriter:** Click-to-stamp `A–Z`/`0–9`/`! ? ★ ♥` with `AVSpeechSynthesizer` (4 voice presets), floating Typewriter text box with 4 font presets + 16×16 Pattern Fill + Speak button + CoreText rasterizer.
* [x] **Sound Art (Mic Reactive Drawing):** Lazy microphone permission + live `AVAudioEngine` input tap + `vDSP` RMS/pitch analyzer modulating stroke radius & rainbow hue.
* [x] **Goodies Menu Extras:** *Idea Machine ("Pick a Draw Me")*, *16×16 Pattern Editor* sheet (`PatternLibrary`), and *Coloring Book Backgrounds (5 Paint-Can-ready pages) & Stampscapes (4 backdrops)*.
* [x] **Small Kids Mode:** Fullscreen kiosk presentation lock with `⌥⌘K` / 2.5s corner hold exit gate and continuous `.kidart` autosave.
* [x] **Accessibility:** Full VoiceOver labels, `accessibilityReduceMotion` safe alternatives for explosions/strobes, and keyboard-optional tray controls across all 14 classic left-dock tools.

### Milestone 3 — The 2027 Studio Release (`v1.0.0`) — *Implemented*
**Goal:** Full *Kid Pix Studio* multimedia suite + public macOS launch.
* [x] **Moopies (`StudioTimeline`):** 8-frame looping animated canvas with 6 animated brushes (Bubbles, Fireflies, Bouncing Stars, Confetti, Wiggly Worms, Snowfall), Onion Skin, backdrop picker, and SlideShow/GIF/MP4 output.
* [x] **Stampimator (`StudioTimeline`):** Path-recorded stage for up to 6 Rubber Stamp actors with Loop, Bounce, and Hop & Bounce motion over Stampscapes or the user's current Paint canvas.
* [x] **Digital Puppets (`StudioTimeline`):** Keyboard-performed live puppet theater (*Robo-Bop*, *Barnaby Monster*, *Pip Astro-Cat*) with 8 live pose/disco actions (`A/D/W/S/Space/J/K/L`) and performance recording.
* [x] **SlideShow & Wacky TV:** Storyboard sequencer combining Paint, Moopies, Stampimator, and Puppet clips with 6 transitions (`Cut`, `Dissolve`, `Wipe`, `Iris`, `Checker`, `Curtains`), spoken slide narration, retro **Wacky TV** playback effects (`Normal`, `Reverse`, `Upside Down`, `Mirror`, `Kaleido`, `0.5×/1×/2×` speed), and **Animated GIF (`ImageIO`) + H.264 `.mp4` (`AVAssetWriter`) export**.
* [x] Native macOS `.app` bundle packager (`Packaging/Info.plist`, `Scripts/build_app.sh`) and GitHub Actions CI (`.github/workflows/ci.yml`). *(Notarization & Homebrew Cask submission ready once signed with a Developer ID certificate.)*

### Milestone 4 — Studio Delights, 100% UI/UX Spec Parity & Release Polish (`v1.1.0` – `v1.2.1`) — *Implemented*
**Goal:** Complete every remaining feature in `UI_UX_SPEC.md`, add Studio project persistence & music, and ship a polished macOS DMG installer.
* [x] **`.kidshow` Storyboard Projects:** Full save/open package bundle codec (`SlideShowBundleCodec`), UTType registration, Finder double-click (`.onOpenURL` / `application(_:open:)`), workspace-aware `⌘S`/`⌘O`, inline slide title editing, and off-main-thread PNG decoding.
* [x] **Synthesized AAC Soundtracks for MP4 Exports:** Clean-room 44.1 kHz AAC soundtrack muxing (`No Music`, `Playful Marimba`, `Retro Chiptune`, `Space Synth`) across SlideShow, Moopies, Stampimator, and Digital Puppets.
* [x] **Custom Puppet Colors:** One-click color swatch customization for all 3 Digital Puppets.
* [x] **100% UI/UX Spec Parity:** Added **Wacky Pencil → Chalk** (deterministic porous paper-grain stippling), **Paint Can → Linear & Radial Gradients** (smooth enclosed gradient fills), and **Moving Van → Magic Wand** (contiguous masked region lifting with blank-canvas guard, Copy mode, and `Esc`/`Delete` keyboard controls).
* [x] **macOS Distribution Polish:** Clean-room `AppIcon.icns` generator (`Scripts/generate_icon.swift`), modern `diskutil image create` DMG packager (`Scripts/package_dmg.sh`), `MIT` `LICENSE`, `CONTRIBUTING.md`, and **54 automated Swift Testing tests** running in CI.

### Milestone 5 — Classic Research Spec 100% Completion & macOS Pro Polish (`v1.3.0`) — *Implemented*
**Goal:** Close every remaining classic *Kid Pix* interaction & menu delight from `RESEARCH_KID_PIX.md` and `ARCHITECTURE.md`.
* [x] **Native macOS Clipboard (`⌘X` / `⌘C` / `⌘V`):** Cut, Copy, and Paste Moving Van selections, full canvases, or external PNG/TIFF images directly into a draggable Moving Van floating selection (while forwarding clipboard shortcuts to `NSTextView` inside text fields).
* [x] **Rotate 90° CW / CCW:** Centered canvas rotation in `Goodies` with full Undo Guy support.
* [x] **1-Page Printable PDF Export (`⌥⌘E`):** Export crisp US Letter Landscape printable coloring sheets or masterpieces via `CGContext` PDF generation.
* [x] **5th Classic Palette (`Ink & Charcoal` Monochrome):** Completes the 5-theme `C`-key palette roster (Classic 16, Pastel Pop, Neon Laser, Earth & Critters, Ink & Charcoal).
* [x] **Classic Undo Guy & `Spacebar` Polish:** `Shift`-click Undo Guy to Redo, plus `Spacebar` in Talking ABC / Rubber Stamp speaks the active glyph or stamp name aloud. **56 automated tests** across all 6 Swift packages.

### Milestone 6 — Voice Recorder (`Record Sound`), Voiceover Bundles & MP4 Audio Mixing (`v1.4.0`) — *Implemented*
**Goal:** Let children record their own real voices on drawings and SlideShow slides and export movies with voiceovers mixed over background music.
* [x] **Pure-Swift WAV Codec & TCC-Safe Voice Recorder (`KidsArtCore` / `AudioEngine`):** `PCM16WavCodec` (44.1 kHz mono 16-bit WAV encode/decode + linear resampler) and `VoiceRecorder` (up to 15s capture with live level meter and `Info.plist` TCC guard).
* [x] **Drawing Voice Notes (`.kidart`):** `Goodies → Record Voice Note…` (`⌥⌘R`) opens `VoiceNoteSheet`; recorded audio persists in `.kidart/audio/voice_note.wav` and surfaces a quick-play `Voice` pill in the window header.
* [x] **SlideShow Voiceovers, Wacky TV Playback & MP4 Mixing (`.kidshow` / `StudioTimeline`):** Record/play/clear voiceovers per slide, persist in `.kidshow/audio/slide_<n>.wav`, play back automatically in **Wacky TV**, and mix recorded voices over gently ducked AAC soundtracks in exported `.mp4` movies! **61 automated tests** across all 6 Swift packages.

### Milestone 7 — Widescreen 16:9 Canvas, Classic Transitions & Storybook Mode (`v1.5.0`) — *Implemented*
**Goal:** Add widescreen 16:9 canvas creation, iconic *Kid Pix Studio* transitions & interactive storybook playback, and expand the clean-room Rubber Stamp library.
* [x] **Classic `4:3` (`1600×1200`) & Widescreen `16:9` (`1920×1080`) Presets:** `File → New Canvas (4:3 Classic)` (`⌘N`) and `New Widescreen Canvas (16:9)` (`⇧⌘N`) with dynamic Metal canvas texture resizing.
* [x] **8 Classic SlideShow Transitions + Wacky TV Storybook Mode:** Added **Star Wipe ★** and **Firecracker 🧨** transitions alongside interactive **Click Mode** ("Wait for Click" page-turning with Prev/Next controls and voiceover triggering).
* [x] **Horizontal Rubber Stamp Flip (`F`) + 7 Bonus Clean-Room Stamps:** Mirror stamps & live hover ghosts horizontally via the tray toggle or `F` key, plus 7 new 32×32 stamps (*Chilly Penguin*, *Zooming Comet*, *Lava Volcano*, *Sailboat*, *Ice Cream Cone*, *Desert Cactus*, *Green Dragon*).
* [x] **Milestones 4–7 Hardening (`v1.5.1`):** Transparent PNG clipboard paste for Magic Wand/Lasso shapes, Paint-to-SlideShow voiceover carryover, strict `PCM16WavCodec` chunk & slice safety, `⌘N`/`⇧⌘N` document URL reset, SlideShow recording slide-switch safety + `🎤` badges, keyboard Wacky TV Click Mode (`←`/`→`/`Space`), and **71 automated tests** across all 6 Swift packages.

### Milestone 8 — Artwork Gallery, Finder Drag-and-Drop & Toybox Expansion (`v1.6.0`) — *Implemented*
**Goal:** Add one-click visual artwork browsing & autosave recovery, Finder drag-and-drop, classic 1-click Undo Guy toggle, `Option`-rainbow Wacky Brushes, and expand the Coloring Book, Stampscape, and Hidden Picture collections.
* [x] **My Artwork Gallery & Autosave Recovery (`⇧⌘G`):** `ArtworkGalleryStore` + `ArtworkGallerySheet` lets kids save to `~/Pictures/KidsArt Gallery/` with one click, recover Small Kids Mode autosaves, see `🎤` voice-note badges, and open or send artworks straight to SlideShow.
* [x] **Finder Drag-and-Drop:** Drag `.kidart` / `.kidshow` files onto the window to open them, or drag PNG/JPEG images directly onto the canvas as movable **Moving Van** stickers.
* [x] **Classic 1-Click Undo Guy Mode & `Option`-Rainbow Wacky Brushes:** `Goodies → Classic 1-Click Undo Guy` restores the 1991 Mac 1-click Undo↔Redo toggle (while `⌘Z`/`⇧⌘Z` remain 40-step), and holding `⌥` turns all 16 Wacky Brushes into vibrant rainbow variants.
* [x] **Expanded Creative Library:** Added 2 Coloring Pages (*Pirate Ship*, *Robot Lab* — 7 total), 2 Stampscapes (*Snowy Hills*, *Rainbow Sky* — 6 total), and 2 Hidden Pictures (*Pirate Ship*, *Giant Squid* — 6 total).
* [x] **Milestone 8 Hardening (`v1.6.1`):** Collision-proof & sanitized Gallery filenames, downscaled `<= 360px` Gallery thumbnails, Trash-first delete with confirmation dialog, thread-safe `ImageIO` (`PixelBuffer.fromImageData`) Finder image drops, Small Kids Mode kiosk guards for Gallery & Drops + `saveNow` voice note preservation, persistent `@AppStorage` Classic 1-Click Undo Guy toggle with `"Redo!"` feedback, and **79 automated tests** across all 6 Swift packages.

### Milestone 9 — Studio Superpowers, `Option`-Alternate Mixers & Creative Editor Pro (`v1.7.0`) — *Implemented*
**Goal:** Complete 100% of the classic modifier matrix (`Option`-Alternate Electric Mixers), upgrade Digital Puppets to a 1–3 puppet ensemble with custom Paint backdrops, add live music & Theater expansion to Wacky TV, and polish the Stamp & Pattern editors.
* [x] **`Option`-Alternate Electric Mixers (`Alt (⌥)`):** Holding `⌥` (or toggling the tray `Alt (⌥)` pill) unlocks alternate variants for all 12 Electric Mixer modes—including classic **Confetti** (`Snowstorm`), **RGB Color TV Static**, **Solarize Invert**, **Melt Up Flames**, **Reverse Super-Swirl**, **8-Way Kaleidoscope**, and **3×3 Hall of Mirrors** across both Mega-Mixer and Mini-Mixer.
* [x] **Digital Puppets Ensemble, Paint Backdrop & Action SFX:** Choose **Solo / Duet / Trio** casts (`1–3` puppets performing in mirror-harmony), perform on top of **"My Paint Canvas"**, and hear distinct sound effects per puppet action key (`A/D/W/S/Space/J/K/L`).
* [x] **Wacky TV Theater Mode & Live Looping Soundtrack:** Expand Wacky TV to spacious Theater stage size and play live synthesized `Playful Marimba`, `Retro Chiptune`, or `Space Synth` music right inside Wacky TV underneath slide voiceovers.
* [x] **Stamp & Pattern Editor Pro + Moving Van Cutout-to-Stamp:** Added **Flip Horizontal**, **Rotate 90°**, **"From Moving Van"** (turn any lifted shape into a 32×32 transparent Rubber Stamp!), tile-shift nudging (`Shift →`/`Shift ↓`), in-place custom editing, and safe persistent deletion (`deleteCustomStamp` / `deleteCustomPattern`).
* [x] **Expanded Toybox (+7 Bonus Stamps & +6 Idea Machine Prompts):** Added *Friendly Owl*, *Crescent Moon*, *Triceratops*, *School Bus*, *Party Cupcake*, *Treasure Chest*, and *Friendly Yeti* (42 built-in stamps total) plus 6 new Idea Machine prompts (16 total).
* [x] **Milestone 9 Hardening (`v1.7.1`):** Upgraded `Alt + Invert` to high-contrast Neon Chalkboard Solarize and normalized `Alt + Kaleidoscope Fold` for widescreen/clipped bounds, added tight auto-cropping to `StampItem.fromPixelBuffer`, added delete confirmation dialogs in Stamp & Pattern editors, fixed Wacky TV Click Mode/mute soundtrack sync + WAV caching + screen-clamped Theater size, refined Digital Puppets Trio spacing + Duet/Trio SlideShow titles, and reached **90 automated tests** across all 6 Swift packages.

### Milestone 10 — Classroom Activity Packs, `.kidstamp` Sharing & Undo History Peek (`v1.8.0`) — *Implemented*
**Goal:** Empower teachers, parents, and kids with printable multi-page crayon activity booklets, offline `.kidstamp` asset pack sharing between Macs, and 1-click Undo Guy history jumping.
* [x] **Printable Coloring Book Pack PDF (`File → Export Coloring Book Pack (PDF)…`):** Generates a ready-to-print multi-page US Letter Landscape PDF featuring a clean-room Cover Page (`Artist Name: _____`) plus all **9 Coloring Pages** rendered off-main-thread via CoreGraphics/CoreText.
* [x] **Shareable `.kidstamp` Custom Asset Packs (`CustomAssetPackCodec`):** Export and import custom 32×32 Rubber Stamps and 16×16 Patterns offline via `Goodies`, Finder double-click (`UTExportedTypeDeclarations`), or drag-and-drop onto the window—with strict dimension validation and built-in ID protection.
* [x] **Undo Guy History Peek (`jumpToUndoStep`):** Discreet clock badge on Undo Guy opens a labeled history popover listing every action in the 40-step LZ4 stack so kids or teachers can jump backward or forward to any step in one click.
* [x] **Expanded Creative Library (+4 New Scenes):** Added 2 new Coloring Pages (*Treehouse*, *Butterflies* — **9 total**) and 2 new Stampscapes (*Coral Reef*, *Candy Land* — **8 total**).
* [x] **Milestones 9–10 Hardening (`v1.8.1`):** Fixed `UndoGuyView` History popover overlay hit-testing, hardened `.kidstamp` codec (`<= 16 MB` / `<= 256` cap + malformed pixel/row guards preventing `precondition` crashes), made Coloring Book Pack PDF atomic with parent-dir creation & zero force-unwraps + export re-entrancy guard, closed Small Kids Mode kiosk guards on `openDocumentURL`/`openBundle` + added `.kidstamp` to `⌘O`, updated trimmed Undo History step-0 labeling, synced `ARCHITECTURE.md`, and reached **99 automated tests** across all 6 Swift packages.

### Milestone 11 — Tactile Audio, Dwell Physics, Custom Retina Cursors & Pressure (`v1.9.0`) — *Implemented*
**Goal:** Deliver 100% of the tactile audio personality, cursor craft, and Apple Pencil / Force Touch responsiveness from `UI_UX_SPEC.md` and `ARCHITECTURE.md`.
* [x] **Bespoke Per-Brush SFX & Real-Time Pitch Modulation (`AudioEngine`):** Added 8 new procedural brush sound families (`brushBubblePop`, `brushSprayHiss`, `brushLeafRustle`, `brushAuroraSynth`, `brushSparkleChime`, `brushZap`, `brushFootstepThud`, `brushSplatterSquelch`) mapped across all 16 Wacky Brushes, plus per-voice `AVAudioUnitTimePitch` modulation (giant `5×` stamps land with a booming `-420¢` bass thump; faster pencil/brush flicks brighten dynamically!).
* [x] **Leaky Pen Gravity Dwell-Drip Simulation (`ProceduralBrushes` + `CanvasEngine`):** Holding `mouseDown` stationary with *Leaky Pen* extends wet gravity paint drips downward in real time, captured cleanly as a single Undo Guy step on release.
* [x] **Custom Retina Clean-Room Tool `NSCursor`s (`ToolCursorFactory`):** Crisp vector-drawn Retina cursors with exact hotspots for Wacky Pencil, Tipped Paint Can, Pink Eraser, Wacky Brush, Electric Mixer, Eyedropper, and Help Mode (`?`).
* [x] **Force Touch / Apple Pencil Pressure Scaling:** Real `NSEvent.pressure` modulates Wacky Pencil & Wacky Brush stroke width smoothly while preserving 100% standard `1.0` mouse behavior, verified by **105 automated tests** across all 6 Swift packages.

### Milestone 12 — International Classrooms, Photo-to-Coloring-Page & Studio Gallery Posters (`v1.10.0`) — *Implemented*
**Goal:** Bring KidsArt to international classrooms and let kids turn any photo into a Paint-Can coloring sheet or save Studio stage snapshots directly to My Artwork Gallery.
* [x] **Multilingual Classroom Speech Pack (`ClassroomLanguage`):** `Goodies → Classroom Language` (`English`, `Español`, `Français`, `日本語`, persisted via `@AppStorage`) switches `AVSpeechSynthesisVoice` locale, Undo Guy catchphrases, and Idea Machine creative prompts across all 4 languages.
* [x] **Photo Backdrop Import & Photo-to-Coloring-Page Sobel Filter (`PixelBuffer` + `CanvasSession`):** `Goodies → Import Photo as Backdrop…`, `Import Photo as Coloring Page…`, and `Turn Canvas into Coloring Page` scale photos smoothly (`scaledToFill`) and convert images into bold pure-black-on-white Paint-Can coloring sheets (`toColoringPageLineArt`) with full Undo Guy rescue.
* [x] **Studio Poster Quick-Save to Gallery:** One-click **Gallery** button inside Moopies, Stampimator, and Digital Puppets saves any stage snapshot directly into `~/Pictures/KidsArt Gallery/` off `@MainActor`, backed by **111 automated tests** across all 6 Swift packages.

### Milestone 13 — Flagship 2027 Mac Release Engineering (`v2.0.0`) — *Implemented*
**Goal:** Deliver GPU-accelerated Metal compute mixers, macOS App Sandbox & Universal Binary release packaging, QuickLook bundle previews, Homebrew Cask formula, and 100-step stress & golden-hash verification.
* [x] **GPU Metal Compute Electric Mixers (`CanvasShaders.metal` + `MetalMixerRunner`):** Implemented 7 `MTLComputePipelineState` kernels (`mixerInvertKernel`, `mixerPixelateKernel`, `mixerKaleidoscopeKernel`, `mixerSwirlKernel`, `mixerHallOfMirrorsKernel`, `mixerOceanWaveKernel`, `mixerColorSwitcherooKernel`) supporting standard and `Alt (⌥)` modes with seamless CPU fallback.
* [x] **App Sandbox, Universal Binary, Codesign/Notary, QuickLook & Homebrew Cask:** Added `Packaging/KidsArt.entitlements`, `Packaging/kidsart.rb`, `--universal` (`arm64` + `x86_64`) + `DEVELOPER_ID` / `NOTARY_PROFILE` release hooks in `Scripts/build_app.sh` & `Scripts/package_dmg.sh`, and embedded `QuickLook/Thumbnail.png` (`<= 512px`) inside `.kidart` and `.kidshow` packages.
* [x] **100-Step Undo Stress, Golden-Hash Determinism & Release QA Smoke Suite:** Added 100-step pixel-exact LZ4 Undo/Redo stress test, FNV-1a deterministic golden-hash tests across all 16 Wacky Brushes & 12 Electric Mixers, `Scripts/qa_smoke.sh` (with `codesign --verify --deep --strict` + DMG SHA-256 output, wired into GitHub Actions CI).
* [x] **v2.0.0 Pre-Launch Hardening (`V2_0_0_PRELAUNCH_AUDIT_AND_LAUNCH_PLAN.md`):** Converted all 7 `ToolCursorFactory` cursors to standard non-flipped AppKit drawing for exact upright rendering & hotspot alignment, moved Photo scaling & Sobel Coloring Page filtering off `@MainActor`, added `PendingOpenURLStore` for cold-launch Finder double-click, cached `MetalMixerRunner` scratch textures + aligned GPU/CPU `Alt+Invert` math, auto-stopped Leaky Pen `dwellTimer` on focus loss, routed Studio-safe `Goodies` canvas transforms, fixed `.app` codesign bundle-root placement, and reached **121 automated tests**.
* [x] **Mac App Store Xcode Packaging & Retro 1991 Classic Mac Skin (`v2.0.0`):** Created [Xcode/KidsArt.xcodeproj](../Xcode/KidsArt.xcodeproj/project.pbxproj) (Universal Binary `arm64` + `x86_64`, `Assets.xcassets/AppIcon.appiconset`, `PrivacyInfo.xcprivacy`, App Sandbox + Hardened Runtime, [APP_STORE_SUBMISSION_GUIDE.md](APP_STORE_SUBMISSION_GUIDE.md)), plus a live-toggleable **Retro 1991 Mode (`⇧⌘R`)** featuring original 1-bit pixel tool icons, single-column classic tool rail with cobalt-blue active inversion & animated Undo Guy, stacked vertical 16-color strip with pointer arrow, crisp square black-bordered bottom options strip with Black Diamond `?` Surprise tile, tiled retro desktop backdrops (PCB Circuit Board, 50% Gray Dither, Teal Grid, Midnight Stars), 1-bit pixel cursors, nearest-neighbor Metal pixels, and optional Lo-Fi 11 kHz retro speaker audio—verified by **124 automated tests** across all 6 Swift packages.

---

## 3. Testing & Quality Strategy

Even though this is a playful kids' app, rendering math and state transitions must be rock solid:

1. **Deterministic Brush & Mixer Snapshot Tests (`CanvasEngineTests` / `ProceduralBrushesTests`):**
   * Run each `WackyBrush` and Metal `ElectricMixer` shader headlessly on a `256 × 256` `MTLDevice` offscreen texture using fixed PRNG seeds and compare output against golden PNG buffers (tolerance `<= 1/255` channel delta across GPU architectures).
2. **Undo/Redo Stress Tests:**
   * Execute 100 mixed operations (strokes, flood fills, mixer passes, Firecracker clear) and verify pixel-exact round-trip equality back to step 0 and forward to step 100.
3. **Flood Fill Edge-Case Tests:**
   * Verify single-pixel enclosed regions, self-intersecting polygons, canvas boundary clamping, and zero stack overflows (iterative scanline queue, never recursion).
4. **Audio Trigger Debounce Tests:**
   * Mock `AudioCuePlayer` to assert rapid pointer drags respect throttle intervals and release cleanly on `mouseUp` (no stuck looping vroom/pencil sounds!).
5. **UI & Accessibility Tests (`XCUITest`):**
   * Automated smoke test verifying all 14 Left Dock tools switch the Bottom Tray, `⌘Z` invokes Undo, and Small Kids Mode enters/exits cleanly.

---

## 4. "Good First Issues" for Open-Source Contributors

To make it easy for Mac engineers, shader artists, illustrators, and sound designers to contribute independently:

* **Swift / Algorithms:** Implement a single new `WackyBrush` (e.g., *Connecting Dots*, *Pine Tree*, or *Footprints*) conforming to `WackyBrush` protocol + 1 snapshot test.
* **Metal Shaders:** Write a standalone `.metal` compute kernel for one **Electric Mixer** effect (e.g., *Ocean Wave*, *Swirl*, or *Tile Scramble*).
* **Illustrations (CC0 / MIT):** Draw crisp 64×64 vector/pixel **Rubber Stamps**, 16×16 **Patterns**, or black-and-white **Coloring Book / Hidden Picture** line art.
* **Audio / Foley (CC0):** Record or synthesize playful original SFX (`thump`, `splash`, `vroom`, `explosion`) or comedic **Undo Guy** voice packs!
* **Localization:** Translate tool tooltips, *Idea Machine* prompts, and *Talking Alphabet* phonetics for international classrooms.

---

## 5. Coding & Contribution Standards

* **Clean-Room Rule (Strictly Enforced):** Contributors must never copy, decompile, or import copyrighted artwork, audio, fonts, or code from commercial *Kid Pix* releases. Every PR adding assets must confirm original creation or compatible CC0/MIT licensing.
* **Code License:** Recommend **MIT** or **Apache-2.0** for source code and **CC0 1.0** for bundled stamps/audio so schools, indie forks, and educational distributions can freely bundle and remix the app.
* **No External Network Calls:** PRs introducing analytics SDKs, telemetry, update pings that leak user info, or online dependencies will be rejected to preserve child privacy.
