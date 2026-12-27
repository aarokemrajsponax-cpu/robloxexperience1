-- Vespera's clock and her rules. lune run tests/boss.luau
local Load = require("./load")
local Siege = require("./siege")
local V, check = Load.Vector3, Load.check
local Config = Load.module("src/shared/Config")
local Domain = Load.module("src/shared/Domain")
local Eastern = Load.module("src/shared/Eastern")
local Seasons = Load.module("src/shared/Seasons")
local Vespera = Load.module("src/shared/Vespera")
local E = Config.Vespera
local HOUR = 3600
local function utc(y, m, d, h, min)
	return Seasons.utc(y, m, d) + (h or 0) * HOUR + (min or 0) * 60
end

-- The clock ------------------------------------------------------------------------------------
check("New York is five hours behind in winter", Eastern.offset(utc(2026, 12, 25, 12)) == -5 * HOUR)
check("and four in summer", Eastern.offset(utc(2026, 7, 4, 12)) == -4 * HOUR)
-- (Dates the United States has published: 8 March and 1 November 2026, 14 March and 7 November 2027.)
for _, d in { { 2026, 3, 8, 11, 1 }, { 2027, 3, 14, 11, 7 }, { 2028, 3, 12, 11, 5 }, { 2025, 3, 9, 11, 2 } } do
	local spring, autumn = utc(d[1], d[2], d[3], 7), utc(d[1], d[4], d[5], 6)
	check("clocks go forward on time in " .. d[1], Eastern.offset(spring - 1) == -5 * HOUR and Eastern.offset(spring) == -4 * HOUR)
	check("and back on time in " .. d[1], Eastern.offset(autumn - 1) == -4 * HOUR and Eastern.offset(autumn) == -5 * HOUR)
end
local w = Eastern.window(utc(2026, 12, 25, 8))
check("three in the morning in winter is eight in London", w.open and w.from == utc(2026, 12, 25, 8), w.from)
check("a second before, it's shut, with a second to go", not Eastern.window(utc(2026, 12, 25, 8) - 1).open and Eastern.window(utc(2026, 12, 25, 8) - 1).next == utc(2026, 12, 25, 8))
check("in summer it's seven", Eastern.window(utc(2026, 7, 4, 7)).from == utc(2026, 7, 4, 7))
check("the day has a name of its own", w.day == 20261225 and Eastern.window(utc(2027, 1, 1, 7)).day == 20261231 and Eastern.window(utc(2027, 1, 1, 8)).day == 20270101)
-- Every opening for three years: once a day, at three on the clock there.
local t, days, seen, wrong, last = utc(2026, 1, 1, 12), 0, {}, 0, nil
while t < utc(2029, 1, 1) do
	local x = Eastern.window(t)
	local there = x.from + Eastern.offset(x.from)
	if there % 86400 ~= E.opens * HOUR or seen[x.day] or x.next <= t or x.to > x.next or x.from > t or (last and x.from ~= last) then
		wrong += 1
	end
	seen[x.day] = true
	last = x.next
	days += 1
	t = x.next + 60
end
check("it opens at three there, once a day, for three years", wrong == 0 and days > 1090, days .. " days, " .. wrong .. " wrong")
local sprung = Eastern.window(utc(2026, 3, 8, 12))
check("the morning the clocks change too", sprung.from == utc(2026, 3, 8, 7) and sprung.next == utc(2026, 3, 9, 7))
check("words for the hour", Eastern.clock(3) == "3 AM" and Eastern.clock(23) == "11 PM" and Eastern.clock(0) == "12 AM" and Eastern.clock(12) == "12 PM" and Eastern.clock(E.opens + E.hours) == "11 PM")

-- A battle, by hand -----------------------------------------------------------------------------
local now, people, v, heard
local function set(n, level, lost)
	now, people, heard = 100, {}, {}
	v = Vespera.new(Load.Random.new(5), level, lost)
	for k = 1, n do
		v:join("p" .. k)
		people["p" .. k] = { at = Domain.arrive(k, n), out = false, hidden = false }
	end
	v:begin(now)
end
local function pass(seconds, each)
	local stop = now + seconds
	while now < stop - 1e-6 do
		now += 0.1
		v:step(now, 0.1, people)
		for _, e in v:take() do
			table.insert(heard, e)
			if each then each(e) end
		end
	end
