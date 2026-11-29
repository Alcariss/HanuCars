#!/usr/bin/env bash
# Refreshes Godot's class/asset registry, then runs the headless test suite. Usage: tools/test.sh [filter]
set -uo pipefail
cd "$(dirname "$0")/.."
G="$HOME/.local/opt/godot/godot"
timeout 180 "$G" --headless --path . --import >/dev/null 2>&1
timeout 150 "$G" --headless --path . -s tests/run_tests.gd -- "$@" 2>&1 | grep -E "^(PASS|FAIL|----)|SCRIPT ERROR|^ERROR" 
exit "${PIPESTATUS[0]}"
