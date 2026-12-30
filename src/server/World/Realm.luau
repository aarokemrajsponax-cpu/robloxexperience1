--!strict
-- Builds the Monarch's Domain, where Vespera is fought: a great round floor under the open night,
-- her palace on one side and a garden terrace on the other, giant lit flowers, willows, crystals and
-- islands afloat in a violet mist. Placed from Shared/Domain; what moves is moved by each screen
-- (client/Views/DomainView), which also brings the palace's own wings and the moonblooms.
--
-- Parts that a screen looks for say so: Slab (the outside of the floor, which falls away), Fall
-- (water), Bob (things afloat), Lamp (lit things, whose light follows the battle).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Domain = require(ReplicatedStorage.Shared.Domain)
local Finish = require(ReplicatedStorage.Shared.Finish)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Scenery = require(script.Parent.Scenery)

local Realm = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local shade = Palette.shade
local LIT: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local GILT: Kit.Look = { shine = 0.18, shadow = false }

local C = {
	stone = rgb(78, 66, 124),
	stoneLight = rgb(92, 80, 142),
	dark = rgb(44, 36, 80),
	pale = rgb(206, 198, 232),
	gold = rgb(214, 176, 100),
	teal = rgb(92, 224, 226),
	violet = rgb(160, 108, 246),
	petal = rgb(150, 96, 222),
	petalTeal = rgb(66, 158, 190),
	leaf = rgb(40, 104, 112),
	moss = rgb(52, 116, 118),
	water = rgb(120, 226, 240),
	trunk = rgb(66, 48, 84),
}

local slabs: { BasePart } = {}
local airOut: { BasePart }, airIn: { BasePart } = {}, {}

-- A place in the Domain, turned to face its middle.
local function place(turn: number, far: number, y: number?): CFrame
	local a = math.rad(turn) -- (0 is where people come in)
	local at = Domain.CENTRE + V(math.sin(a) * far, y or 0, math.cos(a) * far)
	return CFrame.lookAt(at, V(Domain.CENTRE.X, at.Y, Domain.CENTRE.Z))
end

