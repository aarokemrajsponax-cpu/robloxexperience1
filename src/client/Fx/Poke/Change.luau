--!strict
-- The owner's pokes that do something to everybody: thrown sky high, the lights out, frozen where they stand; and
-- the twists, a minute each. (What a twist does to a body is the server's, Services/Pokes: these are what you
-- see of it round about, and stay for as long as it does.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local PokeKit = require(script.Parent.Parent.PokeKit)
local Effects = require(script.Parent.Parent.Effects)
local Sounds = require(script.Parent.Parent.Sounds)
local Poses = require(script.Parent.Parent.Parent.Controllers.Poses)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE, GOLD = Palette.White, Palette.Gold
local AWAY = CF(0, -440, 0)
local SOFT: Kit.Look = { shadow = false }
local FLAT = A(0, 0, math.pi / 2) -- (a cylinder lies along its own X)
local smooth, out = PokeKit.smooth, Effects.out
local FEET = V(0, 2.8, 0)

local Change: { [string]: PokeKit.Poke } = {}

local function lit(fade: number): Kit.Look
	return { material = NEON, fade = fade, shadow = false }
end
-- Something goes off at everybody's feet.
local function each(s: PokeKit.Stage, fn: (at: Vector3, p: PokeKit.Person) -> ())
	for k, p in s.people() do
		if k > 14 then
			break
		end
		fn(p.root.CFrame.Position - FEET, p)
	end
end

---------------------------------------------------------------------------------------------------
-- Everybody's thrown sky high, up through the hoops, and floats down. (In a battle it's only head over heels.)
---------------------------------------------------------------------------------------------------
function Change.Launch(s)
	local HOOPS = { 16, 40, 64, 86 }
	local r = s.random
	local centre = if s.home then s.at else s.C
	local across = if s.home then 30 else s.wide * 2.2
	local hoops: { PokeKit.Hoop } = {}
	for k in HOOPS do
		hoops[k] = PokeKit.hoop(s, "Hoop", if k % 2 == 0 then WHITE else s.colour, 22)
	end
	type Wind = { p: Part, at: Vector3, late: number, long: number, fast: number }
	local winds: { Wind } = {}
	for k = 1, 46 do
		local a = k * 2.4
		local far = if s.home then (if k % 2 == 0 then 7 + r:NextNumber(0, 16) else s.wide * r:NextNumber(0.2, 1)) else s.wide * r:NextNumber(0.98, 1.2)
		local long = r:NextNumber(12, 26)
		table.insert(winds, { p = Kit.egg(s.f, "Wind", V(0.7, long, 0.7), AWAY, if k % 3 == 0 then s.colour else WHITE, lit(1)), at = (if k % 2 == 0 then centre else s.C) + V(math.sin(a) * far, 0, math.cos(a) * far), late = r:NextNumber(-0.25, 0.9), long = long, fast = r:NextNumber(120, 190) })
	end
	local puffs: { { p: Part, a: number, size: number } } = {}
	for k = 1, if s.home then 14 else 0 do
		table.insert(puffs, { p = Kit.ball(s.f, "Puff", 1, AWAY, Palette.Cloud, SOFT), a = k / 14 * math.pi * 2, size = r:NextNumber(5, 9) })
	end
	s.when(0, function()
		PokeKit.onThrow(PokeKit.SKY)
		Sounds.play("boost", { pitch = 0.8 })
		Sounds.play("landBoom", { pitch = 0.8 })
		Sounds.play("swish", { pitch = 0.7 })
		Effects.punch(1)
		Effects.shake(0.6)
		each(s, function(at, p)
			Effects.ring(at + V(0, 0.4, 0), WHITE, 18, 0.4)
			Effects.bits(at + V(0, 1, 0), { WHITE, s.colour, Palette.Earth }, 7, 26, 0.7, 0.7)
			local id = p.model:GetAttribute("Fighter")
			if type(id) == "string" then
				Poses.tumble(id, p.root.CFrame.LookVector * -1, 0.6, 1)
			end
		end)
	end)
	return function(t)
		for k, hoop in hoops do
			-- (One after another, each opening out as it gets there.)
			local x = Effects.pop(math.clamp((t - (k - 1) * 0.09) / 0.3, 0, 1))
			local gone = smooth((t - 3.4 - k * 0.12) / 0.8)
			local high = if s.home then HOOPS[k] else HOOPS[k] * 0.6 + 12
			local bob = math.sin(t * 2.4 + k) * 1.2
			hoop(CF(centre + V(0, high * math.min(1, x) + bob, 0)) * A(math.sin(t * 1.3 + k * 2) * 0.09, t * (if k % 2 == 0 then 0.8 else -0.8), 0), math.max(1, across * x * (1 + gone * 0.7)), if s.home then 1.5 else 2.4, if s.home then 1.5 else 2.4, if t < (k - 1) * 0.09 then 1 else 0.08 + (if s.battle then 0.3 else 0) + gone)
		end
		for _, w in winds do
			local k = t - w.late
			local high = w.fast * k
			w.p.Transparency = if k < 0 or high > 190 then 1 else 0.25 + 0.75 * high / 190
			s.put(w.p, CF(w.at + V(0, high, 0)))
		end
		for _, p in puffs do
			local x = math.clamp(t / 0.9, 0, 1)
			local w = p.size * (0.5 + 0.9 * x)
			p.p.Size, p.p.Transparency = V(w, w * 0.8, w), 0.1 + 0.9 * x
			s.put(p.p, CF(centre + V(math.sin(p.a), 0, math.cos(p.a)) * (5 + 20 * out(x)) + V(0, 1.4, 0)))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The lights go out, and everybody glows
