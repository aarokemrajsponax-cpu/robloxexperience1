--!strict
-- What floats over each object: its rarity while it's free, and who has it and how much grip they
-- have left while it's held. Seen through walls, so nobody has to hunt for the fight.

local Workspace = game:GetService("Workspace")
local Look = require(script.Parent.Look)

local Labels = {}

local made: { [BasePart]: { gui: BillboardGui, name: TextLabel, bar: Frame, fill: Frame, glow: Highlight } } = {}

local function make(part: BasePart)
	local rarity = part:GetAttribute("Rarity")
	local colour = Look.rarity(if type(rarity) == "string" then rarity else "")
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(130, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local name = Look.text(gui, "Name", 15, true)
	name.Size = UDim2.new(1, 0, 0, 20)
	name.TextColor3 = colour
	Look.outline(name)
	local bar = Look.panel(gui, "Bar", 0.2)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 22)
	bar.Size = UDim2.fromOffset(74, 7)
	Look.round(bar, 3)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = colour
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Look.round(fill, 3)
	local glow = Instance.new("Highlight")
	glow.Name = "Glow"
	glow.FillColor = colour
	glow.FillTransparency = 0.55
	glow.OutlineColor = colour
	glow.OutlineTransparency = 0
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = part
	glow.Parent = part
	made[part] = { gui = gui, name = name, bar = bar, fill = fill, glow = glow }
end

-- `me`: this player's fighter id. `near`: the object they could pick up. `marked`: the last ten
-- seconds, when every holder is marked.
function Labels.update(me: string, near: BasePart?, marked: boolean)
	local folder = Workspace:FindFirstChild("Objects")
	if not folder then
		return
	end
	for part in made do
		if part.Parent ~= folder then
			made[part] = nil
		end
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			if not made[part] then
				make(part)
			end
			local label = made[part]
			local holder = part:GetAttribute("Holder")
			local held = part:GetAttribute("State") == "held"
			local mine = holder == me
			label.gui.Enabled = not mine -- (your own is on your screen already)
			label.name.Text = if held then tostring(part:GetAttribute("HolderName") or "") else tostring(part:GetAttribute("Rarity"))
			label.bar.Visible = held
			local grip = part:GetAttribute("Grip")
			label.fill.Size = UDim2.fromScale(if type(grip) == "number" then math.clamp(grip / 100, 0, 1) else 1, 1)
			label.glow.FillTransparency = if part == near then 0.15 else 0.55
			label.glow.DepthMode = if marked and held then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
		end
	end
end

return Labels
