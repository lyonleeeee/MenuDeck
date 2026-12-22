#!/bin/bash
# Build the universal MenuDeck.app and package it for the npm installer (npm/assets/).
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/build.sh

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)
NPM_VERSION=$(node -p "require('./npm/package.json').version")
if [ "$VERSION" != "$NPM_VERSION" ]; then
  echo "version mismatch: Info.plist=$VERSION npm/package.json=$NPM_VERSION" >&2
  exit 1
fi

mkdir -p npm/assets
rm -f npm/assets/MenuDeck-*.zip
ditto -c -k --sequesterRsrc --keepParent .build/MenuDeck.app "npm/assets/MenuDeck-${VERSION}.zip"
ls -lh "npm/assets/MenuDeck-${VERSION}.zip"
