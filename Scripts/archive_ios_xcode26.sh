#!/bin/bash
# Archive Bonsai World for TestFlight using side-by-side Xcode 26.3
# (this Mac cannot run App Store Xcode 26.4+; keep 16.4 for Mac work).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
XC26="${HOME}/Downloads/Xcode.app/Contents/Developer"
if [[ ! -d "$XC26" ]]; then
  echo "Missing Xcode 26.3 at ~/Downloads/Xcode.app" >&2
  exit 1
fi
export DEVELOPER_DIR="$XC26"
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
echo "  DEVELOPER_DIR=\"\$HOME/Downloads/Xcode.app/Contents/Developer\" \\"
echo "  xcodebuild -exportArchive \\"
echo "    -archivePath .derivedDataIOS26/BonsaiWorld.xcarchive \\"
echo "    -exportPath /tmp/BonsaiWorldExport26 \\"
echo "    -exportOptionsPlist Scripts/ExportOptions-AppStore.plist \\"
echo "    -allowProvisioningUpdates"
