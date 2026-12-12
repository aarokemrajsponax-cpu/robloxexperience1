--!strict
-- (Build 129) The house's gifts for time played (shared/PlayGifts, server/PlayGifts).
--
-- The chip: bottom left, always in sight while you play. It counts down to the next gift ("GIFT IN
-- 3:12"), and when one is open it turns gold and breathes ("OPEN YOUR GIFT"). A press opens the
-- panel.
--
-- The panel: the day's eleven gifts as tiles, each with when it opens and exactly what it gives
-- (Gilt shown as this guest's own figure, sent by the server); opened ones ticked, open ones lit
-- with an Open key, the next one counting down. Under them, the shortcut while gifts are left
-- today ("Open every gift now", its Robux price from Roblox), said plainly: nothing is lost by
-- playing for them instead.
--
-- The server counts the minutes and pays; this only shows them. The chip reads the two figures the
-- server puts on the guest ("PlayGiftSeconds", "PlayGiftTaken") and counts on between them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Ladder = require(ReplicatedStorage.Shared.PlayGifts)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Icons = require(script.Parent.Icons)
local Root = require(script.Parent.Root)
local Info = require(script.Parent.Info)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local PlayGiftsPanel = {}

local NAME = "PlayGifts"
local C = Brand.Colours
local rgb = Color3.fromRGB
local ROBUX = utf8.char(0xE002)

local ICON = { gilt = "gilt", xp = "spark", overtime = "bolt", box = "gift" } :: { [string]: string }

-- Set by Main: whether the chip should step aside (sorting at a table, a cutscene).
PlayGiftsPanel.hidden = function(): boolean
	return false
end
-- Set by Main: where the dock ends (bottom, and its right edge), in the HUD's units: the chip
-- stands under it, never over it.
PlayGiftsPanel.dock = function(): (number, number)
	return 0, 0
end
-- Set by Main: a Lucky Box opened as a gift, shown with the box's own reveal.
PlayGiftsPanel.reveal = function(_result: { [string]: any }) end

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("PlayGiftAsk"):InvokeServer(request)
	end)
	if ok and type(r) == "table" then
		return r
	end
	return nil
end

-- What the server last put on the guest, and when (os.clock), so the chip counts on between.
local function figures(): (number, { [number]: boolean })
	local player = Players.LocalPlayer
	local seconds = tonumber(player:GetAttribute("PlayGiftSeconds")) or 0
	local taken: { [number]: boolean } = {}
	local text = player:GetAttribute("PlayGiftTaken")
	if type(text) == "string" then
		for part in string.gmatch(text, "%d+") do
			taken[tonumber(part) :: number] = true
		end
	end
	return seconds, taken
end
PlayGiftsPanel.figures = figures

local seenAt = os.clock()
local seenSeconds = -1
local function seconds(): number
	local s = figures()
	if s ~= seenSeconds then
		seenSeconds = s
		seenAt = os.clock()
	end
	-- (Counted on locally, at most a tick past what the server last said.)
	return s + math.min(Ladder.LAST * 60, os.clock() - seenAt, 6)
end

-- The chip's words now: (text, ready).
function PlayGiftsPanel.chipText(): (string, boolean, boolean)
	local played, taken = figures()
	local s = math.max(played, seconds())
	if Ladder.waiting(taken, played) > 0 then
		return if Root.phone() then "OPEN GIFT" else "OPEN YOUR GIFT", true, false
	end
	local wait = Ladder.wait(taken, s)
	if not wait then
		return "GIFTS · ALL OPENED", false, true
	end
	return "GIFT IN " .. Ladder.clock(wait), false, false
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

-- What a gift gives, in a word or two for its tile.
local function words(g: { [string]: any }): string
	if g.kind == "gilt" then
		return Rules.short(tonumber(g.gilt) or 0) .. " GILT"
	end
	-- (Short enough for one line on a phone's tile: "OVERTIME ×2", "GILDED BOX".)
	local name = string.gsub(string.gsub(tostring(g.name), "^Squad ", ""), "^An? ", "")
	return string.upper(name)
end

-- Where a tile's pieces sit: a phone's labels are drawn larger (readable at its scale), so its
-- tiles are wider and a touch taller, in one row that scrolls sideways.
type Layout = { h: number, when: number, whenH: number, icon: number, iconPx: number, what: number, whatH: number, foot: number, footH: number }
local function layout(): Layout
	if Root.phone() then
		return { h = 116, when = 6, whenH = 20, icon = 28, iconPx = 24, what = 56, whatH = 24, foot = 86, footH = 24 }
	end
	return { h = 118, when = 8, whenH = 14, icon = 26, iconPx = 32, what = 62, whatH = 28, foot = 94, footH = 16 }
end
local PHONE_TILE = 140

local function tile(parent: Instance, i: number, g: { [string]: any }, state: string, w: number, played: number, onOpen: () -> ()): Frame
	local L = layout()
	local h = L.h
	local f = Instance.new("Frame")
	f.Name = "Gift" .. i
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.LayoutOrder = i
	f:SetAttribute("State", state)
	corner(f, 12)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = if state == "ready" then ColorSequence.new(rgb(70, 54, 22), rgb(18, 15, 10)) elseif g.kind == "box" then ColorSequence.new(rgb(46, 26, 48), rgb(14, 10, 16)) else ColorSequence.new(rgb(28, 28, 34), rgb(11, 11, 14))
	fill.Parent = f
	local edge = Instance.new("UIStroke")
	edge.Color = if state == "ready" then C.brightGold elseif g.kind == "box" then rgb(230, 140, 255) else rgb(120, 112, 100)
	edge.Thickness = if state == "ready" then 2 else 1
	edge.Transparency = if state == "later" then 0.5 else 0.1
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = f
	local when = Theme.text(f, if g.at >= 60 and g.at % 60 == 0 then string.format("%d HR", g.at // 60) else string.format("%d MIN", g.at), 11, "caps", {
		Position = UDim2.fromOffset(0, L.when),
		Size = UDim2.new(1, 0, 0, L.whenH),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = if state == "ready" then C.brightGold elseif state == "taken" then rgb(150, 146, 138) else rgb(196, 190, 180),
	})
	when.Name = "When"
	when.TextWrapped = false
	local holder = Instance.new("Frame")
	holder.Name = "IconBox"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, L.icon)
	holder.Size = UDim2.fromOffset(L.iconPx, L.iconPx)
	holder.Parent = f
	Icons.draw(holder, ICON[g.kind] or "gift", if state == "taken" then rgb(140, 136, 128) elseif g.kind == "box" then rgb(240, 170, 255) else C.brightGold, L.iconPx - 4)
	local what = Theme.text(f, words(g), 12, "body", {
		Position = UDim2.fromOffset(3, L.what),
		Size = UDim2.new(1, -6, 0, L.whatH),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = if state == "taken" then rgb(150, 146, 138) else Color3.new(1, 1, 1),
		FontFace = Brand.Fonts.bodyBold,
		TextWrapped = true,
	})
	what.Name = "What"
	Theme.fit(what, 12, 8)
	if state == "taken" then
		Theme.text(f, "✓ OPENED", 10, "caps", {
			Position = UDim2.fromOffset(0, L.foot),
			Size = UDim2.new(1, 0, 0, L.footH),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = C.gold,
		}).Name = "Tick"
	elseif state == "ready" then
		local k = Theme.key(f, "OPEN", true, onOpen, w - 12)
		k.Name = "Open"
		k.AnchorPoint = Vector2.new(0.5, 1)
		k.Position = UDim2.new(0.5, 0, 1, -6)
		k.Size = UDim2.fromOffset(w - 12, L.footH + 6)
		TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 }):Play()
	else
		local left = Theme.text(f, "IN " .. Ladder.clock(g.at * 60 - played), 10, "caps", {
			Position = UDim2.fromOffset(0, L.foot),
			Size = UDim2.new(1, 0, 0, L.footH),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = rgb(176, 170, 160),
		})
		left.Name = "Left"
	end
	f.Parent = parent
	return f
