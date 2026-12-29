--!strict
-- One of the owner's shows, over the island: the sky it brings, the lights on the ground that say where
-- something will land, what lands there, and the money that falls in the gold rain. When and where all of it
-- is comes from Shared/Shows, so everyone sees the same; what it does to anybody's pets is the server's
-- (Services/Shows), and this only draws it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Strikes = require(script.Parent.Parent.Fx.Strikes)
local Look = require(script.Parent.Parent.UI.Look)
local Mood = require(script.Parent.Mood)
local Shaft = require(script.Parent.Shaft)
local TitanView = require(script.Parent.TitanView)

local S = Config.Shows
local ShowView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local C = Plot.CENTRE

local root: Folder? = nil
local function home(): Folder
	local f = root
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Show"
	new.Parent = Workspace
	root = new
	return new
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

---------------------------------------------------------------------------------------------------
-- The sky
---------------------------------------------------------------------------------------------------
type Thing = { part: BasePart, base: CFrame, fade: number, wheel: number?, axis: CFrame?, wave: number?, colour: Color3, cloud: boolean?, beams: { Beam }? }
type Sky = { kind: string, folder: Folder, things: { Thing }, here: number, going: boolean }
local skies: { Sky } = {}
local lit = 0 -- lightning in the clouds
local litAt = C

