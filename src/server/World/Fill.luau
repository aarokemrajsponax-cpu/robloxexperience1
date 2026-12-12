--!strict
-- (Build 135) Soft fill light for the house's big rooms.
--
-- The rooms grew twice over (World/Grand) and kept their lamps: a sconce or a table light reaches
-- twelve to sixteen studs, so in a room ninety studs across most of the floor and walls fell into
-- near black (rendered views of every room showed it). Each room now has a few broad, warm,
-- shadowless lights high under its ceiling, spaced over its floor: enough that the room reads,
-- its lamps still the brightest things in it. They cast no shadows (shadowed lamps make the house
-- stutter), each sits in its own small kept model (the lamps arrive with the house: Build.persistLamps),
-- and each is a HouseLamp, so the season tints it like the rest.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout) -- (the grown house: this runs after World/Grand)

local Fill = {}

export type Room = { name: string, minX: number, maxX: number, minZ: number, maxZ: number, floorY: number, height: number, brightness: number?, most: number? }

Fill.COLOUR = Color3.fromRGB(255, 208, 162)
Fill.BRIGHTNESS = 1
Fill.RANGE = 60 -- (Roblox's longest)
Fill.SPACING = 60 -- studs between fill lights, at most
-- In any one room (the house keeps under its light budget: tests/smoke). Two broad lights light a
-- room ninety studs across from under its ceiling.
Fill.MOST = 2

-- The rooms that get it, from the grown Layout (the Terrace is under the sky, and the Suite and the
-- Grand Ballroom light themselves).
function Fill.rooms(): { Room }
	local L = Layout :: any
	local F = L.FLOOR
	local list: { Room } = {}
	local function add(name: string, r: any, floorY: number, brightness: number?, most: number?)
		if type(r) ~= "table" or type(r.minX) ~= "number" or type(r.height) ~= "number" then
			return
		end
		table.insert(list, { name = name, minX = r.minX, maxX = r.maxX, minZ = r.minZ, maxZ = r.maxZ, floorY = floorY, height = r.height, brightness = brightness, most = most })
	end
	add("Foyer", L.Foyer, F, 1.1, 4)
	add("Salon", L.Salon, F)
	add("Velvet", L.Velvet, F)
	add("Obsidian", L.Obsidian, F)
	add("Midnight", L.Midnight, F)
	add("Boutique", L.Boutique, F, 0.6)
	add("Vault", L.Vault, F, 0.6)
	add("Club", L.Club, L.CLUB)
	add("Library", L.Library, L.CLUB, 0.75)
	return list
end

-- Where a room's fill lights go: a grid over its floor no wider than SPACING apart (fewer along
-- its short side first), MOST at most, seven tenths of the way up (under the ceiling and its
-- chandeliers, over everyone's head).
function Fill.spots(r: Room): { Vector3 }
	local w, d = r.maxX - r.minX, r.maxZ - r.minZ
	local nx = math.max(1, math.ceil(w / Fill.SPACING))
	local nz = math.max(1, math.ceil(d / Fill.SPACING))
	local most = r.most or Fill.MOST
	while nx * nz > most do
		if w / nx <= d / nz and nx > 1 then
			nx -= 1
		elseif nz > 1 then
			nz -= 1
		else
			nx -= 1
		end
	end
	local y = r.floorY + r.height * 0.7
	local out: { Vector3 } = {}
	for i = 1, nx do
		for k = 1, nz do
			table.insert(out, Vector3.new(r.minX + w * (i - 0.5) / nx, y, r.minZ + d * (k - 0.5) / nz))
		end
	end
	return out
end

function Fill.build(root: Instance): number
	local folder = Instance.new("Folder")
	folder.Name = "RoomFill"
	folder.Parent = root
	local made = 0
	for _, r in Fill.rooms() do
		for n, at in Fill.spots(r) do
			local m = Instance.new("Model")
			m.Name = r.name .. "Fill" .. n
			pcall(function()
				m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			end)
			local p = Instance.new("Part")
			p.Name = "FillLight"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 1
			p.Size = Vector3.new(0.4, 0.4, 0.4)
			p.CFrame = CFrame.new(at)
			p.Parent = m
			local light = Instance.new("PointLight")
			light.Brightness = r.brightness or Fill.BRIGHTNESS
			light.Range = Fill.RANGE
			light.Color = Fill.COLOUR
			light.Shadows = false
			light.Parent = p
			CollectionService:AddTag(light, "HouseLamp")
			light:SetAttribute("BaseColor", light.Color)
			light:SetAttribute("BaseBrightness", light.Brightness)
			light:SetAttribute("Fill", true)
			m.Parent = folder
			made += 1
		end
	end
	return made
end

return Fill
