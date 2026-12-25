# The cocoon game (no name yet)

Fight over glowing cocoons in 90-second rounds. Whoever is holding a cocoon when the clock hits zero
wins it, and there's a pet inside.

The full plan is the [design and technical blueprint](https://claude.ai/artifact/KQyFs31pUKmwDo61LdFW91).

## Where it is

**Your base.** Everyone gets one of eight round an island. Cocoons open in the nests on the right (each
on its own clock, four at once), pets stand at the back and earn money, the money waits on the pad
outside, and four machines on the left make you faster, stronger, harder-hitting and better at holding
on. Everything is saved, and pets go on earning a little while you're away (a quarter as much, for up to
eight hours).

**The arena.** PLAY, or the elevator in the middle of the island, takes you up ($50; the first ride is
free, and so is any ride you can't afford). Five weapons, health and knock-outs, a Boost button, two
high gardens, a secret way through each hedge, launch pads, moving platforms, power stations and a
one-use portal. One player is enough: computer players fill every round to six, and one steps aside the
moment somebody else joins. Cocoons you win are in your nests when you get home.

**Abilities.** Eight of them, bought with the game's money and two carried at a time: Dash, Repel Burst,
Cocoon Magnet, Second Wind, Bubble Shield, Decoy, Iron Grip and Helper Bot. Each has its own cooldown,
look and sound, and computer players get as many as the players in the round have. Five trails and five
auras are only for looks. All of it is in the menus on the left and at the stalls on the island.

**The first few minutes** are guided by an arrow and one short line at a time (open your cocoon, collect
the money, ride up, train), and can be skipped.

**Next:** playing it with real people, and changing what they trip over.

| | Computer | Phone or tablet | Gamepad |
| --- | --- | --- | --- |
| Grab a cocoon | E | Grab | X |
| Swing (empty hands), shove (holding) | Click or F | The weapon button | R2 |
| Boost | Q | Boost | L2 |
| Abilities | 1 and 2 | The two purple buttons | L1 and R1 |
| Put it down | Hold E | Hold the Grab button | Hold X |
| At home: open, train, use | E | Tap the button that appears | X |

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

Two settings in Studio's **Game Settings** (publish the place first):
- **Places** → Max Players: **8** (there are eight bases; a ninth player is asked to join another server).
- **Security** → **Enable Studio Access to API Services**, if you want saves and the leaderboard to
  work while testing in Studio. Without it the game runs, but forgets everything when you stop.

To test with more people on one computer: **Test** tab → **Clients and Servers** → 2 players → **Start**.

## How it's put together

| Where | What |
| --- | --- |
| `src/shared` | Rules and numbers: `Contest` (who holds what, who's hurt, who wins), `Config`, `Room` (the arena as numbers), `Nav` and `BotBrain` (computer players), `Plot` (the island and bases as numbers), `Economy` (prices and income) |
| `src/shared/Models` | Cocoons, weapons, pets and icons, all built from code |
| `src/server` | `Match` (one round), `Motion` (catches impossible movement), `World` (builds the arena, the island, the bases and the sky), `Services`: `RoundService` (rounds), `Bases` (everything at home), `Lift`, `Data` (saving), `Leaders` |
| `src/client` | `Main` (buttons and frames), `UI` (the screen), `Views` (what's drawn in the world), `Fx` (sounds, effects, music) |
| `tests` | Whole rounds played offline, the real client run against the real server from first join on, and `money.luau`, a model of how money grows. `TOOLS=<folder> bash tools/check.sh` runs everything |

The server decides everything. In a round a client only ever sends "grab", "action", "boost",
"ability1", "ability2" or "drop"; at home, the name of what it wants
("open", "train", "ride"...), and the server checks the distance, the price and the time.

**Not ours:** the stud picture is "Studs" from the Creator Store (asset 6927295847, set in
`src/shared/Kit.luau`, swap in your own upload there). Sounds (`src/shared/SoundBook.luau`) and music
(`src/client/Fx/Music.luau`) are licensed recordings from Roblox's own audio library.

Saving uses [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) by loleris, under the Apache
2.0 licence (`licenses/ProfileStore-LICENSE.txt`).

## The previous game

The Maison, through Build 150, is in this branch's history at commit `8723603`.
