--!strict
-- (Build 110) What guests wear from the Boutique, drawn on every screen from what the server says
-- they wear: their trail (a streak of light behind them as they move: "WornTrail" from the
-- Boutique or "GemTrail" from the Gem Shop, whichever they put on last) and their outfit
-- ("WornOutfit": drawn by the house on their own avatar, so nothing needs an upload: a crown, a
-- chain, shades, a top hat, a cape, wings, a halo, a stole or a laurel). Looks only: no part here
-- collides, is touched or weighs anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GemList = require(ReplicatedStorage.Shared.GemShop)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Quality = require(script.Parent.Parent.Quality)

local Wearables = {}

local rgb = Color3.fromRGB
local GOLD = rgb(236, 196, 96)
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(70, 255, 170)),
	ColorSequenceKeypoint.new(0.35, rgb(80, 200, 255)),
	ColorSequenceKeypoint.new(0.7, rgb(170, 90, 255)),
	ColorSequenceKeypoint.new(1, rgb(255, 120, 200)),
})

type Worn = { trail: { Instance }, outfit: { Instance } }
local worn: { [Player]: Worn } = {}
local TRAIL_ATTRS = { "WornTrail", "GemTrail" }
local latestTrail: { [Player]: string } = {}

local function wornOf(p: Player): Worn
	local w = worn[p]
	if not w then
		w = { trail = {}, outfit = {} }
		worn[p] = w
	end
	return w :: Worn
end

local function clearList(list: { Instance })
	for _, x in list do
		x:Destroy()
	end
	table.clear(list)
end

---------------------------------------------------------------------------------------------------
-- Trails
---------------------------------------------------------------------------------------------------
local function trailItem(p: Player): any
	local order = { latestTrail[p] }
	for _, a in TRAIL_ATTRS do
		table.insert(order, a)
	end
	for _, a in order do
		if a then
			local id = p:GetAttribute(a)
			if type(id) == "string" and id ~= "" then
				local item = if a == "GemTrail" then GemList.byId[id] else Wardrobe.get(id)
				if item and item.kind == "trail" then
					return item
				end
			end
		end
	end
	return nil
end

-- (Build 127) A trail is as long and as bright as it is rare: a ribbon from your back that
-- lasts longer the rarer it is, sparkles shed behind you (Uncommon and up), a white-hot core down
-- its middle (Rare and up), and two more ribbons streaming from your shoulders (Legendary and up).
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Limited = 5 }
local function rankOf(item: any): number
	if GemList.byId[item.id] == item then
		return RANK[GemList.rarityOf(item)] or 2
	end
	return RANK[item.rarity or ""] or 2
end
Wearables.trailRank = rankOf

