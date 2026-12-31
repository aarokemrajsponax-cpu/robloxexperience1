--!strict
-- They've come to see our pets. Five round little saucers go over in a V, each with somebody green at the wheel who
-- can't stop looking at you; one of them stops over every light and turns its beam on. The big one waits behind,
-- over the sea, with their captain in it. Whatever they shine on turns Alien.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Effects)
local Flock = require(script.Parent.Parent.Flock)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Strikes = require(script.Parent.Parent.Strikes)
local Spare = require(script.Parent.Parent.Parent.Spare)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local PLAIN = { shadow = false }
local PEARL, TEAL, SLATE = rgb(226, 238, 238), rgb(58, 158, 150), rgb(44, 82, 98)
local GREEN, MINT, LEMON = Palette.Mutation.Alien.main, Palette.Mutation.Alien.glow, rgb(255, 238, 150)
local SKIN, INK = rgb(132, 220, 122), rgb(24, 26, 44)
local TAU = math.pi * 2
local function lit(fade: number): Kit.Look
	return { material = NEON, fade = fade, shadow = false }
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

---------------------------------------------------------------------------------------------------
-- What they fly
---------------------------------------------------------------------------------------------------
type Add = (p: BasePart, group: Flock.Group, off: CFrame) -> ()

-- One of them, from the neck up, looking down its own -Z; `s`: how big.
local function face(f: Instance, add: Add, head: Flock.Group, s: number)
	local function egg(name: string, size: Vector3, colour: Color3, off: CFrame, look: Kit.Look?)
		add(Kit.egg(f, name, size * s, CF(), colour, look or PLAIN), head, CF(off.Position * s) * off.Rotation)
	end
	egg("Head", V(5.8, 4.8, 5), SKIN, CF(0, 0, 0))
	for x = -1, 1, 2 do
		egg("Eye", V(1.8, 2.3, 0.9), INK, CF(x * 1.36, 0.1, -2.16) * A(0, -x * 0.42, x * 0.16))
		egg("Glint", V(0.62, 0.76, 0.3), Palette.White, CF(x * 1.2 + 0.22, 0.66, -2.62), lit(0))
		egg("Stalk", V(0.34, 2.6, 0.34), SKIN, CF(x * 1.3, 3, 0) * A(0, 0, -x * 0.3))
		egg("Bobble", V(1.1, 1.1, 1.1), LEMON, CF(x * 1.7, 4.3, 0), lit(0))
	end
	egg("Smile", V(1.3, 0.34, 0.3), rgb(56, 118, 74), CF(0, -1.2, -2.3))
end

