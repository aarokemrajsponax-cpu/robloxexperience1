--!strict
-- While Roblox's own menu is open (which is how anybody leaves): the one thing worth knowing on the way
-- out, in the strip along the top, which is all of the screen that menu leaves free. Their pets go on
-- earning while they're away: the best of them is there with coins coming down round it, and so is what
-- there really will be to come back to. (The one rainbow in the game, and a soft one.)

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Look = require(script.Parent.Look)
local Menus = require(script.Parent.Menus)

local Goodbye = {}
Goodbye.calm = false -- (nothing moves)
Goodbye.save = nil :: any -- what the server last said is theirs (Controllers/Home)
Goodbye.WORDS = "YOU EARN MONEY FROM PETS OFFLINE!!!"

local IN = 0.4 -- seconds to arrive
local COUNT = 0.7 -- and for the money to count up
local COINS = { -0.4, 0.44, -0.22, 0.27 } -- where each comes down, from the middle of the pet: the last two behind it
local DROP = 2.8 -- seconds from one of a coin's drops to the next
local MONEY = "#FFE066"
local DARK = Color3.fromRGB(38, 28, 84)

local gui: ScreenGui? = nil
local plate: Frame, sway: UIScale, stand: Frame
local words: TextLabel, colours: UIGradient, stroke: UIStroke
local more: TextLabel, moreStroke: UIStroke
local coins: { Frame } = {}
local laid, up = "", 0
local pet = "" -- whose picture's up
type Due = { money: number, cocoons: number, id: string?, finish: string? }
local due: Due = { money = 0, cocoons = 0 }

local STEPS = 10
local function rainbow(shift: number): ColorSequence
	local keys = {}
	for k = 0, STEPS do
		table.insert(keys, ColorSequenceKeypoint.new(k / STEPS, Color3.fromHSV((k / STEPS * 0.92 - shift) % 1, 0.46, 1)))
	end
	return ColorSequence.new(keys)
end

function Goodbye.mount(parent: Instance)
	if gui then
		gui:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Goodbye"
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 60
	-- (Laid out in the part of the top strip that Roblox's own buttons leave free, whatever the screen.)
	g.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	g.Enabled = false
	plate = Look.box(g, "Plate", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Look.WHITE)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(plate, 16)
	Look.shade(plate, Look.NIGHT, DARK)
	Look.edge(plate, Look.GOLD, 2.5)
	sway = Instance.new("UIScale")
	sway.Parent = plate
	stand = Look.box(plate, "Stand", UDim2.fromScale(0, 1))
	table.clear(coins)
	for k = 1, #COINS do
		local c = Look.box(stand, "Coin" .. k, UDim2.fromOffset(12, 12), nil, Palette.Gold)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.ZIndex = if k <= 2 then 3 else 1
		Look.round(c, -1)
		Look.edge(c, Palette.shade(Palette.Gold, -0.4), 1.5)
		Look.box(c, "Mark", UDim2.fromScale(0.4, 0.4), UDim2.fromScale(0.3, 0.3), Palette.Yellow)
		table.insert(coins, c)
	end
	local function line(name: string): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.FontFace = Look.font(true)
		t.TextColor3 = Look.WHITE
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Parent = plate
		return t
	end
	words, more = line("Words"), line("More")
	words.Text = Goodbye.WORDS
	more.RichText = true
	stroke, moreStroke = Look.outline(words, 4), Look.outline(more, 2)
	colours = Instance.new("UIGradient")
	colours.Color = rainbow(0)
	colours.Parent = words
	g.Parent = parent
	gui, laid, pet = g, "", ""
end

-- What there'll be to come back to. (By the same sum the server does when they do: Economy.asleep. It says
-- "by tomorrow", so it's for as long as pets go on earning, and for the cocoons that'll be ready by then.)
function Goodbye.due(save: any, now: number): Due
	if not save then
		return { money = 0, cocoons = 0 }
	end
	local away = Config.Economy.awayHours * 3600
	local cocoons = 0
	for _, h in save.hatching do
		cocoons += if h.opens <= now + away then 1 else 0
	end
	local best = Economy.shown(save.pets, save.spaces)[1]
	return { money = Economy.asleep(save, away), cocoons = cocoons, id = if best then best.id else nil, finish = if best then best.finish else nil }
