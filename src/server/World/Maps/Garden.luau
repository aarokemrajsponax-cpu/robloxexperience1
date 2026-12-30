--!strict
-- The Garden: a walled garden in the sky by day. Clipped hedges in flower, white stone and gold, a
-- paved court with water round it, a muddy track in from either end, moss where the stone meets the
-- ground, blossom trees with the sun coming through them, and lanterns along the walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Air = require(script.Parent.Parent.Air)
local Gadgets = require(script.Parent.Parent.Gadgets)
local Scenery = require(script.Parent.Parent.Scenery)

local Garden = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LEAF = shade(Palette.Leaf, 0.05)
local STONE, PALE = Palette.Lilac, Palette.Trim
local GILT: Kit.Look = { shine = 0.12, shadow = false }
local SOFT: Kit.Look = { shadow = false }
-- Bare earth, trodden hard; wet in the ruts; and what grows back over the edges of it.
local EARTH, WET = Color3.fromRGB(122, 94, 66), Color3.fromRGB(88, 66, 48)
local TRACK: Kit.Look = { material = Enum.Material.Ground, solid = true, shadow = false }
local MUD: Kit.Look = { material = Enum.Material.Mud, shine = 0.04, shadow = false }
local TURF: Kit.Look = { material = Enum.Material.Grass, shadow = false }
local MOSS: Kit.Look = { material = Enum.Material.LeafyGrass, shadow = false }

Garden.theme = {
	base = STONE,
	trim = PALE,
	stairs = { shade(Palette.Lilac, 0.12), shade(Palette.Lilac, 0.3) },
	under = Palette.StoneDark,
	mark = Palette.White,
} :: Gadgets.Theme

-- The track in from either end, `s` which one: two ruts, water standing in them, and no straight edge to it. (It's laid flat
-- on the floor, each thing a hair above the last: nobody's feet know it's there.)
local function track(parent: Instance, s: number)
	for _, side in { -1, 1 } do
		-- (Turf creeping in over the earth, and earth trodden out into the turf, all down both sides.)
		for k = 0, 6 do
			local z = s * (43 + k * 6)
			local wave = math.sin(k * 2.3 + side * 1.1 + s) * 0.5 + 0.5
			local turf = k % 2 == 0
			local x = side * (if turf then 8.5 - wave * 0.9 else 7.5 + wave * 1.1)
			local wide = if turf then 3.6 + wave * 1.4 else 3.2 + wave
			Kit.egg(parent, if turf then "Turf" else "Trodden", V(wide, 0.16 + k * 0.012, 7.6 + wave * 2), CF(x, 0, z), if turf then Palette.Grass else EARTH, if turf then TURF else { material = Enum.Material.Ground, shadow = false })
		end
		for k = 0, 2 do
			Kit.egg(parent, "Rut", V(1.5, 0.1, 17.5), CF(side * (2.6 + math.sin(k * 1.9 + s) * 0.35), 0, s * (49 + k * 15)) * A(0, math.sin(k * 2.7 + side) * 0.04, 0), WET, MUD)
		end
		for k = 0, 2 do
			Kit.egg(parent, "Moss", V(1.5 + k * 0.3, 0.7 + (k % 2) * 0.35, 1.3), CF(side * (8.6 + (k % 2) * 0.7), 0.05, s * (50 + k * 14.5 + side * 2)) * A(0, k * 1.7, 0), shade(LEAF, 0.06 + k * 0.05), MOSS)
		end
	end
	for k = 0, 1 do
		Kit.egg(parent, "Puddle", V(1.3 - k * 0.2, 0.15, 6.4 - k * 2), CF((k * 2 - 1) * 2.6, 0, s * (72 - k * 21)) * A(0, 0.05, 0), Color3.fromRGB(104, 108, 112), { shine = 0.28, shadow = false })
	end
end

-- Moss, grown up where stone stands in the ground: `along` the foot of it, `out` away from it.
local function mossy(parent: Instance, at: Vector3, along: Vector3, out: Vector3, k: number)
	local c = CFrame.fromMatrix(at, along, V(0, 1, 0))
	Kit.egg(parent, "Moss", V(4.6 + k % 3 * 0.8, 1.5, 1.5), c + out * 0.2, shade(LEAF, 0.02 + k % 3 * 0.04), MOSS)
	Kit.egg(parent, "Moss", V(2.4, 0.8, 1.7), (c + out * 0.55) * CF(if k % 2 == 0 then 2.6 else -2.6, 0, 0), shade(LEAF, 0.14), MOSS)
end

