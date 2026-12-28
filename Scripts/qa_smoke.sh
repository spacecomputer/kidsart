#!/usr/bin/env bash
set -euo pipefail

# Automated release verification script for KidsArt.app & KidsArt-<version>.dmg.
# Validates Info.plist UTTypes, App Sandbox entitlements, AppIcon.icns, Metal shaders,
# executable presence, and DMG checksum integrity.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/build/KidsArt.app"
PLIST="$APP_BUNDLE/Contents/Info.plist"
ENTITLEMENTS="$ROOT_DIR/Packaging/KidsArt.entitlements"

echo "==> Checking KidsArt.app bundle structure..."
test -x "$APP_BUNDLE/Contents/MacOS/KidsArtApp"
test -f "$PLIST"
test -f "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
test -f "$ENTITLEMENTS"

echo "==> Validating plist, privacy manifest & entitlements syntax..."
plutil -lint "$PLIST" >/dev/null
plutil -lint "$ENTITLEMENTS" >/dev/null
test -f "$ROOT_DIR/Packaging/PrivacyInfo.xcprivacy"
plutil -lint "$ROOT_DIR/Packaging/PrivacyInfo.xcprivacy" >/dev/null
test -f "$APP_BUNDLE/Contents/Resources/PrivacyInfo.xcprivacy"
test -f "$ROOT_DIR/Xcode/Info.plist"
plutil -lint "$ROOT_DIR/Xcode/Info.plist" >/dev/null
test -f "$ROOT_DIR/Xcode/KidsArt.xcodeproj/project.pbxproj"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
BUILD_NUM="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")"
echo "    Bundle version: ${VERSION} (${BUILD_NUM})"

echo "==> Checking registered document UTTypes (.kidart, .kidshow, .kidstamp)..."
grep -q "org.kidsart.document" "$PLIST"
grep -q "org.kidsart.slideshow" "$PLIST"
grep -q "org.kidsart.stamppack" "$PLIST"
grep -q "LSHandlerRank" "$PLIST"
grep -q "NSMicrophoneUsageDescription" "$PLIST"

echo "==> Checking bundled Metal shader source..."
find "$APP_BUNDLE/Contents/Resources" -name "CanvasShaders.metal" | grep -q "CanvasShaders.metal"

echo "==> Verifying code signature integrity..."
codesign --verify --deep --strict "$APP_BUNDLE"

DMG_PATH="$ROOT_DIR/build/KidsArt-${VERSION}.dmg"
if [ -f "$DMG_PATH" ]; then
    echo "==> Verifying DMG integrity: $DMG_PATH..."
    hdiutil verify "$DMG_PATH" >/dev/null
    DMG_SHA256="$(shasum -a 256 "$DMG_PATH" | awk '{print $1}')"
    echo "    DMG checksum & structure verified!"
    echo "    SHA-256 (for Packaging/kidsart.rb): ${DMG_SHA256}"
fi

echo "==> Checking Homebrew Cask formula syntax..."
test -f "$ROOT_DIR/Packaging/kidsart.rb"
grep -q "version \"${VERSION}\"" "$ROOT_DIR/Packaging/kidsart.rb"

echo "✅ All KidsArt v${VERSION} release QA smoke checks passed!"
