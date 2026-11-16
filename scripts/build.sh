#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="build/MenuBox.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" .build/mc

echo "==> 编译 arm64"
swiftc -O -swift-version 5 -module-cache-path .build/mc -target arm64-apple-macos13.0 Sources/*.swift -o build/menubox-arm64
echo "==> 编译 x86_64"
if swiftc -O -swift-version 5 -module-cache-path .build/mc -target x86_64-apple-macos13.0 Sources/*.swift -o build/menubox-x86_64 2>/dev/null; then
  lipo -create build/menubox-arm64 build/menubox-x86_64 -output build/menubox-universal
  BIN=build/menubox-universal
else
  echo "   x86_64 编译失败，退回 arm64"
  BIN=build/menubox-arm64
fi

cp "$BIN" "$APP/Contents/MacOS/MenuBox"
cp Info.plist "$APP/Contents/Info.plist"
[ -f MenuBox.icns ] && cp MenuBox.icns "$APP/Contents/Resources/MenuBox.icns"
[ -f icon_src/icon_menubar.png ] && cp icon_src/icon_menubar.png "$APP/Contents/Resources/icon_menubar.png"
chmod +x "$APP/Contents/MacOS/MenuBox"
codesign --force --deep --sign - "$APP" 2>/dev/null || true
echo "==> 完成：$APP"
lipo -info "$APP/Contents/MacOS/MenuBox" || true
