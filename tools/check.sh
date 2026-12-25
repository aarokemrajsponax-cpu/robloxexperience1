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
# (As many at a time as there are processors: more, and the ones that time a frame get in each other's way.)
all="soak flow flow-touch guide guide-touch home client client-touch gate gate-touch server court boss screen orin vespera attack feel rules limits"
export TOOLS place
echo $all | tr ' ' '\n' | xargs -P "$(nproc)" -I{} bash -c 't={}; "$TOOLS/lune" run "tests/${t%-touch}.luau" $([ "$t" = "${t%-touch}" ] || echo touch) > "$place/$t.txt" 2>&1' || bad=1
for t in $all; do echo "$t: $(tail -n 1 "$place/$t.txt")"; grep '^FAIL' "$place/$t.txt"; done
rm -rf "$place"
[ $bad -eq 0 ] && echo "check: ok" || { echo "check: FAILED"; exit 1; }
