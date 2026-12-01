--!strict
-- (Build 94) How things arrive on the screen, the house's way: a panel springs up out of a slight
-- shrink (a touch past full size, then settles), a notice drops in from above, a card slides in
-- from the side; and as each lands, a band of light sweeps once across its glass. Everything here
-- is looks only, scaled by the guest's motion setting (shared/Ease.motionScale: with reduced
-- motion, no sweep and next to no movement). Nothing waits on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ease = require(ReplicatedStorage.Shared.Ease)

local Flourish = {}

local function scaleOf(f: GuiObject, name: string): UIScale
	local existing = f:FindFirstChild(name)
	if existing and existing:IsA("UIScale") then
		return existing
	end
	local s = Instance.new("UIScale")
	s.Name = name
	s.Parent = f
	return s
end

-- A band of light swept once across `f` (inside it: clipped to its edges), after `delay`.
function Flourish.sheen(f: GuiObject, delay: number?)
	-- (Not where a list lays out what's inside: the sweep would take a place in it.)
	if Ease.motionScale < 0.3 or f:FindFirstChildWhichIsA("UIGridStyleLayout") then
		return
	end
	local clip = Instance.new("Frame")
	clip.Name = "Sheen"
	clip.BackgroundTransparency = 1
	clip.Size = UDim2.fromScale(1, 1)
	clip.ClipsDescendants = true
	clip.ZIndex = 50
	clip.Active = false
	clip.Parent = f
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BackgroundColor3 = Color3.fromRGB(255, 246, 222)
	band.BackgroundTransparency = 0
	band.BorderSizePixel = 0
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Size = UDim2.new(0, 70, 2.2, 0)
	band.Position = UDim2.new(0, -80, 0.5, 0)
	band.Rotation = 20
	band.ZIndex = 50
	band.Parent = clip
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.84),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = band
	local t = Ease.play(band, Ease.scaled(TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, delay or 0.12)), { Position = UDim2.new(1, 80, 0.5, 0) })
	t.Completed:Once(function()
		clip:Destroy()
	end)
	-- (Gone in any case, whatever happened to the tween.)
	task.delay(1.4 + (delay or 0.12), function()
		if clip.Parent then
			clip:Destroy()
		end
	end)
end

-- A panel springing up: from a little smaller and lower, a touch past full size, settling.
function Flourish.pop(f: GuiObject, from: number?)
	local s = scaleOf(f, "OpenScale")
	s.Scale = from or 0.86
	Ease.play(s, Ease.scaled(TweenInfo.new(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out)), { Scale = 1 })
end

-- A notice or card coming in from `offset` (pixels) to where it is now, springing a little.
function Flourish.slideIn(f: GuiObject, offset: Vector2)
	local at = f.Position
	f.Position = at + UDim2.fromOffset(offset.X, offset.Y)
	Ease.play(f, Ease.scaled(TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)), { Position = at })
	local s = scaleOf(f, "ArriveScale")
	s.Scale = 0.94
	Ease.play(s, Ease.scaled(TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)), { Scale = 1 })
end

-- (Build 110) What a panel holds arrives in a quick cascade: each card of its grid springs up from
-- a little smaller, one after another (35 ms apart, the first two dozen), and every card answers
-- the pointer: it lifts a touch, its edge brightens to champagne and a band of light crosses it.
-- Only cards laid out by a grid (a list would reflow as they grew), and never one that already
-- has a scale of its own (a key's press). Nothing at all with reduced motion.
local function liftScale(f: GuiObject): UIScale?
	for _, c in f:GetChildren() do
		if c:IsA("UIScale") and c.Name ~= "Lift" then
			return nil
		end
	end
	return scaleOf(f, "Lift")
end

local function gridOf(root: Instance): GuiObject?
	local best: GuiObject? = nil
	local most = 1
	for _, d in root:GetDescendants() do
		local box = d.Parent
		if d:IsA("UIGridLayout") and box and box:IsA("GuiObject") then
			local n = 0
			for _, c in box:GetChildren() do
				if c:IsA("GuiObject") and c.Visible then
					n += 1
				end
			end
			if n > most then
				best, most = box, n
			end
		end
	end
	return best
end

function Flourish.lift(card: GuiObject)
	if card:GetAttribute("Lifts") then
		return
	end
	local s = liftScale(card)
	if not s then
		return
	end
	card:SetAttribute("Lifts", true)
	local edge = card:FindFirstChildOfClass("UIStroke")
	local rest = if edge then edge.Transparency else 0
	local restColour = if edge then edge.Color else Color3.new()
	card.MouseEnter:Connect(function()
		if Ease.motionScale < 0.3 then
			return
		end
		Ease.play(s, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.035 })
		if edge then
			Ease.play(edge, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Transparency = math.max(0, rest - 0.35), Color = Color3.fromRGB(242, 226, 184) })
		end
		if not card:FindFirstChild("Sheen") then
			Flourish.sheen(card, 0)
		end
	end)
	card.MouseLeave:Connect(function()
		Ease.play(s, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 })
		if edge then
			Ease.play(edge, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Transparency = rest, Color = restColour })
		end
	end)
end

function Flourish.cascade(root: Instance)
	local box = gridOf(root)
	if not box then
		return
	end
	local cells: { GuiObject } = {}
	for _, c in box:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			table.insert(cells, c)
		end
	end
	table.sort(cells, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i, c in cells do
		Flourish.lift(c)
		if i <= 24 and Ease.motionScale >= 0.3 then
			local s = c:FindFirstChild("Lift")
			if s and s:IsA("UIScale") then
				s.Scale = 0.88
				Ease.play(s, Ease.scaled(TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * 0.035)), { Scale = 1 })
			end
		end
	end
end

-- (Build 110) A row in a list (where a scale would push the rows below about): under the pointer
-- its edge brightens to champagne and a band of light crosses it; back when the pointer leaves.
function Flourish.glint(card: GuiObject)
	if card:GetAttribute("Glints") then
		return
	end
	card:SetAttribute("Glints", true)
	card.MouseEnter:Connect(function()
		if Ease.motionScale < 0.3 then
			return
		end
		local edge = card:FindFirstChildOfClass("UIStroke")
		if edge then
			if edge:GetAttribute("RestT") == nil then
				edge:SetAttribute("RestT", edge.Transparency)
				edge:SetAttribute("RestC", edge.Color)
			end
			local rest = edge:GetAttribute("RestT") :: number
			Ease.play(edge, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Transparency = math.max(0, rest - 0.35), Color = Color3.fromRGB(242, 226, 184) })
		end
		if not card:FindFirstChild("Sheen") then
			Flourish.sheen(card, 0)
		end
	end)
	card.MouseLeave:Connect(function()
		local edge = card:FindFirstChildOfClass("UIStroke")
		if edge and edge:GetAttribute("RestT") ~= nil then
			Ease.play(edge, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Transparency = edge:GetAttribute("RestT") :: number, Color = edge:GetAttribute("RestC") :: Color3 })
		end
	end)
end

return Flourish