---------------------------------------------------------------------------------------------------
function Change.Dark(s)
	local COLOURS = { rgb(120, 214, 255), rgb(255, 150, 210), rgb(255, 214, 110), rgb(150, 240, 180) }
	type Lit = { model: Model, root: BasePart, line: Highlight, ball: Part, lamp: PointLight }
	local people: { [Model]: Lit } = {}
	local count = 0
	local function add(p: PokeKit.Person)
		count += 1
		local n = 0
		for k = 1, #p.id do
			n += string.byte(p.id, k)
		end
		local colour = COLOURS[n % 4 + 1]
		local line = Instance.new("Highlight")
		line.Adornee = p.model
		line.FillColor, line.OutlineColor = colour, colour:Lerp(WHITE, 0.6)
		line.DepthMode = Enum.HighlightDepthMode.Occluded
		line.FillTransparency, line.OutlineTransparency = 1, 1
		line.Parent = s.f
		local ball = Kit.cylinder(s.f, "Pool", 11, 0.1, AWAY, colour, lit(1))
		people[p.model] = { model = p.model, root = p.root, line = line, ball = ball, lamp = Kit.light(ball, colour, 0, 18) }
	end
	local r = s.random
	type Fly = { p: Part, at: Vector3, a: number, wide: number, fast: number }
	local flies: { Fly } = {}
	for k = 1, if s.calm then 24 else 64 do
		local a = k * 2.4
		local far = if s.battle then s.wide * r:NextNumber(0.85, 1.15) elseif k % 2 == 0 then r:NextNumber(8, 44) else s.wide * r:NextNumber(0.2, 1)
		table.insert(flies, { p = Kit.ball(s.f, "Fly", r:NextNumber(0.45, 0.95), AWAY, COLOURS[k % 2 * 2 + 1], lit(0)), at = (if k % 2 == 0 and s.home then s.at else s.C) + V(math.sin(a) * far, r:NextNumber(3, 17), math.cos(a) * far), a = a, wide = r:NextNumber(2, 6), fast = r:NextNumber(0.6, 1.5) })
	end
	s.when(0, function()
		Sounds.play("glitch", { pitch = 0.6 })
		Sounds.play("press", { pitch = 0.5 })
		Sounds.play("repel", { pitch = 0.6, volume = 0.6 })
	end)
	s.when(0.35, function()
		Sounds.play("bloomLit", { pitch = 0.9 })
	end)
	s.when(s.seconds - 0.7, function()
		Sounds.play("press", { pitch = 0.9 })
		Sounds.play("bloomWake", { pitch = 1.2 })
	end)
	local looked = -1
	return function(t)
		if t - looked > 0.5 then
			looked = t
			for _, p in s.people() do
				if not people[p.model] and count < 24 then
					add(p)
				end
			end
		end
		local on = PokeKit.fade(t, s.seconds, 0.12, 0.6)
		s.dark(on * (if s.battle then 0.62 else 1.12))
		-- (It flickers once as it goes, like a fuse.)
		local glow = PokeKit.fade(t - 0.2, s.seconds - 0.2, 0.25, 0.6)
		local beat = 0.5 + 0.5 * math.sin(t * 3)
		for _, p in people do
			local here = p.model.Parent ~= nil and p.root.Parent ~= nil
			local much = if here then glow else 0
			p.line.FillTransparency = 1 - much * (0.55 + 0.12 * beat)
			p.line.OutlineTransparency = 1 - much
			p.lamp.Brightness = much * (2.4 + 0.5 * beat)
			p.ball.Transparency = 1 - much * 0.34
			if here then
				s.put(p.ball, CF(p.root.CFrame.Position - V(0, 2.75, 0)) * FLAT)
			end
		end
		for k, x in flies do
			x.p.Transparency = 1 - glow * (0.55 + 0.45 * math.sin(t * 2.2 + k))
			s.put(x.p, CF(x.at + V(math.sin(t * x.fast + x.a) * x.wide, math.sin(t * x.fast * 1.7 + k) * 1.6, math.cos(t * x.fast * 0.8 + x.a) * x.wide)))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Everybody's a block of ice, for as long as it says in Config; and then it goes to bits. (On the island. In a
