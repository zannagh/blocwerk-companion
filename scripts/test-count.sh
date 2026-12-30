#!/usr/bin/env bash
# Says how many tests a result bundle holds, and which failed. Usage: scripts/test-count.sh PATH.xcresult
# Exit: 0 all passed, 1 some failed or the run did not pass, 3 not a single test ran (or there is no bundle), 4 the one
# failure is xcodebuild giving up on a test runner that never connected (a slow simulator).
set -euo pipefail

summary="$(xcrun xcresulttool get test-results summary --path "$1" 2>/dev/null)" || summary='{}'
number() { jq -r ".$1 // 0" <<<"$summary"; }

passed="$(number passedTests)"
failed="$(number failedTests)"
expected="$(number expectedFailures)"
result="$(jq -r '.result // "none"' <<<"$summary")"
line="Unit tests: $passed passed, $failed failed, $(number skippedTests) skipped, $expected expected failures"
echo "$line"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  echo "$line" >>"$GITHUB_STEP_SUMMARY"
fi
jq -r '.testFailures[]? | "FAILED \(.testIdentifierString // .testName): \(.failureText)"' <<<"$summary"

# That failure and no other: whatever else failed makes this an ordinary red run.
if jq -e '(.testFailures // []) | length == 1 and (.[0].failureText // "" |
    contains("The test runner hung before establishing connection"))' <<<"$summary" >/dev/null && [ "$failed" -le 1 ]; then
  exit 4
fi

# Skipped tests did not run.
if [ $((passed + failed + expected)) -eq 0 ]; then
  echo "Not a single test ran." >&2
  exit 3
fi
[ "$failed" -eq 0 ] && [ "$result" = Passed ]
