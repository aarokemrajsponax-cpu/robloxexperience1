-- The big button: what fills the meter, what a stomp does and to whom, who gets the first go at what falls, how many
-- giants there can be, and everything that can go wrong half way through. And the ring that closes at the end.
local Load = require("./load")
local Arena = require("./arena")
local Vector3 = Load.Vector3
local Closing = Load.module("src/shared/Closing")
local Config = Load.module("src/shared/Config")
local Match = Load.module("src/server/Match")
local Nav = Load.module("src/shared/Nav")
local Pets = Load.module("src/shared/Pets")
local Room = Load.module("src/shared/Room")
local Stats = Load.module("src/shared/Stats")
local U, K, DT = Config.Unleash, Config.Closing, 0.1
local passed, failed = 0, 0
local function check(name, ok, got)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name .. (if got ~= nil then "  (" .. tostring(got) .. ")" else ""))
	end
end

-- A field with nobody thinking in it: three people (or more), stood where they're put.
local function field(n, bots)
	Room.use("Garden")
	local f = { now = 100, left = 80, events = {}, bodies = {} }
	f.match = Match.new(Load.Random.new(5), function(e)
		table.insert(f.events, e)
	end)
	for k = 1, n do
		local bot = bots ~= nil and k > n - bots
		local b = Arena.body("f" .. k, bot, Vector3.new(-60 + k * 6, 0, 60))
		f.bodies[k] = b
		f.match:addFighter(b, Stats.level(0), k)
	end
	for id = 1, 3 do
		f.match:addThing({ id = id, rarity = "Common", at = Vector3.new(-40, 0, 50 + id * 4) })
	end
	f.match:open()
	f.contest = f.match.contest
	function f.step(seconds)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			f.now += DT
			f.left -= DT
			for _, b in f.bodies do
				b.step(DT)
			end
			f.match:step(f.now, DT, f.left)
		end
	end
	function f.count(kind, who)
		local c = 0
		for _, e in f.events do
			c += if e.kind == kind and (who == nil or e.who == who) then 1 else 0
		end
		return c
	end
	-- (Straight into somebody's hands, and long enough ago for it to be knocked out of them.)
	function f.hand(k, object)
		f.match.things[object].at = f.bodies[k].at
		f.contest:grab("f" .. k, object, f.now)
		f.step(2.5)
	end
	function f.fill(k)
		f.contest:fill("f" .. k, 100, f.now)
	end
	return f
end
local function charge(f, k)
	return f.contest.fighters["f" .. k].charge
end

-- What fills it.
do
	local f = field(3)
	check("nobody starts with any of it", charge(f, 1) == 0)
	f.hand(1, 1)
	local had = charge(f, 1)
	check("picking one up fills it, and holding on goes on filling it", had >= U.grab and had < U.grab + 5, had)
	f.step(4)
	check("...so much a second", math.abs(charge(f, 1) - had - 4 * U.hold) < 0.2, charge(f, 1) - had)
	f.bodies[2].at, f.bodies[2].look = f.bodies[1].at + Vector3.new(3, 0, 0), Vector3.new(-1, 0, 0)
	local mine = charge(f, 1)
	local hits = 0
	while f.contest.fighters.f1.holding and hits < 20 do
		f.match:press("f2", "action", f.now)
		hits += 1
		f.step(1)
	end
	check("being robbed fills it a lot, and so do hits", charge(f, 1) >= mine + U.robbed and charge(f, 2) >= hits * U.hit - 1, charge(f, 1) - mine)
	f.bodies[3].at = f.match.things[1].at
	f.contest:grab("f3", 1, f.now)
	f.step(1)
	check("...somebody else's cocoon is worth more than one off the floor", charge(f, 3) >= U.grab + U.steal, charge(f, 3))
	local before = charge(f, 1)
	f.contest:harm("f2", "f1", 200, 0, f.now)
	check("...and so does being knocked out", f.contest.fighters.f1.outUntil ~= nil and charge(f, 1) == math.min(100, before + U.downed), charge(f, 1) - before)
	f.fill(2)
	f.fill(2)
	f.step(0.1)
	check("full is full, and it's only said once", charge(f, 2) == 100 and f.count("charged", "f2") == 1)
	f.contest:finish()
	f.contest.fighters.f3.charge = 0
	f.contest:fill("f3", 50, f.now)
	check("nothing fills it once the time's up", charge(f, 3) == 0)
end

-- Pressing it: only when it's full, and only once.
do
	local f = field(3)
	f.match:press("f1", "unleash", f.now)
	f.contest.fighters.f1.charge = 99.9
	f.match:press("f1", "unleash", f.now)
	check("a press before it's full does nothing, whoever's asking", f.count("unleash") == 0 and next(f.match.giants) == nil)
	f.fill(1)
	for _ = 1, 30 do
		f.match:press("f1", "unleash", f.now)
	end
	check("full: out it comes, and thirty presses are one", f.count("unleash") == 1 and charge(f, 1) == 0 and f.contest:has("f1", "Unleashed", f.now))
	check("...told with whose it is, and which pet (lent, if they've none)", f.events[#f.events].power == U.lent and f.events[#f.events].name == "f1" and Pets.byId[U.lent].rarity == "Common")
	f.contest:harm("f2", "f1", 60, 60, f.now)
	check("...nothing touches them till it has stomped", f.contest.fighters.f1.health == 100)
	f.step(3)
	f.contest:fill("f1", 100, f.now)
	check("...it doesn't pay for the next one while it's out", charge(f, 1) == 0)
	check("...they're quicker", f.contest:pace("f1", f.now) > f.contest:pace("f2", f.now) * 1.15)
	f.step(U.rise + U.time - 2.8)
	check("...and then it goes, and they're as they were", next(f.match.giants) == nil and f.contest:pace("f1", f.now) == f.contest:pace("f2", f.now))
end

-- The stomp.
do
	local f = field(5)
	f.hand(2, 1)
	f.hand(3, 2)
	local b = f.bodies
	b[1].at, b[2].at, b[3].at = Vector3.new(-50, 0, 60), Vector3.new(-40, 0, 60), Vector3.new(-50, 0, 48)
	b[4].at, b[5].at = Vector3.new(-50, 0, 60 - U.reach - 4), Vector3.new(-62, 0, 60)
	f.contest.fighters.f3.bubbleUntil = f.now + 9
	f.contest:give("f5", "Shield", f.now + 9)
	f.contest.fighters.f5.soaks = 2
	f.fill(1)
	f.match:press("f1", "unleash", f.now)
	f.step(U.rise - 0.2)
	check("stomp: not before it lands", f.contest.fighters.f2.holding == 1 and f.count("stomp") == 0)
	f.step(0.4)
	check("...then whatever they had flies out of their hands, however new it is", f.contest.fighters.f2.holding == nil and f.count("loose") >= 1)
	check("...and they go flying", (b[2].flights or 0) == 1)
	check("...a bubble keeps you safe, and so does a shield", f.contest.fighters.f3.holding == 2 and not b[3].flights and not b[5].flights and f.contest.fighters.f5.soaks == 1)
	check("...it reaches as far as it says, and no further", f.contest.fighters.f4.health == 100 and not b[4].flights)
	local at = f.match.things[1].at
	check("...what they dropped lies half way between them", math.abs(at.X + 45) < 2 and math.abs(at.Z - 60) < 2, at)
	b[4].at = at
	f.contest:grab("f4", 1, f.now)
	check("...and nobody else can have it yet", f.contest.fighters.f4.pending == nil and f.match:nearest("f4", f.now) ~= 1)
	f.match:press("f1", "grab", f.now, 1)
	check("...but whoever's giant it is can", f.contest.fighters.f1.pending ~= nil)
	f.contest.fighters.f1.pending = nil
	b[1].at = Vector3.new(60, 0, 60)
	f.step(U.first)
	b[4].at = at
	f.contest:grab("f4", 1, f.now)
	check("...for a moment: after that it's anybody's", f.contest.fighters.f4.pending ~= nil)
end

-- The paw: marked first, and it can be run out of.
do
	local f = field(3)
	f.hand(2, 1)
	f.bodies[1].at, f.bodies[2].at, f.bodies[3].at = Vector3.new(-60, 0, 60), Vector3.new(-34, 0, 60), Vector3.new(60, 0, -60)
	f.fill(1)
	f.match:press("f1", "unleash", f.now)
	local function till(kind)
		for _ = 1, 40 do
			if f.count(kind) > 0 then
				return true
			end
			f.step(DT)
		end
		return false
	end
	check("a paw goes for whoever has a cocoon", till("swipe") and f.events[#f.events].target == "f2")
	local health = f.contest.fighters.f2.health
	f.step(U.swipeWarn - 0.2)
	check("...marked before it lands", f.count("swat") == 0 and f.contest.fighters.f2.health == health)
	f.bodies[2].at += Vector3.new(U.swipeReach + 1, 0, 0)
	f.step(0.3)
	check("...and it isn't there for somebody who has run", f.count("swat") == 1 and f.contest.fighters.f2.health == health)
	check("...in the time there is", U.swipeReach < 16 * 0.72 * U.swipeWarn + 1.2)
	f.bodies[2].at = Vector3.new(-40, 0, 60)
	f.step(U.swipeEvery + U.swipeWarn)
	check("...but it is for somebody who hasn't", f.contest.fighters.f2.health < health)
end

-- Guarding: with one in their hands, it's for whoever comes near.
do
	local f = field(3)
	f.hand(1, 1)
	f.hand(2, 2)
	f.bodies[1].at, f.bodies[2].at, f.bodies[3].at = Vector3.new(-60, 0, 60), Vector3.new(-36, 0, 60), Vector3.new(-60, 0, 72)
	f.contest.fighters.f3.bubbleUntil = f.now + 1.1 -- (still here after the stomp)
	f.fill(1)
	f.match:press("f1", "unleash", f.now)
	f.step(1.2)
	f.bodies[3].at = Vector3.new(-60, 0, 68)
	f.events = {}
	f.step(1.6)
	local target = nil
	for _, e in f.events do
		target = target or (if e.kind == "swipe" then e.target else nil)
	end
	check("holding one themselves, it guards them", target == "f3", target)
	check("...and what the owner has stays in their hands", f.contest.fighters.f1.holding == 1)
end

-- How many at once.
do
	local f = field(5, 1)
	f.match.brains.f5 = nil -- (nobody's thinking for it)
	for k = 1, 4 do
		f.bodies[k].at = Vector3.new(-80 + k * 32, 0, 80 - (k % 2) * 160)
		f.fill(k)
	end
	f.contest:fill("f5", 100, f.now)
	f.match:press("f1", "unleash", f.now)
	f.match:press("f5", "unleash", f.now)
	f.step(0.2)
	check("two at once is the most there are", f.contest:giants(f.now) == 2)
	f.match:press("f2", "unleash", f.now)
	f.step(0.1)
	check("...nobody waits for a computer player's: theirs goes home", f.contest:giants(f.now) == 2 and f.contest:has("f2", "Unleashed", f.now) and not f.contest:has("f5", "Unleashed", f.now) and f.match.giants.f5 == nil)
	f.match:press("f3", "unleash", f.now)
	check("...two people's: the third is kept, and their meter with it", f.contest:giants(f.now) == 2 and f.contest.fighters.f3.wants and charge(f, 3) == 100)
	f.step(U.rise + U.time + 0.1)
	check("...and comes out the moment there's room", f.contest:has("f3", "Unleashed", f.now))
	f.contest.fighters.f3.effects.Unleashed = -math.huge
end

-- Things that go wrong half way through.
do
	local f = field(4)
	f.fill(1)
	f.match:press("f1", "unleash", f.now)
	f.step(0.3)
	f.match:removeFighter("f1", f.now)
	f.bodies[1].at = Vector3.new(80, 0, 80)
	f.step(2)
	check("whoever's giant it is goes home half way: so does it, and nothing stomps", next(f.match.giants) == nil and f.count("stomp") == 0, tostring(next(f.match.giants)) .. " " .. f.count("stomp"))
	f.fill(2)
	f.match:press("f2", "unleash", f.now)
	f.step(2)
	f.contest.fighters.f2.bubbleUntil = 0
	f.contest:harm("f3", "f2", 500, 0, f.now)
	f.step(0.1)
	check("knock out whoever's giant it is, and it's gone", f.contest.fighters.f2.outUntil ~= nil and next(f.match.giants) == nil)
	f.fill(2)
	f.match:press("f2", "unleash", f.now)
	check("knocked out, they can't", next(f.match.giants) == nil and f.contest.fighters.f2.charge >= 99 or not f.contest:has("f2", "Unleashed", f.now))
	f.fill(3)
	f.contest:give("f3", "Freeze", f.now + 2)
	f.match:step(f.now, 0, f.left)
	f.match:press("f3", "unleash", f.now)
	f.step(0.1)
	check("frozen solid: it breaks them out", f.contest:has("f3", "Unleashed", f.now) and not f.contest:has("f3", "Freeze", f.now) and not f.bodies[3].held)
	local won = f.match:finish()
	check("time's up with one out: it's put away, and nobody's faster for it", type(won) == "table" and next(f.match.giants) == nil and f.contest:giants(f.now) == 0)
	local events = #f.events
	f.contest:fill("f4", 100, f.now)
	f.match:press("f4", "unleash", f.now)
	check("...and there are no more of them", f.contest:giants(f.now) == 0 and #f.events == events)
end

-- The ring.
do
	check("no ring until the last stretch, and it never opens again by itself", Closing.radius(K.from + 0.1) == nil and Closing.radius(K.from) == K.wide and Closing.radius(K.by) == K.ring and Closing.radius(0) == K.ring)
	check("...about a third of the way across", math.abs(K.ring * 2 / Room.SIZE - 0.33) < 0.02)
	check("...and nobody has to run to keep ahead of it", (K.wide - K.ring) / (K.from - K.by) < 16 * 0.72 * 0.6)
	local f = field(3)
	f.left = K.from + 3
	f.hand(1, 1)
	f.bodies[1].at, f.bodies[2].at, f.bodies[3].at = Nav.safe(72, 40), Nav.safe(-70, 60), Vector3.new(0, 12, 0)
	f.match.things[2].at = Vector3.new(80, 0, -80)
	f.left = K.by
	f.contest.fighters.f1.charge = 50
	f.step(1.4)
	check("outside it: blown in, and your hold goes", f.bodies[1].at.Magnitude < 74 and f.contest.objects[1].grip < f.contest.objects[1].maxGrip - 15, f.contest.objects[1].grip)
	check("...a cocoon on the floor comes in with it", Closing.outside(f.match.things[2].at, f.left) < 0, f.match.things[2].at)
	f.step(6)
	check("...nobody's hurt by it, let alone knocked out", f.contest.fighters.f1.health == 100 and f.contest.fighters.f2.health == 100)
	check("...and by the end everybody's in", Closing.outside(f.bodies[1].at, f.left) < 1 and Closing.outside(f.bodies[2].at, f.left) < 1, f.bodies[1].at)
	local spot = f.match:quietest()
	check("whoever was knocked out comes back inside it", Closing.outside(spot, f.left) < 0, spot)
end

-- Whole battles, with everybody thinking for themselves.
do
	for seed = 1, 6 do
		Room.use(Room.ORDER[seed % 3 + 1])
		local out, most, early, outside, cocoons, began = {}, 0, 0, 0, 0, nil
		local runs = {}
		local fight = Config.Round.fightTime
		Arena.round({
			seed = seed, levels = table.create(7, 5),
			onEvent = function(e)
				if e.kind == "unleash" then
					table.insert(out, e)
				end
			end,
			watch = function(m, bodies, now)
				began = began or now
				local gone = now - began
				most = math.max(most, m.contest:giants(now))
				early += if gone < U.botsFrom - 1 and next(m.giants) then 1 else 0
				if fight - gone < 4 then
					for _, b in bodies do
						-- (Knocked out of it now and then, but never left there: the longest anybody's on their feet out in it.)
						runs[b.id] = if Closing.outside(b.at, fight - gone) > 6 and not m.contest.fighters[b.id].outUntil and not b.landAt then (runs[b.id] or 0) + 1 else 0
						outside = math.max(outside, runs[b.id])
					end
					for id in m.things do
						local flying = false
						for _, b in bodies do
							flying = flying or (b.id == m.contest.objects[id].holder and b.landAt ~= nil)
						end
						runs[id] = if Closing.outside(m:objectAt(id), fight - gone) > 6 and not flying then (runs[id] or 0) + 1 else 0
						cocoons = math.max(cocoons, runs[id])
					end
				end
			end,
		})
		check("battle " .. seed .. ": the computer players have giants, one at a time, and not at the start", #out >= 1 and most == 1 and early == 0, #out .. " " .. most .. " " .. early)
		check("battle " .. seed .. ": ...everybody's in the ring at the end, and so are the cocoons", outside < 10 and cocoons < 10, outside .. " " .. cocoons)
		for _, e in out do
			check("battle " .. seed .. ": ...with a pet that's their own", Pets.byId[string.split(e.power, ":")[1]] ~= nil, e.power)
		end
	end
	-- In somebody's first battle.
	for _, presses in { false, true } do
		local mine, theirs, firstTheirs, minePressed = 0, 0, nil, nil
		Room.use("Garden")
		local now_ = 0
		Arena.round({
			seed = 3, levels = table.create(6, 0), people = 1, first = 1, fresh = true, ease = 1, level = 0.2,
			onEvent = function(e)
				if e.kind == "unleash" and e.who == "f1" then
					mine += 1
					minePressed = minePressed or now_
				elseif e.kind == "unleash" then
					theirs += 1
					firstTheirs = firstTheirs or now_
				end
			end,
			watch = function(_, _, now)
				now_ = now
			end,
			drive = function(m, _, now, left)
				if presses and left < 60 and m.contest.fighters.f1.charge < 100 and mine == 0 then
					m.contest:fill("f1", 100, now)
					m:press("f1", "unleash", now)
				end
			end,
		})
		if presses then
			check("first battle: once they've had theirs, one of the others does it, once", mine == 1 and theirs == 1 and firstTheirs > minePressed + U.time, mine .. " " .. theirs)
		else
			check("first battle: nobody else does it before they have", theirs == 0, theirs)
		end
	end
end

-- What a screen has to draw for it: two of the grandest at once, inside the closing ring, on a phone.
do
	local Bodies, Effects = Load.module("src/server/Services/Bodies"), Load.module("src/client/Fx/Effects")
	local GiantView, ClosingView = Load.module("src/client/Views/GiantView"), Load.module("src/client/Views/ClosingView")
	local Workspace, CF = Load.dm:GetService("Workspace"), Load.CFrame
	Room.use("Garden")
	GiantView.few = true
	local two = {}
	for k = 1, 2 do
		two[k] = Bodies.bot("g" .. k, Config.Bots.cast[k].name, Workspace, nil, Config.Bots.cast[k]).model
		two[k]:PivotTo(CF.new(k * 20 - 30, 3, 50))
		two[k]:SetAttribute("Pet", if k == 1 then "dragon:Gold" else "lion:+Molten")
		two[k]:SetAttribute("Unleashed", 1000 + U.rise + U.time)
	end
	local function count(what)
		local n = 0
		for _, d in what:GetDescendants() do
			n += if d:IsA("BasePart") then 1 else 0
		end
		return n
	end
	local most, tall, swiped, from = 0, 0, false, os.clock()
	local frames = 0
	for t = 0, U.rise + U.time + 3, 1 / 30 do
		Load.clock += 1 / 30
		frames += 1
		GiantView.step(Load.clock, 1000 + t, 1 / 30, two, two[1], Vector3.new(-10, 9, 65))
		ClosingView.step(Load.clock, 1 / 30, if t < U.rise + U.time + 2 then 20 - t else nil, "Garden", Vector3.new(0, 3, 50), true)
		Effects.step(nil, 1 / 30)
		if t > 2 and not swiped then
			swiped = true
			GiantView.swipe(two[1], Vector3.new(0, 0, 40), U.swipeWarn)
		end
		local n = 0
		for _, name in { "Unleashed", "Closing" } do
			local found = Workspace:FindFirstChild(name)
			n += if found then count(found) else 0
		end
		most = math.max(most, n)
		for _, m in if Workspace:FindFirstChild("Unleashed") then Workspace.Unleashed:GetChildren() else {} do
			if m:IsA("Model") and m.Name == "Giant" then
				for _, p in m:GetDescendants() do
					tall = if p:IsA("BasePart") then math.max(tall, p.CFrame.Position.Y) else tall
				end
			end
		end
	end
	local each = (os.clock() - from) / frames
	check("two giants and the ring, on a phone: no more than 620 pieces", most <= 620, most)
	check("...as tall as a house", tall > 12, tall)
	local left = Workspace:FindFirstChild("Unleashed")
	check("...and none of it left behind", (left == nil or #left:GetChildren() == 0) and Workspace:FindFirstChild("Closing") == nil, left and #left:GetChildren())
	-- (Whoever it belonged to goes in the middle of it.)
	two[2]:SetAttribute("Unleashed", 2000 + U.rise + U.time)
	GiantView.step(Load.clock, 2000, 1 / 30, { two[2] }, nil, nil)
	two[2].Parent = nil
	for k = 1, 90 do
		Load.clock += 1 / 30
		GiantView.step(Load.clock, 2000 + k / 30, 1 / 30, {}, nil, nil)
	end
	check("...nor of one whose owner has left", #Workspace.Unleashed:GetChildren() == 0, #Workspace.Unleashed:GetChildren())
	two[1]:Destroy()
	print(string.format("a frame of two giants and the ring: %.2f ms here, %d pieces", each * 1000, most))
end

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then
	require("@lune/process").exit(1)
end
