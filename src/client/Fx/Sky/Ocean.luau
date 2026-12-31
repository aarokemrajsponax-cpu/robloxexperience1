--!strict
-- Everything's at the bottom of the sea: the top of the water far overhead with the sun coming down through it,
-- kelp as tall as the towers all round, and shoals, mantas and jellyfish over the roofs. Bubbles make pets Bubbly.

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
local WHITE = Palette.White
local FLOOR = -40 -- of the sea
local TOP = 176

-- The water's own top: light, with darker water moving under it, so what's left between is a net of light.
local function surface(add: SkyKit.Add)
	local C, HOLD = SkyKit.C, SkyKit.HOLD
	for k, x in { { 260, 0.35 }, { 470, 0.55 }, { 720, 0.72 } } do
		add(Kit.cylinder(HOLD, "Surface", x[1], 1, CF(C + V(0, TOP + 16 + k * 3, 0)), rgb(70, 206, 214), Crew.lit(x[2])))
	end
	for k = 1, 16 do
		-- (The sun, slanting down.)
		-- (Each is a wide one, with a narrow one in the middle of it.)
		local n = (k + 1) // 2
		local a = n / 8 * TAU + 0.3
		local out = 70 + n % 3 * 52
		local wide = if k % 2 == 0 then 1 else 0.4
		local p, beam = SkyKit.ray("Ray", CF(C + V(sin(a) * out - 34, TOP + 10, cos(a) * out)), V(70, -TOP - 8, 24), (18 + n % 3 * 7) * wide, (46 + n % 2 * 22) * wide, rgb(130, 238, 236), { 0.68, 0.78, 0.9, 1 })
		add(p, { beams = { beam }, wave = n * 1.7 })
	end
end

