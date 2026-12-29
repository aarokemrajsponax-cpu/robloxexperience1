--!strict
-- The awards: what each of them counts, read from a player's save. Which there are, and what they pay:
-- Config.Awards. The server gives them (Services/Awards); the screen shows how far along each one is.

local Config = require(script.Parent.Config)
local Mastery = require(script.Parent.Mastery)
local Pets = require(script.Parent.Pets)

local Awards = {}

export type Award = { id: string, most: number, name: string, line: string, icon: string }

Awards.list = Config.Awards.list :: { Award }
Awards.byId = {} :: { [string]: Award }
for _, a in Awards.list do
	Awards.byId[a.id] = a
end

-- What a save counts for them (`counts`): cocoons taken out of a rival's hands, ones stolen at the very
-- end and kept, fighters knocked out, five pets traded, rounds in each arena, and rounds won one after
-- another: how many now, and the most there have been.
Awards.COUNTS = { Snatch = true, LastSteal = true, Outs = true, Fire = true, Trade = true, Garden = true, Observatory = true, Oasis = true, Row = true, Rows = true }

local function found(save: any, order: number?): number
	local n = 0
	for id in save.found do
		local p = Pets.byId[id]
		local r = p and Config.Rarities[p.rarity]
		if r and (not order or (r.order >= order and not r.season and not r.event)) then
			n += 1
		end
	end
	return n
end

local COUNT: { [string]: (save: any, counts: { [string]: number }) -> number } = {
	Won = function(save)
		return save.won
	end,
	Three = function(save)
		return found(save)
	end,
	Hands = function(_, counts)
		return counts.Snatch or 0
	end,
	Sights = function(_, counts)
		return (if counts.Garden then 1 else 0) + (if counts.Observatory then 1 else 0) + (if counts.Oasis then 1 else 0)
	end,
	Bonk = function(_, counts)
		return counts.Outs or 0
	end,
	Fire = function(_, counts)
		return counts.Fire or 0
	end,
	Trade = function(_, counts)
		return counts.Trade or 0
	end,
	Shiny = function(save)
		for _, pet in save.pets do
			if pet.finish then
				return 1
			end
		end
		return 0
	end,
	Last = function(_, counts)
		return counts.LastSteal or 0
	end,
	Fifteen = function(save)
		return found(save)
	end,
	Row = function(_, counts)
		return counts.Rows or 0
	end,
	Week = function(save)
		return save.presents.got
	end,
	Queen = function(save)
		return save.vespera.wins
	end,
	Star = function(save)
		return save.stars
	end,
	Myth = function(save)
		return found(save, Config.Rarities.Mythic.order)
	end,
	Thief = function(_, counts)
		return counts.Snatch or 0
	end,
	Hundred = function(save)
		return save.won
	end,
	Clean = function(save)
		return save.vespera.flawless or 0
	end,
	Touch = function(save)
		local n = 0
		for id in if save.shine then save.shine.Gold else {} do
			n += if Pets.byId[id] then 1 else 0
		end
		return n
	end,
	Handy = function(save)
		local n = 0
		for _, points in save.mastery or {} do
			n += if Mastery.rank(points) > 0 then 1 else 0
		end
		return n
	end,
	Master = function(save)
		for _, points in save.mastery or {} do
			if Mastery.rank(points) == Mastery.MOST then
				return 1
			end
		end
		return 0
	end,
	Over = function(save)
		return if save.more then save.more.done else 0
	end,
	Hidden = function(save)
		return found(save, Config.Rarities.Secret.order)
	end,
}

-- How far along somebody is, never past the end.
function Awards.done(save: any, id: string): number
	local a = Awards.byId[id]
	return math.clamp(math.floor(COUNT[id](save, save.counts or {})), 0, a.most)
end

function Awards.pay(income: number): number
	return math.ceil(math.max(Config.Awards.least, income * Config.Awards.pay))
end

return Awards
