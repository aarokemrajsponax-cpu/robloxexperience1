--!strict
-- The owner's shows as a timetable: which skies come, in what order, and when and where everything in them
-- falls. All of it comes out of the show's name and one number (its seed), so every server and every screen
-- works out the same one by itself, to the moment: only the name, the seed and when it starts are ever sent.
-- What's on is read from the attributes on ReplicatedStorage.Party, which only the server can set
-- (Services/Shows). The same show is on everywhere at once: over the island, the arenas and Vespera's Domain. It's
-- the same moments in each, and only where things land is different. Times here are in seconds from the start, which is when the scene before it begins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Domain = require(script.Parent.Domain)
local Hunts = require(script.Parent.Hunts)
local Plot = require(script.Parent.Plot)

local S = Config.Shows
local V = Vector3.new

local Shows = {}

-- A light on the ground: up at `at`, struck at `lands`. `kind`: which sky it's from.
export type Light = { at: number, lands: number, spot: Vector3, kind: string }
export type Act = {
	kind: string, from: number, to: number,
	hunt: string?, finds: { Hunts.Find }, -- what there is to find in it (Shared/Hunts)
	mix: { string }, -- (when it's all at once: what comes down)
	lights: { Light },
	bases: { { at: number, kind: string, pick: number } }, -- what lands on each base, by its number
	loose: { { at: number, spot: Vector3, kind: string } }, -- and out on the grass, for the look of it
	coins: { { at: number, spot: Vector3 } },
}
export type Plan = { id: string, seed: number, place: string, name: string, acts: { Act }, starts: number, ends: number, over: number }

Shows.STORMS = { "Thunder", "Blizzard", "Meteors" }
local ALL = { "Thunder", "Blizzard", "Meteors", "Galaxy" }
-- (Any of them: for the ones nobody knows beforehand.)
Shows.SKIES = { "Thunder", "Blizzard", "Meteors", "Galaxy", "Gold", "Volcano", "Tornado", "BlackHole", "Aliens", "Ocean", "Candy", "Blossom", "Disco", "Spooky", "Fireworks", "Raid:Raccoons" }

-- Where a show can be seen from: the island, Vespera's Domain, or an arena, by its name in Shared/Room.
Shows.PLACES = { "home", "domain", "Garden", "Observatory", "Oasis" }
function Shows.middle(place: string): Vector3
	return if place == "home" then Plot.CENTRE elseif place == "domain" then Domain.CENTRE else Vector3.zero
end
-- Somewhere on the ground there: `turn` round from the middle and `far` out, as it is on the island.
local function spot(place: string, turn: number, far: number): Vector3
	if place == "home" then
		return Plot.CENTRE + V(math.sin(turn) * far, 0.4, math.cos(turn) * far)
	end
	local out = math.min(far, 104) / 104 * 74
	return Shows.middle(place) + V(math.sin(turn) * out, 0.4, math.cos(turn) * out)
end

local plans: { [string]: Plan } = {}
local kept = ""
function Shows.plan(id: string, seed: number, where: string?): Plan?
	local about = S.List[id]
	if not about then
		return nil
	end
	local place = where or "home"
	if kept ~= id .. seed then
		-- (Never more than one on at a time.)
		kept = id .. seed
		table.clear(plans)
	end
	if plans[place] then
		return plans[place]
	end
	local function out(turn: number, far: number): Vector3
		return spot(place, turn, far)
	end
	local random = Random.new(seed)
	local storms = table.clone(Shows.STORMS)
	for k = #storms, 2, -1 do
		local j = random:NextInteger(1, k)
		storms[k], storms[j] = storms[j], storms[k]
	end
	local any = table.clone(Shows.SKIES)
	for k = #any, 2, -1 do
		local j = random:NextInteger(1, k)
		any[k], any[j] = any[j], any[k]
	end
	local mix = about.mix or ALL
	local each = if #about.acts == 1 then S.alone else S.act
	local acts: { Act } = {}
	local at, last = S.intro, ""
	for _, name in about.acts do
		local both = string.split(if name == "?" then table.remove(storms) :: string elseif name == "*" then table.remove(any) :: string else name, ":")
		local kind, hunt = both[1], both[2]
		local long = S.Acts[kind].long or each
		local act: Act = { kind = kind, from = at, to = at + long, hunt = hunt, finds = {}, mix = mix, lights = {}, bases = {}, loose = {}, coins = {} }
		local function of(): string
			-- (In the last of a Mega Abuse each is whichever it likes, but never the same twice running.)
			if kind ~= "Chaos" then
				return kind
			end
			local one = last
			while one == last do
				one = mix[random:NextInteger(1, #mix)]
			end
			last = one
			return one
		end
		if hunt then
			act.finds = Hunts.finds(hunt, act.from, act.to, random, function(road)
				return out(random:NextNumber(0, math.pi * 2), if road then random:NextNumber(96, 104) else random:NextNumber(30, 43))
			end, place)
		end
		if S.Acts[kind].mutation or kind == "Chaos" then
			-- (One of each lot is on the road, by the bases, and the rest on the plaza.)
			local first = at + 3.4
			while first + S.light + 1 < act.to do
				local turn = random:NextNumber(0, math.pi * 2)
				for n = 1, about.lights do
					local road = n == about.lights
					local a = turn + (n - 1) / about.lights * math.pi * 2 + random:NextNumber(-0.25, 0.25)
					local up = first + (n - 1) * 0.35
					table.insert(act.lights, { at = up, lands = up + S.light, spot = out(a, if road then Plot.ROAD else 34 + random:NextNumber(-2, 3)), kind = of() })
				end
				first += S.apart
			end
			for _ = 1, Plot.COUNT do
				table.insert(act.bases, { at = act.from + random:NextNumber(5, long - 6), kind = of(), pick = random:NextNumber() })
			end
			local t = act.from + 1.2
			while t < act.to - 1.5 do
				table.insert(act.loose, { at = t, spot = out(random:NextNumber(0, math.pi * 2), random:NextNumber(52, 92)), kind = of() })
				t += random:NextNumber(0.55, 1.4)
			end
		elseif not hunt then
			-- (On New Year's Eve, not before midnight.)
			local wait = S.Acts[kind].zero or 0
			local count = math.floor(S.coins * (long - wait) / S.act)
			for n = 1, count do
				-- (Twice as many on the plaza as out along the road.)
				local road = n % 3 == 0
				table.insert(act.coins, { at = act.from + wait + 2 + (n - 1) / count * (long - wait - 5), spot = out(random:NextNumber(0, math.pi * 2), if road then random:NextNumber(96, 104) else random:NextNumber(29, 43)) })
			end
		end
		table.insert(acts, act)
		at = act.to
	end
	local plan: Plan = { id = id, seed = seed, place = place, name = about.name, acts = acts, starts = S.intro, ends = at, over = at + S.outro }
	plans[place] = plan
	return plan
end

-- What's on, or on its way: its plan as it is in `where`, and how far into it we are (less than nothing: it hasn't
-- begun).
function Shows.now(now: number, where: string?): (Plan?, number)
	local f = ReplicatedStorage:FindFirstChild("Party")
	local id, at, seed = f and f:GetAttribute("Show"), f and f:GetAttribute("ShowAt"), f and f:GetAttribute("ShowSeed")
	if type(id) ~= "string" or type(at) ~= "number" or type(seed) ~= "number" then
		return nil, 0
	end
	local plan = Shows.plan(id, seed, where)
	if not plan or now - at > plan.over then
		return nil, 0
	end
	return plan, now - at
end
-- The sky a show begins with, when that's known beforehand.
function Shows.first(id: string): string?
	local kind = string.split(S.List[id].acts[1], ":")[1]
	return if S.Acts[kind] then kind else nil
end
-- When it's midnight, in a show that counts down to it: seconds from its start.
function Shows.zero(plan: Plan): number?
	for _, act in plan.acts do
		local zero = S.Acts[act.kind].zero
		if zero then
			return act.from + zero
		end
	end
	return nil
end
-- Which act that is.
function Shows.act(plan: Plan, t: number): Act?
	for _, act in plan.acts do
		if t >= act.from and t < act.to then
			return act
		end
	end
	return nil
end

return Shows