local function buildTrail(p: Player)
	local w = wornOf(p)
	clearList(w.trail)
	local character = p.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local item = trailItem(p)
	if not item or not root or not root:IsA("BasePart") then
		return
	end
	local style = item.style or {}
	local width = tonumber(style.width) or 1
	local rank = rankOf(item)
	local q = Quality.level()
	local c1: Color3 = if typeof(style.colour) == "Color3" then style.colour elseif type(style.colours) == "table" and typeof(style.colours[1]) == "Color3" then style.colours[1] else GOLD
	local c2: Color3 = if typeof(style.colour2) == "Color3" then style.colour2 else c1:Lerp(Color3.new(1, 1, 1), 0.45)
	local seq = if style.rainbow then RAINBOW else ColorSequence.new(c1, c2)
	local life = 1.3 + rank * 0.28
	local function attach(name: string, at: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = at
		a.Parent = root
		table.insert(w.trail, a)
		return a
	end
	local function ribbon(name: string, top: Attachment, bottom: Attachment, colour: ColorSequence, lifetime: number, fade: NumberSequence)
		local t = Instance.new("Trail")
		t.Name = name
		t.Attachment0 = top
		t.Attachment1 = bottom
		t.Color = colour
		t.Transparency = fade
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 0.08) })
		t.Lifetime = lifetime
		t.MinLength = 0.05
		t.LightEmission = if rank >= 3 then 1 else 0.75
		t.LightInfluence = 0.1
		t.FaceCamera = false
		t.Parent = root
		table.insert(w.trail, t)
		return t
	end
	-- From your back (+Z is behind you), shoulder-high to the knee.
	local top = attach("MaisonTrailTop", Vector3.new(0, (0.9 + rank * 0.08) * width, 0.55))
	local bottom = attach("MaisonTrailBottom", Vector3.new(0, -1.7, 0.55))
	ribbon("MaisonTrail", top, bottom, seq, life, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(0.55, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	}))
	if rank >= 3 then
		local coreTop = attach("MaisonTrailCoreTop", Vector3.new(0, 0.35 * width, 0.6))
		local coreBottom = attach("MaisonTrailCoreBottom", Vector3.new(0, -0.75, 0.6))
		ribbon("MaisonTrailCore", coreTop, coreBottom, ColorSequence.new(Color3.new(1, 1, 1), c2), life * 0.55, NumberSequence.new(0, 1))
	end
	if rank >= 5 then
		for _, side in { -1, 1 } do
			local a = attach("MaisonTrailWingTop", Vector3.new(side * 1.05, 1.25, 0.45))
			local b = attach("MaisonTrailWingBottom", Vector3.new(side * 1.05, 0.35, 0.45))
			ribbon("MaisonTrailWing", a, b, ColorSequence.new(c2, c1), life * 0.8, NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			}))
		end
	end
	if rank >= 2 then
		local spark = Instance.new("ParticleEmitter")
		spark.Name = "TrailSparks"
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = seq
		spark.LightEmission = 1
		spark.LightInfluence = 0
		spark.EmissionDirection = Enum.NormalId.Back
		spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 + rank * 0.06), NumberSequenceKeypoint.new(1, 0) })
		spark.Transparency = NumberSequence.new(0, 1)
		spark.Speed = NumberRange.new(0.3, 1.2)
		spark.SpreadAngle = Vector2.new(35, 35)
		spark.Lifetime = NumberRange.new(0.8, 1.4 + rank * 0.15)
		spark.Rate = (6 + rank * 6) * q
		spark.Parent = bottom
	end
end

---------------------------------------------------------------------------------------------------
-- Outfits: drawn pieces welded to the avatar
---------------------------------------------------------------------------------------------------
local function piece(parent: Instance, size: Vector3, colour: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = "OutfitPiece"
	part.Size = size
	part.Color = colour
	part.Material = material
	if shape then
		part.Shape = shape
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weld(to: BasePart, part: BasePart, offset: CFrame)
	part.CFrame = to.CFrame * offset
	local wd = Instance.new("Weld")
	wd.Part0 = to
	wd.Part1 = part
	wd.C0 = offset
	wd.Parent = part
end

local function metal(colour: Color3): Enum.Material
	-- (Gold and silver shine as metal; darker pieces as smooth lacquer.)
	local h, s, v = colour:ToHSV()
	local _ = h
	return if v > 0.55 and s < 0.75 then Enum.Material.Metal else Enum.Material.SmoothPlastic
end

local BUILD: { [string]: (folder: Folder, head: BasePart, torso: BasePart, colour: Color3, accent: Color3) -> () } = {}

BUILD.crown = function(folder, head, _, colour, accent)
	local top = head.Size.Y / 2
	local band = piece(folder, Vector3.new(0.32, 1.45, 1.45), colour, metal(colour), Enum.PartType.Cylinder)
	weld(head, band, CFrame.new(0, top + 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)))
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local spike = piece(folder, Vector3.new(0.16, 0.42, 0.16), colour, metal(colour))
		weld(head, spike, CFrame.new(math.cos(a) * 0.62, top + 0.44, math.sin(a) * 0.62) * CFrame.Angles(0, -a, 0))
		local jewel = piece(folder, Vector3.new(0.17, 0.17, 0.17), accent, Enum.Material.Neon, Enum.PartType.Ball)
		weld(head, jewel, CFrame.new(math.cos(a) * 0.73, top + 0.14, math.sin(a) * 0.73))
	end
end

