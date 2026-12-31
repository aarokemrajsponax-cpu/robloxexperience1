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
	Tension.hunt(clock, "Bot Kevin")
	check("somebody's sent after yours: it says who, and what to do about it", line() == "Bot Kevin wants your cocoon! RUN!", line())
	Tension.reset()
	s.cocoons[1].grip, s.left = 100, 45
	run(0.1)
	check("half way: nothing's said, there's nothing to do about it", line() == nil, line())
	Tension.reset()
	s.holding, s.left = true, 8
	s.rivals = { { id = "a", name = "Mia", at = V(18, 3, 0), idle = false }, { id = "b", name = "Bo", at = V(0, 3, -22), idle = false }, { id = "c", name = "Cy", at = V(0, 3, 60), idle = false }, { id = "d", name = "Di", at = V(4, 3, 0), idle = true } }
	run(1)
	check("how many are after what you're holding: whoever's near, and on their feet", Tension.after() == 2, Tension.after())
	Tension.reset()
	s.rivals, s.holding = { s.rivals[1] }, false
	Tension.reset()
	s.new, s.left = true, 80
	s.cocoons[1].holder = "a"
	run(3)
	check("in somebody's first rounds it leaves the talking to Orin", line() == nil, line())
	Tension.reset()
end

---------------------------------------------------------------------------------------------------
-- Round the edges of the screen
---------------------------------------------------------------------------------------------------
do
	local Surround = Load.module("src/client/UI/Surround")
	local screen = require("@lune/roblox")
	local holder = screen.Instance.new("Folder")
	Surround.mount(holder, screen.Vector2.new(1280, 720))
	local function seen(what)
		local n, inside = 0, 0
		for _, f in holder:GetDescendants() do
			if f:IsA("Frame") and f.Visible and string.match(f.Name, "^" .. what) then
				n += 1
				-- (How near to the middle the inner end of a line comes, of the way out to its edge.)
				local x, y = f.Position.X.Offset, f.Position.Y.Offset
				local out = math.sqrt(x * x + y * y) - f.Size.Y.Offset / 2
				local edge = math.min(640 / math.max(1e-3, math.abs(x)), 360 / math.max(1e-3, math.abs(y))) * math.sqrt(x * x + y * y)
				inside += if what == "Line" and out < edge * 0.5 then 1 else 0
			end
		end
		return n, inside
	end
	local function run(seconds)
		for _ = 1, math.floor(seconds * 60 + 0.5) do
			Surround.step(1 / 60)
		end
	end
	Surround.clear()
	run(0.2)
	check("nothing's happened: nothing round the edges", seen("Edge") == 0 and seen("Line") == 0)
	Surround.burst(Surround.BAD, 1, 0.8)
	run(0.1)
	local lines, inside = seen("Line")
	check("a fright comes in from every side at once, and leaves the middle clear", seen("Edge") == 4 and lines > 30 and inside == 0, lines .. " lines, " .. inside .. " too far in")
	run(0.9)
	check("...and it's gone again in under a second", seen("Edge") == 0 and seen("Line") == 0)
	Surround.glow("last", Surround.GOOD, 0.8)
	run(0.02)
	check("the last seconds light the edges, without any lines", seen("Edge") == 4 and seen("Line") == 0)
	run(0.6)
	check("...for as long as that's asked for", seen("Edge") == 0)
	Surround.calm = true
	Surround.burst(Surround.BAD, 1, 0.8)
	run(0.1)
	check("with less shaking on: colour, and no lines", seen("Edge") == 4 and seen("Line") == 0)
	Surround.calm = false
	Surround.clear()
end