-- battle there's only the frost.)
---------------------------------------------------------------------------------------------------
function Change.Freeze(s)
	local HELD = Config.Shows.Pokes.Freeze.holds or 2
	local ICE, PALE, DEEP = s.colour, rgb(224, 246, 255), rgb(96, 176, 236)
	local r = s.random
	type Cube = { root: BasePart, parts: { { p: Part, off: CFrame } }, at: Vector3, bits: PokeKit.Bits?, high: number }
	local cubes: { Cube } = {}
	if s.home then
		each(s, function(at, p)
			if #cubes >= 12 or p.model:GetAttribute("Training") ~= nil then
				return
			end
			local high = 7.6
			local c: Cube = { root = p.root, parts = {}, at = at, high = high }
			local function add(size: Vector3, off: CFrame, colour: Color3, look: Kit.Look)
				table.insert(c.parts, { p = Kit.block(s.f, "Ice", size, AWAY, colour, look), off = off })
			end
			add(V(6, high, 6), CF(0, high / 2, 0) * A(0, 0.1, 0), ICE, { fade = 0.5, shine = 0.16, shadow = false })
			add(V(6.5, 1.5, 6.4), CF(0, 0.7, 0) * A(0, -0.12, 0), PALE, { fade = 0.12, shadow = false })
			add(V(6.3, 1, 6.2), CF(0, high - 0.1, 0) * A(0, 0.2, 0), PALE, { fade = 0.12, shadow = false })
			for k = 1, 3 do
				add(V(0.5, 3.4 - k * 0.5, 0.12), CF(-2 + k * 0.9, high * 0.62 + k * 0.3, -3.06) * A(0, 0.1, -0.5), WHITE, { fade = 0.25, shadow = false })
			end
			for k = 1, 4 do
				local a = k * 1.9
				add(V(1.4, 3 + k * 0.5, 1.4), CF(math.sin(a) * 3.2, 1.2, math.cos(a) * 3.2) * A(math.cos(a) * 0.5, k, -math.sin(a) * 0.5), if k % 2 == 0 then ICE else PALE, { fade = 0.08, shadow = false })
			end
			table.insert(cubes, c)
		end)
	end
	-- Spikes of ice, up round the edge, and frost over all the ground.
	local spikes: { { p: Part, at: CFrame, high: number, late: number } } = {}
	local rim = if s.home then s.wide * 0.46 else s.wide * 1.04
	for k = 1, 54 do
		local a = k / 54 * math.pi * 2 + r:NextNumber(-0.03, 0.03)
		local high = r:NextNumber(5, 15) * (if k % 4 == 0 then 1.7 else 1) * (if s.battle then 0.8 else 1)
		local far = rim + (k % 3) * 3.2
		local spot = PokeKit.out(s, a, if s.battle and s.C.Y < 100 then far / math.max(math.abs(math.sin(a)), math.abs(math.cos(a))) else far)
		table.insert(spikes, { p = Kit.block(s.f, "Spike", V(high * 0.24, high, high * 0.24), AWAY, ({ ICE, PALE, DEEP })[k % 3 + 1], { fade = 0.06, shine = 0.1, shadow = false }), at = CF(spot) * A(0, a, 0) * A(r:NextNumber(0.05, 0.5), r:NextNumber(0, 3), r:NextNumber(-0.25, 0.25)), high = high, late = 0.04 + (k % 9) * 0.02 })
	end
	local frost = Kit.cylinder(s.f, "Frost", 1, 0.1, AWAY, PALE, { fade = 0.5, shadow = false })
	local flakes: { { p: Part, at: Vector3, a: number } } = {}
	for k = 1, if s.calm then 14 else 40 do
		local a = k * 2.4
		local far = if s.battle then s.wide * r:NextNumber(0.8, 1.1) else r:NextNumber(6, 60)
		local w = r:NextNumber(0.5, 1.1)
		table.insert(flakes, { p = Kit.block(s.f, "Flake", V(w, 0.1, w), AWAY, WHITE, lit(0.1)), at = (if s.home then s.at else s.C) + V(math.sin(a) * far, r:NextNumber(6, 26), math.cos(a) * far), a = a })
	end
	s.when(0, function()
		Sounds.play("freeze")
		Sounds.play("crack", { pitch = 1.2 })
		Sounds.play("herRing", { pitch = 1.5, volume = 0.7 })
		Effects.punch(0.6)
		Effects.hoop(s.C + V(0, 1.4, 0), PALE, s.wide * 1.9, 0.7)
	end)
	s.when(HELD, function()
		Sounds.play("thaw")
		Sounds.play("crash", { pitch = 1.35, volume = 0.7 })
		Effects.shake(0.5)
		for _, c in cubes do
			local bits = PokeKit.bits(70)
			c.bits = bits
			for k, x in c.parts do
				local size = V(1.5 + k % 3 * 0.5, 1.3 + k % 2 * 0.7, 1.4)
				x.p.Size = size
				local a = k * 2.4
				PokeKit.throw(bits, x.p, c.at + V(math.sin(a) * 2, 1.5 + k % 4 * 1.5, math.cos(a) * 2), V(math.sin(a) * r:NextNumber(10, 20), r:NextNumber(12, 28), math.cos(a) * r:NextNumber(10, 20)), 8, r, HELD, 3)
			end
			Effects.ring(c.at + V(0, 0.4, 0), WHITE, 18, 0.4)
			Effects.sparkle(c.at + V(0, 3, 0), PALE, 10, 16, 0.7)
		end
	end)
	return function(t)
		for _, c in cubes do
			local bits = c.bits
			if bits then
				PokeKit.fly(s, bits, t)
			else
				if c.root.Parent then
					c.at = c.root.CFrame.Position - FEET
				end
				-- (It trembles before it goes.)
				local shiver = math.max(0, t - HELD + 0.5) * 0.35
				local x = Effects.pop(math.clamp(t / 0.16, 0, 1))
				local cf = CF(c.at + V(math.sin(t * 60) * shiver, (x - 1) * c.high, math.cos(t * 53) * shiver))
				for _, p in c.parts do
					s.put(p.p, cf * p.off)
				end
			end
		end
		local gone = smooth((t - s.seconds + 0.9) / 0.8)
		for _, k in spikes do
			local x = Effects.pop(math.clamp((t - k.late) / 0.22, 0, 1)) - gone
			s.put(k.p, k.at * CF(0, (x - 0.62) * k.high, 0))
		end
		local w = rim * 2 * out(math.clamp(t / 0.5, 0, 1))
		frost.Size = V(0.1, w, w)
		frost.Transparency = 1 - (1 - gone) * (if s.battle then 0.22 else 0.42)
		s.put(frost, CF(s.C + V(0, 0.4, 0)) * FLAT)
		for k, x in flakes do
			x.p.Transparency = 1 - PokeKit.fade(t, s.seconds, 0.3, 0.6) * 0.85
			s.put(x.p, CF(x.at - V(math.sin(t + x.a) * 1.4, t * 2.6, math.cos(t * 0.8 + k) * 1.4)) * A(t * 1.6 + k, t + k, 0))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The twists. Each with something at everybody's feet as it comes, and again as it goes
