#!/bin/bash
set -euo pipefail

# Build and package Privra as a distributable DMG.
# Usage: ./scripts/build_dmg.sh [Release|Debug]
#
# Requires: Xcode with xcodebuild. create-dmg (brew install create-dmg) is used
# when available; falls back to hdiutil for CI environments without it.

CONFIGURATION="${1:-Release}"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$PROJECT_ROOT/build"
ARCHIVE_PATH="$BUILD_DIR/Privra.xcarchive"
EXPORT_PATH="$BUILD_DIR/Privra-Export"
DMG_PATH="$BUILD_DIR/Privra-Installer.dmg"
SCHEME="Privra"

echo "==> Building Privra ($CONFIGURATION)"
mkdir -p "$BUILD_DIR"

# Archive
xcodebuild archive \
  -project "$PROJECT_ROOT/Privra.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -archivePath "$ARCHIVE_PATH" \
  -destination "generic/platform=macOS" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

# Export (fall back to direct copy if ExportOptions.plist is missing)
echo "==> Exporting app bundle"
if [ -f "$PROJECT_ROOT/scripts/ExportOptions.plist" ]; then
  xcodebuild -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportOptionsPlist "$PROJECT_ROOT/scripts/ExportOptions.plist" \
    -exportPath "$EXPORT_PATH"
else
  APP_IN_ARCHIVE=$(find "$ARCHIVE_PATH" -name "*.app" | head -1)
  mkdir -p "$EXPORT_PATH"
  cp -R "$APP_IN_ARCHIVE" "$EXPORT_PATH/"
fi

APP_PATH=$(find "$EXPORT_PATH" -name "*.app" | head -1)
echo "==> App bundle: $APP_PATH"

# Create DMG
echo "==> Creating DMG"
if command -v create-dmg &>/dev/null; then
  create-dmg \
    --volname "Privra" \
    --window-size 600 400 \
    --icon-size 100 \
    --icon "Privra.app" 150 190 \
    --hide-extension "Privra.app" \
    --app-drop-link 450 190 \
    "$DMG_PATH" \
    "$EXPORT_PATH/"
else
  hdiutil create \
    -volname "Privra" \
    -srcfolder "$EXPORT_PATH" \
    -ov \
    -format UDZO \
    "$DMG_PATH"
fi

echo "==> Done: $DMG_PATH"
