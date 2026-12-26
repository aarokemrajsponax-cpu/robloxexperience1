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
	-- "You Made It!"  badge-welcome.png
	{ id = "Welcome", badge = 0, done = function(_save)
		return true
	end },
	-- "New Best Friend"  badge-first-pet.png
	{ id = "FirstPet", badge = 0, done = function(save)
		return save.opened >= 1
	end },
	-- "First Rumble"  badge-first-battle.png
	{ id = "FirstBattle", badge = 0, done = function(save)
		return save.rides >= 1
	end },
}

return LIST