type Saucer = { hull: Flock.Group, head: Flock.Group, lights: { Part }, beam: Part, top: Attachment, beams: { Beam }, rings: { Part }, at: Vector3 }
local LIGHTS = 8
local function saucer(f: Instance, add: Add, flock: Flock.Flock, n: number): Saucer
	local hull, head = Flock.group(), Flock.group()
	add(Kit.egg(f, "Hull", V(23, 7, 23), CF(), PEARL, PLAIN), hull, CF())
	add(Kit.egg(f, "Belt", V(25.6, 2.8, 25.6), CF(), TEAL, PLAIN), hull, CF(0, -0.5, 0))
	add(Kit.egg(f, "Under", V(16, 5.4, 16), CF(), SLATE, PLAIN), hull, CF(0, -2.2, 0))
	add(Kit.egg(f, "Lamp", V(9.6, 3, 9.6), CF(), MINT, lit(0)), hull, CF(0, -4, 0))
	add(Kit.cylinder(f, "Collar", 12.4, 1.2, CF(), TEAL, PLAIN), hull, CF(0, 3, 0) * A(0, 0, math.pi / 2))
	add(Kit.egg(f, "Dome", V(12, 13, 12), CF(), rgb(196, 246, 236), { fade = 0.74, shine = 0.1, shadow = false }), hull, CF(0, 4.4, 0))
	add(Kit.egg(f, "Body", V(4.4, 4.4, 3.8), CF(), rgb(98, 184, 104), PLAIN), hull, CF(0, 3.2, 0))
	face(f, add, head, 1)
	local lights: { Part } = {}
	for k = 1, LIGHTS do
		local a = k / LIGHTS * TAU
		local p = Kit.egg(f, "Light", V(2.3, 1.9, 2.3), CF(), LEMON, lit(0))
		add(p, hull, CF(math.sin(a) * 11.9, -0.5, math.cos(a) * 11.9))
		table.insert(lights, p)
	end
	-- Its beam: up from where it lands, so that it's widest there.
	local beam = Kit.block(f, "Tractor" .. n, V(0.2, 0.2, 0.2), CF(), GREEN, { fade = 1, shadow = false })
	local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
	foot.Position, top.Position = Vector3.zero, V(0, 60, 0)
	foot.Parent, top.Parent = beam, beam
	local beams: { Beam } = {}
	for k, x in { { 17, 8, 0.9, 0.7 }, { 8, 4, 0.9, 0.56 } } do
		local b = Instance.new("Beam")
		b.Name = "Light" .. k
		b.Attachment0, b.Attachment1 = foot, top
		b.FaceCamera, b.Segments = true, 1
		b.Width0, b.Width1 = x[1], x[2]
		b.Color = ColorSequence.new(if k == 1 then GREEN else MINT)
		b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 0
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, x[3]), NumberSequenceKeypoint.new(1, x[4]) })
		b.Parent = beam
		table.insert(beams, b)
	end
	local rings: { Part } = {}
	for _ = 1, 3 do
		local p = Kit.cylinder(f, "Hoop", 10, 0.3, CF(), MINT, lit(1))
		flock.add(p)
		table.insert(rings, p)
	end
	return { hull = hull, head = head, lights = lights, beam = beam, top = top, beams = beams, rings = rings, at = Vector3.zero }
end

type Fleet = { flock: Flock.Flock, folder: Folder, saucers: { Saucer }, ship: Flock.Group, captain: Flock.Group, lamps: { Part }, ray: Beam, rayPart: Part }
local COUNT = 5
local FAR, HIGH, TURN = 372, 186, math.pi - 0.46 -- where the big one waits
local SEA = -39
local function fleet(): Fleet
	local folder = Instance.new("Folder")
	folder.Name = "Fleet"
	local flock = Flock.new()
	local function add(p: any, group: Flock.Group, off: CFrame)
		flock.add(p, group, off)
	end
	local saucers: { Saucer } = {}
	for n = 1, COUNT do
		table.insert(saucers, saucer(folder, add, flock, n))
	end

	-- The big one.
	local ship, captain = Flock.group(), Flock.group()
	local lamps: { Part } = {}
	for _, x in { { "Hull", 236, 62, 0, PEARL }, { "Belt", 262, 26, -4, TEAL }, { "Under", 196, 62, -14, SLATE }, { "Deep", 128, 44, -30, rgb(32, 62, 80) } } :: { { any } } do
		add(Kit.egg(folder, x[1], V(x[2], x[3], x[2]), CF(), x[5], PLAIN), ship, CF(0, x[4], 0))
	end
	add(Kit.egg(folder, "Lamp", V(76, 24, 76), CF(), MINT, lit(0)), ship, CF(0, -44, 0))
	add(Kit.egg(folder, "Halo", V(150, 60, 150), CF(), GREEN, lit(0.88)), ship, CF(0, -46, 0))
	for _, p in Kit.ring(folder, "Round", 152, 5, 5, CF(), { GREEN }, 26, lit(0.05)) do
		add(p, ship, CF(0, -32, 0) * p.CFrame)
	end
	for k = 1, 12 do
		local a = k / 12 * TAU
		add(Kit.egg(folder, "Rib", V(7, 5, 44), CF(), TEAL, PLAIN), ship, CF(0, -35, 0) * A(0, a, 0) * CF(0, 7, 78) * A(-0.3, 0, 0))
	end
	for k = 1, 26 do
		local a = k / 26 * TAU
		local p = Kit.egg(folder, "Light", V(13, 10, 13), CF(), LEMON, lit(0))
		add(p, ship, CF(math.sin(a) * 124, -4, math.cos(a) * 124))
		table.insert(lamps, p)
	end
	add(Kit.cylinder(folder, "Collar", 112, 10, CF(), TEAL, PLAIN), ship, CF(0, 25, 0) * A(0, 0, math.pi / 2))
	add(Kit.egg(folder, "Dome", V(108, 124, 108), CF(), rgb(176, 244, 226), { fade = 0.76, shine = 0.1, shadow = false }), ship, CF(0, 32, 0))
	add(Kit.egg(folder, "Body", V(46, 40, 38), CF(), rgb(98, 184, 104), PLAIN), ship, CF(0, 26, 0))
	face(folder, add, captain, 9.4)
	-- (And its own light, on the water.)
	local part, ray = SkyKit.ray("Light", CF(), V(0, HIGH - SEA - 50, 0), 210, 62, GREEN, { 1, 0.82, 0.72, 0.5 })
	part.Parent = folder
	return { flock = flock, folder = folder, saucers = saucers, ship = ship, captain = captain, lamps = lamps, ray = ray, rayPart = part }
