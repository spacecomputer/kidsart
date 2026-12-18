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

#### Layout Dimensions (Minimum Window Size: `960 × 680` pt; Ideal Default: `1240 × 840` pt)
* **Left Dock Width:** `112 pt` fixed (2 columns of `44 × 44 pt` tactile buttons with `6 pt` spacing + outer padding). Large hit targets (`≥ 44 pt`) satisfy both preschool motor skills and macOS HIG accessibility guidelines.
* **Color Swatch Grid (Inside Left Dock below Tools):**
  * Active Color Preview (`52 × 28 pt`) + Eyedropper button (`💧`).
  * `4 × 4` grid of vivid swatches (`20 × 20 pt` each).
  * Palette cycle arrows (`◀` / `▶`) + shortcut hint (`C` / `N` / `R`).
* **Bottom Dynamic Options Tray:** `90 pt` height.
  * Left anchor (`102 pt` wide): **Undo Guy** button (`102 × 74 pt` animated character tile; `Shift`-click or click the corner Redo mini-button to Redo; optional `Goodies → Classic 1-Click Undo Guy` toggle alternates Undo ↔ Redo with clear `"Redo!"` feedback).
  * Right area (flexible width): Horizontal scrollable strip of `62 × 62 pt` visual preview tiles.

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
   * Stroke widths: `Thin (2px)`, `Medium (6px)`, `Thick (14px)`, `Jumbo (28px)`
   * Line styles: Solid, Dashed, Dotted, **Chalk**, Rainbow Ink, **Sound Art (Mic-Reactive)**
2. **Line / Rectangle / Oval:**
   * Stroke widths: `Thin`, `Medium`, `Thick`, `Jumbo`
   * Fill Mode (Rectangle & Oval): `Outline`, `Solid`, `Pattern`
   * Pattern Swatch Strip (8 built-in 16×16 tiling patterns + custom patterns created via **Edit 16×16**)
3. **Wacky Brush:**
   * Visual tiles for all 16 procedural presets:
     * *Leaky Pen*, *Pine Tree*, *Soap Bubbles*, *Concentric Circles*, *Northern Lights*, *Connecting Dots*, *Echo Shapes*, *Rainbow Ribbon*, *Splatter*, *Footprints*, *Spray Can*, *Kaleidoscope*, *Fuzzy*, *Mosaic*, *Stars*, *Zig-Zag*
4. **Electric Mixer:**
   * Scope toggle on left edge of tray: **Whole Page (Mega-Mixer)** (+ `"Mix Now!"` trigger) vs. **Mini Brush (Mini-Mixer)**, plus **`Alt (⌥)`** sparkles toggle (also triggered by holding `Option`!) for alternate variants (*Confetti*, *RGB Static*, *Solarize*, *Melt Up*, *Reverse Swirl*, *8-Way Kaleidoscope*, *3×3 Mirrors*)
   * Preset tiles: *Scramble Tiles*, *Melt/Drip*, *Invert*, *Raindrops*, *Snowstorm*, *Kaleidoscope Fold*, *Swirl*, *Pixelate*, *Color Switcheroo*, *Hall of Mirrors*, *TV Static*, *Ocean Wave*
5. **Paint Can:**
   * Fill Mode: *Solid Paint*, *Pattern Paint* (with 16×16 pattern picker strip + `"Edit 16×16"` button), **Linear Gradient**, **Radial Gradient**
6. **Eraser:**
   * Small Erasers: `Square` / `Round` × `Small`, `Medium`, `Big`
   * **Hidden Picture (Mystery Reveal)** 🔍: toggle + 6 mystery illustrations (*Butterfly*, *Rocket*, *Dino*, *Sailboat*, *Pirate Ship*, *Giant Squid*)
   * **Big Screen-Clearing Erasers** (visually separated by a divider):
     * **Dynamite** 🧨, **Black Hole** 🕳️, **3-2-1 Blast** 🚀, **Giant Broom** 🧹, **Curtains** 🎭
7. **Moving Van:**
   * Selection Shape: *Box (Rectangle Marquee)*, *Lasso (Freehand)*, **Magic Wand (Contiguous Color)**
   * Quick action pill: *Copy Mode (`⌥`)* toggle + `"Drop Here"` button when a selection is floating
8. **Rubber Stamp:**
   * Category pills: `Animals`, `Space`, `Dinos`, `Vehicles`, `Food`, `Nature`, `Monsters`, `My Stamps`
   * Scrollable 32×32 stamp grid (42 built-in + persistent custom stamps) + `Edit` / `New` buttons (32×32 Stamp Editor sheet with **Flip**, **Rotate 90°**, auto-cropped **From Moving Van**, and confirmed custom Delete) + **`Flip ↔ (F)`** horizontal mirror toggle (mirrors both tray previews and live ghost cursor) + visible size pills (`1×`, `2×`, `3×`, `5×`)
