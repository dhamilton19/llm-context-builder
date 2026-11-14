#!/bin/bash
# Builds a release binary and packages it into a real, double-clickable
# LLMContextBuilder.app bundle (Info.plist, icon, ad-hoc codesign).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$(dirname "$SCRIPT_DIR")"
APP_NAME="LLMContextBuilder"
LOGO_PNG="$PACKAGE_DIR/../../public/logo.png"

cd "$PACKAGE_DIR"
echo "==> swift build -c release"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
APP_BUNDLE="$PACKAGE_DIR/dist/$APP_NAME.app"

rm -rf "$PACKAGE_DIR/dist"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$SCRIPT_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

if [ -f "$LOGO_PNG" ]; then
  echo "==> Building AppIcon.icns from logo.png"
  ICONSET="$PACKAGE_DIR/dist/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$LOGO_PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" "$LOGO_PNG" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
  rm -rf "$ICONSET"
fi

echo "==> Ad-hoc codesigning"
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Done: $APP_BUNDLE"
