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

Load.clock = 20705 * 86400 + 3600 -- (a plain Wednesday, the 9th of September 2026)
-- A data store that remembers, for the owner's codes.
local kept = {}
Load.kicked = {}
local broken = false
Load.services.DataStoreService = {
	GetDataStore = function(_, name)
		kept[name] = kept[name] or {}
		local s = kept[name]
		return {
			GetAsync = function(_, key)
				assert(not broken, "busy")
				return s[key]
			end,
			SetAsync = function(_, key, value)
				assert(not broken, "busy")
				s[key] = value
			end,
			UpdateAsync = function(_, key, change)
				assert(not broken, "busy")
				local new = change(s[key])
				if new ~= nil then
					s[key] = new
				end
				return s[key]
			end,
		}
	end,
	GetOrderedDataStore = function()
		return Load.board or error("not here")
	end,
}
-- What's counted on Roblox's Analytics pages.
local counted, spent, looked = {}, {}, {}
Load.services.AnalyticsService = {
	LogOnboardingFunnelStepEvent = function(_, who, k, name)
		table.insert(counted, { who = who.Name, k = k, name = name })
	end,
	LogFunnelStepEvent = function(_, who, funnel, visit, step, name, fields)
		table.insert(looked, { who = who.Name, funnel = funnel, visit = visit, step = step, name = name, item = fields and fields.CustomField01 })
		error("Roblox is busy")
	end,
	LogEconomyEvent = function(_, who, flow, money, price, left, on, what)
		table.insert(spent, { who = who.Name, flow = flow.Name, money = money, price = price, left = left, on = on, what = what })
		error("Roblox is busy")
	end,
	LogCustomEvent = function(_, who, name, value, fields)
		table.insert(counted, { who = who.Name, name = name, value = value, field = fields.CustomField01 })
		error("Roblox is busy")
	end,
}
-- Who has which badge, as Roblox keeps it.
local badges = { theirs = {}, given = {}, calls = 0, busy = false }
Load.services.BadgeService = {
	UserHasBadgeAsync = function(_, who, badge)
		badges.calls += 1
		if badges.busy then
			error("Roblox is busy")
		end
		return badges.theirs[who .. " " .. badge] == true
	end,
	AwardBadgeAsync = function(_, who, badge)
		if badges.busy then
			error("Roblox is busy")
		end
		badges.theirs[who .. " " .. badge] = true
		table.insert(badges.given, who .. " " .. badge)
		return true
	end,
}
Load.module("src/server/Main")
local Round = Load.module("src/server/Services/RoundService")
local Room = Load.module("src/shared/Room")
local Config = Load.module("src/shared/Config")
-- (Every round here is a plain one, whatever the dice say, until the twists have their turn.)
local roll, surprises = Round.roll, Round.surprise
local function plainly()
	return nil
end
Round.roll, Round.surprise = plainly, plainly

---------------------------------------------------------------------------------------------------
-- 1. The room
---------------------------------------------------------------------------------------------------
check("a new place's baseplate is out of the way", Workspace:FindFirstChild("Baseplate") == nil)
local Arena = Load.module("src/server/World/Arena")
local first = Room.map
for _, map in Room.ORDER do
	local plain = check
	local function check(what, ok, extra)
		plain(map .. ": " .. what, ok, extra)
	end
	Arena.show(map)
	local arena = Workspace:FindFirstChild("Arena")
	local out = 0
	for _, f in Workspace:GetChildren() do
		out += if f.Name == "Arena" then 1 else 0
	end
	check("the arena is out, and it's the only one", arena ~= nil and arena:GetAttribute("Map") == map and Room.map == map and out == 1)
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
	check("nobody appears in the arena: they ride up to it", spawns == 0)
	check("four launch pads, a portal with two ends and two power stations are marked for the screens", count.Pad == 4 and count.Portal >= 2 and count.Station == 2, count.Pad .. " " .. count.Portal .. " " .. count.Station)
	-- (What a screen has to draw at once, from here and from the island, is checked in limits.)
	check("light enough for a phone: under 3,400 parts", parts < 3400, parts)
end
Arena.show(first)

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
				bot.body.fling = function(from, to, time)
					throw(from, to, time)
					landing[bot.model.Name] = { to = to, at = Load.clock + (time or 1) }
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
		Load.catchUp()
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
local ask = function(p, what, about)
	if what == "ride" then
		-- (Somebody new has their cocoon back off the raccoon first: tests/guide.luau.)
		local new = Load.module("src/server/Services/Bases").saveOf(p)
		if new then
			new.orin.snatched = true
		end
	end
	Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(p, what, about)
