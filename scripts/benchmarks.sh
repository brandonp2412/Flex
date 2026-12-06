#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
for benchmark in integration_test/benchmarks/*_test.dart; do
  DWL_APP_ID="${DWL_APP_ID:-hidden}" flutter test -d linux "$benchmark" "$@"
  cat "build/benchmarks/$(basename "$benchmark" _test.dart).json"
done
