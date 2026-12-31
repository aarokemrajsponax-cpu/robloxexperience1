--!strict
-- Builds the lobby: a green island over the sea, the elevator to the arena in the middle, shops
-- round the plaza, and a base for each of eight players round the edge. Placed from Shared/Plot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Icon = require(ReplicatedStorage.Shared.Models.Icon)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Weapon = require(ReplicatedStorage.Shared.Models.Weapon)
local Base = require(script.Parent.Base)
local Scenery = require(script.Parent.Scenery)

local Lobby = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon
local Glass = Enum.Material.Glass
local C = Plot.CENTRE
local GILT: Kit.Look = { shine = 0.12, shadow = false }
local CLIFF = { Color3.fromRGB(122, 120, 144), Color3.fromRGB(140, 138, 160), Color3.fromRGB(106, 104, 130) }

-- Little things, kept together so a screen can put them away from afar: one group to each spot.
local function little(parent: Instance, at: CFrame): Model
	return Kit.group(parent:FindFirstChild("Small") or parent, "Small", at.Position, 120)
end

-- A waterfall over the edge, out of a pool between rocks.
local function waterfall(parent: Instance, turn: number, random: Random)
	local c = Plot.around(turn, Plot.ISLAND - 6)
	Kit.cylinder(parent, "PoolEdge", 24, 0.5, c * CF(0, -0.1, 12), CLIFF[2], { shadow = false })
	Kit.cylinder(parent, "Pool", 21, 0.5, c * CF(0, 0.02, 12), shade(Palette.Water, 0.25), { shine = 0.12, shadow = false })
	Kit.block(parent, "Stream", V(15.6, 0.5, 17), c * CF(0, -0.05, -1), shade(Palette.Water, 0.32), { shine = 0.12, shadow = false })
	Kit.block(parent, "Foam", V(15.8, 0.3, 1.8), c * CF(0, 0.22, -9), Palette.White, { fade = 0.2, shadow = false })
	for f = -1, 1 do
		local fall = Kit.block(parent, "Fall", V(5.4, 40, 1.4), c * CF(f * 5.2, -19.6, -9.4 - math.abs(f)), shade(Palette.Water, 0.4 + (f + 1) * 0.12), { material = Neon, fade = 0.25, shadow = false })
		fall:SetAttribute("Fall", f)
	end
	for _, x in { -6.4, 0.8, 6 } do
		Kit.egg(parent, "Spray", V(10, 7, 10), c * CF(x, -38.4, -12 - math.abs(x) * 0.3), Palette.White, { fade = 0.3, shadow = false })
	end
	for _, r in { { -11, -4, 8 }, { 11, -4, 7 }, { -13, 9, 5 }, { 13, 11, 5.6 }, { -7, 23, 3.4 }, { 8, 22.6, 4 } } do
		local size = r[3] :: number
		Scenery.rock(parent, c * CF(r[1], size * 0.2, r[2]) * A(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 3), random:NextNumber(-0.2, 0.2)), V(size, size * 0.9, size * 1.1), CLIFF[random:NextInteger(1, 3)])
	end
end

-- Mown grass, end to end, over tall grey cliffs, with the sea a long way down.
local function island(parent: Instance)
	local R = Plot.ISLAND
	local T = 16
	local n = math.floor(R / T)
	-- (A plain round top under the stripes gives the island its edge.)
	Kit.cylinder(parent, "Rim", R * 2, 3, CF(C + V(0, -1.56, 0)), Palette.Grass, { solid = true, shadow = false })
	Kit.cylinder(parent, "Earth", R * 2 - 12, 30, CF(C + V(0, -18, 0)), shade(CLIFF[1], -0.35), { shadow = false })
	for k = -n, n do
		local z = k * T
		local half = math.sqrt(math.max(0, (R - 3) ^ 2 - (math.abs(z) + T / 2) ^ 2))
		if half > 20 then
			Kit.block(parent, "Grass", V(half * 2, 3, T), CF(C + V(0, -1.5, z)), if k % 2 == 0 then Palette.Grass else Palette.GrassLight, { studs = "T", solid = true, shadow = false })
		end
	end
	local random = Random.new(5)
	local falls = { 22, 158, 202, 338 }
	-- The cliffs: tall columns under the edge, a broken shelf below them, and rocks standing in the sea.
	-- (Here and there one comes up through the grass, and the grass hangs over the rest.)
	for k = 0, 35 do
		local turn = k * 10 + random:NextNumber(-2, 2)
		local out = Plot.out(turn)
		local wet = false
		for _, f in falls do
			wet = wet or math.abs(turn - f) < 6
		end
		local high, wide = random:NextNumber(26, 40), random:NextNumber(32, 44)
		local up = if not wet and k % 3 == 1 then random:NextNumber(1.6, 5) else -2.6
		local at = C + out * (R - (if up > 0 then 3 else 7) + random:NextNumber(-3, 2)) + V(0, up - high / 2, 0)
		Scenery.rock(parent, CFrame.lookAt(at, at + out) * A(math.rad(random:NextNumber(-7, 3)), random:NextNumber(-0.25, 0.25), math.rad(random:NextNumber(-4, 4))), V(if up > 0 then wide * 0.6 else wide, high, 20), shade(CLIFF[k % 3 + 1], random:NextNumber(-0.06, 0.08)))
		if not wet then
			-- (A paler ledge part way down, with moss on it.)
			local ledge = C + Plot.out(turn + 4) * (R + random:NextNumber(0, 3)) + V(0, random:NextNumber(-22, -12), 0)
			local cf = CFrame.lookAt(ledge, ledge + out) * A(0, random:NextNumber(-0.4, 0.4), math.rad(random:NextNumber(-5, 5)))
			local w = random:NextNumber(12, 20)
			Scenery.rock(parent, cf, V(w, random:NextNumber(12, 18), 13), shade(CLIFF[(k + 2) % 3 + 1], 0.12))
			if k % 2 == 0 then
				Kit.egg(parent, "Leaves", V(w * 0.8, 3, 9), cf * CF(0, 7.4, -2), shade(Palette.Leaf, 0.1), { shadow = false })
			end
		end
		if k % 2 == 0 and not wet then
			local foot = C + out * (R + random:NextNumber(0, 5)) + V(0, -33, 0)
			Scenery.rock(parent, CFrame.lookAt(foot, foot + out) * A(math.rad(random:NextNumber(-10, 10)), random:NextNumber(-0.5, 0.5), 0), V(random:NextNumber(18, 32), random:NextNumber(10, 22), 22), shade(CLIFF[(k + 1) % 3 + 1], -0.14))
		end
		if not wet and k % 3 ~= 1 then
			local lip = C + out * (R - 5) + V(0, -1.85, 0)
			Kit.block(parent, "Grass", V(random:NextNumber(22, 30), 3.2, random:NextNumber(14, 19)), CFrame.lookAt(lip, lip + out) * A(0, random:NextNumber(-0.3, 0.3), 0), if k % 2 == 0 then Palette.GrassLight else Palette.Grass, { shadow = false })
		end
	end
	Kit.cylinder(parent, "Sea", 1800, 2, CF(C + V(0, -40, 0)), Palette.Water, { shine = 0.1, shadow = false })
	Kit.cylinder(parent, "Shallows", R * 2 + 130, 0.4, CF(C + V(0, -38.9, 0)), shade(Palette.Water, 0.2), { fade = 0.35, shadow = false })
	Kit.cylinder(parent, "Shallows", R * 2 + 74, 0.4, CF(C + V(0, -38.7, 0)), shade(Palette.Water, 0.36), { fade = 0.35, shadow = false })
	Kit.cylinder(parent, "Foam", R * 2 + 34, 0.4, CF(C + V(0, -38.5, 0)), shade(Palette.Water, 0.6), { fade = 0.3, shadow = false })
	-- A wall nobody can see, a little in from the edge.
	for _, p in Kit.ring(parent, "Air", R * 2 - 12, 2, 60, CF(C + V(0, 30, 0)), { Palette.White }, 48, { fade = 1, solid = true, shadow = false }) do
		p.CanQuery = false
	end
	for _, turn in falls do
		waterfall(parent, turn, random)
	end
	for k = 1, 14 do
		local out = Plot.out(k / 14 * 360 + 11)
		Scenery.cloud(parent, C + out * random:NextNumber(300, 460) + V(0, random:NextNumber(-34, 60), 0), random:NextNumber(34, 64), shade(Palette.Cloud, 0.7))
	end
