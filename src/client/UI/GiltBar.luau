--!strict
-- The Gilt bar: a guest's Gilt, Gems and level, live, in the top-left corner while they walk the
-- house. Gilt counts up (or down) as it changes, with the difference floating off it; the level
-- has its bar of XP to the next one. Tap the Gems for the Gem Shop, the level for the Badge Book.
-- A Gilt Surge or an XP Surge shows as a chip underneath with its time left.
-- It steps aside while the guest sorts at a table or has a panel (or a selection screen) open.
-- The ‹ key beside it (or Settings → Gilt and Gems bar) shrinks it to a small pill of your Gilt
-- alone, out of the way on a small screen; tapping the pill brings the bar back.
-- The numbers are the server's ("Gilt", "Gems", "Level", "LevelXP", "LevelNeed" on the player).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ease = require(ReplicatedStorage.Shared.Ease)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Icons = require(script.Parent.Icons)
local Hud = require(script.Parent.Hud)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local State = require(script.Parent.Parent.State)

local GiltBar = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local HEAVY = Font.fromEnum(Enum.Font.GothamBlack)
local BOLD = Font.fromEnum(Enum.Font.GothamBold)
local GOLD = rgb(255, 204, 90)

-- Set by Main.
GiltBar.openGems = function() end
-- Set by Main: the Boutique, on its Buy Gilt page.
GiltBar.openGilt = function() end
-- (Build 116) Set by Main: the Fest Stall (the season's currency's shop).
GiltBar.openFests = function() end
-- (Set by the Fortune plaque under it: told whenever the bar shows or hides.)
GiltBar.shown = function() end
GiltBar.openBadges = function() end
GiltBar.isBusy = function(): boolean
	return false
end
-- (Set in start: draws the figure again, as when it goes short on a crowded screen.)
GiltBar.redraw = function() end

local bar: Frame? = nil
local chips: Frame? = nil
local foldKey: TextButton? = nil -- the ‹ beside the bar
local mini: TextButton? = nil -- the Gilt alone, while the bar is folded away
local seated = false

