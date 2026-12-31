--!strict
-- What there is to find in some of the owner's shows, and on the holidays: raccoons with bags of money, pumpkins,
-- presents, eggs. Where each one is at any moment comes only from the show's plan (Shared/Shows), so the server
-- and every screen have it in the same place without a word being sent. Everybody can have each of them, once;
-- Services/Hunting says who has. (How many, how long and what they pay: Config.Shows.Hunts.)

local Config = require(script.Parent.Config)
local Domain = require(script.Parent.Domain)
local Plot = require(script.Parent.Plot)
local Room = require(script.Parent.Room)

local S = Config.Shows
local V = Vector3.new

local Hunts = {}

-- `at`, `to`: when it can be caught. `gold`: the one everybody's after. `way`: where it runs, a point every STEP studs.
export type Find = { at: number, to: number, spot: Vector3, gold: boolean, seed: number, way: { Vector3 }? }

local STEP = 7
local RISE = 1.7 -- the most the ground may go up or down from one point to the next, for one that runs
local HIGH = 6 -- (on the same floor as it)

-- The ground a runner keeps to, as high as its feet are; nil: nowhere for it. On the island that's the plaza, the
-- road, and the paths between them: never the grass, a shop or a base.
local function floor(place: string, at: Vector3): number?
	if place == "home" then
		local gap = at - Plot.CENTRE
		local out = math.sqrt(gap.X * gap.X + gap.Z * gap.Z)
		if (out > 30 and out < 43) or (out > 95.5 and out < 104.5) then
			return Plot.CENTRE.Y + 0.4
		elseif out >= 43 and out <= 95.5 then
			for k = 1, Plot.COUNT do
				local way = Plot.out(Plot.turnOf(k))
				if gap:Dot(way) > 0 and math.abs(gap.X * way.Z - gap.Z * way.X) < 3.6 then
					return Plot.CENTRE.Y + 0.4
				end
			end
		end
		return nil
	elseif place == "domain" then
		local gap = at - Domain.CENTRE
		for _, bloom in Domain.Blooms do
			if Domain.flat(gap - bloom) < 7 then
				return nil
			end
		end
		return if Domain.flat(gap) < 74 then Domain.CENTRE.Y + 0.4 else nil
	end
	local high, shut = Room.ground(at.X, at.Z)
	for _, o in { V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2) } do
		local near, by = Room.ground(at.X + o.X, at.Z + o.Z)
		shut = shut or by or math.abs(near - high) > RISE
	end
	return if shut then nil else high + 0.4
end

-- Somewhere to run from there: on and on, turning a little all the time, and never off the ground it keeps to.
local function wander(place: string, from: Vector3, count: number, random: Random): { Vector3 }
	local way = { from }
	local at, high, turn = from, from.Y, random:NextNumber(0, math.pi * 2)
	for _ = 2, count do
		local lean = random:NextNumber(-0.45, 0.45)
		for _, by in { 0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2, -2, 2.6, -2.6, math.pi } do
			local a = turn + lean + by
			local ok, y = true, high
			for part = 1, 2 do
				local spot = at + V(math.sin(a), 0, math.cos(a)) * STEP * part / 2
				local there = floor(place, spot)
				if not there or math.abs(there - y) > RISE then
					ok = false
					break
				end
				y = there
			end
			if ok then
				at, high, turn = V(at.X + math.sin(a) * STEP, y, at.Z + math.cos(a) * STEP), y, a
				break
			end
		end
		table.insert(way, at)
	end
	return way
end

-- Everything there is to find in one part of a show, from `from` to `to`. `spot`: somewhere on the ground (on the
-- road, or nearer the middle). `where`: which place it's in, by its name in Shows.PLACES.
function Hunts.finds(hunt: string, from: number, to: number, random: Random, spot: (road: boolean) -> Vector3, where: string?): { Find }
	local about = S.Hunts[hunt]
	if not about then
		return {}
	end
	-- (Numbers of its own, so that however a runner goes in one place, the rest of the show's the same everywhere.)
	local own = Random.new(random:NextInteger(1, 1e6))
	local place = where or "home"
	local count = math.max(1, math.floor(about.many * (to - from) / S.act + 0.5))
	-- (The golden one's well on the way through, when everybody has the hang of it.)
	local golden = math.clamp(math.floor(count * own:NextNumber(0.45, 0.7) + 0.5), 1, count)
	local first, last = from + 1.2 + about.falls, to - about.stays * 0.7
	local was = Room.map
	if Room.MAPS[place] then
		Room.use(place)
	end
	local list: { Find } = {}
	for n = 1, count do
		local at = first + (last - first) * (n - 1) / count
		local find: Find = { at = at, to = math.min(at + about.stays, to), spot = spot(n % 3 == 0), gold = n == golden, seed = own:NextInteger(1, 1e6) }
		if about.runs then
			find.way = wander(place, find.spot, math.ceil(about.stays * about.runs / STEP) + 4, Random.new(find.seed))
		end
		table.insert(list, find)
	end
	Room.use(was)
	return list
end

-- Where one is at `t`, and which way it's going: on the ground, or on its way down to it. (From `falls` before `at`.)
function Hunts.place(hunt: string, find: Find, t: number): CFrame
	local about = S.Hunts[hunt]
	local way = find.way
	if way and about.runs then
		-- (It dashes, and looks round, and dashes.)
		local gone = math.max(0, t - find.at)
		local beat = 2.6 + find.seed % 7 * 0.2
		local far = math.max(0, about.runs * (gone - beat / (math.pi * 2) * 0.75 * math.sin(gone / beat * math.pi * 2)) / STEP)
		local k = math.min(#way - 1, math.floor(far) + 1)
		local x = math.clamp(far - (k - 1), 0, 1)
		local a, b, c, d = way[math.max(1, k - 1)], way[k], way[k + 1], way[math.min(#way, k + 2)]
		-- (A smooth line through all of the points.)
		local at = (b * 2 + (c - a) * x + (a * 2 - b * 5 + c * 4 - d) * x ^ 2 + (b * 3 - a - c * 3 + d) * x ^ 3) * 0.5
		local to = ((c - a) + (a * 2 - b * 5 + c * 4 - d) * 2 * x + (b * 3 - a - c * 3 + d) * 3 * x ^ 2) * V(1, 0, 1)
		return if to.Magnitude > 0.05 then CFrame.lookAt(at, at + to) else CFrame.new(at)
	end
	local turn = CFrame.Angles(0, find.seed % 63 / 10, 0)
	local left = find.at - t
	if about.falls > 0 and left > 0 then
		-- (Down slowly, from side to side.)
		local swing = math.min(1, left / 1.5)
		local s = find.seed % 10 + left * 1.7
		return CFrame.new(find.spot + V(math.sin(s) * 1.6 * swing, left * about.drop, math.cos(s * 0.8) * 1.2 * swing)) * CFrame.Angles(math.cos(s) * 0.16 * swing, 0, math.sin(s) * -0.2 * swing) * turn
	end
	return CFrame.new(find.spot) * turn
end

-- Could somebody standing `at` have it, at `t`?
function Hunts.near(hunt: string, find: Find, t: number, at: Vector3): boolean
	if t < find.at or t >= find.to then
		return false
	end
	local gap = Hunts.place(hunt, find, t).Position - at
	return math.abs(gap.Y) <= HIGH and gap.X * gap.X + gap.Z * gap.Z <= S.Hunts[hunt].reach ^ 2
end

return Hunts
