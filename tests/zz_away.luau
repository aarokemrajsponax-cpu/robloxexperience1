-- The owner's shows for somebody who isn't on the island: in the middle of a round in each arena, waiting on the
-- stand, and in Vespera's Domain, before she comes and while she's there. The real client against the real server,
-- frame by frame. lune run tests/showsaway.luau [touch]
local Load = require("./load")
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.step, save.money, save.won, save.opened, save.rides, save.reached = 0, 90000, 5, 6, 40, 9
	save.pets = { { uid = 1, id = "lion", level = 3 }, { uid = 2, id = "lamb", level = 1 }, { uid = 3, id = "swan", level = 2 } }
	save.nextPet, save.seen = 4, 5000
	save.orin.snatched, save.orin.toured, save.orin.met = true, true, true
	Load.saves["501"] = save
end
-- (One in the morning in New York: the gate's shut for two hours yet.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 5 * 3600 - 5000
local Play = require("./play")
local check, played = Load.check, Load.played
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Workspace, Storage, Lighting = Load.dm:GetService("Workspace"), Load.dm:GetService("ReplicatedStorage"), Load.dm:GetService("Lighting")
local Config, Room, Domain = Load.module("src/shared/Config"), Load.module("src/shared/Room"), Load.module("src/shared/Domain")
local Shows, Server = Load.module("src/shared/Shows"), Load.module("src/server/Services/Shows")
local ShowView, ShowScene, TitanView = Load.module("src/client/Views/ShowView"), Load.module("src/client/Controllers/ShowScene"), Load.module("src/client/Views/TitanView")
local Mood, Home = Load.module("src/client/Views/Mood"), Load.module("src/client/Controllers/Home")
local Round, Bases, Motion = Load.module("src/server/Services/RoundService"), Load.module("src/server/Services/Bases"), Load.module("src/server/Motion")
local Court = Load.module("src/server/Services/Court")
local Effects, Strikes = Load.module("src/client/Fx/Effects"), Load.module("src/client/Fx/Strikes")
local ava, camera, tick, find, press, save = Play.ava, Play.camera, Play.tick, Play.find, Play.press, Play.save
local S = Config.Shows

---------------------------------------------------------------------------------------------------
-- What's on the screen, and where they are
---------------------------------------------------------------------------------------------------
local function title()
	local f = find("Billing"):FindFirstChild("Title", true)
	local t = f and f:FindFirstChild("Name")
	return t and t.Text or ""
end
local function line()
	return find("Fight/Top/Line").Text
end
local function feet()
	return ava.Character.HumanoidRootPart.CFrame.Position - Vector3.new(0, 3, 0)
end
local function put(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	local rider = Round.peek().riders.p501
	if rider then
		Motion.placed(rider.track, at)
	end
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local function now()
	return Shows.now(Workspace:GetServerTimeNow(), if ava:GetAttribute("Place") == "arena" then Room.map else ava:GetAttribute("Place"))
end
local function begin(id, seed, already)
	return Server.begin(id, Workspace:GetServerTimeNow() + 0.5 - (already or 0), seed or 4)
end
-- Till the show's got to `to`. (The camera's theirs the whole time.)
local taken = false
local function to_(to, each)
	for _ = 1, 4000 do
		local plan, t = now()
		if not plan or t >= to then
			return
		end
		tick(0.05)
		-- (Who won a round has a film of its own.)
		taken = taken or ShowScene.filming() or (camera.CameraType.Name == "Scriptable" and Play.phase() ~= "Results")
		if each then
			each(t)
		end
	end
end
local function mutated(what)
	local n = 0
	for _, p in save().pets do
		n += if p.mutation == what then 1 else 0
	end
	return n
end
local function lit()
	local n, labels = 0, 0
	for _, f in if Workspace:FindFirstChild("Show") then Workspace.Show:GetChildren() else {} do
		if f.Name == "Light" then
			n += 1
			labels += if f.Here.Enabled then 1 else 0
		end
	end
	return n, labels
end
local function sky()
	local f = Workspace:FindFirstChild("Show")
	for _, k in if f then f:GetChildren() else {} do
		if S.Acts[k.Name] then
			return k
		end
	end
	return nil
end
local function light(name)
	local m = Mood.LIGHTS[name]
	return math.abs(Lighting.Brightness - m.bright) + math.abs(Lighting.Ambient.R - m.ambient.R) + math.abs(Lighting.Ambient.B - m.ambient.B)
end
local words = {}
local word = Effects.word
Effects.word = function(text, ...)
	words[text] = true
	return word(text, ...)
end
-- (The coins they're paid for, as the server pays them.)
local paid = 0
local pay = Bases.show
Bases.show = function(player, kind, e)
	paid += if player == ava and kind == "caught" then 1 else 0
	return pay(player, kind, e)
end
local nearest = math.huge -- how close anything of a giant's comes to the middle
local function giants()
	for _, g in TitanView.list() do
		local gap = g.at.Position - Shows.middle(ShowView.where())
		nearest = math.min(nearest, Vector3.new(gap.X, 0, gap.Z).Magnitude)
	end
end

tick(8)
for _ = 1, 40 do
	if not Home.calm() then
		tick(0.5)
	end
end

---------------------------------------------------------------------------------------------------
-- The plan's the same everywhere but for where things are, and that's somewhere they can be got to
---------------------------------------------------------------------------------------------------
do
	local Nav = Load.module("src/shared/Nav")
	local was = Room.map
	local off, late, near, some = nil, nil, 0, 0
	for _, id in { "Mega", "Admin", "Clash" } do
		for seed = 1, 4 do
			local home = Shows.plan(id, seed, "home")
			for _, place in { "Garden", "Observatory", "Oasis", "domain" } do
				local plan = Shows.plan(id, seed, place)
				if place ~= "domain" then
					Room.use(place)
				end
				for k, act in plan.acts do
					local same = {}
					for _, l in act.lights do
						if not l.wait then
							table.insert(same, l)
						end
					end
					local mine = home.acts[k]
					late = if act.kind ~= mine.kind or #same ~= #mine.lights then place .. " " .. id .. " " .. k else late
					for n, l in same do
						late = if mine.lights[n].at ~= l.at or mine.lights[n].kind ~= l.kind then place .. " " .. id .. " " .. k else late
					end
					for _, what in { act.lights, act.coins } do
						for _, x in what do
							some += 1
							if x.wait then
								off = if Shows.waiting(place, x.spot) then off else place .. " waiting " .. tostring(x.spot)
							elseif place == "domain" then
								local at = x.spot - Domain.CENTRE
								local out = Vector3.new(at.X, 0, at.Z).Magnitude + (if what == act.lights then S.reach else 0)
								off = if out > Domain.INNER or math.abs(at.Y) > 0.5 then "domain " .. tostring(at) else off
							else
								local high, shut = Room.ground(x.spot.X, x.spot.Z)
								local path = if some % 5 == 0 then Nav.path(Room.Arrivals[1], x.spot) else nil
								local last = if path then path[#path] else x.spot
								if shut or math.abs(high - x.spot.Y) > 0.3 or (last - x.spot).Magnitude > 4.5 then
									off = place .. " " .. tostring(x.spot)
								end
							end
						end
					end
					for _, l in act.loose do
						local at = l.spot - Shows.middle(place)
						near += if place == "domain" and Vector3.new(at.X, 0, at.Z).Magnitude < Domain.RADIUS + 30 then 1 else 0
					end
				end
			end
		end
	end
	Room.use(was)
	check("every light and coin is on open ground that can be got to, in every place", off == nil and some > 2000, off or some)
	check("...at the same moments as on the island", late == nil, late)
	check("...and nothing falls near Vespera's floor", near == 0, near)
end

---------------------------------------------------------------------------------------------------
-- In a round, in each arena
---------------------------------------------------------------------------------------------------
local order = { "Garden", "Observatory", "Oasis" }
local first = Round.peek().number
Round.mapFor = function(n)
	return order[math.clamp(n - first, 1, 3)]
end
press("Home/Play")
tick(2.5)
check("a round", Play.untilPhase("Look", 25) and Play.untilPhase("Fight", 15) and Room.map == "Garden", Room.map)
tick(3)
local own = light("Garden")
begin("Thunder")
local titled = {}
local function watch()
	titled[title()] = true
	giants()
end
to_(S.beat + 3, watch)
check("a storm comes over the Garden, with them in the middle of a round", sky() ~= nil and sky().Name == "Thunder" and ShowView.air() ~= nil and ava:GetAttribute("Place") == "arena" and Play.phase() == "Fight")
check("...what it's called goes up, small and quick, and nobody's camera is taken", titled.THUNDERSTORM and not taken and title() == "" and find("Billing"):FindFirstChild("Rush", true) == nil)
local dim = light("Garden")
check("...and the light turns, with everybody in it as easy to see as before", own < 0.05 and dim > 0.1 and Lighting.Ambient.G > 0.35 and Lighting.Brightness > 1.9, dim .. " " .. Lighting.Brightness)
to_(S.intro + 5, watch)
local n, labels = lit()
for _, f in Workspace.Show:GetChildren() do if f.Name == "Light" then print("L", f:GetChildren()[1].Name, f.Here.Enabled, f:FindFirstChildWhichIsA("BasePart", true).CFrame.Position) end end for _, l in (now()).acts[1].lights do if l.at < 20 then print(l.at, l.lands, l.spot, l.wait) end end error("x")
check("...there are lights to stand in", n == 3 and labels == 3, n .. " " .. labels)
check("...a giant, beyond the walls", #TitanView.list() == 1 and nearest > 110, nearest)
check("...and the quiet line says what they do", line() == "Stand in a light: your pet turns Shocked!", line())
local plan, t = now()
local mine = nil
for _, l in plan.acts[1].lights do
	mine = if not mine and not l.wait and l.lands > t + 1 and l.at < t then l else mine
end
put(mine.spot)
tick(0.3)
check("...in one: to stay put", line() == "Stay in the light!", line())
to_(mine.lands + 0.6, function(at)
	if at < mine.lands then
		put(mine.spot)
	end
end)
check("struck: their best pet's Shocked, up here as at home", mutated("Shocked") == 1, mutated("Shocked"))
local over = false
for text in words do
	over = over or string.find(text, "SHOCKED", 1, true) ~= nil
end
check("...and it says so over their head", over)
local worst = 0
to_(S.intro + 40, function()
	watch()
	local down = Workspace:FindFirstChild("Strikes")
	worst = math.max(worst, down and #down:GetChildren() or 0)
end)
check("...never more than a few on their way down at once", worst >= 1 and worst <= S.Away.strikes, worst)

-- Home, in the middle of it, and the last of it from there.
press("Fight/Leave")
tick(0.3)
press("Fight/Leave")
tick(3)
check("home again, and it's over the island", ava:GetAttribute("Place") == "home" and ShowView.where() == "home" and sky() ~= nil and not ShowScene.filming(), ShowView.where())
Server.stop()
tick(4)
check("...till it's over: nothing's left of it", sky() == nil and lit() == 0 and #TitanView.list() == 0 and ShowView.air() == nil)

-- Gold rain, from the stand first, and then in the round.
Load.legs = nil
press("Home/Play")
tick(3)
for _ = 1, 60 do
	if ava:GetAttribute("Place") ~= "arena" then
		tick(0.5)
	end
end
check("up again: the Observatory", Room.map == "Observatory" and ava:GetAttribute("Place") == "arena", Room.map)
begin("Gold", 12, S.intro)
tick(3)
if Play.phase() == "Break" then
	check("waiting on the stand: there are coins there for them", Shows.waiting(Room.map, feet()) and sky() ~= nil and Workspace.Show:FindFirstChild("Coin") ~= nil)
end
check("a round", Play.untilPhase("Fight", 60))
begin("Gold", 12, S.intro - 1)
paid = 0
tick(2)
local gold
plan, t = now()
for _, c in plan.acts[1].coins do
	gold = if not gold and not c.wait and c.at > t + 1 then c else gold
end
to_(gold.at - 0.1)
paid = 0
put(gold.spot)
tick(2)
-- (Whatever else came down by them in the meantime.)
local by = 0
for _, c in plan.acts[1].coins do
	by += if not c.wait and c.at <= gold.at + 1.9 and c.at > gold.at - S.coinStays and (c.spot - gold.spot).Magnitude <= S.coinReach then 1 else 0
end
check("gold rain in a round: a coin run through is theirs, once, however long they stand there", paid == by, paid .. " " .. by)
check("...and the line says what's going on", line() ~= "")
Server.stop()
tick(3.5)
check("...over: the Observatory's own light is back", sky() == nil and light("Observatory") < 0.03 and Workspace.Show:FindFirstChild("Coin") == nil, light("Observatory"))

-- The last seconds of a round, who won, and the next one: names keep out of the way.
to_(1e9)
for _ = 1, 400 do
	local left = Storage.Round:GetAttribute("EndsAt") - Workspace:GetServerTimeNow()
	if Play.phase() ~= "Fight" or left < 14 then
		break
	end
	tick(0.5)
end
begin("Admin", 4, S.beat - 1.5)
local loud = nil
for _ = 1, 900 do
	tick(0.05)
	taken = taken or (Play.phase() == "Fight" and ShowScene.filming())
	local left = Storage.Round:GetAttribute("EndsAt") - Workspace:GetServerTimeNow()
	if title() ~= "" then
		local p = Play.phase()
		loud = if p == "Results" or p == "Look" or (p == "Fight" and left < 9.9) then p .. " " .. left .. " " .. title() else loud
	end
	if Play.phase() == "Look" then
		break
	elseif find("Fight/Results").Visible and find("Fight/Results/Again/Face/Does").Text == "Play again" then
		press("Fight/Results/Again")
	end
end
check("nothing's called over a round's last seconds, nor over who won", loud == nil, loud)
check("the next round, in the Oasis: the same show, over that", Play.untilPhase("Fight", 40) and Room.map == "Oasis" and ShowView.where() == "Oasis" and sky() ~= nil, ShowView.where())
titled = {}
plan, t = now()
to_(plan.ends + 3, watch)
check("...each part says what it is", titled["GOLD RAIN"] or titled.GALAXY, table.concat((function()
	local all = {}
	for x in titled do
		table.insert(all, x)
	end
	return all
end)(), ", "))
to_(plan.over + 1)
tick(3)
check("...and when it's over it's over", sky() == nil and lit() == 0 and #TitanView.list() == 0)
check("...with the camera theirs from first to last", not taken)
if ava:GetAttribute("Place") == "arena" then
	press("Fight/Leave")
	tick(0.3)
	press("Fight/Leave")
	tick(3)
end
for _ = 1, 40 do
	if ava:GetAttribute("Place") ~= "home" or not Home.calm() then
		tick(0.5)
	end
end

---------------------------------------------------------------------------------------------------
-- Vespera's
---------------------------------------------------------------------------------------------------
Court.open(20)
tick(8)
Load.module("src/client/UI/GateMenu").ask("vespera", "enter")
tick(3)
local state = Storage.Vespera
check("in her Domain, before she comes", ava:GetAttribute("Place") == "domain", ava:GetAttribute("Place"))
local night = light("Night")
begin("Blizzard", 7, 3)
nearest = math.huge
to_(S.intro + 6, watch)
n, labels = lit()
check("a blizzard over her garden, and a light to stand in on the terrace", sky() ~= nil and ShowView.where() == "domain" and labels == 1 and n >= 2, n .. " " .. labels)
check("...it's still her night, with some of the cold in it", night < 0.05 and light("Night") > 0.02 and light("Night") < 0.5, light("Night"))
check("...the giant well away", nearest > 280, nearest)
plan, t = now()
mine = nil
for _, l in plan.acts[1].lights do
	mine = if not mine and l.wait and l.lands > t + 1 then l else mine
end
ava.Character:PivotTo(CFrame.new(mine.spot + Vector3.new(0, 3, 0)))
to_(mine.lands + 0.5)
check("...stood in, it does what it does", mutated("Frozen") >= 1, mutated("Frozen"))
press("Boss/Gather/Ready")
for _ = 1, 60 do
	if state:GetAttribute("Stage") ~= "Fight" then
		tick(0.5)
	end
end
tick(9)
begin("Blizzard", 7, S.intro + 4)
tick(1)
check("she comes: the sky's still there, and nothing on her floor but what's hers", state:GetAttribute("Stage") == "Fight" and sky() ~= nil and lit() == 0, state:GetAttribute("Stage"))
tick(12)
local down = nil
for _, s in if Workspace:FindFirstChild("Strikes") then Workspace.Strikes:GetDescendants() else {} do
	if s:IsA("BasePart") then
		local gap = s.CFrame.Position - Domain.CENTRE
		down = math.min(down or math.huge, Vector3.new(gap.X, 0, gap.Z).Magnitude)
	end
end
check("...what falls, falls far off", down == nil or down > Domain.RADIUS + 20, down)
Server.stop()
tick(8)
check("...and after it, her own light", sky() == nil and light("Night") < 0.03, light("Night"))

local cuts, all = Play.cut()
check("no words cut off", cuts == 0, all)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
