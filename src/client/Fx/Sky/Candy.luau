--!strict
-- A warm pink evening with clouds of cotton candy, and lollipops and candy canes as tall as towers standing in the
-- sea all round. It rains sweets, and the big ones make pets Candied.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Crew = require(script.Parent.Parent.Crew)
local Effects = require(script.Parent.Parent.Effects)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, TAU = math.sin, math.cos, math.pi * 2
local PLAIN = Crew.PLAIN
local PINK, ROSE, CREAM, MINT, RED = rgb(255, 172, 200), rgb(255, 104, 152), rgb(255, 246, 232), rgb(150, 232, 204), rgb(232, 62, 82)
local FOOT = -42 -- (just under the sea)

-- A lollipop, facing the middle, its swirl going slowly round.
local function lolly(add: SkyKit.Add, turn: number, far: number, high: number, wide: number, one: Color3, two: Color3, speed: number)
	local C, HOLD = SkyKit.C, SkyKit.HOLD
	local at = C + V(sin(turn) * far, high, cos(turn) * far)
	local face = CFrame.lookAt(at, V(C.X, at.Y - 24, C.Z)) * A(math.pi / 2, 0, 0)
	local long = high - FOOT
	add(Kit.cylinder(HOLD, "Stick", wide * 0.085, long, CF(at - V(0, long / 2, 0)), CREAM, PLAIN))
	local how: SkyKit.How = { wheel = speed, axis = face }
	add(Kit.cylinder(HOLD, "Lolly", wide, wide * 0.15, face, one, PLAIN), how)
	add(Kit.cylinder(HOLD, "Rim", wide * 1.05, wide * 0.1, face, two, PLAIN), how)
	for arm = 1, 6 do
		local was: Vector3? = nil
		for k = 0, 3 do
			local x = 0.02 + k * 0.158
			local a = arm / 6 * TAU + x * 3.4
			local spot = V(sin(a), 0, cos(a)) * x * wide
			if was then
				local gap = spot - was
				add(Kit.egg(HOLD, "Swirl", V(wide * (0.045 + k * 0.034), wide * 0.19, gap.Magnitude * 1.95), face * CFrame.lookAt(was + gap / 2, spot), two, PLAIN), how)
			end
			was = spot
		end
	end
end
-- A candy cane: white, with red going round it, and a crook at the top.
local function cane(add: SkyKit.Add, turn: number, far: number, high: number, wide: number, lean: number)
	local C, HOLD = SkyKit.C, SkyKit.HOLD
	local foot = CF(C + V(sin(turn) * far, FOOT, cos(turn) * far)) * A(0, turn + math.pi / 2, 0) * A(0, 0, lean)
	local long = high - FOOT
	add(Kit.cylinder(HOLD, "Cane", wide, long, foot * CF(0, long / 2, 0), CREAM, PLAIN))
	for k = 1, 6 do
		add(Kit.cylinder(HOLD, "Stripe", wide * 1.13, wide * 0.5, foot * CF(0, long * (k - 0.2) / 6, 0) * A(0, 0, 0.42), RED, PLAIN))
	end
	local r = wide * 1.75
	for k = 1, 7 do
		local a = (k - 0.5) / 7 * math.rad(205)
		add(Kit.cylinder(HOLD, "Crook", wide * 1.02, r * math.rad(205) / 7 * 1.3, foot * CF(r - cos(a) * r, long + sin(a) * r, 0) * A(0, 0, -a), if k % 2 == 0 then RED else CREAM, PLAIN))
	end
end

local function build(add: SkyKit.Add)
	local C, HOLD = SkyKit.C, SkyKit.HOLD
	SkyKit.clouds(add, { rgb(255, 176, 206), rgb(255, 236, 228), rgb(255, 206, 204) }, 12, 184, 60, 0, 0.022)
	lolly(add, math.pi + 0.52, 272, 150, 142, ROSE, CREAM, 0.16)
	lolly(add, math.pi - 0.48, 262, 108, 104, MINT, CREAM, -0.2)
	lolly(add, 1.36, 268, 138, 126, CREAM, RED, 0.18)
	lolly(add, 0.08, 272, 146, 136, PINK, rgb(255, 250, 244), -0.16)
	lolly(add, -1.2, 264, 122, 114, MINT, ROSE, 0.2)
	cane(add, math.pi + 0.04, 276, 148, 21, -0.08)
	cane(add, 2.02, 258, 112, 18, 0.1)
	cane(add, 0.72, 260, 126, 19, -0.08)
	cane(add, -0.54, 262, 106, 18, 0.08)
	cane(add, -1.92, 266, 130, 19, -0.1)
	for k = 1, 9 do
		-- (Gumdrops, at their feet.)
		local a = k / 9 * TAU + 0.2
		local wide = 46 + k % 3 * 12
		add(Kit.egg(HOLD, "Gumdrop", V(wide, wide * 1.3, wide), CF(C + V(sin(a) * 268, FOOT + 6, cos(a) * 268)), ({ ROSE, MINT, rgb(255, 214, 150) })[k % 3 + 1], { shine = 0.08, shadow = false }))
	end
