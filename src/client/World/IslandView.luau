--!strict
-- Luxury Island on a guest's own screen (shared/Island has the plan; the server builds it and keeps
-- every reward):
--   The island's light  while they're on it, the sky, the sun, the haze, the bloom and the grade of
--                       the light they chose (Golden Hour, Azure Noon, Rosé Dawn, Moonlit, Starlit),
--                       and the house's own light put back exactly when they leave; the island's
--                       life (firelight, lit rooms, glitter on the water, fireflies, gulls, flags,
--                       surf) is World/IslandLife's, in step with it
--   The day's pearls    each one still to find, a pearl in an open shell with a column of bubbles
--                       rising from it; swim down beside one and it's brought up (the server
--                       decides, from where it truly sees them)
--   The jets            theirs on the airstrip in their livery; the Jet Gallery's models in theirs
--   The flight          a few seconds in the jet's cabin, clouds streaming past the windows, while
--                       the island (or the house) is made ready around them: in from black, out
--                       through a bright cloud, and the camera brought down to them from above
--                       before it's theirs again (never left stuck); any key skips it
-- Only this screen sees any of it.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Config = require(ReplicatedStorage.Shared.Config)
local Plan = require(ReplicatedStorage.Shared.Island)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Sound = require(script.Parent.Parent.Sound)
local IslandLife = require(script.Parent.IslandLife)

local IslandView = {}

-- Set by Main: a notice on screen, and the island's state changed (the HUD redraws).
IslandView.notice = function(_title: string, _line: string, _seconds: number?) end
IslandView.changed = function(_state: { [string]: any }) end
-- Set by Main: the screen's keys and cards step aside for the flight, and come back after it.
IslandView.cinematic = function(_on: boolean) end

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local function origin(): Vector3
	local o = ((Config.data :: any).Attractions.island or {}).origin
	if type(o) == "table" then
		return Vector3.new(o[1], o[2], o[3])
	end
	return Vector3.zero
end

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function sound(name: string, volume: number?)
	pcall(Sound.play, name, volume or 0.6)
end

---------------------------------------------------------------------------------------------------
-- The island's light
---------------------------------------------------------------------------------------------------
type Preset = {
	clock: number,
	latitude: number,
	brightness: number,
	ambient: Color3,
	outdoor: Color3,
	top: Color3,
	bottom: Color3,
	exposure: number,
	diffuse: number, -- EnvironmentDiffuseScale: the sky's light in every surface
	specular: number, -- EnvironmentSpecularScale: the sky in the water, the glass and the gold
	softness: number, -- ShadowSoftness
	atmo: { density: number, offset: number, colour: Color3, decay: Color3, glare: number, haze: number },
	bloom: { intensity: number, size: number, threshold: number },
	rays: { intensity: number, spread: number },
	grade: { tint: Color3, saturation: number, contrast: number, brightness: number },
	sun: number, -- the sun's size in the sky
	stars: number,
}

local PRESETS: { [string]: Preset } = {
	-- The sun low over the sea in the west: warm light raking across the island, long shadows, a
	-- peach haze on the horizon deepening to rose, a soft bloom on the lamps and the water.
	golden = {
		clock = 17.55, latitude = 24, brightness = 2.8,
		ambient = rgb(112, 88, 80), outdoor = rgb(170, 130, 112), top = rgb(255, 196, 132), bottom = rgb(118, 72, 56), exposure = 0.1,
		diffuse = 1, specular = 1, softness = 0.22,
		atmo = { density = 0.32, offset = 0.24, colour = rgb(255, 204, 168), decay = rgb(236, 120, 96), glare = 0.7, haze = 1.9 },
		bloom = { intensity = 0.8, size = 28, threshold = 0.9 }, rays = { intensity = 0.13, spread = 0.8 },
		grade = { tint = rgb(255, 238, 220), saturation = 0.16, contrast = 0.1, brightness = 0.02 }, sun = 24, stars = 0,
	},
	azure = {
		clock = 13.2, latitude = 18, brightness = 3.1,
		ambient = rgb(120, 130, 142), outdoor = rgb(152, 164, 178), top = rgb(255, 250, 240), bottom = rgb(120, 150, 170), exposure = 0.02,
		diffuse = 1, specular = 1, softness = 0.15,
		atmo = { density = 0.22, offset = 0.08, colour = rgb(206, 228, 255), decay = rgb(150, 192, 240), glare = 0.12, haze = 0.5 },
		bloom = { intensity = 0.5, size = 24, threshold = 0.95 }, rays = { intensity = 0.05, spread = 0.6 },
		grade = { tint = rgb(246, 252, 255), saturation = 0.2, contrast = 0.06, brightness = 0.01 }, sun = 18, stars = 0,
	},
	dawn = {
		clock = 6.35, latitude = 24, brightness = 2.2,
		ambient = rgb(128, 100, 122), outdoor = rgb(170, 132, 152), top = rgb(255, 196, 206), bottom = rgb(130, 90, 120), exposure = 0.1,
		diffuse = 1, specular = 1, softness = 0.3,
		atmo = { density = 0.3, offset = 0.2, colour = rgb(255, 208, 218), decay = rgb(238, 140, 172), glare = 0.5, haze = 1.4 },
		bloom = { intensity = 0.75, size = 28, threshold = 0.92 }, rays = { intensity = 0.12, spread = 0.72 },
		grade = { tint = rgb(255, 238, 242), saturation = 0.1, contrast = 0.06, brightness = 0.02 }, sun = 22, stars = 0,
	},
	moonlit = {
		clock = 0.6, latitude = 24, brightness = 0.7,
		ambient = rgb(64, 74, 106), outdoor = rgb(76, 96, 138), top = rgb(170, 190, 255), bottom = rgb(40, 50, 90), exposure = 0.3,
		diffuse = 0.8, specular = 1, softness = 0.4,
		atmo = { density = 0.34, offset = 0.14, colour = rgb(124, 144, 196), decay = rgb(72, 92, 152), glare = 0.1, haze = 0.8 },
		bloom = { intensity = 1.0, size = 34, threshold = 0.84 }, rays = { intensity = 0.03, spread = 0.5 },
		grade = { tint = rgb(222, 232, 255), saturation = -0.05, contrast = 0.1, brightness = 0.0 }, sun = 20, stars = 3000,
	},
	starlit = {
		clock = 23.2, latitude = 24, brightness = 0.5,
		ambient = rgb(52, 58, 92), outdoor = rgb(60, 72, 118), top = rgb(150, 170, 255), bottom = rgb(30, 36, 70), exposure = 0.35,
		diffuse = 0.7, specular = 1, softness = 0.45,
		atmo = { density = 0.28, offset = 0.1, colour = rgb(84, 100, 160), decay = rgb(40, 50, 110), glare = 0, haze = 0.4 },
		bloom = { intensity = 1.0, size = 34, threshold = 0.84 }, rays = { intensity = 0, spread = 0.5 },
		grade = { tint = rgb(214, 224, 255), saturation = 0, contrast = 0.12, brightness = 0.0 }, sun = 18, stars = 5000,
	},
}
IslandView.PRESETS = PRESETS

