# Become The Richest Guest: the heist transformation

The plan for turning the Maison into one connected game with Steal a Luxe at its centre, written
before any code changed, as the brief asked. Sections 1 to 10 answer the brief's "required output";
section 11 is the commercial strategy (brief §16). Everything in the audit was read from the code
at Build 148, not assumed.

Testing so far is automated only (server suites, the client suite on phone, tablet and desktop).
Nothing here has been watched with real new players yet, and nothing here is a revenue promise.

---

## 1. Audit of the game as it stands (Build 148)

### What a new player meets, in order

| When | What happens today | Problem |
| --- | --- | --- |
| 0 s | Cinematic opening (skippable), then the Home Screen: WELCOME TO, the title, the tagline, Gilt / Gems / Level chips, PLAY, Shop / How to play / Leaderboard, a "Now showing" caption describing rooms, a live ticker | Many things to read; no single promise; Gems and level shown to someone who has neither |
| Play | WELCOME banner, then the Concierge speaks: "A minute of how the house works, and then a gift." | Says there is a lesson coming |
| ~5 s | Three "How the Maison works" cards (Fortune, Gilt, brainrots) | Reading before playing |
| ~30 s | The welcome gift: choose a brainrot | A reward before anything was done |
| ~45 s | "Collect your first Gilt" from its tip jar | Passive income explained before the active game |
| ~60 s+ | First goal: Steal a Luxe, Take me there | The main game arrives after a minute of setup |

The HUD at that point has around fifteen elements: Gilt, Gems, season currency, level chip,
PLAY / SHOP / MENU, a dock of five keys, the events strip, the next-gift timer, the hunt counter,
HOUSE TOUR, FRIEND BOOST and the goal card.

### Systems (what exists and works, by automated test)

- **The Maison**: the hub, built by the server at start (about 6,500 parts, 159 lights), redecorated
  in Build 148.
