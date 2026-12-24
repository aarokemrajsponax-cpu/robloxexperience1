-- The fight's rules, the room, path-finding and whole simulated rounds.
local Load = require("./load")
local check = Load.check
local Vector3 = Load.Vector3
local Config = Load.module("src/shared/Config")
local Stats = Load.module("src/shared/Stats")
local Contest = Load.module("src/shared/Contest")
local Room = Load.module("src/shared/Room")
local Nav = Load.module("src/shared/Nav")
local Motion = Load.module("src/server/Motion")
local Arena = require("./arena")
local C = Config.Contest

---------------------------------------------------------------------------------------------------
-- 1. Training
---------------------------------------------------------------------------------------------------
do
	local new, half, top = Stats.of(Stats.level(0)), Stats.of(Stats.level(5)), Stats.of(Stats.level(10))
	local want = { { new, new, 5 }, { new, half, 6 }, { new, top, 7 }, { half, new, 5 }, { half, half, 5 }, { half, top, 6 }, { top, new, 4 }, { top, half, 5 }, { top, top, 5 } }
	local ok = true
	for _, w in want do
		ok = ok and Stats.hitsToBreak(w[1], w[2]) == w[3]
	end
	check("hits to knock an object loose are the blueprint's table, for every pairing", ok)
	check("empty hands always beat full hands: the fastest holder is slower than a new player", top.run * top.carry < new.run - 2, top.run * top.carry)
	check("training past the top level does nothing", Stats.of(Stats.level(99)).hit == top.hit)
end

---------------------------------------------------------------------------------------------------
-- 2. Holding, losing and winning
---------------------------------------------------------------------------------------------------
local function fight(ids, objects)
	local near = {}
	local c = Contest.new(function(who, object)
		return near[who .. object] ~= false
	end)
	for _, id in ids do
		c:addFighter(id, Stats.of(Stats.level(0)))
	end
	for id = 1, objects do
		c:addObject(id)
	end
	c.open = true
	local function take(who, object, now)
		c:grab(who, object, now)
		c:step(now + 0.61, 0.1)
		return c.objects[object].holder == who
	end
	return c, take, near
end
do
	local c, take = fight({ "a", "b", "c" }, 2)
	c.open = false
	check("before the fight opens, nobody can grab", c:grab("a", 1, 0) == false)
	c.open = true
	c:grab("a", 1, 0)
	c:step(0.5, 0.1)
	check("picking something up takes the grab time", c.objects[1].state == "untouched")
	c:step(0.6, 0.1)
	check("...and then it's theirs", c.objects[1].state == "held" and c.objects[1].holder == "a" and c.fighters.a.holding == 1)
	check("one at a time: a second object is refused with full hands", select(2, c:grab("a", 2, 1)) == "Hands full")
	check("someone else's object can't be grabbed out of their hands", select(2, c:grab("b", 1, 1)) == "Someone has it")
	check("a holder can't hit", c:hit("a", "b", 1) == "wait")
	check("a hit in the first moments after a grab doesn't count", c:hit("b", "a", 1) == "safe" and c.objects[1].grip == 100)
	check("hits have a cooldown", c:hit("b", "a", 1.5) == "wait")
	local t = 2.2
	for _ = 1, 4 do
		c:hit("b", "a", t)
		t += 0.7
	end
	check("four hits aren't enough, new player against new player", c.objects[1].state == "held" and math.abs(c.objects[1].grip - 20) < 1e-6)
	check("the fifth knocks it loose", c:hit("b", "a", t) == "loose" and c.objects[1].state == "loose" and c.fighters.a.holding == nil)
	check("knocked loose, it's still its last holder's to win", c:winnerOf(1) == "a")
	check("they can't snatch it straight back", select(2, c:grab("a", 1, t + 0.5)) == "You just lost it")
	check("...but anyone else can", take("b", 1, t + 0.5) and c:winnerOf(1) == "b")
	check("...and after two seconds so can they (once it's loose)", (function()
		c:drop("b", t + 3)
		return take("a", 1, t + 3.1)
	end)())
