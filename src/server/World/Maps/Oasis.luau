--!strict
-- The Oasis: a walled market town in the sky at sunset. Warm sandstone and gold, domes of teal tile,
-- palms, striped awnings, and a spring in the middle that runs out in channels to either end.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Air = require(script.Parent.Parent.Air)
local Gadgets = require(script.Parent.Parent.Gadgets)
local Scenery = require(script.Parent.Parent.Scenery)

local Oasis = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local shade = Palette.shade
local Neon = Enum.Material.Neon
local GOLD = Palette.Gold
local FLOOR, FLOOR2 = rgb(184, 134, 90), rgb(193, 144, 99)
local PAVE, PAVE2 = rgb(207, 164, 116), rgb(215, 175, 128)
local BODY, BODY2 = rgb(224, 188, 144), rgb(208, 168, 124)
local PALE = rgb(238, 214, 178)
local DARK, DEEP = rgb(140, 90, 66), rgb(96, 60, 54)
local TEAL, TEAL2 = rgb(30, 132, 140), rgb(52, 160, 164)
local CLAY = rgb(196, 88, 58)
local WATER = rgb(56, 188, 206)
local FROND, FROND2 = rgb(86, 146, 70), rgb(112, 168, 78)
local GILT: Kit.Look = { shine = 0.12, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local LIT: Kit.Look = { material = Neon, shadow = false }
local UP = A(math.rad(90), 0, 0) -- (a cylinder on its side, facing -Z)

Oasis.theme = {
	base = PAVE,
	trim = PALE,
	stairs = { rgb(206, 164, 118), rgb(222, 184, 138) },
	under = DARK,
	mark = Palette.White,
} :: Gadgets.Theme

-- A tile star of eight points, lying flat: two squares, one turned.
local function star(parent: Instance, at: CFrame, size: number, colour: Color3)
	for k = 0, 1 do
		Kit.block(parent, "Inlay", V(size, 0.1, size), at * CF(0, k * 0.012, 0) * A(0, k * math.pi / 4, 0), GOLD, SOFT)
		Kit.block(parent, "Inlay", V(size * 0.84, 0.1, size * 0.84), at * CF(0, 0.03 + k * 0.012, 0) * A(0, k * math.pi / 4, 0), colour, SOFT)
	end
	Kit.cylinder(parent, "Inlay", size * 0.42, 0.1, at * CF(0, 0.06, 0), PALE, SOFT)
end

-- A palm. `at` is the ground; it leans a little, and its leaves hang. (`solid`: one inside the walls. The
-- ones outside are only looked at from a way off, and are made of half as much.)
local function palm(parent: Instance, at: CFrame, high: number, size: number, solid: boolean?)
	local n = if solid then 5 else 2
	local last = at
	for k = 1, n do
		local seg = last * A(0, 0, math.rad(12 / n)) * CF(0, high / n / 2, 0)
		local wide = (2.1 - k * 0.85 / n) * size
		Kit.cylinder(parent, "Trunk", wide, high / n + 0.3, seg, if k % 2 == 0 then rgb(158, 112, 74) else rgb(144, 100, 66), { solid = solid == true, shadow = solid == true and k == 3 })
		if solid then
			Kit.cylinder(parent, "TrunkBand", wide + 0.34, 0.34, seg * CF(0, high / n / 2 - 0.1, 0), rgb(120, 82, 56), SOFT)
		end
		last = seg * CF(0, high / n / 2, 0)
	end
	local lean = last
	local leaves = if solid then 8 else 5
	for k = 0, leaves - 1 do
		local c = lean * A(0, k * math.pi * 2 / leaves + 0.2, 0)
		local colour = if k % 2 == 0 then FROND else FROND2
		-- (Each leaf in two pieces: out and up, then over and down.)
		Kit.egg(parent, "Frond", V(1.7, 0.5, 5) * size, c * CF(0, 0.5 * size, -2 * size) * A(math.rad(18), 0, 0), colour, { shadow = solid == true and k % 2 == 0 })
		Kit.egg(parent, "Frond", V(1.5, 0.45, 4.8) * size, c * CF(0, 0.2 * size, -5.2 * size) * A(math.rad(-34), 0, 0), shade(colour, 0.08), SOFT)
	end
	Kit.ball(parent, "Heart", 1.7 * size, lean * CF(0, 0.4 * size, 0), FROND, SOFT)
	for k = 0, if solid then 2 else -1 do
		Kit.ball(parent, "Date", 0.9 * size, lean * A(0, k * 2.1, 0) * CF(0, -0.5 * size, -0.9 * size), Palette.Orange, SOFT)
	end
end

-- A dome of teal tile on a drum, `at` the middle of its foot; ribbed in gold, where that's said.
local function dome(parent: Instance, at: CFrame, wide: number, ribs: Instance?)
	Kit.cylinder(parent, "Drum", wide * 0.96, wide * 0.24, at * CF(0, wide * 0.12, 0), PALE, SOFT)
	Kit.cylinder(parent, "DrumBand", wide * 1.02, wide * 0.05, at * CF(0, wide * 0.23, 0), GOLD, GILT)
	Kit.egg(parent, "Dome", V(wide, wide * 1.12, wide), at * CF(0, wide * 0.3, 0), TEAL, { shine = 0.06, shadow = false })
	for k = 0, if ribs then 2 else -1 do
		Kit.arch(ribs :: Instance, "Rib", wide * 1.01, wide * 0.028, wide * 0.028, at * CF(0, wide * 0.3, 0) * A(0, k * math.pi / 3, 0), GOLD, 5, GILT)
	end
	Kit.cylinder(parent, "Finial", wide * 0.07, wide * 0.3, at * CF(0, wide * 0.94, 0), GOLD, GILT)
	Kit.ball(parent, "Finial", wide * 0.16, at * CF(0, wide * 0.92, 0), GOLD, GILT)
end

-- An arched opening, facing -Z, `at` the middle of its foot: lit from inside, or dark.
local function arch(parent: Instance, small: Instance, at: CFrame, wide: number, high: number, lit: boolean, frame: Color3?)
	local square = high - wide / 2
	local colour, look = if lit then Palette.Warm else DEEP, if lit then LIT else SOFT
	Kit.block(parent, "ArchFrame", V(wide + 0.9, square, 0.3), at * CF(0, square / 2, 0), frame or PALE, SOFT)
	Kit.cylinder(parent, "ArchFrame", wide + 0.9, 0.3, at * CF(0, square, 0) * UP, frame or PALE, SOFT)
	Kit.block(parent, "Arch", V(wide, square, 0.3), at * CF(0, square / 2, -0.09), colour, look)
	Kit.cylinder(parent, "Arch", wide, 0.3, at * CF(0, square, -0.08) * UP, colour, look)
	if lit then
		-- (A lattice over the light.)
		Kit.block(small, "Lattice", V(0.18, high, 0.26), at * CF(0, high / 2, -0.16), DARK, SOFT)
		Kit.block(small, "Lattice", V(wide, 0.18, 0.26), at * CF(0, square * 0.55, -0.16), DARK, SOFT)
	end
end

-- A hanging lamp of gold and light.
local function lantern(parent: Instance, at: CFrame, size: number): BasePart
	Kit.cylinder(parent, "LanternCap", 1.1 * size, 0.3 * size, at * CF(0, 0.8 * size, 0), GOLD, GILT)
	return Kit.egg(parent, "Lantern", V(1.3, 1.6, 1.3) * size, at, Palette.Warm, LIT)
end

-- A clay pot, for the foot of a wall.
local function pot(parent: Instance, at: CFrame, size: number, colour: Color3, green: boolean?)
	Kit.egg(parent, "Pot", V(1.8, 2, 1.8) * size, at * CF(0, 0.95 * size, 0), colour, SOFT)
	Kit.cylinder(parent, "PotRim", 1.25 * size, 0.35 * size, at * CF(0, 1.95 * size, 0), shade(colour, 0.2), SOFT)
	if green then
		Kit.egg(parent, "Leaves", V(2.3, 1.7, 2.3) * size, at * CF(0, 2.7 * size, 0), FROND2, SOFT)
	end
end

local function floor(parent: Instance)
	local S = Room.SIZE
	local solid = Kit.block(parent, "Ground", V(S + 8, 4, S + 8), CF(0, -2.05, 0), DARK, { solid = true })
	solid.CastShadow = false
	local T = 16
	local n = S / T
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			Kit.block(parent, "Tile", V(T, 1, T), CF(-S / 2 + T / 2 + i * T, -0.5, -S / 2 + T / 2 + k * T), if (i + k) % 2 == 0 then FLOOR else FLOOR2, { studs = "T", solid = true, shadow = false })
		end
	end
	-- (Flat things on the floor lie each in its own layer.)
	local function paving(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Kerb", V(w + 1.6, 0.16, d + 1.6), CF(x, 0, z), PALE, SOFT)
		Kit.block(parent, "Paving", V(w, 0.28, d), CF(x, 0, z), PAVE, { studs = "T", shadow = false })
	end
	local function rug(x: number, z: number, w: number, d: number, colour: Color3)
		Kit.block(parent, "RugEdge", V(w, 0.2, d), CF(x, 0.06, z), GOLD, SOFT)
		Kit.block(parent, "Rug", V(w - 0.8, 0.24, d - 0.8), CF(x, 0.06, z), colour, SOFT)
		local across = w < d
		local long = math.max(w, d)
		for k = -1, 1 do
			local at = CF(x, 0.15, z) * (if across then CF(0, 0, k * long / 3.6) else CF(k * long / 3.6, 0, 0)) * A(0, math.pi / 4, 0)
			Kit.block(parent, "RugMark", V(1.6, 0.1, 1.6), at, GOLD, SOFT)
		end
	end
	local function round(x: number, z: number, across: number)
		Kit.cylinder(parent, "Round", across, 0.2, CF(x, 0.04, z), PALE, SOFT)
		Kit.cylinder(parent, "Round", across - 1.1, 0.26, CF(x, 0.04, z), TEAL, SOFT)
		Kit.cylinder(parent, "Round", across - 2, 0.3, CF(x, 0.04, z), PAVE2, SOFT)
	end
	for _, half in { 0, math.pi } do
		local turn = A(0, half, 0)
		local function at(x: number, z: number): Vector3
			return (turn * CF(x, 0, z)).Position
		end
		local s = if half == 0 then 1 else -1
		-- The way in from either end, a channel of water down each side of it.
		paving(0, s * 50, 14, 51)
		for _, t in { -1, 1 } do
			Kit.block(parent, "Channel", V(3.6, 0.3, 44), CF(t * 11.4, 0.04, s * 36), PALE, SOFT)
			Kit.block(parent, "Water", V(2.4, 0.34, 43), CF(t * 11.4, 0.05, s * 36), WATER, { shine = 0.14, shadow = false })
		end
		-- The lanes beside the roofs, the foot of each stair, and behind the houses.
		paving(s * 36, s * 41, 13, 8)
		paving(s * 64, s * 24.6, 13, 5)
		paving(s * 24.4, s * 66, 6, 10)
		rug(s * 54, -s * 25, 5.4, 16, CLAY)
		rug(s * 22, -s * 39, 5, 14, TEAL)
		rug(s * 78, -s * 8, 7, 15, CLAY)
		for _, p in { { 78, -26, 11 }, { 22, -22, 9 }, { 54, -40, 9.6 }, { 6, 44, 0 } } do
			if p[3] > 0 then
				local c = at(p[1], p[2])
				round(c.X, c.Z, p[3])
			end
		end
		for _, p in { { 72, 40 }, { 24, 30 }, { 46, -60 }, { 82, -76 }, { 40, 80 }, { 80, 44 }, { 54, 26 } } do
			star(parent, turn * CF(p[1], 0.05, p[2]) * A(0, p[1], 0), 2.6, if p[1] % 4 == 0 then TEAL else CLAY)
		end
	end
	-- Beds of green along the foot of the walls, open at the ends where the portals are.
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 + 1.5
		for _, s in { -1, 1 } do
			local long = S / 2 - 14
			local x = s * (14 + long / 2)
			Kit.block(parent, "BedKerb", V(long + 0.4, 0.6, 3.4), turn * CF(x, 0.3, z), PALE, SOFT)
			Kit.block(parent, "Bed", V(long - 0.6, 0.9, 2.4), turn * CF(x, 0.35, z), DARK, SOFT)
			local small = Scenery.small(parent, (turn * CF(x, 1, z)).Position, 100)
			for k = 0, 8 do
				local c = turn * CF(s * (18 + k * 7.6), 0.9, z + ((k % 2) - 0.5) * 0.5)
				if k % 3 == 1 then
					-- (A tuft of long leaves.)
					for m = -1, 1 do
						Kit.egg(small, "Leaves", V(0.8, 3.6, 0.8), c * A(0, k, m * 0.42) * CF(0, 1.4, 0), if m == 0 then FROND2 else FROND, SOFT)
					end
				else
					Kit.egg(small, "Leaves", V(4.8, 2, 2.4), c, if k % 2 == 0 then FROND else FROND2, SOFT)
					if k % 3 == 0 then
						Scenery.flower(small, c * CF(0.6, 1.2, 0) * A(0.3, k, 0), 1.8, if k % 2 == 0 then rgb(240, 112, 96) else Palette.White)
					end
				end
			end
		end
	end
end

local function walls(parent: Instance)
	local S = Room.SIZE
	local n = 11
	local long = S / n
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 - 1.5
		Kit.block(parent, "Wall", V(S + 6, 8, 3), turn * CF(0, 4, z), BODY, { solid = true })
		Kit.block(parent, "Foot", V(S + 6, 1.2, 3.6), turn * CF(0, 0.6, z), DARK, SOFT)
		Kit.block(parent, "TileLine", V(S + 6, 0.8, 3.3), turn * CF(0, 6.6, z), TEAL, SOFT)
		Kit.block(parent, "CapLine", V(S + 6, 0.3, 3.5), turn * CF(0, 7.2, z), GOLD, GILT)
		Kit.block(parent, "Cap", V(S + 6, 0.8, 3.8), turn * CF(0, 7.8, z), PALE, { solid = true, shadow = false })
		local halves = {}
		for _, h in { -1, 1 } do
			halves[h] = Scenery.small(parent, (turn * CF(h * S / 4, 4, z)).Position, 100)
		end
		for k = 0, n do
			local x = -S / 2 + k * long
			Kit.block(parent, "Pier", V(2.8, 9.6, 4), turn * CF(x, 4.8, z), PALE, { solid = true, shadow = false })
			Kit.block(parent, "PierCap", V(3.6, 0.6, 4.8), turn * CF(x, 9.8, z), GOLD, SOFT)
			if k % 2 == 1 then
				local ball = lantern(parent, turn * CF(x, 11.4, z), 1.5)
				if k % 4 == 1 then
					Kit.light(ball, Palette.Warm, 1.1, 24)
				end
			elseif k > 0 then
				Kit.egg(parent, "PierTop", V(2.6, 3, 2.6), turn * CF(x, 10.4, z), TEAL, SOFT)
				Kit.ball(parent, "PierBall", 0.8, turn * CF(x, 12.1, z), GOLD, GILT)
			end
		end
		for k = 1, n do
			local x = -S / 2 + (k - 0.5) * long
			local small = halves[if k * 2 <= n then -1 else 1]
			-- (Teeth along the top, and a blind arch under them.)
			for _, m in { -1, 1 } do
				Kit.block(small, "Tooth", V(2.6, 1.5, 2.2), turn * CF(x + m * 3.2, 8.9, z), BODY, SOFT)
			end
			if k % 4 == 2 then
				arch(small, small, turn * CF(x, 1.2, z + 1.55) * A(0, math.pi, 0), 4.6, 4.8, false, PALE)
			end
			Kit.block(small, "Lozenge", V(1.3, 1.3, 0.3), turn * CF(x, 3.6, z + if k % 4 == 2 then 1.78 else 1.5) * A(0, 0, math.rad(45)), TEAL2, SOFT)
		end
		local air = Kit.block(parent, "Air", V(S + 6, Room.WALL, 3), turn * CF(0, Room.WALL / 2, z), Palette.White, { fade = 1, solid = true, shadow = false })
		air.CanQuery = false
		-- A tower at each corner with a dome on it, and palms behind the wall.
		local corner = turn * CF(z - 2, 0, z - 2) * A(0, math.rad(45), 0)
		Kit.octagon(parent, "Tower", 17, 20, corner * CF(0, 10, 0), BODY, { solid = true })
		Kit.octagon(parent, "TowerFoot", 18.4, 1.6, corner * CF(0, 0.8, 0), DARK, SOFT)
		Kit.octagon(parent, "TowerTile", 17.5, 1.4, corner * CF(0, 16.8, 0), TEAL, SOFT)
		Kit.octagon(parent, "TowerBand", 18.6, 1.2, corner * CF(0, 19.6, 0), GOLD, SOFT)
		dome(parent, corner * CF(0, 20, 0), 15, parent)
		for _, t in { -45, 45 } do
			arch(parent, parent, corner * A(0, math.rad(t + 180), 0) * CF(0, 6, -8.5), 3, 8, true)
		end
		-- (On a ledge of their own.)
		Kit.block(parent, "Ledge", V(S + 24, 3, 18), turn * CF(0, -3.4, z - 8), FLOOR, SOFT)
		Kit.block(parent, "LedgeUnder", V(S + 10, 5, 12), turn * CF(0, -7.2, z - 6), DARK, SOFT)
		for _, x in { -52, 8, 64 } do
			palm(parent, turn * CF(x, -2, z - 9) * A(0, x, 0), 17 + (x % 5), 1.5)
		end
	end
end

-- A flat roof you can stand on: plastered walls, a tile line, arches along the sides.
local function deck(parent: Instance, b: Room.Block, doors: boolean)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	Kit.block(parent, "Deck", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), BODY, { solid = true })
	local across, along = math.max(1, math.floor(b.w / 12 + 0.5)), math.max(1, math.floor(b.d / 12 + 0.5))
	for i = 0, across - 1 do
		for k = 0, along - 1 do
			local w, d = (b.w - 2) / across, (b.d - 2) / along
			Kit.block(parent, "Top", V(w, 0.3, d), CF(b.x - b.w / 2 + 1 + (i + 0.5) * w, b.h - 0.1, b.z - b.d / 2 + 1 + (k + 0.5) * d), if (i + k) % 2 == 0 then PAVE else PAVE2, { studs = "T", solid = true, shadow = false })
		end
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, "Lip", V(b.w + 0.6, 0.8, 1.2), CF(b.x, b.h - 0.33, b.z + s * (b.d / 2 - 0.4)), GOLD, { solid = true, shadow = false })
		Kit.block(parent, "Lip", V(1.2, 0.8, b.d + 0.6), CF(b.x + s * (b.w / 2 - 0.4), b.h - 0.33, b.z), GOLD, { solid = true, shadow = false })
	end
	for turn = 0, 3 do
		local c = CF(b.x, 0, b.z) * A(0, turn * math.pi / 2, 0)
		local wide, deep = if turn % 2 == 0 then b.w else b.d, if turn % 2 == 0 then b.d else b.w
		local n = math.max(2, math.floor(wide / 8 + 0.5))
		Kit.block(parent, "Foot", V(wide + 0.8, 0.9, 1.1), c * CF(0, 0.45, -deep / 2 - 0.1), DARK, SOFT)
		Kit.block(parent, "TileLine", V(wide + 0.2, 0.7, 0.5), c * CF(0, b.h - 1.3, -deep / 2), TEAL, SOFT)
		for k = 0, n do
			local at = c * CF(-wide / 2 + 0.7 + k * (wide - 1.4) / n, 0, -deep / 2 - 0.1)
			Kit.block(parent, "Pier", V(1.3, b.h - 0.7, 0.8), at * CF(0, (b.h - 0.7) / 2, 0), PALE, SOFT)
		end
		for k = 1, n do
			local at = c * CF(-wide / 2 + 0.7 + (k - 0.5) * (wide - 1.4) / n, 0.9, -deep / 2 - 0.05)
			if doors then
				arch(parent, small, at, 3.4, b.h - 3.6, (k + turn) % 2 == 0)
			elseif b.h > 5 and k % 2 == turn // 2 then
				arch(small, small, at, 2.6, b.h - 3, (k + turn) % 3 == 0)
			end
		end
	end
