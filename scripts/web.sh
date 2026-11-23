#!/usr/bin/env bash
# Exports the "Web" preset to build/ and serves it locally for testing.
#
# Usage: scripts/web.sh [--no-build] [--no-serve] [--release] [--isolate] [--port N]
#
#   --no-build  Serve the existing build/ without exporting.
#   --no-serve  Export, then exit.
#   --release   Use --export-release instead of --export-debug.
#   --isolate   Send COOP/COEP headers, like itch.io's "SharedArrayBuffer support"
#               option. Only needed if the preset enables thread support.
#   --port N    Port to serve on (default 8060).
#
# Set GODOT to choose the Godot binary; otherwise it is found on PATH.

set -euo pipefail

build=1
serve=1
export_flag="--export-debug"
isolate=0
port=8060

usage() {
	sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
	case "$1" in
		--no-build) build=0 ;;
		--no-serve) serve=0 ;;
		--release) export_flag="--export-release" ;;
		--isolate) isolate=1 ;;
		--port)
			[ $# -ge 2 ] || { echo "web.sh: --port needs a value" >&2; exit 2; }
			port="$2"
			shift
			;;
		-h | --help) usage; exit 0 ;;
		*) echo "web.sh: unknown option '$1'" >&2; usage >&2; exit 2 ;;
	esac
	shift
done

if ! [[ "$port" =~ ^[0-9]+$ ]] || [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
	echo "web.sh: --port must be a number from 1 to 65535, got '$port'" >&2
	exit 2
fi

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"
build_dir="$repo_root/build"

find_godot() {
	if [ -n "${GODOT:-}" ]; then
		if ! command -v "$GODOT" >/dev/null 2>&1 && [ ! -x "$GODOT" ]; then
			echo "web.sh: GODOT is set to '$GODOT', which is not an executable." >&2
			return 1
		fi
		echo "$GODOT"
		return 0
	fi
	local name path console
	for name in godot godot4; do
		path="$(command -v "$name" 2>/dev/null)" || continue
		# On Windows the console wrapper keeps export logs in the terminal, but
		# it only works beside the main exe it was shipped with.
		for console in "$(dirname "$path")"/*_console.exe; do
			if [ -x "$console" ] && [ -f "${console%_console.exe}.exe" ]; then
				echo "$console"
				return 0
			fi
		done
		echo "$path"
		return 0
	done
	echo "web.sh: Godot not found. Put it on PATH or set GODOT=/path/to/godot." >&2
	return 1
}

find_python() {
	local name
	for name in python3 python; do
		# Windows ships a python3 stub that only opens the Microsoft Store.
		if command -v "$name" >/dev/null 2>&1 && "$name" -c 'import sys' >/dev/null 2>&1; then
			echo "$name"
			return 0
		fi
	done
	echo "web.sh: Python 3 not found; it is needed to serve the build." >&2
	return 1
}

if [ "$build" -eq 1 ]; then
	godot="$(find_godot)"
	mkdir -p "$build_dir"
	# Keep the editor from importing export output into the project.
	touch "$build_dir/.gdignore"
	rm -f "$build_dir"/index.*
	echo "Exporting Web preset with $godot ($export_flag)..."
	if ! "$godot" --headless --path "$repo_root" "$export_flag" "Web" "$build_dir/index.html"; then
		echo "web.sh: Godot export failed." >&2
		exit 1
	fi
	if [ ! -f "$build_dir/index.html" ]; then
		echo "web.sh: export did not produce build/index.html." >&2
		exit 1
	fi
fi

if [ "$serve" -eq 0 ]; then
	exit 0
fi

if [ ! -f "$build_dir/index.html" ]; then
	echo "web.sh: build/index.html is missing; run without --no-build first." >&2
	exit 1
fi

python="$(find_python)"
echo "Serving build/ at http://localhost:$port/ (Ctrl+C to stop)"
exec "$python" - "$build_dir" "$port" "$isolate" <<'PY'
import functools
import http.server
import sys

root, port, isolate = sys.argv[1], int(sys.argv[2]), sys.argv[3] == "1"


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        # Always fetch fresh files so a rebuild is never hidden by the cache.
        self.send_header("Cache-Control", "no-store")
        if isolate:
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()


Handler.extensions_map[".wasm"] = "application/wasm"
server = http.server.ThreadingHTTPServer(
    ("localhost", port), functools.partial(Handler, directory=root)
)
try:
    server.serve_forever()
except KeyboardInterrupt:
    pass
PY
