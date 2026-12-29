--!strict
-- Weapon mastery (Config.Mastery): hitting, knocking out and winning with a weapon fills its bar, and at each
-- rank it shows in their hand, for everybody to see, and their pets earn a little more for good.

local Config = require(script.Parent.Config)
local M = Config.Mastery

local Mastery = {}
Mastery.MOST = #M.ranks

export type Rank = { name: string, at: number, colour: Color3 }

function Mastery.rank(points: number?): number
	local rank = 0
	for k, r in M.ranks do
		if (points or 0) >= r.at then
			rank = k
		end
	end
	return rank
end

function Mastery.about(rank: number): Rank?
	return M.ranks[rank]
end

-- The rank to come and how far along it they are; nil: they've had them all.
function Mastery.next(points: number?): (Rank?, number)
	local have = points or 0
	local r = M.ranks[Mastery.rank(have) + 1]
	return r, if r then have / r.at else 1
end

-- What a round with it is worth. (A hit counts for what it does, so the quick little ones don't race ahead.)
function Mastery.gain(name: string, hits: number, outs: number, won: number): number
	local w = Config.Weapons[name]
	return if w then math.floor(hits * M.hit * w.damage / Config.Weapons.Bat.damage + outs * M.out + won * M.win + 0.5) else 0
end

function Mastery.ranks(all: { [string]: number }?): number
	local n = 0
	for name, points in all or ({} :: { [string]: number }) do
		n += if Config.Weapons[name] then Mastery.rank(points) else 0
	end
	return n
end

function Mastery.lift(all: { [string]: number }?): number
	return 1 + M.lift * Mastery.ranks(all)
end

return Mastery