---------------------------------------------------------------------------------------------------
local function begins(s: PokeKit.Stage, up: boolean)
	s.when(0, function()
		each(s, function(at)
			Effects.ring(at + V(0, 0.4, 0), s.colour, 16, 0.45)
			Effects.hoop(at + V(0, if up then 1 else 6, 0), WHITE, if up then 14 else 8, 0.6)
			Effects.sparkle(at + V(0, 4, 0), s.colour, 14, 16, 0.8)
		end)
	end)
	s.when(s.seconds - 0.15, function()
		Sounds.play("shieldEnd")
		each(s, function(at)
			Effects.ring(at + V(0, 0.4, 0), WHITE, 11, 0.4)
			Effects.sparkle(at + V(0, 3, 0), WHITE, 8, 12, 0.6)
		end)
	end)
end

-- Big heads: and a great big one, blown up like a balloon until it goes pop.
function Change.Heads(s)
	begins(s, true)
	local POPS, SIZE = 2.7, if s.battle then 26 else 34
	local SKIN = rgb(255, 206, 74)
	local at = s.C + (if s.battle then s.way * s.wide * 1.35 else s.way * 16) + V(0, if s.battle then 44 else 30, 0)
	local face = CFrame.lookAt(at, V(s.at.X, at.Y - 9, s.at.Z) - s.way)
	local parts: { { p: Part, off: CFrame, size: Vector3 } } = {}
	local function add(size: Vector3, off: CFrame, colour: Color3, look: Kit.Look?)
		table.insert(parts, { p = Kit.egg(s.f, "Balloon", size * SIZE, AWAY, colour, look or SOFT), off = off, size = size })
	end
	add(V(1, 1.02, 1), CF(), SKIN)
	for side = -1, 1, 2 do
		add(V(0.17, 0.26, 0.08), CF(side * 0.17, 0.1, -0.47) * A(0.16, side * 0.35, 0), Palette.Ink)
		add(V(0.06, 0.08, 0.04), CF(side * 0.17 - 0.03, 0.16, -0.505), WHITE)
		add(V(0.16, 0.1, 0.05), CF(side * 0.31, -0.06, -0.4) * A(0, side * 0.7, 0), rgb(255, 150, 92))
	end
	for k = -3, 3 do
		add(V(0.1, 0.07, 0.07), CF(k * 0.065, -0.17 + k * k * 0.011, -0.47 + k * k * 0.009) * A(0, 0, k * 0.19), Palette.Ink)
	end
	add(V(0.15, 0.24, 0.06), CF(0.27, 0.32, -0.3) * A(-0.7, 0.6, 0.5), rgb(255, 238, 170))
	add(V(0.14, 0.12, 0.14), CF(0, -0.55, 0), rgb(232, 168, 40))
	s.when(0, function()
		Sounds.play("riseLong", { pitch = 1.3, volume = 0.8 })
		Sounds.play("pop", { pitch = 0.6 })
	end)
	s.when(POPS, function()
		Sounds.play("pop", { pitch = 0.4 })
		Sounds.play("landBoom", { pitch = 1.4 })
		Effects.bits(at, { SKIN, WHITE, s.colour, GOLD }, 34, 54, 2, 1.2)
		Effects.dome(at, WHITE, SIZE * 1.6, 0.25)
		Effects.silk(at, { SKIN, WHITE, s.colour }, 8)
		for _, x in parts do
			x.p.Transparency = 1
		end
	end)
	return function(t)
		if t > POPS then
			return
		end
		-- (A breath, and another, and one too many.)
		local x = 0.42 * Effects.pop(math.clamp(t / 0.3, 0, 1)) + 0.26 * Effects.pop(math.clamp((t - 0.8) / 0.35, 0, 1)) + 0.36 * out(math.clamp((t - 1.6) / 1, 0, 1))
		if t < 0.8 then
			x = 0.42 * Effects.pop(math.clamp(t / 0.3, 0, 1))
		elseif t < 1.6 then
			x = 0.42 + 0.26 * Effects.pop(math.clamp((t - 0.8) / 0.35, 0, 1))
		end
		local shiver = math.max(0, t - 2) * 0.5
		local cf = face * CF(math.sin(t * 57) * shiver, math.sin(t * 2) * 1.2, 0) * A(0, 0, math.sin(t * 3) * 0.1)
		for _, p in parts do
			p.p.Size = p.size * SIZE * x
			s.put(p.p, cf * CF(p.off.Position * SIZE * x) * p.off.Rotation)
		end
	end
