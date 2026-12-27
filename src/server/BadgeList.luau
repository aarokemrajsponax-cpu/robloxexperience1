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
	-- These go with five of the game's own awards (Shared/Awards), and wait for their numbers.
	-- "At the Buzzer"  badge-buzzer.png
	{ id = "Buzzer", badge = 0, done = function(save)
		return save.awards.Last == true
	end },
	-- "All That Glitters"  badge-shiny.png
	{ id = "Shiny", badge = 0, done = function(save)
		return save.awards.Shiny == true
	end },
	-- "Pet Person"  badge-pets.png
	{ id = "Pets", badge = 0, done = function(save)
		return save.awards.Fifteen == true
	end },
	-- "Rising Star"  badge-star.png
	{ id = "Star", badge = 0, done = function(save)
		return save.awards.Star == true
	end },
	-- "What Is THAT?"  badge-secret.png
	{ id = "Secret", badge = 0, done = function(save)
		return save.awards.Hidden == true
	end },
}

return LIST
