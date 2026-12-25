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

-- Mown stripes, end to end, over dark rock.
local function island(parent: Instance)
	local R = Plot.ISLAND
	local T = 16
	local n = math.floor(R / T)
	-- (A plain round top under the stripes gives the island its edge.)
	Kit.cylinder(parent, "Rim", R * 2, 3, CF(C + V(0, -1.56, 0)), Palette.Grass, { solid = true, shadow = false })
	Kit.cylinder(parent, "Earth", R * 2 - 5, 7, CF(C + V(0, -6.5, 0)), Palette.Earth, { shadow = false })
	for k = -n, n do
		local z = k * T
		local half = math.sqrt(math.max(0, (R - 3) ^ 2 - (math.abs(z) + T / 2) ^ 2))
		if half > 20 then
			Kit.block(parent, "Grass", V(half * 2, 3, T), CF(C + V(0, -1.5, z)), if k % 2 == 0 then Palette.Grass else Palette.GrassLight, { studs = "T", solid = true, shadow = false })
		end
	end
	local random = Random.new(5)
	for k = 0, 43 do
		local out = Plot.out(k / 44 * 360 + random:NextNumber(-2, 2))
		local high = random:NextNumber(22, 40)
		local wide = random:NextNumber(24, 34)
		local at = C + out * (R - 9 - random:NextNumber(0, 8)) + V(0, -3.4 - high / 2, 0)
		Scenery.rock(parent, CFrame.lookAt(at, at + out) * A(math.rad(random:NextNumber(-8, 4)), random:NextNumber(-0.3, 0.3), 0), V(wide, high, 26), shade(Palette.Slate, random:NextNumber(-0.05, 0.2)))
	end
	Kit.cylinder(parent, "Sea", 1500, 2, CF(C + V(0, -40, 0)), Palette.Water, { shadow = false })
	Kit.cylinder(parent, "Foam", R * 2 + 26, 0.4, CF(C + V(0, -38.9, 0)), shade(Palette.Water, 0.45), { fade = 0.3, shadow = false })
	-- A wall nobody can see, a little in from the edge.
	for _, p in Kit.ring(parent, "Air", R * 2 - 12, 2, 60, CF(C + V(0, 30, 0)), { Palette.White }, 48, { fade = 1, solid = true, shadow = false }) do
		p.CanQuery = false
	end
	-- Four waterfalls, each from a pool.
	for _, turn in { 22, 158, 202, 338 } do
		local c = Plot.around(turn, R - 6)
		Kit.block(parent, "Pool", V(18, 0.6, 26), c * CF(0, 0.05, 10), shade(Palette.Water, 0.2), { material = Glass, fade = 0.15, shadow = false })
		for _, x in { -10, 10 } do
			Scenery.rock(parent, c * CF(x, 1, 8) * A(0, x, 0), V(4, 4, 22), Palette.SlateLight)
		end
		for f = -1, 1 do
			local fall = Kit.block(parent, "Fall", V(5.6, 40, 1.4), c * CF(f * 5.4, -19.4, -8 - math.abs(f)), shade(Palette.Water, 0.35 + (f + 1) * 0.1), { material = Neon, fade = 0.25, shadow = false })
			fall:SetAttribute("Fall", f)
		end
		Kit.egg(parent, "Spray", V(24, 6, 12), c * CF(0, -38, -10), Palette.White, { fade = 0.35, shadow = false })
	end
	for k = 1, 14 do
		local out = Plot.out(k / 14 * 360 + 11)
		Scenery.cloud(parent, C + out * random:NextNumber(300, 460) + V(0, random:NextNumber(-34, 60), 0), random:NextNumber(40, 80), shade(Palette.Cloud, random:NextNumber(0, 0.6)))
	end
end

