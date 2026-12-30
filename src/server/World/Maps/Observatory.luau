--!strict
-- The Observatory: a terrace high among the stars, at night. Slate and white stone with gold set into
-- the floor, a great star-globe turning over the middle, telescopes, and lamps along the walls.
-- (What turns is told to screens by a Spin attribute: how fast, about the middle of its Pivot.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Air = require(script.Parent.Parent.Air)
local Gadgets = require(script.Parent.Parent.Gadgets)
local Scenery = require(script.Parent.Parent.Scenery)

local Observatory = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local Neon = Enum.Material.Neon
local PALE, GOLD = Palette.Trim, Palette.Gold
local FLOOR, FLOOR2 = rgb(86, 88, 138), rgb(94, 97, 148)
local TOP, TOP2 = rgb(126, 128, 176), rgb(134, 137, 184)
local BODY = rgb(176, 178, 208)
local STAR = rgb(224, 236, 255)
local NIGHT, NIGHT2 = rgb(46, 88, 104), rgb(62, 112, 122) -- leaves, by moonlight
local BLOOMS = { rgb(150, 112, 226), rgb(196, 176, 244), rgb(104, 130, 232) }
local GILT: Kit.Look = { shine = 0.12, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local LIT: Kit.Look = { material = Neon, shadow = false }

-- A gold star of four points, lying flat.
local function star(parent: Instance, at: CFrame, size: number)
	for k = 0, 1 do
		Kit.block(parent, "Inlay", V(size * 0.34, 0.1, size * 0.34), at * A(0, math.rad(45), 0), GOLD, SOFT)
		Kit.block(parent, "Inlay", V(size, 0.1, size * 0.09), at * CF(0, 0.02, 0) * A(0, k * math.pi / 2, 0), GOLD, SOFT)
	end
end

-- A lamp like a small world: a glowing ball in a tilted gold ring.
local function lamp(parent: Instance, name: string, at: CFrame, size: number): BasePart
	local ball = Kit.ball(parent, name, size, at, Palette.Warm, LIT)
	Kit.cylinder(parent, "LampRing", size * 1.75, 0.16, at * A(math.rad(20), 0, math.rad(14)), GOLD, GILT)
	return ball
end

-- A lit window with a round head, facing -Z, `at` its middle.
local function window(parent: Instance, small: Instance, at: CFrame, wide: number, high: number, dark: boolean?)
	local up = (high - wide / 2) / 2 - high / 2
	local flat = A(math.rad(90), 0, 0)
	local glass, look = if dark then Palette.Deep else Palette.Warm, if dark then SOFT else LIT
	Kit.block(parent, "WindowFrame", V(wide + 0.8, high - wide / 2, 0.3), at * CF(0, up, 0), GOLD, GILT)
	Kit.cylinder(parent, "WindowFrame", wide + 0.8, 0.3, at * CF(0, high / 2 - wide / 2, 0) * flat, GOLD, GILT)
	Kit.block(parent, "Window", V(wide, high - wide / 2, 0.3), at * CF(0, up, -0.08), glass, look)
	Kit.cylinder(parent, "Window", wide, 0.3, at * CF(0, high / 2 - wide / 2, -0.07) * flat, glass, look)
	Kit.block(small, "WindowBar", V(0.2, high, 0.3), at * CF(0, 0, -0.14), PALE, SOFT)
end

-- A clump of night flowers.
local function night(parent: Instance, at: CFrame, size: number, k: number)
	Kit.egg(parent, "Leaves", V(4.4, 1.7, 2.6) * size, at, if k % 2 == 0 then NIGHT else NIGHT2, SOFT)
	Scenery.flower(parent, at * CF((k % 3 - 1) * 0.5 * size, 0.95 * size, 0) * A(if k % 2 == 0 then 0.25 else -0.25, k * 1.3, 0), 1.7 * size, BLOOMS[k % 3 + 1], STAR)
end

Observatory.theme = {
	base = Palette.SlateLight,
	trim = PALE,
	stairs = { rgb(150, 152, 200), rgb(166, 168, 214) },
	under = Palette.Slate,
	mark = STAR,
} :: Gadgets.Theme

-- A constellation, set into the floor: stars, and thin lines between them.
local function constellation(parent: Instance, at: Vector3, turn: number, size: number, stars: { { number } }, lines: { { number } })
	local c = CF(at) * A(0, turn, 0)
	for _, l in lines do
		local a, b = c * V(stars[l[1]][1] * size, 0.05, stars[l[1]][2] * size), c * V(stars[l[2]][1] * size, 0.05, stars[l[2]][2] * size)
		Kit.block(parent, "Line", V(0.22, 0.1, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), Palette.Lining, { shadow = false })
	end
	for k, s in stars do
		Kit.cylinder(parent, "Star", if k % 3 == 1 then 1.5 else 1, 0.14, c * CF(s[1] * size, 0.07, s[2] * size), STAR, { material = Neon, shadow = false })
	end
end
local PLOUGH = { { 0, 0 }, { 3, 1 }, { 6, 0.6 }, { 9, 1.6 }, { 9.6, 4.8 }, { 13.4, 5.4 }, { 14, 2 } }
local PLOUGH_LINES = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 4 } }
local MOTH = { { 0, 0 }, { 0, 3 }, { -4, 5 }, { -5, 1 }, { 4, 5 }, { 5, 1 }, { 0, -3 } }
local MOTH_LINES = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 2, 5 }, { 5, 6 }, { 6, 1 }, { 1, 7 } }