end
do
	local c, take = fight({ "a", "b" }, 1)
	take("a", 1, 0)
	c:hit("b", "a", 3)
	c:hit("b", "a", 3.7)
	c:step(5, 0.1)
	check("grip doesn't come back straight after a hit", c.objects[1].grip == 60)
	for k = 1, 10 do
		c:step(6.7 + k / 10, 0.1)
	end
	check("escape for three seconds and it does", math.abs(c.objects[1].grip - 80) < 2.1, c.objects[1].grip)
	for k = 1, 40 do
		c:step(7.7 + k / 20, 0.05)
	end
	check("...up to full, no further", c.objects[1].grip == 100)
	check("a shove needs an object in hand", c:shove("b", 9) == false and c:shove("a", 9) == true)
	check("...and has a cooldown", c:shove("a", 14.9) == false and c:shove("a", 15) == true)
	-- Holding on tightens it.
	c:step(10.7, 0.1)
	check("ten seconds of holding on: 15% more grip", math.abs(c.objects[1].maxGrip - 115) < 1e-6 and math.abs(c.objects[1].grip - 115) < 1e-6)
	c:step(30.7, 0.1)
	c:step(80, 0.1)
	check("...up to 45% more, and no further", math.abs(c.objects[1].maxGrip - 145) < 1e-6)
	c:drop("a", 81)
	take("b", 1, 81)
	check("...and it starts again with a new holder", c.objects[1].maxGrip == 100)
end
do
	local c, take = fight({ "a", "b", "c" }, 3)
	take("a", 1, 0)
	c:drop("a", 1)
	check("put down on purpose: no claim to it", c:winnerOf(1) == nil)
	take("a", 2, 2)
	local t = 5
	for _ = 1, 5 do
		c:hit("b", "a", t)
		t += 0.7
	end
	check("(knocked loose, a's claim stands)", c:winnerOf(2) == "a")
	take("a", 3, t)
	check("picking up another gives up the claim on the first: nobody wins two", c:winnerOf(2) == nil and c:winnerOf(3) == "a")
	take("b", 1, t + 1)
	c:removeFighter("a", t + 2)
	check("someone leaves while holding: it falls loose, with nobody's claim on it", c.objects[3].state == "loose" and c:winnerOf(3) == nil)
	local won = c:finish()
	check("at zero, each object goes to its last valid holder, and untouched ones to nobody", won[1] == "b" and won[2] == nil and won[3] == nil)
	check("...and nothing changes hands after that", c:grab("c", 2, t + 3) == false and c:hit("c", "b", t + 3) == "wait")
end
do
	local c, _, near = fight({ "a", "b" }, 1)
	c:grab("b", 1, 0.1)
	c:grab("a", 1, 0)
	c:step(1, 0.1)
	check("two reach for it: whoever started first gets it, and only them", c.objects[1].holder == "a" and c.fighters.b.holding == nil)
	c:drop("a", 2)
	c:grab("b", 1, 2)
	near["b1"] = false
	c:step(3, 0.1)
	check("walking away stops picking it up", c.objects[1].state == "loose")
	near["b1"] = nil
	c:grab("b", 1, 4)
	c:hit("a", "b", 4.2)
	c:step(5, 0.1)
	check("so does being hit", c.objects[1].state == "loose")
end

