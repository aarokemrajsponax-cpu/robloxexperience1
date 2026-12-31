--!strict
-- What the gate shows when it's asked: whether it's open and for how long, what it costs, who she is,
-- what beating her is worth with every chance given plainly, and her treasury, where moondust buys
-- the rare things for sure.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Eastern = require(ReplicatedStorage.Shared.Eastern)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Monarch = require(ReplicatedStorage.Shared.Models.Monarch)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Short = require(ReplicatedStorage.Shared.Short)
local BossHud = require(script.Parent.BossHud)
local BossWords = require(script.Parent.BossWords)
local Look = require(script.Parent.Look)
local Panel = require(script.Parent.Panel)
local Toasts = require(script.Parent.Toasts)

local GateMenu = {}

local E = Config.Vespera
local rgb = Color3.fromRGB
local DARK, DARKER = rgb(74, 52, 128), rgb(34, 24, 66)
local GOLD, TEAL, LILAC = rgb(255, 212, 120), rgb(126, 234, 232), rgb(206, 186, 255)

GateMenu.ask = function(_what: string, _about: any) end

local live: { state: TextLabel, left: TextLabel }? = nil

local function box(parent: Instance, name: string, x: number, y: number, w: number, h: number, edge: Color3?): Frame
	local f = Look.box(parent, name, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Look.WHITE)
	Look.round(f, 14)
	Look.shade(f, DARK, DARKER)
	Look.edge(f, edge or rgb(126, 92, 200), 2.5)
	return f
end
local function put(parent: Instance, name: string, text: string, size: number, x: number, y: number, w: number, h: number, colour: Color3?, show: boolean?): TextLabel
	local t = Look.text(parent, name, size, show ~= false, colour or Look.WHITE)
	t.Text = text
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	return t
end

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
end
local hour = Eastern.clock(E.opens) .. " ET"

-- The chance, in a hundred, that one of her cocoons has the Monarch Butterfly in it.
local function butterfly(): number
	for _, o in Economy.odds(E.reward.cocoon) do
		if o.id == "monarch" then
			return math.floor(o.chance * 1000 + 0.5) / 10
		end
	end
	return 0
end

-- How things stand: may they go in, and if not, why.
function GateMenu.standing(state: Instance, save: any): (boolean, string)
	local stage, count = state:GetAttribute("Stage"), state:GetAttribute("Count")
	local cost = E.cost
	if state:GetAttribute("Open") ~= true then
		return false, "Sealed until " .. hour
	elseif type(count) == "number" and count >= E.most then
		return false, "This battle is full"
	elseif stage == "Won" or stage == "Lost" or (stage == "Fight" and ((state:GetAttribute("Phase") :: any) or 0) > E.late) then
		return false, "A battle is on. Wait for the next!"
	elseif save.money < cost then
		return false, "You need " .. Short.money(math.ceil(cost - save.money)) .. " more"
	end
	return true, (if stage == "Gather" then "Join the group  " elseif stage == "Fight" then "Join the battle  " else "Enter  ") .. Short.money(cost)
end

