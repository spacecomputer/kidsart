# UI, UX & Sound Interaction Specification (`KidsArt`)

> **Design Goal:** Deliver immediate nostalgia and effortless muscle-memory familiarity for anyone who used classic Mac *Kid Pix* in the 1990s, while adhering to modern macOS (2026–2027) Retina clarity, Liquid Glass chrome harmony, ProMotion 120Hz responsiveness, and Apple Accessibility standards.

---

## 1. Visual Identity & Window Layout

### 1.1 Balancing Classic Charm with Modern macOS
* **The Canvas is Always Bright Paper:** Regardless of whether macOS is in Light Mode or Dark Mode, the drawing canvas itself defaults to crisp white paper (`#FFFFFF`) framed by a subtle tactile bezel so children's colors always look accurate.
* **Tactile, Chunky Chrome:** Avoid tiny 16px monochrome vector glyphs. Tool buttons in the Left Dock and Bottom Tray should feel chunky, colorful, and unmistakable (inspired by 90s Mac tactile buttons with subtle modern bevels, crisp SF Symbols/custom SVG art, and lively hover/press micro-animations).
* **No Hidden Drawers or Scrollbars:** The drawing area fits completely inside the main window frame (scaled cleanly to window aspect ratio with letterbox padding if needed), so kids never pan off-canvas into nowhere.

### 1.2 Exact Window Geometry
```text
+-----------------------------------------------------------------------------+
|  [● ● ●]  KidsArt — Untitled.kidart     [Paint] [Studio ▾] [Sound 🔊] [🔒] |  ← Slim Header / Mode Switcher
+----------+------------------------------------------------------------------+
|  Tools   |                                                                  |
| [✏️][╱ ] |                                                                  |
| [▢ ][◯ ] |                                                                  |
| [🖌️][🌪️] |                                                                  |
| [🪣][🧽] |                         DRAWING CANVAS                           |
| [🚚][🔖] |                     (Crisp 4:3 or 16:9 Artboard)                 |
| [🔤][🏞️] |                                                                  |
| [❓][💡] |                                                                  |
+----------+                                                                  |
|  Colors  |                                                                  |
| [■ Active|                                                                  |
| [][][][] |                                                                  |
| [][][][] |                                                                  |
| [][][][] |                                                                  |
| [◀][▶][💧|                                                                  |
+----------+------------------------------------------------------------------+
| [🤪 Undo]|  [Opt 1] [Opt 2] [Opt 3] [Opt 4] [Opt 5] [Opt 6] ...   [◀] [▶]   |
+----------+------------------------------------------------------------------+
```

#### Layout Dimensions (Minimum Window Size: `1024 × 720` pt; Ideal Default: `1280 × 860` pt)
* **Left Dock Width:** `104 pt` fixed (2 columns of `44 × 44 pt` tactile buttons with `6 pt` spacing + `5 pt` outer padding). Large hit targets (`≥ 44 pt`) satisfy both preschool motor skills and macOS HIG accessibility guidelines.
* **Color Swatch Grid (Inside Left Dock below Tools):**
  * Active Color Preview (`40 × 28 pt`) + Eyedropper button (`💧`).
  * `4 × 4` or `4 × 5` grid of vivid swatches (`20 × 20 pt` each).
  * Palette cycle arrows (`◀` / `▶`) + shortcut hint (`C`).
* **Bottom Dynamic Options Tray:** `84 pt` height.
  * Left anchor (`104 pt` wide): **Undo Guy** button (`84 × 72 pt` animated character tile + subtle Redo mini-button on `⇧`-hover or corner).
  * Right area (flexible width): Horizontal strip of `64 × 64 pt` visual preview tiles with `◀` / `▶` pagination arrows when options exceed visible width.

---

## 2. Left Dock Tool Roster (14 Primary Slots)

