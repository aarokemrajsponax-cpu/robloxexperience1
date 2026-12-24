--!strict
-- The objects themselves: plain shapes until there's a theme. Loose, one stands on the floor; held,
-- it rides above its holder's head where everyone can see it. What each screen shows about an
-- object it reads from the attributes here.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Things = {}
local SIZE = 3

local folder = Instance.new("Folder")
folder.Name = "Objects"
folder.Parent = Workspace

local SHAPES = { Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block, Enum.PartType.Ball }

function Things.create(id: number, rarity: string, at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Object" .. id
	p.Shape = SHAPES[(id - 1) % #SHAPES + 1]
	p.Size = Vector3.new(SIZE, SIZE, SIZE)
	p.Color = Color3.fromRGB(214, 214, 220)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Anchored = true
	p.CFrame = CFrame.new(at + Vector3.new(0, SIZE / 2, 0))
	p:SetAttribute("Id", id)
	p:SetAttribute("Rarity", rarity)
	p:SetAttribute("Order", Config.Rarities[rarity].order)
	p:SetAttribute("State", "untouched")
	p.Parent = folder
	return p
end

local function unweld(p: BasePart)
	local weld = p:FindFirstChild("Carry")
	if weld then
		weld:Destroy()
	end
end

function Things.lay(p: BasePart, at: Vector3)
	unweld(p)
	p.Anchored = true
	p.CFrame = CFrame.new(at + Vector3.new(0, SIZE / 2, 0))
end

function Things.carry(p: BasePart, model: Model)
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not root or not root:IsA("BasePart") then
		return
	end
	unweld(p)
	local top = if head and head:IsA("BasePart") then head.CFrame.Position.Y - root.CFrame.Position.Y + head.Size.Y / 2 else 2.2
	local offset = CFrame.new(0, top + SIZE / 2 + 0.5, 0)
	p.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Name = "Carry"
	weld.Part0 = root
	weld.Part1 = p
	weld.C0 = offset
	weld.Parent = p
	p.Anchored = false
end

function Things.clear()
	folder:ClearAllChildren()
end

-- A rarity, by the chances in Config.
function Things.roll(random: Random): string
	local total = 0
	for _, r in Config.Rarities do
		total += r.chance
	end
	local at = random:NextNumber() * total
	local names: { string } = {}
	for name in Config.Rarities do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return Config.Rarities[a].order < Config.Rarities[b].order
	end)
	for _, name in names do
		at -= Config.Rarities[name].chance
		if at < 0 then
			return name
		end
	end
	return names[1]
end

return Things
