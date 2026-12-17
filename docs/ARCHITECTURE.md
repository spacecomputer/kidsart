# Native macOS 2027 Technical Architecture (`KidsArt`)

> **Target Platform:** Native macOS Application (Apple Silicon & Universal Binary), built with **Swift 6.2+**, **SwiftUI + AppKit Hybrid**, **Metal**, and **AVFoundation**, designed for **macOS 26 (Tahoe) / macOS 27** and targeting deployment compatibility down to macOS 15+ so contributors on current hardware can develop immediately.

---

## 1. Architectural Principles

1. **Zero-Latency Canvas First:** Drawing, Wacky Brushes, and Big Eraser animations must run at **120 fps** (ProMotion) with zero main-thread stutter. Heavy pixel/shader effects execute on Metal GPU command queues.
2. **Swift 6.2 Strict Concurrency:** All modules compile with Swift 6 strict concurrency enabled. UI and tool state live cleanly on `@MainActor`, while rendering, flood fill, encoding, and audio mixing run on dedicated actors/queues.
3. **Hybrid SwiftUI + AppKit ("Mac-Assed App"):**
   * **SwiftUI** drives window layout, tool docks, dynamic bottom options trays, inspectors, stamp browsers, SlideShow grid, and native macOS menus/Liquid Glass styling.
   * **AppKit (`NSView` / `MTKView` via `NSViewRepresentable`)** drives the core drawing canvas for raw `NSEvent` coalesced pointer tracking, Apple Pencil / Wacom tablet pressure & tilt (`NSEvent.pressure`), custom tool `NSCursor` swapping, and modifier-key (`Shift`, `Option`, `Command`) tracking without SwiftUI gesture latency.
4. **Modular Swift Package Architecture:** Splitting core engines into local Swift Packages lets contributors work cleanly on isolated features (e.g., adding a new Wacky Brush or Electric Mixer filter) and run fast `swift test` suites without launching the full GUI app.

---

## 2. Repository & Swift Package Topology

```text
kidsart/
├── README.md
├── Package.swift                     # Root Swift 6.2+ multi-target package (macOS 15+)
├── docs/
│   ├── RESEARCH_KID_PIX.md
│   ├── ARCHITECTURE.md
│   ├── UI_UX_SPEC.md
│   ├── DEVELOPMENT_ROADMAP.md
│   ├── AUDIT_AND_MILESTONE2_PLAN.md
│   └── MILESTONE2_AUDIT_AND_FIX_PLAN.md
├── Packaging/
│   └── Info.plist                    # App bundle metadata, NSMicrophoneUsageDescription, .kidart UTType
├── Scripts/
│   └── build_app.sh                  # Packages native macOS build/KidsArt.app bundle
├── .github/workflows/
│   └── ci.yml                        # macOS CI running swift test & release app bundle build
├── App/                              # Native macOS @main executable target & menu bar commands (incl. Switcheroo ⌘1–⌘5)
│   └── KidsArtApp.swift
├── Packages/
│   ├── KidsArtCore/                  # ToolTypes, ColorPalette, PatternLibrary, PixelBuffer, Milestone1/2/3 Types
│   ├── ProceduralBrushes/            # 16 Wacky Brushes, 12 Electric Mixers, HiddenPictureGenerator, BackgroundGenerator, DeterministicRNG
│   ├── StampKit/                     # Clean-room 32x32 StampItem, persistent StampLibrary (7 categories + My Stamps)
│   ├── CanvasEngine/                 # CanvasSession (+MovingVan, +SpecialTools, +Milestone2), TextRasterizer, 64x64 LZ4 UndoHistory, BundleCodec, Metal shaders
│   ├── StudioTimeline/               # MoopiesEngine, StampimatorEngine, DigitalPuppetsEngine, SlideShowEngine, WackyTVFilter, StudioMediaExporter (GIF + H.264 MP4)
│   ├── AudioEngine/                  # AVAudioEngine SFX mixer, SoundSynthesizer, AVSpeechSynthesizer, MicrophoneLevelMonitor (vDSP Sound Art)
│   └── KidsArtUI/                    # LeftToolDock, BottomOptionsTray, MetalCanvasView, Stamp/Pattern Editors, SmallKidsModeController, Studio/* views & WackyTVModalView
└── Tests/
    ├── KidsArtCoreTests/
    ├── ProceduralBrushesTests/
    ├── StampKitTests/
    ├── CanvasEngineTests/
    ├── StudioTimelineTests/
    └── AudioEngineTests/
```

