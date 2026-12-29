--!strict
-- The owner's shows as a timetable: which skies come, in what order, and when and where everything in them
-- falls. All of it comes out of the show's name and one number (its seed), so every server and every screen
-- works out the same one by itself, to the moment: only the name, the seed and when it starts are ever sent.
-- What's on is read from the attributes on ReplicatedStorage.Party, which only the server can set
-- (Services/Shows). Times here are in seconds from the start, which is when the scene before it begins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Plot = require(script.Parent.Plot)

local S = Config.Shows
local V = Vector3.new

local Shows = {}

-- A light on the ground: up at `at`, struck at `lands`. `kind`: which sky it's from.
export type Light = { at: number, lands: number, spot: Vector3, kind: string }
export type Act = {
	kind: string, from: number, to: number,
	lights: { Light },
	bases: { { at: number, kind: string, pick: number } }, -- what lands on each base, by its number
	loose: { { at: number, spot: Vector3, kind: string } }, -- and out on the grass, for the look of it
	coins: { { at: number, spot: Vector3 } },
}
export type Plan = { id: string, name: string, acts: { Act }, starts: number, ends: number, over: number }

Shows.STORMS = { "Thunder", "Blizzard", "Meteors" }
local ALL = { "Thunder", "Blizzard", "Meteors", "Galaxy" }

local function out(turn: number, far: number): Vector3
	return Plot.CENTRE + V(math.sin(turn) * far, 0.4, math.cos(turn) * far)
end

local plans: { [string]: Plan } = {}
function Shows.plan(id: string, seed: number): Plan?
	local about = S.List[id]
	if not about then
		return nil
	end
	local key = id .. seed
	if plans[key] then
		return plans[key]
	end
	local random = Random.new(seed)
	local storms = table.clone(Shows.STORMS)
	for k = #storms, 2, -1 do
		local j = random:NextInteger(1, k)
		storms[k], storms[j] = storms[j], storms[k]
	end
	local long = if #about.acts == 1 then S.alone else S.act
	local acts: { Act } = {}
	local at, last = S.intro, ""
	for _, name in about.acts do
		local kind = if name == "?" then table.remove(storms) :: string else name
		local act: Act = { kind = kind, from = at, to = at + long, lights = {}, bases = {}, loose = {}, coins = {} }
		local function of(): string
			-- (In the last of a Mega Abuse each is whichever it likes, but never the same twice running.)
			if kind ~= "Chaos" then
				return kind
			end
			local one = last
			while one == last do
				one = ALL[random:NextInteger(1, #ALL)]
			end
			last = one
			return one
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
		else
			local count = math.floor(S.coins * long / S.act)
			for n = 1, count do
				-- (Twice as many on the plaza as out along the road.)
				local road = n % 3 == 0
				table.insert(act.coins, { at = act.from + 2 + (n - 1) / count * (long - 5), spot = out(random:NextNumber(0, math.pi * 2), if road then random:NextNumber(96, 104) else random:NextNumber(29, 43)) })
			end
		end
		table.insert(acts, act)
		at = act.to
	end
	local plan: Plan = { id = id, name = about.name, acts = acts, starts = S.intro, ends = at, over = at + S.outro }
	table.clear(plans) -- (never more than one on at a time)
	plans[key] = plan
	return plan
end

-- What's on, or on its way: its plan, and how far into it we are (less than nothing: it hasn't begun).
function Shows.now(now: number): (Plan?, number)
	local f = ReplicatedStorage:FindFirstChild("Party")
	local id, at, seed = f and f:GetAttribute("Show"), f and f:GetAttribute("ShowAt"), f and f:GetAttribute("ShowSeed")
	if type(id) ~= "string" or type(at) ~= "number" or type(seed) ~= "number" then
		return nil, 0
	end
	local plan = Shows.plan(id, seed)
	if not plan or now - at > plan.over then
		return nil, 0
	end
	return plan, now - at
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