end
-- (Good rivals pay better, and there are better ones the more battles somebody's been in.)
local function rivalry()
	local rung = Load.module("src/shared/Config").Skill.rungs[tonumber(Load.dm:GetService("ReplicatedStorage").Round:GetAttribute("Rivals")) or 0]
	return 1 + (if rung then rung.pay else 0)
end
local function lastSent(name)
	for i = #Load.sent, 1, -1 do
		if Load.sent[i].name == name then
			return Load.sent[i]
		end
	end
	return nil
end
-- What the server has told a screen about itself, by kind, since `from` (an index into Load.sent).
local function shownSince(kind, from)
	local list = {}
	for i = from, #Load.sent do
		local s = Load.sent[i]
		if s.name == "Show" and s.args[1].kind == kind then
			table.insert(list, s.args[1])
		end
	end
	return list
end
local function phase()
	return Storage.Round:GetAttribute("Phase")
end

---------------------------------------------------------------------------------------------------
-- 2. Nobody here, then one player
---------------------------------------------------------------------------------------------------
tick(12)
check("with nobody here, nothing starts", phase() == "Idle" and Round.peek().number == 0)
local ava = join("Ava", 501)
ask(ava, "orin", "snatched")
ask(ava, "skip")
tick(0.1)
do
	-- (Somebody who knows how it goes: beginners get easier rounds.)
	local s = Load.module("src/server/Services/Bases").saveOf(ava)
	s.rides, s.step, s.money = 20, 0, s.money + Config.Economy.ride
end
ask(ava, "ride")
tick(4.5)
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
	check("...filled to seven with six computer players, over four cocoons", fighters == 7 and bots == 6 and things == 4, fighters .. " " .. bots .. " " .. things)
	check("the screen is told so", Storage.Round:GetAttribute("Fighters") == 7 and Storage.Round:GetAttribute("Players") == 1)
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
	-- (The computer players are held where they are: this is about her buttons, not who gets there first.)
	local r = Round.peek()
	local function hush(on)
		for id, body in r.match.bodies do
			if id ~= "p501" then
				body.still(on)
			end
		end
	end
	hush(true)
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
	hush(false)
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
	-- (However many of the others get to it, or to her, on the way.)
	local powered = go(r.match.stations[1].at, 20, function()
		local has = r.match.contest:has("p501", "Zoom", Load.clock)
		if not has then
			r.match.stations[1].readyAt, r.match.stations[1].power = 0, "Zoom"
			r.match.contest.fighters.p501.health = 100
		end
		return has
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
	-- An ability, as the server runs it: she has Shield in slot 1 and a helper in slot 2.
	local f = r.match.contest.fighters.p501
	f.slots = { "Shield", "Helper" }
	press(ava, "ability1")
	press(ava, "ability2")
	press(ava, "ability9")
	tick(0.3)
	check("an ability's button works through the server, and the screens can read it", ava.Character:GetAttribute("Shield") ~= nil and ava.Character:GetAttribute("Slot1") == "Shield" and ava.Character:GetAttribute("Slot1Ready") ~= nil)
	check("...a helper gets a marker for the screens to draw it on", #Workspace.Helpers:GetChildren() == 1 and Workspace.Helpers:FindFirstChild("p501") ~= nil)
	f.effects = {}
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
	do
		-- Who was best at what: true to what the match counted, and worth a little.
		local r, m = sent.args[1], Round.peek().match
		local fine, mine = #r.best <= 3 and r.did.p501 ~= nil, 0
		for _, b in r.best do
			for id, d in r.did do
				fine = fine and (d[b.kind] <= b.n)
			end
			fine = fine and r.did[b.who][b.kind] == b.n and b.name ~= nil
			mine += if b.who == "p501" then 1 else 0
		end
		check("...and who was best at holding, hitting and knocking out", fine)
		local P = Config.Economy.pay
		local base = P.round + math.floor(math.min(P.secondsMost, m.report.held.p501 or 0)) * P.second
		for _, w in r.wins do
			base += if w.who == "p501" then P.win else 0
		end
		check("...which pays a little on top", math.abs(r.pay.p501 - Load.module("src/shared/Economy").roundPay(base + mine * P.best, Load.module("src/server/Services/RoundService").income(ava)) * rivalry()) <= 1, r.pay.p501 .. " " .. base .. " " .. mine)
	end
	local named, order = true, true
	local wins = sent.args[1].wins
	for k, w in wins do
		named = named and (w.who == nil) == (w.name == nil)
		order = order and (k == 1 or Config.Rarities[wins[k - 1].rarity].order >= Config.Rarities[w.rarity].order)
	end
	check("...the finest first, each with its winner's name", named and order)
	local said = table.concat(Load.printed, "\n")
	check("the Output says how the round went, for the test", string.find(said, "[Round 1] 1 player(s), 6 computer player(s).", 1, true) ~= nil and string.find(said, "Ava: won", 1, true) ~= nil)
end

---------------------------------------------------------------------------------------------------
-- 3. Rounds keep coming, and players take the computer players' places
---------------------------------------------------------------------------------------------------
local function untilPhase(want, most)
	for _ = 1, most * 10 do
		if phase() == want then
			return true
		end
		tick(0.1)
	end
	return false
end
local Bases = Load.module("src/server/Services/Bases")
local Economy = Load.module("src/shared/Economy")
local Plot = Load.module("src/shared/Plot")
local E = Config.Economy
local function homeOf(p)
	return Bases.peek().homes[p]
end
local function label(base, board, name)
	return base:FindFirstChild(board).Words:FindFirstChild(name).Text
end
local Motion = Load.module("src/server/Motion")
local function stand(p, spot)
	p.Character:PivotTo(CFrame.new(homeOf(p).frame * spot + Vector3.new(0, 3, 0)))
	Motion.placed(homeOf(p).track, homeOf(p).frame * spot) -- (the test's own legs)
end
do
	local save = homeOf(ava).save
	save.money = 500
	local before = save.money
	ask(ava, "again")
	tick(0.3)
	check("...and everyone else's screen can say they're staying", ava:GetAttribute("Staying") == true)
	check("staying for another round costs the fare again", save.money == before - E.ride, save.money .. " " .. before)
	for _ = 1, 400 do
		tick(0.1)
		if phase() == "Look" and Round.peek().number == 2 then
			break
		end
	end
	check("the next round comes by itself, in the other arena", Round.peek().number == 2 and Room.map == "Observatory" and Storage.Round:GetAttribute("Map") == "Observatory" and Workspace.Arena:GetAttribute("Map") == "Observatory")
	check("...and the last one is cleared away", phase() == "Look" and Round.peek().number == 2 and #Workspace.Cocoons:GetChildren() == 4 and #Workspace.ComputerPlayers:GetChildren() == 6)
	tick(14)
	local ben = join("Ben", 502)
	tick(0.5)
	check("a friend who arrives appears in a base of their own, not in the fight", ben:GetAttribute("Place") == "home" and Round.peek().match.contest.fighters.p502 == nil and (rootOf(ben.Character).CFrame.Position - Plot.CENTRE).Magnitude < Plot.ISLAND)
	ask(ben, "ride")
	tick(1)
	local r = Round.peek()
	local bots, fighters = 0, 0
	for _, b in r.match.bodies do
		fighters += 1
		bots += if b.bot then 1 else 0
	end
	local feet = r.match.bodies.p502 and r.match.bodies.p502.feet()
	check("...rides up mid-round, and takes a computer player's place at once", phase() == "Fight" and fighters == 7 and bots == 5 and feet ~= nil and math.max(math.abs(feet.X), math.abs(feet.Z)) > 60 and #Workspace.ComputerPlayers:GetChildren() == 5)
	check("...with everything a fighter has", ben.Character:GetAttribute("Fighter") == "p502" and Storage.Round:GetAttribute("Players") == 2 and r.match.contest.fighters.p502 ~= nil)
	tick(3)
	ask(ben, "home")
	tick(1.5)
	check("they can go home whenever they like: the round carries on without them", phase() == "Fight" and Round.peek().match.contest.fighters.p502 == nil and Round.peek().riders.p502 == nil and ben:GetAttribute("Place") == "home" and ben.Character:GetAttribute("Fighter") == nil)
	quit(ben)
	tick(1)
	-- Ava resets her character.
	local old = ava.Character
	Load.signalOf(ava, "CharacterRemoving"):Fire(old)
	old:Destroy()
	ava.Character = character("Ava")
	Load.signalOf(ava, "CharacterAdded"):Fire(ava.Character)
	feet = Round.peek().match.bodies.p501.feet()
	check("a player who resets comes back in at the edge of the room, still in the round", ava.Character:GetAttribute("Fighter") == "p501" and math.max(math.abs(feet.X), math.abs(feet.Z)) > 60 and feet.Y < 1)
	untilPhase("Results", 100)
	do
		-- (Up on the stand, waiting for the next round, and the game closes on them.)
		local eve = join("Eve", 509)
		tick(0.5)
		local kept = homeOf(eve).save
		kept.money, kept.rides = 500, 3
		ask(eve, "ride")
		tick(1)
		local paid = 500 - kept.money
		quit(eve)
		check("leaving the game before the round that was paid for: the fare is given back", paid == E.ride and kept.money >= 500, paid .. " " .. kept.money)
	end
	Load.sent = {}
	local shut, seen = nil, nil
	tick(8, function()
		for _, s in Load.sent do
			if s.name == "Show" and s.args[1].kind == "lift" then
				shut = shut or Load.clock
			end
		end
		if phase() ~= "Results" then
			seen = seen or Load.clock
		end
	end)
	check("the elevator's doors have shut on her before the arena is changed for the next round", shut ~= nil and seen ~= nil and seen - shut >= 0.5, tostring(shut) .. " " .. tostring(seen))
	check("when it's over, whoever isn't staying is taken home, with their pay", ava:GetAttribute("Place") == "home" and phase() == "Idle" and save.money > before - E.ride)
	quit(ava)
	tick(1)
	check("everyone leaves: the arena is empty and nothing runs", phase() == "Idle" and #Workspace.ComputerPlayers:GetChildren() == 0 and #Workspace.Cocoons:GetChildren() == 0)
end

---------------------------------------------------------------------------------------------------
-- 3b. Twists: what's different about a round
---------------------------------------------------------------------------------------------------
do
	local gil = join("Gil", 551)
	tick(0.5)
	local save = homeOf(gil).save
	local learning = true
	for _ = 1, 60 do
		learning = learning and roll({ gil }) == nil
	end
	check("somebody still learning gets plain rounds", save.step > 0 and learning)
	save.rides = Config.Economy.learning + 1
	check("...for their first few, not for ever if they never train", Round.learning(gil) == false)
	save.rides = 20
	save.step = 0
	local seen, plain = {}, 0
	for _ = 1, 3000 do
		local t = roll({ gil })
		if t then
			seen[t] = (seen[t] or 0) + 1
		else
			plain += 1
		end
	end
	local close = true
	for name, x in Config.Twists do
		close = close and math.abs((seen[name] or 0) / 30 - x.chance) < 3
	end
	check("after that they come as often as the guide says", close and plain > 0)
	local finest = {} -- (the best cocoon in each of them)
	local function round(which)
		Round.roll = function()
			return which
		end
		save.money = 5000
		ask(gil, "ride")
		tick(0.2)
		untilPhase("Look", 20)
		local best = 0
		for _, thing in Round.peek().match.things do
			best = math.max(best, Config.Rarities[thing.rarity].order)
		end
		table.insert(finest, best)
		return Round.peek().match
	end
	local function over()
		untilPhase("Results", 100)
		untilPhase("Idle", 20)
		tick(1)
	end
	local m = round("Quick")
	local usual = m.contest.fighters.p551.stats.run
	check("Quick Feet: everyone's faster, and the screens are told", math.abs(m.contest:pace("p551", Load.clock) / usual - Config.Twists.Quick.run) < 1e-6 and Storage.Round:GetAttribute("Twist") == "Quick")
	over()
	local sum, none, again = 0, 0, 0
	for _, x in Config.Twists do
		sum += x.chance
	end
	for _ = 1, 3000 do
		local t = roll({ gil })
		none += if t == nil then 1 else 0
		again += if t == "Quick" then 1 else 0
	end
	check("the same one never comes twice running, and that makes no more plain rounds than the guide says", again == 0 and math.abs(none / 30 - (100 - sum)) < 4, none / 30)
	m = round("Nestful")
	check("Full Nest: one more cocoon, each in a place of its own, and still fewer than there are fighters", #Workspace.Cocoons:GetChildren() == 5 and #Workspace.ComputerPlayers:GetChildren() == 6)
	over()
	check("...and the twist goes with its round", Storage.Round:GetAttribute("Twist") == nil)
	do
		-- A Cocoon Storm.
		local was = Round.storm
		local function two()
			local fine = 0
			for _, thing in Round.peek().match.things do
				fine += if Config.Rarities[thing.rarity].order >= Config.Rarities.Rare.order then 1 else 0
			end
			return fine >= Config.Storm.prizes
		end
		Round.storm = function()
			return true
		end
		m = round(nil)
		check("a Cocoon Storm: one more cocoon, and two good ones", #Workspace.Cocoons:GetChildren() == 4 + Config.Storm.extra and two() and Storage.Round:GetAttribute("Storm") == true, #Workspace.Cocoons:GetChildren())
		over()
		m = round("Nestful")
		check("...never more than there are with a Full Nest", #Workspace.Cocoons:GetChildren() == 5 and two())
		over()
		Round.storm = was
		check("...and it goes with its round", Storage.Round:GetAttribute("Storm") == nil)
		local Storm, hour = Load.module("src/shared/Storm"), 3600 * 480000
		do
			-- (Told once, a few seconds in; and not again while it's on.)
			local words = 0
			local Bases_, Party_ = Load.module("src/server/Services/Bases"), Load.module("src/server/Services/Party")
			local news, at = Bases_.news, hour - 2
			Bases_.news = function(e)
				words += if e.kind == "storm" and e.to == hour + 600 then 1 else 0
			end
			local ends = Storm.ends
			Storm.ends = function()
				return ends(at)
			end
			local before = 0
			for k = 1, 40 do
				at = hour - 10 + k -- (what Party asks about: eight seconds ago)
				Party_.step(1)
				before = if at < hour then words else before
			end
			Storm.ends, Bases_.news = ends, news
			check("everybody's told as one starts, once", before == 0 and words == 1, before .. " " .. words)
		end
		check("on the hour, for ten minutes, by the clock", Storm.ends(hour) == hour + 600 and Storm.ends(hour + 599) == hour + 600 and Storm.ends(hour + 600) == nil and Storm.ends(hour - 1) == nil and Storm.next(hour - 1) == hour and Storm.next(hour) == hour + 3600)
	end
	m = round("Slippery")
	untilPhase("Fight", 10)
	local weak = m.contest:hold("p551") / m.contest.fighters.p551.stats.grip
	check("Butterfingers: every grip is weaker", math.abs(weak - Config.Twists.Slippery.grip) < 1e-6)
	over()
	m = round("Late")
	untilPhase("Fight", 10)
	tick(40)
	local before = #Workspace.Cocoons:GetChildren()
	tick(8)
	local fine = nil
	for _, o in Workspace.Cocoons:GetChildren() do
		if o:GetAttribute("Id") == 5 then
			fine = Config.Rarities[o:GetAttribute("Rarity")].order
		end
	end
	check("Late Bloomer: one more half way through, and a fine one", before == 4 and #Workspace.Cocoons:GetChildren() == 5 and fine ~= nil and fine >= Config.Twists.Late.least, before .. " " .. tostring(fine))
	over()
	m = round("Charged")
	untilPhase("Fight", 10)
	m.contest:boost("p551", Load.clock)
	check("Full Charge: boosts are back in half the time", math.abs(m.contest:boostReady("p551") - Load.clock - Config.Boost.cooldown / 2) < 1e-6)
	-- Knocked out with a second to go.
	tick(Round.peek().endsAt - Load.clock - 1)
	local f = m.contest.fighters.p551
	f.health, f.bubbleUntil, f.effects = 1, -1, {}
	m.contest:harm("bot1", "p551", 50, 0, Load.clock, "Pan")
	m:settle()
	tick(0.1)
	local out = gil.Character:GetAttribute("Out") == true and rootOf(gil.Character).Anchored
	untilPhase("Results", 5)
	check("out cold when the clock runs out: they're up and about for the results", out and gil.Character:GetAttribute("Out") == false and not rootOf(gil.Character).Anchored and gil.Character:GetAttribute("Health") == 100)
	check("...and everyone's back to their own pace", math.abs(gil.Character:FindFirstChildOfClass("Humanoid").WalkSpeed - f.stats.run) < 1e-6)
	over()
	-- Stolen with next to nothing left.
	do
		local heard, was = nil, Round.onReport
		Round.onReport = function(player, r)
			heard = if player == gil then r else heard
			was(player, r)
		end
		m = round(nil)
		untilPhase("Fight", 10)
		tick(Round.peek().endsAt - Load.clock - 4)
		-- (The others stand still for it, and Gil's got over whatever they did last; one of them has just been made
		-- to drop a cocoon at their feet.)
		local function still()
			for id in m.contest.fighters do
				if id ~= "p551" then
					m.contest:give(id, "Freeze", math.huge)
					m.contest.fighters[id].holding = nil
				end
			end
		end
		still()
		tick(3)
		still() -- (whoever was knocked out has got up since)
		for _, o in m.contest.objects do
			o.state, o.holder, o.last, o.owedUntil = "loose", nil, nil, -math.huge
		end
		-- (Inside the ring, or the wind would have them both.)
		m.bodies.p551.place(Vector3.new(0, (Room.ground(0, 24)), 24), Vector3.new(0, 0, -1))
		local me, at = m.contest.fighters.p551, m.bodies.p551.feet()
		me.outUntil, me.holding, me.health, me.effects = nil, nil, 100, {}
		m.contest.objects[2].last, m.contest.objects[2].lockout = "bot2", {}
		m.things[2].at, m.looseAt[2] = at, Load.clock
		for id in m.things do
			m.things[id].at = if id == 2 then at else Room.Spots[1] * 0 + Vector3.new(-80, 0, 80)
		end
		Load.sent = {}
		press(gil, "grab")
		untilPhase("Results", 5)
		local r, called = lastSent("Results").args[1], 0
		for _, s in Load.sent do
			called += if s.name == "Fight" and s.args[1].kind == "lastSteal" and s.to == "all" then 1 else 0
		end
		check("stolen in the last seconds: everyone's told as it happens, and the results say it again", called == 1 and r.lastSteal ~= nil and r.lastSteal.who == "p551" and r.lastSteal.name == "Gil" and r.lastSteal.fromName == m.bodies.bot2.name and r.lastSteal.left > 0 and r.lastSteal.left < 1 and r.lastSteal.rarity == m.things[2].rarity, called)
		local P = Config.Economy.pay
		local base = P.round + math.floor(math.min(P.secondsMost, m.report.held.p551)) * P.second + P.win + P.steal
		for _, b in r.best do
			base += if b.who == "p551" then P.best else 0
		end
		check("...it pays a little", math.abs(r.pay.p551 - base * rivalry()) <= 1, r.pay.p551 .. " " .. base)
		check("...and it's counted, for whoever gives out awards", heard ~= nil and heard.snatched == 1 and heard.lastSteals == 1 and heard.won == 1)
		check("too late for an Extra Time by then: a steal at the end stays at the end", Config.Extra.least > Config.Contest.last)
		Round.onReport = was
		over()
	end
	do
		local Things = Load.module("src/server/Services/Things")
		local R, dice, came = Config.Rarities, Load.Random.new(11), {}
		for _ = 1, 20000 do
			local name = Things.roll(dice, nil, true)
			came[name] = (came[name] or 0) + 1
		end
		local right, sum, ordinary, good = true, 0, 0, 0
		for name, r in R do
			sum += r.prize or 0
			ordinary += r.chance
			right = right and math.abs((came[name] or 0) / 200 - (r.prize or 0)) < 1
			good += if r.order >= R.Legendary.order then r.prize or 0 else 0
		end
		check("the round's prize: as often as it says, never plainer than Rare, and Legendary or better about half the time", right and math.abs(sum - 100) < 1e-6 and not came.Common and not came.Uncommon and good > 40 and good < 55, good)
		table.sort(finest)
		check("...so there's a good one in every round there is", #finest >= 4 and finest[1] >= R.Rare.order, #finest .. " rounds")
		-- (What every screen says about how rare they are: counted, a round at a time.)
		local Pets, n, all = Load.module("src/shared/Pets"), {}, 0
		for k = 1, 30000 do
			-- (One round in six is a Cocoon Storm's.)
			local storm = k // 3 % (Config.Storm.every / Config.Storm.lasts) == 0
			for id = 1, math.floor((Config.Round.least + k % (Config.Round.most - Config.Round.least + 1)) * Config.Round.cocoonsPerFighter + 0.5) + (if storm then Config.Storm.extra else 0) do
				local name = Things.roll(dice, nil, id <= (if storm then Config.Storm.prizes else 1))
				n[name] = (n[name] or 0) + 1
				all += 1
			end
		end
		local off = nil
		for _, name in { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Celestial" } do
			local one = all / n[name] / Pets.cocoonIn(name)
			off = if one < 0.88 or one > 1.12 then name .. " " .. one else off
		end
		check("...and the 1 in so many it says is what comes", off == nil, off)
	end
	Round.roll = plainly
	-- What happens in the middle of some rounds.
	do
		local pick, state = surprises, Storage.Round
		save.step, save.rides = 1, 0
		local taught = true
		for _ = 1, 60 do
			taught = taught and pick({ gil }, nil) == nil
		end
		save.step, save.rides = 0, 2
		local moths = true
		for _ = 1, 20 do
			moths = moths and pick({ gil }, nil) == "Moth"
		end
		check("their second battle always has the golden moth in it", moths)
		save.step, save.rides = 0, 20
		local some, late, was, twice = 0, true, nil, false
		for _ = 1, 400 do
			local s = pick({ gil }, nil)
			some += if s then 1 else 0
			late = late and pick({ gil }, "Late") == nil
		end
		check("a surprise in about as many rounds as the guide says; never for a learner, or with a Late Bloomer", taught and late and math.abs(some / 4 - Config.Surprise.chance) < 9, some / 4)
		local function round_(kind)
			Round.surprise = function()
				return kind
			end
			local n = round(nil)
			untilPhase("Fight", 10)
			return n
		end
		local function upTo(left)
			tick(Round.peek().endsAt - Load.clock - left)
		end
		local C = Config.Surprise
		m = round_("Moth")
		upTo(C.at + 1)
		local before = state:GetAttribute("Surprise")
		tick(1.5)
		local from = state:GetAttribute("SurpriseAt")
		check("it's told to every screen a few seconds before it begins", before == nil and state:GetAttribute("Surprise") == "Moth" and from ~= nil and type(state:GetAttribute("SurpriseSeed")) == "number" and math.abs(from - Workspace:GetServerTimeNow() - (C.warn - 0.5)) < 0.5, from and from - Workspace:GetServerTimeNow())
		-- An Extra Time in the middle of it, and somebody leaving with the most hits on it.
		tick(C.warn + 1)
		local jo = join("Jo", 552)
		tick(0.3)
		check("...somebody who comes in half way through is told by the same words", state:GetAttribute("Surprise") == "Moth" and state:GetAttribute("SurpriseAt") == from)
		save.extra = 1
		local ends = Round.peek().endsAt
		ask(gil, "extra")
		tick(0.3)
		tick(Config.Surprises.Moth.time - 2.5)
		check("...more time for the round is no more time for the moth", Round.peek().endsAt == ends + Config.Extra.seconds and state:GetAttribute("Surprise") == "Moth")
		tick(2)
		check("...and then it's gone, from every screen", state:GetAttribute("Surprise") == nil and state:GetAttribute("SurpriseAt") == nil)
		quit(jo)
		over()
		-- The crown pays whoever has it at the end.
		m = round_("Crown")
		upTo(C.at - C.warn - 1)
		local on = state:GetAttribute("SurpriseOn")
		check("the crown says which cocoon it's on", state:GetAttribute("Surprise") == "Crown" and m.things[on] ~= nil)
		upTo(1)
		for id in m.contest.fighters do
			m.contest:give(id, "Freeze", math.huge)
			m.contest.fighters[id].holding = nil
		end
		for id, o in m.contest.objects do
			o.state, o.holder, o.last = "loose", nil, nil
			m.things[id].at = Vector3.new(-80, 0, 80)
		end
		local o = m.contest.objects[on]
		o.state, o.holder, m.contest.fighters.p551.holding = "held", "p551", on
		untilPhase("Results", 5)
		local r = lastSent("Results").args[1]
		local P = Config.Economy.pay
		local base = P.round + math.floor(math.min(P.secondsMost, m.report.held.p551)) * P.second + P.win + Config.Surprises.Crown.best
		for _, b in r.best do
			base += if b.who == "p551" then P.best else 0
		end
		check("...and the results say who won it, with the coins in their pay", r.surprise ~= nil and r.surprise.kind == "Crown" and r.surprise.who == "p551" and r.surprise.name == "Gil" and math.abs(r.pay.p551 - base * rivalry()) <= 1, r.pay.p551 .. " " .. base)
		check("...and it goes with its round", state:GetAttribute("Surprise") == nil and state:GetAttribute("SurpriseOn") == nil)
		over()
		-- A learner is in it by then.
		m = round_("Crown")
		m.contest.fighters.p551.fresh = true
		upTo(C.at - 2)
		check("...and none at all if somebody still learning is in the round by then", state:GetAttribute("Surprise") == nil)
		over()
		m = round_("Moth")
		m.contest.fighters.p551.fresh = true
		upTo(C.at - 2)
		check("...but the moth, which never hurt anybody", state:GetAttribute("Surprise") == "Moth")
		over()
		Round.surprise = plainly
	end
	quit(gil)
	tick(1)
end

---------------------------------------------------------------------------------------------------
-- 3c. The day's goals, fusing and stars
---------------------------------------------------------------------------------------------------
do
	local Goals = Load.module("src/shared/Goals")
	local Daily = Load.module("src/server/Services/Daily")
	-- The picks.
	local varied, groups = true, true
	for id = 1, 40 do
		for day = 20000, 20020 do
			local a, b = Goals.picks(id, day), Goals.picks(id, day + 1)
			for k = 1, 3 do
				varied = varied and a[k] ~= b[k]
				groups = groups and Config.Goals.list[a[k]].group == k
			end
		end
	end
	check("three goals a day, one of each sort, and never yesterday's again", varied and groups)
	local fay = join("Fay", 561)
	tick(0.5)
	local save = homeOf(fay).save
	save.step = 0
	local now = Load.clock + 5000
	local picks = Goals.picks(561, Goals.day(now))
	local before = save.money
	Daily.count(fay, picks[1], 1)
	check("they're counted by the server...", save.goals.did[picks[1]] == 1 and save.money == before and save.goals.day == Goals.day(now))
	Daily.count(fay, picks[1], 1000)
	check("...and paid the moment they're done, once", save.money == before + Config.Goals.least and save.goals.paid[picks[1]] == true)
	Daily.count(fay, picks[1], 1000)
	local eggs = #save.hatching + #save.queue
	check("...never twice", save.money == before + Config.Goals.least and eggs == 1)
	for name in Config.Goals.list do
		if not table.find(picks, name) then
			Daily.count(fay, name, 1000)
		end
	end
	check("...and only for the day's own three", save.money == before + Config.Goals.least)
	-- (Every kind there is, is counted by something: a goal nobody could ever do is worse than none.)
	do
		local counted = {}
		local real, counts = Daily.count, table.clone(save.counts)
		Daily.count = function(_, kind)
			counted[kind] = true
		end
		Load.module("src/server/Services/RoundService").onReport(p, { hits = 1, outs = 2, grabs = 1, held = 1, won = 1, best = 1, snatched = 1, lastSteals = 0, fires = 1, finer = 1, downs = 0, weapon = "Bat" })
		Load.module("src/server/Services/Bases").onHatch(p)
		Daily.count, save.counts = real, counts
		local all = true
		for name in Config.Goals.list do
			all = all and counted[name] == true
		end
		for _, g in Config.MoreGoals.list do
			all = all and counted[g.kind] == true
		end
		check("...and there's something counting every kind of goal", all)
	end
	Daily.count(fay, picks[2], 1000)
	Daily.count(fay, picks[3], 1000)
	check("all three: a cocoon as well", #save.hatching + #save.queue == eggs + 1 and save.hatching[#save.hatching].rarity == Config.Goals.gift and save.goals.gift)
	do
		-- After the three: one more, always.
		local More, said, show, S = Config.MoreGoals, {}, Bases.show, save.more
		Bases.show = function(player, kind, e)
			table.insert(said, { kind = kind, e = e })
			return show(player, kind, e)
		end
		local varied, kinds = true, {}
		for n = 0, #More.list do
			local g, after = Goals.more({ n = n, did = 0, done = 0, swap = 0 }, 561), Goals.more({ n = n + 1, did = 0, done = 0, swap = 0 }, 561)
			varied = varied and g.kind ~= after.kind
			kinds[g.kind] = true
		end
		local n = 0
		for _ in kinds do
			n += 1
		end
		check("extra goals: a dozen and more kinds, never the same twice running", varied and n == #More.list and n >= 12, n)
		local g = Goals.more(S, 561)
		for _, x in More.list do
			if x.kind ~= g.kind then
				Daily.count(fay, x.kind, 1)
				break
			end
		end
		check("...only the one it is now counts", S.did == 0 and S.n == 0)
		local cash = save.money
		Daily.count(fay, g.kind, 0.5)
		check("...a bit at a time", S.did == 0.5 and #said == 0)
		Daily.count(fay, g.kind, 1000)
		check("...paid when it's done, and there's the next", save.money == cash + Goals.morePay(Bases.earns(fay)) and S.done == 1 and S.n == 1 and S.did == 0 and said[1].kind == "more" and said[1].e.cocoon == nil and Goals.more(S, 561).kind ~= g.kind)
		-- (Another instead: once, till they've finished one.)
		local function ask(what)
			Load.clock += 1
			Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(fay, what)
		end
		ask("swap")
		check("...it can be swapped", S.n == 2 and not Goals.swaps(S, now) and S.done == 1)
		ask("swap")
		check("...but not round and round till it's an easy one", S.n == 2)
		check("...and again the day after, so nobody's stuck with one", Goals.swaps(S, now + 86400))
		local had, got = #save.hatching + #save.queue, {}
		for _ = 1, More.every * #More.gifts - 1 do
			Daily.count(fay, Goals.more(S, 561).kind, 1000)
		end
		for _, x in said do
			if x.kind == "more" and x.e.cocoon then
				table.insert(got, x.e.cocoon)
			end
		end
		check("...and every fifth brings a cocoon", table.concat(got, " ") == table.concat(More.gifts, " ") and #save.hatching + #save.queue == had + #More.gifts and Goals.swaps(S, now), table.concat(got, " "))
		check("...said beforehand just as it comes", Goals.gift(5) == More.gifts[1] and select(2, Goals.toGift(5)) == 5 and Goals.toGift(9) == More.gifts[2] and select(2, Goals.toGift(9)) == 1 and Goals.gift(4) == nil and Goals.gift(5 * #More.gifts + 5) == More.gifts[1])
		-- (Two running: it's however many it is, not one more each time.)
		while Goals.more(S, 561).kind ~= "Row" do
			S.n += 1
		end
		S.did = 0
		Daily.count(fay, "Row", 1)
		Daily.count(fay, "Row", 0)
		Daily.count(fay, "Row", 1)
		check("...a run that's broken starts again", S.did == 1 and Goals.more(S, 561).kind == "Row")
		-- Weapon mastery.
		local Mastery = Load.module("src/shared/Mastery")
		table.clear(said)
		save.mastery, S.did = {}, 0
		local lift = Economy.lift(save)
		local r = { hits = 10, outs = 2, grabs = 1, held = 1, won = 1, best = 0, snatched = 0, lastSteals = 0, fires = 0, finer = 0, downs = 0, weapon = "Bat" }
		Daily.used(fay, r)
		check("mastery: hits, knockouts and wins with a weapon count for it", save.mastery.Bat == Mastery.gain("Bat", 10, 2, 1) and save.mastery.Bat == 30 and #said == 0, save.mastery.Bat)
		save.mastery.Bat = Config.Mastery.ranks[1].at - 1
		cash = save.money
		Daily.used(fay, r)
		check("...at a rank: money, word of it, and every pet earns more for good", said[1] ~= nil and said[1].kind == "mastery" and said[1].e.rank == 1 and save.money == cash + said[1].e.amount and math.abs(Economy.lift(save) / lift - (1 + Config.Mastery.lift)) < 1e-9)
		local Round = Load.module("src/server/Services/RoundService")
		check("...and it's seen on the weapon in their hand", Round.mastery(fay, "Bat") == 1 and Round.mastery(fay, "Pillow") == 0)
		r.weapon = "Storm"
		Daily.used(fay, r)
		check("...one that was only lent isn't theirs to master", save.mastery.Storm == nil)
		local quick, slow = Mastery.gain("Squeaker", 20, 0, 0), Mastery.gain("Anchor", 20, 0, 0)
		check("...and a hit's worth what it does", quick < slow and Mastery.rank(6000) == Mastery.MOST and Mastery.next(6000) == nil and Mastery.rank(nil) == 0)
		-- The book: golden and starlit.
		local from = #Load.sent + 1
		local function stamps()
			local list = {}
			for k = from, #Load.sent do
				local x = Load.sent[k]
				if x.name == "Show" and x.to == fay and x.args[1].kind == "stamp" then
					table.insert(list, x.args[1])
				end
			end
			return list
		end
		save.shine = { Gold = {}, Starlit = {} }
		cash = save.money
		Bases.addPet(fay, "pup", "Gold")
		check("a golden pet goes in the book, with something for it", save.shine.Gold.pup and #stamps() == 1 and stamps()[1].page == nil and save.money == cash + stamps()[1].amount)
		Bases.addPet(fay, "pup", "Gold")
		Bases.addPet(fay, "pup")
		check("...once", #stamps() == 1)
		local before2 = Economy.setLift(save.found, save.shine)
		for _, o in Economy.odds("Common") do
			if o.id ~= "pup" then
				save.shine.Gold[o.id] = true
			end
		end
		save.shine.Gold.pup = nil
		Bases.addPet(fay, "pup", "Gold")
		check("...and the whole page of them golden: 5% more, for good", stamps()[2].page == "Common" and math.abs(Economy.setLift(save.found, save.shine) - before2 - Config.Economy.setLift) < 1e-9)
		Bases.show = show
		save.shine, save.mastery, save.more = { Gold = {}, Starlit = {} }, {}, { n = 0, did = 0, done = 0, swap = 0 }
	end
	do
		-- The Cocoon Road: a round's a step, a win's two, and what's passed is theirs, once.
		local Road, S = Load.module("src/shared/Road"), Config.Road.stops
		local said = {}
		local show = Bases.show
		Bases.show = function(player, kind, e)
			if kind == "road" then
				table.insert(said, e)
			end
			return show(player, kind, e)
		end
		local report = Load.module("src/server/Services/RoundService").onReport
		local real = Daily.count
		Daily.count = function() end
		local function round(won, did)
			report(fay, { hits = if did == false then 0 else 3, outs = 0, grabs = if did == false then 0 else 2, held = 0, won = won, best = 0, snatched = 0, lastSteals = 0, fires = 0, finer = 0, downs = 0, weapon = "Bat" })
		end
		local function steps()
			return Road.steps(save.walk, Load.clock + 5000)
		end
		local counts, awards = table.clone(save.counts), table.clone(save.awards)
		save.walk = { day = 0, steps = 0 }
		local cash, had = save.money, #save.hatching + #save.queue
		round(0, false)
		check("the road: a round stood through isn't a step", steps() == 0 and #said == 0)
		round(0)
		check("...one played is, and the first pays there and then", steps() == 1 and #said == 1 and said[1].money == Road.pay(S[1], Bases.earns(fay)) and save.money == cash + said[1].money, steps())
		round(1)
		check("...one won is two, and the cocoon waiting there is theirs", steps() == 3 and #said == 2 and said[2].cocoon == S[2].cocoon and #save.hatching + #save.queue == had + 1, steps())
		for _ = 1, 9 do
			round(1)
		end
		check("...it has an end: all of it once, and nothing more that day", steps() == Road.LONG and #said == #S and said[#S].last and #save.hatching + #save.queue == had + 3, steps() .. " " .. #said)
		check("...and the next one starts the day after", Road.steps(save.walk, Load.clock + 5000 + 86400) == 0 and Road.next(0).at == S[1].at)
		check("...a real evening: about eight rounds, with half of them won", Road.LONG / 1.5 >= 6 and Road.LONG / 1.5 <= 9)
		Bases.show, Daily.count = show, real
		save.counts, save.awards = counts, awards
	end
	save.goals.day -= 1
	Daily.count(fay, picks[1], 1)
	check("a new day starts from nothing", save.goals.did[picks[1]] == 1 and not save.goals.paid[picks[1]] and not save.goals.gift)
	local line = save.queue
	save.queue = table.create(Config.Economy.waiting, "Common")
	Bases.give(fay, "Common")
	local full = #save.queue
	for _, name in picks do
		Daily.count(fay, name, 1000)
	end
	check("...and the cocoon for all three comes however long the line at home is", full == Config.Economy.waiting and save.queue[#save.queue] == Config.Goals.gift)
	save.queue = line
	-- Fusing.
	save.pets = {}
	for k = 1, 5 do
		table.insert(save.pets, { uid = 700 + k, id = "pup", level = if k == 2 then 4 else 1 })
	end
	table.insert(save.pets, { uid = 706, id = "pup", level = 1, finish = "Gold" })
	save.buddy = 705
	ask(fay, "fuse", 701)
	tick(1)
	local function find(uid)
		for _, p in save.pets do
			if p.uid == uid then
				return p
			end
		end
		return nil
	end
	check("three alike become one golden one", #save.pets == 4 and find(701).finish == "Gold")
	check("...the least trained of the others are used, and whoever walked with them still does", find(702) ~= nil and find(702).level == 4 and find(705) == nil and save.buddy == 701)
	ask(fay, "fuse", 702)
	tick(1)
	check("two aren't enough", #save.pets == 4 and find(702).finish == nil)
	ask(fay, "fuse", 999)
	ask(fay, "fuse", "pup")
	ask(fay, "fuse")
	check("...nor is a pet they don't have", #save.pets == 4)
	tick(2)
	table.insert(save.pets, { uid = 707, id = "pup", level = 1, finish = "Gold" })
	ask(fay, "fuse", 706)
	tick(1)
	check("three golden ones make a starlit one", find(706).finish == "Starlit" and #save.pets == 3)
	for k = 1, 2 do
		table.insert(save.pets, { uid = 710 + k, id = "pup", level = 1, finish = "Starlit" })
	end
	ask(fay, "fuse", 706)
	tick(1)
	check("...and there it ends", #save.pets == 5)
	-- (What a show left on them.)
	save.pets = { { uid = 721, id = "pup", level = 1, mutation = "Frozen" }, { uid = 722, id = "pup", level = 1, mutation = "Cosmic" }, { uid = 723, id = "pup", level = 1 } }
	ask(fay, "fuse", 721)
	tick(1)
	check("three fused keep the best mutation of the three", #save.pets == 1 and save.pets[1].mutation == "Cosmic" and save.pets[1].finish == "Gold" and string.find(fay:GetAttribute("Buddy") or "", "Gold+Cosmic", 1, true) ~= nil, fay:GetAttribute("Buddy"))
	save.pets = { { uid = 706, id = "pup", level = 1, finish = "Starlit" } }
	-- Trading up.
	save.pets, save.hatching, save.queue, save.buddy = {}, {}, {}, 801
	for k = 1, 7 do
		table.insert(save.pets, { uid = 800 + k, id = if k < 4 then "pup" else "tabby", level = if k == 5 then 6 else 1 })
	end
	table.insert(save.pets, { uid = 808, id = "pup", level = 1, finish = "Gold" })
	table.insert(save.pets, { uid = 809, id = "fox", level = 1 })
	table.insert(save.pets, { uid = 810, id = "pup", level = 1, mutation = "Shocked" })
	local function traded(about: any): boolean
		local pets = #save.pets
		ask(fay, "trade", about)
		tick(1)
		return #save.pets < pets
	end
	check("a trade needs five that are theirs, of one kind, each named once: anything else does nothing", not traded(nil) and not traded("Common") and not traded({}) and not traded({ kind = "Common" })
		and not traded({ kind = "Common", pets = "all" }) and not traded({ kind = "Common", pets = { 802, 803, 804, 805 } }) and not traded({ kind = "Common", pets = { 802, 802, 802, 802, 802 } })
		and not traded({ kind = "Common", pets = { 802, 803, 804, 805, 999 } }) and not traded({ kind = "Common", pets = { 802, 803, 804, 805, 809 } }) and not traded({ kind = "Uncommon", pets = { 802, 803, 804, 805, 806 } })
		and not traded({ kind = "Blessed", pets = { 802, 803, 804, 805, 806 } }) and not traded({ kind = "Dusk", pets = { 802, 803, 804, 805, 806 } }) and not traded({ kind = 5, pets = { 0 / 0, 1 / 0, {}, true, "x" } }) and #save.queue + #save.hatching == 0)
	check("...never a golden or a mutated one, nor whoever's walking with them", not traded({ kind = "Common", pets = { 810, 803, 804, 805, 806 } }) and not traded({ kind = "Common", pets = { 808, 803, 804, 805, 806 } }) and not traded({ kind = "Common", pets = { 801, 803, 804, 805, 806 } }))
	local may = Economy.tradable(save.pets, save.buddy, "Common")
	check("...spare ones are put forward first, and the best earner last", #may == 6 and may[6].uid == 805 and may[1].uid ~= 801)
	check("five of a kind become a cocoon of the next", traded({ kind = "Common", pets = { 802, 803, 804, 806, 807 } }) and #save.pets == 5 and #save.hatching == 1 and save.hatching[1].rarity == "Uncommon" and save.counts.Trade == 1)
	check("...and it can't be done twice with the same five", not traded({ kind = "Common", pets = { 802, 803, 804, 806, 807 } }) and save.counts.Trade == 1)
	check("every kind on the ladder leads to the next, and the finest to nothing", Economy.nextKind("Common") == "Uncommon" and Economy.nextKind("Celestial") == "Secret" and Economy.nextKind("Ethereal") == "Blessed" and Economy.nextKind("Blessed") == nil and Economy.nextKind("Dusk") == nil and Economy.nextKind("Frostlight") == nil)
	do
		local pets, hatching, queue, buddy = save.pets, save.hatching, save.queue, save.buddy
		save.pets, save.hatching, save.queue, save.buddy = {}, {}, {}, -1
		for k = 1, 5 do
			table.insert(save.pets, { uid = 820 + k, id = "tabby", level = 1 })
		end
		check("...nor by somebody who'd have no pet left", not traded({ kind = "Common", pets = { 821, 822, 823, 824, 825 } }) and #save.pets == 5 and #save.hatching + #save.queue == 0)
		save.pets, save.hatching, save.queue, save.buddy = pets, hatching, queue, buddy
	end
	-- Awards.
	local Awards, Given = Load.module("src/shared/Awards"), Load.module("src/server/Services/Awards")
	Given.look(fay)
	check("awards: a trade is one, paid once", save.awards.Trade == true and save.awards.Shiny == true and not save.awards.Star)
	local had = save.money
	Given.look(fay)
	check("...and never again", save.money == had)
	save.counts.Snatch, save.found = 99, {}
	Given.played(fay, { outs = 30, won = 1, snatched = 1, lastSteals = 1 })
	Given.look(fay)
	check("...a round counts towards them", save.awards.Bonk and save.awards.Thief and save.awards.Hands and save.awards.Last and save.counts.Row == 1 and save.money >= had + 4 * Config.Awards.least)
	Given.played(fay, { outs = 0, won = 1 })
	Given.played(fay, { outs = 0, won = 0 })
	Given.played(fay, { outs = 0, won = 1 })
	check("...wins in a row start again after a round without one", save.counts.Row == 1 and save.counts.Rows == 2 and not save.awards.Row)
	local whole = true
	for _, a in Awards.list do
		local n = Awards.done(Load.module("src/server/Services/Data").TEMPLATE, a.id)
		whole = whole and n == 0 and #a.line <= 52 and #a.name <= 18
	end
	check("...somebody new has none of them, and each says in a line what it's for", whole)
	-- Stars.
	save.money = 1e9
	ask(fay, "evolve")
	tick(0.5)
	check("no star until everything's trained", save.stars == 0 and save.money > 9e8)
	save.levels = { speed = 10, strength = 10, power = 10, grip = 10 }
	save.money = Config.Stars.price - 1
	ask(fay, "evolve")
	tick(0.5)
	check("...or without the money", save.stars == 0)
	save.money = Config.Stars.price + 5
	local kept, income = #save.pets, Bases.earns(fay)
	local cocoons = #save.hatching + #save.queue
	ask(fay, "evolve")
	tick(1)
	-- (An award or two may pay in the same second.)
	check("a star: paid for, and everything kept, training too", save.stars == 1 and save.money < Config.Stars.price / 2 and save.levels.speed == 10 and save.levels.grip == 10 and #save.pets == kept, save.stars .. " " .. save.money .. " " .. #save.pets .. " " .. kept)
	check("...pets earn more for good, with a cocoon and a trail to show for it", math.abs(Bases.earns(fay) / income - 1.25) < 1e-6 and #save.hatching + #save.queue == cocoons + 1 and save.styles.Zenith == true)
	check("...and everyone can see it", fay:GetAttribute("Stars") == 1)
	save.money = 1e9
	ask(fay, "evolve")
	tick(1)
	check("...the next asks for ten levels more of each", save.stars == 1 and Economy.starLevel(1) == 20 and Economy.starLevel(9) == 100)
	check("each one costs more, and there's an end to them", Economy.starPrice(1) == math.ceil(Config.Stars.price * Config.Stars.times) and Economy.starPrice(Config.Stars.most) == nil)
	quit(fay)
	tick(1)
end

---------------------------------------------------------------------------------------------------
-- 4. A base
---------------------------------------------------------------------------------------------------
do
	local cat = join("Cat", 503)
	tick(0.5)
	local home = homeOf(cat)
	local save = home.save
	local shelf = Storage.Homes["Home" .. home.k]
	local at = rootOf(cat.Character).CFrame.Position
	check("someone new appears inside their own base, facing in", (Vector3.new(at.X, 0, at.Z) - Vector3.new((home.frame * Plot.Arrive).X, 0, (home.frame * Plot.Arrive).Z)).Magnitude < 1 and rootOf(cat.Character).CFrame.LookVector:Dot(home.frame.LookVector) > 0.9)
	check("...with a cocoon already opening, almost ready", #save.hatching == 1 and save.hatching[1].of == E.starter.open and string.find(shelf:GetAttribute("Nests"), "1:Common:", 1, true) == 1)
	local base = Workspace.Lobby.Bases["Base" .. home.k]
	check("...and their name over the door", label(base, "Owner", "Name") == "Cat's Base" and label(base, "Owner", "Money") == "$0")
	stand(cat, Plot.Nests[1] + Vector3.new(-5, 0, 0))
	ask(cat, "open", 1)
	check("a cocoon can't be opened early", #save.pets == 0)
	tick(E.starter.open)
	stand(cat, Plot.Nests[1] + Vector3.new(-60, 0, 40))
	ask(cat, "open", 1)
	check("...or from the other side of the island", #save.pets == 0)
	stand(cat, Plot.Nests[1] + Vector3.new(-5, 0, 0))
	ask(cat, "open", 1)
	tick(0.8)
	local said = lastSent("Show")
	check("a pet hatches, joins the collection and is told to its owner", #save.pets == 1 and #save.hatching == 0 and said.to == cat and said.args[1].kind == "hatched" and said.args[1].id == save.pets[1].id and said.args[1].new == true and shelf:GetAttribute("Pets") == "1:" .. save.pets[1].id .. ":1:" .. (save.pets[1].finish or "") .. ":")
	check("...and walks with them from then on", cat:GetAttribute("Buddy") == save.pets[1].id .. ":" .. (save.pets[1].finish or "") .. ":1")
	check("...and the arrow moves on", save.step == 2)
	local income = Economy.income(save.pets, save.spaces)
	local pad = save.pad
	tick(10)
	check("it earns while you play", math.abs(save.pad - pad - income * 10) < income * 0.6 + 0.01, save.pad - pad)
	stand(cat, Plot.Pad)
	tick(0.5)
	check("standing on the pad collects it", save.money >= E.starter.pad and save.pad < income and save.step == 3)
	-- Training.
	stand(cat, Plot.Stations[1].at + Vector3.new(4, 0, 0))
	local money, run = save.money, cat.Character:FindFirstChildOfClass("Humanoid").WalkSpeed
	ask(cat, "train", "speed")
	tick(0.3)
	check("training takes the price and starts a workout on the machine", save.money == money - Economy.trainPrice(0) and save.levels.speed == 1 and cat.Character:GetAttribute("Training") == "speed" and rootOf(cat.Character).Anchored)
	ask(cat, "ride")
	ask(cat, "train", "grip")
	tick(1)
	check("...nothing else until it's done", save.levels.grip == 0 and cat:GetAttribute("Place") == "home")
	tick(E.trainTime)
	check("then they're faster, and the sign over the treadmill says so", cat.Character:GetAttribute("Training") == nil and not rootOf(cat.Character).Anchored and cat.Character:FindFirstChildOfClass("Humanoid").WalkSpeed > run and base.Station1.Board.Words.Level.Text == "Level 1")
	save.money = 0
	stand(cat, Plot.Stations[4].at + Vector3.new(4, 0, 0))
	ask(cat, "train", "grip")
	check("no money, no training: told what's missing", save.levels.grip == 0 and lastSent("Show").args[1].kind == "poor")
	-- More cocoons than nests.
	for _ = 1, 12 do
		Bases.give(cat, "Rare")
	end
	tick(0.6)
	check("ten cocoons open side by side, the rest wait their turn", E.nests == #Plot.Nests and #save.hatching == 10 and #save.queue == 2)
	tick(Config.Rarities.Rare.open)
	stand(cat, Plot.Nests[3] + Vector3.new(-5, 0, 0))
	for n = 1, 10 do
		tick(0.5)
		ask(cat, "open", n)
	end
	tick(0.6)
	check("...and move up as nests come free", #save.pets == 11 and #save.hatching == 2 and #save.queue == 0, #save.pets .. " " .. #save.hatching)
	for _ = 1, 6 do
		table.remove(save.pets)
	end
	-- Pets.
	save.money = 1e6
	local pet = save.pets[2]
	local plain = Economy.petIncome(pet)
	ask(cat, "upgradePet", pet.uid)
	check("a pet can be levelled up, and earns more", pet.level == 2 and Economy.petIncome(pet) > plain and save.money == 1e6 - math.ceil(plain * E.petUpgrade))
	for _ = 1, 8 do
		tick(0.5)
		ask(cat, "upgradePet", pet.uid)
	end
	check("...to level five at most", pet.level == E.petLevels)
	tick(1)
	money = save.money
	ask(cat, "sellPet", save.pets[3].uid)
	check("a pet can be sold", #save.pets == 4 and save.money > money)
	for _ = 1, 6 do
		tick(0.5)
		ask(cat, "sellPet", save.pets[1].uid)
	end
	check("...but never the last one", #save.pets == 1)
	tick(1)
	ask(cat, "space")
	check("the pet stand can grow", save.spaces == E.spaces + 1)
	-- Weapons.
	tick(1)
	money = save.money
	ask(cat, "weapon", "Glove")
	check("a weapon is bought once, and in hand", save.weapons.Glove and save.weapon == "Glove" and save.money == money - Config.Weapons.Glove.price)
	ask(cat, "weapon", "Bat")
	ask(cat, "weapon", "Glove")
	check("...then changing is free", save.weapon == "Glove" and save.money == money - Config.Weapons.Glove.price)
	do
		-- (What money goes on is counted for the owner, once a purchase; and Roblox failing stops nothing.)
		local gloves, sorts, right = 0, {}, true
		for _, s in spent do
			gloves += if s.who == "Cat" and s.on == "Weapon" and s.what == "Glove" then 1 else 0
			right = right and s.flow == "Sink" and s.price > 0 and s.left >= 0 and s.what ~= ""
			sorts[s.on] = true
		end
		local n = 0
		for _ in sorts do
			n += 1
		end
		check("what money goes on is counted for the owner, once for each thing", gloves == 1 and right and sorts.Training and sorts.Stand and n <= 9, gloves .. " " .. n)
	end
	-- Abilities: bought once, four carried, and they change places.
	tick(2) -- (a few asks a second at most)
	save.money = 1e6
	ask(cat, "ability", { name = "Dash" })
	ask(cat, "ability", { name = "Shield" })
	ask(cat, "ability", { name = "Repel" })
	local A = Config.Abilities
	check("abilities are bought into the free slots", save.abilities.Dash and save.abilities.Repel and save.slots[1] == "Dash" and save.slots[2] == "Shield" and save.money == 1e6 - A.Dash.price - A.Shield.price - A.Repel.price)
	ask(cat, "ability", { name = "Repel", slot = 1 })
	local first = table.concat(save.slots, " ")
	ask(cat, "ability", { name = "Shield", slot = 4 })
	check("...swapping slots is free, and nothing is in both", first == "Repel Shield Dash " and table.concat(save.slots, " ") == "Repel  Dash Shield" and save.money == 1e6 - A.Dash.price - A.Shield.price - A.Repel.price, first .. " / " .. table.concat(save.slots, " "))
	tick(2)
	ask(cat, "ability", { name = "Repel", slot = 1 })
	ask(cat, "ability", { name = "Dash", slot = "1" })
	ask(cat, "ability", { name = "Dash", slot = 5 })
	ask(cat, "ability", { name = "Dash", slot = 2.5 })
	check("...one can be put away, and there are four slots, no more", table.concat(save.slots, " ") == "  Dash Shield" and #save.slots == 4, table.concat(save.slots, " "))
	tick(2)
	money = save.money
	ask(cat, "style", "Skyline")
	ask(cat, "style", "Orbit")
	check("a trail and an aura, bought and worn where everyone can see", save.trail == "Skyline" and save.aura == "Orbit" and cat.Character:GetAttribute("Trail") == "Skyline" and cat.Character:GetAttribute("Aura") == "Orbit" and save.money == money - Config.Styles.Skyline.price - Config.Styles.Orbit.price)
	ask(cat, "style", "Skyline")
	check("...and taken off again, still theirs", save.trail == "" and cat.Character:GetAttribute("Trail") == nil and save.styles.Skyline and save.money == money - Config.Styles.Skyline.price - Config.Styles.Orbit.price)
	-- Nonsense.
	local was = Load.copy(save)
	tick(2)
	for _, about in { "nothing", 0 / 0, -1, 1e9 } do
		for _, what in { "open", "train", "upgradePet", "sellPet", "weapon", "ability", "style", "setting", "give me money" } do
			ask(cat, what, about)
			tick(0.2)
		end
	end
	ask(cat, "setting", { music = 0 / 0, sounds = "loud", calm = 3 })
	ask(cat, "setting", { music = 9 })
	check("nonsense from a client changes nothing", save.money == was.money and #save.pets == #was.pets and save.weapon == was.weapon and save.settings.music == 1 and save.settings.sounds == 1 and save.settings.calm == false)
	-- Going away and coming back.
	quit(cat)
	check("the base is free again", shelf:GetAttribute("Owner") == nil and label(base, "Owner", "Name") == "Free base" and Bases.peek().places[home.k] == nil)
	local kept = Load.saves["503"]
	check("everything is saved", kept.money == save.money and #kept.pets == #save.pets and kept.weapons.Glove == true and kept.levels.speed == 1)
	local hour = 3600
	Load.clock += 20 * hour
	cat = join("Cat", 503)
	tick(0.3)
	save = homeOf(cat).save
	income = Economy.income(save.pets, save.spaces, Economy.lift(save))
	local made = income * E.awayShare * E.awayHours * hour
	check("back after a day: pets earned a quarter, for eight hours at most", math.abs(save.pad - kept.pad - made) < income * 2, save.pad .. " " .. made)
	check("...and the cocoons are ready", #save.hatching == 2 and save.hatching[1].opens < Workspace:GetServerTimeNow())
	quit(cat)
	-- A save with something in it the game no longer has.
	Load.saves["504"] = Load.copy(kept)
	Load.saves["504"].weapon = "Banana"
	Load.saves["504"].slots = { "Laser", "Grip" }
	Load.saves["504"].trail = "Rainbow"
	table.insert(Load.saves["504"].pets, { uid = 99, id = "mammoth", level = 3 })
	table.insert(Load.saves["504"].hatching, { nest = 3, rarity = "Cosmic", opens = 0, of = 5 })
	Load.saves["504"].pets[1].finish = "Rainbow"
	Load.saves["504"].pets[1].mutation = "Radioactive"
	Load.saves["504"].buddy = "all of them"
	Load.saves["504"].shine = { Gold = { nobody = true, fox = 7 }, Starlit = {} }
	Load.saves["504"].mastery = { Bat = -4, Nothing = 9, Slap = 0 / 0, Pillow = 450.7 }
	Load.saves["504"].more = { n = -1, did = 0 / 0, done = 2.5, swap = "yes" }
	local dan = join("Dan", 504)
	tick(1)
	save = homeOf(dan).save
	check("a save holding something that's gone from the game still opens", save.weapon == "Bat" and save.slots[1] == "" and save.slots[2] == "" and save.trail == "" and save.pets[1].finish == nil and save.buddy == 0 and #save.pets == #kept.pets and #save.hatching == 2)
	check("...and so does nonsense in the book, the weapons and the goals", next(save.shine.Gold) == nil and save.mastery.Nothing == nil and save.mastery.Bat == 0 and save.mastery.Slap == 0 and save.mastery.Pillow == 450 and save.more.n == 0 and save.more.did == 0 and save.more.done == 2 and save.more.swap == 0, tostring(save.mastery.Pillow) .. " " .. save.more.done)
	do
		-- (And one from before there was any of that: what they have in gold is in the book already.)
		local old = Load.copy(kept)
		old.shine, old.mastery, old.more = nil, nil, nil
		old.pets[1].finish = "Starlit"
		Load.saves["577"] = old
		local ned = join("Ned", 577)
		tick(1)
		local had = homeOf(ned).save
		check("an older save opens with its golden and starlit pets in the book", had.shine.Starlit[old.pets[1].id] == true and next(had.shine.Gold) == nil and next(had.mastery) == nil and had.more.done == 0)
		quit(ned)
	end
	-- Pets in a finish, who walks with them, and what isn't for sale.
	table.insert(save.pets, { uid = 201, id = "dragon", level = 1, finish = "Gold" })
	table.insert(save.pets, { uid = 202, id = "dragon", level = 1 })
	check("a golden pet earns twice as much", Economy.petIncome(save.pets[#save.pets - 1]) == 2 * Economy.petIncome(save.pets[#save.pets]))
	ask(dan, "buddy", 202)
	tick(1)
	do
		local plain = save.pets[#save.pets]
		local before, whole = Economy.petIncome(plain), true
		for name, m in Config.Mutations do
			plain.mutation = name
			whole = whole and math.abs(Economy.petIncome(plain) / before - m.worth) < 0.01
		end
		plain.mutation = "Molten"
		check("a mutated pet earns as much more as its mutation says, and only a better one takes its place", whole and Economy.takes(plain, "Cosmic") and not Economy.takes(plain, "Molten") and not Economy.takes(plain, "Shocked") and not Economy.takes(plain, "Rainbow"))
		plain.mutation = nil
	end
	check("the pet you pick walks with you", dan:GetAttribute("Buddy") == "dragon::202")
	ask(dan, "buddy", 202)
	tick(1)
	check("...until you send it home", dan:GetAttribute("Buddy") == nil and save.buddy == -1)
	ask(dan, "buddy", 987654)
	ask(dan, "buddy", { 1 })
	tick(1)
	check("...and only one you have", save.buddy == -1)
	save.money = 1e9
	ask(dan, "style", "Halo")
	ask(dan, "style", "Champion")
	tick(1)
	ask(dan, "style", "Snowfall")
	check("a trail that's earned can't be bought, or had for nothing", save.styles.Halo == nil and save.styles.Champion == nil and save.styles.Snowfall == nil and save.money == 1e9)
	save.won = 99
	local from = #Load.sent + 1
	Bases.won(dan)
	tick(0.5)
	check("a hundred wins earn it", save.styles.Champion == true and save.styles.Halo == nil and #shownSince("earned", from) == 1)
	-- Everybody hears about a fine one.
	table.clear(Load.sent)
	table.insert(save.hatching, { nest = 4, rarity = "Celestial", opens = 0, of = 5 })
	stand(dan, Plot.Nests[4] + Vector3.new(-5, 0, 0))
	tick(1)
	ask(dan, "open", 4)
	local heard = lastSent("News")
	check("a Celestial pet is news for the whole server", heard ~= nil and heard.args[1].kind == "hatched" and heard.args[1].name == "Dan" and Load.module("src/shared/Pets").byId[heard.args[1].id].rarity == "Celestial")
	-- World numbers: real ones, or none.
	local first = save.pets[#save.pets]
	check("with Roblox's count out of reach a fine pet has no number, and nobody's told one", first.no == nil and heard.args[1].no == nil and #shownSince("numbered", 1) == 0)
	do
		local counts = {}
		Load.board = {
			IncrementAsync = function(_, key, by)
				counts[key] = (counts[key] or 0) + by
				return counts[key]
			end,
			SetAsync = function() end,
			GetSortedAsync = function()
				return {
					GetCurrentPage = function()
						local list = {}
						for key, value in counts do
							table.insert(list, { key = key, value = value })
						end
						return list
					end,
				}
			end,
		}
		for _, pet in Load.module("src/shared/Pets").list do
			counts[pet.id] = 41
		end
		table.clear(Load.sent)
		table.insert(save.hatching, { nest = 4, rarity = "Mythic", opens = 0, of = 5 })
		ask(dan, "open", 4)
		tick(0.5)
		local pet, news, told = save.pets[#save.pets], lastSent("News"), shownSince("numbered", 1)
		check("a Mythic pet gets the next number there is in the world, for good", pet.no == 42 and #told == 1 and told[1].uid == pet.uid and told[1].no == 42, pet.no)
		check("...everyone's told it once, with its number", news.args[1].kind == "hatched" and news.args[1].id == pet.id and news.args[1].no == 42)
		local where = Storage.Homes["Home" .. homeOf(dan).k]
		check("...and it's on its stand for everybody", string.find(where:GetAttribute("Pets"), pet.uid .. ":" .. pet.id .. ":1:" .. (pet.finish or "") .. ":42", 1, true) ~= nil, where:GetAttribute("Pets"))
		check("...the Pet Book knows how many there have been", Storage.Counts:GetAttribute(pet.id) == 42)
		from = #Load.sent + 1
		table.insert(save.hatching, { nest = 4, rarity = "Epic", opens = 0, of = 5 })
		ask(dan, "open", 4)
		tick(5)
		check("an Epic one hasn't a number", save.pets[#save.pets].no == nil and #shownSince("numbered", from) == 0)
		local twins = { uid = 9001, id = "dragon", level = 1, no = 12 }
		for _, o in { twins, { uid = 9002, id = "dragon", level = 1, no = 7 }, { uid = 9003, id = "dragon", level = 1 } } do
			table.insert(save.pets, o)
		end
		ask(dan, "fuse", 9001)
		check("three fused keep the lowest number", twins.finish == "Gold" and twins.no == 7, twins.no)
		-- (One that couldn't be had at the time is asked for again the next time they're here.)
		local id = dan.UserId
		quit(dan)
		dan = join("Dan", id)
		tick(9)
		local again
		for _, o in homeOf(dan).save.pets do
			again = if o.uid == first.uid then o else again
		end
		check("a fine pet that went without gets its number the next time they come", again ~= nil and again.no == 42 and counts[first.id] == 42, again and again.no)
		Load.board = nil
	end
	quit(dan)
end
do
	-- A full server: eight bases, eight fighters.
	local crowd = {}
	for k = 1, 8 do
		table.insert(crowd, join("P" .. k, 600 + k))
	end
	tick(0.5)
	local taken, seen = 0, {}
	for _, p in crowd do
		local k = p:GetAttribute("Base")
		taken += if k and not seen[k] then 1 else 0
		seen[k] = true
	end
	check("eight players: a base each", taken == 8)
	local kicked = false
	Load.roblox.implementMethod("Player", "Kick", function(p, why)
		kicked, Load.why = true, tostring(why)
		table.insert(Load.kicked, p.Name)
	end)
	local extra = join("P9", 609)
	tick(0.2)
	check("a ninth is told there's no room", kicked and homeOf(extra) == nil)
	quit(extra)
	check("...and is still somebody new when they find a server with some", Load.profiles["609"].Data.seen == 0)
	for _, p in crowd do
		ask(p, "orin", "snatched")
		ask(p, "ride")
	end
	untilPhase("Look", 12)
	local bots, things = 0, 0
	for _, b in Round.peek().match.bodies do
		bots += if b.bot then 1 else 0
	end
	for _ in Round.peek().match.things do
		things += 1
	end
	check("they ride up together: eight fight over five cocoons, no computer players", bots == 0 and things == 5)
	-- One wins.
	untilPhase("Fight", 10)
	local match = Round.peek().match
	local p = crowd[3]
	local save = homeOf(p).save
	tick(88)
	-- (One of them has one in hand at the end.)
	local thing = match.contest.objects[1]
	local id = "p" .. p.UserId
	for _, o in match.contest.objects do
		if o.holder == id then
			thing = o
		end
	end
	if thing.holder ~= id then
		if thing.holder then
			match.contest:drop(thing.holder, Load.clock)
			match:settle()
		end
		thing.state, thing.holder, thing.grip, thing.maxGrip = "held", id, 1e6, 1e6
		match.contest.fighters[id].holding = 1
	end
	local rarity = match.things[1].rarity
	-- (Today's road walked already: that's paid as well, and has its own test.)
	save.walk = { day = Load.module("src/shared/Goals").day(Load.clock + 5000), steps = 12 }
	local before, cocoons = save.money, #save.hatching
	local from = #Load.sent + 1
	untilPhase("Results", 5)
	tick(0.3)
	local pay = lastSent("Results").args[1].pay[id]
	-- (An award or a goal of the day's that this round finished is paid as well, in the same breath.)
	local besides = 0
	for _, kind in { "awards", "goal" } do
		for _, e in shownSince(kind, from) do
			besides += e.amount or 0
		end
	end
	check("a round pays more the more your pets earn, so it's always worth something", Economy.roundPay(100, 0) == 100 and Economy.roundPay(100, 50) == 100 + 50 * Config.Economy.pay.pets and Economy.roundPay(50, 50) * 2 == Economy.roundPay(100, 50))
	check("whoever is holding one at zero wins it: it's in their incubator at once, and they're paid", save.won >= 1 and #save.hatching == cocoons + 1 and save.hatching[#save.hatching].rarity == rarity and save.money == before + pay + besides and pay >= Config.Economy.pay.round + Config.Economy.pay.win, save.won .. " " .. #save.hatching .. " " .. tostring(pay))
	tick(Config.Round.resultsTime + 1)
	local home = 0
	for _, q in crowd do
		home += if q:GetAttribute("Place") == "home" then 1 else 0
	end
	check("...and the player list shows it", p.leaderstats.Won.Value == save.won)
	-- The board of everyone's wins, on a day when Roblox is too busy to write one of them down.
	do
		local sets, wins = {}, { ["777"] = 40 }
		local other = crowd[2]
		homeOf(other).save.won += 1
		Load.board = {
			SetAsync = function(_, key, value)
				sets[key] = (sets[key] or 0) + 1
				assert(key ~= tostring(other.UserId), "busy")
				wins[key] = value
			end,
			GetSortedAsync = function()
				local list = {}
				for key, value in wins do
					table.insert(list, { key = key, value = value })
				end
				table.sort(list, function(a, b)
					return a.value > b.value
				end)
				return {
					GetCurrentPage = function()
						return list
					end,
				}
			end,
		}
		tick(95)
		local row = Workspace.Lobby.ShopLeaders.Board:FindFirstChild("Row1", true)
		check("one player's wins that can't be written down don't cost everyone the board", string.find(row.Text, "40", 1, true) ~= nil and wins[tostring(p.UserId)] == save.won, row.Text)
		local mine, theirs = sets[tostring(p.UserId)], sets[tostring(other.UserId)]
		tick(95)
		check("...what couldn't be is tried again, and what hasn't changed isn't", sets[tostring(p.UserId)] == mine and sets[tostring(other.UserId)] == theirs + 1, tostring(mine) .. " " .. tostring(theirs))
		Load.board = nil
	end
	check("...and all come home afterwards", home == 8 and phase() == "Idle", home)
	check("a round with nobody but people in it says nothing about how good anyone is", save.skill == Config.Skill.start and Storage.Round:GetAttribute("Rivals") == nil)
	for _, q in crowd do
		quit(q)
	end
end
do
	-- Computer players as good as whoever they meet.
	local uma = join("Uma", 651)
	tick(0.5)
	local save = homeOf(uma).save
	save.skill, save.rides, save.money = 0.6, 20, 500
	Load.sent = {}
	ask(uma, "ride")
	untilPhase("Look", 12)
	local m = Round.peek().match
	check("a good player meets good computer players, and it says so", Config.Skill.rungs[Storage.Round:GetAttribute("Rivals")].name == "Fierce" and m.contest.fighters.p651.skill == 0.6 and m.contest.fighters.bot1.skill == nil)
	untilPhase("Fight", 10)
	local vic = join("Vic", 652)
	tick(0.5)
	homeOf(vic).save.rides = 20
	ask(vic, "ride")
	tick(1)
	check("...somebody arriving part-way is matched as well", m.contest.fighters.p652 ~= nil and math.abs(m.contest.fighters.p652.skill - Load.module("src/shared/Skill").of(homeOf(vic).save)) < 1e-6)
	m.contest.fighters.p651.safe = 0
	m.contest.fighters.p651.health = 1
	for _ = 1, 600 do
		if m.report.outs.p651 > 0 then
			break
		end
		m.contest.fighters.p651.health = math.min(1, m.contest.fighters.p651.health)
		-- (Bots go for whoever has a cocoon.)
		if not m.contest.fighters.p651.holding and m.contest.objects[1].holder == nil then
			local thing = m.contest.objects[1]
			thing.state, thing.holder, thing.grip, thing.maxGrip = "held", "p651", 1e6, 1e6
			m.contest.fighters.p651.holding = 1
		end
		tick(0.1)
	end
	check("knocked out, and they go easier on her till the round's over", m.report.outs.p651 >= 1 and math.abs(m.contest.fighters.p651.skill - (0.6 - Config.Skill.mercy * m.report.outs.p651)) < 1e-6, m.report.outs.p651 .. " " .. tostring(m.contest.fighters.p651.skill))
	m.report.did.p651.swings += 4
	untilPhase("Results", 140)
	tick(0.3)
	local P = Config.Economy.pay
	local r = lastSent("Results").args[1]
	local base = P.round + math.floor(math.min(P.secondsMost, m.report.held.p651 or 0)) * P.second
	for _, w in r.wins do
		base += if w.who == "p651" then P.win else 0
	end
	for _, b in r.best do
		base += if b.who == "p651" then P.best else 0
	end
	base = Economy.roundPay(base, Bases.earns(uma))
	check("...tougher rivals pay more", math.abs(r.pay.p651 - base * 1.35) <= 1, r.pay.p651 .. " " .. base)
	check("the round's been read: her next rivals are a little different, and she isn't told a number", save.skill ~= 0.6 and math.abs(save.skill - 0.6) < 0.15)
	do
		-- (Uma has ridden twenty times and opened nothing: she's counted as far as the ride.)
		local steps, rounds = {}, {}
		for _, c in counted do
			if c.who == "Uma" then
				table.insert(if c.k then steps else rounds, c)
			end
		end
		local s = homeOf(uma).save
		local far = if s.opened == 0 then 3 elseif s.won == 0 then 7 elseif s.opened < 3 then 8 else 11
		local right = #steps == far and s.reached == far
		for k, c in steps do
			right = right and c.k == k
		end
		check("how far she's got is counted for the owner, a step at a time, once each", right, #steps .. " " .. far)
		check("...and her round, by how good her rivals were, whatever Roblox says to it", #rounds == 1 and rounds[1].name == "RoundWon" and rounds[1].field == "Rivals - Fierce" and (rounds[1].value == 1) == (s.won > 0), #rounds)
		s.opened, s.won, s.step = 3, 1, 0
		tick(2.5)
		check("...several at once, if that's how it goes", s.reached == 11 and counted[#counted].name == "Fifteen rounds")
	end
	check("...somebody who came part-way isn't judged by it", homeOf(vic).save.skill == Config.Skill.start)
	local told = false
	for _, s in Load.sent do
		if s.name == "You" and s.args[1].save then
			told = told or s.args[1].save.skill ~= nil
		end
	end
	check("...or sent it", not told)
	quit(vic)
	quit(uma)
	check("it's saved with everything else", Load.profiles["651"].Data.skill == save.skill)
end

---------------------------------------------------------------------------------------------------
-- 4b. Badges
---------------------------------------------------------------------------------------------------
do
	local list = Load.module("src/server/BadgeList")
	local Badges = Load.module("src/server/Services/Badges")
	local theirs, given = badges.theirs, badges.given
	local names, was = {}, {}
	for k, b in list do
		names[k], was[k] = b.id, b.badge
		b.badge = 0
	end
	check("eleven badges: hello, a first pet, a first battle, Vespera beaten, six that go with awards, and the raccoon's", table.concat(names, " ") == "Welcome FirstPet FirstBattle Vespera Buzzer Shiny Pets Star Secret Justice Fire")
	local fresh, all = Load.module("src/server/Services/Data").TEMPLATE, table.clone(Load.module("src/server/Services/Data").TEMPLATE)
	all.awards = { Last = true, Shiny = true, Fifteen = true, Star = true, Hidden = true, Fire = true }
	all.orin = { snatched = true }
	local fit = true
	for k, b in list do
		fit = fit and (k <= 4 or (not b.done(fresh) and b.done(all)))
	end
	check("...the rest only with the award, or the cocoon got back", fit)
	local ids, each = {}, true
	for _, n in was do
		each = each and n >= 0 and n == math.floor(n) and (n == 0 or not ids[n])
		ids[n] = true
	end
	check("no number twice", each)
	table.clear(theirs)
	table.clear(given)
	badges.calls = 0
	local wes = join("Wes", 661)
	tick(3)
	local save = homeOf(wes).save
	check("a badge without a number yet is never asked about", badges.calls == 0 and #given == 0)
	save.opened, save.rides = 0, 0
	for k, b in list do
		b.badge = 100 + k
	end
	tick(3)
	check("walking in gets the first, and only that", #given >= 1 and theirs["661 101"] and not theirs["661 102"] and not theirs["661 103"], table.concat(given, ", "))
	save.opened = 1
	tick(2)
	check("a first pet gets the second", theirs["661 102"] == true and not theirs["661 103"])
	badges.busy = true
	save.rides = 1
	tick(2)
	check("Roblox being busy breaks nothing...", not theirs["661 103"])
	badges.busy = false
	tick(Badges.AGAIN + 2)
	check("...and it's asked again: a first battle gets the third", theirs["661 103"] == true)
	check("Vespera's isn't for just playing", not theirs["661 104"])
	save.vespera.wins = 1
	tick(2)
	check("...it's for beating her", theirs["661 104"] == true)
	local before, asks = #given, badges.calls
	tick(30)
	check("each is given once, and then left alone", #given == before and badges.calls == asks)
	quit(wes)
	tick(2)
	wes = join("Wes", 661)
	tick(3)
	check("back another day: nothing's given twice", #given == before and badges.calls > asks)
	badges.busy = true
	list[1].badge = 200
	quit(wes)
	tick(2)
	wes = join("Wes", 661)
	asks = badges.calls
	tick(Badges.AGAIN * 14)
	check("busy all day: it gives up for this visit", badges.calls - asks <= Badges.TRIES * #list, badges.calls - asks)
	quit(wes)
	for k, b in list do
		b.badge = was[k]
	end
end

---------------------------------------------------------------------------------------------------
-- 4c. The wait before a round
---------------------------------------------------------------------------------------------------
do
	local W = Round.waitFor
	check("all of the server: 3 seconds. Half: 45. One of eight: a minute and a half. Three of five: 45", W(8, 8) == 3 and W(1, 1) == 3 and W(4, 8) == 45 and W(1, 8) == 90 and math.abs(W(3, 5) - 45) < 1e-6, W(3, 5))
	local down = true
	for all = 1, 8 do
		for ready = 1, all do
			local s = W(ready, all)
			down = down and s >= 3 and s <= 90 and (ready == 1 or s <= W(ready - 1, all))
		end
	end
	check("the more there are, the sooner, whatever the size of the server", down)

	-- A server of eight, none of them new to it.
	local state, eight = Storage.Round, {}
	for k = 1, 8 do
		eight[k] = join("Eight" .. k, 670 + k)
	end
	tick(3)
	local function settle(p)
		local save = homeOf(p).save
		save.step, save.rides, save.money = 0, 20, 5000
	end
	for _, p in eight do
		settle(p)
	end
	local function left()
		return Round.peek().endsAt - Load.clock
	end
	local function near(want)
		return phase() == "Break" and math.abs(left() - want) < 0.5
	end
	local function ride(...)
		for _, k in { ... } do
			ask(eight[k], "ride")
		end
		tick(1)
	end
	local function home()
		for _, p in eight do
			ask(p, "home")
		end
		tick(3)
	end
	check("eight here, and nobody up there", phase() == "Idle" and #Load.players == 8, phase() .. " " .. #Load.players)
	ride(1)
	check("one of them rides up: a minute and a half, less the moment it's been", phase() == "Break" and left() > 89 and left() <= 90, left())
	check("...and every screen's told how many", state:GetAttribute("Ready") == 1 and state:GetAttribute("Here") == 8 and state:GetAttribute("Votes") == 0 and state:GetAttribute("Need") == 1)
	tick(10)
	ride(2, 3, 4)
	check("half of them: it comes down to 45", phase() == "Break" and left() > 44 and left() <= 45, left())
	ask(eight[4], "home")
	tick(2)
	check("one goes home again: nobody's wait gets longer", state:GetAttribute("Ready") == 3 and left() < 43, left())
	ride(4, 5, 6, 7)
	check("seven: it comes down again", left() <= W(7, 8) and left() > W(7, 8) - 1.1, left())
	ride(8)
	check("everybody: off it goes", left() <= 3 or phase() == "Look", left())
	untilPhase("Fight", 12)
	check("...all eight in it, and no computer players", state:GetAttribute("Players") == 8 and state:GetAttribute("Bots") == 0)
	home()
	untilPhase("Idle", 20)

	-- Not waiting for anyone.
	press(eight[1], "start")
	tick(0.2)
	check("a vote from home does nothing", eight[1]:GetAttribute("Voted") == nil and phase() == "Idle")
	ride(1)
	press(eight[1], "start")
	tick(0.2)
	check("alone up there, and ready to go: it starts", near(3) and eight[1]:GetAttribute("Voted") == true, left())
	untilPhase("Fight", 12)
	check("...against six computer players, and at home they're told there's room", state:GetAttribute("Players") == 1 and state:GetAttribute("Bots") == 6 and eight[1]:GetAttribute("Voted") == nil)
	ride(2)
	check("...so somebody jumps in", state:GetAttribute("Players") == 2 and state:GetAttribute("Bots") == 5 and Round.peek().riders.p672 ~= nil)
	-- (Nobody has to stand and watch while there's a place, computer players or none.)
	for k = 3, 8 do
		ride(k)
	end
	local fighting = 0
	for _ in Round.peek().match.contest.fighters do
		fighting += 1
	end
	check("...and so does everybody else, even once the computer players have all given up their places", phase() == "Fight" and fighting == 8 and state:GetAttribute("Players") == 8 and state:GetAttribute("Bots") == 0 and Round.peek().riders.p678 ~= nil, fighting .. " " .. tostring(state:GetAttribute("Players")) .. " " .. tostring(state:GetAttribute("Bots")))
	check("...each with their own clear spot, not on top of one another", (function()
		local spots = {}
		for _, b in Round.peek().match.bodies do
			table.insert(spots, b.feet())
		end
		for i = 1, #spots do
			for j = i + 1, #spots do
				if (spots[i] - spots[j]).Magnitude < 3 then
					return false
				end
			end
		end
		return true
	end)())
	home()
	check("...and goes again", phase() ~= "Fight", phase())
	untilPhase("Idle", 20)
	ride(1, 2, 3)
	local before = left()
	for _ = 1, 5 do
		press(eight[1], "start")
	end
	tick(0.2)
	check("three waiting: one of them can't start it, however often they press", state:GetAttribute("Votes") == 1 and state:GetAttribute("Need") == 2 and left() > before - 0.5, left())
	press(eight[2], "start")
	tick(0.2)
	check("...two can", near(3), left())
	home()
	untilPhase("Idle", 20)
	ride(1, 2)
	press(eight[1], "start")
	tick(0.2)
	local still = left() > 40
	ask(eight[2], "home")
	tick(1.2)
	check("the one who hadn't voted goes home: whoever's left has their way", still and left() <= 3, left())
	home()
	untilPhase("Idle", 20)
	homeOf(eight[1]).save.step, homeOf(eight[1]).save.rides = 3, 0
	ride(1)
	check("somebody new to the game isn't left standing there: straight in", near(3) or left() < 3, left())
	home()
	homeOf(eight[1]).save.step, homeOf(eight[1]).save.rides = 0, 9
	-- However many play, and whoever goes home half way: always more people than cocoons.
	do
		local function count()
			local fighters, people, things = 0, 0, 0
			for id in Round.peek().match.contest.fighters do
				fighters += 1
				people += if Round.peek().riders[id] then 1 else 0
			end
			for _ in Round.peek().match.things do
				things += 1
			end
			return fighters, people, things
		end
		local least, wrong = math.huge, nil
		for people = 1, 8 do
			for _, new in { false, true } do
				local fighters, things = Round.sizes(people, new)
				least = math.min(least, fighters - things)
				wrong = if fighters < people or fighters > 8 or (people >= 5 and fighters ~= people) then people else wrong
			end
		end
		check("whoever turns up, at least two of them start with empty hands; five or more and it's all real people", least >= 2 and wrong == nil, least)
		local W = Config.Weapons
		check("the computer players hit with nothing much finer than whoever they meet", Round.arms({ "Bat" }) == 4 and Round.arms({ "Bat", "Lolly" }) == W.Lolly.order + 1 and Round.arms({ "Storm" }) == 6 and Round.arms({ "Storm", "Anchor" }) == W.Anchor.order + 1)
		untilPhase("Idle", 20)
		local roll = Round.roll
		for _, twist in { "none", "Nestful", "Late" } do
			Round.roll = function()
				return if twist == "none" then nil else twist
			end
			ride(1, 2, 3, 4, 5, 6)
			for k = 1, 6 do
				press(eight[k], "start")
			end
			untilPhase("Look", 12)
			local fighters, people = count()
			check(twist .. ": six of them, and not one computer player", fighters == 6 and people == 6 and state:GetAttribute("Bots") == 0, fighters .. " " .. people)
			untilPhase("Fight", 12)
			local fewest, most = math.huge, 0
			for k = 6, 2, -1 do
				ask(eight[k], "home")
				for _ = 1, 90 do
					tick(0.1)
					if phase() == "Fight" then
						local n, _, things = count()
						fewest, most = math.min(fewest, n - things), math.max(most, n)
					end
				end
			end
			check("...five go home one after another: there are never as many cocoons as fighters", fewest >= 0 and select(1, count()) > select(3, count()) and most <= 8, fewest)
			check("...because somebody else turns up at once", state:GetAttribute("Bots") > 0 and #Workspace.ComputerPlayers:GetChildren() == state:GetAttribute("Bots"))
			home()
			untilPhase("Idle", 20)
		end
		Round.roll = roll
	end
	for _, p in eight do
		quit(p)
	end
	tick(2)
end

---------------------------------------------------------------------------------------------------
-- 5. The season
---------------------------------------------------------------------------------------------------
do
	local Seasons = Load.module("src/shared/Seasons")
	local Season = Load.module("src/server/Services/Season")
	local S = Config.Season
	local on = Storage.Season
	check("the season comes from the date", on:GetAttribute("Id") == "harvest" and on:GetAttribute("Chance") == S.chance and on:GetAttribute("Day") == false and on:GetAttribute("To") == Seasons.utc(2026, 10, 1))
	local lobby = Workspace.Lobby
	check("...and the island is dressed for it", lobby.Festival.ShopEvent:FindFirstChild("Giant") ~= nil and #lobby.Festival:GetChildren() > 20)
	local rolls = 0
	for _ = 1, 4000 do
		rolls += if Season.roll() == "Harvest" then 1 else 0
	end
	check("its cocoon is in about a third of rounds", math.abs(rolls / 4000 - S.chance) < 0.03, rolls / 4000)

	for _, p in table.clone(Load.players) do
		quit(p)
	end
	tick(1)
	local eve = join("Eve", 505)
	tick(3)
	local save = homeOf(eve).save
	save.presents.day = 1e6 -- (she's had today's present: that has its own tests)
	check("someone in their first minutes hears nothing about it yet", save.seasons.harvest2026 == nil and lastSent("Show") ~= nil)
	save.step, save.rides = 0, 3
	Load.sent = {}
	tick(15)
	check("...nor on top of their first workout", save.seasons.harvest2026 == nil)
	tick(16)
	local said = lastSent("Show")
	check("then they're told what's on, once", said.args[1].kind == "season" and said.args[1].what == "begin" and save.seasons.harvest2026.told)
	Load.sent = {}
	tick(5)
	check("...only once", lastSent("Show") == nil)

	-- Winning, up to every goal.
	save.hatching, save.queue = {}, {}
	for _ = 1, S.goals[1] do
		Season.won(eve)
	end
	check("three wins: one of its cocoons", #save.hatching == 1 and save.hatching[1].rarity == "Harvest")
	for _ = S.goals[1] + 1, S.goals[2] do
		Season.won(eve)
	end
	check("fifteen: its aura, theirs to wear", save.styles.Windfall == true)
	ask(eve, "style", "Windfall")
	tick(1)
	check("...", save.aura == "Windfall" and eve.Character:GetAttribute("Aura") == "Windfall")
	local pets = #save.pets
	for _ = S.goals[2] + 1, S.goals[3] + 5 do
		Season.won(eve)
	end
	local last = save.pets[#save.pets]
	check("forty: its pet, golden, and only the one", #save.pets == pets + 1 and last.id == "squirrel" and last.finish == "Gold" and save.seasons.harvest2026.won == S.goals[3] + 5 and #save.hatching == 1)

	-- A full line of cocoons never loses a rare one.
	save.hatching, save.queue = {}, {}
	for _ = 1, E.nests + E.waiting do
		Bases.give(eve, "Common")
	end
	local money = save.money
	Bases.give(eve, "Common")
	check("one cocoon too many is paid for", #save.queue == E.waiting and save.money > money)
	check("...and they're told so", lastSent("Show").args[1].kind == "crowded" and lastSent("Show").args[1].cocoon == "Common", lastSent("Show").args[1].kind)
	Bases.give(eve, "Harvest")
	check("...but a rare one is kept", #save.queue == E.waiting + 1 and save.queue[#save.queue] == "Harvest")
	save.hatching, save.queue = {}, {}

	-- Its big day.
	Load.clock = Seasons.utc(2026, 9, 22) + 3600 - 5000
	Load.sent = {}
	tick(3)
	check("on its big day everyone's given one", #save.hatching == 1 and save.hatching[1].rarity == "Harvest" and (function()
		for _, x in Load.sent do
			if x.name == "Show" and x.args[1].what == "day" then
				return true
			end
		end
		return false
	end)() and on:GetAttribute("Day") == true and on:GetAttribute("Chance") == 1)
	Load.sent = {}
	quit(eve)
	tick(1)
	eve = join("Eve", 505)
	tick(6)
	save = homeOf(eve).save
	check("...once, however often they come and go", #save.hatching == 1 and #save.queue == 0)

	-- The next season.
	Load.clock = Seasons.utc(2026, 10, 1) + 60 - 5000
	tick(3)
	check("the next season starts by itself, counting from nothing", on:GetAttribute("Id") == "haunted" and save.seasons.haunted2026.won == 0 and save.seasons.harvest2026.won == S.goals[3] + 5)
	local bush = lobby:FindFirstChild("Bush", true)
	local spooky = bush.Color
	Season.force("lucky")
	check("the owner can put on another, with its cocoon in every round", on:GetAttribute("Id") == "lucky" and on:GetAttribute("To") == 0 and Season.roll() == "Clover" and bush.Color ~= spooky and bush.Color == bush:GetAttribute("Plain"))
	check("...only a real one", not Season.force("banana") and on:GetAttribute("Id") == "lucky")
	Season.force(nil)
	check("...and put things back", on:GetAttribute("Id") == "haunted" and bush.Color == spooky)
	quit(eve)
	-- A save somebody has been at.
	Load.saves["506"] = Load.copy(Load.saves["505"])
	Load.saves["506"].seasons = { harvest2026 = { won = -5, got = 99, day = "yes" }, nonsense2026 = { won = 3 }, winter = 4, [7] = {} }
	local fay = join("Fay", 506)
	tick(1)
	save = homeOf(fay).save
	check("a save with nonsense for a season is put right", save.seasons.harvest2026.won == 0 and save.seasons.harvest2026.got == 3 and save.seasons.harvest2026.day == false and save.seasons.nonsense2026 == nil and save.seasons.winter == nil)
	quit(fay)
end
---------------------------------------------------------------------------------------------------
-- 6. Friends, and codes
---------------------------------------------------------------------------------------------------
do
	local Friends, Codes = Load.module("src/server/Services/Friends"), Load.module("src/server/Services/Codes")
	local pals = { ["601:602"] = true, ["601:603"] = true }
	local asked, busy_ = 0, true
	Friends.ask = function(a, b)
		asked += 1
		if busy_ then
			return nil
		end
		return pals[math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)] == true
	end
	local gus, hal = join("Gus", 601), join("Hal", 602)
	tick(4)
	local g, h = homeOf(gus), homeOf(hal)
	table.insert(g.save.pets, { uid = 50, id = "dragon", level = 1 })
	check("Roblox can't say who's friends just now: nobody's paid for it", gus:GetAttribute("Friends") == 0 and g.boost == 1)
	busy_ = false
	Load.sent = {}
	tick(4)
	local said = lastSent("Show")
	check("two friends here: both earn a fifth more, and hear why", gus:GetAttribute("Friends") == 1 and hal:GetAttribute("Friends") == 1 and g.boost == 1.2 and said.args[1].kind == "friend" and said.args[1].boost == 1.2)
	tick(1)
	local pad = g.save.pad
	tick(20)
	local fair = Economy.income(g.save.pets, g.save.spaces) * 1.2
	check("...the pad fills that much faster", math.abs((g.save.pad - pad) / 20 / fair - 1) < 0.03, (g.save.pad - pad) / 20 .. " " .. fair)
	local ivy, jon = join("Ivy", 603), join("Jon", 604)
	tick(4)
	check("a second friend: a tenth more again, and nothing for a stranger", math.abs(g.boost - 1.3) < 1e-9 and jon:GetAttribute("Friends") == 0 and ivy:GetAttribute("Friends") == 1)
	local before = asked
	tick(10)
	check("Roblox is asked once a pair", asked == before)
	check("never past half as much again", Economy.friendBoost(40) == 1.5 and Economy.friendBoost(0) == 1)
	quit(hal)
	quit(ivy)
	tick(4)
	check("they leave, and it's back to normal", gus:GetAttribute("Friends") == 0 and g.boost == 1)

	-- Codes.
	local save = g.save
	local function try(code, who)
		Load.sent = {}
		ask(who or gus, "code", code)
		tick(8)
		local s = lastSent("Show")
		return if s and s.args[1].kind == "code" then s.args[1] else {}
	end
	save.hatching, save.queue = {}, {}
	check("a code works, however it's typed", try(" ha-tch ").ok == true and save.hatching[1].rarity == "Rare")
	check("...once", try("HATCH").ok == false and #save.hatching == 1)
	local money = save.money
	check("one that pays money", try("tyler7").money == 777 and save.money >= money + 777)
	local bad = true
	for _, x in { "BANANA", "", "x", string.rep("A", 50), 7, { "HATCH" }, "HATCH\0", "<b>HATCH</b>" } do
		bad = bad and try(x).ok == false
	end
	check("nothing else does", bad)
	tick(60)
	for _ = 1, 8 do
		ask(gus, "code", "NOPE")
		tick(1)
	end
	check("guessing is stopped after eight in a minute", string.find(try("NOPE").text, "Too many", 1, true) ~= nil)
	tick(60)
	local Seasons = Load.module("src/shared/Seasons")
	Load.clock = Seasons.utc(2026, 12, 25) + 7200 - 5000
	tick(3)
	save.hatching, save.queue = {}, {}
	check("the season's own code, while it lasts", try("winter26").cocoon == "Frostlight" and not try("AUTUMN26").ok and not try("WINTER27").ok)
	-- The owner's own, some of them limited.
	local ok, why = Codes.set("party time", { money = 500, most = 1 })
	check("the owner can make one, for every server", ok and kept.Codes1.list.PARTYTIME.money == 500, why)
	check("...but not one that gives nothing, or is taken, or isn't a word", not Codes.set("ZERO", {}) and not Codes.set("HATCH", { money = 5 }) and not Codes.set("WINTER26", { money = 5 }) and not Codes.set("a!", { money = 5 }))
	tick(60)
	broken = true
	check("the count can't be reached: nothing's given, and it can be tried again", string.find(try("PARTYTIME").text, "Try again", 1, true) ~= nil and save.codes.PARTYTIME == nil)
	broken = false
	check("the first one gets it", try("PARTYTIME").ok == true)
	check("...and then they've all gone", string.find(try("PARTYTIME", jon).text, "gone", 1, true) ~= nil and homeOf(jon).save.codes.PARTYTIME == nil)
	check("the owner can end it", Codes.set("PARTYTIME", nil) and kept.Codes1.list.PARTYTIME == nil)
	Load.sent = {}
	ask(gus, "all")
	tick(1)
	local you = lastSent("You")
	check("a screen is never sent which codes were used", you.args[1].save.pets ~= nil and you.args[1].save.codes == nil and save.codes.HATCH ~= nil)
	quit(gus)
	quit(jon)
end
---------------------------------------------------------------------------------------------------
-- 7. The owner's panel
---------------------------------------------------------------------------------------------------
do
	local Owner = Load.module("src/server/Services/Owner")
	local Codes = Load.module("src/server/Services/Codes")
	local Season = Load.module("src/server/Services/Season")
	local Guard = Load.module("src/server/Guard")
	local tyler, eve = join("Tyler7", Config.Owner.userId), join("Eve2", 702)
	tick(3)
	local fake = join("TylerJefferyEvander", 703) -- (somebody who took the name)
	fake.DisplayName = "Tyler7"
	tick(3)
	local h, e = homeOf(tyler), homeOf(eve)
	h.save.step, e.save.step = 0, 0
	check("the owner is known by their UserId, not a name", tyler:GetAttribute("Owner") == "Tyler" and fake:GetAttribute("Owner") == nil and not Owner.is(fake))

	local function want(about, who)
		Load.sent = {}
		tick(0.5)
		ask(who or tyler, "owner", about)
		tick(0.2)
		for _, s in Load.sent do
			if s.name == "Show" and s.args[1].kind == "owner" then
				return s.args[1]
			end
		end
		return nil
	end
	-- Everything there is, asked for by somebody else.
	local all = {
		{ act = "look" },
		{ act = "party", what = "money", times = 3, minutes = 60 },
		{ act = "drop", rarity = "Celestial" },
		{ act = "everyone", rarity = "Celestial" },
		{ act = "say", text = "hello" },
		{ act = "season", id = "haunted" },
		{ act = "code", name = "MINE", money = 1000 },
		{ act = "endCode", name = "MINE" },
		{ act = "power", what = "fly", value = true },
		{ act = "goTo", id = 702 },
		{ act = "bring", id = 702 },
		{ act = "freeze", id = 702 },
		{ act = "give", id = 703, money = 1e9 },
		{ act = "kick", id = 702 },
		{ act = "ban", id = 702, days = -1 },
		{ act = "unban", id = 702 },
		{ act = "vespera", what = "open", minutes = 60 },
		{ act = "vespera", what = "next", level = "Gentle", double = true },
		{ act = "vespera", what = "stop" },
		{ act = "show", id = "Mega", wait = 0 },
		{ act = "showStop" },
	}
	local before, fakes = e.save.money, homeOf(fake).save.money
	local none = true
	for _, about in all do
		none = none and want(about, fake) == nil
	end
	check("nobody else can use one thing on it, or even look", none and Bases.times == 1 and not Season.isForced() and fake:GetAttribute("Fly") == nil and not e.frozen and homeOf(fake).save.money - fakes < 1000 and e.save.money - before < 1000)
	check("...and the owner can see that somebody tried", Guard.notes(fake).owner == #all, Guard.notes(fake).owner)

	-- Vespera's gate.
	local gate = Storage.Vespera
	check("...her gate least of all", gate:GetAttribute("Next") == "Normal" and gate:GetAttribute("Double") == false and gate:GetAttribute("Forced") == false)
	local function hers(about)
		about.act = "vespera"
		return want(about).ok
	end
	check("the owner opens her gate, whatever the clock says", hers({ what = "open", minutes = 30 }) and gate:GetAttribute("Open") == true and gate:GetAttribute("Forced") == true and math.abs(gate:GetAttribute("Closes") - (Load.clock + 5000) - 1800) < 130, gate:GetAttribute("Closes"))
	check("...and shuts it", hers({ what = "shut" }) and gate:GetAttribute("Open") == false)
	check("...a special battle, for twice as much", hers({ what = "next", level = "Hard", double = true }) and gate:GetAttribute("Next") == "Hard" and gate:GetAttribute("Double") == true)
	check("...and nothing that makes no sense", not hers({ what = "open", minutes = -5 }) and not hers({ what = "open", minutes = 1e9 }) and not hers({ what = "open", minutes = 0 / 0 }) and not hers({ what = "next", level = "God", double = true }) and not hers({ what = "next", level = "Hard", double = 7 }) and not hers({ what = "rich" }) and not hers({}) and not hers({ what = "stop" }) and gate:GetAttribute("Next") == "Hard")
	hers({ what = "tell" })
	local told = 0
	for _, n in Load.sent do
		if n.name == "News" and n.args[1].kind == "vespera" then
			told += 1
		end
	end
	check("...a word to everyone about it", told >= 1, told)
	check("...then back to the clock, and nothing special", hers({ what = "clock" }) and gate:GetAttribute("Forced") == false and gate:GetAttribute("Next") == "Normal" and gate:GetAttribute("Double") == false)

	-- Events.
	local s = want({ act = "look" })
	check("the owner sees who's here", #s.state.people == 3 and s.state.people[1].id == 702 and #s.state.codes >= 3)
	check("twice the money, for a while", want({ act = "party", what = "money", times = 2, minutes = 5 }).ok and Bases.times == 2)
	check("...silly numbers aren't listened to", not want({ act = "party", what = "money", times = 1000, minutes = 5 }).ok and not want({ act = "party", what = "money", times = 2, minutes = 1e9 }).ok and not want({ act = "party", what = "money", times = 2, minutes = 0 / 0 }).ok and not want({ act = "party", what = "gems", times = 2, minutes = 5 }).ok and Bases.times == 2)
	tick(302)
	check("...and then it's over by itself", Bases.times == 1)
	want({ act = "party", what = "luck", times = 5, minutes = 5 })
	check("luck", Bases.luck == 5)
	want({ act = "party", what = "luck", times = 1 })
	check("...stopped early", Bases.luck == 1)
	-- A cocoon for everyone, and one for the next round.
	e.save.hatching, e.save.queue, h.save.hatching, h.save.queue = {}, {}, {}, {}
	local got = want({ act = "everyone", rarity = "Epic" })
	check("a cocoon for everybody here", got.ok and e.save.hatching[1].rarity == "Epic" and h.save.hatching[1].rarity == "Epic")
	check("...a made-up one isn't given", not want({ act = "everyone", rarity = "Best" }).ok and not want({ act = "drop", rarity = 5 }).ok)
	want({ act = "drop", rarity = "Celestial" })
	ask(eve, "ride")
	local seen = false
	for _ = 1, 400 do
		tick(0.25)
		for _, c in Workspace.Cocoons:GetChildren() do
			seen = seen or c:GetAttribute("Rarity") == "Celestial"
		end
		if seen then
			break
		end
	end
	check("a Celestial in the next round, as promised", seen and want({ act = "look" }).state.drops == 0)

	-- People. Eve is in a round now.
	check("somebody in a round can't be fetched out of it, or frozen", not want({ act = "bring", id = 702 }).ok and not want({ act = "goTo", id = 702 }).ok and not want({ act = "freeze", id = 702 }).ok and eve:GetAttribute("Place") == "arena")
	tick(1)
	ask(eve, "home")
	tick(3)
	check("back home, they can be fetched", eve:GetAttribute("Place") == "home" and want({ act = "bring", id = 702 }).ok and (rootOf(eve.Character).CFrame.Position - rootOf(tyler.Character).CFrame.Position).Magnitude < 6)
	check("...and held still", want({ act = "freeze", id = 702 }).ok and rootOf(eve.Character).Anchored and e.frozen)
	tick(1)
	ask(eve, "ride")
	tick(3)
	check("...nor can they slip away up the elevator", eve:GetAttribute("Place") == "home")
	want({ act = "freeze", id = 702 })
	check("...until they're let go", not e.frozen and not rootOf(eve.Character).Anchored)
	e.save.hatching, e.save.queue = {}, {}
	local had = e.save.money
	check("a present for one person", want({ act = "give", id = 702, rarity = "Mythic" }).ok and e.save.hatching[1].rarity == "Mythic" and want({ act = "give", id = 702, money = 10000 }).ok and e.save.money >= had + 10000)
	check("...never nonsense", not want({ act = "give", id = 702, money = 0 / 0 }).ok and not want({ act = "give", id = 702, money = -5 }).ok and not want({ act = "give", id = 999, money = 5 }).ok)

	-- Powers.
	check("flying, fast and four times the size", want({ act = "power", what = "fly", value = true }).ok and want({ act = "power", what = "run", value = 4 }).ok and tyler:GetAttribute("Fly") == true and h.free)
	check("an aura of their own, and only one there is", want({ act = "power", what = "aura", value = "Fire" }).ok and tyler:GetAttribute("BigAura") == "Fire" and not want({ act = "power", what = "aura", value = "Rainbow" }).ok and tyler:GetAttribute("BigAura") == "Fire")
	check("...only what's on the list", not want({ act = "power", what = "run", value = 400 }).ok and not want({ act = "power", what = "power", value = true }).ok)
	tick(1)
	ask(tyler, "ride")
	tick(3)
	Load.attributes()
	check("they switch off on the way up: a round is fair", tyler:GetAttribute("Place") == "arena" and tyler:GetAttribute("Fly") == nil and not h.free)
	check("...and don't come on up there", not want({ act = "power", what = "fly", value = true }).ok)
	tick(1)
	ask(tyler, "home")
	tick(3)

	-- The shows: everyone's screen and every server from one number, and what they leave behind worked out here.
	do
		local Shows, Shared = Load.module("src/server/Services/Shows"), Load.module("src/shared/Shows")
		local kept: any = nil
		Shows.memory = function()
			return { SetAsync = function(_, _, value)
				kept = value
			end, GetAsync = function()
				return kept
			end, RemoveAsync = function()
				kept = nil
			end }
		end
		local party = Storage.Party
		check("no show that isn't on the list, or at a time that isn't", not want({ act = "show", id = "Earthquake", wait = 0 }).ok and not want({ act = "show", id = "Admin", wait = 7 }).ok and not want({ act = "show", id = "Admin" }).ok and not Shows.begin("Admin", 0 / 0, 5) and not Shows.begin("Admin", Workspace:GetServerTimeNow() + 1e6, 5) and not Shows.begin("Admin", Workspace:GetServerTimeNow(), 2.5) and party:GetAttribute("Show") == nil)
		Load.passed = {}
		check("Admin Abuse, everywhere, in a minute", want({ act = "show", id = "Admin", wait = 60, all = true }).ok and party:GetAttribute("Show") == "Admin" and #Load.passed == 1 and Load.passed[1].message.seed == party:GetAttribute("ShowSeed") and kept.id == "Admin")
		check("...and only one at a time", not want({ act = "show", id = "Mega", wait = 0 }).ok)
		local plan, t = Shared.now(Workspace:GetServerTimeNow())
		check("...with everyone's money left as it is till it begins", t < -55 and Bases.times == 1)
		-- (Eve: three pets on show, and standing in a light. The owner has one that nothing could improve.)
		local was, had = e.save.pets, h.save.pets
		e.save.pets = { { uid = 9001, id = "pup", level = 1 }, { uid = 9002, id = "dragon", level = 1 }, { uid = 9003, id = "fox", level = 1 } }
		h.save.pets = { { uid = 9004, id = "pup", level = 1, mutation = "Cosmic" } }
		local act = plan.acts[1]
		local light = act.lights[1]
		local start = Workspace:GetServerTimeNow() - t
		local function to(at)
			Load.clock += start + at - Workspace:GetServerTimeNow()
		end
		to(light.lands - 1)
		local mine = act.bases[e.k].at
		local first = Config.Shows.Acts[act.kind].mutation
		tick(0.3)
		local struck = 0
		for _, p in e.save.pets do
			struck += if p.mutation then 1 else 0
		end
		check("it's on: twice the money, and what was meant for a base by now has landed there, on one pet", party:GetAttribute("money") == 2 and party:GetAttribute("luck") == 2 and struck == (if mine <= light.lands - 0.7 then 1 else 0), struck)
		e.save.pets[1].mutation, e.save.pets[2].mutation, e.save.pets[3].mutation = nil, nil, nil
		act.bases[e.k].at = -1
		Load.sent = {}
		h.save.money = 0
		rootOf(eve.Character).CFrame = CFrame.new(light.spot + Vector3.new(2, 3, 0))
		tick(1.2)
		check("whoever stands in a light when it's struck has it for their best pet", e.save.pets[2].mutation == first and e.save.pets[1].mutation == nil and e.save.pets[3].mutation == nil)
		local said = nil
		for _, s in Load.sent do
			if s.name == "News" and s.args[1].kind == "struck" and s.args[1].who == eve.UserId then
				said = s.args[1]
			end
		end
		check("...and everyone sees it", said ~= nil and said.uid == 9002 and said.base == e.k and said.mutation == first)
		tick(1)
		check("...once", e.save.pets[1].mutation == nil and e.save.pets[3].mutation == nil)
		-- The money.
		local gold = plan.acts[3]
		local coin = gold.coins[1]
		to(coin.at - 0.5)
		tick(0.2)
		rootOf(eve.Character).CFrame = CFrame.new(coin.spot + Vector3.new(0, 3, 0))
		Load.sent = {}
		tick(1.4)
		local caught = 0
		for _, s in Load.sent do
			caught += if s.name == "Show" and s.args[1].kind == "caught" and s.args[1].n == 1 and s.to == eve then 1 else 0
		end
		check("a coin caught is paid, once", caught == 1, caught)
		check("a pet that's better already is left as it is, and there's money instead", h.save.pets[1].mutation == "Cosmic")
		to(plan.ends - 0.4)
		tick(0.2)
		to(plan.over + 1)
		tick(0.5)
		check("then it's over, and the money and luck go on for their ten minutes", Shared.now(Workspace:GetServerTimeNow()) == nil and party:GetAttribute("money") == 2 and party:GetAttribute("moneyTo") > Workspace:GetServerTimeNow() + 300)
		check("every pet of theirs a storm could reach has at most one, and the last kind is the best", (function()
			local n = 0
			for _, p in e.save.pets do
				n += if p.mutation == "Cosmic" then 1 else 0
			end
			return n >= 1
		end)())
		-- A Mega Abuse, stopped; and one a new server walks in on.
		local queue = #e.save.queue + #e.save.hatching
		check("Mega Abuse, here and now", want({ act = "show", id = "Mega", wait = 0 }).ok and party:GetAttribute("Show") == "Mega")
		plan, t = Shared.now(Workspace:GetServerTimeNow())
		check("...is all of them, and then all at once", #plan.acts == 6 and plan.acts[4].kind == "Gold" and plan.acts[5].kind == "Galaxy" and plan.acts[6].kind == "Chaos" and plan.acts[1].kind ~= plan.acts[2].kind and plan.acts[2].kind ~= plan.acts[3].kind and plan.acts[1].kind ~= plan.acts[3].kind)
		start = Workspace:GetServerTimeNow() - t
		to(plan.ends + 0.2)
		tick(0.4)
		check("...with a cocoon for everyone at the end", #e.save.queue + #e.save.hatching == queue + 1)
		check("...and stops when it's told to, with what it put on", want({ act = "showStop", all = true }).ok and party:GetAttribute("Show") == nil and party:GetAttribute("money") == 1 and kept == nil)
		kept = { id = "Thunder", at = Workspace:GetServerTimeNow() - 20, seed = 77 }
		Shows.start()
		tick(0.2)
		check("a server that starts in the middle of one joins in", party:GetAttribute("Show") == "Thunder" and party:GetAttribute("ShowSeed") == 77)
		Shows.stop()
		kept = nil
		e.save.pets, h.save.pets = was, had
		Load.sent = {}
		tick(1)
	end

	-- A word to everyone.
	local filter = Load.filter
	Load.filter = function(text)
		return (string.gsub(text, "rude", "####"))
	end
	Load.sent = {}
	ask(tyler, "owner", { act = "say", text = " a rude word " })
	tick(0.3)
	local news = lastSent("News")
	check("what the owner says goes through the filter", news ~= nil and news.args[1].kind == "say" and news.args[1].text == "a #### word" and news.args[1].name == "Tyler")
	Load.filter = function()
		error("busy")
	end
	Load.sent = {}
	tick(0.5)
	ask(tyler, "owner", { act = "say", text = "hello" })
	tick(0.3)
	check("...and if it can't be checked, it isn't shown", lastSent("News") == nil)
	Load.filter = filter
	check("nothing too long, or empty, or not words", not want({ act = "say", text = string.rep("a", 91) }).ok and not want({ act = "say", text = "  " }).ok and not want({ act = "say", text = { 1 } }).ok)

	-- Seasons and codes.
	check("another season, here", want({ act = "season", id = "haunted" }).ok and Season.current().season.id == "haunted" and not want({ act = "season", id = "nope" }).ok)
	check("...and back", want({ act = "season" }).ok and Season.current().season.id == "winter")
	check("a new code", want({ act = "code", name = "tyler rocks", money = 5000, days = 7, most = 100 }).ok and kept.Codes1.list.TYLERROCKS.most == 100)
	check("...for sensible things", not want({ act = "code", name = "FREE", money = 0 / 0 }).ok and not want({ act = "code", name = "FREE", cocoon = "Best" }).ok and not want({ act = "code", name = { "x" }, money = 5 }).ok)
	check("...and ended", want({ act = "endCode", name = "TYLERROCKS" }).ok and kept.Codes1.list.TYLERROCKS == nil)

	-- Out.
	table.clear(Load.kicked)
	local kicked, bans = Load.kicked, {}
	Load.services.Players.BanAsync = function(_, about)
		table.insert(bans, about)
	end
	Load.services.Players.UnbanAsync = function(_, about)
		table.insert(bans, about)
	end
	check("kicked, but never the owner", want({ act = "kick", id = 702 }).ok and not want({ act = "kick", id = Config.Owner.userId }).ok and #kicked == 1 and kicked[1] == "Eve2")
	check("banned by Roblox itself, everywhere, other accounts too", want({ act = "ban", id = 703, days = 7 }).ok and bans[1].UserIds[1] == 703 and bans[1].Duration == 604800 and bans[1].ApplyToUniverse == true and bans[1].ExcludeAltAccounts ~= true and not want({ act = "ban", id = 703, days = 0.001 }).ok)
	check("...and let back", want({ act = "unban", id = 703 }).ok and #bans == 2)
	-- What another server passes on is checked like anything else.
	check("nothing odd from another server breaks this one", pcall(function()
		for _, m in { 5, {}, { act = "party", what = "money", times = 1e9, to = 1 / 0 }, { act = "gift", rarity = {} }, { act = "say", text = 5 }, { act = "kick" } } :: { any } do
			Load.passOn("Owner1", m)
		end
	end) and Bases.times == 1)
	quit(tyler)
	quit(eve)
	quit(fake)
end
---------------------------------------------------------------------------------------------------
-- 8. Robux
---------------------------------------------------------------------------------------------------
do
	local Shop, Risk = Load.module("src/server/Services/Shop"), Load.module("src/server/Services/Risk")
	local Products = Load.module("src/shared/Products")
	local Seasons = Load.module("src/shared/Seasons")
	local Market = Load.services.MarketplaceService
	local function says(decision)
		return decision.Name
	end
	local where = { [801] = "GB", [802] = "GB" }
	Load.country = function(player)
		return where[player.UserId]
	end
	local ann, bob = join("Ann", 801), join("Bob", 802)
	tick(3)
	local a, b = homeOf(ann).save, homeOf(bob).save
	check("each player's country comes from Roblox's servers", #a.risk.places == 1 and a.risk.places[1].code == "GB")
	local function buy(p, name)
		Load.prompts, Load.sent = {}, {}
		ask(p, "buy", name)
		tick(2.5)
		return #Load.prompts
	end
	-- The real numbers, as they are on Roblox.
	local wrong, selling = {}, 0
	for _, item in Products.list do
		if item.id == "Auto" or item.product == 0 then
			-- (No number of its own yet: not on sale, and nothing happens if it's asked for.)
			check("what has no number yet opens nothing", item.product ~= 0 or buy(ann, item.id) == 0)
			continue
		end
		selling += 1
		if item.id == "Hatch" then
			a.hatching = { { nest = 1, rarity = "Epic", opens = Load.clock + 9000, of = 300 } }
		end
		local opened = buy(ann, item.id)
		if item.product <= 0 or Products.of(item.product) ~= item or opened ~= 1 or Load.prompts[1].product ~= item.product then
			table.insert(wrong, item.id)
		end
	end
	check("everything on sale opens its own window at its own number", selling >= 11 and #Products.list == 17 and #wrong == 0, table.concat(wrong, ", "))
	a.wanted = ""
	-- (From here on, made-up ones.)
	for _, item in Products.list do
		item.product = 0
	end
	check("nothing's on sale until it has a product number", buy(ann, "Velvet") == 0)
	Products.byId.Velvet.product, Products.byId.Emerald.product = 555001, 555002
	table.clear(looked)
	ask(ann, "looked", "Style")
	ask(ann, "looked", "Bank")
	ask(ann, "looked", {})
	check("then Roblox's own window opens for it", buy(ann, "Velvet") == 1 and Load.prompts[1].product == 555001)
	check("nothing else can be bought that way", buy(ann, "Royal") + buy(ann, "Halo") + buy(ann, "money") + buy(ann, 5) + buy(ann, { "Velvet" }) == 0)
	tick(1)
	ask(ann, "style", "Velvet")
	tick(1)
	check("...or worn, or had for nothing", a.styles.Velvet == nil and a.trail == "")

	local paid = { PlayerId = 801, ProductId = 555001, PurchaseId = "r-1", CurrencySpent = 79 }
	Load.landing = false
	check("paid, but the save hasn't landed: Roblox is told to ask again", says(Market.ProcessReceipt(paid)) == "NotProcessedYet" and a.styles.Velvet == true)
	Load.landing = true
	Load.sent = {}
	check("...it lands, and only then is it done", says(Market.ProcessReceipt(paid)) == "PurchaseGranted" and #a.receipts == 1 and #a.risk.bought == 1 and lastSent("Show") == nil)
	do
		local all = {}
		for _, l in looked do
			table.insert(all, l.funnel .. " " .. l.step .. " " .. l.name .. " " .. tostring(l.item) .. (if l.visit == looked[1].visit and #tostring(l.visit) > 8 then "" else " ?"))
		end
		check("a visit to the shop is counted for the owner: looked in, pressed a price, bought it, once each", table.concat(all, ", ") == "Shop - Style 1 Looked in nil, Shop - Style 2 Pressed a price Item - Velvet, Shop - Style 3 Bought it Item - Velvet", table.concat(all, ", "))
	end
	check("the same receipt again changes nothing", says(Market.ProcessReceipt(paid)) == "PurchaseGranted" and #a.receipts == 1)
	check("what's theirs isn't sold to them twice", buy(ann, "Velvet") == 0)
	check("somebody who's left, or a product nobody knows: Roblox keeps the receipt", says(Market.ProcessReceipt({ PlayerId = 9999, ProductId = 555001, PurchaseId = "r-2" })) == "NotProcessedYet" and says(Market.ProcessReceipt({ PlayerId = 801, ProductId = 1, PurchaseId = "r-3" })) == "NotProcessedYet" and says(Market.ProcessReceipt("x")) == "NotProcessedYet" and says(Market.ProcessReceipt({})) == "NotProcessedYet")
	Products.byId.Emerald.product = 555001
	check("paid for, and pressed again before the receipt's here: not sold twice", (function()
		Products.byId.Emerald.product = 555002
		Market.PromptProductPurchaseFinished:Fire(801, 555002, true)
		local again = buy(ann, "Emerald")
		local told = lastSent("Show") ~= nil and lastSent("Show").args[1].kind == "no"
		Market.PromptProductPurchaseFinished:Fire(802, 555002, false)
		local changed = buy(bob, "Emerald") -- (closed the window without paying: they can ask again)
		tick(Shop.HOLD)
		local later = buy(ann, "Emerald")
		Products.byId.Emerald.product = 555001
		return again == 0 and told and changed == 1 and later == 1
	end)())
	check("two things with one number: neither, rather than a guess", says(Market.ProcessReceipt({ PlayerId = 801, ProductId = 555001, PurchaseId = "r-4" })) == "NotProcessedYet")
	Products.byId.Emerald.product = 555002
	local money = a.money
	check("Robux never buy money", a.money - money == 0 and (function()
		for _, s in Config.Styles do
			if s.premium and s.price ~= 0 then
				return false
			end
		end
		for _, item in Products.list do
			if not table.find({ "weapon", "ability", "time", "hatch", "auto", "storm", "luck", "pack", "season", "style" }, item.kind) then
				return false
			end
		end
		return true
	end)())

	-- Weapons and powers.
	local receipts = 100
	local function pay(p, id, product)
		receipts += 1
		return says(Market.ProcessReceipt({ PlayerId = p.UserId, ProductId = product or Products.byId[id].product, PurchaseId = "q-" .. receipts }))
	end
	a.money = 1e9
	Load.sent = {}
	ask(ann, "weapon", "Moon")
	ask(ann, "weapon", "Storm")
	tick(1.5)
	ask(ann, "ability", { name = "Freeze", slot = 1 })
	ask(ann, "ability", { name = "Guard" })
	ask(ann, "style", Seasons.running(Load.clock + 5000).season.extra)
	tick(1.5)
	local extra = Seasons.running(Load.clock + 5000).season.extra
	check("what's sold for Robux can't be had for money, or for nothing", not a.weapons.Moon and not a.weapons.Storm and a.weapon == "Bat" and next(a.abilities) == nil and a.slots[1] == "" and not a.styles[extra] and a.money == 1e9)
	check("...or bought before it's on sale", buy(ann, "Moon") + buy(ann, "Freeze") + buy(ann, "Time1") + buy(ann, "Season") == 0 and not a.weapons.Moon and a.extra == 0)
	for k, item in Products.list do
		item.product = 700000 + k
	end
	do
		-- One round with one, before anybody pays: lent, once, and never theirs.
		local Try, Lift = Load.module("src/shared/Try"), Load.module("src/server/Services/RoundService")
		local step, rides, held = a.step, a.rides, a.weapon
		a.step, a.rides, a.tries, a.trying, a.triedAt = 0, Config.Try.rides - 1, {}, "", 0
		ask(ann, "try", "Storm")
		check("a try: not before they've had a few rounds with their own", a.trying == "" and Try.offer(a) == nil)
		a.rides = Config.Try.rides
		for _, what in { "Loot", "Pan", "Bat", "Dash", "Auto", "Hatch", "Time1", "Velvet", "Bandit", 5, "nothing" } do
			tick(0.4)
			ask(ann, "try", what)
		end
		check("...nor of anything else that's sold, or not for sale", a.trying == "")
		tick(1)
		ask(ann, "try", "Storm")
		check("...asked for: theirs for the next round, and only that", a.trying == "Storm" and not a.weapons.Storm and a.weapon == held)
		tick(1)
		ask(ann, "try", "Moon")
		check("...one at a time", a.trying == "Storm")
		check("...lent as it begins, and that was the once", Lift.lend(ann, false) == nil and a.trying == "Storm" and Lift.lend(ann, true) == "Storm" and a.trying == "" and a.tries.Storm == true and Lift.lend(ann, true) == nil and Lift.weapon(ann) == held)
		tick(1)
		ask(ann, "try", "Storm")
		ask(ann, "try", "Moon")
		check("...not again, and the other not for a few more rounds", a.trying == "")
		a.rides += Config.Try.rest
		tick(1)
		ask(ann, "try", "Moon")
		check("......then that one, once, as well", a.trying == "Moon" and Lift.lend(ann, true) == "Moon" and Try.offer(a) == nil)
		-- (And the three powers, the same way.)
		local fine, slots = true, table.clone(a.slots)
		for _, what in { "Guard", "Glitch", "Freeze" } do
			a.rides += Config.Try.rest
			fine = fine and Try.offer(a) == what
			tick(1)
			ask(ann, "try", what)
			fine = fine and a.trying == what and Lift.lend(ann, true) == what and a.trying == "" and Lift.lend(ann, true) == nil
			tick(1)
			ask(ann, "try", what)
			fine = fine and a.trying == "" and not a.abilities[what]
			for k = 1, Config.Slots do
				fine = fine and a.slots[k] == slots[k]
			end
		end
		check("...the powers too: each once, and never theirs", fine)
		a.rides += 100000
		a.stars += 1
		for _, what in Config.Try.things do
			tick(1)
			ask(ann, "try", what)
			fine = fine and a.trying == "" and not Try.can(a, what)
		end
		a.stars -= 1
		check("...and not one of them ever again, however long they play or how many stars they have", fine and Try.offer(a) == nil)
		local w1, s1 = Try.with("Freeze", "Pan", { "Dash", "", "Hop", "" })
		local w2, s2 = Try.with("Freeze", "Pan", { "Dash", "Wind", "Hop", "Trap" })
		local w3, s3 = Try.with("Moon", "Pan", { "Dash", "", "", "" })
		local w4, s4 = Try.with(nil, "Pan", { "Dash", "", "", "" })
		check("...a power goes on a free button, or the last one; a weapon in place of theirs", w1 == "Pan" and s1[2] == "Freeze" and s1[4] == "" and w2 == "Pan" and s2[4] == "Freeze" and s2[1] == "Dash" and w3 == "Moon" and s3[1] == "Dash" and s3[2] == "" and w4 == "Pan" and s4[2] == "")
		a.trying = "Storm"
		a.weapons.Storm = true
		check("...bought in the meantime: it's their own they fight with", Lift.lend(ann, true) == nil)
		a.weapons.Storm = nil
		check("...none of it is kept", not a.weapons.Moon and not a.weapons.Storm and a.weapon == held and next(a.abilities) == nil)
		a.step, a.rides, a.tries, a.trying, a.triedAt = step, rides, {}, "", 0
		tick(1)
	end
	check("a weapon: paid for, theirs, and in hand", buy(ann, "Moon") == 1 and Load.prompts[1].product == Products.byId.Moon.product and pay(ann, "Moon") == "PurchaseGranted" and a.weapons.Moon and a.weapon == "Moon" and lastSent("Show").args[1].kind == "paid")
	check("a power: theirs, and on a free button", pay(ann, "Freeze") == "PurchaseGranted" and a.abilities.Freeze and a.slots[1] == "Freeze" and pay(ann, "Guard") == "PurchaseGranted" and a.slots[2] == "Guard" and pay(ann, "Glitch") == "PurchaseGranted" and a.abilities.Glitch and a.slots[1] == "Freeze" and a.slots[2] == "Guard")
	tick(1.5)
	ask(ann, "ability", { name = "Glitch", slot = 2 })
	tick(1.5)
	check("...and can be moved about like any other", a.slots[2] == "Glitch")
	check("Extra Time adds up", pay(ann, "Time1") == "PurchaseGranted" and pay(ann, "Time5") == "PurchaseGranted" and a.extra == 6)
	a.extra = Config.Extra.most - 2
	check("...up to a point: five more aren't sold to somebody with no room for them", buy(ann, "Time5") == 0 and buy(ann, "Time1") == 1)
	a.extra = 2
	check("the season's own: the one they were shown, even if the season turns before it's paid for", (function()
		local opened = buy(ann, "Season") == 1 and a.wanted == extra
		local f = Storage.Season
		local id = f:GetAttribute("Id")
		f:SetAttribute("Id", if id == "tide" then "storm" else "tide")
		local new = Seasons.running(Load.clock + 5000).season.extra
		local ok = opened and new ~= extra and pay(ann, "Season") == "PurchaseGranted" and a.styles[extra] == true and not a.styles[new] and a.wanted == "" and a[Config.Styles[extra].kind] == extra
		-- (And the new one can be bought as well.)
		ok = ok and buy(ann, "Season") == 1 and pay(ann, "Season") == "PurchaseGranted" and a.styles[new] == true and buy(ann, "Season") == 0
		f:SetAttribute("Id", id)
		return ok
	end)())
	check("leaving and coming back: it's all still there", (function()
		quit(ann)
		tick(2)
		ann = join("Ann", 801)
		tick(3)
		a = homeOf(ann).save
		return a.weapons.Moon and a.weapon == "Moon" and a.abilities.Freeze and a.slots[2] == "Glitch" and a.extra == 2 and a.styles[extra] == true
	end)())

	-- Auto Collect: the pad's money comes to them, wherever they are, and it's the same money.
	do
		local place = ann:GetAttribute("Place")
		a.pad, a.auto = 500, false
		ann:SetAttribute("Place", "arena")
		local had = a.money + a.pad
		tick(8)
		check("money waits on the pad for whoever's away from it", a.pad >= 500)
		Products.byId.Auto.product = 555012
		check("Auto Collect is sold at its own number", buy(ann, "Auto") == 1 and Load.prompts[1].product == 555012 and not a.auto)
		pay(ann, "Auto")
		tick(1)
		check("...paid for: what was waiting is theirs without a step", a.auto and a.pad < 500 and a.money >= 500)
		a.pad = 300
		local rich = a.money
		tick(Config.Auto.every + 1)
		check("...and goes on coming", a.money >= rich + 300 and had <= a.money + a.pad)
		check("...and it can't be bought twice", buy(ann, "Auto") == 0)
		a.auto = false
		Products.byId.Auto.product = 0
		ann:SetAttribute("Place", place)
	end

	-- The Starter Pack: Bandit, his loot and his scarf, which nobody can have any other way. Once.
	do
		local styles, weapons = table.clone(a.styles), table.clone(a.weapons)
		local trail, weapon = a.trail, a.weapon
		table.clear(a.risk.bought)
		local money = a.money
		a.money = 1e12
		for _, about in { { "style", "Bandit" }, { "style", "Scarf" }, { "weapon", "Loot" } } do
			ask(ann, about[1], about[2])
		end
		check("what's in the pack can't be had for money", a.money == 1e12 and a.styles.Bandit == nil and a.styles.Scarf == nil and a.weapons.Loot == nil and a.sidekick == "" and ann:GetAttribute("Sidekick") == nil)
		a.money = money
		Products.byId.Pack.product = 0
		local early = buy(ann, "Pack")
		check("...and nobody has it before it's on sale", early == 0)
		Products.byId.Pack.product = 555014
		check("...and it is, to anyone who hasn't", buy(ann, "Pack") == 1 and not a.pack)
		pay(ann, "Pack")
		check("...paid for: all three, and on", a.pack and a.styles.Bandit and a.styles.Scarf and a.weapons.Loot and a.sidekick == "Bandit" and a.trail == "Scarf" and a.weapon == "Loot" and ann:GetAttribute("Sidekick") == "Bandit" and ann.Character:GetAttribute("Trail") == "Scarf")
		check("...once each", buy(ann, "Pack") == 0)
		ask(ann, "style", "Bandit")
		check("...he goes home when he's told", a.sidekick == "" and a.styles.Bandit and ann:GetAttribute("Sidekick") == nil)
		ask(ann, "style", "Bandit")
		check("...and comes back", a.sidekick == "Bandit" and ann:GetAttribute("Sidekick") == "Bandit")
		a.styles, a.weapons, a.trail, a.weapon, a.sidekick, a.pack = styles, weapons, trail, weapon, "", false
		Bases.dress(ann)
		table.clear(a.risk.bought)
		Products.byId.Pack.product = 0
	end

	-- Gone between paying and the save landing, with the same receipt handed over twice at once.
	do
		local receipt = { PlayerId = 801, ProductId = Products.byId.Time1.product, PurchaseId = "gone-1" }
		local answers = {}
		local had = a.extra
		local asking = Load.signal()
		asking:Connect(function()
			table.insert(answers, says(Market.ProcessReceipt(receipt)))
		end)
		Load.waits, Load.landing = true, false
		asking:Fire()
		asking:Fire()
		tick(1)
		local waiting = #answers == 0 and a.extra == had + 1
		quit(ann)
		tick(Shop.WAIT * 2)
		check("they leave before what they paid for is written down: nothing is promised yet", waiting and #answers == 2 and answers[1] == "NotProcessedYet" and answers[2] == "NotProcessedYet", table.concat(answers, " "))
		Load.landing = true
		ann = join("Ann", 801)
		-- (Roblox can offer it again before their save is even open.)
		asking:Fire()
		tick(3)
		Load.waits = false
		a = homeOf(ann).save
		check("...and when they're back it's theirs, once", answers[3] == "PurchaseGranted" and a.extra == had + 1 and says(Market.ProcessReceipt(receipt)) == "PurchaseGranted" and a.extra == had + 1, a.extra .. " " .. tostring(answers[3]))
		a.extra = had
	end

	-- Hatch Now.
	do
		local function nests(...)
			table.clear(a.hatching)
			for k, left in { ... } do
				table.insert(a.hatching, { nest = k, rarity = "Epic", opens = Load.clock + 5000 + left, of = 300 })
			end
		end
		local function longest()
			return Economy.longest(a.hatching, Load.clock + 5000)
		end
		nests(20, 45)
		check("Hatch Now isn't sold for a wait that's nearly over", buy(ann, "Hatch") == 0 and a.rush == 0)
		ask(ann, "rush")
		tick(1)
		check("...or used by somebody who hasn't got one", longest() > 40 and lastSent("Show").args[1].kind == "no")
		nests(20, 290, 1500)
		check("...for a real wait it is, and nothing hatches till it's paid", buy(ann, "Hatch") == 1 and longest() > 1400)
		do
			-- Whenever they like: the first minutes, the first battle, or years on.
			local step, rides, shut = a.step, a.rides, {}
			for _, at in { { 1, 0 }, { 3, 0 }, { 0, 1 }, { 0, 9 }, { 0, 5000 } } do
				a.step, a.rides = at[1], at[2]
				nests(20, 290, 1500)
				if buy(ann, "Hatch") ~= 1 or buy(ann, "Moon") ~= (if a.weapons.Moon then 0 else 1) or buy(ann, "Time1") ~= 1 then
					table.insert(shut, at[1] .. "/" .. at[2])
				end
			end
			a.step, a.rides = step, rides
			check("...at any point in the game, the first five things and all", #shut == 0, table.concat(shut, " "))
			-- They think better of it, and better of that.
			local product = Products.byId.Hatch.product
			Load.prompts = {}
			ask(ann, "buy", "Hatch")
			tick(0.3)
			Market.PromptProductPurchaseFinished:Fire(801, product, false)
			ask(ann, "buy", "Hatch")
			tick(0.3)
			check("...closed without paying: nothing's taken or given, and it opens again at once", #Load.prompts == 2 and longest() > 1400 and a.rush == 0, #Load.prompts)
			local old = Market.PromptProductPurchase
			Market.PromptProductPurchase = function()
				error("not now")
			end
			tick(2.5)
			Load.sent = {}
			ask(ann, "buy", "Hatch")
			tick(0.3)
			local told = lastSent("Show")
			Market.PromptProductPurchase = old
			Load.prompts = {}
			ask(ann, "buy", "Hatch")
			tick(0.3)
			check("...Roblox couldn't open its window: they're told, and can try again at once", told ~= nil and told.args[1].kind == "no" and #told.args[1].why > 0 and #Load.prompts == 1)
			-- Roblox says yes before the receipt's here: still nothing till it is.
			tick(2.5)
			Market.PromptProductPurchaseFinished:Fire(801, product, true)
			tick(1)
			check("...said to be paid for, with no receipt: nothing yet, and it isn't sold again", longest() > 1390 and a.rush == 0 and buy(ann, "Hatch") == 0 and lastSent("Show").args[1].kind == "no")
			nests(20, 290, 1500)
		end
		local pets = #a.pets
		check("paid: every cocoon in a nest is ready, none opens by itself, and none is left over", pay(ann, "Hatch") == "PurchaseGranted" and longest() <= 0 and #a.hatching == 3 and #a.pets == pets and a.rush == 0 and lastSent("Show").args[1].used == true)
		local id = "q-" .. receipts
		nests(900)
		check("...the same receipt again does nothing", says(Market.ProcessReceipt({ PlayerId = ann.UserId, ProductId = Products.byId.Hatch.product, PurchaseId = id })) == "PurchaseGranted" and longest() > 800 and a.rush == 0)
		nests()
		check("paid for with nothing hatching by then: it's kept", pay(ann, "Hatch") == "PurchaseGranted" and a.rush == 1 and lastSent("Show").args[1].used == false)
		nests(700)
		check("...no second one is sold meanwhile", buy(ann, "Hatch") == 0)
		ask(ann, "rush")
		tick(0.5)
		check("...and it's used when they say", longest() <= 0 and a.rush == 0)
		do
			-- Every no comes with a reason.
			local silent, extra, auto = {}, a.extra, a.auto
			local function refuses(what, id)
				local opened = buy(ann, id)
				local e = lastSent("Show") and lastSent("Show").args[1]
				if opened ~= 0 or not e or e.kind ~= "no" or type(e.why) ~= "string" or #e.why < 8 then
					table.insert(silent, what)
				end
			end
			nests()
			refuses("nothing hatching", "Hatch")
			nests(10)
			refuses("nearly ready", "Hatch")
			nests(900)
			a.rush = 1
			refuses("one already", "Hatch")
			a.rush = 0
			a.extra = Config.Extra.most
			refuses("as many as they can hold", "Time1")
			a.extra = extra
			a.auto = true
			refuses("theirs already", "Auto")
			a.auto = auto
			local product = Products.byId.Storm.product
			Products.byId.Storm.product = 0
			refuses("not on sale", "Storm")
			Products.byId.Storm.product = product
			ann:SetAttribute("Rush", nil)
			refuses("not where they are", "Hatch")
			refuses("nor a storm", "Call")
			ann:SetAttribute("Rush", true)
			check("whenever something can't be bought, they're told why", #silent == 0, table.concat(silent, ", "))
			-- Somebody who buys a lot at once is a good customer.
			local all = 0
			for _ = 1, 15 do
				a.extra = 0
				all += if buy(ann, "Time1") == 1 and pay(ann, "Time1") == "PurchaseGranted" and a.extra == 1 then 1 else 0
			end
			check("fifteen things in a row: every one sold, every one theirs, nobody's paused", all == 15 and Risk.of(ann) < 2 and buy(ann, "Time1") == 1, all .. ", " .. Risk.of(ann))
			a.extra = extra
			table.clear(a.risk.bought)
		end
		Load.restricted = function()
			return true
		end
		local kim = join("Kim", 877)
		tick(3)
		homeOf(kim).save.hatching = { { nest = 1, rarity = "Epic", opens = Load.clock + 9000, of = 300 } }
		check("where paying towards a surprise isn't allowed, it isn't offered", kim:GetAttribute("Rush") == nil and ann:GetAttribute("Rush") == true and buy(kim, "Hatch") == 0)
		check("...nor a Cocoon Storm", buy(kim, "Call") == 0)
		quit(kim)
		Load.restricted = function()
			return false
		end
		tick(1)
		-- A Cocoon Storm, called for the whole server.
		do
			local Storm, S = Load.module("src/shared/Storm"), Config.Storm
			local folder = Storage.Party
			local function now()
				return Load.clock + 5000
			end
			-- (Somewhere in the hour when there isn't one, and none's near.)
			Load.clock += (S.lasts + 900 - now() % S.every) % S.every
			tick(1)
			local from, money, eggs = #Load.sent + 1, a.money, #a.hatching + #a.queue
			check("no storm: one can be called", Storm.ends(now()) == nil and buy(ann, "Call") == 1)
			from = 1 -- (buying starts the list again)
			check("...paid for, it's on for ten minutes, for everyone", pay(ann, "Call") == "PurchaseGranted" and math.abs(Storm.ends(now()) - now() - S.lasts) < 1 and a.money == money and #a.hatching + #a.queue == eggs)
			local heard = 0
			for k = from, #Load.sent do
				local e = Load.sent[k].args and Load.sent[k].args[1]
				if type(e) == "table" and e.kind == "called" and e.name == ann.DisplayName then
					heard += 1
				end
			end
			tick(2)
			local twice = 0
			for k = from, #Load.sent do
				local e = Load.sent[k].args and Load.sent[k].args[1]
				if type(e) == "table" and e.kind == "storm" then
					twice += 1
				end
			end
			check("...everybody's told who, and told once", heard >= 1 and twice == 0, heard .. " " .. twice)
			local ends = Storm.ends(now())
			pay(ann, "Call")
			check("...another goes on the end of it", math.abs(Storm.ends(now()) - ends - S.lasts) < 1)
			folder:SetAttribute("StormTo", now() + S.most + 5)
			tick(61)
			folder:SetAttribute("StormTo", now() + S.most + 5)
			check("...and nobody's sold one there's no room for", buy(ann, "Call") == 0)
			folder:SetAttribute("StormTo", now() - 1)
			check("...over, it's over; the hour's own still comes", Storm.ends(now()) == nil or now() % S.every < S.lasts)
			check("......and the two together last till the later", (function()
				local hour = now() - now() % S.every + S.every
				folder:SetAttribute("StormTo", hour + 60)
				local long = math.abs(Storm.ends(hour + 10) - hour - S.lasts) < 0.01
				-- (Lune keeps a number set here to the nearest couple of minutes, this far from 1970.)
				folder:SetAttribute("StormTo", hour + S.lasts + 300)
				local longer = Storm.ends(hour + 10) > hour + S.lasts + 100
				folder:SetAttribute("StormTo", nil)
				return long and longer
			end)())
		end
		nests()
	end

	-- Straight home.
	do
		local Bodies = Load.module("src/server/Services/Bodies")
		local home = homeOf(ann)
		local root = ann.Character.HumanoidRootPart
		local function off()
			return (root.CFrame.Position - home.frame * Plot.Arrive).Magnitude
		end
		local function away()
			Bodies.place(ann.Character, Plot.CENTRE + Load.Vector3.new(0, 4, 60), Load.Vector3.new(0, 0, 1))
			Motion.placed(home.track, root.CFrame.Position)
		end
		away()
		local far = off()
		ask(ann, "base")
		tick(0.2)
		check("\"My base\" takes them straight there, and it isn't taken for cheating", far > 40 and off() < 8, far .. " " .. off())
		away()
		ask(ann, "base")
		tick(0.2)
		check("...not twice in a moment", off() > 40)
		tick(3.2)
		home.frozen = true
		ask(ann, "base")
		tick(0.2)
		local held = off() > 40
		home.frozen = false
		ask(ann, "base")
		tick(0.2)
		check("...and not while the owner is holding them still", held and off() < 8)
	end

	-- Extra Time, in a round.
	ask(ann, "extra")
	tick(0.5)
	check("Extra Time: nothing to add it to at home, so it isn't used up", a.extra == 2 and lastSent("Show").args[1].kind == "no")
	ask(ann, "ride")
	untilPhase("Fight", 60)
	tick(2)
	local ends = Storage.Round:GetAttribute("EndsAt")
	Load.sent = {}
	ask(ann, "extra")
	tick(0.3)
	check("...in the arena, everybody gets thirty more seconds", a.extra == 1 and math.abs(Storage.Round:GetAttribute("EndsAt") - ends - 30) < 0.2 and Storage.Round:GetAttribute("Extra") == "Ann" and lastSent("Fight") ~= nil and phase() == "Fight", Storage.Round:GetAttribute("EndsAt") - ends)
	ask(ann, "extra")
	tick(0.3)
	check("...once a round", a.extra == 1 and math.abs(Storage.Round:GetAttribute("EndsAt") - ends - 30) < 0.2)
	local before = Load.clock
	untilPhase("Results", 140)
	check("...and the round really is that much longer", phase() == "Results" and Load.clock - before > 100, Load.clock - before)
	ask(ann, "again")
	for _ = 1, 300 do
		tick(0.1)
		if phase() == "Look" then
			break
		end
	end
	local clean = Storage.Round:GetAttribute("Extra") == nil
	untilPhase("Fight", 30)
	tick(82)
	ask(ann, "extra")
	tick(0.3)
	check("a new round, a new one: but not in the last twelve seconds", clean and phase() == "Fight" and a.extra == 1 and lastSent("Show").args[1].kind == "no")
	ask(ann, "home")
	tick(2)
	for _, item in Products.list do
		item.product = 0
	end

	-- Nobody has it for nothing, the owner included.
	local tyler = join("Tyler", Config.Owner.userId)
	tick(3)
	local ts = homeOf(tyler).save
	ts.hatching = { { nest = 1, rarity = "Epic", opens = Load.clock + 9000, of = 300 } }
	check("what isn't on sale can't be had for nothing, not even by the owner", buy(tyler, "Storm") == 0 and not ts.weapons.Storm and buy(tyler, "Time5") == 0 and ts.extra == 0 and buy(tyler, "Hatch") == 0 and ts.rush == 0 and ts.hatching[1].opens > Load.clock + 6000 and buy(bob, "Storm") == 0 and not b.weapons.Storm)
	Products.byId.Hatch.product = 555009
	check("...and when it is, the owner's asked to pay for it like anybody", buy(tyler, "Hatch") == 1 and Load.prompts[1].product == 555009 and ts.rush == 0 and ts.hatching[1].opens > Load.clock + 6000)
	Products.byId.Hatch.product = 0
	quit(tyler)
	tick(1)
	Products.byId.Velvet.product, Products.byId.Emerald.product = 555001, 555002

	-- Hopping from country to country.
	local function rejoin(p, country)
		local id, name = p.UserId, p.Name
		where[id] = country
		quit(p)
		tick(2)
		local new = join(name, id)
		tick(3)
		return new
	end
	bob = rejoin(bob, "BR")
	b = homeOf(bob).save
	check("two countries inside an hour: the owner's told, and that's all", Risk.of(bob) == 1 and #b.risk.places == 2 and buy(bob, "Emerald") == 1)
	bob = rejoin(bob, "TR")
	b = homeOf(bob).save
	check("a third: new purchases wait a day", Risk.of(bob) == 2 and buy(bob, "Emerald") == 0 and lastSent("Show").args[1].kind == "paused")
	check("...but what's been paid for always arrives", says(Market.ProcessReceipt({ PlayerId = 802, ProductId = 555002, PurchaseId = "r-9" })) == "PurchaseGranted" and b.styles.Emerald == true)
	check("a screen is never told any of it", (function()
		Load.sent = {}
		tick(1)
		ask(bob, "all")
		tick(1)
		local you = lastSent("You").args[1].save
		return you.risk == nil and you.receipts == nil and you.codes == nil and you.styles.Emerald == true
	end)())
	b.styles.Emerald = nil
	Load.clock += 25 * 3600
	tick(3)
	check("a day later it's all forgotten", Risk.of(bob) == 0 and buy(bob, "Emerald") == 1)
	local odd = rejoin(ann, "??")
	check("a country that makes no sense isn't kept", #homeOf(odd).save.risk.places <= 1 and Risk.of(odd) == 0)
	Products.byId.Velvet.product, Products.byId.Emerald.product = 0, 0
	quit(odd)
	quit(bob)
end
---------------------------------------------------------------------------------------------------
-- 9. When something goes wrong
---------------------------------------------------------------------------------------------------
do
	local Steady = Load.module("src/shared/Steady")
	local Data = Load.module("src/server/Services/Data")
	local Store = Load.cache["src/server/Vendor/ProfileStore.luau"]
	Round.roll = plainly
	table.clear(Load.kicked)
	-- (Errors made on purpose here don't count against the game.)
	local function onPurpose(act)
		local before = Steady.trouble
		act()
		local made = Steady.trouble - before
		Load.expected += made
		return made
	end

	local kim, lee = join("Kim", 901), join("Lee", 902)
	tick(1)
	local k, l = homeOf(kim).save, homeOf(lee).save
	k.money, k.rides, k.step = 5000, 9, 0

	-- The fare, whenever they leave.
	ask(kim, "ride")
	tick(0.3)
	check("the fare's taken as the doors shut", k.money == 5000 - E.ride, k.money)
	quit(kim)
	check("...and given back if they leave the game before they get there", Load.saves["901"].money == 5000, Load.saves["901"].money)
	tick(2)
	kim = join("Kim", 901)
	tick(1)
	k = homeOf(kim).save
	k.pad = 0
	k.money = 5000

	-- One bad save doesn't stop everybody else's base.
	l.pets, l.pad = { { id = "pup", uid = 1, level = 1 } }, 0
	Bases.earns(lee)
	local pad = l.pad
	local real = k.pets
	local made = onPurpose(function()
		k.pets = nil
		tick(5)
		k.pets = real
	end)
	check("one base going wrong doesn't stop the others", made > 0 and l.pad > pad, made .. " " .. l.pad)

	-- A round that breaks as it ends still ends, once, and the next one comes.
	ask(kim, "ride")
	untilPhase("Fight", 60)
	local number, wins, won = Round.peek().number, 0, Round.onWin
	Round.onWin = function(...)
		wins += 1
		return won(...)
	end
	local ends = onPurpose(function()
		Round.peek().match.finish = function()
			error("on purpose")
		end
		untilPhase("Results", 120)
	end)
	check("a round that goes wrong as it ends is over all the same", phase() == "Results" and ends == 1 and wins == 0, phase() .. " " .. ends)
	Round.onWin = won
	untilPhase("Idle", 40)
	tick(2)
	check("...and they're home", kim:GetAttribute("Place") == "home" and phase() == "Idle")
	ask(kim, "ride")
	untilPhase("Fight", 60)
	check("...with another to go to", phase() == "Fight" and Round.peek().number == number + 1)

	ask(kim, "home")
	-- (They've no body at the moment they get there.)
	local body = kim.Character
	local root = rootOf(body)
	root.Name = "Gone"
	tick(2)
	check("home without a body: home is still where they are", kim:GetAttribute("Place") == "home")
	root.Name = "HumanoidRootPart"
	Load.signalOf(kim, "CharacterAdded"):Fire(body)
	tick(1)
	check("...and where their next one appears", (rootOf(body).CFrame.Position - homeOf(kim).frame.Position).Magnitude < 80)
	ask(kim, "ride")
	untilPhase("Fight", 60)
	for _, name in { "Freeze", "Glitch" } do
		Round.peek().match.contest:give("p901", name, Load.clock + 30)
	end
	tick(0.3)
	local caught = body:GetAttribute("Freeze") ~= nil and body:GetAttribute("Glitch") ~= nil
	local slots = Round.peek().match.contest.fighters.p901.slots
	for k = 1, Config.Slots do
		slots[k] = "Dash"
	end
	tick(0.3)
	caught = caught and body:GetAttribute("Slot" .. Config.Slots) == "Dash"
	ask(kim, "home")
	tick(2)
	local left = {}
	for name in body:GetAttributes() do
		if string.sub(name, 1, 4) == "Slot" then
			table.insert(left, name)
		end
	end
	check("nothing anybody did to them up there follows them home, nor what they fought with", caught and body:GetAttribute("Freeze") == nil and body:GetAttribute("Glitch") == nil and #left == 0, table.concat(left, " "))

	-- Resetting in the middle of a round: the new body's weapon looks as mastered as the old one's did.
	untilPhase("Idle", 40)
	for name in Config.Weapons do
		homeOf(kim).save.mastery[name] = Config.Mastery.ranks[1].at
	end
	ask(kim, "ride")
	untilPhase("Fight", 60)
	local rank = body:GetAttribute("Mastery")
	body:SetAttribute("Mastery", nil)
	Load.signalOf(kim, "CharacterAdded"):Fire(body)
	tick(1)
	check("reset in the middle of a round: the same mastered weapon in their hand", rank == 1 and body:GetAttribute("Mastery") == 1, body:GetAttribute("Mastery"))
	body:SetAttribute("Comeback", 1)
	ask(kim, "home")
	tick(2)
	check("...and home without any of it", body:GetAttribute("Mastery") == nil and body:GetAttribute("Comeback") == nil)

	-- Nobody gets a cocoon for coming home with nothing: they're all won.
	homeOf(lee).save.presents.day = 1e6
	for _, new in { true, false } do
		untilPhase("Idle", 40)
		local s = homeOf(lee).save
		s.won, s.rides, s.step, s.money = 0, if new then 0 else 6, if new then 2 else 0, 5000
		table.clear(s.hatching)
		table.clear(s.queue)
		ask(lee, "ride")
		untilPhase("Fight", 60)
		ask(lee, "home")
		tick(2)
		local his = 0
		for _, h in s.hatching do
			his += if h.rarity == "Common" then 1 else 0 -- (a season's own can turn up just then too)
		end
		check(if new then "nothing won, nothing given" else "...to anybody", his == 0, his)
	end

	-- HOME, pressed just as a round begins: home it is, with the fare back.
	untilPhase("Idle", 40)
	local held = homeOf(kim).save
	held.pad, held.money = 0, 5000
	ask(kim, "ride")
	untilPhase("Break", 10)
	for _ = 1, 200 do
		if Round.peek().endsAt - Load.clock <= 0.4 then
			break
		end
		tick(0.1)
	end
	ask(kim, "home")
	tick(3)
	check("HOME as a round begins: not seated in it, and the fare's back", kim:GetAttribute("Place") == "home" and held.money == 5000 and Round.peek().riders.p901 == nil, held.money)

	-- Between bodies as a round begins: they join it as soon as they have one.
	ask(kim, "ride")
	untilPhase("Break", 10)
	tick(1.5)
	local mia = join("Mia", 903)
	tick(1)
	ask(mia, "ride")
	tick(1)
	rootOf(body).Name = "Gone"
	untilPhase("Look", 40)
	local without = Round.peek().riders.p901
	body:FindFirstChild("Gone").Name = "HumanoidRootPart"
	Load.signalOf(kim, "CharacterAdded"):Fire(body)
	tick(0.2)
	check("no body as a round begins: in it as soon as there's one, not left to watch", without == nil and Round.peek().riders.p903 ~= nil and Round.peek().riders.p901 ~= nil)
	ask(kim, "home")
	ask(mia, "home")
	tick(2)
	quit(mia)

	-- HOME, and a new body at the very moment the doors open on the island.
	untilPhase("Fight", 60)
	if not Round.isAboard(kim) then
		ask(kim, "ride")
		tick(2)
		untilPhase("Fight", 60)
	end
	do
		local was = Round.isAboard(kim)
		ask(kim, "home")
		tick(0.7)
		Load.clock += 0.045 -- (the doors open in five thousandths of a second)
		Load.waits = true
		Load.signalOf(kim, "CharacterAdded"):Fire(body)
		tick(0.1)
		tick(0.1)
		Load.waits = false
		check("a new body as the lift gets home: home, and not in the round as well", was and kim:GetAttribute("Place") == "home" and Round.peek().riders.p901 == nil and not Round.isAboard(kim))
		tick(1)
		ask(kim, "home")
		tick(2)
	end

	-- A new body appears a long way from the old one: that's not cheating.
	do
		local function seen(pause)
			local track, now = Motion.new(), Load.clock
			local ok = true
			for t = 1, 20 do
				ok = Motion.sample(track, now + t * 0.1, Vector3.new(0, 0, 0), 20) and ok
			end
			Load.clock = now + 2
			if pause then
				Motion.pause(track)
			end
			for t = 21, 60 do
				-- (Where Roblox drops it, then the base it's brought to.)
				ok = Motion.sample(track, now + t * 0.1, if t < 23 then Vector3.new(0, 30, 400) else Vector3.new(50, 0, 0), 20) and ok
			end
			Load.clock = now
			return ok
		end
		check("a new body isn't taken for cheating, and jumping about without one still is", seen(true) and not seen(false))
	end

	-- Saves that won't open.
	local new, open = Store, nil
	local profiles = Load.profiles
	quit(kim)
	tick(1)
	check("another server takes the save: they're told, and the base is free", (function()
		local p = profiles["902"]
		p.OnSessionEnd:Fire()
		return homeOf(lee) == nil and #Load.kicked == 1 and string.find(Load.why, "another server", 1, true) ~= nil
	end)(), Load.why)
	quit(lee)
	table.clear(Load.kicked)
	lee = join("Lee", 902)
	tick(1)
	new.IsClosing = true
	profiles["902"].OnSessionEnd:Fire()
	new.IsClosing = nil
	check("this server closing isn't blamed on another", #Load.kicked == 0 and homeOf(lee) == nil)
	quit(lee)
	local broke = onPurpose(function()
		open = Data.onOpen
		Data.onOpen = function()
			error("on purpose")
		end
		lee = join("Lee", 902)
		Data.onOpen = open
	end)
	check("a save that can't be used: told so, not left outside for ever", broke == 1 and #Load.kicked == 1 and Data.of(lee) == nil and Load.profiles["902"].live == false, Load.why)
	quit(lee)
	tick(1)
end

---------------------------------------------------------------------------------------------------
-- A present for every day somebody plays, and Orin's cocoon for a bad run
---------------------------------------------------------------------------------------------------
do
	local Shared = Load.module("src/shared/Presents")
	local Goals = Load.module("src/shared/Goals")
	local Data = Load.module("src/server/Services/Data")
	local DAY = 86400
	for _, p in table.clone(Load.players) do
		quit(p)
	end
	tick(1)
	-- (Midday, so that no test here runs into tomorrow. Whatever season it is has been and gone for them.)
	Load.clock = math.ceil((Load.clock + 5000) / DAY) * DAY + DAY / 2 - 5000
	local mia = join("Mia", 961)
	tick(3)
	local save = homeOf(mia).save
	check("a new save has had no presents", save.presents.got == 0 and save.presents.day == 0)
	tick(40)
	check("nobody gets one in their first minutes", save.presents.got == 0 and save.step ~= 0)
	save.step, save.rides = 0, 5
	tick(20)
	check("...nor on top of their first workout", save.presents.got == 0)
	local function said()
		local list = {}
		for _, e in Load.sent do
			if e.name == "Show" and e.args[1].kind == "present" then
				table.insert(list, e.args[1])
			end
		end
		return list
	end
	local function cocoons()
		return #save.queue + #save.hatching
	end
	Load.sent = {}
	local had = cocoons()
	tick(10)
	local first = said()
	check("then the first day's: a cocoon, said once, with tomorrow's on it", save.presents.got == 1 and #first == 1 and first[1].n == 1 and first[1].cocoon == Config.Presents[1].cocoon and first[1].after == Config.Presents[2].cocoon and cocoons() == had + 1, #first .. " " .. cocoons() - had)
	tick(120)
	check("...and no other that day", save.presents.got == 1 and #said() == 1)
	quit(mia)
	tick(2)
	mia = join("Mia", 961)
	tick(8)
	save = homeOf(mia).save
	check("...not even by leaving and coming back", save.presents.got == 1 and #said() == 1)
	-- A week of days, with a few missed on the way.
	local got, money = {}, {}
	local on = true
	for n = 2, 8 do
		Load.clock += DAY * (if n == 4 then 5 else 1)
		Load.sent = {}
		save.queue, save.hatching = {}, {}
		local before, due = save.money, Shared.at(n)
		tick(3)
		local now = said()
		on = on and #now == 1 and save.presents.got == n
		got[n], money[n] = cocoons(), save.money - before
		on = on and (if due.cocoon then now[1].cocoon == due.cocoon and got[n] == 1 else now[1].cocoon == nil and now[1].money >= due.least and money[n] >= now[1].money)
	end
	check("a day later, the next one; and days missed cost nothing", on, save.presents.got)
	check("...seven to a card, then a fresh card", Shared.CARD == 7 and select(2, Shared.at(7)) == 7 and select(2, Shared.at(8)) == 1 and Shared.ticked(save.presents, Load.clock + 5000) == 1)
	check("...a full card stays up for the day it's finished on", Shared.ticked({ day = 5, got = 7 }, 5 * DAY + 60) == 7 and Shared.ticked({ day = 5, got = 7 }, 6 * DAY + 60) == 0)
	-- (Somebody with a big collection gets what's worth having.)
	check("...money by what they earn, and never less than it says", Shared.pay({ minutes = 30, least = 3000 }, 1) == 3000 and Shared.pay({ minutes = 30, least = 3000 }, 100) == 180000)
	check("...and nothing in it that's sold for Robux", (function()
		for _, present in Config.Presents do
			for key in present do
				if key ~= "cocoon" and key ~= "minutes" and key ~= "least" then
					return false
				end
			end
		end
		return true
	end)())
	-- Not while they're up fighting.
	Load.clock += DAY
	mia:SetAttribute("Place", "arena")
	tick(3)
	check("not in the middle of a round: it waits until they're home", save.presents.got == 8)
	mia:SetAttribute("Place", "home")
	tick(3)
	check("...and there it is", save.presents.got == 9)

	quit(mia)
	tick(1)

	-- ...and some help with the next round: more with every loss, and gone with a win.
	do
		local W = Config.Comeback
		local ivo = join("Ivo", 5152)
		tick(3)
		local s = homeOf(ivo).save
		s.won = 0
		check("nobody gets help they don't need", Bases.comeback(ivo) == 0)
		Bases.lost(ivo, Config.Economy.tried - 1)
		check("...nor for standing about", Bases.comeback(ivo) == 0)
		Bases.lost(ivo, 20)
		check("never won and lost one: help with the next", Bases.comeback(ivo) == W.first)
		s.won = 3
		check("...somebody who has won before has to lose a couple", Bases.comeback(ivo) == 0)
		Bases.lost(ivo, 20)
		check("......and then they get it as well", Bases.comeback(ivo) == W.first)
		Bases.lost(ivo, 20)
		check("...more of it the longer it goes on (Orin's cocoon doesn't end it)", Bases.comeback(ivo) == W.first + W.more)
		for _ = 1, 20 do
			Bases.lost(ivo, 20)
		end
		check("...up to a point", Bases.comeback(ivo) == W.most)
		Bases.won(ivo)
		check("...and a win is the end of it", Bases.comeback(ivo) == 0)
		quit(ivo)
		tick(1)
	end

	-- The phone's scores: their own device's word, but no more than there's been time for.
	do
		local pia = join("Pia", 5160)
		tick(3)
		local P, kept = Config.Phone, homeOf(pia).save.phone
		ask(pia, "phone", { what = "flaps", n = 5 })
		check("phone: a score with no game begun isn't one", kept.flaps == 0)
		ask(pia, "phone", { begin = "flaps" })
		tick(12)
		ask(pia, "phone", { what = "flaps", n = 9 })
		check("...one there was time for is kept", kept.flaps == 9, kept.flaps)
		ask(pia, "phone", { begin = "dunks" })
		tick(3)
		ask(pia, "phone", { what = "dunks", n = 5000 })
		ask(pia, "phone", { what = "flaps", n = 40 })
		check("...one there wasn't time for isn't, nor another game's", kept.dunks == 0 and kept.flaps == 9)
		for _, n in { 0 / 0, math.huge, -5, 3.5, "9" } do
			tick(1)
			ask(pia, "phone", { begin = "flaps" })
			tick(12)
			ask(pia, "phone", { what = "flaps", n = n })
		end
		check("...nor nonsense", kept.flaps == 9)
		tick(P.cuddle + 1)
		for _ = 1, 6 do
			ask(pia, "phone", { what = "cuddles" })
			tick(0.3)
		end
		check("...a pet's won over once in the time it takes, however often it's said", kept.cuddles == 1, kept.cuddles)
		quit(pia)
		tick(1)
	end

	-- A message once they've been gone a while, for whoever asked for one.
	do
		local Remind = Load.module("src/server/Services/Remind")
		local sent = {}
		local function leave(p)
			quit(p)
			tick(2)
		end
		local zoe = join("Zoe", 5151)
		tick(3)
		table.insert(homeOf(zoe).save.pets, { uid = 90, id = "wolf", level = 1 })
		ask(zoe, "remind")
		tick(0.5)
		check("no message is ever sent before the owner's set it up", Config.Remind.message == "" and homeOf(zoe).save.remind)
		leave(zoe)
		Remind.open({
			createUserNotification = function(id, about)
				table.insert(sent, { id = id, about = about })
				return { statusCode = 200 }
			end,
		})
		zoe = join("Zoe", 5151)
		tick(3)
		local other = join("Oda", 5152)
		tick(3)
		leave(other)
		check("...nor to anybody who hasn't asked", #sent == 0)
		local now = Load.clock + 5000
		leave(zoe)
		local p = #sent == 1 and sent[1].about.payload
		check("one, for when their pets have earned all they can, naming their finest", p and sent[1].id == 5151 and p.parameters.pet.stringValue == Load.module("src/shared/Pets").byId.wolf.name and math.abs(p.scheduleTime - now - Config.Remind.after) < 5, p and p.scheduleTime)
		zoe = join("Zoe", 5151)
		tick(3)
		leave(zoe)
		check("...and not another while that one's on its way", #sent == 1)
		Load.module("src/server/Services/Bases").onGone = function() end
	end
end
Load.done()
