# KidsArt : Paint Design Art — App Store Connect Listing Copy

All character limits verified for **Mac App Store Connect** (`v2.0.0`, Build `201`, Bundle ID `com.starcomputer.kidsart`).

---

## Core Store Fields

- **App Name** *(26 / 30 chars)*:
  ```
  KidsArt : Paint Design Art
  ```

- **Subtitle** *(30 / 30 chars)*:
  ```
  Retro Paint & Animation Studio
  ```

- **Promotional Text** *(159 / 170 chars)*:
  ```
  Paint with 16 wacky brushes, 12 Metal mixers, talking ABCs, animated erasers, a 5-module animation studio, and a live Retro 1991 skin—100% free and offline!
  ```

- **Keywords** *(98 / 100 chars — comma-separated, no spaces)*:
  ```
  kids,paint,drawing,retro,art,coloring,stamps,animation,pixel,studio,classroom,toddler,creative,mac
  ```

- **Primary Category:** `Education` *(matches `LSApplicationCategoryType = public.app-category.education`)*
- **Secondary Category:** `Graphics & Design`
- **Age Rating:** `4+` *(Select "None" for all content descriptors; eligible for Made for Kids)*
- **Price:** `Free ($0.00)`
- **Copyright:** `© 2026 Star Computer Limited`
- **Support URL:** `https://github.com/spacecomputer/kidsart/issues`
- **Marketing URL:** `https://github.com/spacecomputer/kidsart`
- **Privacy Policy URL:** `https://github.com/spacecomputer/kidsart/blob/main/docs/APP_STORE_SUBMISSION_GUIDE.md` *(or host a short static privacy page stating zero data collection)*

---

## Description *(ready to paste directly into App Store Connect)*

```text
Rediscover the pure joy of classic Macintosh painting—rebuilt natively from the ground up for modern Macs.

KidsArt : Paint Design Art is a 100% free, open-source, completely offline creative studio designed for kids, families, classrooms, and nostalgic Mac artists. There are zero subscriptions, zero ads, zero in-app purchases, and zero data collection.

CLASSIC PAINTING WITH WACKY MAGIC
• 14 Joyful Tools: Wacky Pencil (including Chalk & Sound Art), Line, Rectangle, Oval, Wacky Brush, Electric Mixer, Paint Can (Solid, 16×16 Patterns & Gradients), Eraser, Talking ABC & Typewriter, Rubber Stamps, Moving Van, Backgrounds, Idea Machine, and Talking Help.
• 16 Procedural Wacky Brushes: Paint with Leaky Pen gravity drips, Pine Trees, Bubbles, Northern Lights, Concentric Circles, Spray Can, Footprints, Splatter, Kaleidoscope, Stars, and more—hold Option for Rainbow variants!
• 12 GPU-Accelerated Electric Mixers: Swirl, Melt, Scramble, Raindrops, Confetti, Kaleidoscope Fold, Ocean Wave, Neon Solarize, and Hall of Mirrors powered by Apple Metal.
• Animated Big Erasers & Hidden Pictures: Clear the canvas with Dynamite, Black Hole, 3-2-1 Blast, Giant Broom, or Curtains—or scratch away paint to reveal 6 mystery Hidden Pictures.
• Undo Guy with History Peek: Every mistake gets a funny reaction and instant rescue, plus a 40-step visual history jump list.

TOGGLEABLE RETRO 1991 MODE (⇧⌘R)
• Flip between the clean modern macOS workspace and an authentic 1991 classic Mac skin in one click—complete with 1-bit pixel tool icons, a single-column cobalt-blue tool rail, vertical 16-color bar, crisp nearest-neighbor pixels, tiled desktop wallpapers (including PCB Circuit Board and 50% Gray Dither), and optional crunchy 11 kHz Lo-Fi retro speaker sound!

FULL 5-MODULE ANIMATION STUDIO
• Moopies: Paint 8-frame looping moving pictures with Onion Skin.
• Stampimator: Record looping and bouncing motion paths for up to 6 stamp actors.
• Digital Puppets: Perform live 1-to-3 puppet shows with keyboard dance actions and custom backdrops.
• SlideShow & Wacky TV: Combine drawings, animations, 8 classic transitions, voiceovers, and synthesized music—then export as Animated GIF or H.264 MP4 video!

CLASSROOM & FAMILY READY
• Small Kids Mode (⌥⌘K): Fullscreen distraction-free kiosk lock with automatic backups.
• Photo-to-Coloring-Page: Turn any family photo or pet picture into a Paint-Can-ready black-and-white coloring sheet.
• Printable Coloring Book Pack: Export a 10-page US Letter PDF coloring book in one click.
• Built-In Editors & Sharing: Create custom 32×32 Stamps and 16×16 Patterns, share offline .kidstamp packs, browse My Artwork Gallery (⇧⌘G), and switch spoken prompts across English, Spanish, French, and Japanese.

100% PRIVATE & OFFLINE
KidsArt never connects to the internet, never shows ads, and never tracks or collects any data.
```

---

## What's New in Version 2.0.0

```text
Welcome to KidsArt 2.0.0!
• Toggleable Retro 1991 Classic Mac Skin (⇧⌘R) with 1-bit pixel icons, vertical color bar, tiled retro backdrops, and optional Lo-Fi 11 kHz speaker sound.
• GPU-accelerated Metal Electric Mixers, bespoke per-brush sound effects, Leaky Pen drips, and custom Retina tool cursors.
• Photo-to-Coloring-Page converter, 10-page Printable Coloring Book Pack PDF, Multilingual Classroom Speech (English, Spanish, French, Japanese), and full 5-module Animation Studio with GIF & MP4 export.
```

---

## App Privacy ("Nutrition Label")

- **Data Collection:** Select **"No, we do not collect data from this app."**
- **Tracking:** `No` (matches [PrivacyInfo.xcprivacy](../Packaging/PrivacyInfo.xcprivacy)).

---

## App Review Information → Notes

```text
KidsArt : Paint Design Art is a 100% offline, open-source creative painting and animation studio for families and classrooms (zero network calls, zero ads, zero IAP, zero telemetry).

Entitlement justifications:
1. Audio Input (com.apple.security.device.audio-input): Requested lazily only when a user selects the "Sound Art" voice-reactive pencil or clicks Record inside Voice Notes / SlideShow Voiceovers.
2. Pictures Folder (com.apple.security.assets.pictures.read-write): Powers the built-in "My Artwork Gallery" (~/Pictures/KidsArt Gallery/) and Small Kids Mode automatic artwork backups.
3. User-Selected Files & Printing: Used for standard Open/Save panels (.kidart, .kidshow, .kidstamp, PNG, GIF, MP4, PDF) and printing drawings or coloring books.

Tip for reviewer: Press Shift-Command-R (or click "Retro 91" in the toolbar) to preview the toggleable Retro 1991 skin.
```
