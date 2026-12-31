#!/usr/bin/env bash
# Release archive for devices without a signing identity: distribution signing happens during the
# export (scripts/upload-testflight.sh). Output: build/BlocwerkCompanion.xcarchive
# VERSION defaults to scripts/version.sh. BUILD_NUMBER defaults to 1 for a new version.
set -euo pipefail
cd "$(dirname "$0")/.."

version=${VERSION-$(scripts/version.sh)}
build_number=${BUILD_NUMBER-1}
if [[ ! $version =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "error: VERSION must be MAJOR.MINOR.PATCH" >&2
  exit 64
fi
if [[ ! $build_number =~ ^[1-9][0-9]*$ ]]; then
  echo "error: BUILD_NUMBER must be a positive integer" >&2
  exit 64
fi
echo "Version $version ($build_number)"

archive=build/BlocwerkCompanion.xcarchive
if [[ -e "$archive" ]]; then
  # Keep the previous archive (and its dSYMs) under a time-stamped name.
  mv "$archive" "build/BlocwerkCompanion-$(date +%Y%m%d-%H%M%S).xcarchive"
fi

settings=(CODE_SIGNING_ALLOWED=NO "MARKETING_VERSION=$version" "CURRENT_PROJECT_VERSION=$build_number")

xcodebuild archive -quiet \
  -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
  -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
  -archivePath "$archive" \
  "${settings[@]}"

# An unsigned archive carries no entitlements, and the export only keeps what the app already
# has. An ad-hoc signature (no certificate, no Keychain) records them. codesign does not expand build
# settings, so the push environment is filled in first (production, as the App Store profile has it).
app="$archive/Products/Applications/Blocwerk.app"
entitlements=build/Archive.entitlements
sed 's/$(APS_ENVIRONMENT)/production/' BlocwerkCompanion.entitlements > "$entitlements"
codesign --force --sign - --entitlements "$entitlements" --generate-entitlement-der "$app"
if ! codesign -d --entitlements - "$app" 2>/dev/null | grep -q increased-memory-limit; then
  echo "error: the entitlements are missing from the archived app" >&2
  exit 1
fi

if ! codesign -d --entitlements - "$app" 2>/dev/null | grep -q com.apple.developer.healthkit; then
  echo "error: the HealthKit entitlement is missing from the archived app" >&2
  exit 1
fi

if ! codesign -d --entitlements - "$app" 2>/dev/null | grep -q com.apple.developer.healthkit.background-delivery; then
  echo "error: the HealthKit background delivery entitlement is missing from the archived app" >&2
  exit 1
fi

# The value, read from the XML form: the plain listing puts key and value on separate lines.
aps=$(codesign -d --xml --entitlements - "$app" 2>/dev/null | plutil -extract aps-environment raw -o - - 2>/dev/null || true)
if [[ "$aps" != production ]]; then
  echo "error: the push entitlement is '${aps:-missing}' in the archived app, not aps-environment production" >&2
  exit 1
fi

echo "Archived to $archive"
