--!strict
-- (Build 115) The Executive Suite, built for THE HOURLY HEIST (shared/Executive says where
-- everything is; server/Attractions/Executive runs it). From the Anteroom's lift, in order:
--
--   The lift lobby    black marble, navy silk, the departure board; where guests wait to go down.
--   The car           brass and smoked mirror for twenty; its doors at either end.
--   The Grand Hall    a double-height gallery: crystal chandeliers, oil paintings in gilt frames,
--                     marble sculptures on plinths, an oxblood runner to the maze's gate.
--   The maze          a corridor of laser gates with seven rooms off it, each its own world and
--                     each holding one clue: the Portrait Gallery, the Server Vault, the Sculpture
--                     Court (a raised plinth up a stair), the Wine Cellar (three valves), the
--                     Observatory, the Trading Floor (its great ticker), the Archive (six ledgers).
--                     Seventeen cameras on the walls. The walls built are exactly the walls the
--                     server judges sight by (Plan.Walls): what hides a guest on screen hides them.
--   The vault door    a great round steel door with its two keypads.
--   The Suite         his penthouse: walnut and navy, crystal, a wall of glass over the city at
--                     night, his treasury (fourteen pieces), four control-point rings, the
--                     furniture you hide behind (Plan.Cover, built to the stud), his desk.
--   The lift          brass, at the back: the way out.
-- Everything here is anchored; the doors are moved by the server (ExecutiveBuild.door), never by a
-- screen. Decoration is off the query list and, off the floor, walked through.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Furniture = require(ReplicatedStorage.Shared.Furniture)
local HolidayProps = require(ReplicatedStorage.Shared.HolidayProps)
local Plan = require(ReplicatedStorage.Shared.Executive)
local Kit = require(script.Parent.Parent.World.Kit)
local Portal = require(script.Parent.Parent.Holidays.Portal)

local ExecutiveBuild = {}

type DoorPart = { part: BasePart, shut: CFrame, open: CFrame }

export type Built = {
	root: Model,
	actors: Folder,
	doors: { [string]: { DoorPart } },
	doorShut: { [string]: boolean },
	cluePrompts: { [number]: { ProximityPrompt } },
	clueLights: { [number]: { BasePart } },
	valves: { [number]: BasePart },
	valvePrompts: { [number]: ProximityPrompt },
	keypads: { ProximityPrompt },
	treasurePrompts: { [string]: ProximityPrompt },
	treasureGlow: { [string]: BasePart },
	keyPart: BasePart,
	keyPrompt: ProximityPrompt,
	rings: { [string]: BasePart },
	locks: { [string]: BasePart },
	gates: { [number]: { BasePart } },
	cameras: { BasePart },
}

local L = Kit.Looks
local rgb = Color3.fromRGB
local V = Vector3.new

local function look(colour: Color3, material: Enum.Material, reflectance: number?, transparency: number?): Kit.Look
	return { color = colour, material = material, reflectance = reflectance, transparency = transparency } :: any
end

local BLACK_MARBLE = look(rgb(16, 16, 20), Enum.Material.Marble, 0.12)
local BONE_MARBLE = look(rgb(228, 220, 204), Enum.Material.Marble, 0.06)
local WALNUT = look(rgb(66, 40, 24), Enum.Material.Wood)
local DARK_WALNUT = look(rgb(38, 23, 15), Enum.Material.Wood)
local PARQUET = look(rgb(92, 58, 34), Enum.Material.WoodPlanks)
local SILK = look(rgb(24, 30, 54), Enum.Material.Fabric)
local RUNNER = look(rgb(96, 16, 30), Enum.Material.Fabric)
local RUG = look(rgb(18, 26, 54), Enum.Material.Fabric)
local LEATHER = look(rgb(70, 30, 20), Enum.Material.Leather)
local GREEN_LEATHER = look(rgb(24, 64, 44), Enum.Material.Leather)
local BRASS = L.brass
local STEEL = look(rgb(122, 128, 138), Enum.Material.Metal, 0.2)
local DARK_STEEL = look(rgb(52, 56, 64), Enum.Material.Metal, 0.15)
local MIRROR = look(rgb(36, 40, 48), Enum.Material.Glass, 0.35, 0.1)
local GLASS = look(rgb(150, 190, 235), Enum.Material.Glass, 0.18, 0.72)
local WARM_GLOW = look(rgb(255, 232, 196), Enum.Material.Neon)
local OPAL = look(rgb(255, 214, 160), Enum.Material.Neon, nil, 0.3)
local CRYSTAL = look(rgb(236, 244, 255), Enum.Material.Glass, 0.3, 0.35)
local GOLD_LEAF = look(rgb(232, 182, 72), Enum.Material.Metal, 0.25)
local BRICK = look(rgb(110, 52, 36), Enum.Material.Brick)
local OAK = look(rgb(120, 80, 44), Enum.Material.Wood)
local RED_BEAM = look(rgb(255, 40, 50), Enum.Material.Neon, nil, 0.25)
local LEDGER_RED = look(rgb(150, 24, 28), Enum.Material.Fabric)

local DECO = { query = false }
local GHOST = { collide = false, query = false }
local GHOST_DARK = { collide = false, query = false, shadow = false }

local ID = "executive"

---------------------------------------------------------------------------------------------------
-- Little helpers
---------------------------------------------------------------------------------------------------
local function box(parent: Instance, name: string, o: Vector3, lo: Vector3, hi: Vector3, lk: Kit.Look, opts: { [string]: any }?): BasePart
	return Kit.span(parent, name, o + lo, o + hi, lk, opts)
end

-- A prompt the server answers (Kind "act": server/Attractions sends it to Executive.ask).
local function act(parent: BasePart, act_: string, what: any, action: string, object: string, hold: number?, reach: number?): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = "AttractionPrompt"
	p.ActionText = action
	p.ObjectText = object
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = reach or 10
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p:SetAttribute("Attraction", ID)
	p:SetAttribute("Kind", "act")
	p:SetAttribute("Act", act_)
	if what ~= nil then
		p:SetAttribute("What", what)
	end
	p.Parent = parent
	CollectionService:AddTag(p, "AttractionPrompt")
	return p
end

