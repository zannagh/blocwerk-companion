#!/usr/bin/env bash
# Release archive for devices, unsigned: signing happens during the export
# (scripts/upload-testflight.sh). Output: build/BlocwerkCompanion.xcarchive
# An optional BUILD_NUMBER overrides CURRENT_PROJECT_VERSION from Signing.xcconfig.
set -euo pipefail
cd "$(dirname "$0")/.."

archive=build/BlocwerkCompanion.xcarchive
if [[ -e "$archive" ]]; then
  # Keep the previous archive (and its dSYMs) under a time-stamped name.
  mv "$archive" "build/BlocwerkCompanion-$(date +%Y%m%d-%H%M%S).xcarchive"
fi

settings=(CODE_SIGNING_ALLOWED=NO)
if [[ -n "${BUILD_NUMBER:-}" ]]; then
  settings+=("CURRENT_PROJECT_VERSION=$BUILD_NUMBER")
fi

xcodebuild archive -quiet \
  -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
  -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
  -archivePath "$archive" \
  "${settings[@]}"

echo "Archived to $archive"
