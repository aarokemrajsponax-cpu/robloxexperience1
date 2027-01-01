--!strict
-- The attack each kind of giant has for its own (Config.Unleash.signs): where it lands, and when. The server hits
-- people by this and every screen marks the floor by it, so what's marked is what's hit, to the stud.
--
-- One of them is a list of strikes, and a strike is a shape on the floor with a time it comes:
--   disc   all of it at once
--   ring   the same, with a hole in the middle that's safe
--   lane   something that runs along a strip, from one end to the other
--   sweep  something that swings round a slice
--   wave   a wall that goes over the whole arena, with gaps in it
-- All that matters to somebody is when the place they're standing in is hit, if it ever is (Signature.when).

local Config = require(script.Parent.Config)
local Pets = require(script.Parent.Pets)
local Room = require(script.Parent.Room)

local U = Config.Unleash
local TAU = math.pi * 2
local Signature = {}

export type Strike = {
	shape: "disc" | "ring" | "lane" | "sweep" | "wave",
	at: Vector3,
	mark: number, -- seconds after it began that the floor's marked,
	lands: number, -- that it lands (or sets off),
	ends: number, -- and that it's over
	reach: number, -- how far from `at` it goes
	inner: number, -- and how near it begins
	wide: number, -- half the width of a lane, or of a gap in the wave
	way: number, -- which way it goes, or where a sweep starts from
	over: number, -- how far round it sweeps (below nought: the other way); or from one gap to the next
	off: number, -- where the gaps are
	big: boolean, -- the one the rest were leading up to
}
export type Plan = { rank: number, strikes: { Strike }, long: number }