- **Steal a Luxe** (`server/Attractions/Luxe.luau`, `shared/Luxe.luau`), the strongest asset:
  - 8 wings and 46 pieces in 7 rarity tiers (Common to Limited);
  - 3 ways out (car, garage van +5%, roof helicopter +10%);
  - guards with sight and suspicion, cameras, Alert and Lockdown, sleepers who wake;
  - a Featured Piece (×2, rotating), wing sets (collection), Luxe ranks;
  - three random side jobs per entry;
  - upgrades (bag 3→10, quiet shoes, banker's cut) and Stride from treadmills;
  - a second wind after repeated catches.

  What it lacks:
  - **a run with a beginning and an end** (it's an open sandbox: walk in, lift, bank, repeat);
  - **a chosen objective** (the three side jobs are random and optional);
  - **a results screen** (a banked haul is a 4.5-second banner and toasts);
  - **variety between visits** (only the Featured Piece and the side jobs change);
  - **any first-run guidance inside the residence**.
- **Brainrots**: 54 in the collection (13 real Italian-brainrot names), squad of 3 (+3 paid, more
  for Gilt), tip jar, AFK earning (20% for up to 12 h), stars, 13 mutations, Brainrot Index.
- **Suite**: private, furnishable, themes, visit permissions, trophies from every game.
- **Vault**: collection vitrines, eight featured curios, visibility setting.
- **Other attractions**: Maison Basement (32-stage obby), the Executive Suite (hourly heist for up
  to 20), the Grand Ballroom (dance floor, trivia, Runway, Daily Arena, Flex Studio, Exchange,
  Hall of Fame, Lights Out), the Grand Auction, Luxury Island, the Grand Prix, the Salon's sorting
  tables, the Nightly, Tête-à-Tête.
- **Progression**: levels 1–100, ten wealth ranks, Ascension (20), Prestige laurels (10), Standing,
  ~150 badges, House Trophies, the Ledger, Commissions.
- **Live ops**: play-gift ladder, daily calendar / Christmas calendar, Gilded Wheel, Hourly Drop,
  Hot Spot, Showtime, weekly themes with House Rules and hunts, Regulars with rest days, holidays,
  owner events, Admin/Mega Abuse.
- **Social**: Friend Booster, Circles, friend gifts, trades, invites, rivals, Wealthiest boards,
  Hall of Fame.
- **Analytics**: an 8-step onboarding funnel (`server/Analytics.luau`) built around the gift and
  the brainrot, plus first-Gilt timing. It does not measure the heist.

### Monetization as it stands

About 45 products (`shared/ProductConfig.luau`). Cosmetic and fair: Gem Shop wearables, Boutique
looks, Suite pieces, spectacles, Salutes, Terrace treats, liveries, the Private Garage (a look
only). Against the brief:

- **Power that shows on the boards**:
  - Double Gilt (×2 for good);
  - the Gold Key (+20%);
  - the Brainrot Penthouse;
  - Brainrot Feast;
  - Golden Hour for Everyone;
  - and the Wealthiest boards count Gilt and Gems bought with Robux (Build 108).
- **Paid random**: Luxe Lucky Boxes opened with Gems, and the Gilded Wheel spin pack. Both show
  their odds and are offered only where Roblox's policy allows, but the brief rules paid random out.
- **Second chances sold inside competitive play**: revives, Chronos Defiance, Freeze the Guards,
  Basement Skip a Stage.

### Honest verdict

The world and the systems are rich and they work. The game's trouble is shape, not content:
- the central activity is not obvious;
- the first minute teaches instead of plays;
- the heist has no run, objective or payoff screen;
- forty systems compete for the same screen.

That matches the tester's report ("I joined and had no clue what to do").

---

## 2. Keep, change, postpone

| Keep as it is | Change | Postpone |
| --- | --- | --- |
| The Maison, its rooms and look | Home Screen: one promise, PLAY NOW | New heist locations |
| Steal a Luxe's residence, guards, pieces, exits, upgrades | First session: heist first, gift after the first haul | Crew heists (needs the contract system first) |
| Brainrots, squad, tip jar, AFK | Concierge: one short greeting | Subscriptions (needs Creator Hub setup and a stable core) |
| Suite, Vault, trophies | One unmistakable "YOUR FIRST HEIST" marker | Auction changes |
| Basement, Executive, Ballroom, Prix, Island, Auction | New guest HUD trimmed until the first heist | Island and Prix events |
| Badge Book, levels, ranks, Ascension, Prestige | The heist: an objective, progress, a way-out marker | More Ballroom games |
| Weekly themes, holidays, Regulars, rest days | A results screen: CLAIM YOUR FORTUNE | |
| Friend Booster, Circles, trades | Contracts: Quick Score, Featured Heist, Grand Score | |
| The fair rules: odds shown, no fake timers | The funnel: measure the heist, not the gift | |
| | Boards rank play-earned wealth (owner decision, §11) | |
| | Retire paid random (owner decision, §11) | |

Nothing is deleted. Every system stays reachable; some just wait their turn on a new player's
screen.

---

## 3. The first-time player flow

| Time | The player sees | Built from |
| --- | --- | --- |
| 0–10 s | Home Screen: **YOUR FIRST FORTUNE STARTS HERE.** The title. "Enter the Maison, steal incredible treasures, and build your fortune." **PLAY NOW**. The house behind it. Nothing else. | `UI/Title` (improved, not replaced) |
| 10–20 s | They land in the Foyer. WELCOME and their name. The Concierge, once: "Welcome to the Maison! Your fortune is waiting. Your first heist is ready." | `UI/Welcome`, `Staff/Concierge` |
| 20–40 s | One point of attention: a gold beacon over the Luxe Lounge door, YOUR FIRST HEIST · STEAL A LUXE, gold chevrons on the floor, an edge arrow when it's out of view. The goal card says the same with Take me there. HUD: Gilt, rank, the goal, Menu. | `World/ConciergeGuide` retargeted, `UI/Objective`, `UI/Hud` |
| 40 s–2 min | Inside the residence: "Lift 3 treasures, then get to the getaway car". A gold marker on the nearest piece; the bag counts 1/3, 2/3, 3/3; then the marker moves to the car. Guards sleep until the first lift (as today). | `UI/LuxeHud`, `World/Waypoint` |
| Bank | **CLAIM YOUR FORTUNE**: Gilt counting up, each piece in its rarity colour, objectives done, records, new finds, the next milestone. Claim sends the coins into the Gilt bar. | new `UI/HaulResults` |
| After | The house's gift, now a reward: "A gift for your first haul: choose your first brainrot. It earns Gilt while you're away." Then the HUD unfolds and the goal card shows one next goal (another heist, a bigger bag). | `WelcomeGift` moved, `UI/FirstSteps` |

Progressive disclosure:
- **Gems** appear only in the shop, or once a guest has some.
- **The season's currency** appears only while its season is on.
- **The dock, events strip, hunt counter, gift timer, House Tour and Friend Boost** appear after
  the first heist, or after five minutes whatever happens.

---

## 4. The Steal a Luxe loop

**CHOOSE → ENTER → COLLECT → OBJECTIVE → ESCAPE → CLAIM → UPGRADE → CHOOSE AGAIN.**

1. **Choose.** A contract board at the Luxe Lounge's arch and on the Play menu. A brand-new player
   sees only "Your first heist". After that, three cards: Quick Score, Featured Heist, Grand Score.
   Each card shows:
   - the wing(s) it uses;
   - its challenge (one to three stars);
   - the objective;
   - the reward preview;
   - its modifier.
2. **Enter.** The arrival is already in the courtyard facing the front door; the first lift is
   within about 15 seconds' walk (the Garden Hall).
3. **Collect.** Pieces already have tiers, colours, glyphs and values. The lift moment names the
   piece in its rarity colour (exists). Add a running "carried value" that counts up on the HUD.
4. **Objective and escape.** One primary objective on the HUD with progress (e.g. 2/3), the way
   out marked once it's met, and a bonus objective beneath it.
5. **Claim.** The results screen (§3). A caught run keeps its completed-objective pay and shows
   "Caught: you kept X for what you did".
6. **Upgrade.** The results screen's last line is the next thing worth saving for: a bigger bag,
   quiet shoes, the next Luxe rank, a Suite theme.
7. **Choose again.** "Next heist" on the results screen opens the board.

---

## 5. Replayability: contracts and variety

A **contract** = location + objective + loot theme + one modifier + one optional bonus. Built as data
(`shared/Contracts.luau`), checked by tests, so new combinations are content, not code.

| Ingredient | Options (all from existing systems) |
| --- | --- |
| Location | Garden Hall + Long Gallery; Drop Room; Garage; Strongroom; Library + Master Bedroom |
| Objective | Quick Score (bank any 3); Gallery Collection (bank N pieces of one theme); Featured Relic (bank the named piece); Treasure Trail (lift in 3 named rooms in order); Grand Display (bank pieces worth X in one trip) |
| Loot theme | jewellery, art, streetwear, cars, books (each piece already has a wing and a look) |
| Modifier (one) | Spotlight (the theme's pieces glow, worth +25%); Quiet Night (guards slower, pay ×0.8); Double Alarm (cameras sharper, pay ×1.3); Moving Exhibit (the featured piece changes wing at half time); Light Bag (bag −2, pay ×1.25) |
| Bonus | unseen, the van or helicopter out, a sleeper never woken |

Rules:
- three contracts on the board, rotating every 20 minutes by the server's clock (the same in every
  server, like the Hot Spot);
- never the same objective + modifier + theme as the guest's last run;
- pay scales with stars (★ ×1, ★★ ×1.6, ★★★ ×2.5);
- a Quick Score always stays on the board for short sessions.

---

## 6. Progression and economy

| Horizon | Goals | Existing pieces used |
| --- | --- | --- |
| A session | complete a heist, a new piece, a contract, a personal best | contracts, results, Luxe collection |
| A few sessions | a wing set, a bag upgrade, a Suite theme, a new wealth rank, Island Key | wing sets, upgrades, Showcase themes, Fortune ranks |
| Long term | top of the boards, the full collection and Brainrot Index, Prestige laurels, Ascension | boards, Index, Prestige, Ascension |

- **Gilt** stays the one gameplay currency. Gems show only in the shop or once owned; the season's
  currency only in season.
- **Spendable Gilt** (purse), **Fortune** (net worth, already includes the Estate that never goes
  down, and Suite / wardrobe at their price, so cosmetic spending never lowers it) and **rank** are
  already distinct. The results screen and Fortune panel will say which is which in one line each.
- **Boards that can't be bought** (owner decision, see §11): rank a "play-earned" Fortune that
  leaves out Gilt and Gems bought with Robux.

---

## 7. UI hierarchy

**In the Maison (new guest, before the first heist)**: Gilt, rank, the one goal card, Menu.
**In the Maison (everyone else)**: the above + PLAY, SHOP, the dock, the events strip, the
gift timer, the hunt counter, House Tour, Friend Boost. Unchanged positions.
**In a heist**: the objective and its progress, carried value, the bag, the way-out marker, the
alarm state; Leave and Upgrades keys. Nothing else (the house HUD already hides in attractions).
**Notices**: one at a time (Build 148), never over the objective.

---

## 8. Roadmap

| Phase | Build | Contents | Done when |
| --- | --- | --- | --- |
| 1 Clarity | 149 (built) | Home promise and PLAY NOW; one-line greeting; YOUR FIRST HEIST marker; trimmed new-guest HUD; heist-first order, gift after the first haul; the heist funnel | a new guest is in the residence within ~40 s in the automated walk-through, on all 3 devices |
| 2 First heist | 149 (built) | objective + progress + way-out marker; CLAIM YOUR FORTUNE results; the caught card (what the side jobs kept); next goal | the first run reads start to finish without a word of tutorial |
| 3 Variety | 151 | contracts (3 on the board), objectives, themes, modifiers, bonus, anti-repeat | no two consecutive runs alike; rewards ∝ stars |
| 4 Progression | 152 | results → Suite / Vault goals; collection milestones with cosmetic rewards; rank explained | each horizon has a visible goal on screen |
| 5 Social | 153 | Suite visits from the board; crew contracts (friends enter together, shared bonus) | a friend can join a heist in two taps |
| 6 Live ops + store | 154+ | event contracts, monthly Suite collections, subscription, fair-store changes (§11) | measured against retention, not only revenue |

A phase starts when the one before it passes its tests and, from Phase 2 on, has been watched with
at least a handful of real new players. Phases 1 and 2 were built together in Build 149, because a
heist-first start needs the heist's objective and results to make sense. Neither has been watched
with real players yet: that's the next step, before Phase 3.

---

## 9. Testing and analytics

**The heist funnel** (replaces the gift funnel; Roblox Creator Hub → Analytics → Funnels):
1. Player joined
2. Play Now pressed
3. Spawned in the lobby
4. Greeted by the Concierge
5. First heist marker reached
6. First heist entered
7. First treasure lifted
8. First heist completed (banked)
9. First reward claimed
10. Second heist started
11. Collection or Suite opened

Day 1, 7 and 30 returns come from Creator Analytics' retention. A custom event, "Heist completed",
carries the run's contract, stars, length and pay, which gives the repeat-heist rate and the run
length.

**Watching players:** five to ten first-time players, unprompted, screen recorded. Where they
stop is the next fix. With a small player count, observation beats A/B tests; Roblox's
experiments are for when there are enough players to compare.

**Automated:** every phase keeps the full server suites and the client suite on three devices
green, with new checks for each step of the flow.

---

## 10. Risks and dependencies

- **Live funnel names**: Roblox keeps onboarding funnel steps by number; renaming them splits the
  history. The heist funnel starts fresh and the old one's data stays in Creator Hub.
- **Saved data**: new fields (contract history, first-heist flags) are added with defaults; nothing
  existing is renamed. Older guests never see the new-guest flow.
- **The gift moves**: guests mid-way through the old flow (gift offered, not chosen) still see it.
- **Pacing in Studio**: walking distances and guard behaviour were tuned in tests and renders, not
  felt with hands. Phase 2 needs a Studio playthrough on a phone.
- **Store changes** touch things people bought: anything sold stays honoured for its owners.
- **Subscriptions** need a Creator Hub subscription id; the payout share for subscriptions bought
  in Robux isn't published in the docs found (see §11).
- **One developer**: the roadmap is sized for small, testable builds, not a big-bang release.

---

## 11. Commercial strategy (brief §16)

### A. Revenue architecture

| Line | Today | Plan |
| --- | --- | --- |
| Permanent cosmetics | Boutique looks, Gem Shop companions / auras / titles / trails / felts, Suite pieces and themes, nameplate frames, victory flourishes | Add **Vault presentation themes** and **celebration effects for the results screen**; keep every price on the card |
| Emotes and animations | Gestures need uploaded animation assets (none invented) | Owner uploads; the Wardrobe already offers them once Config has the ids |
| Convenience | VIP Velocity (house only), the Butler (auto-collect) | Keep: neither touches a game result |
| Power | Double Gilt, Gold Key +20%, Brainrot Penthouse, Feast, Golden Hour for Everyone | **Owner decision**: stop selling to new buyers or keep, but in either case rank boards on play-earned wealth so they can't be bought; owners keep what they bought |
| Paid random | Lucky Boxes for Gems, Gilded Wheel pack | **Retire both from Robux and Gems** (boxes stay for Gilt; the free daily spin stays) |
| Second chances | revives, Chronos, Freeze the Guards, Skip a Stage | Keep only where they don't change a ranked result (they don't touch boards today); review in Phase 3 |
| Subscription | none | **The Maison Membership** (monthly): a new Suite decoration collection each month kept for good, a member nameplate frame and title, a monthly cosmetic gift. No Gilt, no power. Benefits listed before purchase; cancelling keeps what was received |
| Developer products | Gem packs, spectacles, treats | Add cosmetic **bundles** (a Suite theme + matching outfit) at clear prices |

### B–D. Premium identity, collections, the Suite

- Price ladder for cosmetics: about 49, 99, 199, 499 and 999 Robux, so there's something
  attractive at every level. Free players earn Suite themes, outfits and trophies by playing:
  the game is complete without paying.
- Collections: wing sets and the Brainrot Index exist. Add milestones (25 / 50 / 75 / 100 % of each
  family) that pay a **cosmetic** (a nameplate frame, a Vault plinth, a Suite piece), shown on the
  Vault. Rarity never comes from a paid random draw.
- The Suite: themes exist. Add lighting styles, display cases for heist pieces, and the
  results screen's "show it in your Suite" link; friends can visit from the Leaderboard and the
  Circle panel.

### E. Revenue analytics

| Metric | Where |
| --- | --- |
| DAU, new users, D1 / D7 / D30, session length | Creator Analytics (built in) |
| Payer conversion, ARPPU, ARPDAU, revenue by product, subscription cancellations | Creator Analytics → Monetization ([docs](https://create.roblox.com/docs/production/analytics/monetization)) |
| First-heist completion, repeat-heist rate | the heist funnel and "Heist completed" events (§9) |
| Refunds and purchase complaints | the in-game purchase-issue report (Phase 6) logged as a custom event, plus Roblox support tickets |

Every store experiment is read against D1 / D7 and session length as well as revenue.

### F. Financial scenarios (hypothetical, per month)

These are **models built on stated assumptions, not forecasts**. Nothing here is expected or
guaranteed income.

Facts used:
- creators keep **70%** of the Robux spent on game passes and developer products
  ([Roblox docs](https://create.roblox.com/docs/monetize-experiences));
- the standard DevEx rate is **$0.0038 per earned Robux**
  ([Roblox docs](https://create.roblox.com/docs/production/monetization/developer-exchange)).
  The U.S. 18+ rate of $0.0054 doesn't apply to a game made for all ages.

Payer benchmarks:
- GameAnalytics' latest summary found **3.8%** of Roblox players spent anything over a year, and the
  median payer spent **$0.81 a year** ([GameDevReports summary](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox));
- Newzoo puts daily DAU-to-purchase conversion near **1.25%**
  ([GameDevReports on Newzoo](https://gamedevreports.substack.com/p/newzoo-roblox-as-a-platform-in-2025)).

| Assumption | Conservative | Moderate | Ambitious |
| --- | --- | --- | --- |
| Monthly active players (MAU) | 20,000 | 150,000 | 1,000,000 |
| Daily active players (DAU) | 1,500 | 15,000 | 120,000 |
| Paying users in the month (% of MAU) | 1.0% (200) | 1.5% (2,250) | 2.5% (25,000) |
| Average Robux per paying user per month | 300 | 450 | 600 |
| Robux spent | 60,000 | 1,012,500 | 15,000,000 |
| After Roblox's 30% fee (70%) | 42,000 | 708,750 | 10,500,000 |
| DevEx at $0.0038 | $160 | $2,693 | $39,900 |
| Development and operating costs (assumed) | $50 | $500 | $5,000 |
| **Net proceeds** | **≈ $110** | **≈ $2,190** | **≈ $34,900** |

- **Costs** are placeholders for the owner to replace: tools at the low end; an artist's
  commissions and small marketing tests in the middle; part-time art, moderation and ads at the top.
- **Not modelled**: Roblox's engagement payouts (Creator Rewards), subscription income (its
  payout for Robux-paid subscriptions isn't published in the docs found), taxes, and the DevEx
  30,000-Robux minimum and eligibility rules.
- **What the table says**: revenue is driven far more by the number of returning players than by
  prices. That's why Phases 1–3 come before Phase 6.

### G. Growth order

1. First session (Phases 1–2).
2. Organic discovery: real in-game thumbnails from the Shot Kit, an icon test.
3. Sharing: the results screen's moment, Flex reels, invites.
4. Repeat visits: contracts rotating, weekly themes, Regulars.
5. A steady small update each week or two: a contract set, a Suite theme, an event.
6. Optional purchases, measured.
7. Paid ads only once D1 and D7 hold up. Ads never paper over weak retention.

### H. Success standard

A returning audience that grows week on week, D1 and D7 improving with each phase, players
finishing and repeating heists, store items bought by people who also come back, and no
complaints about fairness or surprises at checkout.

---

## 12. The pivot: Steal a Luxe as a "steal" game (Build 150)

The owner's call after Build 149: the house isn't working as it is, so Steal a Luxe becomes the
main idea of the game, built on how the genre's biggest games work. What was taken from the genre
is mechanics only. The theme, the pieces, the names and the look are the Maison's own.

**What the genre does** (from public guides, not from playing):
- Players buy units off a conveyor with in-game cash, put them in their own base, and each unit
  earns cash per second.
- Others can walk into an unlocked base and carry a unit away, slowed. Its owner can hit them to
  send it back.
- Bases lock for a short time and can be re-locked.
- Rebirths reset progress for a permanent multiplier.
- Steal an Egg runs the same loop with eggs that hatch into earners, guarded zones, and fusing.

**What Build 150 built (the Luxe Row):**
- Twelve vaults round a red-carpet runway.
- Luxe pieces to buy as they pass, with the odds always on show.
- Income every second, a till and a collect pad.
- Stealing with a carry and a tag; a lock plate.
- Rival collectors in every vault nobody holds, so a quiet server still has something to steal.
- Plinth upgrades and selling.
- The guarded Residence as the place to win rarer pieces.
- Ascension stays as the rebirth.

**Where it deliberately differs, for a young audience:**
- A vault can only be stolen from while its owner is in the Row to defend it.
- A first visit's vault is safe for three minutes.
- Nothing on the Row is sold for Robux. No paid random items, no paid locks, no paid steals.

**What's still to decide or test:**
- Live feel (carry speed, tag reach, lock length, runway pace).
- Whether servers need more than twelve vaults.
- Whether the house's other games should stay or be moved behind the Row.
- How Ascension should count Row progress.

These need real players. Nothing here is a revenue or retention promise.