end
-- ...and in words: the money, and what comes after it; `rest` is only there when there's room for it.
function Goodbye.say(d: Due): (string, string, string)
	local eggs = if d.cocoons == 1 then "1 cocoon ready to open" else d.cocoons .. " cocoons ready to open"
	if d.money >= 1 then
		return "+" .. Short.money(d.money), " waiting for you by tomorrow!", if d.cocoons > 0 then " And " .. eggs .. "!" else ""
	elseif d.cocoons > 0 then
		return "", "By tomorrow: " .. eggs .. "!", ""
	end
	return "", "Hatch a pet and it starts earning for you!", ""
end

-- The same beside the big words, on two short lines, where the strip's long enough for that.
local function beside(d: Due): (string, string)
	local sum, _, _ = Goodbye.say(d)
	if #sum > 0 then
		return sum, " waiting\nfor you by tomorrow!"
	elseif d.cocoons > 0 then
		return "", "By tomorrow: " .. d.cocoons .. "\ncocoon" .. (if d.cocoons == 1 then "" else "s") .. " ready to open!"
	end
	return "", "Hatch a pet and it\nstarts earning for you!"
end
local function longest(text: string): number
	local most = 0
	for _, line in string.split(text, "\n") do
		most = math.max(most, Look.wide(line, 1, true))
	end
	return most
end

-- As big as the strip lets it be. Their pet, the words, and the money: beside them if that lets them be bigger (a
-- computer), or else under them. In a narrow one (a phone held upright), only the words, on two lines. (Capitals
-- leave the top and the foot of a line empty, so a line can be a little higher than the room it has.)
export type Fit = { text: string, size: number, more: number, rest: boolean, row: boolean, wide: number, stand: number, long: number }
function Goodbye.fit(wide: number, high: number, d: Due): Fit
	local one = Look.wide(Goodbye.WORDS, 1, true)
	if wide < 400 then
		local a, b = "YOU EARN MONEY", "FROM PETS OFFLINE!!!"
		local both = math.max(Look.wide(a, 1, true), Look.wide(b, 1, true))
		local size = math.floor(math.min(high * 0.56, (wide - 20) / both))
		return { text = a .. "\n" .. b, size = size, more = 0, rest = false, row = false, wide = both * size + 20, stand = 0, long = both * size }
	end
	local pet_ = if d.id then high * 1.12 else 14
	local room = wide - pet_ - 22
	local size = math.floor(math.min(high * 0.72, room / one))
	local sum, after, rest = Goodbye.say(d)
	local short, whole = Look.wide(sum .. after, 1, true), Look.wide(sum .. after .. rest, 1, true)
	-- (All of it, if that needn't be too small to read; or else the money alone.)
	local side, half = longest(table.concat({ beside(d) })), math.floor(high * 0.46)
	local big = math.floor(math.min(high * 0.94, (room - 20 - side * half) / one))
	if big > size * 1.15 then
		return { text = Goodbye.WORDS, size = big, more = half, rest = false, row = true, wide = one * big + 20 + side * half + pet_ + 24, stand = pet_, long = one * big }
	end
	local most = math.min(high * 0.46, size * 0.8)
	local all = math.min(most, room / whole) >= 17
	local second = math.floor(math.min(most, room / (if all then whole else short)))
	local long = math.max(one * size, (if all then whole else short) * second)
	return { text = Goodbye.WORDS, size = size, more = second, rest = all, row = false, wide = long + pet_ + 22, stand = pet_, long = long }
end

local shown: Fit? = nil
local function lay(g: ScreenGui)
	local strip = g.AbsoluteSize
	local key = string.format("%d %d %d %d %s %s", strip.X, strip.Y, due.money, due.cocoons, due.id or "", due.finish or "")
	if key == laid or strip.X <= 60 or strip.Y <= 16 then
		return
	end
	laid = key
	local f = Goodbye.fit(strip.X - 8, strip.Y - 4, due)
	shown = f
	plate.Size = UDim2.new(0, f.wide, 1, -4)
	words.Text, words.TextSize = f.text, f.size
	stroke.Thickness = math.clamp(f.size * 0.09, 2, 5)
	local high = strip.Y - 4
	-- (The two lines share out the height, by how high their letters really are.)
	local left = if f.stand > 0 then f.stand + 8 else 10
	local under = f.more > 0 and not f.row
	local top = if under then (high - (f.size + f.more) * 0.8) / 2 - 1 else 0
	words.Position = UDim2.fromOffset(left, if under then top - f.size * 0.1 else 0)
	words.Size = UDim2.new(0, f.long + 2, 0, if under then f.size else high)
	more.Visible = f.more > 0
	more.TextSize = math.max(1, f.more)
	if f.row then
		more.Position, more.Size = UDim2.fromOffset(left + f.long + 20, -1), UDim2.new(0, f.wide - left - f.long - 24, 0, high)
	else
		more.Position, more.Size = UDim2.fromOffset(left, top + f.size * 0.8 - f.more * 0.1), UDim2.new(0, f.long + 2, 0, f.more)
	end
	moreStroke.Thickness = math.clamp(f.more * 0.1, 1.5, 3)
	stand.Visible = f.stand > 0 and due.id ~= nil
	stand.Size = UDim2.new(0, f.stand, 1, 0)
	local id = due.id
	local whose = (id or "") .. (due.finish or "")
	if id and f.stand > 0 and pet ~= whose then
		pet = whose
		local old = stand:FindFirstChild("Pet")
		if old then
			old:Destroy()
		end
		local v: any = Menus.pet(stand, id, nil, due.finish)
		v.AnchorPoint, v.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 3, 1, -1)
		v.Size = UDim2.fromOffset(high, high)
		v.ZIndex = 2
	end
	for _, c in coins do
		c.Size = UDim2.fromOffset(high * 0.24, high * 0.24)
	end
end

-- (Down from above, a bounce as it lands, and it lies there a while beside the pet.)
local function drop(k: number, age: number, high: number)
	local c = coins[k]
	local t = (age - IN - (k - 1) * DROP / #COINS) % DROP
	local x = math.clamp(t / 0.45, 0, 1)
	local bounce = if t > 0.45 and t < 0.75 then math.sin((t - 0.45) / 0.3 * math.pi) * 0.12 else 0
	local foot = 1 - 0.14
	local there = Goodbye.calm or age > IN + (k - 1) * DROP / #COINS
	c.Visible = there and (not Goodbye.calm or k <= 2)
	local y = if Goodbye.calm then foot else -0.2 + (foot + 0.2) * x * x - bounce
	c.Position = UDim2.new(0.5, COINS[k] * high, y, 0)
	local faint = if Goodbye.calm then 0 else math.clamp((t - DROP + 0.4) / 0.4, 0, 1)
	c.BackgroundTransparency = faint
	local edge, mark = c:FindFirstChildOfClass("UIStroke"), c:FindFirstChild("Mark")
	if edge then
		edge.Transparency = faint
	end
	if mark and mark:IsA("Frame") then
		mark.BackgroundTransparency = faint
	end
end

function Goodbye.step(now: number)
	local g = gui
	if not g then
		return
	end
	local on = GuiService.MenuIsOpen == true and Config.Economy.awayShare > 0
	if g.Enabled ~= on then
		g.Enabled = on
		if on then
			up, due = now, Goodbye.due(Goodbye.save, Workspace:GetServerTimeNow())
		end
	end
	if not on then
		return
	end
	lay(g)
	local f = shown
	if not f then
		return
	end
	local age = now - up
	-- In from over the top, a little too far, and back.
	local x = if Goodbye.calm then 1 else math.clamp(age / IN, 0, 1)
	local back = 1 + 2.4 * (x - 1) ^ 3 + 1.4 * (x - 1) ^ 2
	plate.Position = UDim2.fromScale(0.5, 0.5 - 1.3 * (1 - back))
	sway.Scale = 0.88 + 0.12 * back
	if f.more > 0 then
		local sum, after, rest = Goodbye.say(due)
		if f.row then
			sum, after = beside(due)
		end
		local much = if Goodbye.calm then 1 else math.clamp((age - IN * 0.7) / COUNT, 0, 1)
		if much < 1 and due.money >= 1 then
			sum = "+" .. Short.money(due.money * (1 - (1 - much) ^ 3))
		end
		local text = string.format('<font color="%s">%s</font>%s%s', MONEY, sum, after, if f.rest then rest else "")
		if more.Text ~= text then
			more.Text = text
		end
	end
	for k = 1, #coins do
		drop(k, age, g.AbsoluteSize.Y - 4)
	end
	if not Goodbye.calm then
		colours.Color = rainbow(now * 0.08)
	end
end

return Goodbye
