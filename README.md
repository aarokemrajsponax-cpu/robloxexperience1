# Steal A Cocoon

Fight over glowing cocoons in 90-second rounds. Whoever held a cocoon last when the clock hits zero
wins it, and there's a pet inside.

The full plan is the [design and technical blueprint](https://claude.ai/artifact/KQyFs31pUKmwDo61LdFW91).

## Where it is

**Your base.** Everyone gets one of eight round an island. Cocoons open in the nests on the right (each
on its own clock, ten at once, in two rows), pets stand at the back and earn money, the money waits on the pad
outside, and four machines on the left make you faster, stronger, harder-hitting and better at holding
on, up to level 100 each: every level makes your pets earn a little more, and every tenth brings a cocoon.
There are 53 pets, 37 of them in the ten ordinary kinds of cocoon, from Common to Blessed (about 1 in 25,000); finding
every one of a kind is worth 5% more money for good. The odds of each are in the Pet book. Everything is saved, and pets go on earning a little while you're away (a tenth as much, for up to
eight hours, so playing is always worth more).

**The arena.** PLAY, or the elevator in the middle of the island, takes you up, always for free.
There are three arenas, taking turns: the **Garden** by day
(white stone, hedges and gold), the **Observatory** by night, and the **Oasis** at sunset (rooftops to run
along, and lanes between them). Eleven weapons to buy with money and thirteen abilities (four
at a time, each on its own button), health and knock-outs, a
Boost button, high places, secret ways through, launch pads, moving platforms, power stations and a
one-use portal. There are always fewer cocoons than people after them (four
for seven, five for eight), and it stays so when somebody goes home half way. One player is enough:
computer players fill a quiet round to seven, one steps aside the moment somebody else joins, and with five
real people or more there are none. Cocoons you win are in your nests when you get home.

**Waiting for each other.** A round waits by how much of the server has ridden up for it: one of eight,
1:30; half, 0:45; everybody, 3 seconds. The clock drops as more arrive and never goes back up. Beside PLAY,
everyone at home sees how many are ready and how long is left, or that there's a fight with room to jump
in. Nobody has to wait: **START NOW** (or E) starts it against bots. With others waiting it's a vote, and
more than half decide. A new player's first two rounds vote for themselves. The numbers are
`Config.Round.wait`. Somebody who rides up during a round goes straight into it, while there's a place in
it: nobody has to stand and watch.

**Bots as good as you.** After each round the server reads how you played: won or not, how long you held
one, how many swings landed, hits given against taken, knock-outs. That moves a number between 0 and 1
(saved, and never sent to a screen: all anyone sees is the name of the round's step, such as "Sharp"),
and against you the computer players react, aim, run, team up and
use abilities about that well, so that most people win around two rounds in three. They never get more
health, speed or grip than you. Knocked out, they ease off you for the rest of the round; left alone
with a cocoon, somebody soon comes for it. Good ones pay up to half as much again, and the round's title
says so. It's `src/shared/Skill.luau` and `Config.Skill`; rounds with only people in them count for
nothing. Somebody using a weapon or a power they bought for Robux gets to feel the difference first: the
computer players only catch up beyond that (`Config.Skill.paid`).

It also gets harder the further you've come. Battles, training and different pets found each count
(`Skill.far`): somebody a long way on is aimed at winning nearer one round in two, and the rivals never drop
below what that much progress is due, however badly a round went (`Config.Skill.further`). Tougher rivals pay
more, so it's worth it.

`tests/fair.luau` and `tests/crowd.luau`
print how that works out for players of every sort, and `tests/versus.luau` does it for people against people:
every level of skill, way of playing, weapon and amount of training in the same rounds. The computer players hit
with nothing much finer than the best weapon anybody in the round has in hand (`Config.Bots.arms`).

**The prize.** In every round one cocoon is always a good one, with odds of its own: Rare 20%, Epic 32%,
Legendary 32%, Mythic 13%, and 3 rounds in 100 something finer still (Celestial 2.4%, Secret 0.5%, Ethereal
0.09%, Blessed 0.01%). The others are ordinary: Common 58.8%, Uncommon 27%, Rare 10%, Epic 3%, Legendary 1%,
and less after that. Both are columns of `Config.Rarities` (`prize`, `chance`), and every "1 in" the game
shows counts both (`Pets.often`). It can be anywhere in the arena: in the middle, computer players got to it first
nearly every time.

**Unleash.** Everybody has a meter, and it's the big button with their own pet's face on it. Holding a cocoon, hits,
grabs, steals and knock-outs fill it, and being robbed or knocked out fills it fastest, so whoever's having the worst
of it is the next to do something about it: somebody new fills it once a battle or so, somebody good twice. Press it and
the pet that walks with them leaps out, grows as tall as a house, roars and **stomps**: everybody within 24 studs is
thrown back, whatever they were holding flies out of their hands, and for 0.8 seconds nobody but the one who did it can
pick that up. (A Bubble Shield, or having just come back in, keeps you safe.) For seven seconds more it goes about with
them, bringing its paw down on whoever has a cocoon (the mark on the floor says where, 0.7 seconds before), or stands
guard over theirs, and they run faster and hit looser. Every pet is exactly as strong as every other; finer ones are only
bigger to look at. Whoever has none is lent a hamster. Two giants at once at most, theirs with a rest between, and a computer player's goes home if a
person wants the place. The rules are in `src/shared/Contest.luau` and `src/server/Giants.luau`, the numbers are
`Config.Unleash`, and what it looks like is `src/client/Views/GiantView.luau`.

**The ring.** With 25 seconds left a wall of petals, sand or starlight comes in from the edge, and everybody's Boost is
ready to get in with. By 8 seconds left there's a ring 58 studs across round the middle, and everybody's in it. Dashes
on the floor show where it'll stop from 31 seconds. Outside it you're blown back in and your grip slips away; it never
hurts anybody. Loose cocoons come in with it (`src/shared/Closing.luau`, `Config.Closing`,
`src/client/Views/ClosingView.luau`).

**The shape of a battle.** Three, two, one, STEAL; the first giant about half a minute in; the ring; and the last ten
seconds, when whoever's holding one hears nothing but their own heart, and the screen says how many are after them. A
steal in the last three stops the world for a moment. The results can be read or skipped: once everybody who was in it
has pressed Play again (or E), the next one starts. Whoever won nothing sees what they did, and one true thing about it.
Having one is never the quiet part: held in peace for five to nine seconds (less, the better the others are), and somebody
comes for it, right up to the end (`Config.First.peace`, `src/server/Rival.luau`; not in anybody's very first battle).
`tests/pulse.luau` measures all of it with stand-ins: how many go home with a cocoon, how often they change hands, how
long anybody goes with nothing happening to them.

**The Cocoon Storm.** For the first ten minutes of every hour, on every server at once, each round has two of
those good cocoons and one more in all (`Config.Storm`; when it is comes from the clock alone, `src/shared/Storm.luau`).
Everybody's told as it starts, the home screen counts down to it from a quarter of an hour before, and What's
on says how long until the next. The odds on every screen count what it adds.

**Blows that land.** A hit sends somebody off fast and slower and slower till their legs have the ground
again, exactly as far as before, and a hard one takes them off their feet (`src/shared/Push.luau`). Bodies
give way and spring back, a wall stops them with a thud and dust, and one hit after another is counted.
Knocked out, they go soft and flop over, no more than that (`src/client/Views/Ragdoll.luau`: a copy, on each
screen, gone when the real one is wrapped up). Boost is three seconds of really running: 1.7 times as fast, 1.38
with a cocoon (`Config.Boost`). Three knock-outs without going down and a fighter's **on fire**, for
everybody to see, until somebody stops them (`Config.Contest.fire`). Whoever holds a cocoon can shove
everyone near them away: that's what throws you back when you run in on one, and it says SHOVE! when it does.

**Comebacks.** Nobody should lose all evening. Two rounds running with nothing won (one, for somebody who has
never won), and they're 75% stronger in the next: their grip, and how much each hit loosens somebody else's.
It says COMEBACK! as the round begins, goes up with every loss after that to 150% at most (too little to be worth
losing on purpose for) and ends with a win, and the
computer players give them the room they give a beginner (`Config.Comeback`). In `tests/crowd.luau`, weak
players alone against computer players went from eight lost running, at worst, to three. Between real people in
a full server it hardly shows: nobody there is told to go easy.

**The While You Wait phone** (`src/client/Phone/`). Between rounds, while watching one, or at home once the
tutorial's over: the Phone button (or P). Pet Flaps (fly a pet through the trees), Pet Dunks (drop it through the
hoops), Petstagram (18 photos that sit still till they're tapped, and then play what happened next; tips; and
what's just been hatched in this server) and Cuddle (stroke a pet:
its fur bends, it leans in, purrs, and has a favourite spot). It puts itself away when a round begins, and a game
waits where it was left. Nothing on it costs or pays anything; the server keeps bests (`save.phone`) and turns away
scores there wasn't time for (`Config.Phone`). `tests/phone.luau` plays all of it on six screens. Between rounds,
until they've opened it, an arrow points at its button: "Play while you wait!" It looks like a phone, not like the
rest of the game's menus: near-black, thin icons, no outlines (`Skin.luau`), and pets with real fur (`Fur.luau`).

**Cocoon Road** (Goals, `src/shared/Road.luau`). Twelve steps, new every day: five prizes in a row, and
one line under them that fills up. A round played is a step, and a cocoon won is two. Along it wait money, an Uncommon, more money, a Rare, and an Epic at the end (about eight rounds
in all). The results card says how far it is to the next thing. A round stood through isn't a step, and nothing's
lost by missing a day. (`Config.Road`)

**The runaway cocoon** (`src/shared/Runaway.luau`). Hardly ever (one time in a thousand, asked every five minutes:
about one in three and a half days on any one server) a cocoon gets loose on the island and runs for it, in red
trainers, for a minute; and it's always a Celestial or something rarer. Touch it and it's tagged, for a few coins, and
it's off again; three tags catch it (two more for each other person about, up to nine), and whoever makes the last tag
keeps it. Where it is is worked out from the clock on every screen, and a tag is the server's word alone.
(`Config.Runaway`, `tests/runaway.luau`)

**Twists.** About seven rounds in ten have one, named before the start and beside the clock: everyone's
faster, cocoons slip more easily, Boost comes back sooner, better cocoons, two extra cocoons, or a rare
one that lands late. The chances are in the Guide and in `Config.Twists`. The results show who held
longest, hit most and knocked out most (a little extra money for each), and who's staying for another.
A round pays for what you did in it, and more the more your pets earn. The results also show which of today's
goals is nearest to done, and how near.

**On the edge of it.** With a cocoon in your hands and somebody coming for it, the edge of the screen reddens
on their side and a heart beats faster the closer they get. Whoever takes yours is marked, through walls, for
twelve seconds: take it back and it's REVENGE. One short line under the clock says what's worth knowing just
then (who has the finest cocoon, whose grip is nearly gone, how many are still free), never two at once and
only what's true; a new player's first rounds are left to the hints. With twenty seconds to go everybody's Boost
is ready again (`Config.Round.rushTime`). The big moments come in round the whole screen, colour and drawn lines
from every edge, with the middle left clear (`src/client/UI/Surround.luau`): red for somebody sent after you, a
cocoon taken off you, being knocked out or the raccoon crashing back in; gold for getting it back and for
winning; a surprise in its own colour; and in the last five seconds the edges beat with the clock. "Less
shaking" in Settings takes the lines away and halves the colour. All of it is `src/client/Controllers/Tension.luau`. Nothing is
picked up, and nobody's shoved, through a wall, and anybody who ends up stuck inside one is put back where
they last stood. `tests/tension.luau` checks the lot.

**Surprises.** In about half the rounds something happens around half time, told a few seconds before: a
golden moth to hit for coins, a crown on the best cocoon that pays whoever steals it, or the arena's own (a
whirlwind that throws people and cocoons about, stars that fall into marked circles). Nobody drops what
they're holding because of one, it never happens in a new player's first rounds, and never the
same one twice running. `Config.Surprises`; what they do is `src/server/Surprises.luau`, where they go is
`src/shared/Surprise.luau`.

