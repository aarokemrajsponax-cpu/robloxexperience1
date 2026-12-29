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
local Products = Load.module("src/shared/Products")
local SidekickView = Load.module("src/client/Views/SidekickView")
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
	-- (The one they had was left hanging in the air by their front door, once.)
	local drawn = Workspace:FindFirstChild("CocoonModels")
	check(how .. ": and no cocoon of the round's come along", drawn == nil or #drawn:GetChildren() == 0, drawn and #drawn:GetChildren())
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

-- Bandit, once he's theirs (the Starter Pack): he drops in beside them, on the other side from their pet, keeps
-- up with them, flips when they get hold of a cocoon, and goes when he's sent.
local function at()
	return ava.Character.HumanoidRootPart.CFrame.Position
end
-- (He's only drawn when he's near enough to see.)
local function near()
	Workspace.CurrentCamera.CFrame = CFrame.lookAt(at() + Vector3.new(0, 8, 14), at())
end
local function theirs()
	local h = SidekickView.peek(ava)
	return h, if h then (h.at - at()) * Vector3.new(1, 0, 1) else nil
end
check("nobody has him who hasn't got the pack", theirs() == nil and Workspace:FindFirstChild("Sidekicks") == nil)
Play.stand(Plot.Arrive)
near()
tick(0.2)
server(function()
	Load.module("src/server/Services/Bases").grant(ava, Products.byId.Pack)
end)
tick(0.2)
local h, gap = theirs()
check("the pack: he drops in out of the air", h ~= nil and h.came > 0 and h.view.rig.root.CFrame.Position.Y > at().Y + 2, h and (tostring(h.came) .. " " .. tostring(h.view.rig.root.CFrame.Position) .. " " .. tostring(at())))
tick(2)
h, gap = theirs()
check("...lands beside them", h.came == 0 and gap.Magnitude < 7 and math.abs(h.view.rig.root.CFrame.Position.Y - at().Y) < 5, tostring(gap))
check("...with his scarf on, and theirs round their neck", count("ScarfEnd") >= 10 and ava.Character:FindFirstChild("StyleScarf") ~= nil, count("ScarfEnd"))
Play.stand(Plot.Arrive + Vector3.new(0, 0, 14))
near()
tick(1.5)
local _, after = theirs()
check("...keeps up", after.Magnitude < 7, tostring(after))
tick(8)
check("...and plays with his coin when they stand still", h.toss > 0, h.toss)
before = worn()

-- And back up again afterwards: everything as it should be.
match, contest, me = up()
check("back in a round: one weapon, not two", weapons(ava.Character) == 1, weapons(ava.Character))
near()
tick(1)
near()
tick(0.1)
h = theirs()
local flips = h and h.flip
ava.Character:SetAttribute("Holding", "Rare")
tick(0.2)
check("...he's there in the arena too, and flips when they get one", h ~= nil and h.flip > flips and count("Bandit") == 1, count("Bandit"))
ava.Character:SetAttribute("Holding", nil)
tick(0.2)
check("...the Loot Bag's in their hand", ava.Character:GetAttribute("Weapon") == "Loot" and weapons(ava.Character) == 1, tostring(ava.Character:GetAttribute("Weapon")))
ava:SetAttribute("Sidekick", nil)
tick(0.2)
check("...and he goes when he's sent home, all of him", theirs() == nil and count("Bandit") == 0)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
