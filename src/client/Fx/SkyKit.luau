--!strict
-- What the skies of the owner's shows are made of: cloud, light, moons, planets, a galaxy; and what a sky is.
-- There's a file for each in Fx/Sky (and the first six are in Fx/Sky/First), with everything of its own in it:
-- what's up there, the light it's seen in, what falls out of it, the giant that comes with it. Fx/Skies puts them
-- all together. They're built round SkyKit.C, the middle of wherever this player is: the island, an arena or
-- Vespera's Domain (Shared/Shows.PLACES).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Strikes = require(script.Parent.Strikes)
local Spare = require(script.Parent.Parent.Spare)
local Mood = require(script.Parent.Parent.Views.Mood)
local TitanView = require(script.Parent.Parent.Views.TitanView)

local SkyKit = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White

SkyKit.C = Plot.CENTRE -- (set before a sky's built: never keep it from one time to the next)
SkyKit.HOLD = Instance.new("Folder") -- where a part is made; the sky's own folder has it after
local HOLD = SkyKit.HOLD

-- How a part in the sky moves: round the middle (`wheel`, radians a second), or round an axis of its own.
export type How = { wheel: number?, axis: CFrame?, wave: number?, cloud: boolean?, beams: { Beam }? }
export type Add = (p: BasePart, how: How?) -> ()
-- What's happening as a sky's own moving things are drawn. `here`: how much of it has come, 0 to 1. `t`: how far
-- into this part of the show, from when its sky came, and `long` is all of it. `act`: what's to land in it, when and where (in seconds from
-- the start of the whole show, which is `began` before this part's). `calm`: this player has asked for less of
-- everything. `zero`: in a show that counts down, the seconds left till it's midnight (less than nothing: since).
export type Now = { now: number, dt: number, t: number, long: number, here: number, eye: Vector3, calm: boolean, place: string, act: Shows.Act?, began: number, zero: number? }
export type Sky = {
	-- What's up there, made once, and faded in and out: `add` each part (made in SkyKit.HOLD), and how it moves.
	build: (add: Add) -> (),
	-- What moves in ways of its own: called once it's built with the sky's folder, for something to call each frame
	-- with what's going on. Everything it makes goes in that folder, and goes when the sky does.
	live: ((folder: Folder) -> (n: Now) -> ())?,
	light: Mood.Light,
	air: string, -- one of Views/Weather's
	strike: Strikes.Kind?, -- what lands on the lights and the pets
	-- The giant that comes up behind it all (Views/TitanView), and what it's called.
	giant: TitanView.About?,
	giantName: string?,
	aura: string, -- which of Views/AuraView's everybody has on
	tune: string, -- Fx/Music's
}

-- A sky's `live`, for one with a lot in it: `make` puts everything in the folder it's given, a bit each frame, out of
-- sight until it's whole, and it all fades in and out with the rest of the sky. What it returns is called thirty
-- times a second, and says where each part goes with `move`: they're all moved at once.
export type Move = (p: BasePart, cf: CFrame) -> ()
export type Step = (n: Now, move: Move) -> ()
type Made = { folder: Folder, step: Step, parts: { { part: BasePart, fade: number } } }
function SkyKit.alive(name: string, make: (folder: Folder) -> Step): (folder: Folder) -> (n: Now) -> ()
	return function(folder)
		local made: Made? = nil
		local moving: { BasePart }, to: { CFrame } = {}, {}
		local function move(p: BasePart, cf: CFrame)
			table.insert(moving, p)
			table.insert(to, cf)
		end
		local tock, here = 1, -1
		return function(n)
			tock += n.dt
			if tock < 1 / 30 then
				return
			end
			if not made then
				local new = Spare.make("sky " .. name, function(): Made
					local own = Instance.new("Folder")
					own.Name = "Live"
					local step = make(own)
					local parts = {}
					for _, p in own:GetDescendants() do
						if p:IsA("BasePart") and p.Transparency < 1 then
							table.insert(parts, { part = p :: BasePart, fade = p.Transparency })
						end
					end
					return { folder = own, step = step, parts = parts }
				end)
				if not new then
					return
				end
				made = new
				new.folder.Parent = folder
			end
			local it = made :: Made
			if n.here ~= here then
				here = n.here
				for _, x in it.parts do
					x.part.Transparency = 1 - (1 - x.fade) * here
				end
			end
			n.dt, tock = math.min(tock, 0.1), 0
			table.clear(moving)
			table.clear(to)
			it.step(n, move)
			if #moving > 0 then
				Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end
	end
end

-- Somewhere out there: `turn` round from the middle, `far` out, and how high.
function SkyKit.around(turn: number, far: number, high: number): Vector3
	return SkyKit.C + V(math.sin(turn) * far, high, math.cos(turn) * far)
end

-- Hills, coming up out of the sea far off all round the island. Returns where the top of each is.
function SkyKit.hills(add: Add, colours: { Color3 }, count: number, high: number): { Vector3 }
	local random, tops = Random.new(17), {}
	for k = 1, count do
		local turn, tall = k / count * math.pi * 2 + random:NextNumber(-0.12, 0.12), high * random:NextNumber(0.7, 1.2)
		local at = SkyKit.around(turn, 350, -42)
		add(Kit.egg(HOLD, "Hill", V(random:NextNumber(200, 270), tall * 2, 130), CF(at) * A(0, turn, 0), colours[k % #colours + 1], { shadow = false }))
		table.insert(tops, at + V(0, tall, 0))
	end
	return tops
end

-- Light with no hard edge to it: a beam from here to `way` further on, gone by the time it gets there.
function SkyKit.ray(name: string, at: CFrame, way: Vector3, from: number, to: number, colour: Color3, see: { number }): (Part, Beam)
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
function SkyKit.clouds(add: Add, colours: { Color3 }, count: number, high: number, size: number, fade: number, speed: number)
	local random = Random.new(11)
	for k = 1, count do
		local ring = k % 3
		local a = k / count * math.pi * 6 + random:NextNumber(-0.2, 0.2)
		local out = ({ 104, 186, 280 })[ring + 1] + random:NextNumber(-16, 16)
		local at = CF(SkyKit.C + V(math.sin(a) * out, high + ring * 6 + random:NextNumber(-6, 6), math.cos(a) * out)) * A(0, a, 0)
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
function SkyKit.moon(add: Add, at: Vector3, across: number, rock: Color3, crack: Color3)
	add(Kit.ball(HOLD, "Moon", across, CF(at), rock, { shadow = false }))
	add(Kit.ball(HOLD, "Glow", across * 1.1, CF(at), crack, { material = NEON, fade = 0.86, shadow = false }))
	add(Kit.ball(HOLD, "Glow", across * 1.26, CF(at), crack, { material = NEON, fade = 0.94, shadow = false }))
	local random = Random.new(9)
	local to = (SkyKit.C - at).Unit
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
function SkyKit.planet(add: Add, at: Vector3, across: number, colour: Color3, band: Color3, ring: Color3?, lean: number)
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
function SkyKit.spiral(add: Add, at: Vector3, wide: number, count: number)
	local random = Random.new(23)
	local axis = CFrame.lookAt(at, SkyKit.C + V(0, 10, 0)) * A(math.rad(-62), math.rad(14), 0)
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

return SkyKit
