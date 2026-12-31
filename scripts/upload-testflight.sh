#!/usr/bin/env bash
# Signs the archive for the App Store and uploads it to App Store Connect (TestFlight).
# Needs, in the environment:
#   ASC_KEY_ID      App Store Connect API key id
#   ASC_ISSUER_ID   issuer id of that key
#   ASC_KEY_PATH    absolute path of the key's .p8 file (only handed to xcodebuild, never read here)
# Values not set in the environment are read from ASC_ENV_FILE (default ~/.appstoreconnect/asc.env,
# plain KEY=value lines, mode 600). Nothing from it is printed.
# Optional:
#   ASC_PROFILE_NAME  App Store profile name, if not the one in ExportOptions.plist
set -euo pipefail
cd "$(dirname "$0")/.."

env_file="${ASC_ENV_FILE:-$HOME/.appstoreconnect/asc.env}"
if [[ -f "$env_file" ]]; then
  while IFS='=' read -r key value; do
    case "$key" in
      ASC_KEY_ID|ASC_ISSUER_ID|ASC_KEY_PATH)
        if [[ -z "${!key:-}" ]]; then
          export "$key=$value"
        fi
        ;;
    esac
  done < "$env_file"
fi

for name in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_PATH; do
  if [[ -z "${!name:-}" ]]; then
    echo "error: $name is not set (see the comment at the top of this script)" >&2
    exit 64
  fi
done
if [[ "$ASC_KEY_PATH" != /* || ! -f "$ASC_KEY_PATH" ]]; then
  echo "error: ASC_KEY_PATH must be the absolute path of an existing key file" >&2
  exit 66
fi

archive=build/BlocwerkCompanion.xcarchive
if [[ ! -d "$archive" ]]; then
  echo "error: $archive is missing, run scripts/archive.sh first" >&2
  exit 66
fi

mkdir -p build/export
options=build/export/ExportOptions.plist
cp ExportOptions.plist "$options"
if [[ -n "${ASC_PROFILE_NAME:-}" ]]; then
  # Dots in the bundle id are part of the key, so they are escaped for plutil.
  plutil -replace 'provisioningProfiles.me\.zannagh\.blocwerk\.ios' \
    -string "$ASC_PROFILE_NAME" "$options"
fi

xcodebuild -exportArchive \
  -archivePath "$archive" \
  -exportOptionsPlist "$options" \
  -exportPath build/export \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
  -authenticationKeyPath "$ASC_KEY_PATH"

echo "Uploaded. App Store Connect processes the build before it shows up in TestFlight."
echo "Use the version and build printed by archive.sh."
echo "Then: scripts/testflight.py wait VERSION BUILD, and scripts/testflight.py publish VERSION BUILD FILE."
