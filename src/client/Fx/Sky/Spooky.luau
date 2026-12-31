--!strict
-- Halloween: an enormous orange moon with a crooked house standing in front of it, fog on the sea, pumpkins with a
-- grin, bats, and a few small ghosts who only want to play. Their fire makes pets Haunted.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Crew = require(script.Parent.Parent.Crew)
local Effects = require(script.Parent.Parent.Effects)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, TAU = math.sin, math.cos, math.pi * 2
local LIT, PLAIN = Crew.LIT, Crew.PLAIN
local INK = Palette.Ink
local DARK, HILL = rgb(44, 30, 62), rgb(56, 42, 76)
local LAMP, ORANGE, GREEN, PALE = rgb(255, 184, 70), Palette.Mutation.Haunted.main, rgb(96, 226, 140), Palette.Mutation.Haunted.glow
local MOON = math.pi + 0.42 -- which way it is
local SEA = -40

-- Looking at the middle from `far` out, standing on the sea.
local function from(turn: number, far: number): CFrame
	local C = SkyKit.C
	local at = C + V(sin(turn) * far, SEA, cos(turn) * far)
	return CFrame.lookAt(at, V(C.X, at.Y, C.Z))
end

local function moon(add: SkyKit.Add)
	local HOLD = SkyKit.HOLD
	local at = from(MOON, 392) * CF(0, 196, 0)
	add(Kit.ball(HOLD, "Moon", 226, at, rgb(236, 122, 40), LIT))
	for _, x in { { 250, 0.84 }, { 292, 0.92 } } do
		add(Kit.ball(HOLD, "Glow", x[1], at, rgb(255, 146, 60), Crew.lit(x[2])))
	end
	for _, x in { { -38, 52, 44 }, { 46, 34, 30 }, { 10, 78, 26 }, { -74, 4, 34 }, { 72, -26, 40 }, { -8, 8, 22 }, { 30, -62, 28 } } do
		local way = V(x[1], x[2], -math.sqrt(112 ^ 2 - x[1] ^ 2 - x[2] ^ 2))
		add(Kit.egg(HOLD, "Crater", V(x[3], x[3], 3), at * CFrame.lookAt(way, way * 2), rgb(204, 92, 30), LIT))
	end
end

-- The house: nothing about it's straight, and there's somebody in.
local function house(add: SkyKit.Add)
	local HOLD = SkyKit.HOLD
	local foot = from(MOON - 0.02, 268)
	add(Kit.egg(HOLD, "Hill", V(250, 190, 120), foot, HILL, PLAIN))
	add(Kit.egg(HOLD, "Hill", V(130, 110, 90), foot * CF(-104, 0, -10), HILL, PLAIN))
	local function wall(at: CFrame, wide: number, high: number, deep: number)
		add(Kit.block(HOLD, "Wall", V(wide, high, deep), at * CF(0, high / 2, 0), DARK, PLAIN))
	end
	local function roof(at: CFrame, wide: number, high: number, deep: number)
		for side = -1, 1, 2 do
			add(Kit.wedge(HOLD, "Roof", V(deep, high, wide / 2), at * CF(side * wide / 4, high / 2, 0) * A(0, side * -math.pi / 2, 0), rgb(32, 22, 48), PLAIN))
		end
	end
	local function window(at: CFrame, wide: number, high: number)
		add(Kit.block(HOLD, "Window", V(wide, high, 1), at, LAMP, LIT))
		add(Kit.block(HOLD, "Bar", V(1.4, high, 1.6), at, DARK, PLAIN))
	end
	local main = foot * CF(-6, 88, -6) * A(0, 0, 0.05)
	wall(main, 58, 46, 34)
	roof(main * CF(-3, 45, 0) * A(0, 0, 0.05), 74, 40, 40)
	window(main * CF(-15, 26, -17.4), 11, 16)
	window(main * CF(5, 26, -17.4), 11, 16)
	window(main * CF(-5, 57, -20.2), 8, 9)
	local tower = foot * CF(26, 84, -10) * A(0, 0, -0.09)
	wall(tower, 25, 82, 25)
	roof(tower * CF(2, 81, 0) * A(0, 0, -0.08), 37, 46, 33)
	window(tower * CF(0, 62, -12.9), 9, 17)
	window(tower * CF(-1, 30, -12.9), 8, 12)
	local side = foot * CF(-46, 80, -4) * A(0, 0, 0.12)
	wall(side, 26, 30, 26)
	roof(side * CF(-2, 29, 0) * A(0, 0, 0.1), 36, 26, 31)
	window(side * CF(-1, 17, -13.4), 9, 11)
	add(Kit.block(HOLD, "Chimney", V(8, 26, 8), main * CF(-24, 78, 4) * A(0, 0, 0.12), DARK, PLAIN))
