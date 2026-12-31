--!strict
-- The sky's being swallowed. A black hole hangs over the sea with a wheel of light going round it, and everything up
-- there is on its way in: stars, rocks, and a small planet that's coming to bits. The longer it's there the nearer
-- it comes. What gets out of it is starlight, that comes down in a spiral and makes pets Cosmic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Effects)
local Flock = require(script.Parent.Parent.Flock)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)
local Spare = require(script.Parent.Parent.Parent.Spare)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local PLAIN = { shadow = false }
local BLACK = rgb(4, 2, 10)
local CREAM, PEACH, ROSE, VIOLET, DEEP = rgb(255, 244, 228), rgb(255, 190, 164), rgb(232, 116, 206), rgb(146, 84, 236), rgb(84, 62, 206)
local TAU = math.pi * 2
local function lit(fade: number): Kit.Look
	return { material = NEON, fade = fade, shadow = false }
end

local TURN = math.pi - 0.54 -- where it is, seen from the middle...
local HIGH, OUT = 236, 372 -- ...how high, and how far off as it comes
local CLOSER = 0.24 -- how much of the way here it comes in the end
local R = 50 -- how big: everything else is so many of these

-- (`x`: how far through its part of the show, 0 to 1.)
local function hole(x: number): Vector3
	local near = 1 - CLOSER * math.clamp(x, 0, 1) ^ 0.7
	return SkyKit.C + V(math.sin(TURN) * OUT, HIGH, math.cos(TURN) * OUT) * near
end
-- How the wheel of light lies: nearly edge on, and tipped to one side.
local TILT = A(0, 0, 0.26) * A(math.rad(-17), 0, 0)

type Bar = { part: Part, turn: number, out: number, spin: number }
type Falling = { group: Flock.Group, turn: number, late: number, long: number, tip: number, spin: number }
type Hole = {
	flock: Flock.Flock, folder: Folder, ball: Part, bars: { Bar }, front: Flock.Group, falling: { Falling },
	planet: Flock.Group, crumbs: { Part },
}

