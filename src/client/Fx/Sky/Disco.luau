--!strict
-- The night's a dance floor: a mirror ball the size of a house let down on a cable, coloured lights sweeping slowly
-- round from it, and a wall of music standing in the sea. Money comes down on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Crew = require(script.Parent.Parent.Crew)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, TAU = math.sin, math.cos, math.pi * 2
local PLAIN = Crew.PLAIN
local PINK, VIOLET, BLUE, GOLD = rgb(255, 72, 168), rgb(140, 84, 255), rgb(52, 170, 255), rgb(255, 190, 84)
local HUES = { PINK, VIOLET, BLUE, GOLD }
local BALL, HIGH = 31, 118 -- how big it is (half of it), and how high it hangs
local BARS, FAR = 40, 268
local BEAT = 1 -- a second: slow enough to be easy on the eyes

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		local random = Random.new(6)

		local cable = crew.add(function(f)
			Kit.cylinder(f, "Cable", 1.6, 260, CF(0, BALL + 134, 0), rgb(70, 62, 104), PLAIN)
			Kit.cylinder(f, "Cap", 15, 7, CF(0, BALL + 1.5, 0), GOLD, { shine = 0.25, shadow = false })
			Kit.cylinder(f, "Cap", 7, 7, CF(0, BALL + 7, 0), GOLD, { shine = 0.25, shadow = false })
		end)
		local ball = crew.add(function(f)
			Kit.ball(f, "Ball", BALL * 2 - 1, CF(), rgb(66, 58, 112), PLAIN)
			for row = -3, 3 do
				local up = row * math.rad(23.5)
				local count = math.max(5, math.floor(17 * cos(up) + 0.5))
				for k = 1, count do
					local a = (k + row % 2 * 0.5) / count * TAU
					local at = V(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * BALL
					local lit = random:NextNumber() < 0.24
					local side = BALL * 0.35
					Kit.block(f, "Mirror", V(side, side, 1.4), CFrame.lookAt(at, at * 2), if lit then ({ Palette.White, PINK, BLUE })[k % 3 + 1]:Lerp(Palette.White, 0.45) else rgb(196, 190, 232), if lit then Crew.LIT else { shine = 0.45, shadow = false })
				end
			end
		end)

		-- The lights from it: each on one spot of the ground, that goes for a slow walk.
		type Lamp = { one: Crew.One, beam: Beam, pool: Crew.One, turn: number, seed: number }
		local lamps: { Lamp } = {}
		for k = 1, 16 do
			local colour = HUES[k % 4 + 1]
			local one, beam = crew.ray(V(0, 0, -250), 4, 24, colour, { 0.35, 0.62, 0.82, 0.95 })
			lamps[k] = {
				one = one, beam = beam, turn = k / 16 * TAU, seed = k * 1.7,
				pool = crew.add(function(f)
					Kit.cylinder(f, "Pool", 24, 0.1, CF(), colour, Crew.lit(0.72))
					Kit.cylinder(f, "Pool", 15, 0.14, CF(), colour, Crew.lit(0.6))
				end),
			}
		end
		-- And the little ones its mirrors throw, all going round together.
		local flecks: { { one: Crew.One, out: number, turn: number } } = {}
		for k = 1, 26 do
			flecks[k] = {
				one = crew.add(function(f)
					Kit.egg(f, "Fleck", V(3.4, 0.12, 5.2), CF(), HUES[k % 4 + 1]:Lerp(Palette.White, 0.5), Crew.lit(0.3))
				end),
				out = 22 + (k * 37) % 88, turn = k * 2.39996,
			}
		end
		local ring = crew.add(function(f)
			Kit.ring(f, "Floor", 106, 1.5, 0.16, CF(), { PINK, PINK, VIOLET, VIOLET, BLUE, BLUE, VIOLET, VIOLET }, 32, Crew.LIT)
		end)

		-- The wall of music: bars that go up and down with the beat, each with a gold one resting on top of it that's
		-- slower to come down.
		type Bar = { body: Crew.One, top: Crew.One, foot: CFrame, high: number, seed: number }
		local bars: { Bar } = {}
		for k = 1, BARS do
			local a = k / BARS * TAU
			local x = (k / BARS * 4) % 2
			local hue = if x < 1 then PINK:Lerp(VIOLET, math.min(1, x * 1.4)) else BLUE:Lerp(VIOLET, math.max(0, x * 1.4 - 1.8))
			local at = C + V(sin(a) * FAR, 0, cos(a) * FAR)
			bars[k] = {
				body = crew.add(function(f)
					Kit.block(f, "Bar", V(29, 190, 6), CF(0, -95, 0), hue:Lerp(rgb(20, 10, 60), 0.18), Crew.lit(0.12))
				end),
				top = crew.add(function(f)
					Kit.block(f, "Top", V(29, 5, 6), CF(0, 5, 0), GOLD, Crew.LIT)
				end),
				foot = CFrame.lookAt(at, V(C.X, at.Y, C.Z)), high = 0, seed = k * 1.9,
			}
		end
		-- Behind it, light standing up into the sky.
		local masts: { { one: Crew.One, beam: Beam, foot: CFrame, seed: number } } = {}
		for k = 1, 10 do
			local a = (k + 0.5) / 10 * TAU
			local one, beam = crew.ray(V(0, 330, 0), 9, 34, HUES[k % 3 + 1], { 0.35, 0.6, 0.8, 1 })
			local at = C + V(sin(a) * (FAR + 24), -30, cos(a) * (FAR + 24))
			masts[k] = { one = one, beam = beam, foot = CFrame.lookAt(at, V(C.X, at.Y, C.Z)), seed = k * 2.1 }
		end

		return function(n)
			local now = n.now
			local pump = 0.5 + 0.5 * cos(now * BEAT * TAU)
			-- (Down on its cable as the night comes, and up again with it.)
			local mid = C + V(0, HIGH + (1 - n.here) * 170, 0)
			crew.put(cable, CF(mid))
			crew.put(ball, CF(mid) * A(0, now * 0.3, 0))
			for k, l in lamps do
				local a = l.turn + now * (if k % 2 == 0 then 0.13 else -0.1)
				local out = 86 + 52 * sin(now * 0.23 + l.seed)
				local foot = C + V(sin(a) * out, 0.55, cos(a) * out)
				crew.put(l.one, CFrame.lookAt(mid, foot))
				crew.put(l.pool, CF(foot + V(0, k * 0.012, 0)))
				crew.glow(l.beam, 0.8 + 0.25 * pump)
			end
			for _, s in flecks do
				local a = s.turn + now * 0.3
				crew.put(s.one, CF(C + V(sin(a) * s.out, 0.62, cos(a) * s.out)) * A(0, a, 0))
			end
			crew.put(ring, CF(C + V(0, 0.5, 0)) * A(0, now * 0.12, 0))
			for _, b in bars do
				local much = 0.5 + 0.5 * sin(now * 0.8 + b.seed) * sin(now * 0.37 + b.seed * 2.3)
				local want = 34 + 104 * much * (0.62 + 0.38 * cos((now * BEAT + b.seed * 0.03) * TAU))
				b.high = math.max(want, b.high - 1.1)
				crew.put(b.body, b.foot * CF(0, want * n.here, 0))
				crew.put(b.top, b.foot * CF(0, b.high * n.here, 0))
			end
			for k, m in masts do
				crew.put(m.one, m.foot * A(-0.16 + 0.12 * sin(now * 0.31 + m.seed), 0, 0.34 * sin(now * 0.24 + m.seed)))
				crew.glow(m.beam, 0.7 + 0.3 * pump * (k % 2) + 0.3 * (1 - pump) * ((k + 1) % 2))
			end
		end
	end)
end

local Sky: SkyKit.Sky = {
	build = function() end,
	live = live,
	light = { time = 0.4, bright = 1.6, ambient = rgb(98, 82, 150), outdoor = rgb(108, 90, 166), top = rgb(236, 176, 255), exposure = 0.12, air = 0.25, haze = 1.2, airColour = rgb(92, 48, 150), airFade = rgb(42, 22, 100), tint = rgb(252, 244, 255), contrast = 0.14, bloom = 0.55 },
	air = "sparks",
	giant = { pet = "panda", coat = "", size = 48, way = "hop", pitch = 1.3, far = 262, high = -46, speed = 0.4 },
	giantName = "DISCO PANDA",
	aura = "Party",
	tune = "rush",
}

return Sky
