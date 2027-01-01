--!strict
-- How high a cocoon goes before it hatches (client/Views/Ride shows it): one realm for every luck gate it went
-- through, so the luckier it is the higher it gets, and nobody knows how high that'll be till it turns over.
-- Every kind has a road of its own; the finest have somewhere at the top of it that nobody else sees; and the
-- rarest pets in the finest cocoons go on from there, through the dimensions. The server has already decided all
-- of it: nothing here chooses anything.

local Config = require(script.Parent.Config)
local Pets = require(script.Parent.Pets)
local Short = require(script.Parent.Short)

local Climb = {}

Climb.MOST = 8 -- realms, one a gate

-- What's on the way up, lowest first (client/Views/Realms).
Climb.ROADS = {
	Common = { "Clouds", "Canopy", "Desert", "Ice", "Lava", "Storm", "Moon", "Stars" },
	Uncommon = { "Canopy", "Clouds", "Desert", "Storm", "Ice", "Lava", "Moon", "Stars" },
	Rare = { "Ice", "Clouds", "Storm", "Desert", "Lava", "Moon", "Stars", "Nebula" },
	Epic = { "Storm", "Crystal", "Ice", "Lava", "Moon", "Stars", "Nebula", "Nova" },
	Legendary = { "Desert", "Deep", "Lava", "Carnival", "Ice", "Clockwork", "Goldgate", "Nova" },
	Mythic = { "Lava", "Deep", "Desert", "Dragonbone", "Carnival", "Clockwork", "Goldgate", "Nova" },
	Celestial = { "Ribbons", "Bubbles", "Cells", "Redeye", "Glitch", "Wheel", "Nest", "Aurora" },
	Secret = { "Vault", "Glitch", "Circuit", "Mirrors", "Redeye", "Shell", "Aurora", "Universe" },
	Ethereal = { "Helix", "Moon", "Lava", "Zodiac", "Icehall", "Circuit", "Windows", "Houses" },
	Blessed = { "Launch", "Orbit", "Rings", "Nebula", "Supernova", "Heart", "Spiral", "Heaven" },
	Dusk = { "Ribbons", "Canopy", "Storm", "Crystal", "Redeye", "Moon", "Nebula", "Nova" },
} :: { [string]: { string } }
local SEASONS = { "Clouds", "Canopy", "Desert", "Carnival", "Ice", "Clockwork", "Moon", "Nova" }

-- What's at the very top, for the finest: each does something of its own up there.
Climb.TOPS = { Ethereal = "Claws", Blessed = "Throw" } :: { [string]: string }
-- And what they come back down through, if it isn't the way they went up.
Climb.DOWN = { Blessed = { "Nebula", "Stars", "Clouds", "Roots", "Icecave", "Magma", "Core" } } :: { [string]: { string } }

-- The dimensions, one after another: for a pet that's 30% or less of what its cocoon can hold, from a Legendary up.
-- The rarer it is the further it goes.
Climb.LADDER = { "D0", "D1", "D2", "D3", "D4", "D5", "D6", "D7", "D8", "D9", "D10", "D11" }
local LADDER = { from = "Legendary", share = 0.3, least = 5 }
function Climb.deep(rarity: string, id: string): number
	local about, all = Config.Rarities[rarity], 0
	for _, pet in Pets.byRarity[rarity] or ({} :: { Pets.Pet }) do
		all += pet.share
	end
	local pet = Pets.byId[id]
	if not about or not pet or all <= 0 or about.order < Config.Rarities[LADDER.from].order or pet.rarity ~= rarity then
		return 0
	end
	local share = pet.share / all
	if share > LADDER.share then
		return 0
	end
	return math.clamp(math.ceil(LADDER.least + (#Climb.LADDER - LADDER.least) * (1 - share / LADDER.share) * 1.6), LADDER.least, #Climb.LADDER)
end

-- How many realms a kind goes through at the least, however few gates it gets: the finer, the longer the way. (The
-- gates are in the last of them, so a gate's always still to come.)
Climb.LEAST = { Common = 1, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 4, Celestial = 5, Secret = 5, Ethereal = 6, Blessed = 7 } :: { [string]: number }

export type Plan = {
	road: { string },
	open: number, -- how many of them, to begin with, have no gate at the end
	top: string?,
	ladder: { string },
	down: { string },
}
-- `gates`: how many luck gates it went through. `short`: somebody's very first, or one of many in a row: only the
-- way up, and no further than the first two.
function Climb.plan(rarity: string, id: string, gates: number, short: boolean?): Plan
	local road = Climb.ROADS[rarity] or SEASONS
	local through = math.clamp(math.floor(gates), 1, Climb.MOST)
	local n = math.max(through, Climb.LEAST[rarity] or 3)
	if short then
		through = math.min(through, 2)
		n = through
	end
	local plan: Plan = { open = n - through, road = table.move(road, 1, n, 1, {}), top = nil, ladder = {}, down = {} }
	if not short then
		plan.top = Climb.TOPS[rarity]
		plan.ladder = table.move(Climb.LADDER, 1, Climb.deep(rarity, id), 1, {})
	end
	local down = if short then nil else Climb.DOWN[rarity]
	if down then
		plan.down = table.clone(down)
	else
		for k = n, 1, -1 do
			table.insert(plan.down, plan.road[k])
		end
	end
	return plan
end

-- How high it is, in words, `t` (0 to 1) of the way through the `k`th realm: metres, and then a good deal more.
local LY = 9.46e15
local HEIGHTS = { 3, 900, 8800, 96000, 3.844e8, 4.2 * LY, 2.6e4 * LY, 2.5e6 * LY, 4.6e10 * LY }
function Climb.metres(k: number, t: number): number
	local a, b = HEIGHTS[math.clamp(k, 1, #HEIGHTS - 1)], HEIGHTS[math.clamp(k + 1, 2, #HEIGHTS)]
	return a * (b / a) ^ math.clamp(t, 0, 1)
end
function Climb.height(metres: number): string
	if metres < 10000 then
		return Short.exact(metres) .. " m"
	elseif metres < 1e9 then
		return Short.exact(metres / 1000) .. " km"
	elseif metres < LY * 0.1 then
		return Short.number(metres / 1000) .. " km"
	end
	local years = metres / LY
	return (if years < 100 then string.format("%.1f", years) else Short.number(years)) .. " light years"
end

return Climb