local function flower(parent: Instance, foot: CFrame, high: number, size: number, colour: Color3, lit: boolean?)
	local m = Kit.model(parent, "Flower")
	local bend = V(0, high, -high * 0.12)
	local mid = V(0, high * 0.5, high * 0.05)
	for _, s in { { V(0, 0, 0), mid }, { mid, bend } } do
		local a, b = foot * s[1], foot * s[2]
		Kit.egg(m, "Stem", V(size * 0.16, size * 0.16, (b - a).Magnitude * 1.1), CFrame.lookAt((a + b) / 2, b, foot.LookVector), C.leaf, SOFT)
	end
	for _, side in { -1, 1 } do
		Kit.egg(m, "Leaf", V(size * 0.5, size * 0.08, size * 1.3), foot * CF(side * size * 0.45, high * 0.42, 0) * A(0.5, side * 1.2, side * 0.4), C.moss, SOFT)
	end
	-- (The head leans towards the middle, so it's seen from the floor.)
	local head = foot * CF(bend) * A(math.rad(-38), 0, 0)
	for k = 0, 7 do
		Kit.egg(m, "Petal", V(size * 0.62, size * 1.15, size * 0.14), head * A(0, k * math.pi / 4, 0) * A(math.rad(-66), 0, 0) * CF(0, size * 0.62, 0), if k % 2 == 0 then colour else shade(colour, 0.14), SOFT)
	end
	for k = 0, 4 do
		Kit.egg(m, "Petal", V(size * 0.44, size * 0.8, size * 0.12), head * A(0, k * math.pi * 2 / 5 + 0.3, 0) * A(math.rad(-34), 0, 0) * CF(0, size * 0.42, 0), shade(colour, 0.34), SOFT)
	end
	local heart = Kit.ball(m, "Heart", size * 0.42, head * CF(0, size * 0.2, 0), if colour == C.petal then C.teal else rgb(255, 226, 150), LIT)
	heart:SetAttribute("Lamp", 1)
	if lit then
		Kit.light(heart, heart.Color, 1.4, 34)
	end
end

-- A willow: round heads of leaves, with strings of light hanging from them.
local function willow(parent: Instance, at: CFrame, size: number, colour: Color3)
	Kit.block(parent, "Trunk", V(1.8, 11, 1.8) * size, at * CF(0, 5.5 * size, 0) * A(0, 0, 0.08), C.trunk, SOFT)
	for k, b in { { 0, 13, 0, 9.4 }, { 3.6, 11.4, 1, 6.6 }, { -3.4, 11.8, -1, 6.8 } } do
		Kit.egg(parent, "Leaves", V(b[4], b[4] * 0.72, b[4]) * size, at * CF(V(b[1], b[2], b[3]) * size), shade(colour, k * 0.06), SOFT)
	end
	for k = 0, 4 do
		local a = k * 1.35
		local long = (3.4 + k % 3) * size
		local s = Kit.egg(parent, "Strand", V(0.3 * size, long, 0.3 * size), at * CF(math.sin(a) * 4 * size, 10.2 * size - long / 2, math.cos(a) * 3.6 * size), if k % 2 == 0 then C.teal else shade(C.violet, 0.3), LIT)
		s:SetAttribute("Lamp", 1)
	end
end

local function crystals(parent: Instance, at: CFrame, size: number, colour: Color3)
	for k, s in { { 0, 0, 6.4, 0.06, 0 }, { 1.5, 0.4, 4, -0.34, 0.2 }, { -1.4, 0.3, 4.6, 0.3, -0.3 }, { 0.3, -1.3, 3, 0.1, 0.5 } } do
		local cf = at * CF(s[1] * size, 0, s[2] * size) * A(s[5], k, s[4]) * CF(0, s[3] * size * 0.42, 0)
		Kit.block(parent, "Crystal", V(1.3 - k * 0.12, s[3], 1.3 - k * 0.12) * size, cf * A(0, math.rad(45), 0), if k % 2 == 1 then colour else shade(colour, 0.3), { material = Enum.Material.Glass, fade = 0.12, shine = 0.2, shadow = false })
	end
	local heart = Kit.egg(parent, "Heart", V(1.6, 3, 1.6) * size, at * CF(0, 1.4 * size, 0), shade(colour, 0.35), LIT)
	heart:SetAttribute("Lamp", 1)
end

-- Rock below, moss on top. The middle of its top is at `at`.
local function isle(parent: Instance, at: CFrame, across: number)
	Kit.cylinder(parent, "Top", across, 2, at * CF(0, -1, 0), C.moss, SOFT)
	Kit.cylinder(parent, "Rock", across * 0.9, across * 0.16, at * CF(0, -across * 0.08 - 1.9, 0), shade(C.dark, 0.12), SOFT)
	Kit.egg(parent, "Rock", V(across * 0.96, across * 0.84, across * 0.92), at * CF(0, -across * 0.44 - 2, 0), C.dark, SOFT)
	Kit.egg(parent, "Rock", V(across * 0.44, across * 0.9, across * 0.4), at * CF(across * 0.1, -across * 0.7, 0), shade(C.dark, 0.08), SOFT)
end

local function fall(parent: Instance, at: CFrame, wide: number, long: number)
	for n = -1, 1 do
		local f = Kit.block(parent, "Fall", V(wide * 0.36, long, 0.8), at * CF(n * wide * 0.32, -long / 2, math.abs(n) * 0.5), shade(C.water, 0.1 + (n + 1) * 0.12), { material = Enum.Material.Neon, fade = 0.35, shadow = false })
		f:SetAttribute("Fall", n)
	end
	Kit.egg(parent, "Spray", V(wide * 1.5, wide * 0.7, wide * 1.1), at * CF(0, -long, 0), Palette.White, { fade = 0.6, shadow = false })
end

---------------------------------------------------------------------------------------------------
-- The floor
---------------------------------------------------------------------------------------------------
local function floor(parent: Instance)
	local mid = CF(Domain.CENTRE)
	local inner, outer = Domain.INNER, Domain.RADIUS
	Kit.cylinder(parent, "Floor", inner * 2 + 1, 6, mid * CF(0, -3, 0), C.stone, { solid = true, shadow = false })
	Kit.egg(parent, "Under", V(inner * 1.9, 74, inner * 1.9), mid * CF(0, -40.5, 0), C.dark, SOFT)
	for k = 0, 6 do
		local a = k * 0.9
		Kit.egg(parent, "Root", V(10, 46 + (k % 3) * 14, 10), mid * CF(math.sin(a) * 30, -40, math.cos(a) * 30) * A(math.cos(a) * 0.2, 0, -math.sin(a) * 0.2), shade(C.dark, 0.06), SOFT)
	end
	local flat = { fade = 0, shadow = false }
	for _, r in { { 112, 1.6, C.pale }, { 105, 0.7, C.gold }, { 66, 0.9, C.stoneLight } } :: { { any } } do
		Kit.ring(parent, "Inlay", r[1], r[2], 0.1, mid * CF(0, 0.03, 0), { r[3] }, 48, flat)
	end
	-- A butterfly laid into the stone, facing whoever comes in.
	local art = Kit.model(parent, "Mosaic")
	for _, side in { -1, 1 } do
		local up, low = Wings.side(art, mid * CF(side * 0.8, 0, 2) * A(math.rad(-90), 0, 0), side, 25, { edge = C.dark, near = rgb(104, 80, 168), far = rgb(74, 122, 168), spot = C.gold, eye = C.teal }, 2)
		for _, half in { up, low } do
			for _, p in half.parts do
				-- (Pressed flat, the thicker on top.)
				if p:IsA("WedgePart") then
					p.Size = V(0.1, p.Size.Y, p.Size.Z)
				else
					p.Size = V(p.Size.X, p.Size.Y, 0.2 + p.Size.Z * 0.06)
				end
				p.CFrame = p.CFrame.Rotation + V(p.CFrame.X, Domain.CENTRE.Y + 0.06, p.CFrame.Z)
				p.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	Kit.egg(art, "Body", V(1.8, 0.4, 15), mid * CF(0, 0.06, 1.5), C.dark, SOFT)
	-- Where the moonblooms grow.
	for _, b in Domain.Blooms do
		Kit.cylinder(parent, "Bed", 11, 0.1, mid * CF(b) * CF(0, 0.05, 0), C.dark, SOFT)
		Kit.ring(parent, "BedRing", 11, 0.5, 0.16, mid * CF(b) * CF(0, 0.06, 0), { C.gold }, 16, GILT)
	end
	-- The outside of it: two dozen slabs, which fall away before the last phase.
	local count = 24
	local deep = outer - inner
	for k = 0, count - 1 do
		local cf = mid * A(0, (k + 0.5) / count * math.pi * 2, 0) * CF(0, 0, (inner + outer) / 2)
		local wide = 2 * outer * math.tan(math.pi / count) + 0.3
		local slab = Kit.block(parent, "Slab", V(wide, 5, deep + 1), cf * CF(0, -2.54 + (k % 2) * 0.05, 0), if k % 2 == 0 then C.stone else C.stoneLight, { studs = "T", solid = true, shadow = false })
		local kerb = Kit.block(parent, "Kerb", V(wide - 0.6, 1.1, 1.4), cf * CF(0, 0.3, deep / 2 - 0.9), C.pale, SOFT)
		local light = Kit.block(parent, "Rune", V(1, 0.1, deep * 0.5), cf * CF(0, 0.06, -1), C.violet, LIT)
		light:SetAttribute("Lamp", 1)
		for _, p in { slab, kerb, light } do
			p:SetAttribute("Slab", k)
		end
		table.insert(slabs, slab)
	end
	-- Walls nobody can see: round it all, and round what's left of it.
	for list, r in { [airOut] = outer - 0.5, [airIn] = inner - 0.5 } do
		for _, p in Kit.ring(parent, "Air", r * 2 + 3, 3, 70, mid * CF(0, 34, 0), { Palette.White }, 48, { fade = 1, solid = true, shadow = false }) do
			p.CanQuery = false
			p.CanCollide = list == airOut
			table.insert(list, p)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The terrace, where a group gathers
---------------------------------------------------------------------------------------------------
local function terrace(parent: Instance)
	local t = Domain.Terrace
	local mid = CF(Domain.CENTRE + t.at)
	Kit.block(parent, "Terrace", V(t.wide, 4, t.deep), mid * CF(0, -2, 0), C.stoneLight, { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "TerraceEdge", V(t.wide + 2, 1.4, t.deep + 2), mid * CF(0, -1, 0), C.pale, SOFT)
	Kit.egg(parent, "TerraceRock", V(t.wide * 0.96, 60, t.deep * 0.96), mid * CF(0, -34, 0), C.dark, SOFT)
	Kit.block(parent, "Path", V(10, 0.1, t.deep), mid * CF(0, 0.03, 0), C.stone, SOFT)
	for _, x in { -1, 1 } do
		Kit.block(parent, "PathEdge", V(0.6, 0.16, t.deep), mid * CF(x * 5, 0.05, 0), C.gold, GILT)
		-- Beds of flowers down the sides, a willow in the corner and lamps at the front.
		Kit.block(parent, "Bed", V(5, 1.6, t.deep - 8), mid * CF(x * (t.wide / 2 - 3.4), 0.8, 0), C.dark, { solid = true, shadow = false })
		for k = 0, 3 do
			flower(parent, mid * CF(x * (t.wide / 2 - 3.4), 1.4, -14 + k * 9.4) * A(0, if x > 0 then math.pi / 2 else -math.pi / 2, 0), 5 + (k % 2) * 2.4, 3.6, if (k + (x + 1) // 2) % 2 == 0 then C.petal else C.petalTeal)
		end
		willow(parent, mid * CF(x * (t.wide / 2 - 9), 0, t.deep / 2 - 5), 1.2, if x > 0 then rgb(104, 74, 160) else rgb(56, 116, 140))
		for n, z in { -t.deep / 2 + 2, 2 } do
			local at = mid * CF(x * 7.6, 0, z)
			Kit.block(parent, "LampPost", V(0.7, 8, 0.7), at * CF(0, 4, 0), C.gold, GILT)
			local bulb = Kit.egg(parent, "Bulb", V(2, 2.8, 2), at * CF(0, 9, 0), C.teal, LIT)
			bulb:SetAttribute("Lamp", 1)
			for k = 0, 3 do
				Kit.egg(parent, "BulbLeaf", V(1.1, 2.4, 0.24), at * CF(0, 7.8, 0) * A(0, k * math.pi / 2, 0) * A(math.rad(-30), 0, 0) * CF(0, 1, 0), C.petal, SOFT)
			end
			if n == 1 then
				Kit.light(bulb, C.teal, 1.2, 26)
			end
		end
		Kit.block(parent, "TerraceAir", V(2, 60, t.deep), mid * CF(x * (t.wide / 2 + 0.6), 30, 0), Palette.White, { fade = 1, solid = true, shadow = false }).CanQuery = false
		Kit.block(parent, "TerraceAir", V(t.wide, 60, 2), mid * CF(0, 30, x * (t.deep / 2 + 0.6)), Palette.White, { fade = 1, solid = true, shadow = false }).CanQuery = false
	end
	-- The way they came in: a ring of gold round a pool of light, like the gate's.
	local back = mid * CF(0, 9, t.deep / 2 - 1.2) * A(math.rad(90), 0, 0)
	Kit.ring(parent, "Door", 17, 1.8, 2, back, { C.stone, C.stoneLight }, 20, SOFT)
	Kit.ring(parent, "DoorGold", 15, 0.6, 2.4, back, { C.gold }, 20, GILT)
	local pool = Kit.cylinder(parent, "DoorPool", 14.4, 0.6, back, C.violet, { material = Enum.Material.Neon, fade = 0.25, shadow = false })
	pool:SetAttribute("Lamp", 1)
	-- Stones afloat, on the way to the floor.
	for k = 0, 4 do
		local at = CF(Domain.CENTRE + V(math.sin(k * 2.1) * 3, -0.6, t.at.Z - t.deep / 2 - 5 - k * 8))
		local top = Kit.cylinder(parent, "Step", 7.4 - (k % 2), 1.4, at, if k % 2 == 0 then C.stone else C.stoneLight, SOFT)
		local rock = Kit.egg(parent, "StepRock", V(6.4, 6, 6.4), at * CF(0, -2.6, 0), C.dark, SOFT)
		for _, p in { top, rock } do
			p:SetAttribute("Bob", k)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The palace
---------------------------------------------------------------------------------------------------
-- A dome like a flower in bud.
local function bud(parent: Instance, at: CFrame, across: number, high: number, petals: number)
	for k = 0, petals - 1 do
		local cf = at * A(0, k / petals * math.pi * 2, 0) * CF(0, 0, across * 0.3) * A(math.rad(-7), 0, 0)
		Kit.egg(parent, "Petal", V(across * 0.62, high, across * 0.34), cf * CF(0, high * 0.42, 0), if k % 2 == 0 then C.petal else shade(C.petal, -0.22), SOFT)
		Kit.egg(parent, "PetalVein", V(across * 0.05, high * 0.8, across * 0.1), cf * CF(0, high * 0.42, across * 0.15), C.gold, GILT)
	end
	Kit.egg(parent, "Spike", V(across * 0.1, high * 0.7, across * 0.1), at * CF(0, high * 1.02, 0), C.gold, GILT)
	local tip = Kit.ball(parent, "Tip", across * 0.17, at * CF(0, high * 1.34, 0), C.teal, LIT)
	tip:SetAttribute("Lamp", 1)
end

local function tower(parent: Instance, at: CFrame, across: number, high: number)
	Kit.cylinder(parent, "Tower", across, high + 40, at * CF(0, (high - 40) / 2, 0), C.stone, SOFT)
	for n, y in { 0.34, 0.68, 1 } do
		Kit.cylinder(parent, "Band", across + 1.6 + n * 0.4, 1.6, at * CF(0, high * y, 0), if n == 3 then C.pale else C.gold, GILT)
	end
	for n = 0, 1 do
		for k = -1, 1 do
			local w = Kit.egg(parent, "Window", V(across * 0.17, high * 0.17, 1), at * A(0, math.pi + k * 0.75, 0) * CF(0, high * (0.18 + n * 0.34), across / 2 - 0.1), C.teal, LIT)
			w:SetAttribute("Lamp", 1)
		end
	end
	bud(parent, at * CF(0, high + 1, 0), across * 1.15, across * 1.5, 6)
end

local function palace(parent: Instance)
	local m = Kit.model(parent, "Palace")
	-- (Built facing the floor: +Z.)
	local mid = CF(Domain.CENTRE + V(0, 0, -150))
	Kit.egg(m, "Rock", V(230, 110, 130), mid * CF(0, -62, 0), C.dark, SOFT)
	for n = 0, 5 do
		Kit.block(m, "Stair", V(46 - n * 2.4, 2, 6), mid * CF(0, n * 1.5 - 1.6, 62 - n * 4), if n % 2 == 0 then C.stoneLight else C.stone, SOFT)
	end
	Kit.block(m, "Court", V(130, 6, 46), mid * CF(0, 4, 20), C.stoneLight, SOFT)
	Kit.block(m, "CourtEdge", V(131, 1.2, 47), mid * CF(0, 6.6, 20), C.pale, SOFT)
	-- The great hall.
	Kit.octagon(m, "Hall", 58, 52, mid * CF(0, 32, -6), C.stone, SOFT)
	Kit.octagon(m, "HallBand", 60, 2, mid * CF(0, 58, -6), C.pale, SOFT)
	Kit.octagon(m, "HallGold", 60.6, 0.9, mid * CF(0, 55.6, -6), C.gold, GILT)
	bud(m, mid * CF(0, 58, -6), 58, 46, 10)
	-- Her door: arches one inside another, each a pair of leaves meeting at a point.
	local front = mid * CF(0, 6.4, 27.4)
	for n = 0, 3 do
		local wide, high = 26 - n * 4.6, 44 - n * 6
		for _, x in { -1, 1 } do
			Kit.block(m, "Jamb", V(2.2, high * 0.62, 2.4), front * CF(x * wide / 2, high * 0.31, -n * 0.8), if n % 2 == 0 then C.pale else C.gold, if n % 2 == 0 then SOFT else GILT)
			Kit.egg(m, "Arch", V(2.6, high * 0.52, 2.4), front * CF(x * wide * 0.27, high * 0.79, -n * 0.8) * A(0, 0, x * math.atan(wide * 0.5 / (high * 0.4))), if n % 2 == 0 then C.pale else C.gold, if n % 2 == 0 then SOFT else GILT)
		end
	end
	for _, d in { { 13, 22, 0.1 }, { 9, 30, 0 }, { 5, 36, -0.1 } } do
		local glow = Kit.egg(m, "Doorway", V(d[1] * 1.3, d[2] * 1.5, 1), front * CF(0, d[2] * 0.42, -2.6 + d[3]), C.teal, LIT)
		glow:SetAttribute("Lamp", 1)
	end
	-- Colonnades either side, and towers.
	for _, x in { -1, 1 } do
		for k = 0, 3 do
			local at = mid * CF(x * (20 + k * 9), 6, 38)
			Kit.cylinder(m, "Column", 2.8, 24, at * CF(0, 12, 0), C.pale, SOFT)
			Kit.cylinder(m, "ColumnTop", 4.6, 1.6, at * CF(0, 24.4, 0), C.gold, GILT)
			if k < 3 then
				local w = Kit.egg(m, "Window", V(4, 15, 0.8), mid * CF(x * (24.5 + k * 9), 17, 15.6), if k % 2 == 0 then C.violet else C.teal, LIT)
				w:SetAttribute("Lamp", 1)
			end
		end
		Kit.block(m, "Wall", V(34, 26, 10), mid * CF(x * 38, 19, 10), C.stone, SOFT)
		Kit.block(m, "Roof", V(38, 2.2, 32), mid * CF(x * 36, 32, 24), C.stoneLight, SOFT)
		Kit.block(m, "RoofEdge", V(39, 0.8, 33), mid * CF(x * 36, 33.2, 24), C.pale, SOFT)
		tower(m, mid * CF(x * 58, 0, 16), 17, 62)
		tower(m, mid * CF(x * 86, -4, -8), 13, 44)
		tower(m, mid * CF(x * 38, 0, -26), 14, 84)
		fall(m, mid * CF(x * 72, -2, 36), 14, 70)
		crystals(m, mid * CF(x * 30, -2, 60), 1.9, C.violet)
	end
	-- The moon stands behind it all.
	local moon = Kit.ball(parent, "Moon", 190, CF(Domain.CENTRE + V(70, 170, -520)), rgb(206, 200, 246), LIT)
	moon:SetAttribute("Moon", true)
end

---------------------------------------------------------------------------------------------------
-- All around
---------------------------------------------------------------------------------------------------
local function round(parent: Instance)
	for k, f in {
		-- { turn, how far, from how low, how tall, how big }
		{ 36, 112, -34, 58, 17 }, { 62, 126, -40, 84, 24 }, { 88, 110, -34, 46, 15 }, { 112, 132, -40, 76, 21 }, { 134, 112, -34, 50, 14 },
		{ -36, 114, -34, 50, 15 }, { -60, 128, -40, 90, 25 }, { -86, 112, -34, 44, 16 }, { -110, 134, -40, 70, 20 }, { -134, 112, -34, 54, 15 },
	} do
		flower(parent, place(f[1], f[2], f[3]), f[4], f[5], if k % 2 == 0 then C.petalTeal else C.petal, k % 3 == 1)
	end
	for k, f in {
		-- { turn, how far, how high, how wide }: islands
		{ 47, 158, 8, 40 }, { 76, 186, 38, 34 }, { 101, 160, -6, 44 }, { 127, 190, 30, 36 },
		{ -47, 164, 4, 42 }, { -74, 182, 44, 32 }, { -98, 162, -4, 46 }, { -125, 188, 26, 38 },
	} do
		local at = place(f[1], f[2], f[3])
		isle(parent, at, f[4])
		willow(parent, at * CF(-f[4] * 0.18, 0, 1) * A(0, k, 0), 1.5, if k % 2 == 0 then rgb(104, 74, 160) else rgb(52, 118, 136))
		willow(parent, at * CF(f[4] * 0.2, 0, f[4] * 0.16) * A(0, k * 2, 0), 1.1, if k % 2 == 0 then rgb(52, 118, 136) else rgb(126, 82, 170))
		crystals(parent, at * CF(f[4] * 0.12, 0, -f[4] * 0.3), 1.1, if k % 2 == 0 then C.teal else C.violet)
		if k % 2 == 1 then
			fall(parent, at * CF(-f[4] * 0.08, -0.2, -f[4] * 0.49), 8, 70)
		end
	end
	for k = 0, 9 do
		crystals(parent, place(18 + k * 36, 92 + (k % 3) * 3, -7), 1.3 + (k % 3) * 0.3, if k % 2 == 0 then C.violet else C.teal)
	end
	-- The mist it all stands in.
	local mist = Kit.cylinder(parent, "Mist", 1600, 2, CF(Domain.CENTRE + V(0, -86, 0)), rgb(86, 66, 158), { fade = 0.05, shadow = false })
	mist:SetAttribute("Mist", true)
	local random = Random.new(11)
	for k = 1, 13 do
		local a = k / 13 * math.pi * 2
		local far = random:NextNumber(120, 330)
		Scenery.cloud(parent, Domain.CENTRE + V(math.sin(a) * far, random:NextNumber(-84, -64), math.cos(a) * far), random:NextNumber(50, 90), if k % 3 == 0 then rgb(96, 128, 190) else rgb(124, 100, 190))
	end
end

function Realm.build(parent: Instance): Model
	local folder = Kit.place("Domain")
	floor(folder)
	terrace(folder)
	palace(folder)
	round(folder)
	Finish.on(folder, "Realm")
	folder.Parent = parent
	return folder
end

-- How much of the floor there is to stand on (Services/Court says).
function Realm.reach(reach: number)
	local whole = reach >= Domain.RADIUS
	for _, p in slabs do
		p.CanCollide = whole
	end
	for _, p in airIn do
		p.CanCollide = not whole
	end
end

return Realm
