--!strict
-- The owner's shows as a timetable: which skies come, in what order, and when and where everything in them
-- falls. All of it comes out of the show's name and one number (its seed), so every server and every screen
-- works out the same one by itself, to the moment: only the name, the seed and when it starts are ever sent.
-- What's on is read from the attributes on ReplicatedStorage.Party, which only the server can set
-- (Services/Shows). The same show is on everywhere at once: over the island, the arenas and Vespera's Domain. It's
-- the same moments in each, and only where things land is different (and, away from the island, that there are a
-- few more, for whoever's waiting for a battle). Times here are in seconds from the start, which is when the
-- scene before it begins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Domain = require(script.Parent.Domain)
local Hunts = require(script.Parent.Hunts)
local Open = require(script.Parent.Open)
local Plot = require(script.Parent.Plot)
local Room = require(script.Parent.Room)

local S = Config.Shows
local V = Vector3.new

local Shows = {}

-- A light on the ground: up at `at`, struck at `lands`. `kind`: which sky it's from. `wait`: it's where people wait
-- for a battle, and only they can see it (Shows.waiting).
export type Light = { at: number, lands: number, spot: Vector3, kind: string, wait: boolean? }
export type Coin = { at: number, spot: Vector3, wait: boolean? }
export type Act = {
	kind: string, from: number, to: number,
	hunt: string?, finds: { Hunts.Find }, -- what there is to find in it (Shared/Hunts)
	mix: { string }, -- (when it's all at once: what comes down)
	lights: { Light },
	bases: { { at: number, kind: string, pick: number } }, -- what lands on each base, by its number
	loose: { { at: number, spot: Vector3, kind: string } }, -- and out on the grass, for the look of it
	coins: { Coin },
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
-- Is that one of the arenas?
function Shows.arena(place: string): boolean
	return Room.MAPS[place] ~= nil
end
-- Are they where people wait for a battle, rather than where it's fought? (The stand over an arena; the terrace in
-- Vespera's garden. There's no way from one to the other, so each has lights and coins of its own.)
function Shows.waiting(place: string, at: Vector3): boolean
	if place == "domain" then
		return at.Z - Domain.CENTRE.Z > Domain.RADIUS + 10
	end
	return Shows.arena(place) and at.Z > Room.SIZE / 2 + 4
end
-- Nothing to stand in or run after just now: Vespera has come, and all that's on her floor is what she puts there.
function Shows.hushed(place: string): boolean
	local her = place == "domain" and ReplicatedStorage:FindFirstChild("Vespera")
	return her and her:GetAttribute("Stage") == "Fight" or false
end

-- Where something lands there. `turn` round from the middle and `far` out, as it is on the island; and from those
-- somewhere like it anywhere else, on open ground: level with whatever it's on, and never on a wall or a launch pad.
local LIFT = 0.12 -- (over the floor)
local function flat(turn: number, far: number): Vector3
	return V(math.sin(turn) * far, 0, math.cos(turn) * far)
end
-- (The others there are at the same time are left room.)
local function lit(place: string, turn: number, far: number, taken: { Vector3 }): Vector3
	if place == "home" then
		return Plot.CENTRE + flat(turn, far) + V(0, 0.4, 0)
	end
	local k = math.clamp((far - 32) / 5, 0, 1)
	if place == "domain" then
		return Domain.CENTRE + flat(turn, if far > 90 then 46 else 18 + 20 * k) + V(0, LIFT, 0)
	end
	local to = flat(turn, if far > 90 then 70 else 22 + 34 * k)
	local spot = Open.near(place, S.reach, to.X, to.Z, taken, S.reach * 2 + 4)
	table.insert(taken, spot)
	return spot + V(0, LIFT, 0)
end
local function dropped(place: string, turn: number, far: number): Vector3
	if place == "home" then
		return Plot.CENTRE + flat(turn, far) + V(0, 0.4, 0)
	elseif place == "domain" then
		return Domain.CENTRE + flat(turn, far % 14 / 14 * 46 + 8) + V(0, LIFT, 0)
	end
	return Open.any(place, 3, turn / (math.pi * 2) + far * 0.618) + V(0, LIFT, 0)
end
-- (Only for the look of it: over the walls and away, but for one in six, which is by them. In her Domain it's all of
-- them, and none by the terrace or the palace.)
local function beyond(place: string, turn: number, far: number, n: number): Vector3
	local out = (far - 52) / 40
	if place == "home" then
		return Plot.CENTRE + flat(turn, far) + V(0, 0.4, 0)
	elseif place == "domain" then
		local side = turn / math.pi % 1
		return Domain.CENTRE + flat((if turn > math.pi then -1 else 1) * math.rad(42 + side * 92), 150 + out * 70) + V(0, -16, 0)
	elseif n % 6 == 0 then
		return Open.near(place, S.reach, math.sin(turn) * 78, math.cos(turn) * 78, {}, 0) + V(0, LIFT, 0)
	end
	return flat(turn, 126 + out * 60) + V(0, -10, 0)
end
-- Where they wait: `k` from -1 to 1 across it, and `deep` from -1 to 1 along it. nil: nobody waits for anything there.
local function seat(place: string, k: number, deep: number): Vector3?
	if place == "domain" then
		return Domain.CENTRE + Domain.Terrace.at + V(k * 16, LIFT, deep * 6 - 6)
	elseif Shows.arena(place) then
		return V(Room.Stand.x + k * 24, Room.Stand.y + 0.4, Room.Stand.z - 3 + deep * 2.5)
	end
	return nil
end

-- One made from scratch. (Whoever wants the one that's on asks for Shows.plan, which is the same one every time.)
function Shows.make(id: string, seed: number, place: string): Plan
	local about = S.List[id]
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
				return dropped(place, random:NextNumber(0, math.pi * 2), if road then random:NextNumber(96, 104) else random:NextNumber(30, 43))
			end, place)
		end
		if S.Acts[kind].mutation or kind == "Chaos" then
			-- (One of each lot is on the road, by the bases, and the rest on the plaza.)
			local first, lot = at + 3.4, 0
			while first + S.light + 1 < act.to do
				local turn = random:NextNumber(0, math.pi * 2)
				local taken: { Vector3 } = {}
				lot += 1
				for n = 1, about.lights do
					local road = n == about.lights
					local a = turn + (n - 1) / about.lights * math.pi * 2 + random:NextNumber(-0.25, 0.25)
					local up = first + (n - 1) * 0.35
					table.insert(act.lights, { at = up, lands = up + S.light, spot = lit(place, a, if road then Plot.ROAD else 34 + random:NextNumber(-2, 3), taken), kind = of() })
				end
				local by = seat(place, lot % 3 - 1, 0)
				if by and about.lights > 0 then
					table.insert(act.lights, { at = first, lands = first + S.light, spot = by, kind = act.lights[#act.lights].kind, wait = true })
				end
				first += S.apart
			end
			for _ = 1, Plot.COUNT do
				table.insert(act.bases, { at = act.from + random:NextNumber(5, long - 6), kind = of(), pick = random:NextNumber() })
			end
			local t, n = act.from + 1.2, 0
			while t < act.to - 1.5 do
				local a, far = random:NextNumber(0, math.pi * 2), random:NextNumber(52, 92)
				local one = of()
				n += 1
				-- (Half as many where there's a battle to be seen.)
				if place == "home" or n % 2 == 0 then
					table.insert(act.loose, { at = t, spot = beyond(place, a, far, n), kind = one })
				end
				t += random:NextNumber(0.55, 1.4)
			end
		elseif not hunt then
			-- (On New Year's Eve, not before midnight.)
			local wait = S.Acts[kind].zero or 0
			local count = math.floor(S.coins * (long - wait) / S.act)
			for n = 1, count do
				-- (Twice as many on the plaza as out along the road.)
				local road = n % 3 == 0
				table.insert(act.coins, { at = act.from + wait + 2 + (n - 1) / count * (long - wait - 5), spot = dropped(place, random:NextNumber(0, math.pi * 2), if road then random:NextNumber(96, 104) else random:NextNumber(29, 43)) })
			end
			for n = 1, count, 4 do
				local by = seat(place, math.sin(n * 2.4), math.cos(n * 1.7))
				if by then
					table.insert(act.coins, { at = act.coins[n].at, spot = by, wait = true })
				end
			end
		end
		table.insert(acts, act)
		at = act.to
	end
	return { id = id, seed = seed, place = place, name = about.name, acts = acts, starts = S.intro, ends = at, over = at + S.outro }
end

local plans: { [string]: Plan } = {}
local kept = ""
function Shows.plan(id: string, seed: number, where: string?): Plan?
	if not S.List[id] then
		return nil
	end
	local place = where or "home"
	if kept ~= id .. seed then
		-- (Never more than one on at a time.)
		kept = id .. seed
		table.clear(plans)
	end
	local plan = plans[place] or Shows.make(id, seed, place)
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
-- Which sky is up, `t` seconds into it. (It changes in the scene at the start, as he does it.)
function Shows.kind(plan: Plan, t: number): string?
	if t < S.beat then
		return nil
	end
	for _, act in plan.acts do
		if t < act.to then
			return act.kind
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