local function format(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end
GiltBar.format = format

-- (Build 114) The figure the bar shows: in full, with its commas, up to ten million; from there
-- short (12.4M, 3.2B), so it always fits. (The full figure is in the Fortune panel.)
local SHORT_FROM = 10000000
-- (Where even the bar without its level would run into the keys at the top right, from a million.)
local tight = false
local function giltText(n: number): string
	return if n >= (if tight then 1000000 else SHORT_FROM) then Fortune.short(n) else format(n)
end
GiltBar.giltText = giltText

-- (Build 114) How wide a figure's slot is: the coin (28), the figure at its full size, and for the
-- Gilt the + key beside it (4 + 26), never on top of it. The slot grows with the digits.
local VALUE_SIZE = 20
local PLUS = 26
local function slotWidth(text: string, withPlus: boolean): number
	local w = Theme.measure(text, VALUE_SIZE, HEAVY).X
	return math.max(if withPlus then 96 else 64, 28 + math.ceil(w) + 4 + (if withPlus then PLUS + 4 else 0))
end
GiltBar.slotWidth = slotWidth

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function attr(name: string): number
	local v = player:GetAttribute(name)
	return if type(v) == "number" then v else 0
end

-- (The widths: the Gilt's slot and the Gems' (each as wide as its figure), then the level.)
local giltW, gemsW = 132, 96
-- (Build 116) The season's currency's slot, after the Gems: 0 wide (not there) out of season.
local festW = 0
local function festRoom(): number
	return if festW > 0 then festW + 14 else 0
end
local function fullWidth(): number
	return 12 + giltW + 14 + gemsW + 14 + festRoom() + 160 + 14
end
local function shortWidth(): number
	return fullWidth() - 160 - 14
end

-- Where the keys at the top right leave too little room (a small phone, the owner's extra key),
-- the level steps out of the bar so nothing runs under the keys.
local function fit()
	local b = bar
	if not b then
		return
	end
	local fk = foldKey
	local fkW = if fk then fk.Size.X.Offset else 30
	local keys = Hud.width()
	local need = (12 + fullWidth() + 8 + fkW + 10) * Root.scale
	-- (Build 92: on a phone, where the screen is scaled down, always: the level pill under the
	-- Fortune shows the level already, and the same thing twice is clutter on a small screen.)
	local compact = (keys > 0 and need + keys > Root.viewport().X) or Root.scale < 0.95
	local w = if compact then shortWidth() else fullWidth()
	-- (Build 114) Still too wide without the level: the figure goes short from a million.
	-- (Judged by the room the full figure would need, so going short can't undo itself.)
	local fullSlot = slotWidth(format(attr("Gilt")), true)
	local nowTight = keys > 0 and (12 + (12 + fullSlot + 14 + gemsW + 14 + festRoom()) + 8 + fkW + 10) * Root.scale + keys > Root.viewport().X
	if nowTight ~= tight then
		tight = nowTight
		pcall(GiltBar.redraw)
	end
	local level = b:FindFirstChild("Level")
	if level and level:IsA("GuiObject") then
		level.Visible = not compact
	end
	if b.Size.X.Offset ~= w then
		b.Size = UDim2.fromOffset(w, 44)
	end
	if fk then
		fk.Position = UDim2.fromOffset(12 + w + 8, fk.Position.Y.Offset)
	end
end

-- Whether it shows: walking the house, nothing open over it.
function GiltBar.refresh()
	fit()
	local b = bar
	local show = not seated and not Root.isOpen() and not GiltBar.isBusy()
	local fold = State.get("giltBar") == "Hidden"
	if b then
		b.Visible = show and not fold
	end
	local k = foldKey
	if k then
		k.Visible = show and not fold
	end
	local m = mini
	if m then
		m.Visible = show and fold
	end
	local c = chips
	if c then
		c.Visible = show
	end
	pcall(GiltBar.shown)
end

function GiltBar.setSeated(on: boolean)
	seated = on
	GiltBar.refresh()
end

-- A section of the bar, a set width: an icon, a number, optionally a button.
local function part(parent: Instance, order: number, icon: string, colour: Color3, name: string, width: number, room: number?): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Name = name
	b.LayoutOrder = order
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Size = UDim2.fromOffset(width, 32)
	b.Parent = parent
	if icon == "coin" then
		-- Gilt's coin, drawn (the coin in the emoji font is missing on some screens): a gold disc
		-- lit from the top left, a darker rim, a raised inner ring.
		local c = Instance.new("Frame")
		c.Name = "Icon"
		c.BorderSizePixel = 0
		c.AnchorPoint = Vector2.new(0, 0.5)
		c.Position = UDim2.new(0, 1, 0.5, 0)
		c.Size = UDim2.fromOffset(20, 20)
		c.BackgroundColor3 = Color3.new(1, 1, 1)
		corner(c, 10)
		local lit = Instance.new("UIGradient")
		lit.Rotation = 45
		lit.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 242, 176)),
			ColorSequenceKeypoint.new(0.5, rgb(242, 188, 66)),
			ColorSequenceKeypoint.new(1, rgb(170, 108, 24)),
		})
		lit.Parent = c
		local rim = Instance.new("UIStroke")
		rim.Color = rgb(120, 74, 14)
		rim.Thickness = 1.5
		rim.Parent = c
		local inner = Instance.new("Frame")
		inner.BackgroundTransparency = 1
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.fromOffset(12, 12)
		corner(inner, 6)
		local ring = Instance.new("UIStroke")
		ring.Color = rgb(255, 238, 170)
		ring.Transparency = 0.2
		ring.Thickness = 1.2
		ring.Parent = inner
		inner.Parent = c
		c.Parent = b
	elseif Icons.has(icon) then
		-- (Drawn in light, like the dock's keys.)
		local box = Instance.new("Frame")
		box.Name = "IconBox"
		box.BackgroundTransparency = 1
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0, 0.5)
		box.Size = UDim2.fromOffset(22, 22)
		box.Parent = b
		Icons.draw(box, icon, colour, 22)
	else
		local i = Instance.new("TextLabel")
		i.Name = "Icon"
		i.BackgroundTransparency = 1
		i.AnchorPoint = Vector2.new(0, 0.5)
		i.Position = UDim2.fromScale(0, 0.5)
		i.Size = UDim2.fromOffset(22, 22)
		i.TextScaled = true
		i.Text = icon
		i.Parent = b
	end
	local n = Instance.new("TextLabel")
	n.Name = "Value"
	n.BackgroundTransparency = 1
	n.AnchorPoint = Vector2.new(0, 0.5)
	n.Position = UDim2.new(0, 28, 0.5, 0)
	-- (`room`: what stands at the slot's right end, the Gilt's + key, kept clear of the figure.)
	n.Size = UDim2.new(1, -28 - (room or 0), 0, 26)
	n.FontFace = HEAVY
	n.TextScaled = true
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.TextColor3 = colour
	n.TextStrokeTransparency = 0.6
	n.Text = "0"
	n.Parent = b
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = VALUE_SIZE
	limit.Parent = n
	return b, n