local function floor(parent: Instance)
	local S = Room.SIZE
	local solid = Kit.block(parent, "Ground", V(S + 8, 4, S + 8), CF(0, -2.05, 0), Palette.Deep, { solid = true })
	solid.CastShadow = false
	local T = 16
	local n = S / T
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			Kit.block(parent, "Tile", V(T, 1, T), CF(-S / 2 + T / 2 + i * T, -0.5, -S / 2 + T / 2 + k * T), if (i + k) % 2 == 0 then FLOOR else FLOOR2, { studs = "T", solid = true, shadow = false })
		end
	end
	-- A great round of polished stone about the middle, with a star of eight points cut in it. (Flat
	-- things on the floor lie each in its own layer.)
	Kit.cylinder(parent, "Round", 84, 0.2, CF(0, -0.05, 0), rgb(110, 113, 166), { shine = 0.05, shadow = false })
	Kit.cylinder(parent, "Round", 50, 0.2, CF(0, -0.01, 0), rgb(70, 72, 120), { shine = 0.05, shadow = false })
	for k = 0, 7 do
		local long, wide = if k % 2 == 1 then 39 else 31, if k % 2 == 1 then 6 else 4.4
		local c = A(0, k * math.pi / 4, 0)
		local tip, left, right = (c * CF(0, 0.07, -long)).Position, (c * CF(-wide, 0.07, -18)).Position, (c * CF(wide, 0.07, -18)).Position
		local foot = (c * CF(0, 0.07, -18)).Position
		-- (Pale on one side and gold on the other, like a compass.)
		Kit.triangle(parent, "Point", tip, left, foot, 0.12, PALE, { shadow = false })
		Kit.triangle(parent, "Point", tip, right, foot, 0.12, GOLD, { shadow = false })
	end
	local function paving(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Kerb", V(w + 1.4, 0.16, d + 1.4), CF(x, 0, z), PALE, { shadow = false })
		Kit.block(parent, "Paving", V(w, 0.28, d), CF(x, 0, z), TOP, { studs = "T", shadow = false })
	end
	for _, s in { -1, 1 } do
		-- Paved ways from stair to stair, and a round wherever a cocoon waits on the floor.
		paving(s * 48, s * 67, 23, 8)
		paving(s * 67, s * 67.5, 13, 7)
		for _, at in { { 20, -46 }, { 28, 46 }, { 84, -10 } } do
			Kit.cylinder(parent, "Round", if at[1] > 80 then 8 else 13, 0.2, CF(s * at[1], 0.02, s * at[2]), PALE, { shadow = false })
			Kit.cylinder(parent, "Round", if at[1] > 80 then 7.4 else 11.8, 0.28, CF(s * at[1], 0.02, s * at[2]), TOP, { shadow = false })
		end
		-- Beds of night flowers along the two ends.
		local z = s * (S / 2 - 1.6)
		for _, t in { -1, 1 } do
			Kit.block(parent, "Bed", V(44, 1, 3), CF(t * 40, 0.5, z), NIGHT, SOFT)
			Kit.block(parent, "BedLine", V(44.8, 0.2, 0.7), CF(t * 40, 0.72, z - s * 1.7), GOLD, GILT)
			Kit.block(parent, "BedEdge", V(44.6, 0.7, 0.5), CF(t * 40, 0.35, z - s * 1.7), PALE, { shadow = false })
			local small = Scenery.small(parent, V(t * 40, 1, z), 95)
			for k = 0, 6 do
				local c = CF(t * (21 + k * 6.3), 1, z + ((k % 2) - 0.5) * 0.8)
				night(small, c, 1.1, k)
			end
		end
	end
	-- (Small gold stars in the open floor between things.)
	for _, half in { 0, math.pi } do
		for _, at in { { 50, 46 }, { 62, 30 }, { 47, 4 }, { 10, 60 }, { -8, 82 }, { 36, -28 }, { 70, -58 } } do
			star(parent, A(0, half, 0) * CF(at[1], 0.05, at[2]) * A(0, at[1], 0), 3.4)
		end
	end
	-- The paths of the planets, in gold, each with its planet on it.
	for _, o in { { wide = 50, bars = 28, turn = 5, colour = Palette.Sky }, { wide = 84, bars = 40, turn = 1.75, colour = Palette.Orange }, { wide = 124, bars = 52, turn = 3.9, colour = Palette.Mint } } do
		Kit.ring(parent, "Orbit", o.wide, 0.6, 0.16, CF(0, 0.09, 0), { GOLD }, o.bars, { shine = 0.1, shadow = false })
		for _, half in { 0, math.pi } do
			local at = CF(0, 0, 0) * A(0, o.turn + half, 0) * CF(0, 0, o.wide / 2)
			Kit.cylinder(parent, "PlanetRim", 5, 0.3, at * CF(0, 0.05, 0), GOLD, { shadow = false })
			Kit.cylinder(parent, "Planet", 4, 0.4, at * CF(0, 0.05, 0), o.colour, { shadow = false })
		end
	end
	for _, half in { 0, math.pi } do
		local turn = A(0, half, 0)
		local function put(x: number, z: number): Vector3
			return (turn * CF(x, 0, z)).Position
		end
		constellation(parent, put(34, 74), half + 0.1, 1.1, PLOUGH, PLOUGH_LINES)
		constellation(parent, put(-34, 20), half + 0.6, 1, MOTH, MOTH_LINES)
	end
end

local function walls(parent: Instance)
	local S = Room.SIZE
	local n = 11
	local long = S / n
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local z = -S / 2 - 1.5
		Kit.block(parent, "Wall", V(S + 6, 3, 3), turn * CF(0, 1.5, z), Palette.Slate, { solid = true })
		Kit.block(parent, "Foot", V(S + 6, 0.8, 3.5), turn * CF(0, 0.4, z), Palette.Deep, SOFT)
		Kit.block(parent, "RailLine", V(S + 6, 0.3, 3.2), turn * CF(0, 6.4, z), GOLD, GILT)
		Kit.block(parent, "Rail", V(S + 6, 0.9, 3.4), turn * CF(0, 7, z), PALE, { solid = true, shadow = false })
		Kit.block(parent, "Kerb", V(S + 6, 0.5, 3.6), turn * CF(0, 3.1, z), GOLD, { shadow = false })
		for k = 0, n do
			local x = -S / 2 + k * long
			Kit.block(parent, "Pier", V(3, 8, 4), turn * CF(x, 4, z), PALE, { solid = true, shadow = false })
			Kit.block(parent, "PierCap", V(3.8, 0.6, 4.8), turn * CF(x, 8.2, z), GOLD, { shadow = false })
			if k % 2 == 1 then
				Kit.cylinder(parent, "LampFoot", 1.8, 0.8, turn * CF(x, 8.8, z), Palette.Slate, SOFT)
				local ball = if k % 4 == 1 then lamp(parent, "Lamp", turn * CF(x, 10.2, z), 2.4) else Kit.ball(parent, "Lamp", 2.2, turn * CF(x, 10, z), Palette.Warm, LIT)
				if k % 4 == 1 then
					Kit.light(ball, Palette.Warm, 1.1, 24)
				end
			elseif k > 0 then
				Kit.ball(parent, "PierBall", 1.6, turn * CF(x, 9.1, z), GOLD, GILT)
			end
		end
		-- (Balusters between them.)
		local halves = {}
		for _, h in { -1, 1 } do
			halves[h] = Scenery.small(parent, (turn * CF(h * S / 4, 3, z)).Position, 100)
		end
		for k = 1, n do
			for _, m in { -1, 1 } do
				Kit.egg(parent, "Baluster", V(1.9, 4, 1.7), turn * CF(-S / 2 + (k - 0.5) * long + m * 2.4, 4.8, z), BODY, SOFT)
			end
			-- (A sunk panel under them, with a gold stud in it.)
			local bay = turn * CF(-S / 2 + (k - 0.5) * long, 1.9, z + 1.5)
			local small = halves[if k * 2 <= n then -1 else 1]
			Kit.block(small, "WallPanel", V(long - 5, 1.5, 0.3), bay, Palette.SlateLight, SOFT)
			Kit.block(small, "WallStud", V(0.8, 0.8, 0.5), bay * A(0, 0, math.rad(45)), GOLD, GILT)
		end
		local air = Kit.block(parent, "Air", V(S + 6, Room.WALL, 3), turn * CF(0, Room.WALL / 2, z), Palette.White, { fade = 1, solid = true, shadow = false })
		air.CanQuery = false
		-- A domed tower at each corner, its shutter open on a telescope.
		local corner = turn * CF(z - 2, 0, z - 2) * A(0, math.rad(45), 0)
		Kit.octagon(parent, "Tower", 17, 16, corner * CF(0, 8, 0), PALE, { solid = true })
		Kit.octagon(parent, "TowerBand", 18, 1.2, corner * CF(0, 15.6, 0), GOLD, { shadow = false })
		Kit.ball(parent, "Dome", 17, corner * CF(0, 16.4, 0), Palette.SlateLight, { shadow = false })
		Kit.octagon(parent, "TowerFoot", 18.4, 1.6, corner * CF(0, 0.8, 0), Palette.Slate, SOFT)
		-- (Gold ribs over the dome.)
		for _, t in { -52, 52, 90 } do
			Kit.arch(parent, "Rib", 17.2, 0.5, 0.5, corner * CF(0, 16.4, 0) * A(0, math.rad(t), 0), GOLD, 8, GILT)
		end
		Kit.block(parent, "Shutter", V(3.6, 9, 9), corner * CF(0, 20.4, 5) * A(math.rad(-40), 0, 0), Palette.Ink, { shadow = false })
		Kit.cylinder(parent, "Scope", 2.6, 12, corner * CF(0, 22, 7) * A(math.rad(48), 0, 0), BODY, { shadow = false })
		Kit.cylinder(parent, "ScopeRim", 3.2, 1, corner * CF(0, 22, 7) * A(math.rad(48), 0, 0) * CF(0, 6, 0), GOLD, { shadow = false })
		Kit.ball(parent, "Finial", 1.8, corner * CF(0, 25.6, -1), GOLD, { shadow = false })
		for _, t in { -45, 45 } do
			window(parent, parent, corner * A(0, math.rad(t + 180), 0) * CF(0, 9, -8.5), 2.6, 6.4)
		end
	end
end

-- A raised floor: white stone with piers, lit windows between them, and a gold edge.
local function deck(parent: Instance, b: Room.Block, windows: boolean)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	Kit.block(parent, "Deck", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), BODY, { solid = true })
	local across, along = math.max(1, math.floor(b.w / 12 + 0.5)), math.max(1, math.floor(b.d / 12 + 0.5))
	for i = 0, across - 1 do
		for k = 0, along - 1 do
			local w, d = (b.w - 2) / across, (b.d - 2) / along
			Kit.block(parent, "Top", V(w, 0.3, d), CF(b.x - b.w / 2 + 1 + (i + 0.5) * w, b.h - 0.1, b.z - b.d / 2 + 1 + (k + 0.5) * d), if (i + k) % 2 == 0 then TOP else TOP2, { studs = "T", solid = true, shadow = false })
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
		for k = 0, n do
			local at = c * CF(-wide / 2 + 0.7 + k * (wide - 1.4) / n, 0, -deep / 2 - 0.1)
			Kit.block(parent, "Pier", V(1.5, b.h - 0.7, 0.9), at * CF(0, (b.h - 0.7) / 2, 0), PALE, SOFT)
			Kit.block(small, "PierHead", V(2, 0.6, 1.2), at * CF(0, b.h - 1.1, 0), PALE, SOFT)
		end
		Kit.block(parent, "Foot", V(wide + 0.8, 0.8, 1.1), c * CF(0, 0.4, -deep / 2 - 0.1), Palette.Slate, { shadow = false })
		if windows then
			for k = 1, n do
				window(parent, small, c * CF(-wide / 2 + 0.7 + (k - 0.5) * (wide - 1.4) / n, b.h * 0.48, -deep / 2 - 0.05), 2.5, b.h * 0.6, (k + turn) % 3 == 0)
			end
		end
	end
