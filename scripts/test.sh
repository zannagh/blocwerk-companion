#!/usr/bin/env bash
# Unit tests on a simulator. SIMULATOR picks another device name.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodebuild test -quiet \
  -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
  -destination "platform=iOS Simulator,name=${SIMULATOR:-iPhone 18 Pro}" \
  -derivedDataPath build/DerivedData -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO
