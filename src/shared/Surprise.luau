--!strict
-- Where a round's surprise is, at any moment (Config.Surprises). The golden moth and the whirlwind each
-- follow a way worked out from one number, so the server and every screen have them in the same place
-- without a word being sent, and somebody who joins half way through one does too.

local Config = require(script.Parent.Config)
local Room = require(script.Parent.Room)

local Surprise = {}

-- The same small run of numbers from the same seed, on every machine there is.
local function dice(seed: number): () -> number
	local n = (math.floor(seed) * 7 + 11) % 233280
	return function(): number
		n = (n * 9301 + 49297) % 233280
		return n / 233280
	end
end

local STEP = 1 -- studs between the points of a way
local EDGE = 62 -- it makes for places this near the middle...
local WALL = 76 -- ...and never swings out further than this
local SMOOTH = 5 -- points either side

type Way = { key: string, points: { Vector3 } }
local ways: { Way } = {}

local function curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: number): Vector3
	return b + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t * t * t / 2)
end

-- A winding way over the places cocoons lie, `far` studs long, at the height of the ground and smooth
-- over its steps.
local function wind(seed: number, far: number): { Vector3 }
	local key = Room.map .. " " .. seed .. " " .. far
	for _, w in ways do
		if w.key == key then
			return w.points
		end
	end
	local roll = dice(seed)
	for _ = 1, 3 do
		roll()
	end
	local stops: { Vector3 } = {}
	local last: Vector3? = nil
	local long = 0
	while long < far + 60 and #stops < 60 do
		-- (The one that makes the best next hop of a few: not too near, not right across the arena, and
		-- not straight back the way it came.)
		local best, bestScore = Room.Spots[1], math.huge
		for _ = 1, 5 do
			local spot = Room.Spots[math.floor(roll() * #Room.Spots) + 1]
			local hop = if last then Vector3.new(spot.X - last.X, 0, spot.Z - last.Z) else Vector3.zero
			local before = stops[#stops - 1]
			local back = if last and before and hop.Magnitude > 1 and (last - before).Magnitude > 1 then math.max(0, -hop.Unit:Dot(Vector3.new(last.X - before.X, 0, last.Z - before.Z).Unit)) else 0
			local score = math.abs(hop.Magnitude - 34) + back * 40 + (if math.max(math.abs(spot.X), math.abs(spot.Z)) > EDGE then 60 else 0)
			if score < bestScore then
				best, bestScore = spot, score
			end
		end
		long += if last then (best - last).Magnitude else 0
		last = best
		table.insert(stops, Vector3.new(best.X, 0, best.Z))
	end
	-- (Even steps along the curve through them, or it would hurry on the long hops.)
	local flat: { Vector3 } = { stops[1] }
	local at, left = stops[1], STEP
	for k = 1, #stops - 1 do
		local a, b, c, d = stops[math.max(1, k - 1)], stops[k], stops[k + 1], stops[math.min(#stops, k + 2)]
		for j = 1, 80 do
			local p = curve(a, b, c, d, j / 80)
			p = Vector3.new(math.clamp(p.X, -WALL, WALL), 0, math.clamp(p.Z, -WALL, WALL))
			local gap = p - at
			while gap.Magnitude >= left do
				at += gap.Unit * left
				table.insert(flat, at)
				gap = p - at
				left = STEP
			end
		end
		if #flat > far / STEP + 2 then
			break
		end
	end
	local high: { number } = {}
	for k, p in flat do
		local h = Room.ground(p.X, p.Z)
		high[k] = h
	end
	-- (Over a step in one long slope that begins before it: never under the ground.)
	local over: { number } = {}
	for k in flat do
		local top = high[k]
		for j = math.max(1, k - SMOOTH), math.min(#flat, k + SMOOTH) do
			top = math.max(top, high[j])
		end
		over[k] = top
	end
	local points: { Vector3 } = {}
	for k, p in flat do
		local sum, n = 0, 0
		for j = math.max(1, k - SMOOTH), math.min(#flat, k + SMOOTH) do
			sum += over[j]
			n += 1
		end
		points[k] = Vector3.new(p.X, sum / n, p.Z)
	end
	table.insert(ways, 1, { key = key, points = points })
	ways[4] = nil
	return points
end

-- Where a thing that moves is, `t` seconds after it began, on the ground under it, and which way it's
-- heading. (Before it begins it waits at the start; after the end, at the finish.)
function Surprise.at(kind: string, seed: number, t: number): (Vector3, Vector3)
	local about = Config.Surprises[kind]
	local run, time = about.run or 10, about.time or 10
	local points = wind(seed, run * time)
	local k = math.clamp(t, 0, time) * run / STEP + 1
	local a = math.clamp(math.floor(k), 1, #points - 1)
	local from, to = points[a], points[a + 1]
	local look = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	return from:Lerp(to, math.clamp(k - a, 0, 1)), if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
end

-- How high the moth is over the ground: it comes down out of the sky, bobs along where anybody can
-- reach it, and goes back up.
Surprise.LOW = 3.4
function Surprise.high(t: number): number
	local time = Config.Surprises.Moth.time or 10
	local x = math.max(0, 1 - t / 1.4, 1 - (time - t) / 1.2)
	return Surprise.LOW + math.sin(t * 3.1) * 0.7 + 34 * math.min(1.6, x) ^ 2
end
-- Whether it's low enough to be hit.
function Surprise.low(t: number): boolean
	return Surprise.high(t) < Surprise.LOW + 4 and t >= 0 and t <= (Config.Surprises.Moth.time or 10)
end

-- What could happen in this arena, in order.
function Surprise.for_(map: string): { string }
	local names: { string } = {}
	for name, about in Config.Surprises do
		if about.map == nil or about.map == map then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		return Config.Surprises[a].order < Config.Surprises[b].order
	end)
	return names
end

return Surprise
