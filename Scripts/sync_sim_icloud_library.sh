#!/usr/bin/env bash
# Sync the Mac live library into the booted Simulator’s Mobile Documents.
# Prefer Application Support (P2 live disk). Fall back to a leftover Drive package.
# Run after a new Simulator / iOS runtime, or before launching Bonsai World on sim.
#
# Lists: Database + Catalog.json + Thumbnails only.
# Never copy Originals (~1 GB) or Previews — they stall sync and scroll.
set -euo pipefail

CONTAINER="iCloud~no~olafbarmen~BonsaiWorld"
LIBRARY_NAME="Bonsai World Library"
APP_SUPPORT_LIB="${HOME}/Library/Application Support/${LIBRARY_NAME}"
DRIVE_LIB="${HOME}/Library/Mobile Documents/${CONTAINER}/Documents/${LIBRARY_NAME}"
BUNDLE_ID="${BUNDLE_ID:-no.olafbarmen.Bonsai-Hub}"

HOST_LIB=""
if [[ -f "${APP_SUPPORT_LIB}/Database/Trees.json" ]]; then
  HOST_LIB="${APP_SUPPORT_LIB}"
elif [[ -f "${DRIVE_LIB}/Database/Trees.json" ]]; then
  HOST_LIB="${DRIVE_LIB}"
fi

if [[ -z "${HOST_LIB}" ]]; then
  echo "error: Mac library not found. Tried:" >&2
  echo "  ${APP_SUPPORT_LIB}" >&2
  echo "  ${DRIVE_LIB}" >&2
  exit 1
fi
echo "Host library: ${HOST_LIB}"

UDID="$(xcrun simctl list devices booted | sed -n 's/.*(\([A-F0-9-]\{36\}\)).*/\1/p' | head -1)"
if [[ -z "${UDID}" ]]; then
  echo "error: no booted Simulator" >&2
  exit 1
fi

DEST="${HOME}/Library/Developer/CoreSimulator/Devices/${UDID}/data/Library/Mobile Documents/${CONTAINER}/Documents/${LIBRARY_NAME}"
mkdir -p "${DEST}/Database" "${DEST}/Images/Thumbnails"

echo "Syncing Mac iCloud library → Simulator ${UDID}"
echo "  from: ${HOST_LIB}"
echo "  to:   ${DEST}"

# Named Database files only — find(1) over iCloud Mobile Documents can hang on dataless items.
copied=0
failed=0
for name in \
  Trees.json \
  CatalogSyncStamp.json \
  Collections.json \
  Gardens.json \
  Locations.json \
  Schedules.json \
  Tasks.json \
  SeedBatches.json \
  SoilMixes.json \
  SoilStock.json \
  InventoryStock.json \
  Pots.json \
  PotBrandsAndMakers.json \
  NurseryPropagationProjects.json \
  TreeMeasurementHistory.json \
  TreePhotoIndex.json \
  TreePhotoSSOT.json \
  ReferenceCatalog.json \
  KnowledgeResources.json \
  BonsaiNameSequences.json \
  TreesCatalog.zip \
  WriterLease.json \
  Library.json
do
  src="${HOST_LIB}/Database/${name}"
  # Library.json lives at package root on some layouts.
  if [[ "${name}" == "Library.json" ]]; then
    src="${HOST_LIB}/Library.json"
  fi
  if [[ ! -f "${src}" ]]; then
    continue
  fi
  if [[ "${name}" == "Library.json" ]]; then
    dst="${DEST}/Library.json"
  else
    dst="${DEST}/Database/${name}"
  fi
  if cp -f "${src}" "${dst}" 2>/dev/null; then
    copied=$((copied + 1))
  else
    failed=$((failed + 1))
    echo "  skip (not local yet): ${name}"
  fi
done

# Drop heavy image folders so list backfill cannot decode megabyte originals.
rm -rf "${DEST}/Images/Originals" "${DEST}/Images/Previews"

if [[ -f "${HOST_LIB}/Images/Catalog.json" ]]; then
  if cp -f "${HOST_LIB}/Images/Catalog.json" "${DEST}/Images/Catalog.json" 2>/dev/null; then
    echo "Catalog.json copied"
  else
    echo "  skip (not local yet): Images/Catalog.json"
  fi
fi

thumb_copied=0
thumb_failed=0
HOST_THUMBS="${HOST_LIB}/Images/Thumbnails"
if [[ -d "${HOST_THUMBS}" ]]; then
  # Shell glob — avoids find hanging on iCloud.
  shopt -s nullglob
  for src in "${HOST_THUMBS}"/*; do
    [[ -f "${src}" ]] || continue
    base="$(basename "${src}")"
    case "${base}" in
      *\ 2|*2.jpg|*2.jpeg|.DS_Store) continue ;;
    esac
    if cp -f "${src}" "${DEST}/Images/Thumbnails/${base}" 2>/dev/null; then
      thumb_copied=$((thumb_copied + 1))
    else
      thumb_failed=$((thumb_failed + 1))
    fi
  done
  shopt -u nullglob
fi

TREE_COUNT="$(python3 -c "import json; d=json.load(open('${DEST}/Database/Trees.json')); print(len(d['trees']) if isinstance(d,dict) and 'trees' in d else len(d))")"
echo "Database files copied: ${copied} (skipped ${failed})"
echo "Thumbnails copied: ${thumb_copied} (skipped ${thumb_failed})"
echo "Trees on Simulator Mobile Documents: ${TREE_COUNT}"

xcrun simctl spawn booted defaults write "${BUNDLE_ID}" bonsai.mobile.libraryLocationPreference iCloud 2>/dev/null || true

echo "Done. Relaunch Bonsai World on the Simulator if it is already running."
