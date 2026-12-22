#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# 本地输出放在隐藏目录 .build/：Spotlight 不索引隐藏目录，避免搜索出现第二个 MenuDeck.app；
# CI（GitHub Actions）里仍输出到 build/，与工作流脚本保持一致
if [ -n "${CI:-}" ]; then OUT="build"; else OUT=".build"; fi
APP="$OUT/MenuDeck.app"
rm -rf "$APP"
rm -rf "$OUT/mc"   # 目录搬迁后旧缓存会失效
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT/mc"

echo "==> 编译 arm64"
swiftc -O -swift-version 5 -module-cache-path "$OUT/mc" -target arm64-apple-macos13.0 Sources/*.swift -o "$OUT/menudeck-arm64"
echo "==> 编译 x86_64"
if swiftc -O -swift-version 5 -module-cache-path "$OUT/mc" -target x86_64-apple-macos13.0 Sources/*.swift -o "$OUT/menudeck-x86_64" 2>/dev/null; then
  lipo -create "$OUT/menudeck-arm64" "$OUT/menudeck-x86_64" -output "$OUT/menudeck-universal"
  BIN="$OUT/menudeck-universal"
else
  echo "   x86_64 编译失败，退回 arm64"
  BIN="$OUT/menudeck-arm64"
fi

cp "$BIN" "$APP/Contents/MacOS/MenuDeck"
cp Info.plist "$APP/Contents/Info.plist"
[ -f MenuDeck.icns ] && cp MenuDeck.icns "$APP/Contents/Resources/MenuDeck.icns"
[ -f icon_src/icon_menubar.png ] && cp icon_src/icon_menubar.png "$APP/Contents/Resources/icon_menubar.png"
chmod +x "$APP/Contents/MacOS/MenuDeck"
codesign --force --deep --sign - "$APP" 2>/dev/null || true
echo "==> 完成：$APP"
lipo -info "$APP/Contents/MacOS/MenuDeck" || true