end

local function paths(parent: Instance)
	-- The plaza: rounds of stone one inside another, with lines of gold let in, and a star with a point
	-- for every path. (Flat things on the ground lie each in its own layer.)
	Kit.cylinder(parent, "PlazaEdge", Plot.PLAZA * 2 + 4, 0.3, CF(C + V(0, 0.09, 0)), Palette.Slate, { solid = true, shadow = false })
	Kit.cylinder(parent, "Plaza", Plot.PLAZA * 2, 0.4, CF(C + V(0, 0.16, 0)), Palette.PathLight, { solid = true, shadow = false })
	local rounds: { { wide: number, name: string, colour: Color3 } } = {
		{ wide = 86, name = "PlazaLine", colour = Palette.Gold },
		{ wide = 85, name = "Plaza", colour = Palette.Path },
		{ wide = 78, name = "PlazaLine", colour = Palette.Slate },
		{ wide = 77, name = "Plaza", colour = Palette.PathLight },
	}
	for n, d in rounds do
		Kit.cylinder(parent, d.name, d.wide, 0.3, CF(C + V(0, 0.23 + n * 0.03, 0)), d.colour, { shadow = false })
	end
	for k = 0, Plot.COUNT do
		local c = CF(C + V(0, 0.52, 0)) * A(0, math.rad(k * 40), 0)
		local tip, foot = c * V(0, 0, 37), c * V(0, 0, 24)
		Kit.triangle(parent, "PlazaStar", tip, foot, c * V(-6, 0, 25.4), 0.1, shade(Palette.Violet, -0.36), { shadow = false })
		Kit.triangle(parent, "PlazaStar", tip, foot, c * V(6, 0, 25.4), 0.1, shade(Palette.Violet, -0.12), { shadow = false })
		-- (And between the points, a round of gold with a light in it.)
		local b = CF(C + V(0, 0.5, 0)) * A(0, math.rad(k * 40 + 20), 0) * CF(0, 0, 40.6)
		Kit.cylinder(parent, "PlazaLight", 2.6, 0.12, b, Palette.Gold, GILT)
		Kit.cylinder(parent, "PlazaLight", 1.7, 0.18, b, Palette.Warm, { material = Neon, shadow = false })
	end
	-- (Each path lies on a wider, paler one: its kerb.)
	Kit.ring(parent, "Road", Plot.ROAD * 2, 14, 0.4, CF(C + V(0, 0.14, 0)), { Palette.Path, Palette.PathLight }, 40, { studs = "T", solid = true, shadow = false })
	Kit.ring(parent, "Kerb", Plot.ROAD * 2, 15.6, 0.3, CF(C + V(0, 0.07, 0)), { Palette.Trim }, 40, { shadow = false })
	for k = 0, Plot.COUNT do
		local from, to = Plot.PLAZA - 2, if k == 0 then Plot.ISLAND + 4 else Plot.FRONT
		local c = Plot.around(k * 40, (from + to) / 2)
		Kit.block(parent, "Way", V(12, 0.4, to - from), c * CF(0, 0.08, 0), Palette.PathLight, { studs = "T", solid = true, shadow = false })
		Kit.block(parent, "Kerb", V(13.6, 0.3, to - from - 0.2), c * CF(0, 0.05, 0), Palette.Trim, { shadow = false })
		-- (A darker stone laid across, every so often.)
		for n = 0, 3 do
			Kit.block(parent, "WayLine", V(11, 0.1, 0.5), Plot.around(k * 40, 54 + n * 12) * CF(0, 0.26, 0), Palette.Slate, { shadow = false })
		end
	end
end

-- A pillar of light going up from the top of the elevator, fading as it goes: which way it is, and
-- where it takes you.
local function light(parent: Instance, from: Vector3, high: number)
	local part = Kit.block(parent, "Light", V(0.2, 0.2, 0.2), CF(from), Palette.Glow, { fade = 1, shadow = false })
	local ends = {}
	for k = 0, 1 do
		local a = Instance.new("Attachment")
		a.Name = if k == 0 then "Foot" else "Top"
		a.Position = V(0, k * high, 0)
		a.Parent = part
		ends[k] = a
	end
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = ends[0], ends[1]
	b.FaceCamera = true
	b.Segments = 1
	b.Width0, b.Width1 = 6, 14
	b.Color = ColorSequence.new(Palette.Glow, shade(Palette.Glow, 0.4))
	b.LightEmission, b.LightInfluence = 0.8, 0
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) })
	b.Parent = part
end

