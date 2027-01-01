--!strict
-- Every number the game runs on, in one place. Change them here; no logic lives in this file.
-- Studs, seconds and studs a second throughout.

export type Ability = {
	order: number,
	name: string,
	line: string,
	icon: string,
	price: number,
	cooldown: number,
	time: number?,
	reach: number?,
	carry: number?,
	push: number?,
	damage: number?,
	grip: number?,
	health: number?,
	share: number?,
	every: number?,
	hits: number?,
	run: number?,
	rest: number?, -- whoever it has just been used on is safe from it for this long after
	blow: number?, -- what it does to Vespera and her moths instead
	cone: number?, -- it needs a rival in front: how squarely (1 is dead ahead)
	stick: number?, -- how long a trap holds whoever steps in it
	wait: number?, -- seconds before it lands...
	wide: number?, -- ...on everyone within this
	premium: boolean?, -- sold for Robux (Shared/Products), never for money
}

-- `run`, `grip` and `wait` are times the usual; `rolls` how many times each cocoon is rolled (the best
-- is kept); `extra` more cocoons; `at` when a late one comes (seconds left) and `least` its order.
export type Twist = {
	order: number,
	chance: number,
	name: string,
	line: string,
	icon: string,
	run: number?,
	grip: number?,
	wait: number?,
	rolls: number?,
	extra: number?,
	at: number?,
	least: number?,
}

-- A computer player, and how it plays (Config.Bots.cast).
export type Character = {
	name: string,
	look: string, -- what it wears on its head (Services/Bodies)
	colour: string, -- of Palette
	habit: "collector" | "chaser" | "patient",
	way: string,
	quick: number,
	nerve: number,
	slip: number,
	cross: number,
	use: number,
	weapon: string?, -- always this one
	small: number?, -- times the usual size, to look at
	pet: string, -- the one it unleashes
}

-- What happens in the middle of some rounds.
export type Surprise = {
	order: number,
	map: string?, -- only in this arena
	name: string, -- beside the clock while it's on
	title: string, -- the notice before it begins
	line: string,
	icon: string,
	time: number?, -- seconds (nil: till the end of the round)
	run: number?, -- how fast it goes, in studs a second
	reach: number?, -- how near is near enough
	coin: number?, -- money for each hit on the moth, or each new thief of the crown
	most: number?, -- hits that pay
	best: number?, -- money for hitting it most, or for winning the crown
	throw: number?, -- how far it sends somebody
	every: number?, -- seconds before it can throw the same one again, or between one star and the next
	wait: number?, -- seconds a star's mark is there before the star
}

local SeasonList = require(script.Parent.SeasonList)

-- A giant's own attack (Config.Unleash.signs; what the numbers at the end of each one mean is in Shared/Signature).
export type Sign = {
	name: string, says: string, does: string, damage: number, grip: number, throw: number, warn: number, times: number,
	reach: number?, eye: number?, rings: number?, every: number?, wide: number?, lanes: number?, apart: number?, march: number?,
	volleys: number?, most: number?, over: number?, sweep: number?, near: number?, stars: number?, around: number?, lasts: number?,
	last: number?, pulls: number?, from: number?, tug: number?, speed: number?, gap: number?, hitsAll: boolean?, rays: number?,
	long: number?, late: number?,
}

