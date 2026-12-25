-- The real server scripts, start to finish: one player and five computer players play a round,
-- then two players, someone leaves, someone cheats.
local Load = require("./load")
local check = Load.check
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")

local base = Instance.new("Part")
base.Name = "Baseplate"
base.Parent = Workspace

Load.module("src/server/Main")
local Round = Load.module("src/server/Services/RoundService")
local Room = Load.module("src/shared/Room")
local Config = Load.module("src/shared/Config")

---------------------------------------------------------------------------------------------------
-- 1. The room
---------------------------------------------------------------------------------------------------
do
	local arena = Workspace:FindFirstChild("Arena")
	check("the arena is built, and a new place's baseplate is out of the way", arena ~= nil and Workspace:FindFirstChild("Baseplate") == nil)
	-- The built blocks match the numbers everything else goes by.
	local solid = {}
	for _, p in arena:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Mover" and p.Name ~= "Air" and not string.find(p.Name, "^Secret") then
			table.insert(solid, { cf = p.CFrame, size = p.Size, reach = p.Size.Magnitude / 2, at = p.CFrame.Position, name = p.Name })
		end
	end
	local function top(x, z)
		local high, name = -math.huge, ""
		for _, p in solid do
			if (x - p.at.X) ^ 2 + (z - p.at.Z) ^ 2 <= p.reach * p.reach then
				-- (Down a vertical line, in the part's own space.)
				local at, down = p.cf:PointToObjectSpace(Vector3.new(x, 60, z)), p.cf:VectorToObjectSpace(Vector3.new(0, -1, 0))
				local lo, hi, hit = 0, 200, true
				for _, axis in { "X", "Y", "Z" } do
					local half, a, d = p.size[axis] / 2, at[axis], down[axis]
					if math.abs(d) < 1e-6 then
						hit = hit and math.abs(a) <= half
					else
						local t1, t2 = (-half - a) / d, (half - a) / d
						lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
					end
				end
				if hit and lo <= hi and 60 - lo > high then
					high, name = 60 - lo, p.name
				end
			end
		end
		return high, name
	end
	local worst, where = 0, ""
	for x = -85, 85, 6 do
		for z = -85, 85, 6 do
			local h, shut = Room.ground(x, z)
			local real, name = top(x, z)
			-- (Something too tall to climb only has to be too tall to climb.)
			local off = if shut and h >= 10 then math.max(0, h - 3 - real) else math.abs(real - h)
			if off > worst then
				worst, where = off, x .. "," .. z .. " " .. name .. " " .. h
			end
		end
	end
	check("the built arena is as high everywhere as the numbers say (ramps included)", worst < 0.75, worst .. " at " .. where)
	local spawns, count, parts = 0, { Pad = 0, Portal = 0, Station = 0 }, 0
	for _, p in arena:GetDescendants() do
		spawns += if p:IsA("SpawnLocation") then 1 else 0
		parts += if p:IsA("BasePart") then 1 else 0
		for name in count do
			count[name] += if p:GetAttribute(name) then 1 else 0
		end
	end
	check("one place to appear, on the stand", spawns == 1)
	check("four launch pads, a portal with two ends and two power stations are marked for the screens", count.Pad == 4 and count.Portal >= 2 and count.Station == 2, count.Pad .. " " .. count.Portal .. " " .. count.Station)
	check("light enough for a phone: under 2,000 parts", parts < 2000, parts)
end

---------------------------------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------------------------------
local bodies = {} -- every character, walked by the test's own physics
local function character(name)
	local m = Instance.new("Model")
	m.Name = name
	local root
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 }, { "Torso", 3 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(2, if spec[1] == "Head" then 1.2 else 2, 1)
		p.CFrame = CFrame.new(0, Room.Stand.y + spec[2], Room.Stand.z)
		p.Parent = m
		root = root or p
	end
	local h = Instance.new("Humanoid")
	h.RigType = Load.roblox.Enum.HumanoidRigType.R6
	h.Health = 100
	h.Parent = m
	m.PrimaryPart = root
	m.Parent = Workspace
	return m
end
local function join(name, id)
	local p = Instance.new("Player")
	p.Name = name
	p.UserId = id
	p.DisplayName = name
	p.Character = character(name)
	table.insert(Load.players, p)
	Load.joined:Fire(p)
	return p
end
local function quit(p)
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
end
local function rootOf(m)
	return m:FindFirstChild("HumanoidRootPart")
end

-- Time, walking, and flying off launch pads.
local landing = {}
local function tick(seconds, each)
	local steps = math.floor(seconds / 0.1 + 0.5)
	for _ = 1, steps do
		Load.clock += 0.1
		for _, bot in Round.peek().bots do
			if not bot.patched then
				bot.patched = true
				local throw = bot.body.fling
				bot.body.fling = function(from, to)
					throw(from, to)
					landing[bot.model.Name] = { to = to, at = Load.clock + 1 }
				end
			end
		end
		for _, model in Workspace:FindFirstChild("ComputerPlayers"):GetChildren() do
			local h = model:FindFirstChildOfClass("Humanoid")
			local to, root = Load.walks[Load.mark(h)], rootOf(model)
			local fly = landing[model.Name]
			if fly then
				if Load.clock >= fly.at then
					model:PivotTo(CFrame.new(fly.to + Vector3.new(0, 3, 0)))
					landing[model.Name] = nil
				end
			elseif to and root and not root.Anchored then
				local at = root.CFrame.Position
				local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
				if gap.Magnitude > 0.1 then
					local go = gap.Unit * math.min(gap.Magnitude, h.WalkSpeed * 0.1)
					local x, z = at.X + go.X, at.Z + go.Z
					local height, shut = Room.ground(x, z)
					if not shut then
						local new = Vector3.new(x, height + 3, z)
						model:PivotTo(CFrame.lookAt(new, new + gap.Unit))
					end
				end
			end
		end
		if each then
			each()
		end
		Load.heartbeat:Fire(0.1)
	end
end
local function walkTo(p, to, speed)
	local root = rootOf(p.Character)
	local at = root.CFrame.Position
	local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	if gap.Magnitude > 0.5 then
		local go = gap.Unit * math.min(gap.Magnitude, speed * 0.1)
		local new = Vector3.new(at.X + go.X, (Room.ground(at.X + go.X, at.Z + go.Z)) + 3, at.Z + go.Z)
		p.Character:PivotTo(CFrame.lookAt(new, new + gap.Unit))
	end
end
local press = function(p, button)
	Load.signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(p, button)
end
local function lastSent(name)
	for i = #Load.sent, 1, -1 do
		if Load.sent[i].name == name then
			return Load.sent[i]
		end
	end
	return nil
end
local function phase()
	return Storage.Round:GetAttribute("Phase")
end

---------------------------------------------------------------------------------------------------
-- 2. Nobody here, then one player
---------------------------------------------------------------------------------------------------
tick(12)
check("with nobody here, nothing starts", phase() == "Break" and Round.peek().number == 0)
local ava = join("Ava", 501)
tick(6)
do
	local r = Round.peek()
	check("one player is enough: a round starts within seconds", phase() == "Look" and r.number == 1)
	local fighters, bots, things = 0, 0, 0
	for _, b in r.match.bodies do
		fighters += 1
		bots += if b.bot then 1 else 0
	end
	for _ in r.match.things do
		things += 1
	end
	check("...filled to six with five computer players, over four cocoons", fighters == 6 and bots == 5 and things == 4)
	check("the screen is told so", Storage.Round:GetAttribute("Fighters") == 6 and Storage.Round:GetAttribute("Players") == 1)
	local apart = true
	local spots = {}
	for _, b in r.match.bodies do
		for _, s in spots do
			apart = apart and (s - b.feet()).Magnitude > 20
		end
		table.insert(spots, b.feet())
	end
	check("everyone arrives apart, on the floor", apart and math.abs(spots[1].Y) < 0.5)
	local named = true
	for _, m in Workspace.ComputerPlayers:GetChildren() do
		named = named and string.find(m.Name, "^Bot %a+$") ~= nil and m:GetAttribute("Computer") == true and m:FindFirstChildOfClass("Humanoid").DisplayName == m.Name
	end
	check("computer players say what they are in their names", named)
	press(ava, "grab")
	tick(1)
	local free = true
	for _, o in Round.peek().match.contest.objects do
		free = free and o.state == "untouched"
	end
	check("while everyone's looking, nobody can grab, the player or the computer players", free)
end
do
	-- Ava goes for the nearest cocoon to her, and picks it up.
	tick(7.5)
	check("then the fight opens, with 90 seconds on the clock", phase() == "Fight" and Storage.Round:GetAttribute("Seconds") == 90)
	local r = Round.peek()
	local got = false
	for _ = 1, 400 do
		local feet = r.match.bodies.p501.feet()
		local best, far = nil, math.huge
		for id, o in r.match.contest.objects do
			local d = (r.match:objectAt(id) - feet).Magnitude
			if o.state ~= "held" and d < far then
				best, far = id, d
			end
		end
		tick(0.1, function()
			if best then
				walkTo(ava, r.match:objectAt(best), 16)
			end
		end)
		if best and far < 7 then
			press(ava, "grab")
		end
		if r.match.contest.fighters.p501.holding then
			got = true
			break
		end
	end
	check("a player walks up, presses grab, and has it", got)
	local id = r.match.contest.fighters.p501.holding
	local part = Workspace.Cocoons:FindFirstChild("Cocoon" .. tostring(id))
	check("it rides over her head, and the screens can read whose it is", part ~= nil and part:FindFirstChild("Carry") ~= nil and part.Anchored == false and part:GetAttribute("Holder") == "p501" and part:GetAttribute("HolderName") == "Ava" and ava.Character:GetAttribute("Holding") == id)
	tick(0.1)
	local stats = r.match.contest.fighters.p501.stats
	check("holding it slows her", math.abs(ava.Character:FindFirstChildOfClass("Humanoid").WalkSpeed - stats.run * stats.carry) < 0.01)
	press(ava, "boost")
	tick(0.1)
	check("the boost button speeds her up, and the screens are told when it's back", math.abs(ava.Character:FindFirstChildOfClass("Humanoid").WalkSpeed - stats.run * stats.carry * Config.Boost.carry) < 0.01 and ava.Character:GetAttribute("Boost") ~= nil and ava.Character:GetAttribute("BoostReady") ~= nil)
	r.match.contest.objects[id].grip = 60 -- (in case a hit had just landed)
	-- She's somewhere no one could have walked to.
	local from = rootOf(ava.Character).CFrame.Position
	local there = if from.X > 0 then Vector3.new(-80, 3, 20) else Vector3.new(80, 3, -20)
	ava.Character:PivotTo(CFrame.new(there))
	tick(0.1)
	check("a cheat's jump across the room drops the cocoon where they really were", r.match.contest.fighters.p501.holding == nil and (r.match.things[id].at - (from - Vector3.new(0, 3, 0))).Magnitude < 6 and part:FindFirstChild("Carry") == nil and part.Anchored == true)
	press(ava, "steal everything")
	press(ava, 7)
	press(ava, nil)
	check("nonsense from a client is ignored", phase() == "Fight")
	local other = Instance.new("Player")
	other.UserId = 999
	press(other, "grab")
	check("so is anyone who isn't in the round", r.match.contest.fighters.p999 == nil)
end
do
	-- Off to the portal, a launch pad and a power station; then somebody gets hit.
	local r = Round.peek()
	local me = r.match.contest.fighters.p501
	local function go(to, seconds, done)
		for _ = 1, seconds * 10 do
			tick(0.1, function()
				if not me.outUntil then
					walkTo(ava, to, 15)
				end
			end)
			me.health = 100 -- (nobody interrupts the tour)
			if done and done() then
				return true
			end
		end
		return done == nil
	end
	local portal = Room.Portals[1]
	local through = go(portal.at, 12, function()
		return r.match.portalUsed
	end)
	local feet = r.match.bodies.p501.feet()
	check("walking into the portal comes out of the other one", through and (feet - Room.Portals[2].at).Magnitude < 10)
	check("...once a round: then it's closed, and the screens know", Storage.Round:GetAttribute("PortalUsed") == true and go(Room.Portals[2].at, 2) and (r.match.bodies.p501.feet() - Room.Portals[2].at).Magnitude < 3)
	Load.sent = {}
	local pad = Room.Pads[4]
	local flung = go(pad.at, 12, function()
		return lastSent("Fling") ~= nil
	end)
	local throw = lastSent("Fling")
	check("a launch pad throws her: her own device is told how fast and for how long", flung and throw.to == ava and throw.args[1].Y > 90 and throw.args[2] == 1)
	ava.Character:PivotTo(CFrame.new(pad.to + Vector3.new(0, 3, 0)))
	tick(1.2)
	check("...and the flight isn't taken for cheating", r.riders.p501.track.shutUntil < Load.clock)
	r.match.stations[1].readyAt, r.match.stations[1].power = 0, "Zoom"
	local powered = go(r.match.stations[1].at, 20, function()
		return r.match.contest:has("p501", "Zoom", Load.clock)
	end)
	tick(0.1)
	check("a power station gives her its power, then recharges", powered and ava.Character:GetAttribute("Power") == "Zoom" and r.match.stations[1].readyAt > Load.clock and Storage.Round:GetAttribute("Station1Ready") > 0)
	-- A blow big enough to knock her out.
	me.health, me.bubbleUntil, me.effects = 5, -1, {}
	r.match.contest:harm("bot1", "p501", 20, 20, Load.clock, "Pan")
	r.match:settle()
	tick(0.1)
	feet = r.match.bodies.p501.feet()
	check("knocked out: put down at a quiet edge, held still, and the screens can see it", ava.Character:GetAttribute("Out") == true and rootOf(ava.Character).Anchored and math.max(math.abs(feet.X), math.abs(feet.Z)) > 60)
	tick(2.8)
	check("...and back in, safe for a moment", ava.Character:GetAttribute("Out") == false and not rootOf(ava.Character).Anchored and ava.Character:GetAttribute("Health") == 100 and ava.Character:GetAttribute("Bubble") ~= nil)
end
do
	-- To the end.
	for _ = 1, 950 do
		tick(0.1)
		if phase() == "Results" then
			break
		end
	end
	local sent = lastSent("Results")
	check("at zero there are results, sent to everyone", sent ~= nil and sent.to == "all" and #sent.args[1].wins == 4 and sent.args[1].number == 1)
	local named, order = true, true
	local wins = sent.args[1].wins
	for k, w in wins do
		named = named and (w.who == nil) == (w.name == nil)
		order = order and (k == 1 or Config.Rarities[wins[k - 1].rarity].order >= Config.Rarities[w.rarity].order)
	end
	check("...the finest first, each with its winner's name", named and order)
	local said = table.concat(Load.printed, "\n")
	check("the Output says how the round went, for the test", string.find(said, "[Round 1] 1 player(s), 5 computer player(s).", 1, true) ~= nil and string.find(said, "Ava: won", 1, true) ~= nil)
end

---------------------------------------------------------------------------------------------------
-- 3. Rounds keep coming, and players take the computer players' places
---------------------------------------------------------------------------------------------------
do
	for _ = 1, 400 do
		tick(0.1)
		if phase() == "Look" and Round.peek().number == 2 then
			break
		end
	end
	check("the next round comes by itself, and the last one is cleared away", phase() == "Look" and Round.peek().number == 2 and #Workspace.Cocoons:GetChildren() == 4 and #Workspace.ComputerPlayers:GetChildren() == 5)
	tick(14)
	local ben = join("Ben", 502)
	local r = Round.peek()
	local bots, fighters = 0, 0
	for _, b in r.match.bodies do
		fighters += 1
		bots += if b.bot then 1 else 0
	end
	local feet = r.match.bodies.p502 and r.match.bodies.p502.feet()
	check("a friend who arrives mid-round takes a computer player's place at once", phase() == "Fight" and fighters == 6 and bots == 4 and feet ~= nil and math.max(math.abs(feet.X), math.abs(feet.Z)) > 60 and #Workspace.ComputerPlayers:GetChildren() == 4)
	check("...with everything a fighter has", ben.Character:GetAttribute("Fighter") == "p502" and Storage.Round:GetAttribute("Players") == 2 and r.match.contest.fighters.p502 ~= nil)
	tick(3)
	quit(ben)
	tick(1)
	check("someone leaves mid-round: it carries on without them", phase() == "Fight" and Round.peek().match.contest.fighters.p502 == nil and Round.peek().riders.p502 == nil)
	-- Ava resets her character.
	local old = ava.Character
	Load.signalOf(ava, "CharacterRemoving"):Fire(old)
	old:Destroy()
	ava.Character = character("Ava")
	Load.signalOf(ava, "CharacterAdded"):Fire(ava.Character)
	feet = Round.peek().match.bodies.p501.feet()
	check("a player who resets comes back in at the edge of the room, still in the round", ava.Character:GetAttribute("Fighter") == "p501" and math.max(math.abs(feet.X), math.abs(feet.Z)) > 60 and feet.Y < 1)
	quit(ava)
	tick(1)
	check("everyone leaves: the round stops and the room is cleared", phase() == "Break" and #Workspace.ComputerPlayers:GetChildren() == 0 and #Workspace.Cocoons:GetChildren() == 0)
	tick(5)
	check("...and nothing runs for an empty server", phase() == "Break")
end
do
	-- Ten players: eight play, and the two who sat out go first next time.
	local crowd = {}
	for k = 1, 10 do
		table.insert(crowd, join("P" .. k, 600 + k))
	end
	for _ = 1, 100 do
		tick(0.1)
		if phase() == "Look" then
			break
		end
	end
	local r = Round.peek()
	local first, bots, things = {}, 0, 0
	for id, b in r.match.bodies do
		first[id] = true
		bots += if b.bot then 1 else 0
	end
	for _ in r.match.things do
		things += 1
	end
	check("ten players: eight fight over five cocoons, no computer players", bots == 0 and things == 5 and not first.p609 and not first.p610)
	local was = r.number
	for _ = 1, 1300 do
		tick(0.1)
		if phase() == "Look" and Round.peek().number == was + 1 then
			break
		end
	end
	local again = Round.peek().match.bodies
	check("...and whoever sat out is in the next one", again.p609 ~= nil and again.p610 ~= nil)
end

Load.done()
