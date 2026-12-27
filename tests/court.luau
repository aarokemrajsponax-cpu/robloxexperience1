-- Vespera's battle through the real server scripts: the gate, the entry fee, the group, the fight,
-- the rewards, and everything that can go wrong with them. lune run tests/court.luau
local Load = require("./load")
local check = Load.check
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Config = Load.module("src/shared/Config")
Config.Vespera.on = true
local E = Config.Vespera
local Seasons = Load.module("src/shared/Seasons")
local Domain = Load.module("src/shared/Domain")
-- (The clock here is five thousand seconds behind the server's.) Wednesday 9 September 2026, 02:50
-- in New York: ten minutes before she's due.
local function at(h, m)
	return Seasons.utc(2026, 9, 9) + (h + 4) * 3600 + (m or 0) * 60 - 5000
end
Load.clock = at(2, 50)
Load.kicked = {}
local counted = {}
Load.services.AnalyticsService = {
	LogOnboardingFunnelStepEvent = function() end,
	LogEconomyEvent = function() end,
	LogCustomEvent = function(_, who, name, value, fields)
		table.insert(counted, { who = who.Name, name = name, value = value, field = fields.CustomField01 })
	end,
}
Load.module("src/server/Main")
local Bases = Load.module("src/server/Services/Bases")
local Court = Load.module("src/server/Services/Court")
local Round = Load.module("src/server/Services/RoundService")
local state = Storage.Vespera

local function character(name)
	local m = Instance.new("Model")
	m.Name = name
	local root
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 }, { "Torso", 3 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(2, if spec[1] == "Head" then 1.2 else 2, 1)
		p.CFrame = CFrame.new(0, spec[2], 0)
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
	p.Name, p.UserId, p.DisplayName = name, id, name
	p.Character = character(name)
	table.insert(Load.players, p)
	Load.joined:Fire(p)
	return p
end
local function quit(p)
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
end
local function root(p)
	return p.Character:FindFirstChild("HumanoidRootPart")
end
local function tick(seconds, each)
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		Load.clock += 0.1
		if each then each() end
		Load.heartbeat:Fire(0.1)
		Load.catchUp()
	end
end
local function ask(p, what, about)
	Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(p, what, about)
end
local function press(p, button)
	Load.signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(p, button)
end
-- Everything sent under a name since `from`.
local function sent(name, kind, from)
	for i = #Load.sent, from or 1, -1 do
		local s = Load.sent[i]
		local e = s.args and s.args[1] or s[1]
		if s.name == name then
			for _, a in s.args or s do
				if type(a) == "table" and (a.kind == kind or a.what == kind) then return a, s end
			end
		end
	end
	return nil
end
local function save(p)
	return Bases.saveOf(p)
end
-- Where they stand, from the middle of her floor.
local function here(p)
	return root(p).CFrame.Position - Domain.CENTRE - Vector3.new(0, 3, 0)
end
local function stand(p, spot, look)
	local to = Domain.CENTRE + spot + Vector3.new(0, 3, 0)
	p.Character:PivotTo(CFrame.lookAt(to, to + (look or Vector3.new(0, 0, -1))))
end

-- The gate ---------------------------------------------------------------------------------------
local ava, ben = join("Ava", 501), join("Ben", 502)
save(ava).money, save(ben).money = 2000, 2000
save(ava).step, save(ben).step = 0, 0
tick(1.2)
-- (Whole numbers this big are kept to the nearest couple of minutes by Lune's attributes, not Roblox's.)
check("before three, it's shut, and says when it opens", state:GetAttribute("Open") == false and math.abs(state:GetAttribute("Opens") - Seasons.utc(2026, 9, 9) - 7 * 3600) < 130)
ask(ava, "vespera", "enter")
tick(1)
check("nobody gets in", ava:GetAttribute("Place") == "home" and save(ava).money == 2000 and sent("Show", "shut") ~= nil)
Load.clock = at(2, 55) + 1
tick(1.5)
check("five minutes before, everyone's told", sent("News", "soon") ~= nil)
local mark = #Load.sent
Load.clock = at(3, 0) - 1
tick(0.5)
check("not a second early", state:GetAttribute("Open") == false)
tick(2)
check("at three in New York it opens, by itself, and says so", state:GetAttribute("Open") == true and sent("News", "open", mark) ~= nil)
check("for as long as it should", math.abs(state:GetAttribute("Closes") - Seasons.utc(2026, 9, 9) - (7 + E.hours) * 3600) < 130)

-- Going in ---------------------------------------------------------------------------------------
save(ben).money = 100
ask(ben, "vespera", "enter")
tick(1)
check("no money, no way in", ben:GetAttribute("Place") == "home" and save(ben).money == 100 and sent("Show", "poor") ~= nil)
save(ben).money = 2000
ask(ava, "vespera", "enter")
ask(ava, "vespera", "enter")
check("the fee is taken once", save(ava).money == 2000 - E.cost and save(ava).vespera.paid == E.cost)
ask(ava, "ride")
tick(1)
check("you can't go two ways at once", not Round.isAboard(ava))
check("she's on the terrace", ava:GetAttribute("Place") == "domain" and state:GetAttribute("Stage") == "Gather" and (here(ava) - Domain.Terrace.at).Magnitude < 30, tostring(here(ava)))
check("the server hears a group is gathering", sent("News", "gathering") ~= nil)
check("the entry isn't spent yet", save(ava).vespera.paid == E.cost)
ask(ava, "vespera", "leave")
tick(1)
check("leaving before it begins gives it back", ava:GetAttribute("Place") == "home" and save(ava).money == 2000 and save(ava).vespera.paid == 0)
tick(0.5)
check("and nobody's there", state:GetAttribute("Stage") == "Idle" and state:GetAttribute("Count") == 0)
-- They go while it's still gathering: it's theirs when they come back.
ask(ben, "vespera", "enter")
tick(1)
local his = save(ben)
quit(ben)
tick(0.3)
check("gone while waiting: nothing lost", his.money + his.vespera.paid == 2000 and state:GetAttribute("Stage") == "Idle", his.money .. " " .. his.vespera.paid)
his.money, his.vespera.paid = 1500, 500
ben = join("Ben", 502)
save(ben).money, save(ben).step = 2000, 0
tick(0.5)

-- A battle for two --------------------------------------------------------------------------------
ask(ava, "vespera", "enter")
ask(ben, "vespera", "enter")
tick(1.2)
check("two in the group", state:GetAttribute("Count") == 2)
-- One of them resets their character. The new body appears on the island, and it's a moment before it
-- can be moved: time enough to be seen there.
do
	local island = Load.module("src/shared/Plot").CENTRE
	Load.waits = true
	Load.signalOf(ben, "CharacterRemoving"):Fire(ben.Character)
	ben.Character = character("Ben")
	ben.Character:PivotTo(CFrame.new(island + Vector3.new(0, 3, 0)))
	Load.signalOf(ben, "CharacterAdded"):Fire(ben.Character)
	tick(0.1)
	Load.waits = false
	tick(3)
	check("resetting while they gather puts them back with the group", ben:GetAttribute("Place") == "domain" and (here(ben) - Domain.Terrace.at).Magnitude < 40, tostring(here(ben)))
end
ask(ava, "vespera", "ready")
tick(0.3)
check("one ready: still waiting", state:GetAttribute("Ready") == 1 and state:GetAttribute("EndsAt") - (Load.clock + 5000) > E.ready + 1 and ava:GetAttribute("Ready") == true)
ask(ben, "vespera", "ready")
tick(0.3)
check("both ready: a short count", state:GetAttribute("EndsAt") - (Load.clock + 5000) <= E.ready)
tick(E.ready + 0.2)
local peek = Court.peek()
check("it begins", state:GetAttribute("Stage") == "Fight" and peek.fight ~= nil)
check("the entry is spent now", save(ava).vespera.paid == 0 and save(ava).money == 2000 - E.cost)
check("she's as strong as two", state:GetAttribute("MostHealth") == E.health.first + E.health.each)
check("they stand on her floor, held while she comes in", here(ava).Magnitude < 50 and root(ava).Anchored)
check("their health is over their heads", ava.Character:GetAttribute("Health") == 100 and ava.Character:GetAttribute("Lives") == E.lives and ava.Character:GetAttribute("Fighter") == "p501")
press(ava, "action")
ask(ava, "vespera", "skip")
tick(0.3)
check("the first time, nobody skips it", root(ava).Anchored and Court.peek().fight.state == "enter" and ava:GetAttribute("Seen") == nil)
tick(6)
check("then let go", not root(ava).Anchored)
-- (A cheater's device could ask for the arena from in here.)
local had = save(ava).money
ask(ava, "ride")
tick(1)
check("no way into the arena out of a battle", not Round.isAboard(ava) and ava:GetAttribute("Place") == "domain" and save(ava).money == had)
check("she's marked for every screen", Workspace.Court:FindFirstChild("Vespera") ~= nil)
tick(0.4)
local v = Court.peek().fight
check("phase one", v.phase == 1 and state:GetAttribute("Phase") == 1)
-- (From here the test moves her: what she does is tests/boss.luau's to check.)
local function calm()
	v.jobs, v.hazards, v.goal, v.freeAt = {}, {}, nil, math.huge
	v.guard, v.high, v.up = false, 0, 0
end
calm()
v.at = Vector3.new(0, 0, 0)
stand(ava, Vector3.new(0, 0, 9))
stand(ben, Vector3.new(0, 0, 60))
tick(1.6)
local before = v.health
press(ava, "action")
tick(0.1)
check("a swing within reach hurts her", math.abs(before - v.health - 11) < 0.01, before - v.health)
check("only whoever swung is sent the number", sent("Boss", "struck") ~= nil and sent("Boss", "struck").amount == 11)
press(ben, "action")
tick(0.2)
check("one from across the floor doesn't", math.abs(before - v.health - 11) < 0.01)
tick(1)
for _ = 1, 60 do press(ava, "action") end
tick(0.1)
check("swinging sixty times at once is one swing", math.abs(before - v.health - 22) < 0.01, before - v.health)
stand(ava, Vector3.new(0, 0, 9), Vector3.new(0, 0, 1))
tick(1)
press(ava, "action")
tick(0.1)
check("facing away doesn't", math.abs(before - v.health - 22) < 0.01)
-- What's sold for Robux works in here as well.
do
	local f = Court.peek().contest.fighters.p501
	local slots = { f.slots[1], f.slots[2] }
	f.slots[1], f.slots[2] = "Freeze", "Guard"
	local was = v.health
	v.ids += 1
	local moth = v.ids
	v.moths[moth] = { id = moth, at = Vector3.new(6, 0, 9), look = Vector3.new(1, 0, 0), health = 500, biteAt = 0, near = 0 }
	press(ava, "ability1")
	tick(0.1)
	check("Freeze: she feels it, and her moths stop", was - v.health > 10 and v.moths[moth].health < 500 and v.moths[moth].biteAt > Load.clock + 1, was - v.health)
	local after = v.health
	press(ava, "ability1")
	tick(0.1)
	check("and not twice", v.health == after)
	press(ava, "ability2")
	local bitten = v.moths[moth].health
	tick(3)
	check("a Bodyguard goes for whatever's nearest by itself", v.moths[moth].health < bitten, bitten - v.moths[moth].health)
	v.moths[moth] = nil
	tick(3)
	check("and for her when there's nothing else", v.health < after, after - v.health)
	check("and it's there for everyone to see", (function()
		for _, x in Workspace.Court:GetChildren() do
			if x:GetAttribute("Kind") == "Guard" and x.Name == "Helperp501!" then return true end
		end
		return false
	end)())
	Court.peek().helpers["p501!"].untilTime = 0
	tick(0.2)
	check("gone when its time's up", Workspace.Court:FindFirstChild("Helperp501!") == nil)
	f.slots[1], f.slots[2] = slots[1], slots[2]
	calm()
end
-- Hurt, down, helped up.
local V = Load.module("src/shared/Vespera")
stand(ben, Vector3.new(0, 0, 40))
tick(1)
local function strike(who, amount)
	table.insert(v.events, { kind = "hurt", who = who, amount = amount, name = "Test", push = Vector3.new(0, 0, 14) })
	tick(0.1)
end
strike("p502", 30)
check("being hit hurts", ben.Character:GetAttribute("Health") == 70 and sent("Push") == nil, ben.Character:GetAttribute("Health"))
strike("p502", 90)
check("and puts you down, where you are", ben.Character:GetAttribute("Out") == true and root(ben).Anchored and math.abs(here(ben).Z - 40) < 3)
press(ben, "action")
press(ben, "boost")
tick(1)
check("from down there you can't do anything", ben.Character:GetAttribute("Boost") == nil)
check("everyone sees when they'd be up by themselves", ben.Character:GetAttribute("Rises") ~= nil)
stand(ava, Vector3.new(0, 0, 36))
tick(1)
check("a friend beside them: it shows", (ben.Character:GetAttribute("Help") or 0) > 10)
tick(1.6)
check("up again, and it cost nothing", ben.Character:GetAttribute("Out") == false and ben.Character:GetAttribute("Lives") == E.lives and not root(ben).Anchored and ben.Character:GetAttribute("Health") >= 70)
-- They reset their character: that's being knocked out, no way round it. (Nobody near to help.)
stand(ava, Vector3.new(0, 0, 9))
tick(3)
Load.signalOf(ben, "CharacterRemoving"):Fire(ben.Character)
ben.Character = character("Ben")
Load.signalOf(ben, "CharacterAdded"):Fire(ben.Character)
tick(0.3)
check("resetting doesn't get anyone out of trouble", ben.Character:GetAttribute("Out") == true and root(ben).Anchored and math.abs(here(ben).Z - 40) < 4 and ben:GetAttribute("Place") == "domain", tostring(here(ben)))
tick(E.back + 0.5)
check("and costs a life", ben.Character:GetAttribute("Lives") == E.lives - 1 and ben.Character:GetAttribute("Out") == false)
-- Off the floor, or through the air.
local floor_ = here(ava)
stand(ava, Vector3.new(0, 0, 130))
tick(0.3)
check("nobody can be anywhere but her floor", Domain.flat(here(ava)) < 90, tostring(here(ava)))
stand(ava, Vector3.new(0, 30, 20))
tick(3)
check("or stay up in the air", here(ava).Y < 5)
-- Or be nowhere: a cheat's device can say its place isn't a number, and every distance from there is
-- nonsense. She'd go looking for them and never be seen again.
do
	local good = v.at
	tick(1.5, function()
		for _, d in ava.Character:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = CFrame.new(0 / 0, 0 / 0, 0 / 0)
			end
		end
		press(ava, "action")
		v.goal = Domain.within(v.people.p501.at, 60)
	end)
	check("somebody who is nowhere doesn't take her with them", v.at.Magnitude < 100 and v.people.p501.at == v.people.p501.at, tostring(v.at))
	v.goal, v.at = nil, good
	stand(ava, Vector3.new(0, 0, 9))
	tick(2.5)
	check("...and stands on her floor again", Domain.flat(here(ava)) < 90, tostring(here(ava)))
end
-- A round in the arena goes on without touching them.
local cat = join("Cat", 503)
save(cat).money, save(cat).step = 2000, 0
ask(cat, "ride")
tick(14)
check("a round in the arena at the same time leaves them alone", Round.peek().phase ~= "Idle" and ava.Character:GetAttribute("Health") ~= nil and ava:GetAttribute("Place") == "domain" and not Round.isAboard(ava))
check("and they aren't sent its fight", (function()
	for i = #Load.sent, 1, -1 do
		if Load.sent[i].name == "Boss" and Load.sent[i].to == cat then return false end
	end
	return true
end)())
-- Someone arrives late, in phase one.
local dan = join("Dan", 504)
save(dan).money, save(dan).step = 2000, 0
tick(0.3)
calm()
local most = v.most
ask(dan, "vespera", "enter")
tick(1)
check("late, in phase one: straight in, and she grows", dan:GetAttribute("Place") == "domain" and v.fighters.p504 ~= nil and v.most == most + E.health.each and save(dan).vespera.paid == 0)
check("safe for a moment", dan.Character:GetAttribute("Bubble") ~= nil)
quit(dan)
tick(0.3)
check("gone in the middle of it: she shrinks, and it goes on", v.fighters.p504 == nil and v.most == most and state:GetAttribute("Stage") == "Fight" and state:GetAttribute("Count") == 2)
-- Phase two: nobody new.
v.guard = false
v:strike("p501", 1e9, Load.clock)
tick(7)
check("phase two", state:GetAttribute("Phase") == 2)
local eve = join("Eve", 505)
save(eve).money, save(eve).step = 2000, 0
tick(0.3)
ask(eve, "vespera", "enter")
tick(1)
check("too late now: kept out, and nothing taken", eve:GetAttribute("Place") == "home" and save(eve).money == 2000 and sent("Show", "wait") ~= nil)
-- To the end.
calm()
v.guard = false
v:strike("p501", 1e9, Load.clock)
tick(7)
check("phase three: the floor has shrunk under everyone", state:GetAttribute("Reach") == Domain.INNER and Domain.flat(here(ava)) <= Domain.INNER and Domain.flat(here(ben)) <= Domain.INNER)
calm()
v:strike("p501", 1e9, Load.clock)
tick(0.2)
check("her last stand", state:GetAttribute("State") == "last" and state:GetAttribute("BloomsTo") ~= nil and state:GetAttribute("Bloom1") ~= nil)
v.fighters.p502.points = 0 -- (Ben did nothing at all.)
local rich, cocoons = save(ava).money, #save(ava).queue + #save(ava).hatching
local bens = save(ben).money
mark = #Load.sent
for _, b in v.blooms do b.charge = 0.99 end
for _, b in table.clone(v.blooms) do
	stand(ava, b.at)
	stand(ben, Vector3.new(0, 0, 0))
	tick(0.3)
end
check("everything's lit, and it isn't over", state:GetAttribute("Stage") == "Fight" and state:GetAttribute("State") == "final", tostring(state:GetAttribute("State")))
-- The last of her light: a swing as it lands, by the ordinary button, sends it back.
local function light()
	for _, h in v.hazards do
		if h.answers and not h.done then return h end
	end
	return nil
end
local sentBack, thrown = 0, 0
for _ = 1, 200 do
	local h = light()
	if state:GetAttribute("Stage") ~= "Fight" then break end
	stand(ava, Vector3.new(0, 0, 30))
	stand(ben, Vector3.new(4, 0, 30))
	tick(0.1)
	if h and Load.clock >= h.lands - 0.1 and thrown ~= h.id then
		thrown = h.id
		press(ava, "action")
		sentBack += if h.done then 1 else 0
	end
end
check("sent back by the server's own clock", sentBack == E.attacks.Last.answers[2] and v.fighters.p501.answered == sentBack, sentBack)
check("she's beaten", state:GetAttribute("Stage") == "Won", tostring(state:GetAttribute("Stage")))
local mine = save(ava).vespera
check("beating her is worth her cocoon, moondust and money, for certain", #save(ava).queue + #save(ava).hatching == cocoons + 1 and mine.dust >= E.reward.dust and save(ava).money >= rich + E.reward.money.least and mine.wins == 1 and mine.day == 20260909, mine.dust)
local got = sent("Boss", "result", mark)
check("everyone is told what they got", got ~= nil and got.won == true and #got.list == 2)
do
	local n = 0
	for _, c in counted do
		n += if c.name == "VesperaBeaten" and c.value == 1 and string.match(c.field, "^Phase %- %d$") then 1 else 0
	end
	check("...and it's counted for the owner, once for each of them", n == 2, n)
end
local own = nil
for _, r in got.list do if r.who == 501 then own = r end end
check("and what each of them did", own.dealt > 0 and own.blooms >= 1 and own.answered == sentBack and own.saved >= 1 and own.falls == 0, own.blooms .. " " .. own.saved)
check("never down: it's kept", mine.flawless == 1 and got.left ~= nil)
check("and somebody who fell didn't do that", save(ben).vespera.flawless == 0)
check("doing nothing gets nothing", save(ben).vespera.wins == 0 and save(ben).vespera.dust == 0 and save(ben).money == bens)
check("the whole server hears", sent("News", "beaten", mark) ~= nil)
tick(E.results + 2)
check("then everyone goes home, free to move, with nothing left on them", ava:GetAttribute("Place") == "home" and ava.Character:GetAttribute("Health") == nil and not root(ava).Anchored and state:GetAttribute("Stage") == "Idle" and state:GetAttribute("Phase") == nil)

-- The same day again --------------------------------------------------------------------------------
local function battle(p)
	ask(p, "vespera", "enter")
	tick(1.2)
	ask(p, "vespera", "ready")
	tick(E.ready + 0.5 + 10)
	v = Court.peek().fight
	v.fighters["p" .. p.UserId].points = 1e6
end
local function win()
	table.insert(v.events, { kind = "over", ok = true })
	v.state = "won"
	tick(0.2)
	tick(E.results + 2)
end
local queue = #save(ava).queue + #save(ava).hatching
local dust, wealth = mine.dust, save(ava).money
battle(ava)
win()
check("a second win the same day is worth a little", mine.wins == 2 and mine.dust == dust + E.again.dust and #save(ava).queue + #save(ava).hatching == queue and save(ava).money < wealth + E.reward.money.least)
for _ = 1, E.again.most + 1 do
	battle(ava)
	win()
end
check("and there's an end to it", mine.dust == dust + E.again.dust * E.again.most, mine.dust - dust)
-- Lost.
wealth = save(ava).money
battle(ava)
v.fighters.p501.lives = 0
strike("p501", 999)
tick(0.3)
check("lost: some of the entry back", state:GetAttribute("Stage") == "Lost" and save(ava).money == wealth - E.cost + math.floor(E.cost * E.tried[1]), save(ava).money - wealth)
local told = sent("Boss", "result")
check("told how much of her was left, and that she'll be gentler", told.won == false and told.left > 0.9 and told.gentler == true and told.cost == E.cost and mine.tries == 1)
-- Straight back in.
wealth = save(ava).money
local battles = mine.seen
ask(ava, "vespera", "again")
ask(ava, "vespera", "again")
tick(0.2)
check("again: the entry once, and back to the terrace", save(ava).money == wealth - E.cost and mine.paid == E.cost and state:GetAttribute("Stage") == "Gather" and ava:GetAttribute("Place") == "domain" and (here(ava) - Domain.Terrace.at).Magnitude < 30, tostring(state:GetAttribute("Stage")))
check("on their feet, with nothing left of the last one", ava.Character:GetAttribute("Out") == nil and not root(ava).Anchored and Court.peek().fight == nil and ava:GetAttribute("Ready") == true)
tick(E.ready + 0.4)
v = Court.peek().fight
check("and in she comes, a little gentler", state:GetAttribute("Stage") == "Fight" and mine.paid == 0 and math.abs(v:bite() - E.softer[1] * (1 - E.mercy.each)) < 1e-9 and mine.seen == battles + 1)
check("someone who has seen it can skip it", ava:GetAttribute("Seen") == true and root(ava).Anchored)
ask(ava, "vespera", "skip")
tick(0.3)
check("let go at once", not root(ava).Anchored)
tick(1.6)
check("and it has begun", v.phase == 1 and v.state == "fight")
v.fighters.p501.points = 1e6
v.fighters.p501.lives = 0
v.guard = false
strike("p501", 999)
tick(0.3)
check("lost again: gentler still", state:GetAttribute("Stage") == "Lost" and mine.tries == 2)
-- Changing your mind before it begins.
wealth = save(ava).money
ask(ava, "vespera", "again")
tick(0.3)
ask(ava, "home")
tick(1)
check("the home button works from here too, and the entry comes back", ava:GetAttribute("Place") == "home" and save(ava).money == wealth and mine.paid == 0)
tick(1)
-- The next day: everything again.
Load.clock = at(27, 1)
tick(1.5)
queue = #save(ava).queue + #save(ava).hatching
battle(ava)
win()
check("winning ends her mercy", mine.tries == 0)
check("the next day it's all there to win again", mine.day == 20260910 and mine.extra == 0 and #save(ava).queue + #save(ava).hatching > queue - 3 and mine.dust > dust + 5)

-- The treasury ---------------------------------------------------------------------------------------
mine.dust = 59
save(ava).styles.MonarchWings, save(ava).styles.VesperaCrown = nil, nil
ask(ava, "vespera", { buy = 1 })
check("not enough moondust", save(ava).styles.MonarchWings == nil and mine.dust == 59 and sent("Show", "dust") ~= nil)
mine.dust = 60
ask(ava, "vespera", { buy = 1 })
check("moondust buys the wings, for certain", save(ava).styles.MonarchWings == true and mine.dust == 0)
mine.dust = 60
tick(1)
ask(ava, "vespera", { buy = 1 })
check("only once", mine.dust == 60)
ask(ava, "style", "MonarchWings")
check("they're worn, for everyone to see", save(ava).wings == "MonarchWings" and ava.Character:GetAttribute("Wings") == "MonarchWings")
ask(ava, "style", "VesperaCrown")
check("the crown can't be had for money", save(ava).crown == "" and save(ava).styles.VesperaCrown == nil)
mine.dust = 120
local pets = #save(ava).pets
ask(ava, "vespera", { buy = 3 })
check("or a Monarch Butterfly", #save(ava).pets == pets + 1 and save(ava).pets[#save(ava).pets].id == "monarch")
local Economy = Load.module("src/shared/Economy")
check("which lifts every pet a little", math.abs(Economy.income({ { uid = 1, id = "pup", level = 1 }, { uid = 2, id = "monarch", level = 1 } }, 6) - (1 + 150) * (1 + E.lift)) < 1e-6)
-- Rubbish from a screen.
for _, junk in { 7, true, {}, { buy = 0 }, { buy = "1" }, { buy = 0 / 0 }, { buy = 99 }, "nothing", "", { buy = {} } } do
	ask(ava, "vespera", junk)
	tick(0.3)
end
ask(ava, "vespera", nil)
check("rubbish does nothing", mine.dust == 0 and ava:GetAttribute("Place") == "home")

-- The odds, over many wins -------------------------------------------------------------------------
do
	local crowns, n = 0, 400
	-- (Straight to the reward: a battle each would take all day.)
	for k = 1, n do
		save(eve).styles, save(eve).vespera.day = {}, 0
		local r = Court.reward(eve, 100)
		crowns += if #r.styles > 0 then 1 else 0
	end
	local expected = 1 - (1 - E.bonus.MonarchWings / 100) * (1 - E.bonus.VesperaCrown / 100)
	check("the bonus turns up as often as it says", math.abs(crowns / n - expected) < 0.035, crowns / n .. " against " .. expected)
end

-- The owner's ------------------------------------------------------------------------------------------
Court.shut()
tick(1.2)
check("the owner can shut it", state:GetAttribute("Open") == false)
Load.clock = at(51, 0) + 2
tick(1.2)
check("and it still opens at three the next day", state:GetAttribute("Open") == true and state:GetAttribute("Forced") == false)
Load.clock = at(48 + 23, 30)
tick(1.2)
check("at eleven at night it shuts", state:GetAttribute("Open") == false)
mark = #Load.sent
Court.open(30)
tick(0.2)
check("the owner can open it any time", state:GetAttribute("Open") == true and sent("News", "open", mark) ~= nil)
Court.next("Hard", true)
battle(eve)
check("a special battle", state:GetAttribute("Level") == "Hard" and v.most == E.health.first * E.levels.Hard.health)
wealth = save(eve).money
Court.stop()
tick(7)
check("stopped: everyone home, with their entry back", eve:GetAttribute("Place") == "home" and save(eve).money == wealth + E.cost and state:GetAttribute("Stage") == "Idle", save(eve).money - wealth)
Load.clock += 31 * 60
tick(1.2)
check("then it's the clock's again", state:GetAttribute("Open") == false)
Court.reset()
check("nothing left over", Court.peek().forced == nil and Court.peek().rules.level == "Normal")
-- A whole server at once.
Court.open(30)
quit(cat)
tick(1)
local crowd = {}
for k = 1, 5 do
	local p = join("Guest" .. k, 600 + k)
	save(p).money, save(p).step = 5000, 0
	table.insert(crowd, p)
end
tick(0.5)
for _, p in { ava, ben, eve, table.unpack(crowd) } do
	save(p).money = 5000
	ask(p, "vespera", "enter")
end
tick(1.2)
check("eight can go in together", state:GetAttribute("Count") == 8, state:GetAttribute("Count"))
tick(E.gather)
v = Court.peek().fight
check("at the end of the wait it begins, ready or not", v ~= nil and v.most == E.health.first + 7 * E.health.each)
local spots, apart = {}, true
for _, g in Court.peek().guests do
	for _, s in spots do apart = apart and (s - g.last).Magnitude > 5 end
	table.insert(spots, g.last)
end
check("all apart", apart)
-- It runs by itself for a while with everyone standing about: no errors, and it ends.
tick(260)
check("a group that does nothing loses, and is sent home", state:GetAttribute("Stage") ~= "Fight", tostring(state:GetAttribute("Stage")) .. " " .. tostring(state:GetAttribute("Phase")))
tick(20)
check("all of them", ava:GetAttribute("Place") == "home" and crowd[5]:GetAttribute("Place") == "home" and state:GetAttribute("Stage") == "Idle")
Load.done()
