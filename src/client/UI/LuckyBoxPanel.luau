--!strict
-- The Luxe Lucky Boxes' panel, opened at their showroom in the Grand Ballroom's Entrance Hall. The three boxes side by side
-- (drawn in their own colours); for the one chosen, everything that decides what comes out of it,
-- before the key to buy it:
--   * the guarantee and its counter: how many more opens until one of its rarity is certain;
--   * the odds of every brainrot in it (grouped by rarity, adding up to 100%), and how many of
--     each the guest already holds;
--   * the odds of it coming Gold, Diamond or Rainbow;
--   * the price on each key: in Gems, or (far dearer) in Gilt, with what the guest holds of each.
--     Too few Gems: the key says Insufficient Gems and opens the Gem Shop.
-- Every open gives a brainrot: there is no empty result. The reveal is honest: the box glows in
-- the colour of the rarity that actually came, from the first moment, then opens to it (the
-- house's own find reveal, CurioReveal). A guest Roblox's policy restricts from paid random items
-- sees only why they're closed and where else brainrots come from.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boxes = require(ReplicatedStorage.Shared.LuckyBoxes)
local Brainrots = require(ReplicatedStorage.Shared.Brainrots)
local Brand = require(ReplicatedStorage.Shared.Brand)
local CurioList = require(ReplicatedStorage.Shared.Curios)
local Ease = require(ReplicatedStorage.Shared.Ease)
local CurioState = require(script.Parent.Parent.CurioState)
local Sound = require(script.Parent.Parent.Sound)
local CurioArt = require(script.Parent.CurioArt)
local CurioReveal = require(script.Parent.CurioReveal)
local GemShopPanel = require(script.Parent.GemShopPanel)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Info = require(script.Parent.Info)
local Toast = require(script.Parent.Toast)

local LuckyBoxPanel = {}

local NAME = "LuckyBoxes"
local C = Brand.Colours

local chosen = "gilded"
local state: { [string]: any }? = nil
local waiting = false -- an open has been asked for and the server hasn't answered yet
local bodyRef: ScrollingFrame? = nil
local keysRef: Frame? = nil
local art: { [string]: Frame } = {}

local function number(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function boxState(id: string): { [string]: any }?
	if not state then
		return nil
	end
	for _, b in state.boxes or {} do
		if b.id == id then
			return b
		end
	end
	return nil
end

local function corner(parent: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = parent
end

local function frame(parent: Instance, name: string, size: UDim2, pos: UDim2, colour: Color3, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.ZIndex = z or 2
	f.Parent = parent
	return f
end

-- A gift box drawn in frames: its glow, body, lid, ribbon and bow, in the box's own colours.
function LuckyBoxPanel.art(parent: Instance, id: string, px: number): Frame
	local b = Boxes.Boxes[id]
	local holder = Instance.new("Frame")
	holder.Name = "BoxArt"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(px, px)
	holder.Parent = parent
	local halo = frame(holder, "Halo", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.55), b.glow, 1)
	halo.BackgroundTransparency = 0.55
	corner(halo, px)
	local hg = Instance.new("UIGradient")
	hg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1) })
	hg.Parent = halo
	local body = frame(holder, "Body", UDim2.fromScale(0.62, 0.42), UDim2.fromScale(0.5, 0.66), b.colour, 3)
	corner(body, 3)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
	shade.Parent = body
	local lid = frame(holder, "Lid", UDim2.fromScale(0.7, 0.13), UDim2.fromScale(0.5, 0.4), b.colour, 4)
	corner(lid, 3)
	local sheen = Instance.new("UIGradient")
	sheen.Rotation = 90
	sheen.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
	sheen.Parent = lid
	frame(holder, "RibbonV", UDim2.fromScale(0.1, 0.42), UDim2.fromScale(0.5, 0.66), b.ribbon, 5)
	frame(holder, "RibbonLid", UDim2.fromScale(0.1, 0.13), UDim2.fromScale(0.5, 0.4), b.ribbon, 6)
	for _, side in { -1, 1 } do
		local loop = frame(holder, "Bow", UDim2.fromScale(0.2, 0.12), UDim2.fromScale(0.5 + side * 0.1, 0.3), b.ribbon, 6)
		loop.Rotation = side * -24
		corner(loop, px)
	end
	local knot = frame(holder, "Knot", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.5, 0.32), b.ribbon, 7)
	corner(knot, px)
	return holder
