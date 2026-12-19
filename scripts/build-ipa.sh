#!/usr/bin/env bash
# Build Glide.ipa chưa ký (sideload bằng AltStore / SideStore / Sideloadly / TrollStore tự ký lại).
# Dùng: scripts/build-ipa.sh <version> <build-number>   (chạy trên macOS có Xcode)
set -euo pipefail

VERSION="${1:-0.0.0}"
BUILD="${2:-1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
xcodegen generate --spec project.yml --quiet

rm -rf build dist
mkdir -p dist/Payload

xcodebuild \
  -project Glide.xcodeproj \
  -scheme Glide \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  -quiet \
  build

APP="build/Build/Products/Release-iphoneos/Glide.app"
test -d "$APP"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Info.plist"

cp -R "$APP" dist/Payload/
(cd dist && zip -qry Glide.ipa Payload && rm -rf Payload)
ls -la dist
