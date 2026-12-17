# Deep Research: Classic Mac *Kid Pix* (1989–1998)

> **Purpose:** This document captures a comprehensive product, UX, audio, and feature analysis of the classic Macintosh versions of **Kid Pix**—from Craig Hickman's original Macintosh release through *Kid Pix 2.0* and *Kid Pix Studio / Studio Deluxe*. It serves as the canonical feature specification and design-philosophy reference for building a free, open-source, clean-room native macOS tribute targeting 2027.

---

## 1. Historical Context & Core Design Philosophy

### 1.1 Origin Story
In 1988–1989, artist, educator, and programmer **Craig Hickman** watched his three-year-old son, Ben, attempt to use Apple's *MacPaint*. While Ben grasped mouse pointing and clicking immediately, he repeatedly got trapped by modal dialogs, nested file systems, scrollbars, and tiny tool targets that caused the program or his drawing to disappear.

Hickman set out to build the **anti-MacPaint**: a bitmap painting environment where a young child could explore freely without ever getting lost or punished for curiosity. After sharing early versions as freeware/shareware on Macintosh bulletin boards (starting in 1989), Hickman partnered with **Brøderbund Software** to release **Kid Pix 1.0** commercially in 1991. Brøderbund's sound and illustration teams expanded the audio-visual personality that made the app a fixture in homes and elementary school computer labs worldwide.

### 1.2 The Five Pillars of the Kid Pix Philosophy
Any modern faithful recreation must preserve these foundational tenets rather than merely copying icons:

1. **Zero Dead Ends ("Child-Safe Exploration"):** No hidden sub-menus required to do basic art, no accidental loss of work via confusing dialogs, and no scrollbars that pan the canvas into blank white voids. Every core tool is visible on screen at all times.
2. **Process Over Product:** In adult graphics apps, tools aim for predictable precision. In Kid Pix, the *act* of dragging the mouse is the entertainment—splattering, bubbling, dripping, scrambling, and stamping.
3. **Joyful Destruction:** Erasing or starting over is never a sterile `Cmd+A -> Delete`. Destruction is celebrated as a creative performance (the Dynamite/Firecracker explosion, the Black Hole vortex, or scrubbing away paint to uncover a Hidden Picture).
4. **Immediate Multi-Sensory Feedback:** Every click, drag, fill, move, stamp, and undo produces synchronous, playful sound effects or spoken voice lines. Audio reinforces cause-and-effect, especially for pre-readers.
5. **Iconic, Self-Evident Controls (Pre-Reader Accessibility):** Tools, sub-options, and even creative prompts can be navigated without reading ability, aided by large hit targets, distinct pictorial icons, and spoken feedback.

### 1.3 Classic Macintosh Era Evolution
| Era / Version | Year | Key Milestones & Scope |
| :--- | :--- | :--- |
| **Kid Pix (Shareware)** | 1989 | Craig Hickman's monochrome (1-bit) Mac bitmap canvas; early procedural brushes, Rubber Stamps inspired by Apple's **Cairo** bitmap font (designed by Susan Kare), and playful erasers. |
| **Kid Pix 1.0 / 1.1 / 1.2** | 1991 | Brøderbund commercial release. Added rich color support, digitized sound effects for every tool, the **14-tool** left palette, **Electric Mixer**, **Moving Van**, **Undo Guy**, **Talking Alphabet**, and **Small Kids Mode**. |
| **Kid Pix Companion** | 1992 | Expansion adding **SlideShow** sequencing, **Sound Recording**, QuickTime movie import/playback, and additional stamp/hidden-picture sets. |
| **Kid Pix 2.0** | 1994 | Bundled core Kid Pix + Companion features into a unified 256-color Mac application with expanded stamp libraries, patterns, and SlideShow integration. |
| **Kid Pix Studio & Studio Deluxe** | 1995–1998 | Expanded from a single canvas into a 5-module multimedia suite: **Kid Pix**, **Moopies**, **Stampimator**, **Digital Puppets**, and **SlideShow** (plus **Wacky TV** playback and **Stampscapes** backgrounds). |
| **Later Era (Deluxe 3 / 4 / 3D)** | 2000+ | Shifted toward 3D-rendered UI chrome, heavier menus, and altered tools (e.g., replacing Dynamite with a Fire Hose). Most community nostalgia centers on the **1991–1998 classic 2D Mac era**. |

