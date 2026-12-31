--!strict
-- A clear spring morning with three blossom trees as big as hills far behind it, and rivers of their petals winding
-- through the air. The flowers that come down make pets Blooming.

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
local PLAIN = Crew.PLAIN
local WHITE = Palette.White
local BLOOM, PALE, DEEP = rgb(255, 178, 202), rgb(255, 224, 232), rgb(255, 146, 180)
local BARK = rgb(116, 74, 78)

-- One tree, `size` times as big as the smallest: a trunk that bends, five arms, and its blossom in great soft heaps,
-- the lower ones in shade.
local HEAPS = {
	{ 0, 168, 0, 88 }, { -46, 146, 10, 74 }, { 48, 150, -6, 78 }, { -84, 122, -4, 62 }, { 86, 124, 8, 64 }, { -20, 134, 38, 70 }, { 26, 128, 42, 66 },
	{ -58, 108, 30, 52 }, { 62, 104, 32, 54 }, { 6, 146, -38, 74 }, { -110, 100, 6, 44 }, { 112, 98, 2, 46 }, { 0, 190, 6, 56 },
}
local function tree(add: SkyKit.Add, turn: number, far: number, size: number)
	local C, HOLD = SkyKit.C, SkyKit.HOLD
	local at = C + V(sin(turn) * far, -44, cos(turn) * far)
	local foot = CFrame.lookAt(at, V(C.X, at.Y, C.Z)) * A(0, math.pi, 0)
	local function limb(a: Vector3, b: Vector3, thick: number)
		local gap = (b - a) * size
		local up = if math.abs(gap.Unit.Y) > 0.9 then V(0, 0, 1) else V(0, 1, 0)
		add(Kit.egg(HOLD, "Bark", V(thick * size, thick * size, gap.Magnitude * 1.45), foot * CFrame.lookAt(a * size + gap / 2, b * size, up), BARK, PLAIN))
	end
	limb(V(0, -6, 0), V(-9, 46, 0), 34)
	limb(V(-9, 40, 0), V(4, 92, 0), 27)
	limb(V(2, 80, 0), V(-4, 140, 0), 20)
	for _, to in { V(-62, 112, 6), V(66, 116, 4), V(-30, 124, 30), V(34, 120, 32) } do
		limb(V(0, 74, 0), to, 12)
	end
	for k, h in HEAPS do
		local wide = h[4]
		local tint = if h[2] > 140 then PALE elseif h[2] > 115 then BLOOM else DEEP
		add(Kit.egg(HOLD, "Blossom", V(wide, wide * 0.72, wide * 0.9) * size, foot * CF(h[1] * size, h[2] * size, h[3] * size) * A(0, k, 0), tint:Lerp(BLOOM, 0.25), PLAIN))
	end
end

local function build(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(255, 255, 255), rgb(255, 238, 242) }, 6, 190, 50, 0, 0.016)
	tree(add, math.pi + 0.56, 330, 1.28)
	tree(add, 1.0, 300, 1.06)
	tree(add, -1.0, 306, 1.14)
end

