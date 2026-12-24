--!strict
-- The screen: a clock, one line saying what to do, who has each object, your grip while you hold
-- one, and who won. It only draws what it's given (Main works out the rest), so it can be drawn
-- and checked without a game running.

local Look = require(script.Parent.Look)

local Hud = {}

export type Slot = { id: number, rarity: string, state: string, holder: string?, mine: boolean }
export type Win = { rarity: string, name: string?, mine: boolean }
export type View = {
	phase: string,
	left: number, -- seconds until the phase ends
	playing: boolean, -- in this round, rather than watching it
	objects: { Slot },
	holding: { rarity: string, grip: number, settled: number }?, -- grip 0 to 100; settled: % tighter
	near: string?, -- the rarity of an object close enough to pick up
	shoveIn: number, -- seconds until a shove is ready
	results: { Win }?,
}

local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local touch, small = false, false
local lastSecond = -1

-- Set by Main: a button on the screen was pressed or let go.
Hud.onButton = function(_name: string, _down: boolean) end

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function chip(parent: Instance, k: number): Frame
	local f = Look.panel(parent, "Object" .. k)
	f.LayoutOrder = k
	f.Size = UDim2.fromOffset(if small then 102 else 126, if small then 24 else 30)
	Look.round(f, 8)
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, 8, 0.5, 0)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BorderSizePixel = 0
	dot.Parent = f
	Look.round(dot, 5)
	local who = Look.text(f, "Who", if small then 11 else 13, true)
	who.Position = UDim2.new(0, 24, 0, 0)
	who.Size = UDim2.new(1, -30, 1, 0)
	who.TextXAlignment = Enum.TextXAlignment.Left
	return f
end

local function button(parent: Instance, name: string, right: number, bottom: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, -right, 1, -bottom)
	b.Size = UDim2.fromOffset(72, 72)
	b.BackgroundColor3 = Look.INK
	b.BackgroundTransparency = 0.35
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.FontFace = Look.font(true)
	b.TextSize = 15
	b.TextColor3 = Look.WHITE
	b.Text = name
	b.Parent = parent
	Look.round(b, 36)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Look.WHITE
	s.Transparency = 0.5
	s.Thickness = 1.5
	s.Parent = b
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Hud.onButton(name, true)
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Hud.onButton(name, false)
		end
	end)
	return b
end

-- One key and what it does, along the foot of a computer's screen.
local function hint(parent: Instance, k: number, key: string, does: string): Frame
	local f = Look.panel(parent, "Hint" .. k, 0.4)
	f.LayoutOrder = k
	f.Size = UDim2.fromOffset(136, 30)
	Look.round(f, 8)
	local pressed = Look.text(f, "Key", 13, true)
	pressed.Position = UDim2.fromOffset(12, 0)
	pressed.Size = UDim2.new(1, -24, 1, 0)
	pressed.TextXAlignment = Enum.TextXAlignment.Left
	pressed.Text = key
	local what = Look.text(f, "Does", 13, false)
	what.Position = UDim2.fromOffset(12, 0)
	what.Size = UDim2.new(1, -24, 1, 0)
	what.TextXAlignment = Enum.TextXAlignment.Right
	what.TextColor3 = Look.SOFT
	what.Text = does
	return f
end

