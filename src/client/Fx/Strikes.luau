--!strict
-- What falls out of the sky in the owner's shows: lightning, a meteor, ice, a star. Each one is a small model
-- that knows where everything in it is `t` seconds from when it lands (before that, it's on its way down), so
-- it can be drawn at any moment. This screen's own, and cleared away when it's done.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Effects)
local Sounds = require(script.Parent.Sounds)
local Shaft = require(script.Parent.Parent.Views.Shaft)

local Strikes = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White

-- How long before it lands it's seen coming, and how long after that it's still there.
export type Kind = { falls: number, stays: number, make: (f: Instance, at: Vector3, seed: number, small: boolean) -> (t: number) -> (), land: (at: Vector3, near: number, small: boolean) -> () }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- A mark on the ground, dying away.
local function scorch(f: Instance, at: Vector3, across: number, dark: Color3, hot: Color3, seed: number): (t: number, long: number) -> ()
	local disc = Kit.cylinder(f, "Scorch", across, 0.1, CF(at + V(0, 0.06, 0)), dark, { fade = 1, shadow = false })
	local random = Random.new(seed)
	local rays: { Part } = {}
	for k = 1, 7 do
		local a = k / 7 * math.pi * 2 + random:NextNumber(-0.3, 0.3)
		local long = across * random:NextNumber(0.36, 0.62)
		table.insert(rays, Kit.block(f, "Ray", V(across * 0.05, 0.12, long), CF(at + V(0, 0.1, 0)) * A(0, a, 0) * CF(0, 0, -long / 2), hot, { material = NEON, fade = 1, shadow = false }))
	end
	return function(t, long)
		local k = math.clamp(t / long, 0, 1)
		local on = t >= 0
		disc.Transparency = if on then 0.35 + 0.65 * k else 1
		for _, r in rays do
			r.Transparency = if on then math.min(1, 0.1 + k * 1.3) else 1
		end
	end
end

Strikes.scorch = scorch

local KINDS: { [string]: Kind } = {}
Strikes.KINDS = KINDS -- (Fx/Skies puts the rest in)

