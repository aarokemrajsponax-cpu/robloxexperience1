# The Maison's economy (Build 81)

Every figure here is the game's own (`src/shared/Config.luau`, `src/shared/Luxe.luau`,
`src/shared/Basement.luau`, `src/shared/AuctionLots.luau`, `src/shared/Fortune.luau`,
`src/shared/Island.luau`, `src/shared/Gala.luau`, `src/shared/Tracks.luau`,
`src/shared/Prestige.luau`, `src/shared/Showcase.luau`, `src/server/Streak.luau`,
`src/server/TradeService.luau`). The
earning rates in section 7 are design estimates from those numbers, **not measured play data**:
check them against live analytics after release and tune the Config, not the code.

## 1. Currencies and what counts

| | What it is | How it changes |
|---|---|---|
| **Gilt** | The spending money | Earned in every attraction and at the tables, spent on upgrades, gear, invitations, bids, the Boutique |
| **Gems** | The rare currency | Only from Robux (a Gem pack), the owner's gift or a trade: no game pays them (Build 79). Spent at the Gem Shop, on the golden treadmill, a Basement skip, Gem lots |
| **Estate** | Banked wealth from the attractions | Only ever grows: hauls, the Basement's purses, the Executive's prize and safe |
| **Fortune** | The aim of the game | Gilt + Gems × 40 + the collection by rarity + Suite items + Estate |

The **Wealthiest boards** rank the *earned* Fortune: Gilt and Gems bought with Robux are left out.

## 2. Steal a Luxe (the Velvet Room)

| Wing | Pieces (worth) | Guards' sight |
|---|---|---|
| The Garden Hall | 220 to 480 | 36 studs |
| The Long Gallery | 900 to 3,200 (the Ladro brainrot 2,500) | ×1.15 |
| The Strongroom | 4,800 to 9,500 (Gatto 7,000); the Crown Jewel 20,000 | ×1.3 |

- Banked: the whole worth (plus the banker's cut) to the Estate; **20%** of it paid in Gilt
  (subject to the daily Gilt soft cap).
- Gems: 2 for the tiara, the egg or Gatto, 5 for the Crown Jewel; **15 a day** at most.
- Caught: everything in the bag is lost (nothing banked is ever lost).
- (Build 119) **The Featured Piece**: every half hour one Epic or Legendary piece (set out by
  weight) is worth **double** while it's featured: its Gilt and its worth to the Estate. One piece
  of the 17 that can be featured at a time, so it lifts a lucky run's pay without moving the
  ladder between the games.
- A haul worth **8,000** or more brings an invitation to the Executive Suite.

| Upgrade (Gilt) | Levels and prices |
|---|---|
| A bigger bag | 3 → 4, 5, 6, 8, 10 pieces: 1,500 / 4,000 / 10,000 / 25,000 / 60,000 |
| Quiet shoes | seen 15% / 28% / 40% less far: 2,500 / 7,500 / 20,000 |
| The banker's cut | +10% / +20% / +30%: 5,000 / 15,000 / 40,000 |
| The golden treadmill | double Stride: **150 Gems**, once |

Stride: a point a second on a treadmill (two on the golden one); 11 levels; **+3.5% speed a level**,
inside the residence only; never above 62.

## 3. The Maison Basement (the Obsidian Room)

- Each checkpoint, first time in a run: **15 + 5 × n** Gilt (920 for all sixteen).
- Each part's end, to the Estate: **600 / 1,500 / 3,000 / 5,000** (10,100 in all; 2,020 of it as
  Gilt through the cash share).
- The Treasury's chest: **10 Gems** the first clear of the day, **3** after (25 a day at most);
  Topo Tesoriere the first time ever; an invitation to the Executive Suite every clear.
- A skip costs more the deeper the stage, so the hard stages near the Treasury are never a cheap
  way down: **25 Gems** at stage 1 and **15 more** for each stage after (stage 9: 145, stage 15:
  235). Or Robux skips (reference price 19 each, when on sale): **one** skip for a stage in the
  first part, **two** in the second, **three** in the third, **four** in the last. The card shows
  this stage's price before anything is spent. A skipped stage pays nothing and a skipped run is
  never timed for the boards. The Treasury can't be skipped to.