type Fish = { one: Crew.One, off: Vector3, seed: number }
type Shoal = { list: { Fish }, out: number, high: number, speed: number, turn: number }

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		local random = Random.new(5)

		local cells: { { one: Crew.One, at: Vector3, seed: number } } = {}
		for k = 1, 40 do
			local a, out = k * 2.39996, 52 * math.sqrt(k)
			local wide = random:NextNumber(100, 126)
			table.insert(cells, {
				one = crew.add(function(f)
					Kit.egg(f, "Water", V(wide, 10, wide * 0.84), CF(), rgb(10, 92, 132):Lerp(rgb(30, 138, 166), random:NextNumber()), Crew.clear(0.06))
				end),
				at = V(sin(a) * out, TOP + random:NextNumber(-3, 3), cos(a) * out), seed = random:NextNumber(0, TAU),
			})
		end

		-- Kelp, three stalks to a clump: one great leaf on top of another, swaying more the higher they are.
		type Kelp = { leaves: { Crew.One }, foot: CFrame, long: number, seed: number }
		local kelp: { Kelp } = {}
		for k = 1, 9 do
			local a = k / 9 * TAU + random:NextNumber(-0.16, 0.16)
			local clump = CF(C + V(sin(a) * 250, FLOOR, cos(a) * 250)) * A(0, a, 0)
			for n, x in { { side = 0, long = 47, leaves = 5 }, { side = -25, long = 41, leaves = 4 }, { side = 23, long = 38, leaves = 3 } } do
				local leaves = {}
				for j = 1, x.leaves do
					local wide = 21 - j * 2.6
					leaves[j] = crew.add(function(f)
						Kit.egg(f, "Kelp", V(wide, x.long * 1.4, 4), CF(if j % 2 == 0 then 4 else -4, x.long / 2, 0) * A(0, 0, if j % 2 == 0 then -0.2 else 0.2), if (n + j) % 2 == 0 then rgb(46, 122, 84) else rgb(98, 162, 84), PLAIN)
					end)
				end
				table.insert(kelp, { leaves = leaves, foot = clump * CF(x.side, 0, n * 7), long = x.long * random:NextNumber(0.9, 1.1), seed = k * 1.3 + n })
			end
		end

		local shoals: { Shoal } = {}
		for k, x in {
			{ colour = rgb(255, 158, 74), fin = rgb(255, 226, 140), out = 92, high = 46, speed = 0.17, turn = 0.4 },
			{ colour = rgb(150, 214, 240), fin = rgb(236, 250, 255), out = 128, high = 78, speed = -0.13, turn = 2.6 },
			{ colour = rgb(255, 116, 122), fin = rgb(255, 206, 190), out = 66, high = 60, speed = 0.2, turn = 4.4 },
		} do
			local list = {}
			for n = 1, 12 do
				local size = random:NextNumber(0.8, 1.2)
				list[n] = {
					one = crew.add(function(f)
						Kit.egg(f, "Fish", V(2.6, 5, 9) * size, CF(), x.colour, PLAIN)
						Kit.egg(f, "Tail", V(0.9, 5.4, 3.6) * size, CF(0, 0, 5.4 * size), x.fin, PLAIN)
					end),
					-- (Close together in the middle, and strung out behind.)
					off = V(random:NextNumber(-13, 13), random:NextNumber(-8, 8), (n - 7) * 5.4 + random:NextNumber(-3, 3)), seed = random:NextNumber(0, 9),
				}
			end
			shoals[k] = { list = list, out = x.out, high = x.high, speed = x.speed, turn = x.turn }
		end

		-- Two mantas, gliding right over the houses: dark above, and pale from underneath.
		local mantas: { { body: Crew.One, wings: { Crew.One }, tips: { Crew.One } } } = {}
		for k = 1, 2 do
			local back, under = rgb(34, 62, 108), rgb(206, 232, 240)
			local wings, tips = {}, {}
			for n, side in { -1, 1 } do
				wings[n] = crew.add(function(f)
					Kit.egg(f, "Wing", V(34, 3.4, 25), CF(side * 11, 0, 0) * A(0, side * 0.24, 0), back, PLAIN)
					Kit.egg(f, "Under", V(30, 3, 20), CF(side * 11, -0.8, 0) * A(0, side * 0.24, 0), under, PLAIN)
				end)
				tips[n] = crew.add(function(f)
					Kit.egg(f, "Tip", V(27, 2, 12), CF(side * 9, 0, 3) * A(0, side * -0.5, 0), back, PLAIN)
				end)
			end
			mantas[k] = {
				body = crew.add(function(f)
					Kit.egg(f, "Body", V(15, 6.4, 34), CF(), back, PLAIN)
					Kit.egg(f, "Belly", V(12, 5, 28), CF(0, -1.2, -1), under, PLAIN)
					Kit.egg(f, "Tail", V(1.3, 1.3, 40), CF(0, 0, 32), back, PLAIN)
					for side = -1, 1, 2 do
						Kit.egg(f, "Horn", V(2.4, 2.2, 9), CF(side * 5, 0, -18) * A(0, side * 0.24, 0), back, PLAIN)
					end
				end),
				wings = wings, tips = tips,
			}
		end

		-- Jellyfish, lit from inside.
		local jellies: { { bell: Crew.One, arms: Crew.One, at: Vector3, seed: number } } = {}
		for k = 1, 5 do
			local a = k / 5 * TAU + 0.5
			local colour = if k % 2 == 0 then rgb(196, 150, 255) else rgb(255, 156, 206)
			table.insert(jellies, {
				bell = crew.add(function(f)
					Kit.egg(f, "Bell", V(26, 19, 26), CF(), colour, Crew.lit(0.42))
					Kit.egg(f, "Heart", V(15, 9, 15), CF(0, 1, 0), colour:Lerp(WHITE, 0.6), Crew.lit(0.1))
				end),
				arms = crew.add(function(f)
					for n = 1, 4 do
						local b = n / 4 * TAU
						Kit.egg(f, "Arm", V(1.7, 36 - n % 2 * 10, 1.7), CF(sin(b) * 6.4, -20 + n % 2 * 4, cos(b) * 6.4) * A(cos(b) * -0.08, 0, sin(b) * 0.08), colour:Lerp(WHITE, 0.3), Crew.lit(0.3))
					end
				end),
				at = V(sin(a) * (150 + k % 2 * 40), 66 + k % 3 * 24, cos(a) * (150 + k % 2 * 40)), seed = k * 1.9,
			})
		end

		local bubbles: { { one: Crew.One, at: Vector3, fast: number, seed: number } } = {}
		for k = 1, 14 do
			local size = random:NextNumber(2.4, 6.5)
			local a = k * 2.4
			local out = if k % 2 == 0 then random:NextNumber(24, 110) else random:NextNumber(200, 240)
			table.insert(bubbles, {
				one = crew.add(function(f)
					Kit.ball(f, "Bubble", size, CF(), rgb(206, 250, 255), Crew.lit(0.62))
					Kit.ball(f, "Glint", size * 0.26, CF(-size * 0.2, size * 0.24, 0), WHITE, LIT)
				end),
				at = V(sin(a) * out, 0, cos(a) * out), fast = random:NextNumber(14, 24), seed = random:NextNumber(0, 200),
			})
		end

		return function(n)
			local now = n.now
			for _, c in cells do
				local x = now * 0.42 + c.seed
				crew.put(c.one, CF(C + c.at + V(sin(x) * 15, sin(x * 1.7) * 4, cos(x * 0.8) * 15)) * A(sin(x) * 0.09, x * 0.2, cos(x) * 0.09))
			end
			for _, plant in kelp do
				local cf = plant.foot
				for k, leaf in plant.leaves do
					cf *= A(sin(now * 0.7 + plant.seed - k * 0.5) * 0.1, 0, sin(now * 0.55 + plant.seed * 2 - k * 0.45) * 0.13)
					crew.put(leaf, cf)
					cf *= CF(0, plant.long, 0)
				end
			end
			for _, s in shoals do
				local way = math.sign(s.speed)
				for _, f in s.list do
					-- (Each goes round by itself, a little behind the one in front, up and down as it did.)
					local a = s.turn + now * s.speed - f.off.Z / s.out * way
					local out = s.out + sin(a * 3) * 16 + f.off.X + sin(now * 1.3 + f.seed) * 2
					local at = C + V(sin(a) * out, s.high + sin(a * 2 + s.turn) * 12 + f.off.Y + sin(now * 1.7 + f.seed) * 1.4, cos(a) * out)
					crew.put(f.one, CFrame.lookAt(at, at + V(cos(a), 0.12 * cos(a * 2), -sin(a)) * way) * A(0, sin(now * 9 + f.seed) * 0.2, 0))
				end
			end
			for k, m in mantas do
				local a = now * 0.11 * (if k == 1 then 1 else -1) + k * 2.5
				local out = 96 + k * 26 + sin(now * 0.2 + k) * 14
				local at = C + V(sin(a) * out, 92 + k * 16 + sin(now * 0.5 + k) * 7, cos(a) * out)
				local face = CFrame.lookAt(at, at + V(cos(a), 0, -sin(a)) * (if k == 1 then 1 else -1)) * A(sin(now * 0.5 + k) * 0.1, 0, if k == 1 then 0.2 else -0.2)
				crew.put(m.body, face)
				for j, side in { -1, 1 } do
					local up = sin(now * 1.5 + k) * 0.34
					local wing = face * CF(side * 5, 0, 0) * A(0, 0, side * up)
					crew.put(m.wings[j], wing)
					crew.put(m.tips[j], wing * CF(side * 24, 0, 4) * A(0, 0, side * sin(now * 1.5 + k - 0.7) * 0.5))
				end
			end
			for _, j in jellies do
				-- (Up in a rush, and slowly down again.)
				local x = now * 1.1 + j.seed
				local push = sin(x) + 0.35 * sin(x * 2)
				local at = CF(C + j.at + V(sin(now * 0.13 + j.seed) * 26, push * 6, cos(now * 0.11 + j.seed) * 26)) * A(sin(now * 0.4 + j.seed) * 0.16, 0, cos(now * 0.3 + j.seed) * 0.16)
				crew.put(j.bell, at)
				crew.put(j.arms, at * CF(0, -4 - cos(x) * 2.6, 0) * A(sin(x - 0.8) * 0.1, 0, cos(x - 0.8) * 0.1))
			end
			for _, b in bubbles do
				local y = (now * b.fast + b.seed) % (TOP - 6)
				crew.put(b.one, CF(C + b.at + V(sin(now * 1.4 + b.seed) * 3, y, cos(now * 1.1 + b.seed) * 3)))
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- What lands: a bubble as big as a car, that pops with a splash
---------------------------------------------------------------------------------------------------
local FALLS = 1.7
local sea, foam = Palette.Mutation.Bubbly.main, Palette.Mutation.Bubbly.glow
local strike: Strikes.Kind = {
	falls = FALLS, stays = 2.6,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.36 else 1
		local far = if small then 16 else 124
		local round: { { part: Part, off: Vector3, fade: number } } = {}
		local function add(name: string, across: number, off: Vector3, colour: Color3, look: Kit.Look)
			table.insert(round, { part = Kit.ball(f, name, across * size, CF(at), colour, look), off = off * size, fade = look.fade or 0 })
		end
		add("Bubble", 15, Vector3.zero, foam, { fade = 0.5, shine = 0.25, shadow = false })
		add("Heart", 12.6, Vector3.zero, sea, Crew.lit(0.8))
		add("Glint", 3, V(-3.6, 4.2, 3.4), WHITE, LIT)
		add("Glint", 1.4, V(-5.6, 1.4, 3.6), WHITE, LIT)
		add("Glint", 2, V(3.6, 4.4, -3.6), WHITE, LIT)
		for k = 1, 7 do
			-- (And small ones, strung out over it.)
			local a = k * 2.4
			add("Bubble", random:NextNumber(1.8, 4.2), V(sin(a) * (3 + k), 8 + k * 4.6, cos(a) * (3 + k)), foam, Crew.lit(0.55))
		end
		-- The splash: a crown of water going up and out, and rings.
		local crown: { { part: Part, way: Vector3, up: number } } = {}
		for k = 1, 14 do
			local a = k / 14 * TAU + random:NextNumber(-0.12, 0.12)
			local tall = if k % 2 == 0 then 1 else 0.7
			table.insert(crown, { part = Kit.egg(f, "Splash", V(2.4, 8 * tall, 2.4) * size, CF(at), if k % 3 == 0 then WHITE else foam:Lerp(sea, k % 3 * 0.3), Crew.clear(1)), way = V(sin(a), 0, cos(a)) * random:NextNumber(9, 13) * size, up = random:NextNumber(26, 34) * tall })
		end
		local rings: { Part } = {}
		for k = 1, 3 do
			table.insert(rings, Kit.cylinder(f, "Ring", 1, 0.14, CF(at + V(0, 0.3 + k * 0.08, 0)), if k == 2 then WHITE else sea, Crew.lit(1)))
		end
		return function(t)
			local k = math.clamp(1 + t / FALLS, 0, 1)
			local there = at + V(sin(t * 3) * 4 * (1 - k), far * (1 - k) ^ 1.15 + 7 * k, cos(t * 2.3) * 4 * (1 - k)) * V(size, 1, size)
			for n, p in round do
				p.part.CFrame = CF(there + p.off * (1 + 0.04 * sin(t * 9 + n)))
				p.part.Transparency = if t >= 0 then 1 else p.fade
			end
			for _, w in crown do
				local x = math.max(0, t)
				local y = (w.up * x - 34 * x * x) * size
				local spot = at + w.way * math.min(1, x * 1.3) + V(0, y, 0)
				w.part.CFrame = CFrame.lookAt(spot, spot + w.way + V(0, (w.up - 68 * x) * size, 0)) * A(math.pi / 2, 0, 0)
				w.part.Transparency = if t < 0 or y < -3 then 1 else 0.15 + math.clamp(x - 0.3, 0, 0.85)
			end
			for n, r in rings do
				local y = math.clamp((t - (n - 1) * 0.18) / 1.1, 0, 1)
				local across = (4 + 26 * Effects.out(y)) * size
				r.Size = V(0.14, across, across)
				r.Transparency = if t >= (n - 1) * 0.18 then 0.4 + 0.6 * y else 1
			end
		end
	end,
	land = function(at, near, small)
		Effects.sparkle(at + V(0, 2, 0), foam, if small then 12 else 30, if small then 10 else 24, 0.9)
		Sounds.play("hit_Trout", { at = at, pitch = if small then 1.2 else 0.75, volume = 0.6 + 0.4 * near })
		Sounds.play("pop", { at = at, pitch = 0.6 })
		if small then
			Effects.ring(at + V(0, 0.4, 0), sea, 12, 0.4)
			return
		end
		Effects.dome(at, foam, 26, 0.35)
		Effects.shake(0.1 + 0.3 * near)
	end,
}

local Sky: SkyKit.Sky = {
	build = surface,
	live = live,
	light = { time = 9.4, bright = 1.9, ambient = rgb(64, 122, 146), outdoor = rgb(72, 142, 168), top = rgb(176, 246, 240), exposure = 0.02, air = 0.42, haze = 2.4, airColour = rgb(44, 158, 182), airFade = rgb(8, 88, 136), tint = rgb(226, 250, 255), contrast = 0.12, bloom = 0.5 },
	air = "bubbles",
	strike = strike,
	giant = { pet = "axolotl", coat = "+Bubbly", size = 34, way = "swim", pitch = 0.8, far = 214, high = 60, speed = 0.12 },
	giantName = "REEF AXOLOTL",
	aura = "Sea",
	tune = "cosmos",
}

return Sky
