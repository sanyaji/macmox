#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

RAW_VERSION="${1:-1.0.0}"
VERSION="${RAW_VERSION#v}"

"$ROOT_DIR/scripts/build-app.sh" --universal --version "$VERSION"

RELEASE_DIR="$ROOT_DIR/build/release"
STAGING_DIR="$ROOT_DIR/build/dmg-staging"
DMG_NAME="MacMox-${VERSION}-macOS-Universal.dmg"
ZIP_NAME="MacMox-${VERSION}-macOS-Universal.zip"

rm -rf "$RELEASE_DIR" "$STAGING_DIR"
mkdir -p "$RELEASE_DIR" "$STAGING_DIR"

cp -R "$ROOT_DIR/build/MacMox.app" "$STAGING_DIR/MacMox.app"
ln -s /Applications "$STAGING_DIR/Applications"

cat > "$STAGING_DIR/How to Install.txt" <<'EOF'
MacMox — Installation Guide
===========================

1. Drag MacMox.app into the Applications folder.

2. First Launch (Unsigned / Ad-hoc Open-Source Build):
   Because MacMox is not signed with a paid Apple Developer ID certificate,
   macOS Gatekeeper may show a warning ("unverified" or "damaged") on first open.
   To open it safely:
   - Option A: Open Terminal and run:
       xattr -cr /Applications/MacMox.app
     Then double-click MacMox in Applications.
   - Option B: Go to System Settings -> Privacy & Security and click "Open Anyway".

3. Grant Accessibility Permission:
   When MacMox opens, click "Grant Access" (or go to System Settings ->
   Privacy & Security -> Accessibility) and enable MacMox.
EOF

echo "==> Creating DMG: $DMG_NAME"
sync
DMG_CREATED=false
for attempt in 1 2 3 4 5; do
  if hdiutil create \
    -volname "MacMox ${VERSION}" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$RELEASE_DIR/$DMG_NAME"; then
    DMG_CREATED=true
    break
  fi
  echo "hdiutil create failed (attempt $attempt/5), retrying in 3s..."
  sleep 3
done

if [[ "$DMG_CREATED" != "true" ]]; then
  echo "Error: Failed to create DMG after 5 attempts."
  exit 1
fi

echo "==> Creating ZIP: $ZIP_NAME"
ditto -c -k --sequesterRsrc --keepParent "$ROOT_DIR/build/MacMox.app" "$RELEASE_DIR/$ZIP_NAME"

echo "==> Writing SHA256SUMS.txt"
(
  cd "$RELEASE_DIR"
  shasum -a 256 "$DMG_NAME" "$ZIP_NAME" > SHA256SUMS.txt
)

rm -rf "$STAGING_DIR"

echo ""
echo "Release artifacts ready in: $RELEASE_DIR"
ls -lh "$RELEASE_DIR"