> **Target Era for Our Open-Source Project:** Prioritize complete fidelity to the **Kid Pix 1.0 / 2.0** core painting experience as the rock-solid foundation, layered cleanly with the beloved **Kid Pix Studio** multimedia modules (*Moopies*, *Stampimator*, *Digital Puppets*, *SlideShow*, *Sound Art*).

---

## 2. Screen Layout & Spatial Anatomy

Classic Kid Pix uses a strict, fixed-frame **L-shaped chrome** surrounding a crisp white drawing canvas, guaranteeing the child never loses their workspace:

```text
+-----------------------------------------------------------------------+
|  Apple  File  Edit  Goodies  Switcheroo  (Menu Bar - hidden in        |
|                                           Small Kids Mode)            |
+--------+--------------------------------------------------------------+
| [Tool] |                                                              |
|  1..14 |                                                              |
|        |                                                              |
|  Left  |                    MAIN DRAWING CANVAS                       |
|  Tool  |              (Fixed aspect / zero scrollbars)                |
|  Dock  |                                                              |
|        |                                                              |
+--------+                                                              |
| Color  |                                                              |
| Picker |                                                              |
| Swatch |                                                              |
+--------+--------------------------------------------------------------+
| [Undo] |          DYNAMIC TOOL OPTIONS TRAY (Bottom Bar)              |
|  Guy   |   (Changes completely depending on active Left Tool!)         |
+--------+--------------------------------------------------------------+
```

### Key Spatial Regions
1. **Left Tool Dock (14 Iconic Tools):** Large, high-contrast square buttons arranged vertically (typically 1 column or compact 2-column strip depending on screen height). Selecting a tool plays a subtle click/cue and immediately swaps the Bottom Options Tray.
2. **Color Picker / Palette Block:** Situated directly beneath the primary drawing tools on the left dock. Displays the active foreground color swatch alongside a compact grid of vivid colors plus an expansion arrow/pager (`C` key cycles palettes in modern tributes) and an eyedropper/custom color option.
3. **Bottom Dynamic Options Tray:** Horizontal strip across the bottom displaying **visual thumbnails** for the active tool's sub-modes, stroke widths, fill patterns, stamp categories, eraser animations, mixer presets, or alphabet tiles. Pagination arrows scroll horizontally through sets of options.
4. **Undo Guy Dock:** Positioned prominently in the bottom-left corner (or bottom of the tool column) so it is always one click away. Features an expressive animated character face/icon that reacts when clicked.
5. **Menu Bar (`File`, `Edit`, `Goodies`, etc.):** Standard Mac pull-down menus for power users, teachers, and parents—completely concealable via **Small Kids Mode**.

---

## 3. Exhaustive Feature & Tool Catalog

### 3.1 The 14 Classic Left-Toolbar Tools

