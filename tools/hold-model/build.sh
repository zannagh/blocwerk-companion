#!/usr/bin/env bash
# Builds the Mac tools into build/tools. They share the app's own code for the computation and the cut.
# Usage: tools/hold-model/build.sh [hold-model|make-synthetic-hold] (default: both, side by side)
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/tools

compile() {
  swiftc -O -wmo -swift-version 6 -parse-as-library -target arm64-apple-macos26.0 \
    BlocwerkCompanion/HoldScan/Core/*.swift "$2"/*.swift -o "build/tools/$1"
  echo "Built build/tools/$1"
}

case "${1:-all}" in
  hold-model) compile hold-model tools/hold-model ;;
  make-synthetic-hold) compile make-synthetic-hold tools/hold-model/synthetic ;;
  *)
    compile hold-model tools/hold-model &
    first=$!
    compile make-synthetic-hold tools/hold-model/synthetic &
    second=$!
    wait "$first"
    wait "$second"
    ;;
esac
