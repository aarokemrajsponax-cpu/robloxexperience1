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
	local new, half, top = Stats.of(Stats.level(0)), Stats.of(Stats.level(Config.TopLevel / 4)), Stats.of(Stats.level(Config.TopLevel))
	local want = { { new, new, 5 }, { new, half, 6 }, { new, top, 7 }, { half, new, 5 }, { half, half, 5 }, { half, top, 6 }, { top, new, 4 }, { top, half, 5 }, { top, top, 5 } }
	local ok = true
	for _, w in want do
		ok = ok and Stats.hitsToBreak(w[1], w[2]) == w[3]
	end
	check("hits to knock a cocoon loose are the blueprint's table, for every pairing", ok)
	check("empty hands always beat full hands: the fastest holder is slower than a new player", top.run * top.carry < new.run - 2, top.run * top.carry)
	check("training past the top level does nothing", Stats.of(Stats.level(9999)).hit == top.hit)
	check("...and every level up to it does something, the first ones most", (function()
		for k = 1, Config.TopLevel do
			if Stats.of(Stats.level(k)).run <= Stats.of(Stats.level(k - 1)).run then
				return false
			end
		end
		return Stats.far(1) > 5 * (Stats.far(100) - Stats.far(99))
	end)())
end

-- A comeback: somebody who has lost and lost holds on tighter and knocks cocoons loose sooner. It hurts no more.
do
	local W = Config.Comeback
	local function blows(whose)
		local c = Contest.new(function()
			return true
		end)
		for _, id in { "a", "b" } do
			c:addFighter(id, Stats.of(Stats.level(0)), "Bat")
			c.fighters[id].comeback = whose[id]
		end
		c:addObject(1)
		c.open = true
		c:grab("a", 1, 0)
		c:step(0.7, 0.1)
		local n, now = 0, 3
		while c.objects[1].holder == "a" and n < 40 do
			c:hit("b", { "a" }, now)
			n += 1
			now += 1
		end
		return n, c.fighters.a.health
	end
	local plain, health = blows({})
	local held, hit = blows({ a = W.first }), blows({ b = W.first })
	check("somebody making a comeback is harder to take one off, and takes them sooner", held > plain and hit < plain and hit >= 2, plain .. " " .. held .. " " .. hit)
	check("...and with nothing lost it's as it always was", (blows({ a = 0, b = 0 })) == plain and health > 0)
	check("...it grows with every loss, and stops", W.from >= 2 and W.first > 0 and W.most > W.first)
end