---

## 3. Canvas & Rendering Engine (`CanvasEngine`)

### 3.1 Backing Store Design
Rather than an unbounded vector scene graph (which breaks down with millions of procedural splatters and Electric Mixer pixel warps), **KidsArt uses a GPU-backed raster canvas** paired with non-destructive transient overlays:

* **Logical Canvas Resolution:** Default `1600 × 1200` (classic 4:3 aspect ratio) or `1920 × 1080` (16:9 widescreen option), stored in **`MTLPixelFormat.rgba8Unorm`** (or `rgba16Float` when running HDR/glow shaders, down-converting cleanly on export).
* **Three-Layer GPU Compositor:**
  1. **Base Canvas Texture (`committedTexture`):** Holds all committed paint, stamps, fills, and mixer results.
  2. **Live Stroke / Overlay Texture (`previewTexture`):** Holds rubber-band Line/Rectangle/Oval previews, in-progress Wacky Brush strokes, or floating **Moving Van** selections before mouse-up commits them into `committedTexture`.
  3. **Hidden Picture Reveal Mask (`revealBuffer`):** Optional texture holding the mystery under-image when using the Hidden Picture eraser; scrubbing paints alpha from the reveal image directly into `committedTexture`.
* **Crisp Pixel Aesthetic Toggle:** Supports both **Nearest-Neighbor (`MTLSamplerMinMagFilter.nearest`)** for nostalgic crunchy pixel art and **Bilinear/Retina Smooth** rendering for modern HiDPI strokes.

### 3.2 High-Frequency Pointer Input & Stroke Pipeline
```text
NSEvent (mouseDown / mouseDragged / mouseUp + coalescedTouches)
   │
   ▼  CanvasInputView (NSView + MTKView)
PointerSample(location, timestamp, velocity, pressure, modifiers)
   │
   ├──▶ Active Tool Engine (WackyPencil / Shape / WackyBrush / Stamp / Eraser)
   │       └── Emits DrawCommands + AudioEvents
   │
   ▼
MTLCommandBuffer ──▶ Render / Compute Shader ──▶ MTKView Drawable (120Hz)
```
* **Event Coalescing:** Capture `NSEvent.coalescedTouches` / high-polling mouse samples and interpolate along Catmull-Rom splines or arc-length steps so fast flicks never produce polygonal corners.
* **Arc-Length Parameterization:** Wacky Brushes (Footprints, Bubbles, Pine Trees, Rainbow Ribbon) step by **screen-space distance `ds`** rather than raw frame callbacks so spacing stays uniform regardless of pointer speed.

### 3.3 Undo Guy & Memory-Efficient History (`UndoHistoryActor`)
A 1600×1200 RGBA8 texture is ~7.68 MB uncompressed. Storing 50 full snapshots naively would take ~384 MB. Instead:
* **Dirty-Rect Tile Diffs (64×64 pixel tiles):** Before a stroke or Electric Mixer pass modifies `committedTexture`, only the modified `64×64` tiles are captured into an LZ4/Zlib-compressed delta frame (`Compression` framework).
* **Full-Canvas Operations (Electric Mixer / Big Eraser):** Compress the full frame asynchronously in ~5–10 ms using Apple `Compression` (`COMPRESSION_LZ4`), keeping a 30–50 step undo stack under ~80 MB total RAM.
* **Undo / Redo Semantics:**
  * Clicking **Undo Guy** pops the Undo stack (and pushes to Redo).
  * In "Classic 1-Click Toggle Mode" (optional preference), clicking Undo Guy twice toggles undo/redo, while `⌘Z` / `⇧⌘Z` always performs full multi-step undo/redo.

