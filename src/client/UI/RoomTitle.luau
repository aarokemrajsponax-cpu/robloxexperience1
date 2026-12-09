--!strict
-- (Build 125) Stepping into a room of the house: its name in the upper third of the screen, in
-- gold capitals between two fine rules, and a line under it saying what's there. It rises in,
-- holds a few seconds and fades away. Once per room a visit, and never over a panel, a game, a
-- table, the house tour or a new guest's first steps (Main says when it's busy). Only words: the
-- room and what the house really has in it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Voice = require(ReplicatedStorage.Shared.Voice)
local Fade = require(script.Parent.Fade)
local Root = require(script.Parent.Root)

local RoomTitle = {}

RoomTitle.SECONDS = 3.4
-- Set by Main: something else has the guest's attention (a game, a table, the tour...).
RoomTitle.isBusy = function(): boolean
	return false
end

local seen: { [string]: boolean } = {}
local current: Frame? = nil

local function rule(parent: Instance, side: number): Frame
	local f = Instance.new("Frame")
	f.Name = if side < 0 then "RuleLeft" else "RuleRight"
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Brand.Colours.gold
	f.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
	f.Position = UDim2.new(0.5, side * 4, 0, 13)
	f.Size = UDim2.fromOffset(0, 1)
	f.Parent = parent
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new(if side < 0 then 1 else 0, if side < 0 then 0 else 1)
	g.Parent = f
	return f
end

-- Shows room `zone`'s title (once a visit); true if it was shown.
function RoomTitle.show(zone: string): boolean
	local entry = (Voice.RoomTitles :: { [string]: { name: string, line: string } })[zone]
	if not entry or seen[zone] or RoomTitle.isBusy() or Root.isOpen() then
		return false
	end
	seen[zone] = true
	if current then
		current:Destroy()
	end
	local box = Instance.new("Frame")
	box.Name = "RoomTitle"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0.2, 12)
	local width = math.min(560, Root.size().X - 32)
	local narrow = width < 440
	box.Size = UDim2.fromOffset(width, 104)
	box:SetAttribute("Zone", zone)
	box.Parent = Root.toasts
	current = box
	local name = Instance.new("TextLabel")
	name.Name = "RoomName"
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(0, 22)
	name.Size = UDim2.new(1, 0, 0, 34)
	name.FontFace = Brand.Fonts.display
	name.TextSize = if narrow then 26 else 30
	name.TextColor3 = Brand.Colours.brightGold
	name.Text = Caps(entry.name)
	name.Parent = box
	local ns = Instance.new("UIStroke")
	ns.Color = Color3.new(0, 0, 0)
	ns.Transparency = 0.45
	ns.Thickness = 1.5
	ns.Parent = name
	local line = Instance.new("TextLabel")
	line.Name = "RoomLine"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(0, 58)
	-- (Room for two lines: on a phone the longer ones wrap.)
	line.Size = UDim2.new(1, 0, 0, 44)
	line.FontFace = Brand.Fonts.displayItalic
	line.TextSize = if narrow then 15 else 17
	line.TextWrapped = true
	line.TextYAlignment = Enum.TextYAlignment.Top
	line.TextColor3 = Brand.Colours.bone
	line.Text = entry.line
	line.Parent = box
	local ls = Instance.new("UIStroke")
	ls.Color = Color3.new(0, 0, 0)
	ls.Transparency = 0.5
	ls.Parent = line
	local left, right = rule(box, -1), rule(box, 1)
	-- In: a soft rise and the rules drawn out from the middle; then a hold; then away.
	local still = Ease.motionScale < 0.3
	Fade.set(box, 1)
	Fade.to(box, Ease.info(if still then 0.01 else 0.5, Enum.EasingStyle.Sine), 0)
	if not still then
		Ease.play(box, Ease.info(0.6, Enum.EasingStyle.Quint), { Position = UDim2.new(0.5, 0, 0.2, 0) })
	else
		box.Position = UDim2.new(0.5, 0, 0.2, 0)
	end
	for _, r in { left, right } do
		Ease.play(r, Ease.info(if still then 0.01 else 0.8, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(110, 1) })
	end
	task.delay(RoomTitle.SECONDS, function()
		if box.Parent then
			Fade.to(box, Ease.info(if still then 0.01 else 0.7, Enum.EasingStyle.Sine), 1)
			task.delay(0.8, function()
				box:Destroy()
				if current == box then
					current = nil
				end
			end)
		end
	end)
	return true
end

-- Whether a room's title is on the screen now.
function RoomTitle.showing(): boolean
	return current ~= nil and current.Parent ~= nil
end

-- Forgets which rooms were seen (a new visit; tests).
function RoomTitle.reset()
	table.clear(seen)
	if current then
		current:Destroy()
		current = nil
	end
end

return RoomTitle
