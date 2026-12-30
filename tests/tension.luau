-- A round that keeps you on the edge of it: somebody coming for what you hold, taking back what was
-- taken, the last stretch, and nobody getting anything through a wall or stuck inside one.
-- lune run tests/tension.luau
local Play = require("./play")
local Arena = require("./arena")
local Load = Play.Load
local check = Load.check
local Vector3 = Load.Vector3
local V = Vector3.new
local Config = Load.module("src/shared/Config")
local Room = Load.module("src/shared/Room")
local Stats = Load.module("src/shared/Stats")
local Match = Load.module("src/server/Match")
local Tension = Load.module("src/client/Controllers/Tension")

---------------------------------------------------------------------------------------------------
-- What it says, and when
---------------------------------------------------------------------------------------------------
do
	local clock = 100
	local s = { left = 80, me = "me", at = V(0, 3, 0), look = V(0, 0, -1), right = V(1, 0, 0), holding = true, new = false, busy = false, rivals = {}, cocoons = {} }
	local function run(seconds, each)
		for k = 1, math.floor(seconds * 20 + 0.5) do
			clock += 0.05
			s.now, s.dt = clock, 0.05
			if each then
				each(k * 0.05)
			end
			Tension.step(s)
		end
	end
	local function line()
		local l = Tension.line(clock)
		return if l then l.text else nil
	end
	Tension.reset()
	s.rivals = { { id = "a", name = "Mia", at = V(20, 3, 0), idle = false } }
	run(1)
	check("somebody standing about isn't coming for you", Tension.danger() == 0, Tension.danger())
	run(1, function(t)
		s.rivals[1].at = V(20 - 11 * t, 3, 0)
	end)
	local much, side = Tension.danger()
	check("somebody running at you is, and it says from which side", much > 0.7 and side > 0.8, much .. " " .. side)
	run(3, function(t)
		s.rivals[1].at = V(9 + 14 * t, 3, 0)
	end)
	check("...and it lets go once they've gone", Tension.danger() < 0.05, Tension.danger())
	s.rivals[1].at, s.rivals[1].idle = V(5, 3, 0), true
	run(1.5)
	check("somebody knocked out or in ice is no danger", Tension.danger() < 0.05, Tension.danger())
	s.rivals[1].idle, s.rivals[1].at = false, V(0, 3, 6)
	run(1)
	check("right behind you: it says so", line() == "Right behind you!", line())
	s.holding = false
	run(3)
	check("empty hands: nobody's after you", Tension.danger() == 0 and line() == nil, line())

	Tension.reset()
	s.cocoons = { { id = 1, rarity = "Mythic", holder = "a", name = "Mia", grip = 100 }, { id = 2, rarity = "Common", grip = 100 } }
	run(0.2)
	check("it says who has the finest one", line() == "Mia has the Mythic!", line())
	run(8)
	check("...once", line() == nil, line())
	s.cocoons[1].grip = 30
	run(0.1)
	check("...and when they're about to drop it", line() == "Mia's about to drop it! GO!", line())
	Tension.robbed(clock, "a", "Mia", 1)
	run(1)
	check("whoever took yours is marked, and that's what it says", line() == "Mia has your cocoon! Get it back!" and Tension.marked(clock) == "a" and Tension.even(clock, "a") and not Tension.even(clock, "b"), line())
	s.cocoons[1].holder = nil
	run(0.1)
	check("...until they've lost it", Tension.marked(clock) == nil and line() ~= "Mia has your cocoon! Get it back!", line())
	Tension.reset()
	s.cocoons[1].grip, s.left = 100, 45
	run(0.1)
	check("half way: how many are still free", line() == "Half way! 2 cocoons still free!", line())
	Tension.reset()
	s.new, s.left = true, 80
	s.cocoons[1].holder = "a"
	run(3)
	check("in somebody's first rounds it leaves the talking to Orin", line() == nil, line())
	Tension.reset()
end

