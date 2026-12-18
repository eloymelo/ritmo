#!/usr/bin/env bash
# Builds Ritmo for Apple silicon and Intel and packs it into dist/Ritmo-<version>.dmg.
# Usage: ./make-dmg.sh [version]   (default: MARKETING_VERSION from project.yml)
set -euo pipefail

cd "$(dirname "$0")"
VERSION="${1:-$(sed -n 's/^ *MARKETING_VERSION: *"\(.*\)"/\1/p' project.yml | head -1)}"

command -v xcodegen >/dev/null || { echo "xcodegen is missing: brew install xcodegen"; exit 1; }

echo "==> Generating the Xcode project"
xcodegen --quiet

echo "==> Building Ritmo $VERSION (Release, arm64 + x86_64)"
xcodebuild -scheme Ritmo -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build -quiet ONLY_ACTIVE_ARCH=NO MARKETING_VERSION="$VERSION"

echo "==> Packing the DMG"
STAGE="$(mktemp -d)"
cp -R build/Build/Products/Release/Ritmo.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"   # drag-to-install shortcut
mkdir -p dist
DMG="dist/Ritmo-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -quiet -volname "Ritmo $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
rm -rf "$STAGE" build

echo "==> $DMG"
