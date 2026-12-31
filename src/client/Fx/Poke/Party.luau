--!strict
-- The owner's pokes for a good time: confetti, fireworks, money coming down, everybody dancing, bubbles, and a
-- light on the owner that everyone looks at.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local PokeKit = require(script.Parent.Parent.PokeKit)
local Effects = require(script.Parent.Parent.Effects)
local Sounds = require(script.Parent.Parent.Sounds)
local Poses = require(script.Parent.Parent.Parent.Controllers.Poses)
local Shaft = require(script.Parent.Parent.Parent.Views.Shaft)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE, GOLD = Palette.White, Palette.Gold
local AWAY = CF(0, -440, 0)
local SOFT: Kit.Look = { shadow = false }
local FLAT = A(0, 0, math.pi / 2) -- (a cylinder lies along its own X)
local smooth, out = PokeKit.smooth, Effects.out
local ROSE, AIR = rgb(255, 120, 170), rgb(110, 200, 255)

local Party: { [string]: PokeKit.Poke } = {}

local function lit(fade: number): Kit.Look
	return { material = NEON, fade = fade, shadow = false }
end

---------------------------------------------------------------------------------------------------
-- Six great party poppers, and the paper out of them
---------------------------------------------------------------------------------------------------
function Party.Confetti(s)
	local COLOURS = { GOLD, WHITE, AIR, GOLD, ROSE, WHITE }
	local r, big = s.random, if s.battle then 0.6 else 1
	local first = PokeKit.turn(s.way)
	type Popper = { parts: { { p: Part, off: CFrame } }, at: CFrame }
	local poppers: { Popper } = {}
	for k = 1, 6 do
		local at = PokeKit.out(s, first + (k - 1) / 6 * math.pi * 2, if s.battle then s.wide * 1.02 else s.wide * 0.62)
		local p: Popper = { parts = {}, at = CFrame.lookAt(at, V(s.C.X, at.Y, s.C.Z)) * A(-0.42, 0, 0) }
		for n = 1, 5 do
			local w = (2.2 + n * 1.7) * big
			table.insert(p.parts, { p = Kit.cylinder(s.f, "Popper", w, 3.3 * big, AWAY, if n % 2 == 1 then COLOURS[k] else (if COLOURS[k] == WHITE then ROSE else WHITE), SOFT), off = CF(0, (n * 3.1 - 1) * big, 0) * FLAT })
		end
		table.insert(p.parts, { p = Kit.cylinder(s.f, "Lip", 12 * big, 0.9 * big, AWAY, GOLD, SOFT), off = CF(0, 16.4 * big, 0) * FLAT })
		table.insert(poppers, p)
	end
	local papers: { { p: Part, from: Vector3, v: Vector3, late: number, a: number, spin: Vector3, fall: number, size: Vector3 } } = {}
	local many = if s.calm then 80 else 168
	for k = 1, many do
		local n = k % 6 + 1
		local at = poppers[n].at
		local w = r:NextNumber(1.1, 2) * (if s.battle then 0.75 else 1.15)
		local size = if k % 5 == 0 then V(w * 0.5, 0.08, w * 2.6) else V(w, 0.08, w * 1.5)
		local way = (at * A(r:NextNumber(-0.45, 0.35), 0, r:NextNumber(-0.5, 0.5))).UpVector
		table.insert(papers, {
			p = Kit.block(s.f, "Paper", size, AWAY, COLOURS[r:NextInteger(1, 6)], SOFT), from = (at * CF(0, 16 * big, 0)).Position, v = way * r:NextNumber(60, 190),
			late = if k > many * 0.62 then 1.5 + (n - 1) * 0.12 else 0, a = r:NextNumber(0, 6), spin = V(r:NextNumber(2, 7), r:NextNumber(-2, 2), r:NextNumber(-5, 5)), fall = r:NextNumber(8, 13), size = size,
		})
	end
	local function bang(k: number, much: number)
		local mouth = (poppers[k].at * CF(0, 17 * big, 0)).Position
		Effects.ring(mouth, WHITE, 26 * big * much, 0.35, poppers[k].at.Rotation)
		Effects.silk(mouth, COLOURS, 5)
	end
	s.when(0, function()
		Sounds.play("landBoom", { pitch = 1.5, volume = 0.7 })
		Sounds.play("pop", { pitch = 0.6 })
		Sounds.play("fanfare", { pitch = 1.1, volume = 0.8 })
		Effects.punch(0.6)
		for k = 1, 6 do
			bang(k, 1)
		end
	end)
	for k = 1, 6 do
		s.when(1.5 + (k - 1) * 0.12, function()
			Sounds.play("pop", { pitch = 0.7 + k * 0.08 })
			bang(k, 0.7)
		end)
	end
	return function(t)
		local up = 1 - smooth((t - 3) / 0.7)
		for k, p in poppers do
			local since = if t >= 1.5 + (k - 1) * 0.12 then t - 1.5 - (k - 1) * 0.12 else t
			local kick = math.max(0, 1 - since / 0.3)
			local at = p.at * CF(0, -26 * (1 - up) * big - kick * kick * 5, 0)
			for _, x in p.parts do
				s.put(x.p, at * x.off)
			end
		end
		local left = s.seconds - t
		for _, x in papers do
			local k = t - x.late
			if k < 0 then
				x.p.Transparency = 1
				continue
			end
			x.p.Transparency = 0
			-- (Stopped by the air, and then down, turning over and over.)
			local gone = (1 - math.exp(-k * 1.9)) / 1.9
			local at = x.from + x.v * gone - V(0, x.fall * k * math.min(1, k * 0.6), 0) + V(math.sin(k * 2.1 + x.a), 0, math.cos(k * 1.7 + x.a)) * math.min(3, k * 2)
			local low = at.Y < s.C.Y + 0.6
			if low then
				at = V(at.X, s.C.Y + 0.6, at.Z)
			end
			local turn = if low then A(0, x.a, 0) else A(x.a + x.spin.X * k, x.spin.Y * k, math.sin(x.spin.Z * k) * 1.1)
			if left < 0.8 then
				x.p.Size = x.size * math.max(0.05, left / 0.8)
			end
			s.put(x.p, CF(at) * turn)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Ten seconds of fireworks, and some of them are paws
