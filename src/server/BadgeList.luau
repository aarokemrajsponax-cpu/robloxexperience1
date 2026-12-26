--!strict
-- The badges, and the only file to change to turn one on:
--
--   1. On create.roblox.com open the experience, then Engagement, then Badges, and make one for each
--      line below (its name, words and picture are there too: the pictures are in tools/art/publish).
--   2. On the badge, the three dots, Copy Asset ID. Put that number here as its `badge`, and publish.
--
-- At 0 a badge isn't given to anybody. Once it's on, anyone who's already done it gets it the next time
-- they join. `done` reads a player's save.

export type Badge = { id: string, badge: number, done: (save: any) -> boolean }

local LIST: { Badge } = {
	-- "Welcome!"  badge-welcome.png
	{ id = "Welcome", badge = 1181911275972989, done = function(_save)
		return true
	end },
	-- "First Pet"  badge-first-pet.png
	{ id = "FirstPet", badge = 1123467532666642, done = function(save)
		return save.opened >= 1
	end },
	-- "First Rumble"  badge-first-battle.png
	{ id = "FirstBattle", badge = 925704233398013, done = function(save)
		return save.rides >= 1
	end },
	-- "Vespera Who?"  badge-vespera.png
	{ id = "Vespera", badge = 3168383747057682, done = function(save)
		return save.vespera.wins >= 1
	end },
}

return LIST