local LIGHT_PROPS = { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ShadowSoftness" }
type Saved = { props: { [string]: any }, stash: { Instance } }
local saved: Saved? = nil
local made: { [string]: Instance } = {}
local theme: string? = nil

local function ours(i: Instance): boolean
	return string.sub(i.Name, 1, 6) == "Island" or i.Name == "MaisonPhotoGrade" or i.Name == "MaisonPhotoFocus" or i.Name == "AreaMood"
end

-- The house's own sky and effects step aside while the island's are up (put back on leaving).
local function stashHouse(s: Saved)
	for _, c in Lighting:GetChildren() do
		if not ours(c) and (c:IsA("Atmosphere") or c:IsA("Sky") or c:IsA("BloomEffect") or c:IsA("SunRaysEffect") or c:IsA("ColorCorrectionEffect")) then
			table.insert(s.stash, c)
			pcall(function()
				c.Parent = nil
			end)
		end
	end
end

local function effect(class: string, name: string): Instance
	local e = made[name]
	if e and e.Parent == Lighting then
		return e
	end
	local n = Instance.new(class)
	n.Name = name
	n.Parent = Lighting
	made[name] = n
	return n
end

-- Lights the island in preset `id` (and keeps it so while they're there).
function IslandView.light(id: string)
	local p = PRESETS[id] or PRESETS.golden
	local s = saved
	if not s then
		local fresh: Saved = { props = {}, stash = {} }
		for _, k in LIGHT_PROPS do
			pcall(function()
				fresh.props[k] = (Lighting :: any)[k]
			end)
		end
		saved = fresh
		s = fresh
	end
	stashHouse(s :: Saved)
	local L = Lighting :: any
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local planned = Plan.themeById[id]
	pcall(function()
		L.ClockTime = if planned then planned.clock else p.clock
		L.GeographicLatitude = p.latitude
		L.Brightness = p.brightness
		L.Ambient = p.ambient
		L.OutdoorAmbient = p.outdoor
		L.ColorShift_Top = p.top
		L.ColorShift_Bottom = p.bottom
		L.ExposureCompensation = p.exposure
	end)
	pcall(function()
		L.EnvironmentDiffuseScale = p.diffuse
		L.EnvironmentSpecularScale = p.specular
		L.ShadowSoftness = p.softness
	end)
	pcall(function()
		local sky = effect("Sky", "IslandSky") :: any
		sky.SunAngularSize = p.sun
		sky.MoonAngularSize = 14
		sky.StarCount = p.stars
		sky.CelestialBodiesShown = true
		local a = effect("Atmosphere", "IslandAtmosphere") :: any
		a.Density, a.Offset, a.Color, a.Decay, a.Glare, a.Haze = p.atmo.density, p.atmo.offset, p.atmo.colour, p.atmo.decay, p.atmo.glare, p.atmo.haze
		local b = effect("BloomEffect", "IslandBloom") :: any
		-- (A phone draws a softer, smaller bloom.)
		b.Intensity, b.Size, b.Threshold = p.bloom.intensity * (if phone then 0.7 else 1), if phone then math.min(p.bloom.size, 20) else p.bloom.size, p.bloom.threshold
		local r = effect("SunRaysEffect", "IslandRays") :: any
		r.Intensity, r.Spread = p.rays.intensity, p.rays.spread
		local g = effect("ColorCorrectionEffect", "IslandGrade") :: any
		g.TintColor, g.Saturation, g.Contrast, g.Brightness = p.grade.tint, p.grade.saturation, p.grade.contrast, p.grade.brightness
	end)
	IslandLife.theme(if PRESETS[id] then id else "golden")
	theme = id
end

-- The house's own light, exactly as it was.
function IslandView.unlight()
	for _, e in made do
		e:Destroy()
	end
	made = {}
	local s = saved
	if s then
		for k, v in s.props do
			pcall(function()
				(Lighting :: any)[k] = v
			end)
		end
		for _, c in s.stash do
			pcall(function()
				c.Parent = Lighting
			end)
		end
	end
	saved = nil
	theme = nil
end

function IslandView.theme(): string?
	return theme
end

---------------------------------------------------------------------------------------------------
-- The jets in their liveries
---------------------------------------------------------------------------------------------------
local function paint(model: Instance, liveryId: string)
	local l = Plan.liveryById[liveryId] or Plan.liveryById.ivory
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local which = d:GetAttribute("Livery")
			if which == "body" then
				d.Color = l.body
				d.Material = if l.id == "sovereign" then Enum.Material.Metal else Enum.Material.SmoothPlastic
				d.Reflectance = if l.id == "sovereign" then 0.25 else 0.12
			elseif which == "trim" then
				d.Color = l.trim
			elseif which == "stripe" then
				d.Color = l.stripe
				d.Material = if l.id == "aurora" then Enum.Material.Neon else Enum.Material.Metal
			end
		end
	end
end
IslandView.paint = paint

local function island(): Instance?
	local a = Workspace:FindFirstChild("Attractions")
	return a and a:FindFirstChild("LuxuryIsland")
end

local function paintAll()
	local isle = island()
	if not isle then
		return
	end
	local strip = isle:FindFirstChild("Airstrip")
	local jet = strip and strip:FindFirstChild("Jet")
	if jet then
		local mine = player:GetAttribute("JetLivery")
		paint(jet, if type(mine) == "string" then mine else "ivory")
	end
	local gallery = isle:FindFirstChild("JetGallery")
	if gallery then
		for _, m in gallery:GetChildren() do
			local id = m:GetAttribute("Livery")
			if m.Name == "Jet" and type(id) == "string" and m:GetAttribute("Painted") ~= id then
				paint(m, id)
				m:SetAttribute("Painted", id)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The day's pearls
---------------------------------------------------------------------------------------------------
local pearls: { [number]: Model } = {}
local asking: { [number]: number } = {}
local pearlFolder: Folder? = nil

local function clearPearls()
	for _, m in pearls do
		m:Destroy()
	end
	pearls = {}
end

local function pearlModel(at: Vector3, n: number): Model
	local m = Instance.new("Model")
	m.Name = "IslandPearl"
	m:SetAttribute("Pearl", n)
	local function bit(name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material, transparency: number?, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		if shape then
			p.Shape = shape
		end
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = material
		p.Transparency = transparency or 0
		p.Parent = m
		return p
	end
	local shell = rgb(246, 226, 222)
	bit("ShellBottom", Vector3.new(2.6, 0.5, 2.4), CFrame.new(at + Vector3.new(0, -0.2, 0)), shell, Enum.Material.SmoothPlastic, 0, Enum.PartType.Ball)
	bit("ShellTop", Vector3.new(2.6, 0.5, 2.4), CFrame.new(at + Vector3.new(0, 0.7, 0.9)) * CFrame.Angles(math.rad(-50), 0, 0), shell, Enum.Material.SmoothPlastic, 0, Enum.PartType.Ball)
	local pearl = bit("Pearl", Vector3.new(0.95, 0.95, 0.95), CFrame.new(at + Vector3.new(0, 0.35, 0)), rgb(252, 248, 240), Enum.Material.SmoothPlastic, 0, Enum.PartType.Ball)
	pearl.Reflectance = 0.35
	bit("Glow", Vector3.new(2.8, 2.8, 2.8), CFrame.new(at + Vector3.new(0, 0.35, 0)), rgb(226, 242, 255), Enum.Material.Neon, 0.8, Enum.PartType.Ball)
	-- A column of bubbles rising to the surface: how they're found from above.
	local attach = Instance.new("Attachment")
	attach.Parent = pearl
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Name = "Bubbles"
	bubbles.Rate = 7
	bubbles.Lifetime = NumberRange.new(2.4, 3.4)
	bubbles.Speed = NumberRange.new(2.4, 3.6)
	bubbles.SpreadAngle = Vector2.new(8, 8)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.34) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.85, 0.5), NumberSequenceKeypoint.new(1, 1) })
	bubbles.Color = ColorSequence.new(rgb(236, 250, 255))
	bubbles.LightEmission = 0.4
	bubbles.Parent = attach
	return m