-- The elevator: an eight-sided tower of slate and blue glass, with a door on each of four sides.
local function elevator(parent: Instance)
	local m = Kit.model(parent, "Elevator")
	local mid = CF(C)
	for n, r in { 25, 23, 21 } do
		Kit.cylinder(m, "Step", r * 2, 0.5, mid * CF(0, 0.3 + n * 0.5, 0), if n % 2 == 1 then Palette.Trim else Palette.Lilac, { solid = true, shadow = false })
		Kit.cylinder(m, "StepGlow", r * 2 + 0.4, 0.14, mid * CF(0, 0.2 + n * 0.5, 0), Palette.Glow, { material = Neon, shadow = false })
	end
	local y = 2
	Kit.octagon(m, "Core", 28, 44, mid * CF(0, y + 22, 0), Palette.Slate, { solid = true })
	for _, h in { 3, 24 } do
		Kit.octagon(m, "CoreBand", 28.5, 0.7, mid * CF(0, y + h, 0), Palette.Gold, GILT)
	end
	Kit.octagon(m, "CoreFoot", 29.4, 2.4, mid * CF(0, y + 1.2, 0), Palette.Deep, { shadow = false })
	Kit.octagon(m, "Eave", 31, 1.4, mid * CF(0, y + 44.6, 0), Palette.Trim, { shadow = false })
	Kit.octagon(m, "EaveGlow", 31.6, 0.5, mid * CF(0, y + 43.6, 0), Palette.Warm, { material = Neon, shadow = false })
	Kit.octagon(m, "Shaft", 23, 14, mid * CF(0, y + 52, 0), Palette.SlateLight, { shadow = false })
	Kit.octagon(m, "TopEave", 26, 1.2, mid * CF(0, y + 59.4, 0), Palette.Trim, { shadow = false })
	Kit.octagon(m, "TopGlow", 26.5, 0.4, mid * CF(0, y + 58.6, 0), Palette.Glow, { material = Neon, shadow = false })
	Kit.octagon(m, "Spire", 15, 5, mid * CF(0, y + 62.4, 0), Palette.Blue, { shadow = false })
	Kit.octagon(m, "SpireCap", 9, 4, mid * CF(0, y + 66.4, 0), Palette.Blue, { shadow = false })
	-- Tall blue windows on the four corners.
	for k = 0, 3 do
		local c = mid * A(0, math.rad(45 + k * 90), 0) * CF(0, y, 14)
		Kit.block(m, "Window", V(6, 34, 0.6), c * CF(0, 19, 0.2), Palette.Glow, { material = Neon, fade = 0.1, shadow = false })
		for n = 0, 3 do
			Kit.block(m, "WindowBar", V(6.4, 0.5, 0.9), c * CF(0, 8 + n * 7.4, 0.3), Palette.Trim, { shadow = false })
		end
		Kit.block(m, "WindowSill", V(9, 1, 2), c * CF(0, 1.6, 0.6), Palette.Gold, GILT)
		for _, s in { -1, 1 } do
			Kit.block(m, "WindowEdge", V(1.2, 36, 1.2), c * CF(s * 3.6, 19, 0.2), Palette.Trim, { shadow = false })
		end
	end
	Kit.ball(m, "Beacon", 7, mid * CF(0, y + 71, 0), Palette.Glow, { material = Neon, shadow = false })
	-- (Two gold hoops round the light, leaning.)
	for n, lean in { 0.4, -0.5 } do
		Kit.ring(m, "Hoop", 10 + n * 2.6, 0.6, 0.6, mid * CF(0, y + 71, 0) * A(lean, n, math.rad(68)), { Palette.Gold }, 20, GILT)
	end
	for k = 0, 7 do
		-- Lit windows all round the neck of it.
		Kit.block(m, "ShaftWindow", V(3.4, 7, 0.4), mid * A(0, math.rad(k * 45), 0) * CF(0, y + 53.4, 11.5), if k % 2 == 0 then Palette.Warm else shade(Palette.Glow, 0.3), { material = Neon, fade = 0.1, shadow = false })
	end
	Kit.octagon(m, "ShaftGlow", 23.5, 0.5, mid * CF(0, y + 51, 0), Palette.Glow, { material = Neon, shadow = false })
	light(m, V(C.X, y + 72, C.Z), 200)
	for side = 0, 3 do
		-- (Each side is built facing +Z.)
		local c = mid * A(0, side * math.pi / 2, 0) * CF(0, y, 14)
		Kit.block(m, "Bay", V(17, 33, 3), c * CF(0, 16.5, 0.6), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "BayGlow", V(14.6, 31.4, 0.4), c * CF(0, 15.7, 2.1), Palette.Glow, { material = Neon, shadow = false })
		Kit.block(m, "Glass", V(13.4, 30, 0.6), c * CF(0, 15, 2.2), Palette.Blue, { material = Glass, fade = 0.15, shadow = false })
		-- (Its floors, seen through the glass, and a lantern either side of the door.)
		for n = 0, 1 do
			Kit.block(m, "GlassBar", V(13.6, 0.5, 0.9), c * CF(0, 14 + n * 7.6, 2.3), Palette.Trim, { shadow = false })
		end
		for _, x in { -11.4, 11.4 } do
			Kit.block(m, "Pedestal", V(2.6, 3, 2.6), c * CF(x, 1.5, 4.6), Palette.Trim, { shadow = false })
			Scenery.lantern(m, c * CF(x, 3, 4.6), 1.3)
		end
		-- (White fins either side, each with a gold tip: the shape of it from anywhere on the island.)
		for _, s in { -1, 1 } do
			Kit.block(m, "Fin", V(1.6, 40, 4.6), c * CF(s * 9.2, 20, 0.8), Palette.Trim, { shadow = false })
			Kit.block(m, "FinTip", V(2.2, 2.2, 5.2), c * CF(s * 9.2, 41, 0.8), Palette.Gold, { shadow = false })
		end
		local door = Kit.block(m, "Door", V(10, 12, 0.7), c * CF(0, 6, 2.4), Palette.shade(Palette.Glow, 0.08), { material = Neon, fade = 0.1, shadow = false })
		door:SetAttribute("Prompt", "ride")
		for _, s in { -1, 1 } do
			Kit.block(m, "DoorPost", V(1, 12.8, 1.4), c * CF(s * 5.5, 6.4, 2.7), Palette.Trim, { shadow = false })
		end
		Kit.block(m, "DoorTop", V(12.4, 1, 1.7), c * CF(0, 12.9, 2.7), Palette.Gold, GILT)
		for _, x in { -2.6, 2.6 } do
			Kit.block(m, "DoorPanel", V(3.6, 4.6, 0.3), c * CF(x, 3.4, 2.75), shade(Palette.Glow, 0.4), { material = Neon, shadow = false })
			Kit.block(m, "DoorPanel", V(3.6, 3.8, 0.3), c * CF(x, 8.6, 2.75), shade(Palette.Glow, 0.4), { material = Neon, shadow = false })
			Kit.ball(m, "DoorKnob", 0.7, c * CF(x * 0.24, 6, 2.95), Palette.Gold, GILT)
		end
		Kit.block(m, "DoorLine", V(0.3, 12, 0.8), c * CF(0, 6, 2.45), Palette.White, { shadow = false })
		for n = 0, 1 do
			for _, s in { -1, 1 } do
				local arrow = Kit.block(m, "Arrow", V(4.4, 1.3, 0.4), c * CF(s * 1.5, 15.2 + n * 3, 2.8) * A(0, 0, -s * math.rad(36)), Palette.Yellow, { material = Neon, shadow = false })
				arrow:SetAttribute("Rise", n)
			end
		end
		Scenery.sign(m, "Name", V(26, 9, 1), c * CF(0, 26.4, 5) * A(0, math.pi, 0) * A(math.rad(8), 0, 0), {
			{ name = "Title", text = "ELEVATOR", size = 150, y = 0.04, high = 0.52 },
			{ name = "Sub", text = "TO BATTLE", size = 108, colour = Palette.Yellow, y = 0.54, high = 0.42 },
		}, Palette.Gold, Color3.fromRGB(28, 52, 120))
		Scenery.crown(m, c * CF(0, 38.6, 3.2) * A(0, math.pi, 0), 9)
	end
	for k = 0, 3 do
		Scenery.plant(m, mid * A(0, math.rad(45 + k * 90), 0) * CF(0, 1.8, 18.6), 1.4)
	end
end

local ROOF: { [string]: Color3 } = { Guide = Palette.Mint, Style = Palette.Purple, Abilities = Palette.Red, Weapons = Palette.Blue, Leaders = Palette.Gold }

