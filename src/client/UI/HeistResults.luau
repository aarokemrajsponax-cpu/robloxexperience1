--!strict
-- (Build 115) The heist's report, in the lift on the way up (Figma: "Results Desktop" and
-- "Results Phone"): OPERATION COMPLETE (or the heist's other endings), the total counting up, what
-- each part of the heist paid (the maze & security, his treasury, the showdown, the extraction),
-- the run's own figures (no kills: nobody is hurt in this heist), and the rating. Every figure is
-- the server's own ledger, sent once it's paid: skipping the report changes nothing, and it stays
-- up after the lift (until Continue) so a guest sent home still sees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Plan = require(ReplicatedStorage.Shared.Executive)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local HeistResults = {}

local NAME = "HeistResults"
local C = Brand.Colours
local GOLD = Color3.fromRGB(232, 196, 120)
local EMERALD = Color3.fromRGB(70, 200, 140)
local RUBY = Color3.fromRGB(220, 70, 90)
local CARD = Color3.fromRGB(11, 12, 15)
local TILE = Color3.fromRGB(24, 26, 32)
local DOTS: { [string]: Color3 } = {
	maze = Color3.fromRGB(90, 140, 255),
	treasure = Color3.fromRGB(214, 176, 110),
	showdown = Color3.fromRGB(230, 120, 160),
	extract = Color3.fromRGB(70, 200, 140),
}
local SHORT: { [string]: string } = { maze = "Maze & security", treasure = "Treasury", showdown = "Showdown", extract = "Extraction" }

-- Each ending: the kicker, the title, and the phone's shorter kicker.
local HEADLINES: { [string]: { string } } = {
	complete = { "Extraction confirmed", "Executive Suite — operation complete", "Operation complete" },
	late = { "The lift left without you", "Executive Suite — what you carried out", "The lift left without you" },
	escaped = { "He held the Suite", "Executive Suite — the house kept its key", "He held the Suite" },
	failed = { "Out of time in the maze", "Executive Suite — the vault stayed shut", "The vault stayed shut" },
}

local shown: Frame? = nil
local last: { [string]: any }? = nil

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end
local function stroke(f: GuiObject, colour: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour
	s.Transparency = t
	s.Thickness = 1
	s.Parent = f
	return s
end
local function pad(f: GuiObject, x: number, y: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, x)
	p.PaddingRight = UDim.new(0, x)
	p.PaddingTop = UDim.new(0, y)
	p.PaddingBottom = UDim.new(0, y)
	p.Parent = f
end
local function blank(parent: Instance, name: string, size: UDim2, order: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.LayoutOrder = order or 0
	f.Parent = parent
	return f
end

local function clock(seconds: number?): string
	if type(seconds) ~= "number" then
		return "—"
	end
	return Plan.clock(seconds)
end

-- The run's figures: { label, value, shorter label }. A phone shows its six (Figma "Results Phone"),
-- a desktop all twelve in the Figma's order.
local function statsOf(m: { [string]: any }, phone: boolean): { { string } }
	local s = if type(m.stats) == "table" then m.stats else {}
	local function n(k: string): number
		return math.floor(tonumber(s[k]) or 0)
	end
	local event = { "Event time", clock(s.eventTime), "Event" }
	local clues = { "Clues found", string.format("%d / 7", n("clues")), "Clues" }
	local treasure = { "Treasure", string.format("%d / %d", n("treasures"), math.max(1, n("treasuresOf"))), "Treasure" }
	local tagged = { "Times tagged", tostring(n("tagged")), "Tagged" }
	local objectives = { "Objectives", string.format("%d / %d", n("objectives"), math.max(1, n("objectivesOf"))), "Objectives" }
	local alarms = { "Alarms", tostring(n("alarms")), "Alarms" }
	if phone then
		return { event, clues, treasure, tagged, objectives, alarms }
	end
	return {
		event,
		{ "Maze time", clock(s.mazeTime), "Maze" },
		clues,
		{ "Digits", string.format("%d / 10", n("digits")), "Digits" },
		treasure,
		alarms,
		tagged,
		{ "Guards evaded", tostring(n("evaded")), "Evaded" },
		objectives,
		{ "Scans dodged", string.format("%d / %d", n("dodged"), n("scans")), "Dodged" },
		{ "Challenges", string.format("%d / 3", n("challenges")), "Bonuses" },
		{ "Rating", tostring(m.rating or "C"), "Rating" },
	}
end

-- The biggest size (from `want` down) at which `text` fits on one line in `width`.
local function fitted(text: string, want: number, least: number, kind: any, width: number): number
	local size = want
	while size > least and Theme.measureAs(text, size, kind).X > width do
		size -= 1
	end
	return size
end

function HeistResults.isOpen(): boolean
	return shown ~= nil and shown.Parent ~= nil
end

function HeistResults.last(): { [string]: any }?
	return last
end

function HeistResults.close()
	if shown then
		Root.close(NAME)
	end
end

-- Continue: home now (the lift's report skipped: nothing changes), and the report put away.
local function continue()
	HeistResults.close()
	task.spawn(function()
		pcall(function()
			Remotes.func("AttractionAsk"):InvokeServer({ op = "act", id = "executive", act = "skip" })
		end)
	end)
end

function HeistResults.show(m: { [string]: any })
	last = m
	if shown then
		Root.close(NAME)
	end
	local phone = Root.phone()
	local size = Root.size()
	-- (Figma: 940 × 490 on a 1280 × 720 screen; 796 × 270 on a phone held sideways.)
	local W = if phone then math.min(1280, size.X - 60) else math.min(900, size.X - 24)
	local H = if phone then math.min(440, size.Y - 24) else math.min(450, size.Y - 24)
	local PX, PY = 26, 22
	local IW, IH = W - 2 * PX, H - 2 * PY
	local group = Instance.new("Frame")
	group.Name = NAME
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	group.Size = UDim2.fromOffset(W, H)
	group.BackgroundColor3 = CARD
	group.BackgroundTransparency = 0.02
	group:SetAttribute("NoCloseKey", true) -- (Continue is its close: the badge sits in that corner)
	corner(group, 18)
	stroke(group, GOLD, 0.35)
	pad(group, PX, PY)
	local outcome = tostring(m.outcome or "complete")
	local head = HEADLINES[outcome] or HEADLINES.complete
	local good = outcome == "complete"
	local total = math.floor(tonumber(m.total) or 0)
	local function at(parent: Instance, text: string, sz: number, kind: any, x: number, y: number, w: number, props: { [string]: any }?): TextLabel
		local t = Theme.text(parent, text, sz, kind, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 0), TextXAlignment = Enum.TextXAlignment.Left })
		if props then
			for k, v in props do
				(t :: any)[k] = v
			end
		end
		return t
	end

	-- The head: the kicker and the title (one line, as large as fits), the rating badge at the right.
	local badgeW = if phone then 0 else 124
	local top: number
	if phone then
		at(group, string.format("%s · %s · %s", head[3], tostring(m.rating or "C"), tostring(m.ratingName or "")), 11, "caps", 0, 0, math.floor(IW * 0.46), { Name = "Kicker", TextColor3 = if good then EMERALD else RUBY, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		top = 0
	else
		at(group, head[1] .. " · B4 → the Maison", 12, "caps", 0, 0, IW - badgeW - 16, { Name = "Kicker", TextColor3 = if good then EMERALD else RUBY })
		local titleW = IW - badgeW - 16
		at(group, head[2], fitted(head[2], 28, 18, "display", titleW), "display", 0, 22, titleW, { Name = "Title", TextWrapped = false })
		local badge = blank(group, "Rating", UDim2.fromOffset(badgeW, 76))
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.fromScale(1, 0)
		badge.BackgroundTransparency = 0.05
		badge.BackgroundColor3 = TILE
		corner(badge, 14)
		stroke(badge, GOLD, 0.3)
		Theme.text(badge, tostring(m.rating or "C"), 34, "display", { Name = "Grade", Position = UDim2.fromOffset(0, 6), TextColor3 = GOLD })
		Theme.text(badge, tostring(m.ratingName or ""), 11, "caps", { Name = "Title", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), TextColor3 = GOLD })
		top = 92
	end

	-- The left: the total (counting up), and what each part paid.
	local leftW = math.floor(IW * (if phone then 0.46 else 0.4))
	local gutter = if phone then 24 else 28
	local rightW = IW - leftW - gutter
	local left = blank(group, "Left", UDim2.fromOffset(leftW, IH - top))
	left.Position = UDim2.fromOffset(0, top)
	local y = if phone then 30 else 0
	at(left, "Total Gilt earned", 12, "caps", 0, y, leftW, { Name = "TotalTitle", TextColor3 = GOLD })
	local big = at(left, "0", if phone then 60 else 52, "display", 0, y + (if phone then 24 else 20), leftW, { Name = "Total", TextColor3 = Color3.fromRGB(246, 230, 196), TextWrapped = false })
	big:SetAttribute("Total", total)
	local footH = if phone then 66 else 46
	local rowH = if phone then 50 else 34
	local rowGap = if phone then 10 else 9
	local rowsTop = IH - top - (if phone then 0 else footH + 14) - (4 * rowH + 3 * rowGap)
	local ledger = if type(m.ledger) == "table" then m.ledger else {}
	for i, cat in Plan.Categories do
		local row = blank(left, "Row_" .. cat.id, UDim2.fromOffset(leftW, rowH), 10 + i)
		row.Position = UDim2.fromOffset(0, rowsTop + (i - 1) * (rowH + rowGap))
		row.BackgroundColor3 = TILE
		row.BackgroundTransparency = 0.2
		corner(row, 8)
		pad(row, 12, 0)
		local dot = blank(row, "Dot", UDim2.fromOffset(if phone then 10 else 7, if phone then 10 else 7))
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.Position = UDim2.fromScale(0, 0.5)
		dot.BackgroundTransparency = 0
		dot.BackgroundColor3 = DOTS[cat.id] or GOLD
		corner(dot, 5)
		Theme.text(row, if phone then SHORT[cat.id] or cat.name else cat.name, 13, "bodyMedium", { Name = "Name", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if phone then 22 else 16, 0.5, 0), Size = UDim2.new(0.62, -16, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone, TextWrapped = false })
		Theme.text(row, Rules.format(math.floor(tonumber(ledger[cat.id]) or 0)), 14, "bodyBold", { Name = "Amount", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.38, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.bone, TextWrapped = false })
	end

	-- The right: the run's figures (a label on one line: the shorter one when the long won't fit).
	local right = blank(group, "Right", UDim2.fromOffset(rightW, IH - top))
	right.Position = UDim2.fromOffset(leftW + gutter, top)
	local stats = statsOf(m, phone)
	local cols = if phone then 2 else 3
	local rows = math.ceil(#stats / cols)
	local gap = 8
	local gridTop = 0
	if not phone then
		at(right, "Your heist", 12, "caps", 0, 0, rightW, { Name = "StatsTitle", TextColor3 = GOLD })
		gridTop = 22
	end
	local gridBottom = IH - top - footH - (if phone then 12 else 14)
	local tileW = math.floor((rightW - gap * (cols - 1)) / cols)
	local tileH = math.min(if phone then 104 else 54, math.floor((gridBottom - gridTop - gap * (rows - 1)) / rows))
	local grid = blank(right, "Stats", UDim2.fromOffset(rightW, rows * tileH + (rows - 1) * gap))
	grid.Position = UDim2.fromOffset(0, gridTop)
	local labelSize = 10
	for i, st in stats do
		local col = (i - 1) % cols
		local row = math.floor((i - 1) / cols)
		local t = blank(grid, "Stat_" .. string.gsub(st[1], " ", ""), UDim2.fromOffset(tileW, tileH))
		t.Position = UDim2.fromOffset(col * (tileW + gap), row * (tileH + gap))
		t.BackgroundTransparency = 0.15
		t.BackgroundColor3 = TILE
		corner(t, 10)
		stroke(t, Color3.fromRGB(255, 255, 255), 0.92)
		pad(t, 12, if phone then 12 else 7)
		local label = if Theme.measureAs(st[1], labelSize, "caps").X <= tileW - 24 then st[1] else st[3]
		Theme.text(t, label, labelSize, "caps", { Name = "Label", Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		Theme.text(t, st[2], if phone then 22 else 16, "bodyBold", { Name = "Value", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone, TextWrapped = false })
	end

	-- The foot: Continue (the whole right column on a phone), and the house's word on the left.
	local goW = if phone then rightW else 170
	local go = Theme.key(group, "Continue", true, continue, goW)
	go.Name = "Key_Continue"
	go.AnchorPoint = Vector2.new(1, 1)
	go.Position = UDim2.fromScale(1, 1)
	go.Size = UDim2.fromOffset(goW, footH)
	if not phone then
		Theme.text(group, "Paid as you earned it and confirmed by the house: skipping this report changes nothing.", 12, "body", { Name = "Note", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 1, -footH / 2), Size = UDim2.new(0, IW - goW - 24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	end

	shown = group
	group.Parent = Root.panels
	Root.open(NAME, group, function()
		if shown == group then
			shown = nil
		end
	end, true)
	-- The total counts up (eased) to the server's figure, which is what it ends on, always.
	big.Text = Rules.format(0)
	task.spawn(function()
		local t0 = os.clock()
		local span = if total > 0 then 2.2 else 0
		while shown == group and os.clock() - t0 < span do
			local f = (os.clock() - t0) / span
			local eased = 1 - (1 - f) ^ 3
			big.Text = Rules.format(math.floor(total * eased))
			task.wait(1 / 30)
		end
		big.Text = Rules.format(total)
	end)
	pcall(function()
		group.Size = UDim2.fromOffset(W, H - 18)
		TweenService:Create(group, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(W, H) }):Play()
	end)
	local _ = Players
end

return HeistResults