**The eight bots** each play their own way, and look like it: Pip bolts early, Mo goes for whoever has the best
one, Zuzu hides up high, Taz would sooner fight, Fig sleeps through half the round, Lulu only takes the finest,
Oz lives on abilities, and small Kevin follows the winner about with a trout and robs them at the end. How good
they are is still down to you. `Config.Bots.cast`.

**How hard they try.** Every battle asks a bit more than the one before, and more *more* each time, up to a
limit (`Config.Skill.climb`): quicker to react, readier to attack, better at letting go of a lost cause, and
bringing more abilities. How somebody's doing matters as much as how far they've come: on a losing run the climb is
a good deal flatter, on a winning one steeper. From the sixth battle on they also team up now and then: two, three or four
go for the same cocoon at once, at no fixed moment, and sometimes one comes alone (`src/server/Rival.luau`,
`Config.First.pack`). `lune run tests/fair.luau climb` shows where that takes players of different kinds.

**Goals, fusing and stars.** Three goals a day, paid the moment they're
done; all three bring a Rare cocoon, and a missed day costs nothing. Three pets alike (same pet, same
finish) can be fused into one in the next finish: plain, golden, starlit. With all four kinds of training
at level 10 a player can evolve and get a star, at level 20 another, and so on up to ten at level 100. Nothing
is lost by it: everything their pets earn goes up by a quarter for good, a Legendary cocoon comes with it, and
a gold star shows beside their name. (Saves from when training stopped at 10 are carried over when they're
opened: each old level counts as three.) `tests/money.luau` adds up how long the road is: about level 31 after
three hours of play, 55 and four stars after ten, 88 after forty, 100 and nearly ten stars after a hundred. The numbers
are in `Config.Goals`, `Config.Fuse`, `Config.Stars` and `Config.Economy`; the server's side is in
`Services/Daily` and `Services/Bases`.

**For the people who play for hours.** Three things with no end in sight, on pages that were there already, and
none of it for sale:
- *Extra goals.* Once the day's three are done there's one more, and after it another, for as long as anybody
  likes: thirteen kinds in turn, each paying a minute of income, and every fifth a cocoon up to a Legendary. One
  can be swapped for the next, once a day and again after each that's finished. (`Config.MoreGoals`, `Goals.more`, `Services/Daily`.)
- *Weapon mastery.* Hits, knockouts and cocoons won with a weapon fill its bar: Bronze, Silver, Gold, Diamond,
  Master. It never makes a weapon hit any harder. It shows in their hand, for everybody: bands of the metal round
  the handle and a streak in its colour, and from Gold on the whole weapon turns to it and glitters. Each rank pays
  a little and makes their pets earn 1% more for good. A weapon that was only lent can't be mastered.
  (`Config.Mastery`, `Shared/Mastery`, `Models/Weapon`, `Views/WeaponView`.)
- *World numbers.* Every Mythic pet or better has a number of its own, the first there ever was being #1: how many of
  its kind have hatched, over every server there is, counted by Roblox and never made up (`Config.Numbers`,
  `src/server/Services/Numbers.luau`). It's on the card as it hatches, in the news, by its name, and in the Pet Book,
  which says what the next one's will be. Without a number to be had (in Studio, with no access to the store) it has none
  until there is.
- *The rarest pet here.* Behind the elevator there's a big gold stand, and on it, nearly three times life size, the rarest pet anybody
  on the server has out, with whose it is. Hatch a rarer one and it's yours (`src/client/Views/RarestView.luau`).
- *Golden and starlit pages.* The Pet Book keeps which pets somebody has ever had golden and starlit, hatched or
  fused. Every new one pays, and a whole kind in gold is worth 5% more money for good, and again in starlit.
  (`save.shine`, `Economy.setLift`; older saves start with what they own.)

With all three, `tests/money.luau` has somebody at training level 82 after thirty hours; without them (`plain`), 76.

**Presents, and a bad run.** Every day somebody plays there's a present waiting at home, seven to a card:
five cocoons, up to a Legendary, and two lots of money worth half an hour and an hour of what their pets
earn. Then a fresh card. Days missed cost nothing: it counts days played, not days in a row. The page is
under Goals; the numbers are `Config.Presents`, the server's side `Services/Presents`. Never sold for Robux.

