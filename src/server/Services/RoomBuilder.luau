--!strict
-- Builds the Phase 0 room from Shared/Room: plain grey blocks, and nothing by hand in Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Room = require(ReplicatedStorage.Shared.Room)

local RoomBuilder = {}

local function grey(v: number): Color3
	return Color3.fromRGB(v, v, v + 4)
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, shade: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = grey(shade)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function RoomBuilder.build(): Folder
	-- (A new Studio place comes with a baseplate and a spawn of its own: out of the way.)
	for _, name in { "Baseplate", "SpawnLocation" } do
		local extra = Workspace:FindFirstChild(name)
		if extra then
			extra:Destroy()
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "Room"
	local S, H = Room.SIZE, Room.WALL
	block(folder, "Floor", Vector3.new(S + 4, 4, S + 4), CFrame.new(0, -2, 0), 122)
	for k = -1, 1, 2 do
		block(folder, "Wall", Vector3.new(S + 4, H, 2), CFrame.new(0, H / 2, k * (S / 2 + 1)), 92)
		block(folder, "Wall", Vector3.new(2, H, S), CFrame.new(k * (S / 2 + 1), H / 2, 0), 86)
	end
	-- (Faint lines on the floor, so a moving fighter reads as moving.)
	for v = -S / 2 + 20, S / 2 - 20, 20 do
		for _, size in { Vector3.new(0.3, 0.05, S), Vector3.new(S, 0.05, 0.3) } do
			local along = size.Z > size.X
			local line = block(folder, "Line", size, CFrame.new(if along then v else 0, 0.01, if along then 0 else v), 134)
			line.CanCollide = false
			line.CanQuery = false
		end
	end
	for _, b in Room.Blocks do
		block(folder, b.kind, Vector3.new(b.w, b.h, b.d), CFrame.new(b.x, b.h / 2, b.z), if b.kind == "deck" then 150 elseif b.kind == "low" then 168 else 104)
	end
	-- Ramps: a tilted slab whose top runs from the floor to the deck, filled in underneath.
	for _, r in Room.Ramps do
		local along = if r.up == "+x" or r.up == "-x" then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
		local way = if r.up == "+x" or r.up == "+z" then along else -along
		local long = if along.X ~= 0 then r.w else r.d
		local wide = if along.X ~= 0 then r.d else r.w
		local foot = Vector3.new(r.x, 0, r.z) - way * (long / 2)
		local top = Vector3.new(r.x, r.h, r.z) + way * (long / 2)
		local slope = (top - foot).Unit
		local side = slope:Cross(Vector3.new(0, 1, 0)).Unit
		local up = side:Cross(slope).Unit
		local middle = (foot + top) / 2 - up * 0.5
		block(folder, "Ramp", Vector3.new(wide, 1, (top - foot).Magnitude), CFrame.fromMatrix(middle, side, up, -slope), 160)
		local steps = 5
		for k = 1, steps - 1 do
			local h = r.h * k / steps - 0.4
			local at = Vector3.new(r.x, h / 2, r.z) + way * (long * ((k + 0.5) / steps - 0.5))
			local size = if along.X ~= 0 then Vector3.new(long / steps, h, wide) else Vector3.new(wide, h, long / steps)
			block(folder, "RampFill", size, CFrame.new(at), 146)
		end
	end
	for _, at in Room.Arrivals do
		local pad = block(folder, "Arrival", Vector3.new(0.2, 8, 8), CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), 176)
		pad.Shape = Enum.PartType.Cylinder
		pad.CanCollide = false
	end

	-- The balcony: where players appear, and watch from while a round is on.
	local b = Room.Balcony
	block(folder, "Balcony", Vector3.new(b.w, 2, b.d), CFrame.new(b.x, b.y - 1, b.z), 130)
	block(folder, "BalconyBack", Vector3.new(b.w, 12, 1), CFrame.new(b.x, b.y + 6, b.z + b.d / 2), 96)
	for k = -1, 1, 2 do
		block(folder, "BalconySide", Vector3.new(1, 12, b.d), CFrame.new(b.x + k * b.w / 2, b.y + 6, b.z), 96)
	end
	local glass = block(folder, "BalconyGlass", Vector3.new(b.w, 12, 0.5), CFrame.new(b.x, b.y + 6, b.z - b.d / 2 + 0.5), 230)
	glass.Transparency = 0.85
	local spawn_ = Instance.new("SpawnLocation")
	spawn_.Name = "BalconySpawn"
	spawn_.Anchored = true
	spawn_.Neutral = true
	spawn_.Size = Vector3.new(b.w - 20, 0.4, 8)
	spawn_.CFrame = CFrame.new(b.x, b.y + 0.2, b.z + 2)
	spawn_.Color = grey(150)
	spawn_.Material = Enum.Material.SmoothPlastic
	spawn_.TopSurface = Enum.SurfaceType.Smooth
	spawn_.Duration = 0
	spawn_.Parent = folder

	folder.Parent = Workspace
	return folder
end

return RoomBuilder
