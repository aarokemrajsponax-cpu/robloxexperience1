-- How a fight feels in the hands, on a poor connection: what happens the moment you press, what
-- happens as it lands, and what you're told when it doesn't work. The real client and server.
-- lune run tests/feel.luau [touch]
local Play = require("./play")
local Load = Play.Load
local check = Load.check
local Vector3 = Load.Vector3
local Workspace = Load.dm:GetService("Workspace")
local Round = Load.module("src/server/Services/RoundService")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Effects = Load.module("src/client/Fx/Effects")
local ava, camera, tick, find, key, walkTo = Play.ava, Play.camera, Play.tick, Play.find, Play.key, Play.walkTo
local Input = Load.services.UserInputService
local BAT = Config.Weapons.Bat

local log = {}
Load.onPlay = function(s)
	table.insert(log, { t = Load.clock, name = s.Name })
end
for _, name in { "word", "number" } do
	local was = Effects[name]
	Effects[name] = function(text, ...)
		table.insert(log, { t = Load.clock, name = name .. " " .. (if type(text) == "number" then "" else text) })
		return was(text, ...)
	end
end
-- (This player's own blows are added up by Fx/Tally, and that's where their numbers are.)
local Tally = Load.module("src/client/Fx/Tally")
local add = Tally.add
Tally.add = function(...)
	table.insert(log, { t = Load.clock, name = "number " })
	return add(...)
end
-- When each of these happened, since `from`.
local function times(name, from)
	local out = {}
	for _, l in log do
		if l.name == name and l.t >= from - 0.001 then
			table.insert(out, l.t - from)
		end
	end
	return out
end
local function said(name, from)
	return string.format("%s: %s", name, table.concat((function()
		local out = {}
		for _, t in times(name, from) do
			table.insert(out, string.format("%.2f", t))
		end
		return out
	end)(), ", "))
end

Play.stand(Plot.Arrive)
tick(9)
Play.snatch()
Play.stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(6)
Play.use()
tick(6)
Play.press("Reveal/Next")
tick(5)
Play.stand(Plot.Pad)
tick(8)
Play.press("Home/Play")
tick(3)
Play.untilPhase("Look", 30)
Play.untilPhase("Fight", 10)
local match = Round.peek().match
local contest = match.contest
local me = contest.fighters.p501
tick(1)

