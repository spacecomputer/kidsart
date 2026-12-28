# Getting Started

KidsArt is a Universal Binary supporting both **Apple Silicon (M1–M4+)** and **Intel Macs** running **macOS 15 Sequoia** or newer.

---

## 1. Install KidsArt

### Option A — Mac App Store
Search for **KidsArt : Paint and Art** on the Mac App Store (free, sandboxed, automatic updates).

### Option B — Direct DMG Download (GitHub Releases)
1. Download **`KidsArt-2.0.0.dmg`** from the [v2.0.0 Release page](https://github.com/spacecomputer/kidsart/releases/tag/v2.0.0).
2. Double-click the `.dmg` file and drag **KidsArt.app** into your **Applications** folder.
3. Launch **KidsArt** from Applications or Spotlight.

### Option C — Homebrew Cask
Using the included formula at [`Packaging/kidsart.rb`](https://github.com/spacecomputer/kidsart/blob/main/Packaging/kidsart.rb):
```bash
brew install --cask ./Packaging/kidsart.rb
```

### Option D — Build From Source
Requires Xcode 16.3+ / Swift 6.2+:
```bash
git clone https://github.com/spacecomputer/kidsart.git
cd kidsart
swift test
./Scripts/build_app.sh release
open build/KidsArt.app
```

---

## 2. Your First 2-Minute Tour

1. **Pick a Tool on the Left:** Try **Wacky Brush** → select **Soap Bubbles**, **Pine Tree**, or **Rainbow Ribbon** in the bottom tray and drag across the canvas!
2. **Try an Electric Mixer:** Switch to **Electric Mixer** and click **Swirl**, **Melt**, **Kaleidoscope**, or **Ocean Wave** (hold **`⌥ Option`** for secret alternate modes like **Confetti** and **Neon Chalkboard Solarize**!).
3. **Click Undo Guy:** Made a hilarious mess? Click **Undo Guy** at bottom-left for a silly voice reaction and instant undo—or click his tiny **clock badge** to jump to any of the last 40 steps!
4. **Flip Into Retro 1991 Mode:** Press **`⇧⌘R`** (or click **Retro 91** in the top bar) to transform the entire workspace into classic 1991 Macintosh paint chrome without losing a single pixel.
5. **Save or Export:** Press **`⌘S`** to save a `.kidart` bundle (with Finder QuickLook previews!), click **Gallery (`⇧⌘G`)** for one-click visual saving, or export PNG / Printable PDF.
