--!strict
-- Every number the fight uses, in one place. Change them here; no logic lives in this file.
-- Studs, seconds and studs a second throughout.

local Config = {
	-- The round -----------------------------------------------------------------------------
	Round = {
		breakTime = 8, -- between rounds
		breakTimeAlone = 5, -- the same, when one player is on their own
		lookTime = 8, -- everyone can move and see the objects, nobody can grab
		fightTime = 90,
		finalTime = 10, -- the countdown, with every holder marked
		resultsTime = 6,
		most = 8, -- fighters in a round
		least = 6, -- computer players fill the round to this many
		joinIn = 20, -- someone arriving with more than this left takes a computer player's place at once
		objectsPerFighter = 0.625, -- 6 fighters: 4 objects. 8 fighters: 5
	},

	-- Taking and keeping an object ------------------------------------------------------------
	Contest = {
		grabReach = 9, -- from the fighter's middle to the object
		hitReach = 9,
		hitCone = 0.2, -- how far in front a hit counts: 1 is dead ahead, 0 is level with you
		hitCooldown = 0.7,
		secure = 1.5, -- after a grab, hits don't count for this long
		lockout = 2, -- after losing an object, you can't pick that one up for this long
		regenWait = 3, -- this long without being hit and grip starts to come back
		regen = 20, -- grip a second
		settleEvery = 10, -- hold on this long and your grip tightens...
		settleBy = 0.15, -- ...by this share of itself, each time
		settleMost = 0.45, -- ...up to this much more
		shoveCooldown = 6,
		shoveReach = 9,
		hitPush = 3, -- a hit on someone with empty hands only moves them this far
	},

	-- What each attribute is worth at level 0 and at the top level ------------------------------
	TopLevel = 10,
	Attributes = {
		speed = { run = { 16, 17.6 } },
		strength = { carry = { 0.72, 0.76 }, shove = { 8, 10 } },
		power = { hit = { 20, 25 } },
		grip = { grip = { 100, 125 }, grab = { 0.6, 0.45 } },
	},

	-- Phase 0 only: the training level every fighter plays at (0 to 10). Training itself is Phase 2.
	TestLevel = { speed = 0, strength = 0, power = 0, grip = 0 },

	-- Computer players ------------------------------------------------------------------------
	Bots = {
		react = { 0.3, 0.7 }, -- how long they take to act on what they see
		rethink = { 1.4, 3.2 }, -- how often they reconsider who or what to chase
		crowd = 26, -- each rival already after an object makes it look this many studs further away
		fleeFrom = 42, -- a holder starts running when a chaser is this close
		lateJoin = 22, -- the patient kind only goes for held objects with this many seconds left
		names = { "Bot 1", "Bot 2", "Bot 3", "Bot 4", "Bot 5", "Bot 6", "Bot 7" },
	},

	-- Rarities. The names and colours are placeholders until there's a theme.
	Rarities = {
		Common = { order = 1, chance = 62, colour = { 190, 195, 204 } },
		Uncommon = { order = 2, chance = 28, colour = { 112, 206, 132 } },
		Rare = { order = 3, chance = 9, colour = { 92, 164, 255 } },
		Epic = { order = 4, chance = 1, colour = { 190, 124, 255 } },
	} :: { [string]: { order: number, chance: number, colour: { number } } },

	-- Server checks on how fast a player can really move ----------------------------------------
	Movement = {
		window = 2, -- looked at over this long
		allowance = 1.25, -- times their real speed
		slack = 16, -- and this many studs, for lag and falls
		shut = 1.5, -- someone caught moving too fast can't grab for this long
		presses = 12, -- button presses a second the server listens to
	},
}

return Config
