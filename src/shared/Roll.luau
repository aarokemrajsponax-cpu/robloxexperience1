--!strict
-- What a player is shown while a cocoon opens, worked out from what the server has already decided:
-- up through the kinds, one by one, to the cocoon's own; then the shapes of what could be in it, slower
-- and slower, down to the one that is.
-- Nothing here chooses anything, and it never teases: no kind finer than the cocoon's own is named, the
-- odds are the real ones, and they only ever go up, to exactly what this one was.

local Config = require(script.Parent.Config)
local Pets = require(script.Parent.Pets)

local Roll = {}

-- One beat of it. "climb": another kind on the way up. "own": the cocoon's own kind. "shape": something
-- that could be in it. "lock": what is.
export type Beat = { at: number, what: "climb" | "own" | "shape" | "lock", rarity: string, id: string, one: number? }
export type Plan = {
	beats: { Beat },
	stall: number?, -- a fine one stops on the kind below for a moment, as if that were it
	own: number, -- when it gets to its own kind
	lock: number?, -- when the shape is the right one (none for those that open on a stage: Views/Films)
	stamp: number, -- when it says how lucky that was, and turns gold
	burst: number, -- when it's open
	luck: number, -- 0 to 3 (Roll.WORDS)
}

Roll.WORDS = { "LUCKY!", "MEGA LUCKY!", "ULTRA LUCKY!" }

local FIRST = 0.42 -- the first beat: the camera's nearly there
local CLIMB = 0.29 -- between one kind and the next...
local QUICK = 0.24 -- ...or this, when there's a long way to go
local STALL = 0.62
local HOLD = 0.72 -- between the last shape and the shell giving way
local STAMP = 0.26 -- and between that shape and what's stamped on it...
local LONGER = 0.5 -- ...which has to be read as well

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
	local f = if finish then Config.Finishes[finish] else nil
	local inside = all / pet.share * (if f then 100 / f.chance else 1)
	local ever = Pets.oneIn(id, finish) or 0
	-- (A hair under each, for what adding up in fractions loses.)
	return if inside >= 199 or ever >= 49900 then 3 elseif inside >= 39 or ever >= 4990 then 2 elseif inside >= 9.9 or ever >= 990 then 1 else 0
end

-- `film`: how long its own opening takes from the moment its kind is named (Views/Films), if it has one;
-- `away`: and that happens somewhere else.
function Roll.plan(rarity: string, id: string, uid: number, finish: string?, film: number?, away: boolean?): Plan
	local about = Config.Rarities[rarity]
	local beats: { Beat } = {}
	local below = {}
	for _, name in Roll.LADDER do
		if Config.Rarities[name].order < about.order then
			table.insert(below, name)
		end
	end
	local t = FIRST
	local step = if #below > 5 then QUICK else CLIMB
	for k, name in below do
		local list = Pets.byRarity[name]
		table.insert(beats, { at = t, what = "climb", rarity = name, id = list[(uid + k * 3) % #list + 1].id, one = Pets.cocoonIn(name) })
		t += step
	end
	local stall: number? = nil
	if about.show >= 2 and #below > 0 then
		stall = t - step + 0.12
		t += STALL
	end
	local own = t
	-- What could be in it, each once and in no order that says anything, and then what is.
	local others = {}
	for _, pet in Pets.byRarity[rarity] do
		if pet.id ~= id then
			table.insert(others, pet.id)
		end
	end
	local one = if about.chance > 0 then Pets.cocoonIn(rarity) else nil
	local luck = Roll.luck(id, finish)
	table.insert(beats, { at = own, what = "own", rarity = rarity, id = if #others > 0 then others[uid % #others + 1] else id, one = one })
	if away then
		return { beats = beats, stall = stall, own = own, lock = nil, stamp = own + (film or 0) + 0.5, burst = own + (film or 0), luck = luck }
	end
	local more = if finish or luck > 0 then LONGER else 0
	-- (Its own opening has cracks of its own to keep time with, so the shapes are fitted into that.)
	local room = if film then film - HOLD - more else 0.55 + #others * 0.24
	for k = 2, #others do
		local x = (k - 1) / #others
		table.insert(beats, { at = own + room * x ^ 1.35, what = "shape", rarity = rarity, id = others[(uid + k - 1) % #others + 1], one = one })
	end
	local lock = own + room
	table.insert(beats, { at = lock, what = "lock", rarity = rarity, id = id, one = Pets.oneIn(id, nil) })
	return { beats = beats, stall = stall, own = own, lock = lock, stamp = lock + STAMP, burst = if film then own + film else lock + HOLD + more, luck = luck }
end

return Roll
