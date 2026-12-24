#!/usr/bin/env bash
# Unit tests on a simulator, with the count of tests at the end; red when none ran. SIMULATOR picks another device name.
# The simulator is up before the tests start. When it does not answer and no test ran, there is one more try; a test
# that failed is never run again.
set -euo pipefail
cd "$(dirname "$0")/.."

name="${SIMULATOR:-iPhone 17}"
# The newest iOS that has the device.
device="$(xcrun simctl list devices available -j | jq -r --arg name "$name" '
  [.devices | to_entries[] | select(.key | contains("iOS"))
    | (.key | [scan("[0-9]+") | tonumber]) as $version | .value[] | select(.name == $name) | {udid, state, version: $version}]
  | sort_by(.version) | last // empty | "\(.udid) \(.state)"')"
if [ -z "$device" ]; then
  echo "No simulator is called \"$name\"." >&2
  exit 64
fi
udid="${device%% *}"

if [ "${device#* }" = Shutdown ]; then
  # Started here, so also stopped here.
  trap 'xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true' EXIT
fi

start_simulator() {
  xcrun simctl boot "$udid" 2>/dev/null || true
  # At most five minutes, then the tests try anyway.
  perl -e 'alarm 300; exec @ARGV' xcrun simctl bootstatus "$udid" >/dev/null || echo "The simulator is not up after five minutes." >&2
}

run_tests() {
  bundle="build/UnitTests-$(date +%Y%m%d-%H%M%S)-$1.xcresult"
  xcodebuild test -quiet \
    -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion \
    -destination "platform=iOS Simulator,id=$udid" \
    -derivedDataPath build/DerivedData -parallel-testing-enabled NO \
    -resultBundlePath "$bundle" \
    CODE_SIGNING_ALLOWED=NO || tests=$?
  scripts/test-count.sh "$bundle" || count=$?
}

for try in 1 2; do
  tests=0
  count=0
  start_simulator
  run_tests "$try"
  if [ "$count" -ne 3 ]; then
    break
  fi
  if [ "$try" -eq 1 ]; then
    echo "One more try with the simulator started again." >&2
    xcrun simctl shutdown "$udid" 2>/dev/null || true
  fi
done

if [ "$count" -ne 0 ]; then
  exit "$count"
fi
exit "$tests"