end

-- "+25" floating up off a number, then gone.
local function float(over: GuiObject, text: string, colour: Color3)
	local b = bar
	if not b or not b.Visible then
		return
	end
	local f = Instance.new("TextLabel")
	f.Name = "Float"
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(120, 22)
	f.FontFace = HEAVY
	f.TextSize = 18
	f.TextColor3 = colour
	f.TextStrokeTransparency = 0.3
	f.Text = text
	f.TextXAlignment = Enum.TextXAlignment.Left
	-- (Where the number sits along the bar; a little in from the left if that can't be read.)
	local ok, at = pcall(function()
		return over.AbsolutePosition - b.AbsolutePosition
	end)
	local x = if ok and typeof(at) == "Vector2" then at.X / math.max(0.1, Root.scale) else 40
	f.Position = UDim2.fromOffset(x, 34)
	f.Parent = b
	TweenService:Create(f, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = f.Position + UDim2.fromOffset(0, 26), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		f:Destroy()
	end)
end

function GiltBar.start()
	local frame = Instance.new("Frame")
	frame.Name = "GiltBar"
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = 0.08
	frame.Position = UDim2.fromOffset(12, 10)
	-- The house's black and gold: a warm glow at the left, deepening to black.
	local sheen = Instance.new("UIGradient")
	sheen.Name = "Sheen"
	sheen.Rotation = 20
	sheen.Color = Theme.sequence(Theme.moods.house.panel)
	sheen.Parent = frame
	frame.Size = UDim2.fromOffset(fullWidth(), 44)
	frame.Parent = Root.hud
	corner(frame, 22)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = GOLD
	edge.Thickness = 1.5
	edge.Transparency = 0.2
	edge.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = frame
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	bar = frame

	-- The ‹ key just right of the bar, and the pill of Gilt alone for while it's folded away
	-- (both bigger to the touch on a phone).
	local touch = UserInputService.TouchEnabled
	local function small(name: string, text: string, height: number): TextButton
		local k = Instance.new("TextButton")
		k.Name = name
		k.AutoButtonColor = false
		k.BackgroundColor3 = rgb(14, 12, 10)
		k.BackgroundTransparency = 0.12
		k.FontFace = HEAVY
		k.TextColor3 = GOLD
		k.Text = text
		k.Size = UDim2.fromOffset(height, height)
		corner(k, math.floor(height / 2))
		local ks = Instance.new("UIStroke")
		ks.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ks.Color = GOLD
		ks.Thickness = 1.25
		ks.Transparency = 0.25
		ks.Parent = k
		k.Parent = Root.hud
		return k
	end
	local side = if touch then 40 else 30
	local fk = small("GiltFold", "‹", side)
	fk.TextSize = math.floor(side * 0.5)
	fk.Position = UDim2.fromOffset(12 + frame.Size.X.Offset + 8, 10 + math.floor((44 - side) / 2))
	fk.Activated:Connect(function()
		State.set("giltBar", "Hidden")
		GiltBar.refresh()
	end)
	foldKey = fk
	local pillH = if touch then 40 else 32
	local pill = small("GiltMini", "", pillH)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, pillH)
	pill.Position = UDim2.fromOffset(12, 10 + math.floor((44 - pillH) / 2))
	pill.TextSize = math.floor(pillH * 0.42)
	pill.TextXAlignment = Enum.TextXAlignment.Left
	local pp = Instance.new("UIPadding")
	pp.PaddingLeft = UDim.new(0, math.floor(pillH * 0.85))
	pp.PaddingRight = UDim.new(0, 12)
	pp.Parent = pill
	local dot = Instance.new("Frame")
	dot.Name = "Coin"
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, -math.floor(pillH * 0.62), 0.5, 0)
	dot.Size = UDim2.fromOffset(math.floor(pillH * 0.45), math.floor(pillH * 0.45))
	dot.BackgroundColor3 = rgb(255, 204, 90)
	dot.BorderSizePixel = 0
	corner(dot, 99)
	dot.Parent = pill
	pill.Text = giltText(attr("Gilt")) .. "  ›"
	pill.Activated:Connect(function()
		State.set("giltBar", "Shown")
		GiltBar.refresh()
	end)
	mini = pill
	State.watch("giltBar", function()
		GiltBar.refresh()
	end)

	local giltKey, giltValue = part(frame, 1, "coin", rgb(255, 214, 110), "Gilt", 132, PLUS + 4)
	-- A gold + at the Gilt's end: more Gilt, in the Boutique (the whole figure is a key too). It has
	-- its own room beside the figure (Build 114: it used to sit over the last digits).
	local plus = Instance.new("TextLabel")
	plus.Name = "More"
	plus.AnchorPoint = Vector2.new(1, 0.5)
	plus.Position = UDim2.new(1, 0, 0.5, 0)
	plus.Size = UDim2.fromOffset(PLUS, PLUS)
	plus.BackgroundColor3 = rgb(242, 188, 66)
	plus.TextColor3 = rgb(26, 16, 4)
	plus.FontFace = HEAVY
	plus.TextSize = 17
	plus.Text = "+"
	corner(plus, PLUS / 2)
	plus.Parent = giltKey
	giltKey.Activated:Connect(function()
		GiltBar.openGilt()
	end)
	local gemsKey, gemsValue = part(frame, 2, "gems", rgb(150, 220, 255), "Gems", 96)
	-- (Build 114) Each slot as wide as its figure: set whenever a figure's text changes length.
	local function sizeSlots()
		local gw = slotWidth(giltValue.Text, true)
		local mw = slotWidth(gemsValue.Text, false)
		if gw ~= giltW or mw ~= gemsW then
			giltW, gemsW = gw, mw
			giltKey.Size = UDim2.fromOffset(gw, 32)
			gemsKey.Size = UDim2.fromOffset(mw, 32)
			fit()
		end
	end

	gemsKey.Activated:Connect(function()
		GiltBar.openGems()
	end)
	-- (Build 116) The season's currency (shared/Fests): its glyph and the guest's balance, only while
	-- its season is on (a new season starts everyone at nothing); a tap opens the Fest Stall.
	local Fests = require(game:GetService("ReplicatedStorage").Shared.Fests)
	local festKey, festValue = part(frame, 3, "❄️", rgb(255, 255, 255), "Fests", 64)
	festKey.Visible = false
	festKey.Activated:Connect(function()
		GiltBar.openFests()
	end)
	local festShown = attr("Fests")
	local function drawFests()
		local id = Workspace:GetAttribute("FestSeason")
		local s = if type(id) == "string" then Fests.byId[id] else nil
		local new = attr("Fests")
		if s then
			local icon = festKey:FindFirstChild("Icon")
			if icon and icon:IsA("TextLabel") then
				icon.Text = s.glyph
			end
			festValue.TextColor3 = s.colour:Lerp(Color3.new(1, 1, 1), 0.35)
			if festKey.Visible and new > festShown then
				float(festValue, "+" .. format(new - festShown), s.colour:Lerp(Color3.new(1, 1, 1), 0.4))
			end
			festValue.Text = format(new)
			festKey.Visible = true
			festKey:SetAttribute("Season", s.id)
			festKey:SetAttribute("Currency", s.currency)
			local w = slotWidth(festValue.Text, false)
			festKey.Size = UDim2.fromOffset(w, 32)
			festW = w
		else
			festKey.Visible = false
			festW = 0
		end
		festShown = new
		fit()
	end
	player:GetAttributeChangedSignal("Fests"):Connect(drawFests)
	Workspace:GetAttributeChangedSignal("FestSeason"):Connect(drawFests)
	drawFests()
	-- The level: a disc in its tier's colour, and the bar of XP to the next.
	local levelKey = Instance.new("TextButton")
	levelKey.Name = "Level"
	levelKey.LayoutOrder = 4
	levelKey.AutoButtonColor = false
	levelKey.BackgroundTransparency = 1
	levelKey.Text = ""
	levelKey.Size = UDim2.fromOffset(160, 32)
	levelKey.Parent = frame
	levelKey.Activated:Connect(function()
		GiltBar.openBadges()
	end)
	local disc = Instance.new("TextLabel")
	disc.Name = "Disc"
	disc.Size = UDim2.fromOffset(32, 32)
	disc.BackgroundColor3 = rgb(24, 20, 16)
	disc.FontFace = HEAVY
	disc.TextScaled = true
	disc.Text = "1"
	disc.Parent = levelKey
	corner(disc, 16)
	local discEdge = Instance.new("UIStroke")
	discEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	discEdge.Thickness = 2
	discEdge.Parent = disc
	local dp = Instance.new("UIPadding")
	dp.PaddingLeft = UDim.new(0, 5)
	dp.PaddingRight = UDim.new(0, 5)
	dp.PaddingTop = UDim.new(0, 6)
	dp.PaddingBottom = UDim.new(0, 6)
	dp.Parent = disc
	-- Its name on top; the bar under it, with the XP written on the bar.
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(40, 0)
	title.Size = UDim2.new(1, -40, 0, 14)
	title.FontFace = BOLD
	title.TextSize = 12
	title.TextColor3 = rgb(236, 226, 206)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Text = "NEWCOMER"
	title.Parent = levelKey
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.fromOffset(40, 17)
	track.Size = UDim2.new(1, -40, 0, 15)
	track.BackgroundColor3 = rgb(40, 36, 32)
	track.Parent = levelKey
	corner(track, 7)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = GOLD
	fill.Parent = track
	corner(fill, 7)
	local amount = Instance.new("TextLabel")
	amount.Name = "Amount"
	amount.BackgroundTransparency = 1
	amount.Size = UDim2.fromScale(1, 1)
	amount.ZIndex = 2
	amount.FontFace = HEAVY
	amount.TextScaled = true
	amount.TextColor3 = Color3.new(1, 1, 1)
	amount.TextStrokeTransparency = 0.3
	amount.Text = ""
	amount.Parent = track
	local ap = Instance.new("UIPadding")
	ap.PaddingTop = UDim.new(0, 2)
	ap.PaddingBottom = UDim.new(0, 2)
	ap.PaddingLeft = UDim.new(0, 6)
	ap.PaddingRight = UDim.new(0, 6)
	ap.Parent = amount
	local al = Instance.new("UITextSizeConstraint")
	al.MaxTextSize = 11
	al.Parent = amount

	-- Surges: a chip under the bar each, with its time left (beside the bar, not in its row).
	local surges = Instance.new("Frame")
	surges.Name = "Surges"
	surges.BackgroundTransparency = 1
	surges.Position = UDim2.fromOffset(14, 60)
	surges.Size = UDim2.fromOffset(300, 22)
	surges.Parent = Root.hud
	chips = surges
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.Padding = UDim.new(0, 6)
	sl.Parent = surges
	local function surgeChip(name: string, text: string, colour: Color3): TextLabel
		local c = Instance.new("TextLabel")
		c.Name = name
		c.AutomaticSize = Enum.AutomaticSize.X
		c.Size = UDim2.fromOffset(0, 22)
		c.BackgroundColor3 = colour
		c.FontFace = HEAVY
		c.TextSize = 12
		c.TextColor3 = rgb(16, 12, 8)
		c.Text = text
		c.Visible = false
		c.Parent = surges
		corner(c, 11)
		local p = Instance.new("UIPadding")
		p.PaddingLeft = UDim.new(0, 8)
		p.PaddingRight = UDim.new(0, 8)
		p.Parent = c
		return c
	end
	local giltSurge = surgeChip("GiltSurge", "", rgb(255, 214, 110))
	local xpSurge = surgeChip("XPSurge", "", rgb(150, 220, 255))
	-- (Build 96) The Boutique's boosters, each with the time it really has left.
	local BoosterList = require(game:GetService("ReplicatedStorage").Shared.Boosters)
	local boosterChips: { [string]: TextLabel } = {}
	for kind in BoosterList.Attribute do
		boosterChips[kind] = surgeChip("Booster_" .. kind, "", if kind == "gilt" then rgb(255, 190, 70) elseif kind == "squad" then rgb(150, 250, 150) else rgb(210, 180, 255))
	end

	-- The numbers, counting to where the server says.
	local shownGilt = attr("Gilt")
	local targetGilt = shownGilt
	giltValue.Text = giltText(shownGilt)
	GiltBar.redraw = function()
		giltValue.Text = giltText(shownGilt)
		pill.Text = giltText(shownGilt) .. "  ›"
		sizeSlots()
	end
	-- (Build 110) Gems count to where the server says too, and both numbers swell a touch as they
	-- rise (none of it with reduced motion: the number simply changes).
	local shownGems = attr("Gems")
	local targetGems = shownGems
	gemsValue.Text = format(shownGems)
	sizeSlots()
	local function swell(label: TextLabel)
		if Ease.motionScale < 0.3 then
			return
		end
		local found = label:FindFirstChild("Swell")
		local sc: UIScale
		if found and found:IsA("UIScale") then
			sc = found
		else
			sc = Instance.new("UIScale")
			sc.Name = "Swell"
			sc.Parent = label
		end
		sc.Scale = 1.14
		TweenService:Create(sc, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local function drawGems()
		local new = attr("Gems")
		if new > targetGems then
			swell(gemsValue)
			float(gemsValue, "+" .. format(new - targetGems), rgb(170, 215, 255))
		end
		targetGems = new
		if Ease.motionScale < 0.3 then
			shownGems = new
			gemsValue.Text = format(new)
			sizeSlots()
		end
	end
	local function drawLevel()
		local level = math.clamp(attr("Level"), 1, Levels.MAX)
		local into = attr("LevelXP")
		-- (Until the server has said, the size of the next level comes from the curve.)
		local said = player:GetAttribute("LevelNeed")
		local need = if type(said) == "number" then said elseif level < Levels.MAX then Levels.total(level + 1) - Levels.total(level) else 0
		disc.Text = tostring(level)
		disc.TextColor3 = Levels.colour(level)
		discEdge.Color = Levels.colour(level)
		title.Text = string.upper(Levels.title(level))
		amount.Text = if need > 0 then string.format("%s / %s XP", format(into), format(need)) else "MAX LEVEL"
		fill.BackgroundColor3 = Levels.colour(level)
		local f = if need > 0 then math.clamp(into / need, 0, 1) else 1
		TweenService:Create(fill, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(f, 1) }):Play()
	end
	player:GetAttributeChangedSignal("Gilt"):Connect(function()
		local new = attr("Gilt")
		local diff = new - targetGilt
		targetGilt = new
		if diff ~= 0 then
			float(giltValue, (if diff > 0 then "+" else "−") .. format(math.abs(diff)), if diff > 0 then rgb(255, 230, 140) else rgb(255, 140, 140))
		end
		if diff > 0 then
			swell(giltValue)
		end
	end)
	player:GetAttributeChangedSignal("Gems"):Connect(drawGems)
	for _, a in { "Level", "LevelXP", "LevelNeed" } do
		player:GetAttributeChangedSignal(a):Connect(drawLevel)
	end
	drawGems()
	drawLevel()
	RunService.RenderStepped:Connect(function(dt: number)
		if shownGilt ~= targetGilt then
			local step = (targetGilt - shownGilt) * math.min(1, dt * 8)
			if math.abs(targetGilt - shownGilt) < 1 or math.abs(step) < 0.5 then
				shownGilt = targetGilt
			else
				shownGilt += step
			end
			giltValue.Text = giltText(shownGilt)
			pill.Text = giltText(shownGilt) .. "  ›"
			sizeSlots()
		end
		if shownGems ~= targetGems then
			local step = (targetGems - shownGems) * math.min(1, dt * 8)
			if math.abs(targetGems - shownGems) < 1 or math.abs(step) < 0.5 then
				shownGems = targetGems
			else
				shownGems += step
			end
			gemsValue.Text = format(shownGems)
			sizeSlots()
		end
	end)
	task.spawn(function()
		while frame.Parent do
			local now = Workspace:GetServerTimeNow()
			local g = player:GetAttribute("GiltSurgeUntil")
			local x = player:GetAttribute("XPSurgeUntil")
			giltSurge.Visible = type(g) == "number" and g > now
			if giltSurge.Visible then
				local left = math.floor((g :: number) - now)
				giltSurge.Text = string.format("💰 ×1.5 GILT  %d:%02d", left // 60, left % 60)
			end
			xpSurge.Visible = type(x) == "number" and x > now
			if xpSurge.Visible then
				local left = math.floor((x :: number) - now)
				xpSurge.Text = string.format("⭐ ×2 XP  %d:%02d", left // 60, left % 60)
			end
			for kind, chip in boosterChips do
				local a = BoosterList.Attribute[kind]
				local u = player:GetAttribute(a)
				local id = player:GetAttribute(a .. "Id")
				local b = if type(id) == "string" then BoosterList.byId[id] else nil
				chip.Visible = b ~= nil and type(u) == "number" and u > now
				if chip.Visible and b then
					local left = math.floor((u :: number) - now)
					local what = if kind == "gilt" then "GILT" elseif kind == "squad" then "SQUAD" else "XP"
					chip.Text = string.format("%s ×%s %s  %d:%02d", b.glyph, tostring(b.mult), what, left // 60, left % 60)
				end
			end
			task.wait(1)
		end
	end)
	Root.PanelsChanged:Connect(GiltBar.refresh)
	GiltBar.refresh()
end

return GiltBar