-- Up against the sides of every stair, and on the shady corners of the raised floors.
local function moss(parent: Instance)
	for k, r in Room.Ramps do
		if r.base == 0 then
			local lies = r.up == "+x" or r.up == "-x"
			local along = if lies then V(1, 0, 0) else V(0, 0, 1)
			local across = if lies then V(0, 0, 1) else V(1, 0, 0)
			local up = if string.sub(r.up, 1, 1) == "+" then 1 else -1
			local long, wide = if lies then r.w else r.d, if lies then r.d else r.w
			for _, s in { -1, 1 } do
				local at = V(r.x, 0, r.z) + across * (s * (wide / 2 + 0.3)) + along * (up * long * (if (k + s) % 4 < 2 then 0.12 else -0.16))
				if Room.ground(at.X + across.X * s * 2, at.Z + across.Z * s * 2) < 0.5 then
					mossy(parent, at, along, across * s, k + s)
				end
			end
		end
	end
	for k, b in Room.Blocks do
		if b.look == "middle" or b.look == "garden" or b.look == "power" then
			local x, z = if b.x == 0 then 1 else -math.sign(b.x), if b.z == 0 then 1 else -math.sign(b.z)
			-- (The one in the middle's own twin is itself: both its corners.)
			for s = if b.x == 0 then -1 else 1, 1, 2 do
				mossy(parent, V(b.x + s * x * (b.w / 2 - 3), 0, b.z + s * z * (b.d / 2 + 0.6)), V(1, 0, 0), V(0, 0, s * z), k)
				mossy(parent, V(b.x + s * x * (b.w / 2 + 0.6), 0, b.z + s * z * (b.d / 2 - 3)), V(0, 0, 1), V(s * x, 0, 0), k + 1)
			end
		end
	end
end

-- The sun, low in the afternoon, coming down through the trees; and mist lying over the grass.
local function air(parent: Instance)
	for k, b in Room.Blocks do
		if b.look == "tree" then
			local foot = V(b.x + 5, 0.4, b.z - 4)
			Air.ray(parent, foot + V(-15, 25, 9), foot, 9, Color3.fromRGB(255, 232, 184), 0.84)
			if k % 2 == 0 then
				foot += V(5, 0, 4)
				Air.ray(parent, foot + V(-14, 23, 9), foot, 5.5, Color3.fromRGB(255, 232, 184), 0.88)
			end
		end
	end
	Air.drift(parent, "Mist", V(0, 1.4, 0), V(Room.SIZE - 16, 1.4, Room.SIZE - 16), Color3.fromRGB(226, 230, 232))
end

-- Long mown stripes, a paved court round the middle, a track in from either end, and paved ways off it
-- to the high gardens, the power corners and wherever a cocoon waits.
local function floor(parent: Instance)
	local S = Room.SIZE
	local solid = Kit.block(parent, "Ground", V(S + 8, 4, S + 8), CF(0, -2.05, 0), Palette.Earth, { solid = true })
	solid.CastShadow = false
	local T = 16
	local n = S / T
	local mid = (n - 1) / 2
	local COURT = 40
	local function slab(x: number, z: number, w: number, d: number, colour: Color3)
		Kit.block(parent, "Tile", V(w, 1, d), CF(x, -0.5, z), colour, { studs = "T", solid = true, shadow = false })
	end
	for i = 0, n - 1 do
		local x = -S / 2 + T / 2 + i * T
		local far = math.abs(i - mid)
		local colour = if i % 2 == 0 then Palette.Grass else Palette.GrassLight
		if far > 2 then
			slab(x, 0, T, S, colour)
		else
			for _, s in { -1, 1 } do
				if far == 0 then
					Kit.block(parent, "Track", V(T, 1, S / 2 - COURT), CF(x, -0.5, s * (S / 2 + COURT) / 2), EARTH, TRACK)
				else
					slab(x, s * (S / 2 + COURT) / 2, T, S / 2 - COURT, colour)
				end
			end
			for k = -2, 2 do
				slab(x, k * T, T, T, if (i + k) % 2 == 0 then Palette.Path else Palette.PathLight)
			end
		end
	end
	-- (Flat things laid on it, each in its own layer: kerbs under paving, paving under water.)
	local function strip(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Kerb", V(w, 0.24, d), CF(x, 0.02, z), PALE, { shadow = false })
	end
	local function water(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Channel", V(w + 0.8, 0.14, d + 0.8), CF(x, 0.02, z), PALE, { shadow = false })
		Kit.block(parent, "Water", V(w, 0.18, d), CF(x, 0.04, z), Palette.Water, { shine = 0.12, shadow = false })
	end
	local function paving(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Kerb", V(w + 1.6, 0.16, d + 1.6), CF(x, 0, z), PALE, { shadow = false })
		Kit.block(parent, "Paving", V(w, 0.3, d), CF(x, 0, z), Palette.Path, { studs = "T", shadow = false })
	end
	-- (A round of paving, with a gold line in it: a cocoon waits here.)
	local function round(x: number, z: number, across: number)
		Kit.cylinder(parent, "Round", across, 0.2, CF(x, 0.02, z), PALE, { shadow = false })
		Kit.cylinder(parent, "Round", across - 1.4, 0.26, CF(x, 0.04, z), Palette.Path, { shadow = false })
		Kit.cylinder(parent, "RoundLine", across - 3, 0.26, CF(x, 0.06, z), Palette.Gold, { shadow = false })
		Kit.cylinder(parent, "Round", across - 3.6, 0.26, CF(x, 0.08, z), Palette.PathLight, { shadow = false })
	end
	for _, s in { -1, 1 } do
		strip(s * 40, 0, 1, 80)
		for _, t in { -1, 1 } do
			strip(t * 24, s * 40, 33, 1)
			water(t * 36, s * 23, 2, 26)
			water(t * 24.5, s * 37, 21, 2)
		end
		track(parent, s)
		-- Up to the high garden, and to the power corner.
		paving(-s * 14, s * 66, 11, 11)
		paving(s * 48, s * 33.5, 15, 7)
		paving(s * 62, s * 29.6, 12, 4.6)
		round(s * 16.4, s * 56, 17)
		round(s * 68, -s * 14, 13)
		for k = 0, 2 do
			Kit.cylinder(parent, "Stone", 2.8, 0.16, CF(s * (74.4 + k * 1.6), 0.02, -s * (7.6 - k * 3.4)), PALE, { shadow = false })
		end
	end
	-- A border of flowers all along the foot of the walls.
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 + 1.5
		for _, s in { -1, 1 } do
			-- (Open in the middle, where the portals are and the path comes in.)
			local long = S / 2 - 12
			local x = s * (12 + long / 2)
			Kit.block(parent, "BorderKerb", V(long + 0.4, 0.5, 3.5), turn * CF(x, 0.25, z), PALE, SOFT)
			Kit.block(parent, "Border", V(long, 0.9, 3), turn * CF(x, 0.45, z), shade(LEAF, 0.05), SOFT)
			local small = Scenery.small(parent, (turn * CF(x, 1, z)).Position, 100)
			for k = 0, 8 do
				local at = turn * CF(s * (16 + k * 7.9), 0.9, z + ((k % 2) - 0.5) * 0.6)
				if k % 2 == 0 then
					local m = (k / 2 * 5 + side) % 4
					Scenery.flower(small, at * CF(0, 0.6, 0) * A(0.35, k, 0), 2.1, if m == 0 then Palette.Violet elseif m == 2 then Palette.Gold elseif m == 1 then Palette.Blossom else Palette.White, if m == 2 then Palette.Orange else nil)
				else
					Kit.egg(small, "Leaves", V(5.4, 2.2, 2.8), at, shade(LEAF, 0.1 + (k % 4) * 0.04), SOFT)
				end
			end
		end
	end
end

-- White stone with piers, a hedge in flower behind it, and a lantern on every other pier. Above it,
-- nothing you can see, so nobody falls out.
local function walls(parent: Instance)
	local S = Room.SIZE
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 - 1.5
		Kit.block(parent, "Wall", V(S + 6, 5.4, 3), turn * CF(0, 2.7, z), STONE, { solid = true })
		Kit.block(parent, "Foot", V(S + 6, 1.2, 3.6), turn * CF(0, 0.5, z), Palette.StoneDark, { shadow = false })
		Kit.block(parent, "Cap", V(S + 6, 0.8, 4), turn * CF(0, 5.8, z), PALE, { solid = true, shadow = false })
		Kit.block(parent, "CapLine", V(S + 6, 0.35, 3.5), turn * CF(0, 5.2, z), Palette.Gold, GILT)
		Kit.block(parent, "Hedge", V(S + 10, 8, 4), turn * CF(0, 4.1, z - 3.6), LEAF, SOFT)
		Kit.cylinder(parent, "HedgeTop", 4.8, S + 10, turn * CF(0, 8.2, z - 3.6) * A(0, 0, math.rad(90)), shade(LEAF, 0.1), SOFT)
		local halves = {}
		for _, h in { -1, 1 } do
			halves[h] = Scenery.small(parent, (turn * CF(h * S / 4, 5, z)).Position, 110)
		end
		for k = 0, 5 do
			local x = -S / 2 + 8 + k * 32
			local small = halves[if k < 3 then -1 else 1]
			Kit.block(parent, "Pier", V(3.4, 7.4, 4.2), turn * CF(x, 3.7, z), PALE, SOFT)
			Kit.block(small, "PierBand", V(3.7, 0.4, 4.5), turn * CF(x, 6.4, z), Palette.Gold, GILT)
			Kit.block(parent, "PierCap", V(4.2, 0.7, 5), turn * CF(x, 7.6, z), Palette.Slate, SOFT)
			Kit.block(parent, "Lantern", V(1.5, 1.9, 1.5), turn * CF(x, 8.9, z), Palette.Warm, { material = Neon, shadow = false })
			Kit.block(parent, "LanternCap", V(2.4, 0.4, 2.4), turn * CF(x, 10, z), Palette.Slate, SOFT)
			Kit.block(parent, "LanternCap", V(1.4, 0.5, 1.4), turn * CF(x, 10.4, z), Palette.Slate, SOFT)
			Kit.ball(small, "LanternTip", 0.8, turn * CF(x, 10.9, z), Palette.Gold, GILT)
			if k < 5 then
				-- Between the piers: a sunk panel in the wall, and heads of leaves and flowers along the hedge.
				Kit.block(small, "WallPanel", V(22, 2.6, 0.4), turn * CF(x + 16, 3, z + 1.45), shade(STONE, -0.12), SOFT)
				for m = 1, 4 do
					if m % 2 == 1 then
						Kit.egg(parent, "HedgeTop", V(9, 4.6, 5.4), turn * CF(x + m * 6.4 - 1, 9, z - 3.4), shade(LEAF, 0.06 + ((k + m) % 3) * 0.05), SOFT)
					end
					Kit.ball(small, "Flower", 1.3, turn * CF(x + m * 6.4, 7.9 + ((k + m) % 2) * 0.9, z - 1.4), if (k + m) % 3 == 0 then Palette.Blossom else Palette.White, SOFT)
				end
			end
		end
		local air = Kit.block(parent, "Air", V(S + 6, Room.WALL, 3), turn * CF(0, Room.WALL / 2, z), Palette.White, { fade = 1, solid = true, shadow = false })
		air.CanQuery = false
		-- A tower at each corner, with a slate roof and a banner.
		-- (Pink over the high gardens, gold over the power corners: which way you're facing, at a glance.)
		local corner = turn * CF(z, 0, z)
		local flag = if side % 2 == 1 then Palette.Blossom else Palette.Yellow
		Kit.octagon(parent, "Tower", 10, 17, corner * CF(0, 8.5, 0), PALE, { solid = true })
		Kit.octagon(parent, "TowerBand", 10.8, 1.2, corner * CF(0, 7.4, 0), Palette.Gold, { shadow = false })
		Kit.octagon(parent, "TowerLip", 12, 1, corner * CF(0, 17.4, 0), Palette.Gold, { shadow = false })
		for r = 0, 2 do
			Kit.octagon(parent, "Roof", 11.6 - r * 3.9, 3.4, corner * CF(0, 19.4 + r * 3.2, 0), if r % 2 == 0 then Palette.Slate else Palette.SlateLight, { shadow = false })
		end
		Kit.cylinder(parent, "Pole", 0.4, 7, corner * CF(0, 31, 0), Palette.Gold, { shadow = false })
		Kit.block(parent, "Flag", V(6, 3, 0.25), corner * CF(3.2, 32.4, 0), flag, { shadow = false })
		Kit.ball(parent, "PoleTip", 1.2, corner * CF(0, 34.8, 0), Palette.Gold, GILT)
		local cloth = corner * A(0, math.rad(-135), 0) * CF(0, 11.6, -5.5)
		Kit.block(parent, "BannerRod", V(4.8, 0.4, 0.5), cloth * CF(0, 4, 0), Palette.Gold, GILT)
		Kit.block(parent, "Banner", V(3.4, 7, 0.3), cloth * CF(0, 0.5, 0), flag, SOFT)
		for _, e in { -1, 1 } do
			Kit.wedge(parent, "Banner", V(0.3, 1.6, 1.7), cloth * CF(e * 0.85, -3.8, 0) * A(0, math.rad(e * 90), math.rad(180)), flag, SOFT)
		end
		for _, t in { 0, math.pi / 2 } do
			Scenery.window(parent, corner * A(0, t + math.pi, 0) * CF(0, 9.4, -5), 2.4, 5.4)
		end
	end
end

-- A raised floor: a stone body with piers and sunk panels, a lip round the top, and what it's topped with.
local function deck(parent: Instance, b: Room.Block, top: Color3, side: Color3, lip: Color3, base: number?, panel: Color3?, pier: Color3?)
	local from = base or 0
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	local high = b.h - from
	Kit.block(parent, "Deck", V(b.w, high, b.d), CF(b.x, (b.h + from) / 2, b.z), side, { solid = true })
	Kit.block(parent, "Top", V(b.w - 2, 0.3, b.d - 2), CF(b.x, b.h - 0.1, b.z), top, { studs = "T", solid = true, shadow = false })
	for _, s in { -1, 1 } do
		Kit.block(parent, "Lip", V(b.w + 0.6, 0.9, 1.3), CF(b.x, b.h - 0.38, b.z + s * (b.d / 2 - 0.4)), lip, { solid = true, shadow = false })
		Kit.block(parent, "Lip", V(1.3, 0.9, b.d + 0.6), CF(b.x + s * (b.w / 2 - 0.4), b.h - 0.38, b.z), lip, { solid = true, shadow = false })
	end
	-- (Piers and panels, on each side.)
	for turn = 0, 3 do
		local c = CF(b.x, from, b.z) * A(0, turn * math.pi / 2, 0)
		local wide, deep = if turn % 2 == 0 then b.w else b.d, if turn % 2 == 0 then b.d else b.w
		local n = math.max(2, math.floor(wide / 8 + 0.5))
		for k = 0, n do
			Kit.block(parent, "Pier", V(1.4, high - 0.8, 0.8), c * CF(-wide / 2 + 0.7 + k * (wide - 1.4) / n, (high - 0.8) / 2, -deep / 2 - 0.1), pier or lip, { shadow = false })
		end
		Kit.block(parent, "Foot", V(wide + 0.8, 0.9, 1), c * CF(0, 0.45, -deep / 2 - 0.1), Palette.StoneDark, { shadow = false })
		if panel then
			for k = 1, n do
				local at = c * CF(-wide / 2 + 0.7 + (k - 0.5) * (wide - 1.4) / n, high * 0.48, -deep / 2 - 0.1)
				local w = (wide - 1.4) / n - 2.2
				Kit.block(parent, "Panel", V(w, high * 0.46, 0.3), at, panel, SOFT)
				Kit.block(small, "Panel", V(w - 1, high * 0.46 - 1, 0.4), at, shade(panel, 0.14), SOFT)
			end
		end
	end
end

-- A row of leaves standing out from the face of a hedge, close enough to run into each other, and set
-- half a step along from the row below.
local function leafy(parent: Instance, at: CFrame, long: number, n: number, row: number)
	local step = long / n
	for k = 1, n do
		local x = (k - (n + 1) / 2) * step + (if row % 2 == 0 then -0.1 else 0.1) * step
		Kit.egg(parent, "Leaves", V(step * 1.3, 5.4 + (k + row) % 2 * 0.5, 2.4), at * CF(x, ((k * 3 + row) % 3 - 1) * 0.3, 0), shade(LEAF, ((k * 3 + row * 2) % 5) * 0.03), SOFT)
	end
end

local function hedge(parent: Instance, b: Room.Block)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	Kit.block(parent, "HedgeFoot", V(b.w + 0.8, 1.6, b.d + 0.8), CF(b.x, 0.8, b.z), PALE, SOFT)
	Kit.block(parent, "HedgeLine", V(b.w + 1, 0.3, b.d + 1), CF(b.x, 1.5, b.z), Palette.Gold, GILT)
	Kit.block(parent, "Hedge", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), LEAF, { solid = true })
	Kit.block(parent, "HedgeTop", V(b.w, 1.4, b.d), CF(b.x, b.h + 0.3, b.z), shade(LEAF, 0.12), { solid = true, shadow = false })
	-- (Its top edge is rounded, and all down its sides the leaves stand out in heads.)
	for _, s in { -1, 1 } do
		Kit.cylinder(parent, "HedgeTop", 2.2, b.d + 1, CF(b.x + s * b.w / 2, b.h, b.z) * A(math.rad(90), 0, 0), shade(LEAF, 0.14), SOFT)
		Kit.cylinder(parent, "HedgeTop", 2.2, b.w + 1, CF(b.x, b.h, b.z + s * b.d / 2) * A(0, 0, math.rad(90)), shade(LEAF, 0.14), SOFT)
		for row = 0, 2 do
			local y = 3.9 + row * 3.9
			leafy(parent, CF(b.x + s * b.w / 2, y, b.z) * A(0, math.rad(90), 0), b.d, 4, row)
			leafy(parent, CF(b.x, y, b.z + s * b.d / 2), b.w, 2, row)
		end
		for k = 0, 4 do
			local z = b.z - b.d / 2 + 1.8 + k * (b.d - 3.6) / 4
			Kit.ball(small, "Flower", 1.2 + (k % 2) * 0.3, CF(b.x + s * (b.w / 2 + 1.1), 3.4 + (k * 5) % 9, z), if k % 3 == 0 then Palette.Blossom else Palette.White, SOFT)
		end
	end
	for k = 0, 4 do
		local z = b.z - b.d / 2 + 2.4 + k * (b.d - 4.8) / 4
		Kit.ball(parent, "Topiary", if k % 2 == 0 then 5.4 else 3.8, CF(b.x, b.h + 2, z), shade(LEAF, if k % 2 == 0 then 0.18 else 0.08), SOFT)
	end
end

-- The secret way through: it looks like more hedge, and you can walk right in.
local function secret(parent: Instance, x: number)
	for _, s in { -1, 1 } do
		Kit.block(parent, "Secret", V(0.8, 14, 8), CF(x + s * 5.6, 7, 0), shade(LEAF, 0.05), SOFT)
		for row = 0, 2 do
			leafy(parent, CF(x + s * 5.8, 3.9 + row * 3.9, 0) * A(0, math.rad(90), 0), 8, 1, row)
		end
	end
	Kit.block(parent, "SecretTop", V(13, 1.6, 9), CF(x, 14.4, 0), shade(LEAF, 0.12), { solid = true, shadow = false })
	Kit.block(parent, "SecretRoof", V(10.4, 5, 8), CF(x, 11.5, 0), LEAF, { solid = true, shadow = false })
	-- (The hint: a few fallen petals at either end, and a lantern inside.)
	for _, s in { -1, 1 } do
		for k = -1, 1 do
			Kit.egg(parent, "Petal", V(0.9, 0.12, 0.6), CF(x + s * (7.4 + math.abs(k)), 0.12, k * 1.6) * A(0, k + s, 0), Palette.Blossom, { shadow = false })
		end
	end
	Kit.light(Kit.ball(parent, "Glow", 1.2, CF(x, 8.4, 0), Palette.Yellow, { material = Neon, shadow = false }), Palette.Yellow, 1.5, 14)
end

-- A blossom tree with a round stone seat about its foot.
local function tree(parent: Instance, at: CFrame, size: number, colour: Color3)
	Kit.cylinder(parent, "TreeSeat", 5.6 * size, 1.4, at * CF(0, 0.7, 0), PALE, { shadow = false })
	Kit.cylinder(parent, "TreeSeat", 5.9 * size, 0.3, at * CF(0, 1.3, 0), Palette.Slate, SOFT)
	Kit.cylinder(parent, "TreeSoil", 4.4 * size, 1.5, at * CF(0, 0.75, 0), shade(LEAF, 0.08), SOFT)
	local small = Scenery.small(parent, at.Position, 90)
	for k = 1, 4 do
		local a = k * 1.7 + at.Position.X
		Kit.ball(small, "Flower", 0.9, at * CF(math.sin(a) * 1.75 * size, 1.7, math.cos(a) * 1.75 * size), if k % 2 == 0 then Palette.White elseif colour.R > colour.G then Palette.Violet else Palette.Blossom, SOFT)
	end
	Scenery.tree(parent, at, size, colour)
end

local function flowerbed(parent: Instance, at: Vector3, colour: Color3, turn: number)
	local c = CF(at) * A(0, turn, 0)
	local small = Scenery.small(parent, at, 100)
	Kit.block(parent, "Bed", V(7.4, 0.6, 3), c * CF(0, 0.2, 0), PALE, SOFT)
	for k = -1, 1 do
		Kit.egg(parent, "Leaves", V(3, 1.8, 2.7), c * CF(k * 2.1, 0.6, 0), shade(LEAF, 0.08 + (k % 2) * 0.06), SOFT)
	end
	for k = 0, 3 do
		Scenery.flower(small, c * CF(-2.5 + k * 1.66, 1.6, (k % 2) * 0.9 - 0.45) * A((k % 2 - 0.5) * 0.6, k * 2, 0), 1.5, if k % 2 == 0 then colour else Palette.White, if colour == Palette.Yellow then Palette.Orange else nil)
	end
end

-- Over the middle, for all to see: a great gold crown, turning.
local function crown(parent: Instance)
	local middle = V(0, 34, 0)
	local function turns(p: BasePart)
		p:SetAttribute("Spin", 0.35)
		p:SetAttribute("Pivot", middle)
	end
	for n, y in { -1.6, 1 } do
		for _, p in Kit.ring(parent, "GreatCrown", 13, 0.9, if n == 1 then 1.6 else 0.5, CF(middle + V(0, y, 0)), { if n == 1 then Palette.Gold else shade(Palette.Gold, 0.25) }, 18, GILT) do
			turns(p)
		end
	end
	for k = 0, 5 do
		local c = CF(middle) * A(0, k * math.pi / 3, 0) * CF(0, 0, 6.5)
		turns(Kit.block(parent, "GreatCrown", V(2.9, 2.9, 0.8), c * CF(0, 1.2, 0) * A(0, 0, math.rad(45)), Palette.Gold, { shine = 0.12, shadow = false }))
		turns(Kit.ball(parent, "CrownGem", 1.2, c * CF(0, -1.6, 0.5), if k % 2 == 0 then Palette.Violet else Palette.Glow, { material = Neon, shadow = false }))
		turns(Kit.ball(parent, "CrownGem", 1.5, c * CF(0, 4, 0), Palette.Warm, { material = Neon, shadow = false }))
	end
end

-- A palace on an island of its own, straight ahead from where people come in and watch.
local function palace(parent: Instance, c: CFrame)
	local soft: Kit.Look = { shadow = false }
	local lit: Kit.Look = { material = Neon, shadow = false }
	Kit.cylinder(parent, "Isle", 104, 5, c, Palette.Grass, soft)
	Kit.cylinder(parent, "IsleUnder", 84, 14, c * CF(0, -9, 0), Palette.Stone, soft)
	Kit.cylinder(parent, "IsleUnder", 50, 18, c * CF(4, -24, 0), Palette.StoneDark, soft)
	Kit.block(parent, "Fall", V(9, 46, 1.4), c * CF(-26, -20, 45.4), shade(Palette.Water, 0.5), { material = Neon, fade = 0.2, shadow = false })
	local function tower(x: number, z: number, across: number, high: number, cap: Color3)
		local at = c * CF(x, 2, z)
		Kit.cylinder(parent, "Keep", across, high, at * CF(0, high / 2, 0), PALE, soft)
		Kit.cylinder(parent, "KeepBand", across + 1.6, 1.6, at * CF(0, high, 0), Palette.Gold, soft)
		for r = 0, 2 do
			Kit.cylinder(parent, "Roof", (across + 1) * (1 - r * 0.3), across * 0.34, at * CF(0, high + 0.8 + across * (0.17 + r * 0.34), 0), if r % 2 == 0 then cap else shade(cap, 0.16), soft)
		end
		Kit.ball(parent, "Finial", across * 0.24, at * CF(0, high + 0.8 + across * 1.1, 0), Palette.Gold, soft)
		Kit.block(parent, "Window", V(across * 0.22, high * 0.2, 1), at * CF(0, high * 0.7, across / 2), Palette.Warm, lit)
	end
	Kit.block(parent, "Hall", V(62, 20, 22), c * CF(0, 12, -4), PALE, soft)
	Kit.block(parent, "HallBand", V(64, 1.6, 24), c * CF(0, 22.4, -4), Palette.Gold, soft)
	Kit.block(parent, "HallRoof", V(56, 5, 17), c * CF(0, 25.6, -4), Palette.Slate, soft)
	Kit.block(parent, "HallFoot", V(66, 3, 26), c * CF(0, 3.6, -4), STONE, soft)
	for x = -2, 2 do
		if x ~= 0 then
			Kit.block(parent, "Window", V(3.6, 10, 1), c * CF(x * 11, 13, 7.2), Palette.Warm, lit)
		end
	end
	Kit.block(parent, "Door", V(9, 12, 1), c * CF(0, 8, 13), Palette.Violet, lit)
	tower(0, 4, 17, 44, Palette.Slate)
	tower(-33, -2, 13, 30, Palette.Slate)
	tower(33, -2, 13, 30, Palette.Slate)
	tower(-15, -12, 10, 40, Palette.Violet)
	tower(15, -12, 10, 40, Palette.Violet)
end

-- Beyond the walls: a ledge of blossom and green, cloud below and all round, and floating islands with trees and small towers.
local function sky(parent: Instance)
	local S = Room.SIZE
	for side = 0, 3 do
		-- (side 2 is where people watch from: kept low there.)
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 - 15
		Kit.block(parent, "Ledge", V(S + 44, 3, 22), turn * CF(if side % 2 == 0 then 0 else 0, -2 - side * 0.05, z), Palette.GrassLight, { shadow = false })
		Kit.block(parent, "LedgeUnder", V(S + 30, 14, 20), turn * CF(0, -10.4 - side * 0.05, z + 2), Palette.StoneDark, { shadow = false })
		for k = -3, 3 do
			local x = k * 27 + (side % 2) * 6
			if side ~= 2 or math.abs(x) > 52 then
				Scenery.sapling(parent, turn * CF(x, -0.6, z - (k % 2) * 5 + 1) * A(0, k + side, 0), 1.7 + (k * k % 3) * 0.24, if (k + side) % 3 == 0 then Palette.Blossom else shade(LEAF, 0.05))
			end
		end
	end
	palace(parent, CF(0, 6, -262))
	local random = Random.new(11)
	for k = 1, 18 do
		local a = k / 18 * math.pi * 2
		local far = random:NextNumber(170, 330)
		Scenery.cloud(parent, V(math.cos(a) * far, random:NextNumber(-46, -8), math.sin(a) * far), random:NextNumber(32, 56), shade(Palette.Cloud, 0.7))
	end
	for k = 1, 6 do
		if k == 4 then
			continue -- (the palace is that way)
		end
		local a = k / 6 * math.pi * 2 + 0.35
		local far = 215 + (k % 3) * 34
		local at = V(math.cos(a) * far, 4 + (k * 13) % 34, math.sin(a) * far)
		local c = CF(at) * A(0, a, 0)
		Kit.cylinder(parent, "Isle", 42, 4, c, Palette.Grass, { shadow = false })
		Kit.cylinder(parent, "IsleUnder", 32, 8, c * CF(0, -6, 0), Palette.Stone, { shadow = false })
		Kit.cylinder(parent, "IsleUnder", 18, 9, c * CF(2, -14, 0), Palette.StoneDark, { shadow = false })
		if k % 2 == 0 then
			Kit.cylinder(parent, "Keep", 12, 26, c * CF(4, 15, 0), PALE, { shadow = false })
			for r = 0, 2 do
				Kit.cylinder(parent, "Roof", 15 - r * 5, 5, c * CF(4, 30.4 + r * 4.8, 0), if r % 2 == 0 then Palette.Slate else Palette.SlateLight, { shadow = false })
			end
			Kit.block(parent, "Window", V(1, 7, 3), c * CF(-2.2, 18, 0), Palette.Warm, { material = Neon, shadow = false })
		else
			Scenery.tree(parent, c * CF(6, 2, 0), 2.4, Palette.Blossom, false)
		end
		Scenery.sapling(parent, c * CF(-9, 2, 7), 1.6, LEAF)
	end
end

function Garden.build(folder: Instance)
	floor(folder)
	walls(folder)
	for _, b in Room.Blocks do
		if b.look == "middle" then
			deck(folder, b, Palette.PathLight, STONE, PALE, 0, Palette.Slate)
			-- (A lantern on each corner.)
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					local post = CF(x * (b.w / 2 - 0.7), b.h, z * (b.d / 2 - 0.7))
					Kit.block(folder, "Post", V(1.4, 3.4, 1.4), post * CF(0, 1.7, 0), PALE, SOFT)
					Kit.block(folder, "PostBand", V(1.6, 0.4, 1.6), post * CF(0, 2.7, 0), Palette.Gold, GILT)
					Scenery.lantern(folder, post * CF(0, 3.4, 0), 1.15)
					Scenery.ivy(folder, CF(x * (b.w / 2 - 5.6), b.h - 0.1, z * (b.d / 2 + 0.2)), 8, 0.9)
				end
			end
		elseif b.look == "crown" then
			deck(folder, b, Palette.Slate, STONE, Palette.Gold, 6, Palette.Deep, PALE)
			-- (The game's mark, on each open side of it.)
			for _, s in { 0, math.pi } do
				Scenery.crown(folder, CF(0, 9.2, 0) * A(0, s, 0) * CF(0, 0, -8.5), 4.4, true)
			end
		elseif b.look == "garden" then
			deck(folder, b, Palette.GrassLight, STONE, PALE, 0, shade(STONE, -0.16))
			local out = V(math.sign(b.x), 0, math.sign(b.z))
			tree(folder, CF(b.x + out.X * 12.6, b.h - 0.6, b.z + out.Z * 12.6), 1.05, Palette.Blossom)
			-- (Green spilling down the two open faces of it.)
			Scenery.ivy(folder, CF(b.x - out.X * 9, b.h, b.z - out.Z * (b.d / 2 + 0.2)), 11, 1.15)
			Scenery.ivy(folder, CF(b.x - out.X * (b.w / 2 + 0.2), b.h, b.z + out.Z * 9) * A(0, math.rad(90), 0), 11, 1.15)
			for k, f in { { -1, 1 }, { 1, -1 } } do
				flowerbed(folder, V(b.x + f[1] * out.X * 11, b.h, b.z + f[2] * out.Z * 13.2), if k == 1 then Palette.Blossom else Palette.Yellow, 0)
			end
		elseif b.look == "power" then
			deck(folder, b, Palette.FloorLight, STONE, Palette.Gold, 0, Palette.Slate, PALE)
		elseif b.look == "hedge" then
			hedge(folder, b)
		elseif b.look == "tree" then
			tree(folder, CF(b.x, 0, b.z) * A(0, b.x + b.z, 0), 1.35, if (math.abs(b.x) + math.abs(b.z)) % 3 == 0 then Palette.Blossom else shade(LEAF, 0.06))
		elseif b.look == "hop" then
			Kit.block(folder, "Hop", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), STONE, { solid = true })
			Kit.block(folder, "HopTop", V(b.w + 0.5, 0.5, b.d + 0.5), CF(b.x, b.h - 0.2, b.z), PALE, { studs = "T", solid = true, shadow = false })
			Kit.block(folder, "HopBand", V(b.w + 0.2, 0.5, b.d + 0.2), CF(b.x, b.h * 0.5, b.z), Palette.Gold, { shadow = false })
		else
			-- A low wall with flowers along the top.
			Kit.block(folder, "Fence", V(b.w, b.h - 0.6, b.d), CF(b.x, (b.h - 0.6) / 2, b.z), STONE, { solid = true })
			Kit.block(folder, "FenceCap", V(b.w + 0.6, 0.6, b.d + 0.6), CF(b.x, b.h - 0.3, b.z), PALE, { solid = true, shadow = false })
			Kit.block(folder, "FenceLine", V(b.w + 0.2, 0.35, b.d + 0.2), CF(b.x, b.h - 0.8, b.z), Palette.Gold, GILT)
			local long, n = math.max(b.w, b.d), 5
			local row = CF(b.x, b.h, b.z) * A(0, if b.w >= b.d then 0 else math.rad(90), 0)
			local small = Scenery.small(folder, row.Position, 100)
			for _, side in { -1, 1 } do
				for k = 0, 1 do
					Kit.block(small, "FencePanel", V(long / 2 - 1.6, 1.5, 0.3), row * CF((k - 0.5) * long / 2, -2, side * (math.min(b.w, b.d) / 2 + 0.02)), shade(STONE, -0.14), SOFT)
				end
			end
			for k = 0, n - 1 do
				local at = row * CF(-long / 2 + 1.6 + k * (long - 3.2) / (n - 1), 0, 0)
				Kit.egg(folder, "Leaves", V(long / n + 0.8, 1.5, 2.8), at, shade(LEAF, 0.04 + (k % 3) * 0.06), SOFT)
				Scenery.flower(small, at * CF(0, 0.75, (k % 2 - 0.5) * 0.8) * A(0.2, k * 1.4, 0), 1.35, if k % 2 == 0 then Palette.Blossom else Palette.White)
			end
		end
	end
	secret(folder, 50)
	secret(folder, -50)
	moss(folder)
	air(folder)
	crown(folder)
	sky(folder)
end

return Garden
