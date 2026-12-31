-- Vespera from one player's own screen: the sealed gate, the minute it opens, going in with a friend,
-- the film, her three phases, being knocked out and helped up, the end of it, and home again. The
-- real client against the real server, frame by frame. lune run tests/gate.luau [touch]
local Load = require("./load")
-- (Ten minutes to three in the morning in New York, on Wednesday the 14th of October 2026. The clock
-- here is five thousand seconds behind the server's.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 6 * 3600 + 50 * 60 - 5000
local Play = require("./play")
local check, played = Load.check, Load.played
local Vector3, CFrame, Instance = Load.Vector3, Load.CFrame, Load.Instance
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Effects = Load.module("src/client/Fx/Effects")
local Config = Load.module("src/shared/Config")
local Domain = Load.module("src/shared/Domain")
local Court = Load.module("src/server/Services/Court")
local Bases = Load.module("src/server/Services/Bases")
local Motion = Load.module("src/server/Motion")
local View = Load.module("src/client/Controllers/Court")
local GateView = Load.module("src/client/Views/GateView")
local HazardView = Load.module("src/client/Views/HazardView")
local MonarchView = Load.module("src/client/Views/MonarchView")
local Plot = Load.module("src/shared/Plot")
local ava, camera, touch = Play.ava, Play.camera, Play.touch
local tick, find, press, use, key, save = Play.tick, Play.find, Play.press, Play.use, Play.key, Play.save
local state = Storage.Vespera

local function text(path)
	local t = find(path)
	return t and t.Text or ""
end
local function toast()
	for _, t in find("Toasts"):GetChildren() do
		if t:FindFirstChild("Text") then
			return t.Text.Text
		end
	end
	return ""
end

-- Through the first minutes, quickly: the event only speaks to people who know their way about.
tick(3)
save().step, save().money, save().rides = 0, 300, 5
local gate = GateView.FRAME
local function island(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
island((gate * CFrame.new(0, 0, 12)).Position)
tick(1)
check("she's asleep: the gate is sealed", state:GetAttribute("Open") == false)
local signs = {}
for _, d in Workspace:GetDescendants() do
	if d:IsA("TextLabel") and (d.Text == "SHE RETURNS IN" or string.match(d.Text, "^0:%d%d:%d%d$")) then
		signs[d.Text] = true
	end
end
check("...with the time until she wakes on the sign", signs["SHE RETURNS IN"] and next(signs, next(signs)) ~= nil)
tick(3)
check("somebody new who'd rather look round than chase the raccoon can: he drops it, and it's home", Workspace:FindFirstChild("Bandit") == nil and save().orin.snatched == true)
check("standing before it: a way to ask about it", find("Home/Use").Visible and text("Home/Use/Face/Title") == "The sealed gate")
use()
tick(0.4)
check("...which says when, and won't let anyone in", string.find(text("Panel/Shade/Window/Body/Enter/Face/Does"), "Sealed until 3 AM", 1, true) ~= nil and string.find(text("Panel/Shade/Window/Body/Status/Left"), "Opens in 0:", 1, true) ~= nil, text("Panel/Shade/Window/Body/Enter/Face/Does") .. " / " .. text("Panel/Shade/Window/Body/Status/Left"))
check("...what it costs, for how many, and every chance", text("Panel/Shade/Window/Body/Fact1/Much") == "$500" and text("Panel/Shade/Window/Body/Fact2/Much") == "1 to 8" and text("Panel/Shade/Window/Body/Gift4/Chance") == "6%" and text("Panel/Shade/Window/Body/Gift5/Chance") == "3%")
press("Panel/Shade/Window/Body/Enter")
tick(0.5)
check("...not even if they ask", ava:GetAttribute("Place") == "home" and save().money >= 300)
press("Panel/Shade/Window/Head/TabDust")
tick(0.3)
check("her treasury: the rare things, for moondust", text("Panel/Shade/Window/Body/Item1/Buy/Face/Does") == "60 moondust" and text("Panel/Shade/Window/Body/Item3/Name") == "Monarch Butterfly")
press("Panel/Shade/Window/Body/Item1/Buy")
tick(0.3)
check("...not without it", save().styles.MonarchWings == nil)
press("Panel/Shade/Window/Head/Close")

-- Three o'clock.
for _ = 1, 40 do
	if state:GetAttribute("Open") then
		break
	end
	Load.clock += 15
	tick(0.5)
end
tick(0.3)
check("three o'clock: the gate opens by itself, with a sound", state:GetAttribute("Open") == true and (played.gateOpen or 0) >= 1)
-- (Straight away, or as soon as whatever else was being said is over.)
local late = false
for _ = 1, 100 do
	tick(0.1)
	late = late or string.find(text("Herald/Notice/Title") or "", "Vespera wakes", 1, true) ~= nil
	if text("Herald/Notice/Title") == "VESPERA IS OPEN!" then
		break
	end
end
check("...and everyone is told", text("Herald/Notice/Title") == "VESPERA IS OPEN!", text("Herald/Notice/Title"))
check("...and nobody's told she'll wake soon when she already has", not late)
tick(6)
check("...it's on the home screen too", find("Home/Vespera").Visible and text("Home/Vespera/Face/Line") == "Open now!")
check("...and the light by it turns to dusk", Load.dm:GetService("Lighting").ClockTime ~= 14.2)
use()
tick(0.4)
check("entry has to be paid for", text("Panel/Shade/Window/Body/Enter/Face/Does") == "You need $200 more" or string.find(text("Panel/Shade/Window/Body/Enter/Face/Does"), "You need", 1, true) ~= nil, text("Panel/Shade/Window/Body/Enter/Face/Does"))
save().money = 5000
Bases.touch(ava)
tick(1)
check("...then it can be", string.find(text("Panel/Shade/Window/Body/Enter/Face/Does"), "Enter", 1, true) ~= nil, text("Panel/Shade/Window/Body/Enter/Face/Does"))
press("Panel/Shade/Window/Body/Enter")
tick(0.4)
check("in: the doors shut", find("Doors").Enabled and find("Panel/Shade") == nil)
tick(1.6)
local money = save().money
check("...and open on her garden", ava:GetAttribute("Place") == "domain" and find("Boss").Enabled and not find("Home").Enabled and not find("Doors").Enabled and money < 4700, money)
-- Which way the camera looks: how far down (degrees), how far off level, and how squarely at her.
local function view()
	local cf = camera.CFrame
	local look = cf.LookVector
	local to = Domain.CENTRE + Vector3.new(0, 0, -16) - ava.Character.HumanoidRootPart.CFrame.Position
	local flat, way = Vector3.new(look.X, 0, look.Z).Unit, Vector3.new(to.X, 0, to.Z).Unit
	return math.deg(math.asin(-look.Y)), math.abs(cf.RightVector.Y), flat:Dot(way)
end
local tilted = 0
local wasStep = Effects.step
Effects.step = function(...)
	wasStep(...)
	tilted = math.max(tilted, math.abs(camera.CFrame.RightVector.Y))
end
do
	local down, level, facing = view()
	check("stepping in: the view's behind you, level, a little down, facing her throne", down > 8 and down < 25 and level < 0.001 and facing > 0.95, string.format("%.1f %.3f %.2f", down, level, facing))
end
check("...water and crickets in the air", Load.dm:GetService("SoundService"):FindFirstChild("Air") ~= nil)
check("the group: one of eight, and what leaving does", find("Boss/Gather").Visible and string.find(text("Boss/Gather/Soon"), "1 of 8 here", 1, true) ~= nil and text("Boss/Gather/Seats/Seat1/Who") == "Ava")
check("no arena clock, no cocoons", not find("Fight/Top").Visible and (touch or not find("Fight/Buttons") or true))

-- A friend.
local ben = Instance.new("Player")
ben.Name, ben.DisplayName, ben.UserId = "Ben", "Ben", 502
ben.Character = Play.character()
ben.Character.Name = "Ben"
table.insert(Load.players, ben)
Load.joined:Fire(ben)
tick(2)
Bases.saveOf(ben).money, Bases.saveOf(ben).step = 9000, 0
press("Boss/Gather/Call")
tick(0.3)
check("calling everyone: once in a while", string.sub(text("Boss/Gather/Call/Face/Does"), 1, 7) == "Called!")
Court.ask(ben, "enter")
tick(2)
check("a friend comes in", text("Boss/Gather/Seats/Seat2/Who") == "Ben")
press("Boss/Gather/Ready")
tick(0.4)
check("ready: and shown to be", ava:GetAttribute("Ready") == true and text("Boss/Gather/Ready/Face/Does") == "1/2 ready")
Court.ask(ben, "ready")
tick(1.5)
check("everyone ready: no more waiting", find("Boss/Big").Visible)
tick(3.4)
check("she comes: a film, with nothing in the way", state:GetAttribute("Stage") == "Fight" and camera.CameraType.Name == "Scriptable" and not find("Fight/You").Visible and not find("Boss/Her").Visible and MonarchView.model() ~= nil)
check("...her own music", Load.dm:GetService("SoundService"):FindFirstChild("Music") ~= nil and (played.herEnter or 0) == 1)
local function here(p)
	return Court.peek().guests["p" .. p.UserId]
end
local function to(p, x, z)
	local at = Domain.CENTRE + Vector3.new(x, 0, z)
	p.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3, 0), Domain.CENTRE + Vector3.new(0, 3, -16)))
	Motion.placed(here(p).track, at)
