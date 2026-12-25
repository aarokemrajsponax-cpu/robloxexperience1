--!strict
-- Builds the arena from Shared/Room, in the game's colours. Nothing is placed by hand in Studio.
-- Things players use are told to screens by attributes (client/Views/ArenaView moves and lights
-- them): Pad, Portal and Station, each with its number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)

local Arena = {}

local V, CF = Vector3.new, CFrame.new
local shade = Palette.shade
local Neon = Enum.Material.Neon
local rgb = Color3.fromRGB
local GRASS = rgb(126, 214, 104)
local LEAF = rgb(64, 176, 104)

-- The hue at a point: the whole floor is one soft rainbow, turned round the middle, so each side of
-- the arena has a colour of its own to find your way by.
local function hue(x: number, z: number): Color3
	return Palette.wheel(math.atan2(z, x) / (math.pi * 2))
end

local function floor(parent: Instance)
	local S = Room.SIZE
	local solid = Kit.block(parent, "Ground", V(S + 8, 4, S + 8), CF(0, -2.05, 0), Palette.Lilac, { solid = true })
	solid.CastShadow = false
	local T = 16
	for i = 0, S / T - 1 do
		for k = 0, S / T - 1 do
			local x, z = -S / 2 + T / 2 + i * T, -S / 2 + T / 2 + k * T
			local light = if (i + k) % 2 == 0 then 0.5 else 0.4
			Kit.block(parent, "Tile", V(T, 1, T), CF(x, -0.5, z), shade(hue(x, z), light), { studs = "T", solid = true, shadow = false })
		end
	end
end

-- A low rainbow wall with a cream cap; above it, nothing you can see, so nobody falls out.
local function walls(parent: Instance)
	local S = Room.SIZE
	local n = 11
	local long = S / n
	for side = 0, 3 do
		local turn = CFrame.Angles(0, side * math.pi / 2, 0)
		for k = 1, n do
			local at = turn * CF(-S / 2 + (k - 0.5) * long, 3, -S / 2 - 1.5)
			local p = at.Position
			Kit.block(parent, "Wall", V(long, 6, 3), at, hue(p.X, p.Z), { studs = "FK", solid = true })
		end
		Kit.block(parent, "Cap", V(S + 6, 1, 4), turn * CF(0, 6.5, -S / 2 - 1.5), Palette.Cream, { solid = true })
		local air = Kit.block(parent, "Air", V(S + 6, Room.WALL, 3), turn * CF(0, Room.WALL / 2, -S / 2 - 1.5), Palette.White, { fade = 1, solid = true, shadow = false })
		air.CanQuery = false
		-- A post at each corner, with a ball on top.
		Kit.cylinder(parent, "Post", 5, 11, turn * CF(-S / 2 - 1.5, 5.5, -S / 2 - 1.5), Palette.Cream, { solid = true })
		Kit.ball(parent, "Knob", 6, turn * CF(-S / 2 - 1.5, 13, -S / 2 - 1.5), Palette.Rainbow[side * 2 + 1], { shine = 0.06 })
	end
end

local function flower(parent: Instance, at: Vector3, colour: Color3, size: number)
	Kit.cylinder(parent, "Stem", 0.24 * size, 1.4 * size, CF(at) * CF(0, 0.7 * size, 0), LEAF, { shadow = false })
	for k = 0, 2 do
		Kit.egg(parent, "Petals", V(1.7, 0.36, 0.62) * size, CF(at) * CF(0, 1.5 * size, 0) * CFrame.Angles(0.15, k / 3 * math.pi, 0), colour, { shadow = false })
	end
	Kit.ball(parent, "Heart", 0.6 * size, CF(at) * CF(0, 1.62 * size, 0), Palette.Yellow, { shadow = false })
end