local function paths(parent: Instance)
	Kit.cylinder(parent, "PlazaEdge", Plot.PLAZA * 2 + 4, 0.3, CF(C + V(0, 0.09, 0)), Palette.Slate, { solid = true, shadow = false })
	Kit.cylinder(parent, "Plaza", Plot.PLAZA * 2, 0.4, CF(C + V(0, 0.16, 0)), Palette.PathLight, { solid = true, shadow = false })
	for n, across in { 68, 52 } do
		for _, p in Kit.ring(parent, "PlazaRing", across, 1.2, 0.3, CF(C + V(0, 0.27, 0)), { if n == 1 then Palette.Path else Palette.SlateLight }, 40, { shadow = false }) do
			p.CanQuery = false
		end
	end
	local road = { Palette.Path, Palette.PathLight }
	Kit.ring(parent, "Road", Plot.ROAD * 2, 14, 0.4, CF(C + V(0, 0.1, 0)), road, 60, { studs = "T", solid = true, shadow = false })
	for k = 0, Plot.COUNT do
		local from, to = Plot.PLAZA - 2, if k == 0 then Plot.ISLAND + 4 else Plot.FRONT
		Kit.block(parent, "Way", V(12, 0.4, to - from), Plot.around(k * 40, (from + to) / 2) * CF(0, 0.08, 0), Palette.PathLight, { studs = "T", solid = true, shadow = false })
	end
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
		for _, s in { -1, 1 } do
			Kit.block(m, "WindowEdge", V(1.2, 36, 1.2), c * CF(s * 3.6, 19, 0.2), Palette.Trim, { shadow = false })
		end
	end
	Kit.ball(m, "Beacon", 7, mid * CF(0, y + 71, 0), Palette.Glow, { material = Neon, shadow = false })
	for side = 0, 3 do
		-- (Each side is built facing +Z.)
		local c = mid * A(0, side * math.pi / 2, 0) * CF(0, y, 14)
		Kit.block(m, "Bay", V(17, 33, 3), c * CF(0, 16.5, 0.6), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "BayGlow", V(14.6, 31.4, 0.4), c * CF(0, 15.7, 2.1), Palette.Glow, { material = Neon, shadow = false })
		Kit.block(m, "Glass", V(13.4, 30, 0.6), c * CF(0, 15, 2.2), Palette.Blue, { material = Glass, fade = 0.15, shadow = false })
		local door = Kit.block(m, "Door", V(10, 12, 0.7), c * CF(0, 6, 2.4), Palette.shade(Palette.Glow, 0.25), { material = Neon, fade = 0.1, shadow = false })
		door:SetAttribute("Prompt", "ride")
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
		Scenery.crown(m, c * CF(0, 39, 1.6) * A(0, math.pi, 0), 9)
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

-- A shop: a slate box with a lit counter, a striped awning and its name on the roof.
function Lobby.stand(parent: Instance, s: Plot.Shop, colour: Color3, title: string): Model
	local c = Plot.around(s.turn, s.far)
	local m = Kit.model(parent, "Shop" .. s.name)
	Kit.block(m, "Slab", V(26, 0.8, 20), c * CF(0, 0.4, 0), Palette.Path, { studs = "T", solid = true, shadow = false })
	Kit.block(m, "Back", V(22, 13, 1.4), c * CF(0, 7, -7), Palette.Slate, { solid = true })
	for _, x in { -10.3, 10.3 } do
		Kit.block(m, "Side", V(1.4, 13, 9.8), c * CF(x, 7, -1.4), Palette.SlateLight, { solid = true, shadow = false })
		local out = if x > 0 then 1 else -1
		Kit.block(m, "Plinth", V(0.7, 2, 11.6), c * CF(x + out * 0.9, 1.8, -2.2), Palette.SlateLight, { shadow = false })
		Kit.block(m, "SideRim", V(0.4, 7.4, 6.4), c * CF(x + out * 0.8, 7.6, -2), Palette.Trim, { shadow = false })
		Kit.block(m, "SidePanel", V(0.4, 6.4, 5.4), c * CF(x + out * 0.95, 7.6, -2), shade(colour, -0.1), { shadow = false })
		Kit.block(m, "Post", V(1.8, 13, 1.8), c * CF(x, 7, 4), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "PostGlow", V(0.4, 9, 0.4), c * CF(x, 6, 5), shade(colour, 0.2), { material = Neon, shadow = false })
	end
	Kit.block(m, "Roof", V(23.4, 1.2, 14.6), c * CF(0, 14, -1.4), Palette.Trim, { solid = true })
	-- (Seen from behind, by anyone walking out of a base: a plinth, panels, a window and some stock.)
	Kit.block(m, "Plinth", V(22.8, 2, 0.8), c * CF(0, 1.8, -7.8), Palette.SlateLight, { shadow = false })
	for _, x in { -10.5, -3.7, 3.7, 10.5 } do
		Kit.block(m, "Rib", V(1.2, 10.6, 0.7), c * CF(x, 8, -7.8), Palette.SlateLight, { shadow = false })
	end
	Kit.block(m, "Cornice", V(23.4, 0.9, 1.2), c * CF(0, 12.9, -7.9), Palette.Trim, { shadow = false })
	Kit.block(m, "RearGlow", V(22.4, 0.3, 0.3), c * CF(0, 12.3, -8.2), shade(colour, 0.2), { material = Neon, shadow = false })
	Kit.block(m, "RearWindow", V(5.8, 5.4, 0.3), c * CF(0, 7.6, -7.8), shade(colour, 0.3), { material = Neon, fade = 0.15, shadow = false })
	Kit.block(m, "RearBar", V(5.8, 0.4, 0.5), c * CF(0, 7.6, -7.9), Palette.Trim, { shadow = false })
	for _, b in { { -7.2, 0, 3.2, 0.1 }, { -6.6, 3.2, 2.2, 0.5 }, { 7, 0, 2.8, -0.2 } } do
		Kit.block(m, "Crate", V(b[3], b[3], b[3]), c * CF(b[1], 0.8 + b[2] + b[3] / 2, -9.8) * A(0, b[4], 0), Palette.Wood, { shadow = false })
		Kit.block(m, "CrateBand", V(b[3] + 0.16, 0.4, b[3] + 0.16), c * CF(b[1], 0.8 + b[2] + b[3] / 2, -9.8) * A(0, b[4], 0), Palette.WoodDark, { shadow = false })
	end
	Kit.block(m, "Glow", V(19, 8, 0.4), c * CF(0, 7.6, -6.1), shade(colour, 0.35), { material = Neon, fade = 0.2, shadow = false })
	local open = s.name ~= "Leaders"
	goods(m, c, s.name)
	if open then
		Kit.block(m, "Counter", V(17, 3.4, 2.4), c * CF(0, 2.5, 3), Palette.Slate, { solid = true, shadow = false })
		Kit.block(m, "CounterTop", V(18, 0.5, 3.2), c * CF(0, 4.4, 3), Palette.Trim, { solid = true, shadow = false })
		Kit.block(m, "CounterGlow", V(16.4, 0.4, 0.3), c * CF(0, 1.4, 4.3), colour, { material = Neon, shadow = false })
		for n = 0, 6 do
			Kit.block(m, "Awning", V(23.4 / 7, 0.5, 6), c * CF(-10 + n * 23.4 / 7, 11.6, 7) * A(math.rad(22), 0, 0), if n % 2 == 0 then colour else Palette.Trim, { shadow = false })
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
	Scenery.sign(m, "Name", V(20, 5, 0.8), c * CF(0, 17.8, 3.4) * A(0, math.pi, 0) * A(math.rad(8), 0, 0), { { name = "Title", text = title, size = 76, y = 0, high = 1 } }, shade(colour, 0.3), shade(colour, -0.35))
	for _, x in { -14, 14 } do
		Scenery.bush(m, c * CF(x, 0, -2) * A(0, x, 0), 1.2)
	end
	return m