end

-- An awning over a stall, facing -Z, `at` where it meets the wall: striped, one colour and cream.
local function awning(parent: Instance, small: Instance, at: CFrame, wide: number, colour: Color3)
	local n = math.floor(wide / 1.5 + 0.5)
	for k = 0, n - 1 do
		Kit.block(parent, "Awning", V(wide / n, 0.3, 3.2), at * CF(-wide / 2 + (k + 0.5) * wide / n, -0.6, -1.4) * A(math.rad(-22), 0, 0), if k % 2 == 0 then colour else PALE, SOFT)
		Kit.block(small, "AwningHem", V(wide / n, 0.8, 0.2), at * CF(-wide / 2 + (k + 0.5) * wide / n, -1.5, -2.86), if k % 2 == 0 then colour else PALE, SOFT)
	end
	Kit.block(parent, "AwningBar", V(wide + 0.4, 0.3, 0.3), at * CF(0, 0.05, -0.1), GOLD, GILT)
end

-- A market roof: stalls under it along both lanes.
local function roof(parent: Instance, b: Room.Block)
	deck(parent, b, true)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	local out = math.sign(b.x)
	for _, s in { -1, 1 } do
		local face = CF(b.x + s * b.w / 2, 0, b.z) * A(0, if s > 0 then -math.pi / 2 else math.pi / 2, 0)
		for k, z in { -20, -4, 12 } do
			-- (None where the crates stand, or over the foot of the launch.)
			local at = face * CF(z * (if s > 0 then 1 else -1), 0, 0)
			local p = at.Position
			if (s ~= out or math.abs(p.Z - out * -20) > 13) and math.abs(p.Z) > 4 then
				awning(parent, small, at * CF(0, 7.6, -0.3), 7.4, if k % 2 == 1 then CLAY else TEAL)
				lantern(small, at * CF(4.6, 6.4, -1), 0.8)
				pot(small, at * CF(-2.7, 0, -0.9), 0.8, CLAY)
				pot(small, at * CF(2.6, 0, -0.9), 0.95, TEAL2, true)
			end
		end
	end
	-- A long rug down the middle of it, and a few pots at the far end.
	Kit.block(parent, "RugEdge", V(5, 0.14, 32), CF(b.x, b.h + 0.06, b.z + out * 4), GOLD, SOFT)
	Kit.block(parent, "Rug", V(4.2, 0.18, 31.2), CF(b.x, b.h + 0.06, b.z + out * 4), TEAL, SOFT)
	for k = -2, 2 do
		Kit.block(parent, "RugMark", V(1.8, 0.1, 1.8), CF(b.x, b.h + 0.14, b.z + out * 4 + k * 6) * A(0, math.pi / 4, 0), GOLD, SOFT)
	end
	for _, x in { -6.6, 6.6 } do
		pot(small, CF(b.x + x, b.h, b.z - out * 26.4), 1, CLAY, true)
	end
