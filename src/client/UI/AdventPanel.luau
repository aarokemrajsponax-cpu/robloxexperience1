--!strict
-- (Build 111) The Christmas Calendar on screen (shared/Advent, kept by server/Calendar): twenty-
-- five gifts in a grid of wrapping paper. The ones unwrapped show what was inside; the next one
-- glows with a bow when it's ready (a tap, or the Unwrap key, opens it: the box shakes, bursts, and
-- the gift's moment plays once the server has given it); every gift still wrapped says what's in it
-- when tapped (nothing is a surprise that could disappoint, and nothing is random). A missed day
-- loses nothing: the next gift simply waits. The server decides everything; this only shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Advent = require(ReplicatedStorage.Shared.Advent)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Acquired = require(script.Parent.Acquired)
local ProductArt = require(script.Parent.ProductArt)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local AdventPanel = {}

local NAME = "Calendar"
local rgb = Color3.fromRGB
local RED = rgb(176, 28, 40)
local GREEN = rgb(24, 112, 64)
local GOLD = rgb(236, 200, 110)
local PAPERS = { RED, GREEN, rgb(150, 30, 60), rgb(20, 90, 80) }

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end

local function label(parent: Instance, text: string, size: number, font: Font, colour: Color3, y: number, h: number, z: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 4, y, 0)
	l.Size = UDim2.new(1, -8, h, 0)
	l.Text = text
	l.TextScaled = true
	l.TextWrapped = true
	l.FontFace = font
	l.TextColor3 = colour
	l.ZIndex = z
	l.Parent = parent
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = size
	fit.MinTextSize = 7
	fit.Parent = l
	return l
end

local function until_(seconds: number): string
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	return if h > 0 then string.format("%d h %d min", h, m) else string.format("%d min", math.max(1, m))
end

-- One gift in the grid: unwrapped, the next (ready or waiting for tomorrow), or still wrapped.
local function box(parent: Instance, n: number, s: { [string]: any }, onUnwrap: () -> ()): TextButton
	local gift = Advent.Gifts[n]
	local opened = n <= (s.opened or 0)
	local isNext = n == (s.opened or 0) + 1
	local b = Instance.new("TextButton")
	b.Name = "Gift_" .. n
	b.AutoButtonColor = false
	b.Text = ""
	b.LayoutOrder = n
	b.BackgroundColor3 = if opened then rgb(18, 34, 26) else PAPERS[(n % #PAPERS) + 1]
	b.Parent = parent
	corner(b, 10)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if isNext and s.ready then GOLD elseif opened then rgb(90, 170, 120) else rgb(255, 230, 180)
	edge.Transparency = if isNext and s.ready then 0 elseif opened then 0.5 else 0.75
	edge.Thickness = if isNext and s.ready then 2 else 1
	edge.Parent = b
	if opened then
		label(b, gift.glyph, 30, Brand.Fonts.display, Color3.new(1, 1, 1), 0.06, 0.5, 3)
		label(b, gift.name, 11, Brand.Fonts.bodyBold, rgb(200, 236, 210), 0.56, 0.38, 3)
		local tick = label(b, "✓", 12, Brand.Fonts.heavy, rgb(120, 230, 160), 0, 0.22, 4)
		tick.Size = UDim2.new(0.3, 0, 0.22, 0)
		tick.Position = UDim2.new(0.7, 0, 0.02, 0)
	else
		-- Wrapping paper: a gold ribbon each way, the day's number, and a star on a Christmas piece.
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(170, 170, 170))
		shade.Parent = b
		for _, vertical in { true, false } do
			local r = Instance.new("Frame")
			r.BorderSizePixel = 0
			r.BackgroundColor3 = GOLD
			r.BackgroundTransparency = 0.1
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.fromScale(0.5, 0.5)
			r.Size = if vertical then UDim2.new(0, 6, 1, 0) else UDim2.new(1, 0, 0, 6)
			r.ZIndex = 2
			r.Parent = b
		end
		local num = label(b, tostring(n), 22, Brand.Fonts.display, Color3.new(1, 1, 1), 0.2, 0.6, 4)
		num.TextStrokeTransparency = 0.4
		if gift.item then
			local star = label(b, "⭐", 14, Brand.Fonts.heavy, rgb(255, 236, 150), 0, 0.26, 4)
			star.Size = UDim2.new(0.34, 0, 0.26, 0)
			star.Position = UDim2.new(0.66, 0, 0.02, 0)
		end
		if isNext and s.ready then
			local bow = label(b, "🎀", 22, Brand.Fonts.display, Color3.new(1, 1, 1), -0.12, 0.4, 5)
			bow.Name = "Bow"
			-- (It glows, breathing, until it's opened; nothing moves with reduced motion.)
			if Ease.motionScale >= 0.3 then
				TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 4, Transparency = 0.3 }):Play()
			end
		end
	end
	b.Activated:Connect(function()
		if isNext and s.ready then
			onUnwrap()
		elseif opened then
			-- (Build 138: its Gilt was so many hours of what the guest earned then; not said again here.)
			Toast.show("Day " .. n .. " · " .. gift.name, if gift.item then "Unwrapped: a Christmas piece for your wardrobe, and its Gilt." else "Unwrapped: its Gilt is in your purse.", 3)
		else
			Toast.show("Day " .. n .. " · still wrapped", gift.name .. ": " .. Advent.words(gift, tonumber(s.hourly)) .. ".", 3.5)
		end
	end)
	return b
