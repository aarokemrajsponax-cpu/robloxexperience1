--!strict
-- The Boutique's counter (§12): the Offers (the catalog's: Double Gilt, God-Mode Luck, the Gold
-- Key, VIP Velocity Elite, Emperor's Decree, Megalodon Rainmaker, Gilt purses, a Golden Hour for
-- the whole house), today's six, the week's two, the season's collection, the house's own pieces
-- for Gilt, the Gold Key, the Ledger and (in a guest's first week) the Introduction. Every Robux
-- price is Roblox's own, read live by the server. Nothing here changes a score. Anything can be
-- bought for another guest in the house as a gift.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local RoundPanel = require(script.Parent.RoundPanel)
local DecreePanel = require(script.Parent.DecreePanel)
local Closet = require(script.Parent.Parent.Closet)
local ProductArt = require(script.Parent.ProductArt)
local Acquired = require(script.Parent.Acquired)
local Flourish = require(script.Parent.Flourish)
local ProductConfig = require(ReplicatedStorage.Shared.ProductConfig)
local BoutiqueRules = require(ReplicatedStorage.Shared.Boutique)
local UserInputService = game:GetService("UserInputService")

local BoutiquePanel = {}

local NAME = "Boutique"
local ROBUX = utf8.char(0xE002) -- Roblox's Robux mark, in Builder Sans

type Card = { [string]: any }

local shelves: { [string]: any }? = nil
local currentTab = "today"
local list: ScrollingFrame? = nil
local tabBar: Theme.Tabs? = nil
local balance: TextLabel? = nil
-- Shopping for someone else (from admiring them): every Buy becomes a gift to them.
local giftFor: { userId: number, name: string }? = nil

function BoutiquePanel.swatch(style: { [string]: any }?): Color3
	if style then
		local c = style.felt or style.colour or style.back or style.frame
		if typeof(c) == "Color3" then
			return c
		end
	end
	return Brand.Colours.gold
end

local function robux(price: number?): string
	return if price then ROBUX .. " " .. tostring(price) else "Not on sale yet"
end

local function clear(frame: Instance)
	for _, c in frame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- (Build 109) What the server last said to a purchase: the confirm key shows it (a moment of
-- green, "Yours", only once the server has said it's done; garnet and why, if not).
local lastAnswer: { ok: boolean, why: string? } = { ok = false }
local function after(result: any, done: string?)
	lastAnswer = {
		ok = type(result) == "table" and result.ok == true,
		why = if type(result) == "table" and result.short then "Not enough Gilt" elseif type(result) == "table" and type(result.why) == "string" then "Not just now" else "No answer",
	}
	if type(result) ~= "table" then
		Toast.show("The Boutique", "The counter didn't answer. Try again in a moment.", 3)
	elseif not result.ok then
		if result.short then
			Toast.refused(result)
		else
			Toast.show("The Boutique", tostring(result.why or "Not just now."), 3)
		end
	elseif result.credited then
		Toast.show("The Boutique", "Paid with your credit. It's yours.", 3)
	elseif type(result.notice) == "table" then
		Toast.show(tostring(result.notice.title or "The Boutique"), tostring(result.notice.line or ""), 5)
	elseif done then
		Toast.show("The Boutique", done, 3)
	end
end

local function giftPicker(card: Card)
	local s = shelves
	if not s or #s.guests == 0 then
		Toast.show("A gift", "There's nobody else in the house just now.", 3)
		return
	end
	local size = Root.size()
	local group, content = Theme.glass(Root.panels, "GiftPicker", UDim2.fromOffset(math.min(360, size.X - 24), math.min(120 + #s.guests * 52, size.Y - 40)))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "A gift of " .. card.name, 18, "display", { LayoutOrder = 1 })
	for i, g in s.guests do
		Theme.key(content, g.name, false, function()
			Root.close("GiftPicker")
			after(Closet.ask({ op = "buy", item = card.id, giftTo = g.userId }))
		end, 260).LayoutOrder = 1 + i
	end
	Theme.key(content, "Not now", false, function()
		Root.close("GiftPicker")
	end, 260).LayoutOrder = 100
	Root.open("GiftPicker", group)
end

local PERMANENT = "Permanent: yours for good"

-- A closer look at a piece (its picture large, all its words, what it is for good), and, for
-- Gilt, the purchase confirmed before anything is spent: the price, and what you hold.
-- (Build 136) `robuxBuy`: from a tap on a piece's picture, its Robux price and key, so a closer look
-- can end in a purchase too.
local function closer(card: Card, giltPrice: number?, onBuy: (() -> ())?, robuxBuy: { price: number, press: () -> () }?)
	local CARD = "BoutiqueCloser"
	if Root.isOpen(CARD) then
		Root.close(CARD)
	end
	local size = Root.size()
	local group, content = Theme.glass(Root.panels, CARD, UDim2.fromOffset(math.min(440, size.X - 24), math.min(if onBuy then 430 else 400, size.Y - 40)), nil, nil, "ruby")
	-- (Build 136) A card you're about to press arrives calmly (Root: a small rise, no big spring):
	-- with the full spring, and the piece spinning as it opened, the key and the piece moved out
	-- from under the pointer just as the guest went to press.
	group:SetAttribute("Calm", true)
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, if onBuy then "Confirm your purchase" else "A closer look", 11, "caps", { LayoutOrder = 1 })
	local artHolder = Instance.new("Frame")
	artHolder.BackgroundTransparency = 1
	artHolder.Size = UDim2.new(1, 0, 0, 132)
	artHolder.LayoutOrder = 2
	artHolder.Parent = content
	local art = ProductArt.draw(artHolder, card.kind, card.style, 128)
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.fromScale(0.5, 0)
	-- (Build 112) On the display stand: it turns round at a tap. (Build 136: no longer by itself as
	-- the card opens: it moved while the guest went to press.)
	local turn = Instance.new("TextButton")
	turn.Name = "Turn"
	turn.Text = ""
	turn.BackgroundTransparency = 1
	turn.AnchorPoint = Vector2.new(0.5, 0)
	turn.Position = UDim2.fromScale(0.5, 0)
	turn.Size = UDim2.fromOffset(132, 132)
	turn.ZIndex = art.ZIndex + 5
	turn.Parent = artHolder
	turn.Activated:Connect(function()
		Flourish.spin(art, 1, 0.9)
	end)
	Theme.text(content, card.name, 22, "display", { LayoutOrder = 3 })
	Theme.text(content, string.upper(tostring(card.kindName or "")) .. "  ·  " .. PERMANENT, 11, "bodyBold", { LayoutOrder = 4, TextColor3 = Color3.fromRGB(255, 196, 160) })
	Theme.text(content, card.line or "", 13, "body", { LayoutOrder = 5, TextColor3 = Brand.Colours.smoke, TextWrapped = true })
	if giltPrice then
		local after = Closet.gilt - giltPrice
		Theme.text(content, string.format("%s Gilt  ·  you hold %s%s", RoundPanel.number(giltPrice), RoundPanel.number(Closet.gilt), if after >= 0 then string.format(", %s after", RoundPanel.number(after)) else ""), 14, "bodyBold", { LayoutOrder = 6, TextColor3 = if after >= 0 then Brand.Colours.lightGold else Color3.fromRGB(240, 120, 120) })
	end
	local keys = Instance.new("Frame")
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 46)
	keys.LayoutOrder = 7
	keys.Parent = content
	Theme.list(keys, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	if onBuy and giltPrice then
		local enough = Closet.gilt >= giltPrice
		local buyKey: TextButton? = nil
		buyKey = Theme.key(keys, if enough then "Buy for " .. RoundPanel.number(giltPrice) .. " Gilt" else "Not enough Gilt", enough, function()
			if not enough or not buyKey then
				return
			end
			local k = buyKey :: TextButton
			Theme.keyState(k, "loading")
			task.spawn(function()
				onBuy()
				local won = lastAnswer.ok
				Theme.keyState(k, if won then "success" else "error", if won then "Yours" else lastAnswer.why)
				task.wait(0.25)
				Root.close(CARD)
				-- (Build 110) Once the server has said it's done: the moment it becomes yours.
				if won then
					Acquired.show({
						title = card.name,
						line = string.upper(tostring(card.kindName or "")) .. "  ·  " .. PERMANENT,
						art = function(holder: Frame, px: number)
							local a = ProductArt.draw(holder, card.kind, card.style, px)
							a.AnchorPoint = Vector2.new(0.5, 0.5)
							a.Position = UDim2.fromScale(0.5, 0.5)
						end,
					})
				end
			end)
		end, 230)
		local madeBuy = buyKey :: TextButton
		madeBuy.LayoutOrder = 1
	elseif robuxBuy then
		local k = Theme.key(keys, "Buy · " .. robux(robuxBuy.price), true, function()
			Root.close(CARD)
			robuxBuy.press()
		end, 230)
		k.Name = "BuyRobux"
		k.LayoutOrder = 1
	end
	Theme.key(keys, if onBuy then "Not now" else "Close", false, function()
		Root.close(CARD)
	end, 130).LayoutOrder = 2
	Root.open(CARD, group)
end
BoutiquePanel.closer = closer

-- One piece on the shelf.
-- A row as tall as what's in it (and at least `least`), padded inside: long words push the row
-- down rather than spill over the next one.
local function grows(r: Frame, least: number)
	r.Size = UDim2.new(1, 0, 0, 0)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local floor = Instance.new("UISizeConstraint")
	floor.MinSize = Vector2.new(0, least)
	floor.Parent = r
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = r
end

local RARITY = {
	Common = Color3.fromRGB(200, 200, 205),
	Uncommon = Color3.fromRGB(110, 220, 120),
	Rare = Color3.fromRGB(90, 160, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 196, 60),
	Mythic = Color3.fromRGB(255, 90, 120),
	Limited = Color3.fromRGB(255, 150, 120),
}
local RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Limited = 7 } :: { [string]: number }

local function row(parent: Instance, card: Card, order: number, mode: "robux" | "gilt" | "show")
	local r = Instance.new("Frame")
	r.Name = "Card_" .. card.id
	Flourish.glint(r)
	r.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	r.BackgroundTransparency = 0.35
	grows(r, 86)
	r.LayoutOrder = order
	r.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2)
	corner.Parent = r
	-- Its picture: the piece itself, drawn in its own colours (ProductArt); a tap for a closer look.
	local art = ProductArt.draw(r, card.kind, card.style, 66)
	art.Name = "Swatch"
	art.Position = UDim2.fromOffset(0, 0)
	local look = Instance.new("TextButton")
	look.Name = "Preview"
	look.Text = ""
	look.BackgroundTransparency = 1
	look.Size = UDim2.fromOffset(66, 66)
	look.Position = UDim2.fromOffset(0, 0)
	look.Parent = r
	look.Activated:Connect(function()
		-- (Build 136) A tap on the piece: a closer look, with its Robux key where it's on sale.
		if mode == "robux" and not card.owned and not giftFor and type(card.robux) == "number" then
			closer(card, nil, nil, {
				price = card.robux,
				press = function()
					after(Closet.ask({ op = "buy", item = card.id }))
				end,
			})
		else
			closer(card, nil, nil)
		end
	end)
	local texts = Instance.new("Frame")
	texts.BackgroundTransparency = 1
	texts.Position = UDim2.fromOffset(78, -2)
	texts.Size = UDim2.new(1, -78 - 166, 0, 0)
	texts.AutomaticSize = Enum.AutomaticSize.Y
	texts.Parent = r
	Theme.list(texts, 2).HorizontalAlignment = Enum.HorizontalAlignment.Left
	-- (Build 110) Its rarity first, coloured as the house colours rarities; a season's piece says so.
	local rarity = if card.limited then "Limited" else card.rarity
	local caps = Theme.text(texts, (if rarity then string.upper(rarity) .. "  ·  " else "") .. (card.kindName or ""), 10, "caps", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left })
	if rarity and RARITY[rarity] then
		caps.TextColor3 = RARITY[rarity]
	elseif card.limited then
		caps.TextColor3 = Color3.fromRGB(255, 150, 120)
	end
	Theme.text(texts, card.name, 17, "display", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left })
	Theme.text(texts, card.line or "", 12, "body", { LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.smoke })
	-- (Build 96) A money move says how it's played.
	if card.kind == "gesture" and type(card.style) == "table" and type(card.style.fx) == "string" then
		Theme.text(texts, "Wear it, then press G (on a phone, the Emote key).", 11, "bodyMedium", { LayoutOrder = 3, Name = "HowToPlay", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.lightGold })
	end
	-- (Every piece in the house is for good: said plainly, on every one.)
	Theme.text(texts, PERMANENT, 10, "bodyBold", { LayoutOrder = 4, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 196, 160) })
	local actions = Instance.new("Frame")
	actions.BackgroundTransparency = 1
	actions.AnchorPoint = Vector2.new(1, 0.5)
	actions.Position = UDim2.new(1, 0, 0.5, 0)
	actions.Size = UDim2.fromOffset(160, 76)
	actions.Parent = r
	Theme.list(actions, 4).HorizontalAlignment = Enum.HorizontalAlignment.Right
	if card.owned then
		Theme.text(actions, "Yours", 13, "caps", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Right })
		if mode ~= "show" then
			local k = Theme.key(actions, "Wear it", false, function()
				after(Closet.ask({ op = "equip", kind = card.kind, id = card.id }), "Worn.")
			end, 150)
			k.Size = UDim2.fromOffset(150, 34)
			k.LayoutOrder = 2
		end
	elseif mode == "robux" and giftFor then
		local recipient = giftFor
		if type(card.robux) == "number" then
			local give = Theme.key(actions, "Gift · " .. robux(card.robux), true, function()
				after(Closet.ask({ op = "buy", item = card.id, giftTo = recipient.userId }))
			end, 150)
			give.Size = UDim2.fromOffset(150, 34)
			give.LayoutOrder = 1
		else
			Theme.text(actions, "Gifts open with Robux sales", 12, "body", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Brand.Colours.dim })
		end
	elseif mode == "robux" then
		-- Robux when the piece's price tier is on sale; Gilt always (Config.Gilt.perRobux).
		local both = type(card.robux) == "number" and type(card.giltAlt) == "number"
		local h = if both then 24 else 34
		if type(card.robux) == "number" then
			local buy = Theme.key(actions, "Buy · " .. robux(card.robux), true, function()
				after(Closet.ask({ op = "buy", item = card.id }))
			end, 150)
			buy.Size = UDim2.fromOffset(150, h)
			buy.LayoutOrder = 1
		end
		if type(card.giltAlt) == "number" then
			local enough = Closet.gilt >= card.giltAlt
			local g = Theme.key(actions, RoundPanel.number(card.giltAlt) .. " Gilt", not both and enough, function()
				closer(card, card.giltAlt, function()
					after(Closet.ask({ op = "buyGilt", item = card.id }), "It's yours.")
				end)
			end, 150)
			g.Size = UDim2.fromOffset(150, h)
			g.LayoutOrder = 2
		end
		if type(card.robux) == "number" then
			local gift = Theme.key(actions, "Gift", false, function()
				giftPicker(card)
			end, 150)
			gift.Size = UDim2.fromOffset(150, if both then 22 else 30)
			gift.LayoutOrder = 3
		end
	elseif mode == "gilt" then
		if card.locked then
			Theme.text(actions, "For " .. tostring(card.standing) .. "s", 12, "body", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Brand.Colours.dim })
		else
			local buy = Theme.key(actions, RoundPanel.number(card.gilt or 0) .. " Gilt", true, function()
				closer(card, card.gilt or 0, function()
					after(Closet.ask({ op = "buyGilt", item = card.id }), "It's yours.")
				end)
			end, 150)
			buy.Size = UDim2.fromOffset(150, 34)
			buy.LayoutOrder = 1
		end
	end