**Opening a cocoon.** The screen blinks, a glass tube comes down over the nest, and the cocoon goes up it: out of the
roof and through one place after another, each nothing like the last, and the cocoon wearing each of them. At the end
of every one there's a gate, and every gate makes it nine times as lucky (x9, x81, x729...), with how high it is on a
line across the screen. Nobody knows how many gates it'll get, so nobody knows how high it'll go. At the top it hangs,
turns over, and comes all the way back down on fire, through all of it, and lands on the grass in front of your base as
tall as a house. Then it's yours to crack: a press is a crack, and one comes by itself after a second or so, and the
light in it goes up a kind with each, to what's really in there. Then there's only the black shape of it, with the light
behind, bigger with every blow, and the odds of it climbing to exactly what they are. It bursts, the pet stands over
the house and roars, and it comes tumbling down to its own size beside you with its card.

- *Each kind has a way of its own.* A Common goes up through the clouds and the jungle. A Legendary or Mythic goes by the
  deep, a funfair and the inside of a clock to a gate of gold and fire. Celestial: ribbons of light, living cells, an eye as
  big as the sky, wheels inside wheels. Secret: a vault, a machine, a hall of mirrors, a whole universe. Ethereal: dreams,
  and something enormous that catches it and throws it back. Blessed: a rocket past the Moon to the gates of heaven, and
  down again to the core of the Earth. Anything that's in fewer than about a third of a fine cocoon goes on up twelve
  dimensions as well, from a point to everything there is. Which goes where is `Shared/Climb`; the places are in
  `Views/Lands`, each a colour, a light and up to ninety parts (`Views/RealmKit`).
- *The luck is real.* The server decides how many gates, multiplies, and uses that number: it's how many times as likely
  each **size** is. A pet can come out Big, Huge, Massive, Colossal or Titanic, and earns up to twenty times as much
  (`Config.Sizes`, `Config.Luck`, `Shared/Luck`, `tests/luck.luau`). It's as big as that in your base, behind you and when you
  unleash it, and everybody on the server hears about a Massive one or bigger. Which pet it is, and whether it's golden, have
  odds of their own that no luck changes.
- *How long it takes.* About nine seconds for a Common; up to about half a minute for the finest there is, with every gate. A press
  always moves it on, **Skip** ends the trip, several in a row get quicker, and somebody's very first is short (under five
  seconds with a press or two, under eight without).
- *What it never does.* It never says a pet's rarer, bigger or luckier than it is, nothing's ever "nearly had", and no light finer
  than what's in it is shown. The screen never flashes more than three times a second. With the calm setting there are no
  punches or buzzes and the flashes are faint.

