--!strict
-- The Fortune plaque: a guest's Fortune and wealth rank, live, just under the Gilt bar while they
-- walk the house. What the whole house is about, always in sight. The number is the server's (the
-- player's "Fortune" and "FortuneRank"); it counts up as it grows. Tap it for the Fortune screen
-- (the rank ladder, what the Fortune is made of, the Wealthiest boards). It goes wherever the Gilt
-- bar goes: away at a table, behind a panel, and folded away with the bar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local GiltBar = require(script.Parent.GiltBar)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local FortunePlaque = {}

-- Set by Main: open the Fortune screen, and the Badge Book (where the level is explained).
FortunePlaque.open = function() end
FortunePlaque.openLevel = function() end

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 204, 90)
-- (Build 121: slimmer, two short chips, nothing wordy: it was crowding the top of the screen)
local HEIGHT = 26
-- (Build 123) The level chip's width: room for "LV 100" (measured as it's set on this screen)
-- and its padding, and no more; fixed, so it never jumps as the guest levels up.
local LEVEL_CHIP_W = 64
FortunePlaque.TOP = 58 -- under the Gilt bar (10 + 44 + 4)
FortunePlaque.BOTTOM = FortunePlaque.TOP + HEIGHT

local plaque: TextButton? = nil
local levelPill: TextButton? = nil -- (the level pill beside it)

-- (Build 90) What the guiding hand points at: the plaque, and the level pill beside it.
function FortunePlaque.target(): GuiObject?
	return plaque
end
function FortunePlaque.levelTarget(): GuiObject?
	local p = levelPill
	return if p and p.Visible then p else nil
end
local figure: TextLabel? = nil
local rankLabel: TextLabel? = nil
local fill: Frame? = nil
local shownValue = 0
local target = 0

local function attr(name: string): number
	local v = player:GetAttribute(name)
	return if type(v) == "number" and v == v then v else 0
end

local function draw()
	local f, r, bar = figure, rankLabel, fill
	pcall(function()
		(FortunePlaque :: any).placePill()
	end)
	-- (Build 122) Short and compact however large the Fortune grows: 6.53M, and the rank's first
	-- word (SOVEREIGN, not SOVEREIGN OF THE MAISON).
	if f then
		f.Text = Rules.short(shownValue)
	end
	local rank = Rules.rank(target)
	if r then
		r.Text = string.upper(string.match(rank.name, "^(%S+)") or rank.name)
	end
	if bar then
		bar.Size = UDim2.new(Rules.progress(target), 0, 1, 0)
	end
end

local function follow()
	local p = plaque
	if not p then
		return
	end
	local bar = Root.hud:FindFirstChild("GiltBar")
	p.Visible = if bar and bar:IsA("GuiObject") then bar.Visible else not Root.covered()
	local lp = levelPill
	if lp then
		lp.Visible = p.Visible
	end
end

-- (Build 88) The level, always in sight beside the Fortune: (Build 123) one short chip, "LV 12",
-- the number in the level's tier colour, its edge too, and a hair of XP to the next along its foot.
-- Tap it for the Badge Book.
local levelNumber: TextLabel? = nil
local levelFill: Frame? = nil
local function drawLevel()
	local level = math.clamp(math.floor(attr("Level")), 1, Levels.MAX)
	local into = attr("LevelXP")
	local said = player:GetAttribute("LevelNeed")
	local need = if type(said) == "number" then said elseif level < Levels.MAX then Levels.total(level + 1) - Levels.total(level) else 0
	local colour = Levels.colour(level)
	local n, f = levelNumber, levelFill
	if n then
		n.Text = tostring(level)
		n.TextColor3 = colour
	end
	local lp = levelPill
	if lp then
		local edge = lp:FindFirstChild("Edge")
		if edge and edge:IsA("UIStroke") then
			edge.Color = colour
		end
		-- (What it stands for, read by the hints and the tests: "LV 12 · SOCIALITE".)
		lp:SetAttribute("Level", level)
		lp:SetAttribute("Title", Levels.title(level))
	end
	if f then
		f.BackgroundColor3 = colour
		f.Size = UDim2.new(if need > 0 then math.clamp(into / need, 0, 1) else 1, 0, 1, 0)
	end
end
FortunePlaque.drawLevel = drawLevel