BUILD.halo = function(folder, head, _, colour, accent)
	local top = head.Size.Y / 2
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		local stone = piece(folder, Vector3.new(0.2, 0.2, 0.2), if k % 2 == 0 then colour else accent, Enum.Material.Neon, Enum.PartType.Ball)
		weld(head, stone, CFrame.new(math.cos(a) * 0.72, top + 0.85, math.sin(a) * 0.72))
	end
	local light = Instance.new("PointLight")
	light.Color = colour
	light.Range = 6
	light.Brightness = 1.2
	light.Parent = folder:FindFirstChildWhichIsA("BasePart")
end

BUILD.laurel = function(folder, head, _, colour)
	local top = head.Size.Y / 2
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		if math.abs(math.sin(a / 2)) < 0.2 then
			continue -- (open at the front, like a wreath)
		end
		local leaf = piece(folder, Vector3.new(0.08, 0.16, 0.34), colour, Enum.Material.Metal)
		weld(head, leaf, CFrame.new(math.cos(a) * 0.66, top - 0.05, math.sin(a) * 0.66) * CFrame.Angles(0, -a, math.rad(35)))
	end
end

BUILD.tophat = function(folder, head, _, colour, accent)
	local top = head.Size.Y / 2
	local brim = piece(folder, Vector3.new(0.08, 1.75, 1.75), colour, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	weld(head, brim, CFrame.new(0, top + 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)))
	local crown = piece(folder, Vector3.new(1.0, 1.15, 1.15), colour, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	weld(head, crown, CFrame.new(0, top + 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)))
	local band = piece(folder, Vector3.new(0.16, 1.19, 1.19), accent, metal(accent), Enum.PartType.Cylinder)
	weld(head, band, CFrame.new(0, top + 0.16, 0) * CFrame.Angles(0, 0, math.rad(90)))
end

BUILD.shades = function(folder, head, _, colour, accent)
	local front = -head.Size.Z / 2 - 0.03
	for _, x in { -0.24, 0.24 } do
		local lens = piece(folder, Vector3.new(0.36, 0.24, 0.05), colour, Enum.Material.Glass)
		lens.Transparency = 0.15
		lens.Reflectance = 0.3
		weld(head, lens, CFrame.new(x, 0.14, front))
		local rim = piece(folder, Vector3.new(0.4, 0.04, 0.06), accent, Enum.Material.Metal)
		weld(head, rim, CFrame.new(x, 0.27, front))
	end
	local bridge = piece(folder, Vector3.new(0.14, 0.04, 0.05), accent, Enum.Material.Metal)
	weld(head, bridge, CFrame.new(0, 0.2, front))
end

BUILD.chain = function(folder, _, torso, colour, accent)
	local top = torso.Size.Y / 2
	local front = -torso.Size.Z / 2 - 0.04
	local links = 13
	for k = 0, links - 1 do
		local f = k / (links - 1) -- 0..1 across the chest
		local x = (f - 0.5) * 1.1
		local y = top - 0.12 - math.sin(f * math.pi) * 0.75
		local link = piece(folder, Vector3.new(0.16, 0.16, 0.16), if accent ~= colour and k % 2 == 1 then accent else colour, if colour.R > 0.85 and colour.B > 0.85 then Enum.Material.Glass else Enum.Material.Metal, Enum.PartType.Ball)
		link.Reflectance = 0.25
		weld(torso, link, CFrame.new(x, y, front))
	end
	local pendant = piece(folder, Vector3.new(0.26, 0.3, 0.08), accent, Enum.Material.Neon)
	weld(torso, pendant, CFrame.new(0, top - 1.0, front))
end

BUILD.stole = function(folder, _, torso, colour)
	local top = torso.Size.Y / 2
	local w = torso.Size.X
	for _, side in { -1, 1 } do
		local drape = piece(folder, Vector3.new(0.5, 1.4, 0.36), colour, Enum.Material.Fabric)
		weld(torso, drape, CFrame.new(side * (w / 2 - 0.15), top - 0.6, -torso.Size.Z / 2 - 0.05) * CFrame.Angles(0, 0, math.rad(side * -6)))
	end
	local collar = piece(folder, Vector3.new(w + 0.3, 0.4, torso.Size.Z + 0.4), colour, Enum.Material.Fabric)
	weld(torso, collar, CFrame.new(0, top + 0.05, 0))