local function battle(w: Panel.Window, save: any, state: Instance)
	local small, gap = w.small, if w.small then 6 else 12
	local side = if small then 168 else 268
	-- Who she is.
	local her = box(w.body, "Her", 0, 0, side, w.high)
	local picture = Look.box(her, "Portrait", UDim2.new(1, 0, 1, if small then -44 else -128))
	Look.model(picture, "Vespera", function(world)
		Monarch.build(world)
	end, Vector3.new(4.5, 9.5, -25), Vector3.new(0, 6.7, 0), 40)
	local y = w.high - (if small then 46 else 132)
	Look.outline(put(her, "Name", "Vespera", if small then 20 else 32, 0, y, side, if small then 24 else 36, LILAC), 2.5)
	put(her, "Also", "The Hollow Monarch", if small then 13 else 16, 0, y + (if small then 24 else 34), side, if small then 16 else 20, Look.SOFT, false)
	if not small then
		for k, p in BossWords.PHASES do
			put(her, "Phase" .. k, k .. "  " .. p.name, 15, 0, y + 54 + (k - 1) * 21, side, 20, if k == 3 then GOLD else Look.WHITE, false)
		end
	end

	-- Open or not, and until when.
	local x, wide = side + gap, w.wide - side - gap
	local sh = if small then 44 else 78
	local status = box(w.body, "Status", x, 0, wide, sh, TEAL)
	local open = state:GetAttribute("Open") == true
	local s, left = nil :: any, nil :: any
	if small then
		s = put(status, "State", "", 19, 12, 0, wide * 0.45, sh)
		left = put(status, "Left", "", 18, wide * 0.4 - 12, 0, wide * 0.6, sh, GOLD)
		s.TextXAlignment, left.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	else
		s = put(status, "State", "", 27, 0, 7, wide, 34)
		left = put(status, "Left", "", 23, 0, 41, wide, 28, GOLD)
	end
	s.TextColor3 = if open then TEAL else LILAC
	Look.outline(s, 2)
	Look.outline(left, 2)
	live = { state = s, left = left }

	-- What it takes.
	local fy, fh = sh + gap, if small then 30 else 56
	local fw = (wide - gap * 2) / 3
	for k, f in { { "Entry", Short.money(E.cost) }, { "Players", "1 to " .. E.most }, { "Opens daily", hour } } do
		local b = box(w.body, "Fact" .. k, x + (k - 1) * (fw + gap), fy, fw, fh)
		if small then
			local a = put(b, "What", f[1], 13, 10, 0, fw - 20, fh, Look.SOFT, false)
			a.TextXAlignment = Enum.TextXAlignment.Left
			local v = put(b, "Much", f[2], 15, 10, 0, fw - 20, fh)
			v.TextXAlignment = Enum.TextXAlignment.Right
		else
			put(b, "What", f[1], 14, 0, 6, fw, 18, Look.SOFT, false)
			put(b, "Much", f[2], 21, 0, 24, fw, 26)
		end
	end

	-- What it's worth.
	local ry = fy + fh + (if small then 4 else 8)
	local mine = save.vespera
	local taken = mine.day ~= 0 and mine.day == state:GetAttribute("Day")
	local lh = if small then 17 else 26
	local line = put(w.body, "Worth", if taken then "Today's big reward is yours. Winning again still pays a little." else "Your first win each day:", if small then 13 else 18, x, ry, wide, lh)
	line.TextXAlignment = Enum.TextXAlignment.Left
	local bh = if small then 48 else 56
	local ty = ry + lh + (if small then 1 else 4)
	local th = w.high - bh - gap - ty
	local tg = if small then 6 else 9
	local tw = (wide - tg * 4) / 5
	local gifts = {
		{ what = E.reward.cocoon, name = E.reward.cocoon .. " cocoon", chance = "Always", sure = true },
		{ what = "Dust", name = E.reward.dust .. " moondust", chance = "Always", sure = true },
		{ what = "monarch", name = Pets.byId.monarch.name, chance = butterfly() .. "% per cocoon", sure = false },
		{ what = "MonarchWings", name = Config.Styles.MonarchWings.name, chance = E.bonus.MonarchWings .. "%", sure = false },
		{ what = "VesperaCrown", name = Config.Styles.VesperaCrown.name, chance = E.bonus.VesperaCrown .. "%", sure = false },
	}
	for k, g in gifts do
		local b = box(w.body, "Gift" .. k, x + (k - 1) * (tw + tg), ty, tw, th, if g.sure then TEAL else GOLD)
		local ph = th - (if small then 32 else 50)
		local p = Look.box(b, "Picture", UDim2.fromOffset(math.min(tw, ph), ph), UDim2.new(0.5, 0, 0, if small then 1 else 4))
		p.AnchorPoint = Vector2.new(0.5, 0)
		BossHud.picture(p, g.what)
		local size = math.min(if small then 13 else 16, math.floor((tw - 8) / (#g.name * 0.55)))
		put(b, "Name", g.name, math.max(size, 13), 0, th - (if small then 33 else 47), tw, if small then 17 else 22)
		put(b, "Chance", g.chance, if small then 13 else 14, 0, th - (if small then 17 else 26), tw, if small then 14 else 20, if g.sure then TEAL else GOLD, false)
	end

	local may, word = GateMenu.standing(state, save)
	local enter = Look.button(w.body, "Enter", UDim2.fromOffset(wide, bh), if may then Palette.Lime else Palette.SlateLight, word, if small then 19 else 25, function()
		if GateMenu.standing(state, save) then
			Panel.close()
			GateMenu.ask("vespera", "enter")
		else
			Look.sound("nope")
		end
	end)
	enter.Position = UDim2.fromOffset(x, w.high - bh)
end

local function treasury(w: Panel.Window, save: any)
	local small, gap = w.small, if w.small then 8 else 14
	local dust = save.vespera.dust
	local top = if small then 48 else 78
	local head = box(w.body, "Head", 0, 0, w.wide, top, TEAL)
	local p = Look.box(head, "Picture", UDim2.fromOffset(top, top), UDim2.fromOffset(6, 0))
	BossHud.picture(p, "Dust")
	local a = put(head, "Have", "You have " .. Short.count(dust) .. " moondust", if small then 18 else 27, top + 14, if small then 4 else 10, w.wide - top - 30, if small then 22 else 32)
	Look.outline(a, 2)
	local b = put(head, "How", "Beat Vespera: " .. E.reward.dust .. " for your first win each day, " .. E.again.dust .. " for each win after it.", if small then 13 else 17, top + 14, if small then 26 else 43, w.wide - top - 30, if small then 17 else 24, LILAC, false)
	a.TextXAlignment, b.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	local cw, ch = (w.wide - gap * 2) / 3, w.high - top - gap
	local DOES = { MonarchWings = "Her wings, on your back", VesperaCrown = "Her crown, on your head", monarch = string.format("On show, all your pets earn %d%% more", E.lift * 100) }
	for k, item in E.treasury do
		local id = item.style or item.pet or ""
		local own = item.style ~= nil and save.styles[item.style]
		local f = box(w.body, "Item" .. k, (k - 1) * (cw + gap), top + gap, cw, ch, GOLD)
		local bh = if small then 44 else 52
		local ph = ch - bh - (if small then 50 else 84)
		local picture = Look.box(f, "Picture", UDim2.fromOffset(math.min(cw, ph * 1.1), ph), UDim2.new(0.5, 0, 0, 4))
		picture.AnchorPoint = Vector2.new(0.5, 0)
		BossHud.picture(picture, id)
		Look.outline(put(f, "Name", if item.style then Config.Styles[id].name else Pets.byId[id].name, if small then 16 else 23, 0, ph + 4, cw, if small then 20 else 30), 2)
		put(f, "Does", DOES[id] or "", if small then 13 else 15, 0, ph + (if small then 24 else 34), cw, if small then 16 else 20, LILAC, false)
		local enough = dust >= item.dust
		local buy = Look.button(f, "Buy", UDim2.fromOffset(cw - 20, bh), if own then Palette.SlateLight elseif enough then Palette.Lime else Palette.Slate, if own then "Yours" else item.dust .. " moondust", if small then 16 else 20, function()
			if own or not enough then
				Look.sound("nope")
				Toasts.show(if own then "That's yours already!" else "You need " .. item.dust - dust .. " more moondust. Beat Vespera to get it!", Palette.Red)
			else
				GateMenu.ask("vespera", { buy = k })
			end
		end)
		buy.Position = UDim2.fromOffset(10, ch - bh - (if small then 6 else 10))
	end
end

function GateMenu.draw(w: Panel.Window, tab: string, save: any, state: Instance)
	live = nil
	if tab == "Dust" then
		treasury(w, save)
	else
		battle(w, save, state)
	end
end

-- What it's drawn from. (Not the clock: that's kept by GateMenu.tick.)
function GateMenu.of(tab: string, save: any, state: Instance): string
	local may, word = GateMenu.standing(state, save)
	local bits = { tab, tostring(may), word, tostring(state:GetAttribute("Open")), save.vespera.dust, tostring(save.vespera.day == state:GetAttribute("Day")) } :: { any }
	for _, item in E.treasury do
		table.insert(bits, tostring(item.style ~= nil and save.styles[item.style]))
	end
	return table.concat(bits, " ")
end

function GateMenu.tick(state: Instance, serverNow: number)
	local l = live
	if not l or not l.state.Parent then
		return
	end
	local open = state:GetAttribute("Open") == true
	local at = if open then state:GetAttribute("Closes") else state:GetAttribute("Opens")
	local stage = state:GetAttribute("Stage")
	local left = if type(at) == "number" then at - serverNow else 0
	l.state.Text = if not open then "The gate is sealed" elseif stage == "Gather" then "A group is gathering!" elseif stage == "Fight" then "A battle is on" else "The gate is open!"
	l.left.Text = (if open then "Closes in " else "Opens in ") .. clock(left)
end

return GateMenu
