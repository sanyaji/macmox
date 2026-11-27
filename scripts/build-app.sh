#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

UNIVERSAL=false
VERSION=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --universal)
      UNIVERSAL=true
      shift
      ;;
    --version)
      VERSION="${2:-}"
      VERSION="${VERSION#v}"
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

SWIFTPM_FLAGS_ARR=()
if [[ -n "${SWIFTPM_FLAGS:-}" ]]; then
  read -r -a SWIFTPM_FLAGS_ARR <<< "$SWIFTPM_FLAGS"
fi

APP_DIR="$ROOT_DIR/build/MacMox.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR" "$ROOT_DIR/build/AppIcon.iconset"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

if [[ "$UNIVERSAL" == "true" ]]; then
  echo "==> Building MacMox Universal (arm64 + x86_64)..."
  if swift build --help | grep -q -- '--arch'; then
    ARM_FLAGS=(--arch arm64)
    X86_FLAGS=(--arch x86_64)
  else
    ARM_FLAGS=(--triple arm64-apple-macosx)
    X86_FLAGS=(--triple x86_64-apple-macosx)
  fi

  swift build -c release "${ARM_FLAGS[@]}" "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}"
  ARM_BIN="$(swift build -c release "${ARM_FLAGS[@]}" "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}" --show-bin-path)/MacMox"
  if [[ ! -f "$ARM_BIN" ]]; then
    echo "Error: arm64 binary was not built."
    exit 1
  fi
  ARM_TMP="$ROOT_DIR/build/MacMox-arm64"
  cp "$ARM_BIN" "$ARM_TMP"

  swift build -c release "${X86_FLAGS[@]}" "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}"
  X86_BIN="$(swift build -c release "${X86_FLAGS[@]}" "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}" --show-bin-path)/MacMox"
  if [[ ! -f "$X86_BIN" ]]; then
    echo "Error: x86_64 binary was not built."
    exit 1
  fi
  X86_TMP="$ROOT_DIR/build/MacMox-x86_64"
  cp "$X86_BIN" "$X86_TMP"

  lipo -create "$ARM_TMP" "$X86_TMP" -output "$MACOS_DIR/MacMox"
  rm -f "$ARM_TMP" "$X86_TMP"
  lipo -info "$MACOS_DIR/MacMox"
else
  echo "==> Building MacMox (release)..."
  swift build -c release "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}"
  BIN_PATH="$(swift build -c release "${SWIFTPM_FLAGS_ARR[@]+"${SWIFTPM_FLAGS_ARR[@]}"}" --show-bin-path)/MacMox"
  if [[ ! -f "$BIN_PATH" ]]; then
    echo "Error: Built binary not found at $BIN_PATH"
    exit 1
  fi
  cp "$BIN_PATH" "$MACOS_DIR/MacMox"
fi

chmod +x "$MACOS_DIR/MacMox"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if [[ -n "$VERSION" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$CONTENTS_DIR/Info.plist"
fi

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