| Slot | Tool | Cursor (`NSCursor`) | Hover Tooltip (Spoken in Audio Help) |
| :-: | :--- | :--- | :--- |
| 1 | **Wacky Pencil** | Pencil tip hotspot | *"Wacky Pencil — Draw squiggly or dotted lines"* |
| 2 | **Line** | Precise crosshair | *"Line — Drag to draw straight lines"* |
| 3 | **Rectangle** | Crosshair + mini square | *"Rectangle — Drag to make boxes"* |
| 4 | **Oval** | Crosshair + mini circle | *"Oval — Drag to make circles and eggs"* |
| 5 | **Wacky Brush** | Paintbrush / dynamic badge | *"Wacky Brush — Paint wild magic tricks!"* |
| 6 | **Electric Mixer** | Blender / swirl icon | *"Electric Mixer — Scramble and remix your picture!"* |
| 7 | **Paint Can** | Tipped bucket (spout hotspot) | *"Paint Can — Pour paint to fill shapes"* |
| 8 | **Eraser** | Pink eraser / Fuse (Big Eraser) | *"Eraser — Rub out mistakes or blow up the page!"* |
| 9 | **Moving Van** | Hand / Marquee / Truck on drag | *"Moving Van — Pick up part of your picture and move it"* |
| 10 | **Rubber Stamp** | Live ghost preview of active stamp! | *"Rubber Stamp — Click to stamp stickers (Hold Shift or Option for giant!)"* |
| 11 | **Talking Text (`ABC`)** | Giant `A` stamp or I-beam | *"Talking ABCs — Stamp talking letters or type words"* |
| 12 | **Backgrounds / Stampscapes** | Scenic picture frame | *"Backgrounds — Add coloring pages or scenes"* |
| 13 | **Idea Machine (`💡`)** | Lightbulb | *"Idea Machine — Get a silly drawing idea!"* |
| 14 | **Help (`❓`)** | Question mark pointer | *"Help — Click any tool to hear what it does"* |

> **Special UX Detail — Live Stamp Ghost Cursor:** When **Rubber Stamp** is active, dynamically render the currently selected stamp (scaled accurately when `Option`, `Shift`, or `Option+Shift` is held down!) directly as the cursor preview so children see *exact* placement and size before clicking.

---

## 3. Bottom Options Tray State Machine

Selecting any tool in the Left Dock immediately swaps the Bottom Tray content:

1. **Wacky Pencil:**
   * Stroke widths: `1pt`, `3pt`, `6pt`, `12pt`
   * Line styles: Solid, Dashed, Dotted, Rainbow Ink, Chalk/Charcoal, Sound-Reactive (Mic)
2. **Line / Rectangle / Oval:**
   * Stroke widths: `2pt`, `5pt`, `10pt`, `16pt`
   * Fill Mode (Rectangle & Oval): `Outline Only`, `Solid Color Fill`, `Pattern Fill`
   * Pattern Swatch Paginator (16×16 tiling patterns: polka dots, bricks, stripes, checker, stars, scales, waves)
3. **Wacky Brush:**
   * Visual animated/illustrated tiles for each procedural preset:
     * *Leaky Pen*, *Pine Tree*, *Soap Bubbles*, *Concentric Circles*, *Northern Lights*, *Connecting Dots*, *Echo Shapes*, *Rainbow Ribbon*, *Splatter*, *Footprints*, *Spray Can*, *Kaleidoscope*, *Fuzzy*, *Mosaic*, *Stars*, *Zig-Zag*
4. **Electric Mixer:**
   * Scope toggle on left edge of tray: **Whole Page (Mega-Mixer)** vs. **Brush (Mini-Mixer)**
   * Preset tiles: *Scramble Tiles*, *Melt/Drip*, *Invert*, *Raindrops*, *Snowstorm*, *Kaleidoscope Fold*, *Swirl*, *Pixelate*, *Color Switcheroo*, *Hall of Mirrors*, *TV Static*, *Ocean Wave*
5. **Paint Can:**
   * Fill Mode: *Solid Color*, *Pattern Fill* (with pattern picker strip), *Gradient Fill* (Linear / Radial)
6. **Eraser:**
   * Small Erasers: `Small Square`, `Medium Square`, `Large Round`
   * Big Screen-Clearing Erasers (visually separated by a divider):
     * **Firecracker / Dynamite** 🧨
     * **Black Hole** 🕳️
     * **Countdown (`3-2-1`)** 🚀
     * **Giant Broom** 🧹
     * **Curtain Drop** 🎭
     * **Hidden Picture (Mystery Reveal)** 🔍 (opens selector for which mystery drawing is hidden underneath)
7. **Moving Van:**
   * Selection Shape: *Rectangle Marquee*, *Freehand Lasso*, *Magic Wand (Color Select)*
   * Quick action pill: *Copy Mode (`⌥`)* toggle button for mouse-only kids
