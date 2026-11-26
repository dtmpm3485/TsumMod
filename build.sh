#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
SDK=iphonesimulator
ARCH="${ARCH:-$(uname -m)}"
case "$ARCH" in arm64|x86_64) ;; *) echo 'ARCH must be arm64 or x86_64' >&2; exit 1;; esac
SDKROOT=$(xcrun --sdk "$SDK" --show-sdk-path)
APP="$PWD/build/TsumMenuPreview.app"
mkdir -p "$APP"
xcrun --sdk "$SDK" clang++ -std=c++17 -fobjc-arc -arch "$ARCH" -isysroot "$SDKROOT" -mios-simulator-version-min=15.0 -framework UIKit -framework Foundation -framework QuartzCore src/MenuController.mm -o "$APP/TsumMenuPreview"
cp Info.plist "$APP/Info.plist"
codesign --force --sign - "$APP"
printf '%s\n' "$APP"