local Config = {
	-- The round -----------------------------------------------------------------------------
	Round = {
		-- The wait before a round goes by how much of the server has ridden up for it: { share of the
		-- players, seconds }, and evenly between one line and the next. All of them: off it goes.
		wait = { { 0.125, 90 }, { 0.5, 45 }, { 0.6, 45 }, { 1, 3 } },
		lookTime = 3.6, -- three, two, one: everyone can move and see the cocoons, nobody can grab
		fightTime = 90,
		finalTime = 10, -- the countdown, with every holder marked
		rushTime = 25, -- with this much left the ring starts to close (Closing.from), and everyone's Boost is ready to get in with
		resultsTime = 8,
		skip = 0.7, -- ...or only this much longer, once everybody who was in it wants another
		straight = 1, -- and then it's this long to the next, whoever else there is on the server
		most = 8, -- fighters in a round
		-- There are always fewer cocoons than people after one, or half the round has nobody to fight. Seven
		-- for four is where everybody's busy and most still win (tests/fair.luau: with six for four, whoever
		-- had one was left alone for half the round).
		least = 7, -- computer players fill a round to this many...
		gentle = 6, -- ...or this many, while somebody in it is still learning...
		enough = 5, -- ...and with this many real ones there are no computer players at all
		spare = 2, -- somebody goes home half way: never fewer empty hands than this (one, if it's all real people)
		joinIn = 20, -- someone arriving with more than this left goes straight in, while there's room
		cocoonsPerFighter = 0.575, -- 5 or 6 fighters: 3 cocoons. 7: 4. 8: 5
	},

	-- Taking and keeping a cocoon --------------------------------------------------------------
	Contest = {
		grabReach = 9, -- from the fighter's middle to the cocoon
		secure = 1.5, -- after a grab, hits don't loosen your grip for this long
		lockout = 2, -- after losing a cocoon, you can't pick that one up for this long
		regenWait = 3, -- this long without being hit and grip starts to come back
		regen = 20, -- grip a second
		settleEvery = 6, -- hold on this long and your grip tightens (or it'd pay to stand about till the end)...
		settleBy = 0.25, -- ...by this share of itself, each time
		settleMost = 1.25, -- ...up to this much more
		shoveCooldown = 6,
		shoveReach = 9,
		early = 0.12, -- a swing this much too soon still counts (connections stutter)
		heldKnock = 3.5, -- studs: the most a hit moves somebody who's holding
		height = 9, -- how far above or below a hit still lands
		fire = 3, -- this many knocked out without going down, and a fighter's on fire
		snatch = 3, -- picked up this soon after it was knocked loose, it came out of somebody's hands
		last = 3, -- a steal with this little left is the biggest thing that happens in a round
	},

	-- Unleash (Shared/Contest, Shared/Signature, Server/Giants) ---------------------------------
	-- Everybody has a meter. It fills with whatever they do, and most of all with what's done to them; full, their
	-- own pet comes out as a giant. They all stomp, and bring a paw down, and every kind has one attack that's its own:
	-- the rarer the pet, the bigger all of it is. (Every list of ten here goes from Common to Blessed.)
	Unleash = {
		-- What fills it, out of 100.
		hold = 1.5, -- every second with a cocoon in your hands
		hit = 5,
		grab = 8,
		steal = 8, -- and this much more if it was somebody else's
		out = 10, -- you knocked somebody out
		robbed = 32, -- somebody made you drop yours
		downed = 28, -- you were knocked out
		most = 2, -- giants in the arena at once
		rise = 0.9, -- seconds from the press to the stomp; nothing touches you until then
		mercy = 1.3, -- hit by a giant, and no giant can hit you again for this long
		flight = 0.75, -- seconds in the air
		-- What it shakes loose comes this much of the way back to you, and for this long nobody else can pick it up.
		draws = { 0.1, 0.15, 0.2, 0.28, 0.36, 0.44, 0.52, 0.6, 0.68, 0.76 },
		first = { 0.8, 0.85, 0.9, 1, 1.05, 1.1, 1.2, 1.3, 1.4, 1.5 },
		-- While it's out: times your speed, what your hits do to somebody's grip, and what theirs do to you.
		run = { 1.2, 1.21, 1.22, 1.23, 1.24, 1.26, 1.28, 1.3, 1.32, 1.34 },
		loosens = { 1.3, 1.35, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2, 2.1 },
		tough = { 1, 0.96, 0.92, 0.87, 0.82, 0.76, 0.7, 0.64, 0.57, 0.5 },
		time = { 7, 7, 7, 7.3, 8, 8.4, 8.8, 9.2, 9.6, 10 }, -- how long the giant stays after the stomp
		-- The stomp: how far it reaches from where you're standing, how far it sends them, what it does.
		reach = { 22, 22.5, 23, 24, 25, 26, 27, 28, 29, 30 },
		throw = { 15, 15.5, 16, 17, 17.5, 18, 18.5, 19, 19.5, 20 },
		damage = { 8, 9, 10, 11, 12, 13, 14, 15, 16, 18 },
		-- Its paw: where it's coming down is marked on the floor first, and it's no bigger than you can run out of.
		swipeEvery = { 2.1, 2.05, 2, 1.9, 1.85, 1.8, 1.75, 1.7, 1.65, 1.6 },
		swipeWarn = 0.7,
		swipeReach = { 6.4, 6.6, 6.8, 7, 7.3, 7.6, 7.9, 8.2, 8.5, 8.8 },
		swipeDamage = { 12, 13, 14, 15, 16, 17, 18, 19, 20, 22 },
		swipeGrip = { 62, 66, 70, 75, 80, 86, 92, 98, 104, 110 },
		swipeThrow = 11,
		seek = 30, -- it goes for a cocoon this near its owner;
		guard = 15, -- or with one in their hands, for whoever comes this near them
		-- Its own attack: so long after the stomp, and again that long after that if it does it twice.
		signAfter = 1.3,
		signAgain = 4,
		signSeek = 44, -- it's for somebody this near its owner,
		leads = { 0, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8 }, -- and aimed where they'll be in so many seconds
		botsFrom = 20, -- seconds into a battle before a computer player does it...
		botsWait = 13, -- ...and between one of theirs and the next
		lent = "hamster", -- whoever has no pet yet is lent this one
		tall = { 13.5, 14.5, 15.5, 16.5, 17.5, 19, 20.5, 22, 23, 24 }, -- studs
		-- Each kind's own attack, and the rest of what it does is in Shared/Signature: where it lands and when.
		-- `name`: what the screen shouts. `says`: what to do about it, to whoever it's for. `does`: what it is, for
		-- whoever's pet it is. `damage`, `grip`, `throw`: what each blow of it does. `warn`: from the mark on the floor to
		-- the first of them. `times`: how often one giant does it. `hitsAll`: wherever they are, it's coming.
		signs = {
			{ name = "BELLY FLOP", says = "Get out of the circle!", does = "Flops down with a boom", damage = 18, grip = 80, throw = 12, warn = 1, times = 1, reach = 10.5 },
			{ name = "TORNADO", says = "Stand in the middle!", does = "Spins up a tornado", damage = 20, grip = 95, throw = 13, warn = 1, times = 1, reach = 16, eye = 6.5 },
			{ name = "ICE BURST", says = "Step in behind it!", does = "Ice bursts out in rings", damage = 22, grip = 110, throw = 14, warn = 1.1, times = 1, reach = 21, rings = 3, every = 0.5 },
			{ name = "CRYSTAL RUSH", says = "Step in between!", does = "Three rows of crystals", damage = 24, grip = 125, throw = 14, warn = 1, times = 1, reach = 44, wide = 6, lanes = 3, apart = 0.42, march = 0.9 },
			{ name = "FIRE PILLARS", says = "Keep moving!", does = "Fire under their feet", damage = 24, grip = 130, throw = 13, warn = 0.95, times = 1, reach = 5.4, volleys = 3, every = 0.8, most = 5 },
			{ name = "DOOM BEAM", says = "Get behind it!", does = "A beam that sweeps round", damage = 30, grip = 150, throw = 16, warn = 1.1, times = 1, reach = 36, over = 2.7, sweep = 1.1, near = 3 },
			{ name = "STARFALL", says = "Watch the floor!", does = "It rains stars", damage = 30, grip = 160, throw = 16, warn = 1, times = 1, reach = 5.6, stars = 14, around = 30, lasts = 1.9, last = 10 },
			{ name = "BLACK HOLE", says = "Run away from it!", does = "Pulls everybody in", damage = 34, grip = 190, throw = 20, warn = 2.9, times = 1, reach = 11, pulls = 36, from = 0.9, every = 0.55, tug = 2.7 },
			{ name = "TIDAL WAVE", says = "Stand in a gap!", does = "A wave over everything", damage = 36, grip = 200, throw = 18, warn = 1.3, times = 1, speed = 64, gap = 10, every = 30, hitsAll = true },
			{ name = "SUNFALL", says = "Run for it!", does = "A sun comes down", damage = 42, grip = 230, throw = 20, warn = 2.1, times = 1, reach = 21, rays = 8, wide = 5.5, long = 66, late = 0.35 },
		} :: { Sign },
	},

	-- The arena closes in (Shared/Closing) ------------------------------------------------------
	Closing = {
		from = 25, -- it starts with this many seconds left,
		by = 8, -- and it's as small as it gets with this many
		wide = 112, -- how far from the middle the wall is to begin with (the corners are 124 away)
		ring = 29, -- and at the end
		warn = 31, -- from this many left it can be seen, and where it'll stop is marked on the floor
		slip = 22, -- grip lost for every second outside it
		blow = 7, -- how far in one gust sends whoever's outside...
		every = 0.4, -- ...and how often they come
		lost = 11, -- this far outside it they're thrown in, whatever's in the way
		over = 2, -- ...and this far, if there's something they'd have to go round
		keep = 5, -- cocoons on the floor are brought this far inside it
	},

	-- Health ----------------------------------------------------------------------------------
	Health = {
		full = 100,
		regenWait = 4, -- this long without being hurt and it starts to come back
		regen = 14, -- a second
		out = 2.5, -- knocked out for this long, then back in at the edge
		bubble = 2.5, -- and safe for this long, or until you attack
	},

	-- The Boost button --------------------------------------------------------------------------
	Boost = {
		cooldown = 12,
		time = 3,
		run = 1.7, -- times your speed with empty hands
		carry = 1.38, -- and while holding: less, so a holder can still be caught
	},

	-- What each attribute is worth at level 0 and at the top level. The first levels do the most: by
	-- level 25 you're halfway there (Shared/Stats), so somebody new is never hopeless against somebody old.
	TopLevel = 100,
	Attributes = {
		speed = { run = { 16, 18 } },
		strength = { carry = { 0.72, 0.77 }, shove = { 8, 10.5 } },
		power = { hit = { 1, 1.32 } }, -- times what a weapon does
		grip = { grip = { 100, 132 }, grab = { 0.6, 0.42 } },
	},


	-- Weapons: each a different way to fight, none simply better. `grip` is what a hit takes off a
	-- holder's grip, `damage` what it takes off their health.
	Weapons = {
		Bat = {
			order = 1,
			name = "Slugger",
			line = "Quick, steady, reliable.",
			price = 0,
			damage = 11,
			grip = 20,
			cooldown = 0.7,
			lands = 0.13, -- seconds into the swing that it lands: what it does waits for that
			reach = 9,
			cone = 0.2,
			knock = 6,
			targets = 1,
		},
		Squeaker = {
			order = 2,
			name = "Squeaky Hammer",
			line = "Tiny hits, very fast.",
			price = 600,
			damage = 9,
			grip = 17,
			cooldown = 0.46,
			lands = 0.08,
			reach = 9.5,
			cone = 0.15,
			knock = 3,
			targets = 1,
		},
		Pillow = {
			order = 3,
			name = "Feather Pillow",
			line = "Fluffy. Shoves two rivals at once.",
			price = 2500,
			damage = 13,
			grip = 25,
			cooldown = 0.78,
			lands = 0.14,
			reach = 10,
			cone = -0.05,
			knock = 9,
			targets = 2,
		},
		Slap = {
			order = 4,
			name = "Mega Slap",
			line = "Slow. Sends a whole crowd flying.",
			price = 9000,
			damage = 17,
			grip = 34,
			cooldown = 1.15,
			lands = 0.18,
			reach = 10.5,
			cone = -0.15,
			knock = 15,
			targets = 3,
		},
		Trout = {
			order = 5,
			name = "Flying Trout",
			line = "A big wet slap, from a step further off.",
			price = 40000,
			damage = 13,
			grip = 26,
			cooldown = 0.77,
			lands = 0.13,
			reach = 12,
			cone = 0,
			knock = 8,
			targets = 1,
		},
		Glove = {
			order = 6,
			name = "Spring Glove",
			line = "Punches from far away.",
			price = 180000,
			damage = 17,
			grip = 34,
			cooldown = 1.2,
			lands = 0.12,
			reach = 16,
			cone = 0.6,
			knock = 9,
			targets = 1,
		},
		Lolly = {
			order = 7,
			name = "Giant Lollipop",
			line = "Sweet to look at. Not to be hit by.",
			price = 900000,
			damage = 15,
			grip = 26,
			cooldown = 0.8,
			lands = 0.15,
			reach = 11,
			cone = 0.15,
			knock = 7,
			targets = 1,
		},
		Pan = {
			order = 8,
			name = "Pancake Pan",
			line = "One huge bonk.",
			price = 4500000,
			damage = 20,
			grip = 35,
			cooldown = 1.18,
			lands = 0.2,
			reach = 11,
			cone = -0.05,
			knock = 8,
			targets = 1,
		},
		Anchor = {
			order = 9,
			name = "Ship's Anchor",
			line = "Very slow. Flattens three at a time.",
			price = 22000000,
			damage = 20,
			grip = 38,
			cooldown = 1.36,
			lands = 0.24,
			reach = 11,
			cone = -0.1,
			knock = 12,
			targets = 3,
		},
		Wand = {
			order = 10,
			name = "Star Wand",
			line = "Quick little zaps, two rivals at a time.",
			price = 110000000,
			damage = 13,
			grip = 26,
			cooldown = 0.78,
			lands = 0.11,
			reach = 13,
			cone = 0.35,
			knock = 5,
			targets = 2,
		},
		Scepter = {
			order = 11,
			name = "Royal Scepter",
			line = "Strong, wide, and very fancy.",
			price = 500000000,
			damage = 18,
			grip = 34,
			cooldown = 1.12,
			lands = 0.15,
			reach = 12,
			cone = -0.05,
			knock = 8,
			targets = 3,
		},
		-- For Robux (Shared/Products): better than the rest, if not by much. Even so, it takes
		-- two seconds of hits in a row to loosen anybody's hold.
		Moon = {
			order = 12,
			name = "Moonblade",
			line = "Fast, with a very long reach.",
			price = 0,
			premium = true,
			damage = 12,
			grip = 24,
			cooldown = 0.55,
			lands = 0.11,
			reach = 13,
			cone = 0.1,
			knock = 6,
			targets = 2,
		},
		Storm = {
			order = 13,
			name = "Storm Hammer",
			line = "Hits everyone in front of you, hard.",
			price = 0,
			premium = true,
			damage = 20,
			grip = 39,
			cooldown = 1.0,
			lands = 0.2,
			reach = 13,
			cone = 0,
			knock = 14,
			targets = 4,
		},
		-- Only in the Starter Pack: a little better than the Slugger, and well short of the two above.
		Loot = {
			order = 14,
			name = "Loot Bag",
			line = "Bonks two at once. Gold bits fly everywhere!",
			price = 0,
			premium = true,
			damage = 14,
			grip = 26,
			cooldown = 0.75,
			lands = 0.14,
			reach = 11,
			cone = 0,
			knock = 9,
			targets = 2,
		},
	} :: {
		[string]: {
			order: number,
			name: string,
			line: string,
			price: number,
			damage: number,
			grip: number,
			cooldown: number,
			lands: number,
			reach: number,
			cone: number,
			knock: number,
			targets: number,
			premium: boolean?,
		},
	},

	-- Abilities: four at a time, each on its own clock. None of them wins a round alone. `time` is how
	-- long it lasts, `icon` its picture (Shared/Models/Icon).
	Slots = 4,
	Abilities = {
		Dash = { order = 1, name = "Dash", line = "Leap forward. Shorter while you're carrying.", price = 300, cooldown = 12, reach = 20, carry = 11, icon = "Dash" },
		Repel = { order = 2, name = "Repel Burst", line = "Throws everyone near you back.", price = 1200, cooldown = 22, reach = 14, push = 15, damage = 5, grip = 22, icon = "Repel" },
		Magnet = { order = 3, name = "Cocoon Magnet", line = "Pulls a free cocoon straight to you.", price = 5000, cooldown = 20, reach = 30, icon = "Magnet" },
		Hop = { order = 4, name = "Sky Hop", line = "One huge jump, over walls and rivals.", price = 16000, cooldown = 18, reach = 34, carry = 20, icon = "Hop" },
		Wind = { order = 5, name = "Second Wind", line = "Gives back health, and some grip.", price = 50000, cooldown = 26, health = 50, share = 0.25, icon = "Heal" },
		Hook = { order = 6, name = "Grapple", line = "Yanks the rival in front of you over.", price = 150000, cooldown = 20, reach = 28, cone = 0.6, damage = 4, grip = 12, blow = 16, icon = "Hook" },
		Shield = { order = 7, name = "Bubble Shield", line = "Soaks up the next two hits.", price = 450000, cooldown = 28, time = 4, hits = 2, icon = "Shield" },
		Trap = { order = 8, name = "Honey Trap", line = "A rival who steps in it is stuck.", price = 1400000, cooldown = 24, time = 20, reach = 4.4, stick = 2, run = 0.12, blow = 10, icon = "Trap" },
		Decoy = { order = 9, name = "Decoy", line = "A copy runs on while you fade from sight.", price = 4000000, cooldown = 26, time = 3, icon = "Decoy" },
		Swap = { order = 10, name = "Switcheroo", line = "Trade places with the rival you're facing.", price = 12000000, cooldown = 24, reach = 46, cone = 0.45, icon = "Swap" },
		Grip = { order = 11, name = "Iron Grip", line = "Hits loosen your hold half as much.", price = 36000000, cooldown = 28, time = 4, share = 0.5, icon = "Grip" },
		Helper = { order = 12, name = "Helper Bot", line = "A little robot fights beside you.", price = 110000000, cooldown = 34, time = 9, reach = 26, damage = 4, grip = 9, every = 1.1, run = 21, icon = "Helper" },
		Comet = { order = 13, name = "Comet Call", line = "A comet lands on the rival you're facing.", price = 350000000, cooldown = 32, reach = 34, cone = 0.35, wait = 1.1, wide = 9, push = 12, damage = 22, grip = 42, blow = 70, icon = "Comet" },
		-- For Robux (Shared/Products). A shield stops a Freeze (a Glitch goes through it), and the bubble of
		-- somebody just back in stops both. Neither works on the same fighter again for `rest` seconds after
		-- it ends, or ever on anybody who's still learning the game. Ice breaks after `hits` hits.
		Guard = { order = 14, name = "Bodyguard", line = "A knight fights beside you for 30 seconds.", price = 0, premium = true, cooldown = 55, time = 30, reach = 24, damage = 6, grip = 9, every = 1.2, run = 21, icon = "Guard" },
		Glitch = { order = 15, name = "Glitch", line = "Slows rivals near you, stops their powers.", price = 0, premium = true, cooldown = 36, time = 5, reach = 24, run = 0.55, rest = 8, blow = 40, icon = "Glitch" },
		Freeze = { order = 16, name = "Freeze", line = "Rivals near you turn to ice. Two hits break it.", price = 0, premium = true, cooldown = 45, time = 2.5, reach = 24, hits = 2, rest = 8, blow = 50, icon = "Freeze" },
	} :: { [string]: Ability },

	-- Extra Time, for Robux (Shared/Products): once a round, for everyone in it.
	Extra = {
		seconds = 30,
		least = 12, -- not with less than this left: whoever is holding on has earned the end
		most = 99, -- of them, kept
	},

	-- Hatch Now, for Robux: every cocoon in their nests is ready at once. It isn't offered for a wait
	-- shorter than `least` seconds, and one already paid for isn't used up on less than `use`.
	Rush = { least = 60, use = 30, most = 20 },
	-- Auto Collect, for Robux: what's on the pad comes to them every so many seconds, wherever they are.
	Auto = { every = 5 },

	-- Things in the arena -----------------------------------------------------------------------
	Arena = {
		padFlight = 1, -- seconds in the air off a launch pad
		padAgain = 1.2, -- before the same fighter can use one again
		portalReach = 5,
		stationReach = 6,
		stationEvery = 25, -- a power station recharges for this long
		powers = {
			Zoom = { time = 8, run = 1.25, line = "Faster feet" },
			Mighty = { time = 8, hit = 1.5, line = "Harder hits" },
			Heal = { time = 0, line = "Full health" },
		} :: { [string]: { time: number, run: number?, hit: number?, line: string } },
	},

	-- Twists: most rounds have one, rolled by the server and shown to everyone before it starts.
	-- `chance` is out of a hundred (what's left over is a plain round), and never the same one twice
	-- running. Whoever is still learning always gets a plain round.
	Twists = {
		Quick = { order = 1, chance = 14, name = "Quick Feet", line = "Everyone runs faster", icon = "Boost", run = 1.2 },
		Slippery = { order = 2, chance = 14, name = "Butterfingers", line = "Every grip is weaker", icon = "Grab", grip = 0.65 },
		Charged = { order = 3, chance = 14, name = "Full Charge", line = "Boosts and abilities come back twice as fast", icon = "Mighty", wait = 0.5 },
		Lucky = { order = 4, chance = 10, name = "Lucky Round", line = "Each cocoon rolled twice, finer one kept", icon = "Star", rolls = 2 },
		Nestful = { order = 5, chance = 10, name = "Full Nest", line = "One more cocoon to go for", icon = "Butterfly", extra = 1 },
		Late = { order = 6, chance = 8, name = "Late Bloomer", line = "A fine cocoon appears at half time", icon = "Bloom", at = 45, least = 3 },
	} :: { [string]: Twist },

	-- The Cocoon Storm (Shared/Storm): `lasts` seconds at the start of every `every`, by the clock, the same
	-- on every server. Each round then has `prizes` good cocoons instead of one, and `extra` more in all
	-- (not on top of a Full Nest's: there have to be fewer than there are people). It's on the home
	-- screen from `soon` seconds before.
	-- (`most`: how far ahead one can be made to last by people calling more of them, Shared/Products.)
	Storm = { every = 3600, lasts = 600, most = 3000, soon = 900, prizes = 2, extra = 1, name = "Cocoon Storm", line = "Two great cocoons this round", icon = "Gift" },

	-- Surprises: in some rounds something happens around half time. The server decides, says so a few
	-- seconds before, and it's never in a new player's first rounds, never the same one twice running and
	-- never in a round that has a Late Bloomer. (What each number is: `Surprise`, above.)
	Surprise = {
		chance = 55, -- of a hundred rounds that could have one
		at = 54, -- told with this many seconds left...
		warn = 4, -- ...and it begins this long after that
	},
	Surprises = {
		Moth = { order = 1, name = "Golden Moth", title = "A golden moth!", line = "Hit it for coins. Most hits gets extra!", icon = "Coin", time = 16, run = 12, reach = 2.5, coin = 2, most = 10, best = 10 },
		Crown = { order = 2, name = "The Crown", title = "The crown is here!", line = "It's on the best cocoon. Steal it for coins!", icon = "Crown", coin = 8, best = 15 },
		Petals = { order = 3, map = "Garden", name = "Petal Whirl", title = "Here comes a whirlwind!", line = "It throws anyone it touches. Cocoons too!", icon = "Bloom", time = 14, run = 9, reach = 4.5, throw = 24, every = 3 },
		Dust = { order = 3, map = "Oasis", name = "Dust Devil", title = "Here comes a dust devil!", line = "It throws anyone it touches. Cocoons too!", icon = "Dust", time = 14, run = 9, reach = 4.5, throw = 24, every = 3 },
		Stars = { order = 3, map = "Observatory", name = "Star Shower", title = "The stars are falling!", line = "Stay out of the circles!", icon = "Star", time = 13, reach = 6, throw = 11, every = 0.8, wait = 1.5 },
	} :: { [string]: Surprise },

	-- How good each player is, read from their rounds; the computer players are matched to it.
	Skill = {
		start = 0.15, -- somebody new
		aim = 0.69, -- how well a round should go for them (Skill.score)
		paid = 0.08, -- added to that for somebody using something they bought for Robux: computer players don't get harder until it's all cancelled out, or it wouldn't feel like anything
		step = 0.2, -- how fast the number moves
		-- It gets harder the further they've come: how many battles they've been in, how far they've trained and
		-- how many different pets they've found (`half`: this many of each is half way; `counts`: for how much of
		-- it). At the very end a round is meant to go only as well as `aim`, which is about one win in two; and
		-- the computer players are never worse than `floor`, whoever they're up against.
		further = {
			aim = 0.53,
			floor = 0.3,
			half = { battles = 25, training = 15, pets = 12 },
			counts = { battles = 0.4, training = 0.35, pets = 0.25 },
		},
		-- Every battle asks `times` as much as the one before it: it's hardly to be noticed for the first ten, and
		-- then it's quick. It stops at `most`; past that only somebody's own playing takes it further. `form`: times
		-- that, for somebody who's losing, about even, and winning.
		climb = { from = 0.15, times = 1.05, most = 0.52, form = { 0.2, 0.85, 1.35 } },
		least = 1, -- swings and grabs: fewer and they weren't playing at all
		long = 45, -- seconds of holding on that count as all of it
		mercy = 0.12, -- each time they're knocked out, the computer players ease off this much till the end
		weigh = { won = 0.55, held = 0.25, aim = 0.08, trade = 0.12, out = 0.05 },
		rungs = {
			{ from = 0, name = "Easygoing", pay = 0 },
			{ from = 0.3, name = "Lively", pay = 0.1 },
			{ from = 0.42, name = "Sharp", pay = 0.2 },
			{ from = 0.56, name = "Fierce", pay = 0.35 },
			{ from = 0.74, name = "Relentless", pay = 0.5 },
		},
	},

	-- A comeback --------------------------------------------------------------------------------
	-- Losing round after round is what makes people leave, and somebody small loses to nearly everybody. So
	-- whoever has won nothing `from` rounds running (one, if they've never won at all) gets some help with the
	-- next: `first` of it, `more` with every loss after that, up to `most`. For each 1 of it computer players
	-- give them as much room as they give a beginner (Bots.easy, slower, room), and against everybody they're
	-- `stronger`: their grip, and how much each hit loosens somebody else's (it hurts no more than it did).
	-- They're told so as the round begins. A win ends it. (`most` keeps it to 150% stronger: enough to win one,
	-- and too little to be worth losing on purpose for.)
	Comeback = { from = 2, first = 1.5, more = 1.5, most = 3, stronger = 0.5 },

	-- The While You Wait phone (client Phone/). For fun: nothing on it is paid for, and it pays nothing. The
	-- server keeps each player's best, and won't have a score there can't have been time for: at least `gap`
	-- seconds from one tree (or hoop) to the next, each worth `each` at the very most.
	Phone = {
		games = {
			flaps = { gap = 1.15, each = 1 },
			dunks = { gap = 1.25, each = 6 },
		} :: { [string]: { gap: number, each: number } },
		cuddle = 7, -- seconds it takes, at the very least, to win one of them over
		most = 99999,
	},

	-- Computer players ------------------------------------------------------------------------
	Bots = {
		react = { 0.3, 0.7 }, -- how long they take to act on what they see
		rethink = { 1.4, 3.2 }, -- how often they reconsider who or what to chase
		crowd = 26, -- each rival already after a cocoon makes it look this many studs further away
		fleeFrom = 42, -- a holder starts running when a chaser is this close
		lateJoin = 22, -- the patient kind only goes for held cocoons with this many seconds left
		easy = 12, -- a cocoon looks this many studs further away while somebody still learning has it...
		slower = 1.25, -- ...and they're this many times slower to swing again at them
		-- What they hit with: any of the first `least` weapons, or up to `over` places above the best that
		-- anybody in the round has in hand. (`bought`: up to this one, against something sold for Robux.)
		arms = { least = 4, over = 1, bought = 6 },
		room = 1.25, -- the most of that for somebody who's losing and losing (Comeback): left quite alone, there's no fight in it
		-- What being good at it changes (Shared/Skill): at the worst, in the middle, and at the best.
		wait = { 1.8, 1, 0.4 }, -- times how long they take to act
		slip = { 2.4, 1, 0.25 }, -- times how often a swing is made too far away
		nerve = { 0.55, 1, 1.15 }, -- times how far off they start running
		muddle = { 42, 12, 3 }, -- how much luck there is in where they run to
		use = { 0.04, 0.16, 0.4 }, -- how ready they are with an ability
		brings = { 0, 0.6, 2 }, -- and how many more of those they've brought than the players have, on average
		shy = { 22, 0, -16 }, -- a cocoon somebody that good is holding looks this many studs further away
		apart = { 36, 26, 15 }, -- `crowd`, for a cocoon somebody that good is holding
		spite = { 0.6, 1, 1.4 }, -- times how often they hit back
		-- Somebody that good, holding one with nobody about for this many seconds: it starts to look nearer...
		calm = { 9, 4, 2 },
		lonely = { 20, 160 }, -- ...by this many studs a second, up to this many
		about = 28, -- how near is "about"
		-- Nobody's left standing about: a player with empty hands who hasn't moved a step or pressed a thing for
		-- `after` seconds (`first`: in their very first battle) has this many come and see to it, for this long.
		-- In their first few battles so does one who's standing there with a cocoon (`hold`). They're told the
		-- first few times in a round (`told`), and after that they know.
		idle = { after = 5, first = 7, hold = 9, most = 2, long = 7, told = 2 },
		-- Who they are: each has a way of playing, and a look and a colour that go with it, so people get to
		-- know them. (`way`: what only they do, in Shared/BotBrain. quick: times the usual wait before they
		-- act. nerve: times the usual distance they run at. slip: how often a swing is made too far away.
		-- cross: how often they hit back. use: times how ready they are with an ability.) How good they are
		-- is another matter, and the same for all of them: Skill.
		cast = {
			-- Jumpy: has run before you've got there.
			{ name = "Bot Pip", look = "ears", colour = "Lime", habit = "collector", way = "jumpy", quick = 1, nerve = 1.35, slip = 0.16, cross = 0.1, use = 1, pet = "bunny" },
			-- Goes for whoever has the best one, all round long.
			{ name = "Bot Mo", look = "crest", colour = "Red", habit = "chaser", way = "leader", quick = 0.85, nerve = 0.75, slip = 0.22, cross = 0.55, use = 1, pet = "tiger" },
			-- Takes a cocoon up somewhere high, and stays there with it.
			{ name = "Bot Zuzu", look = "hat", colour = "Purple", habit = "patient", way = "high", quick = 1.1, nerve = 1, slip = 0.08, cross = 0.15, use = 1, pet = "owl" },
			-- Would sooner have a fight than a cocoon.
			{ name = "Bot Taz", look = "horns", colour = "Orange", habit = "chaser", way = "brawl", quick = 0.95, nerve = 0.7, slip = 0.18, cross = 1, use = 1, pet = "lion" },
			-- Asleep, until somebody hits it or there's not much time left.
			{ name = "Bot Fig", look = "nightcap", colour = "Blue", habit = "collector", way = "sleepy", quick = 0.95, nerve = 0.95, slip = 0.14, cross = 0.55, use = 1, pet = "panda" },
			-- Only the finest will do.
			{ name = "Bot Lulu", look = "bow", colour = "Pink", habit = "collector", way = "fussy", quick = 1, nerve = 1.05, slip = 0.12, cross = 0.3, use = 1, pet = "kitsune" },
			-- Never without an ability on the go.
			{ name = "Bot Oz", look = "wizard", colour = "Yellow", habit = "patient", way = "tricks", quick = 0.9, nerve = 1, slip = 0.2, cross = 0.35, use = 3, pet = "dragon" },
			-- A small thief with a large trout. Follows whoever's winning about, and robs them at the end.
			{ name = "Bot Kevin", look = "mask", colour = "SlateLight", habit = "patient", way = "thief", weapon = "Trout", small = 0.78, quick = 0.8, nerve = 1.1, slip = 0.12, cross = 0.2, use = 1, pet = "fox" },
		} :: { Character },
		-- How likely each beat, with its meter full and somebody worth it near, that it unleashes its pet; and how
		-- long it takes to see that somebody else has, and run from under it. (The worst of them never do.)
		rouse = { 0.05, 0.12, 0.3 },
		sees = { 2, 0.65, 0.3 },
		reads = { 1.1, 0.5, 0.25 }, -- ...or what's marked on the floor, for what it does next
		-- The cast's own ways. (Three marks: a better one wakes sooner, and moves in sooner.)
		nap = { 79, 82, 86 }, -- the sleepy one wakes with this many seconds left
		pounce = { 16, 22, 34 }, -- and the thief makes its move with this many
		stalk = { 14, 22 }, -- until then it keeps this near whoever it means to rob, and no nearer
		sly = 0.35, -- ...with this much more skill than it lets on
		settle = 8, -- ...and with this long left it'll take whatever's nearest
		dart = { 7, 5, 3 }, -- ...but for a quick slap, about this many seconds apart
		wary = { -3, 0.5, 2.5 }, -- how far outside a falling star's circle (or a whirlwind) they start to get out of its way
		crowned = 12, -- the cocoon with the crown on looks this many studs nearer
		shiny = 0.5, -- how likely each of them is to go after a golden moth
	},

	-- Rarities: what a cocoon is worth. `chance` is out of a hundred, for each ordinary cocoon in a
	-- round. One in every round is the prize, with odds of its own (`prize`, out of a hundred): never
	-- plainer than Rare, Legendary or better about half the time. `open` is how long it takes to hatch, `income` what a plain
	-- pet from it earns a second, `show` how much of a fuss is made of it (0 none, 4 the most).
	-- (Each season's own cocoon, and Vespera's, are added at the end of this file.)
	Rarities = {
		Common = { order = 1, chance = 58.8, prize = 0, open = 20, income = 1, show = 0 },
		Uncommon = { order = 2, chance = 27, prize = 0, open = 45, income = 2.5, show = 0 },
		Rare = { order = 3, chance = 10, prize = 20, open = 120, income = 6, show = 0 },
		Epic = { order = 4, chance = 3, prize = 32, open = 300, income = 15, show = 1 },
		Legendary = { order = 5, chance = 1, prize = 32, open = 600, income = 36, show = 2 },
		Mythic = { order = 6, chance = 0.15, prize = 13, open = 1200, income = 90, show = 3 },
		Celestial = { order = 7, chance = 0.05, prize = 2.4, open = 1800, income = 250, show = 4 },
		-- The three nobody's told about in advance. One in a round is news for the whole server.
		Secret = { order = 8, chance = 0.03, prize = 0.5, open = 2400, income = 1000, show = 4 },
		Ethereal = { order = 9, chance = 0.01, prize = 0.09, open = 3000, income = 3500, show = 4 },
		Blessed = { order = 10, chance = 0.002, prize = 0.01, open = 3600, income = 12000, show = 4 },
	} :: { [string]: { order: number, chance: number, prize: number?, open: number, income: number, show: number, season: string?, event: string? } },

	-- Finishes: now and then a pet hatches in one. `chance` is out of a hundred, for every cocoon;
	-- `worth` is times what the pet would earn.
	Finishes = {
		Gold = { order = 1, chance = 5, worth = 2, name = "Golden" },
		Starlit = { order = 2, chance = 0.5, worth = 5, name = "Starlit" },
	} :: { [string]: { order: number, chance: number, worth: number, name: string } },

	-- World numbers: a pet from this kind up gets the next one there is as it hatches ("#3": the third of its
	-- kind ever, on any server). Real ones only (Services/Numbers): nobody's shown one that was made up.
	Numbers = { from = "Mythic", every = 150, wait = 4 },

	-- Mutations: what the owner's shows leave on a pet (Config.Shows): they aren't hatched, and never sold.
	-- `worth` is times what the pet would earn, on top of its finish. A pet has one, and only a better one
	-- takes its place.
	Mutations = {
		Shocked = { order = 1, worth = 1.25 },
		Blooming = { order = 2, worth = 1.4 },
		Frozen = { order = 3, worth = 1.5 },
		Bubbly = { order = 4, worth = 1.6 },
		Candied = { order = 5, worth = 1.8 },
		Molten = { order = 6, worth = 2 },
		Haunted = { order = 7, worth = 2.25 },
		Alien = { order = 8, worth = 2.5 },
		Cosmic = { order = 9, worth = 3 },
	} :: { [string]: { order: number, worth: number } },

	-- The owner's shows, over the island, the arenas and Vespera's Domain, on every server at once if they like
	-- (Shared/Shows works out what happens when and where; Services/Shows does it). An `act` is one kind of sky: in most of them what comes down can
	-- mutate a pet. One lands on every base in each act, on a pet that would be better for it; and the lights
	-- on the ground say where more will land: whoever's standing in one then has it for their best pet.
	Shows = {
		star = "Orin", -- who starts them, in the few seconds before (client/Controllers/ShowScene)
		intro = 12.4, -- how long that is...
		beat = 5, -- ...and when in it the sky changes
		outro = 8,
		waits = { 0, 60, 300 }, -- it can be said beforehand
		act = 34, -- how long each lasts, in a show of several; and by itself:
		alone = 56,
		light = 8, -- a light on the ground is there so long before it's struck...
		reach = 8, -- ...and it's enough to be this near the middle
		apart = 10.5, -- from one lot of lights to the next
		coins = 80,
		coin = 3, -- seconds of what their pets earn, for each coin caught...
		coinLeast = 12, -- ...but never less than this
		coinReach = 5.5,
		coinStays = 8,
		instead = 45, -- (nobody's pet would be better for it: so many seconds' money)
		-- (Where there's a battle on there's less of it all, so that's still what's seen.)
		Away = {
			light = 0.7, -- how much of a sky's light the arenas take, 0 to 1...
			domain = 0.4, -- ...and Vespera's garden
			shake = 0.35, -- how hard anything shakes the screen
			strikes = 8, -- the most there can be on their way down at once
			title = 2.2, -- seconds: how long a name's up...
			quiet = 12.5, -- ...and none with less than this left of a round
		},
		-- `mutation`: what it leaves on a pet; without one it's money that comes down. What each looks like is a file
		-- of its own in client/Fx/Sky. `twist`: what it does to everybody for as long as it's on (Twists, below).
		Acts = {
			Thunder = { order = 1, name = "Thunderstorm", mutation = "Shocked", colour = Color3.fromRGB(255, 214, 40), line = "Lightning makes pets Shocked!" },
			Blizzard = { order = 2, name = "Blizzard", mutation = "Frozen", colour = Color3.fromRGB(116, 200, 255), line = "Falling ice makes pets Frozen!" },
			Meteors = { order = 3, name = "Meteor Shower", mutation = "Molten", colour = Color3.fromRGB(255, 106, 26), line = "Meteors make pets Molten!" },
			Galaxy = { order = 4, name = "Galaxy", mutation = "Cosmic", twist = "moon", colour = Color3.fromRGB(196, 84, 255), line = "Starlight makes pets Cosmic!" },
			Gold = { order = 5, name = "Gold Rain", colour = Color3.fromRGB(255, 194, 46), line = "It's raining money. Run and grab it!" },
			Volcano = { order = 6, name = "Volcano", mutation = "Molten", colour = Color3.fromRGB(255, 86, 40), line = "It's erupting! Lava makes pets Molten!" },
			Tornado = { order = 7, name = "Tornado", colour = Color3.fromRGB(150, 196, 214), line = "The twister's full of money. Chase it!" },
			BlackHole = { order = 8, name = "Black Hole", mutation = "Cosmic", twist = "moon", colour = Color3.fromRGB(150, 104, 255), line = "It's eating the sky! Pets turn Cosmic!" },
			Aliens = { order = 9, name = "Alien Invasion", mutation = "Alien", colour = Color3.fromRGB(110, 230, 130), line = "Their beams make pets Alien!" },
			Ocean = { order = 10, name = "Under the Sea", mutation = "Bubbly", twist = "moon", colour = Color3.fromRGB(60, 190, 214), line = "Bubbles make pets Bubbly!" },
			Candy = { order = 11, name = "Candy Storm", mutation = "Candied", twist = "fast", colour = Color3.fromRGB(255, 128, 176), line = "Falling sweets make pets Candied!" },
			Blossom = { order = 12, name = "Blossom Storm", mutation = "Blooming", colour = Color3.fromRGB(255, 160, 190), line = "Petals make pets Blooming!" },
			Disco = { order = 13, name = "Dance Party", twist = "heads", colour = Color3.fromRGB(255, 120, 214), line = "Everybody dance! Money's coming down!" },
			Spooky = { order = 14, name = "Fright Night", mutation = "Haunted", colour = Color3.fromRGB(255, 146, 60), line = "Ghost fire makes pets Haunted!" },
			Fireworks = { order = 15, name = "Fireworks", colour = Color3.fromRGB(255, 206, 92), line = "Every rocket drops money. Grab it!" },
			-- (These come with something to find: Hunts, below.)
			Raid = { order = 16, name = "Raccoon Raid", colour = Color3.fromRGB(214, 160, 110), line = "They've got your money. Catch them!" },
			Harvest = { order = 17, name = "Turkey Trot", colour = Color3.fromRGB(236, 150, 62), line = "The turkeys are loose. Catch them!" },
			Snowfall = { order = 18, name = "Gift Drop", colour = Color3.fromRGB(232, 74, 84), line = "Presents are coming down. Open them!" },
			Love = { order = 19, name = "Love Letters", colour = Color3.fromRGB(255, 104, 140), line = "Catch the letters. One has a gold heart!" },
			Clovers = { order = 20, name = "Lucky Clovers", colour = Color3.fromRGB(96, 206, 110), line = "Pick the clovers. One has four leaves!" },
			-- (`long`: this one lasts so many seconds, whatever it's in. `zero`: and it's midnight this far into it.)
			NewYear = { order = 21, name = "The Countdown", colour = Color3.fromRGB(255, 214, 120), line = "It's nearly midnight. Look up!", long = 62, zero = 25 },
			Chaos = { order = 30, name = "Everything at once", twist = "moon", colour = Color3.fromRGB(255, 60, 84), line = "Every storm there is. Stand in the lights!" },
		} :: { [string]: { order: number, name: string, mutation: string?, colour: Color3, line: string, twist: string?, long: number?, zero: number? } },
		-- What there is to find (Shared/Hunts says where, Services/Hunting who has it): `many` in one part of a show,
		-- each there for `stays` seconds. `falls`: it comes down for so long first, `drop` studs a second. `runs`: it
		-- doesn't wait to be caught, and goes this many studs a second (nobody's slower than 20 on the island).
		-- `reach`: near enough. `pay`: seconds of what their pets earn. `one`, `gold`: what to call it, and the golden one.
		Hunts = {
			Raccoons = { many = 14, stays = 15, falls = 0, drop = 0, runs = 10, reach = 6.5, pay = 10, one = "Raccoon", gold = "Golden Raccoon", colour = Color3.fromRGB(255, 196, 92) },
			Turkeys = { many = 14, stays = 15, falls = 0, drop = 0, runs = 9, reach = 6.5, pay = 10, one = "Turkey", gold = "Golden Turkey", colour = Color3.fromRGB(255, 170, 84) },
			Pumpkins = { many = 20, stays = 11, falls = 0, drop = 0, reach = 5.5, pay = 7, one = "Pumpkin", gold = "Golden Pumpkin", colour = Color3.fromRGB(255, 146, 60) },
			Gifts = { many = 20, stays = 11, falls = 5, drop = 9, reach = 5.5, pay = 7, one = "Present", gold = "Golden Present", colour = Color3.fromRGB(255, 96, 104) },
			Letters = { many = 20, stays = 11, falls = 5, drop = 6, reach = 5.5, pay = 7, one = "Love Letter", gold = "Golden Heart", colour = Color3.fromRGB(255, 130, 160) },
			Clovers = { many = 20, stays = 11, falls = 0, drop = 0, reach = 5.5, pay = 7, one = "Clover", gold = "Four-Leaf Clover", colour = Color3.fromRGB(120, 226, 120) },
			Eggs = { many = 20, stays = 11, falls = 0, drop = 0, reach = 5.5, pay = 7, one = "Egg", gold = "Golden Egg", colour = Color3.fromRGB(150, 210, 255) },
		} :: { [string]: { many: number, stays: number, falls: number, drop: number, runs: number?, reach: number, pay: number, one: string, gold: string, colour: Color3 } },
		foundLeast = 28, -- (never less than this for one)
		golden = { pays = 5, gives = "Epic" }, -- the golden one: so many times the money; and the first in a show, a cocoon
		basket = { many = 8, gives = "Rare" }, -- so many found in one show is a full basket: a cocoon, the season's own on a holiday
		-- One tap on the owner's panel, whenever they like: short, big, and over by itself, wherever anybody is
		-- (Services/Pokes does what matters in it, client/Views/PokeView draws it). `seconds`: how long it's on.
		-- `twist`: what it does to everybody for all of that. `pay`: money for everyone, the same for each. `holds`: how
		-- long everybody on the island's held still.
		Pokes = {
			Launch = { order = 1, name = "Launch", line = "Everyone flies up", colour = Color3.fromRGB(94, 190, 255), seconds = 5 },
			Boom = { order = 2, name = "Boom", line = "A shockwave from you", colour = Color3.fromRGB(255, 142, 54), seconds = 3 },
			Quake = { order = 3, name = "Quake", line = "The ground cracks open", colour = Color3.fromRGB(232, 128, 60), seconds = 4.6 },
			Bolt = { order = 4, name = "Bolt", line = "Lightning in a ring", colour = Color3.fromRGB(255, 214, 40), seconds = 3.6 },
			Meteor = { order = 5, name = "Meteor", line = "An enormous one, far off", colour = Color3.fromRGB(255, 106, 26), seconds = 9 },
			Giant = { order = 6, name = "Giant", line = "A colossal pet pops up", colour = Color3.fromRGB(196, 132, 255), seconds = 8.4 },
			Raccoons = { order = 7, name = "Stampede", line = "Twenty raccoons, running", colour = Color3.fromRGB(214, 160, 110), seconds = 8 },
			Spotlight = { order = 8, name = "Spotlight", line = "Everyone looks at you", colour = Color3.fromRGB(255, 226, 140), seconds = 8 },
			Dance = { order = 9, name = "Dance", line = "Everyone dances", colour = Color3.fromRGB(255, 120, 214), seconds = 9 },
			Confetti = { order = 10, name = "Confetti", line = "Paper, everywhere", colour = Color3.fromRGB(246, 184, 44), seconds = 9 },
			Fireworks = { order = 11, name = "Fireworks", line = "Ten seconds of them", colour = Color3.fromRGB(255, 206, 92), seconds = 10 },
			Coins = { order = 12, name = "Money rain", line = "The same for everyone", colour = Color3.fromRGB(255, 194, 46), seconds = 10, pay = 250 },
			Bubble = { order = 13, name = "Bubbles", line = "Big ones, to pop", colour = Color3.fromRGB(120, 214, 236), seconds = 9 },
			Dark = { order = 14, name = "Lights out", line = "Dark, but we all glow", colour = Color3.fromRGB(120, 110, 220), seconds = 8 },
			Freeze = { order = 15, name = "Freeze", line = "Everyone's a block of ice", colour = Color3.fromRGB(150, 220, 255), seconds = 4, holds = 2 },
			Heads = { order = 16, name = "Big heads", line = "Big heads for a minute!", colour = Color3.fromRGB(255, 160, 92), seconds = 60, twist = "heads" },
			Moon = { order = 17, name = "Moon jumps", line = "Moon jumps for a minute!", colour = Color3.fromRGB(196, 206, 255), seconds = 60, twist = "moon" },
			Fast = { order = 18, name = "Fast", line = "Everyone's fast for a minute!", colour = Color3.fromRGB(255, 208, 66), seconds = 60, twist = "fast" },
			Tiny = { order = 19, name = "Tiny", line = "Everyone's tiny for a minute!", colour = Color3.fromRGB(140, 224, 150), seconds = 60, twist = "tiny" },
			Huge = { order = 20, name = "Huge", line = "Everyone's huge for a minute!", colour = Color3.fromRGB(240, 110, 96), seconds = 60, twist = "huge" },
		} :: { [string]: { order: number, name: string, line: string, colour: Color3, seconds: number, twist: string?, pay: number?, holds: number? } },
		pokeApart = 2, -- seconds before the same one again
		-- What can be done to everybody for a while, one at a time: by a poke, or by a part of a show. On the island
		-- (never in a battle, where it'd change the fight): `gravity`: times as much, and `hop`: how fast a jump
		-- leaves the ground; `run`: times as fast; `size`: times as big. Anywhere, because it's only for the look of
		-- it: `head`: times as big a head.
		Twists = {
			moon = { gravity = 0.36, hop = 58 },
			fast = { run = 1.7 },
			heads = { head = 2 },
			tiny = { size = 0.5, head = 0.55 },
			huge = { size = 2, head = 1.7 },
		} :: { [string]: { gravity: number?, hop: number?, run: number?, size: number?, head: number? } },
		-- (`acts`: "?" is one of the first three, never the same one twice; "*" is any sky there is, the same. After a
		-- colon: what there is to find in it. `mix`: what comes down when it's all at once. `money`, `luck`: times as
		-- much, for `boost` minutes from the start. `lights`: how many at a time. `gift`: a cocoon for everyone at the
		-- end. `group`: which page of the owner's panel it's on.)
		List = {
			-- Admin Abuses: four parts.
			Admin = { group = "Admin", order = 1, name = "ADMIN ABUSE", acts = { "?", "?", "Gold", "Galaxy" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(255, 60, 84), line = "Two storms, gold rain and a galaxy. 2x money and luck for 10 minutes." },
			Invasion = { group = "Admin", order = 2, name = "ALIEN INVASION", acts = { "Thunder", "Aliens", "Gold", "BlackHole" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(110, 230, 130), line = "Saucers over everything. 2x money and luck for 10 minutes." },
			Heist = { group = "Admin", order = 3, name = "RACCOON HEIST", acts = { "Raid:Raccoons", "Tornado", "Gold", "Thunder" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(214, 160, 110), line = "The raccoons have your money. Get it back! 2x money and luck for 10 minutes." },
			Eruption = { group = "Admin", order = 4, name = "VOLCANO NIGHT", acts = { "Volcano", "Meteors", "Gold", "Thunder" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(255, 86, 40), line = "Something's coming up out of the sea. 2x money and luck for 10 minutes." },
			Deep = { group = "Admin", order = 5, name = "UNDER THE SEA", acts = { "Ocean", "Tornado", "Gold", "Blizzard" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(60, 190, 214), line = "Hold your breath. 2x money and luck for 10 minutes." },
			Sugar = { group = "Admin", order = 6, name = "SUGAR RUSH", acts = { "Candy", "Fireworks", "Disco", "Gold" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(255, 128, 176), line = "Sweets, and everybody's faster. 2x money and luck for 10 minutes." },
			Fright = { group = "Admin", order = 7, name = "FRIGHT NIGHT", acts = { "Thunder", "Spooky", "Raid:Raccoons", "BlackHole" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(255, 146, 60), line = "Don't look behind you. 2x money and luck for 10 minutes." },
			Dance = { group = "Admin", order = 8, name = "DANCE PARTY", acts = { "Disco", "Blossom", "Fireworks", "Gold" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(255, 120, 214), line = "Lights, petals and fireworks. 2x money and luck for 10 minutes." },
			Chase = { group = "Admin", order = 9, name = "STORM CHASERS", acts = { "Thunder", "Tornado", "Blizzard", "Meteors" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(150, 196, 214), line = "All of the weather. 2x money and luck for 10 minutes." },
			Mystery = { group = "Admin", order = 10, name = "MYSTERY ABUSE", acts = { "*", "*", "*", "*" }, money = 2, luck = 2, boost = 10, lights = 3, colour = Color3.fromRGB(150, 104, 255), line = "Nobody knows what's coming. 2x money and luck for 10 minutes." },
			-- Mega Abuses: six, and a cocoon for everybody.
			Mega = { group = "Mega", order = 21, name = "MEGA ABUSE", acts = { "?", "?", "?", "Gold", "Galaxy", "Chaos" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(255, 194, 46), line = "Every storm there is, then all of them at once. 3x money, 5x luck, and a cocoon for everyone." },
			Doom = { group = "Mega", order = 22, name = "END OF THE WORLD", acts = { "Thunder", "Tornado", "Volcano", "Meteors", "BlackHole", "Chaos" }, mix = { "Volcano", "Thunder", "Meteors", "BlackHole" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(255, 80, 50), line = "Everything goes wrong at once. 3x money, 5x luck, and a cocoon for everyone." },
			Space = { group = "Mega", order = 23, name = "SPACE WAR", acts = { "Meteors", "Aliens", "Gold", "Galaxy", "BlackHole", "Chaos" }, mix = { "Aliens", "Galaxy", "Meteors", "BlackHole" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(130, 120, 255), line = "They came for our pets. 3x money, 5x luck, and a cocoon for everyone." },
			Party = { group = "Mega", order = 24, name = "BIGGEST PARTY EVER", acts = { "Disco", "Candy", "Gold", "Blossom", "Fireworks", "Chaos" }, mix = { "Candy", "Blossom", "Galaxy", "Ocean" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(255, 120, 214), line = "Nobody's going home. 3x money, 5x luck, and a cocoon for everyone." },
			Clash = { group = "Mega", order = 25, name = "FIRE AND ICE", acts = { "Blizzard", "Volcano", "Gold", "Meteors", "Blizzard", "Chaos" }, mix = { "Volcano", "Blizzard", "Meteors", "Ocean" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(116, 200, 255), line = "Freezing, then burning, then both. 3x money, 5x luck, and a cocoon for everyone." },
			Nightmare = { group = "Mega", order = 26, name = "NIGHTMARE", acts = { "Spooky", "Thunder", "Raid:Raccoons", "Ocean", "BlackHole", "Chaos" }, mix = { "Spooky", "Thunder", "Ocean", "BlackHole" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(255, 146, 60), line = "Don't fall asleep. 3x money, 5x luck, and a cocoon for everyone." },
			MegaMystery = { group = "Mega", order = 27, name = "MEGA MYSTERY", acts = { "*", "*", "*", "*", "*", "Chaos" }, money = 3, luck = 5, boost = 15, lights = 4, gift = "Epic", colour = Color3.fromRGB(196, 84, 255), line = "Five of anything, then everything. 3x money, 5x luck, and a cocoon for everyone." },
			-- One sky, by itself.
			Thunder = { group = "Sky", order = 41, name = "THUNDERSTORM", acts = { "Thunder" }, lights = 3 },
			Blizzard = { group = "Sky", order = 42, name = "BLIZZARD", acts = { "Blizzard" }, lights = 3 },
			Meteors = { group = "Sky", order = 43, name = "METEOR SHOWER", acts = { "Meteors" }, lights = 3 },
			Galaxy = { group = "Sky", order = 44, name = "GALAXY", acts = { "Galaxy" }, lights = 3 },
			Gold = { group = "Sky", order = 45, name = "GOLD RAIN", acts = { "Gold" }, lights = 0 },
			Volcano = { group = "Sky", order = 46, name = "VOLCANO", acts = { "Volcano" }, lights = 3 },
			Tornado = { group = "Sky", order = 47, name = "TORNADO", acts = { "Tornado" }, lights = 0 },
			BlackHole = { group = "Sky", order = 48, name = "BLACK HOLE", acts = { "BlackHole" }, lights = 3 },
			Aliens = { group = "Sky", order = 49, name = "ALIENS", acts = { "Aliens" }, lights = 3 },
			Ocean = { group = "Sky", order = 50, name = "UNDER THE SEA", acts = { "Ocean" }, lights = 3 },
			Candy = { group = "Sky", order = 51, name = "CANDY STORM", acts = { "Candy" }, lights = 3 },
			Blossom = { group = "Sky", order = 52, name = "BLOSSOM STORM", acts = { "Blossom" }, lights = 3 },
			Disco = { group = "Sky", order = 53, name = "DANCE PARTY", acts = { "Disco" }, lights = 0 },
			Spooky = { group = "Sky", order = 54, name = "FRIGHT NIGHT", acts = { "Spooky" }, lights = 3 },
			Fireworks = { group = "Sky", order = 55, name = "FIREWORKS", acts = { "Fireworks" }, lights = 0 },
			Raid = { group = "Sky", order = 56, name = "RACCOON RAID", acts = { "Raid:Raccoons" }, lights = 0 },
			-- The holidays. (`season`: whose day it is, in Shared/SeasonList. On the day itself they start by themselves,
			-- once an hour, on every server at once: Shared/Holidays.)
			NewYear = { group = "Holiday", order = 61, season = "gala", name = "HAPPY NEW YEAR", acts = { "Disco", "NewYear" }, money = 2, luck = 2, boost = 10, lights = 0, gift = "Gala", colour = Color3.fromRGB(255, 214, 120), line = "Count it down, then the biggest fireworks there are. A cocoon for everyone." },
			Snow = { group = "Holiday", order = 62, season = "freeze", name = "SNOW DAY", acts = { "Blizzard", "Gold" }, lights = 3, colour = Color3.fromRGB(150, 210, 250), line = "No school today. Falling ice makes pets Frozen!" },
			Valentine = { group = "Holiday", order = 63, season = "hearts", name = "LOVE LETTERS", acts = { "Love:Letters", "Gold", "Love:Letters" }, money = 2, luck = 2, boost = 10, lights = 0, colour = Color3.fromRGB(255, 104, 140), line = "Catch the letters. One has a gold heart! 2x money and luck for 10 minutes." },
			Lucky = { group = "Holiday", order = 64, season = "lucky", name = "LUCKY CLOVERS", acts = { "Clovers:Clovers", "Gold", "Clovers:Clovers" }, money = 2, luck = 5, boost = 10, lights = 0, colour = Color3.fromRGB(96, 206, 110), line = "Find the one with four leaves! 2x money and 5x luck for 10 minutes." },
			Easter = { group = "Holiday", order = 65, season = "bloom", name = "EGG HUNT", acts = { "Blossom:Eggs", "Blossom:Eggs", "Gold" }, money = 2, luck = 2, boost = 10, lights = 2, colour = Color3.fromRGB(255, 170, 200), line = "Painted eggs, everywhere. One's golden! 2x money and luck for 10 minutes." },
			BigStorm = { group = "Holiday", order = 66, season = "storm", name = "THE BIG STORM", acts = { "Thunder", "Tornado" }, lights = 3, colour = Color3.fromRGB(150, 160, 214), line = "The worst weather of the year. It's great." },
			Beach = { group = "Holiday", order = 67, season = "tide", name = "BEACH DAY", acts = { "Ocean", "Gold" }, lights = 3, colour = Color3.fromRGB(60, 190, 214), line = "The sea has come to us. Bubbles make pets Bubbly!" },
			Summer = { group = "Holiday", order = 68, season = "summer", name = "SUMMER PARTY", acts = { "Candy", "Fireworks" }, lights = 3, colour = Color3.fromRGB(255, 170, 70), line = "Sweets by day, fireworks by night." },
			Stars = { group = "Holiday", order = 69, season = "meteor", name = "SHOOTING STARS", acts = { "Meteors", "Galaxy" }, lights = 3, colour = Color3.fromRGB(130, 160, 255), line = "Make a wish, and don't stand still." },
			Fair = { group = "Holiday", order = 70, season = "harvest", name = "HARVEST FAIR", acts = { "Harvest:Pumpkins", "Gold" }, lights = 0, colour = Color3.fromRGB(236, 150, 62), line = "Bring in the pumpkins. One's golden!" },
			Halloween = { group = "Holiday", order = 71, season = "haunted", name = "HALLOWEEN", acts = { "Spooky:Pumpkins", "Raid:Raccoons", "Spooky:Pumpkins" }, money = 2, luck = 2, boost = 10, lights = 2, colour = Color3.fromRGB(255, 146, 60), line = "Grab the pumpkins. Mind the ghosts! 2x money and luck for 10 minutes." },
			Turkey = { group = "Holiday", order = 72, season = "autumn", name = "TURKEY TROT", acts = { "Harvest:Turkeys", "Gold", "Harvest:Turkeys" }, money = 2, luck = 2, boost = 10, lights = 0, colour = Color3.fromRGB(236, 150, 62), line = "The turkeys are loose. Catch them! 2x money and luck for 10 minutes." },
			Christmas = { group = "Holiday", order = 73, season = "winter", name = "GIFT DROP", acts = { "Snowfall:Gifts", "Gold", "Snowfall:Gifts" }, money = 2, luck = 2, boost = 10, lights = 0, gift = "Rare", colour = Color3.fromRGB(232, 74, 84), line = "A sleigh full of presents, and a cocoon for everyone. 2x money and luck for 10 minutes." },
		} :: { [string]: { group: string, order: number, name: string, acts: { string }, mix: { string }?, lights: number, money: number?, luck: number?, boost: number?, gift: string?, colour: Color3?, line: string?, season: string? } },
	},

	-- Whose game this is: they have the owner's panel, and a crown over their head. (So does whoever
	-- owns the experience on Roblox.) It goes by the UserId: a name can be taken by someone else.
	Owner = { userId = 11988396018, name = "Tyler" },
	-- Which copy of the game this is, by when it was finished (Eastern time). Only the owner sees it, as the game
	-- loads and in their panel: if a phone says an older one, the newest hasn't been published yet. Change it with
	-- every push.
	Update = "31 Dec 2026, 6:56pm ET",

	-- Friends on Roblox, on the same server: each one's pets earn this much more.
	Friends = {
		first = 0.2,
		each = 0.1, -- for each one after that
		most = 0.5,
	},

	-- Three goals a day, the same for a player all day (the day turns at midnight, UTC): one from each
	-- group. Each pays a few minutes of what their pets earn, and all three a cocoon. Nothing's lost
	-- by missing a day.
	Goals = {
		pay = 180, -- seconds of their income
		least = 100, -- but never less than this
		gift = "Rare",
		list = {
			Play = { group = 1, most = 3, line = "Play 3 rounds", icon = "Lift" },
			Grab = { group = 1, most = 6, line = "Grab 6 cocoons", icon = "Grab" },
			Open = { group = 1, most = 2, line = "Open 2 cocoons", icon = "Gift" },
			Hits = { group = 2, most = 25, line = "Land 25 hits", icon = "Shove" },
			Outs = { group = 2, most = 4, line = "Knock out 4 fighters", icon = "Skull" },
			Hold = { group = 2, most = 60, line = "Hold cocoons for 60 seconds", icon = "Grip" },
			Snatch = { group = 2, most = 5, line = "Steal 5 cocoons from rivals", icon = "Grab" },
			Win = { group = 3, most = 2, line = "Win 2 cocoons", icon = "Crown" },
			Best = { group = 3, most = 2, line = "Be the best at something twice", icon = "Star" },
		} :: { [string]: { group: number, most: number, line: string, icon: string } },
	},

	-- And once those three are done there's always one more, for as long as anybody likes: one at a time, in this
	-- order, never the same twice running. It keeps for another day, and can be swapped for the next: once a day, and
	-- again each time one's been finished. (None of them is hard: whoever's stuck on one would stop looking.) Each pays that many seconds of income, and every fifth brings one of `gifts`, in turn.
	MoreGoals = {
		pay = 60,
		every = 5,
		gifts = { "Rare", "Epic", "Rare", "Legendary" },
		list = {
			{ kind = "Win", most = 3, line = "Win 3 cocoons", icon = "Crown" },
			{ kind = "Snatch", most = 6, line = "Steal 6 cocoons from rivals", icon = "Grab" },
			{ kind = "Hold", most = 150, line = "Hold cocoons for 150 seconds", icon = "Grip" },
			{ kind = "Row", most = 2, line = "Win 2 rounds in a row", icon = "Star" },
			{ kind = "Outs", most = 8, line = "Knock out 8 fighters", icon = "Skull" },
			{ kind = "Finer", most = 1, line = "Win a Rare cocoon, or better", icon = "Gem" },
			{ kind = "Play", most = 4, line = "Play 4 rounds", icon = "Lift" },
			{ kind = "Clean", most = 1, line = "Win without getting knocked out", icon = "Shield" },
			{ kind = "Hits", most = 70, line = "Land 70 hits", icon = "Shove" },
			{ kind = "Best", most = 3, line = "Be the best at something 3 times", icon = "Star" },
			{ kind = "Open", most = 4, line = "Open 4 cocoons", icon = "Gift" },
			{ kind = "Double", most = 1, line = "Knock out 2 in one round", icon = "Boost" },
			{ kind = "Grab", most = 15, line = "Grab 15 cocoons", icon = "Grab" },
		} :: { { kind: string, most: number, line: string, icon: string } },
	},

	-- Weapon mastery: what a hit (of the first bat's kind), a knockout and a cocoon won with a weapon are worth,
	-- and how much it takes for each rank (about 3 rounds, 12, 30, 80 and 190). It never makes a weapon any
	-- stronger: it shows in their hand, pays `pay` seconds of income, and every rank of every weapon makes all
	-- their pets earn `lift` more, for good.
	Mastery = {
		hit = 1,
		out = 5,
		win = 10,
		pay = 180,
		lift = 0.01,
		ranks = {
			{ name = "Bronze", at = 100, colour = Color3.fromRGB(214, 138, 88) },
			{ name = "Silver", at = 400, colour = Color3.fromRGB(206, 216, 236) },
			{ name = "Gold", at = 1000, colour = Color3.fromRGB(255, 204, 72) },
			{ name = "Diamond", at = 2500, colour = Color3.fromRGB(126, 226, 255) },
			{ name = "Master", at = 6000, colour = Color3.fromRGB(196, 130, 255) },
		} :: { { name: string, at: number, colour: Color3 } },
	},

	-- A present for every day somebody comes back: seven to a card, then a fresh card. A day missed costs
	-- nothing, the next one waits for them. A cocoon, or `minutes` of what their pets earn (never less than
	-- `least`).
	Presents = {
		{ cocoon = "Uncommon" },
		{ cocoon = "Rare" },
		{ minutes = 30, least = 3000 },
		{ cocoon = "Rare" },
		{ cocoon = "Epic" },
		{ minutes = 60, least = 30000 },
		{ cocoon = "Legendary" },
	} :: { { cocoon: string?, minutes: number?, least: number? } },

	-- The Cocoon Road: a new one every day (it turns when the goals do). Every round played is a step along it,
	-- and winning a cocoon one more; at some of the steps there's something waiting. It ends: about eight
	-- rounds, and it's walked for the day. Nothing's lost by leaving it half way.
	Road = {
		round = 1,
		win = 1,
		stops = {
			{ at = 1, minutes = 3, least = 150 },
			{ at = 3, cocoon = "Uncommon" },
			{ at = 6, minutes = 10, least = 800 },
			{ at = 9, cocoon = "Rare" },
			{ at = 12, cocoon = "Epic" },
		} :: { { at: number, cocoon: string?, minutes: number?, least: number? } },
	},

	-- Try before you buy: each of these, sold for Robux, can be had for ONE round, ONCE EVER, by anybody who's
	-- been up `rides` times. It's never theirs: it goes back when the round ends. The next one's to try `rest`
	-- rides later, and they're offered in this order. (`on = false`: nobody's offered one. Nothing else that's
	-- sold for Robux is ever free: not to try, not to keep.)
	Try = { on = true, rides = 3, rest = 5, things = { "Storm", "Guard", "Moon", "Glitch", "Freeze" } },

	-- The Runaway: once in a very long while one of the finest cocoons there are gets loose on the island and
	-- runs for it, round and round the road (Shared/Runaway). Anybody who touches it tags it, for a few coins,
	-- and it's off again like a rocket; and whoever makes the last tag keeps it. `at`: seconds into every
	-- `every`, by the clock, clear of the Storm, is when it might; `chance`: how likely it is to, of a hundred.
	Runaway = {
		on = true,
		every = 300,
		at = 100,
		chance = 0.1, -- (one time in a thousand: on any one server, about one in three and a half days)
		lasts = 60,
		speed = 15, -- studs a second (nobody's slower than 20 on the island)
		dash = { speed = 36, time = 1.1 }, -- and right after a tag, when it can't be tagged
		reach = 6.5,
		tags = { first = 3, each = 2, most = 9 }, -- to catch it: with one person about, for each one more, and at most
		coin = { seconds = 20, least = 25, most = 5 }, -- for a tag: this much of what their pets earn, for so many tags each
		kinds = { { "Celestial", 80 }, { "Secret", 16 }, { "Ethereal", 3.5 }, { "Blessed", 0.5 } } :: { { any } }, -- what it is, of a hundred
		day = 5, -- this many a day are theirs to keep; after that the last tag pays...
		instead = { minutes = 4, least = 400 }, -- ...so many minutes of what their pets earn
	},

	-- A message from Roblox to a player who's asked for one, this long after they've gone: their pets have
	-- earned all they can. `message`: the notification string's Asset ID (Services/Remind says how to make
	-- it). Without it there's no such button and nothing's ever sent.
	Remind = { message = "", after = 8 * 3600 },

	-- While they're here: now and then, in a quiet moment, what'll be waiting for them if they come back
	-- (client/Controllers/SeeYou). The first this many seconds in, then one every so often; once nothing's
	-- been going on for `quiet`. A cocoon's worth a word with this long still to go.
	SeeYou = { first = 180, every = 480, quiet = 1.5, life = 5, hatching = 600 },

	-- Three of the same pet, in the same finish, become one in the next.
	Fuse = 3,
	-- And this many of one kind of cocoon's pets, handed over, become a cocoon of the next kind up: so the
	-- finest can be worked towards, and not only hoped for.
	Trade = 5,

	-- Awards: things to have done once, counted by the server (Services/Awards) and paid there and then.
	-- Some come with a Roblox badge as well (server/BadgeList). What each of them counts: Shared/Awards.
	Awards = {
		pay = 300, -- seconds of their income
		least = 250, -- but never less than this
		list = {
			{ id = "Won", most = 1, name = "Got One!", line = "Win a cocoon", icon = "Gift" },
			{ id = "Three", most = 3, name = "Three's Company", line = "Find 3 different pets", icon = "Paw" },
			{ id = "Hands", most = 1, name = "Yoink!", line = "Take a cocoon right out of a rival's hands", icon = "Grab" },
			{ id = "Sights", most = 3, name = "Seen the Sights", line = "Play a round in all three arenas", icon = "Lift" },
			{ id = "Bonk", most = 25, name = "Bonk!", line = "Knock out 25 fighters", icon = "Skull" },
			{ id = "Fire", most = 1, name = "Too Hot to Handle", line = "Knock out 3 fighters in a round without going down", icon = "Boost" },
			{ id = "Trade", most = 1, name = "Good Trade", line = "Trade five pets for a better cocoon", icon = "Gift" },
			{ id = "Shiny", most = 1, name = "All That Glitters", line = "Own a golden or starlit pet", icon = "Star" },
			{ id = "Last", most = 1, name = "At the Buzzer", line = "Steal a cocoon in the last 3 seconds, and win it", icon = "Target" },
			{ id = "Fifteen", most = 15, name = "Pet Person", line = "Find 15 different pets", icon = "Paw" },
			{ id = "Row", most = 3, name = "On a Roll", line = "Win a cocoon 3 rounds running", icon = "Crown" },
			{ id = "Week", most = 7, name = "Regular", line = "Come back on 7 different days", icon = "Gift" },
			{ id = "Queen", most = 1, name = "Vespera Who?", line = "Beat Vespera", icon = "Butterfly" },
			{ id = "Star", most = 1, name = "Rising Star", line = "Evolve for the first time", icon = "Star" },
			{ id = "Myth", most = 1, name = "Stuff of Myth", line = "Find a Mythic pet, or anything rarer", icon = "Gem" },
			{ id = "Thief", most = 100, name = "Sticky Fingers", line = "Take 100 cocoons out of rivals' hands", icon = "Grab" },
			{ id = "Hundred", most = 100, name = "Full Nests", line = "Win 100 cocoons", icon = "Crown" },
			{ id = "Clean", most = 1, name = "Not a Scratch", line = "Beat Vespera without going down once", icon = "Butterfly" },
			{ id = "Touch", most = 10, name = "Golden Touch", line = "Get 10 golden pets in your book", icon = "Star" },
			{ id = "Handy", most = 5, name = "Good With Anything", line = "Reach Bronze with 5 weapons", icon = "Mighty" },
			{ id = "Master", most = 1, name = "One With the Bat", line = "Reach Master with any weapon", icon = "Mighty" },
			{ id = "Over", most = 25, name = "Overtime", line = "Finish 25 extra goals", icon = "Target" },
			{ id = "Hidden", most = 1, name = "What Is THAT?", line = "Find a Secret, Ethereal or Blessed pet", icon = "Gem" },
		} :: { { id: string, most: number, name: string, line: string, icon: string } },
	},

	-- Stars: with all four kinds of training at level 10, a player can evolve; at level 20, again; and so
	-- on up to 100. It costs money, and everything their pets earn goes up for good.
	Stars = {
		most = 10,
		every = 10, -- levels of all four kinds, for each star
		price = 100000, -- the first...
		times = 4, -- ...and each after that costs this many times more
		lift = 0.25, -- how much more pets earn for each star
		gift = "Legendary", -- a cocoon with every one
	},

	-- The season's own cocoon, and what winning cocoons while it's on earns
	Season = {
		chance = 0.35, -- of a round having the season's cocoon in it (twice that at the weekend, and all of them on its big day)
		open = 180,
		income = 12,
		goals = { 3, 15, 40 }, -- cocoons won: a season cocoon, its trail or aura, its pet in gold
	},

	-- Trails and auras: only for show, bought with money from the game, kept for good. (Drawn by
	-- client/Views/StyleView.)
	Styles = {
		Mist = { order = 1, kind = "trail", name = "Mist", price = 500, colour = Color3.fromRGB(226, 232, 246), to = Color3.fromRGB(170, 184, 214) },
		Skyline = { order = 2, kind = "trail", name = "Skyline", price = 2000, colour = Color3.fromRGB(120, 196, 255), to = Color3.fromRGB(46, 108, 230) },
		Ember = { order = 3, kind = "trail", name = "Ember", price = 9000, colour = Color3.fromRGB(255, 190, 92), to = Color3.fromRGB(222, 74, 44) },
		Amethyst = { order = 4, kind = "trail", name = "Amethyst", price = 60000, colour = Color3.fromRGB(196, 160, 255), to = Color3.fromRGB(104, 62, 214) },
		Royal = { order = 5, kind = "trail", name = "Royal", price = 500000, colour = Color3.fromRGB(255, 226, 130), to = Color3.fromRGB(214, 146, 28) },
		Motes = { order = 1, kind = "aura", name = "Motes", price = 1200, colour = Color3.fromRGB(236, 240, 255), to = Color3.fromRGB(176, 190, 226) },
		Frost = { order = 2, kind = "aura", name = "Frost", price = 6000, colour = Color3.fromRGB(196, 236, 255), to = Color3.fromRGB(92, 172, 246) },
		Cinders = { order = 3, kind = "aura", name = "Cinders", price = 30000, colour = Color3.fromRGB(255, 178, 84), to = Color3.fromRGB(214, 62, 40) },
		Orbit = { order = 4, kind = "aura", name = "Orbit", price = 200000, colour = Color3.fromRGB(186, 146, 255), to = Color3.fromRGB(110, 72, 220) },
		Crowned = { order = 5, kind = "aura", name = "Crowned", price = 1500000, colour = Color3.fromRGB(255, 214, 96), to = Color3.fromRGB(220, 150, 30) },
		-- Never sold: earned by winning.
		Champion = { order = 6, kind = "trail", name = "Champion", price = 0, won = 100, colour = Color3.fromRGB(255, 246, 214), to = Color3.fromRGB(196, 40, 52) },
		Halo = { order = 6, kind = "aura", name = "Halo", price = 0, won = 250, colour = Color3.fromRGB(255, 250, 232), to = Color3.fromRGB(150, 176, 255) },
		-- Never sold either: for evolving (Stars, above).
		Zenith = { order = 6.5, kind = "trail", name = "Zenith", price = 0, stars = 1, colour = Color3.fromRGB(255, 240, 200), to = Color3.fromRGB(92, 128, 214) },
		Nova = { order = 6.5, kind = "aura", name = "Nova", price = 0, stars = 3, colour = Color3.fromRGB(255, 232, 170), to = Color3.fromRGB(222, 142, 60) },
		-- Vespera's own: from beating her, or her treasury (Vespera, below).
		MonarchWings = { order = 1, kind = "wings", name = "Monarch Wings", price = 0, event = "Vespera", colour = Color3.fromRGB(150, 92, 232), to = Color3.fromRGB(46, 196, 208) },
		VesperaCrown = { order = 1, kind = "crown", name = "Crown of Vespera", price = 0, event = "Vespera", colour = Color3.fromRGB(226, 190, 104), to = Color3.fromRGB(176, 124, 255) },
		-- For Robux, and only for show (Shared/Products). Each season has one too (Shared/SeasonList).
		Velvet = { order = 7, kind = "trail", name = "Velvet", price = 0, premium = true, colour = Color3.fromRGB(240, 128, 160), to = Color3.fromRGB(120, 18, 52) },
		Emerald = { order = 7, kind = "aura", name = "Emerald", price = 0, premium = true, colour = Color3.fromRGB(120, 236, 176), to = Color3.fromRGB(14, 120, 82) },
		-- Only in the Starter Pack: the raccoon himself, and a scarf like his. (`cloth`: the real thing, not light.)
		Scarf = { order = 7.5, kind = "trail", name = "Bandit's Scarf", price = 0, premium = true, cloth = true, colour = Color3.fromRGB(232, 58, 70), to = Color3.fromRGB(120, 22, 40) },
		Bandit = { order = 1, kind = "sidekick", name = "Bandit", price = 0, premium = true, colour = Color3.fromRGB(150, 164, 190), to = Color3.fromRGB(52, 58, 88) },
	} :: { [string]: { order: number, kind: string, name: string, price: number, colour: Color3, to: Color3, won: number?, stars: number?, season: string?, premium: boolean?, event: string?, cloth: boolean? } },

	-- Robux prices follow where a player is (Roblox sees to that). An account that seems to jump
	-- between countries for a better one can't start a new purchase for a while (Services/Risk).
	Risk = {
		window = 24, -- hours looked back over
		countries = 3, -- this many different ones in that time: paused
		hop = 2, -- two different ones within this many hours: the owner's told, no more
		quick = 12, -- this many purchases in ten minutes: the owner's told, no more
		pause = 24, -- for this many hours
	},

	-- How somebody likes to play (Shared/Mind): only guesses, and slow ones.
	Mind = {
		doubt = 3, -- with this much seen, it's gone by half
		most = 14, -- no more than this is ever kept: what they do now counts for more than what they did
		fade = 0.94, -- every time they do something, the rest of what they like fades to this much
		night = 0.88, -- and every day away, all of it does
		straight = 25, -- up again within this many seconds of getting home: they're here to fight
		linger = 150, -- and after this many they had other things to do
		enough = 1.6, -- an idea turned down this often is left alone (closing it is 1, letting it pass half)
		gap = { listen = 3, roam = 2, form = 1.2, old = 1, half = 30, least = 0.75, most = 4 }, -- how long Orin waits between ideas: Mind.gap
		hunt = { knock = 3, held = 0.25, whole = 8, plain = 0.12 }, -- somebody knocked out counts as this many hits, a second of holding one as this much of a hit; with this much of either it was a whole battle's worth; and this far from the middle it's plain which they are
		saves = 0.5, -- what they'd like to save up for: their favourite sort of thing comes first if it's up to this much dearer (Economy.next)
		push = { form = 0.16, fight = 0.08, bold = 0.08, most = 0.1 }, -- how much the computer players go by it
		her = { wait = 5, most = 3, form = 0.38, sure = 9 }, -- Vespera's brought up again this many battles after a no (twice that after two); three, and that's that
	},

	-- Bases and money --------------------------------------------------------------------------
	Economy = {
		ride = 0, -- the elevator to the arena: nobody ever pays to play
		freeRides = 1, -- (and a new player's first never costs anything, whatever that says)
		pay = { round = 15, second = 1, secondsMost = 45, win = 40, best = 10, steal = 15, pets = 30 }, -- for playing, holding, winning, each thing you were best at, and a last-second steal that stuck (`pets`: and for each hundred of that, this many seconds of what their pets earn, so it never stops being worth it)
		training = { first = 34, power = 1.8, times = 1.1 }, -- level n costs first * n ^ power * times ^ n (Economy.trainPrice)
		trainTime = 3, -- a workout
		trainLift = 0.005, -- and every level of any kind makes every pet earn this much more
		setLift = 0.05, -- how much more, for good, for finding every pet of one kind of cocoon; again for every one of them golden, and again starlit
		stampPay = 120, -- seconds of income for a golden or starlit pet that's new to the book
		-- A cocoon at every tenth level, of each kind.
		milestones = { "Rare", "Rare", "Epic", "Epic", "Legendary", "Epic", "Legendary", "Legendary", "Legendary", "Mythic" },
		spaces = 6, -- pets on show to start with
		spacePrices = { 500, 1500, 4500, 14000, 45000, 140000, 420000, 1200000, 3500000, 10000000, 60000000, 400000000, 2500000000, 15000000000 },
		petLevels = 10,
		petStep = 0.25, -- each level adds this share of a pet's plain income
		petUpgrade = 240, -- the first level costs this many seconds of its income, then twice as much each time
		petSell = 120, -- sold for this many seconds of its income
		padMinutes = 60, -- the pad holds this much income while you're here...
		padLeast = 100,
		awayShare = 0.1, -- ...and pets earn this share while you're away,
		awayHours = 8, -- for up to this long
		nests = 10, -- cocoons opening at once (there's a stand for each: Plot.Nests)
		waiting = 30, -- cocoons that can queue for a nest
		petsMost = 300, -- in a collection
		moneyMost = 1e15,
		starter = { rarity = "Common", open = 6, pad = 60 }, -- what a new player's base begins with
		firstPrize = "Rare", -- the cocoon Orin gives them for doing all five of the first things there are to do
		tried = 4, -- fewer swings and grabs than this in a whole battle is standing about: it isn't a loss
		learning = 2, -- a new player's first rounds: plain ones, one fighter fewer, and the way shown
		backWait = 3, -- seconds between two trips straight back to your base
		homeRun = { 20, 28 }, -- walking speed on the island, at speed level 0 and at the top
	},

	-- The first few minutes (Shared/First) --------------------------------------------------------
	First = {
		-- The practice fight: the raccoon's back, with Orin's present over his head (Controllers/Practice).
		hits = 3, -- it takes this many to make him drop it
		hold = 5, -- and then this many seconds of holding on to it
		least = 6, -- nobody has done all that sooner than this,
		most = 240, -- and whatever may have gone wrong with it, it's over after this long
		-- Not everybody reads, or cares. So it never hangs on any one press of a button:
		tires = 20, -- he can't be caught, or nobody's trying? After this long he drops it by himself,
		beside = 2, -- standing by it for this long is picking it up,
		enough = 40, -- and after this long altogether he gives in, and PLAY's back
		passed = 45, -- PLAY's been there this long and they won't: they're shown the rest of the island instead
		nudges = { 25, 80 }, -- (Orin says something about it after this long, twice, and then he leaves it)
		ripens = { 12, 0.8 }, -- home from their first battle, the first cocoon they've won opens by itself after this long; and from any after it, this
		scoop = {
			to = 5, -- in this many battles, whoever hasn't managed to pick one up
			after = 12, -- by this many seconds into it
			beside = 0.25, -- has it by standing there, or running past, for this long,
			calm = 1.5, -- unless they were hitting somebody only just now
		},
		shut = 40, -- the battles open by themselves after this many seconds, raccoon or no raccoon
		-- What there is to press at home, and how many battles they've been in before it turns up: a few
		-- things at a time, and everything there is by the third. (Not in here: it was always there. Codes, for
		-- one: some people come for a code and nothing else, and they've to find it at once.)
		shows = { Goals = 1, Weapons = 1, Abilities = 1, Style = 2, Phone = 2, Runaway = 3, Season = 3, Vespera = 3, Friends = 3 } :: { [string]: number },
		-- Up to this many battles, the arrows to what's next are there without asking for them. The guide is two
		-- battles long, and then the island's theirs to do as they like with.
		led = 1,
		ripe = 1, -- back from this many battles, everything in their nests is ready to open: what they won, there and then
		-- Help in the battles themselves (Shared/Coach).
		shown = 1, -- in this many of them, each thing's said the first time it comes up
		told = 5, -- after this many nobody tells them how it's played: only what's news
		stuck = 8, -- and somebody who hasn't won one is still helped when they're stuck, up to this many
		-- How easy the computer players go on them, battle by battle: 1 is leaving them quite alone, which is
		-- dull. Enough here that they're after a new player from the first, and he's only just quick enough.
		ease = { 0.5, 0.46, 0.42, 0.34, 0.24, 0.12 },
		-- And in the very first there's somebody with his eye on them (Server/Rival).
		rival = {
			first = 4, -- once they've held one for this many seconds, somebody comes running for it,
			fright = 9, -- and keeps at it for this long;
			at = 60, -- with this much of the round left it's the thief's turn, and he doesn't give up;
			patience = 9, -- still not got it after this long, he brings a friend,
			stop = 26, -- but not once there's only this much left
			gloat = 1.3, -- whoever got it off them stops to laugh about it for this long,
			chase = 22, -- and is theirs to deal with for this long: he only runs,
			blows = 3, -- and drops it when he's been hit this often
			rage = 5, -- and to catch him with, they've faster feet for this many seconds
		},
		-- From the second battle to the fifth they come all at once, one time in each: he's told his friends.
		gang = {
			to = 5, -- the last battle there is one in
			first = 4, -- once they've held one for this many seconds,
			at = 66, -- and there's this much of the round left,
			stop = 24, -- but not once there's only this much,
			most = { 1, 2, 2, 3 }, -- everybody with nothing in his hands goes for them, up to this many (by battle),
			long = 7, -- for this long. (Their Boost is ready the moment it begins: it's a race.)
			pay = 20, -- And whoever still has it after that is paid for it.
		},
		-- In the same battles, somebody who hasn't had one in their hands at all sees one of the others trip.
		fumble = {
			after = 26, -- seconds with nothing, and he comes running past them with his,
			near = 7, -- trips this close to them,
			long = 9, -- or wherever he's got to after this long
			most = 2, -- times in a battle
			stop = 22, -- and not once there's only this much left
			spare = 9, -- the others leave it alone for this long
		},
		-- And from then on it goes by how good the others are (worst, middling, best): how many times in a battle
		-- they get together, and how many of them. When, nobody can tell; and now and then it's one by himself.
		pack = { times = { 0.4, 1.1, 2.6 }, most = { 1.5, 2.2, 3.6 }, at = { 74, 40 }, apart = 13, alone = 0.3 },
		-- And in all but the very first: nobody stands about with a cocoon in peace. Not hit for `after` seconds (by how
		-- good the others are, as above) with it in their hands, and somebody comes for it, for `long`.
		peace = { after = { 9, 7, 5 }, long = 9, stop = 4 },
	},

	-- Vespera, the Hollow Monarch: the boss behind the great gate ---------------------------------
	Vespera = {
		on = true, -- (false: no gate, no boss, nothing about her anywhere)
		-- When. Every day at `opens` o'clock in New York, for `hours`. (Shared/Eastern keeps the clock.)
		opens = 3,
		hours = 20,
		soon = 300, -- everyone is told this long before
		-- Who, and what it costs.
		cost = 500, -- money from the game, never Robux: taken by the server as you go in
		most = 8, -- in one battle (a server holds eight)
		gather = 30, -- the group waits this long for others
		ready = 4, -- ...or this long, once everyone in it is ready
		late = 1, -- joining a battle that's on is possible until the end of this phase
		-- The battle.
		health = { first = 2600, each = 2500 }, -- hers: for one, and for each one more
		softer = { 0.6, 0.95, 1.08, 1.2 }, -- how hard she hits one, two, three, and four or more
		-- Each battle somebody has lost since they last won takes this much off that, up to `most`. (A group
		-- gets what its luckiest has.)
		mercy = { each = 0.15, most = 0.45 },
		edges = { 0.66, 0.33 }, -- where the second and third phases begin
		last = 0.08, -- and her last stand
		near = 0.12, -- this close to it, no more moonblooms before it
		limit = 720, -- seconds, then night takes the Domain back
		enter = 7.4, -- seconds of her coming in,
		film = 5.4, -- the first of them a film (people who have seen it can skip it)
		turn = 3.8, -- and of her changing, between one phase and the next
		results = 16,
		-- The fallen: how many times you can get up by yourself, how long that takes, and how long it
		-- takes a friend standing over you (which costs you nothing).
		lives = 3,
		back = 9,
		alone = 5, -- ...or this long with nobody there to wait for
		rescue = 2.2,
		reach = 8,
		regen = 0.3, -- health comes back this much as fast as in the arena
		nectar = 24, -- health in a drop left by a moth
		-- What she does. `warn`: how long it shows before it lands. The second number is for phase two,
		-- the third for phase three.
		rest = { 2.3, 1.7, 1.3 },
		glide = { 11, 13, 16 },
		attacks = {
			-- (For whoever stands beside her longer than `near`, and not again for `rest`.)
			Slash = { warn = { 0.95, 0.9, 0.85 }, damage = 22, reach = 14, push = 12, near = 3.4, rest = { 19, 16, 14 } },
			Petals = { warn = { 1.6, 1.4, 1.25 }, damage = 18, reach = 6.5, waves = { 2, 3, 3 } },
			Gust = { warn = { 1.6, 1.4, 1.3 }, damage = 15, reach = 52, angle = 36, push = 24, waves = { 1, 2, 2 } },
			Ring = { warn = { 1.3, 1.2, 1.1 }, damage = 16, speed = 30, waves = { 1, 2, 3 }, every = 1.35 },
			Brood = { warn = { 1, 1, 1 }, damage = 7, health = 16, run = 12.5, most = 8 },
			Beams = { warn = { 1.7, 1.6, 1.5 }, damage = 12, wide = 4, turn = 0.5, time = 5.5, beams = { 2, 2, 3 } },
			Mark = { warn = { 4.2, 4.2, 3.8 }, damage = 26, reach = 9, most = 70 },
			Thorns = { warn = { 2.4, 2.4, 2.2 }, damage = 8, time = 9, angle = 58 },
			Dive = { warn = { 1.25, 1.25, 1.15 }, damage = 22, wide = 12, push = 14, waves = { 2, 2, 3 } },
			Storm = { warn = { 1.4, 1.4, 1.25 }, damage = 16, reach = 5.6, waves = { 5, 5, 7 }, every = 0.85 },
			Blooms = { time = 24, charge = 2.4, reach = 7.5, damage = 40 },
			-- Somebody's light, taken and thrown back at them. A swing as it lands sends it to her; she returns it
			-- (`again`: how long that shows), and after `answers` of them it's her it hits: `blow` of her health,
			-- and her guard. A swing counts from `early` before it lands until `late` after. From phase `strict`
			-- on, one within `soon` of it but too early has missed its chance.
			Light = { warn = { 2.4, 2.2, 2.0 }, damage = 20, reach = 9, answers = { 1, 2, 3 }, again = { 1.5, 1.4, 1.25 }, back = 0.6, early = 0.42, late = 0.25, soon = 1, strict = 2, blow = 0.03 },
			Eclipse = { time = 28, charge = 2.4, reach = 7.5, damage = 50, heals = 0.07 },
			-- The last of it: all the light she has. The same as Light, but she throws it until it's answered, and
			-- waits a little longer for a swing (`kinder`) each time it wasn't. `answers`: alone, and together.
			Last = { warn = 2.3, damage = 14, answers = { 2, 3 }, again = 1.4, rest = 1.3, kinder = 0.12 },
		},
		open = 2, -- times the damage while her guard is down
		down = 3.4, -- seconds of that after a big attack
		stun = 6.5, -- and after the blooms are lit
		-- What it's worth. Once a day (her day, from one opening to the next) for certain:
		reward = {
			cocoon = "Dusk", -- her own cocoon: the Monarch Butterfly comes from it
			open = 240, -- it takes this long to hatch
			income = 25, -- and a plain pet from it earns this much a second
			dust = 10, -- moondust, for her treasury
			money = { least = 1500, minutes = 8 }, -- this many minutes of what your pets earn, or the least
		},
		-- ...and, as a bonus with it, a chance out of a hundred of each of these:
		bonus = { MonarchWings = 6, VesperaCrown = 3 } :: { [string]: number },
		again = { dust = 1, most = 5, share = 0.25 }, -- each win after that, the same day
		tried = { 0.2, 0.5, 0.8 }, -- a battle lost: this share of the entry back, by how far you got
		lift = 0.1, -- a Monarch Butterfly on show: every pet earns this much more (once, however many)
		part = 0.2, -- of a fair share: do at least this much of the work, or there's no reward
		-- What moondust buys, so nobody has to be lucky.
		treasury = {
			{ dust = 60, style = "MonarchWings" },
			{ dust = 90, style = "VesperaCrown" },
			{ dust = 120, pet = "monarch" },
		} :: { { dust: number, style: string?, pet: string? } },
		-- The owner's: the longest the gate can be held open by hand (minutes), and what a battle can be.
		forcedMost = 360,
		levels = {
			Gentle = { order = 1, health = 0.6, damage = 0.6 },
			Normal = { order = 2, health = 1, damage = 1 },
			Hard = { order = 3, health = 1.5, damage = 1.35 },
		} :: { [string]: { order: number, health: number, damage: number } },
	},

	-- Server checks on how fast a player can really move ----------------------------------------
	Movement = {
		window = 2, -- looked at over this long
		allowance = 1.25, -- times their real speed
		slack = 16, -- and this many studs, for lag and falls
		shut = 1.5, -- someone caught moving too fast can't grab for this long
		quiet = 0.6, -- after the game moves someone, before it looks where they are
		late = 2, -- and for this long, still being where they were is a slow connection, not running
		fresh = 2, -- and after they get a new body
		airMost = 2.2, -- longer than any jump or fall lasts
		strikes = 3, -- caught this many times...
		memory = 15, -- ...in this long: they're put back where they really were
		lost = 1, -- a holder whose body has vanished lets go after this long
		presses = 14, -- button presses a second the server listens to
	},
}

Config.Rarities.Dusk = { order = 4.6, chance = 0, open = Config.Vespera.reward.open, income = Config.Vespera.reward.income, show = 2, event = "Vespera" }
for _, s in SeasonList do
	Config.Rarities[s.cocoon] = { order = 4.5, chance = 0, open = Config.Season.open, income = Config.Season.income, show = 2, season = s.id }
	Config.Styles[s.style] = { order = 0, kind = s.kind, name = s.style, price = 0, colour = s.glow, to = s.colour, season = s.id }
	-- (And its own for Robux: whichever of the two the earned one isn't.)
	Config.Styles[s.extra] = { order = 8, kind = if s.kind == "trail" then "aura" else "trail", name = s.extra, price = 0, colour = s.glow, to = s.colour, season = s.id, premium = true }
end

-- SIZES AND LUCK -----------------------------------------------------------------------------------
-- How big a pet comes out of its cocoon, and nothing else: which pet it is, and whether it's golden, have odds of
-- their own. `chance`: how likely a size is with no luck at all, before a single gate. Real ones, and never used by
-- themselves: every cocoon goes through a gate at least. `worth`: times what the pet earns. `scale`: times as big, as a
-- giant; at home it's only some of that (Luck.home), or nobody else would fit on the stands. `show`: how much of a
-- fuss is made of it (as in Rarities). `stays`: too fine to be traded up by mistake.
Config.Sizes = {
	Big = { order = 1, chance = 1 / 1_000, worth = 1.2, scale = 1.15, show = 0, colour = Color3.fromRGB(226, 234, 250) },
	Huge = { order = 2, chance = 1 / 30_000, worth = 1.6, scale = 1.35, show = 1, colour = Color3.fromRGB(255, 218, 80) },
	Massive = { order = 3, chance = 1 / 1_000_000, worth = 3, scale = 1.65, show = 2, stays = true, colour = Color3.fromRGB(255, 150, 54) },
	Colossal = { order = 4, chance = 1 / 50_000_000, worth = 7, scale = 2.1, show = 3, stays = true, colour = Color3.fromRGB(255, 96, 96) },
	Titanic = { order = 5, chance = 1 / 10_000_000_000, worth = 20, scale = 2.75, show = 4, stays = true, colour = Color3.fromRGB(214, 124, 255) },
} :: { [string]: { order: number, chance: number, worth: number, scale: number, show: number, stays: boolean?, colour: Color3 } }
-- On its way up a cocoon goes through luck gates, and each makes every one of those chances `each` times as likely:
-- x9, x81, x729... `gates`: how many each kind is sure of, and how likely each one more is after that, up to `most`.
-- (A finer kind never has less to hope for, and all of it together lifts what an average pet earns by about a sixth:
-- tests/luck.luau holds both to it. `other`: a season's cocoon, or Vespera's.) The numbers on the screen are these
-- numbers, multiplied. A Luck Booster for Robux (Shared/Products) multiplies them once more, for one cocoon. `hold`: how
-- many of each somebody can have put by.
Config.Luck = {
	each = 9,
	most = 8,
	home = 0.26,
	hold = 20,
	gates = {
		Common = { sure = 1, more = 0.2 },
		Uncommon = { sure = 1, more = 0.25 },
		Rare = { sure = 2, more = 0.21 },
		Epic = { sure = 2, more = 0.24 },
		Legendary = { sure = 2, more = 0.27 },
		Mythic = { sure = 2, more = 0.3 },
		Celestial = { sure = 3, more = 0.24 },
		Secret = { sure = 3, more = 0.28 },
		Ethereal = { sure = 4, more = 0.25 },
		Blessed = { sure = 5, more = 0.3 },
	} :: { [string]: { sure: number, more: number } },
	other = { sure = 2, more = 0.25 },
}
---------------------------------------------------------------------------------------------------

return Config
