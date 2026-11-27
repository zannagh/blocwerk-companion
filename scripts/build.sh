#!/usr/bin/env bash
# Compile check without signing. Usage: scripts/build.sh [simulator|device|all] (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."

what="${1:-all}"

build() {
  xcodebuild build -quiet \
    -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
    -destination "$1" -derivedDataPath build/DerivedData \
    CODE_SIGNING_ALLOWED=NO
}

case "$what" in
  simulator) build 'generic/platform=iOS Simulator' ;;
  device) build 'generic/platform=iOS' ;;
  all) build 'generic/platform=iOS Simulator'; build 'generic/platform=iOS' ;;
  *) echo "usage: $0 [simulator|device|all]" >&2; exit 64 ;;
esac
echo "Build succeeded ($what)."
