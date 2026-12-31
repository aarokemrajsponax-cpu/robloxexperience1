--!strict
-- Fireworks from one side of the sky to the other: rockets going up off the sea in rows, and balls, rings, hearts,
-- palms and golden willows opening over it, thicker and thicker to the end. What goes off when is all worked out from
-- how long it lasts, so everybody has the same show; and there's one box of sparks, used over and over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Crew = require(script.Parent.Parent.Crew)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, TAU = math.sin, math.cos, math.pi * 2
local GOLD, ROSE, BLUE, PALE = rgb(255, 178, 60), rgb(255, 78, 122), rgb(84, 150, 255), rgb(255, 238, 206)

local SHELLS, SPARKS, ROCKETS = 8, 34, 12
local RISE = 1.15 -- seconds from the sea to where it opens
local LAST = 7 -- seconds of everything at once, at the end

-- Each spark of a shell: which way it goes and how far (of the shell's size), how soon, and which of its two colours
-- it is. `lie`: which way it lies, for the ones that draw a line (the rest point where they're going). In the shell's
-- own space: it looks along -Z at whoever's in the middle.
type Spark = { way: Vector3, wait: number, second: boolean, lie: Vector3? }
-- (`streak`: how big one spark is.)
type Shape = { sparks: { Spark }, life: number, drop: number, size: number, streak: Vector3 }
local function ball(k: number, count: number): Vector3
	local y = 1 - (k - 0.5) / count * 2
	local r, a = math.sqrt(1 - y * y), k * 2.39996
	return V(cos(a) * r, y, sin(a) * r)
end
local SHAPES: { [string]: Shape } = {}
local function shape(name: string, life: number, drop: number, size: number, streak: Vector3, spark: (k: number) -> Spark)
	local sparks = {}
	for k = 1, SPARKS do
		sparks[k] = spark(k)
	end
	SHAPES[name] = { sparks = sparks, life = life, drop = drop, size = size, streak = streak }
end
shape("Ball", 2.7, 9, 98, V(4.4, 4.4, 44), function(k)
	return if k <= 25 then { way = ball(k, 25), wait = 0, second = false } else { way = ball(k - 25, 9) * 0.45, wait = 0, second = true }
end)
shape("Ring", 2.6, 7, 98, V(4.6, 4.6, 32), function(k)
	if k <= 24 then
		local a = k / 24 * TAU
		return { way = A(0.95, 0, 0.3) * V(cos(a), 0, sin(a)), wait = 0, second = false, lie = A(0.95, 0, 0.3) * V(-sin(a), 0, cos(a)) }
	end
	return { way = ball(k - 24, 10) * 0.42, wait = 0, second = true }
end)
shape("Heart", 2.9, 5, 88, V(4.8, 4.8, 28), function(k)
	if k <= 28 then
		local a = (k - 0.5) / 28 * TAU
		local function on(x: number): Vector3
			return V(16 * sin(x) ^ 3, 13 * cos(x) - 5 * cos(2 * x) - 2 * cos(3 * x) - cos(4 * x) + 2, 0) / 15
		end
		return { way = on(a), wait = 0, second = false, lie = (on(a + 0.05) - on(a - 0.05)).Unit }
	end
	return { way = ball(k - 28, 6) * 0.3, wait = 0, second = true }
end)
shape("Willow", 3.6, 17, 100, V(3.6, 3.6, 58), function(k)
	local way = ball(k, SPARKS)
	return { way = V(way.X, way.Y * 0.62 + 0.3, way.Z) * (if k % 2 == 0 then 1 else 0.72), wait = 0, second = k % 5 == 0 }
end)
shape("Palm", 3, 15, 104, V(5, 5, 34), function(k)
	if k <= 28 then
		local a, n = (k - 1) // 4 / 7 * TAU + 0.3, (k - 1) % 4
		return { way = V(cos(a), 0.72, sin(a)) * (0.52 + n * 0.16), wait = 0, second = n == 3 }
	end
	return { way = V(0, (k - 28) * -0.14, 0), wait = 0, second = true }
end)
-- (A row of small ones, one after another.)
shape("Row", 2.6, 6, 1, V(4.4, 4.4, 26), function(k)
	local n, j = (k - 1) // 5, (k - 1) % 5
	local a = j / 5 * TAU + n
	return { way = if k > 30 then Vector3.zero else V(cos(a), sin(a), 0) * 32, wait = n * 0.15, second = n % 2 == 1 }
end)

type Shell = { at: number, slot: number, name: string, face: CFrame, one: Color3, two: Color3, spots: { Vector3 }?, loud: number }
type Rocket = { from: number, to: number, slot: number, foot: Vector3, spot: Vector3, seed: number }

-- The whole show: `long` seconds of it.
local function plan(long: number): ({ Shell }, { Rocket })
	local C = SkyKit.C
	local random = Random.new(41)
	local shells: { Shell }, rockets: { Rocket } = {}, {}
	local free, ready = table.create(SHELLS, -10), table.create(ROCKETS, -10)
	local function rocket(at: number, spot: Vector3)
		for k = 1, ROCKETS do
			if ready[k] <= at - RISE then
				ready[k] = at + 0.05
				local out = (spot - C) * V(1, 0, 1)
				table.insert(rockets, { from = at - RISE, to = at, slot = k, foot = C + out * 1.12 + V(0, -36, 0), spot = spot, seed = random:NextNumber(0, 9) })
				return
			end
		end
	end
	local function shell(at: number, name: string, turn: number, high: number, one: Color3, two: Color3, far: number?)
		for k = 1, SHELLS do
			if free[k] <= at then
				local out = far or 236
				local spot = C + V(sin(turn) * out, high, cos(turn) * out)
				local face = CFrame.lookAt(spot, V(C.X, high - 24, C.Z))
				free[k] = at + SHAPES[name].life + (if name == "Row" then 0.9 else 0.1)
				local spots: { Vector3 }? = nil
				if name == "Row" then
					local list = {}
					for n = 0, 5 do
						local a = turn + (n - 2.5) * 0.27
						list[n + 1] = C + V(sin(a) * out, high + sin(n / 5 * math.pi) * 34, cos(a) * out)
						rocket(at + n * 0.15, list[n + 1])
					end
					spots = list
				else
					rocket(at, spot)
				end
				table.insert(shells, { at = at, slot = k, name = name, face = face, one = one, two = two, spots = spots, loud = if name == "Row" then 0.6 else 1 })
				return
			end
		end
	end
	-- Three to open with; then one figure after another, each somewhere else in the sky and its answer across from it.
	shell(RISE + 0.1, "Ball", math.pi, 150, GOLD, PALE)
	shell(RISE + 0.5, "Ball", math.pi - 0.66, 116, ROSE, PALE)
	shell(RISE + 0.5, "Ball", math.pi + 0.66, 116, ROSE, PALE)
	shell(RISE + 0.9, "Ball", 0, 146, GOLD, PALE)
	local t, turn, n = RISE + 2.6, 1.1, 0
	while t < long - LAST do
		n += 1
		local figure = (n - 1) % 6
		if figure == 0 then
			shell(t, "Row", turn, 78, GOLD, BLUE)
			shell(t + 0.2, "Row", turn + math.pi, 78, GOLD, BLUE)
		elseif figure == 1 then
			shell(t, "Ring", turn - 0.34, 132, BLUE, PALE)
			shell(t + 0.35, "Ring", turn + 0.34, 132, BLUE, PALE)
			shell(t + 0.2, "Ball", turn + math.pi, 146, ROSE, GOLD)
		elseif figure == 2 then
			shell(t, "Willow", turn, 176, GOLD, PALE)
			shell(t + 0.5, "Willow", turn + math.pi, 176, GOLD, PALE)
		elseif figure == 3 then
			shell(t, "Heart", turn, 136, ROSE, PALE)
			shell(t + 0.3, "Heart", turn + math.pi, 136, ROSE, PALE)
		elseif figure == 4 then
			for k = -1, 1 do
				shell(t + math.abs(k) * 0.35, "Palm", turn + k * 0.62, 118 - math.abs(k) * 20, GOLD, ROSE)
			end
		else
			for k = 0, 3 do
				shell(t + k * 0.35, "Ball", turn + k * TAU / 4, 136, if k % 2 == 0 then BLUE else ROSE, PALE)
			end
		end
		turn += 1.9
		-- (Slow to begin with, and quicker as it goes.)
		t += 2.2 - 0.8 * t / long
	end
	-- And everything there is, right round.
	local names = { "Ball", "Ring", "Palm", "Ball", "Willow", "Heart" }
	t, n = math.max(t, long - LAST), 0
	while t < long - 0.6 do
		n += 1
		shell(t, names[n % #names + 1], n * 2.39996, 108 + n * 29 % 68, ({ GOLD, ROSE, BLUE, PALE })[n % 4 + 1], if n % 4 == 3 then GOLD else PALE)
		t += 0.35 -- (under three a second: easy on the eyes)
	end
	return shells, rockets
end

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		type Box = { sparks: { Crew.One }, parts: { Part }, flash: Crew.One, sea: Crew.One, lit: Part, on: Shell? }
		local boxes: { Box } = {}
		for k = 1, SHELLS do
			local parts: { Part } = {}
			local sparks = {}
			for j = 1, SPARKS do
				sparks[j] = crew.add(function(f)
					parts[j] = Kit.egg(f, "Spark", V(4.6, 4.6, 30), CF(), GOLD, Crew.LIT)
				end)
			end
			local lit: Part? = nil
			boxes[k] = {
				sparks = sparks, parts = parts,
				flash = crew.add(function(f)
					Kit.ball(f, "Flash", 34, CF(), PALE, Crew.lit(0.2))
				end),
				-- (And its light on the water.)
				sea = crew.add(function(f)
					lit = Kit.egg(f, "Water", V(150, 0.4, 62), CF(), GOLD, Crew.lit(0.35))
				end),
				lit = lit :: Part, on = nil,
			}
		end
		local tails: { { one: Crew.One, beam: Beam } } = {}
		for k = 1, ROCKETS do
			local glow: Beam? = nil
			local one = crew.add(function(f)
				local p, beam = SkyKit.ray("Ray", CF(), V(0, 0, 46), 3, 0.6, rgb(255, 206, 130), { 0.1, 0.45, 1 })
				p.Parent, glow = f, beam
				Kit.egg(f, "Rocket", V(2.6, 2.6, 7), CF(), PALE, Crew.LIT)
			end)
			tails[k] = { one = one, beam = glow :: Beam }
		end
		-- The ground under it all, lit by whatever's just gone off: softly, up and down again.
		local wash: Part? = nil
		local ground = crew.add(function(f)
			wash = Kit.cylinder(f, "Wash", 212, 0.1, CF(C + V(0, 0.48, 0)), GOLD, Crew.lit(0))
		end)
		crew.put(ground, CF())
		local lamp = Kit.light(wash :: Part, GOLD, 0, 60)

		local shells: { Shell }, rockets: { Rocket } = {}, {}
		local long, last = 0, -1
		local AWAY = CF(C + V(0, -400, 0))
		return function(n)
			if n.long ~= long then
				long, last = n.long, n.t
				shells, rockets = plan(long)
			end
			local t = n.t
			local on: { [number]: Shell } = {}
			local glow, tint = 0, GOLD
			for k, s in shells do
				local age = t - s.at
				if n.calm and k % 2 == 0 then
					continue
				end
				if age >= 0 and age < SHAPES[s.name].life + 0.8 then
					on[s.slot] = s
					local much = math.exp(-age * 2.6) * math.min(1, age * 9) * s.loud
					glow += much
					tint = tint:Lerp(s.one, math.min(1, much))
				end
				if s.at > last and s.at <= t and t - last < 1 and n.here > 0.4 then
					Sounds.play("landBoom", { pitch = 1.15 + k % 5 * 0.12, volume = 0.16 * s.loud })
				end
			end
			last = t
			for k, box in boxes do
				local s = on[k]
				if not s then
					if box.on then
						box.on = nil
						for _, one in box.sparks do
							crew.hide(one, 1)
							crew.put(one, AWAY)
						end
						crew.hide(box.flash, 1)
						crew.hide(box.sea, 1)
					elseif last < 0.2 then
						crew.hide(box.flash, 1)
						crew.hide(box.sea, 1)
					end
					continue
				end
				local how = SHAPES[s.name]
				if box.on ~= s then
					box.on = s
					for j, p in box.parts do
						p.Color = if how.sparks[j].second then s.two else s.one
						p.Size = how.streak
					end
					box.lit.Color = s.one
				end
				local age = t - s.at
				local long_ = how.life
				for j, one in box.sparks do
					local spark = how.sparks[j]
					local x = age - spark.wait
					if x < 0 or x >= long_ or spark.way == Vector3.zero then
						crew.hide(one, 1)
						continue
					end
					-- (Out in a rush, held by the air, and then down.)
					local held = math.exp(-x * 2.8)
					local way = s.face:VectorToWorldSpace(spark.way) * how.size
					local from = if s.spots then s.spots[(j - 1) // 5 + 1] else s.face.Position
					local at = from + way * (1 - held) - V(0, how.drop * x * x * 0.5, 0)
					local going = way * 2.8 * held - V(0, how.drop * x, 0)
					local lie = if spark.lie then s.face:VectorToWorldSpace(spark.lie) else going
					crew.put(one, if lie.Magnitude > 0.5 then CFrame.lookAt(at, at + lie) else CF(at))
					local fade = math.clamp((x / long_ - 0.5) / 0.5, 0, 1)
					-- (A willow's sparks go out one by one.)
					crew.hide(one, if s.name == "Willow" and x > 1.6 and sin(x * 13 + j * 2.1) < -0.35 then 0.8 else fade * fade)
				end
				crew.put(box.flash, s.face)
				crew.hide(box.flash, if s.spots then 1 else math.clamp(age / 0.6, 0, 1))
				local flat = s.face.Position * V(1, 0, 1)
				crew.put(box.sea, CFrame.lookAt(flat + V(0, C.Y - 38.4, 0), V(C.X, C.Y - 38.4, C.Z)))
				crew.hide(box.sea, if n.place == "home" then 1 - math.exp(-age * 1.5) * math.min(1, age * 8) * s.loud else 1)
			end
			local busy: { [number]: boolean } = {}
			for _, r in rockets do
				if t >= r.from and t < r.to then
					busy[r.slot] = true
					local x = (t - r.from) / (r.to - r.from)
					local up = 1 - (1 - x) ^ 1.7
					local at = r.foot:Lerp(r.spot, up) + V(sin(x * 9 + r.seed) * 2 * (1 - x), 0, 0)
					crew.put(tails[r.slot].one, CFrame.lookAt(at, at + (r.spot - r.foot), V(0, 0, 1)))
					crew.hide(tails[r.slot].one, math.clamp((x - 0.86) / 0.14, 0, 1))
					crew.glow(tails[r.slot].beam, 2 * (1 - x * 0.6))
				end
			end
			for k, r in tails do
				if not busy[k] then
					crew.hide(r.one, 1)
					crew.glow(r.beam, 0)
				end
			end
			glow = math.min(1, glow) * (if n.calm then 0.4 else 1)
			crew.hide(ground, 1 - glow * 0.07)
			local w = wash :: Part
			w.Color = tint
			lamp.Color, lamp.Brightness = tint, glow * 1.4 * n.here
		end
	end)
end

local Sky: SkyKit.Sky = {
	build = function() end,
	live = live,
	light = { time = 0.2, bright = 1.6, ambient = rgb(86, 94, 148), outdoor = rgb(96, 106, 164), top = rgb(196, 206, 255), exposure = 0.1, air = 0.22, haze = 0.8, airColour = rgb(52, 72, 150), airFade = rgb(22, 34, 104), tint = rgb(246, 248, 255), contrast = 0.13, bloom = 0.55 },
	air = "sparks",
	aura = "Royal",
	tune = "rush",
}

return Sky
