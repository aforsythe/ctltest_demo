#!/usr/bin/env bash
# Download the version of CTL this demo uses, build ctltest from it, and print
# where the finished program is. After the first time this takes a few seconds.
#
# Everything goes in the build/ folder. Delete that folder to start over.

set -euo pipefail

: "${CTL_REPO:=https://github.com/aforsythe/CTL.git}"
# A commit on the feature/module-test-table branch.
: "${CTL_REF:=8e0130ac6aa667b90276c4e840d89696ed4e94c1}"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
: "${CTLTEST_DEMO_CTL_DIR:=$repo_root/build/ctl}"

if [ ! -d "$CTLTEST_DEMO_CTL_DIR/.git" ]; then
  echo "Downloading CTL..." >&2
  git clone -q --filter=blob:none "$CTL_REPO" "$CTLTEST_DEMO_CTL_DIR"
fi

cd "$CTLTEST_DEMO_CTL_DIR"
if [ "$(git rev-parse HEAD)" != "$CTL_REF" ]; then
  git fetch -q origin
  git checkout -q "$CTL_REF"
fi

bin="$CTLTEST_DEMO_CTL_DIR/build/moduletest/cli/ctltest"
log="$CTLTEST_DEMO_CTL_DIR/build/build_log.txt"
if [ ! -x "$bin" ]; then
  echo "Building ctltest. This takes a few minutes the first time..." >&2
fi
mkdir -p build
if ! { cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCTL_BUILD_MODULETEST=ON &&
       cmake --build build -j "$(getconf _NPROCESSORS_ONLN)" --target ctltest; } > "$log" 2>&1
then
  tail -n 30 "$log" >&2
  echo "The build failed. The full log is in $log" >&2
  exit 1
fi

echo "$bin"