## 4. The Executive Suite (the hourly heist)

- Open to everyone, no invitation: joining opens five minutes before the top of every hour, up to
  twenty guests a heist (Build 115).
- Every reward is paid as it's earned, each once (`shared/Executive.Rewards`), at the house's payout
  scale times the Executive's own multiple (`Config.Gilt.gameScale.executive`, **2** since Build
  118, through `Executive.scaled`):
  - a completed heist pays **200,000 to 2,000,000 Gilt** (a guest who took part and got out never
    leaves with less than 200,000);
  - his treasury alone pays up to **900,000**, to each guest for what they find themselves.
- The Stealth Toolkit (the Quartermaster) is optional upgrades for Gilt, at the house's prices.
- In the 20-guest simulation (`tests/playtest20.luau`, Build 118) the Executive paid **47,693 Gilt
  a minute**, the Basement 25,855, Steal a Luxe 22,478, the Grand Ballroom 20,781 and the Grand
  Prix 11,748: clearly the best per minute, as it is meant to be.

## 5. The Grand Auction (the Library)

- Three lots a week (and a season's), the same in every server; one of a kind, never sold.
- Opening bids **4,000 to 12,000 Gilt**, or **40 to 60 Gems**; each bid at least **5%** more
  (rounded up to 100 Gilt or 5 Gems).
- A bid is taken from the purse when it stands and returned in full when it's beaten.

## 6. Objectives

| | Reward | Typical goal |
|---|---|---|
| The Evening Commission | 150 Gilt | bank two hauls; bank 5,000; reach the Treasury |
| The Week's Commission | 600 Gilt | bank 12 hauls; bank 60,000; beat the Executive |
| The Season's Commission | 5,000 Gilt | bank 500,000; reach the Treasury 15 times |

## 7. Faucets and sinks (estimates to check against live data)

**Faucets.** A good Long Gallery haul (four pieces, ~1,600 each) is ~6,400 to the Estate and
~1,280 Gilt; at about three minutes a haul that is ~128,000 Estate and ~25,000 Gilt an hour
before the soft cap. A Basement clear is 10,100 Estate and ~2,900 Gilt for five to eight minutes.
The Executive's hourly heist pays 200,000 to 2,000,000 Gilt for twenty-odd minutes (Build 118).

**Sinks.** Luxe upgrades total 190,500 Gilt (and 150 Gems for the golden treadmill); an invitation is 25,000; gear 2,500 to 5,000 a
run; auction lots are open-ended (each week's three lots should absorb the richest players' Gilt);
the Boutique and Gem Shop as before.

**What to watch.** The Estate can grow without limit by design (it's the score). Watch Gilt in
circulation: if median Gilt keeps rising week on week, raise auction opening bids or the
invitation price before touching rewards. If the Executive is rarely attempted, lower the
invitation price or the 8,000 haul mark. All of these are Config values.

## 8. Wealth ranks

Newcomer 0 · Climber 1,000 · Affluent 5,000 · Wealthy 15,000 · Magnate 40,000 · Tycoon 100,000 ·
Baron 250,000 · Mogul 600,000 · Billionaire 1,500,000 · Sovereign of the Maison 5,000,000.

(Build 119) Each rank above Newcomer unlocks a wearable piece for good (never sold, worth nothing
to a Fortune: style only), and the rank shows on the guest's nameplate. The server's richest guest
who shows their Fortune wears a crown. None of it pays Gilt.

## 9. Luxury Island

- **The Island Key**: the wealth rank of Tycoon first, then **25,000 Gilt** or **250 Gems**, the
  price shown before buying. Once, for good.
- **The day's pearls**: five on the lagoon's floor, the same places for everyone that day,
  **250 Gilt** each, and **2 Gems** for all five. **10 Gems** a day at most from the island.
- **The sunset toast**: **300 Gilt** once a day, **+50** for each friend who toasts within the
  same three minutes (four counted at most).
- **Postcards**: six spots; all six bring a badge and **1,000 Gilt**, once.
- **The Pearl Exchange** (Suite pieces for pearls): the shell lamp 15, the palm lounger 30, the
  coral throne 60, the pearl chandelier 120.
- **Jet liveries** (a look only, never faster): Riviera 12,000 Gilt, Champagne 30,000 Gilt,
  Emerald Club 120 Gems, Rosé 180 Gems; **Midnight Aurora** (reference 149 Robux) and **Sovereign
  Gold** (reference 349 Robux), each sold only once its product exists.
- **Island lights**: Azure Noon 8,000 Gilt, Rosé Dawn 60 Gems, Moonlit 20,000 Gilt.

## 10. The Grand Ballroom (through the Ballroom's great doors)

Low on the Gilt ladder (Build 81): the hall is for fun, its Gilt a little thank-you.

| Activity | Gilt |
|---|---|
| The dance floor | 4 a minute, ten minutes a day |
| Luxury Trivia | 6 each right answer, 90 for the win |
| The Runway | 12 for walking, 4 for voting, 100 for the win |
| The Daily Arena | 12 for taking part, 1 a point (40 at most), 90 for the win |
| The photo sets | 10 for the first pose at each set, each day |
| The Flex Studio (Build 81) | 10 for the first reel of the day; 3 for each like another guest gives your reel, 20 likes a day |

- **1,200 Gilt** a day at most from the whole hall (`src/shared/Gala.luau` REWARDS; the Flex
  Studio's own figures are in `src/shared/Flex.luau`). No Gems: no game pays them (Build 79).
- Nothing in the hall is bought or random. Winning is answering, walking, voting and playing.
- A like can't be given to your own reel, and only once per reel; the item in a reel is checked
  against the guest's own record on the server.

### Lights Out on the dance floor (the Ballroom, Build 81)

One pot for the last lamp lit: 150, plus 60 for each real guest, 1,500 at most
(`Config.Ballroom.floor.pot`). Stand-ins never take it. Paid through `Gilt.pay`, so boosts and the
day's soft cap apply.

### The Gilt ladder (Build 81)

Lowest to highest: quick pickups (Admin Abuse's coins, tiles and gifts, the holidays' finds); the
Grand Ballroom's games and Lights Out; sorting and the Grand Prix; Steal a Luxe and the Maison
Basement; the Executive Suite; and, above them all, luck and great feats (a Legendary, Mythic or
Secret find, a holiday's golden prize). Quests pay by how hard they are. The day's soft cap is
400,000 Gilt (scaled), past which Gilt pays at 50% (`Config.Gilt`; raised in Build 128 from 150,000
at 25%, which taxed exactly the long sessions the house wants).

## 11. Racing

- Racing points: **3** to finish, **+3** on the podium, **+6** for the win, **+2** for a personal
  best, **1** a timed lap (20 laps a day count).
- Racing ranks (stripes on any car you drive): Rookie 0, Club Racer 40, Pro 150, Ace 400,
  Champion 1,000, Legend 2,500.

## 12. Maison Prestige (no reset, ever)

- Laurel points from the Badge Book: **1** a bronze badge, **2** silver, **4** gold, **8** platinum.
- Ten laurels at 12, 30, 55, 90, 135, 185, 245, 310, 380 and 460 points. From the fourth up, each
  also needs one great deed: the Treasury, the Executive beaten, the Island Key, an auction lot
  won, a Grand Prix won, then the Billionaire and Sovereign ranks.
- What they bring is a look: titles, borders, a flourish, Suite pieces, the Prestige Plinth. No
  Gilt, Gems or advantage. Nothing is taken away to reach one.

## 13. The displays

- **The Vault's display**: four featured curios, an arrangement, the collection's completion and
  the last forty arrivals. Free.
- **Suite themes**: Maison Noir (free), Ivory Salon **15,000 Gilt**, Emerald Study **20,000 Gilt**,
  Rosé **120 Gems**, Midnight Blue **150 Gems**; Island White with the Island Key, the Laurel Rooms
  with the fourth laurel. Paid once, the price shown first, all of it or none.

## 14. The daily streak

- Days in a row (UTC): each Gilt earned counts for **5% more** a day after the first, up to
  **30%** from the seventh day. A missed day starts it again at one (the best is kept).
- Gems from the house: **5** at three days, **15** at seven, **30** at fourteen, **60** at thirty
  and every thirty days after.
- The streak joins the other boosts, and all of them together stay under the house's one cap.

## 14b. Free Gilt from the house (Build 120)

The daily calendar (Evening and Christmas), the Hourly Drop, and everything Admin Abuse and Mega
Abuse pay out are **×100** (`Gilt.eventBoost`). At the house's scale: an evening present runs
12,000 to 190,000 Gilt, the Hourly Drop 250,000 (once an hour, in person), a Gold Rain coin
10,000, an owner's gift 20,000 and a Mega Abuse giveaway 50,000. Only the first share of each counts
toward the day's soft cap. These are now the largest free sources in the house: watch spending and
Boutique prices against them in live data.

**Build 138: the calendar keeps up with the guest.** A fixed present was worth a minute or two of
the guest's own earning by their second day (the retention model, `tests/retention.luau`, measured
0.01 to 0.1 hours), so it gave no reason to come back. Each evening's present is now at least
0.5, 0.5, 0.75, 1, 1, 1.5 and 3 hours of the guest's own earning (`Evenings.HOURS`), and each
Christmas gift 0.75 hours (the twenty-fifth 3 hours), or the figure above if more. It's paid
exactly (`Gilt.give`, no boost) and shown before it's opened (the server sends the guest's hourly
figure; the screen works the present out with the same shared rule). At most 8.25 hours of
earning a week for opening every evening: about what the play gifts give in two long days.

## 15. Trading money

- Gilt and Gems can be part of a trade: **100,000 Gilt** and **100 Gems** at most on one side, and
  **300 Gems** a day sent at most.
- Gems, and curios bought with Gems, change hands only where Roblox's policies allow trading
  paid items for both guests. Wardrobe pieces stay with whoever bought them.

## 16. The Boutique's terms

Every offer says what it is before it's bought: **Permanent: yours for good**, **Timed** (how
long, and whether the clock runs only while you play), **One use** or **At once**, with the
bundle's contents listed. A Gilt purchase asks once more, with the price, before it's taken.
There are no countdowns on offers and no "was" prices. The one random thing bought with Robux (through Gems
or Gilt, since Build 85) is the Luxe Lucky Boxes: every odd shown before buying, a brainrot in every box, a
visible guarantee counter, and never sold where Roblox's policy restricts paid random items.

## Build 128–129: earning that keeps up with the guest

Measured first (playtest20): active play earns about 1.2–2.9M Gilt an hour, but a squad earned
0.3% of that (a Legendary made ~20k an hour against a Market price of ~3.28M: 160 hours to pay
back), Gilt purses were 380k for 799 Robux, and every fixed reward (Commissions 150–5,000, streak
gifts 200–2,400) was worth nothing to anyone past their first hour.

- **Squad income ×20** (`Config.Brainrots.rateScale`): every brainrot's rate, shown and paid.
- **Squad places for Gilt** (`Config.Brainrots.placePrices`): 400k, 1.2M, 3.5M, 9M, 22M, 55M; six
  more places on top of the three (and the Penthouse's three). A Gilt sink with a reason to come
  back. The server sets the price; a screen's figure is ignored.
- **Income-relative rewards** (`server/Income`, `shared/Income`): each guest's hourly earning is
  measured in five-minute spells (a quarter-weight blend, idle spells don't count) plus their
  squad. Rewards are "N hours of your own earning" with a fixed floor, so they stay worth having:
  - Gilt purses: 1, 4 and 12 hours (`Config.Income.purseHours`) or their own Amount if more. The
    figure is shown before buying and the grant never pays less than the last figure shown in 30
    minutes.
  - Commissions: 0.5 h each evening, 3 h a week, 10 h a season; all three evening ones in a day:
    1 h more (floor 1,000 scaled).
  - Streak gifts: 1, 3, 6 and 12 hours at 3, 7, 14 and 30 days (or the old figure if more).
- **Gifts for time played** (`shared/PlayGifts`): eleven a day (UTC), counted by the server in
  5-second ticks (a stall counts as one tick): Gilt at 1, 6, 15, 30 and 90 minutes (10, 20, 30,
  60, 120 minutes of earning; floors 20k–500k), 150 XP, two Squad Overtimes, three free Lucky Box
  opens (their odds shown as always). One shortcut sold only while gifts are left: "Open Every Gift
  Now" (99 Robux), which counts the day as played; each gift is still opened by hand.
- **A broken streak kept** (`Streak.restore`): a streak of two days or more that broke can be kept
  on the day it broke, for 10 + 2 × days Gems (at most 99). Gems only, today only, said plainly.

## Build 130: Ascension and the Brainrot Index (the long climb)

- **Ascension** (`shared/Ascension`, `server/Ascension`): twenty levels bought with Gilt only. Level
  n costs 5M × 2.5^(n−1) (5M, 12.5M, 31.3M, 78.1M, 195M ... about 1.8e14 for the twentieth) and
  multiplies by 1 + 0.25n: all Gilt from play (outside the ×10 boost cap; the day's soft cap rises
  by the same multiple) and the squad's rate. Nothing is reset. At 1.2–2.9M an hour, the first
  level is two to four hours of play; each level after takes about twice as long as the one before
  (the price grows 2.5×, earning only +25%), so there is always a next goal.
- **The Brainrot Index**: different brainrots held raise the squad's rate: 3 → +5%, 6 → +10%,
  10 → +15%, 15 → +25%, 22 → +35%, 30 → +50%, 40 → +70%, the whole set (54) → +100%. It
  multiplies with Ascension.
- Neither is sold for Robux. Income-relative rewards (purses, gifts, commissions) grow with both,
  because they're measured from what the guest actually earns.

## Build 131: the Gilded Wheel and the Butler

- **The Gilded Wheel** (`shared/Wheel`, `server/Wheel`): eight prizes, chances shown on each (they
  add to 100): 10 min of the guest's earning (26%, floor 20k), 200 XP (16%), 30 min (20%, floor
  50k), Squad Overtime ×2 for 10 min (12%), 1 h (10%, floor 100k), a Gilded Box opened free (8%),
  3 h (6%, floor 300k), the jackpot 12 h (2%, floor 1M). Expected value per spin ≈ 50 minutes of
  the guest's own earning. Spins: one free a day (UTC), one more a day for finishing all three
  Evening Commissions, and **Gilded Wheel Pack** (five spins, 99 Robux), sold only where Roblox allows paid
  random items (`Policy.paidRandomAllowed`); spins held are capped at 99. No prize is Gems.
- **The Butler** (199 Robux, once): the squad's tip jar emptied into the guest's Gilt every minute
  while they're in the house. It earns nothing the jar wouldn't; it only never stops at full.
  Offered on the jar-full card (once a session) and in the Boutique.

## Build 133: the tables' pay, and two kindnesses that cost no Gilt

- **The Salon tables**: a banked run paid `Scoring.giltForRun` (points ÷ 40, at most 400) at the
  payout scale, so at most 4,000 Gilt, about a twentieth of a good Steal a Luxe haul. It's now
  multiplied by `Config.Gilt.gameScale.tables` (**8**): at most 32,000 a run, through `Gilt.pay`
  (boosts and the day's soft cap apply as before). The brainrot run bonus follows the same figure.
- **Tips from the inside** (`shared/Executive.Tips`): three at most in a heist's maze, each the
  digits of one clue nobody has found, at half, 0.7 and 0.85 of its clock, only if the code isn't
  complete. Nobody is paid for a tipped clue, and the quickness bonus is unchanged: a fast team is
  paid exactly as before; a slow one can now reach the vault.
- **A second wind** in Steal a Luxe: caught twice without banking, guards and cameras take 1.6×
  as long to notice that guest until they bank. Pieces and pay are unchanged.

## Builds 139–142: the living house, the House Fund, the exact present, the lean store

All of these are in hours of the guest's **own** earning (`Income.hourly`), with a floor for a
brand-new guest, paid once by the server and shown before they're won (`Config.Living`):

- **The day's hunt** (six pieces hidden each day, UTC, in rooms chosen by the date): each piece
  **0.08 h** (floor 60 Gilt), all six **1 h** more (floor 800). A piece is found once a day; a
  friend standing near shares the find, and both are paid. At most about **1.5 h a day**.
- **The week's card** (six stamps for the prize; `LivingHouse.Stamps`): once a day each for all of
  the day's hunt found, the three Evening Commissions, three finds shared with a friend, and
  helping fill a House Fund; once a week for the Week's Commission. Its **prize is a cosmetic never
  sold** (`Wardrobe`, source `weekly`), with **3 h** of Gilt (floor 3,000). A guest who already
  owns that piece gets twice the Gilt instead.
- **The House Fund** (the whole server fills it together within the hour; target 24 + 12 per
  further guest; each thing done adds its `fundPoints`, at most three times a single deed's):
  everyone who put something in is paid **0.5 h** (floor 400) when it fills, and nobody else.
- **The spotlight brainrot** (one a week): earns **×1.25** in a squad. No other boost changes.
- **The House Rule** (one a day, for 8 minutes at half past every hour): an existing house event
  (`AdminService.startEvent`): nothing new is printed.

Together these add at most about **2 h of earning a day** and **3 h a week** for a guest who does
everything: less than the play gifts give in one long day. Nothing here is sold, and nothing here
is random.

**Build 141: the present shown is the present paid.** The calendar quotes each guest's hourly
figure once a day (`data.calendar.quote`) and pays every present that day from that quote, so the
figure on the tile is exactly the Gilt that flies to the bar, even if the guest's earning rose in
between. A quote from another day is ignored; a damaged one is mended.

**Build 142: the lean store** (`ProductConfig.Launch`, `ProductConfig.Held`, `Config.Store.hold`).
Of 75 catalogue entries, 25 are the launch list (the only ones the owner is told to make in Creator
Hub if missing). Eleven are **held back** by default and never offered or sold, even though most
already exist in Creator Hub:

| Held back | Why |
| --- | --- |
| Ballroom: Parcel Bomb, Blackout, Butterfingers | pays to make another guest's table lose |
| Ballroom: Shield | only answers paid sabotage |
| Midway Steal, Basement Push | pays to take from, or shove, another guest |
| Chronos Defiance, the three room revives | sold on a clock, the moment a run fails |
| Open Every Gift Now | sells the end of a wait for gifts that are free |

A receipt for a held-back product is still granted (a guest who paid always gets it), and credits
already held still work. Each can be turned back on, live, with `Config.Store.hold.<key> = false`.
**Still to decide (the owner's call):** Gilt bought with Robux counts on the Wealthiest boards
(since Build 108). In a game called "Become the Richest Guest", that's the one place money buys
rank. Counting only earned Gilt on the boards would make them fair; it's left as it is until the
owner decides.

## Build 143: the House Regulars (`Config.Regulars`, `shared/Regulars.luau`)

Four days in a week (UTC, Monday to Sunday) make a **regular week**; regular weeks are kept for
good. Each rung of the ladder pays once, from the server, in hours of the guest's own earning
(`Income.hours`), with a floor for a new guest:

| Regular weeks | Rung | Gilt | Floor | Piece (never sold) |
| --- | --- | --- | --- | --- |
| 1 | Regular | 2 h | 1,500 | |
| 2 | Familiar Face | 2 h | 2,000 | |
| 4 | Fixture | 3 h | 3,000 | The Brass Key (aura, Rare) |
| 8 | Pillar of the House | 4 h | 4,000 | Lamplighter (trail, Epic) |
| 13 | Part of the Furniture | 6 h | 6,000 | The Regular's Top Hat (look, Epic) |
| 26 | Keeper of the Keys | 8 h | 8,000 | Keeper of the Keys (aura, Legendary) |
| 52 | Heart of the House | 12 h | 12,000 | Heart of the House (look, Legendary) |

- **The whole ladder is 37 h of earning, over a year at the quickest** (17 h in the first
  13 weeks). That's about 0.7 h a week, less than a quarter of the week's card (3 h). It rewards
  coming back, not grinding, and is small beside what a regular already earns.
- Each rung pays once: the last rung paid is saved with the count, and a damaged record is
  mended on load. Turned off (`Config.Regulars.enabled = false`), no day is counted and no rest
  day is spent; weeks already earned stay.
- **Rest days** cost and pay no Gilt. Each regular week banks one (`restMost`, 2 at most). They
  only keep a daily streak of two or more from breaking: the streak counts up by one, as if the
  guest had come the day before. They can't be bought. This means fewer guests will need the
  streak restore for Gems; that's intended.
- **Nothing here is sold, random, or taken away.** A week away doesn't lower the count, and no
  message counts down to a loss.

## Build 144: friends across servers (`Config.FriendMail`, `Config.Circles`)

**Gifts for friends** (`server/FriendMail.luau`). They're free and nothing is sold.

| Rule | Value |
| --- | --- |
| Gifts a guest can send a day | 5 (one per friend a day) |
| Who can receive one | a Roblox friend who has been to the house (they have a mailbox) |
| What a gift pays the friend | 0.1 h of **their own** earning (floor 100 Gilt) |
| Gifts a guest can open a day | 10; any more wait for the next day, never lost |
| Mailbox | keeps the newest 30 |
| Sender's account | at least 7 days old |

- **At most 1 h of earning a day from gifts**, and only with ten friends sending. The sender pays
  nothing and gets nothing but the word that it was opened. Using alternative accounts to farm
  gifts is bounded by that daily cap and the account-age rule.
- The server checks everything: the friend is on the sender's Roblox friends list (read by the
  server from Roblox), they play here, it's the first gift to them today, and there's one left.

**The Circle's week together** (`CircleService.goal`): a goal the members fill between them,
from any server (the Circle's record is shared by every server).

| Points for a Circle | Each |
| --- | --- |
| A piece of the day's hunt | 2 |
| A stamp on the week's card | 5 |
| A House Fund filled with you in it | 5 |
| The first visit of a day | 3 |
| The Nightly, a ranked Library win, a Ballroom evening | as before |

- **The goal** is 60 points for each member who has put in at least 10 this week, with two such
  members at the least. A quiet member doesn't raise it, and nobody fills it alone.
- **When it fills**, each member who put in their 10 is paid **1 h** of their own earning (floor
  1,000), once a week, by the server they're in. Members who didn't put in their share aren't
  paid.
- The competitive Circle board (the five best members' points) is unchanged; these points count
  there too.

## Build 145: the first Gilt's safety net (`WelcomeGift.FIRST_GILT_SECONDS`)

- If the welcome gift's starter hour is still in its jar 45 s after the gift was chosen, on a
  first visit, the house collects it for the guest.
- It's the jar's own Gilt (the hour from Build 123, plus the seconds since). Nothing new is minted
  and nothing else changes.
- It's booked as `Brainrots (first Gilt)` rather than `Brainrots`, so the economy events and the
  first-Gilt timing can tell the two apart.

## Build 146: the real brainrots (`shared/Roster.luau`)

- No number changed. The thirteen brainrots that took real names kept their ids, rarities, hourly
  rates, abilities, sell values and how they're had; only names, lines, glyphs and figures moved.
  `Roster.REAL = false` puts those back too.
- The welcome gift is the same three ids at the same rate. It now comes after a three-card
  introduction, so a new guest's "Seconds to first Gilt" (Build 145) includes their reading time:
  compare it before and after Build 146 with that in mind. The safety net still counts its 45 s
  from the moment the gift is chosen.