end

local function note(parent: Instance, text: string, order: number)
	Theme.text(parent, text, 13, "body", { LayoutOrder = order, TextColor3 = Brand.Colours.smoke })
end

-- A key to buy something for Robux, or, while it isn't on sale (its product isn't made yet, or
-- Roblox hasn't said its price), a quiet line saying so instead of a key that does nothing.
local function buyKey(parent: Instance, label: string, price: number?, order: number, onPress: () -> (), primary: boolean?)
	if type(price) ~= "number" then
		Theme.text(parent, label .. " · not on sale yet", 13, "body", { LayoutOrder = order, TextColor3 = Brand.Colours.dim })
		return
	end
	local k = Theme.key(parent, label .. " · " .. robux(price), if primary == nil then true else primary, onPress, 320)
	k.LayoutOrder = order
end

-- One offer: its name, what it does and for how long, why it can't be had just now if so, and its
-- price key on the right. The row grows with its words.
local function offerRow(frame: Instance, o: { [string]: any }, order: number)
	local r = Instance.new("Frame")
	r.Name = "Offer_" .. tostring(o.key)
	r.BackgroundColor3 = if o.best then Color3.fromRGB(34, 26, 12) else Color3.fromRGB(16, 16, 20)
	r.BackgroundTransparency = 0.15
	grows(r, 86)
	r.LayoutOrder = order
	r.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = r
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Brand.Colours.gold
	edge.Transparency = if o.best then 0.1 else 0.7
	edge.Parent = r
	local texts = Instance.new("Frame")
	texts.BackgroundTransparency = 1
	texts.Size = UDim2.new(1, -166, 0, 0)
	texts.AutomaticSize = Enum.AutomaticSize.Y
	texts.Parent = r
	Theme.list(texts, 3).HorizontalAlignment = Enum.HorizontalAlignment.Left
	if o.best then
		Theme.text(texts, "Best value", 10, "caps", { LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Left })
	end
	Theme.text(texts, o.name, 22, "display", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left })
	Theme.text(texts, o.line or "", 12, "body", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.smoke, TextWrapped = true })
	-- What it is, plainly: for good, for a time (and how long), or used once; what's in it.
	local term = ProductConfig.term(tostring(o.key))
	if term ~= "" then
		Theme.text(texts, term, 11, "bodyBold", { LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 196, 160), TextWrapped = true }).Name = "Term"
	end
	-- What the server says about it now (Luck's time left, a rain waiting), or why it can't be
	-- bought just now.
	local aside = if o.disabled and type(o.why) == "string" then o.why elseif type(o.status) == "string" then o.status else nil
	if aside then
		Theme.text(texts, aside, 11, "bodyMedium", { LayoutOrder = 4, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.lightGold, TextWrapped = true })
	end
	local compose = o.action == "compose"
	local k = Theme.key(r, if compose then "Write it" else robux(o.price), not o.disabled, function()
		if compose then
			Root.close(NAME)
			DecreePanel.open()
		elseif o.disabled then
			Toast.show("The Boutique", tostring(o.why or "Not just now."), 3)
		else
			after(Closet.ask({ op = "offer", key = o.key }))
		end
	end, 150)
	k.Name = "Buy"
	k.AnchorPoint = Vector2.new(1, 0.5)
	k.Position = UDim2.new(1, 0, 0.5, 0)
	k.Size = UDim2.fromOffset(150, 40)
end


---------------------------------------------------------------------------------------------------
-- (Build 96) Boosters, the Brainrot Market, auras and titles, and the Featured front page.
---------------------------------------------------------------------------------------------------

-- "5 h 12 min" (the real time left, from the server's clock).
local function hm(seconds: number): string
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	return if h > 0 then string.format("%d h %d min", h, m) else string.format("%d min", math.max(1, m))
end
BoutiquePanel.hm = hm

-- A heading between shelves on the Featured page: its words, and a key to see the whole shelf.
local function section(parent: Instance, title: string, order: number, seeAll: string?, seeLabel: string?)
	local bar = Instance.new("Frame")
	bar.Name = "Section"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(1, 0, 0, 34)
	bar.LayoutOrder = order
	bar.Parent = parent
	Theme.text(bar, title, 12, "caps", { Size = UDim2.new(1, -160, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.lightGold })
	if seeAll then
		local k = Theme.key(bar, seeLabel or "See them all", false, function()
			currentTab = seeAll
			BoutiquePanel.render()
		end, 150)
		k.Name = "SeeAll"
		k.AnchorPoint = Vector2.new(1, 0.5)
		k.Position = UDim2.new(1, 0, 0.5, 0)
		k.Size = UDim2.fromOffset(150, 30)
	end
end

-- A plain confirmation before a big Gilt spend: what it is, the price, what you hold after.
local function confirm(title: string, line: string, gilt: number, onYes: () -> (), glyph: string?)
	local CARD = "BoutiqueConfirm"
	if Root.isOpen(CARD) then
		Root.close(CARD)
	end
	local size = Root.size()
	local group, content = Theme.glass(Root.panels, CARD, UDim2.fromOffset(math.min(420, size.X - 24), math.min(280, size.Y - 40)), nil, nil, "ruby")
	group:SetAttribute("Calm", true) -- (Build 136: see closer)
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Confirm your purchase", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, title, 22, "display", { LayoutOrder = 2 })
	Theme.text(content, line, 13, "body", { LayoutOrder = 3, TextColor3 = Brand.Colours.smoke, TextWrapped = true })
	local left = Closet.gilt - gilt
	Theme.text(content, string.format("%s Gilt  ·  you hold %s%s", RoundPanel.number(gilt), RoundPanel.number(Closet.gilt), if left >= 0 then string.format(", %s after", RoundPanel.number(left)) else ""), 14, "bodyBold", { LayoutOrder = 4, TextColor3 = if left >= 0 then Brand.Colours.lightGold else Color3.fromRGB(240, 120, 120) })
	local keys = Instance.new("Frame")
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 46)
	keys.LayoutOrder = 5
	keys.Parent = content
	Theme.list(keys, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local enough = left >= 0
	local yesKey: TextButton? = nil
	yesKey = Theme.key(keys, if enough then "Buy for " .. RoundPanel.number(gilt) .. " Gilt" else "Not enough Gilt", enough, function()
		if not enough or not yesKey then
			return
		end
		local k = yesKey :: TextButton
		Theme.keyState(k, "loading")
		task.spawn(function()
			onYes()
			local won = lastAnswer.ok
			Theme.keyState(k, if won then "success" else "error", if won then "Yours" else lastAnswer.why)
			task.wait(0.25)
			Root.close(CARD)
			if won then
				Acquired.show({ title = title, line = line, glyph = glyph or "✦" })
			end
		end)
	end, 230)
	local madeYes = yesKey :: TextButton
	madeYes.LayoutOrder = 1
	Theme.key(keys, "Not now", false, function()
		Root.close(CARD)
	end, 130).LayoutOrder = 2
	Root.open(CARD, group)
end

-- A row with a big glyph on the left in its colour, words in the middle and one key on the right.
local function glyphRow(parent: Instance, name: string, order: number, glyph: string, colour: Color3, caps: string, title: string, line: string, extra: string?, keyText: string?, keyOn: boolean, onKey: (() -> ())?, aside: string?, short: { string }?)
	local r = Instance.new("Frame")
	r.Name = name
	r.BackgroundColor3 = colour:Lerp(Color3.fromRGB(10, 10, 14), 0.86)
	Flourish.glint(r)
	r.BackgroundTransparency = 0.1
	grows(r, 86)
	r.LayoutOrder = order
	r.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = r
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = colour
	edge.Transparency = 0.35
	edge.Thickness = 1.5
	edge.Parent = r
	local disc = Instance.new("TextLabel")
	disc.Name = "Glyph"
	disc.BackgroundColor3 = colour:Lerp(Color3.fromRGB(0, 0, 0), 0.7)
	disc.Size = UDim2.fromOffset(62, 62)
	disc.TextScaled = true
	disc.Text = glyph
	disc.Parent = r
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = disc
	local ds = Instance.new("UIStroke")
	ds.Color = colour
	ds.Thickness = 2
	ds.Parent = disc
	local dp = Instance.new("UIPadding")
	dp.PaddingTop = UDim.new(0, 10)
	dp.PaddingBottom = UDim.new(0, 10)
	dp.PaddingLeft = UDim.new(0, 10)
	dp.PaddingRight = UDim.new(0, 10)
	dp.Parent = disc
	local texts = Instance.new("Frame")
	texts.BackgroundTransparency = 1
	texts.Position = UDim2.fromOffset(74, -2)
	texts.Size = UDim2.new(1, -74 - 166, 0, 0)
	texts.AutomaticSize = Enum.AutomaticSize.Y
	texts.Parent = r
	Theme.list(texts, 2).HorizontalAlignment = Enum.HorizontalAlignment.Left
	Theme.text(texts, caps, 10, "caps", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = colour })
	Theme.text(texts, title, 18, "display", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left })
	Theme.text(texts, line, 12, "body", { LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.smoke, TextWrapped = true })
	if extra then
		Theme.text(texts, extra, 11, "bodyBold", { LayoutOrder = 4, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 196, 160), TextWrapped = true }).Name = "Term"
	end
	if aside then
		Theme.text(texts, aside, 11, "bodyMedium", { LayoutOrder = 5, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.lightGold, TextWrapped = true }).Name = "Aside"
	end
	if short then
		Theme.text(texts, short[1], 10, "caps", { LayoutOrder = 6, Name = "Short", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 120, 120) })
		Theme.text(texts, short[2], 12, "bodyBold", { LayoutOrder = 7, Name = "Nudge", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 220, 150) })
	end
	if keyText then
		local k = Theme.key(r, keyText, keyOn, function()
			if onKey then
				onKey()
			end
		end, 150)
		k.Name = "Buy"
		k.AnchorPoint = Vector2.new(1, 0.5)
		k.Position = UDim2.new(1, 0, 0.5, 0)
		k.Size = UDim2.fromOffset(150, 40)
	end
