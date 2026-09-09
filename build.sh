#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
APP="$PWD/dist/JIAYU 网速.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc Sources/main.swift -O -target arm64-apple-macosx13.0 -framework Cocoa -framework ServiceManagement -o "$APP/Contents/MacOS/JIAYUNetSpeed"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp third-party/NetSpeed-LICENSE.txt "$APP/Contents/Resources/NetSpeed-LICENSE.txt"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>JIAYUNetSpeed</string>
<key>CFBundleIdentifier</key><string>studio.jiayu.netspeed</string>
<key>CFBundleName</key><string>JIAYU 网速</string>
<key>CFBundleDisplayName</key><string>JIAYU 网速</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleShortVersionString</key><string>1.0.2</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
"$APP/Contents/MacOS/JIAYUNetSpeed" --self-test