---------------------------------------------------------------------------------------------------
local RAYS = 34
-- (Where each spark of one flies to: all over a ball, a ring with a heart to it, or a paw facing you.)
local function ball(k: number): Vector3
	local y = 1 - (k - 0.5) / RAYS * 2
	local r, a = math.sqrt(1 - y * y), k * 2.39996
	return V(math.cos(a) * r, y, math.sin(a) * r)
end
local function hoop(k: number): Vector3
	if k > 22 then
		return ball((k - 22) * 2.7) * 0.42
	end
	local a = k / 22 * math.pi * 2
	return V(math.cos(a), math.sin(a), math.cos(a) * 0.45)
end
local function paw(k: number): Vector3
	if k <= 14 then
		local a = k / 14 * math.pi * 2
		return V(math.cos(a) * 0.52, math.sin(a) * 0.4 - 0.34, 0)
	end
	local toe = (k - 15) // 5
	local a, side = (k % 5) / 5 * math.pi * 2, (toe - 1.5)
	return V(side * 0.46 + math.cos(a) * 0.15, 0.58 - math.abs(side) * 0.24 + math.sin(a) * 0.21, 0)
end
function Party.Fireworks(s)
	local COLOURS = { GOLD, ROSE, AIR, WHITE }
	local SLOTS, APART, LIFE = 4, 0.54, 1.75
	local r = s.random
	type Slot = { rays: { Part }, core: Part, tail: Part }
	local slots: { Slot } = {}
	for _ = 1, SLOTS do
		local slot: Slot = { rays = {}, core = Kit.ball(s.f, "Core", 1, AWAY, WHITE, lit(1)), tail = Kit.egg(s.f, "Tail", V(1, 1, 1), AWAY, GOLD, lit(1)) }
		for _ = 1, RAYS do
			table.insert(slot.rays, Kit.block(s.f, "Ray", V(1, 1, 1), AWAY, WHITE, lit(1)))
		end
		table.insert(slots, slot)
	end
	local many = math.floor((s.seconds - LIFE - 0.1) / APART) + 1
	type Shell = { t: number, at: Vector3, face: CFrame, wide: number, kind: number, colour: Color3, down: number }
	local shells: { Shell } = {}
	local first = PokeKit.turn(s.way)
	for k = 1, many do
		-- (The first right in front of you, and big; then all round, but mostly where you're looking.)
		local a = first + (if k == 1 then 0 else r:NextNumber(-1.25, 1.25) + (if k % 5 == 0 then math.pi else 0))
		local far = if k == 1 then 120 else r:NextNumber(105, 170)
		local at = s.at + V(math.sin(a) * far, (if k == 1 then 72 else r:NextNumber(66, 122)), math.cos(a) * far)
		local kind = if k % 3 == 1 then 3 elseif k % 3 == 2 then 1 else 2
		table.insert(shells, { t = 0.1 + (k - 1) * APART, at = at, face = CFrame.lookAt(at, V(s.at.X, at.Y - 20, s.at.Z)) * A(0, math.pi, 0), wide = (if k == 1 or k == many then 46 else r:NextNumber(30, 40)), kind = kind, colour = COLOURS[(k - 1) % 4 + 1], down = if kind == 1 then 15 else 7 })
	end
	for k, x in shells do
		s.when(x.t, function()
			local slot = slots[(k - 1) % SLOTS + 1]
			for n, p in slot.rays do
				p.Color = if n % 6 == 0 and x.kind ~= 3 then WHITE else x.colour
			end
			slot.core.Color = x.colour
			slot.tail.Color = COLOURS[k % 4 + 1]
			Sounds.play("landBoom", { pitch = 1.35 + k % 3 * 0.12, volume = 0.65 })
			Sounds.play("crack", { pitch = 1.3, volume = 0.5 })
			if k == 1 or k == many then
				Effects.shake(0.4)
			end
		end)
	end
	s.when(0, function()
		Sounds.play("rise", { pitch = 1.6, volume = 0.5 })
	end)
	return function(t)
		for n, slot in slots do
			local now: Shell?, on: Shell? = nil, nil
			for k = n, many, SLOTS do
				local x = shells[k]
				if t >= x.t and t < x.t + LIFE then
					now = x
				elseif x.t > t and not on then
					on = x
				end
			end
			-- (The next one of these on its way up.)
			local tail = slot.tail
			local up = if on then 1 - (on.t - t) / 0.42 else -1
			tail.Transparency = if on and up > 0 then 0.15 else 1
			if on and up > 0 then
				tail.Size = V(1.5, 14 * (1.1 - up * 0.6), 1.5)
				s.put(tail, CF(on.at - V(0, (1 - out(up)) * 74, 0)))
			end
			if not now then
				for _, p in slot.rays do
					p.Transparency = 1
				end
				slot.core.Transparency = 1
				continue
			end
			local x = now :: Shell
			local k = (t - x.t) / LIFE
			local far = x.wide * (1 - math.exp(-k * 7))
			local thin = (1 - k) ^ 1.4
			local c = math.clamp((t - x.t) / 0.28, 0, 1)
			local w = x.wide * (0.35 + 0.75 * out(c))
			slot.core.Size, slot.core.Transparency = V(w, w, w), 0.25 + 0.75 * c
			s.put(slot.core, CF(x.at))
			for m, p in slot.rays do
				local way = if x.kind == 1 then ball(m) elseif x.kind == 2 then hoop(m) else paw(m)
				local spot = (x.face * CF(way * far)).Position - V(0, x.down * k * k * 1.6, 0)
				local long = math.max(0.3, x.wide * 0.5 * math.exp(-k * 5) + 3 * thin)
				p.Size = V(1.9 * thin + 0.08, 1.9 * thin + 0.08, long + 1)
				p.Transparency = math.clamp((k - 0.62) / 0.38, 0, 1)
				local from = x.at + V(0, x.down * k, 0)
				s.put(p, if (spot - from).Magnitude > 0.5 then CFrame.lookAt(spot, spot * 2 - from) else CF(spot))
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Money coming down, and one enormous coin. (What everybody's paid is the server's: this is to look at.)
---------------------------------------------------------------------------------------------------
function Party.Coins(s)
	local MANY, FAST = if s.calm then 26 elseif s.battle then 44 else 72, 46
	local r, wide = s.random, if s.battle then 2 else 2.7
	type Coin = { p: Part, face: Part, late: number, every: number, a: number, turn: number, round: number, at: Vector3, from: number }
	local coins: { Coin } = {}
	for k = 1, MANY do
		local every = r:NextNumber(2.2, 3.1)
		table.insert(coins, {
			p = Kit.cylinder(s.f, "Coin", wide, 0.42, AWAY, if k % 3 == 0 then Palette.Yellow else GOLD, { shine = 0.15, shadow = false }), face = Kit.cylinder(s.f, "Face", wide * 0.62, 0.5, AWAY, rgb(255, 226, 122), SOFT),
			late = r:NextNumber(0, every) - every * 0.6, every = every, a = r:NextNumber(0, 6), turn = r:NextNumber(5, 9), round = -1, at = s.C, from = 60,
		})
	end
	local HIGH, BIG = if s.battle then 66 else 30, if s.battle then 15 else 19
	local gold: { { p: Part, off: CFrame } } = {
		{ p = Kit.cylinder(s.f, "Great", BIG, BIG * 0.11, AWAY, GOLD, { shine = 0.15, shadow = false }), off = A(math.pi / 2, 0, 0) * FLAT },
		{ p = Kit.cylinder(s.f, "Great", BIG * 0.8, BIG * 0.13, AWAY, rgb(255, 214, 92), SOFT), off = A(math.pi / 2, 0, 0) * FLAT },
		{ p = Kit.egg(s.f, "Cocoon", V(0.36, 0.52, 0.2) * BIG, AWAY, rgb(232, 146, 26), SOFT), off = CF(0, 0, 0) },
		{ p = Kit.egg(s.f, "Glint", V(0.07, 0.16, 0.22) * BIG, AWAY, WHITE, SOFT), off = CF(-0.09 * BIG, 0.09 * BIG, 0) * A(0, 0, -0.3) },
	}
	for k = 1, 28 do
		table.insert(gold, { p = Kit.block(s.f, "Rim", V(BIG * 0.13, BIG * 0.06, BIG * 0.16), AWAY, rgb(255, 176, 30), SOFT), off = A(0, 0, k / 28 * math.pi * 2) * CF(0, BIG * 0.49, 0) })
	end
	local rays: { Part } = {}
	for _ = 1, 10 do
		table.insert(rays, Kit.egg(s.f, "Ray", V(BIG * 0.12, BIG * 1.5, BIG * 0.05), AWAY, Palette.Yellow, lit(0.4)))
	end
	s.when(0, function()
		Sounds.play("register")
		Sounds.play("coins", { pitch = 0.9 })
		Sounds.play("winBig", { volume = 0.7 })
		Effects.sparkle(s.front + V(0, HIGH, 0), Palette.Yellow, 40, 40, 1)
		Effects.ring(s.front + V(0, HIGH, 0), Palette.Yellow, BIG * 3.4, 0.5, CFrame.lookAt(Vector3.zero, s.way) * A(math.pi / 2, 0, 0))
	end)
	for k = 1, 7 do
		s.when(k * 1.2, function()
			Sounds.play("coins", { pitch = 1 + k % 3 * 0.12, volume = 0.45 })
		end)
	end
	return function(t)
		local me = s.me()
		local mine = if me then me.CFrame.Position else s.at
		local left = s.seconds - t
		for k, c in coins do
			local x = t - c.late
			local round = math.floor(x / c.every)
			local k_ = x - round * c.every
			if round ~= c.round then
				c.round = round
				-- (Half of them round whoever's looking; in a battle, only round the edge.)
				local n = math.noise(k * 3.17, round * 7.7, s.seed % 97) * 40
				local far = if s.battle then s.wide * (0.72 + 0.26 * (n % 1)) elseif k % 2 == 0 then 6 + 30 * (n % 1) else s.wide * (0.15 + 0.8 * (n % 1))
				c.at = (if k % 2 == 0 and not s.battle then V(mine.X, s.C.Y, mine.Z) else s.C) + V(math.sin(n * 7) * far, 0, math.cos(n * 7) * far)
				c.from = if round <= 0 then 14 + 50 * (n * 3 % 1) else 72
			end
			-- Down, one bounce, and it lies there a moment.
			local y = c.from - FAST * k_
			local since = k_ - c.from / FAST
			if since > 0 then
				y = math.max(0, 15 * since - 34 * since * since)
			end
			local spot = c.at + V(0, y + wide / 2 + 0.2, 0)
			local size = math.min(1, k_ / 0.15, (c.every - k_) / 0.3, left / 0.5)
			if size > 0 and since > -0.35 and (spot - mine).Magnitude < 5.4 then
				-- (Run through one and it's gone, with a chink.)
				c.at = V(0, -900, 0)
				Effects.sparkle(spot, Palette.Yellow, 8, 10, 0.5)
				Sounds.play("ding", { pitch = 1.2, volume = 0.6 })
			end
			size = math.max(0.02, size)
			c.p.Size, c.face.Size = V(0.42, wide * size, wide * size), V(0.5, wide * 0.62 * size, wide * 0.62 * size)
			local cf = CF(spot) * A(0, c.a + t * c.turn, 0) * A(math.pi / 2, 0, 0) * FLAT
			s.put(c.p, cf)
			s.put(c.face, cf)
		end
		local come = Effects.pop(math.clamp(t / 0.35, 0, 1)) * smooth(left / 0.45)
		local high = CF(s.front + V(0, HIGH + math.sin(t * 2) * 1.6 + (1 - come) * 70, 0))
		local cf = high * A(0, PokeKit.turn(s.way) + math.pi + t * 2.1 + 5 * math.exp(-t * 2.4) - 5, 0)
		for _, x in gold do
			s.put(x.p, cf * x.off)
		end
		local face = high * CFrame.lookAt(Vector3.zero, s.way)
		for k, p in rays do
			p.Transparency = 0.55 + 0.12 * math.sin(t * 5 + k * 2)
			s.put(p, face * A(0, 0, k / 10 * math.pi * 2 + t * 0.4) * CF(0, BIG * 1.25, 0))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- A mirror ball over the middle, coloured lights going round, and everybody dances: except in a battle, where
-- only whoever's waiting does
---------------------------------------------------------------------------------------------------
function Party.Dance(s)
	local HIGH, R = if s.battle then 58 else 34, if s.battle then 8 else 9.5
	local LIGHTS = { ROSE, AIR, GOLD, rgb(150, 130, 255) }
	local tiles: { { p: Part, off: CFrame } } = { { p = Kit.ball(s.f, "Ball", R * 1.94, AWAY, rgb(148, 156, 190), { shadow = false, shine = 0.3 }), off = CF() } }
	for row = 1, 7 do
		local up = (row - 4) * 0.4
		local n = math.max(5, math.floor(14 * math.cos(up)))
		for k = 1, n do
			local shine = (k * 5 + row * 3) % 7
			table.insert(tiles, {
				p = Kit.block(s.f, "Tile", V(R * 0.36, R * 0.34, 0.5), AWAY, if shine == 0 then WHITE elseif shine < 3 then rgb(206, 216, 240) else rgb(168, 180, 214), if shine == 0 then lit(0) else { shadow = false, shine = 0.35 }),
				off = A(0, (k + row % 2 * 0.5) / n * math.pi * 2, 0) * A(up, 0, 0) * CF(0, 0, -R * 0.97),
			})
		end
	end
	table.insert(tiles, { p = Kit.cylinder(s.f, "Rope", 0.7, 90, AWAY, Palette.Trim, SOFT), off = CF(0, 45 + R * 0.9, 0) * FLAT })
	type Beam_ = { ray: Part, pool: Part, a: number, speed: number, far: number }
	local beams: { Beam_ } = {}
	for k = 1, if s.calm then 6 else 12 do
		local colour = LIGHTS[k % 4 + 1]
		table.insert(beams, {
			ray = Kit.cylinder(s.f, "Ray", 1, 1, AWAY, colour, lit(1)), pool = Kit.cylinder(s.f, "Pool", 1, 0.12, AWAY, colour, lit(1)),
			a = k / 12 * math.pi * 2, speed = if k % 2 == 0 then 0.5 else -0.38, far = if s.battle then s.wide * 0.9 else 12 + 44 * (k * 0.618 % 1),
		})
	end
	s.when(0, function()
		Sounds.play("shove", { pitch = 0.7 })
		Sounds.play("gateOpen", { pitch = 1.7, volume = 0.5 })
		Sounds.play("reveal", { pitch = 1.1 })
		Effects.sparkle(s.front + V(0, HIGH, 0), WHITE, 40, 46, 1.1)
	end)
	for k = 1, 5 do
		s.when(k * 1.6, function()
			Effects.sparkle(s.front + V(0, HIGH, 0), LIGHTS[k % 4 + 1], 26, 40, 1)
		end)
	end
	local danced: { [Model]: boolean } = {}
	s.poses = function(now, t)
		if t > s.seconds - 0.7 then
			for m in danced do
				danced[m] = nil
				Poses.rest(m)
			end
			return
		end
		for k, p in s.people() do
			if not p.fighting and p.model:GetAttribute("Training") == nil then
				danced[p.model] = true
				local v = p.root.AssemblyLinearVelocity
				Poses.dance(p.model, now, if p.me then s.seed else k, v.X * v.X + v.Z * v.Z > 9)
			end
		end
	end
	s.done = function()
		for m in danced do
			Poses.rest(m)
		end
	end
	return function(t)
		local on = PokeKit.fade(t, s.seconds, 0.15, 0.7)
		s.dark(on * (if s.battle then 0.12 else 0.5))
		local come = out(math.clamp(t / 0.4, 0, 1)) * smooth((s.seconds - t) / 0.6)
		local centre = s.front + V(0, HIGH + 70 * (1 - come), 0)
		local cf = CF(centre) * A(0, t * 0.9, 0)
		for _, x in tiles do
			s.put(x.p, cf * x.off)
		end
		-- (All of them jump on the beat.)
		local beat = math.exp(-(t * 2.36 % 1) * 4)
		for k, b in beams do
			local a = b.a + t * b.speed
			local far = b.far * (0.75 + 0.25 * math.sin(t * 0.9 + k))
			local to = s.front + V(math.sin(a) * far, 0.45 + k * 0.012, math.cos(a) * far)
			local gap = to - centre
			local w = (if s.battle then 6 else 11) * (0.9 + 0.2 * beat)
			b.ray.Size = V(gap.Magnitude, w * 0.34, w * 0.34)
			b.ray.Transparency = 1 - on * (if s.battle then 0.07 else 0.16 + 0.1 * beat)
			b.pool.Size = V(0.12, w * 1.7, w * 1.7)
			b.pool.Transparency = 1 - on * (if s.battle then 0.25 else 0.42 + 0.25 * beat)
			s.put(b.ray, CFrame.lookAt(centre + gap / 2, to) * A(0, math.pi / 2, 0))
			s.put(b.pool, CF(to) * FLAT)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Bubbles, big ones and one enormous one. Run into one and it goes pop, and up you go
---------------------------------------------------------------------------------------------------
function Party.Bubble(s)
	local TINT, PALE = s.colour, rgb(206, 244, 255)
	local r = s.random
	type Bub = { p: Part, rim: Part, glint: Part, small: Part, at: Vector3, size: number, late: number, up: number, a: number, gone: boolean, pops: number }
	local all: { Bub } = {}
	local many = if s.calm then 18 else 40
	for k = 1, many do
		local great = k == 1
		local size = if great then (if s.battle then 26 else 30) else r:NextNumber(5, 13) * (if s.battle then 0.6 else 1)
		local a = k * 2.4 + s.seed
		local far = if s.battle then s.wide * r:NextNumber(0.8, 1.1) else s.wide * (0.12 + 0.85 * math.sqrt(k / many))
		local at = PokeKit.out(s, a, far)
		if great then
			at = if s.battle then s.C + s.way * s.wide * 1.2 else s.front
		elseif k % 3 == 0 and not s.battle then
			-- (Some of them right by whoever's looking.)
			at = s.at + V(math.sin(a), 0, math.cos(a)) * r:NextNumber(12, 34)
		end
		local late = if great then 0 elseif k % 2 == 0 then r:NextNumber(-1.6, 0) else r:NextNumber(0, 3.4)
		table.insert(all, {
			p = Kit.ball(s.f, "Bubble", size, AWAY, TINT, { fade = 0.74, shine = 0.25, shadow = false }), rim = Kit.ball(s.f, "Rim", size * 1.02, AWAY, PALE, { material = Enum.Material.ForceField, fade = 0.35, shadow = false }),
			glint = Kit.egg(s.f, "Glint", V(size * 0.26, size * 0.15, size * 0.05), AWAY, WHITE, lit(0.1)), small = Kit.egg(s.f, "Glint", V(size * 0.09, size * 0.07, size * 0.04), AWAY, WHITE, lit(0.2)),
			at = at, size = size, late = late, up = (if great then 7 else r:NextNumber(7, 12)), a = a, gone = false, pops = if great then s.seconds - 1.1 else late + r:NextNumber(4, 6.4),
		})
	end
	s.when(0, function()
		Sounds.play("bloomWake", { pitch = 1.3 })
		Sounds.play("pop", { pitch = 0.5 })
		Sounds.play("bloomLit", { pitch = 1.4, volume = 0.7 })
		Effects.hoop(s.C + V(0, 1, 0), PALE, s.wide * 1.6, 0.8)
	end)
	local function burst(b: Bub, at: Vector3, me: boolean)
		b.gone = true
		for _, p in { b.p, b.rim, b.glint, b.small } do
			p.Transparency = 1
			s.put(p, AWAY)
		end
		Sounds.play("pop", { at = if me then nil else at, pitch = math.clamp(1.7 - b.size * 0.05, 0.5, 1.6), volume = if me then 1 else 0.6 })
		Effects.bits(at, { WHITE, PALE, TINT }, if b.size > 20 then 26 else 7, b.size * 1.4 + 8, 0.45 + b.size * 0.03, 0.6)
		Effects.dome(at, PALE, b.size * 1.5, 0.2)
	end
	return function(t)
		local me = s.me()
		local spot = if me then me.CFrame.Position else nil
		for _, b in all do
			local k = t - b.late
			if b.gone or k < 0 then
				continue
			end
			local grow = Effects.pop(math.clamp(k / 0.4, 0, 1))
			local rise = b.up * k * (0.5 + 0.09 * k)
			local at = b.at + V(math.sin(k * 1.3 + b.a) * 2.2, b.size * 0.5 + rise, math.cos(k * 1.1 + b.a) * 2.2)
			local touched = spot ~= nil and (spot - at).Magnitude < b.size / 2 + 2.4 and k > 0.5
			if touched or t > b.pops or t > s.seconds - 0.12 then
				burst(b, at, touched)
				if touched then
					PokeKit.onThrow(46)
				end
				continue
			end
			-- (It wobbles: wide, then tall.)
			local w, wob = b.size * grow, math.sin(k * 6 + b.a) * 0.035
			b.p.Size = V(w, w, w) * (1 + wob)
			b.rim.Size = b.p.Size * 1.02
			s.put(b.p, CF(at))
			s.put(b.rim, CF(at))
			local face = CFrame.lookAt(at, (spot or s.at) + V(0, 8, 0))
			s.put(b.glint, face * A(0.62, 0.6, 0) * CF(0, 0, -w * 0.5) * A(0, 0, 0.5))
			s.put(b.small, face * A(0.24, 0.86, 0) * CF(0, 0, -w * 0.5))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- A light on the owner (or on somebody, if they aren't here), and everybody looks
---------------------------------------------------------------------------------------------------
function Party.Spotlight(s)
	local star = s.owner()
	if not star then
		local list = s.people()
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
		star = list[s.seed % math.max(1, #list) + 1]
	end
	local model: Model? = if star then star.model else nil
	local root: BasePart? = if star then star.root else nil
	local at = if root then root.CFrame.Position - V(0, 3, 0) else s.C + V(0, 0.4, 0)
	local HIGH = if s.battle then 60 else 90
	local shaft = Shaft.make(s.f, s.colour, if s.battle then 7 else 13, HIGH, if s.battle then "soft" else "strong")
	local pool = Kit.cylinder(s.f, "Pool", 14, 0.12, AWAY, s.colour, lit(0.6))
	local inner = Kit.cylinder(s.f, "Pool", 9, 0.14, AWAY, WHITE, lit(0.7))
	-- Arrows, all round them: this one!
	type Arrow = { parts: { { p: Part, off: CFrame } }, a: number }
	local arrows: { Arrow } = {}
	for k = 1, if s.battle then 0 else 7 do
		local arrow: Arrow = { parts = {}, a = k / 7 * math.pi * 2 }
		local function add(p: Part, off: CFrame)
			table.insert(arrow.parts, { p = p, off = off })
		end
		add(Kit.block(s.f, "Arrow", V(1.5, 1, 4), AWAY, GOLD, SOFT), CF(0, 0, 3.4))
		add(Kit.block(s.f, "Arrow", V(1.1, 1.1, 3.4), AWAY, rgb(255, 226, 122), lit(0)), CF(0, 0.04, 3.5))
		for side = -1, 1, 2 do
			add(Kit.block(s.f, "Arrow", V(1.5, 1, 4.6), AWAY, GOLD, SOFT), CF(side * 1.25, 0, 1.45) * A(0, side * 0.82, 0))
		end
		table.insert(arrows, arrow)
	end
	s.when(0, function()
		Sounds.play("press", { pitch = 0.6 })
		Sounds.play("fanfare", { pitch = 1 })
		Effects.ring(at + V(0, 0.4, 0), WHITE, 30, 0.45)
		Effects.sparkle(at + V(0, 5, 0), s.colour, 30, 22, 1)
	end)
	for k = 1, 5 do
		s.when(k * 1.3, function()
			Effects.sparkle(at + V(0, 7, 0), if k % 2 == 0 then WHITE else s.colour, 14, 14, 0.9)
		end)
	end
	local turned: { [Model]: boolean } = {}
	s.poses = function(_, t)
		local much = PokeKit.fade(t, s.seconds, 0.3, 0.5)
		for _, p in s.people() do
			if p.model ~= model and not p.fighting and p.model:GetAttribute("Training") == nil then
				turned[p.model] = true
				Poses.look(p.model, at + V(0, 4.5, 0), much)
			end
		end
	end
	return function(t, dt)
		if root and root.Parent then
			at = at:Lerp(root.CFrame.Position - V(0, 3, 0), math.min(1, dt * 14))
		end
		local on = PokeKit.fade(t, s.seconds, 0.08, 0.4)
		s.dark(on * (if s.battle then 0 else 0.72))
		s.put(shaft.part, CF(at + V(0, if on > 0 then 0 else -900, 0)))
		local w = (if s.battle then 8 else 15) * Effects.pop(math.clamp(t / 0.25, 0, 1))
		pool.Size, inner.Size = V(0.12, w, w), V(0.14, w * 0.72, w * 0.72)
		pool.Transparency, inner.Transparency = 1 - on * (if s.battle then 0.3 else 0.5), 1 - on * (if s.battle then 0.15 else 0.35)
		s.put(pool, CF(at + V(0, 0.14, 0)) * FLAT)
		s.put(inner, CF(at + V(0, 0.18, 0)) * FLAT)
		for k, x in arrows do
			local out_ = 7.5 + math.abs(math.sin(t * 4.2)) * 3 + 60 * (1 - out(math.clamp(t / 0.35, 0, 1))) + 70 * smooth((t - s.seconds + 0.45) / 0.45)
			local high = 6.5 + math.sin(t * 2 + k) * 0.5
			local cf = CF(at) * A(0, x.a + t * 0.5, 0) * CF(0, high, out_) * A(-0.35, 0, 0)
			for _, p in x.parts do
				s.put(p.p, cf * p.off)
			end
		end
	end
end

return Party
