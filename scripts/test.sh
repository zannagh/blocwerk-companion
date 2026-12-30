#!/usr/bin/env bash
# Unit tests on a simulator, with the count of tests at the end; red when none ran. SIMULATOR picks another device name.
# The simulator is up before the tests start. When it does not answer and no test ran, there is one more try; a test
# that failed is never run again.
# Usage: scripts/test.sh [build|run] - "build" only compiles, "run" only tests what was built; neither word does both.
set -euo pipefail
cd "$(dirname "$0")/.."

what="${1:-all}"
case "$what" in
  build | run | all) ;;
  *) echo "usage: $0 [build|run]" >&2; exit 64 ;;
esac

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

if [ "${device#* }" = Shutdown ] && [ "$what" != build ]; then
  # Started here, so also stopped here.
  trap 'xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true' EXIT
fi

# A line for the log and for the job's summary: how long a part took.
took() {
  echo "Time: $1: $2 s"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    echo "- $1: $2 s" >>"$GITHUB_STEP_SUMMARY"
  fi
}

start_simulator() {
  local from=$SECONDS
  xcrun simctl boot "$udid" 2>/dev/null || true
  # At most five minutes, then the tests try anyway.
  perl -e 'alarm 300; exec @ARGV' xcrun simctl bootstatus "$udid" >/dev/null || echo "The simulator is not up after five minutes." >&2
  took "Simulator start" $((SECONDS - from))
}

# Passes xcodebuild's lines on, without the line for every test or suite that started or passed, and says when the
# first test started. The line with the whole run's result stays.
watch_tests() {
  local from=$SECONDS first="" line
  while IFS= read -r line; do
    case "$line" in
      "◇ Test run started"* | "Test Case '"*)
        if [ -z "$first" ]; then
          first=yes
          took "First test started after" $((SECONDS - from))
        fi
        ;;
    esac
    case "$line" in
      "◇ Test "*" started." | "◇ Suite "*" started." | "◇ Test case passing "*) continue ;;
      "✔ Test run "*) ;;
      "✔ Test "*" passed after "* | "✔ Suite "*" passed after "*) continue ;;
    esac
    printf '%s\n' "$line"
  done
  took "Running the tests" $((SECONDS - from))
}

# Built for the very simulator the tests run on, so that nothing is compiled a second time for them.
options=(
  -project BlocwerkCompanion.xcodeproj -scheme BlocwerkCompanion
  -destination "platform=iOS Simulator,id=$udid"
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO
)

build_tests() {
  local from=$SECONDS
  xcodebuild build-for-testing -quiet "${options[@]}"
  took "Build of the app and its tests" $((SECONDS - from))
}

run_tests() {
  bundle="build/UnitTests-$(date +%Y%m%d-%H%M%S)-$1.xcresult"
  NSUnbufferedIO=YES xcodebuild test-without-building "${options[@]}" -parallel-testing-enabled NO \
    -resultBundlePath "$bundle" 2>&1 | watch_tests || tests=$?
  scripts/test-count.sh "$bundle" || count=$?
  scripts/test-times.sh "$bundle" || true
}

if [ "$what" != run ]; then
  # A simulator is slow for some minutes after its start. Started before the build (in CI, where the tests follow),
  # it has that behind it when they run.
  if [ "$what" = all ] || [ -n "${CI:-}" ]; then
    xcrun simctl boot "$udid" 2>/dev/null || true
  fi
  build_tests
fi
if [ "$what" = build ]; then
  exit 0
fi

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
