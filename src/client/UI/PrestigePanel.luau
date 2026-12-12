--!strict
-- Maison Prestige on a guest's screen (shared/Prestige): the laurel they hold, their laurel points
-- as one big figure with a bar to the next laurel (and its great deed, ticked or not), then (Build
-- 137) the ten laurels along a line, first to last: each its colour, lit where held, the one the
-- guest holds ringed and marked. Tap one for what it needs and brings (and the day it came). Every
-- figure is the server's (EmpireAsk "prestige"); the Laurel Flourish asks the server, which decides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Prestige)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Info = require(script.Parent.Info)
local Toast = require(script.Parent.Toast)

local PrestigePanel = {}

local NAME = "PrestigeCard"
local C = Brand.Colours
local GOLD = Color3.fromRGB(255, 204, 90)
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("EmpireAsk"):InvokeServer(request)
	end)
	if ok and type(r) == "table" then
		return r
	end
	return nil
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

-- A laurel's medallion: its numeral in its colour, ringed; dimmed when not yet held.
local function medallion(parent: Instance, l: Rules.Level, held: boolean, size: number): TextLabel
	local m = Instance.new("TextLabel")
	m.Name = "Medallion"
	m.Size = UDim2.fromOffset(size, size)
	m.BackgroundColor3 = Color3.fromRGB(18, 15, 11)
	m.BackgroundTransparency = if held then 0 else 0.35
	m.FontFace = Brand.Fonts.display
	m.TextScaled = true
	m.TextColor3 = if held then l.colour else l.colour:Lerp(Color3.fromRGB(90, 86, 80), 0.6)
	m.Text = l.numeral
	m.Parent = parent
	corner(m, size // 2)
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Thickness = if held then 2.5 else 1.5
	ring.Color = m.TextColor3
	ring.Transparency = if held then 0 else 0.3
	ring.Parent = m
	local pad = Instance.new("UIPadding")
	local inset = math.floor(size * 0.24)
	pad.PaddingTop = UDim.new(0, inset)
	pad.PaddingBottom = UDim.new(0, inset)
	pad.PaddingLeft = UDim.new(0, inset - 2)
	pad.PaddingRight = UDim.new(0, inset - 2)
	pad.Parent = m
	return m
end

local function dateOf(t: number): string
	local d = os.date("*t", t) :: any
	return string.format("%d %s %d", d.day, MONTHS[d.month] or "", d.year)
end

-- What one laurel needs and brings, and where the guest stands with it: the card under the ladder.
local function detail(parent: Instance, row: { [string]: any }, points: number)
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local l = Rules.get(tonumber(row.level) or 0)
	if not l then
		return
	end
	local held = row.held == true
	parent:SetAttribute("Laurel", l.level)
	local m = medallion(parent, l, held, 44)
	m.AnchorPoint = Vector2.new(0, 0.5)
	m.Position = UDim2.new(0, 12, 0.5, 0)
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.Position = UDim2.fromOffset(68, 0)
	words.Size = UDim2.new(1, -80, 1, 0)
	words.Parent = parent
	local wl = Theme.list(words, 1)
	wl.VerticalAlignment = Enum.VerticalAlignment.Center
	wl.HorizontalAlignment = Enum.HorizontalAlignment.Left
	Theme.text(words, l.name, 15, "bodyBold", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if held then l.colour else C.bone })
	local needs = string.format("%d laurel points", l.points)
	if type(row.milestone) == "string" then
		needs ..= "  ·  " .. (if row.milestoneMet then "✓ " else "") .. row.milestone
	end
	Theme.text(words, needs, 12, "body", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = if row.milestoneMet or not row.milestone then C.smoke else C.lightGold })
	Theme.text(words, table.concat(l.rewards, "  ·  "), 12, "body", { LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = C.bone })
	local state = if held and type(row.since) == "number" then "Held since " .. dateOf(row.since) elseif held then "Held" elseif points >= l.points then "Points reached: the deed remains" else string.format("%d more points", l.points - points)
	Theme.text(words, state, 11, "caps", { LayoutOrder = 4, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if held then GOLD else C.smoke })
end

