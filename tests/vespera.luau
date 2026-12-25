-- What the screen shows in Vespera's Domain, on a computer, a phone and a tablet: the group waiting,
-- her name and health, what to do about each attack, being down, and how it ends.
-- lune run tests/vespera.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
local check = Load.check
local Look = Load.module("src/client/UI/Look")
local Instance, Vector2 = Load.Instance, Load.roblox.Vector2
local BossHud, BossWords, Hud = Load.module("src/client/UI/BossHud"), Load.module("src/client/UI/BossWords"), Load.module("src/client/UI/Hud")
local Config = Load.module("src/shared/Config")
local Vespera = Load.module("src/shared/Vespera")
local dir = process.args[1]

local function friend(name, over)
	local f = { name = name, health = 100, lives = 3, out = false }
	for k, x in over or {} do
		f[k] = x
	end
	return f
end
local GROUP = { friend("Ava", { ready = true }), friend("Ben", { health = 64, ready = true }), friend("LunaStarlight22", { health = 21, lives = 1 }), friend("Mo", { out = true, health = 0, lives = 0, help = 0.4 }) }

-- Everything she can do has a name, and says what to do about it; and nothing else does.
do
	local all = true
	for name in Config.Vespera.attacks do
		all = all and (BossWords.CALLS[if name == "Blooms" then "Guard" else name] ~= nil)
	end
	check("every attack has a name and says what to do about it", all)
	local said = true
	for _, name in { "Enter", "Phase2", "Phase3", "Blooms", "Last", "Stunned", "Fall", "Triumph" } do
		said = said and #(BossWords.SAY[name] or {}) > 0
	end
	check("she has something to say at each turn", said)
end
local _ = Vespera