end

local function fountain(parent: Instance, turn: number)
	local c = Plot.around(turn, 70)
	Kit.cylinder(parent, "Basin", 22, 2.4, c * CF(0, 1.2, 0), Palette.SlateLight, { solid = true, shadow = false })
	Kit.cylinder(parent, "Rim", 23, 0.6, c * CF(0, 2.4, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.cylinder(parent, "Water", 19.6, 0.3, c * CF(0, 2.7, 0), shade(Palette.Water, 0.25), { material = Neon, fade = 0.15, shadow = false })
	Kit.cylinder(parent, "Bowl", 9, 1, c * CF(0, 5, 0), Palette.Trim, { shadow = false })
	Kit.cylinder(parent, "Stem", 3, 4.8, c * CF(0, 2.9, 0), Palette.SlateLight, { shadow = false })
	local jet = Kit.egg(parent, "Jet", V(2.6, 9, 2.6), c * CF(0, 9, 0), shade(Palette.Water, 0.5), { material = Neon, fade = 0.2, shadow = false })
	jet:SetAttribute("Jet", 0)
	for n = 1, 6 do
		local drop = Kit.egg(parent, "Drop", V(1.2, 4, 1.2), c * A(0, n / 6 * math.pi * 2, 0) * CF(0, 5.4, 3.6) * A(math.rad(24), 0, 0), shade(Palette.Water, 0.5), { material = Neon, fade = 0.3, shadow = false })
		drop:SetAttribute("Jet", n)
	end
end

-- Where the bridge comes in: a wide arch, a red carpet and two banners.
local function welcome(parent: Instance)
	local c = Plot.around(0, 118) -- (facing the middle: +Z)
	for _, x in { -14, 14 } do
		Kit.block(parent, "Pillar", V(6, 22, 6), c * CF(x, 11, 0), Palette.Trim, { solid = true })
		Kit.block(parent, "PillarFoot", V(7.4, 3, 7.4), c * CF(x, 1.5, 0), Palette.Slate, { solid = true, shadow = false })
		Kit.block(parent, "PillarGlow", V(1, 14, 6.4), c * CF(x, 12, 0), Palette.Warm, { material = Neon, shadow = false })
		Kit.block(parent, "Banner", V(4.4, 9, 0.4), c * CF(x * 1.75, 9, 0), Palette.Red, { shadow = false })
		Kit.block(parent, "BannerPole", V(0.6, 16, 0.6), c * CF(x * 1.75 + 2.6, 8, 0), Palette.Slate, { shadow = false })
		for _, s in { -1, 1 } do
			Scenery.crown(parent, c * CF(x * 1.75, 9.6, s * 0.4) * A(0, if s > 0 then math.pi else 0, 0), 2.8)
		end
		Kit.block(parent, "BridgeWall", V(1.6, 3, 54), c * CF(x * 0.55, 1.4, -36), Palette.Trim, { solid = true, shadow = false })
		Scenery.lamp(parent, c * CF(x * 0.72, 0, -12))
	end
	Kit.block(parent, "ArchTop", V(34.4, 5, 6.4), c * CF(0, 24, 0), Palette.Slate, { solid = true })
	Kit.block(parent, "ArchCap", V(37, 1.2, 7.4), c * CF(0, 27, 0), Palette.Trim, { shadow = false })
	Scenery.sign(parent, "Welcome", V(24, 6.4, 7), c * CF(0, 23.4, 0), { { name = "Over", text = "SNATCH A", size = 74, y = 0.04, high = 0.34, colour = Palette.Warm }, { name = "Title", text = "COCOON", size = 142, y = 0.36, high = 0.6 } }, Palette.Gold, Color3.fromRGB(28, 52, 120), true)
	Scenery.crown(parent, c * CF(0, 31, 0), 8)
	Kit.block(parent, "Bridge", V(16, 3, 90), c * CF(0, -1.36, -54), Palette.PathLight, { studs = "T", solid = true, shadow = false })
	Kit.block(parent, "Carpet", V(6, 0.1, 34), c * CF(0, 0.34, -2), Palette.Red, { shadow = false })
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
	local n = math.floor(wide / 2.4)
	for k = 1, n do
		local x = (k - (n + 1) / 2) * 2.3
		Kit.block(parent, "Leaf", V(2, 1.1, 3.2), at * CF(x, 1.4 + (k % 3) * 0.04, 0) * A(0, k * 0.9, 0), shade(Palette.Leaf, (k % 3) * 0.07), { shadow = false })
		for _, z in { -0.9, 0.9 } do
			Kit.ball(parent, "Flower", 1.05, at * CF(x + z * 0.5, 2.3 + (k % 2) * 0.35, z), if (k + (if z > 0 then 1 else 0)) % 2 == 0 then colour else Palette.White, { shadow = false })
		end
	end
end

local function planting(parent: Instance)
	-- Flowers round the plaza, between one path and the next. (The fountains have two of the gaps.)
	-- (In front of a shop, one either side, so nobody walks through the flowers to get to it.)
	local shops: { [number]: boolean } = {}
	for _, s in Plot.Shops do
		shops[s.turn] = true
	end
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
	-- Lamps down every path, benches and trees between them.
	for k = 0, Plot.COUNT do
		for n, far in { 52, 90 } do
			for _, s in { -1, 1 } do
				if not (k == 0 and n == 2) then
					Scenery.lamp(parent, Plot.around(k * 40, far) * CF(s * 8, 0, 0))
				end
			end
		end
		local between = k * 40 + 20
		if k % 2 == 1 then
			Scenery.bench(parent, Plot.around(between, 90) * A(0, 0, 0))
		end
		local blossom = k % 3 == 2
		Scenery.tree(parent, Plot.around(between + 8, 86) * A(0, k, 0), 1, if blossom then Palette.Blossom else nil)
		Scenery.tree(parent, Plot.around(between - 8, 86) * A(0, k * 2, 0), 1.15, shade(Palette.Leaf, 0.05))
		Scenery.bush(parent, Plot.around(between + 7, 53) * A(0, k, 0), 1.3)
		Scenery.bush(parent, Plot.around(between - 7, 53) * A(0, k * 3, 0), 1.2, shade(Palette.Leaf, 0.1))
		-- Between the bases, out to the edge.
		for n, far in { 140, 168, 194 } do
			local at = Plot.around(between, far) * A(0, n * k, 0)
			if n == 2 and k % 2 == 0 then
				Scenery.rock(parent, at * CF(0, 1.6, 0), V(7, 5, 6), Palette.SlateLight)
			elseif k ~= 0 and k ~= 8 or n == 3 then
				Scenery.tree(parent, at, 1.1 + n * 0.12, if (k + n) % 5 == 0 then Palette.Blossom else nil)
			end
		end
	end
end

function Lobby.build(parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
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
	welcome(folder)
	planting(folder)
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = folder
	for k = 1, Plot.COUNT do
		Base.build(bases, Plot.frame(k), k)
	end
	folder.Parent = parent
	return folder
end

return Lobby