end

local busy = false
local function draw(s: { [string]: any })
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local played = tonumber(s.seconds) or 0
	local gifts = if type(s.gifts) == "table" then s.gifts else {}
	local w = Root.panelWidth(700)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 520))
	local list = Theme.list(content, 10)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The house's gifts", 11, "caps", { LayoutOrder = 1 })
	local taken: { [number]: boolean } = {}
	for i, g in gifts do
		if g.taken then
			taken[i] = true
		end
	end
	local waiting = Ladder.waiting(taken, played)
	local headline = if waiting > 0 then (if waiting == 1 then "A gift is waiting" else string.format("%d gifts are waiting", waiting)) elseif Ladder.next(taken) then "The longer you stay, the better they get" else "Every gift opened today"
	Theme.text(content, headline, 24, "display", { LayoutOrder = 2 }).Name = "Headline"
	-- (Build 137) Three chips, not a paragraph: how many a day, today's time, when they renew.
	-- (What each gift is, its tile says.)
	local facts = Instance.new("Frame")
	facts.Name = "Line"
	facts.BackgroundTransparency = 1
	facts.Size = UDim2.new(1, 0, 0, 24)
	facts.LayoutOrder = 3
	facts.Parent = content
	local fl = Theme.list(facts, 8, true)
	fl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	fl.VerticalAlignment = Enum.VerticalAlignment.Center
	local room = w - 48
	if not Root.phone() then
		Info.chip(facts, "🎁", string.format("%d gifts a day", #gifts), C.gold, 1, nil, math.floor(room / 3) - 8)
	end
	Info.chip(facts, "⏱️", string.format("Played %s today", Ladder.clock(played)), C.gold, 2, nil, math.floor(room / (if Root.phone() then 2 else 3)) - 8)
	Info.chip(facts, "🌙", "New at midnight (UTC)", C.gold, 3, nil, math.floor(room / (if Root.phone() then 2 else 3)) - 8)
	local inner = w - 48
	local th = layout().h
	local tileW: number
	local row: GuiObject
	if Root.phone() then
		-- One row that scrolls sideways, opened at the first gift not yet taken.
		tileW = PHONE_TILE
		local sc = Instance.new("ScrollingFrame")
		sc.ScrollingDirection = Enum.ScrollingDirection.X
		sc.AutomaticCanvasSize = Enum.AutomaticSize.X
		sc.CanvasSize = UDim2.new()
		sc.ScrollBarThickness = 4
		sc.ScrollBarImageColor3 = C.gold
		sc.BorderSizePixel = 0
		sc.Size = UDim2.new(1, 0, 0, th + 10)
		local _, first = Ladder.next(taken)
		sc.CanvasPosition = Vector2.new(math.max(0, ((first or 1) - 1) * (tileW + 8) - 8), 0)
		local strip = Instance.new("UIListLayout")
		strip.FillDirection = Enum.FillDirection.Horizontal
		strip.Padding = UDim.new(0, 8)
		strip.SortOrder = Enum.SortOrder.LayoutOrder
		strip.Parent = sc
		row = sc
	else
		local perRow = if inner >= 6 * 92 + 5 * 8 then 6 elseif inner >= 4 * 80 + 3 * 8 then 4 else 3
		tileW = math.floor((inner - (perRow - 1) * 8) / perRow)
		local rows = math.ceil(#gifts / perRow)
		local fr = Instance.new("Frame")
		fr.Size = UDim2.new(1, 0, 0, rows * th + (rows - 1) * 8)
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromOffset(tileW, th)
		grid.CellPadding = UDim2.fromOffset(8, 8)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = fr
		row = fr
	end
	row.Name = "Ladder"
	row.BackgroundTransparency = 1
	row.LayoutOrder = 4
	row.Parent = content
	for i, g in gifts do
		local state = if g.taken then "taken" elseif played >= (tonumber(g.at) or 0) * 60 then "ready" else "later"
		tile(row, i, g, state, tileW, played, function()
			if busy then
				return
			end
			busy = true
			task.spawn(function()
				local r = ask({ op = "claim", i = i })
				busy = false
				if not r or r.ok ~= true then
					Toast.show("The house's gifts", if r and r.why then tostring(r.why) else "One moment: try again.", 3)
				else
					Sound.shimmer()
					pcall(Sound.play, "coinDrop", 0.8)
					if type(r.gilt) == "number" and r.gilt > 0 then
						pcall(function()
							local open = row:FindFirstChild("Gift" .. i)
							require(script.Parent.GiltBurst).fly(if open and open:IsA("GuiObject") then open else nil :: any, r.gilt)
						end)
						Toast.show("The house's gifts", string.format("+%s Gilt", Rules.format(r.gilt)), 3)
					elseif r.kind == "xp" then
						Toast.show("The house's gifts", string.format("+%d XP", tonumber(r.xp) or 0), 3)
					elseif r.kind == "overtime" then
						Toast.show("The house's gifts", string.format("Squad Overtime: your squad earns ×%d for %d minutes.", tonumber(r.mult) or 2, math.floor((tonumber(r.seconds) or 600) / 60)), 4)
					elseif r.kind == "box" and type(r.result) == "table" then
						pcall(PlayGiftsPanel.reveal, r.result)
					end
				end
				if r and r.favourite == true then
					task.delay(1.5, PlayGiftsPanel.favourite)
				end
				local again = ask({ op = "state" })
				if again and Root.isOpen(NAME) then
					draw(again)
				end
			end)
		end)
	end
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = UDim2.new(1, 0, 0, 0)
	keys.LayoutOrder = 6
	keys.Parent = content
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local price = tonumber(s.allPrice)
	if price then
		Theme.text(content, if Root.phone() then "Can't stay? Open every gift left now. Nothing's lost by playing instead." else "Can't stay? Every gift left today can open now. Nothing is lost by playing for them instead.", 13, "body", {
			LayoutOrder = 5,
			TextColor3 = rgb(176, 170, 160),
		}).Name = "Shortcut"
		local k = Theme.key(keys, string.format("Open every gift now  ·  %s %d", ROBUX, price), false, function()
			task.spawn(function()
				local r = ask({ op = "buyAll" })
				if r and r.ok ~= true and r.why then
					Toast.show("The house's gifts", tostring(r.why), 3)
				end
			end)
		end, math.min(320, inner))
		k.Name = "BuyAll"
		k.LayoutOrder = 1
	end
	Theme.key(keys, "Close", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 2
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
end

-- (Build 129) Once ever (the server decides when): a card asking to favourite the house, with
-- Roblox's own window behind its key. Nothing is given or taken either way.
function PlayGiftsPanel.favourite()
	local FAV = "Favourite"
	if Root.isOpen(FAV) then
		return
	end
	local w = Root.panelWidth(440)
	local group, content = Theme.glass(Root.panels, FAV, UDim2.fromOffset(w, 260))
	local list = Theme.list(content, 10)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Enjoying the Maison?", 24, "display", { LayoutOrder = 1 }).Name = "Headline"
	Theme.text(content, "Favourite it to find it again in a tap, and to see it first when something new opens in the house.", 14, "body", {
		LayoutOrder = 2,
		TextColor3 = rgb(206, 200, 190),
	})
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = UDim2.new(1, 0, 0, 0)
	keys.LayoutOrder = 3
	keys.Parent = content
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local k = Theme.key(keys, "★  Favourite", true, function()
		Root.close(FAV)
		pcall(function()
			game:GetService("AvatarEditorService"):PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
	end, 180)
	k.Name = "Fav"
	k.LayoutOrder = 1
	Theme.key(keys, "Not now", false, function()
		Root.close(FAV)
	end, 120).LayoutOrder = 2
	Theme.fitHeight(group, content)
	Root.open(FAV, group)
end

function PlayGiftsPanel.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
		return
	end
	local s = ask({ op = "state" })
	if not s or s.ok ~= true then
		Toast.show("The house's gifts", "One moment: try again.", 3)
		return
	end
	draw(s)
end

-- The chip, bottom left. Returns it.
local chip: TextButton? = nil
function PlayGiftsPanel.chip(): TextButton?
	return chip
end

function PlayGiftsPanel.start()
	if chip then
		return
	end
	local phone = Root.phone()
	local b = Instance.new("TextButton")
	b.Name = "PlayGiftChip"
	b.AutoButtonColor = false
	b.Text = ""
	b.AnchorPoint = Vector2.new(0, 1)
	b.Size = UDim2.fromOffset(if phone then 196 else 186, if phone then 44 else 46)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	corner(b, 23)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new(rgb(36, 32, 28), rgb(14, 13, 12))
	fill.Parent = b
	local edge = Instance.new("UIStroke")
	edge.Color = C.gold
	edge.Thickness = 1.5
	edge.Transparency = 0.2
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = b
	local holder = Instance.new("Frame")
	holder.Name = "IconBox"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, 10, 0.5, 0)
	holder.Size = UDim2.fromOffset(24, 24)
	holder.Parent = b
	Icons.draw(holder, "gift", C.brightGold, 22)
	local words = Theme.text(b, "GIFT", if phone then 12 else 13, "caps", {
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -48, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = C.bone,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	words.Name = "Words"
	words.TextWrapped = false
	Theme.fit(words, if phone then 12 else 13, 8)
	b.Parent = Root.hud
	chip = b
	b.Activated:Connect(function()
		pcall(Sound.play, "click", 0.6)
		PlayGiftsPanel.open()
	end)
	local pulse: Tween? = nil
	local wasReady = false
	local function place()
		-- Bottom left, above whatever stands along the bottom; but never over the dock: under it
		-- when there's room, else beside its foot.
		local h = b.Size.Y.Offset
		local floor = Root.size().Y - (34 + Root.bottomClear())
		local ok, dockBottom, dockRight = pcall(PlayGiftsPanel.dock)
		dockBottom = if ok and type(dockBottom) == "number" then dockBottom else 0
		dockRight = if ok and type(dockRight) == "number" then dockRight else 0
		local x, y = 12, floor
		if dockBottom > 0 and floor - h < dockBottom + 10 then
			if dockBottom + 10 + h <= Root.size().Y - 8 then
				y = dockBottom + 10 + h
			else
				x, y = dockRight + 12, math.min(floor, dockBottom)
			end
		end
		local want = UDim2.new(0, x, 0, y)
		if b.Position ~= want then
			b.Position = want
		end
	end
	place()
	Root.TopChanged:Connect(place)
	local function refresh()
		place()
		local text, ready, done = PlayGiftsPanel.chipText()
		words.Text = text
		b.Visible = not done and not PlayGiftsPanel.hidden()
		if ready ~= wasReady then
			wasReady = ready
			fill.Color = if ready then ColorSequence.new(rgb(96, 72, 26), rgb(30, 22, 10)) else ColorSequence.new(rgb(36, 32, 28), rgb(14, 13, 12))
			edge.Color = if ready then C.brightGold else C.gold
			edge.Thickness = if ready then 2.5 else 1.5
			words.TextColor3 = if ready then C.brightGold else C.bone
			if pulse then
				pulse:Cancel()
				pulse = nil
				edge.Transparency = 0.2
			end
			if ready then
				local p = TweenService:Create(edge, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.75 })
				p:Play()
				pulse = p
				pcall(Sound.play, "chime", 0.5)
			end
		end
	end
	refresh()
	-- (Once a second is plenty for a clock in minutes and seconds.)
	task.spawn(function()
		while b.Parent do
			pcall(refresh)
			task.wait(1)
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("PlayGiftTaken"):Connect(function()
		pcall(refresh)
	end)
end

return PlayGiftsPanel