### 3.4 Flood Fill (Paint Can) & Moving Van
* **Paint Can Flood Fill:** Runs an iterative scanline flood-fill on a CPU-readable staging buffer (`MTLTexture.getBytes` or `MTLBuffer` shared memory on Apple Silicon **Unified Memory Architecture**—zero-copy!). Supports optional **Pattern Masking** (16×16 bitwise/texture tiling) and anti-aliased **edge tolerance** (`0–32` Euclidean RGB distance).
* **Moving Van Selection:**
  1. User draws a rectangular or freehand lasso path.
  2. Selected pixels are copied into a floating `MTLTexture` (`selectionTexture`), and the source region is cleared to background color (unless `⌥ Option` is held, which clones without cutting!).
  3. Dragging updates the floating sprite transform at 120 fps and loops the truck engine sound.
  4. Releasing composites `selectionTexture` back into `committedTexture` and triggers the brake-screech SFX.

---

## 4. Procedural Brushes, Electric Mixer & Big Erasers (`ProceduralBrushes`)

### 4.1 Wacky Brush Protocol
Define a clean protocol so every brush is self-contained, testable, and easy for contributors to add:

```swift
public protocol WackyBrush: Sendable {
    var id: String { get }
    var displayName: String { get }
    var iconName: String { get }
    var audioCueID: AudioCueID { get }

    mutating func beginStroke(at sample: PointerSample, context: BrushContext) -> [BrushStamp]
    mutating func continueStroke(to sample: PointerSample, context: BrushContext) -> [BrushStamp]
    mutating func endStroke(context: BrushContext) -> [BrushStamp]
}
```

* **Deterministic PRNG Seed:** Each stroke records a `UInt64` seed so brushes like *Splatter*, *Pine Tree*, and *Galaxy* remain crisp and reproducible in unit snapshot tests.
* **Post-Stroke Simulation (Optional Tick):** Brushes like *Leaky Pen* (gravity drips) and *Bubbles* (floating pop) register lightweight timed ticks for 0.5–1.5 seconds after pointer movement while `mouseDown` is held.

### 4.2 Metal Compute Shaders for Electric Mixer & Big Erasers
All whole-canvas **Electric Mixer** effects implement `MTLComputePipelineState` kernels operating on `(sourceTexture, destTexture, paramsBuffer)`:
* **Scatter / Scramble:** Deterministic tile permutation table on GPU threadgroups (`16×16` or `32×32` blocks).
* **Melt / Drip:** Column-wise vertical displacement kernel driven by 1D Perlin/simplex noise.
* **Raindrops:** Multi-epicenter radial sine wave UV displacement.
* **Kaleidoscope:** Polar-coordinate sector folding around canvas center.
* **Invert / Color Switcheroo:** Channel inversion or palette LUT lookup shader.
* **Big Erasers (Firecracker, Black Hole, Sweep, Countdown):** Driven by a normalized timeline `t ∈ [0.0, 1.0]` (~1.2–2.0 seconds) rendered non-destructively in an animation overlay pass before committing a blank white canvas (with a single Undo snapshot saved right before clearing so **Undo Guy can rescue an accidental explosion!**).

---

## 5. Audio, Voice & Microphone Engine (`AudioEngine`)

Audio is **half the magic** of Kid Pix. Never block the main thread with synchronous file loads.

### 5.1 Low-Latency Sound Mixer (`AVAudioEngine`)
* **Preloaded Memory Buffers:** All short SFX (`thump`, `splash`, `vroom`, `screech`, `boom`, `pencil_loop`, `undo_lines`) are decoded at launch into `AVAudioPCMBuffer` instances (~5–15 MB total).
* **Polyphonic Voice Pool:** Maintain a pool of `AVAudioPlayerNode` instances (e.g., 8–12 nodes) routed through an `AVAudioMixerNode` so rapid stamping or fast dragging overlaps naturally without clipping or dropouts.
* **Velocity-Mapped Continuous Loops:**
  * *Wacky Pencil / Line / Moving Van* modulate playback rate (`AVAudioUnitVarispeed` or `AVAudioUnitTimePitch`) smoothly from pointer speed `v`, stopping cleanly on `mouseUp`.