| # | Tool Name | Icon Metaphor | Core Behavior & Options Tray Contents | Audio Signature |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Wacky Pencil** | Pencil | Freehand 1px–multi-px drawing. Options tray provides stroke widths, dotted/dashed styles, and pattern/rainbow inks. `Shift` constrains straight horizontal/vertical strokes. | Rapid pitch-varied pencil scratching noise tied to cursor movement. |
| **2** | **Line Tool** | Diagonal Line | Click-and-drag straight lines with live rubber-band preview. Options tray offers multiple stroke widths and patterned line textures. `Shift` snaps to 45°/90° increments. | Ascending/descending synth or zip sound while dragging, resolving on release. |
| **3** | **Rectangle Tool** | Square / Rectangle | Click-and-drag boxes. Options tray offers border widths and fill modes: **Outline only**, **Solid Color Fill**, or **Pattern Fill**. `Shift` constrains to a perfect square. | Mechanical ratchet/stretch sound on drag; crisp pop/thud on release. |
| **4** | **Oval Tool** | Circle / Oval | Click-and-drag ellipses. Options tray mirrors Rectangle: border widths + outline, solid, or pattern fills. `Shift` constrains to a perfect circle. | Elastic boing/stretch feedback; pop on completion. |
| **5** | **Wacky Brush** | Paintbrush with splatters | **Signature generative brush engine** (see Section 3.2). Instead of static circles, dragging spawns procedural, algorithmic, and physics-inspired strokes. | Unique bespoke sound effect mapped to *each* brush preset! |
| **6** | **Electric Mixer** | Kitchen Blender / Eggbeater | **Whole-canvas or localized image-scrambling & FX engine** (see Section 3.3). Transforms existing artwork instantaneously or interactively. | Mechanical whirring/blending, bubbling, or zap sounds per mode. |
| **7** | **Paint Can (Bucket)** | Tipped Paint Bucket | Flood-fill contiguous regions. Options tray offers **Solid Colors**, **Two-Color Patterns**, and **Gradients/Textures**. Supports filling enclosed shapes or the entire background. | Wet liquid splash/glug on fill. |
| **8** | **Eraser** | Pink Eraser / TNT / Vortex | Both localized scrubbing erasers (small/medium/large square & round) AND **Big Screen-Clearing Erasers** (see Section 3.4). | Scrubbing squeak for small erasers; dramatic theatrical SFX for Big Erasers. |
| **9** | **Moving Van (Truck)** | Delivery Truck | Selection & relocation tool. Marquee/lasso selects a region, "loads" it into the truck, and lets the user drag it elsewhere on the canvas. `Option`-drag clones/stamps copies. | Truck engine revving (`vroom!`) while dragging, followed by screeching brakes on drop. |
| **10** | **Rubber Stamp** | Hand Stamp | Places crisp bitmap/vector clip-art stickers onto the canvas (see Section 3.5). Supports 4 size tiers via `Option`, `Shift`, and `Option+Shift`. | Physical rubber-stamp *thump* plus optional per-stamp themed sound effect. |
| **11** | **Alphabet / Talking Text** | `ABC` Block | Dual text system: (a) **Talking Alphabet** letter-stamps that speak letter names aloud when clicked/stamped; (b) **Typewriter / Text Box** mode for typed sentences with font/size/pattern options and text-to-speech playback. | Spoken letter names (`"A!"`, `"B!"`) in playful voices; typewriter clacks when typing. |
| **12** | **Backgrounds / Stampscapes** | Scenic Frame *(Studio)* | Drops pre-illustrated full-canvas backgrounds (space, underwater, prehistoric, castle, farm, coloring-book line art) behind or onto the canvas. | Gentle chime or scene-setting ambient cue. |
| **13** | **Undo Guy** | Cartoon Face / Bomb | Single-click safety net that reverts the last stroke/action (clicking again toggles Redo in many builds, or provides multi-level undo in modern ports). | Animated mouth/face + randomized voice lines (see Section 3.6). |
| **14** | **Question Mark / Idea Machine** | `?` or Lightbulb | Built-in spoken/visual help and **"Pick a Draw Me"** creative prompt generator (e.g., *"Draw a purple dinosaur eating spaghetti on the moon!"*). | Cheerful chime + spoken prompt narration. |

*(Note: Depending on version—Kid Pix 1.0 vs. Kid Pix 2.0 vs. Studio—tools like **Eyedropper / Color Picker**, **Sound Recorder**, or **Switcheroo** appear either as dock icons or inside the Goodies menu and bottom tray. For our 2027 Mac app, keeping the classic 14-slot left dock familiarity while housing Eyedropper in the Color Picker block and Studio modes in a clean top mode switcher preserves instant recognition.)*

---

### 3.2 Wacky Brush Modes (Generative & Procedural Drawing)
The **Wacky Brush** is the heart of Kid Pix's algorithmic creativity. Rather than simple alpha-blended round dabs, each brush preset is a self-contained procedural generator driven by pointer position, velocity, and elapsed time:

1. **Leaky Pen (Dripping Paint):** Draws a base stroke while spawning vertical gravity-driven paint drips whose length depends on dwell time.
2. **Pine Tree / Fractal Tree:** Moving the mouse sprouts branching evergreen trees or recursive fractal limbs along the path.
3. **Soap Bubbles:** Spawns translucent/outlined circles of varying radii that drift or cluster along the stroke, popping with bubble sounds.
4. **Concentric Circles (Bullseye):** Rapidly stamps expanding/shrinking nested rings in alternating or rainbow colors.
5. **Northern Lights (Aurora):** Sweeps vertical shimmering gradient ribbons that follow horizontal pointer motion.
6. **Connecting Dots / Constellation:** Drops numbered or glowing nodes connected by thin geometric web/triangulation lines to nearby previous points.
7. **Echo / Bouncing Shapes:** Trails decaying/oscillating squares, stars, or triangles behind the cursor.
8. **Rainbow / Neon Ribbon:** Smoothly cycles hue across the active palette along arc-length distance.
9. **Splatter / Jackson Pollock:** Fires randomized droplets and directional spray specks scaled by pointer speed.
10. **Footprints / Tracks:** Stamps alternating left/right animal paws, muddy boots, or tire tracks rotated dynamically along the stroke tangent vector!
11. **Spray Can / Airbrush:** Classic stochastic pixel dither spray (feels authentically 90s Mac).
12. **Kaleidoscope / Symmetry Brush:** Mirrors strokes across 4-way, 6-way, or 8-way radial axes simultaneously.
13. **Fuzzy / Furry Caterpillar:** Renders textured, bristling perpendicular hairs along the stroke path.
14. **Pixel / Mosaic Blocks:** Quantizes the stroke to chunky grid tiles filled with random or palette-locked shades.
15. **Stars / Galaxy:** Scatters twinkling 4-point and 5-point stars with glowing halos.
16. **Zig-Zag / Lightning:** Perturbs the path with high-frequency perpendicular sawtooth jitter.

---

### 3.3 Electric Mixer Modes (Canvas-Wide & Localized Effects)
When the **Electric Mixer** is selected, the bottom tray presents whole-canvas (Mega-Mixer) and brush-scoped (Mini-Mixer) transformations:

* **Scatter / Scramble (Puzzle Tiles):** Slices the canvas into grid blocks and randomly shuffles or rotates tiles.
* **Fire / Melt / Drip:** Vertically smears pixels downward like melting wax or dripping wet paint.
* **Invert / Negative:** Flips RGB color channels across the canvas (or inside a localized brush).
* **Raindrops / Ripples:** Applies radial water-ripple distortion rings across the artwork.
* **Snowstorm / Confetti:** Overlays swirling white snowflakes or multicolored confetti specks across the canvas.
* **Kaleidoscope Fold:** Reflects one quadrant of the existing painting symmetrically across all four quadrants.
* **Swirl / Vortex:** Twists pixels around the canvas center or pointer origin.
* **Pixelate / Mosaic:** Downsamples the canvas into chunky retro blocks.
* **Color Switcheroo / Hue Shift:** Remaps all existing colors on the canvas to a randomized or cycled palette.
* **Zoom / Hall of Mirrors:** Recursively tiles shrinking copies of the canvas into itself.
* **Static / TV Snow:** Adds playful retro monochrome or RGB noise speckling.
* **Wavy / Ocean Warp:** Sinusoidally displaces rows/columns horizontally or vertically.

---

### 3.4 Erasers & "Big Screen-Clearing" Theatrics
Standard erasers in the options tray provide small, medium, and large square/circle erasing (supporting `Shift` for straight-line erasing). Beyond those, Kid Pix provides **theatrical full-canvas erasers** that play an animated transition before resetting the canvas:

1. **Firecracker / Dynamite (The Icon):** Drops a sizzling stick of dynamite in the center of the canvas, triggers a rapid series of expanding concentric black-and-white / comic-book starburst shockwaves with a booming explosion sound, and leaves a clean white canvas.
2. **Black Hole:** Spawns a spinning gravitational singularity in the center of the canvas that warps and sucks the entire drawing inward into nothingness with a descending sci-fi whoosh.
3. **Countdown (`3... 2... 1... Blastoff!`):** Stamps giant shrinking/flashing numbers across the screen synced to spoken countdown audio before clearing.
4. **Paint Sweep / Giant Broom:** A massive push-broom or windshield wiper sweeps across the canvas from left to right, pushing the artwork off-screen.
5. **Curtain Drop / Trapdoor:** Drops stage curtains or splits the canvas down the middle to reveal a fresh sheet.
6. **Hidden Picture (Brass-Rubbing Reveal):** Instead of erasing to blank white, scrubbing across the canvas acts like a scratch-off lottery ticket or brass rubbing—gradually revealing a pre-loaded monochrome or halftone mystery illustration (e.g., butterfly, dinosaur, pirate ship, magnet, squid) hidden underneath!

---