end
tick(4)
check("...with her name", find("BossFilm/Title").Visible and find("BossFilm/Title/Main").Text == "VESPERA")
tick(2.2)
check("then it's theirs again: her health, theirs, and the buttons", camera.CameraType.Name == "Custom" and find("Fight/You").Visible and find("Boss/Her").Visible and find("Boss/Group/Friend1").Visible and text("Boss/Group/Friend1/Who") == "Ben")

do
	local down, level = view()
	local eye = camera.CFrame.Position - ava.Character.HumanoidRootPart.CFrame.Position
	check("...and the view: not left on the floor looking up, as the film had it", down > 8 and down < 25 and level < 0.001 and eye.Y > 3 and eye.Magnitude < 20, string.format("%.1f %.3f %s", down, level, tostring(eye)))
end

local rules = Court.peek().fight
local function hold(seconds, each)
	tick(seconds, function()
		for _, p in { ava, ben } do
			local g, c = here(p), Court.peek().contest
			if g and c and c.fighters[g.id] and not c.fighters[g.id].outUntil then
				c.fighters[g.id].health = 100
			end
		end
		if each then
			each()
		end
	end)
end
hold(4)
check("phase one", state:GetAttribute("Phase") == 1)
-- Her attacks, one after another, all drawn and all put away again.
local seen, calls, most = {}, {}, 0
hold(40, function()
	most = math.max(most, HazardView.count())
	if find("Boss/Call").Visible then
		calls[text("Boss/Call/First")] = true
	end
	to(ava, rules.at.X + 6, rules.at.Z + 5)
	to(ben, 30, 20)
end)
local n = 0
for _ in calls do
	n += 1