function FortunePlaque.start()
	local b = Instance.new("TextButton")
	b.Name = "FortunePlaque"
	b.AutoButtonColor = false
	b.Text = ""
	b.BackgroundColor3 = Color3.fromRGB(16, 13, 9)
	b.BackgroundTransparency = 0.08
	b.Position = UDim2.fromOffset(12, FortunePlaque.TOP)
	b.Size = UDim2.fromOffset(0, HEIGHT)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Parent = Root.hud
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, HEIGHT / 2)
	corner.Parent = b
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = GOLD
	edge.Thickness = 1.25
	edge.Transparency = 0.25
	edge.Parent = b
	-- Its words in a row of their own (the hair of gold along its foot lies outside the row).
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.AutomaticSize = Enum.AutomaticSize.X
	row.Size = UDim2.fromOffset(0, HEIGHT)
	row.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = row
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local function word(name: string, text: string, size: number, font: Font, colour: Color3, order: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.AutomaticSize = Enum.AutomaticSize.X
		l.Size = UDim2.fromOffset(0, HEIGHT)
		l.FontFace = font
		l.TextSize = size
		l.TextColor3 = colour
		l.Text = text
		l.LayoutOrder = order
		l.Parent = row
		return l
	end
	-- (Build 92: the small words set larger on a phone, where the whole screen is scaled down.)
	-- (Build 121: no FORTUNE caption: the figure and its rank say it.)
	word("Caption", "", Theme.phonePx(12), Brand.Fonts.heavy, GOLD, 1).Visible = false
	figure = word("Figure", "0", 15, Brand.Fonts.figures, Color3.new(1, 1, 1), 2)
	rankLabel = word("Rank", "NEWCOMER", Theme.phonePx(11), Brand.Fonts.bodyBold, GOLD, 3)
	-- How far through the rank, as a hair of gold along the foot of the plaque.
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0, 1)
	track.Position = UDim2.new(0, 12, 1, -3)
	track.Size = UDim2.new(1, -24, 0, 2)
	track.BackgroundColor3 = Color3.fromRGB(60, 48, 26)
	track.BorderSizePixel = 0
	track.Parent = b
	local bar = Instance.new("Frame")
	bar.Name = "Fill"
	bar.Size = UDim2.new(0, 0, 1, 0)
	bar.BackgroundColor3 = GOLD
	bar.BorderSizePixel = 0
	bar.Parent = track
	fill = bar
	plaque = b
	b.Activated:Connect(function()
		Theme.haptic()
		FortunePlaque.open()
	end)
	-- The level pill, just right of the plaque (placed each time the plaque's width changes).
	-- (Build 123) One short chip: a small "LV" and the number in its tier's colour, with a hair of
	-- XP along its foot. No disc repeating the number, no title, no XP figures: it was the level
	-- display that kept growing across the screen. Its width is fixed by the widest level, so it
	-- never jumps as the guest levels up. Tap it for the Badge Book (the XP to the next level).
	local lp = Instance.new("TextButton")
	lp.Name = "LevelPill"
	lp.AutoButtonColor = false
	lp.Text = ""
	lp.BackgroundColor3 = Color3.fromRGB(16, 13, 9)
	lp.BackgroundTransparency = 0.08
	lp.Size = UDim2.fromOffset(LEVEL_CHIP_W, HEIGHT)
	lp.Parent = Root.hud
	local lc = Instance.new("UICorner")
	lc.CornerRadius = UDim.new(0, HEIGHT / 2)
	lc.Parent = lp
	local ls = Instance.new("UIStroke")
	ls.Name = "Edge"
	ls.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ls.Color = Color3.fromRGB(150, 140, 124)
	ls.Thickness = 1.25
	ls.Transparency = 0.25
	ls.Parent = lp
	local lrow = Instance.new("Frame")
	lrow.Name = "Row"
	lrow.BackgroundTransparency = 1
	lrow.Size = UDim2.fromScale(1, 1)
	lrow.Parent = lp
	local llist = Instance.new("UIListLayout")
	llist.FillDirection = Enum.FillDirection.Horizontal
	llist.HorizontalAlignment = Enum.HorizontalAlignment.Center
	llist.VerticalAlignment = Enum.VerticalAlignment.Center
	llist.Padding = UDim.new(0, 4)
	llist.SortOrder = Enum.SortOrder.LayoutOrder
	llist.Parent = lrow
	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.BackgroundTransparency = 1
	caption.AutomaticSize = Enum.AutomaticSize.X
	caption.Size = UDim2.fromOffset(0, HEIGHT)
	caption.FontFace = Brand.Fonts.bodyBold
	caption.TextSize = Theme.phonePx(11)
	caption.TextColor3 = Color3.fromRGB(214, 202, 182)
	caption.Text = "LV"
	caption.LayoutOrder = 1
	caption.Parent = lrow
	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.BackgroundTransparency = 1
	number.AutomaticSize = Enum.AutomaticSize.X
	number.Size = UDim2.fromOffset(0, HEIGHT)
	number.FontFace = Brand.Fonts.figures
	number.TextSize = 15
	number.TextColor3 = Color3.new(1, 1, 1)
	number.Text = "1"
	number.LayoutOrder = 2
	number.Parent = lrow
	levelNumber = number
	-- (The widest it can be, "LV 100", measured once in these fonts at these sizes.)
	local widest = Theme.measure(tostring(Levels.MAX), number.TextSize, number.FontFace).X + 4 + Theme.measure("LV", caption.TextSize, caption.FontFace).X
	lp.Size = UDim2.fromOffset(math.max(LEVEL_CHIP_W, math.ceil(widest) + 16), HEIGHT)
	local ltrack = Instance.new("Frame")
	ltrack.Name = "Track"
	ltrack.AnchorPoint = Vector2.new(0.5, 1)
	ltrack.Position = UDim2.new(0.5, 0, 1, -3)
	ltrack.Size = UDim2.new(1, -20, 0, 2)
	ltrack.BackgroundColor3 = Color3.fromRGB(56, 50, 42)
	ltrack.BorderSizePixel = 0
	ltrack.Parent = lp
	local lfill = Instance.new("Frame")
	lfill.Name = "Fill"
	lfill.Size = UDim2.new(0, 0, 1, 0)
	lfill.BorderSizePixel = 0
	lfill.Parent = ltrack
	levelFill = lfill
	levelPill = lp
	lp.Activated:Connect(function()
		Theme.haptic()
		FortunePlaque.openLevel()
	end)
	-- (Placed by the width of the plaque's own words, measured: it grows as the figure does.)
	local function placePill()
		-- (The words and the gaps between them: 12 in at each end, 8 between.)
		local w = 24 + 8
		for _, name in { "Caption", "Figure", "Rank" } do
			local l = row:FindFirstChild(name)
			if l and l:IsA("TextLabel") and l.Visible then
				w += Theme.measure(l.Text, l.TextSize, l.FontFace).X
			end
		end
		-- (Build 122) The plaque is exactly as wide as its words, set here: it was left to size
		-- itself, and on a device it stretched the width of the screen over the Hot Spot pill.
		w = math.ceil(w) + 6
		b.AutomaticSize = Enum.AutomaticSize.None
		b.Size = UDim2.fromOffset(w, HEIGHT)
		lp.Position = UDim2.fromOffset(12 + w + 8, FortunePlaque.TOP)
	end
	FortunePlaque.placePill = placePill
	placePill()
	for _, a in { "Level", "LevelXP", "LevelNeed" } do
		player:GetAttributeChangedSignal(a):Connect(drawLevel)
	end
	drawLevel()

	target = attr("Fortune")
	shownValue = target
	draw()
	player:GetAttributeChangedSignal("Fortune"):Connect(function()
		target = attr("Fortune")
	end)
	player:GetAttributeChangedSignal("FortuneRank"):Connect(draw)
	-- The figure counts toward the server's number: quickly, then settling on it exactly.
	RunService.Heartbeat:Connect(function(dt: number)
		if shownValue == target then
			return
		end
		local gap = target - shownValue
		local step = gap * math.min(1, dt * 6)
		if math.abs(gap) < 1.5 then
			shownValue = target
		else
			shownValue = math.floor(shownValue + (if step > 0 then math.max(1, step) else math.min(-1, step)) + 0.5)
		end
		draw()
	end)
	local gilt = Root.hud:FindFirstChild("GiltBar")
	if gilt and gilt:IsA("GuiObject") then
		gilt:GetPropertyChangedSignal("Visible"):Connect(follow)
	end
	Root.PanelsChanged:Connect(follow)
	-- (Told directly whenever the bar shows or hides: seated at a table, the plaque goes with it.)
	GiltBar.shown = follow
	follow()
end

-- For the pieces that stand under it: whether it's showing now.
function FortunePlaque.showing(): boolean
	local p = plaque
	return p ~= nil and p.Visible
end

return FortunePlaque
