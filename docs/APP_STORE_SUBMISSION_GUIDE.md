# KidsArt — Mac App Store Signing, Archiving & Submission Guide

This guide walks through signing, archiving, validating, and submitting **KidsArt (`v2.0.0`)** to **App Store Connect** via Xcode.

---

## 1. Pre-Configured App Store Assets in This Repository

Everything required by Apple's automated App Store Connect scanner is already wired into [Xcode/KidsArt.xcodeproj](../Xcode/KidsArt.xcodeproj/project.pbxproj):

| Requirement | Location | Verified Details |
| :--- | :--- | :--- |
| **Native macOS App Project** | `Xcode/KidsArt.xcodeproj` | Links all 7 local Swift packages (`KidsArtCore`, `ProceduralBrushes`, `StampKit`, `CanvasEngine`, `StudioTimeline`, `AudioEngine`, `KidsArtUI`), builds **Universal Binary (`arm64` + `x86_64`)**, embeds `KidsArt_CanvasEngine.bundle` (`CanvasShaders.metal`). |
| **App Icon Asset Catalog** | `Packaging/Assets.xcassets/AppIcon.appiconset` | All 10 Retina & 1x macOS icon sizes (`16×16` through `512×512@2x`), compiling to `Assets.car` + `AppIcon.icns`. |
| **Apple Privacy Manifest** | `Packaging/PrivacyInfo.xcprivacy` | `NSPrivacyTracking = false`, empty `NSPrivacyCollectedDataTypes`, Required Reason APIs declared (`SystemBootTime` `35F9.1`, `FileTimestamp` `C617.1` & `DDA9.1`, `UserDefaults` `CA92.1`). |
| **App Sandbox & Hardened Runtime** | `Packaging/KidsArt.entitlements` | `com.apple.security.app-sandbox`, `files.user-selected.read-write`, `assets.pictures.read-write`, `print`, `device.audio-input`. |
| **Export Compliance & UTTypes** | `Xcode/Info.plist` | `ITSAppUsesNonExemptEncryption = NO`, `LSApplicationCategoryType = public.app-category.graphics-design`, `NSMicrophoneUsageDescription`, `.kidart` / `.kidshow` / `.kidstamp` UTTypes. |

---

## 2. Step-by-Step Xcode Submission Workflow

1. **Open the App Project in Xcode:**
   ```bash
   open Xcode/KidsArt.xcodeproj
   ```
2. **Select Your Developer Team & Bundle ID:**
   * Click the **KidsArt** project in the Project Navigator → **KidsArt** target → **Signing & Capabilities**.
   * Ensure **Automatically manage signing** is checked and select your **Apple Developer Team**.
   * Update **Bundle Identifier** (`org.kidsart.macos`) to match the App ID you registered in [App Store Connect](https://appstoreconnect.apple.com) (if different).
3. **Select Universal Destination & Archive:**
   * In the Xcode toolbar destination picker, choose **Any Mac (Apple Silicon, Intel)**.
   * Run **Product → Archive**.
4. **Validate & Upload:**
   * In the **Organizer** window, select the newly created **KidsArt 2.0.0 (200)** archive.
   * Click **Validate App** to confirm App Store signing, entitlements, icons, and privacy manifest pass Apple's checks.
   * Click **Distribute App → App Store Connect → Upload**.

---

## 3. App Store Connect Metadata & Review Notes Checklist

* **Category:** Primary: **Graphics & Design** (`public.app-category.graphics-design`) · Secondary: **Education** or **Kids** (optional).
* **Age Rating:** **4+** (Zero violence, zero ads, zero in-app purchases, zero external web browsing, 100% offline).
* **App Privacy ("Nutrition Label"):** Select **"No, we do not collect data from this app."** KidsArt makes zero network requests and bundles no third-party SDKs.
* **Mac App Store Screenshots:** Capture at least 3–5 screenshots at `1280×800`, `1440×900`, `2560×1600`, or `2880×1800` showcasing:
  1. Modern macOS Paint Canvas with Wacky Brushes & Rubber Stamps
  2. **Retro 1991 Mode** (`⇧⌘R`) with the classic single-column pixel tool rail, vertical color bar, and PCB desktop backdrop
  3. **SlideShow & Wacky TV** / **Digital Puppets** Studio Suite
  4. **Artwork Gallery** & **Photo-to-Coloring-Page**
* **Suggested App Review Notes (for Sandbox & Microphone Entitlements):**
  > *KidsArt is a 100% offline, open-source creative painting and animation studio for families and classrooms. Microphone access (`device.audio-input`) is requested lazily only when a user activates the "Sound Art" voice-reactive pencil or clicks Record inside Voice Notes / SlideShow Voiceovers. Pictures folder access (`assets.pictures.read-write`) powers the built-in "My Artwork Gallery" (`~/Pictures/KidsArt Gallery/`) and Small Kids Mode automatic backups.*

---

## 4. Direct DMG / Homebrew Cask Release (Optional Companion to Mac App Store)

To simultaneously publish a Developer-ID signed & notarized `.dmg` for GitHub Releases and Homebrew Cask (`Packaging/kidsart.rb`):

```bash
DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE="AC_NOTARY_PROFILE" \
./Scripts/package_dmg.sh --universal
./Scripts/qa_smoke.sh
```

Copy the `SHA-256` printed by `./Scripts/qa_smoke.sh` into [Packaging/kidsart.rb](../Packaging/kidsart.rb) and attach `build/KidsArt-2.0.0.dmg` to your GitHub `v2.0.0` Release.
