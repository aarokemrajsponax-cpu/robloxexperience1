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
# (As many at a time as there are processors: more, and the ones that time a frame get in each other's
# way. A name with a screen after it, like home@phone, is that test on that screen only.)
all="newbie mind body sense sense-touch soak late late-touch flow flow-touch guide guide-touch client client-touch gate gate-touch server court boss screen orin vespera attack feel music rules limits goodbye hatch ride tension gang freely freely-touch places places-touch runaway runaway-touch trying trying-touch again shows shows-touch showsaway showsaway-touch holidays holidays-touch pokes pokes-touch smooth smooth-touch unleash chaos luck luck-touch realms blows signature"
for screen in desktop phone tablet window notch big; do all="$all home@$screen tour@$screen phone@$screen"; done
export TOOLS place
one() {
	local name=${1%@*} touch=
	case $name in *-touch) name=${name%-touch}; touch=touch ;; esac
	case $1 in *@*) export DEVICE=${1#*@} ;; esac
	"$TOOLS/lune" run "tests/$name.luau" $touch > "$place/$1.txt" 2>&1
}
export -f one
echo $all | tr ' ' '\n' | xargs -P "$(nproc)" -I{} bash -c 'one {}' || bad=1
for t in $all; do echo "$t: $(tail -n 1 "$place/$t.txt")"; grep '^FAIL' "$place/$t.txt"; done
rm -rf "$place"
[ $bad -eq 0 ] && echo "check: ok" || { echo "check: FAILED"; exit 1; }
