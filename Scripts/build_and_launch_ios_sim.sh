#!/usr/bin/env bash
# Build Bonsai World for the booted iOS Simulator, sync Mac iCloud library, install, launch.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"

BUNDLE_ID="${BUNDLE_ID:-no.olafbarmen.Bonsai-Hub}"
DERIVED="${DERIVED_DATA_PATH:-${ROOT}/.derivedDataIOSSim}"
DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 16}"

UDID="$(xcrun simctl list devices booted | sed -n 's/.*(\([A-F0-9-]\{36\}\)).*/\1/p' | head -1)"
if [[ -n "${UDID}" ]]; then
  DESTINATION="platform=iOS Simulator,id=${UDID}"
fi

echo "==> Sync Mac iCloud library into Simulator"
"${ROOT}/Scripts/sync_sim_icloud_library.sh"

echo "==> Build (${DESTINATION})"
xcodebuild \
  -scheme "Bonsai World" \
  -configuration Debug \
  -derivedDataPath "${DERIVED}" \
  -destination "${DESTINATION}" \
  build

APP="${DERIVED}/Build/Products/Debug-iphonesimulator/Bonsai World.app"
echo "==> Install + launch"
xcrun simctl terminate booted "${BUNDLE_ID}" 2>/dev/null || true
xcrun simctl install booted "${APP}"
xcrun simctl launch booted "${BUNDLE_ID}"
echo "Launched ${BUNDLE_ID}"
