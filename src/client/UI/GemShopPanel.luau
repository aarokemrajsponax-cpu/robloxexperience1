--!strict
-- The Gem Shop: what Gems buy (and nothing else can), each at one fixed price, shown on its card
-- before you choose. Shelves: Companions (a little friend at your shoulder everyone sees), Table
-- Felts (your sorting table's leather), Guide Trails (the thread of light to the right case),
-- Auras (a glow round you everyone sees), Titles (a line above your name), Surges (more Gilt or
-- XP for half an hour), Gilt (Gems changed for Gilt at a set rate) and Curios (the Cabinet).
-- Buying takes two taps: the price, then "Confirm", so nothing is ever bought by accident.
-- Nothing is random. The server decides everything; this screen only asks.
-- While a holiday's game is open, its own things stand first on an In Season shelf (and on their
-- kind's shelf), each marked "in season": on sale while the holiday is on, kept for good once
-- bought. Out of season they say when they come back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local CurioList = require(ReplicatedStorage.Shared.Curios)
local GemList = require(ReplicatedStorage.Shared.GemShop)
local Acquired = require(script.Parent.Acquired)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CurioArt = require(script.Parent.CurioArt)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local GemShopPanel = {}

local NAME = "GemShop"
local rgb = Color3.fromRGB
local HEAVY = Font.fromEnum(Enum.Font.GothamBlack)
local BODY = Font.fromEnum(Enum.Font.GothamMedium)
local GEM = rgb(150, 220, 255)
local shelf = "companion"
local chosen = false -- (the guest picked a shelf themselves this visit)

-- The holiday whose things are on sale now (the house's own word, on the Workspace), or nil.
local function season(): string?
	local open = Workspace:GetAttribute("HolidayGame")
	return if type(open) == "string" and GemList.Seasons[open] ~= nil then open else nil
end

-- Set by Main: the Gem packs (Robux), in the Collection's Gems page.
GemShopPanel.getGems = function() end

local function ask(request: { [string]: any }): any
	local ok, result = pcall(function()
		return Remotes.func("GemAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function format(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

function GemShopPanel.open(start: string?)
	if start then
		shelf = start
		chosen = true
	elseif not chosen and season() then
		-- (A holiday's on: its own things first.)
		shelf = "season"
	end
	if shelf == "season" and not season() then
		shelf = "companion"
	end
	if Root.isOpen(NAME) then
		if start then
			return
		end
		Root.close(NAME)
		return
	end
	local size = Root.size()
	-- (Build 122) Bigger: a wider, taller panel and larger cards, every word set larger (the small
	-- print was hard to read), each still fitted to its card so nothing is cut off.
	local w = Root.panelWidth(980)
	local h = math.min(740, size.Y - 32)
	local panel, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The Gem Shop", 26, "display", { LayoutOrder = 1 })
	local balance = Theme.text(content, "💎 …", 16, "bodyBold", { LayoutOrder = 2, TextColor3 = GEM })
	balance.Text = "💎 …   ·   Only Gems buy these"
	-- (The shelves scroll sideways when there are more than fit: a holiday's own shelf makes nine.)
	local tabs = Instance.new("ScrollingFrame")
	tabs.Name = "Shelves"
	tabs.BackgroundTransparency = 1
	tabs.BorderSizePixel = 0
	tabs.Size = UDim2.new(1, 0, 0, 34)
	tabs.CanvasSize = UDim2.new()
	tabs.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabs.ScrollingDirection = Enum.ScrollingDirection.X
	tabs.ScrollBarThickness = 0
	tabs.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	tabs.LayoutOrder = 3
	tabs.Parent = content
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tl.Padding = UDim.new(0, 6)
	tl.SortOrder = Enum.SortOrder.LayoutOrder
	tl.Parent = tabs
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Items"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 4
	scroll.Size = UDim2.new(1, 0, 1, -(26 + 22 + 34 + 44 + 48))
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Brand.Colours.gold
	scroll.Parent = content
	local grid = Instance.new("UIGridLayout")
	-- (Build 91: taller, so a line that says when it's on sale reads at its own size, never squeezed.)
	-- (Build 109) The cards share the row's whole width evenly (as many across as fit at their
	-- least), and a shelf with fewer sits centred: never a gap where a fourth card would be.
	local least = if w < 520 then 170 else 214
	local inner = w - 48 - 8
	local across = math.max(1, math.floor((inner + 10) / (least + 10)))
	grid.CellSize = UDim2.fromOffset(math.floor((inner - 10 * (across - 1)) / across), 276)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.LayoutOrder = 5
	foot.Parent = content
	Theme.list(foot, 8, true)
	Theme.key(foot, "Get Gems", false, function()
		Root.close(NAME)
		GemShopPanel.getGems()
	end, 180)
	Theme.key(foot, "Close", true, function()
		Root.close(NAME)
	end, 180)

	local view: { [string]: any }? = nil
	local confirming: string? = nil
	local render: () -> ()

	local function apply(result: any)
		if type(result) == "table" and result.ok == false then
			Toast.show("The Gem Shop", tostring(result.why), 3.5)
			return
		end
		if type(result) == "table" and result.owned then
			view = result
		else
			local fresh = ask({ op = "state" })
			if type(fresh) == "table" and fresh.ok then
				view = fresh
			end
		end
		if panel.Parent then
			render()
		end
	end

	local function drawTabs()
		for _, c in tabs:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local kinds = table.clone(GemList.Kinds)
		local open = season()
		if open then
			table.insert(kinds, 1, "season")
		end
		for i, kind in kinds do
			local lit = kind == shelf
			local seasonal = kind == "season" and open ~= nil
			local b = Instance.new("TextButton")
			b.Name = "Shelf_" .. kind
			b.LayoutOrder = i
			b.AutoButtonColor = false
			b.AutomaticSize = Enum.AutomaticSize.X
			b.Size = UDim2.fromOffset(0, 32)
			local tint = if seasonal then GemList.Seasons[open :: string].colour else GEM
			b.BackgroundColor3 = if lit then tint elseif seasonal then tint:Lerp(rgb(28, 26, 30), 0.7) else rgb(28, 26, 30)
			b.FontFace = HEAVY
			b.TextSize = 12
			b.TextColor3 = if lit then rgb(10, 20, 30) elseif seasonal then tint:Lerp(rgb(255, 255, 255), 0.4) else Brand.Colours.lightGold
			b.Text = (if seasonal then GemList.Seasons[open :: string].glyph .. " " else "") .. string.upper((GemList.KindNames :: any)[kind] or kind)
			b.Parent = tabs
			corner(b, 16)
			local p = Instance.new("UIPadding")
			p.PaddingLeft = UDim.new(0, 12)
			p.PaddingRight = UDim.new(0, 12)
			p.Parent = b
			b.Activated:Connect(function()
				shelf = kind
				chosen = true
				confirming = nil
				drawTabs()
				render()
			end)
		end
	end

	-- One card: its look, name, what it does, the price, and the key.
	local function card(order: number, id: string, glyph: string?, curioId: string?, name: string, line: string, price: number, keyText: string, keyLit: boolean, onKey: () -> ())
		local c = Instance.new("Frame")
		c.Name = "Item_" .. id
		c.LayoutOrder = order
		c.BackgroundColor3 = rgb(22, 22, 28)
		c.BackgroundTransparency = 0.1
		c.Parent = scroll
		corner(c, 10)
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = if keyLit then GEM else rgb(70, 80, 96)
		edge.Thickness = if keyLit then 2 else 1
		edge.Parent = c
		local item = GemList.byId[id]
		-- A holiday's own: marked, in its colours.
		local itemSeason = if item and item.season then GemList.Seasons[item.season] else nil
		if itemSeason then
			local onNow = item ~= nil and item.season == season()
			local tag = Instance.new("TextLabel")
			tag.Name = "Season"
			tag.AnchorPoint = Vector2.new(0, 0)
			tag.Position = UDim2.fromOffset(6, 6)
			tag.AutomaticSize = Enum.AutomaticSize.X
			tag.Size = UDim2.fromOffset(0, 18)
			tag.BackgroundColor3 = itemSeason.colour:Lerp(rgb(0, 0, 0), if onNow then 0.1 else 0.6)
			tag.FontFace = HEAVY
			tag.TextSize = 10
			tag.TextColor3 = if onNow then rgb(16, 12, 10) else itemSeason.colour
			tag.Text = itemSeason.glyph .. " " .. (if onNow then "IN SEASON" else string.upper(itemSeason.name))
			tag.ZIndex = 3
			tag.Parent = c
			corner(tag, 9)
			local tp = Instance.new("UIPadding")
			tp.PaddingLeft = UDim.new(0, 7)
			tp.PaddingRight = UDim.new(0, 7)
			tp.Parent = tag
		end
		if curioId then
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.AnchorPoint = Vector2.new(0.5, 0)
			holder.Position = UDim2.new(0.5, 0, 0, 8)
			holder.Size = UDim2.fromOffset(56, 56)
			holder.Parent = c
			CurioArt.medallion(holder, curioId, 56, false)
		elseif item and item.kind == "felt" then
			-- A swatch of the leather, corner to corner, its rim round it.
			local sw = Instance.new("Frame")
			sw.Name = "Swatch"
			sw.AnchorPoint = Vector2.new(0.5, 0)
			sw.Position = UDim2.new(0.5, 0, 0, 10)
			sw.Size = UDim2.new(1, -24, 0, 52)
			sw.BackgroundColor3 = Color3.new(1, 1, 1)
			sw.Parent = c
			corner(sw, 8)
			local g = Instance.new("UIGradient")
			g.Rotation = 32
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, item.style.light),
				ColorSequenceKeypoint.new(0.42, item.style.mid),
				ColorSequenceKeypoint.new(1, item.style.deep),
			})
			g.Parent = sw
			local rimLine = Instance.new("UIStroke")
			rimLine.Color = item.style.rim or GEM
			rimLine.Thickness = 2
			rimLine.Parent = sw
		elseif item and item.kind == "trail" then
			-- The thread itself: a line of beads in its colour (every colour, for the Prism).
			for k = 1, 9 do
				local b = Instance.new("Frame")
				b.Name = "Bead"
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.new(0.12 + (k - 1) * 0.095, 0, 0, 36 - math.sin((k - 1) / 8 * math.pi) * 18)
				local px = 7 + math.sin((k - 1) / 8 * math.pi) * 6
				b.Size = UDim2.fromOffset(px, px)
				b.BackgroundColor3 = if item.style.rainbow then Color3.fromHSV((k - 1) / 9, 0.6, 1) else item.style.colour
				b.Parent = c
				corner(b, 999)
			end
		else
			local g = Instance.new("TextLabel")
			g.BackgroundTransparency = 1
			g.AnchorPoint = Vector2.new(0.5, 0)
			g.Position = UDim2.new(0.5, 0, 0, 8)
			g.Size = UDim2.fromOffset(56, 56)
			g.TextScaled = true
			g.Text = glyph or "💎"
			g.Parent = c
		end
		local n = Instance.new("TextLabel")
		n.BackgroundTransparency = 1
		n.Position = UDim2.fromOffset(10, 70)
		n.Size = UDim2.new(1, -20, 0, 42)
		n.FontFace = HEAVY
		n.TextSize = 18
		n.TextWrapped = true
		n.TextColor3 = rgb(250, 240, 220)
		n.Text = name
		n.Parent = c
		Theme.fit(n, 18, 12)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(10, 114)
		l.Size = UDim2.new(1, -20, 0, 104)
		l.FontFace = BODY
		l.TextSize = 15
		l.TextWrapped = true
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.TextColor3 = rgb(200, 196, 188)
		l.Text = line
		l.Parent = c
		Theme.fit(l, 15, 11)
		local key = Instance.new("TextButton")
		key.Name = "Key"
		key.AnchorPoint = Vector2.new(0.5, 1)
		key.Position = UDim2.new(0.5, 0, 1, -10)
		key.Size = UDim2.new(1, -20, 0, 42)
		key.AutoButtonColor = false
		key.BackgroundColor3 = if keyLit then GEM else rgb(40, 44, 54)
		key.FontFace = HEAVY
		key.TextSize = 16
		key.TextColor3 = if keyLit then rgb(10, 20, 30) else rgb(236, 230, 214)
		key.Text = keyText
		key.Parent = c
		corner(key, 8)
		key.Activated:Connect(onKey)
		local _ = price
	end

	render = function()
		for _, c in scroll:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local v = view
		local gems = if v and type(v.gems) == "number" then v.gems else 0
		balance.Text = "💎 " .. format(gems) .. " Gems   ·   Only Gems buy these"
		if not v then
			return
		end
		local owned = if type(v.owned) == "table" then v.owned else {}
		local now = if type(v.now) == "number" then v.now else os.time()
		local function buy(id: string, op: string)
			if confirming ~= id then
				confirming = id
				render()
				task.delay(4, function()
					if confirming == id then
						confirming = nil
						if panel.Parent then
							render()
						end
					end
				end)
				return
			end
			confirming = nil
			task.spawn(function()
				local r = ask({ op = op, id = id })
				if type(r) == "table" and r.ok ~= false then
					-- (Build 110) Once the server has said so: the moment it's yours.
					local item = GemList.byId[id]
					if item then
						Acquired.show({ title = item.name, line = string.format("%s  ·  Yours for good", tostring(GemList.KindNames[item.kind] or "The Gem Shop")), glyph = item.glyph, tone = Color3.fromRGB(190, 170, 255) })
					else
						Toast.show("The Gem Shop", "It's yours.", 2.5)
					end
				end
				apply(r)
			end)
		end
		local function equip(kind: string, id: string)
			task.spawn(function()
				apply(ask({ op = "equip", kind = kind, id = id }))
			end)
		end
		if shelf == "curio" then
			local cab = if type(v.cabinet) == "table" and type(v.cabinet.items) == "table" then v.cabinet.items else {}
			for i, it in cab do
				local c = CurioList.byId[tostring(it.id)]
				if c then
					local price = tonumber(it.gems) or 0
					local sure = confirming == c.id
					card(i, c.id, nil, c.id, c.name, c.rarity .. " · " .. c.line, price, if sure then "CONFIRM · 💎 " .. format(price) else "💎 " .. format(price), sure, function()
						buy(c.id, "curio")
					end)
				end
			end
			return
		end
		local order = 0
		local open = season()
		for _, item in GemList.List do
			local here = if shelf == "season" then item.season ~= nil and item.season == open else item.kind == shelf
			if here then
				order += 1
				local has = owned[item.id] == true
				local sure = confirming == item.id
				local keyText: string
				local lit = false
				local onKey: () -> ()
				local away = not GemList.onSale(item, open)
				if GemList.Wearable[item.kind] ~= nil and has then
					local wearing = v[item.kind] == item.id
					keyText = if wearing then "WEARING · TAKE OFF" else "WEAR"
					lit = wearing
					onKey = function()
						equip(item.kind, if wearing then "" else item.id)
					end
				elseif away then
					-- (Out of season: shown, priced, and coming back with its holiday.)
					local s = GemList.Seasons[item.season or ""]
					local when = if s then s.name else "its holiday"
					keyText = "BACK FOR " .. string.upper(when)
					onKey = function()
						Toast.show("The Gem Shop", string.format("%s is on sale for %s (💎 %s), and comes back with it.", item.name, when, format(item.gems)), 4)
					end
				else
					keyText = if sure then "CONFIRM · 💎 " .. format(item.gems) else "💎 " .. format(item.gems)
					lit = sure
					onKey = function()
						buy(item.id, "buy")
					end
				end
				local line = GemList.lineOf(item)
				if item.season and not away and not has then
					line = line .. " On sale while the holiday is on; yours for good."
				end
				if item.kind == "boost" then
					local untilAt = if item.style.boost == "xp" then v.xpUntil else v.giltUntil
					if type(untilAt) == "number" and untilAt > now then
						local left = untilAt - now
						line = line .. string.format(" On now: %d:%02d left (buying again adds 30 minutes).", left // 60, left % 60)
					end
				end
				card(order, item.id, item.glyph, nil, item.name, line, item.gems, keyText, lit, onKey)
			end
		end
	end

	drawTabs()
	render()
	Root.open(NAME, panel)
	task.spawn(function()
		apply(ask({ op = "state" }))
	end)
end

return GemShopPanel