end
local function find(kind, name)
	for _, e in heard do
		if e.kind == kind and (name == nil or e.name == name or e.n == name) then return e end
	end
	return nil
end
set(1)
check("she's as strong as the group: one", v.most == E.health.first and v.health == v.most)
check("nothing touches her while she comes in", v:strike("p1", 50, now) == "miss")
pass(E.enter + 0.3)
check("then it begins", v.phase == 1 and find("phase", 1) ~= nil and not v.guard and v.up < 1)
check("a hit lands", v:strike("p1", 50, now) == "hit" and math.abs(v.health - (E.health.first - 50)) < 1e-6)
check("a stranger's doesn't", v:strike("p9", 50, now) == "miss")
v:join("p2")
people.p2 = { at = V.new(0, 0, 40), out = false, hidden = false }
local share = (E.health.first - 50) / E.health.first
check("someone joins: she grows, as hurt as she was", v.most == E.health.first + E.health.each and math.abs(v.health / v.most - share) < 1e-9)
v:leave("p2")
people.p2 = nil
check("someone leaves: she shrinks again", v.most == E.health.first and math.abs(v.health / v.most - share) < 1e-9)
v:strike("p1", 1e9, now)
check("one huge hit can't skip a phase", math.abs(v.health - v.most * E.edges[1]) < 1e-6 and v.state == "turn")
check("nothing touches her while she changes", v:strike("p1", 50, now) == "guard")
check("what she had planned is forgotten", next(v.hazards) == nil and #v.jobs == 0)
pass(E.turn + 0.3)
check("phase two", v.phase == 2 and v.state == "fight")
-- The blooms.
pass(12, function() end)
check("the blooms open", v.state == "blooms" and #v.blooms == 2 and v.guard, v.state)
pass(3)
check("she's out of reach over them", v.up > 5 and v:strike("p1", 50, now) == "guard")
for _, b in table.clone(v.blooms) do
	people.p1.at = b.at
	pass(2.8)
end
check("lit, she falls with her guard down", v.state == "fight" and v.openTo > now and find("bloomsDone").ok == true, v.state)
pass(1.5)
local before = v.health
people.p1.at = v.at + V.new(0, 0, 6)
check("and everything hurts her more", v:strike("p1", 100, now) == "hit" and math.abs(before - v.health - 100 * E.open) < 1e-6, before - v.health)
v:strike("p1", 1e9, now)
pass(0.1)
check("phase three", v.state == "turn" and find("phase", 3) ~= nil)
pass(E.turn + 0.1)
check("the outside of the floor is gone", v.reach == Domain.INNER and find("collapse") ~= nil)
v.openTo = -math.huge
pass(1)
v:strike("p1", 1e9, now)
check("her last stand", v.state == "last" and math.abs(v.health - v.most * E.last) < 1e-6)
-- Let it run out: night falls, she's a little better, and it's fought again.
people.p1.at = V.new(0, 0, 20)
pass(E.attacks.Eclipse.time + 0.5)
check("the blooms missed: night falls on everyone", find("night") ~= nil and find("hurt", "Night") ~= nil and v.state == "fight")
check("and she's a little stronger", math.abs(v.health - v.most * (E.last + E.attacks.Eclipse.heals)) < 1e-6)
pass(2)
v:strike("p1", 1e9, now)
check("then her last stand again", v.state == "last")
for _, b in table.clone(v.blooms) do
	people.p1.at = b.at
	pass(2.8)
end
check("lit: one thing left, and it isn't over yet", v.state == "final" and find("over") == nil and v:strike("p1", 50, now) == "guard")
-- The last light: missed, she throws it again; sent back twice, that's the end of her.
local function light()
	for _, h in v.hazards do
		if h.answers and not h.done then return h end
	end
	return nil
end
local function untilLight(seconds)
	local stop = now + (seconds or 6)
	while not light() and now < stop do pass(0.1) end
	return light()
end
local first = untilLight()
check("she throws the last of the light", first ~= nil and find("act", "Last") ~= nil and first.who == "p1")
local downTo = 0
for _, e in heard do if e.kind == "hurt" then downTo += 1 end end
pass(first.lands + E.attacks.Light.late + 0.25 - now)
local hurtNow = 0
for _, e in heard do if e.kind == "hurt" then hurtNow += 1 end end
check("missed: it hurts, and the blooms stay lit", hurtNow == downTo + 1 and v.state == "final" and find("unanswered") ~= nil)
for k = 1, E.attacks.Last.answers[1] do
	local h = untilLight()
	check("and she throws it again: " .. k, h ~= nil and h.answers == E.attacks.Last.answers[1] - k + 1)
	pass(h.lands - now)
	check("a swing as it lands sends it back: " .. k, v:answer("p1", now) == "sent")
	if k == E.attacks.Last.answers[1] then
		-- (Struck, and knocked out for good before it gets there: it still gets there.)
		people.p1.out, v.fighters.p1.lives = true, 0
	end
	pass(E.attacks.Light.back + 0.15)
end
check("the last of them beats her", v.state == "won" and v.health == 0 and find("over").ok == true)
local n = #heard
v:strike("p1", 50, now)
pass(3)
check("and does nothing more", #heard == n)

-- What she does, one thing at a time --------------------------------------------------------------
local function only(name, n_, phase)
	set(n_ or 1)
	pass(E.enter + 0.2)
	table.clear(heard)
	v.bag = { name }
	v.phase = if phase then phase elseif name == "Dive" or name == "Storm" then 3 elseif name == "Beams" or name == "Mark" or name == "Thorns" then 2 else 1
	v.jobs, v.goal, v.slashAt = {}, nil, -math.huge
	v.freeAt = now
	for _, f in v.fighters do f.near = 0 end
end
local function hurts(who)
	local all = 0
	for _, e in heard do
		if e.kind == "hurt" and e.who == who then all += e.amount end
	end
	return all
end
local soft = E.softer[1]
only("Petals")
people.p1.at = V.new(0, 0, 30)
pass(0.2)
local h = find("hazard").hazard
check("petals fall on where you stood, and say so first", h.shape == "circle" and (h.at - V.new(0, 0, 30)).Magnitude < 1 and h.lands - now > 1.2)
pass(1)
check("nothing until they land", hurts("p1") == 0)
pass(0.8)
check("then they hurt whoever stayed", math.abs(hurts("p1") - E.attacks.Petals.damage * soft) < 1e-6, hurts("p1"))
only("Petals")
people.p1.at = V.new(0, 0, 30)
pass(1)
people.p1.at = V.new(0, 0, -200)
pass(1)
check("and not whoever moved", hurts("p1") == 0)
only("Gust")
people.p1.at = v.at + V.new(0, 0, 25)
pass(0.2)
h = find("hazard").hazard
check("the gale faces you", h.shape == "cone" and h.look.Z > 0.99)
pass(1.8)
local gust = find("hurt", "Gust")
check("it throws you back", gust and gust.push and gust.push.Z > 20)
pass(0.6)
check("and tires her", v.openTo > now and find("open", "Tired") ~= nil)
only("Gust")
people.p1.at = v.at + V.new(0, 0, 25)
pass(0.5)
people.p1.at = v.at - V.new(0, 0, 9)
pass(1.6)
check("behind her is safe", hurts("p1") == 0)
-- The wave: on the ground it catches you; in the air it doesn't.
for _, jump in { false, true } do
	only("Ring")
	people.p1.at = v.at + V.new(0, 0, 30)
	local crossed = now + E.attacks.Ring.warn[1] + 30 / E.attacks.Ring.speed
	while now < crossed + 1 do
		people.p1.at = V.new(people.p1.at.X, if jump and math.abs(now + 0.1 - crossed) < 0.29 then 5 else 0, people.p1.at.Z)
		pass(0.1)
	end
	check(if jump then "a jump clears the wave" else "the wave catches whoever stands still", (hurts("p1") == 0) == jump, hurts("p1"))
end
only("Beams")
v.at = V.new(0, 0, 0)
people.p1.at = V.new(0, 0, 20)
pass(8)
check("the beams go round and catch whoever stands still", hurts("p1") > 0 and find("hazard").hazard.turn ~= nil)
only("Mark", 4)
for k = 1, 4 do people["p" .. k].at = V.new(k * 25 - 60, 0, 30) end
pass(0.3)
local who = find("hazard").hazard.who
check("her sorrow follows one of them", who ~= nil)
pass(4.6)
local alone = hurts(who)
only("Mark", 4)
for k = 1, 4 do people["p" .. k].at = V.new(k * 2, 0, 30) end
pass(4.8)
local shared = math.max(hurts("p1"), hurts("p2"), hurts("p3"), hurts("p4"))
check("too much for one, a little for four together", alone >= 60 and shared <= 35 and shared > 0 and find("shared").n == 4, alone .. " " .. shared)
only("Mark")
pass(0.3)
check("alone, she never marks you", v.last == "Petals")
only("Thorns")
people.p1.at = V.new(0, 0, 40)
pass(6)
local hits = 0
for _, e in heard do if e.kind == "hurt" and e.name == "Thorns" then hits += 1 end end
check("thorns keep hurting while you stay in them", hits >= 3, hits)
only("Dive")
people.p1.at = V.new(10, 0, 20)
pass(2.1)
check("she goes right across the floor", (v.at - V.new(0, 0, -16)).Magnitude > 40, tostring(v.at))
only("Storm")
v.reach = Domain.INNER
pass(2.6)
check("over the middle, out of reach, for the storm", v.up > 5 and v.at.Magnitude < 2)
pass(7)
check("then she comes down tired", v.up < 2 and v.openTo > now)
-- Moths.
only("Brood")
people.p1.at = V.new(0, 0, 20)
pass(1.3)
local moth
for id in v.moths do moth = id end
check("moths come", moth ~= nil and find("moth") ~= nil)
v:swat("p1", moth, 99, now)
local drop
for _, d in v.drops do drop = d end
check("one down leaves nectar", v.moths[moth] == nil and drop ~= nil)
people.p1.at = drop.at
pass(0.3)
check("and whoever steps on it drinks", find("nectar") ~= nil and next(v.drops) == nil)
-- Right beside her.
only("Petals")
v.freeAt = now + 3.6
for _ = 1, 45 do
	people.p1.at = v.at + V.new(0, 0, 5)
	pass(0.1)
end
check("standing right beside her doesn't last", find("act", "Slash") ~= nil)
table.clear(heard)
v.jobs, v.freeAt = {}, now
for _ = 1, 100 do
	people.p1.at = v.at + V.new(0, 0, 5)
	pass(0.1)
end
check("but it isn't all she does about it", find("act", "Slash") == nil and find("act") ~= nil)
set(1)
pass(E.enter + 0.1)
for _ = 1, 40 do
	people.p1.at = v.at + V.new(0, 0, 5)
	pass(0.1)
end
check("and never the first thing", find("act", "Petals") ~= nil and find("act", "Slash") == nil)
-- (Two lots of moonblooms, one straight after the other, would be a chore.)
for _, near_ in { true, false } do
	only("Petals", 1, 3)
	v.health = v.most * (E.last + (if near_ then E.near / 2 else E.near * 1.5))
	v.bloomAt = now
	pass(0.2)
	check(if near_ then "no blooms right before the last of them" else "though there are before that", (v.state == "blooms") ~= near_)
end
-- Hidden by a copy: she looks where the copy is.
only("Petals")
people.p1.at, people.p1.seems = V.new(0, 0, 30), V.new(30, 0, 0)
pass(0.2)
check("a copy fools her", (find("hazard").hazard.at - V.new(30, 0, 0)).Magnitude < 1)

-- The fallen ------------------------------------------------------------------------------------
only("Petals", 2)
v.freeAt = math.huge
people.p1.at, people.p2.at = V.new(0, 0, 30), V.new(0, 0, 60)
people.p1.out = true
pass(3)
check("down, with nobody near", find("up") == nil and v.fighters.p1.lives == E.lives)
people.p2.at = V.new(0, 0, 34)
pass(E.rescue + 0.3)
check("a friend gets you up, and it costs nothing", find("up") ~= nil and find("up").who == "p1" and v.fighters.p1.lives == E.lives and find("rescued").by == "p2")
check("and it counts for them", v.fighters.p2.points >= 30)
people.p1.out = false
table.clear(heard)
pass(0.2)
people.p1.out = true
people.p2.at = V.new(0, 0, 80)
pass(E.back + 0.3)
check("or you manage by yourself, once in a while", find("up") ~= nil and v.fighters.p1.lives == E.lives - 1)
v.fighters.p1.lives, v.fighters.p2.lives = 0, 0
people.p1.out, people.p2.out = true, false
pass(1)
check("one still standing: not over", v.state == "fight")
people.p2.out = true
pass(0.2)
check("nobody left who can get up: it's over", v.state == "lost" and find("over").ok == false)
-- Doing nothing isn't worth anything.
set(2)
pass(E.enter + 0.3)
v:strike("p1", 900, now)
check("a reward is for those who fight", v:earned("p1") and not v:earned("p2") and not v:earned("p9"))
-- Somebody alone has nobody to wait for.
only("Petals")
v.freeAt = math.huge
people.p1.out = true
pass(E.alone + 0.3, function(e)
	if e.kind == "up" then people.p1.out = false end
end)
check("alone, you're up again sooner", E.alone < E.back and find("up") ~= nil and v.fighters.p1.lives == E.lives - 1 and v.fighters.p1.falls == 1)
check("and that's not a battle without a fall", not v:flawless("p1"))
-- (She's gentler with those she has beaten, but never more than so much.)
set(1)
local bite = v:bite()
set(1, nil, 2)
local gentler = v:bite()
set(1, nil, 50)
check("each battle lost takes some of the sting out", math.abs(gentler - bite * (1 - 2 * E.mercy.each)) < 1e-9 and math.abs(v:bite() - bite * (1 - E.mercy.most)) < 1e-9)
-- Coming in, for people who've seen it.
set(1)
pass(1)
v:hurry(now)
pass(1.6)
check("she can be hurried", v.phase == 1 and v.state == "fight" and find("act", "Wake") ~= nil)
v:hurry(now)
pass(0.1)
check("but only as she comes in", v.phase == 1 and v.state == "fight")
-- Nobody's hurt while she changes, wherever they are and whatever was on its way.
for phase = 1, 2 do
	only("Brood", 1, phase)
	pass(1.4)
	v.phase = phase
	people.p1.at = V.new(0, 0, Domain.RADIUS - 3)
	v:strike("p1", 1e9, now)
	table.clear(heard)
	pass(E.turn)
	check("changing hurts nobody, on the way to phase " .. phase + 1, find("hurt") == nil and next(v.moths) == nil and v.state == "turn" or find("hurt") == nil and v.phase == phase + 1)
end
check("and it's a moment, not a wait", E.turn <= 4)

-- Stolen light ------------------------------------------------------------------------------------
local L = E.attacks.Light
only("Light")
people.p1.at = V.new(0, 0, 30)
pass(0.3)
h = light()
check("she takes a light and throws it", h ~= nil and h.who == "p1" and h.answers == 1 and find("act", "Light") ~= nil)
check("too early does nothing, the first times", v:answer("p1", h.lands - 0.7) == nil and light() == h)
local health = v.health
pass(h.lands - 0.2 - now)
check("as it lands: sent back", v:answer("p1", now) == "sent" and light() == nil and find("answered") == nil)
pass(L.back + 0.2)
check("and it's her it hits", hurts("p1") == 0 and math.abs(health - v.health - v.most * L.blow) < 1e-6 and v.openTo > now + 5 and find("open", "Stunned") ~= nil)
check("they did that", v.fighters.p1.answered == 1 and v.fighters.p1.dealt > 0)
only("Light")
people.p1.at = V.new(0, 0, 30)
pass(0.2)
h = light()
pass(h.lands + L.late - 0.05 - now)
check("a little late still counts: a phone is a little behind", v:answer("p1", now) == "sent")
only("Light")
people.p1.at = V.new(0, 0, 30)
pass(0.2)
people.p1.at = V.new(0, 0, -200)
pass(L.warn[1] + L.late + 0.3)
check("it can't be outrun, only answered", math.abs(hurts("p1") - L.damage * soft) < 1e-6 and v.openTo <= now, hurts("p1"))
check("and once it's landed there's nothing to answer", v:answer("p1", now) == nil)
only("Light", 1, 2)
people.p1.at = V.new(0, 0, 30)
pass(0.2)
h = light()
pass(h.lands - 0.7 - now)
check("later on, too soon is a chance gone", h.answers == 2 and v:answer("p1", now) == "soon" and v:answer("p1", h.lands) == nil)
only("Light", 1, 2)
people.p1.at = V.new(0, 0, 30)
pass(0.2)
h = light()
check("a swing long before it lands costs nothing", v:answer("p1", h.lands - L.soon - 0.2) == nil and h.hit.p1 == nil)
pass(h.lands - now)
v:answer("p1", now)
pass(L.back + 0.2)
check("she sends it back again, faster", find("act", "Return") ~= nil and light() ~= nil and light().answers == 1 and light().lands - light().from < L.warn[2])
pass(light().lands - now)
v:answer("p1", now)
pass(L.back + 0.2)
check("and then it hits her", v.openTo > now and light() == nil)
-- Together.
only("Light", 3, 2)
people.p1.at, people.p2.at, people.p3.at = V.new(0, 0, 30), V.new(5, 0, 30), V.new(0, 0, 80)
pass(0.2)
h = light()
people[h.who].at = V.new(0, 0, 30)
local beside, away = nil, nil
for k = 1, 3 do
	if "p" .. k ~= h.who then
		if beside then away = "p" .. k else beside = "p" .. k end
	end
end
people[beside].at, people[away].at = V.new(5, 0, 30), V.new(0, 0, 90)
pass(h.lands - now)
check("nobody far away can answer it", v:answer(away, now) == nil)
check("a friend beside them can", v:answer(beside, now) == "sent" and v.fighters[beside].answered == 1)
local before_ = h.who
pass(L.back + 0.2)
check("and it's somebody else's turn next", light() ~= nil and light().who ~= before_)
people[light().who].out = true
check("someone who's down can't", v:answer(light().who, light().lands) == nil)

-- Two things at once ------------------------------------------------------------------------------
local function pile(name, phase, seconds)
	only(name, 1, phase)
	people.p1.at = V.new(0, 0, 40)
	pass(0.2)
	v.freeAt = math.huge
	pass(seconds)
	local n = 0
	for _, e in heard do if e.kind == "hazard" and e.hazard.kind == "Petals" then n += 1 end end
	return n
end
check("one thing at a time to begin with", pile("Ring", 1, 6) == 0)
local two, three = pile("Ring", 2, 6), pile("Ring", 3, 6)
check("then petals fall among the waves, and more of them later", two == Vespera.ALSO[2].Ring.times and three == Vespera.ALSO[3].Ring.times and three > two, two .. " " .. three)
check("everything that comes together can be told apart", (function()
	for phase, also in Vespera.ALSO do
		for name in also do
			if name == "Petals" or name == "Storm" or not table.find(Vespera.BAGS[phase], name) then return false end
		end
	end
	return true
end)())
set(1)
pass(E.enter + 0.3)
check("the first round of her steps is always the same", v.bag[#v.bag] == Vespera.BAGS[1][1] or v.last == Vespera.BAGS[1][1])
-- The time limit.
set(1)
now += E.limit
pass(0.2)
check("she doesn't wait for ever", v.state == "lost")

-- Whole battles ---------------------------------------------------------------------------------
for _, s in { { n = 1, skill = 0.6 }, { n = 4, skill = 0.6 }, { n = 8, skill = 0.6 } } do
	s.seed = 9
	local r = Siege.run(s)
	check(s.n .. " can beat her", r.won, r.time)
	check("it takes a few minutes for " .. s.n, r.time > 150 and r.time < 420, r.time)
	check("through all three phases", r.phases[1] and r.phases[2] and r.phases[3] and r.phases[1] < r.phases[2] and r.phases[2] < r.phases[3])
	check("using most of what she has", (function()
		local k = 0
		for _ in r.kinds do k += 1 end
		return k
	end)() >= 10)
end
-- (Someone who sees nothing coming, alone, against the hard one.)
check("she can be lost to", not Siege.run({ n = 1, skill = 0, level = "Hard", seed = 3 }).won)
-- Every attack's number for every phase it's in.
local ok = true
for phase, bag in Vespera.BAGS do
	for _, name in bag do
		ok = ok and E.attacks[name] ~= nil and E.attacks[name].warn[phase] >= 0.8
	end
end
check("everything she does shows for most of a second first", ok)
Load.done()