end

-- A sweet in its wrapper, along its own X.
local function wrapped(f: Instance, size: number, colour: Color3, stripe: Color3)
	Kit.ball(f, "Sweet", size, CF(), colour, { shine = 0.1, shadow = false })
	for side = -1, 1, 2 do
		Kit.egg(f, "Wrapper", V(size * 0.62, size * 0.8, size * 0.2), CF(side * size * 0.66, 0, 0), stripe, PLAIN)
	end
end

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	return Crew.start(folder, function(crew)
		local C = SkyKit.C
		local random = Random.new(8)
		type Drop = { one: Crew.One, at: Vector3, fall: number, seed: number, spin: number }
		local rain: { Drop } = {}
		for k = 1, 36 do
			local size = random:NextNumber(4.4, 7.4)
			local a, out = random:NextNumber(0, TAU), 20 + 170 * math.sqrt(random:NextNumber())
			local colour = ({ ROSE, MINT, CREAM, PINK, RED })[k % 5 + 1]
			table.insert(rain, {
				one = crew.add(function(f)
					if k % 3 == 0 then
						wrapped(f, size, colour, if colour == CREAM then ROSE else CREAM)
					elseif k % 3 == 1 then
						Kit.egg(f, "Bean", V(size * 1.6, size * 0.85, size * 0.9), CF(), colour, { shine = 0.14, shadow = false })
					else
						Kit.cylinder(f, "Mint", size * 1.35, size * 0.5, CF(), CREAM, PLAIN)
						Kit.cylinder(f, "Mint", size * 0.9, size * 0.56, CF(), if colour == CREAM then RED else colour, PLAIN)
					end
				end),
				at = V(sin(a) * out, 0, cos(a) * out), fall = random:NextNumber(17, 28), seed = random:NextNumber(0, 200), spin = random:NextNumber(-2.4, 2.4),
			})
		end
		return function(n)
			for _, d in rain do
				local y = 150 - (n.now * d.fall + d.seed) % 150
				crew.put(d.one, CF(C + d.at + V(sin(n.now * 0.6 + d.seed) * 5, y, 0)) * A(n.now * d.spin + d.seed, d.seed, n.now * d.spin * 0.7))
				crew.hide(d.one, math.clamp((y - 132) / 18, 0, 1))
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- What lands: a sweet as big as a car, still in its wrapper, that bursts
---------------------------------------------------------------------------------------------------
local FALLS = 1.3
local strike: Strikes.Kind = {
	falls = FALLS, stays = 2.8,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.34 else 1
		local far = if small then 16 else 140
		local colour = ({ ROSE, MINT, RED })[seed % 3 + 1]
		local parts: { { part: Part, off: CFrame } } = {}
		local function add(p: Part, off: CFrame)
			table.insert(parts, { part = p, off = off })
		end
		add(Kit.ball(f, "Sweet", 11 * size, CF(at), colour, { shine = 0.12, shadow = false }), CF())
		for k = -1, 1 do
			-- (Round it, like a ball that's been painted.)
			local r = math.sqrt(1 - (k * 0.5) ^ 2) * 11.3 * size
			add(Kit.cylinder(f, "Stripe", r, 1.5 * size, CF(at), CREAM, PLAIN), CF(k * 2.75 * size, 0, 0))
		end
		for side = -1, 1, 2 do
			for k = -1, 1 do
				add(Kit.egg(f, "Wrapper", V(7.4, 4, 1.3) * size, CF(at), if k == 0 then CREAM else colour:Lerp(CREAM, 0.45), PLAIN), CF(side * 8.4 * size, k * 2.3 * size, 0) * A(k * 0.6, 0, side * k * 0.42))
			end
		end
		local tail = Kit.egg(f, "Trail", V(5, 40, 5) * size, CF(at), PINK, Crew.lit(0.62))
		-- What was in it, and a pool of icing.
		local out: { { part: Part, way: Vector3, up: number, spin: number } } = {}
		for k = 1, 12 do
			local a = k / 12 * TAU + random:NextNumber(-0.2, 0.2)
			local s = random:NextNumber(1.3, 2.2) * size
			local tint = ({ ROSE, CREAM, MINT, RED })[k % 4 + 1]
			local p = if k % 2 == 0 then Kit.egg(f, "Bean", V(s * 1.6, s * 0.9, s), CF(at), tint, { shine = 0.1, fade = 1, shadow = false }) else Kit.ball(f, "Drop", s, CF(at), tint, { shine = 0.1, fade = 1, shadow = false })
			table.insert(out, { part = p, way = V(sin(a), 0, cos(a)) * random:NextNumber(8, 15) * size, up = random:NextNumber(26, 40), spin = random:NextNumber(-9, 9) })
		end
		local pool: { { part: Part, wide: number } } = {}
		for k = 0, 7 do
			local a = k / 7 * TAU
			local wide = (if k == 0 then 13 else random:NextNumber(4.5, 7)) * size
			local spot = if k == 0 then at else at + V(sin(a), 0, cos(a)) * 6.2 * size
			table.insert(pool, { part = Kit.cylinder(f, "Icing", 1, 0.12, CF(spot + V(0, 0.08 + k * 0.012, 0)), PINK, Crew.clear(1)), wide = wide })
		end
		return function(t)
			local k = math.clamp(1 + t / FALLS, 0, 1)
			local there = CF(at + V(0, far * (1 - k * k) + 5 * size, 0)) * A(0, seed, 0) * A(t * 5, 0, 0.3)
			for _, p in parts do
				p.part.CFrame = there * p.off
				p.part.Transparency = if t >= 0 then 1 else 0
			end
			tail.CFrame = CF(there.Position + V(0, 21 * size, 0))
			tail.Transparency = if t >= 0 then 1 else 0.62
			local x = math.max(0, t)
			for _, p in out do
				-- (Up, down, and one bounce.)
				local down = p.up / 34
				local y = if x < down then p.up * x - 34 * x * x else math.max(0, p.up * 0.4 * (x - down) - 34 * (x - down) ^ 2)
				p.part.CFrame = CF(at + p.way * math.min(1.2, x) + V(0, (y + 0.8) * size, 0)) * A(p.spin * math.min(1.2, x), 0, p.spin * 0.6 * math.min(1.2, x))
				p.part.Transparency = if t < 0 then 1 else math.clamp((x - 1.9) / 0.7, 0, 1)
			end
			local grown = Effects.out(math.clamp(x / 0.3, 0, 1))
			for _, p in pool do
				local wide = math.max(0.1, p.wide * grown)
				p.part.Size = V(0.12, wide, wide)
				p.part.Transparency = if t < 0 then 1 else 0.1 + math.clamp((x - 1.3) / 1.2, 0, 0.9)
			end
		end
	end,
	land = function(at, near, small)
		Effects.sparkle(at + V(0, 2, 0), PINK, if small then 12 else 28, if small then 10 else 24, 0.8)
		Sounds.play("hit_Lolly", { at = at, pitch = if small then 1.2 else 0.8, volume = 0.6 + 0.4 * near })
		if small then
			Effects.ring(at + V(0, 0.4, 0), ROSE, 12, 0.4)
			return
		end
		Effects.dome(at, PINK, 24, 0.35)
		Effects.ring(at + V(0, 0.4, 0), CREAM, 32, 0.45)
		Effects.shake(0.15 + 0.5 * near)
		Sounds.play("landBoom", { at = at, pitch = 1.3, volume = 0.3 + 0.3 * near })
	end,
}

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 16.9, bright = 2.5, ambient = rgb(168, 130, 146), outdoor = rgb(190, 146, 160), top = rgb(255, 224, 204), exposure = 0.06, air = 0.27, haze = 1.7, airColour = rgb(255, 224, 204), airFade = rgb(252, 166, 192), tint = rgb(255, 247, 246), contrast = 0.09, bloom = 0.36 },
	air = "sparks",
	strike = strike,
	giant = { pet = "bear", coat = "+Candied", size = 56, way = "walk", pitch = 1, far = 300, high = -52, speed = 0.05 },
	giantName = "CANDY BEAR",
	aura = "Sugar",
	tune = "rush",
}

return Sky
