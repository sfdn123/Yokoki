#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA_PATH="$ROOT_DIR/.build/xcode-release"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/Release/Yokoki.app"
INSTALL_DIR="${HOME}/Applications"
INSTALL_PATH="$INSTALL_DIR/Yokoki.app"

mkdir -p "$INSTALL_DIR"

xcodebuild \
  -project "$ROOT_DIR/Yokoki.xcodeproj" \
  -scheme "Yokoki" \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  build

rm -rf "$INSTALL_PATH"
cp -R "$APP_PATH" "$INSTALL_PATH"

echo "Installed: $INSTALL_PATH"