end

-- (Build 97) Where the purse is short: "Insufficient Gilt" on top, "Gotta get more lol" under it
-- (Voice.Short), or nil when it's affordable.
local function shortOf(price: number, have: number, gems: boolean?): { string }?
	if have >= price then
		return nil
	end
	local V = require(ReplicatedStorage.Shared.Voice).Short
	return { if gems then V.gems else V.gilt, V.line }
end

local function boosterRow(parent: Instance, b: { [string]: any }, order: number)
	local colour = if typeof(b.colour) == "Color3" then b.colour else Brand.Colours.gold
	local aside = if type(b.running) == "number" then string.format("Running: %s left. Buying again adds %s.", hm(b.running), hm(b.seconds)) elseif type(b.blockedBy) == "string" then string.format("%s is running: this one can start when it's done.", b.blockedBy) else nil
	-- (What it would add, from the guest's own play: the server's sum, said as a pace.)
	if type(b.estimate) == "number" and b.estimate > 0 and not b.running then
		local pace = if b.kind == "squad" then string.format("Your squad earns %s Gilt an hour: about +%s more.", RoundPanel.number(b.squadRate or 0), RoundPanel.number(b.estimate)) else string.format("At your pace this visit: about +%s Gilt.", RoundPanel.number(b.estimate))
		aside = if aside then pace .. " " .. aside else pace
	end
	glyphRow(parent, "Booster_" .. tostring(b.id), order, b.glyph or "✨", colour, string.format("Booster · ×%s · %s", tostring(b.mult), hm(b.seconds)), b.name, b.line or "", "For a time: from the moment you buy it. Gilt only.", RoundPanel.number(b.gilt) .. " Gilt", b.blockedBy == nil and Closet.gilt >= b.gilt, function()
		confirm(b.name, (b.line or "") .. " It starts as soon as you buy it.", b.gilt, function()
			after(Closet.ask({ op = "booster", id = b.id }), b.name .. " is running.")
		end, b.glyph or "✨")
	end, aside, if b.running or b.blockedBy then nil else shortOf(b.gilt, Closet.gilt))
