-- The owner's pokes and the twists: the real client against the real server. Only the owner can; each of them on the
-- island, in a battle and in Vespera's garden, seen at once and gone without a trace; everybody's paid the same,
-- once; no twist stays on anybody, wherever they go meanwhile. lune run tests/pokes.luau [touch]
local Load = require("./load")
local Config = Load.module("src/shared/Config")
Config.Owner.userId = 501
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.step, save.money, save.won, save.opened, save.rides, save.reached = 0, 9000, 5, 6, 5, 9
	save.nextPet, save.seen = 4, 5000
	save.orin.snatched, save.orin.toured, save.orin.met = true, true, true
	Load.saves["501"] = save
end
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 5 * 3600 - 5000
local Play = require("./play")
local check, Instance, Vector3 = Load.check, Load.Instance, Load.Vector3
local Workspace, Storage = Load.dm:GetService("Workspace"), Load.dm:GetService("ReplicatedStorage")
local Bases, Pokes = Load.module("src/server/Services/Bases"), Load.module("src/server/Services/Pokes")
local Shows, Court = Load.module("src/server/Services/Shows"), Load.module("src/server/Services/Court")
local Motion, Plot = Load.module("src/server/Motion"), Load.module("src/shared/Plot")
local Home, PokeView = Load.module("src/client/Controllers/Home"), Load.module("src/client/Views/PokeView")
local ava, tick, find, press, save, phase, untilPhase = Play.ava, Play.tick, Play.find, Play.press, Play.save, Play.phase, Play.untilPhase
local S = Config.Shows
local party = Storage:WaitForChild("Party")

-- An R15 body's own sizes, as odd as somebody's might be.
local SIZES = { BodyHeightScale = 1.03, BodyWidthScale = 0.87, BodyDepthScale = 0.93, HeadScale = 0.97 }
local function dress(character)
	local h = character:FindFirstChildOfClass("Humanoid")
	for name, v in SIZES do
		local n = Instance.new("NumberValue")
		n.Name, n.Value = name, v
		n.Parent = h
	end
	return character
end
local function size(p, name)
	return p.Character:FindFirstChildOfClass("Humanoid"):FindFirstChild(name).Value
end
local function own(p)
	for name, v in SIZES do
		if size(p, name) ~= v then
			return false, name .. " " .. size(p, name)
		end
	end
	return true
end
dress(ava.Character)
local function join(name, id)
	local p = Instance.new("Player")
	p.Name, p.DisplayName, p.UserId = name, name, id
	p.Character = dress(Play.character())
	p.Character.Name = name
	table.insert(Load.players, p)
	Load.joined:Fire(p)
	return p
end
local function put(p, at)
	p.Character:PivotTo(Load.CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[p].track, at)
end
local function ask(who, about)
	Bases.more.owner(who, about)
end
local function poke(id, all)
	ask(ava, { act = "poke", id = id, all = all })
end
local function drawn()
	local f = Workspace:FindFirstChild("Pokes")
	return if f then #f:GetDescendants() else 0
end
local function speed(p)
	return p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed
end

local bo = join("Bo", 777)
tick(8)
for _ = 1, 40 do
	if not Home.calm() then
		tick(0.5)
	end
end
check("at home, both of them, with nothing going on", Home.atHome() and Home.calm() and bo:GetAttribute("Place") == "home")
put(ava, Plot.CENTRE + Vector3.new(0, 0.4, 62))
put(bo, Plot.CENTRE + Vector3.new(14, 0.4, 62))
Bases.peek().homes[bo].landed = true
bo.Character.HumanoidRootPart.Anchored = false
tick(1)
local root = ava.Character.HumanoidRootPart
local GRAVITY, PACE, BO = Workspace.Gravity, speed(ava), speed(bo)

---------------------------------------------------------------------------------------------------
-- Who can, and how often
---------------------------------------------------------------------------------------------------
ask(bo, { act = "poke", id = "Boom" })
tick(0.3)
check("somebody else can't", drawn() == 0)
for _, bad in { "Nope", 5, {}, "__index" } do
	poke(bad)
end
poke(nil)
tick(0.3)
check("...and only what there is", drawn() == 0)
local told = 0
local news = Load.signalOf(Storage:FindFirstChild("News", true), "OnClientEvent"):Connect(function(e)
	if e.kind == "poke" then
		told += 1
	end
end)
poke("Boom")
poke("Boom")
tick(0.2)
check("the owner's: there at once, and a double tap's only one", drawn() > 0 and told == 1, told .. ", " .. drawn())
tick(4)
check("...and gone", drawn() == 0, drawn())
news:Disconnect()

