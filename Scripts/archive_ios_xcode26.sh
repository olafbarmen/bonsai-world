#!/bin/bash
# Archive Bonsai World for TestFlight.
# Prefer /Applications/Xcode.app when it is 26+ (this Mac has 27.2).
# Fall back to ~/Downloads/Xcode.app for the older side-by-side layout.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

pick_developer_dir() {
  local app_dev="/Applications/Xcode.app/Contents/Developer"
  local downloads_dev="${HOME}/Downloads/Xcode.app/Contents/Developer"
  if [[ -d "$app_dev" ]]; then
    local major
    major="$(DEVELOPER_DIR="$app_dev" xcodebuild -version 2>/dev/null | awk '/Xcode/ {print int($2); exit}')"
    if [[ -n "${major:-}" && "$major" -ge 26 ]]; then
      echo "$app_dev"
      return
    fi
  fi
  if [[ -d "$downloads_dev" ]]; then
    echo "$downloads_dev"
    return
  fi
  echo "Need Xcode 26+ at /Applications/Xcode.app or ~/Downloads/Xcode.app" >&2
  exit 1
}

DEVELOPER_DIR="$(pick_developer_dir)"
export DEVELOPER_DIR
echo "Using DEVELOPER_DIR=$DEVELOPER_DIR"
xcodebuild -version
cd "$ROOT"
rm -rf .derivedDataIOS26/BonsaiWorld.xcarchive
xcodebuild \
  -project "Bonsai Hub.xcodeproj" \
  -scheme "Bonsai World" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath ".derivedDataIOS26/BonsaiWorld.xcarchive" \
  -derivedDataPath ".derivedDataIOS26" \
  -allowProvisioningUpdates \
  archive
echo ""
echo "OK: .derivedDataIOS26/BonsaiWorld.xcarchive"
plutil -p ".derivedDataIOS26/BonsaiWorld.xcarchive/Products/Applications/Bonsai World.app/Info.plist" \
  | grep -E "CFBundle(ShortVersionString|Version|Identifier)"
echo ""
echo "Next: export/upload with:"
echo "  DEVELOPER_DIR=\"$DEVELOPER_DIR\" \\"
echo "  xcodebuild -exportArchive \\"
echo "    -archivePath .derivedDataIOS26/BonsaiWorld.xcarchive \\"
echo "    -exportPath /tmp/BonsaiWorldExport26 \\"
echo "    -exportOptionsPlist Scripts/ExportOptions-AppStore.plist \\"
echo "    -allowProvisioningUpdates"