-- What stands on each counter: three of the things it's about, from the same models as the menus.
local GOODS: { [string]: { string } } = { Guide = { "Grab", "Star", "Paw" }, Style = { "Motes", "Crowned", "Orbit" }, Abilities = { "Repel", "Helper", "Magnet" }, Weapons = { "Slap", "Bat", "Glove" } }
local function goods(parent: Instance, c: CFrame, shopName: string)
	local list: { string }? = GOODS[shopName]
	if not list then
		return
	end
	for n, name in list do
		local m = Kit.model(parent, "Goods" .. name)
		if shopName == "Weapons" then
			Weapon.build(name, CF(), m)
		elseif shopName == "Style" then
			Style.build(name, m)
		else
			Icon.build(name, m)
		end
		Scenery.fit(m, c * CF(-11.2 + n * 5.6, 4.75, 3) * A(0, math.pi, 0), 3.9)
	end
end

-- What stands on each roof, so you know the shop before you can read it: the picture on its button.
local CREST: { [string]: string } = { Guide = "Star", Style = "Hat", Abilities = "Boost", Weapons = "Mighty", Leaders = "Crown" }

-- A shop, all in its own colour: a lit counter, a striped awning, its name over it and its sign on top.
function Lobby.stand(parent: Instance, s: Plot.Shop, colour: Color3, title: string): Model
	local c = Plot.around(s.turn, s.far)
	local m = Kit.model(parent, "Shop" .. s.name)
	Kit.block(m, "Slab", V(26, 0.8, 20), c * CF(0, 0.4, 0), Palette.Path, { studs = "T", solid = true, shadow = false })
	local body, dark = shade(colour, -0.22), shade(colour, -0.45)
	Kit.block(m, "Back", V(22, 13, 1.4), c * CF(0, 7, -7), body, { solid = true })
	for _, x in { -10.3, 10.3 } do
		Kit.block(m, "Side", V(1.4, 13, 9.8), c * CF(x, 7, -1.4), body, { solid = true, shadow = false })
		local out = if x > 0 then 1 else -1
		Kit.block(m, "Plinth", V(0.7, 2, 11.6), c * CF(x + out * 0.9, 1.8, -2.2), Palette.Slate, { shadow = false })
		Kit.block(m, "SideRim", V(0.4, 7.4, 6.4), c * CF(x + out * 0.8, 7.6, -2), Palette.Trim, { shadow = false })
		Kit.block(m, "SidePanel", V(0.4, 6.4, 5.4), c * CF(x + out * 0.95, 7.6, -2), shade(Palette.Warm, 0.1), { material = Neon, fade = 0.1, shadow = false })
		Kit.block(m, "Post", V(1.8, 13, 1.8), c * CF(x, 7, 4), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "PostGlow", V(0.4, 7.4, 0.4), c * CF(x, 6.4, 5), shade(colour, 0.2), { material = Neon, shadow = false })
	end
	Kit.block(m, "Roof", V(23.4, 1.2, 14.6), c * CF(0, 14, -1.4), Palette.Trim, { solid = true })
	Kit.block(m, "RoofStep", V(20, 1.4, 9.8), c * CF(0, 15.2, -2.2), body, { shadow = false })
	Kit.block(m, "RoofLine", V(23.8, 0.4, 15), c * CF(0, 13.4, -1.4), Palette.Gold, GILT)
	for _, x in { -11.2, 11.2 } do
		Kit.ball(m, "RoofBall", 1.5, c * CF(x, 15.3, 5.2), Palette.Gold, GILT)
		Kit.block(m, "PostFoot", V(2.4, 1.4, 2.4), c * CF(x * 0.92, 1.5, 4), Palette.Slate, { shadow = false })
		Kit.block(m, "PostBand", V(2.2, 0.5, 2.2), c * CF(x * 0.92, 10.6, 4), Palette.Gold, GILT)
	end
	-- (Green on the roof, coming down over the corners at the back.)
	Scenery.ivy(m, c * CF(-8.4, 14.8, -8.6), 7, 1.1)
	Scenery.ivy(m, c * CF(9, 14.8, -8.6), 5, 1.1)
	-- (Seen from behind, by anyone walking out of a base: a plinth, panels, a window and some stock.)
	Kit.block(m, "Plinth", V(22.8, 2, 0.8), c * CF(0, 1.8, -7.8), Palette.Slate, { shadow = false })
	for _, x in { -10.5, -3.7, 3.7, 10.5 } do
		Kit.block(m, "Rib", V(1.2, 10.6, 0.7), c * CF(x, 8, -7.8), Palette.Trim, { shadow = false })
	end
	Kit.block(m, "Cornice", V(23.4, 0.9, 1.2), c * CF(0, 12.9, -7.9), Palette.Trim, { shadow = false })
	Kit.block(m, "RearGlow", V(22.4, 0.3, 0.3), c * CF(0, 12.3, -8.2), shade(colour, 0.2), { material = Neon, shadow = false })
	Scenery.window(m, c * CF(0, 4.2, -7.75), 5.6, 7.4)
	for _, b in { { -7.2, 0, 3.2, 0.1 }, { -6.6, 3.2, 2.2, 0.5 }, { 7, 0, 2.8, -0.2 } } do
		Kit.block(m, "Crate", V(b[3], b[3], b[3]), c * CF(b[1], 0.8 + b[2] + b[3] / 2, -9.8) * A(0, b[4], 0), Palette.Wood, { shadow = false })
		Kit.block(m, "CrateBand", V(b[3] + 0.16, 0.4, b[3] + 0.16), c * CF(b[1], 0.8 + b[2] + b[3] / 2, -9.8) * A(0, b[4], 0), Palette.WoodDark, { shadow = false })
	end
	Kit.block(m, "Glow", V(19, 8, 0.4), c * CF(0, 7.6, -6.1), shade(colour, 0.35), { material = Neon, fade = 0.2, shadow = false })
	local open = s.name ~= "Leaders"
	goods(m, c, s.name)
	if open then
		Kit.block(m, "Counter", V(17, 3.4, 2.4), c * CF(0, 2.5, 3), dark, { solid = true, shadow = false })
		for n = -1, 1 do
			Kit.block(m, "CounterPanel", V(4.6, 1.7, 0.2), c * CF(n * 5.5, 2.9, 4.25), body, { shadow = false })
		end
		Kit.block(m, "CounterTop", V(18, 0.5, 3.2), c * CF(0, 4.4, 3), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "CounterGlow", V(16.4, 0.4, 0.3), c * CF(0, 1.4, 4.3), colour, { material = Neon, shadow = false })
		for n = 0, 6 do
			Kit.block(m, "Awning", V(23.4 / 7, 0.5, 6), c * CF(-10 + n * 23.4 / 7, 11.6, 7) * A(math.rad(22), 0, 0), if n % 2 == 0 then colour else Palette.Trim, { shadow = false })
			-- (Each stripe turns down at the front, to a round tail.)
			Kit.block(m, "Awning", V(23.4 / 7, 1, 0.36), c * CF(-10 + n * 23.4 / 7, 10.1, 9.86), if n % 2 == 0 then colour else Palette.Trim, { shadow = false })
			Kit.egg(m, "Awning", V(23.4 / 7, 2, 0.3), c * CF(-10 + n * 23.4 / 7, 9.7, 9.86), if n % 2 == 0 then colour else Palette.Trim, { shadow = false })
		end
		local spot = Kit.block(m, "Spot", V(1, 1, 1), c * CF(0, 5.6, 4.6), Palette.White, { fade = 1, shadow = false })
		spot:SetAttribute("Prompt", "shop")
		spot:SetAttribute("What", s.name)
		spot:SetAttribute("Title", s.title)
	else
		-- The board itself: ten names, kept up to date by Services/Leaders.
		local words = {
			{ name = "Heading", text = "Most cocoons won", size = 40, colour = Palette.Gold, y = 0.01, high = 0.12 },
		}
		for n = 1, 8 do
			table.insert(words, { name = "Row" .. n, text = "", size = 34, colour = if n == 1 then Palette.Yellow else Palette.White, y = 0.03 + n * 0.115, high = 0.11 })
		end
		Scenery.sign(m, "Board", V(16, 11, 0.5), c * CF(0, 7.4, 0) * A(0, math.pi, 0), words, Palette.Gold)
	end
	Scenery.sign(m, "Name", V(20, 5, 0.8), c * CF(0, 17.8, 3.4) * A(0, math.pi, 0) * A(math.rad(8), 0, 0), { { name = "Title", text = title, size = 92, y = 0, high = 1 } }, shade(colour, 0.35), shade(colour, -0.38))
	local crest = CREST[s.name]
	if crest then
		local at = c * CF(0, 23, 2.4) * A(0, math.pi, 0)
		Kit.cylinder(m, "CrestRim", 8, 0.6, at * A(math.rad(90), 0, 0), Palette.Gold, GILT)
		Kit.cylinder(m, "CrestRim", 7.3, 0.8, at * A(math.rad(90), 0, 0), Palette.Trim, { shadow = false })
		Kit.cylinder(m, "CrestFace", 6.4, 1, at * A(math.rad(90), 0, 0), dark, { shadow = false })
		Kit.block(m, "CrestFoot", V(3.4, 2.4, 0.7), at * CF(0, -3.6, 0), Palette.Trim, { shadow = false })
		if crest == "Crown" then
			Scenery.crown(m, at * CF(0, -0.6, -0.8), 4.2)
		else
			local icon = Kit.model(m, "Crest")
			Icon.build(crest, icon)
			Scenery.fit(icon, at * CF(0, -2.5, -0.9), 5)
		end
	end
	for _, x in { -14, 14 } do
		Scenery.bush(m, c * CF(x, 0, -2) * A(0, x, 0), 1.2)
	end
	return m
