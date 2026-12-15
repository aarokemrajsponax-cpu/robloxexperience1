# Maison Noir — getting the word out

How to bring people to the house and keep them coming back, with everything ready to paste or
upload. Nothing here can promise numbers: what Roblox shows to whom depends on how players
behave once they're in, and that's the part the game itself has to win. What this plan does is
put the game in front of the right people honestly, and measure what works.

The game page itself (name, description, genre, questionnaire, icon, thumbnails, video, friend
referral banner) is in `LAUNCH.md`. This file is everything after that.

---

## 1. What decides who sees the game

Roblox's Home page ("Recommended For You") ranks games on how players who found the game
**there** behave afterwards. Roblox's own list of the signals that matter most:

| Signal (Creator Analytics → Discovery) | What the house does about it |
| --- | --- |
| **Play-through rate**: how often seeing the tile turns into a play | The icon and the first thumbnail. Test them (thumbnail testing in Creator Hub) and keep the winner. |
| **First-play bounce** (leaving within 60 s, or 1–3 minutes) | A new guest lands in the lit Foyer, not a menu; the objective says "Take a seat at any table in the Salon"; the Concierge offers the tour. Watch this number after every update. |
| **Play days per user** (day 1, days 2–7, days 8–28) | The Nightly (one table for everyone, every day), the Evening and Week Commissions, the Ledger's pages, seasons, the Ballroom's evenings. |
| **Playtime per user** (counted up to 60 minutes a day) | Rooms to move up through, duels, the Suite, the Terrace. |
| **Intentional co-play days**: coming back to play *with friends* | Invite key, Library duels with a friend, trading, the Ballroom, Soirées. This is the signal invites feed. |
| **Qualified play sessions, spend days** | Honest offers only, never pay-to-win: revived points never count for the boards. |

Two more things from Roblox's discovery guidance worth keeping in mind:
- Pages whose pictures don't match the game, and pages that lead with giveaways ("free
  Robux"), are shown to fewer people. Every picture in `marketing/` is drawn from the game's own build:
  the same rooms, furniture and screens a guest sees (in Roblox the lighting is richer).
- Players who come from ads, invites, search or social links don't feed the Home ranking
  directly: they're for bringing in the first players. What makes Roblox recommend the game is
  how those players (and the Home-page ones after them) stay.

**Where to look:** Creator Hub → your experience → **Analytics** → Discovery (Home
Recommendations) and Retention. Write down D1 and D7 retention and first-play bounce before
and after every update.

---

## 2. The kit in this repository

| File | Use |
| --- | --- |
| `marketing/icon-512.png` | The game icon (Creator Hub → Places → Icon). |
| `marketing/thumbnails/01-maison-noir.jpg` | Thumbnail 1, the cover: the Grand Foyer and the name. |
| `marketing/thumbnails/02-sort-the-treasures.jpg` | Thumbnail 2: the sorting screen itself, what you actually do. |
| `marketing/thumbnails/03-the-ballroom.jpg` | Thumbnail 3: twenty tables, Lights Out. |
| `marketing/thumbnails/04-the-terrace.jpg` | Thumbnail 4: the Terrace's fire pit and bar. |
| `marketing/thumbnails/05-library-duels.jpg` | Thumbnail 5: duels with a friend. |
| `marketing/thumbnails/06-the-vault.jpg` | Thumbnail 6: the Vault. |
| `marketing/thumbnails/07-the-house-at-night.jpg` | Thumbnail 7: the facade at night. |

