-- Somebody trying to cheat: every trick a player's own device could play on the real server
-- scripts, and what must still be true afterwards.
local Load = require("./load")
local check = Load.check
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Enum = Load.roblox.Enum

Load.module("src/server/Main")
local Round = Load.module("src/server/Services/RoundService")
local Bases = Load.module("src/server/Services/Bases")
local Guard = Load.module("src/server/Guard")
local Motion = Load.module("src/server/Motion")
local Room = Load.module("src/shared/Room")
local Plot = Load.module("src/shared/Plot")
local Config = Load.module("src/shared/Config")
local Economy = Load.module("src/shared/Economy")
local E = Config.Economy

local kicked = {}
Load.roblox.implementMethod("Player", "Kick", function(p, why)
	kicked[p.UserId] = why or ""
end)
local function character(name)
	local m = Instance.new("Model")
	m.Name = name
	local root
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 }, { "Torso", 3 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(2, if spec[1] == "Head" then 1.2 else 2, 1)
		p.CFrame = CFrame.new(0, 100 + spec[2], 0)
		p.Parent = m
		root = root or p
	end
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Health = 100
	h.Parent = m
	m.PrimaryPart = root
	m.Parent = Workspace
	return m
end
local function join(name, id)
	local p = Instance.new("Player")
	p.Name, p.DisplayName, p.UserId = name, name, id
	p.Character = character(name)
	table.insert(Load.players, p)
	Load.joined:Fire(p)
	return p
end
local function quit(p)
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
end
local broke = {}
local function safely(fn, ...)
	local ok, why = pcall(fn, ...)
	if not ok and not table.find(broke, tostring(why)) then
		table.insert(broke, tostring(why))
	end
end
local function tick(seconds, each)
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		Load.clock += 0.1
		if each then
			each()
		end
		safely(Load.heartbeat.Fire, nil, 0.1)
		safely(Load.catchUp)
	end
end
local function ask(p, what, about)
	safely(function()
		Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(p, what, about)
	end)
end
local function press(p, button)
	safely(function()
		Load.signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(p, button)
	end)
end
local function phase()
	return Storage.Round:GetAttribute("Phase")
end
local function untilPhase(want, most)
	for _ = 1, most * 10 do
		if phase() == want then
			return true
		end
		tick(0.1)
	end
	return false
end
local function homeOf(p)
	return Bases.peek().homes[p]
end
local function put(p, at) -- (their own device says they're here)
	p.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
end
local function stand(p, spot)
	put(p, homeOf(p).frame * spot)
	Motion.placed(homeOf(p).track, homeOf(p).frame * spot)
end

---------------------------------------------------------------------------------------------------
-- 1. The arena: flying, walking through walls, being nobody
---------------------------------------------------------------------------------------------------
local eve = join("Eve", 901)
tick(1)
ask(eve, "ride")
tick(0.3)
check("nobody's up there before the raccoon's given their cocoon back", Round.peek().match == nil and homeOf(eve).save.rides == 0)
ask(eve, "orin", "snatched")
ask(eve, "skip")
ask(eve, "ride")
untilPhase("Look", 10)
do
	local r = Round.peek()
	local me, track = r.match.contest.fighters.p901, r.riders.p901.track
	-- Straight to the cocoon furthest from her, before the start. (One close by she could walk to in time.)
	local from, spot = r.match.bodies.p901.feet(), r.match.things[1].at
	for _, thing in r.match.things do
		spot = if (thing.at - from).Magnitude > (spot - from).Magnitude then thing.at else spot
	end
	put(eve, spot)
	untilPhase("Fight", 10)
	press(eve, "grab")
	tick(0.7)
	check("jumping to a cocoon while everyone is still looking doesn't win the race for it", me.holding == nil)
	local function give()
		-- (She has one, fairly, and stands on the floor with it.)
		if me.holding then
			r.match.contest:drop("p901", Load.clock)
			r.match:settle()
		end
		r.riders.p901.body.place(Vector3.new(40, 0, 74), Vector3.new(0, 0, -1))
		me.outUntil, me.health, me.bubbleUntil = nil, 100, math.huge
		track.shutUntil, track.caught = 0, {}
		local thing
		for id, o in r.match.contest.objects do
			if o.state ~= "held" then
				thing = o
			end
		end
		if not thing then
			thing = r.match.contest.objects[1]
			r.match.contest:drop(thing.holder, Load.clock)
			r.match:settle()
		end
		thing.state, thing.holder, thing.last, thing.grip, thing.maxGrip, thing.grabbedAt = "held", "p901", "p901", 1e6, 1e6, Load.clock
		me.holding = thing.id
		tick(0.8)
		return thing
	end
	local thing = give()
	check("(she's holding one)", me.holding == thing.id)
	tick(1.5, function()
		me.bubbleUntil = math.huge
	end)
	check("standing still with it is fine", me.holding == thing.id)
	-- Up, out of everyone's reach.
	put(eve, Vector3.new(40, 11, 74))
	tick(1)
	check("a jump is a jump", me.holding == thing.id)
	local up = 0
	tick(3, function()
		if me.holding then
			up += 0.1
			put(eve, Vector3.new(40, 11, 74))
		end
	end)
	local feet = r.match.bodies.p901.feet()
	check("hovering out of reach: the cocoon falls, and she's back on the floor", me.holding == nil and up < 2.5 and feet.Y < 2, up .. " " .. feet.Y)
	thing = give()
	put(eve, Vector3.new(40, -12, 74))
	tick(0.2)
	check("so does hiding under the floor", me.holding == nil and r.match.bodies.p901.feet().Y > -1)
	thing = give()
	-- (Slowly, so that it isn't speed that gives her away.)
	for k = 1, 60 do
		if me.holding then
			put(eve, Vector3.new(40, 0, 74 + k * 1.4))
			tick(0.1)
		end
	end
	feet = r.match.bodies.p901.feet()
	check("walking out through the wall", me.holding == nil and math.abs(feet.Z) <= Room.SIZE / 2 + 0.5, feet.Z)
	-- Nowhere at all: a place that isn't a number, which no distance can be measured from.
	thing = give()
	tick(0.5, function()
		me.bubbleUntil = math.huge
		if me.holding then
			for _, d in eve.Character:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = CFrame.new(0 / 0, 0 / 0, 0 / 0)
				end
			end
		end
	end)
	feet = r.match.bodies.p901.feet()
	check("nobody can be nowhere: the cocoon falls, and she's back on the floor", me.holding == nil and feet == feet and (feet - Vector3.new(40, 0, 74)).Magnitude < 12, tostring(feet))
	-- Honest ways to be high up.
	thing = give()
	local ok = true
	for _, at in { Room.Movers[1].from + Vector3.new(3, 0, 2), Vector3.new(0, 12, 0), Vector3.new(8.8, 12, 0), Vector3.new(66, 10, -66) } do
		r.riders.p901.body.place(at, Vector3.new(0, 0, -1))
		tick(3)
		ok = ok and me.holding == thing.id
	end
	check("riding a platform, the crown's edge and the high garden are all fine", ok)
	-- Put somewhere by the game (a portal, a Switcheroo) on a bad connection: for a second their own
	-- device goes on saying they're where they were.
	local noted = Guard.notes(eve).speed or 0
	local old = Vector3.new(40, 0, 74)
	r.riders.p901.body.place(old, Vector3.new(0, 0, -1))
	tick(2.5)
	local new = Room.Portals[1].at + Room.Portals[1].look * 7
	r.riders.p901.body.place(new, Vector3.new(0, 0, -1))
	tick(1.2, function()
		me.bubbleUntil = math.huge
		put(eve, old)
	end)
	local kept = me.holding == thing.id
	put(eve, new)
	tick(1)
	check("through a portal with a second's delay: they keep their cocoon, and nobody notes it", (new - old).Magnitude > 40 and kept and me.holding == thing.id and (Guard.notes(eve).speed or 0) == noted)
	r.riders.p901.body.place(old, Vector3.new(0, 0, -1))
	tick(3, function()
		me.bubbleUntil = math.huge
		put(eve, new)
	end)
	check("...but not somebody who simply won't be moved", me.holding == nil and (Guard.notes(eve).speed or 0) > noted)
	thing = give()
	-- No body: nothing to hit.
	local legs = eve.Character:FindFirstChildOfClass("Humanoid")
	legs.Health = 0
	tick(1.5)
	check("a holder with no living body lets go", me.holding == nil)
	legs.Health = 100
	-- Zipping about, again and again.
	r.riders.p901.body.place(Vector3.new(40, 0, 74), Vector3.new(0, 0, -1))
	tick(0.8)
	for k = 1, 6 do
		put(eve, Vector3.new(if k % 2 == 0 then 40 else -20, 0, 74))
		tick(0.8)
	end
	check("jumping about over and over: put back where she really was, and noted", (r.match.bodies.p901.feet() - Vector3.new(40, 0, 74)).Magnitude < 12 and (Guard.notes(eve).speed or 0) >= 3 and (Guard.notes(eve).air or 0) >= 3)
	-- Home things, from the arena.
	local levels = Load.copy(homeOf(eve).save.levels)
	homeOf(eve).save.money = 1e6
	stand(eve, Plot.Stations[1].at + Vector3.new(4, 0, 0))
	ask(eve, "train", "speed")
	tick(0.5)
	check("no training in the middle of a round", homeOf(eve).save.levels.speed == levels.speed and eve.Character:GetAttribute("Training") == nil)
end

---------------------------------------------------------------------------------------------------
-- 2. Rubbish, by the thousand
---------------------------------------------------------------------------------------------------
do
	local random = Load.Random.new(7)
	local junk = { nil, true, false, 0, -1, 1.5, 1e300, -1e300, 1 / 0, -1 / 0, 0 / 0, "", "Bat", "__index", string.rep("x", 5000), {}, { name = {} }, { name = "Dash", slot = 0 / 0 }, { name = "Dash", slot = {} }, { music = 1 / 0 }, { [1] = 1, a = 2 }, Vector3.new(0 / 0, 0, 0), CFrame.new(), eve, Enum.Material.Neon }
	local words = { "ride", "home", "again", "open", "train", "upgradePet", "sellPet", "space", "weapon", "ability", "style", "skip", "setting", "all", "", "money", "__index", "__call", "pet", "code", "owner", "buy" }
	local home = homeOf(eve)
	home.save.money, home.save.pets = 500, {}
	local before = Load.copy(home.save)
	for k = 1, 4000 do
		local what = words[random:NextInteger(1, #words)]
		if what ~= "home" and what ~= "again" then
			ask(eve, if random:NextNumber() < 0.1 then junk[random:NextInteger(2, #junk)] else what, junk[random:NextInteger(1, #junk)])
		end
		press(eve, junk[random:NextInteger(1, #junk)])
		if k % 4 == 0 then
			tick(0.1)
		end
	end
	local s = home.save
	local bad = nil
	for name, v in { money = s.money, earned = s.earned, pad = s.pad, spaces = s.spaces, music = s.settings.music, sounds = s.settings.sounds, won = s.won } do
		if type(v) ~= "number" or v ~= v or v < 0 or v == math.huge then
			bad = name
		end
	end
	check("thousands of rubbish messages: nothing breaks", #broke == 0, broke[1])
	check("...and no number in the save is spoiled", bad == nil, bad)
	check("...nothing was handed out", #s.pets == 0 and s.levels.speed == before.levels.speed and s.opened == before.opened)
	check("...and the server still runs", phase() ~= nil and Round.peek().number >= 1)
end
do
	-- As fast as a program can send.
	local mal = join("Mal", 902)
	tick(1)
	local s = homeOf(mal).save
	s.money = 1e9
	local levels = s.spaces
	for _ = 1, 400 do
		ask(mal, "space")
	end
	check("four hundred asks in one instant: a handful are heard", s.spaces - levels <= 8, s.spaces - levels)
	for _ = 1, 30 do
		for _ = 1, 100 do
			press(mal, "grab")
		end
		tick(0.1)
	end
	check("a flood is noted, and shown the door", kicked[902] ~= nil and (Guard.notes(mal).flood or 0) >= 1)
	quit(mal)
	kicked = {}
	-- An excitable person: eight presses a second for a minute, and a frozen phone catching up.
	local kid = join("Kid", 903)
	tick(1)
	for k = 1, 600 do
		if k % 5 ~= 0 then
			press(kid, "action")
		end
		if k % 200 == 0 then
			for _ = 1, 90 do
				press(kid, "action")
			end
		end
		tick(0.1)
	end
	check("somebody hammering the buttons is only somebody hammering the buttons", kicked[903] == nil)
	quit(kid)
end

---------------------------------------------------------------------------------------------------
-- 3. Money: spending it twice, getting it back twice
---------------------------------------------------------------------------------------------------
do
	local sam = join("Sam", 904)
	tick(1)
	ask(sam, "landed")
	ask(sam, "orin", "snatched")
	ask(sam, "skip")
	local s = homeOf(sam).save
	s.money, s.rides, s.earned = 200, 5, 0
	for _ = 1, 5 do
		ask(sam, "ride")
	end
	tick(1.2)
	check("mashing PLAY pays one fare", s.money == 200 - E.ride)
	for _ = 1, 5 do
		ask(sam, "home")
	end
	ask(sam, "again")
	tick(1.2)
	local ticket = sam:GetAttribute("Place")
	check("mashing HOME brings it back once at most, and it doesn't count as earned", ticket == "home" and s.money <= 200 and s.earned <= E.pay.round + E.pay.secondsMost, s.money .. " " .. s.earned)
	-- The last $600, on two things at once.
	tick(2)
	s.money = 600
	ask(sam, "weapon", "Squeaker")
	ask(sam, "ability", { name = "Dash" })
	ask(sam, "style", "Mist")
	check("the last of the money buys one thing, not three", s.money == 0 and s.weapons.Squeaker and not s.abilities.Dash and not s.styles.Mist)
	-- Out of the lift doors and onto a machine.
	tick(2)
	s.money = 1000
	stand(sam, Plot.Stations[1].at + Vector3.new(4, 0, 0))
	ask(sam, "ride")
	ask(sam, "train", "speed")
	tick(1)
	check("nobody starts a workout as the lift doors shut", s.levels.speed == 0 and not sam.Character.HumanoidRootPart.Anchored)
	ask(sam, "home")
	tick(1.5)
	-- Zipping round the island.
	s.pad = 500
	put(sam, homeOf(sam).frame * Vector3.new(0, 0, 90))
	tick(0.5)
	local money = s.money
	put(sam, homeOf(sam).frame * Plot.Pad)
	tick(0.5)
	check("jumping across the island to the pad doesn't pay at once", s.money == money and (Guard.notes(sam).island or 0) >= 1)
	tick(2.5)
	check("...but it's only a moment", s.money > money)
	-- The other end takes the save over.
	local k = homeOf(sam).k
	local profile = Load.profiles["904"]
	profile.live = false
	profile.OnSessionEnd:Fire()
	check("a save opened on another server: this one lets go of the base, and of them", kicked[904] ~= nil and homeOf(sam) == nil and Bases.peek().places[k] == nil)
	quit(sam)
end

---------------------------------------------------------------------------------------------------
-- 4. A save full of nonsense
---------------------------------------------------------------------------------------------------
do
	Load.saves["905"] = {
		money = 0 / 0, earned = -5, pad = 1 / 0, seen = "yesterday", won = -3, opened = 1.5, rides = 1 / 0, step = 77, spaces = 9000,
		pets = { { uid = 1, id = "pup", level = 900 }, { uid = 1, id = "dragon", level = 1 }, { uid = "x", id = "pup", level = 1 }, "pet", { uid = 7, id = "nothing", level = 1 }, { uid = 12, id = "fox", level = 0 / 0 } },
		nextPet = 2,
		hatching = { { nest = 1, rarity = "Common", opens = 0, of = 20 }, { nest = 1, rarity = "Mythic", opens = 0, of = 20 }, { nest = 9, rarity = "Rare", opens = 0, of = 1 }, { nest = 2.5, rarity = "Rare", opens = 0, of = 1 }, { nest = 3, rarity = "Epic", opens = 0 / 0, of = -4 } },
		queue = { "Rare", "Gold bar", "Common" },
		levels = { speed = 99, strength = -2, power = 0 / 0, grip = 3 },
		weapons = {}, weapon = "Pan", abilities = {}, slots = { "Dash" }, styles = {}, trail = "Royal", aura = 7,
		found = {}, settings = { music = 0 / 0, sounds = 40, calm = "yes" },
		presents = { day = 0 / 0, got = -3.5 },
	}
	local ann = join("Ann", 905)
	tick(1)
	local h = homeOf(ann)
	check("a spoiled save still opens", h ~= nil and #broke == 0, broke[1])
	local s = h.save
	local income = Economy.income(s.pets, s.spaces)
	check("...with every number a real one", s.money == s.money and s.money >= 0 and s.earned >= 0 and s.spaces == E.spaces + #E.spacePrices and s.levels.speed == 30 and s.levels.strength == 0 and s.levels.power == 0 and s.settings.music == 0.6 and s.settings.sounds == 1 and income == income)
	local ids, twice = {}, false
	for _, p in s.pets do
		twice = twice or ids[p.uid] == true
		ids[p.uid] = true
	end
	check("...one pet to a number, none that don't exist, and new ones start above them", not twice and #s.pets == 2 and s.nextPet == 13, #s.pets .. " " .. s.nextPet)
	check("...the count of their presents too", s.presents.day == s.presents.day and s.presents.got == 0)
	check("...one cocoon to a nest, and nothing worn or held that isn't theirs", #s.hatching <= E.nests and s.weapon == "Bat" and s.weapons.Bat and s.trail == "" and s.aura == "" and s.slots[1] == "")
	-- A house full of pets.
	for k = #s.pets + 1, E.petsMost do
		table.insert(s.pets, { uid = 1000 + k, id = "pup", level = 1 })
	end
	table.clear(s.hatching)
	table.insert(s.hatching, { nest = 1, rarity = "Rare", opens = 0, of = 1 })
	stand(ann, Plot.Nests[1] + Vector3.new(-5, 0, 0))
	tick(2)
	ask(ann, "open", 1)
	tick(0.3)
	check("a full collection: the cocoon waits rather than being lost", #s.pets == E.petsMost and #s.hatching >= 1)
	quit(ann)
end

---------------------------------------------------------------------------------------------------
-- 5. The owner's panel: somebody who isn't the owner, and an owner whose panel sends nonsense
---------------------------------------------------------------------------------------------------
do
	local acts = { "look", "party", "drop", "everyone", "say", "season", "code", "endCode", "power", "goTo", "bring", "freeze", "give", "kick", "ban", "unban" }
	local fields = { "what", "times", "minutes", "all", "rarity", "text", "id", "name", "money", "cocoon", "most", "days", "value" }
	local random = Load.Random.new(11)
	local vic, kim = join("Vic", 910), join("Kim", 911)
	tick(1)
	ask(vic, "orin", "snatched")
	ask(vic, "skip")
	ask(kim, "orin", "snatched")
	ask(kim, "skip")
	local values = { true, false, 0, 1, 2, 5, 7, -1, 1.5, 1e300, -1e300, 1 / 0, -1 / 0, 0 / 0, "", "money", "luck", "fly", "size", "run", "Legendary", "Winter", "winter", "HATCH", "ABC123", "__index", string.rep("x", 5000), "\255\254", {}, { 1 }, 910, 911, Vector3.new(0 / 0, 0, 0), Enum.Material.Neon }
	-- (Most of what's in each is what belongs there, or it would all be turned away at the door.)
	local right = {
		what = { "money", "luck", "fly", "size", "run", "jump", "hidden" }, times = { 1, 2, 3, 5 }, minutes = { 1, 15, 60 }, all = { true, false },
		rarity = { "Common", "Legendary", "Winter" }, text = { "Hello all" }, id = { 910, 911, "winter" }, name = { "ABC123", "PARTY", "HATCH" },
		money = { 1, 500, 1e9 }, cocoon = { "Rare" }, most = { 1, 100 }, days = { 1, 7, -1 }, value = { true, false, 1, 2, 4, 0.5 },
	}
	local function about(act)
		local a = { act = act }
		for _, f in fields do
			local dice = random:NextNumber()
			if dice < 0.8 then
				a[f] = right[f][random:NextInteger(1, #right[f])]
			elseif dice < 0.95 then
				a[f] = values[random:NextInteger(1, #values)]
			end
		end
		return a
	end
	-- Not the owner. (With the money and cocoons somebody would really ask for, as well.)
	kicked = {}
	tick(32) -- (until the season's gift and the day's present have come: those are theirs)
	local v, k = homeOf(vic).save, homeOf(kim).save
	v.pad, k.pad = 0, 0
	local mine, theirs, waiting = { v.money, #v.hatching, #v.pets }, { k.money, #k.hatching, #k.pets }, Load.module("src/server/Services/Party").waiting()
	for n = 1, 600 do
		ask(vic, "owner", about(acts[n % #acts + 1]))
		if n % 3 == 0 then
			tick(0.1)
		end
	end
	for _, a in { { act = "give", id = 910, money = 1e9 }, { act = "give", id = 910, rarity = "Legendary" }, { act = "everyone", rarity = "Legendary", all = true }, { act = "drop", rarity = "Legendary" }, { act = "party", what = "luck", times = 5, minutes = 60 }, { act = "kick", id = 911 }, { act = "power", what = "fly", value = true }, { act = "code", name = "FREE", money = 1e6 } } do
		ask(vic, "owner", a)
		tick(0.4)
	end
	local PartyNow = Load.module("src/shared/Party")
	check("someone else sending the owner's messages gets nothing", v.money == mine[1] and #v.hatching <= mine[2] and #v.pets == mine[3] and vic:GetAttribute("Fly") == nil)
	check("...does nothing to anyone", k.money == theirs[1] and #k.hatching <= theirs[2] and #k.pets == theirs[3] and next(kicked) == nil and Load.module("src/server/Services/Party").waiting() == waiting and (PartyNow.running("luck", Load.clock + 5000)) == 1)
	check("...and is noted", (Guard.notes(vic).owner or 0) > 100, Guard.notes(vic).owner)

	local boss = join("Boss", Config.Owner.userId)
	tick(2)
	local wrong, done = 0, {}
	for n = 1, 900 do
		Load.sent = {}
		ask(boss, "owner", about(acts[n % #acts + 1]))
		for _, e in Load.sent do
			local body = type(e.args) == "table" and e.args[1]
			if type(body) == "table" and body.kind == "owner" and body.ok then
				done[acts[n % #acts + 1]] = true
			end
			if type(body) == "table" and body.text == "Something went wrong." then
				wrong += 1
			end
		end
		tick(0.2)
	end
	local never = {}
	for _, act in acts do
		if not done[act] then
			table.insert(never, act)
		end
	end
	check("(the owner's own messages do get through)", #never <= 4, table.concat(never, " "))
	check("nonsense from the owner's own panel never breaks anything", wrong == 0 and #broke == 0, tostring(wrong) .. " " .. tostring(broke[1]))
	local bad = nil
	for _, p in { vic, kim, boss } do
		local h = homeOf(p)
		if h then
			for name, x in { money = h.save.money, earned = h.save.earned, pad = h.save.pad } do
				if type(x) ~= "number" or x ~= x or x < 0 or x > E.moneyMost then
					bad = p.Name .. " " .. name .. " " .. tostring(x)
				end
			end
		end
	end
	check("...or spoils a save", bad == nil, bad)
	for _, p in { boss, vic, kim } do
		if table.find(Load.players, p) then
			quit(p)
		end
	end
end

check("nothing broke along the way", #broke == 0, broke[1])
Load.done()
