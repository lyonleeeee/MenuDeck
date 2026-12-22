#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="build/MenuDeck.app"
rm -rf "$APP"
rm -rf .build/mc   # 目录搬迁后旧缓存会失效
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" .build/mc

echo "==> 编译 arm64"
swiftc -O -swift-version 5 -module-cache-path .build/mc -target arm64-apple-macos13.0 Sources/*.swift -o build/menudeck-arm64
echo "==> 编译 x86_64"
if swiftc -O -swift-version 5 -module-cache-path .build/mc -target x86_64-apple-macos13.0 Sources/*.swift -o build/menudeck-x86_64 2>/dev/null; then
  lipo -create build/menudeck-arm64 build/menudeck-x86_64 -output build/menudeck-universal
  BIN=build/menudeck-universal
else
  echo "   x86_64 编译失败，退回 arm64"
  BIN=build/menudeck-arm64
fi

cp "$BIN" "$APP/Contents/MacOS/MenuDeck"
cp Info.plist "$APP/Contents/Info.plist"
[ -f MenuDeck.icns ] && cp MenuDeck.icns "$APP/Contents/Resources/MenuDeck.icns"
[ -f icon_src/icon_menubar.png ] && cp icon_src/icon_menubar.png "$APP/Contents/Resources/icon_menubar.png"
chmod +x "$APP/Contents/MacOS/MenuDeck"
codesign --force --deep --sign - "$APP" 2>/dev/null || true
# 构建产物不进入 Spotlight，避免与 /Applications/MenuDeck.app 重复出现
touch build/.metadata_never_index
echo "==> 完成：$APP"
lipo -info "$APP/Contents/MacOS/MenuDeck" || true