end

-- A dead tree, all elbows.
local LIMBS: { { any } } = {
	{ V(0, -8, 0), V(-7, 38, 0), 19 }, { V(-7, 34, 0), V(9, 76, 0), 14 }, { V(9, 72, 0), V(1, 112, 0), 10 }, { V(1, 108, 0), V(16, 142, 0), 6 },
	{ V(-4, 48, 0), V(-36, 70, 0), 9 }, { V(-34, 68, 0), V(-40, 98, 0), 6 }, { V(-36, 74, 0), V(-60, 80, 0), 4.5 },
	{ V(8, 80, 0), V(40, 98, 0), 8 }, { V(38, 96, 0), V(44, 126, 0), 5 }, { V(38, 97, 0), V(62, 102, 0), 4 }, { V(3, 108, 0), V(-18, 134, 0), 5 },
}
local function tree(add: SkyKit.Add, foot: CFrame, size: number, flip: number)
	for _, l in LIMBS do
		local a, b: Vector3 = l[1] * V(flip, 1, 1) * size, l[2] * V(flip, 1, 1) * size
		local thick = l[3] * size
		add(Kit.egg(SkyKit.HOLD, "Tree", V(thick, thick, (b - a).Magnitude * 1.42), foot * CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)), DARK, PLAIN))
	end
end
-- A pumpkin with a face, lit up from inside.
local function pumpkin(add: SkyKit.Add, at: CFrame, size: number)
	local HOLD = SkyKit.HOLD
	for k = -3, 3 do
		add(Kit.egg(HOLD, "Pumpkin", V(38, 72, 74) * size, at * A(0, k / 7 * math.pi, 0), if k % 2 == 0 then rgb(236, 112, 36) else rgb(214, 90, 28), PLAIN))
	end
	add(Kit.cylinder(HOLD, "Stalk", 10 * size, 24 * size, at * CF(3 * size, 42 * size, 0) * A(0, 0, -0.24), rgb(92, 116, 62), PLAIN))
	local face = at * CF(0, 0, -37.5 * size)
	for side = -1, 1, 2 do
		local function on(x: number, y: number): Vector3
			return face * (V(side * x, y, x * x * 0.012) * size)
		end
		for _, p in Kit.triangle(HOLD, "Eye", on(7, 6), on(23, 6), on(14, 21), 3 * size, LAMP, LIT) do
			add(p)
		end
	end
	for k = -3, 3 do
		-- (A grin, and a tooth or two in it.)
		add(Kit.block(HOLD, "Grin", V(6.8, if k % 2 == 0 then 8 else 5, 3) * size, face * CF(V(k * 6.2, -14 + k * k * 1.15, (k * 6.2) ^ 2 * 0.012) * size) * A(0, 0, k * 0.17), LAMP, LIT))
	end
end

local function build(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(84, 58, 104), rgb(104, 68, 104) }, 4, 196, 50, 0, 0.02)
	moon(add)
	house(add)
	tree(add, from(MOON - 0.36, 268), 1.25, 1)
	tree(add, from(MOON + 0.4, 262), 1.1, -1)
	tree(add, from(0.62, 256), 1.2, -1)
	tree(add, from(-1.0, 262), 1.1, 1)
	pumpkin(add, from(0.12, 268) * CF(0, 64, 0) * A(0, 0, 0.08), 1.25)
	pumpkin(add, from(1.62, 262) * CF(0, 50, 0) * A(0, 0, -0.1), 1)
end

