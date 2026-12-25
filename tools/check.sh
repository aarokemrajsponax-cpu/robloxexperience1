#!/usr/bin/env bash
# Type-checks every script (but not Vendor, which is somebody else's, kept as it came) against Roblox's API, builds the place, and runs the tests side by side.
# TOOLS=<folder with rojo, luau-lsp, lune and globalTypes.d.luau> bash tools/check.sh
set -uo pipefail
cd "$(dirname "$0")/.."
TOOLS="${TOOLS:?set TOOLS to the folder holding rojo, luau-lsp, lune and globalTypes.d.luau}"
bad=0
"$TOOLS/rojo" sourcemap default.project.json -o sourcemap.json >/dev/null || bad=1
types=$("$TOOLS/luau-lsp" analyze --sourcemap=sourcemap.json --definitions="$TOOLS/globalTypes.d.luau" --platform=roblox --flag:LuauSolverV2=false src 2>&1 | grep -v '^\[\|/Vendor/')
if [ -n "$types" ]; then echo "$types"; bad=1; else echo "types: clean"; fi
place=$(mktemp -d)
"$TOOLS/rojo" build default.project.json -o "$place/place.rbxl" >/dev/null && echo "place: builds" || bad=1
pids=()
for t in rules limits boss court server attack screen home vespera orin client gate guide soak flow; do "$TOOLS/lune" run "tests/$t.luau" > "$place/$t.txt" 2>&1 & pids+=($!); done
"$TOOLS/lune" run tests/client.luau touch > "$place/touch.txt" 2>&1 & pids+=($!)
"$TOOLS/lune" run tests/gate.luau touch > "$place/gate-touch.txt" 2>&1 & pids+=($!)
"$TOOLS/lune" run tests/guide.luau touch > "$place/guide-touch.txt" 2>&1 & pids+=($!)
"$TOOLS/lune" run tests/flow.luau touch > "$place/flow-touch.txt" 2>&1 & pids+=($!)
for p in "${pids[@]}"; do wait "$p" || bad=1; done
for t in rules limits boss court server attack screen home vespera orin client touch gate gate-touch guide guide-touch soak flow flow-touch; do echo "$t: $(tail -n 1 "$place/$t.txt")"; grep '^FAIL' "$place/$t.txt"; done
rm -rf "$place"
[ $bad -eq 0 ] && echo "check: ok" || { echo "check: FAILED"; exit 1; }