function Hud.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	touch = isTouch
	small = math.min(screen.X, screen.Y) < 500
	local g = Instance.new("ScreenGui")
	g.Name = "Fight"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = false
	g.DisplayOrder = 5
	g.Parent = parent
	gui = g

	-- The clock, the line and the objects, top middle.
	local top = Instance.new("Frame")
	top.Name = "Top"
	top.BackgroundTransparency = 1
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, if small then 2 else 10)
	top.Size = UDim2.new(1, -20, 0, 130)
	top.Parent = g
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, if small then 3 else 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = top
	local face = Look.panel(top, "Clock")
	face.LayoutOrder = 1
	face.Size = UDim2.fromOffset(if small then 84 else 112, if small then 32 else 44)
	Look.round(face, 12)
	parts.clock = Look.text(face, "Time", if small then 22 else 30, true)
	parts.clock.Size = UDim2.fromScale(1, 1)
	parts.line = Look.text(top, "Line", if small then 15 else 19, true)
	parts.line.LayoutOrder = 2
	Look.outline(parts.line)
	local row = Instance.new("Frame")
	row.Name = "Objects"
	row.LayoutOrder = 3
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, if small then 24 else 30)
	row.Parent = top
	local across = Instance.new("UIListLayout")
	across.FillDirection = Enum.FillDirection.Horizontal
	across.HorizontalAlignment = Enum.HorizontalAlignment.Center
	across.Padding = UDim.new(0, if small then 4 else 6)
	across.SortOrder = Enum.SortOrder.LayoutOrder
	across.Parent = row
	parts.row = row
	parts.chips = {}

	-- The last ten seconds, large.
	local big = Look.text(g, "Final", if small then 64 else 96, true)
	big.AnchorPoint = Vector2.new(0.5, 0)
	big.Position = UDim2.new(0.5, 0, 0, if small then 92 else 142)
	big.Size = UDim2.fromOffset(200, if small then 70 else 104)
	big.Visible = false
	Look.outline(big, 3)
	parts.final = big

	-- Your grip, bottom middle.
	local hold = Look.panel(g, "Holding")
	hold.AnchorPoint = Vector2.new(0.5, 1)
	hold.Position = UDim2.new(0.5, 0, 1, if small then -12 else -62)
	hold.Size = UDim2.fromOffset(if small then 230 else 300, if small then 46 else 56)
	hold.Visible = false
	Look.round(hold, 12)
	parts.hold = hold
	parts.holdName = Look.text(hold, "Name", if small then 13 else 15, true)
	parts.holdName.Position = UDim2.new(0, 14, 0, if small then 5 else 8)
	parts.holdName.Size = UDim2.new(1, -28, 0, 18)
	parts.holdName.TextXAlignment = Enum.TextXAlignment.Left
	parts.gripWord = Look.text(hold, "Grip", if small then 11 else 13, false)
	parts.gripWord.Position = UDim2.new(0, 14, 0, if small then 5 else 8)
	parts.gripWord.Size = UDim2.new(1, -28, 0, 18)
	parts.gripWord.TextXAlignment = Enum.TextXAlignment.Right
	parts.gripWord.TextColor3 = Look.SOFT
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.new(0, 14, 1, if small then -18 else -22)
	bar.Size = UDim2.new(1, -28, 0, 10)
	bar.BackgroundColor3 = Color3.fromRGB(70, 73, 82)
	bar.BorderSizePixel = 0
	bar.Parent = hold
	Look.round(bar, 5)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Look.GOOD
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Look.round(fill, 5)
	parts.fill = fill

	-- The buttons: on the screen for a phone or tablet, as key hints for a computer.
	if touch then
		local jump = if small then 95 else 170
		parts.action = button(g, "Hit", jump + 14, if small then 20 else 114)
		parts.grab = button(g, "Grab", if small then 24 else 74, if small then 104 else 226)
	else
		local keys = Instance.new("Frame")
		keys.Name = "Keys"
		keys.AnchorPoint = Vector2.new(0.5, 1)
		keys.Position = UDim2.new(0.5, 0, 1, -16)
		keys.Size = UDim2.new(1, 0, 0, 30)
		keys.BackgroundTransparency = 1
		keys.Parent = g
		local along = Instance.new("UIListLayout")
		along.FillDirection = Enum.FillDirection.Horizontal
		along.HorizontalAlignment = Enum.HorizontalAlignment.Center
		along.Padding = UDim.new(0, 8)
		along.SortOrder = Enum.SortOrder.LayoutOrder
		along.Parent = keys
		parts.keys = keys
		parts.hintGrab = hint(keys, 1, "E", "Grab")
		parts.hintAction = hint(keys, 2, "Click", "Hit")
	end

	-- Being hit while you hold something: the edges flash.
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Look.BAD
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.ZIndex = 0
	flash.Parent = g
	parts.flash = flash

	-- The results, in the middle.
	local card = Look.panel(g, "Results", 0.12)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, if small then 34 else 20)
	card.Size = UDim2.fromOffset(if small then 320 else 380, 100)
	card.Visible = false
	Look.round(card, 16)
	parts.card = card
	parts.title = Look.text(card, "Title", if small then 20 else 26, true)
	parts.title.Position = UDim2.fromOffset(0, if small then 12 else 18)
	parts.title.Size = UDim2.new(1, 0, 0, 30)
	parts.rows = {}
end