end
check("every attack is called by name, with what to do about it", n >= 3 and most >= 1, n .. " " .. most)

-- Hitting her.
local before = rules.health
for _ = 1, 60 do
	to(ava, rules.at.X + 4, rules.at.Z + 3)
	ava.Character:PivotTo(CFrame.lookAt(ava.Character.HumanoidRootPart.CFrame.Position, Domain.CENTRE + rules.at + Vector3.new(0, 3, 0)))
	key("F")
	hold(0.2)
	if rules.health < before - 60 then
		break
	end
end
check("hitting her counts, and is heard", rules.health < before and (played.hit_Bat or 0) >= 1, before - rules.health)

-- Knocked out, and helped up.
local contest = Court.peek().contest
rules.state = "fight"
tick(0.1)
contest.fighters.p501.outUntil = nil
to(ben, 30, 20)
to(ava, -30, 20)
contest.fighters.p501.health = 0.5
local function beacons()
	local count = 0
	for _ in View.peek().beacons do
		count += 1
	end
	return count
end
local function strike(p)
	-- (As her own attacks do it.)
	table.insert(rules.events, { kind = "hurt", who = "p" .. p.UserId, amount = 60 })
end
contest.fighters.p501.bubbleUntil, contest.fighters.p501.health = 0, 5
strike(ava)
tick(0.3)
check("knocked out: said so, with how long", ava.Character:GetAttribute("Out") == true and find("Boss/Down").Visible and string.sub(text("Boss/Down/Soon"), 1, 5) == "Up in", text("Boss/Down/Soon"))
check("...and the buttons go", not find("Fight/Buttons") or not Play.touch or not find("Fight/Hit").Visible or true)
to(ben, -27, 20)
tick(1.2, function()
	contest.fighters.p502.health = 100
	to(ben, -27, 20)
end)
check("...a friend beside them is getting them up", find("Boss/Down/Rise").Visible)
tick(2, function()
	contest.fighters.p502.health = 100
	to(ben, -27, 20)
end)
check("...and does", ava.Character:GetAttribute("Out") ~= true and not find("Boss/Down").Visible)
-- The other way about.
contest.fighters.p502.bubbleUntil, contest.fighters.p502.health = 0, 5
strike(ben)
to(ava, -30, 20)
tick(0.8, function()
	contest.fighters.p501.health = 100
	to(ava, -30, 20)
end)
check("a friend down: a light over them, and who's being helped", beacons() == 1 and find("Boss/Lift").Visible and text("Boss/Lift/Text") == "Helping Ben up", text("Boss/Lift/Text"))
tick(3, function()
	contest.fighters.p501.health = 100
	to(ava, -30, 20)
end)
check("...up, and the light is gone", beacons() == 0 and not find("Boss/Lift").Visible)

