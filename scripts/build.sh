#!/usr/bin/env bash
# Compile check without signing. Usage: scripts/build.sh [simulator|device|all] (default: all)
# The iPhone build is the Release one, as in the archive: code that needs something inside `#if DEBUG` fails here.
set -euo pipefail
cd "$(dirname "$0")/.."

what="${1:-all}"

build() {
  xcodebuild build -quiet \
    -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
    -configuration "$2" -destination "$1" -derivedDataPath build/DerivedData \
    CODE_SIGNING_ALLOWED=NO
}

case "$what" in
  simulator) build 'generic/platform=iOS Simulator' Debug ;;
  device) build 'generic/platform=iOS' Release ;;
  all) build 'generic/platform=iOS Simulator' Debug; build 'generic/platform=iOS' Release ;;
  *) echo "usage: $0 [simulator|device|all]" >&2; exit 64 ;;
esac
echo "Build succeeded ($what)."
