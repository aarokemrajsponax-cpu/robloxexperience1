# Maison Noir — Roblox Edition

*A table covered in expensive things, and somewhere to put all of it.*
development of AJKR

This repository is the whole experience. Rojo syncs it into Roblox Studio; nothing is built
by hand in Studio. The house is built by the server when it starts. The game page, the
questionnaire and the switches to flip are in `LAUNCH.md`; getting the word out (icon,
thumbnails, videos, posts, ads) is in `MARKETING.md`, with the pictures in `marketing/`.

## Connecting to Studio (each session)

1. Open the project folder (the one with `rojo.exe` and `src`), click the address bar, type
   `powershell`, press **Enter**.
2. Paste this and press **Enter**:
   ```powershell
   irm https://raw.githubusercontent.com/aarokemrajsponax-cpu/robloxexperience1/claude/nice-brown-a88p9r/play.ps1 | iex
   ```
3. In Studio: the **Rojo** button → **Connect** → **Accept**.

Leave that window open. Every change pushed to the branch reaches Studio within seconds.

## What's in Delivery 1 — the dream slice

- **The Street** at night: wet stone and puddles, the narrow black townhouse, lamps, the brass
  plaque, a city skyline in the haze, and falling season weather (leaves in Harvest Nights).
- **The Grand Foyer**: black-and-bone marble, the brass chandelier, the grand piano, the
  Concierge's lectern, the Tonight board, the Wall of Names and the Livre d'Or, four room
  doors (only the Salon opens; the Midnight Room is roped), and the Grand Stair and the
  Boutique, both roped off.
- **The Concierge**: greets you, offers a first-time guest **the tour** (below), turns to look at
  you, answers when spoken to in a glass dialogue panel.
- **The tour** (the house's tutorial): a first-time guest is offered it on arrival, and anyone can
  ask for it later (press **E** at the Concierge → **Show me the house**). The Concierge walks you
  round the whole house: the Salon and the four rooms, Tonight's board, the Livre d'Or and
  Circles, the Vault, the Boutique
  (Gilt, the Wardrobe, the Ledger), then up the Grand Stair to the Library, the Ballroom and
  Lights Out, the Terrace and your Suite. At each stop the Concierge turns and explains it on a
  card (**Next / Back / End the tour**, sixteen in all) with a gold pin over the thing it means;
  between stops a gold line from you shows the way, and the Concierge waits if you fall behind.
  The last card offers to take you to a table. The guide is your own, drawn only on your screen
  (the house's Concierge is hidden from you meanwhile and stays at the lectern for everyone
  else), so any number of guests can take the tour at once. It walks a fixed route
  (`Layout.Tour`) at `Config.Tour.speed` and passes through nothing solid, so it can't get stuck.
  **The Doorman** says "Evening." as you reach the door.
- **The Salon**: burgundy velvet, bookshelves, a fire, and **six working tables**. It has the
  composed table camera, the dealt 3D pieces, drag *or* tap to sort, the gold guide trail,
  the climbing chime, the brass odometer counter and multiplier dial, the gilded round card,
  the round summary with a stamped hallmark, and banking to the board.
- **The engine underneath**: seeded deals decided by the server, every filing checked by the
  server, server scoring and grades, fair-play checks, saved profiles (session-locked with
  ProfileStore), settings saved to your profile, Gilt, Nights attended, the Register, one
  config module overlaid live by Roblox Configs, and the first-evening analytics funnel.
- **Intro, title, How to play, Settings, Leaderboard**: all in smoked glass with gold hairlines.

## What's in Delivery 2 — the four rooms and the Nightly

- **All four rooms** off the Foyer, each with six tables and its own look:
  - **The Velvet Room**: deep green walls, lamps on long cords, smoked mirrors, and a tall case
    clock whose hands keep your own time. The clock waits for your first lift.
  - **The Obsidian Room**: black stone, one hard key light over each table, gold only on the edges.
    Every case is open and lookalikes are dealt together.
  - **The Midnight Room**: ink blue, one small lamp per table, the city through a round window.
    Nothing is named and nothing is pointed out. Roped off until you reach round IV in Obsidian;
    then the Concierge tells you, and the door opens for you alone.
- **Timed rooms**: a slim brass rail on the table drains with the clock, turns amber in the last
  ten seconds, and freezes while a panel is open (never in the Nightly).
- **The Nightly**: one table for everyone on Roblox, every night at 00:00 UTC. The same five rounds
  and the same pieces for everyone, rules by weekday (Midnight Fridays). **Tonight's table** is a
  second prompt (F) on every chair in the Velvet, Obsidian and Midnight Rooms, never the Salon (the
  Salon has no clock, ever); the Tonight key seats you at one of those tables. The header says
  whose rules it plays by ("Tonight's table · The Velvet Room"). One scored attempt a night, unlimited rehearsals after, and leaving
  early still counts. The **Nightly card** shows the date, the rules, your score, your grade, five
  round hallmarks, your place among your connections and your percentile, with **Share** (Roblox
  capture sharing with launch data) and **Invite** (a friend lands straight at tonight's table).
- **The Tonight board** in the Foyer: tonight's rules, how many guests have sat it, the top five,
  and the Salon's week. The **Leaderboard** now has Tonight plus every room, this week and all time.
- **The Concierge** asks which room and walks you to any of them (Midnight once earned), and tells
  returning guests "Tonight's table is laid." when they haven't sat it yet.

## What's in Delivery 3 — the Club Floor and the Library

- **The Grand Stair** opens to the **Club Floor**: a gallery hall with portraits, a chandelier and
  benches, the **Library** door on the left and the (still closed) **Ballroom** doors on the right.
- **The Library**: dark shelves to the ceiling, a rolling ladder, green reading lamps, and two
  long tables for **Tête-à-Tête**. Two guests sit at opposite ends; the same pieces are dealt to
  both felts; first to three hands takes the table.
  - Hands grow from 14 to 26 pieces and 4 to 6 open cases, with more lookalikes each hand.
  - **Parcels**: three in a row into one case (up to three per run), and a streak of 6, 10 and
    15, each send a sealed parcel of lookalikes across the table. It burns on a two-second fuse
    in your near corner, then spills onto your felt. Your own parcels cancel the ones waiting
    for you first.
  - A wrong case costs a **fumble**: your hand can't lift for 0.8 seconds.
  - Each hand is capped at 60 seconds (the brass rail drains); at the cap, fewer pieces left wins,
    then accuracy, then whoever filed last earlier.
  - You see your rival's felt at the far end of the table, their pieces going into their cases,
    and the brass counters show pieces left. The dial shows hands won.
  - **Ratings** (Glicko-2), **Marks** from Brass to Onyx shown after five placement evenings, and
    **Terms** by the quarter. Ranked needs the Member standing and an account three days old;
    everything else is friendly.
  - Waiting alone for 25 seconds, the Concierge offers a **Stand-in**: a hollow figure fitted to
    your rating. Clearly marked, never ranked.
  - Leaving mid-evening hands the table to the other guest. **Another** asks your rival for a
    rematch.
  - **The queue**: guests waiting alone at different tables are paired by rating (±100,
    widening by 50 every 5 seconds up to ±400); the later guest is shown across to the other
    table. Ranked guests with nobody near their level play friendly once the window is wide.
  - **Invite to the Library**: from the Concierge ("The Library" → "Invite a friend") or the
    "Invite a friend" key while you wait. Your chair is kept for two minutes; the friend lands
    in the Library and is seated opposite you. Invited evenings are friendly.
  - **A dropped connection** holds the chair for 20 seconds and pauses the hand; back in time,
    the guest is seated again with the felt as they left it. Otherwise it's a forfeit.
  - Ranked evenings are written as a loss the moment they start and corrected at the end, so
    leaving can never dodge a result.
  - The **Leaderboard** has a Library tab with ratings.
- **Rivals**: once a week the house picks you a rival from your Roblox connections who play
  here, closest to you in the Library (or whoever was here most recently), or else someone you
  played recently. A small brass plate on your table's rim carries their name and one fact
  (*"40 points ahead of you on tonight's table."*). Pass them and the plate turns, gold side up.

## What's in Delivery 4 — the Ballroom and Lights Out

- **The Ballroom**, through the tall doors on the right of the Club hall: a black-and-gold hall
  with a marble floor, mirrors, drapes and a great chandelier. **Twenty tables in a ring**, each
  under its own lamp on a long cord, each with a brass **dumbwaiter** that sends the pieces up.
  **The Gallery** runs above the entrance (a stair along the west wall), with benches for
  watching. The evening's board on the Gallery's front says what's happening.
- **Lights Out** (Appendix H3):
  - Sit in any chair and the evening **gathers for 30 seconds**; then **Stand-ins** fill every
    empty chair (hollow figures, paced across a range of skill). Twenty lamps, always.
  - The same six pieces open every felt; then the dumbwaiters send **the same piece to every
    felt** every 1.6 seconds, 0.1 s quicker every 20 seconds down to 0.6 s. Lookalikes grow from
    35% to 75%. Five cases, the sixth at 1:00. **Closing Time** at 5:00 tightens to 0.35 s.
  - A felt holds **sixteen**. Go over and your lamp flickers (the brass rail counts three
    seconds); get back under or **your lamp goes out** and the room grows a little darker.
  - **Parcels** as in the Library (at most four per run) go where your tab points: four brass
    tabs, **Random · Rivals · Leader · Nearly out** (Tab key, or the shoulder buttons).
  - **Keys**: a lamp that goes out within five seconds of your parcel landing gives you a Key
    and every Key it held. Keys make your parcels heavier (+25% at 2, up to +100% at 16), and
    the Key leader's lamp glints for everyone.
  - **Out?** A card offers **Watch from the Gallery**, **Next evening** (stay in your chair) or
    Leave. Guests standing in the Ballroom get **Next evening**, **Watch** (the camera drifts
    between the tables still lit) and **Invite** (a friend lands in the Gallery).
  - **The last lamp**: the whole Ballroom goes dark except the winner's lamp, every camera finds
    it from the Gallery, and the Concierge says *"The last lamp in the house is yours."*
  - With no real guest still lit, the evening ends at once and the next one gathers: fast
    re-entry first.
  - **Records** (Last Lamps, top-five finishes, Keys) and the **weekly board** (Soirée points:
    100 · 70 · 55 · 45 · 40 · 25 · 10 · 0, +8 per Key) count only evenings with at least eight
    real guests. Gilt is paid every evening.
  - **Live results from every server** on the Tonight board and in the leaderboard:
    *"Table 12 kept the last lamp with nine Keys."*

## What's in Delivery 5 — the Boutique and the money

Robux buys style, never score. Nothing sold changes a deal, a clock, a guide, a rating, a Mark,
a Nightly attempt or a Mythic's odds.

- **The Boutique**, through open glass doors in the Foyer's back wall: mirror panels, glass
  counters lit from within, **the Tailor** behind the long counter (speak to them, or ring the
  bell), a **dress form** wearing the week's featured piece, **the Tailor's mirror** (your
  Wardrobe) and **the Ledger** open on a lectern.
- **The shelves**: six pieces a day and two featured each week (the same everywhere, turning at
  midnight UTC), the season's collection (a table style, a trail and a look, only in its
  season), the house's own pieces for **Gilt**, **the Gold Key**, the Leather-Bound Ledger and,
  in a guest's first week only, **the Introduction**.
- **What you can wear**: table styles (your felt and rims, at any table), lamp styles,
  guide-trail colours, nameplate frames (every guest now has an engraved nameplate, with their
  Mark after five ranked evenings), round-card backs, victory flourishes (a Library win, the last
  lamp), chimes, gestures (G or D-pad up) and house looks. Chimes, gestures and looks are only
  sold once their sound, animation or clothing is set in `Config.Assets`.
- **Gifts**: anything on the shelves can be bought for another guest in the house; the
  Concierge hands it over as a wrapped box. If they've left, the buyer keeps it as credit.
- **Receipts are idempotent**: a purchase is written into the profile, the profile is saved,
  and only then is Roblox told it was granted. A retried receipt never grants twice. One
  developer product per price tier; the server keeps the guest's choice with their profile and
  logs the item. A purchase with no choice on file becomes Boutique credit.
- **Prices are always read live** from Roblox (`MarketplaceService`), never written in text.
- **The Gold Key** (a pass): the gold-edged nameplate, three looks, the chair and table trim,
  and +20% on all Gilt.
- **The Ledger**: fifty pages a Term, 1,000 points a page, turned by everything you play
  (3 a filing, 300 for the Nightly, 150 a Library evening +100 a win, 150 a Ballroom evening
  +10 a place above 11th). The free row pays Gilt and a cosmetic every fifth page, and the Term's
  gesture on page 50; the Leather-Bound row adds two pieces a page and the signature look.
  Bought late, it grants every page already reached. At these numbers a steady guest (30
  minutes, four nights a week) finishes around week 8; tune `Ledger.points.filing` live.
- **Settings** now open the Wardrobe and the Ledger too, and the Club settings are live: show
  my Mark, the Ballroom's default parcel tab, rival updates, and offering a Stand-in.
- Lights Out now pays Gilt as Appendix I1: 20 + 4 × (21 − your place).

## What's in Delivery 6 — the Register, the Vault, Mythics, Standing, Commissions, badges

- **The Vault**, through the Foyer's back wall left of the stair: six tall glass cabinets (one
  per case) that fill with the pieces **you** have filed as you walk in, and a centre cabinet
  for your Mythics with their serial numbers. **The Archivist** keeps the Register at a desk by
  the door: *"Everything you've found is kept here."*
- **The Register** is a book: a page for you (House Standing and what the next one needs,
  pieces found, badges, the Commissions), a page per case, the seasonal pieces and the Mythics.
  Every piece is its real 3D model turning in the page; unfound pieces are shadows. The Mythic
  odds are printed, per room.
- **Mythics**: filing one gives it a serial number from a count shared by every server
  (*Black Diamond · No. 00412*); the Concierge tells you, and every server's Tonight board
  announces it.
- **House Standing**: Guest → Member → Patron → Connoisseur → Custodian → Keeper of the House;
  the Concierge tells you when you rise.
- **The Evening Commission** and **the Week's Commission**: one gentle goal a day and a bigger
  one a week, the same for everyone (*"File twelve pieces of jewelry in the Velvet Room"*).
  150 and 600 Gilt, and Ledger points. Missing either costs nothing.
- **Badges** (§11): first round, first Flawless, Midnight unlocked, a season's full set,
  Register milestones (10, 25, 50), first Nightly, first Library win, first Last Lamp, a Mark,
  a Mythic, the Founding Term. Each needs a badge created in the Creator Dashboard and its id in
  `Config.Badges`; `Config.FoundingTerm` names the first Term at launch.

## Delivery 8, first part — the house comes alive, and the Soirée

- **The Concierge notices you**: the Concierge, the Tailor and the Archivist turn their heads
  toward you as you pass (on your own screen, so everyone is looked at). A new guest lingering
  in the Foyer for 25 seconds is walked over to and offered the way to a table. A new House
  Standing or Mark: *"The house has noticed."*
- **The Club Floor's own how-to-play**, the first time you climb the stair: *Same pieces, both
  of you · Three in a row sends a parcel · Keep your lamp lit.*
- **Share** keys at the moments worth sharing (a Last Lamp, a Library win or new Mark, a
  Flawless round), with launch data so a friend lands in the right room.
- **The Soirée**, every weekend (Saturday to Monday, UTC), alternating Ballroom and Library
  weekends; holiday windows re-dress it (*The All Hallows Soirée*). Your best five Ballroom
  evenings or fifteen Library evenings count (Appendix H5 points). Three plays earn the Soirée's
  stamp; after the weekend the top 1% get **the Soirée Medal** (a dated nameplate frame, never
  sold) and the top 10% a dated invitation card. Its countdown is the last line of the Foyer's
  **Tonight board** (the only clock in the Foyer), and there's a Soirée tab on the leaderboard.

## Deliveries 8 and 9 — the rest of the house

- **Music that moves with the house.** Every space has its own track, crossfading as you walk.
  The Foyer's music comes **from the grand piano itself**: heard in the Foyer, muffled through
  the street door and up the stair, brighter on a Soirée weekend. **The Pianist** sits at the
  keys (swaying until the Pianist animation is published). A room's music fills out as the run
  builds (`min(1, 0.25 + round × 0.12)`), and the **Ballroom band thins as lamps go out**: the
  whole band, bass and brushes at ten, a single piano and a ticking clock for the final two
  (`Config.Assets.Band`). Ambience per space plus a seasonal layer. Numbers in `Config.Music`.
- **A Private Evening** (a private server): nothing counts for records (no boards, no ranked
  Library, no counted Ballroom evenings, no Soirée; the Nightly plays as a rehearsal). The host
  asks the Concierge to **Set the evening**: the Ballroom's pace, and whether Stand-ins fill the
  empty chairs. `Config.Private`.
- **The Black Card**, a card on the Concierge's lectern (a monthly Roblox subscription): the
  Leather-Bound Ledger while held, one cardholder look each month to keep, a black-lacquer
  nameplate. Hidden in a guest's first ten minutes and until its id is set
  (`Config.Products.blackCard`).
- **Curios and your Collection** (the Menu, or M): 26 silly treasures in eight rarities, Common
  to Secret and Limited, including an original meme set (Croissantino Furioso, Le Roi
  Grenouille, Fromage de la Lune...). Found among the pieces after a banked run (with a little
  Gilt), from events and achievements, or bought in the Cabinet for Gems at a fixed price.
  Search, sort, rarity filter, stars, a card for each. A big reveal for each find, bigger for
  rarer ones. Gems come in three packs for Robux.
- **Trading curios**: admire a guest (R) → Trade. Both choose, lock in, a five-second countdown,
  then both confirm; any change unlocks both, so nothing changes after a confirmation. The
  server checks every step and swaps in one go. Cancel any time; block and report. Curios bought
  with Gems (Robux) trade only where Roblox's policy allows paid item trading for both guests
  (`server/Policy`: asked once per guest, and "no" until Roblox answers); the rest always trade.
- **Live events** (the owner's House panel, or scheduled): Golden Hour, Lucky Hour, the
  Page-Turner, Giants, Quickstep, Featherlight, Gold Rain (each coin also gives a Rain Coin
  curio), the Treasure Hunt, the Brainrot Parade (meme curios loose in the house to catch),
  Disco Night (a mirror ball and colour-cycling Ballroom lights; a Disco Ball curio), and a Night
  of Curios (finds twice as likely). Admin Abuse Night runs them all at once.
- **Suite spectacles**, played in your own Suite the moment you buy one (bought elsewhere, the
  moment you step back into your Suite; bought while a show is on, straight after it, since two
  never overlap; one saved from before plays from the bell): **fireworks** (a 45-second show
  over the whole estate; your camera goes out across the street to watch it, and comes back with
  the key or any step), the **Meme Takeover** (ninety seconds in six acts and a finale, in one of
  **fifteen editions**, Build 57: never the same twice in a row; see below), or the **Golden
  Transformation**, the Midas touch (forty seconds, `World/Midas`, Build 59: staged like a film
  in five acts). *The hush*: black bars close in, the lights sink, a gong, and motes of gold
  spiral in round you and gather into a small sun in front of you (THE MIDAS TOUCH, in gold).
  *The touch*: the sun bursts, a wall of golden light runs out across the rooms, and everything
  it passes flares white-gold and settles into gold (floors, walls, ceilings, every piece of
  furniture, the fireplace) while the camera rises behind you to watch it go. *The splendour*: a
  heavenly choir, gold confetti, gold coins raining from the ceiling that glint and ring as they
  land, seven shafts of light with gold dust flowing down them, the air itself glittering,
  fountains of gold sparks in the room's corners, the fire burning gold, and your own likeness,
  cast in gold, rising out of the floor on a plinth of black marble. *The crowning*: a fanfare, a
  shimmering pillar of light with a follow spot, cold sparks firing in a ring round you, a cape
  of red velvet edged in gold with an ermine collar on your shoulders and a jewelled crown
  (velvet cap, arches, an orb and a diamond that glints) settling on your head, the camera
  looking up at you: ALL HAIL, and your name. *The finale*: a golden supernova; the gold ebbs
  back across the rooms, the coins rise as light, the statue crumbles into gold dust and sinks
  away, the crown rises and is gone (LONG MAY YOU SHINE), and everything is exactly as it was.
  Only you see it. (The two camera shots and the quake keep still with Settings → Movement:
  Still, and never at a table.)
- **The fireworks: a pyromusical** (`World/Fireworks`), the same for every show (Suite
  Fireworks, the Fireworks salute, the Grand Salute, the Midnight Finale), in three acts, each to
  its own score from Roblox's licensed library: **Hanabi** to taiko drums (Japanese
  chrysanthemums trailing gold, colour-changing peonies, double and triple petals, the thousand
  flowers, rings, Saturn, hearts and stars drawn in the sky, kamuro crowns of gold that hang and
  drip), **Liberty** to *Stars and Stripes Forever* (red, white and blue; thunderous white
  salutes, palms of gold comets with real tails, crackling dragon's eggs, brocade crowns,
  strobes, mines fired from the ground, and Niagara Falls pouring silver down the front of the
  house) and **Majesty** to Handel's *Music for the Royal Fireworks* (searchlights sweeping the
  sky, a canopy of gold, the barrage, the house's monogram written in gold stars, then a wall of
  golden willows over every roof, the *1812 Overture*'s last chords and a cheering crowd). A
  show under 55 seconds plays Hanabi and Majesty. Every star is a streak that stretches as it
  flies, with glitter tails, a white-hot flash and a shockwave; light floods the roofs, smoke
  drifts and catches the later bursts, and the thunder arrives a beat after the light. The
  house's music sinks under the score; slower graphics settings get fewer stars, never a stall
  (`Config.Fireworks`). The night air clears while it plays, and a **Watch the fireworks** key
  takes anyone's camera out across the street (the buyer's goes at once).
- **The quick dock** (left of the screen): **Collection** (C), **Trade** (T: everyone in the house
  with a Trade key each, and your past trades), **Wardrobe** (V), **Gems**, **Suites** (your own,
  or a friend's) and **Invite**, one tap away.
- **The Friend Booster** (Build 57; `server/Friends`, `UI/FriendBooster`, `Config.Friends`):
  friends on Roblox in the same house both earn more, and more again for every friend who joins:
  **+25% Gilt** with one friend, **+35%** with two, **+45%** with three, **+55%** with four or more,
  and **+10% XP** while any friend is here. The server checks every friendship with Roblox and
  pays the boost; a guest's screen is told only about their own friends. The card in the
  bottom-right corner shows it: *FRIEND BOOSTER* with a live light, the boost in big gold figures
  and the XP beside it, the faces of the friends here (AJKR's crest for the owner, never their
  avatar), the four steps with yours lit, what one more friend would bring, and **Invite friends**
  (Roblox's own invite; a friend's first visit is thanked in Gilt too, see *Friend invitations*).
  With nobody here it's a small invitation (*Play with a friend: +25% Gilt · +10% XP, for you
  both*). It folds to a slim pill after ten seconds (tap it to open it), opens by itself with a
  ping when a friend arrives (*Ben arrived: +35% Gilt now*), and steps aside while you sort at a
  table, have a panel open, take photos, or (on a narrow screen) talk with the Concierge. On a
  touch screen it sits above Roblox's jump button.
- **The seasons, every year**: the calendar is the same every year (Harvest Nights, All Hallows,
  The Long Table, Yuletide, Midnight Toast, Deep Winter, Rose Hour, Emerald Hour, First Bloom,
  High Summer), and every Term has its own Limited curio with its year on it (Autumn 2026's
  Gilded Leaf, then the Frost Star, the Spring Blossom, the Summer Sun and the Harvest Moon for
  each season through 2031), each found only while its season is on and shown in the
  Collection once its season has come. `Config.FoundingTerm` is `2026-autumn`.