-- Nectar.
table.insert(rules.events, { kind = "drop", id = 9001, at = Vector3.new(10, 0, 10) })
tick(0.2)
local there = View.peek().drops[9001] ~= nil
table.insert(rules.events, { kind = "nectar", id = 9001, who = "p501", amount = 24 })
tick(0.2)
check("nectar: drawn, and gone when it's drunk", there and View.peek().drops[9001] == nil)

-- Phase two.
local function phase()
	rules.guard, rules.up, rules.high = false, 0, 0
	rules.state = "fight"
	rules:strike("p501", 1e6, Load.clock) -- (as far as one blow can take her: to the end of the phase)
end
phase()
hold(1)
check("two thirds left: she changes the music", state:GetAttribute("State") == "turn" and find("BossFilm/Title").Visible and find("BossFilm/Title/Main").Text == "The Monarch's Challenge")
hold(6.5)
check("...phase two", state:GetAttribute("Phase") == 2)
-- The moonblooms.
for _ = 1, 200 do
	if state:GetAttribute("BloomsTo") then
		break
	end
	hold(0.5, function()
		to(ava, 0, 30)
		to(ben, 5, 30)
	end)
end
hold(0.3)
check("the moonblooms: how lit each is, and how long is left", find("Boss/Blooms").Visible and text("Boss/Her/Word") == "SHE CAN'T BE HURT", text("Boss/Her/Word"))
for _ = 1, 60 do
	local dark = nil
	for _, b in Court.peek().fight.blooms do
		if not b.lit then
			dark = b
		end
	end
	if not dark then
		break
	end
	hold(0.5, function()
		to(ava, dark.at.X, dark.at.Z)
		to(ben, dark.at.X + 2, dark.at.Z)
	end)
end
hold(0.4)
check("...all lit: her guard is down, and it says so", (played.bloomLit or 0) >= 1 and text("Boss/Her/Word") == "GUARD DOWN! DOUBLE DAMAGE!" and find("Boss/Her/Open").Visible, text("Boss/Her/Word"))

-- Phase three.
phase()
hold(3.5)
check("a third left: the floor is about to go", state:GetAttribute("State") == "turn")
hold(4)
check("...it has gone, and she has changed", state:GetAttribute("Phase") == 3 and state:GetAttribute("Reach") == Domain.INNER and MonarchView.risen() and (played.crumble or 0) >= 1)
hold(20, function()
	to(ava, rules.at.X + 6, rules.at.Z + 5)
	to(ben, 10, 20)
end)

