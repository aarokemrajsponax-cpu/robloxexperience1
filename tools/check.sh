#!/usr/bin/env bash
# Type-checks every script against Roblox's API and runs the pure-rule tests.
# Needs: rojo, luau-lsp, luau (standalone), lune and globalTypes.d.luau in $TOOLS; python3 with
# PyYAML, jq, curl and openssl for the Owner Remote's scripts (and pwsh, if at hand).
set -euo pipefail
cd "$(dirname "$0")/.."
TOOLS="${TOOLS:?set TOOLS to the folder holding rojo, luau-lsp, luau and globalTypes.d.luau}"
"$TOOLS/rojo" sourcemap default.project.json -o sourcemap.json >/dev/null
"$TOOLS/luau-lsp" analyze --sourcemap=sourcemap.json --definitions="$TOOLS/globalTypes.d.luau" \
  --platform=roblox --ignore="src/server/Vendor/**" --flag:LuauSolverV2=false src
python3 tests/bundle.py > "$TOOLS/bundle.luau"
"$TOOLS/luau" "$TOOLS/bundle.luau"
"$TOOLS/lune" run tests/smoke.luau
"$TOOLS/lune" run tests/guests.luau
"$TOOLS/lune" run tests/duel.luau
"$TOOLS/lune" run tests/ballroom.luau
"$TOOLS/lune" run tests/tables.luau
"$TOOLS/lune" run tests/races.luau
"$TOOLS/lune" run tests/shop.luau
"$TOOLS/lune" run tests/purchases.luau
"$TOOLS/lune" run tests/holidays.luau
"$TOOLS/lune" run tests/integrity.luau
"$TOOLS/lune" run tests/calendar.luau
"$TOOLS/lune" run tests/tonight.luau
"$TOOLS/lune" run tests/playtest20.luau
"$TOOLS/lune" run tests/playtest75.luau
"$TOOLS/lune" run tests/living.luau
"$TOOLS/lune" run tests/population.luau
"$TOOLS/lune" run tests/regulars.luau
"$TOOLS/lune" run tests/friendmail.luau
"$TOOLS/lune" run tests/client.luau
"$TOOLS/lune" run tests/client.luau studio
"$TOOLS/lune" run tests/client.luau live
python3 tests/remote.py "${PWSH:-$TOOLS/pwsh/pwsh}"
"$TOOLS/rojo" build default.project.json -o "$TOOLS/MaisonNoir.rbxl" >/dev/null
echo "check: ok"
