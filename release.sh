#!/bin/bash
# Builds dist/story-crop.zip: a universal app plus the Quick Action.
# Signed ad hoc on purpose, so no personal certificate ends up in the download.
set -euo pipefail
cd "$(dirname "$0")"
rm -rf dist
app="dist/story-crop/Story Crop.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp icon/compiled/* "$app/Contents/Resources/"
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos14.0" -file-prefix-map "$PWD=." StoryCrop.swift main.swift -o "dist/$arch"
done
lipo -create dist/arm64 dist/x86_64 -output "$app/Contents/MacOS/story-crop"
strip -x "$app/Contents/MacOS/story-crop"
codesign --force --sign - "$app"
cp -R "Crop for Story.workflow" dist/story-crop/
ditto -c -k --norsrc dist/story-crop dist/story-crop.zip
shasum -a 256 dist/story-crop.zip