---------------------------------------------------------------------------------------------------
-- The very first battle: somebody's sent after what they hold, takes it, and they get it back (Server/Rival)
---------------------------------------------------------------------------------------------------
do
	local Person = require("./person")
	local N, sent, robbed, back, others = 24, 0, 0, 0, 0
	for s = 1, N do
		local map = Room.ORDER[s % #Room.ORDER + 1]
		Room.use(map)
		local p = Person.new("f1", 0.35, s)
		p.guided = true
		local _, m = Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0 }, people = 1, objects = 3, first = 1, fresh = true, ease = 0.5, drive = p.drive })
		local r = m.rivals.f1
		sent += if r.chased > 0 then 1 else 0
		robbed += if r.robbed then 1 else 0
		back += if r.robbed and r.regained then 1 else 0
		if s <= 4 then
			local _, plain = Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0 }, people = 1, objects = 3, fresh = true, ease = 0.4, drive = Person.new("f1", 0.35, s).drive })
			others += if plain.rivals.f1 then 1 else 0
		end
	end
	print(string.format("  first battles: sent after %d of %d, robbed %d, got it back %d", sent, N, robbed, back))
	check("in the first battle somebody comes for what they've got, nearly always", sent >= N * 0.8, sent)
	check("...and gets it: that's how they learn it can be taken", robbed >= N * 0.7, robbed)
	check("...and more often than not they get it back", back >= robbed * 0.6, back .. " of " .. robbed)
	check("nobody's singled out like that again", others == 0, others)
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

-- Their own pet, let out.
do
	local Workspace = Load.dm:GetService("Workspace")
	server(function()
		mine.place(V(0, 0, 60), V(0, 0, -1))
		match.bodies.bot1.place(V(8, 0, 48), V(0, 0, 1))
		contest.fighters.bot1.health, contest.fighters.bot1.bubbleUntil = 100, -1
		me.charge, me.bubbleUntil = 40, -1
	end)
	tick(0.3)
	local b = find("Fight/Unleash")
	check("the button with their pet on it, filling", b ~= nil and b.Visible and b:GetAttribute("Level") >= 40 and b:GetAttribute("Level") < 60 and b.Face.Picture:FindFirstChild("Pet") ~= nil, b and b:GetAttribute("Level"))
	Play.key("R")
	tick(0.3)
	check("...pressed too soon: nothing, but it says why", ava.Character:GetAttribute("Unleashed") == nil and Workspace:FindFirstChild("Unleashed") == nil)
	server(function()
		contest:fill("p501", 100, Load.clock)
	end)
	tick(0.3)
	check("full: the button says so, and glows", b.Does.Text == "UNLEASH!" and find("Fight/Shine").Visible, b.Does.Text)
	Play.key("R")
	Play.key("R")
	tick(0.5)
	local folder = Workspace:FindFirstChild("Unleashed")
	check("pressed: there it is, once", folder ~= nil and folder:FindFirstChild("Giant") ~= nil and #folder:GetChildren() >= 1 and ava.Character:GetAttribute("Unleashed") ~= nil)
	tick(1)
	check("...it stomps, and whoever was near is hurt and thrown", contest.fighters.bot1.health < 100 and contest.fighters.bot1.health > 60, contest.fighters.bot1.health)
	check("...and the button counts down till it goes", tonumber(b.Face.Wait.Text) ~= nil and tonumber(b.Face.Wait.Text) >= 5, b.Face.Wait.Text)
	tick(9.5)
	check("...and it's gone, with nothing left lying about", #folder:GetChildren() == 0 and ava.Character:GetAttribute("Unleashed") == nil, #folder:GetChildren())
end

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
check("as the ring starts to close everybody's Boost is back", waiting and match.rushed and boosted, tostring(waiting) .. " " .. tostring(boosted))
check("...and the screen says so", string.find(find("Fight/Top/Line").Text, "^The ring's closing!") ~= nil, find("Fight/Top/Line").Text)
local bots = 0
for id in match.brains do
	bots += if contest:boostReady(id) <= Load.clock or contest.fighters[id].boostAt > Load.clock - 2 then 0 else 1
end
check("...for the computer players as well", bots == 0, bots)
do
	local Workspace = Load.dm:GetService("Workspace")
	local ring = Workspace:FindFirstChild("Closing")
	check("...and there it is", ring ~= nil and #ring:GetChildren() > 80, ring and #ring:GetChildren())
	Play.untilPhase("Results", 40)
	tick(1.2)
	check("the end: the ring goes with it", Workspace:FindFirstChild("Closing") == nil)
	-- (Straight into another: the same key that picks one up.)
	local from = Load.clock
	for _ = 1, 40 do
		if not find("Fight/Results").Visible then
			tick(0.1)
		end
	end
	tick(0.5)
	if Play.touch then
		Play.press("Fight/Results/Again")
	else
		Play.key("E")
	end
	Play.untilPhase("Fight", 12)
	check("Play again, and there's another fight on in under nine seconds", Play.phase() == "Fight" and Load.clock - from < 9, Load.clock - from)
end
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
