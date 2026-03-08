#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="ActivityBar"
SCHEME="ActivityBar"
BUILD_DIR="build"
DMG_BUILDER="$HOME/Projects/dmg-builder/build-dmg.sh"

echo "==> Regenerating Xcode project..."
xcodegen generate

echo "==> Building Release..."
xcodebuild -project "$APP_NAME.xcodeproj" \
    -scheme "$SCHEME" \
    -configuration Release \
    -derivedDataPath "$BUILD_DIR/derived" \
    build | tail -5

APP_PATH="$BUILD_DIR/derived/Build/Products/Release/$APP_NAME.app"
if [ ! -d "$APP_PATH" ]; then
    echo "ERROR: Build failed — $APP_PATH not found"
    exit 1
fi

"$DMG_BUILDER" "$APP_NAME" "$APP_PATH" "$BUILD_DIR/$APP_NAME.dmg"