end

local function holder(): Folder
	local f = pearlFolder
	if f and f.Parent then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "MaisonIsland"
	nf.Parent = Workspace
	pearlFolder = nf
	return nf
end

-- Draws the day's pearls still to find (from the server's state).
local function drawPearls(st: { [string]: any })
	clearPearls()
	local spots = if type(st.pearlSpots) == "table" then st.pearlSpots else {}
	local taken = if type(st.pearlTaken) == "table" then st.pearlTaken else {}
	local o = origin()
	for n, spot in spots do
		local at = Plan.PEARL_SPOTS[spot]
		if at and not taken[n] then
			local m = pearlModel(o + at, n)
			m.Parent = holder()
			pearls[n] = m
		end
	end
end

-- A guest beside a pearl: the server is asked to bring it up (once at a time per pearl).
local function reach(root: BasePart)
	local o = origin()
	local p = root.CFrame.Position
	for n, m in pearls do
		local spot = m:GetAttribute("Pearl")
		local pearl = m:FindFirstChild("Pearl")
		if spot and pearl and pearl:IsA("BasePart") and (pearl.CFrame.Position - p).Magnitude <= Plan.PEARL_REACH - 1 then
			if (asking[n] or -math.huge) + 2 < os.clock() then
				asking[n] = os.clock()
				task.spawn(function()
					local r = ask({ op = "act", id = "island", act = "pearl", n = n })
					if r and r.ok == true then
						local had = pearls[n]
						if had then
							had:Destroy()
							pearls[n] = nil
						end
						sound("reward", 0.7)
						local set = tonumber(r.set) or 0
						IslandView.notice("A pearl from the lagoon", string.format("+%d Gilt  ·  %d of %d today%s", tonumber(r.gilt) or 0, tonumber(r.got) or 0, tonumber(r.of) or 5, if set > 0 then string.format("  ·  all five: +%d Gilt more", set) else ""), 3)
						if type(r.state) == "table" then
							IslandView.changed(r.state)
						end
					end
				end)
			end
		end
	end
	local _ = o