9. **Talking Text (`ABC`):**
   * Mode Toggle: **ABC Stamps** vs. **Typewriter**
   * Voice Preset Selector (`Classic`, `Robot`, `Squeaky`, `Monster`) & Font Selector (`Rounded`, `Playful`, `Retro Pixel`, `Poster`) + **Pattern Fill** toggle
   * In ABC Stamps Mode: clickable `A–Z`, `0–9`, `! ? ★ ♥` tiles + size pills (`1×`, `2×`, `3×`, `5×`)
   * In Typewriter Mode: Size slider (`28–160 pt`), floating on-canvas text box with **"Speak!"** and **"Stamp Text"** buttons
10. **Backgrounds / Stampscapes:**
    * Category toggle: **Coloring Pages** (9 Paint-Can-ready line art pages: *Castle*, *Ocean Reef*, *Space Base*, *Sunny Farm*, *Dino Valley*, *Pirate Ship*, *Robot Lab*, *Treehouse*, *Butterflies* — exportable as a 10-page printable activity booklet via **File → Export Coloring Book Pack (PDF)…**) vs. **Stampscapes** (8 full-color scenic backdrops including *Coral Reef* and *Candy Land*)
11. **Undo Guy & History Peek:**
    * Bottom-left animated Undo Guy button (`⌘Z` / `Shift`-click Redo / optional Classic 1-Click Undo↔Redo toggle) plus a top-left **History Peek** clock popover for 1-click jump-to-step across all 40 LZ4 Undo/Redo steps.
    * Custom 32×32 Stamps & 16×16 Patterns can be shared offline across Macs via **Goodies → Export / Import Stamps & Patterns (`.kidstamp`)** or Finder drag-and-drop.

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
| **Talking Alphabet & `Spacebar`** | Speaks letter/number, active Rubber Stamp name (`Spacebar`), or full typed sentence | `AVSpeechSynthesizer` with fun pitch multiplier presets. |
| **Voice Notes & Slide Voiceovers** | Up to 15s live microphone WAV recording (`⌥⌘R` for `.kidart` drawings or per-slide mic button in SlideShow) | Stored as 44.1 kHz mono PCM16 WAV inside `.kidart` / `.kidshow`, played back in Wacky TV, and mixed over ducked AAC soundtracks in MP4 exports. |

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
* Automatically autosaves the current canvas (including any attached voice note) continuously to `Pictures/KidsArt Autosave/`, browsable afterward via **My Artwork Gallery (`⇧⌘G`)** (blocked while Small Kids Mode is locked, along with Finder Drag-and-Drop).
* **Exit Gate:** Requires holding `⌥⌘K` or pressing-and-holding a discreet corner lock button (`🔒`) for **2.5 seconds** (with a circular progress ring) so toddlers cannot exit by accident.

---

## 7. Studio Suite & `Switcheroo` Mode Switcher (`v1.7.0`)

The slim header bar (hidden in Small Kids Mode) and the classic **`Switcheroo`** macOS menu let kids switch seamlessly across all 5 creative workspaces:

| Shortcut | Mode | Purpose & Core Controls |
| :-: | :--- | :--- |
| **`⌘1`** | **Paint** | Classic 14-tool drawing canvas, Color Swatch Grid, Dynamic Options Tray, and Undo Guy. |
| **`⌘2`** | **Moopies** | 8-frame looping canvas with 6 phase-shifted animated brushes, Onion Skin, frame stepper (`1..8`), backdrops, SlideShow send, and GIF/MP4 export. |
| **`⌘3`** | **Stampimator** | Path-recorded animation stage for up to 6 Rubber Stamp actors (`Loop`, `Bounce`, `Hop & Bounce`) over Stampscapes or the active Paint canvas. |
| **`⌘4`** | **Puppets** | Live keyboard-performed puppet theater (`A/D/W/S/Space/J/K/L` with action-matched SFX) supporting **Solo / Duet / Trio** casts (1–3 articulated puppets: *Robo-Bop*, *Barnaby Monster*, *Pip Astro-Cat*), **My Paint Canvas** or Stampscape backdrops, custom colors, disco lights, and performance recording. |
| **`⌘5`** | **SlideShow** | Visual storyboard combining Paint, Moopies, Stampimator, and Puppet clips with 8 transitions (`Cut`, `Dissolve`, `Wipe`, `Iris`, `Star Wipe ★`, `Firecracker 🧨`, `Checker`, `Curtains`), spoken narration + recorded voiceovers, **Wacky TV 📺** CRT & **Theater** modal (`Normal`, `Reverse`, `Upside Down`, `Mirror`, `Kaleido`, `0.5×/1×/2×`, **Click Mode** Storybook page-turning, and live synthesized background music), and Animated GIF / H.264 + AAC `.mp4` export. |
