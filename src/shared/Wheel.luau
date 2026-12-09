--!strict
-- (Build 131) The Gilded Wheel: eight prizes on a wheel, each with its chance shown beside it (the
-- weights are percentages and add up to a hundred). The server spins with its own random numbers
-- and pays; a screen only shows the wheel turning to where the server stopped it.
--
-- A spin a day free (UTC), one more for finishing all three Evening Commissions in a day, and spins
-- kept from a pack (sold only to guests whose Roblox settings allow paid random items). Gilt prizes
-- are so many minutes of the guest's own earning, never less than their own figure; no prize is
-- Gems or anything sold for Robux.

local Wheel = {}

export type Kind = "gilt" | "xp" | "overtime" | "box"
export type Prize = {
	id: string,
	kind: Kind,
	name: string, -- short, for its place on the wheel
	weight: number, -- its chance in a hundred
	minutes: number?, -- gilt: so many minutes of the guest's own earning...
	floor: number?, -- ...never less than this
	xp: number?,
	mult: number?, -- overtime: the squad earns this many times as much...
	seconds: number?, -- ...for this long
	box: string?, -- box: a Lucky Box opened free
	jackpot: boolean?,
}

Wheel.Prizes = {
	{ id = "purse", kind = "gilt", name = "10 min of Gilt", weight = 26, minutes = 10, floor = 20000 },
	{ id = "xp", kind = "xp", name = "200 XP", weight = 16, xp = 200 },
	{ id = "fuller", kind = "gilt", name = "30 min of Gilt", weight = 20, minutes = 30, floor = 50000 },
	{ id = "overtime", kind = "overtime", name = "Squad ×2", weight = 12, mult = 2, seconds = 600 },
	{ id = "hour", kind = "gilt", name = "1 hr of Gilt", weight = 10, minutes = 60, floor = 100000 },
	{ id = "box", kind = "box", name = "Gilded Box", weight = 8, box = "gilded" },
	{ id = "three", kind = "gilt", name = "3 hrs of Gilt", weight = 6, minutes = 180, floor = 300000 },
	{ id = "jackpot", kind = "gilt", name = "JACKPOT · 12 hrs", weight = 2, minutes = 720, floor = 1000000, jackpot = true },
} :: { Prize }

Wheel.COUNT = #Wheel.Prizes

-- The weights together (a hundred).
function Wheel.total(): number
	local t = 0
	for _, p in Wheel.Prizes do
		t += p.weight
	end
	return t
end

-- A prize's chance, as a percentage of every spin.
function Wheel.chance(i: number): number
	local p = Wheel.Prizes[i]
	return if p then p.weight / Wheel.total() * 100 else 0
end

-- Which prize a number from 0 (inclusive) to 1 (exclusive) lands on.
function Wheel.pick(x: number): number
	local at = math.clamp(x, 0, 0.999999) * Wheel.total()
	for i, p in Wheel.Prizes do
		at -= p.weight
		if at < 0 then
			return i
		end
	end
	return Wheel.COUNT
end

function Wheel.day(now: number): number
	return now // 86400
end

return Wheel