end

-- The spring: a sheet of water over the top of the terrace, stepping stones across it, and a bowl at
-- each corner that runs over.
local function spring(parent: Instance, b: Room.Block)
	deck(parent, b, false)
	local top = b.h
	Kit.block(parent, "PoolEdge", V(26, 0.16, 18), CF(0, top + 0.06, 0), TEAL, SOFT)
	Kit.block(parent, "Pool", V(24.8, 0.22, 16.8), CF(0, top + 0.06, 0), WATER, { shine = 0.16, shadow = false })
	Kit.block(parent, "PoolPath", V(5.4, 0.28, 18), CF(0, top + 0.06, 0), PAVE2, SOFT)
	Kit.cylinder(parent, "PoolRound", 10.6, 0.3, CF(0, top + 0.06, 0), GOLD, SOFT)
	Kit.cylinder(parent, "PoolRound", 9.8, 0.34, CF(0, top + 0.06, 0), PAVE2, SOFT)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local c = CF(x * 13.6, top, z * 9.6)
			Kit.cylinder(parent, "BowlFoot", 1.3, 1.6, c * CF(0, 0.8, 0), PALE, SOFT)
			Kit.cylinder(parent, "Bowl", 3.2, 0.7, c * CF(0, 1.7, 0), PALE, SOFT)
			Kit.cylinder(parent, "BowlLine", 3.4, 0.2, c * CF(0, 1.95, 0), GOLD, GILT)
			Kit.cylinder(parent, "BowlWater", 2.7, 0.2, c * CF(0, 2.05, 0), WATER, { shine = 0.14, shadow = false })
			Kit.ball(parent, "Spout", 0.9, c * CF(0, 2.5, 0), rgb(190, 240, 248), LIT)
			for k = 0, 2 do
				Kit.egg(parent, "Lily", V(1.7, 0.16, 1.7), CF(x * (6 + k * 2), top + 0.2, z * (3.2 + (k % 2) * 2.6)), FROND2, SOFT)
			end
			Scenery.flower(parent, CF(x * 8, top + 0.4, z * 5.8), 1.2, Palette.White)
		end
	end