All are 1920 × 1080 (Roblox's preferred 16:9 size), under 3 MB each, in the order to upload.
Roblox allows up to ten images or videos on the page.

### Build 147: retire these, take new ones in Studio (the Shot Kit)

A guest who played said the thumbnails look AI-made, and they're right about why.
- The sets above (and `marketing/thumbnails-94/`) were drawn outside the game: one poster guest
  copied three times, dark rooms, big gold words.
- Not one brainrot is in them, and the game is now about brainrots. The 2024 set still says
  "Maison Noir · sort, collect, duel".
- Don't upload them again.

The new ones are the game itself, posed and lit in Studio with your own avatar and the real
brainrots (`client/UI/ShotKit.luau`):

1. In Studio: **Test → Device**, add a **1920 × 1080** screen and pick it. Then **Play**.
2. Press **F7**. The game's interface goes, the camera, light and cast for shot 1 are set, and your
   avatar stands on its mark, posed. **[** and **]** step through the shots.
3. To make a shot better: **W A S D Q E** move the camera (hold **Shift** for slow), the
   **arrows** turn it, **Z / X** zoom.
   - **P** prints the camera to Output; paste it over that shot's `from`/`at`/`fov` in
     `ShotKit.SHOTS`.
   - **R** goes back to the shot's own camera.
4. Press **H** to hide the guides (the gold 16:9 frame and its thirds), then take the screenshot.
5. Press **F7** again and everything goes back as it was: the interface, the light, the camera
   and your avatar.

It works only in Studio, never in a live server. It changes nothing that's saved.

| # | Shot | What it sells | Notes |
| --- | --- | --- | --- |
| 1 | Become the richest guest | The whole game: you, rich, with real brainrots round you, in a mansion | **The cover.** Golden light in the Foyer, arms up. Tralalero, Bombardiro, Ballerina and La Vaca around you. |
| 2 | Collect real brainrots | The collection: names players know, in a row, theirs to own | Bright. Six brainrots in front of the Grand Stair, you pointing at them. |
| 3 | They earn while you're away | Your own suite, your brainrots in it | Golden light, hands on hips. |
| 4 | The Terrace at night | Evenings at the house, together | Night light, dancing, Ballerina, Bombardiro, Chimpanzini and Tralalero round you. Best with friends in the shot: ask two or three to stand in the frame (Team Test). In the preview Tralalero stands partly behind an armchair: nudge the camera, or his spot in `SHOTS`. (The Grand Ballroom is a separate place, so the kit can't stage it.) |
| 5 | The house at night | Come in | The lit front door, brainrots on the steps, waving. |

What makes a thumbnail get clicked (Roblox's own guidance and the DevForum's, sources below):
- **One idea per picture**, with a clear subject in the middle. Characters' faces are big and
  readable even at the size of a phone's tile.
- **Bright and saturated** beats dark and moody at small sizes. The kit's light is set for that;
  don't grade it darker.
- **Real gameplay**, not a drawing. The page must show what the game is.
- **Few or no words** on the image. If you add any, use two to four big words in the middle 80%
  (edges get cropped on some screens). Never put prices, "FREE", or anything the game doesn't
  have.
- **Test before you settle.** Upload two or three versions of the cover and use Creator Hub's
  thumbnail testing / personalization. Keep the one with the higher play-through rate (Creator
  Hub → Analytics → Acquisition).
- Remake them after any big update, and when the brainrots change (`Roster.REAL = false` removes
  the real ones from the game; retake every shot if you flip it).

---

## 3. Launch week, day by day

**Day 0 (publish day)**
1. Everything in `LAUNCH.md`: page words, icon, thumbnails, questionnaire (with **paid item
   trading: yes**), products, switches.
2. Play it yourself on a phone and on a computer for ten minutes. Check the first minute feels
   good: you spawn in the light, the objective is clear, a table is easy to find.
3. Invite three or four friends with the **Invite** key and play together: duel in the Library,
   trade a curio, watch a Ballroom evening.

**Day 1**
4. The referral banner: Creator Hub → Engagement → **Referral Rewards** (words in `LAUNCH.md` §6).
   Roblox lets you publish it once the game has been live for a day.
5. An **Experience Event** for the first Ballroom evening (section 4 below).

**Days 2–4**
6. Post the first short video (section 5) and the announcement (section 6).
7. Read Analytics: first-play bounce, D1 retention. If bounce is high, watch a friend's first
   two minutes and fix what confused them before spending anything on ads.

**Days 5–7**
8. If D1 retention looks healthy, run the first small ad test (section 7).
9. Ship a small update with what you learned, and post its notes (section 8).

---

## 4. Experience Events (Creator Hub → Engagement → Events)

Events show on the game page and remind players who choose "Notify me". Make them real
things that happen in the house:

| Event | When | Words |
| --- | --- | --- |
| **Lights Out: the opening night** | your first busy evening, 1 hour | Twenty tables, one Ballroom. The lamps go out one by one until one is left. Bring a friend to the Gallery. |
| **Golden Hour** | weekly, 30 minutes (start it from House controls) | Every Gilt counts double for everyone in the house. |
| **The Soirée** | weekends | Your best evenings this weekend count. |
| **A new season** | when the season turns | The house dresses for the season: new pieces, new curios. |

Never schedule an event that doesn't actually run in the game at that time.

---

## 5. Short videos (TikTok, YouTube Shorts, Instagram Reels)

Vertical 1080 × 1920, 15–30 seconds, recorded in the game (Studio's **View → Video Record**, or
any screen recorder, with the phone layout). Use the game's own sounds or music you have the
rights to; never other people's songs or videos. (These sites need you to be 13 or older; if
you aren't, ask a parent or guardian to post them.)

**Video A: "POV: you work at the most expensive house on Roblox" (20 s)**
| Seconds | Shot | Caption on screen |
| --- | --- | --- |
| 0–3 | The doors open onto the Grand Foyer, chandelier above | POV: your first night at the Maison |
| 3–12 | A Salon table: three quick filings, the combo banner, a gilded piece | sort it before the clock runs out |
| 12–17 | Walking up the Grand Stair into the Ballroom | then the Ballroom |
| 17–20 | Logo on black | Maison Noir · on Roblox |

**Video B: "Last lamp standing" (25 s)**
| Seconds | Shot | Caption |
| --- | --- | --- |
| 0–4 | The Ballroom from the Gallery, twenty lamps lit | 20 players. 1 lamp left at the end. |
| 4–20 | Lamps going out around the ring, cut to your own table, pieces flying | (no caption: let it play) |
| 20–25 | The last lamp, then the logo | would you survive Lights Out? |

**Video C: "Rating luxury items in 10 seconds" (15 s)**
Quick cuts of the sorting screen's best pieces (the gilded watch, the pearls, the gold bar)
with the game's chime on each correct filing; end on "Maison Noir, on Roblox".

**Hashtags:** #roblox #robloxgames #maisonnoir #luxury #puzzlegame

---

## 6. Ready-to-post words

**Announcement (Roblox group, Discord, X/Bluesky):**
> Maison Noir is open. A luxury house at midnight: sort watches, jewels and gold into their
> cases before the clock runs out, duel a friend in the Library, and survive Lights Out in the
> Ballroom. Furnish your own Suite, fill your Vault, and meet everyone on the Terrace.
> Free to play, nothing sold wins a game. Search "Maison Noir" on Roblox.

**Update post:**
> The house got grander again: every room is 1.6 times its old size, the Suite has a marble
> fireplace and front doors worthy of it, and the fireworks are now a full pyromusical, Japanese
> hanabi to taiko drums, red, white and blue to Sousa, and a golden finale to Handel. Bring a
> friend with the Invite key: on their first visit you're both thanked in Gilt.

**Event post:**
> Tonight: Lights Out in the Ballroom. Twenty tables, one winner. Come and play, or watch from
> the Gallery.

Never offer anything in exchange for likes, favourites or follows; ask people to play, and to
bring a friend.

---

## 7. Ads on Roblox (Creator Hub → Ads Manager)

Roblox's own ad tool can show the game as a sponsored tile on Home and in Search, or as ads
inside other games. An ad account needs a Roblox account aged 13 or older; paying by card needs
18 or older (younger creators can buy ad credits with Robux). Start small and measure:

1. **Test**: one sponsored-experience campaign, a small **daily** budget for 3–5 days, with the
   cover thumbnail. Let Roblox set the bid.
2. **Judge it on**: cost per play, and above all **D1 retention of the players the ad brought**
   (Analytics, by traffic source). Cheap plays that leave in a minute are worth nothing.
3. **Keep or stop**: if ad players come back the next day about as often as everyone else,
   keep the budget and try a second thumbnail; if they don't, stop and improve the first
   minutes of the game before spending more.
4. Never run ads with pictures or words that aren't in the game.

Spending on ads can't buy a place in Recommended For You; it brings players in, and their
behaviour does the rest.

---

## 8. Update notes

Post a short note with every update (the game page's description can carry the latest line).
Ready for this one:

> **The Grander house.** Every room is now 1.6 times its drawn size, and you walk a little
> quicker to match. **Your Suite** has a marble chimneypiece with a real fire, a gilded
> overmantel, tall lacquered front doors with "Your Suite" in gold over them, and furniture a size
> up, dressed to the last detail. **The fireworks are a pyromusical**: three acts, each to its own
> score, from Japanese chrysanthemums to Niagara Falls pouring down the front of the house and
> the house's monogram written in gold in the sky. **The Golden Transformation** is now the
> Midas touch: your whole Suite turns to gold, coins rain, a choir sings and a crown settles on
> your head (only you see your Suite and its shows; Salutes are for the whole house). Salutes
> shine brighter too: gold confetti, a followspot with rose petals, a wave of chandeliers, and
> a midnight that chimes. **The grand piano** sounds again, the first note to the last.

---

## 9. Build 105: the free push (no paid ads)

**The trailer.** `marketing/trailer-105.mp4` (37 s, 1280×720, no sound). It's cut from the
game's own renders: the five attractions, the Brainrot Market door and room, the Auction stage,
the Brainrot Gallery, the Infinity Pool and the Suite terrace. Every caption says something the
game really does. Add music before posting: your own, or a track you're licensed to use (Roblox's
audio library tracks are cleared for use inside Roblox, not for TikTok or YouTube). Luxury Island
is left out, because it's marked coming soon.

**Upload it** as the game page's video (Creator Hub, then Places, then Thumbnails & Videos).
Then post it as a Short or Reel with the hashtags in section 6.

**Real footage to record next** (Studio, then a phone screen recording; 5 to 8 seconds each,
vertical 1080×1920 for Shorts):

1. A squad of six brainrots walking behind a player through the Foyer.
2. A Midway Steal: a carrier robbed mid-run, then the thief banking it.
3. A Basement Push near a jump.
4. A bid landing at the Grand Auction, with the toast on screen.
5. The Brainrot Market plinths at midnight UTC, when the picks change.
6. Diving into the Infinity Pool, then the city at night from the terrace.
7. A group of four going up to the Executive Suite together.

**Hooks for the first second** (text on screen, with true words only):

- "POV: your brainrot squad follows you everywhere"
- "He robbed me MID-HEIST"
- "Bidding on a limited brainrot. One winner."
- "Building the Infinity Pool in my Suite"

**A free weekly rhythm**

- One Short a day for the first week: rotate the clips above.
- Run a Roblox Experience Event for each Auction close (Sunday 19:00 UTC). It's free, and it
  shows on the game page.
- Post update notes (section 8) on every build. Pin the newest in the group.
- Ask friends and players for a "Like" and "Favorite" only in plain words. The game never pays
  for them.

What a post does for the game is measured in Creator Analytics (Discovery and Acquisition). Keep
what brings players who stay, and drop what doesn't.

## Sources

- Roblox Creator Hub, Discovery: https://create.roblox.com/docs/discovery
- Roblox Creator Hub, Friend Invite Reward System (referrals): https://create.roblox.com/docs/production/promotion/referral-system
- Roblox Creator Hub, Experience Guidelines (questionnaire, paid item trading): https://create.roblox.com/docs/production/promotion/experience-guidelines
- Roblox Creator Hub, Experience Thumbnails: https://create.roblox.com/docs/production/promotion/thumbnails
- Roblox Creator Hub, Game icons: https://create.roblox.com/docs/production/promotion/game-icons
- DevForum, 5 tips from Roblox staff on thumbnail personalization: https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689
- DevForum, "Is my thumbnail good enough to have a good CTR?" (feedback thread): https://devforum.roblox.com/t/is-my-thumbnail-good-enough-to-have-a-good-ctr/3901355
- Roblox Creator Hub, Ads Manager: https://create.roblox.com/docs/production/promotion/ads-manager
- Roblox Newsroom, Optimizing discovery (June 2026): https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox
