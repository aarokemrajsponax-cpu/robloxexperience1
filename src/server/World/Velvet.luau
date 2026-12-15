--!strict
-- The Velvet Room, now the Luxe Lounge (the way into Steal a Luxe): deep green walls, smoked
-- mirrors, and a tall case clock in the corner. Its treadmills, its upgrades board and the entrance
-- itself are furnished at the grown size (World/Lobbies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout).raw -- (the house as drawn: see World/Grand)
local Kit = require(script.Parent.Kit)
local RoomShell = require(script.Parent.RoomShell)

local L = Kit.Looks
local V = Layout.Velvet
local FLOOR = Layout.FLOOR

local Velvet = {}

local GREEN = { color = Color3.fromRGB(38, 92, 68), material = Enum.Material.Fabric } -- (Build 148: a green velvet room, not a dark one)
local MIRROR = { color = Color3.fromRGB(46, 48, 52), material = Enum.Material.Glass, reflectance = 0.55, transparency = 0 }

local function mirrors(m: Model)
	-- Tall smoked mirrors in brass frames along the far (west) wall.
	for i, z in { 36, 46, 56 } do
		local cf = CFrame.lookAt(Vector3.new(V.minX + 0.35, FLOOR + 8.5, z), Vector3.new(0, FLOOR + 8.5, z))
		Kit.part(m, "MirrorFrame" .. i, Vector3.new(5.2, 9.2, 0.25), cf * CFrame.new(0, 0, 0.05), L.brass, { collide = false })
		Kit.part(m, "Mirror" .. i, Vector3.new(4.6, 8.6, 0.1), cf * CFrame.new(0, 0, -0.1), MIRROR, { collide = false })
		local sconce = Kit.part(m, "Sconce" .. i, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(0, 5.4, -0.5), L.glassWarm, { collide = false, shadow = false })
		Kit.pointLight(sconce, 0.8, 12, Color3.fromRGB(255, 200, 140))
	end
end

local function caseClock(m: Model)
	-- The tall case clock in the north-west corner. The client moves its hands and pendulum.
	local model = Kit.model(m, "CaseClock")
	model:SetAttribute("Clock", true)
	local base = CFrame.lookAt(Vector3.new(V.minX + 2.2, FLOOR, V.maxZ - 2.2), Vector3.new(V.minX + 12, FLOOR, V.maxZ - 12))
	Kit.part(model, "Plinth", Vector3.new(2.6, 1.2, 1.8), base * CFrame.new(0, 0.6, 0), L.walnut)
	Kit.part(model, "Trunk", Vector3.new(2, 6.4, 1.4), base * CFrame.new(0, 4.4, 0), L.walnut)
	Kit.part(model, "TrunkGlass", Vector3.new(1.3, 4.6, 0.05), base * CFrame.new(0, 4.2, -0.72), { color = Color3.fromRGB(30, 34, 40), material = Enum.Material.Glass, reflectance = 0.3, transparency = 0.45 }, { collide = false })
	Kit.part(model, "Hood", Vector3.new(2.6, 2.8, 1.8), base * CFrame.new(0, 9, 0), L.walnut)
	Kit.part(model, "Crown", Vector3.new(2.9, 0.5, 2), base * CFrame.new(0, 10.6, 0), L.brass)
	local face = Kit.part(model, "Face", Vector3.new(0.1, 1.9, 1.9), base * CFrame.new(0, 9, -0.92) * CFrame.Angles(0, math.rad(90), 0), { color = Color3.fromRGB(236, 228, 210), material = Enum.Material.SmoothPlastic }, { collide = false, shape = Enum.PartType.Cylinder })
	face.Name = "Face"
	Kit.part(model, "Bezel", Vector3.new(0.06, 2.1, 2.1), base * CFrame.new(0, 9, -0.89) * CFrame.Angles(0, math.rad(90), 0), L.brass, { collide = false, shape = Enum.PartType.Cylinder })
	-- Hands: pivot at the centre of the face (the client turns them)
	local centre = base * CFrame.new(0, 9, -1.0)
	local hour = Kit.part(model, "HourHand", Vector3.new(0.08, 0.5, 0.03), centre * CFrame.new(0, 0.25, 0), L.ink, { collide = false, shadow = false })
	hour:SetAttribute("Pivot", centre)
	local minute = Kit.part(model, "MinuteHand", Vector3.new(0.05, 0.8, 0.03), centre * CFrame.new(0, 0.4, -0.02), L.ink, { collide = false, shadow = false })
	minute:SetAttribute("Pivot", centre)
	local pivot = base * CFrame.new(0, 6.3, -0.4)
	local pendulum = Kit.part(model, "Pendulum", Vector3.new(0.05, 3, 0.05), pivot * CFrame.new(0, -1.5, 0), L.brass, { collide = false, shadow = false })
	pendulum:SetAttribute("Pivot", pivot)
	Kit.part(model, "Bob", Vector3.new(0.5, 0.5, 0.08), pivot * CFrame.new(0, -3, 0), L.brass, { collide = false, shadow = false, shape = Enum.PartType.Cylinder }).Name = "Bob"
end

local function sideboard(m: Model)
	local cf = CFrame.lookAt(Vector3.new(-56, FLOOR, V.maxZ - 1.4), Vector3.new(-56, FLOOR, 0))
	Kit.part(m, "Sideboard", Vector3.new(10, 3.2, 2), cf * CFrame.new(0, 1.6, 0), L.darkWood)
	Kit.part(m, "SideboardTop", Vector3.new(10.3, 0.15, 2.2), cf * CFrame.new(0, 3.27, 0), L.blackMarble)
	for i = -1, 1 do
		Kit.part(m, "Decanter", Vector3.new(0.5, 1.1, 0.5), cf * CFrame.new(i * 2.2, 3.9, 0), { color = Color3.fromRGB(120, 140, 130), material = Enum.Material.Glass, reflectance = 0.25, transparency = 0.35 }, { collide = false })
	end
	local lamp = Kit.part(m, "SideboardLamp", Vector3.new(1.2, 0.8, 1.2), cf * CFrame.new(3.8, 4.9, 0), { color = Color3.fromRGB(26, 70, 48), material = Enum.Material.Glass, reflectance = 0.2, transparency = 0.15 }, { collide = false })
	Kit.post(m, "SideboardLampStem", 1.3, 0.1, (cf * CFrame.new(3.8, 3.35, 0)).Position, L.brass, { collide = false })
	Kit.pointLight(lamp, 0.9, 12, Color3.fromRGB(255, 214, 150))
end

function Velvet.build(parent: Instance): Model
	local root = Kit.model(parent, "Velvet")
	RoomShell.build(root, {
		bounds = V,
		foyerSide = "east",
		doorZ = Layout.RoomDoors.velvet.centre.Z,
		wall = GREEN,
		floor = { color = Color3.fromRGB(84, 56, 38), material = Enum.Material.WoodPlanks },
		ceiling = { color = Color3.fromRGB(210, 204, 188), material = Enum.Material.Plaster },
		wainscot = L.darkWood,
		rail = L.brass,
		sharedSouth = true, -- the Salon's north wall
	})
	Kit.span(root, "Rug", Vector3.new(V.minX + 4, FLOOR, V.minZ + 3), Vector3.new(V.maxX - 3, FLOOR + 0.05, V.maxZ - 4), { color = Color3.fromRGB(20, 40, 30), material = Enum.Material.Carpet }, { collide = false, query = false })
	mirrors(root)
	caseClock(root)
	sideboard(root)
	local fill = Kit.part(root, "FillLight", Vector3.new(1, 1, 1), CFrame.new(-56, FLOOR + 12, 46), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
	Kit.pointLight(fill, 1.1, 60, Color3.fromRGB(255, 232, 200))
	-- (Build 109) The lounge was near black: six warm pendants in two rows (smoked glass, a brass
	-- cap, a soft light each), and a champagne cove of light round the ceiling's edge.
	local top = FLOOR + V.height
	for _, x in { V.minX + 10, (V.minX + V.maxX) / 2, V.maxX - 10 } do
		for _, z in { V.minZ + 9, V.maxZ - 9 } do
			local cap = Kit.part(root, "PendantCap", Vector3.new(1.2, 0.3, 1.2), CFrame.new(x, top - 2.4, z), L.brass, { collide = false, query = false, shadow = false })
			Kit.post(root, "PendantRod", 2.2, 0.08, Vector3.new(x, top - 2.3, z), L.brass, { collide = false, query = false })
			local shade = Kit.part(root, "Pendant", Vector3.new(1.6, 1.1, 1.6), CFrame.new(x, top - 3.1, z), { color = Color3.fromRGB(255, 214, 160), material = Enum.Material.Neon, transparency = 0.25 }, { collide = false, query = false, shadow = false, shape = Enum.PartType.Ball })
			Kit.pointLight(shade, 1.3, 24, Color3.fromRGB(255, 214, 160))
			local _ = cap
		end
	end
	local cove = { color = Color3.fromRGB(242, 214, 160), material = Enum.Material.Neon, transparency = 0.35 }
	Kit.span(root, "CoveNorth", Vector3.new(V.minX + 0.6, top - 1.1, V.maxZ - 0.9), Vector3.new(V.maxX - 0.6, top - 0.95, V.maxZ - 0.75), cove, { collide = false, query = false })
	Kit.span(root, "CoveSouth", Vector3.new(V.minX + 0.6, top - 1.1, V.minZ + 0.75), Vector3.new(V.maxX - 0.6, top - 0.95, V.minZ + 0.9), cove, { collide = false, query = false })
	Kit.span(root, "CoveWest", Vector3.new(V.minX + 0.75, top - 1.1, V.minZ + 0.6), Vector3.new(V.minX + 0.9, top - 0.95, V.maxZ - 0.6), cove, { collide = false, query = false })
	return root
end

return Velvet
