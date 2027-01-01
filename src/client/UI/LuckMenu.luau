--!strict
-- How big a pet can come out, and how likely that is: the page of all the sizes, for anybody to read, and the Luck
-- Boosters. A booster is paid for and what it does is up to chance, so what every size's chance is without one and
-- with each is in front of whoever's thinking of buying one, or using one. All of it's worked out by Shared/Luck, which is
-- what the server rolls with: nothing here is typed in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Luck = require(ReplicatedStorage.Shared.Luck)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Products = require(ReplicatedStorage.Shared.Products)
local Short = require(ReplicatedStorage.Shared.Short)
local Buy = require(script.Parent.Buy)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local Panel = require(script.Parent.Panel)

local LuckMenu = {}

-- Set by UI/Menus: asks the server for something, draws the page again, and what something costs in Robux.
LuckMenu.ask = function(_what: string, _about: any) end
LuckMenu.again = function() end
LuckMenu.cost = function(_item: Products.Item): string
	return "Buy"
end

local SIZES = Luck.SIZES
local AGAIN = 0.45 -- seconds before "Sure?" can be pressed: two quick taps aren't a yes
local GREEN = Color3.fromRGB(140, 240, 120)

local kind = "" -- the kind of cocoon the odds are for
local nest: number? = nil -- the one in their base they're standing at
local sure: string?, sureAt = nil, 0 -- the booster they've pressed once