-- How rare a pet is, from 1 to 10. (A season's own pets, and Vespera's, go with the nearest.) `pet`: its id, or that and
-- its coat after a colon.
function Signature.rank(pet: string?): number
	local about = if pet then Pets.byId[string.split(pet, ":")[1]] else nil
	local r = if about then Config.Rarities[about.rarity] else nil
	return if r then math.clamp(math.floor(r.order + 0.5), 1, #U.signs) else 1
end

-- Its rarity's name, for its colours.
local KINDS: { string } = {}
for name, r in Config.Rarities do
	if not r.season and not r.event then
		KINDS[r.order] = name
	end
end
Signature.KINDS = KINDS

function Signature.of(pet: string?): Config.Sign
	return U.signs[Signature.rank(pet)]
end

local function strike(shape: any, at: Vector3, mark: number, lands: number, more: { [string]: any }?): Strike
	local s: any = { shape = shape, at = at, mark = mark, lands = lands, ends = lands, reach = 0, inner = 0, wide = 0, way = 0, over = 0, off = 0, big = false }
	for k, v in (more or {}) :: { [string]: any } do
		s[k] = v
	end
	return s
end

-- What's going to land. `look`: the way it's aimed. `seed`: for whatever's left to luck. `points`: where people were
-- standing, for the kinds that go for them.
function Signature.plan(rank: number, at: Vector3, look: Vector3, seed: number, points: { Vector3 }?): Plan
	local s: any = U.signs[rank]
	local random = Random.new(seed)
	local way = math.atan2(look.X, look.Z)
	local list: { Strike } = {}
	local function add(one: Strike)
		table.insert(list, one)
	end
	if s.eye then
		add(strike("ring", at, 0, s.warn, { reach = s.reach, inner = s.eye, big = true }))
	elseif s.rings then
		for k = 1, s.rings do
			add(strike(if k == 1 then "disc" else "ring", at, 0, s.warn + (k - 1) * s.every, { reach = s.reach * k / s.rings, inner = s.reach * (k - 1) / s.rings, big = k == s.rings }))
		end
	elseif s.lanes then
		for k = 1, s.lanes do
			local lands = s.warn + math.abs(k - (s.lanes + 1) / 2) * 0.12
			add(strike("lane", at, 0, lands, { reach = s.reach, inner = 3, wide = s.wide / 2, way = way + (k - (s.lanes + 1) / 2) * s.apart, ends = lands + s.march, big = true }))
		end
	elseif s.volleys then
		local under: { Vector3 } = if points and #points > 0 then points else { at }
		for _, p in under do
			add(strike("disc", p, 0, s.warn, { reach = s.reach, big = true }))
		end
	elseif s.sweep then
		local side = if random:NextNumber() < 0.5 then 1 else -1
		add(strike("sweep", at, 0, s.warn, { reach = s.reach, inner = s.near, way = way - side * s.over / 2, over = side * s.over, ends = s.warn + s.sweep, big = true }))
	elseif s.stars then
		for k = 1, s.stars do
			-- (Every other one's for somebody, or near enough; the rest are anywhere.)
			local aim = if points and #points > 0 and k % 2 == 1 then points[(k // 2) % #points + 1] else nil
			local a, r = random:NextNumber(0, TAU), s.around * math.sqrt(random:NextNumber())
			local p = if aim then aim + Vector3.new(math.sin(a), 0, math.cos(a)) * random:NextNumber(0, 4) else at + Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
			local mark = (k - 1) / s.stars * s.lasts
			add(strike("disc", p, mark, mark + s.warn, { reach = s.reach }))
		end
		add(strike("disc", at, s.lasts - 0.35, s.lasts + s.warn + 0.35, { reach = s.last, big = true }))
	elseif s.pulls then
		add(strike("disc", at, 0, s.warn, { reach = s.reach, big = true }))
	elseif s.gap then
		-- (From wherever the edge is that way, to the far one. The wave always has the middle of the arena for its middle.)
		local half = Room.SIZE / 2 * (math.abs(look.X) + math.abs(look.Z)) + 4
		local from = Vector3.new(-look.X * half, at.Y, -look.Z * half)
		add(strike("wave", from, 0, s.warn, { reach = half * 2, wide = s.gap / 2, way = way, over = s.every, off = random:NextNumber(0, s.every), ends = s.warn + half * 2 / s.speed, big = true }))
	elseif s.rays then
		add(strike("disc", at, 0, s.warn, { reach = s.reach, big = true }))
		local turn = random:NextNumber(0, TAU)
		for k = 1, s.rays do
			add(strike("lane", at, 0.5, s.warn + s.late, { reach = s.long, inner = s.reach, wide = s.wide / 2, way = turn + k / s.rays * TAU, ends = s.warn + s.late + 0.15 }))
		end
	else
		add(strike("disc", at, 0, s.warn, { reach = s.reach, big = true }))
	end
	local long = 0
	for _, one in list do
		long = math.max(long, one.ends)
	end
	return { rank = rank, strikes = list, long = long }
end

-- How long after it began this strike comes to somewhere. Nil: never. (`spare`: with everything that much bigger, and
-- the gaps smaller.)
function Signature.when(s: Strike, feet: Vector3, spare: number?): number?
	local x, z, more = feet.X - s.at.X, feet.Z - s.at.Z, spare or 0
	if s.shape == "disc" or s.shape == "ring" then
		local far = math.sqrt(x * x + z * z)
		return if far <= s.reach + more and (s.inner == 0 or far > s.inner - more) then s.lands else nil
	elseif s.shape == "sweep" then
		local far = math.sqrt(x * x + z * z)
		if far > s.reach + more or far < s.inner then
			return nil
		end
		local round = ((math.atan2(x, z) - s.way) * math.sign(s.over)) % TAU
		return if round <= math.abs(s.over) + more / math.max(far, 1) then s.lands + math.min(1, round / math.abs(s.over)) * (s.ends - s.lands) else nil
	end
	local sin, cos = math.sin(s.way), math.cos(s.way)
	local along, side = x * sin + z * cos, x * cos - z * sin
	if along < s.inner or along > s.reach then
		return nil
	elseif s.shape == "lane" then
		if math.abs(side) > s.wide + more then
			return nil
		end
	elseif math.abs((side - s.off + s.over / 2) % s.over - s.over / 2) <= s.wide - more then
		return nil -- (in a gap)
	end
	return s.lands + (along - s.inner) / (s.reach - s.inner) * (s.ends - s.lands)
end

-- Which way it sends somebody it has hit: out from the middle of it, off to one side of a lane, on round with a sweep, or
-- along with the wave.
function Signature.away(s: Strike, feet: Vector3): Vector3
	local gap = Vector3.new(feet.X - s.at.X, 0, feet.Z - s.at.Z)
	local out = if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1)
	if s.shape == "wave" then
		return Vector3.new(math.sin(s.way), 0, math.cos(s.way))
	elseif s.shape == "lane" then
		local side = Vector3.new(math.cos(s.way), 0, -math.sin(s.way))
		return (side * (if gap:Dot(side) < 0 then -1 else 1) + out * 0.5).Unit
	elseif s.shape == "sweep" then
		return (Vector3.new(out.Z, 0, -out.X) * math.sign(s.over) + out).Unit
	end
	return out
end

-- Whether somewhere's going to be hit between now and `till`.
local function doomed(plan: Plan, at: Vector3, now: number, till: number, spare: number): boolean
	for _, s in plan.strikes do
		if s.mark <= now and s.ends > now and s.lands <= till then
			local t = Signature.when(s, at, spare)
			if t and t > now and t <= till then
				return true
			end
		end
	end
	return false
end

-- Which way out there is, from somewhere that's about to be hit: the nearest place that isn't. Nil: it's fine where
-- it is. (For the computer players, who read the floor as anybody does.)
local WAYS, STEPS = 16, { 3, 5.5, 8, 11, 14, 18, 23 }
function Signature.out(plan: Plan, feet: Vector3, now: number, till: number): Vector3?
	if not doomed(plan, feet, now, till, 0.5) then
		return nil
	end
	for _, far in STEPS do
		for k = 1, WAYS do
			local a = k / WAYS * TAU
			local x, z = feet.X + math.sin(a) * far, feet.Z + math.cos(a) * far
			local to = Vector3.new(x, feet.Y, z)
			if not doomed(plan, to, now, till, 1) then
				local _, shut = Room.ground(x, z)
				if not shut then
					return to
				end
			end
		end
	end
	return nil
end

return Signature
