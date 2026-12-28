# KidsArt : Paint and Art

**A free, open-source, clean-room native macOS tribute to classic 1990s *Kid Pix* & *Kid Pix Studio*, engineered natively for macOS.**

[![macOS 15+](https://img.shields.io/badge/macOS-15%2B%20Universal-blue)](https://github.com/spacecomputer/kidsart/releases/tag/v2.0.0)
[![Swift 6.2](https://img.shields.io/badge/Swift-6.2%20Strict%20Concurrency-orange)](Package.swift)
[![Tests](https://img.shields.io/badge/Tests-124%20Passing-brightgreen)](.github/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green)](LICENSE)
[![Website](https://img.shields.io/badge/Website-kidsart--d8e17.web.app-purple)](https://kidsart-d8e17.web.app)
[![Wiki](https://img.shields.io/badge/Docs-GitHub%20Wiki-blueviolet)](https://github.com/spacecomputer/kidsart/wiki)

> *"The process of drawing should be just as fun as the final picture."* — Inspired by Craig Hickman's original design philosophy.

| Modern macOS Workspace | Retro 1991 Classic Mac Skin (`⇧⌘R`) |
| :---: | :---: |
| ![Modern Paint Canvas](web/assets/modern-paint.jpg) | ![Retro 1991 Mode](web/assets/retro-1991.jpg) |

**[Download v2.0.0 DMG](https://github.com/spacecomputer/kidsart/releases/tag/v2.0.0)** &middot; **[Browse the Wiki](https://github.com/spacecomputer/kidsart/wiki)** &middot; **[Official Website](https://kidsart-d8e17.web.app)** &middot; **[Privacy Policy](https://kidsart-d8e17.web.app/privacy)**

---

## Vision & Goals

* **100% Free & Open Source:** Built by the community for families, classrooms, and anyone who misses joyful, tactile, creative software—zero subscriptions, zero ads, zero telemetry, zero internet required.
* **Classic Familiarity, 2027 Native Power:** Preserves the iconic L-shaped single-window workspace (14-tool Left Dock, Color Swatch Grid, Dynamic Bottom Options Tray, and **Undo Guy**), powered natively by **Swift 6.2+**, **SwiftUI + AppKit**, **Metal**, and **AVFoundation** at 120Hz ProMotion.
* **Clean-Room Original Assets:** All source code, Metal shaders, rubber stamps, coloring pages, hidden pictures, and playful sound effects/voice packs are 100% original community creations—never copied from proprietary *Kid Pix* releases.

---

## Documentation Suite

| Document | Audience | Contents |
| :--- | :--- | :--- |
| **[Kid Pix Deep Research](docs/RESEARCH_KID_PIX.md)** | Everyone (Product, Design, Eng) | History & philosophy, 1989–1998 Mac evolution, spatial anatomy, exhaustive catalog of all 14 core tools, 16 Wacky Brushes, 12 Electric Mixer modes, Big Erasers (Firecracker, Black Hole, Hidden Picture), Rubber Stamps & Stamp Editor, Talking Alphabet, Sound Art, Small Kids Mode, and *Studio* modules (*Moopies*, *Stampimator*, *Digital Puppets*, *SlideShow*, *Wacky TV*). |
| **[Native macOS 2027 Architecture](docs/ARCHITECTURE.md)** | Mac / Swift / Metal Engineers | Swift Package topology, SwiftUI + AppKit `MTKView` hybrid canvas bridge, GPU backing store & 64×64 LZ4 Undo tile diffs, `WackyBrush` protocol, Metal compute kernels, `AVAudioEngine` polyphonic SFX & `AVSpeechSynthesizer`, `.kidart` bundle format, sandboxing, and privacy rules. |
| **[UI, UX & Sound Specification](docs/UI_UX_SPEC.md)** | UI/UX Designers & Sound Artists | Exact window proportions & minimum dimensions, Left Dock cursor & tooltip table, Bottom Options Tray state machine for every tool, modifier key & on-screen toggle matrix, audio cue triggers, VoiceOver/Reduced Motion accessibility, and Small Kids Mode kiosk lock. |
| **[Development Roadmap & Contributor Guide](docs/DEVELOPMENT_ROADMAP.md)** | Contributors & Maintainers | Toolchain prerequisites, phased milestones (`v0.1` Alpha → `v1.0` 2027 Studio Release), deterministic GPU snapshot & undo testing strategy, Good First Issues, and clean-room licensing guidelines. |
| **[Audit & Milestone 2 Blueprint](docs/AUDIT_AND_MILESTONE2_PLAN.md)** | Engineers & Reviewers | Post-Milestone 1 audit report, bug fixes & refactoring summary, and Milestone 2 (`v0.3.0-rc`) engineering blueprint. |
| **[Milestone 2 Audit & Fix Plan](docs/MILESTONE2_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Deep Milestone 2 audit findings (autosave debounce, TCC mic bundle guard, kiosk fullscreen, Typewriter UX, pattern contrast) and completed hardening sprint. |
| **[Milestone 3 Audit & Fix Plan](docs/MILESTONE3_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Post-v1.0.0 Studio audit findings (off-main-thread GIF/MP4 export, Puppet backdrop cache & focus, Wacky TV narration guard, SlideShow file import) and v1.0.0 hardening plan. |
| **[Milestone 4 Audit & Fix Plan](docs/MILESTONE4_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Post-v1.1/v1.2 audit findings (Finder `.kidart`/`.kidshow` open, workspace-aware `⌘S`, Magic Wand background guard + `Esc`/`Delete`, async `.kidshow` open/import, Studio soundtrack pickers) and `v1.2.1` hardening plan. |
| **[Milestones 4–7 Audit & Fix Plan](docs/MILESTONES_4_TO_7_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Comprehensive v1.1–v1.5 audit (transparent PNG paste, Paint-to-SlideShow voiceover carryover, WAV slice/chunk safety, `⌘N`/`⇧⌘N` URL reset, Wacky TV keyboard Click Mode) and `v1.5.1` hardening plan. |
| **[Milestone 8 Audit & Fix Plan](docs/MILESTONE8_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Post-v1.6.0 audit (Gallery collision/sanitization, `<= 360px` thumbnails, Trash-first delete confirmation, `ImageIO` Finder drops, Small Kids Mode kiosk guards) and `v1.6.1` hardening plan. |
| **[Milestone 9 Audit & Fix Plan](docs/MILESTONE9_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Post-v1.7.0 audit (Neon Chalkboard `Alt + Invert`, normalized `Alt + Kaleidoscope`, auto-cropped Moving Van-to-Stamp, Wacky TV soundtrack caching/sync & screen-clamped Theater, confirmed editor deletes, Trio puppet spacing) and `v1.7.1` hardening plan. |
| **[Milestones 9–10 Audit & Fix Plan](docs/MILESTONES_9_TO_10_AUDIT_AND_FIX_PLAN.md)** | Engineers & QA | Post-v1.8.0 audit (Undo Guy overlay hit-testing, `.kidstamp` size/malformed-asset crash guards, atomic Coloring Book PDF export, Small Kids Mode open URL kiosk lock, trimmed history labels) and `v1.8.1` hardening plan. |
| **[Feature Completeness & Release Plan](docs/REMAINING_TASKS_AND_RELEASE_PLAN.md)** | Maintainers & Contributors | Complete feature-completeness scorecard across all docs and the 3-phase `v1.9.0 → v2.0.0` flagship release plan (all 3 phases implemented!). |
| **[v2.0.0 Pre-Launch Audit & Launch Plan](docs/V2_0_0_PRELAUNCH_AUDIT_AND_LAUNCH_PLAN.md)** | Maintainers & Release QA | Final end-to-end pre-launch audit (upright AppKit `NSCursor` geometry, off-main-thread Sobel/photo scaling, cold-launch Finder URL queue, cached Metal compute textures, GPU-vs-CPU parity) and public distribution checklist. |
| **[Mac App Store Submission Guide](docs/APP_STORE_SUBMISSION_GUIDE.md)** | Maintainers & Publishers | Step-by-step guide to signing, archiving, validating, and submitting [Xcode/KidsArt.xcodeproj](Xcode/KidsArt.xcodeproj) to App Store Connect (Universal Binary, `Assets.xcassets`, `PrivacyInfo.xcprivacy`, App Review notes). |

---

## Quick Start for Contributors

1. **Run KidsArt Studio (`v2.0.0` — Flagship 2027 Mac Release: Toggleable Retro 1991 Classic Mac Skin `⇧⌘R` + Lo-Fi 11 kHz Speaker Mode, GPU Metal Compute Mixers, Bespoke Brush SFX & Pitch, Custom Retina Cursors, Multilingual Classrooms, Photo-to-Coloring-Page, Artwork Gallery, Coloring Book Pack PDF, `.kidstamp` Packs, Full 5-Module Studio Suite!) Right Now:**
   ```bash
   swift test                       # Runs all 124 tests across Core, ProceduralBrushes, StampKit, CanvasEngine, StudioTimeline, AudioEngine
   ./Scripts/build_app.sh release   # Builds optimized KidsArt.app (add --universal for arm64 + x86_64; supports DEVELOPER_ID signing)
   ./Scripts/package_dmg.sh         # Packages drag-to-Applications build/KidsArt-2.0.0.dmg (supports NOTARY_PROFILE)
   ./Scripts/qa_smoke.sh            # Verifies Info.plist UTTypes, PrivacyInfo.xcprivacy, App Sandbox, codesign, shaders, Cask & DMG SHA-256
   open build/KidsArt.app           # Launches KidsArt Studio as a native macOS app
   open Xcode/KidsArt.xcodeproj     # Opens the App Store-ready Universal Binary Xcode project for signing & submission
   ```
   See [CONTRIBUTING.md](CONTRIBUTING.md) and [LICENSE](LICENSE) (MIT) to get involved!
   Or run directly via `swift run KidsArtApp` or open [Package.swift](Package.swift) in Xcode 16.3+ / Xcode 27+.
2. **Read the Feature Bible:** Start with [docs/RESEARCH_KID_PIX.md](docs/RESEARCH_KID_PIX.md) to understand *why* every tool behaves (and sounds) the way it does.
3. **Review the Architecture & UX Spec:** Check [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/UI_UX_SPEC.md](docs/UI_UX_SPEC.md) for module boundaries, Metal/AppKit bridges, and exact tray states.
4. **Pick a Milestone or Starter Task:** See [docs/DEVELOPMENT_ROADMAP.md](docs/DEVELOPMENT_ROADMAP.md) for upcoming Milestone 1–3 tasks and standalone *Good First Issues* (individual Wacky Brushes, Metal Electric Mixer kernels, CC0 Stamps, or CC0 Foley SFX).
