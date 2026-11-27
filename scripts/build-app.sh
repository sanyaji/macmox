#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> Building MacMox (release)..."
SWIFTPM_FLAGS_ARR=()
if [[ -n "${SWIFTPM_FLAGS:-}" ]]; then
  read -r -a SWIFTPM_FLAGS_ARR <<< "$SWIFTPM_FLAGS"
fi
swift build -c release "${SWIFTPM_FLAGS_ARR[@]}"

BIN_PATH="$(swift build -c release "${SWIFTPM_FLAGS_ARR[@]}" --show-bin-path)/MacMox"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: Built binary not found at $BIN_PATH"
  exit 1
fi

APP_DIR="$ROOT_DIR/build/MacMox.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR" "$ROOT_DIR/build/AppIcon.iconset"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/MacMox"
chmod +x "$MACOS_DIR/MacMox"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

echo "==> Generating AppIcon.icns..."
swift "$ROOT_DIR/scripts/generate-icon.swift" "$RESOURCES_DIR/AppIcon.icns"

SIGN_ID="${MACMOX_SIGN_IDENTITY:-}"
if [[ -z "$SIGN_ID" ]]; then
  IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null || true)"
  if echo "$IDENTITIES" | grep -q '"MacMox Local Signing"'; then
    SIGN_ID="MacMox Local Signing"
  elif echo "$IDENTITIES" | grep -q '"Apple Development:'; then
    SIGN_ID="$(echo "$IDENTITIES" | grep '"Apple Development:' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')"
  fi
fi

if [[ -n "$SIGN_ID" ]]; then
  echo "==> Codesigning MacMox.app with identity: $SIGN_ID"
  codesign --force --deep --sign "$SIGN_ID" --identifier com.sanyaji.macmox "$APP_DIR"
else
  echo "==> Ad-hoc codesigning MacMox.app..."
  codesign --force --deep --sign - --identifier com.sanyaji.macmox "$APP_DIR"
fi

echo ""
echo "Built: $APP_DIR"
echo "Run with:     open \"$APP_DIR\""
if [[ -z "$SIGN_ID" ]]; then
  echo "Install/reset Accessibility (ad-hoc build):"
  echo "  rm -rf /Applications/MacMox.app && cp -R \"$APP_DIR\" /Applications/ && tccutil reset Accessibility com.sanyaji.macmox && open /Applications/MacMox.app"
else
  echo "Install with: rm -rf /Applications/MacMox.app && cp -R \"$APP_DIR\" /Applications/"
fi
