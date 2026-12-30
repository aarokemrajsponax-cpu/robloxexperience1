-- Somebody who does nothing they're told: walks past the raccoon, won't press PLAY, never opens their cocoon, has
-- no interest in the practice fight, and in a battle never finds out which button picks one up. None of it may
-- leave them stuck, or with nothing. The real client against the real server.
-- lune run tests/freely.luau [touch]
local Load = require("./load")
local Play = require("./play")
local check = Load.check
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Bases = Load.module("src/server/Services/Bases")
local Book = Load.module("src/shared/OrinBook")
local Config = Load.module("src/shared/Config")
local First = Load.module("src/shared/First")
local Motion = Load.module("src/server/Motion")
local Orin = Load.module("src/client/Controllers/Orin")
local Plot = Load.module("src/shared/Plot")
local Practice = Load.module("src/client/Controllers/Practice")
local Reveal = Load.module("src/client/Controllers/Reveal")
local Round = Load.module("src/server/Services/RoundService")
local ava, tick, find, press, save = Play.ava, Play.tick, Play.find, Play.press, Play.save
local F = Config.First

local function island(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local function goal()
	local g = find("Home/Goal")
	return if g and g.Visible then g.Text.Text else ""
end
-- Up and down, a good way from anything, until something's so. Handed back: how long that took.
local spot = Plot.CENTRE + Vector3.new(0, 0, 60)
local heard, lines, shut, longest = {}, {}, 0, 0
local function mooch(most, till)
	for k = 1, most * 4 do
		island(spot + Vector3.new(k % 12, 0, 0))
		tick(0.25)
		local slip = find("Talk/Slip")
		if slip and slip.Visible and Orin.peek().word then
			heard[Load.plain(slip.Words.Text)] = true
		end
		lines[goal()] = true
		-- (How long there's no PLAY, but for a film or an opening.)
		shut = if find("Home/Play").Visible or Reveal.running() then 0 else shut + 0.25
		longest = math.max(longest, shut)
		if till and till() then
			return k / 4
		end
	end
	return math.huge
end

---------------------------------------------------------------------------------------------------
-- The island, without ever going up
---------------------------------------------------------------------------------------------------
Play.stand(Plot.Arrive)
tick(6)
check("the raccoon has their cocoon, and they couldn't care less", First.locked(save()))
mooch(60, function()
	return not First.locked(save())
end)
check("...PLAY's there all the same, soon enough", longest <= F.shut + 1, longest)
local took = mooch(40, function()
	return heard[Book.LESSONS.nudge1[1].say]
end)
check("they won't press it: Orin says what it's about, once", took < F.nudges[1] + 10, took)
local opened = mooch(80, function()
	return save().opened > 0
end)
check("...and then they're shown the rest of the island: open your cocoon", lines["Open your cocoon!"] == true)
check("...which opens by itself if they never go near it", save().opened == 1 and #save().pets == 1 and opened < 80, opened)
check("...just the one time", (function()
	table.insert(save().hatching, { nest = 3, rarity = "Common", opens = 0 })
	mooch(25)
	local n = save().opened
	table.clear(save().hatching)
	return n == 1
end)(), save().opened)
check("the next thing's on the line, and PLAY's still there", string.find(goal(), "pad", 1, true) ~= nil and find("Home/Play").Visible, goal())
mooch(60)
-- (On a real phone it's only there at their own place: there's no room for it anywhere else.)
local plaza = spot
spot = Plot.frame(Play.base) * Vector3.new(0, 0, -20)
mooch(2)
check("...and the phone's theirs, with its games, for whoever would sooner stay down here", find("Home/Menus/Phone").Visible)
spot = plaza
mooch(2)
check("Orin has said it twice by now, and leaves it at that", heard[Book.LESSONS.nudge2[1].say] == true and F.nudges[3] == nil)

---------------------------------------------------------------------------------------------------
-- The raccoon's back, and nobody's interested
---------------------------------------------------------------------------------------------------
local home = Bases.peek().homes[ava]
local eggs = #save().hatching + #save().queue
home.save.step = First.FIGHT
home.stepAt = Load.clock
home.dirty, home.only, home.seen = true, false, true
spot = Plot.frame(Play.base) * Vector3.new(-6, Plot.FLOOR, -40)
longest, shut = 0, 0
local fought = mooch(20, function()
	return Practice.on()
end)
check("he comes back for more", fought < 20, fought)
-- (Off to one side the whole time, and no button touched.)
spot = Plot.frame(Play.base) * Vector3.new(24, Plot.FLOOR, -70)
local over = mooch(90, function()
	return not Practice.on() and find("Home/Play").Visible
end)
check("they stand about: he gives up, and PLAY's back in under a minute", over < 60, over .. " " .. longest)
check("...and what he came for is theirs, with the last star", save().step == 0 and #save().hatching + #save().queue == eggs + 1, save().step .. " " .. #save().hatching)

---------------------------------------------------------------------------------------------------
-- A battle, without ever finding the button
---------------------------------------------------------------------------------------------------
save().rides = 0
press("Home/Play")
Play.untilPhase("Fight", 60)
local match = Round.peek().match
check("up in a battle", match ~= nil and match.contest.open and match.contest.fighters.p501 ~= nil)
-- (Beside one, with nobody else about.)
local me = match.contest.fighters.p501
local began = Load.clock
local got, early = nil, false
for _ = 1, 30 * 4 do
	local free
	for id, o in match.contest.objects do
		if o.state ~= "held" then
			free = match.things[id].at
			match.leave[id] = math.huge
			break
		end
	end
	if free and not me.holding then
		ava.Character:PivotTo(CFrame.new(free + Vector3.new(2, 3, 0)))
	end
	me.bubbleUntil = math.huge
	tick(0.25)
	if me.holding then
		got = Load.clock - began
		break
	end
end
check("standing by one for a while is as good as knowing the button", got ~= nil and got >= F.scoop.after - 1 and got < F.scoop.after + 5, got)

-- (With nobody else about to get there first.)
local function again(seconds)
	for _ = 1, seconds * 4 do
		tick(0.25)
		if me.holding then
			return true
		end
	end
	return false
end
if got then
	table.clear(match.brains)
	Load.server = true
	match.contest:drop("p501", Load.clock)
	Load.server = false
	check("...and once it's been knocked out of their hands, just the same", again(6))
	Play.key("E", "down")
	tick(1.2)
	Play.key("E", "up")
	check("put down on purpose, it stays down, however long they stand there", me.holding == nil and not again(6), me.holding)
end

for what in Play.broken do
	check("nothing broke", false, string.sub(what, 1, 300))
end
Load.done()