local function drawResults(wins: { Win }?, playing: boolean)
	local card: Frame = parts.card
	card.Visible = wins ~= nil
	for _, r in parts.rows do
		r:Destroy()
	end
	table.clear(parts.rows)
	if not wins then
		return
	end
	local mine: string? = nil
	for _, w in wins do
		if w.mine then
			mine = w.rarity
		end
	end
	parts.title.Text = if mine then (if string.find(string.lower(mine), "^[aeiou]") then "You won an " else "You won a ") .. mine else "Nothing this time"
	parts.title.TextColor3 = if mine then Look.rarity(mine) else Look.WHITE
	local high = if small then 24 else 30
	local from = if small then 48 else 60
	for k, w in wins do
		local f = Instance.new("Frame")
		f.Name = "Win" .. k
		f.Position = UDim2.new(0, 20, 0, from + (k - 1) * high)
		f.Size = UDim2.new(1, -40, 0, high)
		f.BackgroundTransparency = 1
		f.Parent = card
		local rarity = Look.text(f, "Rarity", if small then 14 else 16, true)
		rarity.Size = UDim2.new(0.5, 0, 1, 0)
		rarity.TextXAlignment = Enum.TextXAlignment.Left
		rarity.Text = w.rarity
		rarity.TextColor3 = Look.rarity(w.rarity)
		local who = Look.text(f, "Who", if small then 14 else 16, w.mine)
		who.Position = UDim2.fromScale(0.5, 0)
		who.Size = UDim2.new(0.5, 0, 1, 0)
		who.TextXAlignment = Enum.TextXAlignment.Right
		who.Text = if w.mine then "You" else (w.name or "Nobody")
		who.TextColor3 = if w.mine then Look.WHITE else Look.SOFT
		table.insert(parts.rows, f)
	end
	card.Size = UDim2.fromOffset(if small then 320 else 380, from + #wins * high + 16)
end

-- The one line that says what to do now.
function Hud.lineFor(v: View): string
	if v.phase == "Break" then
		return "Next round soon"
	elseif not v.playing then
		return if v.phase == "Results" then "" else "You're in the next round"
	elseif v.phase == "Look" then
		return "Pick an object to go for"
	elseif v.phase == "Fight" then
		if v.holding then
			return "Hold on until zero"
		elseif v.near then
			return if touch then "Tap Grab" else "Press E to grab it"
		end
		for _, o in v.objects do
			if o.state ~= "held" then
				return "Grab an object"
			end
		end
		return "Hit a holder to knock it loose"
	end
	return ""
end

function Hud.update(v: View)
	if not gui then
		return
	end
	local fighting = v.phase == "Fight"
	local final = fighting and v.left <= 10
	parts.clock.Text = clock(v.left)
	parts.clock.TextColor3 = if final then Look.BAD else Look.WHITE
	parts.line.Text = Hud.lineFor(v)

	-- Who has each object.
	local showing = v.phase == "Look" or fighting
	parts.row.Visible = showing
	for k = 1, math.max(#v.objects, #parts.chips) do
		local o = v.objects[k]
		local f = parts.chips[k]
		if o and not f then
			f = chip(parts.row, k)
			parts.chips[k] = f
		end
		if f then
			f.Visible = o ~= nil
			if o then
				f.Dot.BackgroundColor3 = Look.rarity(o.rarity)
				f.Who.Text = if o.mine then "You" elseif o.state == "held" then (o.holder or "") else o.rarity
				f.Who.TextColor3 = if o.mine then Look.GOOD elseif o.state == "held" then Look.WHITE else Look.SOFT
			end
		end
	end

	-- Ten to go.
	parts.final.Visible = final
	if final then
		local s = math.max(0, math.ceil(v.left))
		parts.final.Text = tostring(s)
		if s ~= lastSecond then
			lastSecond = s
			parts.final.TextSize = (if small then 64 else 96) * 1.3
		end
		parts.final.TextSize = math.max(if small then 64 else 96, parts.final.TextSize - 3)
	end

	-- Your grip.
	local h = if fighting then v.holding else nil
	parts.hold.Visible = h ~= nil
	if h then
		parts.holdName.Text = h.rarity
		parts.holdName.TextColor3 = Look.rarity(h.rarity)
		parts.gripWord.Text = if h.settled > 0 then string.format("Grip +%d%%", h.settled) else "Grip"
		parts.gripWord.TextColor3 = if h.settled > 0 then Look.WHITE else Look.SOFT
		parts.fill.Size = UDim2.fromScale(math.clamp(h.grip / 100, 0, 1), 1)
		parts.fill.BackgroundColor3 = if h.grip > 40 then Look.GOOD else Look.BAD
	end

	-- What the buttons do right now.
	local shove = if v.shoveIn > 0 then string.format("Shove %d", math.ceil(v.shoveIn)) else "Shove"
	local canPlay = fighting and v.playing
	if touch then
		parts.grab.Visible = canPlay
		parts.action.Visible = canPlay
		parts.grab.Text = if h then "Hold to\ndrop" else "Grab"
		parts.grab.BackgroundTransparency = if v.near and not h then 0.05 else 0.35
		parts.action.Text = if h then shove else "Hit"
		parts.action.TextTransparency = if h and v.shoveIn > 0 then 0.5 else 0
	else
		parts.keys.Visible = canPlay
		parts.hintGrab.Key.Text = if h then "Hold E" else "E"
		parts.hintGrab.Does.Text = if h then "Drop" else "Grab"
		parts.hintAction.Does.Text = if h then shove else "Hit"
	end
	parts.flash.BackgroundTransparency = math.min(1, parts.flash.BackgroundTransparency + 0.06)
	if v.results ~= parts.shown then
		parts.shown = v.results
		drawResults(v.results, v.playing)
	end
end

function Hud.hurt()
	if gui then
		parts.flash.BackgroundTransparency = 0.72
	end
end

function Hud.unmount()
	if gui then
		gui:Destroy()
		gui = nil
	end
	table.clear(parts)
end

return Hud