end

-- The star-globe: two gold rings turning about a pale moon, on a fluted stem.
local function globe(parent: Instance, b: Room.Block)
	Kit.block(parent, "Stem", V(b.w, b.h - 4, b.d), CF(0, (b.h + 4) / 2 - 0.2, 0), PALE, { solid = true })
	Kit.block(parent, "StemFoot", V(b.w + 1.6, 1, b.d + 1.6), CF(0, 4.5, 0), GOLD, { shadow = false })
	Kit.block(parent, "StemCap", V(b.w + 1.6, 1, b.d + 1.6), CF(0, b.h - 0.5, 0), GOLD, { solid = true, shadow = false })
	for turn = 0, 3 do
		local c = A(0, turn * math.pi / 2, 0)
		for _, x in { -2.6, 0, 2.6 } do
			Kit.block(parent, "Flute", V(1.2, b.h - 6, 0.5), c * CF(x, (b.h + 4) / 2, -b.d / 2), BODY, { shadow = false })
		end
	end
	Kit.block(parent, "StemStep", V(b.w + 3, 0.6, b.d + 3), CF(0, 4.2, 0), PALE, SOFT)
	for turn = 0, 3 do
		Kit.block(parent, "StemStar", V(1.7, 1.7, 0.4), A(0, turn * math.pi / 2, 0) * CF(0, b.h - 2.6, -b.d / 2 - 0.3) * A(0, 0, math.rad(45)), GOLD, GILT)
	end
	Kit.cylinder(parent, "NeckFoot", 5, 0.8, CF(0, b.h + 0.3, 0), PALE, SOFT)
	Kit.cylinder(parent, "NeckFoot", 3.4, 0.8, CF(0, b.h + 0.9, 0), GOLD, GILT)
	local middle = V(0, b.h + 9.5, 0)
	Kit.cylinder(parent, "Neck", 1.6, 5, CF(0, b.h + 2, 0), GOLD, { shadow = false })
	local moon = Kit.ball(parent, "Moon", 8.4, CF(middle), rgb(216, 224, 255), { material = Neon, shadow = false })
	Kit.light(moon, rgb(190, 206, 255), 1.6, 50)
	for k, r in { { 15, 0.9, 0.5, 20 }, { 19, 0.8, -0.34, 24 } } do
		local tilt = CF(middle) * A(math.rad(if k == 1 then 90 else 66), 0, math.rad(if k == 1 then 24 else -20))
		for _, p in Kit.ring(parent, "Band", r[1], r[2], r[2], tilt, { GOLD }, r[4], { shine = 0.08, shadow = false }) do
			p:SetAttribute("Spin", r[3])
			p:SetAttribute("Pivot", middle)
		end
		-- (A finer ring just inside it, turning with it.)
		for _, p in Kit.ring(parent, "Band", r[1] - 2, 0.25, 0.25, tilt, { STAR }, 16, LIT) do
			p:SetAttribute("Spin", r[3])
			p:SetAttribute("Pivot", middle)
		end
		local bead = Kit.ball(parent, "Bead", 2, tilt * CF(0, 0, r[1] / 2), if k == 1 then Palette.Sky else Palette.Orange, { shadow = false })
		bead:SetAttribute("Spin", r[3])
		bead:SetAttribute("Pivot", middle)
	end