-- Everyone else out of the way and nobody holding anything; Ava in the middle, looking along +Z.
local function clear(at)
	Load.server = true
	for id, body in match.bodies do
		local f = contest.fighters[id]
		f.outUntil, f.bubbleUntil, f.health, f.pending = nil, -1, 100, nil
		match.falls[id] = nil
		contest:drop(id, Load.clock + 5000)
		if id ~= "p501" then
			body.still(true)
			body.place(Vector3.new(60, 0, 10 * #id + 8 * tonumber(string.sub(id, 4))), Vector3.new(0, 0, 1))
		end
	end
	match.bodies.p501.place(at or Vector3.zero, Vector3.new(0, 0, 1))
	me.hitAt, me.shoveAt = -1, -1
	Load.server = false
	tick(1.6)
end
local function put(id, at)
	Load.server = true
	match.bodies[id].still(true)
	match.brains[id] = nil -- (somebody to hit, who won't hit back)
	match.bodies[id].place(at, Vector3.new(0, 0, -1))
	Load.server = false
end

---------------------------------------------------------------------------------------------------
-- Swinging
---------------------------------------------------------------------------------------------------
Load.lag = 0.15 -- (there and back: three tenths of a second)
clear()
put("bot2", Vector3.new(0, 0, 5))
tick(1)
local from = Load.clock
key("F")
check("a click swings on your own screen at once", #times("swing_Bat", from) == 1 and times("swing_Bat", from)[1] < 0.06, said("swing_Bat", from))
tick(1)
local hits = times("hit_Bat", from)
check("the hit lands with the swing, long before the server's answer", #hits == 1 and math.abs(hits[1] - BAT.lands) < 0.08, said("hit_Bat", from))
check("...felt once, and its number follows when the answer comes", #times("body", from) == 1 and #times("number ", from) == 1 and times("number ", from)[1] > 0.25, said("number ", from))
check("...and the server agrees", contest.fighters.bot2.health < 100, contest.fighters.bot2.health)

put("bot2", Vector3.new(0, 0, 30))
tick(1)
from = Load.clock
key("F")
tick(1)
check("a swing at nobody doesn't pretend", #times("swing_Bat", from) == 1 and #times("hit_Bat", from) == 0)

from = Load.clock
key("F")
tick(BAT.cooldown - 0.2)
key("F")
tick(1)
local swings = times("swing_Bat", from)
check("a click a moment too soon swings as soon as it can", #swings == 2 and swings[2] < BAT.cooldown + 0.11, said("swing_Bat", from))
from = Load.clock
key("F")
tick(0.1)
key("F")
tick(1.5)
check("...but one much too soon is let go", #times("swing_Bat", from) == 1, said("swing_Bat", from))

---------------------------------------------------------------------------------------------------
-- Picking up
---------------------------------------------------------------------------------------------------
clear()
-- (One with sixteen level studs to walk up to it, from one side or another.)
local Ground = Load.module("src/shared/Room")
local id, floor, inward = nil, nil, nil
for k, o in contest.objects do
	local at = match:objectAt(k)
	for turn = 0, 23 do
		local way = Vector3.new(math.cos(turn * math.pi / 12), 0, math.sin(turn * math.pi / 12))
		local level = o.state ~= "held"
		for far = 0, 16 do
			local high, shut = Ground.ground(at.X + way.X * far, at.Z + way.Z * far)
			level = level and not shut and math.abs(high - at.Y) < 0.5
		end
		if level and (not id or k < id) then
			id, floor, inward = k, at, way
		end
	end
end
local function stand(far)
	Load.server = true
	match.bodies.p501.place(floor + inward * far, -inward)
	Load.server = false
	tick(1.2)
end
stand(14)
from = Load.clock
key("E")
local bar = false
for _ = 1, 40 do
	tick(0.05, function()
		walkTo(floor + inward * 5, 16)
	end)
	for _, m in Workspace.CocoonModels:GetChildren() do
		bar = bar or (m:FindFirstChild("Reach") ~= nil and m.Reach.Enabled)
	end
	if me.holding then
		break
	end
end
check("pressing grab on the way there still picks it up", me.holding ~= nil, me.holding)
check("...with a bar over it to say how long it takes", bar)
local shovedAt = me.shoveAt
tick(0.2)
key("F")
tick(0.4)
check("a click meant for the swing before doesn't waste the shove", me.shoveAt == shovedAt)
key("F")
tick(0.5)
check("...the next one shoves", me.shoveAt ~= shovedAt)
Load.server = true
contest.objects[me.holding].grabbedAt = Load.clock - 10
contest.objects[me.holding].grip = 5
from = Load.clock
contest:harm("bot1", "p501", 8, 60, Load.clock, "Bat")
match:settle()
Load.server = false
tick(0.7)
check("losing it says so, in as many words", #times("word DROPPED!", from) == 1)
if match:objectAt(id) and (match:objectAt(id) - match.bodies.p501.feet()).Magnitude < Config.Contest.grabReach - 1 then
	key("E")
	tick(0.1)
	check("...and why it can't be picked straight up again", #times("word STILL SLIPPERY!", from) == 1)
end

clear()
stand(14) -- (out of reach: somebody new standing by one picks it up without a button)
put("bot2", floor)
Load.server = true
contest.fighters.bot2.pending = { object = id, doneAt = Load.clock }
Load.server = false
tick(0.6)
from = Load.clock
if contest.fighters.bot2.holding then
	Load.server = true
	match.bodies.p501.place(floor + inward * 4, -inward)
	Load.server = false
	tick(0.8)
	from = Load.clock
	key("E")
	tick(0.1)
	check("grabbing at one somebody's holding says what to do instead", #times("word HIT THEM TO SHAKE IT LOOSE!", from) == 1)
else
	check("(the computer player picked it up)", false)
end

---------------------------------------------------------------------------------------------------
-- Being hit
---------------------------------------------------------------------------------------------------
clear()
camera.CFrame = Load.CFrame.lookAt(Vector3.new(0, 9, 17), Vector3.new(0, 2, 0)) -- (looking along -Z, so +X is to the right)
put("bot1", Vector3.new(5, 0, 0))
tick(0.6)
Load.server = true
contest:harm("bot1", "p501", 12, 10, Load.clock, "Bat")
match:settle()
Load.server = false
local left, right, arrow = 1, 1, false
for _ = 1, 10 do
	camera.CFrame = Load.CFrame.lookAt(Vector3.new(0, 9, 17), Vector3.new(0, 2, 0))
	tick(0.05)
	left, right = math.min(left, find("Fight/FlashLeft").BackgroundTransparency), math.min(right, find("Fight/FlashRight").BackgroundTransparency)
	for _, p in Workspace:GetDescendants() do
		arrow = arrow or (p.Name == "From" and p.CFrame.Position.X > ava.Character.HumanoidRootPart.CFrame.Position.X + 2)
	end
end
check("hit from the right: the right of the screen says so", right < left - 0.15, string.format("%.2f, %.2f", left, right))
check("...and an arrow on the floor points that way", arrow)

---------------------------------------------------------------------------------------------------
-- One part of the screen going wrong
---------------------------------------------------------------------------------------------------
do
	local Steady = Load.module("src/shared/Steady")
	local Cocoons = Load.module("src/client/Views/CocoonView")
	local Poses = Load.module("src/client/Controllers/Poses")
	local was, before = Cocoons.step, Steady.trouble
	Cocoons.step = function()
		error("a mistake made on purpose")
	end
	local time = find("Fight/Top/Clock/Time").Text
	tick(2.2)
	Cocoons.step = was
	Load.expected += Steady.trouble - before
	check("a mistake in one part of the screen leaves the rest going", Steady.trouble > before and find("Fight/Top/Clock/Time").Text ~= time, time .. " -> " .. find("Fight/Top/Clock/Time").Text)

	-- (A part can be called what a joint is: it's the joint that turns.)
	local model = Load.Instance.new("Model")
	local decoy = Load.Instance.new("Part")
	decoy.Name = "RightShoulder"
	decoy.Parent = model
	local joint = Load.Instance.new("Motor6D")
	joint.Name = "RightShoulder"
	joint.Parent = decoy
	local rig = Poses.watch(model)
	check("a joint is found by what it is, not only by its name", rig ~= nil and rig.joints.right.joint == joint)
end

---------------------------------------------------------------------------------------------------
-- The end
---------------------------------------------------------------------------------------------------
Load.lag = 0
local Lighting = Load.dm:GetService("Lighting")
local function light()
	local e = Lighting:FindFirstChild("FinalLight")
	return e ~= nil and e.Enabled
end
local early, late = light(), false
for _ = 1, 100 * 20 do
	if Play.phase() ~= "Fight" then
		break
	end
	me.health = 100
	tick(0.05)
	late = late or light()
end
check("the light deepens in the last ten seconds, and not before", not early and late)
tick(3)
check("...and is put back when it's over", not light())
check("nothing broke, on any frame", next(Play.broken) == nil)
do
	local n, which = Play.cut()
	check("no words cut off anywhere on the way, and none that had to go tiny to fit", n == 0, which)
end
Load.done()