---------------------------------------------------------------------------------------------------
-- Lightning: a crooked line of light all the way up, with others off it. There, gone, and there again.
---------------------------------------------------------------------------------------------------
KINDS.Thunder = {
	falls = 0, stays = 2.6,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local high = if small then 17 else 150
		local thick = if small then 0.5 else 1.5
		local parts: { { part: Part, glow: boolean, set: number } } = {}
		local function line(from: Vector3, to: Vector3, legs: number, wide: number, jag: number, set: number)
			local a = from
			for k = 1, legs do
				local x = k / legs
				local b = from:Lerp(to, x) + (if k < legs then V(random:NextNumber(-jag, jag), random:NextNumber(-jag, jag) * 0.4, random:NextNumber(-jag, jag)) else Vector3.zero)
				local gap = b - a
				local w = wide * (1 - x * 0.45)
				local cf = CFrame.lookAt(a + gap / 2, b)
				table.insert(parts, { part = Kit.block(f, "Bolt", V(w, w, gap.Magnitude + w * 0.6), cf, WHITE, { material = NEON, fade = 1, shadow = false }), glow = false, set = set })
				table.insert(parts, { part = Kit.block(f, "Glow", V(w * 2.6, w * 2.6, gap.Magnitude + w), cf, Palette.Mutation.Shocked.main, { material = NEON, fade = 1, shadow = false }), glow = true, set = set })
				if not small and k >= 3 and k <= 7 and k % 2 == 1 then
					local way = V(random:NextNumber(-1, 1), -0.9, random:NextNumber(-1, 1)).Unit * random:NextNumber(20, 34)
					local c = b
					for n = 1, 3 do
						local d = b + way * (n / 3) + V(random:NextNumber(-3, 3), 0, random:NextNumber(-3, 3))
						local g = d - c
						table.insert(parts, { part = Kit.block(f, "Fork", V(w * 0.5 / n ^ 0.4, w * 0.5 / n ^ 0.4, g.Magnitude), CFrame.lookAt(c + g / 2, d), WHITE, { material = NEON, fade = 1, shadow = false }), glow = false, set = set })
						c = d
					end
				end
				a = b
			end
		end
		local top = at + V(random:NextNumber(-1, 1) * high * 0.14, high, random:NextNumber(-1, 1) * high * 0.14)
		line(top, at, if small then 6 else 9, thick, high * 0.045, 1)
		line(top, at, if small then 6 else 9, thick * 0.8, high * 0.055, 2)
		local mark = scorch(f, at, if small then 5 else 11, rgb(58, 52, 70), Palette.Mutation.Shocked.glow, seed)
		return function(t)
			-- (Two lines, one after the other: that's what makes it flicker.)
			local a = if t < 0 then 0 elseif t < 0.09 then 1 elseif t < 0.14 then 0.25 else 0
			local b = if t < 0.14 then 0 elseif t < 0.24 then 1 else math.max(0, 1 - (t - 0.24) / 0.22)
			for _, p in parts do
				local on = if p.set == 1 then a else b
				p.part.Transparency = 1 - on * (if p.glow then 0.42 else 1)
			end
			mark(t, 2.4)
		end
	end,
	land = function(at, near, small)
		local colour = Palette.Mutation.Shocked.main
		if small then
			Effects.ring(at + V(0, 0.4, 0), colour, 12, 0.4)
			Effects.sparkle(at + V(0, 2, 0), colour, 16, 14, 0.6)
			Sounds.play("herRing", { at = at, pitch = 1.3, volume = 0.6 })
			return
		end
		Effects.ring(at + V(0, 0.4, 0), WHITE, 34, 0.35)
		Effects.ring(at + V(0, 0.5, 0), colour, 24, 0.5)
		Effects.dome(at, colour, 18, 0.3)
		Effects.bits(at + V(0, 1, 0), { WHITE, colour, rgb(120, 116, 140) }, 12, 34, 0.7, 0.8)
		Effects.sparkle(at + V(0, 3, 0), colour, 20, 26, 0.7)
		Effects.shake(0.25 + 0.75 * near)
		Sounds.play("crash", { at = at, pitch = 0.82, volume = 0.5 + 0.5 * near })
		Sounds.play("landBoom", { at = at, pitch = 0.9, volume = 0.4 + 0.5 * near })
	end,
}

---------------------------------------------------------------------------------------------------
-- A meteor: rock, burning at the edges, with its fire streaming out behind it
---------------------------------------------------------------------------------------------------
local METEOR = V(-0.46, 1, 0.34).Unit
KINDS.Meteors = {
	falls = 1.25, stays = 4.4,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.34 else 1
		local far = if small then 17 else 190
		local parts: { { part: Part, off: CFrame, fire: number } } = {}
		local function add(p: Part, off: CFrame, fire: number)
			table.insert(parts, { part = p, off = off, fire = fire })
		end
		local LOOK = { shadow = false }
		for k = 1, 6 do
			local s = V(random:NextNumber(3.4, 5), random:NextNumber(3.2, 4.6), random:NextNumber(3.4, 5)) * size
			add(Kit.block(f, "Rock", s, CF(at), if k % 2 == 0 then rgb(66, 46, 52) else rgb(46, 34, 44), LOOK), CF(V(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * 1.1 * size) * A(random:NextNumber(0, 6), random:NextNumber(0, 6), 0), 0)
		end
		for _ = 1, 7 do
			local way = V(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)).Unit
			add(Kit.block(f, "Hot", V(0.6, 0.6, 2.6) * size, CF(at), Palette.Mutation.Molten.glow, { material = NEON, shadow = false }), CFrame.lookAt(way * 2.6 * size, way * 2.6 * size + way:Cross(V(0.3, 1, 0.2)).Unit), 0)
		end
		-- (Along +Z: back the way it came.)
		add(Kit.egg(f, "Halo", V(8.4, 8.4, 8.4) * size, CF(at), Palette.Mutation.Molten.main, { material = NEON, fade = 0.55, shadow = false }), CF(), 1.55)
		for k = 1, 5 do
			-- (Tongues of it, licking back.)
			local a = k / 5 * math.pi * 2
			local long = random:NextNumber(12, 20) * size
			add(Kit.egg(f, "Tongue", V(1.8 * size, 1.8 * size, long), CF(at), if k % 2 == 0 then rgb(255, 214, 110) else rgb(255, 120, 40), { material = NEON, fade = 0.2, shadow = false }), CF(math.cos(a) * 2.6 * size, math.sin(a) * 2.6 * size, long * 0.45) * A(math.sin(a) * 0.12, -math.cos(a) * 0.12, 0), 1.2)
		end
		for _, x in { { wide = 5.6, long = 20, fade = 0.05, colour = rgb(255, 236, 150) }, { wide = 7.6, long = 34, fade = 0.35, colour = rgb(255, 150, 40) }, { wide = 9.4, long = 52, fade = 0.62, colour = rgb(255, 72, 34) } } do
			local wide, long = x.wide * size, x.long * size
			add(Kit.egg(f, "Fire", V(wide, wide, long), CF(at), x.colour, { material = NEON, fade = x.fade, shadow = false }), CF(0, 0, long * 0.42 - 2 * size), x.fade + 1)
		end
		local mark = scorch(f, at, 15 * size, rgb(48, 34, 40), Palette.Mutation.Molten.main, seed)
		local face = CFrame.lookAt(Vector3.zero, -METEOR)
		return function(t)
			local k = math.clamp(1 + t / 1.25, 0, 1)
			local there = at + METEOR * far * (1 - k)
			local spin = t * 5
			for _, p in parts do
				if t >= 0 then
					p.part.Transparency = 1
				elseif p.fire > 0 then
					p.part.CFrame = face.Rotation * p.off + there
					p.part.Transparency = p.fire - 1 + math.sin(t * 50 + p.fire * 9) * 0.06 + (1 - math.min(1, k * 5)) * 0.6
				else
					p.part.CFrame = CF(there) * A(spin, spin * 0.6, 0) * p.off
					p.part.Transparency = 0
				end
			end
			mark(t, 4.2)
		end
	end,
	land = function(at, near, small)
		local hot, glow = Palette.Mutation.Molten.main, Palette.Mutation.Molten.glow
		if small then
			Effects.ring(at + V(0, 0.4, 0), hot, 13, 0.4)
			Effects.bits(at + V(0, 1, 0), { hot, glow, rgb(66, 46, 52) }, 10, 16, 0.4, 0.6)
			Sounds.play("landBoom", { at = at, pitch = 1.2, volume = 0.6 })
			return
		end
		Effects.dome(at, glow, 26, 0.35)
		Effects.dome(at, hot, 38, 0.55)
		Effects.ring(at + V(0, 0.4, 0), glow, 46, 0.55)
		Effects.burst(at + V(0, 2, 0), hot, 30, 12)
		Effects.bits(at + V(0, 1, 0), { hot, glow, rgb(66, 46, 52), rgb(46, 34, 44) }, 26, 46, 1.2, 1.1)
		Effects.dust(at, 22)
		Effects.shake(0.3 + 0.95 * near)
		Sounds.play("landBoom", { at = at, pitch = 0.75, volume = 0.6 + 0.4 * near })
		Sounds.play("crumble", { at = at, volume = 0.5 + 0.4 * near })
	end,
}

---------------------------------------------------------------------------------------------------
-- Ice: a cluster of it, point down, that sticks where it lands and then bursts
---------------------------------------------------------------------------------------------------
KINDS.Blizzard = {
	falls = 0.75, stays = 2.7,
	make = function(f, at, seed, small)
		local random = Random.new(seed)
		local size = if small then 0.36 else 1
		local far = if small then 16 else 130
		local parts: { { part: Part, off: CFrame, fade: number } } = {}
		local cold, pale = Palette.Mutation.Frozen.main, Palette.Mutation.Frozen.glow
		for k = 0, 6 do
			local long = (if k == 0 then 15 else random:NextNumber(7, 11)) * size
			local wide = (if k == 0 then 3 else random:NextNumber(1.4, 2.1)) * size
			local lean = if k == 0 then CF() else A(0, k / 6 * math.pi * 2, 0) * A(random:NextNumber(0.3, 0.5), 0, 0)
			local tint = if k % 2 == 0 then pale else pale:Lerp(cold, 0.55)
			-- (A long body, and two smaller ones that bring it to a point at each end.)
			for n, x in { { 0.42, 1, 0.62 }, { 0.84, 0.68, 0.24 }, { 0.08, 0.6, 0.2 }, { 1.0, 0.36, 0.14 } } do
				table.insert(parts, { part = Kit.block(f, "Ice", V(wide * x[2], long * x[3], wide * x[2]), CF(at), if n == 4 then WHITE else tint, { material = Enum.Material.Glass, fade = 0.08, shine = 0.08, shadow = false }), off = lean * CF(0, long * x[1], 0) * A(0, math.pi / 4, 0), fade = 0.08 })
			end
			table.insert(parts, { part = Kit.block(f, "Core", V(wide * 0.34, long * 0.8, wide * 0.34), CF(at), WHITE, { material = NEON, fade = 0.35, shadow = false }), off = lean * CF(0, long * 0.45, 0), fade = 0.35 })
		end
		local trail = Kit.egg(f, "Trail", V(3, 44, 3) * size, CF(at), cold, { material = NEON, fade = 0.55, shadow = false })
		local mark = scorch(f, at, 15 * size, rgb(206, 236, 255), WHITE, seed)
		local BREAKS = 1.5
		return function(t)
			local k = math.clamp(1 + t / 0.75, 0, 1)
			local down = CF(at + V(0, far * (1 - k * k), 0))
			-- (Upside down on its way; as it hits, the rest of it comes up out of the ground.)
			local up = smooth(t / 0.12)
			for _, p in parts do
				if t < 0 then
					p.part.CFrame = down * A(math.pi, 0, 0) * CF(0, -12 * size, 0) * p.off
					p.part.Transparency = p.fade
				else
					p.part.CFrame = CF(at + V(0, (up - 1) * 12 * size + math.sin(math.min(1, t / 0.3) * math.pi) * 0.8 * size, 0)) * p.off
					p.part.Transparency = if t >= BREAKS then 1 else p.fade
				end
			end
			trail.CFrame = down * CF(0, 26 * size, 0)
			trail.Transparency = if t < 0 then 0.55 else 1
			mark(t, 2.6)
		end
	end,
	land = function(at, near, small)
		local cold = Palette.Mutation.Frozen.main
		if small then
			Effects.ring(at + V(0, 0.4, 0), cold, 12, 0.4)
			Effects.sparkle(at + V(0, 2, 0), WHITE, 16, 12, 0.7)
			Sounds.play("freeze", { at = at, volume = 0.6 })
			return
		end
		Effects.ring(at + V(0, 0.4, 0), cold, 36, 0.5)
		Effects.dome(at, Palette.Mutation.Frozen.glow, 20, 0.35)
		Effects.bits(at + V(0, 1, 0), { WHITE, cold, Palette.Mutation.Frozen.glow }, 18, 34, 0.9, 0.9)
		Effects.sparkle(at + V(0, 4, 0), WHITE, 24, 24, 1)
		Effects.shake(0.2 + 0.6 * near)
		Sounds.play("freeze", { at = at, volume = 0.6 + 0.4 * near })
		Sounds.play("landBoom", { at = at, pitch = 1.1, volume = 0.4 * near + 0.2 })
	end,
}

---------------------------------------------------------------------------------------------------
-- A star: down gently, and it opens where it touches the ground
---------------------------------------------------------------------------------------------------
KINDS.Galaxy = {
	falls = 1.6, stays = 2.4,
	make = function(f, at, _seed, small)
		local size = if small then 0.36 else 1
		local far = if small then 16 else 120
		local main, glow = Palette.Mutation.Cosmic.main, Palette.Mutation.Cosmic.glow
		local star: { { part: Part, off: CFrame } } = {}
		for k = 0, 3 do
			local long = (if k % 2 == 0 then 12 else 7) * size
			table.insert(star, { part = Kit.egg(f, "Point", V(1.5 * size, long, 1.5 * size), CF(at), if k % 2 == 0 then WHITE else glow, { material = NEON, shadow = false }), off = A(0, 0, k * math.pi / 4) })
		end
		table.insert(star, { part = Kit.egg(f, "Heart", V(3.4, 3.4, 3.4) * size, CF(at), WHITE, { material = NEON, shadow = false }), off = CF() })
		local halo = Kit.egg(f, "Halo", V(8, 8, 8) * size, CF(at), main, { material = NEON, fade = 0.62, shadow = false })
		local tail = Kit.egg(f, "Tail", V(3, 46, 3) * size, CF(at), main, { material = NEON, fade = 0.55, shadow = false })
		local shaft = Shaft.make(f, glow, 9 * size, if small then 14 else 110, "strong")
		Shaft.move(shaft, at)
		local beams: { Beam } = {}
		for _, b in shaft.part:GetChildren() do
			if b:IsA("Beam") then
				table.insert(beams, b)
			end
		end
		local rings: { Part } = {}
		for k = 1, 3 do
			table.insert(rings, Kit.cylinder(f, "Ring", 1, 0.14, CF(at + V(0, 0.3 + k * 0.1, 0)), if k == 2 then WHITE else main, { material = NEON, fade = 1, shadow = false }))
		end
		local worlds: { Part } = {}
		for k, c in { rgb(255, 150, 210), rgb(130, 180, 255), rgb(255, 214, 120), rgb(170, 120, 255), rgb(140, 240, 220) } do
			table.insert(worlds, Kit.ball(f, "World", (1.2 + k % 3 * 0.5) * size, CF(at), c, { material = NEON, fade = 1, shadow = false }))
		end
		return function(t)
			local k = math.clamp(1 + t / 1.6, 0, 1)
			local there = at + V(math.sin(t * 2.4) * 3 * size * (1 - k), far * (1 - k) ^ 1.25 + 3 * size, 0)
			local gone = t >= 0
			for _, p in star do
				p.part.CFrame = CF(there) * A(0, t * 3, 0) * p.off
				p.part.Transparency = if gone then math.min(1, t / 0.25) else 0
			end
			halo.CFrame, halo.Transparency = CF(there), if gone then 1 else 0.62
			tail.CFrame, tail.Transparency = CF(there + V(0, 23 * size, 0)), if gone then 1 else 0.55
			local x = math.clamp(t / 2, 0, 1)
			for _, b in beams do
				b.Brightness = if gone then 3 * (1 - x) ^ 1.5 else 0
			end
			for n, r in rings do
				local y = math.clamp((t - (n - 1) * 0.16) / 0.9, 0, 1)
				local across = (4 + 26 * (1 - (1 - y) ^ 3)) * size
				r.Size = V(0.14, across, across)
				r.Transparency = if t >= (n - 1) * 0.16 then 0.3 + 0.7 * y else 1
			end
			for n, p in worlds do
				local a = n / #worlds * math.pi * 2 + t * 4.5
				local out = (3 + x * 7) * size
				p.CFrame = CF(at + V(math.cos(a) * out, (1.4 + x * 11) * size, math.sin(a) * out))
				p.Transparency = if gone then math.clamp((t - 1.2) / 0.7, 0, 1) else 1
			end
		end
	end,
	land = function(at, near, small)
		local main, glow = Palette.Mutation.Cosmic.main, Palette.Mutation.Cosmic.glow
		Effects.sparkle(at + V(0, 2, 0), glow, if small then 14 else 34, if small then 10 else 26, 1.2)
		if small then
			Sounds.play("bloomLit", { at = at, volume = 0.6 })
			return
		end
		Effects.dome(at, main, 24, 0.6)
		Effects.column(at, glow, 1.2)
		Effects.shake(0.15 + 0.35 * near)
		Sounds.play("bloomWake", { at = at, volume = 0.6 + 0.4 * near })
	end,
}

---------------------------------------------------------------------------------------------------
-- The ones there are
---------------------------------------------------------------------------------------------------
type Strike = { kind: Kind, at: Vector3, lands: number, folder: Folder, set: (t: number) -> (), landed: boolean, small: boolean }
local live: { Strike } = {}
local home: Folder? = nil
Strikes.most = 14 -- (fewer in a battle: Views/ShowView)

function Strikes.falls(kind: string): number
	local k = KINDS[kind]
	return if k then k.falls else 0
end

-- (Set by Controllers/Home: something big has come down there.)
Strikes.onLand = function(_at: Vector3) end

local seed = 0
-- `lands`: when, by the same clock Strikes.step is given. `small`: indoors, on one pet.
function Strikes.add(kind: string, at: Vector3, lands: number, small: boolean?)
	local k = KINDS[kind]
	if not k then
		return
	end
	local f = home
	if not f or not f.Parent then
		local new = Instance.new("Folder")
		new.Name = "Strikes"
		new.Parent = Workspace
		f, home = new, new
	end
	if #live >= Strikes.most then
		local old = table.remove(live, 1) :: Strike
		old.folder:Destroy()
	end
	seed += 1
	local folder = Instance.new("Folder")
	folder.Name = kind
	local set = k.make(folder, at, seed, small == true)
	folder.Parent = f
	table.insert(live, { kind = k, at = at, lands = lands, folder = folder, set = set, landed = false, small = small == true })
end

-- `eye`: where it's seen from, for how hard it shakes.
function Strikes.step(clock: number, eye: Vector3)
	for i = #live, 1, -1 do
		local s = live[i]
		local t = clock - s.lands
		if t > s.kind.stays then
			table.remove(live, i)
			s.folder:Destroy()
		else
			s.set(t)
			if t >= 0 and not s.landed then
				s.landed = true
				if t < 0.6 then
					s.kind.land(s.at, math.clamp(1 - (s.at - eye).Magnitude / 170, 0, 1), s.small)
					if not s.small then
						Strikes.onLand(s.at)
					end
				end
			end
		end
	end
end
function Strikes.clear()
	for _, s in live do
		s.folder:Destroy()
	end
	table.clear(live)
end

return Strikes