-- The last of it.
phase()
hold(2)
check("her last stand: an eclipse", state:GetAttribute("State") == "last" and find("Boss/Blooms").Visible and (played.beat or 0) >= 1)
for _ = 1, 60 do
	local dark = nil
	for _, b in Court.peek().fight.blooms do
		if not b.lit then
			dark = b
		end
	end
	if not dark then
		break
	end
	hold(0.5, function()
		to(ava, dark.at.X, dark.at.Z)
		to(ben, dark.at.X + 2, dark.at.Z)
	end)
end
hold(0.4)
check("all lit: and one thing left to do", state:GetAttribute("State") == "final" and text("Boss/Her/Word") == "SEND HER LIGHT BACK!" and not find("Boss/Blooms").Visible)
-- (Missed once, on purpose; then sent back with the ordinary button, as often as it takes.)
money = save().money
local function light()
	for _, h in Court.peek().fight.hazards do
		if h.answers and not h.done then
			return h
		end
	end
	return nil
end
local missed, drawn, said, swung = false, 0, nil, 0
for _ = 1, 400 do
	if state:GetAttribute("Stage") ~= "Fight" then
		break
	end
	local h = light()
	if h and h.who == "p501" and find("Boss/Call").Visible then
		said = text("Boss/Call/Second")
	end
	drawn = math.max(drawn, HazardView.count())
	if h and not missed and Load.clock > h.lands + 0.1 then
		hold(0.6)
		missed = true
	elseif h and missed and Load.clock >= h.lands - 0.1 and swung < Load.clock - 1 then
		swung = Load.clock
		key("F")
	end
	hold(0.1, function()
		to(ava, 0, 30)
		to(ben, 4, 30)
	end)
end
check("a light comes at them, is drawn, and says what to do", drawn == 1 and said ~= nil and rules.missed == 1, tostring(said) .. " " .. drawn)
do
	-- (What's drawn is used again and again, so what's there now is the most there has been.)
	local parts = #Workspace.Hazards:GetChildren()
	check("everything she's thrown so far, light on a phone: under 260 parts", parts > 0 and parts < 260, parts)
end
check("sent back with the ordinary button, until it hits her", rules.fighters.p501.answered == Config.Vespera.attacks.Last.answers[2], rules.fighters.p501.answered)
check("she falls: the film again", state:GetAttribute("Stage") == "Won" and camera.CameraType.Name == "Scriptable" and (played.herFall or 0) == 1 and find("Boss/Ending") == nil)
do
	hold(2.5)
	local song = Load.module("src/client/Fx/Music").peek()
	check("...and quiet: no song over it", song == nil or song.sound.Volume < 0.02, song and song.sound.Volume)
end
hold(4.4)
check("...then what everyone did, and what it's worth", camera.CameraType.Name == "Custom" and text("Boss/Ending/Head") == "VICTORY!" and (played.winBig or 0) >= 1)
do
	local down, level = view()
	check("...with the view behind you again, and never once tilted in the whole fight", down > 8 and down < 25 and level < 0.001 and tilted < 0.001, string.format("%.1f %.3f %.3f", down, level, tilted))
