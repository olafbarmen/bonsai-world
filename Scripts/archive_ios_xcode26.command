#!/bin/bash
cd "/Users/olafbarmen/Developer/Falo Universe/Bonsai Hub" || exit 1
echo "Starter archive med Xcode 26.3 …"
echo ""
./Scripts/archive_ios_xcode26.sh
STATUS=$?
echo ""
if [[ $STATUS -eq 0 ]]; then
  echo "Archive ferdig. Laster opp til App Store Connect …"
  export DEVELOPER_DIR="$HOME/Downloads/Xcode.app/Contents/Developer"
  rm -rf /tmp/BonsaiWorldExport26
  xcodebuild -exportArchive \
    -archivePath ".derivedDataIOS26/BonsaiWorld.xcarchive" \
    -exportPath "/tmp/BonsaiWorldExport26" \
    -exportOptionsPlist "Scripts/ExportOptions-AppStore.plist" \
    -allowProvisioningUpdates
  echo ""
  echo "Ferdig. Sjekk TestFlight om litt."
else
  echo "Archive feilet (kode $STATUS). Lim inn feilen i chatten."
fi
echo ""
read -r -p "Trykk Enter for å lukke …"