---------------------------------------------------------------------------------------------------
-- 3. The room
---------------------------------------------------------------------------------------------------
do
	local clear, reach, apart, worst = true, true, true, 0
	for i, a in Room.Arrivals do
		local h, shut = Room.ground(a.X, a.Z)
		clear = clear and not shut and h == 0
		for _, s in Room.Spots do
			local sh, blocked = Room.ground(s.X, s.Z)
			clear = clear and not blocked and math.abs(sh - s.Y) < 0.01
			apart = apart and (a - s).Magnitude >= 24
			-- Walked, step by step, as a computer player would.
			local b = Arena.body("x", true, a)
			for _, p in Nav.path(a, s) do
				for _ = 1, 400 do
					if Vector3.new(p.X - b.at.X, 0, p.Z - b.at.Z).Magnitude < 1 then
						break
					end
					b.walk(p)
					b.step(0.05)
				end
			end
			reach = reach and (b.at - s).Magnitude < 2
			worst = math.max(worst, b.moved)
		end
		for j, o in Room.Arrivals do
			apart = apart and (i == j or (a - o).Magnitude >= 24)
		end
	end
	check("every arrival and every object spot is on clear floor", clear)
	check("no object starts near an arrival, and nobody arrives near anyone", apart)
	check("every object spot can be walked to from every arrival", reach)
	check("the furthest walk is under 15 seconds", worst / 16 < 15, worst / 16)
	check("eight arrivals for eight fighters, and spots to spare", #Room.Arrivals >= Config.Round.most and #Room.Spots >= 8)
	local safe = Nav.safe(40, 40)
	local _, inWall = Room.ground(safe.X, safe.Z)
	check("an object that ends up inside a wall goes to the nearest clear floor", not inWall and (safe - Vector3.new(40, 0, 40)).Magnitude < 10)
	check("walls hide people, low walls don't", not Room.sees(Vector3.new(40, 0, 30), Vector3.new(40, 0, 50)) and Room.sees(Vector3.new(26, 0, 18), Vector3.new(26, 0, 30)))
end

---------------------------------------------------------------------------------------------------
-- 4. Catching impossible movement
---------------------------------------------------------------------------------------------------
do
	local t = Motion.new()
	local ok = true
	for k = 1, 100 do
		ok = ok and Motion.sample(t, k / 10, Vector3.new(k * 1.76, 0, 0), 17.6)
	end
	check("a fully trained player at a run is never caught", ok)
	ok = true
	for k = 101, 160 do
		-- (Poor connection: nothing for half a second, then a jump to where they'd got to.)
		ok = ok and Motion.sample(t, k / 10, Vector3.new(math.floor(k / 5) * 5 * 1.76, 0, 0), 17.6)
	end
	check("...nor one on a stuttering connection", ok)
	Motion.pushed(t, 10)
	check("...nor one who's just been shoved", Motion.sample(t, 16.1, Vector3.new(160 * 1.76 + 12, 0, 0), 17.6))
	check("a teleport across the room is", not Motion.sample(t, 16.2, Vector3.new(160 * 1.76 - 90, 0, 0), 17.6) and t.shutUntil > 16.2)
	local fast, caught = Motion.new(), false
	for k = 1, 30 do
		caught = caught or not Motion.sample(fast, k / 10, Vector3.new(k * 4, 0, 0), 16)
	end
	check("so is running at 40 studs a second", caught)
end

---------------------------------------------------------------------------------------------------
-- 5. Whole rounds
---------------------------------------------------------------------------------------------------
do
	local wins, total, objects, stuck, twice, bad = 0, 0, 0, 0, 0, 0
	local hits = { 0, 0 }
	local N = 24
	for s = 1, N do
		local since = {}
		local won, match, bodies = Arena.round({
			seed = s,
			levels = { 0, 0, 0, 0, 0, 0 },
			watch = function(m)
				-- The rules hold at every moment.
				local holders = {}
				for id, o in m.contest.objects do
					if o.state == "held" then
						if holders[o.holder] or m.contest.fighters[o.holder].holding ~= id then
							bad += 1
						end
						holders[o.holder] = true
					end
				end
			end,
		})
		local _ = since
		local seen = {}
		for id in match.things do
			objects += 1
			if won[id] then
				total += 1
				twice += if seen[won[id]] then 1 else 0
				seen[won[id]] = true
				wins += if won[id] == "f1" then 1 else 0
			end
		end
		for k, b in bodies do
			stuck += b.stuck
			hits[if k == 1 then 1 else 2] += match.report.hitsOn[b.id]
		end
	end
	check("six fighters, four objects, every round", objects == N * 4)
	check("at every moment, one holder an object and one object a holder", bad == 0, bad)
	check("nobody ever wins two in a round", twice == 0)
	check("objects nearly always end up with someone", total / objects > 0.93, total / objects)
	check("a fighter wins about two rounds in three", wins / N > 0.4 and wins / N < 0.9, wins / N)
	check("no one fighter is picked on: hits are shared out", hits[1] / N < hits[2] / 5 / N * 1.6, hits[1] / N .. " against " .. hits[2] / 5 / N)
	check("computer players don't get stuck", stuck / N < 3, stuck / N)

	-- The big one: standing about until the last seconds has to be a bad idea.
	local waiter, others = 0, 0
	for s = 101, 100 + N do
		local won = Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0 }, waits = 15 })
		for _, who in won do
			if who == "f1" then
				waiter += 1
			else
				others += 0.2
			end
		end
	end
	check("waiting for the last 15 seconds loses to playing the whole round", waiter < others * 0.85, waiter / N .. " against " .. others / N)
end

Load.done()