### 5.2 Talking Alphabet & Spoken Prompts (`AVSpeechSynthesizer` + Bundled Voice Packs)
* **Talking Alphabet & Text Box:** Uses Apple's **`AVSpeechSynthesizer`** for zero-footprint multilingual speech (`A–Z`, numbers, full typed sentences, and *Pick a Draw Me* creative prompts), paired with optional fun pitch/rate presets ("Robot", "Squeaky", "Giant").
* **Undo Guy Voice Lines:** Pre-recorded original CC0 voice samples (8–12 randomized clips) played through the mixer so they sound warm, punchy, and comedic.

### 5.3 Sound Art (Microphone Reactive Drawing)
* Requests `NSMicrophoneUsageDescription` **only** when the user activates **Sound Art** or **Record Sound** (never on first app launch).
* Installs an `AVAudioEngine.inputNode` tap computing real-time **RMS amplitude** and **dominant pitch (FFT via Accelerate `vDSP`)**, mapping volume → stroke radius and pitch → palette hue.

---

## 6. Document Bundle Format (`.kidart`) & Export

### 6.1 Native Bundle Format (UTType: `org.kidsart.document`)
Use a macOS **FileWrapper / Package Bundle** (appears as a single `.kidart` file in Finder, internally structured as clean directories):
```text
MyMasterpiece.kidart/
├── manifest.json          # Format version, canvas dimensions, creation date, active palette
├── canvas.png             # Lossless RGBA PNG of the committed artwork
├── hidden_picture.png     # Optional reveal layer state
├── audio/                 # Optional attached voice recordings (.m4a)
└── studio/                # Phase 2 Studio metadata (moopies frames, stampimator paths, slideshow.json)
```
* **Why a Bundle?** Zero fragile binary blobs, trivial to inspect/recover, native macOS QuickLook (`QLPreviewProvider` extension) thumbnail support using `canvas.png`, and effortless `NSDocument` autosave/versions support.

### 6.2 Standard Exports
* **Images:** PNG (lossless), JPEG, PDF (1-page centered printable sheet), and native macOS Print (`NSPrintOperation`) so kids can print coloring pages directly.
* **Animations / SlideShows (Phase 2):**
  * **Animated GIF / APNG** via `ImageIO` (`CGImageDestination`).
  * **HEVC / H.264 `.mov` / `.mp4`** via `AVAssetWriter` + `AVAssetWriterInputPixelBufferAdaptor`, muxing recorded voiceovers and SFX tracks cleanly.

---

## 7. Security, Privacy, Sandboxing & 2027 Distribution

* **100% Offline & Zero Telemetry:** No accounts, no analytics, no network calls, no ads, no AI cloud dependencies. Safe for elementary schools and COPPA/GDPR-K environments by design.
* **App Sandbox (`com.apple.security.app-sandbox`):**
  * `com.apple.security.files.user-selected.read-write` (Open/Save dialogs)
  * `com.apple.security.print` (Printing artwork)
  * `com.apple.security.device.audio-input` (Microphone, prompted lazily only for Sound Art / Voice Recording)
* **Small Kids Mode Implementation:**
  * Uses `NSApplication.PresentationOptions` (`.hideDock`, `.hideMenuBar`, `.disableProcessSwitching` / `.disableForceQuit` where permitted within sandbox, or fullscreen `NSWindow` kiosk presentation) with a clear parent-exit gesture (`⌥⌘K` or 3-second hold on an unobtrusive corner lock icon) so young children never accidentally quit or switch apps.
* **Open-Source Distribution:** Signed & notarized Universal Binary `.dmg` / `.zip` via GitHub Actions (`xcodebuild` + `notarytool`) plus Homebrew Cask (`brew install --cask kidsart`) and optional free Mac App Store listing.