end

BUILD.cape = function(folder, _, torso, colour, accent)
	local top = torso.Size.Y / 2
	local back = torso.Size.Z / 2 + 0.08
	local cape = piece(folder, Vector3.new(torso.Size.X * 1.1, 3.3, 0.08), colour, Enum.Material.Fabric)
	weld(torso, cape, CFrame.new(0, top - 1.6, back) * CFrame.Angles(math.rad(-6), 0, 0))
	local lining = piece(folder, Vector3.new(torso.Size.X * 1.02, 3.2, 0.04), accent, Enum.Material.SmoothPlastic)
	weld(torso, lining, CFrame.new(0, top - 1.58, back - 0.06) * CFrame.Angles(math.rad(-6), 0, 0))
	local clasp = piece(folder, Vector3.new(torso.Size.X + 0.2, 0.22, torso.Size.Z + 0.24), accent, Enum.Material.Metal)
	weld(torso, clasp, CFrame.new(0, top - 0.05, 0))
end

BUILD.wings = function(folder, _, torso, colour, accent)
	local back = torso.Size.Z / 2 + 0.15
	for _, side in { -1, 1 } do
		for k = 0, 3 do
			local len = 2.6 - k * 0.45
			local feather = piece(folder, Vector3.new(len, 0.42, 0.08), if k == 0 then accent else colour, if k == 0 then Enum.Material.Metal else Enum.Material.SmoothPlastic)
			local angle = math.rad(28 - k * 16)
			weld(torso, feather, CFrame.new(side * 0.3, 0.55 - k * 0.32, back) * CFrame.Angles(0, 0, side * angle) * CFrame.new(side * len / 2, 0, 0))
		end
	end
end

-- (Build 121) Street luxury: a fitted cap, earrings, grillz, a fat Cuban link, a glitter
-- sweatsuit, and headphones worn round the neck. Drawn from parts like the rest (no uploads).
BUILD.cap = function(folder, head, _, colour, accent)
	local top = head.Size.Y / 2
	local dome = piece(folder, Vector3.new(head.Size.X + 0.12, 0.5, head.Size.Z + 0.12), colour, Enum.Material.Fabric)
	weld(head, dome, CFrame.new(0, top + 0.05, 0))
	local crown = piece(folder, Vector3.new(head.Size.X - 0.1, 0.22, head.Size.Z - 0.1), colour, Enum.Material.Fabric)
	weld(head, crown, CFrame.new(0, top + 0.36, 0))
	local brim = piece(folder, Vector3.new(head.Size.X + 0.1, 0.07, 0.62), colour, Enum.Material.Fabric)
	weld(head, brim, CFrame.new(0, top - 0.12, -head.Size.Z / 2 - 0.28) * CFrame.Angles(math.rad(-8), 0, 0))
	local logo = piece(folder, Vector3.new(0.34, 0.2, 0.04), accent, Enum.Material.Neon)
	weld(head, logo, CFrame.new(0, top + 0.12, -head.Size.Z / 2 - 0.07))
	local button = piece(folder, Vector3.new(0.14, 0.14, 0.14), accent, metal(accent), Enum.PartType.Ball)
	weld(head, button, CFrame.new(0, top + 0.5, 0))
end

BUILD.earrings = function(folder, head, _, colour, accent)
	for _, side in { -1, 1 } do
		local stud = piece(folder, Vector3.new(0.16, 0.16, 0.16), colour, if colour.B > 0.85 then Enum.Material.Glass else Enum.Material.Metal, Enum.PartType.Ball)
		stud.Reflectance = 0.35
		weld(head, stud, CFrame.new(side * (head.Size.X / 2 + 0.05), -0.12, 0))
		if accent ~= colour then
			local hoop = piece(folder, Vector3.new(0.05, 0.34, 0.34), accent, Enum.Material.Metal, Enum.PartType.Cylinder)
			weld(head, hoop, CFrame.new(side * (head.Size.X / 2 + 0.06), -0.36, 0))
		end
	end
