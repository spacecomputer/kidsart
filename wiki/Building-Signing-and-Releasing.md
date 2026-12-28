# Building, Signing & Releasing

KidsArt ships via two clean distribution channels from the same Swift 6.2 codebase: **GitHub Releases / Homebrew Cask (`.dmg`)** and the **Mac App Store (`Xcode/KidsArt.xcodeproj`)**.

---

## 1. Local & Release DMG Builds

```bash
# Run full test suite (124 tests)
swift test

# Build optimized native KidsArt.app (add --universal for arm64 + x86_64)
./Scripts/build_app.sh release

# Build compressed drag-to-Applications DMG (build/KidsArt-2.0.0.dmg)
./Scripts/package_dmg.sh

# Run full QA smoke checks (plists, UTTypes, LSHandlerRank, PrivacyInfo, Metal shaders, codesign, DMG SHA-256)
./Scripts/qa_smoke.sh
```

### Optional Developer ID Signing & Notarization (for Direct DMG Distribution)
```bash
DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE="AC_NOTARY_PROFILE" \
./Scripts/package_dmg.sh --universal
./Scripts/qa_smoke.sh
```

---

## 2. Mac App Store Archiving (`Xcode/KidsArt.xcodeproj`)

Full step-by-step instructions live in [`docs/APP_STORE_SUBMISSION_GUIDE.md`](https://github.com/spacecomputer/kidsart/blob/main/docs/APP_STORE_SUBMISSION_GUIDE.md):

1. Open `Xcode/KidsArt.xcodeproj` in Xcode 16.3+ / Xcode 27+.
2. Under **KidsArt target → Signing & Capabilities**, select your **Developer Team** with **Automatically manage signing** enabled and `Signing Certificate = Development`.
3. Select **Any Mac (Apple Silicon, Intel)** as the build destination.
4. Choose **Product → Archive** → **Validate App** → **Distribute App → App Store Connect → Upload**.

---

## 3. Website & Privacy Policy Hosting (Firebase Hosting)

The official landing page, Privacy Policy (`/privacy`), and Support page (`/support`) live in `web/` and deploy via:
```bash
npx -y firebase-tools@latest deploy --only hosting --project kidsart-d8e17
```
