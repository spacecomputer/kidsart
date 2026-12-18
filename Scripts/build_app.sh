#!/usr/bin/env bash
set -euo pipefail

# Builds a native macOS KidsArt.app bundle with Info.plist (mic permission, .kidart & .kidshow UTTypes),
# AppIcon.icns, and all SwiftPM resource bundles (Metal shaders, etc.).

CONFIG="${1:-debug}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

echo "Building KidsArtApp ($CONFIG)..."
swift build -c "$CONFIG" --product KidsArtApp

BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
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

# Copy SwiftPM .bundle resources (e.g. KidsArt_CanvasEngine.bundle containing CanvasShaders.metal)
shopt -s nullglob
for bundle in "$BIN_DIR"/*.bundle; do
    cp -R "$bundle" "$RESOURCES_DIR/"
    cp -R "$bundle" "$APP_BUNDLE/"
done
shopt -u nullglob

# Ad-hoc codesign for clean local launch & TCC microphone prompt compatibility
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "Built native app bundle: $APP_BUNDLE"
echo "Launch with: open \"$APP_BUNDLE\""
