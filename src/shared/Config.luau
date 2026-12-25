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
}

local SeasonList = require(script.Parent.SeasonList)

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

	-- Abilities: two at a time, each on its own clock. None of them wins a round alone. `time` is how
	-- long it lasts, `icon` its picture (Shared/Models/Icon).
	Slots = 2,
	Abilities = {
		Dash = { order = 1, name = "Dash", line = "Leap forward. Shorter while you're carrying.", price = 300, cooldown = 12, reach = 20, carry = 11, icon = "Dash" },
		Repel = { order = 2, name = "Repel Burst", line = "Throws everyone near you back.", price = 900, cooldown = 22, reach = 14, push = 15, damage = 5, grip = 22, icon = "Repel" },
		Magnet = { order = 3, name = "Cocoon Magnet", line = "Pulls a free cocoon straight to you.", price = 1800, cooldown = 20, reach = 30, icon = "Magnet" },
		Wind = { order = 4, name = "Second Wind", line = "Gives back health, and some grip.", price = 3000, cooldown = 26, health = 50, share = 0.25, icon = "Heal" },
		Shield = { order = 5, name = "Bubble Shield", line = "Soaks up the next two hits.", price = 5500, cooldown = 28, time = 4, hits = 2, icon = "Shield" },
		Decoy = { order = 6, name = "Decoy", line = "A copy runs on while you fade from sight.", price = 9000, cooldown = 26, time = 3, icon = "Decoy" },
		Grip = { order = 7, name = "Iron Grip", line = "Hits loosen your hold half as much.", price = 14000, cooldown = 28, time = 4, share = 0.5, icon = "Grip" },
		Helper = { order = 8, name = "Helper Bot", line = "A little robot fights beside you.", price = 25000, cooldown = 34, time = 9, reach = 26, damage = 4, grip = 9, every = 1.1, run = 21, icon = "Helper" },
	} :: { [string]: Ability },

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
	-- pet from it earns a second, `show` how much of a fuss is made of it (0 none, 4 the most).
	-- (Each season's own cocoon is added at the end of this file.)
	Rarities = {
		Common = { order = 1, chance = 58.83, open = 20, income = 1, show = 0 },
		Uncommon = { order = 2, chance = 27, open = 45, income = 2.5, show = 0 },
		Rare = { order = 3, chance = 10, open = 120, income = 6, show = 0 },
		Epic = { order = 4, chance = 3, open = 300, income = 15, show = 1 },
		Legendary = { order = 5, chance = 1, open = 600, income = 36, show = 2 },
		Mythic = { order = 6, chance = 0.15, open = 1200, income = 90, show = 3 },
		Celestial = { order = 7, chance = 0.02, open = 1800, income = 250, show = 4 },
	} :: { [string]: { order: number, chance: number, open: number, income: number, show: number, season: string? } },

	-- Finishes: now and then a pet hatches in one. `chance` is out of a hundred, for every cocoon;
	-- `worth` is times what the pet would earn.
	Finishes = {
		Gold = { order = 1, chance = 5, worth = 2, name = "Golden" },
		Starlit = { order = 2, chance = 0.5, worth = 5, name = "Starlit" },
	} :: { [string]: { order: number, chance: number, worth: number, name: string } },

	-- Whose game this is: they have the owner's panel, and a crown over their head. (So does whoever
	-- owns the experience on Roblox.) It goes by the UserId: a name can be taken by someone else.
	Owner = { userId = 11988396018, name = "Tyler" },

	-- Friends on Roblox, on the same server: each one's pets earn this much more.
	Friends = {
		first = 0.2,
		each = 0.1, -- for each one after that
		most = 0.5,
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
		Ember = { order = 3, kind = "trail", name = "Ember", price = 7500, colour = Color3.fromRGB(255, 190, 92), to = Color3.fromRGB(222, 74, 44) },
		Amethyst = { order = 4, kind = "trail", name = "Amethyst", price = 25000, colour = Color3.fromRGB(196, 160, 255), to = Color3.fromRGB(104, 62, 214) },
		Royal = { order = 5, kind = "trail", name = "Royal", price = 90000, colour = Color3.fromRGB(255, 226, 130), to = Color3.fromRGB(214, 146, 28) },
		Motes = { order = 1, kind = "aura", name = "Motes", price = 1200, colour = Color3.fromRGB(236, 240, 255), to = Color3.fromRGB(176, 190, 226) },
		Frost = { order = 2, kind = "aura", name = "Frost", price = 5000, colour = Color3.fromRGB(196, 236, 255), to = Color3.fromRGB(92, 172, 246) },
		Cinders = { order = 3, kind = "aura", name = "Cinders", price = 16000, colour = Color3.fromRGB(255, 178, 84), to = Color3.fromRGB(214, 62, 40) },
		Orbit = { order = 4, kind = "aura", name = "Orbit", price = 50000, colour = Color3.fromRGB(186, 146, 255), to = Color3.fromRGB(110, 72, 220) },
		Crowned = { order = 5, kind = "aura", name = "Crowned", price = 180000, colour = Color3.fromRGB(255, 214, 96), to = Color3.fromRGB(220, 150, 30) },
		-- Never sold: earned by winning.
		Champion = { order = 6, kind = "trail", name = "Champion", price = 0, won = 100, colour = Color3.fromRGB(255, 246, 214), to = Color3.fromRGB(196, 40, 52) },
		Halo = { order = 6, kind = "aura", name = "Halo", price = 0, won = 250, colour = Color3.fromRGB(255, 250, 232), to = Color3.fromRGB(150, 176, 255) },
		-- For Robux, and only for show. To put one on sale: make a developer product for it on
		-- create.roblox.com (your experience > Monetization), and put its number here as `product`.
		-- Roblox decides what each player pays and shows it; at 0, nobody sees it at all.
		Velvet = { order = 7, kind = "trail", name = "Velvet", price = 0, product = 0, colour = Color3.fromRGB(240, 128, 160), to = Color3.fromRGB(120, 18, 52) },
		Emerald = { order = 7, kind = "aura", name = "Emerald", price = 0, product = 0, colour = Color3.fromRGB(120, 236, 176), to = Color3.fromRGB(14, 120, 82) },
	} :: { [string]: { order: number, kind: string, name: string, price: number, colour: Color3, to: Color3, won: number?, season: string?, product: number? } },

	-- Robux prices follow where a player is (Roblox sees to that). An account that seems to jump
	-- between countries for a better one can't start a new purchase for a while (Services/Risk).
	Risk = {
		window = 24, -- hours looked back over
		countries = 3, -- this many different ones in that time: paused
		hop = 2, -- two different ones within this many hours: the owner's told, no more
		quick = 8, -- this many purchases in ten minutes: paused
		pause = 24, -- for this many hours
	},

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
		petsMost = 200, -- in a collection
		moneyMost = 1e15,
		starter = { rarity = "Common", open = 10, pad = 60 }, -- what a new player's base begins with
		homeRun = { 20, 28 }, -- walking speed on the island, at speed level 0 and at the top
	},

	-- Server checks on how fast a player can really move ----------------------------------------
	Movement = {
		window = 2, -- looked at over this long
		allowance = 1.25, -- times their real speed
		slack = 16, -- and this many studs, for lag and falls
		shut = 1.5, -- someone caught moving too fast can't grab for this long
		quiet = 0.6, -- after the game moves someone, before it looks where they are
		airMost = 2.2, -- longer than any jump or fall lasts
		strikes = 3, -- caught this many times...
		memory = 15, -- ...in this long: they're put back where they really were
		lost = 1, -- a holder whose body has vanished lets go after this long
		presses = 14, -- button presses a second the server listens to
	},
}

for _, s in SeasonList do
	Config.Rarities[s.cocoon] = { order = 4.5, chance = 0, open = Config.Season.open, income = Config.Season.income, show = 2, season = s.id }
	Config.Styles[s.style] = { order = 0, kind = s.kind, name = s.style, price = 0, colour = s.glow, to = s.colour, season = s.id }
end

return Config