### 3.5 Rubber Stamps & The Stamp Editor
* **Stamp Library:** Classic Kid Pix 1.0 debuted with **112 stamps** heavily inspired by Susan Kare's iconic **Cairo** bitmap symbol font, later growing into hundreds of categorized full-color stamps (Animals, Dinosaurs, Space, Vehicles, Food, People, Holidays, Fantasy, Nature, Monsters).
* **4-Tier Modifier Scaling:**
  * **Click:** Default size (e.g., 32×32 or 64×64 logical points).
  * **Hold `Option` (`⌥`):** Medium-large stamp (1.5×–2×).
  * **Hold `Shift` (`⇧`):** Large stamp (3×).
  * **Hold `Option + Shift` (`⌥⇧`):** Giant, near-screen-filling stamp (5×–6×).
* **Click-and-Drag Spraying:** Dragging while holding click continuously stamps along the path (great for herds of dinosaurs or fields of flowers).
* **Built-in Stamp Editor:** Accessible from the *Goodies* menu or an "Edit Stamp" button in the tray. Opens a zoomed pixel-grid editor (e.g., 32×32) where kids can draw or recolor their own custom Rubber Stamps and save them into a personal "My Stamps" tray!

---

### 3.6 Undo Guy
* **Visual Behavior:** A cartoon character sitting in the bottom-left dock. Hovering or clicking animates his expression (wide-eyed surprise, shrug, grinning, or exploding-hair shock).
* **Audio Behavior:** Rotates randomly through short, punchy, expressive voice lines:
  * *"I made a boo-boo, yeah!"*
  * *"Uh-oh!"*
  * *"Oops!"*
  * *"Oh no!"*
  * *"Wait a minute!"*
  * *"My bad!"*
  * *"Yikes!"*
  * *"No way!"*
* **Functional Behavior:** In classic Kid Pix, Undo Guy functioned as a 1-step Undo/Redo toggle (clicking twice restored what you undid, preventing panic if clicked by mistake). In a modern 2027 Mac app, **Cmd+Z / Edit Menu should support deep multi-step Undo/Redo**, while clicking **Undo Guy** steps backward through the undo stack (with an adjacent small Redo arrow or `Shift`-click on Undo Guy to Redo, preserving the effortless 1-click safety net).

---

### 3.7 Text, Talking Alphabet & Sound Art
* **Talking Alphabet Tray:** Displays `A–Z` and `0–9` as stampable tiles. Clicking a letter stamps it at the cursor (or next typewriter slot) and speaks the letter aloud (with a voice selector—e.g., Kid, Robot, Monster, Squeaky, Classic).
* **Typewriter / Floating Text Box:** Lets older children type full sentences, pick playful fonts, apply solid or patterned text colors, drag the box before committing it to pixels, and click a **"Speak"** button to hear the whole sentence read aloud.
* **Sound Art (Voice-Reactive Painting):** Introduced in later editions (*Deluxe 3*), uses the Mac's built-in microphone input level and pitch to modulate brush size, color, or squiggle amplitude in real time—singing or clapping creates bursts of visual art on the canvas!

---

### 3.8 Keyboard Shortcuts & Modifier Matrix
Classic Kid Pix and community recreations (`kidpix-js`) established a beloved keyboard interaction layer:

| Key / Modifier | Behavior |
| :--- | :--- |
| **`Shift` (`⇧`)** | Enlarges stamps (3×); constrains Line to 45°/90°, Rectangle to Square, Oval to Circle; straightens Pencil/Eraser strokes. |
| **`Option` (`⌥`)** | Enlarges stamps (2×); Moving Van duplicates selection instead of cutting; toggles alternate Wacky Brush / Mixer variation. |
| **`Option + Shift` (`⌥⇧`)** | Giant stamp (5×–6×)! |
| **`Command` (`⌘`) + `Z` / `⇧⌘Z`** | Undo / Redo (also mapped to Undo Guy click). |
| **`C` key** | Cycles through curated color palettes (Classic 16, Pastel, Neon, Earth, Monochrome). |
| **`N` key** | Steps to the **Next** color in the current palette. |
| **`R` key** | Selects a **Random** color from the current palette. |
| **`Spacebar` (when using Stamp/Alphabet)** | Speaks/repeats the active sound or cycles stamp orientation/variant. |

---