end

local function sectionLabel(parent: Instance, text: string, order: number, colour: Color3?)
	Theme.text(parent, text, 11, "caps", { LayoutOrder = order, TextColor3 = colour or C.lightGold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16) })
end

-- One brainrot's row in the odds: its medallion, name, rarity, how many held, its chance.
local function oddsRow(parent: Instance, o: { [string]: any }, order: number)
	local c = CurioList.byId[o.id]
	local row = Instance.new("Frame")
	row.Name = "Odds_" .. tostring(o.id)
	row.BackgroundColor3 = Color3.fromRGB(20, 18, 22)
	row.BackgroundTransparency = 0.3
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -6, 0, 38)
	row.LayoutOrder = order
	row.Parent = parent
	corner(row, 6)
	local medal = CurioArt.medallion(row, o.id, 30)
	medal.AnchorPoint = Vector2.new(0, 0.5)
	medal.Position = UDim2.new(0, 6, 0.5, 0)
	local name = Theme.text(row, if c then c.name else tostring(o.id), 13, "bodyBold", {
		Name = "Name",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 44, 0.5, -7),
		Size = UDim2.new(1, -130, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	name.TextColor3 = C.bone
	local held = tonumber(o.held) or 0
	Theme.text(row, string.format("%s%s", tostring(o.rarity), if held > 0 then string.format("  ·  You hold %d", held) else "  ·  New to you"), 11, "body", {
		Name = "Sub",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 44, 0.5, 8),
		Size = UDim2.new(1, -130, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = CurioList.RarityColour[o.rarity] or C.smoke,
	})
	Theme.text(row, Boxes.percent(tonumber(o.chance) or 0), 16, "display", {
		Name = "Chance",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(76, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.lightGold,
	})
end

-- A key's words: what an open costs in Gems or Gilt, or that there's too little of it.
local function openText(b: { [string]: any }?, pay: string): string
	local st: { [string]: any } = state or {}
	if not b then
		return "One moment"
	end
	if pay == "gems" then
		local price = tonumber(b.gems) or 0
		return if (tonumber(st.gems) or 0) >= price then string.format("Open  ·  %s Gems", number(price)) else "Insufficient Gems"
	end
	local price = tonumber(b.gilt) or 0
	return if (tonumber(st.gilt) or 0) >= price then string.format("Open  ·  %s Gilt", number(price)) else "Insufficient Gilt"
end

local render: () -> ()

local function pick(id: string)
	if id == chosen then
		return
	end
	chosen = id
	Theme.playClick()
	render()
end

local function buy(pay: string)
	local b = boxState(chosen)
	local st = state
	if waiting or not b or not st then
		return
	end
	local price = tonumber(if pay == "gems" then b.gems else b.gilt) or 0
	local have = tonumber(if pay == "gems" then st.gems else st.gilt) or 0
	if have < price then
		if pay == "gems" then
			-- Too few Gems: the Gem Shop, where they're bought.
			LuckyBoxPanel.close()
			GemShopPanel.open()
		else
			Toast.show("Insufficient Gilt", require(ReplicatedStorage.Shared.Voice).Short.line, 4)
		end
		return
	end
	waiting = true
	local r = CurioState.ask({ op = "luckyOpen", id = chosen, key = pay })
	waiting = false
	if type(r) == "table" and r.ok and type(r.result) == "table" then
		st.gems = tonumber(r.gems) or st.gems
		st.gilt = tonumber(r.gilt) or st.gilt
		render()
		LuckyBoxPanel.reveal(r.result)
	elseif type(r) == "table" and type(r.why) == "string" then
		Toast.show("Luxe Lucky Boxes", r.why, 5)
	else
		Toast.show("Luxe Lucky Boxes", "One moment: try again.", 4)
	end
end

render = function()
	local s = state
	if not s or not Root.isOpen(NAME) then
		return
	end
	local body = bodyRef
	if not body or not body.Parent then
		return
	end
	body:ClearAllChildren()
	local list = Theme.list(body, 10)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	-- The keys: Gems and Gilt side by side, Close beneath them.
	local keys: Frame? = nil
	local lower: Frame? = nil
	local keyWidth = 200
	if keysRef then
		keysRef:ClearAllChildren()
		Theme.list(keysRef, 8).HorizontalAlignment = Enum.HorizontalAlignment.Center
		local upper = Instance.new("Frame")
		upper.Name = "Pay"
		upper.BackgroundTransparency = 1
		upper.Size = UDim2.new(1, 0, 0, 44)
		upper.LayoutOrder = 1
		upper.Parent = keysRef
		Theme.list(upper, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
		local closeRow = Instance.new("Frame")
		closeRow.Name = "CloseRow"
		closeRow.BackgroundTransparency = 1
		closeRow.Size = UDim2.new(1, 0, 0, 40)
		closeRow.LayoutOrder = 2
		closeRow.Parent = keysRef
		Theme.list(closeRow, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
		keys, lower = upper, closeRow
		keyWidth = math.clamp(math.floor((Root.panelWidth(560) - 70) / 2), 120, 220)
	end
	local function closeKey()
		if lower then
			Theme.key(lower, "Close", false, function()
				LuckyBoxPanel.close()
			end, 120).LayoutOrder = 1
		end
	end
	if not s.allowed then
		Theme.text(body, tostring(s.why or "Lucky Boxes aren't available on your account."), 14, "body", { LayoutOrder = 1, TextWrapped = true, TextColor3 = C.bone })
		closeKey()
		return
	end
	-- The three boxes, side by side.
	local row = Instance.new("Frame")
	row.Name = "Boxes"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 132)
	row.LayoutOrder = 1
	row.Parent = body
	local rl = Theme.list(row, 8, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	art = {}
	for i, id in Boxes.Order do
		local def = Boxes.Boxes[id]
		local bs = boxState(id)
		local card = Instance.new("TextButton")
		card.Name = "Box_" .. id
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = if id == chosen then Color3.fromRGB(40, 30, 28) else Color3.fromRGB(18, 16, 20)
		card.BackgroundTransparency = 0.15
		card.BorderSizePixel = 0
		card.Size = UDim2.new(1 / 3, -6, 1, 0)
		card.LayoutOrder = i
		card.Parent = row
		corner(card, 10)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = if id == chosen then def.glow else Color3.fromRGB(70, 60, 50)
		stroke.Thickness = if id == chosen then 2 else 1
		stroke.Parent = card
		local a = LuckyBoxPanel.art(card, id, 70)
		a.AnchorPoint = Vector2.new(0.5, 0)
		a.Position = UDim2.new(0.5, 0, 0, 4)
		art[id] = a
		Theme.text(card, def.short, 15, "display", { Name = "Name", Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 18), TextColor3 = if id == chosen then def.glow else C.bone })
		Theme.text(card, string.format("%s Gems", number(tonumber(bs and bs.gems) or def.gems)), 12, "bodyBold", { Name = "Price", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 14), TextColor3 = C.lightGold })
		local tier = Theme.text(card, string.format("%s or better", def.odds[1].rarity), 11, "body", { Name = "Line", Position = UDim2.fromOffset(4, 113), Size = UDim2.new(1, -8, 0, 14), TextColor3 = C.smoke })
		Theme.fit(tier, 11, 8)
		card.Activated:Connect(function()
			pick(id)
		end)
	end
	-- Lately in this house: the latest real opens here, as they came.
	local recent = if type(s.lately) == "table" then s.lately else {}
	if #recent > 0 then
		local parts = {}
		for i = 1, math.min(3, #recent) do
			local e = recent[i]
			local c = CurioList.byId[tostring(e.id)]
			local m = if type(e.mut) == "string" and Brainrots.Mutations[e.mut] then Brainrots.Mutations[e.mut].name .. " " else ""
			if c then
				table.insert(parts, string.format("%s: %s%s (%s)", tostring(e.name), m, c.name, c.rarity))
			end
		end
		Theme.text(body, "Lately in this house  ·  " .. table.concat(parts, "  ·  "), 11, "body", { Name = "Lately", LayoutOrder = 0, TextWrapped = true, TextColor3 = C.lightGold })
	end
	local b = boxState(chosen)
	local def = Boxes.Boxes[chosen]
	if not b then
		return
	end
	-- The guarantee, and its counter.
	local pity = b.pity or {}
	local at = tonumber(pity.at) or def.pity.at
	local left = tonumber(pity.left) or at
	local g = Instance.new("Frame")
	g.Name = "Guarantee"
	g.BackgroundColor3 = Color3.fromRGB(30, 24, 18)
	g.BackgroundTransparency = 0.2
	g.BorderSizePixel = 0
	g.Size = UDim2.new(1, 0, 0, 78)
	g.LayoutOrder = 2
	g.Parent = body
	corner(g, 8)
	-- (Build 137) The counter as one big figure: the opens left to a sure one, a bar filling to it.
	local sure = tostring(pity.rarity or def.pity.rarity)
	local big = Info.big(g, if left <= 1 then "1" else tostring(left), if left <= 1 then string.format("open to a sure %s or better: your next", sure) else string.format("opens to a sure %s or better", sure), def.glow, 1)
	big.Position = UDim2.fromOffset(12, 0)
	big.Size = UDim2.new(1, -24, 0, 46)
	local track = frame(g, "Track", UDim2.new(1, -24, 0, 6), UDim2.new(0.5, 0, 0, 50), Color3.fromRGB(60, 52, 44), 2)
	corner(track, 3)
	local done = math.clamp((at - left) / math.max(1, at - 1), 0, 1)
	local fill = frame(track, "Fill", UDim2.fromScale(done, 1), UDim2.fromScale(done / 2, 0.5), def.glow, 3)
	corner(fill, 3)
	Theme.text(g, string.format("Never more than %d opens without one.", at), 10, "body", {
		Name = "How",
		Position = UDim2.fromOffset(12, 58),
		Size = UDim2.new(1, -24, 0, 14),
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.smoke,
	})
	-- The odds at a glance: a bar for each rarity, its share of every open.
	local bars: { Info.Bar } = {}
	for _, t in def.odds do
		table.insert(bars, { label = tostring(t.rarity), share = tonumber(t.chance) or 0, text = Boxes.percent(tonumber(t.chance) or 0), colour = CurioList.RarityColour[t.rarity] or C.gold })
	end
	sectionLabel(body, "The odds at a glance", 3)
	Info.bars(body, bars, 4, 24).Name = "OddsChart"
	-- The odds of every brainrot in it, by rarity (rarest first), adding up to 100%.
	sectionLabel(body, "Every brainrot inside, and its chance", 5)
	local scroll = Instance.new("Frame")
	scroll.Name = "Odds"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.AutomaticSize = Enum.AutomaticSize.Y
	scroll.Size = UDim2.new(1, 0, 0, 0)
	scroll.LayoutOrder = 6
	scroll.Parent = body
	Theme.list(scroll, 4).VerticalAlignment = Enum.VerticalAlignment.Top
	local order = 0
	local lastRarity = nil
	local tiers: { [string]: number } = {}
	for _, t in def.odds do
		tiers[t.rarity] = t.chance
	end
	for _, o in b.odds or {} do
		if o.rarity ~= lastRarity then
			lastRarity = o.rarity
			order += 1
			sectionLabel(scroll, string.format("%s  ·  %s", tostring(o.rarity), Boxes.percent(tiers[o.rarity] or 0)), order, CurioList.RarityColour[o.rarity])
		end
		order += 1
		oddsRow(scroll, o, order)
	end
	-- Its mutations.
	local mut = b.mut or {}
	Theme.text(body, string.format("Each one comes Gold %s  ·  Diamond %s  ·  Rainbow %s  ·  plain %s",
		Boxes.percent((tonumber(mut.gold) or 0) * 100), Boxes.percent((tonumber(mut.diamond) or 0) * 100),
		Boxes.percent((tonumber(mut.rainbow) or 0) * 100), Boxes.percent((tonumber(mut.plain) or 0) * 100)), 11, "body", {
		Name = "Mutations",
		LayoutOrder = 7,
		TextWrapped = true,
		TextColor3 = C.bone,
	})
	Theme.text(body, "Every brainrot here is also found free at the tables. For a sure thing, the Cabinet sells the exact curio you choose.", 11, "body", {
		Name = "Free",
		LayoutOrder = 8,
		TextWrapped = true,
		TextColor3 = C.smoke,
	})
	Theme.text(body, string.format("You hold %s Gems and %s Gilt.", number(tonumber(s.gems) or 0), number(tonumber(s.gilt) or 0)), 11, "bodyBold", {
		Name = "Purse",
		LayoutOrder = 9,
		TextColor3 = C.lightGold,
	})
	if keys then
		local ok = Theme.key(keys, openText(b, "gems"), true, function()
			buy("gems")
		end, keyWidth)
		ok.LayoutOrder = 1
		Theme.key(keys, openText(b, "gilt"), false, function()
			buy("gilt")
		end, keyWidth).LayoutOrder = 2
	end
	closeKey()
end

-- Opens the panel (at the showroom) and asks the server for the boxes.
function LuckyBoxPanel.open()
	if Root.isOpen(NAME) then
		return
	end
	local w = Root.panelWidth(560)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 0))
	Theme.fitHeight(group, content)
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The Grand Ballroom  ·  Luxe Lucky Boxes", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, "Pick a box", 26, "display", { LayoutOrder = 2 })
	Theme.text(content, "Every box gives one brainrot. The odds are shown first, and add up to 100%.", 13, "body", { LayoutOrder = 3, TextWrapped = true, TextColor3 = C.smoke })
	-- The boxes, the guarantee and the odds scroll; the keys stay in view beneath them.
	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Size = UDim2.new(1, 0, 0, math.clamp(Root.viewport().Y - 360, 130, 440))
	body.CanvasSize = UDim2.new()
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.ScrollBarThickness = 4
	body.ScrollBarImageColor3 = C.lightGold
	body.LayoutOrder = 10
	body.Parent = content
	bodyRef = body
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 92)
	keys.LayoutOrder = 11
	keys.Parent = content
	keysRef = keys
	Theme.text(body, "One moment", 13, "body", { TextColor3 = C.smoke })
	Root.open(NAME, group, function()
		bodyRef = nil
		keysRef = nil
		art = {}
	end, true)
	Sound.play("shimmer", 0.4)
	task.spawn(LuckyBoxPanel.refresh)
end

-- Asks the server for the boxes again (prices, the counters, what's held) and redraws.
function LuckyBoxPanel.refresh()
	local r = CurioState.ask({ op = "luckyState" })
	if type(r) == "table" and r.ok then
		state = r
		render()
	end
end

-- The box that was bought has opened: a reel of brainrots runs past the gold marker, slows, and
-- stops on what came. Honest throughout: what it stops on is the server's result, decided before
-- the reel starts; every other brainrot on the reel is drawn by the box's own odds (none is put
-- beside the result to tease), and the reel always stops inside the result's own tile. Then the
-- find's own reveal (CurioReveal). A tap skips to the end.
LuckyBoxPanel.REEL = { tiles = 44, at = 38, tile = 96, gap = 8, seconds = 5.2 }

-- The reel's brainrots: `id` at `at`, the rest drawn by the box's odds (`x` gives numbers in [0, 1)).
function LuckyBoxPanel.reel(boxId: string, id: string, x: () -> number): { string }
	local odds = Boxes.odds(boxId)
	local total = 0
	for _, o in odds do
		total += o.chance
	end
	local out = {}
	for i = 1, LuckyBoxPanel.REEL.tiles do
		if i == LuckyBoxPanel.REEL.at then
			out[i] = id
		else
			local r = x() * total
			local pick = odds[#odds].id
			for _, o in odds do
				r -= o.chance
				if r < 0 then
					pick = o.id
					break
				end
			end
			out[i] = pick
		end
	end
	return out
end

function LuckyBoxPanel.reveal(result: { [string]: any })
	waiting = false
	local id = if type(result.id) == "string" then result.id else nil
	local boxId = if type(result.box) == "string" and Boxes.Boxes[result.box] then result.box else chosen
	if not id or not CurioList.byId[id] then
		return
	end
	local def = Boxes.Boxes[boxId]
	local R = LuckyBoxPanel.REEL
	local rarity = tostring(result.rarity or CurioList.byId[id].rarity)
	local colour = CurioList.RarityColour[rarity] or def.glow
	local line = string.format("From %s", def.name)
	if result.new then
		line ..= "  ·  New to your collection"
	elseif type(result.stars) == "number" and result.stars > 1 then
		line ..= string.format("  ·  ★%d now", result.stars)
	end
	if type(result.pityLeft) == "number" then
		line ..= string.format("  ·  Guarantee in %d", result.pityLeft)
	end
	local rng = Random.new()
	local ids = LuckyBoxPanel.reel(boxId, id, function()
		return rng:NextNumber()
	end)

	local shade = Instance.new("Frame")
	shade.Name = "LuckyOpening"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(6, 5, 8)
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.ZIndex = 80
	shade.Active = true
	shade.Parent = Root.toasts
	-- (Build 103) The room dims softly rather than going dark at once.
	Ease.play(shade, Ease.info(0.4, Enum.EasingStyle.Sine), { BackgroundTransparency = 0.15 })
	local size = Root.size()
	local W = math.min(780, math.max(280, size.X - 32))
	local H = R.tile + 34
	Theme.text(shade, string.upper(def.name), 14, "caps", {
		Name = "Box",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, -H / 2 - 14),
		Size = UDim2.fromOffset(W, 20),
		TextColor3 = def.glow,
		ZIndex = 82,
	})
	local window = frame(shade, "Reel", UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(14, 12, 16), 81)
	window.ClipsDescendants = true
	corner(window, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = def.glow
	stroke.Thickness = 2
	stroke.Parent = window
	-- (It settles into place from a touch smaller, and a glow of the box's colour stands behind it.)
	local wscale = Instance.new("UIScale")
	wscale.Scale = 0.94
	wscale.Parent = window
	Ease.play(wscale, Ease.info(0.55, Enum.EasingStyle.Quint), { Scale = 1 })
	local aura = frame(shade, "Aura", UDim2.fromOffset(W + 120, H + 120), UDim2.fromScale(0.5, 0.5), def.glow, 80)
	aura.BackgroundTransparency = 1
	corner(aura, 60)
	local ag = Instance.new("UIGradient")
	ag.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	ag.Parent = aura
	Ease.play(aura, Ease.info(0.9, Enum.EasingStyle.Sine), { BackgroundTransparency = 0.6 })
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.fromOffset(R.tiles * (R.tile + R.gap), R.tile)
	strip.Position = UDim2.fromOffset(0, 17)
	strip.ZIndex = 82
	strip.Parent = window
	local tiles: { Frame } = {}
	for i, cid in ids do
		local c = CurioList.byId[cid]
		local rc = if c then CurioList.RarityColour[c.rarity] or C.smoke else C.smoke
		local t = Instance.new("Frame")
		t.Name = if i == R.at then "Result" else "Tile"
		t.BackgroundColor3 = rc
		t.BackgroundTransparency = 0.78
		t.BorderSizePixel = 0
		t.Size = UDim2.fromOffset(R.tile, R.tile)
		-- (Anchored at its middle, so it swells about its own centre as it passes the marker.)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromOffset((i - 1) * (R.tile + R.gap) + R.tile / 2, R.tile / 2)
		t.ZIndex = 83
		t.Parent = strip
		corner(t, 10)
		local medal = CurioArt.medallion(t, cid, 64)
		medal.AnchorPoint = Vector2.new(0.5, 0)
		medal.Position = UDim2.new(0.5, 0, 0, 8)
		for _, d in medal:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 84
			end
		end
		medal.ZIndex = 84
		local bar = frame(t, "Rarity", UDim2.new(1, -16, 0, 4), UDim2.new(0.5, 0, 1, -8), rc, 84)
		corner(bar, 2)
		tiles[i] = t
	end
	-- The ends of the reel fade into the dark, so the brainrots come and go rather than being cut.
	for side = 0, 1 do
		local fade = frame(window, "Fade", UDim2.new(0.2, 0, 1, 0), UDim2.fromScale(if side == 0 then 0.1 else 0.9, 0.5), Color3.fromRGB(14, 12, 16), 85)
		local fg = Instance.new("UIGradient")
		fg.Transparency = NumberSequence.new(if side == 0 then 0 else 1, if side == 0 then 1 else 0)
		fg.Parent = fade
	end
	-- The gold marker down the middle, with a soft glow and a point at each end.
	local markerGlow = frame(window, "MarkerGlow", UDim2.new(0, 22, 1, 0), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 214, 110), 85)
	local mg = Instance.new("UIGradient")
	mg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })
	mg.Parent = markerGlow
	local marker = frame(window, "Marker", UDim2.new(0, 3, 1, 0), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 214, 110), 86)
	marker.BackgroundTransparency = 0.05
	for side = 0, 1 do
		local point = frame(window, "Point", UDim2.fromOffset(12, 12), UDim2.new(0.5, 0, side, 0), Color3.fromRGB(255, 226, 140), 86)
		point.Rotation = 45
	end
	-- (Each tile swells a little as it passes the marker.)
	local lens: { UIScale } = {}
	for i, t in tiles do
		local u = Instance.new("UIScale")
		u.Parent = t
		lens[i] = u
	end
	local caption = Theme.text(shade, "", 22, "display", {
		Name = "Rarity",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, H / 2 + 22),
		Size = UDim2.fromOffset(W, 30),
		TextColor3 = colour,
		ZIndex = 86,
	})
	caption.TextTransparency = 1
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = "Tap to skip"
	skip.BackgroundTransparency = 1
	skip.FontFace = Brand.Fonts.bodyBold
	skip.TextSize = 12
	skip.TextColor3 = C.smoke
	skip.AnchorPoint = Vector2.new(0.5, 0)
	skip.Position = UDim2.new(0.5, 0, 0.5, H / 2 + 48)
	skip.Size = UDim2.fromOffset(160, 20)
	skip.ZIndex = 86
	skip.Parent = shade

	-- Where the strip stops: the result's tile under the marker (somewhere inside it). (Build 103)
	-- Like a real reel it runs a hair past and eases back to rest, and both the point it runs to
	-- and the point it rests on are inside the result's own tile: it never seems to land on a
	-- neighbour first.
	local step = R.tile + R.gap
	local stopX = W / 2 - ((R.at - 1) * step + R.tile / 2) + rng:NextNumber(-0.25, 0.25) * R.tile
	local over = 0.14 * R.tile
	local SETTLE = 0.45
	local MAIN = R.seconds - SETTLE
	local startX = W / 2 - R.tile / 2
	local function magnify(x: number)
		for i, u in lens do
			local cx = x + (i - 1) * step + R.tile / 2
			local d = math.abs(cx - W / 2) / step
			local want = 1 + 0.1 * math.max(0, 1 - d)
			if math.abs(u.Scale - want) > 0.002 then
				u.Scale = want
			end
		end
	end
	local from = os.clock()
	local finished = false
	local lastTile = -1
	local lastTick = 0
	local beat: RBXScriptConnection? = nil
	local function finish()
		if finished then
			return
		end
		finished = true
		if beat then
			beat:Disconnect()
		end
		strip.Position = UDim2.fromOffset(stopX, 17)
		magnify(stopX)
		skip.Visible = false
		local res = tiles[R.at]
		Ease.play(res, Ease.info(0.5, Enum.EasingStyle.Sine), { BackgroundTransparency = 0.35 })
		local ring = Instance.new("UIStroke")
		ring.Color = colour
		ring.Thickness = 3
		ring.Transparency = 1
		ring.Parent = res
		Ease.play(ring, Ease.info(0.45, Enum.EasingStyle.Sine), { Transparency = 0 })
		-- (The find swells, then rests a touch larger than the rest.)
		local u = lens[R.at]
		Ease.play(u, Ease.info(0.25, Enum.EasingStyle.Quad), { Scale = 1.2 })
		task.delay(0.25, function()
			if u.Parent then
				Ease.play(u, Ease.info(0.6, Enum.EasingStyle.Quint), { Scale = 1.12 })
			end
		end)
		Ease.play(aura, Ease.info(0.4, Enum.EasingStyle.Sine), { BackgroundColor3 = colour, BackgroundTransparency = 0.35 })
		caption.Text = string.format("%s  ·  %s%s", string.upper(rarity), CurioList.byId[id].name, if type(result.mut) == "string" and Brainrots.Mutations[result.mut] then "  ·  " .. Brainrots.Mutations[result.mut].name else "")
		Ease.play(caption, Ease.info(0.5, Enum.EasingStyle.Quint), { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, H / 2 + 12) })
		Sound.play("bellStrike", 0.6)
		if rarity == "Legendary" or rarity == "Mythic" or rarity == "Secret" or rarity == "Limited" then
			pcall(Sound.play, "shimmerFall", 0.6)
		end
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = colour
		flash.BackgroundTransparency = 0.45
		flash.BorderSizePixel = 0
		flash.ZIndex = 79
		flash.Parent = shade
		Ease.play(flash, Ease.info(0.6, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		task.delay(1.6, function()
			-- (Everything lifts away together as the find itself comes up.)
			for _, d in shade:GetDescendants() do
				if d:IsA("Frame") then
					Ease.play(d, Ease.info(0.45, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 })
				elseif d:IsA("TextLabel") or d:IsA("TextButton") then
					Ease.play(d, Ease.info(0.45, Enum.EasingStyle.Sine), { TextTransparency = 1 })
				elseif d:IsA("UIStroke") then
					Ease.play(d, Ease.info(0.45, Enum.EasingStyle.Sine), { Transparency = 1 })
				end
			end
			Ease.play(shade, Ease.info(0.45, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				shade:Destroy()
			end)
			CurioReveal.show(id, line, 0, if type(result.mut) == "string" then result.mut else nil)
			task.spawn(LuckyBoxPanel.refresh)
		end)
	end
	skip.Activated:Connect(finish)
	Sound.play("crystal", 0.5)
	-- The run: it gathers speed for a moment (no jolt from standing), then slows for a long while,
	-- runs its hair past, and eases back to rest.
	local A = 0.07
	local function travel(tau: number): number
		local s = if tau < A then tau * tau / (2 * A) else tau - A / 2
		local t = s / (1 - A / 2)
		return 1 - (1 - t) ^ 4
	end
	local lastX = startX
	beat = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - from
		local x: number
		if elapsed < MAIN then
			x = startX + (stopX - over - startX) * travel(math.clamp(elapsed / MAIN, 0, 1))
		else
			local k = math.clamp((elapsed - MAIN) / SETTLE, 0, 1)
			local e = 0.5 - 0.5 * math.cos(k * math.pi)
			x = (stopX - over) + over * e
		end
		strip.Position = UDim2.fromOffset(x, 17)
		magnify(x)
		local under = math.floor((W / 2 - x) / step)
		if under ~= lastTile then
			lastTile = under
			if os.clock() - lastTick > 0.05 then
				lastTick = os.clock()
				-- (The ticks lighten as it slows.)
				local speed = math.clamp(math.abs(lastX - x) / 40, 0, 1)
				Sound.play("tick", 0.18, 0.92 + 0.2 * speed)
			end
		end
		lastX = x
		if elapsed >= R.seconds then
			finish()
		end
	end)
end

-- Someone else in this house opened a Mythic: one line, as it really came.
function LuckyBoxPanel.pulled(m: { [string]: any })
	local c = CurioList.byId[tostring(m.id)]
	local box = Boxes.Boxes[tostring(m.box)]
	if not c or not box then
		return
	end
	local mut = if type(m.mut) == "string" and Brainrots.Mutations[m.mut] then Brainrots.Mutations[m.mut].name .. " " else ""
	Toast.show("Luxe Lucky Boxes", string.format("%s opened a %s%s (%s) from %s.", tostring(m.name), mut, c.name, c.rarity, box.name), 5)
	if Root.isOpen(NAME) then
		task.spawn(LuckyBoxPanel.refresh)
	end
end


function LuckyBoxPanel.isOpen(): boolean
	return Root.isOpen(NAME)
end

function LuckyBoxPanel.close()
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
end

function LuckyBoxPanel.start()
	-- (Nothing to listen for since Build 85: an open is answered at once, in Gems or Gilt.)
end

return LuckyBoxPanel