---------------------------------------------------------------------------------------------------
-- Nothing through a wall
---------------------------------------------------------------------------------------------------
for _, map in Room.ORDER do
	Room.use(map)
	-- (The thinnest wall there is: somebody on each side of it.)
	local thin = nil
	for _, b in Room.Blocks do
		local solid = b.kind == "wall" and math.min(b.w, b.d) <= 4.1
		if solid and (thin == nil or math.max(b.w, b.d) > math.max(thin.w, thin.d)) then
			thin = b
		end
	end
	if thin then
		local across = if thin.w < thin.d then V(1, 0, 0) else V(0, 0, 1)
		local half = math.min(thin.w, thin.d) / 2
		local mid = V(thin.x, 0, thin.z)
		local m = Match.new(Load.Random.new(5), function() end)
		local a, b = Arena.body("f1", false, mid + across * (half + 1.5)), Arena.body("f2", false, mid - across * (half + 1.5))
		m:addFighter(a, Stats.level(0), 1, "Bat")
		m:addFighter(b, Stats.level(0), 2, "Bat")
		m:addThing({ id = 1, rarity = "Common", at = mid - across * (half + 1.2) })
		m:open()
		m:press("f1", "grab", 10, 1)
		check(map .. ": a cocoon behind a wall can't be picked up through it", m.contest.fighters.f1.pending == nil and m:nearest("f1", 10) == nil)
		local was = b.at
		m:blast("f1", 9, 12, 10)
		check(map .. ": ...and nobody's shoved through it", (b.at - was).Magnitude < 0.01)
		m:press("f2", "grab", 10, 1)
		check(map .. ": ...while from this side it's there to take", m.contest.fighters.f2.pending ~= nil)
	end
	-- (Everywhere a cocoon stands can be reached from beside it.)
	local bad = 0
	for _, at in Room.Spots do
		bad += if Room.walled(at) then 1 else 0
	end
	check(map .. ": no cocoon stands inside anything", #Room.Spots > 3 and bad == 0, bad .. " of " .. #Room.Spots)
end

-- (Nobody going about a round in the ordinary way is ever taken for stuck.)
do
	local looks, stuck, last = 0, 0, ""
	for seed = 1, 6 do
		Room.use(Room.ORDER[seed % #Room.ORDER + 1])
		Arena.round({ seed = seed, levels = { 0, 0, 0, 0, 0, 0 }, watch = function(m)
			for id, body in m.bodies do
				local at = body.feet()
				looks += 1
				if at and Room.walled(at) then
					stuck += 1
					last = id .. " " .. tostring(at)
				end
			end
		end })
	end
	check("nobody in six whole rounds is ever taken for stuck in a wall", looks > 10000 and stuck == 0, stuck .. " of " .. looks .. " " .. last)
end

---------------------------------------------------------------------------------------------------
-- In a real round, on a real screen
---------------------------------------------------------------------------------------------------
local Round = Load.module("src/server/Services/RoundService")
local Plot = Load.module("src/shared/Plot")
local ava, tick, find = Play.ava, Play.tick, Play.find
Play.stand(Plot.Arrive)
tick(9)
Play.snatch()
Play.stand(Plot.Nests[1] + V(-4, -0.6, 0))
tick(6)
Play.use()
tick(6)
Play.press("Reveal/Next")
tick(5)
Play.stand(Plot.Pad)
tick(8)
Load.module("src/server/Services/Bases").saveOf(ava).rides = 20 -- (somebody who knows how it goes: a beginner is told other things)
Load.server = true
Load.module("src/server/Services/Bases").touch(ava)
Load.server = false
tick(1)
Play.press("Home/Play")
tick(3)

Play.untilPhase("Look", 30)
Play.untilPhase("Fight", 10)
local match = Round.peek().match
local contest = match.contest
local me = contest.fighters.p501
local mine = match.bodies.p501
tick(1)
local function server(f)
	Load.server = true
	f()
	Load.server = false
end
for id, body in match.bodies do
	if id ~= "p501" then
		server(function()
			body.still(true)
			body.place(V(60, 0, 8 * tonumber(string.sub(id, 4))), V(0, 0, 1))
		end)
	end
end
local wall = nil
for _, b in Room.Blocks do
	if b.kind == "wall" and b.w >= 4 and b.d >= 4 and wall == nil then
		wall = b
	end
end
server(function()
	mine.place(V(0, 0, 60), V(0, 0, 1))
end)
tick(1.5)
-- (Wedged by their own device, not put there by the game: a body can end up inside a wall on a bad connection.)
local root = ava.Character.HumanoidRootPart
local inside = false
server(function()
	mine.place(V(wall.x, 0, wall.z), V(0, 0, 1))
end)
tick(0.2)
inside = Room.walled(mine.feet())
tick(1.4)
check("stuck inside a wall: put back in the open within a second and a half", inside and not Room.walled(mine.feet()), tostring(inside) .. " " .. tostring(mine.feet()))
check("...where they were last standing", (mine.feet() - V(0, 0, 60)).Magnitude < 12, tostring(mine.feet()))

-- The last stretch.
local boosted = false
for _ = 1, 100 * 20 do
	if Play.phase() ~= "Fight" or match.left <= Config.Round.rushTime + 1 then
		break
	end
	me.health = 100
	tick(0.05)
end
server(function()
	contest:boost("p501", Load.clock)
end)
local waiting = contest:boostReady("p501") > Load.clock + 2
tick(1.3)
boosted = contest:boostReady("p501") <= Load.clock
check("with twenty seconds left everybody's Boost is back", waiting and match.rushed and boosted, tostring(waiting) .. " " .. tostring(boosted))
check("...and the screen says so", string.find(find("Fight/Top/Line").Text, "^Last 20! Boost is ready") ~= nil, find("Fight/Top/Line").Text)
local bots = 0
for id in match.brains do
	bots += if contest:boostReady(id) <= Load.clock or contest.fighters[id].boostAt > Load.clock - 2 then 0 else 1
end
check("...for the computer players as well", bots == 0, bots)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