end

---------------------------------------------------------------------------------------------------
-- The flight: a few seconds in the jet's cabin
---------------------------------------------------------------------------------------------------
local flying = false

local function cabinPart(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material, transparency: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = material
	p.Transparency = transparency or 0
	p.Parent = parent
	return p
end

-- The cabin, built far up in the sky: ivory leather and walnut, oval windows (a few shades half
-- drawn), club seats with armrests, pillows and gold piping facing across tables set with white
-- orchids, two glasses of something sparkling and a bottle on ice; a divan aft, the galley's
-- cabinet, a walnut bulkhead with the flight's map, and a warm glow along the ceiling.
local function buildCabin(at: CFrame, liveryId: string, outbound: boolean): Model
	local m = Instance.new("Model")
	m.Name = "IslandCabin"
	local l = Plan.liveryById[liveryId] or Plan.liveryById.ivory
	local IVORY, WALNUT, CARPET = rgb(236, 228, 212), rgb(92, 56, 34), rgb(206, 194, 172)
	local GOLD, STITCH = rgb(214, 176, 96), rgb(214, 202, 182)
	local floor = cabinPart(m, "Floor", Vector3.new(9, 0.4, 30), at * CFrame.new(0, -0.2, 0), CARPET, Enum.Material.Fabric)
	cabinPart(m, "Aisle", Vector3.new(2.2, 0.05, 28), at * CFrame.new(0, 0.02, 0), rgb(150, 120, 84), Enum.Material.Fabric)
	cabinPart(m, "Ceiling", Vector3.new(9, 0.4, 30), at * CFrame.new(0, 7.4, 0), IVORY, Enum.Material.SmoothPlastic)
	local glow = cabinPart(m, "CeilingLight", Vector3.new(1.2, 0.1, 26), at * CFrame.new(0, 7.15, 0), rgb(255, 222, 170), Enum.Material.Neon, 0.1)
	local warm = Instance.new("PointLight")
	warm.Color = rgb(255, 214, 160)
	warm.Brightness = 0.9
	warm.Range = 18
	warm.Parent = glow
	local _ = floor
	for _, side in { -1, 1 } do
		-- The side walls: a lower panel and a curve inward above, with the windows between.
		for i = 0, 6 do
			local z = -12 + i * 4
			cabinPart(m, "WallPanel", Vector3.new(0.3, 2.6, 2.4), at * CFrame.new(side * 4.4, 1.3, z), IVORY, Enum.Material.Leather)
			cabinPart(m, "WallUpper", Vector3.new(0.3, 2.4, 2.4), at * CFrame.new(side * 4.1, 6, z) * CFrame.Angles(0, 0, side * math.rad(-18)), IVORY, Enum.Material.SmoothPlastic)
			cabinPart(m, "Pier", Vector3.new(0.3, 7.4, 1.6), at * CFrame.new(side * 4.4, 3.7, z + 2), IVORY, Enum.Material.SmoothPlastic)
			cabinPart(m, "WindowFrame", Vector3.new(0.12, 2.6, 0.24), at * CFrame.new(side * 4.3, 3.9, z - 1.12), WALNUT, Enum.Material.Wood)
			cabinPart(m, "WindowFrame", Vector3.new(0.12, 2.6, 0.24), at * CFrame.new(side * 4.3, 3.9, z + 1.12), WALNUT, Enum.Material.Wood)
			cabinPart(m, "WindowSill", Vector3.new(0.6, 0.12, 2.4), at * CFrame.new(side * 4.1, 2.62, z), WALNUT, Enum.Material.Wood)
			-- (A few shades half drawn, as on any long flight.)
			if (i + (if side > 0 then 1 else 0)) % 3 == 0 then
				cabinPart(m, "Shade", Vector3.new(0.08, 1.1, 2.0), at * CFrame.new(side * 4.28, 4.7, z), rgb(244, 238, 226), Enum.Material.Fabric)
			end
		end
		cabinPart(m, "Ledge", Vector3.new(1.2, 0.2, 28), at * CFrame.new(side * 3.7, 2.6, 0), WALNUT, Enum.Material.Wood)
		cabinPart(m, "LedgeGilt", Vector3.new(1.22, 0.05, 28), at * CFrame.new(side * 3.7, 2.72, 0), GOLD, Enum.Material.Metal)
		-- A wing outside, in the livery, and the engine's glow.
		cabinPart(m, "Wing", Vector3.new(26, 0.7, 7), at * CFrame.new(side * 17, -0.4, 4) * CFrame.Angles(0, side * math.rad(-24), side * math.rad(-4)), l.body, Enum.Material.SmoothPlastic)
		cabinPart(m, "WingEdge", Vector3.new(26, 0.72, 0.5), at * CFrame.new(side * 17, -0.38, 0.6) * CFrame.Angles(0, side * math.rad(-24), side * math.rad(-4)), l.trim, Enum.Material.Metal)
		cabinPart(m, "Winglet", Vector3.new(0.5, 3.6, 3), at * CFrame.new(side * 29.4, 1.2, 9.6) * CFrame.Angles(0, side * math.rad(-24), side * math.rad(-14)), l.trim, Enum.Material.Metal)
		cabinPart(m, "NavLight", Vector3.new(0.5, 0.5, 0.5), at * CFrame.new(side * 29.6, 3.2, 9.8), if side > 0 then rgb(80, 255, 120) else rgb(255, 60, 60), Enum.Material.Neon, 0, Enum.PartType.Ball)
	end
	-- The bulkhead ahead: walnut, a gold plate, and the flight's map.
	cabinPart(m, "Bulkhead", Vector3.new(9, 7.6, 0.4), at * CFrame.new(0, 3.6, -15), WALNUT, Enum.Material.Wood)
	cabinPart(m, "Plate", Vector3.new(2.4, 0.5, 0.1), at * CFrame.new(0, 6.6, -14.75), GOLD, Enum.Material.Metal)
	local screen = cabinPart(m, "MapScreen", Vector3.new(4.2, 2.4, 0.1), at * CFrame.new(0, 4.2, -14.74), rgb(14, 18, 30), Enum.Material.SmoothPlastic)
	cabinPart(m, "MapFrame", Vector3.new(4.5, 2.7, 0.06), at * CFrame.new(0, 4.2, -14.77), GOLD, Enum.Material.Metal)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(420, 240)
	sg.LightInfluence = 0
	sg.Parent = screen
	local function line(text: string, y: number, size: number, colour: Color3, font: Font)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(0, y)
		t.Size = UDim2.new(1, 0, 0, size + 8)
		t.Text = text
		t.TextSize = size
		t.TextColor3 = colour
		t.FontFace = font
		t.Parent = sg
	end
	line(if outbound then "THE MAISON  ✈  LUXURY ISLAND" else "LUXURY ISLAND  ✈  THE MAISON", 46, 24, rgb(255, 214, 120), Brand.Fonts.bodyBold)
	line(if outbound then "Arriving at golden hour" else "Arriving at the Maison tonight", 96, 22, rgb(236, 228, 212), Brand.Fonts.body)
	line("41,000 ft  ·  520 knots  ·  Smooth air", 150, 18, rgb(170, 186, 210), Brand.Fonts.body)
	cabinPart(m, "Aft", Vector3.new(9, 7.6, 0.4), at * CFrame.new(0, 3.6, 15), IVORY, Enum.Material.SmoothPlastic)
	-- Two pairs of club seats across a table: armrests, a pillow, gold piping, stitched seats.
	for _, pair in { -5, 6 } do
		for _, side in { -1, 1 } do
			for _, facing in { -1, 1 } do
				local z = pair + facing * 2.6
				local seat = at * CFrame.new(side * 2.4, 0, z) * CFrame.Angles(0, if facing == 1 then 0 else math.pi, 0)
				cabinPart(m, "Seat", Vector3.new(2.6, 1.4, 2.4), seat * CFrame.new(0, 1.2, 0), IVORY, Enum.Material.Leather)
				cabinPart(m, "Stitch", Vector3.new(2.62, 0.05, 0.08), seat * CFrame.new(0, 1.92, 0), STITCH, Enum.Material.Fabric)
				cabinPart(m, "SeatBack", Vector3.new(2.6, 3.2, 0.7), seat * CFrame.new(0, 3, 1.1), IVORY, Enum.Material.Leather)
				cabinPart(m, "Piping", Vector3.new(2.64, 0.1, 0.74), seat * CFrame.new(0, 4.6, 1.1), GOLD, Enum.Material.Metal)
				cabinPart(m, "Pillow", Vector3.new(1.4, 0.7, 0.4), seat * CFrame.new(0, 4.0, 0.62), rgb(196, 168, 132), Enum.Material.Fabric)
				for _, ax in { -1.42, 1.42 } do
					cabinPart(m, "Armrest", Vector3.new(0.34, 0.6, 2.2), seat * CFrame.new(ax, 2.1, 0.1), IVORY, Enum.Material.Leather)
				end
				cabinPart(m, "SeatBase", Vector3.new(2, 0.6, 2), seat * CFrame.new(0, 0.3, 0), WALNUT, Enum.Material.Wood)
			end
			cabinPart(m, "Table", Vector3.new(2.4, 0.2, 2.2), at * CFrame.new(side * 2.4, 2.4, pair), WALNUT, Enum.Material.Wood)
			cabinPart(m, "TableEdge", Vector3.new(2.44, 0.06, 2.24), at * CFrame.new(side * 2.4, 2.32, pair), GOLD, Enum.Material.Metal)
		end
		-- A white orchid on the left table.
		local vase = at * CFrame.new(-2.9, 2.62, pair + 0.5)
		cabinPart(m, "Vase", Vector3.new(0.5, 0.28, 0.5), vase, rgb(240, 240, 244), Enum.Material.Glass, 0.2, Enum.PartType.Cylinder)
		cabinPart(m, "Stem", Vector3.new(0.06, 0.9, 0.06), vase * CFrame.new(0, 0.55, 0), rgb(70, 120, 60), Enum.Material.SmoothPlastic)
		for k = 0, 3 do
			cabinPart(m, "Bloom", Vector3.new(0.26, 0.26, 0.26), vase * CFrame.new(0.12 + k * 0.08, 0.9 - k * 0.12, 0.04 * k), rgb(252, 248, 252), Enum.Material.SmoothPlastic, 0, Enum.PartType.Ball)
		end
	end
	-- The glasses, and the bottle on ice.
	for _, x in { -2.8, -2.0 } do
		cabinPart(m, "Glass", Vector3.new(0.6, 0.22, 0.22), at * CFrame.new(x, 2.85, -5.2) * CFrame.Angles(0, 0, math.rad(90)), rgb(230, 240, 250), Enum.Material.Glass, 0.4, Enum.PartType.Cylinder)
		cabinPart(m, "Fizz", Vector3.new(0.4, 0.2, 0.2), at * CFrame.new(x, 2.8, -5.2) * CFrame.Angles(0, 0, math.rad(90)), rgb(250, 222, 150), Enum.Material.Neon, 0.3, Enum.PartType.Cylinder)
	end
	local bucket = at * CFrame.new(2.9, 2.85, -5.4)
	cabinPart(m, "IceBucket", Vector3.new(0.7, 0.62, 0.62), bucket * CFrame.Angles(0, 0, math.rad(90)), rgb(206, 210, 218), Enum.Material.Metal, 0, Enum.PartType.Cylinder)
	cabinPart(m, "Bottle", Vector3.new(1.0, 0.26, 0.26), bucket * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(80)), rgb(24, 52, 34), Enum.Material.Glass, 0.05, Enum.PartType.Cylinder)
	cabinPart(m, "Foil", Vector3.new(0.24, 0.27, 0.27), bucket * CFrame.new(0.08, 0.98, 0) * CFrame.Angles(0, 0, math.rad(80)), GOLD, Enum.Material.Foil, 0, Enum.PartType.Cylinder)
	-- Aft: a divan along the right, and the galley's walnut cabinet on the left.
	cabinPart(m, "Divan", Vector3.new(2.2, 1.3, 6), at * CFrame.new(3, 1.1, 11.6), IVORY, Enum.Material.Leather)
	cabinPart(m, "DivanBack", Vector3.new(0.6, 2.4, 6), at * CFrame.new(3.9, 2.6, 11.6), IVORY, Enum.Material.Leather)
	for k = 0, 2 do
		cabinPart(m, "Cushion", Vector3.new(0.5, 1.1, 1.4), at * CFrame.new(3.5, 2.3, 9.8 + k * 1.8), if k == 1 then rgb(170, 60, 70) else rgb(196, 168, 132), Enum.Material.Fabric)
	end
	cabinPart(m, "Galley", Vector3.new(1.6, 3.6, 5), at * CFrame.new(-3.4, 1.8, 11.8), WALNUT, Enum.Material.Wood)
	cabinPart(m, "GalleyTop", Vector3.new(1.7, 0.12, 5.1), at * CFrame.new(-3.4, 3.66, 11.8), GOLD, Enum.Material.Metal)
	for k = 0, 2 do
		cabinPart(m, "Decanter", Vector3.new(0.36, 0.8, 0.36), at * CFrame.new(-3.4, 4.1, 10.4 + k * 1.3), if k == 1 then rgb(150, 60, 30) else rgb(220, 160, 70), Enum.Material.Glass, 0.25)
	end
	return m
