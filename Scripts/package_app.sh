#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT_DIR/dist/MagicBar.app"
DERIVED_DATA_DIR="$ROOT_DIR/.xcodebuild"
BUILT_APP="$DERIVED_DATA_DIR/Build/Products/Release/MagicBar.app"

cd "$ROOT_DIR"
xcodebuild \
  -project "$ROOT_DIR/MagicBar.xcodeproj" \
  -scheme MagicBar \
  -configuration Release \
  -destination "platform=macOS,arch=arm64" \
  -derivedDataPath "$DERIVED_DATA_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  build

rm -rf "$APP_DIR"
mkdir -p "$ROOT_DIR/dist"
cp -R "$BUILT_APP" "$APP_DIR"

echo "Created $APP_DIR"