end

BUILD.grillz = function(folder, head, _, colour, accent)
	local front = -head.Size.Z / 2 - 0.02
	local plate = piece(folder, Vector3.new(0.62, 0.13, 0.05), colour, Enum.Material.Metal)
	plate.Reflectance = 0.3
	weld(head, plate, CFrame.new(0, -0.32, front))
	for k = -2, 2 do
		local gem = piece(folder, Vector3.new(0.07, 0.07, 0.06), accent, Enum.Material.Neon, Enum.PartType.Ball)
		weld(head, gem, CFrame.new(k * 0.12, -0.32, front - 0.02))
	end
end

BUILD.fatchain = function(folder, _, torso, colour, accent)
	local top = torso.Size.Y / 2
	local front = -torso.Size.Z / 2 - 0.06
	local links = 11
	for k = 0, links - 1 do
		local f = k / (links - 1)
		local x = (f - 0.5) * 1.25
		local y = top - 0.1 - math.sin(f * math.pi) * 0.85
		local link = piece(folder, Vector3.new(0.26, 0.2, 0.12), colour, Enum.Material.Metal)
		link.Reflectance = 0.3
		weld(torso, link, CFrame.new(x, y, front) * CFrame.Angles(0, 0, (f - 0.5) * 1.6))
	end
	local medallion = piece(folder, Vector3.new(0.08, 0.52, 0.52), accent, Enum.Material.Neon, Enum.PartType.Cylinder)
	weld(torso, medallion, CFrame.new(0, top - 1.2, front - 0.02) * CFrame.Angles(0, math.rad(90), 0))
end

BUILD.headphones = function(folder, _, torso, colour, accent)
	local top = torso.Size.Y / 2
	local band = piece(folder, Vector3.new(0.16, 1.5, 1.2), colour, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	weld(torso, band, CFrame.new(0, top + 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)))
	for _, side in { -1, 1 } do
		local cup = piece(folder, Vector3.new(0.22, 0.5, 0.5), colour, metal(colour), Enum.PartType.Cylinder)
		weld(torso, cup, CFrame.new(side * 0.46, top - 0.12, -torso.Size.Z / 2 - 0.12) * CFrame.Angles(0, math.rad(90), 0))
		local ring = piece(folder, Vector3.new(0.06, 0.52, 0.52), accent, Enum.Material.Neon, Enum.PartType.Cylinder)
		weld(torso, ring, CFrame.new(side * 0.46, top - 0.12, -torso.Size.Z / 2 - 0.25) * CFrame.Angles(0, math.rad(90), 0))
	end
end

-- The glitter sweatsuit: a sheath over the torso, arms and legs in its colour, a glint of
-- sparkle on it, and a stripe down each side in its accent.
local LIMBS = { "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
BUILD.sweatsuit = function(folder, _, torso, colour, accent)
	local character = torso.Parent
	if not character then
		return
	end
	local glints = 0
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local sheath = piece(folder, limb.Size + Vector3.new(0.08, 0.04, 0.08), colour, Enum.Material.Fabric)
			sheath.Reflectance = 0.12
			weld(limb, sheath, CFrame.new())
			if string.find(name, "Arm") or string.find(name, "Leg") then
				local stripe = piece(folder, Vector3.new(0.04, limb.Size.Y + 0.02, 0.16), accent, Enum.Material.Neon)
				local side = if string.find(name, "Left") then -1 else 1
				weld(limb, stripe, CFrame.new(side * (limb.Size.X / 2 + 0.05), 0, 0))
			end
			if glints < 3 and (name == "UpperTorso" or name == "Torso" or string.find(name, "UpperLeg")) then
				glints += 1
				local e = Instance.new("ParticleEmitter")
				e.Name = "Glitter"
				e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				e.Rate = 6
				e.Lifetime = NumberRange.new(0.4, 0.8)
				e.Speed = NumberRange.new(0)
				e.Size = NumberSequence.new(0.22, 0)
				e.LightEmission = 1
				e.Color = ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.6))
				e.Shape = Enum.ParticleEmitterShape.Box
				e.Parent = sheath
			end
		end
	end
