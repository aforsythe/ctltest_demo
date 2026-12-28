#!/usr/bin/env bash
# Run the tests. The first time, this also downloads and builds ctltest.
#
#   ./run_tests.sh                                run every test
#   ./run_tests.sh tests/OT_Hue_test.yaml         run the tests in one file
#   ./run_tests.sh --filter clamp tests/          run the test (or table) named "clamp"

set -euo pipefail

cd "$(dirname "$0")"
ctltest="$(./scripts/build_ctltest.sh)"
if [ $# -eq 0 ]; then
  set -- tests/
fi
exec "$ctltest" "$@"