---------------------------------------------------------------------------------------------------
-- 2. Holding, losing and winning
---------------------------------------------------------------------------------------------------
local function fight(ids, objects, weapon)
	local near = {}
	local c = Contest.new(function(who, object)
		return near[who .. object] ~= false
	end)
	for _, id in ids do
		c:addFighter(id, Stats.of(Stats.level(0)), weapon)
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
	-- One swing at one target: what it did to them ("wait" if it couldn't be swung yet).
	local function hit(who, target, now)
		local did = c:hit(who, { target }, now)
		return if did then did[target] else "wait"
	end
	return c, take, near, hit
end
do
	local c, take, _, hit = fight({ "a", "b", "c" }, 2)
	c.open = false
	check("before the fight opens, nobody can grab", c:grab("a", 1, 0) == false)
	c.open = true
	c:grab("a", 1, 0)
	c:step(0.5, 0.1)
	check("picking a cocoon up takes the grab time", c.objects[1].state == "untouched")
	c:step(0.6, 0.1)
	check("...and then it's theirs", c.objects[1].state == "held" and c.objects[1].holder == "a" and c.fighters.a.holding == 1)
	check("one at a time: a second cocoon is refused with full hands", select(2, c:grab("a", 2, 1)) == "Hands full")
	check("someone else's cocoon can't be grabbed out of their hands", select(2, c:grab("b", 1, 1)) == "Someone has it")
	check("a holder can't swing", hit("a", "b", 1) == "wait")
	check("a hit in the first moments after a grab hurts, but doesn't loosen the grip", hit("b", "a", 1) == "hurt" and c.objects[1].grip == 100 and c.fighters.a.health == 89)
	check("weapons have a cooldown", hit("b", "a", 1.5) == "wait")
	do
		local e, _, _, swing = fight({ "a", "b" }, 1)
		local n = 0
		for k = 0, 1000 do
			n += if swing("b", "a", k / 100) ~= "wait" then 1 else 0
			e.fighters.a.health = 100
		end
		check("a swing that arrives a touch early counts, but pressing early every time gains nothing", n <= 15 and n >= 14, n)
	end
	local t = 2.2
	for _ = 1, 4 do
		hit("b", "a", t)
		t += 0.7
	end
	check("four hits with a bat aren't enough, new player against new player", c.objects[1].state == "held" and math.abs(c.objects[1].grip - 20) < 1e-6)
	check("the fifth knocks it loose, and grip goes before health does", hit("b", "a", t) == "loose" and c.objects[1].state == "loose" and c.fighters.a.holding == nil and c.fighters.a.health > 30)
	check("knocked loose, it's still its last holder's to win", c:winnerOf(1) == "a")
	check("they can't snatch it straight back", select(2, c:grab("a", 1, t + 0.5)) == "You just lost it")
	check("...but anyone else can", take("b", 1, t + 0.5) and c:winnerOf(1) == "b")
	check("...and after two seconds so can they (once it's loose)", (function()
		c:drop("b", t + 3)
		return take("a", 1, t + 3.1)
	end)())
end
do
	local c, take, _, hit = fight({ "a", "b" }, 1)
	-- (How it comes back first, on its own: it tightens further down.)
	local rules = Config.Contest
	local every = rules.settleEvery
	rules.settleEvery = math.huge
	take("a", 1, 0)
	hit("b", "a", 3)
	hit("b", "a", 3.7)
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
	check("a shove needs a cocoon in hand", c:shove("b", 9) == false and c:shove("a", 9) == true)
	check("...and has a cooldown", c:shove("a", 14.8) == false and c:shove("a", 15) == true)
	-- Holding on tightens it.
	rules.settleEvery = every
	c:step(every + 0.7, 0.1)
	check("held on to for long enough: a quarter more grip", math.abs(c.objects[1].maxGrip - 125) < 1e-6 and math.abs(c.objects[1].grip - 125) < 1e-6)
	c:step(30.7, 0.1)
	c:step(80, 0.1)
	check("...up to so much, and no further", math.abs(c.objects[1].maxGrip - 100 * (1 + rules.settleMost)) < 1e-6, c.objects[1].maxGrip)
	c:drop("a", 81)
	take("b", 1, 81)
	check("...and it starts again with a new holder", c.objects[1].maxGrip == 100)
end
do
	local c, take, _, hit = fight({ "a", "b", "c" }, 3)
	take("a", 1, 0)
	c:drop("a", 1)
	check("put down on purpose: no claim to it", c:winnerOf(1) == nil)
	take("a", 2, 2)
	local t = 5
	for _ = 1, 5 do
		hit("b", "a", t)
		t += 0.7
	end
	check("(knocked loose, a's claim stands)", c:winnerOf(2) == "a")
	take("a", 3, t)
	check("picking up another gives up the claim on the first: nobody wins two", c:winnerOf(2) == nil and c:winnerOf(3) == "a")
	take("b", 1, t + 1)
	c:removeFighter("a", t + 2)
	check("someone leaves while holding: it falls loose, with nobody's claim on it", c.objects[3].state == "loose" and c:winnerOf(3) == nil)
	local won = c:finish()
	check("at zero, each cocoon goes to its last valid holder, and untouched ones to nobody", won[1] == "b" and won[2] == nil and won[3] == nil)
	check("...and nothing changes hands after that", c:grab("c", 2, t + 3) == false and hit("c", "b", t + 3) == "wait")
end
do
	local c, _, near, hit = fight({ "a", "b" }, 1)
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
	hit("a", "b", 4.2)
	c:step(5, 0.1)
	check("so does being hit", c.objects[1].state == "loose")
end

---------------------------------------------------------------------------------------------------
-- 3. Health, knock-outs, weapons, the boost and powers
---------------------------------------------------------------------------------------------------
do
	local c, _, _, hit = fight({ "a", "b", "c" }, 1)
	local t, swings, last = 10, 0, ""
	while last ~= "out" and swings < 30 do
		last = hit("b", "a", t)
		swings += 1
		t += 0.7
	end
	t -= 0.7
	check("ten hits with a bat knock out a new player, and not nine", swings == 10, swings)
	check("knocked out: no grabbing, swinging or being hit again", c:grab("a", 1, t + 0.1) == false and not c:canHit("a", t + 0.1) and hit("c", "a", t + 0.1) == "miss" and not c:boost("a", t + 0.1))
	c:step(t + 2.4, 0.1)
	check("...for two and a half seconds", c.fighters.a.outUntil ~= nil)
	c:step(t + 2.55, 0.1)
	check("...then back in with full health, and safe for a moment", c.fighters.a.outUntil == nil and c.fighters.a.health == 100 and hit("b", "a", t + 3) == "safe" and c.fighters.a.health == 100)
	hit("a", "b", t + 3.2)
	check("...unless they start swinging", hit("c", "a", t + 3.4) == "hurt")
end
do
	local c, take, _, hit = fight({ "a", "b" }, 2)
	hit("b", "a", 1)
	hit("b", "a", 1.7)
	for k = 1, 30 do
		c:step(1.7 + k / 10, 0.1)
	end
	check("health doesn't come back while a fight is on", c.fighters.a.health == 78)
	for k = 1, 30 do
		c:step(5.7 + k / 10, 0.1)
	end
	check("four quiet seconds and it does, up to full", c.fighters.a.health == 100)
	-- Out while holding.
	take("a", 1, 20)
	c.fighters.a.health = 5
	c:harm("b", "a", 11, 1, 25, "Bat")
	check("knocked out while holding: it falls, still theirs until someone takes it", c.fighters.a.outUntil ~= nil and c.objects[1].state == "loose" and c:winnerOf(1) == "a" and c.fighters.a.holding == nil)
	-- The boost.
	local walk = c:pace("b", 30)
	check("the boost makes you faster, for a moment", c:boost("b", 30) and c:pace("b", 32.9) > walk * 1.6 and c:pace("b", 33.1) == walk)
	check("...and then has to recharge", c:boost("b", 41.9) == false and c:boost("b", 42.1) == true)
	take("b", 2, 50)
	c.fighters.b.boostAt = -100
	c:boost("b", 60)
	check("a boosted holder is still slower than someone chasing them", c:pace("b", 61) < walk and c:pace("b", 61) > c:pace("b", 70), c:pace("b", 61))
end
do
	-- Every weapon, against the same new player.
	-- (The two that are sold for Robux are better, and only so much better.)
	local loosen, knock = {}, {}
	for _, name in { "Moon", "Storm" } do
		local w, n = Config.Weapons[name], Stats.of(Stats.level(0))
		local hold, down = (Stats.hitsToBreak(n, n, name) - 1) * w.cooldown, (math.ceil(100 / w.damage) - 1) * w.cooldown
		check(w.name .. ": still two seconds of hits to loosen a new grip, and four to knock someone out", w.premium == true and hold >= 2 and hold < 2.6 and down >= 4 and down < 6, hold .. " " .. down)
	end
	for name, w in Config.Weapons do
		if w.premium then
			continue
		end
		if (math.ceil(100 / w.damage) - 1) * w.cooldown < 6 then print(name, w.damage, w.cooldown) end
		local n = Stats.of(Stats.level(0))
		loosen[name] = (Stats.hitsToBreak(n, n, name) - 1) * w.cooldown
		knock[name] = (math.ceil(100 / w.damage) - 1) * w.cooldown
	end
	local least, most = math.huge, 0
	for _, s in loosen do
		least, most = math.min(least, s), math.max(most, s)
	end
	check("every weapon takes two and a quarter to four and a half seconds to loosen a new grip", least >= 2.24 and most <= 4.5, least .. " to " .. most)
	least, most = math.huge, 0
	for _, s in knock do
		least, most = math.min(least, s), math.max(most, s)
	end
	check("...and nearly five to twelve to knock someone out: nobody goes down at once", least >= 4.7 and most <= 12, least .. " to " .. most)
	local c = fight({ "a", "b", "c", "d", "e" }, 1, "Slap")
	local did = c:hit("a", { "b", "c", "d", "e" }, 5)
	check("the Mega Slap hits three at once, and no more", did.b == "hurt" and did.c == "hurt" and did.d == "hurt" and did.e == nil)
	c:give("b", "Shield", 20)
	c:give("a", "Mighty", 20)
	did = c:hit("a", { "b", "c" }, 10)
	check("a shield takes it all; Mighty hits half as hard again", did.b == "safe" and c.fighters.b.health == 83 and math.abs(c.fighters.c.health - (83 - 25.5)) < 1e-6)
end

---------------------------------------------------------------------------------------------------
-- 4. Abilities
---------------------------------------------------------------------------------------------------
do
	local A = Config.Abilities
	local Match = Load.module("src/server/Match")
	-- Two or more fighters stood where we like in the real match, with nobody driving them.
	local function stage(slots, spots, things)
		local events = {}
		local m = Match.new(Load.Random.new(5), function(e)
			table.insert(events, e)
		end)
		local bodies = {}
		for k, at in spots do
			local b = Arena.body("f" .. k, false, at)
			bodies[k] = b
			m:addFighter(b, Stats.level(0), k, "Bat", slots[k])
		end
		for k, at in things or {} do
			m:addThing({ id = k, rarity = "Common", at = at })
		end
		m:open()
		return m, bodies, events
	end
	local V = Vector3.new
	local home = Room.Arrivals[1]
	local inward = (-home).Unit
	local function at(far, side)
		local p = home + inward * far + V(-inward.Z, 0, inward.X) * (side or 0)
		return V(p.X, (Room.ground(p.X, p.Z)), p.Z)
	end

	local m, b, events = stage({ { "Dash", "Repel" } }, { at(4), at(9), at(40) })
	local c = m.contest
	b[1].look = inward
	m:press("f1", "ability1", 10)
	check("Dash: a leap forward, once", (b[1].at - at(4)).Magnitude > 8)
	local was = b[1].at
	m:press("f1", "ability1", 12)
	check("...and not again until it's ready", (b[1].at - was).Magnitude < 0.01 and c:readyAt("f1", 1) == 10 + A.Dash.cooldown)
	b[1].at = at(4)
	m:press("f1", "ability2", 13)
	check("Repel Burst: throws back and hurts whoever is near, and nobody far off", (b[2].at - at(9)).Magnitude > 5 and c.fighters.f2.health == 100 - A.Repel.damage and c.fighters.f3.health == 100 and (b[3].at - at(40)).Magnitude < 0.01)
	m:press("f2", "ability1", 14)
	m:press("f1", "ability3", 14)
	check("nobody can use an ability they didn't bring", c:readyAt("f2", 1) == math.huge)

	m, b, events = stage({ { "Shield", "Magnet" }, { "Wind", "Grip" } }, { at(4), at(9), at(60) }, { at(24), at(80) })
	c = m.contest
	m:press("f1", "ability1", 10)
	local first, second, third = c:harm("f2", "f1", 10, 10, 10.1), c:harm("f2", "f1", 10, 10, 10.2), c:harm("f2", "f1", 10, 10, 10.3)
	check("Bubble Shield soaks up two hits, then it's gone", first == "safe" and second == "safe" and third == "hurt" and c.fighters.f1.health == 90)
	m:press("f1", "ability2", 11)
	local pulled = (m:objectAt(1) - b[1].at).Magnitude
	m:step(11.7, 0.1, 60)
	check("Cocoon Magnet brings a free cocoon over and picks it up", pulled < 9 and c.objects[1].holder == "f1", pulled)
	m:press("f1", "drop", 12)
	m, b = stage({ { "Magnet" } }, { at(4) }, { at(80) })
	m:press("f1", "ability1", 10)
	check("...and isn't used up when there's nothing near enough", m.contest:readyAt("f1", 1) <= 10)

	m, b = stage({ { "Wind", "Grip" } }, { at(4), at(9) }, { at(5) })
	c = m.contest
	m:press("f1", "grab", 10)
	m:step(10.7, 0.1, 60)
	c:harm("f2", "f1", 60, 40, 13)
	m:press("f1", "ability1", 13.1)
	check("Second Wind: health back, and some grip", c.fighters.f1.health == 90 and math.abs(c.objects[1].grip - 85) < 0.01, c.objects[1].grip)
	m:press("f1", "ability2", 14)
	c:harm("f2", "f1", 0, 20, 14.1)
	check("Iron Grip: hits loosen it half as much, for a while", math.abs(c.objects[1].grip - 75) < 0.01)
	c:harm("f2", "f1", 0, 20, 14 + A.Grip.time + 0.1)
	check("...and then they don't", math.abs(c.objects[1].grip - 55) < 0.01)

	m, b = stage({ { "Decoy", "Helper" } }, { at(4), at(9) })
	c = m.contest
	b[1].look = inward
	m:press("f1", "ability1", 10)
	m:step(10.1, 0.1, 60)
	local d = m.decoys.f1
	local moved = d and (d.at - b[1].at).Magnitude or 0
	m:step(10.2, 0.1, 60)
	check("Decoy: a copy runs on without you", d ~= nil and moved > 1 and c:has("f1", "Decoy", 10.2))
	c:hit("f1", { "f2" }, 10.3)
	m:step(10.4, 0.1, 60)
	check("...and attacking gives you away", not c:has("f1", "Decoy", 10.4) and m.decoys.f1 == nil)
	local before = c.fighters.f2.health
	m:press("f1", "ability2", 11)
	for k = 1, 60 do
		m:step(11 + k * 0.1, 0.1, 60)
	end
	check("Helper Bot chases your rival and bonks them", c.fighters.f2.health < before and c.fighters.f1.health == 100, c.fighters.f2.health)
	for k = 61, 100 do
		m:step(11 + k * 0.1, 0.1, 60)
	end
	check("...then goes", m.helpers.f1 == nil)
	local ok = true
	for name, a in A do
		ok = ok and (a.price > 0) ~= (a.premium == true) and a.cooldown >= 12 and a.line ~= "" and #a.line <= (if a.premium then 70 else 44)
	end
	check("every ability has a price (or is sold for Robux), a wait of its own and a line saying what it does", ok)

	-- The five that came later.
	m, b, events = stage({ { "Hop", "Hook" }, { "Shield" } }, { at(4), at(24), at(60) }, { at(5) })
	c = m.contest
	b[1].look = inward
	m:press("f1", "ability1", 10)
	local up = b[1].flying()
	b[1].step(2)
	local free = (b[1].at - at(4)).Magnitude
	b[1].at = at(4)
	m:press("f1", "grab", 40)
	m:step(40.7, 0.1, 60)
	m:press("f1", "ability1", 41)
	b[1].step(2)
	local full = (b[1].at - at(4)).Magnitude
	check("Sky Hop: a huge jump ahead, and a shorter one with full hands", up and free > 26 and full > 12 and full < free - 6 and c.objects[1].holder == "f1", free .. " " .. full)
	b[1].at = at(4)
	local from = b[2].at
	m:press("f1", "ability2", 42)
	check("Grapple: pulls the rival in front right up to you", (b[2].at - at(4)).Magnitude < 7 and (from - at(4)).Magnitude > 15 and c.fighters.f2.health == 100 - A.Hook.damage)
	m:press("f2", "ability1", 63)
	b[2].at = at(24)
	m:press("f1", "ability2", 63.1)
	check("...a shield stops it", (b[2].at - at(24)).Magnitude < 0.01 and c.fighters.f2.health > 95)
	b[1].look = -inward
	m:press("f1", "ability2", 90)
	check("...and it isn't used up with nobody in front", c:readyAt("f1", 2) <= 90)

	m, b, events = stage({ { "Trap", "Swap" }, { "Dash" } }, { at(4), at(24), at(60) }, { at(25) })
	c = m.contest
	b[1].look = inward
	m:press("f1", "ability1", 10)
	m:step(10.1, 0.1, 60)
	check("Honey Trap: lies where it was put, and doesn't stick whoever put it", m.traps.f1 ~= nil and c:pace("f1", 10.2) > 0.9 and not c:has("f1", "Stuck", 10.2))
	b[1].at, b[2].at = at(12), at(5)
	m:step(11, 0.1, 60)
	check("...the first rival into it can hardly move, and then it's spent", c:has("f2", "Stuck", 11.1) and c:pace("f2", 11.1) < c:pace("f2", 30) * 0.3 and m.traps.f1 == nil)
	check("...but they can still fight, and it lets go", c:canHit("f2", 11.1) and not c:has("f2", "Stuck", 11 + A.Trap.stick + 0.1))
	b[1].at, b[2].at = at(4), at(24)
	m:press("f2", "grab", 20)
	m:step(20.7, 0.1, 60)
	m:press("f1", "ability2", 21)
	check("Switcheroo: the two of them change places, and each keeps what they hold", (b[1].at - at(24)).Magnitude < 1.5 and (b[2].at - at(4)).Magnitude < 1.5 and c.objects[1].holder == "f2")

	m, b, events = stage({ { "Comet" }, { "Dash" } }, { at(4), at(24), at(60) })
	c = m.contest
	b[1].look = inward
	m:press("f1", "ability1", 10)
	m:step(10.5, 0.1, 60)
	local early = c.fighters.f2.health
	m:step(10 + A.Comet.wait + 0.05, 0.1, 60)
	check("Comet Call: marks the ground first, then it lands", early == 100 and c.fighters.f2.health == 100 - A.Comet.damage and c.fighters.f3.health == 100 and #m.comets == 0)
	m:press("f1", "ability1", 50)
	b[2].at = at(24, 25)
	local before_ = c.fighters.f2.health
	m:step(50 + A.Comet.wait + 0.05, 0.1, 60)
	check("...and whoever moved off the mark in time is fine", c.fighters.f2.health >= before_)

	-- The hacker powers, and what stops them.
	m, b = stage({ { "Freeze", "Glitch" }, { "Shield", "Dash" }, { "Dash" } }, { at(4), at(9), at(60) }, { at(10) })
	c = m.contest
	m:press("f2", "grab", 9)
	m:step(9.7, 0.1, 60)
	m:press("f1", "ability1", 10)
	m:press("f2", "ability2", 10.1)
	check("Freeze: whoever's near is held where they are, and nobody far off", b[2].held == true and c:pace("f2", 10.1) == 0 and not b[3].held and not b[1].held and c:pace("f3", 10.1) > 0)
	check("...and can do nothing", c:readyAt("f2", 2) <= 10 and not c:canHit("f2", 10.1) and not c:boost("f2", 10.1) and (b[2].at - at(9)).Magnitude < 1.5)
	check("...but keeps what they were holding", c.objects[1].holder == "f2")
	c:harm("f1", "f2", 10, 5, 10.2)
	m:step(10.3, 0.1, 60)
	local cracked = b[2].held
	c:harm("f1", "f2", 10, 5, 10.4)
	m:step(10.5, 0.1, 60)
	check("two hits break the ice", cracked == true and b[2].held == false and c:pace("f2", 10.5) > 0 and c.fighters.f2.health == 80)
	c.fighters.f1.ready = {}
	c:hack("f1", "f2", "Freeze", 12)
	check("...and for eight seconds nobody can freeze them again", c:pace("f2", 12.1) > 0 and c:hack("f1", "f2", "Freeze", 10 + A.Freeze.time + A.Freeze.rest + 0.1) == true)
	m:step(21, 0.1, 60)
	local cold = b[2].held
	m:step(20.6 + A.Freeze.time + 0.1, 0.1, 60)
	check("it melts by itself", cold == true and b[2].held == false)
	m:press("f2", "ability1", 30)
	check("a shield stops a Freeze", c:hack("f1", "f2", "Freeze", 31) == false and c:pace("f2", 31) > 0)
	m:press("f1", "ability2", 31.5)
	check("a Glitch goes through it, and slows them", not c:has("f2", "Shield", 31.6) and c:pace("f2", 31.6) > 0 and c:pace("f2", 31.6) < c:pace("f2", 31.5 + A.Glitch.time + 0.1) and not c:boost("f2", 31.6) and b[2].held ~= true)
	c.fighters.f3.fresh = true
	check("nobody still learning can be frozen or glitched", c:hack("f1", "f3", "Freeze", 40) == false and c:hack("f1", "f3", "Glitch", 40) == false)
	c:hack("f1", "f2", "Freeze", 45)
	m:step(45.1, 0.1, 60)
	c:harm("f1", "f2", 200, 0, 45.2)
	m:step(45.3, 0.1, 60)
	check("knocked out in the ice: out, like anyone", c.fighters.f2.outUntil ~= nil)

	-- The bodyguard, with a helper beside it.
	m, b = stage({ { "Guard", "Helper" } }, { at(4), at(9) })
	c = m.contest
	m:press("f1", "ability1", 10)
	m:press("f1", "ability2", 10)
	local both = m.helpers["f1!"] ~= nil and m.helpers["f1!"].kind == "Guard" and m.helpers.f1 ~= nil
	m.helpers.f1 = nil
	local lowest = 100
	for k = 1, 280 do
		m:step(10 + k * 0.1, 0.1, 60)
		lowest = math.min(lowest, c.fighters.f2.health)
	end
	check("the Bodyguard fights beside you, with a Helper Bot too if you like, and never hits you", both and lowest < 70 and c.fighters.f1.health == 100, lowest)
	for k = 281, 310 do
		m:step(10 + k * 0.1, 0.1, 60)
	end
	check("...for thirty seconds", m.helpers["f1!"] == nil)
end

---------------------------------------------------------------------------------------------------
-- 5. The arenas
---------------------------------------------------------------------------------------------------
for _, map in Room.ORDER do
	Room.use(map)
	local plain = check
	local function check(what: string, ok: boolean, extra: any?)
		plain(map .. ": " .. what, ok, extra)
	end
	local clear, reach, apart, worst, stuck = true, true, true, 0, ""
	for i, a in Room.Arrivals do
		local h, shut = Room.ground(a.X, a.Z)
		clear = clear and not shut and h == 0
		for _, s in Room.Spots do
			local sh, blocked = Room.ground(s.X, s.Z)
			clear = clear and not blocked and math.abs(sh - s.Y) < 0.01
			apart = apart and (a - s).Magnitude >= 18
			-- Walked as a computer player would: a way found, launch pads taken when they're on it.
			local b = Arena.body("x", true, a)
			local path, k, time, padAt = Nav.path(a, s), 1, 0, -9
			while time < 40 and (b.at - s).Magnitude > 2 do
				local to = path[k]
				if to and Vector3.new(to.X - b.at.X, 0, to.Z - b.at.Z).Magnitude < 1.5 and k < #path then
					k += 1
				end
				b.walk(path[k])
				for _, pad in Room.Pads do
					if not b.flying() and time - padAt > 1.2 and Vector3.new(b.at.X - pad.at.X, 0, b.at.Z - pad.at.Z).Magnitude <= 4 and math.abs(b.at.Y - pad.at.Y) < 2.5 then
						padAt = time
						b.fling(b.at, pad.to)
					end
				end
				local was = b.flying()
				b.step(0.05)
				time += 0.05
				if was and not b.flying() then
					path, k = Nav.path(b.at, s), 1
				end
			end
			if (b.at - s).Magnitude >= 2.5 then
				reach = false
				stuck ..= string.format(" %d,%d->%d,%d", a.X, a.Z, s.X, s.Z)
			end
			worst = math.max(worst, time)
		end
		for j, o in Room.Arrivals do
			apart = apart and (i == j or (a - o).Magnitude >= 24)
		end
	end
	check("every arrival and every cocoon spot is on clear floor", clear)
	check("no cocoon starts near an arrival, and nobody arrives near anyone", apart)
	check("every cocoon spot can be reached from every arrival", reach, stuck)
	check("the furthest is under 18 seconds away", worst < 18, worst)
	check("eight arrivals for eight fighters, and spots to spare", #Room.Arrivals >= Config.Round.most and #Room.Spots >= 8)
	local wall = ({ Garden = Vector3.new(50, 0, 16), Observatory = Vector3.new(0, 0, 40), Oasis = Vector3.new(64, 0, -28) })[map]
	local safe = Nav.safe(wall.X, wall.Z)
	local _, inWall = Room.ground(safe.X, safe.Z)
	check("a cocoon that ends up inside a wall goes to the nearest clear floor", not inWall and (safe - wall).Magnitude < 14)
	check("the tall walls hide people, and the low ones don't", map ~= "Observatory" or (not Room.sees(Vector3.new(0, 0, 32), Vector3.new(0, 0, 46)) and Room.sees(Vector3.new(34, 0, 2), Vector3.new(44, 0, 2)) and not Room.sees(Vector3.new(-6, 4, 0), Vector3.new(6, 4, 0))))
	check("the hedge hides people, but not through the secret gap, and fences don't", map ~= "Garden" or not Room.sees(Vector3.new(40, 0, 16), Vector3.new(62, 0, 16)) and Room.sees(Vector3.new(40, 0, 0), Vector3.new(62, 0, 0)) and Room.sees(Vector3.new(16, 0, -64), Vector3.new(16, 0, -52)))
	check("a house hides whoever is behind it, and a crate doesn't", map ~= "Oasis" or not Room.sees(Vector3.new(54, 0, -28), Vector3.new(76, 0, -28)) and Room.sees(Vector3.new(78, 0, 4), Vector3.new(78, 0, 18)))
	local lands = true
	for _, pad in Room.Pads do
		local h, shut = Room.ground(pad.to.X, pad.to.Z)
		lands = lands and not shut and math.abs(h - pad.to.Y) < 0.01
	end
	check("every launch pad lands you on a deck", lands)
	-- (Flown, by the numbers: where a throw is after its time in the air.)
	local from, to = Room.Pads[1].at, Room.Pads[1].to
	local v = Room.fling(from, to, 1, 196.2)
	local at = from + v - Vector3.new(0, 196.2 / 2, 0)
	check("...exactly where it says", (at - to).Magnitude < 1e-3)
	local even = true
	for _, s in Room.Spots do
		even = even and select(1, Room.ground(-s.X, -s.Z)) == s.Y
	end
	for _, b in Room.Blocks do
		local h, shut = Room.ground(b.x, b.z)
		local h2, shut2 = Room.ground(-b.x, -b.z)
		even = even and h == h2 and shut == shut2
	end
	check("turned half way round it's the same arena: no arrival is better than another", even)
	local lines = true
	for _, list in { Room.Blocks :: any, Room.Ramps } do
		for _, b in list do
			for _, e in { b.x - b.w / 2, b.x + b.w / 2, b.z - b.d / 2, b.z + b.d / 2 } do
				if e % 4 ~= 0 then
					lines = false
					stuck ..= string.format(" %s %d,%d", b.look or "ramp", b.x, b.z)
				end
			end
		end
	end
	check("every edge is on the path-finding grid's lines", lines, stuck)
	local over = true
	for _, m in Room.Movers do
		for k = 0, 20 do
			local at = m.from:Lerp(m.to, k / 20)
			for _, o in { { 4.9, 4.9 }, { -4.9, 4.9 }, { 4.9, -4.9 }, { -4.9, -4.9 } } do
				over = over and (Room.ground(at.X + o[1], at.Z + o[2])) < at.Y - 1.4
			end
		end
	end
	check("the moving platforms touch nothing on their way", over)
	for _, p in Room.Portals do
		local out = p.at + p.look * 7
		local h, shut = Room.ground(out.X, out.Z)
		check("a portal lets you out onto clear floor", h == 0 and not shut)
	end
end
Room.use("Garden")

---------------------------------------------------------------------------------------------------
-- 6. Catching impossible movement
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
	-- A boost with Quick Feet on, that ends as they pick a cocoon up: the ground they covered before was honest.
	local swift, fine, x = Motion.new(), true, 0
	for k = 1, 80 do
		local run = if k <= 25 then 16 * Config.Boost.run * 1.2 else 16 * 0.8
		-- (Their own legs hear of it a fifth of a second late.)
		x += (if k <= 27 then 16 * Config.Boost.run * 1.2 else 16 * 0.8) / 10
		fine = Motion.sample(swift, k / 10, Vector3.new(x, 0, 0), run) and fine
	end
	check("a boost that ends as you grab a cocoon isn't cheating", fine)
	-- Riding a platform for half a minute explains the ground a platform covers, and nothing more.
	local rider, start = Motion.new(), 100
	ok = true
	for k = 1, 300 do
		Motion.pushed(rider, 2)
		ok = Motion.sample(rider, start + k / 10, Vector3.new(24 * math.sin(k / 16), 8, 0), 16) and ok
	end
	check("riding a platform is fine, for as long as they like", ok)
	check("...but isn't saved up for a leap across the arena", not Motion.sample(rider, start + 30.1, Vector3.new(-130, 0, 60), 16))
	-- Put across the room by a portal, with a device that takes a while to hear of it: until it does it
	-- goes on running where it was, and then it's suddenly there.
	local function sent(hears, stays)
		local slow, good, at, start = Motion.new(), true, 0, Load.clock
		for k = 1, 20 do
			at = k * 1.76
			good = Motion.sample(slow, start + k / 10, Vector3.new(at, 0, 0), 17.6) and good
		end
		Load.clock = start + 2
		Motion.placed(slow, Vector3.new(0, 0, 90), Vector3.new(at, 0, 0))
		for k = 1, 40 do
			local t = k / 10
			local here = if t < hears then Vector3.new(at + (if stays then 0 else t * 17.6), 0, 0) else Vector3.new(0, 0, 90 + (t - hears) * 17.6)
			good = Motion.sample(slow, start + 2 + t, here, 17.6) and good
			if t == 1 then
				check("...and can't grab anything from a place they've left (" .. hears .. ")", slow.shutUntil > start + 3 == (hears > 1))
			end
		end
		Load.clock = start + 6
		return good
	end
	check("a portal with a good connection is fine", sent(0.3))
	check("...and with a bad one, a second and a half behind", sent(1.5))
	check("staying where they were for good isn't their connection", not sent(99, true))
	-- (Anywhere but the old place or the new one is still running too fast.)
	local third = Motion.new()
	Motion.placed(third, Vector3.new(0, 0, 90), Vector3.new(0, 0, 0))
	check("nor is turning up somewhere else altogether", not Motion.sample(third, Load.clock + 0.7, Vector3.new(-90, 0, -60), 17.6))
end

---------------------------------------------------------------------------------------------------
-- 7. Whole rounds
---------------------------------------------------------------------------------------------------
do
	-- A person's swing, on a real connection.
	local Match = Load.module("src/server/Match")
	local reach = Config.Weapons.Bat.reach -- (all of it on a clear stretch of floor)
	local function pair(late)
		local events = {}
		local m = Match.new(Load.Random.new(5), function(e)
			table.insert(events, e)
		end)
		local a, b = Arena.body("a", false, Vector3.new(30, 0, 0)), Arena.body("b", false, Vector3.new(30, 0, -5))
		a.late = late and function()
			return late
		end
		for k, body in { a, b } do
			m:addFighter(body, Stats.level(0), k)
			m.contest.fighters[body.id].bubbleUntil = -1
		end
		m:addThing({ id = 1, rarity = "Common", at = Vector3.new(30, 0, 4) })
		m:open()
		return m, a, b, events
	end
	local function count(events, kind, why)
		local n = 0
		for _, e in events do
			n += if e.kind == kind and (not why or e.power == why) then 1 else 0
		end
		return n
	end
	local m, a, b, events = pair()
	m:step(100, 0.1, 80)
	m:press("a", "action", 100)
	b.at = Vector3.new(30, 0, -5)
	m:press("a", "action", 100.45)
	check("a swing that arrives a moment too soon isn't thrown away...", count(events, "hurt") == 1)
	for k = 1, 5 do
		b.at = Vector3.new(30, 0, -5)
		m:step(100.45 + k / 10, 0.1, 80)
	end
	check("...it's made as soon as it can be, once", count(events, "hurt") == 2 and m.contest.fighters.a.hitAt > 100.6, m.contest.fighters.a.hitAt)
	-- Somebody running straight away: in reach on the screen, just out of it by the time the press arrives.
	local function runaway(late, speed)
		local n, _, them, said = pair(late)
		for k = 0, 6 do
			them.at = Vector3.new(30, 0, -(reach + 0.6 + (k - 6) * speed / 10))
			n:step(100 + k / 10, 0.1, 80)
		end
		n:press("a", "action", 100.65)
		return count(said, "hurt") == 1
	end
	check("hitting somebody who's running away counts where you saw them", runaway(0.25, 16) and not runaway(nil, 16))
	check("...but nobody gets longer than four tenths of a second of that", not runaway(5, 1))
	-- A Storm Hammer throws people, but never carries a cocoon out of its own reach.
	local function thrown(holding)
		local n, _, them = pair()
		n.contest.fighters.a.weapon = "Storm"
		n:step(300, 0.1, 80)
		if holding then
			them.at = Vector3.new(30, 0, 3)
			n:press("b", "grab", 300)
			for k = 1, 10 do
				n:step(300 + k / 10, 0.1, 80)
			end
			them.at = Vector3.new(30, 0, -5)
		end
		n:press("a", "action", 302)
		return if holding and not n.contest.fighters.b.holding then 0 else -5 - them.at.Z
	end
	check("a big hit throws somebody empty-handed right back, and a holder only a step", thrown(false) > 8 and thrown(true) > 1 and thrown(true) < 4, thrown(false) .. " and " .. thrown(true))
	-- Picking up, and why it didn't work.
	m, a, b, events = pair()
	a.at = Vector3.new(30, 0, 0)
	m:step(200, 0.1, 80)
	m:press("a", "grab", 200)
	m.contest:harm("b", "a", 5, 5, 200.2, "Bat")
	m:press("a", "grab", 200.3)
	a.at = Vector3.new(30, 0, -30)
	for k = 1, 10 do
		m:step(200.3 + k / 10, 0.1, 80)
	end
	check("a pick-up says when it starts, how long it takes, and why it stopped", count(events, "reaching") == 2 and count(events, "fumbled", "hit") == 1 and count(events, "fumbled", "far") == 1, count(events, "reaching") .. " " .. count(events, "fumbled"))
end
do
	-- Taken out of somebody's hands, and with next to no time left.
	local Match = Load.module("src/server/Match")
	local function stage(count, things)
		local events = {}
		local m = Match.new(Load.Random.new(5), function(e)
			table.insert(events, e)
		end)
		local bodies = {}
		for k = 1, count do
			bodies[k] = Arena.body("f" .. k, false, Vector3.new(30, 0, (k - 1) * 3))
			m:addFighter(bodies[k], Stats.level(0), k)
			m.contest.fighters["f" .. k].bubbleUntil = -1
		end
		for k, rarity in things do
			m:addThing({ id = k, rarity = rarity, at = Vector3.new(31, 0, (k - 1) * 3) })
		end
		m:open()
		return m, events
	end
	-- (`who` has it; `by` shakes it loose and `thief` picks it up, done with `left` to go.)
	local function rob(m, object, who, by, thief, left)
		local now = 200 - left
		if m.contest.objects[object].holder ~= who then
			m:press(who, "grab", now - 5, object)
			m:step(now - 4, 0.1, left + 4)
		end
		m:step(now - 0.8, 0.1, left + 0.8)
		m.contest:harm(by, who, 0, 999, now - 0.7, "Bat")
		m:settle()
		m:press(thief, "grab", now - 0.65, object)
		m:step(now, 0.1, left)
	end
	local function said(events)
		local list = {}
		for _, e in events do
			if e.kind == "lastSteal" then
				table.insert(list, e)
			end
		end
		return list
	end
	local m, events = stage(3, { "Epic" })
	rob(m, 1, "f1", "f2", "f2", 20)
	check("a cocoon straight out of somebody's hands is counted...", m.report.did.f2.snatched == 1 and m.report.did.f1.snatched == 0)
	check("...but with twenty seconds left it isn't a last-second steal", #said(events) == 0 and m.contest.objects[1].holder == "f2")
	rob(m, 1, "f2", "f1", "f3", 0.4)
	local e = said(events)[1]
	check("with 0.4 left it is, whoever shook it loose: everyone's told who, from whom, and when", #said(events) == 1 and e.who == "f3" and e.from == "f2" and e.name == "f3" and e.fromName == "f2" and e.amount == 0.4 and e.power == "Epic", e and e.amount)
	m:step(200, 0.1, 0)
	m:finish()
	local late = m:lastSteals()
	check("...and still theirs at zero: it stuck", #late == 1 and late[1].who == "f3" and late[1].left == 0.4)
	-- Taken, and then lost again before zero: only the last one counts.
	m, events = stage(3, { "Epic" })
	rob(m, 1, "f1", "f2", "f2", 2.9)
	m.contest.objects[1].grabbedAt = -math.huge
	rob(m, 1, "f2", "f3", "f3", 0.5)
	m:step(200, 0.1, 0)
	m:finish()
	late = m:lastSteals()
	check("stolen twice at the end: both are called, only the second one stuck", #said(events) == 2 and #late == 1 and late[1].who == "f3")
	-- The thief is gone before zero.
	m = stage(2, { "Epic" })
	rob(m, 1, "f1", "f2", "f2", 0.6)
	m:removeFighter("f2", 199.8)
	m:step(200, 0.1, 0)
	local won = m:finish()
	check("a thief who leaves with it wins nothing, and stole nothing", won[1] == nil and #m:lastSteals() == 0)
	-- Whoever it was taken from is gone before zero.
	m = stage(2, { "Epic" })
	rob(m, 1, "f1", "f2", "f2", 0.6)
	m:removeFighter("f1", 199.8)
	m:step(200, 0.1, 0)
	won = m:finish()
	late = m:lastSteals()
	check("...and if whoever they robbed leaves, their name's still there to say", won[1] == "f2" and #late == 1 and late[1].fromName == "f1")
	-- Two in the same beat.
	m, events = stage(4, { "Common", "Epic" })
	m:press("f1", "grab", 190, 1)
	m:press("f2", "grab", 190, 2)
	m:step(191, 0.1, 9)
	for _, who in { "f1", "f2" } do
		m.contest:harm("f3", who, 0, 999, 199, "Bat")
	end
	m:settle()
	m:press("f3", "grab", 199.05, 1)
	m:press("f4", "grab", 199.05, 2)
	m:step(199.7, 0.1, 0.3)
	m:step(200, 0.1, 0)
	m:finish()
	late = m:lastSteals()
	check("two in the same beat: both count, and the finer cocoon is the one to talk about", #said(events) == 2 and #late == 2 and late[1].who == "f4" and late[1].object == 2 and late[2].who == "f3")
	-- Put down on purpose, or left lying: nobody was robbed.
	m, events = stage(2, { "Epic" })
	m:press("f1", "grab", 190, 1)
	m:step(191, 0.1, 9)
	m:press("f1", "drop", 199)
	m:press("f2", "grab", 199.05, 1)
	m:step(199.7, 0.1, 0.3)
	check("picking up what somebody put down is no steal", m.contest.objects[1].holder == "f2" and #said(events) == 0 and m.report.did.f2.snatched == 0)
	m, events = stage(2, { "Epic" })
	m:press("f1", "grab", 180, 1)
	m:step(181, 0.1, 19)
	m.contest:harm("f2", "f1", 0, 999, 183, "Bat")
	m:step(183.1, 0.1, 17)
	m:press("f2", "grab", 190, 1)
	m:step(190.7, 0.1, 9.3)
	check("...and one that has lain there a while wasn't in anybody's hands", m.contest.objects[1].holder == "f2" and m.report.did.f2.snatched == 0)
end
do
	local wins, total, objects, stuck, twice, bad = 0, 0, 0, 0, 0, 0
	local idle = 0 -- seconds computer players have stood on one spot, after the first four (but for the two whose way that is)
	local hits = { 0, 0 }
	local N = 24
	for s = 1, N do
		local since = {}
		local won, match, bodies = Arena.round({
			seed = s,
			levels = table.create(Config.Round.least, 0),
			watch = function(m, all)
				for _, body in all do
					local was = since[body.id]
					local brain = m.brains[body.id]
					local meant = brain.asleep or (brain.who.way == "high" and m.contest.fighters[body.id].holding)
					if not was or meant or (was.at - body.at).Magnitude > 1 then
						since[body.id] = { at = body.at, for_ = 0 }
					else
						was.for_ += 0.05
						idle += if was.for_ > 4 then 0.05 else 0
					end
				end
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
		local seen = {}
		for id in match.things do
			objects += 1
			if won[id] then
				total += 1
				twice += if seen[won[id]] then 1 else 0
				seen[won[id]] = true
				wins += if won[id] == "f2" then 1 else 0
			end
		end
		for k, b in bodies do
			stuck += b.stuck
			hits[if k == 2 then 1 else 2] += match.report.hitsOn[b.id]
		end
	end
	check("seven fighters, four cocoons, every round", objects == N * 4)
	check("at every moment, one holder a cocoon and one cocoon a holder", bad == 0, bad)
	check("nobody ever wins two in a round", twice == 0)
	check("cocoons nearly always end up with someone", total / objects > 0.93, total / objects)
	check("a fighter wins about two rounds in three", wins / N > 0.4 and wins / N < 0.9, wins / N)
	check("no one fighter is picked on: hits are shared out", hits[1] / N < hits[2] / 5 / N * 1.6, hits[1] / N .. " against " .. hits[2] / 5 / N)
	check("computer players don't get stuck", stuck / N < 3, stuck / N)
	check("...or stand about like statues", idle / N < 12, idle / N)

	-- The big one: standing about until the last seconds has to be a bad idea.
	local waiter, others = 0, 0
	local M = 100 -- (enough of them for luck to even out)
	for s = 101, 100 + M do
		local won = Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0 }, waits = 15 })
		for _, who in won do
			if who == "f1" then
				waiter += 1
			else
				others += 0.2
			end
		end
	end
	check("waiting for the last 15 seconds loses to playing the whole round", waiter < others * 0.85, waiter / M .. " against " .. others / M)
end

---------------------------------------------------------------------------------------------------
-- Computer players as good as whoever they meet
---------------------------------------------------------------------------------------------------
do
	local Skill = Load.module("src/shared/Skill")
	local S = Config.Skill
	local great = { won = 1, held = 60, swings = 10, hits = 9, took = 4, outs = 0, grabs = 2 }
	local poor = { won = 0, held = 4, swings = 20, hits = 6, took = 16, outs = 2, grabs = 1 }
	local a, b = Skill.score(great), Skill.score(poor)
	check("a round's read from what they did in it: a good one scores high, a bad one low", a and b and a > 0.85 and b < 0.25, tostring(a) .. " " .. tostring(b))
	check("...winning without having to swing is a good one too", Skill.score({ won = 1, held = 80, swings = 0, hits = 0, took = 0, outs = 0, grabs = 1 }) > 0.8)
	check("...and somebody who never touched a button isn't read at all", Skill.score({ won = 0, held = 0, swings = 0, hits = 0, took = 9, outs = 2, grabs = 0 }) == nil)
	check("after a good round they're a little better, after a bad one a little worse", Skill.after(0.5, a, 1) > 0.5 and Skill.after(0.5, b, 1) < 0.5 and Skill.after(0.5, a, 1) - 0.5 < 0.08)
	check("...rounds against friends hardly count, and with only friends not at all", Skill.after(0.5, a, 0) == 0.5 and Skill.after(0.5, a, 0.2) < Skill.after(0.5, a, 1))
	check("...and it never leaves 0 to 1, whatever happens", Skill.after(1, 1, 1) == 1 and Skill.after(0, 0, 1) == 0)
	check("...and somebody using what they paid Robux for gets to feel it before their rivals catch up", Skill.after(0.5, S.aim + S.paid, 1) > 0.5 and math.abs(Skill.after(0.5, S.aim + S.paid, 1, true) - 0.5) < 1e-9)
	local rungs, up = S.rungs, true
	for k, r in rungs do
		up = up and Skill.rung(r.from) == k and (k == 1 or (r.from > rungs[k - 1].from and r.pay > rungs[k - 1].pay))
	end
	check("tougher rivals always pay more", up and Skill.rung(0) == 1 and Skill.rung(1) == #rungs)
	-- The same middling person, against the easiest and the hardest there are.
	local Person = require("./person")
	local function play(level)
		local won, took = 0, 0
		for s = 1, 40 do
			local p = Person.new("f1", 0.6, s)
			Room.use(Room.ORDER[s % #Room.ORDER + 1])
			local wins, match = Arena.round({ seed = 400 + s, levels = { 0, 0, 0, 0, 0, 0 }, people = 1, drive = p.drive, level = level })
			for _, who in wins do
				won += if who == "f1" then 1 else 0
			end
			took += match.report.hitsOn.f1
		end
		return won, took
	end
	local easy, soft = play(0)
	local hard, sore = play(1)
	Room.use("Garden")
	-- (Even the easiest come for them and swing: it's in who wins that it shows.)
	check("the best computer players are a good deal harder to beat than the worst", easy >= hard * 1.6 and sore > soft * 1.2, easy .. " and " .. hard .. " of 40; hit " .. soft .. " and " .. sore)
end

---------------------------------------------------------------------------------------------------
-- What happens in the middle of a round
---------------------------------------------------------------------------------------------------
do
	local Match = Load.module("src/server/Match")
	local Surprise = Load.module("src/shared/Surprise")
	local Surprises = Load.module("src/server/Surprises")
	local function flat(v)
		return Vector3.new(v.X, 0, v.Z)
	end
	-- Where they go.
	local out, fast, steep, under, close = 0, 0, 0, 0, true
	for _, map in Room.ORDER do
		Room.use(map)
		for _, kind in Surprise.for_(map) do
			local about = Config.Surprises[kind]
			for seed = 1, if about.run then 12 else 0 do
				local was = nil
				for k = 0, about.time * 10 do
					local at = Surprise.at(kind, seed * 911, k / 10)
					out = math.max(out, math.abs(at.X), math.abs(at.Z))
					under = math.max(under, Room.ground(at.X, at.Z) - at.Y)
					if was then
						fast = math.max(fast, flat(at - was).Magnitude * 10 - about.run)
						steep = math.max(steep, math.abs(at.Y - was.Y) * 10)
					end
					was = at
				end
			end
		end
		close = close and #Surprise.for_(map) == 3
	end
	check("a moth or a whirlwind keeps inside the arena, over the ground, at one easy pace", out < 86 and under < 1.5 and fast < 0.2 and steep < 18, string.format("%.1f out, %.2f under, %.2f too fast, %.1f steep", out, under, fast, steep))
	check("each arena has the moth, the crown and some weather of its own", close and table.find(Surprise.for_("Oasis"), "Dust") ~= nil and table.find(Surprise.for_("Oasis"), "Petals") == nil)
	Room.use("Garden")
	check("the same number is the same way, wherever it's worked out", (Surprise.at("Moth", 77, 6) - Surprise.at("Moth", 77, 6)).Magnitude == 0 and (Surprise.at("Moth", 77, 6) - Surprise.at("Moth", 78, 6)).Magnitude > 1)

	local function stage(kind, count, things, seed)
		local events = {}
		local s = nil
		local m = Match.new(Load.Random.new(5), function(e)
			table.insert(events, e)
			if s then
				s:heard(e)
			end
		end)
		for k = 1, count do
			m:addFighter(Arena.body("f" .. k, false, Vector3.new(-40 + k * 6, 0, 60)), Stats.level(0), k)
			m.contest.fighters["f" .. k].bubbleUntil = -1
		end
		for k, rarity in things do
			m:addThing({ id = k, rarity = rarity, at = Vector3.new(-60, 0, -60 + k * 8) })
		end
		m:open()
		m:step(100, 0.1, 50)
		s = Surprises.new(kind, m, seed or 5, 104, Load.Random.new(3))
		return m, s, events
	end
	local function said(events, kind)
		local list = {}
		for _, e in events do
			if e.kind == kind then
				table.insert(list, e)
			end
		end
		return list
	end

	-- The moth.
	do
		local m, s, events = stage("Moth", 2, { "Common" })
		local about = Config.Surprises.Moth
		-- (`who` stands right in front of it, looking at it, and swings.)
		local function swat(who, now)
			local at = Surprise.at("Moth", 5, now - s.from)
			local body = m.bodies[who]
			body.at = at + Vector3.new(0, 0, 1)
			body.look = Vector3.new(0, 0, -1)
			m.bodies[if who == "f1" then "f2" else "f1"].at = Vector3.new(-80, 0, 80)
			s:step(now)
			m:press(who, "action", now)
		end
		s:step(102)
		check("nobody can hit the moth before it's there", m.prize == nil and (function()
			swat("f1", 104.1)
			return s.hits.f1 == nil
		end)())
		for k = 1, about.most + 3 do
			swat("f1", 104.5 + k * 0.75)
		end
		for k = 1, 2 do
			swat("f2", 114.6 + k * 0.75)
		end
		local hits = said(events, "mothHit")
		check("hits on it are counted, and everyone's told where", s.hits.f1 == about.most + 3 and s.hits.f2 == 2 and #hits == about.most + 5 and hits[1].at.Y > 1 and hits[1].amount == 1, #hits)
		check("...so many of them pay, and the rest don't", s.pay.f1 == about.most * about.coin and s.pay.f2 == 2 * about.coin and hits[about.most].power == "coin" and hits[about.most + 1].power == nil)
		check("...and the computer players can see it to go after", m.prize ~= nil)
		check("then it's gone: whoever hit it most gets the extra, once", s:step(120) == false and s:step(121) == false and #said(events, "mothOver") == 1 and said(events, "mothOver")[1].who == "f1" and s.pay.f1 == about.most * about.coin + about.best and m.prize == nil and m.swung == nil)
		local pay, told = s:finish({})
		check("...and the results can say so", pay.f1 == about.most * about.coin + about.best and told.kind == "Moth" and told.who == "f1" and told.n == about.most + 3)
		-- Hit it most, and gone home since.
		m, s, events = stage("Moth", 2, { "Common" })
		swat("f1", 106)
		m:removeFighter("f1", 107)
		s:step(108)
		s:step(125)
		check("whoever hit it most may have left: nothing breaks, and their name's still there", said(events, "mothOver")[1].name == "f1")
	end

	-- The crown.
	do
		local m, s, events = stage("Crown", 3, { "Common", "Epic", "Rare" })
		check("the crown goes on the finest cocoon in the arena", s.object == 2)
		local now = 104.5
		local function rob(thief, from)
			local there = m.things[2].at
			if from then
				m.contest:harm(thief, from, 0, 999, now, "Bat")
				m:settle()
				there = m.things[2].at
			end
			m.bodies[thief].at = there + Vector3.new(2, 0, 0)
			m.contest.objects[2].lockout[thief] = nil
			m:press(thief, "grab", now + 0.1, 2)
			m:step(now + 0.8, 0.1, 40)
			s:step(now + 0.8)
			now += 3
			m.contest.objects[2].grabbedAt = -math.huge
			for _, f in m.contest.fighters do
				f.outUntil, f.health = nil, 100
			end
		end
		s:step(now)
		rob("f1")
		check("picking it up off the ground is no theft", m.contest.objects[2].holder == "f1" and (s.pay.f1 or 0) == 0 and m.crowned == 2)
		rob("f2", "f1")
		rob("f1", "f2")
		rob("f2", "f1")
		local coin, best = Config.Surprises.Crown.coin, Config.Surprises.Crown.best
		check("taking it from somebody pays, once to each thief", s.pay.f1 == coin and s.pay.f2 == coin and #said(events, "crowned") == 3 and said(events, "crowned")[1].amount == coin and said(events, "crowned")[3].amount == 0, tostring(s.pay.f1) .. " " .. tostring(s.pay.f2))
		local pay, told = s:finish({ [2] = "f2", [1] = "f3" })
		check("...and whoever has it at the end gets the most", pay.f2 == coin + best and pay.f1 == coin and pay.f3 == nil and told.kind == "Crown" and told.who == "f2" and told.n == best)
		m, s = stage("Crown", 1, { "Epic" })
		local _, nobody = s:finish({ [1] = "f1" })
		check("...unless the round was over before it landed", nobody == nil)
	end

	-- The whirlwind.
	do
		local m, s, events = stage("Petals", 5, { "Common", "Epic" })
		local about = Config.Surprises.Petals
		local t = 5
		local at = Surprise.at("Petals", 5, t)
		m.bodies.f1.at, m.bodies.f2.at, m.bodies.f3.at, m.bodies.f4.at = at, at + Vector3.new(3, 0, 0), at + Vector3.new(0, 0, about.reach + 1), at + Vector3.new(0, 0, -2)
		m.contest.fighters.f2.bubbleUntil = 1e9
		m.bodies.f5.at, m.contest.fighters.f5.fresh = at + Vector3.new(1, 0, 1), true
		m:press("f1", "grab", 101, 1)
		m.things[2].at = at + Vector3.new(-2, 0, 0)
		m.contest:grab("f1", 1, 101)
		m.contest:step(102, 0.1)
		m.contest.objects[1].state, m.contest.objects[1].holder, m.contest.fighters.f1.holding = "held", "f1", 1
		s:step(104.2)
		check("the whirlwind takes a moment to get going", #said(events, "whirled") == 0)
		s:step(s.from + t)
		m:settle()
		local up = {}
		for _, e in said(events, "whirled") do
			up[e.who] = true
		end
		check("it throws whoever it touches, and nobody it doesn't", up.f1 and up.f4 and not up.f3)
		check("...not through a bubble", not up.f2)
		check("...and never somebody still learning, who may have come in half way through it", not up.f5)
		check("...a good way, onto ground they can stand on, still holding what they had", (m.bodies.f1.lands or m.bodies.f1.at) ~= nil and m.contest.fighters.f1.holding == 1)
		local blown = said(events, "blown")[1]
		check("a cocoon on the ground goes too", blown and blown.object == 2 and flat(m.things[2].at - at).Magnitude > about.throw * 0.4 and math.abs(m.things[2].at.X) <= 80 and math.abs(m.things[2].at.Z) <= 80)
		check("...and the computer players can see it coming", #m.danger == 1)
		s:step(200)
		check("when it's gone nobody goes on running from it", #m.danger == 0 and s.done)
	end

	-- The falling stars.
	do
		Room.use("Observatory")
		local m, s, events = stage("Stars", 4, { "Common" })
		local pushed = {}
		for id, body in m.bodies do
			body.push = function(way, far)
				pushed[id] = { way = way, far = far }
			end
		end
		s:step(104)
		m:settle()
		local star = said(events, "star")[1]
		check("a star marks its place before it lands", star and star.amount == Config.Surprises.Stars.wait and #m.danger == 1 and #said(events, "starLand") == 0)
		m.bodies.f1.at, m.bodies.f2.at, m.bodies.f3.at = star.at + Vector3.new(2, 0, 0), star.at + Vector3.new(0, 0, 3), star.at + Vector3.new(0, 0, Config.Surprises.Stars.reach + 1)
		m.bodies.f4.at, m.contest.fighters.f4.fresh = star.at + Vector3.new(-2, 0, 0), true
		m.contest.objects[1].state, m.contest.objects[1].holder, m.contest.fighters.f2.holding = "held", "f2", 1
		s:step(104 + Config.Surprises.Stars.wait)
		m:settle()
		check("...then pushes whoever stayed in it out of it, and nobody else", pushed.f1 and pushed.f1.way.X > 0.9 and pushed.f2 and not pushed.f3 and #said(events, "starLand") == 1)
		check("...but not somebody still learning", not pushed.f4)
		check("...half as far with a cocoon, and it's still theirs", pushed.f2.far * 2 == pushed.f1.far and m.contest.fighters.f2.holding == 1)
		local n = 0
		for k = 1, 200 do
			if not s:step(105.5 + k / 10) then
				break
			end
			n = math.max(n, #m.danger)
		end
		m:settle()
		check("...and never more than three at once, all down before it's over", n <= 3 and #said(events, "star") == #said(events, "starLand") and #m.danger == 0, n .. ", " .. #said(events, "star"))
		Room.use("Garden")
	end

	-- Whole rounds with each of them: still a proper round.
	local objects, kept, bad, seen = 0, 0, 0, { hit = 0, up = 0, dodged = 0 }
	for s = 1, 12 do
		Room.use(Room.ORDER[s % #Room.ORDER + 1])
		local names = Surprise.for_(Room.map)
		local won, m = Arena.round({ seed = 700 + s, levels = { 0, 0, 0, 0, 0, 0 }, surprise = names[s % 3 + 1] })
		for id in m.things do
			objects += 1
			kept += if won[id] then 1 else 0
		end
		for _, amount in m.paid or {} do
			bad += if amount > Config.Surprises.Moth.most * Config.Surprises.Moth.coin + Config.Surprises.Moth.best then 1 else 0
			seen.hit += 1
		end
	end
	Room.use("Garden")
	check("a round with a surprise in it still ends with its cocoons won, and none pays a fortune", kept / objects > 0.85 and bad == 0 and seen.hit > 0, kept .. " of " .. objects)
end

---------------------------------------------------------------------------------------------------
-- The cast: each computer player has something only it does
---------------------------------------------------------------------------------------------------
do
	local BotBrain = Load.module("src/shared/BotBrain")
	local cast, names, looks = Config.Bots.cast, {}, {}
	local fine = #cast >= 7
	for _, who in cast do
		fine = fine and string.sub(who.name, 1, 4) == "Bot " and not names[who.name] and not looks[who.look] and (who.weapon == nil or Config.Weapons[who.weapon] ~= nil)
		names[who.name], looks[who.look] = true, true
	end
	check("every one of the cast says it's a bot, and no two look alike", fine and names["Bot Kevin"])
	local function known(name)
		for k, who in cast do
			if who.name == name then
				return k
			end
		end
		return 0
	end
	-- One of them on the floor with two others: f1 has a Rare, f2 has an Epic, and there's a Common going spare.
	local function world(name, left)
		local c = Contest.new(function()
			return true
		end)
		local at = { me = Vector3.new(30, 0, 0), f1 = Vector3.new(30, 0, 10), f2 = Vector3.new(30, 0, -40) } -- (a clear stretch of floor)
		for id in at do
			c:addFighter(id, Stats.of(Stats.level(0)), "Bat")
			c.fighters[id].bubbleUntil = -1
		end
		local worth = { 1, 3, 5 }
		for k = 1, 3 do
			c:addObject(k)
		end
		c.open = true
		c.objects[2].state, c.objects[2].holder, c.fighters.f1.holding = "held", "f1", 2
		c.objects[3].state, c.objects[3].holder, c.fighters.f2.holding = "held", "f2", 3
		local spare = Vector3.new(44, 0, 0)
		local v = {
			now = 100,
			left = left,
			contest = c,
			where = function(id)
				return at[id]
			end,
			objectAt = function(id)
				return if id == 1 then spare elseif id == 2 then at.f1 else at.f2
			end,
			worth = function(id)
				return worth[id]
			end,
			after = function()
				return 0
			end,
			cross = function()
				return 0
			end,
			danger = {},
		}
		return BotBrain.new("me", known(name), Load.Random.new(4), 0.5), v, at, c
	end
	-- Fig.
	local b, v, _, c = world("Bot Fig", 88)
	local still = BotBrain.think(b, v)
	check("Fig is asleep to begin with", b.asleep and still.go == nil and still.act == nil)
	v.now = 101
	c.fighters.me.hurtAt, c.fighters.me.hurtBy = 101, "f1"
	BotBrain.think(b, v)
	check("...hit it, and it's up and after you", not b.asleep and b.foe == "f1")
	b, v = world("Bot Fig", Config.Bots.nap[1] - 1)
	BotBrain.think(b, v)
	check("...and it gets up by itself before it's too late", not b.asleep)
	-- Kevin.
	local after = { early = 0, late = 0, struck = 0 }
	for seed = 1, 30 do
		b, v = world("Bot Kevin", 50)
		b.random = Load.Random.new(seed)
		BotBrain.think(b, v)
		b, v = world("Bot Kevin", Config.Bots.pounce[1] - 1)
		b.random = Load.Random.new(seed)
		BotBrain.think(b, v)
		after.late += if b.target == 3 then 1 else 0
	end
	check("Kevin goes for whoever has the best one when the end's near", after.late >= 27, after.late .. " of 30")
	local at
	b, v, at, c = world("Bot Kevin", 50)
	b.target, b.thinkAt, b.dartAt = 3, 200, 200
	at.me = Vector3.new(30, 0, -22)
	local wish = BotBrain.think(b, v)
	check("...until then it only watches, from close by", b.watching and wish.act == nil and wish.go == nil and wish.face ~= nil)
	b, v, at, c = world("Bot Kevin", Config.Bots.pounce[1] - 1)
	c.objects[1].state, c.objects[1].holder, c.fighters.me.holding = "held", "me", 1
	v.now = 130
	check("...and it drops a plain cocoon to go and steal a better one", BotBrain.think(b, v).act == "drop")
	v.left = 3
	check("...but not with no time left to do it in", BotBrain.think(b, v).act ~= "drop")
	-- Zuzu.
	b, v, at, c = world("Bot Zuzu", 60)
	at.f1, at.f2 = Vector3.new(80, 0, 80), Vector3.new(-80, 0, 80)
	c.objects[1].state, c.objects[1].holder, c.fighters.me.holding = "held", "me", 1
	local top = -math.huge
	for _, spot in Room.Spots do
		top = math.max(top, spot.Y)
	end
	wish = BotBrain.think(b, v)
	check("Zuzu takes a cocoon somewhere high up", wish.go and wish.go.Y > top * 0.6, wish.go and wish.go.Y .. " of " .. top)
	-- Everyone.
	local off, lured = 0, 0
	for k, who in cast do
		b, v, at = world(who.name, 40)
		b.asleep = false
		at.f1 = Vector3.new(30, 0, 60)
		v.danger = { { at = Vector3.new(30, 0, -1), reach = 6 } }
		wish = BotBrain.think(b, v)
		off += if wish.go and wish.go.Z > 4 then 1 else 0
		v.danger, v.prize = {}, Vector3.new(30, 0, 12)
		b.lured = true
		wish = BotBrain.think(b, v)
		lured += if wish.go and (wish.go - v.prize).Magnitude < 8 then 1 else 0
	end
	check("all of them get off ground that something's about to land on", off == #cast, off)
	check("...and go for the golden moth if they fancy it", lured == #cast, lured)
end

---------------------------------------------------------------------------------------------------
-- The seasons
---------------------------------------------------------------------------------------------------
do
	local Seasons = Load.module("src/shared/Seasons")
	local Pets, Config, Palette = Load.module("src/shared/Pets"), Load.module("src/shared/Config"), Load.module("src/shared/Palette")
	local y, m, d, w = Seasons.date(Seasons.utc(2026, 12, 25) + 5)
	check("dates come out right", y == 2026 and m == 12 and d == 25 and w == 6)
	local fine, days, seen = true, 0, {}
	for day = Seasons.utc(2026, 1, 1), Seasons.utc(2030, 12, 31), 86400 do
		local now = day + 43200
		local s = Seasons.at(now)
		days += 1
		seen[s.key] = true
		fine = fine and s.from <= now and now < s.to and s.to - s.from >= 14 * 86400 and s.to - s.from < 50 * 86400
		local y2, m2, d2 = Seasons.date(day)
		fine = fine and Seasons.utc(y2, m2, d2) == day
	end
	local count = 0
	for _ in seen do
		count += 1
	end
	check("there's a season on every day for five years, each a few weeks long", fine and count == 13 * 5, count .. " over " .. days)
	local whole = true
	for _, s in Seasons.list do
		local at = Seasons.utc(2027, s.day[1], s.day[2]) + 3600
		local pet, style, look = Pets.byId[s.pet], Config.Styles[s.style], Palette.Rarity[s.cocoon]
		whole = whole and Seasons.at(at).season == s and Seasons.isDay(at) and pet ~= nil and pet.rarity == s.cocoon and style ~= nil and style.kind == s.kind and style.price == 0 and look ~= nil and Config.Rarities[s.cocoon].chance == 0 and Pets.inside(s.cocoon, 0.5) == pet
	end
	check("each has its cocoon, its pet, its trail or aura, and its big day in it", whole)
	local from, to = Seasons.when("gala", Seasons.utc(2026, 12, 25))
	check("the last season of the year runs into the first of the next", Seasons.at(Seasons.utc(2026, 12, 31) + 86399).season.id == "winter" and Seasons.at(Seasons.utc(2027, 1, 1)).key == "gala2027" and from == Seasons.utc(2027, 1, 1) and to == Seasons.utc(2027, 1, 16))
	check("how long is left, in words", Seasons.left(6.8 * 86400) == "6 days" and Seasons.left(30 * 3600) == "30 hours" and Seasons.left(119) == "2 minutes" and Seasons.left(20) == "1 minute")
end
-- Every pet has a body of its own, stands on the floor (or floats clear of it), and isn't too much to draw.
do
	local Pet, Pets = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets")
	local Body, Finest = Load.module("src/shared/Models/PetBody"), Load.module("src/shared/Models/PetFinest")
	local AROUND = { ring = true, aura = true, orbit = true, halo = true, rays = true }
	local plain, sunk, heavy = {}, {}, {}
	for _, p in Pets.list do
		if not (Body[p.id] or Finest[p.id]) then
			table.insert(plain, p.id)
		end
		local built = Pet.build(p.id, Load.CFrame.new(), nil)
		local low, count = math.huge, 0
		for name, joint in built.joints do
			for _, limb in joint.limbs do
				count += 1
				local cf, s = limb.part.CFrame, limb.part.Size / 2
				if not AROUND[name] then
					low = math.min(low, cf.Position.Y - math.sqrt((cf.RightVector.Y * s.X) ^ 2 + (cf.UpVector.Y * s.Y) ^ 2 + (cf.LookVector.Y * s.Z) ^ 2))
				end
			end
		end
		if low < -0.12 and not p.look.float or low < -0.8 or low > 0.3 and not p.look.float then
			table.insert(sunk, string.format("%s %.2f", p.id, low))
		end
		if count > (if Pets.show(p.id, nil) < 1 then 60 else 180) then
			table.insert(heavy, p.id .. " " .. count)
		end
		built.model:Destroy()
	end
	check("every pet has a body of its own", #plain == 0, table.concat(plain, ", "))
	check("...with its feet on the floor, or well off it", #sunk == 0, table.concat(sunk, ", "))
	check("...and no more parts than a base full of them can bear", #heavy == 0, table.concat(heavy, ", "))
end
-- One part of the game breaking stops only that part, and isn't said sixty times a second.
do
	local Steady = Load.module("src/shared/Steady")
	local got = 0
	local fine = Steady.run("A test", function()
		error("oh no")
	end)
	local ok = Steady.run("A sum", function(a, b)
		got = a + b
	end, 2, 3)
	check("a mistake is caught, and what works still runs", not fine and ok and got == 5 and Steady.trouble == 1)
	Load.expected += 1
end
Load.done()