8. **Rubber Stamp:**
   * Category tabs/pills: `Animals`, `Space`, `Dinosaurs`, `Vehicles`, `Food`, `Nature`, `Monsters`, `My Stamps`
   * Scrollable stamp grid + `Edit Stamp` button (launches 32×32 pixel editor) + visible size pills (`1×`, `2×`, `3×`, `5×`) so pre-keyboard toddlers can also resize stamps without holding `Shift`/`Option`!
9. **Talking Text (`ABC`):**
   * Mode Toggle: **Stamp Letters (`ABC` Tiles)** vs. **Typewriter Text Box**
   * Voice Preset Selector (`Classic`, `Robot`, `Squeaky`, `Monster`)
   * In Stamp Mode: clickable `A–Z`, `0–9`, `! ? ★ ♥` tiles
   * In Typewriter Mode: Font picker (playful rounded/pixel/comic fonts), Size slider, Pattern fill toggle, **"Speak!"** button

---

## 4. Sound Design & Audio Cue Matrix

Every sound must feel snappy (`< 20 ms` latency), non-fatiguing, and individually toggleable:

| Event | Audio Behavior | Implementation Notes |
| :--- | :--- | :--- |
| **Tool Select** | Short woody click / toy pop | Distinct subtle pitch per dock row. |
| **Wacky Pencil Drag** | Continuous rapid scratchy chatter | Playback rate scales gently with pointer velocity; stops cleanly on `mouseUp`. |
| **Line / Rect / Oval Drag** | Subtle rising elastic pitch; crisp pop on commit | Continuous stretch stops on release. |
| **Wacky Brush Stroke** | Bespoke SFX per brush (bubbles pop, spray hiss, rustling leaves, sci-fi synth for Aurora) | Looped or triggered at throttled intervals (e.g., max 1 trigger every 80–120 ms) to prevent audio mud. |
| **Paint Can Fill** | Liquid bucket *glug / splash* | Single one-shot buffer. |
| **Rubber Stamp Click** | Classic rubber-stamp *thump* + optional themed chirp | Larger sizes (`Option`/`Shift`) subtly pitch-shift the thump deeper! |
| **Moving Van Drag** | Engine *vroom* loop while moving + *screech* brake on drop | Volume/pitch modulates slightly with movement speed. |
| **Big Erasers** | Full 1.5s theatrical SFX (fuse hiss → BOOM; descending Black Hole whoosh; spoken 3-2-1) | Synced tightly to animation progress `t ∈ [0, 1]`. |
| **Undo Guy Click** | Randomized humorous voice line (*"Uh-oh!"*, *"I made a boo-boo!"*, *"Oops!"*) | Cycle without repeating the exact same clip twice in a row. |
| **Talking Alphabet** | Speaks letter/number or full typed sentence | `AVSpeechSynthesizer` with fun pitch multiplier presets. |

---

## 5. Accessibility & Inclusive Design (2027 Native Standards)

1. **VoiceOver & Dynamic Tool Labels:** Every button in the Left Dock, Color Grid, and Bottom Tray has descriptive `accessibilityLabel` and `accessibilityHint` strings.
2. **Keyboard-Optional Modifiers:** All modifier-key tricks (`Shift` enlarge, `Option` duplicate) have visible on-screen pill toggles in the Bottom Tray so children using trackpads, accessibility switches, or one-handed input can access every feature.
3. **Reduced Motion & Photosensitivity Safety:**
   * Respect `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` (`@Environment(\.accessibilityReduceMotion)`): replace flashing Firecracker shockwaves with a gentle fade/confetti dissolve and disable rapid strobing in Electric Mixer modes.
4. **Silent / Classroom Mode:** Single-click speaker toggle (`🔊 / 🔇`) in the window header mutes all SFX instantly for classrooms and quiet spaces, while optionally preserving visual micro-animations on Undo Guy.

---

## 6. Small Kids Mode (Preschool Lock)

Toggled via **Goodies → Small Kids Mode** (or `⌥⌘K`):
* Enters fullscreen kiosk space; hides macOS menu bar and Dock.
* Hides `File`, `Save`, `Quit`, and destructive system alerts so random key-mashing never closes the app or spawns confusing Finder sheets.
* Automatically autosaves the current canvas continuously to the user's `Pictures/KidsArt Autosave/` folder.
* **Exit Gate:** Requires holding `⌥⌘K` or pressing-and-holding a discreet corner lock button (`🔒`) for **2.5 seconds** (with a circular progress ring) so toddlers cannot exit by accident.