end

local function telescope(parent: Instance, at: CFrame)
	for k = 1, 3 do
		local leg = at * A(0, k / 3 * math.pi * 2, 0) * CF(0, 2.3, -1.1) * A(math.rad(24), 0, 0)
		Kit.block(parent, "Leg", V(0.5, 5, 0.5), leg, Palette.WoodDark, SOFT)
		Kit.ball(parent, "LegFoot", 0.8, leg * CF(0, -2.4, 0), GOLD, GILT)
	end
	Kit.cylinder(parent, "Mount", 2, 0.7, at * CF(0, 4.6, 0), GOLD, GILT)
	Kit.cylinder(parent, "Wheel", 2.2, 0.3, at * CF(1.25, 5.5, 0) * A(0, 0, math.rad(90)), GOLD, GILT)
	local tube = at * CF(0, 5.4, 0) * A(math.rad(-56), 0, 0)
	Kit.cylinder(parent, "Tube", 2, 7, tube * CF(0, 2, 0), Palette.Deep, GILT)
	Kit.cylinder(parent, "Tube", 1.6, 2.6, tube * CF(0, -2.4, 0), Palette.SlateLight, GILT)
	for _, y in { -1.2, 0.6, 4 } do
		Kit.cylinder(parent, "TubeBand", 2.2, 0.35, tube * CF(0, y, 0), GOLD, GILT)
	end
	Kit.cylinder(parent, "TubeRim", 2.7, 0.9, tube * CF(0, 5.4, 0), GOLD, GILT)
	Kit.cylinder(parent, "Lens", 2.1, 0.3, tube * CF(0, 5.8, 0), Palette.Sky, LIT)
	Kit.cylinder(parent, "Eyepiece", 1, 1.2, tube * CF(0, -4, 0), GOLD, GILT)
	Kit.cylinder(parent, "Finder", 0.6, 3, tube * CF(0, 1.6, 1.5), GOLD, GILT)