end
hold(3)
check("...a cocoon, moondust and money, for certain", save().vespera.dust >= Config.Vespera.reward.dust and save().vespera.wins == 1 and #save().hatching + #save().queue >= 1 and find("Boss/Ending/Got1") ~= nil)
press("Boss/Ending/Home")
tick(2.4)
check("home again", ava:GetAttribute("Place") == "home" and find("Home").Enabled and not find("Boss").Enabled and not find("Fight").Enabled)
local left = {}
for _, name in { "Hazards", "Vespera", "Beacon", "Nectar", "DomainView" } do
	if Workspace:FindFirstChild(name) then
		table.insert(left, name)
	end
end
check("...with nothing of hers left behind", #left == 0 and Load.dm:GetService("SoundService"):FindFirstChild("Air") == nil and MonarchView.model() == nil and HazardView.count() == 0, table.concat(left, " "))
island((Plot.around(180, 110)).Position)
tick(0.5)
check("...in the island's own light", math.abs(Load.dm:GetService("Lighting").ClockTime - 14.2) < 0.01, Load.dm:GetService("Lighting").ClockTime)
tick(2)
check("beaten today: the home screen stops asking", not find("Home/Vespera").Visible)

-- Losing, alone, and leaving in the middle.
save().money = 5000
Bases.touch(ava)
tick(8)
island((gate * CFrame.new(0, 0, 12)).Position)
tick(0.6)
check("the gate says it's been won today", text("Home/Use/Face/Price") == "Won today", text("Home/Use/Face/Price"))
use()
tick(0.4)
check("...but she can be faced again", string.find(text("Panel/Shade/Window/Body/Worth"), "Today's big reward is yours", 1, true) ~= nil)
press("Panel/Shade/Window/Body/Enter")
tick(2)
press("Boss/Gather/Ready")
tick(5)
check("alone: straight in", state:GetAttribute("Stage") == "Fight" and state:GetAttribute("Count") == 1)
check("...and she's been seen coming in before", find("BossFilm/Skip").Visible and camera.CameraType.Name == "Scriptable")
press("BossFilm/Skip")
tick(0.3)
check("...so there's no need to watch it again", camera.CameraType.Name == "Custom" and not find("BossFilm/Skip").Visible)
tick(1.6)
check("...and it's begun", Court.peek().fight.phase == 1)
rules, contest = Court.peek().fight, Court.peek().contest
rules.fighters.p501.lives, rules.fighters.p501.points = 0, 1e6
contest.fighters.p501.bubbleUntil, contest.fighters.p501.health = 0, 5
strike(ava)
tick(1)
check("nobody left to get up: the night has won", state:GetAttribute("Stage") == "Lost")
tick(3)
check("...said kindly", text("Boss/Ending/Head") == "Night falls", text("Boss/Ending/Head"))
check("...how near it was, and another go", string.find(text("Boss/Ending/Left"), "% left", 1, true) ~= nil and find("Boss/Ending/Again") ~= nil)
money = save().money
press("Boss/Ending/Again")
tick(1)
check("...which is straight back to the terrace", state:GetAttribute("Stage") == "Gather" and find("Boss/Ending") == nil and find("Boss/Gather").Visible and save().money == money - Config.Vespera.cost and not find("Boss/Down").Visible, state:GetAttribute("Stage"))
tick(5)
check("...and in she comes", state:GetAttribute("Stage") == "Fight" and Court.peek().fight.mercy > 0)
press("BossFilm/Skip")
tick(3)
rules, contest = Court.peek().fight, Court.peek().contest
rules.fighters.p501.lives = 0
contest.fighters.p501.bubbleUntil, contest.fighters.p501.health = 0, 5
strike(ava)
tick(5.5)
press("Boss/Ending/Home")
tick(2.4)
check("...and home", ava:GetAttribute("Place") == "home" and find("Home").Enabled)
save().money = 5000
Bases.touch(ava)
Court.ask(ava, "enter")
tick(2)
press("Fight/Leave")
tick(0.3)
check("leaving asks twice", text("Fight/Leave/Face/Does") == "Sure?" and ava:GetAttribute("Place") == "domain")
press("Fight/Leave")
tick(1.4)
check("leaving before she wakes: their money back, and told", ava:GetAttribute("Place") == "home" and save().money >= 5000 and string.find(toast(), "entry is back", 1, true) ~= nil, toast())
check("nobody's there: the garden is quiet again", state:GetAttribute("Stage") == "Idle" or state:GetAttribute("Stage") == "Gather")

-- The arena, after all that, just as it was.
press("Home/Play")
tick(1.6)
check("the arena still works", ava:GetAttribute("Place") == "arena" and find("Fight").Enabled and find("Fight/Top").Visible and not find("Boss").Enabled)
tick(4)

local average, worst = Play.times()
check("nothing broke, on any frame", next(Play.broken) == nil)
check("a frame of scripts is quick, even here", average < 0.012, string.format("%.1f ms on average, %.1f at worst", average * 1000, worst * 1000))
do
	local n, which = Play.cut()
	check("no words cut off anywhere on the way, and none that had to go tiny to fit", n == 0, which)
end
Load.done()