end

-- Opens the next gift: the box shakes and bursts, then the server's gift plays as its moment.
local function unwrap(grid: Instance, s: { [string]: any }, ask: (request: { [string]: any }) -> any, again: (state: { [string]: any }) -> ())
	local n = (s.opened or 0) + 1
	local b = grid:FindFirstChild("Gift_" .. n)
	if b and b:IsA("GuiObject") and Ease.motionScale >= 0.3 then
		for _, a in { 8, -8, 6, -6, 0 } do
			TweenService:Create(b, TweenInfo.new(0.06), { Rotation = a }):Play()
			task.wait(0.06)
		end
	end
	local r = ask({ op = "open" })
	if type(r) ~= "table" or r.ok ~= true then
		Toast.show("The Christmas Calendar", if type(r) == "table" and r.why then tostring(r.why) else "One moment: try again.", 3)
		return
	end
	pcall(Sound.play, "reward", 0.8)
	local gift = Advent.Gifts[tonumber(r.gift) or n] or Advent.Gifts[n]
	again(r)
	local piece = r.piece
	local g = tostring(math.floor(tonumber(r.gilt) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	local lines = { (if g:sub(1, 1) == "," then g:sub(2) else g) .. " Gilt" }
	if (tonumber(r.xp) or 0) > 0 then
		table.insert(lines, tostring(r.xp) .. " XP")
	end
	if type(piece) == "table" then
		table.insert(lines, tostring(piece.name) .. ", yours to wear")
	end
	Acquired.show({
		kicker = string.format("The Christmas Calendar · Day %d", tonumber(r.gift) or n),
		title = gift.name,
		line = table.concat(lines, "  ·  "),
		glyph = gift.glyph,
		tone = rgb(255, 210, 120),
		art = if type(piece) == "table" then function(holder: Frame, px: number)
			local a = ProductArt.draw(holder, piece.kind, piece.style, px)
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Position = UDim2.fromScale(0.5, 0.5)
		end else nil,
	})
end

function AdventPanel.draw(s: { [string]: any }, ask: (request: { [string]: any }) -> any)
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local size = Root.size()
	local w = Root.panelWidth(600)
	local h = math.min(620, size.Y - 24)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), nil, nil, "christmas")
	local list = Theme.list(content, 6)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local opened = tonumber(s.opened) or 0
	Theme.text(content, "The Christmas Calendar", 11, "caps", { LayoutOrder = 1, TextColor3 = GOLD })
	local headline = if opened >= Advent.DAYS then "Merry Christmas: every gift unwrapped" elseif s.ready then string.format("Gift %d is waiting for you", opened + 1) else "Today's gift is unwrapped"
	Theme.text(content, headline, 22, "display", { LayoutOrder = 2 })
	Theme.text(content, string.format("%d of %d unwrapped. One a day for every day you visit; miss a day and nothing's lost. ⭐ marks a Christmas piece for your wardrobe.", opened, Advent.DAYS), 12, "body", { LayoutOrder = 3, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	-- The grid, in a scroll so a phone shows it too.
	local inner = math.max(220, w - 48)
	local cols = 5
	local gap = 6
	local cell = math.floor((inner - gap * (cols - 1)) / cols)
	local cellH = math.floor(cell * 0.92)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Gifts"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 4
	-- (Room for the words above and the keys below on any screen: the grid scrolls in what's left.)
	scroll.Size = UDim2.new(1, 0, 0, math.max(110, h - 270))
	scroll.CanvasSize = UDim2.fromOffset(0, 5 * (cellH + gap))
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GOLD
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = content
	local grid = Instance.new("UIGridLayout")
	-- (Five to a row whatever the scroll bar takes: each a fifth of the width.)
	grid.CellSize = UDim2.new(0.2, -gap, 0, cellH)
	grid.CellPadding = UDim2.fromOffset(gap, gap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = scroll
	local busy = false
	local function onUnwrap()
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			unwrap(scroll, s, ask, function(state)
				AdventPanel.draw(state, ask)
			end)
			busy = false
		end)
	end
	for n = 1, Advent.DAYS do
		box(scroll, n, s, onUnwrap)
	end
	-- (The next gift in view: a phone scrolls to its row.)
	local row = math.floor(math.min(opened, Advent.DAYS - 1) / cols)
	scroll.CanvasPosition = Vector2.new(0, math.max(0, row - 1) * (cellH + gap))
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 5
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.Parent = content
	Theme.list(foot, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	if s.ready and opened < Advent.DAYS then
		Theme.key(foot, string.format("Unwrap gift %d", opened + 1), true, onUnwrap, 220).LayoutOrder = 1
	else
		local when = if opened >= Advent.DAYS then "Merry Christmas from the Maison." else "The next gift is ready in " .. until_(tonumber(s.nextIn) or 0) .. "."
		Theme.text(foot, when, 13, "bodyBold", { LayoutOrder = 1, TextColor3 = GOLD, Size = UDim2.new(1, -150, 1, 0) })
	end
	Theme.key(foot, "Close", false, function()
		Root.close(NAME)
	end, 120).LayoutOrder = 2
	Root.open(NAME, group)
end

return AdventPanel