end

-- Moon jumps: an enormous moon comes up behind the place, and pebbles hang in the air.
function Change.Moon(s)
	begins(s, true)
	local r = s.random
	local SIZE = 210
	local spot = V(s.C.X, s.low, s.C.Z) + s.way * 560
	local HIGH = 190 + (if s.battle then 40 else 0)
	local moon: { { p: Part, off: CFrame, size: Vector3 } } = {}
	local function add(p: Part, off: CFrame)
		table.insert(moon, { p = p, off = off, size = p.Size })
	end
	add(Kit.ball(s.f, "Moon", SIZE, AWAY, rgb(236, 238, 252), { material = NEON, fade = 0.04, shadow = false }), CF())
	add(Kit.ball(s.f, "Halo", SIZE * 1.16, AWAY, rgb(170, 186, 255), lit(0.8)), CF(0, 0, 30))
	add(Kit.ball(s.f, "Halo", SIZE * 1.42, AWAY, rgb(130, 150, 255), lit(0.9)), CF(0, 0, 60))
	for _, x in { { -0.42, 0.32, 0.25 }, { 0.3, 0.42, 0.16 }, { 0.12, -0.08, 0.32 }, { -0.3, -0.36, 0.18 }, { 0.46, -0.4, 0.22 }, { -0.62, -0.06, 0.13 }, { -0.04, 0.6, 0.12 }, { 0.62, 0.08, 0.12 }, { 0.02, -0.62, 0.15 } } do
		local across, up, w = x[1], x[2], x[3] * SIZE
		local on = V(across, up, -math.sqrt(math.max(0, 1 - across * across - up * up)))
		local at = CFrame.lookAt(on * SIZE * 0.492, on * SIZE)
		add(Kit.egg(s.f, "Crater", V(w, w * 0.94, SIZE * 0.03), AWAY, rgb(196, 202, 232), lit(0)), at)
		add(Kit.egg(s.f, "Crater", V(w * 0.76, w * 0.72, SIZE * 0.045), AWAY, rgb(178, 184, 220), lit(0)), at * CF(w * 0.05, -w * 0.05, 0))
	end
	type Pebble = { p: Part, at: Vector3, high: number, a: number, late: number }
	local pebbles: { Pebble } = {}
	for k = 1, if s.calm then 14 else 38 do
		local a = k * 2.4 + s.seed
		local far = if s.battle then s.wide * r:NextNumber(1.02, 1.3) else s.wide * (0.12 + 0.9 * math.sqrt(k / 38))
		local w = r:NextNumber(0.9, 2.8)
		table.insert(pebbles, { p = Kit.block(s.f, "Pebble", V(w, w * 0.8, w * 1.1), AWAY, ({ Palette.Stone, Palette.Lilac, rgb(150, 160, 216) })[k % 3 + 1], SOFT), at = PokeKit.out(s, a, far), high = r:NextNumber(4, 24), a = a, late = r:NextNumber(0, 0.5) })
	end
	s.when(0, function()
		Sounds.play("reveal", { pitch = 0.7 })
		Sounds.play("rise", { pitch = 0.8 })
		Sounds.play("hop", { pitch = 0.6 })
		PokeKit.onThrow(58)
	end)
	return function(t)
		local up = Effects.pop(math.clamp(t / 1.1, 0, 1)) - smooth((t - s.seconds + 2) / 1.9) * 1.2
		if t < 1.4 or t > s.seconds - 2.1 then
			local at = spot + V(0, (HIGH + SIZE) * up - SIZE, 0)
			local cf = CFrame.lookAt(at, V(s.C.X, at.Y, s.C.Z))
			for _, x in moon do
				s.put(x.p, cf * x.off)
			end
		end
		local left = math.clamp((s.seconds - t) / 0.7, 0, 1)
		for _, x in pebbles do
			local k = smooth((t - x.late) / 0.8) * left * left
			s.put(x.p, CF(x.at + V(0, x.high * k - 2 * (1 - k) + math.sin(t * 0.9 + x.a) * 0.9 * k, 0)) * A(t * 0.3 + x.a, t * 0.22, x.a))
		end
	end