---------------------------------------------------------------------------------------------------
-- Every one of them, wherever they are
---------------------------------------------------------------------------------------------------
local IDS = {}
for id, p in S.Pokes do
	table.insert(IDS, id)
	if p.twist then
		p.seconds = 7 -- (a minute each is a long time to sit through)
	end
end
table.sort(IDS, function(a, b)
	return S.Pokes[a].order < S.Pokes[b].order
end)
local function heads() -- (the computer players', as they are)
	local list = {}
	for _, m in Workspace.ComputerPlayers:GetChildren() do
		for _, d in m:GetDescendants() do
			if d:IsA("Weld") and d.Part0 and d.Part0.Name == "Head" then
				table.insert(list, tostring(d.C0) .. tostring(d.Part1.Size))
			elseif d.Name == "Head" and d:IsA("BasePart") then
				table.insert(list, tostring(d.Size))
			elseif d:IsA("Motor6D") and d.Name == "Neck" then
				table.insert(list, tostring(d.C1))
			end
		end
	end
	table.sort(list)
	return table.concat(list, " ")
end
local most = 0
do
	local bad, late, left = {}, {}, {}
	for _, id in IDS do
		root.AssemblyLinearVelocity = Vector3.zero
		poke(id)
		tick(0.2)
		local n = 0
		for _, d in if Workspace:FindFirstChild("Pokes") then Workspace.Pokes:GetDescendants() else {} do
			n += if d:IsA("BasePart") then 1 else 0
			if d:IsA("BasePart") and (d.CanCollide or d.CanTouch or d.CanQuery and d.CanCollide) then
				bad[id .. " can be bumped into"] = true
			end
		end
		most = math.max(most, n)
		if n == 0 then
			table.insert(late, id)
		end
		tick(S.Pokes[id].seconds + 0.6)
		local why = if drawn() ~= 0 then "parts" elseif party:GetAttribute("Twist") ~= nil then "twist" elseif Workspace.Gravity ~= GRAVITY then "gravity"
			elseif not own(ava) or not own(bo) then "size" elseif bo.Character.HumanoidRootPart.Anchored then "ice"
			elseif speed(ava) ~= PACE or speed(bo) ~= BO then "speed" else nil
		if why then
			table.insert(left, id .. ": " .. why)
		end
	end
	local all = {}
	for k in bad do
		table.insert(all, k)
	end
	check("each of them's there at once, at home", #late == 0, table.concat(late, ", "))
	check("...and leaves nothing behind", #left == 0, table.concat(left, ", "))
	check("...and nothing of it's in anybody's way", #all == 0, table.concat(all, ", "))
end
check("none of them's too much for a phone", most <= 340, most)

---------------------------------------------------------------------------------------------------
-- What each does to people
---------------------------------------------------------------------------------------------------
root.AssemblyLinearVelocity = Vector3.zero
-- (Even in the body they've just fought in.)
ava.Character:SetAttribute("Fighter", "p501")
poke("Dance")
tick(1)
local arm = ava.Character.Torso["Right Shoulder"]
local up = arm.Transform
tick(0.3)
check("everybody dances", arm.Transform ~= up and up ~= Load.CFrame.new())
tick(9)
ava.Character:SetAttribute("Fighter", nil)
root.AssemblyLinearVelocity = Vector3.zero
poke("Launch")
tick(0.1)
check("thrown sky high, and they float down", root.AssemblyLinearVelocity.Y > 80 and Workspace.Gravity < GRAVITY / 2, tostring(root.AssemblyLinearVelocity))
tick(5.5)
check("...and weigh what they did", Workspace.Gravity == GRAVITY)
root.AssemblyLinearVelocity = Vector3.zero
Load.roof = {}
poke("Launch")
tick(0.1)
check("...only a hop, with a roof over them", root.AssemblyLinearVelocity.Y > 20 and root.AssemblyLinearVelocity.Y < 40 and Workspace.Gravity == GRAVITY, tostring(root.AssemblyLinearVelocity))
Load.roof = nil
tick(5.5)

local a, b = save().money, Bases.peek().homes[bo].save.money
poke("Coins")
local got, his = save().money - a, Bases.peek().homes[bo].save.money - b
check("money for everybody, the same for each", got == S.Pokes.Coins.pay and his == got, got .. " " .. his)
poke("Coins")
check("...once", save().money - a == got)
tick(11)

poke("Freeze")
local held = root.Anchored and bo.Character.HumanoidRootPart.Anchored
tick(1.5)
check("ice: nobody can move", held and root.Anchored)
tick(0.8)
check("...for two seconds", not root.Anchored and not bo.Character.HumanoidRootPart.Anchored and not Bases.frozen(bo))
tick(3)
Bases.freeze(bo, true)
poke("Freeze")
tick(3)
check("...but whoever the owner was holding already stays held", Bases.frozen(bo) and bo.Character.HumanoidRootPart.Anchored)
Bases.freeze(bo, false)
tick(2)

local function near(x, y)
	return math.abs(x - y) < 1e-4
end
local W = S.Twists
for _, id in { "Heads", "Moon", "Fast", "Tiny", "Huge" } do
	S.Pokes[id].seconds = 12
end
poke("Fast")
tick(0.3)
check("fast: everybody is, and the server knows", near(speed(ava), PACE * W.fast.run) and near(speed(bo), BO * W.fast.run) and Bases.quick == W.fast.run)
put(bo, Plot.CENTRE + Vector3.new(14, 0.4, 62))
do
	-- (As fast as that takes them, for two seconds, the server doesn't pull them back.)
	local r, from = bo.Character.HumanoidRootPart, 0
	tick(2, function(dt)
		from += Config.Economy.homeRun[2] * W.fast.run * 0.97 * (dt or 0.05)
		r.CFrame = Load.CFrame.new(Plot.CENTRE + Vector3.new(14 + from, 3.4, 62))
	end)
	check("...and nobody's pulled back for it", math.abs(r.CFrame.Position.X - Plot.CENTRE.X - 14 - from) < 1, r.CFrame.Position.X - Plot.CENTRE.X)
end
poke("Tiny")
tick(0.3)
check("tiny, instead: one twist at a time", party:GetAttribute("Twist") == "tiny" and near(speed(ava), PACE) and near(size(bo, "BodyHeightScale"), SIZES.BodyHeightScale * W.tiny.size) and near(size(bo, "HeadScale"), SIZES.HeadScale * W.tiny.size))
poke("Huge")
tick(0.3)
check("...and then huge: from their own size, not from tiny", near(size(bo, "BodyWidthScale"), SIZES.BodyWidthScale * W.huge.size) and near(size(ava, "BodyDepthScale"), SIZES.BodyDepthScale * W.huge.size))
-- A new body in the middle of it, somebody who joins, and somebody who's off up to a battle.
local old = bo.Character
bo.Character = dress(Play.character())
Load.signalOf(bo, "CharacterAdded"):Fire(bo.Character)
old:Destroy()
tick(0.3)
check("a new body in the middle of it has it once", near(size(bo, "BodyHeightScale"), SIZES.BodyHeightScale * W.huge.size), size(bo, "BodyHeightScale"))
local cy = join("Cy", 778)
tick(0.5)
check("...so does whoever joins", near(size(cy, "BodyHeightScale"), SIZES.BodyHeightScale * W.huge.size) or cy:GetAttribute("Place") ~= "home", size(cy, "BodyHeightScale"))
bo:SetAttribute("Place", "arena")
tick(0.2)
check("...and up in a battle they're the size they were: only their head's big", near(size(bo, "BodyHeightScale"), SIZES.BodyHeightScale) and near(size(bo, "HeadScale"), SIZES.HeadScale * W.huge.head), size(bo, "HeadScale"))
bo:SetAttribute("Place", "home")
tick(0.2)
table.remove(Load.players, table.find(Load.players, cy))
Load.left:Fire(cy)
tick(13)
check("it ends for everybody", own(ava) and own(bo) and party:GetAttribute("Twist") == nil and drawn() == 0)

-- The owner's own powers, together with one.
ask(ava, { act = "power", what = "size", value = 2 })
tick(0.3)
poke("Huge")
tick(0.3)
check("the owner's already another size of their own: not both", own(ava) and near(size(bo, "BodyHeightScale"), SIZES.BodyHeightScale * W.huge.size))
ask(ava, { act = "power", what = "size", value = 1 })
tick(13)
check("...and that ends too", own(ava) and own(bo))

---------------------------------------------------------------------------------------------------
-- Shows bring them too
---------------------------------------------------------------------------------------------------
for _, x in { { "Disco", "heads" }, { "Candy", "fast" }, { "Galaxy", "moon" } } do
	Shows.begin(x[1], Workspace:GetServerTimeNow() - S.intro - 1, 4)
	tick(0.5)
	check(x[1] .. " brings its twist", party:GetAttribute("Twist") == x[2] and (x[2] ~= "moon" or Workspace.Gravity < GRAVITY / 2), tostring(party:GetAttribute("Twist")))
	if x[2] == "fast" then
		poke("Heads")
		tick(0.3)
		check("...a poke goes before it", party:GetAttribute("Twist") == "heads" and near(speed(ava), PACE))
		tick(12.5)
		check("...and then it's back", party:GetAttribute("Twist") == "fast" and near(speed(ava), PACE * W.fast.run))
	end
	Shows.stop()
	tick(1.5)
	check("...and takes it away again", party:GetAttribute("Twist") == nil and Workspace.Gravity == GRAVITY and own(ava) and near(speed(ava), PACE))
end

---------------------------------------------------------------------------------------------------
-- On every server
---------------------------------------------------------------------------------------------------
Load.passed = {}
poke("Boom", true)
tick(0.2)
local m = Load.passed[1] and Load.passed[1].message
check("on every server: here, and told to the others", drawn() > 0 and #Load.passed == 1 and m.act == "poke" and m.id == "Boom" and type(m.seed) == "number", #Load.passed)
tick(4)
Load.passOn(Load.passed[1].topic, { act = "poke", id = "Confetti", seed = 77, who = 501, from = "elsewhere" })
tick(0.2)
check("...and one from somewhere else goes off here", drawn() > 0)
local fine = true
for _, bad in { { id = "Nope", seed = 1 }, { id = "Boom", seed = 0 / 0 }, { id = "Boom", seed = "x" }, { id = {}, seed = 1 } } do
	fine = fine and Pokes.go(bad.id, bad.seed, "who") == false
end
check("...nothing that makes no sense", fine)
tick(10)

---------------------------------------------------------------------------------------------------
-- In a battle, and in her garden
---------------------------------------------------------------------------------------------------
S.Pokes.Huge.seconds = 40
poke("Huge")
tick(0.3)
check("huge, and off to a battle", near(size(ava, "BodyHeightScale"), SIZES.BodyHeightScale * W.huge.size))
press("Home/Play")
tick(2.5)
check("...their own size up there, and nothing of the island's comes along", ava:GetAttribute("Place") == "arena" and near(size(ava, "BodyHeightScale"), SIZES.BodyHeightScale) and drawn() == 0, size(ava, "BodyHeightScale"))
tick(40)
for _, id in { "Heads", "Moon", "Fast", "Tiny", "Huge" } do
	S.Pokes[id].seconds = 6
end
untilPhase("Look", 60)
untilPhase("Fight", 12)
poke("Heads")
tick(0.4)
local bot = Workspace.ComputerPlayers:GetChildren()[1]
check("big heads: the computer players' too, and only their heads", bot ~= nil and bot.Head.Size.Y > bot.Torso.Size.Y * 0.9 and near(size(ava, "HeadScale"), SIZES.HeadScale * W.heads.head) and near(size(ava, "BodyHeightScale"), SIZES.BodyHeightScale), bot and tostring(bot.Head.Size))
tick(8)
-- All of them, one on top of another. (`where`: with nobody hurt, moved or let go of what they had by any of it.)
local function every(where)
	local was, late = heads(), {}
	local bots = #Workspace.ComputerPlayers:GetChildren()
	for _, id in IDS do
		local n = drawn()
		poke(id)
		tick(0.2)
		if drawn() == 0 or (drawn() == n and not S.Pokes[id].twist) then
			table.insert(late, id)
		end
		tick(0.2)
	end
	tick(11)
	check("every one of them " .. where .. ", there at once", #late == 0, table.concat(late, ", "))
	check("...and nothing's left of it", drawn() == 0 and party:GetAttribute("Twist") == nil and own(ava) and Workspace.Gravity == GRAVITY and (bots ~= #Workspace.ComputerPlayers:GetChildren() or heads() == was), drawn())
end
every("in a battle")
poke("Launch")
tick(0.1)
check("...and nobody's thrown, or weighs any less, up there", Workspace.Gravity == GRAVITY)
local was = ava.Character.HumanoidRootPart.Anchored
poke("Freeze")
check("...or held", ava.Character.HumanoidRootPart.Anchored == was and not Bases.frozen(ava))
tick(6)

-- (Her garden: straight there, as if the elevator went on.)
ava:SetAttribute("Place", "domain")
tick(0.3)
check("somewhere else: none of it comes along", drawn() == 0)
every("in her garden")
ava:SetAttribute("Place", "arena")
tick(0.3)

-- (Somebody leaves with one still on.)
S.Pokes.Huge.seconds = 8
poke("Huge")
tick(0.4)
table.remove(Load.players, table.find(Load.players, bo))
Load.left:Fire(bo)
tick(9)
check("somebody leaves in the middle of one: over all the same", party:GetAttribute("Twist") == nil and drawn() == 0 and own(ava))
local n = 0
for what in Play.broken do
	n += 1
	print("  broke: " .. string.sub(what, 1, 300))
end
check("nothing went wrong in any of it", n == 0, n)
Load.done()
