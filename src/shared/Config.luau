--!strict
-- Every number the game runs on, in one place. Change them here; no logic lives in this file.
-- Studs, seconds and studs a second throughout.

local Config = {
	-- The round -----------------------------------------------------------------------------
	Round = {
		breakTime = 8,
		breakTimeAlone = 3, -- nobody left to wait for
		lookTime = 6, -- everyone can move and see the cocoons, nobody can grab
		fightTime = 90,
		finalTime = 10, -- the countdown, with every holder marked
		resultsTime = 6,
		most = 8, -- fighters in a round
		least = 6, -- computer players fill the round to this many
		joinIn = 20, -- someone arriving with more than this left takes a computer player's place at once
		cocoonsPerFighter = 0.625, -- 6 fighters: 4 cocoons. 8 fighters: 5
	},

	-- Taking and keeping a cocoon --------------------------------------------------------------
	Contest = {
		grabReach = 9, -- from the fighter's middle to the cocoon
		secure = 1.5, -- after a grab, hits don't loosen your grip for this long
		lockout = 2, -- after losing a cocoon, you can't pick that one up for this long
		regenWait = 3, -- this long without being hit and grip starts to come back
		regen = 20, -- grip a second
		settleEvery = 10, -- hold on this long and your grip tightens...
		settleBy = 0.25, -- ...by this share of itself, each time
		settleMost = 1, -- ...up to this much more
		shoveCooldown = 6,
		shoveReach = 9,
		early = 0.12, -- a swing this much too soon still counts (connections stutter)
		height = 9, -- how far above or below a hit still lands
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
		time = 2.5,
		run = 1.45, -- times your speed with empty hands
		carry = 1.18, -- and while holding: less, so a holder can still be caught
	},

	-- What each attribute is worth at level 0 and at the top level ------------------------------
	TopLevel = 10,
	Attributes = {
		speed = { run = { 16, 17.6 } },
		strength = { carry = { 0.72, 0.76 }, shove = { 8, 10 } },
		power = { hit = { 1, 1.25 } }, -- times what a weapon does
		grip = { grip = { 100, 125 }, grab = { 0.6, 0.45 } },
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
			damage = 6,
			grip = 12,
			cooldown = 0.42,
			reach = 8,
			cone = 0.25,
			knock = 2.5,
			targets = 1,
		},
		Slap = {
			order = 3,
			name = "Mega Slap",
			line = "Slow. Sends a whole crowd flying.",
			price = 2500,
			damage = 9,
			grip = 21,
			cooldown = 1.05,
			reach = 10,
			cone = -0.15,
			knock = 15,
			targets = 3,
		},
		Glove = {
			order = 4,
			name = "Spring Glove",
			line = "Punches from far away.",
			price = 8000,
			damage = 9,
			grip = 21,
			cooldown = 0.95,
			reach = 16,
			cone = 0.75,
			knock = 9,
			targets = 1,
		},
		Pan = {
			order = 5,
			name = "Pancake Pan",
			line = "One huge bonk.",
			price = 20000,
			damage = 18,
			grip = 35,
			cooldown = 1.3,
			reach = 8.5,
			cone = 0.2,
			knock = 8,
			targets = 1,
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
			reach: number,
			cone: number,
			knock: number,
			targets: number,
		},
	},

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

	-- Computer players ------------------------------------------------------------------------
	Bots = {
		react = { 0.3, 0.7 }, -- how long they take to act on what they see
		rethink = { 1.4, 3.2 }, -- how often they reconsider who or what to chase
		crowd = 26, -- each rival already after a cocoon makes it look this many studs further away
		fleeFrom = 42, -- a holder starts running when a chaser is this close
		lateJoin = 22, -- the patient kind only goes for held cocoons with this many seconds left
		names = { "Bot Pip", "Bot Mo", "Bot Zuzu", "Bot Taz", "Bot Fig", "Bot Lulu", "Bot Oz" },
	},

	-- Rarities: what a cocoon is worth. `open` is how long it takes to hatch, `income` what a plain
	-- pet from it earns a second.
	Rarities = {
		Common = { order = 1, chance = 60, open = 20, income = 1 },
		Uncommon = { order = 2, chance = 27, open = 45, income = 2.5 },
		Rare = { order = 3, chance = 10, open = 120, income = 6 },
		Epic = { order = 4, chance = 2.6, open = 300, income = 15 },
		Legendary = { order = 5, chance = 0.38, open = 600, income = 40 },
		Mythic = { order = 6, chance = 0.02, open = 1200, income = 100 },
	} :: { [string]: { order: number, chance: number, open: number, income: number } },

	-- Bases and money --------------------------------------------------------------------------
	Economy = {
		ride = 50, -- the elevator to the arena
		freeRides = 1, -- a new player's first
		pay = { round = 15, second = 1, secondsMost = 45, win = 40 }, -- for playing, holding, winning
		training = { 50, 150, 400, 1000, 2600, 6500, 16000, 40000, 100000, 250000 }, -- each level
		trainTime = 5, -- a workout
		spaces = 6, -- pets on show to start with
		spacePrices = { 500, 1500, 4000, 10000, 25000, 60000, 150000, 350000, 800000, 2000000 },
		petLevels = 5,
		petStep = 0.25, -- each level adds this share of a pet's plain income
		petUpgrade = 240, -- the first level costs this many seconds of its income, then twice as much each time
		petSell = 120, -- sold for this many seconds of its income
		padMinutes = 60, -- the pad holds this much income while you're here...
		padLeast = 100,
		awayShare = 0.25, -- ...and pets earn this share while you're away,
		awayHours = 8, -- for up to this long
		nests = 4, -- cocoons opening at once
		waiting = 30, -- cocoons that can queue for a nest
		starter = { rarity = "Common", open = 10, pad = 60 }, -- what a new player's base begins with
		homeRun = { 20, 28 }, -- walking speed on the island, at speed level 0 and at the top
	},

	-- Server checks on how fast a player can really move ----------------------------------------
	Movement = {
		window = 2, -- looked at over this long
		allowance = 1.25, -- times their real speed
		slack = 16, -- and this many studs, for lag and falls
		shut = 1.5, -- someone caught moving too fast can't grab for this long
		presses = 14, -- button presses a second the server listens to
	},
}

return Config