### 3.9 Menus, "Goodies", & Small Kids Mode
* **File Menu:** New, Open, Save, Save As, Export Image/Movie, Print (kids loved printing black-and-white outlines to color with real crayons!).
* **Edit Menu:** Undo, Redo, Cut, Copy, Paste, Clear Canvas, Flip Horizontal, Flip Vertical, Rotate 90°, Invert Colors.
* **Goodies Menu (The Secret Toybox):**
  * **Small Kids Mode:** Locks out the top macOS menu bar, hides destructive file/quit prompts, enlarges hit targets, and constrains the app to fullscreen kiosk play (exited only via a parent/teacher key chord like `Option + Command + K` or holding `Esc` for 3 seconds).
  * **Pick a Draw Me / Idea Machine:** Speaks and displays a whimsical randomized drawing prompt.
  * **Stamp Editor:** Opens the custom stamp pixel painter.
  * **Pattern Editor:** Opens a 16×16 tiling pattern creator for Paint Can and Shapes.
  * **Record Sound:** Records up to 10–30 seconds of microphone audio to attach to a drawing or slide.
  * **Color Switcheroo / Palette Selector:** Switches color themes or remaps canvas colors.
  * **Backgrounds / Coloring Book Pages:** Loads black-and-white line drawings ready for Paint Can flood-filling.
  * **Sound Effects Toggle:** Mute/Unmute SFX (while keeping macOS accessibility visual cues intact).

---

### 3.10 *Kid Pix Studio* Multimedia Modules (Phase 2 / v1.0 Scope)
When children finish static drawings, *Kid Pix Studio* turns them into animated movies and interactive shows:

1. **Moopies (Moving Pictures):**
   * A looping animated canvas (e.g., 8–24 frame loop or continuous animated layers) where strokes painted with **Animated Wacky Brushes** keep shimmering, bubbling, and moving after you lift the mouse, paired with looping music tracks.
2. **Stampimator:**
   * A path-based animation stage. Place a background and up to 4–8 animated or static stamps ("actors"), then **click and drag each stamp** along a path while recording. On playback, stamps walk/fly/bounce along their recorded spline paths while cycling sprite frames.
3. **Digital Puppets:**
   * Interactive puppet theater. Choose a background and 1–3 articulated puppets; pressing **keyboard keys** (`A–Z`, `1–9`, arrow keys) triggers live puppet limbs, head turns, jumps, facial expressions, and sound effects in real time—recordable into a performance!
4. **SlideShow (Storybook & Movie Maker):**
   * A visual storyboard grid where kids drop saved Kid Pix drawings, Moopies, Stampimators, and Puppet shows into numbered slots. Each slot lets them pick:
     * **Transition effect** (dissolve, checkerboard, wipe, star-wipe, iris, firecracker transition, curtains)
     * **Duration** (or wait for click)
     * **Attached Sound / Voice Narration / Background Music**
   * Plays back full-screen or inside **Wacky TV**, and exports to a standalone `.mov` / `.mp4` video to share with family.
5. **Wacky TV:**
   * A retro CRT television frame for watching SlideShows or Moopies with playful real-time playback toggles: normal, **reverse**, **upside-down**, **mirror-flipped**, **kaleidoscope**, or **fast-forward/slow-mo**.

---

## 4. Clean-Room Open-Source Legal & IP Guardrails

Because *Kid Pix* trademarks, original Brøderbund/The Learning Company/Software MacKiev source code, original stamp bitmaps, and original digitized voice recordings remain proprietary IP:
* **Do NOT** extract, bundle, or redistribute any assets, ROMs, `.rsc` resource forks, fonts, stamps, or `.wav`/`.aiff` audio files from original Kid Pix releases.
* **Do** build a **100% clean-room implementation**:
  * **Original Name & Branding:** e.g., **KidsArt** (matching the repo name `/kidsart`), or community-chosen title, clearly described as an open-source tribute inspired by classic children's paint software.
  * **Original Artwork & Stamps:** Author fresh vector/pixel stamps (SVGs + crisp pixel art) and coloring-book backgrounds licensed under **CC0 / MIT / CC-BY**.
  * **Original Sound & Voice Pack:** Record original foley SFX and playful volunteer voice packs (or synthesize via procedural audio + `AVSpeechSynthesizer`) licensed cleanly under **CC0 / MIT**.
  * **Original Procedural Shaders & Algorithms:** Implement all Wacky Brushes, Electric Mixers, and Big Erasers from first-principles math and Metal shaders.
