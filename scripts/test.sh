#!/usr/bin/env bash
# Runs headless regression scripts under tests/ and reports each one.
#
# Usage: scripts/test.sh [TEST.gd ...]
#
# With no arguments, runs every tests/**/test_*.gd. A test fails if Godot exits
# non-zero or prints a script error. Godot exits 0 when a test script can't be
# loaded at all (for example, a dependency fails to compile), so the exit code
# alone would report a broken test as passing.
#
# Set GODOT to choose the Godot binary; otherwise it is found on PATH.

set -euo pipefail

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"

godot="${GODOT:-$(command -v godot || command -v godot4 || true)}"
if [ -z "$godot" ]; then
	echo "test.sh: Godot not found. Put it on PATH or set GODOT=/path/to/godot." >&2
	exit 2
fi

if [ $# -gt 0 ]; then
	tests=("$@")
else
	mapfile -t tests < <(find tests -name 'test_*.gd' | sort)
fi

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
failed=()
for test in "${tests[@]}"; do
	status=0
	"$godot" --headless --path "$repo_root" --script "$test" >"$log" 2>&1 || status=$?
	if [ "$status" -ne 0 ] || grep -qE 'SCRIPT ERROR|Failed to load script' "$log"; then
		echo "FAIL $test (exit $status)"
		grep -E -A1 --no-group-separator 'SCRIPT ERROR|ERROR: ' "$log" | grep -vE 'gdextension|GDExtension' | sed 's/^/    /' | head -20
		failed+=("$test")
	else
		echo "ok   $test"
	fi
done

echo "${#tests[@]} run, ${#failed[@]} failed"
[ "${#failed[@]}" -eq 0 ]