local function tree(parent: Instance, x: number, z: number, colour: Color3)
	Kit.cylinder(parent, "Trunk", 3, 10, CF(x, 5, z), rgb(196, 140, 108), { solid = true })
	for k, b in { { 0, 14, 0, 9 }, { 3, 12, 1.5, 6 }, { -2.6, 12.4, -2, 6.4 }, { 0.8, 12, -3.2, 5.6 }, { -1.6, 12.2, 3, 5.6 } } do
		Kit.ball(parent, "Crown", b[4], CF(x + b[1], b[2], z + b[3]), shade(colour, if k % 2 == 0 then 0.14 else 0), { shadow = k <= 2 })
	end
end

-- A deck: a studded top with a bright lip round its edge.
local function deck(parent: Instance, b: Room.Block, top: Color3, side: Color3, lip: { Color3 }, base: number?)
	local from = base or 0
	Kit.block(parent, "Deck", V(b.w, b.h - from, b.d), CF(b.x, (b.h + from) / 2, b.z), side, { studs = "FKLR", solid = true })
	Kit.block(parent, "Top", V(b.w - 2, 0.3, b.d - 2), CF(b.x, b.h - 0.1, b.z), top, { studs = "T", solid = true, shadow = false })
	local function edge(size: Vector3, at: CFrame, k: number)
		Kit.block(parent, "Lip", size, at, lip[k % #lip + 1], { solid = true, shadow = false })
	end
	local pieces = math.max(3, math.floor(math.max(b.w, b.d) / 8))
	for k = 0, pieces - 1 do
		for _, s in { -1, 1 } do
			local lw, ld = b.w / pieces, b.d / pieces
			edge(V(lw, 0.9, 1.2), CF(b.x - b.w / 2 + (k + 0.5) * lw, b.h - 0.4, b.z + s * (b.d / 2 - 0.5)), if s < 0 then k else k + pieces)
			edge(V(1.2, 0.9, ld), CF(b.x + s * (b.w / 2 - 0.5), b.h - 0.4, b.z - b.d / 2 + (k + 0.5) * ld), if s < 0 then k + pieces * 2 else k + pieces * 3)
		end
	end
end

local function ramp(parent: Instance, r: Room.Ramp, colours: { Color3 })
	local along = if r.up == "+x" or r.up == "-x" then V(1, 0, 0) else V(0, 0, 1)
	local way = if r.up == "+x" or r.up == "+z" then along else -along
	local long = if along.X ~= 0 then r.w else r.d
	local wide = if along.X ~= 0 then r.d else r.w
	local foot = V(r.x, r.base, r.z) - way * (long / 2)
	local top = V(r.x, r.h, r.z) + way * (long / 2)
	local slope = (top - foot).Unit
	local side = slope:Cross(V(0, 1, 0)).Unit
	local up = side:Cross(slope).Unit
	local length = (top - foot).Magnitude
	-- (What you walk on is one smooth slab; the coloured strips lie in its top.)
	Kit.block(parent, "Ramp", V(wide, 1, length), CFrame.fromMatrix((foot + top) / 2 - up * 0.5, side, up, -slope), Palette.Cream, { solid = true })
	local n = math.max(4, math.floor(length / 3.4))
	for k = 1, n do
		local at = foot + slope * (length * (k - 0.5) / n) + up * 0.02
		Kit.block(parent, "Strip", V(wide - 2, 0.14, length / n - 0.02), CFrame.fromMatrix(at, side, up, -slope), colours[(k - 1) % #colours + 1], { studs = "T", tile = 8, shadow = false })
	end
	-- (Filled in underneath.)
	local steps = 6
	for k = 1, steps do
		local h = (r.h - r.base) * (k - 1) / steps
		if h > 0.8 then
			local at = V(r.x, r.base + h / 2 - 0.2, r.z) + way * (long * ((k - 0.5) / steps - 0.5))
			local size = if along.X ~= 0 then V(long / steps + 0.02, h, wide - 0.6) else V(wide - 0.6, h, long / steps + 0.02)
			Kit.block(parent, "Under", size, CF(at), Palette.Lilac, { solid = true, shadow = false })
		end
	end
end

local function hedge(parent: Instance, b: Room.Block)
	Kit.block(parent, "Hedge", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), LEAF, { studs = "FKLR", solid = true })
	Kit.block(parent, "HedgeTop", V(b.w + 1, 1.6, b.d + 1), CF(b.x, b.h + 0.4, b.z), shade(GRASS, 0.05), { studs = "T", solid = true, shadow = false })
	for k = 0, 5 do
		local z = b.z - b.d / 2 + 2 + k * (b.d - 4) / 5
		Kit.ball(parent, "Bush", 4.4, CF(b.x + (if k % 2 == 0 then -3 else 3), b.h + 1.6, z), shade(LEAF, 0.12), { shadow = false })
		for _, s in { -1, 1 } do
			Kit.ball(parent, "Bud", 0.9, CF(b.x + s * (b.w / 2 + 0.1), 3 + (k * 5) % 8, z), Palette.Rainbow[k + 1], { shadow = false })
		end
	end
end

-- The secret way through: it looks like more hedge, and you can walk right in.
local function secret(parent: Instance, x: number)
	for _, s in { -1, 1 } do
		Kit.block(parent, "Secret", V(0.8, 14, 8), CF(x + s * 5.6, 7, 0), shade(LEAF, 0.05), { studs = "LR", shadow = false })
	end
	Kit.block(parent, "SecretTop", V(13, 1.6, 9), CF(x, 14.4, 0), shade(GRASS, 0.05), { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "SecretRoof", V(12, 5, 8), CF(x, 11.5, 0), LEAF, { solid = true, shadow = false })
	-- (The hint: petals on the ground at either end.)
	for _, s in { -1, 1 } do
		for k = -1, 1 do
			Kit.egg(parent, "Petal", V(0.9, 0.12, 0.6), CF(x + s * (7.4 + math.abs(k)), 0.06, k * 1.6) * CFrame.Angles(0, k + s, 0), Palette.Pink, { shadow = false })
		end
	end
	Kit.light(Kit.ball(parent, "Glow", 1.2, CF(x, 8.4, 0), Palette.Pink, { material = Neon, shadow = false }), Palette.Pink, 1.5, 14)
end

local function pad(parent: Instance, k: number, p: Room.Pad)
	local colour = if k <= 2 then Palette.Lime else Palette.Sky
	local at = CF(p.at)
	Kit.cylinder(parent, "PadBase", 9.4, 0.5, at * CF(0, 0.25, 0), Palette.Cream, { shadow = false })
	Kit.cylinder(parent, "PadRing", 8.2, 0.6, at * CF(0, 0.3, 0), colour, { material = Neon, shadow = false })
	local plate = Kit.cylinder(parent, "PadPlate", 6.8, 0.7, at * CF(0, 0.4, 0), Palette.White, { shadow = false })
	plate:SetAttribute("Pad", k)
	-- (Arrows, pointing where it throws you.)
	local way = V(p.to.X - p.at.X, 0, p.to.Z - p.at.Z).Unit
	local face = CFrame.lookAt(p.at, p.at + way)
	for n = 0, 1 do
		for _, s in { -1, 1 } do
			Kit.block(parent, "Arrow", V(0.8, 0.2, 2.6), face * CF(s * 0.8, 0.86, 0.9 - n * 1.7) * CFrame.Angles(0, s * math.rad(42), 0), colour, { material = Neon, shadow = false })
		end
	end
end

local function portal(parent: Instance, k: number, at: Vector3, look: Vector3)
	local face = CFrame.lookAt(at, at + look)
	Kit.block(parent, "Step", V(11, 0.5, 6), face * CF(0, 0.25, 0), Palette.Cream, { studs = "T", shadow = false })
	-- The frame: an upright ring of bright blocks.
	local ring = Kit.ring(parent, "Frame", 11, 1.7, 1.8, face * CF(0, 6, 0) * CFrame.Angles(math.rad(90), 0, 0), Palette.Rainbow, 18, { shine = 0.05 })
	for _, p in ring do
		p:SetAttribute("PortalFrame", k)
	end
	for n, size in { 9.6, 7, 4.4, 2 } do
		local disc = Kit.cylinder(parent, "Swirl", size, 0.3 + n * 0.06, face * CF(0, 6, 0) * CFrame.Angles(math.rad(90), 0, 0), shade(if n % 2 == 1 then Palette.Purple else Palette.Sky, n * 0.12), { material = Neon, fade = 0.2, shadow = false })
		disc:SetAttribute("Portal", k)
	end
end

local function station(parent: Instance, k: number, at: Vector3)
	local cf = CF(at)
	Kit.cylinder(parent, "StationBase", 11, 0.5, cf * CF(0, 0.15, 0), Palette.Cream, { shadow = false })
	Kit.ring(parent, "StationRing", 10, 0.7, 0.5, cf * CF(0, 0.35, 0), { Palette.Orange, Palette.Yellow }, 16, { material = Neon, shadow = false })
	local orb = Kit.ball(parent, "Orb", 2.6, cf * CF(0, 4, 0), Palette.Yellow, { material = Neon, shadow = false })
	orb:SetAttribute("Station", k)
	Kit.light(orb, Palette.Yellow, 2, 16)
end

-- A platform that carries you: moved by physics, so whoever stands on it goes too.
local function mover(parent: Instance, m: typeof(Room.Movers[1]), k: number)
	local size = V(10, 1.4, 10)
	local p = Kit.block(parent, "Mover", size, CF(m.from - V(0, size.Y / 2, 0)), Palette.Rainbow[k * 3 + 3], { studs = "TFKLR", solid = true })
	p.CustomPhysicalProperties = PhysicalProperties.new(10, 0.6, 0)
	local glow = Kit.block(parent, "MoverGlow", V(8, 0.4, 8), CF(m.from - V(0, size.Y + 0.1, 0)), Palette.Yellow, { material = Neon, shadow = false })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = p, glow
	weld.Parent = p
	glow.Massless = true
	local hold = Instance.new("Attachment")
	hold.Parent = p
	local slide = Instance.new("AlignPosition")
	slide.Mode = Enum.PositionAlignmentMode.OneAttachment
	slide.Attachment0 = hold
	slide.MaxForce = math.huge
	slide.MaxVelocity = 60
	slide.Responsiveness = 60
	slide.Position = p.CFrame.Position
	slide.Parent = p
	local level = Instance.new("AlignOrientation")
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = hold
	level.MaxTorque = math.huge
	level.Responsiveness = 200
	level.CFrame = CFrame.new()
	level.Parent = p
	p.Anchored = false
	glow.Anchored = false
	local function own()
		(p :: any):SetNetworkOwner(nil)
	end
	pcall(own)
	local drop = V(0, size.Y / 2, 0)
	RunService.Heartbeat:Connect(function()
		-- (Eases in and out at each end, with a moment's wait for whoever is running for it.)
		local t = (os.clock() / m.time) % 2
		local way = if t < 1 then t else 2 - t
		local eased = math.clamp(way * 1.3 - 0.15, 0, 1)
		slide.Position = m.from:Lerp(m.to, eased * eased * (3 - 2 * eased)) - drop
	end)
end

local function cloud(parent: Instance, at: Vector3, size: number, tint: Color3)
	for _, c in { { 0, 0, 0, 1 }, { 0.7, -0.1, 0.1, 0.7 }, { -0.72, -0.12, -0.1, 0.74 }, { 0.2, 0.26, 0, 0.66 }, { -1.2, -0.2, 0, 0.46 }, { 1.15, -0.2, 0, 0.44 } } do
		Kit.egg(parent, "Cloud", V(c[4] * size * 1.3, c[4] * size * 0.72, c[4] * size), CF(at + V(c[1], c[2], c[3]) * size), tint, { shadow = false })
	end
end

-- What's beyond the walls: clouds below and around, floating toy islands, and one great rainbow.
local function sky(parent: Instance)
	local random = Random.new(11)
	for k = 1, 22 do
		local a = k / 22 * math.pi * 2
		local far = random:NextNumber(170, 330)
		cloud(parent, V(math.cos(a) * far, random:NextNumber(-46, -8), math.sin(a) * far), random:NextNumber(34, 62), shade(Palette.Cloud, random:NextNumber(0, 0.6)))
	end
	for k = 1, 7 do
		local a = k / 7 * math.pi * 2 + 0.35
		local far = 215 + (k % 3) * 34
		local at = V(math.cos(a) * far, 4 + (k * 13) % 34, math.sin(a) * far)
		local colour = Palette.Rainbow[k]
		Kit.block(parent, "Isle", V(38, 5, 34), CF(at) * CFrame.Angles(0, a, 0), GRASS, { studs = "TFKLR", shadow = false })
		Kit.block(parent, "IsleUnder", V(30, 9, 26), CF(at - V(0, 7, 0)) * CFrame.Angles(0, a, 0), shade(colour, 0.2), { studs = "FKLR", shadow = false })
		Kit.block(parent, "IsleUnder", V(18, 8, 14), CF(at - V(0, 15, 0)) * CFrame.Angles(0, a, 0), colour, { studs = "FKLR", shadow = false })
		Kit.cylinder(parent, "Trunk", 3, 12, CF(at + V(6, 8, 0)), rgb(196, 140, 108), { shadow = false })
		Kit.ball(parent, "Crown", 15, CF(at + V(6, 18, 0)), colour, { shadow = false })
		Kit.ball(parent, "Crown", 10, CF(at + V(-6, 6, 4)), shade(colour, 0.2), { shadow = false })
	end
	-- (Seven bands, a hundred and forty studs up, behind the far wall, standing on two clouds.)
	for _, side in { -1, 1 } do
		cloud(parent, V(side * 174, -36, -290), 74, Palette.White)
	end
	local arc = 24
	for band = 1, 7 do
		local r = 210 - band * 9
		for k = 0, arc - 1 do
			local a = math.pi * (k + 0.5) / arc
			local long = math.pi * r / arc * 1.05
			Kit.block(parent, "Rainbow", V(long, 9.1, 3), CF(math.cos(a) * r, math.sin(a) * r * 0.86 - 34, -300) * CFrame.Angles(0, 0, a + math.pi / 2), shade(Palette.Rainbow[({ 1, 2, 3, 4, 6, 7, 8 })[band]], 0.28), { fade = 0.12, shadow = false })
		end
	end
end

local function stand(parent: Instance)
	local s = Room.Stand
	local c = CF(s.x, s.y, s.z)
	Kit.block(parent, "Stand", V(s.w, 4, s.d), c * CF(0, -2, 0), Palette.Lilac, { studs = "FKLR", solid = true })
	for k = 0, 8 do
		Kit.block(parent, "StandTop", V(s.w / 9, 0.3, s.d), c * CF(-s.w / 2 + (k + 0.5) * s.w / 9, 0, 0), shade(Palette.Rainbow[k + 1], 0.35), { studs = "T", solid = true, shadow = false })
	end
	for _, e in { { 0, -s.d / 2, s.w, 0.6 }, { 0, s.d / 2, s.w, 0.6 }, { -s.w / 2, 0, 0.6, s.d }, { s.w / 2, 0, 0.6, s.d } } do
		Kit.block(parent, "Rail", V(e[3], 3, e[4]), c * CF(e[1], 1.6, e[2]), Palette.White, { material = Enum.Material.Glass, fade = 0.6, shadow = false })
		Kit.block(parent, "RailTop", V(e[3] + 0.4, 0.5, e[4] + 0.4), c * CF(e[1], 3.2, e[2]), Palette.Cream, { shadow = false })
		local stop = Kit.block(parent, "RailAir", V(math.max(1, e[3]), 40, math.max(1, e[4])), c * CF(e[1], 20, e[2]), Palette.White, { fade = 1, solid = true, shadow = false })
		stop.CanQuery = false
	end
	cloud(parent, V(s.x, s.y - 24, s.z), 40, Palette.White)
	local spawn_ = Instance.new("SpawnLocation")
	spawn_.Name = "StandSpawn"
	spawn_.Anchored = true
	spawn_.Neutral = true
	spawn_.Size = V(s.w - 24, 0.2, 10)
	spawn_.CFrame = c * CF(0, 0.2, 2)
	spawn_.Transparency = 1
	spawn_.CanCollide = false
	spawn_.Duration = 0
	spawn_.Parent = parent
end

function Arena.build(parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	floor(folder)
	walls(folder)
	local sweet = { Palette.Pink, Palette.Orange, Palette.Yellow, Palette.Mint, Palette.Sky, Palette.Purple }
	for _, b in Room.Blocks do
		if b.look == "middle" then
			deck(folder, b, Palette.Cream, shade(Palette.Purple, 0.35), Palette.Rainbow)
		elseif b.look == "crown" then
			deck(folder, b, shade(Palette.Pink, 0.3), Palette.Pink, { Palette.Gold, Palette.Yellow }, 6)
		elseif b.look == "garden" then
			deck(folder, b, GRASS, rgb(214, 160, 122), { shade(GRASS, 0.2), LEAF })
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2 + 0.5
				flower(folder, V(b.x + math.cos(a) * 13, b.h, b.z + math.sin(a) * 13), Palette.Rainbow[k + 1], 1.3)
			end
		elseif b.look == "power" then
			deck(folder, b, shade(Palette.Yellow, 0.25), Palette.Orange, { Palette.Orange, Palette.Yellow, Palette.Red })
		elseif b.look == "hedge" then
			hedge(folder, b)
		elseif b.look == "tree" then
			tree(folder, b.x, b.z, sweet[(math.floor(math.abs(b.x) + math.abs(b.z))) % #sweet + 1])
		elseif b.look == "hop" then
			local colour = Palette.Rainbow[math.floor(b.h / 2.5) * 2]
			Kit.block(folder, "Hop", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), colour, { studs = "TFKLR", solid = true })
		else
			Kit.block(folder, "Fence", V(b.w, b.h - 0.6, b.d), CF(b.x, (b.h - 0.6) / 2, b.z), hue(b.x, b.z), { studs = "FKLR", solid = true })
			Kit.block(folder, "FenceCap", V(b.w + 0.8, 0.7, b.d + 0.8), CF(b.x, b.h - 0.35, b.z), Palette.Cream, { solid = true, shadow = false })
		end
	end
	for _, r in Room.Ramps do
		ramp(folder, r, if r.base > 0 then { Palette.Gold, shade(Palette.Pink, 0.2) } else Palette.Rainbow)
	end
	secret(folder, 50)
	secret(folder, -50)
	for k, p in Room.Pads do
		pad(folder, k, p)
	end
	for k, p in Room.Portals do
		portal(folder, k, p.at, p.look)
	end
	for k, at in Room.Stations do
		station(folder, k, at)
	end
	for k, m in Room.Movers do
		mover(folder, m, k)
	end
	-- Where the cocoons wait: a little studded stand each.
	for _, at in Room.Spots do
		Kit.cylinder(folder, "Nest", 6, 0.4, CF(at + V(0, 0.2, 0)), Palette.Cream, { shadow = false })
		Kit.ring(folder, "NestRing", 5.2, 0.4, 0.5, CF(at + V(0, 0.3, 0)), Palette.Rainbow, 9, { shadow = false })
	end
	for _, at in Room.Arrivals do
		Kit.cylinder(folder, "Arrival", 7, 0.24, CF(at + V(0, 0.06, 0)), Palette.White, { fade = 0.35, shadow = false })
	end
	for k, f in { { 26, 72 }, { 50, 84 }, { 84, 84 }, { 22, -74 }, { 84, 46 }, { 10, 40 }, { 44, -26 }, { 72, 30 }, { 4, -68 } } do
		flower(folder, V(f[1], 0, f[2]), Palette.Rainbow[k], 1.5)
		flower(folder, V(-f[1], 0, -f[2]), Palette.Rainbow[(k + 4) % 9 + 1], 1.5)
	end
	sky(folder)
	stand(folder)
	folder.Parent = parent
	return folder
end

return Arena
