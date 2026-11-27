#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
output="${OUTPUT_DIR:-$root/build}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
if [[ -z "${IOS_SDK_PATH:-}" ]]; then IOS_SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"; fi
if [[ -z "${IOS_CLANGXX:-}" ]]; then IOS_CLANGXX="$(xcrun --sdk iphoneos --find clang++)"; fi
[[ -d "$IOS_SDK_PATH/System/Library/Frameworks/UIKit.framework" ]] || { echo 'iPhoneOS SDK with UIKit is required' >&2; exit 1; }
set --
if [[ -n "${IOS_LD64_PATH:-}" ]]; then set -- --ld-path="$IOS_LD64_PATH" -mlinker-version=900; fi
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/TsumMod.framework"
"$IOS_CLANGXX" --target=arm64-apple-ios15.0 -isysroot "$IOS_SDK_PATH" -std=c++17 -O2 -fobjc-arc -fmodules -fvisibility=hidden -Wall -Wextra \
    "$@" -dynamiclib "$root/src/TsumMod.mm" \
    -framework Foundation -framework UIKit -framework QuartzCore -framework CoreGraphics \
    -Wl,-dead_strip,-install_name,@rpath/TsumMod.framework/TsumMod \
    -o "$stage/TsumMod.framework/TsumMod"
cp "$root/Info.plist" "$stage/TsumMod.framework/Info.plist"
cp -R "$root/Resources/." "$stage/TsumMod.framework/"
mkdir -p "$output/TsumMod.framework"
cp -R "$stage/TsumMod.framework/." "$output/TsumMod.framework/"
printf '%s\n' "$output/TsumMod.framework"