end

---------------------------------------------------------------------------------------------------
-- Where they are
---------------------------------------------------------------------------------------------------
local OVER = 33 -- how high one stops over a light
local COMES, LEAVES = 1.9, 2.2
-- In the V: `n` is which, `t` seconds after they came.
local function flying(n: number, t: number, place: string): (Vector3, number)
	local rank = math.floor(n / 2)
	local side = if n % 2 == 0 then -1 else 1
	local a = math.pi - 1.3 + t * 0.2 - rank * 0.3
	local out = (if place == "home" then 68 else 52) + side * rank * 13
	return SkyKit.C + V(math.sin(a) * out, 62 + rank * 4 + math.sin(t * 1.3 + n * 1.7) * 2.4, math.cos(a) * out), a
end

local function draw(w: Fleet, n: SkyKit.Now)
	local f, t = w.flock, n.t
	local clock = t + n.began
	-- (In from far off, one after another.)
	for k, s in w.saucers do
		local at, a = flying(k, t, n.place)
		local late = smooth(math.clamp(n.here * 1.6 - k * 0.12, 0, 1))
		at += V(math.sin(a) * 300, 90, math.cos(a) * 300) * (1 - late)
		-- Over a light, if there's one that's its own.
		local ground = V(at.X, SkyKit.C.Y + 0.4, at.Z)
		local power, hot = 0.22 * late, 0
		local act = n.act
		if act then
			for i, l in act.lights do
				if (i - 1) % COUNT + 1 == k and clock > l.at and clock < l.lands + 1 + LEAVES then
					local there = smooth((clock - l.at) / COMES) * (1 - smooth((clock - l.lands - 1) / LEAVES))
					at = at:Lerp(l.spot + V(0, OVER + math.sin(t * 2.2) * 0.8, 0), there)
					ground = V(at.X, l.spot.Y, at.Z)
					local on = math.clamp((clock - l.at - COMES * 0.8) / 0.5, 0, 1) * (1 - math.clamp((clock - l.lands - 0.7) / 0.6, 0, 1))
					hot = on * (0.6 + 0.4 * math.clamp(1 - (l.lands - clock) / 4, 0, 1))
					power = math.max(power * (1 - there), 1.5 * hot)
				end
			end
		end
		-- (Leaning the way it's going.)
		local gap = (at - s.at) * V(1, 0, 1)
		local lean = if gap.Magnitude < 40 then gap * 0.09 else Vector3.zero
		s.at = at
		local up = V(math.clamp(lean.X, -0.34, 0.34), 1, math.clamp(lean.Z, -0.34, 0.34)).Unit
		local cf = CFrame.fromMatrix(at, up:Cross(V(0, 0, 1)).Unit, up)
		f.put(s.hull, cf * A(math.sin(t * 1.9 + k) * 0.05, t * 0.5, math.cos(t * 1.6 + k) * 0.05))
		-- Whoever's in it looks at whoever's looking.
		local seat = cf * V(0, 7.4, 0)
		local to = n.eye - seat
		f.put(s.head, CFrame.lookAt(seat, seat + V(to.X, math.clamp(to.Y, -0.55 * (to * V(1, 0, 1)).Magnitude - 1, 20), to.Z)) * A(0, 0, math.sin(t * 2.4 + k * 2) * 0.12))
		local chase = math.floor(t * 5) % 4
		for i, p in s.lights do
			p.Color = if (i + chase) % 4 < 2 then LEMON else GREEN
		end
		s.beam.CFrame = CF(ground)
		s.top.Position = at - ground - V(0, 4.6, 0)
		for _, b in s.beams do
			b.Brightness = power
		end
		for i, p in s.rings do
			local x = (t * 0.75 + i / 3) % 1
			local across = 6 + 10 * x
			p.Size = V(0.3, across, across)
			f.move(p, CF(at:Lerp(ground, x)) * A(0, 0, math.pi / 2))
			f.dim(p, 1 - 0.4 * hot * math.sin(x * math.pi))
		end
	end

	-- The big one comes down out of the dark, and hardly moves.
	local turn = TURN + 0.1 * math.sin(t * 0.07)
	local at = SkyKit.C + V(math.sin(turn) * FAR, HIGH + (1 - n.here) * 220 + math.sin(t * 0.5) * 4, math.cos(turn) * FAR)
	local facing = CFrame.lookAt(at, V(SkyKit.C.X, at.Y, SkyKit.C.Z)) * A(-0.1, 0, math.sin(t * 0.4) * 0.02)
	f.put(w.ship, facing * A(0, t * 0.06, 0))
	local seat = facing * V(0, 62, 0)
	f.put(w.captain, CFrame.lookAt(seat, V(n.eye.X, seat.Y - 30, n.eye.Z)) * A(0, 0, math.sin(t * 1.1) * 0.08))
	local chase = math.floor(t * 4)
	for i, p in w.lamps do
		p.Color = if (i + chase) % 5 < 2 then LEMON else GREEN
	end
	w.rayPart.CFrame = CF(at.X, SkyKit.C.Y + SEA, at.Z)
	w.ray.Brightness = n.here * (0.7 + 0.15 * math.sin(t * 1.2))
	f.fade(math.min(1, n.here * 1.5))
	f.done()
end

---------------------------------------------------------------------------------------------------
-- What lands on the lights: a small one dips down, and its beam draws a circle on the ground
---------------------------------------------------------------------------------------------------
local DIPS = 1.4
local GOES = 1.25 -- (and then it's off)
local visit: Strikes.Kind = {
	falls = DIPS, stays = 3.4,
	make = function(f, at, seed, small)
		local size = if small then 0.3 else 0.62
		local over = if small then 6.5 else 17
		local way = V(math.sin(seed * 2.4), 0, math.cos(seed * 2.4))
		local side = V(way.Z, 0, -way.X)
		local reach = if small then 0.16 else 1
		local hull, head = Flock.group(), Flock.group()
		local function add(p: BasePart, group: Flock.Group, off: CFrame)
			table.insert(group.parts, p)
			table.insert(group.offs, CF(off.Position * size) * off.Rotation)
		end
		add(Kit.egg(f, "Hull", V(23, 7.6, 23) * size, CF(at), PEARL, PLAIN), hull, CF())
		add(Kit.egg(f, "Belt", V(26, 3, 26) * size, CF(at), TEAL, PLAIN), hull, CF(0, -0.5, 0))
		add(Kit.egg(f, "Lamp", V(13, 5.4, 13) * size, CF(at), MINT, lit(0)), hull, CF(0, -2.6, 0))
		add(Kit.egg(f, "Dome", V(11.6, 13, 11.6) * size, CF(at), rgb(196, 246, 236), { fade = 0.74, shine = 0.1, shadow = false }), hull, CF(0, 4, 0))
		for k = 1, 6 do
			local a = k / 6 * TAU
			add(Kit.egg(f, "Light", V(2.6, 2.2, 2.6) * size, CF(at), LEMON, lit(0)), hull, CF(math.sin(a) * 12, -0.5, math.cos(a) * 12))
		end
		face(f, function(p, group, off)
			p.Size *= size
			add(p, group, off)
		end, head, 0.94)

		-- The beam, a cone of three; what floats up in it; and the mark it leaves.
		local cone: { Part } = {}
		for k, x in { { 15, 0.82 }, { 10, 0.72 }, { 5, 0.5 } } do
			table.insert(cone, Kit.cylinder(f, "Beam", x[1] * size / 0.62, over, CF(at + V(0, over / 2, 0)), if k == 3 then MINT else GREEN, lit(1)))
		end
		local motes: { Part } = {}
		for k = 1, 5 do
			table.insert(motes, Kit.ball(f, "Mote", (0.7 + k % 3 * 0.35) * size / 0.62, CF(at), if k % 2 == 0 then LEMON else MINT, lit(1)))
		end
		local mark: { { part: Part, off: CFrame, late: number } } = {}
		local wide = size / 0.62
		for _, p in Kit.ring(f, "Mark", 14 * wide, 0.8 * wide, 0.12, CF(at + V(0, 0.12, 0)), { GREEN }, 14, lit(1)) do
			table.insert(mark, { part = p, off = CF(-at) * p.CFrame, late = 0 })
		end
		for k = 0, 2 do
			local a = k / 3 * TAU
			table.insert(mark, { part = Kit.cylinder(f, "Mark", 3 * wide, 0.12, CF(at), MINT, lit(1)), off = CF(math.sin(a) * 7 * wide, 0.16, math.cos(a) * 7 * wide) * A(0, 0, math.pi / 2), late = 0.2 + k * 0.12 })
			table.insert(mark, { part = Kit.block(f, "Mark", V(0.6 * wide, 0.12, 5.4 * wide), CF(at), GREEN, lit(1)), off = CF(0, 0.13, 0) * A(0, a, 0) * CF(0, 0, 3.4 * wide), late = 0.1 })
		end
		table.insert(mark, { part = Kit.cylinder(f, "Mark", 4 * wide, 0.12, CF(at), MINT, lit(1)), off = CF(0, 0.17, 0) * A(0, 0, math.pi / 2), late = 0 })
		return function(t)
			-- Down in a swoop, still while it shines, and away the other side.
			local x = math.clamp(1 + t / DIPS, 0, 1)
			local come, go = 1 - (1 - x) ^ 2.6, math.clamp((t - GOES) / 1, 0, 1) ^ 2.4
			local bow = math.sin(come * math.pi)
			local spot = at + V(0, over + 2.4 * size, 0) + way * (150 * (1 - come) - 190 * go) * reach + side * bow * 26 * reach + V(0, (78 * (1 - come) - 7 * bow + 90 * go) * reach, 0)
			local tip = 0.5 * (1 - come) - 0.6 * math.min(1, go * 6)
			local cf = CF(spot) * CFrame.fromAxisAngle(side, tip) * A(0, t * 1.4, 0)
			for k, p in hull.parts do
				p.CFrame = cf * hull.offs[k]
			end
			local seat = CF(spot) * CFrame.fromAxisAngle(side, tip) * CF(0, 6.6 * size, 0)
			local looks = seat * (CFrame.lookAt(Vector3.zero, way * 0.9 + side * 0.3 + V(0, -0.35, 0))) * A(0, 0, math.sin(t * 6) * 0.14)
			for k, p in head.parts do
				p.CFrame = looks * head.offs[k]
			end
			local gone = if go >= 1 then 1 else 0
			for k, p in hull.parts do
				p.Transparency = math.max(gone, if k == 4 then 0.74 else 0)
			end
			for _, p in head.parts do
				p.Transparency = gone
			end
			local on = math.clamp((t + 0.12) / 0.14, 0, 1) * (1 - math.clamp((t - GOES + 0.15) / 0.3, 0, 1))
			for k, p in cone do
				p.Transparency = 1 - on * ({ 0.12, 0.17, 0.3 })[k] * (0.9 + 0.1 * math.sin(t * 22))
			end
			for k, p in motes do
				local u = (t * 0.9 + k / #motes) % 1
				local a = k * 2.4 + t * 3
				local out = (4.6 - 2.6 * u) * wide
				p.CFrame = CF(at + V(math.sin(a) * out, u * over, math.cos(a) * out))
				p.Transparency = 1 - on * math.sin(u * math.pi)
			end
			for _, m in mark do
				local open = math.clamp((t - m.late) / 0.25, 0, 1)
				m.part.CFrame = CF(at) * A(0, (1 - open) * 1.6, 0) * m.off
				m.part.Transparency = if open <= 0 then 1 else 0.1 + 0.9 * math.clamp((t - 2.1) / 1.2, 0, 1)
			end
		end
	end,
	land = function(at, near, small)
		Effects.sparkle(at + V(0, 2, 0), MINT, if small then 12 else 26, if small then 9 else 20, 1)
		if small then
			Sounds.play("portal", { at = at, pitch = 1.5, volume = 0.6 })
			return
		end
		Effects.ring(at + V(0, 0.4, 0), GREEN, 34, 0.5)
		Effects.dome(at, GREEN, 20, 0.4)
		Effects.shake(0.12 + 0.3 * near)
		Sounds.play("herBeams", { at = at, pitch = 1.5, volume = 0.5 + 0.4 * near })
		Sounds.play("glitch", { at = at, pitch = 1.3, volume = 0.25 + 0.25 * near })
	end,
}

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(62, 116, 120), rgb(48, 92, 104), rgb(84, 144, 138) }, 8, 206, 62, 0.1, 0.02)
		local random = Random.new(29)
		for k = 1, 38 do
			local a, up = random:NextNumber(0, TAU), random:NextNumber(0.1, 1.2)
			local s = random:NextNumber(1.6, 3.4)
			local at = SkyKit.C + V(math.sin(a) * math.cos(up), math.sin(up), math.cos(a) * math.cos(up)) * 440
			add(Kit.block(SkyKit.HOLD, "Star", V(s, s, s), CF(at) * A(0.8, a, 0.6), if k % 3 == 0 then MINT else Palette.White, lit(0)), { wheel = 0.008 })
		end
	end,
	live = function(folder)
		local it: Fleet? = nil
		local hum = -math.huge
		return function(n)
			if not it then
				it = Spare.make("aliens", fleet)
				if it then
					draw(it, n)
					it.folder.Parent = folder
				end
			end
			if it and it.flock.due(n.dt) then
				draw(it, n)
			end
			if n.t - hum > 5 and n.here > 0.4 then
				hum = n.t
				Sounds.play("station", { pitch = 0.6, volume = 0.22 })
			end
		end
	end,
	-- A clear green-blue night.
	light = { time = 0.4, bright = 1.7, ambient = rgb(74, 116, 122), outdoor = rgb(84, 134, 136), top = rgb(190, 255, 222), exposure = 0.1, air = 0.24, haze = 1.1, airColour = rgb(48, 120, 122), airFade = rgb(16, 52, 74), tint = rgb(242, 255, 250), contrast = 0.13, bloom = 0.5 },
	air = "stars",
	strike = visit,
	giant = { pet = "koala", coat = "+Alien", size = 54, way = "walk", pitch = 0.8, far = 290, high = SEA - 14, speed = 0.05 },
	giantName = "SPACE KOALA",
	aura = "Cosmic",
	tune = "cosmos",
}

return Sky