end

local function marketRow(parent: Instance, m: { [string]: any }, order: number)
	local colour = RARITY[m.rarity] or Brand.Colours.gold
	local extra = string.format("Earns %s Gilt an hour in your squad. Yours for good.", RoundPanel.number(m.rate or 0))
	glyphRow(parent, "Market_" .. tostring(m.id), order, m.glyph or "🗿", colour, string.upper(tostring(m.rarity)) .. " BRAINROT", m.name, m.line or "", extra, if m.bought then "Yours today" else RoundPanel.number(m.gilt) .. " Gilt", not m.bought and Closet.gilt >= m.gilt, function()
		if m.bought then
			return
		end
		confirm(m.name, string.format("The exact one shown, never a random pick: a %s brainrot for your collection and squad.", tostring(m.rarity)), m.gilt, function()
			after(Closet.ask({ op = "market", id = m.id }))
		end, m.glyph or "🗿")
	end, nil, if m.bought then nil else shortOf(m.gilt, Closet.gilt))
end

local function gemAsk(request: { [string]: any }): any
	local ok, result = pcall(function()
		return require(ReplicatedStorage.Shared.Remotes).func("GemAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

local function gemRow(parent: Instance, g: { [string]: any }, order: number, gems: number)
	local colour = if typeof(g.colour) == "Color3" then g.colour else Color3.fromRGB(190, 150, 255)
	local caps = if g.kind == "aura" then "Aura · round you, seen by everyone" elseif g.kind == "title" then "Title · above your name" else "Companion · at your shoulder"
	local keyText = if g.worn then "Wearing" elseif g.owned then "Wear it" else tostring(g.gems) .. " Gems"
	glyphRow(parent, "Gem_" .. tostring(g.id), order, g.glyph or "✨", colour, caps, g.name, g.line or "", "Permanent: yours for good. Gems only.", keyText, not g.worn and (g.owned or gems >= g.gems), function()
		if g.worn then
			return
		end
		local result = if g.owned then gemAsk({ op = "equip", kind = g.kind, id = g.id }) else gemAsk({ op = "buy", id = g.id })
		if type(result) == "table" and result.ok then
			Toast.show("The Boutique", if g.owned then "Worn." else g.name .. " is yours, and worn.", 3)
			BoutiquePanel.refresh()
		else
			after(result)
		end
	end, nil, if g.owned or g.worn then nil else shortOf(g.gems, gems, true))
end

-- The front page: what's new today and the strongest things on sale, each with its own key.
-- (Build 110) Every wardrobe piece of a kind on the shelves (the week's, today's and the staples),
-- rarest first.
local function wardrobeOf(s: { [string]: any }, kind: string): { Card }
	local out: { Card } = {}
	local seen: { [string]: boolean } = {}
	for _, list in { s.featured or {}, s.today or {}, s.always or {} } do
		for _, c in list do
			if c.kind == kind and not seen[c.id] then
				seen[c.id] = true
				table.insert(out, c)
			end
		end
	end
	table.sort(out, function(a, b)
		return (RARITY_RANK[a.rarity or ""] or 0) > (RARITY_RANK[b.rarity or ""] or 0)
	end)
	return out
end

local function featured(frame: Instance, s: { [string]: any }, add: () -> number)
	local turns = if type(s.turnsIn) == "number" then hm(s.turnsIn) else nil
	note(frame, "New pieces and new brainrots every day at midnight (UTC)" .. (if turns then ": the next in " .. turns .. "." else "."), add())
	-- The wardrobe first: what everyone in the house sees you wearing.
	for _, pair in { { "look", "outfits", "Outfits · worn where everyone sees them" }, { "aura", "auras", "Auras · light all round you" }, { "trail", "trails", "Trails · a streak behind you as you move" } } do
		local pieces = wardrobeOf(s, pair[1])
		if #pieces > 0 then
			section(frame, pair[3], add(), pair[2], "See all")
			for i, c in pieces do
				if i <= 2 then
					row(frame, c, add(), "robux")
				end
			end
		end
	end
	local boosters = s.boosters and s.boosters.list or {}
	if #boosters > 0 then
		section(frame, "Boosters · for Gilt", add(), "boosters")
		for i, b in boosters do
			if b.kind == "gilt" and i <= 3 then
				boosterRow(frame, b, add())
			end
		end
	end
	if #(s.market or {}) > 0 then
		section(frame, "Today's brainrots · for Gilt", add(), "market")
		for _, m in s.market do
			marketRow(frame, m, add())
		end
	end
end

-- (Build 117, mended in 118) What a shelf shows, as one line of words: the same words, the same
-- shelf. The Boutique is drawn again only when they change, so a key never moves under a guest's
-- pointer because their Gilt ticked up (every change of Gilt sends the purse again). The fields
-- that change with the clock or the purse (shared/Boutique.VOLATILE: the balance, a booster's
-- time left, the clock to midnight, this visit's pace) are left out: Build 117 left the balance
-- in, so the shelf looked changed after every tick and was rebuilt all the same.
local SKIP = BoutiqueRules.VOLATILE
local function words(v: any, out: { string }, depth: number)
	if depth > 8 then
		return
	end
	if type(v) == "table" then
		local keys = {}
		for k in v do
			table.insert(keys, tostring(k))
		end
		table.sort(keys)
		for _, k in keys do
			if not SKIP[k] then
				local x = v[k]
				if x == nil then
					x = v[tonumber(k) :: any]
				end
				table.insert(out, k .. "=")
				words(x, out, depth + 1)
				-- (A price the purse can or can't meet changes the key: that's part of the shelf.)
				if (k == "gilt" or k == "price") and type(x) == "number" then
					table.insert(out, if Closet.gilt >= x then "+" else "-")
				end
			end
		end
	else
		table.insert(out, tostring(v))
	end
	table.insert(out, ";")
end
local function signature(s: { [string]: any }): string
	local out = { currentTab, tostring(giftFor and giftFor.userId), tostring(Closet.goldKey) }
	words(s, out, 0)
	return table.concat(out, "")
end
local drawn: string? = nil

local function render()
	local frame = list
	local s = shelves
	if not frame or not s then
		return
	end
	-- (Build 117) Redrawn in place: the shelf stays where the guest had scrolled it.
	local keep = if frame:GetAttribute("Tab") == currentTab then frame.CanvasPosition else nil
	frame:SetAttribute("Tab", currentTab)
	drawn = signature(s)
	clear(frame)
	if tabBar then
		tabBar.select(currentTab)
	end
	if balance then
		balance.Text = string.format("%s Gilt", RoundPanel.number(Closet.gilt))
	end
	local order = 0
	local function add(): number
		order += 1
		return order
	end
	if currentTab == "featured" then
		featured(frame, s, add)
	elseif currentTab == "boosters" then
		note(frame, "Boosters for Gilt: each starts the moment you buy it.", add())
		note(frame, "One of each kind runs at a time.", add())
		local sess = s.boosters and s.boosters.session
		if type(sess) == "table" and (sess.gilt or 0) > 0 then
			note(frame, string.format("This visit you've earned %s Gilt in %d min.", RoundPanel.number(sess.gilt), sess.minutes or 1), add())
		end
		for _, b in (s.boosters and s.boosters.list or {}) do
			boosterRow(frame, b, add())
		end
	elseif currentTab == "market" then
		note(frame, "Five brainrots a day for Gilt, a Mythic among them: a fixed price by rarity, steeper the rarer.", add())
		note(frame, "The exact one shown, never a random pick. One of each a day.", add())
		if type(s.turnsIn) == "number" then
			note(frame, "New brainrots in " .. hm(s.turnsIn) .. ".", add())
		end
		for _, m in s.market or {} do
			marketRow(frame, m, add())
		end
	elseif currentTab == "outfits" or currentTab == "auras" or currentTab == "trails" then
		local kind = if currentTab == "outfits" then "look" elseif currentTab == "auras" then "aura" else "trail"
		note(frame, if kind == "look" then "Outfits drawn on your own avatar: crowns, chains, shades, top hats, capes, wings. Everyone in the house sees them." elseif kind == "aura" then "Light all round you, like the northern lights: everyone in the house sees it." else "A streak of light behind you as you move: everyone in the house sees it.", add())
		note(frame, "Rarer pieces cost more. Every price is shown before you buy, and each is yours for good.", add())
		local pieces = wardrobeOf(s, kind)
		if #pieces > 0 then
			section(frame, "On the shelves · for Robux", add())
			for _, c in pieces do
				row(frame, c, add(), "robux")
			end
		end
		local forGilt = {}
		for _, c in s.gilt or {} do
			if c.kind == kind then
				table.insert(forGilt, c)
			end
		end
		if #forGilt > 0 then
			section(frame, "For Gilt · earned by playing", add())
			for _, c in forGilt do
				row(frame, c, add(), "gilt")
			end
		end
		local seasonal = {}
		if s.season and type(s.season.pieces) == "table" then
			for _, c in s.season.pieces do
				if c.kind == kind then
					table.insert(seasonal, c)
				end
			end
		end
		if #seasonal > 0 then
			section(frame, "Limited · only in " .. tostring(s.season.name), add(), "season", "The collection")
			for _, c in seasonal do
				row(frame, c, add(), "show")
			end
		end
		local gp = s.gemPicks
		if kind == "aura" and gp then
			section(frame, string.format("For Gems · you hold %s", RoundPanel.number(gp.gems or 0)), add())
			for _, g in gp.items or {} do
				if g.kind == "aura" then
					gemRow(frame, g, add(), gp.gems or 0)
				end
			end
		end
		if #pieces == 0 and #forGilt == 0 and #seasonal == 0 then
			note(frame, "New pieces arrive at midnight.", add())
		end
	elseif currentTab == "offers" then
		local offers = s.offers or {}
		if #offers == 0 then
			note(frame, "Nothing on offer just now.", add())
		end
		for _, o in offers do
			offerRow(frame, o, add())
		end
	elseif currentTab == "buyGilt" then
		note(frame, "Gilt for Robux: it goes straight into your purse. Double Gilt doubles every Gilt you earn, for good.", add())
		local any = false
		for _, o in s.offers or {} do
			if o.category == "Gilt" or o.key == "doubleGilt" then
				offerRow(frame, o, add())
				any = true
			end
		end
		if not any then
			note(frame, "Gilt isn't on sale just now. Every attraction and table pays it.", add())
		end
	elseif currentTab == "always" then
		note(frame, "Always in the house: the staples, never out of stock.", add())
		for _, c in s.always or {} do
			row(frame, c, add(), "robux")
		end
	elseif currentTab == "salutes" then
		note(frame, "A moment for the whole house. Everyone sees it and hears who gave it; your name goes on the Tonight board, and a gold star sits on your nameplate for half an hour. It changes no score and gives no Gilt.", add())
		if (s.saluteWaiting or 0) > 0 then
			note(frame, string.format("%d salute%s playing or waiting its turn.", s.saluteWaiting, if s.saluteWaiting == 1 then "" else "s"), add())
		end
		for _, sa in s.salutes or {} do
			local r = Instance.new("Frame")
			r.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
			r.BackgroundTransparency = 0.35
			grows(r, 76)
			r.LayoutOrder = add()
			r.Parent = frame
			local texts = Instance.new("Frame")
			texts.BackgroundTransparency = 1
			texts.Size = UDim2.new(1, -166, 0, 0)
			texts.AutomaticSize = Enum.AutomaticSize.Y
			texts.Parent = r
			Theme.list(texts, 2).HorizontalAlignment = Enum.HorizontalAlignment.Left
			Theme.text(texts, sa.name, 17, "display", { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left })
			Theme.text(texts, sa.line or "", 12, "body", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.smoke, TextWrapped = true })
			-- Always priced. On sale: buy it. In Studio before its product exists: preview it free.
			local label = if sa.ready then robux(sa.price) elseif sa.preview then "Preview" else robux(sa.price)
			local k = Theme.key(r, label, sa.ready or sa.preview, function()
				if sa.ready then
					after(Closet.ask({ op = "salute", id = sa.id }))
				elseif sa.preview then
					after(Closet.ask({ op = "salutePreview", id = sa.id }))
				else
					Toast.show("The Boutique", "This salute goes on sale soon.", 3)
				end
			end, 150)
			k.Name = "Buy"
			k.AnchorPoint = Vector2.new(1, 0.5)
			k.Position = UDim2.new(1, 0, 0.5, 0)
			k.Size = UDim2.fromOffset(150, 36)
			if sa.preview then
				-- The price it will sell at, under the preview key.
				local t = Theme.text(r, robux(sa.price) .. " when on sale", 10, "caps", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 8), Size = UDim2.fromOffset(150, 12) })
				t.TextColor3 = Brand.Colours.lightGold
			end
		end
	elseif currentTab == "today" or currentTab == "week" then
		local cards = if currentTab == "today" then s.today else s.featured
		note(frame, if currentTab == "today" then "Six pieces, changed at midnight." else "Two pieces for the whole week.", add())
		for _, c in cards do
			row(frame, c, add(), "robux")
		end
	elseif currentTab == "season" then
		note(frame, "The " .. s.season.name .. " collection: sold only in its season, back every year.", add())
		for _, c in s.season.pieces do
			row(frame, c, add(), "show")
		end
		buyKey(frame, "The collection", s.season.price, add(), function()
			after(Closet.ask({ op = "season" }))
		end)
	elseif currentTab == "gilt" then
		note(frame, "The house's own pieces, for Gilt. Earn it at the tables, or find purses on the Offers page.", add())
		for _, c in s.gilt do
			row(frame, c, add(), "gilt")
		end
	elseif currentTab == "goldKey" then
		Theme.text(frame, "The Gold Key", 22, "display", { LayoutOrder = add() })
		for _, line in {
			"A gold-edged nameplate",
			"Three Gold Key house looks",
			"The Gold Key chair and table trim",
			"Two more rooms in your Suite: a Dressing Room and a Study",
			"The Terrace cabana, and a drink on the house there each day",
			"+20% on all Gilt",
		} do
			note(frame, line, add())
		end
		note(frame, "Style and comfort only. Nothing here changes a score.", add())
		if s.goldKey.owned then
			-- Owned: said plainly, with what it costs (so it never reads as "can't be bought").
			local priceLine = if type(s.goldKey.price) == "number" then " · " .. robux(s.goldKey.price) else ""
			Theme.text(frame, "You hold the Gold Key" .. priceLine, 14, "caps", { LayoutOrder = add(), TextColor3 = Brand.Colours.lightGold })
			note(frame, "Bought once, kept for good. Give one to a friend below.", add())
			if s.goldKey.studio then
				-- Testing in Studio: hand the test Key back to try the purchase again.
				local k = Theme.key(frame, "Studio: hand back the test Key", false, function()
					after(Closet.ask({ op = "studioReset" }))
				end, 320)
				k.LayoutOrder = add()
			end
		else
			buyKey(frame, "The Gold Key", s.goldKey.price, add(), function()
				after(Closet.ask({ op = "goldKey" }))
			end)
		end
		-- The Gold Key makes a fine gift.
		if s.goldKey.giftable and #s.guests > 0 then
			note(frame, "Give the Gold Key to a guest in the house:", add())
			for _, g in s.guests do
				buyKey(frame, g.name, s.goldKey.giftPrice, add(), function()
					after(Closet.ask({ op = "goldKeyGift", userId = g.userId }))
				end, false)
			end
		end
	elseif currentTab == "ledger" then
		local v = s.ledger.view
		-- (Build 124) The term in words ("Autumn 2026"), never its id ("2026-autumn").
		local termWords = tostring(v.term or "")
		local ty, ts = string.match(termWords, "^(%d+)%-(%a+)$")
		if ty and ts then
			termWords = string.upper(string.sub(ts, 1, 1)) .. string.sub(ts, 2) .. " " .. ty
		end
		Theme.text(frame, "The Ledger · " .. termWords, 22, "display", { LayoutOrder = add() })
		note(frame, string.format("Page %d of %d", v.page, v.pages), add())
		note(frame, "Fifty pages a Term, turned by playing anything, anywhere in the house. Every guest has the free row.", add())
		if v.leather then
			Theme.text(frame, "Bound in leather this Term", 14, "caps", { LayoutOrder = add() })
		else
			note(frame, "The Leather-Bound edition adds a second row: two cosmetics a page, and the Term's signature look on the last. Buying it late unlocks every page you've reached.", add())
			buyKey(frame, "Bind it in leather", s.ledger.price, add(), function()
				after(Closet.ask({ op = "ledgerLeather" }))
			end)
		end
	elseif currentTab == "introduction" and s.introduction then
		note(frame, "A small welcome set, offered once, only in your first week.", add())
		for _, c in s.introduction.items do
			row(frame, c, add(), "show")
		end
		buyKey(frame, "The Introduction", s.introduction.price, add(), function()
			after(Closet.ask({ op = "introduction" }))
		end)
	end
	local credits = 0
	for _, n in s.credits or {} do
		credits += n
	end
	if credits > 0 then
		note(frame, string.format("You have %d Boutique credit%s: choosing a piece at its price or below uses one.", credits, if credits == 1 then "" else "s"), add())
	end
	if keep then
		frame.CanvasPosition = keep
		-- (Again once the new rows have their heights: the canvas grows to hold them.)
		task.defer(function()
			if frame.Parent and frame:GetAttribute("Tab") == currentTab then
				frame.CanvasPosition = keep
			end
		end)
	end