end

-- A tall screen, with the night sky on both faces.
local function screen(parent: Instance, b: Room.Block)
	Kit.block(parent, "Screen", V(b.w, b.h, b.d - 1.4), CF(b.x, b.h / 2, b.z), Palette.Deep, { solid = true })
	Kit.block(parent, "ScreenFoot", V(b.w + 0.4, 1.2, b.d), CF(b.x, 0.6, b.z), PALE, { solid = true, shadow = false })
	Kit.block(parent, "ScreenCap", V(b.w + 1, 0.9, b.d), CF(b.x, b.h - 0.3, b.z), GOLD, { solid = true, shadow = false })
	-- (Over it, a round head with a crescent moon in it.)
	local head = CF(b.x, b.h + 0.1, b.z)
	Kit.arch(parent, "ScreenHead", 7.4, 0.8, b.d - 0.6, head, PALE, 10, SOFT)
	Kit.arch(parent, "ScreenHead", 6, 0.3, b.d - 0.2, head, GOLD, 10, GILT)
	Kit.cylinder(parent, "ScreenDisc", 6, 0.5, head * A(math.rad(90), 0, 0), Palette.Deep, SOFT)
	Kit.cylinder(parent, "Crescent", 2.7, 0.7, head * CF(0, 1.55, 0) * A(math.rad(90), 0, 0), STAR, LIT)
	Kit.cylinder(parent, "Crescent", 2.2, 0.76, head * CF(0.6, 1.8, 0) * A(math.rad(90), 0, 0), Palette.Deep, SOFT)
	for _, s in { -1, 1 } do
		-- (A fine gold line round the picture.)
		local face = b.z + s * (b.d / 2 - 0.68)
		for _, e in { -1, 1 } do
			Kit.block(parent, "ScreenLine", V(b.w - 3.6, 0.2, 0.1), CF(b.x, b.h / 2 + 0.3 + e * (b.h / 2 - 1.8), face), GOLD, GILT)
			Kit.block(parent, "ScreenLine", V(0.2, b.h - 3.4, 0.1), CF(b.x + e * (b.w / 2 - 1.9), b.h / 2 + 0.3, face), GOLD, GILT)
		end
		Kit.block(parent, "ScreenPost", V(2, b.h + 1.4, b.d + 0.4), CF(b.x + s * (b.w / 2 - 0.6), (b.h + 1.4) / 2, b.z), PALE, { solid = true, shadow = false })
		local post = CF(b.x + s * (b.w / 2 - 0.6), 0, b.z)
		Kit.block(parent, "PostBand", V(2.3, 0.4, b.d + 0.7), post * CF(0, b.h - 1.6, 0), GOLD, GILT)
		Kit.block(parent, "PostCap", V(2.8, 0.5, b.d + 1), post * CF(0, b.h + 1.6, 0), Palette.Slate, SOFT)
		Kit.ball(parent, "ScreenLamp", 1.9, post * CF(0, b.h + 2.7, 0), Palette.Warm, LIT)
		-- (The moth, in stars.)
		for _, l in MOTH_LINES do
			local p, q = MOTH[l[1]], MOTH[l[2]]
			local from, to = V(b.x + p[1] * 1.4, 4.6 + p[2] * 0.8, b.z + s * (b.d / 2 - 0.65)), V(b.x + q[1] * 1.4, 4.6 + q[2] * 0.8, b.z + s * (b.d / 2 - 0.65))
			Kit.block(parent, "Line", V(0.18, 0.18, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), Palette.Lining, { shadow = false })
		end
		for k, p in MOTH do
			Kit.ball(parent, "Star", if k == 1 then 0.9 else 0.6, CF(b.x + p[1] * 1.4, 4.6 + p[2] * 0.8, b.z + s * (b.d / 2 - 0.65)), STAR, { material = Neon, shadow = false })
		end
	end