end

-- Fast: a gust all the way round, and ribbons behind everybody who's running.
function Change.Fast(s)
	begins(s, true)
	local r = s.random
	type Gust = { p: Part, a: number, far: number, high: number, long: number, late: number }
	local gusts: { Gust } = {}
	for k = 1, 48 do
		local long = r:NextNumber(14, 34)
		table.insert(gusts, { p = Kit.egg(s.f, "Gust", V(0.8, 0.8, long), AWAY, if k % 3 == 0 then s.colour else WHITE, lit(1)), a = r:NextNumber(0, math.pi * 2), far = if s.battle then s.wide * r:NextNumber(1.02, 1.25) else s.wide * r:NextNumber(0.25, 1.02), high = r:NextNumber(1.5, 16), long = long, late = r:NextNumber(-0.3, 0.8) })
	end
	type Runner = { root: BasePart, p: Part, trails: { Trail } }
	local runners: { [Model]: Runner } = {}
	local count = 0
	local function add(p: PokeKit.Person)
		count += 1
		local part = Kit.block(s.f, "Runner", V(0.2, 0.2, 0.2), CF(p.root.CFrame.Position), s.colour, { fade = 1, shadow = false })
		local trails: { Trail } = {}
		for k, x in { V(-0.9, 0.9, 0.7), V(0.9, -0.4, 0.5), V(0, -1.7, 0.6) } do
			local trail = Instance.new("Trail")
			for side = -1, 1, 2 do
				local a = Instance.new("Attachment")
				a.Position = V(x.X, x.Y + side * x.Z / 2, 0.8)
				a.Parent = part
				if side < 0 then
					trail.Attachment0 = a
				else
					trail.Attachment1 = a
				end
			end
			trail.Color = ColorSequence.new(if k == 2 then WHITE else s.colour)
			trail.Transparency = NumberSequence.new(0.25, 1)
			trail.WidthScale = NumberSequence.new(1, 0.1)
			trail.Lifetime = 0.3 + k * 0.05
			trail.LightEmission, trail.LightInfluence = 0.6, 0
			trail.Enabled = false
			trail.Parent = part
			table.insert(trails, trail)
		end
		runners[p.model] = { root = p.root, p = part, trails = trails }
	end
	s.when(0, function()
		Sounds.play("boost")
		Sounds.play("dash", { pitch = 0.8 })
		Sounds.play("herGust", { pitch = 1.4, volume = 0.6 })
		Effects.punch(1)
	end)
	local looked = -9
	return function(t)
		if t - looked > 1 and not s.battle then
			looked = t
			for _, p in s.people() do
				if not runners[p.model] and count < 14 then
					add(p)
				end
			end
			for model, x in runners do
				if not x.root.Parent then
					x.p:Destroy()
					runners[model] = nil
					count -= 1
				end
			end
		end
		for _, x in runners do
			local v = x.root.AssemblyLinearVelocity
			local on = v.X * v.X + v.Z * v.Z > 200
			for _, trail in x.trails do
				trail.Enabled = on
			end
			s.put(x.p, x.root.CFrame)
		end
		if t < 2.6 then
			for _, g in gusts do
				local k = (t - g.late) / 1.5
				g.p.Transparency = if k <= 0 or k >= 1 then 1 else 1 - math.sin(k * math.pi) * 0.75
				local a = g.a + 190 * (t - g.late) / g.far
				local at = PokeKit.out(s, a, g.far) + V(0, g.high, 0)
				s.put(g.p, CFrame.lookAt(at, at + V(math.cos(a), 0, -math.sin(a))))
			end
		end
	end
