#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
find src tools tests -name '*.luau' -print0 | xargs -0 luau-compile --null
lune run tools/build
lune run tests/run
node tests/bridge.mjs