end

-- A tall house: nobody sees through it, and it has the best domes in town.
local function house(parent: Instance, b: Room.Block)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	Kit.block(parent, "House", V(b.w - 0.4, b.h, b.d - 0.4), CF(b.x, b.h / 2, b.z), BODY, { solid = true })
	Kit.block(parent, "HouseFoot", V(b.w, 1.2, b.d), CF(b.x, 0.6, b.z), DARK, { solid = true, shadow = false })
	Kit.block(parent, "HouseTile", V(b.w, 1, b.d), CF(b.x, b.h - 2.4, b.z), TEAL, SOFT)
	Kit.block(parent, "HouseCap", V(b.w + 1, 0.9, b.d + 1), CF(b.x, b.h - 0.4, b.z), PALE, { solid = true, shadow = false })
	Kit.block(parent, "HouseLine", V(b.w + 0.7, 0.3, b.d + 0.7), CF(b.x, b.h - 1, b.z), GOLD, GILT)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Kit.block(parent, "HousePier", V(1.4, b.h - 0.8, 1.4), CF(b.x + x * (b.w / 2 - 0.5), (b.h - 0.8) / 2, b.z + z * (b.d / 2 - 0.5)), PALE, SOFT)
		end
	end
	for _, s in { -1, 1 } do
		local face = CF(b.x + s * (b.w / 2 - 0.15), 0, b.z) * A(0, if s > 0 then -math.pi / 2 else math.pi / 2, 0)
		-- (A door between two windows, a lantern each side of it, and a window over it.)
		arch(parent, small, face * CF(0, 1.2, 0), 4, 7, false, GOLD)
		for _, x in { -1, 1 } do
			arch(parent, small, face * CF(x * 7, 3.4, 0), 2.6, 5.4, true)
			Kit.block(small, "Sill", V(3.8, 0.4, 0.8), face * CF(x * 7, 3.2, -0.2), PALE, SOFT)
			lantern(small, face * CF(x * 3.4, 7.2, -0.7), 0.8)
			pot(small, face * CF(x * 10, 0, -0.9), 0.95, if x * s > 0 then CLAY else TEAL2, true)
		end
	end
	for _, s in { -1, 1 } do
		-- (Down each end, a long banner over a fountain in the wall.)
		local face = CF(b.x, 0, b.z + s * (b.d / 2 - 0.15)) * A(0, if s > 0 then math.pi else 0, 0)
		arch(parent, small, face * CF(0, 1.2, 0), 3.2, 4.4, false, GOLD)
		Kit.block(parent, "Basin", V(3.6, 1.6, 1.2), face * CF(0, 0.8, -0.3), PALE, SOFT)
		Kit.block(parent, "BasinWater", V(3, 0.2, 0.8), face * CF(0, 1.6, -0.3), WATER, { shine = 0.14, shadow = false })
		Kit.block(parent, "BannerBar", V(3.8, 0.3, 0.4), face * CF(0, 11, -0.2), GOLD, GILT)
		Kit.block(parent, "Banner", V(3, 4.4, 0.2), face * CF(0, 8.7, -0.2), CLAY, SOFT)
		Kit.block(parent, "BannerEnd", V(2.12, 2.12, 0.18), face * CF(0, 6.5, -0.2) * A(0, 0, math.rad(45)), CLAY, SOFT)
		Kit.block(small, "BannerMark", V(1.3, 1.3, 0.3), face * CF(0, 8.4, -0.2) * A(0, 0, math.rad(45)), GOLD, GILT)
	end
	for _, z in { -7, 7 } do
		dome(parent, CF(b.x, b.h, b.z + z), 7, small)
	end
	Kit.block(parent, "Turret", V(4.4, 6, 4.4), CF(b.x, b.h + 3, b.z), BODY, SOFT)
	Kit.block(parent, "TurretCap", V(5.2, 0.6, 5.2), CF(b.x, b.h + 6.1, b.z), GOLD, GILT)
	for turn = 0, 3 do
		arch(small, small, CF(b.x, b.h + 1, b.z) * A(0, turn * math.pi / 2, 0) * CF(0, 0, -2.2), 1.8, 3.8, true)
	end
	dome(parent, CF(b.x, b.h + 6.4, b.z), 4.8)
