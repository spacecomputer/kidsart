# File Formats & Privacy Architecture

---

## Open Document Formats (Zero Lock-In)

All KidsArt files are standard, inspectable open formats registered with macOS Launch Services (`LSHandlerRank = Owner`):

### 1. `.kidart` — Drawing Bundle (`org.kidsart.document`, `com.apple.package`)
A clean macOS folder package containing:
- `canvas.png` — Lossless RGBA8 canvas raster (`1600×1200` 4:3 or `1920×1080` 16:9)
- `manifest.json` — Canvas dimensions, active palette ID, creation metadata
- `QuickLook/Thumbnail.png` — Downscaled `<= 512 px` Finder preview thumbnail
- `audio/voice_note.wav` *(optional)* — 44.1 kHz 16-bit mono PCM recorded voice note

### 2. `.kidshow` — SlideShow Storyboard (`org.kidsart.slideshow`, `com.apple.package`)
- `manifest.json` — Ordered slide metadata, durations, transitions, narrations, soundtrack preset
- `slides/slide_<n>_frame_<m>.png` — Full static or multi-frame animated Moopie/Puppet frames
- `audio/slide_<n>.wav` *(optional)* — Per-slide recorded voiceovers
- `QuickLook/Thumbnail.png` — Finder preview thumbnail

### 3. `.kidstamp` — Custom Stamp & Pattern Pack (`org.kidsart.stamppack`, `public.json`)
- Portable JSON archive containing user-created `32×32` RGBA stamps and `16×16` bitmask patterns, validated with strict `16 MB` / `256`-item safety limits on import.

---

## 100% Offline & Child-Safe Privacy

- **App Sandbox + Hardened Runtime (`Packaging/KidsArt.entitlements`):**
  - **Zero Network Entitlements:** KidsArt cannot make outbound or inbound network connections.
  - **`device.audio-input`:** Requested lazily only when using *Sound Art* or recording Voice Notes / SlideShow Voiceovers; audio never leaves your Mac.
  - **`assets.pictures.read-write`:** Powers *My Artwork Gallery* (`~/Pictures/KidsArt Gallery/`) and Small Kids Mode local autosaves.
  - **`files.user-selected.read-write` & `print`:** Standard macOS Open/Save panels and Printing.
- **Privacy Manifest (`Packaging/PrivacyInfo.xcprivacy`):** Declares `NSPrivacyTracking = false`, empty `NSPrivacyCollectedDataTypes`, and Required Reason APIs (`SystemBootTime 35F9.1`, `FileTimestamp C617.1/DDA9.1`, `UserDefaults CA92.1`).
- **Full Privacy Policy:** [https://kidsart-d8e17.web.app/privacy](https://kidsart-d8e17.web.app/privacy)
