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

# Milliseconds since the epoch, for per-test and total timings. Bash 5 has
# EPOCHREALTIME; older shells fall back to whole seconds.
now_ms() {
	if [ -n "${EPOCHREALTIME:-}" ]; then
		local t="${EPOCHREALTIME/[.,]/}"
		echo "${t:0:${#t}-3}"
	else
		echo $(($(date +%s) * 1000))
	fi
}
# Formats a millisecond duration as seconds with one decimal, like 12.3s.
fmt_s() { printf '%d.%01ds' $(($1 / 1000)) $(($1 % 1000 / 100)); }

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
failed=()
suite_start=$(now_ms)
for test in "${tests[@]}"; do
	status=0
	start=$(now_ms)
	"$godot" --headless --path "$repo_root" --script "$test" >"$log" 2>&1 || status=$?
	elapsed=$(printf '%6s' "$(fmt_s $(($(now_ms) - start)))")
	if [ "$status" -ne 0 ] || grep -qE 'SCRIPT ERROR|Failed to load script' "$log"; then
		echo "FAIL $elapsed  $test (exit $status)"
		grep -E -A1 --no-group-separator 'SCRIPT ERROR|ERROR: ' "$log" | grep -vE 'gdextension|GDExtension' | sed 's/^/    /' | head -20
		failed+=("$test")
	else
		echo "ok   $elapsed  $test"
	fi
done

echo "${#tests[@]} run, ${#failed[@]} failed in $(fmt_s $(($(now_ms) - suite_start)))"
[ "${#failed[@]}" -eq 0 ]