end

-- Tiny: it's the flowers that are enormous.
function Change.Tiny(s)
	begins(s, false)
	local r = s.random
	local STEM, LEAF = rgb(94, 170, 84), rgb(122, 196, 96)
	type Bloom = { parts: { { p: Part, off: CFrame } }, at: Vector3, a: number, high: number, late: number }
	local blooms: { Bloom } = {}
	local MANY = if s.calm then 8 else 13
	for k = 1, MANY do
		local a = PokeKit.turn(s.way) + (k - 1) / MANY * math.pi * 2
		local far = if s.battle then s.wide * 1.3 else s.wide * (if k % 2 == 0 then 0.56 else 0.74)
		if s.battle and s.C.Y < 100 then
			far = s.wide * 1.24 / math.max(math.abs(math.sin(a)), math.abs(math.cos(a)))
		end
		local high = r:NextNumber(24, 40) * (if s.battle then 1.5 else 1)
		local wide = high * 0.5
		local b: Bloom = { parts = {}, at = PokeKit.out(s, a, far), a = a, high = high, late = (k - 1) * 0.04 }
		local function add(p: Part, off: CFrame)
			table.insert(b.parts, { p = p, off = off })
		end
		-- (It leans in over everybody, a daisy, with its face down to them.)
		add(Kit.cylinder(s.f, "Stem", high * 0.05, high * 0.55, AWAY, STEM, SOFT), CF(0, high * 0.25, 0) * FLAT)
		add(Kit.cylinder(s.f, "Stem", high * 0.045, high * 0.5, AWAY, STEM, SOFT), CF(0, high * 0.72, -high * 0.05) * A(-0.22, 0, 0) * FLAT)
		for side = -1, 1, 2 do
			add(Kit.egg(s.f, "Leaf", V(high * 0.34, high * 0.03, high * 0.13), AWAY, LEAF, SOFT), CF(side * high * 0.16, high * (0.3 + side * 0.06), 0) * A(0, side * 0.3, side * 0.5))
		end
		local head = CF(0, high * 0.96, -high * 0.12) * A(-0.62, 0, 0)
		local petal = ({ WHITE, rgb(255, 176, 204), rgb(255, 214, 120) })[k % 3 + 1]
		for n = 1, 9 do
			add(Kit.egg(s.f, "Petal", V(wide * 0.3, wide * 0.52, wide * 0.09), AWAY, petal, SOFT), head * A(0, 0, n / 9 * math.pi * 2) * CF(0, wide * 0.36, 0) * A(0.24, 0, 0))
		end
		add(Kit.egg(s.f, "Heart", V(wide * 0.36, wide * 0.36, wide * 0.18), AWAY, if k % 3 == 2 then rgb(214, 122, 40) else GOLD, SOFT), head * CF(0, 0, -wide * 0.03))
		table.insert(blooms, b)
	end
	s.when(0, function()
		Sounds.play("swish", { pitch = 1.5 })
		Sounds.play("notice", { pitch = 1.5 })
		Sounds.play("rise", { pitch = 1.5, volume = 0.6 })
	end)
	local still = false
	return function(t)
		local going = t > s.seconds - 1.2
		-- (They stand still between: sixty seconds of a hundred and eighty parts swaying is a lot for a phone.)
		if still and not going then
			return
		end
		still = t > 2.6
		for _, b in blooms do
			local x = math.clamp((t - b.late) / 0.5, 0, 1)
			local sway = math.sin((t - b.late) * 7) * math.exp(-(t - b.late) * 1.7) * 0.16
			local up = Effects.pop(x) - (if going then smooth((t - s.seconds + 1.2) / 1.1) * 1.3 else 0)
			local cf = CF(b.at + V(0, (up - 1) * b.high * 1.2, 0)) * A(0, b.a, 0) * A(sway, 0, 0)
			for _, p in b.parts do
				s.put(p.p, cf * p.off)
			end
		end
	end