function PrestigePanel.open()
	if Root.isOpen(NAME) then
		return
	end
	local size = Root.size()
	local w = Root.panelWidth(560)
	local h = math.min(700, size.Y - 40)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Maison Prestige", 11, "caps", { LayoutOrder = 0 })
	local title = Theme.text(content, "One moment.", 26, "display", { LayoutOrder = 1 })
	Theme.text(content, "Ten laurels, kept for good: nothing is ever reset. Badges earn the points.", 13, "body", { LayoutOrder = 2, TextColor3 = C.smoke, TextWrapped = true })

	-- Where the guest stands: points, and a bar to the next laurel.
	local standing = Instance.new("Frame")
	standing.Name = "Standing"
	standing.BackgroundTransparency = 1
	standing.Size = UDim2.new(1, 0, 0, 0)
	standing.AutomaticSize = Enum.AutomaticSize.Y
	standing.LayoutOrder = 3
	standing.Parent = content
	Theme.list(standing, 6).VerticalAlignment = Enum.VerticalAlignment.Top
	-- (The points as one big figure, drawn when the server's figures come.)
	local pointsHolder = Instance.new("Frame")
	pointsHolder.Name = "Points"
	pointsHolder.BackgroundTransparency = 1
	pointsHolder.Size = UDim2.new(1, 0, 0, 58)
	pointsHolder.LayoutOrder = 1
	pointsHolder.Parent = standing
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	track.BackgroundTransparency = 0.9
	track.Size = UDim2.new(1, 0, 0, 6)
	track.LayoutOrder = 2
	track.Parent = standing
	corner(track, 3)
	local fillBar = Instance.new("Frame")
	fillBar.Name = "Fill"
	fillBar.BackgroundColor3 = GOLD
	fillBar.Size = UDim2.new(0, 0, 1, 0)
	fillBar.Parent = track
	corner(fillBar, 3)
	local deedLine = Theme.text(standing, "", 12, "body", { LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = C.smoke })

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Laurels"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 4
	scroll.Size = UDim2.new(1, 0, 0, 100)
	scroll.ScrollingEnabled = false
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 0
	scroll.Parent = content

	-- The laurel looked at: the next one, until a rung is tapped.
	local card = Instance.new("Frame")
	card.Name = "Detail"
	card.LayoutOrder = 5
	card.Size = UDim2.new(1, 0, 0, 84)
	card.BackgroundColor3 = Color3.fromRGB(20, 17, 12)
	card.BackgroundTransparency = 0.15
	card.Parent = content
	corner(card, 12)
	local cardEdge = Instance.new("UIStroke")
	cardEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cardEdge.Color = GOLD
	cardEdge.Transparency = 0.55
	cardEdge.Parent = card

	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 44)
	keys.LayoutOrder = 6
	keys.Parent = content
	local row = Theme.list(keys, 10, true)
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	local flourish = Theme.key(keys, "The Laurel Flourish", false, function()
		task.spawn(function()
			local r = ask({ op = "flourish" })
			if not r then
				Toast.show("Not just now", "The house couldn't be reached. Try again in a moment.", 3)
			elseif r.ok ~= true then
				Toast.refused(r)
			else
				Theme.haptic()
			end
		end)
	end, 210)
	flourish.LayoutOrder = 1
	flourish.Visible = false
	local close = Theme.key(keys, "Close", true, function()
		Root.close(NAME)
	end, 160)
	close.LayoutOrder = 2

	local function fill(v: { [string]: any })
		local level = tonumber(v.level) or 0
		local points = tonumber(v.points) or 0
		local held = Rules.get(level)
		local pointsLabel = "laurel points"
		local accent = if held then held.colour else GOLD
		title.Text = if held then held.name else "No laurel yet"
		title.TextColor3 = if held then held.colour else C.bone
		local nxt = v.next
		if type(nxt) == "table" then
			local target = Rules.get(tonumber(nxt.level) or 0)
			local from = if held then held.points else 0
			local to = if target then target.points else from + 1
			pointsLabel = "laurel points  ·  " .. (if (tonumber(nxt.short) or 0) > 0 then string.format("%d more for the %s", tonumber(nxt.short) or 0, tostring(nxt.name)) else "enough points for the " .. tostring(nxt.name))
			accent = if target then target.colour else GOLD
			fillBar.Size = UDim2.new(math.clamp((points - from) / math.max(1, to - from), 0, 1), 0, 1, 0)
			fillBar.BackgroundColor3 = if target then target.colour else GOLD
			if type(nxt.milestone) == "string" then
				deedLine.Text = (if nxt.milestoneMet then "✓ Its great deed is done: " else "Its great deed: ") .. nxt.milestone .. "."
				deedLine.TextColor3 = if nxt.milestoneMet then C.smoke else C.lightGold
			else
				deedLine.Text = "Earn badges anywhere in the house: the Badge Book shows what each is for."
				deedLine.TextColor3 = C.smoke
			end
		else
			pointsLabel = "laurel points  ·  every laurel is yours"
			fillBar.Size = UDim2.new(1, 0, 1, 0)
			fillBar.BackgroundColor3 = if held then held.colour else GOLD
			deedLine.Text = "The house has nothing higher to give."
		end
		for _, child in pointsHolder:GetChildren() do
			child:Destroy()
		end
		Info.big(pointsHolder, tostring(points), pointsLabel, accent, 1)
		flourish.Visible = v.flourish == true
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		-- The ten laurels along a line, first to last, lit where held; tap one to look at it.
		local levels: { { [string]: any } } = if type(v.levels) == "table" then v.levels else {}
		local rungs: { Info.Rung } = {}
		local byLevel: { [number]: { [string]: any } } = {}
		for _, r in levels do
			local l = Rules.get(tonumber(r.level) or 0)
			if l then
				byLevel[l.level] = r
				-- (A word under each: "Silver" for the Silver Laurel, "Legend" for the Maison Legend.)
				local word = string.gsub(l.name, " Laurel$", "")
				word = string.gsub(word, "^Maison ", "")
				table.insert(rungs, {
					icon = l.numeral,
					name = word,
					tint = l.colour,
					reached = r.held == true,
				})
			end
		end
		local ladder = Info.strip(scroll, rungs, level, 1, 38)
		for i = 1, #rungs do
			local rungFrame = ladder:FindFirstChild("Rung" .. i)
			local r = levels[i]
			if rungFrame and r then
				local pick = Instance.new("TextButton")
				pick.Name = "Pick"
				pick.BackgroundTransparency = 1
				pick.Text = ""
				pick.Size = UDim2.fromScale(1, 1)
				pick.ZIndex = 3
				pick.Parent = rungFrame
				pick.Activated:Connect(function()
					Theme.playClick()
					detail(card, r, points)
				end)
			end
		end
		local shown = byLevel[if type(nxt) == "table" then tonumber(nxt.level) or level else level] or levels[1]
		if shown then
			detail(card, shown, points)
		end
	end

	Theme.fitHeight(group, content)
	Root.open(NAME, group)
	task.spawn(function()
		local r = ask({ op = "prestige" })
		if not group.Parent then
			return
		end
		if r and r.ok == true then
			fill(r)
		else
			title.Text = "Maison Prestige"
			deedLine.Text = "The ladder couldn't be read just now. Try again in a moment."
		end
	end)
end

function PrestigePanel.isOpen(): boolean
	return Root.isOpen(NAME)
end

return PrestigePanel