end

-- Crates, two by two, stacked as high as they need to be.
local function crates(parent: Instance, b: Room.Block)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 90)
	Kit.block(parent, "Crates", V(b.w - 0.1, b.h - 0.1, b.d - 0.1), CF(b.x, (b.h - 0.1) / 2, b.z), Palette.Wood, { solid = true })
	local layers = math.floor(b.h / 2.5 + 0.5)
	local tall = b.h / layers
	for l = 0, layers do
		Kit.block(parent, "CrateLine", V(b.w + 0.1, 0.34, b.d + 0.1), CF(b.x, math.min(b.h - 0.16, l * tall + 0.17), b.z), Palette.WoodDark, { solid = l == layers, shadow = false })
	end
	for _, x in { -1, 1 } do
		for z = -1, 1 do
			Kit.block(parent, "CratePost", V(0.5, b.h, 0.5), CF(b.x + x * (b.w / 2 - 0.2), b.h / 2, b.z + z * (b.d / 2 - 0.2)), Palette.WoodDark, SOFT)
		end
		for l = 0, layers - 1 do
			for _, z in { -1, 1 } do
				Kit.block(small, "CrateBrace", V(0.2, 0.36, 4.2), CF(b.x + x * b.w / 2, (l + 0.5) * tall + 0.1, b.z + z * b.d / 4) * A(math.rad(if (l + z) % 2 == 0 then 28 else -28), 0, 0), Palette.WoodDark, SOFT)
			end
		end
	end
	-- (A cloth over the top, so it's plain they're for climbing.)
	Kit.block(parent, "Cloth", V(b.w - 0.9, 0.12, b.d - 1.6), CF(b.x, b.h + 0.02, b.z), CLAY, SOFT)
	Kit.block(parent, "ClothLine", V(b.w - 0.9, 0.14, 0.4), CF(b.x, b.h + 0.03, b.z + b.d / 2 - 1.2), GOLD, SOFT)
	Kit.block(parent, "ClothLine", V(b.w - 0.9, 0.14, 0.4), CF(b.x, b.h + 0.03, b.z - b.d / 2 + 1.2), GOLD, SOFT)