end

-- The clouds: each a cluster of soft puffs, around the jet and a sea of them below; the sun low.
local function buildSky(parent: Instance, at: CFrame, outbound: boolean): { { part: Part, offset: Vector3 } }
	local sky = Instance.new("Model")
	sky.Name = "Clouds"
	sky.Parent = parent
	local puffs: { { part: Part, offset: Vector3 } } = {}
	local rng = Random.new(7)
	local tint = if outbound then rgb(255, 236, 222) else rgb(150, 160, 196)
	local under = if outbound then rgb(255, 214, 196) else rgb(112, 122, 160)
	local function cloud(centre: Vector3, size: number, colour: Color3, flat: number)
		for k = 1, 4 do
			local o = centre + Vector3.new(rng:NextNumber(-0.6, 0.6) * size, rng:NextNumber(-0.15, 0.25) * size * flat, rng:NextNumber(-0.7, 0.7) * size)
			local s = size * rng:NextNumber(0.55, 1.0)
			local puff = cabinPart(sky, "Cloud", Vector3.new(s, s * 0.55 * flat, s * 1.25), at * CFrame.new(o), colour, Enum.Material.SmoothPlastic, rng:NextNumber(0.12, 0.3), Enum.PartType.Ball)
			table.insert(puffs, { part = puff, offset = o })
		end
	end
	for i = 1, 14 do
		local side = if i % 2 == 0 then 1 else -1
		cloud(Vector3.new(side * rng:NextNumber(30, 110), rng:NextNumber(-30, 24), rng:NextNumber(-180, 180)), rng:NextNumber(18, 40), tint, 1)
	end
	-- (The sea of cloud far below, streaming past.)
	for i = 1, 22 do
		cloud(Vector3.new(rng:NextNumber(-260, 260), -70 + rng:NextNumber(-6, 6), rng:NextNumber(-180, 180)), rng:NextNumber(40, 70), under, 0.45)
		local _ = i
	end
	-- The sun (or the moon, flying home), low over the cloud sea.
	local orb = cabinPart(sky, "Sun", Vector3.new(36, 36, 36), at * CFrame.new(320, 10, -380), if outbound then rgb(255, 214, 140) else rgb(230, 236, 255), Enum.Material.Neon, 0, Enum.PartType.Ball)
	local halo = cabinPart(sky, "SunHalo", Vector3.new(70, 70, 70), at * CFrame.new(320, 10, -380), if outbound then rgb(255, 170, 110) else rgb(150, 170, 230), Enum.Material.Neon, 0.85, Enum.PartType.Ball)
	local _ = orb
	local _h = halo
	return puffs
