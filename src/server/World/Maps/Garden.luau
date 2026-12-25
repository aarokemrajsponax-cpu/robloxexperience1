--!strict
-- The Garden: a walled garden in the sky by day. Clipped hedges in flower, white stone and gold, a
-- paved court with water round it, blossom trees, and lanterns along the walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Gadgets = require(script.Parent.Parent.Gadgets)
local Scenery = require(script.Parent.Parent.Scenery)

local Garden = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LEAF = Palette.Leaf
local STONE, PALE = Palette.Lilac, Palette.Trim

Garden.theme = {
	base = STONE,
	trim = PALE,
	stairs = { Palette.Lilac, shade(Palette.Lilac, 0.08) },
	runner = Palette.Slate,
	under = Palette.StoneDark,
	mark = Palette.White,
} :: Gadgets.Theme

-- Grass in two near greens, a paved court round the middle, and a path in from either end.
local function floor(parent: Instance)
	local S = Room.SIZE
	local solid = Kit.block(parent, "Ground", V(S + 8, 4, S + 8), CF(0, -2.05, 0), Palette.Earth, { solid = true })
	solid.CastShadow = false
	local T = 16
	local n = S / T
	local mid = (n - 1) / 2
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			local x, z = -S / 2 + T / 2 + i * T, -S / 2 + T / 2 + k * T
			local paved = i == mid or (math.abs(i - mid) <= 2 and math.abs(k - mid) <= 2)
			local even = (i + k) % 2 == 0
			local colour = if paved then (if even then Palette.Path else Palette.PathLight) elseif even then Palette.Grass else Palette.GrassLight
			Kit.block(parent, "Tile", V(T, 1, T), CF(x, -0.5, z), colour, { studs = "T", solid = true, shadow = false })
		end
	end
	-- A kerb round the paving, and a narrow channel of water inside it.
	local function strip(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Kerb", V(w, 0.24, d), CF(x, 0.02, z), PALE, { shadow = false })
	end
	local function water(x: number, z: number, w: number, d: number)
		Kit.block(parent, "Channel", V(w + 0.8, 0.14, d + 0.8), CF(x, 0.02, z), PALE, { shadow = false })
		Kit.block(parent, "Water", V(w, 0.18, d), CF(x, 0.03, z), Palette.Water, { shine = 0.12, shadow = false })
	end
	for _, s in { -1, 1 } do
		strip(s * 40, 0, 1, 80)
		for _, t in { -1, 1 } do
			strip(t * 24, s * 40, 33, 1)
			strip(t * 8, s * 64, 1, 48)
			water(t * 36, s * 23, 2, 26)
			water(t * 24.5, s * 37, 21, 2)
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
		Kit.block(parent, "Wall", V(S + 6, 5.4, 3), turn * CF(0, 2.7, z), STONE, { studs = "FK", solid = true })
		Kit.block(parent, "Foot", V(S + 6, 1.2, 3.6), turn * CF(0, 0.5, z), Palette.StoneDark, { shadow = false })
		Kit.block(parent, "Cap", V(S + 6, 0.8, 4), turn * CF(0, 5.8, z), PALE, { solid = true, shadow = false })
		Kit.block(parent, "Hedge", V(S + 10, 9, 4), turn * CF(0, 4.6, z - 3.6), LEAF, { studs = "K", shadow = false })
		Kit.block(parent, "HedgeTop", V(S + 11, 1.2, 5), turn * CF(0, 9.4, z - 3.6), shade(LEAF, 0.12), { studs = "T", shadow = false })
		for k = 0, 5 do
			local x = -S / 2 + 8 + k * 32
			Kit.block(parent, "Pier", V(3.4, 7.4, 4.2), turn * CF(x, 3.7, z), PALE, { shadow = false })
			Kit.block(parent, "PierCap", V(4.2, 0.7, 5), turn * CF(x, 7.6, z), Palette.Slate, { shadow = false })
			Kit.block(parent, "Lantern", V(1.6, 2, 1.6), turn * CF(x, 9, z), Palette.Warm, { material = Neon, shadow = false })
			Kit.block(parent, "LanternCap", V(2.2, 0.5, 2.2), turn * CF(x, 10.2, z), Palette.Slate, { shadow = false })
			-- (Flowers in the hedge, between the piers.)
			for m = 1, if k < 5 then 4 else 0 do
				Kit.block(parent, "Flower", V(1.3, 1.3, 0.5), turn * CF(x + m * 6.4, 7.7 + ((k + m) % 2) * 0.8, z - 1.5) * A(0, 0, m + k), if (k + m) % 3 == 0 then Palette.Blossom else Palette.Cream, { shadow = false })
			end
		end
		local air = Kit.block(parent, "Air", V(S + 6, Room.WALL, 3), turn * CF(0, Room.WALL / 2, z), Palette.White, { fade = 1, solid = true, shadow = false })
		air.CanQuery = false
		-- A tower at each corner, with a slate roof and a banner.
		local corner = turn * CF(z, 0, z)
		Kit.octagon(parent, "Tower", 10, 17, corner * CF(0, 8.5, 0), PALE, { solid = true })
		Kit.octagon(parent, "TowerBand", 10.8, 1.2, corner * CF(0, 7.4, 0), Palette.Gold, { shadow = false })
		Kit.octagon(parent, "TowerLip", 12, 1, corner * CF(0, 17.4, 0), Palette.Gold, { shadow = false })
		for r = 0, 2 do
			Kit.octagon(parent, "Roof", 11.6 - r * 3.9, 3.4, corner * CF(0, 19.4 + r * 3.2, 0), if r % 2 == 0 then Palette.Slate else Palette.SlateLight, { shadow = false })
		end
		Kit.cylinder(parent, "Pole", 0.4, 7, corner * CF(0, 31, 0), Palette.Gold, { shadow = false })
		Kit.block(parent, "Flag", V(6, 3, 0.25), corner * CF(3.2, 32.4, 0), Palette.Violet, { shadow = false })
		for _, t in { 0, math.pi / 2 } do
			Kit.block(parent, "TowerWindow", V(2, 4.4, 0.6), corner * A(0, t + math.pi, 0) * CF(0, 12, -5), Palette.Warm, { material = Neon, shadow = false })
		end
	end
end

-- A raised floor: a stone body with piers and sunk panels, a lip round the top, and what it's topped with.
local function deck(parent: Instance, b: Room.Block, top: Color3, side: Color3, lip: Color3, base: number?, panel: Color3?, pier: Color3?)
	local from = base or 0
	local high = b.h - from
	Kit.block(parent, "Deck", V(b.w, high, b.d), CF(b.x, (b.h + from) / 2, b.z), side, { solid = true })
	Kit.block(parent, "Top", V(b.w - 2, 0.3, b.d - 2), CF(b.x, b.h - 0.1, b.z), top, { studs = "T", solid = true, shadow = false })
	for _, s in { -1, 1 } do
		Kit.block(parent, "Lip", V(b.w + 0.6, 0.9, 1.3), CF(b.x, b.h - 0.4, b.z + s * (b.d / 2 - 0.4)), lip, { solid = true, shadow = false })
		Kit.block(parent, "Lip", V(1.3, 0.9, b.d + 0.6), CF(b.x + s * (b.w / 2 - 0.4), b.h - 0.4, b.z), lip, { solid = true, shadow = false })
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
				Kit.block(parent, "Panel", V((wide - 1.4) / n - 2.6, high * 0.42, 0.3), c * CF(-wide / 2 + 0.7 + (k - 0.5) * (wide - 1.4) / n, high * 0.48, -deep / 2 - 0.1), panel, { shadow = false })
			end
		end
	end
end

local function hedge(parent: Instance, b: Room.Block)
	Kit.block(parent, "HedgeFoot", V(b.w + 0.8, 1.6, b.d + 0.8), CF(b.x, 0.8, b.z), PALE, { shadow = false })
	Kit.block(parent, "Hedge", V(b.w, b.h, b.d), CF(b.x, b.h / 2, b.z), LEAF, { studs = "FKLR", solid = true })
	Kit.block(parent, "HedgeTop", V(b.w + 1.2, 1.4, b.d + 1.2), CF(b.x, b.h + 0.3, b.z), shade(LEAF, 0.12), { studs = "T", solid = true, shadow = false })
	for k = 0, 4 do
		local z = b.z - b.d / 2 + 2.4 + k * (b.d - 4.8) / 4
		Kit.ball(parent, "Topiary", if k % 2 == 0 then 5.4 else 3.8, CF(b.x, b.h + 2, z), shade(LEAF, if k % 2 == 0 then 0.1 else 0.04), { shadow = false })
	end
	for _, s in { -1, 1 } do
		for k = 0, 4 do
			local z = b.z - b.d / 2 + 1.8 + k * (b.d - 3.6) / 4
			Kit.block(parent, "Flower", V(0.4, 1.2, 1.2), CF(b.x + s * (b.w / 2 + 0.1), 3.4 + (k * 5) % 9, z) * A(k, 0, 0), if k % 3 == 0 then Palette.Blossom else Palette.Cream, { shadow = false })
		end
	end
end

-- The secret way through: it looks like more hedge, and you can walk right in.
local function secret(parent: Instance, x: number)
	for _, s in { -1, 1 } do
		Kit.block(parent, "Secret", V(0.8, 14, 8), CF(x + s * 5.6, 7, 0), shade(LEAF, 0.05), { studs = "LR", shadow = false })
	end
	Kit.block(parent, "SecretTop", V(13, 1.6, 9), CF(x, 14.4, 0), shade(LEAF, 0.12), { studs = "T", solid = true, shadow = false })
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
	Kit.cylinder(parent, "TreeSoil", 4.4 * size, 1.5, at * CF(0, 0.75, 0), Palette.Earth, { shadow = false })
	Scenery.tree(parent, at, size, colour)
end

local function flowerbed(parent: Instance, at: Vector3, colour: Color3, turn: number)
	local c = CF(at) * A(0, turn, 0)
	Kit.block(parent, "Bed", V(7, 0.5, 2.6), c * CF(0, 0.2, 0), Palette.Earth, { shadow = false })
	Kit.block(parent, "Leaves", V(6.2, 0.9, 1.8), c * CF(0, 0.7, 0), shade(LEAF, 0.06), { studs = "T", shadow = false })
	for k = 0, 3 do
		Kit.block(parent, "Bloom", V(1, 0.6, 1), c * CF(-2.4 + k * 1.6, 1.3, (k % 2) * 0.7 - 0.35) * A(0, k * 2, 0), if k % 2 == 0 then colour else Palette.White, { shadow = false })
	end
end

-- Beyond the walls: cloud below and all round, and floating islands with trees and small towers.
local function sky(parent: Instance)
	local random = Random.new(11)
	for k = 1, 18 do
		local a = k / 18 * math.pi * 2
		local far = random:NextNumber(170, 330)
		Scenery.cloud(parent, V(math.cos(a) * far, random:NextNumber(-46, -8), math.sin(a) * far), random:NextNumber(34, 62), shade(Palette.Cloud, random:NextNumber(0, 0.6)))
	end
	for k = 1, 6 do
		local a = k / 6 * math.pi * 2 + 0.35
		local far = 215 + (k % 3) * 34
		local at = V(math.cos(a) * far, 4 + (k * 13) % 34, math.sin(a) * far)
		local c = CF(at) * A(0, a, 0)
		Kit.octagon(parent, "Isle", 40, 4, c, Palette.Grass, { shadow = false })
		Kit.octagon(parent, "IsleUnder", 31, 8, c * CF(0, -6, 0), Palette.Stone, { shadow = false })
		Kit.octagon(parent, "IsleUnder", 18, 9, c * CF(0, -14, 0), Palette.StoneDark, { shadow = false })
		if k % 2 == 0 then
			Kit.octagon(parent, "Keep", 12, 26, c * CF(4, 15, 0), PALE, { shadow = false })
			for r = 0, 2 do
				Kit.octagon(parent, "Roof", 15 - r * 5, 5, c * CF(4, 29.4 + r * 4.8, 0), if r % 2 == 0 then Palette.Slate else Palette.SlateLight, { shadow = false })
			end
			Kit.block(parent, "Window", V(1, 7, 3), c * CF(-2.4, 18, 0), Palette.Warm, { material = Neon, shadow = false })
		else
			Scenery.tree(parent, c * CF(6, 2, 0), 2, Palette.Blossom, false)
		end
		Scenery.tree(parent, c * CF(-9, 2, 7), 1.3, LEAF, false)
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
					Kit.block(folder, "Post", V(1.4, 3.4, 1.4), CF(x * (b.w / 2 - 0.7), b.h + 1.7, z * (b.d / 2 - 0.7)), PALE, { shadow = false })
					Kit.block(folder, "PostLamp", V(1.6, 1.8, 1.6), CF(x * (b.w / 2 - 0.7), b.h + 4.3, z * (b.d / 2 - 0.7)), Palette.Warm, { material = Neon, shadow = false })
					Kit.block(folder, "PostCap", V(2.2, 0.5, 2.2), CF(x * (b.w / 2 - 0.7), b.h + 5.4, z * (b.d / 2 - 0.7)), Palette.Slate, { shadow = false })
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
			Kit.block(folder, "FenceSoil", V(b.w - 1.4, 0.5, b.d - 1.4), CF(b.x, b.h, b.z), LEAF, { shadow = false })
			local long, n = math.max(b.w, b.d), 5
			for k = 0, n - 1 do
				local along = -long / 2 + 1.6 + k * (long - 3.2) / (n - 1)
				Kit.block(folder, "Bloom", V(1, 0.7, 1), CF(b.x + (if b.w >= b.d then along else 0), b.h + 0.5, b.z + (if b.w >= b.d then 0 else along)) * A(0, k, 0), if k % 2 == 0 then Palette.Blossom else Palette.Cream, { shadow = false })
			end
		end
	end
	secret(folder, 50)
	secret(folder, -50)
	for k, f in { { 26, 85 }, { 50, 85 }, { 72, 85 }, { 22, -85 }, { -52, 85 }, { 30, 74 } } do
		for _, s in { -1, 1 } do
			flowerbed(folder, V(f[1] * s, 0, f[2] * s), if k % 2 == 0 then Palette.Yellow else Palette.Blossom, 0)
		end
	end
	for _, f in { { 85, 10 }, { 85, 46 }, { 85, -46 } } do
		for _, s in { -1, 1 } do
			flowerbed(folder, V(f[1] * s, 0, f[2] * s), Palette.Blossom, math.pi / 2)
		end
	end
	sky(folder)
end

return Garden
