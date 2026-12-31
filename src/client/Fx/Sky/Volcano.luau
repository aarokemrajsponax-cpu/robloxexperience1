--!strict
-- A volcano comes up out of the sea behind the island, taller than anything on it: a mouth full of light, rivers of
-- lava down its sides, and a roof of ash over everything, lit from underneath. It throws its lava high into the
-- air, and what comes down on the lights is thrown from there: it makes pets Molten.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Effects = require(script.Parent.Parent.Effects)
local Flock = require(script.Parent.Parent.Flock)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)
local Spare = require(script.Parent.Parent.Parent.Spare)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local LIT = { material = NEON, shadow = false }
local PLAIN = { shadow = false }
local HOT, GLOW, PALE = rgb(255, 92, 28), rgb(255, 168, 56), rgb(255, 232, 150)
local ROCK, DARK, ASH = rgb(134, 88, 94), rgb(74, 48, 62), rgb(118, 80, 86)

local TURN, FAR = math.pi - 0.5, 425 -- where it stands, seen from the middle
local SEA = -39
-- How high it is, and how wide, from the sea bed to the mouth.
local RINGS = { { -16, 196 }, { 62, 136 }, { 158, 90 }, { 262, 60 }, { 340, 48 } }
local TOP = RINGS[#RINGS][1]
local BURST = 8.5 -- seconds from one great burst to the next

-- The middle of its foot, facing the middle of the place.
local function foot(): CFrame
	local out = V(math.sin(TURN), 0, math.cos(TURN)) * FAR
	return CFrame.lookAt(SkyKit.C + out + V(0, SEA, 0), SkyKit.C + V(0, SEA, 0))
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- How hard it's throwing, `t` into it: a great burst every so often, and never still in between.
local function force(t: number): number
	local x = t % BURST
	return 0.55 + 0.55 * math.exp(-x * 0.8)
end

---------------------------------------------------------------------------------------------------
-- The mountain
---------------------------------------------------------------------------------------------------
type River = { core: Part, along: number }
type Drop = { part: Part, late: number, turn: number, out: number, up: number, long: number }
type Puff = { part: Part, belly: Part, late: number, turn: number, size: number }
type Hill = { flock: Flock.Flock, folder: Folder, rock: Flock.Group, rivers: { River }, drops: { Drop }, puffs: { Puff }, heart: Part, halo: Part }

local SIDES, FIRST, LAST = 13, -4, 4 -- (only the side of it that can be seen)
local function hill(): Hill
	local folder = Instance.new("Folder")
	folder.Name = "Hill"
	local flock, rock = Flock.new(), Flock.group()
	local random = Random.new(5)
	local home = foot()
	local function add(p: any, off: CFrame)
		flock.add(p, rock, off)
	end

	-- Its corners, each a little out of true.
	local corners: { { Vector3 } } = {}
	for k, ring in RINGS do
		corners[k] = {}
		for n = FIRST, LAST + 1 do
			local a = (n - 0.5 + (k % 2) * 0.5) / SIDES * math.pi * 2 + random:NextNumber(-0.07, 0.07)
			local r = ring[2] * (if k == 1 or k == #RINGS then 1 else random:NextNumber(0.88, 1.13))
			corners[k][n - FIRST + 1] = V(math.sin(a) * r, ring[1] + (if k == #RINGS then random:NextNumber(-9, 9) elseif k == 1 then 0 else random:NextNumber(-10, 10)), -math.cos(a) * r)
		end
	end
	local function face(a: Vector3, b: Vector3, c: Vector3, high: number)
		-- (Warmer towards the top, where the light is; every face its own shade.)
		local tint = ROCK:Lerp(rgb(224, 96, 62), high ^ 1.4 * 0.85):Lerp(if random:NextNumber() < 0.5 then DARK else rgb(186, 130, 126), random:NextNumber(0.05, 0.42))
		for _, p in Kit.triangle(folder, "Rock", home * a, home * b, home * c, 3, tint, PLAIN) do
			add(p, home:Inverse() * p.CFrame)
		end
	end
	for k = 1, #RINGS - 1 do
		local low, up = corners[k], corners[k + 1]
		for n = 1, #low - 1 do
			local high = (k - 1) / (#RINGS - 2)
			if k % 2 == 1 then
				face(low[n], low[n + 1], up[n + 1], high)
				face(low[n], up[n + 1], up[n], high)
			else
				face(low[n], low[n + 1], up[n], high)
				face(low[n + 1], up[n + 1], up[n], high)
			end
		end
	end
	-- Broken rock round its mouth, black against the light.
	for k = 0, 8 do
		local a = (k / 8 - 0.5) * 3.7
		local s = random:NextNumber(17, 28)
		local off = CF(math.sin(a) * 48, TOP - 3 + random:NextNumber(-5, 5), -math.cos(a) * 48) * A(random:NextNumber(-0.4, 0.4), -a, random:NextNumber(-0.5, 0.5))
		add(Kit.block(folder, "Rim", V(s * 1.2, s, s * 0.7), home * off, if k % 2 == 0 then DARK else ROCK, PLAIN), off)
	end

	-- On its side, `a` round from the front and `up` it from 0 to 1.
	local function skin(a: number, up: number): Vector3
		local x = math.clamp(up, 0, 0.999) * (#RINGS - 1)
		local k = math.floor(x) + 1
		local function on(ring: number): Vector3
			local at = a / (math.pi * 2) * SIDES + 0.5 - (ring % 2) * 0.5 - FIRST + 1
			local n = math.clamp(math.floor(at), 1, #corners[ring] - 1)
			return corners[ring][n]:Lerp(corners[ring][n + 1], math.clamp(at - n, 0, 1))
		end
		return on(k):Lerp(on(k + 1), x - (k - 1))
	end
	local rivers: { River } = {}
	for n, start in { -0.86, -0.22, 0.34, 0.96 } do
		local a, wide = start, if n == 2 then 20 else 13
		local steps = 9
		local was = skin(a, 1) + V(0, 3, 0)
		for k = 1, steps do
			a += random:NextNumber(-0.13, 0.13) + (if n == 2 then -0.03 else 0.03)
			local spot = skin(a, 1 - k / steps * 0.93)
			local gap = spot - was
			local out = V(spot.X, 0, spot.Z).Unit
			local off = CFrame.lookAt((was + spot) / 2 + out * 1.6, spot + out * 1.6, out)
			local w = wide * (0.62 + k / steps * 0.75) * random:NextNumber(0.88, 1.12)
			add(Kit.egg(folder, "Lava", V(w * 1.5, 6, gap.Magnitude * 1.7), home * off, HOT, LIT), off)
			local high = off * CF(0, 1.8, 0)
			local core = Kit.egg(folder, "Core", V(w * 0.8, 5, gap.Magnitude * 1.6), home * high, GLOW, LIT)
			add(core, high)
			table.insert(rivers, { core = core, along = k + n * 2.6 })
			was = spot
		end
		-- (And where it meets the sea.)
		local off = CF(was.X, 40, was.Z) * CF(V(was.X, 0, was.Z).Unit * 12)
		add(Kit.egg(folder, "Pool", V(wide * 4.6, 5, wide * 4.6), home * off, HOT, { material = NEON, fade = 0.25, shadow = false }), off)
	end
	for k = 0, 8 do
		-- Steam, all along its foot.
		local a = (k / 8 - 0.5) * 3.4
		local s = random:NextNumber(46, 74)
		local off = CF(math.sin(a) * 172, 40 + random:NextNumber(-4, 8), -math.cos(a) * 172)
		add(Kit.egg(folder, "Steam", V(s * 1.5, s * 0.6, s), home * off * A(0, -a, 0), if k % 2 == 0 then rgb(236, 190, 180) else rgb(206, 150, 148), { fade = 0.18, shadow = false }), off * A(0, -a, 0))
	end

	-- The light in it.
	local mouth = CF(0, TOP - 2, 0)
	local heart = Kit.egg(folder, "Heart", V(94, 46, 94), home * mouth, PALE, LIT)
	add(heart, mouth)
	local halo = Kit.egg(folder, "Halo", V(150, 104, 150), home * mouth, HOT, { material = NEON, fade = 0.72, shadow = false })
	add(halo, mouth)
	-- (And how it lights the air behind it: that's what the hill stands out against.)
	for k = 1, 6 do
		local wide = 210 + k * 92
		local off = CF(0, TOP - 40, 90 + k * 12)
		add(Kit.egg(folder, "Air", V(wide, wide * 0.86, 8), home * off, rgb(255, 84, 40), { material = NEON, fade = 0.925 + k * 0.006, shadow = false }), off)
	end

	-- What it throws, and the ash that rolls up out of it.
	local drops: { Drop } = {}
	for k = 1, 30 do
		local s = random:NextNumber(4.6, 9.5)
		local p = Kit.egg(folder, "Drop", V(s, s, s * random:NextNumber(2, 3.4)), home, if k % 3 == 0 then PALE elseif k % 3 == 1 then GLOW else HOT, LIT)
		flock.add(p)
		table.insert(drops, { part = p, late = random:NextNumber(0, 5), turn = random:NextNumber(0, math.pi * 2), out = random:NextNumber(8, 50), up = random:NextNumber(84, 142), long = random:NextNumber(3.6, 5.2) })
	end
	local puffs: { Puff } = {}
	for k = 1, 17 do
		-- (Dark on top, and lit from under.)
		local p, belly = Kit.egg(folder, "Ash", V(10, 10, 10), home, ASH, PLAIN), Kit.egg(folder, "Belly", V(10, 10, 10), home, HOT, { material = NEON, fade = 0.3, shadow = false })
		flock.add(p)
		flock.add(belly)
		table.insert(puffs, { part = p, belly = belly, late = k / 17, turn = k * 2.4, size = random:NextNumber(0.85, 1.2) })
	end
	return { flock = flock, folder = folder, rock = rock, rivers = rivers, drops = drops, puffs = puffs, heart = heart, halo = halo }
end

local PULL = 52 -- how fast what it throws comes down again
local UP = 13 -- seconds for the ash to get to the top
local function draw(h: Hill, t: number, here: number, calm: boolean)
	local f, sunk = h.flock, 1 - here
	local home = foot() * CF(math.sin(t * 41) * 1.6 * sunk, -420 * sunk, 0)
	if sunk > 0 then
		f.put(h.rock, home)
	end
	local power = force(t)
	h.heart.Color = GLOW:Lerp(PALE, math.clamp(power, 0, 1))
	f.dim(h.halo, 0.86 - 0.24 * power)
	for _, r in h.rivers do
		-- (Brighter in waves, all the way down.)
		r.core.Color = GLOW:Lerp(PALE, math.max(0, math.sin(t * 2.6 - r.along * 0.85)) ^ 3)
	end
	local mouth = home * V(0, TOP, 0)
	for k, d in h.drops do
		local x = (t + d.late) % d.long
		local how = force(t - x)
		local up, out = d.up * how, d.out * how
		local way = V(math.sin(d.turn) * out, up - PULL * x, math.cos(d.turn) * out)
		local at = mouth + V(math.sin(d.turn) * (out * x + 12), up * x - PULL / 2 * x * x, math.cos(d.turn) * (out * x + 12))
		f.move(d.part, CFrame.lookAt(at, at + way))
		-- (Gone before it would be inside the hill.)
		f.dim(d.part, if calm and k % 2 == 0 then 1 else math.clamp((x - d.long * 0.8) / (d.long * 0.2), 0, 1))
	end
	for _, p in h.puffs do
		local x = (t / UP + p.late) % 1
		local wide = (46 + 150 * x ^ 0.8) * p.size
		local out = 8 + 92 * x ^ 1.5
		local a = p.turn + t * 0.12
		-- (Leaning in over the island as it goes.)
		local at = mouth + V(math.sin(a) * out, 14 + 190 * x ^ 0.85, math.cos(a) * out) + home.LookVector * 90 * x * x
		p.part.Size = V(wide, wide * 0.78, wide)
		p.belly.Size = p.part.Size * 0.94
		f.move(p.part, CF(at))
		f.move(p.belly, CF(at + (mouth - at).Unit * wide * 0.075))
		p.part.Color = rgb(214, 92, 56):Lerp(ASH, smooth(x * 2.6)):Lerp(DARK, x * 0.7)
		p.belly.Color = rgb(255, 140, 56):Lerp(rgb(190, 50, 34), smooth(x * 1.8))
		local gone = math.max(0.6 - x * 8, (x - 0.86) / 0.14, 0)
		f.dim(p.part, gone)
		f.dim(p.belly, math.max(0.25 + 0.45 * x, gone))
	end
	f.fade(math.min(1, here * 3))
	f.done()
end

---------------------------------------------------------------------------------------------------
-- What lands on the lights: a lump of it, thrown all the way from its mouth, and a splash
---------------------------------------------------------------------------------------------------
local FLIES = 1.9
local TAIL = 9
local bomb: Strikes.Kind = {
	falls = FLIES, stays = 4.6,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.32 else 1
		local from = if small then at + V(5, 17, -4) else foot() * V(0, TOP, 0)
		local arch = if small then 3 else 80
		local function where(k: number): Vector3
			return from:Lerp(at, k) + V(0, arch * 4 * k * (1 - k), 0)
		end
		local parts: { { part: Part, off: CFrame } } = {}
		for k = 1, 4 do
			local s = V(random:NextNumber(3.6, 5), random:NextNumber(3.4, 4.6), random:NextNumber(3.6, 5)) * size
			table.insert(parts, { part = Kit.block(f, "Rock", s, CF(from), if k % 2 == 0 then rgb(70, 42, 46) else rgb(44, 30, 40), PLAIN), off = CF(V(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * size) * A(k * 1.3, k * 2.1, 0) })
		end
		local hot = Kit.egg(f, "Hot", V(6.4, 6.4, 6.4) * size, CF(from), GLOW, { material = NEON, fade = 0.3, shadow = false })
		local tail: { Part } = {}
		for k = 1, TAIL do
			local x = k / TAIL
			table.insert(tail, Kit.egg(f, "Tail", V(7.4 - 5.6 * x, 7.4 - 5.6 * x, 15) * size, CF(from), if k == 1 then PALE elseif k < 5 then GLOW else HOT, { material = NEON, fade = 0.1 + 0.7 * x, shadow = false }))
		end
		-- The splash: a pool with a dark skin round it, and what's flung out of it.
		local crust = Kit.cylinder(f, "Crust", 1, 0.1, CF(at + V(0, 0.06, 0)), rgb(52, 32, 38), { fade = 1, shadow = false })
		local pools: { { part: Part, wide: number, off: Vector3 } } = {}
		for k, x in { { 10.5, 0, 0 }, { 6.4, 3.4, 2.2 }, { 5.4, -3.6, 1.8 }, { 5.8, 0.6, -3.9 }, { 6.6, 0, 0 } } do
			table.insert(pools, { part = Kit.cylinder(f, "Pool", 1, 0.1, CF(at), if k == 5 then PALE else HOT, { material = NEON, fade = 1, shadow = false }), wide = x[1] * size, off = V(x[2], 0.1 + k * 0.03, x[3]) * V(size, 1, size) })
		end
		local flung: { { part: Part, way: Vector3 } } = {}
		for k = 1, 10 do
			local a = k / 10 * math.pi * 2 + random:NextNumber(-0.25, 0.25)
			local s = random:NextNumber(1.1, 2.3) * size
			table.insert(flung, { part = Kit.egg(f, "Flung", V(s, s, s * 1.7), CF(at), if k % 2 == 0 then GLOW else HOT, { material = NEON, fade = 1, shadow = false }), way = V(math.sin(a) * random:NextNumber(7, 13), random:NextNumber(17, 30), math.cos(a) * random:NextNumber(7, 13)) * math.sqrt(size) })
		end
		return function(t)
			local k = math.clamp(1 + t / FLIES, 0, 1)
			local flying = t < 0
			local there = where(k)
			for _, p in parts do
				p.part.CFrame = CF(there) * A(t * 6, t * 4, 0) * p.off
				p.part.Transparency = if flying then 0 else 1
			end
			hot.CFrame, hot.Transparency = CF(there), if flying then 0.3 else 1
			for n, p in tail do
				local b = math.max(0, k - n * 0.02)
				local spot = where(b)
				p.CFrame = CFrame.lookAt(spot, where(math.min(1, b + 0.02)) + V(0, 0.01, 0))
				p.Transparency = if flying and k > n * 0.02 then 0.08 + 0.7 * n / TAIL else 1
			end
			-- (It spreads, sits there glowing, and draws in again as it goes cold.)
			local open = if flying then 0 else 1 - (1 - math.clamp(t / 0.35, 0, 1)) ^ 3
			local cold = math.clamp((t - 2.2) / 2.2, 0, 1)
			for n, p in pools do
				local w = math.max(0.05, p.wide * open * (1 - cold * (if n == 5 then 1 else 0.7)))
				p.part.Size = V(0.1, w, w)
				p.part.CFrame = CF(at + p.off * (1 - cold * 0.5) + V(0, p.off.Y * 0.5 * cold, 0)) * A(0, 0, math.pi / 2)
				p.part.Transparency = if flying then 1 else cold ^ 2
				if n < 5 then
					p.part.Color = HOT:Lerp(rgb(150, 36, 30), cold)
				end
			end
			local w = math.max(0.05, 15 * size * open)
			crust.Size = V(0.1, w, w)
			crust.Transparency = if flying then 1 else 0.15 + 0.85 * math.clamp((t - 3) / 1.6, 0, 1)
			for _, p in flung do
				local y = 0.6 * size + p.way.Y * t - 34 * t * t
				local on = not flying and y > 0
				p.part.Transparency = if on then 0 else 1
				if on then
					local spot = at + V(p.way.X * t, y, p.way.Z * t)
					p.part.CFrame = CFrame.lookAt(spot, spot + V(p.way.X, p.way.Y - 68 * t, p.way.Z))
				end
			end
		end
	end,
	land = function(at, near, small)
		if small then
			Effects.ring(at + V(0, 0.4, 0), HOT, 13, 0.4)
			Effects.bits(at + V(0, 1, 0), { HOT, GLOW, ROCK }, 8, 16, 0.4, 0.6)
			Sounds.play("landBoom", { at = at, pitch = 1.2, volume = 0.6 })
			return
		end
		Effects.dome(at, GLOW, 24, 0.35)
		Effects.ring(at + V(0, 0.4, 0), GLOW, 40, 0.5)
		Effects.bits(at + V(0, 1, 0), { HOT, GLOW, ROCK, DARK }, 16, 38, 1, 1)
		Effects.shake(0.25 + 0.75 * near)
		Sounds.play("landBoom", { at = at, pitch = 0.7, volume = 0.5 + 0.4 * near })
		Sounds.play("thaw", { at = at, pitch = 0.7, volume = 0.4 + 0.4 * near })
	end,
}

local Sky: SkyKit.Sky = {
	-- A roof of ash, that catches the light the nearer it is to the mouth.
	build = function(add)
		local random = Random.new(17)
		local mouth = foot().Position
		for k = 1, 13 do
			-- (Never between the island and its mouth.)
			local a = TURN + 0.95 + (k * 0.618 % 1) * (math.pi * 2 - 1.9)
			local out = 90 + k * 17
			local at = CF(SkyKit.C + V(math.sin(a) * out, 184 + k % 3 * 16, math.cos(a) * out)) * A(0, a, 0)
			local big = random:NextNumber(62, 86)
			local near = 1 - math.clamp(((at.Position - mouth) * V(1, 0, 1)).Magnitude / 700, 0, 1)
			for n, l in { { 0, 0.04, 0, 1.12, 0.62 }, { -0.62, -0.02, 0.12, 0.8, 0.6 }, { 0.58, 0, -0.1, 0.92, 0.58 }, { -0.14, 0.24, -0.08, 0.76, 0.8 }, { 0, -0.12, 0.02, 1.06, 0.5 } } do
				local w = big * l[4]
				local under = n == 5
				local tint = if under then rgb(120, 58, 58):Lerp(rgb(255, 112, 62), near) else DARK:Lerp(ASH, random:NextNumber(0.1, 0.9))
				add(Kit.egg(SkyKit.HOLD, "Cloud", V(w * 1.2, w * l[5], w), at * CF(l[1] * big, l[2] * big, l[3] * big), tint, PLAIN), { wheel = 0.006, cloud = true })
			end
		end
	end,
	live = function(folder)
		local it: Hill? = nil
		local burst = -1
		return function(n)
			local h = it
			if not h then
				local new = Spare.make("volcano", hill)
				if not new then
					return
				end
				h, it = new, new
				draw(new, n.t, n.here, n.calm)
				new.folder.Parent = folder
				if n.t < 2 then
					Sounds.play("crumble", { pitch = 0.6 })
					Effects.rumble(0.8, 2)
				end
			end
			if (h :: Hill).flock.due(n.dt) then
				draw(h :: Hill, n.t, n.here, n.calm)
			end
			local b = math.floor(n.t / BURST)
			if b ~= burst then
				if b > burst and burst >= 0 and n.here == 1 then
					Effects.shake(0.35)
					Sounds.play("landBoom", { pitch = 0.45, volume = 0.5 })
				end
				burst = b
			end
		end
	end,
	-- A dark red evening, with all the light coming from the one side.
	light = { time = 18.2, bright = 1.5, ambient = rgb(112, 72, 84), outdoor = rgb(134, 82, 88), top = rgb(255, 150, 96), exposure = 0.04, air = 0.29, haze = 2, airColour = rgb(170, 70, 62), airFade = rgb(74, 26, 46), tint = rgb(255, 242, 234), contrast = 0.16, bloom = 0.55 },
	air = "cinders",
	strike = bomb,
	giant = { pet = "bear", coat = "+Molten", size = 54, way = "walk", pitch = 0.6, far = 290, high = SEA - 14, speed = 0.045 },
	giantName = "MAGMA BEAR",
	aura = "Fire",
	tune = "tempest",
}

return Sky
