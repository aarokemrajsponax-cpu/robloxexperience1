-- Going from place to place: whatever somebody was doing in the arena, nothing of it comes home with them
-- (a weapon in the hand, silk round them, names and bars over people, a red edge, a cocoon, being frozen).
-- lune run tests/places.luau
local Play = require("./play")
local Load = Play.Load
local check, Vector3, Instance, CFrame = Load.check, Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Round = Load.module("src/server/Services/RoundService")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Tension = Load.module("src/client/Controllers/Tension")
local ava, tick, find, camera = Play.ava, Play.tick, Play.find, Play.camera

-- Somebody else who's here, a fighter to look at: Ben, dressed by hand as the server would.
local ben = Instance.new("Player")
ben.Name, ben.DisplayName, ben.UserId = "Ben", "Ben", 502
local function body()
	local m = ava.Character:Clone()
	m.Name = "Ben"
	local gone = {}
	for _, d in m:GetDescendants() do
		if d.Name == "Weapon" or d.Name == "Plate" then
			table.insert(gone, d)
		end
	end
	for _, d in gone do
		d:Destroy()
	end
	m.Parent = Workspace
	return m
end

local function server(f)
	Load.server = true
	f()
	Load.server = false
end
local function weapons(character)
	local n = 0
	for _, d in character:GetChildren() do
		n += if d.Name == "Weapon" then 1 else 0
	end
	return n
end
local function count(name)
	local n = 0
	for _, d in Workspace:GetDescendants() do
		n += if d.Name == name and (name ~= "Plate" or d.ClassName == "BillboardGui") then 1 else 0
	end
	return n
end

Play.stand(Plot.Arrive)
tick(9)
Play.snatch()
Play.stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(6)
Play.use()
tick(6)
Play.press("Reveal/Next")
tick(5)
Play.stand(Plot.Pad)
tick(8)

local function up()
	server(function()
		Load.module("src/server/Services/Bases").saveOf(ava).money = 5000
	end)
	Play.press("Home/Play")
	for _ = 1, 60 * 20 do
		local m = Round.peek().match
		if Play.phase() == "Fight" and m and m.contest.fighters.p501 then
			break
		end
		tick(0.05)
	end
	tick(1)
	local match = Round.peek().match
	return match, match.contest, match.contest.fighters.p501
end
local function leave()
	Play.press("Fight/Leave")
	tick(0.2)
	Play.press("Fight/Leave")
	tick(3)
end
local MARKS = { "Fighter", "Holding", "Weapon", "Health", "Out", "Bubble", "Boost", "BoostReady", "Power", "PowerEnds", "Shield", "Grip", "Decoy", "Freeze", "Glitch", "Stuck", "Slot1", "Slot2", "Slot3", "Slot4" }
-- (Everything there is on a body, by name.)
local function worn()
	local has = {}
	for _, d in ava.Character:GetDescendants() do
		local name = d.ClassName .. " " .. d.Name
		has[name] = (has[name] or 0) + 1
	end
	return has