local SKY: { [string]: (add: (p: BasePart, how: any?) -> ()) -> () } = {}
local HOLD: Folder = Instance.new("Folder") -- (where a part is made; the sky's own folder has it after)

-- Light with no hard edge to it: a beam from here to `way` further on, gone by the time it gets there.
local function ray(name: string, at: CFrame, way: Vector3, from: number, to: number, colour: Color3, see: { number }): (Part, Beam)
	local p = Kit.block(HOLD, name, V(0.2, 0.2, 0.2), at, colour, { fade = 1, shadow = false })
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = way
	a.Position, a.Parent, b.Parent = Vector3.zero, p, p
	local beam = Instance.new("Beam")
	beam.Name = "Light"
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Width0, beam.Width1 = from, to
	beam.Color = ColorSequence.new(colour)
	beam.LightEmission, beam.LightInfluence = 1, 0
	local keys = {}
	for k, x in see do
		table.insert(keys, NumberSequenceKeypoint.new((k - 1) / (#see - 1), x))
	end
	beam.Transparency = NumberSequence.new(keys)
	beam.Brightness = 0
	beam.Parent = p
	return p, beam
end

-- A ceiling of cloud, turning slowly, with a hole in the middle where the light comes through. Each cloud is
-- a few lumps of different sizes, hanging lower in the middle.
local function clouds(add: any, colours: { Color3 }, count: number, high: number, size: number, fade: number, speed: number)
	local random = Random.new(11)
	for k = 1, count do
		local ring = k % 3
		local a = k / count * math.pi * 6 + random:NextNumber(-0.2, 0.2)
		local out = ({ 104, 186, 280 })[ring + 1] + random:NextNumber(-16, 16)
		local at = CF(C + V(math.sin(a) * out, high + ring * 6 + random:NextNumber(-6, 6), math.cos(a) * out)) * A(0, a, 0)
		local big = size * ({ 0.8, 1.1, 1.4 })[ring + 1] * random:NextNumber(0.85, 1.15)
		local tint = colours[k % #colours + 1]
		local flip = if random:NextNumber() < 0.5 then -1 else 1
		for n, l in { { 0, 0, 0, 1.12, 0.62 }, { -0.5, -0.05, 0.12, 0.8, 0.6 }, { 0.46, -0.03, -0.1, 0.9, 0.58 }, { -0.16, 0.24, -0.08, 0.76, 0.8 }, { 0.92, -0.1, 0.06, 0.56, 0.56 } } do
			local lump = big * l[4] * random:NextNumber(0.92, 1.08)
			local p = Kit.egg(HOLD, "Cloud", V(lump * 1.16, lump * l[5], lump), at * CF(l[1] * big * flip, l[2] * big, l[3] * big), tint:Lerp(WHITE, if n == 4 then 0.1 else 0), { fade = fade, shadow = false })
			add(p, { wheel = speed * (1.5 - ring * 0.35), cloud = true })
		end
	end
end
local function moon(add: any, at: Vector3, across: number, rock: Color3, crack: Color3)
	add(Kit.ball(HOLD, "Moon", across, CF(at), rock, { shadow = false }))
	add(Kit.ball(HOLD, "Glow", across * 1.1, CF(at), crack, { material = NEON, fade = 0.86, shadow = false }))
	add(Kit.ball(HOLD, "Glow", across * 1.26, CF(at), crack, { material = NEON, fade = 0.94, shadow = false }))
	local random = Random.new(9)
	local to = (C - at).Unit
	local right = to:Cross(Vector3.yAxis).Unit
	local up = right:Cross(to)
	for k = 1, 7 do
		-- (Rivers of fire, all on the side that faces the island: each wanders out from near the middle.)
		local a = k / 7 * math.pi * 2 + random:NextNumber(-0.3, 0.3)
		local x, y = random:NextNumber(-0.2, 0.2), random:NextNumber(-0.2, 0.2)
		local was: Vector3? = nil
		for n = 1, 7 do
			local way = (to + right * x + up * y).Unit
			local spot = at + way * across * 0.497
			if was then
				local gap = spot - was
				local wide = across * 0.034 * (1.15 - n * 0.12)
				add(Kit.egg(HOLD, "Crack", V(wide, across * 0.016, gap.Magnitude * 1.5), CFrame.lookAt(was + gap / 2, spot, way), if n < 5 then crack:Lerp(rgb(255, 220, 130), 0.5) else crack, { material = NEON, shadow = false }))
			end
			was = spot
			a += random:NextNumber(-0.7, 0.7)
			x += math.cos(a) * 0.2
			y += math.sin(a) * 0.2
		end
	end
end
local function planet(add: any, at: Vector3, across: number, colour: Color3, band: Color3, ring: Color3?, lean: number)
	local face = CF(at) * A(lean, 0, lean * 0.7)
	add(Kit.ball(HOLD, "Planet", across, face, colour, { shadow = false }))
	for k, y in { -0.26, -0.06, 0.16, 0.32 } do
		local w = math.sqrt(math.max(0.01, 0.25 - y * y)) * 2 * across * 1.012
		add(Kit.cylinder(HOLD, "Band", w, across * (0.05 + k % 2 * 0.04), face * CF(0, y * across, 0), if k % 2 == 0 then band else colour:Lerp(WHITE, 0.25), { shadow = false }))
	end
	add(Kit.ball(HOLD, "Air", across * 1.1, face, colour:Lerp(WHITE, 0.4), { material = NEON, fade = 0.86, shadow = false }))
	if ring then
		for k, r in { 1.5, 1.72, 1.98 } do
			for _, p in Kit.ring(HOLD, "Ring", across * r, across * (if k == 2 then 0.14 else 0.05), across * 0.012, face, { if k == 2 then ring else ring:Lerp(WHITE, 0.45) }, 40, { material = NEON, fade = if k == 2 then 0.35 else 0.15, shadow = false }) do
				add(p)
			end
		end
	end
end
-- A galaxy, standing over the sea and turning: two arms of stars round a heart of light.
local function spiral(add: any, at: Vector3, wide: number, count: number)
	local random = Random.new(23)
	local axis = CFrame.lookAt(at, C + V(0, 10, 0)) * A(math.rad(-62), math.rad(14), 0)
	local how = { wheel = 0.045, axis = axis }
	local tints = { rgb(255, 226, 250), rgb(216, 160, 255), rgb(160, 140, 255), rgb(140, 206, 255), rgb(255, 160, 224) }
	add(Kit.egg(HOLD, "Heart", V(0.17, 0.1, 0.17) * wide, axis, rgb(255, 240, 224), { material = NEON, shadow = false }), how)
	for k, x in { { 0.3, 0.1, 0.55 }, { 0.52, 0.08, 0.76 }, { 0.86, 0.05, 0.89 } } do
		add(Kit.egg(HOLD, "Haze", V(x[1], x[2], x[1]) * wide, axis, if k == 1 then rgb(255, 206, 236) else rgb(196, 120, 255), { material = NEON, fade = x[3], shadow = false }), how)
	end
	for k = 1, count do
		local x = (k / count) ^ 0.62
		local a = (k % 2) * math.pi + x * 5 + random:NextNumber(-0.34, 0.34) * (1.25 - x)
		local out = (0.07 + x * 0.9) * wide
		local size = random:NextNumber(0.014, 0.042) * wide * (1.3 - x * 0.7)
		add(Kit.egg(HOLD, "Star", V(size, size, size), axis * CF(math.sin(a) * out, random:NextNumber(-0.03, 0.03) * wide, math.cos(a) * out), tints[k % #tints + 1], { material = NEON, shadow = false }), how)
	end
end

function SKY.Thunder(add)
	clouds(add, { rgb(70, 76, 110), rgb(86, 92, 130), rgb(56, 60, 92) }, 21, 184, 70, 0, 0.035)
end
function SKY.Blizzard(add)
	clouds(add, { rgb(206, 228, 246), rgb(180, 210, 236), rgb(226, 240, 252) }, 12, 176, 58, 0, 0.05)
	-- Curtains of light, waving.
	for n, x in { { out = 250, from = 2.0, to = 4.2, colour = rgb(110, 255, 206) }, { out = 290, from = 2.5, to = 4.9, colour = rgb(130, 180, 255) }, { out = 262, from = -0.9, to = 1.1, colour = rgb(130, 240, 255) } } do
		for k = 0, 23 do
			local a = x.from + (x.to - x.from) * k / 23
			local edge = math.sin(k / 23 * math.pi)
			local high = 60 + 60 * edge + math.sin(k * 0.9 + n) * 14
			local p, beam = ray("Aurora", CFrame.lookAt(C + V(math.sin(a) * x.out, 62 + n * 14 + math.sin(k * 0.55 + n) * 12, math.cos(a) * x.out), C + V(0, 62 + n * 14, 0)), V(0, high, 0), x.out * (x.to - x.from) / 23 * 1.3, x.out * (x.to - x.from) / 23 * 1.3, x.colour, { 1, 0.3, 0.55, 0.8, 1 })
			add(p, { wave = k * 0.42 + n * 2, beams = { beam } })
		end
	end
end
function SKY.Meteors(add)
	moon(add, C + V(-190, 150, -320), 170, rgb(74, 42, 50), rgb(255, 104, 36))
	clouds(add, { rgb(150, 74, 70), rgb(112, 54, 62), rgb(186, 98, 74) }, 14, 178, 50, 0, 0.03)
end
function SKY.Galaxy(add)
	spiral(add, C + V(170, 215, -330), 250, 180)
	planet(add, C + V(-290, 120, -210), 84, rgb(150, 92, 226), rgb(108, 60, 184), rgb(255, 176, 230), 0.42)
	planet(add, C + V(300, 110, -120), 46, rgb(84, 150, 240), rgb(56, 108, 200), nil, -0.3)
	planet(add, C + V(120, 120, 330), 58, rgb(255, 146, 120), rgb(226, 100, 110), rgb(255, 224, 160), -0.5)
end
function SKY.Gold(add)
	clouds(add, { rgb(255, 236, 190), rgb(255, 220, 158), rgb(255, 246, 220) }, 15, 172, 58, 0, 0.03)
	for k = 1, 10 do
		-- (Light, coming down between them.)
		local a = k / 10 * math.pi * 2
		local top, foot = C + V(math.sin(a) * 60, 190, math.cos(a) * 60), C + V(math.sin(a) * (130 + k % 3 * 30), 0, math.cos(a) * (130 + k % 3 * 30))
		local p, beam = ray("Rays", CF(top), foot - top, 12, 34 + k % 3 * 12, rgb(255, 222, 130), { 0.5, 0.62, 0.8, 1 })
		add(p, { beams = { beam }, wave = k * 1.3 })
	end
end
function SKY.Chaos(add)
	clouds(add, { rgb(124, 46, 74), rgb(88, 32, 64), rgb(164, 60, 82) }, 18, 158, 62, 0, 0.1)
	moon(add, C + V(-215, 140, -330), 140, rgb(66, 34, 50), rgb(255, 80, 60))
	planet(add, C + V(250, 130, -200), 60, rgb(150, 92, 226), rgb(108, 60, 184), rgb(255, 176, 230), 0.42)
end

local function rise(kind: string)
	for _, s in skies do
		s.going = true
	end
	local make = SKY[kind]
	if not make then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = kind
	local s: Sky = { kind = kind, folder = folder, things = {}, here = 0, going = false }
	make(function(p, how)
		local h = how or {}
		table.insert(s.things, { part = p, base = p.CFrame, fade = p.Transparency, wheel = h.wheel, axis = h.axis, beams = h.beams, wave = h.wave, colour = p.Color, cloud = h.cloud })
		if p.Transparency < 1 then
			p.Transparency = 1
		end
	end)
	for _, p in HOLD:GetChildren() do
		p.Parent = folder
	end
	folder.Parent = home()
	table.insert(skies, s)
end

local tock = 0
local function turn(now: number, dt: number)
	lit = math.max(0, lit - dt * 5)
	tock += dt
	-- (It's all a long way off: twenty times a second is plenty.)
	local whole = tock >= 0.05
	if not whole and lit <= 0 then
		return
	end
	local step = tock
	tock = 0
	for i = #skies, 1, -1 do
		local s = skies[i]
		s.here = math.clamp(s.here + (if s.going then -step / 1.4 else step / 2.2), 0, 1)
		if s.going and s.here <= 0 then
			s.folder:Destroy()
			table.remove(skies, i)
			continue
		end
		local x = smooth(s.here)
		local moving: { BasePart }, to: { CFrame } = {}, {}
		for _, t in s.things do
			local axis = t.axis
			if t.wheel and axis then
				table.insert(moving, t.part)
				table.insert(to, axis * A(0, now * t.wheel, 0) * axis:Inverse() * t.base)
			elseif t.wheel then
				table.insert(moving, t.part)
				table.insert(to, CF(C) * A(0, now * t.wheel, 0) * CF(-C) * CF(0, (1 - x) * 40, 0) * t.base)
			elseif t.wave and t.part.Name == "Aurora" then
				table.insert(moving, t.part)
				table.insert(to, t.base * CF(0, math.sin(now * 0.7 + t.wave) * 7, math.sin(now * 0.5 + t.wave) * 10))
			end
			if t.beams then
				for _, b in t.beams do
					b.Brightness = x * (0.8 + 0.3 * math.sin(now * 1.1 + (t.wave or 0) * 1.7))
				end
			elseif s.here < 1 or s.going then
				t.part.Transparency = 1 - (1 - t.fade) * x
			end
			if t.cloud and (s.kind == "Thunder" or s.kind == "Chaos") then
				local near = math.clamp(1 - ((t.part.CFrame.Position - litAt) * V(1, 0, 1)).Magnitude / 170, 0, 1)
				t.part.Color = t.colour:Lerp(rgb(236, 232, 255), lit * near * 0.75)
			end
		end
		if #moving > 0 then
			Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

-- What's in the air in each, as Views/Weather takes a season.
local AIR: { [string]: any } = {}
for kind, air in { Thunder = "downpour", Blizzard = "blizzard", Meteors = "cinders", Galaxy = "stars", Gold = "gold", Chaos = "cinders" } :: { [string]: string } do
	AIR[kind] = { id = "Show" .. kind, air = air, colour = S.Acts[kind].colour, glow = S.Acts[kind].colour, wraps = { S.Acts[kind].colour } }
end
local up: string? = nil -- the sky that's up
function ShowView.air(): any
	return if up then AIR[up] else nil
end

---------------------------------------------------------------------------------------------------
-- The lights
---------------------------------------------------------------------------------------------------
type Lit = { light: Shows.Light, folder: Folder, disc: Part, fill: Part, wall: Part, beams: { Beam }, ring: { Part }, gui: BillboardGui, count: TextLabel, line: TextLabel, said: number, inside: boolean }
local lights: { [Shows.Light]: Lit } = {}

local function shine(light: Shows.Light): Lit
	local colour = S.Acts[light.kind].colour
	local folder = Instance.new("Folder")
	folder.Name = "Light"
	local wide = S.reach * 2
	local at = CF(light.spot)
	local disc = Kit.cylinder(folder, "Disc", wide, 0.1, at * CF(0, 0.05, 0), colour, { material = NEON, fade = 0.72, shadow = false })
	local fill = Kit.cylinder(folder, "Fill", 1, 0.12, at * CF(0, 0.1, 0), colour, { material = NEON, fade = 0.4, shadow = false })
	local wall = Kit.cylinder(folder, "Wall", wide * 0.98, 3.4, at * CF(0, 1.7, 0), colour, { material = NEON, fade = 0.86, shadow = false })
	-- (And a tall soft light over it, to be seen from the far side of the island.)
	local shaft = Shaft.make(folder, colour, wide * 1.1, 64, "strong")
	Shaft.move(shaft, light.spot)
	local beams: { Beam } = {}
	for _, b in shaft.part:GetChildren() do
		if b:IsA("Beam") then
			table.insert(beams, b)
		end
	end
	local ring = Kit.ring(folder, "Edge", wide, 0.7, 0.34, at * CF(0, 0.14, 0), { WHITE, colour }, 24, { material = NEON, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.Name = "Here"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(240, 112)
	gui.StudsOffsetWorldSpace = V(0, 10, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.Adornee = disc
	gui.Parent = folder
	local count = Look.text(gui, "Count", 62, true, WHITE)
	count.Size = UDim2.new(1, 0, 0, 66)
	Look.outline(count, 5)
	local line = Look.text(gui, "Line", 27, true, colour:Lerp(WHITE, 0.35))
	line.Size, line.Position = UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 68)
	Look.outline(line, 4)
	folder.Parent = home()
	return { light = light, folder = folder, disc = disc, fill = fill, wall = wall, beams = beams, ring = ring, gui = gui, count = count, line = line, said = -1, inside = false }
end

local function shineStep(l: Lit, t: number, at: Vector3?)
	local light = l.light
	local gone = t - light.at
	local left = light.lands - t
	local x = math.clamp(gone / S.light, 0, 1)
	local pop = Effects.pop(math.clamp(gone / 0.35, 0, 1))
	local inside = at ~= nil and math.abs(at.Y - light.spot.Y) < 12 and ((at - light.spot) * V(1, 0, 1)).Magnitude <= S.reach
	local wide = S.reach * 2
	l.disc.Size = V(0.1, wide * pop, wide * pop)
	local w = math.max(0.4, wide * x)
	l.fill.Size = V(0.12, w, w)
	l.wall.Transparency = (if inside then 0.72 else 0.86) - 0.05 * math.sin(t * 5) - 0.12 * x ^ 4
	for _, b in l.beams do
		b.Brightness = (if inside then 1.5 else 1) + 0.2 * math.sin(t * 5) + 0.6 * x ^ 4
	end
	local turned = CF(light.spot) * CF(0, 0.14, 0) * A(0, t * (if inside then 1.4 else 0.5), 0)
	for k, p in l.ring do
		p.CFrame = turned * A(0, k / #l.ring * math.pi * 2, 0) * CF(0, if inside then 0.3 + 0.3 * math.sin(t * 8 + k) else 0, -wide / 2 * pop)
	end
	local n = math.max(1, math.ceil(left))
	if n ~= l.said or inside ~= l.inside then
		if inside and not l.inside then
			Sounds.play("portal", { pitch = 1.3, volume = 0.6 })
		elseif inside and n <= 3 then
			Sounds.play("tick", { pitch = 1.5 - n * 0.1 })
		end
		l.said, l.inside = n, inside
		l.count.Text = tostring(n)
		l.line.Text = if inside then "STAY HERE!" else "STAND HERE!"
	end
	if at then
		l.gui.StudsOffsetWorldSpace = V(0, if inside then 13 else 10, 0)
	end
end

---------------------------------------------------------------------------------------------------
-- The gold rain
---------------------------------------------------------------------------------------------------
type Gold = { folder: Folder, parts: { { part: Part, off: CFrame } }, pool: Part, rang: boolean }
local coins: { [number]: Gold } = {}
local had: { [number]: boolean } = {}
local DROP = 1.3
local loose: { { part: Part, at: Vector3, fall: number, seed: number } } = {} -- and some that nobody can catch, far off

local function coin(spot: Vector3): Gold
	local folder = Instance.new("Folder")
	folder.Name = "Coin"
	local parts: { { part: Part, off: CFrame } } = {}
	local flat = A(math.pi / 2, 0, 0)
	for _, x in { { wide = 3.6, thick = 0.6, colour = Palette.Gold }, { wide = 2.9, thick = 0.7, colour = rgb(255, 232, 130) }, { wide = 2.4, thick = 0.76, colour = Palette.Gold } } do
		table.insert(parts, { part = Kit.cylinder(folder, "Gold", x.wide, x.thick, CF(spot), x.colour, { shine = 0.12, shadow = false }), off = flat * A(0, 0, math.pi / 2) })
	end
	for k = 0, 1 do
		table.insert(parts, { part = Kit.block(folder, "Mark", V(0.95, 0.95, 0.84), CF(spot), WHITE, { material = NEON, shadow = false }), off = A(0, 0, k * math.pi / 4) })
	end
	local pool = Kit.cylinder(folder, "Pool", 5.4, 0.08, CF(spot + V(0, 0.06, 0)), Palette.Gold, { material = NEON, fade = 0.55, shadow = false })
	folder.Parent = home()
	return { folder = folder, parts = parts, pool = pool, rang = false }
end
local function coinStep(g: Gold, spot: Vector3, t: number, now: number)
	-- `t`: since it could be caught. (It lands just then.)
	local k = math.clamp(1 + t / DROP, 0, 1)
	local y = 70 * (1 - k * k) + 2.4
	if t > 0 then
		y += math.abs(math.sin(math.min(1, t / 0.7) * math.pi * 2)) * 1.8 * (1 - math.min(1, t / 0.7)) + math.sin(now * 2.4 + spot.X) * 0.25
		if not g.rang then
			g.rang = true
			Effects.sparkle(spot + V(0, 1, 0), Palette.Gold, 6, 8, 0.5)
			Sounds.play("coins", { at = spot, volume = 0.4 })
		end
	end
	-- (It winks before it goes.)
	local left = S.coinStays - t
	local hide = left < 1.6 and math.floor(left * 7) % 2 == 0
	local cf = CF(spot + V(0, y, 0)) * A(0, now * 3 + spot.X, 0)
	for _, p in g.parts do
		p.part.CFrame = cf * p.off
		p.part.Transparency = if hide then 0.7 else 0
	end
	g.pool.Transparency = if t > 0 then 0.6 + 0.15 * math.sin(now * 6) else 0.85
end
local function shower(now: number, on: boolean)
	if on and #loose == 0 then
		local random = Random.new(31)
		for _ = 1, 46 do
			local a, out = random:NextNumber(0, math.pi * 2), random:NextNumber(30, 200)
			table.insert(loose, { part = Kit.cylinder(home(), "Shower", random:NextNumber(1.6, 2.8), 0.4, CF(C), if random:NextNumber() < 0.4 then rgb(255, 232, 130) else Palette.Gold, { material = NEON, shadow = false }), at = C + V(math.sin(a) * out, 0, math.cos(a) * out), fall = random:NextNumber(46, 70), seed = random:NextNumber(0, 120) })
		end
	elseif not on and #loose > 0 then
		for _, p in loose do
			p.part:Destroy()
		end
		table.clear(loose)
	end
	for _, p in loose do
		local y = 120 - (now * p.fall + p.seed) % 120
		p.part.CFrame = CF(p.at + V(0, y, 0)) * A(now * 5 + p.seed, p.seed, 0)
	end
end
-- One of theirs: the server says so.
function ShowView.caught(n: number, at: Vector3?)
	had[n] = true
	local g = coins[n]
	if g then
		local p = g.pool.CFrame.Position
		Effects.coins(p + V(0, 2, 0), 9)
		Effects.sparkle(p + V(0, 2, 0), Palette.Gold, 12, 14, 0.5)
		g.folder:Destroy()
		coins[n] = nil
	elseif at then
		Effects.coins(at, 9)
	end
end

---------------------------------------------------------------------------------------------------
-- All of it
---------------------------------------------------------------------------------------------------
local last = 0 -- how far through it everything has been set going
local playing = "" -- which one

local function quiet()
	for _, l in lights do
		l.folder:Destroy()
	end
	table.clear(lights)
	for _, g in coins do
		g.folder:Destroy()
	end
	table.clear(coins)
	table.clear(had)
	shower(0, false)
end
-- They've gone somewhere it can't be seen from.
function ShowView.clear()
	quiet()
	Strikes.clear()
	TitanView.clear()
	for _, s in skies do
		s.folder:Destroy()
	end
	table.clear(skies)
	if up then
		up = nil
		Mood.leave()
	end
	playing = ""
end

-- Which sky there should be, `t` seconds into it. (It changes in the scene at the start, as he does it.)
function ShowView.kind(plan: Shows.Plan, t: number): string?
	if t < S.beat then
		return nil
	end
	for _, act in plan.acts do
		if t < act.to then
			return act.kind
		end
	end
	return nil
end

-- `at`: where they're standing; `eye`: where it's seen from.
function ShowView.step(now: number, dt: number, plan: Shows.Plan?, t: number, at: Vector3?, eye: Vector3)
	local want = if plan then ShowView.kind(plan, t) else nil
	if want ~= up then
		up = want
		if want then
			rise(want)
		else
			for _, s in skies do
				s.going = true
			end
		end
	end
	Mood.show(want, dt)
	turn(now, dt)
	TitanView.step(now, plan, t, eye)
	if not plan then
		if playing ~= "" then
			playing = ""
			quiet()
		end
		Strikes.step(now, eye)
		return
	end
	local id = plan.id .. plan.ends
	if playing ~= id then
		playing = id
		last = t
		quiet()
	end
	-- (A screen that froze doesn't make up for it all at once.)
	local from = math.max(last, t - 1)
	last = math.max(last, t)
	local rain = false
	for _, act in plan.acts do
		if t < act.from - 3 or t > act.to + S.coinStays then
			continue
		end
		rain = rain or (act.kind == "Gold" and t > act.from and t < act.to)
		for _, light in act.lights do
			local l = lights[light]
			if t >= light.at and t < light.lands then
				if not l then
					l = shine(light)
					lights[light] = l
				end
				shineStep(l, t, at)
			elseif l then
				l.folder:Destroy()
				lights[light] = nil
			end
			local falls = Strikes.falls(light.kind)
			if light.lands - falls > from and light.lands - falls <= t then
				Strikes.add(light.kind, light.spot, now + (light.lands - t))
				TitanView.fire(light.kind, light.spot)
			end
		end
		for _, l in act.loose do
			local falls = Strikes.falls(l.kind)
			if l.at - falls > from and l.at - falls <= t then
				Strikes.add(l.kind, l.spot, now + (l.at - t))
			end
			if l.at > from and l.at <= t and (l.kind == "Thunder") then
				lit, litAt = if Effects.calm then 0.4 else 1, l.spot
				Mood.flash(if Effects.calm then 0.04 else 0.16)
			end
		end
		for n, c in act.coins do
			local g = coins[n]
			if t >= c.at - DROP and t < c.at + S.coinStays and not had[n] then
				if not g then
					g = coin(c.spot)
					coins[n] = g
				end
				coinStep(g, c.spot, t - c.at, now)
			elseif g then
				g.folder:Destroy()
				coins[n] = nil
			end
		end
	end
	shower(now, rain)
	Strikes.step(now, eye)
end

-- It has landed on somebody's pet: on the roof over it, and through that on to the pet itself.
function ShowView.struck(kind: string, base: number, stand: CFrame?, now: number)
	local over = Plot.frame(base) * V(0, 26, -50)
	if kind ~= "Chaos" then
		Strikes.add(kind, over, now + Strikes.falls(kind))
		lit, litAt = 1, over
		if stand then
			Strikes.add(kind, stand.Position, now + Strikes.falls(kind) + 0.1, true)
		end
	end
end

-- The nearest light they could stand in, for the way to it on the ground.
function ShowView.nearest(at: Vector3, t: number): (Shows.Light?, number)
	local best: Shows.Light?, gap = nil, math.huge
	for light in lights do
		local far = ((light.spot - at) * V(1, 0, 1)).Magnitude
		-- (Not one they'd be too late for.)
		if far < gap and far / 16 < light.lands - t + 1 then
			best, gap = light, far
		end
	end
	return best, gap
end

return ShowView
