--!strict
-- (Build 113) The Hot Spot: every twenty minutes one of the house's games is the place to be, and
-- everything earned there pays half again as much Gilt. It turns on the clock (the same game for
-- everyone in every server, and never the same one twice in a row), so the house has a reason to
-- move on: what's hot now, and what's next, are always shown. Config.HotSpot sets the bonus and
-- the length of each turn, or turns it off.

local Config = require(script.Parent.Config)

local HotSpot = {}

export type Spot = { id: string, name: string, glyph: string, line: string }

-- (Only where the house's earned Gilt is paid: the Executive's prizes are fixed, so not him.)
HotSpot.Spots = {
	{ id = "luxe", name = "Steal a Luxe", glyph = "💎", line = "Every haul banked pays half again." },
	{ id = "basement", name = "The Maison Basement", glyph = "🗝️", line = "Every checkpoint pays half again." },
	{ id = "gala", name = "The Grand Ballroom", glyph = "🎭", line = "Every party game pays half again." },
} :: { Spot }

HotSpot.byId = {} :: { [string]: Spot }
for _, s in HotSpot.Spots do
	HotSpot.byId[s.id] = s
end

local function cfg(): { [string]: any }
	local c = (Config.data :: any).HotSpot
	return if type(c) == "table" then c else {}
end

function HotSpot.enabled(): boolean
	return cfg().enabled ~= false
end

function HotSpot.bonus(): number
	return math.max(1, tonumber(cfg().bonus) or 1.5)
end

function HotSpot.period(): number
	return math.max(60, (tonumber(cfg().minutes) or 20) * 60)
end

-- Which game is hot in turn `slot`: the turns go in rounds, every game once a round in a shuffled
-- order (fixed by the round's number), and a round never starts with the game that ended the last,
-- so it's never the same game twice running.
local function shuffled(round: number): { number }
	local n = #HotSpot.Spots
	local order = {}
	for i = 1, n do
		order[i] = i
	end
	local seed = (round * 1103515245 + 12345) % 2147483648
	for i = n, 2, -1 do
		seed = (seed * 1103515245 + 12345) % 2147483648
		local j = (seed // 65536) % i + 1
		order[i], order[j] = order[j], order[i]
	end
	return order
end
local function roundOrder(round: number): { number }
	local order = shuffled(round)
	if round > 0 and #order > 1 then
		local before = shuffled(round - 1)
		if order[1] == before[#before] then
			order[1], order[2] = order[2], order[1]
		end
	end
	return order
end
function HotSpot.indexAt(slot: number): number
	local n = #HotSpot.Spots
	return roundOrder(slot // n)[slot % n + 1]
end

-- The Hot Spot now: the spot, when its turn ends (unix seconds), and what's next.
function HotSpot.at(now: number?): (Spot, number, Spot)
	local t = now or os.time()
	local p = HotSpot.period()
	local slot = t // p
	local spot = HotSpot.Spots[HotSpot.indexAt(slot)]
	local nextSpot = HotSpot.Spots[HotSpot.indexAt(slot + 1)]
	return spot, (slot + 1) * p, nextSpot
end

-- What a guest in attraction `area` earns times, now (1 anywhere else, or with it off).
function HotSpot.bonusIn(area: any, now: number?): number
	if not HotSpot.enabled() or type(area) ~= "string" then
		return 1
	end
	local spot = HotSpot.at(now)
	return if spot.id == area then HotSpot.bonus() else 1
end

-- "12:04" left.
function HotSpot.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

return HotSpot