end

local function fountain(parent: Instance, turn: number)
	local c = Plot.around(turn, 70)
	Kit.cylinder(parent, "BasinFoot", 25, 0.8, c * CF(0, 0.4, 0), Palette.Path, { solid = true, shadow = false })
	Kit.cylinder(parent, "Basin", 22, 2.4, c * CF(0, 1.2, 0), Palette.SlateLight, { solid = true, shadow = false })
	Kit.cylinder(parent, "BasinLine", 22.3, 0.3, c * CF(0, 1.7, 0), Palette.Gold, GILT)
	Kit.cylinder(parent, "Rim", 23, 0.6, c * CF(0, 2.4, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.cylinder(parent, "Water", 19.6, 0.3, c * CF(0, 2.7, 0), shade(Palette.Water, 0.25), { material = Neon, fade = 0.15, shadow = false })
	Kit.cylinder(parent, "Ripple", 13, 0.3, c * CF(0, 2.74, 0), shade(Palette.Water, 0.5), { material = Neon, fade = 0.4, shadow = false })
	Kit.cylinder(parent, "Stem", 3, 4.8, c * CF(0, 2.9, 0), Palette.SlateLight, { shadow = false })
	-- Two bowls, one over the other, each with water in it and gold round its lip.
	for _, b in { { 9.6, 5 }, { 5.2, 8 } } do
		local wide, high = b[1], b[2]
		Kit.egg(parent, "Bowl", V(wide * 0.86, 2.2, wide * 0.86), c * CF(0, high - 0.4, 0), Palette.Trim, { shadow = false })
		Kit.cylinder(parent, "BowlRim", wide, 0.6, c * CF(0, high + 0.2, 0), Palette.Trim, { shadow = false })
		Kit.cylinder(parent, "BowlLine", wide + 0.24, 0.2, c * CF(0, high + 0.2, 0), Palette.Gold, GILT)
		Kit.cylinder(parent, "Water", wide - 0.9, 0.2, c * CF(0, high + 0.46, 0), shade(Palette.Water, 0.4), { material = Neon, fade = 0.1, shadow = false })
	end
	Kit.cylinder(parent, "Stem", 1.4, 3, c * CF(0, 6.6, 0), Palette.SlateLight, { shadow = false })
	-- (Lily pads, and pots of flowers round the edge.)
	local small = little(parent, c)
	for n = 1, 5 do
		local a = n * 1.26 + 0.4
		Kit.cylinder(small, "Lily", 1.9 - (n % 2) * 0.4, 0.14, c * CF(math.sin(a) * 7.6, 2.92, math.cos(a) * 7.6), shade(Palette.Leaf, 0.14), { shadow = false })
		if n % 2 == 1 then
			Scenery.flower(small, c * CF(math.sin(a) * 7.6, 3.16, math.cos(a) * 7.6), 1.2, Palette.Blossom)
		end
	end
	for n = 0, 3 do
		local a = math.rad(45 + n * 90)
		local p = c * CF(math.sin(a) * 11, 2.7, math.cos(a) * 11)
		Kit.cylinder(small, "Pot", 1.9, 1.4, p * CF(0, 0.6, 0), Palette.Slate, { shadow = false })
		Kit.ball(small, "Bush", 2.2, p * CF(0, 1.9, 0), shade(Palette.Leaf, 0.1), { shadow = false })
		Kit.ball(small, "Flower", 0.8, p * CF(0.4, 2.8, 0.3), Palette.Blossom, { shadow = false })
		Kit.ball(small, "Flower", 0.7, p * CF(-0.6, 2.6, -0.4), Palette.White, { shadow = false })
	end
	local jet = Kit.egg(parent, "Jet", V(1.7, 7, 1.7), c * CF(0, 11, 0), shade(Palette.Water, 0.5), { material = Neon, fade = 0.2, shadow = false })
	jet:SetAttribute("Jet", 0)
	for n = 1, 6 do
		local drop = Kit.egg(parent, "Drop", V(0.9, 4, 0.9), c * A(0, n / 6 * math.pi * 2, 0) * CF(0, 6.6, 3) * A(math.rad(24), 0, 0), shade(Palette.Water, 0.5), { material = Neon, fade = 0.3, shadow = false })
		drop:SetAttribute("Jet", n)
	end
end

-- Where the bridge comes in: a wide arch, a red carpet and two banners.
local function welcome(parent: Instance)
	local c = Plot.around(0, 118) -- (facing the middle: +Z)
	for _, x in { -14, 14 } do
		local out = if x > 0 then 1 else -1
		Kit.block(parent, "Pillar", V(6, 22, 6), c * CF(x, 11, 0), Palette.Trim, { solid = true })
		Kit.block(parent, "PillarFoot", V(7.4, 3, 7.4), c * CF(x, 1.5, 0), Palette.Slate, { solid = true, shadow = false })
		Kit.block(parent, "PillarBand", V(6.8, 0.6, 6.8), c * CF(x, 3.3, 0), Palette.Gold, GILT)
		Kit.block(parent, "PillarBand", V(6.8, 0.6, 6.8), c * CF(x, 20.2, 0), Palette.Gold, GILT)
		for _, s in { -1, 1 } do
			-- (A round-headed panel of light on each face.)
			Scenery.niche(parent, c * CF(x, 5.4, s * 3.05) * A(0, if s > 0 then math.pi else 0, 0), 2.6, 13, Palette.Gold, Palette.Warm)
			Scenery.crown(parent, c * CF(x * 1.75, 10.4, s * 0.45) * A(0, if s > 0 then math.pi else 0, 0), 2.8)
		end
		-- A banner, cut to a swallow's tail.
		local b = c * CF(x * 1.75, 0, 0)
		local cloth = shade(Palette.Violet, -0.42)
		Kit.block(parent, "BannerPole", V(0.6, 17, 0.6), b * CF(out * 3.1, 8.5, 0), Palette.Slate, { shadow = false })
		Kit.ball(parent, "BannerTip", 1.3, b * CF(out * 3.1, 17.4, 0), Palette.Gold, GILT)
		Kit.block(parent, "BannerRod", V(6.4, 0.4, 0.4), b * CF(out * 0.2, 15, 0), Palette.Gold, GILT)
		Kit.block(parent, "Banner", V(4.8, 9.4, 0.36), b * CF(0, 10, 0), cloth, { shadow = false })
		for _, e in { -1, 1 } do
			Kit.block(parent, "BannerEdge", V(0.4, 9.4, 0.5), b * CF(e * 2.3, 10, 0), Palette.Gold, GILT)
			Kit.wedge(parent, "Banner", V(0.36, 2.2, 2.4), b * CF(e * 1.2, 4.2, 0) * A(0, math.rad(e * 90), math.rad(180)), cloth, { shadow = false })
		end
		-- The bridge's wall: posts with a gold ball on each, and a rail.
		Kit.block(parent, "BridgeWall", V(1.4, 2.6, 54), c * CF(x * 0.55, 1.2, -36), Palette.Trim, { solid = true, shadow = false })
		Kit.block(parent, "BridgeCap", V(1.9, 0.4, 54.4), c * CF(x * 0.55, 2.7, -36), Palette.Slate, { shadow = false })
		for n = 0, 4 do
			local z = -10 - n * 13
			Kit.block(parent, "BridgePost", V(2.2, 4, 2.2), c * CF(x * 0.55, 1.9, z), Palette.Trim, { shadow = false })
			Kit.ball(parent, "BridgeBall", 1.5, c * CF(x * 0.55, 4.5, z), Palette.Gold, GILT)
		end
		Scenery.lamp(parent, c * CF(x * 0.72, 0, -14))
		Scenery.plant(parent, c * CF(x * 0.62, 0, 6), 1.5)
	end
	Kit.block(parent, "ArchTop", V(34.4, 5, 6.4), c * CF(0, 24, 0), Palette.Slate, { solid = true })
	Kit.block(parent, "ArchCap", V(37, 1.2, 7.4), c * CF(0, 27, 0), Palette.Trim, { shadow = false })
	Kit.block(parent, "ArchLine", V(35.4, 0.4, 6.9), c * CF(0, 26.3, 0), Palette.Gold, GILT)
	-- Corners filled in under it, so the way through is rounded; and a round pediment on top.
	for _, s in { -1, 1 } do
		Kit.wedge(parent, "ArchBracket", V(5, 5.4, 5.4), c * CF(s * 8.4, 18.8, 0) * A(0, math.rad(s * 90), math.rad(180)), Palette.Trim, { shadow = false })
		Kit.ball(parent, "ArchBall", 3, c * CF(s * 16.4, 29, 0), Palette.Gold, GILT)
		Scenery.ivy(parent, c * CF(s * 13, 27.4, 3.6), 7, 1.2)
	end
	local round = c * CF(0, 27.4, 0) * A(math.rad(90), 0, 0)
	Kit.cylinder(parent, "Pediment", 17, 3.4, round, Palette.Gold, GILT)
	Kit.cylinder(parent, "Pediment", 15.6, 3.8, round, Color3.fromRGB(28, 52, 120), { shadow = false })
	Scenery.sign(parent, "Welcome", V(24, 6.4, 7), c * CF(0, 23.4, 0), { { name = "Over", text = "STEAL A", size = 74, y = 0.04, high = 0.34, colour = Palette.Warm }, { name = "Title", text = "COCOON", size = 142, y = 0.36, high = 0.6 } }, Palette.Gold, Color3.fromRGB(28, 52, 120), true)
	for _, s in { -1, 1 } do
		Scenery.crown(parent, c * CF(0, 30.6, s * 2.2) * A(0, if s > 0 then math.pi else 0, 0), 6)
	end
	Kit.block(parent, "Bridge", V(16, 3, 90), c * CF(0, -1.36, -54), Palette.PathLight, { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "CarpetEdge", V(7, 0.1, 34.6), c * CF(0, 0.36, -2), Palette.Gold, { shadow = false })
	Kit.block(parent, "Carpet", V(6, 0.1, 34), c * CF(0, 0.4, -2), shade(Palette.Violet, -0.42), { shadow = false })
	Scenery.emblem(parent, c * CF(0, 0.42, -2) * A(0, math.pi, 0), 4)
	-- (Only for the moment before a player has a base: they appear at home after that.)
	local spawn_ = Instance.new("SpawnLocation")
	spawn_.Name = "WelcomeSpawn"
	spawn_.Anchored = true
	spawn_.Neutral = true
	spawn_.Size = V(8, 0.2, 8)
	spawn_.CFrame = c * CF(0, 0.4, 14) * A(0, math.pi, 0)
	spawn_.Transparency = 1
	spawn_.CanCollide = false
	spawn_.Duration = 0
	spawn_.Parent = parent
end

-- A flower bed: a low stone kerb, turned earth and two kinds of flower in rows.
local function bed(parent: Instance, at: CFrame, wide: number, colour: Color3)
	Kit.block(parent, "Kerb", V(wide, 0.9, 4.6), at * CF(0, 0.45, 0), Palette.SlateLight, { shadow = false })
	Kit.block(parent, "Soil", V(wide - 0.8, 0.3, 3.8), at * CF(0, 0.92, 0), Palette.Earth, { shadow = false })
	Kit.block(parent, "KerbLine", V(wide + 0.3, 0.2, 4.9), at * CF(0, 0.82, 0), Palette.Trim, { shadow = false })
	local small = little(parent, at)
	local n = math.floor(wide / 2.4)
	for k = 1, n do
		local x = (k - (n + 1) / 2) * 2.3
		Kit.egg(parent, "Leaf", V(2.8, 1.6, 3.8), at * CF(x, 1.3 + (k % 3) * 0.08, 0), shade(Palette.Leaf, 0.04 + (k % 3) * 0.08), { shadow = false })
		for _, z in { -1, 1 } do
			Scenery.flower(small, at * CF(x + z * 0.5, 2.1 + (k % 2) * 0.3, z) * A(z * 0.4, k * 1.3, 0.1), 1.4, if (k + (if z > 0 then 1 else 0)) % 2 == 0 then colour else Palette.White, if colour == Palette.Gold then Palette.Orange else nil)
		end
	end
end

-- A clump: a few of something close together, never in a row.
local function clump(parent: Instance, at: CFrame, seed: number, big: boolean?)
	local random = Random.new(seed)
	Scenery.boulder(parent, at * A(0, random:NextNumber(0, 3), 0), if big then 1.5 else 1.05, CLIFF[random:NextInteger(1, 3)])
	Scenery.bush(parent, at * CF(-3.8, 0, 1) * A(0, random:NextNumber(0, 6), 0), if big then 1.5 else 1.1, shade(Palette.Leaf, 0.06))
	Kit.egg(parent, "Bush", V(4.8, 1.7, 3.2), at * CF(4, 0.4, 0.3) * A(0, 0.2, 0), shade(Palette.Leaf, 0.16), { shadow = false })
	local small = little(parent, at)
	for k = 1, 3 do
		Scenery.flower(small, at * CF(1.8 + k * 1.2, 1.35 - math.abs(k - 2) * 0.2, if k % 2 == 0 then 0.9 else -0.6) * A(0.2, k, 0), 1.2, if k % 2 == 0 then Palette.White elseif seed % 2 == 0 then Palette.Violet else Palette.Gold, if seed % 2 == 0 then nil else Palette.Orange)
	end
end

local function planting(parent: Instance)
	-- Flowers round the plaza, between one path and the next. (The fountains have two of the gaps.)
	-- (In front of a shop, one either side, so nobody walks through the flowers to get to it.)
	local shops: { [number]: boolean } = {}
	for _, s in Plot.Shops do
		shops[s.turn] = true
	end
	shops[Plot.Rarest.turn] = true
	for k = 1, Plot.COUNT - 1 do
		local turn, colour = k * 40 + 20, if k % 2 == 0 then Palette.Gold else Palette.Blossom
		if shops[turn] then
			for _, s in { -1, 1 } do
				bed(parent, Plot.around(turn, 57.4) * CF(s * 9.6, 0, 0), 8, colour)
			end
		else
			bed(parent, Plot.around(turn, 59.5), 14, colour)
		end
	end
	for k = 0, Plot.COUNT do
		-- Lamps down every path; benches, trees and a clipped hedge along the road between them.
		for n, far in { 52, 90 } do
			for _, s in { -1, 1 } do
				if not (k == 0 and n == 2) then
					Scenery.lamp(parent, Plot.around(k * 40, far) * CF(s * 8, 0, 0))
				end
			end
		end
		local between = k * 40 + 20
		for _, s in { -1, 1 } do
			Scenery.hedge(parent, Plot.around(between + s * 7.4, 90.6), 16, 2.7, 2, if k % 2 == 0 then Palette.Blossom else Palette.Gold, little(parent, Plot.around(between + s * 7.4, 90.6)))
		end
		if k % 2 == 1 then
			Scenery.bench(parent, Plot.around(between, 88))
		end
		local blossom = k % 3 == 2
		Scenery.tree(parent, Plot.around(between + 9, 83) * A(0, k, 0), 1, if blossom then Palette.Blossom else nil)
		Scenery.tree(parent, Plot.around(between - 9, 83) * A(0, k * 2, 0), 1.15, if k % 3 == 0 then Palette.Blossom else shade(Palette.Leaf, 0.05))
		Scenery.bush(parent, Plot.around(between + 7, 53) * A(0, k, 0), 1.3)
		Scenery.bush(parent, Plot.around(between - 7, 53) * A(0, k * 3, 0), 1.2, shade(Palette.Leaf, 0.1))
		if k > 0 and k < Plot.COUNT then
			-- Between two bases, where their hedges meet, and opening out to the edge: a little wood.
			Scenery.lamp(parent, Plot.around(between, 114.6))
			clump(parent, Plot.around(between, 134), k)
			Scenery.tree(parent, Plot.around(between, 150) * A(0, k, 0), 1.2, if k % 3 == 1 then Palette.Blossom else nil)
			for n, p in { { -9, 172, 1.5 }, { 11, 180, 1.8 }, { -2, 196, 1.3 } } do
				Scenery.pine(parent, Plot.around(between, p[2]) * CF(p[1], 0, 0) * A(0, n + k, 0), p[3])
			end
			clump(parent, Plot.around(between, 184) * CF(-14, 0, 0) * A(0, k * 1.3, 0), k + 20, true)
		end
	end
	-- Behind each base, against the sky.
	for k = 1, Plot.COUNT do
		local c = Plot.around(k * 40, 202)
		Scenery.pine(parent, c * CF(-22, 0, 0), 1.7)
		Scenery.pine(parent, c * CF(18, 0, -2) * A(0, k, 0), 1.4)
		clump(parent, c * CF(0, 0, 1) * A(0, k, 0), k + 40, true)
	end
	-- The avenue to the gate: blossom and clipped hedges down either side, and a park beyond.
	for _, s in { -1, 1 } do
		local function at(x: number, far: number): CFrame
			return Plot.around(0, far) * CF(s * x, 0, 0)
		end
		Scenery.hedge(parent, at(12.4, 150) * A(0, math.rad(90), 0), 36, 2.8, 2, Palette.Blossom, little(parent, at(12.4, 150)))
		for n, far in { 138, 152, 166 } do
			Scenery.tree(parent, at(18 + n, far) * A(0, n + s, 0), 1.2 - n * 0.14, Palette.Blossom) -- (smaller towards the gate, whose wings are behind them)
		end
		clump(parent, at(32, 121) * A(0, s, 0), 60 + s, true)
		clump(parent, at(62, 166) * A(0, s * 2, 0), 64 + s, true)
		clump(parent, at(34, 178) * A(0, s * 3, 0), 68 + s, true)
		Scenery.bench(parent, at(27, 159) * A(0, if s > 0 then -1.2 else 1.2, 0))
		Scenery.lamp(parent, at(25, 145))
		for n, p in { { 44, 122, 1.3 }, { 52, 176, 1.7 }, { 44, 190, 1.5 }, { 76, 178, 1.4 } } do
			if n % 2 == 1 then
				Scenery.pine(parent, at(p[1], p[2]) * A(0, n, 0), p[3])
			else
				Scenery.tree(parent, at(p[1], p[2]) * A(0, n, 0), p[3])
			end
		end
	end
end

-- The park either side of the avenue: a pond with stones across it on one, a summerhouse on the other,
-- and wild flowers in the grass of both.
local function park(parent: Instance)
	local function at(x: number, far: number): CFrame
		return Plot.around(0, far) * CF(x, 0, 0)
	end
	local pond = at(-48, 142)
	for n, e in { { 0, 0, 20 }, { 8, 5, 14 }, { -7, 4, 13 } } do
		Kit.cylinder(parent, "PondEdge", e[3] + 2, 0.4, pond * CF(e[1], 0.04 + n * 0.004, e[2]), CLIFF[2], { shadow = false })
		Kit.cylinder(parent, "Pond", e[3], 0.4, pond * CF(e[1], 0.09 + n * 0.004, e[2]), shade(Palette.Water, 0.25), { shine = 0.12, shadow = false })
	end
	for n = -2, 2 do
		Kit.cylinder(parent, "Stone", 2.8, 0.7, pond * CF(n * 3.6 + 0.6, 0.2, 2 + math.sin(n * 1.9) * 1.6), Palette.Path, { shadow = false })
	end
	for n, l in { { -5, -5 }, { 4, -6 }, { 9, 8 }, { -9, 6 } } do
		Kit.cylinder(parent, "Lily", 2.2 - (n % 2) * 0.5, 0.14, pond * CF(l[1], 0.36, l[2]), shade(Palette.Leaf, 0.14), { shadow = false })
		if n % 2 == 1 then
			Scenery.flower(parent, pond * CF(l[1], 0.6, l[2]), 1.4, Palette.Blossom)
		end
	end
	for n, b in { { -11, -6, 0.9 }, { 13, -2, 1.2 }, { 2, 12, 0.8 }, { -14, 9, 1.1 } } do
		Scenery.boulder(parent, pond * CF(b[1], 0, b[2]) * A(0, n * 1.7, 0), b[3], CLIFF[n % 3 + 1])
	end

	local hut = at(50, 142)
	Kit.octagon(parent, "HutFloor", 18, 0.9, hut * CF(0, 0.45, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.octagon(parent, "HutFloor", 16.4, 1.1, hut * CF(0, 0.55, 0), Palette.PathLight, { solid = true, shadow = false })
	for k = 0, 7 do
		local c = hut * A(0, math.rad(22.5 + k * 45), 0) * CF(0, 0, 8.2)
		Kit.cylinder(parent, "HutPost", 0.8, 9, c * CF(0, 5.4, 0), Palette.Trim, { solid = true, shadow = false })
		Kit.ball(parent, "HutBall", 1, c * CF(0, 10.2, 0), Palette.Gold, GILT)
		if k % 2 == 1 then
			Kit.block(parent, "HutRail", V(6.2, 0.4, 0.4), hut * A(0, math.rad(k * 45), 0) * CF(0, 3.6, 7.6), Palette.Slate, { shadow = false })
			Kit.block(parent, "HutSeat", V(5.4, 0.5, 1.8), hut * A(0, math.rad(k * 45), 0) * CF(0, 2.2, 6.6), Palette.Wood, { shadow = false })
		end
	end
	Kit.octagon(parent, "HutEave", 19.4, 0.8, hut * CF(0, 10.4, 0), Palette.Trim, { shadow = false })
	Kit.octagon(parent, "HutRoof", 17.4, 1.6, hut * CF(0, 11.5, 0), Palette.Slate, { shadow = false })
	Kit.octagon(parent, "HutRoof", 12.4, 1.6, hut * CF(0, 13, 0), Palette.SlateLight, { shadow = false })
	Kit.octagon(parent, "HutRoof", 7, 1.6, hut * CF(0, 14.5, 0), Palette.Slate, { shadow = false })
	Scenery.lantern(parent, hut * CF(0, 15.2, 0), 1.3)
	Kit.cylinder(parent, "HutTable", 4, 0.4, hut * CF(0, 3.2, 0), Palette.Wood, { shadow = false })
	Kit.cylinder(parent, "HutTable", 0.8, 2.2, hut * CF(0, 2, 0), Palette.Gold, GILT)

	local random = Random.new(31)
	local wild = { little(parent, at(48, 158)), little(parent, at(-48, 158)) }
	for k = 1, 26 do
		local side = if k % 2 == 0 then 1 else -1
		local c = at(side * random:NextNumber(24, 74), random:NextNumber(122, 192))
		local near = math.min((c.Position - pond.Position).Magnitude, (c.Position - hut.Position).Magnitude)
		if near > 18 then
			local small = wild[k % 2 + 1]
			Scenery.flower(small, c * CF(0, 0.7, 0) * A(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 6), 0), random:NextNumber(1, 1.5), ({ Palette.White, Palette.Blossom, Palette.Violet })[k % 3 + 1])
			Kit.egg(small, "Leaf", V(1.8, 0.9, 1.6), c * CF(0.2, 0.2, 0), shade(Palette.Leaf, 0.14), { shadow = false })
		end
	end
end

-- The big stand, at the back of the plaza: steps, a gold hoop behind whatever's on it, and a sign for its name and
-- whose it is. (What's on it is each screen's own to draw: client/Views/RarestView.)
local function rarest(parent: Instance)
	local R = Plot.Rarest
	local c = Plot.around(R.turn, R.far)
	local m = Kit.model(parent, "Rarest")
	for n, s in { { 21, 1, 0.5 }, { 17.5, 1, 1.5 }, { 13.6, R.high - 2, (R.high + 2) / 2 } } do
		Kit.cylinder(m, "Step", s[1], s[2], c * CF(0, s[3], 0), if n == 3 then Palette.Slate else Palette.Trim, { solid = true, shadow = false })
		Kit.cylinder(m, "StepLine", s[1] + 0.3, 0.24, c * CF(0, s[3] + s[2] / 2 - 0.2, 0), Palette.Gold, GILT)
	end
	Kit.cylinder(m, "Top", 11.6, 0.2, c * CF(0, R.high + 0.05, 0), shade(Palette.Gold, 0.35), { material = Neon, fade = 0.35, shadow = false })
	local mid = c * CF(0, R.high + 7.6, -5.4)
	Kit.ring(m, "Hoop", 17.6, 1, 1.2, mid * A(math.rad(90), 0, 0), { Palette.Gold }, 28, GILT)
	Kit.ring(m, "HoopGlow", 16.1, 0.4, 0.7, mid * A(math.rad(90), 0, 0), { Palette.Warm }, 28, { material = Neon, shadow = false })
	Scenery.crown(m, mid * CF(0, 9.4, 0) * A(0, math.pi, 0), 5.4)
	for _, s in { -1, 1 } do
		Kit.cylinder(m, "Post", 1.7, 9, c * CF(s * 9.3, 6.4, 1.4), Palette.Trim, { shadow = false })
		Kit.cylinder(m, "PostBand", 2.1, 0.5, c * CF(s * 9.3, 10.6, 1.4), Palette.Gold, GILT)
		Scenery.lantern(m, c * CF(s * 9.3, 10.9, 1.4), 1.5)
	end
	-- (Leaning back, to be read from the path.)
	Scenery.sign(m, "Board", V(15, 5, 0.5), c * CF(0, 4, 9.4) * A(0, math.pi, 0) * A(math.rad(16), 0, 0), {
		{ name = "Heading", text = "RAREST PET HERE", size = 44, colour = Palette.Yellow, y = 0.03, high = 0.27 },
		{ name = "Pet", text = "Could be yours", size = 72, y = 0.3, high = 0.38 },
		{ name = "Whose", text = "", size = 46, colour = Palette.Lilac, y = 0.69, high = 0.27 },
	}, Palette.Gold)
	light(m, c.Position + V(0, R.high + 5, 0), 26)
end

function Lobby.build(parent: Instance): Model
	local folder = Kit.place("Lobby")
	local small = Instance.new("Folder")
	small.Name = "Small"
	small.Parent = folder
	island(folder)
	paths(folder)
	elevator(folder)
	for _, s in Plot.Shops do
		-- (The event stand changes with the season: World/Festival.)
		if s.name ~= "Event" then
			Lobby.stand(folder, s, ROOF[s.name], s.title)
		end
	end
	fountain(folder, 20)
	fountain(folder, -20)
	rarest(folder)
	welcome(folder)
	planting(folder)
	park(folder)
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = folder
	for k = 1, Plot.COUNT do
		Kit.tidy(Base.build(bases, Plot.frame(k), k), Plot.CENTRE, 700)
	end
	Kit.tidy(folder, Plot.CENTRE, 700)
	folder.Parent = parent
	return folder
end

return Lobby
