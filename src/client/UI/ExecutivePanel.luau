--!strict
-- (Build 115) The Quartermaster's board, at his desk in the Executive's Anteroom and at the Grand
-- Hall's kiosk (Figma: "Stealth Toolkit" and "Announcement & Entry"). On the left, TONIGHT'S
-- HEIST: when the next one leaves (by the server's clock), how many are in, and the way in. On the
-- right, THE STEALTH TOOLKIT: six optional upgrades, each with what it does, its level, what it
-- does at each level, and its exact next price on its key (or OWNED · MAX). The server takes the
-- price (its own figure, never the screen's) and says what was bought; the board shows only what
-- it's told. Nothing here is needed to finish a heist, and nothing here changes what one pays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Config = require(ReplicatedStorage.Shared.Config)
local Plan = require(ReplicatedStorage.Shared.Executive)
local ProductConfig = require(ReplicatedStorage.Shared.ProductConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local ExecutivePanel = {}

local NAME = "Quartermaster"
local C = Brand.Colours
local GOLD = Color3.fromRGB(232, 196, 120)
local EMERALD = Color3.fromRGB(70, 200, 140)
local CARD = Color3.fromRGB(14, 15, 19)
local TILE = Color3.fromRGB(22, 24, 30)

-- Set by Main: the way to the heist's lift (into it from the Anteroom, or to the Anteroom first).
ExecutivePanel.join = function() end

local levels: { [string]: number } = {}
local body: Frame? = nil

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end
local function stroke(f: GuiObject, colour: Color3, t: number): UIStroke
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

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

local function gilt(): number
	return tonumber(Players.LocalPlayer:GetAttribute("Gilt")) or 0
end

local draw: () -> ()

local function buy(t: Plan.Tool)
	task.spawn(function()
		local r = ask({ op = "act", id = "executive", act = "buy", what = t.id })
		if r and r.ok == true then
			levels[t.id] = tonumber(r.level) or (levels[t.id] or 0) + 1
			Toast.show(string.format("%s · level %d", t.name, levels[t.id]), string.format("−%s Gilt · confirmed by the house", Rules.format(tonumber(r.price) or 0)), 3)
			draw()
		elseif r then
			Toast.refused(r, "Not just now.")
		else
			Toast.show("Not just now", "The house couldn't answer. Try again in a moment.", 3)
		end
	end)
end

-- One tool's card: its glyph, name, what it does (at each level), its level pips, its key.
local function toolCard(parent: Instance, t: Plan.Tool, order: number, w: number, h: number)
	local level = levels[t.id] or 0
	local most = #t.prices
	local f = blank(parent, "Tool_" .. t.id, UDim2.fromOffset(w, h), order)
	f.BackgroundTransparency = 0.08
	f.BackgroundColor3 = TILE
	corner(f, 12)
	stroke(f, if level > 0 then EMERALD else GOLD, if level > 0 then 0.45 else 0.6)
	pad(f, 12, 10)
	local glyph = blank(f, "Glyph", UDim2.fromOffset(28, 28))
	glyph.BackgroundTransparency = 0.4
	glyph.BackgroundColor3 = Color3.fromRGB(40, 36, 30)
	corner(glyph, 8)
	stroke(glyph, GOLD, 0.5)
	Theme.text(glyph, t.glyph, 16, "bodyBold", { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = GOLD })
	Theme.text(f, t.name, 14, "caps", { Name = "Name", Position = UDim2.fromOffset(38, 5), Size = UDim2.new(1, -38, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone })
	Theme.text(f, t.line, 12, "body", { Name = "Line", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	-- (Build 137) Its three levels as pills, each its figure: lit gold where owned, the next one
	-- ringed (what the key buys), the rest dim. What the figures measure, under them.
	local pills = blank(f, "Level", UDim2.new(1, 0, 0, 26))
	pills.AnchorPoint = Vector2.new(0, 1)
	pills.Position = UDim2.new(0, 0, 1, -44)
	pills:SetAttribute("Level", level)
	local gap = 6
	local pw = math.floor((w - 24 - gap * (most - 1)) / most)
	for i = 1, most do
		local owned = i <= level
		local nextOne = i == level + 1
		local p = Theme.text(pills, t.short[i] or t.levels[i], 13, "bodyBold", {
			Name = "Pip" .. i,
			AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.fromOffset((i - 1) * (pw + gap), 0),
			Size = UDim2.fromOffset(pw, 26),
			TextWrapped = false,
			BackgroundTransparency = if owned then 0 else 0.2,
			BackgroundColor3 = if owned then GOLD else Color3.fromRGB(28, 29, 34),
			TextColor3 = if owned then C.nearBlack elseif nextOne then C.lightGold else C.dim,
		})
		p:SetAttribute("Owned", owned)
		corner(p, 13)
		if not owned then
			stroke(p, if nextOne then GOLD else Color3.fromRGB(70, 72, 80), if nextOne then 0.2 else 0.5)
		end
	end
	local unit = Theme.text(f, t.unit, 10, "caps", { Name = "Unit", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -74), Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	Theme.fit(unit, 10, 8)
	-- The key: Buy (or Upgrade) with its exact price, or OWNED · MAX.
	local key: TextButton
	if level >= most then
		key = Theme.key(f, "Owned · max", false, function() end, w - 24)
		key.Active = false
		key.AutoButtonColor = false
	else
		local price = t.prices[level + 1]
		key = Theme.key(f, string.format("%s · %s", if level > 0 then "Upgrade" else "Buy", Rules.format(price)), true, function()
			buy(t)
		end, w - 24)
		key:SetAttribute("Price", price)
	end
	key.Name = "Key_" .. t.id
	key.Size = UDim2.new(1, 0, 0, 36)
	-- (Build 136) A long price on a narrow card ("UPGRADE · 900,000") wrapped onto two lines in
	-- the key: it's set a size smaller to fit on one.
	key.TextWrapped = false
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = key.TextSize
	fit.MinTextSize = 9
	fit.Parent = key
	if Theme.measure(key.Text, key.TextSize, key.FontFace).X > w - 24 - 20 then
		key.TextScaled = true
	end
	key.AnchorPoint = Vector2.new(0, 1)
	key.Position = UDim2.fromScale(0, 1)
end

-- TONIGHT'S HEIST: the next one's clock and how many are in; the way in.
local function heistCard(parent: Instance, w: number, h: number, order: number)
	local f = blank(parent, "Tonight", UDim2.fromOffset(w, h), order)
	f.BackgroundTransparency = 0.04
	f.BackgroundColor3 = CARD
	corner(f, 14)
	stroke(f, GOLD, 0.45)
	pad(f, 16, 14)
	local list = Theme.list(f, 6)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	Theme.text(f, "The Executive Suite", 12, "caps", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
	Theme.text(f, "Tonight's heist", 24, "display", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left })
	local cap = tonumber(Workspace:GetAttribute("HeistCapacity")) or Plan.CAPACITY
	-- (Build 137) The heist in four icons, a few words each.
	for i, line in {
		{ "⏰", "Leaves at the top of every hour" },
		{ "🚪", "Join in the 5 minutes before" },
		{ "👥", string.format("Up to %d guests · own loot each", math.min(cap, Plan.CAPACITY)) },
		{ "⬇️", "No group needed: just join" },
	} do
		Theme.text(f, line[1] .. "   " .. line[2], 13, "bodyMedium", { Name = "Fact" .. i, LayoutOrder = 2 + i, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone })
	end
	local tiles = blank(f, "Tiles", UDim2.new(1, 0, 0, 52), 10)
	local half = math.floor((w - 32 - 8) / 2)
	local function tile(name: string, label: string, x: number): TextLabel
		local t = blank(tiles, name, UDim2.fromOffset(half, 52))
		t.Position = UDim2.fromOffset(x, 0)
		t.BackgroundTransparency = 0.1
		t.BackgroundColor3 = TILE
		corner(t, 10)
		pad(t, 10, 6)
		Theme.text(t, label, 11, "caps", { Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
		return Theme.text(t, "—", 20, "bodyBold", { Name = "Value", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone })
	end
	local nextAt = tile("Next", "Next heist", 0)
	local inNow = tile("Guests", "Guests in", half + 8)
	-- (Build 122) Between heists the key opens one now, for Robux (Open the Executive Suite).
	local openNowPrice = (ProductConfig.byKey.executiveOpenNow and ProductConfig.byKey.executiveOpenNow.Pricing.ReferencePrice) or 299
	local key: TextButton
	key = Theme.key(f, "Join the heist", true, function()
		if key:GetAttribute("OpenNow") == true then
			task.spawn(function()
				local r = ask({ op = "act", id = "executive", act = "openNow" })
				if r and r.ok ~= true and type(r.why) == "string" then
					Toast.show("The Executive Suite", r.why, 3)
				end
			end)
			return
		end
		Root.close(NAME)
		ExecutivePanel.join()
	end, w - 32)
	key.LayoutOrder = 11
	key.Size = UDim2.new(1, 0, 0, 42)
	Theme.text(f, "The Stealth Toolkit is optional: every heist can be finished without it.", 11, "body", { LayoutOrder = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	local function refresh()
		local start = tonumber(Workspace:GetAttribute("HeistStart")) or 0
		local open = Workspace:GetAttribute("HeistOpen") == true
		local joined = tonumber(Workspace:GetAttribute("HeistJoined")) or 0
		local left = start - now()
		nextAt.Text = if start > 0 then Plan.clock(left) else "—"
		inNow.Text = string.format("%d / %d", joined, cap)
		key:SetAttribute("OpenNow", not open)
		if open and joined < cap then
			Theme.keyState(key, "idle", "Join the heist")
		elseif open then
			Theme.keyState(key, "disabled", "This heist is full")
		else
			Theme.keyState(key, "idle", string.format("Open a heist now  ·  %d Robux", openNowPrice))
		end
	end
	refresh()
	task.spawn(function()
		while f.Parent and body ~= nil do
			task.wait(1)
			if f.Parent then
				refresh()
			end
		end
	end)
end

draw = function()
	local b = body
	if not b then
		return
	end
	for _, c in b:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local phone = Root.phone()
	local W = b.Size.X.Offset
	local bal = b.Parent and b.Parent:FindFirstChild("Balance")
	local amount = bal and bal:FindFirstChild("Amount")
	if amount and amount:IsA("TextLabel") then
		amount.Text = Rules.format(gilt())
	end
	if phone then
		-- One column: the heist, then the toolkit two across.
		local list = Theme.list(b, 10)
		list.HorizontalAlignment = Enum.HorizontalAlignment.Left
		heistCard(b, W - 8, 330, 1)
		local grid = blank(b, "Grid", UDim2.new(1, 0, 0, 0), 2)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		local cw = math.floor((W - 8 - 10) / 2)
		for i, t in Plan.Toolkit do
			local holder = blank(grid, "Cell" .. i, UDim2.fromOffset(cw, 196))
			holder.Position = UDim2.fromOffset(((i - 1) % 2) * (cw + 10), math.floor((i - 1) / 2) * 206)
			toolCard(holder, t, i, cw, 196)
		end
		grid.Size = UDim2.new(1, 0, 0, math.ceil(#Plan.Toolkit / 2) * 206)
	else
		local leftW = 270
		heistCard(b, leftW, 410, 1)
		local grid = blank(b, "Grid", UDim2.new(1, -(leftW + 16), 1, 0))
		grid.Position = UDim2.fromOffset(leftW + 16, 0)
		local gw = W - leftW - 16
		local cw = math.floor((gw - 2 * 12) / 3)
		local ch = 199
		for i, t in Plan.Toolkit do
			local holder = blank(grid, "Cell" .. i, UDim2.fromOffset(cw, ch))
			holder.Position = UDim2.fromOffset(((i - 1) % 3) * (cw + 12), math.floor((i - 1) / 3) * (ch + 12))
			toolCard(holder, t, i, cw, ch)
		end
	end
end

function ExecutivePanel.isOpen(): boolean
	return Root.isOpen(NAME)
end

function ExecutivePanel.levels(): { [string]: number }
	return levels
end

function ExecutivePanel.open()
	if Root.isOpen(NAME) then
		return
	end
	local phone = Root.phone()
	local size = Root.size()
	local W = math.min(if phone then 760 else 940, size.X - 24)
	local H = math.min(if phone then size.Y - 20 else 540, size.Y - 20)
	local group = Instance.new("Frame")
	group.Name = NAME
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	group.Size = UDim2.fromOffset(W, H)
	group.BackgroundColor3 = CARD
	group.BackgroundTransparency = 0.02
	corner(group, 18)
	stroke(group, GOLD, 0.4)
	pad(group, 20, 16)
	Theme.text(group, "The Quartermaster", 12, "caps", { Name = "Kicker", Size = UDim2.new(1, -200, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
	Theme.text(group, "The Stealth Toolkit", if phone then 22 else 28, "display", { Name = "Title", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, -200, 0, 0), TextXAlignment = Enum.TextXAlignment.Left })
	Theme.text(group, "Optional upgrades for the maze, kept for every heist. Nothing here is needed to finish one, and nothing here changes what a heist pays.", 12, "body", { Name = "Lede", Position = UDim2.fromOffset(0, if phone then 46 else 54), Size = UDim2.new(1, -40, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	-- The guest's own Gilt (to the right of the title), and Close.
	local balance = blank(group, "Balance", UDim2.fromOffset(150, 30))
	balance.AnchorPoint = Vector2.new(1, 0)
	balance.Position = UDim2.new(1, -48, 0, 0)
	balance.BackgroundTransparency = 0.2
	balance.BackgroundColor3 = TILE
	corner(balance, 15)
	Theme.text(balance, "● " .. Rules.format(gilt()), 14, "bodyBold", { Name = "Amount", Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = GOLD })
	local close = Theme.key(group, "×", false, function()
		Root.close(NAME)
	end, 36)
	close.Name = "Key_Close"
	close.Size = UDim2.fromOffset(36, 36)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, -4)
	local top = if phone then 86 else 96
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Body"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(0, top)
	scroll.Size = UDim2.new(1, 0, 1, -top)
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = if phone then 4 else 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = group
	local inner = blank(scroll, "Inner", UDim2.new(0, W - 40, 0, 0))
	inner.AutomaticSize = Enum.AutomaticSize.Y
	if not phone then
		inner.Size = UDim2.new(0, W - 40, 0, H - top - 32)
	end
	body = inner
	group.Parent = Root.panels
	Root.open(NAME, group, function()
		body = nil
	end)
	draw()
	-- The server's word on what's owned (then drawn again with it).
	task.spawn(function()
		local r = ask({ op = "act", id = "executive", act = "shop" })
		if r and r.ok == true and type(r.toolkit) == "table" then
			for _, t in Plan.Toolkit do
				levels[t.id] = math.floor(tonumber((r.toolkit :: any)[t.id]) or 0)
			end
			draw()
		end
	end)
	local _ = Config
end

return ExecutivePanel