-- The name of a size on its own colour. It's as wide as its name.
function LuckMenu.chip(parent: Instance, size: string, high: number, at: UDim2?): Frame
	local text = math.max(12, math.floor(high * 0.72))
	local f = Look.box(parent, "Big", UDim2.fromOffset(math.ceil(Look.wide(size, text, true)) + 12, high), at, Config.Sizes[size].colour)
	f.ZIndex = 3
	Look.round(f, math.min(8, high // 3))
	Look.edge(f, Look.INK, 2)
	local t = Look.text(f, "Text", text, true, Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = size
	return f
end

local function put(parent: Instance, name: string, text: string, size: number, x: number, y: number, w: number, h: number, colour: Color3?, show: boolean?): TextLabel
	local t = Look.text(parent, name, size, show ~= false, colour or Look.WHITE)
	t.Text = text
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	return t
end
local function strip(w: Panel.Window, y: number, high: number): Frame
	local f = Look.box(w.body, "Foot", UDim2.fromOffset(w.wide, high), UDim2.fromOffset(0, y), Look.WHITE)
	Look.round(f, 12)
	Look.shade(f, Look.NIGHT, Look.NIGHTEST)
	return f
end

-- (The kind that's open: one of theirs, or the finest they've found anything of.)
local function settle(save: any)
	if Config.Rarities[kind] then
		return
	end
	kind = Economy.RARITIES[1]
	for _, rarity in Economy.RARITIES do
		kind = if Economy.set(save.found, rarity) > 0 then rarity else kind
	end
end

---------------------------------------------------------------------------------------------------
-- The sizes, for anybody
---------------------------------------------------------------------------------------------------
function LuckMenu.sizes(w: Panel.Window, save: any)
	settle(save)
	if not table.find(Economy.RARITIES, kind) then
		kind = "Common" -- (a season's own isn't along the top)
	end
	local small = w.small
	local gap = if small then 5 else 8
	local order = Economy.RARITIES
	local cw, top = (w.wide - gap * (#order - 1)) / #order, if small then 50 else 86
	local called = math.min(if small then 13 else 17, math.floor((cw - 6) / (9 * 0.56)))
	for k, rarity in order do
		local colour, on = Look.rarity(rarity), rarity == kind
		local b = Instance.new("TextButton")
		b.Name = rarity
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Look.WHITE
		b.Size = UDim2.fromOffset(cw, top)
		b.Position = UDim2.fromOffset((k - 1) * (cw + gap), 0)
		b.Parent = w.body
		Look.round(b, 12)
		Look.shade(b, Look.ends(colour, if on then -0.25 else -0.6, if on then -0.55 else -0.82))
		Look.edge(b, if on then Look.WHITE else colour, if on then 3 else 1.5)
		local size = if small then 32 else 54
		local egg = Look.box(b, "EggBox", UDim2.fromOffset(size, size), UDim2.new(0.5, -size / 2, 0, if small then 0 else 3))
		Hud.eggIcon(egg, rarity)
		put(b, "Name", rarity, called, 0, if small then 32 else 59, cw, called + 4)
		b.Activated:Connect(function()
			Look.sound("click")
			kind = rarity
			LuckMenu.again()
		end)
	end
	-- A card for each, the same pet on every one of them, as big as it'd be beside the others.
	local foot = if small then 38 else 56
	local y, high = top + gap * 2, w.high - top - foot - gap * 3
	local each = (w.wide - gap * (#SIZES - 1)) / #SIZES
	local odds = Luck.odds(kind)
	local inside = Economy.odds(kind)[1].id
	local most = Config.Sizes[SIZES[#SIZES]].scale
	for k, name in SIZES do
		local s = Config.Sizes[name]
		local f = Look.box(w.body, name, UDim2.fromOffset(each, high), UDim2.fromOffset((k - 1) * (each + gap), y), Look.WHITE)
		Look.round(f, 14)
		Look.shade(f, Look.ends(s.colour, -0.5, -0.82))
		Look.edge(f, s.colour, 2.5)
		local chip = LuckMenu.chip(f, name, if small then 19 else 28, UDim2.new(0.5, 0, 0, if small then 5 else 9))
		chip.AnchorPoint = Vector2.new(0.5, 0)
		local head, text = if small then 27 else 44, if small then 60 else 94
		local room = math.min(each - 6, high - head - text)
		local art = room * s.scale / most
		local box = Look.box(f, "Art", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, head + room))
		box.AnchorPoint = Vector2.new(0.5, 1)
		Hud.pet(box, inside, save.found[inside] == nil)
		local at = high - text
		put(f, "Worth", "x" .. s.worth .. " money", if small then 14 else 19, 0, at, each, if small then 18 else 26, GREEN)
		put(f, "Odds", Luck.percent(odds[name]), if small then 17 else 26, 0, at + (if small then 18 else 27), each, if small then 21 else 32, Palette.Yellow)
		-- (So lucky a kind that its pets are never as small as this; or this is what most of them are.)
		local often = if odds[name] <= 0 then "Always bigger!" elseif odds[name] > 0.5 then "Most of them" else "1 in " .. Short.count(1 / odds[name])
		put(f, "OneIn", often, if small then 13 else 17, 0, at + (if small then 39 else 60), each, if small then 17 else 24, Look.WHITE, false)
	end
	local f = strip(w, w.high - foot, foot)
	local about = Config.Luck.gates[kind] or Config.Luck.other
	local t = put(f, "Line", string.format("How a %s cocoon's chances work: it flies through %d to %d luck gates. Each gate makes every size %d times as likely.", kind, about.sure, Config.Luck.most, Config.Luck.each), if small then 13 else 18, 10, 0, w.wide - 20, foot, Look.LILAC, false)
	t.TextWrapped = true
end

---------------------------------------------------------------------------------------------------
-- The boosters
---------------------------------------------------------------------------------------------------
-- The ones there are for somebody: on sale, or theirs already. (Whether Roblox allows them there at all is asked first:
-- Menus.rush.)
function LuckMenu.list(save: any): { Products.Item }
	local out = {}
	for _, item in Products.boosters do
		if item.product > 0 or (save.luck[item.id] or 0) > 0 then
			table.insert(out, item)
		end
	end
	return out
end
-- The strongest they have, if any.
function LuckMenu.best(save: any): Products.Item?
	local best: Products.Item? = nil
	for _, item in Products.boosters do
		best = if (save.luck[item.id] or 0) > 0 then item else best
	end
	return best
end
function LuckMenu.times(item: Products.Item): string
	return "x" .. Short.exact(item.times or 1)
end

-- At the cocoon in this nest; nil: in the shop, where the odds can be looked at for any kind.
function LuckMenu.at(n: number?)
	nest, sure = n, nil
	if n then
		kind = ""
	end
end
-- What's on the page, for telling whether it has changed.
function LuckMenu.key(save: any): string
	local bits = { kind, tostring(nest), sure or "" }
	for _, item in Products.boosters do
		table.insert(bits, item.id .. (save.luck[item.id] or 0) .. LuckMenu.cost(item))
	end
	for _, h in save.hatching do
		table.insert(bits, if h.nest == nest then h.rarity else "")
	end
	return table.concat(bits, " ")
end

function LuckMenu.boosters(w: Panel.Window, save: any)
	local here: string? = nil
	for _, h in save.hatching do
		if h.nest == nest and h.opens <= Workspace:GetServerTimeNow() then
			here = h.rarity
		end
	end
	if here then
		kind = here
	end
	settle(save)
	local small = w.small
	local list = LuckMenu.list(save)
	local gap = if small then 5 else 9
	local foot, press = if small then 36 else 52, if small then 46 else 58
	local head = if small then 46 else 72
	local first = if small then 168 else 240
	local cw = (w.wide - first - gap * (#list + 1)) / (#list + 1)
	local y = head + gap
	local high = (w.high - y - press - foot - gap * 2) / (#SIZES + 1)
	local colour = Look.rarity(kind)

	-- Whose odds they are.
	local who = Look.box(w.body, "Kind", UDim2.fromOffset(first, head), nil, Look.WHITE)
	Look.round(who, 12)
	Look.shade(who, Look.ends(colour, -0.3, -0.65))
	Look.edge(who, colour, 2)
	if here then
		local size = head + (if small then 4 else 2)
		Hud.eggIcon(Look.box(who, "EggBox", UDim2.fromOffset(size, size), UDim2.fromOffset(2, -4)), kind)
		put(who, "Yours", "Your cocoon:", if small then 13 else 18, size + 4, if small then 5 else 11, first - size - 8, if small then 17 else 24, Look.WHITE, false).TextXAlignment = Enum.TextXAlignment.Left
		put(who, "Name", kind, if small then 18 else 26, size + 4, if small then 20 else 33, first - size - 8, if small then 23 else 32).TextXAlignment = Enum.TextXAlignment.Left
	else
		put(who, "Yours", "Chances:", if small then 12 else 16, 46, if small then 4 else 12, first - 92, if small then 16 else 22, Look.WHITE, false)
		put(who, "Name", kind, if small then 16 else 26, 46, if small then 19 else 33, first - 92, if small then 22 else 32)
		for k, step in { -1, 1 } do
			local b = Look.button(who, if step < 0 then "Before" else "After", UDim2.fromOffset(44, head), Palette.Blue, if step < 0 then "<" else ">", 20, function()
				local at = table.find(Economy.RARITIES, kind) or 1
				kind = Economy.RARITIES[(at - 1 + step) % #Economy.RARITIES + 1]
				LuckMenu.again()
			end)
			b.Position = UDim2.fromOffset(if k == 1 then 0 else first - 44, 0)
		end
	end

	-- A row for every size, the biggest first, and then the usual.
	for n = 1, #SIZES + 1 do
		local name = SIZES[#SIZES + 1 - n]
		local row = Look.box(w.body, "Row" .. (name or "None"), UDim2.fromOffset(w.wide, high - 2), UDim2.fromOffset(0, y + (n - 1) * high), Look.INK, if n % 2 == 1 then 0.5 else 0.72)
		Look.round(row, 8)
		if name then
			local tall = math.min(high - 5, if small then 20 else 28)
			local chip = LuckMenu.chip(row, name, tall, UDim2.new(0, 8, 0.5, 0))
			chip.AnchorPoint = Vector2.new(0, 0.5)
			put(row, "Worth", "x" .. Config.Sizes[name].worth .. " money", if small then 12 else 16, first - (if small then 70 else 96), 0, if small then 66 else 92, high - 2, GREEN, false).TextXAlignment = Enum.TextXAlignment.Right
		else
			put(row, "Usual", "The usual size", if small then 13 else 18, 10, 0, first - 12, high - 2, Look.LILAC).TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	local function column(k: number, item: Products.Item?)
		local x = first + gap + (k - 1) * (cw + gap)
		local have = if item then save.luck[item.id] or 0 else 0
		local f = Look.box(w.body, if item then item.id else "Plain", UDim2.fromOffset(cw, w.high - foot - gap), UDim2.fromOffset(x, 0), if item then Palette.Violet else Look.LILAC, if item then 0.72 else 0.9)
		Look.round(f, 12)
		Look.edge(f, if item then (if have > 0 then Palette.Lime else Buy.GOLD) else Look.LILAC, if item then 2.5 else 1.5)
		put(f, "Times", if item then LuckMenu.times(item) else "No booster", if small then 16 else (if item then 25 else 22), 0, if small then 4 else 11, cw, if small then 20 else 29, if item then Palette.Yellow else Look.WHITE)
		put(f, "Have", if item then (if have > 0 then "You have " .. have else "Luck Booster") else "As it comes", if small then 13 else 17, 0, if small then 24 else 41, cw, if small then 17 else 24, if have > 0 then GREEN else Look.LILAC)
		local odds = Luck.odds(kind, if item then item.times else nil)
		-- (The likeliest stands out.)
		local top = "None"
		for name, chance in odds do
			top = if chance > odds[top] then name else top
		end
		for n = 1, #SIZES + 1 do
			local name = SIZES[#SIZES + 1 - n] or "None"
			put(f, name, Luck.percent(odds[name]), if small then 15 else 21, 0, y + (n - 1) * high, cw, high - 2, if name == top then Palette.Yellow elseif odds[name] <= 0 then Look.SOFT else Look.WHITE)
		end
		local size, at = UDim2.fromOffset(cw - 8, press - 2), UDim2.new(0, 4, 1, -press - 2)
		local big = if small then 17 else 24
		local b: TextButton? = nil
		if not item then
			if here then
				b = Look.button(f, "Open", size, Palette.Blue, "Open it", big, function()
					LuckMenu.ask("open", nest)
					Panel.close(true)
				end)
			end
		elseif here and have > 0 then
			local asked = sure == item.id
			b = Look.button(f, "Use", size, if asked then Palette.Gold else Palette.Lime, if asked then "Sure?" else "Use it", big, function()
				local now = Workspace:GetServerTimeNow()
				if sure ~= item.id then
					Look.sound("click")
					sure, sureAt = item.id, now
					LuckMenu.again()
				elseif now - sureAt >= AGAIN then
					sure = nil
					LuckMenu.ask("luck", { id = item.id, nest = nest })
					Panel.close(true)
				end
			end)
		elseif item.product > 0 and have < Config.Luck.hold then
			b = Buy.button(f, "Get" .. item.id, size, LuckMenu.cost(item), if small then 21 else 29, function()
				LuckMenu.ask("buy", item.id)
			end, k)
		elseif item.product > 0 then
			b = Look.button(f, "Nothing", size, Palette.StoneDark, "Bag's full", big, function()
				Look.sound("nope")
			end)
		end
		if b then
			b.Position = at
		end
	end
	column(1, nil)
	for k, item in list do
		column(k + 1, item)
	end

	-- What it does and what it doesn't; or, once they've pressed one, what's about to happen.
	local f = strip(w, w.high - foot, foot)
	local line, tone = "One booster is used up on one cocoon. It only changes how big the pet is, not which pet you get.", Look.LILAC
	if here and sure then
		local item = Products.byId[sure]
		local least = Luck.least(kind, item.times)
		local certain = if least then "It's sure to be " .. least .. (if least == SIZES[#SIZES] then ". " else " or bigger. ") else ""
		line = "Open your " .. kind .. " cocoon with " .. LuckMenu.times(item) .. " luck? " .. certain .. "The booster gets used up."
		tone = Palette.Yellow
	elseif not here then
		line ..= " Use it at a cocoon that's ready to open."
	end
	local t = put(f, "Line", line, if small then 12.5 else 17, 10, 0, w.wide - 20, foot, tone, false)
	t.TextWrapped = true
end

return LuckMenu
