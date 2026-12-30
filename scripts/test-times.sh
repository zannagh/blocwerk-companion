#!/usr/bin/env bash
# The slowest tests of a result bundle. Usage: scripts/test-times.sh PATH.xcresult [COUNT]
# Tests run side by side, so a time includes what a test waited for its turn.
set -euo pipefail

count="${2:-25}"
tests="$(xcrun xcresulttool get test-results tests --path "$1" 2>/dev/null)" || tests='{}'
rows="$(jq -r --argjson count "$count" '
  [.. | objects | select(.nodeType? == "Test Case")]
  | sort_by(-(.durationInSeconds // 0)) | .[:$count][]
  | "\((.durationInSeconds // 0) * 100 | round / 100)\t\(.nodeIdentifier // .name)"' <<<"$tests")"
if [ -z "$rows" ]; then
  echo "No test times in $1." >&2
  exit 0
fi

echo "Slowest tests (seconds):"
echo "$rows"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    printf '\n### The %s slowest tests\n\n| Seconds | Test |\n| ---: | --- |\n' "$count"
    while IFS=$'\t' read -r seconds test; do
      printf '| %s | `%s` |\n' "$seconds" "${test//|/\\|}"
    done <<<"$rows"
  } >>"$GITHUB_STEP_SUMMARY"
fi