-- A prompt that opens a panel on the guest's screen (the Stealth Toolkit).
local function panel(parent: BasePart, which: string, action: string, object: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = "AttractionPrompt"
	p.ActionText = action
	p.ObjectText = object
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p:SetAttribute("Attraction", ID)
	p:SetAttribute("Kind", "panel")
	p:SetAttribute("Panel", which)
	p.Parent = parent
	CollectionService:AddTag(p, "AttractionPrompt")
	return p
end

local ART = {
	{ rgb(118, 22, 32), rgb(214, 128, 44), rgb(40, 14, 16) },
	{ rgb(22, 40, 72), rgb(196, 160, 96), rgb(12, 18, 32) },
	{ rgb(24, 62, 46), rgb(228, 206, 156), rgb(12, 26, 20) },
	{ rgb(64, 30, 72), rgb(236, 164, 124), rgb(26, 12, 30) },
	{ rgb(30, 30, 34), rgb(206, 170, 90), rgb(120, 22, 30) },
	{ rgb(150, 92, 40), rgb(40, 50, 80), rgb(236, 222, 196) },
	{ rgb(16, 70, 90), rgb(240, 214, 160), rgb(10, 24, 34) },
	{ rgb(90, 18, 40), rgb(26, 26, 30), rgb(232, 196, 120) },
}

-- A painting in a gilt frame with its picture light: `at` the middle of its face, `inward` the way
-- it faces. `portrait`: an ancestor (a head and shoulders on a dark ground) instead of colour fields.
local function painting(parent: Instance, at: Vector3, inward: Vector3, w: number, h: number, palette: { Color3 }, portrait: boolean?): BasePart
	local m = Kit.model(parent, "Painting")
	local face = CFrame.lookAt(at, at + inward)
	local canvas = Kit.part(m, "Canvas", V(w, h, 0.2), face, look(palette[3], Enum.Material.Fabric), GHOST_DARK)
	if portrait then
		Kit.part(m, "Shoulders", V(w * 0.62, h * 0.3, 0.06), face * CFrame.new(0, -h * 0.32, -0.12), look(palette[1], Enum.Material.Fabric), GHOST_DARK)
		Kit.part(m, "Face", V(w * 0.26, h * 0.3, 0.06), face * CFrame.new(0, h * 0.06, -0.12), look(rgb(214, 176, 140), Enum.Material.Fabric), GHOST_DARK)
		Kit.part(m, "Hair", V(w * 0.3, h * 0.08, 0.07), face * CFrame.new(0, h * 0.23, -0.13), look(rgb(60, 40, 30), Enum.Material.Fabric), GHOST_DARK)
		Kit.part(m, "Collar", V(w * 0.2, h * 0.08, 0.07), face * CFrame.new(0, -h * 0.13, -0.13), look(rgb(236, 230, 214), Enum.Material.Fabric), GHOST_DARK)
	else
		Kit.part(m, "FieldHigh", V(w * 0.82, h * 0.5, 0.06), face * CFrame.new(0, h * 0.2, -0.12), look(palette[1], Enum.Material.Fabric), GHOST_DARK)
		Kit.part(m, "FieldLow", V(w * 0.82, h * 0.28, 0.06), face * CFrame.new(0, -h * 0.28, -0.12), look(palette[2], Enum.Material.Fabric), GHOST_DARK)
	end
	local t = 0.45
	Kit.part(m, "FrameTop", V(w + 2 * t, t, 0.4), face * CFrame.new(0, h / 2 + t / 2, -0.05), GOLD_LEAF, GHOST_DARK)
	Kit.part(m, "FrameBottom", V(w + 2 * t, t, 0.4), face * CFrame.new(0, -h / 2 - t / 2, -0.05), GOLD_LEAF, GHOST_DARK)
	Kit.part(m, "FrameLeft", V(t, h, 0.4), face * CFrame.new(-w / 2 - t / 2, 0, -0.05), GOLD_LEAF, GHOST_DARK)
	Kit.part(m, "FrameRight", V(t, h, 0.4), face * CFrame.new(w / 2 + t / 2, 0, -0.05), GOLD_LEAF, GHOST_DARK)
	local lamp = Kit.part(m, "PictureLight", V(w * 0.45, 0.2, 0.45), face * CFrame.new(0, h / 2 + 0.9, -0.42), L.darkBrass, GHOST_DARK)
	Kit.spotLight(lamp, Enum.NormalId.Bottom, 2.2, 16, 70, rgb(255, 226, 186))
	return canvas
end

local function sconce(parent: Instance, at: Vector3, inward: Vector3, brightness: number, range: number, colour: Color3?)
	local m = Kit.model(parent, "Sconce")
	local face = CFrame.lookAt(at, at + inward)
	Kit.part(m, "Plate", V(0.7, 1.5, 0.15), face, BRASS, GHOST_DARK)
	Kit.part(m, "Arm", V(0.18, 0.18, 0.9), face * CFrame.new(0, -0.2, -0.45), BRASS, GHOST_DARK)
	local shade = Kit.part(m, "Shade", V(0.8, 0.9, 0.8), face * CFrame.new(0, 0.2, -0.95), OPAL, GHOST_DARK)
	Kit.part(m, "Cap", V(0.9, 0.12, 0.9), face * CFrame.new(0, 0.7, -0.95), BRASS, GHOST_DARK)
	Kit.pointLight(shade, brightness, range, colour or rgb(255, 222, 176))
end

local function chandelier(parent: Instance, top: Vector3, size: number, brightness: number, range: number)
	local m = Kit.model(parent, "Chandelier")
	local k = size
	Kit.part(m, "Chain", V(0.16, 2.2 * k, 0.16), CFrame.new(top - V(0, 1.1 * k, 0)), BRASS, GHOST_DARK)
	Kit.part(m, "Canopy", V(1.4 * k, 0.25, 1.4 * k), CFrame.new(top - V(0, 0.12, 0)), BRASS, GHOST_DARK)
	local heart = top - V(0, 3.2 * k, 0)
	local body = Kit.ball(m, "Crystal", 1.6 * k, heart, CRYSTAL, GHOST_DARK)
	Kit.cylinder(m, "Ring", 0.25, 4.6 * k, CFrame.new(heart - V(0, 0.5 * k, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, GHOST_DARK)
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		local rim = heart + V(math.cos(a) * 2.1 * k, -0.2 * k, math.sin(a) * 2.1 * k)
		Kit.part(m, "Candle", V(0.22 * k, 0.6 * k, 0.22 * k), CFrame.new(rim), BONE_MARBLE, GHOST_DARK)
		Kit.part(m, "Flame", V(0.16 * k, 0.26 * k, 0.16 * k), CFrame.new(rim + V(0, 0.42 * k, 0)), WARM_GLOW, GHOST_DARK)
		Kit.ball(m, "Drop", 0.34 * k, rim - V(0, 0.75 * k, 0), CRYSTAL, GHOST_DARK)
	end
	Kit.ball(m, "Pendant", 0.6 * k, heart - V(0, 1.6 * k, 0), CRYSTAL, GHOST_DARK)
	Kit.pointLight(body, brightness, range, rgb(255, 230, 196))
end

-- A ceiling lamp of a room's own colour.
local function roomLight(parent: Instance, at: Vector3, colour: Color3, brightness: number, range: number)
	local m = Kit.model(parent, "RoomLight")
	local disc = Kit.cylinder(m, "Lamp", 0.3, 3, CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), look(colour, Enum.Material.Neon, nil, 0.2), GHOST_DARK)
	Kit.cylinder(m, "Rim", 0.36, 3.4, CFrame.new(at + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), L.darkBrass, GHOST_DARK)
	Kit.pointLight(disc, brightness, range, colour)
end

-- A marble statue on a plinth: `top` the plinth's top centre.
local function statue(parent: Instance, base: Vector3, height: number, pose: number)
	local m = Kit.model(parent, "Statue")
	Kit.part(m, "Plinth", V(3.2, 3.6, 3.2), CFrame.new(base + V(0, 1.8, 0)), BLACK_MARBLE, DECO)
	Kit.part(m, "PlinthCap", V(3.6, 0.3, 3.6), CFrame.new(base + V(0, 3.75, 0)), BRASS, GHOST)
	local foot = base + V(0, 3.9, 0)
	local k = height / 6
	Kit.part(m, "Robe", V(1.6 * k, 3.4 * k, 1.2 * k), CFrame.new(foot + V(0, 1.7 * k, 0)) * CFrame.Angles(0, pose, 0), BONE_MARBLE, GHOST)
	Kit.part(m, "Chest", V(1.9 * k, 1.4 * k, 1.1 * k), CFrame.new(foot + V(0, 3.9 * k, 0)) * CFrame.Angles(0, pose, 0), BONE_MARBLE, GHOST)
	Kit.ball(m, "Head", 1.1 * k, foot + V(0, 5.1 * k, 0), BONE_MARBLE, GHOST)
	Kit.part(m, "Arm", V(0.5 * k, 2.6 * k, 0.5 * k), CFrame.new(foot + V(0.9 * k, 3.4 * k, 0)) * CFrame.Angles(0, pose, math.rad(-20)), BONE_MARBLE, GHOST)
end

-- A sliding door: its parts move by `slide` when open.
local function door(b: Built, name: string, parts: { BasePart }, slide: Vector3)
	local list = {}
	for _, p in parts do
		table.insert(list, { part = p, shut = p.CFrame, open = p.CFrame + slide })
	end
	b.doors[name] = list
	b.doorShut[name] = true
end

-- A camera on a wall: a body and a lens, turned by each screen (World/ExecutiveSight) along
-- the sweep the server judges by.
local function camera(parent: Instance, o: Vector3, c: Plan.Camera): BasePart
	local m = Kit.model(parent, "Camera")
	local at = o + c.at
	local head = Kit.part(m, "Head", V(1.2, 1, 2), CFrame.lookAt(at, at + c.face), DARK_STEEL, GHOST)
	Kit.part(m, "Lens", V(0.7, 0.7, 0.2), CFrame.lookAt(at, at + c.face) * CFrame.new(0, 0, -1.05), look(rgb(20, 20, 26), Enum.Material.Glass, 0.4), GHOST_DARK)
	local led = Kit.part(m, "Led", V(0.22, 0.22, 0.1), CFrame.lookAt(at, at + c.face) * CFrame.new(0.4, 0.35, -1.02), look(rgb(255, 40, 40), Enum.Material.Neon), GHOST_DARK)
	Kit.part(m, "Mount", V(0.3, 1.2, 0.3), CFrame.new(at + V(0, 1, 0)), DARK_STEEL, GHOST_DARK)
	head:SetAttribute("HeistCamera", c.id)
	m:SetAttribute("HeistCamera", c.id)
	CollectionService:AddTag(m, "HeistCamera")
	local _ = led
	return head
end

-- A floor sign: a gold plaque with a room's glyph and name, over its doorway.
local function plaque(parent: Instance, cf: CFrame, w: number, lines: { string })
	local board = Kit.part(parent, "Plaque", V(w, 2.2, 0.3), cf, look(rgb(14, 14, 18), Enum.Material.SmoothPlastic), GHOST)
	local spec = {}
	for i, text in lines do
		table.insert(spec, { text = text, size = if i == 1 then 0.55 else 0.3, font = if i == 1 then Brand.Fonts.display else Brand.Fonts.body, color = if i == 1 then Brand.Colours.gold else rgb(230, 222, 204) })
	end
	Kit.engrave(board, Enum.NormalId.Front, spec, { oneLine = true, brightness = 1.6 })
	Kit.part(parent, "PlaqueFrame", V(w + 0.3, 2.5, 0.2), cf * CFrame.new(0, 0, 0.12), BRASS, GHOST_DARK)
	return board
end

---------------------------------------------------------------------------------------------------
-- The build
---------------------------------------------------------------------------------------------------
function ExecutiveBuild.build(parent: Instance, o: Vector3, k: number, goHome: ((player: Player) -> ())?): Built
	local root = Kit.model(parent, "ExecutiveSuite" .. (if k > 0 then tostring(k) else ""))
	root:SetAttribute("Attraction", ID)
	root:SetAttribute("Copy", k)
	local arch = Kit.model(root, "Architecture")
	local dress = Kit.model(root, "Dressing")
	local actors = Kit.folder(root, "Actors")
	local b: Built = {
		root = root,
		actors = actors,
		doors = {},
		doorShut = {},
		cluePrompts = {},
		clueLights = {},
		valves = {},
		valvePrompts = {},
		keypads = {},
		treasurePrompts = {},
		treasureGlow = {},
		keyPart = nil :: any,
		keyPrompt = nil :: any,
		rings = {},
		locks = {},
		gates = {},
		cameras = {},
	}

	---------------------------------------------------------------------------------------------
	-- The lift lobby and the car
	---------------------------------------------------------------------------------------------
	do
		local lb = Plan.Lobby
		local x0, z0, x1, z1 = lb[1], lb[2], lb[3], lb[4]
		local H = 20
		box(arch, "LobbyFloor", o, V(x0 - 1, -1, z0 - 1), V(x1 + 1, 0, z1), BLACK_MARBLE)
		box(arch, "LobbyCeiling", o, V(x0 - 1, H, z0 - 1), V(x1 + 1, H + 1, z1), L.blackLacquer, { shadow = false })
		box(arch, "LobbyWall", o, V(x0 - 1, 0, z0 - 1), V(x1 + 1, H, z0), SILK)
		box(arch, "LobbyWall", o, V(x0 - 1, 0, z0), V(x0, H, z1), SILK)
		box(arch, "LobbyWall", o, V(x1, 0, z0), V(x1 + 1, H, z1), SILK)
		-- The front wall, the car's doors in it.
		box(arch, "LobbyFront", o, V(x0 - 1, 0, z1 - 2), V(-16, H, z1), SILK)
		box(arch, "LobbyFront", o, V(16, 0, z1 - 2), V(x1 + 1, H, z1), SILK)
		box(arch, "LobbyFront", o, V(-16, 14, z1 - 2), V(16, H, z1), SILK)
		for _, x in { x0, x1 } do
			local side = if x < 0 then 1 else -1
			box(dress, "Wainscot", o, V(x, 0, z0), V(x + side * 0.3, 4.2, z1 - 2), WALNUT, DECO)
			box(dress, "ChairRail", o, V(x, 4.2, z0), V(x + side * 0.45, 4.48, z1 - 2), BRASS, DECO)
		end
		-- A compass in brass on the floor, and a runner to the car.
		Kit.cylinder(dress, "Compass", 0.06, 14, CFrame.new(o + V(0, 0.03, -426)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(92, 80, 62), Enum.Material.Marble, 0.04), GHOST)
		-- (Build 122) The ring's top a hair under the compass's (they were level: the two flickered
		-- black and gold against each other as the camera turned).
		Kit.cylinder(dress, "CompassRing", 0.05, 14.8, CFrame.new(o + V(0, 0.025, -426)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, GHOST)
		box(dress, "Runner", o, V(-4, 0, -418), V(4, 0.05, z1 - 2), RUNNER, GHOST)
		-- The departure board over the car's doors.
		local board = box(dress, "DepartureBoard", o, V(-12, 15, z1 - 2.4), V(12, 19, z1 - 2), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(board, Enum.NormalId.Back, {
			{ text = "THE EXECUTIVE SUITE", size = 0.4, font = Brand.Fonts.display, color = Brand.Colours.gold },
			{ text = "THE HEIST LEAVES AT THE TOP OF EVERY HOUR · UP TO 20 GUESTS", size = 0.22, font = Brand.Fonts.body, color = rgb(230, 222, 204) },
		}, { oneLine = true, brightness = 1.8 })
		-- Sconces and chandeliers.
		for z = z0 + 10, z1 - 10, 16 do
			sconce(dress, o + V(x0 + 0.2, 9, z), V(1, 0, 0), 0.8, 16)
			sconce(dress, o + V(x1 - 0.2, 9, z), V(-1, 0, 0), 0.8, 16)
		end
		chandelier(dress, o + V(0, H, -426), 1.4, 1.1, 40)
		-- Benches to wait on (walked through: a crowd of twenty mustn't trip).
		for _, x in { -22, 22 } do
			box(dress, "Bench", o, V(x - 2, 0, -440), V(x + 2, 1.6, -420), GREEN_LEATHER, GHOST)
			box(dress, "BenchFrame", o, V(x - 2.2, 0, -440.2), V(x + 2.2, 0.6, -419.8), BRASS, GHOST)
		end
		-- The Quartermaster's kiosk: the Stealth Toolkit.
		local kiosk = box(dress, "ToolkitKiosk", o, V(-27, 0, -412), V(-23, 4, -406), DARK_WALNUT, DECO)
		box(dress, "KioskTop", o, V(-27.2, 4, -412.2), V(-22.8, 4.3, -405.8), BRASS, GHOST)
		local screen = box(dress, "KioskScreen", o, V(-26.6, 4.3, -410), V(-26.4, 7.3, -408), look(rgb(14, 16, 24), Enum.Material.Neon, nil, 0.1), GHOST)
		Kit.engrave(screen, Enum.NormalId.Right, {
			{ text = "STEALTH TOOLKIT", size = 0.3, font = Brand.Fonts.display, color = Brand.Colours.gold },
			{ text = "Upgrades for every heist", size = 0.2, font = Brand.Fonts.body, color = rgb(230, 222, 204) },
		}, { oneLine = true, brightness = 2 })
		panel(kiosk, "toolkit", "Browse", "The Stealth Toolkit")
		-- The way home, behind where guests arrive.
		if goHome then
			pcall(function()
				Portal.build(root, CFrame.lookAt(o + V(0, 0, z0 + 4), o + V(0, 0, z0 - 10)), "The Executive Suite", goHome)
			end)
		end

		-- The car: brass and smoked mirror.
		local car = Plan.Car
		local cx0, cz0, cx1, cz1 = car[1], car[2], car[3], car[4]
		local CH = 14
		box(arch, "CarFloor", o, V(cx0, -1, cz0 - 2), V(cx1, 0, cz1 + 2), look(rgb(40, 30, 22), Enum.Material.WoodPlanks))
		box(arch, "CarCeiling", o, V(cx0 - 1, CH, cz0 - 2), V(cx1 + 1, CH + 1, cz1 + 2), BRASS)
		box(arch, "CarWall", o, V(cx0 - 1, 0, cz0 - 2), V(cx0, CH, cz1 + 2), MIRROR)
		box(arch, "CarWall", o, V(cx1, 0, cz0 - 2), V(cx1 + 1, CH, cz1 + 2), MIRROR)
		box(dress, "CarRail", o, V(cx0, 3.4, cz0), V(cx0 + 0.4, 3.7, cz1), BRASS, GHOST)
		box(dress, "CarRail", o, V(cx1 - 0.4, 3.4, cz0), V(cx1, 3.7, cz1), BRASS, GHOST)
		for x = cx0 + 4, cx1 - 4, 8 do
			local lamp = box(dress, "CarLamp", o, V(x - 1.5, CH - 0.2, -388), V(x + 1.5, CH, -384), WARM_GLOW, GHOST_DARK)
			Kit.pointLight(lamp, 0.9, 18, rgb(255, 226, 184))
		end
		-- The floor indicator over the hall-side doors.
		local ind = box(dress, "FloorIndicator", o, V(-4, CH - 3, cz1 + 1.6), V(4, CH - 1, cz1 + 2), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(ind, Enum.NormalId.Front, { { text = "▼ THE GRAND HALL", size = 0.6, font = Brand.Fonts.display, color = Brand.Colours.gold } }, { oneLine = true, brightness = 2 })
		-- Its doors (lobby side, hall side): two leaves each, sliding apart.
		for _, name in { "carLobby", "carHall" } do
			local bx = Plan.Doors[name]
			local mid = (bx[1] + bx[3]) / 2
			local left = box(arch, "DoorLeaf", o, V(bx[1], 0, bx[2]), V(mid, CH, bx[4]), BRASS)
			local right = box(arch, "DoorLeaf", o, V(mid, 0, bx[2]), V(bx[3], CH, bx[4]), BRASS)
			door(b, name, { left }, V(-(mid - bx[1]) + 0.4, 0, 0))
			table.insert(b.doors[name], { part = right, shut = right.CFrame, open = right.CFrame + V((bx[3] - mid) - 0.4, 0, 0) })
		end
	end

	---------------------------------------------------------------------------------------------
	-- The Grand Hall
	---------------------------------------------------------------------------------------------
	do
		local h = Plan.Hall
		local x0, z0, x1, z1 = h[1], h[2], h[3], h[4]
		local H = 36
		box(arch, "HallFloor", o, V(x0 - 1, -1, z0), V(x1 + 1, 0, z1), BLACK_MARBLE)
		box(arch, "HallCeiling", o, V(x0 - 1, H, z0 - 1), V(x1 + 1, H + 1, z1 + 1), L.blackLacquer, { shadow = false })
		box(arch, "HallWall", o, V(x0 - 1, 0, z0), V(x0, H, z1), SILK)
		box(arch, "HallWall", o, V(x1, 0, z0), V(x1 + 1, H, z1), SILK)
		-- The back wall, the car's hall-side doors in it.
		box(arch, "HallBack", o, V(x0 - 1, 0, z0 - 1), V(-16, H, z0), SILK)
		box(arch, "HallBack", o, V(16, 0, z0 - 1), V(x1 + 1, H, z0), SILK)
		box(arch, "HallBack", o, V(-16, 14, z0 - 1), V(16, H, z0), SILK)
		-- Over the maze's wall (18 high), the hall's front goes on up.
		box(arch, "HallFront", o, V(x0 - 1, 18, z1 - 2), V(x1 + 1, H, z1), SILK)
		-- Panelling, pilasters, a gilt cornice.
		for _, x in { x0, x1 } do
			local side = if x < 0 then 1 else -1
			box(dress, "Wainscot", o, V(x, 0, z0), V(x + side * 0.3, 5, z1), WALNUT, DECO)
			box(dress, "ChairRail", o, V(x, 5, z0), V(x + side * 0.45, 5.3, z1), BRASS, DECO)
			box(dress, "Cornice", o, V(x, H - 1.2, z0), V(x + side * 0.7, H, z1), GOLD_LEAF, GHOST_DARK)
			for z = z0 + 6, z1 - 6, 14 do
				box(dress, "Pilaster", o, V(x, 0, z - 1.2), V(x + side * 1.2, H - 1.2, z + 1.2), BONE_MARBLE, DECO)
			end
		end
		-- The runner from the car to the gate, edged in brass.
		box(dress, "Runner", o, V(-5, 0, z0), V(5, 0.05, z1 - 2), RUNNER, GHOST)
		box(dress, "RunnerEdge", o, V(-5.4, 0, z0), V(-5, 0.07, z1 - 2), BRASS, GHOST)
		box(dress, "RunnerEdge", o, V(5, 0, z0), V(5.4, 0.07, z1 - 2), BRASS, GHOST)
		-- Paintings down both walls (the house's own modern pieces, and his ancestors).
		local i = 0
		for z = z0 + 13, z1 - 10, 14 do
			for _, side in { -1, 1 } do
				i += 1
				local x = if side < 0 then x0 + 0.3 else x1 - 0.3
				painting(dress, o + V(x, 14, z), V(-side, 0, 0), 9, 11, ART[(i % #ART) + 1], i % 3 == 0)
			end
		end
		-- Sculptures on plinths, down both sides of the runner.
		local pose = 0
		for z = z0 + 18, z1 - 14, 18 do
			for _, x in { -18, 18 } do
				pose += 1
				statue(dress, o + V(x, 0, z), 7, pose * 0.7)
			end
		end
		-- Three crystal chandeliers.
		for z = z0 + 20, z1 - 16, 26 do
			chandelier(dress, o + V(0, H, z), 2.2, 2, 70)
		end
		-- The Grand Hall's own kiosk (the Toolkit, for a last look before the maze).
		local kiosk = box(dress, "ToolkitKiosk", o, V(36, 0, z0 + 8), V(42, 4, z0 + 12), DARK_WALNUT, DECO)
		box(dress, "KioskTop", o, V(35.8, 4, z0 + 7.8), V(42.2, 4.3, z0 + 12.2), BRASS, GHOST)
		panel(kiosk, "toolkit", "Browse", "The Stealth Toolkit")
		-- Over the gate: the clock and the house's name.
		local sign = box(dress, "GateSign", o, V(-16, 20, z1 - 2.3), V(16, 26, z1 - 2), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(sign, Enum.NormalId.Front, {
			{ text = "THE VAULT LIES BEYOND", size = 0.42, font = Brand.Fonts.display, color = Brand.Colours.gold },
			{ text = "SEVEN ROOMS · SEVEN CLUES · ONE TEN-DIGIT CODE", size = 0.24, font = Brand.Fonts.body, color = rgb(230, 222, 204) },
		}, { oneLine = true, brightness = 1.8 })
	end

	---------------------------------------------------------------------------------------------
	-- The maze: its floor, its walls (exactly Plan.Walls), its rooms
	---------------------------------------------------------------------------------------------
	local MH = 18
	do
		local m = Plan.Maze
		-- (Through to the Suite's floor: the vault's doorway stands on it.)
		box(arch, "MazeFloor", o, V(m[1] - 2, -1, m[2] - 2), V(m[3] + 2, 0, m[4] + 4), BLACK_MARBLE)
		box(arch, "MazeCeiling", o, V(m[1] - 2, MH, m[2] - 2), V(m[3] + 2, MH + 1, m[4] - 2), L.blackLacquer, { shadow = false })
		local partitions: { [any]: boolean } = {}
		for _, p in Plan.Partitions do
			partitions[p] = true
		end
		local walls = Kit.model(root, "MazeWalls")
		for _, w in Plan.Walls do
			local low = partitions[w] == true
			local hgt = if low then 11 else MH
			local roomId = Plan.where(V((w[1] + w[3]) / 2, 0, (w[2] + w[4]) / 2))
			local finish = if not low then WALNUT
				elseif roomId == "sculpture" then BONE_MARBLE
				elseif roomId == "servers" then DARK_STEEL
				elseif roomId == "observatory" then look(rgb(40, 34, 70), Enum.Material.SmoothPlastic)
				else DARK_WALNUT
			local part = box(walls, if low then "Partition" else "Wall", o, V(w[1], 0, w[2]), V(w[3], hgt, w[4]), finish)
			if low then
				box(dress, "PartitionCap", o, V(w[1] - 0.15, hgt, w[2] - 0.15), V(w[3] + 0.15, hgt + 0.3, w[4] + 0.15), BRASS, GHOST)
			else
				box(dress, "WallRail", o, V(w[1] - 0.12, 4.2, w[2] - 0.12), V(w[3] + 0.12, 4.45, w[4] + 0.12), BRASS, GHOST_DARK)
			end
			local _ = part
		end
		-- The corridor: a marble runner, a light every so often, laser gates, cameras.
		local c = Plan.Corridor
		box(dress, "CorridorRunner", o, V(-6, 0, c[2]), V(6, 0.05, c[4]), look(rgb(70, 22, 30), Enum.Material.Fabric), GHOST)
		box(dress, "CorridorInlay", o, V(-1, 0, c[2]), V(1, 0.07, c[4]), BRASS, GHOST)
		for z = c[2] + 14, c[4] - 6, 28 do
			roomLight(dress, o + V(0, MH - 0.3, z), rgb(255, 220, 176), 1.1, 26)
		end
		for gi, g in Plan.LaserGates do
			local beams: { BasePart } = {}
			for _, x in { -12.5, 12.5 } do
				box(dress, "GatePost", o, V(x - 0.5, 0, g.z - 0.5), V(x + 0.5, 7, g.z + 0.5), DARK_STEEL, GHOST)
			end
			for row = 1, 4 do
				local beam = box(dress, "Laser", o, V(-12, row * 1.4, g.z - 0.08), V(12, row * 1.4 + 0.16, g.z + 0.08), RED_BEAM, GHOST_DARK)
				beam:SetAttribute("HeistGate", gi)
				CollectionService:AddTag(beam, "HeistGate")
				table.insert(beams, beam)
			end
			b.gates[gi] = beams
		end
		for _, cam in Plan.Cameras do
			table.insert(b.cameras, camera(dress, o, cam))
		end
		-- The gate from the Grand Hall (shut until the maze opens).
		local gd = Plan.Doors.mazeGate
		local gate = box(arch, "MazeGate", o, V(gd[1], 0, gd[2]), V(gd[3], MH, gd[4]), look(rgb(26, 28, 32), Enum.Material.Metal, 0.2))
		local gateParts: { BasePart } = { gate }
		for x = gd[1] + 2, gd[3] - 2, 4 do
			table.insert(gateParts, Kit.part(dress, "GateBar", V(0.5, MH - 1, 0.5), CFrame.new(o + V(x, MH / 2, gd[2] - 0.4)), BRASS, GHOST_DARK))
		end
		door(b, "mazeGate", gateParts, V(0, MH - 0.5, 0))

		-- Each room: its plaque over the doorway, its floor, its light, its things.
		for _, r in Plan.Rooms do
			local rb = r.box
			local left = rb[1] < 0
			local wallX = if left then -14 else 14
			local inward = if left then V(1, 0, 0) else V(-1, 0, 0)
			plaque(dress, CFrame.lookAt(o + V(wallX + inward.X * 1.2, 11.5, r.door), o + V(wallX + inward.X * 5, 11.5, r.door)), 9, { r.glyph .. "  " .. string.upper(r.name) })
			local cx, cz = (rb[1] + rb[3]) / 2, (rb[2] + rb[4]) / 2
			for _, dz in { -0.25, 0.25 } do
				roomLight(dress, o + V(cx, MH - 0.3, cz + dz * (rb[4] - rb[2])), r.colour, 1.7, 44)
			end
			-- Warm sconces on the room's corridor wall, either side of its doorway.
			for _, dz in { -9, 9 } do
				sconce(dress, o + V(if left then -15.2 else 15.2, 8, r.door + dz), inward * -1, 0.9, 20)
			end
		end
	end

	-- The rooms' own dressing, and their clues.
	local function cluePrompt(n: number, part: BasePart, act_: string, what: any, action: string, hold: number?): ProximityPrompt
		local c = Plan.Clues[n]
		local p = act(part, act_, what, action, "Clue " .. n .. " of 7 · " .. Plan.roomById[c.room].name, hold, 10)
		b.cluePrompts[n] = b.cluePrompts[n] or {}
		table.insert(b.cluePrompts[n], p)
		p:SetAttribute("HeistClue", n)
		return p
	end
	local function clueGlow(n: number, at: Vector3, size: Vector3): BasePart
		local g = Kit.part(dress, "ClueGlow", size, CFrame.new(o + at), look(rgb(255, 214, 120), Enum.Material.Neon, nil, 0.35), GHOST_DARK)
		g:SetAttribute("HeistClue", n)
		b.clueLights[n] = b.clueLights[n] or {}
		table.insert(b.clueLights[n], g)
		return g
	end

	-- 1. The Portrait Gallery: ancestors in oils; the clue in the great one's signet ring.
	do
		local i = 0
		for z = -274, -228, 12 do
			i += 1
			painting(dress, o + V(-87.6, 8, z), V(1, 0, 0), 6, 8, ART[(i % #ART) + 1], true)
		end
		for _, z in { -258, -244 } do
			painting(dress, o + V(-61, 7, z), V(-1, 0, 0), 4.5, 6, ART[3], true)
			painting(dress, o + V(-55, 7, z), V(1, 0, 0), 4.5, 6, ART[5], true)
		end
		box(dress, "GalleryRug", o, V(-80, 0, -270), V(-24, 0.04, -232), look(rgb(90, 20, 30), Enum.Material.Fabric), GHOST)
		local great = painting(dress, o + V(-87.4, 8.5, -252), V(1, 0, 0), 8, 10, ART[8], true)
		cluePrompt(1, great, "clue", 1, Plan.Clues[1].action, Plan.Clues[1].hold)
		clueGlow(1, V(-87, 2.8, -252), V(0.3, 0.6, 6))
		-- A velvet rope in front of the great portrait.
		for _, z in { -256, -248 } do
			Kit.post(dress, "RopePost", 3, 0.4, o + V(-84, 0, z), BRASS, GHOST)
		end
		box(dress, "Rope", o, V(-84.15, 2.4, -256), V(-83.85, 2.7, -248), L.rope, GHOST_DARK)
	end

	-- 2. The Server Vault: racks in cold blue light; the terminal on the far wall.
	do
		for _, rk in { Plan.Partitions[3], Plan.Partitions[4], Plan.Partitions[5] } do
			for z = rk[2] + 1, rk[4] - 1, 2 do
				for y = 2, 9, 1.5 do
					Kit.part(dress, "Led", V(0.1, 0.12, 0.6), CFrame.new(o + V(rk[1] - 0.08, y, z)), look(rgb(90, 170, 255), Enum.Material.Neon), GHOST_DARK)
					Kit.part(dress, "Led", V(0.1, 0.12, 0.6), CFrame.new(o + V(rk[3] + 0.08, y + 0.7, z)), look(rgb(120, 255, 180), Enum.Material.Neon), GHOST_DARK)
				end
			end
		end
		box(dress, "ServerFloor", o, V(18, 0, -278), V(86, 0.04, -208), look(rgb(30, 36, 46), Enum.Material.DiamondPlate), GHOST)
		local desk = box(dress, "TerminalDesk", o, V(84, 0, -248), V(88, 3.2, -240), DARK_STEEL, DECO)
		local screen = box(dress, "Terminal", o, V(86.6, 3.2, -246.5), V(87, 7, -241.5), look(rgb(20, 60, 120), Enum.Material.Neon, nil, 0.1), GHOST)
		Kit.engrave(screen, Enum.NormalId.Left, { { text = "ACCESS > ********", size = 0.3, font = Brand.Fonts.body, color = rgb(160, 220, 255) } }, { oneLine = true, brightness = 2 })
		cluePrompt(2, desk, "clue", 2, Plan.Clues[2].action, Plan.Clues[2].hold)
		clueGlow(2, V(84, 3.3, -244), V(0.3, 0.2, 8))
	end

	-- 3. The Sculpture Court: figures under a skylight, and the high plinth up its stair.
	do
		box(dress, "CourtFloor", o, V(-86, 0, -216), V(-18, 0.04, -162), BONE_MARBLE, GHOST)
		statue(dress, o + V(-40, 0, -200), 7, 0.4)
		statue(dress, o + V(-56, 0, -171), 7, 2.2)
		statue(dress, o + V(-26, 0, -176), 7, 4.1)
		local sky = box(dress, "Skylight", o, V(-70, MH - 0.2, -206), V(-34, MH, -170), look(rgb(140, 170, 220), Enum.Material.Glass, 0.1, 0.45), GHOST_DARK)
		Kit.pointLight(sky, 0.8, 40, rgb(190, 210, 255))
		-- The raised walk: a stair up to a platform eight studs high (Plan.Clues[3]).
		for i = 1, 8 do
			box(arch, "Stair", o, V(-82, 0, -208 + (i - 1) * 3), V(-74, i, -184), BONE_MARBLE)
		end
		local plat = box(arch, "HighPlinth", o, V(-84, 0, -184), V(-66, 8, -170), BONE_MARBLE)
		box(dress, "PlinthEdge", o, V(-84.2, 7.8, -184.2), V(-65.8, 8.15, -169.8), BRASS, GHOST)
		for _, x in { -84, -66 } do
			box(dress, "Rail", o, V(x - 0.15, 8, -184), V(x + 0.15, 11, -170), BRASS, GHOST)
		end
		box(dress, "Rail", o, V(-84, 8, -170.15), V(-66, 11, -169.85), BRASS, GHOST)
		local mark = Kit.cylinder(dress, "StandMark", 0.1, 7, CFrame.new(o + V(-74, 8.08, -176)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(255, 214, 120), Enum.Material.Neon, nil, 0.4), GHOST_DARK)
		mark:SetAttribute("HeistClue", 3)
		b.clueLights[3] = { mark }
		local _ = plat
	end

	-- 4. The Wine Cellar: brick, barrels, amber light; three brass valves.
	do
		box(dress, "CellarFloor", o, V(18, 0, -200), V(86, 0.04, -130), BRICK, GHOST)
		for _, st in { Plan.Partitions[8], Plan.Partitions[9], Plan.Partitions[10] } do
			local long = if (st[3] - st[1]) > (st[4] - st[2]) then "x" else "z"
			local from = if long == "x" then st[1] else st[2]
			local to = if long == "x" then st[3] else st[4]
			for t = from + 2, to - 2, 4 do
				for y = 1, 2 do
					local at = if long == "x" then V(t, y * 3.6 - 1.6, (st[2] + st[4]) / 2) else V((st[1] + st[3]) / 2, y * 3.6 - 1.6, t)
					Kit.cylinder(dress, "Barrel", 4.2, 3.6, CFrame.new(o + at) * (if long == "x" then CFrame.Angles(0, math.rad(90), 0) else CFrame.new()), OAK, GHOST)
				end
			end
		end
		local c = Plan.Clues[4]
		for i, at in c.parts :: { Vector3 } do
			local post = box(dress, "Pipe", o, V(at.X - 0.6, 0, at.Z - 0.6), V(at.X + 0.6, 4.5, at.Z + 0.6), look(rgb(120, 70, 40), Enum.Material.Metal, 0.1), DECO)
			local wheel = Kit.cylinder(dress, "Valve", 0.4, 3, CFrame.new(o + at + V(0, 4.8, 0)), look(rgb(170, 40, 30), Enum.Material.Metal, 0.15), GHOST)
			b.valves[i] = wheel
			b.valvePrompts[i] = act(post, "valve", i, "Turn the valve", "Valve " .. i .. " of 3 · " .. Plan.roomById.cellar.name, 1, 10)
			b.valvePrompts[i]:SetAttribute("HeistClue", 4)
			clueGlow(4, at + V(0, 0.1, 0), V(3, 0.1, 3))
		end
		local gauge = box(dress, "Gauge", o, V(c.at.X - 2, 3, c.at.Z - 0.3), V(c.at.X + 2, 7, c.at.Z + 0.3), BRASS, GHOST)
		Kit.engrave(gauge, Enum.NormalId.Front, { { text = "PRESSURE", size = 0.3, font = Brand.Fonts.display, color = rgb(30, 20, 10) } }, { oneLine = true })
		local lamp = box(dress, "CellarLamp", o, V(50, MH - 1, -166), V(54, MH - 0.5, -162), look(rgb(255, 170, 90), Enum.Material.Neon), GHOST_DARK)
		Kit.pointLight(lamp, 1.2, 40, rgb(255, 170, 90))
	end

	-- 5. The Observatory: a ceiling of stars over the brass telescope.
	do
		box(dress, "ObsFloor", o, V(-86, 0, -154), V(-18, 0.04, -100), look(rgb(18, 16, 36), Enum.Material.Slate), GHOST)
		local rng = Random.new(115)
		for _ = 1, 60 do
			Kit.part(dress, "Star", V(0.25, 0.05, 0.25), CFrame.new(o + V(rng:NextNumber(-86, -18), MH - 0.05, rng:NextNumber(-154, -100))), look(rgb(240, 236, 255), Enum.Material.Neon), GHOST_DARK)
		end
		local c = Plan.Clues[5]
		local at = o + c.at
		Kit.post(dress, "TripodLeg", 5, 0.3, at + V(-1, 0, -1), BRASS, GHOST)
		Kit.post(dress, "TripodLeg", 5, 0.3, at + V(1, 0, -1), BRASS, GHOST)
		Kit.post(dress, "TripodLeg", 5, 0.3, at + V(0, 0, 1.2), BRASS, GHOST)
		local tube = Kit.cylinder(dress, "Telescope", 7, 1.4, CFrame.new(at + V(0, 6.2, 0)) * CFrame.Angles(0, math.rad(90), math.rad(35)), BRASS, GHOST)
		local base = box(dress, "TelescopeBase", o, V(c.at.X - 1.5, 0, c.at.Z - 1.5), V(c.at.X + 1.5, 1, c.at.Z + 1.5), BLACK_MARBLE, DECO)
		cluePrompt(5, base, "clue", 5, c.action, c.hold)
		local desk = box(dress, "ChartTable", o, V(c.at.X + 5, 0, c.at.Z - 2), V(c.at.X + 9, 3, c.at.Z + 2), DARK_WALNUT, DECO)
		box(dress, "StarChart", o, V(c.at.X + 5.2, 3, c.at.Z - 1.8), V(c.at.X + 8.8, 3.05, c.at.Z + 1.8), look(rgb(30, 40, 90), Enum.Material.Fabric), GHOST)
		local lampShade = Kit.part(dress, "ReadingLamp", V(1, 0.8, 1), CFrame.new(o + c.at + V(8, 4.4, 1.2)), OPAL, GHOST_DARK)
		Kit.pointLight(lampShade, 1.4, 22, rgb(255, 214, 160))
		local _ = desk
		clueGlow(5, c.at + V(0, 0.1, 0), V(5, 0.1, 5))
		local _ = tube
	end

	-- 6. The Trading Floor: green tickers, desks, and the great board over the standing mark.
	do
		box(dress, "TradingFloor", o, V(18, 0, -122), V(86, 0.04, -38), look(rgb(20, 40, 30), Enum.Material.Carpet), GHOST)
		for _, d in { Plan.Partitions[13], Plan.Partitions[14], Plan.Partitions[15] } do
			for x = d[1] + 2, d[3] - 2, 4 do
				Kit.part(dress, "Screen", V(2.6, 1.6, 0.2), CFrame.new(o + V(x, 11.9, (d[2] + d[4]) / 2)), look(rgb(60, 220, 120), Enum.Material.Neon, nil, 0.15), GHOST_DARK)
			end
		end
		local c = Plan.Clues[6]
		local board = box(dress, "TickerBoard", o, V(c.at.X - 14, 9, c.at.Z - 9.3), V(c.at.X + 14, 15, c.at.Z - 9), look(rgb(6, 14, 10), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(board, Enum.NormalId.Back, {
			{ text = "EXEC ▲ 4.2%   GILT ▲ 9.8%   LUXE ▼ 0.6%   SUITE ▲ 2.1%", size = 0.3, font = Brand.Fonts.body, color = rgb(90, 240, 140) },
			{ text = "STAND AT THE MARK FOR A FULL CYCLE", size = 0.22, font = Brand.Fonts.display, color = Brand.Colours.gold },
		}, { oneLine = true, brightness = 2.2 })
		Kit.part(dress, "BoardHanger", V(0.3, 3, 0.3), CFrame.new(o + V(c.at.X - 10, 16.5, c.at.Z - 9.15)), BRASS, GHOST_DARK)
		Kit.part(dress, "BoardHanger", V(0.3, 3, 0.3), CFrame.new(o + V(c.at.X + 10, 16.5, c.at.Z - 9.15)), BRASS, GHOST_DARK)
		local mark = Kit.cylinder(dress, "StandMark", 0.1, (c.radius or 7) * 2, CFrame.new(o + c.at + V(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(255, 214, 120), Enum.Material.Neon, nil, 0.55), GHOST_DARK)
		mark:SetAttribute("HeistClue", 6)
		b.clueLights[6] = { mark }
	end

	-- 7. The Archive: red ledgers to the ceiling; six of them can be pulled.
	do
		box(dress, "ArchiveFloor", o, V(-86, 0, -92), V(-18, 0.04, -38), PARQUET, GHOST)
		for _, s in { Plan.Partitions[16], Plan.Partitions[17], Plan.Partitions[18] } do
			for y = 1.2, 10, 1.8 do
				box(dress, "Shelf", o, V(s[1] - 0.2, y, s[2]), V(s[3] + 0.2, y + 0.15, s[4]), DARK_WALNUT, GHOST)
				box(dress, "Ledgers", o, V(s[1] - 0.1, y + 0.15, s[2] + 0.5), V(s[3] + 0.1, y + 1.5, s[4] - 0.5), LEDGER_RED, GHOST_DARK)
			end
		end
		local c = Plan.Clues[7]
		for i, at in c.parts :: { Vector3 } do
			local book = box(dress, "Ledger", o, V(at.X + 2.2, 4, at.Z - 0.6), V(at.X + 4.2, 6.5, at.Z + 0.6), look(rgb(180, 30, 34), Enum.Material.Fabric), DECO)
			box(dress, "LedgerLabel", o, V(at.X + 2.1, 5, at.Z - 0.4), V(at.X + 2.2, 5.6, at.Z + 0.4), GOLD_LEAF, GHOST_DARK)
			local p = act(book, "ledger", i, c.action, "Ledger " .. i .. " of 6 · " .. Plan.roomById.archive.name, 0.6, 9)
			p:SetAttribute("HeistClue", 7)
			b.cluePrompts[7] = b.cluePrompts[7] or {}
			table.insert(b.cluePrompts[7], p)
		end
		clueGlow(7, V(-64, 0.1, -67), V(30, 0.1, 2))
	end

	---------------------------------------------------------------------------------------------
	-- The vault door and its keypads
	---------------------------------------------------------------------------------------------
	do
		local vd = Plan.Doors.vault
		-- (The wall the door stands in, thick enough to read as a vault's.)
		box(arch, "VaultWall", o, V(-90, 0, -36), V(-8, Plan.HEIGHT, -30), DARK_STEEL)
		box(arch, "VaultWall", o, V(8, 0, -36), V(90, Plan.HEIGHT, -30), DARK_STEEL)
		box(arch, "VaultHeader", o, V(-8, 16, -36), V(8, Plan.HEIGHT, -30), DARK_STEEL)
		local mid = o + V(0, 8, (vd[2] + vd[4]) / 2)
		local slab = Kit.cylinder(arch, "VaultDoor", 3.6, 15.6, CFrame.new(mid) * CFrame.Angles(0, math.rad(90), 0), STEEL)
		local ring = Kit.cylinder(dress, "VaultRing", 3.8, 16.4, CFrame.new(mid) * CFrame.Angles(0, math.rad(90), 0), BRASS, GHOST)
		local wheel = Kit.cylinder(dress, "VaultWheel", 0.6, 6, CFrame.new(mid + V(0, 0, -2.1)) * CFrame.Angles(0, math.rad(90), 0), BRASS, GHOST)
		local parts: { BasePart } = { slab, ring, wheel }
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			table.insert(parts, Kit.part(dress, "Spoke", V(0.4, 3.2, 0.4), CFrame.new(mid + V(0, 0, -2.4)) * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.6, 0), BRASS, GHOST))
		end
		door(b, "vault", parts, V(17, 0, 0))
		for i, kp in Plan.Keypads do
			local stand = box(dress, "KeypadStand", o, V(kp.X - 1.2, 0, kp.Z + 2.6), V(kp.X + 1.2, 4.2, kp.Z + 4.6), DARK_STEEL, DECO)
			local face = box(dress, "Keypad", o, V(kp.X - 1, 4.2, kp.Z + 2.8), V(kp.X + 1, 6.6, kp.Z + 3), look(rgb(14, 16, 22), Enum.Material.Neon, nil, 0.1), GHOST)
			Kit.engrave(face, Enum.NormalId.Front, {
				{ text = "1 2 3", size = 0.22, font = Brand.Fonts.display, color = Brand.Colours.gold },
				{ text = "4 5 6", size = 0.22, font = Brand.Fonts.display, color = Brand.Colours.gold },
				{ text = "7 8 9", size = 0.22, font = Brand.Fonts.display, color = Brand.Colours.gold },
				{ text = "0", size = 0.22, font = Brand.Fonts.display, color = Brand.Colours.gold },
			}, { brightness = 2 })
			b.keypads[i] = act(stand, "keypad", i, "Enter the code", "The vault's keypad", 0, 12)
		end
		local title = box(dress, "VaultSign", o, V(-12, 16.4, -36.3), V(12, 19.4, -36), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(title, Enum.NormalId.Front, { { text = "THE EXECUTIVE'S VAULT", size = 0.6, font = Brand.Fonts.display, color = Brand.Colours.gold } }, { oneLine = true, brightness = 1.8 })
	end

	---------------------------------------------------------------------------------------------
	-- The Suite
	---------------------------------------------------------------------------------------------
	do
		local s = Plan.Suite
		local x0, z0, x1, z1 = s[1], s[2], s[3], s[4]
		local H = Plan.HEIGHT
		box(arch, "SuiteFloor", o, V(x0 - 1, -1, z0), V(x1 + 1, 0, z1 + 1), PARQUET)
		box(arch, "SuiteCeiling", o, V(x0 - 1, H, z0), V(x1 + 1, H + 1, z1 + 1), L.blackLacquer, { shadow = false })
		box(dress, "SuiteRug", o, V(-30, 0, 14), V(30, 0.05, 96), RUG, GHOST)
		box(dress, "RugBorder", o, V(-31, 0, 13), V(31, 0.04, 97), look(rgb(176, 132, 62), Enum.Material.Fabric), GHOST)
		-- The side walls, the bodyguards' double doors in them, and the exit door.
		for _, x in { x0, x1 } do
			local wx0 = if x < 0 then x - 1 else x
			box(arch, "SuiteWall", o, V(wx0, 0, z0), V(wx0 + 1, H, z1 + 1), SILK)
			local side = if x < 0 then 1 else -1
			box(dress, "Wainscot", o, V(x, 0, z0), V(x + side * 0.3, 5, z1), WALNUT, DECO)
			box(dress, "ChairRail", o, V(x, 5, z0), V(x + side * 0.45, 5.3, z1), BRASS, DECO)
			box(dress, "Cornice", o, V(x, H - 1.2, z0), V(x + side * 0.7, H, z1), GOLD_LEAF, GHOST_DARK)
			for _, gz in { 40, 92 } do
				box(dress, "GuardDoor", o, V(x + side * 0.05 - 0.2, 0, gz - 4), V(x + side * 0.05 + 0.2, 10, gz + 4), DARK_WALNUT, GHOST)
				box(dress, "GuardDoorFrame", o, V(x + side * 0.1 - 0.25, 10, gz - 4.6), V(x + side * 0.1 + 0.25, 10.6, gz + 4.6), BRASS, GHOST)
			end
		end
		local exit = box(dress, "ExitDoor", o, V(x1 - 0.4, 0, 103), V(x1 - 0.1, 10, 111), DARK_WALNUT, GHOST)
		local exitSign = box(dress, "ExitSign", o, V(x1 - 0.5, 10.6, 104.5), V(x1 - 0.3, 12, 109.5), look(rgb(30, 120, 60), Enum.Material.Neon, nil, 0.1), GHOST_DARK)
		Kit.engrave(exitSign, Enum.NormalId.Left, { { text = "PRIVATE EXIT", size = 0.6, font = Brand.Fonts.display, color = rgb(230, 255, 236) } }, { oneLine = true, brightness = 2 })
		local _ = exit
		-- The back wall: glass over the city at night, the lift in the middle.
		box(arch, "BackWall", o, V(x0 - 1, 0, z1), V(-10, 4, z1 + 1), SILK)
		box(arch, "BackWall", o, V(10, 0, z1), V(x1 + 1, 4, z1 + 1), SILK)
		box(arch, "BackGlass", o, V(x0 - 1, 4, z1 + 0.4), V(-10, H, z1 + 0.6), GLASS)
		box(arch, "BackGlass", o, V(10, 4, z1 + 0.4), V(x1 + 1, H, z1 + 0.6), GLASS)
		for x = x0 + 6, x1 - 6, 12 do
			if math.abs(x) > 12 then
				box(dress, "Mullion", o, V(x - 0.3, 4, z1 + 0.2), V(x + 0.3, H, z1 + 0.8), BRASS, GHOST_DARK)
			end
		end
		local rng = Random.new(1150 + k)
		local city = Kit.model(dress, "City")
		for i = 1, 22 do
			local x = x0 - 30 + i * 9.5
			local h = rng:NextNumber(14, 60)
			local tower = box(city, "Tower", o, V(x, -30, z1 + 40 + rng:NextNumber(0, 30)), V(x + rng:NextNumber(5, 9), h, z1 + 50 + rng:NextNumber(0, 30)), L.skyline, GHOST_DARK)
			for _ = 1, 3 do
				Kit.part(city, "Window", V(1, 1.2, 0.1), tower.CFrame * CFrame.new(rng:NextNumber(-2, 2), rng:NextNumber(-tower.Size.Y / 2 + 32, tower.Size.Y / 2 - 2), -tower.Size.Z / 2 - 0.06), L.cityLight, GHOST_DARK)
			end
		end
		-- Chandeliers.
		for _, at in { V(-30, H, 20), V(30, H, 20), V(-30, H, 70), V(30, H, 70) } do
			chandelier(dress, o + at, 1.8, 1.6, 60)
		end
		for z = z0 + 10, z1 - 10, 20 do
			sconce(dress, o + V(x0 + 0.3, 10, z), V(1, 0, 0), 0.7, 16)
			sconce(dress, o + V(x1 - 0.3, 10, z), V(-1, 0, 0), 0.7, 16)
		end
		-- The cover: built to Plan.Cover, the boxes his scans and bodyguards are judged by.
		local cover = Kit.model(root, "Cover")
		for i, cb in Plan.Cover do
			local w, d = cb[3] - cb[1], cb[4] - cb[2]
			if i <= 6 then
				-- Marble pillars, floor to ceiling.
				box(cover, "Pillar", o, V(cb[1], 0, cb[2]), V(cb[3], H, cb[4]), BONE_MARBLE)
				box(dress, "PillarBase", o, V(cb[1] - 0.4, 0, cb[2] - 0.4), V(cb[3] + 0.4, 1.2, cb[4] + 0.4), BRASS, GHOST)
				box(dress, "PillarCap", o, V(cb[1] - 0.4, H - 1.6, cb[2] - 0.4), V(cb[3] + 0.4, H, cb[4] + 0.4), GOLD_LEAF, GHOST)
			elseif i <= 10 then
				-- Chesterfields: a deep seat and a tall back (tall enough to crouch behind).
				box(cover, "Sofa", o, V(cb[1], 0, cb[2]), V(cb[3], 2.4, cb[4]), LEATHER)
				local backZ = if cb[2] > 50 then cb[4] - 1.4 else cb[2]
				box(cover, "SofaBack", o, V(cb[1], 2.4, backZ), V(cb[3], 6, backZ + 1.4), LEATHER)
				box(dress, "SofaArm", o, V(cb[1] - 0.2, 2.4, cb[2]), V(cb[1] + 1, 4.2, cb[4]), LEATHER, GHOST)
				box(dress, "SofaArm", o, V(cb[3] - 1, 2.4, cb[2]), V(cb[3] + 0.2, 4.2, cb[4]), LEATHER, GHOST)
			elseif i == 11 then
				box(cover, "Piano", o, V(cb[1], 0, cb[2]), V(cb[3], 6, cb[4]), look(rgb(8, 8, 10), Enum.Material.SmoothPlastic, 0.3))
				box(dress, "PianoKeys", o, V(cb[1] + 1, 3, cb[2] - 0.8), V(cb[3] - 1, 3.4, cb[2]), BONE_MARBLE, GHOST)
				box(dress, "PianoLid", o, V(cb[1], 6, cb[2] + 0.5), V(cb[3], 6.3, cb[4]), look(rgb(8, 8, 10), Enum.Material.SmoothPlastic, 0.3), GHOST)
			elseif i == 12 then
				box(cover, "Desk", o, V(cb[1], 0, cb[2]), V(cb[3], 4, cb[4]), WALNUT)
				box(dress, "DeskTop", o, V(cb[1] - 0.3, 4, cb[2] - 0.3), V(cb[3] + 0.3, 4.3, cb[4] + 0.3), GREEN_LEATHER, GHOST)
				local lamp = Kit.part(dress, "BankersLamp", V(1.6, 0.6, 0.6), CFrame.new(o + V(cb[1] + 1.5, 4.9, cb[2] + 2)), look(rgb(20, 110, 60), Enum.Material.Glass, 0.2), GHOST)
				Kit.pointLight(lamp, 0.8, 14, rgb(255, 230, 180))
				box(dress, "DeskChair", o, V(-1.5, 0, cb[4] + 1), V(1.5, 6, cb[4] + 3), LEATHER, GHOST)
			elseif i == 13 then
				box(cover, "Bar", o, V(cb[1], 0, cb[2]), V(cb[3], 4.4, cb[4]), DARK_WALNUT)
				box(dress, "BarTop", o, V(cb[1] - 0.3, 4.4, cb[2] - 0.3), V(cb[3] + 0.3, 4.7, cb[4] + 0.3), BLACK_MARBLE, GHOST)
				for x = cb[1] + 1, cb[3] - 1, 1.6 do
					Kit.part(dress, "Bottle", V(0.4, 1.2, 0.4), CFrame.new(o + V(x, 5.3, (cb[2] + cb[4]) / 2)), look(rgb(90, 140, 60), Enum.Material.Glass, 0.2, 0.2), GHOST_DARK)
				end
			elseif i == 14 then
				box(cover, "Bookcase", o, V(cb[1], 0, cb[2]), V(cb[3], 11, cb[4]), DARK_WALNUT)
				for y = 1.2, 10, 2 do
					box(dress, "Books", o, V(cb[1] + 0.4, y, cb[2] - 0.1), V(cb[3] - 0.4, y + 1.5, cb[2]), L.books, GHOST_DARK)
				end
			else
				-- Folding screens of lacquer and gold.
				box(cover, "Screen", o, V(cb[1], 0, cb[2]), V(cb[3], 8, cb[4]), L.blackLacquer)
				box(dress, "ScreenGilt", o, V(cb[1] - 0.05, 6.6, cb[2]), V(cb[3] + 0.05, 7.6, cb[4]), GOLD_LEAF, GHOST)
			end
			local _ = w + d
		end
		-- The four control-point rings, and the glass each can be locked under.
		for _, pt in Plan.Points do
			local ring = Kit.cylinder(dress, "PointRing", 0.12, pt.radius * 2, CFrame.new(o + pt.at + V(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(120, 180, 255), Enum.Material.Neon, nil, 0.45), GHOST_DARK)
			ring:SetAttribute("HeistPoint", pt.id)
			b.rings[pt.id] = ring
			Kit.cylinder(dress, "PointEdge", 0.1, pt.radius * 2 + 0.8, CFrame.new(o + pt.at + V(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, GHOST_DARK)
			local glass = Kit.cylinder(dress, "Lockdown", 12, pt.radius * 2 + 2, CFrame.new(o + pt.at + V(0, 6, 0)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(255, 50, 60), Enum.Material.ForceField, nil, 1), GHOST_DARK)
			glass:SetAttribute("HeistLock", Plan.quarterOf(pt.at))
			b.locks[Plan.quarterOf(pt.at)] = glass
			local sign = Kit.part(dress, "PointSign", V(6, 1.6, 0.2), CFrame.lookAt(o + pt.at + V(0, 9, 0), o + pt.at + V(0, 9, -1)), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST_DARK)
			Kit.engrave(sign, Enum.NormalId.Front, { { text = pt.id .. " · " .. string.upper(pt.name), size = 0.6, font = Brand.Fonts.display, color = Brand.Colours.gold } }, { oneLine = true, brightness = 2 })
			Kit.engrave(sign, Enum.NormalId.Back, { { text = pt.id .. " · " .. string.upper(pt.name), size = 0.6, font = Brand.Fonts.display, color = Brand.Colours.gold } }, { oneLine = true, brightness = 2 })
		end
		-- The master key (shown on his desk once all four are taken).
		local keyPart = Kit.part(dress, "MasterKey", V(0.6, 2.4, 0.3), CFrame.new(o + Plan.KeyAt + V(0, 4.6, 0)), GOLD_LEAF, GHOST)
		keyPart.Transparency = 1
		local keyLight = Kit.pointLight(keyPart, 0, 12, rgb(255, 214, 120))
		local _ = keyLight
		b.keyPart = keyPart
		b.keyPrompt = act(keyPart, "key", nil, "Take the master key", "Bring it to the lift", 0.5, 10)
		b.keyPrompt.Enabled = false
		-- His treasury: fourteen pieces, each a guest's own to find.
		for _, t in Plan.Treasures do
			local at = o + t.at
			local m = Kit.model(dress, "Treasure")
			local hit: BasePart
			if t.id == "bullion" then
				hit = Kit.part(m, "Trolley", V(5, 2.6, 3), CFrame.new(at + V(0, 1.3, 0)), DARK_STEEL, DECO)
				for i = 0, 5 do
					Kit.part(m, "Bar", V(1.4, 0.5, 0.7), CFrame.new(at + V(-1.6 + (i % 3) * 1.6, 2.85 + math.floor(i / 3) * 0.5, -0.4 + math.floor(i / 3) * 0.6)), GOLD_LEAF, GHOST)
				end
			elseif t.id == "artsafe" then
				hit = painting(m, at + V(-1.6, 8, 0), V(1, 0, 0), 8, 6, { rgb(150, 190, 220), rgb(240, 200, 120), rgb(60, 90, 120) })
			elseif t.id == "jewels" then
				hit = Kit.part(m, "Vitrine", V(4, 3.4, 3), CFrame.new(at + V(0, 1.7, 0)), DARK_WALNUT, DECO)
				Kit.part(m, "Glass", V(3.8, 2, 2.8), CFrame.new(at + V(0, 4.4, 0)), GLASS, GHOST)
				for i = -1, 1 do
					Kit.ball(m, "Pearl", 0.5, at + V(i * 1.1, 3.7, 0), CRYSTAL, GHOST_DARK)
				end
			elseif t.id == "shelfsafe" then
				hit = Kit.part(m, "Bookcase", V(1.4, 12, 9), CFrame.new(at + V(1.3, 6, 0)), DARK_WALNUT, DECO)
				for y = 1.4, 11, 2 do
					Kit.part(m, "Books", V(0.2, 1.5, 8), CFrame.new(at + V(0.55, y, 0)), L.books, GHOST_DARK)
				end
			elseif t.id == "watches" then
				hit = Kit.part(m, "WatchCase", V(3, 3.2, 2), CFrame.new(at + V(0, 1.6, 0)), BLACK_MARBLE, DECO)
				Kit.part(m, "Glass", V(2.8, 0.8, 1.8), CFrame.new(at + V(0, 3.6, 0)), GLASS, GHOST)
			elseif t.id == "drawers" then
				hit = Kit.part(m, "Drawers", V(3, 3.6, 2.4), CFrame.new(at + V(0, 1.8, 0)), WALNUT, DECO)
			elseif t.id == "briefcase" then
				hit = Kit.part(m, "Briefcase", V(2.4, 1.8, 0.7), CFrame.new(at + V(0, 3.1, 0)), LEATHER, GHOST)
				Kit.part(m, "Table", V(3, 2.2, 2), CFrame.new(at + V(0, 1.1, 0)), BLACK_MARBLE, GHOST)
			elseif t.id == "globe" then
				hit = Kit.ball(m, "Globe", 3.2, at + V(0, 3.4, 0), look(rgb(60, 90, 140), Enum.Material.SmoothPlastic, 0.1), GHOST)
				Kit.post(m, "Stand", 1.8, 0.6, at, BRASS, GHOST)
			elseif t.id == "wine" then
				hit = Kit.part(m, "WineFridge", V(3, 7, 2.4), CFrame.new(at + V(0, 3.5, 0)), DARK_STEEL, DECO)
				Kit.part(m, "Glow", V(2.4, 6, 0.1), CFrame.new(at + V(0, 3.6, -1.25)), look(rgb(255, 190, 120), Enum.Material.Neon, nil, 0.5), GHOST_DARK)
			elseif t.id == "aquarium" then
				hit = Kit.part(m, "Aquarium", V(8, 6, 3), CFrame.new(at + V(0, 4, 0)), look(rgb(40, 140, 200), Enum.Material.Glass, 0.1, 0.45), DECO)
				Kit.part(m, "Stand", V(8.4, 1.2, 3.4), CFrame.new(at + V(0, 0.6, 0)), BLACK_MARBLE, GHOST)
				Kit.part(m, "Chest", V(1.4, 1, 1), CFrame.new(at + V(2, 1.7, 0)), OAK, GHOST_DARK)
			elseif t.id == "humidor" then
				hit = Kit.part(m, "Humidor", V(2.2, 1.2, 1.4), CFrame.new(at + V(0, 3.4, 0)), WALNUT, GHOST)
				Kit.part(m, "Table", V(2.6, 2.8, 2), CFrame.new(at + V(0, 1.4, 0)), BLACK_MARBLE, GHOST)
			elseif t.id == "sculpture" then
				Kit.part(m, "Plinth", V(2.6, 3.4, 2.6), CFrame.new(at + V(0, 1.7, 0)), BLACK_MARBLE, GHOST)
				hit = Kit.ball(m, "GiltFigure", 2.2, at + V(0, 4.6, 0), GOLD_LEAF, GHOST)
			elseif t.id == "piano" then
				hit = Kit.part(m, "PianoBench", V(4, 2, 1.6), CFrame.new(at + V(0, 1, 0)), look(rgb(8, 8, 10), Enum.Material.SmoothPlastic, 0.3), GHOST)
			else
				-- The crown on its cushion.
				Kit.part(m, "Pedestal", V(2, 3.6, 2), CFrame.new(at + V(0, 1.8, 0)), BLACK_MARBLE, GHOST)
				Kit.part(m, "Cushion", V(1.8, 0.5, 1.8), CFrame.new(at + V(0, 3.85, 0)), L.burgundyVelvet, GHOST)
				hit = Kit.cylinder(m, "Crown", 0.9, 1.4, CFrame.new(at + V(0, 4.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_LEAF, GHOST)
			end
			local p = act(hit, "treasure", t.id, t.action, t.name, t.hold, 9)
			p:SetAttribute("HeistTreasure", t.id)
			p.Enabled = false
			b.treasurePrompts[t.id] = p
			if not t.hidden then
				local glow = Kit.cylinder(dress, "TreasureGlow", 0.08, 3.6, CFrame.new(at + V(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90)), look(rgb(255, 214, 120), Enum.Material.Neon, nil, 1), GHOST_DARK)
				glow:SetAttribute("HeistTreasure", t.id)
				b.treasureGlow[t.id] = glow
			end
		end
		-- His monogram over the lift.
		local mono = box(dress, "Monogram", o, V(-8, 15, z1 - 0.5), V(8, 21, z1 - 0.2), look(rgb(10, 10, 14), Enum.Material.SmoothPlastic), GHOST)
		Kit.engrave(mono, Enum.NormalId.Front, { { text = "THE EXECUTIVE", size = 0.5, font = Brand.Fonts.display, color = Brand.Colours.gold } }, { oneLine = true, brightness = 2 })
	end

	---------------------------------------------------------------------------------------------
	-- The lift out
	---------------------------------------------------------------------------------------------
	do
		local lf = Plan.Lift
		local x0, z0, x1, z1 = lf[1], lf[2], lf[3], lf[4]
		local LH = 14
		-- (From the threshold in: the Suite's parquet runs to z0 + 1, and two floors at one height flicker.)
		box(arch, "LiftFloor", o, V(x0, -1, z0 + 1), V(x1, 0, z1 + 1), look(rgb(40, 30, 22), Enum.Material.WoodPlanks))
		box(arch, "LiftCeiling", o, V(x0 - 1, LH, z0), V(x1 + 1, LH + 1, z1 + 1), BRASS)
		box(arch, "LiftWall", o, V(x0 - 1, 0, z0), V(x0, LH, z1 + 1), MIRROR)
		box(arch, "LiftWall", o, V(x1, 0, z0), V(x1 + 1, LH, z1 + 1), MIRROR)
		box(arch, "LiftBack", o, V(x0 - 1, 0, z1), V(x1 + 1, LH, z1 + 1), MIRROR)
		box(arch, "LiftHeader", o, V(x0 - 1, LH, z0 - 1), V(x1 + 1, Plan.HEIGHT, z0 + 0.6), SILK)
		local lamp = box(dress, "LiftLamp", o, V(-3, LH - 0.2, z0 + 4), V(3, LH, z0 + 10), WARM_GLOW, GHOST_DARK)
		Kit.pointLight(lamp, 1, 18, rgb(255, 226, 184))
		local ld = Plan.Doors.lift
		local mid = (ld[1] + ld[3]) / 2
		local left = box(arch, "LiftDoor", o, V(ld[1], 0, ld[2]), V(mid, LH, ld[4]), BRASS)
		local right = box(arch, "LiftDoor", o, V(mid, 0, ld[2]), V(ld[3], LH, ld[4]), BRASS)
		door(b, "lift", { left }, V(-(mid - ld[1]) + 0.3, 0, 0))
		table.insert(b.doors.lift, { part = right, shut = right.CFrame, open = right.CFrame + V((ld[3] - mid) - 0.3, 0, 0) })
		local call = box(dress, "CallPanel", o, V(11, 4, z0 - 1.4), V(13, 7, z0 - 1), BRASS, GHOST)
		Kit.engrave(call, Enum.NormalId.Front, { { text = "▲", size = 0.7, font = Brand.Fonts.display, color = rgb(30, 20, 10) } }, { oneLine = true })
	end

	ExecutiveBuild.reset(b, o)
	return b
end

---------------------------------------------------------------------------------------------------
-- What the server changes
---------------------------------------------------------------------------------------------------
function ExecutiveBuild.door(b: Built, name: string, shut: boolean)
	local list = b.doors[name]
	if not list or b.doorShut[name] == shut then
		return
	end
	b.doorShut[name] = shut
	for _, d in list do
		d.part.CFrame = if shut then d.shut else d.open
		d.part.CanCollide = shut
	end
end

-- Which doors stand open in each phase of the heist.
local OPEN: { [string]: { [string]: boolean } } = {
	idle = {},
	waiting = {},
	descent = {},
	hall = { carHall = true },
	maze = { carHall = true, mazeGate = true },
	treasure = { carHall = true, mazeGate = true, vault = true },
	toLift = { carHall = true, mazeGate = true, vault = true },
	surprise = { vault = true },
	showdown = { vault = true },
	won = { vault = true, lift = true },
	extract = { vault = true, lift = true },
	ending = { vault = true, lift = true },
}

function ExecutiveBuild.phase(b: Built, phase: string)
	local open = OPEN[phase] or {}
	for name in b.doors do
		ExecutiveBuild.door(b, name, not open[name])
	end
	for _, p in b.keypads do
		p.Enabled = phase == "maze"
	end
	for _, p in b.treasurePrompts do
		p.Enabled = phase == "treasure"
	end
	for id, g in b.treasureGlow do
		g.Transparency = if phase == "treasure" then 0.5 else 1
		local _ = id
	end
end

function ExecutiveBuild.clueLit(b: Built, n: number)
	local prompts: { ProximityPrompt } = b.cluePrompts[n] or {}
	for _, p in prompts do
		p.Enabled = false
	end
	if n == 4 then
		for _, p in b.valvePrompts do
			p.Enabled = false
		end
	end
	local lights: { BasePart } = b.clueLights[n] or {}
	for _, g in lights do
		g.Color = Color3.fromRGB(90, 230, 140)
		g.Transparency = 0.3
	end
end

function ExecutiveBuild.valve(b: Built, i: number, open: boolean)
	local v = b.valves[i]
	if v then
		v.Color = if open then Color3.fromRGB(90, 200, 120) else Color3.fromRGB(170, 40, 30)
	end
	local p = b.valvePrompts[i]
	if p then
		p.Enabled = not open
	end
end

-- The master key: where it is, and whether it can be picked up (shown) there.
function ExecutiveBuild.key(b: Built, o: Vector3, at: Vector3, shown: boolean)
	b.keyPart.CFrame = CFrame.new(o + at + V(0, if at == Plan.KeyAt then 4.6 else 1.4, 0))
	b.keyPart.Transparency = if shown then 0 else 1
	b.keyPrompt.Enabled = shown
	local light = b.keyPart:FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = if shown then 2 else 0
	end
end

function ExecutiveBuild.pointTaken(b: Built, id: string)
	local ring = b.rings[id]
	if ring then
		ring.Color = Color3.fromRGB(255, 200, 90)
		ring.Transparency = 0.2
	end
end

function ExecutiveBuild.lockdown(b: Built, quarter: string, on: boolean)
	local glass = b.locks[quarter]
	if glass then
		glass.Transparency = if on then 0.35 else 1
	end
end

-- Back as it was before a heist: doors shut, clues dark, valves closed, rings blue, no key.
function ExecutiveBuild.reset(b: Built, o: Vector3)
	ExecutiveBuild.phase(b, "waiting")
	for n, list in b.cluePrompts do
		for _, p in list do
			p.Enabled = true
		end
		local _ = n
	end
	for n, list in b.clueLights do
		for _, g in list do
			g.Color = Color3.fromRGB(255, 214, 120)
			g.Transparency = if n == 6 then 0.55 else 0.35
		end
	end
	for i in b.valves do
		ExecutiveBuild.valve(b, i, false)
	end
	for id, ring in b.rings do
		ring.Color = Color3.fromRGB(120, 180, 255)
		ring.Transparency = 0.45
		local _ = id
	end
	for q in b.locks do
		ExecutiveBuild.lockdown(b, q, false)
	end
	ExecutiveBuild.key(b, o, Plan.KeyAt, false)
	b.actors:ClearAllChildren()
end

-- (As before Build 115) The season's dressing, never in anyone's way: a garland down the Grand
-- Hall's walls and the Suite's, baubles in the season's colours, and the season's own pieces in
-- the lift lobby's corners, the Grand Hall's and the Suite's by the window. Nil: none.
local function decorPiece(parent: Instance, kind: string, cf: CFrame, style: { [string]: any }?, scale: number?)
	pcall(function()
		Furniture.build(kind, parent, cf, style :: any, true, scale)
	end)
end
function ExecutiveBuild.season(b: Built, o: Vector3, season: string?)
	if b.root:GetAttribute("SuiteSeason") == season and (season == nil or b.root:FindFirstChild("SeasonDressing")) then
		return
	end
	local old = b.root:FindFirstChild("SeasonDressing")
	if old then
		old:Destroy()
	end
	b.root:SetAttribute("SuiteSeason", season)
	if not season then
		return
	end
	local m = Kit.model(b.root, "SeasonDressing")
	local GARLAND: { [string]: { Color3 } } = {
		christmas = { rgb(176, 26, 44), rgb(232, 182, 72), rgb(236, 240, 246) },
		halloween = { rgb(255, 120, 30), rgb(120, 60, 170), rgb(30, 30, 34) },
		thanksgiving = { rgb(214, 110, 40), rgb(176, 56, 30), rgb(222, 176, 70) },
		valentine = { rgb(214, 30, 70), rgb(255, 150, 190), rgb(250, 236, 240) },
		newYear = { rgb(232, 182, 72), rgb(250, 236, 200), rgb(30, 30, 34) },
		stPatrick = { rgb(40, 150, 80), rgb(232, 182, 72), rgb(220, 240, 220) },
		easter = { rgb(250, 182, 206), rgb(170, 220, 250), rgb(255, 240, 160) },
		summer = { rgb(255, 196, 60), rgb(60, 190, 210), rgb(255, 120, 90) },
		autumn = { rgb(200, 96, 34), rgb(232, 170, 60), rgb(140, 46, 26) },
		winter = { rgb(236, 242, 250), rgb(170, 200, 236), rgb(200, 206, 216) },
		spring = { rgb(250, 190, 210), rgb(200, 230, 170), rgb(255, 236, 170) },
	}
	local colours = GARLAND[season] or GARLAND.christmas
	local leaf = if season == "summer" or season == "spring" then look(rgb(70, 150, 70), Enum.Material.Grass)
		elseif season == "autumn" then look(rgb(150, 76, 30), Enum.Material.Grass)
		elseif season == "winter" then look(rgb(214, 226, 236), Enum.Material.Snow)
		else look(rgb(30, 70, 40), Enum.Material.Grass)
	local function garland(x: number, z0: number, z1: number, y: number)
		Kit.part(m, "Garland", V(0.5, 0.5, z1 - z0), CFrame.new(o + V(x, y, (z0 + z1) / 2)), leaf, GHOST_DARK)
		local k = 0
		for z = z0 + 2, z1 - 2, 4 do
			k += 1
			Kit.ball(m, "Bauble", 0.55, o + V(x, y - 0.45, z), look(colours[k % #colours + 1], Enum.Material.SmoothPlastic, 0.2), GHOST_DARK)
		end
	end
	local h, su = Plan.Hall, Plan.Suite
	for _, side in { -1, 1 } do
		garland(if side < 0 then h[1] + 0.7 else h[3] - 0.7, h[2] + 1, h[4] - 3, 12)
		garland(if side < 0 then su[1] + 0.9 else su[3] - 0.9, su[2] + 1, su[4] - 1, 14)
	end
	local lb = Plan.Lobby
	local corners = {
		V(lb[1] + 4, 0, lb[2] + 5), V(lb[3] - 4, 0, lb[2] + 5),
		V(h[1] + 5, 0, h[2] + 5), V(h[3] - 5, 0, h[2] + 5),
		V(su[1] + 5, 0, su[4] - 7), V(su[3] - 5, 0, su[4] - 7),
	}
	local rng = Random.new(#season * 7919)
	for i, at in corners do
		local base = o + at
		local toward = Vector3.new(o.X, base.Y, base.Z)
		local cf = CFrame.lookAt(base, toward)
		local facing = (toward - base).Unit
		if season == "christmas" then
			HolidayProps.fir(m, base, 9, false)
			for g = 1, 3 do
				local wrap = HolidayProps.WRAPS[(i + g) % #HolidayProps.WRAPS + 1]
				HolidayProps.gift(m, CFrame.new(base + V(math.cos(g * 2.1) * 2.4, 0.6, math.sin(g * 2.1) * 2.4)), V(1.2, 1.2, 1.2), wrap[1], wrap[2])
			end
		elseif season == "halloween" then
			HolidayProps.pumpkin(m, base, 2.4, facing, true, true)
			HolidayProps.pumpkin(m, base + V(1.8, 0, 1.4), 1.4, facing, true, true)
		elseif season == "thanksgiving" then
			HolidayProps.hayBale(m, cf * CFrame.new(0, 0.9, 0), V(3, 1.8, 2))
			HolidayProps.cornShock(m, base + V(0, 0, 2.6), 5)
			HolidayProps.pumpkin(m, base + V(1.6, 1.8, 0), 1.2, Vector3.new(0, 0, 1), false, false)
		elseif season == "valentine" then
			local hm = Kit.model(m, "Heart")
			HolidayProps.heart(hm, "Heart", cf * CFrame.new(0, 3.4, 0), 3, 0.6, rgb(214, 30, 70), Enum.Material.SmoothPlastic)
			HolidayProps.heartOfGold(m, cf * CFrame.new(1.6, 0.8, 0), 1.2)
		elseif season == "newYear" then
			HolidayProps.goldenBell(m, cf * CFrame.new(0, 2, 0), 2.4)
		elseif season == "stPatrick" then
			HolidayProps.potOfGold(m, cf * CFrame.new(0, 0.9, 0), 2)
			HolidayProps.clover(m, cf * CFrame.new(1.8, 2.2, 0), 1.6, true)
		elseif season == "easter" then
			for e = 1, 3 do
				HolidayProps.egg(m, CFrame.new(base + V(math.cos(e * 2.1) * 1.6, 0, math.sin(e * 2.1) * 1.6)), 1.6 + rng:NextNumber() * 0.6, HolidayProps.EGGS[(i + e) % #HolidayProps.EGGS + 1])
			end
		elseif season == "autumn" then
			HolidayProps.autumnTree(m, base, 9, rng)
			HolidayProps.pumpkin(m, base + V(2, 0, 1.2), 1.6, facing, false, false)
		elseif season == "winter" then
			HolidayProps.fir(m, base, 9, true)
			if i % 2 == 0 then
				HolidayProps.snowman(m, base + V(2.6, 0, 1.6), 4, facing)
			end
		elseif season == "spring" then
			decorPiece(m, "plant", CFrame.new(base), { model = "olive" }, 1.1)
			for f = 1, 5 do
				local a = f * math.pi * 2 / 5
				Kit.ball(m, "Blossom", 0.9, base + V(math.cos(a) * 1.8, 0.45, math.sin(a) * 1.8), look(colours[f % #colours + 1], Enum.Material.SmoothPlastic), GHOST_DARK)
			end
		elseif season == "summer" then
			decorPiece(m, "plant", CFrame.new(base), { model = "palm" }, 1.1)
			Kit.ball(m, "Lemon", 0.8, base + V(1.6, 0.4, 0), look(rgb(255, 214, 60), Enum.Material.SmoothPlastic), GHOST_DARK)
		end
	end
	-- (Nothing in it is solid or seen through: switch every part so, whatever made it.)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
end

return ExecutiveBuild