end

BoutiquePanel.render = render

-- (Build 117) The purse changed (or anything else the server keeps): the balance follows at once,
-- but the shelves are asked again only once things settle (a second's quiet), never while a
-- confirmation or a closer look is open over them, and drawn again only if what they show changed.
local asking = false
local again = false
-- (Build 136) And not while the pointer is over the shelves: a row redrawn under it moved what the
-- guest was about to press.
local hovering = false
local function pointerDown(): boolean
	if hovering then
		return true
	end
	local ok, down = pcall(function()
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or #UserInputService:GetMouseButtonsPressed() > 0
	end)
	return ok and down == true
end
local function refresh()
	local b = balance
	if b then
		b.Text = string.format("%s Gilt", RoundPanel.number(Closet.gilt))
	end
	if asking then
		again = true
		return
	end
	asking = true
	task.spawn(function()
		task.wait(1)
		while Root.isOpen("BoutiqueConfirm") or Root.isOpen("BoutiqueCloser") or Root.isOpen("GiftPicker") do
			task.wait(0.5)
		end
		again = false
		local s = Closet.ask({ op = "shelves" })
		asking = false
		if type(s) == "table" and s.today and list then
			shelves = s
			if signature(s) ~= drawn then
				-- (Never while a button or a finger is down: a click that began on a key must
				-- end on the same key, not on one drawn since.)
				local waited = 0
				while pointerDown() and waited < 8 and list do
					task.wait(0.15)
					waited += 0.15
				end
				if list then
					render()
				end
			end
		end
		if again then
			again = false
			BoutiquePanel.refresh()
		end
	end)
end

BoutiquePanel.refresh = refresh

function BoutiquePanel.open(tab: string?, forGuest: { userId: number, name: string }?)
	if Root.isOpen(NAME) then
		return
	end
	-- (Build 96: it opens on the Featured page; opening it marks today's shelves as seen.)
	currentTab = tab or (if forGuest then "today" else "featured")
	if not forGuest then
		task.spawn(Closet.ask, { op = "seen" })
	end
	giftFor = forGuest
	local size = Root.size()
	local w = Root.panelWidth(620)
	local h = math.min(640, size.Y - 40)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The Boutique", 26, "display", { LayoutOrder = 1 })
	Theme.text(content, if forGuest then "Choosing a gift for " .. forGuest.name .. ". They'll hear it's from you." else "Every price shown before you buy. Robux prices are Roblox's own.", 12, "body", { LayoutOrder = 2, TextColor3 = if forGuest then Brand.Colours.lightGold else Brand.Colours.dim })

	local specs = {
		{ "featured", "Featured" },
		{ "outfits", "Outfits" },
		{ "auras", "Auras" },
		{ "trails", "Trails" },
		{ "market", "Brainrots" },
		{ "boosters", "Boosters" },
		{ "today", "Today" },
		{ "buyGilt", "Buy Gilt" },
		{ "offers", "Offers" },
		{ "season", "In season" },
		{ "gilt", "For Gilt" },
		{ "goldKey", "The Gold Key" },
		{ "ledger", "The Ledger" },
		{ "salutes", "Salutes" },
		{ "introduction", "The Introduction" },
	}
	local bar = Theme.tabs(content, specs, currentTab, function(id: string)
		currentTab = id
		render()
	end, 3)
	bar.show("introduction", false)
	tabBar = bar

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Shelves"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 4
	scroll.Size = UDim2.new(1, 0, 1, -(26 + 18 + 46 + 44 + 50))
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Brand.Colours.gold
	scroll.Parent = content
	local inner = Theme.list(scroll, 6)
	inner.VerticalAlignment = Enum.VerticalAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = scroll
	list = scroll
	hovering = false
	scroll.MouseEnter:Connect(function()
		hovering = true
	end)
	scroll.MouseLeave:Connect(function()
		hovering = false
	end)
	Theme.text(scroll, "One moment...", 14, "body", { LayoutOrder = 1, TextColor3 = Brand.Colours.dim })

	local footer = Instance.new("Frame")
	footer.BackgroundTransparency = 1
	footer.Size = UDim2.new(1, 0, 0, 44)
	footer.LayoutOrder = 5
	footer.Parent = content
	Theme.list(footer, 12, true)
	balance = Theme.text(footer, "", 14, "caps", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(200, 40),
		LayoutOrder = 1,
	})
	Theme.key(footer, "Close", true, function()
		Root.close(NAME)
	end, 180).LayoutOrder = 2

	local conn = Closet.Changed:Connect(refresh)
	Root.open(NAME, group, function()
		conn:Disconnect()
		list = nil
		hovering = false
		drawn = nil
		balance = nil
		giftFor = nil
		tabBar = nil
	end)
	task.spawn(function()
		local s = Closet.ask({ op = "shelves" })
		if type(s) == "table" and s.today then
			shelves = s
			local b = tabBar
			if b then
				b.show("introduction", s.introduction ~= nil)
				b.show("offers", #(s.offers or {}) > 0)
				if currentTab == "offers" and #(s.offers or {}) == 0 then
					currentTab = "featured"
				end
			end
			render()
		end
	end)
end

return BoutiquePanel