type Petal = { one: Crew.One, along: number, side: number, up: number, seed: number }
type River = { list: { Petal }, out: number, high: number, wave: number, speed: number, turn: number, times: number }

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		local random = Random.new(14)
		local rivers: { River } = {}
		for k, x in {
			{ count = 82, out = 104, high = 58, wave = 20, speed = 0.15, turn = 0, times = 2 },
			{ count = 66, out = 66, high = 40, wave = 13, speed = -0.2, turn = 1.8, times = 3 },
			{ count = 50, out = 150, high = 88, wave = 24, speed = 0.11, turn = 3.6, times = 2 },
		} do
			local list: { Petal } = {}
			for n = 1, x.count do
				local size = random:NextNumber(0.8, 1.35) * (if k == 3 then 1.3 else 1)
				local tint = ({ BLOOM, PALE, DEEP, BLOOM, WHITE })[n % 5 + 1]
				-- (Thick in the middle of the stream, and a few strays.)
				local wide = random:NextNumber(-1, 1) ^ 3
				list[n] = {
					one = crew.add(function(f)
						Kit.egg(f, "Petal", V(3.4, 0.5, 5) * size, CF(), tint, PLAIN)
					end),
					-- (In three long gusts with gaps between them.)
					along = (n % 3 + (n / x.count) * 0.8) / 3 * TAU, side = wide * 13, up = random:NextNumber(-1, 1) ^ 3 * 8, seed = random:NextNumber(0, 40),
				}
			end
			rivers[k] = { list = list, out = x.out, high = x.high, wave = x.wave, speed = x.speed, turn = x.turn, times = x.times }
		end
		-- The wind itself: long pale streaks in the same streams.
		local winds: { { one: Crew.One, beam: Beam, river: River, along: number } } = {}
		for k = 1, 12 do
			local one, beam = crew.ray(V(0, 0, -34), 1.4, 1.4, WHITE, { 1, 0.6, 0.6, 1 })
			table.insert(winds, { one = one, beam = beam, river = rivers[k % 3 + 1], along = k * 1.7 })
		end

		local function spot(r: River, a: number): Vector3
			local out = r.out + sin(a * r.times + r.turn) * r.wave * 1.3
			return C + V(sin(a) * out, r.high + cos(a * r.times + r.turn * 2) * r.wave, cos(a) * out)
		end
		return function(n)
			local now = n.now
			for _, r in rivers do
				local way = math.sign(r.speed) * 0.05
				for _, p in r.list do
					local a = p.along + now * r.speed + sin(now * 0.31 + p.seed) * 0.05
					local at = spot(r, a)
					local face = CFrame.lookAt(at, spot(r, a + way))
					-- (Round and round the stream as it goes.)
					local roll = now * 0.7 + p.seed * 0.1
					local x, y = p.side * cos(roll) - p.up * sin(roll) * 0.8, p.up * cos(roll) + p.side * sin(roll) * 0.5
					crew.put(p.one, face * CF(x, y, 0) * A(now * 1.9 + p.seed, sin(now + p.seed), now * 1.3 + p.seed))
				end
			end
			for k, w in winds do
				local a = w.along + now * w.river.speed * 1.9
				local at = spot(w.river, a)
				crew.put(w.one, CFrame.lookAt(at, spot(w.river, a + math.sign(w.river.speed) * 0.05)) * CF(sin(k * 2.3) * 14, cos(k * 1.7) * 9, 0))
				crew.glow(w.beam, 0.5 + 0.5 * sin(now * 0.8 + k))
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- What lands: a flower, spinning down with its petals shut, that opens where it comes to rest
---------------------------------------------------------------------------------------------------
local FALLS = 1.8
local main, glow = Palette.Mutation.Blooming.main, Palette.Mutation.Blooming.glow
local strike: Strikes.Kind = {
	falls = FALLS, stays = 3,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.36 else 1
		local far = if small then 16 else 104
		local petals: { { part: Part, turn: number, ring: number } } = {}
		for ring = 1, 3 do
			local count = ({ 8, 6, 5 })[ring]
			for k = 1, count do
				local s = ({ 1, 0.76, 0.5 })[ring] * size
				table.insert(petals, { part = Kit.egg(f, "Petal", V(5, 0.7, 9.4) * s, CF(at), ({ main, main:Lerp(glow, 0.5), glow })[ring], PLAIN), turn = (k + ring * 0.5) / count * TAU, ring = ring })
			end
		end
		local heart = Kit.egg(f, "Heart", V(3, 2.4, 3) * size, CF(at), Palette.Yellow, Crew.LIT)
		local tail = Kit.egg(f, "Trail", V(2.6, 34, 2.6) * size, CF(at), glow, Crew.lit(0.6))
		local pool = Kit.cylinder(f, "Pool", 1, 0.12, CF(at + V(0, 0.08, 0)), main, Crew.lit(1))
		local loose: { { part: Part, way: Vector3, up: number, seed: number } } = {}
		for k = 1, 12 do
			local a = k / 12 * TAU
			table.insert(loose, { part = Kit.egg(f, "Loose", V(1.3, 0.2, 2) * size, CF(at), if k % 2 == 0 then main else glow, Crew.clear(1)), way = V(sin(a), 0, cos(a)) * random:NextNumber(9, 16) * size, up = random:NextNumber(7, 14) * size, seed = random:NextNumber(0, 9) })
		end
		return function(t)
			local k = math.clamp(1 + t / FALLS, 0, 1)
			local x = math.max(0, t)
			local gone = math.clamp((x - 2.1) / 0.8, 0, 1)
			local open = if t < 0 then 0.1 + 0.08 * sin(t * 5) else Effects.pop(math.clamp(x / 0.55, 0, 1))
			local there = CF(at + V(sin(t * 2.6) * 3 * size * (1 - k), far * (1 - k) ^ 1.2 + 0.9 * size, 0)) * A(0, t * (if t < 0 then 7 else 0.5), 0)
			for _, p in petals do
				-- (Shut, they stand up round the heart; open, they lie flat, the inside ones less.)
				local lift = math.rad(80) + (math.rad(({ 6, 30, 54 })[p.ring]) - math.rad(80)) * open
				local long = ({ 4.4, 3.2, 2 })[p.ring] * size
				p.part.CFrame = there * A(0, p.turn, 0) * CF(0, 0, -0.7 * size) * A(lift, 0, 0) * CF(0, 0, -long)
				p.part.Transparency = gone
			end
			heart.CFrame = there * CF(0, 1 * size, 0)
			heart.Transparency = gone
			tail.CFrame = there * CF(0, 19 * size, 0)
			tail.Transparency = if t < 0 then 0.6 else 1
			local wide = 26 * size * Effects.out(math.clamp(x / 0.8, 0, 1)) + 0.1
			pool.Size = V(0.12, wide, wide)
			pool.Transparency = if t < 0 then 1 else 0.62 + 0.38 * math.clamp(x / 2.4, 0, 1)
			for _, p in loose do
				local y = Effects.out(math.min(1, x / 1.2))
				p.part.CFrame = CF(at + p.way * y + V(0, p.up * y - 3.2 * x * x * size + 1, 0)) * A(x * 3 + p.seed, p.seed, x * 2)
				p.part.Transparency = if t < 0 then 1 else math.clamp((x - 1) / 0.8, 0, 1)
			end
		end
	end,
	land = function(at, near, small)
		Effects.sparkle(at + V(0, 2, 0), glow, if small then 14 else 32, if small then 9 else 22, 1.1)
		Sounds.play("bloomLit", { at = at, volume = 0.5 + 0.4 * near })
		if small then
			Effects.ring(at + V(0, 0.4, 0), main, 12, 0.4)
			return
		end
		Effects.ring(at + V(0, 0.4, 0), glow, 34, 0.6)
		Effects.dome(at, main, 22, 0.45)
		Effects.shake(0.1 + 0.25 * near)
		Sounds.play("herPetals", { at = at, volume = 0.4 + 0.3 * near })
	end,
}

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 9.6, bright = 2.7, ambient = rgb(148, 144, 162), outdoor = rgb(168, 162, 178), top = rgb(255, 240, 226), exposure = 0.1, air = 0.25, haze = 1.3, airColour = rgb(255, 232, 236), airFade = rgb(150, 206, 246), tint = rgb(255, 251, 252), contrast = 0.08, bloom = 0.34 },
	air = "petals",
	strike = strike,
	giant = { pet = "fawn", coat = "+Blooming", size = 58, way = "walk", pitch = 1.25, far = 300, high = -54, speed = 0.05 },
	giantName = "BLOSSOM FAWN",
	aura = "Petal",
	tune = "base",
}

return Sky