end

local function pillar(parent: Instance, b: Room.Block)
	-- (Round, with flutes down it, on a square foot as wide as it blocks.)
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 110)
	local c = CF(b.x, 0, b.z)
	Kit.cylinder(parent, "Pillar", b.w - 0.7, b.h, c * CF(0, b.h / 2, 0), BODY, { solid = true })
	for k = 0, 7 do
		Kit.block(small, "Flute", V(0.5, b.h - 4.6, 0.5), c * A(0, k * math.pi / 4, 0) * CF(0, b.h / 2 + 0.2, (b.w - 0.7) / 2), PALE, SOFT)
	end
	Kit.block(parent, "PillarFoot", V(b.w, 1.4, b.d), c * CF(0, 0.7, 0), PALE, { solid = true, shadow = false })
	Kit.cylinder(parent, "PillarFoot", b.w + 0.1, 0.9, c * CF(0, 1.7, 0), Palette.Slate, SOFT)
	Kit.cylinder(parent, "PillarBand", b.w - 0.2, 0.4, c * CF(0, 2.3, 0), GOLD, GILT)
	Kit.cylinder(parent, "PillarBand", b.w - 0.2, 0.4, c * CF(0, b.h - 2, 0), GOLD, GILT)
	Kit.cylinder(parent, "PillarHead", b.w + 0.4, 0.9, c * CF(0, b.h - 1.3, 0), PALE, SOFT)
	Kit.block(parent, "PillarCap", V(b.w + 0.8, 0.9, b.d + 0.8), c * CF(0, b.h - 0.4, 0), Palette.Slate, SOFT)
	Kit.block(parent, "PillarCap", V(b.w + 1, 0.3, b.d + 1), c * CF(0, b.h - 0.1, 0), GOLD, GILT)
	Kit.cylinder(parent, "LampFoot", 1.8, 0.6, c * CF(0, b.h + 0.3, 0), GOLD, GILT)
	local top = c * CF(0, b.h + 2.1, 0)
	Kit.light(Kit.ball(parent, "PillarLamp", 3, top, Palette.Warm, LIT), Palette.Warm, 1.3, 28)
	Kit.ring(parent, "LampRing", 5, 0.36, 0.36, top * A(math.rad(22), 0, math.rad(16)), { GOLD }, 12, GILT)