end

local function low(parent: Instance, b: Room.Block)
	Kit.block(parent, "Low", V(b.w, b.h - 0.5, b.d), CF(b.x, (b.h - 0.5) / 2, b.z), BODY, { solid = true })
	Kit.block(parent, "LowTop", V(b.w + 0.5, 0.6, b.d + 0.5), CF(b.x, b.h - 0.3, b.z), PALE, { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "LowTile", V(b.w + 0.2, 0.6, b.d + 0.2), CF(b.x, b.h - 0.95, b.z), TEAL, SOFT)
	Kit.block(parent, "LowFoot", V(b.w + 0.4, 0.7, b.d + 0.4), CF(b.x, 0.35, b.z), DARK, SOFT)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 100)
	local n = math.floor(b.w / 4 + 0.5)
	for _, side in { 0, math.pi } do
		for k = 1, n do
			local at = CF(b.x, 1.5, b.z) * A(0, side, 0) * CF((k - (n + 1) / 2) * b.w / n, 0, -b.d / 2)
			Kit.block(small, "Lozenge", V(1, 1, 0.3), at * A(0, 0, math.rad(45)), GOLD, GILT)
		end
	end
end

-- A tall square pillar with a palm growing out of the top of it: something to duck behind.
local function planted(parent: Instance, b: Room.Block, k: number)
	local c = CF(b.x, 0, b.z)
	local small = Scenery.small(parent, c.Position, 100)
	local high = b.h - 2.6
	Kit.block(parent, "Tub", V(b.w - 0.4, high, b.d - 0.4), c * CF(0, high / 2, 0), BODY, { solid = true })
	Kit.block(parent, "TubFoot", V(b.w, 1.4, b.d), c * CF(0, 0.7, 0), DARK, { solid = true, shadow = false })
	Kit.block(parent, "TubTile", V(b.w - 0.1, 0.9, b.d - 0.1), c * CF(0, high - 1.9, 0), TEAL, SOFT)
	Kit.block(parent, "TubRim", V(b.w + 0.5, 0.9, b.d + 0.5), c * CF(0, high - 0.4, 0), PALE, { solid = true, shadow = false })
	Kit.block(parent, "TubLine", V(b.w + 0.2, 0.3, b.d + 0.2), c * CF(0, high - 1.05, 0), GOLD, GILT)
	for turn = 0, 3 do
		Kit.block(small, "Lozenge", V(1.3, 1.3, 0.3), c * A(0, turn * math.pi / 2, 0) * CF(0, high * 0.45, -b.d / 2 + 0.15) * A(0, 0, math.rad(45)), if k % 2 == 0 then GOLD else TEAL2, GILT)
	end
	Kit.egg(parent, "Leaves", V(4.6, 1.8, 4.6), c * CF(0, high + 0.2, 0), FROND, SOFT)
	palm(parent, c * CF(0, high - 0.2, 0) * A(0, k * 2.3, 0), 8.5, 1.2, true)
