--!strict
-- The cocoons in a round. The server keeps an invisible carrier for each: standing on the floor
-- while it's free, riding above its holder's head while it's held. Each screen draws the cocoon
-- itself on the carrier (client/Views/CocoonView), and reads the rest from its attributes.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Things = {}
local HIGH = 5 -- a cocoon's height

local folder = Kit.place("Cocoons")
folder.Parent = Workspace

function Things.create(id: number, rarity: string, at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Cocoon" .. id
	p.Size = Vector3.new(3, HIGH, 3)
	p.Transparency = 1
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Anchored = true
	p.CFrame = CFrame.new(at + Vector3.new(0, HIGH / 2 + 0.7, 0))
	p:SetAttribute("Id", id)
	p:SetAttribute("Rarity", rarity)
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
	p.CFrame = CFrame.new(at + Vector3.new(0, HIGH / 2 + 0.7, 0))
end

function Things.carry(p: BasePart, model: Model)
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not root or not root:IsA("BasePart") then
		return
	end
	unweld(p)
	local top = if head and head:IsA("BasePart") then head.CFrame.Position.Y - root.CFrame.Position.Y + head.Size.Y / 2 else 2.2
	local offset = CFrame.new(0, top + HIGH / 2 + 0.6, 0)
	p.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Name = "Carry"
	weld.Part0 = root
	weld.Part1 = p
	weld.C0 = offset
	-- (Let go of first: joined while it's still held in place, it would hold whoever's carrying it too.)
	p.Anchored = false
	weld.Parent = p
end

function Things.clear()
	folder:ClearAllChildren()
end

-- A rarity, by the chances in Config. `least`: nothing plainer than this (by order). `prize`: the one
-- there is in every round, which has odds of its own.
function Things.roll(random: Random, least: number?, prize: boolean?): string
	local from = least or 0
	local function chance(name: string): number
		local r = Config.Rarities[name]
		return if r.order < from then 0 elseif prize then r.prize or 0 else r.chance
	end
	local total = 0
	for name in Config.Rarities do
		total += chance(name)
	end
	local at = random:NextNumber() * total
	local names: { string } = {}
	for name, r in Config.Rarities do
		if r.order >= from and chance(name) > 0 then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		return Config.Rarities[a].order < Config.Rarities[b].order
	end)
	for _, name in names do
		at -= chance(name)
		if at < 0 then
			return name
		end
	end
	return names[1]
end

return Things
