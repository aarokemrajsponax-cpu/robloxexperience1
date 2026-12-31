--!strict
-- What floats over everyone and everything in a round: a fighter's name and health, a holder's grip
-- (in the colour of what they're holding), and the rarity of any cocoon that's free to take.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)
local THIEF = Color3.fromRGB(255, 120, 104)

local Plates = {}

type Plate = { gui: BillboardGui, name: TextLabel, star: Frame, count: TextLabel, health: Frame, grip: Frame, gripBack: Frame, shown: number, at: Vector3 }
type Tag = { gui: BillboardGui, name: TextLabel, glow: Highlight }
local plates: { [Model]: Plate } = {}
local tags: { [BasePart]: Tag } = {}

local function bar(parent: Instance, name: string, y: number, high: number): (Frame, Frame)
	local back = Look.box(parent, name, UDim2.fromOffset(76, high), UDim2.new(0.5, -38, 0, y), Look.INK, 0.15)
	Look.round(back, high)
	Look.edge(back, Look.INK, 2)
	local fill = Look.box(back, "Fill", UDim2.fromScale(1, 1), nil, Look.WHITE)
	Look.round(fill, high)
	return back, fill
end

local function plateFor(model: Model, root: BasePart): Plate
	local known = plates[model]
	if known and known.gui.Parent then
		return known
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Plate"
	gui.Size = UDim2.fromOffset(150, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.LightInfluence = 0
	gui.MaxDistance = 130
	gui.Adornee = root
	gui.Parent = root
	local name = Look.text(gui, "Name", 16, true)
	Look.outline(name, 2)
	-- (How many stars they have, in a gold coin beside it.)
	local star = Look.box(gui, "Star", UDim2.fromOffset(20, 20), nil, Look.GOLD)
	star.AnchorPoint = Vector2.new(1, 0)
	star.Visible = false
	Look.round(star, -1)
	Look.edge(star, Look.INK, 2)
	local count = Look.text(star, "Count", 14, true, Look.INK)
	count.Size = UDim2.fromScale(1, 1)
	local _, health = bar(gui, "Health", 22, 8)
	local gripBack, grip = bar(gui, "Grip", 33, 6)
	local p: Plate = { gui = gui, name = name, star = star, count = count, health = health, grip = grip, gripBack = gripBack, shown = 1, at = root.CFrame.Position }
	plates[model] = p
	return p
end

local function tagFor(part: BasePart, rarity: string): Tag
	local known = tags[part]
	if known then
		return known
	end
	local colour = Look.rarity(rarity)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(160, 28)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	gui.AlwaysOnTop = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local name = Look.text(gui, "Name", 18, true, colour)
	name.Size = UDim2.fromScale(1, 1)
	name.Text = rarity
	Look.outline(name, 2.5)
	local glow = Instance.new("Highlight")
	glow.Name = "Glow"
	glow.FillColor = colour
	glow.FillTransparency = 1
	glow.OutlineColor = Palette.shade(colour, 0.4)
	glow.OutlineTransparency = 0
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = part
	local t: Tag = { gui = gui, name = name, glow = glow }
	tags[part] = t
	return t
end

-- Everyone fighting where this player is: in the arena, or in Vespera's Domain.
function Plates.fighters(): { Model }
	local out: { Model } = {}
	local here = Players.LocalPlayer:GetAttribute("Place")
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if c and c:GetAttribute("Fighter") and p:GetAttribute("Place") == here then
			table.insert(out, c)
		end
	end
	local bots = Workspace:FindFirstChild("ComputerPlayers")
	for _, m in if bots and here ~= "domain" then bots:GetChildren() else {} do
		if m:IsA("Model") then
			table.insert(out, m)
		end
	end
	return out
end

-- Back at home: nobody has a name and a health bar over them, and nothing shines through the walls.
function Plates.away()
	for model, p in plates do
		p.gui:Destroy()
		plates[model] = nil
	end
	for part, t in tags do
		-- (The cocoon's gone, and its tag with it: they're made afresh for the next round's.)
		if part.Parent and t.gui.Parent then
			t.gui.Enabled, t.glow.Enabled = false, false
		else
			tags[part] = nil
		end
	end
	Plates.thief = nil
end

-- Whoever has just taken this player's cocoon: marked like that however long is left.
Plates.thief = nil :: string?
-- Told where somebody last was, when they've gone altogether.
Plates.gone = nil :: ((at: Vector3) -> ())?

local last = 0
-- `me`: this player's fighter id. `near`: a cocoon they could pick up. `final`: the last ten
-- seconds, when every holder is marked through walls.
function Plates.update(me: string, near: BasePart?, final: boolean, names: (Model) -> string, drawn: (Instance) -> Model?)
	-- (A bar goes down as fast on a slow phone as on a quick one.)
	local now = os.clock()
	local ease = 1 - 0.7 ^ (math.clamp(now - last, 0, 0.1) * 60)
	last = now
	local folder = Workspace:FindFirstChild("Cocoons")
	local cocoons: { [number]: BasePart } = {}
	for part in tags do
		if part.Parent ~= folder then
			tags[part] = nil
		end
	end
	for _, part in if folder then folder:GetChildren() else {} do
		if part:IsA("BasePart") then
			local id = part:GetAttribute("Id")
			if type(id) == "number" then
				cocoons[id] = part
			end
			local tag = tagFor(part, tostring(part:GetAttribute("Rarity")))
			local held = part:GetAttribute("State") == "held"
			tag.gui.Enabled = not held
			-- (The carrier itself is invisible, and so would its glow be. What's drawn can be a moment behind it.)
			local body = drawn(part)
			if body then
				tag.glow.Adornee = body
			end
			local marked = held and (final or (Plates.thief ~= nil and part:GetAttribute("Holder") == Plates.thief))
			tag.glow.Enabled = body ~= nil and (part == near or marked)
			tag.glow.FillTransparency = if marked then 0.7 else 1
			tag.glow.DepthMode = if marked then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
		end
	end
	for model in plates do
		if not model.Parent or model:GetAttribute("Fighter") == nil then
			local old = plates[model]
			old.gui:Destroy()
			plates[model] = nil
			if not model.Parent and Plates.gone then
				Plates.gone(old.at)
			end
		end
	end
	for _, model in Plates.fighters() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local plate = plateFor(model, root)
			plate.at = root.CFrame.Position
			local mine = model:GetAttribute("Fighter") == me
			local out = model:GetAttribute("Out") == true
			-- (Your own is on your screen already; and a decoy is no use with your name over your head.)
			local hidden = model:GetAttribute("Decoy") ~= nil and not final
			plate.gui.Enabled = not mine and not out and not hidden
			plate.name.Text = names(model)
			plate.name.TextColor3 = if Plates.thief ~= nil and model:GetAttribute("Fighter") == Plates.thief then THIEF else Look.WHITE
			local owner = Players:GetPlayerFromCharacter(model)
			local stars = if owner then owner:GetAttribute("Stars") else nil
			plate.star.Visible = type(stars) == "number"
			if type(stars) == "number" then
				plate.count.Text = tostring(stars)
				plate.star.Position = UDim2.new(0.5, -math.min(75, #plate.name.Text * 4.4) - 4, 0, 1)
			end
			local health = model:GetAttribute("Health")
			local h = if type(health) == "number" then math.clamp(health / 100, 0, 1) else 1
			plate.shown += (h - plate.shown) * ease
			plate.health.Size = UDim2.fromScale(plate.shown, 1)
			plate.health.BackgroundColor3 = if h > 0.5 then Palette.Lime elseif h > 0.25 then Palette.Yellow else Palette.Red
			local id = model:GetAttribute("Holding")
			local cocoon = if type(id) == "number" then cocoons[id] else nil
			plate.gripBack.Visible = cocoon ~= nil
			plate.gui.StudsOffsetWorldSpace = Vector3.new(0, if cocoon then 9.6 else 4, 0)
			if cocoon then
				local grip = cocoon:GetAttribute("Grip")
				plate.grip.Size = UDim2.fromScale(if type(grip) == "number" then math.clamp(grip / 100, 0, 1) else 1, 1)
				plate.grip.BackgroundColor3 = Look.rarity(tostring(cocoon:GetAttribute("Rarity")))
			end
		end
	end
end

return Plates
