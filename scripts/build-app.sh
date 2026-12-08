#!/bin/bash
# Builds build/FrontPages.app from the Swift package. Needs only the Xcode Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product FrontPages
BIN="$(swift build -c release --show-bin-path)/FrontPages"

APP="build/FrontPages.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/FrontPages"

# App icon (paperboy).
mkdir -p "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.frontpages.app</string>
  <key>CFBundleName</key><string>FrontPages</string>
  <key>CFBundleDisplayName</key><string>FrontPages</string>
  <key>CFBundleExecutable</key><string>FrontPages</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

# Ad-hoc signature: enough to run locally and to register the login item.
# Use a Developer ID identity instead (codesign -s "Developer ID Application: ...") to distribute.
codesign --force --sign - "$APP"
echo "Built $APP"
