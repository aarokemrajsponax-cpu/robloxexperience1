--!strict
-- The owner's pokes that go bang: a shockwave, the ground cracking open, lightning in a ring, an enormous
-- meteor far off, a colossal pet, and twenty raccoons in a hurry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local PokeKit = require(script.Parent.Parent.PokeKit)
local Effects = require(script.Parent.Parent.Effects)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)
local PetView = require(script.Parent.Parent.Parent.Views.PetView)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local AWAY = CF(0, -440, 0)
local SOFT: Kit.Look = { shadow = false }
local smooth, out = PokeKit.smooth, Effects.out
local EMBER, ASH, SOOT = rgb(255, 196, 92), rgb(66, 46, 52), rgb(46, 34, 44)

local Big: { [string]: PokeKit.Poke } = {}

local function lit(fade: number): Kit.Look
	return { material = NEON, fade = fade, shadow = false }
end

---------------------------------------------------------------------------------------------------
-- A shockwave, out of the owner if they're here, or else the middle of the place
---------------------------------------------------------------------------------------------------
function Big.Boom(s)
	local LONG = 1.25
	local owner = s.owner()
	local from = if owner then owner.root.CFrame.Position - V(0, 2.6, 0) else s.C + V(0, 0.4, 0)
	local reach = s.wide * 2.1
	local thin = if s.battle then 0.5 else 0
	local front, back = PokeKit.hoop(s, "Wave", WHITE, 40), PokeKit.hoop(s, "Wave", s.colour, 40)
	local ball = Kit.ball(s.f, "Ball", 1, CF(from), WHITE, lit(0))
	local glow = Kit.ball(s.f, "Glow", 1, CF(from), s.colour, lit(0.4))
	local rays: { Part } = {}
	for k = 1, 14 do
		table.insert(rays, Kit.egg(s.f, "Ray", V(1, 1, 1), AWAY, if k % 2 == 0 then WHITE else s.colour, lit(0)))
	end
	local dust: { { p: Part, a: number, size: number } } = {}
	for k = 1, 34 do
		table.insert(dust, { p = Kit.ball(s.f, "Dust", 1, AWAY, Palette.Cream, SOFT), a = k / 34 * math.pi * 2 + s.random:NextNumber(-0.06, 0.06), size = s.random:NextNumber(7, 13) * (if s.battle then 0.45 else 1) })
	end
	local bits = PokeKit.bits(90)
	for k = 1, 22 do
		local a, size = s.random:NextNumber(0, math.pi * 2), s.random:NextNumber(0.8, 2)
		local p = Kit.block(s.f, "Bit", V(size, size, size), AWAY, ({ s.colour, EMBER, Palette.Stone, WHITE })[k % 4 + 1], SOFT)
		PokeKit.throw(bits, p, from, V(math.sin(a), 0, math.cos(a)) * s.random:NextNumber(16, 60) + V(0, s.random:NextNumber(34, 66), 0), 9, s.random, 0)
	end
	s.when(0, function()
		Sounds.play("titanRoar", { pitch = 1.7, volume = 0.5 })
		Sounds.play("landBoom", { pitch = 0.6 })
		Sounds.play("crash", { pitch = 0.7 })
		Effects.impact(s.colour)
		Effects.shake(0.9)
	end)
	-- (As it goes by whoever's looking.)
	local gap = math.clamp((s.at - from).Magnitude / reach, 0, 0.98)
	s.when(LONG * (1 - (1 - gap) ^ (1 / 3)), function()
		PokeKit.onThrow(54)
		Effects.punch(1)
		Effects.rumble(0.9, 0.6)
		Sounds.play("herGust", { pitch = 0.8 })
	end)
	return function(t)
		local x = math.clamp(t / LONG, 0, 1)
		local r, left = reach * out(x), 1 - x
		local low = CF(from)
		front(low * CF(0, 4 * left + 0.2, 0), r * 2, 0.5 + 4 * left, (0.4 + 9 * left) * (1 - thin * 0.6), thin + (1 - thin) * (0.1 + 0.9 * x * x))
		back(low * CF(0, 1.4 * left + 0.2, 0), r * 1.86, 1 + 9 * left, 0.4 + 3 * left, thin + (1 - thin) * (0.2 + 0.8 * x * x))
		for _, d in dust do
			local w = d.size * (0.4 + 0.9 * x)
			d.p.Size = V(w, w, w)
			d.p.Transparency = math.min(1, thin + 0.1 + 0.9 * x ^ 1.6)
			s.put(d.p, CF(from + V(math.sin(d.a), 0, math.cos(d.a)) * r * 0.9 + V(0, w * 0.2, 0)))
		end
		local b = math.clamp(t / 0.42, 0, 1)
		local w = math.max(0.2, (if s.battle then 14 else 34) * out(b))
		ball.Size, ball.Transparency = V(w, w, w), b * b
		glow.Size, glow.Transparency = V(w, w, w) * 1.5, 0.45 + 0.55 * b
		for k, p in rays do
			local a = k / #rays * math.pi * 2 + s.seed
			local y = math.clamp(t / 0.5, 0, 1)
			local far, near = 70 * out(y), 60 * y * y
			p.Transparency = y ^ 3
			p.Size = V(2.4 * (1 - y) + 0.1, 2.4 * (1 - y) + 0.1, math.max(0.2, far - near))
			s.put(p, CF(from + V(0, 2, 0)) * A(0, a, 0) * A(0.12 + 0.3 * (k % 3), 0, 0) * CF(0, 0, -(far + near) / 2))
		end
		PokeKit.fly(s, bits, t)
	end
end

---------------------------------------------------------------------------------------------------
-- The ground cracks open, with light coming out of it
---------------------------------------------------------------------------------------------------
function Big.Quake(s)
	local LINES, LEGS = 8, 9
	-- (In a battle only round the edge: light on the floor means something there.)
	local from = if s.battle then s.wide * 0.76 else 12
	local leg = (s.wide * 1.25 - from) / LEGS
	local floor = s.C.Y + 0.44
	type Crack = { dark: Part, hot: Part, light: Part?, at: CFrame, long: number, wide: number, opens: number }
	local cracks: { Crack } = {}
	local bits = PokeKit.bits(80)
	local rocks: { { p: Part, at: CFrame, high: number, up: number } } = {}
	local dust: { { p: Part, at: Vector3, from: number, size: number } } = {}
	for k = 1, LINES do
		local a = k / LINES * math.pi * 2 + s.seed % 7 + s.random:NextNumber(-0.2, 0.2)
		local was = PokeKit.out(s, a, from)
		for n = 1, LEGS do
			a += s.random:NextNumber(-0.34, 0.34) - (a - (k / LINES * math.pi * 2 + s.seed % 7)) * 0.3
			local to = was + V(math.sin(a), 0, math.cos(a)) * leg
			local at = CFrame.lookAt(V(was.X, floor, was.Z), V(to.X, floor, to.Z)) * CF(0, 0, -leg / 2)
			local wide = (5.4 - n * 0.4) * (if s.battle then 0.6 else 1)
			local opens = n * 0.05
			table.insert(cracks, {
				dark = Kit.block(s.f, "Crack", V(1, 0.1, 1), AWAY, SOOT, SOFT), hot = Kit.block(s.f, "Glow", V(1, 0.14, 1), AWAY, if n < 5 then EMBER else s.colour, lit(0)),
				light = if n % 2 == 1 and not s.battle then Kit.block(s.f, "Light", V(1, 1, 1), AWAY, s.colour, lit(0.8)) else nil,
				at = at, long = leg * 1.12, wide = wide, opens = opens,
			})
			if n % 2 == k % 2 then
				-- (Slabs of it, tipped up along the edge.)
				local side = if s.random:NextNumber() < 0.5 then -1 else 1
				local w = s.random:NextNumber(3, 6.5) * (if s.battle then 0.5 else 1)
				local p = Kit.block(s.f, "Slab", V(w, w * 0.7, w * 1.2), AWAY, if n % 3 == 0 then Palette.Stone elseif n % 3 == 1 then Palette.Earth else Palette.StoneDark, SOFT)
				table.insert(rocks, { p = p, at = at * CF(side * (wide / 2 + w * 0.4), 0, 0) * A(s.random:NextNumber(-0.4, 0.4), s.random:NextNumber(0, 3), side * 0.7), high = w * 0.8, up = opens })
			end
			if n % 3 == 0 then
				table.insert(dust, { p = Kit.ball(s.f, "Dust", 1, AWAY, Palette.SandLight, { fade = 1, shadow = false }), at = to + V(0, 1, 0), from = opens, size = s.random:NextNumber(8, 14) * (if s.battle then 0.4 else 1) })
				for _ = 1, 2 do
					local size = s.random:NextNumber(0.7, 1.7)
					PokeKit.throw(bits, Kit.block(s.f, "Bit", V(size, size, size), AWAY, if s.random:NextNumber() < 0.4 then s.colour else Palette.Earth, SOFT), to, V(s.random:NextNumber(-14, 14), s.random:NextNumber(30, 58), s.random:NextNumber(-14, 14)), 8, s.random, opens)
				end
			end
			was = to
		end
	end
	for k, at in { 0, 0.85, 1.7 } do
		s.when(at, function()
			Sounds.play("crumble", { pitch = 0.62 + k * 0.05 })
			Sounds.play("landBoom", { pitch = 0.5, volume = 1.1 - k * 0.2 })
			Effects.shake(1.1 - k * 0.2)
			PokeKit.onThrow(40 - k * 7)
		end)
	end
	s.when(0, function()
		Effects.rumble(1.2, 3.2)
	end)
	return function(t)
		local shut = smooth((s.seconds - t) / 0.9)
		for k, c in cracks do
			local x = out(math.clamp((t - c.opens) / 0.16, 0, 1)) * shut
			local here = x > 0.01
			c.dark.Transparency, c.hot.Transparency = if here then 0 else 1, if here then 0 else 1
			if here then
				local beat = 0.5 + 0.5 * math.sin(t * 7 - c.opens * 9)
				c.dark.Size = V(c.wide * x, 0.1, c.long)
				c.hot.Size = V(c.wide * x * (0.4 + 0.16 * beat), 0.14, c.long)
				s.put(c.dark, c.at)
				s.put(c.hot, c.at)
			end
			local l = c.light
			if l then
				local high = (3.4 + 1.6 * math.sin(t * 5 + k)) * x
				l.Transparency = if here then 0.72 else 1
				l.Size = V(c.wide * 0.4 * x + 0.1, math.max(0.1, high), c.long)
				s.put(l, c.at * CF(0, high / 2, 0))
			end
		end
		for _, r in rocks do
			local x = Effects.pop(math.clamp((t - r.up) / 0.24, 0, 1)) * shut
			s.put(r.p, CF(0, (x - 0.9) * r.high, 0) * r.at)
		end
		for _, d in dust do
			local x = math.clamp((t - d.from) / 1.7, 0, 1)
			local w = d.size * (0.3 + 0.9 * out(x))
			d.p.Size = V(w, w * 0.8, w)
			d.p.Transparency = if x <= 0 or x >= 1 then 1 else 0.3 + 0.7 * x
			s.put(d.p, CF(d.at + V(0, 7 * out(x), 0)))
		end
		PokeKit.fly(s, bits, t)
	end
end

---------------------------------------------------------------------------------------------------
-- Lightning, one after another all the way round, and the biggest in the middle
---------------------------------------------------------------------------------------------------
type Bolt = { parts: { { p: Part, see: number } }, at: Vector3, t: number, big: boolean }
local function bolt(s: PokeKit.Stage, at: Vector3, t: number, big: boolean): Bolt
	local r = s.random
	local b: Bolt = { parts = {}, at = at, t = t, big = big }
	local high, wide = if big then 150 else 104, if big then 3.4 else 1.5
	local top = at + V(r:NextNumber(-16, 16), high, r:NextNumber(-16, 16))
	local function line(from: Vector3, to: Vector3, legs: number, w: number, jag: number)
		local a = from
		for k = 1, legs do
			local x = k / legs
			local c = from:Lerp(to, x) + (if k < legs then V(r:NextNumber(-jag, jag), r:NextNumber(-jag, jag) * 0.4, r:NextNumber(-jag, jag)) else Vector3.zero)
			local gap = c - a
			local thick = w * (1 - x * 0.35)
			local cf = CFrame.lookAt(a + gap / 2, c)
			table.insert(b.parts, { p = Kit.block(s.f, "Bolt", V(thick, thick, gap.Magnitude + thick * 0.6), cf, WHITE, lit(1)), see = 1 })
			table.insert(b.parts, { p = Kit.block(s.f, "Glow", V(thick * 2.7, thick * 2.7, gap.Magnitude + thick), cf, s.colour, lit(1)), see = 0.42 })
			if w > 1 and k % 3 == 0 then
				line(c, c + V(r:NextNumber(-1, 1), -0.8, r:NextNumber(-1, 1)).Unit * r:NextNumber(18, 32), 2, w * 0.4, 3)
			end
			a = c
		end
	end
	line(top, at, if big then 10 else 7, wide, high * 0.055)
	return b
end
function Big.Bolt(s)
	local MANY = 8
	local bolts: { Bolt } = {}
	local way = PokeKit.turn(s.way)
	for k = 1, MANY do
		-- (The first is right in front of whoever's looking, and then round both ways.)
		local n = k // 2 * (if k % 2 == 0 then 1 else -1)
		table.insert(bolts, bolt(s, (if s.home then s.at else s.C) + V(math.sin(way + n / MANY * math.pi * 2), 0, math.cos(way + n / MANY * math.pi * 2)) * (if s.home then 46 else s.wide * 1.06) + V(0, 0.4, 0), (k - 1) * 0.13, false))
	end
	local last = MANY * 0.13 + 0.42
	table.insert(bolts, bolt(s, s.C + V(0, 0.4, 0), last, true))
	-- Black clouds, there at once.
	local clouds: { { p: Part, at: Vector3, size: Vector3 } } = {}
	for k = 1, 16 do
		local a = k / 16 * math.pi * 2
		local far = s.wide * (if k % 2 == 0 then 0.82 else 0.36)
		for n = 1, 3 do
			local w = s.random:NextNumber(34, 52) * (1 - n * 0.12)
			table.insert(clouds, { p = Kit.egg(s.f, "Cloud", V(w, w * 0.5, w), AWAY, rgb(70, 70, 104):Lerp(rgb(104, 104, 146), n * 0.3), { fade = 1, shadow = false }), at = PokeKit.out(s, a + (n - 2) * 0.2, far + (n - 2) * 12) + V(0, 104 + n * 4 + k % 3 * 4, 0), size = V(w, w * 0.5, w) })
		end
	end
	for _, b in bolts do
		s.when(b.t, function()
			local near = math.clamp(1 - (b.at - s.at).Magnitude / 190, 0, 1)
			Effects.ring(b.at + V(0, 0.5, 0), WHITE, if b.big then 70 else 30, 0.4)
			Effects.ring(b.at + V(0, 0.6, 0), s.colour, if b.big then 48 else 20, 0.6)
			Effects.bits(b.at + V(0, 1, 0), { WHITE, s.colour, rgb(120, 116, 140) }, if b.big then 14 else 5, if b.big then 46 else 30, 0.9, 0.8)
			Effects.shake(if b.big then 1.2 else 0.2 + 0.5 * near)
			Sounds.play("crash", { at = if b.big then nil else b.at, pitch = if b.big then 0.55 else 0.8, volume = if b.big then 1 else 0.5 + 0.5 * near })
			if b.big then
				Effects.dome(b.at, s.colour, 60, 0.5)
				Effects.flare()
				Sounds.play("landBoom", { pitch = 0.6 })
			end
			if s.home then
				Strikes.onLand(b.at)
			end
		end)
	end
	s.when(0, Effects.flare)
	return function(t)
		s.dark(PokeKit.fade(t, s.seconds, 0.1, 0.9) * (if s.battle then 0.25 else 0.55))
		for _, b in bolts do
			local x = t - b.t
			-- (There, all but gone, and there again.)
			local on = if x < 0 then 0 elseif x < 0.09 then 1 elseif x < 0.14 then 0.3 elseif x < 0.26 then 1 else math.max(0, 1 - (x - 0.26) / (if b.big then 0.6 else 0.3))
			for _, p in b.parts do
				p.p.Transparency = 1 - on * p.see
			end
		end
		local here = PokeKit.fade(t, s.seconds, 0.16, 0.9)
		for k, c in clouds do
			c.p.Transparency = 1 - here
			s.put(c.p, CF(c.at + V(math.sin(t * 0.8 + k) * 3, (1 - here) * 30, 0)))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- An enormous meteor: over everybody's heads and down far behind the place; and then the wave from it gets here
---------------------------------------------------------------------------------------------------
function Big.Meteor(s)
	local LANDS, SIZE = 1.7, 82
	local side = s.way:Cross(Vector3.yAxis)
	local down = PokeKit.beyond(s, 460)
	local up = down - s.way * 300 + side * (if s.seed % 2 == 0 then 260 else -260) + V(0, 520, 0)
	local path = down - up
	local face = CFrame.lookAt(Vector3.zero, path)
	local rock: { { p: Part, off: CFrame } } = {}
	local fire: { { p: Part, off: CFrame, see: number } } = {}
	local r = s.random
	for k = 1, 9 do
		local w = V(r:NextNumber(0.6, 0.9), r:NextNumber(0.55, 0.85), r:NextNumber(0.6, 0.9)) * SIZE
		table.insert(rock, { p = Kit.block(s.f, "Rock", w, AWAY, if k % 2 == 0 then ASH else SOOT, SOFT), off = CF(V(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1)) * SIZE * 0.17) * A(r:NextNumber(0, 6), r:NextNumber(0, 6), 0) })
	end
	for _ = 1, 10 do
		local way = V(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1)).Unit
		table.insert(rock, { p = Kit.block(s.f, "Hot", V(0.09, 0.09, 0.5) * SIZE, AWAY, EMBER, lit(0)), off = CFrame.lookAt(way * SIZE * 0.52, way * SIZE * 0.52 + way:Cross(V(0.3, 1, 0.2)).Unit) })
	end
	table.insert(fire, { p = Kit.egg(s.f, "Halo", V(1.6, 1.6, 1.6) * SIZE, AWAY, s.colour, lit(0.6)), off = CF(), see = 0.4 })
	for k, x in { V(1.1, 3.6, 0.95), V(1.45, 5.8, 0.62), V(1.8, 8.4, 0.34) } do
		local wide, long = x.X * SIZE, x.Y * SIZE
		table.insert(fire, { p = Kit.egg(s.f, "Fire", V(wide, wide, long), AWAY, ({ rgb(255, 236, 150), rgb(255, 160, 48), rgb(255, 78, 34) })[k], lit(1)), off = CF(0, 0, long * 0.42 - SIZE * 0.3), see = x.Z })
	end
	for k = 1, 7 do
		local a, long = k / 7 * math.pi * 2, r:NextNumber(2.4, 4) * SIZE
		table.insert(fire, { p = Kit.egg(s.f, "Tongue", V(0.34 * SIZE, 0.34 * SIZE, long), AWAY, if k % 2 == 0 then EMBER else s.colour, lit(0.2)), off = CF(math.cos(a) * SIZE * 0.5, math.sin(a) * SIZE * 0.5, long * 0.42) * A(math.sin(a) * 0.12, -math.cos(a) * 0.12, 0), see = 0.8 })
	end
	-- What comes of it: light, a wave, a cloud with fire in it, and burning rocks all over the sky.
	local flash, blaze = Kit.ball(s.f, "Flash", 1, CF(down), rgb(255, 244, 214), lit(1)), Kit.ball(s.f, "Blaze", 1, CF(down), s.colour, lit(1))
	local wave, foam = PokeKit.hoop(s, "Wave", rgb(255, 226, 170), 44), PokeKit.hoop(s, "Wave", s.colour, 44)
	local cloud: { { p: Part, at: Vector3, size: number, hot: boolean, late: number } } = {}
	for k = 1, 26 do
		local cap = k > 10
		local a = k * 2.4
		table.insert(cloud, {
			p = Kit.ball(s.f, "Cloud", 1, CF(down), WHITE, { fade = 1, shadow = false, material = if k % 3 == 0 then NEON else nil }),
			at = if cap then V(math.sin(a) * (36 + k % 4 * 34), 200 + (k % 3) * 30, math.cos(a) * (36 + k % 4 * 34)) else V(math.sin(a) * 12, k * 18, math.cos(a) * 12),
			size = if cap then r:NextNumber(86, 118) else r:NextNumber(50, 66), hot = k % 3 == 0, late = if cap then 0.25 else 0,
		})
	end
	local bits: { { p: Part, tail: Part, v: Vector3 } } = {}
	for k = 1, 16 do
		local a, w = k / 16 * math.pi * 2 + r:NextNumber(-0.2, 0.2), r:NextNumber(7, 15)
		table.insert(bits, {
			p = Kit.block(s.f, "Rock", V(w, w, w), AWAY, ASH, SOFT), tail = Kit.egg(s.f, "Tail", V(w, w, w * 6), AWAY, if k % 2 == 0 then EMBER else s.colour, lit(0.25)),
			v = V(math.sin(a), 0, math.cos(a)) * r:NextNumber(50, 130) + V(0, r:NextNumber(150, 270), 0),
		})
	end
	s.when(0, function()
		Sounds.play("comet", { pitch = 0.55 })
		Sounds.play("riseLong", { pitch = 1.2, volume = 0.7 })
		Effects.rumble(0.45, LANDS)
	end)
	s.when(LANDS, function()
		Effects.flare()
		Effects.shake(0.7)
		Sounds.play("landBoom", { pitch = 0.45 })
		Sounds.play("crumble", { pitch = 0.5 })
	end)
	local WAVE = 420 -- studs a second
	local gets = LANDS + (down - s.at).Magnitude / WAVE
	s.when(gets, function()
		Effects.shake(1.3)
		Effects.rumble(1.1, 1.6)
		Effects.punch(1)
		PokeKit.onThrow(62)
		Sounds.play("crash", { pitch = 0.6 })
		Sounds.play("herGust", { pitch = 0.6 })
		Effects.bits(s.at + V(0, 1, 0), { Palette.Earth, Palette.Stone, Palette.Leaf }, 18, 40, 0.9, 1.1)
	end)
	return function(t)
		local k = t / LANDS
		if k < 1 then
			local at = up + path * k ^ 1.25
			for _, x in rock do
				s.put(x.p, CF(at) * A(t * 1.7, t, 0) * x.off)
			end
			for n, x in fire do
				x.p.Transparency = 1 - x.see * math.min(1, 0.55 + k * 2) + math.sin(t * 40 + n * 2) * 0.05
				s.put(x.p, face.Rotation * x.off + at)
			end
			return
		end
		local x = t - LANDS
		if rock[1].p.Transparency < 1 then
			for _, y in rock do
				y.p.Transparency = 1
			end
			for _, y in fire do
				y.p.Transparency = 1
			end
		end
		local b = math.clamp(x / 1.3, 0, 1)
		local w = 420 * out(b)
		flash.Size, flash.Transparency = V(w, w, w) * 0.7, math.min(1, b * 1.5) ^ 2
		blaze.Size, blaze.Transparency = V(w, w, w), 0.35 + 0.65 * b
		local far = x * WAVE
		local faint = math.clamp(x / 2.4, 0, 1)
		wave(CF(down + V(0, 12 * (1 - faint) + 41 * math.clamp((far - 260) / 160, 0, 1), 0)), far * 2, 26 * (1 - faint) + 2, (30 * (1 - faint) + 1) * (if s.battle then 0.3 else 1), math.max(if s.battle then 0.6 else 0.15, 0.55 * math.clamp((far - 200) / 160, 0, 1)) + 0.4 * faint + (if faint >= 1 then 1 else 0))
		foam(CF(down + V(0, 6, 0)), far * 1.6, 34 * (1 - faint) + 2, 9, 0.35 + 0.65 * faint)
		local gone = smooth((s.seconds - t) / 1.6)
		for n, c in cloud do
			local y = out(math.clamp((x - c.late) / 1.5, 0, 1))
			local cool = math.clamp((x - 0.7) / 3, 0, 1)
			local size = c.size * (0.2 + 0.8 * y) * (1 + x * 0.03)
			c.p.Size = V(size, size, size)
			c.p.Color = if c.hot then EMBER:Lerp(s.colour, cool) else rgb(255, 170, 90):Lerp(rgb(112, 86, 96), cool)
			c.p.Transparency = if x < c.late then 1 else 1 - gone * (if c.hot then 0.8 * (1 - cool * 0.7) else 0.96)
			s.put(c.p, CF(down + V(c.at.X * y, c.at.Y * y + x * 5, c.at.Z * y) + V(0, math.sin(t + n) * 3, 0)))
		end
		for _, y in bits do
			local at = y.v * x - V(0, 46 * x * x, 0)
			local here = at.Y > -10
			y.p.Transparency, y.tail.Transparency = if here then 0 else 1, if here then 0.25 else 1
			if here then
				local on = y.v - V(0, 92 * x, 0)
				s.put(y.p, CF(down + at) * A(x * 5, x * 3, 0))
				s.put(y.tail, CFrame.lookAt(down + at, down + at - on) * CF(0, 0, -y.tail.Size.Z * 0.4))
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- A colossal pet: up from behind the place, a roar, two jumps, and down again
---------------------------------------------------------------------------------------------------
local GIANTS = {
	{ pet = "raccoon", size = 58, pitch = 1.25 }, { pet = "hamster", size = 60, pitch = 1.5 }, { pet = "panda", size = 56, pitch = 0.9 },
	{ pet = "penguin", size = 60, pitch = 1.35 }, { pet = "lion", size = 54, pitch = 0.8 }, { pet = "axolotl", size = 58, pitch = 1.4 },
}
function Big.Giant(s)
	local about = GIANTS[s.seed % #GIANTS + 1]
	local view = PetView.make(about.pet, s.f, nil, { size = about.size })
	for _, d in view.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	local spot = PokeKit.beyond(s, if s.home then 290 else 240)
	local stand = CFrame.lookAt(spot, spot - s.way)
	local ROAR, JUMP, EVERY = 1.15, 3.6, 1.35
	local mouth = V(0, view.top * 0.62, -about.size * 1.3)
	local function splash(much: number)
		Effects.hoop(spot + V(0, 1, 0), WHITE, about.size * 7 * much, 1.5)
		Effects.hoop(spot + V(0, 1, 0), WHITE, about.size * 4.4 * much, 1.1)
		Effects.shake(0.9 * much)
		Sounds.play("landBoom", { pitch = 0.5 })
	end
	s.when(0, function()
		splash(1)
		Effects.rumble(0.8, 1)
		Sounds.play("crumble", { pitch = 0.6 })
	end)
	s.when(ROAR, function()
		local from = stand * mouth
		Sounds.play("titanRoar", { pitch = about.pitch })
		Effects.rumble(1.2, 1.5)
		Effects.punch(1)
		for k = 0, 2 do
			Effects.hoop(from + s.way * k * -24, if k == 1 then WHITE else s.colour, about.size * (5.5 + k * 3), 1 + k * 0.3, CFrame.lookAt(from, s.at + V(0, 10, 0)).Rotation * A(math.pi / 2, 0, 0))
		end
	end)
	for k = 1, 2 do
		s.when(JUMP + k * EVERY, function()
			splash(1.1)
			PokeKit.onThrow(44)
		end)
	end
	local eye = s.at + V(0, 6, 0)
	return function(t)
		local come = Effects.pop(math.clamp(t / 0.8, 0, 1))
		local go = smooth((t - (s.seconds - 1.3)) / 1.2)
		local x = (t - JUMP) / EVERY
		local hop = if x > 0 and x < 2 then math.sin(x % 1 * math.pi) else 0
		local at = stand * CF(0, (come - 1) * about.size * 4.4 - go * about.size * 5 + hop * 58 - 10, 0)
		local r = t - ROAR
		local joy = if hop > 0 then 0.95 else 0
		if r > -0.45 and r < 1.5 then
			-- (Back on its heels, and into it.)
			local back = if r < 0 then smooth((r + 0.45) / 0.45) else 1 - smooth(r / 0.2)
			at *= A(0.3 * back - 0.16 * math.sin(math.clamp(r / 1.5, 0, 1) * math.pi), 0, if r > 0 then math.sin(t * 46) * 0.013 else 0)
		end
		PetView.pose(view, at, t, joy, eye)
	end
end

---------------------------------------------------------------------------------------------------
-- Twenty raccoons, all the way round, in a great hurry
---------------------------------------------------------------------------------------------------
type Coon = { parts: { { p: Part, off: CFrame, leg: number? } }, late: number, off: number, beat: number, hop: number }
local FUR, PALE, MASK, SNOUT = rgb(142, 140, 156), rgb(222, 220, 230), rgb(48, 44, 62), rgb(236, 232, 238)
local function coon(s: PokeKit.Stage, late: number, off: number, big: number): Coon
	local c: Coon = { parts = {}, late = late, off = off, beat = s.random:NextNumber(0, 6), hop = s.random:NextNumber(0, 6) }
	local function add(name: string, size: Vector3, at: CFrame, colour: Color3, leg: number?)
		table.insert(c.parts, { p = Kit.egg(s.f, name, size * big, AWAY, colour, SOFT), off = CF(at.Position * big) * at.Rotation, leg = leg })
	end
	add("Body", V(2.6, 2.4, 3.9), CF(0, 2.1, 0.3), FUR)
	add("Head", V(2.7, 2.3, 2.2), CF(0, 3.1, -2), FUR)
	add("Mask", V(2.56, 0.9, 1.2), CF(0, 3.25, -2.62), MASK)
	add("Snout", V(1.1, 0.9, 1.3), CF(0, 2.68, -3), SNOUT)
	add("Nose", V(0.5, 0.4, 0.4), CF(0, 2.86, -3.6), MASK)
	for _, side in { -1, 1 } do
		add("Eye", V(0.52, 0.6, 0.3), CF(side * 0.62, 3.3, -3.12), WHITE)
		add("Ear", V(0.9, 1.1, 0.5), CF(side * 0.95, 4.15, -1.8) * A(0, 0, side * -0.3), MASK)
		add("Leg", V(0.8, 1.5, 0.9), CF(side * 0.75, 0.75, -0.9), MASK, side)
		add("Leg", V(0.8, 1.5, 0.9), CF(side * 0.75, 0.75, 1.5), MASK, -side)
	end
	for k = 1, 3 do
		add("Tail", V(1.6 - k * 0.16, 1.6 - k * 0.16, 1.7), CF(0, 2.2 + k * 0.52, 1.6 + k * 1.08) * A(0.4, 0, 0), if k % 2 == 0 then PALE else MASK)
	end
	return c
end
function Big.Raccoons(s)
	local MANY, big = if s.calm then 10 else 20, if s.battle then 2.1 else 1.7
	-- (Round and round the plaza, among everybody; round the top of an arena's wall; round the edge of her floor.)
	local far = if s.home then 41 else s.wide * (if s.C.Y > 100 then 0.97 else 1.03)
	local high = if s.home or s.C.Y > 100 then 0.4 else 8.2
	local square = not s.home and s.C.Y < 100
	local FAST = (if s.home then 66 else 100) / far
	local pack: { Coon } = {}
	for k = 1, MANY do
		table.insert(pack, coon(s, (k - 1) * 0.062 + s.random:NextNumber(-0.02, 0.02), ((k % 3) - 1) * 4.2 * big + s.random:NextNumber(-1, 1), big * s.random:NextNumber(0.8, 1.2)))
	end
	local gap = s.at - s.C
	local mine = if gap.Magnitude > 6 then PokeKit.turn(gap) else PokeKit.turn(s.way)
	-- (They're already on their way as it starts, and past this player within a second or two.)
	local begins = mine - (if s.home then 0.5 else 1.05)
	local function spot(turn: number): Vector3
		local x, z = math.sin(turn), math.cos(turn)
		local out_ = if square then far / math.max(math.abs(x), math.abs(z)) else far
		return s.C + V(x * out_, high, z * out_)
	end
	local puffs: { { p: Part, at: Vector3, from: number } } = {}
	for _ = 1, 10 do
		table.insert(puffs, { p = Kit.ball(s.f, "Dust", 1, AWAY, Palette.SandLight, { fade = 1, shadow = false }), at = Vector3.zero, from = -9 })
	end
	local puff, nextPuff = 0, 0
	for k = 0, 11 do
		s.when(k * 0.6, function()
			local at = spot(begins + (k * 0.6 + 0.2) * FAST - 0.4)
			Sounds.play("hop", { at = at, pitch = 1.7 + k % 3 * 0.2 })
			Sounds.play("body", { at = at, pitch = 0.8, volume = 0.8 })
		end)
	end
	s.when(0, function()
		Sounds.play("crumble", { pitch = 1.3, volume = 0.8 })
		Effects.rumble(0.55, 3)
	end)
	return function(t)
		local left = s.seconds - t
		for k, c in pack do
			local turn = begins + (t - c.late * 5 / 3 + 0.35) * FAST
			local at, on = spot(turn), spot(turn + 0.03)
			local flat = CFrame.lookAt(at, on)
			local beat = t * 19 + c.beat
			local up = math.abs(math.sin(beat)) * 1.3 * big + math.max(0, math.sin(t * 2.6 + c.hop) - 0.72) * 22
			-- (Down into the ground at the end, one after another, like something with a hole to get to.)
			local gone = smooth((0.7 - left + c.late * 0.3) / 0.6)
			local cf = flat * CF(c.off, up - gone * 9 * big, 0) * A(math.cos(beat) * 0.2 + (if up > 4 then 0.3 else 0), 0, math.sin(beat * 0.5) * 0.1)
			for _, x in c.parts do
				s.put(x.p, if x.leg then cf * x.off * CF(0, 0, math.sin(beat + x.leg * 1.6) * 0.9 * big) * A(math.sin(beat + x.leg * 1.6) * 0.8, 0, 0) else cf * x.off)
			end
			if t >= nextPuff and k == puff % MANY + 1 then
				nextPuff = t + 0.07
				puff += 1
				local p = puffs[puff % #puffs + 1]
				p.at, p.from = at, t
			end
		end
		for _, p in puffs do
			local x = math.clamp((t - p.from) / 0.8, 0, 1)
			local w = (3 + 6 * out(x)) * (if s.battle then 0.6 else 1)
			p.p.Size = V(w, w * 0.8, w)
			p.p.Transparency = 0.35 + 0.65 * x
			s.put(p.p, CF(p.at + V(0, 1 + 3 * x, 0)))
		end
	end
end

return Big