end

-- (Build 127) The house looks that wait on uploaded clothing, drawn in the meantime: a dinner
-- jacket (cloth over the torso and arms, satin lapels, buttons), tails (the same, with two long
-- tails behind) and a gown (a bodice and a skirt to the floor).
local UPPER = { "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "Torso", "Left Arm", "Right Arm" }
local function coat(folder: Folder, torso: BasePart, colour: Color3, accent: Color3)
	local character = torso.Parent
	if not character then
		return
	end
	for _, name in UPPER do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local sheath = piece(folder, limb.Size + Vector3.new(0.1, 0.04, 0.1), colour, Enum.Material.Fabric)
			weld(limb, sheath, CFrame.new())
		end
	end
	local front = -(torso.Size.Z / 2 + 0.07)
	-- A shirt front, the lapels either side of it in satin, and a row of buttons.
	local shirt = piece(folder, Vector3.new(0.42, torso.Size.Y * 0.8, 0.04), Color3.fromRGB(240, 236, 228), Enum.Material.SmoothPlastic)
	weld(torso, shirt, CFrame.new(0, torso.Size.Y * 0.08, front))
	for _, side in { -1, 1 } do
		local lapel = piece(folder, Vector3.new(0.22, torso.Size.Y * 0.75, 0.05), accent, Enum.Material.SmoothPlastic)
		lapel.Reflectance = 0.2
		weld(torso, lapel, CFrame.new(side * 0.3, torso.Size.Y * 0.1, front - 0.01) * CFrame.Angles(0, 0, side * math.rad(-14)))
	end
	local tie = piece(folder, Vector3.new(0.34, 0.12, 0.06), Color3.fromRGB(12, 12, 14), Enum.Material.SmoothPlastic)
	weld(torso, tie, CFrame.new(0, torso.Size.Y * 0.42, front - 0.03))
	for k = 0, 1 do
		local button = piece(folder, Vector3.new(0.1, 0.1, 0.1), accent, Enum.Material.Metal, Enum.PartType.Ball)
		weld(torso, button, CFrame.new(0, -torso.Size.Y * (0.12 + k * 0.2), front - 0.04))
	end
end

BUILD.jacket = function(folder, _, torso, colour, accent)
	coat(folder, torso, colour, accent)
end

BUILD.tails = function(folder, _, torso, colour, accent)
	coat(folder, torso, colour, accent)
	local back = torso.Size.Z / 2 + 0.07
	for _, side in { -1, 1 } do
		local tail = piece(folder, Vector3.new(0.5, 2.3, 0.06), colour, Enum.Material.Fabric)
		weld(torso, tail, CFrame.new(side * 0.28, -torso.Size.Y / 2 - 0.9, back) * CFrame.Angles(math.rad(-5), 0, side * math.rad(4)))
		local edge = piece(folder, Vector3.new(0.06, 2.3, 0.07), accent, Enum.Material.SmoothPlastic)
		weld(torso, edge, CFrame.new(side * 0.52, -torso.Size.Y / 2 - 0.9, back) * CFrame.Angles(math.rad(-5), 0, side * math.rad(4)))
	end
end

BUILD.gown = function(folder, _, torso, colour, accent)
	local character = torso.Parent
	if not character then
		return
	end
	local body = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if body and body:IsA("BasePart") then
		local bodice = piece(folder, body.Size + Vector3.new(0.08, 0.02, 0.08), colour, Enum.Material.Fabric)
		bodice.Reflectance = 0.15
		weld(body, bodice, CFrame.new())
		local sash = piece(folder, Vector3.new(body.Size.X + 0.14, 0.16, body.Size.Z + 0.14), accent, Enum.Material.Metal)
		weld(body, sash, CFrame.new(0, -body.Size.Y / 2 + 0.08, 0))
	end
	local waist = character:FindFirstChild("LowerTorso") or torso
	if not waist:IsA("BasePart") then
		return
	end
	-- The skirt: panels round the waist, flaring out to the floor.
	local panels = 12
	local length = 2.9
	for k = 0, panels - 1 do
		local a = k / panels * math.pi * 2
		local panel = piece(folder, Vector3.new(0.62, length, 0.06), colour, Enum.Material.Fabric)
		panel.Reflectance = 0.12
		weld(waist, panel, CFrame.Angles(0, a, 0) * CFrame.new(0, -length / 2 + 0.15, -0.62) * CFrame.Angles(math.rad(-13), 0, 0))
	end
	local hem = piece(folder, Vector3.new(0.08, 2.55, 2.55), accent, Enum.Material.Metal, Enum.PartType.Cylinder)
	hem.Transparency = 0.35
	weld(waist, hem, CFrame.new(0, -length + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)))
