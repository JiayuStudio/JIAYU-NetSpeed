#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
./build.sh
STAGE=$(mktemp -d "$PWD/dist/pkg-stage.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/root/Applications"
ditto 'dist/JIAYU 网速.app' "$STAGE/root/Applications/JIAYU 网速.app"
pkgbuild --analyze --root "$STAGE/root" "$STAGE/components.plist"
/usr/libexec/PlistBuddy -c 'Add :0:BundleIsRelocatable bool false' "$STAGE/components.plist"
pkgbuild --root "$STAGE/root" --component-plist "$STAGE/components.plist" --identifier studio.jiayu.netspeed.installer --version 1.0.2 --install-location / 'dist/JIAYU-NetSpeed-1.0.2-arm64.pkg'
pkgutil --expand-full 'dist/JIAYU-NetSpeed-1.0.2-arm64.pkg' "$STAGE/expanded"
APP="$STAGE/expanded/Payload/Applications/JIAYU 网速.app"
codesign --verify --strict "$APP"
"$APP/Contents/MacOS/JIAYUNetSpeed" --self-test
test -s "$APP/Contents/Resources/AppIcon.icns"
test -s "$APP/Contents/Resources/NetSpeed-LICENSE.txt"
if find "$STAGE/expanded" -iname '*.ttf' -o -iname '*.otf' -o -iname '*.ttc' | read; then
  print -u2 'Unexpected font in public release'; exit 1
fi
ditto -c -k --sequesterRsrc --keepParent 'dist/JIAYU 网速.app' 'dist/JIAYU-NetSpeed-1.0.2-arm64.zip'
(cd dist && shasum -a 256 JIAYU-NetSpeed-1.0.2-arm64.pkg JIAYU-NetSpeed-1.0.2-arm64.zip > SHA256SUMS.txt)
print 'PASS public package validation'