-- A small ghost, friendly, looking along -Z: a drop of mist with a curl on top. `size`: how wide.
local MIST = rgb(226, 246, 238)
local function ghost(f: Instance, size: number, look: Kit.Look)
	local function egg(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, colour: Color3, l: Kit.Look, turn: number?)
		Kit.egg(f, name, V(sx, sy, sz) * size, CF(V(x, y, z) * size) * A(0, 0, turn or 0), colour, l)
	end
	egg("Ghost", 0, 0, 0, 0.92, 1.34, 0.9, MIST, look)
	egg("Curl", 0.07, 0.62, 0.02, 0.36, 0.5, 0.36, MIST, look, -0.5)
	egg("Curl", 0.24, 0.8, 0.02, 0.2, 0.34, 0.2, MIST, look, -1.1)
	for k = -1, 1 do
		egg("Hem", k * 0.29, -0.56 - (1 - math.abs(k)) * 0.1, 0.05, 0.34, 0.7, 0.56, MIST, look, k * 0.12)
	end
	for side = -1, 1, 2 do
		egg("Eye", side * 0.18, 0.16, -0.42, 0.15, 0.26, 0.1, INK, PLAIN)
	end
	egg("Mouth", 0, -0.08, -0.45, 0.2, 0.12, 0.08, INK, PLAIN)