end

local function low(parent: Instance, b: Room.Block)
	Kit.block(parent, "Low", V(b.w, b.h - 0.5, b.d), CF(b.x, (b.h - 0.5) / 2, b.z), BODY, { solid = true })
	Kit.block(parent, "LowTop", V(b.w + 0.5, 0.6, b.d + 0.5), CF(b.x, b.h - 0.3, b.z), PALE, { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "LowLine", V(b.w + 0.3, 0.3, b.d + 0.3), CF(b.x, b.h - 0.75, b.z), GOLD, GILT)
	Kit.block(parent, "LowFoot", V(b.w + 0.4, 0.7, b.d + 0.4), CF(b.x, 0.35, b.z), Palette.Slate, SOFT)
	-- Panels along each side, a gold stud in the middle of each.
	local small = Scenery.small(parent, V(b.x, b.h / 2, b.z), 100)
	local across = b.w >= b.d
	local long, deep = math.max(b.w, b.d), math.min(b.w, b.d)
	local n = math.max(1, math.floor(long / 6 + 0.5))
	for _, side in { 0, math.pi } do
		local row = CF(b.x, (b.h - 0.4) / 2, b.z) * A(0, side + (if across then 0 else math.pi / 2), 0)
		for k = 1, n do
			local at = row * CF((k - (n + 1) / 2) * long / n, 0, -deep / 2)
			Kit.block(small, "LowPanel", V(long / n - 1.2, math.max(0.6, b.h - 2.6), 0.3), at, Palette.SlateLight, SOFT)
			Kit.block(small, "LowStud", V(0.7, 0.7, 0.5), at * A(0, 0, math.rad(45)), GOLD, GILT)
		end
	end
end

-- Beyond the walls: cloud below, a great moon, and small islands with domes of their own.
local function sky(parent: Instance)
	local random = Random.new(23)
	for k = 1, 16 do
		local a = k / 16 * math.pi * 2
		local far = random:NextNumber(180, 340)
		Scenery.cloud(parent, V(math.cos(a) * far, random:NextNumber(-60, -20), math.sin(a) * far), random:NextNumber(38, 66), rgb(112, 112, 172):Lerp(rgb(150, 146, 204), random:NextNumber(0, 1)))
	end
	local moon = CF(-210, 150, -330)
	Kit.ball(parent, "GreatMoon", 96, moon, rgb(232, 232, 250), { material = Neon, shadow = false })
	for _, c in { { 14, 16, 22 }, { -18, -8, 16 }, { 6, -22, 12 }, { -10, 22, 10 } } do
		local out = (CFrame.lookAt(moon.Position, V(0, 0, 0)) * V(c[1], c[2], -40)) - moon.Position
		Kit.ball(parent, "Crater", c[3], CF(moon.Position + out.Unit * 42), rgb(206, 208, 234), { material = Neon, shadow = false })
	end
	-- (A ringed world on the other side of the sky from the moon: between them you always know which
	-- way you're facing.)
	local world = CF(330, 130, 40) * A(math.rad(24), 0, math.rad(16))
	Kit.ball(parent, "World", 84, world, rgb(176, 132, 196), { shadow = false })
	Kit.cylinder(parent, "WorldBand", 84.6, 9, world * CF(0, 7, 0), rgb(206, 168, 206), { shadow = false })
	Kit.cylinder(parent, "WorldRing", 176, 0.6, world, rgb(226, 200, 158), { fade = 0.25, shadow = false })
	Kit.cylinder(parent, "WorldRing", 142, 1, world, rgb(150, 124, 172), { fade = 0.1, shadow = false })
	Kit.ball(parent, "WorldMoon", 14, world * CF(-70, 34, -60), rgb(196, 206, 240), { shadow = false })
	for k = 1, 5 do
		local a = k / 5 * math.pi * 2 + 0.2
		local far = 205 + (k % 3) * 36
		local c = CF(math.cos(a) * far, 2 + (k * 17) % 36, math.sin(a) * far) * A(0, a, 0)
		Kit.cylinder(parent, "Isle", 38, 4, c, Palette.SlateLight, { shadow = false })
		Kit.cylinder(parent, "IsleUnder", 27, 8, c * CF(0, -6, 0), Palette.Slate, { shadow = false })
		Kit.cylinder(parent, "IsleUnder", 14, 9, c * CF(2, -14, 0), Palette.Deep, { shadow = false })
		Kit.cylinder(parent, "Keep", 18, 14, c * CF(0, 9, 0), BODY, { shadow = false })
		Kit.ball(parent, "KeepDome", 18, c * CF(0, 16.4, 0), Palette.Slate, { shadow = false })
		Kit.cylinder(parent, "KeepBand", 19.4, 1, c * CF(0, 15.8, 0), GOLD, { shadow = false })
		for n = -1, 1 do
			Kit.block(parent, "Window", V(0.8, 6, 2.6), c * A(0, n * 0.7, 0) * CF(-9, 9, 0), Palette.Warm, { material = Neon, shadow = false })
		end
		Scenery.pine(parent, c * CF(-12, 1, 10), 1.5)
	end
end

function Observatory.build(folder: Instance)
	floor(folder)
	walls(folder)
	for _, b in Room.Blocks do
		if b.look == "globe" then
			globe(folder, b)
		elseif b.look == "screen" then
			screen(folder, b)
		elseif b.look == "pillar" then
			pillar(folder, b)
		elseif b.look == "dais" then
			deck(folder, b, false)
			Kit.ring(folder, "Inlay", 25, 0.5, 0.12, CF(0, b.h + 0.06, 0), { GOLD }, 24, { shadow = false })
		elseif b.look == "terrace" then
			deck(folder, b, true)
		elseif b.look == "stars" then
			deck(folder, b, true)
			local out = math.sign(b.z)
			star(folder, CF(b.x, b.h + 0.05, b.z), 5)
			for _, x in { -10, 10 } do
				telescope(folder, CF(b.x + x, b.h, b.z + out * 6.6) * A(0, if out > 0 then math.pi else 0, 0) * A(0, math.rad(x * 2), 0))
			end
		else
			low(folder, b)
		end
	end
	-- (Motes of starlight, rising off the floor.)
	Air.drift(folder, "Stars", V(0, 9, 0), V(Room.SIZE - 20, 16, Room.SIZE - 20), rgb(190, 208, 255))
	sky(folder)
end

return Observatory