end
local before = worn()
local function clean(how)
	local extra = {}
	for name, n in worn() do
		if n > (before[name] or 0) then
			table.insert(extra, name)
		end
	end
	check(how .. ": nothing on their body that wasn't there before", #extra == 0, table.concat(extra, ", "))
	local c = ava.Character
	local marks = {}
	for _, name in MARKS do
		if c:GetAttribute(name) ~= nil then
			table.insert(marks, name)
		end
	end
	check(how .. ": home", ava:GetAttribute("Place") == "home")
	check(how .. ": empty hands", weapons(c) == 0, weapons(c))
	check(how .. ": no marks of the round left on them", #marks == 0, table.concat(marks, ", "))
	check(how .. ": no silk, no bubbles, no ice", count("Wrap") == 0 and count("Ice") == 0 and count("Bubble") == 0, count("Wrap") .. " " .. count("Ice") .. " " .. count("Bubble"))
	check(how .. ": nobody has a name plate over them", count("Plate") == 0, count("Plate"))
	check(how .. ": nothing's after them", Tension.danger() == 0 and Tension.line(os.clock()) == nil and Tension.marked(os.clock()) == nil)
	check(how .. ": free to walk, at their own pace", not c.HumanoidRootPart.Anchored and c.HumanoidRootPart:FindFirstChild("PushForce") == nil)
end

-- Standing there with a weapon in hand.
local match, contest, me = up()
check("in a round: a weapon in hand", weapons(ava.Character) == 1)
server(function()
	ben.Character = body()
	ben.Character:SetAttribute("Fighter", "p502")
	ben.Character:SetAttribute("Weapon", "Storm")
	ben:SetAttribute("Place", "arena")
	table.insert(Load.players, ben)
end)
tick(0.5)
check("...and in everybody else's", weapons(ben.Character) == 1 and count("Plate") >= 2, weapons(ben.Character) .. " " .. count("Plate"))
leave()
-- (Ben went home as well.)
server(function()
	ben.Character:SetAttribute("Fighter", nil)
	ben.Character:SetAttribute("Weapon", nil)
	ben:SetAttribute("Place", "home")
end)
tick(0.5)
clean("leaving with a weapon in hand")
check("...and it's gone from the next one's hand too", weapons(ben.Character) == 0, weapons(ben.Character))
table.remove(Load.players, table.find(Load.players, ben))
ben.Character:Destroy()

-- Knocked out, and wound up in silk.
match, contest, me = up()
server(function()
	me.bubbleUntil = -1
	contest:harm("bot1", "p501", 500, 500, Load.clock, "Storm")
	match:settle()
end)
tick(0.7)
local copies = Workspace:FindFirstChild("Ragdolls")
check("knocked out: over they go, and the camera with them", copies ~= nil and #copies:GetChildren() == 1 and camera.CameraSubject ~= ava.Character.Humanoid)
tick(1.1)
check("...then in silk, and themselves again", #copies:GetChildren() == 0 and camera.CameraSubject == ava.Character.Humanoid)
check("knocked out: in silk", count("Wrap") >= 1 and ava.Character:GetAttribute("Out") == true, count("Wrap"))
leave()
clean("leaving while knocked out")

-- Gone in the middle of the tumble, and on fire.
match, contest, me = up()
server(function()
	for k = 1, 3 do
		contest.fighters.bot1.bubbleUntil = -1
		contest.fighters.bot1.outUntil = nil
		contest.fighters.bot1.health = 100
		contest:harm("p501", "bot1", 500, 500, Load.clock + k / 100, "Storm")
		match:settle()
	end
end)
tick(0.6)
local rootNow = ava.Character.HumanoidRootPart
check("three down without falling: on fire", rootNow:FindFirstChild("Hot") ~= nil)
server(function()
	me.bubbleUntil = -1
	contest:harm("bot2", "p501", 500, 500, Load.clock, "Storm")
	match:settle()
end)
tick(0.4)
check("...till they go down themselves", rootNow:FindFirstChild("Hot") == nil and #copies:GetChildren() >= 1)
leave()
tick(0.3)
clean("leaving in the middle of a tumble")
check("...with nobody left lying about, and the camera on them", #copies:GetChildren() == 0 and camera.CameraSubject == ava.Character.Humanoid)

-- With a cocoon, and somebody after it.
match, contest, me = up()
local id = next(match.things)
server(function()
	-- (Nobody else after it, for now.)
	table.clear(match.brains)
	contest:drop(contest.objects[id].holder or "", Load.clock)
	match.bodies.p501.place(match:objectAt(id), Vector3.new(0, 0, 1))
end)
tick(0.4)
server(function()
	contest.objects[id].lockout = {}
	contest:grab("p501", id, Load.clock)
end)
tick(1)
check("carrying one: both hands full", me.holding ~= nil and weapons(ava.Character) == 0, tostring(me.holding))
Tension.robbed(os.clock(), "bot2", "Mo", id)
leave()
clean("leaving with a cocoon in their hands")
check("...and the cocoon stayed in the round", contest.objects[id].holder ~= "p501")

-- In ice.
match, contest, me = up()
server(function()
	me.fresh = false
	contest:give("p501", "Freeze", Load.clock + 30)
end)
tick(0.6)
leave()
tick(1)
clean("leaving while frozen")

-- And back up again afterwards: everything as it should be.
match, contest, me = up()
check("back in a round: one weapon, not two", weapons(ava.Character) == 1, weapons(ava.Character))
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
