--!strict
-- Steal a Luxe's board (at the lectern in the Luxe Lounge, or Upgrades in the residence): a bigger
-- bag, quiet shoes and the banker's cut, each with what it does now, what the next does and its
-- price in Gilt; Stride (trained on the Lounge's treadmills: the level, the points, the next); the
-- golden treadmill (double Stride) for Gems; and the guest's records. Every figure and price is the
-- server's (AttractionAsk "state"); buying asks the server, which takes the price or says why not.
-- (Build 137) Drawn as pictures, not paragraphs: each upgrade a card (its glyph, its level pips,
-- now and next, its price on the key), Speed a meter, the records three tiles, the Collection its
-- rank and a bar for every wing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Info = require(script.Parent.Info)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local LuxePanel = {}

local NAME = "LuxeBoard"
local C = Brand.Colours
local GOLD = Color3.fromRGB(255, 204, 90)
local EMERALD = Color3.fromRGB(80, 200, 140)
local BLACK = Color3.new(0, 0, 0)

local UPGRADES = {
	{ key = "bag", name = "A bigger bag", icon = "🎒", accent = Color3.fromRGB(230, 170, 80) },
	{ key = "quiet", name = "Quiet shoes", icon = "👟", accent = Color3.fromRGB(120, 170, 240) },
	{ key = "banker", name = "The banker's cut", icon = "💰", accent = Color3.fromRGB(90, 200, 130) },
	{ key = "hands", name = "Quick hands", icon = "✋", accent = Color3.fromRGB(220, 120, 160) },
}

local function corner(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function stroke(o: Instance, colour: Color3, transparency: number)
	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Color = colour
	st.Transparency = transparency
	st.Parent = o
end

local function blank(parent: Instance, name: string, size: UDim2, order: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = size
	f.LayoutOrder = order or 0
	f.Parent = parent
	return f
end

-- A card's ground: the accent, deep and glassy, with a thin ring.
local function card(parent: Instance, name: string, size: UDim2, accent: Color3, order: number?): Frame
	local f = blank(parent, name, size, order)
	f.BackgroundTransparency = 0.12
	f.BackgroundColor3 = accent:Lerp(BLACK, 0.86)
	corner(f, 12)
	stroke(f, accent, 0.55)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new(0, 0.25)
	g.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 9)
	pad.PaddingRight = UDim.new(0, 9)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = f
	return f
end

-- One line of words on a card, sized to fit its width on one line.
type Kind = "body" | "bodyBold" | "caps"
local function line(parent: Instance, name: string, text: string, size: number, kind: Kind, y: number, colour: Color3, x: number?): TextLabel
	local l = Theme.text(parent, text, size, kind, {
		Name = name,
		AutomaticSize = Enum.AutomaticSize.None,
		Position = UDim2.fromOffset(x or 0, y),
		Size = UDim2.new(1, -(x or 0), 0, size + 4),
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = colour,
	})
	Theme.fit(l, size, math.max(9, size - 4))
	return l
end

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	if ok and type(r) == "table" then
		return r
	end
	return nil
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- One upgrade's card: its glyph and name, its level as pips, what it does now and what the next
-- level does, and its price on the key (or At its best). Wide (one column): the key at the right.
local function upgradeCard(parent: Instance, order: number, spec: { [string]: any }, u: { [string]: any }, wide: boolean, buy: () -> ()): Frame
	local accent: Color3 = spec.accent
	local level, top = tonumber(u.level) or 1, tonumber(u.top) or 1
	local f = card(parent, "Upgrade", UDim2.new(), accent, order)
	f:SetAttribute("Level", level)
	local words = blank(f, "Words", UDim2.new(1, if wide then -150 else 0, 1, 0))
	local disc = Info.disc(words, spec.icon, 34, accent, "Icon")
	disc.Position = UDim2.fromOffset(0, 0)
	line(words, "Title", spec.name, 14, "bodyBold", 0, C.bone, 44)
	line(words, "Tier", string.format("Level %d of %d", level, top), 10, "caps", 19, Info.lift(accent, 0.35), 44)
	local pips = Info.pips(words, level, top, accent, nil, 7)
	pips.Position = UDim2.fromOffset(0, 42)
	line(words, "Now", "Now: " .. tostring(u.now or ""), 12, "body", 54, C.smoke)
	if u.nextLine then
		line(words, "Next", "Next: " .. tostring(u.nextLine), 12, "body", 70, C.lightGold)
	end
	local price = tonumber(u.price)
	local key = Theme.key(f, if price then Rules.format(price) .. " Gilt" else "At its best", price ~= nil, function()
		if price then
			buy()
		end
	end, 140)
	key.Name = "Key"
	key.TextWrapped = false
	if wide then
		key.AnchorPoint = Vector2.new(1, 0.5)
		key.Position = UDim2.new(1, 0, 0.5, 0)
	else
		key.AnchorPoint = Vector2.new(0, 1)
		key.Position = UDim2.new(0, 0, 1, 0)
		key.Size = UDim2.new(1, 0, 0, 32)
	end
	if not price then
		key.Active = false
		key.AutoButtonColor = false
	end
	return f
end

-- (Build 127) Set by Main: an upgrade bought (the goal card's first upgrade is done).
LuxePanel.bought = function() end

function LuxePanel.open()
	if Root.isOpen(NAME) then
		return
	end
	local w = Root.panelWidth(560)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 600))
	Theme.fitHeight(group, content)
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Steal a Luxe", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, "The Upgrades", 26, "display", { LayoutOrder = 2 })
	Theme.text(content, "Carry more, be seen less, lift quicker, bank more. Every upgrade is yours for good.", 13, "body", { LayoutOrder = 3, TextColor3 = C.smoke })
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.AutomaticSize = Enum.AutomaticSize.Y
	rows.Size = UDim2.new(1, 0, 0, 0)
	rows.LayoutOrder = 4
	rows.Parent = content
	Theme.list(rows, 10).VerticalAlignment = Enum.VerticalAlignment.Top
	local loading = Theme.text(rows, "One moment.", 13, "body", { LayoutOrder = 1, TextColor3 = C.smoke })

	local fill: (u: { [string]: any }) -> ()
	local busy = false
	local function buy(request: { [string]: any })
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local r = ask(request)
			busy = false
			if not r then
				Toast.show("Not just now", "The house couldn't be reached. Try again in a moment.", 3)
			elseif r.ok ~= true then
				Toast.refused(r)
			elseif type(r.upgrades) == "table" and group.Parent then
				Theme.haptic()
				Toast.show("Yours", "The upgrade is yours, for good.", 2.5)
				LuxePanel.bought()
				fill(r.upgrades)
			end
		end)
	end

	fill = function(u: { [string]: any })
		clear(rows)
		-- The four upgrades: two to a row when there's room, else one a row with the key beside.
		local inner = w - 48
		local two = inner >= 440
		local grid = blank(rows, "Upgrades", UDim2.new(1, 0, 0, 0), 1)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		local gl = Instance.new("UIGridLayout")
		gl.CellPadding = UDim2.fromOffset(8, 8)
		gl.CellSize = if two then UDim2.new(0.5, -4, 0, 132) else UDim2.new(1, 0, 0, 96)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid
		for i, spec in UPGRADES do
			local row = u[spec.key]
			if type(row) == "table" then
				upgradeCard(grid, i, spec, row, not two, function()
					buy({ op = "act", id = "luxe", act = "upgrade", what = spec.key })
				end)
			end
		end

		-- Speed: the level as a meter of its points, what it gives, where to train it; and the
		-- golden treadmill beside it, for Gems.
		local st = if type(u.stride) == "table" then u.stride else {}
		local level, top = tonumber(st.level) or 1, tonumber(st.top) or 1
		local points, nextAt, from = tonumber(st.points) or 0, tonumber(st.next), tonumber(st.from) or 0
		local speed = card(rows, "Speed", UDim2.new(1, 0, 0, 0), EMERALD, 2)
		speed.AutomaticSize = Enum.AutomaticSize.Y
		Theme.list(speed, 6).VerticalAlignment = Enum.VerticalAlignment.Top
		local head = blank(speed, "Head", UDim2.new(1, 0, 0, 36), 1)
		local sd = Info.disc(head, "🏃", 34, EMERALD, "Icon")
		sd.Position = UDim2.fromOffset(0, 0)
		line(head, "Title", string.format("Speed  ·  level %d of %d", level, top), 14, "bodyBold", 0, C.bone, 44)
		line(head, "Gives", string.format("+%d%% faster in the residence", tonumber(st.faster) or 0), 12, "body", 19, Info.lift(EMERALD, 0.35), 44)
		local share = if nextAt and nextAt > from then (points - from) / (nextAt - from) else 1
		Info.meter(speed, share, EMERALD, 2, 10)
		local under = blank(speed, "Under", UDim2.new(1, 0, 0, 16), 3)
		line(under, "Points", if nextAt then string.format("%d of %d points to the next level", points, nextAt) else "The highest level", 11, "bodyBold", 0, C.bone)
		Info.chip(speed, "🏃", "Train on the Lounge treadmills: a point a second", EMERALD, 4, nil, inner - 20)
		local gems = tonumber(u.goldenGems) or 0
		local golden = blank(speed, "Golden", UDim2.new(1, 0, 0, 40), 5)
		local gw = line(golden, "Words", "Golden treadmill: trains ×2, for good", 13, "bodyBold", 10, GOLD)
		gw.Size = UDim2.new(1, -150, 0, 18)
		local gk = Theme.key(golden, if u.golden then "Yours" else string.format("%d Gems", gems), not u.golden, function()
			if not u.golden then
				buy({ op = "act", id = "luxe", act = "golden" })
			end
		end, 140)
		gk.AnchorPoint = Vector2.new(1, 0.5)
		gk.Position = UDim2.new(1, 0, 0.5, 0)

		-- The records, as three tiles.
		Info.tiles(rows, {
			{ icon = "🎒", value = Rules.format(tonumber(u.hauls) or 0), label = "Hauls" },
			{ icon = "💰", value = Rules.format(tonumber(u.banked) or 0), label = "Gilt banked" },
			{ icon = "🏆", value = Rules.format(tonumber(u.best) or 0), label = "Best haul" },
		}, 3, if inner >= 360 then 3 else 1, 56).Name = "Records"

		-- (Build 82) The Collection: the guest's rank and what the next takes; every wing's set,
		-- what's banked of it as a bar, and its reward (or complete).
		local col = if type(u.collection) == "table" then u.collection else nil
		if col then
			Theme.text(rows, "The Collection", 11, "caps", { LayoutOrder = 4 })
			local rankNext = tonumber(col.nextAt)
			local banked = tonumber(col.banked) or 0
			-- The rank: a crest, its name large, and what the next one takes under it.
			local rank = card(rows, "Rank", UDim2.new(1, 0, 0, 64), GOLD, 5)
			rank:SetAttribute("Value", tostring(col.rankName or ""))
			local crest = Info.disc(rank, "🎩", 40, GOLD, "Icon")
			crest.Position = UDim2.fromOffset(0, 2)
			line(rank, "Figure", tostring(col.rankName or ""), 20, "bodyBold", 0, Info.lift(GOLD, 0.25), 52)
			line(rank, "Label", if rankNext then string.format("Your rank  ·  %s of %s for %s", Rules.format(banked), Rules.format(rankNext), tostring(col.nextName or "the next")) else "Your rank  ·  the highest there is", 10, "caps", 27, C.bone, 52)
			if rankNext and rankNext > 0 then
				Info.meter(rows, banked / rankNext, GOLD, 6, 8).Name = "RankMeter"
			end
			Info.chip(rows, "🖼️", "Bank every piece of a wing once: its set pays, once", GOLD, 7, nil, inner)
			local wings = blank(rows, "Wings", UDim2.new(1, 0, 0, 0), 8)
			wings.AutomaticSize = Enum.AutomaticSize.Y
			local wl = Instance.new("UIGridLayout")
			wl.CellPadding = UDim2.fromOffset(8, 8)
			wl.CellSize = if two then UDim2.new(0.5, -4, 0, 62) else UDim2.new(1, 0, 0, 62)
			wl.SortOrder = Enum.SortOrder.LayoutOrder
			wl.Parent = wings
			for i, wing in (if type(col.wings) == "table" then col.wings else {}) :: { any } do
				local have, of = tonumber(wing.have) or 0, tonumber(wing.of) or 0
				local tint = if wing.paid then GOLD else Color3.fromRGB(170, 150, 220)
				local cell = card(wings, "Set" .. tostring(wing.wing), UDim2.new(), tint, i)
				cell:SetAttribute("Have", have)
				line(cell, "Name", tostring(wing.name), 13, "bodyBold", 0, if wing.paid then GOLD else C.bone).Size = UDim2.new(1, -56, 0, 17)
				local count = line(cell, "Count", string.format("%d / %d", have, of), 13, "bodyBold", 0, C.bone)
				count.AnchorPoint = Vector2.new(1, 0)
				count.Position = UDim2.new(1, 0, 0, 0)
				count.Size = UDim2.fromOffset(52, 17)
				count.TextXAlignment = Enum.TextXAlignment.Right
				local m = Info.meter(cell, if of > 0 then have / of else 0, tint, nil, 7)
				m.Position = UDim2.fromOffset(0, 22)
				line(cell, "Reward", if wing.paid then "✓  Set complete" else string.format("Set: +%s Gilt", Rules.format(tonumber(wing.gilt) or 0)), 11, "bodyBold", 31, if wing.paid then GOLD else C.smoke)
			end
		end
	end

	local close = Theme.key(content, "Close", false, function()
		Root.close(NAME)
	end, 200)
	close.LayoutOrder = 40
	Root.open(NAME, group)
	task.spawn(function()
		local r = ask({ op = "state", id = "luxe" })
		if not group.Parent then
			return
		end
		if r and r.ok == true and type(r.upgrades) == "table" then
			fill(r.upgrades)
		else
			loading.Text = "The board couldn't be read just now. Try again in a moment."
		end
	end)
end

function LuxePanel.isOpen(): boolean
	return Root.isOpen(NAME)
end

return LuxePanel
