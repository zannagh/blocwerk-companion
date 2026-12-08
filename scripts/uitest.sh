#!/usr/bin/env bash
# UI tests (gestures on the fixture screens) on a simulator. SIMULATOR picks another device name; ONLY narrows to
# one test class or method (BlocwerkCompanionUITests/BoulderGestureUITests).
set -euo pipefail
cd "$(dirname "$0")/.."

xcodebuild test -quiet \
  -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanionUITests \
  -destination "platform=iOS Simulator,name=${SIMULATOR:-iPhone 18 Pro}" \
  -derivedDataPath build/DerivedData -parallel-testing-enabled NO \
  -resultBundlePath "build/UITests-$(date +%Y%m%d-%H%M%S).xcresult" \
  ${ONLY:+-only-testing:"$ONLY"} \
  CODE_SIGNING_ALLOWED=NO
