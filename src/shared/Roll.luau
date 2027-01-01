--!strict
-- What a cocoon does as it opens, worked out from what the server has already decided: how many cracks it
-- takes, what light comes out of each, whether there's an eye, and how big the pet is when it comes out.
-- Nothing here chooses anything, and it never teases: no light finer than the cocoon's own is ever shown, it
-- only goes up, and the last crack is always exactly what this one is.

local Config = require(script.Parent.Config)
local Luck = require(script.Parent.Luck)
local Pets = require(script.Parent.Pets)

local Roll = {}

export type Plan = {
	lights: { string }, -- the kind whose light comes out, a crack at a time: the last is its own
	eye: boolean, -- something looks out before it opens
	high: number, -- how tall the pet is when it comes out, in studs (a player's five, a base thirty-four)
	stands: number, -- how long it stands there as big as that
	luck: number, -- 0 to 3 (Roll.WORDS)
}

Roll.WORDS = { "LUCKY!", "MEGA LUCKY!", "ULTRA LUCKY!" }
Roll.CRACKS = 3 -- at most

-- (By how fine a kind it is, plainest first: a car, a bus, a tree, a house... Never smaller as they get finer.)
local HIGH = { 14, 17, 21, 27, 34, 38, 40, 41, 42, 44 }
local STANDS = { 0.95, 1.05, 1.35, 1.6, 2, 2.2, 2.4, 2.5, 2.6, 2.6 }
local SEASONS = 5 -- one that's only in season, or only from Vespera, comes out like a Legendary

-- The kinds a cocoon can turn up as in the arena, plainest first.
Roll.LADDER = {} :: { string }
for name, r in Config.Rarities do
	if r.chance > 0 then
		table.insert(Roll.LADDER, name)
	end
end
table.sort(Roll.LADDER, function(a, b)
	return Config.Rarities[a].order < Config.Rarities[b].order
end)

-- How lucky it was, 0 to 3: against everything else that could have come out of the same cocoon, or
-- against everything there is, whichever is more.
function Roll.luck(id: string, finish: string?): number
	local pet = Pets.byId[id]
	if not pet then
		return 0
	end
	local all = 0
	for _, other in Pets.byRarity[pet.rarity] do
		all += other.share
	end
	local shine, _, size = Pets.split(finish)
	local f = if shine then Config.Finishes[shine] else nil
	local inside = all / pet.share * (if f then 100 / f.chance else 1) / (if size then Luck.odds(pet.rarity)[size] else 1)
	local ever = Pets.oneIn(id, finish) or 0
	-- (A hair under each, for what adding up in fractions loses.)
	return if inside >= 199 or ever >= 9990 then 3 elseif inside >= 39 or ever >= 1000 then 2 elseif inside >= 9.9 or ever >= 100 then 1 else 0
end

local FIRST = 24 -- somebody's very first is taller than a tree, whatever it is: it's what they'll remember
-- `slow`: somebody's very first: all three cracks, whatever's in it.
function Roll.plan(rarity: string, id: string, finish: string?, slow: boolean?): Plan
	local about = Config.Rarities[rarity]
	local place = if about.chance > 0 then about.order else SEASONS
	local cracks = if slow then Roll.CRACKS else math.min(Roll.CRACKS, place)
	local lights = {}
	for k = 1, cracks do
		-- (As even a climb as there is from the plainest up to its own.)
		local rung = math.max(1, math.floor(place * k / cracks + 0.5))
		table.insert(lights, if k == cracks or rung >= place then rarity else Roll.LADDER[rung])
	end
	return { lights = lights, eye = place >= 3 and not slow, high = if slow then math.max(HIGH[place], FIRST) else HIGH[place], stands = STANDS[place], luck = Roll.luck(id, finish) }
end

return Roll