end

-- The flight. `outbound`: to the island (else home). Any key or tap ends it early. In from black;
-- the cabin, the clouds streaming past; then out through a bright cloud, and the camera brought
-- down from above to the guest (wherever they've been set down) before it's theirs again. A new
-- flight ends one still showing; a watchdog ends any flight that somehow ran on, so the camera is
-- never left stuck.
local FLIGHT = 8.2 -- seconds in the cabin
local GLIDE = 1.5 -- seconds of the camera coming down to the guest
local ending: (() -> ())? = nil

function IslandView.flight(outbound: boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local stop = ending
	if flying and stop then
		stop()
	end
	flying = true
	pcall(IslandView.cinematic, true)
	-- (The island's music starts in the cabin: the cocktail piano going out, the house's coming home.)
	pcall(Sound.setAttraction, if outbound then "island" else nil)
	local gui = player:FindFirstChild("PlayerGui")
	local screen = Instance.new("ScreenGui")
	screen.Name = "MaisonFlight"
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 80
	screen.ResetOnSpawn = false
	screen.Parent = gui
	local function bar(top: boolean): Frame
		local b = Instance.new("Frame")
		b.Name = if top then "BarTop" else "BarBottom"
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.BorderSizePixel = 0
		b.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		b.Position = UDim2.fromScale(0, if top then 0 else 1)
		b.Size = UDim2.new(1, 0, 0.11, 0)
		b.Parent = screen
		return b
	end
	local barTop = bar(true)
	local foot = bar(false)
	local caps = Instance.new("TextLabel")
	caps.Name = "Caps"
	caps.BackgroundTransparency = 1
	caps.Position = UDim2.new(0, 36, 0, 10)
	caps.Size = UDim2.new(0.6, 0, 0, 16)
	caps.FontFace = Brand.Fonts.bodyBold
	caps.TextSize = 13
	caps.TextXAlignment = Enum.TextXAlignment.Left
	caps.TextColor3 = rgb(255, 204, 90)
	caps.Text = "THE PRIVATE JET"
	caps.TextTransparency = 1
	caps.Parent = foot
	local words = Instance.new("TextLabel")
	words.Name = "Where"
	words.BackgroundTransparency = 1
	words.Position = UDim2.new(0, 36, 0, 28)
	words.Size = UDim2.new(0.6, 0, 0, 30)
	words.FontFace = Brand.Fonts.display
	words.TextSize = 28
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.TextColor3 = rgb(246, 238, 222)
	words.Text = if outbound then "To Luxury Island" else "Home to the Maison"
	words.TextTransparency = 1
	words.Parent = foot
	-- (What the cabin says as the flight goes on.)
	local aside = Instance.new("TextLabel")
	aside.Name = "Aside"
	aside.BackgroundTransparency = 1
	aside.AnchorPoint = Vector2.new(0.5, 0)
	aside.Position = UDim2.new(0.5, 0, 0, 14)
	aside.Size = UDim2.new(0.8, 0, 0, 24)
	aside.FontFace = Brand.Fonts.body
	aside.TextSize = 18
	aside.TextColor3 = rgb(236, 228, 212)
	aside.Text = ""
	aside.TextTransparency = 1
	aside.Parent = barTop
	local skip = Instance.new("TextLabel")
	skip.Name = "Skip"
	skip.BackgroundTransparency = 1
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -36, 0, 22)
	skip.Size = UDim2.fromOffset(200, 18)
	skip.FontFace = Brand.Fonts.body
	skip.TextSize = 12
	skip.TextXAlignment = Enum.TextXAlignment.Right
	skip.TextColor3 = rgb(180, 172, 160)
	skip.Text = "any key to skip"
	skip.Parent = foot
	-- The veil: black at first (the cut to the cabin never seen), then a warm white for the cloud
	-- the jet descends through at the end.
	local veil = Instance.new("Frame")
	veil.Name = "Flash"
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.ZIndex = 5
	veil.Parent = screen
	TweenService:Create(veil, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(caps, TweenInfo.new(0.8), { TextTransparency = 0 }):Play()
	task.delay(0.25, function()
		TweenService:Create(words, TweenInfo.new(0.9), { TextTransparency = 0 }):Play()
	end)
	type Aside = { at: number, text: string }
	local asides: { Aside } = if outbound
		then { { at = 1.4, text = "Welcome aboard. Champagne is served." }, { at = 4.0, text = "Cruising above the clouds, the sun going gold." }, { at = 6.4, text = "Beginning our descent to Luxury Island." } }
		else { { at = 1.4, text = "Welcome aboard. A nightcap is served." }, { at = 4.0, text = "Cruising home under the stars." }, { at = 6.4, text = "The lights of the Maison, ahead." } }
	for _, a in asides do
		task.delay(a.at, function()
			if not screen.Parent then
				return
			end
			TweenService:Create(aside, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.wait(0.3)
			aside.Text = a.text
			TweenService:Create(aside, TweenInfo.new(0.6), { TextTransparency = 0.05 }):Play()
		end)
	end

	-- The cabin, high over the sea, and the sky round it.
	local o = origin()
	local at = CFrame.new(o + Vector3.new(0, 1200, -2600)) * CFrame.Angles(0, math.pi, 0)
	local liveryId = player:GetAttribute("JetLivery")
	local cabin = buildCabin(at, if type(liveryId) == "string" then liveryId else "ivory", outbound)
	local puffs = buildSky(cabin, at, outbound)
	local puffParts: { BasePart } = {}
	for _, p in puffs do
		table.insert(puffParts, p.part)
	end
	cabin.Parent = Workspace
	camera.CameraType = Enum.CameraType.Scriptable
	-- (Standing in the aisle aft: down the cabin to the bulkhead first, then round to the windows,
	-- drifting a little forward.)
	local seat = at * CFrame.new(0.4, 4.7, 7.4)
	local t = 0
	local done = false
	local conns: { RBXScriptConnection } = {}
	local function cabinView(): CFrame
		local u = math.clamp(t / FLIGHT, 0, 1)
		local ease = u * u * (3 - 2 * u)
		local yaw = math.rad(-4) + (math.rad(-58) - math.rad(-4)) * ease
		local dip = math.clamp((t - 6.4) / 1.8, 0, 1)
		local pitch = math.rad(-7) + math.rad(-4) * dip * dip * (3 - 2 * dip)
		local bank = math.sin(t * 0.6) * math.rad(2.2)
		local sway = Vector3.new(math.sin(t * 1.3) * 0.04, math.sin(t * 2.1) * 0.03, 0)
		return seat * CFrame.new(0, 0, -1.2 * ease) * CFrame.Angles(pitch, yaw + math.sin(t * 0.4) * math.rad(2), bank) + sway
	end
	-- The very end: the camera theirs again, the screen gone.
	local function release()
		for _, c in conns do
			c:Disconnect()
		end
		conns = {}
		pcall(function()
			cabin:Destroy()
		end)
		pcall(function()
			camera.CameraType = Enum.CameraType.Custom
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				camera.CameraSubject = hum
			end
		end)
		pcall(IslandView.cinematic, false)
		pcall(function()
			screen:Destroy()
		end)
		if ending == release then
			ending = nil
		end
		flying = false
	end
	ending = release
	local function finish()
		if done then
			return
		end
		done = true
		for _, c in conns do
			c:Disconnect()
		end
		conns = {}
		-- Out through a bright cloud...
		veil.BackgroundColor3 = if outbound then rgb(255, 244, 226) else rgb(226, 232, 246)
		TweenService:Create(veil, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { BackgroundTransparency = 0 }):Play()
		task.delay(0.45, function()
			if ending ~= release then
				return
			end
			pcall(function()
				cabin:Destroy()
			end)
			-- ...and down from above to the guest, where they've been set down.
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local from: CFrame? = nil
			local to: CFrame? = nil
			if root and root:IsA("BasePart") then
				local p = root.Position
				local look = root.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				local f = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
				to = CFrame.lookAt(p - f * 12 + Vector3.new(0, 4.5, 0), p + f * 4 + Vector3.new(0, 1.5, 0))
				from = CFrame.lookAt(p - f * 60 + Vector3.new(0, 34, 0), p + f * 40)
			end
			TweenService:Create(veil, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(barTop, TweenInfo.new(GLIDE, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -0.12) }):Play()
			TweenService:Create(foot, TweenInfo.new(GLIDE, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, 1.12) }):Play()
			if from and to then
				local a, b = from :: CFrame, to :: CFrame
				camera.CFrame = a
				local g = 0
				table.insert(conns, RunService.RenderStepped:Connect(function(dt: number)
					g += dt
					local u = math.clamp(g / GLIDE, 0, 1)
					local e = 1 - (1 - u) ^ 3
					camera.CFrame = a:Lerp(b, e)
					if u >= 1 then
						release()
					end
				end))
			end
			task.delay(GLIDE + 0.1, function()
				if ending == release then
					release()
				end
			end)
		end)
	end
	table.insert(conns, RunService.RenderStepped:Connect(function(dt: number)
		t += dt
		local ok = pcall(function()
			camera.CFrame = cabinView()
			-- The clouds stream past (and sink away as the jet descends): moved all at once.
			local sink = if t > 6.4 then (t - 6.4) * 6 else 0
			local cfs: { CFrame } = {}
			for _, p in puffs do
				local z = ((p.offset.Z + t * 150 + 180) % 360) - 180
				table.insert(cfs, at * CFrame.new(p.offset.X, p.offset.Y + sink, z))
			end
			Workspace:BulkMoveTo(puffParts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end)
		if not ok or t >= FLIGHT then
			finish()
		end
	end))
	table.insert(conns, UserInputService.InputBegan:Connect(function(input: InputObject)
		if t > 0.6 and (input.UserInputType == Enum.UserInputType.Keyboard or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.Gamepad1) then
			finish()
		end
	end))
	-- (The watchdog: whatever happens, the camera is the guest's again soon after.)
	task.delay(FLIGHT + GLIDE + 3, function()
		if ending == release then
			release()
		end
	end)
	sound(if outbound then "enter" else "leave", 0.6)
end

function IslandView.flying(): boolean
	return flying
end

---------------------------------------------------------------------------------------------------
-- On the island, and off it
---------------------------------------------------------------------------------------------------
local onIsland = false
local lastState: { [string]: any }? = nil

-- The server's word on the island (pearls, the light, the livery): drawn again.
function IslandView.update(st: { [string]: any })
	lastState = st
	if onIsland then
		drawPearls(st)
		if type(st.theme) == "string" and st.theme ~= theme then
			IslandView.light(st.theme)
		end
		paintAll()
	end
end

function IslandView.state(): { [string]: any }?
	return lastState
end

local function arrive()
	onIsland = true
	local id = player:GetAttribute("IslandTheme")
	local chosen = if type(id) == "string" then id else "golden"
	pcall(IslandLife.enter, if PRESETS[chosen] then chosen else "golden")
	IslandView.light(chosen)
	paintAll()
	task.spawn(function()
		local st = ask({ op = "state", id = "island" })
		if st and st.ok == true and onIsland then
			IslandView.update(st)
			IslandView.changed(st)
		end
	end)
end

local function depart()
	onIsland = false
	clearPearls()
	pcall(IslandLife.leave)
	IslandView.unlight()
end

function IslandView.on(): boolean
	return onIsland
end

function IslandView.start()
	local function follow()
		local here = player:GetAttribute(AttractionList.ATTRIBUTE) == "island"
		if here and not onIsland then
			arrive()
		elseif not here and onIsland then
			depart()
		end
	end
	player:GetAttributeChangedSignal(AttractionList.ATTRIBUTE):Connect(follow)
	player:GetAttributeChangedSignal("IslandTheme"):Connect(function()
		local id = player:GetAttribute("IslandTheme")
		if onIsland and type(id) == "string" then
			IslandView.light(id)
		end
	end)
	player:GetAttributeChangedSignal("JetLivery"):Connect(function()
		if onIsland then
			paintAll()
		end
	end)
	follow()
	local acc, keep = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		if not onIsland then
			return
		end
		acc += dt
		keep += dt
		if acc >= 0.25 then
			acc = 0
			local c = player.Character
			local root = c and c:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				reach(root)
			end
		end
		-- (Every two seconds: the island's light kept, and the jets painted as they stream in.)
		if keep >= 2 then
			keep = 0
			if theme then
				IslandView.light(theme)
			end
			paintAll()
		end
	end)
end

return IslandView
