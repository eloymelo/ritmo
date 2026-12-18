#!/usr/bin/env bash
# Builds Ritmo from source and installs it in /Applications.
# Usage: ./install.sh   (from the macos folder, or from anywhere with its path)
set -euo pipefail

cd "$(dirname "$0")"

# 1. Check the tools.
command -v xcodegen >/dev/null || { echo "xcodegen is missing: brew install xcodegen"; exit 1; }
if ! xcodebuild -version >/dev/null 2>&1; then
  echo "xcodebuild needs Xcode selected: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  exit 1
fi

# 2. Make the Xcode project from project.yml.
echo "==> Generating the Xcode project"
xcodegen --quiet

# 3. Build a release copy into ./build (ignored by git).
echo "==> Building (Release)"
xcodebuild -scheme Ritmo -configuration Release -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath build -quiet

# 4. Quit the running Ritmo, if any. It saves after every change, so nothing is lost.
if pgrep -x Ritmo >/dev/null; then
  echo "==> Quitting Ritmo"
  osascript -e 'quit app "Ritmo"' || true
  for _ in $(seq 1 20); do pgrep -x Ritmo >/dev/null || break; sleep 0.25; done
fi

# 5. Replace the app in /Applications and remove the build copy.
echo "==> Installing to /Applications"
rm -rf /Applications/Ritmo.app
cp -R build/Build/Products/Release/Ritmo.app /Applications/
rm -rf build

# 6. Open it again.
open /Applications/Ritmo.app
echo "==> Done: Ritmo $(defaults read /Applications/Ritmo.app/Contents/Info.plist CFBundleShortVersionString) installed"
