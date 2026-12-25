# The cocoon game (no name yet)

Fight over glowing cocoons in 90-second rounds. Whoever is holding a cocoon when the clock hits zero
wins it, and there's a pet inside.

The full plan is the [design and technical blueprint](https://claude.ai/artifact/KQyFs31pUKmwDo61LdFW91).

## Where it is

**Working now: the arena.** Five weapons (a different one each round until there's a shop), health and
knock-outs, a Boost button, two high gardens, a secret way through each hedge, launch pads, moving
platforms, power stations and a one-use portal. One player is enough: computer players fill every
round to six, and one steps aside the moment somebody else joins.

**Next: home bases** (hatching cocoons, pets, income, training, saving), then abilities, shops, music
settings and a first-time guide.

| | Computer | Phone or tablet | Gamepad |
| --- | --- | --- | --- |
| Grab a cocoon | E | Grab | X |
| Swing (empty hands), shove (holding) | Click or F | The weapon button | R2 |
| Boost | Q | Boost | L2 |
| Put it down | Hold E | Hold the Grab button | Hold X |

After each round, Studio's Output says how it went. Every number (speeds, weapons, timers, rarities)
is in `src/shared/Config.luau`.

## Connecting to Studio

Use a new, empty Baseplate place, not the old game's.

1. Open the project folder (the one with `rojo.exe` and `src`), click the address bar, type
   `powershell`, press **Enter**.
2. Paste this and press **Enter**:
   ```powershell
   irm https://raw.githubusercontent.com/aarokemrajsponax-cpu/robloxexperience1/claude/nice-brown-a88p9r/play.ps1 | iex
   ```
3. In Studio: the **Rojo** button → **Connect** → **Accept**, then **Play**.

Leave that window open. Every change pushed to the branch reaches Studio within seconds.

To test with more people on one computer: **Test** tab → **Clients and Servers** → 2 players → **Start**.

## How it's put together

| Where | What |
| --- | --- |
| `src/shared` | Rules and numbers: `Contest` (who holds what, who's hurt, who wins), `Config`, `Room` (the arena as numbers), `Nav` and `BotBrain` (computer players) |
| `src/shared/Models` | Cocoons, weapons, pets and icons, all built from code |
| `src/server` | `Match` (one round), `Motion` (catches impossible movement), `World` (builds the arena and sky), `Services` (runs rounds) |
| `src/client` | `Main` (buttons and frames), `UI` (the screen), `Views` (what's drawn in the world), `Fx` (sounds, effects, music) |
| `tests` | Whole rounds played offline, and the real client run against the real server. `TOOLS=<folder> bash tools/check.sh` runs everything |

The server decides everything. In a round a client only ever sends "grab", "action", "boost" or "drop".

**Not ours:** the stud picture is "Studs" from the Creator Store (asset 6927295847, set in
`src/shared/Kit.luau`, swap in your own upload there). Sounds (`src/shared/SoundBook.luau`) and music
(`src/client/Fx/Music.luau`) are licensed recordings from Roblox's own audio library.

## The previous game

The Maison, through Build 150, is in this branch's history at commit `8723603`.