end

-- Huge: the ground knows it. A thump and a ring of dust for every step they take.
function Change.Huge(s)
	begins(s, true)
	local centre = s.C + V(0, 0.6, 0)
	local waves = { PokeKit.hoop(s, "Wave", s.colour, 30), PokeKit.hoop(s, "Wave", WHITE, 30), PokeKit.hoop(s, "Wave", GOLD, 30) }
	local EVERY = 0.5
	for k = 0, 2 do
		s.when(k * EVERY, function()
			Sounds.play("landBoom", { pitch = 0.75 - k * 0.12 })
			Sounds.play("body", { pitch = 0.5 })
			Effects.shake(0.5 + k * 0.25)
			Effects.rumble(0.6, 0.3)
			each(s, function(at)
				Effects.dust(at, 9 + k * 5)
			end)
		end)
	end
	local far: { [Model]: { at: Vector3, foot: boolean } } = {}
	local looked = 0
	return function(t)
		for k, hoop in waves do
			local x = math.clamp((t - (k - 1) * EVERY) / 0.9, 0, 1)
			local left = 1 - x
			hoop(CF(centre + V(0, 1.5 * left, 0)), math.max(1, s.wide * (1.2 + k * 0.4) * out(x)), 0.6 + 5 * left, (0.4 + 5 * left) * (if s.battle then 0.3 else 1), if x <= 0 or x >= 1 then 1 else (if s.battle then 0.45 else 0.1) + 0.55 * x * x)
		end
		if s.battle or t < 1.8 or t - looked < 0.1 then
			return
		end
		looked = t
		local mine = s.me()
		local eye = if mine then mine.CFrame.Position else s.at
		for _, p in s.people() do
			local spot = p.root.CFrame.Position
			local last = far[p.model]
			if not last then
				far[p.model] = { at = spot, foot = false }
			elseif (V(spot.X, 0, spot.Z) - V(last.at.X, 0, last.at.Z)).Magnitude > 10 then
				last.at, last.foot = spot, not last.foot
				local near = (spot - eye).Magnitude
				if near < 90 and math.abs(p.root.AssemblyLinearVelocity.Y) < 4 then
					local side = p.root.CFrame.RightVector * (if last.foot then 1.6 else -1.6)
					Effects.dust(spot + side - V(0, 5.6, 0), 8)
					Sounds.play("body", { at = spot, pitch = 0.55, volume = 0.6 })
					if near < 40 then
						Effects.shake(0.14)
					end
				end
			end
		end
	end
end

return Change
