#!/bin/bash
# Builds Story Crop.app and installs it with its Finder Quick Action.
set -euo pipefail
cd "$(dirname "$0")"
app="$HOME/Applications/Story Crop.app"
service="$HOME/Library/Services/Crop for Story.workflow"

rm -rf "$app" "$service"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp icon/compiled/* "$app/Contents/Resources/"
swiftc -O -target "$(uname -m)-apple-macos14.0" StoryCrop.swift main.swift -o "$app/Contents/MacOS/story-crop"

# A stable signature keeps folder permissions across rebuilds; "-" is ad hoc.
identity=$(security find-identity -v -p codesigning | awk '/[0-9]+\)/ {print $2; exit}')
codesign --force --sign "${identity:--}" "$app"

cp -R "Crop for Story.workflow" "$service"
/System/Library/CoreServices/pbs -update
echo "Installed: $app"
echo "Installed: $service"