- **Friend invitations** (Roblox's friend referrals, `server/Referral`): the Invite key opens
  Roblox's own invite prompt. A friend who arrives for the first time through it gets 100 Gilt;
  whoever invited them gets 150 Gilt if they're in the house (any server) when the friend
  arrives, at most 5 a day and 50 in all, and only for Roblox accounts at least 7 days old
  (`Config.Referral`). Only Gilt, decided on the server from what Roblox says.
- **The Menu** (top of the screen): the Collection, Trading, Gems, the Boutique, Wardrobe,
  Ledger, Register, guest book, Circle, How to play, Settings.
- **The Terrace**, on the Obsidian Room's roof, through French doors in the Club hall's east
  wall, open every evening: café tables, sun loungers, a fire pit, the Gold Key's cabana, and
  the Terrace Bar (snacks and drinks for Gilt, none with alcohol; three house specials for
  Robux at the price shown). **You eat it yourself**: click (or tap, or F, or the Take a bite
  key) and your guest lifts it, takes a bite or a sip (crumbs or bubbles, a crunch or a gulp),
  and it gets smaller piece by piece until it's gone. Weather falls on it for real.
- **The house dresses for every season**: lanterns for All Hallows (and Lights Out by
  candlelight), garlands and a wreath for Yuletide (and wrapped parcels with ribbon fuses),
  copper candelabra for The Long Table, flowers in the season's colour all year.
- **Your Suite**, on the Velvet Room's roof through the Club hall's west door: eleven spots, nineteen
  pieces (Gilt, the Boutique, Standing, the Introduction's painting, the Gold Key chair), the
  bell to furnish it, the wardrobe where your looks hang. The Gold Key opens the Dressing Room
  and the Study. **Friends' Suites**: friends on Roblox may visit each other's Suites from the
  **Suites** key on the left (the server checks the friendship; anyone else can't go in): the
  visitor is shown the friend's Suite as the friend has furnished it, the two see each other
  there, the friend is told who's visiting, and out of the Suite the visitor is home again (the
  friend's bell is theirs). Each guest otherwise sees only their own Suite, and nobody else in it: the furniture is
  drawn on your own screen from your own Suite (the server sends each guest only theirs, and
  works out a Suite seat from the sitter's own Suite), and another guest in their Suite at the
  same moment isn't drawn on yours, nor their name, a glow or a light they wear, or their
  footsteps. Suite shows (fireworks, the Meme Takeover, the Golden Transformation) play only on
  the screen of the guest who plays them; Salutes are for the whole house. Build 57: a guest
  stepping into another Suite vanishes from yours the moment they do (not a moment later), and
  the owner's powers keep out of Suites too: *go to a guest* refuses a guest in their Suite, and
  *bring* refuses while you stand in yours (*Step out of your Suite first: Suites are private*).
  So a Suite is only ever entered by its own guest, while they're in the game, or by their
  friends on Roblox through the **Suites** key.
  - **The bell's page says plainly how it works**: what the Suite is, three numbered steps (get a
    piece, change a spot with ‹ ›, the Gold Key adds two rooms), how many spots hold your own
    pieces and your Gilt. Each spot shows what stands there and up to two pieces you could put
    there with a key to buy one (Gilt pieces any day; Robux pieces when they're on the Boutique's
    shelves). A piece you buy goes straight into its spot if the spot is empty. The Gold Key's
    rooms say what they hold, with a key to see the Gold Key. The first time you walk in, a note
    says to ring the bell.
- **Circles** at the Livre d'Or: names chosen from word lists, a crest from 12 emblems × 8
  colours (each crest one Circle's), 2,000 Gilt to found. Join by invitation or by asking the
  host. The week is the five best members' points; the top Circles hang on the Tonight board and
  have their own board tab; the crest sits on the nameplate. `Config.Circles.enabled` turns it off.
- **Notifications**: the opt-in is asked for once, after a first Nightly. At most one a day:
  your rival passed you, the Soirée has started, the Term ends in three days. Each needs its
  template id in `Config.Notifications.messages` and the Open Cloud key in the experience's
  secrets (see the launch kit).
- **The launch kit**: page text, icon, thumbnails and the gameplay video's shot list are in
  [`LAUNCH.md`](LAUNCH.md).

## Build 127 — outfits that layer, the Dressing Room, and auras as grand as they are rare

**Outfits fixed** (`server/Dressing`, `shared/Wardrobe`, `client/World/Wearables`)
- Two causes, both fixed. The 17 older looks (Velvet Smoking Jacket, Silk Evening Gown, the Gold
  Key and Black Card pieces...) had no uploaded clothing, so wearing one changed nothing: each now
  has a drawn stand-in (a coat, a tailcoat with tails, a gown, a cape), welded and weightless like
  the accessories. And only one look could be worn at a time: outfits now have six parts of the body
  (head, face, ears, neck, body, back), one piece each, all worn together. A second chain swaps the
  first; taking one off takes off that part only.
- Saved data: the worn pieces live in the existing `equipped` map under `look:<part>` keys; an old
  save's single `look` moves into its part once (`look:migrated`). Nothing else changes.

**The Dressing Room** (`UI/DressingRoom`, designed first in Figma)
- Four tabs: Outfits, Titles, Auras, Trails. Only what the guest owns or has unlocked, each in a
  frame of its rarity's colour, WEARING on what's on. Chips filter outfits by part.
- Beside them, the guest in 3D (a still copy of their own character, or a mannequin), on a lit gold
  pedestal, turning slowly; drag to turn. Tapping a piece tries it on before wearing it. A viewport
  draws no particles, so auras are previewed as rings and motes of light (a magic circle for the
  rarest), trails as a long ribbon, titles over the head.
- The Boutique's pieces and the Gem Shop's together: wearing an aura or a trail from one takes off
  the other's. The Gem Shop's rarity comes from its price (`GemShop.rarityOf`).
- Opened by the Wardrobe mirror, the dock's Wardrobe key, the Menu and Settings. The old panel is
  still there as "Full wardrobe" (tables, lamps, chimes... and what's still to find).
- Its camera turns on one `RenderStepped` connection, let go on close (tested).

**Auras and trails by rarity** (`World/Auras`, `World/Wearables`)
- Every aura now comes off the whole body (a body-sized box welded to the guest), more of it the
  rarer it is. Rare and up: flames licking up off you. Epic and up: ribbons of light spiralling
  round you. Legendary and up: a magic circle on the floor (two rings and a star, turning) with
  sparks rising out of it. Mythic: a wider circle, runes turning the other way, six ribbons and a
  pillar of light. The circle turns by one weld per guest, only near the camera; particle counts
  follow `client/Quality`.
- Trails stream from the back and last longer the rarer they are (1.6 s to 3 s), with sparkles
  (Uncommon and up), a white-hot core (Rare and up) and a ribbon from each shoulder (Legendary and
  up).

**The first-upgrade goal**: after a first haul in Steal a Luxe, the goal card says "Buy your first
upgrade: a bigger bag", its key opening the Upgrades. It goes once any upgrade is bought. (The
welcome payload now carries `luxe = { hauls, upgraded }`, read from the existing Luxe page.)

**Testing**: automated only (the server suites, and the client suite on desktop, phone and tablet).
Not yet tried in a live Studio playtest: how the auras and trails look and perform with many guests,
and the Dressing Room's 3D copy of an avatar with layered clothing.

## Build 126 — steady over a long session; room titles stay out of photos

**Technical polish**
- Audited every per-frame hook on the client (125 `RenderStepped`/`Heartbeat` connections in the
  code). The one-off effects disconnect themselves when they end; the camera shakes of Admin
  Abuse and the sleigh ride unbind their render steps; the rest are one always-on listener per
  system. The client suite now counts the listeners just after Play and at the end of the whole
  session, and fails if more than 10 were left behind (39 just after Play, 42 at the end). Its stand-in for
  `UnbindFromRenderStep` now really unbinds.
- Room titles wait while photo mode is on (its shot keeps the toast layer).
- The Hot Spot pill at the top waits while the WELCOME banner is up and during a new guest's first
  steps: it showed behind the banner's lettering (`UI/HotSpotCard.isBusy`).
- Checked every snapshot on a phone for text under 11 px: only engravings inside item art (6 px,
  decorative) and 10 px small capitals, the house's kicker style. Nothing to change.
- Saved data: no new fields and no schema change in Builds 123 to 126. The starter tip jar uses the
  squad's existing `held` value, capped at the jar's size, once ever (`flags.welcomeGift`).

**What's new** (the card) now sums up Builds 123 to 126, which reach the house together.

## Build 125 — a title card for every room; one thing at a time for a new guest

**Room titles** (`UI/RoomTitle`, `Voice.RoomTitles`)
- Step into a room and its name rises in gold, set between two gold rules, with one line on
  what's there ("The Grand Ballroom · Trivia, the Runway, the Daily Arena and the dance
  floor."). It holds about three seconds, then fades.
- Once per room per visit, and never over anything else: not in one of the house's games, at a
  table, on the Home Screen, during the House Tour, over an open panel, or before a new guest's
  first steps are done.

**One thing at a time** (`UI/Objective`, `UI/FirstSteps`, `Main`)
- While a brand-new guest's welcome gift waits to be answered, there's no "next" goal card and
  no Friend Boost card beside it. Choosing (or putting it off) brings the goal card back, and the
  Friend Boost card follows. Nothing waits longer than 75 seconds.

**Polish**
- The Badge Book's list fills the page on every screen (it stopped short on a desktop).
- The Collection's darkest rarity chip (Secret) is lightened so its words read.

## Build 124 — every menu shows what's left and how to get it; the away window as a meter

**The Badge Book** (`UI/BadgeBookPanel`)
- A gold meter under the title: how much of the book is filled in (2 of 151, 1%).
- The house's own tabs (they scroll sideways with arrows, the chosen one in gold), as on every
  other panel. Two groups were both called "The Grand Ballroom": the Runway, trivia and Arena
  badges are now "Ballroom party games".
- A badge not yet earned wears a small padlock and says "How: ..."; the three nearest to being
  earned wear a gold ALMOST THERE chip (and the summary counts them). Each badge names its tier.
  Set in the house's own type (it used the old raw Gotham faces).

**The Wardrobe** (`UI/WardrobePanel`, `server/Shop` op "wardrobe", `shared/Wardrobe.howToGet`)
- Every outfit, aura and trail is shown, not just what you own: under each kind, "Still to
  find", each piece with its colour, a padlock and how it's had ("Reach level 15", "In the
  Boutique for 800 Gilt", "While you hold the Black Card"...). Pressing one says how again and
  asks the server for nothing. A season's piece only in its season; nothing that can't be
  delivered yet; no one-off welcome offer; the wealth ranks keep their own row.
- Putting a piece on plays the house's shimmer.

**The Collection** (`UI/CuriosPanel`)
- Every curio: a chip for each rarity with how many you've found ("3 / 20") and a bar. Tap one
  to see that rarity alone; tap again for all.

**Satisfying actions and coming back**
- Coins fly into the purse (`UI/GiltBurst`) on every tip-jar collect: the Collection's Collect,
  the Welcome back card's and the reveal's.
- The reveal after time away shows the 12-hour window as a meter (0h to 12h) with how much of
  it counted ("8 of 12 hours counted"); when the whole window was used, it says anything longer
  isn't counted, so come back within 12 hours (`UI/WelcomeBack`).
- The goal card always names the next reward: "Level 15 brings Gold Studs." (`UI/Objective`).
- Tips and hint bubbles wait until a new guest's first steps are done (one thing at a time).

**Fixes**
- The Ledger showed its term as an id ("The Ledger · 2026-autumn"); now "Autumn 2026" (the Ledger
  and the Boutique's Ledger tab).
- The tour and the Menu described the Wardrobe as table felts and lamps (retired since Build 96).

Checked: see the commit. Automated testing only: no live Studio playtest.

## Build 123 — a cinematic opening, a short level chip, and a new guest's first minute

**The level display** (it kept getting long)
- The Gilt bar no longer carries a level at all: it was a 160-wide block (disc, title and
  "12,345 / 50,000 XP") that made the bar run across the top of the screen. The bar is Gilt,
  Gems and the season's currency only (`UI/GiltBar`).
- The level is **one short chip** beside the Fortune: "LV 12", the number in its tier's colour,
  with a hair of XP along its foot. It keeps one width at every level up to 100: about 70 wide
  (under 80 on a phone, whose words are larger). Tap it for the Badge Book (XP to the next level, the rewards) (`UI/FortunePlaque`).

**The opening** (`UI/Intro.cutscene`, `UI/Title`)
- TYLER'S VAULT PRESENTS on black, then the black thins and two black bars close in: the house
  itself (the Home Screen's first slow camera shot, already moving) shows behind BECOME THE
  RICHEST GUEST as it rises in gold. At the end the title lifts away, the bars open and the Home
  Screen's words come up over the same shot. No cut to black between them.
- **Skip** is in the corner from the first moment (0.3 s), and any tap, click or key skips too
  (it was 1.5 s, with no key to see).

**A new guest's first minute** (`UI/FirstSteps`), one thing at a time
- WELCOME (its line now says a gift is waiting), then the **welcome gift**: the three brainrots
  stand **in 3D** on little pedestals ringed in their rarity's colour, turning slowly. Under the
  pointer one springs up and spins round to face you. Each card names its rarity.
- The Concierge speaks of the gift alone while it's on the screen (`Voice.Concierge.giftWelcome`).
- **The first Gilt, at once:** the gift's tip jar starts with an hour of what it earns
  (`WelcomeGift.STARTER_HOURS`, server-side, once a guest, ever). The what-to-do-next card says
  **Collect**, with one line on what Gilt is for. Collecting sends **gold coins flying into the
  Gilt bar** (`UI/GiltBurst`), then a note that the brainrot keeps earning while you're away
  (up to 12 hours).
- Then the first game, Steal a Luxe, with the gold hand on its Take me there key.
- Only after that do the Evening Calendar, the Don't-miss card and the hand on HOUSE TOUR come up
  (or after 75 seconds, whatever happens). A returning guest's first moments are unchanged.
- "Not now" on the gift keeps it on the what-to-do-next card (Choose) for a first visit.

**Checked:** the type check; every server suite (with new checks: the starter jar paid once, never
twice, and the Concierge's line); the client suite on desktop, phone and tablet (new checks for the
cutscene and Skip, the level chip's width at levels 12 and 100, the 3D gift figures and their hover,
Collect, the coins and the hand on the next goal). This is automated testing only: camera feel,
sound levels and the coins' look on a real device need a playtest in Studio.

## Build 122 — treadmills that run for you, a deep pool, level rewards ×100, two new moments

**Training**
- **Treadmills run for you.** Press E at a treadmill (the Luxe Lounge or your Suite's gym) and
  your guest steps on and runs in place: no belt pulling you back. A **Get off** key at the foot of
  the screen steps you off. The spin bike in the Suite says "Ride the bike". Both count toward
  Steal a Luxe speed (`server/Seating.run`, `client/World/Exercise`); the golden treadmill still
  needs the Velvet pass.

**Your Suite**
- The **rain shower** works: water falls straight down from the head, with steam, and E turns it
  on and off.
- The **infinity pool** is ten times deeper (10.5 studs) with mosaic walls, gold bands, ten marble
  steps, lights in the floor, fire bowls, and a glass fence with a little gold gate from the
  terrace.
- Sealed: the gaps at the Suite door and the kitchen corner. Removed: the wall behind the Suite
  doors and the black skyline board by the garden bench.

**Rewards**
- Levelling up pays **100× the Gilt** (level 2: 8,000), and twelve levels give a piece for good:
  trails at 5, 20, 50 and 100, auras at 10, 30 and 75, earrings 15, cap 25, fat chain 40,
  sweatsuit 60, grillz 90 (`Wardrobe.forLevel`).
- The Steal a Luxe steal voice is much louder (gain 16, through faders, `Config.StealVoice`).

**Two new Robux moments** (server-checked, kept for you if they can't happen yet)
- **Freeze the Guards** (129 R$): every Steal a Luxe guard stands still for two minutes, for
  everyone in the Luxe; a ❄ key and a countdown in the Luxe HUD.
- **Open the Executive Suite** (299 R$): starts the next heist in two minutes for the whole
  server, announced to all; the key is on the Executive card when the Suite is shut.
- **The owner must create both in Creator Hub by these exact names: "Freeze the Guards" and
  "Open the Executive Suite"** (`ProductConfig.Moments`, Id 0 until then; the store finds them by
  name).

**Fixes**
- The Fortune bar is much shorter (short figures, first word of the rank).
- Lights Out: the card no longer covers Leave / Dances & Music / Reset camera; "lamps lit" now
  reads "players in".
- The tour's card moves to the right when the guide hand points, and the library leg no longer
  loops back before the Grand Stair.
- Executive Suite: the lobby line and cards stay inside their boxes, quick pop-ups wrap instead
  of being cut, and guests show out of 20.
- Gem shop: bigger panel and bigger words, nothing clipped.
- **Colour flicker** (two surfaces at exactly the same height) fixed on the Executive lobby's
  compass carpet and its lift floor, the island's jet plinths, kiosk and aquarium light, the
  Ballroom terrace frame feet and the garden wall trims. A scan of the house, the attractions and
  the private wing found no others where a guest can see them.

## Build 121 — the first fifteen seconds, a reason to come back, a calm screen, the Street Drop

Designed first in Figma (the file's page "06 · Build 121 · Calm HUD & First 15 Seconds": the calm
HUD for desktop and phone, the two beats of the opening cutscene, the tour-gift card and the
welcome-back card), then built.

**The first fifteen seconds**
- **Tyler's Vault opening** (`UI/Intro.cutscene`, `Config.Title.cutscene`): five seconds before
  the Home Screen. TYLER'S VAULT PRESENTS over a warm gold glow and rising gold dust, then BECOME
  THE RICHEST GUEST in gold with a sweep of light and the line "Steal it. Stack it. Flex it.". The
  Home Screen loads underneath, so nothing waits after it. A tap skips it after 1.5 seconds.
- **A gift for finishing the house tour** (`server/TourGift`): reaching the tour's last card pays
  25,000 Gilt (2,500 at the house's ×10 scale) and the Gilded Tour aura, put on at once. Once per
  guest, ever (`flags.tourGift`). The server checks that the tour started there and ran at least
  40 seconds (`Config.Tour.giftMinSeconds`), so a screen can't claim it early. The HOUSE TOUR
  finger now says "Finish the tour for a free gift".
- New guests still choose their first brainrot from three (the welcome gift, unchanged).

**A reason to come back**
- A returning guest's welcome-back flow starts **one second after Play** (it waited five, behind
  a WELCOME banner): what their brainrots earned while they were away, then today's calendar gift,
  then the card. The separate WELCOME banner is now for first visits only. A new guest's calendar
  comes six seconds in (it waited two and a half minutes).
- **Don't miss** (`UI/DropsCard`): once a visit, after the welcome cards, one calm card with this
  week's Grand Auction star lot ("one of one", its opening bid, the time left to bid) and the
  season's limited brainrot ("Christmas only", the time left), each with one key. Worked out from
  the clock, the same on every screen.

**Simpler screen**
- Top right: **Play, Shop, Menu** only, on every screen (How to play and Settings are Menu tiles).
- The dock: **Collection, Trade, Wardrobe, Daily, More** (Gems, Suites, Invite and Codes are in
  More's small panel). One slim column on a computer, smaller keys.
- The Fortune and level chips are slimmer: the figure and its rank, and "LV 24" in its disc (no
  FORTUNE caption, no level title).
- The NEXT card is two lines and its key (no how-to line under it).
- The Shop's offers are the same nine strong ones (nothing weak was on sale there), with each
  description cut to one short line.

**Trends: the Street Drop**
- Outfits drawn by the house (no uploads needed): Glitter Sweatsuit, Gold Glitter Tracksuit, Onyx
  Glitter Sweats, Fitted Cap, Iced-Out Snapback, Fat Cuban Link, Iced Cuban Link, Diamond Studs,
  Gold Hoops, Gold Grillz, Iced Window Grillz, Chrome Neck Headphones.
- Money: the Cash Rain aura (notes circling you), Gold Bar Orbit, the Money Trail and Hundred Bands.
- Several are on the always-on shelf; the rest rotate or sell for Gilt.
- **Needs the owner**: breakdance emotes for the Ballroom need uploaded animations, and luxury rap
  music needs audio the game may use. Neither can be made up in code. Once uploaded, their ids go
  in `Config.Assets.Animations` and `Config.Assets.Music` (the Ballroom's slot is `ballroom`).

**Tests**: automated only (not played live): server suites and the client suite on desktop,
phone and tablet.

## Build 120 — the calendar, the Hourly Drop and Admin/Mega Abuse pay a hundred times more

The owner's call, to balance the currency: three sources of free Gilt are now 100 times what they
were, set in one place (`Config.Gilt.eventBoost = { calendar = 100, hourlyDrop = 100, abuse = 100 }`):

- **The daily calendar**: every Evening Calendar present and every Christmas Calendar gift (shown on
  the calendar and paid the same).
- **The Hourly Drop**: the case's Gilt (shown and paid the same).
- **Admin Abuse and Mega Abuse**: Gold Rain coins, Treasure Hunt keys, the Brainrot Parade, the Gold
  Tile, the Piñata, the owner's gifts and the Crown's bonus, Mega Abuse's automatic giveaways and the
  golden pieces at the sorting tables.

Left as they were: the owner's own hand-picked gifts and giveaways from the Owner Console (the amount
the owner picks is what's given), the holiday hunts, the New Year gift, and the Golden Hour / Mega
Abuse multipliers on all Gilt.

Where a source paid through the day's soft cap, only its first share still counts toward it; the
other 99 shares are paid outside it, so one big gift never cuts the rest of a guest's day.

## Build 119 — a playtester's letter: the journey, the crown, the Featured Piece

A playtester (Jeff) wrote the owner a letter after playing. Each of his points, and what this build
does about it. Where the house already had it, it's left alone and said so.

**Added in this build**

- **Wealth rank on every nameplate** (his #1, #4, #7). Under every guest's name, their wealth rank in
  its own colour, bronze through the gems to the Sovereign's gold (`Fortune.RankLook`). A guest who
  keeps their Fortune private (Settings) shows no rank. Server-drawn (`Dressing.nameplate`), so
  everyone sees the same thing.
- **A piece for every rank** (his #1). Nine wearable pieces, one for each rank above Newcomer:
  Bronze Ribbon (trail), Silver Haze (aura), Gold Rope Chain, Emerald Wake (trail), Sapphire Curtain
  (aura), Baron's Velvet Stole, Ruby Comet (trail), Platinum Wings, The Sovereign's Crown. Never
  sold for Robux or Gilt: had for good the moment a Fortune first reaches the rank (the highest rank
  reached counts, so a Fortune that dips keeps them). The Wardrobe lists all nine, locked ones with
  the rank they take. A new rank is now a moment (its medallion, its colour, the piece it unlocks)
  instead of a small toast.
- **The Richest Guest here** (his #7). Once two or more guests show their Fortune, the server's
  richest wears a crown on their nameplate ("👑 RICHEST HERE"). It moves only when someone is strictly
  richer; the house is told who has it now (not more than once a minute and a half), and the guest it
  passed from is told who took it. Private Fortunes never wear it.
- **Steal a Luxe's Featured Piece** (his #2). Every half hour one Epic or Legendary piece is Featured
  and worth double (its Gilt and its worth to the Estate). The same piece in every server, worked out
  from the clock; never the same twice running, every one in turn. The residence always keeps it out
  on a plinth in its wing with a "⭐ FEATURED ×2" sign; the Steal a Luxe card says which piece, where,
  and how long is left; lifting it says so; banking it is told to the house.

**Already in the house (left as it was)**

- Wealth ranks, net worth from many parts (Gilt, Gems, collection, Suite, Estate), the Wealthiest
  boards all time, this week and in this server, and the Foyer boards (his #4).
- Daily, weekly and seasonal Commissions; Showtime, the Fests, holidays, the Hourly Drop (his #5).
  No new commission kind was added: it would have reshuffled everyone's current goals mid-week.
- Steal a Luxe's rarities, wing sets with Gilt rewards, collection count, personal best, rare finds
  told to the house, the Crown Jewel told in every server (his #2).
- Each mode's purpose and its own rewards (his #3); the Basement and race records, the Hall of Fame,
  Suite visits and milestone feats told to the house (his #7).
- The first five minutes: the welcome gift (choose a brainrot), the HOUSE TOUR key with its gold
  finger (his #6).
- Not pay-to-win (his #8): Gems only from Robux; no rank, crown or Featured Piece can be bought.

**Tests**: `tests/empire.luau` (rank looks, rank pieces never sold and had for good, the rank-up
carries its piece, nameplate rank and privacy, the crown moving, told, private guests never crowned),
`tests/luxe.luau` (the rotation, the plinth kept, double worth lifted and banked, told to the house,
the state), and the client suite (the rank moment, the crown toast, the Wardrobe's rank pieces, the
Featured line and lift moment) on desktop, phone and tablet. Automated tests only: not yet played
live with several people in one server.

## Build 118 — the Boutique really holds still, the Executive pays double, the guided tour and the stamps are gone

**The Boutique, mended properly** (`client/UI/BoutiquePanel`, `shared/Boutique`).
- **What Build 117 got wrong:** it redrew the shelves only "if they had changed", but the reply it
  compared carried the guest's balance (`balance`) and a running booster's seconds left (`running`).
  Every Gilt tick changed them, so the shelves always looked changed and every row was rebuilt a
  second after each tick, as before. A click that began on a row then ended on nothing.
- **Now:** the fields that move with the clock or the purse are named once, in
  `Boutique.VOLATILE` (balance, running, turnsIn, session, estimate, squadRate), and the screen's
  "have the shelves changed?" leaves them out. It also never redraws while a mouse button or a finger
  is down, and waits for the release.
- **Held in place by tests:** a server test asks for the shelves, lets the clock run and the Gilt move,
  and fails if any field outside `Boutique.VOLATILE` changed. A client test ticks the Gilt and checks
  the very same rows are still there. With Build 117's behaviour put back, that test fails.

**The Executive Suite pays double** (`Config.Gilt.gameScale.executive = 2`, `Executive.scaled`).
A heist now pays 200,000 – 2,000,000 Gilt and his treasury up to 900,000. Every payout, the
rating and every figure quoted to a guest go through the one helper, so shown is paid. In the
20-guest simulation the Executive came to 47,693 Gilt a minute, the Basement 25,855, the Ballroom
20,781, Steal a Luxe 22,478 and the Grand Prix 11,748: clearly first per minute, as it should be.

**Limited brainrots earn 2,500 Gilt an hour** (`Brainrots.Rate.Limited`; above a Legendary, below a
Mythic). The Candy Cane name is left as it is.

**Gone: the new guest's guided tour and the Grand Tour's stamps.**
- Removed: `shared/FirstSteps`, `server/FirstSteps`, `client/UI/TourGuide`, the Build 117 guided mode
  in `client/World/Tour`, `shared/GrandTour`, `server/GrandTour`, the Tour half of the pill at the
  top, the Tour tile on the AFK card, their Voice text, remote, config and tests. A guest's saved
  record is left as it is: the old fields are simply never read.
- Back to the usual: `client/World/Tour`, the HOUSE TOUR key and the How to play tour key are as
  they were in Build 114. The key is there for everyone. A new guest's first visit shows the gold
  guide finger pointing at it for 14 seconds, once. Pressing it takes the guest to the Concierge and
  the tour begins (Show me the house: he walks them round and they can end it any time). The
  Concierge's menu and Q&A offer it again. Nothing starts it by itself.
- The Hot Spot stays: its pill and card are now `client/UI/HotSpotCard`, with the stamps gone.
- Held in place by a client test that presses the real HOUSE TOUR key (not a stand-in) and checks
  the tour begins, the Concierge sets off, the server is told, and it can be ended; with the key's
  action removed that test fails.

**Tests**: `tests/firststeps.luau` deleted; `tests/boutique.luau`, `tests/client.luau`,
`tests/executive.luau`, `tests/fests.luau`, `tests/concierge.luau`, `tests/tonight.luau`,
`tests/playtest20.luau` and `tests/rides.luau` changed for the above.

## Build 117 — the Boutique holds still, a walked tour for new guests, everything dearer in Gilt

**The Boutique moved under the pointer** (`client/UI/BoutiquePanel`, `client/Closet`).
- **Cause:** every change of a guest's Gilt makes the server send the whole purse and wardrobe again
  (`Gilt.changed` → `Shop.push`). Each time, the open Boutique asked for its shelves and rebuilt every
  row from nothing, which put the list back at the top. A key moved away while the pointer was on its
  way to it, and a click that landed mid-rebuild hit nothing. Build 116's higher pay made Gilt change
  far more often.
- **Fix:** the balance follows at once, but the shelves are asked for again only after a second's
  quiet, and never while a confirmation or closer look is open. They're redrawn only if what they
  show has changed (a piece bought, a price the purse can now meet), and in place: the list stays where
  the guest scrolled it.
- **Other panels:** the Wardrobe, the Ledger and the Suite's furnishing now redraw only when the
  things a guest owns or wears change (`Closet.ThingsChanged`), never for the purse alone.

**The new guest's tour** (`shared/FirstSteps`, `server/FirstSteps`, `client/World/Tour`,
`client/UI/TourGuide`). *(Removed in Build 118, see above.)*
- **The walk:** the Concierge walks a new guest round the house, the same walk as Show me the
  house, talking at every stop about how that part is played (`Voice.NewTour`) and between stops
  (`Voice.NewTourWalk`).
- **Eleven stops:** the welcome (Gilt and your Fortune), the Salon, Steal a Luxe, the Vault, the
  Boutique, the Maison Basement, the Executive's Anteroom (the hourly heist, and the Grand Prix out
  front), the Library (the Grand Auction), the Grand Ballroom, the Terrace and the guest's Suite.
- **Play on the way:** at Steal a Luxe and the Basement he stops and says "Play it now". The guest
  plays while he waits at the door, and once they come back out the walk goes on. Banking a haul or
  reaching a checkpoint finishes that stop at once, with a "well done".
- **Talked about, not played:** the Executive Suite, the Grand Prix and the Grand Ballroom.
- **Only for new guests:**
  - it begins by itself on a guest's very first visit and never for anyone else;
  - there's no End key and no replay;
  - if they leave before the end, it carries on at the same stop next visit, with the Concierge
    waiting at its door;
  - the HOUSE TOUR key, the Concierge's "Carry on the tour" and How to play's tour key show only
    while it's unfinished.
  - A guest who wanders off isn't dropped: he waits, with a "Take me there" key.
  - While he walks them round, the what-to-do-next card steps aside (it would point somewhere
    else); it's back once the walk ends.
- **On the server:** it keeps the stop in the guest's own record, checks each stop finished is the
  one they're on, and pays a little Gilt per stop the first time, with a bow at the end. A tour begun
  under the Build 115 plan starts again from the first stop of this one.

**Everything 7.5 times dearer in Gilt** (`Config.Gilt.priceRaise`, `shared/Fortune.raise`, the
owner's call):
- through `Fortune.price` (with the house's 1.25 uplift): the Boutique, the Market's brainrots,
  boosters, the Lucky Boxes, the Suite's pieces and the bar;
- raised where they're set: the Stealth Toolkit, Steal a Luxe's upgrades, the Island Key, the island's
  liveries, lights and craft, the Infinity Pool, and founding a Circle.

Shown is charged everywhere, and the Concierge's quoted prices were updated. Gems, Robux and the
season's currency are unchanged. So is the Gilt the house pays out (rewards, AFK, brainrot jars) and
the Gilt in the Robux Gilt packs, so each pack now buys less than before.

**Tests**:
- `tests/firststeps.luau` rewritten for the walk;
- new `tests/prices.luau`;
- a client section for the walk: the play pause, keeping in step with the server, no End key, and
  the HOUSE TOUR key only while it's unfinished.

## Build 116 — the season's own currency, the owner's festive calendar, and the pay raised

**One festive calendar** (`shared/Fests`). The house used to keep three calendars that disagreed:
the house's mood (`shared/Seasons`), the holiday games (`shared/HolidayGames`) and the Live
Operations calendar (`shared/LiveCalendar`). All three now follow one, on the owner's dates, turning at
midnight in the house's reference time zone (`Config.LiveOps.timezone`, New York):

| Season | Days | Its currency |
|---|---|---|
| New Year's | 30 December – 3 January | 🥂 Champagne Glasses |
| Valentine's | 7 – 16 February | 💘 Heart Arrows |
| Deep Winter | 18 – 24 February | ❄️ Snowflakes |
| St Patrick's | 10 – 18 March | ☘️ Shamrocks |
| Easter | 10 days before Easter Sunday to 3 days after (computed each year; St Patrick's keeps its own days where they meet) | 🥚 Eggs |
| High Summer | 31 July – 10 August | 🐚 Seashells |
| Halloween | 8 – 31 October | 🍬 Candy Corn |
| Thanksgiving | 1 – 27 November | 🍗 Turkey Legs |
| Christmas | 29 November – 28 December | 🍭 Candy Canes |

On the days between, the house wears a quiet mood: Winter Evenings, First Bloom, Long Evenings
(June and July), Harvest Nights.

**The season's currency** (`shared/Fests`, `server/FestService`, `client/UI/FestStall`). The code
calls it "Fests"; no guest ever sees that word. A guest sees the season's own name.
- **Earned** in the Grand Ballroom's games (trivia, the Runway, the Daily Arena, the dance floor, the
  photo sets, Lights Out) and a little in the Grand Prix. At most 300 a day. Never earned in Steal a Luxe,
  the Basement or the Executive Suite. Nothing is paid out of season.
- **Shown** beside the Gems in the Gilt bar, with the season's glyph, only while its season is on.
  A "+25" floats up when some is earned, the first earning of a visit says what it's for, and a banner
  marks a season starting.
- **Spent** at the season's stall (tap the balance): "The Candy Cane Stall" at Christmas. It sells most
  outfits and player tags, auras and trails up to Rare, the season's own limited pieces, and its
  limited brainrot (nine new ones, one a season, untradeable). Prices are the house's, on the server.
  Nothing is sold twice, and nothing Mythic, Black Card, Gold Key, Advent or prestige.
- **Resets** when its season ends: the next season starts everyone at nothing. Everything bought with
  it is kept for good.

**The pay** (the owner's call):
- the Grand Ballroom's games: 16 times what they paid (the day's most there is now 960,000 Gilt);
- the Grand Prix: 4 times;
- Steal a Luxe and the Basement: 3 times their Gilt (`Config.Gilt.gameScale`; the worth a haul adds
  to the Fortune is unchanged), with the day's soft cap tripled to match;
- brainrots: twice, in the house and in AFK mode.

The Executive Suite is unchanged: 100,000 – 1,000,000 Gilt a heist, every hour. In the 20-guest
simulation, Gilt per minute of play came out:

| Game | Per minute |
|---|---|
| Grand Ballroom | 27,209 |
| Basement | 26,787 |
| Executive Suite | 26,375 |
| Steal a Luxe | 21,447 |
| Grand Prix | 15,197 |

The Executive pays the most per game and per day, since the Ballroom stops at 960,000 a day.
Per minute of play, though, the top three are level. Making the Executive clearly first per minute
means raising it or trimming the others; that is left as a choice for the owner.

**The tour** (`server/FirstSteps`, `client/UI/TourGuide`) *(removed in Build 118)*:
- A new guest's own tour can't be skipped. It folds to its pill and carries on where it was left next
  visit. The server ignores an "end" from a new guest.
- Only a replay (the House Tour key) has an End key.
- It starts by itself only on a guest's very first visit, and never again once done.

**Tests**: `tests/fests.luau` (new, 270+ checks) covers:
- every season's first and last day and the days either side;
- Easter against known dates, and the overlap with St Patrick's;
- New Year's across the year's end;
- the three calendars agreeing;
- earning, the day's most, the reset, the stall, buying, refusals, and no "Fests" on screen.

Also new: a client check of the bar's slot and the stall, and the tour's no-skip check. Calendar,
holiday and purchase tests were updated to the new dates and rates.

## Build 115 — the Executive Suite as an hourly heist for twenty, and a tour you do

Every screen was designed first in the Figma file (heist frames: the call, the lift, the maze HUD,
the keypad, the alerts, the Stealth Toolkit, his treasury, the surprise, the showdown, the results on
desktop and phone; tour frames: the card, the pill, step six, the sheet), then built to match and
checked against renders of the real screens on a desktop, a phone and a tablet.

**The heist** (`shared/Executive`, `server/Attractions/Executive`, `server/Attractions/ExecutiveBuild`).
The old invitation, the stun pistol and the generator boss are gone. In their place:
- **The schedule**, on the server's clock. Joining opens five minutes before the top of every hour
  ("The Executive Suite opens in 5 minutes", said once per heist, never repeated) and closes when it
  starts. Twenty guests a copy at most, with no group or queue: walk into the Anteroom's lift and you're in.
- **The run**: the luxury lift (skippable from your second heist on) → the Grand Hall → the laser
  maze. The maze has seven rooms, each with one clue (the Portrait Gallery, the Server Vault, the Sculpture Court, the Wine Cellar,
  the Observatory, the Trading Floor, the Archive). The seven clues give the ten-digit code, made by
  the server for that heist, and the digits are shared by everyone, with who found what counted for each guest. Then:
  - the keypad (the server checks the code);
  - his treasury (each guest's own, at most 450,000 Gilt);
  - the Executive's surprise at the lift;
  - the showdown, which has no combat. Take four control points, dodge his scans behind the
    furniture, wait out lockdowns, then seize the master key and carry it to the lift. His bodyguards
    come in four waves of two, 90 s apart (eight at most);
  - the lift out, with the results on the way up.
- **Being caught** is never lethal: a guard's tag, the red light of a camera (a meter fills, and a
  full one raises the alarm, three at most), or a scan sends the guest back to the last checkpoint, clues kept.
  Difficulty adapts to how the heist is going and never changes what it pays.
- **What it pays** is worked out on the server and paid as it's earned, once per part (a disconnect
  can't pay twice). A guest who completes it never gets less than 100,000 Gilt and never more
  than 1,000,000 in a heist; across the modelled runs the average is about 550,000. The report
  only shows what the server confirmed, and skipping it changes nothing.
- **The Stealth Toolkit** (the Quartermaster's desk in the Anteroom) has six tools for Gilt only: the
  Shadow Veil, the Decoy Chime, Quiet Recovery, the Clue Compass, Early Warning and the Mirror Coat.
  Each shows its exact price, level, effect at each level and whether you own it. Nothing in it is
  needed to finish a heist, and nothing changes what one pays. Guests who held the old gear (disguise,
  decoy, scanner, vest) get the matching tool at its first level, once.

**The screens** (`client/UI/HeistBoard`, `ExecutiveHud`, `ExecutivePanel`, `HeistResults`,
`client/World/ExecutiveSight`):
- the call card and a pill with the clock and how many are in;
- the lift's floor display;
- the clue tracker (seven pips, ten code slots);
- the camera meter, with the cameras' red sectors drawn on the floor (clipped by the walls);
- alarms, tags, the keypad, his treasury bar, the surprise and the showdown's objectives one under another;
- the report: the total counting up, what each part paid, the run's twelve figures and the rating.

Phones get their own layouts: a larger keypad, banners kept clear of the card, and the six figures
that matter most.

**The new guest's tour** (`shared/FirstSteps`, `server/FirstSteps`, `client/UI/TourGuide`) has
eleven steps, each finished by doing it:
1. Welcome
2. Bank a haul in Steal a Luxe
3. Reach a Basement checkpoint
4. See the Executive's Anteroom
5. Play a Salon round
6. Buy a first brainrot at the Market (if a guest is a little short for the cheapest, the house
   covers the difference, once, and never with Robux)
7. The Terrace
8. The Grand Ballroom
9. Your Suite
10. Your Vault
11. The Grand Prix

How it works:
- **The card.** A compact Concierge card, with a gold marker over where each step happens and the gold trail on a tap.
- **Small rewards.** A little Gilt for each step the first time, and a bow at the end.
- **Saved and resumable.** Progress lives in the guest's record, so the tour carries on next visit.
- **Never shown again by itself** once it's done.
- **Existing players.** A guest from before the tour is never treated as new.
- **A failed load** marks nothing.
- **The House Tour key** replays the tour, and nothing is paid twice.

**Also.**
- The Grand Tour pill reads properly on a phone.
- Toasts sit clear of a game's keys.
- The directory card says when the heist runs.
- The owner console's invitation tile is gone.

**Steal a Luxe mini playables** (`marketing/playables`). Four one-minute browser versions of
Steal a Luxe for advertising, each one room of the mansion:
- the Strongroom, with guards;
- the Drop Room & the Stash, with blinking lasers;
- the Garage, with a drone and a guard;
- the Master Bedroom, with a sleeping master and a noise meter.

They use the game's own treasures, rarities and Gilt figures, and end with banking at the getaway
car. `python3 build.py` remakes them from one engine.

**How it was tested.**
- **Code inspection.**
- **Automated simulation** (Lune, the house's test harness):
  - the full server suites, including a 20-guest heist with harness guests through every phase;
  - the reward model and its limits;
  - idempotent payment;
  - disconnects;
  - the tour's persistence;
  - a 20-persona playtest;
  - the client suite on desktop, phone and tablet, with rendered snapshots.
- **Not tested in a live Roblox server with real players.** No real multiplayer test was possible
  here, so the first live hourly heist should be watched.

In the simulated playtest the heist pays about 25,900 Gilt a minute while it runs, against about
6,700 for Steal a Luxe and 8,700 for the Basement. That follows from the 100,000 to 1,000,000 range
it was asked to pay, and it can only be played once an hour. Its two figures in `Executive.Rewards`
(`least`, `cap`) are where to tune it.

## Build 114 — the small things: no number cut off, a real goodbye, guides that don't cover

Designed first in the Figma file (page "02 · Screens", frame "Small HUD Upgrades · Desktop
1280×720", with a new "HUD / Gilt Bar" component), using the file's own colour variables, text styles
and Key component, then built to match.

- **The Gilt bar never cuts a number off** (`client/UI/GiltBar`). The Gilt and the Gems each have a
  slot as wide as their figure (measured, `GiltBar.slotWidth`), and the gold + key has its own room
  beside the figure. It used to sit on top of the last digits, as in a 1,537,580 balance. From ten
  million the figure reads short (12.4M). Where the keys at the top right leave too little room,
  even without the level, it reads short from a million (1.54M), judged by the room the full figure
  would need so it can't flip back and forth.
- **The Fortune plaque's level pill never covers the rank** (`client/UI/FortunePlaque`). It's placed
  by the plaque's real width when that's wider than the estimate (BILLIONAI|RE on a phone).
- **Before you go** (`client/UI/AfkMode.menuNote`). When Roblox's menu opens (often on the way out),
  a large card at the top of the screen replaces the old one-line note. It shows:
  - what the squad earns while the guest is away, the rate large with the house's coin;
  - where they stand today: the Grand Tour's stamps, the Hot Spot and their Fortune;
  - the line "nothing is lost when you leave".
  Every figure is the server's. It still shows at most every fifteen minutes and asks nothing of
  anyone, so it isn't a nag. It drops in with a line of light across it (the light is skipped with reduced motion).
- **Guides that point without covering** (`client/UI/GuideHand`).
  - When the key being pointed at has a neighbour in its row (the dock's two columns), there's no
    floating hand standing on the neighbour any more. The key gets its breathing gold ring, and the
    card stands past the end of the row, clear of the dock's ‹ key, with a notch toward the key.
  - The row is read from the dock's own grid, or from the screen where there's no grid.
  - The card itself was redrawn: a ☝ NEW chip, the title in capitals, a champagne GOT IT key and
    "or tap the key itself".
- **Tips read to the end** (`client/UI/Hints`). The tip slip at the foot of the screen is measured at
  the size it's actually drawn (a phone draws it larger) and is as tall as the line wraps. A long tip
  used to lose its second half ("...get in any car on the street and").

## Build 113 — the Hot Spot, the Grand Tour, each game's own air, and a fairer payout

The aim: a house that doesn't get samey after the first hour. There's always somewhere worth going
next and a reason to try a different game. Then twenty kinds of guest were played through one
server to see what happens (`tests/playtest20.luau`, below).

- **The Hot Spot** (`shared/HotSpot`): one game at a time, Steal a Luxe, the Basement or the Grand
  Ballroom, pays ×1.5 Gilt for twenty minutes, then the next one takes over. The order is shuffled
  but the same on every server, and never the same game twice in a row. The bonus goes through the
  house's one Gilt pipeline (`server/Gilt`: `Gilt.hotspot`), so the Gilt shown is the Gilt paid. The
  Executive Suite isn't in the rotation, because its prizes are fixed sums. `Config.HotSpot`
  (enabled, bonus, minutes).
  - It's shown in three places: a pill at the top of the screen (the Hot Spot, its countdown, and
    YOU'RE IN IT once you're there), a HOT ×1.5 GILT chip on that game's card in the Maison
    Directory, and a glowing HOT SPOT ribbon over that game's doorway tag in the house itself
    (`client/World/Ambient.hotRibbons`).
- **The Grand Tour** (`shared/GrandTour`, `server/GrandTour`; *removed in Build 118*): a daily card with five stamps, one
  for each game played that day.
  - What earns each stamp: Steal a Luxe, bank a haul. The Basement, clear four stages in a row. The
    Ballroom, a round of Trivia, the Runway or the Arena. The Grand Prix, finish a race. The
    Executive Suite, beat him.
  - The card pays as it fills: 2 stamps 5,000 Gilt, 3 stamps 15,000, 4 stamps 30,000, 5 stamps
    80,000 (after the ×10 scale). Each step pays once a day, and the card starts fresh the next day.
  - The stamps and the pay are the server's. A tap on the pill opens the card, with a Go key for
    each game not yet stamped.
  - `Config.GrandTour.enabled` turns it off.
- **Each game has its own air** (`client/World/AreaMood`): on entering a game, the picture eases
  into that game's colour grade over a second and a half.
  - Steal a Luxe: cool and crisp, a night-time gallery job.
  - The Basement: warm amber, deeper shadows.
  - The Executive Suite: cold steel.
  - The Ballroom and the Island keep the lighting they already had. A phone gets the grade without
    the extra haze. It changes only how this screen looks.
- **The 20-guest playtest, and what it changed.** A simulation of one server for up to an hour,
  with twenty different kinds of guest. Each guest plays through the house's real Gilt pipeline,
  rewards and prices (`Gilt.pay/quote/give`, the Basement's stage Gilt, the Ballroom's and Grand
  Prix's prizes, the Shop's shelf, the Hot Spot and the Tour). Only the time each action takes is
  estimated. The first run found four problems:
  - **The Ballroom and the Grand Prix paid about a twentieth of the Basement** (278 and 398 Gilt a
    minute against 6,752), so the social and racing players fell far behind. Ballroom rewards are
    now ×5 (`shared/Gala.REWARDS`). Grand Prix prizes are now 1,500 / 800 / 500, and finishing pays
    250 (`Config.GrandPrix`).
  - **The daily soft cap caught 7 of 20 guests** inside an hour. It's now 50,000 before the ×10
    scale (`Config.Gilt.dailySoftCap`, was 18,000). Only the two fastest, most focused guests
    reach it.
  - **A full Tour card was too generous** (it was 205,000 Gilt), so it was lowered to the steps
    above.
  - **Beginners in Steal a Luxe's first wing earned little.** Each piece now pays at least 120
    Gilt before the scale (`Config.Attractions.luxe.pieceGiltLeast`, shared by the server's quote
    and the prompt's, `shared/Luxe.pieceGilt`). The beginner who stayed in Luxe went from 693 to
    1,440 Gilt a minute.

  The playtest after these changes (`tests/playtest20.out.txt`). It is a simulation with estimated
  timings, not real players, so it shows the shape of the economy rather than exact numbers:

  | Game | Gilt a minute (all guests) |
  |---|---|
  | The Basement | 8,836 |
  | Steal a Luxe | 8,897 |
  | The Executive Suite | 4,055 |
  | The Grand Prix | 2,798 |
  | The Grand Ballroom | 1,603 |

  - Every guest who played had something new within about five minutes (the longest gap was 5.3
    minutes). The AFK guest is the exception.
  - Every guest who played bought something, except the speedrunner and the brainrot collector,
    who didn't shop.
  - The Ballroom is still the lowest-paying game. It's the social game, and the Hot Spot and the
    Tour give its players extra.
  - `tests/playtest20.luau` runs in `tools/check.sh`.
  - The seven checks:
    - every guest's Gilt stays whole and never goes below zero;
    - everyone who plays earns something in their first five minutes;
    - nobody playing goes eight minutes with nothing happening;
    - the guest who follows the Tour fills the card;
    - everyone who plays gets at least one stamp;
    - the Hot Spot pays the guest who chases it;
    - a young new player can afford something in the Boutique.

## Build 112 — brainrots in 3D, new mutations, the steal called out

- **The brainrot reveal is in 3D** (`client/UI/CurioReveal`): a new brainrot drops onto a turning
  pedestal in a ViewportFrame and stands there in the round; drag it to turn it. The rarer it is
  (and the rarer its mutation), the more happens: a Common gets a glow and a quick turn; a Rare
  adds sparks and a ring of light; an Epic adds turning rays, a flash and a chord; a Legendary adds
  confetti, a shockwave and its name slamming down; a Mythic adds a screen shake, cinema bars,
  orbs circling it and gold sweeping the screen; a Secret or Limited adds rays in every colour, a
  stamp across it and a fanfare. Christmas mutations bring snow. The Movement setting at Still
  keeps only the moment itself. A curio that isn't a brainrot rises as its medallion and dances.
- **Christmas mutations** (`shared/Brainrots`): Frosted (×2.5, 1 in 30), Candy Cane (×4, 1 in 100)
  and Christmas Star (×7, 1 in 400, beats Rainbow). They're only rolled while the Christmas Calendar
  is up, found the same way as Gold, Diamond and Rainbow: by playing. None is sold.
- **Admin Abuse mutations** (`server/Brainrots.abuseTick`): while Admin Abuse is on, or an owner
  effect is playing, every brainrot walking with a guest out in the house has a chance (every 15 s)
  to catch a mutation from what's going on. The black hole, galaxy sky and UFO bring Cosmic (×4.5),
  meteors Molten, a blizzard Frozen, the storm Electrified, the blackout, earthquake and brainrot
  storm Glitched, rainbow mode, aurora and confetti Prismatic, bubbles Bubblegum, the gold wave Gold.
  Admin Abuse with no effect playing gives a smaller chance of any of them, and Mega Abuse doubles
  both. A mutation is only kept when it's better than the one held. The guest sees an IT MUTATED!
  reveal saying which effect did it. A squad put away inside Steal a Luxe, the Basement or the
  Executive Suite catches nothing.
- **Mutations are worth more**: a mutated brainrot counts for its mutation's multiple in the Fortune
  (`server/Fortune.parts`), and a trade hands the mutation over with the last copy
  (`server/TradeService`), so a mutated brainrot trades for more and can't be copied by trading. Buy
  prices are unchanged: nothing sold comes mutated.
- **Steal a Luxe calls out the steal** (`client/UI/StealCall`): while a piece's Take prompt is held,
  YOU'RE STEALING and the piece's name shake at the foot of the screen, in letters chosen by its
  grade and worth (plain white for a pocket watch, comic gold for a Legendary, red and blue glitch
  ghosts for an Exclusive, every colour and jolting for a Limited). A short glitch sounds as the hold
  starts (`Sound.glitch`: the house's own blips and clicks chopped and distorted). When it's lifted,
  the line flashes STOLEN!, a heavier glitch plays and a man's voice says the piece's name, using
  Roblox's text-to-speech (`AudioTextToSpeech`, voice "3", US male; `Config.StealVoice`). The voice
  could not be heard in these tests (the test harness has no text-to-speech); where Roblox or the
  device can't give it, nothing is said and the rest goes on.
- **The Basement pays way more** (`Config.Attractions.basement.stageGilt`): each checkpoint pays
  60 + 25 a stage (before the ×10 scale): stage 1 850 Gilt (was 200), stage 32 8,600 (was 1,750),
  a whole run 151,200 (was 31,200), purses on top. A stage skipped with Gems or Robux still pays
  only the old small sum, so paying never earns more than playing.
- **The Executive's pistol is easier** (`server/Attractions/Executive`, `client/UI/ExecutiveHud`,
  `client/Satchel`): shots come faster (0.18 s apart, was 0.3), reach further (170, was 140) and a
  held click or touch keeps firing. A near miss counts from further off (4 studs round a target plus
  5% of the distance, was 2.5 and 2%), and each screen turns a shot onto the nearest target within
  9 degrees of the aim. The server still checks every shot. Glitches fixed: on a phone with the
  pistol in hand, a tap fired at the middle of the screen instead of where it landed, and one tap
  could fire twice.
- **Bigger, livelier moments**: the Boutique's closer look turns the piece round twice on its stand
  (and again at a tap), and whatever was just bought does a little dance in its dome on the
  Acquired moment, which now arrives bigger (`Flourish.spin`, `Flourish.dance`). Panels, notices
  and the attraction cards spring in from further with a bigger bounce (`Flourish.pop`).

## Build 111 — the Christmas Calendar, and what the player tests found

- **The Christmas Calendar** (`shared/Advent`, `server/Calendar`, `client/UI/AdventPanel`): from
  the first of December to Twelfth Night the daily calendar is twenty-five Christmas gifts in a grid
  of wrapping paper. Every day a guest visits they unwrap the next (one a day; a missed day loses
  nothing, the next gift waits). Gilt grows towards Christmas (3,000 on the first, 25,000 on
  Christmas Day), with XP along the way, and six Christmas pieces for the wardrobe that are only
  ever had from it: the Candy Cane Trail (5th), the Snowfall aura (10th), the Tinsel Chain (15th),
  the Velvet Santa Cape (20th), Northern Christmas (24th) and the Christmas Star (25th). Every gift
  says what's inside when tapped; nothing is random or sold. Unwrapping shakes the box and plays the
  gift's moment once the server has given it. It shares the day with the evening calendar (one a
  day), each Christmas starts afresh, and `Config.Advent.enabled = false` turns it off.
- **A Daily key** (the calendar) in the left keys (`QuickDock.setGiftReady`): a red pip and a breathing gold
  edge whenever today's gift is waiting, looked at on arrival, after any panel closes and every ten
  minutes.
- **Player tests** (every screen rendered on phone, desktop and tablet, read as a new guest, a
  young one and a returning one) and their fixes: How to Play opened on sorting (now the games
  first, the card tables last); the menu's Boutique line still spoke of nameplates and money moves;
  the level title at 10 was "Sorter" (now Socialite); the Gem Shop still had "Guide Trails" (now
  Trails, each a streak behind you); the advent grid's keys fell off a phone's panel and its fifth
  column was squeezed; one emoji some screens can't draw.

## Build 110 — every screen moves like the Maison

- **The wardrobe is outfits, auras and trails** (`shared/Wardrobe`): the Boutique sells only what
  everyone sees you wearing. **Outfits** are drawn by the house on the guest's own avatar
  (`client/World/Wearables`: a crown, a chain, shades, a top hat, a cape, wings, a halo, a stole, a
  laurel), so none needs an uploaded asset. **Auras** are light all round the guest
  (`client/World/Auras`: curtains of colour that sway like the northern lights, sparkles, fire), and
  **trails** stream behind the guest as they move. Each piece has a rarity (Common to Mythic, or
  Limited for a season's piece) said on its card; rarer pieces cost more, up to the top Robux tier;
  every price is shown before buying. The server says what each guest wears (`WornOutfit`,
  `WornAura`, `WornTrail`, set by `Dressing.wearables`) and every screen draws it. Nameplate frames,
  victory flourishes and emotes join the felts and lamps as retired kinds: whoever owns one keeps it
  and can still wear it; none is sold. The Boutique has Outfits, Auras and Trails tabs, and its
  Featured page opens with them.
- **Gilt prices** are a quarter dearer (`Config.Gilt.priceUplift` 1.25, `Fortune.price`), set where
  each price is defined so the price shown is the price charged: the Boutique's Gilt pieces and the
  Gilt price of its Robux pieces, the brainrot market, boosters, the Terrace, Suite furniture and
  themes, the Quartermaster's gear and the Lucky boxes. (Rewards are unchanged, and so are the
  attractions' own upgrades, which pace their progression.)
- **Gem packs** keep a margin for the house: 160 Gems for 199 Robux, 680 for 799, 1,800 for 1,999
  (0.80, 0.85 and 0.90 Gems a Robux: the bigger packs are still the better rate, said plainly).
- **The moment it's yours** (`client/UI/Acquired`): once the server has confirmed a purchase (a
  Boutique piece bought with Gilt, a Boutique piece whose Robux receipt was granted, a Gem pack,
  a Gem Shop piece), the room dims, a halo blooms, fine rays turn slowly behind a dark glass dome,
  the piece pops into it, a ring of light pulses out, sparks drift, and ACQUIRED and its name rise
  into place with a band of light across them. Never on the press of a key: only on the server's
  word (the Robux receipt sends `op = "acquired"` from inside its grant, after it's saved). It
  waits for a level-up or haul that's showing; tap anywhere or Lovely to close; gone after 5 s.
- **Cascades** (`Flourish.cascade`, from `Root.open` and every tab change): a panel's grid of cards
  springs up one after another, 35 ms apart; **every card lifts** under the pointer (scale 1.035,
  its edge brightening to champagne, a band of light across it). Grids only (a list would reflow),
  never a card with a scale of its own.
- **Numbers**: Gems count up to where the server says, as Gilt already did, with a "+N" that
  floats off; both swell a touch as they rise.
- **Toasts** carry a champagne hairline along their foot that drains with the time they have.
- **The title**: PLAY in champagne leaf with an ivory edge that breathes, a shine across it, and
  it sinks to 0.96 when pressed; the glass keys under it press the same way.
- **Status cards** (`HudCard`): obsidian with a champagne hairline, like every panel.
- **Figma** (Professional): the phone Boutique on a new Product Row component (idle, hover,
  pressed, owned), the Gem Shop, the purchase confirm's four states, the Acquired moment, toasts
  and the Gilt bar's count-up, the Maison Directory, the Vault, the title screen, the Steal a Luxe
  phone HUD, the Furnish Your Suite catalogue, the Grand Ballroom's Flex Wall, and a motion spec
  page (timings, easing, the state chain).
- With the Movement setting at Still: no cascades, lifts, rays, sparks or swells; every state
  still changes, instantly and legibly.

## Build 109 — the Maison design language

- **Obsidian glass in every room** (`client/UI/Theme`): every panel is the same smoked obsidian
  glass; a room's jewel (ruby for the Boutique, sapphire for Gems, emerald for the Vault...) shows
  only as a soft tint in the glass's top corner, its edge, its small capitals and its plain keys'
  glow. The one primary key is champagne leaf. Brand gold is a paler champagne gold. The tokens
  are in [`DESIGN.md`](DESIGN.md) and the Figma file.
- **Motion**: keys sweep a thin band of light across themselves when pointed at, sink to 0.96
  when pressed and spring back; tabs have a champagne indicator that glides to the chosen tab;
  `Theme.keyState(key, "loading" | "success" | "error" | "disabled")` for a key waiting on the
  server. The Boutique's confirm key shows loading, then "Yours" only once the server says so.
  Still movement turns the sweeps and glides off.
- **A close key on every panel** (`Root.open`): a 34 px obsidian disc with a champagne ring, top
  right (the Maison Directory had no way out but Esc). Decision panels (`Root.sticky`) have none.
- **Prompts**: every prompt in the world is drawn in the house's style (a car's Drive and Ride
  along were Roblox's own and drew over each other); smoked glass, a champagne key cap, a line of
  light along the foot while held.
- **Holograms** (`server/World/Holograms`, `client/World/HologramMotion`): either side of the
  Quartermaster's desk, How to get an invitation (every way, the house's figures) and the Gear
  Store (from `shared/Executive.Gear`); at the Basement Stair, the Best Times (top five, refreshed
  every 30 s) and Skip a Stage at Roblox's own price (`Purchases/Catalog`), bought only through
  `BasementSkip.offer` (the purchase window and receipts). Each has a slow scan line and breathing
  glass on every screen.
- **Fixes from the owner's screenshots**: the Vault's dome names were cut to "The" (two lines,
  a step smaller before cutting); a house announcement no longer draws over a haul's moment; the
  brainrot name tags are quieter (your own squad's are off; others' within 28 studs); the Gem
  Shop's cards share the row; the Luxe Lounge has pendants and a cove of light.
- **Brainrots** are finished like collectibles: a vinyl sheen, cut-glass jewels, metal gold.

## Build 108 — everything counts on the Wealthiest boards

- **Gilt and Gems bought with Robux count** on the Wealthiest boards (in this house, of all time and
  this week), the same as what's won in play: the boards rank the whole Fortune. The boards, the
  Fortune screen and the Concierge's answers say so. `Fortune.bought` still keeps a tally of what
  was bought, as a record only. For a guest who bought before, this week's start is moved up once
  by what they bought, so this week's board doesn't jump by old purchases; the all-time board takes
  their whole Fortune the next time they play.

## Build 107 — Christmas, and the Codes key

- **Christmas** decorations from the day after Thanksgiving to 28 December (`HolidayGames`
  christmas lead 28 days, `LiveCalendar` the same).
- **Codes**: a 🎁 Codes key is the last key in the dock. The code **RICHMAS** pays 50,000 Gilt once
  per guest from 27 November to the end of Christmas Day (05:00 UTC on 26 December, midnight in New
  York). Codes live in `Config.Codes` (`gilt`, `from`, `to` in UTC); the server checks the window,
  pays through `Gilt.give` and remembers the code in the guest's save (`codes`), so it can't be used
  twice. Typing is forgiving (case, spaces, dashes) and limited to 8 tries a minute. Nothing the
  client sends sets the amount.

## Build 106 — a private Executive Suite for every guest

- **No more groups or lines.** Everyone who goes up gets a copy of the Executive Suite to
  themselves: their own hallway, door code, guards and Executive, at their own pace
  (`shared/Attractions.COPIES`: copy k stands 1,000 studs further out; up to 16 at once). A copy
  is built the first time it's needed, made ready again when its guest leaves, and taken down
  after two minutes unused (the Suite itself always stands). The server switches the Suite's run
  state to the guest's own copy before judging anything in it (`Executive.use`); each screen draws
  only its own copy's guards, cameras and health bars.
- **Personal best**: the time of each win is told with it and the fastest kept; a new record is
  announced, and the Quartermaster's board shows it.
- **Brainrot squads** are put right once a second on every screen (drawn again after a guest
  comes back from a game). **Badges**: Millionaire, The Crown Jewel, The Treasury, Wheels Up and
  Turkey Catcher made on Roblox.

## Build 105 — pool, squads, the Market and the Auction stage, groups, mischief, easier driving

- **Prompts answer at once.** Sit, Play and every E prompt ask the server straight away (walking
  up first only when the server says it's too far). Prompts inside the private Vault and Suite
  (Register, Arrange displays, Furnish) are wired as they appear, so they work in every wing.
- **The Infinity Pool** (shared/Suite.Pool): 57,000 Gilt or 150 Gems, all or nothing, built in the
  Suite's garden with its own loungers. **Suite security**: a guest in their own wing who strays
  out of it twice is brought back, and the garden counts as the Suite.
- **Brainrot squads walk behind their owner**: three, or six with the Penthouse, drawn on every
  screen nearby. **The Vault's Brainrot Gallery**: up to 12 figures on gold-edged steps.
- **The economy**: a rarity price ladder for the Brainrot Market (Common 1,500 up to Mythic
  90,000 base Gilt, times the Gilt scale), Gem packs re-sized against Robux, and five Market
  picks a day. Three new Mythic auction lots and seasonal lots, four a week.
- **The Boutique and the Auction stand out**: the day's two rarest Market brainrots turn on the
  Boutique's plinths with their real price, the door glows, and the week's real lots stand on the
  Auction's plinths with the standing bid and the real close.
- **Executive Suite groups**: pick a group of one to four before going up. One group is in the
  Suite at a time; others wait in line and get 60 seconds when it's their turn. (Groups take
  turns: separate copies of the Suite would mean rebuilding its run state, so it's a queue.)
- **Mischief** (server/Purchases/Mischief): **Midway Steal** (Steal a Luxe: the finest piece out
  of a nearby carrier's bag) and **Basement Push**, 19 Robux each, held until used. A play is
  spent only when it lands. Each has a cooldown, and a guest just hit is safe for a while. The
  key shows only when someone is in reach. Make both in Creator Hub with these exact names.
- **The Grand Prix is easier to drive**: tyres hold more in the bends (grip 66 to 84). Steering is
  shaped (fine near the middle, with a small dead zone) and eased in. On a phone or tablet in a
  race the car drives itself forward: the thumb steers, and pulling back brakes.
- **Luxury Island** is marked coming soon. **Marketing**: a trailer from the game's own renders
  (`marketing/trailer-105.mp4`) and a free posting plan (MARKETING.md section 9).

## Build 104 — island rides, a residence over the city, the Gilt scale, fixes

- **The House Tour key is on the right**, in the bottom-right corner's stack: just above the Friend
  Boost (their right edges in line), or on its line to its left where the screen is too short to
  stand above it (a phone). The companion key stands above both. The gold hand that points it out
  on a first visit now actually shows (it was drawn inside the key and clipped away), from the
  key's left. On narrow screens (a phone, a 4:3 tablet) How to play and Settings are Menu tiles,
  so the top row no longer runs into the Gilt bar. The Friend Boost's big card no longer covers the
  NEXT card on a short screen (it starts folded there; NEXT steps aside while it's open).
- **The Executive Suite's Leave, after the lasers.** Sent home from an attraction, a guest is now
  moved first (held still while the server moves them, so their own screen can't carry them back),
  checked where they landed (moved again if not), and only then let go of; the hold eases a moment
  later, and a second later the house looks once more. Until now the attraction's state was cleared
  first and the move made after, unchecked. (tests/executive: caught, Leave, five times over.)
- **Luxury Island.** The beach's sand stood flat at the lowland's height over its slope (the land's
  sand filled first, the slope over it added nothing), so the loungers' and cabanas' decks, the
  torches and the Coral Club were set up to three studs under it: guests sat in the sand. The sand
  above the slopes is cleared now; every one of the island's 86 seats is tested above the ground and
  sat in, and every beach deck clear of the sand. Postcards: photo mode can no longer leave the
  camera stuck on a view, and a guest taken home mid-photo gets the camera back.
- **The island's rides** (shared/IslandCraft, server/Attractions/IslandRides, client/World/CraftDrive):
  the garage and its cars are gone (the Coastal Circuit's past laps stay on its board). The Jet Ski
  Hire on the South Beach (yours for good for 60,000 Gilt or Robux), the Day Yacht at the marina
  (free: one captain, anyone may board), and the helicopter on the Grand Villa's pad (yours for good
  for 750,000 Gilt or Robux). Ridden from the island; steered on the rider's screen with Roblox's
  vehicle controls (keys, thumbstick, gamepad; E/Q or on-screen keys to climb), checked by the
  server (on deep water only, inside the island's edge, under the ceiling), put away when left. The
  moored Sovereign: board it from the pier, leap from its top deck, stand in the wind at its aura
  spot. The two Robux products are "Island Jet Ski" and "Island Helicopter": until they're made in
  Creator Hub the island says so and they're had for Gilt.
- **Your Suite is one residence.** The walled garden round it is enclosed now: stone walls on the
  north and west, glass walls toward the terrace's city side, a glass roof over everything. Beyond
  the glass, the city at dusk (drawn only for whoever stands in the wing): towers lit floor by floor,
  a lit roundabout with a fountain and an obelisk, avenues of lamps, cars always moving.
- **Gilt pays ten times over** (Config.Gilt.payoutScale): every reward for playing, quoted and paid
  through one pipeline (what a screen shows is what's paid), the day's soft cap with it.

## Build 103 — the house's moments, seats everywhere, the Lucky reel, Luxury Island open

- **Luxury Island is open** (`Config` island `comingSoon = false`), rebuilt after the owner's
  reference picture in the house's own style (`server/Attractions/IslandBuild`):
  - a resort on the eastern headland: a tiered glass villa with a rotunda, a waterfall into an
    infinity pool, an aquarium wall, a glass dome lounge, a spiral slide (a walkable chute, decor),
    an open-air cinema, a helipad with a helicopter, a tennis court, a fire-pit lounge, a lit pier
    with a moored yacht and a beach;
  - the arrival: a fountain plaza, a palm boulevard along the road, a bougainvillea pergola, hedges,
    flower beds and garden lights; smooth hills and shelving sand; 86 real seats;
  - `World/IslandView` and the new `World/IslandLife`: Golden Hour and Starlit light, fire, water
    glitter, surf, mist, fireflies, gulls and fish, all undone on leaving; a smoother flight in.
  - Gameplay fixes (`server/Attractions/Island`): Island Standing could be farmed by flying in and
    out (now the first flight each day; earlier flights kept, so nobody's rank or Gilt changes);
    the Gilt shown is the Gilt paid (fixed island prizes, even past the daily soft cap); a pearl
    hidden under a deck moved; pearls only while in the water, with room for lag; postcard reach;
    nobody stranded at sea or set down on the island without flying; seated guests stood up to
    fly; the jet parked so its airstair meets the red carpet; summit path prompts; friends who
    toast together both get the friend bonus. `tests/island.luau` has 143 checks.
- **A full house** (`tests/crowd.luau`): 24 guests in one server for 150 rounds, each doing a random
  mix of everything (every attraction, lifting and banking, checkpoints, seats, the elevator,
  the Boutique, owner-only commands, junk requests, leaving and rejoining), checked after every
  round. No request failed inside the server, no balance went wrong, no seat or wing was shared,
  no owner-only command worked for a guest, and nothing was left behind when everyone left.

- **Moments** (`UI/Moment`): the big beats of play are no longer corner notices but moments in the
  middle of the screen. A soft glow in the moment's colour blooms behind a plate of dark glass, the
  plate rises into place, a band of light passes across it, gold motes drift away, and it leaves as
  gently as it came. A reward figure can count up. One at a time; a big one (the Executive beaten,
  a Ballroom win) always stands for at least 2 s before anything replaces it. Used for: a piece
  lifted and a haul banked in Steal a Luxe, Basement checkpoints, parts done and secrets, the
  Executive Suite's phases, the clean getaway and the Executive beaten, a right trivia answer, and
  winning Luxury Trivia, the Runway or the Daily Arena. The words are exactly the server's.
- **Level up** (`UI/Celebrate`): a halo of the level's colour blooms with slowly turning rays, the
  words rise into place one after another, a band of light passes over LEVEL UP, and after about
  6 s it all lifts away together (it used to snap shut at 3.4 s). The fanfare (`levelFanfare`) now
  plays its whole first phrase (0 to 10.2 s, fading over the last 2.4 s) instead of being cut at
  3.4 s mid-note, with the house's music dipping under it.
- **Lucky Box reel** (`UI/LuckyBoxPanel`): the room dims softly and the reel settles in with a glow.
  The reel gathers speed with no jolt, slows over a long run, goes a hair past and eases back to
  rest. Both points are always inside the result's own tile, so it never seems to land on a
  neighbour first. Tiles swell as they pass the marker, the ends fade into the dark, ticks lighten
  as it slows, and the landing glows in the find's rarity before everything fades out together.
- **Seats** (`server/Seating`): every SitSpot the server builds anywhere is a seat now. The
  Grand Ballroom, the Executive Suite and the Island stand in Workspace's Attractions folder,
  which was never looked at, so their sofas and benches showed Sit but refused in silence. A
  copied seat (a private wing's) gets its own number instead of its original's. The champagne
  bar's nine stools are seats. A refusal always says why. Covered by `tests/seats.luau`.
- **Notices** (`UI/Toast`): a notice replaced by the next one fades out over 0.22 s instead of
  vanishing.
- **Boosters**: by the owner's decision, all earnings, boosted ones included, count toward Fortune
  and the Wealthiest boards (no change: that was already so). Bought Gilt still never counts.

## Build 102 — private Suites and Vaults, the elevator, the House Tour, exact Gilt

- **Private wings** (`server/Wings`, `shared/Wing`): every guest gets a real copy of the Suite and the
  Vault, high above the house, made when first needed and removed when they leave. Nobody can walk
  there. The house's own Suite and Vault doors are sealed, and a watch every 0.3 s sends anyone in
  a wing that isn't theirs (or in the sealed rooms) home. Other guests, their brainrots and pets are
  somewhere else entirely, not hidden. Each screen draws only its own wing (`World/WingView`).
- **The elevator** (`UI/Elevator`): Elevator prompts at the Vault's door (Foyer) and the Suite's door
  (Club Floor), and the lift bell inside each wing. Your Suite 5.5 s, your Vault 5.5 s, a friend's
  Suite 6.5 s (friends on Roblox only, only when the host allows it, asked again on arrival), back to
  the house 5.5 s. One journey at a time, the server decides every arrival, and nobody rides along.
  The Suites key and the Directory's Take me there use it too.
- **Spawning**: new guests arrive in the Foyer; returning guests arrive in their own private Suite.
- **No forced onboarding**: a HOUSE TOUR key for everyone (a gold pointing hand on it for 14 s, new
  guests only, once). The tour now covers the Concierge, becoming the richest guest, the private
  Vault and Suite with the elevator, and the Grand Prix, and is skippable and replayable.
- **Quiet guide** (`UI/Guidance`): one next step at a time (Play, your Suite, the Shop, your
  collection), each shown once ever (kept in the hidden `guideStep` setting), dismissible.
- **Exact Gilt**: Steal a Luxe and the Basement show REWARD +N GILT and pay exactly that. "Estate"
  and the "fifth to your purse" wording are gone from what guests read.
- **Announcements** only after Play (`UI/Announce`), never stacked or repeated.
- **Loading screens**: full screen, the house at night in each place's colours (`shared/Skyline`),
  real progress, plus a first-load screen in ReplicatedFirst (`src/first/LoadScreen.client.luau`).
- **Smoothness and quality**: a soft fade instead of camera snaps on long moves (`World/Smooth`);
  richer night grade, bloom and reflections (`server/Season`); lighter bloom and half the particles
  on phones and low graphics settings (`UI/Quality`).
- Tests: `tests/wings.luau` (new), plus updated client, concierge, showcase, luxe and basement tests.

## Build 98 — the whole house first, fair fights, Luxury Island coming soon

- **The whole house first**: the Concierge's first card offers *The whole house* (or *End the
  tour*); no game keys on the way round; the last card offers every attraction to pick from.
  *Show me the house* from How to play or Start here takes you to him and starts the tour itself.
- **Start here only for brand-new guests**, its *Show me the house* key glowing with the pointing
  hand on it. Wander far from the Concierge while the arrow is up and a quiet note says to head
  back. The Concierge and the next-step card no longer send anyone to the Salon's tables.
- **The calendar on every return**: a returning guest gets tonight's present a few seconds after
  the welcome (it used to wait 150 s for anyone the house still thought of as new).
- **Executive Suite**: *Your Health* instead of composure. Caught or out of health, the server
  holds your character still until a revive or until you're shown out. The stun pistol draws a
  box round what a shot would hit: gold on a target, red on whatever is in the way.
- **Grand Ballroom**: no "closed" card (it only steered guests away); its key is now *Leave*.
- **Luxury Island: coming soon** (`Config.Attractions.island.comingSoon`): no way in, no key sold,
  "Coming soon" on its Directory card, the Concierge doesn't recommend it. Set it false to open.

## Build 97 — a faster first minute, plainer short-purse words, five badges ready

- **One tap to Steal a Luxe**: the Concierge's first card is one short line (steal, bank, grow your
  Fortune, the richest guest tops the boards) and its gold key is *Play Steal a Luxe*, straight in;
  *Show me the games*, *The whole house* and *End the tour* follow. No "1 of 20" on that card. The
  What-to-do-next card's tip for Steal a Luxe is one line.
- **A short purse, said plainly**: *Insufficient Gilt* (or *Gems*) on top and *Gotta get more lol*
  under it, on the Boutique's rows and on every refusal for want of Gilt or Gems (`Voice.Short`).
- **Five badges ready to make on Roblox** (`assets/badge-icons/MAPPING.md`): The Crown Jewel, The
  Treasury, Millionaire, Wheels Up and Turkey Catcher, each already earned in the game with its
  medal. Their ids go in `Config.Badges` once made.

## Build 96 — the new Boutique, boosters for Gilt, a first haul to remember

- **No more sorting-table pieces on sale** (`shared/Wardrobe` `Retired`, `shared/GemShop`). Table
  felts, lamps, round-card backs and chimes are off every shelf: the Boutique's rotation, its
  permanent shelf, the Gilt shelf, the season collections (a season nameplate takes the felt's
  place) and the Gem Shop's felts. Anyone who has one keeps it and can still wear it.
- **Boosters, for Gilt** (`shared/Boosters`, `server/Boosters`): Gilt Rush (×2 Gilt, 15 min,
  7,500), Grand Rush (×3, 15 min, 20,000), Midas Hour (×3, an hour, 60,000), Squad Overtime (the
  brainrot squad's jar ×3 for an hour, 6,000) and XP Rush (×2 XP, 30 min, 4,000). The screen sends
  a booster's id only; price, strength and time are the server's. One of each kind at a time; the
  same one again adds its time, two hours ahead at most. Kept in the guest's record, shown as chips
  with their real time left. Gilt boosts still sit under the house's cap on every boost together;
  on the Wealthiest boards all Gilt counts (Build 108).
- **The Brainrot Market, for Gilt** (`shared/Boutique.market`): four brainrots a day, the same in
  every server (one Common or Uncommon, one Rare, one Epic, one Legendary), the exact one shown,
  at a fixed price by rarity (3,000 to 60,000), each once a day. Mythics and Secrets are never sold.
- **Showpiece nameplates and money moves** at the house's existing Robux tiers (or their Gilt
  price): six nameplates with a thick frame in moving colours and a sheen that sweeps across them
  (`World/PlateShine`), and five emotes: one of Roblox's own R15 emotes with the house's effect
  over it (cash rain, a gold burst, a chrome ring, a bursting bag, falling diamonds), checked and
  relayed by the server to everyone near (`server/Emotes`, `World/EmoteFX`). Each card says the
  emote is Roblox's and the effect is the house's. Phones get an Emote key only when one is worn.
- **Auras and titles stand out**: auras are bigger and brighter with a light and a ring of light
  at the feet (`World/Auras`); a Gem Shop title wears its own colour, its glyph either side and a
  sheen (`server/Dressing`). Auras, titles and companions are on the Boutique's own Auras & Titles
  page too (bought through the Gem Shop's counter).
- **The Boutique, promoted**: it opens on a Featured page (boosters, today's brainrots,
  showpieces, an aura and a title) with when the shelves really turn (midnight UTC). The Shop key
  wears NEW when the shelves have turned since the guest last looked (once a day, cleared on
  opening). What's New tells returning guests once.
- **A first haul to remember** (`Attractions/Luxe`, `UI/Celebrate.haul`): a guest's very first
  haul in Steal a Luxe, whatever it's worth, gets YOUR FIRST HAUL! in the middle of the screen,
  the worth counting up, a long burst of gold and a key to the Boutique (a key only). After that a
  haul is the usual toast, unless it's a new best, big (twice the guest's average once they've
  banked three) or massive (four times, or the Crown Jewel).
- **The phone screen**: the top row is Play, Shop and Menu (How to play and Settings are tiles in
  the Menu, and the "New here?" note points at Menu there); notices stand between the left column
  and the What-to-do-next card instead of over the Fortune and level.
- **Stage counts**: LAUNCH.md's description and TRENDS.md said sixteen stages; thirty-two now, as
  the course is, and a test reads every guest-facing mention of the Basement's stages.

## Build 95 — a new guest's first minutes, from a playtest

From a read-through of the game as three new players would meet it (a young phone player, a
regular simulator player, a player who spends Robux), the problems that cost a first session most:

- **The tour leads with the games** (`World/Tour`, `Voice.Tour`, `Voice.TourKeys`). The first card
  says what the game is (become the richest guest by playing the house's games: Steal a Luxe, the
  Basement, the Executive) and its gold key is now *Show me the games* (the short tour of the
  attractions, Steal a Luxe next, each with *Try it now*); *The whole house* (every room, as
  before) is the second key. A new guest tapping the gold key no longer starts a 21-card walk that
  opens on the sorting tables.
- **Every key on a tour card fits the card** (`UI/Dialogue`). A titled card's keys stood in one
  line: on an attraction's card (Next, Try it now, Back, End the tour) and on the first, the last
  ran off the card's edge and End the tour was cut off, on a phone and a computer alike. They
  now fill a line and carry on below.
- **What to do next takes you in** (`UI/Objective`, `Main`). The card's *Take me there* for a game
  still to try now goes to its room and straight in through its entrance (as the tour's *Try it
  now*, each step checked by the server); it used to stop at the room's door.
- **The what-to-do-next card steps aside inside a game** (Steal a Luxe, the Basement, the Executive
  Suite, the Grand Ballroom, the island). On a phone it sat over the game's own screen, suggesting
  somewhere else mid-run.
- **Lights Out, said as it's played** (`Voice.Objective.lightsOut`). The card said "sit, sort, keep
  your lamp lit" and "take any chair": the old sorting evening's words. It now says the dance floor
  and *Join Lights Out* (the old words stay for the sorting evening, if it's ever switched back on).
- **An invite to Lights Out lands at the Grand Ballroom** (`server/Guests`). A friend following a
  Lights Out invite (or a Soirée notification) was sent to the old Ballroom's Gallery, which isn't
  built since Build 94: empty air. They're shown to the Grand Ballroom's doors in the Club hall
  now (the place the house's own *Take me there* uses; the old Gallery only with that room built).
- **The Home Screen shows the games** (`UI/Title`). Its walk through the house filmed the old
  Ballroom room (not built: empty air). It now films Steal a Luxe's courtyard, the getaway car
  before the residence, second after the Foyer, and the Grand Ballroom's hall in the old room's
  place.
- **Words put right.** The Basement has eight chambers, not four (the Directory's card and the
  attraction's sign). The invite to the house names the games instead of "sorting tables, a
  Ballroom"; the Lights Out invite asks friends to play, not to watch from a Gallery that's gone.

Tests: `tests/guests` (the invite's landing), `tests/basement` (the chambers counted), the client
suite (the first card's keys, every card's keys fitting it, Show me the games to Try it now, Take me there all the way in, the
card stepping aside inside Steal a Luxe, Lights Out's words, the Home Screen's shots).

## Build 94 — One Grand Ballroom, the Executive runs, a smarter tour

From the owner's eleven notes after playing Build 93:

- **The Executive leaves when he's beaten** (`server/Attractions/Executive`). He stops being a
  target, says "Alright, alright, you got me. Until next time..." on every screen, sprints for
  the nearest of his bodyguards' doors and is gone through it in a puff of smoke (at most five
  seconds). Every screen is told (`bossGone`).
- **The Executive fight, harder and louder.** No Fire key: a click (or a tap on a phone) fires.
  Tracers with a white-hot core and a blue glow, a muzzle flash, sparks and a ring of light on a
  hit, the stun's number off the target, the room shaking under his attacks, a red flash round the
  screen when you're hit, a gold streak behind every briefcase. Harder: more composure for him
  (560), his bodyguards (75) and the generators (120), shorter pauses between attacks, and at half
  his composure a new attack, his spin (eight briefcases flung out all round, ten in his finale:
  stand in a gap). Pays more: the prize 40,000 to the Estate and 3,000 Gilt (was 25,000 and
  1,500), the safe 10,000 (was 6,000), the clean getaway 4,000 Gilt (was 2,500). More to raid
  once he's gone, each once a guest a run, checked by the server: the desk drawers, a bullion
  trolley, a watch case and the briefcase he drops (figures in `Config.Attractions.executive.loot`).
- **The Suite dressed all year.** Its seasonal dressing follows the house's own season (shared
  `Seasons`, the owner panel's choice included) when no holiday is open: autumn, Thanksgiving,
  Christmas, New Year, winter, Valentine's, St Patrick's, spring, Easter, summer.
- **The holiday calendar.** Checked end to end for a year of dates (`tests/calendar`): each
  holiday's game, the house's season and the Suite's dressing land on the right days. Valentine's
  and New Year's (which have no holiday game) now dress the house on their calendar days by
  themselves (`World/HolidayFX`): just the dressing, no hunt or countdown unless the owner runs
  the event.
- **One ballroom.** The old Ballroom room (its twenty sorting tables and Gallery) isn't built
  (`Config.Ballroom.room = false`). Its doorway off the Club hall is now the Grand Ballroom's
  doors, with their sign; the doorway behind them is closed. Lights Out (the Chairs, the dark, the
  Spinner) is played on the Grand Ballroom's dance floor, and being in the Grand Ballroom no
  longer counts as busy for joining it. The words through the house say the Grand Ballroom.
- **Brainrots step aside** in Steal a Luxe, the Basement and the Executive Suite, so everyone can
  see the way; a key on the right ("Call my brainrot in") brings them back for the visit, set by
  the server. Back beside you as you leave.
- **Show me the house, smarter.** The Concierge now walks you to each attraction's own door (the
  Luxe Lounge, the Basement Stair, the Executive's Anteroom) for its cards. The first card offers
  *Just the attractions* (a short tour of them alone). Each attraction's card has *Try it now*
  (the tour ends and you're taken in). The Grand Ballroom's card says what's true right now
  (Showtime on, Lights Out open, or when it next opens, by the server's clock).
- **Steal a Luxe, glowing up.** Every piece shows its grade in light: a ring round its plinth, a
  pool of colour on the floor and, for the Legendary and finer, a column of light rising from it.
  On every screen the pieces turn slowly on their plinths (`World/LuxeShowcase`: only near the
  guest, looks only).
- **Pop-ups arrive properly** (`UI/Flourish`): panels spring up a touch past full size and settle,
  notices pop in, cards arrive with a spring, and a band of light sweeps once across each. Calmer
  with the motion setting turned down.
- **Badges on players' Roblox profiles, with their pictures.** The game already awards every
  Badge Book badge that has a Roblox id in `Config.Badges`; what was missing is making the badges
  on Roblox. `tools/badges/create_badges.py` does that through Roblox's Open Cloud badges API with
  each badge's own medal (`assets/badge-icons`), five a day free (Roblox's limit; after that 100
  Robux each, and the tool never pays unless told to, with a limit), reads each back from Roblox and
  writes its id into `Config.Badges`. The key is read only from the `ROBLOX_API_KEY` environment
  variable. Steps in `assets/badge-icons/MAPPING.md`. The in-game Badge Book now shows a badge's
  real Roblox picture once it exists. Not run against Roblox here (no key in this session): it's
  checked against a stand-in for the API (`tools/badges/test_create_badges.py`).
- **Fixes.** Reset camera after the flex reel puts the camera back level behind you (the reel had
  left it low). The title screen's corner names Tyler. The daily calendar and the AFK reveal now
  come up for the owner too, and wait for the title screen and any open panel instead of being
  skipped.

Not changed: the "PlayerModule isn't in PlayerScripts" warning in the owner's Output. Walking
works; this needs a look in Studio.

## Build 93 — Showtime, the Wealthiest boards in the Foyer, a welcome gift

What the two articles on street-luxury Roblox games ask for, checked against the house as it was,
and the gaps built:

- **A welcome gift in the first minute** (`server/WelcomeGift`, `UI/WelcomeGiftPanel`). As a new
  guest first comes into the Foyer, the Concierge offers the house's welcome gift: their first
  brainrot, their own choice of three (Croissantino Furioso, Pigeonetto Parisiano, Bananino
  Ballerino). It goes straight into their squad, so its tip jar starts filling with Gilt at once
  and it walks beside them. Free, the same three for everyone, chosen and never drawn at random,
  never sold; once a guest ever, and only while they hold no brainrot. The first tour waits for the
  choice (half a minute at most) and then starts as before. "Not now" keeps it for their next
  visit. The server checks the choice (only one of the three, only once).
- **The Wealthiest boards in the Foyer** (`World/WealthWall`, `server/WealthBoards`). Two tall
  boards high on the back wall, either side of the Grand Stair, over the Vault's door and the
  Boutique's: in sight of the front door. *In this house now* ranks the guests in this server;
  *Of all time* is the board every server shares. Both rank the whole Fortune (since Build 108,
  Gilt and Gems bought with Robux count too, and the boards say so), and a guest who turns "Show my Fortune"
  off is on neither. Built at the grown size after the Grand Scale, in black lacquer and brass with
  their own picture lights; written by the server only when a name or a number on them changes.
  (The Fortune screen's *here* list now comes from the same place, `Fortune.here`.)
- **Showtime** (`shared/Showtime`, `server/Showtime`, `UI/ShowtimeBanner`). Every half hour, at
  twenty past and ten to (UTC, the same moment in every server, clear of the Hourly Drop on the
  hour), one of the Grand Ballroom's party games is called for eight minutes: Luxury Trivia, the
  Runway, the Daily Arena, in turn. A card at the top of every screen names it, where it's
  played, what it pays and the time left by the server's clock, with *Take me there* (to the
  Ballroom and in through its doors; a guest at a table or inside another attraction is told to
  finish up first). A round of the called game played while it's on (or under way as it closed)
  pays `Config.Showtime.gilt` (400) once each Showtime, outside the Ballroom's own daily cap, and
  counts for XP. The games are open the rest of the time as always. The Concierge answers
  *What is Showtime?*.
- **The first-session funnel** (`server/Analytics`). The onboarding funnel's steps 5 to 10 were
  still the tables' old sorting game. They now follow the house: the welcome gift chosen, the first
  attraction entered, its first reward, the first Gilt spent, Level 2, back on a later day; logged
  only for a guest in their first week. Where to read it: `LAUNCH.md` §8 (with a suggested server
  size of 20 to try).
- **Not built, on purpose**: anything that would need a paid random reward beyond the Lucky
  Boxes' shown odds, made-up scarcity or countdowns that aren't real, or Suites that others can see
  into (they stay private). Server size is a Creator Hub setting, not code.

## Build 92 — House Trophies, a HUD you can read on a phone

- **House Trophies** (`shared/Trophies`). Six Suite pieces that aren't sold for Gilt, Gems or Robux:
  each is earned by playing one of the house's games, so what you do in the attractions shows in
  your Suite. A crown jewel carried out of Steal a Luxe earns the Crown Jewel Vitrine (the display
  case, lined in red velvet, a small gold crown on top); reaching the Treasury in the Basement, the Treasury Chandelier; beating the Executive, the
  Executive in Bronze (the Terrace statue); a Grand Prix won, the Chequered Flag (a rug, a new
  chequered model in `Furniture/Decor`); the Daily Arena won, the Arena Lamp; a lot won at the Grand
  Auction, the Auction Room (over the fireplace). Ownership is the guest's own count on the server
  (`data.tally`, the same counts the badges read): a screen can't claim one, a stray `owned` flag
  doesn't count, and neither shop path sells them. The moment a count first reaches its mark the
  guest is told once (*A trophy for your Suite*) and their furnishing list is sent fresh; guests who
  already have the count find theirs waiting. In the Suite's furnishing panel an unearned trophy
  shows *Earned by playing* and the one line that earns it, never a price (Prestige and island
  pieces now say how they're had, too). The Concierge answers *What are House Trophies?*.
- **The HUD on a phone** (`Theme.phonePx`). On a small screen the whole interface is scaled down
  (to 0.62 on a 390-pt-tall phone), which left the hand-made HUD labels at about 6 to 7 pt. They
  now keep to at least about 9.6 pt after scaling: the dock's names under each key (the keys are
  a little wider on touch to hold them), the dock's live tags, the Fortune caption and rank, the
  Level disc and its title. The Gilt bar drops its own level on a phone (the Level disc beside it
  already shows it). This applies only where the interface is scaled below 0.95 (phones, small
  windows); on a full-size screen every size is as it was.
- **The Suite's furnishing panel on a phone.** The picture of each spot is shorter there (92
  instead of 150), so a spot's choices and prices show without scrolling past it, and the list
  of rooms is sized from the title, summary, tabs and keys as they really come out (on a phone
  the small words are set larger and the summary takes two lines), so it never runs under the
  keys at the bottom.
- **Fixed: Trend Watch ideas under their writer's name.** Build 91 put the host's name on
  everything the owners start, and that reached the owners' private Trend Watch ideas too (the
  staff suite caught it). Ideas are kept under who wrote them again; public events still go out
  under Tyler.

## Build 91 — The Hourly Drop, the Executive's Reception, Tyler hosts, studs underfoot

- **The Hourly Drop** (`shared/HourlyDrop`, `server/HourlyDrop`, `World/HourlyDropView`). On the
  hour, every hour, by the clock (UTC: the same moment in every server), a courier's case comes down
  onto a black marble plinth in the Foyer, west of the runner, and stays fifteen minutes. Each guest
  opens it once an hour, standing by it: 250 Gilt (`Config.HourlyDrop`) and, the first time they
  open a case with it, that hour's piece. Six new curios take turns, each back every six hours: the
  Courier's Seal, the Midnight Ribbon, the Courier's Pocket Watch, the Monogrammed Card, the Hour's
  Champagne, the Velvet Ring Box; never sold, never random. The server checks the clock, the guest's
  distance and the once-an-hour mark in their own record (rejoining or another server never opens
  it twice); screens only ask how it stands. The sign over the plinth counts down by the server's
  clock; the case comes down in a shaft of light and its lid lifts on the opener's screen. The
  Concierge answers *What is the Hourly Drop?* and walks guests there. Each case counts toward XP
  (`Config.Levels.stats.hourlyDrops`).
- **The Executive Suite's Reception** (`shared/Executive.Reception`): two arches in the lobby's back
  wall, either side of the way home, open onto a Reception as safe as the lobby (nothing watches
  anyone there): black marble and a brass compass, silk walls in the night's colour, a reception
  desk under the Executive's name with tonight's look and the run's challenge on its board, a
  chesterfield lounge, a bar, two crystal chandeliers, a gold orb and a window wall over the city at
  night. No guard, camera, terminal or partition moved; the Suite's place reaches back to take it in.
- **Tyler hosts** (`Config.Admin.hostName`). Everything started from the owner's panel or the Owner
  Remote goes out under Tyler's name, whichever owner pressed it: Admin and Mega Abuse (the crest,
  the opening, the gifts, the credits and the nights' own lines), the effects, headlines, giveaways,
  the token and countdowns. The giant over the house on the nights made for it wears Tyler's own
  avatar. The audit log still records who really pressed it. The friend booster's crest keeps a
  friend's own name.
- **Studs underfoot**: every plain jumping stone in the Maison Basement now has the house's studs, in
  the course's own colour, like the checkpoints; the themed pieces (barrels, grates, steel, gold,
  planks, the vanishing tiles and the machinery) keep their materials. Studs stay off the luxury
  rooms. The 3D preview tools now draw Roblox's studs, so renders show what studs do to a surface.
- **UI and text audit**: every client screen rendered and checked by a new layout audit (overflowing
  or squeezed text, text off the screen, text over text). Fixed: Gem Shop and Badge Book cards had
  room for too few lines (their words shrank to 8 px), the Island board's rows cut a third line, the
  brainrot shelf's explanation was cut off, Flex Studio names ended in "…", and Studio's build
  stamp ran into the screen beside it. Words checked for repeats, stray spaces and spelling, and the
  Concierge's lines for "!".
- Not in this build, said plainly: nothing new was uploaded to Roblox (no badges, no images); the six
  new curios are drawn as the house's emoji medallions, like every curio. The Owner's panel itself
  wasn't redesigned: only the name its events go out under.

## Build 90 — The Executive Suite each run its own, Island Standing, the guiding hand

- **The Executive Suite, each run its own** (`shared/Executive` Looks and Challenges,
  `ExecutiveBuild.style` and `.season`). Every run is made ready in one of four looks, the same for
  everyone in it: Midnight Navy, the Emerald Study, Crimson Gala, the Ice Penthouse. A look restyles
  the hallway's silk, the runner and rugs, every lamp's colour and brightness, and puts fresh flowers
  in its colour in the lobby, by the vault door and round the Office; two of them walk the guards'
  rounds the other way round. Nothing that blocks sight, nothing stood on, no camera, terminal or
  door moves (the tests compare the partitions before and after).
- **A challenge each run**, said as you go up and paid when he's beaten, once each: Ghost (never
  seen in the hallway, 1,500 Gilt), Steady Hand (no wrong try of yours at the vault door, 1,000),
  Untouchable (no composure lost and no revive: nothing bought counts toward one, 2,500), Swift
  Takeover (within three minutes of the door opening, 1,500). The Suite's screen says when it's out
  of reach. Each one met counts toward XP (`Config.Levels.stats.executiveChallenges`).
- **The season through the whole Suite**: garlands down the hallway and the Office in the season's
  colours, and its pieces in the lobby, by the vault door and in the Office (trees and presents,
  carved pumpkins, hay and corn, hearts, golden bells, clovers, eggs; palms and lemons in high
  summer, June to August). From the house's own holiday calendar (`HolidayGames.byCalendar`), made
  again each run; never solid, never in anyone's line of sight.
- **Island Standing** (`shared/Island.Standing`, `Island.standingCheck`): a pearl is a point, a
  sunset toasted three, each postcard spot two, each flight one. Weekender, Islander, Patron of the
  Island, The Island's Own: each rank pays its Gilt once (1,500 to 15,000). Islanders earn the
  *Starlit* island lights and Patrons the *Island Patron* jet livery, both never sold (the board
  refuses to sell them and says which rank brings them). The Jet Lounge's board shows the rank and
  how far to the next. Sunsets count toward it from this build on (earlier ones weren't recorded).
- **The guiding hand round the screen** (`UI/HandHints`): after the Collection key, the ringed hand
  points out the Fortune, the Play key and the level for a guest new to the house, and a brainrot's
  Boost key the first time their squad is open; each once, kept in the guest's record only once
  pressed or "Got it" (shown again next evening otherwise). The Menu's *Show me round* replays them.
- **Studs**: every checkpoint pad in the Basement (and its run-up landings) in the house's studs,
  the safe ground known at a glance, alongside the street, the lounges and the residence's
  street-luxury wings that already had them.
- Not in this build, said plainly: the Executive Suite isn't larger than before; Admin and Mega
  Abuse weren't changed; the house-wide text and UI audit wasn't redone; no Roblox badges were
  created (see `assets/badge-icons/MAPPING.md`).

## Build 89 — The Basement thirty-two stages deep, the residence's night staff

- **The Maison Basement: 32 stages in 8 parts** (`shared/Basement`, `Attractions/BasementBuild`).
  Below the Treasury Depths now: the Clockworks (17-20), the Flooded Cistern (21-24), the Furnace
  Heart (25-28) and the Vault of Kings (29-32), the Treasury at the very bottom. Each new stage is
  laid on a jump already learned above (same gaps and steps, every hop checked by the tests: no
  gap over 5 studs, no step up over 2 but the two trusses) and made harder: quicker machines, more
  of them, new combinations. Each part has its own walls, pit (machine oil, cistern water, slag,
  amethysts), light and dressing (brass gears, stone pillars with a water line, ember grates,
  royal banners), and a bigger purse. A lift up at the end of every part but the last.
- **The five-minute courses** go all the way down: each version adds its own extras in the deep
  stages too (a third gear, more lasers, crushers, steam). As before, a run keeps the course it
  started on to the Treasury, everyone down there is told 30 seconds before a turn and when it
  comes, and only a run not yet begun takes the new one.
- **Times start afresh for the longer course**: the sixteen-stage course's bests are kept in each
  guest's record as `bestV2`, the boards move to `Basement_v3`. The quick badge is now *Under Sixteen
  Minutes* (960 s, the same pace per stage); a record under twelve minutes is told to the house.
  Skips: still one stage at a time, never the Treasury; the price keeps rising a stage at a time
  (stage 31: 475 Gems), never more than four skips held.
- **Steal a Luxe: the Library and the Master Bedroom** (wings 7 and 8, off the Long Gallery's side
  doors, signed over each). The Library: shelves up every wall, the fire, a rolling ladder, rare
  books, a globe, an astrolabe, and the Codex of the House on the librarian's desk. The Master
  Bedroom: a four-poster, the moon in the window, cufflinks, perfume, a sapphire brooch, the master's
  signet ring and his jewellery box by the bed. Each wing has a guard and a camera, and a set reward
  in the Collection (9,000 and 12,000 Gilt). Three new side jobs: lift something in each, and lift a
  piece right beside someone asleep without waking them.
- **The night staff** (`Luxe.Sleepers`, `World/LuxeSleepers`, `shared/SleepPose`): eight of them,
  each really asleep beside a piece: slumped in an armchair, head on the arms at a desk, sprawled on
  a sofa, tipped back on a stool, on their back in bed, breathing. Every screen poses the rig's own
  joints from the server's state, smoothly: stirring (restless, the head turning), waking (sitting
  up, a stretch, on their feet; the master sits up in bed), awake (looking round), dozing off again.
  The server decides it all: the nearer a guest, the quicker they stir (moving, carrying something,
  and a lift nearby all louder; Quiet Shoes softer). Waking to a guest who has lifted something this
  trip they call the guards like a camera sighting; the chauffeur, the housekeeper and the valet also
  send the nearest guard straight after them; the master locks the bedroom down. Waking to an
  empty-handed guest they only grumble. "z z z" over their heads (amber while stirring), a bell
  while they call.
- **The lift, as it happens** (`UI/LuxeLift`): holding a piece's Take shows a card above the keys:
  its glyph in its grade's colour, name, grade and worth, a bar for exactly the prompt's hold, and
  the security round you (asleep, awake, Alert, Lockdown, or who's stirring nearby). The screen's
  edges darken a little, the camera closes in a touch (not with reduced motion), a clock ticks
  faster; an Epic and up in its own colour with a riser. Lifted: the card says so with its worth.
- Checked: the Basement and Steal a Luxe server suites, the client suite (desktop and phone), the
  whole set of server suites, and 3D renders of the Library, the Master Bedroom and the gallery's
  door. The sleepers' poses are checked on a test rig (angles, drops); in Roblox they're R15 staff
  rigs, which this can't render, so how they look sitting in each chair is worth a look in Studio.

## Build 88 — Levels from everything, brainrot boosters, your Fortune up front

- **Levels from every activity** (`server/Progress.forStat`, `Config.Levels.stats`): XP now comes from
  the same server-seen counts the badges keep: hauls banked, side jobs, crown jewels, checkpoints,
  secrets, the Treasury, the Executive beaten, clean getaways, races, podiums, wins, timed laps,
  pearls, sunsets, flights, the Arena, auction wins, Speed levels, trades. Each count gives at most
  `Config.Levels.dailyCap` (1,500) a day, so nothing repeated levels anyone up; a count already
  counted (its once key) gives nothing; nothing bought is on the list.
- **Fortune and level up front**: the Fortune plaque is bigger, FORTUNE in gold; the level stands
  beside it in a pill of its own (disc in the tier's colour, title, a hair of XP), always in sight.
  Tap it for the Badge Book. New tips explain the Fortune, levels, boosters and badges; each loading
  screen says what that attraction does for your Fortune.
- **Brainrot boosters** (`shared/Brainrots.ability`, `server/Brainrots.boost`): every brainrot has
  one ability: Quick Study (+XP), Light Feet (faster walking in the house only, never past its top
  speed, never in an attraction) or Full Jar (its tip jar fills faster). Each brainrot in the squad
  can give its booster once a day for 15 minutes; rarer is stronger (10% to 60%, Light Feet half);
  one of each kind at a time, a weaker one never replaces a stronger. Squad cards show the ability
  and a Boost key; chips at the side count down what's on. Nothing touches a score or the boards.
- **Welcome back, in gold** (`WelcomeBack.reveal`): when AFK mode earned something while you were
  out, a screen of its own first: the Gilt counting up to exactly what the server says, how long you
  were away (12 hours count at most), the squad's rate away, and Collect (the server's collect).
  Only when there's something to collect, once a visit.
- **The Evening Calendar opens by itself** for a returning guest when tonight's present is waiting.
- **Badges**: the first is now *Welcome to the Maison*. A medal icon for each of the 207 badges
  (`assets/badge-icons`, `tools/art/badge_icons.py`) with `MAPPING.md`. **No badge has been created in
  Roblox by this build**: make each in Creator Hub (steps in MAPPING.md) and paste its id into
  `Config.Badges`; the game awards it from then on, and to guests who earned it before.

## Build 87 — Become The Richest Guest

- **The name.** The game is *Become The Richest Guest*, played in *the Maison* (`shared/Brand`,
  the Home Screen, the Concierge, signs, the photo watermark). **Tyler** (TylerJefferyEvander,
  UserId 11988396018, checked against Roblox's users service) is a co-owner: the existing Owner
  panel opens for him too, and the house shows his house name. `Config.Admin.coOwners` is locked
  (no live config can change it) and checked by UserId only, never by a name a client sends.
- **Music.** The Salon plays a calm jazz trio, the Luxe Lounge and the Basement Stair their own
  calm sets; the street-luxury beats play only at the Executive Suite's door. The Suite's search
  for the code plays cinematic tension instead of the droning track. (APM library tracks, levels
  measured.)
- **The Basement's hazards, fixed at the root.** The server judged 10 times a second with a
  1.3-stud laser and wanted two looks in a row, so a runner could pass straight through a burning
  beam. Now each step is swept between where the guest was and is, allowing for the round trip:
  on is always dangerous, off is always safe. Gold chevrons on every pad point the way on.
- **The Concierge's tour never sticks** (`World/Tour`): a guest who hangs back is fetched (he walks
  back the way he came, never through a wall); at a stop the card shows when the guest is near
  the stop or him, or after six seconds whatever; *Skip ahead* is always on the way line; a gold
  trail on the floor runs to the next stop (`World/GoldTrail`); and when it ends, however it ends,
  he walks back to the lectern before the house's Concierge reappears. The card rises above the
  hotbar, so *End the tour* is never under it.
- **First evening: the tour starts by itself**, once ever. A brand-new guest (`flags.newcomer`) is
  welcomed by name and shown round with no click; `flags.onboarded` is saved the moment it starts,
  so leaving, skipping or ending it never brings it back by itself (the tour is always at the
  Concierge). A returning guest who never had it is shown the way one more evening, then never
  again: the *Start here* card and the arrow no longer come back every visit.
- **Speed** (was Stride): a big card on the treadmills with the level, a bar and the points.
- **Your Collection**, in gold on the dock, with a gleam; folded away, it keeps its own gold key.
  For a guest new to the house a ringed, gloved hand (`UI/GuideHand`) points at it once (and on
  the tour's new Collection card), saved only when they open it or press Got it.
- **Loading screens with their own identity** (`UI/LoadIn`): Steal a Luxe in velvet crimson with
  sweeping security lasers and a vault dial; the Basement in dark stone with copper brickwork and
  chevrons going down; the Executive Suite on a blueprint grid with a scanning line and the code's
  four lights. They cover the house's keys now, and the hotbar steps aside under them.
- **The Executive's fight**: health bars over the generators, the bodyguards and the Executive
  (from the server's own figures), what to do next under the top line, shots aimed from the head
  to the point under the crosshair (no more camera offset), a near miss with nothing in between
  still lands, any part of a generator counts, a recoil and a muzzle flash, a hit marker. A *Before
  you go up* sign by the lift says what's needed.
- **The Concierge's questions** by kind (Getting started, The attractions, Gilt and Gems, Brainrots
  and your collection, Around the house), with *Guide me there*, *Another question*, and a
  searchable question book (`UI/AskPanel`). Ten new answers, each from how the house works.
- **Fixes**: the Luxe Lounge's sign beside its door stood half inside the Foyer's wall and its
  words broke over two lines (`Kit.engrave` gains `oneLine`); hotbar names break a long word with a
  hyphen; the hotbar's tip for the pistol now says where it fires.
- **Product icons** (`assets/product-icons`, `tools/art/product_icons.py`): a 512 px icon for every
  product and pass, circle-safe, with `MAPPING.md`. **None is uploaded or assigned**: upload each in
  Creator Hub yourself.

## Build 86 — Twin lanes in the Basement, a clearer heist card, keys above the hotbar

- **Keys above the hotbar.** `Root.setBottom` now fires `Root.TopChanged`, which every attraction
  HUD already listens to: when the hotbar appears mid-run (the Quartermaster's pistol), the keys
  along the foot (Leave, Decoy, Fire) rise above it at once. Until now the Suite's keys stayed
  where they were first placed, under the hotbar, and Fire couldn't be tapped on a phone.
- **Steal a Luxe's card** (`UI/LuxeHud`), rebuilt: the wing as a badge in its own colour, bigger
  bag slots with the count beside them, what the bag is worth in large gold figures (the banker's
  cut and the weight beside it), the guards as one plain line with a coloured dot over a rounded
  meter (the pace only when it isn't 100%), and the side jobs under a hairline with real
  checkboxes instead of text symbols. Sentence case throughout, no strings of dots.
- **Twin lanes in the Basement** (`shared/Basement`, `Basement.Lanes`): the hall is sixty studs
  wide, so where a stage's obstacles fit twice more inside the walls (12 of the 16 stages), they're
  laid again in a lane either side: the same obstacles in the same order, timed ones a third of
  their beat apart. A lane begins on a bridge off the stage's landing and ends on one beside its
  checkpoint (the checkpoint itself still has to be stood on). Secrets and their ledges aren't
  copied. Each lane is checked hop by hop like the course, and clear of the course and the walls.

## Build 85 — Lucky Boxes for Gems or Gilt

- **No more Robux products for the boxes.** Each box opens for Gems, worked out from its old Robux
  price at the Gem Pouch's rate (250 Gems for 199 Robux): **Gilded 100 Gems** (was 79 R$),
  **Velvet 250 Gems** (199 R$), **Noir 565 Gems** (449 R$). Or for Gilt, far dearer, at 250 Gilt
  a Gem: **25,000 / 62,500 / 140,000 Gilt** (a Gilt Vault, 18,000 Gilt, is 799 R$). The prices
  live in `shared/LuckyBoxes` (`gems`, `gilt`).
- **On the server** (`server/LuckyBoxes.buy`): the box's own price is taken and the box opened in
  one step with nothing between them that yields, one open a second at most, and if the open fails
  the purse is put back as it was. Too few: "Insufficient Gems" (the key opens the Gem Shop) or
  "Insufficient Gilt" (how much more). The panel shows what the guest holds of each.
- **Still paid random items** (Gems and Gilt are both sold for Robux), so the policy gate stays:
  no showroom prompt and no open for a guest Roblox restricts. The questionnaire answer stays yes.
- The three `Luxe Lucky Box: …` developer products are no longer used: don't create them (any
  already made can be left off sale).

## Build 84 — Lucky Boxes in the Grand Ballroom, on a reel

- **The showroom moved** from the Foyer to the Grand Ballroom's Entrance Hall, right of the way
  in and facing the doors (`shared/Gala.LUCKY`), half again as large for the hall. It uses two
  lights (the Ballroom keeps to twenty).
- **The reel.** A bought box opens on a strip of brainrots that runs past a gold marker, slows and
  stops on what came. The result is the server's, decided before the reel starts; every other
  brainrot on the strip is drawn by the box's own odds (none is placed beside the result to tease),
  and the strip always stops inside the result's own tile. Tap to skip. Then the find's reveal.
- **Lately in this house.** The showroom lists the latest real opens in this server, and a Mythic
  is told to the others here in one line (never to a guest the boxes aren't sold to).
- **Not built, by choice:** near-miss displays (a reel stopping just past a rarer prize), losses
  dressed as wins, and other effects whose purpose is to make players misjudge their chances.
- **Previews:** Lune's `CFrame.lookAt` turns the wrong way when a target lies off both axes, so the
  showroom is placed with `CFrame.Angles` (the same in Lune and in Roblox).

## Build 83 — Luxe Lucky Boxes and AFK mode

- **Luxe Lucky Boxes** (`shared/LuckyBoxes`, `server/LuckyBoxes`, `World/LuckyShowroom`,
  `UI/LuckyBoxPanel`). A showroom on a gold-lit dais in the Grand Ballroom's Entrance Hall, just
  inside its doors (Build 84; Build 83 had it in the Foyer): the Gilded, the
  Noir (raised in the middle) and the Velvet box, ribboned, glowing and turning on their
  pedestals. Each opens to one brainrot: Rare or better (79 R$), Epic or better (199 R$),
  Legendary or better (449 R$). The panel shows, before the key: every brainrot's chance (adding
  up to 100%, no empty result), how many of each you hold, the Gold, Diamond and Rainbow odds,
  and the guarantee counter (Gilded: a Legendary or better within 20 opens; Velvet: a Mythic
  within 15; Noir: a Mythic within 4). Only brainrots also found free at the tables are in the
  boxes (no Secrets, no auction or attraction ones). The roll is the server's, on the receipt
  (idempotent, rolled back and redelivered if it fails). The reveal glows in the colour of the
  rarity that really came from the first moment, then opens to the house's own find reveal.
  The Cabinet still sells the exact curio you choose, for a sure thing.
- **Paid random items and Roblox's policy** (`server/Policy`): `ArePaidRandomItemsRestricted` is
  read for every guest and published as `PaidRandomAllowed`. Until Roblox says they aren't
  restricted, that guest sees no showroom prompt, and `Store.eligibility` refuses the purchase.
  Creator Hub's questionnaire must now answer **Paid random items: yes** (see `LAUNCH.md` §5).
- **(Build 83 only)** they were three developer products; since Build 85 they open for Gems or
  Gilt, and those products aren't needed.
- **AFK mode.** Out of the game, a guest's brainrots keep earning at a fifth of their rate, for up
  to 12 hours (`shared/Brainrots.offline`); in the game the squad still earns its full rate,
  resting or not. When they were last in the game is saved once a minute, so the first settle of
  a visit pays the time since at the AFK share. Welcome back says how much of the jar was earned
  while away, and for how long.
- **The AFK card** (`UI/AfkMode`): idle two minutes, the screen shows the jar filling, Gilt an
  hour, how long you've rested and how to come back. Every 18 minutes of it, the house rejoins the
  guest to the same server (`server/Afk`, `TeleportAsync` with that server's id; any server if
  it's full), so Roblox's 20-minute idle kick never comes, and the card comes straight back.
  Config `Afk` turns the rejoin off or changes its timing.
- **The pause-menu note.** Opening Roblox's menu shows "YOU EARN GILT OFFLINE WITH BRAINROTS" at
  the top of the screen with what the squad earns away, at most every 15 minutes. (Roblox draws
  its menu over the game, so the note is dimmed behind it and clear the moment the menu closes.)
- **How to play and the Concierge** explain AFK mode and the boxes; the Concierge's tips say it now
  and then (every 40 minutes at most).

## Build 82 — The big fix list: revives, the longer Basement, 3D brainrots

- **The Home Screen and the keys.** The Home Screen is laid out from the real screen size (it no
  longer slides left when Roblox reports a 1×1 viewport at start). Its bottom bar is a live ticker
  with a LIVE plate. The keys down the left are glass tiles. The 2× Gilt streak chip and "Show me
  the attractions" are gone, and the Next card folds away completely.
- **Money words.** A guest who can't afford something sees "Insufficient Gilt" (or Gems), never
  "Not yet". Buy Gilt is the Boutique's first tab, and the gold + on the Gilt counter opens it.
  Boutique rows grow to fit their text.
- **Fireworks** only for the big moments, and they last 35 seconds. Level-ups and the Ballroom or
  Grand Prix opening don't fire them.
- **Attraction cards** (`UI/HudCard`): Steal a Luxe, the Executive Suite and the Basement's cards
  share one look and sit in the bottom-left corner, clear of the dock and the thumbstick. The
  Basement's clock is gone from its card.
- **The Executive Suite.** The hallway is half as wide again (`Executive.WIDEN`). Security wears
  SWAT-style armour, with nothing that shoots. A guest who has just arrived is no longer thought
  to be outside (the arrival is believed for 4 seconds, and leaving takes 1.5 seconds outside).
  **Chronos Defiance works here now**: caught by the alarm, or out of composure, a guest gets a
  15-second moment to revive. A revive held is used at once; otherwise the key shows its Robux
  price and opens Roblox's purchase window. The moment pauses while that window is open and waits
  for the receipt after a purchase. A revive puts you back at the lift with your digits kept (or
  just inside the Office, composure full), at most 3 a run. The receipt is the same idempotent
  Chronos Defiance grant; a late receipt keeps the revive for later. The fight in the Office plays
  the beats the Salon used to play; the Salon and the Library now play street luxury.
- **Steal a Luxe.** Security sleeps until you lift something, so you can look round every wing.
  Lifting a piece puts the wing on Alert, and its nearest guard comes after you after a 2-second
  start. Banking or being caught puts security back to sleep. New progression: **the Collection**,
  every piece banked once each, where completing a wing's set pays 2,000 to 15,000 Gilt once, and
  **eight heist ranks** from Pickpocket to The Legend of the Residence, for everything ever banked.
  Both are on the Lounge's board.
- **The Maison Basement** is more than twice as long (757 to 1,632 studs). Every stage opens with a
  run-up that grows with the stage: 1 to 9 platforms, smaller and further apart the deeper you go.
  No gap is wider than 5 studs and no step up is higher than 1; a test checks every hop. The hall is
  60 studs wide and 32 studs over the highest platform, with vaulted beams and chandeliers. Falls
  are judged from each stage's own floor: well below it, wherever you land, you're sent back. You
  can no longer skip ahead by dropping onto a later stage. Old-course times are kept as `bestV1`;
  the new course has new boards (`Basement_v2`), and the badge is now Under Eight Minutes.
- **Arriving** at Steal a Luxe, the Basement or the Executive Suite: the guest is held still for
  6.5 seconds. The screen meanwhile loads the place's model, textures and sounds, then tells the
  server it's ready (released after 15 seconds at most). Invisible walls stand round all three
  places.
- **The Vault's display** holds 8 curios (two rows of domes), up from 4.
- **The Grand Prix** road is 38 studs wide (was 26); the lap is the same length. The Coastal
  Circuit is 28 studs wide (was 22).
- **The Grand Ballroom.** A dance keeps going while you move; only Stop dancing or leaving the
  Ballroom ends it. A Reset camera key sits with the Ballroom's keys. Photo mode has Reset view,
  and its bar fits a phone. If photo mode can't open at a photo set, the camera comes back on its
  own. Trivia answers are lettered keys, with the right answer shown after.
- **The Grand Auction** shows each lot on its own card: the piece's medallion on a velvet stage,
  its lot number and grade, the bid that stands in large figures, who holds it, the time left,
  your own standing, the last bids and the bid keys.
- **Brainrots in 3D** (`shared/BrainrotFigure`). All 42 are built of parts, each the house's own
  design: a body shaped like what it is, cartoon eyes with a glint, brows and a mouth for its mood,
  and what it wears from its accent (a top hat, a crown, a microphone, a tutu, a jetpack, pearls
  and so on). They walk beside their guests, spin, flip, bow and sway, and stand on the plinths in
  Steal a Luxe.

## Build 81 — Lights Out on the floor, the Suite's maze, the Flex Studio

- **Lights Out is party games on the dance floor** (`server/FloorShow`, `UI/FloorShow`; the
  sorting evening stays behind `Config.Ballroom.floor.enabled`). A pad at the foot of the screen
  in the Ballroom says what it is and what it pays, with one big Join key (Leave once in; Remind
  me while a show is on; Open it now with its real price, or the credit held, while it's closed).
  Rounds: the Chairs (the music stops dead, stand on a gold seat, fewer seats than guests), Lights
  Out (get into a circle of light before the room goes dark) and the Spinner's duel (two in the
  ring, Shove to push the other out, nearer the middle at the bell stays). The last lamp lit takes
  the pot; stand-ins fill a quiet night but never take it. Every seat, circle and shove is judged by
  the server (reach, timing, only the two in the ring).
- **The Executive Suite's hallway is a gallery maze** (48 × 178 studs): the lift's lobby (safe:
  nobody watches there), then the vitrine island, the split gallery, the serpentine, the colonnade
  and the vestibule. Walnut partitions taller than any eye give real cover. There are five cameras
  and five guards. Every guard's and camera's sight is drawn on the floor with a red laser from its
  eye, cut off at the walls, using the server's own rule (`shared/Executive.inSight`; only walls,
  partitions and the door block sight). The cameras' heads turn where they look, and the card says
  "A GUARD SEES YOU" when one does.
- **The Scanner works now.** It used to do nothing. It marks every guard and every terminal through
  the walls, and ticks the terminals already read. Guards stop and watch a decoy instead of walking
  at it, and are put back on their rounds if pushed off. Terminals can't be read through a wall. No
  solid decoration stands in a lane. The digit notice no longer pops up over the hallway.
- **The Quartermaster's board** has two columns. Three numbered steps on the left, each with a green
  tick when done (never a key that looks pressable), and Go up now once ready. Gear cards on the
  right say what each piece does, with Buy and its price on the key.
- **The Flex Studio** (the Grand Ballroom's nave; `shared/Flex`, `server/Attractions/Flex`,
  `UI/FlexPanel`, `World/FlexReel`). The larping booth: stand on the gold mark, pick something you
  own and a set, then one of the house's captions ("I woke up with …", "POV: …", "Rate my …";
  nothing typed, so nothing needs filtering). The set is the private jet, the penthouse at night,
  the supercar garage or the yacht at sunset. Your screen then shoots a seven-second vertical reel
  round you: three camera moves, the set built round you, your thing on a gold card, and REC and
  your caption in a phone-shaped frame. It goes up on the Flex Wall, where guests in the hall like
  it: one like each, never your own. Every item is checked against the guest's own record on the
  server. Gilt is low on the ladder: 10 for the first reel of the day, 3 a like (20 a day).
- **The Gilt ladder** (Build 81, `Config.Gilt`): quick pickups lowest, then the Grand Ballroom and
  Lights Out, sorting and the Grand Prix, Steal a Luxe and the Basement, the Executive Suite, and
  luck and great feats at the top. See ECONOMY.md.
- **The Home Screen and the Concierge.** A grander Home Screen with a big Play and a live ticker.
  The tour's cards explain how to play each attraction, and the Concierge keeps pace with the guest.
- Research behind the street-luxury direction and the Flex Studio:
  [The Zoe Report](https://www.thezoereport.com/fashion/fashion-month-fall-winter-2026-street-style-predictions),
  [Who What Wear](https://www.whowhatwear.com/uk/fashion/trends/luxury-fashion-trends-winter-2026),
  [Runway Live](https://www.runwaylive.com/fashion-trends-2026-best-loud-luxury-looks.html/fashion-trends-2026-best-loud-luxury-looks),
  [Trendalytics](https://blog.trendalytics.co/street-style-trends-ss26),
  [Moneywise](https://moneywise.com/news/top-stories/larping-fake-dashboards-get-rich-quick-courses),
  [Maclean's](https://www.macleans.ca/society/appearing-wealthy-on-social-media-has-become-an-industry/),
  [404 Media](https://www.404media.co/larping-how-influencers-fake-being-rich/),
  [Pulse](https://pulse.byoviral.com/trend/2026-08-10/all-of-gen-z-is-larping-it-s-not-what-you-think-it-is),
  [Daily Dot](https://www.dailydot.com/culture/i-woke-up-in-a-bugatti-tiktok-trend/).

## Build 80 — A Home Screen, a hotbar to flex, the street in neon

- **The Home Screen.** A guest arrives to WELCOME TO MAISON NOIR over a slow walk through six
  rooms (the Foyer, the street, the Salon, the Ballroom, the Library, the Terrace), with their own
  Gilt, Gems and level, and Play, the Shop, How to play and the Leaderboard. Play cuts to the Foyer,
  in front of the Concierge. `Config.Title.show` turns it off.
- **Rooms lit from the first second.** Every lamp in the house (334) is kept on every screen, so
  streaming never drops one: a fixture's model is kept whole, a lamp built into a room moves onto
  an unseen copy of its part in a small kept model, and a sorting table is kept whole whatever its
  size (the game finds its lamp by name to dim it). The Home Screen streams the Foyer and every
  room it shows in ahead of time.
- **The hotbar (the Satchel).** Roblox's own inventory is back: shown in play, put away at the
  tables, under the Home Screen and while a panel is open. What's in it is decided by the server
  from the guest's saved data:
  - the Executive Suite's stun pistol, once it's taken from the Quartermaster. It fires only in
    the Suite's fight (aimed at the mouse, or the middle of a touch screen; every shot is judged
    by the server as before) and comes out into the guest's hand when the fight starts;
  - a decoy, while one is packed or carried and not yet thrown (thrown only in the hallway);
  - the brainrots in the squad, then starred curios, rarest first, seven at most.
  A brainrot or curio is held up on a disc in its colour. Clicking it asks the server to flex it
  (only what's in that hand, no more than once in three seconds, sent only to guests within 160
  studs): it pops up big over the guest's head with its name and rarity, a burst in the colour of
  their Victory Flourish, and a shimmer. Nothing in it can be dropped.
- **Lights Out's cards.** Graphite glass with a neon edge (a new "neon" panel mood). The lamp-out
  card: the bulb flickers and dies and smoke rises, the place stands big, then who or what put it
  out, the Keys held and the lamps still lit. The result card: the evening's top three on a podium
  (your own name in neon), your Keys, points and the pot. The last lamp's card is crowned, its rays
  turning, the pot counted up, with confetti. In play, the lamp count sits in a neon pill and the
  tab your parcels go to wears a neon edge.
- **The street in neon.** MAISON NOIR in pink neon over the door, NOIR blade signs on the corners,
  ice-blue light along the kerb and pink along the foot of the house, six chrome bollards ringed in
  neon, and a velvet-rope lane up to the steps (only the posts are solid). One light more.
- **Piano in the lobby only.** The Foyer keeps its grand piano. The tables and quiet rooms play a
  downtempo list, the Ballroom its own dance list, and the Vault, the Suite, the Terrace, the
  street, the club, the boutique and the island a street list (trap, R&B, chill hip-hop): 24
  APM-licensed tracks from the Roblox library, levelled to the same loudness.
- **New guests start with the attractions, not sorting.** Start here's steps are Meet the
  Concierge, Pick an attraction and Build your fortune. Its second key, the Concierge's first
  offer, the tour's last card and the first-visit key all say Show me the attractions (the Maison
  Directory). On a first evening the what's-next line is the first attraction not yet tried (Steal
  a Luxe first). A guest who has played any attraction is no longer guided as new.
- **The Concierge knows the whole house.** The tour's Library stop is the Grand Auction (Tête-à-Tête
  is long gone); the Executive Suite's stop names every way to an invitation and the hotbar's
  pistol; the Suite's names its cases and visits. Five new answers: the Grand Auction, brainrots,
  the hotbar, making your Suite yours, and looks. A long list of choices scrolls, so the card
  never runs off a phone's screen.

## Build 79 — Gems only from Robux, a grander house, a brisker walk

- **Gems come only from Robux.** Nothing in the house pays Gems for playing any more: Gems come
  from a Gem pack's receipt, the owner's own gift, a trade with another guest, or an auction bid
  returned. Every balance already held stays, and every Gem price is unchanged. What used to pay
  Gems pays Gilt: Steal a Luxe pays a piece's worth (no Gems on top); the Basement's Treasury chest
  (400 Gilt the day's first clear, in full; 120 after), the Executive's prize (600 Gilt, in full)
  and the island's five pearls (100 Gilt more, in full); Ballroom wins (+50 Gilt each); the Grand
  Prix winner (240 Gilt); every tenth level ((10 + level/2) x 40 Gilt more); the Evening Calendar
  (220, 400 and 1,500 Gilt where Gems were; 1,900 on later sevenths); the daily streak (200, 600,
  1,200, 2,400 Gilt); the holiday games (Gilt only; Santa's gifts are Gilt, a heap of Gilt or a
  trove of 500 to 750, odds 70/28/2, shown). A purchases test reads the server's source and fails
  if anything but a receipt, the owner's gift, a trade or an auction bid grows a Gem balance.
- **A grander Maison.** The Grand Scale is 2 (from 1.6): every room, doorway, stair and ceiling a
  quarter bigger, furniture its own size. The Grand Prix circuit keeps to the road in front of the
  bigger house (it follows the kerb). Same parts and lights as before.
- **A brisker walk.** In the house, on its street, on the island, in the Grand Ballroom and at the
  holiday games, guests walk at 30 and run at 42 (from 24 and 34), so a room takes no longer to
  cross than it did. Steal a Luxe, the Basement's obby and the Executive Suite keep the pace their
  guards, gaps and timings were set for (24 and 34). The movement watch knows both.

## Build 78 — Steal a Luxe triples, the Basement turns over, the Executive fights fair

- **Steal a Luxe, three new wings** off the Garden Hall: the **Drop Room** (streetwear, a loft up
  the stairs, the roof and its helicopter), the **Garage** (show cars, the van by the roller door)
  and the **Secret Stash** (behind a panel opened by a loose gold bar). 39 plinths, 21 new pieces,
  grades Common to Exclusive and holiday-only Limited, with labels over Rare and up. Lifts take a
  hold that grows with size, grade, worth and reach (Quick Hands shortens it); every piece comes back
  to its own plinth five minutes after it's lifted, and a guest can't lift a piece they banked again
  sooner in any server (kept with their ledger). Eleven sweeping cameras, an Alert and a lockdown
  with reinforcements, the Strongroom's laser grid, guards that search. Three ways out (car, van
  +5%, helicopter +10%) and three side jobs a run. The HUD moved to the bottom left.
- **The Basement turns over every five minutes**: the House Course, Double Time, Blackout and The
  Gauntlet (crushers, a second sweep, a launch pad to a hidden ledge). A run keeps its course to the
  Treasury; everyone is told before each turn. Two secrets per course, each course's own best time.
- **The Executive Suite**: every attack wound up where everyone can see it (a ring, a lane, a ring
  under him) and said on screen; his dash hurts in its lane; a finale at his last 30%; a letterboxed
  look at him on the way in, his lines as captions; the extraction (the lift within a minute, +2,500
  Gilt).
- **Music per mode** from licensed Roblox library tracks: a heist (and its alarm), an electronic
  course, the Suite's dark ambient, the boss's score.
- **Street luxury**: the new wings in concrete, graphite, black chrome and neon with the stud
  texture on what's displayed; every attraction's entrance in the Maison restyled (stud-textured
  graphite piers, chrome, the attraction's own neon); **The Drop**, a street-luxury cosmetic line in
  the Boutique (Robux through the existing tier products, two for Gilt), style only.
- New Commissions: side jobs in Steal a Luxe, getaways by van or helicopter.
- Owner analytics events for Steal a Luxe, the Basement and the Executive Suite (wings visited,
  lifts, banks by way out, falls, secrets, phases reached, exits).

## Build 77 — every way in answers one press or one tap

- **The attractions' ways in work.** Each glowing arch's prompt asked for a 0.3-second hold, but
  the house's own prompt cards showed no hold, so a quick E did nothing; and a tap on a card let
  go after one frame, so on a phone a held prompt could never be finished. Now every way in is a
  single press or tap, and a prompt that is held (a Basement lift, an Executive terminal, the safe)
  says **HOLD E** on its card, fills with gold while it's held, and a tap or click on the card holds
  it for the guest the whole way. (The cards also let go of their prompt's signals when they go.)
- Tests: the client suite's fake prompts now hold as Roblox does (triggered only after the whole
  hold), and a tap on a card is checked for an instant prompt and a held one.

## Build 76 — How to play in plain words, tonight's table back, a fair Lights Out, the Terrace dressed

- **How to play, in plain words.** *Basics* says what the game is (a grand house full of games:
  earn Gilt, grow your Fortune, become the wealthiest guest) and the first five minutes: see every
  game (**Open it**: the Directory), start with Steal a Luxe (**Take me there**), or sit at a table
  (**See how**: the sorting, step by step), then spend it (**Shop**). *Rooms* lists every way into
  a locked game, numbered: the Executive Suite's three (finish the Maison Basement; carry 8,000 or
  more out of Steal a Luxe in one trip; or buy one from the Quartermaster for 25,000 Gilt), then
  the free stun pistol and the lift; Luxury Island's (reach the rank of Tycoon, then buy the Island
  Key at the Jet Lounge). *Gilt & Shop* explains Gems and the Fortune (the Wealthiest boards count
  only what's earned, never what's bought).
- **Getting into the Executive Suite, step by step.** The Quartermaster's card: a line at the top
  saying what's left, then *Step 1 · Your stun pistol* (free), *Step 2 · An invitation* (how many
  you hold, each way numbered, *3. Buy one here* with its price), *Step 3 · The lift*, then the
  optional gear. A locked game's closer look in the Directory: *How to get in*, every way numbered
  with this guest's own progress beside it (the deepest stage reached, the best trip, Gilt in hand
  against the price; a ✓ by a way already met), then what comes after. The lift's refusals and
  the Concierge's answer say the same, plainly.
- **Tonight's table is back.** Its **Play** key looked for tables in the old timed rooms (gone
  since the attractions took their doors), so it always answered that every table was taken. Now
  it seats the guest at a free Salon table, played under the night's own rules and clock, the
  same pieces for everyone; after the try the table carries on as the Salon's own. Its labels say
  how it plays (*A gentle clock*, *A brisk clock*) instead of naming rooms nobody can walk into:
  the table's title, tonight's card, the Foyer's board, the title screen and the Register's odds.
  Its runs no longer post to those rooms' old boards, and the Boards panel no longer has their tabs.
- **Chronos Defiance is off the Shop's page.** It's only ever offered when a timed table's clock
  runs out, and no table offers one today, so its card could never be bought (and never was: a
  purchase outside its moment is refused).
- **Lights Out is fair** (this changes what can be sold): nobody playing an evening can buy
  sabotage or Shields. Guests watching send them, the whole room sees who did, and every table
  starts with one Shield, free.
- **The Terrace, dressed for a quiet evening:** a warm teak deck where guests sit, café parasols
  with real sloped canopies (eight panels on brass ribs, not a flat disc), olive trees in stone
  urns, and two lanterns at the way in. Nothing new stands in a path, and the house stays inside
  its part and light budgets.
- The launch guide (a separate document) walks through the whole launch: products by exact name
  and price, the store page, testing, launch day and after.

## Build 75 — the Maison Directory, first-visit guides, the house's words brought up to date

- **The Maison Directory** (the gold **▶ Play** key, first at the top right; the Menu's first tile;
  or ask the Concierge to *show me every game*). Every game in the house on a card of its own:
  Steal a Luxe, the Maison Basement, the Executive Suite, the Grand Ballroom, the Grand Auction and
  Luxury Island. Each card has its picture (one of the house's treasures in its own colours), its
  name, a short line, whether it's **open** to you or **locked** (dimmed under a lock, its line
  saying what opens it), how far you've come in it (hauls and your best, the deepest stage,
  today's Gilt in the hall, invitations held), and *Closer look*. Pointed at, a card lifts and its
  edge brightens; pressed, it gives; the one last looked at keeps a gold edge.
  - **A closer look** (over the cards, which come back as they were): how it plays in three steps,
    what it pays, **how to open it** with the house's real figures (an invitation: clear the
    Basement, a haul of 8,000, or 25,000 Gilt; the Island Key: Tycoon, then 25,000 Gilt or 250
    Gems), and the ways there: **Take me there** (to its room), **Walk me there** (the Concierge's
    gold arrows; nobody is moved) or **Go in**, standing at its door. Inside another game or at a
    table, the keys are dimmed and say why. ✕, Back, Escape or B close it.
  - Every open, locked and figure is the server's (AttractionAsk `directory`); nothing a card says
    opens a door. Asking never changes anyone's record. What's on in the house (an event, a
    holiday) is shown on a ribbon across the top.
  - Fits every screen: laid out from the size its words are really set at (larger on a phone), as
    many cards across as leave every name on one line, each picture beside its words; on a phone
    on its side the last row scrolls up into view. The closer look is in two columns where the
    screen is wide, so its keys are always in view.
- **The first time in each game, a short card says how it works** (checkpoints and purses in the
  Basement, the alert and the code in the Executive Suite, the bag and the guards in Steal a Luxe,
  the pearls and the toast on the island, the stages of the Grand Ballroom). It sits at the top of
  the screen, clear of the thumbstick and the jump button; *Got it* puts it away, and it goes by
  itself after a while. Once ever: the server keeps the note in the record's one-time flags. The
  same for the Vault (how a collection is kept) and the Grand Auction (how bidding works, inside
  its own screen).
- **The Grand Auction looks like an auction house.** Round the rostrum in the Library: a velvet
  backdrop under a brass pelmet, two lots on marble pedestals under glass, each in its own pool of
  light with a brass lot plate, a rope line on brass stanchions open in front of the rostrum, and
  bidding paddles on the dais. Only the pedestals are solid; the way to the rostrum and the duel
  tables is clear.
- **What to do next** now points to the games you haven't tried yet (Steal a Luxe, then the
  Basement, then the Grand Ballroom), with *Take me there*; then your best run in the Salon.
- **Brought up to date.** *How to play* no longer lists the old timed rooms (they became the
  attractions' rooms): its rooms page has the Salon, then **the games** in the Directory's own
  words, each with Go. The Foyer's door tags name the Luxe Lounge, the Basement Stair and the
  Executive's Anteroom (no more "opens at round IV"). The Concierge's answer on Basement skips
  gives the prices by stage.

## Build 74 — the Executive Suite rebuilt, brainrots with character

- **The Executive Suite, rebuilt.** The hallway is a gallery: black marble and an oxblood runner
  edged in brass, navy silk over walnut panelling, a coffered ceiling with opal pendants,
  paintings with picture lights, busts on plinths, sconces over the code terminals. The code door
  is a vault door (a brass wheel, bolts and bands, which go with it when the code is in). The
  Office has walnut floors and a navy rug, marble pilasters, bookcases, the bodyguards' double
  doors, a marble fireplace with club chairs, the drinks cabinet, crystal chandeliers, the city at
  night through mullioned glass, a partner's desk with a banker's lamp, the Executive's monogram
  over the lift, and generators in brass cages. Every piece of decoration is invisible to shots
  and to the guards' eyes, so the game plays exactly as before.
- **Steal a Luxe.** A finer limousine (hood, roof and pillars, chrome, a raised boot over lit
  velvet), a black-and-white marble chequer in the Garden Hall, softer chandeliers, a moodier
  Strongroom.
- **The Maison Basement.** What waits below each part looks like what it is: spilled wine, the
  furnace's cracked lava, an inky abyss, a sea of gold coins. **Skips cost more the deeper the
  stage**: 25 Gems at stage 1 and 15 more each stage after (235 at stage 15), or Robux skips:
  one for a stage in the first part, then two, three and four. The card shows this stage's price
  before anything is spent.
- **Brainrots with character.** While you stand still, your brainrot does its own trick (dancers
  dance, the quick ones spin, the grand ones bow, the musical ones sway, the rarest flip) with a
  bubble over its head; left long enough it dozes; it jumps for joy when you earn Gilt. Legendaries
  wear a gold halo, Mythics and Secrets a crown. Your own one's tricks make a small sound.
- **Music in the attractions.** The cocktail piano on Luxury Island; the jazz trio in Steal a Luxe,
  the Basement and the Executive Suite (all from the house's own licensed playlists).
- **The private jet, a real flight.** Nine seconds (any key skips): club seats with pillows and gold
  piping, white orchids and champagne on ice, a divan and the galley's decanters, the flight's map
  on the walnut bulkhead; outside, clusters of cloud, a sea of cloud below and a low gold sun (the
  moon flying home). The cabin speaks as you go ("Champagne is served", "Beginning our descent"),
  the camera turns from the cabin to the window, and the island's piano starts in the air.
- **Luxury Island at dusk.** Tiki torches along the top of the sand and either side of the pier,
  their firelight given on each guest's screen (brightest on a moonlit evening).
- **The jet in Ivory & Gold.** A new free livery and the default for every guest (Maison Noir stays
  free too): ivory lacquer and a gold cheat line, with a nose that narrows to a point. The
  overwater villas have teak-framed windows, a door with its lamp and a teak pergola over each
  deck; the yachts, hull windows, a swim platform and chrome rails.
- **The Basement, dressed.** Oak racks of bottles in the Wine Cellar; copper pipes, red valve
  wheels and gauges in the Boiler Room; walls of safe-deposit boxes in the Old Vaults; stacked
  gold in the Treasury Depths; a warm sconce in every stage. Checkpoints are a glowing border
  round the pad with a brass medallion, not a slab of colour.
- **The Long Gallery, lit.** Brass sconces between the paintings, walnut wainscot, a runner edged
  in brass down each gallery.
- **Fixes.** On phones, the Fortune plaque no longer sits over the scores while you sort, and the
  table's first-time hint grows to fit its words. Three badge descriptions trimmed to fit their
  cards.

## Build 73 — Luxury Island, the Grand Ballroom and Maison Prestige

- **Luxury Island** (the Jet Lounge on the Terrace): the private island by jet, for guests who hold
  the **Island Key** (the Tycoon rank, then Gilt or Gems, the price shown first). Villas and plunge
  pools, the day's five pearls on the lagoon's floor, the Sunset Lookout's toast (more with
  friends), six postcard spots, the Pearl Exchange's Suite pieces, jet liveries and island lights.
- **The Grand Ballroom** (the great doors at the far end of the Ballroom): a hall of its own with
  **Luxury Trivia** (eight podiums, quicker answers score more), **the Runway** (a theme each show,
  guests walk and vote), **the Daily Arena** (one of three challenges each day), a **dance floor** with a
  DJ booth and a jukebox the guests vote on, **photo sets**, the **Exchange** (trade stands), the
  **gallery** (your latest badges framed on the walls, and the hall's still to earn) and the **Hall
  of Fame**'s six boards, read from every server.
- **Maison Prestige**: ten laurels earned from Badge Book points and, from the fourth, a great deed.
  Nothing is ever reset. Titles, nameplate laurels and borders, the Laurel Flourish, rings of light,
  and Suite and Vault pieces.
- **Racing**: timed laps on the Grand Boulevard and the new Coastal Circuit, every gate and lap
  checked on the server's clock; all-time, weekly and friends' boards; racing ranks that paint the
  stripes of any car you drive; the Records card; Join the next race from anywhere.
- **The Vault's display**: four featured curios under domes in the Vault, an arrangement, the
  collection's completion by family ("So close: 2 to go"), the last forty arrivals, and who may
  look round (everyone, friends, only me).
- **The Suite's look**: seven themes (Gilt, Gems, the Island Key or Prestige; the price shown
  first), and who may visit (friends, invited friends only, nobody), with invitations.
- **The Boutique**: every offer says whether it's **permanent**, **timed** (and how long), **one
  use** or **at once**; a **Preview** before buying; Gilt purchases ask once more with the price.
- **The daily streak**: days in a row make every Gilt count a little more (up to 30%), with Gems
  at three, seven, fourteen and thirty days. A toast says where it stands and what tomorrow brings.
- **The holidays inside the attractions**: pumpkins, firs and presents, hearts, clovers, eggs and
  more, set round wherever you come in. On your own screen only, never in the way.
- **Colour**: each panel has its own palette (amethyst for the Ballroom, sea for the Island,
  emerald for curios, ruby for the Boutique...) and a few of its own objects at rest in the corner.
- **Trading money**: Gilt and Gems can be part of a trade, with limits (see `ECONOMY.md`).
- **The owner's LIVE OPS page** now has **Trend Watch**: what guests did most today beside
  yesterday, from every server, and the owner's trend ideas (approve, decline, remove). It reads no
  outside source and says so. Researched notes and the borrowing rules are in `TRENDS.md`.

To set up after publishing:

- **Two jet liveries** aren't offered until their products exist: create developer products for
  "Jet Livery: Midnight Aurora" (reference 149 Robux) and "Jet Livery: Sovereign Gold" (reference
  349 Robux) and put their ids in `ProductConfig.luau` (`jetAurora`, `jetSovereign`, `Id = 0` now).
  Every other livery is for Gilt or Gems and works now.

## Build 72 — become the wealthiest

Sorting is no longer the point: **build your fortune, master the Maison, become the wealthiest.**

- **Your Fortune** (under the Gilt bar): Gilt, Gems, your collection, your Suite and your Estate,
  counted by the server; ten wealth ranks; the Wealthiest boards (this house, this week, all time),
  which rank earned wealth only. Great feats are told to the house, the greatest to every server.
- **Steal a Luxe** (through the Velvet Room, now the Luxe Lounge): a residence of three wings,
  guards who notice, chase and catch, a getaway car to bank at; upgrades for Gilt; Stride trained on
  the Lounge's treadmills (faster in the residence only).
- **The Maison Basement** (the Obsidian Room, now the Basement Stair): a sixteen-stage obby down to
  the Treasury; checkpoints, purses, best times on the boards (all time, week, friends); a stage
  skip for Gems or Robux that's never timed and never pays.
- **The Executive Suite** (the Midnight Room, now the Executive's Anteroom): by invitation (earned,
  or for Gilt; never chance, never Robux); the Quartermaster's sidearm (free) and gear; the security
  hallway, the code door, and the Executive in three phases.
- **The Grand Auction** (the Library): three one-of-a-kind lots a week (and the season's), bid for in
  every server at once; bids reserved, refunded when beaten, delivered when won.
- **The Concierge**: a tour of every destination and how the money works; finds any place (gold
  arrows on the floor, or there at once if you ask); answers questions with the house's own numbers;
  says what to do next; shows guests from before what's new, once.
- **Objectives**: the Evening, Week's and new Season's Commissions, now mostly about the attractions.
- **The owner**: whoever owns the experience on Roblox (the user, or the owning group's owner),
  checked on the server and followed when it changes; admins the owner appoints (the house's fun,
  never the owner's own controls); an audit log; **LIVE OPS**: the holiday calendar in the house's
  time zone (daylight saving included), previews and starts.

The economy's numbers are in `ECONOMY.md`.

To set up after publishing:

- **The Robux stage skip** isn't offered until it exists: create a developer product named
  "Basement: Skip a Stage" (reference price 19 Robux) in Creator Hub and put its id in
  `ProductConfig.luau` (`basementSkip`, `Id = 0` now). The Gem skip works without it.
- **LIVE OPS' time zone** is `America/New_York`; change `Config.LiveOps.timezone` (any zone in
  `LiveCalendar.ZONES`) and `Config.LiveOps.regions` for the holidays the house keeps.

## Build 70 — what's new

The plan for growing the game, put into the game:

- **Hook new players fast: a welcome bonus.** A brand-new guest earns **double Gilt for their first
  30 minutes of play** (`server/Newcomer`, `Config.Newcomer`). A chip at the left counts it down,
  and Start here says so. The clock only runs while they're in the house. Only guests whose first
  visit is now get it; players from before it began don't. The server applies it like every other
  boost, inside the usual cap.
- **Bring players back: Welcome back.** A returning guest gets one tidy card a few seconds after
  arriving (`UI/WelcomeBack`):
  - tonight's present, with **Open**;
  - what their brainrots earned while they were away, with **Collect** (paid there and then);
  - **New in the house**: three short lines about this build, shown once per build
    (`Voice.WhatsNew`; the server remembers which build each guest has seen).
  It replaces the separate calendar pop-up and brainrot toast. On a phone on its side it keeps to
  the essentials so it fits. With nothing to say, there's no card.
- **More fun with friends, and something to show off.** After a Grand Prix race the results card
  has **Invite a friend** (a friend who follows it lands by the cars) and, for a win, **Share**
  (Roblox's own capture sharing, only where Roblox allows it).
- Admin and Mega Abuse scheduling stays yours: plan them from the Owner Console as before.
- Checked: `tests/shop.luau` (the welcome bonus: who gets it, double Gilt, the clock, the end),
  `tests/guests.luau` (news told once per build, never on a first visit), and the client run
  (the card on desktop and small phone, Collect and Open, the chip, the race card's keys).

## Build 69 — what's new

- **Admin and Mega Abuse throw a party in the Foyer**, on the beat of the music (`World/AbuseParty`):
  the chequered floor turns into a disco floor (six patterns, a new one every few bars), light runs
  up the Grand Stair, the balusters bob, the ceiling's coffers lift off and turn, a mirror ball
  throws beams, the brainrots dance in a conga, confetti cannons and sparks go off. Mega Abuse
  does it all harder.
  - **The Gold Tile:** every so often one tile in the Foyer turns gold, with a countdown. Stand on
    it in time for Gilt.
  - **The Piñata:** it hangs in the Foyer; everyone hits it together (a bar shows how close it
    is). Everyone who helped gets Gilt when it bursts, the last hit a little more. The server
    counts every hit (reach and rate checked), and pays.
  - At a table, the table joins in without getting in the way: bulbs chase round its edge, the
    lamp changes colour, the pieces waiting their turn hop and the case marks sway.
- **Sorting is livelier:** every fifth right piece in a row sends a wave across the six cases
  (bigger at ten and twenty), and a good round ends with one.
- **Tips:** a slim line at the foot of the screen, one at a time and at most every 75 seconds,
  never while sorting, seated or with a panel open: how to start, the 1 to 6 keys, what's on now
  (Admin Abuse, the Grand Prix, the Ballroom, a holiday), the Shop, the Suite. A tap puts it away.
- **The left dock shows what's live:** a small LIVE tag on Watch the fireworks and on a holiday's
  key while it's on, and a one-time word beside it the first time.
- **The holidays are the real thing.** The hidden pickups are now modelled: love letters with a wax
  heart (and a stamp on the back), four-leaf clovers, painted eggs, presents, pumpkins, turkeys,
  and the golden prizes (a heart of gold with Cupid's arrow, a pot of gold, a golden bell). The
  Foyer's floating hearts and shamrocks and Easter's butterflies are 3D too. The event strip says
  how many are left and whether the golden prize is still out.
- **The Grand Prix is a night race** (`World/CircuitDress`, drawn on each screen, so it costs the
  house's part budget nothing):
  - the cars: wide haunches, twin stripes, racing numbers, tailpipes, diffusers, five-spoke rims
    with red calipers, a glow under the sills; an engine you hear rise with the speed, and tyre
    smoke and a squeal through a bend taken too fast;
  - the circuit: edge lights that chase the cars during a race, four gold boost pads (a short
    surge past top speed; the server's checks still hold), red-and-white barriers round the
    hairpins, boards along the far wall, the infield mown in stripes with the name across it, a
    podium that shows the first three after a race, chequered flags at the line, and the
    **Timing Tower** on the building opposite with the live standings and the result;
  - driving: the view widens with the speed, speed lines at pace, a shake at the start and on a
    boost, and callouts when you gain or lose a place (*Up to 2nd*, *Into the lead*). Drivers in
    a race hear driving music (`Config.Assets.AbuseMusic.race`).
- Small fixes: the Gilt bar fits beside the keys on small phones; the event strip no longer blinks
  every second as its clock ticks.
- Checked: `tests/shop.luau` (the Gold Tile and the Piñata: reach, rate, payments), the client run
  on desktop and small phone (the party, the table, the tips, the dock, every holiday's pickups and
  count, the dressed cars and circuit, boost pads, the tower, the podium, race music), and 3D
  renders of the Foyer party, the holiday pieces and the circuit.

## Build 68 — what's new

- **How to play, at the top right.** A key between Shop and Menu opens the whole game in plain
  words, on five pages: *Basics* (your first five minutes, step by step), *Sorting* (the six
  cases, pictured, and how a round works), *Rooms* (every place: what it is, how it works, what you
  get, and a **Go** key that takes you straight there), *Gilt & Shop*, and *Extras* (the Grand
  Prix, the Ballroom, the Library, curios and brainrots, holidays, events). A new guest is pointed
  to it once. Go keys move you on the server, from a fixed list of places only, never from a table,
  a seat or a car (`server/Travel.luau`).
- **New guests appear right in front of the Concierge**, just inside the front door, facing the desk (Talk shows at once).
- **Faster on foot, phones included** (walk 24, run 34: phones have no run key).
- **The Grand Prix** (an add-on, like the brainrots): eight ultra-luxury cars on the street, free to
  drive any time (E to drive, F to ride along). Races keep hours like the Ballroom: open five
  minutes, a 50-second countdown from the first Race, closed ten minutes after. Three laps against
  the house's chauffeurs; Gilt for the top three, Gems for the winner (10 a day at most). The
  server checks every lap (sectors in order, no car faster than a car can go).
  - Robux, prices always shown: **Open the Grand Prix Now** (39, opens it for everyone) and **The
    Private Garage** (199, two cars only its holders drive; they drive exactly like the rest).
  - The owner's **Open the Grand Prix** (Owner Console and House controls): closed, it opens now;
    counting down, the race starts in a few seconds.
- **Gradients everywhere.** Black and gold, richer: a warm glow into deep black on every panel,
  real gold keys. The Grand Prix wears racing red and carbon; each holiday its own colours
  (Halloween, Thanksgiving, Christmas, Easter, St Patrick's).
- **Simpler sorting.** No rival's line under the cases. Tonight's table is no longer a second prompt
  on every chair (where it was pressed by mistake): it's chosen on purpose, from its card or How to
  play, one try a day, and after it the table simply carries on. No more rehearsals.
- **The Wardrobe scrolls** on every screen, two to a row on phones, each colour dot beside its name.
- Checked: `tests/races.luau` (new: driving, hours, the owner's skip, the garage, prizes and
  cheats), the purchases, the tables (one try, then the room), and every screen on desktop, small
  phone, phone and tablet.

## Build 67 — what's new

- **The tables never freeze, and sorting is endless.** The freeze in the Salon after round XIX
  (the table empty, *0 pieces left*, and no next round): the server threw away any table message
  that landed within 30 ms of the one before it, and two often land together (a quick sort, or a
  burst after a lag spike on a phone). A filing thrown away left the server waiting on a piece the
  screen had already put in its case, so the round never ended. Now:
  - every message is read (RemoteGuard's bucket still keeps floods out);
  - filings that land together are taken in turn, the minimum gap apart, in the rooms, the
    Library and the Ballroom alike, so a piece sorted right never jumps back out of its case (a
    flood beyond six at once is still refused, and answered);
  - a filing the table can't take (a shut case, the clock just run out) is always answered;
  - the screen watches for an answer that never comes (a filing, *Next round*, *Another run*):
    after 2.5 seconds it asks the server where the table stands (`sync`) and puts itself right —
    pieces back on the felt or into their cases, the key pressed sent again, the round's card
    shown again, a deal it missed laid. In the Library and the Ballroom a filing with no answer
    goes back to the felt. And if a round's card ever fails to open, the next round is dealt
    rather than leaving the table waiting on a key that isn't there.
- **Endless rounds read right.** Roman numerals go on properly (XL, L, XC, C, CD … MMMCMXCIX), and
  the header's figures shrink to fit their plaques (a score in the millions, round XXXVIII). Where
  even the smallest size can't hold one (a phone held sideways), a round shows in figures (38)
  and a score is shortened (12.3M).
- Checked: every room played sixty rounds running with each lift and filing landing together
  (`tests/tables.luau`, new); before the fix every room froze in its first round.

## Build 66 — what's new

- **Every product you made is on sale.** Three of the products in Creator Hub weren't being found
  by the game, so nobody could buy them: *Santa’s Season Pass* and *Salute: Santa’s Flyover* (typed
  with a phone's curly apostrophe, ’) and *VIP Velocity Elite Pass* (the game looked for "VIP
  Velocity Elite"). Names now match whatever marks a phone types (curly quotes, long dashes, a
  hard space, a space at the end), and "VIP Velocity Elite Pass" is VIP Velocity Elite. Checked
  against the game's live list of developer products: all 43 are found.

## Build 65 — what's new

- **A natural look.** The keys down the left are tiles of warm dark leather with a fine brass edge
  and a soft shadow, their icons drawn clean in each key's colour, softened, and their names in
  ivory: no neon glass, no glow, no sweeping light. Every icon in the game is now a clean solid
  line (no neon halo), never thinner than two pixels on any screen. Every panel sits on a soft
  shadow instead of a gold glow, its gold edge is still (it no longer turns), and headings are
  warm ivory-gold rather than chrome.
- **New guests know what to do.** Until a guest has had the Concierge's tour or played two
  rounds (`Guests.needsGuide`, saved as `flags.toured`), on every visit:
  - the gold arrow leads them to the Concierge (for up to 20 minutes), and over him it says
    *Follow the gold arrow to him*, then, close by, *Tap Show me the house* (or Press E / X);
  - his key reads **Show me the house**, and speaking to him offers the tour first (not the whole
    menu);
  - the card under the keys says **Start here · Talk to the Concierge**;
  - **Start here** opens once, just after the welcome: the game in three plain steps (meet the
    Concierge, sit at a table, sort each treasure into its case for Gilt) with **Show me the
    way** and **Straight to a table**.
- **The Introduction, where a new guest sees it.** After a guest's first banked run in their first
  week, once a session: its pieces, its price and its real limit (the first week only), with
  **See it** (the Boutique, on its page) and **Not now**. The Double Gilt card then waits a couple
  of runs more, so two offers never come one after the other.
- **Suites stay private the moment someone steps in** (checked every frame again, as promised).

## Build 64 — what's new

- **The sorting table in the middle of every screen.** On phones with rounded corners or a camera
  cut-out, Roblox's camera view is only the safe middle of the screen while the sorting screen
  covers all of it, so laying it out by the camera's view pushed the table to the left. It now
  measures the screen it draws on, stands in the middle of it, and keeps as far in from both
  edges as the unsafe part reaches on either (a test stands in a phone like that).
- **The Gilt bar folds away.** The **‹** key beside it (or **Settings → Gilt and Gems bar**)
  shrinks it to a small pill of your Gilt alone; tap the pill for the whole bar again.
  Remembered, like the keys down the left.

## Build 63 — what's new (phones, tablets and every screen)

- **The keys down the left, smaller on a phone.** Collection, Trade, Wardrobe, Gems, Suites and
  Invite take about half the room they did, with names you can read.
- **Fold them away.** The small **‹** key beside them (or **Settings → Keys down the left**)
  hides them, and it's remembered; a small **KEYS ›** tab brings them back. The event keys never
  hide: **Watch** the fireworks, and the holiday's (the Sleigh, Turkeys, Treats, Gifts, Eggs,
  Home) stay on screen under the tab.
- **Never over the table.** The keys and the Friend Boost step aside whenever the sorting screen is
  up: they now look for themselves four times a second, so nothing can leave them lying across
  the cloth (they could on a phone that sat down before the keys were ready).
- **Friend Boost clear of the jump button.** On a phone or tablet it stands above Roblox's jump
  button, measured where the button really is (the old spot mixed up screen pixels and the UI's
  own, smaller units, so it sat on the button).
- **Every screen checked.** The client tests now run as a small phone, a phone, a big phone, a
  tablet, a laptop and a desktop (`lune run tests/client.luau full <folder> phone`), and what they
  showed is fixed: pieces on the sorting cloth never pile up on a small screen (they may sit over
  the line of instructions rather than on each other), the Menu's names are never cut off (a step
  smaller, or two lines; two columns on a tablet), and the Evening Calendar says *Day 3* where
  *Evening 3* won't fit.

## Build 62 — what's new

- **Admin and Mega Abuse, bigger and cleaner.** Heavy bold titles with a gold and hot-pink shine
  and a glowing outline, punch-in pops, a soft shadow, rays of light turning behind the words,
  confetti cannons from both corners, shockwaves, light bursts and lens streaks at the drop. The
  realm shift warps in with light from the edges; the end-of-night card counts each number up;
  the curtain call is velvet and gold. Nothing scrambles, nothing reads like a terminal.
- **The Evening Calendar** (Menu → The Evening Calendar, and offered by itself on arrival): one
  free present a day, seven to a week, the seventh the best (its first time, the curio *The
  Seventh Evening*). A missed day loses nothing. Every present is shown exactly before it's
  opened; nothing is random and nothing is sold. Its own Badge Book ladder (1, 7, 30, 100).
- **Badges point the way.** Every badge card says how many you have of how many, and the next
  badge on the same ladder with a bar of how far along you are.
- **Curios show your set.** Every find says *New to your collection* (or *One more for your
  shelf*) and how many of its set you hold, with a bar filling to it.
- **Anti-cheat** (`server/Integrity`, `Config.Integrity`): the server watches how every guest
  moves. A teleport, a run faster than anyone can, or a flight is put back where it was at once,
  and finds nothing for a few seconds (holiday finds, Gold Rain coins, treasure keys). Never
  caught: the house's own teleports (seats, trips, the sleigh, the Suite, the Vault lift), anyone
  seated or held still, everyone while one of your effects is on, and **you, the owner**. Someone
  else's screen asking for the owner's controls is refused and noted.
- **Faster:** the street's weather, companions, brainrot walkers and auras move in one call to
  the engine, and only near the camera; 252 fewer book parts on the shelves.

## Play it, sell it, host it, feel at home in it

- **Playing, in Studio and live.** Press **Play** and you're your own character at once: Roblox's
  own camera (zoom right in or out) and controls, walking from the first second. Studio shows the
  build in the bottom-left corner and prints it in Output (`[Maison] Build 33 ...`), so you can see
  Studio has the latest code. The live game plays the intro over the house (any key skips it);
  the old title screen is off (`Config.Title.show`). Roblox never spawns anyone by itself
  (`Players.CharacterAutoLoads` is off in the Rojo project and at the very top of the server), so
  nobody lands inside the Foyer's floor behind the front doors; every guest is placed in the
  Foyer, in the light (`Config.Movement.firstArrival = "street"` brings back the walk in from the
  street on a first visit). Guests and staff stand at 80% of Roblox's size
  (`Config.Movement.guestScale`), and the house itself is built **Grand**: every room, wall,
  ceiling, doorway and stair is opened out by `Layout.SCALE` (1.6 times as wide, deep and
  tall as drawn) while the furniture keeps its true size and moves with its room
  (`World/Grand`), so the Foyer, the rooms, the Ballroom and the Suite have far more space
  around every table and chair. Each staircase has an unseen ramp along its nosings, so every
  guest walks up it smoothly; what stood flush against a wall still does, what stood on a piece
  of furniture moves with it, and the table lamps' cords run up to the higher ceilings
  (marked by the builder with `GrandHang`). The Suite's own furniture is built a size up
  (`Layout.SUITE_FURNITURE`, 1.2) and keeps its drawn distance from the walls it stands against,
  grown with it; its fireplace and front doors are built after the house is grown, at their true
  size (`World/SuiteFinish`). Guests walk at 17 (28 running) and the staff at 13 to cross the
  bigger rooms, and the camera may pull back to 64 studs (`Config.Movement.cameraMaxZoom`). Every part of the house starts on its own, so one that fails
  is reported in Output and never stops anyone from walking in, and a separate safety script
  hands back Roblox's own camera, controls and prompts if the house's client ever doesn't start.
- **The sorting screen: the Jeweller's Desk.** A mahogany desk with brass corner guards, a
  green leather top tooled with a double gold border, the house's crest and the figures on
  brass-edged plaques; the six cases are jewellery drawers, each in its own colour of velvet,
  with an engraved brass name plate and the count on its plinth. A brass ribbon for a run of
  correct pieces; a sweep of light across a drawer's glass as a piece goes in; the word grows
  with the run (Correct, Great, Excellent, Perfect, Legendary).
- **Type.** One type scale across every panel, set crisp: panels are plain frames (no
  CanvasGroups, which blur text), keys never squeeze their letters, and panels sit below the
  keys at the top of the screen. Build 56: every word on screen is set in **Gotham** (Roblox's
  `GothamSSm`), headings in **Michroma**, a wide display face, in capitals and gold metal;
  quotes stay in Playfair italic. The big moments (*LEVEL UP!*, *MEGA ABUSE*, the show's titles)
  are the sans at its heaviest: no cartoon face anywhere. Settings → Lettering: **Future** (the
  default), Editorial, Book or Ledger.
- **The look of the house** (Build 56, "2070"):
  - **Panels** are solid black glass with a soft gold glow round them, a fine gold edge that
    catches the light and slowly turns (still with Settings → Movement: Still) and a line of light
    along the top; primary keys are gold metal, the others glass.
  - **The dock** down the left: glossy keys in their own colours (Collection C, Trade T,
    Wardrobe V, Gems, Suites, Invite) with a glow that breathes and a shine that passes now and
    then; they lift under the pointer and sink when pressed. While a fireworks show is on, a
    seventh key, **Watch**, sits under Invite (**Back** while you're watching): never in the middle
    of the screen.
  - **The events strip**: capsules of black glass under the Gilt bar, the headline in gold metal
    with a live light; Admin and Mega Abuse never show the house a clock. While the strip is up,
    notices ("You caught ... +72 Gilt") come in at the foot of the screen, never over it, and the
    card of what to do next steps down if a narrow screen brings the two together.
  - **The round card**: in the grade's own light (Flawless rose-gold, Immaculate gold, Polished
    champagne, Steady blue, Cleared copper), gold brackets at its corners, a band of light that
    reads it in, the grade as a glass badge, the heading on one line, the tally counting up line
    by line, and the keys under it; it fits a small screen.
  - **The Register**: each piece in its own vitrine (a spotlight from above, a lit plinth, the
    real model turning on it, its edge in the piece's light: gold for the house's pieces, blue for
    the season's, violet for the Mythics), pieces not yet found in shadow; "3 OF 5 FOUND" on every
    page; your standing large, with bars to the next; tiles for pieces, badges and nights; the
    Commissions as cards with their progress.
  - **The Vault**: tall vitrines with four shelves of softly lit glass, gold lines of light up
    their front corners and along their feet, and a lit ceiling with a spotlight inside each; the
    Mythics' violet vitrine in a ring of light set in the polished black floor, under a shaft of
    light; lines of light up the walls and round the ceiling; the round vault door (now opened out
    with the room as one piece, its wheel and bolts the right size for it) in a halo of light
    behind a soft laser grid (light only); gold motes drifting in the air; and *THE REGISTER*
    glowing over the Archivist's desk. (The house stays inside its part budget for phones: the
    Salon's books are a touch wider, so its shelves hold fewer, larger spines.)
  - **Studs**, quietly: the pavement and the kerb outside the front doors carry Roblox's classic
    studs (`Kit.studs`; Roblox only draws them on plain Plastic, so those two blocks are Plastic in
    their own dark colours). Nowhere else.
  - **Perk chips** (Luck, decrees, revives, piano time) are glass capsules with a point of colour.
- **The Meme Takeover's fifteen editions** (Build 57; `shared/MemeTakeovers`,
  `World/MemeTakeover`): each time you play it, the server picks an edition you haven't seen in
  your last six shows. Each has its own colours, cast, boss, music and words, and its own way
  through the acts: the opening (a siren of colour, a glitch, a 3-2-1 countdown, or the lights
  going out), the entrance (a portal, a drop from the ceiling, a fountain, a march, a swirl), the
  dance (a conga, a tornado, orbits, a stadium wave, a bounce on the beat, a dance-off, a wobbling
  tower), the rain (little memes, or stars, coins, sweets, snow, bread, notes, or bubbles rising),
  the boss (laser eyes, a stomp that sends a ring of light across the floor, a spin, a split into
  copies that circle and merge, a halo of light), the chaos (a frenzy, zero gravity, a rainbow,
  slow motion and then the drop) and the finale (a burst, an implosion, a freeze that shatters,
  rockets, a bow, everything turning to gold). The editions: *The Classic*, *Cosmic Memes*, *Neon
  Glitch*, *Solid Gold*, *Disco Inferno*, *Frostbite*, *Jungle Jam*, *Sugar Rush*, *Retro
  Arcade*, *The Royal Court*, *Deep Sea Disco*, *Pastry Panic*, *Midnight Owl*, *Teatime
  Tornado*, *Panda Piano Party*. The captions are big heavy letters in the edition's colours with
  a dark edge, the first with the edition's name over it. Same price whichever comes; nothing in
  it is a prize.
- **Big words never land on the HUD** (Build 58; `UI/Objective`): the card of what to do next
  (top right) steps aside while something bigger holds the screen (the Meme Takeover, an
  effect's big words, Admin Abuse's arrival card and gifts, a headline, a badge coming in) and
  comes back quietly after. The Meme Takeover's captions and the effects' big words stand under
  the bar at the top and clear of the keys down the left.
- **The holidays** (Build 59; `World/HolidayFX`, `World/HolidaySets`, `Config.Holidays`): when
  one begins, black bars close in on every screen and its title comes up in its own colours
  (*Happy Halloween*, THE ALL HALLOWS' HUNT, and what to do), a chime sounds, its colours burst
  round you, and the house dresses itself from the ground up: the street front, the Foyer and the
  sky. Its own music plays (`Assets.HolidayMusic`), the light takes its tint, and the air fills:
  - **All Hallows'**: giant jack-o'-lanterns with friendly glowing faces at the steps and on every
    step, a row of them along the kerb, orange and violet lights under the three cornices, a great
    harvest moon in the sky with cartoon bats crossing it, a violet mist along the street; candles
    floating under the Foyer's ceiling, lights wound up its columns, fireflies. Waltzes from the
    Kids' Horror album. Nothing frightening.
  - **Thanksgiving**: autumn trees in red and gold either side of the door, hay bales, pumpkins,
    gourds and sheaves of corn at the steps, garlands of autumn leaves with warm lanterns under
    the cornices, the harvest moon; leaves wound up the Foyer's columns, harvest at their feet,
    leaves falling. A barn dance and Vivaldi's *Autumn*.
  - **Christmas**: a great tree on the pavement and another in the Foyer, hung with baubles and a
    winding string of lights under a golden star, presents underneath; candy canes at the steps,
    the street under snow, pine garlands and lights under the cornices, the northern lights over
    the house and a sleigh crossing the sky now and then; pine and lights wound up the Foyer's
    columns, snow falling. *Jingle Bells*, *O Christmas Tree*, the *Sugar Plum Fairy*...
  - **New Year**: balloons in gold, silver and black at the steps and in the Foyer, a glitter ball
    turning over the street and throwing beams, searchlights sweeping the sky, bursts of gold up
    there, champagne bubbles rising round you and gold confetti now and then. *Gala Premiere*,
    *Midnight Waltz*, *Auld Lang Syne*. (The countdown itself is still the moment: no title over it.)
  - **Valentine's**: two great hearts of light at the steps, rose and red lights under the
    cornices, heart lanterns rising from the street into the night, hearts floating under the
    Foyer's ceiling, roses wound up its columns, rose petals falling.
  - **St Patrick's**: the rainbow (down to the pot of gold while it's hidden, over the street
    after), giant shamrocks at the steps, green and gold bunting and lights under the cornices,
    clovers floating in the Foyer. An Irish jig and two Celtic reels.
  - **Easter**: giant painted eggs on the pavement, blossom trees either side of the door, tulips
    along the front, pastel bunting, butterflies, blossom falling, balloons and eggs in the
    Foyer. Vivaldi's *Spring*.
  - **The hunt**: every pickup glows in its holiday's colours and sparkles; the golden prize stands
    in a column of golden light with sparks rising up it, seen from across the house.
  Where the great pieces stand is in `Config.Holidays`; everything is built on each screen
  alone, untouchable, and cleared when the holiday ends.
- **Build 59: the sorting, the sounds, the dock, the shows, and every frame**:
  - **The sorting table** (`Table/SortScreen`): each room's leather in its own gradient (the
    Salon's emerald running to teal, the Velvet Room's wine, the Obsidian Room's graphite, the
    Midnight Room's navy, the Library's leather, the Ballroom's violet) with a cooler tone drifting
    slowly over it. The six cases are jewel cases, each lacquered in its own jewel (sapphire, ruby,
    emerald, aquamarine, amethyst, topaz) with a gold edge and a glow, on a lit plinth under a
    beam, the name in gold on dark glass and the count on a gold badge, light running across them
    now and then. A filed piece rises off the cloth and sails into its case on a smooth curve,
    trailing light in the case's colour; the case rises to meet it, a ring of light runs out from
    its plinth and its count ticks over. A held piece follows on a smooth spring; dealt pieces
    glide down onto the cloth. The 62 illustrations are glossier, with a rim of light and a
    contact shadow under every silhouette (`tools/art/pieces.py`).
  - **Sounds**: the twelve-second crowd cheer is gone everywhere; a two-second flourish of chimes
    takes its place, and the fanfares, shimmers, the choir and the gong are trimmed and fade out.
  - **The dock**: big keys, two by two, readable on a phone.
  - **The Meme Takeover**: its own score in every edition again (*Swing With Me*), staged like a
    film: black bars for the opening and the finale, a dance floor of light and six beams lit on
    the music's own beat, confetti cannons at every act, the room quaking on the big hits, the
    boss coming down a pillar of light with the camera looking up at it, a supernova to end.
  - **Things only Gems buy** (the Gem Shop opens on them): **companions** floating at your
    shoulder for everyone to see (Fox Kit, Snow Owl, Panda, Velvet Bunny 250; Golden Swan, Royal
    Corgi, Moon Butterfly 500; Unicorn, Little Dragon 1,000; The Crown Jewel 2,500), **table felts**
    for your own sorting table (Aurora Silk, Sakura, Ice Palace 500; Liquid Gold, Galaxy Velvet
    1,000; Obsidian Fire 2,500) and **guide trails** (Diamond Dust 250; Phoenix, Nebula 500;
    Prism 1,000). Prices sit at 250, 500, 1,000 and 2,500, so every Gem pack buys something whole
    with nothing stranded. (Since Build 79 Gems come only from Robux, the owner's gift or a trade.) Kept for good, one of each worn at
    a time; the server checks every purchase and every wear.
  - **The Concierge walks** on the tour (its walk plays in step, with a sway from foot to foot)
    and **the Pianist sits on the bench**, never sunk into it.
  - **The Golden Transformation** (see *Suite spectacles*) and **the holidays** (above), rebuilt.
  - **As grand as each screen can take** (`Quality`): every show asks how much to draw (sparks,
    flakes, lights, pieces) from the guest's graphics level, their Glow and sparks setting and the
    frame rate as they play: down quickly when frames drop, back up slowly as they recover. The
    house's always-on work is lighter too: the lamps flicker fifteen times a second rather than
    every frame, the case clock's hands move twice a second, one system turns the staff's heads
    (two were both setting every neck every frame), the street's weather is shown or hidden only
    as you pass the door, another guest's Suite is checked four times a second, and the screen's
    effects are worked out four times a second (at once when one is switched on).
- **A welcome for every guest, on their own screen** (Build 56; `UI/Welcome`, `Config.Welcome`):
  as they arrive, **WELCOME** lights up letter by letter in gold, with their name under it, on a
  band of dark glass between two lines of light; a sweep of light crosses it, gold sparks burst
  out, a soft chime plays, and a ring of light and gold sparkles open round their feet. Only they
  see it (it's made on their screen; nothing goes to anyone else). A returning guest sees
  **WELCOME BACK** and their name, shorter. It waits for the intro, never covers a table or Admin
  Abuse's arrival card, and goes after a few seconds by itself. With Settings → Movement: Still,
  just the words. (Not for you: your own *WELCOME BACK, AJKR* is the Owner Console's. To see a
  guest's, test in Studio with Test → Clients and Servers, 2 players, and look at Player2's
  window.)
- **A gold arrow to the Concierge** on a guest's first evening (`World/ConciergeGuide`): the
  Concierge shows new guests round and teaches the game, so a first-time guest is pointed there.
  Over the Concierge: *THE CONCIERGE · Talk to learn the game* and a gold chevron bobbing under it
  (seen from anywhere in the house); on the floor in front of the guest, three gold chevrons
  pointing the way, lit in turn like runway lights; and when the Concierge is out of view, a gold
  arrow at the edge of the screen turning to point at them. Close by, the floor arrows go and the
  line says how to talk (*Press E to talk*, *Tap Speak to talk*, *Press X to talk*). It's done
  when they speak to the Concierge (with a little chime), start the tour or sit at a table, and it
  goes by itself after three minutes (`Config.Welcome.guideMinutes`). Only that guest sees any
  of it.
- **A message from AJKR arrives with a ping** (Build 56): a headline or an announcement across
  every screen comes in with a quick two-note ping, like a phone's notification (a short synth
  blip from Roblox's licensed library, `Assets.LibrarySounds.notify`), never a fanfare or a horn.
  (The Owner Console's *WELCOME BACK, AJKR* keeps its fanfare: that's for you alone.)
- **Owner notices** (Build 56): a real fault still shows in the owner's red panel. Roblox's own
  services having a moment (saving in Studio, the live leaderboards' "MemoryStoreService:
  InternalError") is a calm *house note* instead, once each, that leaves by itself; and a
  leaderboard store that fails rests a while (a minute, then two, four... up to half an hour) and
  the boards show the server's own scores meanwhile (`server/Gate`), so Studio's Output isn't
  filled with red. The keys' start-up guard now counts from the moment your character arrives, so
  a slow start in Studio no longer warns "The keys weren't up after 8 seconds".
- **The guide on the sorting screen.** Pick a piece up and, in the rooms that help you (the Salon
  and the Velvet Room at once, Obsidian after a moment, never in Midnight), a thread of gold light
  runs from it to its case with sparkles twinkling along it and a brighter pulse running toward
  the case, the case lights up, and a gold arrow bobs over it. A carried piece sheds a few
  sparkles in every room. It follows Settings → The guide (Show the way: Always / After a moment
  / Never; Trail: Sparkles / Ribbon / Comet / Runway / Case only; colour; pace) and Glow and
  sparks. A trail bought in the Boutique or won in the Ledger colours it, and a table style and a
  lamp you wear colour the sorting screen's cloth, its edges and its lamplight.
- **Ways to spend Robux**, all style, spectacle or gifts, never score:
  - **Salutes** (a brass card on the piano, and a Salutes tab in the Boutique): a moment bought
    for the whole house. Gold confetti over every guest (75: a burst, then slips of gold foil
    turning over and over as they fall, glinting, right at any time of year), an encore with a followspot on you (125: its beam seen in the
    air, rose petals falling round you, applause), every lamp flaring in a wave from wherever you
    stand, each chandelier throwing off glints of crystal (175), the full pyromusical over the
    whole estate (299), the Grand Salute: all of it, announced in every house (599), or the
    Midnight Finale: ten great golden numbers and a bell for each on every screen, midnight's
    chimes in a flash of light, then the biggest show the house fires (999). The giver's name goes on the Tonight board, with a gold star on
    their nameplate for half an hour. Also offered after you keep the last lamp.
  - **Always here**: seven staples always on the Boutique's shelves, beside the daily six and the
    week's two; seventeen more pieces (felts up to the Gilded Baize at 599, lamps, threads,
    nameplates, card backs, flourishes, Suite pieces).
  - **Gifts**: any piece for another guest; **give the Gold Key** to someone; admire a guest and
    choose them a gift from what they'd like.
  - The Gold Key now also opens **the Terrace all year**.
  - **Five more** (Build 30), on one receipt processor and purchase ledger with everything else
    (how it all works, and Roblox's limits it's built around: [`MONETIZATION.md`](MONETIZATION.md)):
    - **God-Mode Luck** (199): 2.5× Gilt and Ledger pages for 30 minutes of play; buying again
      adds 30 more; the time only runs while you're in the house (a chip counts it down). Never a
      score or a Mythic's odds.
    - **Chronos Defiance** (49): when the clock runs out in the Velvet Room, Obsidian or
      Midnight, a card offers +15 seconds for ten real seconds (the countdown waits while
      Roblox's purchase window is open). One per round, three per run; the boards keep your score
      from before the revive, and Gilt counts the whole run. A revive bought too late is kept for
      the next run.
    - **Emperor's Decree** (149): write a line (or choose one of the house's), see it exactly as
      Roblox's filter returns it, then proclaim it: gold on every screen in the server for 8
      seconds under your display name and @username. One every 20 seconds per server, one every
      2 minutes per guest, logged for moderation.
    - **Megalodon Rainmaker** (699): gold rains on the server: every guest gets 150 Gilt (once
      per rain, guests arriving during it too), the buyer 500 more, and everyone sees *"NAME
      triggered MEGALODON RAIN!"*. Rains take turns, two minutes apart.
    - **VIP Velocity Elite** (499, a game pass, or the same as a developer product): 1.5×
      walking and running and a gold trail, for good; both switch off in Settings → Your perks.
  - Every remote a guest's screen can call is rate-limited and checked on the server
    (`Config.RemoteLimits`); a screen can only ever name a product, never a price or an amount.
- **AJKR, everywhere** (Build 55): whatever the owner does in the house, it's **AJKR** doing it,
  never the Roblox username: headlines, giveaways, gifts, the nameplate (*👑 OWNER 👑*, AJKR),
  chat (*👑 AJKR* in gold), boards, trades, decrees, notices, the opening and the credits
  (`shared/Names`, `Config.Admin.ownerName = "AJKR"`). The owner is still recognised by UserId
  (`Config.Admin.ownerUserId = 8722595934`), never by a name, so changing the Roblox name changes
  nothing. Nobody can pass for AJKR: a guest whose display name reads as AJKR (*A.J.K.R*, *ajkr_*)
  is shown by their @username instead. The stored picture of your avatar is gone from the cards
  (a gold **AJKR crest** in its place); see *Your avatar* below for where it still appears.
- **The Owner Console** (Build 51): when you join, the screen says *WELCOME BACK, AJKR* and the
  Owner Console opens by itself: every power as a big tile, in nine groups down the left
  (**Abuse, Effects, Holidays, Events, Players, World, Message, Powers, More**). Reopen it with
  the gold **👑 Owner** key or **;**. **ALL SERVERS** (on by default) or **THIS SERVER** at the top
  decides where events, effects, headlines, giveaways and gifts go. Only your account has it: the
  server checks the UserId on every request, so nobody else gets anything whatever their screen
  sends. When you arrive, your server sees *👑 AJKR IS IN THE SERVER! 👑*, your nameplate
  says **OWNER**, and everyone there gets the **Met the Owner** badge.
- **The owner's powers are AJKR's alone** (Build 56): the account **XxxXxxX_77797** (display name
  AJKR), UserId **8722595934** (checked with Roblox's users service), and nothing else:
  - The server compares UserIds, never names: a guest called *XxxXxxX_77797* or *AJKR* on another
    account gets nothing (and is shown by their @username). A username can change and a display
    name can be copied; the UserId never changes, so if you rename your account your powers stay
    with you, and whoever takes your old name later gets none of them.
  - No fallbacks: not the account or group the experience belongs to, not a group's rank. With no
    UserId set, nobody has the powers.
  - The *owner* mark on a guest (`MaisonAdmin`) is given only by that same check; the server never
    reads it to decide anything, and on a live server the house never takes a guest for the owner
    because of it.
  - A Config on the Creator Dashboard can't change who the owner is: `Admin.ownerUserId` and
    `Admin.studioFirstPlayer` are locked in the code (`LOCKED` in `shared/Config`), whoever
    else may one day help run the experience.
  - In Studio, your own account is the owner as live. Testing with Studio's pretend players
    (Test → Clients and Servers: Player1, Player2, who have no real account), the first one in
    stands in so the panel can be tried (`Config.Admin.studioFirstPlayer`). A real account that
    isn't yours never does, even in Studio (a friend in a Team Test gets nothing).
  - The Owner Remote runs only from your GitHub repository (only accounts with write access can
    run a workflow, and you're the only one), with your Open Cloud key stored there as a secret.
  - **Abuse**: **TONIGHT'S SHOW** (Build 55): **🎲 SURPRISE ME** (a different night every time)
    or **◀ ▶** through all 55 nights to choose one; then Admin Abuse Night (15/30/60 min), **MEGA
    ABUSE** (faster surprises, two at once more often, realm after realm, a giveaway every few
    minutes, the Mega Abuse Medal for everyone there), countdowns (big numbers on every screen,
    then Admin Abuse, Mega Abuse, a giveaway or a surprise), and **Stop everything**.
  - **55 nights, so no two Admin Abuses are the same** (Build 55; `shared/AbuseNights`): every
    Admin Abuse is one of 55 nights, from *The Classic* and *The Midas Heist* to *Cosmic Takeover*,
    *Brainrot Apocalypse*, *Frostbite Frenzy*, *Retrowave '86*, *The Glitch*, *Midnight Agent*,
    *Carnival Night*, *The Final Boss*, *Wild West Showdown* and *King of the House*. Each night
    has its own:
    - **opening** (12 kinds): the transmission, a 3-2-1 countdown, a blackout with one spotlight,
      the screen cracking, a vault door, hyperspace, a hijacked signal, velvet curtains, BREAKING
      NEWS, a hacker's terminal, a portal, a bass pulse; and the camera flies out to one of five
      views of the house;
    - **title** landing its own way (6: slammed, dropped, stamped letter by letter, zoomed,
      split, a buzzing neon sign), in the night's **colours** (14 palettes);
    - **realm** (15: the gilded night, the cosmos, sugar rush, the Midas realm, neon city, the
      abyss, frostbite, the inferno, cloud nine, the mainframe, cherry blossom, retrowave, the
      wild, the storm, the golden sands);
    - **surprises**: its own list, in its own order, at its own pace, sometimes two at once, each
      effect in one of its **93 looks** (2 to 5 per effect: *ICE COMETS*, *GOLDEN AURORA*,
      *NEON TORNADO*...);
    - **music**, **twist** (giants, tiny guests, quickstep, featherlight...), **hunts** (gold
      rain, the treasure hunt, the parade), how often your **gifts** come, and **finale** (6:
      fireworks, a gold shower, closing credits starring the guest and AJKR, a supernova, a
      confetti storm, a curtain call), always ending on each guest's haul.
    The same night, in every server: one number (the night's seed) decides everything, and it
    travels with the command, the Owner Remote's run, the schedule and the game's live record. So
    every server plays the same night with the same surprises at the same moments, and a server
    that opens halfway through joins in step. Effects you switch on one at a time get one of their
    looks the same way.
  - **Admin Abuse is a show** (Build 54; `server/AbuseShow`, `World/AbuseShow`,
    `World/OwnerCameo`, numbers in `Config.Admin.show`):
    - **The opening**, on every screen: cinema bars, the night's own opening (*TONIGHT: THE MIDAS
      HEIST*), *AJKR IS ABUSING THEIR POWERS* (Mega: *HAS BROKEN THE MULTIVERSE*), a riser, the
      house's music falling away and the camera flying out over the street. At 3.75 seconds,
      **the drop**: a white flash, the title, a shockwave, confetti, a sonic boom and air horns,
      and the night's music starts. Guests at a table get the same over their sorting screen (the
      camera stays). A guest who arrives later is welcomed (*YOU ARRIVED DURING ADMIN ABUSE!*,
      with tonight's night under it).
    - **Your avatar** (Build 55): shown only on the nights made for it (*King of the House*,
      *AJKR's Army*, *The Colossus Rises*), about 300 studs tall behind the house, dancing, ringed
      in gold, a crown of light over your head, searchlights sweeping up at you. It's rebuilt from
      your look **as it is**: what you're wearing in the server (else your Roblox avatar) at the
      start of every night and every five minutes, so a change of outfit shows up. Prefer it
      never, or every night? `Config.Admin.show.giant` = `"never"` or `"always"` (default
      `"rare"`).
    - **Your hologram**: whenever you cast a surprise, switch an effect on or start a giveaway, a
      card slides up at the foot of every screen (over any panel, over the sorting screen) with
      the AJKR crest, saying what you did by that look's own name, with your line for it (*☄️ ICE
      COMETS! Heads up!*). And when you walk into a server, everyone already there sees you wave
      hello.
    - **Realms** (Mega Abuse): every 90 seconds or so (quicker on a wild night, slower on a calm
      one) the whole house
      moves to another realm, with a *REALM SHIFT* glitch and its name, its own colours and glow,
      its own air round every guest and its look on the sorting screen.
    - **Your gifts**: every 75 seconds (45 in Mega Abuse; each night sets its own pace) a
      gift from you appears on every guest's screen, with a golden box falling beside them; **OPEN
      IT!** (or walk into the box) within 25 seconds. The server checks it's theirs and still
      open, and pays **40 Gilt** (multiplied like all Gilt: ×2 in Admin Abuse, ×3 in Mega). The
      **third** gift opened in one night gives **the Admin's Crown**, a new Legendary curio (once
      ever; after that, 150 Gilt instead). It says what's inside before it's opened: nothing
      random, nothing paid.
    - **The finale**: when it ends, the night's own finale, then each guest's haul (the Gilt they
      won, gifts opened, golden pieces, realms visited, effects seen); you wave goodbye.
  - **Effects** (24, on every screen round every guest; nobody sorting is moved, nobody is hurt):
    rocket launch, dance party, lightning storm, brainrot storm, confetti cannons, shockwave,
    spin, **meteor shower, black hole, aurora, galaxy sky, UFO abduction, blizzard, earthquake,
    rainbow mode, bubble party, gold wave, fire & ice, blackout, tornado, fireworks finale, titan
    meme, zero gravity**, and **the owner's army** (Build 54: twelve copies of you drop from the
    sky in a ring round every guest and dance round them). Build 54 made the meteors twice the
    size with streaks of fire, a giant one every seventh (sonic boom), scorch marks, thrown rock
    and dust; the black hole three discs of fire, a ring of light, the night pulled in and
    stretched, and a supernova at the end; light rising up the UFO's beam; and every effect's
    name lands with a gleam. Each is a **switch** (Build 53): tap it and it stays on, with **ON** on
    its tile, until you tap it again; switch on as many as you like together, and **Every effect
    OFF** ends them all (so does Stop everything; Build 55: the effect's fireworks too, at once,
    with no rocket still climbing, while a guest's own Salute fireworks carry on). Each effect
    has 2 to 5 looks (93 in all), and the server picks one, the same in every server. Effects
    that move guests (the rocket, the shockwave, the spin, the black hole, the UFO, the tornado,
    the earthquake...) come round again in waves every few seconds (`Config.Admin.fxWaves`); the
    rest simply stay. Guests who arrive while one is on see it too.
  - **At the sorting tables** (Build 53), so nobody sorting misses out: while Admin Abuse or an
    effect is on, the sorting screen itself carries it, drawn on the felt round the pieces (the
    galaxy's stars and a ringed planet, meteors, the tornado's funnel, snow, the UFO's beam, the
    blackout's spotlight, every one of the 23, plus Admin Abuse's and Mega Abuse's own), with a
    ribbon saying what's on (in Mega Abuse, the realm too). Each deal at a room table gets **golden pieces**, chosen by the
    server: 1 while an effect is on, 2 in Admin Abuse, 3 in Mega Abuse; each glows gold, and
    filing it in the right case pays **+40 Gilt** (`Config.Admin.table`). In **Mega Abuse all
    Gilt is tripled** (Admin Abuse's Golden Hour doubles it). Scores are never touched.
  - **Every server** (Build 53): with **ALL SERVERS** on, what you switch on is also written to
    one small record (`MaisonSchedule` → `live`) that every server reads every 30 seconds
    (`Config.Admin.liveCheck`), so a server that missed the message, or opens later, joins in for
    the time left: Admin Abuse, Mega Abuse, events and effects alike. Stopping is written there
    too, so nothing comes back on by itself. Build 54: every command carries the moment it was
    given, so Admin Abuse and events end at the same moment in every server, and an older command
    arriving late (two servers writing at once) can never undo a newer one; a server that opens
    during a countdown to Admin Abuse counts down with the rest.
  - **Music** (Build 53): while Admin Abuse is on, a run of dance tracks plays in place of the
    house's music (Mega Abuse: dubstep and drum and bass); while an effect is on, its own (the
    galaxy, the aurora and zero gravity: something cosmic; the meteors, the black hole, the
    tornado and the storm: something epic; the dance party: disco; the blizzard: winter; the gold
    wave: a brass fanfare; the blackout: spy jazz). Whichever was switched on last plays; when
    all are off, the house's music comes back. See *Music and sounds* below.
  - **Holidays**: the All Hallows' Hunt (pumpkins, bats), the Turkey Trot (turkeys that run from
    you), the Gift Drop (presents and snow), the New Year Countdown (ten seconds, the year's
    biggest fireworks and 200 Gilt for everyone), Sweethearts (love letters, hearts), the Lucky
    Clover (clovers, and a rainbow down to the pot of gold) and the Egg Hunt. Each find pays Gilt
    and a curio to keep; one golden prize per hunt, in a column of golden light. Each dresses the
    whole house on every screen (see *The holidays* below). On the real day
    (Halloween, Thanksgiving, Christmas, New Year, Valentine's Day, St Patrick's Day, Easter; the
    day in UTC, like the Nightly) the house runs its own for the first ten minutes of every hour
    (`Config.Admin.holidayAuto`).
  - **Events**: everything below, plus **Double XP**.
  - **Players**: **giveaways** (250/1,000/5,000 Gilt: one guest in each server wins, drawn on
    every screen, never you), Gilt for everyone, **the Owner's Token** (a curio from you, once a
    day each), bring everyone, freeze, the guest list.
  - **World**: the time of day; dress the house in any season.
  - **Message**: **headlines** across the top of every screen (ten ready-made, or your own words,
    always through Roblox's filter) in gold, red, rainbow, ice or green; announcements; a summons.
  - **Powers**: fly, ghost, invisible, speed, super jump, size, go anywhere.
  - **More**: the schedule, Salutes and Suite shows, and the classic House controls below.
- **The Owner Remote** (outside the game, every server): the same powers from your phone or a
  computer, sent to every live server through Roblox Open Cloud, **whether or not you're in the
  game**: the servers do it themselves, and need nobody in particular in them. Each command is
  also written down in the game's own record (Build 54), so **servers that open afterwards join
  in too, even if no server was open when you sent it** (Admin Abuse and events for the time
  left, effects switched on, a countdown to Admin Abuse with the rest of its time). Three ways,
  one setup:
  1. **Make the key** (once): Creator Hub → **Open Cloud** → **API Keys** → **Create API Key** →
     name it *Owner Remote* → **Access Permissions**: **messaging-service**, choose **Maison
     Noir**, tick **Publish**; then **Add API System** → **universe-datastores** (Data Stores),
     choose **Maison Noir**, tick **Read Entry**, **Create Entry** and **Update Entry** (and
     **Create Data Store** if it's offered) → **Security**: add IP `0.0.0.0/0` → **Save &
     Generate Key** → copy. (A key you already made: open it → **Edit** → add the
     universe-datastores part → **Save**; the key itself stays the same, nothing to change on
     GitHub. Without it, commands still reach every open server, and the run says so.)
  2. **Give it to GitHub** (once): this repository → **Settings** → **Secrets and variables** →
     **Actions** → **New repository secret** → name `ROBLOX_OPEN_CLOUD_KEY` → paste → **Add**.
  3. **Use it**: **GitHub** (phone or computer): **Actions** → **Owner Remote** → **Run workflow**
     → choose from the list (78 powers; effects say **ON**, and **Every effect OFF** ends them)
     → for Admin Abuse, Mega Abuse or a countdown to them, **night** picks one of the 55 (or
     leave it on *🎲 Surprise me*) → **Run workflow**; every server does it about half a
     minute later, the same night in every one. **The Owner Remote page** (the artifact): tap a power, **Send to every
     server** (it starts the same workflow through claude.ai's GitHub connector). **PowerShell**
     (instant, on a computer): `irm https://raw.githubusercontent.com/aarokemrajsponax-cpu/robloxexperience1/claude/nice-brown-a88p9r/remote.ps1 | iex`
     (it asks for the key once and keeps it, encrypted, on that computer).
  4. **Test it** (Build 56): choose **🔔 Test the remote** (the page's TEST group, or the same
     choice on GitHub) and send. Nothing happens in the game: every open server notes in the
     game's record that it heard it, and GitHub's run (**Actions** → **Owner Remote** → the newest
     run) reads the answers back: *The test arrived: 3 open server(s) heard it*. If nobody is
     playing there's no server to answer, and the run says so (that's fine: everything you send is
     written down for the next server that opens). If the run fails at once with *Add the
     ROBLOX_OPEN_CLOUD_KEY secret first*, step 2 isn't done yet.
  The game listens on the topic `MaisonRemote` and checks each command against its own lists
  (a known effect, event, amount, headline...) before doing anything; typed headlines go
  through Roblox's filter. Each command carries its own id and the moment it was sent, so a
  server that hears it twice (the message, then the record) carries it out once. The list of
  powers is made from the game's own (`python3 tools/remote/build.py` after changing events or
  effects); `tests/remote.py` runs the workflow's script and the PowerShell remote against a
  pretend Roblox.
- **House controls** (the owner's classic panel, from the console's **More** page): the pages
  below.
  - **Effects for everyone** (Powers, at the top; switches, this house or every house): **Rocket
    launch** (every guest shoots into the sky on a trail of smoke), **Dance party** (everyone
    dances under disco light), **Lightning storm** (forks of lightning round the house, thunder
    after), **Brainrot storm** (the house's memes pour from the sky round every guest), **Confetti
    cannons**, **Shockwave** (a ring of gold blasts out from you and throws guests near you back)
    and **Spin**. Nobody sorting at a table is ever moved; they still see and hear it. Nothing
    changes Gilt or a score. **Time of day**: midnight (the house's own), dawn, noon or sunset.
  - **Powers** (your own): **fly** where the camera looks (Space or E to rise, Q or Ctrl to sink;
    the thumbstick on a phone), **ghost** (through walls and floors, flying or walking), **speed** 1×/2×/3×/5×, a **super jump** 1×/2×/4×, any **size**
    (tiny, normal, giant, colossal), **invisible** (you and your name), **go anywhere** in one
    step (the street, the Foyer, the Salon, the Boutique, the Vault, the Library, the Ballroom,
    the Terrace, the Suite) or **to any guest** (Guests → Go to), **bring everyone** to you, and
    **freeze the house** (it thaws by itself after half a minute). Numbers in `Config.Admin`.
  Events (Golden Hour, Lucky Hour, the Page-Turner, a Night of Giants, a Night of Small Things,
  the Quickstep, Featherlight, Gold Rain, a Treasure Hunt, the Brainrot Parade, Disco Night, the
  House Party: every lamp in the house turning disco), in this house or every house, for
  5/15/30 minutes;
  any Salute for free; any Suite show on your own screen, free, to try it (Spectacle page:
  **Suite shows**); another season for a while; crown a Guest of Honour, spotlight, bring,
  gift Gilt to one guest or everyone, or show someone out; announcements (typed ones filtered by
  Roblox) here or everywhere; and a summons that invites guests in every house to join yours.
  Events change Gilt, Ledger pages and Mythic luck, never a score.
  - **Admin Abuse Night** (Events): every event at once (double Gilt, Mythic luck, the
    Page-Turner, gold rain, a treasure hunt, giants, the Quickstep, Featherlight, the Brainrot
    Parade, Disco Night, the House Party, a Night of Curios), for 15, 30 or 60 minutes. It opens
    with ADMIN ABUSE slammed onto every screen, air horns and fireworks, announced once; every
    screen shows one headline (ADMIN ABUSE NIGHT · 12 EVENTS ON · the time left) with a line
    turning through the events; and every minute there's a surprise for everyone (one of the
    effects above). Switch on **Every house** first to run it in every server.
  - **Stop everything** (Events, at the top): every event, the night's surprises, a freeze and the
    time of day back to normal at once (in every house too, with Every house on).
  - **Schedule**: pick an event (or Admin Abuse Night), a day and a time in your own clock and a
    length, then **Schedule**. Every server starts it on time, whether you're in the game or
    not, and for the hour before, every player sees "ADMIN ABUSE NIGHT STARTS IN 12:34" at the
    top of the screen. Cancel any from the same page. (Saved in a DataStore: in Studio, turn on
    Game Settings → Security → Enable Studio Access to API Services to try it there.)
  - Anything that breaks shows in a small red panel in the corner of your screen (only yours),
    so a screenshot is enough to say what went wrong. Studio's "can't save" errors
    (StudioAccessToApisNotAllowed) are folded into one line that says how to switch saving on:
    **Home → Game Settings → Security → Enable Studio Access to API Services → Save**. The live
    game always saves; this only matters in Studio.
- **Levels, the Gilt bar, badges and the Gem Shop** (Build 51):
  - **The Gilt bar**, top left while you walk: your Gilt (counting up as it comes in, with
    *+25* floating off it), your Gems, and your level with its bar of XP. It steps aside at a
    table and under any panel. Tap the Gems for the Gem Shop, the level for the Badge Book.
  - **Levels 1 to 100**, from how well you play: XP for every piece put away correctly, far more
    for a Flawless round (40) than a Cleared one (8), the Nightly, Library matches and wins, the
    Ballroom (120 more for the last lamp), events, and the first visit of the day. Each level
    pays Gilt (and Gems every tenth) once; LEVEL UP! fills the screen. Your level is the disc on
    your nameplate, its colour by tier (bronze, silver, gold, emerald, sapphire, ruby), with
    titles from Newcomer to Immortal; every tenth level is announced to the house. Double XP
    and an XP Surge make it faster. Numbers in `Config.Levels`.
  - **The Badge Book** (Menu → The Badge Book): **151 badges** in eleven groups (levels, the
    tables, nights, the Library, the Ballroom, your collection, Gilt and Gems, events and Admin
    Abuse, holidays, friends, secrets), each saying how to earn it and how far along you are.
    Earned in the game at once, with a card on screen. Any of them can also be a real Roblox
    badge: make it in Creator Hub (**Associated Items → Badges**) and put its id in
    `Config.Badges` under the same key (`rounds_100`, `holiday_halloween`, `metOwner`...).
  - **The Gem Shop** (the 💎 key on the dock, the Gems on the Gilt bar, or Menu): **12 auras**
    (a glow round you that everyone sees: gold dust, rose, emerald, frost, embers, starlight,
    velvet shadow, hearts, clovers, a crown of stars, galaxy, rainbow), **10 titles** (above your
    name), **Gilt Surge** and **XP Surge** (half an hour each), **Gilt for Gems** at a set rate,
    and the Cabinet's curios (six new ones). Every price is on the card before you choose;
    buying takes two taps (the price, then Confirm); nothing is random; the server decides it.
- **Feeling at home**: the Concierge remembers your last highlight, your milestones and who
  admired you; the table you use most carries your name while you're here and is offered as
  "your usual"; walk up to any guest and **Admire** them (R, or L1); sign the **Livre d'Or** once
  a night with a chosen line for the next guests to read.
- **Photo mode** (Settings → Photo): a free camera, depth of field, film grades, your gesture,
  and a clean capture with the MAISON NOIR mark, shared through Roblox.

## Where things live

| Folder | What |
| --- | --- |
| `src/shared` | Rules used by server and client: `Config` (every tunable number), `ProductConfig` (every product: price tier, reward, rules, how it's shown), `Catalogue`, `Seasons`, `Rooms`, `Deal`, `Scoring`, `Clock`, `Nightly`, `Settings`, `Speed`, `Voice` (every line), `Layout` (where everything sits), `PieceModels` (the 3D pieces) |
| `src/server` | `Main` boots it; `World/` builds the house; `Staff/` the Concierge and Doorman; `Purchases/` every Robux purchase (receipts, the ledger, the five products); `RemoteGuard` (rate limits); `TableService`, `Profiles`, `Boards`, `Season`, `LiveConfig`, `Analytics`, `Guests`, `Dialogue`, `Shop` |
| `src/client` | `Main` boots it; `UI/` every panel; `Table/` the table on your screen; `World/Ambient` (doors, weather, acoustics); `Camera`, `Sound`, `State` |
| `tests` | `run.luau` (the rules), `smoke.luau` (builds the house, dresses it for every season and walks it), `duel`, `ballroom`, `shop`, `purchases`, `client` (`harness.luau`: the fake Roblox the money tests share) |

## Build 150 — the Luxe Row: Steal a Luxe as the main game

Steal a Luxe becomes the game its name promises, built on the mechanics of the Roblox "steal"
genre with the Maison's own theme, pieces and names (nothing copied from any one game).

- **Your vault.** Every guest in the server holds one of twelve vaults on the Luxe Row
  (`server/Attractions/Row`, rules in `shared/LuxeRow`, gallery in `server/Attractions/RowBuild`).
  Its name is over the front. Everything on its plinths earns Gilt every second into its till,
  wherever its owner is in the house. Collect it on the vault's gold pad (paid in full, as the
  brainrots' tip jars are). The vault is saved with the guest. Away from the game it earns a fifth
  of its rate, for twelve hours at most.
- **The runway.** A Luxe piece comes down the red carpet every five seconds; buy it as it passes
  (Gilt only). The odds are on a board by the door and are exactly what's rolled: Common 55%,
  Uncommon 25%, Rare 12%, Epic 6%, Legendary 1.8%, Exclusive 0.2%. Any piece may come down with a
  Gold finish (4%): it earns and costs 2.5 times as much. Rarer pieces take longer to pay for
  themselves: a Common in about a minute, an Exclusive in about twenty.
- **Stealing.** Hold Steal on a piece in another vault, carry it home (you're slowed), and it's
  yours. Its owner tags you (gets within reach) and it goes back. Hold it 90 seconds or leave the
  Row and it goes back too.
- **Locks.** Step on your vault's red plate: lasers close its front for a minute, and anyone inside
  is put out. A vault is also locked for 30 seconds each time its owner arrives.
- **What keeps it fair.**
  - A vault can only be stolen from while its owner is in the Row to defend it. Away from the Row,
    it's closed.
  - A first visit's vault is safe for three minutes.
  - A piece just placed can't be lifted for eight seconds.
  - Nothing on the Row is sold for Robux.
- **Rival collectors.** Vaults no guest holds belong to twelve invented collectors. Their locks open
  and close on a cycle shown over each vault, and a piece taken from one is replaced 90 seconds
  later. The Row is worth playing even in a quiet server.
- **Plinths.** Eight to start; two more at a time for Gilt, up to sixteen. Sell a piece back for
  half its price.
- **The Residence.** The guarded house is through the Row's east arch. The finest piece of every
  haul banked there goes to your vault too, if a plinth is free.
- **Play goes straight to your vault.** The vault's screen (`client/UI/RowHud`) shows:
  - what the vault earns a second, the till, and the lock or the shield;
  - its plinths, and HOW IT WORKS: buy, collect, steal, lock, ticked off as each is done;
  - a banner for what you're carrying, and an alert in red when someone is stealing yours.

  A new guest's first win on the Row (a piece bought, or one stolen home) brings the welcome gift,
  as a first haul does.
- **Tests:** `tests/row.luau` (the odds, the prices, the gallery, buying, collecting, stealing,
  tagging, locks, the owner-away rule, saving, the time away, rivals, the Residence's haul) and a
  Row section in the client suite.

Tested automatically only (server suites; the client suite on desktop, phone and tablet). The Row
hasn't been played in Studio or by real players yet: the feel of the carry speed, the tag reach and
the lock length needs a live test.

## Build 149 — heist first: one promise, one marker, the heist's objective, CLAIM YOUR FORTUNE

The owner's brief ("The Maison Heist Experience", with a commercial section) asked for one
obvious central activity, Steal a Luxe, taught by playing it. `TRANSFORMATION.md` has the audit, the plan,
the roadmap and the commercial model written before any code changed. This build is its Phases 1
and 2: clarity, and the first heist.

- **The Home Screen** (`client/UI/Title.luau`, improved, not replaced):
  - its promise in a gold tag: **YOUR FIRST FORTUNE STARTS HERE** for a new guest, YOUR FORTUNE IS
    WAITING for anyone else;
  - the title, then one line: "Enter the Maison, steal incredible treasures, and build your fortune.";
  - **PLAY NOW**.

  A new guest sees nothing else: no purse, no secondary keys, no "Now showing" captions, no ticker.
  A returning guest also gets their Gilt and level (no Gems: they belong to the shop) and the Shop,
  How to play and Leaderboard keys. It lays itself out again once the house says who the guest is.
- **The Concierge's greeting**, for a first visit, one line: "Welcome to the Maison, {name}. Your
  fortune is waiting, and your first heist is ready." No lesson and no gift on arrival
  (`server/Staff/Concierge.luau`). The brief's exclamation mark was dropped: the house's voice
  test bans them.
- **YOUR FIRST HEIST · STEAL A LUXE** (`client/World/HeistGuide.luau`): a gold marker, seen through
  walls, with an arc of light from the guest's feet. It hangs over the Luxe Lounge's door, then
  over the heist's portal once in the Lounge, and says "Through this door" up close. The goal card
  says the same with **Take me there**, which walks the guest straight in. The marker goes for good
  with the first haul.
- **A calm house HUD** until the first haul is claimed (`client/UI/Root.luau`, `Root.setCalm`):
  - shown: Gilt, rank, the one goal and the top keys;
  - held back: the dock, House Tour, the gift timer, the hunt, the Hot Spot, Friend Boost, the
    events strip, perks, surges and the Shop key.

  The held pieces wait in a hidden holder the size of the HUD, so each keeps its place and its own
  module keeps running it. They come back where they were, at the latest five minutes after Play.
- **Gems and the season's currency** show in the Gilt bar only once the guest has some
  (`client/UI/GiltBar.luau`), for every guest. The Shop and Gem Shop still show Gems.
- **Inside Steal a Luxe** (`client/UI/LuxeHud.luau`):
  - the card's top line is the trip's **objective** with its progress. A first heist reads "Lift 3
    treasures · 1 of 3", then "Bank them at the getaway car"; any other trip reads "Fill your bag",
    then "Bank it at a way out".
  - a gold marker (`World/Waypoint`) stands over the nearest piece on a first heist, and over the
    getaway car once it's time to bank (on any trip, once the bag is full).
- **CLAIM YOUR FORTUNE** (`client/UI/HaulResults.luau`), after every haul, from the server's own
  figures:
  - YOUR FIRST FORTUNE / A RECORD HAUL / CLAIM YOUR FORTUNE;
  - the Gilt counting up, and what it added to the Fortune;
  - each piece in its rarity's colour;
  - a new best, new finds for the collection, a set completed, a new rank, the visit's side jobs;
  - **NEXT**: the next bag (said plainly once it's affordable), else the next rank.

  CLAIM sends the coins into the Gilt bar. The Gilt was paid at the car, so claiming moves nothing.
  A first haul waits for CLAIM; later ones go by themselves after 14 seconds. The server adds the
  side jobs, the best before and the next goal to the banked message (`server/Attractions/Luxe.luau`).
- **CAUGHT**: a short card with what the guards took back, the Gilt the side jobs already paid
  (kept), and one tip. It replaces the toast.
- **The first haul's celebration** (`client/UI/Celebrate.luau`) no longer has its "Spend it in the
  Boutique" key, and is shorter (4.5 seconds, from 7). Its results come next and say what's worth
  saving for; a shop key there pulled a brand-new guest away from them.
- **The gift after the first haul** (`client/UI/FirstSteps.luau`). Once the first haul is claimed,
  the house's welcome gift comes as its reward: choose your first brainrot, it earns while you're
  away. Then its jar's Collect, as before. The gift, its starter jar and its safety net are
  unchanged, and the server still decides who may have it. A returning guest who never chose it
  is offered it as they come in, as before. The three-card introduction (`UI/Tutorial`) is no
  longer sent; the module stays.
- **The heist funnel** (`server/Analytics.luau`, a new record version, v 3): Player joined → Play
  Now pressed → Spawned in the lobby → Greeted by the Concierge → First heist marker reached → First
  heist entered → First treasure lifted → First heist completed → First reward claimed → Second
  heist started → Collection or Suite opened.
  - Each step is logged once per guest, in order, by the server, from what it saw (or the screen
    said).
  - Guests from the old gift-first funnel stay out of it.
  - Every trip's end is a "Heist completed" custom event (how it ended, pieces, first or repeat,
    the Gilt), for the repeat-heist rate.
- **What's new** for returning guests: the results, the objective on screen, a calmer house, and
  Build 148's redecoration.
- **Not changed**: every system, the economy's numbers, the store. The brief's later phases
  (contracts, Suite and Vault goals, crews, the store's fairness changes) are in
  `TRANSFORMATION.md`, waiting for this phase to be watched with real new players.
- **Honest limits.** Checked by the automated suites only. The flow's pacing (how quickly a new
  guest reaches the door, whether the marker reads well in Roblox's own light) needs a Studio
  playthrough on a phone, and then five to ten real first-time players watched without help.

## Build 148 — a real house: ivory, walnut and stone instead of black

The guest said "you can tell they're AI created" about the models, and the owner asked for all of
it. The first thing to fix was measurable. In eight player's-eye renders of the house, **70 % of the
visible surface was darker than RGB 40**: black marble, black walls, black panels, black ceilings.
A real house of this kind is pale walls, wood and stone, with dark only as an accent. That
near-black everywhere read as generated.

- **New finishes** (`server/World/Kit.luau`, the shared palette, with the reason in a comment):
  - walls in ivory plaster (214, 203, 182), wainscot in walnut, a pale moulding colour and a
    dark-wood skirting;
  - the street front in pale limestone with lighter trim, beside red-brick neighbours;
  - velvets in burgundy and green with real colour instead of near-black;
  - black marble kept, but only for floors and accents.
  Each room keeps its character with its own colours: the Executive Anteroom in navy with white
  panel mouldings, the Basement Stair in charcoal stone, the Library in walnut with green baize,
  the Vault in plum, and pale ceilings in most rooms (the Library keeps a wood one).
- **Joinery** (`server/World/RoomShell.luau`, `carpentry`). Every room built by the shell now gets,
  on its inner walls:
  - a skirting board, proud of the wainscot;
  - a two-step cornice under the ceiling;
  - optional panel mouldings (5.2-stud frames) with gaps left clear for windows.
- **The Foyer**, the first room every guest sees:
  - the same skirting and cornice;
  - ivory facings on the inside of the front wall, which showed bare stone from inside;
  - a real coffered ceiling: pale ribs standing proud, plaster panels recessed between them and a
    brass boss where ribs cross. Before, a full dark-brass plate hung under every panel, and from
    the floor the ceiling read as a black grid. The ribs are one cell long, so the house party
    still flies them round the room;
  - the Grand Stair in cream marble, with the red runner now running down the risers as well as
    the treads. Its black steps, solid to the floor, made the stair's whole side a black sawtooth;
  - the two columns in green verde antico marble with brass capitals, instead of black;
  - the two Wealthiest boards as club honours boards: mahogany in a walnut surround, still dark
    enough for their pale lettering. They were black plastic.
- **Plaques behind gold words.** Gold text floating on a wall is another generated look. The
  Foyer's arch name, the Boutique's sign, and the Library and Vault door names now sit on a black
  lacquer plaque with a brass edge (`Kit.plaque`).
- **Lounges in the two great halls** (`server/World/Lounges.luau`, new). The Executive Anteroom and
  the Basement Stair were long, empty rooms. Each now has a furnished corner from the existing
  furniture library:
  - a rug, a coffee table, two sofas and two armchairs (all real seats with sit spots);
  - two standing lamps and two plants;
  - a large painting on the wall behind.
  The Anteroom's is cognac leather and cream; the Stair's is green velvet and leather. The lamps
  are unlit, because the house is at its light budget.
- **One message at a time on a phone.** A QA pass on a phone found messages on top of each other.
  At the first goal, three stacked: a toast over the HOUSE TOUR key and a tip over the bottom key.
  - Toasts now rise clear of the corner keys when they're wide enough to reach them
    (`client/UI/Toast.luau`).
  - Tips wait while a toast, the guide hand or a brainrot's reveal is showing (`Hints.isBusy` in
    `client/Main.client.luau`). A tip that's already up gives way within a quarter of a second
    when a reveal starts (`Hints.giveWay`); on a phone it sat over the reveal's last lines.
  - A mutation's stamp on the reveal (CHRISTMAS STAR, a Christmas-season mutation)
    sits lower and less tilted (`client/UI/CurioReveal.luau`). On a phone its corner ran under
    the cinema bar and lost its first letters.
- **What's new** for returning guests swaps the new guests' how-it-works line for the redecoration.
- **Counts.** About 6,500 parts (budget 9,000) and 159 lights (budget 165). The first lounge design used
  palms and cost 560 more parts, so it uses fiddle-leaf plants.
- **Before and after.** `marketing/renders/b148-redecorated.jpg` puts four player's-eye views of
  Build 147 next to Build 148: the Foyer, the Grand Stair, the Executive Anteroom and the street.
  They are preview renders, not thumbnails. The dark wedge on the street front is the renderer's
  moon shadow, not something in the game.
- **Honest limits.**
  - The new look was checked in rendered views (`tools/view`), not in Studio. Roblox's own lighting
    and materials will look different; walk the rooms in Studio before publishing.
  - The ceilings are still built from parts. A real ceiling mesh would come from an artist.
  - The staff are real R15 rigs, but they wear body colours until the owner sets catalog outfit
    ids in `Config.Assets` (no ids were invented).
  - Brainrot figures are still built from parts. `BrainrotModels` takes an artist's mesh for any
    of them without code changes.
- **Tests.** The type check is clean, all server suites pass, and the client suite passes on
  desktop, phone and tablet, with two new checks: the stamp lands clear of the cinema bar on each
  screen, and a tip gives way to a reveal.

## Build 147 — the Shot Kit: thumbnails taken in the game, not drawn

The guest said the thumbnails "look too AI-generated". They were right about why. The old ones
(`marketing/thumbnails`, `marketing/thumbnails-94`) were rendered outside Roblox:
- dark, empty rooms;
- a stand-in avatar copied into every picture;
- big gold words;
- no brainrots at all.

Players click pictures of the real game. This build doesn't draw new ones: it gives the owner a
kit to take them in Studio, from the game itself.

- **The Shot Kit** (`client/UI/ShotKit.luau`). It works in Studio only (`RunService:IsStudio()`),
  never in a live server, and changes nothing that's saved.
  - Start a Play test and press **F7**. The interface goes. The camera, the light and a cast of
    real brainrots are set for shot 1, and your avatar stands on its mark, posed.
  - **[** and **]** step through five shots:

    | # | Shot | Where | Light | Avatar | Cast |
    | --- | --- | --- | --- | --- | --- |
    | 1 | Become the richest guest | the Foyer | golden | arms up | Tralalero, Bombardiro, Ballerina, La Vaca |
    | 2 | Collect real brainrots | before the Grand Stair | bright | pointing | six in a row |
    | 3 | They earn while you're away | your Suite | golden | hands on hips | three |
    | 4 | The Terrace at night | the Terrace | night | dancing | four |
    | 5 | The house at night | the front door | night | waving | four on the steps |

  - **WASD QE** move the camera (**Shift** for slow), the **arrows** turn it, and **Z / X** zoom.
  - **P** prints the camera so it can be pasted into `SHOTS`; **R** goes back to the shot's own
    camera.
  - **H** hides the gold 16:9 frame and its thirds before the screenshot.
  - **F7** again puts back the interface, the light, the camera and the avatar. A panel that opens
    while the kit is up is hidden too.
  - Poses are joint turns on the avatar's own R15 rig. No animation or emote IDs are used, so
    there are none to own or lose.
- **Why these shots.** Roblox's guidance and the DevForum's (in `MARKETING.md`, with sources):
  - one idea per picture, with a clear subject in the middle;
  - bright beats dark at phone size;
  - real gameplay, not a drawing;
  - few or no words.
  `MARKETING.md` now has the steps, the shot list and the click guidance, and says which old
  pictures to retire.
- **A preview, not a thumbnail.** `lune run tools/view/showroom.luau shots <dir>` writes each shot's
  camera, cast and light, which the 3D viewer renders. Those renders use the stand-in avatar and
  untextured parts, so they check the framing only. The real pictures come from Studio.
- **Honest limits.**
  - Poses, light and framing were checked in rendered previews, not in Studio. Look at each shot
    before taking it.
  - In shot 4's preview, Tralalero stands partly behind an armchair: nudge the camera.
  - The Grand Ballroom and the attractions are separate places, so the kit can't stage them.
    Shot 4 is the Terrace, the main house's evening scene.
- **Tests.** `tests/client.luau` adds 19 checks for the kit:
  - it stays shut until F7 (and a key typed into a text box is ignored);
  - the interface hides, and a late panel is hidden too;
  - the cast is real brainrots, and every pose is known;
  - the camera, the light, the avatar's mark and its pose are set;
  - **[ ]** wrap round, **H** toggles the guides, **P** prints;
  - F7 restores everything.

## Build 146 — real brainrots, every figure redrawn, and a how-it-works before the gift

A guest played the game and told us four things. (1) The brainrots had brainrot-like names but
weren't real brainrots. (2) The models looked AI-made. (3) They joined and had no clue what to do.
(4) A free brainrot at the very start didn't make sense. This build answers all four. Thumbnails
and the other bugs they saw come next (Builds 147–148).

- **Thirteen real brainrots** (`shared/Roster.luau`). Each takes an existing brainrot's place and
  keeps its **id and rarity**: saved bags, squads and trades hold ids, so nobody loses anything.
  What changes is the name, the line, the glyph and the 3D figure.

  | Rarity | Was (id) | Now |
  | --- | --- | --- |
  | Common | croissantino, pigeonetto, bananino, spaghettone | Lirilì Larilà, Bombombini Gusini, Chimpanzini Bananini, Brr Brr Patapim |
  | Uncommon | espressivo, giraffa | Cappuccino Assassino, Girafa Celeste |
  | Rare | coccodrillo, polpoPostino | Bombardiro Crocodilo, Blueberrinni Octopusini |
  | Epic | fenicottero, gattinoGalattico | Strawberrelli Flamingelli, Trippi Troppi |
  | Legendary | unicornetto | Tralalero Tralala |
  | Mythic | moonCheese | La Vaca Saturno Saturnita |
  | Secret | reginaBallo | Ballerina Cappuccina |

  - The other **41** brainrots are the house's own. Their cards say **MAISON ORIGINAL**
    (Collection: **ORIGINAL**).
  - The welcome gift's three are the three real Commons at the door.
  - Returning guests are told on the What's New card that theirs are the same ones, just
    properly named.
- **Legal: read this before publishing.** The Italian brainrot characters are claimed by others.
  In 2025 the claimed owner of Tung Tung Tung Sahur had it removed from another Roblox game under
  the EU's Digital Services Act. Lawsuits over these characters are still open. So:
  - **Tung Tung Tung Sahur is left out.**
  - **One switch puts it all back.** `Roster.REAL = false` returns every name, line, glyph and
    figure to the house's own at once, with no saved data touched. `tests/roster.luau` checks
    this.
  - This is not legal advice. If a takedown or a letter arrives, flip the switch first and ask a
    lawyer second.
- **Every figure redrawn** (`shared/BrainrotFigure.luau`).
  - The thirteen real ones are built in their own shapes (`RealSpecs`):
    - Tralalero's three legs in trainers; Bombardiro's wings and nose cone.
    - Ballerina's tutu and cup; Assassino's mask and two blades.
    - Lirilì's cactus body and sandals; Patapim's long nose and feet.
    - Saturnita's ring; Girafa's helmet; and so on.
  - All 54 now share:
    - eyes with an iris and a highlight, not black beads;
    - limbs in the figure's own skin tone, not black sticks and white gloves;
    - legs on any figure that stood floating;
    - a pizza and a cheese that read as wedges from the front.
  - **The honest ceiling.** These are still built from parts in code. Real sculpted meshes need
    an artist. When one exists, put a Model named by the brainrot's id in
    `ReplicatedStorage.BrainrotModels`. `BrainrotFigure.fromStore` then scales it, centres it,
    tints it for mutations and uses it everywhere instead of the drawn one, with no code change.
- **A how-it-works before the gift** (`client/UI/Tutorial.luau`, `server/WelcomeGift.teach`,
  `Voice.Tutorial`). A new guest's first visit, after the WELCOME banner, shows three short cards
  low on the screen, with no blur:
  1. **Become the richest guest.** "That's the game." The gold hand points at the Fortune plaque.
  2. **Gilt is the house's money.** What it buys and how you get it. The hand points at the Gilt
     bar.
  3. **Brainrots earn Gilt for you.** Each one fills a tip jar every hour, even while you're away
     (up to 12 h). "The house gives every new guest their first one, free. Pick yours." The key
     **Choose my brainrot** opens the gift, which now has a reason.

  How it behaves:
  - **Skip to my gift** and × are on every card.
  - Nothing else (goal cards, the calendar, offers) shows until the gift is chosen.
  - The Concierge's first line: "A minute of how the house works, and then a gift."
  - A guest who already holds a brainrot, or is returning, never sees it.
  - Analytics: the custom event **Introduction shown** (once per guest).
- **Bugs found and fixed while testing this build:**
  - **The HUD hid under its own introduction.** Any open panel hid the Gilt bar and the Fortune
    plaque, so the cards' gold hand pointed at nothing. A light card (`Root.light`) now leaves the
    HUD in sight.
  - **Two cards at once.** The hand brought its own "Got it" card beside the introduction's. The
    introduction's hand now has no card of its own.
  - **The gift panel ran off its foot on a computer** (an older bug). It was a set 400 tall, and
    the cards and **Not now** ran past it. It is now as tall as what's on it, and its three cards
    stand level. On a screen too short for the full card (a tablet at 1180×820 was 8 short), it
    uses the smaller card a phone gets.
- **Tests.**
  - New: `tests/roster.luau` (14 checks).
  - `tests/concierge.luau`: 9 new checks for the introduction.
  - `tests/client.luau`: the introduction on three screens; the hand on the plaque and the bar;
    the card's layout; Skip and ×; the gift panel's height and level cards.
  - Testing is automated only, with no live playtest in Studio. The 3D figures were checked in
    rendered images, not in the game.

## Build 145 — the first Gilt, timed and never missed

The aim for a new guest: **90–95% earn their first Gilt** (the funnel's step 4, "First Gilt earned")
on their first visit. Nobody knows today's share yet: no real players have come. This build makes
it measurable to the second and puts a floor under it.

- **Timed** (`server/Analytics.luau`). These are custom events (Creator Hub → Analytics → Custom
  events). Each is logged once per guest, on their first visit only. Values are whole seconds.

  | Event | Value | Field |
  | --- | --- | --- |
  | Seconds to first Gilt | from joining to the first Gilt | where it came from: `Brainrots` (the Collect key), `Brainrots (first Gilt)` (the safety net), a game's own name… |
  | Seconds from control to first Gilt | from the moment the screen hands over control; the guest's own time on the Home Screen is left out | the same |
  | Left before first Gilt | how long a first visit lasted that ended before any Gilt | the furthest funnel step reached, e.g. `3 First brainrot collected` |

  How to read them:
  - **The share that reached it:** the funnel's step 4 count ÷ its step 1 count. The target is
    0.90–0.95.
  - **Where the rest stopped:** "Left before first Gilt", broken down by its field.
  - **How many needed the safety net:** the "Seconds to first Gilt" events from
    `Brainrots (first Gilt)` ÷ all of them. If that share is high, the Collect key isn't clear
    enough. That is the next thing to fix.
- **A safety net under it** (`server/WelcomeGift.firstGilt`). The welcome gift's jar starts with an
  hour of its earnings (Build 123). If that hour is still in the jar **45 seconds** after the gift
  was chosen, on a first visit, and no Gilt has come yet, the house pays it in.
  - The guest's screen shows the same coins flying to the Gilt bar, and says: "+1,620 Gilt from
    your brainrot's tip jar, paid in for you. It fills again every hour: collect it yourself next
    time."
  - The goal card moves on to the first game, with the gold hand on it.
  - It's the jar's own Gilt, not new Gilt.
  - It never fires for a returning guest, a guest who has left, or one who collected the jar
    themselves.
- **The house's own wait, measured on three screens** (client suite). This is a new guest who
  answers at once: the gift card's arrival, Choose, the brainrot's reveal (which closes by itself,
  no tap), then the Collect key.

  | Screen | Gift card up | Collect key after Choose |
  | --- | --- | --- |
  | Desktop 1280×720 | 0.0 s | 3.6 s |
  | Phone 844×390 | 0.0 s | 3.6 s |
  | Tablet 1180×820 | 0.0 s | 3.6 s |

  The test fails if the card takes over 1 second or the Collect key over 5. The 3.6 s is the
  brainrot's reveal: 3 s for a Common, then 0.4 s to fade, then the goal card. A tap after 0.6 s
  closes the reveal sooner. It's the same on every screen because it's the house's own timing.
  The tests can't see a slow phone's frame rate or loading.
- **Not done, on purpose:** a guest who puts the gift off ("Not now") isn't given one chosen for
  them. Their goal card keeps its Choose key.
- **The retention model is not credited for this build.** It is measurement plus a floor, and the
  real funnel will say what it's worth. "NEXT: first visit tuned from the real funnel" stays the
  model's next step, and it needs these numbers.

## Build 144 — friends across servers: gifts that wait for a friend, the Circle's week together

Friends no longer need to be in the same server to play together.

- **Gifts for friends** (`server/FriendMail.luau`, `Config.FriendMail`, saved in `data.friendMail`).
  - **Sending:** each day a guest can send a free gift to up to five Roblox friends who play here,
    one per friend.
  - **Waiting:** the gift waits in the friend's mailbox (a DataStore, one key per guest).
  - **Arriving:**
    - If the friend is in another server, it's opened there at once (a MessagingService word).
    - If they're in this server, it's opened straight away.
    - Otherwise it's opened when they next arrive.
    - Every server also checks its guests' mailboxes every five minutes, in case a word is lost.
  - **What it's worth:** 0.1 h of the friend's own earning. A guest opens up to ten a day; the
    rest wait, never lost.
  - **What the sender hears:** when it's opened. Nothing more.
  - **Checks**, all on the server: the friends list comes from Roblox, the friend must have been
    here, and the sender's account must be a week old.
  - Amounts and limits are in `ECONOMY.md`.
- **The Circle's week together** (`CircleService.goal`, `goalView`, `refreshGoals`).
  - What counts: the living house now earns a Circle points (hunt pieces, card stamps, a House
    Fund, a day's first visit), on top of the Nightly, the Library and the Ballroom.
  - The goal is 60 points for each member who has put in 10 (two at the least).
  - It fills from any server, because every server shares the Circle's record and reads it again
    every two minutes.
  - When it fills, each member who put in their share is paid an hour of their own earning, once a
    week, by the server they're in.
- **The Today panel's Friends tab** (it was "Friends here"), top to bottom:
  - Gifts: how many are left today, what one is worth to the friend, what's been opened, and each
    friend who plays here (here, online, or sent ✓) with a Send key.
  - The Circle's week: a meter, your own share, and what it pays.
  - Friends compared, as before.
- **Messages:**
  - A gift opened shows who sent it, its Gilt, and how to send one back.
  - The sender is told when theirs is opened.
  - The Circle's filled week is announced.
- **Creator Hub custom events:** `Friend gift sent`, `Friend gift opened`, `Circle goal met`.
- **The model** (`tests/population.luau`): friends across servers moves the social lever from 0.6
  to 0.7. That figure is **a judgement, not a measurement**; the gift events will show what it's
  really worth.

  | Line (a simulation, not players) | D1 | D7 | D30 | Became a regular | Regulars back next week |
  | --- | --- | --- | --- | --- | --- |
  | Build 143 | 20.2% | 6.2% | 3.1% | 9.4% | 91.2% |
  | Build 144 | 20.6% | 6.4% | 3.4% | 9.7% | 91.9% |
  | Build 144 + the four next steps | 24.0% | 8.7% | 5.0% | 12.3% | 92.6% |
  | A top-1% game in the model | 24.9% | 9.3% | 5.3% | 13.6% | 93.0% |

  - Against a top-1% game, Build 144 keeps 83%, 69% and 64% as many players on days 1, 7 and 30.
  - The biggest single next step the model sees is still **a friends-first launch**: if 30% of new
    players come with a friend, D7 goes from 6.4% to 8.0%. That's the owner's marketing, not code.
- **Tests:** `tests/friendmail.luau` (47 checks: sending, receiving in another server, limits,
  damage, the store failing, the switch, the Circle's week from two servers, where its points come
  from); the client suite (the Friends tab and its messages on three devices).
- **Not done:** joining a Circle still happens in the same server (an invitation or a request
  answered in the house). An invitation by friend mail would be the next step.

## Build 143 — the House Regulars: regular weeks kept for good, rest days, a 13-week season

The aim of this build is the guests who already come back: keep nine in ten of them coming back
the week after.

- **Regular weeks** (`shared/Regulars.luau`, `server/Regulars.luau`, saved in `data.regulars`).
  - The server keeps the days (UTC) a guest visited: a visit is joining, or still being here
    when the day turns. Four days in a Monday-to-Sunday week make **a regular week**
    (`Config.Regulars.daysForWeek`, 1 to 7, live).
  - Regular weeks are **counted for good**: a week away takes nothing back. A short visit counts
    as much as a long one.
- **The House Regulars ladder**, seven rungs:

  | Regular weeks | Rung | Reward |
  | --- | --- | --- |
  | 1 | Regular | Gilt |
  | 2 | Familiar Face | Gilt |
  | 4 | Fixture | Gilt + an aura |
  | 8 | Pillar of the House | Gilt + a trail |
  | 13 | Part of the Furniture | Gilt + a look |
  | 26 | Keeper of the Keys | Gilt + an aura |
  | 52 | Heart of the House | Gilt + a look |

  - The Gilt is in hours of the guest's own earning (2 to 12 h, with a floor). Every amount is in
    `ECONOMY.md`.
  - The five pieces are never sold. Each rung pays once, by the server, and the next one is
    shown before it is reached.
- **Rest days for the daily streak.** Each regular week banks one, two at most. If a guest with a
  streak of two or more misses days, banked rest days cover them (one per day missed), so the
  streak holds. A guest without enough rest days breaks the streak as before.
  - **No penalty and no nagging:** nothing is taken away, and there is no countdown, guilt
    message or "you'll lose it" warning anywhere.
- **The Today panel's fourth tab, Regulars.**
  - This week: seven dots, today ringed, "3 of 4 days", and "Come 1 more day this week to make it
    a regular week. A short visit counts." The week's real end time is shown.
  - The ladder, with every rung, its reward and what's owned.
  - Rest days banked.
  - A regular week and each rung are announced once, with the prize reveal for a piece. The
    streak's toast says when a rest day kept it.
- **A 13-week season** (`shared/WeeklyContent.luau`): five new weeks (Emerald, Masquerade, Tea
  Party, Starlight, Heist), each with its own hunt piece, spotlight brainrot, seven House Rules and
  a weekly prize never sold. The house now goes 13 weeks before a week repeats; it was 8.
  - The week's card keeps the prize it opened with, even if the rotation changes mid-week.
- **Measured in Creator Hub** (Analytics → Custom events, logged by the server):

  | Event | Logged when | Value |
  | --- | --- | --- |
  | `Regular week` | the day that makes a regular week | regular weeks so far |
  | `Regular came back` | a guest's first visit in a week after a regular week | regular weeks |
  | `Regulars rung` | a rung is paid | the rung's weeks |
  | `Rest day used` | rest days keep a streak | days covered |

  - **Regulars kept** = `Regular came back` in week W ÷ `Regular week` in week W−1. The model
    defines it the same way, so the two figures compare directly. This is the number to read
    each Monday.
- **The model** (`tests/population.luau`) now follows its players for 91 days too and counts
  regulars the same way.

  | Line (a simulation, not players) | Became a regular | Regulars back the next week |
  | --- | --- | --- |
  | Build 142 | 8.6% | 90.9% |
  | Build 143 | 9.4% | 91.2% |
  | Build 143 + the four next steps | 11.7% | 92.1% |
  | A top-1% game in the model | 13.6% | 93.0% |

  - By week, Build 143's regulars come back 75% after their first regular week, 90% after the
    second, then 95 to 98%. **The first two weeks are where regulars are lost.**
  - Day 1/7/30 (Build 143, model): 20.2%, 6.2%, 3.1%. That's 81%, 66% and 59% of a top-1% game.
  - There's no published benchmark for weekly regulars, so the top-1% line is the model's own: it
    is tuned on published day 1/7/30 retention only. Creator Hub's real figures replace all of
    these once players arrive.
- **Tests:** `tests/regulars.luau` (51 checks); `tests/living.luau` (13 weeks, and the card's
  prize holding mid-week); the client suite (the Regulars tab on three devices, its messages).

## Builds 139–142 — the living house, playing together, the exact present, a lean store, and an honest model

- **Build 139: the house changes every day and every week** (`server/LivingHouse.luau`,
  `shared/WeeklyContent.luau`, `client/World/LivingHunt.luau`, `client/UI/TodayPanel.luau`).
  - **The day's hunt:** six pieces hidden round the house each day (UTC), in rooms the date picks.
    Each pays a little, and all six pay an hour of the guest's own earning.
  - **The week's card:** six stamps (the day's hunt, the three Evening Commissions, finds shared
    with a friend, helping fill a House Fund, the Week's Commission). The prize is a cosmetic
    that's never sold, plus Gilt.
  - **A House Rule each day** (an existing house event for 8 minutes at half past every hour) and
    **a spotlight brainrot each week** (×1.25 in a squad).
  - The **Today** panel shows all of it in one place, with what's left and when it turns over.
    Every amount is in `ECONOMY.md`; nothing here is sold or random.
- **Build 140: reasons to play together.** A friend standing near shares a hunt find, and both are
  paid. **The House Fund** is a goal the whole server fills within the hour, and only those who
  helped are paid when it fills. **Friends compared** puts your collection beside each friend's in
  the server. The Today panel has **Invite a friend to hunt** (Roblox's own invite prompt). These
  work between people in the same server.
- **Build 141: the present shown is the present paid.** The calendar quotes each guest's hourly
  figure once a day and pays every present that day from that quote, so the tile's figure is
  exactly the Gilt that arrives.
  - **The onboarding funnel** (`server/Analytics.luau`, `Analytics.Onboarding`): eight first
    steps, from "Player joined" to "First new area discovered". The server decides each from what
    it saw, logs it once per guest ever, in order, and keeps it in saved data. Read it in Creator
    Hub → Analytics → Funnels.
  - The step names replaced the older ten-step "first evening" before the house opened to the
    public, so no real counts were lost. Don't rename them once live.
- **Build 142: a lean store** (`ProductConfig.Launch`, `ProductConfig.Held`, `Config.Store.hold`).
  - **The launch list:** 25 of the 75 catalogue entries are the only ones to make in Creator Hub
    (`Catalog.missing()` lists those still at `Id = 0`).
  - **Held back:** eleven are off sale by default, even where they already exist: the four Ballroom
    sabotage pieces, Midway Steal, Basement Push, Chronos Defiance, the three revives, and Open
    Every Gift Now. The reasons are in `ECONOMY.md`.
  - A held product is never offered, and its Ballroom Sabotage key is hidden. A receipt for one is
    still granted, and credits already held still work. Each can be turned back on, live, with
    `Config.Store.hold.<key> = false`.
  - **Still the owner's decision:** whether Gilt bought with Robux counts on the Wealthiest boards.
- **A population model** (`tests/population.luau`, written to `tests/population.out.txt`; part of
  `tools/check.sh` with 17 checks). It **replaces the optimistic yardstick** of Build 138's
  `tests/retention.luau`, whose "ordinary game" (D1 25%, D7 9%, D30 2%) was a rule of thumb.
  - How it works: 40,000 simulated new players of six kinds (casual, progression, collector,
    social, explorer, competitive) on four devices (80% mobile, 17% PC, 3% console). It is tuned
    so a game scoring the median on every lever keeps the **published median** (D1 10.3%, D7 1.6%,
    D30 0.5%; GameAnalytics, data to mid-2026), and a near-best game keeps the top 1% on D7 (9.1%).
  - **What it says** (a simulation, not players):

    | Build | D1 | D7 | D30 |
    | --- | --- | --- | --- |
    | 138 | 16.7% | 4.0% | 1.8% |
    | 142 | 19.3% | 5.7% | 2.8% |

    Build 142 is about 1.8×, 3.6× and 5× the median game. Three in four of those who leave never
    come back after their first visit.
  - Biggest levers: social play, variety and fairness. The four next steps it tests (a first
    visit tuned from the real funnel, weekly owner content, a friends-first launch, a console
    check) together reach D7 7.5%.
  - Build 138's earlier figures (38% / 20% / 7%) shouldn't be quoted. The game's standing against
    an ordinary game is about the same in both models; the starting point was wrong. The Creator
    Dashboard's real retention replaces both once players arrive.

## Build 138 — the daily calendar keeps up with you, and a 30-day retention model

- **A retention model** (`tests/retention.luau`, written to `tests/retention.out.txt`): the twenty
  guests of the 75-minute playtest (now in `tests/personas.luau`, shared by both), followed for
  thirty days after their first visit (`tests/playtest75.day1.json`). It reads the house's real
  daily systems (both calendars, the streak, the tip jar's 12 hours at 20%, the free spin, the play
  gifts, Ascension, how much there is to find, every offer's Robux price) and models the rest:
  how often a guest plays Roblox at all, how hard the game they already play pulls, how fast an
  unvisited game fades from mind, how a loop wears with repeat visits, and what an offer sells.
  - It is first tuned on **an ordinary game** (D1 25%, D7 9%, rules of thumb), so it says how this
    house compares, not what it will do. It is a model of people, not people, and every absolute
    figure leans on that yardstick: the Creator Dashboard's real D1/D7/D30 replace it once live.
  - **What it says, Build 138:** D1 38%, D7 20%, D30 7% (the ordinary game: 25%, 9%, 2%); about
    5 visits and 3½ hours in the month; 8% of guests spend, about R$11 a guest. It is the guest's
    first choice on a third of their Roblox days, but becomes the game they play most in only
    about 6% of rolls.
  - **Why guests stop:** "a few visits in, the loop wore thin" (69%), then "their usual game won the
    day" (16%). The biggest levers it finds are how strongly the guest's usual game pulls (that's
    the market), friends (everyone with a friend: D7 25%, D30 11%) and variety over the first week
    (a weekly update: D7 +2). The streak is worth almost nothing to it, and is left gentle.
- **The daily calendar keeps up with you** (what the model found): a fixed present was worth 0.01
  to 0.1 hours of a guest's own earning by their second day. Each evening's present is now at
  least 0.5, 0.5, 0.75, 1, 1, 1.5 and 3 hours of the guest's own Gilt (`Evenings.HOURS`) and each
  Christmas gift 0.75 hours (the last 3), or its figure if more. The server sends the guest's
  hourly figure, the screen works out each present with the same shared rule, and the server pays
  exactly that. In the model: D7 +1, D30 +2 points. See `ECONOMY.md`.

## Build 137 — screens as pictures, not paragraphs, and every word fits

- **An infographic kit** (`UI/Info`): a glyph in a ringed disc, stat tiles, a big figure with its
  label, numbered beats on a gold line, a horizontal strip of stops with a marker, odds bars,
  chips, level pips and a glossy meter. Every wordy screen was redrawn with it:
  - **How to play**: cards with a picture and a number badge, two to a row where there's room;
    each game as three beats and its prize; the money as three tiles.
  - **The Maison Directory's closer look**: three beats and three facts first, the full rules
    folded under a key (they take the picture's place, so the card never runs off the screen).
  - **Prestige**: the ten laurels as a strip (names take turns on two rows), the points as a big
    figure, a tapped laurel's rewards in a detail card.
  - **Lucky Boxes**: the pity guarantee as a big figure, and the odds as a bar chart before the
    full table.
  - **The Executive Suite's toolkit**: each tool's three levels as pills, its figure on each.
  - **Steal a Luxe's Upgrades**: a card per upgrade (glyph, level pips, now and next, the price on
    its key), Speed as a meter, the records as three tiles, the Collection's rank and each wing as
    a bar.
  - **The play gifts**: three chips instead of a paragraph. The Menu's lines and the jet liveries'
    lead were cut to a line.
- **Every word fits.** A scanner over every UI snapshot (preview fonts set to the game's faces)
  found the lines that ran past their boxes, and each was fixed:
  - long beat chips, the Fortune's estate row, the Gala's trivia line and the Luxe card's
    featured line (the wing is left out when the name is long);
  - the Dressing Room's long piece names (a size smaller, then two lines);
  - the Vault's long curio words (a size smaller, never broken in two) and its Suite looks' lines;
  - the jar-full card's three keys (one under another when they don't fit side by side);
  - the badge banner's title beside its tally, and two long badge lines;
  - How to play's narrow cards: the key sits under the picture, so a title like "The Grand
    Ballroom" has the card's whole width;
  - the Luxe board's rank is a crest card (glyph, the rank's name, what's next), not a big figure
    that a long rank name squeezed into nine lines;
  - the Wardrobe's and the Dressing Room's long piece names step down a size to fit.
- `Theme.sizeToFit` (behind `Theme.fit`) now also makes the longest single word fit its box, so a
  wrapped label never breaks a word in two.
- The Directory card's Full rules key now shows and folds the rules in its own press (it relied on
  a Visible-changed signal, which the test harness never fired, so folding couldn't be tested).
- Checked: the client suite on desktop, phone and tablet (1800 checks each), the 39 server suites,
  the 75-minute playtest, and the text scanner. What's left in the scanner is the harness's own
  doing (it has no on-screen sizes, so `Theme.fit` and the keys' word fitting can't run there):
  real text sizes still want a look in Studio.

## Build 136 — the Boutique holds still, the Ballroom and the Suite polished, the owner's soundtrack

- **The Boutique click bug.** Clicking a product made it slide away before the click landed. Three
  things moved it at once: the closer-look and confirm cards rose 24 px and grew from 78 %; the
  product started an automatic turn that squeezed it narrow for 1.5 s; and the prompt cards at
  the foot of the screen were rebuilt and re-animated each time Roblox blinked them hidden and
  shown. Now:
  - the two cards open "calm" (`Calm` attribute: a 6 px settle from 96 %, `Root.show`);
  - the product turns only when you press Turn;
  - a prompt hidden for less than a quarter of a second keeps its card and its place in the
    column (`UI/Prompts`);
  - the shelf doesn't redraw under the pointer;
  - the closer look has its own **Buy** key for Robux items.
- **The Grand Ballroom** (`UI/GalaHud`). The card is redrawn: a crest, where you are, the record
  and the next show, the day's Gilt as a bar, and the day's dance and photo goals. Each activity
  row is a key: tap it and a gold arrow leads you there. It pulses gold while signing up and turns
  mint when open. Bugs fixed:
  - after Leave, the card stayed "You're in" (busy) for good;
  - a results card's timer could clear a newer card;
  - the trivia board never went back to idle when the podiums emptied;
  - guests standing in the hall were told "The Grand Ballroom is closed" (it's Lights Out that's
    between games).

  The trivia question has a draining timer bar, red for the last three seconds.
- **The Executive Suite.** Its card measures its words, so nothing spills off the foot. The Hot
  Spot pill no longer shows mid-heist. The toolkit's prices fit their keys
  ("UPGRADE · 900,000" wrapped). A newer surprise line is no longer cleared by an older timer.
- **The owner's soundtrack** (`Config Assets.Playlists`: `house` 50, `jazz` 45, `night` 49 songs).
  - Each song has its own gain, measured from the recording so the list sits at one loudness, and
    its owner's favourites are marked (`pick`).
  - Six were left out: five that Roblox doesn't share with other experiences, and one game remix.
  - The party rooms (the Club, the Boutique, the Luxe Lounge) play luxury house. The quiet ones
    (the Salon, the Library, the Suite) play jazz and lounge. The Vault, the Terrace, the street
    and Luxury Island play the late-night chill. The Foyer keeps its piano.
  - A guest starts on one of the favourites.
  - A song Roblox won't load is skipped at once. If none will, the room rests and tries again
    when you come back.
  - A new song's name shows briefly ("♪  title · Now playing"), at most once a minute, never over
    a panel or a table. Settings → Sound → Song titles turns it off.
  - Needs a check in Studio: whether every song plays in the published game.

## Build 135 — light the house can be seen by

The house was exported (`tests/smoke.luau` with `EXPORT`) and rendered room by room in the 3D
viewer (`tools/view`). The rooms grew twice over in Build 79 and kept their lamps, which reach 12
to 16 studs: in rooms ninety studs across, most of every wall and floor fell into near black.
- **Soft fill light** (`server/World/Fill`): two broad, warm, shadowless lights high under the
  ceiling of each big room (four in the Foyer): the Foyer, the four card rooms, the Boutique, the
  Vault, the Club hall and the Library. Each is a HouseLamp (the season tints it), kept on every
  screen, and the house stays under its light budget (159 of 165 at most, in any season).
- **A warmer night**: the house's ambient from (34, 32, 36) to (54, 46, 48), exposure 0.35 to 0.42.
  The grade still keeps the blacks deep.
- The viewer only approximates Roblox's lighting: the right brightness wants a look in Studio
  (`Fill.BRIGHTNESS`, and the ambient in `server/Season`).

## Build 134 — the interface, looked at screen by screen

The main screens were rendered on desktop and phone (`tools/ui/render.py` over the client suite's
snapshots) and compared against a Figma board ("Build 134 · UI upgrade"). What changed:
- **The Gilded Wheel is a real wheel** (`UI/WheelPanel`): eight wedges in jewel colours (the
  jackpot in gold) round a gold hub with SPIN and the spins left, lamps round the rim, and a gold
  pointer at the top. The server still rolls and pays first; the disc then turns two whole turns
  and more, slowing over about four seconds with a tick per wedge, and stops with that prize
  under the pointer. Where there's room (desktop, and a phone held sideways) every prize and its
  chance is listed beside the wheel, with the rules and the pack's Roblox price; elsewhere the
  wheel sits above the rest. It rests on the commonest prize before the first spin.
- **HOUSE TOUR** is never narrower than its name (it was clipped on desktop).
- **The Friend Boost** pill and card in the house's colours: emerald lacquer, a gold edge, light
  gold words, the boost in a mint chip, and a gold INVITE FRIENDS key (it was a bright green that
  clashed with the gold and black).

## Build 133 — a 75-minute playtest model, and what it found

`tests/playtest75.luau` models twenty guests on one server for up to 75 minutes each: kids from a
TikTok or YouTube ad, Reddit arrivals, a younger sibling, adults at lunch, a parent, a min-maxer,
an AFK farmer and two returning regulars. Each plays the house's real systems (the real payouts,
gifts, wheel, commissions, events and prices) with an attention meter, a boredom rate and a
modelled chance to buy what's actually offered to them. It's a model, not people: its output
(`tests/playtest75.out.txt`) shows where attention drops, never real revenue. `BEFORE=1` runs the
house without this build's fixes, to compare.

What it found, and what changed:
- **The Salon tables paid about a twentieth of Steal a Luxe** (at most 4,000 a banked run). A
  run's Gilt is now multiplied by `Config.Gilt.gameScale.tables` (8), as the other games are.
- **Slow teams lost the heist to its clock.** Younger players ran out the maze's fourteen minutes
  and left with a few clues. Now, at half, seven tenths and seventeen twentieths of the maze's
  time, if the code isn't complete, *a tip from the inside* gives everyone the digits of one clue
  nobody has found (`shared/Executive.Tips`; nobody is paid for it, three at most).
- **Caught twice in a row in Steal a Luxe** was the most common quit. Now a guest caught twice
  without banking gets a *second wind*: guards and cameras take 1.6× as long to notice them until
  they bank (`Config.Attractions.luxe.secondWindAfter`, `secondWind`). The pay is unchanged.

The model, before and after (same seed): average stay 69.0 → 70.4 of 75 minutes; guests who
stayed the whole session 12 → 15 of 20; "ran out of time in the heist's maze" 3 → 0.

## Build 132 — review pass

- **The Ledger keeps its pace.** Build 129 made three Evening Commissions a day, and each paid a
  whole evening's Ledger points, so the Term would have finished about twice as fast as Appendix
  I2 asks. They now share one evening's points (`Ledger.points("evening", 3)`: 133 each).
- `MONETIZATION.md`: Open Every Gift Now, Five Wheel Spins and the Butler, with what isn't sold on
  purpose (Ascension, squad places and the Index are Gilt only).
- **Five Wheel Spins is made as "Gilded Wheel Pack"** in Creator Hub: Roblox's text filter hid
  the first name (it showed as #s), and the game finds products by name. The old name still
  matches; Config.Products now has slots for `playGiftsAll`, `wheelSpins5` and `butler` (paste an id
  there and the name stops mattering); and a product whose name the filter hid is reported in
  Output with its id.
- Icons for the nine products that had none (`assets/product-icons`, see its `MAPPING.md`).
- Reviewed for exploits: the Wheel (server rolls, two seconds between spins, packs only where
  paid random items are allowed), Ascension (server price, no double spend) and the play gifts.

## Build 131 — the Gilded Wheel, the Butler, and the full jar's card

- **The Gilded Wheel** (`server/Wheel`, `UI/WheelPanel`, Menu → The Gilded Wheel): eight prizes in
  a ring, each with its chance; the server spins and pays, then a light runs round and stops on it.
  A free spin a day and one more for all three Evening Commissions; a "FREE SPIN" chip beside the
  gift chip while one waits. Product: **Five Wheel Spins** (`wheelSpins5`, 99 Robux), only where
  paid random items are allowed.
- **The Butler** (`butler`, 199 Robux, once): the tip jar empties into Gilt every minute while
  playing. Product name in Creator Hub: "The Butler".
- **A full tip jar** now shows a card with Collect (and, once a session, the Butler at its price)
  instead of a toast; at a table it's still a toast.
- Saved data: `wheel` and `butler` (new, defaulted).

## Build 130 — Ascension and the Brainrot Index

- **Ascension** (`server/Ascension`, `UI/AscensionPanel`, Menu → Ascension): spend Gilt to rise a
  level (twenty, 5M then 2.5× each); each adds ×0.25 to all Gilt from play and the squad, for good.
  Nothing is reset. The card shows the level, the next price with a bar, and the key; rising plays
  a medallion, tells the house (every server from level 10), and marks the nameplate (its edge in
  the level's colour, "✦IV" by the name). A toast says once a level when the guest can afford it.
- **The Brainrot Index**: different brainrots found raise the squad's rate, up to double for the
  set. Shown on the same card.
- Saved data: `ascension.level` (new, defaulted to 0). Gilt only: no product.
- The play-gift chip now stands under the dock, never over it.

## Builds 128–129 — earning that keeps up, and reasons to stay and return

Why: the squad earned 0.3% of what active play did, purses and rewards were fixed figures worth
nothing after the first hour, the day's soft cap taxed long sessions, and nothing rewarded time
played. The numbers and their reasons are in [`ECONOMY.md`](ECONOMY.md).

**Economy** (`server/Income`, `shared/Income`, `server/Brainrots`, `server/Shop`, `server/Collection`)
- Squads earn ×20. Up to six more squad places for Gilt (400k to 55M), bought from the squad's
  "+1 PLACE" key.
- Purses, Commissions and streak gifts pay hours of the guest's own earning (never less than their
  old figure). The soft cap is 400,000 at 50%.

**Gifts for time played** (`server/PlayGifts`, `UI/PlayGiftsPanel`)
- A chip bottom left counts to the next gift and turns gold when one is open; the panel shows all
  eleven with each guest's own figure. On a phone they're one row that scrolls sideways.
- Product: **Open Every Gift Now** (99 Robux, `playGiftsAll`), offered only while gifts are left today.
- At the first gift from ten minutes in, once ever, a card asks to favourite the house (Roblox's
  own window; nothing given or taken either way).

**Three Evening Commissions a day**, each a different kind of goal, and a bonus for all three.

**Keep a broken streak** (`UI/StreakKeep`): on the day it broke, for Gems (10 + 2 per day, ≤ 99).

Saved data: new fields only (`squad.places`, `income`, `playGifts`, `commissions.evening2/3`,
`commissions.trioDay`, `streak.lost`, `flags.favouriteAsked`), each defaulted when missing.

## Changing a number without touching code

Every number is in `src/shared/Config.luau`. To change one live, without republishing, add it
in the Creator Dashboard under **Configs**, writing the path with underscores:
`Rooms_salon_firstDeal = 9`, `Movement_walkSpeed = 14`, `Assets_Music_foyer = rbxassetid://…`.

## Music and sounds (nothing to upload)

The house has music and table sounds the moment it opens, with nothing to upload: real
recordings from Roblox's own licensed libraries, free to use in any experience.

- **Music** (`Assets.Playlists`): three playlists from Roblox's licensed APM Music library.
  Each plays through in a shuffled order, every guest starting somewhere different, with a
  breath between songs and each song levelled to the others.
  - `lounge`: solo piano (Alan Hawkshaw's *Cocktail Time* and more), played from the Foyer's
    grand piano and heard in the Suite, the Vault and on the Terrace.
  - `table`: a cool-jazz trio (Paul Reeves' *Intimate Jazz Trio*) in the four sorting rooms and
    the Library.
  - `ballroom`: waltzes (Strauss, Tchaikovsky, *Skater's Waltz*).

  Every song is listed in Config with its title and artist. Swap any for another Creator Store
  track by pasting its id.
- **The playable grand piano** (the Foyer's, and your own baby grand in the Suite): each key is a
  slice of a licensed APM piano recording (`Assets.PianoSlices`), retuned to it. The recordings
  are fetched soon after you arrive and every key's voices are readied when anyone sits down, so
  the first note sounds at once; one Roblox reports as failed is fetched again after 20 seconds
  and the keys keep playing it meanwhile, never a silent keyboard (`Config.Piano`). The notes
  follow the Effects volume, and the rest of the Foyer hears them from the piano itself.
- **Table sounds** (`Assets.LibrarySounds`): recordings from Roblox's licensed Pro Sound Effects
  library and Roblox's own UI sounds:
  - a dice-on-felt knock as a piece settles into its case;
  - a dull wooden knock for a wrong case;
  - leather as you sit down;
  - a clean chime that climbs a step with each piece in a streak.

  Each has the pitch and level that suit it.
- **Admin Abuse's opening** (`Assets.LibrarySounds`, Pro Sound Effects, Build 54): a synth
  riser and a huge whooshing build-up, measured so they peak together at the drop (3.75 s), a
  big low-end impact, sonic booms, a time-warp burst and a glitch for each realm shift, a
  heavenly choir as you rise over the house, sparkles for your hologram, fairy dust and a cash
  register for the gifts. The abuse music waits for the drop.
- **Admin Abuse and effect music** (`Assets.AbuseMusic`, `Assets.AbuseThemes`, `World/AbuseMusic`):
  more APM tracks from the same licensed library, each levelled to the others: dance (*Feeling*,
  *Skyhook*, *Stadium Rave*...) for Admin Abuse; dubstep and drum and bass (*Electric Shock*,
  *Next Level*, *Night Run*...) for Mega Abuse; and a set for the effects (cosmic, sci-fi, epic,
  heroic, disco, winter, a brass fanfare, spy jazz). `Assets.AbuseThemes` says which set each
  effect plays, and `Assets.AbuseMusicVolume` how loud.
- **Holiday music** (`Assets.HolidayMusic`, Build 59): each holiday's own, from the same library
  and levelled the same way, playing while it's on (Admin Abuse and the owner's effects take over
  while they're on): Kids' Horror waltzes for All Hallows', a barn dance and Vivaldi's *Autumn*
  for Thanksgiving, *Jingle Bells*, *O Christmas Tree*, the *Sugar Plum Fairy*, *Snowman Waltz*
  and *Xmas Winter* for Christmas, *Gala Premiere*, *Midnight Waltz* and *Auld Lang Syne* for New
  Year, *Fall in Love*, *Moonlight Romance* and *Sweet First Love* for Valentine's, an Irish jig
  and two Celtic reels for St Patrick's, and Vivaldi's *Spring*, *In Spring* and *Meadow Sweet*
  for Easter. `Assets.HolidayMusicVolume` sets how loud.

### Optional: the house's own composed audio (`assets/audio`)

The repo also holds original audio composed for the game by `tools/audio/compose.py`, so it
belongs to the game and needs no licence:

| File | What it is | Used for |
| --- | --- | --- |
| `maison-sounds.ogg` | every table sound in one sheet: 25 sounds, 68 takes, so the same action never sounds the same twice | `Assets.SoundSheet`: once set, it replaces the library's table sounds, and the Boutique's four chimes go on sale |
| `maison-lounge.ogg` | a 107 s solo piano ballad, looped | `Assets.Tracks.lounge` (optional) |
| `maison-table.ogg` | a brushed jazz quartet at 96 bpm, 160 s loop | `Assets.Tracks.table` (optional) |
| `maison-ballroom.ogg` | a swing band at 132 bpm, 116 s loop | `Assets.Tracks.ballroom` (optional) |

To use the sheet (about two minutes, once):
1. In Studio: **View → Asset Manager → Bulk Import**.
2. Pick `maison-sounds.ogg` from `assets/audio` and wait for it to upload.
3. Drag it from the Asset Manager's **Audio** folder onto **SoundService** in the Explorer.
4. **File → Publish to Roblox**.

The game finds it by name, so there's no id to copy.

To use one of the composed loops in place of a playlist, paste its id into `Assets.Tracks.<name>`.
Never cut the sheet up or edit it by hand: `src/shared/SoundSheet.luau` says where each take
sits in it, and `python3 tools/audio/compose.py` rewrites both together.

Any slot can still take a Creator Store sound or track instead: a sound set by name in
`Assets.Sounds` wins over the sheet, and a room's own `Assets.Music.<room>` wins over the house
tracks. Optional extras:

| Slot | What it should sound like |
| --- | --- |
| `MusicLayers.<room>` | an optional fuller layer of the same track that rises as the run builds |
| `Band.full` / `bass` / `piano` / `clock` | the Ballroom's band in stems: all of it; bass and brushes; one piano; a ticking clock |
| `Ambience.<space>`, `SeasonAmbience.<season>` | rain on glass, the distant city; a fire (frost), crickets (summer) |

**Staff looks** (`Config.Assets.Concierge` / `Doorman` / `Pianist`): a black tailcoat shirt and trousers
(classic clothing ids), white gloves, and optionally a hair accessory. Until then they're
dressed from body colours with a shirt front, a tie, coat tails and the gold lapel key.

**Animations to make and publish under your account** (put their ids in
`Config.Assets.Animations`):

| Animation | Brief |
| --- | --- |
| Concierge idle | hands clasped behind the back, a slow weight shift, a glance down at the ledger |
| Bow | a slight, unhurried bow from the waist, one beat |
| Gesture | an open palm toward a doorway: "this way" |
| Walk-and-lead | an upright, measured walk, hands behind the back |
| Slow applause | three slow claps, chin slightly raised |
| Pianist playing (`Animations.pianist`) | arms and upper body only (the code seats them): gentle hands along the keys, a slight sway |
| Tailor folding | folding a garment on the counter, smoothing it once |
| Sitting at the table | settle into the chair, forearms toward the felt |

## Checks

`tools/check.sh` type-checks every script against Roblox's API, runs the rule tests, builds
the house under [Lune](https://github.com/lune-org/lune) and walks its routes, and plays whole
Tête-à-Tête evenings (`tests/duel.luau`) and Lights Out evenings (`tests/ballroom.luau`) and the money (`tests/shop.luau`,
and the purchase system in `tests/purchases.luau`: replays, two servers, saves that don't land,
rollbacks, the risk check, the remotes and each of the five products) against
the real server code on a fake clock, and boots
the whole client against the built house: title, Play, walking, a table by gamepad and by mouse,
the Nightly card, a Tête-à-Tête and a Lights Out evening on screen, and the panels
(`tests/client.luau`, plus `studio` and `live` runs that boot it exactly as you and your guests
meet it; `tests/guests.luau` checks arriving, spawning and placing):

```sh
TOOLS=/path/to/tools ./tools/check.sh
```

## Building a place file without Studio

```sh
rojo build -o MaisonNoir.rbxl
```

© AJKR
