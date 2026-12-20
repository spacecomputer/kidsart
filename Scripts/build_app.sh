#!/usr/bin/env bash
set -euo pipefail

# Builds a native macOS KidsArt.app bundle with Info.plist, AppIcon.icns,
# SwiftPM resource bundles (Metal shaders), optional Universal Binary (--universal),
# and optional Developer ID hardened-runtime signing with App Sandbox entitlements.
#
# Usage:
#   ./Scripts/build_app.sh [debug|release] [--universal]
# Optional environment variables for signed public releases:
#   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)"

CONFIG="debug"
UNIVERSAL=0
for arg in "$@"; do
    case "$arg" in
        debug|release) CONFIG="$arg" ;;
        --universal) UNIVERSAL=1 ;;
        *) echo "Unknown argument: $arg" >&2; exit 1 ;;
    esac
done

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

if [ "$UNIVERSAL" -eq 1 ]; then
    echo "Building Universal Binary KidsArtApp ($CONFIG, arm64 + x86_64)..."
    swift build -c "$CONFIG" --arch arm64 --arch x86_64 --product KidsArtApp
    BIN_DIR="$(swift build -c "$CONFIG" --arch arm64 --arch x86_64 --show-bin-path)"
else
    echo "Building KidsArtApp ($CONFIG)..."
    swift build -c "$CONFIG" --product KidsArtApp
    BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
fi

APP_BUNDLE="$ROOT_DIR/build/KidsArt.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_DIR/KidsArtApp" "$MACOS_DIR/KidsArtApp"
cp "$ROOT_DIR/Packaging/Info.plist" "$CONTENTS/Info.plist"

if [ ! -f "$ROOT_DIR/Packaging/AppIcon.icns" ]; then
    swift "$ROOT_DIR/Scripts/generate_icon.swift" "$ROOT_DIR/Packaging/AppIcon.icns"
fi
if [ -f "$ROOT_DIR/Packaging/AppIcon.icns" ]; then
    cp "$ROOT_DIR/Packaging/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi
if [ -f "$ROOT_DIR/Packaging/PrivacyInfo.xcprivacy" ]; then
    cp "$ROOT_DIR/Packaging/PrivacyInfo.xcprivacy" "$RESOURCES_DIR/PrivacyInfo.xcprivacy"
fi

# Copy SwiftPM .bundle resources (e.g. KidsArt_CanvasEngine.bundle containing CanvasShaders.metal)
# into Contents/Resources/ (Bundle.main.resourceURL — macOS codesign forbids unsealed items at bundle root).
shopt -s nullglob
for bundle in "$BIN_DIR"/*.bundle; do
    cp -R "$bundle" "$RESOURCES_DIR/"
done
shopt -u nullglob

# Codesign with Developer ID + Hardened Runtime + App Sandbox entitlements if provided; otherwise ad-hoc sign.
if [ -n "${DEVELOPER_ID:-}" ]; then
    echo "Signing KidsArt.app with Developer ID & Sandbox entitlements..."
    codesign --force --deep --options runtime \
        --entitlements "$ROOT_DIR/Packaging/KidsArt.entitlements" \
        --sign "$DEVELOPER_ID" \
        "$APP_BUNDLE"
else
    codesign --force --deep --sign - "$APP_BUNDLE"
fi

echo "Built native app bundle: $APP_BUNDLE"
echo "Launch with: open \"$APP_BUNDLE\""