local function build(): Hole
	local folder = Instance.new("Folder")
	folder.Name = "Hole"
	local flock, random = Flock.new(), Random.new(12)
	local ball = flock.add(Kit.ball(folder, "Hole", R * 2, CF(), BLACK, PLAIN))

	-- The wheel: white hot by the hole and dark violet at its edge, faster the further in.
	local bars: { Bar } = {}
	for k, x in { { 1.5, 0.2, 22, 0 }, { 1.78, 0.34, 24, 0.06 }, { 2.16, 0.44, 26, 0.24 }, { 2.62, 0.5, 26, 0.46 }, { 3.14, 0.56, 26, 0.68 } } do
		local out, wide, count = x[1] * R, x[2] * R, x[3]
		local tint = ({ CREAM, PEACH, ROSE, VIOLET, DEEP })[k]
		for n = 1, count do
			-- (Brighter in some places than in others: that's what shows it's turning.)
			local wave = math.sin(n / count * TAU * 2 + k * 1.4) * 0.5 + random:NextNumber(-0.5, 0.5)
			local p = Kit.block(folder, "Disc", V(TAU * out / count * 1.16, 1.2 + k * 0.1, wide * (1 + wave * 0.24)), CF(), tint:Lerp(if wave > 0 then CREAM else VIOLET, math.abs(wave) * 0.34), lit(math.clamp(x[4] - wave * 0.16, 0, 0.94)))
			flock.add(p)
			table.insert(bars, { part = p, turn = n / count * TAU, out = out, spin = 1.5 / x[1] ^ 1.5 })
		end
	end
	-- What faces whoever's looking: the thin ring of light right round it, the far side of the wheel bent up over
	-- the top of it, and the glow behind.
	local front = Flock.group()
	for n = 1, 32 do
		local a = n / 32 * TAU
		flock.add(Kit.block(folder, "Ring", V(R * 0.24, R * 0.045, R * 0.045), CF(), CREAM, lit(0)), front, A(0, 0, a) * CF(0, R * 1.07, 0))
	end
	for n = 0, 25 do
		local x = n / 25
		local edge = math.sin(x * math.pi)
		local a = (x - 0.5) * 3.7 + 0.26
		flock.add(Kit.block(folder, "Bent", V(R * 0.24, R * (0.08 + 0.3 * edge), 1), CF(), PEACH:Lerp(ROSE, 1 - edge), lit(0.62 - 0.4 * edge)), front, A(0, 0, a) * CF(0, R * (1.14 + 0.17 * edge), 1.5))
	end
	for k = 1, 5 do
		local w = R * (2.6 + k * 1.15)
		flock.add(Kit.egg(folder, "Glow", V(w * 1.25, w, 4), CF(), if k < 3 then ROSE else VIOLET, lit(0.925 + k * 0.008)), front, A(0, 0, 0.26) * CF(0, 0, R * 1.1 + k * 5))
	end

	-- Everything on its way in.
	local falling: { Falling } = {}
	local function fall(spin: number): Flock.Group
		local group = Flock.group()
		table.insert(falling, { group = group, turn = random:NextNumber(0, TAU), late = random:NextNumber(0, 1), long = random:NextNumber(8, 14), tip = random:NextNumber(-0.5, 0.42), spin = spin })
		return group
	end
	for k = 1, 34 do
		local long = random:NextNumber(20, 46)
		flock.add(Kit.egg(folder, "Streak", V(1.5, 1.5, long), CF(), if k % 3 == 0 then CREAM elseif k % 3 == 1 then ROSE else rgb(170, 150, 255), lit(0.12)), fall(0), CF())
	end
	for k = 1, 15 do
		local s = random:NextNumber(5, 10)
		local rock = fall(random:NextNumber(0.6, 1.8))
		flock.add(Kit.block(folder, "Rock", V(s, s * 0.8, s * 0.9), CF(), if k % 2 == 0 then rgb(96, 82, 142) else rgb(70, 58, 112), PLAIN), rock, CF())
		flock.add(Kit.block(folder, "Rock", V(s * 0.8, s, s * 0.7), CF(), rgb(122, 104, 172), PLAIN), rock, CF(s * 0.12, 0, 0) * A(0.7, 0.6, 0.3))
	end
	local planet = Flock.group()
	flock.add(Kit.ball(folder, "Planet", 44, CF(), rgb(96, 168, 236), PLAIN), planet)
	flock.add(Kit.cylinder(folder, "Band", 43, 6, CF(), rgb(150, 206, 250), PLAIN), planet, CF(0, 7, 0) * A(0, 0, math.pi / 2))
	flock.add(Kit.cylinder(folder, "Band", 42.6, 4, CF(), rgb(66, 124, 206), PLAIN), planet, CF(0, -8, 0) * A(0, 0, math.pi / 2))
	for _, x in { { 0.5, 0.35, -0.8, 11 }, { -0.7, -0.1, -0.7, 8 }, { 0.1, -0.5, -0.86, 9 } } do
		flock.add(Kit.ball(folder, "Bite", x[4], CF(), rgb(255, 176, 150), lit(0.05)), planet, CF(V(x[1], x[2], x[3]).Unit * 20))
	end
	local crumbs: { Part } = {}
	for _ = 1, 16 do
		local s = random:NextNumber(3, 8)
		local p = Kit.block(folder, "Crumb", V(s, s, s), CF(), if #crumbs % 3 == 0 then rgb(255, 196, 170) else rgb(110, 176, 240), if #crumbs % 3 == 0 then lit(0) else PLAIN)
		flock.add(p)
		table.insert(crumbs, p)
	end
	return { flock = flock, folder = folder, ball = ball, bars = bars, front = front, falling = falling, planet = planet, crumbs = crumbs }
end

-- On the way in: `x` of it from 0 to 1, starting out at `turn`. (Faster and tighter the nearer it gets.)
local function inward(turn: number, x: number, tip: number): Vector3
	local out = 1.1 + 6.4 * (1 - x) ^ 1.45
	local a = turn + 2.3 * math.log(7.5 / out)
	return V(math.sin(a) * out, tip * (out - 1.1) * 0.6, math.cos(a) * out) * R
end

local function draw(h: Hole, n: SkyKit.Now)
	local f, t = h.flock, n.t
	local at = hole(t / n.long)
	-- (It opens: the wheel first drawn right in, then let out.)
	local open = 0.25 + 0.75 * n.here
	f.move(h.ball, CF(at))
	local size = R * 2 * open
	h.ball.Size = V(size, size, size)
	local disc = CFrame.lookAt(at, SkyKit.C + V(0, 40, 0)) * TILT
	for _, b in h.bars do
		f.move(b.part, disc * A(0, b.turn + t * b.spin, 0) * CF(0, 0, b.out * open))
	end
	f.put(h.front, CFrame.lookAt(at, n.eye))
	for k, x in h.falling do
		local u = (t / x.long + x.late) % 1
		local here = disc * inward(x.turn, u, x.tip)
		local ahead = disc * inward(x.turn, math.min(1, u + 0.012), x.tip)
		f.put(x.group, CFrame.lookAt(here, ahead + V(0, 0.01, 0)) * A(t * x.spin, t * x.spin * 0.7, 0))
		local gone = if n.calm and k % 2 == 0 then 1 else math.max(1 - u * 9, (u - 0.93) / 0.07, 0)
		for _, p in x.group.parts do
			f.dim(p, if p.Name == "Streak" then math.max(0.12, gone) else math.min(1, gone))
		end
	end
	-- The planet goes slowly round it, and what comes off it doesn't.
	local where = 0.36 + 0.1 * (1 - math.exp(-t / 30))
	local turn = 2.2 + t * 0.05
	f.put(h.planet, CF(disc * inward(turn, where, 0.1)) * A(0.4, t * 0.3, 0.3))
	for k, p in h.crumbs do
		local u = (t / 6 + k / #h.crumbs) % 1
		local wild = math.sin(k * 7.3) * 5 * (1 - u)
		f.move(p, CF(disc * inward(turn + math.sin(k * 2.1) * 0.04, where + (1 - where) * (0.04 + 0.96 * u), 0.1) + V(wild, math.cos(k * 5.1) * 7 * (1 - u), wild)) * A(t * 2 + k, t + k, 0))
	end
	f.fade(math.min(1, n.here * 1.4))
	f.done()
end

---------------------------------------------------------------------------------------------------
-- What lands on the lights: a splinter of starlight, that comes down in a spiral with its tail curling after it,
-- and for a moment there's a tiny black hole where it hit
---------------------------------------------------------------------------------------------------
local FLIES = 1.7
local TAIL = 10
local star: Strikes.Kind = {
	falls = FLIES, stays = 2.6,
	make = function(f, at, seed, small)
		local size = if small then 0.34 else 1
		local from = if small then at + V(3, 17, 3) else hole(1)
		local round = seed * 2.4
		local function where(k: number): Vector3
			-- (Straight at it from far off, and then round and round, closer and closer.)
			local out = (if small then 3 else 26) * math.sin(math.min(1, k * 1.1) * math.pi) * (1 - k * 0.35)
			local a = round + k * 11
			return from:Lerp(at, k ^ 0.85) + V(math.sin(a) * out, math.sin(k * math.pi) * (if small then 1 else 18), math.cos(a) * out)
		end
		local shard: { { part: Part, off: CFrame } } = {}
		for k, x in { { 2.6, 13, 0 }, { 1.7, 9, 0.9 }, { 1.7, 9, -0.9 } } do
			table.insert(shard, { part = Kit.egg(f, "Shard", V(x[1], x[1], x[2]) * size, CF(from), if k == 1 then Palette.White else rgb(255, 176, 244), lit(0)), off = A(0, x[3], 0) })
			table.insert(shard, { part = Kit.egg(f, "Shard", V(x[1], x[1], x[2]) * size * 0.8, CF(from), CREAM, lit(0)), off = A(x[3], 0, 0) })
		end
		local halo = Kit.ball(f, "Halo", 7.5 * size, CF(from), VIOLET, lit(0.6))
		local tail: { Part } = {}
		for k = 1, TAIL do
			local x = k / TAIL
			table.insert(tail, Kit.egg(f, "Tail", V(3.2 * (1 - x) + 0.5, 3.2 * (1 - x) + 0.5, 11) * size, CF(from), CREAM:Lerp(ROSE, math.min(1, x * 2)):Lerp(VIOLET, math.max(0, x * 2 - 1)), lit(1)))
		end
		local pit = Kit.ball(f, "Pit", 1, CF(at), BLACK, { fade = 1, shadow = false })
		local rings: { { part: Part, turn: number, wide: number, tip: CFrame } } = {}
		for n, wide in { 4.6, 6.6 } do
			for k = 1, 11 do
				table.insert(rings, { part = Kit.block(f, "Wheel", V(TAU * wide / 11 * 1.16 * size, 0.24 * size, (if n == 1 then 0.7 else 1.1) * size), CF(at), if n == 1 then CREAM else ROSE, lit(1)), turn = k / 11 * TAU, wide = wide, tip = A(0.34, 0, 0.16) })
			end
		end
		local sparks: { Part } = {}
		for k = 1, 6 do
			table.insert(sparks, Kit.egg(f, "Spark", V(0.7, 0.7, 3.4) * size, CF(at), if k % 2 == 0 then CREAM else rgb(190, 160, 255), lit(1)))
		end
		return function(t)
			local flying = t < 0
			local k = math.clamp(1 + t / FLIES, 0, 1)
			local there = where(k)
			for _, p in shard do
				p.part.CFrame = CF(there) * A(t * 5, t * 7, 0) * p.off
				p.part.Transparency = if flying then 0 else 1
			end
			halo.CFrame, halo.Transparency = CF(there), if flying then 0.6 else 1
			for n, p in tail do
				local b = k - n * 0.019
				if flying and b > 0 then
					local spot = where(b)
					p.CFrame = CFrame.lookAt(spot, where(b + 0.012) + V(0, 0.01, 0))
					p.Transparency = 0.05 + 0.75 * n / TAIL
				else
					p.Transparency = 1
				end
			end
			-- (It opens with a jump, and is gone into itself.)
			local open = if flying then 0 else math.min(1, Effects.pop(math.clamp(t / 0.35, 0, 1))) * (1 - math.clamp((t - 1.6) / 0.35, 0, 1) ^ 2)
			local mid = at + V(0, 5.4 * size, 0)
			local w = math.max(0.05, 5.6 * size * open)
			pit.Size, pit.CFrame = V(w, w, w), CF(mid)
			pit.Transparency = if open > 0.02 then 0 else 1
			for _, r in rings do
				r.part.CFrame = CF(mid) * r.tip * A(0, r.turn + t * 9 / r.wide * 2, 0) * CF(0, 0, r.wide * size * open)
				r.part.Transparency = if open > 0.02 then (if r.wide > 5 then 0.35 else 0) + 0.5 * (1 - open) else 1
			end
			for n, p in sparks do
				-- (Drawn in to it from all round.)
				local u = (t * 1.6 + n / #sparks) % 1
				local out = 12 * size * (1 - u) + 2 * size
				local a = n * 2.4 + u * 3
				local spot = mid + V(math.sin(a) * out, math.sin(n * 1.7) * 5 * size * (1 - u), math.cos(a) * out)
				p.CFrame = CFrame.lookAt(spot, mid + V(0, 0.01, 0))
				p.Transparency = if t > 0.1 and t < 1.6 then 0.9 - 0.8 * math.sin(u * math.pi) else 1
			end
		end
	end,
	land = function(at, near, small)
		local glow = Palette.Mutation.Cosmic.glow
		Effects.sparkle(at + V(0, 2, 0), glow, if small then 12 else 26, if small then 10 else 24, 1)
		if small then
			Sounds.play("bloomLit", { at = at, pitch = 0.8, volume = 0.6 })
			return
		end
		Effects.dome(at + V(0, 5, 0), VIOLET, 26, 0.5)
		Effects.ring(at + V(0, 0.4, 0), ROSE, 36, 0.5)
		Effects.shake(0.2 + 0.45 * near)
		Sounds.play("herRing", { at = at, pitch = 0.7, volume = 0.5 + 0.4 * near })
		Sounds.play("magnet", { at = at, pitch = 0.6, volume = 0.3 + 0.3 * near })
	end,
}

local Sky: SkyKit.Sky = {
	-- Stars, all over: the ones it hasn't had yet.
	build = function(add)
		local random = Random.new(41)
		for k = 1, 44 do
			local a, up = random:NextNumber(0, TAU), random:NextNumber(0.12, 1.25)
			local s = random:NextNumber(1.6, 3.6)
			local at = SkyKit.C + V(math.sin(a) * math.cos(up), math.sin(up), math.cos(a) * math.cos(up)) * 420
			add(Kit.block(SkyKit.HOLD, "Star", V(s, s, s), CF(at) * A(0.8, a, 0.6), if k % 4 == 0 then rgb(255, 206, 226) elseif k % 4 == 1 then rgb(176, 186, 255) else Palette.White, lit(0)), { wheel = 0.012 })
		end
	end,
	live = function(folder)
		local it: Hole? = nil
		local hum = -math.huge
		return function(n)
			if not it then
				it = Spare.make("black hole", build)
				if it then
					draw(it, n)
					it.folder.Parent = folder
				end
			end
			if it and it.flock.due(n.dt) then
				draw(it, n)
			end
			if n.t - hum > 6 and n.here > 0.5 then
				hum = n.t
				Sounds.play("magnet", { pitch = 0.42, volume = 0.3 })
			end
		end
	end,
	-- Hardly any light left: what there is comes from the wheel.
	light = { time = 0.2, bright = 1.5, ambient = rgb(84, 74, 150), outdoor = rgb(94, 82, 166), top = rgb(214, 170, 255), exposure = 0.1, air = 0.2, haze = 0.6, airColour = rgb(62, 44, 142), airFade = rgb(24, 16, 74), tint = rgb(248, 242, 255), contrast = 0.17, bloom = 0.6 },
	air = "stars",
	strike = star,
	giant = { pet = "eclipse", coat = "+Cosmic", size = 52, way = "walk", pitch = 0.7, far = 292, high = -53, speed = 0.05 },
	giantName = "VOID WOLF",
	aura = "Cosmic",
	tune = "cosmos",
}

return Sky