end

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		local random = Random.new(31)
		-- Fog: thick on the sea, and a thin wisp or two over the ground.
		local fog: { { one: Crew.One, turn: number, out: number, high: number, seed: number } } = {}
		for k = 1, 18 do
			local near = k > 13
			fog[k] = {
				one = crew.add(function(f)
					Kit.egg(f, "Fog", if near then V(74, 5, 34) else V(190, 34, 80), CF(), if k % 2 == 0 then rgb(150, 122, 170) else rgb(186, 134, 140), Crew.clear(if near then 0.86 else 0.62))
				end),
				turn = k * 2.39996, out = if near then 40 + k * 4 else 262 + k % 3 * 34, high = if near then 2.6 else -22 + k % 3 * 9, seed = k * 1.3,
			}
		end
		local ghosts: { { one: Crew.One, turn: number, out: number, high: number, speed: number, seed: number } } = {}
		for k = 1, 8 do
			local size = random:NextNumber(9, 14)
			ghosts[k] = {
				one = crew.add(function(f)
					ghost(f, size, Crew.clear(0.08))
				end),
				turn = k * 2.39996, out = 58 + k * 11, high = 26 + k % 4 * 11, speed = (0.09 + k % 3 * 0.03) * (if k % 2 == 0 then 1 else -1), seed = k * 1.7,
			}
		end
		type Bat = { body: Crew.One, wings: { Crew.One }, turn: number, out: number, high: number, speed: number, seed: number }
		local bats: { Bat } = {}
		for k = 1, 15 do
			local size = random:NextNumber(1.1, 1.8)
			local wings = {}
			for n, side in { -1, 1 } do
				wings[n] = crew.add(function(f)
					-- (A flat wedge, wide at the body and swept back to a point.)
					Kit.wedge(f, "Wing", V(0.5, 6, 9.5) * size, CF(side * 4.7 * size, 0, 0) * A(0, side * -math.pi / 2, 0) * A(0, 0, side * math.pi / 2), rgb(40, 24, 56), PLAIN)
				end)
			end
			bats[k] = {
				body = crew.add(function(f)
					Kit.egg(f, "Bat", V(2.6, 2.6, 5) * size, CF(), rgb(40, 24, 56), PLAIN)
				end),
				wings = wings, turn = k * 0.16 + (k % 3) * TAU / 3, out = 92 + (k * 29) % 66, high = 56 + (k * 17) % 58, speed = 0.27, seed = k * 2.3,
			}
		end
		-- Ghost fire, over the hedges.
		local fires: { { one: Crew.One, core: Crew.One, at: Vector3, seed: number } } = {}
		for k = 1, 9 do
			local a = k / 9 * TAU + 0.35
			fires[k] = {
				one = crew.add(function(f)
					Kit.egg(f, "Fire", V(5.4, 11, 5.4), CF(), if k % 3 == 0 then ORANGE else GREEN, Crew.lit(0.35))
				end),
				core = crew.add(function(f)
					Kit.egg(f, "Core", V(2.8, 6, 2.8), CF(0, -1.4, 0), if k % 3 == 0 then LAMP else PALE, LIT)
				end),
				at = V(sin(a) * (k % 2 * 60 + 74), 21 + k % 3 * 6, cos(a) * (k % 2 * 60 + 74)), seed = k * 1.9,
			}
		end

		return function(n)
			local now = n.now
			for _, p in fog do
				local a = p.turn + now * 0.012
				crew.put(p.one, CF(C + V(sin(a) * p.out, p.high + sin(now * 0.3 + p.seed) * 3, cos(a) * p.out)) * A(0, a, 0))
			end
			for _, g in ghosts do
				local a = g.turn + now * g.speed
				local out = g.out + sin(now * 0.4 + g.seed) * 10
				local at = C + V(sin(a) * out, g.high + sin(now * 1.5 + g.seed) * 3.4, cos(a) * out)
				local on = CFrame.lookAt(at, at + V(cos(a), 0, -sin(a)) * math.sign(g.speed))
				-- (Now and then it turns to see who's down there.)
				local peek = math.clamp(sin(now * 0.5 + g.seed) * 3 - 1.2, 0, 1)
				crew.put(g.one, on:Lerp(CFrame.lookAt(at, V(C.X, at.Y - 14, C.Z)), peek) * A(sin(now * 1.5 + g.seed) * 0.1, 0, sin(now * 1.1 + g.seed) * 0.13))
			end
			for _, b in bats do
				local a = b.turn + now * b.speed + sin(now * 0.7 + b.seed) * 0.08
				local flap = sin(now * 9 + b.seed)
				local at = C + V(sin(a) * b.out, b.high + sin(now * 1.1 + b.seed) * 7 - flap * 0.8, cos(a) * b.out)
				local face = CFrame.lookAt(at, at + V(cos(a), 0, -sin(a))) * A(0, 0, 0.3)
				crew.put(b.body, face)
				for k, side in { -1, 1 } do
					crew.put(b.wings[k], face * A(0, 0, side * flap * 0.7))
				end
			end
			for _, w in fires do
				local at = CF(C + w.at + V(sin(now * 0.6 + w.seed) * 6, sin(now * 1.3 + w.seed) * 2.4, cos(now * 0.5 + w.seed) * 6))
				crew.put(w.one, at * A(sin(now * 5 + w.seed) * 0.16, 0, sin(now * 6.3 + w.seed) * 0.18))
				crew.put(w.core, at * CF(0, sin(now * 7 + w.seed) * 0.5, 0))
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- What lands: a ball of ghost fire; and whoever threw it comes up out of it to see
---------------------------------------------------------------------------------------------------
local FALLS = 1.4
local WAY = V(0.34, 1, -0.3).Unit
local strike: Strikes.Kind = {
	falls = FALLS, stays = 3,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.34 else 1
		local far = if small then 16 else 150
		local fire: { { part: Part, off: CFrame, fade: number } } = {}
		local function add(name: string, wide: number, long: number, back: number, colour: Color3, fade: number, x: number?, y: number?)
			table.insert(fire, { part = Kit.egg(f, name, V(wide, wide, long) * size, CF(at), colour, Crew.lit(fade)), off = CF((x or 0) * size, (y or 0) * size, back * size), fade = fade })
		end
		add("Core", 5, 6, 0, PALE, 0)
		add("Fire", 7.4, 15, 4, GREEN, 0.3)
		add("Fire", 9.4, 28, 9, GREEN, 0.6)
		add("Fire", 6, 44, 19, ORANGE, 0.62)
		for k = 1, 4 do
			local a = k / 4 * TAU
			add("Tongue", 2.2, random:NextNumber(11, 17), 9, if k % 2 == 0 then ORANGE else GREEN, 0.25, sin(a) * 3.4, cos(a) * 3.4)
		end
		-- Afterwards: flames standing in a ring, and the ghost.
		local ring: { { part: Part, foot: Vector3, high: number, seed: number } } = {}
		for k = 1, 11 do
			local a = k / 11 * TAU
			local out = (if k % 2 == 0 then 7.6 else 5) * size
			local high = random:NextNumber(5, 9) * size
			table.insert(ring, { part = Kit.egg(f, "Flame", V(2.4 * size, high, 2.4 * size), CF(at), if k % 3 == 0 then ORANGE elseif k % 3 == 1 then GREEN else PALE, Crew.lit(1)), foot = at + V(sin(a) * out, 0, cos(a) * out), high = high, seed = k * 1.7 })
		end
		local pool = Kit.cylinder(f, "Pool", 19 * size, 0.12, CF(at + V(0, 0.08, 0)), GREEN, Crew.lit(1))
		local boo = Instance.new("Folder")
		ghost(boo, 6 * size, Crew.clear(0.08))
		local who: { { part: BasePart, off: CFrame } } = {}
		for _, p in boo:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(who, { part = p, off = p.CFrame })
				p.Parent = f
			end
		end
		local face = CFrame.lookAt(Vector3.zero, -WAY)
		return function(t)
			local k = math.clamp(1 + t / FALLS, 0, 1)
			local there = at + WAY * far * (1 - k)
			for n, p in fire do
				p.part.CFrame = face.Rotation * A(0, 0, t * 6) * p.off * A(sin(t * 21 + n) * 0.05, cos(t * 17 + n) * 0.05, 0) + there
				p.part.Transparency = if t >= 0 then 1 else math.min(1, p.fade + (1 - math.min(1, k * 5)) * 0.5)
			end
			local x = math.max(0, t)
			local gone = math.clamp((x - 1.4) / 1.2, 0, 1)
			for _, p in ring do
				local up = math.min(1, x / 0.2) * (1 - gone)
				p.part.CFrame = CF(p.foot + V(0, p.high * (up - 0.6), 0)) * A(sin(t * 7 + p.seed) * 0.16, 0, cos(t * 6 + p.seed) * 0.16)
				p.part.Transparency = if t < 0 then 1 else 0.12 + 0.88 * gone
			end
			pool.Transparency = if t < 0 then 1 else 0.6 + 0.4 * gone
			local up = Effects.pop(math.clamp((x - 0.25) / 0.6, 0, 1))
			local here = CF(at + V(0, (-4 + 11 * up + math.max(0, x - 1.5) ^ 2 * 7) * size, 0)) * A(0, seed + sin(x * 3) * 0.5, sin(x * 5) * 0.12)
			for _, p in who do
				p.part.CFrame = here * p.off
				p.part.Transparency = if x < 0.25 then 1 else math.max(0.06, math.clamp((x - 2) / 0.8, 0, 1))
			end
		end
	end,
	land = function(at, near, small)
		Effects.sparkle(at + V(0, 2, 0), PALE, if small then 14 else 30, if small then 10 else 24, 0.9)
		Sounds.play("herBrood", { at = at, pitch = 1.5, volume = 0.35 + 0.3 * near })
		if small then
			Effects.ring(at + V(0, 0.4, 0), GREEN, 12, 0.4)
			return
		end
		Effects.ring(at + V(0, 0.4, 0), PALE, 34, 0.5)
		Effects.dome(at, GREEN, 25, 0.45)
		Effects.shake(0.15 + 0.45 * near)
		Sounds.play("landBoom", { at = at, pitch = 1.15, volume = 0.3 + 0.3 * near })
	end,
}

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 0.3, bright = 1.8, ambient = rgb(106, 86, 132), outdoor = rgb(120, 94, 142), top = rgb(255, 196, 140), exposure = 0.08, air = 0.33, haze = 2, airColour = rgb(152, 82, 96), airFade = rgb(50, 26, 86), tint = rgb(255, 246, 240), contrast = 0.14, bloom = 0.5 },
	air = "spirits",
	strike = strike,
	giant = { pet = "owl", coat = "+Haunted", size = 27, way = "fly", pitch = 1.1, far = 222, high = 42, speed = 0.2 },
	giantName = "GHOST OWL",
	aura = "Ghost",
	tune = "tempest",
}

return Sky
