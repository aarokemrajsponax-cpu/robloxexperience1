-- The words along the top while Roblox's own menu is open: that they fit whatever strip there is, that what they
-- say there'll be tomorrow is what the server really pays, and that they come in and keep still when they should.
-- lune run tests/goodbye.luau [folder] also writes them for drawing, on a phone's screen and a computer's.
local process = require("@lune/process")
local Load = require("./load")
local Draw = require("./draw")
local check, Instance, Vector2 = Load.check, Load.roblox.Instance, Load.roblox.Vector2
local service = { MenuIsOpen = false }
Load.services.GuiService = service
local dir = process.args[1]
if dir then
	-- (Drawn with the picture sheets, by the same short numbers as tests/home.luau.)
	for name, sheet in Load.module("src/shared/Art").sheets do
		sheet.id = ({ Icons = 1, Gear = 2, Season = 4, Style = 5, Pets1 = 7, Pets2 = 8, More = 9 })[name]
	end
end
local Goodbye = Load.module("src/client/UI/Goodbye")
local Look = Load.module("src/client/UI/Look")
local Config = Load.module("src/shared/Config")
local Economy = Load.module("src/shared/Economy")
local Short = Load.module("src/shared/Short")
Load.clock = 1798171200
local now = Load.services.Workspace and Load.services.Workspace:GetServerTimeNow() or Load.dm:GetService("Workspace"):GetServerTimeNow()
local HOURS = Config.Economy.awayHours * 3600
local function save(more)
	local s = {
		pets = { { uid = 1, id = "pup", level = 3 }, { uid = 2, id = "turtle", level = 5 }, { uid = 3, id = "wolf", level = 2, finish = "Gold" } },
		spaces = 6, stars = 1, levels = { speed = 12, strength = 9, power = 3, grip = 0 }, found = {}, shine = { Gold = {}, Starlit = {} }, mastery = {},
		hatching = { { nest = 1, rarity = "Epic", opens = now + 500, of = 600 }, { nest = 2, rarity = "Rare", opens = now - 5, of = 60 }, { nest = 3, rarity = "Mythic", opens = now + HOURS + 60, of = 90000 } },
	}
	for k, v in more or {} do
		s[k] = v
	end
	return s
end
local gui = Instance.new("PlayerGui")
Goodbye.mount(gui)
local g = gui.Goodbye
Goodbye.save = save()
Goodbye.step(0)
check("nothing's said while they play", not g.Enabled)
service.MenuIsOpen = true

-- What it promises, against what's really paid.
local due = Goodbye.due(Goodbye.save, now)
local a_second = Economy.income(Goodbye.save.pets, Goodbye.save.spaces, Economy.lift(Goodbye.save))
check("the money it says is what the pets make asleep: that share, for that many hours", math.abs(due.money - a_second * HOURS * Config.Economy.awayShare) < 1 and due.money > 100, due.money)
check("...no more than that, however long they're gone, and less if they're soon back", Economy.asleep(Goodbye.save, HOURS * 9) == due.money and math.abs(Economy.asleep(Goodbye.save, HOURS / 2) - due.money / 2) < 1 and Economy.asleep(Goodbye.save, -50) == 0)
check("...only the cocoons that'll be ready by then", due.cocoons == 2, due.cocoons)
check("...and the pet that earns most", due.id == Economy.sorted(Goodbye.save.pets)[1].id and due.finish == Economy.sorted(Goodbye.save.pets)[1].finish, due.id)

local function run(from, to)
	for t = from, to, 1 / 30 do
		Goodbye.step(t)
	end
end
local strips = { { "phone", 660, 58 }, { "narrow", 250, 48 }, { "notch", 470, 48 }, { "tablet", 900, 48 }, { "computer", 1150, 48 }, { "big", 1700, 58 } }
local bad = {}
for _, s in { Goodbye.save, save({ pets = {}, hatching = {} }), save({ pets = {} }), save({ hatching = {} }) } do
	Goodbye.save = s
	service.MenuIsOpen = false
	Goodbye.step(0)
	service.MenuIsOpen = true
	for _, strip in strips do
		g.AbsoluteSize = Vector2.new(strip[2], strip[3])
		run(0, 3)
		local plate = g.Plate
		local words, more = plate.Words, plate.More
		local widest, lines = 0, 0
		for line in string.gmatch(words.Text, "[^\n]+") do
			widest, lines = math.max(widest, Look.wide(line, words.TextSize, true)), lines + 1
		end
		local under, left = 0, words.Position.X.Offset
		for line in string.gmatch(if more.Visible then Look.plain(more.Text) else "", "[^\n]+") do
			under = math.max(under, Look.wide(line, more.TextSize, true))
		end
		-- (Beside them, when that's where it is: clear of them.)
		if more.Visible and more.Position.X.Offset > left then
			under += if more.Position.X.Offset > left + widest + 8 then more.Position.X.Offset - left else 1e4
		end
		local least = if strip[2] < 300 then 18 elseif strip[2] < 500 then 20 else 24
		if not (g.Enabled and string.gsub(words.Text, "\n", " ") == "YOU EARN MONEY FROM PETS OFFLINE!!!" and plate.Size.X.Offset <= strip[2] and left + widest <= plate.Size.X.Offset - 4 and left + under <= plate.Size.X.Offset - 4 and lines * words.TextSize <= strip[3] * 1.13 and words.TextSize >= least and (not more.Visible or more.TextSize >= 13)) then
			table.insert(bad, string.format("%s: %d and %d high, %d and %d of %d wide", strip[1], words.TextSize, more.TextSize, widest, under, strip[2]))
		end
		if s == Goodbye.save and #s.pets > 0 and #s.hatching > 0 then
			print(strip[1], words.TextSize, more.TextSize, (string.gsub(Look.plain(more.Text), "\n", " / ")))
		end
	end
end
check("the menu opens: big words, all of them, in whatever's free along the top, whoever it is", #bad == 0, table.concat(bad, "; "))
Goodbye.save = save({ pets = {}, hatching = {} })
service.MenuIsOpen = false
Goodbye.step(0)
service.MenuIsOpen = true
g.AbsoluteSize = Vector2.new(660, 58)
run(0, 3)
check("nobody's promised money their pets won't make", not string.find(g.Plate.More.Text, "$", 1, true) and not g.Plate.Stand.Visible, g.Plate.More.Text)

-- In, and then hardly moving.
Goodbye.save = save()
service.MenuIsOpen = false
Goodbye.step(9)
service.MenuIsOpen = true
Goodbye.step(10)
local high = g.Plate.Position.Y.Scale
run(10, 10.45)
check("it comes in from over the top, in under half a second", high < -0.4 and math.abs(g.Plate.Position.Y.Scale - 0.5) < 0.01 and math.abs(g.Plate.UIScale.Scale - 1) < 0.01, high .. " " .. g.Plate.Position.Y.Scale)
local early = g.Plate.More.Text
run(10.45, 13)
check("...the money counts up to what it'll be", early ~= g.Plate.More.Text and string.find(g.Plate.More.Text, "+" .. Short.money(due.money) .. "<", 1, true) ~= nil, g.Plate.More.Text)
check("...with their best pet, and coins coming down", g.Plate.Stand:FindFirstChild("Pet") ~= nil and g.Plate.Stand.Coin1.Visible and g.Plate.Stand.Coin4.Visible)
local before = g.Plate.Words.UIGradient.Color.Keypoints[1].Value
Goodbye.step(14.5)
check("the colours move along", g.Plate.Words.UIGradient.Color.Keypoints[1].Value ~= before)
if dir then
	for _, s in { { "phone", 844, 390, 172, 660 }, { "desktop", 1280, 720, 116, 1150 } } do
		service.MenuIsOpen = false
		Goodbye.step(5)
		service.MenuIsOpen = true
		g.AbsoluteSize = Vector2.new(s[5], if s[1] == "phone" then 58 else 48)
		run(20, 22.2)
		-- (What Roblox's own buttons leave of the strip.)
		g.IgnoreGuiInset = true
		local all = Instance.new("Frame")
		all.Name, all.BackgroundTransparency = "Strip", 1
		all.Position, all.Size = Load.roblox.UDim2.fromOffset(s[4], if s[1] == "phone" then 0 else 5), Load.roblox.UDim2.fromOffset(s[5], g.AbsoluteSize.Y)
		all.Parent = g
		g.Plate.Parent = all
		Draw.screen(gui, { s[2], s[3] }, dir .. "/" .. s[1] .. "-goodbye.json")
		all.Plate.Parent = g
		all:Destroy()
	end
	Draw.pictures(dir)
end
Goodbye.calm = true
Goodbye.step(30)
before = g.Plate.Words.UIGradient.Color.Keypoints[1].Value
local coin = g.Plate.Stand.Coin1.Position
Goodbye.step(31.3)
check("...but nothing does, for anybody who's asked for calm", g.Plate.Words.UIGradient.Color.Keypoints[1].Value == before and g.Plate.Stand.Coin1.Position == coin)
service.MenuIsOpen = false
Goodbye.step(32)
check("and gone when it's shut", not g.Enabled)
-- And while they're here: now and then, in a quiet moment, what'll be waiting for them (Controllers/SeeYou).
do
	local SeeYou, Herald, Toasts = Load.module("src/client/Controllers/SeeYou"), Load.module("src/client/UI/Herald"), Load.module("src/client/UI/Toasts")
	local C = Config.SeeYou
	local said = {}
	Herald.show = function(n)
		table.insert(said, { at = "home", title = n.title, line = n.line, pet = n.pet, cocoon = n.cocoon, life = n.life })
	end
	Toasts.show = function(text, _, icon, life)
		table.insert(said, { at = "away", title = text, icon = icon, life = life })
	end
	local Presents, Goals = Load.module("src/shared/Presents"), Load.module("src/shared/Goals")
	local mine = save({ presents = { day = Goals.day(now), got = 2 } })
	local clock = 0
	local function wait(seconds, who, free, home)
		for _ = 1, seconds * 10 do
			clock += 0.1
			SeeYou.step(clock, 0.1, now, who, 50, free, home)
		end
	end
	wait(C.first - 1, mine, true, true)
	check("they're left alone to begin with", #said == 0)
	wait(60, mine, false, true)
	check("...and while there's anything going on, however long it goes on", #said == 0)
	wait(C.quiet + 0.3, mine, true, true)
	local money = Short.money(Goodbye.due(mine, now).money)
	check("in a quiet moment: what their pets will really have made by tomorrow", #said == 1 and said[1].at == "home" and said[1].title == "+" .. money .. " by tomorrow!" and said[1].line == "Your pets earn while you're away." and said[1].pet ~= nil and said[1].life <= 6, said[1] and said[1].title)
	wait(C.every - 2, mine, true, true)
	check("...once, and then nothing for a good while", #said == 1)
	wait(4, mine, true, false)
	local next_ = Presents.at(3)
	check("next, tomorrow's present: and between battles it's one line", #said == 2 and said[2].at == "away" and string.find(said[2].title, "Tomorrow's present: ", 1, true) == 1 and (not next_.cocoon or string.find(said[2].title, next_.cocoon, 1, true) ~= nil), said[2] and said[2].title)
	wait(C.every + 2, mine, true, true)
	check("then the cocoon that hatches without them", #said == 3 and said[3].cocoon == "Mythic", said[3] and said[3].title)
	-- (And somebody with none of it isn't told anything.)
	wait(C.every * 3, save({ pets = {}, hatching = {}, presents = { day = 0, got = 0 } }), true, true)
	check("nobody's told of money, a present or a cocoon there won't be", #said == 3, #said)
	for _, o in said do
		if #(o.line or o.title) > 64 then
			check("they're all short", false, o.line or o.title)
		end
	end
end
Load.done()
