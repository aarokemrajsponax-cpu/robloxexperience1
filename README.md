# A new Roblox game (no theme yet)

Players fight over objects in short rounds. Whoever is holding an object when the clock hits zero
keeps it.

The full plan is the [design and technical blueprint](https://claude.ai/artifact/KQyFs31pUKmwDo61LdFW91).
The game is being built in phases, and each one ends with a test.

## Where it is: Phase 0, the fight

One plain grey room, to answer one question: is the fight fun?

- One player is enough. Computer players fill every round to six, and one steps aside the moment
  somebody else joins.
- Everything restarts by itself, round after round.
- There are no bases, money, training or saving yet. Those are Phases 1 and 2.

| | Computer | Phone or tablet | Gamepad |
| --- | --- | --- | --- |
| Grab an object | E | Grab | X |
| Hit (empty hands), shove (holding) | Click or F | Hit / Shove | R2 |
| Put it down | Hold E | Hold the Grab button | Hold X |

**What to watch for in a test:** do people go for objects early, or wait for the end? Do they ask
for another round? After each round, Studio's Output says how it went.

Every number (speeds, grip, timers, how many computer players) is in `src/shared/Config.luau`.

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
| `src/shared` | The rules and numbers: `Contest` (who holds what, who wins), `Stats`, `Room`, `Nav`, `BotBrain`, `Config` |
| `src/server` | `Match` (one round), `Motion` (catches impossible movement), and the services that build the room and run rounds |
| `src/client` | Buttons, screen, labels over objects, poses, sounds |
| `tests` | Whole rounds played offline. `TOOLS=<folder> bash tools/check.sh` runs everything |

The server decides everything. A client only ever sends "grab", "action" or "drop".

## The previous game

The Maison, through Build 150, is in this branch's history at commit `8723603`.