`Controllers/Reveal` is the order of it all and the camera (`Reveal.first` is somebody's very first), `Views/Ride` the trip,
`Views/Finale` the black shape and the odds, `UI/Ascent` the words and numbers on it, `Views/Shell` the cracks and the eye,
`Views/Films` the finest ones' openings, `Views/Swell` makes a pet or a cocoon any size, `Views/Double` is the you that's in the
picture, `Views/Afar` what everybody else on the island sees (a pillar of light, and the giant over your base), `UI/Headline` the
words and stamps, `Fx/Calls` what each pet sounds like, and `Fx/Buzz` shakes a gamepad or a phone. `tests/hatch.luau` opens every
pet in the game, every way; `tests/ride.luau` every kind with every number of gates; `tests/realms.luau` looks at every place.

**Trading up.** Five pets of one kind of cocoon can be handed over for a cocoon of the next kind up, in the
Pets menu: so the finest are something to work towards, and never only luck. The pets that would be missed
least are put forward first, a pet that's pressed stays, and golden ones, starlit ones and the one walking
with its owner can't go (the server checks all of it). `Config.Trade`, `Economy.tradable`.

**Awards.** Twenty-three things to have done once, under Goals: winning, stealing, collecting, Vespera, the three
arenas, evolving. The server counts them (`Services/Awards`, `Shared/Awards`) and pays each one the moment
it's done, five minutes of what their pets earn. Which there are and what they pay: `Config.Awards`. Six of
them can bring a Roblox badge too: see `src/server/BadgeList.luau`.

**Abilities.** Thirteen of them for the game's money, and four carried at a time: Dash, Repel Burst, Cocoon
Magnet, Second Wind, Bubble Shield, Decoy, Iron Grip, Helper Bot and five more. Each has its own cooldown,
look and sound, and computer players get as many as the players in the round have. The trails and
auras are only for looks. All of it is in the menus on the left and at the stalls on the island.

**All year round.** There are thirteen seasons, one after another with no gaps, each with its own cocoon,
pet, trail or aura, weather and look for the island. Winning in a season earns its rewards (3, 15 and 40
cocoons), and on its special day the season's cocoon is in every round. The season's button over PLAY
shows it all, and the whole year. The dates are in `src/shared/SeasonList.luau`.

**Pets that notice you.** Every pet breathes, blinks, wags and gets about in its own way; and when somebody
comes near, it turns its head to them and jumps up at the first sight of them (`src/client/Views/PetView.luau`).

**Friends.** Each friend on your server makes your pets earn more (20% for the first, 10% for each after,
50% at most), and there's a button to invite them.

**Codes.** The gold button on the left, with a ticket on it, opens a window of its own to type one in. `HATCH` and `TYLER7` are in `src/server/CodeList.luau`
(which never reaches a player's device), every season has its own (`WINTER26`, then `GALA27`...), and the
owner can make more while playing. It's there from the first second, before there's anything else to press, for
whoever has come for a code: right under the money, sliding along as the other buttons turn up.

**The first few minutes** (`src/shared/First.luau`). The whole game's a circle: *steal a cocoon, hold it till zero,
hatch it, unleash the pet in your next battle.* So they go round it once before anything else, in about ten seconds:
a raccoon has your cocoon, you steal it back, it opens there and then in your hands, out comes a giant that's yours,
and there's PLAY. The first battle shows you what to do as it happens. Everything else waits till you're home from it:
the money, a machine, and the raccoon coming back for more. The guide is two battles long; after the second Orin leaves them to it, the arrows at home stop, and
the island's theirs. The buttons turn up a few at a time and they're all there by the third battle (the shop's there from
the first battle on, for anybody who wants it). The computer
players go for a new player from the first battle on, a little slower at first and less so each round
(`Config.First.ease`). After that first one every cocoon is won: nobody's given one for turning up.

**The screen** fits itself to anything from a small window to a TV, and again if the window changes size.
Roblox's own player list, health bar and backpack are off; its chat sits at the bottom right on a computer
and starts folded on a phone.

## Vespera, the Hollow Monarch

A boss battle for one to eight players, open every day from **3 AM to 11 PM Eastern** (New York's own
clock, summer time included, worked out on the server). Her gate stands at the end of the bridge past
the welcome arch: sealed, with a countdown, then open, with its wings spread and the light turned to
dusk. Everyone's told five minutes before and when it opens.

- **Going in** costs $500 of the game's money, shown first and taken by the server. Leave before she
  wakes and it comes back; lose and part of it does. A group gathers for up to 30 seconds, or less once
  everyone's ready, and friends can still join in the first phase.
- **The battle** is in the Monarch's Domain, a garden and palace a long way from the island. Three phases:
  the Awakening, the Monarch's Challenge and the Final Showdown, where the outside of the floor falls
  away. Every attack is drawn on the floor before it lands. Moonblooms have to be lit to break her guard,
  and a friend who's down can be helped up. Her health grows with the group, and she's gentler on
  somebody who comes alone. She opens with an entrance of seven seconds that anyone can skip.
- **Stolen light.** Some of what she throws can be hit straight back at her: a swing at the right moment
  returns it, and enough of it drops her guard, when everything hits her twice as hard.
- **After a loss** the next try is easier, a little each time up to nearly half, until you win; the card at
  the end says who did what.
- **The first win each day** always gives a Dusk cocoon, 10 moondust and money, with a 6% chance of the
  Monarch Wings and 3% of the Crown of Vespera. A Dusk cocoon has an 8% chance of the Monarch Butterfly.
  All three can also be bought with moondust (60, 90 and 120), so nobody has to be lucky. Every chance is
  shown at the gate. None of these three is sold for Robux.

All the numbers are in `Config.Vespera`; `on = false` there takes the whole event out. The rules are in
`src/shared/Vespera.luau`, the server's side in `src/server/Services/Court.luau`, and the screen's in
`src/client/Controllers/Court.luau`.

## The owner's shows

What the owner starts from their panel, for everyone (this server or all of them; now, or in one or five minutes,
with a notice first so people can come back for it):

| On the panel | What's there |
| --- | --- |
| **Admin Abuse** | Ten nights of four skies each: Admin Abuse, Alien Invasion, Raccoon Heist, Volcano Night, Under the Sea, Sugar Rush, Fright Night, Dance Party, Storm Chasers, and Mystery Abuse, which nobody knows beforehand. 2x money and luck for 10 minutes |
| **Mega Abuse** | Seven nights of six skies, the last of them everything at once: Mega Abuse, End of the World, Space War, Biggest Party Ever, Fire and Ice, Nightmare, Mega Mystery. 3x money and 5x luck for 15 minutes, and an Epic cocoon for everybody at the end |
| **One sky** | Any of the sixteen by itself: Thunderstorm, Blizzard, Meteor Shower, Galaxy, Gold Rain, Volcano, Tornado, Black Hole, Aliens, Under the Sea, Candy Storm, Blossom Storm, Dance Party, Fright Night, Fireworks, Raccoon Raid |
| **Holidays** | Thirteen, one for each season of the calendar: New Year, Snow Day, Love Letters, Lucky Clovers, Egg Hunt, The Big Storm, Beach Day, Summer Party, Shooting Stars, Harvest Fair, Halloween, Turkey Trot, Gift Drop |

- **Wherever they are.** The island, all three arenas, the stand where people wait, and Vespera's Domain each have the
  sky, the lights to stand in and the coins, on open ground that can be got to (`src/shared/Open.luau`). In a battle it's
  kept out of the way: fewer strikes and most of them beyond the walls, giants outside, softer light and small titles, so
  cocoons and fighters are as easy to see as ever (`src/client/Controllers/ShowAway.luau`, and `Config.Shows.Away`). While
  Vespera's fighting, nothing lands on her floor but what's hers.
- **Hunts.** Raccoons with bags of money, turkeys, pumpkins, presents, love letters, clovers and painted eggs, loose
  all over: run through one and it's yours, once each. One in every hunt is golden and gives an Epic cocoon; eight in one
  show is a full basket, for the season's own cocoon (or a Rare). The server works out who has what from where they
  stand (`src/shared/Hunts.luau`, `src/server/Services/Hunting.luau`).
- **One tap.** Twenty things that go off the moment the owner presses them, whether a show's on or not, for a few
  seconds each: Launch, Boom, Quake, Bolt, Meteor, Giant, Stampede (twenty raccoons), Spotlight, Dance, Confetti,
  Fireworks, Money rain (the same $250 for everybody), Bubbles, Lights out, Freeze; and for a minute, Big heads, Moon
  jumps, Fast, Tiny and Huge. In a battle everybody sees them, but nobody's thrown, held, sped up or made another size:
  a fight stays fair. Some skies bring one of the last five along (`Config.Shows.Pokes` and `Twists`,
  `src/server/Services/Pokes.luau`, `src/client/Views/PokeView.luau`).
- **Holidays start by themselves** on the day, at twenty past every hour, on every server at once. New Year is on the
  hour, every hour, from midnight in Kiritimati to midnight behind the last of the world: a clock in the sky, the last
  twenty seconds in giant numbers, and the year in fireworks. There's a switch for all of it under Holidays
  (`src/shared/Holidays.luau`).
- **Mutations.** A storm drops lights to stand in: whoever is still in one when it's struck has one of their pets
  changed for good. It also strikes a pet in every base now and then, whoever's there. There are nine:
  Shocked (1.25x), Blooming (1.4x), Frozen (1.5x), Bubbly (1.6x), Candied (1.8x), Molten (2x), Haunted (2.25x), Alien
  (2.5x) and Cosmic (3x), each with a look of its own on whatever pet it is (`Config.Mutations`,
  `src/shared/Models/PetMutation.luau`). A better one takes the place of a worse one, never the other way round. Nothing here is sold for Robux, and none of it ever takes anything away.
- **Gold rain** drops coins to run through, each worth a few seconds of what that player's pets earn.
- **A giant comes with nearly every sky**, as tall as a mountain: a Storm Lion wading round the island, a Frost Dragon, a Fire
  Dragon, a Star Whale swimming overhead, a Golden Hamster whose every hop shakes the ground; and at the end of a Mega
  Abuse, four of them at once. Each comes up behind the houses and roars, and whatever lands on a light comes out of its
  mouth (`src/client/Views/TitanView.luau`).
- **Everybody lights up.** Out on the island each player has the sky's own aura while it lasts, and the owner one nearly
  twice the size (`src/client/Views/AuraView.luau`). The owner can have any of the five whenever they like, from Powers,
  and goes up in gold when they speak.
- **It throws you about.** One coming down beside you sends you up in the air; under the galaxy a jump goes three times
  as high and takes its time coming down. A show that's been announced is counted in for its last five seconds, and a big
  one ends in fireworks.
- **Orin starts every one of them**, in a scene of twelve seconds: a button marked DO NOT PRESS, a much bigger one, a
  lever, a snow globe with the island in it, a rocket, the sun's own light cord, or a golden tap. First he gathers it all
  up, with the ground coming loose round him; the sky changes as he does it; and the giant says hello. When the owner opens Vespera's gate by hand, he wakes it. Anybody can SKIP, and nobody is taken away from a
  menu, a cocoon opening, a chat, a round or their first minutes: they get the show without the scene.
- **With the calm setting** nothing shakes, nobody is thrown, the lines and the hard flash are left out, and there's far
  less of everything in the air.
- **Somebody else could do it instead of him**, the owner's own avatar say: put how they're built and moved in `STARS`
  in `src/client/Controllers/ShowScene.luau`, and their name in `Config.Shows.star`.

What happens when is worked out from one number in `src/shared/Shows.luau`, so every screen and the server agree. The
server (`src/server/Services/Shows.luau`) decides what's struck and what's caught from where people are. The skies are
`src/client/Views/ShowView.luau` and one file each in `src/client/Fx/Sky`, what falls out of it `src/client/Fx/Strikes.luau`, the stage and what's on it
`src/client/Views/StageView.luau`, and the titles `src/client/UI/Billing.luau`. Tested by `tests/shows.luau`,
`tests/showsaway.luau`, `tests/holidays.luau` and `tests/pokes.luau`.

## Orin

Vespera's cousin, who took the other side: a moth who looks after new players. He's drawn on each
player's own screen only, so everyone has him to themselves and nobody waits for a turn.

- **The first seconds.** The doors open on a short film, not quite three seconds: the lights drop, a raccoon
  crashes in through the skylight, his name comes up (BANDIT RACCOON, COCOON THIEF), and he comes straight at
  the camera with the new player's cocoon and skids to a stop in front of them, caught. One press steals it
  back: over their head it goes, out by the skylight he flies, and the cocoon opens right there in their hands.
  That's what the game's called and what it's for, done about ten seconds after joining. The film is all on
  their own screen (`src/client/Controllers/Bandit.luau`): the cocoon was never really gone, so there's nothing
  to win or lose by it, and if they leave him to it he drops it.
- **The first battle.** Straight after that he says "That GIANT fights for YOU! Press PLAY!", and bright arrows go all the way to the elevator.
  (Should the raccoon get stuck, the battles open by themselves after 40 seconds.) Up there Orin's quiet, and there
  are no arrows anywhere. One line at the top says what might help just then ("Grab a cocoon, any cocoon, and hold on
  to it."), with a ring round the button for it, and it's gone again in six seconds (`src/shared/Coach.luau`,
  `src/client/Controllers/Coach.luau`). It's hard to miss: dark letters on solid yellow, in a glowing box that comes
  and goes (`src/client/UI/Glow.luau`) and jumps when it says something new. After five battles it's light on dark,
  and glows only for what won't wait. The line at the top at home has the same box, and a GO that beats if there's
  somewhere to go. With the calm setting they're a steady light. Each thing's said the first time it comes up in the
  first battle, only when somebody's stuck in the second, never to somebody who has done it already, and never more
  than twice. After five battles the screen stops saying how to play at all.
- **Being robbed, and getting it back.** The first battle has a small story of its own (`src/server/Rival.luau`,
  `Config.First.rival`). Hold a cocoon for four seconds and a rival is sent for it: "Bot Oz wants your cocoon!
  RUN!". A bit later another comes, and keeps coming till they have it. Then they stop and gloat for a moment, and
  use nothing clever to get away: "Get it back from Bot Oz!". It takes two or three hits,
  and whoever was robbed is in revenge mode, faster for a few seconds. Nobody's sent in the last 26 seconds.
  There's always a Legendary or better to win in that first battle, and it says so.
- **Ganging up.** In battles two to five, once in each, two or three rivals go for a new player's cocoon at the
  same moment ("3 ON 1!"), with Boost made ready for them. Still holding it seven seconds later is $20 extra
  (`Config.First.gang`). The second battle also has the golden moth in it, for whoever has empty hands.
- **No standing about.** Five seconds without moving or swinging, in any round, and the two nearest rivals come
  over (seven in the first battle, nine with a cocoon in hand; past the first five battles holders are after
  each other anyway). It says so twice in a round, and after that they just come (`Config.Bots.idle`).
- **For whoever doesn't do as they're told.** Not everybody reads, follows an arrow or likes being taught, so
  nothing in the first few minutes hangs on one press of one button (`Config.First`):
  - Leave the raccoon to it and he drops the cocoon, and it opens just the same.
  - The first cocoon they win opens by itself if they never go and open it: twelve seconds after they're home from
    their first battle, or straight away after the second.
  - PLAY's been there 45 seconds and they won't: the line at the top moves on to the pad and the training instead. Orin says something about battles twice, and then leaves it. PLAY never goes away. Whoever
    gets on without battling has the phone and its games from the start.
  - The raccoon's second visit is over within about 40 seconds whatever they do, and what he came for is theirs:
    after 20 he drops it, and standing by it for two seconds is picking it up.
  - In the first five battles, twelve seconds in, standing by a free cocoon (or running past it) picks it up. And
    whoever hasn't had one in their hands at all after 26 seconds sees a rival with one come running past, trip over
    his own feet and drop it ("Bot Oz dropped one! Go and get it!"), twice in a battle at most (`src/server/Rival.luau`).
  - News that's been cut off by a menu twice isn't shown a third time.
- **What the rivals say.** A few words in a bubble over their heads when they come for you, rob you, get robbed or
  get knocked out, each in a voice of its own (`src/client/Views/Banter.luau`); two at a time at most.
- **Five stars.** Steal the cocoon back, open it, pick the money up, use a machine, and beat the raccoon
  again. Each is made a fuss of (`src/client/Controllers/Cheer.luau`): a burst where they stand, and a star that
  flies into a row of five over the goal line, each a note higher than the last. At the end of the row sits what
  it's for: a Rare cocoon (`Config.Economy.firstPrize`; once). Orin is just saying it's theirs when the raccoon runs
  off with it: three hits, grab it, hold on five seconds, and it's won (`src/client/Controllers/Practice.luau`).
- **Round the buttons.** "Show me the buttons" in his talk menu: he flies onto the screen itself and shows them the
  buttons down the left, one at a time, and in each menu the one thing that matters. Somebody new gets a quick one
  without asking: about two and a half seconds a button, by itself, once the five stars are done (Pets, Goals,
  Weapons, Abilities) and again home from the second battle (Style, Shop, Codes, Phone; he leaves Codes till then,
  though it was always there). Skip ends it, and so does pressing any button; PLAY works all the way through.
- **When somebody's bored.** At home, standing about or just done with something, he has one short idea, with a
  button that takes them there (`src/client/Controllers/Sense.luau`): the phone, a goal nearly done, something new
  to try. Only things that are true and that they can do right now (`src/shared/Ideas.luau`), a few in a visit,
  never while they're busy, never the Robux shop. About the other shops he only ever says that they're worth a look, never
  what to get there; the line at the top of the screen does the same for a few seconds, every few battles. Three
  sent off, or Tips turned off in Settings, and he stops.
- **How they're getting on** (`src/client/Controllers/Body.luau`). Their own screen watches how they move, where they
  look and what they press, and keeps a few numbers from 0 to 1. Hopping on the spot, running in circles or flicking
  through menus is **bored**: he speaks up in ten or fifteen seconds, not thirty, with something they haven't seen. Up and down,
  stopping to look about, pressing things that do nothing or swinging at nobody is **lost**: he says the one plain next
  thing, and in a battle the steps come back for as long as it lasts, even after the first two. One battle straight after
  another is **keen**: a harder one. Robbed or knocked out at the end, or losing twice running, and showing it, is **cross**: a kind
  word and something nice to do (cuddle a pet, the phone, a walk), and nothing about shops or battles till they're over it.
  Nobody at the keyboard: nothing at all. Somebody who's doing it all before they're told isn't told. None of it's saved or sent
  anywhere, and the money, the odds and the bots never hear of it. `lune run tests/body.luau` prints what ten kinds of
  player are taken for.
- **There's an island out there.** Somebody hanging about their base doing nothing hears of one thing on the island they haven't
  been to this visit (`Plot.Sights`: the stands, the board, the gate, the pond, the summerhouse), and **Show me** lights the
  way, round the buildings. First of all for whoever has never left home, and
  even before the five stars are done, if they haven't done what the line at the top says in three quarters of a minute; not
  for people who go exploring anyway.
- **Vespera, if they like.** After a few battles, when her gate's open and they can pay for it, he tells them who
  she is and asks whether they'd like to fight her: **Yes** or **No**. Yes, and the lights on the ground lead to her
  gate. No: "Alright. Perhaps another time.", and that's all that happens. He may ask again a good many battles later, in
  other words, three times at the very most, and never in the middle of a losing run (`Config.Mind.her`).
- **People who know each other's worth.** With somebody new and somebody who's won forty cocoons on the same server, he
  may suggest to either of them that they go up together.
- **Getting to know somebody** (`src/shared/Mind.luau`, `Config.Mind`). The game notes a few things about how
  somebody plays: whether they go straight back up or look round first, take up his ideas or wave them away, win or lose,
  like a dare, go after other people's cocoons or hold on to their own, what they spend their time on, and which sort of pet
  they pick to walk with, train and cuddle. Each is one number that moves a little at a time, counts for nothing
  until there's enough to go by, and fades with the days, so nobody's ever put in a box. It decides how often he speaks
  (from a bit more than usual to four times less), which ideas come first, which he drops, some of what he says when they win, which missing pet he mentions, and a small push up
  or down for the bots. It's all from inside the game, it's kept in their save with everything else and goes
  nowhere else, it's never mentioned to them, and nothing about Robux is in it. What's in a cocoon is the same throw of the
  same dice for everybody. What the bots go by is only what the server saw
  itself.
- **Talking to him.** Walk up and press the button: how to play (six short topics), a tip that suits
  what you have, and Vespera. Keyboard, mouse, touch and gamepad all work.
- **His story** comes a part at a time: ask who she is, win 3 cocoons, open 10, beat her once, beat her
  3 times.
- **What he notices:** her gate closed, five minutes off, and open (from the server's own clock), a win
  or a loss against her, a rare pet, cocoons won, milestones. A tip every few minutes at most; Settings
  turns those off.

What he's already said is saved (`orin` in the save; the server keeps only names it knows, and none of
them give anything). Every word is in `src/shared/OrinBook.luau`, when he says it in
`src/client/Controllers/Orin.luau`, the two boxes in `src/client/UI/Talk.luau`, and how he looks and
moves in `src/shared/Models/Orin.luau` and `src/client/Views/OrinView.luau`. Showing people round the
screen is `src/client/Controllers/Tour.luau`, drawn by `src/client/UI/Pointer.luau`.

## The pictures in the menus

Every icon, weapon, cocoon, pet and style has a drawn picture, made from the game's own models
(`tools/art/scenes/sheets.py`, `tools/art/putsheets.py`; no AI pictures) and packed into seven sheets in
`tools/art/publish`. All seven are uploaded, and their numbers are at the top of `src/shared/Art.luau`. To put
one up again after drawing it afresh:

1. In Studio: **View** → **Asset Manager** → **Import**, and pick the sheet (as an image, not a decal),
   with the same owner as the game, or the game can't show it.
2. Right-click it there → **Copy Asset ID**, and put it as that sheet's `id` in `src/shared/Art.luau`.

If Roblox won't hand one over, Studio's Output says which, and small live 3D models are shown in its
place, so nothing is ever missing.

While Roblox's own menu is open (which is how anybody leaves), "YOU EARN MONEY FROM PETS OFFLINE!!!" drops into
the empty strip along the top, with their best pet, coins coming down round it, and what there'll be to come back
to: "+$223K waiting for you by tomorrow! And 2 cocoons ready to open!" (`src/client/UI/Goodbye.luau`). It's a promise,
so it's worked out by the same sum the server pays it by (`Economy.asleep`: a tenth of what they earn, for eight
hours at most); `tests/goodbye.luau` holds the two together.

What Orin says is in a bubble of his own colour, with the words worth catching in yellow: anything he shouts, how
much or how many, what kind of cocoon (`Talk.mark` picks them out; three at most).

Nobody in the game talks out loud: what Orin and the battle have to say is written, with sounds to go with it (`tests/music.luau` sees to it that it stays that way).

## The owner's panel

Tyler (UserId 11988396018, in `Config.Owner`), and whoever owns the experience, see a crown at the top
right. It opens:

- **Shows:** every Admin Abuse, Mega Abuse, sky and holiday (see The owner's shows): pick one, see what's in it, START.
  And a way to stop what's on. For every server at once it asks twice.
- **Effects:** the twenty one-tap ones, on this server or all of them.
- **Boosts:** 2x or 3x money, 2x or 5x luck for up to an hour, a cocoon of any kind in the next round, or
  one for everybody. On this server or on all of them.
- **Vespera:** open her gate now or close it, make the next battle gentler, harder or worth twice as
  much, tell everyone about it, or stop a battle and send everyone home with their entry back. The daily
  times carry on by themselves afterwards.
- **People:** go to them, bring them, freeze them, give them something, kick, ban (Roblox's own ban, with
  an undo for bans made on this server). A name goes orange when the server has seen moves that can't be
  done by playing, or a country that keeps changing.
- **Powers:** fly, speed, jump, size, invisible. On the island only: rounds stay fair.
- **New player test** (under Powers): turn it on, then stop and press Play again (or rejoin), and the game starts
  as it does for somebody brand new, raccoon and all. It's a pretend save that's never written down; your own is
  kept as it was, and it's back the time after. On the pretend one nothing can be bought for Robux, and nothing
  goes on the TOP PLAYERS board or the Analytics pages. Tested by `tests/again.luau`.
- **Speak:** a message on a card of your own, with your face and a crown, after Roblox's text filter. You see it as
  they will while you type, and there are a few lines ready to press.
- **Codes** and **Seasons:** make or end a code; try any season on this server.

Which copy of the game it is stands at the top of the panel, and along the bottom of the doors as the game loads, for
the owner only (`Config.Update`: change it with every push). If a phone shows an older one, the newest hasn't been
published yet, or that server started before it was: **File → Publish to Roblox**, then restart the old servers
from the game's page on create.roblox.com.

The server checks who's asking every time. In Studio, whoever presses Play sees the panel, to test it.

## Selling things for Robux

Everything below is on sale once its line has its number. To put another on sale:

1. On create.roblox.com: your experience → **Monetization** → **Developer Products** → make one, with a
   name, a picture and the price you want. (There's a picture for each in `tools/art/products`, 512 x 512,
   drawn from the game's own models by `tools/art/products.py`.)
2. Put its number in **`src/shared/Products.luau`**, as `product` on that line, and publish again.

| Line | What it is | Price to start from |
| --- | --- | --- |
| `Moon` | **Moonblade**: fast, long, hits two at once | 599 |
| `Storm` | **Storm Hammer**: slow, huge, hits four at once | 799 |
| `Guard` | **Bodyguard**: a knight that fights beside you for 30 seconds | 699 |
| `Glitch` | **Glitch**: rivals near you slow down, and lose their shields, boost and abilities | 999 |
| `Freeze` | **Freeze**: rivals near you turn to ice | 1,499 |
| `Time1`, `Time5` | **Extra Time**: 30 more seconds for the whole round (one, or five) | 49, 199 |
| `Hatch` | **Hatch Now**: every cocoon waiting in your nests is ready to open at once | 59 |
| `Auto` | **Auto Collect**: the money your pets make comes to you by itself, with no walk to the pad. Kept for good. | 249 |
| `Call` | **Cocoon Storm**: ten minutes of it for the whole server, and everybody's told who started it. The same storm as the one every hour: two great cocoons a round, and one more in all, for whoever wins them | 149 |
| `Luck1`, `Luck2`, `Luck3` | **Luck Boosters**: one cocoon opened with x1,000, x100,000 or x10,000,000 luck on top of its gates. It makes the *size* so many times as likely, not which pet it is. Each has to be made on Roblox first, with the name on its line | 99, 349, 999 |
| `Pack` | **Pioneer Pet Pack** (the starter pack): three things to be had no other way. **Bandit**, the raccoon who robs every new player, on their side now: he runs along beside them everywhere, for all to see. His **Loot Bag**, a weapon that bonks two at once in a shower of gold bits (a little better than the Slugger). And his **scarf**, which flies out behind them. Once each, kept for good | 199 |
| `Season` | The season's own trail or aura, sold only while that season is on. One product does all 13 | 249 |
| `Velvet`, `Emerald` | A trail and an aura, always on sale | 99, 149 |

**One round to try.** Anybody who's played three rounds can take one of the five things that are sold for
fighting with (Storm Hammer, Bodyguard, Moonblade, Glitch, Freeze) for one round, free, and another every five
rounds. **One round each, once each, ever**: it's written in their save, so leaving, coming back, playing for
months or earning stars never brings one back (`src/shared/Try.luau`, `tests/trying.luau`). A power goes on a
free button, or the last one. It goes back when the round ends, and the screen says so from the start. Somebody
who hops into a round that's half over keeps theirs for a whole one. Everything else that's sold can't be tried
at all. To switch it off, set `Config.Try.on` to `false`; to take one away, take its name out of
`Config.Try.things`. The Pioneer Pet Pack isn't shown to anybody before they've played their first round.

From the moment "Try free" is pressed the button says **In Next Round**, green and ticked, in every menu it's in and
however often that's opened, until the round it's for. If the server says no, it goes back to what it was.

**What it looks like.** Everything that costs Robux has the same deep gold button, with a light that passes over it now
and then (`src/client/UI/Buy.luau`); green is for money from the game, and for what's theirs already. One thing on a page,
never more, has an edge that breathes: Hatch Now when there are cocoons to wait
for, or else the first they haven't got. By a cocoon with a wait left, Hatch Now is there with what it does and what it
costs. "Calm effects" keeps all of it still. The price is always on the button. There are no clocks, no "was" prices, no
"only today" that isn't so, and nothing opens by itself: please keep it that way, children play this.

Until a line has its number, nobody sees it and nobody can have it. Apart from those single rounds, nothing that's sold
for Robux is ever given away: the server hands it over only for a paid receipt, to the owner like anybody else. (In Studio,
Roblox's own window opens as a test and takes no Robux.)

**These make the game partly pay-to-win**: the weapons and powers really are better. What keeps rounds
playable for everyone else: the powers take up one of the same four buttons as any ability; ice breaks after two
hits; a shield stops a Freeze; nobody can be caught twice running (8 seconds) or while they're still
learning; the best weapon still needs two seconds of hits to loosen a grip; Extra Time works once a round,
never in the last 12 seconds, and for everybody. The numbers are in `Config.Weapons`, `Config.Abilities`
and `Config.Extra`. Money and cocoons are never sold. Auto Collect only saves the walk: it's the same money
the pad would have given. Hatch Now only ends the
wait for cocoons a player already has, and never changes what comes out. Because that is a matter of luck,
it stays hidden (and so does the Cocoon Storm) wherever Roblox says paid random items aren't allowed (its PolicyService), and it's offered
only when the longest wait is a minute or more. (`Config.Rush`) The gold bits from the Loot Bag are only
to look at: there's no money in them.

**Luck Boosters are paid random items** in Roblox's rules. So the chance of every size with that booster is on the screen, as a
percentage, before it's bought and again before it's used, worked out by the same lines the server rolls with; and where
Roblox says they aren't allowed they can't be seen, bought or used. One that's been paid for is kept until it's used, and it's
used up only if the cocoon really opens. Keep all of that as it is.

- **Prices.** Roblox sets what each player pays by where they are (Regional pricing, switched on for each
  product), shows anyone on a VPN the full price, and the game shows whatever Roblox says.
- **A second look.** On joining, the server notes the country Roblox gives for each player. Three different
  ones in a day pauses new purchases on that account for a day; two within two hours, or twelve purchases in ten
  minutes, only show in the owner's panel. Only the last few countries are kept, and never sent to
  any screen. The numbers are in `Config.Risk`.
- **Receipts.** A purchase counts only when Roblox's receipt says so, is handed over once however often the
  receipt comes, and always arrives, paused or not.
- **Any time.** Whatever's on sale can be bought whenever it's of use, tutorial or not. If it can't be just then, the
  screen says why (it's theirs already, nothing's waiting to hatch). A window that's closed or doesn't open costs nothing and can be opened
  again at once. On the owner's "new player" test save, what's bought costs real Robux like anywhere, and goes into the real
  save as well.

## Playing

**Next:** playing it with real people, and changing what they trip over.

| | Computer | Phone or tablet | Gamepad |
| --- | --- | --- | --- |
| Grab a cocoon | E | Grab | X |
| Swing (empty hands), shove (holding) | Click or F | The weapon button | R2 |
| Boost | Q | Boost | L2 |
| Unleash your pet (the meter's full) | R | The button with your pet on it | D-pad up |
| Abilities | 1 to 4 | The purple buttons | L1, R1, Y and B |
| Put it down (the button turns orange while you hold one) | Hold E | Hold the Drop button | Hold X |
| At home: open, train, use, talk | E | Tap the button that appears | X |
| Orin's answers | Click, or 1 to 6 | Tap | D-pad, then X; B goes back |
| Close a menu | E, Backspace or the red X | The red X | B |

A swing or a grab pressed a moment too early still counts, and so does walking up with Grab held down.

**If something goes wrong in Studio,** a small box at the bottom left says what, and so does the Output
window, in red or orange. (Only in Studio: players never see it.) One part going wrong doesn't stop the
rest. After each round, the Output says how it went. Every number (speeds, weapons, timers, rarities)
is in `src/shared/Config.luau`.

## When something stutters

A phone has a sixtieth of a second for each frame. Anything that takes a tenth of a second is a freeze somebody sees.

**Without a phone:** `lune run tests/smooth.luau` plays the real client through a first hour (joining, a battle, coming home,
hatching, every menu, the phone, another arena, a show) and prints the average frame of our scripts in each, the worst, and how
many things were made in one; and the same for the server's ticks. With `deep` it says what was running in the worst frames,
`deep hatching` only in that part, and `touch` does it as on a phone. It times our scripts, not Roblox's drawing or physics.

**On the phone itself** (in your own game, signed in as yourself):
- Roblox's menu → **Settings** → **Performance Stats**: memory, CPU, GPU and ping along the top as you play. A high CPU
  number is scripts or physics; a high GPU number is how much there is to draw.
- The same Settings → **MicroProfiler**, which gives an address to open on a computer on the same Wi-Fi. Each frame is a
  bar: tap a tall one. Ours are under `Game`, by name ("Home", "The abilities", "What's still being made").
- Type `/console` in the chat (F9 on a computer) for the **Developer Console**: errors, memory, and **Network** for what's sent.

**What usually turns out to be the matter:** hundreds of parts made in one frame. `src/client/Spare.luau` makes things a little in
each frame, and hands them over once they're whole; `src/shared/Models/Again.luau` copies a pet or a cocoon there's been one of already,
which is ten times as quick as making it. A new model that's big should go through both.

## Connecting to Studio

Use a new, empty Baseplate place, not the old game's.

1. Open the project folder (the one with `rojo.exe` and `src`), click the address bar, type
   `powershell`, press **Enter**.
2. Paste this and press **Enter**:
   ```powershell
   irm https://raw.githubusercontent.com/aarokemrajsponax-cpu/robloxexperience1/claude/nice-brown-a88p9r/play.ps1 | iex
   ```
3. In Studio: the **Rojo** button → **Connect** → **Accept**, then **Play**. (Red marks in Rojo's list of
   changes after an update? Disconnect, and connect again.)

Leave that window open. Every change pushed to the branch reaches Studio within seconds.

Two settings in Studio's **Game Settings** (publish the place first):
- **Places** → Max Players: **8** (there are eight bases; a ninth player is asked to join another server).
- **Security** → **Enable Studio Access to API Services**, if you want saves and the leaderboard to
  work while testing in Studio. Without it the game runs, but forgets everything when you stop.
  (Codes with a limit, the owner's own codes and messages to every server need it too.)

To test with more people on one computer: **Test** tab → **Clients and Servers** → 2 players → **Start**.

## Badges

Eleven, each a gold medal with its picture in `tools/art/publish` (512 x 512, drawn from the game's own models
like the icon):

| Name | Picture | Given for | Its number |
| --- | --- | --- | --- |
| Welcome! | `badge-welcome.png` | joining | 1181911275972989 |
| First Pet | `badge-first-pet.png` | the first pet out of a cocoon | 1123467532666642 |
| First Rumble | `badge-first-battle.png` | the first ride up to a round | 925704233398013 |
| Vespera Who? | `badge-vespera.png` | beating Vespera | 3168383747057682 |
| At the Buzzer | `badge-buzzer.png` | taking a cocoon in the last three seconds | 1940411845469475 |
| All That Glitters | `badge-shiny.png` | a Golden or Starlit pet | 663091774614732 |
| Pet Person | `badge-pets.png` | fifteen different pets | 597264415483710 |
| Rising Star | `badge-star.png` | evolving once | 1126935072840059 |
| What Is THAT? | `badge-secret.png` | a pet from a Secret, Ethereal or Blessed cocoon | 2419735516228269 |
| Raccoon Justice | `badge-justice.png` | stealing the first cocoon back off the raccoon | 2964801750163800 |
| Too Hot to Handle | `badge-fire.png` | three knock-outs in a round without going down | 1987571696067359 |

What the last seven say on Roblox:

- **At the Buzzer**: 3 seconds left. Their cocoon. Your cocoon now. Steal one right at the end and win it!
- **All That Glitters**: Ooooh, shiny! Get a Golden or Starlit pet and make everybody jealous.
- **Pet Person**: "I can stop whenever I want." Collect 15 different pets.
- **Rising Star**: All that training paid off! Evolve for the first time and wear your star.
- **What Is THAT?**: Nobody in the server has ever seen one of those. Hatch a Secret, Ethereal or Blessed pet.
- **Raccoon Justice**: He had ONE job: steal your cocoon. He failed. Steal it back off the Bandit Raccoon!
- **Too Hot to Handle**: Somebody call the fire department! Knock out 3 fighters in one round without going down.

"Vespera Who?": *You took down Vespera, the Hollow Monarch. She did NOT see that coming!*

Make one in the Creator Dashboard (the game → **Engagement** → **Badges**; five a day are free), then put its
number in `src/server/BadgeList.luau` and publish. At 0 a badge isn't given. Whoever has already done it
gets it next time they join. `Services/Badges` gives them out. They only work in the published game.

## A message that brings players back

While they're here, a small notice says now and then what will be waiting for them if they come back: what their pets
will really have made by tomorrow, tomorrow's present, or the cocoon that hatches in the meantime. The first is three
minutes in, then one every eight, and only in a quiet moment: on the island with nothing else going on, or between
battles; never in one (`Config.SeeYou`, `src/client/Controllers/SeeYou.luau`). And once they've gone:

Eight hours after they've gone (all the time pets earn for while their owner's away), Roblox can tell a
player *Your Masked Raven has been earning money while you were away. Come and get it!* Only players who press
**Remind me to collect** (Goals → Presents) and then say yes in Roblox's own window get one, and Roblox only
asks people of 13 and over. It's off, with no button, until you've done this once:

1. create.roblox.com → the game → **Engagement** → **Notifications** → **Create a Notification String**:
   `Your {pet} has been earning money while you were away. Come and get it!` Then **⋯** → **Copy Asset ID**,
   and put it in `Config.Remind.message`. (Roblox wants 100 visits first.)
2. In Studio: **Toolbox** → Creator Store → Packages → **Open Cloud** (made by Roblox). Drag it into
   `ServerScriptService`, and publish.

## Putting it out as a new game

The whole game is built from this code, so any empty Baseplate becomes it once connected. Players don't
need Rojo: publishing saves the code into the place. Publish again after an update you want them to have.

1. Connect as above, press **Play** once to see it working, then stop.
2. **File** → **Publish**: name and description. Only you can play it so far. Then its pictures, from
   `tools/art/publish`, in the [Creator Dashboard](https://create.roblox.com/dashboard/creations) → the
   game → **Configurations** → **Places** → the start place (the one with a star):
   - **Icon**: `icon.png` → **Image** → **Change** → **Save Changes**.
   - **Thumbnails**: in **Home Page**, **Edit active thumbnails** → upload `thumbnail1` to `thumbnail5`,
     all **Active** (five is the most there can be) → **Save changes** → **Start**. Roblox then shows each
     person the one they're likeliest to play from, and after a few hours a table there says how each is
     doing: swap out whichever does worst. Then in **Experience Detail Page** put them in the order you like.
3. Set the two **Game Settings** above, and play that copy on a computer and on a phone.
4. Make the developer products in *this* experience and put their numbers in `src/shared/Products.luau`.
5. Release it (**File** → **Publish** again). Roblox's rules at the end of 2026: the owner's account has
   passed an age check; without the full Content Ratings Questionnaire it's for ages 16 and over only. For
   everybody it also takes a verified account, 2-Step Verification, the questionnaire (as it is: people
   hit each other with cartoon weapons, often, and nobody bleeds; cocoons are random, never sold, and the
   paid Hatch Now only shortens their wait), Plus or Premium for two months or a refundable fee, and 100
   plays by engaged players over 16. The current rules:
   https://create.roblox.com/docs/production/publishing/kids-and-select
6. After a few days look at the game's **Analytics** in the Creator Hub. `Services/Track` sends it how far
   new players get (the onboarding funnel: stole it back, opened it, picked up their money, first round,
   first win...), what comes of a look in each shop (funnels: looked in, pressed a price, bought it), how many rounds are
   won against each sort of rival (`RoundWon`), how many go home having beaten Vespera and which phase they
   got to (`VesperaBeaten`), and what players spend their money on (Economy). The step of the funnel where
   most people stop is the next thing to fix. It only counts in the published game, never in Studio.

The icon and thumbnails are 3D renders of the game's own cocoons and arenas, with people built and posed for
them (no AI pictures). `bash tools/art/scenes/render.sh getaway` (or `bonk`, `split`, `boss`, `stampede`)
draws one again; change a scene to make a new one for an update or a season. They're five different ideas,
colours and casts on purpose: a new one shouldn't look like any that's already up.

These belong to an experience, not to the code, so they're new each time: saves, visits, badges, and
products. Everything sold for Robux stays hidden until its line in `src/shared/Products.luau` has a
developer product's number from the *new* experience. Publish from the owner's own account or group:
that's how the game knows whose owner panel to open.

## How it's put together

| Where | What |
| --- | --- |
| `src/shared` | Rules and numbers: `Contest` (who holds what, who's hurt, who wins), `Config`, `Room` (the arena as numbers), `Nav` and `BotBrain` (computer players), `Plot` (the island and bases as numbers), `Economy` (prices and income), `Steady` (one part going wrong doesn't stop the rest), `Swing` (who a swing meets, asked by both sides), `Mind` (how somebody likes to play), `Trouble` (the box in Studio) |
| `src/shared/Models` | Cocoons, weapons, pets and icons, all built from code |
| `src/server` | `Match` (one round), `Motion` (catches impossible movement), `World` (builds the arena, the island, the bases and the sky), `Services`: `RoundService` (rounds), `Bases` (everything at home), `Lift`, `Data` (saving), `Leaders`, `Daily` (goals), `Awards`, `Season`, `Friends`, `Codes`, `Party` (the owner's events), `Owner`, `Shop` and `Risk` (Robux), `Track` (Analytics), `Badges`. `Guard` turns away floods and nonsense |
| `src/client` | `Main` (buttons and frames), `UI` (the screen), `Views` (what's drawn in the world), `Fx` (sounds, effects, music) |
| `tests` | Whole rounds played offline, every trick a cheater's device could try (`attack.luau`), the real client run against the real server from first join on (`client.luau`) and through a whole battle with Vespera (`gate.luau`), a slow start, with the island still on its way (`late.luau`), every frame of a first hour timed (`smooth.luau`), a new player's first minutes with Orin (`guide.luau`), and somebody's who does nothing he says (`freely.luau`), his tour of the buttons on six sizes of screen (`tour.luau`), the rivals ganging up and waking up whoever stands about (`gang.luau`), what the game makes of ten made-up people by the way they move, and what it does about each (`body.luau`; `mind.luau` and `sense.luau` for what it remembers and what Orin says), when every sound, picture and word comes in their first half hour (`flow.luau`; add `print` to read it), how a fight feels in the hands on a poor connection (`feel.luau`), pets let out as giants and the ring that closes (`unleash.luau`), how alive a battle is (`pulse.luau`, which only prints), eight people playing at random (`soak.luau`), `chaos.luau` (bots that do any old thing at any moment: press whatever's on the screen, reset, leave, turn the screen round, open a menu in a film or a film in a menu, on a connection that's late, and after every step it still has to be a game that works; `lune run tests/chaos.luau [how many] [first seed] [minutes each]`, or `one <seed> [minutes] log` to play one of them again just as it was), `hatch.luau` (every pet coming out of its cocoon), `music.luau` (the songs, and the drop landing on STEAL), `money.luau`, a model of how money grows, `fair.luau` and `crowd.luau` (people of every sort against computer players as good as they are), `week.luau` (eight robots, each with their own habits and moods, playing for a week, alone or together: `lune run tests/week.luau [seed] [how many] [days] [which one alone]`; it prints what they did, bought, liked and hated, but it's no forecast of how many real people come back), `unruly.luau` (twelve kinds of people who are hard to please: never read, wander off, press everything, stand about, refuse, quit; `lune run tests/unruly.luau <who> [minutes] [seed] [touch] [log]` prints how each got on), and two that print who wins: `tune.luau` (levels, weapons and powers against each other) and `first.luau` (somebody playing for the first time). `TOOLS=<folder> bash tools/check.sh` runs everything |

The server decides everything. In a round a client only ever sends "grab", "action", "boost",
"unleash", "ability1", "ability2" or "drop" (waiting for one, "start"); at home, the name of what it wants
("open", "train", "ride"...), and the server checks the distance, the price and the time.

**Not ours:** the stud picture is "Studs" from the Creator Store (asset 6927295847, set in
`src/shared/Kit.luau`, swap in your own upload there). Sounds (`src/shared/SoundBook.luau`) and music
(`src/client/Fx/Music.luau`) are licensed recordings on Roblox. The music is three pieces, all APM's: Classic
Easter at home, Classic Chase in the arena, and Gregorio Allegri's Miserere mei, Deus for Vespera (three
recordings, louder with each of her phases). The sounds are all from Pro Sound Effects, APM and Roblox,
and none of them is a voice saying something. The fight's song is started so that the moment it all comes in lands on STEAL.
A song that won't load is passed over; to change one, change its id (and its `volume` and `drop`).

Saving uses [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) by loleris, under the Apache
2.0 licence (`licenses/ProfileStore-LICENSE.txt`).

## The previous game

The Maison, through Build 150, is in this branch's history at commit `8723603`.