for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local gui = Instance.new("PlayerGui")
	Hud.mount(gui, touch, room)
	BossHud.mount(gui, touch, room)
	BossHud.show(true)
	local function at(path)
		local here = Draw.on(gui, "Boss")
		for part in string.gmatch(path, "[^/]+") do
			here = here and here:FindFirstChild(part)
		end
		return here
	end
	local function show(shot, over, hud, first)
		local v = {
			stage = "Fight",
			left = 400,
			most = 8,
			group = GROUP,
			boss = { health = 0.82, phase = 1, guard = false, state = "fight" },
		}
		for k, x in over do
			v[k] = x
		end
		local mine = {
			phase = if v.stage == "Fight" and not v.down then "Fight" else "",
			left = 0,
			playing = true,
			cocoons = {},
			weapon = "Bat",
			health = 82,
			cooldowns = { Boost = { left = 3, of = 12 } },
			boosting = false,
			abilities = { { name = "Dash", left = 0, of = 12, on = false }, { name = "Shield", left = 9, of = 28, on = false } },
			court = true,
			bare = v.quiet or first == "result",
		}
		for k, x in hud or {} do
			mine[k] = x
		end
		for _ = 1, if first == "short" then 24 else 60 do
			Hud.update(mine, 1 / 30)
			BossHud.update(v, 1 / 30)
		end
		if dir then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end

	show("gather", { stage = "Gather", left = 23.4, boss = nil, ready = true, callIn = 0, cost = 500 })
	check(name .. ": waiting: who's here, how long, and what to press", at("Gather").Visible and string.find(at("Gather/Soon").Text, "4 of 8 here", 1, true) ~= nil and at("Gather/Seats/Seat2/Who").Text == "Ben" and at("Gather/Seats/Seat5/Who").Text == "Open" and at("Gather/Ready") ~= nil and not at("Her").Visible)
	show("soon", { stage = "Gather", left = 2.6, boss = nil, callIn = 12, cost = 500 })
	check(name .. ": three, two, one", at("Big").Visible and at("Big").Text == "3" and at("Gather/Soon").Text == "Here she comes!")
	BossHud.title("", "VESPERA", "The Hollow Monarch", 5)
	BossHud.say(BossWords.SAY.Enter[1])
	show("enter", { quiet = true }, nil, "short")
	check(name .. ": she comes in: her name, and nothing in the way", Draw.on(gui, "BossFilm").Title.Visible and not at("Her").Visible and not at("Lives").Visible)
	BossHud.show(false)
	BossHud.show(true)
	BossHud.call("Gust", 4)
	show("fight", { lift = nil })
	check(name .. ": the fight: her name, what's coming and what to do", at("Her").Visible and at("Call").Visible and at("Call/First").Text == "Gale" and at("Call/Second").Text == "Get behind her!" and at("Group/Friend1/Who").Text == "Ben")
	check(name .. ": a friend who's down says so", at("Group/Friend3/More").Text == (if math.min(room.X, room.Y) < 500 then "40%" else "Up 40%"))
	BossHud.call("Mark", 9)
	BossHud.say(BossWords.SAY.Phase2[1])
	show("blooms", { boss = { health = 0.55, phase = 2, guard = true, state = "blooms" }, blooms = { list = { 100, [3] = 46, [2] = 0 }, left = 14.2, of = 24 }, lift = { name = "Mo", help = 0.4 } })
	check(name .. ": the moonblooms: each one's light, and how long is left", at("Blooms").Visible and at("Blooms/Bloom1/Much").Text == "Lit!" and at("Blooms/Bloom3/Much").Text == "46%" and not at("Blooms/Bloom4").Visible and at("Blooms/Left").Text == "15")
	check(name .. ": nothing hurts her now, and it says so", at("Her/Word").Text == "SHE CAN'T BE HURT")
	BossHud.call("Mark", 9, true)
	show("open", { group = { GROUP[1] }, boss = { health = 0.3, phase = 3, guard = false, open = 4, state = "fight" }, danger = true })
	check(name .. ": her guard is down: hit her!", at("Her/Word").Text == "GUARD DOWN! HIT HER!" and at("Danger1").BackgroundTransparency < 0.9)
	check(name .. ": alone, nobody's asked to share", at("Call/Second").Text == BossWords.ALONE.todo)
	show("down", { down = { left = 5.2, lives = 2, help = 0.3 } })
	check(name .. ": down: how long, and what a friend can do", at("Down").Visible and at("Down/Soon").Text == "Up in 6" and at("Down/Rise").Visible and not at("Lives").Visible and not at("Call").Visible)
	show("gone", { down = { lives = 0 } })
	check(name .. ": ...and with no more of your own", at("Down/Soon").Text == "A friend has to help you up")
	local list = { { who = 9, name = "Ben", points = 5200 }, { who = 1, name = "Ava", points = 4480 }, { who = 7, name = "LunaStarlight22", points = 1210 }, { who = 8, name = "Mo", points = 640 } }
	BossHud.result({ won = true, seconds = 271, earned = true, first = true, money = 1500, dust = 10, cocoon = "Dusk", styles = { "MonarchWings" }, record = true, list = list, me = 1, phase = 3 })
	show("victory", { stage = "Won", left = 9 }, nil, "result")
	check(name .. ": victory: everything you got, and who did what", at("Ending/Head").Text == "VICTORY!" and at("Ending/Got1/Name").Text == "Monarch Wings" and at("Ending/Got2/Name").Text == "Dusk cocoon" and at("Ending/Got4/Name").Text == "+$1.5K" and string.find(at("Ending/Row2/Who").Text, "You", 1, true) ~= nil, at("Ending/Got4/Name").Text)
	BossHud.result({ won = true, seconds = 301, earned = true, first = true, money = 1500, dust = 10, cocoon = "Dusk", styles = {}, list = list, me = 1, phase = 3 })
	show("plain", { stage = "Won", left = 9 }, nil, "result")
	check(name .. ": no luck this time: the odds, plainly", string.find(at("Ending/Why").Text, Config.Vespera.bonus.MonarchWings .. "%", 1, true) ~= nil)
	BossHud.result({ won = false, seconds = 200, earned = true, money = 250, list = { list[1], list[2] }, me = 1, phase = 2 })
	show("defeat", { stage = "Lost", left = 9 }, nil, "result")
	check(name .. ": defeat: said kindly, with what you get back", at("Ending/Head").Text == "Night falls" and at("Ending/Got1/Name").Text == "+$250")
	BossHud.result({ won = true, seconds = 200, earned = false, list = { list[1], list[2] }, me = 77, phase = 3 })
	show("nothing", { stage = "Won", left = 9 }, nil, "result")
	check(name .. ": nothing earned: why, and how to", at("Ending/Got1") == nil and at("Ending/Why") ~= nil)

	-- Big enough for a thumb, and to read.
	local thin, tiny = nil, nil
	for _, d in gui:GetDescendants() do
		if d:IsA("TextButton") and touch and d.Size.Y.Scale == 0 and d.Size.Y.Offset < 44 then
			thin = d
		elseif d:IsA("TextLabel") and d.TextSize < 12 and d.TextSize > 3 then
			tiny = d
		end
	end
	check(name .. ": buttons big enough for a thumb, words big enough to read", thin == nil and tiny == nil, if thin then thin:GetFullName() elseif tiny then tiny:GetFullName() else nil)
	BossHud.unmount()
	Hud.unmount()
end

if dir then
	Draw.pictures(dir)
end
Load.done()
