#!/bin/bash
# Recompiles the app icon after editing AppIcon.icon. Needs full Xcode; the result is committed so nothing else does.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p compiled
plist=$(mktemp)
trap 'rm -f "$plist"' EXIT
# actool needs absolute paths
xcrun actool "$PWD/AppIcon.icon" --compile "$PWD/compiled" --app-icon AppIcon --platform macosx \
  --minimum-deployment-target 14.0 --output-partial-info-plist "$plist"
