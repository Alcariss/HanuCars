#!/usr/bin/env bash
# Refreshes Godot's class/asset registry, then runs the headless test suite. Usage: tools/test.sh [file-filter]
# Fails (exit 1) on any FAIL line, any engine SCRIPT ERROR (a test aborted by a runtime error would otherwise look like a pass), or a non-zero Godot exit.
set -uo pipefail
cd "$(dirname "$0")/.."
G="$HOME/.local/opt/godot/godot"
timeout 180 "$G" --headless --path . --import >/dev/null 2>&1
OUT=$(mktemp)
timeout 300 "$G" --headless --path . -s tests/run_tests.gd -- "$@" >"$OUT" 2>&1
CODE=$?
grep -E "^(PASS|FAIL|----)|SCRIPT ERROR|^ERROR" "$OUT" | grep -v "leaked at exit"
if grep -q "SCRIPT ERROR" "$OUT"; then echo "---- SCRIPT ERROR(s) during the run: treated as failure"; CODE=1; fi
rm -f "$OUT"
exit "$CODE"
