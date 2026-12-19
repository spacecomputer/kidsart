#!/usr/bin/env bash
set -euo pipefail

# Builds an optimized Release KidsArt.app bundle and packages it into a compressed
# drag-to-Applications macOS DMG installer (`build/KidsArt-<version>.dmg`).
#
# Usage:
#   ./Scripts/package_dmg.sh [--universal]
# Optional environment variables for notarized public releases:
#   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)"
#   NOTARY_PROFILE="kidsart-notary"  (keychain profile created via `xcrun notarytool store-credentials`)

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT_DIR/Packaging/Info.plist")"
DMG_PATH="$ROOT_DIR/build/KidsArt-${VERSION}.dmg"
STAGING_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGING_DIR"' EXIT

"$ROOT_DIR/Scripts/build_app.sh" release "$@"

cp -R "$ROOT_DIR/build/KidsArt.app" "$STAGING_DIR/KidsArt.app"
ln -s /Applications "$STAGING_DIR/Applications"

rm -f "$DMG_PATH"
echo "Creating compressed DMG at $DMG_PATH..."
if diskutil help image create from >/dev/null 2>&1; then
    diskutil image create from \
        --format UDZO \
        --volumeName "KidsArt ${VERSION}" \
        "$STAGING_DIR" \
        "$DMG_PATH" >/dev/null
else
    hdiutil create \
        -volname "KidsArt ${VERSION}" \
        -srcfolder "$STAGING_DIR" \
        -ov \
        -format UDZO \
        "$DMG_PATH" >/dev/null
fi

if [ -n "${DEVELOPER_ID:-}" ]; then
    codesign --force --sign "$DEVELOPER_ID" "$DMG_PATH"
fi

if [ -n "${NOTARY_PROFILE:-}" ]; then
    echo "Submitting $DMG_PATH to Apple notarization service..."
    xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG_PATH"
fi

ls -lh "$DMG_PATH"
echo "Installer ready: $DMG_PATH"