end

-- Beyond the walls: warm cloud below, the sun going down, and small islands with towns of their own.
local function sky(parent: Instance)
	local random = Random.new(41)
	for k = 1, 10 do
		local a = k / 10 * math.pi * 2
		local far = random:NextNumber(180, 340)
		Scenery.cloud(parent, V(math.cos(a) * far, random:NextNumber(-60, -20), math.sin(a) * far), random:NextNumber(38, 66), rgb(246, 184, 160):Lerp(rgb(255, 220, 188), random:NextNumber(0, 1)))
	end
	for k = 1, 5 do
		local a = k / 5 * math.pi * 2 + 0.5
		local far = 205 + (k % 3) * 38
		local c = CF(math.cos(a) * far, 2 + (k * 17) % 34, math.sin(a) * far) * A(0, a, 0)
		Kit.cylinder(parent, "Isle", 40, 4, c, rgb(222, 180, 128), SOFT)
		Kit.cylinder(parent, "IsleUnder", 28, 8, c * CF(0, -6, 0), rgb(176, 122, 86), SOFT)
		Kit.cylinder(parent, "IsleUnder", 14, 9, c * CF(2, -14, 0), DARK, SOFT)
		Kit.block(parent, "Keep", V(15, 13, 15), c * CF(0, 8.5, 0), BODY, SOFT)
		Kit.block(parent, "KeepBand", V(16, 1, 16), c * CF(0, 15, 0), GOLD, SOFT)
		dome(parent, c * CF(0, 15.4, 0), 12)
		for n = -1, 1, 2 do
			Kit.block(parent, "Window", V(0.6, 6, 2.4), c * CF(-7.5, 8, n * 4.4), Palette.Warm, LIT)
		end
		Kit.block(parent, "Keep", V(8, 7, 9), c * CF(-4, 5.4, 11), BODY2, SOFT)
		palm(parent, c * CF(10, 1.6, 12), 16, 1.5)
		Kit.cylinder(parent, "Pond", 9, 0.4, c * CF(-13, 2.1, 1), WATER, { shine = 0.14, shadow = false })
	end
end

function Oasis.build(folder: Instance)
	floor(folder)
	walls(folder)
	for k, b in Room.Blocks do
		if b.look == "spring" then
			spring(folder, b)
		elseif b.look == "roof" then
			roof(folder, b)
		elseif b.look == "court" then
			deck(folder, b, false)
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					star(folder, CF(b.x + x * 11, b.h + 0.05, b.z + z * 9), 3.4, if x * z > 0 then TEAL else CLAY)
				end
			end
		elseif b.look == "house" then
			house(folder, b)
		elseif b.look == "hop" then
			crates(folder, b)
		elseif b.look == "palm" then
			planted(folder, b, k)
		else
			low(folder, b)
		end
	end
	Air.drift(folder, "Dust", V(0, 7, 0), V(Room.SIZE - 20, 12, Room.SIZE - 20), rgb(255, 222, 176))
	-- (The sun low over the walls, down into the lanes, and the dust in it.)
	for _, at in { V(20, 0.4, 40), V(-20, 0.4, -40), V(52, 0.4, 14), V(-52, 0.4, -14) } do
		Air.ray(folder, at + V(-20, 22, 12), at, 10, rgb(255, 208, 148), 0.86)
	end
	sky(folder)
end

return Oasis