end

local function buildOutfit(p: Player)
	local w = wornOf(p)
	clearList(w.outfit)
	local character = p.Character
	if not character then
		return
	end
	-- (Build 127) Every piece worn, head to back ("WornOutfits"); an older server's one ("WornOutfit").
	local ids: { string } = {}
	local list = p:GetAttribute("WornOutfits")
	if type(list) == "string" and list ~= "" then
		ids = string.split(list, ",")
	else
		local one = p:GetAttribute("WornOutfit")
		if type(one) == "string" and one ~= "" then
			ids = { one }
		end
	end
	local head = character:FindFirstChild("Head")
	-- (R15 or R6; on any other rig, the root stands in for the torso.)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
	if not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart") then
		return
	end
	for _, id in ids do
		local item = Wardrobe.get(id)
		local drawn = item and Wardrobe.drawnOf(item)
		local make = drawn and BUILD[drawn]
		if item and make then
			local style: { [string]: any } = item.style or {}
			local folder = Instance.new("Folder")
			folder.Name = "MaisonOutfit"
			folder:SetAttribute("Piece", item.id)
			folder.Parent = character
			table.insert(w.outfit, folder)
			local colour: Color3 = if typeof(style.colour) == "Color3" then style.colour else GOLD
			local accent: Color3 = if typeof(style.accent) == "Color3" then style.accent else colour
			pcall(make, folder, head, torso, colour, accent)
		end
	end
end

-- (Build 127) Draws a set of outfit pieces on any rig (the Dressing Room's stand-in of you).
function Wearables.dress(character: Model, ids: { string })
	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
	for _, f in character:GetChildren() do
		if f.Name == "MaisonOutfit" then
			f:Destroy()
		end
	end
	if not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart") then
		return
	end
	for _, id in ids do
		local item = Wardrobe.get(id)
		local drawn = item and Wardrobe.drawnOf(item)
		local make = drawn and BUILD[drawn]
		if item and make then
			local style: { [string]: any } = item.style or {}
			local folder = Instance.new("Folder")
			folder.Name = "MaisonOutfit"
			folder:SetAttribute("Piece", item.id)
			folder.Parent = character
			local colour: Color3 = if typeof(style.colour) == "Color3" then style.colour else GOLD
			local accent: Color3 = if typeof(style.accent) == "Color3" then style.accent else colour
			pcall(make, folder, head, torso, colour, accent)
		end
	end
end

local function watch(p: Player)
	for _, a in TRAIL_ATTRS do
		p:GetAttributeChangedSignal(a):Connect(function()
			local v = p:GetAttribute(a)
			if type(v) == "string" and v ~= "" then
				latestTrail[p] = a
			end
			buildTrail(p)
		end)
	end
	p:GetAttributeChangedSignal("WornOutfit"):Connect(function()
		buildOutfit(p)
	end)
	p:GetAttributeChangedSignal("WornOutfits"):Connect(function()
		buildOutfit(p)
	end)
	p.CharacterAdded:Connect(function()
		task.wait(0.6)
		buildTrail(p)
		buildOutfit(p)
	end)
	if p.Character then
		buildTrail(p)
		buildOutfit(p)
	end
end

function Wearables.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p: Player)
		local w = worn[p]
		if w then
			clearList(w.trail)
			clearList(w.outfit)
		end
		worn[p] = nil
		latestTrail[p] = nil
	end)
end

return Wearables
